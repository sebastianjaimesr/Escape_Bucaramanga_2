class_name HumanoidBody
extends Node3D
## Cuerpo humano compartido por Sebastián, la policía, los amigos, el vendedor
## y los peatones. Cada uno cambia la paleta, los accesorios (gorra, chaleco,
## morral, pulsera) y las proporciones.
##
## 3.0: las piezas son mallas orgánicas (BodyMeshKit) en vez de cajas y
## cápsulas: torso con pecho, cintura y hombros, muslos y pantorrillas, manos
## con pulgar, zapatos con suela, cabeza con mandíbula, ojos con iris, cejas,
## nariz, labios y orejas. La animación suma rotación de cadera y torso,
## balanceo lateral, tobillos que acompañan el paso, inclinación en las curvas,
## pose distinta al subir y al caer, y peso que cambia de pie en reposo.
##
## Articulaciones: cadera → muslo → rodilla → tobillo; torso → hombro → codo.
## Mira hacia -Z (el dueño gira este nodo con rotation.y).

## Paleta y opciones. Las claves que falten usan DEFAULTS.
var look: Dictionary = {}

const DEFAULTS := {
	"skin": Color(0.72, 0.52, 0.4),
	"hair": Color(0.09, 0.07, 0.06),
	"shirt": Color(0.5, 0.5, 0.55),
	"sleeves": true,           ## Mangas largas del color de la camisa.
	"pants": Color(0.2, 0.3, 0.5),
	"shoes": Color(0.93, 0.93, 0.92),
	"shoe_accent": Color(0.3, 0.3, 0.3),
	"height": 1.0,             ## Escala vertical (Diaz es más alto).
	"girth": 1.0,              ## Escala del torso (Gordo es más ancho).
	"hair_style": "short",     ## short, long, bald
	"cap": null,               ## Color de la gorra o null.
	"vest": null,              ## Color del chaleco reflectivo o null.
	"backpack": null,          ## Color del morral o null.
	"bracelet": false,
	"belt": Color(0.1, 0.08, 0.07),
	"eyes": Color(0.24, 0.15, 0.08),   ## Color del iris.
}

var _hips: Node3D
var _torso: Node3D
var _head: Node3D
var _thighs: Array[Node3D] = []
var _knees: Array[Node3D] = []
var _ankles: Array[Node3D] = []
var _arms: Array[Node3D] = []
var _elbows: Array[Node3D] = []
var _phase := 0.0
var _stride := 0.0
var _crouch := 0.0
var _lean := 0.0
var _bank := 0.0
var _last_yaw := 0.0
var _last_y := 0.0
var _vy := 0.0
var _idle_t := 0.0
var _materials: Dictionary = {}
## Postura especial: "" normal, "hang" colgado (tirolesa), "roll" rodando.
var pose := "":
	set(value):
		if value == pose:
			return
		pose = value
		_pose_t = 0.0
		if _hips != null:
			_hips.rotation.x = 0.0
var _pose_t := 0.0
var _impact := 0.0


func _init(options: Dictionary = {}) -> void:
	look = DEFAULTS.duplicate()
	look.merge(options, true)


