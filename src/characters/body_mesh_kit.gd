class_name BodyMeshKit
extends RefCounted
## Mallas orgánicas para los personajes (3.0), generadas en código.
##
## loft() une anillos (secciones transversales) a lo largo del eje Y: así salen
## torsos que se estrechan en la cintura, muslos, pantorrillas, manos, zapatos
## y cabezas con mandíbula, sin modelos externos. Los anillos son
## superelipses: exponente 2 = elipse, más alto = más cuadrado (pecho, morral).
##
## Las mallas se guardan en caché por clave: los peatones con las mismas
## proporciones comparten malla (menos memoria y menos tiempo de carga).

static var _cache: Dictionary = {}


## rings: Array de Dictionary {y, rx, rz, x (opcional), z (opcional), e (opcional)}.
## Ordenados de abajo hacia arriba. cap_* cierra los extremos con un polo.
static func loft(key: String, rings: Array, segments: int = 14, cap_bottom: bool = true, cap_top: bool = true) -> ArrayMesh:
	if _cache.has(key):
		return _cache[key]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var verts: Array[Vector3] = []
	for r: Dictionary in rings:
		var e: float = r.get("e", 2.0)
		for j in segments:
			var a := TAU * j / segments
			var c := cos(a)
			var s := sin(a)
			# Superelipse: |x/rx|^e + |z/rz|^e = 1.
			var px := signf(c) * pow(absf(c), 2.0 / e) * float(r["rx"])
			var pz := signf(s) * pow(absf(s), 2.0 / e) * float(r["rz"])
			verts.append(Vector3(px + float(r.get("x", 0.0)), float(r["y"]), pz + float(r.get("z", 0.0))))
	var n := rings.size()
	for v in verts:
		st.add_vertex(v)
	var bottom_pole := -1
	var top_pole := -1
	if cap_bottom:
		var r0: Dictionary = rings[0]
		bottom_pole = verts.size()
		st.add_vertex(Vector3(float(r0.get("x", 0.0)), float(r0["y"]) - minf(float(r0["rx"]), float(r0["rz"])) * 0.35, float(r0.get("z", 0.0))))
	if cap_top:
		var rn: Dictionary = rings[n - 1]
		top_pole = verts.size() + (1 if cap_bottom else 0)
		st.add_vertex(Vector3(float(rn.get("x", 0.0)), float(rn["y"]) + minf(float(rn["rx"]), float(rn["rz"])) * 0.35, float(rn.get("z", 0.0))))
	# Orden de los vértices: Godot toma como cara frontal la que se ve en sentido
	# horario. Con x = cos, z = sin y los anillos subiendo, (a, b, c) = (abajo j,
	# abajo j+1, arriba j) queda horario visto desde afuera.
	for i in n - 1:
		for j in segments:
			var j2 := (j + 1) % segments
			var a := i * segments + j
			var b := i * segments + j2
			var c := (i + 1) * segments + j
			var d := (i + 1) * segments + j2
			st.add_index(a)
			st.add_index(b)
			st.add_index(c)
			st.add_index(b)
			st.add_index(d)
			st.add_index(c)
	if cap_bottom:
		for j in segments:
			st.add_index(bottom_pole)
			st.add_index((j + 1) % segments)
			st.add_index(j)
	if cap_top:
		var base := (n - 1) * segments
		for j in segments:
			st.add_index(top_pole)
			st.add_index(base + j)
			st.add_index(base + (j + 1) % segments)
	st.generate_normals()
	var mesh := st.commit()
	_cache[key] = mesh
	return mesh


static func ring(y: float, rx: float, rz: float, z: float = 0.0, e: float = 2.0, x: float = 0.0) -> Dictionary:
	return {"y": y, "rx": rx, "rz": rz, "z": z, "e": e, "x": x}


# ---------------------------------------------------------------------------
# Piezas del cuerpo (coordenadas locales de cada articulación; el frente es -Z)
# ---------------------------------------------------------------------------

