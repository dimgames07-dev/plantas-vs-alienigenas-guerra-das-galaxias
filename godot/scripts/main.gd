extends Node2D

enum State { SPLASH, INTRO, TITLE, MENU, PRE_MATCH, PLAYING, PAUSED, VICTORY, DEFEAT }

var state: State = State.SPLASH
var ui_time: float = 0.0
var intro_time: float = 0.0
const INTRO_DURATION := 20.5
const PRE_MATCH_DURATION := 14.8
var pre_match_boom_played: bool = false
var pre_match_seen_this_run: bool = false
var game_speed: float = 1.0
var score: int = 0
var sun_energy: int = 150
var selected_plant: String = ""
var shovel_mode: bool = false
var evolve_mode: bool = false
var food_mode: bool = false
var plant_food_count: int = 1
var mega_charge: float = 0.0 # 0..100% interactive Mega Hadouken Comet bar!
var slowmo_timer: float = 0.0 # Dramatic cinema slow-motion during Mega Hadouken impact
var guardian_tip_timer: float = 0.0
var boss_intro_timer: float = 0.0
var ach_toast_timer: float = 0.0
var hover_cell: Vector2i = Vector2i(-1, -1)
var radial_target_cell: Vector2i = Vector2i(-1, -1)

var wave_index: int = 0
var wave_timer: float = 6.0
var spawn_queue: Array = [] # Array of {"time": float, "type": String, "row": int}
var stage_elapsed: float = 0.0
var sky_sun_timer: float = 5.5
var banner_timer: float = 0.0
var banner_text: String = ""
var banner_color: Color = Color(1.0, 0.85, 0.35)
var screen_shake: float = 0.0
var boss_active: Dictionary = {}
var aliens_killed: int = 0
var plants_planted: int = 0

# Grid occupancy: 5 rows x 9 cols -> Dictionary or null
var grid: Array = []
var plants: Array = []
var aliens: Array = []
var projectiles: Array = []
var suns: Array = []
var mowers: Array = []
var fx_particles: Array = []
var vfx_explosions: Array = [] # Real 4K animated catalog explosions!
var coin_drops: Array = [] # Collectible Galactic Credits
var food_drops: Array = [] # Collectible Cosmic Plant Food Capsules
var floating_texts: Array = []
var air_units: Array = [] # Helicopters & Enemy Spaceships (flying + crashing on fire!)
var parachutes: Array = [] # Paratroopers & Supply Crates descending from sky
var air_bombs: Array = [] # Bombs dropped by enemy spaceships
var comet_strikes: Array = [] # Giant Blue Hadouken Comets striking enemy ships!
var wreck_fires: Array = [] # Burning wreckage flames/smoke on ground after ship crash
var cooldowns: Dictionary = {}

# Cached textures, fonts & shaders
var tex_cache: Dictionary = {}
var font_display: Font
var font_ui: Font
var shader_25d: Shader
var shader_atmo: Shader
var shader_vine: Shader
var shader_ocean: Shader
var shader_lava: Shader

# Vine animated title state (25 progressive frames growing slowly out of desert sand -> fluorescent neon green pulse!)
var vine_frames: Array[Texture2D] = []
var vine_rect: TextureRect
var vine_mat: ShaderMaterial
var vine_anim_time: float = 0.0
const VINE_GROW_DUR := 6.0

# Layer nodes
var bg_layer: Node2D
var arena_sprite: Sprite2D
var water_canal_polys: Array[Polygon2D] = []
var atmo_rect: ColorRect
var grid_overlay: Node2D
var world_layer: Node2D
var fx_layer: Node2D
var ui_layer: CanvasLayer

# UI Containers
var splash_panel: Control
var intro_panel: Control
var title_panel: Control
var menu_panel: Control
var stage_select_panel: Control
var shop_panel: Control
var hud_panel: Control
var radial_panel: Control
var guardian_panel: Control
var boss_intro_panel: Control
var ach_toast_panel: Control
var modal_panel: Control
var almanac_panel: Control
var options_panel: Control

# Intro & Title & Menu Refs
var intro_img_a: TextureRect
var intro_img_b: TextureRect
var intro_sub_lbl: Label
var intro_act_lbl: Label
var intro_prog_fill: ColorRect
var btn_start_neon: Button
var lbl_start_glow: Label
var menu_bg_rect: TextureRect
var menu_buttons_root: Control
var menu_theme_badge: Button
var menu_stage_badge: Button
var menu_shop_badge: Button
var btn_evolve: Button
var btn_food: Button
var btn_mega: Button
var btn_auto: Button
var lbl_credits_hud: Label
var guardian_lbl: Label
var boss_intro_img: TextureRect
var boss_intro_name: Label
var boss_intro_sub: Label
var ach_toast_lbl: Label

# HUD Refs
var lbl_sun: Label
var lbl_score: Label
var lbl_wave: Label
var lbl_banner: Label
var banner_box: PanelContainer
var boss_bar_box: Control
var boss_bar_fill: ColorRect
var boss_bar_lbl: Label
var progress_fill: ColorRect
var card_buttons: Dictionary = {}
var btn_shovel: Button
var btn_speed: Button
var btn_mute: Button
var ghost_sprite: Sprite2D


func _ready() -> void:
	randomize()
	shader_25d = load("res://shaders/cinematic_25d.gdshader")
	shader_atmo = load("res://shaders/arena_atmosphere.gdshader")
	shader_vine = load("res://shaders/vine_neon.gdshader")
	shader_ocean = load("res://shaders/ocean_canal.gdshader")
	shader_lava = load("res://shaders/lava_rift.gdshader")
	if ResourceLoader.exists("res://assets/fonts/AGENCYB.TTF"):
		font_display = load("res://assets/fonts/AGENCYB.TTF")
	else:
		font_display = ThemeDB.fallback_font
	if ResourceLoader.exists("res://assets/fonts/bahnschrift.ttf"):
		font_ui = load("res://assets/fonts/bahnschrift.ttf")
	else:
		font_ui = ThemeDB.fallback_font
	_preload_textures()
	_build_layers()
	_build_splash_ui()
	_build_intro_ui()
	_build_title_ui()
	_build_menu_ui()
	_build_stage_select_ui()
	_build_shop_ui()
	_build_hud_ui()
	_build_radial_ui()
	_build_guardian_and_boss_ui()
	_build_modal_ui()
	_build_almanac_ui()
	_build_options_ui()
	_enter_splash()
	if "--qa-shot" in OS.get_cmdline_user_args():
		call_deferred("_run_qa_capture")


func _run_qa_capture() -> void:
	var out_dir := "C:/Users/DIM/.gemini/antigravity/brain/cac90f99-dda1-4e63-af63-d93d63252e3c/"

	# 1. Stage Selector 4K with ALL 4 STAGES over Holographic Crypt M2!
	GameData.menu_theme_pref = "AUTO"
	GameData.current_stage = 4
	GameData.stage1_cleared = true
	GameData.stage2_cleared = true
	GameData.stage3_cleared = true
	GameData.credits = 680
	_enter_menu()
	_open_stage_selector()
	for _i in range(4):
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(out_dir + "qa_v14_stage_selector_4.png")
	stage_select_panel.visible = false

	# 2. Galactic Shop & Achievements + New Options Volume Sliders
	_open_shop()
	for _i in range(4):
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(out_dir + "qa_v14_shop_achievements.png")
	shop_panel.visible = false

	_open_options()
	for _i in range(4):
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(out_dir + "qa_v14_options_sliders.png")
	options_panel.visible = false

	# 3. Live Gameplay STAGE 4 — MUSTAFAR VOLCANIC FORGE 4K!
	#    2 animated Lava Rifts, Pyro Guardian Lv3, Radial Quick Menu open on plant,
	#    Guardian Portrait Tip bubble, Cosmic Plant Food + Galactic Credits,
	#    4K real projectiles + real 4K explosions + Magma Bomber + Lava Tank + Boss Obsidian Forge Lord!
	GameData.game_mode = "ADVENTURE"
	GameData.current_stage = 4
	GameData.auto_comet = true
	_start_stage1()
	sun_energy = 4200
	mega_charge = 100.0
	plant_food_count = 3
	_try_place_plant("solaris", 0, 0)
	_try_evolve_plant(0, 0)
	_try_evolve_plant(0, 0) # Lv3 Solar Tree
	_try_place_plant("pyro", 1, 1)
	_try_evolve_plant(1, 1)
	_try_evolve_plant(1, 1) # Lv3 Tridente Vulcânico na Lava!
	cooldowns["pyro"] = 0.0
	_try_place_plant("pyro", 3, 1)
	_try_evolve_plant(3, 1) # Lv2 Canhão-Magma na Lava!
	_try_place_plant("crioflor", 2, 1)
	_try_evolve_plant(2, 1) # Lv2 Torre Cristal (quebra escudo de calor!)
	_try_place_plant("serpente", 0, 1)
	_try_evolve_plant(0, 1)
	_try_evolve_plant(0, 1) # Lv3 Serpente AA
	_try_place_plant("muralha", 1, 3) # Muralha na lava -> plataforma térmica!
	_try_place_plant("aqua", 4, 1)
	_try_evolve_plant(4, 1)
	sun_energy = 450
	for k in cooldowns.keys():
		cooldowns[k] = 0.0
	floating_texts.clear()
	_update_hud()

	# Spawn Volcanic Invaders + Boss Obsidian Forge Lord
	_spawn_alien("lava_trooper", 0)
	_spawn_alien("lava_tank", 2)
	_spawn_alien("lava_trooper", 3)
	_spawn_alien("lava_boss", 1)
	var xs := [1130.0, 1215.0, 1285.0, 1465.0]
	for idx in range(min(aliens.size(), xs.size())):
		aliens[idx]["x"] = xs[idx]
		aliens[idx]["node"].position.x = xs[idx]
	if aliens.size() > 0:
		aliens[0]["glowing_food"] = true
	if aliens.size() > 1:
		aliens[1]["hp"] = float(aliens[1]["max_hp"]) * 0.4
		aliens[1]["hp_bg"].visible = true
		aliens[1]["hp_fill"].size.x = 84.0 * 0.4

	# Spawn real 4K projectiles + real 4K explosions + Galactic Credit + Plant Food Capsule + Magma Ship + Parachutes!
	_spawn_projectile(1, Vector2(920.0, GameData.row_center_y(1) - 24.0), "magma", 85.0)
	_spawn_projectile(2, Vector2(960.0, GameData.row_center_y(2) - 24.0), "ice", 42.0)
	_spawn_projectile(0, Vector2(880.0, GameData.row_center_y(0) - 24.0), "plasma", 56.0)
	_spawn_vfx_explosion(Vector2(1215.0, GameData.row_center_y(2) - 20.0), "fire", 150.0)
	_spawn_vfx_explosion(Vector2(1370.0, 265.0), "blue", 170.0)
	_spawn_coin_drop(Vector2(1015.0, GameData.row_center_y(3) + 10.0), 50)
	_spawn_food_drop(Vector2(1045.0, GameData.row_center_y(0) + 10.0))
	_spawn_air_unit("helicopter", false)
	air_units[0]["pos"] = Vector2(540.0, 224.0)
	air_units[0]["node"].position = Vector2(540.0, 224.0)
	_spawn_parachute("trooper", Vector2(720.0, 410.0), 0, 4)
	_spawn_air_unit("ship_magma", false)
	air_units[1]["pos"] = Vector2(1385.0, 255.0)
	air_units[1]["node"].position = Vector2(1385.0, 255.0)
	_spawn_air_bomb(Vector2(1240.0, 340.0), 2, 5, true)
	# Open Radial Quick Menu over Pyro Lv2 (row 3, col 1) so user sees it live!
	_open_radial_for_cell(3, 1)
	banner_box.visible = false
	boss_intro_panel.visible = false
	for _i in range(6):
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(out_dir + "qa_v14_stage4_mustafar.png")

	GameData.current_stage = 1
	GameData.auto_comet = false
	print("QA_V14_CAPTURES_OK")
	get_tree().quit()


func _preload_textures() -> void:
	var paths := [
		"res://assets/ui/dimgames_logo.jpg",
		"res://assets/ui/cover_art_4k.png",
		"res://assets/ui/menu_m1_crypt.png",
		"res://assets/ui/menu_m2_holo.png",
		"res://assets/ui/app_icon.png",
		"res://assets/ui/guardian_portrait.png",
		"res://assets/intro/intro_act1.png",
		"res://assets/intro/intro_act2.png",
		"res://assets/intro/intro_act3.png",
		"res://assets/intro/pre_act1.png",
		"res://assets/intro/pre_act2.png",
		"res://assets/intro/pre_act3.png",
		"res://assets/backgrounds/stage1_arena_4k.png",
		"res://assets/backgrounds/stage2_arena_4k.png",
		"res://assets/backgrounds/stage3_arena_4k.png",
		"res://assets/backgrounds/stage4_arena_4k.png",
		"res://assets/sprites/props/prop_hover_mower.png",
		"res://assets/sprites/props/prop_hover_mower_n.png",
		"res://assets/sprites/props/prop_solar_orb.png",
		"res://assets/sprites/props/prop_chute_scifi.png",
		"res://assets/sprites/props/prop_chute_alien.png",
		"res://assets/sprites/props/prop_coin_credit.png",
		"res://assets/sprites/props/prop_cosmic_food.png",
		"res://assets/sprites/air/air_helicopter.png",
		"res://assets/sprites/air/air_helicopter_n.png",
		"res://assets/sprites/air/air_ship_bomber.png",
		"res://assets/sprites/air/air_ship_bomber_n.png",
		"res://assets/sprites/air/air_ship_cruiser.png",
		"res://assets/sprites/air/air_ship_cruiser_n.png",
		"res://assets/sprites/air/air_ship_ice.png",
		"res://assets/sprites/air/air_ship_ice_n.png",
		"res://assets/sprites/air/air_ship_magma.png",
		"res://assets/sprites/air/air_ship_magma_n.png",
		"res://assets/sprites/vfx/proj_bio.png",
		"res://assets/sprites/vfx/proj_ice.png",
		"res://assets/sprites/vfx/proj_plasma.png",
		"res://assets/sprites/vfx/proj_magma.png",
		"res://assets/sprites/vfx/proj_missile.png",
		"res://assets/sprites/vfx/vfx_exp_fire.png",
		"res://assets/sprites/vfx/vfx_exp_blue.png",
		"res://assets/sprites/vfx/vfx_exp_bio.png",
		"res://assets/sprites/vfx/vfx_exp_purple.png",
	]
	for p in GameData.PLANTS.values():
		paths.append(p["texture"])
		paths.append(p["normal"])
		if p.has("evolutions"):
			for ev in p["evolutions"]:
				paths.append(ev["tex"])
				paths.append(ev["norm"])
	for a in GameData.ALIENS.values():
		paths.append(a["texture"])
		paths.append(a["normal"])
	for path in paths:
		if ResourceLoader.exists(path):
			tex_cache[path] = load(path)
	vine_frames.clear()
	for fi in range(25):
		var vp := "res://assets/ui/start_vine/frame_%02d.png" % fi
		if ResourceLoader.exists(vp):
			vine_frames.append(load(vp))


func _get_tex(path: String) -> Texture2D:
	if tex_cache.has(path):
		return tex_cache[path]
	if ResourceLoader.exists(path):
		var t: Texture2D = load(path)
		tex_cache[path] = t
		return t
	return null


func _make_25d_mat(normal_path: String, rim: Color, sway_amp: float = 0.012, sway_spd: float = 2.4) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = shader_25d
	var nt := _get_tex(normal_path)
	if nt:
		mat.set_shader_parameter("normal_tex", nt)
	mat.set_shader_parameter("rim_color", rim)
	mat.set_shader_parameter("sway_amp", sway_amp)
	mat.set_shader_parameter("sway_speed", sway_spd)
	mat.set_shader_parameter("sway_phase", randf() * TAU)
	return mat


func _build_layers() -> void:
	bg_layer = Node2D.new()
	add_child(bg_layer)

	arena_sprite = Sprite2D.new()
	arena_sprite.centered = false
	var arena_tex := _get_tex("res://assets/backgrounds/stage1_arena_4k.png")
	if arena_tex:
		arena_sprite.texture = arena_tex
		arena_sprite.scale = Vector2(1920.0 / float(arena_tex.get_width()), 1080.0 / float(arena_tex.get_height()))
	bg_layer.add_child(arena_sprite)

	# 2 Animated Aquatic Water Canal Overlays for Stage 3 (Rows 1 and 3)
	water_canal_polys.clear()
	for _wi in range(2):
		var wpoly := Polygon2D.new()
		wpoly.visible = false
		var wmat := ShaderMaterial.new()
		wmat.shader = shader_ocean
		wpoly.material = wmat
		wpoly.uv = PackedVector2Array([Vector2(0.0, 0.0), Vector2(1.0, 0.0), Vector2(1.0, 1.0), Vector2(0.0, 1.0)])
		bg_layer.add_child(wpoly)
		water_canal_polys.append(wpoly)

	grid_overlay = Node2D.new()
	grid_overlay.draw.connect(_draw_grid_overlay)
	add_child(grid_overlay)

	world_layer = Node2D.new()
	world_layer.y_sort_enabled = true
	add_child(world_layer)

	fx_layer = Node2D.new()
	fx_layer.draw.connect(_draw_fx_layer)
	add_child(fx_layer)

	# Cinematic atmospheric post-overlay (twin-sun beams + soft cinema vignette)
	atmo_rect = ColorRect.new()
	atmo_rect.size = Vector2(1920, 1080)
	atmo_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var amat := ShaderMaterial.new()
	amat.shader = shader_atmo
	atmo_rect.material = amat
	add_child(atmo_rect)

	ghost_sprite = Sprite2D.new()
	ghost_sprite.visible = false
	ghost_sprite.modulate = Color(1.0, 1.0, 1.0, 0.58)
	ghost_sprite.z_index = 50
	add_child(ghost_sprite)

	ui_layer = CanvasLayer.new()
	ui_layer.layer = 10
	add_child(ui_layer)


func _style_box(bg: Color, border: Color, radius: int = 12, bw: int = 2, pad_x: int = 12, pad_y: int = 8) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	sb.shadow_color = Color(0, 0, 0, 0.55)
	sb.shadow_size = 8
	return sb


func _make_button(txt: String, w: float, h: float, bg: Color, border: Color, font_size: int = 24) -> Button:
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size = Vector2(w, h)
	b.add_theme_font_size_override("font_size", font_size)
	b.add_theme_color_override("font_color", Color(0.97, 0.98, 1.0))
	b.add_theme_stylebox_override("normal", _style_box(bg, border, 12, 2))
	b.add_theme_stylebox_override("hover", _style_box(bg.lightened(0.16), border.lightened(0.2), 12, 2))
	b.add_theme_stylebox_override("pressed", _style_box(bg.darkened(0.15), border, 12, 2))
	return b


func _build_splash_ui() -> void:
	splash_panel = Control.new()
	splash_panel.size = Vector2(1920, 1080)
	ui_layer.add_child(splash_panel)

	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.03, 0.06, 1.0)
	bg.size = Vector2(1920, 1080)
	splash_panel.add_child(bg)

	var vb := VBoxContainer.new()
	vb.position = Vector2(560, 170)
	vb.size = Vector2(800, 740)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 24)
	splash_panel.add_child(vb)

	var logo := TextureRect.new()
	logo.texture = _get_tex("res://assets/ui/dimgames_logo.jpg")
	logo.custom_minimum_size = Vector2(360, 360)
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	vb.add_child(logo)

	var lbl := Label.new()
	lbl.text = "DIMGAMES® APRESENTA"
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 42)
	lbl.add_theme_color_override("font_color", Color(0.98, 0.84, 0.42))
	vb.add_child(lbl)

	var sub := Label.new()
	sub.text = "UMA PRODUÇÃO CINEMATOGRÁFICA 4K • FASES 1 A 4"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 22)
	sub.add_theme_color_override("font_color", Color(0.72, 0.86, 0.98))
	vb.add_child(sub)


func _build_intro_ui() -> void:
	intro_panel = Control.new()
	intro_panel.size = Vector2(1920, 1080)
	intro_panel.visible = false
	ui_layer.add_child(intro_panel)

	var black_bg := ColorRect.new()
	black_bg.color = Color(0.01, 0.01, 0.02, 1.0)
	black_bg.size = Vector2(1920, 1080)
	intro_panel.add_child(black_bg)

	# Dual crossfade image layers for smooth Ken Burns cinema camera pan/zoom
	intro_img_a = TextureRect.new()
	intro_img_a.size = Vector2(1920, 1080)
	intro_img_a.pivot_offset = Vector2(960, 540)
	intro_img_a.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	intro_img_a.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	intro_panel.add_child(intro_img_a)

	intro_img_b = TextureRect.new()
	intro_img_b.size = Vector2(1920, 1080)
	intro_img_b.pivot_offset = Vector2(960, 540)
	intro_img_b.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	intro_img_b.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	intro_img_b.modulate.a = 0.0
	intro_panel.add_child(intro_img_b)

	# Cinema letterbox bars (top & bottom)
	var bar_top := ColorRect.new()
	bar_top.color = Color(0.01, 0.01, 0.02, 0.92)
	bar_top.size = Vector2(1920, 88)
	intro_panel.add_child(bar_top)

	var bar_bot := ColorRect.new()
	bar_bot.color = Color(0.01, 0.01, 0.02, 0.94)
	bar_bot.position = Vector2(0, 932)
	bar_bot.size = Vector2(1920, 148)
	intro_panel.add_child(bar_bot)

	intro_act_lbl = Label.new()
	intro_act_lbl.position = Vector2(44, 24)
	intro_act_lbl.text = "ATO I — O POSTO DOS SÓIS GÊMEOS"
	intro_act_lbl.add_theme_font_override("font", font_display)
	intro_act_lbl.add_theme_font_size_override("font_size", 32)
	intro_act_lbl.add_theme_color_override("font_color", Color(0.96, 0.80, 0.38))
	intro_panel.add_child(intro_act_lbl)

	intro_sub_lbl = Label.new()
	intro_sub_lbl.position = Vector2(140, 954)
	intro_sub_lbl.size = Vector2(1640, 86)
	intro_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	intro_sub_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	intro_sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	intro_sub_lbl.add_theme_font_override("font", font_ui)
	intro_sub_lbl.add_theme_font_size_override("font_size", 30)
	intro_sub_lbl.add_theme_color_override("font_color", Color(0.96, 0.97, 1.0))
	intro_sub_lbl.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.9))
	intro_sub_lbl.add_theme_constant_override("outline_size", 5)
	intro_panel.add_child(intro_sub_lbl)

	# Thin progress line along bottom edge
	var pbg := ColorRect.new()
	pbg.color = Color(0.20, 0.24, 0.32, 0.7)
	pbg.position = Vector2(0, 1072)
	pbg.size = Vector2(1920, 8)
	intro_panel.add_child(pbg)

	intro_prog_fill = ColorRect.new()
	intro_prog_fill.color = Color(0.22, 1.0, 0.45, 0.95)
	intro_prog_fill.position = Vector2(0, 1072)
	intro_prog_fill.size = Vector2(0, 8)
	intro_panel.add_child(intro_prog_fill)

	# Discreet Skip button top-right
	var btn_skip := _make_button("PULAR  »", 190, 48, Color(0.08, 0.12, 0.18, 0.80), Color(0.35, 0.95, 0.55, 0.85), 20)
	btn_skip.position = Vector2(1690, 20)
	btn_skip.pressed.connect(func():
		AudioMgr.play_sfx("click")
		AudioMgr.stop_voice()
		if state == State.PRE_MATCH:
			_start_stage1()
		else:
			_enter_title()
	)
	intro_panel.add_child(btn_skip)


