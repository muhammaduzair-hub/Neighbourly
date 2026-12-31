  /* ---- Sky: drag the sun along its path to set the radius ---- */
  TITLES.home = 'Sky'; $('#title').textContent = 'Sky';
  device.insertAdjacentHTML('afterbegin', `<div class="town">${scene('homes').replace(/<circle[^>]*>/, '')}</div>`);
  const sunAt = t => { const w = device.clientWidth; return [w * (.09 + .82 * t), 184 - Math.sin(Math.PI * (.08 + .84 * t)) * 92]; };
  const word = n => n === 0 ? 'Quiet' : n < 4 ? 'A few neighbours about' : n < 7 ? 'Neighbourly' : 'Lively';
  renderFeed = function(){
    if (!$('.sunny')) {
      $('#feed').innerHTML = `<div class="sunny"><svg preserveAspectRatio="none" aria-hidden="true"><path fill="none" stroke="var(--text)" stroke-opacity=".32" stroke-width="1.5" stroke-dasharray="2 6" stroke-linecap="round"/></svg><input type="range" min="1" max="20" aria-label="Discovery radius in km"><span class="orb"></span><p class="big"></p><p class="cond" role="status"></p><p class="hint">Drag the sun to look further</p></div><div id="skyb"></div>`;
      const r = $('.sunny input'), o = $('.orb');
      r.addEventListener('pointerdown', () => o.classList.add('drag')); ['pointerup', 'pointercancel', 'blur'].forEach(n => r.addEventListener(n, () => o.classList.remove('drag')));
      r.addEventListener('input', () => setRadius(+r.value));
    }
    const all = inR(), t = (radiusKm - 1) / 19, [x, y] = sunAt(t), ev = all.filter(i => i.t === 'event'), hp = all.filter(i => i.t === 'help' && i.h.status === 'open');
    $('.sunny path').setAttribute('d', Array.from({length: 41}, (_, i) => (i ? 'L' : 'M') + sunAt(i / 40).map(n => n.toFixed(1)).join(' ')).join(''));
    $('.sunny input').value = radiusKm; $('.orb').style.setProperty('--sx', x + 'px'); $('.orb').style.setProperty('--sy2', y + 'px');
    $('.sunny .big').innerHTML = `${radiusKm}<small>km</small>`; $('.sunny .cond').textContent = `${word(all.length)}: ${all.length} nearby`;
    $('#skyb').innerHTML = !all.length ? `<div class="pan">${noneNear()}</div>` : `<section class="pan"><h2>By distance</h2><div class="hrs">${all.map(x => `<button data-item="${itemKey(x)}" aria-label="${esc(x.title)}, ${x.km} km"><span>${x.km}</span>${ico(x.ic)}<span class="v">${KIND[x.t]}</span></button>`).join('')}</div></section>
      <section class="pan" style="padding-bottom:4px"><h2>Help and events, how far to walk</h2>${all.filter(x => x.t !== 'post').map(x => `<button class="rr" data-item="${itemKey(x)}">${ico(x.ic)}<span class="tt">${esc(x.title)}</span><span class="bar2"><i style="--w:${Math.max(3, x.km / radiusKm * 100)}%"></i>${x.km} km</span></button>`).join('')}</section>
      <div class="duo"><button class="pan" data-jump="help"><h2>Open requests</h2><span class="v">${hp.length}</span><span class="meta">${hp[0] ? 'Closest is ' + hp[0].km + ' km away' : 'Nobody needs help now'}</span></button><button class="pan" data-jump="events"><h2>Next event</h2><span class="v">${ev[0] ? ev[0].when.split(' ')[0] : 'None'}</span><span class="meta">${ev[0] ? esc(ev[0].title) + ', ' + ev[0].when.split(' ').slice(1).join(' ') : 'Try a wider radius'}</span></button></div>
      ${all.filter(x => x.t === 'post').map(x => `<article class="pan p" data-item="${itemKey(x)}"><h2>${esc(x.by)}, ${x.km} km, ${x.when}</h2><p class="body">${esc(x.title)}</p>${x.p.media ? '<div class="media" role="img" aria-label="Photo of the riverside path"></div>' : ''}${acts(x.p)}</article>`).join('')}`;
  };
