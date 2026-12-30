extends Node

const Waters := preload("res://scripts/world/apex_waters.gd")
const IMPACTS := {
	"wood": preload("res://assets/audio/chop.wav"),
	"rock": preload("res://assets/audio/stone.wav"),
	"flesh": preload("res://assets/audio/thud.wav"),
}
const BUBBLES := preload("res://assets/audio/bubbles.wav")
const RUSH := preload("res://assets/audio/rush.wav")
const TIMBER := preload("res://assets/audio/timber.wav")
const PULSE := preload("res://assets/audio/pulse.wav")
const ABYSS := preload("res://assets/audio/abyss.wav")

@onready var _player = get_parent().player
var playback := DisplayServer.get_name() != "headless"
var _waves: AudioStreamPlayer
var _deep: AudioStreamPlayer
var _leaves: AudioStreamPlayer
var _rain: AudioStreamPlayer
var _filter: AudioEffectLowPassFilter
var _under := 0.0
var _pulse_left := 0.0
var _creak_left := 5.0
var _bubble_left := 0.0
var _rumble_left := 7.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_filter = AudioServer.get_bus_effect(AudioServer.get_bus_index("Ambiente"), 0)
	_filter.cutoff_hz = 19000
	_waves = _loop(preload("res://assets/audio/waves.wav"))
	_deep = _loop(preload("res://assets/audio/deep.wav"))
	_leaves = _loop(preload("res://assets/audio/leaves.wav"))
	_rain = _loop(preload("res://assets/audio/rain.wav"))
	_player.impact.connect(_impact)
	_player.raft.shore_impact.connect(_grounding)


func _loop(stream: AudioStream) -> AudioStreamPlayer:
	var source := AudioStreamPlayer.new()
	source.bus = &"Ambiente"
	source.stream = stream
	source.volume_db = -60
	add_child(source)
	if playback:
		source.play()
	return source


func _spot(stream: AudioStream, point: Vector3, gain: float, pitch: float, radius := 6.0) -> void:
	if not playback:
		return
	var source := AudioStreamPlayer3D.new()
	source.bus = &"Ambiente"
	source.stream = stream
	source.volume_db = gain
	source.pitch_scale = pitch
	source.unit_size = radius
	source.max_db = gain
	source.max_distance = radius * 3.5
	source.finished.connect(source.queue_free)
	add_child(source)
	source.global_position = point
	source.play()


func _near(stream: AudioStream, gain: float, pitch := 1.0) -> void:
	if not playback:
		return
	var source := AudioStreamPlayer.new()
	source.bus = &"Partida"
	source.stream = stream
	source.volume_db = gain
	source.pitch_scale = pitch
	source.finished.connect(source.queue_free)
	add_child(source)
	source.play()


var _crack: AudioStreamWAV


func shot(point: Vector3) -> void:
	if not playback:
		return
	if not _crack:
		# Sharp transient followed by a low report and a short wash of filtered noise.
		_crack = AudioStreamWAV.new()
		_crack.format = AudioStreamWAV.FORMAT_16_BITS
		_crack.mix_rate = 22050
		var bytes := PackedByteArray()
		bytes.resize(22050)
		var tail := 0.0
		for i in 11025:
			var t := float(i)/22050
			var noise := _rng.randf_range(-1.0,1.0)
			tail = lerpf(tail,noise,.18)
			var snap := noise*exp(-t*84.0) + .58*sin(540*t+2.5*sin(t*252))*exp(-t*28.0)
			bytes.encode_s16(2*i,int(27200*tanh(snap+tail*1.9*exp(-t*11))))
		_crack.data = bytes
	_spot(_crack,point,-6,_rng.randf_range(.96,1.04),12)


func _impact(surface: String, point: Vector3) -> void:
	_spot(IMPACTS[surface], point, -6, _rng.randf_range(0.88, 1.09))


func _grounding(point: Vector3) -> void:
	_spot(TIMBER, point, -4, 0.76)
	if _player.raft.is_player_on_deck(_player):
		_player._jolt = 0.9


func lunge(point: Vector3, boss: bool) -> void:
	_spot(RUSH, point, -2 if boss else -4, 0.68 if boss else 1.15, 22 if boss else 9)


func _process(delta: float) -> void:
	if not playback:
		return
	var pos: Vector3 = _player.camera.global_position
	var depth := maxf(0, _player.water_level - pos.y)
	var wet: bool = _player.is_head_underwater
	_under = move_toward(_under, 1.0 if wet else 0.0, delta * 3.5)
	_filter.cutoff_hz = lerpf(19000, 1450, _under)
	var on_deck: bool = _player.raft.is_player_on_deck(_player)
	var inland := smoothstep(1.9, 5.0, pos.y) if not on_deck else 0.0
	_waves.volume_linear = (1.0 - _under * 0.95) * (0.27 - inland * 0.21)
	_deep.volume_linear = _under * (0.26 + 0.24 * smoothstep(2, 46, depth))
	_leaves.volume_linear = inland * 0.14
	_rain.volume_linear = clampf(minf(_player.rain_left, 32.0 - _player.rain_left), 0.0, 1.0) * 0.17
	_pulse_left -= delta
	_creak_left -= delta
	_bubble_left -= delta
	_rumble_left -= delta
	if _pulse_left <= 0.0 and not _player.is_dead and (_player.health < 25 or (wet and _player.status_bars.ascent_warning)):
		_near(PULSE, -7)
		_pulse_left = 2.8
	if _creak_left <= 0 and on_deck:
		_spot(TIMBER, _player.raft.global_position, -14, _rng.randf_range(0.74, 1.05))
		_creak_left = _rng.randf_range(7, 18)
	if _bubble_left <= 0 and wet:
		_near(BUBBLES, -13, _rng.randf_range(0.8, 1.05))
		_bubble_left = _rng.randf_range(4, 9)
	if _rumble_left <= 0 and wet and (depth > 42 or Waters.nearest_squared(Vector2(pos.x, pos.z), get_parent().sea_floor.layout.sites) < 8100):
		_near(ABYSS, -9, _rng.randf_range(0.84, 1.1))
		_rumble_left = _rng.randf_range(17, 35)
