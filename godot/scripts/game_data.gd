extends Node

const GAME_TITLE := "Plantas vs. Alienígenas: Guerra das Galáxias"
const STUDIO_NAME := "Dimgames®"
const SAVE_PATH := "user://pva_guerra_galaxias_save.json"

const ROWS := 5
const COLS := 9

# Exact 2.5D perspective trapezoid calibrations matched pixel-for-pixel to each 4K arena (1920x1080)
const STAGE_GRIDS := {
	1: {"top_y": 488.0, "bot_y": 979.0, "top_xl": 511.0, "top_xr": 1413.0, "bot_xl": 178.0, "bot_xr": 1743.0, "k": 0.68},
	2: {"top_y": 587.0, "bot_y": 979.0, "top_xl": 587.0, "top_xr": 1328.0, "bot_xl": 306.0, "bot_xr": 1610.0, "k": 0.72},
	3: {"top_y": 587.0, "bot_y": 979.0, "top_xl": 587.0, "top_xr": 1328.0, "bot_xl": 306.0, "bot_xr": 1610.0, "k": 0.72},
	4: {"top_y": 587.0, "bot_y": 979.0, "top_xl": 587.0, "top_xr": 1328.0, "bot_xl": 306.0, "bot_xr": 1610.0, "k": 0.72},
	5: {"top_y": 587.0, "bot_y": 979.0, "top_xl": 587.0, "top_xr": 1328.0, "bot_xl": 306.0, "bot_xr": 1610.0, "k": 0.72},
	6: {"top_y": 587.0, "bot_y": 979.0, "top_xl": 587.0, "top_xr": 1328.0, "bot_xl": 306.0, "bot_xr": 1610.0, "k": 0.72},
}

const STAGE3_WATER_ROWS := [1, 3]
const STAGE4_LAVA_ROWS := [1, 3]
const STAGE5_ICE_ROWS := [1, 3]
const STAGE6_QUANTUM_ROWS := [1, 3]

var current_stage: int = 1 # 1..6 Full Galactic Campaign!
var difficulty: String = "NORMAL" # NORMAL, VETERANO, GALACTICO
var best_score: int = 0
var credits: int = 120 # Galactic Credits for Permanent Shop Upgrades!
var stage1_cleared: bool = false
var stage2_cleared: bool = false
var stage3_cleared: bool = false
var stage4_cleared: bool = false
var stage5_cleared: bool = false
var stage6_cleared: bool = false
var auto_comet: bool = false
var perf_mode: bool = false # false = 4K ULTRA, true = MOBILE 60 FPS
var vol_bgm: float = 0.85
var vol_sfx: float = 0.90
var vol_voice: float = 0.95
var upgrades: Dictionary = {
	"start_sun": 0, # +50 starting energy per level (max 3)
	"fast_cd": 0, # -12% card cooldown per level (max 3)
	"cosmic_belt": 0, # +1 max Plant Food slot & +1 starting capsule (max 2)
	"super_mowers": 0, # Laser Hover-Drones + 2x score bonus (max 1)
}
var achievements: Dictionary = {}
var campaign_stage: int = 1
var menu_theme_pref: String = "AUTO" # AUTO, M1, M2
var game_mode: String = "ADVENTURE" # ADVENTURE, SURVIVAL, MINIGAME
var muted: bool = false
# Garage / Model Catalog Custom Selections ("AUTO" = stage-themed automatic model!)
var custom_mower: String = "AUTO"
var custom_heli: String = "AUTO"
var custom_ship: String = "AUTO"

const MOWER_MODELS := {
	"mower_stage1": {"name": "Cápsula Dourada (Fase 1)", "tex": "res://assets/sprites/mowers/mower_stage1.png", "norm": "res://assets/sprites/mowers/mower_stage1_n.png", "rim": Color(1.0, 0.84, 0.32, 0.85)},
	"mower_stage2": {"name": "Hover-Cruiser Prata (Fase 2)", "tex": "res://assets/sprites/mowers/mower_stage2.png", "norm": "res://assets/sprites/mowers/mower_stage2_n.png", "rim": Color(0.42, 0.92, 1.0, 0.85)},
	"mower_stage3": {"name": "Torpedo Oceânico (Fase 3)", "tex": "res://assets/sprites/mowers/mower_stage3.png", "norm": "res://assets/sprites/mowers/mower_stage3_n.png", "rim": Color(0.22, 0.98, 0.94, 0.88)},
	"mower_stage4": {"name": "Interceptor Vulcânico (Fase 4)", "tex": "res://assets/sprites/mowers/mower_stage4.png", "norm": "res://assets/sprites/mowers/mower_stage4_n.png", "rim": Color(1.0, 0.45, 0.14, 0.90)},
	"mower_stage5": {"name": "Snowspeeder Glacial (Fase 5)", "tex": "res://assets/sprites/mowers/mower_stage5.png", "norm": "res://assets/sprites/mowers/mower_stage5_n.png", "rim": Color(0.68, 0.95, 1.0, 0.90)},
	"mower_stage6": {"name": "Interceptor Quântico (Fase 6)", "tex": "res://assets/sprites/mowers/mower_stage6.png", "norm": "res://assets/sprites/mowers/mower_stage6_n.png", "rim": Color(0.95, 0.32, 1.0, 0.92)},
}

const HELI_MODELS := {
	"chinook": {"name": "Chinook Dupla-Hélice 4×4", "left": "res://assets/sprites/air_sheets/heli_chinook_left.png", "right": "res://assets/sprites/air_sheets/heli_chinook_right.png", "crash": "res://assets/sprites/air_sheets/heli_chinook_crash.png"},
	"tactical": {"name": "Helicóptero Tático 4×4", "left": "res://assets/sprites/air_sheets/heli_tactical_left.png", "right": "res://assets/sprites/air_sheets/heli_tactical_right.png", "crash": "res://assets/sprites/air_sheets/heli_tactical_crash.png"},
	"rescue": {"name": "Helicóptero Comando 4×4", "left": "res://assets/sprites/air_sheets/heli_rescue_left.png", "right": "res://assets/sprites/air_sheets/heli_rescue_right.png", "crash": "res://assets/sprites/air_sheets/heli_tactical_crash.png"},
}

const CRASH_SHIP_MODELS := {
	"stealth": {"name": "Caça Stealth (Queda 16q)", "sheet": "res://assets/sprites/air_sheets/ship_stealth_crash.png"},
	"fighter": {"name": "Caça Interceptor (Queda 16q)", "sheet": "res://assets/sprites/air_sheets/ship_fighter_crash.png"},
	"bomber": {"name": "Bombardeiro em Chamas (16q)", "sheet": "res://assets/sprites/air_sheets/ship_bomber_fire.png"},
}

