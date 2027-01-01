// While a page holds the mouse, browsers put the real cursor back into the middle again and again, and now and then one of those jumps is reported as if
// the hand had made it (reported on Windows, for Firefox and for Chrome). The view or the cursor in the menus would leap with it. So the page looks at every move before the engine does.
// A hand speeds up over several moves and keeps its direction. A move that comes out of nowhere is held back until the next one: if that goes the
// same way it was a flick, and both count. If not, it was none. Tested by tools/test_mouse.js.
'use strict';
const SMALL = 150, LEAP = 5, FIRST = 40, STALL = 50, PACE = 8, SOON = 100;      // pixels, times as far as just before, pixels for the first move of all, milliseconds, pixels per millisecond, milliseconds

function steady() {
  let past = [], kept = null, fresh = true;
  const size = m => Math.hypot(m.x, m.y), note = m => { past.push(size(m)); if (past.length > 4) past.shift(); };
  return {
    lost: 0,      // how many were none
    lock() { past = []; kept = null; fresh = true; },
    // x and y as reported, span: how many ms of moving are in it, which is a lot after the page stood still, t: when. Gives back the moves that count.
    move(x, y, span = 0, t = 0) {
      const m = { x, y, t }, n = size(m), was = kept; kept = null;
      if (fresh) { fresh = false; if (n > FIRST) { this.lost++; return []; } }      // what the cursor did before we had it
      if (was) {
        if (t - span - was.t < SOON && n > size(was) / LEAP && (x * was.x + y * was.y) > 0.7 * n * size(was)) { note(was); note(m); return [was, m]; }
        this.lost++;
        if (n > SMALL) { kept = m; return []; }      // and back again
      } else if (n > Math.max(SMALL, LEAP * Math.max(0, ...past), span > STALL ? span * PACE : 0)) { kept = m; return []; }
      note(m); return [m];
    },
  };
}

if (typeof module !== 'undefined') module.exports = { steady };
else {
  const s = window.pawaMouse = steady(); let ours = false;
  document.addEventListener('pointerlockchange', () => s.lock());
  window.addEventListener('pointermove', e => {      // before the engine hears of it: this script comes first
    if (ours || !document.pointerLockElement || e.pointerType !== 'mouse') return;
    const all = e.getCoalescedEvents?.() || [], out = s.move(e.movementX, e.movementY, all.length > 1 ? e.timeStamp - all[0].timeStamp : 0, e.timeStamp);
    if (out.length === 1) return;
    e.stopImmediatePropagation(); if (!out.length) return;
    const both = new PointerEvent('pointermove', { bubbles: true, pointerType: 'mouse', pointerId: e.pointerId, isPrimary: e.isPrimary, clientX: e.clientX, clientY: e.clientY, screenX: e.screenX, screenY: e.screenY, movementX: out[0].x + out[1].x, movementY: out[0].y + out[1].y, buttons: e.buttons, button: e.button, pressure: e.pressure, shiftKey: e.shiftKey, ctrlKey: e.ctrlKey, altKey: e.altKey, metaKey: e.metaKey });
    ours = true; try { e.target.dispatchEvent(both); } finally { ours = false; }
  }, { capture: true });
}
