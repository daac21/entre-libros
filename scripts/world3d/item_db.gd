extends RefCounted
## Base de datos central de objetos: nombre, categoría y (si es comida) cuánta hambre quita.
## Las fases siguientes (cultivos, animales, cocina) solo añaden entradas aquí.

const GearDB := preload("res://scripts/world3d/gear_db.gd")
const CATS := ["Fabricar", "Bloques", "Materiales", "Herramientas", "Semillas", "Alimentos", "Animales", "Recetas"]

# id: [nombre, categoría, hambre que restaura (0 = no es comida)]
const DATA := {
	"tronco": ["Tronco", "Bloques", 0], "tablon": ["Tablón", "Bloques", 0], "piedra": ["Piedra", "Bloques", 0],
	"tierra": ["Tierra", "Bloques", 0], "rampa": ["Rampa de techo", "Bloques", 0], "ventana": ["Ventana", "Bloques", 0],
	"camino": ["Camino", "Bloques", 0], "puente": ["Puente", "Bloques", 0],
	"vara": ["Vara", "Materiales", 0], "carbon": ["Carbón", "Materiales", 0], "cobre": ["Cobre", "Materiales", 0],
	"diamante": ["Diamante", "Materiales", 0], "pigmento": ["Pigmento rosa", "Materiales", 0],
	"flor_rosa": ["Flor rosa", "Materiales", 0], "flor_amarilla": ["Flor amarilla", "Materiales", 0],
	"flor_azul": ["Flor azul", "Materiales", 0], "flor_roja": ["Flor roja", "Materiales", 0],
	"semilla": ["Semilla", "Semillas", 0], "brote_bambu": ["Brote de bambú", "Semillas", 0],
	"bambu": ["Bambú", "Materiales", 0],
	"antorcha": ["Antorcha", "Objetos fabricados", 0], "cofre": ["Cofre rosa", "Objetos fabricados", 0],
	"mesa": ["Mesa de trabajo", "Objetos fabricados", 0], "mapa": ["Mapa del rescate", "Objetos fabricados", 0], "puerta": ["Puerta", "Objetos fabricados", 0], "cama": ["Cama", "Objetos fabricados", 0], "mochila": ["Mochila", "Objetos fabricados", 0], "cubeta": ["Cubeta", "Objetos fabricados", 0], "cubeta_agua": ["Cubeta con agua", "Objetos fabricados", 0], "cofre_doble": ["Cofre doble", "Objetos fabricados", 0], "barril": ["Barril", "Objetos fabricados", 0], "caja": ["Caja transportable", "Objetos fabricados", 0], "silla": ["Silla", "Objetos fabricados", 0], "estante": ["Estante", "Objetos fabricados", 0],
	"casa": ["Casa", "Objetos fabricados", 0],
	"manzana": ["Manzana", "Alimentos", 12],
	"bayas": ["Bayas", "Alimentos", 8], "hongo": ["Hongo", "Alimentos", 5], "cactus": ["Cactus", "Alimentos", 6],
	"fibra": ["Fibra", "Materiales", 0], "musgo": ["Musgo", "Materiales", 0], "hilo": ["Hilo", "Materiales", 0],
	"flor_magica": ["Flor mágica", "Materiales", 0], "coral": ["Coral", "Materiales", 0], "planta_luminosa": ["Planta luminosa", "Materiales", 0],
	"arcilla": ["Arcilla", "Materiales", 0], "arena": ["Arena", "Materiales", 0], "grava": ["Grava", "Materiales", 0],
	"hierro": ["Hierro", "Materiales", 0], "oro": ["Oro", "Materiales", 0], "cuarzo": ["Cuarzo", "Materiales", 0],
	"esmeralda": ["Esmeralda", "Materiales", 0], "cristal_magico": ["Cristal mágico", "Materiales", 0], "hielo": ["Hielo", "Materiales", 0],
	"lingote_hierro": ["Lingote de hierro", "Materiales", 0], "lingote_cobre": ["Lingote de cobre", "Materiales", 0],
	"lingote_oro": ["Lingote de oro", "Materiales", 0], "vidrio_claro": ["Vidrio claro", "Materiales", 0],
	"cable_cobre": ["Cable de cobre", "Materiales", 0],
	"azada": ["Azada", "Herramientas", 0], "regadera": ["Regadera", "Herramientas", 0], "fertilizante": ["Fertilizante", "Materiales", 0],
	"hacha_hierro": ["Hacha de hierro", "Herramientas", 0], "pala_hierro": ["Pala de hierro", "Herramientas", 0], "pico_hierro": ["Pico de hierro", "Herramientas", 0],
	"refrigerador": ["Refrigerador", "Objetos fabricados", 0], "congelador": ["Congelador", "Objetos fabricados", 0], "horno": ["Horno", "Objetos fabricados", 0],
	"estufa": ["Estufa", "Objetos fabricados", 0], "mesa_prep": ["Mesa de preparación", "Objetos fabricados", 0],
	"fundicion": ["Horno de fundición", "Objetos fabricados", 0], "yunque": ["Yunque de herrero", "Objetos fabricados", 0],
	"comida_podrida": ["Comida podrida", "Materiales", 0], "abono": ["Abono", "Materiales", 0],
	"ensalada_completa": ["Ensalada completa", "Alimentos", 28], "salsa_roja": ["Salsa roja", "Alimentos", 24], "smoothie_magico": ["Smoothie mágico", "Alimentos", 40],
	"pure_papa": ["Puré de papa", "Alimentos", 24], "omelette": ["Omelette", "Alimentos", 28], "estofado": ["Estofado", "Alimentos", 36],
	"sopa_encantada": ["Sopa encantada", "Alimentos", 45], "galletas": ["Galletas", "Alimentos", 20], "pizza": ["Pizza", "Alimentos", 38],
	"pastel_estelar": ["Pastel estelar", "Alimentos", 55], "comida_quemada": ["Comida quemada", "Alimentos", 2],
	"ensalada": ["Ensalada", "Alimentos", 16], "jugo_fresa": ["Jugo de fresa", "Alimentos", 14], "huevo_frito": ["Huevo frito", "Alimentos", 14],
	"sopa_verduras": ["Sopa de verduras", "Alimentos", 26], "tortilla": ["Tortillas de maíz", "Alimentos", 16], "pan": ["Pan", "Alimentos", 18],
	"papa_horneada": ["Papa horneada", "Alimentos", 16], "pastel_calabaza": ["Pastel de calabaza", "Alimentos", 34],
	"huevo": ["Huevo", "Animales", 6], "leche": ["Leche", "Alimentos", 8], "leche_cabra": ["Leche de cabra", "Alimentos", 8], "trufa": ["Trufa", "Alimentos", 10],
	"hueso": ["Hueso", "Animales", 0], "cuero": ["Cuero", "Animales", 0], "lana": ["Lana", "Animales", 0], "pluma": ["Pluma", "Animales", 0],
}


