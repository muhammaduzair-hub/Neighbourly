  /* ---- Social: neighbours, prompt, one mixed thread ---- */
  TITLES.home = 'Neighbourly'; $('#title').textContent = 'Neighbourly';
  const tint = s => 'av' + (s.charCodeAt(0) + 3 * s.charCodeAt(1)) % 5;
  $('.screen[data-screen="home"]').insertAdjacentHTML('afterbegin', `<div class="hrow pals" id="pals"></div><div class="seg" id="hseg" role="tablist" aria-label="Show">${[['all','Nearby'],['help','Help'],['event','Events']].map(([k, l], i) => `<button role="tab" aria-selected="${!i}" data-h="${k}">${l}</button>`).join('')}</div>`);
  bindSeg($('#hseg'), b => { homeF = b.dataset.h; renderFeed(); });
  const pals = () => [['Ravi', 'RP', .4, 'ravi', 1], ['Tom', 'TW', 1.1, '', 0], ['Maple Elec.', 'ME', 1.8, 'elec', 1], ['Nadia', 'NS', 3.2, '', 0]].filter(p => p[2] <= radiusKm);
  const side = (x, minis) => `<div class="side"><div class="avatar ${tint(x.init)}">${x.init}</div><i></i>${minis && minis.length ? `<div class="minis">${minis.map(m => `<div class="avatar ${tint(m)}"></div>`).join('')}</div>` : ''}</div>`;
  renderFeed = function(){
    $('#pals').innerHTML = `<button class="pal rd" data-radius-open aria-label="Change radius, now ${radiusKm} km"><div class="avatar">${radiusKm} km</div><span>Radius</span><span class="meta">Change</span></button>` + pals().map(p => `<button class="pal ${p[4] ? 'new' : ''}" data-pal="${p[3]}" aria-label="${p[0]}, ${p[2]} km away${p[4] ? ', new message' : ''}"><div class="avatar ${tint(p[1])}">${p[1]}</div><span>${p[0]}</span><span class="meta">${p[2]} km</span></button>`).join('');
    const list = shown();
    $('#feed').innerHTML = `<button class="ask" data-ask><div class="avatar ${tint('AK')}">AK</div>What’s happening on your street?<b>Post</b></button>` + (list.map(x => {
      const hd = `<div class="hd"><span class="name">${esc(x.by)}</span><span class="meta">${x.km} km${x.t === 'event' ? '' : ' · ' + x.when.replace(' ago', '')}</span></div>`;
      if (x.t === 'post') return `<article class="th" data-item="post:${x.id}">${side(x, ['TW', 'NS'])}<div>${hd}<p class="txt">${esc(x.title)}</p>${x.p.media ? '<div class="media" role="img" aria-label="Photo of the riverside path"></div>' : ''}${acts(x.p)}</div></article>`;
      if (x.t === 'help') return `<article class="th" data-item="help:${x.id}">${side(x, x.h.resp.map(r => r.init))}<div>${hd}<p class="txt">${esc(x.h.desc)}</p><div class="sub"><div class="in"><span><span class="t">${esc(x.title)}</span><span class="meta" style="display:block">${x.h.pref} · ${openCount(x.h)}</span></span><button class="btn sm ${x.h.mine || x.h.status !== 'open' ? 'q' : ''}" data-item="help:${x.id}">${x.h.mine ? 'View' : 'I can help'}</button></div></div></div></article>`;
      return `<article class="th" data-item="event:${x.id}">${side(x, x.e.people.slice(0, 3))}<div>${hd}<p class="txt">${esc(x.e.desc)}</p><div class="sub"><div class="media">${scene(evScene(x.id))}</div><div class="in"><span><span class="t">${esc(x.title)}</span><span class="meta" style="display:block">${x.when} · ${x.e.going} going</span></span><button class="btn sm ${x.e.mine || x.e.rsvp ? 'q' : ''}" data-item="event:${x.id}">${x.e.mine ? 'Manage' : x.e.rsvp ? 'Going' : 'RSVP'}</button></div></div></div></article>`;
    }).join('') || noneNear());
  };
  document.addEventListener('click', e => {
    const p = e.target.closest('[data-pal]'); if (p) { if (p.dataset.pal) openChat(p.dataset.pal); else { go('explore'); $('[data-screen="explore"] [data-seg="people"]').click(); } }
    const a = e.target.closest('[data-ask]'); if (a) openComposer('post', a);
  });
  /* Hearts fly out when a like lands */
  $('#feed').addEventListener('click', e => {
    const l = e.target.closest('[data-like]'); if (!l || l.getAttribute('aria-pressed') !== 'true' || reduced()) return;
    const th = l.closest('.th'), r = th.getBoundingClientRect(), b = l.getBoundingClientRect(), z = r.width / th.offsetWidth;
    for (let i = 0; i < 6; i++) { const s = document.createElement('span'); s.className = 'burst'; s.innerHTML = ico('heart', 1); s.style.cssText = `left:${(b.left - r.left) / z + 20}px;top:${(b.top - r.top) / z + 20}px;--dx:${(i - 2.5) * 22}px;--dy:${-50 - (i % 3) * 26}px;--dr:${(i - 2.5) * 14}deg;animation-delay:${i * 35}ms`; th.append(s); setTimeout(() => s.remove(), 1100); }
  });
  afterExplore = () => { $$('#exploreList [data-kind="people"] .tile').forEach(t => t.classList.add(tint(t.textContent))); };