func _ready() -> void:
	var h: float = look["height"]
	var g: float = look["girth"]
	scale = Vector3(1.0, h, 1.0)
	_idle_t = randf() * 10.0
	_hips = _pivot(self, Vector3(0, 0.92, 0))
	_part(_hips, BodyMeshKit.pelvis(g), Vector3.ZERO, "pants")
	_part(_hips, BodyMeshKit.belt(g), Vector3.ZERO, "belt")
	for side: float in [-1.0, 1.0]:
		var thigh := _pivot(_hips, Vector3(side * 0.088 * g, -0.06, 0))
		_part(thigh, BodyMeshKit.thigh(), Vector3.ZERO, "pants")
		var knee := _pivot(thigh, Vector3(0, -0.42, 0))
		_part(knee, BodyMeshKit.shin(), Vector3.ZERO, "pants")
		_part(knee, BodyMeshKit.cuff(), Vector3.ZERO, "pants_dark")
		var ankle := _pivot(knee, Vector3(0, -0.36, 0))
		_part(ankle, BodyMeshKit.shoe(), Vector3.ZERO, "shoes")
		_part(ankle, BodyMeshKit.sole(), Vector3.ZERO, "shoe_accent")
		_thighs.append(thigh)
		_knees.append(knee)
		_ankles.append(ankle)
	_torso = _pivot(_hips, Vector3(0, 0.06, 0))
	_part(_torso, BodyMeshKit.torso(g), Vector3.ZERO, "shirt")
	_part(_torso, BodyMeshKit.collar(), Vector3.ZERO, "shirt_dark")
	if look["vest"] != null:
		_part(_torso, BodyMeshKit.vest(g), Vector3.ZERO, "vest")
		var stripe := _part(_torso, BodyMeshKit.belt(g), Vector3(0, 0.28, -0.012), "stripe")
		stripe.scale = Vector3(1.15, 0.6, 1.22)
	if look["backpack"] != null:
		_part(_torso, BodyMeshKit.backpack(), Vector3(0, 0.33, 0.12 * g + 0.07), "backpack")
		for side: float in [-1.0, 1.0]:
			# Correas: pasan por encima del hombro y bajan por el pecho.
			var strap := _part(_torso, _box(Vector3(0.045, 0.5, 0.02)), Vector3(side * 0.1 * g, 0.3, -0.122 * g), "backpack")
			strap.rotation.x = 0.08
			var over := _part(_torso, _box(Vector3(0.05, 0.02, 0.22 * g)), Vector3(side * 0.1 * g, 0.555, 0.0), "backpack")
			over.rotation.x = 0.0
	_part(_torso, BodyMeshKit.neck(), Vector3(0, 0.64, 0), "skin")
	_head = _pivot(_torso, Vector3(0, 0.75, 0))
	_part(_head, BodyMeshKit.head(), Vector3.ZERO, "skin")
	_build_face()
	match String(look["hair_style"]):
		"short":
			# Inclinado hacia atrás: deja ver la frente y cubre la nuca.
			_part(_head, BodyMeshKit.hair_short(), Vector3(0, 0.004, 0.004), "hair").rotation.x = 0.28
		"long":
			_part(_head, BodyMeshKit.hair_long(), Vector3(0, 0.004, 0.004), "hair").rotation.x = 0.22
	if look["cap"] != null:
		_part(_head, BodyMeshKit.cap(), Vector3.ZERO, "cap")
	for side: float in [-1.0, 1.0]:
		var arm := _pivot(_torso, Vector3(side * 0.19 * g, 0.49, 0.005))
		var sleeves: bool = look["sleeves"]
		_part(arm, BodyMeshKit.upper_arm(sleeves), Vector3.ZERO, "shirt" if sleeves else "skin")
		if not sleeves:
			_part(arm, BodyMeshKit.short_sleeve(), Vector3.ZERO, "shirt")
		var elbow := _pivot(arm, Vector3(0, -0.29, 0))
		_part(elbow, BodyMeshKit.forearm(sleeves), Vector3.ZERO, "shirt" if sleeves else "skin")
		_part(elbow, BodyMeshKit.hand(), Vector3.ZERO, "skin")
		if look["bracelet"] and side > 0.0:
			_part(elbow, _cylinder(0.042, 0.022), Vector3(0, -0.225, 0), "bracelet")
		_arms.append(arm)
		_elbows.append(elbow)
		arm.rotation.z = side * 0.07


## Ojos (esclerótica, iris y pupila), cejas, nariz, labios y orejas.
func _build_face() -> void:
	for side: float in [-1.0, 1.0]:
		var eye := _part(_head, _sphere(0.016), Vector3(side * 0.037, 0.018, -0.098), "sclera")
		eye.scale = Vector3(1.15, 0.8, 0.6)
		var iris := _part(_head, _sphere(0.0085), Vector3(side * 0.037, 0.018, -0.1075), "iris")
		iris.scale = Vector3(1.0, 1.0, 0.4)
		var lid := _part(_head, _sphere(0.017), Vector3(side * 0.037, 0.026, -0.097), "skin")
		lid.scale = Vector3(1.2, 0.45, 0.65)
		var brow := _part(_head, _box(Vector3(0.042, 0.011, 0.014)), Vector3(side * 0.04, 0.05, -0.104), "hair")
		brow.rotation.z = side * -0.14
		var ear := _part(_head, _sphere(0.026), Vector3(side * 0.103, 0.005, 0.008), "skin")
		ear.scale = Vector3(0.45, 1.15, 0.8)
	# Nariz: puente y punta.
	var bridge := _part(_head, _box(Vector3(0.018, 0.045, 0.02)), Vector3(0, 0.0, -0.11), "skin")
	bridge.rotation.x = -0.25
	var tip := _part(_head, _sphere(0.016), Vector3(0, -0.024, -0.118), "skin")
	tip.scale = Vector3(1.25, 0.9, 1.0)
	# Labios.
	var lip := _part(_head, _sphere(0.02), Vector3(0, -0.058, -0.1), "mouth")
	lip.scale = Vector3(1.4, 0.38, 0.55)


