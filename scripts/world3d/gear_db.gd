extends RefCounted
## Equipo por materiales: herramientas, armas y armaduras con durabilidad. Todo en colores pastel rosa y verde.

const TIERS := ["madera", "piedra", "cobre", "hierro", "diamante"]
const TIER_NAMES := {"madera": "de madera", "piedra": "de piedra", "cobre": "de cobre", "hierro": "de hierro", "diamante": "de diamante"}
const TIER_MAT := {"madera": "tablon", "piedra": "piedra", "cobre": "lingote_cobre", "hierro": "lingote_hierro", "diamante": "diamante"}
# color principal y de detalle (pastel)
const COL := {
	"madera": [Color(0.74, 0.88, 0.66), Color(0.98, 0.78, 0.82)],
	"piedra": [Color(0.76, 0.88, 0.82), Color(0.90, 0.80, 0.90)],
	"cobre": [Color(0.98, 0.72, 0.74), Color(0.80, 0.92, 0.76)],
	"hierro": [Color(0.93, 0.82, 0.88), Color(0.68, 0.86, 0.74)],
	"diamante": [Color(0.66, 0.95, 0.88), Color(1.0, 0.76, 0.86)],
}
const MINERS := ["hacha", "pala", "pico"]
const TOOL_TYPES := ["hacha", "pala", "pico", "espada"]
const ARMOR_TYPES := ["casco", "peto", "pantalones", "botas"]
const TYPE_NAMES := {"hacha": "Hacha", "pala": "Pala", "pico": "Pico", "espada": "Espada", "arco": "Arco",
	"casco": "Casco", "peto": "Peto", "pantalones": "Pantalones", "botas": "Botas"}
const SLOT_NAMES := {"casco": "Casco", "peto": "Peto", "pantalones": "Pantalones", "botas": "Botas"}

const TIER_SPEED := {"madera": 1.0, "piedra": 1.35, "cobre": 1.6, "hierro": 1.85, "diamante": 2.6}
const TIER_DUR := {"madera": 60, "piedra": 130, "cobre": 190, "hierro": 300, "diamante": 900}
const SWORD_DMG := {"madera": 3.0, "piedra": 4.0, "cobre": 5.0, "hierro": 6.0, "diamante": 8.0}
const BOW_DMG := {"madera": 4.0, "cobre": 5.5, "hierro": 7.0, "diamante": 10.0}
const BOW_CD := {"madera": 1.0, "cobre": 0.85, "hierro": 0.7, "diamante": 0.55}
const BOW_DUR := {"madera": 80, "cobre": 150, "hierro": 250, "diamante": 700}
const ARMOR_DEF := {
	"casco": {"madera": 1, "cobre": 2, "hierro": 2, "diamante": 3},
	"peto": {"madera": 3, "cobre": 5, "hierro": 6, "diamante": 8},
	"pantalones": {"madera": 2, "cobre": 4, "hierro": 5, "diamante": 6},
	"botas": {"madera": 1, "cobre": 1, "hierro": 2, "diamante": 3},
}
const ARMOR_DUR := {"madera": 80, "cobre": 160, "hierro": 240, "diamante": 600}
const ARMOR_COST := {"casco": 5, "peto": 8, "pantalones": 7, "botas": 4}
const DEF_FACTOR := 0.035

const BASE_POWER := {
	"hacha": {"madera": 3.0, "hoja": 1.0, "tierra": 0.6, "piedra": 0.0, "mena": 0.0, "gema": 0.0},
	"pala": {"madera": 1.0, "hoja": 1.0, "tierra": 2.0, "piedra": 0.5, "mena": 0.0, "gema": 0.0},
	"pico": {"madera": 1.5, "hoja": 1.0, "tierra": 1.0, "piedra": 3.0, "mena": 2.0, "gema": 1.5},
}


static func tiers_of(type: String) -> Array:
	if type == "arco":
		return ["madera", "cobre", "hierro", "diamante"]
	if type in ARMOR_TYPES:
		return ["madera", "cobre", "hierro", "diamante"]
	return TIERS


static func id_of(type: String, tier: String) -> String:
	if tier == "madera" and type in MINERS:
		return type
	return type + "_" + tier


## {"type","tier"} del objeto, o {} si no es equipo.
static func parse(id: String) -> Dictionary:
	if id in MINERS:
		return {"type": id, "tier": "madera"}
	var i := id.rfind("_")
	if i < 0:
		return {}
	var ty := id.substr(0, i)
	var ti := id.substr(i + 1)
	if (ty in TOOL_TYPES or ty in ARMOR_TYPES or ty == "arco") and ti in TIERS and ti in tiers_of(ty):
		return {"type": ty, "tier": ti}
	return {}


static func is_gear(id: String) -> bool:
	return not parse(id).is_empty()


static func type_of(id: String) -> String:
	var p := parse(id)
	return "" if p.is_empty() else str(p["type"])


static func tier_of(id: String) -> String:
	var p := parse(id)
	return "" if p.is_empty() else str(p["tier"])


static func is_armor(id: String) -> bool:
	return type_of(id) in ARMOR_TYPES


static func ids() -> Array:
	var out: Array = []
	for ty in TOOL_TYPES + ["arco"] + ARMOR_TYPES:
		for ti in tiers_of(ty):
			out.append(id_of(ty, ti))
	return out


