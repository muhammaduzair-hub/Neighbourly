  /* ---- Gradient: sky by the clock, category tiles that fold into a bar ---- */
  TITLES.home = 'Nearby'; $('#title').textContent = 'Nearby';
  const hr = +(new URLSearchParams(location.search).get('h') || new Date().getHours());
  const sky = hr < 5 || hr >= 20 ? 'night' : hr < 9 ? 'dawn' : hr < 16 ? 'day' : 'dusk';
  device.dataset.sky = sky;
  const hi = hr < 12 && hr >= 5 ? 'Good morning' : hr >= 12 && hr < 17 ? 'Good afternoon' : 'Good evening';
  const CATS = [['help', 'help', 'Help', 'hands'], ['event', 'events', 'Events', 'cal'], ['service', 'services', 'Services', 'tools'], ['people', 'people', 'People', 'face']];
  device.insertAdjacentHTML('beforeend', `<div class="catbar">${CATS.map(c => `<button data-g="${c[0]}" data-jump="${c[1]}" aria-label="${c[2]}">${ico(c[3])}</button>`).join('')}</div>`);
  renderFeed = function(){
    const all = inR(), n = {help: all.filter(x => x.t === 'help').length, event: all.filter(x => x.t === 'event').length, service: SEG.services.filter(s => s.km <= radiusKm).length, people: SEG.people.filter(s => s.km <= radiusKm).length};
    const small = all.filter(x => x.t !== 'post'), posts = all.filter(x => x.t === 'post');
    $('#feed').innerHTML = `<div class="sky"><span class="orb"></span>${scene('homes').replace(/<circle[^>]*>/, '')}<p class="hello">${hi}, Amina</p></div>
      <div class="under"><button class="rad" data-radius-open><span>Happening near you</span><span>${radiusKm} km</span></button>
      <div class="cats">${CATS.map(c => `<button class="cat" data-g="${c[0]}" data-jump="${c[1]}">${ico(c[3])}<span>${c[2]}<b>${n[c[0]]}</b></span></button>`).join('')}</div>
      <div class="sech"><h2>Closest first</h2></div>
      ${small.map(x => `<button class="it" data-item="${x.t}:${x.id}"><span class="dot" data-g="${x.t}">${ico(x.ic)}</span><span><span class="tt">${esc(x.title)}</span><span class="meta">${x.t === 'help' ? openCount(x.h) : x.when + ' · ' + x.e.going + ' going'}</span></span><span class="km">${x.km} km</span></button>`).join('') || noneNear()}
      ${posts.length ? `<div class="sech"><h2>From neighbours</h2></div>` + posts.map(x => `<article class="card" data-item="post:${x.id}"><div class="row"><div class="avatar">${x.init}</div><div><div class="name">${x.by}</div><div class="meta">${x.when} · ${x.km} km away</div></div></div><p class="body">${esc(x.title)}</p>${x.p.media ? '<div class="media" role="img" aria-label="Photo of the riverside path"></div>' : ''}${acts(x.p)}</article>`).join('') : ''}</div>`;
  };
  main().addEventListener('scroll', () => { const y = main().scrollTop; device.classList.toggle('solid', y > 200); device.classList.toggle('folded', y > 470); }, {passive: true});
