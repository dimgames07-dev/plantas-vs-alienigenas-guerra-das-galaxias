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
var hover_cell: Vector2i = Vector2i(-1, -1)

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
var floating_texts: Array = []
var cooldowns: Dictionary = {}

# Cached textures, fonts & shaders
var tex_cache: Dictionary = {}
var font_display: Font
var font_ui: Font
var shader_25d: Shader
var shader_atmo: Shader

# Layer nodes
var bg_layer: Node2D
var arena_sprite: Sprite2D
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
var hud_panel: Control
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
	_build_hud_ui()
	_build_modal_ui()
	_build_almanac_ui()
	_build_options_ui()
	_enter_splash()
	if "--qa-shot" in OS.get_cmdline_user_args():
		call_deferred("_run_qa_capture")


func _run_qa_capture() -> void:
	var out_dir := "C:/Users/DIM/.gemini/antigravity/brain/cac90f99-dda1-4e63-af63-d93d63252e3c/"
	# 1. Intro Act 1 live frame
	_enter_intro()
	intro_time = 2.2
	_update_intro_visuals(0.0)
	for _i in range(4):
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(out_dir + "qa_v11_intro_act1.png")

	# 2. Light Title Screen T1 (Neon Green Pulsing INICIAR AVENTURA, no box + DimGames bottom-right)
	_enter_title()
	for _i in range(4):
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(out_dir + "qa_v11_title_t1.png")

	# 3. Secondary Menu M1 (Stone & Steel Crypt)
	GameData.menu_theme_pref = "M1"
	_enter_menu()
	for _i in range(4):
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(out_dir + "qa_v11_menu_m1.png")

	# 4. Secondary Menu M2 (Holographic Crypt)
	GameData.menu_theme_pref = "M2"
	_refresh_menu_layout()
	for _i in range(4):
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(out_dir + "qa_v11_menu_m2.png")

	# 5. Live Gameplay with Super Girassol Hadouken + Blue Hadouken Comets!
	GameData.menu_theme_pref = "AUTO"
	GameData.game_mode = "ADVENTURE"
	_start_stage1()
	sun_energy = 950
	_try_place_plant("solaris", 0, 0)
	_try_place_plant("solaris", 2, 0)
	_try_place_plant("solaris", 4, 0)
	_try_place_plant("disparadora", 1, 1)
	_try_place_plant("crioflor", 2, 1)
	_try_place_plant("canhao_plasma", 3, 1)
	_try_place_plant("muralha", 2, 4)
	sun_energy = 250
	for k in cooldowns.keys():
		cooldowns[k] = 0.0
	_update_hud()
	_spawn_alien("trooper", 0)
	_spawn_alien("heavy", 1)
	_spawn_alien("bounty", 2)
	_spawn_alien("overlord", 2)
	var xs := [1260.0, 1180.0, 1340.0, 1520.0]
	for idx in range(min(aliens.size(), xs.size())):
		aliens[idx]["x"] = xs[idx]
		aliens[idx]["node"].position.x = xs[idx]
	# Spawn 2 luminous Blue Hadouken Comets in flight / garden
	_spawn_sun(Vector2(1060.0, 320.0), Vector2(880.0, 560.0), 25)
	_spawn_sun(GameData.cell_to_world(2, 0) + Vector2(56, -40), GameData.cell_to_world(2, 0) + Vector2(85, -18), 25)
	banner_box.visible = false
	for _i in range(8):
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(out_dir + "qa_v11_gameplay_hadouken.png")

	print("QA_V11_CAPTURES_OK")
	get_tree().quit()


