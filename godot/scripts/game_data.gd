extends Node

const GAME_TITLE := "Plantas vs. Alienígenas: Guerra das Galáxias"
const STUDIO_NAME := "Dimgames®"
const SAVE_PATH := "user://pva_guerra_galaxias_save.json"

const ROWS := 5
const COLS := 9
const TOTAL_STAGES := 54 # 9 Refúgios × 6 Fases cada!

# 9 Capítulos / Refúgios do Planeta (6 Fases cada = 54 Fases!)
# Refúgio 1 (Fases 1-6): Ataque Direita -> Esquerda (Casa à Esquerda)
# Refúgios 2-9 (Fases 7-54): Ataque ESQUERDA -> DIREITA (Instalação/Refúgio à Direita!)
const REFUGES := [
	{
		"id": 1, "name": "REFÚGIO 1 — CASA NO DESERTO & GALÁXIA", "short": "1. DESERTO",
		"stages": [1, 2, 3, 4, 5, 6], "dir": -1, "accent": Color(0.98, 0.78, 0.28),
		"desc": "Defesa clássica da Casa (Dir ◀ Esq) — Sóis Gêmeos, Tempestade, Oceano, Mustafar, Hoth e Estrela Sombria."
	},
	{
		"id": 2, "name": "REFÚGIO 2 — PÉ DA MONTANHA (ENTRADA)", "short": "2. MONTANHA",
		"stages": [7, 8, 9, 10, 11, 12], "dir": 1, "accent": Color(0.92, 0.68, 0.36),
		"desc": "AÇÃO ESQ ▶ DIR! Inimigos avançam da esquerda tentando invadir a comporta da instalação na montanha!"
	},
	{
		"id": 3, "name": "REFÚGIO 3 — INTERIOR DA MONTANHA (LAVAS)", "short": "3. LAVAS",
		"stages": [13, 14, 15, 16, 17, 18], "dir": 1, "accent": Color(1.0, 0.42, 0.14),
		"desc": "AÇÃO ESQ ▶ DIR! Dentro da montanha sobre rios de magma, meteoros e ondas vulcânicas incandescentes!"
	},
	{
		"id": 4, "name": "REFÚGIO 4 — CENTRO DA TERRA ALAGADO", "short": "4. ALAGADO",
		"stages": [19, 20, 21, 22, 23, 24], "dir": 1, "accent": Color(0.18, 0.94, 0.96),
		"desc": "AÇÃO ESQ ▶ DIR! Caverna subterrânea alagada no centro do planeta — bônus máximo para Aqua 4K!"
	},
	{
		"id": 5, "name": "REFÚGIO 5 — ABISMO SUBMERSO (100% SUBAQUÁTICO)", "short": "5. SUBMERSO",
		"stages": [25, 26, 27, 28, 29, 30], "dir": 1, "accent": Color(0.12, 0.86, 1.0),
		"desc": "AÇÃO ESQ ▶ DIR 100% EMBAIXO D'ÁGUA! Peixes, arraias, roupa de mergulho, mergulhadores com arpão e submarinos!"
	},
	{
		"id": 6, "name": "REFÚGIO 6 — SETOR GLACIAL (DIA & NOITE)", "short": "6. GLACIAL",
		"stages": [31, 32, 33, 34, 35, 36], "dir": 1, "accent": Color(0.55, 0.90, 1.0),
		"desc": "AÇÃO ESQ ▶ DIR! Fases 31–33 no Dia Congelado e 34–36 na Noite Congelada sob Aurora Boreal!"
	},
	{
		"id": 7, "name": "REFÚGIO 7 — SETOR NOTURNO (SÓ À NOITE)", "short": "7. NOTURNO",
		"stages": [37, 38, 39, 40, 41, 42], "dir": 1, "accent": Color(0.62, 0.54, 1.0),
		"desc": "AÇÃO ESQ ▶ DIR! 6 Fases 100% noturnas sob holofotes e névoa lunar — Super Girassóis são vitais!"
	},
	{
		"id": 8, "name": "REFÚGIO 8 — INSTALAÇÃO ABANDONADA ERMA", "short": "8. ERMO",
		"stages": [43, 44, 45, 46, 47, 48], "dir": 1, "accent": Color(0.86, 0.72, 0.48),
		"desc": "AÇÃO ESQ ▶ DIR! Complexo abandonado em lugar ermo cercado por frotas aéreas, tanques e paraquedistas!"
	},
	{
		"id": 9, "name": "REFÚGIO 9 — FORTALEZA TECNOLÓGICA (FINAL)", "short": "9. FORTALEZA",
		"stages": [49, 50, 51, 52, 53, 54], "dir": 1, "accent": Color(0.32, 0.96, 1.0),
		"desc": "AÇÃO ESQ ▶ DIR! GRANDE FINAL na Fortaleza Tecnológica Suprema do Planeta — Portais e Batalha Final!"
	},
]

# 15 Cenários jogáveis (usados na Campanha 54 Fases, Modo Infinito e Boss Rush!)
# farmer_foot = ponto EXATO no chão/piso sólido onde as botas do Fazendeiro encostam (ZERO flutuação!)
const ARENAS := {
	"desert": {"name": "Deserto dos Sóis Gêmeos", "bg": "res://assets/backgrounds/stage1_arena_4k.png", "dir": -1, "bgm": "bgm_stage1", "mower": "mower_stage1", "hazard": "none", "night": false, "farmer_foot": Vector2(210.0, 622.0), "farmer_scale": 0.27, "farmer_flip": false, "grid": {"top_y": 488.0, "bot_y": 979.0, "top_xl": 511.0, "top_xr": 1413.0, "bot_xl": 178.0, "bot_xr": 1743.0, "k": 0.68}},
	"storm": {"name": "Metrópole Tempestade Orbital", "bg": "res://assets/backgrounds/stage2_arena_4k.png", "dir": -1, "bgm": "bgm_stage2", "mower": "mower_stage2", "hazard": "air", "night": false, "farmer_foot": Vector2(270.0, 650.0), "farmer_scale": 0.28, "farmer_flip": false, "grid": {"top_y": 587.0, "bot_y": 979.0, "top_xl": 587.0, "top_xr": 1328.0, "bot_xl": 306.0, "bot_xr": 1610.0, "k": 0.72}},
	"ocean": {"name": "Base Oceânica Orbital", "bg": "res://assets/backgrounds/stage3_arena_4k.png", "dir": -1, "bgm": "bgm_stage3", "mower": "mower_stage3", "hazard": "water", "night": false, "farmer_foot": Vector2(270.0, 650.0), "farmer_scale": 0.28, "farmer_flip": false, "grid": {"top_y": 587.0, "bot_y": 979.0, "top_xl": 587.0, "top_xr": 1328.0, "bot_xl": 306.0, "bot_xr": 1610.0, "k": 0.72}},
	"mustafar": {"name": "Forja Vulcânica Mustafar", "bg": "res://assets/backgrounds/stage4_arena_4k.png", "dir": -1, "bgm": "bgm_stage4", "mower": "mower_stage4", "hazard": "lava", "night": false, "farmer_foot": Vector2(270.0, 650.0), "farmer_scale": 0.28, "farmer_flip": false, "grid": {"top_y": 587.0, "bot_y": 979.0, "top_xl": 587.0, "top_xr": 1328.0, "bot_xl": 306.0, "bot_xr": 1610.0, "k": 0.72}},
	"hoth": {"name": "Planeta Glacial de Hoth", "bg": "res://assets/backgrounds/stage5_arena_4k.png", "dir": -1, "bgm": "bgm_stage5", "mower": "mower_stage5", "hazard": "ice", "night": false, "farmer_foot": Vector2(270.0, 650.0), "farmer_scale": 0.28, "farmer_flip": false, "grid": {"top_y": 587.0, "bot_y": 979.0, "top_xl": 587.0, "top_xr": 1328.0, "bot_xl": 306.0, "bot_xr": 1610.0, "k": 0.72}},
	"darkstar": {"name": "Interior da Estrela Sombria", "bg": "res://assets/backgrounds/stage6_arena_4k.png", "dir": -1, "bgm": "bgm_stage6", "mower": "mower_stage6", "hazard": "quantum", "night": true, "farmer_foot": Vector2(270.0, 650.0), "farmer_scale": 0.28, "farmer_flip": false, "grid": {"top_y": 587.0, "bot_y": 979.0, "top_xl": 587.0, "top_xr": 1328.0, "bot_xl": 306.0, "bot_xr": 1610.0, "k": 0.72}},
	"mountain_gate": {"name": "Pé da Montanha (Entrada)", "bg": "res://assets/backgrounds/refuge2_mountain_gate.jpg", "dir": 1, "bgm": "bgm_stage2", "mower": "mower_stage7", "hazard": "air", "night": false, "farmer_foot": Vector2(1720.0, 815.0), "farmer_scale": 0.28, "farmer_flip": true, "grid": {"top_y": 580.0, "bot_y": 910.0, "top_xl": 480.0, "top_xr": 1360.0, "bot_xl": 240.0, "bot_xr": 1590.0, "k": 0.72}},
	"mountain_lava": {"name": "Caverna de Lavas (Montanha)", "bg": "res://assets/backgrounds/refuge3_mountain_lava.jpg", "dir": 1, "bgm": "bgm_stage4", "mower": "mower_stage4", "hazard": "lava", "night": false, "farmer_foot": Vector2(1690.0, 710.0), "farmer_scale": 0.26, "farmer_flip": true, "grid": {"top_y": 478.0, "bot_y": 830.0, "top_xl": 510.0, "top_xr": 1375.0, "bot_xl": 335.0, "bot_xr": 1605.0, "k": 0.74}},
	"submerged_core": {"name": "Centro da Terra Alagado", "bg": "res://assets/backgrounds/refuge4_submerged_core.jpg", "dir": 1, "bgm": "bgm_stage3", "mower": "mower_stage8", "hazard": "water", "night": false, "farmer_foot": Vector2(1650.0, 675.0), "farmer_scale": 0.26, "farmer_flip": true, "grid": {"top_y": 505.0, "bot_y": 850.0, "top_xl": 495.0, "top_xr": 1395.0, "bot_xl": 295.0, "bot_xr": 1615.0, "k": 0.74}},
	"deep_abyss": {"name": "Abismo Submerso (100% Subaquático)", "bg": "res://assets/backgrounds/refuge5_deep_abyss.jpg", "dir": 1, "bgm": "bgm_stage3", "mower": "mower_stage13", "hazard": "underwater", "night": false, "farmer_diver": true, "farmer_foot": Vector2(1665.0, 695.0), "farmer_scale": 0.30, "farmer_flip": false, "grid": {"top_y": 412.0, "bot_y": 890.0, "top_xl": 468.0, "top_xr": 1418.0, "bot_xl": 345.0, "bot_xr": 1562.0, "k": 0.78}},
	"frozen_day": {"name": "Refúgio Glacial (Dia)", "bg": "res://assets/backgrounds/refuge5_frozen_day.jpg", "dir": 1, "bgm": "bgm_stage5", "mower": "mower_stage12", "hazard": "ice", "night": false, "farmer_foot": Vector2(1605.0, 645.0), "farmer_scale": 0.25, "farmer_flip": true, "grid": {"top_y": 500.0, "bot_y": 870.0, "top_xl": 555.0, "top_xr": 1355.0, "bot_xl": 325.0, "bot_xr": 1565.0, "k": 0.72}},
	"frozen_night": {"name": "Refúgio Glacial (Noite Aurora)", "bg": "res://assets/backgrounds/refuge5_frozen_night.jpg", "dir": 1, "bgm": "bgm_stage5", "mower": "mower_stage12", "hazard": "ice", "night": true, "farmer_foot": Vector2(1590.0, 640.0), "farmer_scale": 0.25, "farmer_flip": true, "grid": {"top_y": 550.0, "bot_y": 945.0, "top_xl": 420.0, "top_xr": 1275.0, "bot_xl": 345.0, "bot_xr": 1615.0, "k": 0.74}},
	"night_frontier": {"name": "Setor Noturno (Só à Noite)", "bg": "res://assets/backgrounds/refuge6_night_frontier.jpg", "dir": 1, "bgm": "bgm_stage6", "mower": "mower_stage9", "hazard": "night", "night": true, "farmer_foot": Vector2(1570.0, 615.0), "farmer_scale": 0.25, "farmer_flip": true, "grid": {"top_y": 460.0, "bot_y": 925.0, "top_xl": 420.0, "top_xr": 1255.0, "bot_xl": 275.0, "bot_xr": 1590.0, "k": 0.74}},
	"abandoned_outpost": {"name": "Instalação Abandonada Erma", "bg": "res://assets/backgrounds/refuge7_abandoned_outpost.jpg", "dir": 1, "bgm": "bgm_stage2", "mower": "mower_stage11", "hazard": "air", "night": false, "farmer_foot": Vector2(1690.0, 825.0), "farmer_scale": 0.28, "farmer_flip": true, "grid": {"top_y": 535.0, "bot_y": 920.0, "top_xl": 465.0, "top_xr": 1365.0, "bot_xl": 270.0, "bot_xr": 1605.0, "k": 0.72}},
	"tech_fortress": {"name": "Fortaleza Tecnológica Suprema", "bg": "res://assets/backgrounds/refuge8_tech_fortress.jpg", "dir": 1, "bgm": "bgm_stage6", "mower": "mower_stage10", "hazard": "quantum", "night": true, "farmer_foot": Vector2(1705.0, 835.0), "farmer_scale": 0.28, "farmer_flip": true, "grid": {"top_y": 525.0, "bot_y": 915.0, "top_xl": 470.0, "top_xr": 1365.0, "bot_xl": 275.0, "bot_xr": 1605.0, "k": 0.73}},
}

