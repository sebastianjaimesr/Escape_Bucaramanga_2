class_name TextureFactory
extends RefCounted
## Texturas procedurales (generadas al iniciar, sin archivos): ladrillo,
## baldosas de andén, asfalto con grietas y revoque. Cada una devuelve el color
## y un mapa de normales calculado a partir de su relieve.
##
## Son de 256 × 256 px y se generan una sola vez (MaterialLibrary las guarda).
## En la Fase 5 se reemplazan por texturas PBR CC0.

const SIZE := 256
const NORMAL_STRENGTH := {"stucco": 2.0, "grass": 2.5, "concrete": 1.5, "puddles": 0.5, "wood": 3.0}

static var _cache: Dictionary = {}


## Devuelve {"albedo": Texture2D, "normal": Texture2D} para el patrón pedido.
static func get_pair(kind: String) -> Dictionary:
	if _cache.has(kind):
		return _cache[kind]
	var albedo := Image.create(SIZE, SIZE, false, Image.FORMAT_RGB8)
	var height := Image.create(SIZE, SIZE, false, Image.FORMAT_RGB8)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(kind)
	var noise := FastNoiseLite.new()
	noise.seed = rng.randi()
	noise.frequency = 0.04
	noise.fractal_octaves = 3
	match kind:
		"brick":
			_bricks(albedo, height, rng, noise, Color(0.62, 0.3, 0.2), Color(0.78, 0.74, 0.68), 8, 4)
		"brick_plaza":
			_bricks(albedo, height, rng, noise, Color(0.66, 0.38, 0.26), Color(0.55, 0.5, 0.45), 8, 8)
		"tiles":
			_tiles(albedo, height, rng, noise)
		"asphalt":
			_asphalt(albedo, height, rng, noise)
		"stucco":
			_stucco(albedo, height, noise)
		"roof_tiles":
			_roof_tiles(albedo, height, rng, noise)
		"grass":
			_grass(albedo, height, rng, noise)
		"concrete":
			_concrete(albedo, height, rng, noise)
		"wood":
			_wood(albedo, height, rng, noise)
		"puddles":
			_puddles(albedo, height, noise)
		"shop_shelves":
			_shop_shelves(albedo, height, rng)
		_:
			push_error("Textura procedural desconocida: %s" % kind)
	albedo.generate_mipmaps()
	var normal_img := height.duplicate() as Image
	normal_img.bump_map_to_normal_map(NORMAL_STRENGTH.get(kind, 4.0))
	normal_img.generate_mipmaps()
	var pair := {
		"albedo": ImageTexture.create_from_image(albedo),
		"normal": ImageTexture.create_from_image(normal_img),
	}
	_cache[kind] = pair
	return pair


## Ladrillo en aparejo corrido: filas desplazadas medio ladrillo, juntas de mortero.
static func _bricks(albedo: Image, height: Image, rng: RandomNumberGenerator, noise: FastNoiseLite,
		base: Color, mortar: Color, cols: int, rows: int) -> void:
	var bw := SIZE / cols
	var bh := SIZE / (rows * 2)
	var tints: Dictionary = {}
	for y in SIZE:
		var row := y / bh
		var offset := (bw / 2) if row % 2 == 1 else 0
		for x in SIZE:
			var xx := (x + offset) % SIZE
			var col := xx / bw
			var lx := xx % bw
			var ly := y % bh
			var key := row * 1000 + col
			if not tints.has(key):
				tints[key] = rng.randf_range(-0.09, 0.09)
			var n := noise.get_noise_2d(x * 3.0, y * 3.0) * 0.06
			if lx < 2 or ly < 2:
				var m := mortar.darkened(0.05 + n)
				albedo.set_pixel(x, y, m)
				height.set_pixel(x, y, Color(0.15, 0.15, 0.15))
			else:
				var t: float = tints[key] + n
				albedo.set_pixel(x, y, Color(base.r + t, base.g + t * 0.7, base.b + t * 0.5))
				var h := 0.8 + n
				height.set_pixel(x, y, Color(h, h, h))


## Baldosas cuadradas de andén (concreto prensado) con juntas y manchas.
static func _tiles(albedo: Image, height: Image, rng: RandomNumberGenerator, noise: FastNoiseLite) -> void:
	var t := SIZE / 4
	var tints: Dictionary = {}
	for y in SIZE:
		for x in SIZE:
			var key := (y / t) * 10 + (x / t)
			if not tints.has(key):
				tints[key] = rng.randf_range(-0.05, 0.05)
			var lx := x % t
			var ly := y % t
			var n := noise.get_noise_2d(x, y) * 0.08 + noise.get_noise_2d(x * 8.0, y * 8.0) * 0.03
			if lx < 2 or ly < 2:
				albedo.set_pixel(x, y, Color(0.3, 0.3, 0.29))
				height.set_pixel(x, y, Color(0.1, 0.1, 0.1))
			else:
				# Relieve de "puntos" típico de las baldosas de andén.
				var dot := 0.0
				if (lx % 8) in [3, 4] and (ly % 8) in [3, 4]:
					dot = 0.12
				var v: float = 0.62 + tints[key] + n
				albedo.set_pixel(x, y, Color(v, v * 0.98, v * 0.95))
				var h := 0.7 + dot + n
				height.set_pixel(x, y, Color(h, h, h))


