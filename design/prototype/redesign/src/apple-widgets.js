  /* ---- Widgets: a grid the person arranges; each widget has a small and a wide layout ---- */
  const LAY = [['reach', 1], ['event', 1], ['help', 2], ['msg', 1], ['order', 1], ['post', 1], ['people', 1]];
  let edit = false;
  const frac = t => { const a = near().filter(x => x.t === t); return [a.filter(x => x.km <= radiusKm).length, a.length]; };
  const RING = [['event', '#E0263F', 46], ['help', '#F07A1C', 32.500], ['post', '#1E9E5A', 19]];
  const NAMES = {reach: 'Radius', event: 'Next event', help: 'Help nearby', msg: 'Messages', order: 'Order', post: 'Note', people: 'People'};
  const WID = {
    reach(w){ return `<button data-radius-open aria-label="Radius ${radiusKm} km. Change"><span class="rings"><svg viewBox="0 0 104 104" aria-hidden="true">${RING.map(([t, c, r]) => { const [a, b] = frac(t), L = 2 * Math.PI * r; return `<circle cx="52" cy="52" r="${r}" stroke="${c}" opacity=".2"/><circle cx="52" cy="52" r="${r}" stroke="${c}" stroke-dasharray="${L}" stroke-dashoffset="${L * (1 - (b ? a / b : 0))}"/>`; }).join('')}</svg>
      ${w ? `<dl>${RING.map(([t, c]) => `<div><dt style="color:${c}">${{event: 'Events', help: 'Help', post: 'Posts'}[t]}</dt><dd>${frac(t)[0]} <i>of ${frac(t)[1]}</i></dd></div>`).join('')}</dl>` : ''}</span><span class="foot" style="text-align:center;font-weight:600">Within ${radiusKm} km</span></button>`; },
    event(w){ const x = inR().find(i => i.t === 'event'); if (!x) return `<button data-radius-open><span class="cap">Next event</span><span class="b2" style="margin-top:8px">No events within ${radiusKm} km</span><span class="meta foot">Widen radius</span></button>`;
      const [d, h, ap] = x.when.split(' ');
      return w ? `<button class="wev" data-item="${itemKey(x)}"><span class="art">${scene(evScene(x.id))}</span><span class="tx"><span class="cap">${x.when}</span><span class="b2" style="font-size:20px;margin-top:4px">${esc(x.title)}</span><span class="meta foot">${x.e.where}<br>${x.e.going} going · ${x.km} km</span></span></button>`
        : `<button data-item="${itemKey(x)}"><span class="cap">${d}</span><span class="big">${h}<span style="font-size:18px"> ${ap}</span></span><span class="b2 foot">${esc(x.title)}</span><span class="meta">${x.km} km · ${x.e.going} going</span></button>`; },
    help(w){ const a = inR().filter(x => x.t === 'help');
      return w && a.length ? `<div style="cursor:default"><span class="cap">Neighbours need help</span>${a.slice(0, 3).map(x => `<button class="wrow" data-item="${itemKey(x)}"><span class="tile" data-c="${x.ic}">${ico(x.ic)}</span><span>${esc(x.title)}</span><span class="meta">${x.km} km</span></button>`).join('')}</div>`
        : `<button data-jump="help"><span class="cap">Help</span><span class="big">${a.length}</span><span class="b2 foot">${a[0] ? esc(a[0].title) : 'Nothing right now'}</span></button>`; },
    msg(w){ const n = CHATS.reduce((s, c) => s + c.unread, 0), ini = c => c.n.split(' ').map(x => x[0]).join('').slice(0, 2);
      return w ? `<div style="cursor:default"><span class="cap">Messages</span>${CHATS.slice(0, 3).map(c => `<button class="wrow" data-wchat="${c.k}"><span class="avatar">${ini(c)}</span><span>${esc(c.last)}</span><span class="meta">${c.time}</span></button>`).join('')}</div>`
        : `<button data-wgo="messages"><span class="cap">Messages</span><span class="faces">${CHATS.map(c => `<span class="avatar">${ini(c)}</span>`).join('')}</span><span class="b2">${n ? n + ' unread' : 'All caught up'}</span><span class="meta">${CHATS[0].n}</span></button>`; },
    order(w){ const o = ORDERS.fuse, i = o.flow.indexOf(o.status); return `<button data-worder><span class="cap">Order</span><span class="b2" style="margin-top:6px">${o.title}</span><span class="meta">${o.who.split(' · ')[0]}</span><span class="foot"><span class="b2">${STATUS_TEXT[o.status]}</span><span class="meta">Rs ${o.amount.toLocaleString('en-US')}</span><span class="steps">${o.flow.map((_, k) => `<i class="${k <= i ? 'on' : ''}"></i>`).join('')}</span></span></button>`; },
    post(w){ const x = inR().find(i => i.t === 'post'); return x ? `<button class="wpost" data-item="${itemKey(x)}"><span class="cap">${esc(x.by)}</span><span class="b2" style="margin-top:6px;-webkit-line-clamp:${w ? 3 : 4}">${esc(x.title)}</span><span class="meta foot">${x.when} · ${x.km} km</span></button>` : `<button class="wpost" data-radius-open><span class="b2">No notes nearby</span></button>`; },
    people(w){ const p = SEG.people.filter(s => s.km <= radiusKm); return `<button data-jump="people"><span class="cap">People</span><span class="big">${p.length}</span><span class="b2 foot">${p.length ? p.map(s => esc(s.t.split(' ')[0])).join(', ') : 'No one yet'}</span><span class="meta">Within ${radiusKm} km</span></button>`; }
  };
  const hr = new Date().getHours(), hi = hr < 5 || hr >= 17 ? 'Good evening' : hr < 12 ? 'Good morning' : 'Good afternoon';
  renderFeed = function(){
    const rest = inR().filter(x => x.t === 'post').slice(1);
    $('#feed').innerHTML = `<p class="hello">${hi}, Amina</p><div class="wg ${edit ? 'jig' : ''}">${LAY.map(([k, s], i) => `<div class="w ${s === 2 ? 'w2' : ''}">${WID[k](s === 2)}${edit ? `<span class="we"><button data-wmove="${i}" aria-label="Move ${NAMES[k]} earlier" ${i ? '' : 'disabled'}><span>${ico('left')}</span></button><button data-wsize="${i}" aria-label="Make ${NAMES[k]} ${s === 2 ? 'smaller' : 'wider'}"><span><svg class="i" viewBox="0 0 24 24" aria-hidden="true"><path d="${s === 2 ? 'M20 4l-6 6m0-5v5h5M4 20l6-6m0 5v-5H5' : 'M14 10l6-6m-5 0h5v5M10 14l-6 6m5 0H4v-5'}"/></svg></span></button></span>` : ''}</div>`).join('')}</div>
      <button class="editw" data-wedit>${edit ? 'Done' : 'Edit widgets'}</button>${rest.length ? `<div class="wposts"><div class="sech"><h2>From neighbours</h2></div>${rest.map(postCard).join('')}</div>` : ''}`;
  };
  $('#feed').addEventListener('click', e => {
    const q = s => e.target.closest(s); let b;
    if (q('[data-wedit]')) { edit = !edit; renderFeed(); $('[data-wedit]').focus(); }
    if (b = q('[data-wsize]')) { const i = +b.dataset.wsize; LAY[i][1] = 3 - LAY[i][1]; renderFeed(); $(`[data-wsize="${i}"]`).focus(); }
    if (b = q('[data-wmove]')) { const i = +b.dataset.wmove; LAY.splice(i - 1, 0, LAY.splice(i, 1)[0]); renderFeed(); $(`[data-wmove="${i - 1}"]`).focus(); }
    if (b = q('[data-wchat]')) openChat(b.dataset.wchat, b);
    if (b = q('[data-wgo]')) go(b.dataset.wgo);
    if (b = q('[data-worder]')) openOrder(b);
  });
