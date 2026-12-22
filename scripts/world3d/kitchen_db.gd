extends RefCounted
## Datos de la cocina en un solo lugar: costos de electrodomésticos, conservación y recetas de cada estación.
## Cambia aquí los números para ajustar el juego.

# Costo de fabricar cada electrodoméstico (objeto: {material: cantidad}).
const COSTS := {
	"refrigerador": {"lingote_hierro": 8, "cuarzo": 4, "tronco": 12, "cobre": 4, "vidrio_claro": 2, "cable_cobre": 3},
	"congelador": {"lingote_hierro": 10, "hielo": 4, "cuarzo": 6, "tronco": 8, "cobre": 6, "vidrio_claro": 2, "cable_cobre": 4},
	"horno": {"piedra": 20, "lingote_hierro": 4, "vidrio_claro": 2, "cable_cobre": 2, "carbon": 6},
	"estufa": {"piedra": 12, "lingote_hierro": 5, "carbon": 8, "cobre": 2, "cable_cobre": 1},
	"mesa_prep": {"tablon": 10, "lingote_hierro": 2, "cuarzo": 2},
}

# Cuánto dura la comida (segundos de juego hasta que se echa a perder, en la mochila). 0 = no se pudre.
const LIFE := {
	"manzana": 900.0, "bayas": 600.0, "hongo": 600.0, "cactus": 1500.0, "huevo": 1200.0, "leche": 600.0, "leche_cabra": 600.0, "trufa": 1500.0,
	"maiz": 900.0, "zanahoria": 1200.0, "papa": 1500.0, "tomate": 700.0, "lechuga": 480.0, "calabaza": 1800.0, "fresa": 500.0,
	"cebolla": 1500.0, "ajo": 1800.0, "pimiento": 800.0, "pepino": 700.0, "sandia": 1200.0, "remolacha": 1500.0, "brocoli": 600.0,
	"ensalada": 600.0, "jugo_fresa": 600.0, "huevo_frito": 600.0, "sopa_verduras": 900.0, "tortilla": 900.0, "pan": 1500.0,
	"papa_horneada": 900.0, "pastel_calabaza": 1200.0,
	"ensalada_completa": 600.0, "salsa_roja": 900.0, "smoothie_magico": 700.0, "pure_papa": 800.0, "omelette": 600.0, "estofado": 1000.0,
	"sopa_encantada": 1200.0, "carne_cruda": 300.0, "carne_asada": 900.0, "galletas": 1800.0, "pizza": 900.0, "pastel_estelar": 1500.0,
}

# Multiplicador del ritmo de pudrición según dónde esté guardada la comida.
const FACTOR_INV := 1.0
const FACTOR_CHEST := 1.0
const FACTOR_FRIDGE := 0.25
const FACTOR_FREEZER := 0.05
const SPOIL_TICK := 30.0

# Progresión de la cocina: experiencia necesaria, nombre y tolerancia de los minijuegos (más alto = más fácil).
const LEVEL_XP := [0.0, 120.0, 350.0, 800.0]
const LEVEL_NAMES := ["Cocina básica", "Cocina equipada", "Cocina avanzada", "Cocina mágica"]
const LEVEL_MULT := [1.0, 1.12, 1.25, 1.4]

# Pasos de los minijuegos (ver cooking_3d.gd). kind: marcador · medidor · toques · alterna · secuencia
const STEPS := {
	"lavar": {"kind": "toques", "title": "Lavar", "hint": "Toca FROTAR lo más rápido que puedas", "btn": "Frotar", "n": 14, "time": 6.0},
	"mezclar": {"kind": "alterna", "title": "Mezclar", "hint": "Alterna < y > sin parar", "n": 12, "time": 8.0},
	"emplatar": {"kind": "secuencia", "title": "Emplatar", "hint": "Toca los círculos en orden: 1, 2, 3...", "n": 3, "time": 8.0},
	"pelar": {"kind": "marcador", "title": "Pelar", "hint": "Toca PELAR cuando el marcador esté en la zona verde", "btn": "Pelar", "n": 3, "speed": 0.9, "zone": 0.22},
	"cortar": {"kind": "marcador", "title": "Cortar", "hint": "Toca CORTAR justo en la zona verde", "btn": "Cortar", "n": 4, "speed": 1.2, "zone": 0.15},
	"voltear": {"kind": "marcador", "title": "Voltear", "hint": "Toca VOLTEAR en el momento justo", "btn": "Voltear", "n": 3, "speed": 1.4, "zone": 0.16},
	"amasar": {"kind": "marcador", "title": "Amasar", "hint": "Toca AMASAR cuando el marcador esté en la zona", "btn": "Amasar", "n": 4, "speed": 0.9, "zone": 0.2},
	"tiempo": {"kind": "marcador", "title": "Tiempo", "hint": "Toca ¡LISTO! cuando el marcador llegue a la zona", "btn": "¡Listo!", "n": 1, "speed": 0.45, "zone": 0.12},
	"batir": {"kind": "medidor", "title": "Batir", "hint": "Toca BATIR sin parar: mantén el medidor en la zona verde", "btn": "Batir", "mode": "taps", "tap": 0.085, "fall": 0.42, "lo": 0.42, "hi": 0.68, "dur": 7.0},
	"temperatura": {"kind": "medidor", "title": "Temperatura", "hint": "Mantén SUBIR para calentar y suelta para bajar: quédate en la zona verde", "btn": "Subir fuego", "mode": "hold", "raise": 0.5, "fall": 0.38, "lo": 0.45, "hi": 0.66, "dur": 7.0},
	"hornear": {"kind": "medidor", "title": "Hornear", "hint": "Controla el calor del horno: mantén la temperatura en la zona verde", "btn": "Subir calor", "mode": "hold", "raise": 0.42, "fall": 0.36, "lo": 0.5, "hi": 0.68, "dur": 9.0},
}

