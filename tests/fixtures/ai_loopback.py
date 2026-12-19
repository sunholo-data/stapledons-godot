#!/usr/bin/env python3
"""Loopback fixture server for `make ai-loopback` (harness; CLAUDE.md "Python").

usage: ai_loopback.py serve DIR     serve on 127.0.0.1 (ephemeral port, written
                                    to DIR/port) until DIR/stop appears
       ai_loopback.py check DIR KEY_GEMINI KEY_OPENROUTER
       ai_loopback.py checkkeys DIR KEY_GEMINI KEY_OPENROUTER BAD_KEY

It stands in for OpenRouter chat completions and Gemini TTS so the std/net
halves of ai/adapters.ail run with fake keys and no network. Every request is
logged to DIR/requests.ndjson (method, path, the two auth headers, body). The
first chat completion is answered with the "Wait" fixture (bad_output), so the
adapter must retry; later ones get openrouter_ok.json. TTS answers
gemini_tts_ok.json (output tokens set inside the cap). `check` asserts the URLs, headers, bodies and the retry,
and that neither key appears in the lane's stdout/stderr or in DIR/cache.

R3-AI-PANEL-V2 (`make ai-key-check`): the key check's free GETs,
/v1beta/models (x-goog-api-key) and /api/v1/key (Bearer), answer 200 for a
key listed in DIR/good_keys and 403 (Gemini) or 401 (OpenRouter) otherwise.
`checkkeys` asserts the printed statuses, the headers, that nothing but
the lane's own files was written, and that no key reached any output.
"""
import http.server
import json
import base64
import os
import struct
import sys
import threading

FIX = os.path.join(os.path.dirname(__file__), "..", "..", "ai", "fixtures", "responses")
OR_PATH = "/api/v1/chat/completions"
TTS_PATH = "/v1beta/models/gemini-2.5-flash-preview-tts:generateContent"


# W16-1 plate: a 1344x768 baseline JPEG header (SOI, APP0, SOF0, EOI): enough for the service's
# dimension read, unequal sides above 255; and a 64x64-looking thought part that must be skipped.
PLATE_W, PLATE_H = 1344, 768


def plate_jpeg():
    app0 = b"\xff\xe0" + struct.pack(">H", 16) + b"JFIF\x00\x01\x01\x00\x00\x01\x00\x01\x00\x00"
    sof = b"\xff\xc0" + struct.pack(">HBHHB", 17, 8, PLATE_H, PLATE_W, 3) + bytes([1, 0x22, 0, 2, 0x11, 1, 3, 0x11, 1])
    return b"\xff\xd8" + app0 + sof + b"\xff\xd9"


def plate_reply():
    thought = open(os.path.join(os.path.dirname(__file__), "..", "..", "ai", "fixtures", "stub_portrait_neutral.png"), "rb").read()
    part = lambda mime, data, extra: dict({"inlineData": {"mimeType": mime, "data": base64.b64encode(data).decode()}}, **extra)
    return json.dumps({"candidates": [{"content": {"role": "model", "parts": [
        {"text": "plate"}, part("image/png", thought, {"thoughtSignature": "fixture"}), part("image/jpeg", plate_jpeg(), {})]},
        "finishReason": "STOP"}], "usageMetadata": {"promptTokenCount": 40, "candidatesTokenCount": 1200}}).encode()


def is_plate_path(path):
    return path.startswith("/v1beta/models/") and path.endswith(":generateContent") and path != TTS_PATH


def fixture(name):
    with open(os.path.join(FIX, name), "rb") as f:
        return f.read()