## Torso desde la cintura (y = 0) hasta la base del cuello. g = corpulencia.
static func torso(g: float) -> ArrayMesh:
	# La camiseta cae por fuera del pantalón: el dobladillo (abajo) es un poco
	# más ancho que la pelvis, así no se cruzan las dos mallas.
	return loft("torso_%.2f" % g, [
		ring(0.02, 0.168 * g, 0.121 * g, 0.0, 2.6),
		ring(0.1, 0.158 * g, 0.114 * g, -0.004, 2.6),
		ring(0.2, 0.162 * g, 0.12 * g, -0.012, 2.8),
		ring(0.32, 0.176 * g, 0.128 * g, -0.016, 3.0),
		ring(0.43, 0.186 * g, 0.122 * g, -0.008, 3.0),
		ring(0.5, 0.182 * g, 0.105 * g, 0.0, 2.8),
		ring(0.555, 0.148 * g, 0.088 * g, 0.005, 2.4),
		ring(0.6, 0.085, 0.07, 0.008, 2.0),
	], 18, true, true)


## Pelvis (pantalón) desde la cintura hacia abajo.
static func pelvis(g: float) -> ArrayMesh:
	return loft("pelvis_%.2f" % g, [
		ring(-0.13, 0.13 * g, 0.1 * g, 0.0, 2.4),
		ring(-0.06, 0.16 * g, 0.111 * g, 0.004, 2.6),
		ring(0.02, 0.152 * g, 0.105 * g, 0.0, 2.6),
		ring(0.1, 0.142 * g, 0.1 * g, 0.0, 2.6),
	], 18, true, true)


## Cinturón: un anillo delgado.
static func belt(g: float) -> ArrayMesh:
	return loft("belt_%.2f" % g, [
		ring(-0.025, 0.166 * g, 0.116 * g, 0.0, 2.6),
		ring(0.025, 0.164 * g, 0.114 * g, 0.0, 2.6),
	], 18, false, false)


static func thigh() -> ArrayMesh:
	return loft("thigh", [
		ring(-0.46, 0.058, 0.06, 0.0),
		ring(-0.36, 0.066, 0.07, -0.005),
		ring(-0.2, 0.078, 0.082, -0.01),
		ring(-0.06, 0.088, 0.09, -0.004),
		ring(0.04, 0.084, 0.088, 0.0),
	], 12)


static func shin() -> ArrayMesh:
	return loft("shin", [
		ring(-0.4, 0.04, 0.042, 0.0),
		ring(-0.3, 0.046, 0.048, 0.006),
		ring(-0.14, 0.058, 0.062, 0.012),
		ring(-0.04, 0.058, 0.058, 0.004),
		ring(0.03, 0.056, 0.056, 0.0),
	], 12)


## Bota del pantalón (dobladillo) sobre el zapato.
static func cuff() -> ArrayMesh:
	return loft("cuff", [ring(-0.4, 0.052, 0.054), ring(-0.36, 0.05, 0.052)], 12, false, false)


## Zapato: del talón (+Z) a la punta (-Z). Origen en el tobillo.
static func shoe() -> ArrayMesh:
	if _cache.has("shoe"):
		return _cache["shoe"]
	var m := loft("shoe_raw", [
		ring(-0.07, 0.04, 0.03, 0.0, 2.4),
		ring(-0.05, 0.052, 0.05, 0.0, 2.8),
		ring(0.02, 0.055, 0.058, 0.01, 3.0),
		ring(0.1, 0.054, 0.05, 0.02, 3.0),
		ring(0.17, 0.046, 0.04, 0.025, 2.6),
		ring(0.2, 0.03, 0.026, 0.02, 2.2),
	], 12)
	_cache["shoe"] = _rotated(m, Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, -0.035, -0.06))
	return _cache["shoe"]


## Suela (del color de acento), un poco más ancha que el zapato.
static func sole() -> ArrayMesh:
	if _cache.has("sole"):
		return _cache["sole"]
	var m := loft("sole_raw", [
		ring(-0.075, 0.042, 0.012, 0.0, 4.0),
		ring(-0.06, 0.056, 0.016, 0.0, 4.0),
		ring(0.1, 0.058, 0.016, 0.0, 4.0),
		ring(0.19, 0.04, 0.014, 0.0, 3.0),
		ring(0.21, 0.026, 0.012, 0.0, 2.4),
	], 12)
	_cache["sole"] = _rotated(m, Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, -0.075, -0.06))
	return _cache["sole"]


