  /* ================= Redesign: shared layer ================= */
  if (self !== top) HTMLElement.prototype.focus = function(){}; // gallery frames never take focus
  const ICON = {
    pin:'<path d="M12 21s-6.5-5.6-6.5-11a6.5 6.5 0 0 1 13 0C18.5 15.4 12 21 12 21z"/><circle cx="12" cy="10" r="2.300"/>',
    search:'<circle cx="11" cy="11" r="6.500"/><path d="m16 16 4.500 4.500"/>',
    chat:'<path d="M20.500 11.500a8 8 0 0 1-11.700 7.100L4 20l1.400-4.500a8 8 0 1 1 15.100-4z"/>',
    bell:'<path d="M6 10a6 6 0 1 1 12 0c0 5 2 6.500 2 6.500H4S6 15 6 10z"/><path d="M10 20a2.200 2.200 0 0 0 4 0"/>',
    belloff:'<path d="M6 10a6 6 0 0 1 9.500-4.900M18 10c0 5 2 6.500 2 6.500H9M10 20a2.200 2.200 0 0 0 4 0M4 4l16 16"/>',
    cal:'<rect x="4" y="5.500" width="16" height="15" rx="2.500"/><path d="M4 10h16M8.500 3v4M15.500 3v4"/>',
    block:'<circle cx="12" cy="12" r="8.500"/><path d="m6 6 12 12"/>',
    tools:'<path d="M3.500 9h17v10.500h-17zM8.500 9V5.500h7V9M3.500 13.500h17M12 12v3"/>',
    wrench:'<path d="M14.500 6.500a4.500 4.500 0 0 1 5.800-1.200l-3 3 1 2.400 2.400 1 .2-.2a4.500 4.500 0 0 1-6.400 3.700L8 21.700 4.300 18l6.500-6.500a4.500 4.500 0 0 1 3.700-5z" transform="translate(-.5 -1.500)"/>',
    camera:'<path d="M4 8h3.500L9 5.500h6L16.500 8H20v11H4z"/><circle cx="12" cy="13" r="3.500"/>',
    x:'<path d="m6 6 12 12M18 6 6 18"/>', flag:'<path d="M6 21V4h11l-2 4 2 4H6"/>', dots:'<path d="M5 12h.01M12 12h.01M19 12h.01" stroke-width="3"/>',
    receipt:'<path d="M6 3.500h12V21l-3-2-3 2-3-2-3 2zM9.500 8.500h5M9.500 12.500h5"/>',
    hands:'<path d="M12 20s-7.500-4.500-7.500-10A4 4 0 0 1 12 7.500 4 4 0 0 1 19.500 10c0 5.500-7.500 10-7.500 10z"/><path d="M8.500 12.500 11 15l4.500-4.500"/>',
    face:'<circle cx="12" cy="12" r="8.500"/><path d="M8.500 14.500a4.500 4.500 0 0 0 7 0M9 10h.01M15 10h.01"/>',
    trash:'<path d="M4.500 7h15M9 7V4.500h6V7M6.500 7l1 13h9l1-13"/>', folder:'<path d="M3.500 6h6l2 2.500h9V19h-17z"/>',
    link:'<path d="M10 14a4 4 0 0 0 5.700 0l3-3A4 4 0 0 0 13 5.300l-1 1M14 10a4 4 0 0 0-5.700 0l-3 3a4 4 0 0 0 5.700 5.700l1-1"/>',
    save:'<path d="M6.500 4h11v16.500L12 16.500l-5.500 4z"/>', wave:'<path d="M20 12a8 8 0 1 1-2.500-5.800M20 4v4.500h-4.500"/>',
    house:'<path d="M4 10.500 12 4l8 6.500V20H4zM10 20v-5h4v5"/>', down:'<path d="M12 4v11M7 11l5 5 5-5M5 20h14"/>',
    pen:'<path d="m4.500 19.500 1-4L16 5l3 3L8.500 18.500zM14 7l3 3"/>', theme:'<circle cx="12" cy="12" r="8"/><path d="M12 4a8 8 0 0 1 0 16z" fill="currentColor"/>',
    out:'<path d="M14 4.500H5v15h9M10 12h10.500M17 8.500l3.500 3.500-3.500 3.500"/>', share:'<path d="M12 15V3.500M8 7l4-3.500L16 7M6 11H4.500v9.500h15V11H18"/>',
    left:'<path d="m14.500 5-7 7 7 7"/>', right:'<path d="m9.500 5 7 7-7 7"/>', check:'<path d="m5 12.500 4.500 4.500L19 7.500"/>',
    heart:'<path d="M12 20s-7.500-4.700-7.500-10.300A4.200 4.200 0 0 1 12 7.300a4.200 4.200 0 0 1 7.500 2.400C19.500 15.300 12 20 12 20z"/>', plus:'<path d="M12 5v14M5 12h14"/>',
    star:'<path d="m12 3.500 2.600 5.400 5.900.8-4.300 4.100 1 5.900L12 16.900l-5.200 2.800 1-5.900L3.500 9.700l5.900-.8z"/>',
    bolt:'<path d="M13 3 5.500 13.500H11L10 21l8-11h-5.500z"/>', book:'<path d="M12 6.500C10 5 7 4.500 4 5v13.500c3-.500 6 0 8 1.500 2-1.500 5-2 8-1.500V5c-3-.500-6 0-8 1.500zM12 6.500V20"/>',
    chef:'<path d="M7 13.500a4 4 0 1 1 1.500-7.300 4 4 0 0 1 7 0A4 4 0 1 1 17 13.500V20H7zM7 16.500h10"/>', drop:'<path d="M12 3.500s6 6.300 6 10.700a6 6 0 0 1-12 0C6 9.800 12 3.500 12 3.500z"/>',
    broom:'<path d="M14.500 9.500 20 4M9 9l6 6-4.500 5.500L3.500 13.500zM7 14l3 3"/>', sofa:'<path d="M5 11V7.500h14V11M3.500 11h3v4h11v-4h3v7h-17zM6 18v2M18 18v2"/>', paw:'<path d="M12 12c3 0 5 3 5 5s-2 2.500-5 2.500S7 19 7 17s2-5 5-5zM6 9.500v1M10 6v1.500M14 6v1.500M18 9.500v1" stroke-width="2.200"/>'
  };
  const FILLED = new Set(['♥','★','⭐']);
  const GLYPH = {'📍':'pin','🔍':'search','💬':'chat','🔔':'bell','🔕':'belloff','📅':'cal','⛔':'block','🧰':'tools','🔧':'wrench','📷':'camera','✕':'x','⚑':'flag','⋯':'dots','🧾':'receipt','🤝':'hands','🙂':'face','🗑':'trash','🗂':'folder','🔗':'link','🔖':'save','👋':'wave','🏘':'house','⬇':'down','✎':'pen','◐':'theme','↪':'out','↗':'share','‹':'left','›':'right','✓':'check','♡':'heart','♥':'heart','★':'star','⭐':'star'};
  const ico = (n, f) => `<svg class="i${f ? ' f' : ''}" viewBox="0 0 24 24" aria-hidden="true">${ICON[n] || ICON.tools}</svg>`;
  const GRE = new RegExp('(' + Object.keys(GLYPH).join('|') + ')\\uFE0F?', 'gu');
  const CAT = {Electrician:'bolt', 'Home tutor':'book', 'Home chef':'chef', Plumber:'drop', Cleaning:'broom', 'Tools & DIY':'wrench', 'Moving help':'sofa', 'Plants & pets':'paw'};

  /* Drawn scenes. Colours come from CSS variables, so each style recolours the same drawing. */
  let sid = 0;
  const tree = (x, y, s, c) => `<g transform="translate(${x} ${y}) scale(${s})"><path d="M-1.500 0h3v-22h-3z" fill="var(--near)"/><path d="M0-58c14 4 18 17 13 27-4 9-22 9-26 0-5-10-1-23 13-27z" fill="var(--${c})"/></g>`;
  const homeRow = `<g fill="var(--mid)"><path d="M0 240v-78h54v-20h62v98zM150 240V120h70v120zM262 240v-96h58v-18h70v114z"/><path d="M128 240V84l7-16 7 16v156zM123 112h24v5h-24z"/><path d="M172 120v-12h20v12zM340 126v-11h18v11z"/></g>
    <g fill="var(--near)"><path d="M0 240v-34h390v34z"/><path d="M36 240v-62h70v62zM216 240v-80h64v80zM330 240v-54h60v54z"/></g>
    <g fill="var(--lit)"><path d="M48 190h12v14H48zM76 190h12v14H76zM230 174h11v14h-11zM254 174h11v14h-11zM230 200h11v14h-11zM166 138h9v12h-9zM190 138h9v12h-9zM190 164h9v12h-9zM346 200h12v13h-12zM70 160h9v10h-9zM284 162h9v11h-9z"/></g>`;
  const SCENES = {
    river: `<circle cx="286" cy="76" r="30" fill="var(--sun)"/><path d="M0 130c60-36 110-30 160-8s120 26 230-22v140H0z" fill="var(--far)"/><path d="M0 160c80-26 150-6 210 4s120 0 180-22v98H0z" fill="var(--mid)"/><path d="M210 158c-50 14-10 24-60 36s-60 24-70 46h170c0-22 6-34 0-48s-40-16-14-34z" fill="var(--water)"/><path d="M0 240v-34c40-6 70 6 76 34zM264 240c0-32 50-44 126-42v42z" fill="var(--near)"/>${tree(40,214,1.1,'mid')}${tree(330,206,1.3,'mid')}${tree(364,214,.9,'far')}${tree(82,176,.6,'near')}`,
    dinner: `<g transform="translate(0 -12)" opacity=".7">${homeRow}</g><path d="M-6 34C60 84 130 84 196 40c66 44 136 44 200-8" fill="none" stroke="var(--near)" stroke-width="2"/><g fill="var(--lit)">${[[30,58],[64,70],[100,74],[136,68],[168,54],[226,56],[260,69],[296,73],[332,65],[362,49]].map(p => `<circle cx="${p[0]}" cy="${p[1] + 5}" r="5"/>`).join('')}</g><path d="M30 192h330l24 48H6z" fill="var(--sc2)"/><path d="M30 192h330l3 7H27z" fill="var(--sun)" opacity=".5"/><g fill="var(--near)" opacity=".85">${[70,140,210,280,336].map(x => `<ellipse cx="${x}" cy="212" rx="19" ry="6"/>`).join('')}</g><g fill="var(--lit)">${[105,175,246,310].map(x => `<path d="M${x - 3} 204h6v-14h-6z"/>`).join('')}</g>`,
    homes: `<circle cx="92" cy="66" r="24" fill="var(--sun)"/><path d="M0 170c90-44 150-20 220-26s110-32 170-24v120H0z" fill="var(--far)"/>${homeRow}${tree(196,232,1.1,'far')}${tree(308,236,.9,'far')}`,
    rings: `<path d="M0 0h390v240H0z" fill="var(--far)" opacity=".35"/><g stroke="var(--sc2)" stroke-width="9" fill="none" opacity=".75"><path d="M-10 70 400 130M90-10l40 260M280-10 230 250M-10 190l410-30M170-10l200 260"/></g><path d="M-10 214c90-20 130 10 200 0s120-40 210-24v60H-10z" fill="var(--water)"/><g fill="var(--near)"><circle cx="195" cy="120" r="96" opacity=".14"/><circle cx="195" cy="120" r="62" opacity=".18"/><circle cx="195" cy="120" r="30" opacity=".25"/></g><circle cx="195" cy="120" r="10" fill="var(--sun)" stroke="#fff" stroke-width="4"/>`,
    people: `<path d="M0 180c100-30 260-30 390 0v60H0z" fill="var(--far)"/>${[[110,'mid',.9],[280,'mid',.9],[195,'near',1.15]].map(([x, c, s]) => `<g transform="translate(${x} 240) scale(${s})"><path d="M-52 0c0-46 20-62 52-62s52 16 52 62z" fill="var(--${c})"/><circle cy="-92" r="27" fill="var(--${c === 'near' ? 'sun' : 'sc2'})"/></g>`).join('')}`
  };
  const scene = k => { const g = 'sg' + (++sid); return `<svg class="scene" viewBox="0 0 390 240" preserveAspectRatio="xMidYMax slice" aria-hidden="true"><defs><linearGradient id="${g}" x2="0" y2="1"><stop stop-color="var(--sc1)"/><stop offset="1" stop-color="var(--sc2)"/></linearGradient></defs><path d="M0-200h390v440H0z" fill="url(#${g})"/>${SCENES[k]}</svg>`; };
  const evScene = i => /dinner|potluck|food|bbq/i.test(EVENTS[i].title) ? 'dinner' : 'river';

  function polish(root){
    if (root.nodeType === 3) root = root.parentNode;
    if (!root || root.nodeType !== 1 || root.closest('svg,textarea,script')) return;
    const w = document.createTreeWalker(root, NodeFilter.SHOW_TEXT), hits = [];
    while (w.nextNode()) { GRE.lastIndex = 0; if (GRE.test(w.currentNode.data)) hits.push(w.currentNode); }
    hits.forEach(t => {
      const box = document.createElement('template');
      box.innerHTML = esc(t.data).replace(GRE, (m, g) => ico(GLYPH[g], FILLED.has(g)));
      t.replaceWith(box.content);
    });
    const each = (sel, fn) => { if (root.matches(sel)) fn(root); root.querySelectorAll(sel).forEach(fn); };
    const fill = (el, k) => { if (!el.querySelector('.scene')) el.insertAdjacentHTML('afterbegin', scene(k)); };
    each('.media', el => fill(el, 'river'));
    each('.event-cover', el => fill(el, evScene(curEvent)));
    each('.onb .hero', el => { el.innerHTML = ''; fill(el, ['homes', 'people', 'rings', 'dinner'][onbI]); });
  }
  new MutationObserver(ms => ms.forEach(m => m.addedNodes.forEach(n => { if (n.isConnected && !(n.nodeType === 1 && n.closest('svg'))) polish(n); }))).observe(device, {childList: true, subtree: true});

  device.insertAdjacentHTML('beforeend', `<div class="status" aria-hidden="true"><span>${new Date().toLocaleTimeString('en-GB', {hour: 'numeric', minute: '2-digit'})}</span><svg viewBox="0 0 62 12"><path d="M0 8h3v4H0zM5 5.500h3V12H5zM10 3h3v9h-3zM15 0h3v12h-3z"/><path d="M24 4.500a10 10 0 0 1 13 0l-1.500 1.700a7.700 7.700 0 0 0-10 0zM27 8a5.500 5.500 0 0 1 7 0l-3.500 4z"/><path fill-rule="evenodd" d="M45 0h12a2.500 2.500 0 0 1 2.500 2.500v7A2.500 2.500 0 0 1 57 12H45a2.500 2.500 0 0 1-2.500-2.500v-7A2.500 2.500 0 0 1 45 0zm0 1.200a1.300 1.300 0 0 0-1.300 1.300v7a1.300 1.300 0 0 0 1.300 1.300h12a1.300 1.300 0 0 0 1.300-1.300v-7A1.300 1.300 0 0 0 57 1.200zM45 2.500h9v7h-9z"/></svg></div>`);

  /* Everything near the user as one list, nearest first */
  let homeF = 'all';
  const near = () => [
    ...POSTS.filter(p => !isBlocked(p.who)).map(p => ({t:'post', id:p.id, km:p.km, title:p.text, by:p.who, init:p.initials, when:p.when + ' ago', p, ic: p.kind === 'help' ? 'hands' : p.kind === 'event' ? 'cal' : 'chat'})),
    ...HELPS.filter(h => !isBlocked(h.who)).map(h => ({t:'help', id:h.id, km:h.km, title:h.title, by:h.who, init:h.init, when:h.when, h, ic: CAT[h.cat] || 'hands'})),
    ...EVENTS.map((e, i) => ({t:'event', id:i, km:e.km, title:e.title, by:e.host, init:e.host.split(' ').map(w => w[0]).join(''), when:e.when, e, ic:'cal'}))
  ].sort((a, b) => a.km - b.km);
  const inR = () => near().filter(x => x.km <= radiusKm);
  const shown = () => inR().filter(x => homeF === 'all' || x.t === homeF);
  const plural = (n, w) => `${n} ${w}${n === 1 ? '' : 's'}`;
  const openCount = h => h.status === 'open' ? plural(h.resp.length, 'offer') : 'Resolved';
  const noneNear = () => `<div class="empty"><p>Nothing within ${radiusKm} km yet.</p><button class="btn auto" data-radius-open>Widen your radius</button></div>`;
  const LIKED = new Set();
  const acts = p => { const on = LIKED.has(p.id); return `<div class="actions">
      <button class="action ${on ? 'liked' : ''}" data-like="${p.id}" aria-pressed="${on}" aria-label="Like"><span class="heart">${on ? '♥' : '♡'}</span><span data-count>${p.likes}</span></button>
      <button class="action" data-comment="${p.id}" aria-label="${p.comments} comments">💬 ${p.comments}</button>
      <button class="action" data-share="${p.id}" aria-label="Share">↗</button>
      <button class="action" data-more="${p.id}" aria-label="More options for ${p.who}'s post" style="margin-left:auto">⋯</button></div>`; };
  $('#feed').addEventListener('click', e => { const l = e.target.closest('[data-like]'); if (l) LIKED[l.getAttribute('aria-pressed') === 'true' ? 'add' : 'delete'](+l.dataset.like); });

  function openItem(key, el){
    const [t, id] = key.split(':');
    if (t === 'event') openEvent(+id, el); else openGen(t === 'help' ? 'help' : 'post', id, el);
  }
  document.addEventListener('click', e => {
    const f = e.target.closest('[data-hf]'); if (f) { homeF = f.dataset.hf; renderFeed(); return; }
    const j = e.target.closest('[data-jump]'); if (j) { go('explore'); $(`[data-screen="explore"] [data-seg="${j.dataset.jump}"]`).click(); return; }
    if (e.target.closest('button:not([data-item]),a,input')) return;
    const it = e.target.closest('[data-item]'); if (it) openItem(it.dataset.item, it);
  });
  document.addEventListener('keydown', e => {
    if ((e.key === 'Enter' || e.key === ' ') && e.target.matches('[role="button"]:not(button)')) { e.preventDefault(); e.target.click(); }
  });

  /* Explore cards get a leading tile: service icon, event date or person */
  let afterExplore = null; // styles may set this
  const baseExplore = renderExplore;
  renderExplore = function(){
    baseExplore();
    $$('#exploreList article').forEach(a => {
      let inner = '';
      if (a.dataset.help) { const h = HELPS.find(x => x.id == a.dataset.help); inner = ico(CAT[h.cat] || 'hands'); }
      else if (seg === 'services') inner = ico(CAT[SEG.services[a.dataset.idx].cat]);
      else if (seg === 'events') { const m = EVENTS[a.dataset.idx].when.split(' '); inner = `<span>${m[0]}<b>${m[1]}</b></span>`; }
      else inner = SEG.people[a.dataset.idx].t.split(' ').map(w => w[0]).join('');
      a.dataset.kind = a.dataset.help ? 'help' : seg;
      a.insertAdjacentHTML('afterbegin', `<span class="tile" aria-hidden="true">${inner}</span>`);
      if (!a.hasAttribute('role') && seg !== 'people') { a.tabIndex = 0; a.setAttribute('role', 'button'); a.setAttribute('aria-label', a.querySelector('.name').textContent); }
    });
    if (afterExplore) afterExplore();
  };
  const baseSync = syncEvents;
  syncEvents = function(){ baseSync(); renderFeed(); };

  /* Navigation + scroll state exposed to CSS */
  const baseGo = go;
  go = function(n){ baseGo(n); device.dataset.at = n; onScroll(); };
  let lastY = 0;
  function onScroll(){
    const y = main().scrollTop;
    device.style.setProperty('--sy', Math.min(1, y / 64).toFixed(3));
    device.style.setProperty('--y', Math.min(400, y));
    if (Math.abs(y - lastY) > 6) { device.classList.toggle('nav-hide', y > lastY && y > 90); lastY = y; }
  }
  main().addEventListener('scroll', onScroll, {passive: true});
  device.dataset.at = 'home';

  $('#pBio').insertAdjacentHTML('afterend', `<div class="pstats"><button data-open="orders"><b>2</b><span>Active orders</span></button><button data-open="provider"><b>2</b><span>Listings</span></button><button data-radius-open><b data-radius-label>${radiusKm} km</b><span>Radius</span></button></div>`);

  const baseSub = openSub;
  openSub = function(v, o){ baseSub(v, o); $$('.seg', v).forEach(syncInd); };

  /* Helpers for the style variants */
  const itemKey = x => x.t + ':' + x.id;
  const KIND = {help: 'Help', event: 'Event', post: 'Post'};
  const itemMeta = x => x.t === 'help' ? `${x.h.mine ? 'Your request' : esc(x.by)} · ${openCount(x.h)}` : x.t === 'event' ? `${x.when} · ${x.e.going} going` : `${esc(x.by)} · ${x.when}`;
  const postCard = x => `<article class="card" data-item="post:${x.id}"><div class="row"><div class="avatar">${x.init}</div><div><div class="name">${esc(x.by)}</div><div class="meta">${x.when} · ${x.km} km away</div></div></div>
    <p class="body">${esc(x.title)}</p>${x.p.media ? '<div class="media" role="img" aria-label="Photo of the riverside path"></div>' : ''}${acts(x.p)}</article>`;
  const setRadius = v => { radiusKm = Math.max(1, Math.min(20, v)); updateRadiusUI(); renderFeed(); renderExplore(); };
  const RSTEPS = [1, 2, 3, 5, 8, 10, 15, 20];
  const stepRadius = d => setRadius(d > 0 ? RSTEPS.find(s => s > radiusKm) || 20 : [...RSTEPS].reverse().find(s => s < radiusKm) || 1);
  /* Same bearing for an item at every radius; distance eased so close neighbours don't pile up */
  const spot = (x, i, min, max) => { const r = min + Math.pow(Math.min(x.km / radiusKm, 1.4), .62) * (max - min), a = (i * 137.5 - 60) * Math.PI / 180; return [Math.cos(a) * r, Math.sin(a) * r]; };
  const dock = () => $('nav.tabs');
