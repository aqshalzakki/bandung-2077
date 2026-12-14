"""Ambil data OpenStreetMap untuk area Braga, Asia Afrika, dan Alun-alun Bandung,
konversi ke koordinat meter Godot, kelompokkan ke chunk 120x120 m, lalu simpan
ke assets/peta/osm_braga_asiaafrika.json serta gambar referensi tampak atas.
"""

import json
import math
import os
import urllib.request
from PIL import Image, ImageDraw, ImageFont

# Bbox mencakup Kawasan Braga, Jalan Asia Afrika, Gedung Merdeka, & Alun-alun Bandung
BBOX = (107.6048, -6.9235, 107.6122, -6.9158)  # (min_lon, min_lat, max_lon, max_lat)
LAT0 = -6.91755
LON0 = 107.60936
ANCHOR_X = 18.0
ANCHOR_Z = 7.5
CHUNK_SIZE = 120.0

M_PER_LAT = 111132.0
M_PER_LON = 111320.0 * math.cos(math.radians(LAT0))

# Zona inti hand-crafted (Gang Pertama, Simpang, Jalan Braga, Gang Kedua)
CORE_BLDG_EXCL = (-20.0, 44.0, -36.0, 34.0)  # x0, x1, z0, z1
CORE_ROAD_EXCL = (-18.0, 42.0, -34.0, 30.2)

ROAD_WIDTHS = {
    "primary": 12.0,
    "primary_link": 9.0,
    "secondary": 10.0,
    "secondary_link": 8.0,
    "tertiary": 8.5,
    "tertiary_link": 7.0,
    "residential": 6.5,
    "unclassified": 6.5,
    "living_street": 5.5,
    "pedestrian": 5.0,
    "service": 4.0,
    "footway": 2.6,
    "path": 2.2,
    "steps": 2.4,
}


def to_metric(lat: float, lon: float) -> tuple[float, float]:
    x = ANCHOR_X + (lon - LON0) * M_PER_LON
    z = ANCHOR_Z - (lat - LAT0) * M_PER_LAT  # Utara = -Z
    return round(x, 2), round(z, 2)


def poly_centroid(pts: list[tuple[float, float]]) -> tuple[float, float]:
    n = len(pts)
    return (sum(p[0] for p in pts) / n, sum(p[1] for p in pts) / n)


def in_rect(x: float, z: float, rect: tuple[float, float, float, float]) -> bool:
    return rect[0] <= x <= rect[1] and rect[2] <= z <= rect[3]


def parse_height(tags: dict, name: str, cx: float, cz: float) -> float:
    low = name.lower()
    if "masjid" in low or "agung" in low:
        return 26.0
    if "merdeka" in low:
        return 14.0
    if "citywalk" in low or "hotel" in low or "bank" in low:
        return 22.0
    h_raw = tags.get("height", "")
    if h_raw:
        try:
            val = float(str(h_raw).replace("m", "").strip())
            return max(4.5, min(52.0, val))
        except ValueError:
            pass
    lvl_raw = tags.get("building:levels", "")
    if lvl_raw:
        try:
            val = float(str(lvl_raw).strip()) * 3.6
            return max(4.5, min(52.0, val))
        except ValueError:
            pass
    # Variasi tinggi deterministik berbasis posisi
    h = 8.0 + ((abs(int(cx * 7 + cz * 13)) % 11) * 1.1)
    if cz > 250.0 and cx > -100.0:  # Koridor Asia Afrika cenderung lebih tinggi
        h += 4.5
    return round(h, 2)


def chunk_key(x: float, z: float) -> str:
    return f"{math.floor(x / CHUNK_SIZE)},{math.floor(z / CHUNK_SIZE)}"


