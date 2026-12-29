-- ============================================================
-- CDP — Controle de Despesas da Família · Sincronização no Supabase
--
-- COMO APLICAR (1 minuto)
-- 1. No seu projeto Supabase: "SQL Editor" → "New query".
-- 2. Cole TODO este arquivo e clique em "Run".
-- 3. No fim do arquivo, troque a senha do TOKEN e rode aquele trecho.
-- 4. Em Project Settings → API, copie a "Project URL" e a chave "anon public"
--    e preencha em Ajustes → Sincronização, no app, em cada aparelho.
--
-- Como funciona: o app chama UMA função, cdp_sync(token, delta). Ela confere o
-- token, mescla o que mudou (o registro mais recente vence) e devolve a base
-- inteira. As tabelas ficam com RLS ligado e sem policy: ninguém lê nem grava
-- nelas diretamente, nem com a chave anon.
-- ============================================================

create table if not exists public.cdp_docs (
  id         text primary key,
  data       jsonb not null default '{}'::jsonb,
  updated_at timestamptz not null default now()
);

create table if not exists public.cdp_acessos (
  id         text primary key,
  token_hash text not null
);

alter table public.cdp_docs    enable row level security;
alter table public.cdp_acessos enable row level security;

-- ---------- junta duas listas pelo id: vence o updatedAt mais recente ----------
create or replace function public.cdp_merge(a jsonb, b jsonb)
returns jsonb
language sql
immutable
as $$
  select coalesce(jsonb_agg(y), '[]'::jsonb)
  from (
    select distinct on (y->>'id') y
    from (
      select e as y from jsonb_array_elements(coalesce(a, '[]'::jsonb)) e
      union all
      select e as y from jsonb_array_elements(coalesce(b, '[]'::jsonb)) e
    ) s
    order by y->>'id', coalesce(y->>'updatedAt', y->>'criadoEm', '') desc
  ) t;
$$;

-- ---------- sincronização ----------
create or replace function public.cdp_sync(p_token text, p_delta jsonb default '{}'::jsonb)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_id      constant text := 'familia';
  v_hash    text;
  v_doc     jsonb;
  v_deleted jsonb;
  v_item    jsonb;
  v_campo   text;
  v_lista   jsonb;
  v_seg     jsonb;
  v_cofre   jsonb;
  v_em      timestamptz := now();
