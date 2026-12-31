  /* ---- Glass: radar + radius ruler + carousel, all linked ---- */
  $('#title').textContent = TITLES.home = 'Around you';
  const lens = document.createElement('span'); lens.className = 'lens'; $('nav.tabs').prepend(lens);
  const moveLens = () => { const t = $('nav.tabs [aria-current]'); if (t) { lens.style.width = t.offsetWidth + 'px'; lens.style.transform = `translateX(${t.offsetLeft}px)`; } };
  const gGo = go; go = n => { gGo(n); moveLens(); };
  let picked = '';
  const key = x => x.t + ':' + x.id;
  const RAD = 180;
  function place(){
    near().forEach((x, i) => {
      const b = $(`.blip[data-b="${key(x)}"]`); if (!b) return;
      const r = 34 + Math.pow(Math.min(x.km / radiusKm, 1.3), .62) * (RAD - 58), a = (i * 137.5 - 60) * Math.PI / 180;
      b.style.setProperty('--bx', Math.cos(a) * r + 'px'); b.style.setProperty('--by', Math.sin(a) * r + 'px');
      const out = x.km > radiusKm; b.classList.toggle('off', out); b.tabIndex = out ? -1 : 0;
    });
    $$('.radar .rl').forEach((l, i) => l.textContent = [radiusKm, radiusKm * .5].map(v => (v >= 1 ? Math.round(v * 2) / 2 : v.toFixed(1)) + ' km')[i]);
  }
  function mark(k, scroll){
    picked = k;
    $$('.blip').forEach(b => b.classList.toggle('on', b.dataset.b === k));
    $$('.hc').forEach(c => c.classList.toggle('on', c.dataset.item === k));
    const c = $(`.hc[data-item="${k}"]`), row = $('#near');
    if (scroll && c) row.scrollTo({left: c.offsetLeft - 16, behavior: reduced() ? 'auto' : 'smooth'});
  }
  function lists(){
    const all = inR();
    $('#near').innerHTML = all.map(x => `<button class="card hc" data-item="${key(x)}"><span class="top"><span>${{help:'Help', event:'Event', post:'Post'}[x.t]}</span><span>${x.km} km</span></span><span class="tt">${esc(x.title)}</span>
      <span class="meta">${x.t === 'help' ? `${x.h.mine ? 'You' : x.by} · ${openCount(x.h)}` : x.t === 'event' ? `${x.when} · ${x.e.going} going` : `${x.by} · ${x.when}`}</span></button>`).join('') || noneNear();
    $('#rcount').textContent = `${all.length} nearby`;
    $('#posts').innerHTML = all.filter(x => x.t === 'post').map(x => `<article class="card" data-item="post:${x.id}"><div class="row"><div class="avatar">${x.init}</div><div><div class="name">${x.by}</div><div class="meta">${x.when} · ${x.km} km away</div></div></div><p class="body">${esc(x.title)}</p>${x.p.media ? '<div class="media" role="img" aria-label="Photo of the riverside path"></div>' : ''}${acts(x.p)}</article>`).join('');
    if (all.length) mark(all.some(x => key(x) === picked) ? picked : key(all[0]));
  }
  renderFeed = function(){
    if (!$('.radar')) {
      $('#feed').innerHTML = `<div class="radar"><span class="rg"></span><span class="rg"></span><span class="rg"></span><span class="rl" style="top:420px"></span><span class="rl" style="top:359px"></span><span class="me" aria-hidden="true"></span>
        ${near().map(x => `<button class="blip" data-b="${key(x)}" aria-label="${esc(x.title)}, ${x.km} km">${ico(x.ic)}</button>`).join('')}</div>
        <div class="rule"><output id="rout"></output><span class="meta" id="rcount"></span><input id="rrange" type="range" min="1" max="20" step="1" aria-label="Discovery radius in km"></div>
        <div class="hrow" id="near"></div><div class="sech"><h2>From neighbours</h2></div><div id="posts"></div>`;
      $('#rrange').addEventListener('input', e => { radiusKm = +e.target.value; updateRadiusUI(); renderFeed(); renderExplore(); });
      $('.radar').addEventListener('click', e => { const b = e.target.closest('.blip'); if (!b) return; if (picked === b.dataset.b) openItem(picked, b); else mark(b.dataset.b, true); });
      let st; $('#near').addEventListener('scroll', e => { clearTimeout(st); st = setTimeout(() => { const r = e.target, c = $$('.hc', r); const end = r.scrollLeft + r.clientWidth >= r.scrollWidth - 4; const n = end ? c[c.length - 1] : c.find(x => x.offsetLeft - 16 >= r.scrollLeft - 40); if (n && r.scrollLeft > 4) mark(n.dataset.item); }, 90); }, {passive: true});
    }
    $('#rout').textContent = radiusKm + ' km'; $('#rrange').value = radiusKm;
    place(); lists();
  };
  setTimeout(moveLens, 0); document.fonts?.ready.then(moveLens);