func _preload_textures() -> void:
	var paths := [
		"res://assets/ui/dimgames_logo.jpg",
		"res://assets/ui/cover_art_4k.png",
		"res://assets/ui/menu_m1_crypt.png",
		"res://assets/ui/menu_m2_holo.png",
		"res://assets/ui/app_icon.png",
		"res://assets/intro/intro_act1.png",
		"res://assets/intro/intro_act2.png",
		"res://assets/intro/intro_act3.png",
		"res://assets/intro/pre_act1.png",
		"res://assets/intro/pre_act2.png",
		"res://assets/intro/pre_act3.png",
		"res://assets/backgrounds/stage1_arena_4k.png",
		"res://assets/sprites/props/prop_hover_mower.png",
		"res://assets/sprites/props/prop_hover_mower_n.png",
		"res://assets/sprites/props/prop_solar_orb.png",
	]
	for p in GameData.PLANTS.values():
		paths.append(p["texture"])
		paths.append(p["normal"])
	for a in GameData.ALIENS.values():
		paths.append(a["texture"])
		paths.append(a["normal"])
	for path in paths:
		if ResourceLoader.exists(path):
			tex_cache[path] = load(path)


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
	sub.text = "UMA PRODUÇÃO CINEMATOGRÁFICA 4K • FASE 1"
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
	# OPTION T1 LIGHT CINEMATIC: Clean 4K cover art, DimGames® in bottom-right sand,
	# and pulsing fluorescent neon-green "INICIAR AVENTURA" centered at bottom with NO black box!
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

	# Outer neon aura label behind the button (pure green glow, zero black box!)
	lbl_start_glow = Label.new()
	lbl_start_glow.text = "INICIAR AVENTURA"
	lbl_start_glow.position = Vector2(610, 968)
	lbl_start_glow.size = Vector2(700, 96)
	lbl_start_glow.pivot_offset = Vector2(350, 48)
	lbl_start_glow.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_start_glow.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl_start_glow.add_theme_font_override("font", font_display)
	lbl_start_glow.add_theme_font_size_override("font_size", 68)
	lbl_start_glow.add_theme_color_override("font_color", Color(0.18, 1.0, 0.36, 0.42))
	lbl_start_glow.add_theme_color_override("font_outline_color", Color(0.08, 0.95, 0.32, 0.65))
	lbl_start_glow.add_theme_constant_override("outline_size", 18)
	lbl_start_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_panel.add_child(lbl_start_glow)

	# Transparent boxless button directly centered where DIMGAMES used to be
	btn_start_neon = Button.new()
	btn_start_neon.text = "INICIAR AVENTURA"
	btn_start_neon.position = Vector2(610, 968)
	btn_start_neon.size = Vector2(700, 96)
	btn_start_neon.pivot_offset = Vector2(350, 48)
	btn_start_neon.flat = true
	btn_start_neon.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var empty_sb := StyleBoxEmpty.new()
	btn_start_neon.add_theme_stylebox_override("normal", empty_sb)
	btn_start_neon.add_theme_stylebox_override("hover", empty_sb)
	btn_start_neon.add_theme_stylebox_override("pressed", empty_sb)
	btn_start_neon.add_theme_stylebox_override("focus", empty_sb)
	btn_start_neon.add_theme_font_override("font", font_display)
	btn_start_neon.add_theme_font_size_override("font_size", 64)
	btn_start_neon.add_theme_color_override("font_color", Color(0.32, 1.0, 0.42, 1.0))
	btn_start_neon.add_theme_color_override("font_hover_color", Color(0.75, 1.0, 0.72, 1.0))
	btn_start_neon.add_theme_color_override("font_pressed_color", Color(1.0, 1.0, 0.85, 1.0))
	btn_start_neon.add_theme_color_override("font_outline_color", Color(0.02, 0.24, 0.08, 0.96))
	btn_start_neon.add_theme_constant_override("outline_size", 8)
	btn_start_neon.add_theme_color_override("font_shadow_color", Color(0.10, 0.95, 0.34, 0.75))
	btn_start_neon.add_theme_constant_override("shadow_offset_x", 0)
	btn_start_neon.add_theme_constant_override("shadow_offset_y", 0)
	btn_start_neon.add_theme_constant_override("shadow_outline_size", 14)
	btn_start_neon.pressed.connect(func():
		AudioMgr.play_sfx("click")
		_enter_menu()
	)
	title_panel.add_child(btn_start_neon)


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

	# Discreet top-left campaign & Crypt theme toggle pill so player can preview both M1 and M2 anytime
	menu_theme_badge = _make_button("CRIPTA: M1 JARDIM (Fases 1–3)  •  TROCAR P/ M2", 470, 44, Color(0.05, 0.08, 0.14, 0.78), Color(0.95, 0.78, 0.36, 0.85), 17)
	menu_theme_badge.position = Vector2(28, 22)
	menu_theme_badge.pressed.connect(func():
		AudioMgr.play_sfx("click")
		var cur := GameData.get_active_menu_theme()
		GameData.menu_theme_pref = "M2" if cur == "M1" else "M1"
		GameData.save_progress()
		_refresh_menu_layout()
	)
	menu_panel.add_child(menu_theme_badge)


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

	var main_slots: Array
	var base_slots: Array
	if not is_m2:
		# Exact coordinates calibrated over menu_m1_crypt.png
		main_slots = [
			{"txt": "AVENTURA", "sub": "Fase 1 — Posto dos Sóis Gêmeos", "rect": Rect2(1148, 232, 496, 102), "rot": -4.0, "cb": func(): _start_mode("ADVENTURE")},
			{"txt": "SOBREVIVÊNCIA", "sub": "Hordas Infinitas  •  Recorde: %d" % GameData.best_score, "rect": Rect2(1148, 376, 488, 102), "rot": -2.0, "cb": func(): _start_mode("SURVIVAL")},
			{"txt": "MINI-JOGOS", "sub": "Chuva Solar 2× — Ação Acelerada", "rect": Rect2(1148, 514, 482, 98), "rot": 0.0, "cb": func(): _start_mode("MINIGAME")},
			{"txt": "ALMANAQUE 4K", "sub": "7 Plantas & 5 Invasores Galácticos", "rect": Rect2(1148, 650, 476, 98), "rot": 2.0, "cb": _open_almanac},
		]
		base_slots = [
			{"txt": "OPÇÕES", "rect": Rect2(1042, 845, 174, 70), "rot": 3.0, "cb": _open_options},
			{"txt": "VER INTRO", "rect": Rect2(1244, 862, 196, 74), "rot": 3.5, "cb": _enter_intro},
			{"txt": "CAPA", "rect": Rect2(1462, 882, 194, 76), "rot": 4.0, "cb": _enter_title},
		]
	else:
		# Exact coordinates calibrated over menu_m2_holo.png
		main_slots = [
			{"txt": "AVENTURA", "sub": "Fase 1 — Posto dos Sóis Gêmeos", "rect": Rect2(1182, 138, 540, 108), "rot": -4.2, "cb": func(): _start_mode("ADVENTURE")},
			{"txt": "SOBREVIVÊNCIA", "sub": "Hordas Infinitas  •  Recorde: %d" % GameData.best_score, "rect": Rect2(1196, 268, 514, 104), "rot": -2.8, "cb": func(): _start_mode("SURVIVAL")},
			{"txt": "MINI-JOGOS", "sub": "Chuva Solar 2× — Ação Acelerada", "rect": Rect2(1208, 392, 490, 102), "rot": -1.4, "cb": func(): _start_mode("MINIGAME")},
			{"txt": "ALMANAQUE 4K", "sub": "7 Plantas & 5 Invasores Galácticos", "rect": Rect2(1218, 516, 468, 94), "rot": 0.0, "cb": _open_almanac},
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
	ttl.text = "ALMANAQUE GALÁCTICO 4K — PLANTAS & INVASORES DA FASE 1"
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
	h1.text = "PLANTAS DEFENSORAS (7)"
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
	h2.text = "INVASORES SPACE OPERA (5)"
	h2.add_theme_font_override("font", font_display)
	h2.add_theme_font_size_override("font_size", 30)
	h2.add_theme_color_override("font_color", Color(1.0, 0.45, 0.36))
	content.add_child(h2)

	var g_aliens := GridContainer.new()
	g_aliens.columns = 5
	g_aliens.add_theme_constant_override("h_separation", 12)
	g_aliens.add_theme_constant_override("v_separation", 12)
	content.add_child(g_aliens)

	for aid in ["trooper", "heavy", "bounty", "droid", "overlord"]:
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
	card.position = Vector2(560, 230)
	card.size = Vector2(800, 560)
	card.add_theme_stylebox_override("panel", _style_box(Color(0.06, 0.09, 0.16, 0.97), Color(0.95, 0.78, 0.34), 22, 3, 32, 26))
	options_panel.add_child(card)

	var vb := VBoxContainer.new()
	vb.name = "OptBox"
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 20)
	card.add_child(vb)


