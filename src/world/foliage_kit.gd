class_name FoliageKit
extends RefCounted
## Vegetación (3.0): copas de árbol con relieve (esfera deformada con ruido),
## material de follaje con racimos de hojas, sombra interna, viento suave y
## matas de pasto instanciadas sobre las zonas verdes.
##
## Los constructores siguen llamando add_sphere()/add_box() con los mismos
## materiales ("leaves", "leaves_dark", "leaves_flower", "hedge" y, para los
## guayacanes, "awning_yellow"); PrototypeBlockBuilder desvía esas llamadas aquí.

const SHADER := preload("res://src/world/foliage.gdshader")
const GRASS_SHADER := preload("res://src/world/grass.gdshader")
const CROWN_VARIANTS := 3

## Colores de cada follaje: [base (sombra), punta (luz)].
const PALETTE := {
	"leaves": [Color(0.13, 0.27, 0.08), Color(0.42, 0.58, 0.2)],
	"leaves_dark": [Color(0.07, 0.18, 0.06), Color(0.24, 0.42, 0.14)],
	"leaves_flower": [Color(0.45, 0.12, 0.3), Color(0.95, 0.45, 0.68)],   # Ocobo.
	"hedge": [Color(0.08, 0.2, 0.06), Color(0.3, 0.48, 0.16)],
	"awning_yellow": [Color(0.55, 0.38, 0.04), Color(1.0, 0.84, 0.2)],   # Guayacán amarillo.
}

static var _materials: Dictionary = {}
static var _crowns: Array[Mesh] = []
static var _noise_tex: NoiseTexture2D
static var _grass_mesh: Mesh
static var _grass_mat: ShaderMaterial
static var _frond_mesh: Mesh
static var _frond_tex: ImageTexture


static func is_foliage(material_id: String) -> bool:
	return PALETTE.has(material_id)


static func material(material_id: String) -> ShaderMaterial:
	if _materials.has(material_id):
		return _materials[material_id]
	var m := ShaderMaterial.new()
	m.shader = SHADER
	var pal: Array = PALETTE[material_id]
	m.set_shader_parameter("base_color", pal[0])
	m.set_shader_parameter("tip_color", pal[1])
	m.set_shader_parameter("noise_tex", _noise())
	# Los setos casi no se mueven; las copas sí.
	m.set_shader_parameter("wind", 0.35 if material_id == "hedge" else 1.0)
	_materials[material_id] = m
	return m


## Copa de radio 1 con bultos (variante 0..CROWN_VARIANTS-1).
static func crown(variant: int) -> Mesh:
	if _crowns.is_empty():
		for v in CROWN_VARIANTS:
			_crowns.append(_make_crown(v))
	return _crowns[posmod(variant, CROWN_VARIANTS)]


static func _make_crown(seed: int) -> Mesh:
	var sphere := SphereMesh.new()
	sphere.radius = 1.0
	sphere.height = 2.0
	sphere.radial_segments = 20
	sphere.rings = 12
	var arrays := sphere.get_mesh_arrays()
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var noise := FastNoiseLite.new()
	noise.seed = 77 + seed * 31
	noise.frequency = 1.1
	noise.fractal_octaves = 2
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Los vértices de la costura (misma posición) se desplazan igual porque el
	# ruido depende solo de la posición; index() los une y las normales quedan suaves.
	var displaced := PackedVector3Array()
	displaced.resize(verts.size())
	for i in verts.size():
		var p := verts[i]
		var n := p.normalized()
		var lump := noise.get_noise_3dv(p * 1.6) * 0.2 + noise.get_noise_3dv(p * 4.5) * 0.05
		# Base algo aplanada (las copas reales cuelgan menos por abajo).
		var flat := 1.0 - maxf(0.0, -p.y) * 0.25
		displaced[i] = n * (1.0 + lump) * Vector3(1.0, flat, 1.0)
	var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	for i in idx.size():
		st.add_vertex(displaced[idx[i]])
	st.index()
	st.generate_normals()
	return st.commit()


