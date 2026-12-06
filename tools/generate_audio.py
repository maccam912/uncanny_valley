"""Generate missing sound effects, music beds and Nibs's voice with ElevenLabs.

Credentials stay on the build host: set ELEVENLABS_API_KEY or keep a private,
owner-only key in ~/.config/<uncanny_valley|home-twenty|24hrtowing>/elevenlabs.key.
Existing recordings are kept. Delete one to roll it again. The layered "Again"
mixes are rebuilt when the lead recording changes.

    python3 tools/generate_audio.py            # everything missing
    python3 tools/generate_audio.py swap pop   # just these
"""
import argparse
import json
import os
from pathlib import Path
import stat
import subprocess
import sys
import tempfile
import urllib.error
import urllib.request
from concurrent.futures import ThreadPoolExecutor

ROOT = Path(__file__).resolve().parents[1]
SFX = ROOT / "assets/audio/sfx"
MUSIC = ROOT / "assets/audio/music"
VOICE = ROOT / "assets/audio/voice"

CUTE = "cute mobile puzzle game"
# name: (seconds, loop, prompt)
EFFECTS = {
    # Tile movement
    "swap": (0.5, False, f"Soft bubbly whoosh of two candy pieces swapping places, quick and light, {CUTE} UI sound."),
    "invalid": (0.6, False, f"Short soft rubbery boing then bonk, a denied move in a {CUTE}."),
    "land": (0.5, False, "Tiny soft plastic tick of a small candy piece landing on a wooden board, single short tap."),
    "select": (0.5, False, f"Tiny soft squeaky pop as a toy is picked up, {CUTE} tile select."),
    # Matches
    "match3": (0.8, False, f"Bright sparkly magical chime pop, single clean bell tone with glitter, {CUTE} match of three."),
    "match4": (1.0, False, f"Bigger sparkly magical chime with a rising shimmer, {CUTE} match of four."),
    "match5": (1.6, False, f"Big rainbow magical chime burst with sparkles and a soft choir ahh, {CUTE} jackpot match."),
    "chime": (1.4, False, "Single clear soft glockenspiel note with a gentle sparkle tail. One note only."),
    "pop": (0.5, False, "Cute juicy cartoon bubble pop, soft and round, single pop."),
    # Specials
    "lantern_make": (1.0, False, "Warm magical lantern igniting with a soft whoomp and a twinkle."),
    "lantern_fire": (1.0, False, f"Fast bright magical light beam zap sweeping across, sparkly laser swoosh, {CUTE}."),
    "bomb_make": (1.0, False, "Bubbling cauldron charging up with a magical gulp and fizz."),
    "bomb_fire": (1.2, False, "Soft cartoon magic explosion poof with sparkles and a bassy thump."),
    "orb_make": (1.4, False, "Crystal ball humming to life with a shimmering magical swell."),
    "orb_fire": (1.8, False, "Magical crystal ball discharge, many sparkly electric zaps chaining across a board, twinkling cascade."),
    "hand_make": (1.2, False, "Wet fleshy creak of long fingers flexing and knuckles slowly cracking, unsettling, close."),
    "hand_fire": (1.2, False, "A large leathery hand grabbing and squeezing tight with a knuckle crunch, creepy, close."),
    # Hint, UI
    "hint": (1.0, False, "Gentle twinkling hint chime, two soft rising notes, cute and inviting."),
    "tap": (0.5, False, f"Soft bubbly UI button tap click, {CUTE}."),
    "back": (0.5, False, f"Soft descending bubbly UI back button click, {CUTE}."),
    "open": (0.6, False, f"Popup window opening, quick soft whoosh with a sparkle, {CUTE}."),
    "close": (0.5, False, f"Popup window closing, soft quick swoosh down, {CUTE}."),
    # Level flow and results
    "level_start": (1.6, False, f"Cheerful short magical harp glissando and twinkle, level start jingle for a {CUTE}."),
    "fanfare": (3.0, False, f"Short cheerful victory fanfare jingle on glockenspiel and ukulele, {CUTE} level complete."),
    "fail": (2.2, False, f"Short sad cute trombone wah wah wah descending, {CUTE} level failed."),
    "star": (0.9, False, "Bright sparkly star award ding with shimmer, single star."),
    "star_blink": (0.5, False, "Tiny soft wet eyelid blink, one small click, quiet."),
    "eye_close": (0.8, False, "Soft wet squelchy eyelid slowly closing, quiet and unsettling."),
    "seal_tick": (0.5, False, "Single dry tick of a small mechanical counter wheel, quiet."),
    # Rewards
    "claim": (1.2, False, "Cheerful reward claim jingle with coins and sparkles."),
    "wheel_tick": (0.5, False, "Single plastic prize wheel clicker tick, short."),
    "wheel_land": (1.4, False, "Prize wheel stops, two bright ding chimes of a win."),
    "coin": (0.5, False, "Small gold coin clink, single."),
    "piggy_crack": (1.4, False, "Ceramic piggy bank cracking and breaking open with coins spilling out."),
    "heart": (0.9, False, "Cute heart refill pop with a warm sparkle."),
    # Glitches
    "glitch": (0.5, False, "Short harsh digital glitch blip, corrupted audio stutter."),
    "lowres": (1.2, False, "Muffled downward bitcrushed whoosh as if audio quality collapses, lo-fi."),
    "thud": (0.6, False, "Dull heavy stone thud, dead and muffled, something that refuses to move."),
    "undo": (0.9, False, "Reverse whoosh sucking backwards in time, short tape rewind."),
    "creak": (1.8, False, "Slow wooden creak of something very large shifting its weight, old floorboards, unsettling."),
    "teeth": (1.0, False, "Small teeth clattering onto a hard plastic tray, tiny ceramic clicks."),
    "seal_crack": (1.4, False, "Deep resonant stone seal cracking, low rumble with one sharp crack, ominous."),
    "freeze": (1.6, False, "Harsh digital audio buffer freeze buzz, a stuck looping glitch tone that cuts off."),
    "relaunch": (1.6, False, "Gentle cheerful app startup chime, soft bell."),
    "breath": (1.8, False, "One slow close human breath in through the nose and out, intimate, in a quiet room."),
    "knock": (1.0, False, "Two soft knocks on the other side of a pane of glass, muffled, very close."),
    "notify": (0.9, False, "Cute two-note bubbly notification ping."),
    "heartbeat": (2.0, False, "One slow deep soft heartbeat, lub dub, then silence."),
    "whisper": (3.0, False, "Many overlapping quiet whispers in an unknown language, breathy and close, unintelligible."),
    # Finale
    "place": (0.5, False, "Stone tile set into a socket with a satisfying solid clack."),
    "shatter": (1.3, False, "Ceramic tiles shattering, sharp glassy break."),
    "seal_restore": (1.8, False, "A warm deep bell tone and a heavy wax seal pressing shut, soothing and final."),
    "flip": (1.4, False, "Low ominous whoosh, like a room slowly turning upside down."),
    "sting_sealed": (4.0, False, "Gentle music box melody slowing down and stopping, bittersweet."),
    "sting_out": (4.0, False, "Bright generic upbeat corporate ukulele jingle, cheerful and hollow."),
    "sting_never": (4.0, False, "Solemn soft choir chord resolving, then a heavy lock clicking shut."),
    # Nibs, non-verbal
    "babble1": (1.6, False, "Cute high pitched cartoon creature babbling happy gibberish syllables, like a tiny chirpy imp, no real words."),
    "babble2": (1.6, False, "Cute small cartoon creature chattering excited gibberish, squeaky and friendly, no real words."),
    "babble3": (1.6, False, "Cute tiny cartoon imp asking a gibberish question, rising squeaky tone, no real words."),
    "giggle": (1.4, False, "Cute small cartoon creature giggling, high pitched, a little too long."),
    "true_name": (2.4, False, "One long unpronounceable inhuman word spoken by several layered voices at once, guttural and wrong, quiet."),
}
MUSIC_BEDS = {
    "title": (30, True, "Gentle lullaby music box loop with soft warm pads, cute and dreamy, slow, title screen theme for a cozy mobile game. No vocals."),
    "w1": (30, True, f"Bouncy cheerful background music loop for a {CUTE}, ukulele, glockenspiel and pizzicato strings, happy, 110 bpm. No vocals."),
    "w2": (30, True, f"Cozy sleepy background music loop for a {CUTE}, soft marimba and music box, gentle, 96 bpm. No vocals."),
    "w3": (30, True, "Cute carnival music loop on toy accordion and celesta, slightly detuned and off-key, 100 bpm. No vocals."),
    "w4": (30, True, "Slow dreamy music box loop that is warped and detuned, soft but uneasy, 80 bpm. No vocals."),
    "w5": (30, True, "Broken slow music box lullaby loop, detuned, with a low drone underneath, eerie. No vocals."),
    "w6": (30, True, "Dark ambient drone loop with a distant low bell and reversed textures, oppressive, no melody. No vocals."),
    "finale_wait": (30, True, "Near silent bed of dark room tone with a faint distant slow heartbeat, extremely sparse."),
    "amb_meadow": (22, True, "Gentle meadow ambience, small birds chirping and soft wind chimes, peaceful. No music."),
    "amb_room": (22, True, "Low indoor room tone of a vast empty concrete hall, subtle hum, still air. No music."),
}
CUTE_VOICE = "vGQNBgLaiM3EdZtxIiuY"  # Kawaii Aerisita
LOW_VOICE = "N2lVS1w4EtoT3dr4eOWO"  # Callum, pitched down for World 6
# name: (voice, text, pitch factor applied afterwards)
LINES = {
    "spooky": (CUTE_VOICE, "Spooky!", 1.12),
    "hexcellent": (CUTE_VOICE, "Hexcellent!", 1.12),
    "wicked": (CUTE_VOICE, "Wicked!", 1.12),
    "excellent": (CUTE_VOICE, "Excellent.", 0.94),
    "again": (CUTE_VOICE, "Again.", 1.15),
    "closer": (CUTE_VOICE, "Closer.", 0.86),
    "open": (CUTE_VOICE, "Open.", 0.82),
    "thank_you": (LOW_VOICE, "Thank you.", 0.72),
    "lucky": (CUTE_VOICE, "Lucky!", 1.12),
    "not_that_one": (CUTE_VOICE, "Not that one!", 1.1),
    "turn_it_over": (CUTE_VOICE, "Turn it over.", 1.0),
    "tap_it": (CUTE_VOICE, "Go on. Tap it. Just once, for me.", 1.04),
}


