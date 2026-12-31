  /* ---- Grand Hotel: lift dial + pigeonholes with shutters ---- */
  TITLES.home = 'The Neighbourly'; $('#title').textContent = 'The Neighbourly';
  const FLOORS = [1, 2, 5, 10, 20], ANG = [-74, -37, 0, 37, 74];
  const angle = v => { const i = Math.max(1, FLOORS.findIndex(f => f >= v)), a = FLOORS[i - 1], b = FLOORS[i]; return ANG[i - 1] + (ANG[i] - ANG[i - 1]) * (v - a) / (b - a); };
  const pol = (a, r) => [Math.sin(a * Math.PI / 180) * r, -Math.cos(a * Math.PI / 180) * r];
  const at = (a, r) => { const [x, y] = pol(a, r); return `${(165 + x).toFixed(1)} ${(166 + y).toFixed(1)}`; };
  renderFeed = function(){
    if (!$('.lobby')) {
      const rays = Array.from({length: 37}, (_, i) => -90 + i * 5).map(a => `M${at(a, 122)}L${at(a, a % 37 === 0 ? 112 : 117)}`).join('');
      $('#feed').innerHTML = `<div class="lobby"><div class="lift" role="group" aria-label="Radius in km"><svg viewBox="0 0 330 190" aria-hidden="true"><g fill="none" stroke="#C49B48"><path d="M1 166A164 164 0 0 1 329 166Z" stroke-width="2" fill="#0A2E23"/><path d="M9 166A156 156 0 0 1 321 166" stroke-width=".8"/><path d="M42 166A123 123 0 0 1 288 166" stroke-width="1.5"/><path d="${rays}" stroke-width="1"/><path d="M95 166A70 70 0 0 1 235 166" stroke-width=".8" opacity=".6"/>${[-60, -30, 0, 30, 60].map(a => `<path d="M${at(a, 24)}L${at(a - 9, 70)}M${at(a, 24)}L${at(a + 9, 70)}" stroke-width=".7" opacity=".5"/>`).join('')}</g></svg>
          ${FLOORS.map((f, i) => { const [x, y] = pol(ANG[i], 140); return `<button data-floor="${f}" style="--x:${x}px;--y:${y}px" aria-label="${f} km">${f}</button>`; }).join('')}<span class="arm"></span><span class="hub"></span></div><p class="say" role="status"></p></div>
        <div class="sech"><h2>Your pigeonholes</h2><button class="link" data-radius-open>Set exactly</button></div><div class="rack">${near().map((x, i) => `<button class="hole" data-item="${itemKey(x)}" style="--tilt:${[-1.5, 1, 1.8, -1][i % 4]}deg"><span class="note"><span class="k"></span><span class="tt">${esc(x.title)}</span></span><span class="shut"></span><span class="plate">${x.km} km</span></button>`).join('')}</div>`;
      $('.lift').addEventListener('click', e => { const b = e.target.closest('[data-floor]'); if (b) setRadius(+b.dataset.floor); });
    }
    $('.arm').style.setProperty('--deg', angle(radiusKm) + 'deg');
    $$('[data-floor]').forEach(b => b.setAttribute('aria-pressed', +b.dataset.floor === radiusKm));
    $('.lobby .say').textContent = `${inR().length ? plural(inR().length, 'note') : 'No notes'} within ${radiusKm} km`;
    near().forEach(x => { const h = $(`.hole[data-item="${itemKey(x)}"]`); if (!h) return; const out = x.km > radiusKm; h.disabled = out; h.setAttribute('aria-label', out ? `Closed, ${x.km} km away` : `${KIND[x.t]}: ${x.title}, ${x.km} km`);
      h.querySelector('.k').textContent = x.t === 'event' ? 'Invitation, ' + x.when.split(' ')[0] : x.t === 'help' ? (x.h.mine ? 'Your request' : 'A favour') : 'From ' + x.by.split(' ')[0]; });
  };
