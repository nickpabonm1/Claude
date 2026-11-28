'use strict';
/*
 * Rifa Switch OLED: servidor con SQLite.
 * Requiere Node.js 22.13 o superior (usa el módulo integrado node:sqlite).
 */
const path = require('node:path');
const fs = require('node:fs');
const crypto = require('node:crypto');
const express = require('express');
const { DatabaseSync } = require('node:sqlite');

// ---------- configuración ----------
const PORT = Number(process.env.PORT || 3000);
const DATA_DIR = path.resolve(process.env.DATA_DIR || path.join(__dirname, 'data'));
const UPLOAD_DIR = path.join(DATA_DIR, 'comprobantes');
const TOTAL = Number(process.env.TOTAL_BOLETAS || 400);
const PRECIO = Number(process.env.PRECIO || 20000);
const SELECCION_HORAS = Number(process.env.SELECCION_HORAS || 24);
const PAGO_INFO = process.env.PAGO_INFO || '';
const WHATSAPP = (process.env.WHATSAPP || '').replace(/\D/g, '');
const COOKIE_SECURE = process.env.COOKIE_SECURE === '1';
const ADMIN_TELEFONO = (process.env.ADMIN_TELEFONO || '').replace(/\D/g, '');
const ADMIN_PASSWORD = process.env.ADMIN_PASSWORD || '';
const SESSION_DAYS = 30;

fs.mkdirSync(UPLOAD_DIR, { recursive: true });

// ---------- base de datos ----------
const db = new DatabaseSync(path.join(DATA_DIR, 'rifa.db'));
db.exec(`
PRAGMA journal_mode = WAL;
PRAGMA foreign_keys = ON;
CREATE TABLE IF NOT EXISTS usuarios (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  nombre TEXT NOT NULL,
  telefono TEXT NOT NULL UNIQUE,
  pass_hash TEXT NOT NULL,
  salt TEXT NOT NULL,
  es_admin INTEGER NOT NULL DEFAULT 0,
  creado INTEGER NOT NULL
);
CREATE TABLE IF NOT EXISTS sesiones (
  token_hash TEXT PRIMARY KEY,
  usuario_id INTEGER NOT NULL REFERENCES usuarios(id) ON DELETE CASCADE,
  expira INTEGER NOT NULL
);
CREATE TABLE IF NOT EXISTS boletas (
  numero INTEGER PRIMARY KEY,
  estado TEXT NOT NULL CHECK (estado IN ('seleccionada','pendiente','pagada')),
  usuario_id INTEGER NOT NULL REFERENCES usuarios(id),
  nombre_pagador TEXT,
  comprobante TEXT,
  motivo_rechazo TEXT,
  seleccionada_en INTEGER NOT NULL,
  enviada_en INTEGER,
  verificada_en INTEGER
);
CREATE INDEX IF NOT EXISTS idx_boletas_usuario ON boletas(usuario_id);
`);

function hashPassword(password, salt) {
  return crypto.scryptSync(password, salt, 64).toString('hex');
}
function checkPassword(password, user) {
  const a = Buffer.from(hashPassword(password, user.salt), 'hex');
  const b = Buffer.from(user.pass_hash, 'hex');
  return a.length === b.length && crypto.timingSafeEqual(a, b);
}
const sha = s => crypto.createHash('sha256').update(s).digest('hex');

// Cuenta de administrador desde variables de entorno
if (ADMIN_TELEFONO && ADMIN_PASSWORD) {
  const salt = crypto.randomBytes(16).toString('hex');
  const existing = db.prepare('SELECT id FROM usuarios WHERE telefono = ?').get(ADMIN_TELEFONO);
  if (existing) {
    db.prepare('UPDATE usuarios SET es_admin = 1, salt = ?, pass_hash = ? WHERE id = ?')
      .run(salt, hashPassword(ADMIN_PASSWORD, salt), existing.id);
  } else {
    db.prepare('INSERT INTO usuarios (nombre, telefono, pass_hash, salt, es_admin, creado) VALUES (?,?,?,?,1,?)')
      .run('Organizador', ADMIN_TELEFONO, hashPassword(ADMIN_PASSWORD, salt), salt, Date.now());
  }
} else {
  console.warn('Aviso: define ADMIN_TELEFONO y ADMIN_PASSWORD para tener una cuenta de organizador.');
}

// Libera boletas seleccionadas que no recibieron comprobante a tiempo
function expirarSelecciones() {
  if (SELECCION_HORAS <= 0) return;
  const limite = Date.now() - SELECCION_HORAS * 3600 * 1000;
  db.prepare("DELETE FROM boletas WHERE estado = 'seleccionada' AND seleccionada_en < ?").run(limite);
}