# Drag-and-Drop Hybrid Plant Fusion Recipes (drag plant A onto plant B on the board!)
const FUSIONS := {
	"fusion_sol_pyro": {
		"pair": ["solaris", "pyro"],
		"name": "FUSÃO SOLAR-MAGMA 4K",
		"tex": "res://assets/sprites/fusions/fusion_sol_pyro.png",
		"norm": "res://assets/sprites/fusions/fusion_sol_pyro_n.png",
		"hp": 1150.0,
		"role": "fusion_sun_shooter",
		"proj_type": "magma",
		"damage": 72.0,
		"interval": 1.35,
		"sun_interval": 8.5,
		"accent": Color(1.0, 0.62, 0.16),
		"desc": "Gera Cometas Azuis + dispara bolas de magma explosivas!"
	},
	"fusion_crio_pred": {
		"pair": ["crioflor", "carnivora"],
		"name": "FUSÃO CRIO-ABISSAL 4K",
		"tex": "res://assets/sprites/fusions/fusion_crio_pred.png",
		"norm": "res://assets/sprites/fusions/fusion_crio_pred_n.png",
		"hp": 1400.0,
		"role": "fusion_crio_shooter",
		"proj_type": "ice",
		"damage": 64.0,
		"interval": 1.25,
		"shots": 2,
		"accent": Color(0.55, 0.42, 1.0),
		"desc": "Rajada criogênica dupla + devora inimigos próximos instantaneamente!"
	},
	"fusion_bio_nova": {
		"pair": ["disparadora", "cereja_nova"],
		"name": "FUSÃO BIO-SUPERNOVA 4K",
		"tex": "res://assets/sprites/fusions/fusion_bio_nova.png",
		"norm": "res://assets/sprites/fusions/fusion_bio_nova_n.png",
		"hp": 1050.0,
		"role": "shooter",
		"proj_type": "magma",
		"damage": 88.0,
		"interval": 1.30,
		"shots": 2,
		"aa": true,
		"accent": Color(1.0, 0.34, 0.22),
		"desc": "Dispara sementes explosivas de Supernova em área (Terra + Ar)!"
	},
	"fusion_wall_aa": {
		"pair": ["muralha", "serpente"],
		"name": "FUSÃO MURALHA-CÓSMICA 4K",
		"tex": "res://assets/sprites/fusions/fusion_wall_aa.png",
		"norm": "res://assets/sprites/fusions/fusion_wall_aa_n.png",
		"hp": 6800.0,
		"role": "antiair",
		"proj_type": "plasma",
		"damage": 68.0,
		"interval": 1.20,
		"shots": 2,
		"aa": true,
		"thorns": 95.0,
		"accent": Color(0.75, 0.45, 1.0),
		"desc": "Barreira 6800 HP com espinhos + laser antiaéreo duplo!"
	},
	"fusion_aqua_crio": {
		"pair": ["aqua", "crioflor"],
		"name": "FUSÃO SANTUÁRIO GLACIAL 4K",
		"tex": "res://assets/sprites/fusions/fusion_aqua_crio.png",
		"norm": "res://assets/sprites/fusions/fusion_aqua_crio_n.png",
		"hp": 1500.0,
		"role": "shooter",
		"proj_type": "ice",
		"damage": 62.0,
		"interval": 1.20,
		"shots": 3,
		"aa": true,
		"aquatic": true,
		"accent": Color(0.24, 0.96, 1.0),
		"desc": "Rajada tripla criogênica antiaérea + bônus máximo na água!"
	},
	"fusion_pyro_bio": {
		"pair": ["pyro", "disparadora"],
		"name": "FUSÃO FÊNIX BOTÂNICA 4K",
		"tex": "res://assets/sprites/fusions/fusion_pyro_bio.png",
		"norm": "res://assets/sprites/fusions/fusion_pyro_bio_n.png",
		"hp": 1250.0,
		"role": "shooter",
		"proj_type": "magma",
		"damage": 76.0,
		"interval": 1.18,
		"shots": 3,
		"aa": true,
		"pyro": true,
		"accent": Color(1.0, 0.46, 0.12),
		"desc": "Rajada tripla incendiária antiaérea + aquece plantas 3×3!"
	},
}

const SHOP_ITEMS := [
	{"id": "start_sun", "name": "Bateria Hadouken", "desc": "+50 ⚡ extra no início de toda fase.", "max_lv": 3, "costs": [120, 260, 450], "accent": Color(0.28, 0.92, 1.0)},
	{"id": "fast_cd", "name": "Recarga Turbo", "desc": "Reduz o tempo de recarga das cartas em 12% por nível.", "max_lv": 3, "costs": [150, 320, 520], "accent": Color(0.45, 0.98, 0.56)},
	{"id": "cosmic_belt", "name": "Cinturão Cósmico", "desc": "+1 slot de Adubo Cósmico e começa a fase com +1 Cápsula!", "max_lv": 2, "costs": [220, 480], "accent": Color(0.95, 0.86, 0.34)},
	{"id": "super_mowers", "name": "Drones Ceifadores 2×", "desc": "Hover-Drones com escudo turbo e +50% Créditos Galácticos!", "max_lv": 1, "costs": [380], "accent": Color(1.0, 0.52, 0.24)},
]

const ACHIEVEMENT_DEFS := {
	"first_evo": {"name": "Mestre da Evolução", "desc": "Evolua qualquer defensor até o Nível 3 ★★★.", "reward": 100},
	"first_food": {"name": "Poder Cósmico!", "desc": "Ative o Adubo Cósmico Supremo em uma planta.", "reward": 80},
	"mega_strike": {"name": "Cometa Lendário", "desc": "Dispare o Mega Hadouken 100% em combate.", "reward": 100},
	"boss_slayer": {"name": "Caçador de Chefes", "desc": "Derrote qualquer Chefe Galáctico.", "reward": 150},
	"volcano_hero": {"name": "Senhor de Mustafar", "desc": "Conclua a Fase 4 — Forja Vulcânica.", "reward": 300},
	"ice_hero": {"name": "Defensor de Hoth", "desc": "Conclua a Fase 5 — Planeta Glacial de Hoth.", "reward": 350},
	"galaxy_savior": {"name": "Libertador da Galáxia", "desc": "Vença a Fase 6 — Interior da Estrela Sombria!", "reward": 500},
	"rich_commander": {"name": "Magnata Galáctico", "desc": "Acumule 500 Créditos Galácticos.", "reward": 120},
}

