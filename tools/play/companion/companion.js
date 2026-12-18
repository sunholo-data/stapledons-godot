/* Stapledon's Voyage companion panel (D-195, loop-lab §4.3).
 *
 * The game (sim/tools/loop_play.ail, make play MEDIA=osc) writes a private escape sequence,
 * ESC ] 7690 ; <json> BEL, for each picture and sound cue (sim/loop/media.ail). This script, spliced
 * into ttyd 1.7.7's own page (build.sh), registers an OSC handler on ttyd's terminal (window.term)
 * and shows the picture or plays the cue. Files are fetched by their sha256 name from the media
 * route: ?media=<url>, ttyd's `-t mediaUrl=<url>`, or ./media/ on the same origin.
 *
 *   {"v":1,"kind":"picture","key":…,"name":…,"caption":…,"label":…,"src":"<sha256>.web.jpg"}
 *     with "views":[{"view":"True"|"Model",key,caption,label,src},…] when the picture has more than
 *     one (the rogue hole: the telescope's True view and the ship's model): a tap or click on the
 *     picture switches, a chip in its corner says which is showing, and the choice is remembered
 *   {"v":1,"kind":"view","rung":2,"world":…,"name":…,"caption":…,"label":…,"star":{name,teff_k,class,
 *    rgb_linear,distance_ly},"scope":{aperture_m,lambda_um,lambda_over_d_mas,iwa_mas,iwa_lambda_um,iwa_scales},
 *    "planet":{disc_mas,separation_mas,separation_au,basis,contrast,clears},"features":[{id,label,band,seen}],
 *    "certainty":…,"snr":…,"lens_looks":[…],"life":…,"minds":…,"light":{left_year,age_years,now_year}}
 *     the world in focus as the ship's 10 m telescope shows it (view bank rung 2, sim/loop/scope.ail):
 *     drawn here from those numbers alone (no image file); {"v":1,"kind":"view","rung":0} when nothing
 *     is in focus, and the docked picture comes back
 *   {"v":1,"kind":"cue","cue":…,"key":…,"label":…,"loop":bool,"srcs":["<sha256>.wav",…],
 *    "score":[[ms, src index, cents, gain %],…]}
 *
 * Sound starts only after the first tap or key (browsers allow no sound before), and the sound
 * button mutes it; both are remembered. The tap bar under the terminal (below) types keys as a
 * keyboard would, through ttyd's own input path; the terminal itself is ttyd's, unchanged.
 */
