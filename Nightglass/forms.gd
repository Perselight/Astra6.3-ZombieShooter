extends RefCounted

const Finish = preload("res://finish.gdshader")
enum { COATED, WEAVE, WOOD, RUBBER }
static var materials := {}
static var meshes := {}
static var typefaces := {}
static var feather: Texture2D
static var surface_noise: NoiseTexture2D
static var plume: Texture2D
static var fire: Texture2D

static func font(weight: float = 0.0, tracking: int = 0) -> Font:
	var key := Vector2(weight, tracking)
	if not typefaces.has(key):
		var face := FontVariation.new()
		face.base_font = ThemeDB.fallback_font
		face.variation_embolden = weight
		face.spacing_glyph = tracking
		typefaces[key] = face
	return typefaces[key]

static func mat(tone, metal: float = 0.0, rough: float = 0.64, glow: float = 0.0) -> StandardMaterial3D:
	var color := Color(tone)
	var key := [color, metal, rough, glow]
	if materials.has(key):
		return materials[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = metal
	m.roughness = rough
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = glow
	if color.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	materials[key] = m
	return m

static func grain() -> NoiseTexture2D:
	if not surface_noise:
		var noise := FastNoiseLite.new()
		noise.seed = 29
		noise.frequency = 0.053
		noise.fractal_octaves = 5
		surface_noise = NoiseTexture2D.new()
		surface_noise.noise = noise
		surface_noise.seamless = true
	return surface_noise

static func finish(tone: String, metal: float, rough: float, pattern := COATED) -> ShaderMaterial:
	var key := [tone,metal,rough,pattern]
	if not materials.has(key):
		var m := ShaderMaterial.new()
		m.shader = Finish
		m.set_shader_parameter("tint",Color(tone))
		m.set_shader_parameter("metal",metal)
		m.set_shader_parameter("finish",rough)
		m.set_shader_parameter("pattern",pattern)
		m.set_shader_parameter("grain",grain())
		materials[key] = m
	return materials[key]

static func studio_reflections(env: Environment, warm: bool) -> void:
	var sky := Sky.new()
	var reflection := ShaderMaterial.new()
	reflection.shader = preload("res://reflections.gdshader")
	reflection.set_shader_parameter("light_color",Color("ffbd83" if warm else "c9f5ff"))
	sky.sky_material = reflection
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	env.sky = sky
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY

static func soft_texture() -> Texture2D:
	if not feather:
		var image := Image.create(64, 64, false, Image.FORMAT_RGBA8)
		for x in 64:
			for y in 64:
				var r := (Vector2(x, y) - Vector2(31.5, 31.5)).length() / 32.0
				image.set_pixel(x, y, Color(1, 1, 1, pow(maxf(0, 1.0 - r*r), 2)))
		feather = ImageTexture.create_from_image(image)
	return feather

static func plume_texture(flame: bool) -> Texture2D:
	if not plume:
		var soot := Image.create(192,192,false,Image.FORMAT_RGBA8)
		var flash := Image.create(192,192,false,Image.FORMAT_RGBA8)
		var cloud := FastNoiseLite.new()
		cloud.seed = 2741
		cloud.frequency = 0.037
		cloud.fractal_octaves = 6
		for i in 192:
			for j in 192:
				var pos := (Vector2(i,j)-Vector2(95.5,95.5))/96.0
				var n := cloud.get_noise_2d(i,j)
				var d := pos.length()
				var a := pos.angle()
				var puff := (1.0-smoothstep(0.0,0.97,d+n*0.22))*clampf(0.61+n,0,1)
				soot.set_pixel(i,j,Color(0.78+0.2*n,0.87+0.13*n,0.93,0.88*puff))
				var tongues := pow(maxf(0,sin(a*5.0+0.71+n*1.4)),5.0)*0.48
				tongues += pow(maxf(0,sin(a*11.0+n*2.2)),8.0)*0.18
				var heat := 1.0-smoothstep(0.09,0.39+tongues,d+n*d*0.37)
				var tint := Color("ff5a08").lerp(Color("fff3ab"),heat).lerp(Color.WHITE,heat*heat*heat)
				tint.a = clampf(heat+0.35*(1.0-smoothstep(0.0,1.0,d)),0,1)*(1.0-smoothstep(0.89,1.0,d))
				flash.set_pixel(i,j,tint)
		soot.generate_mipmaps()
		flash.generate_mipmaps()
		plume = ImageTexture.create_from_image(soot)
		fire = ImageTexture.create_from_image(flash)
	return fire if flame else plume

static func flare() -> StandardMaterial3D:
	if not materials.has("flame"):
		var m := StandardMaterial3D.new()
		m.albedo_texture = plume_texture(true)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.disable_receive_shadows = true
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		m.billboard_keep_scale = true
		m.vertex_color_use_as_albedo = true
		materials.flame = m
	return materials.flame

static func node(parent: Node, pos := Vector3.ZERO) -> Node3D:
	var n := Node3D.new()
	parent.add_child(n)
	n.position = pos
	return n

static func instance(parent: Node, mesh: Mesh, pos: Vector3, finish = null) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	if finish != null:
		m.material_override = finish if finish is Material else mat(finish)
	parent.add_child(m)
	m.position = pos
	return m

static func box(parent: Node, pos: Vector3, size: Vector3, finish) -> MeshInstance3D:
	if not meshes.has("box"):
		meshes.box = BoxMesh.new()
	var m := instance(parent, meshes.box, pos, finish)
	m.scale = size
	return m

static func ball(parent: Node, pos: Vector3, size: Vector3, finish, sides := 16) -> MeshInstance3D:
	var key := "ball%d" % sides
	if not meshes.has(key):
		var mesh := SphereMesh.new()
		mesh.radial_segments = sides
		mesh.rings = maxi(4, sides / 2)
		meshes[key] = mesh
	var m := instance(parent, meshes[key], pos, finish)
	m.scale = size
	return m

static func rod(parent: Node, start: Vector3, end: Vector3, radius: float, finish, sides := 16, top := 1.0) -> MeshInstance3D:
	var key := Vector2(sides, top)
	if not meshes.has(key):
		var mesh := CylinderMesh.new()
		mesh.radial_segments = sides
		mesh.rings = 1
		mesh.top_radius = top
		mesh.bottom_radius = 1.0
		mesh.height = 1.0
		meshes[key] = mesh
	var m := instance(parent, meshes[key], (start + end) * 0.5, finish)
	m.basis = along(end - start).scaled_local(Vector3(radius, start.distance_to(end), radius))
	return m

static func along(direction: Vector3, back := Vector3.BACK) -> Basis:
	var y := direction.normalized()
	var x := y.cross(back)
	if x.length_squared() < 0.00001:
		x = y.cross(Vector3.RIGHT)
	x = x.normalized()
	return Basis(x, y, x.cross(y))

static func hoop(parent: Node, pos: Vector3, radius: float, thickness: float, finish) -> MeshInstance3D:
	var key := "ring%.4f,%.4f" % [radius, thickness]
	if not meshes.has(key):
		var mesh := TorusMesh.new()
		mesh.inner_radius = radius - thickness
		mesh.outer_radius = radius + thickness
		mesh.rings = 64 if radius > 0.5 else 24
		mesh.ring_segments = 8
		meshes[key] = mesh
	return instance(parent, meshes[key], pos, finish)

static func shadow(parent: Node, pos: Vector3, width: float, depth: float) -> MeshInstance3D:
	if not meshes.has("soft"):
		meshes.soft = PlaneMesh.new()
	var m := mat("03070bc4")
	m.albedo_texture = soft_texture()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var blob := instance(parent, meshes.soft, pos, m)
	blob.scale = Vector3(width * 0.5, 1, depth * 0.5)
	blob.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return blob

static func label(parent: Node, text: String, pos: Vector3, height: float, color, yaw := 0.0, tracking := 6) -> Label3D:
	var sign := Label3D.new()
	sign.text = text
	sign.font = font(0.8, tracking)
	sign.font_size = 96
	sign.outline_size = 0
	sign.pixel_size = height / 72.0
	sign.modulate = Color(color)
	sign.double_sided = false
	sign.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	parent.add_child(sign)
	sign.position = pos
	sign.rotation.y = yaw
	return sign

static func light(parent: Node, pos: Vector3, color, energy: float, radius: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = Color(color)
	l.light_energy = energy
	l.omni_range = radius
	l.omni_attenuation = 1.45
	l.light_specular = 0.6
	parent.add_child(l)
	l.position = pos
	return l

# Each profile ring is (height, lateral radius, depth radius, depth offset).
static func lathe(profile: Array, sides := 20) -> ArrayMesh:
	var v := PackedVector3Array()
	var normals := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	for k in profile.size():
		var p: Vector4 = profile[k]
		var diff: Vector4 = profile[mini(k + 1, profile.size()-1)] - profile[maxi(0, k - 1)]
		for j in sides:
			var a := TAU * float(j) / sides
			var dx := cos(a)
			var dz := sin(a)
			v.append(Vector3(p.y * dx, p.x, p.z * dz + p.w))
			var slope := Vector3(dx * diff.y, diff.x, dz * diff.z + diff.w)
			normals.append(slope.cross(Vector3(-p.y * dz, 0, p.z * dx)).normalized())
			uv.append(Vector2(dx, p.x))
			if k > 0:
				var i := (k - 1) * sides + j
				var n := (k - 1) * sides + (j + 1) % sides
				idx.append_array([i, n, i+sides, n, n+sides, i+sides])
	for cap in 2:
		var ring := cap * (profile.size()-1) * sides
		var base := v.size()
		for j in sides:
			v.append(v[ring+j])
			normals.append(Vector3.UP if cap else Vector3.DOWN)
			uv.append(uv[ring+j])
		for j in range(1, sides-1):
			if cap:
				idx.append_array([base, base+j, base+j+1])
			else:
				idx.append_array([base, base+j+1, base+j])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh

# Extrude a side silhouette in (z, y) into a solid across the weapon's width.
static func profile(parent: Node, points: PackedVector2Array, width: float, finish) -> MeshInstance3D:
	if Geometry2D.is_polygon_clockwise(points):
		points.reverse()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bevel := minf(0.0024,width*0.086)
	var inset := PackedVector2Array()
	for i in points.size():
		var prev := points[i-1].direction_to(points[i]).orthogonal()
		var next := points[i].direction_to(points[(i+1)%points.size()]).orthogonal()
		var bisector := (prev+next).normalized()
		inset.append(points[i]-bisector*bevel/maxf(0.53,bisector.dot(next)))
	var indices := Geometry2D.triangulate_polygon(inset)
	for side in [-1, 1]:
		for j in indices.size():
			var p := inset[indices[j if side > 0 else indices.size()-1-j]]
			st.set_normal(Vector3.RIGHT * side)
			st.add_vertex(Vector3(width * side * 0.5, p.y, p.x))
	for i in points.size():
		var a := points[i]
		var j := (i+1)%points.size()
		var b := points[j]
		var n := Vector3(0, a.x - b.x, b.y - a.y).normalized()
		var v := Vector3(width*0.5-bevel, a.y, a.x)
		var w := Vector3(width*0.5-bevel, b.y, b.x)
		var across := Vector3.RIGHT * (width-2*bevel)
		for point in [v, v-across, w, w, v-across, w-across]:
			st.set_normal(n)
			st.add_vertex(point)
		for side: int in [-1,1]:
			var u := Vector3(side*width*0.5,inset[i].y,inset[i].x)
			var t := Vector3(side*width*0.5,inset[j].y,inset[j].x)
			var start := v if side>0 else v-across
			var end := w if side>0 else w-across
			var vertices := [u,start,t,t,start,end]
			if side<0: vertices.reverse()
			for point in vertices:
				st.set_normal((n+Vector3.RIGHT*side).normalized())
				st.add_vertex(point)
	return instance(parent, st.commit(), Vector3.ZERO, finish)

# Repeating static fixtures share an instance buffer, without merging moving parts.
static func batch(parent: Node3D) -> void:
	var groups := {}
	for n in parent.get_children():
		if n is MeshInstance3D:
			var key := [n.mesh, n.material_override, n.cast_shadow]
			if not groups.has(key):
				groups[key] = []
			groups[key].append(n)
	for key in groups:
		var group: Array = groups[key]
		if group.size() < 3:
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = key[0]
		mm.instance_count = group.size()
		for j in group.size():
			mm.set_instance_transform(j, group[j].transform)
			group[j].free()
		var inst := MultiMeshInstance3D.new()
		inst.multimesh = mm
		inst.material_override = key[1]
		inst.cast_shadow = key[2]
		parent.add_child(inst)