func _open_almanac() -> void:
	almanac_panel.visible = true


func _open_options() -> void:
	options_panel.visible = true
	var vb: VBoxContainer = options_panel.find_child("OptBox", true, false)
	for c in vb.get_children():
		c.queue_free()

	var ttl := Label.new()
	ttl.text = "OPÇÕES DA GALÁXIA"
	ttl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ttl.add_theme_font_override("font", font_display)
	ttl.add_theme_font_size_override("font_size", 46)
	ttl.add_theme_color_override("font_color", Color(0.98, 0.84, 0.38))
	vb.add_child(ttl)

	var b_diff := _make_button("DIFICULDADE: " + GameData.difficulty, 520, 62, Color(0.12, 0.22, 0.36), Color(0.45, 0.88, 1.0), 22)
	b_diff.pressed.connect(func():
		AudioMgr.play_sfx("click")
		var order := ["NORMAL", "VETERANO", "GALACTICO"]
		GameData.difficulty = order[(order.find(GameData.difficulty) + 1) % order.size()]
		GameData.save_progress()
		b_diff.text = "DIFICULDADE: " + GameData.difficulty
	)
	vb.add_child(b_diff)

	var b_theme := _make_button("TEMA DO MENU CRIPTA: " + GameData.menu_theme_pref, 520, 62, Color(0.14, 0.24, 0.20), Color(0.45, 0.96, 0.62), 22)
	b_theme.pressed.connect(func():
		AudioMgr.play_sfx("click")
		var order := ["AUTO", "M1", "M2"]
		GameData.menu_theme_pref = order[(order.find(GameData.menu_theme_pref) + 1) % order.size()]
		GameData.save_progress()
		b_theme.text = "TEMA DO MENU CRIPTA: " + GameData.menu_theme_pref
		_refresh_menu_layout()
	)
	vb.add_child(b_theme)

	var b_audio := _make_button("ÁUDIO: " + ("MUDO" if GameData.muted else "LIGADO"), 520, 62, Color(0.22, 0.16, 0.28), Color(0.86, 0.56, 1.0), 22)
	b_audio.pressed.connect(func():
		var m := AudioMgr.toggle_mute()
		b_audio.text = "ÁUDIO: " + ("MUDO" if m else "LIGADO")
	)
	vb.add_child(b_audio)

	var b_close := _make_button("✓ CONCLUIR", 280, 58, Color(0.12, 0.48, 0.28), Color(0.45, 0.98, 0.62), 22)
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
	hb.add_theme_constant_override("separation", 12)
	tray.add_child(hb)

	# Hadouken Blue Energy Counter Box
	var sun_box := PanelContainer.new()
	sun_box.custom_minimum_size = Vector2(158, 114)
	sun_box.add_theme_stylebox_override("panel", _style_box(Color(0.04, 0.10, 0.18, 0.95), Color(0.28, 0.86, 1.0), 14, 2))
	hb.add_child(sun_box)

	var svb := VBoxContainer.new()
	svb.alignment = BoxContainer.ALIGNMENT_CENTER
	sun_box.add_child(svb)

	var s_icon := TextureRect.new()
	s_icon.texture = _get_tex("res://assets/sprites/props/prop_solar_orb.png")
	s_icon.custom_minimum_size = Vector2(62, 56)
	s_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	s_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	svb.add_child(s_icon)

	lbl_sun = Label.new()
	lbl_sun.text = "150"
	lbl_sun.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_sun.add_theme_font_size_override("font_size", 32)
	lbl_sun.add_theme_color_override("font_color", Color(0.55, 0.94, 1.0))
	svb.add_child(lbl_sun)

	# 7 Plant Cards
	for i in range(GameData.PLANT_ORDER.size()):
		var pid: String = GameData.PLANT_ORDER[i]
		var pdata: Dictionary = GameData.PLANTS[pid]
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(154, 114)
		btn.tooltip_text = "%s (%d Sol)\n%s" % [pdata["name"], int(pdata["cost"]), pdata["desc"]]
		btn.add_theme_stylebox_override("normal", _style_box(Color(0.09, 0.14, 0.22, 0.95), pdata["accent"], 12, 2))
		btn.add_theme_stylebox_override("hover", _style_box(Color(0.15, 0.23, 0.34, 0.98), Color(1, 1, 1), 12, 2))
		btn.add_theme_stylebox_override("pressed", _style_box(Color(0.18, 0.32, 0.28, 1.0), Color(1.0, 0.9, 0.35), 12, 3))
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
		picon.custom_minimum_size = Vector2(64, 62)
		picon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		picon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.add_child(picon)

		var pname := Label.new()
		pname.text = "%d. %s" % [i + 1, pdata["short"]]
		pname.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		pname.add_theme_font_size_override("font_size", 15)
		pname.add_theme_color_override("font_color", Color(0.95, 0.98, 1.0))
		pname.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.add_child(pname)

		var pcost := Label.new()
		pcost.text = "☀ %d" % int(pdata["cost"])
		pcost.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		pcost.add_theme_font_size_override("font_size", 16)
		pcost.add_theme_color_override("font_color", Color(1.0, 0.88, 0.38))
		pcost.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.add_child(pcost)

		# Cooldown curtain
		var cd_curtain := ColorRect.new()
		cd_curtain.name = "Cooldown"
		cd_curtain.color = Color(0.02, 0.04, 0.08, 0.58)
		cd_curtain.size = Vector2(154, 0)
		cd_curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(cd_curtain)

		# Selection glow border
		var sel_rect := ReferenceRect.new()
		sel_rect.name = "SelectedBorder"
		sel_rect.size = Vector2(154, 114)
		sel_rect.border_color = Color(1.0, 0.92, 0.32, 1.0)
		sel_rect.border_width = 4.0
		sel_rect.editor_only = false
		sel_rect.visible = false
		sel_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(sel_rect)

		card_buttons[pid] = btn

	# Shovel button
	btn_shovel = _make_button("⛏ PÁ\n(X)", 108, 114, Color(0.28, 0.14, 0.12), Color(0.96, 0.45, 0.36), 18)
	btn_shovel.pressed.connect(_toggle_shovel)
	hb.add_child(btn_shovel)

	# Right utility panel (Score, Speed, Pause, Mute)
	var util_vb := VBoxContainer.new()
	util_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	util_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	util_vb.add_theme_constant_override("separation", 6)
	hb.add_child(util_vb)

	lbl_score = Label.new()
	lbl_score.text = "PONTOS: 0"
	lbl_score.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	lbl_score.add_theme_font_size_override("font_size", 22)
	lbl_score.add_theme_color_override("font_color", Color(0.98, 0.92, 0.55))
	util_vb.add_child(lbl_score)

	lbl_wave = Label.new()
	lbl_wave.text = "FASE 1 • ONDA 0/10"
	lbl_wave.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	lbl_wave.add_theme_font_size_override("font_size", 16)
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
		var btn_res := _make_button("▶ CONTINUAR", 240, 62, Color(0.12, 0.46, 0.28), Color(0.45, 0.95, 0.62), 22)
		btn_res.pressed.connect(func():
			AudioMgr.play_sfx("click")
			_toggle_pause()
		)
		row.add_child(btn_res)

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
	_clear_world()
	splash_panel.visible = false
	intro_panel.visible = false
	title_panel.visible = true
	menu_panel.visible = false
	hud_panel.visible = false
	modal_panel.visible = false
	almanac_panel.visible = false
	options_panel.visible = false
	ghost_sprite.visible = false
	AudioMgr.play_bgm("bgm_title")


