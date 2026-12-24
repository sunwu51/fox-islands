extends Node
## Autoload. Plays sound effects by name and keeps the music running across restarts.

const SOUND_NAMES: Array[String] = ["jump", "land", "step", "coin", "bounce", "checkpoint", "fall", "win"]
const VOICES := 10

var _sounds: Dictionary[String, AudioStream] = {}
var _players: Array[AudioStreamPlayer] = []
var _next := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Loaded here, not preloaded: autoloads compile before a fresh checkout has imported its sounds.
	for sound in SOUND_NAMES:
		_sounds[sound] = _load_sound(sound)
	for i in VOICES:
		_players.append(_add_player(-5.0))

	var stream := _load_sound("music")
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_end = roundi(stream.get_length() * stream.mix_rate)
	var music := _add_player(-17.0)
	music.stream = stream
	music.play()


func play(sound: String, pitch := 1.0) -> void:
	var player := _players[_next]
	_next = (_next + 1) % VOICES
	player.stream = _sounds[sound]
	player.pitch_scale = pitch
	player.play()


func _load_sound(sound: String) -> AudioStreamWAV:
	return load("res://assets/sounds/%s.wav" % sound)


func _add_player(volume_db: float) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.volume_db = volume_db
	add_child(player)
	return player