static func upper_arm(sleeve: bool) -> ArrayMesh:
	var k := 1.12 if sleeve else 1.0
	return loft("upper_arm_%s" % sleeve, [
		ring(-0.3, 0.042 * k, 0.044 * k),
		ring(-0.18, 0.05 * k, 0.052 * k, 0.004),
		ring(-0.06, 0.056 * k, 0.057 * k),
		ring(0.0, 0.056 * k, 0.055 * k),
		ring(0.04, 0.036 * k, 0.036 * k),
	], 12)


## Manga corta de camiseta (sobre la piel del brazo).
static func short_sleeve() -> ArrayMesh:
	return loft("short_sleeve", [
		ring(-0.15, 0.06, 0.062, 0.0),
		ring(-0.06, 0.064, 0.065),
		ring(0.0, 0.062, 0.062),
		ring(0.04, 0.042, 0.042),
	], 12, false, true)


static func forearm(sleeve: bool) -> ArrayMesh:
	var k := 1.12 if sleeve else 1.0
	return loft("forearm_%s" % sleeve, [
		ring(-0.25, 0.033 * k, 0.038 * k),
		ring(-0.16, 0.04 * k, 0.046 * k, -0.004),
		ring(-0.05, 0.046 * k, 0.05 * k),
		ring(0.02, 0.044 * k, 0.046 * k),
	], 12)


## Mano relajada: palma y dedos juntos (mitón) y el pulgar adelante.
static func hand() -> ArrayMesh:
	if _cache.has("hand"):
		return _cache["hand"]
	var palm := loft("hand_palm", [
		ring(-0.42, 0.012, 0.022, -0.012, 2.2),
		ring(-0.39, 0.017, 0.038, -0.006, 2.6),
		ring(-0.34, 0.02, 0.045, 0.0, 3.0),
		ring(-0.29, 0.022, 0.042, 0.0, 3.0),
		ring(-0.255, 0.02, 0.032, 0.0, 2.4),
	], 10)
	var thumb := loft("hand_thumb", [
		ring(-0.06, 0.011, 0.012),
		ring(-0.02, 0.014, 0.014),
		ring(0.02, 0.015, 0.015),
	], 8)
	var st := SurfaceTool.new()
	st.append_from(palm, 0, Transform3D.IDENTITY)
	st.append_from(thumb, 0, Transform3D(Basis(Vector3.RIGHT, 0.5), Vector3(0.006, -0.31, -0.04)))
	_cache["hand"] = st.commit()
	return _cache["hand"]


## Cabeza con mandíbula, pómulos y nuca. Origen en el centro del cráneo.
static func head() -> ArrayMesh:
	return loft("head", [
		ring(-0.125, 0.035, 0.03, -0.05),
		ring(-0.105, 0.062, 0.062, -0.028),
		ring(-0.075, 0.082, 0.088, -0.012, 2.2),
		ring(-0.035, 0.096, 0.104, -0.004, 2.2),
		ring(0.01, 0.104, 0.114, 0.004, 2.1),
		ring(0.055, 0.106, 0.118, 0.008),
		ring(0.095, 0.094, 0.106, 0.01),
		ring(0.125, 0.066, 0.078, 0.01),
		ring(0.142, 0.03, 0.036, 0.008),
	], 18)


static func neck() -> ArrayMesh:
	return loft("neck", [ring(-0.06, 0.056, 0.054, 0.006), ring(0.06, 0.046, 0.046, 0.0)], 12, false, false)


## Cuello de la camiseta alrededor de la base del cuello.
static func collar() -> ArrayMesh:
	return loft("collar", [ring(0.58, 0.078, 0.072, 0.006), ring(0.62, 0.066, 0.06, 0.006)], 14, false, false)