func _enter_menu() -> void:
	state = State.MENU
	_clear_world()
	splash_panel.visible = false
	intro_panel.visible = false
	title_panel.visible = false
	menu_panel.visible = true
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
	floating_texts.clear()
	spawn_queue.clear()
	boss_active = {}
	if boss_bar_box:
		boss_bar_box.visible = false


func _start_stage1() -> void:
	_clear_world()
	state = State.PLAYING
	splash_panel.visible = false
	intro_panel.visible = false
	title_panel.visible = false
	menu_panel.visible = false
	hud_panel.visible = true
	modal_panel.visible = false
	almanac_panel.visible = false
	options_panel.visible = false
	game_speed = 1.0
	btn_speed.text = "1×"
	score = 0
	sun_energy = 250 if GameData.game_mode == "MINIGAME" else 150
	selected_plant = ""
	shovel_mode = false
	wave_index = 0
	wave_timer = 7.5
	stage_elapsed = 0.0
	sky_sun_timer = 4.5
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
		sp.material = _make_25d_mat("res://assets/sprites/props/prop_hover_mower_n.png", Color(0.35, 0.92, 1.0, 0.72), 0.005, 4.0)
		m_node.add_child(sp)
		world_layer.add_child(m_node)
		mowers.append({"row": r, "x": pos.x, "y": pos.y, "left_edge": b.x, "active": false, "spent": false, "node": m_node, "sprite": sp})

	var mode_banner := "FASE 1 — DEFENDA O POSTO DOS SÓIS GÊMEOS!"
	if GameData.game_mode == "SURVIVAL":
		mode_banner = "SOBREVIVÊNCIA INFINITA — RESISTA O MÁXIMO QUE PUDER!"
	elif GameData.game_mode == "MINIGAME":
		mode_banner = "MINI-JOGO: CHUVA SOLAR 2× — ENERGIA DOBRADA!"
	_show_banner(mode_banner, Color(0.48, 0.96, 0.65), 3.0)
	AudioMgr.play_bgm("bgm_stage1")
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
	if selected_plant == pid:
		selected_plant = ""
		ghost_sprite.visible = false
	else:
		selected_plant = pid
		ghost_sprite.texture = _get_tex(pdata["texture"])
		ghost_sprite.scale = Vector2(0.24, 0.24)
	_update_hud()