func _build_title_ui() -> void:
	# OPTION T1 LIGHT CINEMATIC + ANIMATED DESERT VINE "INICIAR AVENTURA"
	# Vine sprouts directly out of the desert floor, forms the words letter by letter changing color,
	# then pulses slowly in fluorescent neon green (zero black box! clickable or press Enter/Space).
	title_panel = Control.new()
	title_panel.size = Vector2(1920, 1080)
	title_panel.visible = false
	ui_layer.add_child(title_panel)

	var cover := TextureRect.new()
	cover.texture = _get_tex("res://assets/ui/cover_art_4k.png")
	cover.size = Vector2(1920, 1080)
	cover.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	cover.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	title_panel.add_child(cover)

	# Animated Desert Vine sprite growing cleanly right on the bottom-center desert sand
	vine_rect = TextureRect.new()
	vine_rect.position = Vector2(700, 818)
	vine_rect.size = Vector2(520, 272)
	vine_rect.pivot_offset = Vector2(260, 160)
	vine_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	vine_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	vine_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if vine_frames.size() > 0:
		vine_rect.texture = vine_frames[0]
	vine_mat = ShaderMaterial.new()
	vine_mat.shader = shader_vine
	vine_mat.set_shader_parameter("neon_pulse", 0.0)
	vine_mat.set_shader_parameter("hover_boost", 0.0)
	vine_rect.material = vine_mat
	title_panel.add_child(vine_rect)

	# Transparent boxless hitbox directly over the vine word
	btn_start_neon = Button.new()
	btn_start_neon.text = ""
	btn_start_neon.position = Vector2(710, 858)
	btn_start_neon.size = Vector2(500, 204)
	btn_start_neon.flat = true
	btn_start_neon.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var empty_sb := StyleBoxEmpty.new()
	btn_start_neon.add_theme_stylebox_override("normal", empty_sb)
	btn_start_neon.add_theme_stylebox_override("hover", empty_sb)
	btn_start_neon.add_theme_stylebox_override("pressed", empty_sb)
	btn_start_neon.add_theme_stylebox_override("focus", empty_sb)
	btn_start_neon.mouse_entered.connect(func():
		if vine_mat:
			vine_mat.set_shader_parameter("hover_boost", 1.0)
	)
	btn_start_neon.mouse_exited.connect(func():
		if vine_mat:
			vine_mat.set_shader_parameter("hover_boost", 0.0)
	)
	btn_start_neon.pressed.connect(func():
		AudioMgr.play_sfx("click")
		_enter_menu()
	)
	title_panel.add_child(btn_start_neon)


func _update_title_vine(dt: float) -> void:
	vine_anim_time += dt
	if vine_frames.is_empty() or vine_rect == null:
		return
	if vine_anim_time < VINE_GROW_DUR:
		var prog := clampf(vine_anim_time / VINE_GROW_DUR, 0.0, 1.0)
		var f_idx := clampi(int(floor(prog * float(vine_frames.size() - 1))), 0, vine_frames.size() - 1)
		vine_rect.texture = vine_frames[f_idx]
		vine_rect.scale = Vector2.ONE
		# Subtle emerging glow as letters turn green
		vine_mat.set_shader_parameter("neon_pulse", maxf(0.0, (prog - 0.65) / 0.35) * 0.45)
	else:
		# Word fully formed -> slow hypnotic fluorescent neon-green pulse on the desert sand!
		vine_rect.texture = vine_frames[vine_frames.size() - 1]
		var t_after := vine_anim_time - VINE_GROW_DUR
		var pulse := 0.5 + 0.5 * sin(t_after * 2.4)
		var sc := 1.0 + 0.042 * pulse
		vine_rect.scale = Vector2(sc, sc)
		vine_mat.set_shader_parameter("neon_pulse", lerpf(0.38, 1.0, pulse))


func _build_menu_ui() -> void:
	# Secondary Screen: Classic PvZ Crypt Menu (supports M1 Stone Crypt early game & M2 Hologram Crypt mid-to-late game!)
	menu_panel = Control.new()
	menu_panel.size = Vector2(1920, 1080)
	menu_panel.visible = false
	ui_layer.add_child(menu_panel)

	menu_bg_rect = TextureRect.new()
	menu_bg_rect.size = Vector2(1920, 1080)
	menu_bg_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	menu_bg_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	menu_panel.add_child(menu_bg_rect)

	menu_buttons_root = Control.new()
	menu_buttons_root.size = Vector2(1920, 1080)
	menu_panel.add_child(menu_buttons_root)

	# Discreet top-left campaign & Crypt theme toggle pills
	menu_theme_badge = _make_button("CRIPTA: M1 JARDIM  •  TROCAR P/ M2", 430, 44, Color(0.05, 0.08, 0.14, 0.80), Color(0.95, 0.78, 0.36, 0.85), 16)
	menu_theme_badge.position = Vector2(28, 22)
	menu_theme_badge.pressed.connect(func():
		AudioMgr.play_sfx("click")
		var cur := GameData.get_active_menu_theme()
		GameData.menu_theme_pref = "M2" if cur == "M1" else "M1"
		GameData.save_progress()
		_refresh_menu_layout()
	)
	menu_panel.add_child(menu_theme_badge)

	menu_stage_badge = _make_button("MAPA: FASE 1 — SÓIS GÊMEOS  •  TROCAR FASE", 520, 48, Color(0.06, 0.16, 0.24, 0.88), Color(0.32, 0.90, 1.0, 0.95), 17)
	menu_stage_badge.position = Vector2(28, 76)
	menu_stage_badge.pressed.connect(func():
		AudioMgr.play_sfx("click")
		GameData.current_stage = (GameData.current_stage % 4) + 1
		_refresh_menu_layout()
	)
	menu_panel.add_child(menu_stage_badge)

	menu_shop_badge = _make_button("🪙 LOJA GALÁCTICA & CONQUISTAS  •  120 🪙", 460, 48, Color(0.24, 0.16, 0.04, 0.92), Color(1.0, 0.84, 0.28, 0.98), 17)
	menu_shop_badge.position = Vector2(28, 134)
	menu_shop_badge.pressed.connect(func():
		AudioMgr.play_sfx("click")
		_open_shop()
	)
	menu_panel.add_child(menu_shop_badge)


func _build_shop_ui() -> void:
	shop_panel = Control.new()
	shop_panel.size = Vector2(1920, 1080)
	shop_panel.visible = false
	ui_layer.add_child(shop_panel)

	var dim := ColorRect.new()
	dim.color = Color(0.01, 0.02, 0.05, 0.88)
	dim.size = Vector2(1920, 1080)
	shop_panel.add_child(dim)

	var frame := PanelContainer.new()
	frame.position = Vector2(110, 80)
	frame.size = Vector2(1700, 920)
	frame.add_theme_stylebox_override("panel", _style_box(Color(0.05, 0.07, 0.14, 0.98), Color(1.0, 0.84, 0.28), 24, 3, 28, 24))
	shop_panel.add_child(frame)

	var vb := VBoxContainer.new()
	vb.name = "ShopBox"
	vb.add_theme_constant_override("separation", 18)
	frame.add_child(vb)


func _open_shop() -> void:
	shop_panel.visible = true
	var vb: VBoxContainer = shop_panel.find_child("ShopBox", true, false)
	for c in vb.get_children():
		c.queue_free()

	var top := HBoxContainer.new()
	vb.add_child(top)

	var ttl := Label.new()
	ttl.text = "🪙 LOJA DE MELHORIAS PERMANENTES & CONQUISTAS GALÁCTICAS"
	ttl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ttl.add_theme_font_override("font", font_display)
	ttl.add_theme_font_size_override("font_size", 42)
	ttl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.34))
	top.add_child(ttl)

	var cred_lbl := Label.new()
	cred_lbl.text = "SALDO: %d 🪙   " % GameData.credits
	cred_lbl.add_theme_font_override("font", font_display)
	cred_lbl.add_theme_font_size_override("font_size", 34)
	cred_lbl.add_theme_color_override("font_color", Color(0.45, 0.98, 0.65))
	top.add_child(cred_lbl)

	var b_close := _make_button("✕ VOLTAR", 160, 48, Color(0.32, 0.12, 0.14), Color(1.0, 0.44, 0.36), 20)
	b_close.pressed.connect(func():
		AudioMgr.play_sfx("click")
		shop_panel.visible = false
		_refresh_menu_layout()
	)
	top.add_child(b_close)

	var h1 := Label.new()
	h1.text = "UPGRADES PERMANENTES DA BASE (APLICADOS EM TODAS AS FASES)"
	h1.add_theme_font_override("font", font_display)
	h1.add_theme_font_size_override("font_size", 28)
	h1.add_theme_color_override("font_color", Color(0.45, 0.94, 1.0))
	vb.add_child(h1)

	var u_row := HBoxContainer.new()
	u_row.alignment = BoxContainer.ALIGNMENT_CENTER
	u_row.add_theme_constant_override("separation", 18)
	vb.add_child(u_row)

	for item in GameData.SHOP_ITEMS:
		var uid: String = item["id"]
		var lv: int = int(GameData.upgrades.get(uid, 0))
		var max_lv: int = int(item["max_lv"])
		var costs: Array = item["costs"]
		var col: Color = item["accent"]
		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(390, 290)
		card.add_theme_stylebox_override("panel", _style_box(Color(0.08, 0.12, 0.20, 0.96), col, 16, 2, 16, 14))
		u_row.add_child(card)
		var cv := VBoxContainer.new()
		cv.add_theme_constant_override("separation", 10)
		card.add_child(cv)
		var nl := Label.new()
		nl.text = item["name"]
		nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nl.add_theme_font_override("font", font_display)
		nl.add_theme_font_size_override("font_size", 30)
		nl.add_theme_color_override("font_color", col)
		cv.add_child(nl)
		var ll := Label.new()
		ll.text = "NÍVEL %d / %d" % [lv, max_lv]
		ll.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ll.add_theme_font_size_override("font_size", 18)
		ll.add_theme_color_override("font_color", Color(1.0, 0.92, 0.45))
		cv.add_child(ll)
		var dl := Label.new()
		dl.text = item["desc"]
		dl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		dl.autowrap_mode = TextServer.AUTOWRAP_WORD
		dl.size_flags_vertical = Control.SIZE_EXPAND_FILL
		dl.add_theme_font_size_override("font_size", 17)
		dl.add_theme_color_override("font_color", Color(0.86, 0.92, 0.98))
		cv.add_child(dl)
		if lv >= max_lv:
			var bm := _make_button("★ NÍVEL MÁXIMO", 340, 52, Color(0.14, 0.34, 0.20), Color(0.45, 0.98, 0.62), 20)
			bm.disabled = true
			cv.add_child(bm)
		else:
			var cost: int = int(costs[lv])
			var can := GameData.credits >= cost
			var bb := _make_button("COMPRAR • %d 🪙" % cost, 340, 52, Color(0.16, 0.36, 0.20) if can else Color(0.20, 0.16, 0.16), col if can else Color(0.45, 0.45, 0.50), 20)
			bb.disabled = not can
			bb.pressed.connect(func():
				if GameData.credits >= cost:
					GameData.credits -= cost
					GameData.upgrades[uid] = lv + 1
					GameData.save_progress()
					AudioMgr.play_sfx("evolve", -2.0)
					_open_shop()
			)
			cv.add_child(bb)

	var h2 := Label.new()
	h2.text = "🏆 CONQUISTAS GALÁCTICAS (%d / %d DESBLOQUEADAS)" % [GameData.achievements.size(), GameData.ACHIEVEMENT_DEFS.size()]
	h2.add_theme_font_override("font", font_display)
	h2.add_theme_font_size_override("font_size", 28)
	h2.add_theme_color_override("font_color", Color(1.0, 0.84, 0.32))
	vb.add_child(h2)

	var ag := GridContainer.new()
	ag.columns = 3
	ag.add_theme_constant_override("h_separation", 16)
	ag.add_theme_constant_override("v_separation", 14)
	vb.add_child(ag)

	for aid in GameData.ACHIEVEMENT_DEFS.keys():
		var ad: Dictionary = GameData.ACHIEVEMENT_DEFS[aid]
		var done: bool = bool(GameData.achievements.get(aid, false))
		var ac := PanelContainer.new()
		ac.custom_minimum_size = Vector2(532, 118)
		ac.add_theme_stylebox_override("panel", _style_box(Color(0.08, 0.16, 0.12, 0.94) if done else Color(0.07, 0.09, 0.15, 0.92), Color(0.42, 0.98, 0.62) if done else Color(0.35, 0.42, 0.54), 14, 2, 14, 10))
		ag.add_child(ac)
		var av := VBoxContainer.new()
		av.alignment = BoxContainer.ALIGNMENT_CENTER
		ac.add_child(av)
		var al := Label.new()
		al.text = ("%s %s  (+%d 🪙)" % ["🏆" if done else "🔒", ad["name"], int(ad["reward"])])
		al.add_theme_font_size_override("font_size", 20)
		al.add_theme_color_override("font_color", Color(1.0, 0.90, 0.38) if done else Color(0.75, 0.82, 0.90))
		av.add_child(al)
		var adl := Label.new()
		adl.text = ad["desc"]
		adl.autowrap_mode = TextServer.AUTOWRAP_WORD
		adl.add_theme_font_size_override("font_size", 15)
		adl.add_theme_color_override("font_color", Color(0.78, 0.90, 0.95))
		av.add_child(adl)


func _build_stage_select_ui() -> void:
	stage_select_panel = Control.new()
	stage_select_panel.size = Vector2(1920, 1080)
	stage_select_panel.visible = false
	ui_layer.add_child(stage_select_panel)

	var dim := ColorRect.new()
	dim.color = Color(0.01, 0.03, 0.06, 0.86)
	dim.size = Vector2(1920, 1080)
	stage_select_panel.add_child(dim)

	var frame := PanelContainer.new()
	frame.name = "StageFrame"
	frame.position = Vector2(70, 110)
	frame.size = Vector2(1780, 860)
	frame.add_theme_stylebox_override("panel", _style_box(Color(0.04, 0.08, 0.15, 0.97), Color(0.32, 0.94, 1.0), 24, 3, 24, 22))
	stage_select_panel.add_child(frame)

	var vb := VBoxContainer.new()
	vb.name = "StageBox"
	vb.add_theme_constant_override("separation", 18)
	frame.add_child(vb)


func _open_stage_selector() -> void:
	stage_select_panel.visible = true
	var vb: VBoxContainer = stage_select_panel.find_child("StageBox", true, false)
	for c in vb.get_children():
		c.queue_free()

	var top := HBoxContainer.new()
	vb.add_child(top)

	var ttl := Label.new()
	ttl.text = "SELETOR DE FASES 4K — CAMPANHA GALÁCTICA DIMGAMES® (4 FASES)"
	ttl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ttl.add_theme_font_override("font", font_display)
	ttl.add_theme_font_size_override("font_size", 42)
	ttl.add_theme_color_override("font_color", Color(0.45, 0.96, 1.0))
	top.add_child(ttl)

	var b_close := _make_button("✕ VOLTAR", 160, 48, Color(0.30, 0.12, 0.14), Color(1.0, 0.44, 0.36), 20)
	b_close.pressed.connect(func():
		AudioMgr.play_sfx("click")
		stage_select_panel.visible = false
	)
	top.add_child(b_close)

	var sub_lbl := Label.new()
	sub_lbl.text = "Escolha sua frente de batalha 4K abaixo. A partir da Fase 3, o Menu Cripta evolui automaticamente para o tema Holográfico M2!"
	sub_lbl.add_theme_font_size_override("font_size", 19)
	sub_lbl.add_theme_color_override("font_color", Color(0.84, 0.92, 0.98))
	vb.add_child(sub_lbl)

	var cards_row := HBoxContainer.new()
	cards_row.alignment = BoxContainer.ALIGNMENT_CENTER
	cards_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cards_row.add_theme_constant_override("separation", 16)
	vb.add_child(cards_row)

	var stages := [
		{
			"num": 1,
			"title": "FASE 1 — SÓIS GÊMEOS",
			"desc": "Deserto cinematográfico clássico.\nSuper Girassol Hadouken, 5 tropas e Chefe Lorde Sombrio.",
			"tex": "res://assets/backgrounds/stage1_arena_4k.png",
			"col": Color(1.0, 0.78, 0.32),
			"cleared": GameData.stage1_cleared,
		},
		{
			"num": 2,
			"title": "FASE 2 — TEMPESTADE",
			"desc": "Guerra Combinada Terra + Ar!\nVeículos, Helicópteros c/ Paraquedas 4K e Naves abatidas.",
			"tex": "res://assets/backgrounds/stage2_arena_4k.png",
			"col": Color(0.45, 0.88, 1.0),
			"cleared": GameData.stage2_cleared,
		},
		{
			"num": 3,
			"title": "FASE 3 — BASE OCEÂNICA",
			"desc": "2 Canais Aquáticos animados!\nGuardião Oceânico 4K, Nave de Cristal e Chefe Leviatã.",
			"tex": "res://assets/backgrounds/stage3_arena_4k.png",
			"col": Color(0.24, 0.98, 0.86),
			"cleared": GameData.stage3_cleared,
		},
		{
			"num": 4,
			"title": "FASE 4 — FORJA MUSTAFAR",
			"desc": "NOVO v1.4! 2 Fendas de Lava + Meteoros!\nGuardião Piro 4K, Nave Magma e Senhor da Forja Obsidiana!",
			"tex": "res://assets/backgrounds/stage4_arena_4k.png",
			"col": Color(1.0, 0.44, 0.14),
			"cleared": GameData.stage4_cleared,
		},
	]

	for st in stages:
		var num: int = int(st["num"])
		var col: Color = st["col"]
		var is_sel: bool = (GameData.current_stage == num)
		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(416, 590)
		var border_col: Color = Color(1.0, 0.94, 0.42) if is_sel else col
		card.add_theme_stylebox_override("panel", _style_box(Color(0.06, 0.10, 0.18, 0.96), border_col, 18, 4 if is_sel else 2, 14, 14))
		cards_row.add_child(card)

		var cv := VBoxContainer.new()
		cv.add_theme_constant_override("separation", 10)
		card.add_child(cv)

		var thumb_frame := PanelContainer.new()
		thumb_frame.add_theme_stylebox_override("panel", _style_box(Color(0.02, 0.04, 0.08), col, 12, 2, 4, 4))
		cv.add_child(thumb_frame)

		var thumb := TextureRect.new()
		thumb.texture = _get_tex(st["tex"])
		thumb.custom_minimum_size = Vector2(376, 212)
		thumb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		thumb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		thumb_frame.add_child(thumb)

		var badge_txt := "★ FASE CONCLUÍDA" if bool(st["cleared"]) else ("🔥 NOVA FASE v1.4!" if num == 4 else "DISPONÍVEL")
		var blbl := Label.new()
		blbl.text = badge_txt
		blbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		blbl.add_theme_font_size_override("font_size", 16)
		blbl.add_theme_color_override("font_color", Color(0.42, 1.0, 0.62) if bool(st["cleared"]) else col)
		cv.add_child(blbl)

		var st_title := Label.new()
		st_title.text = st["title"]
		st_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		st_title.add_theme_font_override("font", font_display)
		st_title.add_theme_font_size_override("font_size", 28)
		st_title.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0))
		cv.add_child(st_title)

		var st_desc := Label.new()
		st_desc.text = st["desc"]
		st_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		st_desc.autowrap_mode = TextServer.AUTOWRAP_WORD
		st_desc.size_flags_vertical = Control.SIZE_EXPAND_FILL
		st_desc.add_theme_font_size_override("font_size", 16)
		st_desc.add_theme_color_override("font_color", Color(0.84, 0.92, 0.98))
		cv.add_child(st_desc)

		var b_play := _make_button("▶ JOGAR FASE %d" % num, 368, 56, Color(0.08, 0.34, 0.44), col, 22)
		b_play.pressed.connect(func():
			AudioMgr.play_sfx("click")
			GameData.current_stage = num
			stage_select_panel.visible = false
			_start_mode("ADVENTURE")
		)
		cv.add_child(b_play)


func _make_crypt_slot_button(label_txt: String, sub_txt: String, rect: Rect2, rot_deg: float, is_m2: bool, is_small: bool, callback: Callable) -> Button:
	var b := Button.new()
	b.position = rect.position
	b.size = rect.size
	b.pivot_offset = rect.size * 0.5
	b.rotation_degrees = rot_deg
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	var normal_sb := StyleBoxFlat.new()
	normal_sb.bg_color = Color(0, 0, 0, 0)
	normal_sb.set_corner_radius_all(12)

	var hover_sb := StyleBoxFlat.new()
	hover_sb.bg_color = Color(0.22, 0.92, 1.0, 0.18) if is_m2 else Color(1.0, 0.78, 0.28, 0.18)
	hover_sb.border_color = Color(0.45, 0.96, 1.0, 0.90) if is_m2 else Color(1.0, 0.84, 0.38, 0.90)
	hover_sb.set_border_width_all(3)
	hover_sb.set_corner_radius_all(12)

	b.add_theme_stylebox_override("normal", normal_sb)
	b.add_theme_stylebox_override("hover", hover_sb)
	b.add_theme_stylebox_override("pressed", hover_sb)
	b.add_theme_stylebox_override("focus", normal_sb)

	var vb := VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_FULL_RECT)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 0)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(vb)

	var lbl := Label.new()
	lbl.text = label_txt
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.add_theme_font_override("font", font_display)
	lbl.add_theme_font_size_override("font_size", 26 if is_small else 44)
	var main_col := Color(0.76, 0.98, 1.0) if is_m2 else Color(0.98, 0.90, 0.66)
	lbl.add_theme_color_override("font_color", main_col)
	lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.04, 0.08, 0.95))
	lbl.add_theme_constant_override("outline_size", 5)
	vb.add_child(lbl)

	if sub_txt != "":
		var slbl := Label.new()
		slbl.text = sub_txt
		slbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		slbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slbl.add_theme_font_override("font", font_ui)
		slbl.add_theme_font_size_override("font_size", 16)
		slbl.add_theme_color_override("font_color", Color(0.68, 0.94, 0.98) if is_m2 else Color(0.86, 0.82, 0.72))
		slbl.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.9))
		slbl.add_theme_constant_override("outline_size", 3)
		vb.add_child(slbl)

	b.pressed.connect(func():
		AudioMgr.play_sfx("click")
		callback.call()
	)
	return b


func _refresh_menu_layout() -> void:
	for c in menu_buttons_root.get_children():
		c.queue_free()

	var theme := GameData.get_active_menu_theme()
	var is_m2 := (theme == "M2")
	menu_bg_rect.texture = _get_tex("res://assets/ui/menu_m2_holo.png" if is_m2 else "res://assets/ui/menu_m1_crypt.png")

	if is_m2:
		menu_theme_badge.text = "CRIPTA M2: HOLOGRÁFICA (Meio → Fim)  •  VER M1"
	else:
		menu_theme_badge.text = "CRIPTA M1: MONÓLITO JARDIM (Início → Meio)  •  VER M2"

	if menu_shop_badge:
		menu_shop_badge.text = "🪙 LOJA GALÁCTICA & CONQUISTAS  •  %d 🪙" % GameData.credits

	var stage_sub := "Fase 1 — Posto dos Sóis Gêmeos"
	if GameData.current_stage == 4:
		stage_sub = "Fase 4 — Forja Vulcânica de Mustafar!"
		menu_stage_badge.text = "🔥 FASE 4: FORJA VULCÂNICA (LAVA+AR) • TROCAR"
	elif GameData.current_stage == 3:
		stage_sub = "Fase 3 — Base Oceânica (Canais Aquáticos!)"
		menu_stage_badge.text = "★ FASE 3: BASE OCEÂNICA (ÁGUA+AR) • TROCAR"
	elif GameData.current_stage == 2:
		stage_sub = "Fase 2 — Invasão Total (Terra, Veículos & Ar!)"
		menu_stage_badge.text = "★ FASE 2: TEMPESTADE ORBITAL (TERRA+AR) • TROCAR"
	else:
		menu_stage_badge.text = "MAPA: FASE 1 — SÓIS GÊMEOS  •  PRÓXIMA FASE"

	var main_slots: Array
	var base_slots: Array
	if not is_m2:
		# Exact coordinates calibrated over menu_m1_crypt.png
		main_slots = [
			{"txt": "AVENTURA — FASES", "sub": stage_sub + " (Ver Mapa 4K)", "rect": Rect2(1148, 232, 496, 102), "rot": -4.0, "cb": _open_stage_selector},
			{"txt": "SOBREVIVÊNCIA", "sub": "Hordas Infinitas  •  Recorde: %d" % GameData.best_score, "rect": Rect2(1148, 376, 488, 102), "rot": -2.0, "cb": func(): _start_mode("SURVIVAL")},
			{"txt": "MINI-JOGOS", "sub": "Chuva Hadouken 2× — Ação Acelerada", "rect": Rect2(1148, 514, 482, 98), "rot": 0.0, "cb": func(): _start_mode("MINIGAME")},
			{"txt": "ALMANAQUE 4K", "sub": "9 Defensores (3 Evoluções) & 11 Invasores", "rect": Rect2(1148, 650, 476, 98), "rot": 2.0, "cb": _open_almanac},
		]
		base_slots = [
			{"txt": "OPÇÕES", "rect": Rect2(1042, 845, 174, 70), "rot": 3.0, "cb": _open_options},
			{"txt": "VER INTRO", "rect": Rect2(1244, 862, 196, 74), "rot": 3.5, "cb": _enter_intro},
			{"txt": "CAPA", "rect": Rect2(1462, 882, 194, 76), "rot": 4.0, "cb": _enter_title},
		]
	else:
		# Exact coordinates calibrated over menu_m2_holo.png
		main_slots = [
			{"txt": "AVENTURA — FASES", "sub": stage_sub + " (Ver Mapa 4K)", "rect": Rect2(1182, 138, 540, 108), "rot": -4.2, "cb": _open_stage_selector},
			{"txt": "SOBREVIVÊNCIA", "sub": "Hordas Infinitas  •  Recorde: %d" % GameData.best_score, "rect": Rect2(1196, 268, 514, 104), "rot": -2.8, "cb": func(): _start_mode("SURVIVAL")},
			{"txt": "MINI-JOGOS", "sub": "Chuva Hadouken 2× — Ação Acelerada", "rect": Rect2(1208, 392, 490, 102), "rot": -1.4, "cb": func(): _start_mode("MINIGAME")},
			{"txt": "ALMANAQUE 4K", "sub": "9 Defensores (3 Evoluções) & 11 Invasores", "rect": Rect2(1218, 516, 468, 94), "rot": 0.0, "cb": _open_almanac},
		]
		base_slots = [
			{"txt": "OPÇÕES", "rect": Rect2(1122, 866, 128, 62), "rot": 7.0, "cb": _open_options},
			{"txt": "INTRO", "rect": Rect2(1258, 892, 138, 64), "rot": 7.5, "cb": _enter_intro},
			{"txt": "CAPA", "rect": Rect2(1402, 918, 144, 66), "rot": 8.0, "cb": _enter_title},
		]

	for s in main_slots:
		menu_buttons_root.add_child(_make_crypt_slot_button(s["txt"], s["sub"], s["rect"], float(s["rot"]), is_m2, false, s["cb"]))
	for b in base_slots:
		menu_buttons_root.add_child(_make_crypt_slot_button(b["txt"], "", b["rect"], float(b["rot"]), is_m2, true, b["cb"]))


