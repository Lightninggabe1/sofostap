class_name Street
## Minnashore's street, built by models_src/street.py: the parked saloon, the Tonkinese van, street lamps and shopfronts.
## One mesh, one material, one draw call each. The numbers in each corner say what it's made of (see street.py).

static var _meshes := {}
static var _mats := {}
static var _shader: Shader

const CODE := """
shader_type spatial;
//SCREEN
uniform vec3 paint : source_color = vec3(0.3);
uniform vec3 sky : source_color = vec3(0.30, 0.34, 0.52);
uniform sampler2D grain : source_color, filter_linear_mipmap, repeat_enable;
varying vec3 at;
varying vec3 facing;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = abs(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	vec3 c = COLOR.rgb;
	float rough = UV.x;
	float glow = max(UV.y - 2.0, 0.0);
	if (COLOR.a > 0.75) {
		c *= LIN(paint);
	} else if (COLOR.a > 0.25) {
		vec2 p = facing.y > 0.6 ? at.xz : (facing.x > facing.z ? at.zy : at.xy);
		float g = LIN(texture(grain, p * 0.45).rgb).g;
		c *= 0.55 + 0.9 * g;
		c *= mix(0.62, 1.0, smoothstep(0.0, 1.1, at.y));  // splashed from the road
	}
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	ALBEDO = OUT(c);
	ROUGHNESS = rough;
	METALLIC = UV.y < 1.5 ? UV.y : 0.0;
	SPECULAR = 0.5;
	// what polished metal and glass pick up from the sky, which phones don't work out for themselves
	EMISSION = GLOW(c, c * glow + LIN(sky) * (1.0 - smoothstep(0.1, 0.5, rough)) * (0.05 + 0.5 * edge) * (glow > 0.0 ? 0.0 : 1.0));
}
"""


static func mesh(id: String) -> Mesh:
	if _meshes.is_empty():
		var sc: Node = (load("res://models/parts/street.glb") as PackedScene).instantiate()
		for mi in sc.find_children("*", "MeshInstance3D", true, false):
			_meshes[str(mi.name)] = mi.mesh
		sc.free()
	return _meshes[id]


static func material(paint := Color(0.3, 0.3, 0.3)) -> ShaderMaterial:
	if not _mats.has(paint):
		if _shader == null:
			_shader = Shader.new()
			_shader.code = CODE.replace("//SCREEN", Bank.SCREEN)
		var m := ShaderMaterial.new()
		m.shader = _shader
		m.set_shader_parameter("paint", paint)
		m.set_shader_parameter("grain", load("res://assets/mat/512/concrete_a.jpg"))
		_mats[paint] = m
	return _mats[paint]


static func stand(parent: Node3D, id: String, paint := Color(0.3, 0.3, 0.3)) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = id.capitalize()
	mi.mesh = mesh(id)
	mi.material_override = material(paint)
	parent.add_child(mi)
	return mi
