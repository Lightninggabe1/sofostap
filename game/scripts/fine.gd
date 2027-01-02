class_name Fine
## Glenwood castle's best furniture: six Horrd models (horrd.com, CC0) slimmed by tools/make_fine.gd. One mesh and one material each.

const PIECES := ["chaise", "wingback", "secretary_desk", "hourglass", "hourglass_g", "crystal_chandelier", "tiered_chandelier"]

const CODE := """
shader_type spatial;
//SCREEN
uniform sampler2DArray stuff : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 sky : source_color = vec3(0.5, 0.42, 0.33);

void fragment() {
	vec3 c = COLOR.rgb;
	float kind = COLOR.a;
	float rough = UV2.x;
	float glow = max(UV2.y - 2.0, 0.0);
	float metal = UV2.y < 1.5 ? UV2.y : 0.0;
	float face = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float edge = pow(1.0 - face, 4.0);
	float cloth = 0.0;
	if (kind > 0.2 && kind < 0.8) {  // walnut, velvet, tweed
		float sheet = floor((kind - 0.2) * 5.0 + 0.01);
		vec3 t = LIN(texture(stuff, vec3(UV, sheet)).rgb);
		c *= t * (sheet < 0.5 ? vec3(1.0) : (sheet < 1.5 ? vec3(0.72) : vec3(1.25, 1.42, 1.62)));  // the castle's lamps are warm: the tweed is dyed a little cooler to come out right
		cloth = step(0.5, sheet);
		rough += (1.0 - cloth) * (0.10 - t.r) * 0.6;
	}
	vec3 r = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
	float shine = 1.0 - smoothstep(0.08, 0.5, rough);
	float room = smoothstep(-0.25, 0.9, r.y) * 0.85 + 0.12;
	vec3 e = LIN(sky) * room * shine * mix(vec3(0.04 + 0.5 * edge), c * 1.7 + 0.25 * edge, metal);
	e += c * cloth * (kind < 0.6 ? 1.5 : 0.35) * pow(1.0 - face, 2.5) * 0.55;  // the nap catches light where it turns away
	if (glow > 0.0) {
		e = c * glow;
	} else if (kind > 0.8) {  // crystal: every facet throws back a different bit of the lit room
		vec3 f = sin(r * vec3(9.0, 13.0, 11.0) + vec3(0.0, 1.3, 2.1));
		float fire = smoothstep(0.45, 1.0, f.x * f.y * 0.5 + f.z * 0.5 + 0.35);
		float dark = 0.25 + 0.75 * smoothstep(-0.7, 0.5, r.y);
		e = vec3(1.0, 0.83, 0.60) * (0.20 + 0.20 * dark + 0.75 * fire + 0.4 * edge) + vec3(0.10, 0.22, 0.40) * fire * abs(f.x);
		c *= 0.30 * dark;
	}
	ALBEDO = OUT(c);
	ROUGHNESS = clamp(rough, 0.05, 1.0);
	METALLIC = metal * 0.85;
	SPECULAR = mix(0.5, 0.25, cloth);
	EMISSION = GLOW(c, e);
}
"""

static var _meshes := {}


static func mesh(id: String) -> Mesh:
	if not _meshes.has(id):
		_meshes[id] = load("res://models/parts/fine/%s.res" % id)
	return _meshes[id]


static func material() -> ShaderMaterial:
	return Bank._make("fine", CODE, {"stuff": load("res://models/parts/fine/stuff.jpg")})


## Clear glass, without the bank's green.
static func glass() -> ShaderMaterial:
	return Bank._make("fine_glass", Bank.GLASS, {"tint": Color(0.93, 0.96, 1.0)})