const GUARDIAN_TIPS := {
	1: "Guardião: \"Bem-vindo ao Posto dos Sóis Gêmeos! Plante Super Girassóis na primeira coluna e clique nos Cometas Azuis Hadouken!\"",
	2: "Guardião: \"Alerta Aéreo na Tempestade Orbital! Use a Serpente Cósmica (5) e evolua plantas clicando nelas. Estoure os paraquedas no ar!\"",
	3: "Guardião: \"Na Base Oceânica, plante o Guardião Oceânico (6) nos canais azuis (+35% dano!). Ative o ☄ MEGA (H) quando chegar a 100%!\"",
	4: "Guardião: \"Calor extremo na Forja Vulcânica! O Guardião Piro (0) brilha na lava (+35% dano), mas use Gelo/Água para quebrar o Escudo de Calor do Chefe!\"",
	5: "Guardião: \"Nevasca em Hoth! Rajadas congelam suas plantas — clique nelas para descongelar OU plante o Guardião Piro (0) ao lado para aquecer em área 3×3!\"",
	6: "Guardião: \"GRANDE FINAL na Estrela Sombria! Portais Quânticos teletransportam inimigos entre faixas — proteja TODAS as linhas contra o Imperador!\"",
}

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
		"anti_air": false,
		"evolutions": [
			{"name": "Super Girassol Hadouken", "tex": "res://assets/sprites/plants/plant_solaris.png", "norm": "res://assets/sprites/plants/plant_solaris_n.png", "hp_mult": 1.0, "sun_val": 25, "sun_count": 1},
			{"name": "Tri-Solar Hadouken ★2", "tex": "res://assets/sprites/plants/plant_solaris_lv2.png", "norm": "res://assets/sprites/plants/plant_solaris_lv2_n.png", "hp_mult": 1.5, "sun_val": 40, "sun_count": 1},
			{"name": "Árvore Solar Suprema ★3", "tex": "res://assets/sprites/plants/plant_solaris_lv3.png", "norm": "res://assets/sprites/plants/plant_solaris_lv3_n.png", "hp_mult": 2.2, "sun_val": 35, "sun_count": 2},
		],
		"texture": "res://assets/sprites/plants/plant_solaris.png",
		"normal": "res://assets/sprites/plants/plant_solaris_n.png",
		"accent": Color(0.28, 0.86, 1.0),
		"desc": "Gera Cometas Hadouken Azuis! Evolui até 3 níveis."
	},
	"disparadora": {
		"id": "disparadora",
		"name": "Disparadora Galáctica",
		"short": "Bio-Tiro",
		"cost": 100,
		"cooldown": 6.0,
		"hp": 320.0,
		"role": "shooter",
		"interval": 1.45,
		"damage": 24.0,
		"proj_type": "bio",
		"anti_air": false,
		"evolutions": [
			{"name": "Disparadora Galáctica", "tex": "res://assets/sprites/plants/plant_disparadora.png", "norm": "res://assets/sprites/plants/plant_disparadora_n.png", "hp_mult": 1.0, "dmg_mult": 1.0, "shots": 1, "aa": false},
			{"name": "Cacto-Canhão Plasma ★2", "tex": "res://assets/sprites/plants/plant_disparadora_lv2.png", "norm": "res://assets/sprites/plants/plant_disparadora_lv2_n.png", "hp_mult": 1.5, "dmg_mult": 1.25, "shots": 2, "aa": false},
			{"name": "Hidra Botânica Tripla ★3", "tex": "res://assets/sprites/plants/plant_disparadora_lv3.png", "norm": "res://assets/sprites/plants/plant_disparadora_lv3_n.png", "hp_mult": 2.3, "dmg_mult": 1.4, "shots": 3, "aa": true},
		],
		"texture": "res://assets/sprites/plants/plant_disparadora.png",
		"normal": "res://assets/sprites/plants/plant_disparadora_n.png",
		"accent": Color(0.45, 0.96, 0.52),
		"desc": "Dispara bio-plasma. Evolui para Cacto 2× e Hidra 3× Antiaérea!"
	},
	"muralha": {
		"id": "muralha",
		"name": "Noz-Asteroide",
		"short": "Muralha",
		"cost": 50,
		"cooldown": 15.0,
		"hp": 3600.0,
		"role": "wall",
		"interval": 99.0,
		"anti_air": false,
		"evolutions": [
			{"name": "Noz-Asteroide", "tex": "res://assets/sprites/plants/plant_muralha.png", "norm": "res://assets/sprites/plants/plant_muralha_n.png", "hp_mult": 1.0, "thorns": 0.0},
			{"name": "Tartaruga Blindada ★2", "tex": "res://assets/sprites/plants/plant_muralha_lv2.png", "norm": "res://assets/sprites/plants/plant_muralha_lv2_n.png", "hp_mult": 1.8, "thorns": 25.0},
			{"name": "Colosso Guardião ★3", "tex": "res://assets/sprites/plants/plant_muralha_lv3.png", "norm": "res://assets/sprites/plants/plant_muralha_lv3_n.png", "hp_mult": 2.8, "thorns": 85.0},
		],
		"texture": "res://assets/sprites/plants/plant_muralha.png",
		"normal": "res://assets/sprites/plants/plant_muralha_n.png",
		"accent": Color(0.84, 0.66, 0.44),
		"desc": "Barreira blindada. Evolui para Tartaruga e Colosso com contra-ataque!"
	},
	"crioflor": {
		"id": "crioflor",
		"name": "Crio-Flor Estelar",
		"short": "Crio-Flor",
		"cost": 175,
		"cooldown": 7.0,
		"hp": 320.0,
		"role": "shooter",
		"interval": 1.50,
		"damage": 24.0,
		"proj_type": "ice",
		"anti_air": false,
		"evolutions": [
			{"name": "Crio-Flor Estelar", "tex": "res://assets/sprites/plants/plant_crioflor.png", "norm": "res://assets/sprites/plants/plant_crioflor_n.png", "hp_mult": 1.0, "dmg_mult": 1.0, "shots": 1, "aa": false},
			{"name": "Torre de Cristal ★2", "tex": "res://assets/sprites/plants/plant_crioflor_lv2.png", "norm": "res://assets/sprites/plants/plant_crioflor_lv2_n.png", "hp_mult": 1.6, "dmg_mult": 1.35, "shots": 2, "aa": true},
			{"name": "Obelisco Criogênico ★3", "tex": "res://assets/sprites/plants/plant_crioflor_lv3.png", "norm": "res://assets/sprites/plants/plant_crioflor_lv3_n.png", "hp_mult": 2.4, "dmg_mult": 1.75, "shots": 2, "aa": true},
		],
		"texture": "res://assets/sprites/plants/plant_crioflor.png",
		"normal": "res://assets/sprites/plants/plant_crioflor_n.png",
		"accent": Color(0.42, 0.88, 1.0),
		"desc": "Congela tropas e veículos. Nv.2/3 disparam também contra o AR!"
	},
	"serpente": {
		"id": "serpente",
		"name": "Serpente Cósmica",
		"short": "Serpente AA",
		"cost": 150,
		"cooldown": 7.5,
		"hp": 420.0,
		"role": "antiair",
		"interval": 1.35,
		"damage": 34.0,
		"proj_type": "plasma",
		"anti_air": true,
		"evolutions": [
			{"name": "Serpente Cósmica", "tex": "res://assets/sprites/plants/plant_serpente.png", "norm": "res://assets/sprites/plants/plant_serpente_n.png", "hp_mult": 1.0, "dmg_mult": 1.0, "shots": 1, "aa": true},
			{"name": "Serpente Guardiã ★2", "tex": "res://assets/sprites/plants/plant_serpente_lv2.png", "norm": "res://assets/sprites/plants/plant_serpente_lv2_n.png", "hp_mult": 1.7, "dmg_mult": 1.45, "shots": 2, "aa": true},
			{"name": "Leviatã Bioluminescente ★3", "tex": "res://assets/sprites/plants/plant_serpente_lv3.png", "norm": "res://assets/sprites/plants/plant_serpente_lv3_n.png", "hp_mult": 2.6, "dmg_mult": 1.85, "shots": 3, "aa": true},
		],
		"texture": "res://assets/sprites/plants/plant_serpente.png",
		"normal": "res://assets/sprites/plants/plant_serpente_n.png",
		"accent": Color(0.22, 0.98, 0.88),
		"desc": "Animal 4K Antiaéreo! Abate Paraquedistas, Bombas, Naves e tropas!"
	},
	"carnivora": {
		"id": "carnivora",
		"name": "Predadora Cósmica",
		"short": "Predadora",
		"cost": 150,
		"cooldown": 8.0,
		"hp": 400.0,
		"role": "chomper",
		"interval": 16.0,
		"damage": 520.0,
		"anti_air": false,
		"texture": "res://assets/sprites/plants/plant_carnivora.png",
		"normal": "res://assets/sprites/plants/plant_carnivora_n.png",
		"accent": Color(0.86, 0.42, 0.96),
		"desc": "Devora um alienígena inteiro de perto ou causa dano maciço a veículos."
	},
	"cereja_nova": {
		"id": "cereja_nova",
		"name": "Supernova Dupla",
		"short": "Supernova",
		"cost": 150,
		"cooldown": 22.0,
		"hp": 9999.0,
		"role": "bomb",
		"interval": 0.65,
		"damage": 2000.0,
		"anti_air": false,
		"texture": "res://assets/sprites/plants/plant_cereja_nova.png",
		"normal": "res://assets/sprites/plants/plant_cereja_nova_n.png",
		"accent": Color(1.0, 0.36, 0.24),
		"desc": "Explosão instantânea 3×3 que pulveriza tropas e tanques!"
	},
	"aqua": {
		"id": "aqua",
		"name": "Guardião Oceânico",
		"short": "Aqua 4K",
		"cost": 125,
		"cooldown": 6.5,
		"hp": 460.0,
		"role": "shooter",
		"interval": 1.38,
		"damage": 30.0,
		"proj_type": "ice",
		"anti_air": false,
		"aquatic": true,
		"evolutions": [
			{"name": "Medusa Bioluminescente", "tex": "res://assets/sprites/plants/plant_aqua.png", "norm": "res://assets/sprites/plants/plant_aqua_n.png", "hp_mult": 1.0, "dmg_mult": 1.0, "shots": 1, "aa": false},
			{"name": "Flor-Plasma Aquática ★2", "tex": "res://assets/sprites/plants/plant_aqua_lv2.png", "norm": "res://assets/sprites/plants/plant_aqua_lv2_n.png", "hp_mult": 1.6, "dmg_mult": 1.4, "shots": 2, "aa": true},
			{"name": "Tartaruga Criogênica ★3", "tex": "res://assets/sprites/plants/plant_aqua_lv3.png", "norm": "res://assets/sprites/plants/plant_aqua_lv3_n.png", "hp_mult": 2.8, "dmg_mult": 1.85, "shots": 3, "aa": true},
		],
		"texture": "res://assets/sprites/plants/plant_aqua.png",
		"normal": "res://assets/sprites/plants/plant_aqua_n.png",
		"accent": Color(0.18, 0.96, 0.98),
		"desc": "Defensor Aquático 4K! +35% dano nos canais de água e evolui 3×!"
	},
	"canhao_plasma": {
		"id": "canhao_plasma",
		"name": "Canhão de Plasma",
		"short": "Canhão 2×",
		"cost": 200,
		"cooldown": 7.5,
		"hp": 380.0,
		"role": "double_shooter",
		"interval": 1.45,
		"damage": 28.0,
		"proj_type": "plasma",
		"anti_air": false,
		"texture": "res://assets/sprites/plants/plant_canhao_plasma.png",
		"normal": "res://assets/sprites/plants/plant_canhao_plasma_n.png",
		"accent": Color(0.32, 0.72, 1.0),
		"desc": "Rajada dupla de plasma azul de alto impacto contra blindados."
	},
	"pyro": {
		"id": "pyro",
		"name": "Guardião Piro-Vulcânico",
		"short": "Piro 4K",
		"cost": 175,
		"cooldown": 7.0,
		"hp": 480.0,
		"role": "shooter",
		"interval": 1.50,
		"damage": 42.0,
		"proj_type": "magma",
		"anti_air": false,
		"pyro": true,
		"evolutions": [
			{"name": "Flor de Magma", "tex": "res://assets/sprites/plants/plant_pyro.png", "norm": "res://assets/sprites/plants/plant_pyro_n.png", "hp_mult": 1.0, "dmg_mult": 1.0, "shots": 1, "aa": false},
			{"name": "Canhão-Magma Blindado ★2", "tex": "res://assets/sprites/plants/plant_pyro_lv2.png", "norm": "res://assets/sprites/plants/plant_pyro_lv2_n.png", "hp_mult": 1.7, "dmg_mult": 1.45, "shots": 2, "aa": false},
			{"name": "Tridente Vulcânico ★3", "tex": "res://assets/sprites/plants/plant_pyro_lv3.png", "norm": "res://assets/sprites/plants/plant_pyro_lv3_n.png", "hp_mult": 2.6, "dmg_mult": 1.9, "shots": 3, "aa": true},
		],
		"texture": "res://assets/sprites/plants/plant_pyro.png",
		"normal": "res://assets/sprites/plants/plant_pyro_n.png",
		"accent": Color(1.0, 0.44, 0.14),
		"desc": "Defensor Vulcânico 4K! Magma explosivo, +35% dano na lava e 3 evoluções!"
	},
}

