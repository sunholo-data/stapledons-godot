#!/bin/sh
# R3-LOOP-LAB AC3 / D-68 (eval F2): the loop lab's truth firewall, one guard over every client.
#
# A client is any module that draws, plays or drives the game: the projection (sim/loop/view.ail,
# which copies GameState fields into the View) and the rendering clients (screens, draw, tui,
# session, the shell sim/tools/loop_play.ail and the agent harness ai/tools/loop_agent.ail).
# AILANG has no opaque types: a module holding a GameState can read every field of it, including
# GameState.truth, and `show` serialises all of it. So the boundary is held here, by rule, with a
# control for every rule (a control is a known leak the same check must catch):
#
#   R1 no client imports a module named truth, by any path (stapledons/sim/loop/truth, ./truth,
#      ../loop/truth, truth);
#   R2 no client names the truth at all: no field read (s.truth, s.st.truth), record pattern or
#      update ({ truth: t, ... }), and no Truth type;
#   R3 no client reads a world history (stateAt, pkg/sunholo/worlds/history);
#   R4 a rendering client holds a GameState only to hand it back to the kernel: a Session's `st` is
#      read only as the argument of stepKey, stepVoice, voiceFor (A2: the kernel's own ship-side
#      projection of a question), observe or isEnded (so `show(s.st)`, `let g = s.st` or
#      an encoder over it fail);
#   R5 a rendering client imports, from the game, only the client contract and the TUI's own
#      modules (types, record, draw, screens, hunt_screens, tech_screens, chat, chat_screens,
#      interject, society_screens, landing_screens, tui, session, picture, media, scope,
#      viewbank, world_card, world_card_svg, counsel, advice, tern) and the ship's star catalogue
#      (catalogue: measured public astrometry the shell reads from disk, loop-real-chart M1; itself
#      held to R1-R3 below); session.ail alone may also import state (GameState and nothing
#      else), step and view, to step the kernel and observe it;
#   R6 the agent harness imports nothing from sim/ (it reaches the game only through loop_play's
#      step mode);
#   R7 (D-187) the ship's chances come from the literature, never from the hidden universe: the
#      ship's knowledge (sim/loop/knowledge.ail) is held to R1-R3, and neither it nor the modules
#      that put chances on the chart (actions.ail) or into the View (view.ail) name the universe's
#      own prior or preset (presetOfTruth, priorBeliefOf, priorVec, universeOf, wParams).
#   R8 (R3-LOOP-SEARCH, D-217) the lone holes are the truth's: the hunt's ship-side records
#      (sim/loop/hunt.ail) are held to R1-R3, and no module but truth.ail and the kernel's step
#      (which asks the truth what a watch saw and where a found hole is) names the hidden population
#      (loneHole, LoneHole, loneHolesWithin, loneDensity, watchPassages, locateLoneHole, holePassages);
#      tests are exempt (they probe the truth on purpose).
#   R9 (D-217, loop-search-and-advisors §B8) the crew's counsel reads only the View: counsel.ail is
#      held to R1-R3 and imports nothing from the game but the contract's types.
#   R10 (R3-LOOP-REAL-CHART-CELLS, D-68) cells are truth: no client (the projection, every renderer,
#      knowledge.ail, catalogue.ail, hunt.ail, counsel.ail) imports cells by any path or names
#      cellStarLookup, cellStarById, cellFullLeaf, cellCandidatesInLeaf, cellRareCandidates,
#      cellTargetsInBall, cellCandidatesNear, cellAgedHook, withCellPool, radioOnlyTargetsWith or
#      CellPool; tests are exempt.
#   R11 (R3-LOOP-REAL-CHART-EXOPLANETS, D-68) worlds_model/lab_source history and draw-plan builders
#      are truth: no client (the R10 set: the projection, every renderer, knowledge.ail,
#      catalogue.ail, hunt.ail, counsel.ail) names systemFrom, withHistoryParams, historyOf,
#      historyUniforms, populateRowWithParams, queryStopTargets, makeAgedCoreSource,
#      makeCoreSource, coreSystems, physicalSystem, historyOnlySystem, prepareHistoryDrawPlan,
#      eligibleHistoryUniforms, HistoryDrawPlan, FixedHistories, ChanceHistory or SurveyHistory;
#      tests are exempt.
#   R12 (R3-LOOP-WORLD-MINDS WM1/WM5, D-68, §10.1) society and world_web are truth: no client imports
#      society or world_web by any path or names society-truth support/sigma/faction/bloc/web helpers
#      or fields, and types.ail declares no View field named sigma, support, factionPower, factionUnrest,
#      worldUnrest, worldSigma, bloc or blocs (crew unrest in CrewView.unrest and astrometric sigmaMas
#      stay distinct).
#   R13 (R3-LOOP-LANDING-CONTACT M4, D-68, §3.3, §6, AC12) ActEvidence, struck events and gift gates
#      are kernel-only: no client imports landing or act_evidence by any path or names ActEvidence,
#      actEvidence, reachAt, StruckEvent, struckEvents, GiftGate, giftGates, or evidence* emitters;
#      types.ail declares no actEvidence/struckEvents/giftGates field on the client contract.
#   R14 (R3-LOOP-VIEW-BANK M9, D-68, AC19) viewbank_geo is truth: no client (the projection, every
#      renderer, knowledge.ail, catalogue.ail, hunt.ail, counsel.ail) imports viewbank_geo by any path
#      or names GeoSurface, drawGeoSurface, surfaceSliceAlbedo, rawLongitudeAlbedos, smoothAlbedoSlices,
#      observeLightCurve or geoDomain, and types.ail declares no GeoSurface/geoSurface field.
#   R15 (W2, D-235, D-68) world_card and world_card_svg read ONLY View fields and pure display/physics
#      helpers: from the game they may import only types, picture, viewbank and world_card_svg (never
#      catalogue, state, step, actions, view, truth, cells, society, landing or viewbank_geo).
#   R16 (R3-LOOP-ALIEN-TEMPERAMENT AM2, D-68, D-221 A1, §7.2) mind_truth is truth: no client (the
#      projection, every renderer, knowledge.ail, catalogue.ail, hunt.ail, counsel.ail) and not
#      public mind.ail imports mind_truth by any path or names hidden alien-draw or galaxy-darkness
#      symbols (seedAlienBase, drawGalaxyDarknessPpm, worldMindTruthOf, worldMindTruthForUniverse,
#      WorldMindTruth, mindBaseWithDarkness, darknessDomain, darkForestDarknessPpm,
#      worldLeakFactorAtAge, worldBeaconActiveAtAge, darknessDeltaPpm, galaxyDarkness, appetitePpm,
#      alienBase) or the radio truth taken from them (signalsAt, RadioTruth, witnessName; AM3). Every
#      other sim/loop module is held to the same rule, except the truth modules (truth, mind_truth,
#      temper_exposure, harm, society, world_web) and tests; sim/evidence.ail, which only asks the
#      truth through a function it is given, never imports mind_truth. types.ail declares no
#      View field for appetite, hushAge, darknessDelta, galaxyDarkness, alienBase, WorldMindTruth or
#      signalPolicy. Public mind.ail may import only std.
#   R17 (R3-LOOP-ALIEN-TEMPERAMENT AM6-AM9, D-68, §7.2) temper_exposure is truth and reading.ail is
#      View-side: no client imports temper_exposure by any path or names temper_exposure truth helpers,
#      and reading.ail is held to client() and imports only std/* and stapledons/sim/loop/mind.
#   R18 (R3-LOOP-ALIEN-TEMPERAMENT AM10-AM12, D-68, D-221 A2) harm.ail is truth: no client imports
#      harm by any path or names harm truth types/helpers, and types.ail declares no harm truth field.
#   R19 (R3-LOOP-SALVATION-BILLIARDS SB2-table/SB5-SB7, D-68) salvation_paths.ail is public/client-safe:
#      held to client() and imports no game modules beyond salvation and mind.
# Plus the kernel-side rules that keep the projection honest: the contract's types
# (sim/loop/types.ail) import only std, and inside the kernel only truth.ail and society.ail read histories.
#
# Full-line comments (--) are skipped; anything else is checked, trailing comments and string
# literals included (a false alarm there fails safe). Usage: sh tools/loop_firewall.sh <scratch dir>
set -u
scratch=${1:-.godot/tmp/loop}
mkdir -p "$scratch"