def read_key():
    if os.getenv("ELEVENLABS_API_KEY"):
        return os.environ["ELEVENLABS_API_KEY"]
    for folder in ("uncanny_valley", "home-twenty", "24hrtowing"):
        path = Path.home() / ".config" / folder / "elevenlabs.key"
        if path.exists():
            meta = path.stat()
            if not stat.S_ISREG(meta.st_mode) or meta.st_uid != os.getuid() or meta.st_mode & 0o077:
                raise RuntimeError("Expected a private, owner-only ElevenLabs key file")
            return path.read_text().strip()
    raise RuntimeError("Set ELEVENLABS_API_KEY or configure a private elevenlabs.key")


class NoRedirect(urllib.request.HTTPRedirectHandler):
    def redirect_request(self, req, fp, code, msg, headers, newurl):
        return None


def post(url, body, key):
    req = urllib.request.Request(url, data=json.dumps(body).encode(), headers={
        "xi-api-key": key, "Content-Type": "application/json", "Accept": "audio/mpeg"})
    with urllib.request.build_opener(NoRedirect()).open(req, timeout=180) as reply:
        audio = reply.read()
    if len(audio) < 512 or not (audio.startswith(b"ID3") or audio[0] == 255):
        raise ValueError("Invalid audio returned")
    return audio


