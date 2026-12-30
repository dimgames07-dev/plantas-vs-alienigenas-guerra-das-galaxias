extends Node2D

enum State { SPLASH, TITLE, PLAYING, PAUSED, VICTORY, DEFEAT }

var state: State = State.SPLASH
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

# Cached textures & shaders
var tex_cache: Dictionary = {}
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
var title_panel: Control
var hud_panel: Control
var modal_panel: Control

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
	_preload_textures()
	_build_layers()
	_build_splash_ui()
	_build_title_ui()
	_build_hud_ui()
	_build_modal_ui()
	_enter_splash()
	if "--qa-shot" in OS.get_cmdline_user_args():
		call_deferred("_run_qa_capture")


func _run_qa_capture() -> void:
	var out_dir := "C:/Users/DIM/.gemini/antigravity/brain/cac90f99-dda1-4e63-af63-d93d63252e3c/"
	_enter_title()
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(out_dir + "qa_title_screen.png")

	_start_stage1()
	sun_energy = 950
	_try_place_plant("solaris", 0, 0)
	_try_place_plant("solaris", 2, 0)
	_try_place_plant("solaris", 4, 0)
	_try_place_plant("disparadora", 1, 1)
	_try_place_plant("crioflor", 2, 1)
	_try_place_plant("canhao_plasma", 3, 1)
	_try_place_plant("carnivora", 0, 3)
	_try_place_plant("muralha", 1, 4)
	_try_place_plant("muralha", 2, 4)
	_try_place_plant("muralha", 3, 4)
	_try_place_plant("cereja_nova", 4, 5)
	sun_energy = 250
	for k in cooldowns.keys():
		cooldowns[k] = 0.0
	_update_hud()
	_spawn_alien("trooper", 0)
	_spawn_alien("heavy", 1)
	_spawn_alien("bounty", 2)
	_spawn_alien("droid", 3)
	_spawn_alien("overlord", 2)
	# Place aliens mid-field so screenshot looks alive and heroic
	var xs := [1260.0, 1180.0, 1340.0, 1120.0, 1520.0]
	for idx in range(min(aliens.size(), xs.size())):
		aliens[idx]["x"] = xs[idx]
		aliens[idx]["node"].position.x = xs[idx]
	_spawn_projectile(1, GameData.cell_to_world(1, 2) + Vector2(20, -24), "bio", 24.0)
	_spawn_projectile(2, GameData.cell_to_world(2, 2) + Vector2(50, -24), "ice", 24.0)
	_spawn_projectile(3, GameData.cell_to_world(3, 2) + Vector2(30, -24), "plasma", 26.0)
	_spawn_sun(GameData.cell_to_world(0, 1), GameData.cell_to_world(0, 1), 25)
	banner_box.visible = false
	for _k in range(6):
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(out_dir + "qa_gameplay_stage1.png")
	print("QA_CAPTURES_OK")
	get_tree().quit()


func _preload_textures() -> void:
	var paths := [
		"res://assets/ui/dimgames_logo.jpg",
		"res://assets/ui/cover_art_4k.png",
		"res://assets/ui/app_icon.png",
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


func _build_title_ui() -> void:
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

	# Soft lower gradient backdrop so buttons are super legible without hiding cover art
	var bottom_bar := PanelContainer.new()
	bottom_bar.position = Vector2(400, 790)
	bottom_bar.size = Vector2(1120, 214)
	bottom_bar.add_theme_stylebox_override("panel", _style_box(Color(0.04, 0.06, 0.12, 0.86), Color(0.92, 0.72, 0.28, 0.88), 22, 2, 28, 16))
	title_panel.add_child(bottom_bar)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 14)
	bottom_bar.add_child(vb)

	var row_btns := HBoxContainer.new()
	row_btns.alignment = BoxContainer.ALIGNMENT_CENTER
	row_btns.add_theme_constant_override("separation", 22)
	vb.add_child(row_btns)

	var btn_play := _make_button("▶  JOGAR FASE 1 — POSTO DOS SÓIS GÊMEOS", 520, 68, Color(0.10, 0.48, 0.28), Color(0.45, 0.96, 0.62), 25)
	btn_play.pressed.connect(func():
		AudioMgr.play_sfx("click")
		_start_stage1()
	)
	row_btns.add_child(btn_play)

	var btn_diff := _make_button("DIFICULDADE: " + GameData.difficulty, 320, 68, Color(0.14, 0.20, 0.34), Color(0.96, 0.78, 0.34), 21)
	btn_diff.pressed.connect(func():
		AudioMgr.play_sfx("click")
		var order := ["NORMAL", "VETERANO", "GALACTICO"]
		var idx := (order.find(GameData.difficulty) + 1) % order.size()
		GameData.difficulty = order[idx]
		GameData.save_progress()
		btn_diff.text = "DIFICULDADE: " + GameData.difficulty
	)
	row_btns.add_child(btn_diff)

	var info := Label.new()
	info.name = "TitleStats"
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info.add_theme_font_size_override("font_size", 19)
	info.add_theme_color_override("font_color", Color(0.84, 0.90, 0.98))
	vb.add_child(info)

	var footer := Label.new()
	footer.text = "Controles: Clique / Toque para coletar Energia Solar e plantar nas 5 faixas  •  Atalhos 1–7, X (Pá), Espaço (Pausa)  •  Dimgames® v1.0.0"
	footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	footer.add_theme_font_size_override("font_size", 16)
	footer.add_theme_color_override("font_color", Color(0.68, 0.76, 0.88))
	vb.add_child(footer)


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

	# Solar Energy Counter Box
	var sun_box := PanelContainer.new()
	sun_box.custom_minimum_size = Vector2(158, 114)
	sun_box.add_theme_stylebox_override("panel", _style_box(Color(0.14, 0.11, 0.04, 0.95), Color(1.0, 0.82, 0.25), 14, 2))
	hb.add_child(sun_box)

	var svb := VBoxContainer.new()
	svb.alignment = BoxContainer.ALIGNMENT_CENTER
	sun_box.add_child(svb)

	var s_icon := TextureRect.new()
	s_icon.texture = _get_tex("res://assets/sprites/props/prop_solar_orb.png")
	s_icon.custom_minimum_size = Vector2(54, 54)
	s_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	s_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	svb.add_child(s_icon)

	lbl_sun = Label.new()
	lbl_sun.text = "150"
	lbl_sun.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_sun.add_theme_font_size_override("font_size", 32)
	lbl_sun.add_theme_color_override("font_color", Color(1.0, 0.92, 0.48))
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

	var btn_menu := _make_button("⌂ TELA INICIAL", 230, 62, Color(0.24, 0.16, 0.12), Color(0.95, 0.72, 0.35), 21)
	btn_menu.pressed.connect(func():
		AudioMgr.play_sfx("click")
		modal_panel.visible = false
		_enter_title()
	)
	row.add_child(btn_menu)


