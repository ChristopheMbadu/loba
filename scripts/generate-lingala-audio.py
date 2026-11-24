"""Generate the CongoLingo recording list with the Chris-Edoka voice."""
import csv
import json
import os
import re
import sys
from pathlib import Path
from urllib.error import HTTPError, URLError
from urllib.parse import quote
from urllib.request import Request, urlopen

repo = Path(__file__).resolve().parents[1]
output = repo.parent / "deliverables/lingala-audio"
manifest = output / "CongoLingo-Lingala-recording-list.csv"


def get_key():
    if os.getenv("ELEVENLABS_API_KEY"):
        return os.environ["ELEVENLABS_API_KEY"]
    for line in (repo / ".env").read_text().splitlines():
        name, _, value = line.partition("=")
        if name.strip() == "ELEVENLABS_API_KEY":
            return value.strip().strip("\"'")
    sys.exit("Set ELEVENLABS_API_KEY in ios-heritage/.env.")


def run():
    key = get_key()
    with manifest.open(encoding="utf-8-sig", newline="") as file:
        rows = list(csv.DictReader(file))
    voice = os.getenv("ELEVENLABS_VOICE_ID") or "1Qd5ThsNHrfTRrVwlJpY"  # Chris-Edoka
    headers = {"xi-api-key": key}
    endpoint = "https://api.elevenlabs.io/v1/text-to-speech/" + quote(voice, safe="") + "?output_format=mp3_44100_128"
    for row in rows:
        target = output / row["Suggested MP3 path"]
        if target.is_file() and target.stat().st_size:
            continue
        text = row["Lingala text for ElevenLabs"]
        payload = {"text": text, "model_id": "eleven_v4", "language_code": "ln"}
        request = Request(endpoint, json.dumps(payload).encode(), {**headers, "Content-Type": "application/json", "Accept": "audio/mpeg"})
        with urlopen(request, timeout=120) as response:
            if response.headers.get_content_type() != "audio/mpeg":
                sys.exit("Unexpected audio format for " + text)
            audio = response.read()
            if len(audio) < 4 or not (audio.startswith(b"ID3") or audio[0] == 255 and audio[1] & 224 == 224):
                sys.exit("Invalid MP3 for " + text)
        target.parent.mkdir(parents=True, exist_ok=True)
        partial = target.with_suffix(".part")
        partial.write_bytes(audio)
        partial.replace(target)
        print(target.relative_to(output), flush=True)


if __name__ == "__main__":
    import fcntl
    with (output / ".generation.lock").open("a") as lock:
        try:
            fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
        except BlockingIOError:
            sys.exit("A recording batch is already running.")
        try:
            run()
        except HTTPError as error:
            try:
                detail = json.loads(error.read(8192)).get("detail", {})
            except (ValueError, AttributeError):
                detail = {}
            status = detail.get("status", "") if isinstance(detail, dict) else ""
            hints = {
                "invalid_api_key": "Check the active API key in ios-heritage/.env and any shell override.",
                "missing_permissions": "Enable Text to Speech access for this key in ElevenLabs.",
                "quota_exceeded": "Check the key limit and available workspace credits.",
                "voice_not_found": "Check that this key belongs to the workspace that owns Chris-Edoka.",
            }
            code = status if isinstance(status, str) and re.fullmatch(r"[a-z_]{1,64}", status) else "unspecified"
            sys.exit(f"ElevenLabs speech generation returned HTTP {error.code} ({code}). {hints.get(code, '')}".strip())
        except URLError as error:
            sys.exit(f"Could not reach ElevenLabs: {error.reason}")
