#!/bin/sh
# Keep the three real scenes comparable to one another and to the captured
# world. A successful empty run has no sky, painted meshes or sim.
set -eu
work=$1
mkdir -p "$work"
jq -n '
 def id: "1" * 64;
 def phase: {samples:5};
 [ (1,4) as $p | ("empty","minimal","decoded","raw") as $m |
   {mode:$m, pair:1, pace:$p, headless:true, renderer:"forward_plus", size:[1920,1080],
    seed:424242, ticks:2425, wall_s:122, ticks_per_second:19.9,
    world:(if $m=="empty" then null else id end), step:{samples:2425}, frames:{samples:21},
    phases:(if $m=="empty" then {empty:{samples:20}}
            else {at_rest:phase,boosting:phase,braking:phase,cruising:phase} end),
    view:(if $m=="empty" then {}
          else {stars:335189,size:[1920,1080],tiers:["large"],body_fader:false,
                fov:78,camera:{forward:[0,0,1]},fixed:true,fixed_ev:-6.4,bias:-2} end),
    painted:(if $m=="decoded" or $m=="raw" then {bridge:141,commons:1000,residents:42} else {} end)} ]
' > "$work/control.json"
verify_views() {
    jq -ce --argjson repeats 1 --arg world "$(printf '%064d' 0 | tr 0 1)" -f tools/voyage_views.jq > /dev/null
}
verify_views < "$work/control.json"
for mutation in '.[1:]' '.[1]=.[0]' '.[2].world="2"*64' 'del(.[2].view)' '.[1].view.fixed_ev=-2' \
        '.[2].view.camera.forward=[1,0,0]' '.[2].painted.residents=0' '.[7].painted.commons=12' \
        '.[1].headless=false' '.[0].view={"stars":1}' '.[6].ticks=2424' 'del(.[2].phases.cruising)' \
        '.[2].frames.samples=5' '.[3].step.samples=4' '.[2].view.stars=300000' '.[0].size=[800,600]'; do
    jq -e "$mutation" "$work/control.json" > "$work/bad.json"
    if verify_views < "$work/bad.json" 2> "$work/error"; then
        echo "voyage-views: accepted $mutation" >&2
        exit 1
    fi
    grep -Eq 'diverged|invalid view|incomplete or duplicated' "$work/error"
done
echo 'voyage-views: complete control accepted and 16 mutations rejected'
