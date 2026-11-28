// backend/rifa.web.js
// Código del servidor (Velo by Wix) para la rifa.
// Crea este archivo en: Backend y públicos > backend > rifa.web.js

import { Permissions, webMethod } from 'wix-web-module';
import wixData from 'wix-data';
import { currentMember } from 'wix-members-backend';
import { mediaManager } from 'wix-media-backend';

// ---------- CONFIGURACIÓN: cambia estos valores ----------
const TOTAL = 400;               // cantidad de boletas (000 a 399)
const PRECIO = 20000;            // valor de cada boleta
const SELECCION_HORAS = 24;      // horas para subir el comprobante antes de liberar la boleta (0 = nunca)
const PAGO_INFO = 'Nequi 300 123 4567 a nombre de ...'; // datos de pago que ven los participantes
// ---------------------------------------------------------

const COL = 'Boletas';
const OPTS = { suppressAuth: true };  // la colección es privada; solo este código la lee y escribe
const pad = n => String(n).padStart(3, '0');

function validarNumero(n) {
  n = Number(n);
  if (!Number.isInteger(n) || n < 0 || n >= TOTAL) throw new Error('Número de boleta no válido.');
  return n;
}

async function miembroActual() {
  try {
    const m = await currentMember.getMember({ fieldsets: ['FULL'] });
    return m || null;
  } catch (e) {
    return null;
  }
}

async function exigirMiembro() {
  const m = await miembroActual();
  if (!m) throw new Error('Inicia sesión para continuar.');
  return m;
}

function nombreDe(m) {
  const c = m.contactDetails || {};
  const full = [c.firstName, c.lastName].filter(Boolean).join(' ');
  return full || (m.profile && m.profile.nickname) || m.loginEmail || 'Participante';
}

function telefonoDe(m) {
  const c = m.contactDetails || {};
  return (c.phones && c.phones[0]) || '';
}

function abreviar(full) {
  const p = String(full || '').trim().split(/\s+/).filter(Boolean);
  if (!p.length) return '';
  return p[0] + (p[1] ? ' ' + p[1][0].toUpperCase() + '.' : '');
}

function vencida(item) {
  if (SELECCION_HORAS <= 0 || item.estado !== 'seleccionada') return false;
  return new Date(item.seleccionadaEn).getTime() < Date.now() - SELECCION_HORAS * 3600 * 1000;
}

async function todas() {
  const r = await wixData.query(COL).limit(1000).find(OPTS);
  const vivas = [], viejas = [];
  r.items.forEach(it => (vencida(it) ? viejas : vivas).push(it));
  if (viejas.length) await wixData.bulkRemove(COL, viejas.map(it => it._id), OPTS);
  return vivas;
}

// ---------- público ----------

// Estado del tablero. Cualquier visitante puede verlo.
export const listar = webMethod(Permissions.Anyone, async () => {
  const m = await miembroActual();
  const items = await todas();
  return {
    config: { total: TOTAL, precio: PRECIO, pago: PAGO_INFO, seleccionHoras: SELECCION_HORAS },
    usuario: m ? { nombre: nombreDe(m) } : null,
    boletas: items.map(it => {
      const mia = !!(m && it.memberId === m._id);
      return {
        n: it.numero,
        estado: it.estado,
        nombre: abreviar(it.nombrePagador || it.nombreMiembro),
        mia,
        motivo: mia ? (it.motivo || '') : '',
        vence: mia && it.estado === 'seleccionada' && SELECCION_HORAS > 0
          ? new Date(it.seleccionadaEn).getTime() + SELECCION_HORAS * 3600 * 1000 : 0
      };
    })
  };
});

// Apartar una boleta. Solo miembros con sesión iniciada.
export const seleccionar = webMethod(Permissions.SiteMember, async (numero) => {
  const n = validarNumero(numero);
  const m = await exigirMiembro();
  const id = pad(n);
  const actual = await wixData.get(COL, id, OPTS);
  if (actual) {
    if (vencida(actual)) await wixData.remove(COL, id, OPTS);
    else throw new Error('Esa boleta ya fue apartada por otra persona.');
  }
  try {
    // El _id es el número de la boleta: si dos personas la apartan al tiempo, solo una inserción funciona.
    await wixData.insert(COL, {
      _id: id,
      numero: n,
      estado: 'seleccionada',
      memberId: m._id,
      nombreMiembro: nombreDe(m),
      telefono: telefonoDe(m),
      email: m.loginEmail || '',
      seleccionadaEn: new Date()
    }, OPTS);
  } catch (e) {
    throw new Error('Esa boleta ya fue apartada por otra persona.');
  }
  return { ok: true };
});