# Cultivos: id -> [nombre, hambre que quita, segundos hasta madurar (con riego), color del fruto, altura, rebrota al cosechar, tinte de hojas]
const CROP_IDS := ["trigo", "maiz", "zanahoria", "papa", "tomate", "lechuga", "calabaza", "fresa", "cebolla", "ajo", "pimiento", "pepino", "sandia", "remolacha", "brocoli"]
const CROPS := {
	"trigo": ["Trigo", 0, 120, Color(0.93, 0.78, 0.30), 0.9, false, Color(0.95, 1.0, 0.6)],
	"maiz": ["Maíz", 10, 180, Color(1.0, 0.85, 0.20), 1.05, false, Color(0.8, 1.0, 0.65)],
	"zanahoria": ["Zanahoria", 10, 90, Color(1.0, 0.55, 0.10), 0.5, false, Color(0.9, 1.0, 0.8)],
	"papa": ["Papa", 8, 110, Color(0.85, 0.70, 0.45), 0.6, false, Color(0.75, 0.95, 0.7)],
	"tomate": ["Tomate", 9, 150, Color(0.90, 0.15, 0.10), 0.85, true, Color(0.8, 1.0, 0.75)],
	"lechuga": ["Lechuga", 6, 70, Color(0.60, 0.90, 0.35), 0.45, false, Color(0.95, 1.0, 0.85)],
	"calabaza": ["Calabaza", 14, 200, Color(1.0, 0.55, 0.05), 0.55, false, Color(0.7, 0.95, 0.6)],
	"fresa": ["Fresa", 8, 130, Color(0.95, 0.10, 0.25), 0.4, true, Color(0.85, 1.0, 0.8)],
	"cebolla": ["Cebolla", 5, 100, Color(0.90, 0.85, 0.85), 0.55, false, Color(0.85, 1.0, 0.7)],
	"ajo": ["Ajo", 3, 100, Color(0.95, 0.92, 0.85), 0.55, false, Color(0.8, 0.95, 0.65)],
	"pimiento": ["Pimiento", 7, 160, Color(0.95, 0.65, 0.10), 0.75, true, Color(0.75, 0.95, 0.65)],
	"pepino": ["Pepino", 7, 140, Color(0.30, 0.70, 0.25), 0.7, true, Color(0.7, 0.95, 0.6)],
	"sandia": ["Sandía", 12, 220, Color(0.20, 0.55, 0.30), 0.5, false, Color(0.65, 0.9, 0.55)],
	"remolacha": ["Remolacha", 9, 100, Color(0.60, 0.10, 0.35), 0.55, false, Color(0.8, 0.9, 0.7)],
	"brocoli": ["Brócoli", 8, 130, Color(0.20, 0.60, 0.20), 0.6, false, Color(0.7, 0.95, 0.7)],
}
const FARM_TOOLS := ["azada", "regadera", "fertilizante", "abono"]

