class_name MenuStage
extends Node3D
## Escenario 3D detrás de la portada (3.0): el Centro real del juego al
## anochecer (Parque Santander y la catedral), con faroles encendidos y una
## cámara que da la vuelta muy despacio. Solo en Medio y Alto y con ventana;
## en Bajo (y en la web) la portada usa el fondo por shader de siempre.

const SWAY_SPEED := 0.06        ## Vaivén lento de la cámara (rad/s de la fase).
const DISTANCE := 46.0
const CAMERA_HEIGHT := 10.0

## Lo que TimeOfDay espera encontrar.
var environment: Environment
var sun: DirectionalLight3D
var points: Dictionary = {}
var camera: Camera3D
var _center := Vector3.ZERO
var _look := Vector3.ZERO
var _t := 0.0


static func available() -> bool:
	return DisplayServer.get_name() != "headless" and Settings.quality_profile() != "bajo" \
			and not OS.has_feature("web")


func _ready() -> void:
	var parts := PrototypeWorld.make_environment(Settings.quality_profile())
	environment = parts["environment"]
	sun = parts["sun"]
	add_child(parts["world_environment"])
	add_child(sun)
	var builder := CentroBuilder.new(self)
	points = builder.build()
	# Anochecer: faroles y ventanas encendidas, el cielo todavía con luz.
	TimeOfDay.apply(self, "noche", false)
	TimeOfDay.blend(self, "tarde", "noche", 0.6)
	_center = points.get("santander_statue", Vector3(-30, 0, -24))
	_look = points.get("catedral", _center + Vector3(0, 0, -14))
	camera = Camera3D.new()
	camera.fov = 52.0
	add_child(camera)
	camera.make_current()
	QualityProfiles.apply(Settings.quality_profile(), get_viewport(), environment, sun, camera)
	_place()


func _process(delta: float) -> void:
	if not bool(Settings.get_value("interface", "reduce_motion")):
		_t += delta
	_place()


## La cámara mira la catedral desde el parque, por encima de los árboles, y
## se mece despacio de lado a lado (como un travelling de grúa).
func _place() -> void:
	var a := 0.12 + sin(_t * SWAY_SPEED) * 0.22
	var c := _look + Vector3(sin(a), 0, cos(a)) * DISTANCE
	camera.position = c + Vector3(0, CAMERA_HEIGHT + sin(_t * 0.11) * 0.5, 0)
	camera.look_at(_look + Vector3(0, 7.5, 0))
