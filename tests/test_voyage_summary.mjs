// Exercise the offline guide's actual import filter with no browser dependency.
import {readFileSync} from "node:fs"
import {runInNewContext} from "node:vm"
import assert from "node:assert/strict"

const page = readFileSync(process.argv[2], "utf8")
const validate = runInNewContext("("+page.match(/^function valid\(r\)\{[^]*?^\}/m)[0]+")")
const times = {samples:2,mean_ms:15,p50_ms:10,p95_ms:20,p99_ms:20,maximum_ms:20}
const good = {
  schema:"stapledons.voyage-trace/1",local_only:true,build:"test",native:false,
  seed:424242,blocking_control:false,first_process_ms:50,frames:2,frame_times:times,
  hitches_over_ms:{"50":{count:0}},input_to_submit_ms:{samples:0},
  bridge:{intent_receipt:{samples:0},oldest_queue:{samples:0}},
  phases:{"rest@1x":{wall_ms:30,ticks:0,ticks_per_second:0,repeated:2,late_skips:0,frame_times:times}}
}
assert.ok(validate(good))
for (const file of process.argv.slice(3)) assert.ok(validate(JSON.parse(readFileSync(file,"utf8"))),file)
const mutations = [
  r=>{r.frames=r.frame_times.samples="2"},
  r=>r.frame_times.p50_ms=100,
  r=>r.frame_times.p95_ms="20",
  r=>r.hitches_over_ms["50"].count=3,
  r=>r.input_to_submit_ms.samples=0.5,
  r=>r.input_to_submit_ms.p95_ms=1000,
  r=>r.bridge.intent_receipt.p95_ms=1000,
  r=>r.bridge.oldest_queue.maximum_ms=12,
  r=>r.phases["rest@1x"].state_age={samples:0,mean_ms:150},
  r=>r.frame_times.mean_ms=450,
  r=>r.bridge.oldest_queue.samples=1,
  r=>r.phases["rest@1x"].ticks_per_second=100,
  r=>r.phases["rest@1x"].repeated=3,
  r=>r.phases["rest@1x"].frame_times.samples=1,
  r=>r.phases["rest@1x"].late_skips=-1,
  r=>r.phases["rest@1x"].wall_ms=Infinity,
  r=>r.phases["rest@1x"].frame_times.p99_ms="20",
  r=>r.phases=[r.phases["rest@1x"]],
  r=>r.slow_frames=[{at_ms:"slow",frame_ms:70}]
]
for (const change of mutations) {
  const record=JSON.parse(JSON.stringify(good))
  change(record)
  assert.ok(!validate(record),change.toString())
}
console.log("voyage-summary: accepted control and %d recordings, rejected %d malformed reports",process.argv.length-3,mutations.length)