## speed en m/s, run_speed la velocidad de carrera de ese personaje.
func animate(speed: float, run_speed: float, on_floor: bool, crouching: bool, running: bool, delta: float) -> void:
	if delta <= 0.0:
		return
	# Velocidad vertical y giro (para la pose en el aire y la inclinación en curvas).
	var y := global_position.y if is_inside_tree() else 0.0
	_vy = lerpf(_vy, (y - _last_y) / delta, clampf(delta * 12.0, 0.0, 1.0))
	_last_y = y
	var yaw_rate := wrapf(rotation.y - _last_yaw, -PI, PI) / delta
	_last_yaw = rotation.y
	if on_floor and speed > 0.1:
		_phase += delta * (4.0 + speed * 1.6)
		_stride = move_toward(_stride, clampf(speed / run_speed, 0.25, 1.0), delta * 6.0)
	else:
		_stride = move_toward(_stride, 0.0, delta * 5.0)
		if speed <= 0.1:
			_phase = lerpf(_phase, roundf(_phase / PI) * PI, clampf(delta * 6.0, 0.0, 1.0))
	var swing := sin(_phase) * 0.75 * _stride
	for i in 2:
		var s := swing if i == 0 else -swing
		if on_floor:
			_thighs[i].rotation.x = s
			# La rodilla se dobla cuando la pierna va hacia atrás.
			_knees[i].rotation.x = -(maxf(0.0, -s) * 1.3 + 0.1 * _stride)
			# El tobillo mantiene el pie plano y empuja con la punta al despegar.
			_ankles[i].rotation.x = -(_thighs[i].rotation.x + _knees[i].rotation.x) * 0.8 + maxf(0.0, -s) * 0.35
		elif _vy > 0.5:
			# Subiendo: una rodilla arriba, la otra estirada atrás.
			_thighs[i].rotation.x = 0.85 if i == 0 else -0.25
			_knees[i].rotation.x = -1.1 if i == 0 else -0.45
			_ankles[i].rotation.x = 0.25
		else:
			# Cayendo: piernas que buscan el suelo, un poco abiertas.
			_thighs[i].rotation.x = 0.35 if i == 0 else 0.1
			_knees[i].rotation.x = -0.45 if i == 0 else -0.25
			_ankles[i].rotation.x = 0.1
		var arm_s := -s * 0.9
		if not on_floor:
			# Brazos que equilibran en el aire.
			arm_s = (-0.6 if i == 0 else 0.5) if _vy > 0.5 else -0.35
		_arms[i].rotation.x = arm_s
		_elbows[i].rotation.x = 0.25 + (0.9 if running else 0.25) * _stride + (0.4 if not on_floor else 0.0)
		var side := -1.0 if i == 0 else 1.0
		var spread := 0.07 + (0.45 if not on_floor and _vy <= 0.5 else 0.0) + 0.05 * _stride
		_arms[i].rotation.z = side * spread
	# Torso y cadera giran en sentidos opuestos con cada paso (contrapeso).
	var twist := sin(_phase) * 0.14 * _stride
	_hips.rotation.y = -twist * 0.6
	_torso.rotation.y = twist
	# Respiración y cambio de peso en reposo.
	_idle_t += delta
	var idle := 1.0 - _stride
	var breathe := sin(_idle_t * 1.9) * 0.008
	var sway := sin(_idle_t * 0.45) * 0.018 * idle
	_crouch = move_toward(_crouch, 1.0 if crouching else 0.0, delta * 6.0)
	_hips.position.y = lerpf(0.92, 0.58, _crouch) + absf(sin(_phase)) * 0.035 * _stride + breathe
	_hips.position.x = sway + cos(_phase) * 0.018 * _stride
	_hips.rotation.z = -sway * 1.2 - cos(_phase) * 0.04 * _stride
	for i in 2:
		_thighs[i].rotation.x += 1.25 * _crouch
		_knees[i].rotation.x += -1.6 * _crouch
		_ankles[i].rotation.x += 0.35 * _crouch
		if idle > 0.5 and on_floor:
			# Una pierna carga el peso, la otra se relaja un poco.
			var w := sway / 0.018
			_knees[i].rotation.x += -absf(w) * 0.08 * (1.0 if (w > 0.0) == (i == 0) else 0.0)
	var target_lean := 0.25 if running else (0.08 if speed > 0.1 else 0.0)
	_lean = lerpf(_lean, target_lean + 0.35 * _crouch, clampf(delta * 8.0, 0.0, 1.0))
	_torso.rotation.x = -_lean - breathe * 0.5
	# Inclinación hacia adentro de la curva al correr.
	_bank = lerpf(_bank, clampf(-yaw_rate * 0.03 * _stride, -0.22, 0.22), clampf(delta * 6.0, 0.0, 1.0))
	_torso.rotation.z = _bank
	_head.rotation.x = _lean * 0.6
	_head.rotation.z = -_bank * 0.6
	# Al aterrizar las rodillas absorben el golpe (se recupera en ~0,3 s).
	if _impact > 0.0:
		_hips.position.y -= 0.2 * _impact
		for i in 2:
			_thighs[i].rotation.x += 0.7 * _impact
			_knees[i].rotation.x += -1.0 * _impact
			_ankles[i].rotation.x += 0.3 * _impact
		_torso.rotation.x -= 0.25 * _impact
		_impact = move_toward(_impact, 0.0, delta * 3.2)
	_apply_pose(delta)


