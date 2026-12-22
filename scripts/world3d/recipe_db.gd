extends RefCounted
## Dónde se fabrica cada receta y cómo se agrupa en el Libro de recetas.
## Para mover una receta de estación o de categoría, cambia solo este archivo.

const GearDB := preload("res://scripts/world3d/gear_db.gd")

const STATIONS := {
	"mesa": {"title": "Mesa de trabajo", "hint": "Madera, piedra y bloques"},
	"fundicion": {"title": "Horno de fundición", "hint": "Lingotes y vidrio"},
	"yunque": {"title": "Yunque de herrero", "hint": "Metal, aparatos y equipo fuerte"},
}
const FUNDICION := ["lingote_hierro", "lingote_cobre", "lingote_oro", "vidrio_claro"]
const YUNQUE := ["cubeta", "cable_cobre", "regadera", "refrigerador", "congelador", "horno", "estufa", "mesa_prep"]
const APARATOS := ["refrigerador", "congelador", "horno", "estufa", "mesa_prep", "fundicion", "yunque"]
const MATERIALES := ["arena", "tablon", "vara", "pigmento", "hilo", "fertilizante", "abono", "lingote_hierro", "lingote_cobre", "lingote_oro", "vidrio_claro", "cable_cobre"]
## Receta -> objeto que, al tenerlo por primera vez, la descubre. Sin entrada = siempre visible.
const DISCOVER := {
	"fundicion": "arcilla", "yunque": "lingote_hierro",
	"lingote_hierro": "hierro", "lingote_cobre": "cobre", "lingote_oro": "oro", "vidrio_claro": "arena",
	"cama": "hilo", "cubeta": "lingote_hierro", "cable_cobre": "lingote_cobre", "regadera": "lingote_hierro",
	"refrigerador": "cable_cobre", "congelador": "cable_cobre", "horno": "cable_cobre", "estufa": "cable_cobre", "mesa_prep": "lingote_hierro",
}
const DISCOVER_TIER := {"cobre": "lingote_cobre", "hierro": "lingote_hierro", "diamante": "diamante"}
const CATS := ["Herramientas", "Armaduras", "Materiales", "Bloques", "Aparatos"]


static func station_of(r: Dictionary) -> String:
	var id := str(r["id"])
	if id in FUNDICION:
		return "fundicion"
	if r.has("tier"):
		return "mesa" if str(r["tier"]) in ["madera", "piedra"] else "yunque"
	if id in YUNQUE:
		return "yunque"
	return "mesa"


static func cat_of(r: Dictionary) -> String:
	var id := str(r["id"])
	if id == "flecha":
		return "Herramientas"
	if GearDB.is_gear(id):
		return "Armaduras" if GearDB.is_armor(id) else "Herramientas"
	if id in APARATOS:
		return "Aparatos"
	if id in MATERIALES:
		return "Materiales"
	if r.get("tool", false) or id in ["azada", "regadera"]:
		return "Herramientas"
	return "Bloques"


## Objeto que descubre esta receta, o "" si es libre desde el inicio.
static func discover_item(r: Dictionary) -> String:
	var id := str(r["id"])
	if DISCOVER.has(id):
		return str(DISCOVER[id])
	if r.has("tier") and DISCOVER_TIER.has(str(r["tier"])):
		return str(DISCOVER_TIER[str(r["tier"])])
	return ""


static func title_of(station: String) -> String:
	return str(STATIONS.get(station, {}).get("title", station))
