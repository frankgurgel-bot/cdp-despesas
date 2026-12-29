# CDP — Controle de Despesas Pessoais da Família

App de despesas da família que roda no **celular (Android/iPhone)** e no **computador (Windows/Mac)**,
com uma única base de dados e lançamentos identificados por usuário.

Arquivos desta pasta:

| Arquivo | Para que serve |
|---|---|
| `apps.html` | O aplicativo inteiro (interface + dados + relatórios). É este que você abre. |
| `manifest.webmanifest`, `sw.js`, `icon.svg`, `icon-192.png`, `icon-512.png` | Fazem o app ser instalável (ícone na tela inicial) e funcionar offline. |
| `index.html` | Mesmo app, com o nome que o site precisa para abrir no endereço raiz. |
| `supabase.sql` | Banco da sincronização no Supabase (rodar uma vez no SQL Editor). |
| `apps-script.gs` | Alternativa de sincronização (Google Apps Script + Google Drive). |

**Endereço publicado:** https://frankgurgel-bot.github.io/cdp-despesas/

---

## 1. Abrir o app

**Opção A — instalar a partir de um endereço (recomendado)**
1. Publique esta pasta num endereço https. Duas formas fáceis e gratuitas:
   - **Netlify Drop** (`app.netlify.com/drop`): arraste a pasta inteira, ele devolve um link.
   - **Cloudflare Pages** ou **GitHub Pages**: suba os arquivos e ative o site.
   > O Supabase **não** hospeda o HTML (ele entrega arquivos `.html` como texto puro, por
   > segurança). Use o Supabase para o banco e um destes serviços para o endereço do app.
2. Abra o link no celular e no computador.
3. Instale:
   - **Android (Chrome)**: menu ⋮ → *Adicionar à tela inicial*.
   - **iPhone (Safari)**: Compartilhar → *Adicionar à Tela de Início*.
   - **Windows/Mac (Chrome/Edge)**: ícone de instalação na barra de endereço (ou ⋮ → *Instalar CDP*).

**Opção B — abrir direto o arquivo**
Dê dois cliques em `apps.html` (abre no navegador). Funciona sem internet, mas cada aparelho fica
com a sua base separada — use *Ajustes → Backup/Restaurar* ou configure a nuvem (item 3).

---

## 2. Como o controle funciona

- **Usuários**: uma base única para a família toda, e cada lançamento guarda *quem* gastou.
  O botão no topo à direita mostra o usuário atual e permite trocar (útil no celular compartilhado).
- **Centros de custo**: o “de onde saiu o dinheiro” — ex.: *Cartão 1*, *Conta Corrente*, *Dinheiro*.
- **Subtipos**: o “com o quê” — ex.: *Supermercado*, *Moradia*, *Transporte*.
  Um subtipo pode ser liberado para todos os centros ou só para alguns.
- **Formas de pagamento**: PIX, Dinheiro, Cartão de Débito, Cartão de Crédito, Transferência, Boleto
  (dá para criar outras, como *Vale alimentação*).
- **Regra do supermercado**: a despesa é sempre *Centro de custo + Subtipo + Forma de pagamento*.
  Então “Supermercado” em PIX, em dinheiro e no crédito aparece separado em cada totalização,
  e somado no total do subtipo.
- **Cartões e faturas**: cada cartão tem fechamento, vencimento e limite. A compra no crédito entra
  na fatura pela **competência** (mês da fatura), não pela data da compra. Parcelamentos são
  divididos automaticamente em uma parcela por mês.

---

## 3. Usar a mesma base no celular e no computador

### 3.1 Supabase (recomendado)

1. No seu projeto: **SQL Editor → New query**, cole todo o **`supabase.sql`** e clique em **Run**.
2. No fim do arquivo, troque `TROQUE-ESTA-SENHA-POR-UMA-LONGA` pela senha da família e rode
   aquele trecho sozinho. É o **token** que o app pede — a mesma senha em todos os aparelhos.
3. Em **Project Settings → API**, copie a **Project URL** e a chave **anon public**.
   (A chave *service_role* nunca vai no app: ela ignora a segurança do banco.)
4. No app: **Ajustes → Sincronização → Supabase**, cole endereço, chave anon e token,
   e toque em **Salvar e testar**. Repita em cada aparelho.

Como funciona: o app manda só o que mudou e recebe a base já mesclada. Em conflito vence o
registro mais recente; exclusões são lembradas para não voltarem de outro aparelho. Quem lê e
grava é a função `cdp_sync`, que confere o token dentro do banco — as tabelas ficam com RLS
ligado e sem policy, então a chave anon sozinha não abre nada.

### 3.2 Alternativa: Google Drive

Cole o `apps-script.gs` em `script.google.com`, crie a propriedade `TOKEN`, implante como
App da Web (executar como *eu*, acesso *qualquer pessoa*) e cole o endereço `/exec` em
**Ajustes → Google Drive**. A base fica num arquivo `cdp.json` na pasta CDP do seu Drive.

### 3.3 Backup em arquivo (manual)

**Ajustes → Baixar backup (.json)** num aparelho e **Restaurar backup** no outro.
O `.csv` serve para abrir os lançamentos no Excel/Google Sheets.

---

## 4. Relatórios

**Despesas** (aba): filtros por período, usuário, centro de custo, subtipo, forma de pagamento,
cartão e tipo; totais por forma de pagamento, por usuário e por centro de custo; lista com edição
e exclusão de cada lançamento. O filtro *Período pela* escolhe entre **data do lançamento** e
**competência** (mês da fatura).

**Relatórios** (aba):
1. **Curva de evolução** — despesas por mês, trimestre, semestre ou ano.
2. **Comparativo por período e forma de pagamento** — matriz período × forma, com totais.
3. **Evolução mês a mês — variação** — diferença em R$ e em % contra o período anterior.
4. **Totais por subtipo e forma de pagamento** — cada subtipo com o quanto foi pago em PIX,
   dinheiro, débito, crédito etc. (é a totalização exigida para *Supermercado*).
5. **Por usuário** — quanto cada pessoa lançou, com participação %.
6. **Detalhamento** — todos os lançamentos do período.

Botões **CSV** (planilha) e **PDF** (imprimir/salvar em PDF pelo navegador).

**Faturas** (aba): fatura de cada cartão por competência, total por usuário, marcação de
“fatura paga” e atalho para lançar uma nova compra naquele cartão.

---

## 5. Onde ficam os dados

No próprio aparelho (armazenamento do navegador) e, com a sincronização ligada, no seu projeto
Supabase ou no arquivo `cdp.json` do seu Google Drive. Nada vai para terceiros.

> Faça um **backup .json** de vez em quando. Limpar os dados do navegador apaga a base local.