def main() -> None:
    root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    peta_dir = os.path.join(root, "assets", "peta")
    os.makedirs(peta_dir, exist_ok=True)
    raw_path = os.path.join(peta_dir, "osm_bandung_mentah.json")
    out_path = os.path.join(peta_dir, "osm_braga_asiaafrika.json")
    ref_img_path = os.path.join(root, "preview", ".uji-malam", "osm_asli_atas.png")
    os.makedirs(os.path.dirname(ref_img_path), exist_ok=True)

    url = f"https://api.openstreetmap.org/api/0.6/map.json?bbox={BBOX[0]},{BBOX[1]},{BBOX[2]},{BBOX[3]}"
    if os.path.exists(raw_path) and os.path.getsize(raw_path) > 10000:
        with open(raw_path, "rb") as f:
            raw_bytes = f.read()
    else:
        print("Mengunduh data OSM:", url)
        req = urllib.request.Request(url, headers={"User-Agent": "Bandung2077-GodotMapBuilder/1.0"})
        with urllib.request.urlopen(req, timeout=30) as resp:
            raw_bytes = resp.read()
        with open(raw_path, "wb") as f:
            f.write(raw_bytes)
    data = json.loads(raw_bytes.decode("utf-8"))

    elements = data.get("elements", [])
    nodes = {e["id"]: to_metric(e["lat"], e["lon"]) for e in elements if e.get("type") == "node"}
    ways = [e for e in elements if e.get("type") == "way"]

    roads = []
    buildings = []
    parks = []
    landmarks = {}

    for w in ways:
        tags = w.get("tags", {})
        nds = w.get("nodes", [])
        pts = [nodes[nid] for nid in nds if nid in nodes]
        if len(pts) < 2:
            continue
        name = tags.get("name", "")

        hw = tags.get("highway")
        if hw in ROAD_WIDTHS:
            # Cek apakah seluruh titik jalan berada di dalam area core hand-crafted
            if all(in_rect(p[0], p[1], CORE_ROAD_EXCL) for p in pts):
                continue
            width = ROAD_WIDTHS[hw]
            has_sidewalk = hw in ("primary", "secondary", "tertiary", "residential")
            roads.append({
                "nama": name,
                "kelas": hw,
                "lebar": width,
                "trotoar": has_sidewalk,
                "pts": [[p[0], p[1]] for p in pts],
            })
            if name and any(k in name.lower() for k in ("braga", "asia afrika", "alun-alun", "naripan", "lembong")):
                c = poly_centroid(pts)
                if name not in landmarks:
                    landmarks[name] = [round(c[0], 1), round(c[1], 1)]
            continue

        if "building" in tags and len(pts) >= 3:
            if pts[0] == pts[-1] and len(pts) > 3:
                pts = pts[:-1]
            if len(pts) < 3:
                continue
            xs = [p[0] for p in pts]
            zs = [p[1] for p in pts]
            if not (max(xs) < CORE_BLDG_EXCL[0] or min(xs) > CORE_BLDG_EXCL[1] or max(zs) < CORE_BLDG_EXCL[2] or min(zs) > CORE_BLDG_EXCL[3]):
                continue
            cx, cz = poly_centroid(pts)
            h = parse_height(tags, name, cx, cz)
            buildings.append({
                "nama": name,
                "tinggi": h,
                "pusat": [round(cx, 2), round(cz, 2)],
                "pts": [[p[0], p[1]] for p in pts],
            })
            if name and any(k in name.lower() for k in ("merdeka", "majestic", "citywalk", "masjid")):
                landmarks[name] = [round(cx, 1), round(cz, 1)]
            continue

        is_park = (
            tags.get("leisure") in ("park", "garden", "pitch")
            or tags.get("landuse") in ("grass", "recreation_ground", "village_green")
            or "alun" in name.lower()
        )
        if is_park and len(pts) >= 3:
            if pts[0] == pts[-1] and len(pts) > 3:
                pts = pts[:-1]
            cx, cz = poly_centroid(pts)
            parks.append({
                "nama": name or "Taman",
                "pusat": [round(cx, 2), round(cz, 2)],
                "pts": [[p[0], p[1]] for p in pts],
            })
            if name:
                landmarks[name] = [round(cx, 1), round(cz, 1)]

    # Tambahkan koneksi mulus dari ujung selatan Jalan Braga hand-crafted (18, 30) ke Jalan Braga OSM
    braga_selatan_pt = None
    best_d2 = 1e12
    for r in roads:
        if "braga" in r["nama"].lower():
            for p in r["pts"]:
                if p[1] >= 28.0:
                    d2 = (p[0] - 18.0) ** 2 + (p[1] - 30.0) ** 2
                    if d2 < best_d2:
                        best_d2 = d2
                        braga_selatan_pt = p
    if braga_selatan_pt is not None:
        roads.append({
            "nama": "Sambungan Jalan Braga",
            "kelas": "primary",
            "lebar": 10.0,
            "trotoar": True,
            "pts": [[18.0, 30.2], [18.0, 35.0], braga_selatan_pt],
        })

    # Kelompokkan ke chunk 120x120 m
    chunks: dict[str, dict] = {}

    def ensure_chunk(k: str) -> dict:
        if k not in chunks:
            chunks[k] = {"jalan": [], "gedung": [], "taman": []}
        return chunks[k]

    for r in roads:
        # Masukkan segmen ke chunk titik tengahnya (atau pecah bila melintasi batas chunk)
        pts = r["pts"]
        for i in range(len(pts) - 1):
            a, b = pts[i], pts[i + 1]
            if in_rect(a[0], a[1], CORE_ROAD_EXCL) and in_rect(b[0], b[1], CORE_ROAD_EXCL):
                continue
            mx, mz = (a[0] + b[0]) * 0.5, (a[1] + b[1]) * 0.5
            k = chunk_key(mx, mz)
            ensure_chunk(k)["jalan"].append({
                "a": a,
                "b": b,
                "lebar": r["lebar"],
                "trotoar": r["trotoar"],
                "kelas": r["kelas"],
            })

    for b in buildings:
        k = chunk_key(b["pusat"][0], b["pusat"][1])
        ensure_chunk(k)["gedung"].append(b)

    for pk in parks:
        k = chunk_key(pk["pusat"][0], pk["pusat"][1])
        ensure_chunk(k)["taman"].append(pk)

    all_x = [p[0] for b in buildings for p in b["pts"]]
    all_z = [p[1] for b in buildings for p in b["pts"]]
    min_x, max_x = round(min(all_x) - 35.0, 1), round(max(all_x) + 35.0, 1)
    min_z, max_z = round(min(all_z) - 35.0, 1), round(max(all_z) + 35.0, 1)

    tanda = [{"nama": k, "pos": v} for k, v in landmarks.items()]
    out_obj = {
        "meta": {
            "sumber": "OpenStreetMap API v0.6",
            "credit": "© OpenStreetMap contributors",
            "anchor_lat": LAT0,
            "anchor_lon": LON0,
            "anchor_x": ANCHOR_X,
            "anchor_z": ANCHOR_Z,
            "chunk_size": CHUNK_SIZE,
            "bounds": {"min_x": min_x, "max_x": max_x, "min_z": min_z, "max_z": max_z},
            "jumlah_gedung": len(buildings),
            "jumlah_segmen_jalan": sum(len(c["jalan"]) for c in chunks.values()),
            "jumlah_taman": len(parks),
            "jumlah_chunk": len(chunks),
        },
        "tanda": tanda,
        "jalan_ringkas": [
            {"lebar": r["lebar"], "kelas": r["kelas"], "pts": r["pts"]}
            for r in roads if r["kelas"] != "footway" and r["kelas"] != "path"
        ],
        "taman_ringkas": [pk["pts"] for pk in parks],
        "chunks": chunks,
    }
    with open(out_path, "w", encoding="utf-8") as f:
        json.dump(out_obj, f, separators=(",", ":"))

    print(
        f"OSM OK: chunks={len(chunks)}, gedung={len(buildings)}, "
        f"segmen_jalan={out_obj['meta']['jumlah_segmen_jalan']}, taman={len(parks)}, "
        f"bounds=({min_x}..{max_x}, {min_z}..{max_z})"
    )

    # Render peta referensi 2D tampak atas persis pada bbox metrik untuk perbandingan
    render_reference_map(out_obj, roads, buildings, parks, ref_img_path)