## Amortigua un aterrizaje (0..1).
func land_impact(amount: float) -> void:
	_impact = maxf(_impact, clampf(amount, 0.0, 1.0))


func _apply_pose(delta: float) -> void:
	_pose_t += delta
	match pose:
		"hang":
			# Colgado de la roldana: brazos arriba y piernas recogidas que se balancean.
			var sway := sin(_pose_t * 3.0) * 0.12
			for i in 2:
				_arms[i].rotation.x = 2.95
				_arms[i].rotation.z = (-1.0 if i == 0 else 1.0) * 0.12
				_elbows[i].rotation.x = 0.15
				_thighs[i].rotation.x = 0.55 + sway
				_knees[i].rotation.x = -0.7
				_ankles[i].rotation.x = 0.3
			_torso.rotation = Vector3(0.05, 0.0, 0.0)
			_hips.position = Vector3(0, 0.92, 0)
			_hips.rotation = Vector3.ZERO
		"roll":
			# Una vuelta completa hacia adelante, hecho bolita.
			var k := clampf(_pose_t / RollState.DURATION, 0.0, 1.0)
			_hips.position.y = 0.5
			_hips.rotation.x = -TAU * ease(k, 0.8)
			for i in 2:
				_thighs[i].rotation.x = 1.9
				_knees[i].rotation.x = -2.2
				_arms[i].rotation.x = 1.2
				_elbows[i].rotation.x = 1.0
			_head.rotation.x = 0.5


## Gira la cabeza (para mirar alrededor al buscar).
func look_around(amount: float) -> void:
	_head.rotation.y = amount


func _pivot(parent: Node3D, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	parent.add_child(n)
	return n


func _part(parent: Node3D, mesh: Mesh, pos: Vector3, key: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.material_override = _material(key)
	# Las piezas de la cara son muy chicas para proyectar sombra.
	if key in ["sclera", "iris", "mouth", "hair_fine"]:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func _material(key: String) -> StandardMaterial3D:
	if _materials.has(key):
		return _materials[key]
	var m := StandardMaterial3D.new()
	m.roughness = 0.78
	# Borde iluminado suave: separa al personaje del fondo (lectura de silueta).
	m.rim_enabled = true
	m.rim = 0.18
	m.rim_tint = 0.6
	match key:
		"sclera":
			m.albedo_color = Color(0.93, 0.92, 0.88)
			m.roughness = 0.25
			m.rim_enabled = false
		"iris":
			m.albedo_color = look["eyes"]
			m.roughness = 0.1
			m.rim_enabled = false
		"mouth":
			m.albedo_color = (look["skin"] as Color).lerp(Color(0.55, 0.22, 0.2), 0.45).darkened(0.12)
			m.roughness = 0.45
		"stripe":
			m.albedo_color = Color(0.85, 0.85, 0.85)
			m.metallic = 0.6
			m.roughness = 0.3
		"bracelet":
			m.albedo_color = Color(0.85, 0.65, 0.2)
			m.metallic = 0.8
			m.roughness = 0.35
		"skin":
			m.albedo_color = look["skin"]
			m.roughness = 0.55
			m.rim = 0.25
			m.rim_tint = 0.9
			# Dispersión bajo la piel (solo Forward+; en Compatibilidad se ignora).
			m.subsurf_scatter_enabled = QualityProfiles.is_forward_plus()
			m.subsurf_scatter_strength = 0.25
		"hair":
			m.albedo_color = look["hair"]
			m.roughness = 0.6
			m.metallic_specular = 0.7
		"vest":
			m.albedo_color = look["vest"]
			m.emission_enabled = true
			m.emission = look["vest"]
			m.emission_energy_multiplier = 0.15
		"pants":
			m.albedo_color = look["pants"]
			m.roughness = 0.9
		"pants_dark":
			m.albedo_color = (look["pants"] as Color).darkened(0.18)
			m.roughness = 0.9
		"shirt_dark":
			m.albedo_color = (look["shirt"] as Color).darkened(0.25)
		"shoes":
			m.albedo_color = look["shoes"]
			m.roughness = 0.55
		_:
			m.albedo_color = look.get(key, Color.MAGENTA)
	_materials[key] = m
	return m


static func _box(size: Vector3) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = size
	return m


static func _sphere(r: float) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	m.radial_segments = 12
	m.rings = 6
	return m


static func _cylinder(r: float, h: float) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = r
	m.bottom_radius = r
	m.height = h
	m.radial_segments = 12
	return m