const PLANT_ORDER := [
	"solaris",
	"disparadora",
	"muralha",
	"crioflor",
	"serpente",
	"aqua",
	"carnivora",
	"cereja_nova",
	"canhao_plasma",
	"pyro",
]

const ALIENS := {
	"trooper": {
		"id": "trooper",
		"name": "Soldado Estelar",
		"hp": 210.0,
		"speed": 32.0,
		"dps": 72.0,
		"score": 100,
		"scale": 1.02,
		"boss": false,
		"vehicle": false,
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
		"vehicle": false,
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
		"vehicle": false,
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
		"vehicle": false,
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
		"vehicle": false,
		"texture": "res://assets/sprites/aliens/alien_overlord.png",
		"normal": "res://assets/sprites/aliens/alien_overlord_n.png",
		"rim": Color(1.0, 0.16, 0.22, 0.92)
	},
	"walker": {
		"id": "walker",
		"name": "Walker Blindado 4 Pernas",
		"hp": 960.0,
		"speed": 25.0,
		"dps": 125.0,
		"score": 420,
		"scale": 1.24,
		"boss": false,
		"vehicle": true,
		"texture": "res://assets/sprites/vehicles/veh_walker.png",
		"normal": "res://assets/sprites/vehicles/veh_walker_n.png",
		"rim": Color(1.0, 0.36, 0.24, 0.78)
	},
	"tank": {
		"id": "tank",
		"name": "Tanque Hover-Laser",
		"hp": 1680.0,
		"speed": 22.0,
		"dps": 145.0,
		"score": 680,
		"scale": 1.32,
		"boss": false,
		"vehicle": true,
		"texture": "res://assets/sprites/vehicles/veh_tank.png",
		"normal": "res://assets/sprites/vehicles/veh_tank_n.png",
		"rim": Color(1.0, 0.28, 0.32, 0.82)
	},
	"mech_boss": {
		"id": "mech_boss",
		"name": "MECH COLOSSO DE ASSALTO",
		"hp": 4200.0,
		"speed": 19.0,
		"dps": 220.0,
		"score": 2500,
		"scale": 1.56,
		"boss": true,
		"vehicle": true,
		"texture": "res://assets/sprites/vehicles/veh_mech_boss.png",
		"normal": "res://assets/sprites/vehicles/veh_mech_boss_n.png",
		"rim": Color(1.0, 0.22, 0.18, 0.96)
	},
	"aqua_raider": {
		"id": "aqua_raider",
		"name": "Caçador Abissal",
		"hp": 440.0,
		"speed": 48.0,
		"dps": 92.0,
		"score": 260,
		"scale": 1.08,
		"boss": false,
		"vehicle": false,
		"aquatic": true,
		"texture": "res://assets/sprites/aliens/alien_aqua_raider.png",
		"normal": "res://assets/sprites/aliens/alien_aqua_raider_n.png",
		"rim": Color(0.22, 0.96, 1.0, 0.80)
	},
	"aqua_armored": {
		"id": "aqua_armored",
		"name": "Trilobita Blindado",
		"hp": 1150.0,
		"speed": 26.0,
		"dps": 118.0,
		"score": 450,
		"scale": 1.24,
		"boss": false,
		"vehicle": false,
		"aquatic": true,
		"texture": "res://assets/sprites/aliens/alien_aqua_armored.png",
		"normal": "res://assets/sprites/aliens/alien_aqua_armored_n.png",
		"rim": Color(0.32, 0.88, 1.0, 0.84)
	},
	"aqua_boss": {
		"id": "aqua_boss",
		"name": "LEVIATÃ CRUSTÁCEO SUPREMO",
		"hp": 5200.0,
		"speed": 20.0,
		"dps": 240.0,
		"score": 3200,
		"scale": 1.62,
		"boss": true,
		"vehicle": false,
		"aquatic": true,
		"texture": "res://assets/sprites/aliens/alien_aqua_boss.png",
		"normal": "res://assets/sprites/aliens/alien_aqua_boss_n.png",
		"rim": Color(0.24, 0.94, 1.0, 0.96)
	},
	"lava_trooper": {
		"id": "lava_trooper",
		"name": "Escorpião Incinerador",
		"hp": 620.0,
		"speed": 46.0,
		"dps": 108.0,
		"score": 340,
		"scale": 1.16,
		"boss": false,
		"vehicle": false,
		"texture": "res://assets/sprites/aliens/alien_lava_trooper.png",
		"normal": "res://assets/sprites/aliens/alien_lava_trooper_n.png",
		"rim": Color(1.0, 0.45, 0.14, 0.85)
	},
	"lava_tank": {
		"id": "lava_tank",
		"name": "Tanque Forja de Lava",
		"hp": 2150.0,
		"speed": 22.0,
		"dps": 165.0,
		"score": 820,
		"scale": 1.36,
		"boss": false,
		"vehicle": true,
		"texture": "res://assets/sprites/vehicles/veh_lava_tank.png",
		"normal": "res://assets/sprites/vehicles/veh_lava_tank_n.png",
		"rim": Color(1.0, 0.36, 0.10, 0.90)
	},
	"lava_boss": {
		"id": "lava_boss",
		"name": "SENHOR DA FORJA OBSIDIANA",
		"hp": 6600.0,
		"speed": 18.0,
		"dps": 265.0,
		"score": 4500,
		"scale": 1.72,
		"boss": true,
		"vehicle": false,
		"heat_shield": true,
		"texture": "res://assets/sprites/aliens/alien_lava_boss.png",
		"normal": "res://assets/sprites/aliens/alien_lava_boss_n.png",
		"rim": Color(1.0, 0.32, 0.08, 1.0)
	},
	"ice_trooper": {
		"id": "ice_trooper",
		"name": "Batedor Glacial Blindado",
		"hp": 760.0,
		"speed": 42.0,
		"dps": 115.0,
		"score": 380,
		"scale": 1.18,
		"boss": false,
		"vehicle": true,
		"texture": "res://assets/sprites/aliens/alien_ice_trooper.png",
		"normal": "res://assets/sprites/aliens/alien_ice_trooper_n.png",
		"rim": Color(0.62, 0.92, 1.0, 0.88)
	},
	"ice_walker": {
		"id": "ice_walker",
		"name": "Colosso Artilheiro Glacial",
		"hp": 2650.0,
		"speed": 20.0,
		"dps": 185.0,
		"score": 960,
		"scale": 1.44,
		"boss": false,
		"vehicle": true,
		"texture": "res://assets/sprites/vehicles/veh_ice_walker.png",
		"normal": "res://assets/sprites/vehicles/veh_ice_walker_n.png",
		"rim": Color(0.42, 0.88, 1.0, 0.92)
	},
	"ice_boss": {
		"id": "ice_boss",
		"name": "TITÃ DE GELO IMPERIAL",
		"hp": 7800.0,
		"speed": 17.0,
		"dps": 285.0,
		"score": 5500,
		"scale": 1.76,
		"boss": true,
		"vehicle": false,
		"frost_aura": true,
		"texture": "res://assets/sprites/aliens/alien_ice_boss.png",
		"normal": "res://assets/sprites/aliens/alien_ice_boss_n.png",
		"rim": Color(0.35, 0.94, 1.0, 1.0)
	},
	"dark_guard": {
		"id": "dark_guard",
		"name": "Aranha-Assalto Sombria",
		"hp": 920.0,
		"speed": 48.0,
		"dps": 130.0,
		"score": 450,
		"scale": 1.20,
		"boss": false,
		"vehicle": true,
		"texture": "res://assets/sprites/aliens/alien_dark_guard.png",
		"normal": "res://assets/sprites/aliens/alien_dark_guard_n.png",
		"rim": Color(0.96, 0.24, 0.88, 0.90)
	},
	"quantum_tank": {
		"id": "quantum_tank",
		"name": "Fortaleza-Aranha Quântica",
		"hp": 3200.0,
		"speed": 21.0,
		"dps": 210.0,
		"score": 1200,
		"scale": 1.48,
		"boss": false,
		"vehicle": true,
		"texture": "res://assets/sprites/vehicles/veh_quantum_tank.png",
		"normal": "res://assets/sprites/vehicles/veh_quantum_tank_n.png",
		"rim": Color(1.0, 0.22, 0.78, 0.94)
	},
	"emperor_boss": {
		"id": "emperor_boss",
		"name": "IMPERADOR DA ESTRELA SOMBRIA",
		"hp": 9800.0,
		"speed": 17.0,
		"dps": 310.0,
		"score": 8000,
		"scale": 1.82,
		"boss": true,
		"vehicle": false,
		"quantum_boss": true,
		"texture": "res://assets/sprites/aliens/alien_emperor_boss.png",
		"normal": "res://assets/sprites/aliens/alien_emperor_boss_n.png",
		"rim": Color(1.0, 0.16, 0.82, 1.0)
	},
}

