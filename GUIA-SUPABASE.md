# CDP no Supabase — já configurado

O projeto Supabase **CDP** já está pronto e o app já vem apontado para ele.
Não há nada para rodar: basta abrir o app e usar.

| Item | Valor |
|---|---|
| Projeto | CDP (`fleedsgxsnrfrbmubcof`, região São Paulo) |
| Project URL | `https://fleedsgxsnrfrbmubcof.supabase.co` |
| Chave anon (publishable) | `sb_publishable_0-Pr2lJ8eqH7kosM19cmtw_sAAk14Qr` |
| Token da família | `SEU-TOKEN-DA-FAMILIA` |

## Como a base fica protegida

- As tabelas `cdp_docs` e `cdp_acessos` têm RLS ligado e **sem policy**: ninguém lê nem grava
  nelas diretamente, nem com a chave anon.
- Quem lê e grava é a função `cdp_sync`, que confere o **token da família** dentro do banco.
  Sem o token, a resposta é `token inválido`.
- A chave anon é pública por natureza (ela vai no app). O segredo é o token.

## Em cada aparelho

O app já sai conectado nas instalações novas. Se em algum aparelho ele estiver em modo local:

**Ajustes → Sincronização → Supabase** e confira os três campos da tabela acima →
**Salvar e testar**.

## Trocar o token (se quiser)

Rode no SQL Editor:

```sql
insert into public.cdp_acessos (id, token_hash)
values ('familia', encode(sha256(convert_to('NOVA-SENHA', 'utf8')), 'hex'))
on conflict (id) do update set token_hash = excluded.token_hash;
```

Depois é só atualizar o token em Ajustes, em cada aparelho. O token antigo para na hora.

## Se um dia quiser apagar tudo do CDP

```sql
drop function if exists public.cdp_sync(text, jsonb);
drop function if exists public.cdp_merge(jsonb, jsonb);
drop table if exists public.cdp_docs;
drop table if exists public.cdp_acessos;
```
