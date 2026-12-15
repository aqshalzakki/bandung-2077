"""Bangun audio game dari unduhan CC0 lokal; tidak dipakai saat game berjalan.

Sumber mentah: preview/audio-baru/sumber (lihat assets/audio/SUMBER.json).
Memerlukan numpy dan ffmpeg. Jalankan dari root proyek.
"""
import hashlib
import json
import subprocess
import sys
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parents[1]
RAW = ROOT / "preview/audio-baru/sumber"
RATE = 44100
KENNEY = "https://kenney.nl/assets/impact-sounds"
BREAK = "https://opengameart.org/content/75-cc0-breaking-falling-hit-sfx"


def decode(path, channels=1, filters="anull"):
    data = subprocess.check_output([
        "ffmpeg", "-v", "error", "-i", str(path), "-af", filters,
        "-ar", str(RATE), "-ac", str(channels), "-f", "f32le", "-",
    ])
    return np.frombuffer(data, dtype="<f4").reshape(-1, channels).copy()


def loop_seam(a, seconds):
    n = min(int(seconds * RATE), len(a) // 4)
    # Akhir -> awal ditumpangtindihkan; awal output menyambung ke akhir output.
    t = np.linspace(0, 1, n)[:, None]
    seam = a[-n:] * (1 - t) + a[:n] * t
    return np.concatenate([seam, a[n:-n]])


def onset(a):
    peak = np.max(np.abs(a), axis=1)
    active = np.flatnonzero(peak > max(float(peak.max()) * 0.015, 0.0001))
    if len(active):
        a = a[max(0, active[0] - 220):min(len(a), active[-1] + 2205)]
    return a


manifest = []
ONLY = next((arg.removeprefix("--only=") for arg in sys.argv[1:] if arg.startswith("--only=")), "")


def build(name, source, author, url, *, loop=0, channels=1, start=0,
          duration=None, filters="anull", peak=-3, rms=None, loudest=False):
    if ONLY and name != ONLY and not (ONLY == "mesin" and name.startswith("mesin_")):
        return
    a = decode(RAW / source, channels, filters)
    if loudest:
        # Ambil satu gesekan ban, bukan 17 contoh dengan jeda panjang.
        energy = np.mean(a * a, axis=1)
        width = RATE // 8
        windows = np.convolve(energy, np.ones(441) / 441, mode="same")
        center = int(np.argmax(windows))
        start = max(0, center / RATE - 0.18)
    a = a[int(start * RATE):int((start + duration) * RATE) if duration else None]
    if loop:
        a = loop_seam(a, loop)
    else:
        a = onset(a)
        n = min(132, len(a) // 4)
        a[:n] *= np.linspace(0, 1, n)[:, None]
        n = min(1102, len(a) // 4)
        a[-n:] *= np.linspace(1, 0, n)[:, None]
    a -= np.mean(a, axis=0)
    gain = 10 ** (peak / 20) / max(float(np.max(np.abs(a))), 1e-8)
    if rms is not None:
        gain = min(gain, 10 ** (rms / 20) / max(float(np.sqrt(np.mean(a * a))), 1e-8))
    a *= gain
    folder = "destructible" if name.startswith("pecah_") else "braga"
    output = ROOT / "assets/audio" / folder / (name + ".ogg")
    subprocess.run([
        "ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(RATE),
        "-ac", str(channels), "-i", "-", "-c:a", "libvorbis", "-q:a", "5",
        "-metadata", f"artist={author}", "-metadata", "license=CC0-1.0",
        "-metadata", f"source={url}", str(output),
    ], input=a.astype("<f4").tobytes(), check=True)
    manifest.append({
        "file": output.relative_to(ROOT).as_posix(), "author": author,
        "source_page": url, "source_file": source, "license": "CC0-1.0",
        "source_sha256": hashlib.sha256((RAW / source).read_bytes()).hexdigest(),
        "sha256": hashlib.sha256(output.read_bytes()).hexdigest(),
        "duration": round(len(a) / RATE, 3), "channels": channels,
        "processing": {"start": start, "duration": duration, "crossfade": loop,
                       "filters": filters, "peak_db": peak, "rms_db": rms},
    })
    print(name, manifest[-1]["duration"], "detik")


build("hujan", "hujan.mp3", "Joseph SARDIN", "https://bigsoundbank.com/rain-on-concrete-s1289.html",
      channels=2, start=8, duration=60, loop=2, filters="highpass=f=90,lowpass=f=10500", rms=-18)
build("kota_malam", "kota.ogg", "TinyWorlds", "https://opengameart.org/content/scifi-city-ambient-loop",
      channels=2, loop=1.2, filters="highpass=f=80,lowpass=f=5000", rms=-22)
build("radio", "radio.mp3", "cinameng / James Gargette", "https://opengameart.org/content/pynchon",
      loop=0.06, filters="highpass=f=180,lowpass=f=6500", rms=-18)
build("obrolan", "obrolan.mp3", "Joseph SARDIN & Axeline T.", "https://bigsoundbank.com/small-restaurant-conversations-s3542.html",
      start=35, duration=48, loop=2, filters="highpass=f=240,lowpass=f=2200", rms=-22)
build("masak_batagor", "masak.mp3", "DenisChardonnet", "https://bigsoundbank.com/rissole-in-a-pan-s0314.html",
      start=2, duration=17, loop=1, filters="highpass=f=140,lowpass=f=8500", rms=-19)
build("kendaraan", "loop_generator_1.mp3", "YCbCr", "https://opengameart.org/content/generator-loop",
      loop=0.24, filters="highpass=f=60,lowpass=f=2400", rms=-19)
for nama, sumber, pembuat, halaman, awal, panjang, saring in [
    ("mobil", "mesin_elektronik_alphatone.mp3", "alphatone", "https://freesound.org/people/alphatone/sounds/561789/", 5.3, 3.6, "highpass=f=90,lowpass=f=2100"),
    ("motor", "charge.wav", "faxcorp", "https://opengameart.org/content/electricity-game-sound-pack", 0.2, 3.0, "highpass=f=260,lowpass=f=3200,acompressor=threshold=0.08:ratio=4:attack=5:release=80:makeup=1"),
    ("angkot", "loop_generator_1.mp3", "YCbCr", "https://opengameart.org/content/generator-loop", 0, 5.0, "highpass=f=55,lowpass=f=1450"),
]:
    build(f"mesin_{nama}_diam", sumber, pembuat, halaman, start=awal, duration=panjang,
          loop=0.2, filters=saring + ",lowpass=f=1300", rms=-19)
    build(f"mesin_{nama}_beban", sumber, pembuat, halaman, start=awal, duration=panjang,
          loop=0.2, filters=saring, rms=-19)
build("klakson", "klakson.mp3", "Joseph SARDIN", "https://bigsoundbank.com/recent-car-horn-1-s0257.html",
      start=0.06, duration=0.24, loop=0.025, peak=-6)
build("pintu", "pintu.mp3", "Joseph SARDIN", "https://bigsoundbank.com/car-hood-closing-s0119.html", peak=-6)
build("rem_basah", "rem.mp3", "Joseph SARDIN", "https://bigsoundbank.com/tire-squeal-s0500.html",
      loudest=True, duration=0.9, filters="highpass=f=150,lowpass=f=7000", peak=-6)
for i in range(4):
    build(f"langkah_{i+1}", f"kenney/Audio/footstep_concrete_{i:03d}.ogg", "Kenney", KENNEY, peak=-5)
build("mendarat", "kenney/Audio/impactSoft_heavy_000.ogg", "Kenney", KENNEY, peak=-5)
build("tabrak_npc", "kenney/Audio/impactPunch_heavy_001.ogg", "Kenney", KENNEY, peak=-5)
build("tabrak", "kenney/Audio/impactMetal_heavy_000.ogg", "Kenney", KENNEY, peak=-4)
for name, source in [("pecah_kayu", "bfh1_wood_breaking_02.ogg"),
                     ("pecah_keramik", "bfh1_rock_breaking_02.ogg"),
                     ("pecah_kaca", "bfh1_glass_breaking_03.ogg")]:
    build(name, "breaking/" + source, "rubberduck", BREAK, peak=-4)
target = ROOT / "assets/audio/SUMBER.json"
if ONLY:
    replacements = {item["file"]: item for item in manifest}
    old = json.loads(target.read_text())
    manifest = [replacements.pop(item["file"], item) for item in old]
    manifest.extend(replacements.values())
target.write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8")