const STAGE1_WAVES := [
	{"delay": 10.0, "huge": false, "boss": false, "air": "", "spawns": ["trooper"]},
	{"delay": 14.0, "huge": false, "boss": false, "air": "", "spawns": ["trooper", "trooper"]},
	{"delay": 15.0, "huge": false, "boss": false, "air": "", "spawns": ["trooper", "heavy", "trooper"]},
	{"delay": 15.0, "huge": false, "boss": false, "air": "", "spawns": ["trooper", "droid", "heavy"]},
	{"delay": 17.0, "huge": true, "boss": false, "air": "", "label": "UMA GRANDE ONDA DE ALIENÍGENAS ESTÁ CHEGANDO!", "spawns": ["trooper", "heavy", "trooper", "droid", "bounty", "trooper"]},
	{"delay": 16.0, "huge": false, "boss": false, "air": "", "spawns": ["heavy", "droid", "trooper", "bounty"]},
	{"delay": 15.0, "huge": false, "boss": false, "air": "", "spawns": ["bounty", "trooper", "heavy", "droid", "heavy"]},
	{"delay": 15.0, "huge": false, "boss": false, "air": "", "spawns": ["droid", "bounty", "heavy", "trooper", "droid"]},
	{"delay": 16.0, "huge": false, "boss": false, "air": "", "spawns": ["bounty", "heavy", "bounty", "droid", "trooper", "heavy"]},
	{"delay": 18.0, "huge": true, "boss": true, "air": "", "label": "ONDA FINAL! LORDE SOMBRIO DAS GALÁXIAS DETECTADO!", "spawns": ["trooper", "heavy", "bounty", "droid", "overlord", "heavy", "trooper", "bounty"]},
]

