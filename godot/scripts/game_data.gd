extends Node

const GAME_TITLE := "Plantas vs. Alienígenas: Guerra das Galáxias"
const STUDIO_NAME := "Dimgames®"
const SAVE_PATH := "user://pva_guerra_galaxias_save.json"

const ROWS := 5
const COLS := 9

# Exact 2.5D perspective trapezoid calibration matched pixel-for-pixel to stage1_arena_4k.png (1920x1080)
const LAWN_TOP_Y := 488.0
const LAWN_BOT_Y := 979.0
const LAWN_TOP_XL := 511.0
const LAWN_TOP_XR := 1413.0
const LAWN_BOT_XL := 178.0
const LAWN_BOT_XR := 1743.0
const PERSPECTIVE_K := 0.68

# Compatibility helpers
const GRID_LEFT := 340.0
const GRID_TOP := 488.0
const CELL_W := 134.0
const CELL_H := 98.0

var difficulty: String = "NORMAL" # NORMAL, VETERANO, GALACTICO
var best_score: int = 0
var stage1_cleared: bool = false
var campaign_stage: int = 1 # 1..3 uses M1 Crypt, 4+ uses M2 Holographic Crypt
var menu_theme_pref: String = "AUTO" # AUTO, M1, M2
var game_mode: String = "ADVENTURE" # ADVENTURE, SURVIVAL, MINIGAME
var muted: bool = false

const PLANTS := {
	"solaris": {
		"id": "solaris",
		"name": "Super Girassol Hadouken",
		"short": "S. Girassol",
		"cost": 50,
		"cooldown": 6.5,
		"hp": 320.0,
		"role": "sun",
		"interval": 11.0,
		"texture": "res://assets/sprites/plants/plant_solaris.png",
		"normal": "res://assets/sprites/plants/plant_solaris_n.png",
		"accent": Color(0.28, 0.86, 1.0),
		"desc": "Carregado pelo Cometa Hadouken! Gera +25 Energia Azul."
	},
	"disparadora": {
		"id": "disparadora",
		"name": "Disparadora Galáctica",
		"short": "Bio-Tiro",
		"cost": 100,
		"cooldown": 6.5,
		"hp": 320.0,
		"role": "shooter",
		"interval": 1.45,
		"damage": 24.0,
		"proj_type": "bio",
		"texture": "res://assets/sprites/plants/plant_disparadora.png",
		"normal": "res://assets/sprites/plants/plant_disparadora_n.png",
		"accent": Color(0.45, 0.96, 0.52),
		"desc": "Dispara orbes de bio-plasma na faixa."
	},
	"muralha": {
		"id": "muralha",
		"name": "Noz-Asteroide",
		"short": "Muralha",
		"cost": 50,
		"cooldown": 16.0,
		"hp": 3600.0,
		"role": "wall",
		"interval": 99.0,
		"texture": "res://assets/sprites/plants/plant_muralha.png",
		"normal": "res://assets/sprites/plants/plant_muralha_n.png",
		"accent": Color(0.84, 0.66, 0.44),
		"desc": "Barreira blindada que bloqueia invasores."
	},
	"crioflor": {
		"id": "crioflor",
		"name": "Crio-Flor Estelar",
		"short": "Crio-Flor",
		"cost": 175,
		"cooldown": 7.5,
		"hp": 320.0,
		"role": "shooter",
		"interval": 1.55,
		"damage": 24.0,
		"proj_type": "ice",
		"texture": "res://assets/sprites/plants/plant_crioflor.png",
		"normal": "res://assets/sprites/plants/plant_crioflor_n.png",
		"accent": Color(0.42, 0.88, 1.0),
		"desc": "Congela e reduz em 50% a velocidade inimiga."
	},
	"carnivora": {
		"id": "carnivora",
		"name": "Predadora Cósmica",
		"short": "Predadora",
		"cost": 150,
		"cooldown": 8.0,
		"hp": 380.0,
		"role": "chomper",
		"interval": 18.0,
		"damage": 480.0,
		"texture": "res://assets/sprites/plants/plant_carnivora.png",
		"normal": "res://assets/sprites/plants/plant_carnivora_n.png",
		"accent": Color(0.86, 0.42, 0.96),
		"desc": "Devora um alienígena inteiro de perto."
	},
	"cereja_nova": {
		"id": "cereja_nova",
		"name": "Supernova Dupla",
		"short": "Supernova",
		"cost": 150,
		"cooldown": 24.0,
		"hp": 9999.0,
		"role": "bomb",
		"interval": 0.65,
		"damage": 1800.0,
		"texture": "res://assets/sprites/plants/plant_cereja_nova.png",
		"normal": "res://assets/sprites/plants/plant_cereja_nova_n.png",
		"accent": Color(1.0, 0.36, 0.24),
		"desc": "Explosão instantânea em área 3×3!"
	},
	"canhao_plasma": {
		"id": "canhao_plasma",
		"name": "Canhão de Plasma",
		"short": "Canhão 2×",
		"cost": 200,
		"cooldown": 7.5,
		"hp": 360.0,
		"role": "double_shooter",
		"interval": 1.48,
		"damage": 26.0,
		"proj_type": "plasma",
		"texture": "res://assets/sprites/plants/plant_canhao_plasma.png",
		"normal": "res://assets/sprites/plants/plant_canhao_plasma_n.png",
		"accent": Color(0.32, 0.72, 1.0),
		"desc": "Dispara rajada dupla de plasma azul pesado."
	},
}

