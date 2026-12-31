  /* ---- Apple HIG: large title, featured shelf, grouped list ---- */
  $$('main>.screen').forEach(s => s.insertAdjacentHTML('afterbegin', `<div class="lt" aria-hidden="true">${{home:'Nearby'}[s.dataset.screen] || TITLES[s.dataset.screen]}</div>`));
  TITLES.home = 'Nearby';
  $('[data-screen="home"] .chip').innerHTML = `📍 <span>Within <span data-radius-label>${radiusKm} km</span></span>`;
  $('#title').textContent = 'Nearby';
  const cell = x => `<button class="cell" data-item="${x.t}:${x.id}"><span class="tile" data-c="${x.ic}">${ico(x.ic)}</span>
      <span class="in"><span class="tt">${esc(x.title)}</span><span class="meta">${x.km} km · ${openCount(x.h)}</span></span><span class="chev">${ico('right')}</span></button>`;
  renderFeed = function(){
    const all = inR(), ev = all.filter(x => x.t === 'event'), hp = all.filter(x => x.t === 'help'), ps = all.filter(x => x.t === 'post');
    const head = (t, j) => `<div class="sech"><h2>${t}</h2>${j ? `<button class="link" data-jump="${j}" aria-label="See all: ${t}">See All</button>` : ''}</div>`;
    $('#feed').innerHTML = !all.length ? noneNear() : `
      ${ev.length ? `<div class="hrow">${ev.map(x => `<button class="feat" data-item="event:${x.id}"><span class="media" style="display:block">${scene(evScene(x.id))}</span>
        <span class="in"><span class="kick">${x.when}</span><span class="t">${esc(x.title)}</span><span class="meta">${x.e.where} · ${x.km} km · ${x.e.going} going</span></span></button>`).join('')}</div>` : ''}
      ${hp.length ? head('Neighbours Need Help', 'help') + `<div class="grp">${hp.map(cell).join('')}</div>` : ''}
      ${ps.length ? head('Latest') + ps.map(x => `<article class="card" data-item="post:${x.id}"><div class="row"><div class="avatar">${x.init}</div><div><div class="name">${x.by}</div><div class="meta">${x.when} · ${x.km} km away</div></div></div>
        <p class="body">${esc(x.title)}</p>${x.p.media ? '<div class="media" role="img" aria-label="Photo of the riverside path"></div>' : ''}${acts(x.p)}</article>`).join('') : ''}`;
  };
  afterExplore = () => { $$('#exploreList article').forEach(a => { const c = a.dataset.help ? CAT[HELPS.find(h => h.id == a.dataset.help).cat] : seg === 'services' ? CAT[SEG.services[a.dataset.idx].cat] : ''; if (c) a.querySelector('.tile').dataset.c = c; }); };
