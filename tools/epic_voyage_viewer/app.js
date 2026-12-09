(function () {
  "use strict";

  const fmt0 = (n) => Number(n).toLocaleString("en-US", { maximumFractionDigits: 0 });
  const fmt1 = (n) => Number(n).toLocaleString("en-US", { minimumFractionDigits: 1, maximumFractionDigits: 1 });
  const fmt2 = (n) => Number(n).toLocaleString("en-US", { minimumFractionDigits: 2, maximumFractionDigits: 2 });

  function esc(s) {
    return String(s)
      .replace(/&/g, "&amp;")
      .replace(/</g, "&lt;")
      .replace(/>/g, "&gt;")
      .replace(/"/g, "&quot;");
  }

  function setupTabs() {
    const btns = document.querySelectorAll(".tab-btn");
    const panels = document.querySelectorAll(".panel");
    btns.forEach((btn) => {
      btn.addEventListener("click", () => {
        const target = btn.getAttribute("data-tab");
        btns.forEach((b) => b.classList.toggle("active", b === btn));
        panels.forEach((p) => p.classList.toggle("active", p.id === "tab-" + target));
      });
    });
  }

  function renderKpis(data) {
    const s = data.anthropic_setting;
    const sel = data.modes.select;
    document.getElementById("kpi-hz").textContent = fmt0(s.hz_worlds_3000ly);
    document.getElementById("kpi-onein").textContent = "1 in " + fmt2(s.expected_one_in_n);
    document.getElementById("kpi-prob").textContent = "p = " + Number(s.acceptance_prob).toFixed(6) + " (exact 2D GL)";
    document.getElementById("kpi-meann").textContent = "N = " + fmt1(s.empirical_mean_draw_n);
    document.getElementById("kpi-nrange").textContent = "Range [" + s.empirical_min_draw_n + ", " + s.empirical_max_draw_n + "] across 12 seeds";
    document.getElementById("kpi-span").textContent = fmt0(sel.max_radius_ly) + " ly · " + fmt0(sel.max_earth_years) + " yr";
    document.getElementById("kpi-ship").textContent = "Mean " + fmt1(sel.mean_ship_years) + " ship yr · γ = " + fmt1(sel.mean_peak_gamma);
    document.getElementById("kpi-contacts").textContent =
      sel.total_living_contacts + " / " + sel.total_late_contacts + " / " + sel.total_silent_megastructures;
    document.getElementById("kpi-guard").textContent =
      data.total_physics_violations + " / " + data.total_soft_locks + " PASS";
  }

  function renderDrawChart(data) {
    const samples = data.draw_samples;
    const oneInN = data.anthropic_setting.expected_one_in_n;
    const maxN = Math.max(oneInN * 1.2, ...samples.map((d) => d.draw_index_n));
    const w = 540, h = 230, padL = 40, padB = 30, padT = 18, padR = 16;
    const innerW = w - padL - padR;
    const innerH = h - padT - padB;
    const barW = innerW / samples.length - 6;
    const yOf = (v) => padT + innerH - (v / maxN) * innerH;

    let bars = "";
    samples.forEach((d, i) => {
      const x = padL + i * (innerW / samples.length) + 3;
      const y = yOf(d.draw_index_n);
      const bh = Math.max(2, padT + innerH - y);
      bars += `<rect x="${x.toFixed(1)}" y="${y.toFixed(1)}" width="${barW.toFixed(1)}" height="${bh.toFixed(1)}" rx="3" fill="#38bdf8" opacity="0.85"></rect>`;
      bars += `<text x="${(x + barW / 2).toFixed(1)}" y="${(y - 4).toFixed(1)}" text-anchor="middle" fill="#e6f0f7" font-size="10" font-family="monospace">${d.draw_index_n}</text>`;
      bars += `<text x="${(x + barW / 2).toFixed(1)}" y="${(h - 10).toFixed(1)}" text-anchor="middle" fill="#8fa9be" font-size="10" font-family="monospace">s${d.seed}</text>`;
    });

    const yExp = yOf(oneInN);
    const svg = `<svg viewBox="0 0 ${w} ${h}" width="100%" height="${h}">
      <line x1="${padL}" y1="${padT + innerH}" x2="${w - padR}" y2="${padT + innerH}" stroke="#1e374d" />
      <line x1="${padL}" y1="${yExp.toFixed(1)}" x2="${w - padR}" y2="${yExp.toFixed(1)}" stroke="#f59e0b" stroke-dasharray="5,4" stroke-width="2" />
      <text x="${w - padR}" y="${(yExp - 5).toFixed(1)}" text-anchor="end" fill="#f59e0b" font-size="11" font-family="monospace">1/p = ${fmt2(oneInN)}</text>
      ${bars}
    </svg>`;
    document.getElementById("draw-chart").innerHTML = svg;
  }

  function renderDrawsTable(data) {
    const tb = document.querySelector("#draws-table tbody");
    tb.innerHTML = data.draw_samples.map((u) => `
      <tr>
        <td class="num">${u.seed}</td>
        <td class="num"><strong>${u.draw_index_n}</strong></td>
        <td class="num">${fmt0(u.lifetime_yr)}</td>
        <td class="num">${fmt2(u.luck_over_median_dex)} dex</td>
        <td class="num">${fmt2(u.luck_over_mean_dex)} dex</td>
        <td class="num">${fmt1(u.expected_found_3000ly)}</td>
        <td class="num">${fmt0(u.expected_ended_3000ly)}</td>
        <td class="num">${fmt2(u.expected_late_3000ly)}</td>
      </tr>
    `).join("");
  }

  function setupRevealSimulator(data) {
    const sel = document.getElementById("reveal-seed-select");
    const chk = document.getElementById("reveal-toggle");
    const pubPre = document.getElementById("public-view-json");
    const revPre = document.getElementById("archive-reveal-json");
    const revBox = document.getElementById("archive-reveal-box");

    sel.innerHTML = data.draw_samples.map((u) =>
      `<option value="${u.seed}">Seed ${u.seed} (select)</option>`
    ).join("");

    function update() {
      const seed = Number(sel.value);
      const u = data.draw_samples.find((x) => x.seed === seed) || data.draw_samples[0];
      const pub = {
        seed: u.seed,
        modeTag: "select",
        earthBudgetYr: data.anthropic_setting.earth_budget_yr,
        sectorRadiusLy: data.anthropic_setting.sector_radius_ly
      };
      pubPre.textContent = JSON.stringify(pub, null, 2);
      if (!chk.checked) {
        revBox.classList.remove("unlocked");
        revPre.textContent = "None  // D-68 SEALED: drawIndexN, expectedOneInN, luckDex & Params hidden until W4 Spire endgame";
      } else {
        revBox.classList.add("unlocked");
        const rev = {
          drawIndexN: u.draw_index_n,
          expectedOneInN: Number(data.anthropic_setting.expected_one_in_n.toFixed(2)),
          acceptanceProb: Number(data.anthropic_setting.acceptance_prob.toFixed(6)),
          luckOverMedianDex: Number(u.luck_over_median_dex.toFixed(2)),
          luckOverMeanDex: Number(u.luck_over_mean_dex.toFixed(2)),
          expectedFound3000Ly: Number(u.expected_found_3000ly.toFixed(1)),
          expectedEnded3000Ly: Number(u.expected_ended_3000ly.toFixed(0)),
          expectedLate3000Ly: Number(u.expected_late_3000ly.toFixed(2))
        };
        revPre.textContent = JSON.stringify(rev, null, 2);
      }
    }
    sel.addEventListener("change", update);
    chk.addEventListener("change", update);
    update();
  }

  function renderLadder(ladderBundle) {
    const dwells = Array.isArray(ladderBundle) ? ladderBundle : (ladderBundle && ladderBundle.dwells ? ladderBundle.dwells : (ladderBundle ? [ladderBundle] : []));
    const picker = document.getElementById("ladder-dwell-picker");
    const chart = document.getElementById("ladder-chart");
    const tb = document.querySelector("#ladder-table tbody");

    function drawDwell(entry) {
      const rows = (entry && entry.signatures) ? entry.signatures : [];
      const maxLog = Math.log10(1e7);
      const minLog = Math.log10(10);
      chart.innerHTML = rows.map((r) => {
        const val = Number(r.reach_hint_ly || 0);
        const clamped = Math.max(10, val);
        const pct = val <= 0 ? 1 : Math.min(100, Math.max(3, ((Math.log10(clamped) - minLog) / (maxLog - minLog)) * 100));
        const isIr = String(r.channel || "").indexOf("mid-ir") >= 0;
        const valText = val >= 10000 ? fmt0(val) + " ly" : fmt1(val) + " ly";
        return `
          <div class="lbar-row">
            <div><strong>${esc(r.id)}</strong><br><span class="muted">${esc(r.instrument)}</span></div>
            <div class="lbar-track"><div class="lbar-fill ${isIr ? "ir" : ""}" style="width:${pct.toFixed(1)}%"></div></div>
            <div class="lbar-val">${valText}</div>
          </div>
        `;
      }).join("");

      tb.innerHTML = rows.map((r) => {
        const provs = (r.provenance || []).map((p) => {
          const isPhys = String(p.origin || "").toUpperCase() === "PHYSICS";
          const tip = p.citation || p.reason || "";
          return `<span class="badge ${isPhys ? "badge-physics" : "badge-design"}" title="${esc(tip)}">${esc(p.origin)}: ${esc(p.param)}</span>`;
        }).join(" ");
        return `
          <tr>
            <td><strong>${esc(r.id)}</strong><br><code>${esc(r.channel)}</code></td>
            <td><code>${esc(r.instrument)}</code></td>
            <td class="num">${fmt1(r.reach_hint_ly)}</td>
            <td class="num">${fmt1(r.reach_strong_ly)}</td>
            <td>${r.persists_after_end ? '<span class="badge badge-mega">YES (Remnant/IR)</span>' : "No"}</td>
            <td>${provs}</td>
          </tr>
        `;
      }).join("");
    }

    picker.innerHTML = dwells.map((d, idx) =>
      `<button class="seg-btn ${idx === 1 || (dwells.length === 1 && idx === 0) ? "active" : ""}" type="button" data-dwell-idx="${idx}">${esc(d.dwell || ("dwell-" + idx))}</button>`
    ).join("");
    picker.querySelectorAll("[data-dwell-idx]").forEach((btn) => {
      btn.addEventListener("click", () => {
        picker.querySelectorAll("[data-dwell-idx]").forEach((b) => b.classList.toggle("active", b === btn));
        drawDwell(dwells[Number(btn.getAttribute("data-dwell-idx"))]);
      });
    });
    if (dwells.length > 0) drawDwell(dwells[dwells.length > 1 ? 1 : 0]);
  }

  function aggRowHtml(a) {
    return `
      <tr>
        <td><strong>${esc(a.label)}</strong></td>
        <td class="num">${a.run_count}</td>
        <td class="num">${fmt1(a.mean_legs)}</td>
        <td class="num">${fmt0(a.mean_max_radius_ly)} / ${fmt0(a.max_radius_ly)}</td>
        <td class="num">${fmt0(a.mean_total_distance_ly)}</td>
        <td class="num">${fmt0(a.mean_earth_years)} / ${fmt0(a.max_earth_years)}</td>
        <td class="num">${fmt1(a.mean_ship_years)}</td>
        <td class="num">${fmt1(a.mean_peak_gamma)}</td>
        <td class="num">${a.total_living_contacts} / ${a.total_late_contacts} / ${a.total_silent_megastructures}</td>
        <td class="num">${a.total_biospheres} / ${a.total_astrophysical_surveys}</td>
        <td class="num">${a.physics_violations} / ${a.soft_locks}</td>
      </tr>
    `;
  }

  function outcomeBadge(tag) {
    if (tag === "late-contact") return '<span class="badge badge-late">LATE CONTACT</span>';
    if (tag === "living-contact") return '<span class="badge badge-live">LIVING CONTACT</span>';
    if (tag === "silent-megastructure") return '<span class="badge badge-mega">SILENT MID-IR</span>';
    return '<span class="badge badge-survey">' + esc(tag.toUpperCase()) + "</span>";
  }

  function renderVoyageDetail(v) {
    document.getElementById("voyage-summary").innerHTML = `
      <strong>${esc(v.persona)}</strong> · Mode <code>${esc(v.mode)}</code> · Seed <code>${v.seed}</code> · Draw <code>N=${v.draw_index_n}</code>
      · Max Radius <strong>${fmt0(v.max_radius_from_sol_ly)} ly</strong> · Earth <strong>${fmt0(v.earth_years_elapsed)} yr</strong>
      · Ship <strong>${fmt1(v.ship_proper_years_elapsed)} yr</strong> · Peak γ <strong>${fmt1(v.peak_gamma_reached)}</strong>
      · Living ${v.living_contacts} / Late ${v.late_contacts} / Silent-IR ${v.silent_megastructures}
    `;

    // SVG timeline: Earth years (X) vs Radius from Sol (Y)
    const w = 780, h = 210, padL = 55, padB = 30, padT = 18, padR = 24;
    const innerW = w - padL - padR, innerH = h - padT - padB;
    const maxE = Math.max(1000, v.earth_years_elapsed * 1.05);
    const maxR = 3000;
    const pts = [{ e: 0, r: 0, tag: "sol" }].concat(
      v.logs.map((l) => ({ e: l.cumulative_earth_yr, r: l.dist_from_sol_ly, tag: l.outcome, leg: l.leg_index, id: l.world_id }))
    );
    const xOf = (e) => padL + (e / maxE) * innerW;
    const yOf = (r) => padT + innerH - (r / maxR) * innerH;
    const poly = pts.map((p) => xOf(p.e).toFixed(1) + "," + yOf(p.r).toFixed(1)).join(" ");
    const dots = pts.map((p) => {
      const col = p.tag === "late-contact" ? "#fb7185" : p.tag === "living-contact" ? "#2dd4bf" : p.tag === "silent-megastructure" ? "#38bdf8" : "#f59e0b";
      const lbl = p.leg ? "L" + p.leg : "Sol";
      return `<circle cx="${xOf(p.e).toFixed(1)}" cy="${yOf(p.r).toFixed(1)}" r="5" fill="${col}" />
              <text x="${xOf(p.e).toFixed(1)}" y="${(yOf(p.r) - 8).toFixed(1)}" text-anchor="middle" fill="#e6f0f7" font-size="10" font-family="monospace">${lbl}</text>`;
    }).join("");

    document.getElementById("voyage-svg-box").innerHTML = `
      <svg viewBox="0 0 ${w} ${h}" width="100%" height="${h}">
        <line x1="${padL}" y1="${padT}" x2="${padL}" y2="${padT + innerH}" stroke="#1e374d" />
        <line x1="${padL}" y1="${padT + innerH}" x2="${w - padR}" y2="${padT + innerH}" stroke="#1e374d" />
        <text x="6" y="${padT + 8}" fill="#8fa9be" font-size="10" font-family="monospace">3,000 ly</text>
        <text x="6" y="${padT + innerH}" fill="#8fa9be" font-size="10" font-family="monospace">0 ly</text>
        <text x="${w - padR}" y="${h - 8}" text-anchor="end" fill="#8fa9be" font-size="10" font-family="monospace">${fmt0(v.earth_years_elapsed)} Earth yr</text>
        <polyline points="${poly}" fill="none" stroke="#38bdf8" stroke-width="2" />
        ${dots}
      </svg>
    `;

    document.getElementById("voyage-legs").innerHTML = v.logs.map((l) => `
      <div class="leg-card">
        <div class="leg-head">
          <span><strong>Leg ${l.leg_index}</strong> · <code>${esc(l.world_id)}</code> · <code>${esc(l.channel)}</code> · ${esc(l.dwell)} → ${esc(l.rapidity_profile)} (γ=${fmt1(l.peak_gamma)})</span>
          <span>${outcomeBadge(l.outcome)}</span>
        </div>
        <div class="leg-body">${esc(l.rationale)}</div>
        <div class="leg-foot">Arrived t_Earth=${fmt0(l.cumulative_earth_yr)} yr (ship=${fmt1(l.cumulative_ship_yr)} yr, r_Sol=${fmt0(l.dist_from_sol_ly)} ly) · Offline truth: emitted <code>${esc(l.emitted_state)}</code> → arrived <code>${esc(l.arrival_state)}</code></div>
      </div>
    `).join("");
  }

  function renderVoyages(data) {
    document.querySelector("#modes-table tbody").innerHTML =
      aggRowHtml(data.modes.select) + aggRowHtml(data.modes.pure) + aggRowHtml(data.modes.dial);

    const pTb = document.querySelector("#personas-table tbody");
    function showPersonas(mode) {
      const list = mode === "pure" ? data.personas_pure : data.personas_select;
      pTb.innerHTML = list.map(aggRowHtml).join("");
    }
    document.querySelectorAll("[data-persona-mode]").forEach((btn) => {
      btn.addEventListener("click", () => {
        document.querySelectorAll("[data-persona-mode]").forEach((b) => b.classList.toggle("active", b === btn));
        showPersonas(btn.getAttribute("data-persona-mode"));
      });
    });
    showPersonas("select");

    const picker = document.getElementById("voyage-picker");
    picker.innerHTML = data.sample_voyages.map((v, idx) =>
      `<button class="seg-btn ${idx === 0 ? "active" : ""}" type="button" data-voyage-idx="${idx}">${esc(v.persona)} · ${esc(v.mode)} s${v.seed}${v.late_contacts > 0 ? " (Late!)" : ""}</button>`
    ).join("");
    picker.querySelectorAll("[data-voyage-idx]").forEach((btn) => {
      btn.addEventListener("click", () => {
        picker.querySelectorAll("[data-voyage-idx]").forEach((b) => b.classList.toggle("active", b === btn));
        renderVoyageDetail(data.sample_voyages[Number(btn.getAttribute("data-voyage-idx"))]);
      });
    });
    if (data.sample_voyages.length > 0) renderVoyageDetail(data.sample_voyages[0]);
  }

  function renderLedger(data) {
    const tb = document.querySelector("#ledger-table tbody");
    function draw(cat) {
      const rows = cat === "ALL" ? data.d153_ledger : data.d153_ledger.filter((e) => e.category === cat);
      tb.innerHTML = rows.map((e) => `
        <tr>
          <td><strong>${esc(e.parameter)}</strong></td>
          <td><code>${esc(e.value)}</code></td>
          <td><span class="badge ${e.category === "PHYSICS" ? "badge-physics" : "badge-design"}">${esc(e.category)}</span></td>
          <td>${esc(e.source_or_reason)}</td>
        </tr>
      `).join("");
    }
    document.querySelectorAll("[data-ledger-filter]").forEach((btn) => {
      btn.addEventListener("click", () => {
        document.querySelectorAll("[data-ledger-filter]").forEach((b) => b.classList.toggle("active", b === btn));
        draw(btn.getAttribute("data-ledger-filter"));
      });
    });
    draw("ALL");
  }

  setupTabs();
  Promise.all([
    fetch("./epic_3000ly_runs.json").then((r) => r.json()),
    fetch("./signature_ladder.json").then((r) => r.json()).catch(() => ({ specs: [] }))
  ]).then(([epicData, ladderData]) => {
    renderKpis(epicData);
    renderDrawChart(epicData);
    renderDrawsTable(epicData);
    setupRevealSimulator(epicData);
    renderLadder(ladderData);
    renderVoyages(epicData);
    renderLedger(epicData);
  }).catch((err) => {
    document.getElementById("kpi-strip").innerHTML = `<div class="kpi"><div class="kpi-label">Error</div><div class="kpi-val">${esc(err)}</div></div>`;
  });
})();
