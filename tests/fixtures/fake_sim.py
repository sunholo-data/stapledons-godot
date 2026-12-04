#!/usr/bin/env python3
"""Protocol v2 stand-in for the bridge's failure-path tests.

usage: fake_sim.py MODE [DUMP_PATH] [DELAY_MS_OR_MARKER]
       fake_sim.py big_reply DUMP_PATH MARKER gated
       fake_sim.py poll_watchdog COMMAND [ARG ...]
DUMP_PATH, if given, receives every stdin line byte for byte (tee test).
"""
import json
import math
import os
import select
import signal
import subprocess
import sys
import time
from pathlib import Path


POLL_FLOOR_US = 10000
POLL_CEILING_US = 50000
POLL_HARD_CAP_US = 80000


def poll_watchdog(argv):
    interrupted = 0
    failed = False
    declarations = 0

    def remember_signal(number, _frame):
        nonlocal interrupted
        interrupted = number

    def witness(detail):
        nonlocal failed
        failed = True
        print(f"FAIL late_stream_no_newline: drain_tick watchdog {detail}", flush=True)

    def contract_failure(detail):
        nonlocal failed
        failed = True
        print(f"FAIL late_poll_contract: {detail}", flush=True)

    def check_contract(line, terminated):
        nonlocal declarations
        fields = line.split()
        if fields[:1] != [b"late_poll_contract"]:
            return
        declarations += 1
        if declarations > 1:
            contract_failure("duplicate declaration")
            return
        try:
            if not terminated or not all(field.removeprefix(b"-").isdigit() for field in fields[1:]):
                raise ValueError
            floor, ceiling, hard_cap = map(int, fields[1:])
        except ValueError:
            contract_failure("malformed declaration")
            return
        if (floor, ceiling, hard_cap) != (POLL_FLOOR_US, POLL_CEILING_US, POLL_HARD_CAP_US):
            contract_failure(
                f"floor_us={floor} want_floor_us={POLL_FLOOR_US} "
                f"ceiling_us={ceiling} want_ceiling_us={POLL_CEILING_US} "
                f"hard_cap_us={hard_cap} want_hard_cap_us={POLL_HARD_CAP_US}"
            )
        else:
            print("ok late_poll_contract", flush=True)

    for sig in (signal.SIGHUP, signal.SIGINT, signal.SIGTERM):
        signal.signal(sig, remember_signal)
    suite_end = time.monotonic() + 90
    proc = subprocess.Popen(argv, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, start_new_session=True)
    try:
        fd = proc.stdout.fileno()
        poller = select.poll()
        poller.register(fd, select.POLLIN | select.POLLHUP | select.POLLERR)
        print(f"poll_watchdog: process_pid={proc.pid}", flush=True)
        tail = b""
        output_open = True
        pending = None
        last_index = 0
        exceeded = False
        needs_recovery = False
        while output_open or proc.poll() is None:
            if interrupted:
                return 128 + interrupted
            wake = min(suite_end, pending[2]) if pending else suite_end
            wait_ms = max(0, min(50, math.ceil((wake - time.monotonic()) * 1000)))
            if poller.poll(wait_ms):
                chunk = os.read(fd, 16384)
                if not chunk:
                    poller.unregister(fd)
                    output_open = False
                    if tail:
                        sys.stdout.buffer.write(tail + b"\n")
                        check_contract(tail, terminated=False)
                else:
                    *lines, tail = (tail + chunk).split(b"\n")
                    for line in lines:
                        sys.stdout.buffer.write(line + b"\n")
                        check_contract(line, terminated=True)
                        if line.startswith(b"late_stream begin "):
                            index, age, bound = map(int, line.split()[2:])
                            if pending or index != last_index + 1:
                                witness(f"unpaired begin at call {index}")
                                continue
                            pending = (index, age, time.monotonic() + 0.300, bound)
                            last_index = index
                        elif line.startswith(b"late_stream end "):
                            index, result, elapsed = map(int, line.split()[2:])
                            if not pending or pending[0] != index:
                                witness(f"unpaired end at call {index}")
                            else:
                                age = pending[1]
                                bound = pending[3]
                                if age < 2000000:
                                    valid = (0 <= age and result == 0 and POLL_FLOOR_US <= bound <= POLL_CEILING_US
                                             and 0 <= elapsed <= POLL_HARD_CAP_US)
                                    if valid:
                                        if elapsed <= bound:
                                            needs_recovery = False
                                        elif exceeded:
                                            valid = False
                                        else:
                                            exceeded = True
                                            needs_recovery = True
                                else:
                                    valid = result == -1 and 0 <= elapsed <= 300000 and age + elapsed <= 2500000
                                    if needs_recovery:
                                        witness("unconfirmed pending poll recovery")
                                        needs_recovery = False
                                if not valid:
                                    witness(f"call {index} age_us={age} result={result} elapsed_us={elapsed} bound_us={bound}")
                                pending = None
                sys.stdout.buffer.flush()
            now = time.monotonic()
            if pending and now >= pending[2]:
                witness(f"call {pending[0]} had no end after 300 ms")
                return 1
            if now >= suite_end:
                print("poll_watchdog: suite exceeded 90 s", flush=True)
                return 1
        if pending:
            witness(f"process exited before the end of call {pending[0]}")
        if needs_recovery:
            witness("unconfirmed pending poll recovery")
        if declarations == 0:
            contract_failure("missing declaration")
        if interrupted:
            return 128 + interrupted
        status = proc.returncode
        return max(int(failed), 128 - status if status < 0 else status)
    finally:
        try:
            os.killpg(proc.pid, signal.SIGKILL)
        except ProcessLookupError:
            pass
        proc.wait(timeout=0.3)
        proc.stdout.close()