def serve(d):
    log = open(os.path.join(d, "requests.ndjson"), "a")
    seen = {"or": 0}

    good_path = os.path.join(d, "good_keys")
    good = set(open(good_path).read().split()) if os.path.exists(good_path) else set()

    class H(http.server.BaseHTTPRequestHandler):
        def log_message(self, *a):
            pass

        def do_GET(self):
            log.write(json.dumps({"method": "GET", "path": self.path,
                                  "authorization": self.headers.get("Authorization"),
                                  "x_goog_api_key": self.headers.get("x-goog-api-key")}) + "\n")
            log.flush()
            if self.path == "/v1beta/models?pageSize=1":
                ok = self.headers.get("x-goog-api-key") in good
                code, out = (200, b'{"models":[{"name":"models/fixture"}]}') if ok else (403, b'{"error":{"status":"PERMISSION_DENIED"}}')
            elif self.path == "/api/v1/key":
                auth = self.headers.get("Authorization") or ""
                ok = auth.startswith("Bearer ") and auth[7:] in good
                code, out = (200, b'{"data":{"label":"fixture","usage":0}}') if ok else (401, b'{"error":{"code":401}}')
            else:
                code, out = 404, b"{}"
            self.send_response(code)
            self.send_header("Content-Type", "application/json")
            self.send_header("Content-Length", str(len(out)))
            self.end_headers()
            self.wfile.write(out)

        def do_POST(self):
            body = self.rfile.read(int(self.headers.get("Content-Length", 0))).decode()
            log.write(json.dumps({"method": "POST", "path": self.path,
                                  "authorization": self.headers.get("Authorization"),
                                  "x_goog_api_key": self.headers.get("x-goog-api-key"),
                                  "content_type": self.headers.get("Content-Type"), "body": body}) + "\n")
            log.flush()
            if self.path.startswith("/drop/"):
                # AI.9 hardening: the call was sent, no reply comes back (transport error after send).
                self.close_connection = True
                self.connection.shutdown(2)
                return
            if self.path == "/nocontent" + OR_PATH:
                # AI.9: billed (usage reported) but no content: provider_error, still charged.
                out = json.dumps({"id": "gen-billed", "choices": [{"finish_reason": "stop", "message": {"role": "assistant"}}],
                                  "usage": {"prompt_tokens": 312, "completion_tokens": 27}}).encode()
            elif self.path == "/capped" + TTS_PATH:
                # AI.9: the committed fixture as is: 118 output tokens over a cap of 98, bad_output, still charged.
                out = fixture("gemini_tts_ok.json")
            elif self.path == OR_PATH:
                seen["or"] += 1
                out = fixture("openrouter_wait.json" if seen["or"] == 1 else "openrouter_ok.json")
            elif is_plate_path(self.path):
                out = plate_reply()
            elif self.path == TTS_PATH:
                # The fixture reports 118 output tokens; a one-segment line's cap is
                # 2 * 24 + 50 = 98, so as committed it is (rightly) cut-off speech.
                # Here it reports 40, inside the cap, so the success path runs too.
                d = json.loads(fixture("gemini_tts_ok.json"))
                d["usageMetadata"]["candidatesTokenCount"] = 40
                out = json.dumps(d).encode()
            else:
                self.send_response(404)
                self.end_headers()
                return
            self.send_response(200)
            self.send_header("Content-Type", "application/json")
            self.send_header("Content-Length", str(len(out)))
            self.end_headers()
            self.wfile.write(out)

    srv = http.server.ThreadingHTTPServer(("127.0.0.1", 0), H)
    with open(os.path.join(d, "port.tmp"), "w") as f:
        f.write(str(srv.server_address[1]))
    os.rename(os.path.join(d, "port.tmp"), os.path.join(d, "port"))
    threading.Thread(target=srv.serve_forever, daemon=True).start()
    stop = os.path.join(d, "stop")
    for _ in range(1200):  # at most 60 s
        if os.path.exists(stop):
            break
        threading.Event().wait(0.05)
    srv.shutdown()