projection="sim/loop/view.ail"
render="sim/loop/screens.ail sim/loop/hunt_screens.ail sim/loop/tech_screens.ail sim/loop/chat_screens.ail sim/loop/society_screens.ail sim/loop/landing_screens.ail sim/loop/advice.ail sim/loop/picture.ail sim/loop/media.ail sim/loop/scope.ail sim/loop/viewbank.ail sim/loop/world_card.ail sim/loop/world_card_svg.ail sim/loop/draw.ail sim/loop/tern.ail sim/loop/tui.ail sim/loop/session.ail sim/tools/loop_play.ail ai/tools/loop_agent.ail"
agent="ai/tools/loop_agent.ail"

re_import='^[[:space:]]*import[[:space:]]+([^[:space:](]*/)?truth[[:space:](]'
re_name='(^|[^[:alnum:]_])[Tt]ruth[^[:alnum:]_]'
re_history='stateAt|worlds/history'
re_st='\.st[^[:alnum:]_]'
re_st_ok='(stepKey|stepVoice|voiceFor|observe|isEnded)\(([[:alnum:]_]+)\.st([,)])'

# The code lines of a file: full-line comments dropped, a space appended so a word at the end of a
# line still has a boundary after it.
code() { awk '!/^[[:space:]]*--/ { print $0 " " }' "$1"; }

# The game modules a file imports: the last path component of every import of stapledons/sim/...,
# a relative path or a bare name (std/, pkg/ and the AI side's stapledons/ai/ are not the game).
game_imports() {
  code "$1" | sed -nE 's/^[[:space:]]*import[[:space:]]+([^[:space:](]+).*/\1/p' | grep -E '^(stapledons/sim/|\.\.?/|[^/]+$)' | sed -E 's#.*/##'
}