# STAGE 2: Combined Arms — Infantry + Ground Vehicles + Helicopters w/ Paratroopers + Bombing Spaceships + Hadouken Comet Ship-Crash!
const STAGE2_WAVES := [
	{"delay": 9.0, "huge": false, "boss": false, "air": "supply_drop", "spawns": ["trooper", "trooper"]},
	{"delay": 14.0, "huge": false, "boss": false, "air": "helicopter", "label": "HELICÓPTERO INIMIGO! PARAQUEDISTAS SALTANDO!", "spawns": ["trooper", "heavy", "droid"]},
	{"delay": 15.0, "huge": false, "boss": false, "air": "ship_comet_crash", "label": "NAVE INIMIGA DETECTADA! COMETA HADOUKEN EM ROTA DE COLISÃO!", "spawns": ["walker", "trooper", "heavy"]},
	{"delay": 15.0, "huge": false, "boss": false, "air": "bomber", "spawns": ["droid", "walker", "bounty", "trooper"]},
	{"delay": 17.0, "huge": true, "boss": false, "air": "helicopter", "label": "GRANDE ONDA COMBINADA — TANQUES E PARAQUEDISTAS!", "spawns": ["tank", "trooper", "heavy", "walker", "droid", "bounty"]},
	{"delay": 16.0, "huge": false, "boss": false, "air": "ship_comet_crash", "label": "CRUZADOR INIMIGO SOBREVOANDO — IMPACTO HADOUKEN IMINENTE!", "spawns": ["walker", "bounty", "droid", "heavy"]},
	{"delay": 16.0, "huge": false, "boss": false, "air": "bomber", "spawns": ["tank", "walker", "droid", "heavy", "bounty"]},
	{"delay": 15.0, "huge": false, "boss": false, "air": "helicopter", "spawns": ["bounty", "tank", "droid", "walker", "trooper"]},
	{"delay": 16.0, "huge": false, "boss": false, "air": "ship_comet_crash", "spawns": ["tank", "walker", "bounty", "droid", "heavy"]},
	{"delay": 18.0, "huge": true, "boss": true, "air": "bomber", "label": "ONDA FINAL FASE 2 — MECH COLOSSO DE ASSALTO + FROTA AÉREA!", "spawns": ["walker", "tank", "bounty", "mech_boss", "droid", "heavy", "walker"]},
]


# STAGE 3: Orbital Ocean Aquatic Outpost (Land + 2 Glowing Water Canals + Amphibious Beasts + Ice Crystal Warships!)
const STAGE3_WAVES := [
	{"delay": 9.0, "huge": false, "boss": false, "air": "supply_drop", "spawns": ["aqua_raider", "trooper"]},
	{"delay": 14.0, "huge": false, "boss": false, "air": "helicopter", "label": "INVASÃO ANFÍBIA — PARAQUEDISTAS & CAÇADORES ABISSAIS!", "spawns": ["aqua_raider", "heavy", "aqua_armored"]},
	{"delay": 15.0, "huge": false, "boss": false, "air": "ship_ice_crash", "label": "NAVE DE CRISTAL ORBITAL! COMETA HADOUKEN EM ROTA!", "spawns": ["aqua_armored", "walker", "aqua_raider"]},
	{"delay": 15.0, "huge": false, "boss": false, "air": "bomber", "spawns": ["droid", "aqua_armored", "bounty", "aqua_raider"]},
	{"delay": 17.0, "huge": true, "boss": false, "air": "helicopter", "label": "GRANDE ONDA OCEÂNICA — MONSTROS MARINHOS & BLINDADOS!", "spawns": ["tank", "aqua_armored", "aqua_raider", "walker", "heavy", "aqua_raider"]},
	{"delay": 16.0, "huge": false, "boss": false, "air": "ship_ice_crash", "spawns": ["aqua_armored", "bounty", "droid", "tank"]},
	{"delay": 15.0, "huge": false, "boss": false, "air": "bomber", "spawns": ["aqua_raider", "tank", "aqua_armored", "walker", "bounty"]},
	{"delay": 15.0, "huge": false, "boss": false, "air": "helicopter", "spawns": ["tank", "aqua_armored", "droid", "aqua_raider", "heavy"]},
	{"delay": 16.0, "huge": false, "boss": false, "air": "ship_ice_crash", "spawns": ["tank", "walker", "aqua_armored", "bounty", "aqua_raider"]},
	{"delay": 18.0, "huge": true, "boss": true, "air": "ship_ice_crash", "label": "ONDA FINAL FASE 3 — LEVIATÃ CRUSTÁCEO SUPREMO!", "spawns": ["aqua_armored", "tank", "aqua_boss", "walker", "aqua_raider", "bounty"]},
]