func _build_almanac_ui() -> void:
	almanac_panel = Control.new()
	almanac_panel.size = Vector2(1920, 1080)
	almanac_panel.visible = false
	ui_layer.add_child(almanac_panel)

	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.03, 0.07, 0.86)
	dim.size = Vector2(1920, 1080)
	almanac_panel.add_child(dim)

	var frame := PanelContainer.new()
	frame.position = Vector2(120, 70)
	frame.size = Vector2(1680, 940)
	frame.add_theme_stylebox_override("panel", _style_box(Color(0.05, 0.08, 0.14, 0.97), Color(0.42, 0.92, 0.68), 22, 3, 28, 22))
	almanac_panel.add_child(frame)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 16)
	frame.add_child(vb)

	var top_row := HBoxContainer.new()
	vb.add_child(top_row)

	var ttl := Label.new()
	ttl.text = "ALMANAQUE GALÁCTICO 4K — DEFENSORES, VEÍCULOS & MONSTROS"
	ttl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ttl.add_theme_font_override("font", font_display)
	ttl.add_theme_font_size_override("font_size", 42)
	ttl.add_theme_color_override("font_color", Color(0.98, 0.86, 0.42))
	top_row.add_child(ttl)

	var btn_close := _make_button("✕ FECHAR", 160, 48, Color(0.32, 0.12, 0.14), Color(1.0, 0.42, 0.36), 20)
	btn_close.pressed.connect(func():
		AudioMgr.play_sfx("click")
		almanac_panel.visible = false
	)
	top_row.add_child(btn_close)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(scroll)

	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 18)
	scroll.add_child(content)

	var h1 := Label.new()
	h1.text = "PLANTAS & GUARDIÕES DEFENSORES (10 — ATÉ 3 EVOLUÇÕES)"
	h1.add_theme_font_override("font", font_display)
	h1.add_theme_font_size_override("font_size", 30)
	h1.add_theme_color_override("font_color", Color(0.42, 0.98, 0.62))
	content.add_child(h1)

	var g_plants := GridContainer.new()
	g_plants.columns = 4
	g_plants.add_theme_constant_override("h_separation", 14)
	g_plants.add_theme_constant_override("v_separation", 14)
	content.add_child(g_plants)

	for pid in GameData.PLANT_ORDER:
		var p: Dictionary = GameData.PLANTS[pid]
		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(382, 200)
		card.add_theme_stylebox_override("panel", _style_box(Color(0.08, 0.13, 0.21), p["accent"], 14, 2, 14, 10))
		g_plants.add_child(card)
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 12)
		card.add_child(hb)
		var icon := TextureRect.new()
		icon.texture = _get_tex(p["texture"])
		icon.custom_minimum_size = Vector2(124, 150)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		hb.add_child(icon)
		var tv := VBoxContainer.new()
		tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tv.alignment = BoxContainer.ALIGNMENT_CENTER
		hb.add_child(tv)
		var nl := Label.new()
		nl.text = p["name"]
		nl.add_theme_font_size_override("font_size", 20)
		nl.add_theme_color_override("font_color", Color(1, 1, 1))
		tv.add_child(nl)
		var cl := Label.new()
		cl.text = "Custo: %d Sol | HP: %d" % [int(p["cost"]), int(p["hp"])]
		cl.add_theme_font_size_override("font_size", 15)
		cl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.38))
		tv.add_child(cl)
		var dl := Label.new()
		dl.text = p["desc"]
		dl.autowrap_mode = TextServer.AUTOWRAP_WORD
		dl.add_theme_font_size_override("font_size", 14)
		dl.add_theme_color_override("font_color", Color(0.80, 0.90, 0.96))
		tv.add_child(dl)

	var h2 := Label.new()
	h2.text = "INVASORES, VEÍCULOS, MONSTROS OCEÂNICOS & FORJA VULCÂNICA (14)"
	h2.add_theme_font_override("font", font_display)
	h2.add_theme_font_size_override("font_size", 30)
	h2.add_theme_color_override("font_color", Color(1.0, 0.45, 0.36))
	content.add_child(h2)

	var g_aliens := GridContainer.new()
	g_aliens.columns = 4
	g_aliens.add_theme_constant_override("h_separation", 12)
	g_aliens.add_theme_constant_override("v_separation", 12)
	content.add_child(g_aliens)

	for aid in ["trooper", "heavy", "bounty", "droid", "overlord", "walker", "tank", "mech_boss", "aqua_raider", "aqua_armored", "aqua_boss", "lava_trooper", "lava_tank", "lava_boss"]:
		var a: Dictionary = GameData.ALIENS[aid]
		var acard := PanelContainer.new()
		acard.custom_minimum_size = Vector2(304, 240)
		var bcol := Color(1.0, 0.25, 0.28) if bool(a["boss"]) else Color(0.95, 0.62, 0.28)
		acard.add_theme_stylebox_override("panel", _style_box(Color(0.11, 0.08, 0.14), bcol, 14, 2, 10, 10))
		g_aliens.add_child(acard)
		var avb := VBoxContainer.new()
		avb.alignment = BoxContainer.ALIGNMENT_CENTER
		acard.add_child(avb)
		var aicon := TextureRect.new()
		aicon.texture = _get_tex(a["texture"])
		aicon.custom_minimum_size = Vector2(130, 130)
		aicon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		aicon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		avb.add_child(aicon)
		var anl := Label.new()
		anl.text = a["name"]
		anl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		anl.add_theme_font_size_override("font_size", 18)
		anl.add_theme_color_override("font_color", Color(1, 1, 1))
		avb.add_child(anl)
		var asl := Label.new()
		asl.text = "HP: %d  •  Vel: %d" % [int(a["hp"]), int(a["speed"])]
		asl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		asl.add_theme_font_size_override("font_size", 14)
		asl.add_theme_color_override("font_color", bcol)
		avb.add_child(asl)


func _build_options_ui() -> void:
	options_panel = Control.new()
	options_panel.size = Vector2(1920, 1080)
	options_panel.visible = false
	ui_layer.add_child(options_panel)

	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.03, 0.07, 0.82)
	dim.size = Vector2(1920, 1080)
	options_panel.add_child(dim)

	var card := PanelContainer.new()
	card.position = Vector2(460, 120)
	card.size = Vector2(1000, 820)
	card.add_theme_stylebox_override("panel", _style_box(Color(0.06, 0.09, 0.16, 0.97), Color(0.95, 0.78, 0.34), 22, 3, 36, 26))
	options_panel.add_child(card)

	var vb := VBoxContainer.new()
	vb.name = "OptBox"
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 16)
	card.add_child(vb)


func _open_almanac() -> void:
	almanac_panel.visible = true


func _add_volume_slider(parent: VBoxContainer, label_prefix: String, init_val: float, on_change: Callable) -> void:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 18)
	parent.add_child(row)

	var lbl := Label.new()
	lbl.custom_minimum_size = Vector2(280, 36)
	lbl.text = "%s: %d%%" % [label_prefix, int(round(init_val * 100.0))]
	lbl.add_theme_font_size_override("font_size", 22)
	lbl.add_theme_color_override("font_color", Color(0.88, 0.95, 1.0))
	row.add_child(lbl)

	var sl := HSlider.new()
	sl.min_value = 0.0
	sl.max_value = 1.0
	sl.step = 0.05
	sl.value = init_val
	sl.custom_minimum_size = Vector2(460, 34)
	sl.value_changed.connect(func(v: float):
		lbl.text = "%s: %d%%" % [label_prefix, int(round(v * 100.0))]
		on_change.call(v)
		AudioMgr.apply_volumes()
		GameData.save_progress()
	)
	row.add_child(sl)


func _open_options() -> void:
	options_panel.visible = true
	var vb: VBoxContainer = options_panel.find_child("OptBox", true, false)
	for c in vb.get_children():
		c.queue_free()

	var ttl := Label.new()
	ttl.text = "🎚 OPÇÕES, ÁUDIO & DESEMPENHO DA GALÁXIA"
	ttl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ttl.add_theme_font_override("font", font_display)
	ttl.add_theme_font_size_override("font_size", 42)
	ttl.add_theme_color_override("font_color", Color(0.98, 0.84, 0.38))
	vb.add_child(ttl)

	_add_volume_slider(vb, "🎵 Volume Música", GameData.vol_bgm, func(v: float): GameData.vol_bgm = v)
	_add_volume_slider(vb, "💥 Volume Efeitos SFX", GameData.vol_sfx, func(v: float): GameData.vol_sfx = v)
	_add_volume_slider(vb, "🎙 Volume Vozes/Intro", GameData.vol_voice, func(v: float): GameData.vol_voice = v)

	var b_perf := _make_button("GRÁFICOS: " + ("MOBILE 60 FPS (LEVE)" if GameData.perf_mode else "4K ULTRA CINEMATOGRÁFICO"), 620, 56, Color(0.10, 0.24, 0.30), Color(0.35, 0.96, 0.85), 21)
	b_perf.pressed.connect(func():
		AudioMgr.play_sfx("click")
		GameData.perf_mode = not GameData.perf_mode
		if atmo_rect:
			atmo_rect.visible = not GameData.perf_mode
		GameData.save_progress()
		b_perf.text = "GRÁFICOS: " + ("MOBILE 60 FPS (LEVE)" if GameData.perf_mode else "4K ULTRA CINEMATOGRÁFICO")
	)
	vb.add_child(b_perf)

	var b_diff := _make_button("DIFICULDADE: " + GameData.difficulty, 620, 56, Color(0.12, 0.22, 0.36), Color(0.45, 0.88, 1.0), 21)
	b_diff.pressed.connect(func():
		AudioMgr.play_sfx("click")
		var order := ["NORMAL", "VETERANO", "GALACTICO"]
		GameData.difficulty = order[(order.find(GameData.difficulty) + 1) % order.size()]
		GameData.save_progress()
		b_diff.text = "DIFICULDADE: " + GameData.difficulty
	)
	vb.add_child(b_diff)

	var b_theme := _make_button("TEMA DO MENU CRIPTA: " + GameData.menu_theme_pref, 620, 56, Color(0.14, 0.24, 0.20), Color(0.45, 0.96, 0.62), 21)
	b_theme.pressed.connect(func():
		AudioMgr.play_sfx("click")
		var order := ["AUTO", "M1", "M2"]
		GameData.menu_theme_pref = order[(order.find(GameData.menu_theme_pref) + 1) % order.size()]
		GameData.save_progress()
		b_theme.text = "TEMA DO MENU CRIPTA: " + GameData.menu_theme_pref
		_refresh_menu_layout()
	)
	vb.add_child(b_theme)

	var b_audio := _make_button("ÁUDIO GERAL: " + ("MUDO" if GameData.muted else "LIGADO"), 620, 56, Color(0.22, 0.16, 0.28), Color(0.86, 0.56, 1.0), 21)
	b_audio.pressed.connect(func():
		var m := AudioMgr.toggle_mute()
		b_audio.text = "ÁUDIO GERAL: " + ("MUDO" if m else "LIGADO")
	)
	vb.add_child(b_audio)

	var b_close := _make_button("✓ CONCLUIR", 300, 58, Color(0.12, 0.48, 0.28), Color(0.45, 0.98, 0.62), 22)
	b_close.pressed.connect(func():
		AudioMgr.play_sfx("click")
		options_panel.visible = false
	)
	vb.add_child(b_close)


func _build_hud_ui() -> void:
	hud_panel = Control.new()
	hud_panel.size = Vector2(1920, 1080)
	hud_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_panel.visible = false
	ui_layer.add_child(hud_panel)

	# Top cinematic command tray
	var tray := PanelContainer.new()
	tray.position = Vector2(22, 12)
	tray.size = Vector2(1876, 134)
	tray.add_theme_stylebox_override("panel", _style_box(Color(0.05, 0.08, 0.14, 0.90), Color(0.45, 0.78, 0.92, 0.72), 18, 2))
	hud_panel.add_child(tray)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 4)
	tray.add_child(hb)

	# Hadouken Blue Energy Counter Box
	var sun_box := PanelContainer.new()
	sun_box.custom_minimum_size = Vector2(96, 114)
	sun_box.add_theme_stylebox_override("panel", _style_box(Color(0.04, 0.10, 0.18, 0.95), Color(0.28, 0.86, 1.0), 12, 2, 4, 4))
	hb.add_child(sun_box)

	var svb := VBoxContainer.new()
	svb.alignment = BoxContainer.ALIGNMENT_CENTER
	sun_box.add_child(svb)

	var s_icon := TextureRect.new()
	s_icon.texture = _get_tex("res://assets/sprites/props/prop_solar_orb.png")
	s_icon.custom_minimum_size = Vector2(50, 48)
	s_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	s_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	svb.add_child(s_icon)

	lbl_sun = Label.new()
	lbl_sun.text = "150"
	lbl_sun.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_sun.add_theme_font_size_override("font_size", 26)
	lbl_sun.add_theme_color_override("font_color", Color(0.55, 0.94, 1.0))
	svb.add_child(lbl_sun)

	# 10 Plant, Animal, Aquatic & Volcanic Defender Cards (1-9, 0)
	for i in range(GameData.PLANT_ORDER.size()):
		var pid: String = GameData.PLANT_ORDER[i]
		var pdata: Dictionary = GameData.PLANTS[pid]
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(95, 114)
		btn.tooltip_text = "%s (%d ⚡)\n%s" % [pdata["name"], int(pdata["cost"]), pdata["desc"]]
		btn.add_theme_stylebox_override("normal", _style_box(Color(0.09, 0.14, 0.22, 0.95), pdata["accent"], 10, 2, 3, 3))
		btn.add_theme_stylebox_override("hover", _style_box(Color(0.15, 0.23, 0.34, 0.98), Color(1, 1, 1), 10, 2, 3, 3))
		btn.add_theme_stylebox_override("pressed", _style_box(Color(0.18, 0.32, 0.28, 1.0), Color(1.0, 0.9, 0.35), 10, 3, 3, 3))
		btn.pressed.connect(_on_select_plant.bind(pid))
		hb.add_child(btn)

		var cv := VBoxContainer.new()
		cv.set_anchors_preset(Control.PRESET_FULL_RECT)
		cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.alignment = BoxContainer.ALIGNMENT_CENTER
		cv.add_theme_constant_override("separation", 1)
		btn.add_child(cv)

		var picon := TextureRect.new()
		picon.texture = _get_tex(pdata["texture"])
		picon.custom_minimum_size = Vector2(48, 48)
		picon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		picon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.add_child(picon)

		var key_lbl := "0" if i == 9 else str(i + 1)
		var pname := Label.new()
		pname.text = "%s.%s" % [key_lbl, pdata["short"]]
		pname.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		pname.add_theme_font_size_override("font_size", 10)
		pname.add_theme_color_override("font_color", Color(0.95, 0.98, 1.0))
		pname.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.add_child(pname)

		var pcost := Label.new()
		pcost.text = "⚡%d" % int(pdata["cost"])
		pcost.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		pcost.add_theme_font_size_override("font_size", 13)
		pcost.add_theme_color_override("font_color", Color(0.55, 0.94, 1.0))
		pcost.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.add_child(pcost)

		# Cooldown curtain
		var cd_curtain := ColorRect.new()
		cd_curtain.name = "Cooldown"
		cd_curtain.color = Color(0.02, 0.04, 0.08, 0.58)
		cd_curtain.size = Vector2(95, 0)
		cd_curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(cd_curtain)

		# Selection glow border
		var sel_rect := ReferenceRect.new()
		sel_rect.name = "SelectedBorder"
		sel_rect.size = Vector2(95, 114)
		sel_rect.border_color = Color(1.0, 0.92, 0.32, 1.0)
		sel_rect.border_width = 4.0
		sel_rect.editor_only = false
		sel_rect.visible = false
		sel_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(sel_rect)

		card_buttons[pid] = btn

	# Cosmic Plant Food button (hotkey F)!
	btn_food = _make_button("⚡ ADUBO\n1/3 (F)", 88, 114, Color(0.08, 0.28, 0.14), Color(0.45, 1.0, 0.58), 12)
	btn_food.tooltip_text = "ADUBO CÓSMICO (Tecla F)\nAplique em qualquer planta para disparar um ATAQUE SUPREMO de 3 segundos!"
	btn_food.pressed.connect(_toggle_food_mode)
	hb.add_child(btn_food)

	# Interactive MEGA HADOUKEN Special Bar Button (0->100%, hotkey H)!
	btn_mega = _make_button("☄ MEGA\n0% (H)", 96, 114, Color(0.05, 0.16, 0.28), Color(0.28, 0.88, 1.0), 12)
	btn_mega.tooltip_text = "MEGA COMETA HADOUKEN (Tecla H)\nQuando 100%, dispara um Cometa Gigante GRATUITO em câmera lenta!"
	btn_mega.pressed.connect(_trigger_mega_hadouken)
	hb.add_child(btn_mega)

	# Evolve 3-Stage button!
	btn_evolve = _make_button("⬆ EVOL\n(E)", 70, 114, Color(0.14, 0.24, 0.10), Color(0.42, 0.98, 0.56), 12)
	btn_evolve.pressed.connect(_toggle_evolve)
	hb.add_child(btn_evolve)

	# Shovel button
	btn_shovel = _make_button("⛏ PÁ\n(X)", 56, 114, Color(0.28, 0.14, 0.12), Color(0.96, 0.45, 0.36), 12)
	btn_shovel.pressed.connect(_toggle_shovel)
	hb.add_child(btn_shovel)

	# Mobile-friendly Auto-Comet Toggle Button!
	btn_auto = _make_button("🧲 AUTO\nOFF", 68, 114, Color(0.10, 0.16, 0.24), Color(0.48, 0.82, 0.98), 11)
	btn_auto.tooltip_text = "Auto-Coleta de Cometas, Créditos e Adubo (ideal para celular Android/iPhone!)"
	btn_auto.pressed.connect(func():
		AudioMgr.play_sfx("click", -4.0)
		GameData.auto_comet = not GameData.auto_comet
		GameData.save_progress()
		_update_hud()
	)
	hb.add_child(btn_auto)

	# Right utility panel (Score, Credits, Speed, Pause, Mute)
	var util_vb := VBoxContainer.new()
	util_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	util_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	util_vb.add_theme_constant_override("separation", 3)
	hb.add_child(util_vb)

	lbl_score = Label.new()
	lbl_score.text = "PTS: 0"
	lbl_score.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	lbl_score.add_theme_font_size_override("font_size", 18)
	lbl_score.add_theme_color_override("font_color", Color(0.98, 0.92, 0.55))
	util_vb.add_child(lbl_score)

	lbl_credits_hud = Label.new()
	lbl_credits_hud.text = "🪙 120"
	lbl_credits_hud.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	lbl_credits_hud.add_theme_font_size_override("font_size", 15)
	lbl_credits_hud.add_theme_color_override("font_color", Color(1.0, 0.86, 0.34))
	util_vb.add_child(lbl_credits_hud)

	lbl_wave = Label.new()
	lbl_wave.text = "F1 • 0/10"
	lbl_wave.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	lbl_wave.add_theme_font_size_override("font_size", 14)
	lbl_wave.add_theme_color_override("font_color", Color(0.70, 0.88, 1.0))
	util_vb.add_child(lbl_wave)

	var util_row := HBoxContainer.new()
	util_row.alignment = BoxContainer.ALIGNMENT_END
	util_row.add_theme_constant_override("separation", 8)
	util_vb.add_child(util_row)

	btn_speed = _make_button("1×", 64, 38, Color(0.12, 0.22, 0.36), Color(0.45, 0.85, 1.0), 17)
	btn_speed.pressed.connect(func():
		AudioMgr.play_sfx("click")
		game_speed = 2.0 if game_speed < 1.5 else 1.0
		btn_speed.text = "2×" if game_speed > 1.5 else "1×"
	)
	util_row.add_child(btn_speed)

	btn_mute = _make_button("🔊", 58, 38, Color(0.12, 0.22, 0.36), Color(0.45, 0.85, 1.0), 18)
	btn_mute.pressed.connect(func():
		var m := AudioMgr.toggle_mute()
		btn_mute.text = "🔇" if m else "🔊"
	)
	util_row.add_child(btn_mute)

	var btn_pause := _make_button("⏸", 58, 38, Color(0.24, 0.18, 0.10), Color(0.95, 0.78, 0.32), 18)
	btn_pause.pressed.connect(_toggle_pause)
	util_row.add_child(btn_pause)

	# Boss Health Bar (visible during Final Wave)
	boss_bar_box = PanelContainer.new()
	boss_bar_box.position = Vector2(540, 156)
	boss_bar_box.size = Vector2(840, 62)
	boss_bar_box.visible = false
	boss_bar_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boss_bar_box.add_theme_stylebox_override("panel", _style_box(Color(0.12, 0.03, 0.05, 0.92), Color(1.0, 0.22, 0.26), 12, 2, 20, 8))
	hud_panel.add_child(boss_bar_box)

	var bvb := VBoxContainer.new()
	bvb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boss_bar_box.add_child(bvb)

	boss_bar_lbl = Label.new()
	boss_bar_lbl.text = "⚔ CHEFE: LORDE SOMBRIO DAS GALÁXIAS"
	boss_bar_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_bar_lbl.add_theme_font_size_override("font_size", 18)
	boss_bar_lbl.add_theme_color_override("font_color", Color(1.0, 0.78, 0.78))
	bvb.add_child(boss_bar_lbl)

	var b_bg := ColorRect.new()
	b_bg.color = Color(0.20, 0.05, 0.08, 1.0)
	b_bg.custom_minimum_size = Vector2(800, 16)
	bvb.add_child(b_bg)

	boss_bar_fill = ColorRect.new()
	boss_bar_fill.color = Color(1.0, 0.18, 0.22, 1.0)
	boss_bar_fill.size = Vector2(800, 16)
	b_bg.add_child(boss_bar_fill)

	# Cinematic Wave Banner
	banner_box = PanelContainer.new()
	banner_box.position = Vector2(360, 460)
	banner_box.size = Vector2(1200, 110)
	banner_box.visible = false
	banner_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	banner_box.add_theme_stylebox_override("panel", _style_box(Color(0.06, 0.03, 0.08, 0.90), Color(1.0, 0.35, 0.22), 18, 3))
	hud_panel.add_child(banner_box)

	lbl_banner = Label.new()
	lbl_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_banner.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl_banner.add_theme_font_size_override("font_size", 36)
	banner_box.add_child(lbl_banner)

	# Bottom-Right PvZ Wave Progress Bar with Flags
	var prog_box := PanelContainer.new()
	prog_box.position = Vector2(1430, 1022)
	prog_box.size = Vector2(462, 44)
	prog_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prog_box.add_theme_stylebox_override("panel", _style_box(Color(0.05, 0.08, 0.14, 0.88), Color(0.55, 0.82, 0.95), 10, 2))
	hud_panel.add_child(prog_box)

	var p_inner := Control.new()
	p_inner.custom_minimum_size = Vector2(440, 28)
	prog_box.add_child(p_inner)

	var p_bg := ColorRect.new()
	p_bg.color = Color(0.12, 0.16, 0.24)
	p_bg.position = Vector2(110, 9)
	p_bg.size = Vector2(318, 12)
	p_inner.add_child(p_bg)

	progress_fill = ColorRect.new()
	progress_fill.color = Color(0.32, 0.94, 0.56)
	progress_fill.position = Vector2(110, 9)
	progress_fill.size = Vector2(0, 12)
	p_inner.add_child(progress_fill)

	var plbl := Label.new()
	plbl.text = "PROGRESSO"
	plbl.position = Vector2(8, 3)
	plbl.add_theme_font_size_override("font_size", 15)
	plbl.add_theme_color_override("font_color", Color(0.86, 0.94, 1.0))
	p_inner.add_child(plbl)

	# Flag markers at 50% (Wave 5) and 100% (Wave 10)
	for frac in [0.5, 1.0]:
		var flag := ColorRect.new()
		flag.color = Color(1.0, 0.28, 0.24)
		flag.position = Vector2(110 + 318 * frac - 4, 2)
		flag.size = Vector2(8, 22)
		p_inner.add_child(flag)


