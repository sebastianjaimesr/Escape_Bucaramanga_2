extends Node
## Capturas de la versión 3.0 (renovación visual): los cinco personajes de
## cerca, poses de la animación (caminar, correr, saltar, caer) y una vista de
## cada distrito a distintas horas, con lluvia y de noche.
##
##   godot --path . --resolution 1280x720 res://tests/v30_screenshots.tscn -- <carpeta> [perfil] [personajes|ciudad|todo]
##
## Necesita una ventana. Usa un perfil y una configuración aparte.

var out := "user://capturas_v30"
var profile := "alto"
var which := "todo"


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	if args.size() > 1:
		profile = args[1]
	if args.size() > 2:
		which = args[2]
	DirAccess.make_dir_recursive_absolute(out)
	Settings.config_path = "user://ui_screenshot_settings.cfg"
	Settings.load_settings()
	Settings.set_value("graphics", "profile", profile, false)
	Settings.set_value("interface", "touch_controls", "off", false)
	GameSession.save_enabled = false
	GameSession.cinematics_enabled = false
	SaveGame.path = "user://ui_screenshot_partida.cfg"
	PlayerProfile.path = "user://ui_screenshot_perfil.cfg"
	PlayerProfile.reset()
	for c: Dictionary in Chapters.LIST:
		PlayerProfile.chapters[c["id"]] = {"done": true}
	if which in ["personajes", "todo"]:
		await _characters()
	if which in ["ciudad", "todo"]:
		await _city()
	get_tree().quit()


## Estudio con los cinco personajes: Sebastián, Buitrago, Diaz, Gordo y un policía.
func _characters() -> void:
	var stage := Node3D.new()
	add_child(stage)
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = CitySky.create(profile)
	CitySky.set_params(env.sky, TimeOfDay.PRESETS["tarde"], 0.0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.8
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.1
	env.ssao_enabled = QualityProfiles.is_forward_plus()
	var we := WorldEnvironment.new()
	we.environment = env
	stage.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35.0, -40.0, 0.0)
	sun.light_color = Color(1.0, 0.88, 0.74)
	sun.light_energy = 1.4
	sun.shadow_enabled = true
	sun.light_angular_distance = 0.6
	stage.add_child(sun)
	var floor_mi := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(30, 30)
	floor_mi.mesh = plane
	floor_mi.material_override = MaterialLibrary.get_material("sidewalk")
	stage.add_child(floor_mi)
	var bodies: Array[HumanoidBody] = [PrototypeBody.new()]
	for f: Array in Chapters.FRIENDS:
		bodies.append(HumanoidBody.new(f[1]))
	bodies.append(HumanoidBody.new({
		"skin": Color(0.62, 0.45, 0.34), "shirt": Color(0.2, 0.32, 0.22), "pants": Color(0.16, 0.24, 0.17),
		"shoes": Color(0.05, 0.05, 0.05), "shoe_accent": Color(0.05, 0.05, 0.05),
		"cap": Color(0.14, 0.22, 0.15), "vest": Color(0.75, 0.95, 0.15)}))
	for i in bodies.size():
		var b := bodies[i]
		stage.add_child(b)
		b.position = Vector3((i - 2) * 1.05, 0, 0)
		b.rotation.y = PI + (i - 2) * -0.12
	var cam := Camera3D.new()
	stage.add_child(cam)
	cam.fov = 40.0
	cam.position = Vector3(0, 1.35, 5.6)
	cam.look_at(Vector3(0, 1.0, 0))
	cam.make_current()
	for t in 30:
		for b in bodies:
			b.animate(0.0, 6.0, true, false, false, 1.0 / 60.0)
		await wait(1)
	await shot("p01_grupo")
	# Primer plano de las caras.
	cam.fov = 22.0
	cam.position = Vector3(-1.05, 1.72, 2.2)
	cam.look_at(Vector3(-1.05, 1.64, 0))
	await wait(3)
	await shot("p02_cara_sebastian")
	cam.position = Vector3(1.05, 1.7, 2.2)
	cam.look_at(Vector3(1.05, 1.62, 0))
	await wait(3)
	await shot("p03_cara_gordo")
	# Poses: caminar, correr, subir y caer (de perfil).
	cam.fov = 40.0
	var poses := [[1.6, false, true], [6.0, true, true], [0.0, false, false], [0.0, false, false]]
	for i in 4:
		var b := bodies[i]
		b.rotation.y = -PI * 0.5
	for t in 50:
		for i in 4:
			var p: Array = poses[i]
			var b := bodies[i]
			if not p[2]:
				# Simula subir (i = 2) o caer (i = 3).
				b.position.y += (0.05 if i == 2 else -0.05)
			b.animate(p[0], 6.0, p[2], false, p[1], 1.0 / 60.0)
		await wait(1)
	bodies[2].position.y = 0.4
	bodies[3].position.y = 0.4
	bodies[4].visible = false
	cam.position = Vector3(-0.5, 1.2, 6.2)
	cam.look_at(Vector3(-0.5, 1.0, 0))
	await wait(2)
	await shot("p04_poses")
	stage.queue_free()
	await wait(3)


func _city() -> void:
	# Capítulo 1 (manzana al atardecer), 3 (noche), 4 (lluvia), 5 (Cabecera) y 6 (Centro).
	for spec: Array in [
		["malentendido", "c1_manzana_atardecer", Vector3(-8.0, 0.15, 9.0), Vector3(20.0, 4.0, -12.0)],
		["callejon", "c3_noche", Vector3(-5.0, 0.15, 12.0), Vector3(14.0, 4.0, -18.0)],
		["persecucion", "c4_lluvia", Vector3(-6.0, 0.15, 10.0), Vector3(16.0, 3.0, -16.0)],
		["gran_huida", "c5_cabecera", Vector3(-3.0, 0.0, 30.0), Vector3(20.0, 6.0, -20.0)],
		["cigarra", "c6_centro", Vector3(-3.0, 0.15, 30.0), Vector3(0.0, 3.0, -30.0)],
	]:
		GameSession.chapter = spec[0]
		var world: PrototypeWorld = (load("res://scenes/world/prototype/prototype_world.tscn") as PackedScene).instantiate()
		add_child(world)
		await wait(5)
		world.mission.police_enabled = false
		for o: Node in get_tree().get_nodes_in_group("police"):
			o.set("active", false)
		if world.mission.has_method("set") and "_grace" in world.mission:
			world.mission.set("_grace", 1.0e9)
		world.hud.visible = false
		_look(world, spec[2], spec[3])
		world.camera_rig.pitch = -0.08
		await wait(70)
		await shot(spec[1])
		world.queue_free()
		await wait(5)


func _look(world: PrototypeWorld, pos: Vector3, at: Vector3) -> void:
	var to := at - pos
	var yaw := atan2(-to.x, -to.z)
	world.player.teleport(pos, yaw)
	world.camera_rig.yaw = yaw
	world.camera_rig.pitch = -0.2
	world.camera_rig.snap()


func wait(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func shot(file: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var path := out.path_join(file + ".png")
	img.save_png(path)
	print("Captura: ", ProjectSettings.globalize_path(path))