def ffmpeg(*args):
    subprocess.run(["ffmpeg", "-loglevel", "error", "-y", *map(str, args)], check=True)


def make_effect(dst, seconds, loop, prompt, key):
    body = dict(text=prompt, duration_seconds=seconds, loop=loop, prompt_influence=0.6,
                model_id="eleven_text_to_sound_v2")
    audio = post("https://api.elevenlabs.io/v1/sound-generation?output_format=mp3_44100_128", body, key)
    tmp = dst.with_suffix(".part")
    tmp.write_bytes(audio)
    if loop:
        tmp.replace(dst)
        return
    # One-shots: trim the dead air ElevenLabs leaves around short sounds so taps feel instant.
    ffmpeg("-f", "mp3", "-i", tmp, "-af", "silenceremove=start_periods=1:start_threshold=-50dB,"
           "areverse,silenceremove=start_periods=1:start_threshold=-55dB,areverse", "-b:a", "128k", "-f", "mp3", dst)
    tmp.unlink()


def make_line(dst, voice, text, pitch, key):
    body = dict(text=text, model_id="eleven_multilingual_v2",
                voice_settings=dict(stability=0.35, similarity_boost=0.8, style=0.6))
    audio = post(f"https://api.elevenlabs.io/v1/text-to-speech/{voice}?output_format=mp3_44100_128", body, key)
    raw = dst.with_suffix(".raw.mp3")
    raw.write_bytes(audio)
    # Shift pitch without changing speed much, then trim the silence around the line.
    rate = int(44100 * pitch)
    ffmpeg("-i", raw, "-af", f"asetrate={rate},aresample=44100,atempo={1 / pitch:.4f},"
           "silenceremove=start_periods=1:start_threshold=-45dB,areverse,"
           "silenceremove=start_periods=1:start_threshold=-45dB,areverse", "-b:a", "128k", dst)
    raw.unlink()


