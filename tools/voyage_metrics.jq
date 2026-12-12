# jq orders strings and objects above numbers. Check types first, including
# for rates derived from the same clock as the supplied elapsed duration.
def finite_number: type == "number" and isfinite and (isnan | not);
def nonnegative: finite_number and . >= 0;
def positive: finite_number and . > 0;
def count_ok: nonnegative and floor == .;
def positive_count: count_ok and . > 0;
def valid_rate($seconds):
  ($seconds | positive) and (.ticks_per_second | positive) and
  (((.ticks_per_second * $seconds - .ticks) | fabs) < 0.00001);
def timings:
  (.samples | positive_count) and
  all((.mean_ms,.p50_ms,.p95_ms,.p99_ms,.maximum_ms); nonnegative) and
  .p50_ms <= .p95_ms and .p95_ms <= .p99_ms and .p99_ms <= .maximum_ms and
  .mean_ms <= .maximum_ms and
  all((.over_33,.over_50,.over_100); count_ok) and
  .over_100 <= .over_50 and .over_50 <= .over_33 and .over_33 <= .samples;
def flight_phases: keys == ["at_rest","boosting","braking","cruising"];