mode = sys.argv[1]
if mode == "poll_watchdog":
    sys.exit(poll_watchdog(sys.argv[2:]))
dump = open(sys.argv[2], "wb") if len(sys.argv) > 2 and sys.argv[2] else None
delay_ms = int(sys.argv[3]) if mode == "slow_step" else 0
tick = 0
ship = {"phase": "rest", "beta": 0, "one_minus_beta": 1, "gamma": 1, "heading": {"x": 0, "y": 0, "z": -1}, "pos": {"x": 0, "y": 0, "z": 0}, "x": 0}
clock = {"tau": 0, "t": 0, "year": 0, "age": 30}
protos = {"proto_v1": {"major": 1, "minor": 1}, "proto_v3": {"major": 3, "minor": 0}, "proto_v31": {"major": 3, "minor": 1}, "proto_21": {"major": 2, "minor": 1},
          "proto_frac": {"major": 2.5, "minor": 0}, "proto_string": "2.0"}


def out(msg):
    print(json.dumps(msg, separators=(",", ":")), flush=True)


def state(full=False, changes=None):
    return {"v": 2, "type": "state", "tick": tick, "status": "ok", "changes": changes or {}, "events": [], "refused": [], "full": full}


def wait_for_release(marker, interval):
    release = Path(marker + ".release")
    stop_at = time.monotonic() + 10
    stdin = select.poll()
    stdin.register(sys.stdin.fileno(), select.POLLIN | select.POLLHUP | select.POLLERR)
    while not release.exists() and time.monotonic() < stop_at:
        if stdin.poll(0):
            raw = sys.stdin.buffer.readline()
            if not raw:
                return False
            if dump:
                dump.write(raw)
                dump.flush()
            if json.loads(raw).get("type") == "quit":
                return False
        time.sleep(interval)
    return release.exists()


