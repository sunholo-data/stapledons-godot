# Input is one array. One final interval follows the last scheduled tick and
# has no phase. These comparisons require the same rendered scene in every pair.
def full: .mode == "decoded" or .mode == "raw";
def present: .mode != "empty";
def valid:
  .ticks == 2425 and .step.samples == .ticks and .seed == 424242 and
  .size == [1920,1080] and (.headless | type == "boolean") and
  .renderer == "forward_plus" and .wall_s > 0 and .ticks_per_second > 0 and
  (.phases | all(.[]; .samples > 0)) and ([.phases[].samples] | add) + 1 == .frames.samples and
  (if present then
     .world == $world and (.phases|keys) == ["at_rest","boosting","braking","cruising"] and
     .view.stars > 60000 and .view.size == .size and .view.fixed == true and
     .view.body_fader == false and .view.bias == -2 and .view.fov == 78 and
     (.view.fixed_ev|type == "number") and .view.camera.forward[2] == 1
   else .view == {} and .world == null and (.phases|keys) == ["empty"] end) and
  (if full then .painted.bridge > 0 and .painted.commons > 0 and .painted.residents > 0
   else .painted == {} end);
if ([.[] | [.pair,.pace,.mode]] | sort) !=
   ([range(1; $repeats + 1) as $i | (1,4) as $p | ("empty","minimal","decoded","raw") as $m | [$i,$p,$m]] | sort)
then error("incomplete or duplicated views")
elif ($world|test("^[a-f0-9]{64}$")|not) or any(.[]; valid | not) then error("invalid view")
elif (map(.headless) | unique | length) != 1 or
     (map(select(present) | .view) | unique | length) != 1 or
     (map(select(full) | .painted) | unique | length) != 1
then error("camera, sky, painted scene or display diverged")
else . end