# Each rule on one file; prints the offending lines and returns 1 on a violation.
r1() { hits=$(code "$1" | grep -E "$re_import") && { echo "$1: imports a truth module (R1): $hits"; return 1; }; return 0; }
r2() { hits=$(code "$1" | grep -E "$re_name") && { echo "$1: names the truth (R2): $hits"; return 1; }; return 0; }
r3() { hits=$(code "$1" | grep -E "$re_history") && { echo "$1: reads a world history (R3): $hits"; return 1; }; return 0; }
r4() { hits=$(code "$1" | sed -E "s/$re_st_ok/\\1(\\2_ok\\3/g" | grep -E "$re_st") && { echo "$1: reads a GameState other than to hand it to the kernel (R4): $hits"; return 1; }; return 0; }
r5() {
  allowed="types record draw screens hunt_screens tech_screens chat chat_screens interject society_screens landing_screens tui session picture media scope viewbank world_card world_card_svg catalogue counsel advice tern"
  case "$1" in *session*.ail) allowed="$allowed state step view" ;; esac
  bad=""
  for m in $(game_imports "$1"); do
    case " $allowed " in *" $m "*) ;; *) bad="$bad $m" ;; esac
  done
  [ -z "$bad" ] || { echo "$1: imports game modules a rendering client may not (R5):$bad"; return 1; }
  st=$(code "$1" | grep -E '^[[:space:]]*import[[:space:]]+([^[:space:](]*/)?state[[:space:](]' | grep -vE '\(GameState\)[[:space:]]*$')
  [ -z "$st" ] || { echo "$1: imports more than GameState from state (R5): $st"; return 1; }
  return 0
}
re_universe='presetOfTruth|priorBeliefOf|priorVec|universeOf|wParams'
r7() { hits=$(code "$1" | grep -E "$re_universe") && { echo "$1: takes chances from the hidden universe (R7): $hits"; return 1; }; return 0; }
re_lone='loneHole|LoneHole|loneHolesWithin|loneDensity|watchPassages|locateLoneHole|holePassages'
r8() { hits=$(code "$1" | grep -E "$re_lone") && { echo "$1: names the hidden lone-hole population (R8): $hits"; return 1; }; return 0; }
r6() { hits=$(code "$1" | grep -E '^[[:space:]]*import[[:space:]]+stapledons/sim/') && { echo "$1: the agent harness imports sim/ (R6): $hits"; return 1; }; return 0; }
re_cells_import='^[[:space:]]*import[[:space:]]+([^[:space:](]*/)?cells[[:space:](]'
re_cells_name='cellStarLookup|cellStarById|cellFullLeaf|cellCandidatesInLeaf|cellRareCandidates|cellTargetsInBall|cellCandidatesNear|cellAgedHook|withCellPool|radioOnlyTargetsWith|CellPool|farBeaconLayer|farNeedLy|cellCandidatesShell'
r10() {
  hits=$(code "$1" | grep -E "$re_cells_import") && { echo "$1: imports a cells module (R10): $hits"; return 1; }
  hits=$(code "$1" | grep -E "$re_cells_name") && { echo "$1: names truth-only cell/pool helpers (R10): $hits"; return 1; }
  return 0
}
re_r11='systemFrom|withHistoryParams|historyOf|historyUniforms|populateRowWithParams|queryStopTargets|makeAgedCoreSource|makeCoreSource|coreSystems|physicalSystem|historyOnlySystem|prepareHistoryDrawPlan|eligibleHistoryUniforms|HistoryDrawPlan|FixedHistories|ChanceHistory|SurveyHistory'
r11() {
  hits=$(code "$1" | grep -E "$re_r11") && { echo "$1: names worlds_model/lab_source truth builders (R11): $hits"; return 1; }
  return 0
}
re_soc_import='^[[:space:]]*import[[:space:]]+([^[:space:](]*/)?(society|world_web)[[:space:](]'
re_soc_name='(^|[^[:alnum:]_])(societySupportAt|scalarAt|scalarBeamingAt|scalarAnsweringAt|societyBeamingAt|societyAnsweringAt|sendingAt|ScalarSupport|SupportEvent|supportSigma|sigmaPpm|factionPower|factionUnrest|worldUnrest|worldSigma|blocMember|blocMembers|worldAccount|WebState|WebEdge|WebNode|WebMessage|BubbleDecision|evaluateBubblePolicy|advanceWebTo|areMutualRivals|armsMultipliers)([^[:alnum:]_]|$)|\.(sigma|support|factionPower|factionUnrest|worldUnrest|worldSigma|bloc|blocs)[^[:alnum:]_]|σ'
re_soc_type='(^|[^[:alnum:]_])(sigma|support|factionPower|factionUnrest|worldUnrest|worldSigma|bloc|blocs|SupportEvent|ScalarSupport)[[:space:]]*:|σ'
r12() {
  hits=$(code "$1" | grep -E "$re_soc_import") && { echo "$1: imports the society truth module (R12): $hits"; return 1; }
  hits=$(code "$1" | grep -E "$re_soc_name") && { echo "$1: names society-truth support/sigma/faction/bloc (R12): $hits"; return 1; }
  return 0
}
r12_types() {
  hits=$(code "$1" | grep -E "$re_soc_type") && { echo "$1: declares a society-truth field on the client contract (R12): $hits"; return 1; }
  return 0
}
re_land_import='^[[:space:]]*import[[:space:]]+([^[:space:](]*/)?(landing|act_evidence)[[:space:](]'
re_land_name='(^|[^[:alnum:]_])(ActEvidence|actEvidence|reachAt|StruckEvent|struckEvents|GiftGate|giftGates|evidenceOrbit1000|evidenceOrbit400|evidenceFloat|evidenceDescent|evidenceLanding|evidenceSignalling|evidenceLiftOff|evidencePlanHome)([^[:alnum:]_]|$)|\.actEvidence[^[:alnum:]_]|\.contact\.actEvidence'
re_land_type='(^|[^[:alnum:]_])(actEvidence|ActEvidence|struckEvents|StruckEvent|giftGates|GiftGate)[[:space:]]*:'
r13() {
  hits=$(code "$1" | grep -E "$re_land_import") && { echo "$1: imports the landing/evidence module (R13): $hits"; return 1; }
  hits=$(code "$1" | grep -E "$re_land_name") && { echo "$1: names kernel-only ActEvidence/struck/gift-gate symbols (R13): $hits"; return 1; }
  return 0
}
r13_types() {
  hits=$(code "$1" | grep -E "$re_land_type") && { echo "$1: declares a kernel-only landing/evidence field on the client contract (R13): $hits"; return 1; }
  return 0
}
re_geo_import='^[[:space:]]*import[[:space:]]+([^[:space:](]*/)?viewbank_geo[[:space:](]'
re_geo_name='(^|[^[:alnum:]_])(GeoSurface|drawGeoSurface|surfaceSliceAlbedo|rawLongitudeAlbedos|smoothAlbedoSlices|observeLightCurve|geoDomain)([^[:alnum:]_]|$)'
re_geo_type='(^|[^[:alnum:]_])(GeoSurface|geoSurface)([[:space:]:]|$)'
r14() {
  hits=$(code "$1" | grep -E "$re_geo_import") && { echo "$1: imports the hidden geo surface module (R14): $hits"; return 1; }
  hits=$(code "$1" | grep -E "$re_geo_name") && { echo "$1: names hidden geo surface types/helpers (R14): $hits"; return 1; }
  return 0
}
r14_types() {
  hits=$(code "$1" | grep -E "$re_geo_type") && { echo "$1: declares a hidden geo surface field on the client contract (R14): $hits"; return 1; }
  return 0
}
re_mindt_import='^[[:space:]]*import[[:space:]]+([^[:space:](]*/)?mind_truth[[:space:](]'
re_mindt_name='(^|[^[:alnum:]_])(seedAlienBase|drawGalaxyDarknessPpm|worldMindTruthOf|worldMindTruthForUniverse|WorldMindTruth|mindBaseWithDarkness|darknessDomain|darkForestDarknessPpm|worldLeakFactorAtAge|worldBeaconActiveAtAge|darknessDeltaPpm|galaxyDarkness|appetitePpm|alienBase|signalsAt|RadioTruth|witnessName)([^[:alnum:]_]|$)'
re_mindt_type='(^|[^[:alnum:]_])(appetite|appetitePpm|hushAge|hushAgeMilli|darknessDelta|darknessDeltaPpm|galaxyDarkness|alienBase|WorldMindTruth|signalPolicy)([[:space:]:]|$)'
r16_import() { hits=$(code "$1" | grep -E "$re_mindt_import") && { echo "$1: imports the mind_truth module (R16): $hits"; return 1; }; return 0; }
r16() {
  r16_import "$1" || return 1
  hits=$(code "$1" | grep -E "$re_mindt_name") && { echo "$1: names hidden alien-draw, radio-truth or galaxy-darkness symbols (R16): $hits"; return 1; }
  return 0
}
r16_types() {
  hits=$(code "$1" | grep -E "$re_mindt_type") && { echo "$1: declares a hidden alien-mind/darkness field on the client contract (R16): $hits"; return 1; }
  return 0
}
# R17 (R3-LOOP-ALIEN-TEMPERAMENT AM6-AM9, D-68, §7.2): temper_exposure is truth; reading is View-side.
re_texp_import='^[[:space:]]*import[[:space:]]+([^[:space:](]*/)?temper_exposure[[:space:](]'
re_texp_name='(^|[^[:alnum:]_])(WorldListener|worldMindTruth|evaluateLinkExposures|evaluateGeometricExposures|linkBudgetExposure|geometricExposure|respondToExposure|evaluateResponses|applyHushAtAgeMilli)([^[:alnum:]_]|$)'
r17() {
  hits=$(code "$1" | grep -E "$re_texp_import") && { echo "$1: imports temper_exposure truth module (R17): $hits"; return 1; }
  hits=$(code "$1" | grep -E "$re_texp_name") && { echo "$1: names temper_exposure truth helpers (R17): $hits"; return 1; }
  return 0
}
# R18 (R3-LOOP-ALIEN-TEMPERAMENT AM10-AM12, D-68, D-221 A2): harm.ail is truth.
re_harm_import='^[[:space:]]*import[[:space:]]+([^[:space:](]*/)?harm[[:space:](]'
re_harm_name='(^|[^[:alnum:]_])(ProjectileRecord|LureRecord|FalseAccount|HarmScenarioReport|runHarmScenario|earthFateImpactOf|strikeLatticeAt|decodeMessage|flagContradictions|earthCatchesLaunch|resolveImpact|BubbleWallRule|BubbleReflects|BubblePenetrates)([^[:alnum:]_]|$)'
re_harm_type='(^|[^[:alnum:]_])(lureFlag|isDeceiver|launchCaught|strikeCount|salvoCount|ProjectileRecord|FalseAccount|BubbleWallRule)([[:space:]:]|$)'
r18() {
  hits=$(code "$1" | grep -E "$re_harm_import") && { echo "$1: imports harm truth module (R18): $hits"; return 1; }
  hits=$(code "$1" | grep -E "$re_harm_name") && { echo "$1: names harm truth helpers/types (R18): $hits"; return 1; }
  return 0
}
r18_types() {
  hits=$(code "$1" | grep -E "$re_harm_type") && { echo "$1: declares a harm truth field on the client contract (R18): $hits"; return 1; }
  return 0
}