func _build_radial_ui() -> void:
	# Floating Quick Action Menu directly above any tapped/clicked plant (PC + Mobile friendly!)
	radial_panel = PanelContainer.new()
	radial_panel.visible = false
	radial_panel.add_theme_stylebox_override("panel", _style_box(Color(0.04, 0.08, 0.14, 0.95), Color(0.38, 0.95, 1.0), 16, 3, 10, 8))
	ui_layer.add_child(radial_panel)
	var hb := HBoxContainer.new()
	hb.name = "RadialBox"
	hb.add_theme_constant_override("separation", 8)
	radial_panel.add_child(hb)


func _open_radial_for_cell(row: int, col: int) -> void:
	if row < 0 or col < 0 or grid.is_empty() or grid[row][col] == null:
		_close_radial()
		return
	var p: Dictionary = grid[row][col]
	radial_target_cell = Vector2i(col, row)
	var hb: HBoxContainer = radial_panel.get_node("RadialBox")
	for c in hb.get_children():
		c.queue_free()

	var pdata: Dictionary = GameData.PLANTS[p["id"]]
	var cur_lv: int = int(p.get("level", 1))
	var has_next: bool = pdata.has("evolutions") and cur_lv < pdata["evolutions"].size()
	var evo_cost: int = 125 if cur_lv == 1 else 225
	var b_ev := _make_button(("⬆ EVOL %d⚡" % evo_cost) if has_next else "★ MÁX", 128, 46, Color(0.12, 0.34, 0.16) if has_next else Color(0.16, 0.18, 0.22), Color(0.45, 0.98, 0.58), 15)
	b_ev.disabled = not has_next
	b_ev.pressed.connect(func():
		_try_evolve_plant(row, col)
		_close_radial()
	)
	hb.add_child(b_ev)

	var b_fd := _make_button("⚡ ADUBO (%d)" % plant_food_count, 134, 46, Color(0.10, 0.36, 0.20) if plant_food_count > 0 else Color(0.16, 0.18, 0.22), Color(0.96, 0.92, 0.36), 15)
	b_fd.disabled = (plant_food_count <= 0)
	b_fd.pressed.connect(func():
		_apply_plant_food(row, col)
		_close_radial()
	)
	hb.add_child(b_fd)

	var b_rm := _make_button("⛏ PÁ", 78, 46, Color(0.36, 0.14, 0.14), Color(1.0, 0.42, 0.36), 15)
	b_rm.pressed.connect(func():
		_remove_plant_at(row, col)
		_close_radial()
	)
	hb.add_child(b_rm)

	var wpos: Vector2 = p["pos"]
	radial_panel.position = Vector2(clampf(wpos.x - 188.0, 24.0, 1510.0), clampf(wpos.y - 138.0, 162.0, 960.0))
	radial_panel.visible = true


func _close_radial() -> void:
	radial_target_cell = Vector2i(-1, -1)
	if radial_panel:
		radial_panel.visible = false


func _build_guardian_and_boss_ui() -> void:
	# 1. Guardian Portrait Tactical Tip Bubble (Crazy Dave sci-fi style!)
	guardian_panel = PanelContainer.new()
	guardian_panel.position = Vector2(24, 900)
	guardian_panel.size = Vector2(880, 156)
	guardian_panel.visible = false
	guardian_panel.add_theme_stylebox_override("panel", _style_box(Color(0.04, 0.08, 0.16, 0.94), Color(0.36, 0.92, 1.0), 18, 3, 14, 12))
	ui_layer.add_child(guardian_panel)

	var ghb := HBoxContainer.new()
	ghb.add_theme_constant_override("separation", 16)
	guardian_panel.add_child(ghb)

	var gpic := TextureRect.new()
	gpic.texture = _get_tex("res://assets/ui/guardian_portrait.png")
	gpic.custom_minimum_size = Vector2(126, 126)
	gpic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	gpic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ghb.add_child(gpic)

	var gvb := VBoxContainer.new()
	gvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gvb.alignment = BoxContainer.ALIGNMENT_CENTER
	gvb.add_theme_constant_override("separation", 6)
	ghb.add_child(gvb)

	guardian_lbl = Label.new()
	guardian_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	guardian_lbl.add_theme_font_size_override("font_size", 19)
	guardian_lbl.add_theme_color_override("font_color", Color(0.95, 0.98, 1.0))
	gvb.add_child(guardian_lbl)

	var gok := _make_button("ENTENDIDO! ▶", 170, 38, Color(0.10, 0.38, 0.24), Color(0.45, 0.98, 0.62), 16)
	gok.pressed.connect(func():
		AudioMgr.play_sfx("click", -4.0)
		guardian_panel.visible = false
		guardian_tip_timer = 0.0
	)
	gvb.add_child(gok)

	# 2. Dramatic Boss Entrance Cut-in Card
	boss_intro_panel = PanelContainer.new()
	boss_intro_panel.position = Vector2(440, 290)
	boss_intro_panel.size = Vector2(1040, 340)
	boss_intro_panel.visible = false
	boss_intro_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boss_intro_panel.add_theme_stylebox_override("panel", _style_box(Color(0.10, 0.02, 0.04, 0.95), Color(1.0, 0.28, 0.18), 22, 4, 24, 18))
	ui_layer.add_child(boss_intro_panel)

	var bhb := HBoxContainer.new()
	bhb.add_theme_constant_override("separation", 24)
	boss_intro_panel.add_child(bhb)

	boss_intro_img = TextureRect.new()
	boss_intro_img.custom_minimum_size = Vector2(280, 280)
	boss_intro_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	boss_intro_img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	bhb.add_child(boss_intro_img)

	var bvb := VBoxContainer.new()
	bvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bvb.alignment = BoxContainer.ALIGNMENT_CENTER
	bvb.add_theme_constant_override("separation", 10)
	bhb.add_child(bvb)

	var btag := Label.new()
	btag.text = "⚠ ALERTA MÁXIMO — CHEFE GALÁCTICO EM APROXIMAÇÃO ⚠"
	btag.add_theme_font_size_override("font_size", 20)
	btag.add_theme_color_override("font_color", Color(1.0, 0.72, 0.28))
	bvb.add_child(btag)

	boss_intro_name = Label.new()
	boss_intro_name.add_theme_font_override("font", font_display)
	boss_intro_name.add_theme_font_size_override("font_size", 50)
	boss_intro_name.add_theme_color_override("font_color", Color(1.0, 0.36, 0.24))
	bvb.add_child(boss_intro_name)

	boss_intro_sub = Label.new()
	boss_intro_sub.autowrap_mode = TextServer.AUTOWRAP_WORD
	boss_intro_sub.add_theme_font_size_override("font_size", 22)
	boss_intro_sub.add_theme_color_override("font_color", Color(0.94, 0.96, 1.0))
	bvb.add_child(boss_intro_sub)

	# 3. Golden Achievement Unlocked Toast (bottom-right above progress bar)
	ach_toast_panel = PanelContainer.new()
	ach_toast_panel.position = Vector2(1310, 938)
	ach_toast_panel.size = Vector2(582, 74)
	ach_toast_panel.visible = false
	ach_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ach_toast_panel.add_theme_stylebox_override("panel", _style_box(Color(0.14, 0.10, 0.02, 0.95), Color(1.0, 0.86, 0.28), 14, 3, 14, 8))
	ui_layer.add_child(ach_toast_panel)

	ach_toast_lbl = Label.new()
	ach_toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ach_toast_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	ach_toast_lbl.add_theme_font_size_override("font_size", 19)
	ach_toast_lbl.add_theme_color_override("font_color", Color(1.0, 0.92, 0.42))
	ach_toast_panel.add_child(ach_toast_lbl)


func _show_guardian_tip(stage_num: int) -> void:
	if guardian_panel == null:
		return
	guardian_lbl.text = str(GameData.GUARDIAN_TIPS.get(stage_num, GameData.GUARDIAN_TIPS[1]))
	guardian_panel.visible = true
	guardian_tip_timer = 7.5


func _show_boss_intro(aid: String) -> void:
	if boss_intro_panel == null or not GameData.ALIENS.has(aid):
		return
	var ad: Dictionary = GameData.ALIENS[aid]
	boss_intro_img.texture = _get_tex(ad["texture"])
	boss_intro_name.text = str(ad["name"]).to_upper()
	var tip := "Use Supernova, Mega Hadouken (H) e Adubo Cósmico (F)!"
	if bool(ad.get("heat_shield", false)):
		tip = "ESCUDO DE CALOR ATIVO! Use Crio-Flor, Guardião Oceânico ou Mega Hadouken para quebrar a armadura!"
	boss_intro_sub.text = tip
	boss_intro_panel.visible = true
	boss_intro_timer = 3.6
	AudioMgr.play_sfx("boss_siren", -1.5, 0.0)


func _notify_achievement(aid: String) -> void:
	if GameData.unlock_achievement(aid):
		var ad: Dictionary = GameData.ACHIEVEMENT_DEFS[aid]
		ach_toast_lbl.text = "🏆 CONQUISTA: %s (+%d 🪙)" % [ad["name"], int(ad["reward"])]
		ach_toast_panel.visible = true
		ach_toast_timer = 4.2
		AudioMgr.play_sfx("victory", -5.0, 0.05)


func _build_modal_ui() -> void:
	modal_panel = Control.new()
	modal_panel.size = Vector2(1920, 1080)
	modal_panel.visible = false
	ui_layer.add_child(modal_panel)

	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.03, 0.07, 0.78)
	dim.size = Vector2(1920, 1080)
	modal_panel.add_child(dim)

	var card := PanelContainer.new()
	card.name = "ModalCard"
	card.position = Vector2(540, 260)
	card.size = Vector2(840, 520)
	card.add_theme_stylebox_override("panel", _style_box(Color(0.06, 0.09, 0.16, 0.96), Color(0.95, 0.78, 0.34), 22, 3))
	modal_panel.add_child(card)

	var vb := VBoxContainer.new()
	vb.name = "ModalBox"
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 22)
	card.add_child(vb)


func _show_modal(title_txt: String, body_txt: String, accent: Color, is_pause: bool = false) -> void:
	modal_panel.visible = true
	var card: PanelContainer = modal_panel.get_node("ModalCard")
	card.add_theme_stylebox_override("panel", _style_box(Color(0.06, 0.09, 0.16, 0.96), accent, 22, 3))
	var vb: VBoxContainer = card.get_node("ModalBox")
	for c in vb.get_children():
		c.queue_free()

	var t := Label.new()
	t.text = title_txt
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override("font_size", 44)
	t.add_theme_color_override("font_color", accent)
	vb.add_child(t)

	var b := Label.new()
	b.text = body_txt
	b.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.autowrap_mode = TextServer.AUTOWRAP_WORD
	b.custom_minimum_size = Vector2(740, 0)
	b.add_theme_font_size_override("font_size", 23)
	b.add_theme_color_override("font_color", Color(0.90, 0.94, 1.0))
	vb.add_child(b)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 20)
	vb.add_child(row)

	if is_pause:
		var btn_res := _make_button("▶ CONTINUAR", 220, 62, Color(0.12, 0.46, 0.28), Color(0.45, 0.95, 0.62), 20)
		btn_res.pressed.connect(func():
			AudioMgr.play_sfx("click")
			_toggle_pause()
		)
		row.add_child(btn_res)

		var btn_opt := _make_button("🎚 OPÇÕES", 170, 62, Color(0.16, 0.22, 0.34), Color(0.95, 0.82, 0.35), 20)
		btn_opt.pressed.connect(func():
			AudioMgr.play_sfx("click")
			_open_options()
		)
		row.add_child(btn_opt)

	var btn_retry := _make_button("↻ JOGAR NOVAMENTE", 260, 62, Color(0.16, 0.34, 0.52), Color(0.48, 0.85, 1.0), 21)
	btn_retry.pressed.connect(func():
		AudioMgr.play_sfx("click")
		modal_panel.visible = false
		_start_stage1()
	)
	row.add_child(btn_retry)

	var btn_menu := _make_button("⌂ MENU CRIPTA", 230, 62, Color(0.24, 0.16, 0.12), Color(0.95, 0.72, 0.35), 21)
	btn_menu.pressed.connect(func():
		AudioMgr.play_sfx("click")
		modal_panel.visible = false
		_enter_menu()
	)
	row.add_child(btn_menu)


func _enter_splash() -> void:
	state = State.SPLASH
	splash_panel.visible = true
	intro_panel.visible = false
	title_panel.visible = false
	menu_panel.visible = false
	stage_select_panel.visible = false
	hud_panel.visible = false
	modal_panel.visible = false
	almanac_panel.visible = false
	options_panel.visible = false
	var tw := create_tween()
	splash_panel.modulate.a = 0.0
	tw.tween_property(splash_panel, "modulate:a", 1.0, 0.55)
	tw.tween_interval(1.25)
	tw.tween_property(splash_panel, "modulate:a", 0.0, 0.45)
	tw.tween_callback(_enter_intro)


func _enter_intro() -> void:
	state = State.INTRO
	intro_time = 0.0
	_clear_world()
	splash_panel.visible = false
	intro_panel.visible = true
	title_panel.visible = false
	menu_panel.visible = false
	stage_select_panel.visible = false
	hud_panel.visible = false
	modal_panel.visible = false
	almanac_panel.visible = false
	options_panel.visible = false
	ghost_sprite.visible = false
	intro_img_a.texture = _get_tex("res://assets/intro/intro_act1.png")
	intro_img_b.modulate.a = 0.0
	_update_intro_visuals(0.0)
	AudioMgr.play_bgm("bgm_title")
	AudioMgr.play_voice("intro_narration")


func _update_intro_visuals(dt: float) -> void:
	intro_time += dt
	intro_prog_fill.size.x = 1920.0 * clampf(intro_time / INTRO_DURATION, 0.0, 1.0)
	if intro_time < 6.8:
		var u := intro_time / 6.8
		intro_img_a.texture = _get_tex("res://assets/intro/intro_act1.png")
		intro_img_a.scale = Vector2.ONE * lerpf(1.0, 1.09, u)
		intro_img_a.position = Vector2(lerpf(0.0, -24.0, u), lerpf(0.0, -14.0, u))
		intro_img_b.modulate.a = clampf((intro_time - 6.0) / 0.8, 0.0, 1.0)
		if intro_img_b.modulate.a > 0.01:
			intro_img_b.texture = _get_tex("res://assets/intro/intro_act2.png")
		intro_act_lbl.text = "ATO I — O GUARDIÃO E AS PLANTAS DO JARDIM"
		intro_sub_lbl.text = "No posto avançado dos Sóis Gêmeos, o guardião da casa e suas três plantas erguem os olhos para o céu em chamas..."
	elif intro_time < 13.6:
		var u := (intro_time - 6.8) / 6.8
		intro_img_a.texture = _get_tex("res://assets/intro/intro_act2.png")
		intro_img_a.scale = Vector2.ONE * lerpf(1.08, 1.0, u)
		intro_img_a.position = Vector2(lerpf(-18.0, 18.0, u), lerpf(-16.0, 10.0, u))
		intro_img_b.modulate.a = clampf((intro_time - 12.8) / 0.8, 0.0, 1.0)
		if intro_img_b.modulate.a > 0.01:
			intro_img_b.texture = _get_tex("res://assets/intro/intro_act3.png")
		intro_act_lbl.text = "ATO II — A FROTA INVASORA SE APROXIMA"
		intro_sub_lbl.text = "Quatro naves inimigas rasgam as nuvens alaranjadas e descem sobre o deserto!"
	elif intro_time < INTRO_DURATION:
		var u := (intro_time - 13.6) / (INTRO_DURATION - 13.6)
		intro_img_a.texture = _get_tex("res://assets/intro/intro_act3.png")
		intro_img_a.scale = Vector2.ONE * lerpf(1.0, 1.11, u)
		intro_img_a.position = Vector2(lerpf(16.0, -28.0, u), lerpf(0.0, -10.0, u))
		intro_img_b.modulate.a = 0.0
		intro_act_lbl.text = "ATO III — DESEMBARQUE ALIENÍGENA"
		intro_sub_lbl.text = "As rampas se abrem e legiões alienígenas marcham sob o comando do Lorde Sombrio. Apenas nossas plantas podem defender a casa!"
	else:
		AudioMgr.stop_voice()
		_enter_title()


func _enter_title() -> void:
	state = State.TITLE
	vine_anim_time = 0.0
	_clear_world()
	splash_panel.visible = false
	intro_panel.visible = false
	title_panel.visible = true
	menu_panel.visible = false
	stage_select_panel.visible = false
	hud_panel.visible = false
	modal_panel.visible = false
	almanac_panel.visible = false
	options_panel.visible = false
	ghost_sprite.visible = false
	_update_title_vine(0.0)
	AudioMgr.play_bgm("bgm_title")
	AudioMgr.play_sfx("vine_grow", -2.0, 0.0)


func _enter_menu() -> void:
	state = State.MENU
	_clear_world()
	splash_panel.visible = false
	intro_panel.visible = false
	title_panel.visible = false
	menu_panel.visible = true
	stage_select_panel.visible = false
	hud_panel.visible = false
	modal_panel.visible = false
	almanac_panel.visible = false
	options_panel.visible = false
	ghost_sprite.visible = false
	_refresh_menu_layout()
	AudioMgr.play_bgm("bgm_title")


func _start_mode(mode_name: String) -> void:
	GameData.game_mode = mode_name
	if mode_name == "ADVENTURE" and not pre_match_seen_this_run:
		pre_match_seen_this_run = true
		_enter_pre_match_video()
	else:
		_start_stage1()


func _enter_pre_match_video() -> void:
	state = State.PRE_MATCH
	intro_time = 0.0
	pre_match_boom_played = false
	_clear_world()
	splash_panel.visible = false
	intro_panel.visible = true
	title_panel.visible = false
	menu_panel.visible = false
	stage_select_panel.visible = false
	hud_panel.visible = false
	modal_panel.visible = false
	almanac_panel.visible = false
	options_panel.visible = false
	ghost_sprite.visible = false
	intro_prog_fill.color = Color(0.28, 0.88, 1.0, 0.98)
	intro_img_a.texture = _get_tex("res://assets/intro/pre_act1.png")
	intro_img_b.modulate.a = 0.0
	_update_pre_match_visuals(0.0)
	AudioMgr.play_bgm("bgm_title")
	AudioMgr.play_voice("hadouken_narration")


func _update_pre_match_visuals(dt: float) -> void:
	intro_time += dt
	intro_prog_fill.size.x = 1920.0 * clampf(intro_time / PRE_MATCH_DURATION, 0.0, 1.0)
	if intro_time < 5.0:
		var u := intro_time / 5.0
		intro_img_a.texture = _get_tex("res://assets/intro/pre_act1.png")
		intro_img_a.scale = Vector2.ONE * lerpf(1.0, 1.12, u)
		intro_img_a.position = Vector2(lerpf(12.0, -24.0, u), lerpf(-8.0, 12.0, u))
		intro_img_b.modulate.a = clampf((intro_time - 4.35) / 0.65, 0.0, 1.0)
		if intro_img_b.modulate.a > 0.01:
			intro_img_b.texture = _get_tex("res://assets/intro/pre_act2.png")
		intro_act_lbl.text = "COMETA HADOUKEN — O PODER CAI DO CÉU"
		intro_act_lbl.add_theme_color_override("font_color", Color(0.45, 0.92, 1.0))
		intro_sub_lbl.text = "Um cometa de energia azul Hadouken rasga o céu direto em direção ao Girassol da fazenda!"
	elif intro_time < 9.6:
		if not pre_match_boom_played:
			pre_match_boom_played = true
			AudioMgr.play_sfx("explosion", -2.0, 0.04)
		var u := (intro_time - 5.0) / 4.6
		intro_img_a.texture = _get_tex("res://assets/intro/pre_act2.png")
		var shake := maxf(0.0, 1.0 - u * 2.2) * 14.0
		intro_img_a.scale = Vector2.ONE * lerpf(1.14, 1.03, u)
		intro_img_a.position = Vector2(randf_range(-shake, shake), randf_range(-shake, shake))
		intro_img_b.modulate.a = clampf((intro_time - 8.9) / 0.7, 0.0, 1.0)
		if intro_img_b.modulate.a > 0.01:
			intro_img_b.texture = _get_tex("res://assets/intro/pre_act3.png")
		intro_act_lbl.text = "IMPACTO ELÉTRICO NA FAZENDA!"
		intro_sub_lbl.text = "Uma explosão cinematográfica de raios azuis envolve todo o jardim!"
	elif intro_time < PRE_MATCH_DURATION:
		var u := (intro_time - 9.6) / (PRE_MATCH_DURATION - 9.6)
		intro_img_a.texture = _get_tex("res://assets/intro/pre_act3.png")
		intro_img_a.scale = Vector2.ONE * lerpf(1.0, 1.09, u)
		intro_img_a.position = Vector2(0.0, lerpf(6.0, -10.0, u))
		intro_img_b.modulate.a = 0.0
		intro_act_lbl.text = "DESPERTAR DO SUPER GIRASSOL HADOUKEN!"
		intro_sub_lbl.text = "Agora cercado por uma aura cintilante de energia Hadouken azul, o Super Girassol entra em batalha!"
	else:
		AudioMgr.stop_voice()
		intro_prog_fill.color = Color(0.22, 1.0, 0.45, 0.95)
		_start_stage1()


func _clear_world() -> void:
	for c in world_layer.get_children():
		c.queue_free()
	grid.clear()
	plants.clear()
	aliens.clear()
	projectiles.clear()
	suns.clear()
	mowers.clear()
	fx_particles.clear()
	vfx_explosions.clear()
	coin_drops.clear()
	food_drops.clear()
	floating_texts.clear()
	air_units.clear()
	parachutes.clear()
	air_bombs.clear()
	comet_strikes.clear()
	wreck_fires.clear()
	spawn_queue.clear()
	boss_active = {}
	_close_radial()
	if shop_panel:
		shop_panel.visible = false
	if guardian_panel:
		guardian_panel.visible = false
	if boss_intro_panel:
		boss_intro_panel.visible = false
	if boss_bar_box:
		boss_bar_box.visible = false


