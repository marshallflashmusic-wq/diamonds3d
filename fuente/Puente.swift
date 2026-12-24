// Lo común y lo que se inyecta en la página
import UIKit

let VERSION = "6"
/// Swift Playground lo pone también con la app a pantalla completa: solo se apunta en el informe
let EN_PREVIA = ProcessInfo.processInfo.environment["XCODE_RUNNING_FOR_PREVIEWS"] == "1"
let MORADO = UIColor(red: 0.29, green: 0.13, blue: 0.36, alpha: 1)
let JUEGO = URL(string: "https://diamonds-3d.vercel.app/")!

// Se inyecta en la página antes que el juego. WebKit solo da los mandos a la ventana del iPad, así que se los pasa la app.
let PUENTE = #"""
(() => {
  const L = [null, null, null, null];
  const nuevo = i => ({ index: i, id: '', connected: true, mapping: 'standard', timestamp: performance.now(), axes: [0, 0, 0, 0],
    buttons: Array.from({ length: 18 }, () => ({ pressed: false, touched: false, value: 0 })) });
  // El mando llega por dos caminos: la app y el propio WebKit, como en Safari. Vale el que se mueva; se cambia si el otro calla un cuarto de segundo
  const web = navigator.getGamepads ? navigator.getGamepads.bind(navigator) : () => [];
  const vivo = l => l.some(g => g && (g.buttons.some(q => q.pressed) || g.axes.some(v => Math.abs(v) > .5)));
  let via = '', cambio = 0, visto = -1, lista = L;
  const elige = () => {
    const t = performance.now(); if (t - visto < 4) return lista; if (t - visto > 100) cambio = t; visto = t; // tras un parón de la página, se vuelve a contar
    let w = []; try { w = [...web()].map(g => g && g.connected ? g : null); } catch (e) {}
    const a = vivo(L), b = vivo(w), otro = via === 'web' ? a : b, este = via === 'web' ? b : a;
    if (!via) { if (a || b) via = a ? 'app' : 'web'; }
    else if (!otro || este) cambio = t;
    else if (t - cambio > 250) { via = via === 'web' ? 'app' : 'web'; cambio = t; }
    return lista = via === 'web' ? w : L;
  };
  let hasta = 0; // «Empezar» en el iPad: como pulsar un momento el botón principal del mando
  const lee = () => {
    const r = elige().slice(); if (performance.now() > hasta) return r;
    const b = r[0], g = nuevo(0); if (b) { g.id = b.id; g.axes = b.axes; g.buttons = b.buttons.slice(); }
    g.buttons[0] = { pressed: true, touched: true, value: 1 }; r[0] = g; return r;
  };
  window.__pulsa = () => { hasta = performance.now() + 250; return 'pulsado'; };
  Object.defineProperty(navigator, 'getGamepads', { configurable: true, value: lee });
  window.__mandos = lista => {
    for (let i = 0; i < 4; i++) {
      const m = lista[i], a = L[i];
      if (!m) { if (a) { a.connected = false; L[i] = null; dispatchEvent(new Event('gamepaddisconnected')); } continue; }
      const g = nuevo(i); g.id = m.id; g.axes = m.axes;
      m.buttons.forEach((v, k) => { g.buttons[k] = { pressed: v > .5, touched: v > 0, value: v }; });
      L[i] = g; if (!a) dispatchEvent(new Event('gamepadconnected'));
    }
  };
  window.__escribe = t => {
    const vale = e => e && e.tagName === 'INPUT' && e.getClientRects().length > 0;
    const e = vale(document.activeElement) ? document.activeElement : [...document.querySelectorAll('input')].find(vale);
    if (!e) return 'no hay dónde escribir';
    e.focus();
    Object.getOwnPropertyDescriptor(HTMLInputElement.prototype, 'value').set.call(e, t);
    e.dispatchEvent(new Event('input', { bubbles: true })); e.dispatchEvent(new Event('change', { bubbles: true }));
    return 'escrito';
  };
  let fallo = '';
  addEventListener('error', e => { if (e.message) fallo = String(e.message).slice(0, 160); });
  addEventListener('unhandledrejection', e => { fallo = String((e.reason && e.reason.message) || e.reason).slice(0, 160); });
  const punto = () => {
    const g = window.game, m = document.getElementById('msg');
    return document.readyState + ', ' + document.visibilityState + ', ' + (g ? 'juego ' + g.mode : 'sin juego') + (m && m.textContent ? ', ' + m.textContent.slice(0, 80) : '') + ', mando: ' + (via || 'sin pulsar');
  };
  const listo = () => { const l = document.getElementById('load'); return !!window.game && (!l || l.classList.contains('off') || l.classList.contains('listo')); };
  let n = 0; const cuenta = () => { n++; requestAnimationFrame(cuenta); }; requestAnimationFrame(cuenta);
  setInterval(() => { try { webkit.messageHandlers.tele.postMessage({ fps: n, ancho: innerWidth, alto: innerHeight, puntos: devicePixelRatio, punto: punto(), listo: listo(), fallo }); } catch (e) {} n = 0; }, 1000);
})();
"""#
