extends Node
## Medición de rendimiento por perfil gráfico (3.0): carga capítulos con
## ventana, sin sincronía vertical, recorre la cámara y mide los cuadros por
## segundo promedio y el peor cuadro. Necesita ventana (GPU real).
##
##   godot --path . --resolution 1280x720 res://tests/v30_perf.tscn [-- forward|compat]

const CHAPTERS := ["callejon", "persecucion", "gran_huida", "cigarra"]
const WARMUP := 90
const FRAMES := 300


func _ready() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Settings.config_path = "user://perf_settings.cfg"
	Settings.load_settings()
	Settings.set_value("interface", "touch_controls", "off", false)
	GameSession.save_enabled = false
	GameSession.cinematics_enabled = false
	SaveGame.path = "user://perf_partida.cfg"
	PlayerProfile.path = "user://perf_perfil.cfg"
	PlayerProfile.reset()
	for c: Dictionary in Chapters.LIST:
		PlayerProfile.chapters[c["id"]] = {"done": true}
	print("Renderizador: ", QualityProfiles.renderer_name())
	for profile: String in QualityProfiles.ORDER:
		Settings.set_value("graphics", "profile", profile, false)
		for ch: String in CHAPTERS:
			GameSession.chapter = ch
			var t0 := Time.get_ticks_msec()
			var world: PrototypeWorld = (load("res://scenes/world/prototype/prototype_world.tscn") as PackedScene).instantiate()
			add_child(world)
			var load_ms := Time.get_ticks_msec() - t0
			world.mission.police_enabled = false
			for i in WARMUP:
				await get_tree().process_frame
			var worst := 0.0
			var start := Time.get_ticks_usec()
			var last := start
			for i in FRAMES:
				world.camera_rig.yaw += 0.01
				await get_tree().process_frame
				var now := Time.get_ticks_usec()
				worst = maxf(worst, (now - last) / 1000.0)
				last = now
			var avg_ms := (Time.get_ticks_usec() - start) / 1000.0 / FRAMES
			print("PERF %-6s %-12s carga %5d ms | %6.1f fps | cuadro medio %5.2f ms | peor %6.2f ms | draw calls %d" % [
				profile, ch, load_ms, 1000.0 / avg_ms, avg_ms, worst,
				RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
			world.queue_free()
			await get_tree().process_frame
			await get_tree().process_frame
	get_tree().quit()
