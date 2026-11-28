// Código de la página de la rifa (Velo by Wix).
// Pégalo en el panel de código de la página donde pusiste el elemento HTML.
// El elemento HTML (Insertar código > Insertar HTML) debe tener el ID: htmlRifa

import { authentication } from 'wix-members-frontend';
import {
  listar, seleccionar, soltar, subirComprobante,
  listarAdmin, urlComprobante, verificar, volverPendiente, rechazar, liberar
} from 'backend/rifa.web';

let esAdmin = false;

$w.onReady(function () {
  const html = $w('#htmlRifa');

  async function enviarEstado() {
    try {
      const estado = await listar();
      let admin = null;
      try { admin = await listarAdmin(); esAdmin = true; } catch (e) { esAdmin = false; }
      html.postMessage({ type: 'estado', ...estado, admin });
    } catch (e) {
      html.postMessage({ type: 'error', msg: 'No se pudo cargar el tablero.' });
    }
  }

  async function responder(id, fn, refrescar = true) {
    try {
      const r = await fn();
      html.postMessage({ type: 'resultado', id, ok: true, data: r });
    } catch (e) {
      html.postMessage({ type: 'resultado', id, ok: false, msg: (e && e.message) || 'Algo salió mal.' });
    }
    if (refrescar) enviarEstado();
  }

  html.onMessage(async (event) => {
    const m = event.data || {};
    switch (m.type) {
      case 'listo':
      case 'refrescar':
        return enviarEstado();
      case 'login':
        try { await authentication.promptLogin({ mode: m.modo === 'registro' ? 'signup' : 'login' }); } catch (e) { /* el visitante cerró la ventana */ }
        return enviarEstado();
      case 'logout':
        authentication.logout();
        return;
      case 'seleccionar':
        return responder(m.id, () => seleccionar(m.n));
      case 'soltar':
        return responder(m.id, () => soltar(m.n));
      case 'comprobante':
        return responder(m.id, () => subirComprobante(m.n, m.nombre, m.imagen));
      case 'verComprobante':
        return responder(m.id, () => urlComprobante(m.n), false);
      case 'verificar':
        return responder(m.id, () => verificar(m.n));
      case 'pendiente':
        return responder(m.id, () => volverPendiente(m.n));
      case 'rechazar':
        return responder(m.id, () => rechazar(m.n, m.motivo));
      case 'liberar':
        return responder(m.id, () => liberar(m.n));
    }
  });

  authentication.onLogin(() => enviarEstado());
  setInterval(enviarEstado, 20000);
});
