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

## 1. Abrir e instalar o app

**Endereço:** https://frankgurgel-bot.github.io/cdp-despesas/

Abra no celular e no computador. Não precisa procurar o menu do navegador: o app tem um
botão **Instalar** no topo (e outro em Ajustes) que já mostra o passo certo para o seu aparelho.

- **Android (Chrome):** toque em **Instalar no Android** → confirme. O ícone do CDP vai para a
  tela inicial e o app abre em tela cheia.
- **iPhone/iPad (Safari):** toque em **Instalar no iPhone** → o app mostra o caminho:
  **Compartilhar** → **Adicionar à Tela de Início**. No iPhone, só o Safari instala.
- **Windows (Chrome/Edge):** toque em **Instalar no Windows** → ícone de instalação na barra de
  endereço (ou ⋮ → Instalar CDP). Fica no Menu Iniciar e na área de trabalho.
- **Mac (Chrome/Edge):** toque em **Instalar no Mac** → fica no Launchpad/Dock. No Safari 17+:
  menu **Arquivo** → **Adicionar ao Dock**.

Instalado, o app abre com ícone próprio, em janela própria e **funciona sem internet**.

**Sem instalar?** Funciona igual no navegador: abra o endereço e use.

> Se você abrir o `apps.html` direto do computador (dois cliques), o app roda offline, mas cada
> aparelho fica com a base separada. Para a base comum da família, use o endereço acima.

---

## 1.1 Entrar: e-mail e senha

A base é comum à família, mas **só abre com o e-mail e a senha de alguém**. O conteúdo fica
cifrado (AES-GCM 256) no aparelho e no Supabase — sem a senha, nem o banco consegue ler.

> **Importante:** o usuário do app **não é** o usuário do Supabase. Criar um usuário no painel do
> Supabase serve para administrar o banco; o app tem as próprias pessoas e senhas, cadastradas
> dentro dele. O e-mail do app é só o identificador do login.

**Primeira vez (você):**
1. Abra o app → **Criar a base da família**.
2. Digite nome, **e-mail** e uma senha (mínimo 8 caracteres).
3. **Guarde o código de recuperação**: é a única forma de reabrir a base se todos esquecerem as
   senhas. Baixe o arquivo ou anote em lugar seguro.

**Cadastrar as outras pessoas (administrador):**
1. **Cadastros → Usuários**: nome, **e-mail** e o papel (membro ou administrador) → **Cadastrar pessoa**.
2. Na linha da pessoa, toque em **senha** e crie uma senha provisória.
3. Passe a senha para ela por um canal seguro; ela troca em **Ajustes → Trocar minha senha**.

**Entrar em outro aparelho:** abra o endereço, digite **e-mail e senha**. A base baixa sozinha.

**Esqueceu a senha:** na tela de entrada, **Esqueci a senha** → código de recuperação → novo e-mail e
nova senha. O administrador também pode redefinir a senha de qualquer pessoa em Cadastros → Usuários → **senha**.

**Errou o e-mail de alguém?** Cadastros → Usuários → botão **✎** na linha da pessoa: dá para corrigir
nome e e-mail (também serve para dar e-mail a quem foi cadastrado antes, só com nome).

**Sair:** botão ⏻ no topo (ou Ajustes → Sair). A base local continua guardada e cifrada.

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

### 3.1 Supabase (já configurado)

O app já vem apontado para o projeto **CDP** no Supabase. Nas instalações novas não há nada a
fazer: abra, crie seu usuário e lance.

Se em algum aparelho ele estiver em modo local, abra **Ajustes → Sincronização → Supabase** e
confira:

| Campo | Valor |
|---|---|
| Endereço do projeto | `https://fleedsgxsnrfrbmubcof.supabase.co` |
| Chave anon | `sb_publishable_0-Pr2lJ8eqH7kosM19cmtw_sAAk14Qr` |
| Token da família | `SEU-TOKEN-DA-FAMILIA` |

Toque em **Salvar e testar**. O primeiro aparelho envia a base; os outros baixam.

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
