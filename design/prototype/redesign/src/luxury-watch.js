  /* ---- Timepiece: up to twelve neighbours stand where the hours would ---- */
  let pickd = '', turnDeg = 0;
  const hours = () => inR().slice(0, 12);
  function point(i){
    const h = hours(); if (!h.length) return;
    i = Math.max(0, Math.min(h.length - 1, i)); const x = h[i]; pickd = itemKey(x);
    turnDeg += ((i * 30 - turnDeg) % 360 + 540) % 360 - 180; // shortest way round
    $('.hand').style.setProperty('--deg', turnDeg + 'deg');
    $$('.idx').forEach((b, k) => { b.classList.toggle('on', k === i); b.setAttribute('aria-pressed', k === i); });
    $('.capt').innerHTML = `<div class="k">${KIND[x.t]}, ${x.km} km away</div><h2>${esc(x.title)}</h2><div class="meta">${itemMeta(x)}</div><button class="btn" data-item="${pickd}">${x.t === 'event' ? (x.e.mine ? 'View guest list' : 'See invitation') : x.t === 'help' ? (x.h.mine || x.h.status !== 'open' ? 'View request' : 'Offer help') : 'Read and reply'}</button>`;
  }
  renderFeed = function(){
    const h = hours(), R = 163, P = (a, r) => { const t = (a - 90) * Math.PI / 180; return [Math.cos(t) * r, Math.sin(t) * r]; };
    const tick = (a, r1, r2) => { const [x1, y1] = P(a, r1), [x2, y2] = P(a, r2); return `M${(R + x1).toFixed(1)} ${(R + y1).toFixed(1)}L${(R + x2).toFixed(1)} ${(R + y2).toFixed(1)}`; };
    const mins = Array.from({length: 60}, (_, i) => tick(i * 6, 147, i % 5 ? 143 : 139)).join(''), bare = Array.from({length: 12}, (_, i) => i).filter(i => i >= h.length && i !== 6).map(i => tick(i * 30, 128, 106)).join('');
    const L = 2 * Math.PI * 38, posts = inR().filter(x => x.t === 'post');
    $('#feed').innerHTML = `<div class="case"><svg viewBox="0 0 326 326" aria-hidden="true"><path d="${mins}" stroke="var(--ink)" stroke-width="1" fill="none"/><path d="${bare}" stroke="var(--gold)" stroke-width="4" fill="none"/>
        <circle cx="163" cy="216" r="38" fill="none" stroke="var(--ink)" stroke-opacity=".18" stroke-width="3" stroke-dasharray="${L * .75} ${L}" transform="rotate(135 163 216)" stroke-linecap="round"/><circle cx="163" cy="216" r="38" fill="none" stroke="var(--gold)" stroke-width="3" stroke-dasharray="${L * .75 * radiusKm / 20} ${L}" transform="rotate(135 163 216)" stroke-linecap="round"/>
        <g class="sweep" style="--s:-${new Date().getSeconds()}s"><path d="M163 186V22" stroke="var(--gold)" stroke-width="1.2"/></g></svg>
        <button class="sub6" data-radius-open aria-label="Radius ${radiusKm} km. Set exactly">${radiusKm}<small>km</small></button>
        ${h.map((x, i) => { const [a, b] = P(i * 30, 114); return `<button class="idx" data-hr="${i}" style="--x:${a}px;--y:${b}px" aria-label="${KIND[x.t]}: ${esc(x.title)}, ${x.km} km"><span>${ico(x.ic)}</span></button>`; }).join('')}<span class="hand"></span><span class="cap2"></span>
        <button class="crown up" data-push="1" aria-label="Bigger radius" ${radiusKm >= 20 ? 'disabled' : ''}>${ico('plus')}</button><button class="crown dn" data-push="-1" aria-label="Smaller radius" ${radiusKm <= 1 ? 'disabled' : ''}><svg class="i" viewBox="0 0 24 24" aria-hidden="true"><path d="M5 12h14"/></svg></button></div>
      <div class="capt" aria-live="polite">${h.length ? '' : noneNear()}</div>${posts.length ? `<div class="sech"><h2>From the neighbours</h2></div>${posts.map(postCard).join('')}` : ''}`;
    const c = $('.case'); let on = false;
    const aim = e => { const b = c.getBoundingClientRect(), dx = e.clientX - b.left - b.width / 2, dy = e.clientY - b.top - b.height / 2; const i = Math.round(((Math.atan2(dy, dx) * 180 / Math.PI + 450) % 360) / 30) % 12; if (i < hours().length && Math.hypot(dx, dy) > 40 && itemKey(hours()[i]) !== pickd) point(i); };
    c.addEventListener('pointerdown', e => { if (!e.target.closest('.crown,.sub6')) { on = true; c.classList.add('drag'); } });
    c.addEventListener('pointermove', e => on && aim(e));
    ['pointerup', 'pointercancel', 'pointerleave'].forEach(n => c.addEventListener(n, () => { on = false; c.classList.remove('drag'); }));
    $('.hand').style.setProperty('--deg', turnDeg + 'deg');
    point(Math.max(0, h.findIndex(x => itemKey(x) === pickd)));
  };
  $('#feed').addEventListener('click', e => { const i = e.target.closest('[data-hr]'), p = e.target.closest('[data-push]'); if (i) point(+i.dataset.hr); if (p) { const d = p.dataset.push; stepRadius(+d); $(`[data-push="${d}"]`).focus(); } });
  afterExplore = () => $$('#exploreList [data-kind="people"] .tile').forEach(t => t.dataset.in = t.textContent);
