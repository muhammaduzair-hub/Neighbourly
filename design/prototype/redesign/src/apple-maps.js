  /* ---- Maps: pins at true bearing, zoom = radius, sheet with three heights ---- */
  TITLES.home = 'Map'; $('#title').textContent = 'Map';
  let sel = '', det = 1, kinds = 'all';
  const small = () => device.clientHeight <= 740;
  const dets = () => [96, small() ? 258 : 336, device.clientHeight - 83 - 116];
  const ground = () => {
    const j = n => (Math.sin(n * 12.9898) * 43758.5453 % 1 + 1) % 1, L = [], B = [];
    for (let i = 0; i < 27; i++) { const p = i * 100 + (j(i) - .5) * 34; L.push(`M${p} 0C${p + 30} 800 ${p - 30} 1700 ${p + 14} 2600`, `M0 ${p}C800 ${p - 24} 1700 ${p + 36} 2600 ${p}`); }
    for (let i = 0; i < 90; i++) B.push(`<rect x="${Math.floor(j(i + 50) * 26) * 100 + 22}" y="${Math.floor(j(i + 90) * 26) * 100 + 22}" width="58" height="${30 + j(i) * 28}" rx="6" fill="var(--block)"/>`);
    return `<svg class="ground" viewBox="0 0 2600 2600" aria-hidden="true"><g transform="rotate(-14 1300 1300)">${B.join('')}
      <rect x="1105" y="1080" width="180" height="160" rx="26" fill="var(--park)"/><rect x="1420" y="1330" width="260" height="190" rx="30" fill="var(--park)"/><rect x="700" y="1500" width="330" height="300" rx="40" fill="var(--park)"/><rect x="1700" y="700" width="380" height="280" rx="40" fill="var(--park)"/>
      <path d="${L.join('')}" stroke="var(--rim)" stroke-width="15"/><path d="${L.join('')}" stroke="var(--road)" stroke-width="11"/>
      <path d="M-200 1700C500 1500 800 1330 1250 1400S1900 1650 2800 1380" stroke="var(--sea)" stroke-width="66"/><path d="M1190 0C1230 900 1160 1500 1240 2600M0 1190C900 1150 1700 1230 2600 1170" stroke="var(--main)" stroke-width="19"/></g></svg>`; };
  const height = h => $('.ms').style.setProperty('--h', h + 'px');
  function settle(d){ det = d; height(dets()[d]); const g = $('.grab'); g.setAttribute('aria-expanded', d === 2); g.setAttribute('aria-label', d === 2 ? 'Shrink the list' : 'Expand the list'); }
  const mcell = x => `<button class="cell" data-pick="${itemKey(x)}"><span class="tile" data-k="${x.t}">${ico(x.ic)}</span><span class="in"><span class="tt">${esc(x.title)}</span><span class="meta">${x.km} km · ${itemMeta(x)}</span></span><span class="chev">${ico('right')}</span></button>`;
  function sheetUI(){
    const all = inR(), x = all.find(i => itemKey(i) === sel), list = all.filter(i => kinds === 'all' || i.t === kinds);
    $('.ms-top').innerHTML = x ? `<div class="place"><div class="hd"><h2>${esc(x.title)}</h2><button class="x" data-unpick aria-label="Close">${ico('x')}</button></div>
        <div class="facts"><div>${x.km} km<span>From you</span></div><div>${x.t === 'help' ? openCount(x.h) : x.t === 'event' ? x.e.going + ' going' : x.p.likes + ' likes'}<span>${x.t === 'help' ? (x.h.mine ? 'Your request' : esc(x.by)) : x.t === 'event' ? x.when : esc(x.by)}</span></div></div>
        <button class="btn" data-item="${sel}">${x.t === 'help' ? (x.h.mine ? 'View request' : 'Offer help') : x.t === 'event' ? 'View event' : 'Read post'}</button></div>`
      : `<button class="search" data-gen="search">${ico('search')} Search your neighbourhood</button>`;
    $('.ms-list').innerHTML = x ? `<div class="sech" style="margin-top:14px"><h2>Also nearby</h2></div><div class="grp">${all.filter(i => i !== x).map(mcell).join('')}</div>`
      : `<div class="quick" role="group" aria-label="Show on map">${[['help', 'hands', 'Help'], ['event', 'cal', 'Events'], ['post', 'chat', 'Posts']].map(([k, i, l]) => `<button data-kind-pick="${k}" aria-pressed="${kinds === 'all' || kinds === k}"><span class="go" data-k="${k}">${ico(i)}</span>${l}</button>`).join('')}<button data-jump="services"><span class="go" data-k="services">${ico('tools')}</span>Services</button></div>
        ${list.length ? `<div class="grp">${list.map(mcell).join('')}</div>` : noneNear()}`;
  }
  function pins(){
    const m = $('.map'), max = small() ? 121 : 150;
    m.style.setProperty('--z', Math.pow(5 / radiusKm, .62) * (max / 150));
    near().forEach((x, i) => { const p = $(`.pin[data-pick="${itemKey(x)}"]`); if (!p) return; const [a, b] = spot(x, i, 30, max - 4); p.style.setProperty('--px', a + 'px'); p.style.setProperty('--py', b + 'px');
      p.classList.toggle('far', x.km > radiusKm || (kinds !== 'all' && x.t !== kinds)); p.classList.toggle('on', itemKey(x) === sel); p.setAttribute('aria-pressed', itemKey(x) === sel); });
    $('.where').innerHTML = `Within ${radiusKm} km · ${inR().length} nearby`;
    const [o, i] = $$('.zoom button').reverse(); o.disabled = radiusKm >= 20; i.disabled = radiusKm <= 1;
  }
  renderFeed = function(){
    if (!$('.map')) {
      $('#feed').innerHTML = `<div class="map">${ground()}<span class="reach"></span><span class="you"></span>${near().map(x => `<button class="pin" data-k="${x.t}" data-pick="${itemKey(x)}" aria-label="${KIND[x.t]}: ${esc(x.title)}, ${x.km} km"><span>${ico(x.ic)}</span></button>`).join('')}
        <button class="where" data-radius-open></button><div class="zoom"><button data-zoom="-1" aria-label="Zoom in, smaller radius">${ico('plus')}</button><button data-zoom="1" aria-label="Zoom out, bigger radius"><svg class="i" viewBox="0 0 24 24" aria-hidden="true"><path d="M5 12h14"/></svg></button></div></div>
        <div class="ms"><button class="grab"></button><div class="ms-top"></div><div class="ms-list"></div></div>`;
      const ms = $('.ms'); let y0 = null, h0, moved;
      ms.addEventListener('pointerdown', e => { if (!e.target.closest('.grab,.ms-top')) return; y0 = e.clientY; h0 = ms.offsetHeight; moved = 0; });
      addEventListener('pointermove', e => { if (y0 === null) return; moved = y0 - e.clientY; if (Math.abs(moved) > 5) { ms.classList.add('drag'); height(Math.max(80, Math.min(dets()[2] + 12, h0 + moved))); } });
      const end = () => { if (y0 === null) return; y0 = null; ms.classList.remove('drag'); if (Math.abs(moved) <= 5) return; const h = ms.offsetHeight + Math.sign(moved) * 60, d = dets(); settle(d.reduce((b, v, i) => Math.abs(v - h) < Math.abs(d[b] - h) ? i : b, 0)); };
      addEventListener('pointerup', end); addEventListener('pointercancel', end);
      ms.addEventListener('click', e => { if (Math.abs(moved) > 5) { e.stopPropagation(); e.preventDefault(); moved = 0; } }, true);
      $('.grab').addEventListener('click', () => settle(det === 2 ? 1 : det + 1));
      $('#feed').addEventListener('click', e => {
        const z = e.target.closest('[data-zoom]'), p = e.target.closest('[data-pick]'), k = e.target.closest('[data-kind-pick]');
        if (z) stepRadius(+z.dataset.zoom);
        if (k) { kinds = kinds === k.dataset.kindPick ? 'all' : k.dataset.kindPick; pins(); sheetUI(); }
        if (e.target.closest('[data-unpick]')) { sel = ''; pins(); sheetUI(); $('.grab').focus(); }
        if (p) { sel = p.dataset.pick; if (kinds !== 'all' && !sel.startsWith(kinds)) kinds = 'all'; pins(); sheetUI(); $('.ms-list').scrollTop = 0; settle(1); }
      });
      settle(1);
    }
    if (sel && !inR().some(x => itemKey(x) === sel)) sel = '';
    pins(); sheetUI();
  };
  const appleExplore = afterExplore;
  afterExplore = () => { // number each result and drop the same number on the map strip
    appleExplore();
    const arts = $$('#exploreList article'); if (!arts.length) return;
    const km = a => a.dataset.help ? HELPS.find(h => h.id == a.dataset.help).km : SEG[seg][a.dataset.idx].km;
    arts[0].insertAdjacentHTML('beforebegin', `<div class="strip" role="img" aria-label="Map of ${plural(arts.length, 'result')}">${ground()}<span class="you"></span>${arts.map((a, i) => { const r = 34 + Math.pow(km(a) / radiusKm, .62) * 108, t = (i * 137.5 - 150) * Math.PI / 180; return `<b style="transform:translate(${Math.cos(t) * r}px,${Math.max(-62, Math.min(62, Math.sin(t) * r * .6))}px)">${i + 1}</b>`; }).join('')}</div>`);
    arts.forEach((a, i) => a.querySelector('.tile').insertAdjacentHTML('beforeend', `<em>${i + 1}</em>`));
  };
