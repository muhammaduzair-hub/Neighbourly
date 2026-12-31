  /* ---- Deck: throw the front pane aside to reach the next neighbour ---- */
  TITLES.home = 'Nearby'; $('#title').textContent = 'Nearby';
  let front = 0;
  const cardsIn = () => inR();
  function lay(){
    const a = cardsIn(), p = $$('.pane'); if (!p.length) return;
    p.forEach((c, i) => { const n = (i - front + p.length) % p.length; c.style.cssText = ''; c.style.setProperty('--n', Math.min(n, 3)); c.dataset.n = Math.min(n, 3); c.style.zIndex = 20 - n; c.classList.remove('gone', 'drag'); c.inert = n > 0; });
    const x = a[front]; $$('.glow').forEach(g => g.classList.toggle('on', g.dataset.k === x.t));
    $('.ctl .btn').dataset.item = itemKey(x); $('.ctl .btn').textContent = x.t === 'event' ? (x.e.mine ? 'Guest list' : x.e.rsvp ? 'You are going' : 'See event') : x.t === 'help' ? (x.h.mine || x.h.status !== 'open' ? 'View request' : 'Offer help') : 'Reply';
    $('.wide span').textContent = `${front + 1} of ${a.length}`;
  }
  function toss(d){ // d: 1 next, -1 back
    const p = $$('.pane'); if (p.length < 2) return;
    const c = p[front];
    if (d < 0) { front = (front - 1 + p.length) % p.length; const b = p[front]; b.style.transition = 'none'; b.style.setProperty('--dx', '-430px'); b.style.setProperty('--rot', '-14deg'); b.style.setProperty('--n', 0); b.offsetWidth; lay(); return; }
    c.classList.remove('drag'); c.classList.add('gone'); const s = parseFloat(c.style.getPropertyValue('--dx')) > 0 ? 1 : -1; c.style.setProperty('--dx', s * 460 + 'px'); c.style.setProperty('--rot', s * 16 + 'deg');
    front = (front + 1) % p.length; setTimeout(lay, reduced() ? 0 : 190);
  }
  renderFeed = function(){
    const a = cardsIn(); front = Math.min(front, Math.max(0, a.length - 1));
    $('#feed').innerHTML = ['help', 'event', 'post'].map(k => `<span class="glow" data-k="${k}"></span>`).join('') + (a.length ? `<div class="pile">${a.map(x => `<article class="pane ${x.title.length > 60 ? 'long' : ''}" aria-label="${KIND[x.t]}: ${esc(x.title)}"><div class="hd"><span>${ico(x.ic)} ${KIND[x.t]}</span><span>${x.km} km</span></div>
        ${x.t === 'event' ? `<span class="art">${scene(evScene(x.id))}</span>` : x.p && x.p.media ? `<span class="art">${scene('river')}</span>` : `<span class="ic">${ico(x.ic)}</span>`}<h2>${esc(x.title)}</h2><div class="meta">${itemMeta(x)}</div></article>`).join('')}</div>
      <div class="ctl"><button data-toss="-1" aria-label="Previous">${ico('left')}</button><button class="btn"></button><button data-toss="1" aria-label="Next">${ico('right')}</button></div>
      <div class="wide"><span aria-live="polite"></span><button data-radius-open>Within ${radiusKm} km</button></div>` : `<div class="wide" style="padding-top:140px;display:block">${noneNear()}</div>`);
    const pile = $('.pile'); if (!pile) { $('.glow').classList.add('on'); return; }
    let x0 = null, c, dx = 0;
    pile.addEventListener('pointerdown', e => { c = e.target.closest('.pane[data-n="0"]'); if (c) { x0 = e.clientX; dx = 0; c.setPointerCapture(e.pointerId); } });
    pile.addEventListener('pointermove', e => { if (x0 === null) return; dx = e.clientX - x0; if (Math.abs(dx) > 4) { c.classList.add('drag'); c.style.setProperty('--dx', dx + 'px'); c.style.setProperty('--rot', dx / 26 + 'deg'); } });
    const up = e => { if (x0 === null) return; x0 = null; if (Math.abs(dx) > 90 && e.type === 'pointerup') toss(1); else { c.classList.remove('drag'); c.style.setProperty('--dx', '0px'); c.style.setProperty('--rot', '0deg'); if (Math.abs(dx) < 5 && e.type === 'pointerup') openItem($('.ctl .btn').dataset.item, $('.ctl .btn')); } };
    pile.addEventListener('pointerup', up); pile.addEventListener('pointercancel', up);
    lay();
  };
  $('#feed').addEventListener('click', e => { const t = e.target.closest('[data-toss]'); if (t) toss(+t.dataset.toss); });