// Soltar una boleta propia que aún no tiene comprobante.
export const soltar = webMethod(Permissions.SiteMember, async (numero) => {
  const n = validarNumero(numero);
  const m = await exigirMiembro();
  const it = await wixData.get(COL, pad(n), OPTS);
  if (!it || it.memberId !== m._id || it.estado !== 'seleccionada') throw new Error('No puedes soltar esta boleta.');
  await wixData.remove(COL, pad(n), OPTS);
  return { ok: true };
});

// Subir el comprobante (imagen en base64) y el nombre de quien paga.
export const subirComprobante = webMethod(Permissions.SiteMember, async (numero, nombrePagador, imagenDataUrl) => {
  const n = validarNumero(numero);
  const m = await exigirMiembro();
  const it = await wixData.get(COL, pad(n), OPTS);
  if (!it || it.memberId !== m._id) throw new Error('Esta boleta no es tuya.');
  if (it.estado !== 'seleccionada') throw new Error('Esta boleta ya tiene un comprobante.');
  const nombre = String(nombrePagador || '').trim().slice(0, 80);
  if (nombre.length < 3) throw new Error('Escribe el nombre de la persona que paga.');
  const match = /^data:image\/(jpeg|png);base64,([A-Za-z0-9+/=]+)$/.exec(String(imagenDataUrl || ''));
  if (!match) throw new Error('Adjunta una imagen del comprobante (JPG o PNG).');
  const buffer = Buffer.from(match[2], 'base64');
  if (buffer.length < 500 || buffer.length > 3 * 1024 * 1024) throw new Error('La imagen no es válida o es muy pesada.');
  const ext = match[1] === 'jpeg' ? 'jpg' : 'png';
  const subida = await mediaManager.upload(
    '/rifa-comprobantes',
    buffer,
    `boleta-${pad(n)}-${Date.now()}.${ext}`,
    {
      mediaOptions: { mimeType: 'image/' + match[1], mediaType: 'image' },
      metadataOptions: { isPrivate: true, isVisitorUpload: false }
    }
  );
  await wixData.update(COL, {
    ...it,
    estado: 'pendiente',
    nombrePagador: nombre,
    comprobante: subida.fileUrl,
    motivo: '',
    enviadaEn: new Date()
  }, OPTS);
  return { ok: true };
});

// ---------- organizador (solo administradores del sitio) ----------

export const listarAdmin = webMethod(Permissions.Admin, async () => {
  const items = await todas();
  return items.map(it => ({
    n: it.numero,
    estado: it.estado,
    nombreMiembro: it.nombreMiembro,
    nombrePagador: it.nombrePagador || '',
    telefono: it.telefono || '',
    email: it.email || '',
    motivo: it.motivo || '',
    tieneComprobante: !!it.comprobante,
    seleccionadaEn: it.seleccionadaEn ? new Date(it.seleccionadaEn).getTime() : 0,
    enviadaEn: it.enviadaEn ? new Date(it.enviadaEn).getTime() : 0,
    verificadaEn: it.verificadaEn ? new Date(it.verificadaEn).getTime() : 0
  }));
});

export const urlComprobante = webMethod(Permissions.Admin, async (numero) => {
  const n = validarNumero(numero);
  const it = await wixData.get(COL, pad(n), OPTS);
  if (!it || !it.comprobante) return '';
  return mediaManager.getDownloadUrl(it.comprobante);
});

export const verificar = webMethod(Permissions.Admin, async (numero) => {
  const it = await wixData.get(COL, pad(validarNumero(numero)), OPTS);
  if (!it || it.estado !== 'pendiente') throw new Error('Solo se pueden verificar boletas pendientes.');
  await wixData.update(COL, { ...it, estado: 'pagada', verificadaEn: new Date() }, OPTS);
  return { ok: true };
});

export const volverPendiente = webMethod(Permissions.Admin, async (numero) => {
  const it = await wixData.get(COL, pad(validarNumero(numero)), OPTS);
  if (!it || it.estado !== 'pagada') throw new Error('La boleta no está pagada.');
  await wixData.update(COL, { ...it, estado: 'pendiente', verificadaEn: null }, OPTS);
  return { ok: true };
});

export const rechazar = webMethod(Permissions.Admin, async (numero, motivo) => {
  const it = await wixData.get(COL, pad(validarNumero(numero)), OPTS);
  if (!it) throw new Error('La boleta está libre.');
  await wixData.update(COL, {
    ...it,
    estado: 'seleccionada',
    comprobante: '',
    motivo: String(motivo || 'Comprobante no válido').trim().slice(0, 160),
    enviadaEn: null,
    verificadaEn: null,
    seleccionadaEn: new Date()
  }, OPTS);
  return { ok: true };
});

export const liberar = webMethod(Permissions.Admin, async (numero) => {
  await wixData.remove(COL, pad(validarNumero(numero)), OPTS);
  return { ok: true };
});
