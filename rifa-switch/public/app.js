(function () {
  'use strict';
  const $ = id => document.getElementById(id);
  const pad = n => String(n).padStart(3, '0');
  const fmt = n => '$' + Number(n).toLocaleString('es-CO');
  const LABEL = { free: 'Disponible', seleccionada: 'Seleccionada', pendiente: 'Pendiente de verificación', pagada: 'Pagada' };
  const CELL = { seleccionada: 'sel', pendiente: 'pend', pagada: 'paid' };
  const PILL = { free: 'p-free', seleccionada: 'p-sel', pendiente: 'p-pend', pagada: 'p-paid' };

  let config = { total: 400, precio: 20000, pago: '', whatsapp: '', seleccionHoras: 24 };
  let boletas = {};        // n -> {estado, nombre, mia, motivo, vence}
  let adminRows = {};      // n -> fila completa (solo organizador)
  let me = null;
  let openNum = null, pendingAfterLogin = null;
  const cells = [];
  let lastSig = '';
  const sigOf = n => JSON.stringify([boletas[n] || null, adminRows[n] || null, me ? me.id : 0]);

  // ---------- API ----------
  async function api(path, body) {
    const opt = body === undefined ? { credentials: 'same-origin' }
      : { method: 'POST', credentials: 'same-origin', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(body) };
    const r = await fetch(path, opt);
    let data = {};
    try { data = await r.json(); } catch (e) {}
    if (!r.ok) { const err = new Error(data.error || 'Algo salió mal. Intenta de nuevo.'); err.status = r.status; throw err; }
    return data;
  }

  // ---------- helpers ----------
  function el(tag, attrs, ...kids) {
    const e = document.createElement(tag);
    for (const k in (attrs || {})) {
      const v = attrs[k]; if (v == null || v === false) continue;
      if (k === 'class') e.className = v;
      else if (k.startsWith('on')) e.addEventListener(k.slice(2), v);
      else e.setAttribute(k, v === true ? '' : v);
    }
    kids.flat().forEach(k => k != null && e.append(k.nodeType ? k : String(k)));
    return e;
  }
  function toast(msg) { const t = $('toast'); t.textContent = msg; t.hidden = false; clearTimeout(toast.t); toast.t = setTimeout(() => t.hidden = true, 3500); }
  function stateOf(n) { return boletas[n] ? boletas[n].estado : 'free'; }

  // ---------- render ----------
  function buildBoard() {
    const board = $('board'); board.textContent = ''; cells.length = 0;
    for (let i = 0; i < config.total; i++) {
      const b = el('button', { class: 'cell', type: 'button', 'data-n': i, onclick: () => openSheet(i) }, pad(i));
      board.append(b); cells.push(b);
    }
  }

  function render() {
    const c = { free: 0, seleccionada: 0, pendiente: 0, pagada: 0 };
    cells.forEach((cell, i) => {
      const s = stateOf(i); c[s]++;
      const mine = boletas[i] && boletas[i].mia;
      cell.className = 'cell' + (s === 'free' ? '' : ' ' + CELL[s]) + (mine ? ' mine' : '');
      cell.setAttribute('aria-label', 'Boleta ' + pad(i) + ': ' + LABEL[s] + (mine ? ', tuya' : ''));
    });
    const T = config.total;
    $('c-free').textContent = c.free; $('c-sel').textContent = c.seleccionada;
    $('c-pend').textContent = c.pendiente; $('c-paid').textContent = c.pagada;
    $('raised').textContent = fmt(c.pagada * config.precio);
    $('b-paid').style.width = (c.pagada / T * 100) + '%';
    $('b-pend').style.width = (c.pendiente / T * 100) + '%';
    $('b-sel').style.width = (c.seleccionada / T * 100) + '%';
    $('priceTxt').textContent = fmt(config.precio);
    $('totalTxt').textContent = T; $('totalTag').textContent = T;
    $('horasTxt').textContent = config.seleccionHoras > 0 ? ' por ' + config.seleccionHoras + ' horas' : '';
    $('payinfo').textContent = config.pago || 'El organizador publicará aquí los datos de pago.';
    renderWho(); renderMine(); renderAdmin();
    if (typeof openNum === 'number' && sigOf(openNum) !== lastSig) drawSheet();
  }

  function renderWho() {
    const w = $('who'); w.textContent = '';
    if (me) {
      w.append(el('span', null, 'Hola, ' + me.nombre.split(' ')[0] + (me.admin ? ' (organizador)' : '')),
        el('button', { class: 'btn ghost', type: 'button', onclick: logout }, 'Cerrar sesión'));
    } else {
      w.append(el('button', { class: 'btn ghost', type: 'button', onclick: () => openAuth('login') }, 'Iniciar sesión'),
        el('button', { class: 'btn', type: 'button', onclick: () => openAuth('registro') }, 'Registrarme'));
    }
  }

  function renderMine() {
    const mine = Object.keys(boletas).filter(n => boletas[n].mia).map(Number).sort((a, b) => a - b);
    $('myBox').hidden = !me || me.admin || !mine.length;
    const list = $('mylist'); list.textContent = '';
    mine.forEach(n => {
      const b = boletas[n];
      const hint = b.estado === 'seleccionada' ? (b.motivo ? 'Rechazado: sube otro comprobante' : 'Falta subir el comprobante')
        : b.estado === 'pendiente' ? 'En verificación' : 'Pago verificado';
      list.append(el('button', { class: 'mine-card', type: 'button', onclick: () => openSheet(n) },
        el('b', { class: 'n ' + PILL[b.estado] }, pad(n)), el('span', null, LABEL[b.estado], el('small', null, hint))));
    });
  }

  function renderAdmin() {
    $('adminBox').hidden = !(me && me.admin);
    if (!(me && me.admin)) return;
    const fill = (id, st, empty) => {
      const box = $(id); box.textContent = '';
      const ns = Object.keys(adminRows).filter(n => adminRows[n].estado === st).map(Number).sort((a, b) => a - b);
      if (!ns.length) box.append(el('p', { class: 'small', style: 'margin:0' }, empty));
      ns.forEach(n => {
        const r = adminRows[n];
        box.append(el('button', { class: 'pitem', type: 'button', onclick: () => openSheet(n) },
          el('b', { class: 'n ' + PILL[st] }, pad(n)), el('span', null, r.nombre_pagador || r.nombre_usuario)));
      });
    };
    fill('plist', 'pendiente', 'No hay pagos por verificar.');
    fill('slist', 'seleccionada', 'No hay boletas apartadas sin comprobante.');
  }

  // ---------- carga ----------
  async function load() {
    try {
      const data = await api('/api/boletas');
      const totalChanged = data.config.total !== config.total || !cells.length;
      config = data.config;
      boletas = {}; data.boletas.forEach(b => boletas[b.n] = b);
      if (me && me.admin) {
        const a = await api('/api/admin/boletas');
        adminRows = {}; a.boletas.forEach(r => adminRows[r.numero] = r);
      }
      if (totalChanged) buildBoard();
      render();
    } catch (e) { toast('No se pudo cargar el tablero. Revisa tu conexión.'); }
  }

  // ---------- sheet ----------
  function openSheet(n) { openNum = n; $('scrim').hidden = false; drawSheet(); }
  function closeSheet() { openNum = null; $('scrim').hidden = true; }
  $('scrim').addEventListener('click', e => { if (e.target === $('scrim')) closeSheet(); });
  document.addEventListener('keydown', e => { if (e.key === 'Escape' && openNum !== null) closeSheet(); });

  function header(title, pill) {
    return el('header', null,
      el('div', { style: 'display:grid;gap:8px' }, el('div', { class: 'ticket', id: 'sheetTitle' }, title), pill || null),
      el('button', { class: 'x', type: 'button', 'aria-label': 'Cerrar', onclick: closeSheet }, '×'));
  }

  function drawSheet() {
    if (typeof openNum === 'string') return; // formularios de cuenta se dibujan aparte
    lastSig = sigOf(openNum);
    const n = openNum, s = stateOf(n), b = boletas[n] || {};
    const sh = $('sheet'); sh.textContent = '';
    sh.append(header(pad(n), el('span', { class: 'pill ' + PILL[s] }, LABEL[s])));
    if (me && me.admin) return drawAdmin(sh, n, s);

    if (s === 'free') {
      sh.append(el('p', null, 'Esta boleta está libre. Al seleccionarla queda apartada a tu nombre mientras pagas ' + fmt(config.precio) + ' y subes el comprobante.'));
      const btn = el('button', { class: 'btn', type: 'button' }, me ? 'Seleccionar boleta ' + pad(n) : 'Regístrate o inicia sesión para seleccionarla');
      btn.addEventListener('click', async () => {
        if (!me) { pendingAfterLogin = n; openAuth('registro'); return; }
        btn.disabled = true; btn.textContent = 'Apartando…';
        try { await api('/api/boletas/' + n + '/seleccionar', {}); toast('Boleta ' + pad(n) + ' apartada. Ahora paga y sube tu comprobante.'); await load(); }
        catch (e) { toast(e.message); await load(); }
      });
      sh.append(el('div', { class: 'actions' }, btn));
      return;
    }
    if (b.nombre) sh.append(el('dl', { class: 'kv' }, el('dt', null, 'A nombre de'), el('dd', null, b.nombre)));
    if (!b.mia) {
      sh.append(el('p', null, s === 'seleccionada' ? 'Otra persona apartó esta boleta y está pendiente de pagar. Escoge otro número.'
        : s === 'pendiente' ? 'Esta boleta tiene un comprobante en revisión.' : 'Pago verificado. Esta boleta participa en la rifa.'));
      return;
    }
    if (s === 'seleccionada') {
      if (b.motivo) sh.append(el('p', { class: 'err' }, 'El organizador rechazó el comprobante anterior: ' + b.motivo + '. Sube uno nuevo.'));
      if (b.vence) sh.append(el('p', { class: 'small' }, 'Si no subes el comprobante antes del ' + new Date(b.vence).toLocaleString('es-CO', { dateStyle: 'medium', timeStyle: 'short' }) + ', la boleta se libera.'));
      if (config.pago) sh.append(el('div', { style: 'display:grid;gap:4px' }, el('strong', { style: 'font-size:13px' }, 'Datos de pago'), el('p', { class: 'payinfo' }, config.pago)));
      sh.append(payForm(n));
    } else if (s === 'pendiente') {
      sh.append(el('p', null, 'Recibimos tu comprobante. El organizador lo revisará y la boleta pasará a Pagada.'));
    } else {
      sh.append(el('p', null, 'Pago verificado. ¡Mucha suerte!'));
    }
  }

  function payForm(n) {
    const f = el('form', { style: 'display:grid;gap:14px' });
    const name = el('input', { type: 'text', id: 'payName', autocomplete: 'name', placeholder: 'Nombre completo de quien paga' });
    name.value = me ? me.nombre : '';
    const file = el('input', { type: 'file', id: 'payFile', accept: 'image/*' });
    const inner = el('div', { style: 'display:grid;gap:6px;place-items:center' });
    let img = null;
    const paint = () => {
      inner.textContent = '';
      if (img) inner.append(el('img', { src: img, alt: 'Vista previa del comprobante' }), el('span', null, 'Toca para cambiar la imagen'));
      else inner.append(el('strong', { style: 'color:var(--ink)' }, 'Subir comprobante'), el('span', null, 'Foto o captura de pantalla del pago (JPG o PNG)'));
    };
    paint();
    const err = el('p', { class: 'err' });
    file.addEventListener('change', async () => {
      const fl = file.files && file.files[0]; if (!fl) return;
      if (!fl.type.startsWith('image/')) { err.textContent = 'Sube una imagen (foto o captura). Los PDF no se aceptan.'; return; }
      err.textContent = 'Procesando imagen…';
      try { img = await compress(fl); err.textContent = ''; paint(); } catch (e) { err.textContent = 'No se pudo leer la imagen. Intenta con otra.'; }
    });
    const submit = el('button', { class: 'btn', type: 'submit' }, 'Enviar comprobante');
    const release = el('button', { class: 'btn ghost', type: 'button' }, 'Soltar boleta');
    release.addEventListener('click', async () => {
      try { await api('/api/boletas/' + n + '/soltar', {}); toast('Soltaste la boleta ' + pad(n) + '.'); closeSheet(); await load(); } catch (e) { toast(e.message); }
    });
    f.append(
      el('div', { class: 'field' }, el('label', { for: 'payName' }, 'Nombre de quien paga'), name),
      el('label', { class: 'drop', for: 'payFile' }, inner, file), err,
      el('div', { class: 'actions' }, submit, release));
    f.addEventListener('submit', async e => {
      e.preventDefault();
      if (name.value.trim().length < 3) { err.textContent = 'Escribe el nombre de la persona que paga.'; return; }
      if (!img) { err.textContent = 'Falta la imagen del comprobante.'; return; }
      submit.disabled = true; submit.textContent = 'Enviando…';
      try { await api('/api/boletas/' + n + '/comprobante', { nombre_pagador: name.value.trim(), imagen: img }); toast('Comprobante enviado. Queda pendiente de verificación.'); await load(); }
      catch (e2) { err.textContent = e2.message; submit.disabled = false; submit.textContent = 'Enviar comprobante'; }
    });
    return f;
  }

  function compress(file) {
    return new Promise((res, rej) => {
      const url = URL.createObjectURL(file); const im = new Image();
      im.onload = () => {
        let max = 1600, q = 0.8, out = '';
        for (let i = 0; i < 6; i++) {
          const k = Math.min(1, max / Math.max(im.width, im.height));
          const c = document.createElement('canvas'); c.width = Math.round(im.width * k); c.height = Math.round(im.height * k);
          const ctx = c.getContext('2d'); ctx.fillStyle = '#fff'; ctx.fillRect(0, 0, c.width, c.height); ctx.drawImage(im, 0, 0, c.width, c.height);
          out = c.toDataURL('image/jpeg', q);
          if (out.length < 1500000) break; max *= 0.8; q = Math.max(0.5, q - 0.08);
        }
        URL.revokeObjectURL(url); res(out);
      };
      im.onerror = () => { URL.revokeObjectURL(url); rej(new Error('bad')); };
      im.src = url;
    });
  }

  // ---------- organizador ----------
  function drawAdmin(sh, n, s) {
    const r = adminRows[n];
    if (!r) { sh.append(el('p', null, 'Boleta libre. Los participantes la apartan desde su cuenta.')); return; }
    const kv = el('dl', { class: 'kv' },
      el('dt', null, 'Usuario'), el('dd', null, r.nombre_usuario),
      el('dt', null, 'Celular'), el('dd', null, '+' + r.telefono));
    if (r.nombre_pagador) kv.append(el('dt', null, 'Pagó'), el('dd', null, r.nombre_pagador));
    kv.append(el('dt', null, 'Apartada'), el('dd', null, new Date(r.seleccionada_en).toLocaleString('es-CO')));
    if (r.enviada_en) kv.append(el('dt', null, 'Comprobante'), el('dd', null, new Date(r.enviada_en).toLocaleString('es-CO')));
    if (r.verificada_en) kv.append(el('dt', null, 'Verificada'), el('dd', null, new Date(r.verificada_en).toLocaleString('es-CO')));
    if (r.motivo_rechazo) kv.append(el('dt', null, 'Rechazo'), el('dd', null, r.motivo_rechazo));
    sh.append(kv);
    if (r.comprobante) {
      sh.append(el('a', { href: '/api/admin/comprobante/' + n, target: '_blank', rel: 'noopener' },
        el('img', { class: 'receipt', src: '/api/admin/comprobante/' + n + '?t=' + (r.enviada_en || 0), alt: 'Comprobante de la boleta ' + pad(n) })));
    }
    const act = async (path, body, msg) => {
      try { await api('/api/admin/boletas/' + n + '/' + path, body || {}); toast(msg); await load(); } catch (e) { toast(e.message); }
    };
    const actions = el('div', { class: 'actions' });
    if (s === 'pendiente') {
      const reason = el('input', { type: 'text', id: 'rej', placeholder: 'Motivo si rechazas (ej. monto incorrecto)' });
      actions.append(
        el('button', { class: 'btn ok', type: 'button', style: 'background:var(--paid);color:var(--paid-ink)', onclick: () => act('verificar', null, 'Boleta ' + pad(n) + ' marcada como pagada.') }, 'Verificar pago'),
        el('button', { class: 'btn ghost', type: 'button', onclick: () => act('rechazar', { motivo: reason.value }, 'Comprobante rechazado.') }, 'Rechazar comprobante'));
      sh.append(actions, el('div', { class: 'field' }, reason));
    } else if (s === 'pagada') {
      actions.append(el('button', { class: 'btn ghost', type: 'button', onclick: () => act('pendiente', null, 'La boleta volvió a pendiente.') }, 'Volver a pendiente'));
      sh.append(actions);
    }
    const conf = el('div', { class: 'confirm', style: 'display:grid;gap:8px' });
    const ask = () => {
      conf.textContent = '';
      conf.append(el('p', null, '¿Liberar la boleta ' + pad(n) + '? Se borran el apartado y el comprobante.'),
        el('div', { class: 'actions' },
          el('button', { class: 'btn', type: 'button', onclick: async () => { await act('liberar', null, 'Boleta ' + pad(n) + ' liberada.'); closeSheet(); } }, 'Sí, liberar'),
          el('button', { class: 'btn ghost', type: 'button', onclick: () => drawSheet() }, 'Cancelar')));
    };
    conf.append(el('button', { class: 'btn ghost', type: 'button', onclick: ask }, 'Liberar boleta'));
    sh.append(conf);
  }

  // ---------- cuenta ----------
  function openAuth(mode) {
    openNum = 'auth'; $('scrim').hidden = false;
    const sh = $('sheet'); sh.textContent = '';
    sh.append(el('header', null, el('h3', { id: 'sheetTitle', style: 'font-size:22px' }, mode === 'login' ? 'Iniciar sesión' : 'Crear cuenta'),
      el('button', { class: 'x', type: 'button', 'aria-label': 'Cerrar', onclick: closeSheet }, '×')));
    const tabs = el('div', { class: 'tabs', role: 'tablist' },
      el('button', { type: 'button', role: 'tab', 'aria-selected': mode === 'registro' ? 'true' : 'false', onclick: () => openAuth('registro') }, 'Registrarme'),
      el('button', { type: 'button', role: 'tab', 'aria-selected': mode === 'login' ? 'true' : 'false', onclick: () => openAuth('login') }, 'Ya tengo cuenta'));
    const f = el('form', { style: 'display:grid;gap:12px' });
    const nombre = el('input', { type: 'text', id: 'authName', autocomplete: 'name', placeholder: 'Nombre y apellido' });
    const tel = el('input', { type: 'tel', id: 'authTel', autocomplete: 'tel', inputmode: 'numeric', placeholder: 'Ej. 3001234567' });
    const pass = el('input', { type: 'password', id: 'authPass', autocomplete: mode === 'login' ? 'current-password' : 'new-password', placeholder: 'Mínimo 6 caracteres' });
    const err = el('p', { class: 'err' });
    const submit = el('button', { class: 'btn', type: 'submit' }, mode === 'login' ? 'Entrar' : 'Crear cuenta');
    if (mode === 'registro') f.append(el('div', { class: 'field' }, el('label', { for: 'authName' }, 'Nombre completo'), nombre));
    f.append(
      el('div', { class: 'field' }, el('label', { for: 'authTel' }, 'Celular'), tel),
      el('div', { class: 'field' }, el('label', { for: 'authPass' }, 'Contraseña'), pass),
      err, el('div', { class: 'actions' }, submit));
    f.addEventListener('submit', async e => {
      e.preventDefault(); err.textContent = '';
      submit.disabled = true;
      try {
        const body = { telefono: tel.value, password: pass.value };
        if (mode === 'registro') body.nombre = nombre.value;
        const r = await api(mode === 'login' ? '/api/login' : '/api/registro', body);
        me = r.usuario;
        toast(mode === 'login' ? 'Bienvenido de nuevo.' : 'Cuenta creada.');
        const next = pendingAfterLogin; pendingAfterLogin = null;
        closeSheet(); await load();
        if (next !== null && !me.admin) openSheet(next);
      } catch (e2) { err.textContent = e2.message; submit.disabled = false; }
    });
    sh.append(tabs, f);
    setTimeout(() => (mode === 'registro' ? nombre : tel).focus(), 50);
  }

  async function logout() {
    try { await api('/api/logout', {}); } catch (e) {}
    me = null; adminRows = {}; toast('Sesión cerrada.'); await load();
  }

  // ---------- inicio ----------
  (async () => {
    try { me = (await api('/api/yo')).usuario; } catch (e) {}
    await load();
    setInterval(() => { if (!document.hidden) load(); }, 15000);
  })();
})();