func _toggle_shovel() -> void:
	if state != State.PLAYING:
		return
	AudioMgr.play_sfx("click", -6.0)
	selected_plant = ""
	ghost_sprite.visible = false
	shovel_mode = not shovel_mode
	_update_hud()


func _toggle_pause() -> void:
	if state == State.PLAYING:
		state = State.PAUSED
		_show_modal(
			"JOGO PAUSADO",
			"Fase 1 — Posto dos Sóis Gêmeos\nOnda atual: %d/%d  •  Pontos: %d" % [wave_index, GameData.STAGE1_WAVES.size(), score],
			Color(0.45, 0.85, 1.0),
			true
		)
	elif state == State.PAUSED:
		state = State.PLAYING
		modal_panel.visible = false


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
			if selected_plant != "" or shovel_mode:
				selected_plant = ""
				shovel_mode = false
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
		var num_idx := -1
		if event.keycode >= KEY_1 and event.keycode <= KEY_7:
			num_idx = event.keycode - KEY_1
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
			ghost_sprite.visible = false
			_update_hud()
			return
		if event.button_index == MOUSE_BUTTON_LEFT:
			# Ignore clicks inside top HUD tray
			if pos.y < 150.0:
				return
			# 1. Try collecting nearby Solar Orbs first (generous mobile-friendly hit radius!)
			if _try_collect_sun(pos):
				return
			# 2. Try planting or shoveling in grid cell
			var cell := GameData.world_to_cell(pos)
			if cell.x >= 0:
				if shovel_mode:
					_remove_plant_at(cell.y, cell.x)
				elif selected_plant != "":
					_try_place_plant(selected_plant, cell.y, cell.x)


func _try_collect_sun(pos: Vector2) -> bool:
	for i in range(suns.size() - 1, -1, -1):
		var s: Dictionary = suns[i]
		if s["collected"]:
			continue
		if pos.distance_to(s["pos"]) <= 84.0:
			s["collected"] = true
			sun_energy += int(s["value"])
			score += 10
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
	cooldowns[pid] = float(pdata["cooldown"])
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
		"slow_timer": 0.0,
		"hit_flash": 0.0,
		"walk_phase": randf() * TAU,
		"bite_cd": 0.0,
		"node": node,
		"sprite": sp,
		"base_scale": sc,
		"mat": mat,
		"hp_bg": hp_bg,
		"hp_fill": hp_fill,
	}
	aliens.append(obj)
	if obj["boss"]:
		boss_active = obj
		boss_bar_box.visible = true
		boss_bar_fill.size.x = 800.0


func _spawn_projectile(row: int, pos: Vector2, ptype: String, dmg: float) -> void:
	projectiles.append({
		"row": row,
		"pos": pos,
		"type": ptype,
		"damage": dmg,
		"speed": 690.0 if ptype == "plasma" else 610.0,
	})