def derive_again():
    """Keep the sweet reading out front as other voices creep in behind it."""
    lead = VOICE / "again.mp3"
    if not lead.exists():
        return
    # Each double starts just after the lead. Let the low voice hang on to the final vowel.
    variants = {
        "again_double": (
            "[0:a]asplit=2[lead][double];"
            "[double]asetrate=44100*0.84,aresample=44100,atempo=1.14,lowpass=f=2600,adelay=18[shadow];"
            "[lead][shadow]amix=inputs=2:weights='0.96 0.29':normalize=0"
        ),
        "again_chorus": (
            "[0:a]asplit=3[lead][low][high];"
            "[low]asetrate=44100*0.61,aresample=44100,atempo=1.45,lowpass=f=2200,adelay=22[shadow];"
            "[high]asetrate=44100*1.045,aresample=44100,atempo=0.94,highpass=f=600,adelay=39[waver];"
            "[lead][shadow][waver]amix=inputs=3:weights='0.90 0.48 0.28':normalize=0"
        ),
    }
    for name, mix in variants.items():
        dst = VOICE / f"{name}.mp3"
        if dst.exists() and dst.stat().st_mtime_ns >= lead.stat().st_mtime_ns:
            continue
        with tempfile.TemporaryDirectory(prefix=".again-", dir=VOICE) as scratch:
            rendered = Path(scratch) / dst.name
            ffmpeg("-i", lead, "-filter_complex", mix + ",alimiter=limit=0.86:level=0:latency=1",
                   "-b:a", "128k", rendered)
            rendered.replace(dst)
        print("Derived", dst.name, flush=True)


def derived():
    """Render local variants from the generated recordings."""
    derive_again()
    w5 = MUSIC / "w5.mp3"
    rev = MUSIC / "w5_reversed.mp3"
    if w5.exists() and not rev.exists():
        ffmpeg("-i", w5, "-af", "areverse", "-b:a", "128k", rev)
        print("Derived", rev.name, flush=True)
    w1 = MUSIC / "w1.mp3"
    begging = MUSIC / "w1_begging.mp3"
    if w1.exists() and not begging.exists():
        ffmpeg("-i", w1, "-af", "asetrate=44100*0.84,aresample=44100,atempo=0.92,lowpass=f=2600", "-b:a", "128k", begging)
        print("Derived", begging.name, flush=True)


def jobs():
    for name, (seconds, loop, prompt) in EFFECTS.items():
        yield name, SFX / f"{name}.mp3", lambda dst, k, s=seconds, l=loop, p=prompt: make_effect(dst, s, l, p, k)
    for name, (seconds, loop, prompt) in MUSIC_BEDS.items():
        yield name, MUSIC / f"{name}.mp3", lambda dst, k, s=seconds, l=loop, p=prompt: make_effect(dst, s, l, p, k)
    for name, (voice, text, pitch) in LINES.items():
        yield name, VOICE / f"{name}.mp3", lambda dst, k, v=voice, t=text, p=pitch: make_line(dst, v, t, p, k)


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("names", nargs="*")
    parser.add_argument("--jobs", type=int, default=4)
    names = parser.parse_args().names
    todo = [(n, dst, fn) for n, dst, fn in jobs() if (not names or n in names) and not dst.exists()]
    for folder in (SFX, MUSIC, VOICE):
        folder.mkdir(parents=True, exist_ok=True)
    key = read_key() if todo else None
    failures = []

    def one(job):
        name, dst, fn = job
        try:
            fn(dst, key)
            print("Generated", dst.relative_to(ROOT), flush=True)
        except urllib.error.HTTPError as error:
            detail = error.read()[:300].decode(errors="replace")
            failures.append(f"{name}: HTTP {error.code} {detail}")
        except (OSError, ValueError, subprocess.SubprocessError) as error:
            failures.append(f"{name}: {error}")

    with ThreadPoolExecutor(max_workers=4) as pool:
        list(pool.map(one, todo))
    derived()
    for f in failures:
        print("FAILED", f, file=sys.stderr)
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())