static var _all := {}


static func _table() -> Dictionary:
	if _all.is_empty():
		for k in DATA.keys():
			_all[k] = DATA[k]
		var gd: Dictionary = GearDB.table_entries()
		for k in gd.keys():
			_all[k] = gd[k]
		for k in CROP_IDS:
			var c: Array = CROPS[k]
			_all[k] = [c[0], "Materiales" if int(c[1]) == 0 else "Alimentos", int(c[1])]
			_all["semilla_" + k] = ["Semillas de " + String(c[0]).to_lower(), "Semillas", 0]
	return _all


static func ids() -> Array:
	return _table().keys()


static func item_name(id: String) -> String:
	var t := _table()
	if t.has(id):
		return t[id][0]
	return id.capitalize()


static func cat(id: String) -> String:
	var t := _table()
	if t.has(id):
		return t[id][1]
	return "Materiales"


static func food(id: String) -> int:
	var t := _table()
	if t.has(id):
		return int(t[id][2])
	return 0


static func is_food(id: String) -> bool:
	return food(id) > 0


static func foods() -> Array:
	var out: Array = []
	var t := _table()
	for k in t.keys():
		if int(t[k][2]) > 0:
			out.append(k)
	return out


static func is_seed(id: String) -> bool:
	return id.begins_with("semilla_")


static func seed_crop(id: String) -> String:
	return id.substr(8)


## Objetos de la granja que se usan tocando (azada, regadera, fertilizante y semillas de cultivo).
static func farm_items() -> Array:
	var out: Array = FARM_TOOLS.duplicate()
	for k in CROP_IDS:
		out.append("semilla_" + k)
	return out


## Pestaña de la mochila a la que pertenece el objeto.
static func tab_of(id: String) -> String:
	var c := cat(id)
	return "Materiales" if c == "Objetos fabricados" else c