## Pelo corto: casquete que cubre el cráneo y la nuca, con algo de volumen.
static func hair_short() -> ArrayMesh:
	return loft("hair_short", [
		ring(-0.02, 0.1, 0.11, 0.018, 2.0),
		ring(0.03, 0.112, 0.124, 0.01),
		ring(0.08, 0.108, 0.122, 0.008),
		ring(0.12, 0.084, 0.098, 0.008),
		ring(0.155, 0.04, 0.05, 0.008),
	], 18, false, true)


## Pelo largo: casquete más una caída por la espalda hasta los hombros.
static func hair_long() -> ArrayMesh:
	if _cache.has("hair_long"):
		return _cache["hair_long"]
	var cap := hair_short()
	var fall := loft("hair_fall", [
		ring(-0.24, 0.085, 0.03, 0.0, 2.6),
		ring(-0.12, 0.1, 0.045, -0.005, 2.6),
		ring(0.0, 0.11, 0.06, -0.01, 2.4),
	], 14)
	var st := SurfaceTool.new()
	st.append_from(cap, 0, Transform3D.IDENTITY)
	st.append_from(fall, 0, Transform3D(Basis.IDENTITY, Vector3(0, 0.0, 0.07)))
	_cache["hair_long"] = st.commit()
	return _cache["hair_long"]


## Gorra: copa redondeada y visera curva.
static func cap() -> ArrayMesh:
	if _cache.has("cap"):
		return _cache["cap"]
	var crown := loft("cap_crown", [
		ring(0.03, 0.112, 0.124, 0.006),
		ring(0.08, 0.11, 0.122, 0.006),
		ring(0.125, 0.088, 0.1, 0.006),
		ring(0.16, 0.045, 0.05, 0.006),
	], 18, false, true)
	var visor := loft("cap_visor", [
		ring(-0.006, 0.09, 0.06, 0.0, 2.2),
		ring(0.006, 0.088, 0.058, 0.0, 2.2),
	], 14)
	var st := SurfaceTool.new()
	st.append_from(crown, 0, Transform3D.IDENTITY)
	st.append_from(visor, 0, Transform3D(Basis(Vector3.RIGHT, 0.12), Vector3(0, 0.045, -0.13)))
	_cache["cap"] = st.commit()
	return _cache["cap"]


## Morral con esquinas redondeadas y bolsillo delantero.
static func backpack() -> ArrayMesh:
	if _cache.has("backpack"):
		return _cache["backpack"]
	var body := loft("bag_body", [
		ring(-0.19, 0.13, 0.055, 0.0, 4.0),
		ring(-0.15, 0.15, 0.07, 0.0, 4.0),
		ring(0.12, 0.15, 0.072, 0.0, 4.0),
		ring(0.18, 0.13, 0.06, 0.0, 3.4),
		ring(0.2, 0.08, 0.04, 0.0, 2.6),
	], 16)
	var pocket := loft("bag_pocket", [
		ring(-0.16, 0.1, 0.03, 0.0, 4.0),
		ring(-0.02, 0.105, 0.035, 0.0, 4.0),
		ring(0.02, 0.09, 0.025, 0.0, 3.0),
	], 14)
	var st := SurfaceTool.new()
	st.append_from(body, 0, Transform3D.IDENTITY)
	st.append_from(pocket, 0, Transform3D(Basis.IDENTITY, Vector3(0, 0.0, 0.07)))
	_cache["backpack"] = st.commit()
	return _cache["backpack"]


## Chaleco reflectivo (sobre el torso, un poco más grande y abierto arriba).
static func vest(g: float) -> ArrayMesh:
	return loft("vest_%.2f" % g, [
		ring(0.04, 0.162 * g, 0.118 * g, -0.004, 2.6),
		ring(0.2, 0.172 * g, 0.13 * g, -0.012, 2.8),
		ring(0.32, 0.188 * g, 0.138 * g, -0.016, 3.0),
		ring(0.44, 0.198 * g, 0.13 * g, -0.008, 3.2),
		ring(0.5, 0.17 * g, 0.11 * g, 0.0, 3.0),
	], 18, false, false)


static func _rotated(src: ArrayMesh, basis: Basis, offset: Vector3) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.append_from(src, 0, Transform3D(basis, offset))
	return st.commit()
