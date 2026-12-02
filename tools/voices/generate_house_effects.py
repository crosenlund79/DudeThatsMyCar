#!/usr/bin/env python3
"""M019: the Bohemia's sound effects with ElevenLabs sound generation (one candidate each).

  python3 tools/voices/generate_house_effects.py --credits <max>

Each effect: POST /v1/sound-generation (text, duration_seconds), MP3 kept in
assets/audio/_inbox/elevenlabs/ (house__<name>.mp3), converted with ffmpeg to the game's
file assets/audio/house/<name>.ogg (mono, 44.1 kHz, peaks at -3 dBFS). Skips what exists.
Stops before the estimate (11 credits a second, as measured before) could pass --credits.
Records each in assets/audio/_inbox/elevenlabs/generation_log.json. The API key is added
by the session's network proxy; it is never read here. If a prompt is declined, its
`fallback` (tamer) is tried once.
"""
import argparse, json, os, subprocess, time, urllib.request, urllib.error

API = "https://api.elevenlabs.io"
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
INBOX = os.path.join(ROOT, "assets", "audio", "_inbox", "elevenlabs")
OUT = os.path.join(ROOT, "assets", "audio", "house")
LOG = os.path.join(INBOX, "generation_log.json")
EFFECTS = [
    ("room_1", 10.0, "Muffled through the closed door of an old hotel room: an iron bed frame creaking slowly and rhythmically, "
     "a woman's soft muffled moans and a man's low muffled grunts, quiet, distant and indistinct, no music",
     "Muffled through the closed door of an old hotel room: an iron bed frame creaking slowly and rhythmically, quiet and distant"),
    ("room_2", 10.0, "Heard through a thin hotel wall: old bed springs creaking, a man and a woman breathing heavily and murmuring, "
     "muffled, indistinct and quiet",
     "Heard through a thin hotel wall: old bed springs creaking, muffled and quiet"),
    ("room_3", 10.0, "Muffled through a closed door upstairs: a woman laughing softly and a man murmuring, then the slow creak of an old bed, "
     "quiet and indistinct",
     "Muffled through a closed door upstairs: soft laughter and murmuring, quiet and indistinct"),
    ("murmur", 12.0, "Quiet indistinct conversation and soft laughter of a few men and women in a small parlor, glasses clinking, low and relaxed, no music", None),
    ("telephone", 4.0, "An old 1930s candlestick telephone bell ringing twice in a small office", None),
    ("door_upstairs", 3.0, "An old wooden door opening and closing upstairs in a hotel corridor, slightly muffled", None),
    ("footsteps", 4.0, "High-heeled footsteps going up creaking wooden stairs, heard from below", None),
]
PER_SECOND = 11


def generate(text, seconds):
    body = json.dumps({"text": text, "duration_seconds": seconds, "prompt_influence": 0.45}).encode()
    req = urllib.request.Request(API + "/v1/sound-generation?output_format=mp3_44100_192", data=body,
        headers={"Content-Type": "application/json", "Accept": "audio/mpeg"}, method="POST")
    with urllib.request.urlopen(req, timeout=180) as r:
        return r.read(), r.headers.get("character-cost", "") or r.headers.get("x-character-count", ""), r.headers.get("request-id", "")


def convert(mp3, ogg):
    peak = subprocess.run(["ffmpeg", "-hide_banner", "-i", mp3, "-af", "volumedetect", "-f", "null", "-"],
        capture_output=True, text=True).stderr
    mx = -3.0
    for line in peak.splitlines():
        if "max_volume:" in line:
            mx = float(line.split("max_volume:")[1].split("dB")[0])
    subprocess.run(["ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-i", mp3, "-ac", "1", "-ar", "44100",
        "-af", "volume=%.2fdB" % (-3.0 - mx), "-c:a", "libvorbis", "-q:a", "5", ogg], check=True)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--credits", type=int, required=True)
    a = ap.parse_args()
    os.makedirs(OUT, exist_ok=True)
    log = json.load(open(LOG))
    spent = 0
    for name, secs, prompt, fallback in EFFECTS:
        ogg = os.path.join(OUT, name + ".ogg")
        if os.path.exists(ogg):
            continue
        est = int(secs * PER_SECOND)
        if spent + est > a.credits:
            print("stopping: the next would pass --credits")
            break
        used_prompt = prompt
        try:
            data, cost, rid = generate(prompt, secs)
        except urllib.error.HTTPError as e:
            print("declined or failed (%s): %s" % (e.code, name))
            if not fallback:
                continue
            used_prompt = fallback
            data, cost, rid = generate(fallback, secs)
        mp3 = os.path.join(INBOX, "house__%s.mp3" % name)
        open(mp3, "wb").write(data)
        convert(mp3, ogg)
        credits = int(float(cost)) if cost else est
        spent += credits
        log["sounds"].append({"hook": "house/" + name, "duration_s": secs, "prompt": used_prompt, "credits": credits,
            "bytes": len(data), "file": os.path.basename(mp3), "format": "mp3_44100_192", "request_id": rid,
            "generated": time.strftime("%Y-%m-%d %H:%M UTC", time.gmtime()), "milestone": "M019"})
        log["total_credits"] = int(log.get("total_credits", 0)) + credits
        print("made house/%s (%s credits%s)%s" % (name, credits, "" if cost else ", estimated", "" if used_prompt == prompt else " [fallback prompt]"))
    json.dump(log, open(LOG, "w"), indent=1)
    print("spent about %d credits" % spent)


if __name__ == "__main__":
    main()
