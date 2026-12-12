# Validate completeness and identity before publishing any timings.
def digest: type == "string" and test("^[a-f0-9]{64}$");
def complete:
  .ticks == 2425 and .arrivals == 2 and .seconds > 0 and .minor == 21 and
  .headless and .entry == "main" and .world == .raw.world and .world == .decoded.world and
  .raw.apply.samples == .ticks and .decoded.apply.samples == .ticks and
  .orders.samples == 9 and .receipt.orders.samples == 9 and
  .receipt.heartbeat.samples == .ticks - .orders.samples and
  .late_slots >= 0 and .heartbeat.samples == .receipt.heartbeat.samples + 1 + .late_slots and
  .boundary.samples == .orders.samples + .heartbeat.samples and
  (.inputs | digest) and (.initial | digest) and (.replies | digest) and (.world | digest) and
  (.arm as $a | {"A":["old","blocking"],"B":["new","blocking"],"C":["old","poll"],"D":["new","poll"]}[$a] == [.runtime,.mode]);
if ([.[] | [.pair, .pace, .arm]] | sort) !=
   ([range(1; $repeats + 1) as $i | (1,4) as $s | ("A","B","C","D") as $a | [$i,$s,$a]] | sort)
then error("incomplete or duplicated comparison")
elif any(.[]; complete | not) then error("invalid run")
elif (map([.inputs, .initial, .replies, .world]) | unique | length) != 1
then error("inputs, initial state, replies or final world diverged")
else . end
