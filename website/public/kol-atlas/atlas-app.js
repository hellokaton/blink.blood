/* blink.blood — 60-KOL Bilingual Content Atlas (Unified 3-View Motion Engine & Share Studio) */
(function () {
  const DATA = window.ATLAS_DUAL_DATA;
  if (!DATA || !DATA.editions) return;

  const AUTHOR_HANDLE = 'hellokaton';
  const AUTHOR_URL = 'https://x.com/hellokaton';
  const SITE_SHORT = 'blink.hellokaton.me/kol-atlas';
  const REDUCED = window.matchMedia && window.matchMedia('(prefers-reduced-motion: reduce)').matches;

  const ICONS = {
    x: '<svg class="ico" viewBox="0 0 24 24" fill="currentColor" aria-hidden="true"><path d="M18.244 2.25h3.308l-7.227 8.26 8.502 11.24H16.17l-5.214-6.817L4.99 21.75H1.68l7.73-8.835L1.254 2.25H8.08l4.713 6.231zm-1.161 17.52h1.833L7.084 4.126H5.117z"/></svg>',
    external: '<svg class="ico ico-xs" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M7 17 17 7"/><path d="M7 7h10v10"/></svg>',
    share: '<svg class="ico ico-sm" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M4 12v8a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2v-8"/><polyline points="16 6 12 2 8 6"/><line x1="12" y1="2" x2="12" y2="15"/></svg>',
    download: '<svg class="ico ico-sm" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M21 15v4a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2v-4"/><polyline points="7 10 12 15 17 10"/><line x1="12" y1="15" x2="12" y2="3"/></svg>',
    copy: '<svg class="ico ico-sm" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><rect width="14" height="14" x="8" y="8" rx="2"/><path d="M4 16c-1.1 0-2-.9-2-2V4c0-1.1.9-2 2-2h10c1.1 0 2 .9 2 2"/></svg>',
    link: '<svg class="ico ico-sm" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M10 13a5 5 0 0 0 7.54.54l3-3a5 5 0 0 0-7.07-7.07l-1.72 1.71"/><path d="M14 11a5 5 0 0 0-7.54-.54l-3 3a5 5 0 0 0 7.07 7.07l1.71-1.71"/></svg>',
    sun: '<svg class="ico ico-sm" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><circle cx="12" cy="12" r="4"/><path d="M12 2v2"/><path d="M12 20v2"/><path d="m4.93 4.93 1.41 1.41"/><path d="m17.66 17.66 1.41 1.41"/><path d="M2 12h2"/><path d="M20 12h2"/><path d="m6.34 17.66-1.41 1.41"/><path d="m19.07 4.93-1.41 1.41"/></svg>',
    moon: '<svg class="ico ico-sm" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M12 3a6 6 0 0 0 9 9 9 9 0 1 1-9-9Z"/></svg>',
    layers: '<svg class="ico ico-sm" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><polygon points="12 2 2 7 12 12 22 7 12 2"/><polyline points="2 17 12 22 22 17"/><polyline points="2 12 12 17 22 12"/></svg>',
    compass: '<svg class="ico ico-sm" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><circle cx="12" cy="12" r="10"/><polygon points="16.24 7.76 14.12 14.12 7.76 16.24 9.88 9.88 16.24 7.76"/></svg>',
    swords: '<svg class="ico ico-sm" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><polyline points="14.5 17.5 3 6 3 3 6 3 17.5 14.5"/><line x1="13" y1="19" x2="19" y2="13"/><line x1="16" y1="16" x2="20" y2="20"/><line x1="19" y1="21" x2="21" y2="19"/><polyline points="14.5 6.5 18 3 21 3 21 6 17.5 9.5"/><line x1="5" y1="14" x2="9" y2="18"/><line x1="7" y1="17" x2="4" y2="20"/><line x1="3" y1="19" x2="5" y2="21"/></svg>',
    user: '<svg class="ico ico-sm" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M19 21v-2a4 4 0 0 0-4-4H9a4 4 0 0 0-4 4v2"/><circle cx="12" cy="7" r="4"/></svg>',
    code: '<svg class="ico ico-sm" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><polyline points="16 18 22 12 16 6"/><polyline points="8 6 2 12 8 18"/></svg>',
    box: '<svg class="ico ico-sm" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M21 8a2 2 0 0 0-1-1.73l-7-4a2 2 0 0 0-2 0l-7 4A2 2 0 0 0 3 8v8a2 2 0 0 0 1 1.73l7 4a2 2 0 0 0 2 0l7-4A2 2 0 0 0 21 16Z"/><path d="m3.3 7 8.7 5 8.7-5"/><path d="M12 22V12"/></svg>',
    radar: '<svg class="ico ico-sm" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M19.07 4.93A10 10 0 0 0 6.99 3.34"/><path d="M4 6h.01"/><path d="M2.29 9.62A10 10 0 1 0 21.31 8.35"/><path d="M16.24 7.76A6 6 0 1 0 8.23 16.67"/><circle cx="12" cy="12" r="2"/><path d="m13.41 10.59 5.66-5.66"/></svg>',
    book: '<svg class="ico ico-sm" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M2 3h6a4 4 0 0 1 4 4v14a3 3 0 0 0-3-3H2z"/><path d="M22 3h-6a4 4 0 0 0-4 4v14a3 3 0 0 1 3-3h7z"/></svg>',
    vectors: '<svg class="ico ico-sm" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><circle cx="5" cy="19" r="2.5"/><circle cx="19" cy="5" r="2.5"/><path d="M7 17 17 7"/><path d="M13 5h6v6"/></svg>',
    search: '<svg class="ico ico-sm" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><circle cx="11" cy="11" r="8"/><path d="m21 21-4.3-4.3"/></svg>',
    check: '<svg class="ico ico-sm" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><polyline points="20 6 9 17 4 12"/></svg>',
    close: '<svg class="ico ico-sm" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M18 6 6 18"/><path d="m6 6 12 12"/></svg>',
    heart: '<svg class="ico ico-xs" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M19 14c1.49-1.46 3-3.21 3-5.5A5.5 5.5 0 0 0 16.5 3c-1.76 0-3 .5-4.5 2-1.5-1.5-2.74-2-4.5-2A5.5 5.5 0 0 0 2 8.5c0 2.3 1.5 4.05 3 5.5l7 7Z"/></svg>',
    flame: '<svg class="ico ico-sm" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M8.5 14.5A2.5 2.5 0 0 0 11 12c0-1.38-.5-2-1-3-1.072-2.143-.224-4.054 2-6 .5 2.5 2 4.9 4 6.5 2 1.6 3 3.5 3 5.5a7 7 0 1 1-14 0c0-1.153.433-2.294 1-3a2.5 2.5 0 0 0 2.5 2.5z"/></svg>'
  };

  const DIMS = [
    { key: 'engineering', zh: '硬核工程', en: 'Engineering', shortZh: '工程', shortEn: 'ENG' },
    { key: 'product', zh: '产品商业', en: 'Product & Biz', shortZh: '产品', shortEn: 'PRD' },
    { key: 'frontier', zh: '前沿解读', en: 'Frontier Radar', shortZh: '前沿', shortEn: 'FRT' },
    { key: 'visual', zh: '视觉生成', en: 'Visual & Media', shortZh: '视觉', shortEn: 'VIS' },
    { key: 'actionable', zh: '可复用干货', en: 'Playbooks', shortZh: '干货', shortEn: 'ACT' }
  ];

  const ARCHETYPES = [
    { id: 'eng', zh: '硬核工程派', en: 'Systems & Code', descZh: '重代码、架构、模型底层与开源实战', descEn: 'Deep code, architectures & systems shipping', color: '#E11D38', icon: 'code' },
    { id: 'prod', zh: '产品造物派', en: 'Builders & Product', descZh: '独立开发、AI 产品发布、增长与商业化', descEn: 'AI products, launches, growth & indie craft', color: '#D8A44A', icon: 'box' },
    { id: 'front', zh: '前沿与视觉派', en: 'Frontier & Visual', descZh: '新模型一手雷达、多模态视觉与创意工作流', descEn: 'Model drops, multimodal demos & visual workflows', color: '#3B82F6', icon: 'radar' },
    { id: 'play', zh: '干货与洞察派', en: 'Playbooks & Insight', descZh: '可复现教程、提示词与深度行业思考', descEn: 'Reusable tutorials, prompts & sharp takes', color: '#5BB98C', icon: 'book' }
  ];

  const PK_PRESETS = {
    zh: [['dotey', 'op7418'], ['waylybaye', 'HiTw93'], ['yuxiyou', 'ruanyf']],
    en: [['karpathy', 'simonw'], ['levelsio', 'rauchg'], ['poteto', 'theo']]
  };

  const ico = n => ICONS[n] || '';
  const esc = s => String(s == null ? '' : s).replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;').replace(/"/g, '&quot;');
  const pct = v => Math.round((Number(v) || 0) * 100) + '%';
  const pct1 = v => ((Number(v) || 0) * 100).toFixed(1) + '%';
  const xUrl = h => 'https://x.com/' + encodeURIComponent(h);
  const tweetUrl = (h, id) => 'https://x.com/' + encodeURIComponent(h) + '/status/' + encodeURIComponent(id);
  const getSig = (k, d, e) => (k.signals && k.signals[d] && k.signals[d][e]) || 0;

  function fmtFollowers(n, lang) {
    if (!n) return '';
    if (lang === 'zh') return n >= 10000 ? (n / 10000).toFixed(1) + ' 万粉' : n.toLocaleString('en-US') + ' 粉';
    if (n >= 1e6) return (n / 1e6).toFixed(1) + 'M';
    if (n >= 1e3) return (n / 1e3).toFixed(n >= 1e5 ? 0 : 1) + 'K';
    return String(n);
  }

  /* Parse initial URL state */
  const qs = new URLSearchParams(window.location.search);
  const state = {
    theme: document.documentElement.getAttribute('data-theme') === 'light' ? 'light' : 'dark',
    lang: document.documentElement.getAttribute('data-lang') === 'en' ? 'en' : 'zh',
    ed: qs.get('ed') === 'en' ? 'en' : (qs.get('ed') === 'zh' ? 'zh' : (document.documentElement.getAttribute('data-lang') === 'en' ? 'en' : 'zh')),
    view: ['tiers', 'map', 'studio'].includes(qs.get('view')) ? qs.get('view') : 'tiers',
    eng: ['b', 'g', 'j'].includes(qs.get('eng')) ? qs.get('eng') : 'b',
    drift: false,
    studioMode: qs.get('mode') === 'pk' || qs.get('vs') ? 'pk' : 'solo',
    selA: qs.get('kol') || null,
    selB: qs.get('vs') || null,
    nextSlot: 'B',
    dimFilter: 'all',
    query: '',
    hoveredMap: null,
    shareOpen: false,
    shareKind: 'tiers',
    shareTheme: document.documentElement.getAttribute('data-theme') === 'light' ? 'light' : 'dark'
  };

  function curEd() { return DATA.editions[state.ed]; }

  function ensureSelections() {
    const ed = curEd();
    const def = PK_PRESETS[state.ed][0];
    if (!state.selA || !ed.kols.some(k => k.handle === state.selA)) state.selA = def[0];
    if (!state.selB || !ed.kols.some(k => k.handle === state.selB) || state.selB === state.selA) {
      state.selB = def[1] === state.selA ? ed.kols[1].handle : def[1];
    }
  }

  function syncUrl() {
    try {
      const p = new URLSearchParams();
      p.set('ed', state.ed);
      p.set('lang', state.lang);
      if (state.view !== 'tiers') p.set('view', state.view);
      if (state.eng !== 'b') p.set('eng', state.eng);
      if (state.selA) p.set('kol', state.selA);
      if (state.view === 'studio' && state.studioMode === 'pk' && state.selB) {
        p.set('mode', 'pk');
        p.set('vs', state.selB);
      }
      window.history.replaceState(null, '', '?' + p.toString());
    } catch (_) {}
  }

  /* Normalized archetype solver */
  function assignArchetypes(kols, eng) {
    const dims = ['engineering', 'product', 'frontier', 'visual', 'actionable'];
    const stats = {};
    dims.forEach(d => {
      const vals = kols.map(k => getSig(k, d, eng));
      const mean = vals.reduce((a, b) => a + b, 0) / Math.max(1, vals.length);
      const sd = Math.sqrt(vals.reduce((a, v) => a + (v - mean) ** 2, 0) / Math.max(1, vals.length)) || 0.05;
      stats[d] = { mean, sd };
    });
    const out = new Map();
    kols.forEach(k => {
      const z = {};
      dims.forEach(d => { z[d] = (getSig(k, d, eng) - stats[d].mean) / stats[d].sd; });
      const scores = {
        eng: z.engineering * 1.15 + (k.primary_genre === 'hands_on' ? 0.25 : 0),
        prod: z.product * 1.15 + (k.primary_genre === 'shipping' ? 0.45 : 0),
        front: Math.max(z.visual * 0.92, z.frontier * 0.92) + (k.primary_genre === 'radar' ? 0.35 : 0) - 0.12 * z.product,
        play: z.actionable * 1.05 + (k.primary_genre === 'insight' ? 0.45 : 0) + (k.primary_genre === 'hands_on' ? 0.35 : 0)
      };
      let best = 'eng', bestVal = -1e9;
      Object.keys(scores).forEach(id => { if (scores[id] > bestVal) { bestVal = scores[id]; best = id; } });
      out.set(k.handle, {
        archetype: ARCHETYPES.find(a => a.id === best) || ARCHETYPES[0],
        scores,
        topDim: DIMS.slice().sort((a, b) => getSig(k, b.key, eng) - getSig(k, a.key, eng))[0]
      });
    });
    return out;
  }

  /* Quantile-blended anti-collision 2D layout */
  function computeMapLayout(kols, eng, width, height, padX, padY) {
    const raw = kols.map(k => {
      const e = getSig(k, 'engineering', eng);
      const a = getSig(k, 'actionable', eng);
      const f = getSig(k, 'frontier', eng);
      const p = getSig(k, 'product', eng);
      const v = getSig(k, 'visual', eng);
      return { k, rx: (e * 1.15 + a * 0.55) - (f * 0.95 + v * 0.25), ry: (p * 1.05 + v * 0.95) - (a * 0.2 + f * 0.35) };
    });
    const rankPos = arr => {
      const idx = arr.map((v, i) => ({ v, i })).sort((a, b) => a.v - b.v);
      const out = new Array(arr.length);
      idx.forEach((item, r) => { out[item.i] = arr.length > 1 ? r / (arr.length - 1) : 0.5; });
      return out;
    };
    const xs = raw.map(r => r.rx), ys = raw.map(r => r.ry);
    const rxRank = rankPos(xs), ryRank = rankPos(ys);
    const meanX = xs.reduce((a, b) => a + b, 0) / xs.length;
    const sdX = Math.sqrt(xs.reduce((a, v) => a + (v - meanX) ** 2, 0) / xs.length) || 0.1;
    const meanY = ys.reduce((a, b) => a + b, 0) / ys.length;
    const sdY = Math.sqrt(ys.reduce((a, v) => a + (v - meanY) ** 2, 0) / ys.length) || 0.1;
    const usableW = width - padX * 2, usableH = height - padY * 2;
    const nodes = raw.map((r, i) => {
      const zx = Math.max(-2, Math.min(2, (r.rx - meanX) / sdX));
      const zy = Math.max(-2, Math.min(2, (r.ry - meanY) / sdY));
      const nx = 0.72 * rxRank[i] + 0.28 * ((zx + 2) / 4);
      const ny = 0.72 * ryRank[i] + 0.28 * ((zy + 2) / 4);
      const x = padX + nx * usableW, y = padY + (1 - ny) * usableH;
      return { handle: r.k.handle, kol: r.k, tx: x, ty: y, x, y };
    });
    const minDX = width < 480 ? Math.max(44, width / 6.4) : Math.min(88, Math.max(60, width / 8.8));
    const minDY = height < 480 ? Math.max(44, height / 7.8) : Math.min(68, Math.max(50, height / 8.2));
    for (let it = 0; it < 120; it++) {
      for (let i = 0; i < nodes.length; i++) {
        for (let j = i + 1; j < nodes.length; j++) {
          const a = nodes[i], b = nodes[j];
          let dx = b.x - a.x, dy = b.y - a.y;
          if (Math.abs(dx) < 0.01 && Math.abs(dy) < 0.01) { dx = i % 2 ? 0.5 : -0.5; dy = j % 2 ? -0.5 : 0.5; }
          const nx = dx / minDX, ny = dy / minDY, d = Math.sqrt(nx * nx + ny * ny);
          if (d < 1.0 && d > 0.0001) {
            const push = (1.0 - d) * 0.36;
            const px = (nx / d) * push * minDX * 0.5, py = (ny / d) * push * minDY * 0.5;
            a.x -= px; a.y -= py; b.x += px; b.y += py;
          }
        }
      }
      for (const n of nodes) {
        n.x += (n.tx - n.x) * 0.04;
        n.y += (n.ty - n.y) * 0.04;
        n.x = Math.max(padX, Math.min(width - padX, n.x));
        n.y = Math.max(padY, Math.min(height - padY, n.y));
      }
    }
    return nodes;
  }

  function getBestTweet(ed, handle) {
    const list = ed.tweets.filter(t => t.h === handle);
    if (!list.length) return null;
    return list.slice().sort((a, b) => {
      const sa = a.d.slice(0, 5).reduce((s, r) => s + (r[0] === 1 ? 1 : 0), 0) * 200 + Math.log10((a.lk || 1) + 1) * 80;
      const sb = b.d.slice(0, 5).reduce((s, r) => s + (r[0] === 1 ? 1 : 0), 0) * 200 + Math.log10((b.lk || 1) + 1) * 80;
      return sb - sa;
    })[0];
  }

  function getDisagreementTweet(ed, handle) {
    const list = ed.tweets.filter(t => t.h === handle);
    const dis = list.filter(t => t.d.slice(0, 5).some(r => !(r[0] === r[3] && r[0] === r[5])));
    return (dis.length ? dis.sort((a, b) => (b.lk || 0) - (a.lk || 0))[0] : list[1] || list[0]) || null;
  }

  /* Spring indicator positioning helper */
  let thumbsInitialized = false;
  function positionThumb(segEl, instant) {
    if (!segEl) return;
    const thumb = segEl.querySelector('.spring-thumb');
    const active = segEl.querySelector('.seg-item.active');
    if (!thumb || !active) return;
    if (instant || !thumbsInitialized) {
      thumb.style.transition = 'none';
      thumb.style.width = active.offsetWidth + 'px';
      thumb.style.transform = 'translateX(' + active.offsetLeft + 'px)';
      thumb.getBoundingClientRect();
      thumb.style.transition = '';
    } else {
      thumb.style.width = active.offsetWidth + 'px';
      thumb.style.transform = 'translateX(' + active.offsetLeft + 'px)';
    }
  }
  function syncAllThumbs(instant) {
    ['viewSeg', 'edSeg', 'engSeg', 'shareKindSeg', 'shareThemeSeg'].forEach(id => positionThumb(document.getElementById(id), instant));
    thumbsInitialized = true;
  }

  /* Toast */
  function showToast(msg) {
    let el = document.getElementById('atlas-toast');
    if (!el) { el = document.createElement('div'); el.id = 'atlas-toast'; el.className = 'toast'; document.body.appendChild(el); }
    el.innerHTML = ico('check') + '<span>' + esc(msg) + '</span>';
    el.classList.add('show');
    clearTimeout(el._t);
    el._t = setTimeout(() => el.classList.remove('show'), 2300);
  }

  /* Safe tabular numeric tween (interactive switches only, clamped 0..1) */
  let allowTween = false;
  function tweenNumbers(root) {
    if (REDUCED || !allowTween || !root) return;
    root.querySelectorAll('[data-tween]').forEach(el => {
      const target = parseFloat(el.dataset.tween);
      const dec = parseInt(el.dataset.dec || '0', 10);
      const suffix = el.dataset.suf || '%';
      if (isNaN(target)) return;
      let start = null;
      const dur = 280;
      const step = now => {
        if (start === null) start = now;
        const t = Math.max(0, Math.min(1, (now - start) / dur));
        const eased = 1 - Math.pow(1 - t, 3);
        el.textContent = (target * eased).toFixed(dec) + suffix;
        if (t < 1) requestAnimationFrame(step);
        else el.textContent = target.toFixed(dec) + suffix;
      };
      requestAnimationFrame(step);
    });
  }

  function summarizeTweetVerdicts(tw, zh) {
    const labels = { b: [], g: [], j: [] };
    DIMS.forEach((d, idx) => {
      const r = tw.d[idx];
      if (!r) return;
      const nm = zh ? d.shortZh : d.shortEn;
      if (r[0] === 1) labels.b.push(nm);
      if (r[3] === 1) labels.g.push(nm);
      if (r[5] === 1) labels.j.push(nm);
    });
    const fmt = a => a.length ? a.join(' / ') : (zh ? '无命中' : 'None');
    return `
      <span class="v-tag"><span class="dot dot-b"></span><strong>Blink:</strong> ${esc(fmt(labels.b))}</span>
      <span class="v-tag"><span class="dot dot-g"></span><strong>Gemini:</strong> ${esc(fmt(labels.g))}</span>
      <span class="v-tag"><span class="dot dot-j"></span><strong>Jev:</strong> ${esc(fmt(labels.j))}</span>
    `;
  }

  /* ── Render Global Shell & Masthead ── */
  function renderChrome() {
    const zh = state.lang === 'zh';
    const ed = curEd();
    document.documentElement.setAttribute('data-theme', state.theme);
    document.documentElement.setAttribute('data-lang', state.lang);
    document.documentElement.setAttribute('lang', zh ? 'zh-CN' : 'en');
    try {
      localStorage.setItem('blink_theme', state.theme);
      localStorage.setItem('blink_lang', state.lang);
    } catch (_) {}

    document.querySelector('[data-i18n="nav_docs"]').textContent = zh ? '文档' : 'Docs';
    document.querySelector('[data-i18n="nav_studies"]').textContent = zh ? '实测' : 'Studies';
    document.querySelector('[data-i18n="nav_changelog"]').textContent = zh ? '更新' : 'Changelog';
    document.getElementById('authorTop').innerHTML = ico('x') + '<span class="hide-sm">' + (zh ? '作者' : 'By') + '</span> <strong>@' + AUTHOR_HANDLE + '</strong>' + ico('external');
    document.getElementById('authorFooter').innerHTML = ico('x') + '<span>' + (zh ? '策划与开源' : 'Built by') + ' @' + AUTHOR_HANDLE + '</span>' + ico('external');
    document.getElementById('langBtn').textContent = zh ? 'EN' : '中文';
    document.getElementById('themeBtn').innerHTML = ico(state.theme === 'dark' ? 'sun' : 'moon');

    document.getElementById('pageTitle').textContent = zh
      ? (state.ed === 'zh' ? '华语 AI 圈 30 人内容图谱' : '全球 AI 圈 30 人内容图谱')
      : (state.ed === 'zh' ? 'Chinese AI 30 · Content Atlas' : 'Global AI 30 · Content Atlas');

    document.getElementById('pageMeta').innerHTML = `
      <span class="meta-stat"><span class="dot dot-b"></span><span>Blink-4B (v0.1.0)</span> <strong class="hi">${pct1(ed.meta.blink_in_majority_all6)}</strong> <span>${zh ? '多数一致' : 'majority'}</span></span>
      <span class="meta-stat"><strong>${ed.meta.n_tweets}</strong> <span>${zh ? '真实推文 · 三引擎盲测' : 'real posts · 3-engine blind'}</span></span>
      <span class="meta-stat"><strong>$0</strong> <span>${zh ? '本地离线 · 1,460 tok/s' : 'local offline · 1,460 tok/s'}</span></span>
    `;

    document.getElementById('openShareBtn').innerHTML = ico('share') + '<span>' + (zh ? '分享海报' : 'Share poster') + '</span>';

    // View tabs
    const viewBtns = document.querySelectorAll('#viewSeg .seg-item');
    viewBtns[0].innerHTML = ico('layers') + '<span>' + (zh ? '阵营图鉴' : 'Tiers') + '</span>';
    viewBtns[1].innerHTML = ico('compass') + '<span>' + (zh ? '四象限星图' : 'Quadrant') + '</span>';
    viewBtns[2].innerHTML = ico('swords') + '<span>' + (zh ? 'DNA & PK' : 'DNA & PK') + '</span>';
    viewBtns.forEach(b => {
      const act = b.dataset.view === state.view;
      b.classList.toggle('active', act);
      b.setAttribute('aria-selected', act ? 'true' : 'false');
    });

    // Edition tabs
    document.querySelectorAll('#edSeg .seg-item').forEach(b => {
      b.classList.toggle('active', b.dataset.ed === state.ed);
      b.textContent = b.dataset.ed === 'zh' ? (zh ? '华语 30' : 'Chinese 30') : (zh ? '全球 30' : 'Global 30');
    });

    // Engine tabs
    document.querySelectorAll('#engSeg .seg-item').forEach(b => {
      b.classList.toggle('active', b.dataset.eng === state.eng);
    });

    // Panel visibility
    ['tiers', 'map', 'studio'].forEach(v => {
      document.getElementById('panel-' + v).classList.toggle('is-visible', state.view === v);
    });

    requestAnimationFrame(syncAllThumbs);
  }

  /* ── VIEW 1: TIERS with Real FLIP Layout Flight ── */
  function renderTiers(animateFlip) {
    ensureSelections();
    const zh = state.lang === 'zh';
    const ed = curEd();
    const archMap = assignArchetypes(ed.kols, state.eng);
    const lanesEl = document.getElementById('lanes');

    // FLIP First: snapshot existing chip positions
    const prevRects = new Map();
    if (animateFlip && !REDUCED) {
      lanesEl.querySelectorAll('.kol-chip[data-handle]').forEach(el => {
        prevRects.set(el.dataset.handle, el.getBoundingClientRect());
      });
    }

    lanesEl.innerHTML = ARCHETYPES.map(arch => {
      const members = ed.kols
        .filter(k => archMap.get(k.handle).archetype.id === arch.id)
        .sort((a, b) => archMap.get(b.handle).scores[arch.id] - archMap.get(a.handle).scores[arch.id]);
      return `
        <section class="lane">
          <div class="lane-aside">
            <div>
              <div class="lane-head" style="color:${arch.color}">${ico(arch.icon)}<span>${zh ? arch.zh : arch.en}</span></div>
              <div class="lane-desc">${zh ? arch.descZh : arch.descEn}</div>
            </div>
            <div class="lane-count">${members.length} ${zh ? '位创作者' : 'builders'}</div>
          </div>
          <div class="lane-chips">
            ${members.map(k => {
              const laneDimKey = arch.id === 'eng' ? 'engineering'
                : arch.id === 'prod' ? 'product'
                : arch.id === 'play' ? 'actionable'
                : (getSig(k, 'visual', state.eng) >= getSig(k, 'frontier', state.eng) ? 'visual' : 'frontier');
              const dim = DIMS.find(d => d.key === laneDimKey) || archMap.get(k.handle).topDim;
              const val = getSig(k, dim.key, state.eng);
              const isSel = k.handle === state.selA;
              return `
                <div class="kol-chip ${isSel ? 'selected' : ''}" data-handle="${esc(k.handle)}" style="--lane-color:${arch.color}">
                  <a class="chip-av" href="${xUrl(k.handle)}" target="_blank" rel="noopener noreferrer" title="@${esc(k.handle)}" onclick="event.stopPropagation()">
                    <img src="${esc(k.avatar)}" alt="${esc(k.label)}" loading="eager" />
                  </a>
                  <div class="chip-body">
                    <a class="chip-name" href="${xUrl(k.handle)}" target="_blank" rel="noopener noreferrer" onclick="event.stopPropagation()">
                      <span>${esc(k.label)}</span>${ico('external')}
                    </a>
                    <div class="chip-sub">
                      <span>${zh ? dim.shortZh : dim.shortEn}</span>
                      <strong>${pct(val)}</strong>
                      <span class="chip-agree" style="color:var(--ink-3)">· ${pct(k.agreement.bj_all6)}</span>
                    </div>
                  </div>
                </div>
              `;
            }).join('')}
          </div>
        </section>
      `;
    }).join('');

    // FLIP Last + Invert + Play
    if (animateFlip && prevRects.size && !REDUCED) {
      lanesEl.querySelectorAll('.kol-chip[data-handle]').forEach(el => {
        const prev = prevRects.get(el.dataset.handle);
        if (!prev) return;
        const next = el.getBoundingClientRect();
        const dx = prev.left - next.left;
        const dy = prev.top - next.top;
        if (Math.abs(dx) < 1 && Math.abs(dy) < 1) return;
        el.style.transition = 'none';
        el.style.transform = `translate(${dx}px, ${dy}px)`;
        el.getBoundingClientRect();
        el.style.transition = 'transform 520ms cubic-bezier(0.16, 1, 0.3, 1)';
        el.style.transform = 'translate(0, 0)';
        el.addEventListener('transitionend', () => { el.style.transition = ''; el.style.transform = ''; }, { once: true });
      });
    }

    renderProofDock();
  }

  function renderProofDock() {
    const zh = state.lang === 'zh';
    const ed = curEd();
    const sel = ed.kols.find(k => k.handle === state.selA) || ed.kols[0];
    const tw1 = getBestTweet(ed, sel.handle);
    const tw2 = getDisagreementTweet(ed, sel.handle);
    const dock = document.getElementById('proofDock');
    dock.innerHTML = `
      <div class="dock-kol">
        <div class="dock-kol-top">
          <a href="${xUrl(sel.handle)}" target="_blank" rel="noopener noreferrer">
            <img class="dock-av" src="${esc(sel.avatar)}" alt="${esc(sel.label)}" />
          </a>
          <div style="min-width:0">
            <a class="x-link" style="font-family:var(--font-display);font-size:18px;font-weight:800" href="${xUrl(sel.handle)}" target="_blank" rel="noopener noreferrer">
              <span>${esc(sel.label)}</span>${ico('external')}
            </a>
            <div class="mono" style="font-size:11.5px;color:var(--ink-2)">
              <a class="x-link" href="${xUrl(sel.handle)}" target="_blank" rel="noopener noreferrer">@${esc(sel.handle)}</a> · ${fmtFollowers(sel.followers, state.lang)}
            </div>
          </div>
        </div>
        <div class="dock-mini-grid">
          ${DIMS.map(d => `
            <div class="dm-cell">
              <strong data-tween="${Math.round(getSig(sel, d.key, state.eng) * 100)}" data-dec="0">${pct(getSig(sel, d.key, state.eng))}</strong>
              <span>${zh ? d.shortZh : d.shortEn}</span>
            </div>
          `).join('')}
        </div>
        <div class="dock-actions">
          <button class="btn" data-jump="solo">${ico('user')}<span>${zh ? 'DNA 收藏卡' : 'DNA Card'}</span></button>
          <button class="btn" data-jump="pk">${ico('swords')}<span>${zh ? '拉人 PK' : '1v1 PK'}</span></button>
          <button class="btn" data-jump="share-solo">${ico('share')}<span>${zh ? '分享此人' : 'Share'}</span></button>
        </div>
      </div>

      ${tw1 ? `
        <div class="tweet-card">
          <div class="tc-top">
            <span class="tc-badge ok">${zh ? '代表推文 · 高信号' : 'Signature post'}</span>
            <a class="x-link" href="${tweetUrl(sel.handle, tw1.id)}" target="_blank" rel="noopener noreferrer">${esc(tw1.dt)} · ${ico('heart')} ${tw1.lk || 0} ${ico('external')}</a>
          </div>
          <div class="tc-body">${esc(tw1.tx)}</div>
          <div class="tc-verdicts">${summarizeTweetVerdicts(tw1, zh)}</div>
        </div>
      ` : ''}

      ${tw2 ? `
        <div class="tweet-card">
          <div class="tc-top">
            <span class="tc-badge diff">${zh ? '三引擎分歧案例' : 'Engine disagreement'}</span>
            <a class="x-link" href="${tweetUrl(sel.handle, tw2.id)}" target="_blank" rel="noopener noreferrer">${esc(tw2.dt)} · ${ico('heart')} ${tw2.lk || 0} ${ico('external')}</a>
          </div>
          <div class="tc-body">${esc(tw2.tx)}</div>
          <div class="tc-verdicts">${summarizeTweetVerdicts(tw2, zh)}</div>
        </div>
      ` : ''}
    `;
    tweenNumbers(dock);
  }

  /* ── VIEW 2: CONSTELLATION with Living Glide + Drawn Drift Arcs ── */
  let mapEditionRendered = null;
  function renderMap() {
    ensureSelections();
    const zh = state.lang === 'zh';
    const ed = curEd();
    const archMap = assignArchetypes(ed.kols, state.eng);
    const sel = ed.kols.find(k => k.handle === state.selA) || ed.kols[0];

    document.getElementById('mapLegend').innerHTML = ARCHETYPES.map(a =>
      `<span class="legend-item"><span class="dot" style="background:${a.color}"></span><span>${zh ? a.zh : a.en}</span></span>`
    ).join('');
    const driftBtn = document.getElementById('driftBtn');
    driftBtn.classList.toggle('btn-active', state.drift);
    driftBtn.innerHTML = ico('vectors') + '<span>' + (zh ? '三引擎漂移弧线' : 'Drift arcs') + '</span>';

    document.getElementById('qTL').innerHTML = ico('radar') + '<span>' + (zh ? '前沿雷达 × 视觉' : 'Frontier × Visual') + '</span>';
    document.getElementById('qTR').innerHTML = ico('box') + '<span>' + (zh ? '产品造物 × 商业' : 'Product × Shipping') + '</span>';
    document.getElementById('qBL').innerHTML = ico('book') + '<span>' + (zh ? '深度洞察 × 讨论' : 'Insight × Chatter') + '</span>';
    document.getElementById('qBR').innerHTML = ico('code') + '<span>' + (zh ? '硬核工程 × 干货' : 'Systems × Playbooks') + '</span>';

    const canvas = document.getElementById('mapCanvas');
    const W = Math.max(280, canvas.clientWidth || 760);
    const H = Math.max(440, canvas.clientHeight || 550);
    const padX = W < 480 ? 38 : 54;
    const padY = W < 480 ? 58 : 52;
    const nodes = computeMapLayout(ed.kols, state.eng, W, H, padX, padY);
    const layer = document.getElementById('nodesLayer');

    // Reuse DOM nodes within same edition so CSS transform smoothly glides on engine switch!
    if (mapEditionRendered !== state.ed || layer.children.length !== nodes.length) {
      mapEditionRendered = state.ed;
      layer.innerHTML = nodes.map(n => {
        const arch = archMap.get(n.handle).archetype;
        const url = xUrl(n.handle);
        return `
          <div class="map-node" data-handle="${esc(n.handle)}" style="--ring:${arch.color}">
            <a class="mn-ring" href="${url}" target="_blank" rel="noopener noreferrer" title="@${esc(n.handle)}"><img src="${esc(n.kol.avatar)}" alt="${esc(n.kol.label)}" loading="eager" /></a>
            <a class="mn-label" href="${url}" target="_blank" rel="noopener noreferrer" title="@${esc(n.handle)}">${esc(n.kol.label)}</a>
          </div>
        `;
      }).join('');
    }

    nodes.forEach(n => {
      const el = layer.querySelector(`.map-node[data-handle="${CSS.escape(n.handle)}"]`);
      if (!el) return;
      const arch = archMap.get(n.handle).archetype;
      el.style.setProperty('--ring', arch.color);
      el.style.transform = `translate3d(${n.x.toFixed(1)}px, ${n.y.toFixed(1)}px, 0) translate(-50%, -50%)`;
      el.classList.toggle('selected', n.handle === sel.handle);
      el.classList.toggle('hovered', n.handle === state.hoveredMap);
    });
    layer.classList.toggle('has-hover', !!state.hoveredMap);

    // Drift arcs (drawn when drift enabled OR when hovering a single node!)
    const svg = document.getElementById('driftSvg');
    const focusHandle = state.hoveredMap || (state.drift ? null : null);
    if (state.drift || state.hoveredMap) {
      const nodesG = new Map(computeMapLayout(ed.kols, 'g', W, H, padX, padY).map(n => [n.handle, n]));
      const nodesJ = new Map(computeMapLayout(ed.kols, 'j', W, H, padX, padY).map(n => [n.handle, n]));
      svg.setAttribute('viewBox', `0 0 ${W} ${H}`);
      const list = state.drift ? nodes : nodes.filter(n => n.handle === focusHandle);
      svg.innerHTML = list.map(n => {
        const g = nodesG.get(n.handle), j = nodesJ.get(n.handle);
        const hi = n.handle === sel.handle || n.handle === state.hoveredMap;
        const op = hi ? 0.92 : 0.24;
        const sw = hi ? 2.2 : 1.1;
        const curve = (p1, p2, bend) => {
          const mx = (p1.x + p2.x) / 2, my = (p1.y + p2.y) / 2;
          const dx = p2.x - p1.x, dy = p2.y - p1.y;
          return `M ${p1.x.toFixed(1)} ${p1.y.toFixed(1)} Q ${(mx - dy * bend).toFixed(1)} ${(my + dx * bend).toFixed(1)} ${p2.x.toFixed(1)} ${p2.y.toFixed(1)}`;
        };
        return `
          <path class="drift-arc" d="${curve(n, g, 0.14)}" stroke="var(--blue)" stroke-width="${sw}" stroke-opacity="${op}" />
          <circle cx="${g.x.toFixed(1)}" cy="${g.y.toFixed(1)}" r="${hi ? 4 : 2.5}" fill="var(--blue)" fill-opacity="${op}" />
          <path class="drift-arc" d="${curve(n, j, -0.14)}" stroke="var(--amber)" stroke-width="${sw}" stroke-opacity="${op}" />
          <circle cx="${j.x.toFixed(1)}" cy="${j.y.toFixed(1)}" r="${hi ? 4 : 2.5}" fill="var(--amber)" fill-opacity="${op}" />
        `;
      }).join('');
    } else {
      svg.innerHTML = '';
    }

    // Right Dossier
    const arch = archMap.get(sel.handle).archetype;
    const tw = getBestTweet(ed, sel.handle);
    const pane = document.getElementById('dossierPane');
    pane.innerHTML = `
      <div>
        <div class="dossier-head">
          <a class="dossier-av" href="${xUrl(sel.handle)}" target="_blank" rel="noopener noreferrer" title="${zh ? '前往 X 主页' : 'Open X profile'}">
            <img src="${esc(sel.avatar)}" alt="${esc(sel.label)}" />
          </a>
          <div style="min-width:0;flex:1">
            <div style="display:flex;align-items:center;gap:8px;flex-wrap:wrap">
              <a class="dossier-name x-link" href="${xUrl(sel.handle)}" target="_blank" rel="noopener noreferrer">
                <span>${esc(sel.label)}</span>${ico('external')}
              </a>
              <span class="arch-badge" style="background:${arch.color}22;color:${arch.color}">${ico(arch.icon)}<span>${zh ? arch.zh : arch.en}</span></span>
            </div>
            <div class="mono" style="margin-top:3px;font-size:11.5px;color:var(--ink-2);display:flex;gap:7px;flex-wrap:wrap;align-items:center">
              <a class="x-link" href="${xUrl(sel.handle)}" target="_blank" rel="noopener noreferrer">${ico('x')}<span>@${esc(sel.handle)}</span></a>
              <span>·</span><span>${fmtFollowers(sel.followers, state.lang)}</span>
              <span>·</span><span>${sel.n_tweets} ${zh ? '帖' : 'posts'}</span>
            </div>
            <div style="margin-top:4px;font-size:12px;color:var(--ink-3)">${esc(sel.note || '')}</div>
          </div>
        </div>
      </div>

      <div class="tracks">
        <div style="display:flex;justify-content:space-between;font-family:var(--font-mono);font-size:11px;color:var(--ink-3)">
          <span>${zh ? '五维主题占比' : '5-Axis Signal Breakdown'}</span>
          <span style="display:inline-flex;gap:9px">
            <span><span class="dot dot-b"></span> Blink</span>
            <span><span class="dot dot-g"></span> Gem</span>
            <span><span class="dot dot-j"></span> Jev</span>
          </span>
        </div>
        ${DIMS.map(d => {
          const vb = getSig(sel, d.key, 'b'), vg = getSig(sel, d.key, 'g'), vj = getSig(sel, d.key, 'j');
          return `
            <div class="track-row">
              <div class="track-top">
                <span class="track-name">${zh ? d.zh : d.en}</span>
                <span class="track-nums">
                  <strong style="color:var(--crimson-hi)" data-tween="${Math.round(vb * 100)}" data-dec="0">${pct(vb)}</strong>
                  <span style="color:var(--blue)">${pct(vg)}</span>
                  <span style="color:var(--amber)">${pct(vj)}</span>
                </span>
              </div>
              <div class="track-rail">
                <div class="track-fill" style="width:${(vb * 100).toFixed(1)}%"></div>
                <span class="track-tick" style="left:${(vg * 100).toFixed(1)}%;background:var(--blue)"></span>
                <span class="track-tick" style="left:${(vj * 100).toFixed(1)}%;background:var(--amber)"></span>
              </div>
            </div>
          `;
        }).join('')}
      </div>

      <div class="triad">
        <div class="triad-cell"><div class="triad-val" style="color:var(--crimson-hi)">${pct1(sel.agreement.bj_all6)}</div><div class="triad-lbl">Blink ↔ Jev</div></div>
        <div class="triad-cell"><div class="triad-val" style="color:var(--blue)">${pct1(sel.agreement.bg_all6)}</div><div class="triad-lbl">Blink ↔ Gemini</div></div>
        <div class="triad-cell"><div class="triad-val" style="color:var(--sage)">${pct1(sel.agreement.unanimous_all6)}</div><div class="triad-lbl">${zh ? '三家全票' : 'Unanimous'}</div></div>
      </div>

      ${tw ? `
        <div class="tweet-card" style="background:var(--bg-canvas)">
          <div class="tc-top">
            <span>${zh ? '代表推文实测' : 'Verified post'} · ${esc(tw.dt)}</span>
            <a class="x-link" href="${tweetUrl(sel.handle, tw.id)}" target="_blank" rel="noopener noreferrer">${ico('heart')} ${tw.lk || 0} ${ico('external')}</a>
          </div>
          <div class="tc-body">${esc(tw.tx)}</div>
        </div>
      ` : ''}

      <div class="dock-actions">
        <button class="btn" data-jump="solo" style="flex:1;justify-content:center">${ico('user')}<span>${zh ? '生成 DNA 卡' : 'DNA Card'}</span></button>
        <button class="btn" data-jump="pk" style="flex:1;justify-content:center">${ico('swords')}<span>${zh ? '拉人双人 PK' : 'Compare 1v1'}</span></button>
        <button class="btn btn-active" data-jump="share-map" style="flex:1;justify-content:center">${ico('share')}<span>${zh ? '分享图谱' : 'Share'}</span></button>
      </div>
    `;
    tweenNumbers(pane);
  }

  /* ── VIEW 3: DNA CARD & PK STUDIO with 3D Physical Tilt ── */
  function attach3DTilt(card) {
    if (REDUCED || !card || card._tiltBound) return;
    card._tiltBound = true;
    card.addEventListener('pointermove', e => {
      if (e.pointerType !== 'mouse') return;
      const r = card.getBoundingClientRect();
      const px = (e.clientX - r.left) / r.width;
      const py = (e.clientY - r.top) / r.height;
      const rx = (0.5 - py) * 7.5;
      const ry = (px - 0.5) * 8.5;
      card.style.setProperty('--mx', (px * 100).toFixed(1) + '%');
      card.style.setProperty('--my', (py * 100).toFixed(1) + '%');
      card.style.setProperty('--sheen-op', '1');
      card.style.transform = `rotateX(${rx.toFixed(2)}deg) rotateY(${ry.toFixed(2)}deg)`;
    });
    card.addEventListener('pointerleave', () => {
      card.style.setProperty('--sheen-op', '0');
      card.style.transform = 'rotateX(0deg) rotateY(0deg)';
    });
  }

  function renderStudio() {
    ensureSelections();
    const zh = state.lang === 'zh';
    const ed = curEd();
    const archMap = assignArchetypes(ed.kols, state.eng);
    const kolA = ed.kols.find(k => k.handle === state.selA) || ed.kols[0];
    const kolB = ed.kols.find(k => k.handle === state.selB) || ed.kols[1];

    document.getElementById('studioGrid').classList.toggle('is-pk', state.studioMode === 'pk');
    document.getElementById('studioModeBtn').innerHTML = ico(state.studioMode === 'pk' ? 'user' : 'swords') + '<span>' +
      (state.studioMode === 'pk' ? (zh ? '切回单人 DNA 卡' : 'Switch to Solo Card') : (zh ? '进入双人 PK 擂台' : 'Switch to 1v1 PK')) + '</span>';
    document.getElementById('studioShareBtn').innerHTML = ico('share') + '<span>' +
      (state.studioMode === 'pk' ? (zh ? '分享 PK 海报' : 'Share PK Poster') : (zh ? '分享此人收藏卡' : 'Share DNA Card')) + '</span>';
    document.getElementById('searchIco').innerHTML = ico('search');
    document.getElementById('searchInput').placeholder = zh ? '搜名字或 @handle...' : 'Search name or @handle...';

    const card = document.getElementById('dnaCard');
    attach3DTilt(card);

    if (state.studioMode === 'solo') {
      const arch = archMap.get(kolA.handle).archetype;
      const tw = getBestTweet(ed, kolA.handle);
      card.innerHTML = `
        <div class="dna-top">
          <span style="display:inline-flex;align-items:center;gap:6px;color:var(--ink-2);font-weight:600">
            <span style="width:7px;height:7px;background:var(--crimson);display:inline-block;border-radius:1px"></span>
            <span>${state.ed.toUpperCase()} · #${String(kolA.rank).padStart(2, '0')} / 30</span>
          </span>
          <span class="arch-badge" style="background:${arch.color}22;color:${arch.color}">${ico(arch.icon)}<span>${zh ? arch.zh : arch.en}</span></span>
        </div>
        <div class="dna-body">
          <div class="dna-hero">
            <a class="dna-av-wrap" style="--ring:${arch.color}" href="${xUrl(kolA.handle)}" target="_blank" rel="noopener noreferrer" title="@${esc(kolA.handle)}">
              <img src="${esc(kolA.avatar)}" alt="${esc(kolA.label)}" />
            </a>
            <div style="min-width:0;flex:1">
              <a class="dna-name x-link" href="${xUrl(kolA.handle)}" target="_blank" rel="noopener noreferrer">
                <span>${esc(kolA.label)}</span>${ico('external')}
              </a>
              <div class="mono" style="margin-top:4px;font-size:12px;color:var(--ink-2);display:flex;gap:8px;flex-wrap:wrap;align-items:center">
                <a class="x-link" href="${xUrl(kolA.handle)}" target="_blank" rel="noopener noreferrer">${ico('x')}<span>@${esc(kolA.handle)}</span></a>
                <span>·</span><span>${fmtFollowers(kolA.followers, state.lang)}</span>
              </div>
              <div style="margin-top:4px;font-size:12.5px;color:var(--ink-3)">${esc(kolA.note || '')}</div>
            </div>
          </div>

          <div class="tracks">
            <div style="display:flex;justify-content:space-between;font-family:var(--font-mono);font-size:11px;color:var(--ink-3)">
              <span>${zh ? '五维内容指纹' : '5-Axis DNA'}</span>
              <span style="display:inline-flex;gap:8px">
                <span><span class="dot dot-b"></span> Blink</span>
                <span><span class="dot dot-g"></span> Gem</span>
                <span><span class="dot dot-j"></span> Jev</span>
              </span>
            </div>
            ${DIMS.map(d => {
              const vb = getSig(kolA, d.key, 'b'), vg = getSig(kolA, d.key, 'g'), vj = getSig(kolA, d.key, 'j');
              return `
                <div class="track-row">
                  <div class="track-top">
                    <span class="track-name">${zh ? d.zh : d.en}</span>
                    <span class="track-nums">
                      <strong style="color:var(--crimson-hi)" data-tween="${Math.round(vb * 100)}" data-dec="0">${pct(vb)}</strong>
                      <span style="color:var(--blue)">${pct(vg)}</span>
                      <span style="color:var(--amber)">${pct(vj)}</span>
                    </span>
                  </div>
                  <div class="track-rail" style="height:9px">
                    <div class="track-fill" style="width:${(vb * 100).toFixed(1)}%"></div>
                    <span class="track-tick" style="left:${(vg * 100).toFixed(1)}%;background:var(--blue)"></span>
                    <span class="track-tick" style="left:${(vj * 100).toFixed(1)}%;background:var(--amber)"></span>
                  </div>
                </div>
              `;
            }).join('')}
          </div>

          <div class="triad">
            <div class="triad-cell"><div class="triad-val" style="color:var(--crimson-hi)">${pct1(kolA.agreement.bj_all6)}</div><div class="triad-lbl">Blink ↔ Jev</div></div>
            <div class="triad-cell"><div class="triad-val" style="color:var(--blue)">${pct1(kolA.agreement.bg_all6)}</div><div class="triad-lbl">Blink ↔ Gemini</div></div>
            <div class="triad-cell"><div class="triad-val" style="color:var(--sage)">${pct1(kolA.agreement.unanimous_all6)}</div><div class="triad-lbl">${zh ? '三家全票' : 'Unanimous'}</div></div>
          </div>

          ${tw ? `
            <div class="tweet-card">
              <div class="tc-body">“${esc(tw.tx)}”</div>
              <div class="tc-top">
                <span>${esc(tw.dt)} · ${ico('heart')} ${tw.lk || 0}</span>
                <a class="x-link" href="${tweetUrl(kolA.handle, tw.id)}" target="_blank" rel="noopener noreferrer">${zh ? '原帖' : 'Post'} ${ico('external')}</a>
              </div>
            </div>
          ` : ''}
        </div>
        <div class="dna-foot">
          <span>BLINK-4B · $0 ${zh ? '离线' : 'OFFLINE'}</span>
          <a href="${AUTHOR_URL}" target="_blank" rel="noopener noreferrer">${ico('x')}<span>@${AUTHOR_HANDLE}</span> · blink.hellokaton.me</a>
        </div>
      `;
    } else {
      const diffs = DIMS.map(d => ({
        d, a: getSig(kolA, d.key, state.eng), b: getSig(kolB, d.key, state.eng),
        delta: getSig(kolA, d.key, state.eng) - getSig(kolB, d.key, state.eng)
      }));
      const biggest = diffs.slice().sort((x, y) => Math.abs(y.delta) - Math.abs(x.delta))[0];
      const winner = biggest.delta >= 0 ? kolA.label : kolB.label;
      card.innerHTML = `
        <div class="dna-top">
          <span style="display:inline-flex;align-items:center;gap:6px;color:var(--ink-2);font-weight:600">
            <span style="width:7px;height:7px;background:var(--crimson);display:inline-block;border-radius:1px"></span>
            <span>BLINK-4B (v0.1.0) · ${zh ? '双人画像 PK' : 'HEAD-TO-HEAD PK'}</span>
          </span>
          <span class="pk-hint-hide">${zh ? '点击双方头像直达 X' : 'Click avatars for X'}</span>
        </div>
        <div class="dna-body">
          <div class="pk-head">
            <div class="pk-side">
              <a href="${xUrl(kolA.handle)}" target="_blank" rel="noopener noreferrer"><img class="pk-av" src="${esc(kolA.avatar)}" alt="${esc(kolA.label)}" /></a>
              <div style="min-width:0;overflow:hidden">
                <a class="x-link pk-name-link" style="font-family:var(--font-display);font-size:18px;font-weight:800;max-width:100%" href="${xUrl(kolA.handle)}" target="_blank" rel="noopener noreferrer"><span style="white-space:nowrap;overflow:hidden;text-overflow:ellipsis">${esc(kolA.label)}</span>${ico('external')}</a>
                <div class="mono pk-sub-meta" style="font-size:11px;color:var(--ink-2)">@${esc(kolA.handle)} · ${fmtFollowers(kolA.followers, state.lang)}</div>
              </div>
            </div>
            <span class="pk-vs">VS</span>
            <div class="pk-side right">
              <a href="${xUrl(kolB.handle)}" target="_blank" rel="noopener noreferrer"><img class="pk-av" src="${esc(kolB.avatar)}" alt="${esc(kolB.label)}" /></a>
              <div style="min-width:0;overflow:hidden">
                <a class="x-link pk-name-link" style="font-family:var(--font-display);font-size:18px;font-weight:800;max-width:100%" href="${xUrl(kolB.handle)}" target="_blank" rel="noopener noreferrer"><span style="white-space:nowrap;overflow:hidden;text-overflow:ellipsis">${esc(kolB.label)}</span>${ico('external')}</a>
                <div class="mono pk-sub-meta" style="font-size:11px;color:var(--ink-2)">@${esc(kolB.handle)} · ${fmtFollowers(kolB.followers, state.lang)}</div>
              </div>
            </div>
          </div>

          <div class="butterfly">
            ${diffs.map(r => `
              <div class="bf-row">
                <span class="bf-num a" data-tween="${Math.round(r.a * 100)}" data-dec="0">${pct(r.a)}</span>
                <div class="bf-rail left"><div class="bf-fill-a" style="width:${(r.a * 100).toFixed(1)}%"></div></div>
                <span class="bf-lbl">${zh ? r.d.zh : r.d.en}</span>
                <div class="bf-rail"><div class="bf-fill-b" style="width:${(r.b * 100).toFixed(1)}%"></div></div>
                <span class="bf-num b" data-tween="${Math.round(r.b * 100)}" data-dec="0">${pct(r.b)}</span>
              </div>
            `).join('')}
          </div>

          <div class="pk-contrast">
            <span style="display:inline-flex;align-items:center;gap:6px;color:var(--ink-2)">
              ${ico('flame')}
              <span>${zh ? '最大反差维度' : 'Biggest contrast'}: <strong style="color:var(--ink)">${zh ? biggest.d.zh : biggest.d.en}</strong></span>
            </span>
            <span class="mono" style="font-weight:700;color:var(--crimson-hi)">${esc(winner)} +${Math.round(Math.abs(biggest.delta) * 100)}%</span>
          </div>
        </div>
        <div class="dna-foot">
          <span>${ed.meta.n_kols} KOL · ${ed.meta.n_tweets} ${zh ? '推文' : 'posts'} · ${pct1(ed.meta.blink_in_majority_all6)}</span>
          <a href="${AUTHOR_URL}" target="_blank" rel="noopener noreferrer">${ico('x')}<span>@${AUTHOR_HANDLE}</span> · blink.hellokaton.me</a>
        </div>
      `;
    }
    tweenNumbers(card);

    // Presets
    document.getElementById('pkPresets').innerHTML = `
      <span style="color:var(--ink-3);font-weight:600;display:inline-flex;align-items:center;gap:5px">${ico('swords')}<span>${zh ? '热门 PK 组合：' : 'Popular matchups:'}</span></span>
      ${PK_PRESETS[state.ed].map(([a, b]) => {
        const ka = ed.kols.find(k => k.handle === a), kb = ed.kols.find(k => k.handle === b);
        if (!ka || !kb) return '';
        const act = state.studioMode === 'pk' && state.selA === a && state.selB === b;
        return `<button class="pill ${act ? 'active' : ''}" data-pka="${a}" data-pkb="${b}">${esc(ka.label)} vs ${esc(kb.label)}</button>`;
      }).join('')}
    `;

    // Filters
    const filters = [{ key: 'all', zh: '全部 30 人', en: 'All 30' }, ...DIMS];
    document.getElementById('dimPills').innerHTML = filters.map(f =>
      `<button class="pill ${state.dimFilter === f.key ? 'active' : ''}" data-dim="${f.key}">${zh ? f.zh : f.en}</button>`
    ).join('');

    // Roster Grid
    const q = state.query.trim().toLowerCase();
    let list = ed.kols.filter(k => !q || k.label.toLowerCase().includes(q) || k.handle.toLowerCase().includes(q) || (k.note || '').toLowerCase().includes(q));
    if (state.dimFilter !== 'all') list = list.slice().sort((a, b) => getSig(b, state.dimFilter, state.eng) - getSig(a, state.dimFilter, state.eng));

    document.getElementById('rosterGrid').innerHTML = list.map(k => {
      const info = archMap.get(k.handle);
      const dim = state.dimFilter === 'all' ? info.topDim : DIMS.find(d => d.key === state.dimFilter);
      const val = getSig(k, dim.key, state.eng);
      const isA = k.handle === state.selA;
      const isB = state.studioMode === 'pk' && k.handle === state.selB;
      const badge = isA ? (state.studioMode === 'pk' ? 'A' : '●') : (isB ? 'B' : '');
      return `
        <div class="r-card ${isA ? 'sel-a' : ''} ${isB ? 'sel-b' : ''}" data-handle="${esc(k.handle)}">
          <div class="r-top">
            <a class="r-av" href="${xUrl(k.handle)}" target="_blank" rel="noopener noreferrer" title="@${esc(k.handle)}" onclick="event.stopPropagation()">
              <img src="${esc(k.avatar)}" alt="${esc(k.label)}" loading="lazy" />
            </a>
            <div class="r-meta">
              <a class="r-name x-link" href="${xUrl(k.handle)}" target="_blank" rel="noopener noreferrer" onclick="event.stopPropagation()"><span>${esc(k.label)}</span>${ico('external')}</a>
              <a class="r-handle" href="${xUrl(k.handle)}" target="_blank" rel="noopener noreferrer" onclick="event.stopPropagation()">@${esc(k.handle)}${ico('external')}</a>
            </div>
            ${badge ? `<span class="slot-badge" style="background:${isB ? 'var(--blue)' : 'var(--crimson)'}">${badge}</span>` : ''}
          </div>
          <div class="r-bar">
            <span>${zh ? dim.shortZh : dim.shortEn}</span>
            <div class="r-rail"><div class="r-fill" style="width:${(val * 100).toFixed(1)}%;background:${info.archetype.color}"></div></div>
            <strong>${pct(val)}</strong>
          </div>
        </div>
      `;
    }).join('');
  }

  /* ── SHARE STUDIO MODAL & 2x RETINA CANVAS RENDERER ── */
  const imgCache = new Map();
  function loadImage(src) {
    if (imgCache.has(src)) return Promise.resolve(imgCache.get(src));
    return new Promise(resolve => {
      const img = new Image();
      img.crossOrigin = 'anonymous';
      img.onload = () => { imgCache.set(src, img); resolve(img); };
      img.onerror = () => resolve(null);
      img.src = src;
    });
  }
  function drawRR(ctx, x, y, w, h, r) {
    ctx.beginPath();
    ctx.moveTo(x + r, y); ctx.arcTo(x + w, y, x + w, y + h, r);
    ctx.arcTo(x + w, y + h, x, y + h, r); ctx.arcTo(x, y + h, x, y, r);
    ctx.arcTo(x, y, x + w, y, r); ctx.closePath();
  }
  function drawAv(ctx, img, cx, cy, r, ring, label) {
    ctx.save();
    ctx.beginPath(); ctx.arc(cx, cy, r, 0, Math.PI * 2); ctx.closePath(); ctx.clip();
    if (img) ctx.drawImage(img, cx - r, cy - r, r * 2, r * 2);
    else {
      ctx.fillStyle = '#27272A'; ctx.fillRect(cx - r, cy - r, r * 2, r * 2);
      ctx.fillStyle = '#F2F2F5'; ctx.font = '700 ' + Math.round(r * 0.85) + 'px sans-serif';
      ctx.textAlign = 'center'; ctx.textBaseline = 'middle';
      ctx.fillText((label || '?').slice(0, 1), cx, cy);
    }
    ctx.restore();
    if (ring) {
      ctx.beginPath(); ctx.arc(cx, cy, r + 1.5, 0, Math.PI * 2);
      ctx.strokeStyle = ring; ctx.lineWidth = 2.5; ctx.stroke();
    }
  }
  function wrapLines(ctx, text, maxW, maxLines) {
    const chars = Array.from(String(text || '').replace(/\s+/g, ' ').trim());
    const lines = []; let cur = '';
    for (const ch of chars) {
      if (ctx.measureText(cur + ch).width > maxW && cur) {
        lines.push(cur); cur = ch;
        if (lines.length >= maxLines - 1) break;
      } else cur += ch;
    }
    if (cur) {
      let t = cur;
      while (ctx.measureText(t + '…').width > maxW && t.length > 1) t = t.slice(0, -1);
      lines.push(lines.length === maxLines - 1 && chars.length > lines.join('').length + t.length ? t + '…' : cur);
    }
    return lines;
  }

  async function renderShareCanvas() {
    ensureSelections();
    const zh = state.lang === 'zh';
    const ed = curEd();
    const archMap = assignArchetypes(ed.kols, state.eng);
    const kolA = ed.kols.find(k => k.handle === state.selA) || ed.kols[0];
    const kolB = ed.kols.find(k => k.handle === state.selB) || ed.kols[1];
    const canvas = document.getElementById('shareCanvas');
    const ctx = canvas.getContext('2d');
    const pal = state.shareTheme === 'light'
      ? { bg: '#F3F1EA', poster: '#FCFBF8', surface: '#EFECE3', line: '#DCD8CC', ink: '#141418', ink2: '#4A4A55', ink3: '#6C6C78', crimson: '#C8152F', blue: '#2563EB', amber: '#A66E12', sage: '#1E7E52' }
      : { bg: '#09090B', poster: '#0C0C0F', surface: '#15151A', line: '#26262E', ink: '#F2F2F5', ink2: '#AEAEB9', ink3: '#838390', crimson: '#E11D38', blue: '#3B82F6', amber: '#D8A44A', sage: '#5BB98C' };

    const kind = state.shareKind;

    if (kind === 'tiers') {
      const W = 2000, H = 1480;
      canvas.width = W; canvas.height = H;
      ctx.fillStyle = pal.poster; ctx.fillRect(0, 0, W, H);
      ctx.strokeStyle = pal.line; ctx.lineWidth = 2; drawRR(ctx, 28, 28, W - 56, H - 56, 22); ctx.stroke();

      ctx.fillStyle = pal.ink; ctx.font = '800 44px "Inter Tight Variable", sans-serif';
      ctx.fillText(zh ? (state.ed === 'zh' ? '华语 AI 圈 30 人阵营图鉴' : '全球 AI 圈 30 人阵营图鉴') : (state.ed === 'zh' ? 'Chinese AI 30 · Archetype Tiers' : 'Global AI 30 · Archetype Tiers'), 68, 98);
      ctx.textAlign = 'right'; ctx.fillStyle = pal.ink2; ctx.font = '600 22px "JetBrains Mono", monospace';
      ctx.fillText(`Blink-4B (v0.1.0) · ${pct1(ed.meta.blink_in_majority_all6)} vs Gemini & Jev · $0`, W - 68, 94);
      ctx.textAlign = 'left';

      const imgs = new Map();
      await Promise.all(ed.kols.map(async k => imgs.set(k.handle, await loadImage(k.avatar))));

      let ry = 144;
      const rowH = 294;
      ARCHETYPES.forEach(arch => {
        const members = ed.kols.filter(k => archMap.get(k.handle).archetype.id === arch.id)
          .sort((a, b) => archMap.get(b.handle).scores[arch.id] - archMap.get(a.handle).scores[arch.id]);
        ctx.fillStyle = pal.surface; drawRR(ctx, 68, ry, W - 136, rowH - 18, 16); ctx.fill();
        ctx.strokeStyle = pal.line; ctx.stroke();

        ctx.fillStyle = arch.color + '20'; drawRR(ctx, 84, ry + 18, 240, rowH - 54, 12); ctx.fill();
        ctx.fillStyle = arch.color; ctx.font = '800 26px "Inter Tight Variable", sans-serif';
        ctx.fillText(zh ? arch.zh : arch.en, 104, ry + 78);
        ctx.fillStyle = pal.ink2; ctx.font = '500 18px sans-serif';
        wrapLines(ctx, zh ? arch.descZh : arch.descEn, 200, 3).forEach((l, i) => ctx.fillText(l, 104, ry + 116 + i * 28));
        ctx.fillStyle = pal.ink3; ctx.font = '700 18px "JetBrains Mono", monospace';
        ctx.fillText(`${members.length} KOLs`, 104, ry + rowH - 56);

        const cols = Math.max(5, Math.ceil(members.length / 2));
        const sx = 348, cw = (W - 68 - sx - 18) / cols;
        members.forEach((k, idx) => {
          const c = idx % cols, r = Math.floor(idx / cols);
          const cx = sx + c * cw, cy = ry + 20 + r * 124;
          ctx.fillStyle = pal.poster; drawRR(ctx, cx, cy, cw - 12, 110, 12); ctx.fill();
          ctx.strokeStyle = pal.line; ctx.stroke();
          drawAv(ctx, imgs.get(k.handle), cx + 40, cy + 55, 26, arch.color, k.label);
          ctx.fillStyle = pal.ink; ctx.font = '700 20px sans-serif';
          ctx.fillText(k.label.slice(0, 8), cx + 76, cy + 48);
          const laneDimKey = arch.id === 'eng' ? 'engineering' : arch.id === 'prod' ? 'product' : arch.id === 'play' ? 'actionable' : (getSig(k, 'visual', state.eng) >= getSig(k, 'frontier', state.eng) ? 'visual' : 'frontier');
          const d = DIMS.find(x => x.key === laneDimKey);
          ctx.fillStyle = pal.ink2; ctx.font = '600 16px "JetBrains Mono", monospace';
          ctx.fillText(`${zh ? d.shortZh : d.shortEn} ${pct(getSig(k, d.key, state.eng))}`, cx + 76, cy + 78);
        });
        ry += rowH;
      });

      ctx.fillStyle = pal.ink3; ctx.font = '600 22px "JetBrains Mono", monospace';
      ctx.fillText(`//■ BLINK.BLOOD v0.1.0 · ${ed.meta.n_kols} KOLs · ${ed.meta.n_tweets} posts · $0 local offline`, 68, H - 56);
      ctx.textAlign = 'right'; ctx.fillStyle = pal.ink;
      ctx.fillText(`Curated by @${AUTHOR_HANDLE}  ·  ${SITE_SHORT}`, W - 68, H - 56);
      ctx.textAlign = 'left';
      return;
    }

    if (kind === 'map') {
      const W = 2400, H = 1350;
      canvas.width = W; canvas.height = H;
      ctx.fillStyle = pal.poster; ctx.fillRect(0, 0, W, H);
      ctx.strokeStyle = pal.line; ctx.lineWidth = 2; drawRR(ctx, 28, 28, W - 56, H - 56, 22); ctx.stroke();

      ctx.fillStyle = pal.ink; ctx.font = '800 44px "Inter Tight Variable", sans-serif';
      ctx.fillText(zh ? (state.ed === 'zh' ? '华语 AI 圈 30 人四象限图谱' : '全球 AI 圈 30 人四象限图谱') : '30 AI Builders · Quadrant Atlas', 68, 100);
      ctx.textAlign = 'right'; ctx.fillStyle = pal.ink2; ctx.font = '600 23px "JetBrains Mono", monospace';
      ctx.fillText(`Blink-4B (v0.1.0) · ${pct1(ed.meta.blink_in_majority_all6)} majority · $0 · by @${AUTHOR_HANDLE}`, W - 68, 96);
      ctx.textAlign = 'left';

      const mx = 68, my = 148, mw = 1520, mh = 1070;
      ctx.fillStyle = pal.surface; drawRR(ctx, mx, my, mw, mh, 18); ctx.fill();
      ctx.strokeStyle = pal.line; ctx.stroke();
      ctx.setLineDash([8, 8]); ctx.beginPath();
      ctx.moveTo(mx + mw / 2, my + 24); ctx.lineTo(mx + mw / 2, my + mh - 24);
      ctx.moveTo(mx + 24, my + mh / 2); ctx.lineTo(mx + mw - 24, my + mh / 2);
      ctx.stroke(); ctx.setLineDash([]);

      const qL = zh ? ['前沿雷达 × 视觉', '产品造物 × 商业', '深度洞察 × 讨论', '硬核工程 × 干货'] : ['Frontier × Visual', 'Product × Shipping', 'Insight × Chatter', 'Systems × Playbooks'];
      ctx.fillStyle = pal.ink3; ctx.font = '700 22px "JetBrains Mono", monospace';
      ctx.fillText(qL[0], mx + 28, my + 44);
      ctx.textAlign = 'right'; ctx.fillText(qL[1], mx + mw - 28, my + 44);
      ctx.textAlign = 'left'; ctx.fillText(qL[2], mx + 28, my + mh - 24);
      ctx.textAlign = 'right'; ctx.fillText(qL[3], mx + mw - 28, my + mh - 24);
      ctx.textAlign = 'left';

      const nodes = computeMapLayout(ed.kols, state.eng, mw, mh, 94, 86);
      const imgs = await Promise.all(nodes.map(n => loadImage(n.kol.avatar)));
      nodes.forEach((n, i) => {
        const arch = archMap.get(n.handle).archetype;
        const sel = n.handle === kolA.handle;
        drawAv(ctx, imgs[i], mx + n.x, my + n.y, sel ? 34 : 26, sel ? pal.crimson : arch.color, n.kol.label);
        ctx.fillStyle = sel ? pal.crimson : pal.ink;
        ctx.font = (sel ? '700 20px' : '600 17px') + ' sans-serif';
        ctx.textAlign = 'center';
        ctx.fillText(n.kol.label, mx + n.x, my + n.y + (sel ? 54 : 44));
      });
      ctx.textAlign = 'left';

      const rx = mx + mw + 36, ry = my, rw = W - 68 - rx;
      ctx.fillStyle = pal.surface; drawRR(ctx, rx, ry, rw, mh, 18); ctx.fill();
      ctx.strokeStyle = pal.line; ctx.stroke();
      const sImg = await loadImage(kolA.avatar);
      drawAv(ctx, sImg, rx + 76, ry + 84, 44, pal.crimson, kolA.label);
      ctx.fillStyle = pal.ink; ctx.font = '800 36px "Inter Tight Variable", sans-serif';
      ctx.fillText(kolA.label, rx + 140, ry + 78);
      ctx.fillStyle = pal.ink2; ctx.font = '500 21px "JetBrains Mono", monospace';
      ctx.fillText(`@${kolA.handle} · ${fmtFollowers(kolA.followers, state.lang)}`, rx + 140, ry + 114);

      let by = ry + 206;
      DIMS.forEach(d => {
        const vb = getSig(kolA, d.key, 'b'), vg = getSig(kolA, d.key, 'g'), vj = getSig(kolA, d.key, 'j');
        ctx.fillStyle = pal.ink; ctx.font = '600 22px sans-serif'; ctx.fillText(zh ? d.zh : d.en, rx + 36, by);
        ctx.textAlign = 'right'; ctx.fillStyle = pal.crimson; ctx.font = '700 22px "JetBrains Mono", monospace';
        ctx.fillText(pct(vb), rx + rw - 36, by); ctx.textAlign = 'left';
        ctx.fillStyle = pal.poster; drawRR(ctx, rx + 36, by + 14, rw - 72, 14, 7); ctx.fill();
        ctx.fillStyle = pal.crimson; drawRR(ctx, rx + 36, by + 14, Math.max(8, (rw - 72) * vb), 14, 7); ctx.fill();
        ctx.fillStyle = pal.blue; ctx.beginPath(); ctx.arc(rx + 36 + (rw - 72) * vg, by + 21, 6, 0, Math.PI * 2); ctx.fill();
        ctx.fillStyle = pal.amber; ctx.beginPath(); ctx.arc(rx + 36 + (rw - 72) * vj, by + 21, 5, 0, Math.PI * 2); ctx.fill();
        by += 86;
      });
      const tw = getBestTweet(ed, kolA.handle);
      if (tw) {
        ctx.fillStyle = pal.ink2; ctx.font = '500 21px sans-serif';
        wrapLines(ctx, '“' + tw.tx + '”', rw - 72, 5).forEach((l, i) => ctx.fillText(l, rx + 36, by + 34 + i * 34));
      }
      ctx.fillStyle = pal.ink3; ctx.font = '600 22px "JetBrains Mono", monospace';
      ctx.fillText(`//■ BLINK.BLOOD v0.1.0 · ${ed.meta.n_kols} KOLs · ${ed.meta.n_tweets} posts · $0 local offline`, 68, H - 56);
      ctx.textAlign = 'right'; ctx.fillStyle = pal.ink;
      ctx.fillText(`Curated by @${AUTHOR_HANDLE}  ·  ${SITE_SHORT}`, W - 68, H - 56);
      ctx.textAlign = 'left';
      return;
    }

    if (kind === 'solo') {
      const W = 1080, H = 1350;
      canvas.width = W; canvas.height = H;
      ctx.fillStyle = pal.poster; ctx.fillRect(0, 0, W, H);
      ctx.strokeStyle = pal.line; ctx.lineWidth = 2; drawRR(ctx, 28, 28, W - 56, H - 56, 24); ctx.stroke();

      const imgA = await loadImage(kolA.avatar);
      const arch = archMap.get(kolA.handle).archetype;
      ctx.fillStyle = pal.ink3; ctx.font = '600 22px "JetBrains Mono", monospace';
      ctx.fillText(`//■ BLINK.BLOOD · ${state.ed.toUpperCase()} #${String(kolA.rank).padStart(2, '0')} / 30`, 72, 92);

      const badgeText = zh ? arch.zh : arch.en;
      ctx.font = '700 22px sans-serif'; const bw = ctx.measureText(badgeText).width + 36;
      ctx.fillStyle = arch.color + '24'; drawRR(ctx, W - 72 - bw, 62, bw, 44, 22); ctx.fill();
      ctx.fillStyle = arch.color; ctx.fillText(badgeText, W - 72 - bw + 18, 91);

      drawAv(ctx, imgA, 148, 224, 72, arch.color, kolA.label);
      ctx.fillStyle = pal.ink; ctx.font = '800 50px "Inter Tight Variable", sans-serif'; ctx.fillText(kolA.label, 250, 212);
      ctx.fillStyle = pal.ink2; ctx.font = '500 25px "JetBrains Mono", monospace';
      ctx.fillText(`@${kolA.handle} · ${fmtFollowers(kolA.followers, state.lang)} · ${kolA.n_tweets} ${zh ? '帖' : 'posts'}`, 250, 256);
      ctx.fillStyle = pal.ink3; ctx.font = '500 23px sans-serif'; ctx.fillText(kolA.note || '', 250, 294);
      ctx.strokeStyle = pal.line; ctx.beginPath(); ctx.moveTo(72, 344); ctx.lineTo(W - 72, 344); ctx.stroke();

      ctx.fillStyle = pal.ink; ctx.font = '700 24px sans-serif';
      ctx.fillText(zh ? '五维内容指纹（Blink-4B 实条 vs Gemini / Jev）' : '5-Axis Content DNA (Blink-4B vs Cloud)', 72, 398);

      let y = 456;
      DIMS.forEach(d => {
        const vb = getSig(kolA, d.key, 'b'), vg = getSig(kolA, d.key, 'g'), vj = getSig(kolA, d.key, 'j');
        ctx.fillStyle = pal.ink; ctx.font = '600 24px sans-serif'; ctx.fillText(zh ? d.zh : d.en, 72, y);
        ctx.textAlign = 'right'; ctx.fillStyle = pal.crimson; ctx.font = '700 24px "JetBrains Mono", monospace';
        ctx.fillText(pct(vb), W - 72, y); ctx.textAlign = 'left';
        ctx.fillStyle = pal.surface; drawRR(ctx, 72, y + 18, W - 144, 16, 8); ctx.fill();
        ctx.fillStyle = pal.crimson; drawRR(ctx, 72, y + 18, Math.max(10, (W - 144) * vb), 16, 8); ctx.fill();
        ctx.fillStyle = pal.blue; ctx.beginPath(); ctx.arc(72 + (W - 144) * vg, y + 26, 7, 0, Math.PI * 2); ctx.fill();
        ctx.fillStyle = pal.amber; ctx.beginPath(); ctx.arc(72 + (W - 144) * vj, y + 26, 6, 0, Math.PI * 2); ctx.fill();
        y += 88;
      });

      const ay = 918;
      ctx.fillStyle = pal.surface; drawRR(ctx, 72, ay, W - 144, 128, 16); ctx.fill();
      [[zh ? 'Blink ↔ Jev' : 'Blink ↔ Jev', pct1(kolA.agreement.bj_all6), pal.crimson],
       [zh ? 'Blink ↔ Gemini' : 'Blink ↔ Gemini', pct1(kolA.agreement.bg_all6), pal.blue],
       [zh ? '三引擎全票' : 'Unanimous', pct1(kolA.agreement.unanimous_all6), pal.sage]].forEach((t, i) => {
        const cx = 72 + ((W - 144) / 3) * (i + 0.5);
        ctx.textAlign = 'center'; ctx.fillStyle = t[2]; ctx.font = '800 40px "JetBrains Mono", monospace'; ctx.fillText(t[1], cx, ay + 64);
        ctx.fillStyle = pal.ink2; ctx.font = '500 20px sans-serif'; ctx.fillText(t[0], cx, ay + 102);
      });
      ctx.textAlign = 'left';

      const tw = getBestTweet(ed, kolA.handle);
      if (tw) {
        ctx.fillStyle = pal.ink2; ctx.font = '500 23px sans-serif';
        wrapLines(ctx, '“' + tw.tx + '”', W - 168, 3).forEach((l, i) => ctx.fillText(l, 84, 1110 + i * 36));
      }
      ctx.strokeStyle = pal.line; ctx.beginPath(); ctx.moveTo(72, H - 106); ctx.lineTo(W - 72, H - 106); ctx.stroke();
      ctx.fillStyle = pal.ink; ctx.font = '700 21px "JetBrains Mono", monospace';
      ctx.fillText('BLINK-4B (v0.1.0) · $0 OFFLINE', 72, H - 60);
      ctx.textAlign = 'right'; ctx.fillStyle = pal.ink2;
      ctx.fillText(`by @${AUTHOR_HANDLE} · ${SITE_SHORT}`, W - 72, H - 60);
      ctx.textAlign = 'left';
      return;
    }

    // PK
    const W = 1920, H = 1200;
    canvas.width = W; canvas.height = H;
    ctx.fillStyle = pal.poster; ctx.fillRect(0, 0, W, H);
    ctx.strokeStyle = pal.line; ctx.lineWidth = 2; drawRR(ctx, 28, 28, W - 56, H - 56, 24); ctx.stroke();
    const [imgA, imgB] = await Promise.all([loadImage(kolA.avatar), loadImage(kolB.avatar)]);

    ctx.fillStyle = pal.ink3; ctx.font = '600 23px "JetBrains Mono", monospace';
    ctx.fillText('//■ BLINK.BLOOD · HEAD-TO-HEAD DNA PK', 72, 90);
    ctx.textAlign = 'right'; ctx.fillText(`Blink-4B (v0.1.0) · $0 OFFLINE · by @${AUTHOR_HANDLE}`, W - 72, 90);
    ctx.textAlign = 'left';

    drawAv(ctx, imgA, 162, 224, 68, pal.crimson, kolA.label);
    ctx.fillStyle = pal.ink; ctx.font = '800 44px "Inter Tight Variable", sans-serif'; ctx.fillText(kolA.label, 256, 214);
    ctx.fillStyle = pal.crimson; ctx.font = '600 24px "JetBrains Mono", monospace';
    ctx.fillText(`@${kolA.handle} · ${fmtFollowers(kolA.followers, state.lang)}`, 256, 254);

    drawAv(ctx, imgB, W - 162, 224, 68, pal.blue, kolB.label);
    ctx.textAlign = 'right'; ctx.fillStyle = pal.ink; ctx.font = '800 44px "Inter Tight Variable", sans-serif';
    ctx.fillText(kolB.label, W - 256, 214);
    ctx.fillStyle = pal.blue; ctx.font = '600 24px "JetBrains Mono", monospace';
    ctx.fillText(`@${kolB.handle} · ${fmtFollowers(kolB.followers, state.lang)}`, W - 256, 254);

    ctx.textAlign = 'center'; ctx.fillStyle = pal.ink3; ctx.font = '800 36px "JetBrains Mono", monospace';
    ctx.fillText('VS', W / 2, 232);

    let y = 390; const mid = W / 2, barW = 620;
    DIMS.forEach(d => {
      const va = getSig(kolA, d.key, state.eng), vb = getSig(kolB, d.key, state.eng);
      ctx.textAlign = 'center'; ctx.fillStyle = pal.ink; ctx.font = '700 24px sans-serif';
      ctx.fillText(zh ? d.zh : d.en, mid, y);
      ctx.fillStyle = pal.surface;
      drawRR(ctx, mid - 120 - barW, y - 22, barW, 28, 8); ctx.fill();
      drawRR(ctx, mid + 120, y - 22, barW, 28, 8); ctx.fill();
      ctx.fillStyle = pal.crimson; drawRR(ctx, mid - 120 - Math.max(8, barW * va), y - 22, Math.max(8, barW * va), 28, 8); ctx.fill();
      ctx.fillStyle = pal.blue; drawRR(ctx, mid + 120, y - 22, Math.max(8, barW * vb), 28, 8); ctx.fill();
      ctx.font = '700 24px "JetBrains Mono", monospace';
      ctx.textAlign = 'right'; ctx.fillStyle = pal.crimson; ctx.fillText(pct(va), mid - 134 - barW, y + 1);
      ctx.textAlign = 'left'; ctx.fillStyle = pal.blue; ctx.fillText(pct(vb), mid + 134 + barW, y + 1);
      y += 126;
    });

    ctx.strokeStyle = pal.line; ctx.beginPath(); ctx.moveTo(72, H - 104); ctx.lineTo(W - 72, H - 104); ctx.stroke();
    ctx.textAlign = 'left'; ctx.fillStyle = pal.ink2; ctx.font = '600 22px "JetBrains Mono", monospace';
    ctx.fillText(`${SITE_SHORT} · ${ed.meta.n_kols} KOLs · ${ed.meta.n_tweets} posts · ${pct1(ed.meta.blink_in_majority_all6)}`, 72, H - 58);
    ctx.textAlign = 'right'; ctx.fillStyle = pal.ink;
    ctx.fillText(`Curated by @${AUTHOR_HANDLE}`, W - 72, H - 58);
    ctx.textAlign = 'left';
  }

  function renderShareChrome() {
    const zh = state.lang === 'zh';
    const ed = curEd();
    const kolA = ed.kols.find(k => k.handle === state.selA) || ed.kols[0];
    const kolB = ed.kols.find(k => k.handle === state.selB) || ed.kols[1];

    document.getElementById('shareModalTitle').innerHTML = ico('share') + '<span>' + (zh ? '分享高清海报' : 'Share Poster Studio') + '</span>';
    document.getElementById('closeShareBtn').innerHTML = ico('close');

    const kBtns = document.querySelectorAll('#shareKindSeg .seg-item');
    const labels = zh ? ['阵营图鉴', '四象限图', '人物 DNA 卡', '双人 PK'] : ['Tiers', 'Quadrant', 'DNA Card', '1v1 PK'];
    kBtns.forEach((b, i) => {
      b.textContent = labels[i];
      b.classList.toggle('active', b.dataset.kind === state.shareKind);
    });
    const tBtns = document.querySelectorAll('#shareThemeSeg .seg-item');
    tBtns[0].innerHTML = ico('moon') + '<span>' + (zh ? '曜石黑' : 'Dark') + '</span>';
    tBtns[1].innerHTML = ico('sun') + '<span>' + (zh ? '典藏纸' : 'Paper') + '</span>';
    tBtns.forEach(b => b.classList.toggle('active', b.dataset.stheme === state.shareTheme));

    document.getElementById('downloadPngBtn').innerHTML = ico('download') + '<span>' + (zh ? '下载 2× 高清 PNG' : 'Download 2× PNG') + '</span>';
    document.getElementById('copyImgBtn').innerHTML = ico('copy') + '<span>' + (zh ? '复制图片' : 'Copy image') + '</span>';
    document.getElementById('copyLinkBtn').innerHTML = ico('link') + '<span>' + (zh ? '复制直达链接' : 'Copy link') + '</span>';
    document.getElementById('postXBtn').innerHTML = ico('x') + '<span>' + (zh ? '发到 X' : 'Post on X') + '</span>';

    const shareUrl = window.location.href;
    const tweetText = state.shareKind === 'pk'
      ? (zh ? `本地 4B 零成本跑出的 AI KOL 画像 PK：@${kolA.handle} vs @${kolB.handle}，93.2% 多数一致追平云端 Jev/Gemini（by @${AUTHOR_HANDLE}）` : `Local offline Blink-4B DNA PK: @${kolA.handle} vs @${kolB.handle} (by @${AUTHOR_HANDLE})`)
      : (zh ? `用本地离线 4B 小模型 blink.blood 盲测 60 位 AI 圈 KOL（1,566 条推文），$0 跑出 93.2% 云端一致率（by @${AUTHOR_HANDLE}）` : `60 AI Builders Atlas scored 100% offline by Blink-4B vs Gemini & Jev at $0 (by @${AUTHOR_HANDLE})`);
    document.getElementById('postXBtn').href = 'https://x.com/intent/tweet?text=' + encodeURIComponent(tweetText) + '&url=' + encodeURIComponent(shareUrl);

    requestAnimationFrame(syncAllThumbs);
    renderShareCanvas();
  }

  function openShare(kind) {
    state.shareKind = kind || (state.view === 'tiers' ? 'tiers' : state.view === 'map' ? 'map' : state.studioMode);
    state.shareTheme = state.theme;
    state.shareOpen = true;
    document.getElementById('shareBackdrop').classList.add('open');
    renderShareChrome();
  }
  function closeShare() {
    state.shareOpen = false;
    document.getElementById('shareBackdrop').classList.remove('open');
  }

  function renderActiveView(flipTiers) {
    syncUrl();
    if (state.view === 'tiers') renderTiers(flipTiers);
    else if (state.view === 'map') renderMap();
    else renderStudio();
  }

  /* ── Events ── */
  document.getElementById('viewSeg').addEventListener('click', e => {
    const b = e.target.closest('.seg-item');
    if (!b || b.dataset.view === state.view) return;
    state.view = b.dataset.view;
    renderChrome();
    renderActiveView(false);
  });

  document.getElementById('edSeg').addEventListener('click', e => {
    const b = e.target.closest('.seg-item');
    if (!b || b.dataset.ed === state.ed) return;
    state.ed = b.dataset.ed;
    state.selA = null; state.selB = null;
    renderChrome();
    renderActiveView(false);
  });

  document.getElementById('engSeg').addEventListener('click', e => {
    const b = e.target.closest('.seg-item');
    if (!b || b.dataset.eng === state.eng) return;
    state.eng = b.dataset.eng;
    renderChrome();
    renderActiveView(true);
  });

  document.getElementById('langBtn').addEventListener('click', () => {
    state.lang = state.lang === 'zh' ? 'en' : 'zh';
    renderChrome();
    renderActiveView(false);
    if (state.shareOpen) renderShareChrome();
  });

  document.getElementById('themeBtn').addEventListener('click', () => {
    state.theme = state.theme === 'dark' ? 'light' : 'dark';
    renderChrome();
  });

  document.getElementById('openShareBtn').addEventListener('click', () => openShare());
  document.getElementById('closeShareBtn').addEventListener('click', closeShare);
  document.getElementById('shareBackdrop').addEventListener('click', e => {
    if (e.target.id === 'shareBackdrop') closeShare();
  });

  document.getElementById('shareKindSeg').addEventListener('click', e => {
    const b = e.target.closest('.seg-item');
    if (!b) return;
    state.shareKind = b.dataset.kind;
    renderShareChrome();
  });
  document.getElementById('shareThemeSeg').addEventListener('click', e => {
    const b = e.target.closest('.seg-item');
    if (!b) return;
    state.shareTheme = b.dataset.stheme;
    renderShareChrome();
  });

  document.getElementById('downloadPngBtn').addEventListener('click', () => {
    const c = document.getElementById('shareCanvas');
    const a = document.createElement('a');
    a.download = `blink-kol-${state.shareKind}-${state.ed}.png`;
    a.href = c.toDataURL('image/png');
    a.click();
    showToast(state.lang === 'zh' ? '已下载 2× 高清 PNG 海报' : 'Downloaded 2× PNG poster');
  });

  document.getElementById('copyImgBtn').addEventListener('click', () => {
    const c = document.getElementById('shareCanvas');
    c.toBlob(async blob => {
      try {
        if (navigator.clipboard && window.ClipboardItem && blob) {
          await navigator.clipboard.write([new ClipboardItem({ 'image/png': blob })]);
          showToast(state.lang === 'zh' ? '图片已复制，可直接粘贴到 X / 微信' : 'Image copied to clipboard');
          return;
        }
      } catch (_) {}
      document.getElementById('downloadPngBtn').click();
    }, 'image/png');
  });

  document.getElementById('copyLinkBtn').addEventListener('click', async () => {
    try {
      await navigator.clipboard.writeText(window.location.href);
      showToast(state.lang === 'zh' ? '已复制当前视图直达链接' : 'Deep link copied');
    } catch (_) {
      showToast(window.location.href);
    }
  });

  // Tiers chip click
  document.getElementById('lanes').addEventListener('click', e => {
    const chip = e.target.closest('.kol-chip');
    if (!chip) return;
    state.selA = chip.dataset.handle;
    document.querySelectorAll('#lanes .kol-chip').forEach(c => c.classList.toggle('selected', c.dataset.handle === state.selA));
    renderProofDock();
    syncUrl();
  });

  // Jump buttons inside proof dock / map dossier
  document.addEventListener('click', e => {
    const btn = e.target.closest('[data-jump]');
    if (!btn) return;
    const act = btn.dataset.jump;
    if (act === 'solo') {
      state.view = 'studio'; state.studioMode = 'solo';
      renderChrome(); renderActiveView(false);
    } else if (act === 'pk') {
      state.view = 'studio'; state.studioMode = 'pk';
      renderChrome(); renderActiveView(false);
    } else if (act === 'share-solo') {
      openShare('solo');
    } else if (act === 'share-map') {
      openShare('map');
    }
  });

  // Map events: hovering updates live dossier; clicking avatar/name opens X natively while keeping dossier synced
  document.getElementById('driftBtn').addEventListener('click', () => {
    state.drift = !state.drift;
    renderMap();
  });
  const nodesLayer = document.getElementById('nodesLayer');
  nodesLayer.addEventListener('click', e => {
    const n = e.target.closest('.map-node');
    if (!n) return;
    const h = n.dataset.handle;
    if (state.selA !== h) {
      state.selA = h;
      renderMap();
      syncUrl();
    }
  });
  nodesLayer.addEventListener('pointerover', e => {
    const n = e.target.closest('.map-node');
    if (!n || state.hoveredMap === n.dataset.handle) return;
    state.hoveredMap = n.dataset.handle;
    if (e.pointerType === 'mouse' && state.selA !== n.dataset.handle) {
      state.selA = n.dataset.handle;
    }
    renderMap();
  });
  nodesLayer.addEventListener('pointerleave', () => {
    if (!state.hoveredMap) return;
    state.hoveredMap = null;
    renderMap();
  });

  // Studio events
  document.getElementById('studioModeBtn').addEventListener('click', () => {
    state.studioMode = state.studioMode === 'pk' ? 'solo' : 'pk';
    renderStudio(); syncUrl();
  });
  document.getElementById('studioShareBtn').addEventListener('click', () => openShare(state.studioMode));
  document.getElementById('pkPresets').addEventListener('click', e => {
    const b = e.target.closest('[data-pka]');
    if (!b) return;
    state.studioMode = 'pk'; state.selA = b.dataset.pka; state.selB = b.dataset.pkb;
    renderStudio(); syncUrl();
  });
  document.getElementById('dimPills').addEventListener('click', e => {
    const b = e.target.closest('[data-dim]');
    if (!b) return;
    state.dimFilter = b.dataset.dim;
    renderStudio();
  });
  document.getElementById('searchInput').addEventListener('input', e => {
    state.query = e.target.value;
    renderStudio();
  });
  document.getElementById('rosterGrid').addEventListener('click', e => {
    const card = e.target.closest('.r-card');
    if (!card) return;
    const h = card.dataset.handle;
    if (state.studioMode === 'solo') state.selA = h;
    else {
      if (h === state.selA || h === state.selB) return;
      if (state.nextSlot === 'A') { state.selA = h; state.nextSlot = 'B'; }
      else { state.selB = h; state.nextSlot = 'A'; }
    }
    renderStudio(); syncUrl();
  });

  // Keyboard shortcuts
  document.addEventListener('keydown', e => {
    if (e.target && (e.target.tagName === 'INPUT' || e.target.tagName === 'TEXTAREA')) return;
    if (e.key === 'Escape' && state.shareOpen) { closeShare(); return; }
    if (e.metaKey || e.ctrlKey || e.altKey) return;
    if (e.key === '1') { state.view = 'tiers'; renderChrome(); renderActiveView(false); }
    else if (e.key === '2') { state.view = 'map'; renderChrome(); renderActiveView(false); }
    else if (e.key === '3') { state.view = 'studio'; renderChrome(); renderActiveView(false); }
    else if (e.key.toLowerCase() === 's') { openShare(); }
    else if (e.key === 'ArrowRight' || e.key === 'ArrowLeft') {
      const ed = curEd();
      const idx = Math.max(0, ed.kols.findIndex(k => k.handle === state.selA));
      const next = (idx + (e.key === 'ArrowRight' ? 1 : -1) + ed.kols.length) % ed.kols.length;
      state.selA = ed.kols[next].handle;
      renderActiveView(false);
    }
  });

  window.addEventListener('resize', () => {
    syncAllThumbs(true);
    if (state.view === 'map') {
      const prev = allowTween;
      allowTween = false;
      renderMap();
      allowTween = prev;
    }
  });

  if (document.fonts && document.fonts.ready) {
    document.fonts.ready.then(() => syncAllThumbs(true));
  }

  renderChrome();
  renderActiveView(false);
  syncAllThumbs(true);
  allowTween = true;
  if (qs.get('share') === '1') openShare();
})();
