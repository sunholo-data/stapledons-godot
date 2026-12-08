/* Stapledon's Voyage — "150-Year Campaign in 3 Minutes" Strategy Playtest Workbench.
   Strictly relative fetch URLs for Tailscale reverse-proxy compatibility.
   Consumes the real AILANG-generated strategy_playtest_pack.json. */

(() => {
  "use strict";

  const STATE_META = [
    { key: "sterile",       label: "Sterile",       color: "#4b5563" },
    { key: "microbial",     label: "Microbial",     color: "#3f7f86" },
    { key: "complex",       label: "Complex Bio",   color: "#5bb5a2" },
    { key: "pretech",       label: "Pre-Tech",      color: "#a8ddb0" },
    { key: "technological", label: "Technological", color: "#f2d180" },
    { key: "remnant",       label: "Remnant",       color: "#f2967e" },
    { key: "transcended",   label: "Transcended",   color: "#b794f4" },
    { key: "ecocide",       label: "Ecocide",       color: "#c56058" }
  ];

  const COMPUTE_DISCIPLINES = [
    {
      id: "signal_decryption",
      name: "Signal Decryption",
      effect: "+18% remote scan certainty & +10% contact/remnant yield on arrival",
      tag: "SCIENCE"
    },
    {
      id: "biosphere_yield",
      name: "Biosphere Yield",
      effect: "-12% leg mass overhead & +20% volatile mass harvest at stops",
      tag: "LOGISTICS"
    },
    {
      id: "cohort_mediation",
      name: "Cohort Mediation",
      effect: "+5 cohesion recovery per leg & halves Hard-Push century shock",
      tag: "CIVIC"
    },
    {
      id: "deep_sky_survey",
      name: "Deep-Sky Survey",
      effect: "Cuts Deep Remote Scan cost from 4 kg to 1.5 kg & boosts discovery odds",
      tag: "TELESCOPE"
    }
  ];

  const WATCH_POLICIES = [
    {
      id: "open_ark",
      name: "Open Generational Ark Charter",
      desc: "Supports thriving families and multi-cohort civic life. Strong cohesion and morale, heavier mass overhead.",
      cohesionPerLeg: +4,
      moralePerLeg: +4,
      massMult: 1.08
    },
    {
      id: "balanced_watch",
      name: "Staggered Archive Watch",
      desc: "Stapledon baseline compact: steady watch rotations keeping cohesion and mass discipline aligned.",
      cohesionPerLeg: +1,
      moralePerLeg: +1,
      massMult: 1.00
    },
    {
      id: "lean_sprint",
      name: "Lean Relativistic Sprint",
      desc: "Tight consumables and small watches built for Hard Push dashes. Saves reaction mass at cohesion strain.",
      cohesionPerLeg: -4,
      moralePerLeg: -2,
      massMult: 0.88
    }
  ];

  const EARTH_ERAS = [
    { yr: 0,   era: "AD 2124 · Sol Departure",      text: "Orbital mirrors lock onto the Higgs bubble wake. Sol Council transmits final charter checksums and family farewell packets." },
    { yr: 12,  era: "AD 2136 · Inner-Belt Relay",   text: "Earth's climate-stabilization compacts enter their second decade. Sol radio still carries live newsreels across a crisp 10-year lag." },
    { yr: 30,  era: "AD 2154 · Generation Shift",   text: "Your founders' siblings on Earth are greying. Sol universities publish competing models of your first arrival telemetry." },
    { yr: 55,  era: "AD 2179 · Protocol Drift",     text: "Earth's deep-space network switches to photonic burst coding; the Archive reconstructs cultural feeds with rising latency." },
    { yr: 85,  era: "AD 2209 · Century Threshold",  text: "Nearly a century since launch. To Earth's grandchildren, the ship is a half-legendary star-faring abbey drifting beyond the Local Cloud." },
    { yr: 115, era: "AD 2239 · Thinning Carrier",   text: "Carrier lock drops below 35%. Packets arrive as philosophical essays and historical anniversaries rather than direct replies." },
    { yr: 145, era: "AD 2269 · Deep Divergence",    text: "Earth and ship are now distinct branches of human time. Whatever you witness at the frontier will reach Sol centuries after you speak it." }
  ];

  let PACK = null;
  let STATE = null;

  // Deterministic PRNG (Mulberry32)
  function hashStr(str) {
    let h = 2166136261 >>> 0;
    for (let i = 0; i < str.length; i++) {
      h ^= str.charCodeAt(i);
      h = Math.imul(h, 16777619);
    }
    return h >>> 0;
  }

  function randUnit(seedStr) {
    let a = hashStr(seedStr) >>> 0;
    a |= 0;
    a = (a + 0x6D2B79F5) | 0;
    let t = Math.imul(a ^ (a >>> 15), 1 | a);
    t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  }

  function clamp(v, lo, hi) {
    return Math.max(lo, Math.min(hi, v));
  }

  function fmt(n, digits = 1) {
    return Number(n).toFixed(digits);
  }

  function pct(x) {
    const v = clamp(x, 0, 1) * 100;
    if (v > 0 && v < 0.05) return `${v.toFixed(3)}%`;
    if (v > 0 && v < 1.0) return `${v.toFixed(2)}%`;
    return `${v.toFixed(1)}%`;
  }

  function dist3(a, b) {
    const dx = a.x - b.x;
    const dy = a.y - b.y;
    const dz = a.z - b.z;
    return Math.sqrt(dx * dx + dy * dy + dz * dz);
  }

  function getPreset() {
    return PACK.presets.find((p) => p.id === STATE.presetId) || PACK.presets[2] || PACK.presets[0];
  }

  function getStar(id) {
    if (id === "sol") return PACK.origin;
    return PACK.stars.find((s) => s.id === id) || PACK.stars[0];
  }

  function getCurrentNode() {
    return getStar(STATE.currentStarId);
  }

  function getPolicy() {
    return WATCH_POLICIES.find((p) => p.id === STATE.watchPolicy) || WATCH_POLICIES[1];
  }

  function hasSlot(id) {
    return STATE.computeSlots.includes(id);
  }

  function slotCount(id) {
    return STATE.computeSlots.filter((s) => s === id).length;
  }

  // Real AILANG relativistic flight interpolation from precomputed burn_profiles.flight_table
  function computeLegPhysics(fromNode, toStar, profileId) {
    const d = dist3(fromNode, toStar);
    if (d <= 0.0001) {
      return {
        distance_ly: 0, ship_years: 0, earth_years: 0, mass_kg: 0,
        peak_beta: 0, one_minus_beta: 1, peak_gamma: 1
      };
    }
    if (fromNode.id === "sol" && toStar.from_sol && toStar.from_sol[profileId]) {
      return { ...toStar.from_sol[profileId] };
    }
    const profile = PACK.burn_profiles.find((p) => p.id === profileId) || PACK.burn_profiles[1];
    const tbl = profile.flight_table;
    if (d <= tbl[0].distance_ly) {
      const s = d / tbl[0].distance_ly;
      return {
        distance_ly: d,
        ship_years: tbl[0].ship_years * s,
        earth_years: tbl[0].earth_years * s,
        mass_kg: tbl[0].mass_kg * (0.4 + 0.6 * s),
        peak_beta: tbl[0].peak_beta,
        one_minus_beta: tbl[0].one_minus_beta,
        peak_gamma: tbl[0].peak_gamma
      };
    }
    for (let i = 0; i < tbl.length - 1; i++) {
      const a = tbl[i];
      const b = tbl[i + 1];
      if (d >= a.distance_ly && d <= b.distance_ly) {
        const t = (d - a.distance_ly) / (b.distance_ly - a.distance_ly);
        const lerp = (u, v) => u + (v - u) * t;
        return {
          distance_ly: d,
          ship_years: lerp(a.ship_years, b.ship_years),
          earth_years: lerp(a.earth_years, b.earth_years),
          mass_kg: lerp(a.mass_kg, b.mass_kg),
          peak_beta: lerp(a.peak_beta, b.peak_beta),
          one_minus_beta: lerp(a.one_minus_beta, b.one_minus_beta),
          peak_gamma: lerp(a.peak_gamma, b.peak_gamma)
        };
      }
    }
    const last = tbl[tbl.length - 1];
    const prev = tbl[tbl.length - 2];
    const slope = (k) => (last[k] - prev[k]) / (last.distance_ly - prev.distance_ly);
    const extra = d - last.distance_ly;
    return {
      distance_ly: d,
      ship_years: last.ship_years + slope("ship_years") * extra,
      earth_years: last.earth_years + slope("earth_years") * extra,
      mass_kg: last.mass_kg + slope("mass_kg") * extra,
      peak_beta: last.peak_beta,
      one_minus_beta: last.one_minus_beta,
      peak_gamma: last.peak_gamma
    };
  }

  function effectiveMassCost(rawMassKg) {
    const pol = getPolicy();
    const bioDiscount = Math.pow(0.88, slotCount("biosphere_yield"));
    return rawMassKg * pol.massMult * bioDiscount;
  }

  // Exact linear belief propagation using AILANG-precomputed propagateExact basis columns
  function beliefObjToVec(b) {
    return STATE_META.map((m) => b[m.key] || 0);
  }

  function vecToBeliefObj(v) {
    const sum = v.reduce((a, x) => a + Math.max(0, x), 0) || 1;
    const out = {};
    STATE_META.forEach((m, i) => { out[m.key] = Math.max(0, v[i]) / sum; });
    return out;
  }

  function applyBasisMatrix(bVec, cols) {
    const out = new Array(8).fill(0);
    for (let i = 0; i < 8; i++) {
      const wi = bVec[i];
      const col = cols[i];
      for (let j = 0; j < 8; j++) out[j] += wi * col[j];
    }
    return out;
  }

  function propagateBelief(beliefObj, dtYears) {
    const preset = getPreset();
    const mats = preset.propagation_matrix;
    if (!mats || mats.length === 0 || dtYears <= 0) return { ...beliefObj };
    const bVec = beliefObjToVec(beliefObj);
    if (dtYears <= mats[0].dt_years) {
      const t = dtYears / mats[0].dt_years;
      const v1 = applyBasisMatrix(bVec, mats[0].columns);
      return vecToBeliefObj(bVec.map((x, i) => x + (v1[i] - x) * t));
    }
    for (let k = 0; k < mats.length - 1; k++) {
      const a = mats[k];
      const b = mats[k + 1];
      if (dtYears >= a.dt_years && dtYears <= b.dt_years) {
        const t = (dtYears - a.dt_years) / (b.dt_years - a.dt_years);
        const va = applyBasisMatrix(bVec, a.columns);
        const vb = applyBasisMatrix(bVec, b.columns);
        return vecToBeliefObj(va.map((x, i) => x + (vb[i] - x) * t));
      }
    }
    const last = mats[mats.length - 1];
    return vecToBeliefObj(applyBasisMatrix(bVec, last.columns));
  }

  function currentStarBelief(star) {
    const block = star.presets[STATE.presetId] || star.presets.stapledon;
    const scanned = !!STATE.scannedStars[star.id];
    const base = scanned ? block.after_deep_scan : block.at_last_light;
    const boost = STATE.signalBoosts[star.id] || 0;
    if (boost <= 0) return { ...base };
    // Shift small mass from sterile/microbial toward complex/tech when extra decryption/survey evidence accrued
    const out = { ...base };
    const shift = Math.min(boost, (out.sterile || 0) * 0.6);
    out.sterile = Math.max(0, (out.sterile || 0) - shift);
    out.complex = (out.complex || 0) + shift * 0.45;
    out.technological = (out.technological || 0) + shift * 0.35;
    out.remnant = (out.remnant || 0) + shift * 0.20;
    return vecToBeliefObj(beliefObjToVec(out));
  }

  function pLife(b) {
    return (b.microbial || 0) + (b.complex || 0) + (b.pretech || 0) + (b.technological || 0);
  }

  function pMind(b) {
    return (b.pretech || 0) + (b.technological || 0);
  }

  function pRemnant(b) {
    return (b.remnant || 0) + (b.transcended || 0) + (b.ecocide || 0);
  }

  function initCampaign(presetId = "stapledon", seed = null) {
    const newSeed = seed !== null ? seed : Math.floor(1000 + Math.random() * 8999);
    const prevTuning = STATE ? STATE.tuning : {
      startingMassKg: Math.round(PACK.physics.campaign_starting_mass_kg || 110),
      targetEarthYears: Math.round(PACK.physics.campaign_target_earth_years || 150),
      dilemmaCadence: 1,
      harvestMult: 1.0
    };
    const prevNotes = STATE ? STATE.notes : "";

    STATE = {
      presetId,
      seed: newSeed,
      activeScreen: "map",
      mapFilter: "all",
      mapPlane: "XY",
      ledgerSort: "distance",
      currentStarId: "sol",
      selectedStarId: "tau-ceti",
      selectedProfileId: "cruise",
      leg: 0,
      maxLegs: 8,
      earthYears: 0.0,
      shipYears: 0.0,
      massKg: prevTuning.startingMassKg,
      cohesion: 84,
      morale: 86,
      archiveIntegrity: 96,
      watchPolicy: "balanced_watch",
      computeSlots: ["signal_decryption", "biosphere_yield"],
      activeHold: null,
      overridesCount: 0,
      visited: {},
      scannedStars: {},
      signalBoosts: {},
      route: [{ id: "sol", name: "Sol", leg: 0, profile: "origin" }],
      discoveries: [],
      dilemmasUsed: [],
      dilemmaLog: [],
      feedLog: [
        {
          earthYear: 2124,
          kind: "earth",
          title: "Sol Departure Charter Ratified",
          text: "Higgs-bubble drive cleared for open navigation. 25 reachable star systems within 50 ly loaded into the Strategy Deck."
        }
      ],
      history: [
        { leg: 0, star: "Sol", earthYears: 0, shipYears: 0, massKg: prevTuning.startingMassKg, cohesion: 84, morale: 86, archive: 96 }
      ],
      concluded: false,
      tuning: { ...prevTuning },
      notes: prevNotes
    };

    renderAll();
    showToast(`New ${getPreset().name} campaign (seed #${newSeed}) ready at Sol.`);
  }

  // ---------- Toast ----------
  let toastTimer = null;
  function showToast(msg) {
    const el = document.getElementById("toast");
    el.textContent = msg;
    el.classList.remove("hidden");
    clearTimeout(toastTimer);
    toastTimer = setTimeout(() => el.classList.add("hidden"), 3200);
  }

  // ---------- Screen Switching (0 ms) ----------
  function switchScreen(screenId) {
    STATE.activeScreen = screenId;
    document.querySelectorAll(".screen").forEach((s) => {
      s.classList.toggle("active", s.dataset.screen === screenId);
    });
    document.querySelectorAll(".dock-btn").forEach((b) => {
      b.classList.toggle("active", b.dataset.screen === screenId);
    });
    renderActiveScreen();
  }

  // ---------- Actions ----------
  function runDeepScan(starId) {
    const star = getStar(starId);
    if (!star || star.id === "sol") return;
    if (STATE.scannedStars[star.id]) {
      showToast(`${star.name} already has a deep remote spectrum on file.`);
      return;
    }
    const costKg = hasSlot("deep_sky_survey") ? 1.5 : 4;
    if (STATE.massKg < costKg) {
      showToast(`Need ${costKg} kg attitude/receiver budget for a deep scan.`);
      return;
    }
    STATE.massKg = Math.max(0, STATE.massKg - costKg);
    STATE.shipYears += 0.25;
    STATE.earthYears += 0.25;
    STATE.scannedStars[star.id] = true;
    if (hasSlot("signal_decryption")) {
      STATE.signalBoosts[star.id] = (STATE.signalBoosts[star.id] || 0) + 0.08;
    }
    STATE.feedLog.unshift({
      earthYear: Math.round(2124 + STATE.earthYears),
      kind: "ship-tx",
      title: `Deep Remote Scan: ${star.name}`,
      text: `Expended ${costKg} kg attitude budget (+0.25 yr). Updated 8-state Bayesian posterior for ${star.world_name}.`
    });
    renderAll();
    showToast(`Deep remote scan complete for ${star.name} (-${costKg} kg).`);
  }

  function toggleComputeSlot(disciplineId) {
    const idx = STATE.computeSlots.indexOf(disciplineId);
    if (idx >= 0) {
      STATE.computeSlots.splice(idx, 1);
    } else {
      if (STATE.computeSlots.length >= 2) {
        STATE.computeSlots.shift();
      }
      STATE.computeSlots.push(disciplineId);
    }
    renderAll();
  }

  function resolveHold(override) {
    if (!STATE.activeHold) return;
    if (override) {
      STATE.overridesCount += 1;
      STATE.archiveIntegrity = clamp(STATE.archiveIntegrity - 12, 10, 100);
      STATE.cohesion = clamp(STATE.cohesion - 5, 5, 100);
      STATE.feedLog.unshift({
        earthYear: Math.round(2124 + STATE.earthYears),
        kind: "silence",
        title: "Captain Overrode Archive Dispute Hold",
        text: `Helm clearance forced for ${STATE.activeHold.starName}. Archive integrity dropped to ${Math.round(STATE.archiveIntegrity)}%.`
      });
      STATE.activeHold = null;
      renderAll();
      showToast("Archive Hold overridden. Helm unlocked (Archive integrity -12%).");
    } else {
      STATE.earthYears += 2.5;
      STATE.shipYears += 1.0;
      STATE.archiveIntegrity = clamp(STATE.archiveIntegrity + 6, 10, 100);
      STATE.cohesion = clamp(STATE.cohesion + 4, 5, 100);
      STATE.feedLog.unshift({
        earthYear: Math.round(2124 + STATE.earthYears),
        kind: "ship-tx",
        title: "Archive Verification Completed",
        text: `Honored Dispute Hold (+2.5 Earth yr). Archive integrity reinforced to ${Math.round(STATE.archiveIntegrity)}%.`
      });
      STATE.activeHold = null;
      renderAll();
      showToast("Dispute Hold resolved cleanly (+2.5 Earth yr, Archive +6%).");
    }
  }

  function sendTightbeam() {
    if (STATE.massKg < 5) {
      showToast("Insufficient reaction mass (need 5 kg) for tightbeam burst.");
      return;
    }
    STATE.massKg -= 5;
    STATE.morale = clamp(STATE.morale + 5, 0, 100);
    STATE.cohesion = clamp(STATE.cohesion + 3, 0, 100);
    const cur = getCurrentNode();
    const dSol = dist3(cur, PACK.origin);
    STATE.feedLog.unshift({
      earthYear: Math.round(2124 + STATE.earthYears),
      kind: "ship-tx",
      title: `Tightbeam Chronicle Dispatched from ${cur.name}`,
      text: `Packet will reach Sol in ${fmt(dSol, 1)} Earth years (AD ${Math.round(2124 + STATE.earthYears + dSol)}). Crew morale steadied (+5%).`
    });
    renderAll();
    showToast("Tightbeam Chronicle sent toward Sol (-5 kg, Morale +5%).");
  }

  function resolveWorldOutcome(star, arrivalBelief) {
    const r = randUnit(`${STATE.seed}:${STATE.presetId}:${star.id}:arrival:${STATE.leg}`);
    // Compute bonus nudges borderline rolls away from sterile
    let vec = beliefObjToVec(arrivalBelief);
    if (hasSlot("signal_decryption") || hasSlot("deep_sky_survey")) {
      const lift = (hasSlot("signal_decryption") ? 0.08 : 0) + (hasSlot("deep_sky_survey") ? 0.05 : 0);
      const take = Math.min(vec[0] * 0.5, lift);
      vec[0] -= take;
      vec[2] += take * 0.4;
      vec[4] += take * 0.35;
      vec[5] += take * 0.25;
    }
    let acc = 0;
    let chosenIdx = 0;
    for (let i = 0; i < vec.length; i++) {
      acc += vec[i];
      if (r <= acc) {
        chosenIdx = i;
        break;
      }
    }
    const meta = STATE_META[chosenIdx];
    const narratives = {
      sterile: `Close orbital survey confirms ${star.world_name} is abiotic—photochemical oxygen and bare mineral basalt beneath a silent sky.`,
      microbial: `Spectroscopy and cloud-top samples confirm living microbial mats metabolizing across ${star.world_name}'s sunlit terminator.`,
      complex: `Rich multi-layered biosphere confirmed! Continental pigment bands, storm-fed oceans, and macroscopic ecology thrive across ${star.world_name}.`,
      pretech: `Extraordinary witness: pre-technological minds inhabit ${star.world_name}'s river valleys. Strict zero-interference quarantine logged in the Archive.`,
      technological: `FIRST CONTACT! Narrowband carriers lock cleanly onto an active technological civilization in the ${star.name} system—humanity is no longer alone.`,
      remnant: `Silent megastructures and orbital vaults circle ${star.world_name}. The builders vanished epochs ago, leaving crystalline archives for our Spire.`,
      transcended: `Unexplained low-entropy anomalies and quiet Dyson-lattice fragments ring ${star.name}—footprints of minds that passed beyond radio.`,
      ecocide: `Soot-darkened stratosphere and scarred orbital debris mark an ancient industrial collapse on ${star.world_name}. A sobering entry in the Commons ledger.`
    };
    return {
      stateKey: meta.key,
      stateLabel: meta.label,
      color: meta.color,
      narrative: narratives[meta.key]
    };
  }

  function commitBurn() {
    const target = getStar(STATE.selectedStarId);
    const from = getCurrentNode();
    if (!target || target.id === from.id) return;

    if (STATE.activeHold) {
      showToast("Archive Dispute Hold is active! Honor or Override it in Archive Compute [4] first.");
      switchScreen("archive");
      return;
    }

    const phys = computeLegPhysics(from, target, STATE.selectedProfileId);
    const massCost = effectiveMassCost(phys.mass_kg);
    if (massCost > STATE.massKg) {
      showToast(`Insufficient mass (${fmt(massCost, 1)} kg needed, ${fmt(STATE.massKg, 1)} kg available). Pick Drift or refuel!`);
      return;
    }

    // Propagate belief over lightAge + legEarthYears BEFORE arrival
    const bNow = currentStarBelief(target);
    const lightAge = phys.distance_ly;
    const bArr = propagateBelief(bNow, lightAge + phys.earth_years);
    const outcome = resolveWorldOutcome(target, bArr);

    // Apply leg costs
    const prevEarth = STATE.earthYears;
    STATE.leg += 1;
    STATE.earthYears += phys.earth_years;
    STATE.shipYears += phys.ship_years;
    STATE.massKg = Math.max(0, STATE.massKg - massCost);
    STATE.currentStarId = target.id;

    // Volatile mass harvest on first visit
    const firstVisit = !STATE.visited[target.id];
    const harvestMult = STATE.tuning.harvestMult * (hasSlot("biosphere_yield") ? 1.2 : 1.0);
    const harvestKg = firstVisit ? target.mass_harvest_kg * harvestMult : target.mass_harvest_kg * 0.25;
    STATE.massKg += harvestKg;

    // Crew & Archive leg modifiers
    const pol = getPolicy();
    const profile = PACK.burn_profiles.find((p) => p.id === STATE.selectedProfileId);
    let cohDelta = pol.cohesionPerLeg + (hasSlot("cohort_mediation") ? 5 : 0);
    let morDelta = pol.moralePerLeg;

    if (STATE.selectedProfileId === "push") {
      cohDelta -= hasSlot("cohort_mediation") ? 3 : 7; // century shock
    } else if (STATE.selectedProfileId === "drift" && phys.ship_years > 8) {
      cohDelta -= 3; // long generational drift fatigue
    }
    if (outcome.stateKey === "technological" || outcome.stateKey === "pretech") {
      morDelta += 14;
      cohDelta += 8;
    } else if (outcome.stateKey === "complex" || outcome.stateKey === "remnant" || outcome.stateKey === "transcended") {
      morDelta += 8;
      cohDelta += 4;
    } else if (outcome.stateKey === "sterile") {
      morDelta -= 4;
    }

    STATE.cohesion = clamp(STATE.cohesion + cohDelta, 5, 100);
    STATE.morale = clamp(STATE.morale + morDelta, 5, 100);

    // Record visit & discovery
    STATE.visited[target.id] = outcome;
    STATE.route.push({
      id: target.id,
      name: target.name,
      leg: STATE.leg,
      profile: profile.short_name,
      distanceLy: phys.distance_ly,
      earthYears: phys.earth_years,
      shipYears: phys.ship_years,
      massCost,
      harvestKg,
      outcome: outcome.stateLabel
    });
    if (firstVisit) {
      STATE.discoveries.push({
        leg: STATE.leg,
        starId: target.id,
        starName: target.name,
        worldName: target.world_name,
        earthYear: Math.round(2124 + STATE.earthYears),
        ...outcome
      });
    }

    // Trigger new Earth era feed items crossed during this leg
    EARTH_ERAS.forEach((e) => {
      if (e.yr > prevEarth && e.yr <= STATE.earthYears) {
        STATE.feedLog.unshift({
          earthYear: Math.round(2124 + e.yr),
          kind: e.yr >= 115 ? "silence" : "earth",
          title: e.era,
          text: e.text
        });
      }
    });

    // Chance of Archive Dispute Hold after high-speed pushes or low archive integrity
    if (!STATE.activeHold && STATE.leg >= 2 && (STATE.selectedProfileId === "push" || STATE.archiveIntegrity < 85)) {
      const holdRoll = randUnit(`${STATE.seed}:hold:${STATE.leg}:${target.id}`);
      if (holdRoll < 0.38) {
        STATE.activeHold = {
          starName: target.name,
          reason: "Archive requests verification of forward ISM column and crew consent before the next relativistic commitment."
        };
      }
    }

    STATE.history.push({
      leg: STATE.leg,
      star: target.name,
      earthYears: STATE.earthYears,
      shipYears: STATE.shipYears,
      massKg: STATE.massKg,
      cohesion: STATE.cohesion,
      morale: STATE.morale,
      archive: STATE.archiveIntegrity
    });

    // Pick next sensible unvisited target as default selection
    const nextUnvisited = PACK.stars
      .filter((s) => !STATE.visited[s.id] && s.id !== target.id)
      .sort((a, b) => dist3(target, a) - dist3(target, b))[0];
    if (nextUnvisited) STATE.selectedStarId = nextUnvisited.id;

    renderAll();
    openArrivalModal(target, phys, massCost, harvestKg, outcome, bArr);
  }

  function openArrivalModal(star, phys, massCost, harvestKg, outcome, bArr) {
    document.getElementById("arrival-eyebrow").textContent = `LEG ${STATE.leg} ARRIVAL · ${star.name.toUpperCase()} (${fmt(phys.distance_ly, 1)} LY)`;
    document.getElementById("arrival-title").textContent = `${star.world_name} — ${outcome.stateLabel}`;
    document.getElementById("arrival-body").innerHTML = `
      <p style="margin-top:0">${outcome.narrative}</p>
      <div class="pm-grid">
        <div class="metric-tile">
          <div class="metric-tile-label">EARTH TIME ELAPSED</div>
          <div class="metric-tile-val">+${fmt(phys.earth_years, 1)} yr</div>
          <div class="stat-sub">Now AD ${Math.round(2124 + STATE.earthYears)}</div>
        </div>
        <div class="metric-tile">
          <div class="metric-tile-label">SHIP PROPER TIME</div>
          <div class="metric-tile-val" style="color:var(--teal-light)">+${fmt(phys.ship_years, 2)} yr</div>
          <div class="stat-sub">Peak γ = ${fmt(phys.peak_gamma, 2)}</div>
        </div>
        <div class="metric-tile">
          <div class="metric-tile-label">MASS LEDGER</div>
          <div class="metric-tile-val" style="color:var(--mint)">-${fmt(massCost, 1)} / +${fmt(harvestKg, 1)} kg</div>
          <div class="stat-sub">Reserve: ${fmt(STATE.massKg, 1)} kg</div>
        </div>
      </div>
      <div class="stat-sub">Predicted arrival P(Life) was ${pct(pLife(bArr))} · P(Mind) ${pct(pMind(bArr))} · P(Remnant) ${pct(pRemnant(bArr))}</div>
    `;
    document.getElementById("modal-arrival").classList.remove("hidden");
  }

  function afterArrivalContinue() {
    document.getElementById("modal-arrival").classList.add("hidden");
    // Check campaign conclusion
    if (shouldConcludeCampaign()) {
      openPostMortem();
      return;
    }
    // Trigger strategic dilemma based on cadence
    if (STATE.leg % STATE.tuning.dilemmaCadence === 0) {
      triggerNextDilemma();
    }
  }

  function shouldConcludeCampaign() {
    if (STATE.earthYears >= STATE.tuning.targetEarthYears) return true;
    if (STATE.leg >= STATE.maxLegs) return true;
    if (STATE.massKg < 3.5) return true;
    return false;
  }

  function triggerNextDilemma() {
    const unused = PACK.dilemmas.filter((d) => !STATE.dilemmasUsed.includes(d.id));
    if (unused.length === 0) return;
    const phase = STATE.earthYears >= 95 ? "late_campaign"
      : STATE.earthYears >= 40 ? "mid_campaign"
      : (STATE.leg % 2 === 1 ? "arrival" : "cruise");
    const preferred = unused.filter((d) => d.trigger_phase === phase);
    const pool = preferred.length > 0 ? preferred : unused;
    const idx = Math.floor(randUnit(`${STATE.seed}:dilemma:${STATE.leg}`) * pool.length);
    const dil = pool[idx];

    STATE.dilemmasUsed.push(dil.id);
    document.getElementById("dilemma-category").textContent = `${dil.category.toUpperCase()} · LEG ${STATE.leg}`;
    document.getElementById("dilemma-title").textContent = dil.title;
    document.getElementById("dilemma-prompt").textContent = dil.prompt;
    document.getElementById("dilemma-stakes").textContent = `Stakes: ${dil.stakes}`;

    const box = document.getElementById("dilemma-choices");
    box.innerHTML = "";
    dil.choices.forEach((ch) => {
      const btn = document.createElement("button");
      btn.className = "choice-btn";
      const deltas = [];
      if (ch.cohesion_delta) deltas.push(deltaBadge("Cohesion", ch.cohesion_delta, "%"));
      if (ch.morale_delta) deltas.push(deltaBadge("Morale", ch.morale_delta, "%"));
      if (ch.mass_delta_kg) deltas.push(deltaBadge("Mass", ch.mass_delta_kg, " kg"));
      if (ch.archive_delta) deltas.push(deltaBadge("Archive", ch.archive_delta, "%"));
      if (ch.earth_years_delta) deltas.push(`<span class="badge badge-gold">+${fmt(ch.earth_years_delta, 1)} Earth yr</span>`);
      if (ch.ship_years_delta) deltas.push(`<span class="badge badge-teal">+${fmt(ch.ship_years_delta, 1)} Ship yr</span>`);
      if (ch.signal_boost > 0) deltas.push(`<span class="badge badge-mint">+${Math.round(ch.signal_boost * 100)}% Signal Clarity</span>`);

      btn.innerHTML = `
        <div class="choice-label">${ch.label}</div>
        <div class="choice-summary">${ch.summary}</div>
        <div class="choice-deltas">${deltas.join("")}</div>
      `;
      btn.addEventListener("click", () => applyDilemmaChoice(dil, ch));
      box.appendChild(btn);
    });

    document.getElementById("modal-dilemma").classList.remove("hidden");
  }

  function deltaBadge(name, val, unit) {
    const sign = val > 0 ? "+" : "";
    const cls = val > 0 ? "badge-mint" : "badge-coral";
    return `<span class="badge ${cls}">${name} ${sign}${fmt(val, 0)}${unit}</span>`;
  }

  function applyDilemmaChoice(dil, ch) {
    STATE.cohesion = clamp(STATE.cohesion + ch.cohesion_delta, 5, 100);
    STATE.morale = clamp(STATE.morale + ch.morale_delta, 5, 100);
    STATE.massKg = Math.max(0, STATE.massKg + ch.mass_delta_kg);
    STATE.archiveIntegrity = clamp(STATE.archiveIntegrity + ch.archive_delta, 5, 100);
    STATE.shipYears += ch.ship_years_delta;
    STATE.earthYears += ch.earth_years_delta;

    if (ch.signal_boost > 0) {
      PACK.stars.forEach((s) => {
        if (!STATE.visited[s.id]) {
          STATE.signalBoosts[s.id] = (STATE.signalBoosts[s.id] || 0) + ch.signal_boost * 0.5;
        }
      });
    }

    STATE.dilemmaLog.push({
      leg: STATE.leg,
      dilemmaId: dil.id,
      choiceId: ch.id,
      tag: ch.tag
    });

    STATE.feedLog.unshift({
      earthYear: Math.round(2124 + STATE.earthYears),
      kind: "ship-tx",
      title: `Decision: ${dil.title}`,
      text: `Chose "${ch.label}". ${ch.summary}`
    });

    document.getElementById("modal-dilemma").classList.add("hidden");
    renderAll();
    if (shouldConcludeCampaign()) {
      openPostMortem();
    }
  }

  // ---------- Post-Mortem & Tuning Report ----------
  function buildTuningReport() {
    const contacts = STATE.discoveries.filter((d) => d.stateKey === "technological" || d.stateKey === "pretech");
    const remnants = STATE.discoveries.filter((d) => d.stateKey === "remnant" || d.stateKey === "transcended" || d.stateKey === "ecocide");
    const biospheres = STATE.discoveries.filter((d) => d.stateKey === "microbial" || d.stateKey === "complex");
    const generations = 1 + STATE.shipYears / (PACK.physics.generation_length_ship_years || 25);
    return {
      format: "stapledon-playtest-tuning-report-1",
      pack_format: PACK.format,
      preset: STATE.presetId,
      seed: STATE.seed,
      metrics: {
        legs_flown: STATE.leg,
        earth_years_elapsed: Number(STATE.earthYears.toFixed(2)),
        earth_centuries_elapsed: Number((STATE.earthYears / 100).toFixed(2)),
        ship_years_elapsed: Number(STATE.shipYears.toFixed(2)),
        crew_generations_lived: Number(generations.toFixed(2)),
        remaining_mass_kg: Number(STATE.massKg.toFixed(1)),
        final_cohesion: Math.round(STATE.cohesion),
        final_morale: Math.round(STATE.morale),
        archive_integrity: Math.round(STATE.archiveIntegrity),
        archive_overrides: STATE.overridesCount,
        worlds_discovered: STATE.discoveries.length,
        biospheres_found: biospheres.length,
        first_contacts: contacts.length,
        remnants_found: remnants.length
      },
      watch_policy: STATE.watchPolicy,
      compute_slots: [...STATE.computeSlots],
      tuning_sliders: { ...STATE.tuning },
      route: STATE.route,
      dilemmas: STATE.dilemmaLog,
      playtester_notes: STATE.notes
    };
  }

  function copyTuningReport() {
    const json = JSON.stringify(buildTuningReport(), null, 2);
    if (navigator.clipboard && navigator.clipboard.writeText) {
      navigator.clipboard.writeText(json).then(
        () => showToast("Copied Tuning Report JSON to clipboard!"),
        () => fallbackCopy(json)
      );
    } else {
      fallbackCopy(json);
    }
  }

  function fallbackCopy(text) {
    const ta = document.createElement("textarea");
    ta.value = text;
    document.body.appendChild(ta);
    ta.select();
    try {
      document.execCommand("copy");
      showToast("Copied Tuning Report JSON to clipboard!");
    } catch (_) {
      showToast("Could not auto-copy; check Telemetry panel.");
    }
    document.body.removeChild(ta);
  }

  function openPostMortem() {
    STATE.concluded = true;
    const rep = buildTuningReport();
    const m = rep.metrics;
    const archetype = m.first_contacts > 0
      ? "Witnesses of Another Mind"
      : m.remnants_found > 0
      ? "Archivists of Vanished Stars"
      : m.biospheres_found >= 3
      ? "Gardeners of the Living Neighborhood"
      : "Keepers of the Long Quiet";

    document.getElementById("pm-title").textContent = `${archetype} — ${getPreset().name}`;
    const discRows = STATE.discoveries.map((d) => `
      <div class="chronicle-row">
        <span><strong>Leg ${d.leg} · ${d.starName}</strong> (${d.worldName})</span>
        <span class="badge" style="border-color:${d.color};color:${d.color}">${d.stateLabel}</span>
      </div>
    `).join("") || `<div class="stat-sub">No worlds surveyed yet.</div>`;

    document.getElementById("pm-body").innerHTML = `
      <p style="margin-top:0">Across <strong>${m.legs_flown} relativistic legs</strong>, the ship crossed <strong>${fmt(m.earth_centuries_elapsed, 2)} Earth centuries</strong> while living <strong>${fmt(m.crew_generations_lived, 2)} shipboard generations</strong>.</p>
      <div class="pm-grid">
        <div class="metric-tile">
          <div class="metric-tile-label">WORLDS DISCOVERED</div>
          <div class="metric-tile-val">${m.worlds_discovered}</div>
          <div class="stat-sub">${m.biospheres_found} living biospheres</div>
        </div>
        <div class="metric-tile">
          <div class="metric-tile-label">CONTACT / REMNANTS</div>
          <div class="metric-tile-val" style="color:var(--mint)">${m.first_contacts} / ${m.remnants_found}</div>
          <div class="stat-sub">Active minds / Dead vaults</div>
        </div>
        <div class="metric-tile">
          <div class="metric-tile-label">EARTH CENTURIES</div>
          <div class="metric-tile-val" style="color:var(--gold)">${fmt(m.earth_centuries_elapsed, 2)}</div>
          <div class="stat-sub">AD ${Math.round(2124 + m.earth_years_elapsed)}</div>
        </div>
        <div class="metric-tile">
          <div class="metric-tile-label">CREW GENERATIONS</div>
          <div class="metric-tile-val" style="color:var(--teal-light)">${fmt(m.crew_generations_lived, 2)}</div>
          <div class="stat-sub">${fmt(m.ship_years_elapsed, 1)} ship years</div>
        </div>
        <div class="metric-tile">
          <div class="metric-tile-label">ARCHIVE INTEGRITY</div>
          <div class="metric-tile-val" style="color:${m.archive_integrity >= 80 ? "var(--mint)" : "var(--coral)"}">${m.archive_integrity}%</div>
          <div class="stat-sub">${m.archive_overrides} overrides</div>
        </div>
        <div class="metric-tile">
          <div class="metric-tile-label">COHESION / MASS</div>
          <div class="metric-tile-val">${m.final_cohesion}%</div>
          <div class="stat-sub">${fmt(m.remaining_mass_kg, 0)} kg reserve</div>
        </div>
      </div>
      <h3 class="sub-head">DISCOVERY LEDGER</h3>
      <div class="chronicle-list">${discRows}</div>
    `;
    document.getElementById("modal-postmortem").classList.remove("hidden");
  }

  // ---------- Rendering ----------
  function renderTopBar() {
    const preset = getPreset();
    const cur = getCurrentNode();
    const gens = 1 + STATE.shipYears / (PACK.physics.generation_length_ship_years || 25);

    document.getElementById("campaign-subtitle").textContent =
      `${preset.name} · Seed #${STATE.seed} · Real AILANG Physics & propagateExact`;
    document.getElementById("hud-earth-years").textContent = `${fmt(STATE.earthYears, 1)} yr`;
    document.getElementById("hud-earth-date").textContent = `AD ${Math.round(2124 + STATE.earthYears)}`;
    document.getElementById("hud-ship-years").textContent = `${fmt(STATE.shipYears, 1)} yr`;
    document.getElementById("hud-generations").textContent = `Gen ${fmt(gens, 1)}`;
    const massEl = document.getElementById("hud-mass");
    massEl.textContent = `${fmt(STATE.massKg, 0)} kg`;
    massEl.className = `stat-val ${STATE.massKg < 25 ? "coral" : STATE.massKg > 80 ? "mint" : ""}`;
    document.getElementById("hud-location").textContent = `At ${cur.name}`;
    document.getElementById("hud-crew").textContent = `${Math.round(STATE.cohesion)}% / ${Math.round(STATE.morale)}%`;
    document.getElementById("hud-leg").textContent = `Leg ${STATE.leg} / ${STATE.maxLegs}`;

    const archEl = document.getElementById("hud-archive");
    archEl.textContent = `${Math.round(STATE.archiveIntegrity)}%`;
    archEl.className = `stat-val ${STATE.archiveIntegrity < 75 ? "coral" : "teal"}`;
    document.getElementById("hud-hold-badge").textContent = STATE.activeHold ? "HOLD ACTIVE" : "Clear";

    const pctHorizon = clamp((STATE.earthYears / STATE.tuning.targetEarthYears) * 100, 0, 100);
    document.getElementById("horizon-fill").style.width = `${pctHorizon}%`;
    document.getElementById("horizon-label").textContent =
      `${fmt(STATE.earthYears, 1)} / ${STATE.tuning.targetEarthYears} Earth yr · ${STATE.discoveries.length} worlds surveyed`;

    document.getElementById("btn-conclude").disabled = STATE.leg < 1;
  }

  function starMatchesFilter(star) {
    if (STATE.mapFilter === "all") return true;
    if (STATE.mapFilter === "bio") return star.signals.includes("o2") || star.signals.includes("o2_ch4") || star.signals.includes("red_edge");
    if (STATE.mapFilter === "radio") return star.signals.includes("leakage");
    if (STATE.mapFilter === "unvisited") return !STATE.visited[star.id];
    return true;
  }

  function projectPos(node) {
    if (STATE.mapPlane === "XY") {
      return { px: node.x, py: -node.y, depth: node.z };
    }
    return { px: node.x, py: -node.z, depth: node.y };
  }

  function renderStarMap() {
    const svg = document.getElementById("star-map-svg");
    const cur = getCurrentNode();
    const sel = getStar(STATE.selectedStarId);

    const parts = [];
    // Reach rings centered at Sol
    [10, 20, 35, 50].forEach((r) => {
      parts.push(`<circle cx="0" cy="0" r="${r}" fill="none" stroke="rgba(143,211,214,0.16)" stroke-width="0.28" stroke-dasharray="1.1 1.1" />`);
      parts.push(`<text x="${r + 0.8}" y="-0.8" class="ring-label">${r} ly</text>`);
    });
    // Crosshairs
    parts.push(`<line x1="-54" y1="0" x2="54" y2="0" stroke="rgba(255,255,255,0.06)" stroke-width="0.22"/>`);
    parts.push(`<line x1="0" y1="-54" x2="0" y2="54" stroke="rgba(255,255,255,0.06)" stroke-width="0.22"/>`);

    // Visited route polyline
    if (STATE.route.length > 1) {
      const pts = STATE.route.map((r) => {
        const p = projectPos(getStar(r.id));
        return `${p.px.toFixed(2)},${p.py.toFixed(2)}`;
      }).join(" ");
      parts.push(`<polyline points="${pts}" fill="none" stroke="#8fd3d6" stroke-width="0.55" stroke-opacity="0.7" />`);
    }

    // Preview line from current ship to selected star
    if (sel && sel.id !== cur.id) {
      const a = projectPos(cur);
      const b = projectPos(sel);
      parts.push(`<line x1="${a.px.toFixed(2)}" y1="${a.py.toFixed(2)}" x2="${b.px.toFixed(2)}" y2="${b.py.toFixed(2)}" stroke="#f2d180" stroke-width="0.55" stroke-dasharray="1.4 0.9" />`);
    }

    // Sol Origin
    parts.push(`
      <g class="star-node" data-star="sol">
        <circle cx="0" cy="0" r="1.7" fill="#f2d180" />
        <circle cx="0" cy="0" r="2.8" fill="none" stroke="#f2d180" stroke-width="0.3" stroke-opacity="0.55" />
        <text x="2.4" y="-1.8" class="star-label" style="fill:#f2d180;font-weight:700">Sol</text>
      </g>
    `);

    // 25 Stars
    PACK.stars.forEach((s) => {
      const vis = starMatchesFilter(s);
      const { px, py } = projectPos(s);
      const isSelected = s.id === STATE.selectedStarId;
      const isCurrent = s.id === STATE.currentStarId;
      const visited = !!STATE.visited[s.id];
      const hasRadio = s.signals.includes("leakage");
      const hasBio = s.signals.includes("o2_ch4") || s.signals.includes("red_edge") || s.signals.includes("o2");

      const fill = visited ? "#9b87d6"
        : hasRadio ? "#f2967e"
        : hasBio ? "#a8ddb0"
        : "#cbd5e1";
      const r = isSelected ? 1.85 : hasRadio ? 1.45 : 1.15;
      const op = vis ? 1.0 : 0.22;

      parts.push(`
        <g class="star-node" data-star="${s.id}" opacity="${op}">
          ${isCurrent ? `<circle cx="${px.toFixed(2)}" cy="${py.toFixed(2)}" r="3.4" fill="none" stroke="#8fd3d6" stroke-width="0.55" />` : ""}
          ${isSelected ? `<circle cx="${px.toFixed(2)}" cy="${py.toFixed(2)}" r="2.85" fill="none" stroke="#f2d180" stroke-width="0.45" />` : ""}
          <circle class="star-hit-ring" cx="${px.toFixed(2)}" cy="${py.toFixed(2)}" r="3.2" fill="transparent" stroke="#8fd3d6" stroke-width="0.3" stroke-opacity="0" />
          <circle cx="${px.toFixed(2)}" cy="${py.toFixed(2)}" r="${r}" fill="${fill}" />
          ${(isSelected || isCurrent || s.distance_ly <= 14 || hasRadio || visited)
            ? `<text x="${(px + 2.0).toFixed(2)}" y="${(py + 0.8).toFixed(2)}" class="star-label ${isSelected ? "star-label-selected" : ""}">${s.name}</text>`
            : ""}
        </g>
      `);
    });

    svg.innerHTML = parts.join("");
    svg.querySelectorAll(".star-node").forEach((g) => {
      g.addEventListener("click", () => {
        const id = g.dataset.star;
        if (id && id !== "sol") {
          STATE.selectedStarId = id;
          renderStarMap();
          renderPlotterCard();
        }
      });
    });
  }

  function renderPlotterCard() {
    const box = document.getElementById("selected-star-card");
    const star = getStar(STATE.selectedStarId);
    const from = getCurrentNode();
    const d = dist3(from, star);
    const bNow = currentStarBelief(star);
    const visited = STATE.visited[star.id];
    const scanned = !!STATE.scannedStars[star.id];

    const sigBadges = star.signals.map((s) => {
      const cls = s === "leakage" ? "badge-coral" : s === "o2_ch4" || s === "red_edge" ? "badge-mint" : "badge-teal";
      return `<span class="badge ${cls}">${s.toUpperCase()}</span>`;
    }).join("");

    // 3-Column Relativistic Burn Profile Picker
    const burnCards = PACK.burn_profiles.map((bp) => {
      const phys = computeLegPhysics(from, star, bp.id);
      const massCost = effectiveMassCost(phys.mass_kg);
      const bArr = propagateBelief(bNow, d + phys.earth_years);
      const survival = pLife(bArr);
      const affordable = massCost <= STATE.massKg;
      const sel = STATE.selectedProfileId === bp.id;
      return `
        <button class="burn-card ${sel ? "selected" : ""} ${affordable ? "" : "unaffordable"}" data-profile="${bp.id}">
          <div class="burn-name">${bp.short_name}</div>
          <div class="burn-metric"><span>Earth</span><strong style="color:var(--gold)">${fmt(phys.earth_years, 1)} yr</strong></div>
          <div class="burn-metric"><span>Ship</span><strong style="color:var(--teal-light)">${fmt(phys.ship_years, 2)} yr</strong></div>
          <div class="burn-metric"><span>Mass</span><strong style="color:${affordable ? "var(--cream)" : "var(--coral)"}">${fmt(massCost, 1)} kg</strong></div>
          <div class="burn-metric"><span>Peak γ</span><strong>${fmt(phys.peak_gamma, 1)}×</strong></div>
          <div class="burn-metric"><span>Arrival Life</span><strong style="color:var(--mint)">${pct(survival)}</strong></div>
        </button>
      `;
    }).join("");

    const selPhys = computeLegPhysics(from, star, STATE.selectedProfileId);
    const selMassCost = effectiveMassCost(selPhys.mass_kg);
    const bArrSelected = propagateBelief(bNow, d + selPhys.earth_years);
    const canCommit = star.id !== from.id && selMassCost <= STATE.massKg;

    const topBeliefBars = [
      { label: "Biosphere", val: pLife(bArrSelected), color: "#5bb5a2" },
      { label: "Active Mind", val: pMind(bArrSelected), color: "#f2d180" },
      { label: "Remnant", val: pRemnant(bArrSelected), color: "#f2967e" },
      { label: "Sterile", val: bArrSelected.sterile || 0, color: "#64748b" }
    ].map((row) => `
      <div class="belief-row">
        <span>${row.label}</span>
        <div class="bar-track"><div class="bar-fill" style="width:${(row.val * 100).toFixed(1)}%;background:${row.color}"></div></div>
        <span style="font-family:var(--font-mono);text-align:right">${pct(row.val)}</span>
      </div>
    `).join("");

    box.innerHTML = `
      <div class="plotter-header">
        <div>
          <h3 class="star-title">${star.name}</h3>
          <div class="star-meta">${star.spectral} · ${Math.round(star.teff_k)} K · ${fmt(d, 2)} ly from ${from.name}</div>
        </div>
        <span class="badge ${visited ? "badge-mint" : "badge-gold"}">${visited ? visited.stateLabel : `+${Math.round(star.mass_harvest_kg)} kg harvest`}</span>
      </div>

      <div class="signal-tags">
        ${sigBadges}
        ${scanned ? `<span class="badge badge-teal">DEEP SCANNED</span>` : ""}
      </div>

      <div class="lore-box">
        <strong>${star.world_name}:</strong> ${star.world_summary}<br/>
        <span style="color:var(--dim)">${star.lore_hook}</span>
      </div>

      <div class="belief-strip">
        <div style="display:flex;justify-content:space-between;font-size:11px;color:var(--gold);margin-bottom:4px">
          <span>PREDICTED AT ARRIVAL (propagateExact, Δt = ${fmt(d + selPhys.earth_years, 1)} yr)</span>
          <span>${scanned ? "Strong SNR" : "Initial SNR"}</span>
        </div>
        ${topBeliefBars}
      </div>

      <div style="font-size:11px;letter-spacing:0.08em;color:var(--dim)">SELECT RELATIVISTIC BURN PROFILE</div>
      <div class="burn-grid">${burnCards}</div>

      ${STATE.activeHold ? `<div class="hold-banner"><strong>Archive Dispute Hold:</strong> ${STATE.activeHold.reason}</div>` : ""}

      <div class="commit-row">
        <button class="btn btn-teal" id="btn-card-scan" ${scanned ? "disabled" : ""}>
          ${scanned ? "Spectrum On File" : `Deep Scan (-${hasSlot("deep_sky_survey") ? 1.5 : 4} kg)`}
        </button>
        <button class="btn btn-gold" id="btn-commit-burn" ${canCommit ? "" : "disabled"}>
          ${star.id === from.id ? "Ship Is Here" : selMassCost > STATE.massKg ? "Insufficient Mass" : `Commit Burn → (${fmt(selPhys.earth_years, 1)} Earth yr)`}
        </button>
      </div>
    `;

    box.querySelectorAll(".burn-card").forEach((btn) => {
      btn.addEventListener("click", () => {
        STATE.selectedProfileId = btn.dataset.profile;
        renderPlotterCard();
      });
    });

    const scanBtn = document.getElementById("btn-card-scan");
    if (scanBtn) scanBtn.addEventListener("click", () => runDeepScan(star.id));

    const commitBtn = document.getElementById("btn-commit-burn");
    if (commitBtn) commitBtn.addEventListener("click", commitBurn);
  }

  function renderCommsScreen() {
    const cur = getCurrentNode();
    const dSol = dist3(cur, PACK.origin);
    const lockPct = clamp(100 - dSol * 1.4 - STATE.earthYears * 0.25, 8, 100);
    const dilation = STATE.shipYears > 0 ? STATE.earthYears / STATE.shipYears : 1.0;

    document.getElementById("comms-telemetry").innerHTML = `
      <div class="metric-tile">
        <div class="metric-tile-label">EARTH CALENDAR YEAR</div>
        <div class="metric-tile-val">AD ${Math.round(2124 + STATE.earthYears)}</div>
        <div class="stat-sub">+${fmt(STATE.earthYears, 1)} years since Sol departure</div>
      </div>
      <div class="metric-tile">
        <div class="metric-tile-label">ONE-WAY LIGHT LATENCY</div>
        <div class="metric-tile-val" style="color:var(--teal-light)">${fmt(dSol, 2)} yr</div>
        <div class="stat-sub">Round-trip reply: ${fmt(dSol * 2, 1)} Earth yr</div>
      </div>
      <div class="metric-tile">
        <div class="metric-tile-label">SOL CARRIER LOCK</div>
        <div class="metric-tile-val" style="color:${lockPct < 40 ? "var(--coral)" : "var(--mint)"}">${Math.round(lockPct)}%</div>
        <div class="stat-sub">${lockPct < 40 ? "Heavy Doppler & protocol drift" : "Narrowband lock nominal"}</div>
      </div>
      <div class="metric-tile">
        <div class="metric-tile-label">NET DILATION RATIO</div>
        <div class="metric-tile-val">${fmt(dilation, 2)}×</div>
        <div class="stat-sub">Earth yr per Ship yr</div>
      </div>
    `;

    document.getElementById("comms-feed-list").innerHTML = STATE.feedLog.map((item) => `
      <div class="feed-item ${item.kind === "ship-tx" ? "ship-tx" : item.kind === "silence" ? "silence" : ""}">
        <div class="feed-meta">
          <span>${item.title}</span>
          <span>AD ${item.earthYear}</span>
        </div>
        <div>${item.text}</div>
      </div>
    `).join("");
  }

  function renderCrewScreen() {
    const t = STATE.shipYears;
    const founders = clamp(100 - t * 2.2, 0, 100);
    const gen2 = clamp(t < 10 ? t * 2.0 : 20 + (t - 10) * 1.4 - Math.max(0, t - 45) * 1.8, 0, 100 - founders);
    const gen3 = clamp(100 - founders - gen2, 0, 100);

    document.getElementById("crew-cohorts-view").innerHTML = `
      <div class="comms-telemetry" style="margin-bottom:12px">
        <div class="metric-tile">
          <div class="metric-tile-label">COHORT COHESION</div>
          <div class="metric-tile-val" style="color:${STATE.cohesion < 50 ? "var(--coral)" : "var(--mint)"}">${Math.round(STATE.cohesion)}%</div>
          <div class="stat-sub">Civic trust across watches</div>
        </div>
        <div class="metric-tile">
          <div class="metric-tile-label">SHIPBOARD MORALE</div>
          <div class="metric-tile-val" style="color:var(--gold)">${Math.round(STATE.morale)}%</div>
          <div class="stat-sub">Sense of purpose &amp; wonder</div>
        </div>
      </div>
      <div style="font-size:11.5px;color:var(--gold);margin-bottom:4px">GENERATIONAL MIX (${fmt(t, 1)} SHIP YEARS ELAPSED)</div>
      <div class="gen-stacked-bar" aria-label="Crew generation shares">
        ${founders > 1 ? `<div class="gen-seg" style="width:${founders.toFixed(1)}%;background:#f2d180">Sol ${Math.round(founders)}%</div>` : ""}
        ${gen2 > 1 ? `<div class="gen-seg" style="width:${gen2.toFixed(1)}%;background:#8fd3d6">2nd ${Math.round(gen2)}%</div>` : ""}
        ${gen3 > 1 ? `<div class="gen-seg" style="width:${gen3.toFixed(1)}%;background:#a8ddb0">3rd+ ${Math.round(gen3)}%</div>` : ""}
      </div>
      <p class="panel-hint">
        Sol-born founders remember Earth firsthand. Ship-born cohorts anchor their identity in the Archive and the frontier ahead.
      </p>
    `;

    const polBox = document.getElementById("crew-policy-view");
    polBox.innerHTML = `<div class="policy-list">${WATCH_POLICIES.map((p) => `
      <button class="policy-card ${STATE.watchPolicy === p.id ? "active" : ""}" data-policy="${p.id}">
        <div>
          <div style="font-weight:700;color:var(--gold)">${p.name}</div>
          <div style="font-size:12px;color:var(--dim);margin-top:2px">${p.desc}</div>
        </div>
        <span class="badge ${STATE.watchPolicy === p.id ? "badge-teal" : ""}">${STATE.watchPolicy === p.id ? "ACTIVE" : "SELECT"}</span>
      </button>
    `).join("")}</div>`;

    polBox.querySelectorAll(".policy-card").forEach((btn) => {
      btn.addEventListener("click", () => {
        STATE.watchPolicy = btn.dataset.policy;
        renderAll();
        showToast(`Watch Policy switched to ${getPolicy().name}.`);
      });
    });
  }

  function renderArchiveScreen() {
    document.getElementById("archive-slots-badge").textContent = `${STATE.computeSlots.length} / 2 Allocated`;
    const slotBox = document.getElementById("archive-slots-view");
    slotBox.innerHTML = `<div class="slot-grid">${COMPUTE_DISCIPLINES.map((d) => {
      const active = hasSlot(d.id);
      const slotIdx = STATE.computeSlots.indexOf(d.id);
      return `
        <button class="slot-card ${active ? "active" : ""}" data-disc="${d.id}">
          <div>
            <div style="font-weight:700;color:var(--cream)">${d.name} <span class="badge badge-gold" style="margin-left:6px">${d.tag}</span></div>
            <div style="font-size:12px;color:var(--dim);margin-top:2px">${d.effect}</div>
          </div>
          <span class="badge ${active ? "badge-teal" : ""}">${active ? `SLOT ${slotIdx + 1}` : "IDLE"}</span>
        </button>
      `;
    }).join("")}</div>`;

    slotBox.querySelectorAll(".slot-card").forEach((btn) => {
      btn.addEventListener("click", () => toggleComputeSlot(btn.dataset.disc));
    });

    const govBox = document.getElementById("archive-governance-view");
    govBox.innerHTML = `
      <div class="metric-tile" style="margin-bottom:12px">
        <div class="metric-tile-label">ARCHIVE INTEGRITY &amp; TRUST</div>
        <div class="metric-tile-val" style="color:${STATE.archiveIntegrity < 75 ? "var(--coral)" : "var(--teal-light)"}">${Math.round(STATE.archiveIntegrity)}%</div>
        <div class="stat-sub">Captain overrides invoked: ${STATE.overridesCount}</div>
      </div>
      ${STATE.activeHold ? `
        <div class="hold-banner">
          <div style="font-weight:700;color:var(--coral);margin-bottom:4px">ACTIVE DISPUTE HOLD (${STATE.activeHold.starName})</div>
          <p style="margin:0 0 10px;font-size:12.5px">${STATE.activeHold.reason}</p>
          <div class="commit-row">
            <button class="btn btn-teal btn-sm" id="btn-honor-hold">Honor Hold (+2.5 Earth yr, Archive +6%)</button>
            <button class="btn btn-coral btn-sm" id="btn-override-hold">Override Archive (0 yr, Integrity -12%)</button>
          </div>
        </div>
      ` : `
        <div class="lore-box">
          <strong>Status: Clear for Departure.</strong> No Archive Dispute Hold is active. You may also preemptively test a Captain's Override drill below to inspect governance cost.
        </div>
        <button class="btn btn-coral btn-sm" id="btn-manual-override">Override Archive Priority (+12% Signal Clarity, Integrity -10%)</button>
      `}
    `;

    const honorBtn = document.getElementById("btn-honor-hold");
    if (honorBtn) honorBtn.addEventListener("click", () => resolveHold(false));
    const overBtn = document.getElementById("btn-override-hold");
    if (overBtn) overBtn.addEventListener("click", () => resolveHold(true));
    const manOver = document.getElementById("btn-manual-override");
    if (manOver) {
      manOver.addEventListener("click", () => {
        STATE.overridesCount += 1;
        STATE.archiveIntegrity = clamp(STATE.archiveIntegrity - 10, 5, 100);
        STATE.cohesion = clamp(STATE.cohesion - 4, 5, 100);
        PACK.stars.forEach((s) => {
          if (!STATE.visited[s.id]) STATE.signalBoosts[s.id] = (STATE.signalBoosts[s.id] || 0) + 0.12;
        });
        renderAll();
        showToast("Archive overridden for aggressive signal inference (Integrity -10%).");
      });
    }
  }

  function renderTelescopeScreen() {
    const from = getCurrentNode();
    const rows = PACK.stars.map((s) => {
      const d = dist3(from, s);
      const bNow = currentStarBelief(s);
      const cruise = computeLegPhysics(from, s, "cruise");
      const bArr = propagateBelief(bNow, d + cruise.earth_years);
      return { star: s, d, bNow, bArr, cruise };
    });

    if (STATE.ledgerSort === "distance") rows.sort((a, b) => a.d - b.d);
    else if (STATE.ledgerSort === "mind") rows.sort((a, b) => pMind(b.bArr) - pMind(a.bArr));
    else if (STATE.ledgerSort === "life") rows.sort((a, b) => pLife(b.bArr) - pLife(a.bArr));
    else if (STATE.ledgerSort === "remnant") rows.sort((a, b) => pRemnant(b.bArr) - pRemnant(a.bArr));

    const scanCost = hasSlot("deep_sky_survey") ? 1.5 : 4;
    const html = `
      <table class="ledger-table">
        <thead>
          <tr>
            <th>Star / World</th>
            <th>Dist</th>
            <th>Signals</th>
            <th>8-State Posterior (At Arrival, 0.99c)</th>
            <th>P(Life)</th>
            <th>P(Mind)</th>
            <th>P(Remnant)</th>
            <th>Actions</th>
          </tr>
        </thead>
        <tbody>
          ${rows.map(({ star, d, bArr }) => {
            const visited = STATE.visited[star.id];
            const scanned = !!STATE.scannedStars[star.id];
            const bars = STATE_META.map((m) => {
              const w = (bArr[m.key] || 0) * 100;
              return w > 0.4 ? `<div title="${m.label}: ${w.toFixed(1)}%" style="width:${w.toFixed(1)}%;background:${m.color}"></div>` : "";
            }).join("");
            return `
              <tr>
                <td>
                  <strong>${star.name}</strong><br/>
                  <span style="color:var(--dim);font-size:11px">${star.world_name} (${star.spectral})</span>
                </td>
                <td style="font-family:var(--font-mono)">${fmt(d, 1)} ly</td>
                <td>${star.signals.map((x) => `<span class="badge">${x}</span>`).join(" ")}</td>
                <td><div class="mini-bars">${bars}</div></td>
                <td style="font-family:var(--font-mono);color:var(--mint)">${pct(pLife(bArr))}</td>
                <td style="font-family:var(--font-mono);color:var(--gold)">${pct(pMind(bArr))}</td>
                <td style="font-family:var(--font-mono);color:var(--coral)">${pct(pRemnant(bArr))}</td>
                <td>
                  ${visited
                    ? `<span class="badge badge-mint">${visited.stateLabel}</span>`
                    : `<button class="btn btn-teal btn-sm" data-scan="${star.id}" ${scanned ? "disabled" : ""}>${scanned ? "Scanned" : `Scan -${scanCost}kg`}</button>
                       <button class="btn btn-gold btn-sm" data-plot="${star.id}">Plot</button>`}
                </td>
              </tr>
            `;
          }).join("")}
        </tbody>
      </table>
    `;
    const wrap = document.getElementById("telescope-ledger-view");
    wrap.innerHTML = html;
    wrap.querySelectorAll("[data-scan]").forEach((b) => {
      b.addEventListener("click", () => runDeepScan(b.dataset.scan));
    });
    wrap.querySelectorAll("[data-plot]").forEach((b) => {
      b.addEventListener("click", () => {
        STATE.selectedStarId = b.dataset.plot;
        switchScreen("map");
      });
    });
  }

  function sparkSvg(values, color, maxVal = null) {
    const vals = values.length > 1 ? values : [values[0] || 0, values[0] || 0];
    const hi = maxVal !== null ? maxVal : Math.max(1, ...vals);
    const pts = vals.map((v, i) => {
      const x = (i / (vals.length - 1)) * 200;
      const y = 52 - (clamp(v / hi, 0, 1) * 44);
      return `${x.toFixed(1)},${y.toFixed(1)}`;
    }).join(" ");
    return `
      <svg class="spark-svg" viewBox="0 0 200 58" preserveAspectRatio="none">
        <polyline points="${pts}" fill="none" stroke="${color}" stroke-width="2.4" stroke-linejoin="round" />
      </svg>
    `;
  }

  function renderTelemetryScreen() {
    const h = STATE.history;
    document.getElementById("telemetry-charts-view").innerHTML = `
      <div class="spark-card">
        <div class="spark-head"><span>EARTH YEARS</span><strong style="color:var(--gold)">${fmt(STATE.earthYears, 1)} yr</strong></div>
        ${sparkSvg(h.map((x) => x.earthYears), "#f2d180", STATE.tuning.targetEarthYears)}
      </div>
      <div class="spark-card">
        <div class="spark-head"><span>SHIP YEARS</span><strong style="color:var(--teal-light)">${fmt(STATE.shipYears, 1)} yr</strong></div>
        ${sparkSvg(h.map((x) => x.shipYears), "#8fd3d6", Math.max(25, STATE.shipYears))}
      </div>
      <div class="spark-card">
        <div class="spark-head"><span>FREE REACTION MASS</span><strong style="color:var(--mint)">${fmt(STATE.massKg, 0)} kg</strong></div>
        ${sparkSvg(h.map((x) => x.massKg), "#a8ddb0", Math.max(STATE.tuning.startingMassKg, STATE.massKg))}
      </div>
      <div class="spark-card">
        <div class="spark-head"><span>COHESION / ARCHIVE</span><strong style="color:var(--coral)">${Math.round(STATE.cohesion)}% / ${Math.round(STATE.archiveIntegrity)}%</strong></div>
        ${sparkSvg(h.map((x) => x.cohesion), "#f2967e", 100)}
      </div>
    `;

    document.getElementById("leg-chronicle-list").innerHTML = STATE.route.slice(1).map((r) => `
      <div class="chronicle-row">
        <span><strong>Leg ${r.leg} → ${r.name}</strong> (${r.profile}, ${fmt(r.distanceLy, 1)} ly)</span>
        <span style="font-family:var(--font-mono);color:var(--gold)">+${fmt(r.earthYears, 1)}E / +${fmt(r.shipYears, 1)}S · ${r.outcome}</span>
      </div>
    `).join("") || `<div class="stat-sub">No legs committed yet. Plot your first burn from the Star Chart [1 / M].</div>`;

    const t = STATE.tuning;
    const tuneBox = document.getElementById("tuning-controls-view");
    tuneBox.innerHTML = `
      <div class="slider-row">
        <label><span>Starting Reaction Mass (new voyages)</span><strong id="val-start-mass">${t.startingMassKg} kg</strong></label>
        <input type="range" id="rng-start-mass" min="60" max="240" step="10" value="${t.startingMassKg}" />
      </div>
      <div class="slider-row">
        <label><span>Campaign Earth Horizon Target</span><strong id="val-horizon">${t.targetEarthYears} Earth yr</strong></label>
        <input type="range" id="rng-horizon" min="80" max="300" step="10" value="${t.targetEarthYears}" />
      </div>
      <div class="slider-row">
        <label><span>Volatile Harvest Multiplier</span><strong id="val-harvest">${fmt(t.harvestMult, 2)}×</strong></label>
        <input type="range" id="rng-harvest" min="0.5" max="2.0" step="0.1" value="${t.harvestMult}" />
      </div>
      <div class="slider-row">
        <label><span>Dilemma Cadence (every N legs)</span><strong id="val-cadence">Every ${t.dilemmaCadence} leg(s)</strong></label>
        <input type="range" id="rng-cadence" min="1" max="3" step="1" value="${t.dilemmaCadence}" />
      </div>
      <div style="margin-top:10px">
        <label for="playtest-notes" style="display:block;font-size:12px;color:var(--gold);margin-bottom:4px">Playtester Balance Notes (included in JSON report)</label>
        <textarea id="playtest-notes" class="notes-area" placeholder="e.g. Hard Push mass cost feels crisp, Drift needs slightly higher harvest reward…">${STATE.notes}</textarea>
      </div>
    `;

    document.getElementById("rng-start-mass").addEventListener("input", (e) => {
      STATE.tuning.startingMassKg = Number(e.target.value);
      document.getElementById("val-start-mass").textContent = `${STATE.tuning.startingMassKg} kg`;
    });
    document.getElementById("rng-horizon").addEventListener("input", (e) => {
      STATE.tuning.targetEarthYears = Number(e.target.value);
      document.getElementById("val-horizon").textContent = `${STATE.tuning.targetEarthYears} Earth yr`;
      renderTopBar();
    });
    document.getElementById("rng-harvest").addEventListener("input", (e) => {
      STATE.tuning.harvestMult = Number(e.target.value);
      document.getElementById("val-harvest").textContent = `${fmt(STATE.tuning.harvestMult, 2)}×`;
    });
    document.getElementById("rng-cadence").addEventListener("input", (e) => {
      STATE.tuning.dilemmaCadence = Number(e.target.value);
      document.getElementById("val-cadence").textContent = `Every ${STATE.tuning.dilemmaCadence} leg(s)`;
    });
    document.getElementById("playtest-notes").addEventListener("input", (e) => {
      STATE.notes = e.target.value;
    });
  }

  function renderActiveScreen() {
    if (STATE.activeScreen === "map") {
      renderStarMap();
      renderPlotterCard();
    } else if (STATE.activeScreen === "comms") {
      renderCommsScreen();
    } else if (STATE.activeScreen === "crew") {
      renderCrewScreen();
    } else if (STATE.activeScreen === "archive") {
      renderArchiveScreen();
    } else if (STATE.activeScreen === "telescope") {
      renderTelescopeScreen();
    } else if (STATE.activeScreen === "telemetry") {
      renderTelemetryScreen();
    }
  }

  function renderAll() {
    renderTopBar();
    renderActiveScreen();
  }

  // ---------- Event Wiring & Hotkeys ----------
  function bindStaticControls() {
    document.querySelectorAll(".dock-btn").forEach((btn) => {
      btn.addEventListener("click", () => switchScreen(btn.dataset.screen));
    });

    document.getElementById("preset-select").addEventListener("change", (e) => {
      initCampaign(e.target.value);
    });

    document.getElementById("btn-new-voyage").addEventListener("click", () => {
      initCampaign(STATE.presetId);
    });

    document.getElementById("btn-conclude").addEventListener("click", openPostMortem);
    document.getElementById("btn-tightbeam").addEventListener("click", sendTightbeam);
    document.getElementById("btn-copy-report").addEventListener("click", copyTuningReport);
    document.getElementById("btn-arrival-continue").addEventListener("click", afterArrivalContinue);
    document.getElementById("btn-pm-copy").addEventListener("click", copyTuningReport);
    document.getElementById("btn-pm-close").addEventListener("click", () => {
      document.getElementById("modal-postmortem").classList.add("hidden");
    });
    document.getElementById("btn-pm-restart").addEventListener("click", () => {
      document.getElementById("modal-postmortem").classList.add("hidden");
      initCampaign(STATE.presetId);
    });

    document.getElementById("map-filter-group").addEventListener("click", (e) => {
      const btn = e.target.closest(".chip");
      if (!btn || !btn.dataset.filter) return;
      STATE.mapFilter = btn.dataset.filter;
      document.querySelectorAll("#map-filter-group .chip").forEach((c) => c.classList.toggle("active", c === btn));
      renderStarMap();
    });

    document.getElementById("btn-toggle-plane").addEventListener("click", (e) => {
      STATE.mapPlane = STATE.mapPlane === "XY" ? "XZ" : "XY";
      e.target.textContent = `Plane: ${STATE.mapPlane}`;
      renderStarMap();
    });

    document.getElementById("ledger-sort-group").addEventListener("click", (e) => {
      const btn = e.target.closest(".chip");
      if (!btn || !btn.dataset.sort) return;
      STATE.ledgerSort = btn.dataset.sort;
      document.querySelectorAll("#ledger-sort-group .chip").forEach((c) => c.classList.toggle("active", c === btn));
      renderTelescopeScreen();
    });

    // Instant 0 ms Keyboard Hotkeys matching Strategy Command Dock
    window.addEventListener("keydown", (e) => {
      const tag = (e.target && e.target.tagName) || "";
      if (tag === "INPUT" || tag === "TEXTAREA" || tag === "SELECT") return;
      if (e.metaKey || e.ctrlKey || e.altKey) return;
      const k = e.key.toLowerCase();
      if (k === "1" || k === "m") switchScreen("map");
      else if (k === "2") switchScreen("comms");
      else if (k === "3" || k === "c") switchScreen("crew");
      else if (k === "4" || k === "a") switchScreen("archive");
      else if (k === "5" || k === "t") switchScreen("telescope");
      else if (k === "6") switchScreen("telemetry");
      else if (k === "escape") {
        document.getElementById("modal-postmortem").classList.add("hidden");
      }
    });
  }

  async function loadPack() {
    // Strictly relative URLs only (Tailscale reverse-proxy compatible)
    const candidates = ["./strategy_playtest_pack.json", "../../data/lab/strategy_playtest_pack.json"];
    for (const url of candidates) {
      try {
        const res = await fetch(url, { cache: "no-cache" });
        if (res.ok) return await res.json();
      } catch (_) {
        // try next relative path
      }
    }
    throw new Error("Could not load ./strategy_playtest_pack.json (run make strategy-playtest-gen)");
  }

  async function boot() {
    try {
      PACK = await loadPack();
      const sel = document.getElementById("preset-select");
      sel.innerHTML = PACK.presets.map((p) => `<option value="${p.id}">${p.name}</option>`).join("");
      sel.value = "stapledon";
      bindStaticControls();
      initCampaign("stapledon", PACK.seed || 42);
    } catch (err) {
      document.getElementById("campaign-subtitle").textContent = String(err.message || err);
    }
  }

  window.addEventListener("DOMContentLoaded", boot);
})();
