"""Generator tekstur PBR 1K seamless untuk trotoar andesit/terazo Jalan Braga.

Menghasilkan 3 peta PBR (albedo, OpenGL normal +Y up, roughness) sebagai mitra
offline proyek Material Maker (tools/material_maker/trotoar_braga.ptex).
"""

from pathlib import Path
import numpy as np
from PIL import Image


SIZE = 1024
TILES = 4
SEED = 2077


def fbm_seamless(size: int, base_freq: int, octaves: int, rng: np.random.Generator) -> np.ndarray:
	"""Bangun noise FBM seamless berulang lewat interpolasi periodik."""
	acc = np.zeros((size, size), dtype=np.float32)
	amp = 1.0
	norm = 0.0
	for oct_idx in range(octaves):
		freq = base_freq * (2 ** oct_idx)
		grid = rng.random((freq, freq), dtype=np.float32)
		# Ubin 2x2 grid periodik lalu resample bicubic via PIL
		tiled = np.tile(grid, (2, 2))
		img = Image.fromarray((tiled * 255.0).astype(np.float32), mode="F")
		up = np.asarray(img.resize((size * 2, size * 2), Image.Resampling.BICUBIC), dtype=np.float32)
		# Ambil kuadran tengah agar batas tepi benar-benar seamless
		half = size // 2
		patch = up[half : half + size, half : half + size] / 255.0
		acc += np.clip(patch, 0.0, 1.0) * amp
		norm += amp
		amp *= 0.5
	return np.clip(acc / norm, 0.0, 1.0)


def main() -> None:
	rng = np.random.default_rng(SEED)
	out_dir = Path(__file__).resolve().parent.parent / "textures"
	out_dir.mkdir(parents=True, exist_ok=True)

	# Koordinat sel 4x4 ubin
	lin = np.linspace(0.0, float(TILES), SIZE, endpoint=False, dtype=np.float32)
	gy, gx = np.meshgrid(lin, lin, indexing="ij")
	ix = np.floor(gx).astype(np.int32) % TILES
	iy = np.floor(gy).astype(np.int32) % TILES
	fx = gx - np.floor(gx)
	fy = gy - np.floor(gy)

	# Jarak ke tepi ubin (0 di nat, 0.5 di tengah ubin)
	dist_edge = np.minimum(np.minimum(fx, 1.0 - fx), np.minimum(fy, 1.0 - fy))
	nat_lebar = 0.024
	bevel_lebar = 0.060
	mask_ubin = np.clip((dist_edge - nat_lebar) / (bevel_lebar - nat_lebar), 0.0, 1.0)
	mask_nat = 1.0 - np.clip(dist_edge / nat_lebar, 0.0, 1.0)

	# Variasi tonal per ubin dan warna andesit hangat-abu khas Braga
	tile_tone = rng.uniform(-0.065, 0.065, size=(TILES, TILES)).astype(np.float32)[iy, ix]
	tile_warm = rng.uniform(-0.025, 0.025, size=(TILES, TILES)).astype(np.float32)[iy, ix]

	grain_halus = fbm_seamless(SIZE, 32, 4, rng)
	grain_sedang = fbm_seamless(SIZE, 12, 3, rng)
	lembap_raw = fbm_seamless(SIZE, 4, 4, rng)
	lembap = np.clip((lembap_raw - 0.52) / 0.24, 0.0, 1.0)

	# Heightfield: nat cekung, bevel halus, permukaan ubin bertekstur batu
	height = (
		0.15
		+ 0.72 * mask_ubin
		+ (grain_halus - 0.5) * 0.08 * mask_ubin
		+ (grain_sedang - 0.5) * 0.05 * mask_ubin
	)
	height = np.clip(height, 0.0, 1.0)

	# Albedo sRGB ~95-125 di tengah, nat lebih gelap, bercak lembap sedikit lebih pekat
	base = 0.425 + tile_tone + (grain_halus - 0.5) * 0.08 + (grain_sedang - 0.5) * 0.06
	r = base + tile_warm + 0.015
	g = base + 0.004
	b = base - tile_warm - 0.012
	albedo = np.stack([r, g, b], axis=-1)

	# Nat gelap rapat
	nat_col = np.array([0.19, 0.19, 0.20], dtype=np.float32)
	albedo = albedo * (1.0 - mask_nat[..., None] * 0.85) + nat_col * (mask_nat[..., None] * 0.85)
	# Efek lembap hujan menggelapkan permukaan sedikit
	albedo *= (1.0 - 0.24 * lembap[..., None])
	albedo_u8 = np.clip(albedo * 255.0, 0, 255).astype(np.uint8)

	# Roughness: ubin kering ~0.64-0.76, nat ~0.88, lembap ~0.26-0.42
	rough = 0.68 + (grain_halus - 0.5) * 0.14 - tile_tone * 0.25
	rough = rough * (1.0 - mask_nat) + 0.88 * mask_nat
	rough = rough * (1.0 - lembap * 0.58) + 0.28 * (lembap * 0.58)
	rough_u8 = np.clip(rough * 255.0, 0, 255).astype(np.uint8)

	# Normal map OpenGL (+X kanan, +Y atas -> np.roll dy ke bawah = -gy, jadi pakai -dy)
	dx = (np.roll(height, -1, axis=1) - np.roll(height, 1, axis=1)) * 0.5
	dy = (np.roll(height, -1, axis=0) - np.roll(height, 1, axis=0)) * 0.5
	strength = 5.5
	nx = -dx * strength
	ny = dy * strength  # OpenGL +Y up
	nz = np.ones_like(nx)
	inv_len = 1.0 / np.sqrt(nx * nx + ny * ny + nz * nz)
	normal = np.stack([nx * inv_len, ny * inv_len, nz * inv_len], axis=-1) * 0.5 + 0.5
	normal_u8 = np.clip(normal * 255.0, 0, 255).astype(np.uint8)

	Image.fromarray(albedo_u8, mode="RGB").save(out_dir / "trotoar_braga_albedo.png")
	Image.fromarray(normal_u8, mode="RGB").save(out_dir / "trotoar_braga_normal.png")
	Image.fromarray(rough_u8, mode="L").save(out_dir / "trotoar_braga_rough.png")
	print("OK trotoar_braga PBR 1024x1024 tersimpan di", out_dir)


if __name__ == "__main__":
	main()