func _start_stage1() -> void:
	_clear_world()
	state = State.PLAYING
	if atmo_rect:
		atmo_rect.visible = not GameData.perf_mode
	# Load correct 4K arena texture for Stage 1, 2, 3 or 4!
	var bg_path := "res://assets/backgrounds/stage1_arena_4k.png"
	if GameData.current_stage == 2:
		bg_path = "res://assets/backgrounds/stage2_arena_4k.png"
	elif GameData.current_stage == 3:
		bg_path = "res://assets/backgrounds/stage3_arena_4k.png"
	elif GameData.current_stage == 4:
		bg_path = "res://assets/backgrounds/stage4_arena_4k.png"
	var arena_tex := _get_tex(bg_path)
	if arena_tex:
		arena_sprite.texture = arena_tex
		arena_sprite.scale = Vector2(1920.0 / float(arena_tex.get_width()), 1080.0 / float(arena_tex.get_height()))

	# Update animated Water Canals (Stage 3) OR Molten Lava Rifts (Stage 4) on Rows 1 and 3!
	for wi in range(water_canal_polys.size()):
		var wpoly: Polygon2D = water_canal_polys[wi]
		if (GameData.current_stage == 3 or GameData.current_stage == 4) and wi < GameData.STAGE3_WATER_ROWS.size():
			var wrow: int = int(GameData.STAGE3_WATER_ROWS[wi])
			var y0 := GameData.row_edge_y(float(wrow))
			var y1 := GameData.row_edge_y(float(wrow + 1))
			var b0 := GameData.y_to_x_bounds(y0)
			var b1 := GameData.y_to_x_bounds(y1)
			wpoly.polygon = PackedVector2Array([
				Vector2(b0.x + 2.0, y0 + 2.0),
				Vector2(b0.y - 2.0, y0 + 2.0),
				Vector2(b1.y - 2.0, y1 - 2.0),
				Vector2(b1.x + 2.0, y1 - 2.0),
			])
			var wmat: ShaderMaterial = wpoly.material
			if wmat:
				wmat.shader = shader_lava if GameData.current_stage == 4 else shader_ocean
			wpoly.visible = not GameData.perf_mode
		else:
			wpoly.visible = false

	splash_panel.visible = false
	intro_panel.visible = false
	title_panel.visible = false
	menu_panel.visible = false
	stage_select_panel.visible = false
	shop_panel.visible = false
	hud_panel.visible = true
	modal_panel.visible = false
	almanac_panel.visible = false
	options_panel.visible = false
	game_speed = 1.0
	btn_speed.text = "1×"
	score = 0
	var base_sun := 300 if GameData.current_stage == 4 else (275 if GameData.current_stage == 3 else (250 if (GameData.game_mode == "MINIGAME" or GameData.current_stage == 2) else 150))
	sun_energy = base_sun + int(GameData.upgrades.get("start_sun", 0)) * 50
	selected_plant = ""
	shovel_mode = false
	evolve_mode = false
	food_mode = false
	plant_food_count = mini(GameData.get_max_food_slots(), 1 + int(GameData.upgrades.get("cosmic_belt", 0)))
	mega_charge = 0.0
	slowmo_timer = 0.0
	wave_index = 0
	wave_timer = 7.0
	stage_elapsed = 0.0
	sky_sun_timer = 4.2
	aliens_killed = 0
	plants_planted = 0

	for r in range(GameData.ROWS):
		var row_arr := []
		for c in range(GameData.COLS):
			row_arr.append(null)
		grid.append(row_arr)

	for pid in GameData.PLANT_ORDER:
		cooldowns[pid] = 0.0

	# Spawn 5 Base Defense Hover-Mower Drones aligned along the perspective left border of the lawn
	for r in range(GameData.ROWS):
		var m_node := Node2D.new()
		var cy := GameData.row_center_y(r)
		var b := GameData.y_to_x_bounds(cy)
		var dsc := GameData.row_depth_scale(r)
		var pos := Vector2(b.x - 54.0 * dsc, cy + 8.0)
		m_node.position = pos
		m_node.z_index = int(pos.y)
		var sh := _make_shadow(90.0 * dsc, 24.0 * dsc)
		sh.position = Vector2(0, 22 * dsc)
		m_node.add_child(sh)
		var sp := Sprite2D.new()
		sp.texture = _get_tex("res://assets/sprites/props/prop_hover_mower.png")
		sp.scale = Vector2(0.22 * dsc, 0.22 * dsc)
		var rim_m := Color(1.0, 0.85, 0.25, 0.9) if int(GameData.upgrades.get("super_mowers", 0)) > 0 else Color(0.35, 0.92, 1.0, 0.72)
		sp.material = _make_25d_mat("res://assets/sprites/props/prop_hover_mower_n.png", rim_m, 0.005, 4.0)
		m_node.add_child(sp)
		world_layer.add_child(m_node)
		mowers.append({"row": r, "x": pos.x, "y": pos.y, "left_edge": b.x, "active": false, "spent": false, "node": m_node, "sprite": sp})

	var mode_banner := "FASE 1 — DEFENDA O POSTO DOS SÓIS GÊMEOS!"
	var b_col := Color(0.48, 0.96, 0.65)
	if GameData.current_stage == 2:
		mode_banner = "FASE 2 — TEMPESTADE ORBITAL: TERRA, VEÍCULOS & AR!"
		b_col = Color(0.45, 0.92, 1.0)
	elif GameData.current_stage == 3:
		mode_banner = "FASE 3 — BASE OCEÂNICA: CANAIS AQUÁTICOS & LEVIATÃ!"
		b_col = Color(0.24, 0.98, 0.88)
	elif GameData.current_stage == 4:
		mode_banner = "FASE 4 — FORJA VULCÂNICA DE MUSTAFAR: LAVA & METEOROS!"
		b_col = Color(1.0, 0.46, 0.16)
	if GameData.game_mode == "SURVIVAL":
		mode_banner = "SOBREVIVÊNCIA INFINITA — RESISTA O MÁXIMO QUE PUDER!"
	elif GameData.game_mode == "MINIGAME":
		mode_banner = "MINI-JOGO: CHUVA HADOUKEN 2× — ENERGIA DOBRADA!"
	_show_banner(mode_banner, b_col, 3.2)
	_show_guardian_tip(GameData.current_stage)
	var bgm_key := "bgm_stage4" if GameData.current_stage == 4 else ("bgm_stage3" if GameData.current_stage == 3 else ("bgm_stage2" if GameData.current_stage == 2 else "bgm_stage1"))
	AudioMgr.play_bgm(bgm_key)
	_update_hud()


func _make_shadow(w: float, h: float) -> Polygon2D:
	var poly := Polygon2D.new()
	var pts := PackedVector2Array()
	for i in range(16):
		var ang := TAU * float(i) / 16.0
		pts.append(Vector2(cos(ang) * w * 0.5, sin(ang) * h * 0.5))
	poly.polygon = pts
	poly.color = Color(0.0, 0.0, 0.0, 0.44)
	return poly


func _show_banner(txt: String, col: Color, dur: float = 3.2) -> void:
	banner_text = txt
	banner_color = col
	banner_timer = dur
	banner_box.visible = true
	lbl_banner.text = txt
	lbl_banner.add_theme_color_override("font_color", col)
	banner_box.add_theme_stylebox_override("panel", _style_box(Color(0.05, 0.04, 0.09, 0.92), col, 18, 3))


func _on_select_plant(pid: String) -> void:
	if state != State.PLAYING:
		return
	var pdata: Dictionary = GameData.PLANTS[pid]
	if cooldowns.get(pid, 0.0) > 0.0 or sun_energy < int(pdata["cost"]):
		return
	AudioMgr.play_sfx("click", -6.0)
	shovel_mode = false
	evolve_mode = false
	food_mode = false
	_close_radial()
	if selected_plant == pid:
		selected_plant = ""
		ghost_sprite.visible = false
	else:
		selected_plant = pid
		ghost_sprite.texture = _get_tex(pdata["texture"])
		ghost_sprite.scale = Vector2(0.24, 0.24)
	_update_hud()


func _toggle_food_mode() -> void:
	if state != State.PLAYING:
		return
	if plant_food_count <= 0:
		_spawn_floating_text("SEM ADUBO CÓSMICO!", Vector2(960.0, 210.0), Color(1.0, 0.55, 0.35))
		return
	AudioMgr.play_sfx("click", -6.0)
	selected_plant = ""
	shovel_mode = false
	evolve_mode = false
	_close_radial()
	ghost_sprite.visible = false
	food_mode = not food_mode
	_update_hud()


func _toggle_evolve() -> void:
	if state != State.PLAYING:
		return
	AudioMgr.play_sfx("click", -6.0)
	selected_plant = ""
	shovel_mode = false
	food_mode = false
	_close_radial()
	ghost_sprite.visible = false
	evolve_mode = not evolve_mode
	_update_hud()


func _toggle_shovel() -> void:
	if state != State.PLAYING:
		return
	AudioMgr.play_sfx("click", -6.0)
	selected_plant = ""
	evolve_mode = false
	food_mode = false
	_close_radial()
	ghost_sprite.visible = false
	shovel_mode = not shovel_mode
	_update_hud()


func _toggle_pause() -> void:
	if state == State.PLAYING:
		state = State.PAUSED
		_close_radial()
		var sname := "Fase 4 — Forja Vulcânica de Mustafar" if GameData.current_stage == 4 else ("Fase 3 — Base Oceânica Orbital" if GameData.current_stage == 3 else ("Fase 2 — Tempestade Orbital" if GameData.current_stage == 2 else "Fase 1 — Posto dos Sóis Gêmeos"))
		_show_modal(
			"JOGO PAUSADO",
			"%s\nOnda atual: %d/%d  •  Pontos: %d  •  Créditos: %d 🪙" % [sname, wave_index, GameData.get_stage_waves().size(), score, GameData.credits],
			Color(0.45, 0.85, 1.0),
			true
		)
	elif state == State.PAUSED:
		state = State.PLAYING
		modal_panel.visible = false
		options_panel.visible = false


func _trigger_mega_hadouken() -> void:
	if state != State.PLAYING:
		return
	if mega_charge < 100.0:
		_spawn_floating_text("CARGA MEGA: %d%%" % int(mega_charge), Vector2(960.0, 210.0), Color(0.45, 0.92, 1.0))
		return
	mega_charge = 0.0
	slowmo_timer = 0.42
	AudioMgr.play_sfx("mega_hadouken", -1.0, 0.0)
	screen_shake = 18.0
	_notify_achievement("mega_strike")
	# Priority 1: Strike any flying enemy ship and crash it in flames!
	for au in air_units:
		if au["state"] == "flying" and au["kind"] != "helicopter":
			_spawn_comet_strike(au)
			_show_banner("☄ MEGA COMETA HADOUKEN! NAVE INIMIGA ALVO TRAVADO!", Color(0.28, 0.96, 1.0), 2.6)
			_update_hud()
			return
	# Priority 2: Strike the strongest ground Boss / Tank / Alien with massive 3x3 blue shockwave!
	var best_a: Dictionary = {}
	var best_hp: float = -1.0
	for a in aliens:
		if float(a["hp"]) > best_hp:
			best_hp = float(a["hp"])
			best_a = a
	var impact_pos := Vector2(1260.0, GameData.row_center_y(2))
	if not best_a.is_empty():
		impact_pos = Vector2(float(best_a["x"]), float(best_a["y"]))
	_spawn_comet_strike_ground(impact_pos)
	_show_banner("☄ MEGA HADOUKEN — IMPACTO ORBITAL GRATUITO!", Color(0.28, 0.96, 1.0), 2.6)
	_update_hud()


func _apply_plant_food(row: int, col: int) -> bool:
	if plant_food_count <= 0 or grid.is_empty() or grid[row][col] == null:
		return false
	var p: Dictionary = grid[row][col]
	plant_food_count -= 1
	food_mode = false
	p["glow"] = 2.5
	AudioMgr.play_sfx("plant_food", -1.0, 0.02)
	screen_shake = 10.0
	_notify_achievement("first_food")
	_spawn_vfx_explosion(p["pos"] + Vector2(0, -24), "bio", 130.0)

	var pid: String = p["id"]
	if pid == "solaris":
		_spawn_floating_text("⚡ CHUVA HADOUKEN SUPREMA!", p["pos"] + Vector2(0, -68), Color(0.35, 0.98, 1.0))
		for _i in range(5):
			var dest: Vector2 = p["pos"] + Vector2(randf_range(-110, 140), randf_range(-50, 50))
			_spawn_sun(p["pos"] + Vector2(0, -40), dest, 30)
	elif pid == "muralha":
		p["max_hp"] = float(p["max_hp"]) + 3500.0
		p["hp"] = float(p["max_hp"])
		p["hp_bg"].visible = false
		p["armored_food"] = true
		_spawn_floating_text("🛡 ARMADURA HOLOGRÁFICA +3500!", p["pos"] + Vector2(0, -68), Color(1.0, 0.92, 0.35))
	elif pid == "crioflor" or pid == "aqua":
		_spawn_floating_text("❄ TSUNAMI CRIOGÊNICO GLOBAL!", p["pos"] + Vector2(0, -68), Color(0.38, 0.96, 1.0))
		for i in range(aliens.size() - 1, -1, -1):
			var a: Dictionary = aliens[i]
			_damage_alien(a, 280.0, true)
			if aliens.has(a):
				a["slow_timer"] = 6.0
		_spawn_vfx_explosion(Vector2(1150.0, 740.0), "blue", 260.0)
	elif pid == "serpente":
		_spawn_floating_text("🐉 VARREDURA ANTIAÉREA SUPREMA!", p["pos"] + Vector2(0, -68), Color(0.28, 1.0, 0.88))
		for pa in parachutes:
			if pa["kind"] != "supply":
				pa["chute_popped"] = true
		air_bombs.clear()
		for au in air_units:
			if au["state"] == "flying":
				_spawn_comet_strike(au)
	elif pid == "pyro":
		_spawn_floating_text("🔥 ONDA DE MAGMA SUPREMA!", p["pos"] + Vector2(0, -68), Color(1.0, 0.52, 0.16))
		for i in range(aliens.size() - 1, -1, -1):
			var a: Dictionary = aliens[i]
			if int(a["row"]) == row:
				_spawn_vfx_explosion(Vector2(float(a["x"]), float(a["y"]) - 20), "fire", 150.0)
				_damage_alien(a, 1200.0, false)
	elif pid == "carnivora":
		_spawn_floating_text("👾 FÚRIA PREDADORA 3×!", p["pos"] + Vector2(0, -68), Color(0.95, 0.45, 1.0))
		p["chew_timer"] = 0.0
		var eaten := 0
		for i in range(aliens.size() - 1, -1, -1):
			var a: Dictionary = aliens[i]
			if int(a["row"]) == row and float(a["x"]) > p["pos"].x - 20.0 and eaten < 3:
				eaten += 1
				_spawn_vfx_explosion(Vector2(float(a["x"]), float(a["y"]) - 20), "purple", 125.0)
				_damage_alien(a, 900.0 if bool(a["boss"]) else 9999.0, false)
	else:
		# Disparadora / Canhão de Plasma -> 18 rapid supercharged shots!
		_spawn_floating_text("⚡ RAJADA SUPREMA 18×!", p["pos"] + Vector2(0, -68), Color(0.45, 1.0, 0.62))
		p["burst_pending"] = int(p.get("burst_pending", 0)) + 18
		p["burst_delay"] = 0.04
	_update_hud()
	return true


func _input(event: InputEvent) -> void:
	if state == State.SPLASH and (event is InputEventMouseButton or event is InputEventScreenTouch or event is InputEventKey):
		if event.is_pressed():
			_enter_intro()
		return

	if (state == State.INTRO or state == State.PRE_MATCH) and event is InputEventKey and event.pressed:
		if event.keycode == KEY_ESCAPE or event.keycode == KEY_SPACE or event.keycode == KEY_ENTER:
			AudioMgr.stop_voice()
			if state == State.PRE_MATCH:
				_start_stage1()
			else:
				_enter_title()
		return

	if state == State.TITLE and event is InputEventKey and event.pressed:
		if event.keycode == KEY_ENTER or event.keycode == KEY_SPACE:
			AudioMgr.play_sfx("click")
			_enter_menu()
		return

	if state != State.PLAYING and state != State.PAUSED:
		return

	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_SPACE or event.keycode == KEY_ESCAPE:
			if selected_plant != "" or shovel_mode or evolve_mode or food_mode or (radial_panel and radial_panel.visible):
				selected_plant = ""
				shovel_mode = false
				evolve_mode = false
				food_mode = false
				_close_radial()
				ghost_sprite.visible = false
				_update_hud()
			else:
				_toggle_pause()
			return
		if state != State.PLAYING:
			return
		if event.keycode == KEY_X:
			_toggle_shovel()
			return
		if event.keycode == KEY_E:
			_toggle_evolve()
			return
		if event.keycode == KEY_F:
			_toggle_food_mode()
			return
		if event.keycode == KEY_H:
			_trigger_mega_hadouken()
			return
		var num_idx := -1
		if event.keycode >= KEY_1 and event.keycode <= KEY_9:
			num_idx = event.keycode - KEY_1
		elif event.keycode == KEY_0:
			num_idx = 9
		if num_idx >= 0 and num_idx < GameData.PLANT_ORDER.size():
			_on_select_plant(GameData.PLANT_ORDER[num_idx])
			return

	if state != State.PLAYING:
		return

	if event is InputEventMouseMotion:
		var mpos := get_global_mouse_position()
		hover_cell = GameData.world_to_cell(mpos)
		if selected_plant != "" and hover_cell.x >= 0:
			var dsc := GameData.row_depth_scale(hover_cell.y)
			ghost_sprite.visible = true
			ghost_sprite.scale = Vector2(0.23 * dsc, 0.23 * dsc)
			ghost_sprite.position = GameData.cell_to_world(hover_cell.y, hover_cell.x) + Vector2(0, -24.0 * dsc)
		else:
			ghost_sprite.visible = false

	if event is InputEventMouseButton and event.pressed:
		var pos := get_global_mouse_position()
		if event.button_index == MOUSE_BUTTON_RIGHT:
			selected_plant = ""
			shovel_mode = false
			evolve_mode = false
			food_mode = false
			_close_radial()
			ghost_sprite.visible = false
			_update_hud()
			return
		if event.button_index == MOUSE_BUTTON_LEFT:
			# Ignore clicks inside top HUD tray or open Radial Menu or Guardian Tip
			if pos.y < 150.0:
				return
			if radial_panel and radial_panel.visible and radial_panel.get_rect().has_point(pos):
				return
			if guardian_panel and guardian_panel.visible and guardian_panel.get_rect().has_point(pos):
				return
			_close_radial()
			# 1. Try collecting nearby Hadouken Blue Comets, Cosmic Food Capsules or Galactic Credits first
			if _try_collect_sun(pos):
				return
			if _try_collect_drops(pos):
				return
			# 2. Interactive Sky Targets: click Parachutes, Air Bombs/Meteors or Enemy Ships!
			if _try_interact_air(pos):
				return
			# 3. Try planting, evolving, applying Plant Food, shoveling OR opening Quick Radial Menu!
			var cell := GameData.world_to_cell(pos)
			if cell.x >= 0:
				if shovel_mode:
					_remove_plant_at(cell.y, cell.x)
				elif food_mode:
					_apply_plant_food(cell.y, cell.x)
				elif evolve_mode:
					_try_evolve_plant(cell.y, cell.x)
				elif selected_plant != "":
					if grid[cell.y][cell.x] != null and grid[cell.y][cell.x]["id"] == selected_plant:
						_try_evolve_plant(cell.y, cell.x)
					else:
						_try_place_plant(selected_plant, cell.y, cell.x)
				elif grid[cell.y][cell.x] != null:
					# Tap/Click on an already placed plant -> open Quick Radial Action Menu!
					AudioMgr.play_sfx("click", -6.0)
					_open_radial_for_cell(cell.y, cell.x)


func _try_collect_sun(pos: Vector2) -> bool:
	for i in range(suns.size() - 1, -1, -1):
		var s: Dictionary = suns[i]
		if s["collected"]:
			continue
		if pos.distance_to(s["pos"]) <= 84.0:
			s["collected"] = true
			sun_energy += int(s["value"])
			score += 10
			mega_charge = minf(100.0, mega_charge + 6.0)
			AudioMgr.play_sfx("sun", -3.0, 0.08)
			_spawn_floating_text("+%d ⚡" % int(s["value"]), s["pos"], Color(0.45, 0.94, 1.0))
			_spawn_burst(s["pos"], Color(0.28, 0.86, 1.0), 12)
			_update_hud()
			return true
	return false