// ---------- app ----------
const app = express();
app.disable('x-powered-by');
app.set('trust proxy', 1);
app.use(express.json({ limit: '4mb' }));
app.use((req, res, next) => {
  res.setHeader('X-Content-Type-Options', 'nosniff');
  res.setHeader('Referrer-Policy', 'same-origin');
  next();
});
// Las peticiones que cambian datos deben ser JSON (protege contra formularios de otros sitios)
app.use('/api', (req, res, next) => {
  if (req.method !== 'GET' && !req.is('application/json')) return res.status(415).json({ error: 'Formato no válido.' });
  next();
});

function parseCookies(req) {
  const out = {};
  (req.headers.cookie || '').split(';').forEach(p => {
    const i = p.indexOf('=');
    if (i > 0) out[p.slice(0, i).trim()] = decodeURIComponent(p.slice(i + 1).trim());
  });
  return out;
}
function setSession(res, userId) {
  const token = crypto.randomBytes(32).toString('hex');
  const expira = Date.now() + SESSION_DAYS * 86400 * 1000;
  db.prepare('INSERT INTO sesiones (token_hash, usuario_id, expira) VALUES (?,?,?)').run(sha(token), userId, expira);
  res.setHeader('Set-Cookie', `sid=${token}; HttpOnly; SameSite=Lax; Path=/; Max-Age=${SESSION_DAYS * 86400}${COOKIE_SECURE ? '; Secure' : ''}`);
}
app.use((req, res, next) => {
  const sid = parseCookies(req).sid;
  req.user = null;
  if (sid && /^[a-f0-9]{64}$/.test(sid)) {
    const row = db.prepare(`SELECT u.id, u.nombre, u.telefono, u.es_admin, s.expira FROM sesiones s
      JOIN usuarios u ON u.id = s.usuario_id WHERE s.token_hash = ?`).get(sha(sid));
    if (row && row.expira > Date.now()) req.user = row;
  }
  next();
});
const requireUser = (req, res, next) => req.user ? next() : res.status(401).json({ error: 'Inicia sesión para continuar.' });
const requireAdmin = (req, res, next) => req.user && req.user.es_admin ? next() : res.status(403).json({ error: 'Solo el organizador puede hacer esto.' });

// Límite simple de intentos de inicio de sesión por IP
const intentos = new Map();
function limitar(req, res, next) {
  const k = req.ip, now = Date.now();
  const e = intentos.get(k) || { n: 0, t: now };
  if (now - e.t > 15 * 60 * 1000) { e.n = 0; e.t = now; }
  e.n++; intentos.set(k, e);
  if (e.n > 20) return res.status(429).json({ error: 'Demasiados intentos. Espera unos minutos.' });
  next();
}

const limpiarTel = t => String(t || '').replace(/\D/g, '');
const abreviar = full => {
  const p = String(full || '').trim().split(/\s+/).filter(Boolean);
  if (!p.length) return '';
  return p[0] + (p[1] ? ' ' + p[1][0].toUpperCase() + '.' : '');
};
function numeroValido(req, res) {
  const n = Number(req.params.n);
  if (!Number.isInteger(n) || n < 0 || n >= TOTAL) { res.status(400).json({ error: 'Número de boleta no válido.' }); return null; }
  return n;
}
const publicUser = u => u && { id: u.id, nombre: u.nombre, telefono: u.telefono, admin: !!u.es_admin };

// ---------- cuentas ----------
app.post('/api/registro', limitar, (req, res) => {
  const nombre = String(req.body.nombre || '').trim().slice(0, 80);
  const telefono = limpiarTel(req.body.telefono);
  const password = String(req.body.password || '');
  if (nombre.length < 3) return res.status(400).json({ error: 'Escribe tu nombre completo.' });
  if (telefono.length < 7 || telefono.length > 15) return res.status(400).json({ error: 'Escribe un número de celular válido.' });
  if (password.length < 6) return res.status(400).json({ error: 'La contraseña debe tener al menos 6 caracteres.' });
  if (db.prepare('SELECT 1 FROM usuarios WHERE telefono = ?').get(telefono)) return res.status(409).json({ error: 'Ese celular ya está registrado. Inicia sesión.' });
  const salt = crypto.randomBytes(16).toString('hex');
  const r = db.prepare('INSERT INTO usuarios (nombre, telefono, pass_hash, salt, creado) VALUES (?,?,?,?,?)')
    .run(nombre, telefono, hashPassword(password, salt), salt, Date.now());
  setSession(res, Number(r.lastInsertRowid));
  res.json({ usuario: publicUser(db.prepare('SELECT * FROM usuarios WHERE id = ?').get(Number(r.lastInsertRowid))) });
});

