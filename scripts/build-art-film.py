"""Rebuild Dock's looping 4K film from the photographs in images/."""
from pathlib import Path
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[1]
OUTPUT = ROOT / "launcher/art/nature.mp4"


def encode(*args):
    subprocess.run(["ffmpeg", "-hide_banner", "-loglevel", "error", "-y", *args], check=True)


photos = sorted(p for p in (ROOT / "images").iterdir() if p.suffix.lower() in {".jpg", ".jpeg", ".png"})
if not photos:
    raise SystemExit("No photographs found in images/")
with tempfile.TemporaryDirectory(dir=OUTPUT.parent) as temp:
    work = Path(temp)
    for i, photo in enumerate(photos):
        encode("-i", photo, "-vf", "scale=3840:2160:force_original_aspect_ratio=increase,crop=3840:2160,setsar=1",
               "-frames:v", "1", "-q:v", "2", work / f"{i}.jpg")
    for i, photo in enumerate(photos):
        print(f"Encoding {photo.name}", flush=True)
        # Hold a still for 240 frames, then dissolve into the next over 30 frames.
        pad = "format=yuv444p,tpad=stop_mode=clone:stop_duration=11.25"
        encode("-filter_complex_threads", "2", "-framerate", "24", "-i", work / f"{i}.jpg",
               "-framerate", "24", "-i", work / f"{(i+1) % len(photos)}.jpg",
               "-filter_complex", f"[0:v]{pad}[a];[1:v]{pad}[b];[a][b]xfade=duration=1.25:offset=10,format=yuv420p",
               "-frames:v", "270", "-c:v", "libx264", "-threads", "4", "-preset", "veryfast",
               "-crf", "18", "-maxrate", "28M", "-bufsize", "40M", "-profile:v", "high",
               "-level:v", "5.1", work / f"{i}.mp4")
    playlist = work / "parts.txt"
    playlist.write_text("".join(f"file '{i}.mp4'\n" for i in range(len(photos))))
    encode("-f", "concat", "-i", playlist, "-c", "copy", "-movflags", "+faststart", work / "nature.mp4")
    (work / "nature.mp4").replace(OUTPUT)