func _try_place_plant(pid: String, row: int, col: int) -> void:
	if grid[row][col] != null:
		return
	var pdata: Dictionary = GameData.PLANTS[pid]
	var cost := int(pdata["cost"])
	if sun_energy < cost or cooldowns.get(pid, 0.0) > 0.0:
		return

	sun_energy -= cost
	cooldowns[pid] = float(pdata["cooldown"]) * GameData.get_cd_mult()
	plants_planted += 1

	var wpos := GameData.cell_to_world(row, col)
	var dsc := GameData.row_depth_scale(row)
	var base_sc := (0.28 if pid == "solaris" else 0.23) * dsc
	var node := Node2D.new()
	node.position = wpos
	node.z_index = int(wpos.y)

	var shadow := _make_shadow(88.0 * dsc, 24.0 * dsc)
	shadow.position = Vector2(0, 26.0 * dsc)
	node.add_child(shadow)

	var sp := Sprite2D.new()
	sp.texture = _get_tex(pdata["texture"])
	sp.scale = Vector2(base_sc, base_sc)
	sp.position = Vector2(0, -24.0 * dsc)
	var mat := _make_25d_mat(pdata["normal"], Color(pdata["accent"].r, pdata["accent"].g, pdata["accent"].b, 0.65), 0.014, 2.6)
	sp.material = mat
	node.add_child(sp)

	# Small health bar shown only when damaged
	var hp_bg := ColorRect.new()
	hp_bg.color = Color(0.08, 0.08, 0.12, 0.85)
	hp_bg.position = Vector2(-36, 30 * dsc)
	hp_bg.size = Vector2(72, 7)
	hp_bg.visible = false
	node.add_child(hp_bg)

	var hp_fill := ColorRect.new()
	hp_fill.color = Color(0.28, 0.94, 0.48)
	hp_fill.size = Vector2(72, 7)
	hp_bg.add_child(hp_fill)

	world_layer.add_child(node)

	# Pop-in planting animation
	sp.scale = Vector2(0.06, base_sc * 1.35)
	var tw := create_tween()
	tw.tween_property(sp, "scale", Vector2(base_sc, base_sc), 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	var plant_obj := {
		"id": pid,
		"row": row,
		"col": col,
		"pos": wpos,
		"base_sc": base_sc,
		"level": 1,
		"hp": float(pdata["hp"]),
		"max_hp": float(pdata["hp"]),
		"role": pdata["role"],
		"timer": 2.2 if pdata["role"] == "sun" else (float(pdata["interval"]) if pdata["role"] == "bomb" else 0.45),
		"burst_pending": 0,
		"burst_delay": 0.0,
		"chew_timer": 0.0,
		"hit_flash": 0.0,
		"glow": 0.0,
		"node": node,
		"sprite": sp,
		"mat": mat,
		"hp_bg": hp_bg,
		"hp_fill": hp_fill,
	}
	grid[row][col] = plant_obj
	plants.append(plant_obj)

	selected_plant = ""
	ghost_sprite.visible = false
	AudioMgr.play_sfx("plant", -3.0)
	_spawn_burst(wpos + Vector2(0, 32), pdata["accent"], 12)
	_update_hud()


func _try_evolve_plant(row: int, col: int) -> bool:
	var p = grid[row][col]
	if p == null:
		return false
	var pdata: Dictionary = GameData.PLANTS[p["id"]]
	if not pdata.has("evolutions"):
		_spawn_floating_text("NÍVEL MÁXIMO!", p["pos"] + Vector2(0, -50), Color(0.95, 0.85, 0.45))
		return false
	var cur_lv: int = int(p.get("level", 1))
	var evos: Array = pdata["evolutions"]
	if cur_lv >= evos.size():
		_spawn_floating_text("JÁ ESTÁ NO NÍVEL 3 ★★★!", p["pos"] + Vector2(0, -50), Color(1.0, 0.92, 0.42))
		return false
	var cost: int = 125 if cur_lv == 1 else 225
	if sun_energy < cost:
		_spawn_floating_text("PRECISA DE %d ⚡" % cost, p["pos"] + Vector2(0, -50), Color(1.0, 0.42, 0.36))
		return false
	sun_energy -= cost
	var new_lv: int = cur_lv + 1
	var ev: Dictionary = evos[new_lv - 1]
	p["level"] = new_lv
	p["max_hp"] = float(pdata["hp"]) * float(ev.get("hp_mult", 1.5))
	p["hp"] = p["max_hp"]
	p["hp_bg"].visible = false
	p["sprite"].texture = _get_tex(ev["tex"])
	var nt := _get_tex(ev["norm"])
	if nt:
		p["mat"].set_shader_parameter("normal_tex", nt)
	var dsc := GameData.row_depth_scale(row)
	var bsc: float = (0.29 if new_lv == 3 else 0.26) * dsc
	p["base_sc"] = bsc
	p["sprite"].scale = Vector2(bsc * 1.28, bsc * 1.28)
	var tw := create_tween()
	tw.tween_property(p["sprite"], "scale", Vector2(bsc, bsc), 0.28).set_trans(Tween.TRANS_ELASTIC)
	p["glow"] = 1.4
	evolve_mode = false
	selected_plant = ""
	ghost_sprite.visible = false
	AudioMgr.play_sfx("evolve", -2.0, 0.04)
	_spawn_burst(p["pos"] + Vector2(0, -18), Color(0.42, 0.98, 0.85), 22, true)
	_spawn_floating_text("EVOLUIU: %s!" % ev["name"], p["pos"] + Vector2(0, -72), Color(1.0, 0.92, 0.38))
	score += 150 * new_lv
	if new_lv >= 3:
		_notify_achievement("first_evo")
	_update_hud()
	return true


func _try_collect_drops(pos: Vector2) -> bool:
	for i in range(food_drops.size() - 1, -1, -1):
		var fd: Dictionary = food_drops[i]
		if pos.distance_to(fd["pos"]) <= 76.0:
			if plant_food_count < GameData.get_max_food_slots():
				plant_food_count += 1
				AudioMgr.play_sfx("plant_food", -4.0, 0.06)
				_spawn_floating_text("+1 ⚡ ADUBO CÓSMICO!", fd["pos"], Color(0.45, 1.0, 0.58))
				_spawn_burst(fd["pos"], Color(0.42, 1.0, 0.56), 14)
				food_drops.remove_at(i)
				_update_hud()
				return true
			else:
				_spawn_floating_text("ADUBO LOTADO!", fd["pos"], Color(1.0, 0.84, 0.32))
				return true
	for i in range(coin_drops.size() - 1, -1, -1):
		var cd: Dictionary = coin_drops[i]
		if pos.distance_to(cd["pos"]) <= 72.0:
			var val: int = int(cd["value"])
			GameData.credits += val
			GameData.save_progress()
			AudioMgr.play_sfx("coin", -3.0, 0.06)
			_spawn_floating_text("+%d 🪙" % val, cd["pos"], Color(1.0, 0.88, 0.34))
			_spawn_burst(cd["pos"], Color(1.0, 0.86, 0.32), 10)
			if GameData.credits >= 500:
				_notify_achievement("rich_commander")
			coin_drops.remove_at(i)
			_update_hud()
			return true
	return false


func _spawn_vfx_explosion(pos: Vector2, kind: String = "fire", size: float = 140.0) -> void:
	vfx_explosions.append({
		"pos": pos,
		"kind": kind, # fire, blue, bio, purple
		"size": size,
		"life": 0.48,
		"max_life": 0.48,
	})


func _spawn_coin_drop(pos: Vector2, base_val: int) -> void:
	var val: int = int(round(float(base_val) * (1.5 if int(GameData.upgrades.get("super_mowers", 0)) > 0 else 1.0)))
	coin_drops.append({"pos": pos, "value": val, "life": 12.0, "age": 0.0})


func _spawn_food_drop(pos: Vector2) -> void:
	food_drops.append({"pos": pos, "life": 14.0, "age": 0.0})


func _try_interact_air(pos: Vector2) -> bool:
	# 1. Click Parachute (enemy -> pop parachute! supply -> collect +75 energy!)
	for i in range(parachutes.size() - 1, -1, -1):
		var pa: Dictionary = parachutes[i]
		if pos.distance_to(pa["pos"]) <= 72.0:
			if pa["kind"] == "supply":
				sun_energy += 75
				score += 120
				AudioMgr.play_sfx("sun", -2.0)
				_spawn_burst(pa["pos"], Color(0.32, 0.92, 1.0), 18)
				_spawn_floating_text("SUPRIMENTO +75 ⚡", pa["pos"], Color(0.45, 0.96, 1.0))
				parachutes.remove_at(i)
				_update_hud()
				return true
			else:
				# Pop enemy parachute in midair!
				pa["chute_popped"] = true
				score += 80
				AudioMgr.play_sfx("hit", -2.0)
				_spawn_burst(pa["pos"] + Vector2(0, -45), Color(1.0, 0.72, 0.32), 14)
				_spawn_floating_text("PARAQUEDAS ESTOURADO!", pa["pos"] + Vector2(0, -35), Color(1.0, 0.88, 0.36))
				return true

	# 2. Click falling red Air Bomb to intercept it!
	for i in range(air_bombs.size() - 1, -1, -1):
		var bm: Dictionary = air_bombs[i]
		if pos.distance_to(bm["pos"]) <= 56.0:
			score += 60
			AudioMgr.play_sfx("ice_hit", -3.0)
			_spawn_burst(bm["pos"], Color(0.42, 0.92, 1.0), 14)
			_spawn_floating_text("BOMBA INTERCEPTADA!", bm["pos"], Color(0.45, 0.95, 1.0))
			air_bombs.remove_at(i)
			return true

	# 3. Click flying Enemy Spaceship to call a Giant Blue Hadouken Comet Strike (costs 75 ⚡)!
	for au in air_units:
		if au["state"] == "flying" and au["kind"] != "helicopter" and pos.distance_to(au["pos"]) <= 115.0:
			if sun_energy >= 75:
				sun_energy -= 75
				_spawn_comet_strike(au)
				_spawn_floating_text("COMETA HADOUKEN DISPARADO!", au["pos"] + Vector2(0, -60), Color(0.38, 0.94, 1.0))
				_update_hud()
				return true
			else:
				_spawn_floating_text("75 ⚡ P/ ABATER NAVE!", au["pos"] + Vector2(0, -60), Color(1.0, 0.55, 0.35))
				return true
	return false


func _spawn_air_unit(kind: String, auto_comet: bool = false) -> void:
	var node := Node2D.new()
	var y_pos := randf_range(205.0, 268.0)
	var start_pos := Vector2(2040.0, y_pos)
	node.position = start_pos
	node.z_index = 920

	var tex_path := "res://assets/sprites/air/air_helicopter.png"
	var norm_path := "res://assets/sprites/air/air_helicopter_n.png"
	var sc := 0.38
	var spd := 145.0
	if kind == "ship_bomber":
		tex_path = "res://assets/sprites/air/air_ship_bomber.png"
		norm_path = "res://assets/sprites/air/air_ship_bomber_n.png"
		sc = 0.44
		spd = 132.0
	elif kind == "ship_cruiser":
		tex_path = "res://assets/sprites/air/air_ship_cruiser.png"
		norm_path = "res://assets/sprites/air/air_ship_cruiser_n.png"
		sc = 0.48
		spd = 118.0
	elif kind == "ship_ice":
		tex_path = "res://assets/sprites/air/air_ship_ice.png"
		norm_path = "res://assets/sprites/air/air_ship_ice_n.png"
		sc = 0.48
		spd = 116.0
	elif kind == "ship_magma":
		tex_path = "res://assets/sprites/air/air_ship_magma.png"
		norm_path = "res://assets/sprites/air/air_ship_magma_n.png"
		sc = 0.50
		spd = 112.0

	var sp := Sprite2D.new()
	sp.texture = _get_tex(tex_path)
	sp.scale = Vector2(sc, sc)
	sp.material = _make_25d_mat(norm_path, Color(0.45, 0.85, 1.0, 0.72), 0.004, 3.0)
	node.add_child(sp)
	world_layer.add_child(node)

	if kind == "helicopter":
		AudioMgr.play_sfx("heli", -3.0, 0.04)

	air_units.append({
		"kind": kind,
		"pos": start_pos,
		"vel": Vector2(-spd, 0.0),
		"hp": 180.0 if kind == "helicopter" else 280.0,
		"state": "flying", # flying, crashing
		"drops_left": 3 if kind == "helicopter" else 2,
		"drop_cd": 2.2,
		"auto_comet": auto_comet,
		"comet_called": false,
		"crash_target_y": GameData.row_center_y(randi() % GameData.ROWS),
		"smoke_cd": 0.0,
		"node": node,
		"sprite": sp,
	})


func _spawn_parachute(kind: String, start_pos: Vector2, target_row: int, target_col: int) -> void:
	var dest := GameData.cell_to_world(target_row, target_col)
	var tex_path := "res://assets/sprites/props/prop_solar_orb.png"
	if kind != "supply" and GameData.ALIENS.has(kind):
		tex_path = GameData.ALIENS[kind]["texture"]
	parachutes.append({
		"kind": kind,
		"pos": start_pos,
		"target_pos": dest,
		"row": target_row,
		"col": target_col,
		"hp": 45.0,
		"chute_popped": false,
		"sway_phase": randf() * TAU,
		"tex": _get_tex(tex_path),
	})


func _spawn_air_bomb(start_pos: Vector2, target_row: int, target_col: int, is_missile: bool = false) -> void:
	var dest := GameData.cell_to_world(target_row, target_col)
	air_bombs.append({
		"pos": start_pos,
		"target": dest,
		"row": target_row,
		"col": target_col,
		"speed": 265.0 if is_missile else 235.0,
		"is_missile": is_missile,
	})


func _spawn_comet_strike(target_ship: Dictionary) -> void:
	var s_pos := Vector2(target_ship["pos"].x + 560.0, -80.0)
	comet_strikes.append({
		"pos": s_pos,
		"target_ship": target_ship,
		"target_ground": Vector2.ZERO,
		"is_ground": false,
		"speed": 1150.0,
		"done": false,
	})
	AudioMgr.play_sfx("ship_crash", -2.0, 0.03)


func _spawn_comet_strike_ground(target_pos: Vector2) -> void:
	var s_pos := Vector2(target_pos.x + 620.0, -110.0)
	comet_strikes.append({
		"pos": s_pos,
		"target_ship": {},
		"target_ground": target_pos,
		"is_ground": true,
		"speed": 1280.0,
		"done": false,
	})


func _remove_plant_at(row: int, col: int) -> void:
	var p = grid[row][col]
	if p == null:
		return
	p["node"].queue_free()
	plants.erase(p)
	grid[row][col] = null
	shovel_mode = false
	AudioMgr.play_sfx("plant", -5.0)
	_spawn_burst(GameData.cell_to_world(row, col), Color(0.82, 0.72, 0.52), 10)
	_update_hud()


func _spawn_sun(start_pos: Vector2, target_pos: Vector2, value: int = 25) -> void:
	var node := Node2D.new()
	node.position = start_pos
	node.z_index = 900

	var sp := Sprite2D.new()
	sp.texture = _get_tex("res://assets/sprites/props/prop_solar_orb.png")
	sp.scale = Vector2(0.22, 0.22)
	node.add_child(sp)
	world_layer.add_child(node)

	suns.append({
		"pos": start_pos,
		"start": start_pos,
		"target": target_pos,
		"t": 0.0,
		"flight_dur": 1.65 if abs(start_pos.y - target_pos.y) > 220.0 else 0.72,
		"life": 13.5,
		"value": value,
		"collected": false,
		"spark_cd": 0.0,
		"node": node,
		"sprite": sp,
	})


func _spawn_alien(aid: String, row: int) -> void:
	var adata: Dictionary = GameData.ALIENS[aid]
	var mult := GameData.get_difficulty_mult()
	var cy := GameData.row_center_y(row)
	var b := GameData.y_to_x_bounds(cy)
	var dsc := GameData.row_depth_scale(row)
	var start_pos := Vector2(max(1860.0, b.y + 130.0) + randf_range(0.0, 45.0), cy)

	var node := Node2D.new()
	node.position = start_pos
	node.z_index = int(start_pos.y) + 2

	var sc := float(adata["scale"]) * 0.27 * dsc
	var shadow := _make_shadow(88.0 * float(adata["scale"]) * dsc, 24.0 * dsc)
	shadow.position = Vector2(0, 26.0 * dsc)
	node.add_child(shadow)

	var sp := Sprite2D.new()
	sp.texture = _get_tex(adata["texture"])
	sp.scale = Vector2(sc, sc)
	sp.position = Vector2(0, -34.0 * float(adata["scale"]) * dsc)
	var mat := _make_25d_mat(adata["normal"], adata["rim"], 0.018, 4.2 if aid == "droid" else 3.0)
	sp.material = mat
	node.add_child(sp)

	var hp_bg := ColorRect.new()
	hp_bg.color = Color(0.10, 0.06, 0.08, 0.85)
	hp_bg.position = Vector2(-42, -96 * float(adata["scale"]))
	hp_bg.size = Vector2(84, 8)
	hp_bg.visible = false
	node.add_child(hp_bg)

	var hp_fill := ColorRect.new()
	hp_fill.color = Color(1.0, 0.26, 0.28)
	hp_fill.size = Vector2(84, 8)
	hp_bg.add_child(hp_fill)

	world_layer.add_child(node)

	var hp_val := float(adata["hp"]) * mult
	var obj := {
		"id": aid,
		"row": row,
		"x": start_pos.x,
		"y": start_pos.y,
		"hp": hp_val,
		"max_hp": hp_val,
		"speed": float(adata["speed"]) * (1.0 + (mult - 1.0) * 0.25),
		"dps": float(adata["dps"]) * mult,
		"score": int(adata["score"]),
		"boss": bool(adata["boss"]),
		"heat_shield_active": bool(adata.get("heat_shield", false)),
		"glowing_food": (not bool(adata["boss"]) and randf() < 0.22),
		"slow_timer": 0.0,
		"hit_flash": 0.0,
		"walk_phase": randf() * TAU,
		"bite_cd": 0.0,
		"fx_cd": 0.0,
		"node": node,
		"sprite": sp,
		"base_scale": sc,
		"mat": mat,
		"hp_bg": hp_bg,
		"hp_fill": hp_fill,
	}
	aliens.append(obj)
	if GameData.is_water_row(row):
		AudioMgr.play_sfx("splash", -6.0, 0.08)
		_spawn_burst(Vector2(start_pos.x - 40.0, start_pos.y + 18.0), Color(0.42, 0.96, 1.0), 12)
	if obj["boss"]:
		boss_active = obj
		boss_bar_box.visible = true
		boss_bar_lbl.text = "⚔ CHEFE: " + str(adata["name"]).to_upper()
		boss_bar_fill.size.x = 800.0
		_show_boss_intro(aid)


func _spawn_projectile(row: int, pos: Vector2, ptype: String, dmg: float) -> void:
	projectiles.append({
		"row": row,
		"pos": pos,
		"type": ptype,
		"damage": dmg,
		"speed": 690.0 if ptype == "plasma" else 610.0,
	})


func _spawn_burst(pos: Vector2, col: Color, count: int = 12, big: bool = false) -> void:
	var c_eff := maxi(2, count / 2) if GameData.perf_mode else count
	for i in range(c_eff):
		var ang := randf() * TAU
		var spd := randf_range(60.0, 320.0 if big else 170.0)
		fx_particles.append({
			"pos": pos,
			"vel": Vector2(cos(ang), sin(ang)) * spd,
			"life": randf_range(0.28, 0.72 if big else 0.45),
			"max_life": 0.72 if big else 0.45,
			"size": randf_range(6.0, 22.0 if big else 11.0),
			"color": col,
		})


func _spawn_floating_text(txt: String, pos: Vector2, col: Color) -> void:
	floating_texts.append({"text": txt, "pos": pos, "life": 1.0, "color": col})


func _process(delta: float) -> void:
	ui_time += delta
	if state == State.INTRO:
		_update_intro_visuals(delta)
		return
	if state == State.PRE_MATCH:
		_update_pre_match_visuals(delta)
		return
	if state == State.TITLE:
		_update_title_vine(delta)
		return
	if state != State.PLAYING:
		return

	var time_scale := game_speed
	if slowmo_timer > 0.0:
		slowmo_timer = maxf(0.0, slowmo_timer - delta)
		time_scale *= 0.34
	var dt := delta * time_scale
	stage_elapsed += dt

	# Screen shake decay
	if screen_shake > 0.0:
		screen_shake = max(0.0, screen_shake - delta * 26.0)
		position = Vector2(randf_range(-screen_shake, screen_shake), randf_range(-screen_shake, screen_shake))
	else:
		position = Vector2.ZERO

	# Banner, Guardian Tip, Boss Intro & Achievement Toast timers
	if banner_timer > 0.0:
		banner_timer -= delta
		if banner_timer <= 0.0:
			banner_box.visible = false
	if guardian_tip_timer > 0.0:
		guardian_tip_timer -= delta
		if guardian_tip_timer <= 0.0 and guardian_panel:
			guardian_panel.visible = false
	if boss_intro_timer > 0.0:
		boss_intro_timer -= delta
		if boss_intro_timer <= 0.0 and boss_intro_panel:
			boss_intro_panel.visible = false
	if ach_toast_timer > 0.0:
		ach_toast_timer -= delta
		if ach_toast_timer <= 0.0 and ach_toast_panel:
			ach_toast_panel.visible = false

	# Cooldowns
	for pid in cooldowns.keys():
		if cooldowns[pid] > 0.0:
			cooldowns[pid] = max(0.0, cooldowns[pid] - dt)

	# Sky Hadouken Blue Comets streaking diagonally down onto the perspective lawn!
	sky_sun_timer -= dt
	if sky_sun_timer <= 0.0:
		sky_sun_timer = randf_range(3.6, 4.8) if GameData.game_mode == "MINIGAME" else randf_range(7.0, 9.2)
		var r_rand := randi() % GameData.ROWS
		var c_rand := randi() % GameData.COLS
		var tpos := GameData.cell_to_world(r_rand, c_rand) + Vector2(randf_range(-24, 24), randf_range(-12, 12))
		_spawn_sun(Vector2(tpos.x + 260.0, 110.0), tpos, 50 if GameData.game_mode == "MINIGAME" else 25)

	_update_waves(dt)
	_update_air_warfare(dt)
	_update_suns(dt)
	_update_plants(dt)
	_update_projectiles(dt)
	_update_aliens(dt)
	_update_mowers(dt)
	_update_fx(dt)
	_update_hud()
	grid_overlay.queue_redraw()
	fx_layer.queue_redraw()

	# Check Victory (Survival is endless!)
	var waves := GameData.get_stage_waves()
	if GameData.game_mode != "SURVIVAL" and wave_index >= waves.size() and spawn_queue.is_empty() and aliens.is_empty() and parachutes.is_empty():
		_trigger_victory()


func _update_waves(dt: float) -> void:
	var waves := GameData.get_stage_waves()
	# Process queued wave spawns
	for i in range(spawn_queue.size() - 1, -1, -1):
		var item: Dictionary = spawn_queue[i]
		item["time"] -= dt
		if item["time"] <= 0.0:
			_spawn_alien(item["type"], int(item["row"]))
			spawn_queue.remove_at(i)

	if GameData.game_mode != "SURVIVAL" and wave_index >= waves.size():
		return

	wave_timer -= dt
	if wave_index > 0 and aliens.is_empty() and spawn_queue.is_empty() and parachutes.is_empty() and wave_timer > 2.2:
		wave_timer = 2.2

	if wave_timer <= 0.0:
		if GameData.game_mode == "SURVIVAL" and wave_index >= waves.size():
			wave_index += 1
			var count := mini(14, 5 + wave_index / 2)
			var pool := ["trooper", "heavy", "bounty", "droid"]
			if GameData.current_stage == 2:
				pool = ["trooper", "heavy", "bounty", "droid", "walker", "tank"]
			elif GameData.current_stage == 3:
				pool = ["aqua_raider", "aqua_armored", "walker", "tank", "bounty", "droid"]
			elif GameData.current_stage == 4:
				pool = ["lava_trooper", "lava_tank", "walker", "tank", "bounty", "droid"]
			for idx in range(count):
				var boss_id := "lava_boss" if GameData.current_stage == 4 else ("aqua_boss" if GameData.current_stage == 3 else ("mech_boss" if GameData.current_stage == 2 else "overlord"))
				var aid: String = boss_id if (idx == count - 1 and wave_index % 5 == 0) else pool[randi() % pool.size()]
				spawn_queue.append({"time": float(idx) * 0.9, "type": aid, "row": randi() % GameData.ROWS})
			if GameData.current_stage >= 2 and wave_index % 2 == 0:
				var ship_id := "ship_magma" if GameData.current_stage == 4 else ("ship_ice" if GameData.current_stage == 3 else "ship_cruiser")
				_spawn_air_unit("helicopter" if wave_index % 4 == 0 else ship_id, wave_index % 4 != 0)
			if wave_index % 5 == 0:
				AudioMgr.play_sfx("wave_horn", -2.0, 0.02)
				_show_banner("SOBREVIVÊNCIA — ONDA %d!" % wave_index, Color(1.0, 0.32, 0.25), 3.2)
			wave_timer = 14.0
			return
		var wdata: Dictionary = waves[wave_index]
		wave_index += 1
		var spawns: Array = wdata["spawns"]
		for idx in range(spawns.size()):
			var aid: String = spawns[idx]
			var row := 2 if (aid == "overlord" or aid == "mech_boss") else (1 if (aid == "aqua_boss" or aid == "lava_boss") else randi() % GameData.ROWS)
			spawn_queue.append({
				"time": float(idx) * (0.95 if bool(wdata["huge"]) else 1.65),
				"type": aid,
				"row": row,
			})
		# Stage 2, 3 & 4 Combined Arms Air & Volcanic Events!
		var air_ev: String = str(wdata.get("air", ""))
		if air_ev == "helicopter":
			_spawn_air_unit("helicopter", false)
		elif air_ev == "bomber":
			_spawn_air_unit("ship_bomber", false)
		elif air_ev == "ship_comet_crash":
			_spawn_air_unit("ship_cruiser", true)
		elif air_ev == "ship_ice_crash":
			_spawn_air_unit("ship_ice", true)
		elif air_ev == "ship_magma_crash":
			_spawn_air_unit("ship_magma", true)
		elif air_ev == "meteor_shower":
			AudioMgr.play_sfx("lava_rumble", -2.0, 0.05)
			screen_shake = 9.0
			for _m in range(3):
				var mr := randi() % GameData.ROWS
				var mc := randi_range(2, 7)
				_spawn_air_bomb(Vector2(randf_range(950.0, 1750.0), 80.0), mr, mc, true)
		elif air_ev == "supply_drop":
			# Drop bonus Blue Hadouken Comets directly streaking from the sky (never on parachutes!)
			for _c in range(2):
				var tx := randf_range(680.0, 1280.0)
				var ty := GameData.row_center_y(randi() % GameData.ROWS)
				_spawn_sun(Vector2(tx + 240.0, 100.0), Vector2(tx, ty), 25)

		if wdata.has("label"):
			AudioMgr.play_sfx("wave_horn", -2.0, 0.02)
			if bool(wdata["huge"]):
				screen_shake = 10.0
			_show_banner(str(wdata["label"]), Color(0.38, 0.92, 1.0) if (air_ev == "ship_comet_crash" or air_ev == "ship_ice_crash" or air_ev == "ship_magma_crash") else Color(1.0, 0.35, 0.25), 3.8)
		if bool(wdata["boss"]):
			AudioMgr.play_bgm("bgm_boss")
		if wave_index < waves.size():
			wave_timer = float(waves[wave_index]["delay"])


func _update_air_warfare(dt: float) -> void:
	# 1. Flying & Crashing Helicopters and Enemy Spaceships
	for i in range(air_units.size() - 1, -1, -1):
		var au: Dictionary = air_units[i]
		if au["state"] == "flying":
			au["pos"] += au["vel"] * dt
			au["pos"].y += sin(stage_elapsed * 3.5 + i) * 14.0 * dt
			au["node"].position = au["pos"]

			# Auto cinematic Hadouken Comet Strike when cruiser enters central sky!
			if bool(au["auto_comet"]) and not bool(au["comet_called"]) and au["pos"].x < 1380.0:
				au["comet_called"] = true
				_spawn_comet_strike(au)
				_show_banner("☄ COMETA AZUL HADOUKEN ATINGE A NAVE INIMIGA!", Color(0.32, 0.94, 1.0), 3.0)

			# Drop paratroopers or bombs
			if int(au["drops_left"]) > 0 and au["pos"].x < 1520.0 and au["pos"].x > 520.0:
				au["drop_cd"] = float(au["drop_cd"]) - dt
				if float(au["drop_cd"]) <= 0.0:
					au["drops_left"] = int(au["drops_left"]) - 1
					au["drop_cd"] = 2.1
					var r_t := randi() % GameData.ROWS
					var c_t := randi_range(3, 7)
					if au["kind"] == "helicopter":
						var ptype := "droid" if randf() < 0.35 else "trooper"
						_spawn_parachute(ptype, au["pos"] + Vector2(0, 32), r_t, c_t)
					else:
						_spawn_air_bomb(au["pos"] + Vector2(0, 36), r_t, c_t, au["kind"] == "ship_magma")

			if au["pos"].x < -240.0:
				au["node"].queue_free()
				air_units.remove_at(i)
		elif au["state"] == "crashing":
			# Spinning fiery crash down into the battlefield!
			au["vel"].y += 420.0 * dt
			au["pos"] += au["vel"] * dt
			au["node"].position = au["pos"]
			au["sprite"].rotation -= 2.4 * dt
			au["smoke_cd"] = float(au["smoke_cd"]) - dt
			if float(au["smoke_cd"]) <= 0.0:
				au["smoke_cd"] = 0.045
				_spawn_burst(au["pos"], Color(1.0, 0.48, 0.12), 2)
				_spawn_burst(au["pos"] + Vector2(18, -12), Color(0.22, 0.22, 0.26), 2)
				_spawn_burst(au["pos"], Color(0.32, 0.88, 1.0), 1)
			if au["pos"].y >= float(au["crash_target_y"]):
				# MASSIVE FIERY IMPACT ON GROUND!
				screen_shake = 22.0
				AudioMgr.play_sfx("explosion", -0.5, 0.04)
				_spawn_vfx_explosion(au["pos"], "fire", 240.0)
				_spawn_vfx_explosion(au["pos"] + Vector2(28, -24), "blue", 180.0)
				_spawn_burst(au["pos"], Color(1.0, 0.42, 0.10), 42, true)
				_spawn_burst(au["pos"], Color(0.32, 0.90, 1.0), 26, true)
				_spawn_floating_text("NAVE ABATIDA EM CHAMAS! +500", au["pos"] + Vector2(0, -60), Color(1.0, 0.78, 0.28))
				score += 500
				_spawn_coin_drop(au["pos"], 60)
				# Crush nearby ground enemies & scatter 3 Blue Hadouken bonus comets!
				for ai in range(aliens.size() - 1, -1, -1):
					var a: Dictionary = aliens[ai]
					if Vector2(float(a["x"]), float(a["y"])).distance_to(au["pos"]) <= 240.0:
						_damage_alien(a, 900.0, false)
				for b_i in range(3):
					var au_pos: Vector2 = au["pos"]
					var dest: Vector2 = au_pos + Vector2(randf_range(-130, 130), randf_range(-50, 50))
					_spawn_sun(au_pos + Vector2(0, -30), dest, 25)
				wreck_fires.append({"pos": au["pos"], "life": 7.5})
				au["node"].queue_free()
				air_units.remove_at(i)

	# 2. Giant Blue Hadouken Comet Strikes homing onto enemy spaceships OR ground targets!
	for i in range(comet_strikes.size() - 1, -1, -1):
		var cs: Dictionary = comet_strikes[i]
		if bool(cs.get("is_ground", false)):
			var gpos: Vector2 = cs["target_ground"]
			var gdir: Vector2 = (gpos - cs["pos"]).normalized()
			cs["pos"] += gdir * float(cs["speed"]) * dt
			_spawn_burst(cs["pos"], Color(0.28, 0.92, 1.0), 4)
			if cs["pos"].distance_to(gpos) <= 58.0:
				screen_shake = 24.0
				AudioMgr.play_sfx("explosion", -0.5, 0.03)
				_spawn_vfx_explosion(gpos, "blue", 260.0)
				_spawn_burst(gpos, Color(0.26, 0.92, 1.0), 46, true)
				_spawn_burst(gpos, Color(0.85, 0.98, 1.0), 26, true)
				_spawn_floating_text("☄ MEGA HADOUKEN -1400!", gpos + Vector2(0, -64), Color(0.42, 0.98, 1.0))
				for ai in range(aliens.size() - 1, -1, -1):
					var a: Dictionary = aliens[ai]
					if Vector2(float(a["x"]), float(a["y"])).distance_to(gpos) <= 265.0:
						_damage_alien(a, 1400.0, true)
				comet_strikes.remove_at(i)
			continue
		var ship: Dictionary = cs["target_ship"]
		if not air_units.has(ship) or ship["state"] != "flying":
			comet_strikes.remove_at(i)
			continue
		var dir: Vector2 = (ship["pos"] - cs["pos"]).normalized()
		cs["pos"] += dir * float(cs["speed"]) * dt
		_spawn_burst(cs["pos"], Color(0.28, 0.88, 1.0), 3)
		if cs["pos"].distance_to(ship["pos"]) <= 68.0:
			ship["state"] = "crashing"
			ship["vel"] = Vector2(-195.0, 110.0)
			ship["sprite"].modulate = Color(1.0, 0.55, 0.35)
			screen_shake = 16.0
			_spawn_burst(ship["pos"], Color(0.32, 0.92, 1.0), 36, true)
			_spawn_burst(ship["pos"], Color(1.0, 0.52, 0.14), 28, true)
			comet_strikes.remove_at(i)

	# 3. Parachutes descending (Paratroopers & Supply Crates)
	for i in range(parachutes.size() - 1, -1, -1):
		var pa: Dictionary = parachutes[i]
		if bool(pa["chute_popped"]):
			pa["pos"].y += 460.0 * dt
			if pa["pos"].y >= pa["target_pos"].y:
				_spawn_burst(pa["pos"], Color(0.95, 0.55, 0.25), 14)
				AudioMgr.play_sfx("hit", -3.0)
				parachutes.remove_at(i)
			continue
		var fall_spd := 68.0 if pa["kind"] == "supply" else 74.0
		pa["pos"].x = lerpf(pa["pos"].x, pa["target_pos"].x, min(1.0, dt * 1.4)) + sin(stage_elapsed * 3.0 + float(pa["sway_phase"])) * 26.0 * dt
		pa["pos"].y += fall_spd * dt
		if pa["pos"].y >= pa["target_pos"].y:
			if pa["kind"] == "supply":
				_spawn_sun(pa["pos"], pa["pos"], 50)
			else:
				_spawn_alien(pa["kind"], int(pa["row"]))
				var last_a: Dictionary = aliens[aliens.size() - 1]
				last_a["x"] = pa["pos"].x
				last_a["node"].position.x = pa["pos"].x
				_spawn_burst(pa["pos"], Color(0.95, 0.72, 0.42), 10)
			parachutes.remove_at(i)

	# 4. Falling Red Plasma Air Bombs
	for i in range(air_bombs.size() - 1, -1, -1):
		var bm: Dictionary = air_bombs[i]
		var d: Vector2 = (bm["target"] - bm["pos"])
		if d.length() <= float(bm["speed"]) * dt + 8.0:
			AudioMgr.play_sfx("explosion", -5.0, 0.08)
			_spawn_vfx_explosion(bm["target"], "fire", 155.0)
			_spawn_burst(bm["target"], Color(1.0, 0.35, 0.18), 20, true)
			var p = grid[int(bm["row"])][int(bm["col"])]
			if p != null:
				p["hp"] = float(p["hp"]) - 220.0
				p["hit_flash"] = 1.0
				p["hp_bg"].visible = true
				p["hp_fill"].size.x = 72.0 * clampf(float(p["hp"]) / float(p["max_hp"]), 0.0, 1.0)
				if float(p["hp"]) <= 0.0:
					grid[int(bm["row"])][int(bm["col"])] = null
					p["node"].queue_free()
					plants.erase(p)
			air_bombs.remove_at(i)
		else:
			bm["pos"] += d.normalized() * float(bm["speed"]) * dt

	# 5. Burning Ship Wreckage fires on ground
	for i in range(wreck_fires.size() - 1, -1, -1):
		var wf: Dictionary = wreck_fires[i]
		wf["life"] = float(wf["life"]) - dt
		if randf() < dt * 10.0:
			_spawn_burst(wf["pos"] + Vector2(randf_range(-28, 28), randf_range(-10, 10)), Color(1.0, 0.45, 0.12), 1)
		if float(wf["life"]) <= 0.0:
			wreck_fires.remove_at(i)


func _has_alien_in_row(row: int, min_x: float) -> bool:
	for a in aliens:
		if int(a["row"]) == row and float(a["x"]) >= min_x - 20.0 and float(a["x"]) <= 1880.0:
			return true
	return false


func _update_plants(dt: float) -> void:
	for i in range(plants.size() - 1, -1, -1):
		var p: Dictionary = plants[i]
		if float(p["hit_flash"]) > 0.0:
			p["hit_flash"] = max(0.0, float(p["hit_flash"]) - dt * 5.0)
			p["mat"].set_shader_parameter("hit_flash", p["hit_flash"])
		if float(p["glow"]) > 0.0:
			p["glow"] = max(0.0, float(p["glow"]) - dt * 2.5)
			p["mat"].set_shader_parameter("glow_amount", p["glow"])

		var role: String = p["role"]
		var lv: int = int(p.get("level", 1))
		var pdata_base: Dictionary = GameData.PLANTS[p["id"]]
		var ev_data: Dictionary = {}
		if pdata_base.has("evolutions") and lv - 1 < pdata_base["evolutions"].size():
			ev_data = pdata_base["evolutions"][lv - 1]
		var can_aa: bool = bool(ev_data.get("aa", pdata_base.get("anti_air", false)))

		if role == "sun":
			p["timer"] -= dt
			if p["timer"] <= 0.0:
				p["timer"] = float(pdata_base["interval"])
				p["glow"] = 1.3
				var sval := int(ev_data.get("sun_val", 25))
				var scnt := int(ev_data.get("sun_count", 1))
				for _si in range(scnt):
					var start: Vector2 = p["pos"] + Vector2(0, -34)
					var dest: Vector2 = p["pos"] + Vector2(randf_range(-52, 52), randf_range(16, 44))
					_spawn_sun(start, dest, sval)
		elif role == "shooter" or role == "double_shooter" or role == "antiair":
			var aqua_bonus: float = 1.35 if (bool(pdata_base.get("aquatic", false)) and GameData.is_water_row(int(p["row"]))) else 1.0
			var pyro_bonus: float = 1.35 if (bool(pdata_base.get("pyro", false)) and GameData.is_lava_row(int(p["row"]))) else 1.0
			var dmg_val: float = float(pdata_base["damage"]) * float(ev_data.get("dmg_mult", 1.0)) * aqua_bonus * pyro_bonus
			var total_shots: int = int(ev_data.get("shots", 2 if role == "double_shooter" else 1))
			if int(p["burst_pending"]) > 0:
				p["burst_delay"] -= dt
				if p["burst_delay"] <= 0.0:
					p["burst_pending"] = int(p["burst_pending"]) - 1
					p["burst_delay"] = 0.14
					_spawn_projectile(int(p["row"]), p["pos"] + Vector2(46, -24), pdata_base["proj_type"], dmg_val)
					AudioMgr.play_sfx("cannon" if pdata_base["proj_type"] == "plasma" else "pea", -6.0)
					p["sprite"].position.x = -7.0
			p["timer"] -= dt
			if p["timer"] <= 0.0:
				# Priority 1 for Anti-Air defenders: intercept enemy parachutes, bombs or spaceships in the sky!
				if can_aa and _try_fire_antiair(p, dmg_val, total_shots):
					p["timer"] = float(pdata_base["interval"])
					p["glow"] = 0.9
					p["sprite"].position.x = -7.0
				elif _has_alien_in_row(int(p["row"]), p["pos"].x):
					p["timer"] = float(pdata_base["interval"])
					p["glow"] = 0.8
					_spawn_projectile(int(p["row"]), p["pos"] + Vector2(46, -24), pdata_base["proj_type"], dmg_val)
					if total_shots > 1:
						p["burst_pending"] = total_shots - 1
						p["burst_delay"] = 0.14
					if pdata_base["proj_type"] == "ice":
						AudioMgr.play_sfx("ice", -5.0)
					elif pdata_base["proj_type"] == "plasma":
						AudioMgr.play_sfx("cannon", -5.0)
					else:
						AudioMgr.play_sfx("pea", -5.0)
					p["sprite"].position.x = -8.0
			p["sprite"].position.x = lerpf(p["sprite"].position.x, 0.0, min(1.0, dt * 12.0))
		elif role == "chomper":
			var bsc := float(p.get("base_sc", 0.23))
			if float(p["chew_timer"]) > 0.0:
				p["chew_timer"] -= dt
				p["sprite"].scale.y = bsc + sin(stage_elapsed * 10.0) * 0.016
			else:
				p["sprite"].scale.y = bsc
				for a in aliens:
					if int(a["row"]) == int(p["row"]) and float(a["x"]) > p["pos"].x - 20.0 and float(a["x"]) < p["pos"].x + 150.0:
						AudioMgr.play_sfx("chomp", -2.0)
						p["chew_timer"] = 16.0
						p["glow"] = 1.1
						if bool(a["boss"]):
							_damage_alien(a, 520.0, false)
							_spawn_floating_text("MORDIDA! -520", a["pos"] if a.has("pos") else Vector2(a["x"], a["y"] - 60), Color(0.95, 0.48, 1.0))
						else:
							_damage_alien(a, 9999.0, false)
							_spawn_floating_text("DEVORADO!", Vector2(a["x"], a["y"] - 60), Color(0.95, 0.48, 1.0))
						break
		elif role == "bomb":
			var bsc2: float = float(p.get("base_sc", 0.23))
			p["timer"] = float(p["timer"]) - dt
			var pulse: float = 1.0 + (0.65 - maxf(0.0, float(p["timer"]))) * 0.55
			p["sprite"].scale = Vector2(bsc2 * pulse, bsc2 * pulse)
			p["mat"].set_shader_parameter("glow_amount", pulse)
			if p["timer"] <= 0.0:
				_detonate_supernova(p)
				plants.remove_at(i)
				continue


func _detonate_supernova(p: Dictionary) -> void:
	var row := int(p["row"])
	var col := int(p["col"])
	var center: Vector2 = p["pos"]
	AudioMgr.play_sfx("explosion", -1.0, 0.04)
	screen_shake = 18.0
	_spawn_vfx_explosion(center, "fire", 260.0)
	_spawn_burst(center, Color(1.0, 0.45, 0.18), 34, true)
	_spawn_burst(center, Color(1.0, 0.92, 0.42), 18, true)
	_spawn_floating_text("SUPERNOVA!", center + Vector2(0, -40), Color(1.0, 0.55, 0.25))

	for i in range(aliens.size() - 1, -1, -1):
		var a: Dictionary = aliens[i]
		if abs(int(a["row"]) - row) <= 1 and absf(float(a["x"]) - center.x) <= 225.0:
			_damage_alien(a, 1800.0, false)

	p["node"].queue_free()
	grid[row][col] = null


func _try_fire_antiair(p: Dictionary, dmg: float, shots: int) -> bool:
	var origin: Vector2 = p["pos"] + Vector2(0, -48)
	# 1. Target enemy parachutes
	for pa in parachutes:
		if pa["kind"] != "supply" and not bool(pa["chute_popped"]):
			pa["hp"] = float(pa["hp"]) - dmg * float(shots)
			_spawn_burst(pa["pos"], Color(0.28, 0.96, 1.0), 8)
			AudioMgr.play_sfx("cannon", -6.0)
			if float(pa["hp"]) <= 0.0:
				pa["chute_popped"] = true
				score += 90
				_spawn_floating_text("ANTIAÉREO!", pa["pos"] + Vector2(0, -35), Color(0.35, 0.98, 0.88))
			return true
	# 2. Target falling bombs
	for i in range(air_bombs.size() - 1, -1, -1):
		var bm: Dictionary = air_bombs[i]
		_spawn_burst(bm["pos"], Color(0.35, 0.98, 1.0), 10)
		AudioMgr.play_sfx("ice_hit", -5.0)
		air_bombs.remove_at(i)
		return true
	# 3. Target flying enemy spaceships (triggers fiery Hadouken crash when HP hits 0!)
	for au in air_units:
		if au["state"] == "flying" and au["pos"].x < 1760.0:
			au["hp"] = float(au["hp"]) - dmg * float(shots)
			_spawn_burst(au["pos"], Color(0.28, 0.94, 1.0), 8)
			AudioMgr.play_sfx("cannon", -6.0)
			if float(au["hp"]) <= 0.0:
				_spawn_comet_strike(au)
				_spawn_floating_text("NAVE DERRUBADA!", au["pos"] + Vector2(0, -48), Color(0.35, 0.96, 1.0))
			return true
	return false


func _update_projectiles(dt: float) -> void:
	for i in range(projectiles.size() - 1, -1, -1):
		var pr: Dictionary = projectiles[i]
		pr["pos"].x += float(pr["speed"]) * dt
		if pr["pos"].x > 1960.0:
			projectiles.remove_at(i)
			continue
		var hit_done := false
		for a in aliens:
			if int(a["row"]) == int(pr["row"]) and absf(float(a["x"]) - pr["pos"].x) <= 44.0:
				var is_ice: bool = (pr["type"] == "ice")
				var is_magma: bool = (pr["type"] == "magma")
				_damage_alien(a, float(pr["damage"]), is_ice)
				if is_magma:
					# Magma splash damages nearby enemies in the same lane!
					_spawn_vfx_explosion(pr["pos"], "fire", 92.0)
					for other in aliens:
						if other != a and int(other["row"]) == int(pr["row"]) and absf(float(other["x"]) - pr["pos"].x) <= 105.0:
							_damage_alien(other, float(pr["damage"]) * 0.45, false)
				var bcol := Color(0.45, 0.95, 0.55)
				if is_ice:
					bcol = Color(0.42, 0.88, 1.0)
				elif is_magma:
					bcol = Color(1.0, 0.46, 0.14)
				elif pr["type"] == "plasma":
					bcol = Color(0.32, 0.72, 1.0)
				_spawn_burst(pr["pos"], bcol, 7)
				AudioMgr.play_sfx("ice_hit" if is_ice else "hit", -7.0)
				hit_done = true
				break
		if hit_done:
			projectiles.remove_at(i)


func _damage_alien(a: Dictionary, dmg: float, apply_ice: bool) -> void:
	var eff_dmg: float = dmg
	if bool(a.get("heat_shield_active", false)):
		if apply_ice:
			a["heat_shield_active"] = false
			_spawn_vfx_explosion(Vector2(float(a["x"]), float(a["y"]) - 36.0), "blue", 180.0)
			_spawn_floating_text("❄ ESCUDO DE CALOR QUEBRADO!", Vector2(float(a["x"]), float(a["y"]) - 95.0), Color(0.42, 0.98, 1.0))
			AudioMgr.play_sfx("ice_hit", -1.0)
		else:
			eff_dmg = dmg * 0.55
	a["hp"] = float(a["hp"]) - eff_dmg
	a["hit_flash"] = 1.0
	a["mat"].set_shader_parameter("hit_flash", 1.0)
	if apply_ice:
		a["slow_timer"] = 5.0
		a["mat"].set_shader_parameter("freeze_amount", 1.0)
	a["hp_bg"].visible = true
	var ratio := clampf(float(a["hp"]) / float(a["max_hp"]), 0.0, 1.0)
	a["hp_fill"].size.x = 84.0 * ratio
	if bool(a["boss"]):
		boss_bar_fill.size.x = 800.0 * ratio

	if float(a["hp"]) <= 0.0:
		score += int(a["score"])
		aliens_killed += 1
		var is_heavy_unit: bool = bool(a["boss"]) or bool(GameData.ALIENS[a["id"]].get("vehicle", false))
		mega_charge = minf(100.0, mega_charge + (15.0 if is_heavy_unit else 5.0))
		var death_pos := Vector2(float(a["x"]), float(a["y"]) - 20.0)
		_spawn_burst(death_pos, Color(1.0, 0.62, 0.25), 18, bool(a["boss"]))
		if bool(a.get("glowing_food", false)):
			_spawn_food_drop(death_pos + Vector2(0, 14))
		if bool(a["boss"]):
			_spawn_coin_drop(death_pos, 220)
			_spawn_vfx_explosion(death_pos, "fire", 250.0)
			_notify_achievement("boss_slayer")
		elif is_heavy_unit:
			_spawn_coin_drop(death_pos, 45)
			_spawn_vfx_explosion(death_pos, "fire", 150.0)
		elif randf() < 0.35:
			_spawn_coin_drop(death_pos, 15)
		if bool(a["boss"]):
			screen_shake = 20.0
			AudioMgr.play_sfx("explosion", -1.0)
			var bname: String = str(GameData.ALIENS[a["id"]]["name"]).to_upper()
			_spawn_floating_text("%s DERROTADO! +%d" % [bname, int(a["score"])], Vector2(a["x"], a["y"] - 90), Color(1.0, 0.88, 0.35))
			boss_bar_box.visible = false
			boss_active = {}
		a["node"].queue_free()
		aliens.erase(a)


func _update_aliens(dt: float) -> void:
	for i in range(aliens.size() - 1, -1, -1):
		var a: Dictionary = aliens[i]
		if float(a["hit_flash"]) > 0.0:
			a["hit_flash"] = max(0.0, float(a["hit_flash"]) - dt * 6.0)
			a["mat"].set_shader_parameter("hit_flash", a["hit_flash"])

		var spd_mult := 1.0
		if float(a["slow_timer"]) > 0.0:
			a["slow_timer"] = max(0.0, float(a["slow_timer"]) - dt)
			spd_mult = 0.5
			a["mat"].set_shader_parameter("freeze_amount", min(1.0, float(a["slow_timer"])))
		else:
			a["mat"].set_shader_parameter("freeze_amount", 0.0)

		# Check blocking plant on same row
		var blocking = null
		for p in plants:
			if int(p["row"]) == int(a["row"]):
				var ppos: Vector2 = p["pos"]
				var dx: float = float(a["x"]) - ppos.x
				if dx > -16.0 and dx < 62.0:
					blocking = p
					break

		if blocking != null:
			# Attack plant
			a["bite_cd"] = float(a["bite_cd"]) - dt
			a["sprite"].rotation = sin(stage_elapsed * 12.0) * 0.06
			blocking["hp"] = float(blocking["hp"]) - float(a["dps"]) * spd_mult * dt
			blocking["hp_bg"].visible = true
			var pratio := clampf(float(blocking["hp"]) / float(blocking["max_hp"]), 0.0, 1.0)
			blocking["hp_fill"].size.x = 76.0 * pratio
			blocking["hp_fill"].color = Color(0.28, 0.94, 0.48) if pratio > 0.45 else Color(1.0, 0.35, 0.22)
			if float(a["bite_cd"]) <= 0.0:
				a["bite_cd"] = 0.55
				blocking["hit_flash"] = 0.85
				blocking["mat"].set_shader_parameter("hit_flash", 0.85)
				AudioMgr.play_sfx("hit", -9.0)
				# Evolved Wall-Nut Lv2 (Turtle) / Lv3 (Ent Colossus) counter-attack thorns!
				var bl_lv: int = int(blocking.get("level", 1))
				var b_def: Dictionary = GameData.PLANTS[blocking["id"]]
				if b_def.has("evolutions") and bl_lv >= 2:
					var thorns := float(b_def["evolutions"][bl_lv - 1].get("thorns", 0.0))
					if thorns > 0.0:
						_damage_alien(a, thorns, false)
						if not aliens.has(a):
							break
			if float(blocking["hp"]) <= 0.0:
				_spawn_burst(blocking["pos"], Color(0.75, 0.95, 0.55), 10)
				grid[int(blocking["row"])][int(blocking["col"])] = null
				blocking["node"].queue_free()
				plants.erase(blocking)
		else:
			# March left
			a["x"] = float(a["x"]) - float(a["speed"]) * spd_mult * dt
			a["walk_phase"] = float(a["walk_phase"]) + dt * (8.5 if a["id"] == "droid" else 5.5) * spd_mult
			var bob: float = absf(sin(float(a["walk_phase"]))) * 6.0
			a["node"].position = Vector2(float(a["x"]), float(a["y"]) - bob)
			a["sprite"].rotation = sin(float(a["walk_phase"])) * 0.035

		# Visual Damage FX (smoke + sparks on vehicles <50% HP) & Luminous Water Splashes in Stage 3 canals!
		a["fx_cd"] = float(a.get("fx_cd", 0.0)) - dt
		if float(a["fx_cd"]) <= 0.0:
			a["fx_cd"] = 0.22
			var adef: Dictionary = GameData.ALIENS[a["id"]]
			if bool(adef.get("vehicle", false)) and float(a["hp"]) < float(a["max_hp"]) * 0.5:
				_spawn_burst(Vector2(float(a["x"]) + randf_range(-16, 16), float(a["y"]) - 36.0), Color(0.18, 0.20, 0.24), 2)
				_spawn_burst(Vector2(float(a["x"]) + randf_range(-12, 12), float(a["y"]) - 30.0), Color(1.0, 0.70, 0.18), 2)
			if GameData.is_water_row(int(a["row"])):
				_spawn_burst(Vector2(float(a["x"]), float(a["y"]) + 18.0), Color(0.45, 0.96, 1.0), 2)

		# Check Hover-Mower trigger or Base Invasion using perspective left border!
		var m: Dictionary = mowers[int(a["row"])]
		var left_edge := float(m["left_edge"])
		if float(a["x"]) <= left_edge - 8.0:
			if not bool(m["spent"]) and not bool(m["active"]):
				m["active"] = true
				AudioMgr.play_sfx("mower", -1.0)
				screen_shake = 8.0
				_show_banner("HOVER-DRONE CEIFADOR ATIVADO NA FAIXA %d!" % (int(a["row"]) + 1), Color(0.35, 0.92, 1.0), 2.2)
			elif bool(m["spent"]) and float(a["x"]) <= left_edge - 95.0:
				_trigger_defeat()
				return


func _update_mowers(dt: float) -> void:
	for m in mowers:
		if not bool(m["active"]) or bool(m["spent"]):
			continue
		m["x"] = float(m["x"]) + 780.0 * dt
		m["node"].position.x = float(m["x"])
		_spawn_burst(Vector2(float(m["x"]) - 32, float(m["y"])), Color(0.32, 0.88, 1.0), 2)
		for i in range(aliens.size() - 1, -1, -1):
			var a: Dictionary = aliens[i]
			if int(a["row"]) == int(m["row"]) and abs(float(a["x"]) - float(m["x"])) <= 76.0:
				_damage_alien(a, 9999.0, false)
		if float(m["x"]) > 1980.0:
			m["spent"] = true
			m["active"] = false
			m["node"].visible = false


func _update_suns(dt: float) -> void:
	var target_ui := Vector2(100.0, 74.0)
	for i in range(suns.size() - 1, -1, -1):
		var s: Dictionary = suns[i]
		if bool(s["collected"]):
			s["pos"] = s["pos"].lerp(target_ui, min(1.0, dt * 11.0))
			s["node"].position = s["pos"]
			s["sprite"].scale = s["sprite"].scale.lerp(Vector2(0.05, 0.05), min(1.0, dt * 10.0))
			if s["pos"].distance_to(target_ui) < 32.0:
				s["node"].queue_free()
				suns.remove_at(i)
			continue

		if float(s["t"]) < float(s["flight_dur"]):
			s["t"] = min(float(s["flight_dur"]), float(s["t"]) + dt)
			var u := float(s["t"]) / float(s["flight_dur"])
			var p: Vector2 = s["start"].lerp(s["target"], u)
			if abs(s["start"].y - s["target"].y) < 160.0:
				p.y -= sin(u * PI) * 65.0
			s["pos"] = p
		s["node"].position = s["pos"]
		# Keep Hadouken blue comet tail oriented cinematically (slight shimmering sway, never tumbling!)
		s["sprite"].rotation = sin(stage_elapsed * 4.5 + i) * 0.08
		var pulse := 0.22 + sin(stage_elapsed * 6.5 + i) * 0.020
		s["sprite"].scale = Vector2(pulse, pulse)
		# Shimmering electric blue comet tail sparks
		s["spark_cd"] = float(s.get("spark_cd", 0.0)) - dt
		if float(s["spark_cd"]) <= 0.0:
			s["spark_cd"] = 0.14
			fx_particles.append({
				"pos": s["pos"] + Vector2(randf_range(8.0, 26.0), randf_range(-24.0, -6.0)),
				"vel": Vector2(randf_range(15.0, 48.0), randf_range(-42.0, -10.0)),
				"life": 0.36,
				"max_life": 0.36,
				"size": randf_range(4.0, 9.0),
				"color": Color(0.35, 0.90, 1.0),
			})

		# Mobile-friendly Auto-Comet collection (0.75s after landing/spawning)
		if GameData.auto_comet and float(s["t"]) >= float(s["flight_dur"]) and float(s["life"]) <= 12.75:
			s["collected"] = true
			sun_energy += int(s["value"])
			score += 10
			mega_charge = minf(100.0, mega_charge + 6.0)
			AudioMgr.play_sfx("sun", -5.0, 0.08)
			_spawn_floating_text("+%d ⚡" % int(s["value"]), s["pos"], Color(0.45, 0.94, 1.0))
			_spawn_burst(s["pos"], Color(0.28, 0.86, 1.0), 8)
			continue

		s["life"] = float(s["life"]) - dt
		if float(s["life"]) < 2.5:
			s["sprite"].modulate.a = clampf(float(s["life"]) / 2.5, 0.2, 1.0)
		if float(s["life"]) <= 0.0:
			s["node"].queue_free()
			suns.remove_at(i)


func _update_fx(dt: float) -> void:
	for i in range(fx_particles.size() - 1, -1, -1):
		var f: Dictionary = fx_particles[i]
		f["pos"] += f["vel"] * dt
		f["vel"] *= (1.0 - min(0.9, dt * 3.0))
		f["life"] -= dt
		if float(f["life"]) <= 0.0:
			fx_particles.remove_at(i)

	for i in range(vfx_explosions.size() - 1, -1, -1):
		var ex: Dictionary = vfx_explosions[i]
		ex["life"] = float(ex["life"]) - dt
		if float(ex["life"]) <= 0.0:
			vfx_explosions.remove_at(i)

	for i in range(coin_drops.size() - 1, -1, -1):
		var cd: Dictionary = coin_drops[i]
		cd["age"] = float(cd["age"]) + dt
		cd["life"] = float(cd["life"]) - dt
		if GameData.auto_comet and float(cd["age"]) > 0.65:
			var val: int = int(cd["value"])
			GameData.credits += val
			GameData.save_progress()
			AudioMgr.play_sfx("coin", -6.0, 0.06)
			_spawn_floating_text("+%d 🪙" % val, cd["pos"], Color(1.0, 0.88, 0.34))
			if GameData.credits >= 500:
				_notify_achievement("rich_commander")
			coin_drops.remove_at(i)
			continue
		if float(cd["life"]) <= 0.0:
			coin_drops.remove_at(i)

	for i in range(food_drops.size() - 1, -1, -1):
		var fd: Dictionary = food_drops[i]
		fd["age"] = float(fd["age"]) + dt
		fd["life"] = float(fd["life"]) - dt
		if GameData.auto_comet and float(fd["age"]) > 0.70 and plant_food_count < GameData.get_max_food_slots():
			plant_food_count += 1
			AudioMgr.play_sfx("plant_food", -6.0, 0.06)
			_spawn_floating_text("+1 ⚡ ADUBO!", fd["pos"], Color(0.45, 1.0, 0.58))
			food_drops.remove_at(i)
			continue
		if float(fd["life"]) <= 0.0:
			food_drops.remove_at(i)

	for i in range(floating_texts.size() - 1, -1, -1):
		var ft: Dictionary = floating_texts[i]
		ft["pos"].y -= 48.0 * dt
		ft["life"] -= dt
		if float(ft["life"]) <= 0.0:
			floating_texts.remove_at(i)


func _update_hud() -> void:
	var waves := GameData.get_stage_waves()
	lbl_sun.text = str(sun_energy)
	lbl_score.text = "PTS: %d" % score
	if lbl_credits_hud:
		lbl_credits_hud.text = "🪙 %d" % GameData.credits
	lbl_wave.text = "F%d • %d/%d" % [GameData.current_stage, wave_index, waves.size()]
	var prog := float(wave_index) / float(max(1, waves.size()))
	progress_fill.size.x = 318.0 * clampf(prog, 0.0, 1.0)

	for pid in GameData.PLANT_ORDER:
		var btn: Button = card_buttons[pid]
		var pdata: Dictionary = GameData.PLANTS[pid]
		var cd := float(cooldowns.get(pid, 0.0))
		var max_cd := float(pdata["cooldown"]) * GameData.get_cd_mult()
		var curtain: ColorRect = btn.get_node("Cooldown")
		curtain.size.y = 114.0 * clampf(cd / max(0.01, max_cd), 0.0, 1.0)
		var can_buy := (sun_energy >= int(pdata["cost"]) and cd <= 0.0)
		btn.modulate = Color(1, 1, 1, 1) if can_buy else Color(0.55, 0.58, 0.65, 0.85)
		btn.get_node("SelectedBorder").visible = (selected_plant == pid)

	if btn_food:
		btn_food.text = "⚡ ADUBO\n%d/%d (F)" % [plant_food_count, GameData.get_max_food_slots()]
		if food_mode:
			btn_food.modulate = Color(0.65, 1.0, 0.65)
		elif plant_food_count > 0:
			var fp: float = 0.86 + 0.14 * sin(ui_time * 6.0)
			btn_food.modulate = Color(fp, 1.0, fp)
		else:
			btn_food.modulate = Color(0.55, 0.60, 0.65)
	if btn_evolve:
		btn_evolve.modulate = Color(0.55, 1.0, 0.65) if evolve_mode else Color(1, 1, 1)
	if btn_mega:
		var pct: int = clampi(int(mega_charge), 0, 100)
		if pct >= 100:
			var mpulse: float = 0.85 + 0.25 * sin(ui_time * 8.0)
			btn_mega.text = "☄ MEGA\n100% (H)"
			btn_mega.modulate = Color(0.55 * mpulse + 0.45, 1.0, 1.0)
		else:
			btn_mega.text = "☄ MEGA\n%d%% (H)" % pct
			btn_mega.modulate = Color(0.62, 0.72, 0.82)
	if btn_auto:
		btn_auto.text = "🧲 AUTO\nON" if GameData.auto_comet else "🧲 AUTO\nOFF"
		btn_auto.modulate = Color(0.42, 1.0, 0.75) if GameData.auto_comet else Color(0.75, 0.80, 0.86)
	btn_shovel.modulate = Color(1.0, 0.85, 0.45) if shovel_mode else Color(1, 1, 1)


func _draw_grid_overlay() -> void:
	if state != State.PLAYING:
		return
	# Perspective 2.5D holographic highlight on hovered cell (only when planting/evolving/shoveling!)
	if hover_cell.x >= 0 and (selected_plant != "" or shovel_mode or evolve_mode):
		var quad := GameData.cell_quad(hover_cell.y, hover_cell.x)
		var col := Color(1.0, 0.35, 0.25, 0.36) if shovel_mode else (Color(0.32, 0.92, 1.0, 0.36) if evolve_mode else (Color(0.32, 0.98, 0.58, 0.32) if grid[hover_cell.y][hover_cell.x] == null else Color(1.0, 0.82, 0.25, 0.32)))
		grid_overlay.draw_colored_polygon(quad, col)
		var closed := PackedVector2Array([quad[0], quad[1], quad[2], quad[3], quad[0]])
		grid_overlay.draw_polyline(closed, col.lightened(0.45), 3.0, true)


func _draw_fx_layer() -> void:
	if state != State.PLAYING:
		return
	var font := ThemeDB.fallback_font
	# 1. Live shimmering electric-blue Hadouken aura, Aquatic Buoys (Stage 3), Thermal Platforms (Stage 4), Armor & Evolution Stars!
	for p in plants:
		var prow := int(p["row"])
		var dsc := GameData.row_depth_scale(prow)
		var foot: Vector2 = p["pos"] + Vector2(0.0, 22.0 * dsc)
		if GameData.is_water_row(prow):
			var is_aq := bool(GameData.PLANTS[p["id"]].get("aquatic", false))
			var wcol := Color(0.18, 0.98, 0.92, 0.55) if is_aq else Color(0.32, 0.84, 1.0, 0.65)
			fx_layer.draw_arc(foot, 46.0 * dsc, 0.0, TAU, 26, wcol, 4.5 * dsc, true)
			if not is_aq:
				fx_layer.draw_circle(foot, 38.0 * dsc, Color(0.12, 0.62, 0.88, 0.34))
		elif GameData.is_lava_row(prow):
			var is_py := bool(GameData.PLANTS[p["id"]].get("pyro", false))
			var lcol := Color(1.0, 0.56, 0.14, 0.70) if is_py else Color(1.0, 0.78, 0.32, 0.68)
			fx_layer.draw_arc(foot, 46.0 * dsc, 0.0, TAU, 26, lcol, 4.5 * dsc, true)
			if not is_py:
				fx_layer.draw_circle(foot, 38.0 * dsc, Color(0.28, 0.18, 0.16, 0.58))
		if bool(p.get("armored_food", false)):
			fx_layer.draw_arc(p["pos"] + Vector2(0, -18 * dsc), 52.0 * dsc, 0.0, TAU, 24, Color(1.0, 0.90, 0.32, 0.72), 4.0, true)
		if p["role"] == "sun":
			var head: Vector2 = p["pos"] + Vector2(0.0, -48.0 * dsc)
			var pulse := 0.5 + 0.5 * sin(stage_elapsed * 6.0 + float(p["row"]) * 1.7 + float(p["col"]))
			var r_aura := (34.0 + 4.5 * pulse) * dsc
			fx_layer.draw_arc(head, r_aura, 0.0, TAU, 28, Color(0.24, 0.84, 1.0, 0.42 + 0.26 * pulse), 4.0 * dsc, true)
			fx_layer.draw_arc(head, r_aura * 1.15, stage_elapsed * 2.2, stage_elapsed * 2.2 + 2.1, 12, Color(0.68, 0.96, 1.0, 0.65), 2.2 * dsc, true)
			fx_layer.draw_arc(head, r_aura * 1.15, stage_elapsed * 2.2 + PI, stage_elapsed * 2.2 + PI + 2.1, 12, Color(0.68, 0.96, 1.0, 0.65), 2.2 * dsc, true)
		var lv := int(p.get("level", 1))
		if lv >= 2:
			var stars := "★★★" if lv == 3 else "★★"
			fx_layer.draw_string(font, p["pos"] + Vector2(-24, -76 * dsc), stars, HORIZONTAL_ALIGNMENT_CENTER, -1, 18, Color(1.0, 0.90, 0.32))

	# 1B. Glowing Plant-Food Aura & Obsidian Boss Heat Shield on Aliens!
	for a in aliens:
		var apos := Vector2(float(a["x"]), float(a["y"]) - 28.0)
		if bool(a.get("glowing_food", false)):
			var gp := 0.5 + 0.5 * sin(stage_elapsed * 7.0)
			fx_layer.draw_arc(apos, 50.0 + 5.0 * gp, 0.0, TAU, 24, Color(0.42, 1.0, 0.52, 0.72), 4.0, true)
		if bool(a.get("heat_shield_active", false)):
			var sp2 := 0.5 + 0.5 * sin(stage_elapsed * 6.0)
			fx_layer.draw_arc(apos, 84.0 + 6.0 * sp2, 0.0, TAU, 32, Color(1.0, 0.44, 0.12, 0.80), 5.5, true)
			fx_layer.draw_string(font, apos + Vector2(-78, -94), "🔥 ESCUDO CALOR", HORIZONTAL_ALIGNMENT_CENTER, -1, 15, Color(1.0, 0.76, 0.32))

	# 2. Burning Ship Wreckage flames on ground
	for wf in wreck_fires:
		var wp: Vector2 = wf["pos"]
		fx_layer.draw_circle(wp, 38.0, Color(0.10, 0.08, 0.08, 0.58))
		fx_layer.draw_circle(wp + Vector2(0, -10), 22.0 + sin(stage_elapsed * 14.0) * 5.0, Color(1.0, 0.42, 0.10, 0.72))
		fx_layer.draw_circle(wp + Vector2(0, -14), 12.0, Color(1.0, 0.85, 0.30, 0.85))

	# 3. Real 4K Parachutes from DimGames catalog descending with alien paratroopers!
	var chute_scifi := _get_tex("res://assets/sprites/props/prop_chute_scifi.png")
	var chute_alien := _get_tex("res://assets/sprites/props/prop_chute_alien.png")
	for pa in parachutes:
		var pos: Vector2 = pa["pos"]
		if not bool(pa["chute_popped"]):
			var c_tex := chute_alien if pa["kind"] == "droid" else chute_scifi
			if c_tex:
				fx_layer.draw_texture_rect(c_tex, Rect2(pos + Vector2(-78, -172), Vector2(156, 156)), false)
		var tex: Texture2D = pa["tex"]
		if tex:
			var sz := Vector2(106, 106)
			fx_layer.draw_texture_rect(tex, Rect2(pos - sz * 0.5, sz), false)

	# 4. Falling Red Air Bombs & Real 4K Magma Missiles + ground warning ring
	var missile_tex := _get_tex("res://assets/sprites/vfx/proj_missile.png")
	for bm in air_bombs:
		var tpos: Vector2 = bm["target"]
		var bpos: Vector2 = bm["pos"]
		fx_layer.draw_arc(tpos, 34.0 + sin(stage_elapsed * 14.0) * 6.0, 0.0, TAU, 24, Color(1.0, 0.32, 0.16, 0.85), 3.0, true)
		if bool(bm.get("is_missile", false)) and missile_tex:
			fx_layer.draw_texture_rect(missile_tex, Rect2(bpos - Vector2(40, 40), Vector2(80, 80)), false)
		else:
			fx_layer.draw_circle(bpos, 16.0, Color(1.0, 0.24, 0.16, 0.45))
			fx_layer.draw_circle(bpos, 9.0, Color(1.0, 0.72, 0.35, 0.95))

	# 5. Interactive click-target indicator over flying Enemy Spaceships
	for au in air_units:
		if au["state"] == "flying" and au["kind"] != "helicopter":
			var ap: Vector2 = au["pos"]
			fx_layer.draw_arc(ap, 64.0 + sin(stage_elapsed * 8.0) * 5.0, 0.0, TAU, 28, Color(0.28, 0.90, 1.0, 0.52), 2.5, true)
			fx_layer.draw_string(font, ap + Vector2(-58, -72), "☄ CLICAR 75⚡", HORIZONTAL_ALIGNMENT_CENTER, -1, 16, Color(0.45, 0.96, 1.0))

	# 6. GIANT BLUE HADOUKEN COMET STRIKE streaking across the sky to crash enemy ships!
	var comet_tex := _get_tex("res://assets/sprites/props/prop_solar_orb.png")
	for cs in comet_strikes:
		var cp: Vector2 = cs["pos"]
		fx_layer.draw_line(cp + Vector2(160, -110), cp, Color(0.24, 0.82, 1.0, 0.65), 26.0)
		fx_layer.draw_line(cp + Vector2(140, -96), cp, Color(0.82, 0.98, 1.0, 0.90), 10.0)
		if comet_tex:
			fx_layer.draw_texture_rect(comet_tex, Rect2(cp - Vector2(96, 96), Vector2(192, 192)), false)

	# 7. Real 4K Catalog Projectiles (Bio, Ice, Plasma, Magma!)
	var t_bio := _get_tex("res://assets/sprites/vfx/proj_bio.png")
	var t_ice := _get_tex("res://assets/sprites/vfx/proj_ice.png")
	var t_pla := _get_tex("res://assets/sprites/vfx/proj_plasma.png")
	var t_mag := _get_tex("res://assets/sprites/vfx/proj_magma.png")
	for pr in projectiles:
		var pos: Vector2 = pr["pos"]
		var ptex: Texture2D = t_bio
		var glow_col := Color(0.35, 0.98, 0.45, 0.32)
		if pr["type"] == "ice":
			ptex = t_ice
			glow_col = Color(0.35, 0.88, 1.0, 0.36)
		elif pr["type"] == "plasma":
			ptex = t_pla
			glow_col = Color(0.45, 0.55, 1.0, 0.36)
		elif pr["type"] == "magma":
			ptex = t_mag
			glow_col = Color(1.0, 0.45, 0.12, 0.42)
		fx_layer.draw_circle(pos, 22.0, glow_col)
		if ptex:
			fx_layer.draw_texture_rect(ptex, Rect2(pos - Vector2(30, 30), Vector2(60, 60)), false)
		else:
			fx_layer.draw_circle(pos, 11.0, glow_col.lightened(0.4))

	# 7B. Real 4K Animated Catalog Explosions!
	for ex in vfx_explosions:
		var ratio_ex: float = clampf(float(ex["life"]) / float(ex["max_life"]), 0.0, 1.0)
		var sc_ex: float = lerpf(1.28, 0.45, ratio_ex)
		var sz_ex: float = float(ex["size"]) * sc_ex
		var ekind: String = ex["kind"]
		var etex: Texture2D = _get_tex("res://assets/sprites/vfx/vfx_exp_%s.png" % ekind)
		if etex:
			fx_layer.draw_texture_rect(etex, Rect2(ex["pos"] - Vector2(sz_ex * 0.5, sz_ex * 0.5), Vector2(sz_ex, sz_ex)), false, Color(1, 1, 1, clampf(ratio_ex * 1.4, 0.0, 1.0)))

	# 7C. Collectible Galactic Credit Coins & Cosmic Plant Food Capsules!
	var coin_tex := _get_tex("res://assets/sprites/props/prop_coin_credit.png")
	for cd in coin_drops:
		var cpos: Vector2 = cd["pos"] + Vector2(0, sin(stage_elapsed * 5.0) * 5.0)
		if coin_tex:
			fx_layer.draw_texture_rect(coin_tex, Rect2(cpos - Vector2(26, 26), Vector2(52, 52)), false)
	var food_tex := _get_tex("res://assets/sprites/props/prop_cosmic_food.png")
	for fd in food_drops:
		var fpos: Vector2 = fd["pos"] + Vector2(0, sin(stage_elapsed * 6.0) * 6.0)
		fx_layer.draw_arc(fpos, 34.0 + sin(stage_elapsed * 8.0) * 4.0, 0.0, TAU, 22, Color(0.45, 1.0, 0.58, 0.78), 3.0, true)
		if food_tex:
			fx_layer.draw_texture_rect(food_tex, Rect2(fpos - Vector2(28, 28), Vector2(56, 56)), false)

	# 8. Particles
	for f in fx_particles:
		var a := clampf(float(f["life"]) / float(f["max_life"]), 0.0, 1.0)
		var c: Color = f["color"]
		c.a = a
		fx_layer.draw_circle(f["pos"], float(f["size"]) * a, c)

	# 9. Floating combat / energy texts
	for ft in floating_texts:
		var c: Color = ft["color"]
		c.a = clampf(float(ft["life"]), 0.0, 1.0)
		fx_layer.draw_string(font, ft["pos"] - Vector2(54, 0), ft["text"], HORIZONTAL_ALIGNMENT_CENTER, -1, 22, c)


func _trigger_victory() -> void:
	state = State.VICTORY
	_close_radial()
	score += sun_energy * 2 + 1000 * GameData.current_stage
	var bonus_cred: int = 120 * GameData.current_stage
	GameData.credits += bonus_cred
	if score > GameData.best_score:
		GameData.best_score = score
	if GameData.current_stage == 1:
		GameData.stage1_cleared = true
		GameData.campaign_stage = max(GameData.campaign_stage, 2)
	elif GameData.current_stage == 2:
		GameData.stage2_cleared = true
		GameData.campaign_stage = max(GameData.campaign_stage, 3)
	elif GameData.current_stage == 3:
		GameData.stage3_cleared = true
		GameData.campaign_stage = max(GameData.campaign_stage, 4)
	else:
		GameData.stage4_cleared = true
		GameData.campaign_stage = max(GameData.campaign_stage, 5)
		_notify_achievement("volcano_hero")
	if GameData.credits >= 500:
		_notify_achievement("rich_commander")
	GameData.save_progress()
	AudioMgr.stop_bgm()
	AudioMgr.play_sfx("victory", -1.0, 0.0)
	var title_v := "★ FASE %d CONCLUÍDA! ★" % GameData.current_stage
	var body_v := ""
	if GameData.current_stage == 1:
		body_v = "O Posto Avançado dos Sóis Gêmeos está salvo!\nRecompensa: +%d 🪙 Créditos Galácticos\n\nPontuação Final: %d  (Recorde: %d)\nInimigos Eliminados: %d  •  Defensores: %d" % [bonus_cred, score, GameData.best_score, aliens_killed, plants_planted]
	elif GameData.current_stage == 2:
		body_v = "A Tempestade Orbital foi vencida — Cripta Holográfica M2 desbloqueada!\nRecompensa: +%d 🪙 Créditos Galácticos\n\nPontuação Final: %d  (Recorde: %d)" % [bonus_cred, score, GameData.best_score]
	elif GameData.current_stage == 3:
		body_v = "O Leviatã Crustáceo Supremo foi derrotado e a Base Oceânica está salva!\nRecompensa: +%d 🪙 Créditos Galácticos\n\nAvance agora para a FASE 4: Forja Vulcânica de Mustafar!" % bonus_cred
	else:
		title_v = "🔥 CAMPANHA GALÁCTICA CONCLUÍDA! 🔥"
		body_v = "O Senhor da Forja Obsidiana caiu nas fendas de Mustafar!\nRecompensa: +%d 🪙 Créditos Galácticos\n\nPontuação Final: %d  (Recorde: %d)\nInimigos Eliminados: %d  •  Defensores: %d" % [bonus_cred, score, GameData.best_score, aliens_killed, plants_planted]
	_show_modal(title_v, body_v, Color(0.42, 0.98, 0.62), false)
	if GameData.current_stage < 4:
		var next_st: int = GameData.current_stage + 1
		var btn_label := "▶ AVANÇAR PARA FASE 2 (TERRA & AR!)" if next_st == 2 else ("▶ AVANÇAR PARA FASE 3 (OCEÂNICA 4K!)" if next_st == 3 else "🔥 AVANÇAR PARA FASE 4 (FORJA MUSTAFAR!)")
		var card: PanelContainer = modal_panel.get_node("ModalCard")
		var vb: VBoxContainer = card.get_node("ModalBox")
		var btn_next := _make_button(btn_label, 580, 64, Color(0.08, 0.36, 0.56), Color(0.35, 0.92, 1.0), 22)
		btn_next.pressed.connect(func():
			AudioMgr.play_sfx("click")
			modal_panel.visible = false
			GameData.current_stage = next_st
			_start_stage1()
		)
		vb.add_child(btn_next)


func _trigger_defeat() -> void:
	state = State.DEFEAT
	_close_radial()
	if score > GameData.best_score:
		GameData.best_score = score
		GameData.save_progress()
	AudioMgr.stop_bgm()
	AudioMgr.play_sfx("defeat", -1.0, 0.0)
	var sname := "Forja Vulcânica de Mustafar" if GameData.current_stage == 4 else ("Base Oceânica Orbital" if GameData.current_stage == 3 else ("Tempestade Orbital" if GameData.current_stage == 2 else "Posto dos Sóis Gêmeos"))
	_show_modal(
		"BASE INVADIDA!",
		"Os alienígenas romperam as defesas da %s!\n\nOnda Alcançada: %d/%d  •  Pontuação: %d\nUse a Loja Galáctica para fortalecer sua base e tente novamente!" % [sname, wave_index, GameData.get_stage_waves().size(), score],
		Color(1.0, 0.32, 0.28),
		false
	)