def check(d, kg, ko):
    fails = []
    reqs = [json.loads(l) for l in open(os.path.join(d, "requests.ndjson"))]
    ors = [r for r in reqs if r["path"] == OR_PATH]
    tts = [r for r in reqs if r["path"] == TTS_PATH]
    billed = [r for r in reqs if r["path"] in ("/nocontent" + OR_PATH, "/capped" + TTS_PATH)]
    plates = [r for r in reqs if is_plate_path(r["path"])]
    dropped = [r for r in reqs if r["path"] in ("/drop" + OR_PATH, "/drop" + TTS_PATH)]
    if len(ors) != 2:
        fails.append("expected 2 chat completions (one retry after the Wait fixture), got %d" % len(ors))
    for r in ors:
        b = json.loads(r["body"])
        if r["authorization"] != "Bearer " + ko or r["x_goog_api_key"] is not None:
            fails.append("chat completion auth headers wrong")
        if r["content_type"] != "application/json" or b.get("model") != "mistralai/mistral-nemo" \
                or [m["role"] for m in b.get("messages", [])] != ["system", "user"] or b.get("max_tokens") != 172:
            fails.append("chat completion body wrong: %s" % r["body"][:200])
    if len(tts) != 1:
        fails.append("expected 1 TTS call (one segment), got %d" % len(tts))
    for r in tts:
        b = json.loads(r["body"])
        if r["x_goog_api_key"] != kg or r["authorization"] is not None:
            fails.append("TTS auth headers wrong")
        if "Stub line one for medic." not in r["body"] or "generationConfig" not in b:
            fails.append("TTS body wrong: %s" % r["body"][:200])
    if len(plates) != 1:
        fails.append("expected 1 plate generateContent POST, got %d" % len(plates))
    for r in plates:
        b = json.loads(r["body"])
        ic = b.get("generationConfig", {}).get("imageConfig", {})
        if r["x_goog_api_key"] != kg or r["authorization"] is not None or r["content_type"] != "application/json":
            fails.append("plate auth headers wrong")
        if ic.get("aspectRatio") != "16:9" or ic.get("imageSize") != "2K" or ic.get("background") != "OPAQUE" \
                or "Stage: lincos_decoded" not in r["body"]:
            fails.append("plate body wrong: %s" % r["body"][:300])
    # The lane runs liveImageAt, so the service's own call to it is checked as text (judge F2, iteration 167):
    # a liveRun that called std/ai directly for every image would pass every runtime check above.
    svc = open(os.path.join(os.path.dirname(__file__), "..", "..", "ai", "service.ail")).read()
    if "match liveImageAt(geminiBase(), k.gemini, j, geminiImage) {" not in svc:
        fails.append("liveRun does not send images through liveImageAt (the dispatcher this lane runs)")
    lane = open(os.path.join(d, "lane.out")).read()
    if "plate: route gemini, %dx%d" % (PLATE_W, PLATE_H) not in lane.splitlines() or '"req":"30","status":"ok","kind":"plate"' not in lane:
        fails.append("plate not dispatched to Gemini and stored as the JPEG: %s" % lane[-300:])
    pidx = [json.loads(l) for l in open(os.path.join(d, "cache", "index.ndjson")) if '"plate"' in l] if os.path.exists(os.path.join(d, "cache", "index.ndjson")) else []
    if len(pidx) != 1 or pidx[0].get("mime") != "image/jpeg" or pidx[0].get("ext") != "jpg" or pidx[0].get("width") != PLATE_W or pidx[0].get("height") != PLATE_H:
        fails.append("plate index line is not the JPEG: %s" % pidx)
    else:
        blob = os.path.join(d, "cache", "blobs", pidx[0]["sha256"][:2], pidx[0]["sha256"] + ".jpg")
        if not os.path.exists(blob) or open(blob, "rb").read() != plate_jpeg():
            fails.append("plate blob is not the served JPEG bytes: %s" % blob)
    pu = [json.loads(l) for l in open(os.path.join(d, "cache", "usage.ndjson")) if '"req":"30"' in l] if os.path.exists(os.path.join(d, "cache", "usage.ndjson")) else []
    if len(pu) != 1 or pu[0].get("calls") != 1 or not pu[0].get("usd", 0) > 0:
        fails.append("plate has not exactly one charged usage line: %s" % pu)
    if '"req":"1","status":"ok"' not in lane or '"req":"12","status":"ok","kind":"voice"' not in lane:
        fails.append("lane results not ok: %s" % lane[-400:])
    # AI.9: each billed failure is one call with its tokens, a nonzero charge and a usage line.
    want = {"openrouter": "billed openrouter: provider_error, 1 calls, 312+27 tokens, ledger 0 -> ",
            "tts": "billed tts: bad_output, 1 calls, "}
    for k, w in want.items():
        line = next((l for l in lane.splitlines() if l.startswith("billed " + k + ":")), "")
        nano = line.rsplit("-> ", 1)[-1].split(" ")[0] if "-> " in line else ""
        if not line.startswith(w) or not nano.isdigit() or int(nano) <= 0:
            fails.append("billed %s failure not charged: %r" % (k, line))
    # AI.9 hardening: a call sent but never answered is charged at its cap: the
    # OpenRouter text cap is 172 output tokens, the one-segment TTS cap 98.
    want = {"dropped openrouter": "dropped openrouter: provider_error, 1 calls, ", "dropped tts": "dropped tts: provider_error, 1 calls, 6+98 tokens"}
    for k, w in want.items():
        line = next((l for l in lane.splitlines() if l.startswith("billed " + k + ":")), "")
        nano = line.rsplit("-> ", 1)[-1].split(" ")[0] if "-> " in line else ""
        if not line.startswith("billed " + w) or not nano.isdigit() or int(nano) <= 0 or (k == "dropped openrouter" and "+172 tokens" not in line):
            fails.append("%s call not charged: %r" % (k, line))
    res = os.path.join(d, "cache", "inflight.json")
    rv = json.loads(open(res).read()) if os.path.exists(res) else {}
    est = next((l.split(": ")[1].split(" ")[0] for l in lane.splitlines() if l.startswith("reserved 912: ")), "")
    if rv.get("req") != "912" or rv.get("provisional") is not True or rv.get("route") != "gemini" or not est.isdigit() \
            or int(est) <= 0 or round(rv.get("usd", 0) * 1e9) != int(est):
        fails.append("reservation (inflight.json) is not the worst case of 912: %s vs %s" % (rv, est))
    usage = open(os.path.join(d, "cache", "usage.ndjson")).read() if os.path.exists(os.path.join(d, "cache", "usage.ndjson")) else ""
    for req in ("b1", "b12", "d1", "d12"):
        lines = [json.loads(l) for l in usage.splitlines() if json.loads(l).get("req") == req]
        if len(lines) != 1 or lines[0]["calls"] != 1 or not lines[0]["usd"] > 0:
            fails.append("usage.ndjson has no charged line for billed failure %s: %s" % (req, lines))
    if len(billed) != 2:
        fails.append("expected 2 billed-failure calls (/nocontent, /capped), got %d" % len(billed))
    if len(dropped) != 2:
        fails.append("expected 2 dropped calls (/drop chat completion, /drop TTS), got %d" % len(dropped))
    if len(reqs) != len(ors) + len(tts) + len(plates) + len(billed) + len(dropped):
        fails.append("unexpected paths: %s" % sorted({r["path"] for r in reqs}))
    places = [os.path.join(d, "lane.out"), os.path.join(d, "lane.err")]
    for root, _, files in os.walk(os.path.join(d, "cache")):
        places += [os.path.join(root, f) for f in files]
    for p in places:
        data = open(p, "rb").read()
        for k in (kg, ko):
            if k.encode() in data:
                fails.append("key text in %s" % os.path.relpath(p, d))
    for f in fails:
        print("FAIL " + f)
    print("ai-loopback: %d chat completions (Bearer, retry after Wait), %d TTS (x-goog-api-key), %d plate JPEG (Gemini generateContent, 16:9 2K OPAQUE, jpg blob, one usage line), %d billed failures and %d dropped calls charged, reservation = worst case; keys absent from stdout, stderr and %d cache files%s"
          % (len(ors), len(tts), len(plates), len(billed), len(dropped), len(places) - 2, "" if not fails else " -- FAILED"))
    return 1 if fails else 0