def big_reply(marker, gated):
    reply = state()
    reply["padding"] = ""
    reply["padding"] = "x" * (81921 - len(json.dumps(reply, separators=(",", ":")).encode()) - 1)
    line = json.dumps(reply, separators=(",", ":")).encode() + b"\n"
    split = 32768 if gated else 69632
    try:
        if not gated:
            Path(marker + ".ready").write_text("ready")
        sys.stdout.buffer.write(line[:split])
        sys.stdout.buffer.flush()
        if gated:
            Path(marker + ".ready").write_text("ready")
            if not wait_for_release(marker, 0.0002):
                return False
        else:
            select.poll().poll(10)
        sys.stdout.buffer.write(line[split:])
        sys.stdout.buffer.flush()
    except BrokenPipeError:
        os._exit(0)
    if gated:
        Path(marker + ".tmp").write_text("flushed")
        os.replace(marker + ".tmp", marker)
    else:
        Path(marker).write_text(str(time.time_ns()))
    return True


def newline_free_stream(marker):
    pipe = sys.stdout.buffer
    chunk = b"x" * 4096
    try:
        pipe.write(chunk)
        pipe.flush()
        Path(marker).write_text(f"pid={os.getpid()} pgid={os.getpgrp()}")
        while True:
            pipe.write(chunk)
            pipe.flush()
    except BrokenPipeError:
        os._exit(0)


if mode == "v11":  # the retired v1.1 sim: unsolicited state line, then proto "1.1"
    out({"tick": 0, "beta": 0, "status": "ok"})
for raw in sys.stdin.buffer:
    if dump:
        dump.write(raw)
        dump.flush()
    msg = json.loads(raw)
    kind = msg.get("type")
    if kind == "hello":
        if mode == "silent_start":
            time.sleep(30)
        elif mode == "v11":
            out({"proto": "1.1", "tick": 0, "status": "ok"})
        else:
            out({"v": 2, "type": "hello", "proto": protos.get(mode, {"major": 2, "minor": 0}), "sim": "fake", "relativity": "0", "rng": "none-0"})
    elif kind == "new_game":
        out(state(True, {"clock": clock, "ship": ship}))
    elif kind == "input":
        if mode == "empty_exit":
            break
        elif mode == "big_reply":
            tick += 1
            if not big_reply(sys.argv[3], sys.argv[4:] == ["gated"]):
                break
        elif mode == "stimulus_step":
            stimulus_marker = sys.argv[3]
            time.sleep(1.1)
            if not wait_for_release(stimulus_marker, 0.001):
                break
            tick += 1
            out(state())
            Path(stimulus_marker + ".tmp").write_text("flushed")
            os.replace(stimulus_marker + ".tmp", stimulus_marker)
        elif mode == "exit_on_release":
            marker = sys.argv[3]
            if not wait_for_release(marker, 0.001):
                break
            tick += 1
            out(state())
            Path(marker).write_text("flushed")
            os._exit(0)
        elif mode == "newline_free_stream":
            newline_free_stream(sys.argv[3])
        elif mode == "truncated":
            sys.stdout.write('{"v":2,"type":"state","tick":')
            sys.stdout.flush()
        elif mode in ("silent_step", "ignore_quit"):
            pass
        elif mode == "skip_tick":
            tick += 2
            out(state())
        else:
            if delay_ms:
                time.sleep(delay_ms / 1000)
            tick += 1
            reply = state()
            for i, intent in enumerate(msg.get("intents", [])):
                if mode == "slow_step" and intent.get("k") == "crew_order_probe":
                    crew = {key: [] for key in ("requests", "reliefs", "heard", "resources")}
                    crew.update(turn=tick, captaincy="consent", members=[{"id": "pilot", "indicators": {}, "trust": 0.5}])
                    reply["changes"]["crew"] = crew
                    reply["refused"].append({"i": i, "reason": "fixture_refusal"})
            out(reply)
            if mode == "reply_then_exit":
                break
    elif kind == "quit":
        if mode == "ignore_quit":
            time.sleep(30)
        else:
            break
