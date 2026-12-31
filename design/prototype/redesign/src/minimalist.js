  /* ---- Minimalist: one sentence, then a list ordered by distance ---- */
  const WORDS = ['Nothing is', 'One thing is', 'Two things are', 'Three things are', 'Four things are', 'Five things are', 'Six things are', 'Seven things are', 'Eight things are', 'Nine things are', 'Ten things are'];
  renderFeed = function(){
    const all = inR(), n = all.length, list = shown();
    $('#feed').innerHTML = `
      <p class="say">${WORDS[n] || n + ' things are'} happening within <button data-radius-open aria-label="Change radius, now ${radiusKm} km">${radiusKm} km</button> of you.</p>
      <div class="hf" role="group" aria-label="Show">${[['all','All'],['help','Help'],['event','Events'],['post','Posts']].map(([k, l]) => `<button data-hf="${k}" aria-pressed="${homeF === k}">${l}</button>`).join('')}</div>
      ${list.map((x, i) => `<button class="li" data-item="${x.t}:${x.id}" style="animation-delay:${i * 35}ms">
        <span class="km">${x.km} <small>km</small></span>
        <span><span class="tt">${esc(x.title)}</span><span class="meta">${x.t === 'help' ? `${x.h.mine ? 'You' : x.by} · ${openCount(x.h)}` : x.t === 'event' ? `${x.when} · ${x.e.going} of ${x.e.limit} going` : `${x.by} · ${x.when}`}</span></span>
      </button>`).join('') || (n ? '<p class="meta">None of these nearby.</p>' : noneNear())}`;
  };