def checkkeys(d, kg, ko, bad):
    """R3-AI-PANEL-V2 AC7: the six key-check outcomes, headers, no writes, no key text."""
    fails = []
    want = {"gemini_good": "ok", "gemini_bad": "rejected", "gemini_closed": "offline",
            "openrouter_good": "ok", "openrouter_bad": "rejected", "openrouter_closed": "offline",
            "gemini_empty": "no_key", "openrouter_empty": "no_key"}
    for case, status in want.items():
        p = case.split("_")[0]
        out = open(os.path.join(d, case + ".out")).read()
        if out != '{"check":"%s","status":"%s"}\n' % (p, status):
            fails.append("%s: want %s, got %r" % (case, status, out[:200]))
    reqs = [json.loads(l) for l in open(os.path.join(d, "requests.ndjson"))]
    g = [r for r in reqs if r["path"] == "/v1beta/models?pageSize=1"]
    o = [r for r in reqs if r["path"] == "/api/v1/key"]
    if sorted(r["x_goog_api_key"] for r in g) != sorted([kg, bad]) or any(r["authorization"] for r in g):
        fails.append("gemini check headers wrong")
    if sorted(r["authorization"] for r in o) != sorted(["Bearer " + ko, "Bearer " + bad]) or any(r["x_goog_api_key"] for r in o):
        fails.append("openrouter check headers wrong")
    if len(reqs) != 4 or any(r["method"] != "GET" for r in reqs):
        fails.append("expected 4 GETs (good and bad key per provider), got %s" % [(r["method"], r["path"]) for r in reqs])
    expected = {"port", "requests.ndjson", "good_keys", "stop", "key_good_g", "key_good_o", "key_bad", "key_empty"}
    expected |= {c + ext for c in want for ext in (".out", ".err")}
    extra = sorted(set(os.listdir(d)) - expected)
    if extra:
        fails.append("the check wrote files (it must write nothing): %s" % extra)
    for c in want:
        for ext in (".out", ".err"):
            data = open(os.path.join(d, c + ext), "rb").read()
            for k in (kg, ko, bad):
                if k.encode() in data:
                    fails.append("key text in %s%s" % (c, ext))
    for f in fails:
        print("FAIL " + f)
    print("ai-key-check: %d outcomes (ok, rejected, offline, no_key per provider), %d GETs with the right auth header, no files written, keys absent from %d outputs%s"
          % (len(want), len(reqs), 2 * len(want), "" if not fails else " -- FAILED"))
    return 1 if fails else 0


if __name__ == "__main__":
    if sys.argv[1] == "serve":
        serve(sys.argv[2])
    elif sys.argv[1] == "checkkeys":
        sys.exit(checkkeys(sys.argv[2], sys.argv[3], sys.argv[4], sys.argv[5]))
    else:
        sys.exit(check(sys.argv[2], sys.argv[3], sys.argv[4]))
