/* Stapledon's Voyage companion panel (D-195, loop-lab §4.3).
 *
 * The game (sim/tools/loop_play.ail, make play MEDIA=osc) writes a private escape sequence,
 * ESC ] 7690 ; <json> BEL, for each picture and sound cue (sim/loop/media.ail). This script, spliced
 * into ttyd 1.7.7's own page (build.sh), registers an OSC handler on ttyd's terminal (window.term)
 * and shows the picture or plays the cue. Files are fetched by their sha256 name from the media
 * route: ?media=<url>, ttyd's `-t mediaUrl=<url>`, or ./media/ on the same origin.
 *
 *   {"v":1,"kind":"picture","key":…,"name":…,"caption":…,"label":…,"src":"<sha256>.web.jpg"}
 *   {"v":1,"kind":"cue","cue":…,"key":…,"label":…,"loop":bool,"srcs":["<sha256>.wav",…],
 *    "score":[[ms, src index, cents, gain %],…]}
 *
 * Sound starts only after the first tap or key (browsers allow no sound before), and the sound
 * button mutes it; both are remembered. Nothing here talks back to the game: the terminal is
 * ttyd's, unchanged.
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
      '<div id="sv-frame"><div id="sv-empty">A world’s picture appears here when the ship arrives in orbit.</div><img id="sv-img" alt=""></div>' +
      '<figcaption id="sv-cap"></figcaption><div id="sv-label"></div>' +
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
  function showPicture(m, fresh) {
    if (!okName(m.src)) return;
    var url = mediaBase() + m.src;
    var img = $('sv-img');
    img.classList.remove('sv-shown');
    img.onload = function () { img.classList.add('sv-shown'); $('sv-empty').style.display = 'none'; };
    img.onerror = function () { $('sv-empty').textContent = 'The picture could not be fetched from ' + mediaBase(); $('sv-empty').style.display = 'flex'; };
    img.src = url;
    img.alt = m.name || '';
    $('sv-thumb').src = url;
    $('sv-name').textContent = m.name || 'A world';
    subText = m.caption || '';
    $('sv-sub').textContent = subText;
    $('sv-cap').textContent = m.caption || '';
    $('sv-label').textContent = m.label || '';
    save('picture', m);
    if (fresh) {
      panel.classList.add('sv-new');
      clearTimeout(newTimer);
      newTimer = setTimeout(function () { panel.classList.remove('sv-new'); }, 8000);
    }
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
    b.textContent = muted ? '♪ off' : (unlocked ? '♪ on' : '♪ tap to hear');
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
  $('sv-sound').addEventListener('click', function (e) {
    e.stopPropagation();
    muted = !muted;
    save('muted', muted);
    if (!muted) unlock();
    if (master) master.gain.setTargetAtTime(muted ? 0 : 1, actx.currentTime, 0.05);
    soundButton();
    refocus();
  });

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

  // ------------------------------------------------------------------ the game's messages
  function onMessage(data) {
    var m;
    try { m = JSON.parse(data); } catch (e) { note('unreadable message (' + String(data).length + ' chars)'); return true; }
    if (!m || m.v !== 1) return true;
    note('got ' + m.kind + ' ' + (m.cue || m.name || ''));
    if (m.kind === 'picture') showPicture(m, true);
    else if (m.kind === 'cue') playCue(m);
    return true;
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
  var last = load('picture', null);
  if (last) showPicture(last, false);
  if (pendingAmbient) panel.classList.add('sv-humming');
  applyFold();
  soundButton();
  // ttyd fits the terminal on window resize; once more after the panel has laid out.
  setTimeout(refit, 300);
  window.addEventListener('orientationchange', function () { setTimeout(refit, 300); });
})();
