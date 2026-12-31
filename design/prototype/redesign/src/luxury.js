  /* ---- Luxury: invitation carousel, then ruled lists ---- */
  TITLES.home = 'Neighbourly';
  $('#title').textContent = 'Neighbourly';
  const lens = document.createElement('span'); lens.className = 'lens'; $('nav.tabs').append(lens);
  const moveLens = () => { const t = $('nav.tabs [aria-current]'); if (t) { lens.style.width = t.offsetWidth - 26 + 'px'; lens.style.transform = `translateX(${t.offsetLeft + 13}px)`; } };
  const luxGo = go; go = n => { luxGo(n); moveLens(); };
  function turn(){
    const r = $('.inv-row'); if (!r) return;
    const mid = r.scrollLeft + r.clientWidth / 2, c = $$('.inv', r);
    if (!reduced()) c.forEach(x => { const d = Math.max(-1, Math.min(1, (x.offsetLeft + x.offsetWidth / 2 - mid) / x.offsetWidth)); x.style.setProperty('--d', d); x.style.setProperty('--a', Math.abs(d)); });
    const p = r.scrollWidth > r.clientWidth ? r.scrollLeft / (r.scrollWidth - r.clientWidth) : 0;
    const pg = $('.prog'); if (pg) { pg.style.setProperty('--pp', p); pg.firstElementChild.textContent = Math.round(p * (c.length - 1)) + 1; }
  }
  renderFeed = function(){
    const all = inR(), ev = all.filter(x => x.t === 'event'), hp = all.filter(x => x.t === 'help'), ps = all.filter(x => x.t === 'post');
    $('#feed').innerHTML = !all.length ? noneNear() : `
      ${ev.length ? `<div class="hrow inv-row" tabindex="0" role="group" aria-label="Invitations, scroll sideways">${ev.map(x => `<button class="inv" data-item="event:${x.id}"><span class="art">${scene(evScene(x.id))}</span>
        <span class="in"><span class="host">${x.e.mine ? 'You are hosting' : esc(x.by) + ' invites you'}</span><span class="t">${esc(x.title)}</span><span class="meta">${x.when}<br>${x.e.where}, ${x.km} km away</span><span class="rs">${x.e.rsvp ? 'You are going' : x.e.mine ? 'View guest list' : 'Reply'}</span></span></button>`).join('')}</div>
        ${ev.length > 1 ? `<div class="prog" aria-hidden="true"><span>1</span><i></i><span>${ev.length}</span></div>` : ''}` : ''}
      <div class="sech"><h2>Could you help?</h2><button class="link" data-radius-open>Within ${radiusKm} km</button></div>
      ${hp.map(x => `<button class="ln" data-item="help:${x.id}"><span class="tt">${esc(x.title)}</span><span class="km">${x.km} km</span><span class="meta">${x.h.mine ? 'Your request' : esc(x.by)} · ${openCount(x.h)}</span></button>`).join('') || '<p class="meta">No requests nearby.</p>'}
      ${ps.length ? `<div class="sech"><h2>From the neighbours</h2></div>` + ps.map(x => `<article class="quote" data-item="post:${x.id}"><p>${esc(x.title)}</p>${x.p.media ? '<div class="media" role="img" aria-label="Photo of the riverside path"></div>' : ''}<div class="meta">${esc(x.by)} · ${x.when} · ${x.km} km</div>${acts(x.p)}</article>`).join('') : ''}`;
    const r = $('.inv-row'); if (r) { r.addEventListener('scroll', turn, {passive: true}); turn(); }
  };
  setTimeout(() => { moveLens(); turn(); }, 0);
  document.fonts?.ready.then(moveLens);