static func _noise() -> NoiseTexture2D:
	if _noise_tex != null:
		return _noise_tex
	var n := FastNoiseLite.new()
	n.noise_type = FastNoiseLite.TYPE_CELLULAR
	n.frequency = 0.06
	n.cellular_return_type = FastNoiseLite.RETURN_CELL_VALUE
	n.fractal_type = FastNoiseLite.FRACTAL_FBM
	n.fractal_octaves = 2
	_noise_tex = NoiseTexture2D.new()
	_noise_tex.width = 256
	_noise_tex.height = 256
	_noise_tex.seamless = true
	_noise_tex.generate_mipmaps = true
	_noise_tex.noise = n
	return _noise_tex


# ---------------------------------------------------------------------------
# Pasto
# ---------------------------------------------------------------------------

## Mata de pasto: tres planos cruzados con hojas recortadas (alpha scissor).
static func grass_mesh() -> Mesh:
	if _grass_mesh != null:
		return _grass_mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var w := 0.26
	var h := 0.22
	for k in 3:
		var a := k * PI / 3.0
		var d := Vector3(cos(a), 0, sin(a)) * w * 0.5
		var n := Vector3(-sin(a), 0, cos(a))
		var quad := [
			[-d, Vector2(0, 1)], [d, Vector2(1, 1)], [d + Vector3.UP * h, Vector2(1, 0)],
			[-d, Vector2(0, 1)], [d + Vector3.UP * h, Vector2(1, 0)], [-d + Vector3.UP * h, Vector2(0, 0)],
		]
		for v: Array in quad:
			st.set_normal(n.lerp(Vector3.UP, 0.6).normalized())
			st.set_uv(v[1])
			st.add_vertex(v[0])
	_grass_mesh = st.commit()
	return _grass_mesh


static func grass_material() -> ShaderMaterial:
	if _grass_mat != null:
		return _grass_mat
	_grass_mat = ShaderMaterial.new()
	_grass_mat.shader = GRASS_SHADER
	_grass_mat.set_shader_parameter("blade_tex", _blade_texture())
	return _grass_mat


## Textura de hojas de pasto (máscara alfa), generada en código.
static func _blade_texture() -> ImageTexture:
	var s := 64
	var img := Image.create(s, s, false, Image.FORMAT_LA8)
	img.fill(Color(0, 0, 0, 0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	for b in 9:
		var x0 := rng.randf_range(4.0, s - 4.0)
		var lean := rng.randf_range(-10.0, 10.0)
		var top := rng.randf_range(0.0, s * 0.45)
		var width := rng.randf_range(2.0, 3.5)
		for y in range(int(top), s):
			var t := (s - y) / float(s - top)   # 0 abajo, 1 arriba.
			var cx := x0 + lean * t * t
			var half := width * (1.0 - t * 0.85)
			for x in range(int(cx - half), int(cx + half) + 1):
				if x >= 0 and x < s:
					img.set_pixel(x, y, Color(t, t, t, 1.0))   # Luminancia: 0 en la base, 1 en la punta.
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


## Reparte matas de pasto sobre los rectángulos verdes, en bloques de 16 m
## (cada bloque es un MultiMesh que desaparece con la distancia).
## covers: cajas que tapan el pasto ({inv, half, rect, top}); las matas que
## caen dentro de una (senderos, losas, bases) se descartan.
static func scatter_grass(parent: Node3D, areas: Array, density: float, seed: int, covers: Array = []) -> int:
	if density <= 0.0 or areas.is_empty():
		return 0
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var chunks: Dictionary = {}
	var per_m2 := 7.0 * density
	for a: Dictionary in areas:
		var r: Rect2 = a["rect"]
		var y: float = a["y"]
		var count := mini(int(r.get_area() * per_m2), 9000)
		var local_covers: Array = []
		for c: Dictionary in covers:
			if (c["rect"] as Rect2).intersects(r) and float(c["top"]) > y - 0.02:
				local_covers.append(c)
		for i in count:
			var p := Vector3(rng.randf_range(r.position.x, r.end.x), y, rng.randf_range(r.position.y, r.end.y))
			if _covered(p, local_covers):
				continue
			var key := Vector2i(floori(p.x / 16.0), floori(p.z / 16.0))
			if not chunks.has(key):
				chunks[key] = []
			var s := rng.randf_range(0.6, 1.15)
			var basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.8, 1.3), s))
			(chunks[key] as Array).append(Transform3D(basis, p))
	var total := 0
	for key: Vector2i in chunks:
		var xforms: Array = chunks[key]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = grass_mesh()
		mm.instance_count = xforms.size()
		for i in xforms.size():
			mm.set_instance_transform(i, xforms[i])
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "Pasto_%d_%d" % [key.x, key.y]
		mmi.multimesh = mm
		mmi.material_override = grass_material()
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.visibility_range_end = 38.0
		mmi.visibility_range_end_margin = 6.0
		mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		mmi.add_to_group("quality_extra")
		parent.add_child(mmi)
		total += xforms.size()
	return total