static func initial_tools() -> Dictionary:
	var d := {}
	for id in ids():
		d[id] = false
	return d


static func name_of(id: String) -> String:
	var p := parse(id)
	if p.is_empty():
		return id
	return "%s %s" % [TYPE_NAMES[p["type"]], TIER_NAMES[p["tier"]]]


static func main_color(id: String) -> Color:
	var t := tier_of(id)
	if t == "":
		return Color(0.8, 0.9, 0.8)
	var c: Array = COL[t]
	return c[0]


static func accent_color(id: String) -> Color:
	var t := tier_of(id)
	if t == "":
		return Color(0.98, 0.78, 0.82)
	var c: Array = COL[t]
	return c[1]


static func max_dur(id: String) -> float:
	var p := parse(id)
	if p.is_empty():
		return 0.0
	var ty: String = p["type"]
	var ti: String = p["tier"]
	if ty in ARMOR_TYPES:
		return float(ARMOR_DUR[ti])
	if ty == "arco":
		return float(BOW_DUR[ti])
	return float(TIER_DUR[ti])


static func defense(id: String) -> int:
	var p := parse(id)
	if p.is_empty() or not (p["type"] in ARMOR_TYPES):
		return 0
	return int(ARMOR_DEF[p["type"]][p["tier"]])


static func melee_damage(id: String) -> float:
	var p := parse(id)
	if p.is_empty():
		return 1.0
	var base: float = float(SWORD_DMG[p["tier"]])
	match p["type"]:
		"espada":
			return base
		"hacha":
			return base * 0.75
		"pico", "pala":
			return base * 0.5
		"arco":
			return 1.5
	return 1.0


static func arrow_damage(id: String) -> float:
	var p := parse(id)
	if p.is_empty() or p["type"] != "arco":
		return 0.0
	return float(BOW_DMG[p["tier"]])


static func bow_cooldown(id: String) -> float:
	var p := parse(id)
	if p.is_empty() or p["type"] != "arco":
		return 1.0
	return float(BOW_CD[p["tier"]])


static func tier_index(id: String) -> int:
	return TIERS.find(tier_of(id))


static func shape(id: String) -> String:
	match type_of(id):
		"espada":
			return "sword"
		"arco":
			return "bow"
		"casco":
			return "helmet"
		"peto":
			return "chest"
		"pantalones":
			return "legs"
		"botas":
			return "boots"
		"":
			return ""
	return "tool"


static func describe(id: String) -> String:
	var p := parse(id)
	if p.is_empty():
		return ""
	var ty: String = p["type"]
	var ti: String = p["tier"]
	match ty:
		"espada":
			return "Daño %.0f" % SWORD_DMG[ti]
		"arco":
			return "Daño %.1f · recarga %.2f s" % [BOW_DMG[ti], BOW_CD[ti]]
		"hacha", "pala", "pico":
			return "Velocidad ×%.2f · daño %.1f" % [TIER_SPEED[ti], melee_damage(id)]
	return "Defensa %d" % defense(id)


## Tabla de potencia de minado (herramienta -> tipo de material -> daño por golpe).
static func power_table() -> Dictionary:
	var out := {}
	for ty in MINERS:
		for ti in TIERS:
			var base: Dictionary = BASE_POWER[ty]
			var m: float = TIER_SPEED[ti]
			var d := {}
			for k in base.keys():
				d[k] = float(base[k]) * m
			out[id_of(ty, ti)] = d
	return out


static func recipes() -> Array:
	var out: Array = []
	for ti in TIERS:
		var mat: String = TIER_MAT[ti]
		var req := {}
		if ti == "cobre" or ti == "hierro":
			req = {"req_type": "pico", "req_tier": 0}
		elif ti == "diamante":
			req = {"req_type": "pico", "req_tier": 3}
		var counts := {"hacha": 3, "pala": 2, "pico": 3, "espada": 2}
		for ty in TOOL_TYPES:
			var need := {"vara": 2 if ty != "espada" else 1}
			need[mat] = int(counts[ty])
			var r := {"id": id_of(ty, ti), "tool": true, "gear": true, "tier": ti, "need": need}
			r.merge(req)
			out.append(r)
		if ti != "piedra":
			var bneed := {"vara": 3, "fibra": 3}
			if ti != "madera":
				bneed[mat] = 1 if ti == "cobre" else 2
			var br := {"id": id_of("arco", ti), "tool": true, "gear": true, "tier": ti, "need": bneed}
			br.merge(req)
			out.append(br)
			for ty in ARMOR_TYPES:
				var ar := {"id": id_of(ty, ti), "tool": true, "gear": true, "tier": ti, "need": {mat: int(ARMOR_COST[ty])}}
				ar.merge(req)
				out.append(ar)
	out.append({"id": "flecha", "gives": 4, "gear": true, "tier": "madera", "need": {"vara": 1, "piedra": 1, "fibra": 1}})
	return out


static func table_entries() -> Dictionary:
	var d := {}
	for id in ids():
		d[id] = [name_of(id), "Herramientas", 0]
	d["flecha"] = ["Flecha", "Materiales", 0]
	d["carne_cruda"] = ["Carne cruda", "Alimentos", 4]
	d["carne_asada"] = ["Carne asada", "Alimentos", 32]
	return d
