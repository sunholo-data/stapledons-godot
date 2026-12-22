# Input is one array. One final interval follows the last scheduled tick and
# has no phase. These comparisons require the same rendered scene in every pair.
include "voyage_metrics";
def full: .mode == "decoded" or .mode == "raw";
def present: .mode != "empty";
def vector3: type == "array" and length == 3 and all(.[]; finite_number);
def valid:
  .ticks == 2425 and .step.samples == .ticks and .seed == 424242 and
  .size == [1920,1080] and (.headless | type == "boolean") and
  .renderer == "forward_plus" and valid_rate(.wall_s) and (.setup_and_warm_ms | nonnegative) and
  all((.frames,.step,.phases[]); timings) and ([.phases[].samples] | add) + 1 == .frames.samples and
  (if present then
     .world == $world and (.phases | flight_phases) and
     (.view.stars | positive_count and . > 60000) and .view.size == .size and .view.fixed == true and
     .view.body_fader == false and .view.bias == -2 and .view.fov == 78 and
     (.view.fixed_ev | finite_number) and .view.camera.forward[2] == 1 and
     (.view.camera | all((.forward,.up,.position_m); vector3))
   else .view == {} and .world == null and (.phases|keys) == ["empty"] end) and
  (if full then (.painted | all((.bridge,.commons,.residents); positive_count))
   else .painted == {} end);
if ([.[] | [.pair,.pace,.mode]] | sort) !=
   ([range(1; $repeats + 1) as $i | (1,4) as $p | ("empty","minimal","decoded","raw") as $m | [$i,$p,$m]] | sort)
then error("incomplete or duplicated views")
elif ($world|test("^[a-f0-9]{64}$")|not) or any(.[]; (try valid catch false) | not) then error("invalid view")
elif (map(.headless) | unique | length) != 1 or
     (map(select(present) | .view) | unique | length) != 1 or
     (map(select(full) | .painted) | unique | length) != 1
then error("camera, sky, painted scene or display diverged")
else . end