static func _covered(p: Vector3, covers: Array) -> bool:
	for c: Dictionary in covers:
		if not (c["rect"] as Rect2).has_point(Vector2(p.x, p.z)):
			continue
		var l: Vector3 = (c["inv"] as Transform3D) * (p + Vector3.UP * 0.02)
		var h: Vector3 = c["half"]
		if absf(l.x) <= h.x + 0.05 and absf(l.z) <= h.z + 0.05 and l.y <= h.y + 0.05:
			return true
	return false


# ---------------------------------------------------------------------------
# Palmas
# ---------------------------------------------------------------------------

## Hoja de palma arqueada (de +Z a -Z, 2,9 m, centrada como la caja que
## reemplaza), con nervio central en V; los foliolos los recorta la textura.
static func palm_frond_mesh() -> Mesh:
	if _frond_mesh != null:
		return _frond_mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var length := 2.9
	var segs := 12
	var rows: Array = []
	for i in segs + 1:
		var t := float(i) / segs
		var z := 1.45 - t * length
		var y := -0.75 * t * t           # Se dobla hacia la punta.
		var w := 0.62 * sin(PI * (0.1 + 0.9 * t)) * (1.0 - t * 0.35) + 0.04
		rows.append([Vector3(-w * 0.5, y - 0.05 * w, z), Vector3(0, y + 0.03, z), Vector3(w * 0.5, y - 0.05 * w, z), t])
	for i in segs:
		var a: Array = rows[i]
		var b: Array = rows[i + 1]
		for half in 2:
			var a0: Vector3 = a[half]
			var a1: Vector3 = a[half + 1]
			var b0: Vector3 = b[half]
			var b1: Vector3 = b[half + 1]
			var ua := [half * 0.5, half * 0.5 + 0.5]
			for v: Array in [[a0, Vector2(ua[0], a[3])], [b0, Vector2(ua[0], b[3])], [a1, Vector2(ua[1], a[3])],
					[a1, Vector2(ua[1], a[3])], [b0, Vector2(ua[0], b[3])], [b1, Vector2(ua[1], b[3])]]:
				st.set_uv(v[1])
				st.add_vertex(v[0])
	st.generate_normals()
	_frond_mesh = st.commit()
	return _frond_mesh


## Máscara de foliolos: líneas inclinadas desde el nervio central.
static func frond_texture() -> ImageTexture:
	if _frond_tex != null:
		return _frond_tex
	var w := 64
	var h := 256
	var img := Image.create(w, h, false, Image.FORMAT_LA8)
	for y in h:
		var v := float(y) / h
		for x in w:
			var u := float(x) / (w - 1)
			var side := absf(u - 0.5) * 2.0
			var stripe := fposmod(v * 46.0 + side * 2.2, 1.0)
			var leaf := stripe < 0.62 and side < 0.98
			var rib := side < 0.06
			var a := 1.0 if (leaf or rib) else 0.0
			var shade := 0.55 + 0.45 * (1.0 - side) if not rib else 0.4
			img.set_pixel(x, y, Color(shade, shade, shade, a))
	img.generate_mipmaps()
	_frond_tex = ImageTexture.create_from_image(img)
	return _frond_tex
