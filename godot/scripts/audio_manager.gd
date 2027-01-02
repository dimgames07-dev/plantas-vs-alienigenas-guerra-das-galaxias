extends Node

var bgm_player: AudioStreamPlayer
var voice_player: AudioStreamPlayer
var sfx_pool: Array[AudioStreamPlayer] = []
var current_bgm: String = ""
var streams: Dictionary = {}

const AUDIO_FILES := {
	"bgm_title": "res://assets/audio/bgm_title.wav",
	"bgm_stage1": "res://assets/audio/bgm_stage1.wav",
	"bgm_stage2": "res://assets/audio/bgm_stage2.wav",
	"bgm_stage3": "res://assets/audio/bgm_stage3.wav",
	"bgm_stage4": "res://assets/audio/bgm_stage4.wav",
	"bgm_stage5": "res://assets/audio/bgm_stage5.wav",
	"bgm_stage6": "res://assets/audio/bgm_stage6.wav",
	"bgm_boss": "res://assets/audio/bgm_boss.wav",
	"intro_narration": "res://assets/audio/intro_narration.wav",
	"hadouken_narration": "res://assets/audio/hadouken_intro_narration.wav",
	"evolve": "res://assets/audio/sfx_evolve.wav",
	"heli": "res://assets/audio/sfx_heli_rotor.wav",
	"ship_crash": "res://assets/audio/sfx_ship_crash.wav",
	"vine_grow": "res://assets/audio/sfx_vine_grow.wav",
	"mega_hadouken": "res://assets/audio/sfx_mega_hadouken.wav",
	"splash": "res://assets/audio/sfx_water_splash.wav",
	"plant_food": "res://assets/audio/sfx_plant_food.wav",
	"lava_rumble": "res://assets/audio/sfx_lava_rumble.wav",
	"coin": "res://assets/audio/sfx_coin.wav",
	"boss_siren": "res://assets/audio/sfx_boss_siren.wav",
	"blizzard": "res://assets/audio/sfx_blizzard.wav",
	"portal": "res://assets/audio/sfx_portal.wav",
	"plant": "res://assets/audio/sfx_plant.wav",
	"sun": "res://assets/audio/sfx_sun_collect.wav",
	"pea": "res://assets/audio/sfx_pea_shot.wav",
	"ice": "res://assets/audio/sfx_ice_shot.wav",
	"cannon": "res://assets/audio/sfx_cannon_shot.wav",
	"hit": "res://assets/audio/sfx_hit.wav",
	"ice_hit": "res://assets/audio/sfx_ice_hit.wav",
	"chomp": "res://assets/audio/sfx_chomp.wav",
	"explosion": "res://assets/audio/sfx_explosion.wav",
	"mower": "res://assets/audio/sfx_mower.wav",
	"wave_horn": "res://assets/audio/sfx_wave_horn.wav",
	"victory": "res://assets/audio/sfx_victory.wav",
	"defeat": "res://assets/audio/sfx_defeat.wav",
	"click": "res://assets/audio/sfx_ui_click.wav",
}


func _ready() -> void:
	bgm_player = AudioStreamPlayer.new()
	bgm_player.volume_db = -8.0
	add_child(bgm_player)
	bgm_player.finished.connect(_on_bgm_finished)

	voice_player = AudioStreamPlayer.new()
	voice_player.volume_db = -1.5
	add_child(voice_player)

	for i in range(14):
		var p := AudioStreamPlayer.new()
		p.volume_db = -4.0
		add_child(p)
		sfx_pool.append(p)

	for key in AUDIO_FILES.keys():
		var path: String = AUDIO_FILES[key]
		if ResourceLoader.exists(path):
			streams[key] = load(path)
	apply_volumes()


func _vol_to_db(v: float, base_db: float) -> float:
	if v <= 0.01:
		return -80.0
	return base_db + linear_to_db(clampf(v, 0.01, 1.0))


func apply_volumes() -> void:
	if bgm_player:
		bgm_player.volume_db = _vol_to_db(GameData.vol_bgm, -8.5)
	if voice_player:
		voice_player.volume_db = _vol_to_db(GameData.vol_voice, -1.0)


func _on_bgm_finished() -> void:
	if current_bgm != "" and not GameData.muted:
		bgm_player.play()


func play_bgm(key: String) -> void:
	if current_bgm == key and bgm_player.playing:
		apply_volumes()
		return
	current_bgm = key
	if GameData.muted or GameData.vol_bgm <= 0.01:
		bgm_player.stop()
		return
	if streams.has(key):
		bgm_player.stream = streams[key]
		bgm_player.volume_db = _vol_to_db(GameData.vol_bgm, -8.5)
		bgm_player.play()


func stop_bgm() -> void:
	current_bgm = ""
	bgm_player.stop()


func play_sfx(key: String, vol_db: float = -4.0, pitch_var: float = 0.06) -> void:
	if GameData.muted or GameData.vol_sfx <= 0.01 or not streams.has(key):
		return
	for p in sfx_pool:
		if not p.playing:
			p.stream = streams[key]
			p.volume_db = _vol_to_db(GameData.vol_sfx, vol_db)
			p.pitch_scale = randf_range(1.0 - pitch_var, 1.0 + pitch_var)
			p.play()
			return


func play_voice(key: String) -> void:
	if GameData.muted or GameData.vol_voice <= 0.01 or not streams.has(key):
		return
	voice_player.stop()
	voice_player.stream = streams[key]
	voice_player.volume_db = _vol_to_db(GameData.vol_voice, -1.0)
	voice_player.play()


func stop_voice() -> void:
	if voice_player:
		voice_player.stop()


func toggle_mute() -> bool:
	GameData.muted = not GameData.muted
	if GameData.muted:
		bgm_player.stop()
		voice_player.stop()
	elif current_bgm != "":
		play_bgm(current_bgm)
	return GameData.muted
