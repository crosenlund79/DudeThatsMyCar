#!/usr/bin/env python3
"""M017: make the recorded lines the game plays (VoiceCast) with ElevenLabs text to speech.

  python3 tools/voices/generate_lines.py <voice_script.json> --credits <max new credits> [--only <file prefix>] [--limit N]

Reads the script written by tools/voices/voice_script_writer.gd. For every line whose
OGG is not in assets/audio/ yet (nor supplied in custom/audio/): one request to
POST /v1/text-to-speech/<voice id> with the model named in the script (never a
default), one candidate, MP3 44.1 kHz; converted with ffmpeg to the game's file -
mono OGG, 44.1 kHz, the silence at both ends trimmed, peaks set to -3 dBFS.
The account's characters used (GET /v1/usage/character-stats) are read before the
first request and after every ten; generation stops before the next request could
pass --credits. Each line made is recorded in assets/audio/voice/generation_log.json
(text, voice, model, characters, request id, time). The API key is never read here:
the session's network proxy adds it to requests for api.elevenlabs.io.
"""
import argparse, json, os, subprocess, sys, tempfile, time, urllib.request

API = "https://api.elevenlabs.io"
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
LOG = os.path.join(ROOT, "assets", "audio", "voice", "generation_log.json")


def get_json(path):
    with urllib.request.urlopen(urllib.request.Request(API + path, headers={"Accept": "application/json"}), timeout=60) as r:
        return json.load(r)


def used():
    """The account's characters used over the last two days (GET /v1/usage/character-stats; the
    subscription's own counter was seen not to move while lines were being made)."""
    now = int(time.time())
    d = get_json("/v1/usage/character-stats?start_unix=%d000&end_unix=%d000" % (now - 2 * 86400, now))
    return int(round(sum(float(x) for x in d["usage"]["All"])))


def tts(voice, text, model):
    body = json.dumps({"text": text, "model_id": model}).encode()
    req = urllib.request.Request(API + "/v1/text-to-speech/%s?output_format=mp3_44100_128" % voice, data=body,
        headers={"Content-Type": "application/json", "Accept": "audio/mpeg"}, method="POST")
    with urllib.request.urlopen(req, timeout=120) as r:
        return r.read(), r.headers.get("request-id", ""), r.headers.get("x-character-count", "")


def convert(mp3, ogg):
    peak = subprocess.run(["ffmpeg", "-hide_banner", "-i", mp3, "-af", "volumedetect", "-f", "null", "-"],
        capture_output=True, text=True).stderr
    mx = -3.0
    for line in peak.splitlines():
        if "max_volume:" in line:
            mx = float(line.split("max_volume:")[1].split("dB")[0])
    gain = max(-12.0, min(12.0, -3.0 - mx))
    trim = ("silenceremove=start_periods=1:start_threshold=-50dB:start_silence=0.05,"
            "areverse,silenceremove=start_periods=1:start_threshold=-50dB:start_silence=0.12,areverse")
    os.makedirs(os.path.dirname(ogg), exist_ok=True)
    subprocess.run(["ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-i", mp3, "-af", "%s,volume=%.2fdB" % (trim, gain),
        "-ac", "1", "-ar", "44100", "-c:a", "libvorbis", "-q:a", "5", ogg], check=True)
    return gain


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("script")
    ap.add_argument("--credits", type=int, required=True, help="most new characters to spend in this run")
    ap.add_argument("--only", default="", help="only files starting with this")
    ap.add_argument("--limit", type=int, default=0, help="at most this many lines")
    a = ap.parse_args()
    script = json.load(open(a.script))
    model = script["model"]
    log = json.load(open(LOG)) if os.path.exists(LOG) else {"model": model, "lines": []}
    todo = []
    for l in script["lines"]:
        ogg = os.path.join(ROOT, "assets", "audio", l["file"] + ".ogg")
        custom = any(os.path.exists(os.path.join(ROOT, "custom", "audio", l["file"] + e)) for e in (".ogg", ".wav", ".mp3"))
        if l["file"].startswith(a.only) and not os.path.exists(ogg) and not custom:
            todo.append((l, ogg))
    if a.limit:
        todo = todo[:a.limit]
    start = used()
    print("account characters used before: %d; lines to make: %d (%d characters)" % (start, len(todo), sum(len(l["text"]) for l, _ in todo)))
    spent = 0
    tmp = tempfile.mkdtemp()
    for i, (l, ogg) in enumerate(todo):
        text = l["text"].replace("*", "")
        if spent + len(text) > a.credits:
            print("stopping: the next line would pass the run's ceiling"); break
        mp3, rid, chars = tts(l["voice"], text, model)
        path = os.path.join(tmp, "line.mp3")
        open(path, "wb").write(mp3)
        gain = convert(path, ogg)
        spent += int(chars) if chars.isdigit() else len(text)
        log["lines"].append({"file": l["file"], "text": text, "role": l["role"], "voice": l["voice"], "model": model,
            "characters": int(chars) if chars.isdigit() else len(text), "request_id": rid, "mp3_bytes": len(mp3),
            "gain_db": round(gain, 2), "made": time.strftime("%Y-%m-%d %H:%M UTC", time.gmtime())})
        if (i + 1) % 10 == 0:
            now = used()
            print("  %d made; account characters used now %d (+%d)" % (i + 1, now, now - start))
            if now - start > a.credits:
                print("stopping: the account shows more than the run's ceiling"); break
    end = used()
    log.setdefault("runs", []).append({"before": start, "after": end, "lines": len(log["lines"]), "time": time.strftime("%Y-%m-%d %H:%M UTC", time.gmtime())})
    json.dump(log, open(LOG, "w"), indent=1, ensure_ascii=False)
    print("account characters used after: %d (+%d this run)" % (end, end - start))


if __name__ == "__main__":
    main()
