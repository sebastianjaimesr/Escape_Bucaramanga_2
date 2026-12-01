class_name AmbientDust
extends Node3D
## Polvo ambiental (3.0): motas muy pequeñas que flotan alrededor del jugador
## y brillan con la luz del sol o de los faroles. Solo en Medio y Alto, sin
## lluvia, y quietas con «Reducir movimiento».

const AREA := Vector3(16.0, 5.0, 16.0)

var _particles: CPUParticles3D
var _player: Node3D


func _ready() -> void:
	_particles = CPUParticles3D.new()
	_particles.amount = 90
	_particles.lifetime = 9.0
	_particles.preprocess = 9.0
	_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_particles.emission_box_extents = AREA * 0.5
	_particles.direction = Vector3(0.3, 0.2, 0.1)
	_particles.spread = 180.0
	_particles.gravity = Vector3(0.05, -0.01, 0.02)
	_particles.initial_velocity_min = 0.03
	_particles.initial_velocity_max = 0.12
	_particles.scale_amount_min = 0.5
	_particles.scale_amount_max = 1.0
	_particles.local_coords = false
	_particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_particles.speed_scale = 0.0 if Fx.reduced() else 1.0
	var q := QuadMesh.new()
	q.size = Vector2(0.018, 0.018)
	var m := StandardMaterial3D.new()
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(1.0, 0.95, 0.85, 0.35)
	m.emission_enabled = true
	m.emission = Color(1.0, 0.9, 0.7)
	m.emission_energy_multiplier = 0.4
	m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	m.distance_fade_min_distance = 0.3
	m.distance_fade_max_distance = 1.2
	q.material = m
	_particles.mesh = q
	_particles.position.y = AREA.y * 0.5
	add_child(_particles)


func _process(_delta: float) -> void:
	if _player == null:
		_player = get_tree().get_first_node_in_group("player") as Node3D
		return
	global_position = Vector3(_player.global_position.x, _player.global_position.y, _player.global_position.z)