const PLANT_ORDER := [
	"solaris",
	"disparadora",
	"muralha",
	"crioflor",
	"carnivora",
	"cereja_nova",
	"canhao_plasma",
]

const ALIENS := {
	"trooper": {
		"id": "trooper",
		"name": "Soldado Estelar",
		"hp": 210.0,
		"speed": 31.0,
		"dps": 72.0,
		"score": 100,
		"scale": 1.02,
		"boss": false,
		"texture": "res://assets/sprites/aliens/alien_trooper.png",
		"normal": "res://assets/sprites/aliens/alien_trooper_n.png",
		"rim": Color(0.95, 0.85, 0.65, 0.65)
	},
	"heavy": {
		"id": "heavy",
		"name": "Soldado de Cerco",
		"hp": 540.0,
		"speed": 28.0,
		"dps": 85.0,
		"score": 220,
		"scale": 1.12,
		"boss": false,
		"texture": "res://assets/sprites/aliens/alien_heavy.png",
		"normal": "res://assets/sprites/aliens/alien_heavy_n.png",
		"rim": Color(1.0, 0.56, 0.22, 0.72)
	},
	"bounty": {
		"id": "bounty",
		"name": "Caçador Cromado",
		"hp": 1050.0,
		"speed": 27.0,
		"dps": 98.0,
		"score": 380,
		"scale": 1.14,
		"boss": false,
		"texture": "res://assets/sprites/aliens/alien_bounty.png",
		"normal": "res://assets/sprites/aliens/alien_bounty_n.png",
		"rim": Color(0.75, 0.90, 1.0, 0.75)
	},
	"droid": {
		"id": "droid",
		"name": "Dróide Batedor",
		"hp": 260.0,
		"speed": 58.0,
		"dps": 78.0,
		"score": 200,
		"scale": 1.05,
		"boss": false,
		"texture": "res://assets/sprites/aliens/alien_droid.png",
		"normal": "res://assets/sprites/aliens/alien_droid_n.png",
		"rim": Color(1.0, 0.78, 0.28, 0.70)
	},
	"overlord": {
		"id": "overlord",
		"name": "Lorde Sombrio das Galáxias",
		"hp": 2850.0,
		"speed": 22.0,
		"dps": 175.0,
		"score": 1500,
		"scale": 1.48,
		"boss": true,
		"texture": "res://assets/sprites/aliens/alien_overlord.png",
		"normal": "res://assets/sprites/aliens/alien_overlord_n.png",
		"rim": Color(1.0, 0.16, 0.22, 0.92)
	},
}

# 10 structured PvZ waves for Stage 1 (with mid huge wave #5 and final boss wave #10)
const STAGE1_WAVES := [
	{"delay": 10.0, "huge": false, "boss": false, "spawns": ["trooper"]},
	{"delay": 14.0, "huge": false, "boss": false, "spawns": ["trooper", "trooper"]},
	{"delay": 15.0, "huge": false, "boss": false, "spawns": ["trooper", "heavy", "trooper"]},
	{"delay": 15.0, "huge": false, "boss": false, "spawns": ["trooper", "droid", "heavy"]},
	{"delay": 17.0, "huge": true, "boss": false, "label": "UMA GRANDE ONDA DE ALIENÍGENAS ESTÁ CHEGANDO!", "spawns": ["trooper", "heavy", "trooper", "droid", "bounty", "trooper"]},
	{"delay": 16.0, "huge": false, "boss": false, "spawns": ["heavy", "droid", "trooper", "bounty"]},
	{"delay": 15.0, "huge": false, "boss": false, "spawns": ["bounty", "trooper", "heavy", "droid", "heavy"]},
	{"delay": 15.0, "huge": false, "boss": false, "spawns": ["droid", "bounty", "heavy", "trooper", "droid"]},
	{"delay": 16.0, "huge": false, "boss": false, "spawns": ["bounty", "heavy", "bounty", "droid", "trooper", "heavy"]},
	{"delay": 18.0, "huge": true, "boss": true, "label": "ONDA FINAL! LORDE SOMBRIO DAS GALÁXIAS DETECTADO!", "spawns": ["trooper", "heavy", "bounty", "droid", "overlord", "heavy", "trooper", "bounty"]},
]