app.post('/api/login', limitar, (req, res) => {
  const telefono = limpiarTel(req.body.telefono);
  const user = db.prepare('SELECT * FROM usuarios WHERE telefono = ?').get(telefono);
  if (!user || !checkPassword(String(req.body.password || ''), user)) return res.status(401).json({ error: 'Celular o contraseña incorrectos.' });
  setSession(res, user.id);
  res.json({ usuario: publicUser(user) });
});

app.post('/api/logout', (req, res) => {
  const sid = parseCookies(req).sid;
  if (sid) db.prepare('DELETE FROM sesiones WHERE token_hash = ?').run(sha(sid));
  res.setHeader('Set-Cookie', 'sid=; HttpOnly; SameSite=Lax; Path=/; Max-Age=0');
  res.json({ ok: true });
});

app.get('/api/yo', (req, res) => res.json({ usuario: publicUser(req.user) }));

// ---------- boletas (público) ----------
app.get('/api/boletas', (req, res) => {
  expirarSelecciones();
  const rows = db.prepare(`SELECT b.numero, b.estado, b.usuario_id, b.nombre_pagador, b.motivo_rechazo, b.seleccionada_en, u.nombre AS nombre_usuario
    FROM boletas b JOIN usuarios u ON u.id = b.usuario_id`).all();
  const uid = req.user ? req.user.id : -1;
  res.json({
    config: { total: TOTAL, precio: PRECIO, pago: PAGO_INFO, whatsapp: WHATSAPP, seleccionHoras: SELECCION_HORAS },
    boletas: rows.map(r => {
      const mia = r.usuario_id === uid;
      return {
        n: r.numero, estado: r.estado, mia,
        nombre: abreviar(r.nombre_pagador || r.nombre_usuario),
        motivo: mia ? r.motivo_rechazo : undefined,
        vence: mia && r.estado === 'seleccionada' && SELECCION_HORAS > 0 ? r.seleccionada_en + SELECCION_HORAS * 3600 * 1000 : undefined
      };
    })
  });
});

app.post('/api/boletas/:n/seleccionar', requireUser, (req, res) => {
  const n = numeroValido(req, res); if (n === null) return;
  expirarSelecciones();
  const r = db.prepare("INSERT INTO boletas (numero, estado, usuario_id, seleccionada_en) VALUES (?, 'seleccionada', ?, ?) ON CONFLICT(numero) DO NOTHING")
    .run(n, req.user.id, Date.now());
  if (r.changes === 0) return res.status(409).json({ error: 'Esa boleta ya fue apartada por otra persona.' });
  res.json({ ok: true });
});

app.post('/api/boletas/:n/soltar', requireUser, (req, res) => {
  const n = numeroValido(req, res); if (n === null) return;
  const r = db.prepare("DELETE FROM boletas WHERE numero = ? AND usuario_id = ? AND estado = 'seleccionada'").run(n, req.user.id);
  if (r.changes === 0) return res.status(409).json({ error: 'No puedes soltar esta boleta.' });
  res.json({ ok: true });
});

app.post('/api/boletas/:n/comprobante', requireUser, (req, res) => {
  const n = numeroValido(req, res); if (n === null) return;
  const b = db.prepare('SELECT * FROM boletas WHERE numero = ?').get(n);
  if (!b || b.usuario_id !== req.user.id) return res.status(403).json({ error: 'Esta boleta no es tuya.' });
  if (b.estado !== 'seleccionada') return res.status(409).json({ error: 'Esta boleta ya tiene un comprobante.' });
  const nombre = String(req.body.nombre_pagador || '').trim().slice(0, 80);
  if (nombre.length < 3) return res.status(400).json({ error: 'Escribe el nombre de la persona que paga.' });
  const m = /^data:image\/(jpeg|png|webp);base64,([A-Za-z0-9+/=]+)$/.exec(String(req.body.imagen || ''));
  if (!m) return res.status(400).json({ error: 'Adjunta una imagen del comprobante (JPG o PNG).' });
  const buf = Buffer.from(m[2], 'base64');
  if (buf.length < 500 || buf.length > 3 * 1024 * 1024) return res.status(400).json({ error: 'La imagen no es válida o pesa más de 3 MB.' });
  const ext = m[1] === 'jpeg' ? 'jpg' : m[1];
  const file = `${String(n).padStart(3, '0')}-${Date.now()}-${crypto.randomBytes(4).toString('hex')}.${ext}`;
  fs.writeFileSync(path.join(UPLOAD_DIR, file), buf);
  if (b.comprobante) fs.rm(path.join(UPLOAD_DIR, b.comprobante), { force: true }, () => {});
  db.prepare("UPDATE boletas SET estado = 'pendiente', nombre_pagador = ?, comprobante = ?, motivo_rechazo = NULL, enviada_en = ? WHERE numero = ?")
    .run(nombre, file, Date.now(), n);
  res.json({ ok: true });
});

