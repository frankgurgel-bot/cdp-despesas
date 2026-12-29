# Publicar o CDP na internet

Duas coisas separadas: **onde o app mora** (o endereço https) e **onde ficam os dados** (Supabase).

> O Supabase não hospeda o site: ele entrega arquivos `.html` como texto puro, por segurança
> (documentação do Supabase, "Serving assets from Storage"). Ele guarda os dados; o endereço
> do app vem de um host estático.

---

## Parte 1 — o banco (Supabase), 3 minutos

1. No projeto: **SQL Editor → New query** → cole todo o `supabase.sql` → **Run**.
2. No fim do arquivo, troque `TROQUE-ESTA-SENHA-POR-UMA-LONGA` pela senha da família e rode
   só aquele trecho. Essa senha é o **token** que o app pede.
3. **Project Settings → API**: copie **Project URL** e a chave **anon public**.

No app, em cada aparelho: **Ajustes → Sincronização → Supabase** → cole os dois valores e o
token → **Salvar e testar**. O primeiro aparelho envia a base; os outros baixam.

A chave *service_role* nunca vai no app. A chave anon é pública por natureza: quem decide é a
função `cdp_sync`, que confere o token dentro do banco. As tabelas ficam com RLS sem policy,
então a chave anon sozinha não lê nem grava nada.

---

## Parte 2 — o endereço do app, 2 minutos

Use o arquivo **`cdp-publicar.zip`** (já contém só o que o site precisa: `index.html`,
`apps.html`, manifest, service worker e ícones).

### Netlify Drop
1. Abra `app.netlify.com/drop`.
2. Arraste o **`cdp-publicar.zip`** (ou a pasta descompactada) para a área indicada.
3. Ele devolve um endereço tipo `https://cdp-familia.netlify.app`. Pronto — esse é o link
   para celular e computador.

### Cloudflare Pages
1. `dash.cloudflare.com` → **Workers & Pages → Create → Pages → Upload assets**.
2. Envie a pasta descompactada e publique. Endereço `https://cdp.pages.dev`.

### GitHub Pages
1. Crie um repositório, envie os arquivos da pasta descompactada.
2. **Settings → Pages → Deploy from branch → main / (root)**.

Depois de publicado, instale em cada aparelho:
- **Android (Chrome)**: menu ⋮ → *Adicionar à tela inicial*.
- **iPhone (Safari)**: Compartilhar → *Adicionar à Tela de Início*.
- **Windows/Mac (Chrome/Edge)**: ícone de instalação na barra de endereço.

---

## Atualizar o app depois

Publique de novo os arquivos (arrastar outra vez no Netlify/Cloudflare). Os dados **não** estão
no site: continuam no aparelho e no Supabase, então atualizar o endereço nunca perde lançamento.
