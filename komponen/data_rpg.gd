extends Node
## Pengelola data RPG Bandung 2077:
## 4 tier rarity, 3 jenis senjata (Pistol/SMG/Shotgun + EMP/Api),
## 3 slot Cyberware (Optik/Rangka/Kaki), Kredit, Tas Misi, Stash, dan auto-save JSON.

signal data_berubah()

const JALUR_SAVE_DEFAULT := "user://save_rpg.json"

const TIER_INFO := {
	"UMUM": {"warna": "39E58C", "mult": 1.00, "urutan": 0},
	"LANGKA": {"warna": "29B6F6", "mult": 1.24, "urutan": 1},
	"EPIK": {"warna": "C066FF", "mult": 1.52, "urutan": 2},
	"LEGENDARIS": {"warna": "FFB800", "mult": 1.85, "urutan": 3},
}

const TEMPLAT_SENJATA := {
	"PISTOL": {
		"nama": "KUJANG-9",
		"damage": 22.0,
		"kapasitas_mag": 12,
		"cadangan": 72,
		"fire_rate": 0.21,
		"reload_dur": 1.20,
		"recoil_pitch": 0.030,
		"recoil_yaw": 0.010,
		"jarak": 75.0,
		"otomatis": false,
		"pelet": 1,
		"sebar_bidik": 0.004,
		"sebar_hip": 0.020,
	},
	"SMG": {
		"nama": "SIKU-45",
		"damage": 13.0,
		"kapasitas_mag": 28,
		"cadangan": 140,
		"fire_rate": 0.095,
		"reload_dur": 1.45,
		"recoil_pitch": 0.019,
		"recoil_yaw": 0.015,
		"jarak": 58.0,
		"otomatis": true,
		"pelet": 1,
		"sebar_bidik": 0.012,
		"sebar_hip": 0.036,
	},
	"SHOTGUN": {
		"nama": "SG-12 BRAGA",
		"damage": 11.0,
		"kapasitas_mag": 6,
		"cadangan": 36,
		"fire_rate": 0.68,
		"reload_dur": 1.65,
		"recoil_pitch": 0.062,
		"recoil_yaw": 0.022,
		"jarak": 32.0,
		"otomatis": false,
		"pelet": 6,
		"sebar_bidik": 0.048,
		"sebar_hip": 0.078,
	},
}

const NAMA_CYBERWARE := {
	"OPTIK": "Optik Kiara",
	"RANGKA": "Rangka Cikapundung",
	"KAKI": "Pegas Dago",
}

var jalur_save := JALUR_SAVE_DEFAULT
var auto_save := true
var kredit := 150
var senjata_equip: Dictionary = {}
var cyberware_equip: Dictionary = {"OPTIK": {}, "RANGKA": {}, "KAKI": {}}
var tas_misi: Array[Dictionary] = []
var stash: Array[Dictionary] = []
var penghitung_id := 1
var checkpoint_neon: Dictionary = {}

func _ready() -> void:
	if Engine.is_editor_hint():
		return
	add_to_group("data_rpg")
	senjata_equip = buat_senjata("UMUM", "PISTOL", "")
	muat_progres()
	call_deferred("_terapkan_ke_kurir")

static func warna_tier(tier: String) -> Color:
	var info: Dictionary = TIER_INFO.get(tier, TIER_INFO["UMUM"])
	return Color(str(info["warna"]))

func _id_baru(awalan: String) -> String:
	penghitung_id += 1
	return "%s_%d_%d" % [awalan, Time.get_ticks_msec() % 100000, penghitung_id]

func buat_senjata(tier: String, jenis: String, elemen := "") -> Dictionary:
	var t_info: Dictionary = TIER_INFO.get(tier, TIER_INFO["UMUM"])
	var tmpl: Dictionary = TEMPLAT_SENJATA.get(jenis, TEMPLAT_SENJATA["PISTOL"])
	var mult := float(t_info["mult"])
	var el := elemen
	if el.is_empty():
		if tier == "EPIK" or tier == "LEGENDARIS":
			el = "EMP" if randf() < 0.5 else "API"
		elif tier == "LANGKA" and randf() < 0.45:
			el = "EMP" if randf() < 0.5 else "API"
	var dmg := roundf(float(tmpl["damage"]) * mult * randf_range(0.96, 1.06))
	var nama_dasar := str(tmpl["nama"])
	var nama_tampil := ("%s [%s]" % [nama_dasar, el]) if not el.is_empty() else nama_dasar
	return {
		"id": _id_baru("sen"),
		"kategori": "SENJATA",
		"nama": nama_tampil,
		"jenis": jenis,
		"tier": tier,
		"warna_hex": str(t_info["warna"]),
		"elemen": el,
		"damage": dmg,
		"kapasitas_mag": int(tmpl["kapasitas_mag"]),
		"peluru": int(tmpl["kapasitas_mag"]),
		"cadangan": int(tmpl["cadangan"]),
		"fire_rate": float(tmpl["fire_rate"]),
		"reload_dur": float(tmpl["reload_dur"]),
		"recoil_pitch": float(tmpl["recoil_pitch"]),
		"recoil_yaw": float(tmpl["recoil_yaw"]),
		"jarak": float(tmpl["jarak"]),
		"otomatis": bool(tmpl["otomatis"]),
		"pelet": int(tmpl["pelet"]),
		"sebar_bidik": float(tmpl["sebar_bidik"]),
		"sebar_hip": float(tmpl["sebar_hip"]),
	}

