extends AudioStreamPlayer3D
## Dua lapis penggerak listrik. Dipakai kendaraan pemain dan lalu lintas.

const DIAM := [
	preload("res://assets/audio/braga/mesin_mobil_diam.ogg"),
	preload("res://assets/audio/braga/mesin_motor_diam.ogg"),
	preload("res://assets/audio/braga/mesin_angkot_diam.ogg"),
]
const BEBAN := [
	preload("res://assets/audio/braga/mesin_mobil_beban.ogg"),
	preload("res://assets/audio/braga/mesin_motor_beban.ogg"),
	preload("res://assets/audio/braga/mesin_angkot_beban.ogg"),
]

var jenis_mesin := -1
var lapis_beban: AudioStreamPlayer3D
var campuran := 0.0
var tingkat_halus := -60.0
var laju_lalu := 0.0
var gas_lalu := 0.0

func _ready() -> void:
	lapis_beban = AudioStreamPlayer3D.new()
	lapis_beban.name = "BebanMesin"
	lapis_beban.volume_db = -60.0
	add_child(lapis_beban)

func _exit_tree() -> void:
	stop()
	if is_instance_valid(lapis_beban):
		lapis_beban.stop()

func atur_jenis(jenis: int) -> void:
	jenis = clampi(jenis, 0, 2)
	if jenis == jenis_mesin:
		return
	stop()
	lapis_beban.stop()
	jenis_mesin = jenis
	stream = DIAM[jenis].duplicate()
	stream.loop = true
	lapis_beban.stream = BEBAN[jenis].duplicate()
	lapis_beban.stream.loop = true
	campuran = 0.0
	tingkat_halus = -60.0
	volume_db = -60.0
	laju_lalu = 0.0
	gas_lalu = 0.0
	pitch_scale = 1.0

func perbarui(laju: float, gas: float, aktif: bool, dt: float, tingkat: float) -> void:
	if jenis_mesin < 0:
		atur_jenis(0)
	var laju_normal := clampf(laju / [17.0, 18.0, 14.8][jenis_mesin], 0.0, 1.0)
	var tarikan := clampf(absf(gas), 0.0, 1.0)
	# Lepas gas menyisakan dengung gulir; nada tidak langsung jatuh ke idle.
	var target_beban := clampf(tarikan * 0.85 + laju_normal * 0.15, 0.0, 0.92)
	campuran = move_toward(campuran, target_beban, dt * 2.8)
	var target_pitch: float = [0.92, 1.04, 0.84][jenis_mesin] + laju_normal * 0.65 + tarikan * 0.14
	pitch_scale = move_toward(pitch_scale, target_pitch, dt * 1.2)
	lapis_beban.pitch_scale = pitch_scale * 1.035
	lapis_beban.unit_size = unit_size
	lapis_beban.max_distance = max_distance
	lapis_beban.bus = bus
	if aktif and not playing:
		play()
		lapis_beban.play()
	tingkat_halus = move_toward(tingkat_halus, tingkat if aktif else -60.0, dt * 60.0)
	# Bobot amplitudo berjumlah satu agar dua lapis tidak menggandakan level.
	volume_db = maxf(-60.0, tingkat_halus + linear_to_db(maxf(0.001, 1.0 - campuran)))
	lapis_beban.volume_db = maxf(-60.0, tingkat_halus + linear_to_db(maxf(0.001, campuran)))
	if not aktif and tingkat_halus <= -59.0:
		stop()
		lapis_beban.stop()

func perbarui_lalu(laju: float, aktif: bool, dt: float, tingkat: float) -> void:
	var percepatan := (laju - laju_lalu) / maxf(dt, 0.001)
	laju_lalu = laju
	var gas := clampf(0.25 + percepatan * 0.25, 0.0, 1.0) if laju > 0.2 else 0.0
	gas_lalu = move_toward(gas_lalu, gas, dt * 2.8)
	perbarui(laju, gas_lalu, aktif, dt, tingkat)
