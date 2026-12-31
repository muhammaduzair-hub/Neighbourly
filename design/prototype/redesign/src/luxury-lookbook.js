  /* ---- Lookbook: vertical pages, one neighbour each ---- */
  let page = 0;
  function turnTo(i){ const l = $('.look'); l.scrollTo({top: i * l.clientHeight, behavior: reduced() ? 'auto' : 'smooth'}); }
  function onPage(){
    const l = $('.look'), p = $$('.pg', l); if (!p.length || !l.clientHeight) return;
    page = Math.max(0, Math.min(p.length - 1, Math.round(l.scrollTop / l.clientHeight)));
    p.forEach((x, i) => { x.classList.toggle('in', i === page); x.inert = i !== page; });
    device.dataset.tone = p[page].matches('.ev,.hp,.ph') ? 'on' : 'off';
    $('.strip2 .n').textContent = `${page + 1} of ${p.length}`;
    $('[data-turn="-1"]').disabled = !page; $('[data-turn="1"]').disabled = page === p.length - 1;
  }
  renderFeed = function(){
    const all = inR(), order = [...all.filter(x => x.t === 'event'), ...all.filter(x => x.t !== 'event')].sort((a, b) => a.km - b.km);
    const first = order.findIndex(x => x.t === 'event'); if (first > 0) order.unshift(order.splice(first, 1)[0]); // open on a picture
    const P = x => { const k = itemKey(x);
      if (x.t === 'event') return `<article class="pg ev" data-item="${k}">${scene(evScene(x.id))}<p class="by">${x.e.mine ? 'You are hosting' : esc(x.by) + ' invites you'}</p><h2 class="t">${esc(x.title)}</h2><p class="ft">${x.when}, ${x.e.where}, ${x.km} km away</p><button class="rs" data-item="${k}">${x.e.mine ? 'View guest list' : x.e.rsvp ? 'You are going' : 'Reply'}</button></article>`;
      if (x.t === 'help') return `<article class="pg hp" data-item="${k}"><p class="by">${x.h.mine ? 'You asked' : esc(x.by) + ' asks'}, ${x.km} km away</p><h2 class="t">${esc(x.title)}</h2><p class="ft">${esc(x.h.desc)}</p><button class="rs" data-item="${k}">${x.h.mine || x.h.status !== 'open' ? 'View request' : 'Offer help'}</button></article>`;
      return `<article class="pg ps ${x.p.media ? 'ph' : ''}" data-item="${k}">${x.p.media ? `<span class="pic">${scene('river')}</span>` : ''}<h2 class="t">${esc(x.title)}</h2><p class="by">${esc(x.by)}, ${x.when}, ${x.km} km away</p><button class="rs" data-item="${k}">Read and reply</button></article>`; };
    const keep = Math.min(page, order.length - 1);
    $('#feed').innerHTML = `<div class="look" tabindex="0" role="group" aria-label="Neighbours, one per page">${order.map(P).join('') || `<div class="pg in"><h2 class="t">Quiet here</h2><p class="ft">Nothing within ${radiusKm} km yet.</p></div>`}</div>
      <div class="strip2"><button class="rd" data-radius-open>Within ${radiusKm} km</button><div><span class="n"></span><button data-turn="-1" aria-label="Previous page"><span style="display:grid;place-items:center;transform:rotate(90deg)">${ico('left')}</span></button><button data-turn="1" aria-label="Next page"><span style="display:grid;place-items:center;transform:rotate(90deg)">${ico('right')}</span></button></div></div>`;
    const l = $('.look'); l.addEventListener('scroll', onPage, {passive: true}); l.scrollTop = Math.max(0, keep) * l.clientHeight; onPage();
  };
  $('#feed').addEventListener('click', e => { const t = e.target.closest('[data-turn]'); if (t) turnTo(page + +t.dataset.turn); });
  const lkGo = go; go = n => { lkGo(n); if (n === 'home') { const l = $('.look'); l.scrollTop = page * l.clientHeight; onPage(); } };
  setTimeout(onPage, 0);