# STAGE 4: Mustafar Volcanic Forge (2 Glowing Lava Rifts + Meteor Showers + Magma Bomber + Obsidian Forge Lord!)
const STAGE4_WAVES := [
	{"delay": 9.0, "huge": false, "boss": false, "air": "supply_drop", "spawns": ["lava_trooper", "trooper"]},
	{"delay": 14.0, "huge": false, "boss": false, "air": "helicopter", "label": "FORJA VULCÂNICA — ESCORPIÕES & PARAQUEDISTAS!", "spawns": ["lava_trooper", "heavy", "lava_trooper"]},
	{"delay": 15.0, "huge": false, "boss": false, "air": "ship_magma_crash", "label": "NAVE BOMBARDEIRA DE MAGMA! MÍSSEIS 4K DETECTADOS!", "spawns": ["lava_tank", "lava_trooper", "walker"]},
	{"delay": 15.0, "huge": false, "boss": false, "air": "meteor_shower", "label": "☄ CHUVA DE METEOROS VULCÂNICOS — INTERCEPTE NO AR!", "spawns": ["droid", "lava_trooper", "bounty", "lava_trooper"]},
	{"delay": 17.0, "huge": true, "boss": false, "air": "helicopter", "label": "GRANDE ERUPÇÃO — TANQUES FORJA DE LAVA AVANÇANDO!", "spawns": ["lava_tank", "lava_trooper", "tank", "walker", "lava_trooper", "heavy"]},
	{"delay": 16.0, "huge": false, "boss": false, "air": "ship_magma_crash", "spawns": ["lava_tank", "bounty", "droid", "lava_trooper"]},
	{"delay": 15.0, "huge": false, "boss": false, "air": "meteor_shower", "spawns": ["lava_trooper", "lava_tank", "walker", "bounty", "lava_trooper"]},
	{"delay": 15.0, "huge": false, "boss": false, "air": "helicopter", "spawns": ["lava_tank", "tank", "droid", "lava_trooper", "heavy"]},
	{"delay": 16.0, "huge": false, "boss": false, "air": "ship_magma_crash", "spawns": ["lava_tank", "walker", "bounty", "lava_trooper", "lava_tank"]},
	{"delay": 18.0, "huge": true, "boss": true, "air": "ship_magma_crash", "label": "ONDA FINAL FASE 4 — SENHOR DA FORJA OBSIDIANA!", "spawns": ["lava_tank", "lava_trooper", "lava_boss", "walker", "bounty", "lava_trooper"]},
]


# STAGE 5: Glacial Planet of Hoth (Dynamic Blizzards freezing plants + Pyro 3x3 heat melt + Glacial Walkers + Ice Titan Boss!)
const STAGE5_WAVES := [
	{"delay": 9.0, "huge": false, "boss": false, "air": "supply_drop", "spawns": ["ice_trooper", "trooper"]},
	{"delay": 14.0, "huge": false, "boss": false, "air": "blizzard", "label": "❄ NEVASCA EM HOTH! CLIQUE NA PLANTA CONGELADA OU USE PIRO 4K!", "spawns": ["ice_trooper", "heavy", "ice_trooper"]},
	{"delay": 15.0, "huge": false, "boss": false, "air": "ship_snow_crash", "label": "CRUZADOR GLACIAL DETECTADO! COMETA HADOUKEN EM ROTA!", "spawns": ["ice_walker", "ice_trooper", "droid"]},
	{"delay": 15.0, "huge": false, "boss": false, "air": "helicopter", "spawns": ["ice_trooper", "bounty", "ice_walker", "ice_trooper"]},
	{"delay": 17.0, "huge": true, "boss": false, "air": "blizzard", "label": "GRANDE OFENSIVA GLACIAL — COLOSSOS ARTILHEIROS AVANÇANDO!", "spawns": ["ice_walker", "ice_trooper", "tank", "ice_walker", "bounty", "ice_trooper"]},
	{"delay": 16.0, "huge": false, "boss": false, "air": "ship_snow_crash", "spawns": ["ice_walker", "ice_trooper", "droid", "heavy"]},
	{"delay": 15.0, "huge": false, "boss": false, "air": "blizzard", "spawns": ["ice_trooper", "ice_walker", "bounty", "ice_trooper", "ice_walker"]},
	{"delay": 15.0, "huge": false, "boss": false, "air": "helicopter", "spawns": ["ice_walker", "tank", "ice_trooper", "bounty", "droid"]},
	{"delay": 16.0, "huge": false, "boss": false, "air": "ship_snow_crash", "spawns": ["ice_walker", "ice_walker", "ice_trooper", "bounty", "ice_trooper"]},
	{"delay": 18.0, "huge": true, "boss": true, "air": "blizzard", "label": "ONDA FINAL FASE 5 — TITÃ DE GELO IMPERIAL!", "spawns": ["ice_walker", "ice_trooper", "ice_boss", "ice_walker", "bounty", "ice_trooper"]},
]

# STAGE 6: GRAND FINALE — Interior of the Dark Star (Quantum Portals teleporting enemies + Dreadnought Portal Ship + Dark Star Emperor!)
const STAGE6_WAVES := [
	{"delay": 9.0, "huge": false, "boss": false, "air": "supply_drop", "spawns": ["dark_guard", "bounty"]},
	{"delay": 14.0, "huge": false, "boss": false, "air": "quantum_portal", "label": "🌀 PORTAIS QUÂNTICOS ABERTOS! INVASORES TELETRANSPORTANDO!", "spawns": ["dark_guard", "lava_trooper", "dark_guard"]},
	{"delay": 15.0, "huge": false, "boss": false, "air": "ship_dread_crash", "label": "NAVE-PORTAL QUÂNTICA IMPERIAL DETECTADA!", "spawns": ["quantum_tank", "dark_guard", "ice_trooper"]},
	{"delay": 15.0, "huge": false, "boss": false, "air": "quantum_portal", "spawns": ["dark_guard", "quantum_tank", "bounty", "dark_guard"]},
	{"delay": 17.0, "huge": true, "boss": false, "air": "helicopter", "label": "GRANDE ATAQUE IMPERIAL — FORTALEZAS QUÂNTICAS EM MARCHA!", "spawns": ["quantum_tank", "dark_guard", "lava_tank", "ice_walker", "dark_guard", "bounty"]},
	{"delay": 16.0, "huge": false, "boss": false, "air": "ship_dread_crash", "spawns": ["quantum_tank", "dark_guard", "ice_trooper", "lava_trooper"]},
	{"delay": 15.0, "huge": false, "boss": false, "air": "quantum_portal", "spawns": ["dark_guard", "quantum_tank", "dark_guard", "quantum_tank", "bounty"]},
	{"delay": 15.0, "huge": false, "boss": false, "air": "ship_dread_crash", "spawns": ["quantum_tank", "lava_tank", "dark_guard", "ice_walker", "dark_guard"]},
	{"delay": 16.0, "huge": false, "boss": false, "air": "quantum_portal", "spawns": ["quantum_tank", "quantum_tank", "dark_guard", "bounty", "dark_guard"]},
	{"delay": 19.0, "huge": true, "boss": true, "air": "ship_dread_crash", "label": "⚔ GRANDE FINAL GALÁCTICO — IMPERADOR DA ESTRELA SOMBRIA! ⚔", "spawns": ["quantum_tank", "dark_guard", "emperor_boss", "quantum_tank", "dark_guard", "bounty"]},
]


