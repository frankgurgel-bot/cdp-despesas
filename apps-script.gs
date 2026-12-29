/**
 * CDP — Controle de Despesas da Família
 * Backend de sincronização (Google Apps Script + Google Drive)
 *
 * COMO USAR
 * 1. Abra https://script.google.com → Novo projeto
 * 2. Apague o conteúdo e cole este arquivo inteiro
 * 3. Em "Configurações do projeto" → Propriedades do script → adicione:
 *      TOKEN = escolha uma senha longa (a mesma que você digitará no app)
 * 4. Implantar → Nova implantação → Tipo: "App da Web"
 *      Executar como: eu
 *      Quem tem acesso: qualquer pessoa
 * 5. Copie a URL que termina em /exec e cole no app em Ajustes → Sincronização
 *
 * O arquivo cdp.json fica na sua conta do Google Drive (pasta "CDP").
 */

const FILE_NAME = 'cdp.json';
const FOLDER_NAME = 'CDP';

function tokenValido_(t) {
  const esperado = PropertiesService.getScriptProperties().getProperty('TOKEN');
  if (!esperado) return false;
  return String(t || '') === String(esperado);
}

function pasta_() {
  const it = DriveApp.getFoldersByName(FOLDER_NAME);
  if (it.hasNext()) return it.next();
  return DriveApp.createFolder(FOLDER_NAME);
}

function arquivo_() {
  const pasta = pasta_();
  const it = pasta.getFilesByName(FILE_NAME);
  if (it.hasNext()) return it.next();
  return pasta.createFile(FILE_NAME, '{"version":1,"users":[],"centros":[],"subtipos":[],"formas":[],"cartoes":[],"lancamentos":[],"faturasPago":{},"config":{}}', MimeType.PLAIN_TEXT);
}

function lerDados_() {
  try {
    const txt = arquivo_().getBlob().getDataAsString('UTF-8');
    return JSON.parse(txt || 'null');
  } catch (e) {
    return null;
  }
}

function gravarDados_(obj) {
  const f = arquivo_();
  f.setContent(JSON.stringify(obj));
  return true;
}

function resposta_(obj, callback) {
  const corpo = JSON.stringify(obj);
  if (callback) {
    return ContentService.createTextOutput(callback + '(' + corpo + ');')
      .setMimeType(ContentService.MimeType.JAVASCRIPT);
  }
  return ContentService.createTextOutput(corpo).setMimeType(ContentService.MimeType.JSON);
}

function doGet(e) {
  const p = (e && e.parameter) || {};
  const cb = p.callback || '';
  if (!tokenValido_(p.token)) return resposta_({ ok: false, error: 'token inválido' }, cb);

  if (p.action === 'ping') return resposta_({ ok: true, pong: true, em: new Date().toISOString() }, cb);

  if (p.action === 'get') {
    const d = lerDados_();
    return resposta_({ ok: true, data: d, em: (d && d.atualizadoEm) || null }, cb);
  }

  if (p.action === 'save') {
    let delta = {};
    try {
      delta = JSON.parse(Utilities.newBlob(Utilities.base64DecodeWebSafe(p.payload || '')).getDataAsString('UTF-8'));
    } catch (err) {
      return resposta_({ ok: false, error: 'payload inválido' }, cb);
    }
    const em = new Date().toISOString();
    const base = merge_(lerDados_() || {}, delta);
    base.atualizadoEm = em;
    gravarDados_(base);
    return resposta_({ ok: true, em: em }, cb);
  }

  return resposta_({ ok: false, error: 'ação desconhecida' }, cb);
}

function doPost(e) {
  let body = {};
  try {
    body = JSON.parse((e && e.postData && e.postData.contents) || '{}');
  } catch (err) {
    return resposta_({ ok: false, error: 'corpo inválido' });
  }
  if (!tokenValido_(body.token)) return resposta_({ ok: false, error: 'token inválido' });
  if (body.action === 'save') {
    if (!body.data || typeof body.data !== 'object') return resposta_({ ok: false, error: 'sem dados' });
    const em = new Date().toISOString();
    const base = merge_(lerDados_() || {}, body.data);
    base.atualizadoEm = em;
    gravarDados_(base);
    return resposta_({ ok: true, em: em });
  }
  return resposta_({ ok: false, error: 'ação desconhecida' });
}

/* Mescla um delta (só o que mudou) na base guardada. */
function merge_(base, delta) {
  const COLS = ['users', 'centros', 'subtipos', 'formas', 'cartoes', 'lancamentos'];
  COLS.forEach(function (k) {
    if (!delta[k] || !delta[k].length) return;
    const map = {};
    (base[k] || []).forEach(function (x) { map[x.id] = x; });
    delta[k].forEach(function (x) {
      const ex = map[x.id];
      if (!ex || String(x.updatedAt || '') > String(ex.updatedAt || '')) map[x.id] = x;
    });
    base[k] = Object.keys(map).map(function (id) { return map[id]; });
  });

  base.faturasPago = base.faturasPago || {};
  Object.keys(delta.faturasPago || {}).forEach(function (k) {
    const inc = delta.faturasPago[k], cur = base.faturasPago[k];
    const a = (inc && inc.ts) || '', b = (cur && cur.ts) || '';
    if (!cur || a > b) base.faturasPago[k] = inc;
  });

  base.deleted = base.deleted || [];
  (delta.deleted || []).forEach(function (d) {
    COLS.forEach(function (k) {
      base[k] = (base[k] || []).filter(function (x) { return x.id !== d.id; });
    });
    delete base.faturasPago[d.id];
    if (!base.deleted.some(function (x) { return x.id === d.id; })) base.deleted.push(d);
  });
  if (base.deleted.length > 800) base.deleted = base.deleted.slice(-800);

  base.version = 1;
  return base;
}
