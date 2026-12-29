# Ligar o CDP ao seu Supabase (o projeto que já existe)

Sua organização **Assisvel** está no plano free e já tem 2 projetos ativos — o limite. Então o
CDP usa um projeto existente, com as tabelas dele **separadas e prefixadas com `cdp_`**.
Nada do que já está lá é alterado.

## Passo a passo (1 minuto)

1. Abra o **SQL Editor** do projeto escolhido:
   https://supabase.com/dashboard/project/_/sql/new
2. Abra o arquivo **`supabase-cdp-ja-configurado.sql`** desta pasta, copie tudo e cole no editor.
   Ele já vem com o token da família preenchido — não precisa editar nada.
3. Clique em **Run**. Devem aparecer as tabelas `cdp_docs` e `cdp_acessos` e as funções
   `cdp_merge` e `cdp_sync`.
4. Em **Project Settings → API**, copie:
   - **Project URL** — algo como `https://xxxxxxxx.supabase.co`
   - a chave **anon / publishable** (pode ser a `sb_publishable_...`)

## No app, em cada aparelho

**Ajustes → Sincronização → Supabase**:

| Campo | O que colar |
|---|---|
| Endereço do projeto | a Project URL |
| Chave anon | a chave publishable |
| Token da família | `cdp-6CNK-CX5J` |

Toque em **Salvar e testar**. O primeiro aparelho envia a base; os outros baixam.

## Se quiser trocar o token depois

Abra o fim do arquivo `supabase.sql` e rode só o trecho `insert ... cdp_acessos ...` com a
senha nova. O token antigo para de funcionar na hora.

## Por que não um projeto novo

O plano free permite 2 projetos ativos por organização e a Assisvel já usa os dois. Para ter um
projeto dedicado ao CDP seria preciso subir a organização para o Pro. Usar um projeto existente
não muda nada para o que já roda nele: as tabelas têm prefixo e as permissões são separadas.