## Asfalto: grano fino, parches más oscuros y algunas grietas.
static func _asphalt(albedo: Image, height: Image, rng: RandomNumberGenerator, noise: FastNoiseLite) -> void:
	for y in SIZE:
		for x in SIZE:
			var grain := rng.randf_range(-0.035, 0.035)
			var patch := noise.get_noise_2d(x * 0.6, y * 0.6) * 0.05
			var v := 0.16 + grain + patch
			albedo.set_pixel(x, y, Color(v, v, v * 1.04))
			var h := 0.5 + grain * 3.0
			height.set_pixel(x, y, Color(h, h, h))
	# Grietas: caminos aleatorios oscuros y hundidos.
	for c in 6:
		var p := Vector2(rng.randf() * SIZE, rng.randf() * SIZE)
		var dir := Vector2.RIGHT.rotated(rng.randf() * TAU)
		for step in rng.randi_range(40, 110):
			dir = dir.rotated(rng.randf_range(-0.5, 0.5))
			p += dir
			var ix := posmod(int(p.x), SIZE)
			var iy := posmod(int(p.y), SIZE)
			albedo.set_pixel(ix, iy, Color(0.07, 0.07, 0.075))
			height.set_pixel(ix, iy, Color(0.1, 0.1, 0.1))


## Revoque (pañete) de fachada: solo relieve suave, el color lo pone el material.
static func _stucco(albedo: Image, height: Image, noise: FastNoiseLite) -> void:
	for y in SIZE:
		for x in SIZE:
			var n := noise.get_noise_2d(x * 2.0, y * 2.0) * 0.5 + noise.get_noise_2d(x * 9.0, y * 9.0) * 0.25
			var v := 0.92 + n * 0.12
			albedo.set_pixel(x, y, Color(v, v, v))
			var h := 0.5 + n * 0.5
			height.set_pixel(x, y, Color(h, h, h))


## Teja de barro (3.0): filas de tejas curvas superpuestas, típicas de los
## techos coloniales y republicanos de Bucaramanga, con musgo y desgaste.
static func _roof_tiles(albedo: Image, height: Image, rng: RandomNumberGenerator, noise: FastNoiseLite) -> void:
	var cols := 8
	var rows := 8
	var tw := SIZE / cols
	var th := SIZE / rows
	var tints: Dictionary = {}
	for y in SIZE:
		var row := y / th
		var offset := (tw / 2) if row % 2 == 1 else 0
		var ly := float(y % th) / th
		for x in SIZE:
			var xx := (x + offset) % SIZE
			var col := xx / tw
			var key := row * 100 + col
			if not tints.has(key):
				tints[key] = rng.randf_range(-0.08, 0.08)
			var lx := float(xx % tw) / tw
			# Perfil curvo de la teja (media caña) y sombra donde la cubre la siguiente fila.
			var curve := sin(lx * PI)
			var overlap := smoothstep(0.0, 0.18, ly)
			var n := noise.get_noise_2d(x * 2.0, y * 2.0)
			var moss := clampf(noise.get_noise_2d(x * 0.7 + 300.0, y * 0.7) * 2.0 - 0.35, 0.0, 1.0) * (1.0 - curve)
			var t: float = tints[key] + n * 0.05
			var base := Color(0.62 + t, 0.3 + t * 0.6, 0.18 + t * 0.4)
			base = base.lerp(Color(0.3, 0.32, 0.18), moss * 0.6)
			var shade := 0.55 + 0.45 * curve * overlap
			albedo.set_pixel(x, y, Color(base.r * shade, base.g * shade, base.b * shade))
			var h := curve * 0.6 * overlap + ly * 0.3 + n * 0.04
			height.set_pixel(x, y, Color(h, h, h))


## Pasto con matas claras y oscuras y algo de tierra.
static func _grass(albedo: Image, height: Image, rng: RandomNumberGenerator, noise: FastNoiseLite) -> void:
	for y in SIZE:
		for x in SIZE:
			var big := noise.get_noise_2d(x * 0.8, y * 0.8)
			var fine := rng.randf_range(-1.0, 1.0)
			var blade := noise.get_noise_2d(x * 6.0, y * 1.5)
			var dirt := clampf(noise.get_noise_2d(x * 0.5 + 900.0, y * 0.5) * 2.5 - 0.9, 0.0, 1.0)
			var g := Color(0.2, 0.36, 0.11).lerp(Color(0.34, 0.46, 0.16), big * 0.5 + 0.5)
			g = g.lerp(Color(0.12, 0.24, 0.07), clampf(blade * 0.8, 0.0, 1.0) * 0.5)
			g = g.lerp(Color(0.36, 0.28, 0.18), dirt * 0.7)
			g = Color(g.r + fine * 0.025, g.g + fine * 0.035, g.b + fine * 0.015)
			albedo.set_pixel(x, y, g)
			var h := 0.5 + blade * 0.3 + fine * 0.15
			height.set_pixel(x, y, Color(h, h, h))