func _spawn_burst(pos: Vector2, col: Color, count: int = 12, big: bool = false) -> void:
	for i in range(count):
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
		# Smooth fluorescent neon-green pulse on INICIAR AVENTURA (no black box!)
		var pulse := 0.5 + 0.5 * sin(ui_time * 3.8)
		var sc := 1.0 + 0.045 * pulse
		btn_start_neon.scale = Vector2(sc, sc)
		lbl_start_glow.scale = Vector2(sc * 1.03, sc * 1.03)
		btn_start_neon.add_theme_color_override("font_color", Color(lerpf(0.16, 0.52, pulse), 1.0, lerpf(0.32, 0.58, pulse), 1.0))
		lbl_start_glow.modulate.a = lerpf(0.30, 0.88, pulse)
		return
	if state != State.PLAYING:
		return

	var dt := delta * game_speed
	stage_elapsed += dt

	# Screen shake decay
	if screen_shake > 0.0:
		screen_shake = max(0.0, screen_shake - delta * 26.0)
		position = Vector2(randf_range(-screen_shake, screen_shake), randf_range(-screen_shake, screen_shake))
	else:
		position = Vector2.ZERO

	# Banner timer
	if banner_timer > 0.0:
		banner_timer -= delta
		if banner_timer <= 0.0:
			banner_box.visible = false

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
	if GameData.game_mode != "SURVIVAL" and wave_index >= GameData.STAGE1_WAVES.size() and spawn_queue.is_empty() and aliens.is_empty():
		_trigger_victory()


func _update_waves(dt: float) -> void:
	# Process queued wave spawns
	for i in range(spawn_queue.size() - 1, -1, -1):
		var item: Dictionary = spawn_queue[i]
		item["time"] -= dt
		if item["time"] <= 0.0:
			_spawn_alien(item["type"], int(item["row"]))
			spawn_queue.remove_at(i)

	if GameData.game_mode != "SURVIVAL" and wave_index >= GameData.STAGE1_WAVES.size():
		return

	wave_timer -= dt
	# Accelerate next wave slightly if board is empty after wave 1
	if wave_index > 0 and aliens.is_empty() and spawn_queue.is_empty() and wave_timer > 2.2:
		wave_timer = 2.2

	if wave_timer <= 0.0:
		if GameData.game_mode == "SURVIVAL" and wave_index >= GameData.STAGE1_WAVES.size():
			wave_index += 1
			var count := mini(14, 5 + wave_index / 2)
			var pool := ["trooper", "heavy", "bounty", "droid"]
			for idx in range(count):
				var aid: String = "overlord" if (idx == count - 1 and wave_index % 5 == 0) else pool[randi() % pool.size()]
				spawn_queue.append({"time": float(idx) * 0.9, "type": aid, "row": randi() % GameData.ROWS})
			if wave_index % 5 == 0:
				AudioMgr.play_sfx("wave_horn", -2.0, 0.02)
				_show_banner("SOBREVIVÊNCIA — ONDA %d (LORDE SOMBRIO!)" % wave_index, Color(1.0, 0.32, 0.25), 3.2)
			wave_timer = 14.0
			return
		var wdata: Dictionary = GameData.STAGE1_WAVES[wave_index]
		wave_index += 1
		var spawns: Array = wdata["spawns"]
		for idx in range(spawns.size()):
			var aid: String = spawns[idx]
			var row := 2 if aid == "overlord" else randi() % GameData.ROWS
			spawn_queue.append({
				"time": float(idx) * (0.95 if bool(wdata["huge"]) else 1.65),
				"type": aid,
				"row": row,
			})
		if bool(wdata["huge"]):
			AudioMgr.play_sfx("wave_horn", -2.0, 0.02)
			screen_shake = 10.0
			_show_banner(str(wdata.get("label", "GRANDE ONDA!")), Color(1.0, 0.32, 0.25), 4.0)
		if bool(wdata["boss"]):
			AudioMgr.play_bgm("bgm_boss")
		if wave_index < GameData.STAGE1_WAVES.size():
			wave_timer = float(GameData.STAGE1_WAVES[wave_index]["delay"])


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
		if role == "sun":
			p["timer"] -= dt
			if p["timer"] <= 0.0:
				p["timer"] = float(GameData.PLANTS["solaris"]["interval"])
				p["glow"] = 1.3
				var start: Vector2 = p["pos"] + Vector2(0, -34)
				var dest: Vector2 = p["pos"] + Vector2(randf_range(-38, 38), randf_range(16, 42))
				_spawn_sun(start, dest, 25)
		elif role == "shooter" or role == "double_shooter":
			if int(p["burst_pending"]) > 0:
				p["burst_delay"] -= dt
				if p["burst_delay"] <= 0.0:
					p["burst_pending"] = 0
					var pdata2: Dictionary = GameData.PLANTS[p["id"]]
					_spawn_projectile(int(p["row"]), p["pos"] + Vector2(46, -24), pdata2["proj_type"], float(pdata2["damage"]))
					AudioMgr.play_sfx("cannon", -5.0)
					p["sprite"].position.x = -7.0
			p["timer"] -= dt
			if p["timer"] <= 0.0 and _has_alien_in_row(int(p["row"]), p["pos"].x):
				var pdata: Dictionary = GameData.PLANTS[p["id"]]
				p["timer"] = float(pdata["interval"])
				p["glow"] = 0.8
				_spawn_projectile(int(p["row"]), p["pos"] + Vector2(46, -24), pdata["proj_type"], float(pdata["damage"]))
				if pdata["proj_type"] == "ice":
					AudioMgr.play_sfx("ice", -5.0)
				elif pdata["proj_type"] == "plasma":
					AudioMgr.play_sfx("cannon", -5.0)
					p["burst_pending"] = 1
					p["burst_delay"] = 0.18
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
	_spawn_burst(center, Color(1.0, 0.45, 0.18), 34, true)
	_spawn_burst(center, Color(1.0, 0.92, 0.42), 18, true)
	_spawn_floating_text("SUPERNOVA!", center + Vector2(0, -40), Color(1.0, 0.55, 0.25))

	for i in range(aliens.size() - 1, -1, -1):
		var a: Dictionary = aliens[i]
		if abs(int(a["row"]) - row) <= 1 and abs(float(a["x"]) - center.x) <= GameData.CELL_W * 1.65:
			_damage_alien(a, 1800.0, false)

	p["node"].queue_free()
	grid[row][col] = null


