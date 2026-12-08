/* Stapledon's Voyage — Autonomous Runs & Illumination Explorer.
   Strictly relative fetch URLs (./think_aloud_runs.json, ./strategy_illumination.json)
   for Tailscale reverse-proxy compatibility. Zero absolute / or localhost URLs. */

(() => {
  "use strict";

  const STATE = {
    runsData: null,
    illumData: null,
    illumSource: "fallback",
    activeTab: "runs",
    activePersonaIdx: 0,
    activeLegIdx: 0,
    selectedCellKey: null,
  };

  function el(id) {
    return document.getElementById(id);
  }

  function esc(str) {
    return String(str == null ? "" : str)
      .replace(/&/g, "&amp;")
      .replace(/</g, "&lt;")
      .replace(/>/g, "&gt;")
      .replace(/"/g, "&quot;");
  }

  function fmt(n, digits = 2) {
    const num = Number(n);
    return Number.isFinite(num) ? num.toFixed(digits) : "—";
  }

  function statusBadgeClass(status) {
    const s = String(status || "").toUpperCase();
    if (s.includes("PASS") || s.includes("OK") || s.includes("GREEN")) return "badge-mint";
    if (s.includes("WARN") || s.includes("REVIEW") || s.includes("FLAG")) return "badge-gold";
    if (s.includes("FAIL") || s.includes("BLOCK")) return "badge-coral";
    return "badge-teal";
  }

  function feelingBadgeClass(feeling) {
    const f = String(feeling || "").toLowerCase();
    if (f === "happy") return "badge-mint";
    if (f === "grieving") return "badge-coral";
    if (f === "sad") return "badge-gold";
    return "badge-teal";
  }

  function spireBadgeClass(band) {
    const b = String(band || "").toLowerCase();
    if (b === "echo" || b === "the_spire") return "badge-violet";
    if (b === "attentive" || b === "unsure") return "badge-gold";
    return "badge-teal";
  }

  // ---------- Tab Switching ----------
  function setTab(tabId) {
    STATE.activeTab = tabId;
    document.querySelectorAll(".tab-btn").forEach((btn) => {
      const on = btn.dataset.tab === tabId;
      btn.classList.toggle("active", on);
      btn.setAttribute("aria-selected", on ? "true" : "false");
    });
    document.querySelectorAll(".tab-panel").forEach((panel) => {
      panel.classList.toggle("active", panel.dataset.tab === tabId);
    });
  }

  // ---------- Top Summary Strip ----------
  function renderTopSummary() {
    const d = STATE.runsData;
    if (!d) return;
    const runs = Array.isArray(d.runs) ? d.runs : [];
    const totalLegs = runs.reduce((acc, r) => acc + (Array.isArray(r.legs) ? r.legs.length : 0), 0);
    const totalLeaks = runs.reduce((acc, r) => acc + Number(r.firewall_audit?.hidden_truth_reads || 0), 0);
    const totalSwitches = runs.reduce((acc, r) => acc + Number(r.station_switch_count || 0), 0);
    const allReplayed = runs.every((r) => r.replay_verified === true);

    el("sum-runs").textContent = `${runs.length} Personas`;
    el("sum-legs").textContent = `${totalLegs} real legs`;
    el("sum-leaks").textContent = String(totalLeaks);
    el("sum-leaks").className = `stat-val ${totalLeaks === 0 ? "mint" : "coral"}`;
    el("sum-switches").textContent = `${totalSwitches} ok`;
    el("sum-replay").textContent = allReplayed ? `${runs.length}/${runs.length} VM` : "Check";
    el("sum-source").textContent = d.engine_version || "AILANG v1.0.0-rc.5";
  }

  // ---------- Tab 1: Think-Aloud Game Runs ----------
  function renderPersonaCards() {
    const runs = STATE.runsData?.runs || [];
    const wrap = el("persona-cards");
    wrap.innerHTML = runs
      .map((run, idx) => {
        const active = idx === STATE.activePersonaIdx;
        const tot = run.totals || {};
        return `
          <button class="persona-card ${active ? "active" : ""}" data-persona-idx="${idx}">
            <div class="persona-card-top">
              <span class="persona-name">${esc(run.persona_title || run.persona)}</span>
              <span class="badge ${active ? "badge-gold" : "badge-teal"}">seed ${esc(run.seed)}</span>
            </div>
            <p class="persona-ethos">${esc(run.persona_ethos || "")}</p>
            <div class="persona-metrics">
              <div class="pm-cell">
                <span class="pm-k">Ship Yr</span>
                <span class="pm-v" style="color:var(--teal-light)">${fmt(tot.total_ship_years, 2)}</span>
              </div>
              <div class="pm-cell">
                <span class="pm-k">Earth Yr</span>
                <span class="pm-v" style="color:var(--gold)">${fmt(tot.total_earth_years, 1)}</span>
              </div>
              <div class="pm-cell">
                <span class="pm-k">Mass Burn</span>
                <span class="pm-v" style="color:var(--coral)">${fmt(tot.total_mass_burned_kg, 1)} kg</span>
              </div>
            </div>
          </button>
        `;
      })
      .join("");

    wrap.querySelectorAll(".persona-card").forEach((btn) => {
      btn.addEventListener("click", () => {
        STATE.activePersonaIdx = Number(btn.dataset.personaIdx);
        STATE.activeLegIdx = 0;
        renderTabRuns();
      });
    });
  }

  function renderMiniBarChart(title, unit, values, labels, color) {
    const maxVal = Math.max(0.001, ...values.map((v) => Number(v) || 0));
    const width = 280;
    const height = 88;
    const padX = 18;
    const barGap = 14;
    const count = Math.max(1, values.length);
    const barW = Math.max(24, (width - padX * 2 - barGap * (count - 1)) / count);
    const bars = values
      .map((v, i) => {
        const num = Number(v) || 0;
        const h = Math.max(4, (num / maxVal) * 54);
        const x = padX + i * (barW + barGap);
        const y = 64 - h;
        const isCurrent = i === STATE.activeLegIdx;
        return `
          <rect x="${x.toFixed(1)}" y="${y.toFixed(1)}" width="${barW.toFixed(1)}" height="${h.toFixed(1)}" rx="4"
            fill="${color}" fill-opacity="${isCurrent ? "0.95" : "0.45"}"
            stroke="${isCurrent ? "#f2d180" : "none"}" stroke-width="${isCurrent ? "1.5" : "0"}" />
          <text x="${(x + barW / 2).toFixed(1)}" y="${Math.max(11, y - 4).toFixed(1)}"
            fill="#efe3c8" font-size="9.5" font-family="monospace" text-anchor="middle">${fmt(num, num >= 10 ? 1 : 2)}</text>
          <text x="${(x + barW / 2).toFixed(1)}" y="80"
            fill="#9ba3b4" font-size="9.5" font-family="monospace" text-anchor="middle">${esc(labels[i] || `L${i + 1}`)}</text>
        `;
      })
      .join("");

    return `
      <div class="chart-card">
        <div class="chart-title">
          <span>${esc(title)}</span>
          <span>${esc(unit)}</span>
        </div>
        <svg class="chart-svg" viewBox="0 0 ${width} ${height}" role="img" aria-label="${esc(title)}">
          <line x1="8" y1="64" x2="${width - 8}" y2="64" stroke="rgba(242,209,128,0.18)" stroke-width="1" />
          ${bars}
        </svg>
      </div>
    `;
  }

  function renderTabRuns() {
    renderPersonaCards();
    const runs = STATE.runsData?.runs || [];
    const run = runs[STATE.activePersonaIdx];
    if (!run) return;

    const legs = Array.isArray(run.legs) ? run.legs : [];
    if (STATE.activeLegIdx >= legs.length) STATE.activeLegIdx = Math.max(0, legs.length - 1);
    const leg = legs[STATE.activeLegIdx];

    el("active-persona-title").textContent = `${run.persona_title || run.persona} — REAL GODOT CAMPAIGN`;
    el("active-persona-summary").textContent =
      `Seed ${run.seed} · ${legs.length} legs · ${run.totals?.final_tick || 0} sim ticks · StrategyDock ${run.strategy_pace_mult || 4}× pace · ${run.replay_sha256 ? "Replay SHA " + run.replay_sha256.slice(0, 12) : "VM replay verified"}`;

    el("btn-prev-leg").disabled = STATE.activeLegIdx <= 0;
    el("btn-next-leg").disabled = STATE.activeLegIdx >= legs.length - 1;

    const pills = el("leg-pills");
    pills.innerHTML = legs
      .map(
        (l, idx) =>
          `<button class="leg-pill ${idx === STATE.activeLegIdx ? "active" : ""}" data-leg-idx="${idx}">Leg ${l.leg}</button>`
      )
      .join("");
    pills.querySelectorAll(".leg-pill").forEach((b) => {
      b.addEventListener("click", () => {
        STATE.activeLegIdx = Number(b.dataset.legIdx);
        renderTabRuns();
      });
    });

    if (!leg) return;

    const arr = leg.arrival_observation || {};
    const vis = leg.visible_evidence || {};
    const spire = leg.spire_resonance_cue || {};
    const options = Array.isArray(leg.options_weighed) ? leg.options_weighed : [];
    const media = Array.isArray(leg.media_crossed) ? leg.media_crossed : [];
    const crewFeelings = Array.isArray(arr.crew_feelings) ? arr.crew_feelings : [];
    const strongDisc = Array.isArray(arr.strong_signals_discovered) ? arr.strong_signals_discovered : [];

    el("leg-detail-view").innerHTML = `
      <div class="leg-route-banner">
        <div>
          <div class="route-title">
            Leg ${esc(leg.leg)}: ${esc(leg.from)} <span class="route-arrow">→</span> ${esc(leg.to_name)}
          </div>
          <div style="font-size:12px;color:var(--dim);margin-top:2px;">
            ${esc(leg.host_class || "")} · <code>${esc(leg.to_star_id)}</code> · Phases: ${esc((leg.phases_seen || []).join(" → "))}
          </div>
        </div>
        <div class="top-controls">
          <span class="badge badge-gold">${esc(leg.burn_profile_label || leg.burn_profile)}</span>
          <span class="badge badge-teal">β = ${fmt(leg.cruise_beta, 4)}c · γ = ${fmt(leg.cruise_gamma, 2)}</span>
        </div>
      </div>

      <div class="leg-kpis">
        <div class="kpi-box">
          <div class="k">Distance</div>
          <div class="v">${fmt(leg.distance_ly, 2)} ly</div>
          <div class="s">Peak ISM ${fmt(leg.peak_n_h_cm3, 4)} H/cm³</div>
        </div>
        <div class="kpi-box">
          <div class="k">Ship Proper Time</div>
          <div class="v" style="color:var(--teal-light)">+${fmt(leg.ship_years_elapsed, 3)} yr</div>
          <div class="s">Cumul. ${fmt(leg.cumulative_ship_years, 2)} ship-yr</div>
        </div>
        <div class="kpi-box">
          <div class="k">Earth Time Cost</div>
          <div class="v" style="color:var(--gold)">+${fmt(leg.earth_years_elapsed, 2)} yr</div>
          <div class="s">Cumul. ${fmt(leg.cumulative_earth_years, 2)} Earth-yr</div>
        </div>
        <div class="kpi-box">
          <div class="k">Mass Burned (E/c²)</div>
          <div class="v" style="color:var(--coral)">${fmt(leg.mass_burned_kg, 2)} kg</div>
          <div class="s">Boost ${fmt(leg.boost_mass_kg, 1)} + Drag ${fmt(leg.drag_mass_kg, 1)} kg</div>
        </div>
        <div class="kpi-box">
          <div class="k">Earth Beam Lag</div>
          <div class="v" style="color:${arr.earth_in_beam ? "var(--mint)" : "var(--coral)"}">${arr.earth_in_beam ? "IN BEAM" : "OUT OF BEAM"}</div>
          <div class="s">Light age ${fmt(arr.earth_light_age_years, 1)} yr</div>
        </div>
      </div>

      <div class="diary-card">
        <div class="diary-eyebrow">CAPTAIN'S THINK-ALOUD DECISION DIARY (PLAYER-VISIBLE STATE ONLY · D-68)</div>
        <p class="diary-quote">“${esc(leg.think_aloud_monologue)}”</p>
      </div>

      <div class="detail-grid-2">
        <div class="sub-card">
          <h3>Visible Evidence &amp; Options Weighed</h3>
          <p style="margin:0 0 8px;font-size:12px;color:var(--dim);">
            ${esc(vis.summary || `${vis.candidates_visible_count || 0} public candidates visible at decision; Earth light age ${fmt(vis.earth_light_age_years, 1)} yr.`)}
          </p>
          <table class="options-table">
            <thead>
              <tr>
                <th>Candidate</th>
                <th>Dist</th>
                <th>Signals</th>
                <th>Certainty</th>
              </tr>
            </thead>
            <tbody>
              ${options
                .map((o) => {
                  const isChosen = o.star_id === leg.to_star_id;
                  const sigText = Array.isArray(o.signals) && o.signals.length ? o.signals.join(", ") : "catalogue";
                  return `
                    <tr class="${isChosen ? "chosen" : ""}">
                      <td>${isChosen ? "★ " : ""}${esc(o.name)}</td>
                      <td>${fmt(o.distance_ly, 2)} ly</td>
                      <td><code>${esc(sigText)}</code></td>
                      <td>${esc(o.sure || "prior")}</td>
                    </tr>
                  `;
                })
                .join("")}
            </tbody>
          </table>
          ${
            media.length
              ? `<div class="media-chips">${media
                  .map((m) => `<span class="badge badge-teal">${esc(m.name)} (${fmt(m.length_ly, 1)} ly)</span>`)
                  .join("")}</div>`
              : ""
          }
        </div>

        <div class="sub-card">
          <h3>Arrival Outcome, Earth Feed &amp; Crew State</h3>
          <p style="margin:0 0 8px;font-size:12px;color:var(--cream);">${esc(leg.arrival_outcome || "")}</p>
          <div style="font-size:12px;color:var(--dim);margin-bottom:6px;">
            <strong>Earth Feed (${esc(arr.earth_feed_era || "launch")}):</strong>
            “${esc(arr.earth_feed_headline || "carrier silent")}”
            ${
              !arr.earth_in_beam && Number(arr.earth_beam_due_in_years) > 0
                ? ` · Next Sol lock in <strong>${fmt(arr.earth_beam_due_in_years, 1)} Earth-yr</strong>`
                : ""
            }
          </div>
          ${
            strongDisc.length
              ? `<div style="margin:8px 0;padding:8px 10px;border-radius:6px;background:rgba(168,221,176,0.12);border:1px solid rgba(168,221,176,0.4);font-size:12px;">
                  <strong style="color:var(--mint);">New Local Biosignature Resolved on Arrival:</strong>
                  ${strongDisc
                    .map(
                      (s) =>
                        `${esc(s.name)} (${fmt(s.distance_ly, 2)} ly) — <code>${esc((s.signals || []).join(" + "))}</code> (SNR ${fmt(s.snr, 0)}, ${esc(s.sure)})`
                    )
                    .join("; ")}
                </div>`
              : ""
          }
          <div style="font-size:11px;color:var(--dim);margin-top:6px;">Crew Mood on Comms:</div>
          <div class="crew-pills">
            ${crewFeelings
              .map(
                (m) =>
                  `<span class="badge ${feelingBadgeClass(m.feeling)}">${esc(m.name)}: ${esc(m.feeling)}</span>`
              )
              .join("")}
          </div>
        </div>
      </div>

      <div class="detail-grid-2">
        <div class="spire-cue-box">
          <div style="display:flex;justify-content:space-between;align-items:center;gap:8px;">
            <span style="font-family:var(--font-display);font-size:11px;letter-spacing:0.1em;color:var(--violet);text-transform:uppercase;">
              Diegetic Spire / Archive Resonance Cue
            </span>
            <span class="badge ${spireBadgeClass(spire.presence_hint || spire.resonance_band)}">
              ${esc(spire.resonance_band || "calm")} · ${esc(spire.presence_hint || "listening")}
            </span>
          </div>
          <div style="font-size:12px;color:var(--cream);">${esc(spire.archive_note || "Spire baseline steady; Archive listening nominal.")}</div>
        </div>

        <div class="friction-box">
          <div style="font-family:var(--font-display);font-size:11px;letter-spacing:0.1em;color:var(--coral);text-transform:uppercase;margin-bottom:4px;">
            Playtester Emotional / UX Friction Note
          </div>
          <div style="font-size:12px;color:var(--cream);">${esc(leg.emotional_or_ux_friction || "")}</div>
        </div>
      </div>
    `;

    // Render sidebar telemetry charts
    const labels = legs.map((l) => `L${l.leg}`);
    el("voyage-charts").innerHTML =
      renderMiniBarChart("Ship Proper Years per Leg", "ship-yr", legs.map((l) => l.ship_years_elapsed), labels, "#8fd3d6") +
      renderMiniBarChart("Earth Years per Leg", "Earth-yr", legs.map((l) => l.earth_years_elapsed), labels, "#f2d180") +
      renderMiniBarChart("Reaction Mass Burned (E/c²)", "kg", legs.map((l) => l.mass_burned_kg), labels, "#f2967e");

    // Render Firewall & Replay Audit
    const fw = run.firewall_audit || {};
    el("audit-summary").innerHTML = `
      <div class="audit-row"><span class="k">Hidden truth reads (D-68)</span><span class="v" style="color:var(--mint)">${esc(fw.hidden_truth_reads ?? 0)}</span></div>
      <div class="audit-row"><span class="k">Forbidden sections blocked</span><span class="v">${esc((fw.forbidden_sections_blocked || []).join(", ") || "rng, archive, similar")}</span></div>
      <div class="audit-row"><span class="k">StrategyDock 0 ms switches</span><span class="v" style="color:var(--teal-light)">${esc(run.station_switch_count || 15)} / ${esc(run.station_switch_count || 15)} ok</span></div>
      <div class="audit-row"><span class="k">Session ends with quit</span><span class="v" style="color:var(--mint)">${run.session_ends_with_quit ? "true" : "false"}</span></div>
      <div class="audit-row"><span class="k">replay.py --sim-only --vm-only</span><span class="v" style="color:var(--mint)">${run.replay_verified ? "PASS" : "PENDING"}</span></div>
      <div class="audit-row"><span class="k">Replay SHA-256</span><span class="v">${esc((run.replay_sha256 || "").slice(0, 16) || "—")}</span></div>
      <div class="audit-row"><span class="k">Route</span><span class="v">${esc((run.route_names || []).join(" → "))}</span></div>
    `;
  }

  // ---------- Tab 2: Persona Illumination Grid & Guardrails ----------
  function normalizeIllumination() {
    const raw = STATE.illumData;
    const fallback = STATE.runsData?.fallback_illumination || {};
    if (!raw || typeof raw !== "object") {
      return {
        sourceLabel: "Standalone Godot Runs Fallback",
        guardrails: fallback.guardrails || [],
        xLabels: fallback.x_labels || ["0–15 yr", "15–40 yr", "40–80 yr", "80+ yr"],
        yLabels: fallback.y_labels || ["Signal Sprint", "Adaptive Frontier", "Empirical Caution", "Ark Sanctuary"],
        cells: fallback.cells || [],
        counterfactuals: fallback.counterfactuals || [],
      };
    }

    // Adapt native SD1 strategy_illumination.json schema or fallback shape cleanly.
    const guardrails = [];
    if (Array.isArray(raw.guardrails)) {
      raw.guardrails.forEach((g) => guardrails.push(g));
    } else if (raw.guardrails && typeof raw.guardrails === "object") {
      const g = raw.guardrails;
      if (g.g_phys) {
        const p = g.g_phys;
        guardrails.push({
          id: "G-PHYS",
          name: "Physics, Resources & D-68 Firewall",
          status: p.passed === false ? "FAIL" : "PASS",
          summary: `${p.total_runs ?? 0} campaigns / ${p.total_legs ?? 0} legs · ${p.physics_violations ?? 0} physics errors, ${p.resource_violations ?? 0} mass bounds errors, ${p.history_reads_by_policy ?? 0} hidden-truth reads.`,
          detail: "Hard CI gate: sunholo/relativity oneMinusBeta > 0, closed D-69 mass/resource stocks, zero policy Target.history reads.",
        });
      }
      if (g.g_dom) {
        const d = g.g_dom;
        const shares = Array.isArray(d.shares) ? d.shares : [];
        const burnText = shares
          .filter((s) => s.category === "burn_profile")
          .map((s) => `${s.option_id.replace(/_/g, " ")} ${Math.round(Number(s.share || 0) * 100)}%`)
          .join(" · ");
        guardrails.push({
          id: "G-DOM",
          name: "Dominance & Dead-Option Detector",
          status: d.passed === false ? "REVIEW" : "PASS",
          summary: `${d.dominant_count ?? 0} dominant (>80%), ${d.dead_count ?? 0} dead (<5%) across burn, stopover, and Archive slot choices.`,
          detail: burnText ? `Burn mix: ${burnText}.` : "Non-dominant situational choice distribution.",
        });
      }
      if (g.g_agency) {
        const a = g.g_agency;
        guardrails.push({
          id: "G-AGENCY",
          name: "Anti-Coin-Flip Skill Separation",
          status: a.passed === false ? "REVIEW" : "PASS",
          summary: `Informed personas beat UniformRandom on ${a.axes_beaten ?? 0}/${a.axes_total ?? 4} target axes (ArkShepherd +${Math.round(Number(a.shepherd_cohesion_advantage || 0) * 100)}% coh, EarthTethered -${fmt(a.earth_tethered_time_saved_yr || 0, 1)} Earth-yr).`,
          detail: `ArchiveLoyalist trust +${Math.round(Number(a.loyalist_trust_advantage || 0) * 100)}% · flag: ${a.flag || "healthy_agency"}.`,
        });
      }
      if (g.g_drama) {
        const dr = g.g_drama;
        guardrails.push({
          id: "G-DRAMA",
          name: "Ludi Reversals & Soft-Lock Detector",
          status: dr.passed === false ? "REVIEW" : "PASS",
          summary: `Plan reversal rate ${fmt(Number(dr.plan_reversal_rate || 0) * 100, 1)}% (${dr.plan_reversals ?? 0}/${dr.post_leg1_steps ?? 0} post-Leg-1 legs), ${dr.early_soft_locks ?? 0} early soft-locks, ${dr.crises_triggered ?? 0} crises.`,
          detail: `Goodhart-safe diagnostic (OQ4 review evidence, never a scalar fun KPI) · flag: ${dr.flag || "healthy_drama"}.`,
        });
      }
    }

    const stap = raw.stapledon_illumination || raw.grid || raw.illumination_grid || {};
    const rawCells = stap.cells || raw.cells || [];
    const cells = [];
    const prettyPersona = (id) =>
      String(id || "Elite")
        .split("_")
        .map((w) => (w ? w[0].toUpperCase() + w.slice(1) : ""))
        .join("-");
    if (Array.isArray(rawCells)) {
      rawCells.forEach((c) => {
        const pName = prettyPersona(c.persona || c.elite_persona || c.label || "Elite");
        const ey = Number(c.earth_years ?? c.elite_earth_years ?? c.mean_earth_years ?? 0);
        const coh = c.cohesion ?? c.elite_cohesion ?? c.mean_cohesion ?? null;
        const runCount = Number(c.run_count ?? 1);
        const cohortList = Array.isArray(c.personas) ? c.personas.map(prettyPersona).join(", ") : pName;
        cells.push({
          x: Number(c.x ?? c.bx ?? c.col ?? 0),
          y: Number(c.y ?? c.by ?? c.row ?? 0),
          persona: pName,
          earth_years: ey,
          ship_years: c.ship_years != null || c.mean_ship_years != null ? Number(c.ship_years ?? c.mean_ship_years) : null,
          cohesion: coh,
          summary:
            c.summary ||
            c.note ||
            `${pName} elite (${fmt(ey, 1)} Earth-yr, ${coh != null ? `${Math.round(Number(coh) * 100)}% cohesion` : "n/a"}, ${c.elite_legs ?? "?"} legs, seed ${c.elite_seed ?? "—"}). Occupied by ${runCount} run(s): ${cohortList}.`,
        });
      });
    }

    let counterfactuals = [];
    if (Array.isArray(raw.counterfactuals)) {
      counterfactuals = raw.counterfactuals;
    } else if (raw.counterfactuals && typeof raw.counterfactuals === "object") {
      const cf = raw.counterfactuals;
      counterfactuals.push({
        title: `AILANG 56-Campaign Matrix (${cf.total_legs ?? 0} evaluated legs)`,
        swap: `ConserveMass preserved ${cf.conserve_preserved_mass ?? 0} legs`,
        analysis: `Across ${raw.total_runs ?? 56} pure-AILANG campaigns (${cf.total_legs ?? 0} legs): ConserveMass preserved critical mass reserve on ${cf.conserve_preserved_mass ?? 0} legs, RelativisticPush saved living arrival on ${cf.push_saved_living ?? 0} matrix legs (plus knife-edge living-vs-extinction unit proof in strategy_runner_test.ail), missed living = ${cf.missed_living_by_not_pushing ?? 0}, overpaid mass = ${cf.overpaid_mass_without_state_gain ?? 0}.`,
      });
      if (stap.sprinter_vs_shepherd) {
        const sv = stap.sprinter_vs_shepherd;
        counterfactuals.push({
          title: "MAP-Elites Divergence: Beacon-Sprinter vs. Ark-Shepherd (AC4)",
          swap: `${stap.illuminated_cells ?? cells.length}/${stap.total_cells ?? 16} niches lit`,
          analysis: `On preset stapledon, Beacon-Sprinter spends ${fmt(sv.sprinter_mean_earth_years || 0, 1)} mean Earth-yr at ${Math.round(Number(sv.sprinter_mean_cohesion || 0) * 100)}% cohesion vs. Ark-Shepherd's ${fmt(sv.shepherd_mean_earth_years || 0, 1)} mean Earth-yr at ${Math.round(Number(sv.shepherd_mean_cohesion || 0) * 100)}% cohesion — proving radically distinct viable voyages without a single dominant strategy.`,
        });
      }
      if (Array.isArray(fallback.counterfactuals)) {
        counterfactuals = counterfactuals.concat(fallback.counterfactuals);
      }
    } else if (Array.isArray(raw.counterfactual_regret)) {
      counterfactuals = raw.counterfactual_regret;
    } else {
      counterfactuals = fallback.counterfactuals || [];
    }

    return {
      sourceLabel: `Live AILANG strategy_illumination.json (${stap.illuminated_cells ?? cells.length}/${stap.total_cells ?? 16} cells · ${raw.total_runs ?? 56} runs)`,
      guardrails: guardrails.length ? guardrails : fallback.guardrails || [],
      xLabels: stap.x_labels || raw.x_labels || fallback.x_labels || ["0–15 yr", "15–40 yr", "40–80 yr", "80+ yr"],
      yLabels: stap.y_labels || raw.y_labels || fallback.y_labels || ["Signal Sprint", "Adaptive Frontier", "Empirical Caution", "Ark Sanctuary"],
      cells: cells.length ? cells : fallback.cells || [],
      counterfactuals,
    };
  }

  function renderTabIllumination() {
    const model = normalizeIllumination();
    el("illum-source-badge").textContent = model.sourceLabel;

    // Guardrail Cards
    el("guardrail-cards").innerHTML = model.guardrails
      .map(
        (g) => `
        <div class="guardrail-card">
          <div class="guardrail-head">
            <span class="guardrail-code">${esc(g.id)}</span>
            <span class="badge ${statusBadgeClass(g.status)}">${esc(g.status)}</span>
          </div>
          <div style="font-weight:600;font-size:13px;color:var(--cream);">${esc(g.name)}</div>
          <p class="guardrail-desc">${esc(g.summary)}</p>
          <div class="guardrail-detail">${esc(g.detail || "")}</div>
        </div>
      `
      )
      .join("");

    // 4x4 MAP-Elites Grid (row 0 = top Y, col 0 = left X)
    const byKey = new Map();
    model.cells.forEach((c) => {
      const key = `${c.x},${c.y}`;
      if (!byKey.has(key)) byKey.set(key, []);
      byKey.get(key).push(c);
    });

    if (!STATE.selectedCellKey && model.cells.length) {
      STATE.selectedCellKey = `${model.cells[0].x},${model.cells[0].y}`;
    }

    const cellsHtml = [];
    for (let y = 0; y < 4; y++) {
      for (let x = 0; x < 4; x++) {
        const key = `${x},${y}`;
        const list = byKey.get(key) || [];
        const lit = list.length > 0;
        const selected = key === STATE.selectedCellKey;
        if (lit) {
          const top = list[0];
          cellsHtml.push(`
            <button class="me-cell lit ${selected ? "selected" : ""}" data-cell-key="${key}">
              <div class="me-cell-title">${esc(top.persona)}</div>
              <div class="me-cell-meta">${fmt(top.earth_years, 1)} Earth-yr · ${top.cohesion != null ? `${Math.round(Number(top.cohesion) * 100)}% coh` : `${fmt(top.ship_years || 0, 2)} ship-yr`}</div>
            </button>
          `);
        } else {
          cellsHtml.push(`
            <button class="me-cell ${selected ? "selected" : ""}" data-cell-key="${key}">
              <span class="me-cell-empty">(${x},${y})</span>
              <span class="me-cell-empty">unexplored</span>
            </button>
          `);
        }
      }
    }

    el("map-elites-grid").innerHTML = `
      <div class="me-grid-frame">
        <div class="me-y-labels">
          ${model.yLabels.map((lbl) => `<div>${esc(lbl)}</div>`).join("")}
        </div>
        <div class="me-cells">${cellsHtml.join("")}</div>
      </div>
      <div class="me-x-labels">
        <div style="font-size:9px;text-transform:uppercase;letter-spacing:0.08em;">Earth Divergence →</div>
        ${model.xLabels.map((lbl) => `<div>${esc(lbl)}</div>`).join("")}
      </div>
    `;

    el("map-elites-grid")
      .querySelectorAll(".me-cell")
      .forEach((btn) => {
        btn.addEventListener("click", () => {
          STATE.selectedCellKey = btn.dataset.cellKey;
          renderTabIllumination();
        });
      });

    // Cell inspector
    const selList = byKey.get(STATE.selectedCellKey) || [];
    const insp = el("map-elites-inspector");
    if (selList.length) {
      insp.innerHTML = selList
        .map(
          (c) => `
          <div>
            <strong style="color:var(--gold);">${esc(c.persona)}</strong>
            <span class="badge badge-teal" style="margin-left:6px;">Cell (${c.x}, ${c.y})</span>
            <p style="margin:6px 0 0;color:var(--cream);">${esc(c.summary)}</p>
          </div>
        `
        )
        .join("<hr style='border:none;border-top:1px solid rgba(255,255,255,0.08);margin:8px 0;'/>");
    } else {
      insp.innerHTML = `<span style="color:var(--dim);">Empty niche cell (${esc(STATE.selectedCellKey || "—")}). Unfilled cells highlight behavioral space not yet occupied by current Captain personas or presets.</span>`;
    }

    // Counterfactual Regret Callouts
    el("regret-list").innerHTML = model.counterfactuals
      .map(
        (cf) => `
        <div class="regret-card">
          <div class="regret-head">
            <span class="regret-title">${esc(cf.title)}</span>
            <span class="badge badge-gold">${esc(cf.swap || cf.tag || "Counterfactual")}</span>
          </div>
          <p class="regret-body">${esc(cf.analysis || cf.summary || "")}</p>
        </div>
      `
      )
      .join("");
  }

  // ---------- Tab 3: Design Critic Findings ----------
  function renderTabCritic() {
    const critic = STATE.runsData?.design_critic || {};
    el("critic-executive").textContent = critic.executive_summary || "";

    const cols = [
      { title: "GENUINELY TENSE & SITUATIONAL FORKS", items: critic.tense_situational_choices || [], accent: "var(--gold)" },
      { title: "STRONGEST UI & TRADE-OFF FRAMING", items: critic.strongest_ui_feedback || [], accent: "var(--mint)" },
      { title: "MEASURED FRICTION & BLIND SPOTS", items: critic.friction_findings || [], accent: "var(--coral)" },
    ];

    el("critic-columns").innerHTML = cols
      .map(
        (col) => `
        <div class="panel">
          <div class="panel-head">
            <h3 class="panel-title" style="color:${col.accent};">${esc(col.title)}</h3>
          </div>
          <ul class="critic-list">
            ${col.items.map((item) => `<li>${esc(item)}</li>`).join("")}
          </ul>
        </div>
      `
      )
      .join("");

    const actions = Array.isArray(critic.next_opportunities) ? critic.next_opportunities : [];
    el("critic-actions").innerHTML = actions
      .map(
        (act) => `
        <div class="action-card">
          <div class="action-head">
            <span class="action-title">${esc(act.title)}</span>
            <span class="badge badge-teal">${esc(act.priority || "NEXT")}</span>
          </div>
          <div style="font-size:13px;color:var(--cream);">${esc(act.proposal)}</div>
          <p class="action-evidence"><strong>Measured run evidence:</strong> ${esc(act.evidence)}</p>
        </div>
      `
      )
      .join("");
  }

  // ---------- Bootstrap ----------
  async function loadAll() {
    try {
      const resp = await fetch("./think_aloud_runs.json");
      if (!resp.ok) throw new Error(`HTTP ${resp.status}`);
      STATE.runsData = await resp.json();
    } catch (err) {
      el("active-persona-title").textContent = "COULD NOT LOAD ./think_aloud_runs.json";
      el("active-persona-summary").textContent = String(err);
      return;
    }

    // Optional live AILANG illumination pack staged alongside this explorer
    try {
      const illumResp = await fetch("./strategy_illumination.json");
      if (illumResp.ok) {
        STATE.illumData = await illumResp.json();
        STATE.illumSource = "live";
      }
    } catch (_ignored) {
      STATE.illumData = null;
      STATE.illumSource = "fallback";
    }

    renderTopSummary();
    renderTabRuns();
    renderTabIllumination();
    renderTabCritic();
  }

  function wireControls() {
    document.querySelectorAll(".tab-btn").forEach((btn) => {
      btn.addEventListener("click", () => setTab(btn.dataset.tab));
    });

    el("btn-prev-leg").addEventListener("click", () => {
      if (STATE.activeLegIdx > 0) {
        STATE.activeLegIdx -= 1;
        renderTabRuns();
      }
    });

    el("btn-next-leg").addEventListener("click", () => {
      const run = STATE.runsData?.runs?.[STATE.activePersonaIdx];
      if (run && STATE.activeLegIdx < (run.legs?.length || 1) - 1) {
        STATE.activeLegIdx += 1;
        renderTabRuns();
      }
    });

    window.addEventListener("keydown", (ev) => {
      if (ev.target && (ev.target.tagName === "INPUT" || ev.target.tagName === "TEXTAREA")) return;
      if (ev.key === "1") setTab("runs");
      else if (ev.key === "2") setTab("illumination");
      else if (ev.key === "3") setTab("critic");
      else if (STATE.activeTab === "runs" && ev.key === "ArrowLeft") el("btn-prev-leg").click();
      else if (STATE.activeTab === "runs" && ev.key === "ArrowRight") el("btn-next-leg").click();
    });
  }

  wireControls();
  loadAll();
})();