// ---------- organizador ----------
app.get('/api/admin/boletas', requireAdmin, (req, res) => {
  const rows = db.prepare(`SELECT b.*, u.nombre AS nombre_usuario, u.telefono FROM boletas b
    JOIN usuarios u ON u.id = b.usuario_id ORDER BY b.numero`).all();
  res.json({ boletas: rows.map(r => ({ ...r, comprobante: !!r.comprobante })) });
});

app.get('/api/admin/comprobante/:n', requireAdmin, (req, res) => {
  const n = numeroValido(req, res); if (n === null) return;
  const b = db.prepare('SELECT comprobante FROM boletas WHERE numero = ?').get(n);
  if (!b || !b.comprobante) return res.status(404).end();
  res.setHeader('Cache-Control', 'private, no-store');
  res.sendFile(path.join(UPLOAD_DIR, path.basename(b.comprobante)));
});

app.post('/api/admin/boletas/:n/verificar', requireAdmin, (req, res) => {
  const n = numeroValido(req, res); if (n === null) return;
  const r = db.prepare("UPDATE boletas SET estado = 'pagada', verificada_en = ? WHERE numero = ? AND estado = 'pendiente'").run(Date.now(), n);
  if (r.changes === 0) return res.status(409).json({ error: 'Solo se pueden verificar boletas pendientes.' });
  res.json({ ok: true });
});

app.post('/api/admin/boletas/:n/pendiente', requireAdmin, (req, res) => {
  const n = numeroValido(req, res); if (n === null) return;
  const r = db.prepare("UPDATE boletas SET estado = 'pendiente', verificada_en = NULL WHERE numero = ? AND estado = 'pagada'").run(n);
  if (r.changes === 0) return res.status(409).json({ error: 'La boleta no está pagada.' });
  res.json({ ok: true });
});

app.post('/api/admin/boletas/:n/rechazar', requireAdmin, (req, res) => {
  const n = numeroValido(req, res); if (n === null) return;
  const b = db.prepare('SELECT comprobante FROM boletas WHERE numero = ?').get(n);
  if (!b) return res.status(404).json({ error: 'La boleta está libre.' });
  const motivo = String(req.body.motivo || 'Comprobante no válido').trim().slice(0, 160);
  db.prepare("UPDATE boletas SET estado = 'seleccionada', comprobante = NULL, motivo_rechazo = ?, verificada_en = NULL, enviada_en = NULL, seleccionada_en = ? WHERE numero = ?")
    .run(motivo, Date.now(), n);
  if (b.comprobante) fs.rm(path.join(UPLOAD_DIR, b.comprobante), { force: true }, () => {});
  res.json({ ok: true });
});

app.post('/api/admin/boletas/:n/liberar', requireAdmin, (req, res) => {
  const n = numeroValido(req, res); if (n === null) return;
  const b = db.prepare('SELECT comprobante FROM boletas WHERE numero = ?').get(n);
  db.prepare('DELETE FROM boletas WHERE numero = ?').run(n);
  if (b && b.comprobante) fs.rm(path.join(UPLOAD_DIR, b.comprobante), { force: true }, () => {});
  res.json({ ok: true });
});

// Exporta todas las boletas en CSV (para el sorteo o respaldo)
app.get('/api/admin/export.csv', requireAdmin, (req, res) => {
  const rows = db.prepare(`SELECT b.numero, b.estado, b.nombre_pagador, u.nombre, u.telefono, b.enviada_en, b.verificada_en
    FROM boletas b JOIN usuarios u ON u.id = b.usuario_id ORDER BY b.numero`).all();
  const esc = v => '"' + String(v ?? '').replace(/"/g, '""') + '"';
  const fecha = t => t ? new Date(t).toISOString() : '';
  const csv = ['numero,estado,nombre_pagador,usuario,telefono,enviada,verificada']
    .concat(rows.map(r => [String(r.numero).padStart(3, '0'), r.estado, r.nombre_pagador, r.nombre, r.telefono, fecha(r.enviada_en), fecha(r.verificada_en)].map(esc).join(',')))
    .join('\n');
  res.setHeader('Content-Type', 'text/csv; charset=utf-8');
  res.setHeader('Content-Disposition', 'attachment; filename="boletas.csv"');
  res.send('﻿' + csv);
});

app.use(express.static(path.join(__dirname, 'public'), { extensions: ['html'] }));

// Limpieza de sesiones vencidas
setInterval(() => db.prepare('DELETE FROM sesiones WHERE expira < ?').run(Date.now()), 6 * 3600 * 1000).unref();

app.listen(PORT, () => console.log(`Rifa lista en http://localhost:${PORT}`));