client() { rc=0; r1 "$1" || rc=1; r2 "$1" || rc=1; r3 "$1" || rc=1; r10 "$1" || rc=1; r11 "$1" || rc=1; r12 "$1" || rc=1; r13 "$1" || rc=1; r14 "$1" || rc=1; r16 "$1" || rc=1; r17 "$1" || rc=1; r18 "$1" || rc=1; return $rc; }
renderer() { rc=0; client "$1" || rc=1; r4 "$1" || rc=1; r5 "$1" || rc=1; return $rc; }

fail=0
for f in $projection $render; do
  [ -f "$f" ] || { echo "loop-firewall: FAIL client $f is missing (the list must not shrink silently)"; fail=1; }
done
[ $fail = 0 ] || exit 1

client "$projection" || fail=1
for f in $render; do renderer "$f" || fail=1; done
r6 "$agent" || fail=1
knowledge="sim/loop/knowledge.ail"
[ -f "$knowledge" ] || { echo "loop-firewall: FAIL $knowledge is missing"; fail=1; }
client "$knowledge" || fail=1
catalogue="sim/loop/catalogue.ail"
[ -f "$catalogue" ] || { echo "loop-firewall: FAIL $catalogue is missing"; fail=1; }
client "$catalogue" || fail=1
for f in $knowledge sim/loop/actions.ail $projection; do r7 "$f" || fail=1; done
hunt="sim/loop/hunt.ail"
[ -f "$hunt" ] || { echo "loop-firewall: FAIL $hunt is missing"; fail=1; }
client "$hunt" || fail=1
tech="sim/loop/tech.ail"
[ -f "$tech" ] || { echo "loop-firewall: FAIL $tech is missing"; fail=1; }
r1 "$tech" || fail=1; r2 "$tech" || fail=1; r3 "$tech" || fail=1; r10 "$tech" || fail=1; r11 "$tech" || fail=1
for f in sim/loop/*.ail; do
  case "$f" in sim/loop/truth.ail|sim/loop/step.ail|*_test.ail) continue ;; esac
  r8 "$f" || fail=1
done
# R9 (D-217, loop-search-and-advisors §B8): the crew's counsel reads only the View: counsel.ail is held
# to R1-R3 and imports nothing from the game but the contract's types, so a rendering client may
# import it (R5) and twin truths give the same counsel (counsel_test counselTwinTruth).
counsel="sim/loop/counsel.ail"
r9() { bad=$(game_imports "$1" | grep -vx 'types'); [ -z "$bad" ] || { echo "$1: counsel imports game modules beyond the contract's types (R9): $bad"; return 1; }; return 0; }
[ -f "$counsel" ] || { echo "loop-firewall: FAIL $counsel is missing"; fail=1; }
client "$counsel" || fail=1
r9 "$counsel" || fail=1
# R15 (W2, D-235, D-68): world_card and world_card_svg read ONLY View fields (plus picture, viewbank, world_card_svg).
r15() { bad=$(game_imports "$1" | grep -vE '^(types|picture|viewbank|world_card_svg)$'); [ -z "$bad" ] || { echo "$1: world_card imports game modules beyond View-only set (R15): $bad"; return 1; }; return 0; }
for f in sim/loop/world_card.ail sim/loop/world_card_svg.ail; do
  [ -f "$f" ] || { echo "loop-firewall: FAIL $f is missing"; fail=1; }
  r15 "$f" || fail=1
done
# W3.1/W3.2/W3.6 (D-68, D-238): chat.ail and interject.ail read only the View + voice codec.
r9_voice() { bad=$(game_imports "$1" | grep -vEx 'types|voice'); [ -z "$bad" ] || { echo "$1: module imports game modules beyond types|voice (R9_voice): $bad"; return 1; }; return 0; }
for vf in sim/loop/chat.ail sim/loop/interject.ail; do
  [ -f "$vf" ] || { echo "loop-firewall: FAIL $vf is missing"; fail=1; }
  client "$vf" || fail=1
  r9_voice "$vf" || fail=1
done
if grep -E '^import ' sim/loop/types.ail | grep -vE '^import std/'; then echo "sim/loop/types.ail imports beyond std"; fail=1; fi
r12_types sim/loop/types.ail || fail=1
r13_types sim/loop/types.ail || fail=1
r14_types sim/loop/types.ail || fail=1
r16_types sim/loop/types.ail || fail=1
r18_types sim/loop/types.ail || fail=1
mind_pub="sim/loop/mind.ail"
[ -f "$mind_pub" ] || { echo "loop-firewall: FAIL $mind_pub is missing"; fail=1; }
client "$mind_pub" || fail=1
if grep -E '^import ' "$mind_pub" | grep -vE '^import std/'; then echo "$mind_pub imports beyond std (R16)"; fail=1; fi
# R17: reading.ail is strictly View-side (only std/* and public mind.ail).
reading="sim/loop/reading.ail"
[ -f "$reading" ] || { echo "loop-firewall: FAIL $reading is missing"; fail=1; }
client "$reading" || fail=1
if grep -E '^import ' "$reading" | grep -vE '^import (std/|stapledons/sim/loop/mind\b)'; then
  echo "$reading imports beyond std and public mind.ail (R17)"; fail=1
fi
# R19 (R3-LOOP-SALVATION-BILLIARDS SB2-table/SB5-SB7, D-68): salvation_paths.ail is public/client-safe
# and imports no truth module (only std/*, salvation, and mind).
salvation_paths="sim/loop/salvation_paths.ail"
r19() {
  bad=$(game_imports "$1" | grep -vEx 'salvation|mind' || true)
  [ -z "$bad" ] || { echo "$1: imports game modules beyond salvation|mind (R19): $bad"; return 1; }
  return 0
}
[ -f "$salvation_paths" ] || { echo "loop-firewall: FAIL $salvation_paths is missing"; fail=1; }
client "$salvation_paths" || fail=1
r19 "$salvation_paths" || fail=1
for f in sim/loop/*.ail; do
  case "$f" in sim/loop/truth.ail|*_test.ail) continue ;; esac
  r10 "$f" || fail=1
done
# R16 beyond the clients: only the truth modules may know why a world is loud or quiet.
r16_sweep() {
  rc=0; swept="${swept:-}$1 "
  for f in "$1"/sim/loop/*.ail; do
    case "${f##*/}" in truth.ail|mind_truth.ail|temper_exposure.ail|harm.ail|society.ail|world_web.ail|*_test.ail) continue ;; esac
    r16 "$f" || rc=1
  done
  r16_import "$1/sim/evidence.ail" || rc=1
  return $rc
}
r16_sweep . || fail=1
for f in sim/loop/*.ail; do
  case "$f" in sim/loop/truth.ail|sim/loop/society.ail) continue ;; esac
  hits=$(code "$f" | grep -E "$re_history") && { echo "$f: reads world histories outside truth.ail and society.ail: $hits"; fail=1; }
done
[ $fail = 0 ] || { echo "loop-firewall: FAIL (D-68: a client can reach the truth)"; exit 1; }

# Controls: each is a known leak; the same rule must catch it, or the guard proves nothing.
n=0
control() {
  name=$1; rule=$2; file=$3
  n=$((n + 1))
  if $rule "$file" > /dev/null; then echo "loop-firewall: FAIL control $n ($name) was not caught by $rule"; exit 1; fi
}
c() { printf '%s\n' "$2" > "$scratch/firewall-$1.ail"; echo "$scratch/firewall-$1.ail"; }
control "absolute truth import" r1 "$(c abs 'import stapledons/sim/loop/truth (Truth)')"
control "relative ./truth import" r1 "$(c rel 'import ./truth (scanAtRest)')"
control "bare truth import" r1 "$(c bare 'import truth (scanAtRest)')"
control "parent-relative truth import" r1 "$(c parent 'import ../loop/truth as T')"
control "session.st.truth read" r2 "$(c field '  let t = s.st.truth')"
control "truth field read, trailing comment" r2 "$(c trailing '  let t = st.truth -- just looking')"
control "truth record pattern" r2 "$(c pattern '  match g { { truth: t, ... } => t }')"
control "Truth type" r2 "$(c type 'pure func peek(t: Truth) -> int = 0')"
control "stateAt" r3 "$(c stateat 'let x = stateAt(h, t)')"
control "worlds/history import" r3 "$(c history 'import pkg/sunholo/worlds/history (History)')"
{ cat sim/loop/session.ail; printf '%s\n' 'pure func leak(s: Session) -> string = show(s.st)'; } > "$scratch/firewall-session-show.ail"
control "session.ail serialising its GameState" r4 "$scratch/firewall-session-show.ail"
{ cat sim/loop/session.ail; printf '%s\n' 'pure func peek(s: Session) -> GameState = s.st'; } > "$scratch/firewall-session-bind.ail"
control "session.ail binding its GameState" r4 "$scratch/firewall-session-bind.ail"
{ cat sim/loop/screens.ail; printf '%s\n' 'import ./state (GameState)'; } > "$scratch/firewall-screens-state.ail"
control "screens.ail importing state" r5 "$scratch/firewall-screens-state.ail"
{ cat sim/tools/loop_play.ail; printf '%s\n' 'import stapledons/sim/loop/actions (refreshOptions)'; } > "$scratch/firewall-play-actions.ail"
control "loop_play importing the kernel's actions" r5 "$scratch/firewall-play-actions.ail"
sed 's/^import \.\/state (GameState)$/import .\/state (GameState, DestOption)/' sim/loop/session.ail > "$scratch/firewall-session-state.ail"
control "session.ail importing more than GameState from state" r5 "$scratch/firewall-session-state.ail"
{ cat sim/loop/scope.ail; printf '%s\n' 'import ./view (observe)'; } > "$scratch/firewall-scope-view.ail"
control "scope.ail (the telescope view) importing the projection's builder" r5 "$scratch/firewall-scope-view.ail"
{ cat "$agent"; printf '%s\n' 'import stapledons/sim/loop/truth (Truth)'; } > "$scratch/firewall-agent.ail"
control "the agent harness importing the truth" r1 "$scratch/firewall-agent.ail"
control "the agent harness importing sim/" r6 "$scratch/firewall-agent.ail"
{ cat sim/loop/actions.ail; printf '%s\n' '  let p = presetOfTruth(s.truth)'; } > "$scratch/firewall-actions-preset.ail"
control "actions.ail pricing chances with the universe's preset" r7 "$scratch/firewall-actions-preset.ail"
{ cat "$knowledge"; printf '%s\n' 'pure func cheat(t: T) -> [float] = t.priorVec'; } > "$scratch/firewall-knowledge-prior.ail"
control "knowledge.ail reading the universe's prior" r7 "$scratch/firewall-knowledge-prior.ail"
{ cat "$knowledge"; printf '%s\n' 'import stapledons/sim/loop/truth (Truth)'; } > "$scratch/firewall-knowledge-truth.ail"
control "knowledge.ail importing the truth" r1 "$scratch/firewall-knowledge-truth.ail"
{ cat "$catalogue"; printf '%s\n' 'import stapledons/sim/loop/truth (Truth)'; } > "$scratch/firewall-catalogue-truth.ail"
control "catalogue.ail (a client may import it) importing the truth" r1 "$scratch/firewall-catalogue-truth.ail"
{ cat "$hunt"; printf '%s\n' 'import stapledons/sim/loop/truth (watchPassages)'; } > "$scratch/firewall-hunt-truth.ail"
control "hunt.ail importing the truth" r1 "$scratch/firewall-hunt-truth.ail"
{ cat sim/loop/view.ail; printf '%s\n' '  let n = length(loneHolesWithin(s.seed, s.pos, 100.0, s.t))'; } > "$scratch/firewall-view-lone.ail"
control "view.ail counting the hidden lone holes" r8 "$scratch/firewall-view-lone.ail"
{ cat sim/loop/actions.ail; printf '%s\n' '  let d = loneDensityPc3(s.seed)'; } > "$scratch/firewall-actions-lone.ail"
control "actions.ail forecasting with the true density" r8 "$scratch/firewall-actions-lone.ail"
{ cat sim/loop/hunt_screens.ail; printf '%s\n' 'import ./hunt (Hunt)'; } > "$scratch/firewall-huntscreens-kernel.ail"
control "hunt_screens.ail importing the kernel's hunt" r5 "$scratch/firewall-huntscreens-kernel.ail"
{ cat "$counsel"; printf '%s\n' 'import stapledons/sim/loop/truth (Truth)'; } > "$scratch/firewall-counsel-truth.ail"
control "counsel.ail importing the truth" r1 "$scratch/firewall-counsel-truth.ail"
{ cat "$counsel"; printf '%s\n' 'import ./state (GameState)'; } > "$scratch/firewall-counsel-state.ail"
control "counsel.ail importing the kernel's state" r9 "$scratch/firewall-counsel-state.ail"
{ cat "$counsel"; printf '%s\n' 'import stapledons/sim/loop/knowledge (galaxyOf)'; } > "$scratch/firewall-counsel-knowledge.ail"
control "counsel.ail importing the ship's knowledge instead of the View" r9 "$scratch/firewall-counsel-knowledge.ail"
{ cat "$counsel"; printf '%s\n' '  let w = s.truth'; } > "$scratch/firewall-counsel-named.ail"
control "counsel.ail naming the truth" r2 "$scratch/firewall-counsel-named.ail"
{ cat sim/loop/chat.ail; printf '%s\n' 'import stapledons/sim/loop/truth (Truth)'; } > "$scratch/firewall-chat-truth.ail"
control "chat.ail importing the truth" r1 "$scratch/firewall-chat-truth.ail"
{ cat sim/loop/chat.ail; printf '%s\n' 'import ./state (GameState)'; } > "$scratch/firewall-chat-state.ail"
control "chat.ail importing the kernel's state" r9_voice "$scratch/firewall-chat-state.ail"
{ cat sim/loop/chat.ail; printf '%s\n' 'import ./society (MindBase)'; } > "$scratch/firewall-chat-society.ail"
control "chat.ail importing society" r12 "$scratch/firewall-chat-society.ail"
{ cat sim/loop/chat_screens.ail; printf '%s\n' 'import stapledons/sim/loop/truth (Truth)'; } > "$scratch/firewall-chatscreens-truth.ail"
control "chat_screens.ail importing the truth" r1 "$scratch/firewall-chatscreens-truth.ail"
{ cat sim/loop/chat_screens.ail; printf '%s\n' 'import ./state (GameState)'; } > "$scratch/firewall-chatscreens-state.ail"
control "chat_screens.ail importing state" r5 "$scratch/firewall-chatscreens-state.ail"
{ cat sim/loop/chat_screens.ail; printf '%s\n' 'import ./society (MindBase)'; } > "$scratch/firewall-chatscreens-society.ail"
control "chat_screens.ail importing society" r12 "$scratch/firewall-chatscreens-society.ail"
{ cat sim/loop/interject.ail; printf '%s\n' 'import stapledons/sim/loop/truth (Truth)'; } > "$scratch/firewall-interject-truth.ail"
control "interject.ail importing the truth" r1 "$scratch/firewall-interject-truth.ail"
{ cat sim/loop/interject.ail; printf '%s\n' 'import stapledons/sim/loop/knowledge (galaxyOf)'; } > "$scratch/firewall-interject-knowledge.ail"
control "interject.ail importing knowledge" r9_voice "$scratch/firewall-interject-knowledge.ail"
{ cat sim/loop/interject.ail; printf '%s\n' 'import ./society (MindBase)'; } > "$scratch/firewall-interject-society.ail"
control "interject.ail importing society" r12 "$scratch/firewall-interject-society.ail"
{ cat "$catalogue"; printf '%s\n' 'import stapledons/sim/cells (cellFullLeaf)'; } > "$scratch/firewall-catalogue-cells.ail"
control "catalogue.ail importing cells" r10 "$scratch/firewall-catalogue-cells.ail"
{ cat sim/loop/view.ail; printf '%s\n' '  let r = cellStarLookup(s.seed, p, h, 3000.0)'; } > "$scratch/firewall-view-cells.ail"
control "view.ail naming cellStarLookup" r10 "$scratch/firewall-view-cells.ail"
{ cat sim/loop/view.ail; printf '%s\n' '  let fb = farBeaconLayer(tr, 1, site, o, 0.0, 646.0, [])'; } > "$scratch/firewall-view-farbeacon.ail"
control "view.ail naming farBeaconLayer" r10 "$scratch/firewall-view-farbeacon.ail"
{ cat "$catalogue"; printf '%s\n' '  let s = systemFrom(1, d, r, [])'; } > "$scratch/firewall-catalogue-r11.ail"
control "catalogue.ail naming systemFrom (R11)" client "$scratch/firewall-catalogue-r11.ail"
{ cat sim/loop/view.ail; printf '%s\n' '  let ts = queryStopTargets(src, 1, p, None, o, 10.0, 10.0, 0.0, [])'; } > "$scratch/firewall-view-r11.ail"
control "view.ail naming queryStopTargets (R11)" client "$scratch/firewall-view-r11.ail"
control "absolute society import" r12 "$(c soc-abs 'import stapledons/sim/loop/society (Society)')"
control "relative ./society import" r12 "$(c soc-rel 'import ./society (scalarAt)')"
control "bare society import" r12 "$(c soc-bare 'import society (Society)')"
control "absolute world_web import" r12 "$(c web-abs 'import stapledons/sim/loop/world_web (WebState)')"
control "relative ./world_web import" r12 "$(c web-rel 'import ./world_web (advanceWebTo)')"
control "bare world_web import" r12 "$(c web-bare 'import world_web (WebEdge)')"
{ cat sim/loop/view.ail; printf '%s\n' '  let bd = evaluateBubblePolicy(n, 0, 0, p, false, 0)'; } > "$scratch/firewall-view-bubble.ail"
control "view.ail calling evaluateBubblePolicy" r12 "$scratch/firewall-view-bubble.ail"
{ cat sim/loop/view.ail; printf '%s\n' '  let w = areMutualRivals(ws, "a", "b")'; } > "$scratch/firewall-view-rivals.ail"
control "view.ail calling areMutualRivals" r12 "$scratch/firewall-view-rivals.ail"
{ cat sim/loop/view.ail; printf '%s\n' '  let x = societySupportAt(s.soc, 10)'; } > "$scratch/firewall-view-soc-fn.ail"
control "view.ail calling societySupportAt" r12 "$scratch/firewall-view-soc-fn.ail"
{ cat sim/loop/view.ail; printf '%s\n' '  let b = sendingAt(t_e)'; } > "$scratch/firewall-view-sendingat.ail"
control "view.ail calling sendingAt" r12 "$scratch/firewall-view-sendingat.ail"
{ cat sim/loop/view.ail; printf '%s\n' '  let p = w.factionPower'; } > "$scratch/firewall-view-factionpower.ail"
control "view.ail reading factionPower" r12 "$scratch/firewall-view-factionpower.ail"
{ cat sim/loop/view.ail; printf '%s\n' '  let s = w.sigma'; } > "$scratch/firewall-view-sigma.ail"
control "view.ail reading .sigma" r12 "$scratch/firewall-view-sigma.ail"
{ cat sim/loop/view.ail; printf '%s\n' '  let g = "σ"'; } > "$scratch/firewall-view-glyph-sigma.ail"
control "view.ail naming σ" r12 "$scratch/firewall-view-glyph-sigma.ail"
{ cat sim/loop/types.ail; printf '%s\n' 'export type BadView = { support: float }'; } > "$scratch/firewall-types-support.ail"
control "types.ail declaring a support View field" r12_types "$scratch/firewall-types-support.ail"
{ cat sim/loop/types.ail; printf '%s\n' 'export type BadView2 = { bloc: string }'; } > "$scratch/firewall-types-bloc.ail"
control "types.ail declaring a bloc View field" r12_types "$scratch/firewall-types-bloc.ail"
control "absolute landing import" r13 "$(c land-abs 'import stapledons/sim/loop/landing (ActEvidence)')"
control "relative ./landing import" r13 "$(c land-rel 'import ./landing (reachAt)')"
{ cat sim/loop/view.ail; printf '%s\n' '  let x = reachAt(ev, "sol", p)'; } > "$scratch/firewall-view-reachat.ail"
control "view.ail calling reachAt" r13 "$scratch/firewall-view-reachat.ail"
{ cat sim/loop/view.ail; printf '%s\n' '  let e = s.contact.actEvidence'; } > "$scratch/firewall-view-actev.ail"
control "view.ail reading contact.actEvidence" r13 "$scratch/firewall-view-actev.ail"
{ cat sim/loop/view.ail; printf '%s\n' '  let k = struckEvents(s)'; } > "$scratch/firewall-view-struck.ail"
control "view.ail naming struckEvents" r13 "$scratch/firewall-view-struck.ail"
{ cat sim/loop/view.ail; printf '%s\n' '  let g = giftGates(s)'; } > "$scratch/firewall-view-giftgate.ail"
control "view.ail naming giftGates" r13 "$scratch/firewall-view-giftgate.ail"
{ cat sim/loop/types.ail; printf '%s\n' 'export type BadView3 = { actEvidence: [string] }'; } > "$scratch/firewall-types-actev.ail"
control "types.ail declaring an actEvidence View field" r13_types "$scratch/firewall-types-actev.ail"
{ cat sim/loop/types.ail; printf '%s\n' 'export type BadView4 = { struckEvents: [string] }'; } > "$scratch/firewall-types-struck.ail"
control "types.ail declaring a struckEvents View field" r13_types "$scratch/firewall-types-struck.ail"
{ cat sim/loop/types.ail; printf '%s\n' 'export type BadView5 = { giftGates: [string] }'; } > "$scratch/firewall-types-giftgate.ail"
control "types.ail declaring a giftGates View field" r13_types "$scratch/firewall-types-giftgate.ail"
control "absolute viewbank_geo import" r14 "$(c geo-abs 'import stapledons/sim/loop/viewbank_geo (GeoSurface)')"
control "relative ./viewbank_geo import" r14 "$(c geo-rel 'import ./viewbank_geo (drawGeoSurface)')"
{ cat sim/loop/view.ail; printf '%s\n' '  let g = drawGeoSurface(7, "w", "ocean", 0.7, 0.5, 24.0, false)'; } > "$scratch/firewall-view-geo.ail"
control "view.ail calling drawGeoSurface (R14)" client "$scratch/firewall-view-geo.ail"
{ cat sim/loop/viewbank.ail; printf '%s\n' '  let lc = observeLightCurve(g, 4.0, 259200.0, true, inp, 0.0, 1.57)'; } > "$scratch/firewall-viewbank-geo.ail"
control "viewbank.ail calling observeLightCurve (R14)" renderer "$scratch/firewall-viewbank-geo.ail"
{ cat sim/loop/types.ail; printf '%s\n' 'export type BadGeoView = { geoSurface: string }'; } > "$scratch/firewall-types-geo.ail"
control "types.ail declaring a geoSurface View field (R14)" r14_types "$scratch/firewall-types-geo.ail"
{ cat sim/loop/tech_screens.ail; printf '%s\n' 'import ./tech (TechState)'; } > "$scratch/firewall-techscreens-kernel.ail"
control "tech_screens.ail importing the kernel's tech" r5 "$scratch/firewall-techscreens-kernel.ail"
{ cat sim/loop/tech_screens.ail; printf '%s\n' 'import ./society (ScalarSupport)'; } > "$scratch/firewall-techscreens-society.ail"
control "tech_screens.ail importing society" r12 "$scratch/firewall-techscreens-society.ail"
{ cat sim/loop/tech.ail; printf '%s\n' 'import stapledons/sim/loop/truth (Truth)'; } > "$scratch/firewall-tech-truth.ail"
control "tech.ail importing truth" r1 "$scratch/firewall-tech-truth.ail"
{ cat sim/tools/loop_play.ail; printf '%s\n' 'import stapledons/sim/tools/loop_exposure (main)'; } > "$scratch/firewall-play-exposure.ail"
control "loop_play importing loop_exposure" r5 "$scratch/firewall-play-exposure.ail"
{ cat sim/loop/world_card.ail; printf '%s\n' 'import ./catalogue (Catalogue)'; } > "$scratch/firewall-wc-catalogue.ail"
control "world_card.ail importing catalogue (R15)" r15 "$scratch/firewall-wc-catalogue.ail"
{ cat sim/loop/world_card.ail; printf '%s\n' 'import stapledons/sim/loop/truth (Truth)'; } > "$scratch/firewall-wc-truth.ail"
control "world_card.ail importing truth (R1)" r1 "$scratch/firewall-wc-truth.ail"
{ cat sim/loop/world_card_svg.ail; printf '%s\n' 'import ./state (GameState)'; } > "$scratch/firewall-wcsvg-state.ail"
control "world_card_svg.ail importing state (R15)" r15 "$scratch/firewall-wcsvg-state.ail"
{ cat sim/loop/world_card_svg.ail; printf '%s\n' 'import ./viewbank_geo (GeoSurface)'; } > "$scratch/firewall-wcsvg-geo.ail"
control "world_card_svg.ail importing viewbank_geo (R14)" r14 "$scratch/firewall-wcsvg-geo.ail"
control "absolute mind_truth import (R16)" r16 "$(c mindt-abs 'import stapledons/sim/loop/mind_truth (seedAlienBase)')"
control "relative ./mind_truth import (R16)" r16 "$(c mindt-rel 'import ./mind_truth (drawGalaxyDarknessPpm)')"
control "bare mind_truth import (R16)" r16 "$(c mindt-bare 'import mind_truth (WorldMindTruth)')"
{ cat sim/loop/view.ail; printf '%s\n' '  let b = seedAlienBase(7, "tau_ceti")'; } > "$scratch/firewall-view-alien.ail"
control "view.ail calling seedAlienBase (R16)" client "$scratch/firewall-view-alien.ail"
{ cat sim/loop/view.ail; printf '%s\n' '  let d = drawGalaxyDarknessPpm(7, 0)'; } > "$scratch/firewall-view-dark.ail"
control "view.ail calling drawGalaxyDarknessPpm (R16)" client "$scratch/firewall-view-dark.ail"
{ cat "$mind_pub"; printf '%s\n' 'import ./mind_truth (seedAlienBase)'; } > "$scratch/firewall-mind-mindt.ail"
control "mind.ail importing mind_truth (R16)" r16 "$scratch/firewall-mind-mindt.ail"
{ cat sim/loop/types.ail; printf '%s\n' 'export type BadMindView = { appetite: int }'; } > "$scratch/firewall-types-appetite.ail"
control "types.ail declaring an appetite View field (R16)" r16_types "$scratch/firewall-types-appetite.ail"
{ cat sim/loop/types.ail; printf '%s\n' 'export type BadMindView2 = { darknessDeltaPpm: int }'; } > "$scratch/firewall-types-dark.ail"
control "types.ail declaring a darknessDeltaPpm View field (R16)" r16_types "$scratch/firewall-types-dark.ail"
{ cat sim/loop/society_screens.ail; printf '%s\n' 'import ./society (Society)'; } > "$scratch/firewall-socscreens-society.ail"
control "society_screens.ail importing society (R12)" r12 "$scratch/firewall-socscreens-society.ail"
{ cat sim/loop/society_screens.ail; printf '%s\n' 'import ./act_evidence (ActEvidence)'; } > "$scratch/firewall-socscreens-actev.ail"
control "society_screens.ail importing act_evidence (R13)" r13 "$scratch/firewall-socscreens-actev.ail"
control "absolute act_evidence import (R13)" r13 "$(c actev-abs 'import stapledons/sim/loop/act_evidence (ActEvidence)')"
{ cat sim/loop/landing_screens.ail; printf '%s\n' 'import ./landing (ActEvidence)'; } > "$scratch/firewall-landingscreens-kernel.ail"
control "landing_screens.ail importing the kernel's landing (R13)" r13 "$scratch/firewall-landingscreens-kernel.ail"
{ cat sim/loop/landing_screens.ail; printf '%s\n' 'import ./state (GameState)'; } > "$scratch/firewall-landingscreens-state.ail"
control "landing_screens.ail importing state (R5)" r5 "$scratch/firewall-landingscreens-state.ail"
{ cat sim/loop/view.ail; printf '%s\n' '  let r = signalsAt(w)(t, 0.0)'; } > "$scratch/firewall-view-signals.ail"
control "view.ail calling signalsAt (R16)" r16 "$scratch/firewall-view-signals.ail"
{ cat sim/loop/actions.ail; printf '%s\n' '  let w = witnessName(u, "tw", "hush")'; } > "$scratch/firewall-actions-witness.ail"
control "actions.ail calling witnessName (R16)" r16 "$scratch/firewall-actions-witness.ail"
{ cat sim/evidence.ail; printf '%s\n' 'import stapledons/sim/loop/mind_truth (worldMindTruthOf)'; } > "$scratch/firewall-evidence-mindt.ail"
control "evidence.ail importing mind_truth (R16)" r16_import "$scratch/firewall-evidence-mindt.ail"
# The sweep itself, on a small tree: a leak in a module that is no client, and one in evidence.ail.
tree="$scratch/firewall-tree"
mkdir -p "$tree/sim/loop"
cp sim/loop/step.ail "$tree/sim/loop/step.ail"; cp sim/evidence.ail "$tree/sim/evidence.ail"
r16_sweep "$tree" || { echo "loop-firewall: FAIL the clean R16 tree is refused"; exit 1; }
printf '%s\n' '  let r = signalsAt(w)(t, 0.0)' >> "$tree/sim/loop/step.ail"
control "the sweep over a step.ail calling signalsAt (R16)" r16_sweep "$tree"
cp sim/loop/step.ail "$tree/sim/loop/step.ail"
cp "$scratch/firewall-evidence-mindt.ail" "$tree/sim/evidence.ail"
control "the sweep over an evidence.ail importing mind_truth (R16)" r16_sweep "$tree"
case "$swept" in ". "*) ;; *) echo "loop-firewall: FAIL the R16 sweep did not run on this tree"; exit 1 ;; esac
control "absolute temper_exposure import (R17)" r17 "$(c texp-abs 'import stapledons/sim/loop/temper_exposure (WorldListener)')"
control "relative ./temper_exposure import (R17)" r17 "$(c texp-rel 'import ./temper_exposure (geometricExposure)')"
{ cat "$reading"; printf '%s\n' 'import ./mind_truth (seedAlienBase)'; } > "$scratch/firewall-reading-mindt.ail"
control "reading.ail importing mind_truth (R16/R17)" r16 "$scratch/firewall-reading-mindt.ail"
{ cat "$reading"; printf '%s\n' 'import ./temper_exposure (geometricExposure)'; } > "$scratch/firewall-reading-texp.ail"
control "reading.ail importing temper_exposure (R17)" r17 "$scratch/firewall-reading-texp.ail"
control "absolute harm import (R18)" r18 "$(c harm-abs 'import stapledons/sim/loop/harm (ProjectileRecord)')"
control "relative ./harm import (R18)" r18 "$(c harm-rel 'import ./harm (runHarmScenario)')"
{ cat sim/loop/view.ail; printf '%s\n' '  let r = runHarmScenario("dark", -300000, 7, 10, 300.0)'; } > "$scratch/firewall-view-harm.ail"
control "view.ail calling runHarmScenario (R18)" client "$scratch/firewall-view-harm.ail"
{ cat sim/loop/types.ail; printf '%s\n' 'export type BadHarmView = { isDeceiver: bool }'; } > "$scratch/firewall-types-harm.ail"
control "types.ail declaring isDeceiver View field (R18)" r18_types "$scratch/firewall-types-harm.ail"
{ cat "$salvation_paths"; printf '%s\n' 'import stapledons/sim/loop/truth (Truth)'; } > "$scratch/firewall-salvation-truth.ail"
control "salvation_paths.ail importing truth (R19)" r1 "$scratch/firewall-salvation-truth.ail"
{ cat "$salvation_paths"; printf '%s\n' 'import stapledons/sim/loop/society (Society)'; } > "$scratch/firewall-salvation-society.ail"
control "salvation_paths.ail importing society (R19)" r12 "$scratch/firewall-salvation-society.ail"
{ cat "$salvation_paths"; printf '%s\n' 'import stapledons/sim/loop/state (GameState)'; } > "$scratch/firewall-salvation-state.ail"
control "salvation_paths.ail importing state (R19)" r19 "$scratch/firewall-salvation-state.ail"
printf '%s\n' 'import pkg/sunholo/worlds/history (History)' > "$scratch/firewall-types.ail"
grep -E '^import ' "$scratch/firewall-types.ail" | grep -vqE '^import std/' || { echo "loop-firewall: FAIL control (non-std type import) not caught"; exit 1; }
n=$((n + 1))

echo "loop-firewall: PASS (projection $projection and rendering clients $render: no truth import by any path, no truth named, no history, GameState only handed to the kernel, game imports allow-listed; the agent harness imports nothing from sim/; types.ail imports only std; only truth.ail and society.ail read histories; the ship's chances name no hidden prior or preset (R7, D-187); the star catalogue holds no truth; the hunt's records hold no truth and only truth.ail and step.ail name the lone holes (R8); the crew's counsel reads only the View (R9); cells are truth and no client imports cells or names truth-only cell/pool helpers or the far beacon layer (R10); no client names worlds_model/lab_source history or draw-plan builders (R11); society is truth and no client imports society or names sigma/support/faction/bloc (R12); ActEvidence/struckEvents/giftGates are kernel-only (R13); viewbank_geo is truth and no client imports viewbank_geo or names hidden geo surface helpers (R14); world_card and world_card_svg are View-only (R15); mind_truth is truth and no module outside the truth imports mind_truth or names hidden alien-draw, radio-truth or darkness symbols (R16); temper_exposure is truth and reading.ail is View-side (R17); harm.ail is truth and types.ail declares no harm truth fields (R18); salvation_paths.ail is public/client-safe (R19); $n controls caught)"