func _ready() -> void:
	load_save()


func is_water_row(row: int) -> bool:
	return current_stage == 3 and (row in STAGE3_WATER_ROWS)


func is_lava_row(row: int) -> bool:
	return current_stage == 4 and (row in STAGE4_LAVA_ROWS)


func is_ice_row(row: int) -> bool:
	return current_stage == 5 and (row in STAGE5_ICE_ROWS)


func is_quantum_row(row: int) -> bool:
	return current_stage == 6 and (row in STAGE6_QUANTUM_ROWS)


func get_stage_waves() -> Array:
	match current_stage:
		6:
			return STAGE6_WAVES
		5:
			return STAGE5_WAVES
		4:
			return STAGE4_WAVES
		3:
			return STAGE3_WAVES
		2:
			return STAGE2_WAVES
		_:
			return STAGE1_WAVES


func get_max_food_slots() -> int:
	return 3 + int(upgrades.get("cosmic_belt", 0))


func get_cd_mult() -> float:
	return maxf(0.55, 1.0 - 0.12 * float(upgrades.get("fast_cd", 0)))


func get_fusion_id(id_a: String, id_b: String) -> String:
	for fid in FUSIONS.keys():
		var pair: Array = FUSIONS[fid]["pair"]
		if (pair[0] == id_a and pair[1] == id_b) or (pair[0] == id_b and pair[1] == id_a):
			return fid
	return ""


func get_active_mower_id() -> String:
	if custom_mower != "AUTO" and MOWER_MODELS.has(custom_mower):
		return custom_mower
	return "mower_stage%d" % clampi(current_stage, 1, 6)


func get_active_heli_id(seed_idx: int = 0) -> String:
	if custom_heli != "AUTO" and HELI_MODELS.has(custom_heli):
		return custom_heli
	var keys := ["chinook", "tactical", "rescue"]
	return keys[(current_stage + seed_idx) % keys.size()]


func get_active_crash_ship_id(seed_idx: int = 0) -> String:
	if custom_ship != "AUTO" and CRASH_SHIP_MODELS.has(custom_ship):
		return custom_ship
	var keys := ["stealth", "fighter", "bomber"]
	return keys[(current_stage + seed_idx) % keys.size()]


func unlock_achievement(aid: String) -> bool:
	if achievements.get(aid, false) or not ACHIEVEMENT_DEFS.has(aid):
		return false
	achievements[aid] = true
	credits += int(ACHIEVEMENT_DEFS[aid]["reward"])
	save_progress()
	return true


func get_difficulty_mult() -> float:
	match difficulty:
		"VETERANO":
			return 1.25
		"GALACTICO":
			return 1.55
		_:
			return 1.0


func _grid_cfg() -> Dictionary:
	return STAGE_GRIDS.get(current_stage, STAGE_GRIDS[1])


func row_edge_y(r_edge: float) -> float:
	var cfg := _grid_cfg()
	var t := clampf(r_edge / float(ROWS), 0.0, 1.0)
	var k := float(cfg["k"])
	var tp := (t * k) / (1.0 + t * (k - 1.0))
	return lerpf(float(cfg["top_y"]), float(cfg["bot_y"]), tp)


func y_to_x_bounds(y: float) -> Vector2:
	var cfg := _grid_cfg()
	var u := clampf((y - float(cfg["top_y"])) / (float(cfg["bot_y"]) - float(cfg["top_y"])), 0.0, 1.0)
	var xl := lerpf(float(cfg["top_xl"]), float(cfg["bot_xl"]), u)
	var xr := lerpf(float(cfg["top_xr"]), float(cfg["bot_xr"]), u)
	return Vector2(xl, xr)


func row_center_y(row: int) -> float:
	return 0.5 * (row_edge_y(float(row)) + row_edge_y(float(row + 1)))


func row_depth_scale(row: int) -> float:
	return lerpf(0.82, 1.14, (float(row) + 0.5) / float(ROWS))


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
	var cfg := _grid_cfg()
	if pos.y < float(cfg["top_y"]) or pos.y > float(cfg["bot_y"]):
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
	return "M2" if (campaign_stage >= 3 or current_stage >= 3) else "M1"


func load_save() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed = JSON.parse_string(f.get_as_text())
	if typeof(parsed) == TYPE_DICTIONARY:
		best_score = int(parsed.get("best_score", 0))
		credits = int(parsed.get("credits", 120))
		stage1_cleared = bool(parsed.get("stage1_cleared", false))
		stage2_cleared = bool(parsed.get("stage2_cleared", false))
		stage3_cleared = bool(parsed.get("stage3_cleared", false))
		stage4_cleared = bool(parsed.get("stage4_cleared", false))
		stage5_cleared = bool(parsed.get("stage5_cleared", false))
		stage6_cleared = bool(parsed.get("stage6_cleared", false))
		auto_comet = bool(parsed.get("auto_comet", false))
		perf_mode = bool(parsed.get("perf_mode", false))
		vol_bgm = float(parsed.get("vol_bgm", 0.85))
		vol_sfx = float(parsed.get("vol_sfx", 0.90))
		vol_voice = float(parsed.get("vol_voice", 0.95))
		if typeof(parsed.get("upgrades", null)) == TYPE_DICTIONARY:
			for uk in upgrades.keys():
				upgrades[uk] = int(parsed["upgrades"].get(uk, 0))
		if typeof(parsed.get("achievements", null)) == TYPE_DICTIONARY:
			achievements = parsed["achievements"]
		campaign_stage = int(parsed.get("campaign_stage", 1))
		menu_theme_pref = str(parsed.get("menu_theme_pref", "AUTO"))
		difficulty = str(parsed.get("difficulty", "NORMAL"))
		custom_mower = str(parsed.get("custom_mower", "AUTO"))
		custom_heli = str(parsed.get("custom_heli", "AUTO"))
		custom_ship = str(parsed.get("custom_ship", "AUTO"))


func save_progress() -> void:
	var data := {
		"best_score": best_score,
		"credits": credits,
		"stage1_cleared": stage1_cleared,
		"stage2_cleared": stage2_cleared,
		"stage3_cleared": stage3_cleared,
		"stage4_cleared": stage4_cleared,
		"stage5_cleared": stage5_cleared,
		"stage6_cleared": stage6_cleared,
		"auto_comet": auto_comet,
		"perf_mode": perf_mode,
		"vol_bgm": vol_bgm,
		"vol_sfx": vol_sfx,
		"vol_voice": vol_voice,
		"upgrades": upgrades,
		"achievements": achievements,
		"campaign_stage": campaign_stage,
		"menu_theme_pref": menu_theme_pref,
		"difficulty": difficulty,
		"custom_mower": custom_mower,
		"custom_heli": custom_heli,
		"custom_ship": custom_ship,
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data, "\t"))