func buat_cyberware(tier: String, slot: String) -> Dictionary:
	var t_info: Dictionary = TIER_INFO.get(tier, TIER_INFO["UMUM"])
	var mult := float(t_info["mult"])
	var bonus := 0.0
	var deskripsi := ""
	match slot:
		"OPTIK":
			bonus = snappedf(0.18 * mult, 0.05)
			deskripsi = "+%.2fx Crit" % bonus
		"RANGKA":
			bonus = float(roundi(20.0 * mult))
			deskripsi = "+%d HP Maks" % int(bonus)
		"KAKI":
			bonus = snappedf(0.45 * mult, 0.05)
			deskripsi = "+%.2f m/s Lari" % bonus
	return {
		"id": _id_baru("cyb"),
		"kategori": "CYBERWARE",
		"slot": slot,
		"nama": str(NAMA_CYBERWARE.get(slot, "Implan Braga")),
		"tier": tier,
		"warna_hex": str(t_info["warna"]),
		"bonus": bonus,
		"deskripsi": deskripsi,
	}

func gulung_tier(jamin_langka := false) -> String:
	var r := randf()
	if jamin_langka:
		if r < 0.22:
			return "LEGENDARIS"
		elif r < 0.62:
			return "EPIK"
		return "LANGKA"
	if r < 0.07:
		return "LEGENDARIS"
	elif r < 0.25:
		return "EPIK"
	elif r < 0.58:
		return "LANGKA"
	return "UMUM"

func gulung_loot_musuh(jamin_langka := false) -> Array[Dictionary]:
	var hasil: Array[Dictionary] = []
	# Kredit memakai label KREDIT tersendiri (tidak memakai tier UMUM/LEGENDARIS agar tidak membingungkan).
	var jml_kredit := randi_range(35, 95)
	hasil.append({
		"id": _id_baru("krd"),
		"kategori": "KREDIT",
		"nama": "%d KREDIT" % jml_kredit,
		"jumlah": jml_kredit,
		"tier": "KREDIT",
		"warna_hex": "FFE082",
	})
	# Peluang drop item utama (Senjata / Cyberware / Medkit)
	var tier := gulung_tier(jamin_langka)
	var roll := randf()
	if roll < 0.52:
		var daftar_jenis := ["PISTOL", "SMG", "SHOTGUN"]
		hasil.append(buat_senjata(tier, daftar_jenis[randi() % daftar_jenis.size()]))
	elif roll < 0.84:
		var daftar_slot := ["OPTIK", "RANGKA", "KAKI"]
		hasil.append(buat_cyberware(tier, daftar_slot[randi() % daftar_slot.size()]))
	else:
		hasil.append({
			"id": _id_baru("med"),
			"kategori": "MEDKIT",
			"nama": "MEDKIT NANO",
			"jumlah": 1,
			"tier": "LANGKA",
			"warna_hex": "39E58C",
		})
	return hasil

func tambah_ke_tas(item: Dictionary) -> void:
	var kat := str(item.get("kategori", ""))
	if kat == "KREDIT":
		kredit += int(item.get("jumlah", 50))
		if auto_save:
			simpan_progres()
		data_berubah.emit()
		return
	if kat == "MEDKIT":
		var kurir := get_parent()
		if kurir != null:
			kurir.set("medkit", int(kurir.get("medkit")) + int(item.get("jumlah", 1)))
			if kurir.has_method("_sinkron_hud_hp"):
				kurir.call("_sinkron_hud_hp")
		data_berubah.emit()
		return
	tas_misi.append(item)
	data_berubah.emit()