func _enter_splash() -> void:
	state = State.SPLASH
	splash_panel.visible = true
	title_panel.visible = false
	hud_panel.visible = false
	modal_panel.visible = false
	var tw := create_tween()
	splash_panel.modulate.a = 0.0
	tw.tween_property(splash_panel, "modulate:a", 1.0, 0.55)
	tw.tween_interval(1.35)
	tw.tween_property(splash_panel, "modulate:a", 0.0, 0.45)
	tw.tween_callback(_enter_title)


func _enter_title() -> void:
	state = State.TITLE
	_clear_world()
	splash_panel.visible = false
	title_panel.visible = true
	hud_panel.visible = false
	modal_panel.visible = false
	ghost_sprite.visible = false
	var stats_lbl: Label = title_panel.find_child("TitleStats", true, false)
	if stats_lbl:
		var cleared_txt := "★ FASE 1 CONQUISTADA!" if GameData.stage1_cleared else "FASE 1: POSTO AVANÇADO DOS SÓIS GÊMEOS"
		stats_lbl.text = "%s   |   RECORDE: %d PTS   |   PRÓXIMA ATUALIZAÇÃO: FASE 2 (LUA DE GELO)" % [cleared_txt, GameData.best_score]
	AudioMgr.play_bgm("bgm_title")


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
	title_panel.visible = false
	hud_panel.visible = true
	modal_panel.visible = false
	game_speed = 1.0
	btn_speed.text = "1×"
	score = 0
	sun_energy = 150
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

	_show_banner("FASE 1 — DEFENDA O POSTO DOS SÓIS GÊMEOS!", Color(0.48, 0.96, 0.65), 3.0)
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
			_enter_title()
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
		if pos.distance_to(s["pos"]) <= 78.0:
			s["collected"] = true
			sun_energy += int(s["value"])
			score += 10
			AudioMgr.play_sfx("sun", -3.0, 0.08)
			_spawn_floating_text("+%d" % int(s["value"]), s["pos"], Color(1.0, 0.92, 0.35))
			_spawn_burst(s["pos"], Color(1.0, 0.88, 0.32), 10)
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
	var base_sc := 0.23 * dsc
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
	sp.scale = Vector2(0.18, 0.18)
	node.add_child(sp)
	world_layer.add_child(node)

	suns.append({
		"pos": start_pos,
		"start": start_pos,
		"target": target_pos,
		"t": 0.0,
		"flight_dur": 1.35 if abs(start_pos.y - target_pos.y) > 220.0 else 0.65,
		"life": 13.0,
		"value": value,
		"collected": false,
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

	# Sky solar orbs falling periodically onto the perspective lawn
	sky_sun_timer -= dt
	if sky_sun_timer <= 0.0:
		sky_sun_timer = randf_range(7.0, 9.2)
		var r_rand := randi() % GameData.ROWS
		var c_rand := randi() % GameData.COLS
		var tpos := GameData.cell_to_world(r_rand, c_rand) + Vector2(randf_range(-24, 24), randf_range(-12, 12))
		_spawn_sun(Vector2(tpos.x, 120.0), tpos, 25)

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

	# Check Victory
	if wave_index >= GameData.STAGE1_WAVES.size() and spawn_queue.is_empty() and aliens.is_empty():
		_trigger_victory()


func _update_waves(dt: float) -> void:
	# Process queued wave spawns
	for i in range(spawn_queue.size() - 1, -1, -1):
		var item: Dictionary = spawn_queue[i]
		item["time"] -= dt
		if item["time"] <= 0.0:
			_spawn_alien(item["type"], int(item["row"]))
			spawn_queue.remove_at(i)

	if wave_index >= GameData.STAGE1_WAVES.size():
		return

	wave_timer -= dt
	# Accelerate next wave slightly if board is empty after wave 1
	if wave_index > 0 and aliens.is_empty() and spawn_queue.is_empty() and wave_timer > 2.2:
		wave_timer = 2.2

	if wave_timer <= 0.0:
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
		s["sprite"].rotation += dt * 0.9
		var pulse := 0.18 + sin(stage_elapsed * 5.0 + i) * 0.015
		s["sprite"].scale = Vector2(pulse, pulse)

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
