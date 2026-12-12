#!/bin/sh
# Fast controls for the same final predicate used by the expensive live matrix.
set -eu
work=$1
mkdir -p "$work"
jq -n '
  def sha: "1" * 64;
  def view: {world:sha,apply:{samples:2425}};
  [ (1,4) as $p | ("A","B","C","D") as $a |
    {pair:1,pace:$p,arm:$a,runtime:(if $a=="A" or $a=="C" then "old" else "new" end),
     mode:(if $a=="A" or $a=="B" then "blocking" else "poll" end),
     ticks:2425, arrivals:2, headless:true, minor:21, entry:"main", seconds:123,
     raw:view, decoded:view, inputs:sha, initial:sha, replies:sha, world:sha,
     orders:{samples:9},heartbeat:{samples:2417},boundary:{samples:2426},late_slots:0,
     receipt:{orders:{samples:9},heartbeat:{samples:2416}}} ]
' > "$work/control.json"
verify_matrix() {
    jq -ce --argjson repeats 1 -f tools/voyage_matrix.jq > /dev/null
}
verify_matrix < "$work/control.json"
for mutation in '.[1:]' '.[1]=.[0]' '.[2].inputs="2"*64' 'del(.[2].world)' '.[3].raw.world="2"*64' \
        '.[0].initial="2"*64' '.[1].replies="2"*64' '.[0].mode="poll"' '.[7].arrivals=1' '.[6].ticks=2424' \
        '.[3].late_slots=1' 'del(.[2].receipt)' '.[2].receipt.orders.samples=8' '.[0].receipt.heartbeat.samples=2417'; do
    jq -e "$mutation" "$work/control.json" > "$work/bad.json"
    if verify_matrix < "$work/bad.json" 2> "$work/error"; then
        echo "voyage-matrix: accepted $mutation" >&2
        exit 1
    fi
    grep -Eq 'diverged|invalid run|incomplete or duplicated' "$work/error"
done
echo 'voyage-matrix: complete control accepted and 14 mutations rejected'