func pasang_item(item_id: String, dari_stash := false) -> bool:
	var sumber: Array[Dictionary] = stash if dari_stash else tas_misi
	var idx := -1
	for i in sumber.size():
		if str(sumber[i].get("id", "")) == item_id:
			idx = i
			break
	if idx < 0:
		return false
	var item: Dictionary = sumber[idx]
	sumber.remove_at(idx)
	var kat := str(item.get("kategori", ""))
	if kat == "SENJATA":
		if not senjata_equip.is_empty():
			sumber.append(senjata_equip)
		senjata_equip = item
	elif kat == "CYBERWARE":
		var slot := str(item.get("slot", "OPTIK"))
		var lama: Dictionary = cyberware_equip.get(slot, {})
		if not lama.is_empty():
			sumber.append(lama)
		cyberware_equip[slot] = item
	_terapkan_ke_kurir()
	if auto_save:
		simpan_progres()
	data_berubah.emit()
	return true

func harga_jual(tier: String) -> int:
	match tier:
		"LEGENDARIS": return 550
		"EPIK": return 260
		"LANGKA": return 120
		_: return 50

func jual_item(item_id: String, dari_stash := false) -> int:
	var sumber: Array[Dictionary] = stash if dari_stash else tas_misi
	var idx := -1
	for i in sumber.size():
		if str(sumber[i].get("id", "")) == item_id:
			idx = i
			break
	if idx < 0:
		return 0
	var harga := harga_jual(str(sumber[idx].get("tier", "UMUM")))
	sumber.remove_at(idx)
	kredit += harga
	if auto_save:
		simpan_progres()
	data_berubah.emit()
	return harga

func pindahkan_tas_ke_stash() -> int:
	var jumlah := tas_misi.size()
	for it in tas_misi:
		stash.append(it)
	tas_misi.clear()
	if auto_save:
		simpan_progres()
	data_berubah.emit()
	return jumlah

func hanguskan_tas_misi() -> int:
	var jumlah := tas_misi.size()
	tas_misi.clear()
	data_berubah.emit()
	return jumlah

func bonus_crit() -> float:
	var opt: Dictionary = cyberware_equip.get("OPTIK", {})
	return float(opt.get("bonus", 0.0))

func bonus_hp_maks() -> float:
	var rngk: Dictionary = cyberware_equip.get("RANGKA", {})
	return float(rngk.get("bonus", 0.0))

func bonus_lari() -> float:
	var kk: Dictionary = cyberware_equip.get("KAKI", {})
	return float(kk.get("bonus", 0.0))

func _terapkan_ke_kurir() -> void:
	var kurir := get_parent()
	if kurir == null:
		return
	var st: Node = kurir.get("sistem_tembak") as Node
	if st != null and st.has_method("pasang_senjata") and not senjata_equip.is_empty():
		st.call("pasang_senjata", senjata_equip)
	var hp_baru := 100.0 + bonus_hp_maks()
	kurir.set("hp_maks", hp_baru)
	kurir.set("hp", minf(float(kurir.get("hp")), hp_baru))
	if kurir.has_method("_sinkron_hud_hp"):
		kurir.call("_sinkron_hud_hp")

func simpan_progres(jalur := "") -> bool:
	var p := jalur if not jalur.is_empty() else jalur_save
	var payload := {
		"versi": 1,
		"checkpoint_neon": checkpoint_neon,
		"kredit": kredit,
		"senjata_equip": senjata_equip,
		"cyberware_equip": cyberware_equip,
		"stash": stash,
	}
	var f := FileAccess.open(p, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(payload, "\t"))
	f.close()
	return true

func muat_progres(jalur := "") -> bool:
	var p := jalur if not jalur.is_empty() else jalur_save
	if not FileAccess.file_exists(p):
		return false
	var f := FileAccess.open(p, FileAccess.READ)
	if f == null:
		return false
	var teks := f.get_as_text()
	f.close()
	var parsed: Variant = JSON.parse_string(teks)
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	var d: Dictionary = parsed
	if typeof(d.get("checkpoint_neon", {})) == TYPE_DICTIONARY:
		checkpoint_neon = d.get("checkpoint_neon", {})
	kredit = int(d.get("kredit", kredit))
	if d.has("senjata_equip") and typeof(d["senjata_equip"]) == TYPE_DICTIONARY and not (d["senjata_equip"] as Dictionary).is_empty():
		senjata_equip = d["senjata_equip"]
	if d.has("cyberware_equip") and typeof(d["cyberware_equip"]) == TYPE_DICTIONARY:
		var c: Dictionary = d["cyberware_equip"]
		for k in ["OPTIK", "RANGKA", "KAKI"]:
			cyberware_equip[k] = c.get(k, {}) if typeof(c.get(k, {})) == TYPE_DICTIONARY else {}
	stash.clear()
	if d.has("stash") and typeof(d["stash"]) == TYPE_ARRAY:
		for it in d["stash"]:
			if typeof(it) == TYPE_DICTIONARY:
				stash.append(it)
	_terapkan_ke_kurir()
	data_berubah.emit()
	return true