begin
  if p_delta is null or jsonb_typeof(p_delta) <> 'object' then
    p_delta := '{}'::jsonb;
  end if;

  v_hash := encode(sha256(convert_to(coalesce(p_token, ''), 'utf8')), 'hex');
  if not exists (select 1 from public.cdp_acessos where id = v_id and token_hash = v_hash) then
    return jsonb_build_object('ok', false, 'error', 'token inválido');
  end if;

  select data into v_doc from public.cdp_docs where id = v_id;
  v_doc := coalesce(v_doc, '{}'::jsonb);
  v_doc := jsonb_set(v_doc, '{faturasPago}', coalesce(v_doc->'faturasPago', '{}'::jsonb), true);
  v_deleted := coalesce(v_doc->'deleted', '[]'::jsonb);

  -- 1) COFRE CIFRADO: o conteúdo vai cifrado (AES-GCM) e só o app abre.
  --    Aqui só se guarda o último conteúdo enviado e se unem os "embrulhos"
  --    de senha (um por usuário), para que a troca de senha chegue aos aparelhos.
  if p_delta ? 'cofre' and p_delta->'cofre' is not null then
    v_seg := p_delta->'cofre';
    v_cofre := coalesce(v_doc->'cofre', '{}'::jsonb);

    -- usuários: une pelo id (o mais recente vence)
    v_lista := public.cdp_merge(coalesce(v_cofre->'users', '[]'::jsonb), coalesce(v_seg->'users', '[]'::jsonb));
    v_cofre := jsonb_set(v_cofre, '{users}', v_lista, true);

    -- embrulhos de senha: um por usuário; o que o app acabou de enviar vence
    select coalesce(jsonb_agg(e), '[]'::jsonb) into v_lista
    from (
      select distinct on (e->>'userId') e
      from (
        select e, 0 as prioridade from jsonb_array_elements(coalesce(v_seg->'chaves', '[]'::jsonb)) e
        union all
        select e, 1 as prioridade from jsonb_array_elements(coalesce(v_cofre->'chaves', '[]'::jsonb)) e
      ) s
      order by e->>'userId', prioridade
    ) t;
    v_cofre := jsonb_set(v_cofre, '{chaves}', v_lista, true);

    -- conteúdo cifrado: o app já juntou antes de enviar, então este é o novo
    v_cofre := jsonb_set(v_cofre, '{iv}', coalesce(v_seg->'iv', '""'::jsonb), true);
    v_cofre := jsonb_set(v_cofre, '{ct}', coalesce(v_seg->'ct', '""'::jsonb), true);
    v_cofre := jsonb_set(v_cofre, '{v}', '3'::jsonb, true);

    v_doc := jsonb_set(v_doc, '{cofre}', v_cofre, true);
    v_doc := jsonb_set(v_doc, '{version}', '3'::jsonb, true);
  end if;

  -- 2) formato antigo (sem cifra): mantém funcionando para quem ainda não migrou
  foreach v_campo in array array['users','centros','subtipos','formas','cartoes','lancamentos'] loop
    select coalesce(jsonb_agg(e), '[]'::jsonb) into v_lista
    from jsonb_array_elements(coalesce(p_delta->v_campo, '[]'::jsonb)) e
    where not exists (
      select 1 from jsonb_array_elements(v_deleted) d where d->>'id' = e->>'id'
    );
    v_doc := jsonb_set(
      v_doc,
      array[v_campo],
      public.cdp_merge(coalesce(v_doc->v_campo, '[]'::jsonb), v_lista),
      true
    );
  end loop;

  for v_campo in select jsonb_object_keys(coalesce(p_delta->'faturasPago', '{}'::jsonb)) loop
    if coalesce(v_doc->'faturasPago'->v_campo->>'ts', '') <= coalesce(p_delta->'faturasPago'->v_campo->>'ts', '') then
      v_doc := jsonb_set(v_doc, array['faturasPago', v_campo], p_delta->'faturasPago'->v_campo, true);
    end if;
  end loop;

  -- 3) exclusões: apaga em todas as listas e guarda o tombstone
  for v_item in select * from jsonb_array_elements(coalesce(p_delta->'deleted', '[]'::jsonb)) loop
    foreach v_campo in array array['users','centros','subtipos','formas','cartoes','lancamentos'] loop
      select coalesce(jsonb_agg(e), '[]'::jsonb) into v_lista
      from jsonb_array_elements(coalesce(v_doc->v_campo, '[]'::jsonb)) e
      where e->>'id' is distinct from v_item->>'id';
      v_doc := jsonb_set(v_doc, array[v_campo], v_lista, true);
    end loop;
    v_doc := v_doc #- array['faturasPago', v_item->>'id'];
    if not exists (select 1 from jsonb_array_elements(v_deleted) d where d->>'id' = v_item->>'id') then
      v_deleted := v_deleted || jsonb_build_array(v_item);
    end if;
  end loop;

  if jsonb_array_length(v_deleted) > 800 then
    select coalesce(jsonb_agg(e order by o), '[]'::jsonb) into v_deleted
    from (
      select e, o from jsonb_array_elements(v_deleted) with ordinality as t(e, o)
      order by o desc limit 800
    ) s;
  end if;

  v_doc := jsonb_set(v_doc, '{deleted}', v_deleted, true);
  if not (v_doc ? 'cofre') then
    v_doc := jsonb_set(v_doc, '{version}', '1'::jsonb, true);
  end if;
  v_doc := jsonb_set(v_doc, '{atualizadoEm}', to_jsonb(v_em), true);

  insert into public.cdp_docs (id, data, updated_at)
  values (v_id, v_doc, v_em)
  on conflict (id) do update set data = excluded.data, updated_at = excluded.updated_at;

  return jsonb_build_object('ok', true, 'data', v_doc, 'em', v_em);
end;
$$;

-- o app só pode chamar a função de sincronização
revoke all on function public.cdp_merge(jsonb, jsonb) from public, anon, authenticated;
revoke all on function public.cdp_sync(text, jsonb) from public;
grant execute on function public.cdp_sync(text, jsonb) to anon, authenticated;

-- ============================================================
-- TOKEN DA FAMÍLIA — rode uma vez, trocando a senha abaixo.
-- Use exatamente a mesma senha no app, em todos os aparelhos.
-- Para trocar depois, rode este trecho de novo com a senha nova.
-- ============================================================
insert into public.cdp_acessos (id, token_hash)
values ('familia', encode(sha256(convert_to('TROQUE-ESTA-SENHA-POR-UMA-LONGA', 'utf8')), 'hex'))
on conflict (id) do update set token_hash = excluded.token_hash;