# Recetas por estación. level = nivel de cocina necesario · steps = minijuegos en orden.
const STATIONS := {
	"mesa_prep": {"title": "Mesa de preparación", "recipes": [
		{"id": "ensalada", "level": 0, "need": {"lechuga": 1, "tomate": 1}, "steps": ["lavar", "cortar", "mezclar", "emplatar"]},
		{"id": "jugo_fresa", "level": 0, "need": {"fresa": 3}, "steps": ["lavar", "cortar", "batir"]},
		{"id": "ensalada_completa", "level": 1, "need": {"lechuga": 1, "tomate": 1, "zanahoria": 1, "pepino": 1}, "steps": ["lavar", "pelar", "cortar", "mezclar", "emplatar"]},
		{"id": "salsa_roja", "level": 2, "need": {"tomate": 2, "cebolla": 1, "ajo": 1, "pimiento": 1}, "steps": ["lavar", "pelar", "cortar", "batir", "emplatar"]},
		{"id": "smoothie_magico", "level": 3, "need": {"fresa": 2, "sandia": 1, "flor_magica": 1}, "steps": ["lavar", "cortar", "batir", "emplatar"]},
	]},
	"estufa": {"title": "Estufa", "recipes": [
		{"id": "carne_asada", "level": 0, "need": {"carne_cruda": 1}, "steps": ["cortar", "temperatura", "voltear", "emplatar"]},
		{"id": "huevo_frito", "level": 0, "need": {"huevo": 1}, "steps": ["temperatura", "voltear", "emplatar"]},
		{"id": "tortilla", "level": 0, "need": {"maiz": 2}, "steps": ["amasar", "temperatura", "voltear"]},
		{"id": "sopa_verduras", "level": 0, "need": {"papa": 1, "zanahoria": 1, "cebolla": 1}, "steps": ["lavar", "pelar", "cortar", "temperatura", "emplatar"]},
		{"id": "pure_papa", "level": 1, "need": {"papa": 2, "leche": 1}, "steps": ["lavar", "pelar", "temperatura", "batir", "emplatar"]},
		{"id": "omelette", "level": 1, "need": {"huevo": 2, "tomate": 1, "cebolla": 1}, "steps": ["cortar", "batir", "temperatura", "voltear", "emplatar"]},
		{"id": "estofado", "level": 2, "need": {"papa": 1, "zanahoria": 1, "calabaza": 1, "hongo": 1}, "steps": ["lavar", "pelar", "cortar", "temperatura", "tiempo", "emplatar"]},
		{"id": "sopa_encantada", "level": 3, "need": {"calabaza": 1, "flor_magica": 1, "planta_luminosa": 1, "leche": 1}, "steps": ["temperatura", "batir", "tiempo", "emplatar"]},
	]},
	"horno": {"title": "Horno", "recipes": [
		{"id": "pan", "level": 0, "need": {"trigo": 3}, "steps": ["amasar", "hornear", "emplatar"]},
		{"id": "papa_horneada", "level": 0, "need": {"papa": 1}, "steps": ["lavar", "hornear", "emplatar"]},
		{"id": "pastel_calabaza", "level": 1, "need": {"calabaza": 1, "huevo": 1, "leche": 1}, "steps": ["pelar", "batir", "mezclar", "hornear", "emplatar"]},
		{"id": "galletas", "level": 1, "need": {"trigo": 2, "huevo": 1, "leche": 1}, "steps": ["mezclar", "amasar", "hornear", "emplatar"]},
		{"id": "pizza", "level": 2, "need": {"trigo": 3, "tomate": 2, "pimiento": 1, "hongo": 1}, "steps": ["amasar", "cortar", "hornear", "emplatar"]},
		{"id": "pastel_estelar", "level": 3, "need": {"trigo": 3, "huevo": 2, "leche": 1, "fresa": 2, "flor_magica": 1}, "steps": ["batir", "mezclar", "hornear", "tiempo", "emplatar"]},
	]},
}