## Concreto vaciado con manchas de humedad, poros y juntas de formaleta.
static func _concrete(albedo: Image, height: Image, rng: RandomNumberGenerator, noise: FastNoiseLite) -> void:
	for y in SIZE:
		for x in SIZE:
			var stain := noise.get_noise_2d(x * 0.9, y * 0.9) * 0.5 + 0.5
			var pore := 1.0 if rng.randf() < 0.012 else 0.0
			var v := 0.84 - stain * 0.16 + noise.get_noise_2d(x * 5.0, y * 5.0) * 0.03 - pore * 0.2
			var joint := 1.0 if (y % 128) < 1 else 0.0
			v -= joint * 0.18
			albedo.set_pixel(x, y, Color(v, v * 0.99, v * 0.96))
			var h := 0.6 - pore * 0.4 - joint * 0.3 + noise.get_noise_2d(x * 5.0, y * 5.0) * 0.05
			height.set_pixel(x, y, Color(h, h, h))


## Tablas de madera con veta.
static func _wood(albedo: Image, height: Image, rng: RandomNumberGenerator, noise: FastNoiseLite) -> void:
	var plank := SIZE / 4
	var tints := [rng.randf_range(-0.06, 0.06), rng.randf_range(-0.06, 0.06), rng.randf_range(-0.06, 0.06), rng.randf_range(-0.06, 0.06)]
	for y in SIZE:
		var p := y / plank
		var ly := y % plank
		for x in SIZE:
			var grain := sin((x * 0.09 + noise.get_noise_2d(x * 0.5, y * 4.0) * 6.0 + p * 13.0)) * 0.5 + 0.5
			var v: float = 0.82 + grain * 0.18 + tints[p]
			var gap := 1.0 if ly < 2 else 0.0
			v *= 1.0 - gap * 0.6
			albedo.set_pixel(x, y, Color(v, v, v))
			var h := 0.6 + grain * 0.1 - gap * 0.5
			height.set_pixel(x, y, Color(h, h, h))


## Máscara de charcos (1 = seco, oscuro = charco), para la rugosidad del suelo mojado.
static func _puddles(albedo: Image, height: Image, noise: FastNoiseLite) -> void:
	for y in SIZE:
		for x in SIZE:
			var n := noise.get_noise_2d(x * 0.8, y * 0.8) + noise.get_noise_2d(x * 2.5, y * 2.5) * 0.3
			var puddle := smoothstep(0.12, 0.3, n)
			var v := lerpf(1.0, 0.12, puddle)
			albedo.set_pixel(x, y, Color(v, v, v))
			height.set_pixel(x, y, Color(0.5, 0.5, 0.5))


## Interior de un local visto por la vitrina: pared clara, estantes y
## productos de colores (cajas, frascos, bolsas).
static func _shop_shelves(albedo: Image, height: Image, rng: RandomNumberGenerator) -> void:
	albedo.fill(Color(0.82, 0.78, 0.7))
	height.fill(Color(0.5, 0.5, 0.5))
	var palette := [Color(0.85, 0.2, 0.15), Color(0.95, 0.75, 0.2), Color(0.2, 0.45, 0.8), Color(0.25, 0.65, 0.3),
			Color(0.9, 0.9, 0.85), Color(0.55, 0.3, 0.6), Color(0.95, 0.5, 0.15), Color(0.35, 0.2, 0.12)]
	var shelf_h := SIZE / 4
	for row in 4:
		var y0 := row * shelf_h
		# Tabla del estante.
		for y in range(y0 + shelf_h - 6, y0 + shelf_h):
			for x in SIZE:
				albedo.set_pixel(x, y, Color(0.42, 0.3, 0.2))
		var x := 2
		while x < SIZE - 4:
			var w := rng.randi_range(5, 14)
			var hgt := rng.randi_range(int(shelf_h * 0.35), shelf_h - 10)
			var c: Color = palette[rng.randi() % palette.size()]
			c = c.darkened(rng.randf_range(0.0, 0.25))
			for yy in range(y0 + shelf_h - 6 - hgt, y0 + shelf_h - 6):
				for xx in range(x, mini(x + w, SIZE)):
					var shade := 0.85 if xx == x or yy == y0 + shelf_h - 6 - hgt else 1.0
					albedo.set_pixel(xx, yy, c * shade)
			x += w + rng.randi_range(1, 3)