def render_reference_map(out_obj: dict, roads: list, buildings: list, parks: list, path: str) -> None:
    b = out_obj["meta"]["bounds"]
    cx = (b["min_x"] + b["max_x"]) * 0.5
    cz = (b["min_z"] + b["max_z"]) * 0.5
    span = max(b["max_x"] - b["min_x"], b["max_z"] - b["min_z"]) * 1.04
    size = 1024
    scale = size / span

    def px(pt):
        return (
            (pt[0] - (cx - span * 0.5)) * scale,
            (pt[1] - (cz - span * 0.5)) * scale,
        )

    img = Image.new("RGB", (size, size), (16, 22, 34))
    draw = ImageDraw.Draw(img)

    # Taman
    for pk in parks:
        poly = [px(p) for p in pk["pts"]]
        if len(poly) >= 3:
            draw.polygon(poly, fill=(44, 114, 72), outline=(80, 175, 112))

    # Jalan
    for r in roads:
        w = max(2, int(round(r["lebar"] * scale)))
        col = (68, 82, 102) if r["kelas"] in ("primary", "secondary", "tertiary") else (48, 58, 74)
        pts = [px(p) for p in r["pts"]]
        if len(pts) >= 2:
            draw.line(pts, fill=col, width=w, joint="curve")

    # Zona Braga inti (hand-crafted) disorot cyan tipis
    core_pts = [px((-10.0, -27.5)), px((32.0, -27.5)), px((32.0, 30.0)), px((-10.0, 30.0))]
    draw.polygon(core_pts, outline=(66, 255, 240))

    # Jejak bangunan OSM
    for bg in buildings:
        poly = [px(p) for p in bg["pts"]]
        if len(poly) >= 3:
            draw.polygon(poly, fill=(102, 116, 138), outline=(146, 162, 186))

    font = ImageFont.load_default()
    draw.rectangle([(12, 12), (380, 56)], fill=(12, 18, 30))
    draw.text((22, 18), "PETA DATA ASLI OPENSTREETMAP (SKALA METER)", fill=(66, 255, 240), font=font)
    draw.text((22, 36), "© OpenStreetMap contributors  |  Utara = Atas (-Z)", fill=(225, 232, 242), font=font)
    for t in out_obj["tanda"]:
        pt = px(t["pos"])
        draw.text((pt[0] + 4, pt[1] - 6), t["nama"], fill=(255, 214, 120), font=font)

    img.save(path)
    print("REFERENSI_ATAS_SAVED:", path, "span_m=", round(span, 1), "center=", (round(cx, 1), round(cz, 1)))


if __name__ == "__main__":
    main()