(function () {
  'use strict';
  var OSC = 7690;
  // What the page did, for a test harness and the console: "got picture …", "played arrival", …
  var log = window.stapledonMediaLog = [];
  function note(t) { log.push(t); if (log.length > 200) log.shift(); }

  function load(k, d) { try { var v = localStorage.getItem('stapledon.' + k); return v === null ? d : JSON.parse(v); } catch (e) { return d; } }
  function save(k, v) { try { localStorage.setItem('stapledon.' + k, JSON.stringify(v)); } catch (e) { /* private mode */ } }

  // ------------------------------------------------------------------ the panel
  var panel = document.createElement('aside');
  panel.id = 'sv-panel';
  panel.innerHTML =
    '<div id="sv-bar">' +
      '<button id="sv-thumbbtn" title="Picture"><img id="sv-thumb" alt=""></button>' +
      '<div id="sv-what"><div id="sv-name">Stapledon’s Voyage</div><div id="sv-sub">pictures and sound appear here</div></div>' +
      '<button id="sv-sound" title="Sound"></button>' +
      '<button id="sv-fold" title="Hide or show the picture">‹</button>' +
    '</div>' +
    '<figure id="sv-figure">' +
      '<div id="sv-frame"><div id="sv-empty">A world’s picture appears here when the ship arrives in orbit.</div><img id="sv-img" alt="">' +
        '<canvas id="sv-scope" width="720" height="720" aria-label="the 10 m telescope’s view"></canvas>' +
        '<div id="sv-chip"></div><div id="sv-switch"></div></div>' +
      '<figcaption id="sv-cap"></figcaption><div id="sv-spec"></div><div id="sv-label"></div>' +
    '</figure>' +
    '<div id="sv-cue"><span id="sv-hum" title="the spire’s hum"></span><span id="sv-cuelabel"></span><span id="sv-dots"></span></div>';
  document.body.appendChild(panel);
  var $ = function (id) { return document.getElementById(id); };
  var narrow = function () { return window.matchMedia('(orientation: portrait)').matches; };

  function refit() { window.dispatchEvent(new Event('resize')); }
  function refocus() { if (window.term && window.term.focus) window.term.focus(); }

  var folded = load('folded', false);
  function applyFold() {
    panel.classList.toggle('sv-folded', folded);
    $('sv-fold').textContent = folded ? '›' : '‹';
    refit();
  }
  $('sv-fold').addEventListener('click', function () { folded = !folded; save('folded', folded); applyFold(); refocus(); });
  function toggleOpen() {
    if (narrow()) panel.classList.toggle('sv-open');
    else { folded = !folded; save('folded', folded); applyFold(); }
    panel.classList.remove('sv-new');
    refocus();
  }
  $('sv-thumbbtn').addEventListener('click', toggleOpen);
  $('sv-figure').addEventListener('click', function () { if (narrow()) { panel.classList.remove('sv-open'); refocus(); } });

  // ------------------------------------------------------------------ where the files are
  function mediaBase() {
    var q = new URLSearchParams(location.search).get('media');
    var t = window.term && window.term.options ? window.term.options.mediaUrl : undefined;
    var b = q || (typeof t === 'string' && t) || 'media/';
    return b.charAt(b.length - 1) === '/' ? b : b + '/';
  }
  function okName(s) { return typeof s === 'string' && /^[0-9a-f]{64}\.(web\.jpg|wav)$/.test(s); }

  // ------------------------------------------------------------------ pictures
  var newTimer = null;
  var subText = 'pictures and sound appear here';
  // The views of the picture shown (the hole: True, then the ship's Model), and the one showing.
  var views = [], viewAt = 0;
  var pictureName = '';
  var CHIP = { True: 'TRUE · the 10 m telescope', Model: 'MODEL · the ship’s model' };
  var SWITCH = { True: 'tap: the telescope’s view', Model: 'tap: the ship’s sharper model' };
  function showPicture(m, fresh) {
    if (!okName(m.src)) return;
    views = Array.isArray(m.views) ? m.views.filter(function (v) { return v && okName(v.src) && typeof v.view === 'string'; }) : [];
    if (views.length < 2) views = [{ view: '', caption: m.caption, label: m.label, src: m.src }];
    var want = load('pictureView', '');
    viewAt = 0;
    views.forEach(function (v, i) { if (v.view === want) viewAt = i; });
    if (fresh) focusing(m.name || 'the world');
    pictureName = m.name || 'A world';
    if (scope) { views.forEach(function (v) { var pre = new Image(); pre.src = mediaBase() + v.src; }); save('picture', m); return; }
    $('sv-name').textContent = pictureName;
    showView(fresh);
    // The other views load now, so a tap switches at once.
    views.forEach(function (v, i) { if (i !== viewAt) { var pre = new Image(); pre.src = mediaBase() + v.src; } });
    save('picture', m);
    if (fresh) {
      panel.classList.add('sv-new');
      clearTimeout(newTimer);
      newTimer = setTimeout(function () { panel.classList.remove('sv-new'); }, 8000);
    }
  }
  // One view: never drawn larger than its own pixels (max-width is its natural size), smoothly scaled down.
  function showView(fresh) {
    var v = views[viewAt];
    if (pictureName) $('sv-name').textContent = pictureName;
    var url = mediaBase() + v.src;
    var img = $('sv-img');
    var many = views.length > 1;
    if (fresh) img.classList.remove('sv-shown');
    img.onload = function () {
      img.style.maxWidth = img.naturalWidth + 'px'; img.style.maxHeight = img.naturalHeight + 'px';
      img.classList.add('sv-shown'); $('sv-empty').style.display = 'none'; focusing(''); $('sv-sub').textContent = subText;
    };
    img.onerror = function () { focusing(''); $('sv-empty').textContent = 'The picture could not be fetched from ' + mediaBase(); $('sv-empty').style.display = 'flex'; };
    img.src = url;
    img.alt = ($('sv-name').textContent || '') + (many ? ' (' + v.view + ')' : '');
    $('sv-thumb').src = url;
    subText = v.caption || '';
    $('sv-sub').textContent = subText;
    $('sv-cap').textContent = v.caption || '';
    $('sv-label').textContent = v.label || '';
    $('sv-frame').classList.toggle('sv-views', many);
    $('sv-frame').classList.toggle('sv-model', many && v.view === 'Model');
    $('sv-chip').textContent = many ? (CHIP[v.view] || v.view) : '';
    var next = views[(viewAt + 1) % views.length];
    $('sv-switch').textContent = many ? (SWITCH[next.view] || 'tap: ' + next.view) : '';
    if (many) note('view ' + v.view);
  }
  function switchView(e) {
    if (scope || views.length < 2) return;
    e.stopPropagation();
    viewAt = (viewAt + 1) % views.length;
    save('pictureView', views[viewAt].view);
    showView(false);
    refocus();
  }
  $('sv-frame').addEventListener('click', switchView);
  window.stapledonSwitchView = function () { switchView({ stopPropagation: function () {} }); }; // for tests

  // ------------------------------------------------------------------ the telescope (view bank rung 2)
  // Mark, 2026-12-17: "when we are examing stars/planets, can we swap from the image of where we are
  // docked? e.g. if we are looking through telescope at barnards, we see what we would see". The game
  // sends the world in focus as numbers (sim/loop/scope.ail); this draws them and computes no physics
  // of its own: the star's diffraction pattern is drawn on an axis in units of the game's λ/D (its
  // shape, [2 J1(x)/x]², is the picture of a point through a round mirror), the coronagraph's edge at
  // the game's IWA, the planet as a point at the game's separation. The first dark ring falls at 1.22
  // λ/D (13.8 mas at 0.55 µm); when sunholo/observe 0.9.0 (OB-218, LL-4) is pinned the game will send
  // that ring and the resolution-element count itself.
  var scope = null, lastScope = '';
  // J1, the Bessel function of the first kind (Numerical Recipes' rational approximations).
  function j1(x) {
    var ax = Math.abs(x), y, a1, a2;
    if (ax < 8) {
      y = x * x;
      a1 = x * (72362614232.0 + y * (-7895059235.0 + y * (242396853.1 + y * (-2972611.439 + y * (15704.48260 + y * (-30.16036606))))));
      a2 = 144725228442.0 + y * (2300535178.0 + y * (18583304.74 + y * (99447.43394 + y * (376.9991397 + y))));
      return a1 / a2;
    }
    var z = 8 / ax, xx = ax - 2.356194491;
    y = z * z;
    a1 = 1.0 + y * (0.183105e-2 + y * (-0.3516396496e-4 + y * (0.2457520174e-5 + y * (-0.240337019e-6))));
    a2 = 0.04687499995 + y * (-0.2002690873e-3 + y * (0.8449199096e-5 + y * (-0.88228987e-6 + y * 0.105787412e-6)));
    var r = Math.sqrt(0.636619772 / ax) * (Math.cos(xx) * a1 - z * Math.sin(xx) * a2);
    return x < 0 ? -r : r;
  }
  function airy(u) { var x = Math.PI * u; if (x < 1e-6) return 1; var a = 2 * j1(x) / x; return a * a; } // u in λ/D
  function enc(c) { c = Math.max(0, Math.min(1, c)); return c <= 0.0031308 ? 12.92 * c : 1.055 * Math.pow(c, 1 / 2.4) - 0.055; } // sRGB transfer
  function num(x, d) { return (typeof x === 'number' && isFinite(x)) ? x.toLocaleString('en-GB', { minimumFractionDigits: d, maximumFractionDigits: d }) : '?'; }
  function mas(x) { return x >= 100 ? num(x, 0) + ' mas' : x >= 1 ? num(x, 1) + ' mas' : num(x, 3) + ' mas'; }
  function yearText(y) { return (y < 0 ? '−' : '') + num(Math.abs(y), 1); }
  function sci(x) { if (!(x > 0)) return '?'; var e = Math.floor(Math.log10(x)); return num(x / Math.pow(10, e), 1) + ' × 10' + String(e).replace('-', '⁻').replace(/\d/g, function (d) { return '⁰¹²³⁴⁵⁶⁷⁸⁹'[d]; }); }

  // The field and the star's light, drawn into a 720-pixel square (CSS scales it).
  function drawScope(m) {
    var cv = $('sv-scope'), ctx = cv.getContext('2d'), N = cv.width, c = N / 2;
    var sc = m.scope || {}, pl = m.planet || {}, st = m.star || {};
    var ld = sc.lambda_over_d_mas, iwa = sc.iwa_mas, sep = pl.separation_mas;
    var half = Math.max(iwa * 1.7, (typeof sep === 'number' && pl.clears) ? sep * 1.3 : 0, ld * 6);
    var px = c / half; // pixels per mas
    var rgb = Array.isArray(st.rgb_linear) ? st.rgb_linear : [1, 1, 1];
    function starImage(x0, y0, w, pxPerMas) {
      var img = ctx.createImageData(w, w), d = img.data;
      for (var j = 0; j < w; j++) for (var i = 0; i < w; i++) {
        var r = Math.hypot(i + 0.5 - w / 2, j + 0.5 - w / 2) / pxPerMas / ld; // in λ/D
        var I = airy(r);
        var v = Math.max(0, Math.min(1, (Math.log10(Math.max(I, 1e-12)) + 3.4) / 3.4)); // log stretch over 3.4 decades: the first rings show
        v = v * v;
        var k = (j * w + i) * 4;
        d[k] = 255 * enc(rgb[0] * v); d[k + 1] = 255 * enc(rgb[1] * v); d[k + 2] = 255 * enc(rgb[2] * v); d[k + 3] = 255;
      }
      ctx.putImageData(img, x0, y0);
    }
    ctx.fillStyle = '#000'; ctx.fillRect(0, 0, N, N);
    starImage(0, 0, N, px);
    ctx.font = '600 21px -apple-system, BlinkMacSystemFont, "Segoe UI", system-ui, sans-serif';
    ctx.textBaseline = 'middle';
    function label(t, x, y, col, align) { ctx.textAlign = align || 'left'; ctx.lineWidth = 5; ctx.strokeStyle = 'rgba(0,0,0,.85)'; ctx.strokeText(t, x, y); ctx.fillStyle = col; ctx.fillText(t, x, y); }
    // the coronagraph's edge
    ctx.save(); ctx.setLineDash([10, 8]); ctx.lineWidth = 2; ctx.strokeStyle = 'rgba(242, 212, 138, .75)';
    ctx.beginPath(); ctx.arc(c, c, iwa * px, 0, 2 * Math.PI); ctx.stroke(); ctx.restore();
    var dotShown = typeof sep === 'number' && pl.clears;
    if (iwa * px > 70) label('coronagraph edge ' + mas(iwa), c, dotShown ? c + iwa * px + 18 : c - iwa * px - 16, '#f2d48a', 'center');
    else { ctx.strokeStyle = 'rgba(242, 212, 138, .6)'; ctx.lineWidth = 1.5; ctx.beginPath(); ctx.moveTo(c - iwa * px * 0.75, c + iwa * px * 0.75); ctx.lineTo(c - 70, c + 70); ctx.stroke();
      label('coronagraph edge ' + mas(iwa), c - 76, c + 80, '#f2d48a', 'right'); }
    // the planet: a point at its separation, or why there is none
    var ang = -Math.PI / 5; // position angle: the orbit's phase is not in the records; drawn at quadrature, up and right
    if (typeof sep === 'number') {
      ctx.save(); ctx.setLineDash([3, 9]); ctx.lineWidth = 1.5; ctx.strokeStyle = 'rgba(159, 179, 200, .55)';
      ctx.beginPath(); ctx.arc(c, c, sep * px, 0, 2 * Math.PI); ctx.stroke(); ctx.restore();
    }
    if (typeof sep === 'number' && pl.clears) {
      var x = c + sep * px * Math.cos(ang), y = c + sep * px * Math.sin(ang);
      ctx.fillStyle = '#e7ecf2'; ctx.beginPath(); ctx.arc(x, y, 3.2, 0, 2 * Math.PI); ctx.fill();
      ctx.strokeStyle = 'rgba(231,236,242,.6)'; ctx.lineWidth = 1.5; ctx.beginPath(); ctx.arc(x, y, 13, 0, 2 * Math.PI); ctx.stroke();
      label('the planet · ' + mas(sep), x + (x > c + c * 0.45 ? -20 : 20), y - 26, '#e7ecf2', x > c + c * 0.45 ? 'right' : 'left');
    } else {
      var msg = pl.basis === 'records' ? 'outside the edge: its spectrum was read' : (typeof sep === 'number' ? 'too close to its star to separate' : 'separation not in the records');
      label(msg, c, N - 132, pl.basis === 'records' ? '#e7ecf2' : '#aab4c0', 'center');
      if (pl.basis === 'records') label('how far out is not recorded', c, N - 104, '#8d98a6', 'center');
    }
    // the scale, in λ/D
    var unit = ld, n = 1;
    [1, 2, 5, 10, 20, 50, 100, 200, 500].some(function (k) { n = k; return k * unit * px >= N * 0.16; });
    var len = n * unit * px, bx = 26, by = N - 30;
    ctx.fillStyle = '#c9d1db'; ctx.fillRect(bx, by, len, 3); ctx.fillRect(bx, by - 7, 2, 17); ctx.fillRect(bx + len - 2, by - 7, 2, 17);
    label(n + ' λ/D = ' + mas(n * unit), bx, by - 22, '#c9d1db');
    // the star's core, magnified, when the field is too wide to show its rings
    if (half / ld > 12) {
      var w = Math.round(N * 0.3), x0 = N - w - 16, y0 = N - w - 16, k = w / 2 / (ld * 4);
      starImage(x0, y0, w, k);
      ctx.strokeStyle = '#3a4552'; ctx.lineWidth = 2; ctx.strokeRect(x0, y0, w, w);
      label('the star, ±4 λ/D', x0 + w / 2, y0 - 16, '#8d98a6', 'center');
    }
  }

  function specHtml(m) {
    var sure = m.certainty === 'strong' ? 1 : m.certainty === 'hint' ? 0.55 : 0.2;
    var bars = (m.features || []).map(function (f) {
      var h = f.seen ? Math.round(sure * 100) : 0;
      return '<div class="sv-feat' + (f.seen ? ' sv-seen' : '') + '" title="' + esc(f.label + ' · ' + f.band + (f.seen ? ' · recorded' : ' · not recorded')) + '">' +
        '<div class="sv-barbox"><div class="sv-barfill" style="height:' + h + '%"></div></div>' +
        '<div class="sv-flabel">' + esc(f.label) + '</div><div class="sv-fband">' + esc(f.seen ? f.band : 'not recorded') + '</div></div>';
    }).join('');
    var looks = (m.lens_looks || []).map(function (l) { return esc(l.lens) + ' (Earth yr ' + yearText(l.earth_year) + ', S/N ' + num(l.snr, 1) + ')'; });
    var rec = 'the records: ' + esc(m.certainty === 'strong' ? 'strong' : m.certainty === 'hint' ? 'a hint' : 'nothing sure') +
      (typeof m.snr === 'number' ? ' · S/N ' + num(m.snr, 1) + ' (its strongest record)' : '') + (looks.length ? ' · lens looks: ' + looks.join(', ') : '');
    function pc(x) { x = x || 0; return x < 0.01 ? '&lt;1' : x > 0.99 ? '&gt;99' : num(100 * x, 0); }
    var odds = '<span class="sv-odds sv-life">life ' + pc(m.life) + ' %</span><span class="sv-odds sv-minds">minds ' + pc(m.minds) + ' %</span>';
    var src = '<div class="sv-src">life and minds: the ship’s estimate from these records and the light’s age, not what is there</div>';
    return '<div class="sv-spechead">THE SPECTRUM ' + odds + '</div><div class="sv-bars">' + bars + '</div><div class="sv-rec">' + rec + '</div>' + src;
  }

  function physicsLine(m) {
    var sc = m.scope || {}, pl = m.planet || {}, st = m.star || {}, li = m.light || {};
    var parts = [
      esc(st.name || '') + ' · ' + num(st.teff_k, 0) + ' K · ' + num(st.distance_ly, 2) + ' ly',
      'λ/D ' + mas(sc.lambda_over_d_mas) + ' at ' + num(sc.lambda_um, 2) + ' µm, ' + num(sc.aperture_m, 0) + ' m',
      'coronagraph edge ' + num(sc.iwa_scales, 1) + ' λ/D at ' + num(sc.iwa_lambda_um, 2) + ' µm = ' + mas(sc.iwa_mas),
      'planet disc ' + mas(pl.disc_mas)
    ];
    if (typeof pl.separation_mas === 'number') parts.push('expected separation ' + mas(pl.separation_mas) + ' (' + num(pl.separation_au, 3) + ' AU, if it gets Earth’s sunlight)');
    if (typeof pl.contrast === 'number' && pl.clears) parts.push('the dot is drawn far brighter than it is: ' + sci(pl.contrast) + ' of its star');
    parts.push('the star’s rings drawn on a log scale');
    parts.push('light ' + num(li.age_years, 1) + ' years old');
    return parts.join(' · ');
  }

  function showScope(m, data) {
    lastScope = data;
    if (m.rung !== 2) { hideScope(); return; }
    var fresh = !scope || scope.world !== m.world;
    scope = m;
    focusing('');
    $('sv-frame').classList.add('sv-scoping');
    $('sv-frame').classList.remove('sv-views', 'sv-model');
    $('sv-empty').style.display = 'none';
    drawScope(m);
    $('sv-name').textContent = m.name || 'a world';
    subText = 'through the 10 m telescope · light left Earth year ' + yearText((m.light || {}).left_year);
    $('sv-sub').textContent = subText;
    $('sv-chip').textContent = m.label || 'TRUE · the 10 m telescope';
    $('sv-switch').textContent = '';
    $('sv-cap').textContent = m.caption || '';
    $('sv-spec').innerHTML = specHtml(m);
    $('sv-label').textContent = physicsLine(m);
    try { $('sv-thumb').src = $('sv-scope').toDataURL('image/png'); } catch (e) { /* no canvas export */ }
    if (fresh) note('scope ' + (m.name || m.world));
  }

  function hideScope() {
    if (!scope) return;
    scope = null;
    $('sv-frame').classList.remove('sv-scoping');
    $('sv-spec').innerHTML = '';
    note('scope off');
    if (views.length) { showView(false); return; }
    $('sv-name').textContent = 'Stapledon’s Voyage';
    $('sv-thumb').removeAttribute('src');
    subText = 'pictures and sound appear here';
    $('sv-sub').textContent = subText;
    $('sv-cap').textContent = ''; $('sv-label').textContent = ''; $('sv-chip').textContent = '';
    $('sv-empty').style.display = 'flex';
  }

  // ------------------------------------------------------------------ sound
  var muted = load('muted', false);
  var actx = null, master = null, unlocked = false;
  var buffers = {};
  var ambient = null; // { key, source, gain }
  var pendingAmbient = load('ambient', null);

  function ensureContext() {
    if (actx) return actx;
    var AC = window.AudioContext || window.webkitAudioContext;
    if (!AC) return null;
    actx = new AC();
    master = actx.createGain();
    master.gain.value = muted ? 0 : 1;
    master.connect(actx.destination);
    return actx;
  }
  function soundButton() {
    var b = $('sv-sound');
    b.classList.toggle('sv-on', unlocked && !muted);
    b.classList.toggle('sv-wait', !unlocked && !muted);
    b.textContent = muted ? '🔇 sound off' : (unlocked ? '🔊 sound on' : '🔈 tap for sound');
    var p = $('sv-padsound');
    if (p) { p.textContent = muted ? '🔇' : '🔊'; p.classList.toggle('sv-on', unlocked && !muted); p.title = muted ? 'sound is off: tap to turn it on' : 'sound is on: tap to mute'; }
  }
  function unlock() {
    if (unlocked || muted) return;
    var c = ensureContext();
    if (!c) return;
    if (c.resume) c.resume();
    // iOS opens the output on a sound started inside the gesture: one silent sample.
    var s = c.createBufferSource();
    s.buffer = c.createBuffer(1, 1, 22050);
    s.connect(c.destination);
    s.start(0);
    unlocked = true;
    note('sound on');
    soundButton();
    if (pendingAmbient) { var a = pendingAmbient; pendingAmbient = null; playCue(a); }
  }
  ['pointerdown', 'touchend', 'keydown'].forEach(function (ev) { window.addEventListener(ev, unlock, true); });
  function toggleSound(e) {
    e.stopPropagation();
    muted = !muted;
    save('muted', muted);
    if (!muted) unlock();
    if (master) master.gain.setTargetAtTime(muted ? 0 : 1, actx.currentTime, 0.05);
    soundButton();
    refocus();
  }
  $('sv-sound').addEventListener('click', toggleSound);

  function buffer(src) {
    if (!buffers[src]) {
      buffers[src] = fetch(mediaBase() + src)
        .then(function (r) { if (!r.ok) throw new Error(r.status + ' ' + src); return r.arrayBuffer(); })
        .then(function (a) { return new Promise(function (ok, bad) { actx.decodeAudioData(a, ok, bad); }); })
        .catch(function (e) { delete buffers[src]; throw e; });
    }
    return buffers[src];
  }

  var cueTimer = null;
  function showCue(m) {
    $('sv-cuelabel').textContent = '♪ ' + (m.label || m.cue);
    var dots = $('sv-dots');
    dots.innerHTML = '';
    var notes = m.score || [];
    if (notes.length > 1) {
      notes.forEach(function (n) {
        var d = document.createElement('span');
        d.className = 'sv-dot';
        dots.appendChild(d);
        setTimeout(function () { d.classList.add('sv-lit'); setTimeout(function () { d.classList.remove('sv-lit'); }, 220); }, n[0]);
      });
    }
    if (narrow()) {
      $('sv-sub').textContent = '♪ ' + (m.label || m.cue);
      clearTimeout(cueTimer);
      cueTimer = setTimeout(function () { $('sv-sub').textContent = subText; }, 5000);
    }
  }

  function playCue(m) {
    if (!Array.isArray(m.srcs) || !m.srcs.every(okName) || !Array.isArray(m.score)) return;
    if (m.loop) {
      save('ambient', m);
      panel.classList.add('sv-humming');
      if (!unlocked) { pendingAmbient = m; return; }
      if (ambient && ambient.key === m.key) return;
    } else {
      if (!unlocked) { note('silent ' + m.cue + ' (no tap yet)'); return; } // no sound before the first tap; a missed cue is not played late
      showCue(m);
    }
    Promise.all(m.srcs.map(buffer)).then(function (bufs) {
      var t0 = actx.currentTime + 0.05;
      if (m.loop) {
        if (ambient) { try { ambient.source.stop(); } catch (e) { /* already stopped */ } }
        var n = m.score[0];
        var s = actx.createBufferSource();
        s.buffer = bufs[n[1]];
        s.loop = true;
        s.playbackRate.value = Math.pow(2, n[2] / 1200);
        var g = actx.createGain();
        g.gain.setValueAtTime(0, t0);
        g.gain.linearRampToValueAtTime(n[3] / 100, t0 + 3);
        s.connect(g); g.connect(master);
        s.start(t0);
        ambient = { key: m.key, source: s, gain: g };
        note('played ' + m.cue + ' (loop)');
        return;
      }
      m.score.forEach(function (n) {
        var s = actx.createBufferSource();
        s.buffer = bufs[n[1]];
        s.playbackRate.value = Math.pow(2, n[2] / 1200);
        var g = actx.createGain();
        g.gain.value = n[3] / 100;
        s.connect(g); g.connect(master);
        s.start(t0 + n[0] / 1000);
      });
      note('played ' + m.cue + ' (' + m.score.length + ' notes)');
    }).catch(function (e) { console.warn('[stapledon] cue', m.cue, e); });
  }

  // ------------------------------------------------------------------ the tap bar (Mark, 2026-12-17)
  // "using keyboard is hard on mobile ... is it possible to make it clickable". With each frame the
  // game sends {"v":1,"kind":"bar","items":[{key,short,label,group}],"nav":[{key,label}],"page":n,
  // "pages":n,"finds":n}: the action bar's own items (screens.barItems, barNav), so the buttons are the footer.
  // A tap types exactly the keys a keyboard would, through xterm's own input path (term.input, which
  // ttyd sends to the game like a key press): the game cannot tell, and its run records the same keys.
  // Digits typed on the pad wait in a little buffer and go first, so 3 then "lens" types 3g.
  // A− and A+ change the terminal's font size, so the game gets more or fewer columns and rows.
  var GROUP = { GO: '#5fd7ff', LOOK: '#d7afff', REST: '#5fd787', LISTEN: '#d7af87', BUILD: '#87d787', ASK: '#afafff',
    DECIDE: '#ffd75f', SURVEY: '#5fd787', END: '#ff5f5f', CHART: '#e4e4e4', nav: '#6f7a87' };
  var ICON = { GO: '▶', LOOK: '◉', REST: '◷', LISTEN: '≈', BUILD: '▣', ASK: '✉', DECIDE: '◆', SURVEY: '⊙', END: '■', CHART: '▦', nav: '·' };
  var KEYS = { 'Enter': '\r', 'Esc': '\x1b', 'any key': ' ', '↑': '\x1b[A', '↓': '\x1b[B', '→': '\x1b[C', '←': '\x1b[D',
    'PgUp': '\x1b[5~', 'PgDn': '\x1b[6~' };
  var touch = window.matchMedia('(pointer: coarse)').matches;
  var sent = window.stapledonSent = []; // what the bar typed, for a test harness
  var buf = '';
  var lastBar = '';
  var pages = { page: 0, pages: 0 };

  var pad = document.createElement('div');
  pad.id = 'sv-pad';
  pad.innerHTML =
    '<div id="sv-acts"></div>' +
    '<div id="sv-keys">' +
      '<button data-k="PgUp" title="page up (PgUp)" id="sv-pgup">⇡</button><button data-k="PgDn" title="page down (PgDn)" id="sv-pgdn">⇣</button>' +
      '<span class="sv-gap"></span>' +
      '<button data-k="←" title="previous panel">←</button><button data-k="↑" title="previous star">↑</button>' +
      '<button data-k="↓" title="next star">↓</button><button data-k="→" title="next panel">→</button>' +
      '<span class="sv-gap"></span>' +
      '<button data-k="Enter" title="Enter">⏎</button><button data-k="Esc" title="Esc: the Bridge">Esc</button>' +
      '<span class="sv-gap"></span>' +
      '<button id="sv-padsound" title="sound">🔊</button>' +
      '<button id="sv-fsdown" class="sv-full" title="smaller text: more columns and rows">A−</button><button id="sv-fsup" class="sv-full" title="larger text">A+</button>' +
      '<span id="sv-buf" title="the number typed so far">#</span>' +
      '<button id="sv-min" title="fold the pad">▾</button>' +
    '</div>' +
    '<div id="sv-digits">' + '1234567890'.split('').map(function (d) { return '<button data-d="' + d + '">' + d + '</button>'; }).join('') +
      '<button data-d="⌫" title="clear the number">⌫</button></div>';
  document.body.appendChild(pad);

  // Buttons never take the keyboard's focus: on a laptop the terminal keeps it; on a phone no
  // on-screen keyboard opens.
  pad.addEventListener('mousedown', function (e) { if (e.target.closest('button')) e.preventDefault(); });

  function hit(b) { b.classList.add('sv-hit'); setTimeout(function () { b.classList.remove('sv-hit'); }, 150); }
  function showBuf() { $('sv-buf').textContent = buf === '' ? '#' : buf; }

  // Type keys one at a time, a little apart, as fingers on a keyboard would (a star's digits stay
  // inside the game's 600 ms window, so 1 then 2 is star 12).
  var queue = [], typing = false;
  function typeKeys(seq) {
    queue = queue.concat(seq);
    if (!typing) next();
  }
  function next() {
    var t = window.term;
    if (!queue.length || !t || !t.input) { typing = false; return; }
    typing = true;
    var k = queue.shift();
    t.input(k, true);
    sent.push(k); if (sent.length > 200) sent.shift();
    setTimeout(next, 70);
  }
  function keyBytes(k) { return Object.prototype.hasOwnProperty.call(KEYS, k) ? [KEYS[k]] : k.split(''); }
  function withBuf(seq) { var d = buf.split(''); buf = ''; showBuf(); return d.concat(seq); }
  function askNumber() { var b = $('sv-buf'); b.classList.remove('sv-ask'); void b.offsetWidth; b.classList.add('sv-ask'); }

  // An item's key as the player types it: "w", "Enter", or a range: "1-12" (a star's number: the
  // digits typed on the pad) and "1-12 g" (the number, then g).
  function press(key) {
    var r = /^(\d+)-(\d+)(?: (\S+))?$/.exec(key);
    if (r) {
      if (buf === '') { askNumber(); return; }
      typeKeys(withBuf(r[3] ? r[3].split('') : []));
      return;
    }
    var one = /^(\d+) (\S+)$/.exec(key);
    if (one) { buf = buf === '' ? one[1] : buf; typeKeys(withBuf(one[2].split(''))); return; }
    if (key === 'q' && !window.confirm('Quit the game?')) return;
    typeKeys(withBuf(keyBytes(key)));
  }

  pad.addEventListener('click', function (e) {
    var b = e.target.closest('button');
    if (!b) return;
    hit(b);
    if (b.dataset.d) {
      if (b.dataset.d === '⌫') buf = ''; else if (buf.length < 4) buf += b.dataset.d;
      showBuf();
    } else if (b.dataset.k) {
      // the pad's own keys: PgUp, PgDn and the arrows move about, and keep a typed number
      if (b.dataset.k === 'Enter' || b.dataset.k === 'Esc') typeKeys(withBuf(keyBytes(b.dataset.k)));
      else typeKeys(keyBytes(b.dataset.k));
    } else if (b.dataset.key !== undefined) press(b.dataset.key);
    if (!touch) refocus();
  });

  function esc(s) { return String(s).replace(/[&<>"]/g, function (c) { return { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' }[c]; }); }

  function drawBar(m) {
    var html = '', group = null;
    (m.items || []).forEach(function (it) {
      var g = it.group || 'nav';
      if (g !== group) { group = g; if (g !== 'nav') html += '<span class="sv-grp" style="color:' + (GROUP[g] || '#6f7a87') + '"><b>' + (ICON[g] || '·') + '</b>' + esc(g) + '</span>'; }
      html += '<button class="sv-act" style="--g:' + (GROUP[g] || GROUP.nav) + '" data-key="' + esc(it.key) + '" title="' + esc(it.label) + '">' +
        '<span class="sv-k">' + esc(it.key) + '</span>' + esc(it.short) + '</button>';
    });
    // FINDS beside the chart's keys (Mark, 2026-12-17: "I use m Chart a lot but still only ever see 12
    // desitnations?"): the game's k, which from any panel (and from the destinations) opens the chart
    // on every find the ship has; the count is the game's (bar "finds").
    (m.nav || []).forEach(function (n) {
      if (n.key !== 'k') return;
      html += '<span class="sv-grp" style="color:' + GROUP.CHART + '"><b>' + ICON.CHART + '</b>FINDS</span>' +
        '<button class="sv-act" style="--g:' + GROUP.CHART + '" data-key="k" title="the chart: every find the ship has">' +
        '<span class="sv-k">k</span>' + (m.finds ? 'all ' + esc(m.finds) : 'all finds') + '</button>';
    });
    // The moving-about keys the pad has no button for (note, quit, the watch tick); ↑↓, ←→ and Esc are on the pad.
    (m.nav || []).forEach(function (n) {
      if (n.key === 'k') return;
      if (/^[a-zA-Z?]$/.test(n.key)) html += '<button class="sv-nav" data-key="' + esc(n.key) + '" title="' + esc(n.label) + '">' + esc(n.key) + ' ' + esc(n.label) + '</button>';
    });
    $('sv-acts').innerHTML = html;
    pages = { page: m.page || 0, pages: m.pages || 0 };
    $('sv-pgdn').classList.toggle('sv-more', pages.page < pages.pages);
    $('sv-pgup').classList.toggle('sv-more', pages.page > 0);
    note('bar ' + (m.items || []).map(function (it) { return it.key; }).join(' '));
  }

  // The font size: A− fits more of a tall screen; remembered on this device.
  var fontSize = load('fontSize', null);
  function applyFont() {
    var t = window.term;
    if (!t || !t.options || fontSize === null || t.options.fontSize === fontSize) return;
    t.options.fontSize = fontSize;
    if (t.fit) t.fit(); else refit();
  }
  function stepFont(d) {
    var t = window.term;
    var now = fontSize !== null ? fontSize : (t && t.options ? t.options.fontSize : 15);
    fontSize = Math.max(7, Math.min(32, now + d));
    save('fontSize', fontSize);
    applyFont();
  }
  $('sv-fsdown').addEventListener('click', function () { stepFont(-1); });
  $('sv-fsup').addEventListener('click', function () { stepFont(1); });

  var mini = load('padFolded', false);
  function applyMini() { pad.classList.toggle('sv-min', mini); $('sv-min').textContent = mini ? '▴' : '▾'; refit(); }
  $('sv-min').addEventListener('click', function () { mini = !mini; save('padFolded', mini); applyMini(); });
  applyMini();
  // The pad grows and shrinks with the actions open: the terminal is fitted to what is left.
  var padH = 0;
  if (window.ResizeObserver) new ResizeObserver(function () { var h = pad.offsetHeight; if (h !== padH) { padH = h; refit(); } }).observe(pad);
  setInterval(applyFont, 500); // ttyd sets its own font size again on each reconnect

  // A page that joins a game already running (tmux reattached at the same size) gets no frame, so
  // no bar, until the game draws again. A resize is not a key: shrink the terminal a row and fit it
  // back, and the game redraws (and sends the bar, the hum and the picture again). At most 3 times.
  var nudges = 0, since = Date.now();
  setInterval(function () {
    var t = window.term;
    if (lastBar !== '' || nudges >= 3 || !t || !t.resize || Date.now() - since < 3000) return;
    nudges++; since = Date.now();
    note('nudge ' + nudges);
    t.resize(t.cols, Math.max(2, t.rows - 1));
    setTimeout(function () { if (t.fit) t.fit(); else refit(); }, 400);
  }, 1000);

  // ------------------------------------------------------------------ the game's messages
  function onMessage(data) {
    if (data === lastScope) return true; // the telescope view comes with every frame: draw it only when it changes
    var m;
    try { m = JSON.parse(data); } catch (e) { note('unreadable message (' + String(data).length + ' chars)'); return true; }
    if (!m || m.v !== 1) return true;
    if (m.kind === 'bar') { newGame(m.game); if (data !== lastBar) { lastBar = data; drawBar(m); focusing(m.waiting); } return true; }
    note('got ' + m.kind + ' ' + (m.cue || m.name || ''));
    if (m.kind === 'picture') { focusing(''); showPicture(m, true); }
    else if (m.kind === 'view') showScope(m, data);
    else if (m.kind === 'cue') playCue(m);
    return true;
  }
  // A new game (another run name in the bar) starts with no picture and no hum: the last game's
  // world and sound are not this one's. The first bar after a reload only records the name.
  var game = load('game', '');
  function newGame(g) {
    if (typeof g !== 'string' || g === '' || g === game) return;
    var had = game !== '';
    game = g;
    save('game', g);
    if (!had) return;
    note('new game ' + g);
    if (ambient) { try { ambient.source.stop(); } catch (e) { /* already stopped */ } ambient = null; }
    pendingAmbient = null;
    save('ambient', null);
    save('picture', null);
    panel.classList.remove('sv-humming', 'sv-new');
    var img = $('sv-img');
    img.classList.remove('sv-shown');
    img.removeAttribute('src');
    $('sv-thumb').removeAttribute('src');
    $('sv-empty').textContent = 'A world’s picture appears here when the ship arrives in orbit.';
    $('sv-empty').style.display = 'flex';
    $('sv-name').textContent = 'Stapledon’s Voyage';
    subText = 'a new voyage';
    $('sv-sub').textContent = subText;
    $('sv-cap').textContent = '';
    $('sv-label').textContent = '';
    views = []; viewAt = 0; pictureName = '';
    hideScope();
    $('sv-frame').classList.remove('sv-views', 'sv-model');
    $('sv-chip').textContent = '';
    $('sv-switch').textContent = '';
  }
  // While a world's picture is on its way (the game says which world), and while the picture itself
  // downloads, the frame shows the telescope focusing on it.
  function focusing(name) {
    var f = $('sv-focus');
    if (!f) {
      f = document.createElement('div');
      f.id = 'sv-focus';
      f.innerHTML = '<div class="sv-scope"></div><div id="sv-focus-text"></div>';
      $('sv-frame').appendChild(f);
    }
    if (typeof name === 'string' && name !== '') {
      $('sv-focus-text').textContent = 'focusing the telescope on ' + name + '…';
      f.classList.add('sv-on');
      panel.classList.add('sv-waiting');
      $('sv-sub').textContent = 'focusing the telescope on ' + name + '…';
    } else if (f.classList.contains('sv-on')) {
      f.classList.remove('sv-on');
      panel.classList.remove('sv-waiting');
      $('sv-sub').textContent = subText;
    }
  }
  window.stapledonMedia = onMessage; // for tests: window.stapledonMedia('{"v":1,…}')

  var hooked = null;
  function hook() {
    var t = window.term;
    if (t && t.parser && t !== hooked) {
      t.parser.registerOscHandler(OSC, onMessage);
      hooked = t;
      refit();
    }
  }
  setInterval(hook, 500);
  hook();

  // What this tab last showed comes back after a reload.
  // Not before ttyd's terminal exists: until then the picture server's address (term.options.mediaUrl)
  // is unknown and the fetch would go to media/ on the terminal's own port, and fail.
  var last = load('picture', null);
  var restoreTries = 0;
  (function restore() {
    if (!last) return;
    var t = window.term;
    if ((t && t.options && t.options.mediaUrl) || new URLSearchParams(location.search).get('media') || ++restoreTries > 40) { if (load('picture', null)) showPicture(last, false); return; }
    setTimeout(restore, 250);
  })();
  if (pendingAmbient) panel.classList.add('sv-humming');
  applyFold();
  soundButton();
  // ttyd fits the terminal on window resize; once more after the panel has laid out.
  setTimeout(refit, 300);
  window.addEventListener('orientationchange', function () { setTimeout(refit, 300); });
})();
