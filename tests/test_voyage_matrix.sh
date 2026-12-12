#!/bin/sh
# Fast controls for the same final predicate used by the expensive live matrix.
set -eu
work=$1
mkdir -p "$work"
jq -n '
  def sha: "1" * 64;
  def timing($n): {samples:$n,mean_ms:1,p50_ms:1,p95_ms:1,p99_ms:1,maximum_ms:1,
                    over_33:0,over_50:0,over_100:0};
  def phase($n): timing($n) + {ticks_per_second:1000};
  def view: {world:sha,apply:timing(2425)};
  [ (1,4) as $p | ("A","B","C","D") as $a |
    {pair:1,pace:$p,arm:$a,runtime:(if $a=="A" or $a=="C" then "old" else "new" end),
     mode:(if $a=="A" or $a=="B" then "blocking" else "poll" end),
     ticks:2425, arrivals:2, headless:true, minor:21, entry:"main", seed:424242,
     seconds:123, ticks_per_second:(2425/123), start_ms:3000, new_game_ms:230,
     raw:view, decoded:view, inputs:sha, initial:sha, replies:sha, world:sha,
     order_ms:[range(0;9)|1], orders:timing(9), heartbeat:timing(2417),
     boundary:timing(2426),late_slots:0,
     tick_intervals_ms:{at_rest:phase(9),boosting:phase(800),cruising:phase(801),braking:phase(815)},
     receipt:{orders:timing(9),heartbeat:timing(2416)}} ]
' > "$work/control.json"
verify_matrix() {
    jq -L tools -ce --argjson repeats 1 -f tools/voyage_matrix.jq > /dev/null
}
verify_matrix < "$work/control.json"
count=0
for mutation in '.[1:]' '.[1]=.[0]' '.[2].inputs="2"*64' 'del(.[2].world)' '.[3].raw.world="2"*64' \
        '.[0].initial="2"*64' '.[1].replies="2"*64' '.[0].mode="poll"' '.[7].arrivals=1' '.[6].ticks=2424' \
        '.[3].late_slots=1' 'del(.[2].receipt)' '.[2].receipt.orders.samples=8' '.[0].receipt.heartbeat.samples=2417' \
        '.[0].seed=42' 'del(.[2].seed)' '.[1].headless="false"' '.[1].seconds="invalid"' '.[3].seconds=0' \
        '.[0].ticks_per_second="20"' '.[1].ticks_per_second=0' '.[0].new_game_ms=-1' '.[2].start_ms=true' \
        '.[3].late_slots=0.25|.[3].heartbeat.samples+=0.25|.[3].boundary.samples+=0.25' \
        '.[2].order_ms[0]="10"' 'del(.[3].order_ms[1])' '.[1].orders.maximum_ms=null' \
        '.[0].receipt.heartbeat.p50_ms=2' 'del(.[0].raw.apply.p99_ms)' '.[1].heartbeat.over_50=-1' \
        '.[1].tick_intervals_ms.at_rest.samples=8' '.[2].tick_intervals_ms.braking.ticks_per_second="12"'; do
    jq -e "$mutation" "$work/control.json" > "$work/bad.json"
    if verify_matrix < "$work/bad.json" 2> "$work/error"; then
        echo "voyage-matrix: accepted $mutation" >&2
        exit 1
    fi
    grep -Eq 'diverged|invalid run|incomplete or duplicated' "$work/error"
    count=$((count+1))
done
echo "voyage-matrix: complete control accepted and $count mutations rejected"