func _update_projectiles(dt: float) -> void:
	for i in range(projectiles.size() - 1, -1, -1):
		var pr: Dictionary = projectiles[i]
		pr["pos"].x += float(pr["speed"]) * dt
		if pr["pos"].x > 1960.0:
			projectiles.remove_at(i)
			continue
		var hit_done := false
		for a in aliens:
			if int(a["row"]) == int(pr["row"]) and abs(float(a["x"]) - pr["pos"].x) <= 44.0:
				var is_ice: bool = (pr["type"] == "ice")
				_damage_alien(a, float(pr["damage"]), is_ice)
				var bcol := Color(0.45, 0.95, 0.55)
				if is_ice:
					bcol = Color(0.42, 0.88, 1.0)
				elif pr["type"] == "plasma":
					bcol = Color(0.32, 0.72, 1.0)
				_spawn_burst(pr["pos"], bcol, 7)
				AudioMgr.play_sfx("ice_hit" if is_ice else "hit", -7.0)
				hit_done = true
				break
		if hit_done:
			projectiles.remove_at(i)


func _damage_alien(a: Dictionary, dmg: float, apply_ice: bool) -> void:
	a["hp"] = float(a["hp"]) - dmg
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
		_spawn_burst(Vector2(a["x"], a["y"] - 20), Color(1.0, 0.62, 0.25), 18, bool(a["boss"]))
		if bool(a["boss"]):
			screen_shake = 20.0
			AudioMgr.play_sfx("explosion", -1.0)
			_spawn_floating_text("LORDE SOMBRIO DERROTADO! +1500", Vector2(a["x"], a["y"] - 90), Color(1.0, 0.88, 0.35))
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

	for i in range(floating_texts.size() - 1, -1, -1):
		var ft: Dictionary = floating_texts[i]
		ft["pos"].y -= 48.0 * dt
		ft["life"] -= dt
		if float(ft["life"]) <= 0.0:
			floating_texts.remove_at(i)


func _update_hud() -> void:
	lbl_sun.text = str(sun_energy)
	lbl_score.text = "PONTOS: %d" % score
	lbl_wave.text = "FASE 1 • ONDA %d/%d" % [wave_index, GameData.STAGE1_WAVES.size()]
	var prog := float(wave_index) / float(GameData.STAGE1_WAVES.size())
	progress_fill.size.x = 318.0 * clampf(prog, 0.0, 1.0)

	for pid in GameData.PLANT_ORDER:
		var btn: Button = card_buttons[pid]
		var pdata: Dictionary = GameData.PLANTS[pid]
		var cd := float(cooldowns.get(pid, 0.0))
		var max_cd := float(pdata["cooldown"])
		var curtain: ColorRect = btn.get_node("Cooldown")
		curtain.size.y = 114.0 * clampf(cd / max(0.01, max_cd), 0.0, 1.0)
		var can_buy := (sun_energy >= int(pdata["cost"]) and cd <= 0.0)
		btn.modulate = Color(1, 1, 1, 1) if can_buy else Color(0.55, 0.58, 0.65, 0.85)
		btn.get_node("SelectedBorder").visible = (selected_plant == pid)

	btn_shovel.modulate = Color(1.0, 0.85, 0.45) if shovel_mode else Color(1, 1, 1)


func _draw_grid_overlay() -> void:
	if state != State.PLAYING:
		return
	# Perspective 2.5D holographic highlight on hovered cell (only when planting/shoveling, leaving the 4K lawn pure!)
	if hover_cell.x >= 0 and (selected_plant != "" or shovel_mode):
		var quad := GameData.cell_quad(hover_cell.y, hover_cell.x)
		var col := Color(1.0, 0.35, 0.25, 0.36) if shovel_mode else (Color(0.32, 0.98, 0.58, 0.32) if grid[hover_cell.y][hover_cell.x] == null else Color(1.0, 0.25, 0.25, 0.32))
		grid_overlay.draw_colored_polygon(quad, col)
		var closed := PackedVector2Array([quad[0], quad[1], quad[2], quad[3], quad[0]])
		grid_overlay.draw_polyline(closed, col.lightened(0.45), 3.0, true)


