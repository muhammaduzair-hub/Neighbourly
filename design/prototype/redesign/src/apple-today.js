  /* ---- Today: story cards that expand into the page they open ---- */
  TITLES.home = 'Today'; $('#title').textContent = 'Today';
  $('.screen[data-screen="home"] .lt').innerHTML = `<small>${new Date().toLocaleDateString('en-GB', {weekday: 'long', day: 'numeric', month: 'long'})}</small>Today`;
  let from = null;
  const tItem = openItem;
  openItem = (k, el) => { from = (el.closest('.story') || el).getBoundingClientRect(); tItem(k, el); };
  const tSub = openSub;
  openSub = (v, o) => {
    const d = device.getBoundingClientRect(), r = from; from = null;
    v.classList.toggle('grown', !!r);
    if (r) [['--t', r.top - d.top], ['--l', r.left - d.left], ['--r', d.right - r.right], ['--b', d.bottom - r.bottom]].forEach(([k, n]) => v.style.setProperty(k, Math.max(0, n) + 'px'));
    tSub(v, o);
  };
  renderFeed = function(){
    const all = inR(), ev = all.filter(x => x.t === 'event'), hp = all.filter(x => x.t === 'help'), ps = all.filter(x => x.t === 'post');
    const E = (x, k) => x ? `<button class="story full" data-item="${itemKey(x)}">${scene(evScene(x.id))}<span class="cp"><span class="k">${k}</span><span class="h">${esc(x.title)}</span><span class="d">${x.when}, ${x.e.where}. ${x.e.going} neighbours going, ${x.km} km away.</span></span></button>` : '';
    const P = x => x ? `<article class="story say" data-item="${itemKey(x)}"><span class="k">${esc(x.by)} · ${x.km} km</span><span class="h">${esc(x.title)}</span>${acts(x.p)}</article>` : '';
    const M = x => `<article class="story full" data-item="${itemKey(x)}">${scene('river')}<span class="cp"><span class="k">${esc(x.by)} · ${x.km} km</span><span class="h" style="font-size:25px">${esc(x.title)}</span><span class="d">${x.when} · ${plural(x.p.likes, 'like')}, ${plural(x.p.comments, 'comment')}</span></span></article>`;
    const H = hp.length ? `<div class="story list"><span class="k">Lend a hand</span><span class="h" style="font-size:26px">${hp.filter(x => x.h.status === 'open').length ? 'Small favours, close to home' : 'All helped for now'}</span>${hp.map(x => `<button class="cell" data-item="${itemKey(x)}"><span class="tile" data-c="${x.ic}">${ico(x.ic)}</span><span class="in"><span class="tt">${esc(x.title)}</span><span class="meta">${x.km} km · ${openCount(x.h)}</span></span><span class="get">${x.h.mine || x.h.status !== 'open' ? 'View' : 'Help'}</span></button>`).join('')}</div>` : '';
    const R = `<button class="radi" data-radius-open>📍<span>Your radius<span class="meta">${plural(all.length, 'story').replace('storys', 'stories')} near you</span></span><b>${radiusKm} km</b></button>`;
    $('#feed').innerHTML = all.length ? E(ev[0], 'Event of the day') + H + R + ps.map(x => x.p.media ? M(x) : P(x)).join('') + ev.slice(1).map(x => E(x, 'Coming up')).join('') : R + noneNear();
  };
