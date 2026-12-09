(async function () {
  const DATA_URLS = ["./inner_outer_runs.json", "../../data/lab/inner_outer_runs.json"];
  let data = null;
  for (const url of DATA_URLS) {
    try {
      const resp = await fetch(url);
      if (resp.ok) {
        data = await resp.json();
        break;
      }
    } catch (_err) {
      // try fallback
    }
  }
  if (!data) {
    document.getElementById("kpi-grid").innerHTML =
      '<div class="kpi"><div class="kpi-label">Error</div><div class="kpi-val coral">Missing inner_outer_runs.json</div></div>';
    return;
  }

  const f2 = (n) => Number(n || 0).toFixed(2);
  const f3 = (n) => Number(n || 0).toFixed(3);
  const pct = (n) => (Number(n || 0) * 100).toFixed(1) + "%";

  const sp = data.summary.select_peaceful;
  const sf = data.summary.select_fractured;

  const kpis = [
    { label: "Paired Wins", val: `${data.peace_dividend_pairs_won} / ${data.paired_comparisons}`, cls: "mint", sub: "Identical seeds won by Peaceful Civic" },
    { label: "Earth Readiness (P vs F)", val: `${f3(sp.mean_earth_salvation_readiness)} vs ${f3(sf.mean_earth_salvation_readiness)}`, cls: "teal", sub: "ModeSelect mean Sol salvation score" },
    { label: "Relay Leagues (P / F)", val: `${sp.total_leagues} / ${sf.total_leagues}`, cls: "mint", sub: `${sp.total_relay_beams_to_sol} Sol beams from Leagues` },
    { label: "Fractured Escalation", val: `${sf.total_political_murders} murders · ${sf.total_mutiny_coups} coups`, cls: "coral", sub: `${sf.total_rogue_broadcasts} rogues · ${sf.total_wars_triggered + sf.total_induced_ecocides} wars/ecocides` },
    { label: "D-11 External Mass", val: `${Number(data.max_external_mass_kg).toFixed(1)} kg`, cls: "ochre", sub: "Zero physical cargo crosses the wall" },
    { label: "Gate 7 G-DOM / MAP", val: `${data.gdom_passed ? "PASS" : "FAIL"} · ${data.map_elites_illuminated_cells}/16`, cls: "mint", sub: `${data.total_runs} runs · ${data.total_physics_violations} phys violations` },
  ];

  document.getElementById("kpi-grid").innerHTML = kpis
    .map((k) => `<div class="kpi"><div class="kpi-label">${k.label}</div><div class="kpi-val ${k.cls}">${k.val}</div><div class="kpi-sub">${k.sub}</div></div>`)
    .join("");

  document.getElementById("stance-cards").innerHTML = [
    { title: "Peaceful Civic Commons (ModeSelect)", s: sp, cls: "mint" },
    { title: "Fractured Authoritarian (ModeSelect)", s: sf, cls: "coral" },
  ]
    .map(({ title, s, cls }) => `
      <div class="card">
        <h2>${title}</h2>
        <div class="table-wrap">
          <table>
            <tbody>
              <tr><td>Mean Population / Harmony</td><td><span class="badge ${cls}">${Math.round(s.mean_population)} · ${f2(s.mean_harmony)}</span></td></tr>
              <tr><td>Mean Lincos Confidence</td><td>${f2(s.mean_translation_confidence)}% (Linguist survival ${pct(s.linguist_survival_rate)})</td></tr>
              <tr><td>Tier 1–4 Unrest (Def / Rogue / Sab / Murd / Coup)</td><td>${s.total_defiance_events} / ${s.total_rogue_broadcasts} / ${s.total_sabotage_events} / ${s.total_political_murders} / ${s.total_mutiny_coups}</td></tr>
              <tr><td>Relay Leagues &amp; Sol Beams</td><td>${s.total_leagues} leagues · ${s.total_relay_beams_to_sol} Sol beams</td></tr>
              <tr><td>PreTech Outcomes (Renaissance / Schism)</td><td>${s.total_pretech_renaissances} / ${s.total_pretech_schisms}</td></tr>
              <tr><td>Wars / Ecocides / Hostile Expansion</td><td>${s.total_wars_triggered} / ${s.total_induced_ecocides} / ${s.total_hostile_expansions}</td></tr>
              <tr><td>Earth Readiness &amp; Cohesion</td><td><strong>${f3(s.mean_earth_salvation_readiness)}</strong> (cohesion ${f2(s.mean_earth_cohesion)})</td></tr>
            </tbody>
          </table>
        </div>
      </div>`)
    .join("");

  const renderPaired = () => {
    const mode = document.getElementById("filter-mode").value;
    const curr = document.getElementById("filter-curriculum").value;
    const rows = (data.paired_seeds || []).filter(
      (r) => (mode === "all" || r.mode === mode) && (curr === "all" || r.curriculum === curr)
    );
    document.getElementById("paired-tbody").innerHTML = rows
      .map(
        (r) => `<tr>
          <td><code>${r.seed}</code></td>
          <td>${r.mode}</td>
          <td><code>${r.curriculum}</code></td>
          <td><span class="badge mint">${f3(r.peaceful_earth_readiness)}</span> vs <span class="badge coral">${f3(r.fractured_earth_readiness)}</span> (+${f3(r.earth_readiness_delta)})</td>
          <td>+${f3(r.earth_cohesion_delta)}</td>
          <td>${r.peaceful_leagues} / ${r.fractured_leagues}</td>
          <td>${r.peaceful_wars_ecocides} / ${r.fractured_wars_ecocides}</td>
          <td>${f2(r.peaceful_confidence)}% / ${f2(r.fractured_confidence)}%</td>
          <td>${r.fractured_murders} / ${r.fractured_rogues} / ${r.fractured_mutiny ? "COUP" : "—"}</td>
        </tr>`
      )
      .join("");
  };
  document.getElementById("filter-mode").addEventListener("change", renderPaired);
  document.getElementById("filter-curriculum").addEventListener("change", renderPaired);
  renderPaired();

  document.getElementById("curr-peace-tbody").innerHTML = (data.per_curriculum_select_peaceful || [])
    .map(
      (c) => `<tr>
        <td><strong>${c.label}</strong></td>
        <td>${Math.round(c.mean_population)}</td>
        <td>${Math.round(c.mean_max_radius_ly)} ly</td>
        <td>${f2(c.mean_harmony)}</td>
        <td>${f2(c.mean_translation_confidence)}%</td>
        <td>${c.total_leagues}</td>
        <td>${c.total_relay_beams_to_sol}</td>
        <td>${c.total_blueprints_unlocked}</td>
        <td><span class="badge mint">${f3(c.mean_earth_salvation_readiness)}</span></td>
      </tr>`
    )
    .join("");

  document.getElementById("curr-frac-tbody").innerHTML = (data.per_curriculum_select_fractured || [])
    .map(
      (c) => `<tr>
        <td><strong>${c.label}</strong></td>
        <td>${Math.round(c.mean_population)}</td>
        <td>${f2(c.mean_harmony)}</td>
        <td>${c.total_defiance_events}</td>
        <td>${c.total_rogue_broadcasts}</td>
        <td>${c.total_sabotage_events}</td>
        <td>${c.total_political_murders}</td>
        <td>${c.total_mutiny_coups}</td>
        <td>${c.total_wars_triggered + c.total_induced_ecocides}</td>
        <td><span class="badge coral">${f3(c.mean_earth_salvation_readiness)}</span></td>
      </tr>`
    )
    .join("");

  const gridMap = new Map();
  for (const cell of data.map_elites_grid || []) {
    gridMap.set(`${cell.x_internal_bin},${cell.y_external_bin}`, cell);
  }
  const gridHtml = [];
  for (let y = 3; y >= 0; y--) {
    for (let x = 0; x < 4; x++) {
      const c = gridMap.get(`${x},${y}`);
      const cnt = c ? c.count : 0;
      const ex = c && c.exemplar ? c.exemplar : "—";
      gridHtml.push(
        `<div class="map-cell ${cnt > 0 ? "lit" : ""}">
          <div class="muted">Int ${x} · Ext ${y}</div>
          <div class="cnt">${cnt}</div>
          <div class="muted">${ex}</div>
        </div>`
      );
    }
  }
  document.getElementById("map-grid").innerHTML = gridHtml.join("");

  document.getElementById("gdom-bars").innerHTML = (data.gdom_shares || [])
    .map(
      (g) => `<div class="bar-row">
        <div class="bar-head">
          <span>${g.category} · <strong>${g.option_id}</strong></span>
          <span>${pct(g.share)} (${g.count}) · ${g.flag}</span>
        </div>
        <div class="bar-track"><div class="bar-fill" style="width:${Math.min(100, g.share * 100)}%"></div></div>
      </div>`
    )
    .join("");

  document.getElementById("guardrails-body").innerHTML = `
    <h2>Canon Invariants &amp; Unified Engine Verification</h2>
    <div class="table-wrap">
      <table>
        <tbody>
          <tr><td>Format</td><td><code>${data.format}</code></td></tr>
          <tr><td>D-11 Zero External Mass Firewall</td><td><span class="badge mint">${data.d11_zero_mass_verified ? "VERIFIED" : "FAIL"}</span> · Max external mass transferred: <code>${Number(data.max_external_mass_kg).toFixed(1)} kg</code></td></tr>
          <tr><td>D-153 (3) Provenance Ledger</td><td><span class="badge mint">${data.d153_ledger_valid ? "VALID" : "FAIL"}</span> · All sensing reaches SI-derived</td></tr>
          <tr><td>Physics Violations / Soft Locks</td><td><code>${data.total_physics_violations}</code> violations · <code>${data.total_soft_locks}</code> soft-locks across <code>${data.total_runs}</code> runs</td></tr>
          <tr><td>Unified Pure-AILANG Engine</td><td><code>sim/town_governance.ail</code> (O(1) 8 cohorts, 8 voices, 4-tier ladder) + <code>sim/blueprints.ail</code> (12 D-11/OQ4 blueprints) + <code>sim/contact_network.ail</code> (Track K + 2-way Earth beam)</td></tr>
        </tbody>
      </table>
    </div>`;

  document.querySelectorAll(".tab-btn").forEach((btn) => {
    btn.addEventListener("click", () => {
      document.querySelectorAll(".tab-btn").forEach((b) => b.classList.remove("active"));
      document.querySelectorAll(".panel").forEach((p) => p.classList.remove("active"));
      btn.classList.add("active");
      document.getElementById("tab-" + btn.dataset.tab).classList.add("active");
    });
  });
})();