func _ready() -> void:
	load_save()


func get_difficulty_mult() -> float:
	match difficulty:
		"VETERANO":
			return 1.25
		"GALACTICO":
			return 1.55
		_:
			return 1.0


func row_edge_y(r_edge: float) -> float:
	var t := clampf(r_edge / float(ROWS), 0.0, 1.0)
	var tp := (t * PERSPECTIVE_K) / (1.0 + t * (PERSPECTIVE_K - 1.0))
	return lerpf(LAWN_TOP_Y, LAWN_BOT_Y, tp)


func y_to_x_bounds(y: float) -> Vector2:
	var u := clampf((y - LAWN_TOP_Y) / (LAWN_BOT_Y - LAWN_TOP_Y), 0.0, 1.0)
	var xl := lerpf(LAWN_TOP_XL, LAWN_BOT_XL, u)
	var xr := lerpf(LAWN_TOP_XR, LAWN_BOT_XR, u)
	return Vector2(xl, xr)


func row_center_y(row: int) -> float:
	return 0.5 * (row_edge_y(float(row)) + row_edge_y(float(row + 1)))


func row_depth_scale(row: int) -> float:
	return lerpf(0.84, 1.15, (float(row) + 0.5) / float(ROWS))


func cell_quad(row: int, col: int) -> PackedVector2Array:
	var y0 := row_edge_y(float(row))
	var y1 := row_edge_y(float(row + 1))
	var b0 := y_to_x_bounds(y0)
	var b1 := y_to_x_bounds(y1)
	var u0 := float(col) / float(COLS)
	var u1 := float(col + 1) / float(COLS)
	return PackedVector2Array([
		Vector2(lerpf(b0.x, b0.y, u0), y0),
		Vector2(lerpf(b0.x, b0.y, u1), y0),
		Vector2(lerpf(b1.x, b1.y, u1), y1),
		Vector2(lerpf(b1.x, b1.y, u0), y1),
	])


func cell_to_world(row: int, col: int) -> Vector2:
	var cy := row_center_y(row)
	var b := y_to_x_bounds(cy)
	var u := (float(col) + 0.5) / float(COLS)
	return Vector2(lerpf(b.x, b.y, u), cy)


func world_to_cell(pos: Vector2) -> Vector2i:
	if pos.y < LAWN_TOP_Y or pos.y > LAWN_BOT_Y:
		return Vector2i(-1, -1)
	var row := -1
	for r in range(ROWS):
		if pos.y >= row_edge_y(float(r)) and pos.y <= row_edge_y(float(r + 1)):
			row = r
			break
	if row < 0:
		return Vector2i(-1, -1)
	var b := y_to_x_bounds(pos.y)
	if pos.x < b.x or pos.x > b.y:
		return Vector2i(-1, -1)
	var col := clampi(int(floor(((pos.x - b.x) / (b.y - b.x)) * float(COLS))), 0, COLS - 1)
	return Vector2i(col, row)


func get_active_menu_theme() -> String:
	if menu_theme_pref == "M1" or menu_theme_pref == "M2":
		return menu_theme_pref
	return "M2" if campaign_stage >= 4 else "M1"


func load_save() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed = JSON.parse_string(f.get_as_text())
	if typeof(parsed) == TYPE_DICTIONARY:
		best_score = int(parsed.get("best_score", 0))
		stage1_cleared = bool(parsed.get("stage1_cleared", false))
		campaign_stage = int(parsed.get("campaign_stage", 1))
		menu_theme_pref = str(parsed.get("menu_theme_pref", "AUTO"))
		difficulty = str(parsed.get("difficulty", "NORMAL"))


func save_progress() -> void:
	var data := {
		"best_score": best_score,
		"stage1_cleared": stage1_cleared,
		"campaign_stage": campaign_stage,
		"menu_theme_pref": menu_theme_pref,
		"difficulty": difficulty,
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data, "\t"))