const ARENA_ORDER := [
	"desert", "storm", "ocean", "mustafar", "hoth", "darkstar",
	"mountain_gate", "mountain_lava", "submerged_core", "deep_abyss",
	"frozen_day", "frozen_night", "night_frontier", "abandoned_outpost", "tech_fortress"
]

const STAGE3_WATER_ROWS := [1, 3]
const STAGE4_LAVA_ROWS := [1, 3]
const STAGE5_ICE_ROWS := [1, 3]
const STAGE6_QUANTUM_ROWS := [1, 3]

var current_stage: int = 1 # 1..48 Full Galactic Campaign!
var difficulty: String = "NORMAL" # NORMAL, VETERANO, GALACTICO
var best_score: int = 0
var credits: int = 120 # Galactic Credits for Permanent Shop Upgrades!
var stages_cleared: Dictionary = {} # "1": true .. "48": true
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
	"super_mowers": 0, # Laser Hover-Drones + 50% score/credit bonus (max 1)
	"fusion_core": 0, # +18% damage on Double & Triple Fusions (max 3)
	"boss_bounty": 0, # +40% credits from Bosses & Boss Rush (max 2)
}
var achievements: Dictionary = {}
var campaign_stage: int = 1
var menu_theme_pref: String = "AUTO" # AUTO, M1, M2
var game_mode: String = "ADVENTURE" # ADVENTURE, ENDLESS, BOSS_RUSH
var selected_endless_arena: String = "mountain_gate"
var endless_records: Array = [] # Top 5 local ranking: [{"wave": 12, "score": 9800, "arena": "tech_fortress", "diff": "NORMAL"}]
var boss_rush_best_kills: int = 0
var boss_rush_clears: int = 0
var muted: bool = false
# Garage / Model Catalog Custom Selections ("AUTO" = refuge-themed automatic model!)
var custom_mower: String = "AUTO"
var custom_heli: String = "AUTO"
var custom_ship: String = "AUTO"

