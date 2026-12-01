class_name RainFx
extends Node3D
## Lluvia (3.0): gotas finas con degradado que se desvanecen cerca de la
## cámara, salpicaduras en el suelo, ciudad mojada con charcos
## (MaterialLibrary.set_wetness) y, si está oscuro, tormenta con relámpagos.
##
## La cantidad de gotas depende del perfil gráfico (Bajo 30 %, Medio 60 %,
## Alto 100 %) y de «Reducir movimiento». Sigue al jugador. Suena el ambiente
## de lluvia mientras exista.

const AREA := Vector3(36.0, 1.0, 36.0)
const HEIGHT := 14.0
const MAX_DROPS := 1600
const WET_TIME := 6.0        ## Segundos hasta que la ciudad queda empapada.
const DRY_TIME := 4.0

var _particles: CPUParticles3D
var _splashes: CPUParticles3D
var _player: Node3D
var _storm := false
var _flash := 0.0
var _next_bolt := 6.0
var _bolt_pulses: Array[float] = []
var _world: PrototypeWorld
var _base_sun := 0.0
var _rng := RandomNumberGenerator.new()
## true: la ciudad empieza ya mojada (capítulos que arrancan lloviendo).
var instant := false


func _ready() -> void:
	_rng.randomize()
	var density := float(QualityProfiles.current()["rain_density"])
	if Fx.reduced():
		density *= 0.4
	_particles = CPUParticles3D.new()
	_particles.name = "Gotas"
	_particles.amount = maxi(150, int(MAX_DROPS * density))
	_particles.lifetime = 0.9
	_particles.preprocess = 1.0
	_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_particles.emission_box_extents = AREA * 0.5
	_particles.direction = Vector3(0.08, -1.0, 0.03)
	_particles.spread = 2.0
	_particles.gravity = Vector3(0, -9.8, 0)
	_particles.initial_velocity_min = 15.0
	_particles.initial_velocity_max = 19.0
	_particles.local_coords = false
	_particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var drop := QuadMesh.new()
	drop.size = Vector2(0.022, 0.5)
	drop.material = _drop_material()
	_particles.mesh = drop
	_particles.position.y = HEIGHT
	add_child(_particles)
	# Salpicaduras: puntos chicos que brotan del suelo alrededor del jugador.
	_splashes = CPUParticles3D.new()
	_splashes.name = "Salpicaduras"
	_splashes.amount = maxi(40, int(260 * density))
	_splashes.lifetime = 0.35
	_splashes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_splashes.emission_box_extents = Vector3(12.0, 0.0, 12.0)
	_splashes.direction = Vector3.UP
	_splashes.spread = 35.0
	_splashes.initial_velocity_min = 0.6
	_splashes.initial_velocity_max = 1.3
	_splashes.gravity = Vector3(0, -6.0, 0)
	_splashes.scale_amount_min = 0.5
	_splashes.scale_amount_max = 1.0
	_splashes.local_coords = false
	_splashes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var splash := QuadMesh.new()
	splash.size = Vector2(0.035, 0.035)
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.albedo_texture = _soft_dot()
	sm.albedo_color = Color(0.8, 0.86, 0.95, 0.3)
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	splash.material = sm
	_splashes.mesh = splash
	_splashes.position.y = 0.2
	add_child(_splashes)
	AudioManager.set_rain(true)
	_world = _find_world()
	if _world != null and _world.sun != null:
		_base_sun = _world.sun.light_energy
		# Tormenta eléctrica solo cuando ya está oscuro (noche o madrugada).
		_storm = _base_sun < 0.6
	if instant:
		MaterialLibrary.set_wetness(1.0)
	else:
		var tw := create_tween()
		tw.tween_method(MaterialLibrary.set_wetness, MaterialLibrary.wetness, 1.0, WET_TIME)


func _exit_tree() -> void:
	AudioManager.set_rain(false)
	if _world != null and _world.environment != null:
		CitySky.set_flash(_world.environment.sky, 0.0)
	# Escampa: la ciudad se seca poco a poco si el mundo sigue; si se cierra la
	# escena, se seca de una vez (los materiales son compartidos).
	if _world != null and _world.is_inside_tree() and not _world.is_queued_for_deletion() and MaterialLibrary.wetness > 0.0:
		var tw := _world.create_tween()
		tw.tween_method(MaterialLibrary.set_wetness, MaterialLibrary.wetness, 0.0, DRY_TIME)
	else:
		MaterialLibrary.set_wetness(0.0)


func _drop_material() -> StandardMaterial3D:
	# Gota: trazo con degradado vertical (más denso en la punta). Se desvanece
	# a menos de 2,6 m de la cámara para que no aparezcan rayas enormes.
	var img := Image.create(4, 64, false, Image.FORMAT_RGBA8)
	for y in 64:
		var a := 0.35 + 0.65 * pow(float(y) / 63.0, 1.2)
		for x in 4:
			var edge := 1.0 if x in [1, 2] else 0.35
			img.set_pixel(x, y, Color(1, 1, 1, a * edge))
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_texture = ImageTexture.create_from_image(img)
	mat.albedo_color = Color(0.8, 0.86, 0.96, 0.5)
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	mat.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	mat.distance_fade_min_distance = 0.6
	mat.distance_fade_max_distance = 2.6
	return mat


## Punto suave (gota que rebota), para que las salpicaduras no se vean cuadradas.
func _soft_dot() -> ImageTexture:
	var img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	for y in 16:
		for x in 16:
			var d := Vector2(x - 7.5, y - 7.5).length() / 7.5
			img.set_pixel(x, y, Color(1, 1, 1, clampf(1.0 - d, 0.0, 1.0)))
	return ImageTexture.create_from_image(img)


func _find_world() -> PrototypeWorld:
	var n := get_parent()
	while n != null:
		if n is PrototypeWorld:
			return n
		n = n.get_parent()
	return null


func _process(delta: float) -> void:
	if _player == null:
		_player = get_tree().get_first_node_in_group("player") as Node3D
	if _player != null:
		global_position = Vector3(_player.global_position.x, 0.0, _player.global_position.z)
		_splashes.global_position.y = _player.global_position.y + 0.05
	if _storm:
		_update_storm(delta)


## Relámpagos: dos o tres destellos seguidos que iluminan el cielo y la calle,
## y un trueno un poco después.
func _update_storm(delta: float) -> void:
	_next_bolt -= delta
	if _next_bolt <= 0.0:
		_next_bolt = _rng.randf_range(9.0, 18.0)
		_bolt_pulses = [0.0, 0.12, 0.3] if _rng.randf() < 0.6 else [0.0, 0.18]
		get_tree().create_timer(_rng.randf_range(0.6, 1.6)).timeout.connect(_thunder)
	if not _bolt_pulses.is_empty():
		for i in _bolt_pulses.size():
			_bolt_pulses[i] -= delta
		while not _bolt_pulses.is_empty() and _bolt_pulses[0] <= 0.0:
			_bolt_pulses.pop_front()
			_flash = 1.0 if not Fx.reduced() else 0.35
	if _flash > 0.0 and _world != null:
		_flash = maxf(0.0, _flash - delta * 7.0)
		CitySky.set_flash(_world.environment.sky, _flash)
		_world.sun.light_energy = _base_sun + _flash * 2.2


func _thunder() -> void:
	if is_inside_tree():
		AudioManager.sfx("thud", 0.32)
		EventBus.camera_shake.emit(0.15)
