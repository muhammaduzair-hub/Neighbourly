  /* ---- Control: slider and switches act on the stream straight away ---- */
  TITLES.home = 'Neighbourly'; $('#title').textContent = 'Neighbourly';
  const on = {help: true, event: true, post: true}; let np = 0;
  const evs = () => inR().filter(x => x.t === 'event');
  function player(){
    const a = evs(), x = a[np = Math.min(np, Math.max(0, a.length - 1))], m = $('.np');
    m.innerHTML = x ? `<span class="art">${scene(evScene(x.id))}</span><div><div class="k">${x.when} · ${x.km} km</div><div class="t">${esc(x.title)}</div><div class="k">${x.e.going} of ${x.e.limit} going</div>
      <div class="tr"><button data-np="-1" aria-label="Previous event" ${np ? '' : 'disabled'}>${ico('left')}</button><button class="main" data-item="${itemKey(x)}">${x.e.mine ? 'Manage' : x.e.rsvp ? 'Going' : 'RSVP'}</button><button data-np="1" aria-label="Next event" ${np < a.length - 1 ? '' : 'disabled'}>${ico('right')}</button></div></div>`
      : `<span class="art">${scene('rings')}</span><div><div class="t">No events within ${radiusKm} km</div><div class="k">Raise the radius to find some</div></div>`;
  }
  renderFeed = function(){
    const un = CHATS.reduce((s, c) => s + c.unread, 0);
    if (!$('.cc')) {
      $('#feed').innerHTML = `<div class="cc"><div class="mod vol"><span class="rv"></span><span class="ct">${ico('pin')}<span></span></span><input type="range" min="1" max="20" aria-label="Discovery radius in km"></div>
        <div class="mod sw" role="group" aria-label="Show in the list">${[['help', 'hands', 'Help'], ['event', 'cal', 'Events'], ['post', 'chat', 'Posts']].map(([k, i, l]) => `<button data-on="${k}" aria-pressed="true"><span>${ico(i)}</span>${l}</button>`).join('')}<button data-allon aria-label="Show everything"><span>${ico('check')}</span>All</button></div>
        <button class="mod sq" data-cgo="messages">${ico('chat')}<b></b></button><button class="mod sq" data-jump="services" aria-label="Services">${ico('tools')}</button>
        <div class="mod np"></div></div><div class="log"></div>`;
      const v = $('.vol'), r = $('.vol input');
      r.addEventListener('pointerdown', () => v.classList.add('drag')); ['pointerup', 'pointercancel', 'blur'].forEach(n => r.addEventListener(n, () => v.classList.remove('drag')));
      r.addEventListener('input', () => setRadius(+r.value));
    }
    const f = .12 + .88 * (radiusKm - 1) / 19, v = $('.vol');
    v.style.setProperty('--f', f); v.classList.toggle('hi', f > .8); v.classList.toggle('lo', f < .2); $('.vol input').value = radiusKm;
    $('.rv').innerHTML = `${radiusKm}<small>km</small>`; $('.vol .ct span').textContent = `${inR().length} nearby`;
    $('.sq b').textContent = un; $('.sq b').hidden = !un; $('.sq').setAttribute('aria-label', `Messages, ${un} unread`);
    $$('[data-on]').forEach(b => b.setAttribute('aria-pressed', on[b.dataset.on]));
    player();
    const list = inR().filter(x => on[x.t]);
    $('.log').innerHTML = list.map(x => `<button class="mod lg" data-item="${itemKey(x)}"><span class="d">${ico(x.ic)}</span><span><span class="tt">${esc(x.title)}</span><span class="meta">${itemMeta(x)}</span></span><span class="km">${x.km} km</span></button>`).join('') || (inR().length ? '<p class="meta" style="text-align:center;padding:20px">Everything is switched off. Turn on Help, Events or Posts.</p>' : noneNear());
  };
  $('#feed').addEventListener('click', e => {
    const o = e.target.closest('[data-on]'), n = e.target.closest('[data-np]'), g = e.target.closest('[data-cgo]');
    if (o) { on[o.dataset.on] = !on[o.dataset.on]; renderFeed(); }
    if (e.target.closest('[data-allon]')) { Object.keys(on).forEach(k => on[k] = true); renderFeed(); }
    if (n) { np += +n.dataset.np; player(); }
    if (g) go(g.dataset.cgo);
  });
