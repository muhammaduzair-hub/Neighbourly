  /* Preview links: ?s=explore:events&theme=dark opens a screen directly, without signing in */
  polish(device);
  if (self !== top) { // inside the gallery: hold still
    document.head.insertAdjacentHTML('beforeend', '<style>*,*::before,*::after{animation-duration:1ms!important;animation-delay:0s!important;transition:none!important}</style>');
  }
  const q = new URLSearchParams(location.search);
  if (q.get('theme')) { device.dataset.theme = q.get('theme'); $$('[data-theme-set]').forEach(b => b.setAttribute('aria-checked', String(b.dataset.themeSet === q.get('theme')))); }
  if (q.get('r')) { radiusKm = +q.get('r'); updateRadiusUI(); renderFeed(); renderExplore(); }
  if (q.get('s')) {
    const [s, a] = q.get('s').split(':');
    if (s === 'auth') showAuth(a || 'welcome');
    else {
      $('#auth').classList.add('gone');
      if (TITLES[s] && s !== 'create') { go(s); if (a) $(`[data-screen="${s}"] [data-seg="${a}"]`).click(); }
      else if (s === 'event') openEvent(+a);
      else if (s === 'order') openOrder();
      else if (s === 'provider') $('.opt[data-open="provider"]').click();
      else if (s === 'chat') openChat(a);
      else if (s === 'compose') openComposer(a);
      else if (s === 'radius') openRadius();
      else if (s === 'create') openCreate();
      else if (s === 'onb') { openOnb(); onbI = +a || 0; renderOnb(); }
      else openGen(s, a);
    }
  }