func _draw_fx_layer() -> void:
	if state != State.PLAYING:
		return
	# Live shimmering electric-blue Hadouken aura & arcs pulsing around every Super Girassol head!
	for p in plants:
		if p["role"] == "sun":
			var dsc := GameData.row_depth_scale(int(p["row"]))
			var head: Vector2 = p["pos"] + Vector2(0.0, -48.0 * dsc)
			var pulse := 0.5 + 0.5 * sin(stage_elapsed * 6.0 + float(p["row"]) * 1.7 + float(p["col"]))
			var r_aura := (34.0 + 4.5 * pulse) * dsc
			fx_layer.draw_arc(head, r_aura, 0.0, TAU, 28, Color(0.24, 0.84, 1.0, 0.42 + 0.26 * pulse), 4.0 * dsc, true)
			fx_layer.draw_arc(head, r_aura * 1.15, stage_elapsed * 2.2, stage_elapsed * 2.2 + 2.1, 12, Color(0.68, 0.96, 1.0, 0.65), 2.2 * dsc, true)
			fx_layer.draw_arc(head, r_aura * 1.15, stage_elapsed * 2.2 + PI, stage_elapsed * 2.2 + PI + 2.1, 12, Color(0.68, 0.96, 1.0, 0.65), 2.2 * dsc, true)
	# Glowing plasma / cryo projectiles
	for pr in projectiles:
		var pos: Vector2 = pr["pos"]
		if pr["type"] == "ice":
			fx_layer.draw_circle(pos, 18.0, Color(0.35, 0.85, 1.0, 0.32))
			fx_layer.draw_circle(pos, 11.0, Color(0.68, 0.95, 1.0, 0.95))
			fx_layer.draw_circle(pos, 5.5, Color(1.0, 1.0, 1.0, 1.0))
		elif pr["type"] == "plasma":
			fx_layer.draw_line(pos - Vector2(26, 0), pos + Vector2(6, 0), Color(0.25, 0.68, 1.0, 0.55), 14.0)
			fx_layer.draw_circle(pos, 14.0, Color(0.45, 0.86, 1.0, 0.95))
			fx_layer.draw_circle(pos, 7.0, Color(1.0, 1.0, 1.0, 1.0))
		else:
			fx_layer.draw_circle(pos, 16.0, Color(0.35, 0.98, 0.45, 0.30))
			fx_layer.draw_circle(pos, 10.5, Color(0.52, 1.0, 0.55, 0.95))
			fx_layer.draw_circle(pos, 5.0, Color(0.95, 1.0, 0.90, 1.0))

	# Particles
	for f in fx_particles:
		var a := clampf(float(f["life"]) / float(f["max_life"]), 0.0, 1.0)
		var c: Color = f["color"]
		c.a = a
		fx_layer.draw_circle(f["pos"], float(f["size"]) * a, c)

	# Floating combat / sun texts
	var font := ThemeDB.fallback_font
	for ft in floating_texts:
		var c: Color = ft["color"]
		c.a = clampf(float(ft["life"]), 0.0, 1.0)
		fx_layer.draw_string(font, ft["pos"] - Vector2(40, 0), ft["text"], HORIZONTAL_ALIGNMENT_CENTER, -1, 24, c)


func _trigger_victory() -> void:
	state = State.VICTORY
	score += sun_energy * 2 + 1000
	if score > GameData.best_score:
		GameData.best_score = score
	GameData.stage1_cleared = true
	GameData.save_progress()
	AudioMgr.stop_bgm()
	AudioMgr.play_sfx("victory", -1.0, 0.0)
	_show_modal(
		"★ FASE 1 CONCLUÍDA! ★",
		"O Posto Avançado dos Sóis Gêmeos está salvo!\n\nPontuação Final: %d  (Recorde: %d)\nAlienígenas Eliminados: %d  •  Plantas Cultivadas: %d\n\nPróxima Atualização Dimgames®: Fase 2 — Lua de Gelo!" % [score, GameData.best_score, aliens_killed, plants_planted],
		Color(0.42, 0.98, 0.62),
		false
	)


func _trigger_defeat() -> void:
	state = State.DEFEAT
	if score > GameData.best_score:
		GameData.best_score = score
		GameData.save_progress()
	AudioMgr.stop_bgm()
	AudioMgr.play_sfx("defeat", -1.0, 0.0)
	_show_modal(
		"BASE INVADIDA!",
		"Os alienígenas romperam as defesas do Posto dos Sóis Gêmeos!\n\nOnda Alcançada: %d/%d  •  Pontuação: %d\nReorganize suas Plantas Galácticas e tente novamente!" % [wave_index, GameData.STAGE1_WAVES.size(), score],
		Color(1.0, 0.32, 0.28),
		false
	)