const MOWER_MODELS := {
	"mower_stage1": {"name": "Cápsula Dourada", "tex": "res://assets/sprites/mowers/mower_stage1.png", "norm": "res://assets/sprites/mowers/mower_stage1_n.png", "rim": Color(1.0, 0.84, 0.32, 0.85)},
	"mower_stage2": {"name": "Hover-Cruiser Prata", "tex": "res://assets/sprites/mowers/mower_stage2.png", "norm": "res://assets/sprites/mowers/mower_stage2_n.png", "rim": Color(0.42, 0.92, 1.0, 0.85)},
	"mower_stage3": {"name": "Torpedo Oceânico", "tex": "res://assets/sprites/mowers/mower_stage3.png", "norm": "res://assets/sprites/mowers/mower_stage3_n.png", "rim": Color(0.22, 0.98, 0.94, 0.88)},
	"mower_stage4": {"name": "Interceptor Vulcânico", "tex": "res://assets/sprites/mowers/mower_stage4.png", "norm": "res://assets/sprites/mowers/mower_stage4_n.png", "rim": Color(1.0, 0.45, 0.14, 0.90)},
	"mower_stage5": {"name": "Snowspeeder Glacial", "tex": "res://assets/sprites/mowers/mower_stage5.png", "norm": "res://assets/sprites/mowers/mower_stage5_n.png", "rim": Color(0.68, 0.95, 1.0, 0.90)},
	"mower_stage6": {"name": "Interceptor Quântico", "tex": "res://assets/sprites/mowers/mower_stage6.png", "norm": "res://assets/sprites/mowers/mower_stage6_n.png", "rim": Color(0.95, 0.32, 1.0, 0.92)},
	"mower_stage7": {"name": "Perfuratriz Crono", "tex": "res://assets/sprites/mowers/mower_stage7.png", "norm": "res://assets/sprites/mowers/mower_stage7_n.png", "rim": Color(1.0, 0.62, 0.18, 0.92)},
	"mower_stage8": {"name": "Sub-Interceptor Abissal", "tex": "res://assets/sprites/mowers/mower_stage8.png", "norm": "res://assets/sprites/mowers/mower_stage8_n.png", "rim": Color(0.32, 0.98, 0.72, 0.90)},
	"mower_stage9": {"name": "Stealth Noturno Neon", "tex": "res://assets/sprites/mowers/mower_stage9.png", "norm": "res://assets/sprites/mowers/mower_stage9_n.png", "rim": Color(0.24, 1.0, 0.42, 0.92)},
	"mower_stage10": {"name": "Guardião Ômega Tech", "tex": "res://assets/sprites/mowers/mower_stage10.png", "norm": "res://assets/sprites/mowers/mower_stage10_n.png", "rim": Color(1.0, 0.88, 0.48, 0.95)},
	"mower_stage11": {"name": "Hover-Valkyrie Cyber", "tex": "res://assets/sprites/mowers/mower_stage11.png", "norm": "res://assets/sprites/mowers/mower_stage11_n.png", "rim": Color(0.32, 0.92, 1.0, 0.94)},
	"mower_stage12": {"name": "Explorer Ártico Polar", "tex": "res://assets/sprites/mowers/mower_stage12.png", "norm": "res://assets/sprites/mowers/mower_stage12_n.png", "rim": Color(0.76, 0.96, 1.0, 0.92)},
	"mower_stage13": {"name": "Submarino Torpedo Abissal", "tex": "res://assets/sprites/mowers/mower_stage13.png", "norm": "res://assets/sprites/mowers/mower_stage13_n.png", "rim": Color(1.0, 0.56, 0.16, 0.95)},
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

# 6 Drag-and-Drop Double Fusions (Plant A + Plant B)
const FUSIONS := {
	"fusion_sol_pyro": {
		"pair": ["solaris", "pyro"],
		"name": "FUSÃO SOLAR-MAGMA 4K",
		"tex": "res://assets/sprites/fusions/fusion_sol_pyro.png",
		"norm": "res://assets/sprites/fusions/fusion_sol_pyro_n.png",
		"hp": 1150.0, "role": "fusion_sun_shooter", "proj_type": "magma",
		"damage": 72.0, "interval": 1.35, "sun_interval": 8.5,
		"accent": Color(1.0, 0.62, 0.16),
		"desc": "Gera Cometas Azuis + dispara bolas de magma explosivas!"
	},
	"fusion_crio_pred": {
		"pair": ["crioflor", "carnivora"],
		"name": "FUSÃO CRIO-ABISSAL 4K",
		"tex": "res://assets/sprites/fusions/fusion_crio_pred.png",
		"norm": "res://assets/sprites/fusions/fusion_crio_pred_n.png",
		"hp": 1400.0, "role": "fusion_crio_shooter", "proj_type": "ice",
		"damage": 64.0, "interval": 1.25, "shots": 2,
		"accent": Color(0.55, 0.42, 1.0),
		"desc": "Rajada criogênica dupla + devora inimigos próximos!"
	},
	"fusion_bio_nova": {
		"pair": ["disparadora", "cereja_nova"],
		"name": "FUSÃO BIO-SUPERNOVA 4K",
		"tex": "res://assets/sprites/fusions/fusion_bio_nova.png",
		"norm": "res://assets/sprites/fusions/fusion_bio_nova_n.png",
		"hp": 1050.0, "role": "shooter", "proj_type": "magma",
		"damage": 88.0, "interval": 1.30, "shots": 2, "aa": true,
		"accent": Color(1.0, 0.34, 0.22),
		"desc": "Dispara sementes explosivas de Supernova (Terra + Ar)!"
	},
	"fusion_wall_aa": {
		"pair": ["muralha", "serpente"],
		"name": "FUSÃO MURALHA-CÓSMICA 4K",
		"tex": "res://assets/sprites/fusions/fusion_wall_aa.png",
		"norm": "res://assets/sprites/fusions/fusion_wall_aa_n.png",
		"hp": 6800.0, "role": "antiair", "proj_type": "plasma",
		"damage": 68.0, "interval": 1.20, "shots": 2, "aa": true, "thorns": 95.0,
		"accent": Color(0.75, 0.45, 1.0),
		"desc": "Barreira 6800 HP com espinhos + laser antiaéreo duplo!"
	},
	"fusion_aqua_crio": {
		"pair": ["aqua", "crioflor"],
		"name": "FUSÃO SANTUÁRIO GLACIAL 4K",
		"tex": "res://assets/sprites/fusions/fusion_aqua_crio.png",
		"norm": "res://assets/sprites/fusions/fusion_aqua_crio_n.png",
		"hp": 1500.0, "role": "shooter", "proj_type": "ice",
		"damage": 62.0, "interval": 1.20, "shots": 3, "aa": true, "aquatic": true,
		"accent": Color(0.24, 0.96, 1.0),
		"desc": "Rajada tripla criogênica antiaérea + bônus máximo na água!"
	},
	"fusion_pyro_bio": {
		"pair": ["pyro", "disparadora"],
		"name": "FUSÃO FÊNIX BOTÂNICA 4K",
		"tex": "res://assets/sprites/fusions/fusion_pyro_bio.png",
		"norm": "res://assets/sprites/fusions/fusion_pyro_bio_n.png",
		"hp": 1250.0, "role": "shooter", "proj_type": "magma",
		"damage": 76.0, "interval": 1.18, "shots": 3, "aa": true, "pyro": true,
		"accent": Color(1.0, 0.46, 0.12),
		"desc": "Rajada tripla incendiária antiaérea + aquece plantas 3×3!"
	},
}

# 4 NEW TRIPLE SUPREME FUSIONS (Drag a 3rd Plant onto an existing Double Fusion!)
const TRIPLE_FUSIONS := {
	"triple_solar_inferno": {
		"recipes": [["fusion_sol_pyro", "disparadora"], ["fusion_sol_pyro", "canhao_plasma"], ["fusion_pyro_bio", "solaris"]],
		"recipe_text": "Solar-Magma + Bio-Tiro (ou Canhão 2×)",
		"name": "★ TRIPLA: TITÃ SOLAR-INFERNO 4K",
		"tex": "res://assets/sprites/fusions/triple_solar_inferno.png",
		"norm": "res://assets/sprites/fusions/triple_solar_inferno_n.png",
		"hp": 2600.0, "role": "fusion_sun_shooter", "proj_type": "magma",
		"damage": 128.0, "interval": 1.05, "shots": 3, "sun_interval": 6.5, "aa": true, "pyro": true, "triple": true,
		"accent": Color(1.0, 0.84, 0.22),
		"desc": "Gera Cometas Azuis acelerados + 3× rajadas de magma explosivo terra/ar + calor 3×3!"
	},
	"triple_abyssal_storm": {
		"recipes": [["fusion_crio_pred", "aqua"], ["fusion_aqua_crio", "carnivora"], ["fusion_aqua_crio", "serpente"]],
		"recipe_text": "Crio-Abissal + Aqua 4K (ou Santuário + Predadora)",
		"name": "★ TRIPLA: LEVIATÃ CRIO-ABISSAL 4K",
		"tex": "res://assets/sprites/fusions/triple_abyssal_storm.png",
		"norm": "res://assets/sprites/fusions/triple_abyssal_storm_n.png",
		"hp": 3100.0, "role": "fusion_crio_shooter", "proj_type": "ice",
		"damage": 118.0, "interval": 1.00, "shots": 4, "aa": true, "aquatic": true, "triple": true,
		"accent": Color(0.28, 0.98, 1.0),
		"desc": "4× lanças criogênicas terra/ar + devora invasores próximos + bônus extremo na água!"
	},
	"triple_cosmic_aegis": {
		"recipes": [["fusion_wall_aa", "cereja_nova"], ["fusion_wall_aa", "muralha"], ["fusion_bio_nova", "muralha"]],
		"recipe_text": "Muralha-Cósmica + Supernova (ou Muralha)",
		"name": "★ TRIPLA: BASTIÃO GALÁCTICO 4K",
		"tex": "res://assets/sprites/fusions/triple_cosmic_aegis.png",
		"norm": "res://assets/sprites/fusions/triple_cosmic_aegis_n.png",
		"hp": 12500.0, "role": "antiair", "proj_type": "plasma",
		"damage": 124.0, "interval": 0.98, "shots": 3, "aa": true, "thorns": 220.0, "triple": true,
		"accent": Color(0.95, 0.65, 1.0),
		"desc": "Fortaleza viva 12.500 HP com espinhos letais + 3× lasers orbitais antiaéreos!"
	},
	"triple_omega_phoenix": {
		"recipes": [["fusion_pyro_bio", "canhao_plasma"], ["fusion_bio_nova", "pyro"], ["fusion_pyro_bio", "cereja_nova"]],
		"recipe_text": "Fênix Botânica + Canhão 2× (ou Bio-Supernova + Piro)",
		"name": "★ TRIPLA: FÊNIX ÔMEGA 4K",
		"tex": "res://assets/sprites/fusions/triple_omega_phoenix.png",
		"norm": "res://assets/sprites/fusions/triple_omega_phoenix_n.png",
		"hp": 2400.0, "role": "shooter", "proj_type": "magma",
		"damage": 142.0, "interval": 0.95, "shots": 4, "aa": true, "pyro": true, "triple": true,
		"accent": Color(1.0, 0.36, 0.14),
		"desc": "Poder máximo de ataque: 4× projéteis incendiários antiaéreos explosivos + calor 3×3!"
	},
}

const SHOP_ITEMS := [
	{"id": "start_sun", "name": "Bateria Hadouken", "desc": "+50 ⚡ extra no início de toda partida.", "max_lv": 3, "costs": [120, 260, 450], "accent": Color(0.28, 0.92, 1.0)},
	{"id": "fast_cd", "name": "Recarga Turbo", "desc": "Reduz recarga das cartas em 12% por nível.", "max_lv": 3, "costs": [150, 320, 520], "accent": Color(0.45, 0.98, 0.56)},
	{"id": "cosmic_belt", "name": "Cinturão Cósmico", "desc": "+1 slot de Adubo Cósmico e +1 Cápsula inicial!", "max_lv": 2, "costs": [220, 480], "accent": Color(0.95, 0.86, 0.34)},
	{"id": "super_mowers", "name": "Drones Ceifadores 2×", "desc": "Protetores turbo +50% Créditos Galácticos!", "max_lv": 1, "costs": [380], "accent": Color(1.0, 0.52, 0.24)},
	{"id": "fusion_core", "name": "Núcleo de Fusão Tripla", "desc": "+18% dano em TODAS as Fusões Duplas & Triplas!", "max_lv": 3, "costs": [240, 480, 820], "accent": Color(0.88, 0.42, 1.0)},
	{"id": "boss_bounty", "name": "Caçador Boss Rush", "desc": "+40% Créditos 🪙 ao derrotar Chefes e no Boss Rush!", "max_lv": 2, "costs": [280, 560], "accent": Color(1.0, 0.32, 0.38)},
]

const ACHIEVEMENT_DEFS := {
	"first_evo": {"name": "Mestre da Evolução", "desc": "Evolua qualquer defensor até o Nível 3 ★★★.", "reward": 100},
	"first_food": {"name": "Poder Cósmico!", "desc": "Ative o Adubo Cósmico Supremo em uma planta.", "reward": 80},
	"first_triple": {"name": "Alquimista Triplo 4K", "desc": "Crie qualquer Fusão Tripla Suprema no tabuleiro.", "reward": 250},
	"boss_slayer": {"name": "Caçador de Chefes", "desc": "Derrote qualquer Chefe Galáctico.", "reward": 150},
	"boss_rush_king": {"name": "Rei do Boss Rush 4K", "desc": "Derrote todos os 6 Chefes em sequência no Boss Rush!", "reward": 600},
	"endless_10": {"name": "Sobrevivente Infinito", "desc": "Chegue à Onda 10 no Modo Infinito Galáctico.", "reward": 350},
	"refuge_mountain": {"name": "Guardião da Montanha", "desc": "Vença o Refúgio 2 (Entrada da Montanha).", "reward": 300},
	"fortress_savior": {"name": "Salvador do Planeta 54/54", "desc": "Conclua a Fase 54 — Fortaleza Tecnológica Suprema!", "reward": 1000},
}

const GUARDIAN_TIPS := {
	1: "Guardião: \"Bem-vindo ao Posto dos Sóis Gêmeos! Plante Super Girassóis e clique nos Cometas Azuis Hadouken!\"",
	2: "Guardião: \"Refúgio 2 — Pé da Montanha! Atenção: agora os invasores vêm da ESQUERDA para a DIREITA tentando invadir a instalação!\"",
	3: "Guardião: \"Refúgio 3 — Caverna de Lavas! Invasão ESQ ▶ DIR sobre rios de magma. Piro 4K e Fusão Tripla brilham aqui!\"",
	4: "Guardião: \"Refúgio 4 — Centro da Terra Alagado! O Guardião Oceânico (6) e a Fusão Leviatã Crio-Abissal dominam as faixas d'água!\"",
	5: "Guardião: \"REFÚGIO 5 — ABISMO SUBMERSO 100% EMBAIXO D'ÁGUA! Traje de mergulho ativado: mergulhadores com arpão, submarinos e vida marinha!\"",
	6: "Guardião: \"Refúgio 6 — Setor Glacial! Fases 31–33 no Dia Congelado e 34–36 na Noite sob Aurora Boreal. Descongele plantas com cliques ou Piro 4K!\"",
	7: "Guardião: \"Refúgio 7 — Setor Noturno! Poucos cometas caem à noite — monte uma linha forte de Super Girassóis o quanto antes!\"",
	8: "Guardião: \"Refúgio 8 — Instalação Abandonada Erma! Ataques combinados de tanques, helicópteros 4×4 e paraquedistas vindos da esquerda!\"",
	9: "Guardião: \"REFÚGIO 9 — FORTALEZA TECNOLÓGICA SUPREMA! A batalha final pelo planeta: use Fusões Triplas e Adubo Cósmico contra o Imperador!\"",
}

const PLANTS := {
	"solaris": {
		"id": "solaris", "name": "Super Girassol Hadouken", "short": "S. Girassol",
		"cost": 50, "cooldown": 6.5, "hp": 320.0, "role": "sun", "interval": 11.0, "anti_air": false,
		"evolutions": [
			{"name": "Super Girassol Hadouken", "tex": "res://assets/sprites/plants/plant_solaris.png", "norm": "res://assets/sprites/plants/plant_solaris_n.png", "hp_mult": 1.0, "sun_val": 25, "sun_count": 1},
			{"name": "Tri-Solar Hadouken ★2", "tex": "res://assets/sprites/plants/plant_solaris_lv2.png", "norm": "res://assets/sprites/plants/plant_solaris_lv2_n.png", "hp_mult": 1.5, "sun_val": 40, "sun_count": 1},
			{"name": "Árvore Solar Suprema ★3", "tex": "res://assets/sprites/plants/plant_solaris_lv3.png", "norm": "res://assets/sprites/plants/plant_solaris_lv3_n.png", "hp_mult": 2.2, "sun_val": 35, "sun_count": 2},
		],
		"texture": "res://assets/sprites/plants/plant_solaris.png", "normal": "res://assets/sprites/plants/plant_solaris_n.png",
		"accent": Color(0.28, 0.86, 1.0), "desc": "Gera Cometas Hadouken Azuis! Evolui até 3 níveis."
	},
	"disparadora": {
		"id": "disparadora", "name": "Disparadora Galáctica", "short": "Bio-Tiro",
		"cost": 100, "cooldown": 6.0, "hp": 320.0, "role": "shooter", "interval": 1.45, "damage": 24.0, "proj_type": "bio", "anti_air": false,
		"evolutions": [
			{"name": "Disparadora Galáctica", "tex": "res://assets/sprites/plants/plant_disparadora.png", "norm": "res://assets/sprites/plants/plant_disparadora_n.png", "hp_mult": 1.0, "dmg_mult": 1.0, "shots": 1, "aa": false},
			{"name": "Cacto-Canhão Plasma ★2", "tex": "res://assets/sprites/plants/plant_disparadora_lv2.png", "norm": "res://assets/sprites/plants/plant_disparadora_lv2_n.png", "hp_mult": 1.5, "dmg_mult": 1.25, "shots": 2, "aa": false},
			{"name": "Hidra Botânica Tripla ★3", "tex": "res://assets/sprites/plants/plant_disparadora_lv3.png", "norm": "res://assets/sprites/plants/plant_disparadora_lv3_n.png", "hp_mult": 2.3, "dmg_mult": 1.4, "shots": 3, "aa": true},
		],
		"texture": "res://assets/sprites/plants/plant_disparadora.png", "normal": "res://assets/sprites/plants/plant_disparadora_n.png",
		"accent": Color(0.45, 0.96, 0.52), "desc": "Dispara bio-plasma. Evolui para Cacto 2× e Hidra 3× Antiaérea!"
	},
	"muralha": {
		"id": "muralha", "name": "Noz-Asteroide", "short": "Muralha",
		"cost": 50, "cooldown": 15.0, "hp": 3600.0, "role": "wall", "interval": 99.0, "anti_air": false,
		"evolutions": [
			{"name": "Noz-Asteroide", "tex": "res://assets/sprites/plants/plant_muralha.png", "norm": "res://assets/sprites/plants/plant_muralha_n.png", "hp_mult": 1.0, "thorns": 0.0},
			{"name": "Tartaruga Blindada ★2", "tex": "res://assets/sprites/plants/plant_muralha_lv2.png", "norm": "res://assets/sprites/plants/plant_muralha_lv2_n.png", "hp_mult": 1.8, "thorns": 25.0},
			{"name": "Colosso Guardião ★3", "tex": "res://assets/sprites/plants/plant_muralha_lv3.png", "norm": "res://assets/sprites/plants/plant_muralha_lv3_n.png", "hp_mult": 2.8, "thorns": 85.0},
		],
		"texture": "res://assets/sprites/plants/plant_muralha.png", "normal": "res://assets/sprites/plants/plant_muralha_n.png",
		"accent": Color(0.84, 0.66, 0.44), "desc": "Barreira blindada. Evolui para Tartaruga e Colosso com contra-ataque!"
	},
	"crioflor": {
		"id": "crioflor", "name": "Crio-Flor Estelar", "short": "Crio-Flor",
		"cost": 175, "cooldown": 7.0, "hp": 320.0, "role": "shooter", "interval": 1.50, "damage": 24.0, "proj_type": "ice", "anti_air": false,
		"evolutions": [
			{"name": "Crio-Flor Estelar", "tex": "res://assets/sprites/plants/plant_crioflor.png", "norm": "res://assets/sprites/plants/plant_crioflor_n.png", "hp_mult": 1.0, "dmg_mult": 1.0, "shots": 1, "aa": false},
			{"name": "Torre de Cristal ★2", "tex": "res://assets/sprites/plants/plant_crioflor_lv2.png", "norm": "res://assets/sprites/plants/plant_crioflor_lv2_n.png", "hp_mult": 1.6, "dmg_mult": 1.35, "shots": 2, "aa": true},
			{"name": "Obelisco Criogênico ★3", "tex": "res://assets/sprites/plants/plant_crioflor_lv3.png", "norm": "res://assets/sprites/plants/plant_crioflor_lv3_n.png", "hp_mult": 2.4, "dmg_mult": 1.75, "shots": 2, "aa": true},
		],
		"texture": "res://assets/sprites/plants/plant_crioflor.png", "normal": "res://assets/sprites/plants/plant_crioflor_n.png",
		"accent": Color(0.42, 0.88, 1.0), "desc": "Congela tropas e veículos. Nv.2/3 disparam também contra o AR!"
	},
	"serpente": {
		"id": "serpente", "name": "Serpente Cósmica", "short": "Serpente AA",
		"cost": 150, "cooldown": 7.5, "hp": 420.0, "role": "antiair", "interval": 1.35, "damage": 34.0, "proj_type": "plasma", "anti_air": true,
		"evolutions": [
			{"name": "Serpente Cósmica", "tex": "res://assets/sprites/plants/plant_serpente.png", "norm": "res://assets/sprites/plants/plant_serpente_n.png", "hp_mult": 1.0, "dmg_mult": 1.0, "shots": 1, "aa": true},
			{"name": "Serpente Guardiã ★2", "tex": "res://assets/sprites/plants/plant_serpente_lv2.png", "norm": "res://assets/sprites/plants/plant_serpente_lv2_n.png", "hp_mult": 1.7, "dmg_mult": 1.45, "shots": 2, "aa": true},
			{"name": "Leviatã Bioluminescente ★3", "tex": "res://assets/sprites/plants/plant_serpente_lv3.png", "norm": "res://assets/sprites/plants/plant_serpente_lv3_n.png", "hp_mult": 2.6, "dmg_mult": 1.85, "shots": 3, "aa": true},
		],
		"texture": "res://assets/sprites/plants/plant_serpente.png", "normal": "res://assets/sprites/plants/plant_serpente_n.png",
		"accent": Color(0.22, 0.98, 0.88), "desc": "Animal 4K Antiaéreo! Abate Paraquedistas, Bombas, Naves e tropas!"
	},
	"carnivora": {
		"id": "carnivora", "name": "Predadora Cósmica", "short": "Predadora",
		"cost": 150, "cooldown": 8.0, "hp": 400.0, "role": "chomper", "interval": 16.0, "damage": 520.0, "anti_air": false,
		"texture": "res://assets/sprites/plants/plant_carnivora.png", "normal": "res://assets/sprites/plants/plant_carnivora_n.png",
		"accent": Color(0.86, 0.42, 0.96), "desc": "Devora um alienígena inteiro de perto ou causa dano maciço a veículos."
	},
	"cereja_nova": {
		"id": "cereja_nova", "name": "Supernova Dupla", "short": "Supernova",
		"cost": 150, "cooldown": 22.0, "hp": 9999.0, "role": "bomb", "interval": 0.65, "damage": 2000.0, "anti_air": false,
		"texture": "res://assets/sprites/plants/plant_cereja_nova.png", "normal": "res://assets/sprites/plants/plant_cereja_nova_n.png",
		"accent": Color(1.0, 0.36, 0.24), "desc": "Explosão instantânea 3×3 que pulveriza tropas e tanques!"
	},
	"aqua": {
		"id": "aqua", "name": "Guardião Oceânico", "short": "Aqua 4K",
		"cost": 125, "cooldown": 6.5, "hp": 460.0, "role": "shooter", "interval": 1.38, "damage": 30.0, "proj_type": "ice", "anti_air": false, "aquatic": true,
		"evolutions": [
			{"name": "Medusa Bioluminescente", "tex": "res://assets/sprites/plants/plant_aqua.png", "norm": "res://assets/sprites/plants/plant_aqua_n.png", "hp_mult": 1.0, "dmg_mult": 1.0, "shots": 1, "aa": false},
			{"name": "Flor-Plasma Aquática ★2", "tex": "res://assets/sprites/plants/plant_aqua_lv2.png", "norm": "res://assets/sprites/plants/plant_aqua_lv2_n.png", "hp_mult": 1.6, "dmg_mult": 1.4, "shots": 2, "aa": true},
			{"name": "Tartaruga Criogênica ★3", "tex": "res://assets/sprites/plants/plant_aqua_lv3.png", "norm": "res://assets/sprites/plants/plant_aqua_lv3_n.png", "hp_mult": 2.8, "dmg_mult": 1.85, "shots": 3, "aa": true},
		],
		"texture": "res://assets/sprites/plants/plant_aqua.png", "normal": "res://assets/sprites/plants/plant_aqua_n.png",
		"accent": Color(0.18, 0.96, 0.98), "desc": "Defensor Aquático 4K! +35% dano nos canais de água e evolui 3×!"
	},
	"canhao_plasma": {
		"id": "canhao_plasma", "name": "Canhão de Plasma", "short": "Canhão 2×",
		"cost": 200, "cooldown": 7.5, "hp": 380.0, "role": "double_shooter", "interval": 1.45, "damage": 28.0, "proj_type": "plasma", "anti_air": false,
		"texture": "res://assets/sprites/plants/plant_canhao_plasma.png", "normal": "res://assets/sprites/plants/plant_canhao_plasma_n.png",
		"accent": Color(0.32, 0.72, 1.0), "desc": "Rajada dupla de plasma azul de alto impacto contra blindados."
	},
	"pyro": {
		"id": "pyro", "name": "Guardião Piro-Vulcânico", "short": "Piro 4K",
		"cost": 175, "cooldown": 7.0, "hp": 480.0, "role": "shooter", "interval": 1.50, "damage": 42.0, "proj_type": "magma", "anti_air": false, "pyro": true,
		"evolutions": [
			{"name": "Flor de Magma", "tex": "res://assets/sprites/plants/plant_pyro.png", "norm": "res://assets/sprites/plants/plant_pyro_n.png", "hp_mult": 1.0, "dmg_mult": 1.0, "shots": 1, "aa": false},
			{"name": "Canhão-Magma Blindado ★2", "tex": "res://assets/sprites/plants/plant_pyro_lv2.png", "norm": "res://assets/sprites/plants/plant_pyro_lv2_n.png", "hp_mult": 1.7, "dmg_mult": 1.45, "shots": 2, "aa": false},
			{"name": "Tridente Vulcânico ★3", "tex": "res://assets/sprites/plants/plant_pyro_lv3.png", "norm": "res://assets/sprites/plants/plant_pyro_lv3_n.png", "hp_mult": 2.6, "dmg_mult": 1.9, "shots": 3, "aa": true},
		],
		"texture": "res://assets/sprites/plants/plant_pyro.png", "normal": "res://assets/sprites/plants/plant_pyro_n.png",
		"accent": Color(1.0, 0.44, 0.14), "desc": "Defensor Vulcânico 4K! Magma explosivo, +35% dano na lava e 3 evoluções!"
	},
}

const PLANT_ORDER := [
	"solaris", "disparadora", "muralha", "crioflor", "serpente",
	"aqua", "carnivora", "cereja_nova", "canhao_plasma", "pyro",
]

const ALIENS := {
	"trooper": {"id": "trooper", "name": "Soldado Estelar", "hp": 210.0, "speed": 32.0, "dps": 72.0, "score": 100, "scale": 1.02, "boss": false, "vehicle": false, "texture": "res://assets/sprites/aliens/alien_trooper.png", "normal": "res://assets/sprites/aliens/alien_trooper_n.png", "rim": Color(0.95, 0.85, 0.65, 0.65)},
	"heavy": {"id": "heavy", "name": "Soldado de Cerco", "hp": 540.0, "speed": 28.0, "dps": 85.0, "score": 220, "scale": 1.12, "boss": false, "vehicle": false, "texture": "res://assets/sprites/aliens/alien_heavy.png", "normal": "res://assets/sprites/aliens/alien_heavy_n.png", "rim": Color(1.0, 0.56, 0.22, 0.72)},
	"bounty": {"id": "bounty", "name": "Caçador Cromado", "hp": 1050.0, "speed": 27.0, "dps": 98.0, "score": 380, "scale": 1.14, "boss": false, "vehicle": false, "texture": "res://assets/sprites/aliens/alien_bounty.png", "normal": "res://assets/sprites/aliens/alien_bounty_n.png", "rim": Color(0.75, 0.90, 1.0, 0.75)},
	"droid": {"id": "droid", "name": "Dróide Batedor", "hp": 260.0, "speed": 58.0, "dps": 78.0, "score": 200, "scale": 1.05, "boss": false, "vehicle": false, "texture": "res://assets/sprites/aliens/alien_droid.png", "normal": "res://assets/sprites/aliens/alien_droid_n.png", "rim": Color(1.0, 0.78, 0.28, 0.70)},
	"overlord": {"id": "overlord", "name": "Lorde Sombrio das Galáxias", "hp": 2850.0, "speed": 22.0, "dps": 175.0, "score": 1500, "scale": 1.48, "boss": true, "vehicle": false, "texture": "res://assets/sprites/aliens/alien_overlord.png", "normal": "res://assets/sprites/aliens/alien_overlord_n.png", "rim": Color(1.0, 0.16, 0.22, 0.92)},
	"walker": {"id": "walker", "name": "Walker Blindado 4 Pernas", "hp": 960.0, "speed": 25.0, "dps": 125.0, "score": 420, "scale": 1.24, "boss": false, "vehicle": true, "texture": "res://assets/sprites/vehicles/veh_walker.png", "normal": "res://assets/sprites/vehicles/veh_walker_n.png", "rim": Color(1.0, 0.36, 0.24, 0.78)},
	"tank": {"id": "tank", "name": "Tanque Hover-Laser", "hp": 1680.0, "speed": 22.0, "dps": 145.0, "score": 680, "scale": 1.32, "boss": false, "vehicle": true, "texture": "res://assets/sprites/vehicles/veh_tank.png", "normal": "res://assets/sprites/vehicles/veh_tank_n.png", "rim": Color(1.0, 0.28, 0.32, 0.82)},
	"mech_boss": {"id": "mech_boss", "name": "MECH COLOSSO DE ASSALTO", "hp": 4200.0, "speed": 19.0, "dps": 220.0, "score": 2500, "scale": 1.56, "boss": true, "vehicle": true, "texture": "res://assets/sprites/vehicles/veh_mech_boss.png", "normal": "res://assets/sprites/vehicles/veh_mech_boss_n.png", "rim": Color(1.0, 0.22, 0.18, 0.96)},
	"aqua_raider": {"id": "aqua_raider", "name": "Caçador Abissal", "hp": 440.0, "speed": 48.0, "dps": 92.0, "score": 260, "scale": 1.08, "boss": false, "vehicle": false, "aquatic": true, "texture": "res://assets/sprites/aliens/alien_aqua_raider.png", "normal": "res://assets/sprites/aliens/alien_aqua_raider_n.png", "rim": Color(0.22, 0.96, 1.0, 0.80)},
	"aqua_armored": {"id": "aqua_armored", "name": "Trilobita Blindado", "hp": 1150.0, "speed": 26.0, "dps": 118.0, "score": 450, "scale": 1.24, "boss": false, "vehicle": false, "aquatic": true, "texture": "res://assets/sprites/aliens/alien_aqua_armored.png", "normal": "res://assets/sprites/aliens/alien_aqua_armored_n.png", "rim": Color(0.32, 0.88, 1.0, 0.84)},
	"aqua_boss": {"id": "aqua_boss", "name": "LEVIATÃ CRUSTÁCEO SUPREMO", "hp": 5200.0, "speed": 20.0, "dps": 240.0, "score": 3200, "scale": 1.62, "boss": true, "vehicle": false, "aquatic": true, "texture": "res://assets/sprites/aliens/alien_aqua_boss.png", "normal": "res://assets/sprites/aliens/alien_aqua_boss_n.png", "rim": Color(0.24, 0.94, 1.0, 0.96)},
	"lava_trooper": {"id": "lava_trooper", "name": "Escorpião Incinerador", "hp": 620.0, "speed": 46.0, "dps": 108.0, "score": 340, "scale": 1.16, "boss": false, "vehicle": false, "texture": "res://assets/sprites/aliens/alien_lava_trooper.png", "normal": "res://assets/sprites/aliens/alien_lava_trooper_n.png", "rim": Color(1.0, 0.45, 0.14, 0.85)},
	"lava_tank": {"id": "lava_tank", "name": "Tanque Forja de Lava", "hp": 2150.0, "speed": 22.0, "dps": 165.0, "score": 820, "scale": 1.36, "boss": false, "vehicle": true, "texture": "res://assets/sprites/vehicles/veh_lava_tank.png", "normal": "res://assets/sprites/vehicles/veh_lava_tank_n.png", "rim": Color(1.0, 0.36, 0.10, 0.90)},
	"lava_boss": {"id": "lava_boss", "name": "SENHOR DA FORJA OBSIDIANA", "hp": 6600.0, "speed": 18.0, "dps": 265.0, "score": 4500, "scale": 1.72, "boss": true, "vehicle": false, "heat_shield": true, "texture": "res://assets/sprites/aliens/alien_lava_boss.png", "normal": "res://assets/sprites/aliens/alien_lava_boss_n.png", "rim": Color(1.0, 0.32, 0.08, 1.0)},
	"ice_trooper": {"id": "ice_trooper", "name": "Batedor Glacial Blindado", "hp": 760.0, "speed": 42.0, "dps": 115.0, "score": 380, "scale": 1.18, "boss": false, "vehicle": true, "texture": "res://assets/sprites/aliens/alien_ice_trooper.png", "normal": "res://assets/sprites/aliens/alien_ice_trooper_n.png", "rim": Color(0.62, 0.92, 1.0, 0.88)},
	"ice_walker": {"id": "ice_walker", "name": "Colosso Artilheiro Glacial", "hp": 2650.0, "speed": 20.0, "dps": 185.0, "score": 960, "scale": 1.44, "boss": false, "vehicle": true, "texture": "res://assets/sprites/vehicles/veh_ice_walker.png", "normal": "res://assets/sprites/vehicles/veh_ice_walker_n.png", "rim": Color(0.42, 0.88, 1.0, 0.92)},
	"ice_boss": {"id": "ice_boss", "name": "TITÃ DE GELO IMPERIAL", "hp": 7800.0, "speed": 17.0, "dps": 285.0, "score": 5500, "scale": 1.76, "boss": true, "vehicle": false, "frost_aura": true, "texture": "res://assets/sprites/aliens/alien_ice_boss.png", "normal": "res://assets/sprites/aliens/alien_ice_boss_n.png", "rim": Color(0.35, 0.94, 1.0, 1.0)},
	"dark_guard": {"id": "dark_guard", "name": "Aranha-Assalto Sombria", "hp": 920.0, "speed": 48.0, "dps": 130.0, "score": 450, "scale": 1.20, "boss": false, "vehicle": true, "texture": "res://assets/sprites/aliens/alien_dark_guard.png", "normal": "res://assets/sprites/aliens/alien_dark_guard_n.png", "rim": Color(0.96, 0.24, 0.88, 0.90)},
	"quantum_tank": {"id": "quantum_tank", "name": "Fortaleza-Aranha Quântica", "hp": 3200.0, "speed": 21.0, "dps": 210.0, "score": 1200, "scale": 1.48, "boss": false, "vehicle": true, "texture": "res://assets/sprites/vehicles/veh_quantum_tank.png", "normal": "res://assets/sprites/vehicles/veh_quantum_tank_n.png", "rim": Color(1.0, 0.22, 0.78, 0.94)},
	"emperor_boss": {"id": "emperor_boss", "name": "IMPERADOR DA ESTRELA SOMBRIA", "hp": 9800.0, "speed": 17.0, "dps": 310.0, "score": 8000, "scale": 1.82, "boss": true, "vehicle": false, "quantum_boss": true, "texture": "res://assets/sprites/aliens/alien_emperor_boss.png", "normal": "res://assets/sprites/aliens/alien_emperor_boss_n.png", "rim": Color(1.0, 0.16, 0.82, 1.0)},
	# NEW v2.0.0 4x4 ANIMATED SUBTERRANEAN ENEMIES (Emerge right out of the ground mid-board + real walk/gallop + animated fiery fall!)
	"skel_soldier": {"id": "skel_soldier", "name": "Soldado Esqueleto Subterrâneo", "hp": 360.0, "speed": 36.0, "dps": 88.0, "score": 260, "scale": 1.18, "boss": false, "vehicle": false, "sheet_4x4": "res://assets/sprites/undead_sheets/skel_soldier_4x4.png", "emerge_frames": 7, "emerge_mid": true, "texture": "res://assets/sprites/undead_sheets/skel_soldier_4x4.png", "normal": "res://assets/sprites/aliens/alien_trooper_n.png", "rim": Color(0.92, 0.86, 0.65, 0.72)},
	"skel_shield": {"id": "skel_shield", "name": "Guerreiro Esqueleto Blindado", "hp": 980.0, "speed": 30.0, "dps": 115.0, "score": 440, "scale": 1.24, "boss": false, "vehicle": false, "sheet_4x4": "res://assets/sprites/undead_sheets/skel_shield_4x4.png", "emerge_frames": 6, "emerge_mid": true, "texture": "res://assets/sprites/undead_sheets/skel_shield_4x4.png", "normal": "res://assets/sprites/aliens/alien_heavy_n.png", "rim": Color(0.88, 0.78, 0.56, 0.78)},
	"skel_flame_rider": {"id": "skel_flame_rider", "name": "Cavaleiro Esqueleto em Chamas", "hp": 1120.0, "speed": 64.0, "dps": 148.0, "score": 680, "scale": 1.48, "boss": false, "vehicle": false, "sheet_4x4": "res://assets/sprites/undead_sheets/skel_flame_rider_4x4.png", "death_sheet": "res://assets/sprites/undead_sheets/skel_flame_rider_fall_4x4.png", "emerge_frames": 6, "emerge_mid": true, "texture": "res://assets/sprites/undead_sheets/skel_flame_rider_4x4.png", "normal": "res://assets/sprites/aliens/alien_lava_trooper_n.png", "rim": Color(1.0, 0.48, 0.14, 0.95)},
	"skel_magma": {"id": "skel_magma", "name": "Esqueleto de Magma", "hp": 720.0, "speed": 42.0, "dps": 124.0, "score": 420, "scale": 1.24, "boss": false, "vehicle": false, "sheet_4x4": "res://assets/sprites/undead_sheets/skel_magma_4x4.png", "emerge_frames": 6, "emerge_mid": true, "texture": "res://assets/sprites/undead_sheets/skel_magma_4x4.png", "normal": "res://assets/sprites/aliens/alien_lava_trooper_n.png", "rim": Color(1.0, 0.42, 0.10, 0.92)},
	"dino_lava_rex": {"id": "dino_lava_rex", "name": "T-Rex Vulcânico em Chamas", "hp": 2450.0, "speed": 34.0, "dps": 190.0, "score": 1100, "scale": 1.62, "boss": false, "vehicle": false, "sheet_4x4": "res://assets/sprites/undead_sheets/dino_lava_rex_4x4.png", "emerge_frames": 6, "emerge_mid": false, "texture": "res://assets/sprites/undead_sheets/dino_lava_rex_4x4.png", "normal": "res://assets/sprites/aliens/alien_lava_boss_n.png", "rim": Color(1.0, 0.36, 0.08, 0.95)},
	"mammoth_flame": {"id": "mammoth_flame", "name": "Mamute Colosso em Chamas", "hp": 2800.0, "speed": 26.0, "dps": 210.0, "score": 1250, "scale": 1.66, "boss": false, "vehicle": false, "sheet_4x4": "res://assets/sprites/undead_sheets/mammoth_flame_4x4.png", "emerge_frames": 6, "emerge_mid": false, "texture": "res://assets/sprites/undead_sheets/mammoth_flame_4x4.png", "normal": "res://assets/sprites/aliens/alien_lava_boss_n.png", "rim": Color(1.0, 0.42, 0.12, 0.95)},
	"mammoth_skel": {"id": "mammoth_skel", "name": "Mamute Esqueleto Fóssil", "hp": 2350.0, "speed": 28.0, "dps": 185.0, "score": 1050, "scale": 1.62, "boss": false, "vehicle": false, "sheet_4x4": "res://assets/sprites/undead_sheets/mammoth_skel_4x4.png", "emerge_frames": 6, "emerge_mid": true, "texture": "res://assets/sprites/undead_sheets/mammoth_skel_4x4.png", "normal": "res://assets/sprites/aliens/alien_ice_boss_n.png", "rim": Color(0.86, 0.90, 0.96, 0.88)},
	"frozen_walker": {"id": "frozen_walker", "name": "Zumbi Congelado Glacial", "hp": 520.0, "speed": 34.0, "dps": 98.0, "score": 320, "scale": 1.22, "boss": false, "vehicle": false, "sheet_4x4": "res://assets/sprites/undead_sheets/frozen_walker_4x4.png", "emerge_frames": 6, "emerge_mid": true, "texture": "res://assets/sprites/undead_sheets/frozen_walker_4x4.png", "normal": "res://assets/sprites/aliens/alien_ice_trooper_n.png", "rim": Color(0.55, 0.92, 1.0, 0.92)},
	"frozen_block": {"id": "frozen_block", "name": "Zumbi no Bloco de Gelo", "hp": 1450.0, "speed": 26.0, "dps": 122.0, "score": 560, "scale": 1.32, "boss": false, "vehicle": false, "sheet_4x4": "res://assets/sprites/undead_sheets/frozen_block_4x4.png", "emerge_frames": 4, "emerge_mid": true, "texture": "res://assets/sprites/undead_sheets/frozen_block_4x4.png", "normal": "res://assets/sprites/aliens/alien_ice_trooper_n.png", "rim": Color(0.42, 0.88, 1.0, 0.96)},
	"frozen_yeti": {"id": "frozen_yeti", "name": "Colosso Congelado Punho-Gelo", "hp": 2150.0, "speed": 28.0, "dps": 175.0, "score": 880, "scale": 1.50, "boss": false, "vehicle": false, "sheet_4x4": "res://assets/sprites/undead_sheets/frozen_yeti_4x4.png", "emerge_frames": 5, "emerge_mid": true, "texture": "res://assets/sprites/undead_sheets/frozen_yeti_4x4.png", "normal": "res://assets/sprites/aliens/alien_ice_boss_n.png", "rim": Color(0.38, 0.94, 1.0, 0.96)},
	"frozen_skull": {"id": "frozen_skull", "name": "Crânio-Espectro de Gelo", "hp": 640.0, "speed": 62.0, "dps": 115.0, "score": 460, "scale": 1.24, "boss": false, "vehicle": false, "sheet_4x4": "res://assets/sprites/undead_sheets/frozen_skull_4x4.png", "emerge_frames": 5, "emerge_mid": true, "floating": true, "texture": "res://assets/sprites/undead_sheets/frozen_skull_4x4.png", "normal": "res://assets/sprites/aliens/alien_ice_trooper_n.png", "rim": Color(0.35, 0.96, 1.0, 1.0)},
	"frozen_brute": {"id": "frozen_brute", "name": "Gigante Glacial com Clava", "hp": 2300.0, "speed": 25.0, "dps": 195.0, "score": 940, "scale": 1.54, "boss": false, "vehicle": false, "sheet_4x4": "res://assets/sprites/undead_sheets/frozen_brute_4x4.png", "emerge_frames": 5, "emerge_mid": true, "texture": "res://assets/sprites/undead_sheets/frozen_brute_4x4.png", "normal": "res://assets/sprites/aliens/alien_ice_boss_n.png", "rim": Color(0.65, 0.92, 1.0, 0.94)},
	# NEW REFUGE 5 (100% UNDERWATER) DIVERS WITH HARPOONS, AQUATIC VEHICLES & ABYSSAL CREATURES!
	"diver_harpoon": {"id": "diver_harpoon", "name": "Mergulhador Imperial (Arpão)", "hp": 540.0, "speed": 46.0, "dps": 98.0, "score": 340, "scale": 1.24, "boss": false, "vehicle": false, "aquatic": true, "swimmer": true, "ranged_harpoon": true, "harpoon_cd": 3.4, "harpoon_dmg": 55.0, "texture": "res://assets/sprites/aquatic/alien_diver_harpoon.png", "normal": "res://assets/sprites/aquatic/alien_diver_harpoon_n.png", "rim": Color(0.18, 0.96, 1.0, 0.90)},
	"diver_heavy": {"id": "diver_heavy", "name": "Demolidor de Escafandro (Arpão 2×)", "hp": 1680.0, "speed": 27.0, "dps": 148.0, "score": 680, "scale": 1.38, "boss": false, "vehicle": false, "aquatic": true, "ranged_harpoon": true, "harpoon_cd": 2.9, "harpoon_dmg": 88.0, "texture": "res://assets/sprites/aquatic/alien_diver_heavy.png", "normal": "res://assets/sprites/aquatic/alien_diver_heavy_n.png", "rim": Color(1.0, 0.42, 0.24, 0.90)},
	"abyss_kraken": {"id": "abyss_kraken", "name": "Kraken Predador Abissal", "hp": 1240.0, "speed": 56.0, "dps": 135.0, "score": 590, "scale": 1.40, "boss": false, "vehicle": false, "aquatic": true, "swimmer": true, "texture": "res://assets/sprites/aquatic/alien_abyss_kraken.png", "normal": "res://assets/sprites/aquatic/alien_abyss_kraken_n.png", "rim": Color(1.0, 0.34, 0.32, 0.92)},
	"sub_assault": {"id": "sub_assault", "name": "Submarino Stealth de Assalto", "hp": 2250.0, "speed": 31.0, "dps": 172.0, "score": 880, "scale": 1.46, "boss": false, "vehicle": true, "aquatic": true, "swimmer": true, "ranged_harpoon": true, "harpoon_cd": 3.2, "harpoon_dmg": 96.0, "texture": "res://assets/sprites/aquatic/sub_stealth.png", "normal": "res://assets/sprites/aquatic/sub_stealth_n.png", "rim": Color(0.24, 0.94, 1.0, 0.92)},
}

# Classic hand-crafted waves for Refuge 1 (Stages 1..6)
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

const STAGE2_WAVES := [
	{"delay": 9.0, "huge": false, "boss": false, "air": "supply_drop", "spawns": ["trooper", "trooper"]},
	{"delay": 14.0, "huge": false, "boss": false, "air": "helicopter", "label": "HELICÓPTERO INIMIGO! PARAQUEDISTAS SALTANDO!", "spawns": ["trooper", "heavy", "droid"]},
	{"delay": 15.0, "huge": false, "boss": false, "air": "ship_comet_crash", "label": "NAVE INIMIGA DETECTADA! COMETA HADOUKEN EM ROTA!", "spawns": ["walker", "trooper", "heavy"]},
	{"delay": 15.0, "huge": false, "boss": false, "air": "bomber", "spawns": ["droid", "walker", "bounty", "trooper"]},
	{"delay": 17.0, "huge": true, "boss": false, "air": "helicopter", "label": "GRANDE ONDA COMBINADA — TANQUES E PARAQUEDISTAS!", "spawns": ["tank", "trooper", "heavy", "walker", "droid", "bounty"]},
	{"delay": 16.0, "huge": false, "boss": false, "air": "ship_comet_crash", "spawns": ["walker", "bounty", "droid", "heavy"]},
	{"delay": 16.0, "huge": false, "boss": false, "air": "bomber", "spawns": ["tank", "walker", "droid", "heavy", "bounty"]},
	{"delay": 15.0, "huge": false, "boss": false, "air": "helicopter", "spawns": ["bounty", "tank", "droid", "walker", "trooper"]},
	{"delay": 16.0, "huge": false, "boss": false, "air": "ship_comet_crash", "spawns": ["tank", "walker", "bounty", "droid", "heavy"]},
	{"delay": 18.0, "huge": true, "boss": true, "air": "bomber", "label": "ONDA FINAL FASE 2 — MECH COLOSSO DE ASSALTO!", "spawns": ["walker", "tank", "bounty", "mech_boss", "droid", "heavy", "walker"]},
]

const STAGE3_WAVES := [
	{"delay": 9.0, "huge": false, "boss": false, "air": "supply_drop", "spawns": ["aqua_raider", "trooper"]},
	{"delay": 14.0, "huge": false, "boss": false, "air": "helicopter", "label": "INVASÃO ANFÍBIA — PARAQUEDISTAS & CAÇADORES ABISSAIS!", "spawns": ["aqua_raider", "heavy", "aqua_armored"]},
	{"delay": 15.0, "huge": false, "boss": false, "air": "ship_ice_crash", "spawns": ["aqua_armored", "walker", "aqua_raider"]},
	{"delay": 15.0, "huge": false, "boss": false, "air": "bomber", "spawns": ["droid", "aqua_armored", "bounty", "aqua_raider"]},
	{"delay": 17.0, "huge": true, "boss": false, "air": "helicopter", "label": "GRANDE ONDA OCEÂNICA — MONSTROS MARINHOS & BLINDADOS!", "spawns": ["tank", "aqua_armored", "aqua_raider", "walker", "heavy", "aqua_raider"]},
	{"delay": 16.0, "huge": false, "boss": false, "air": "ship_ice_crash", "spawns": ["aqua_armored", "bounty", "droid", "tank"]},
	{"delay": 15.0, "huge": false, "boss": false, "air": "bomber", "spawns": ["aqua_raider", "tank", "aqua_armored", "walker", "bounty"]},
	{"delay": 15.0, "huge": false, "boss": false, "air": "helicopter", "spawns": ["tank", "aqua_armored", "droid", "aqua_raider", "heavy"]},
	{"delay": 16.0, "huge": false, "boss": false, "air": "ship_ice_crash", "spawns": ["tank", "walker", "aqua_armored", "bounty", "aqua_raider"]},
	{"delay": 18.0, "huge": true, "boss": true, "air": "ship_ice_crash", "label": "ONDA FINAL FASE 3 — LEVIATÃ CRUSTÁCEO SUPREMO!", "spawns": ["aqua_armored", "tank", "aqua_boss", "walker", "aqua_raider", "bounty"]},
]

const STAGE4_WAVES := [
	{"delay": 9.0, "huge": false, "boss": false, "air": "supply_drop", "spawns": ["lava_trooper", "trooper"]},
	{"delay": 14.0, "huge": false, "boss": false, "air": "helicopter", "label": "FORJA VULCÂNICA — ESCORPIÕES & PARAQUEDISTAS!", "spawns": ["lava_trooper", "heavy", "lava_trooper"]},
	{"delay": 15.0, "huge": false, "boss": false, "air": "ship_magma_crash", "spawns": ["lava_tank", "lava_trooper", "walker"]},
	{"delay": 15.0, "huge": false, "boss": false, "air": "meteor_shower", "label": "☄ CHUVA DE METEOROS VULCÂNICOS!", "spawns": ["droid", "lava_trooper", "bounty", "lava_trooper"]},
	{"delay": 17.0, "huge": true, "boss": false, "air": "helicopter", "label": "GRANDE ERUPÇÃO — TANQUES FORJA DE LAVA!", "spawns": ["lava_tank", "lava_trooper", "tank", "walker", "lava_trooper", "heavy"]},
	{"delay": 16.0, "huge": false, "boss": false, "air": "ship_magma_crash", "spawns": ["lava_tank", "bounty", "droid", "lava_trooper"]},
	{"delay": 15.0, "huge": false, "boss": false, "air": "meteor_shower", "spawns": ["lava_trooper", "lava_tank", "walker", "bounty", "lava_trooper"]},
	{"delay": 15.0, "huge": false, "boss": false, "air": "helicopter", "spawns": ["lava_tank", "tank", "droid", "lava_trooper", "heavy"]},
	{"delay": 16.0, "huge": false, "boss": false, "air": "ship_magma_crash", "spawns": ["lava_tank", "walker", "bounty", "lava_trooper", "lava_tank"]},
	{"delay": 18.0, "huge": true, "boss": true, "air": "ship_magma_crash", "label": "ONDA FINAL FASE 4 — SENHOR DA FORJA OBSIDIANA!", "spawns": ["lava_tank", "lava_trooper", "lava_boss", "walker", "bounty", "lava_trooper"]},
]

const STAGE5_WAVES := [
	{"delay": 9.0, "huge": false, "boss": false, "air": "supply_drop", "spawns": ["ice_trooper", "trooper"]},
	{"delay": 14.0, "huge": false, "boss": false, "air": "blizzard", "label": "❄ NEVASCA EM HOTH! CLIQUE NA PLANTA CONGELADA OU USE PIRO 4K!", "spawns": ["ice_trooper", "heavy", "ice_trooper"]},
	{"delay": 15.0, "huge": false, "boss": false, "air": "ship_snow_crash", "spawns": ["ice_walker", "ice_trooper", "droid"]},
	{"delay": 15.0, "huge": false, "boss": false, "air": "helicopter", "spawns": ["ice_trooper", "bounty", "ice_walker", "ice_trooper"]},
	{"delay": 17.0, "huge": true, "boss": false, "air": "blizzard", "label": "GRANDE OFENSIVA GLACIAL — COLOSSOS ARTILHEIROS!", "spawns": ["ice_walker", "ice_trooper", "tank", "ice_walker", "bounty", "ice_trooper"]},
	{"delay": 16.0, "huge": false, "boss": false, "air": "ship_snow_crash", "spawns": ["ice_walker", "ice_trooper", "droid", "heavy"]},
	{"delay": 15.0, "huge": false, "boss": false, "air": "blizzard", "spawns": ["ice_trooper", "ice_walker", "bounty", "ice_trooper", "ice_walker"]},
	{"delay": 15.0, "huge": false, "boss": false, "air": "helicopter", "spawns": ["ice_walker", "tank", "ice_trooper", "bounty", "droid"]},
	{"delay": 16.0, "huge": false, "boss": false, "air": "ship_snow_crash", "spawns": ["ice_walker", "ice_walker", "ice_trooper", "bounty", "ice_trooper"]},
	{"delay": 18.0, "huge": true, "boss": true, "air": "blizzard", "label": "ONDA FINAL FASE 5 — TITÃ DE GELO IMPERIAL!", "spawns": ["ice_walker", "ice_trooper", "ice_boss", "ice_walker", "bounty", "ice_trooper"]},
]

const STAGE6_WAVES := [
	{"delay": 9.0, "huge": false, "boss": false, "air": "supply_drop", "spawns": ["dark_guard", "bounty"]},
	{"delay": 14.0, "huge": false, "boss": false, "air": "quantum_portal", "label": "🌀 PORTAIS QUÂNTICOS ABERTOS! INVASORES TELETRANSPORTANDO!", "spawns": ["dark_guard", "lava_trooper", "dark_guard"]},
	{"delay": 15.0, "huge": false, "boss": false, "air": "ship_dread_crash", "spawns": ["quantum_tank", "dark_guard", "ice_trooper"]},
	{"delay": 15.0, "huge": false, "boss": false, "air": "quantum_portal", "spawns": ["dark_guard", "quantum_tank", "bounty", "dark_guard"]},
	{"delay": 17.0, "huge": true, "boss": false, "air": "helicopter", "label": "GRANDE ATAQUE IMPERIAL — FORTALEZAS QUÂNTICAS!", "spawns": ["quantum_tank", "dark_guard", "lava_tank", "ice_walker", "dark_guard", "bounty"]},
	{"delay": 16.0, "huge": false, "boss": false, "air": "ship_dread_crash", "spawns": ["quantum_tank", "dark_guard", "ice_trooper", "lava_trooper"]},
	{"delay": 15.0, "huge": false, "boss": false, "air": "quantum_portal", "spawns": ["dark_guard", "quantum_tank", "dark_guard", "quantum_tank", "bounty"]},
	{"delay": 15.0, "huge": false, "boss": false, "air": "ship_dread_crash", "spawns": ["quantum_tank", "lava_tank", "dark_guard", "ice_walker", "dark_guard"]},
	{"delay": 16.0, "huge": false, "boss": false, "air": "quantum_portal", "spawns": ["quantum_tank", "quantum_tank", "dark_guard", "bounty", "dark_guard"]},
	{"delay": 19.0, "huge": true, "boss": true, "air": "ship_dread_crash", "label": "⚔ GRANDE FINAL CAP. 1 — IMPERADOR DA ESTRELA SOMBRIA! ⚔", "spawns": ["quantum_tank", "dark_guard", "emperor_boss", "quantum_tank", "dark_guard", "bounty"]},
]

# Boss Rush 6 sequential boss waves!
const BOSS_RUSH_WAVES := [
	{"delay": 8.0, "huge": true, "boss": true, "air": "supply_drop", "label": "💀 BOSS RUSH 1/6 — LORDE SOMBRIO DAS GALÁXIAS!", "spawns": ["trooper", "overlord", "heavy", "droid"]},
	{"delay": 14.0, "huge": true, "boss": true, "air": "helicopter", "label": "💀 BOSS RUSH 2/6 — MECH COLOSSO DE ASSALTO!", "spawns": ["walker", "mech_boss", "tank", "bounty"]},
	{"delay": 14.0, "huge": true, "boss": true, "air": "ship_ice_crash", "label": "💀 BOSS RUSH 3/6 — LEVIATÃ CRUSTÁCEO SUPREMO!", "spawns": ["aqua_armored", "aqua_boss", "aqua_raider", "tank"]},
	{"delay": 14.0, "huge": true, "boss": true, "air": "ship_magma_crash", "label": "💀 BOSS RUSH 4/6 — SENHOR DA FORJA OBSIDIANA!", "spawns": ["lava_tank", "lava_boss", "lava_trooper", "walker"]},
	{"delay": 14.0, "huge": true, "boss": true, "air": "blizzard", "label": "💀 BOSS RUSH 5/6 — TITÃ DE GELO IMPERIAL!", "spawns": ["ice_walker", "ice_boss", "ice_trooper", "bounty"]},
	{"delay": 15.0, "huge": true, "boss": true, "air": "ship_dread_crash", "label": "💀 BOSS RUSH FINAL 6/6 — IMPERADOR DA ESTRELA SOMBRIA!", "spawns": ["quantum_tank", "emperor_boss", "dark_guard", "quantum_tank"]},
]


func _ready() -> void:
	load_save()


func get_refuge_for_stage(stg: int = -1) -> int:
	var s := current_stage if stg < 0 else stg
	return clampi(int((s - 1) / 6) + 1, 1, 9)


func get_substage_index(stg: int = -1) -> int:
	var s := current_stage if stg < 0 else stg
	return ((s - 1) % 6) + 1 # 1..6 within its Refuge


func get_arena_id_for_stage(stg: int = -1) -> String:
	if game_mode == "ENDLESS" and stg < 0:
		return selected_endless_arena if ARENAS.has(selected_endless_arena) else "mountain_gate"
	if game_mode == "BOSS_RUSH" and stg < 0:
		return "tech_fortress"
	var s := current_stage if stg < 0 else stg
	match s:
		1: return "desert"
		2: return "storm"
		3: return "ocean"
		4: return "mustafar"
		5: return "hoth"
		6: return "darkstar"
	var ref := get_refuge_for_stage(s)
	var sub := get_substage_index(s)
	match ref:
		2: return "mountain_gate"
		3: return "mountain_lava"
		4: return "submerged_core"
		5: return "deep_abyss"
		6: return "frozen_day" if sub <= 3 else "frozen_night"
		7: return "night_frontier"
		8: return "abandoned_outpost"
		9: return "tech_fortress"
	return "desert"


func get_active_arena() -> Dictionary:
	var aid := get_arena_id_for_stage()
	return ARENAS.get(aid, ARENAS["desert"])


func is_left_to_right() -> bool:
	return int(get_active_arena().get("dir", -1)) > 0


func is_night_arena() -> bool:
	return bool(get_active_arena().get("night", false))


func is_underwater_arena() -> bool:
	return str(get_active_arena().get("hazard", "")) == "underwater"


func get_stage_display_name(stg: int = -1) -> String:
	var s := current_stage if stg < 0 else stg
	if game_mode == "ENDLESS" and stg < 0:
		return "♾ INFINITO — %s" % str(get_active_arena()["name"]).to_upper()
	if game_mode == "BOSS_RUSH" and stg < 0:
		return "💀 BOSS RUSH 4K — 6 CHEFES EM SEQUÊNCIA"
	if s <= 6:
		var names := ["", "SÓIS GÊMEOS", "TEMPESTADE ORBITAL", "BASE OCEÂNICA", "FORJA MUSTAFAR", "PLANETA HOTH", "ESTRELA SOMBRIA"]
		return "FASE %d — %s" % [s, names[s]]
	var ref := get_refuge_for_stage(s)
	var sub := get_substage_index(s)
	var aid := get_arena_id_for_stage(s)
	return "FASE %d (R%d-%d) — %s" % [s, ref, sub, str(ARENAS[aid]["name"]).to_upper()]


func is_stage_cleared(stg: int) -> bool:
	if stages_cleared.get(str(stg), false):
		return true
	match stg:
		1: return stage1_cleared
		2: return stage2_cleared
		3: return stage3_cleared
		4: return stage4_cleared
		5: return stage5_cleared
		6: return stage6_cleared
	return false


func mark_stage_cleared(stg: int) -> void:
	stages_cleared[str(stg)] = true
	match stg:
		1: stage1_cleared = true
		2: stage2_cleared = true
		3: stage3_cleared = true
		4: stage4_cleared = true
		5: stage5_cleared = true
		6: stage6_cleared = true
	if stg >= campaign_stage and stg < TOTAL_STAGES:
		campaign_stage = stg + 1


func get_cleared_count() -> int:
	var c := 0
	for s in range(1, TOTAL_STAGES + 1):
		if is_stage_cleared(s):
			c += 1
	return c


func is_water_row(row: int) -> bool:
	var hz := str(get_active_arena().get("hazard", ""))
	if hz == "underwater":
		return true
	return hz == "water" and (row in STAGE3_WATER_ROWS)


func is_lava_row(row: int) -> bool:
	return str(get_active_arena().get("hazard", "")) == "lava" and (row in STAGE4_LAVA_ROWS)


func is_ice_row(row: int) -> bool:
	return str(get_active_arena().get("hazard", "")) == "ice" and (row in STAGE5_ICE_ROWS)


func is_quantum_row(row: int) -> bool:
	return str(get_active_arena().get("hazard", "")) == "quantum" and (row in STAGE6_QUANTUM_ROWS)


func get_stage_waves() -> Array:
	if game_mode == "BOSS_RUSH":
		return BOSS_RUSH_WAVES
	if game_mode == "ENDLESS":
		return [generate_endless_wave(1)]
	if current_stage <= 6:
		match current_stage:
			6: return STAGE6_WAVES
			5: return STAGE5_WAVES
			4: return STAGE4_WAVES
			3: return STAGE3_WAVES
			2: return STAGE2_WAVES
			_: return STAGE1_WAVES
	# Dynamic curated 6-stage progression for Refuges 2..8 (Stages 7..48)!
	return _build_refuge_stage_waves(current_stage)


func _build_refuge_stage_waves(stg: int) -> Array:
	var ref := get_refuge_for_stage(stg)
	var sub := get_substage_index(stg) # 1..6 (sub 6 has the Refuge Boss!)
	var pool_basic := ["trooper", "heavy", "droid", "bounty"]
	var pool_heavy := ["walker", "tank"]
	var boss_id := "mech_boss"
	var air_main := "helicopter"
	var air_crash := "ship_comet_crash"
	match ref:
		2: # Pé da Montanha (Soldados Esqueletos + Cavaleiro em Chamas brotando do chão!)
			pool_basic = ["skel_soldier", "skel_shield", "trooper", "heavy", "skel_flame_rider"]
			pool_heavy = ["skel_flame_rider", "walker", "mammoth_skel", "tank"]
			boss_id = "mech_boss"
			air_main = "helicopter"; air_crash = "ship_comet_crash"
		3: # Caverna de Lavas (Esqueleto de Magma + Cavaleiro em Chamas + T-Rex & Mamute Flamejante!)
			pool_basic = ["skel_magma", "skel_flame_rider", "lava_trooper", "skel_soldier"]
			pool_heavy = ["dino_lava_rex", "mammoth_flame", "lava_tank"]
			boss_id = "lava_boss"
			air_main = "meteor_shower"; air_crash = "ship_magma_crash"
		4: # Centro da Terra Alagado (mantido exatamente como estava!)
			pool_basic = ["aqua_raider", "aqua_armored", "skel_shield", "bounty"]
			pool_heavy = ["aqua_armored", "tank", "walker"]
			boss_id = "aqua_boss"
			air_main = "helicopter"; air_crash = "ship_ice_crash"
		5: # NOVO REFÚGIO 5 — ABISMO SUBMERSO 100% EMBAIXO D'ÁGUA (Mergulhadores c/ Arpão, Submarinos & Kraken!)
			pool_basic = ["diver_harpoon", "abyss_kraken", "aqua_raider", "diver_heavy"]
			pool_heavy = ["sub_assault", "diver_heavy", "aqua_armored", "abyss_kraken"]
			boss_id = "aqua_boss"
			air_main = "helicopter"; air_crash = "ship_ice_crash"
		6: # Glacial Dia & Noite (Zumbis Congelados + Bloco de Gelo + Crânio-Espectro + Colosso + Gigante!)
			pool_basic = ["frozen_walker", "frozen_block", "frozen_skull", "ice_trooper"]
			pool_heavy = ["frozen_yeti", "frozen_brute", "mammoth_skel", "ice_walker"]
			boss_id = "ice_boss"
			air_main = "blizzard"; air_crash = "ship_snow_crash"
		7: # Setor Noturno (Cavaleiros em Chamas + Crânios-Espectros + Esqueletos Subterrâneos à Noite!)
			pool_basic = ["skel_flame_rider", "frozen_skull", "skel_soldier", "dark_guard", "skel_shield"]
			pool_heavy = ["mammoth_skel", "quantum_tank", "dino_lava_rex"]
			boss_id = "overlord"
			air_main = "helicopter"; air_crash = "ship_dread_crash"
		8: # Instalação Abandonada Erma
			pool_basic = ["skel_soldier", "skel_flame_rider", "bounty", "skel_magma"]
			pool_heavy = ["mammoth_flame", "dino_lava_rex", "lava_tank", "tank"]
			boss_id = "mech_boss"
			air_main = "bomber"; air_crash = "ship_comet_crash"
		9: # Fortaleza Tecnológica Final!
			pool_basic = ["dark_guard", "skel_flame_rider", "skel_magma", "ice_trooper"]
			pool_heavy = ["quantum_tank", "dino_lava_rex", "mammoth_flame", "ice_walker"]
			boss_id = "emperor_boss"
			air_main = "quantum_portal"; air_crash = "ship_dread_crash"

	var waves: Array = []
	var wave_count := 7 + mini(sub, 3) # 8 to 10 waves per stage
	for wi in range(wave_count):
		var is_last := (wi == wave_count - 1)
		var is_mid := (wi == int(wave_count / 2))
		var is_boss := is_last and (sub == 6 or sub == 3)
		var cnt := 2 + int(wi / 2) + int((sub - 1) / 2)
		var sp: Array = []
		for j in range(cnt):
			if wi >= 2 and (j % 3 == 0):
				sp.append(pool_heavy[(wi + j + sub) % pool_heavy.size()])
			else:
				sp.append(pool_basic[(wi + j + ref) % pool_basic.size()])
		if is_boss:
			sp.append(boss_id if sub == 6 else ("overlord" if ref < 5 else boss_id))
			if stg == 54:
				sp.append("lava_boss") # Epic dual-commander finale on Stage 54!
		var air_ev := ""
		if wi == 0:
			air_ev = "supply_drop"
		elif wi % 3 == 1:
			air_ev = air_main
		elif wi % 3 == 2:
			air_ev = air_crash
		elif is_last:
			air_ev = air_main
		var lbl := ""
		if is_boss:
			lbl = "⚔ CHEFE DO REFÚGIO %d — %s!" % [ref, str(ALIENS[boss_id]["name"])]
		elif is_mid:
			lbl = "🌊 GRANDE ONDA SUBMERSA — SUBMARINOS & MERGULHADORES!" if ref == 5 else ("GRANDE ONDA — INVASÃO ESQ ▶ DIR NO REFÚGIO %d!" % ref)
		waves.append({
			"delay": 9.0 if wi == 0 else (17.0 if (is_mid or is_last) else 14.0),
			"huge": is_mid or is_last,
			"boss": is_boss,
			"air": air_ev,
			"label": lbl,
			"spawns": sp,
		})
	return waves


func generate_endless_wave(wave_num: int) -> Dictionary:
	var all_basic := ["trooper", "heavy", "droid", "bounty", "skel_soldier", "skel_shield", "skel_flame_rider", "skel_magma", "diver_harpoon", "abyss_kraken", "frozen_walker", "frozen_block", "aqua_raider", "lava_trooper", "ice_trooper", "dark_guard"]
	var all_heavy := ["walker", "tank", "sub_assault", "diver_heavy", "dino_lava_rex", "mammoth_flame", "mammoth_skel", "frozen_yeti", "aqua_armored", "lava_tank", "ice_walker", "quantum_tank"]
	var all_boss := ["overlord", "mech_boss", "aqua_boss", "lava_boss", "ice_boss", "emperor_boss"]
	var is_boss := (wave_num % 5 == 0)
	var is_huge := (wave_num % 3 == 0) or is_boss
	var cnt := clampi(3 + int(wave_num * 0.75), 3, 18)
	var sp: Array = []
	for j in range(cnt):
		if wave_num >= 3 and (j % 3 == 0):
			sp.append(all_heavy[(wave_num + j) % all_heavy.size()])
		else:
			sp.append(all_basic[(wave_num * 2 + j) % all_basic.size()])
	var lbl := ""
	if is_boss:
		var bid: String = all_boss[(int(wave_num / 5) - 1) % all_boss.size()]
		sp.append(bid)
		lbl = "♾ ONDA %d — CHEFE %s!" % [wave_num, str(ALIENS[bid]["name"])]
	elif is_huge:
		lbl = "♾ ONDA INFINITA %d — ENXAME GALÁCTICO!" % wave_num
	var airs := ["supply_drop", "helicopter", "ship_comet_crash", "bomber", "meteor_shower", "blizzard", "quantum_portal", "ship_dread_crash"]
	var air_ev: String = airs[wave_num % airs.size()] if wave_num > 1 else "supply_drop"
	return {
		"delay": 9.0 if wave_num == 1 else maxf(11.0, 16.0 - float(wave_num) * 0.25),
		"huge": is_huge,
		"boss": is_boss,
		"air": air_ev,
		"label": lbl,
		"spawns": sp,
	}


func record_endless_result(wave_reached: int, sc: int) -> void:
	if wave_reached <= 0:
		return
	endless_records.append({
		"wave": wave_reached,
		"score": sc,
		"arena": str(get_active_arena()["name"]),
		"diff": difficulty,
	})
	endless_records.sort_custom(func(a, b):
		if int(a["wave"]) != int(b["wave"]):
			return int(a["wave"]) > int(b["wave"])
		return int(a["score"]) > int(b["score"])
	)
	if endless_records.size() > 5:
		endless_records.resize(5)
	save_progress()


func get_max_food_slots() -> int:
	return 3 + int(upgrades.get("cosmic_belt", 0))


func get_cd_mult() -> float:
	return maxf(0.55, 1.0 - 0.12 * float(upgrades.get("fast_cd", 0)))


func get_fusion_dmg_mult() -> float:
	return 1.0 + 0.18 * float(upgrades.get("fusion_core", 0))


func get_boss_credit_mult() -> float:
	return 1.0 + 0.40 * float(upgrades.get("boss_bounty", 0))


func get_fusion_id(id_a: String, id_b: String) -> String:
	# Check Double Fusions (Plant + Plant)
	for fid in FUSIONS.keys():
		var pair: Array = FUSIONS[fid]["pair"]
		if (pair[0] == id_a and pair[1] == id_b) or (pair[0] == id_b and pair[1] == id_a):
			return fid
	# Check Triple Supreme Fusions (Double Fusion + 3rd Plant!)
	for tid in TRIPLE_FUSIONS.keys():
		var recs: Array = TRIPLE_FUSIONS[tid]["recipes"]
		for pair in recs:
			if (pair[0] == id_a and pair[1] == id_b) or (pair[0] == id_b and pair[1] == id_a):
				return tid
	return ""


func get_fusion_def(fid: String) -> Dictionary:
	if FUSIONS.has(fid):
		return FUSIONS[fid]
	if TRIPLE_FUSIONS.has(fid):
		return TRIPLE_FUSIONS[fid]
	return {}


func get_active_mower_id() -> String:
	if custom_mower != "AUTO" and MOWER_MODELS.has(custom_mower):
		return custom_mower
	var mid := str(get_active_arena().get("mower", "mower_stage1"))
	return mid if MOWER_MODELS.has(mid) else "mower_stage1"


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
		"VETERANO": return 1.25
		"GALACTICO": return 1.55
		_: return 1.0


func _grid_cfg() -> Dictionary:
	return get_active_arena()["grid"]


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
		if typeof(parsed.get("stages_cleared", null)) == TYPE_DICTIONARY:
			stages_cleared = parsed["stages_cleared"]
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
		selected_endless_arena = str(parsed.get("selected_endless_arena", "mountain_gate"))
		if typeof(parsed.get("endless_records", null)) == TYPE_ARRAY:
			endless_records = parsed["endless_records"]
		boss_rush_best_kills = int(parsed.get("boss_rush_best_kills", 0))
		boss_rush_clears = int(parsed.get("boss_rush_clears", 0))


func save_progress() -> void:
	var data := {
		"best_score": best_score,
		"credits": credits,
		"stages_cleared": stages_cleared,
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
		"selected_endless_arena": selected_endless_arena,
		"endless_records": endless_records,
		"boss_rush_best_kills": boss_rush_best_kills,
		"boss_rush_clears": boss_rush_clears,
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data, "\t"))
