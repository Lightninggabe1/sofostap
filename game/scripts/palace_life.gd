class_name PalaceLife
extends RefCounted
## Chapter 5's life: everything that makes the Tonkinese palace feel lived in.
##
## Folk (guests, cooks, waiters, musicians, soldiers on drill, porters, pigeons, carts) are
## MultiMeshes moved by a vertex shader: each instance carries (phase, mode, size, speed) in its
## custom data and the GPU makes it chat, waltz, stroll, hop, march or fly. Hundreds of them
## cost a handful of draw calls and no CPU at all. Furniture, food, flowers and lamps are
## static MultiMeshes or props that Perf.merge_static bakes. Interior folk only draw within
## visibility range, so a phone never draws a crowd it can't see.

# what an instance does (the low 4 bits of INSTANCE_CUSTOM.y)
const CHAT := 0    # stands, turns a little, talks with its hands
const WALTZ := 1   # circles a point (size = radius), always facing it: a dancing partner
const STROLL := 2  # walks a line and back (size = length, speed in m/s)
const HOP := 3     # bounces: musicians, performers, cheering
const FLY := 4     # circles high (size = radius), flapping: pigeons
const STILL := 5   # statues; sentries glance about
const MARCH := 6   # like STROLL but in step, stiff
const WORK := 7    # stands at a job (size = what job: see the styles)
const SIT := 8     # sits (size: 0 chat, 1 read, 2 drink, 3 write, 4 eat, 5 doze)
const WANDER := 9  # meanders round its spot and stops now and then (size = radius + 100 * job)
const ROUTE := 10  # walks a path from the path texture (size = its row), working at each stop

# jobs (WORK, and the stops on a route)
const SCRUB := 0
const CHOP := 1
const REACH := 2
const STIR := 3
const BEND := 4
const SWEEP := 5
const WRITE := 6
const ADMIRE := 7
const AIM := 8
const BECKON := 9
const GRAZE := 10
const IDLE := 11
const CLIP := 12
const DRINK := 14
const PLAY := 15

# which bit of a look moves with what (the mesh's vertex alpha)
const R_RARM := 1
const R_LARM := 2
const R_RLEG := 3
const R_LLEG := 4
const R_CARRY := 5  # shown only while carrying
const R_SKIRT := 6  # tucked up when sitting
const R_HEAD := 7
const R_SLOT := 8   # + slot: on the body, shown if that slot's bit is set
const R_SLOT_HEAD := 12
const R_SLOT_RH := 16
const R_SLOT_LH := 20
const R_TAIL := 24  # wags

const FOLK_SHADER := """
shader_type spatial;
render_mode cull_back, specular_disabled;
uniform float glow = 0.2;
uniform sampler2D paths : filter_nearest;
varying vec3 tint;
const vec3 FURS[5] = { vec3(0.62, 0.47, 0.33), vec3(0.8, 0.68, 0.5), vec3(0.82, 0.8, 0.76), vec3(0.52, 0.53, 0.57), vec3(0.45, 0.34, 0.25) };
const vec3 ACCENTS[8] = { vec3(0.82, 0.18, 0.22), vec3(0.2, 0.35, 0.8), vec3(0.95, 0.75, 0.25), vec3(0.2, 0.6, 0.35), vec3(0.6, 0.35, 0.8), vec3(0.96, 0.95, 0.92), vec3(0.95, 0.5, 0.7), vec3(0.15, 0.6, 0.65) };
// where people walking together stand: (to the side, behind)
const vec2 FORM[9] = { vec2(0.0, 0.0), vec2(-0.38, 0.0), vec2(0.38, 0.0), vec2(-0.55, 1.2), vec2(0.55, 1.2), vec2(0.0, 1.7), vec2(-0.75, 0.7), vec2(0.8, 0.9), vec2(0.0, 2.5) };

vec3 rx(vec3 d, float a) { float c = cos(a); float s = sin(a); return vec3(d.x, d.y * c - d.z * s, d.y * s + d.z * c); }
vec3 ry(vec3 d, float a) { float c = cos(a); float s = sin(a); return vec3(d.x * c + d.z * s, d.y, -d.x * s + d.z * c); }
vec3 rz(vec3 d, float a) { float c = cos(a); float s = sin(a); return vec3(d.x * c - d.y * s, d.x * s + d.y * c, d.z); }
float turn(float a, float b, float k) { return a + (mod(b - a + 3.1415926, 6.2831853) - 3.1415926) * k; }

// a job's pose. arms: (right forward, left forward, right out, left out); body: (lean, nod, head turn, twist)
void work(int st, float t, inout vec4 arms, inout vec4 body, inout float lift) {
	if (st == 0) {  // scrub, knead, wash
		float k = sin(t * 6.0);
		body = vec4(0.35 + 0.05 * k, 0.35, 0.0, 0.0);
		arms = vec4(1.1 + 0.25 * k, 1.1 - 0.25 * k, -0.25, -0.25);
	} else if (st == 1) {  // chop, dig, fork hay, strike
		float u = fract(t * 0.45);
		float up = smoothstep(0.0, 0.62, u) * (1.0 - smoothstep(0.7, 0.78, u));
		arms = vec4(0.3 + 2.4 * up, 0.25 + 2.0 * up, 0.05, 0.05);
		body = vec4(0.45 - 0.45 * up, 0.2, 0.0, 0.0);
	} else if (st == 2) {  // reach up: dust, pick fruit, hang washing
		arms = vec4(2.6 + 0.25 * sin(t * 7.0), 0.5 + 0.3 * sin(t * 1.3), 0.2 * sin(t * 3.5), 0.1);
		body = vec4(-0.08, -0.4, 0.0, 0.15 * sin(t * 1.2));
		lift = 0.03;
	} else if (st == 3) {  // stir, serve, pour
		arms = vec4(1.0 + 0.15 * sin(t * 5.0), 0.9, 0.15 * cos(t * 5.0), -0.1);
		body = vec4(0.12, 0.3, 0.0, 0.0);
	} else if (st == 4) {  // bend down: plant, pick up, peck
		float k = sin(t * 0.9);
		body = vec4(0.55 + 0.35 * k, 0.25, 0.0, 0.0);
		arms = vec4(1.2 + 0.3 * sin(t * 3.0), 0.7, 0.0, 0.0);
	} else if (st == 5) {  // sweep
		float k = sin(t * 2.2);
		arms = vec4(0.9, 0.6, 0.2 * k, -0.1);
		body = vec4(0.18, 0.2, 0.0, 0.45 * k);
	} else if (st == 6) {  // write
		float look = smoothstep(0.9, 1.0, sin(t * 0.4));
		arms = vec4(1.0 + 0.05 * sin(t * 12.0), 0.85, 0.08 * sin(t * 2.0), -0.1);
		body = vec4(0.25 * (1.0 - look), 0.45 - 0.6 * look, 0.0, 0.0);
	} else if (st == 7) {  // look at something: hands behind the back
		arms = vec4(-0.45, -0.45, -0.25, -0.25);
		body = vec4(-0.04, -0.25 + 0.12 * sin(t * 0.5), 0.3 * sin(t * 0.35), 0.0);
	} else if (st == 8) {  // aim a bow
		float u = fract(t * 0.35);
		float draw = smoothstep(0.1, 0.5, u) * (1.0 - step(0.85, u));
		arms = vec4(1.5 - 0.5 * draw, 1.57, -0.2 * draw, 0.25);
		body = vec4(0.0, 0.0, 0.0, 0.5);
	} else if (st == 9) {  // call out, wave people over
		float k = sin(t * 6.0);
		arms = vec4(2.0 + 0.45 * k, 0.3, 0.45, 0.0);
		body = vec4(0.0, -0.1 + 0.08 * sin(t * 3.0), 0.4 * sin(t * 0.6), 0.0);
	} else if (st == 10) {  // graze
		body = vec4(0.0, 1.55 + 0.12 * sin(t * 0.8), 0.2 * sin(t * 0.3), 0.0);
	} else if (st == 11) {  // stand about, look round
		float g = smoothstep(0.8, 1.0, sin(t * 0.3)) - smoothstep(0.8, 1.0, sin(t * 0.3 + 3.1));
		body = vec4(0.0, 0.15 * sin(t * 0.5), 0.6 * g, 0.0);
	} else if (st == 12) {  // clip a hedge
		float k = sin(t * 7.0);
		arms = vec4(1.35, 1.35, 0.25 + 0.2 * k, 0.25 + 0.2 * k);
		body = vec4(0.08, 0.1, 0.0, 0.3 * sin(t * 0.5));
	} else if (st == 14) {  // drink
		float u = fract(t * 0.25);
		float sip = smoothstep(0.0, 0.1, u) * (1.0 - smoothstep(0.3, 0.4, u));
		arms = vec4(0.6 + 1.6 * sip, 0.25, -0.3 * sip, 0.0);
		body = vec4(0.0, -0.35 * sip, 0.0, 0.0);
	} else if (st == 15) {  // play, juggle, cheer
		arms = vec4(1.3 + 0.6 * sin(t * 8.0), 1.3 + 0.6 * sin(t * 8.0 + 3.1), 0.2, 0.2);
		body = vec4(0.0, -0.3, 0.2 * sin(t * 2.0), 0.0);
		lift = abs(sin(t * 4.0)) * 0.12;
	}
}

void vertex() {
	vec4 c = INSTANCE_CUSTOM;
	int code = int(c.y + 0.5);
	int m = code % 16;
	code /= 16;
	int accent = code % 8;
	code /= 8;
	int bits = code % 16;
	code /= 16;
	int fur = code % 5;
	bool carrier = code >= 5;
	int role = int(COLOR.a * 31.0 + 0.5);
	int slot = (role >= 8 && role < 24) ? (role - 8) % 4 : -1;
	int att = (role >= 8 && role < 24) ? (role - 8) / 4 : -1;
	float spd = mod(c.w, 10.0);
	int form = int(c.w / 10.0);
	float scl = length(MODEL_MATRIX[0].xyz);
	float t = TIME * spd + c.x * 6.2831853;
	vec3 off = vec3(0.0);
	float yaw = 0.0;
	vec4 arms = vec4(0.12, 0.12, 0.04, 0.04);
	vec4 body = vec4(0.0);
	float lift = 0.0;
	float walk = -1.0;  // the step's phase while walking
	float stride = 0.45;
	float legs = 0.0;  // both legs forward: sitting
	bool carrying = true;
	vec3 v = VERTEX;
	if (m == 0) {  // chat
		yaw = sin(t * 0.6) * 0.35;
		lift = max(sin(t * 2.3), 0.0) * 0.04;
		float g = smoothstep(0.55, 0.95, sin(t * 0.7 + c.x * 9.0));
		arms = vec4(0.2 + g * (0.9 + 0.35 * sin(t * 5.0)), 0.15 + 0.3 * smoothstep(0.7, 1.0, sin(t * 0.43 + 2.0)), 0.15 * g, 0.05);
		body = vec4(0.0, sin(t * 3.1) * 0.06 * (0.5 + g), sin(t * 0.37) * 0.3, 0.0);
	} else if (m == 1) {  // waltz
		off.x = cos(t) * c.z;
		off.z = sin(t) * c.z;
		yaw = 1.5707963 - t;
		arms = vec4(1.2, 1.0, 0.5, 0.3);
		walk = t * 3.0;
		stride = 0.25;
	} else if (m == 2 || m == 6) {  // stroll, march
		float L = max(c.z, 0.5);
		float s = TIME * spd + c.x * 2.0 * L;
		float u = fract(s / (2.0 * L));
		off.x = L * (0.5 - abs(2.0 * u - 1.0));
		yaw = u < 0.5 ? -1.5707963 : 1.5707963;
		walk = s * (m == 2 ? 5.0 : 6.5);
		stride = m == 2 ? 0.45 : 0.6;
		carrying = u < 0.5;
	} else if (m == 3) {  // hop
		lift = abs(sin(t * 2.0)) * 0.25;
		yaw = sin(t * 0.5) * 0.4;
		arms = vec4(1.6 + 0.8 * sin(t * 4.0), 1.6 + 0.8 * sin(t * 4.0 + 1.5), 0.3, 0.3);
	} else if (m == 4) {  // fly
		off.x = cos(t) * c.z;
		off.z = sin(t) * c.z;
		off.y = sin(t * 0.7) * 1.2;
		yaw = 3.1415926 - t;
		float ax = abs(v.x);
		if (ax > 0.08) {
			v.y += sin(TIME * 18.0 + c.x * 30.0) * (ax - 0.08) * 0.9;
		}
	} else if (m == 5) {  // still: statues don't move; sentries glance about
		arms = vec4(0.0);
		work(11, t, arms, body, lift);
		body.y *= 0.3;
	} else if (m == 7) {
		work(int(c.z + 0.5), t, arms, body, lift);
	} else if (m == 8) {  // sit
		legs = 1.45;
		int st = int(c.z + 0.5);
		if (st == 0) {
			float g = smoothstep(0.55, 0.95, sin(t * 0.7 + c.x * 9.0));
			arms = vec4(0.5 + g * (0.7 + 0.3 * sin(t * 5.0)), 0.5, 0.1 * g, 0.0);
			body = vec4(0.05, sin(t * 3.1) * 0.06, sin(t * 0.37) * 0.35, 0.0);
		} else if (st == 1) {
			arms = vec4(0.95, 0.95, -0.15, -0.15);
			body = vec4(0.1, 0.4 + 0.05 * sin(t * 0.3), 0.0, 0.0);
		} else if (st == 5) {
			arms = vec4(0.4, 0.4, 0.0, 0.0);
			body = vec4(0.05, 0.55 + 0.06 * sin(t * 0.8), 0.0, 0.0);
		} else {
			work(st == 2 ? 14 : (st == 3 ? 6 : 3), t, arms, body, lift);
		}
	} else if (m == 9) {  // wander round the spot, stopping now and then
		float R = max(mod(c.z, 100.0), 1.0);
		int st = int(c.z / 100.0);
		float q = TIME * spd / (0.6 * R) + c.x * 40.0;
		float w = q - 0.92 * sin(q);
		float moving = 1.0 - 0.92 * cos(q);
		vec2 p = R * vec2(sin(0.71 * w + c.x * 7.0), sin(0.53 * w + c.x * 13.0));
		vec2 d = vec2(0.71 * cos(0.71 * w + c.x * 7.0), 0.53 * cos(0.53 * w + c.x * 13.0));
		off = vec3(p.x, 0.0, p.y) / scl;
		yaw = atan(-d.x, -d.y);
		float stop = 1.0 - smoothstep(0.3, 0.7, moving);
		vec4 a2 = arms;
		vec4 b2 = body;
		float l2 = 0.0;
		work(st, t, a2, b2, l2);
		arms = mix(arms, a2, stop);
		body = mix(body, b2, stop);
		lift = l2 * stop;
		if (stop < 0.9) {
			walk = w * R * 0.6 * 5.0;
		}
	} else if (m == 10) {  // a route
		int row = int(c.z + 0.5);
		vec4 h = texelFetch(paths, ivec2(0, row), 0);
		int n = int(h.x + 0.5);
		float T = max(h.y, 0.1);
		float s = mod(TIME + c.x * T, T);
		int lo = 0;
		int hi = n - 2;
		for (int k = 0; k < 5; k++) {
			int mid = (lo + hi + 1) / 2;
			if (texelFetch(paths, ivec2(1 + 2 * mid, row), 0).z <= s) {
				lo = mid;
			} else {
				hi = mid - 1;
			}
			lo = min(lo, hi);
		}
		vec4 P = texelFetch(paths, ivec2(1 + 2 * lo, row), 0);
		vec4 PX = texelFetch(paths, ivec2(2 + 2 * lo, row), 0);
		vec4 Q = texelFetch(paths, ivec2(3 + 2 * lo, row), 0);
		vec4 QX = texelFetch(paths, ivec2(4 + 2 * lo, row), 0);
		vec2 pos;
		carrying = PX.z > 0.5;
		if (s < P.w) {  // at a stop, working
			pos = P.xy;
			yaw = PX.x;
			int st = int(PX.y + 0.5);
			if (form >= 6) {
				st = 11;  // the dog just waits
			} else if (form >= 3 && st != 11) {
				st = 7;  // guests on a tour look at what they're shown
			}
			vec4 a2 = arms;
			vec4 b2 = body;
			float l2 = 0.0;
			work(st, t, a2, b2, l2);
			float k = smoothstep(P.z, P.z + 0.5, s) * (1.0 - smoothstep(P.w - 0.5, P.w, s));
			arms = mix(arms, a2, k);
			body = mix(body, b2, k);
			lift = l2 * k;
		} else {
			vec2 d = Q.xy - P.xy;
			float L = max(length(d), 0.001);
			float f = clamp((s - P.w) / max(Q.z - P.w, 0.001), 0.0, 1.0);
			pos = P.xy + d * f;
			float dist = f * L;
			float sy = atan(-d.x, -d.y);
			yaw = turn(PX.x, sy, smoothstep(0.0, min(0.6, L * 0.5), dist));
			yaw = turn(yaw, QX.x, smoothstep(L - min(0.6, L * 0.5), L, dist));
			walk = s * 6.0;
		}
		vec2 fo = FORM[clamp(form, 0, 8)];
		vec2 fwd = vec2(-sin(yaw), -cos(yaw));
		vec2 right = vec2(cos(yaw), -sin(yaw));
		pos += right * fo.x - fwd * fo.y;
		off = vec3(pos.x - MODEL_MATRIX[3].x, 0.0, pos.y - MODEL_MATRIX[3].z) / scl;
	}
	if (carrier && carrying && (walk >= 0.0 || m == 0 || m == 5)) {
		arms = vec4(1.25, 1.25, -0.12, -0.12);
	} else if (walk >= 0.0) {
		float k = m == 6 ? 0.6 : 0.42;
		arms.x += -k * sin(walk);
		arms.y += k * sin(walk);
	}
	float lr = 0.0;
	float ll = 0.0;
	if (walk >= 0.0) {
		lr = stride * sin(walk);
		ll = -lr;
		lift += abs(cos(walk)) * (m == 6 ? 0.09 : 0.05);
	}
	vec3 nr = NORMAL;
	bool shown = (slot < 0 || ((bits >> slot) & 1) == 1) && (role != 5 || (carrier && carrying));
	if (!shown) {
		v = vec3(0.0);
	} else {
		if (role == 3 || role == 4) {
			vec3 pv = vec3(role == 3 ? 0.08 : -0.08, 0.44, 0.0);
			float a = (role == 3 ? lr : ll) + legs;
			v = pv + rx(v - pv, a);
			nr = rx(nr, a);
		}
		if (role == 6 && legs > 0.5) {
			float y0 = v.y;
			v.y = 0.32 + y0 * 0.3;
			v.z -= (0.62 - y0) * 0.35;
		}
		if (role == 1 || att == 2) {
			vec3 pv = vec3(0.22, 0.92, 0.0);
			v = pv + rz(rx(v - pv, arms.x), arms.z);
			nr = rz(rx(nr, arms.x), arms.z);
		} else if (role == 2 || att == 3) {
			vec3 pv = vec3(-0.22, 0.92, 0.0);
			v = pv + rz(rx(v - pv, arms.y), -arms.w);
			nr = rz(rx(nr, arms.y), -arms.w);
		} else if (role == 7 || att == 1) {
			vec3 pv = vec3(0.0, 0.98, 0.0);
			v = pv + ry(rx(v - pv, -body.y), body.z);
			nr = ry(rx(nr, -body.y), body.z);
		} else if (role == 24) {
			vec3 pv = vec3(0.0, 0.7, 0.55);
			float a = sin(t * 7.0) * 0.5;
			v = pv + ry(v - pv, a);
			nr = ry(nr, a);
		}
		if (role != 3 && role != 4 && role != 6) {
			vec3 pv = vec3(0.0, 0.45, 0.0);
			v = pv + rx(v - pv, -body.x);
			nr = rx(nr, -body.x);
		}
	}
	yaw += body.w;
	VERTEX = ry(v, yaw) + off + vec3(0.0, lift, 0.0);
	NORMAL = ry(nr, yaw);
	vec3 base = COLOR.rgb;  // the dress: the mesh's shade times the instance's colour
	if (UV2.y > 2.5) {
		base = ACCENTS[accent] * UV.x;  // trim: ribbons, sashes, hat bands
	} else if (UV2.y > 1.5) {
		base = FURS[fur] * UV.x;
	} else if (UV2.y > 0.5) {
		base = vec3(UV.x, UV.y, UV2.x);  // a fixed colour (eyes, hats, trays)
	}
	tint = pow(base, vec3(2.2));
}

void fragment() {
	ALBEDO = tint;
	ROUGHNESS = 0.85;
	EMISSION = tint * glow;
}
"""

const SMOKE_SHADER := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back, shadows_disabled;
varying float fade;

void vertex() {
	vec4 c = INSTANCE_CUSTOM;
	float u = fract(TIME * c.w + c.x);
	VERTEX *= 0.5 + u * 2.2;
	VERTEX += vec3(u * 2.5, u * 10.0, u * 0.8);
	fade = (1.0 - u) * smoothstep(0.0, 0.12, u);
}

void fragment() {
	ALBEDO = vec3(0.78, 0.77, 0.75);
	ALPHA = fade * 0.42;
}
"""

const FURS := [Color(0.62, 0.47, 0.33), Color(0.8, 0.68, 0.5), Color(0.82, 0.8, 0.76), Color(0.52, 0.53, 0.57), Color(0.45, 0.34, 0.25)]
const GOWNS := [Color(0.88, 0.42, 0.58), Color(0.22, 0.62, 0.62), Color(0.92, 0.74, 0.3), Color(0.62, 0.48, 0.82), Color(0.22, 0.56, 0.36), Color(0.78, 0.2, 0.24), Color(0.52, 0.72, 0.96)]
const SUITS := [Color(0.16, 0.18, 0.26), Color(0.42, 0.14, 0.2), Color(0.18, 0.36, 0.26), Color(0.5, 0.42, 0.62), Color(0.9, 0.88, 0.82)]
const WHITE := Color(0.96, 0.95, 0.92)
const BLACK := Color(0.1, 0.1, 0.12)
const GOLD := Color(1.0, 0.8, 0.32)
const STONE := Color(0.72, 0.71, 0.68)

var ch  # Chapter 5
var rng := RandomNumberGenerator.new()
var groups := {}  # "f|look|palette" -> {"f", "look", "pal", "xf": [], "cd": []}
var bit_groups := {}  # static coloured bits: "f|kind|glow" -> {...}
var hall_folk: Array = []  # the ball guests: they leave when the standoff starts
var bit_cell := ""  # splits big batches of bits into pieces, so far ones get culled
var tag := ""  # "ball" while placing the ball guests
var smoke: Array = []
var all_mmis: Array = []  # every crowd and bits batch (the cutaway pictures lift their draw range)
var _meshes := {}
var _folk_mat: ShaderMaterial
var _smoke_mat: ShaderMaterial
var _glass: StandardMaterial3D


func _init(chapter) -> void:
	ch = chapter
	rng.seed = 5150


func build() -> void:
	defer_walks = OS.get_environment("SOFO_NOFILL") == ""
	_lawns()
	_hall()
	_kitchen()
	_study()
	_gallery()
	_courtyard()
	_grounds()
	_bailey()
	_road()
	_roofs()
	_cellars()
	if OS.get_environment("SOFO_NOFILL") == "":
		fill = preload("res://scripts/palace_fill.gd").new(self)
		fill.build()
	_flush()


## Another chapter's clutter: Chapter 5's furniture, stores and gardens in the given areas
## (see PalaceFill.build_areas), drawn as the same cheap MultiMeshes.
func build_fill(areas: Array, lanes := [], clear := []) -> void:
	if OS.get_environment("SOFO_NOFILL") != "":
		return
	preload("res://scripts/palace_fill.gd").new(self).build_areas(areas, lanes, clear)
	_flush()


## The palace's glass: the wing and gallery roofs are skylights, so the roof team runs over
## the life below.
func glass() -> StandardMaterial3D:
	if _glass == null:
		_glass = StandardMaterial3D.new()
		_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_glass.albedo_color = Color(0.62, 0.82, 0.9, 0.22)
		_glass.metallic = 0.4
		_glass.roughness = 0.05
		_glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _glass


# ---------- folk ----------

## Which costume bits each look can wear: choice groups of [slot, weight] (slot -1 = none).
## Every instance picks one from each group, so no two people in a crowd look the same.
const LOOK_SLOTS := {
	"gown": [[[0, 1.0], [1, 1.2], [-1, 1.0]], [[2, 1.0], [3, 0.7], [-1, 1.2]]],
	"suit": [[[0, 1.0], [1, 0.8], [-1, 0.8]], [[2, 0.8], [3, 0.8], [-1, 1.0]]],
	"musician": [[[0, 1.2], [1, 1.0], [2, 0.7]], [[3, 1.0], [-1, 1.0]]],
	"waiter": [[[0, 1.0], [-1, 1.0]]],
	"cook": [[[0, 1.4], [1, 1.0]], [[2, 1.0], [3, 0.8], [-1, 0.8]]],
	"maid": [[[0, 1.2], [1, 1.0]], [[2, 1.0], [3, 0.8], [-1, 0.6]]],
	"gardener": [[[0, 1.3], [1, 1.0], [-1, 0.4]], [[2, 1.0], [3, 0.6], [-1, 0.4]]],
	"footman": [[[0, 0.6], [-1, 1.0]], [[1, 0.5], [-1, 1.0]]],
	"porter": [[[0, 1.0], [1, 0.8], [-1, 0.6]], [[2, 0.5], [-1, 1.0]]],
	"soldier": [[[0, 1.0], [-1, 0.7]], [[1, 1.4], [3, 1.0]], [[2, 0.7], [-1, 1.0]]],
	"towns": [[[0, 1.0], [1, 1.0], [-1, 0.6]], [[2, 1.0], [3, 0.6], [-1, 0.8]]],
	"towna": [[[0, 1.0], [1, 1.0], [-1, 0.5]], [[2, 1.0], [3, 0.6], [-1, 0.8]]],
	"kid": [[[0, 1.0], [1, 1.0], [-1, 0.5]], [[2, 0.8], [3, 0.8], [-1, 0.8]]],
	"scribe": [[[0, 1.0], [1, 0.8], [-1, 0.6]]],
	"groom": [[[0, 1.0], [-1, 0.6]], [[2, 1.0], [-1, 0.6]], [[3, 0.6], [-1, 1.0]]],
	"jester": [[[0, 1.0], [-1, 0.5]]],
	"sweep": [],
}
## Looks that are people (and so walk real routes, not lines).
const PEOPLE := ["gown", "suit", "waiter", "cook", "maid", "gardener", "footman", "porter", "soldier", "towns", "towna", "kid", "scribe", "groom", "jester", "musician"]
## Looks that carry something on an errand.
const CARRIERS := ["waiter", "cook", "maid", "gardener", "footman", "porter", "towns", "towna", "scribe", "groom"]

var paths: Array = []  # route rows: each an Array of [x, z, arrive, depart, face, job, carry]
var pending_walks: Array = []  # walkers waiting for the filler's route-finding
var defer_walks := false
var fill  # Chapter 5's PalaceFill, kept for its sites (the prop pictures look them up)


func _pick_bits(look: String) -> int:
	var bits := 0
	for grp in LOOK_SLOTS.get(look, []):
		var total := 0.0
		for o in grp:
			total += o[1]
		var r := rng.randf() * total
		for o in grp:
			r -= o[1]
			if r <= 0.0:
				if o[0] >= 0:
					bits |= 1 << int(o[0])
				break
	return bits


## One person (or bird, or cart): goes in the MultiMesh for its area, look and palette.
## bits picks its costume pieces (-1: at random), carry: whether it carries something about.
func folk(f: String, look: String, p: Vector3, yaw: float, mode: int, size := 0.0, spd := 1.0, phase := -1.0, pal := -1, scl := -1.0, bits := -1, carry := false, form := 0, radius := 0.0) -> void:
	var col := _dress(look, pal)
	if phase < 0.0:
		phase = rng.randf()
	if scl < 0.0:
		scl = rng.randf_range(0.9, 1.12)
	if bits < 0:
		bits = _pick_bits(look)
	var code := mode + 16 * (rng.randi() % 8 + 8 * (bits + 16 * (rng.randi() % 5 + 5 * int(carry))))
	var cell := "%d_%d" % [floori(p.x / 120.0), floori(p.z / 120.0)]
	var key := "%s|%s|%s|%s|%s" % [f, look, tag, cell, "r" if radius > 0.0 else ""]
	if not groups.has(key):
		groups[key] = {"f": f, "look": look, "xf": [], "cd": [], "col": [], "tag": tag, "margin": 24.0}
	groups[key]["xf"].append(Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * scl), p))
	groups[key]["cd"].append(Color(phase, float(code), size, spd + 10.0 * form))
	groups[key]["margin"] = maxf(groups[key]["margin"], radius + 4.0)
	col.a = 1.0
	groups[key]["col"].append(col)


## A path for route walkers: stops are [Vector2 position, pause seconds, job, carry from here,
## face yaw (NAN: along the path)]. It loops back to the first stop. Returns its row.
func add_path(stops: Array, spd: float) -> int:
	var pts: Array = []
	for s in stops:
		pts.append(s.duplicate())
	if pts.size() < 2:
		return -1
	var first: Array = pts[0]
	pts.append([first[0], 0.0, first[2], first[3], first[4]])
	if pts.size() > 32:
		return -1
	var n := pts.size()
	var row: Array = []
	var t := 0.0
	for i in n:
		var s: Array = pts[i]
		var pos: Vector2 = s[0]
		if i > 0:
			t += (pos - (pts[i - 1][0] as Vector2)).length() / spd
		var arrive := t
		var pause: float = s[1] if i < n - 1 else 0.0
		t += pause
		var face: float = s[4]
		if is_nan(face):
			var prev: Vector2 = pts[i - 1][0] if i > 0 else pts[n - 2][0]
			var next: Vector2 = pts[i + 1][0] if i < n - 1 else pts[1][0]
			var din := (pos - prev).normalized()
			var dout := (next - pos).normalized()
			var d := din + dout
			if d.length() < 0.1:
				d = dout if dout.length() > 0.1 else Vector2(0, -1)
			face = atan2(-d.x, -d.y)
		row.append([pos.x, pos.y, arrive, t, face, float(s[2]), 1.0 if s[3] else 0.0])
	row[n - 1][4] = row[0][4]
	paths.append(row)
	return paths.size() - 1


## Someone walking a path row (form: where they keep in a group walking it together).
func on_path(f: String, look: String, row: int, y: float, phase := -1.0, pal := -1, scl := -1.0, carry := false, form := 0, bits := -1) -> void:
	if row < 0:
		return
	var pts: Array = paths[row]
	var c := Vector2.ZERO
	for q in pts:
		c += Vector2(q[0], q[1])
	c /= pts.size()
	var r := 0.0
	for q in pts:
		r = maxf(r, Vector2(q[0], q[1]).distance_to(c))
	folk(f, look, Vector3(c.x, y, c.y), 0.0, ROUTE, float(row), rng.randf_range(0.85, 1.2), phase, pal, scl, bits, carry, form, r + 3.0)


## A ring of people chatting, facing the middle.
func cluster(f: String, looks: Array, c: Vector3, n: int, r := 1.3) -> void:
	var a0 := rng.randf() * TAU
	for i in n:
		var a := a0 + TAU * i / float(n) + rng.randf_range(-0.2, 0.2)
		var rr := r * rng.randf_range(0.85, 1.15)
		var p := c + Vector3(cos(a), 0, sin(a)) * rr
		var look: String = looks[rng.randi() % looks.size()]
		if look in ["gown", "suit"] and rng.randf() < 0.25:
			folk(f, look, p, _yaw_to(c - p), WORK, DRINK, rng.randf_range(0.7, 1.3), -1.0, -1, -1.0, 8 if look == "suit" else -1)
		else:
			folk(f, look, p, _yaw_to(c - p), CHAT, 0.0, rng.randf_range(0.7, 1.3))


## Someone walking up and down a line through p (yaw turns the line). In Chapter 5 the filler
## turns these into routes round the furniture, with stops along the way.
func walker(f: String, looks: Array, p: Vector3, yaw: float, length: float, spd := 1.1, mode := STROLL) -> void:
	var look: String = looks[rng.randi() % looks.size()]
	if defer_walks and mode == STROLL and look in PEOPLE:
		pending_walks.append({"f": f, "look": look, "p": p, "yaw": yaw, "len": length, "spd": spd, "tag": tag})
		return
	folk(f, look, p, yaw, mode, length, spd * rng.randf_range(0.85, 1.15))


func _yaw_to(d: Vector3) -> float:
	return atan2(-d.x, -d.z)


## A random spot in a rectangle that isn't too close to any of the points to avoid.
func _free_spot(x0: float, x1: float, z0: float, z1: float, avoid: Array, gap: float, y := 0.0) -> Vector3:
	for k in 30:
		var p := Vector3(rng.randf_range(x0, x1), y, rng.randf_range(z0, z1))
		var ok := true
		for a in avoid:
			var av: Vector3 = a
			if Vector2(p.x - av.x, p.z - av.z).length() < gap + (av.y if av.y > 0.0 else 0.0):
				ok = false
				break
		if ok:
			return p
	return Vector3(rng.randf_range(x0, x1), y, rng.randf_range(z0, z1))


## A walking line that stays inside a rectangle.
func _walk_in(f: String, looks: Array, x0: float, x1: float, z0: float, z1: float, n: int, lmin: float, lmax: float, y := 0.0, spd := 1.1, axis := -1.0) -> void:
	for i in n:
		var L := rng.randf_range(lmin, lmax)
		var yaw := axis if axis >= -0.5 else rng.randf() * TAU
		if axis >= -0.5 and rng.randf() < 0.5:
			yaw += PI
		var dx := Vector3(cos(yaw), 0, -sin(yaw)) * L * 0.5  # local X after the yaw
		var lo := Vector2(x0 + absf(dx.x), z0 + absf(dx.z))
		var hi := Vector2(x1 - absf(dx.x), z1 - absf(dx.z))
		if lo.x > hi.x or lo.y > hi.y:
			continue
		walker(f, looks, Vector3(rng.randf_range(lo.x, hi.x), y, rng.randf_range(lo.y, hi.y)), yaw, L, spd)


## The colour of someone's clothes (pal picks one, -1 at random).
func _dress(look: String, pal: int) -> Color:
	var pick := func(list: Array) -> Color: return list[pal % list.size()] if pal >= 0 else list[rng.randi() % list.size()]
	match look:
		"gown":
			return pick.call(GOWNS)
		"suit", "musician":
			return pick.call(SUITS)
		"waiter", "sweep":
			return BLACK
		"maid":
			return pick.call([Color(0.15, 0.15, 0.25), Color(0.3, 0.3, 0.35), Color(0.35, 0.2, 0.3)])
		"gardener":
			return pick.call([Color(0.3, 0.45, 0.25), Color(0.45, 0.4, 0.25), Color(0.25, 0.35, 0.3)])
		"footman":
			return pick.call([Color(0.6, 0.1, 0.15), Color(0.15, 0.3, 0.55)])
		"cook":
			return WHITE
		"porter":
			return pick.call([Color(0.55, 0.42, 0.28), Color(0.4, 0.45, 0.3), Color(0.5, 0.35, 0.3)])
		"soldier":
			return pick.call([Color(0.22, 0.4, 0.28), Color(0.3, 0.32, 0.36)])
		"statue":
			return STONE
		"bird":
			return pick.call([Color(0.58, 0.6, 0.66), Color(0.85, 0.84, 0.82), Color(0.45, 0.42, 0.42)])
		"cart":
			return Color(0.42, 0.3, 0.2)
		"towns", "kid":
			return pick.call([Color(0.55, 0.4, 0.25), Color(0.35, 0.45, 0.6), Color(0.6, 0.3, 0.25), Color(0.4, 0.5, 0.3), Color(0.7, 0.62, 0.45), Color(0.45, 0.35, 0.5)])
		"towna":
			return pick.call([Color(0.7, 0.45, 0.3), Color(0.4, 0.5, 0.65), Color(0.65, 0.35, 0.4), Color(0.5, 0.6, 0.4), Color(0.8, 0.72, 0.55)])
		"scribe":
			return pick.call([Color(0.2, 0.2, 0.3), Color(0.35, 0.15, 0.2), Color(0.25, 0.3, 0.22)])
		"groom":
			return pick.call([Color(0.45, 0.3, 0.2), Color(0.3, 0.32, 0.25), Color(0.5, 0.42, 0.3)])
		"jester":
			return pick.call([Color(0.85, 0.2, 0.25), Color(0.25, 0.35, 0.85), Color(0.2, 0.6, 0.3)])
		"hen":
			return pick.call([Color(0.97, 0.95, 0.9), Color(0.7, 0.42, 0.22), Color(0.25, 0.22, 0.2), Color(0.85, 0.65, 0.35)])
		"dog":
			return pick.call([Color(0.75, 0.55, 0.3), Color(0.25, 0.2, 0.18), Color(0.92, 0.9, 0.85), Color(0.55, 0.35, 0.2), Color(0.85, 0.72, 0.45)])
		"horse":
			return pick.call([Color(0.45, 0.28, 0.16), Color(0.6, 0.35, 0.18), Color(0.75, 0.74, 0.72), Color(0.18, 0.15, 0.14), Color(0.92, 0.9, 0.86)])
		"cat":
			return pick.call([Color(0.9, 0.6, 0.3), Color(0.25, 0.24, 0.25), Color(0.85, 0.84, 0.8), Color(0.55, 0.55, 0.58)])
	return WHITE


func _flush() -> void:
	_folk_mat = ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = FOLK_SHADER
	_folk_mat.shader = sh
	_folk_mat.set_shader_parameter("paths", _path_texture())
	for key in groups:
		var g: Dictionary = groups[key]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.use_colors = true
		mm.mesh = _look_mesh(g["look"])
		mm.instance_count = g["xf"].size()
		for i in mm.instance_count:
			mm.set_instance_transform(i, g["xf"][i])
			mm.set_instance_custom_data(i, g["cd"][i])
			mm.set_instance_color(i, g["col"][i])
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = _folk_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.extra_cull_margin = g["margin"]  # they walk out of their resting box
		mi.visibility_range_end = 170.0 if g["look"] == "bird" else (85.0 if g["f"] in ["hall", "cellars"] else 120.0)
		mi.set_meta("keep", true)
		ch.floors[g["f"]].add_child(mi)
		mi.global_transform = Transform3D.IDENTITY
		all_mmis.append(mi)
		if g["tag"] == "ball":
			hall_folk.append(mi)
	for key in bit_groups:
		var b: Dictionary = bit_groups[key]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = b["mesh"]
		mm.instance_count = b["xf"].size()
		for i in mm.instance_count:
			mm.set_instance_transform(i, b["xf"][i])
			mm.set_instance_color(i, b["col"][i])
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = _bits_mat(b["glow"])
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = 130.0 if b["f"] in ["hall", "cellars"] else (140.0 if b["cell"] != "" else 220.0)
		if b["cell"].begins_with("facade"):
			mi.visibility_range_end = 320.0  # the palace's face, seen from across the grounds
		mi.set_meta("keep", true)
		ch.floors[b["f"]].add_child(mi)
		mi.global_transform = Transform3D.IDENTITY
		all_mmis.append(mi)
	for key in model_groups:
		var g: Dictionary = model_groups[key]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = _model_mesh(g["name"])
		mm.instance_count = g["xf"].size()
		for i in mm.instance_count:
			mm.set_instance_transform(i, g["xf"][i])
			mm.set_instance_color(i, g["col"][i])
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = _model_material()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var far := 130.0 if g["f"] in ["hall", "cellars"] else 140.0
		if g["cell"].begins_with("facade"):
			far = 320.0  # windows and door frames: the palace's face, seen from across the grounds
		mi.visibility_range_end = 400.0 if g["name"] == "Roof_Tower_RoundTiles" else minf(far, MODEL_NEAR.get(g["name"], far))
		mi.set_meta("model", g["name"])
		mi.set_meta("keep", true)
		ch.floors[g["f"]].add_child(mi)
		mi.global_transform = Transform3D.IDENTITY
		all_mmis.append(mi)
	for key in bake_groups:
		var g: Dictionary = bake_groups[key]
		if g["items"].is_empty():
			continue
		var st := SurfaceTool.new()
		var cols := PackedColorArray()
		for it in g["items"]:
			var m: Mesh = _model_mesh(it[0])
			st.append_from(m, 0, it[1])
			var c := PackedColorArray()
			c.resize(m.surface_get_array_len(0))
			c.fill(it[2])  # the instance's tint (the facade pieces' own vertex colours are plain white)
			cols.append_array(c)
		var arrays := st.commit_to_arrays()
		if (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() != cols.size():
			push_warning("facade bake: vertex count changed, tints dropped")
		else:
			arrays[Mesh.ARRAY_COLOR] = cols
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var mi := MeshInstance3D.new()
		mi.mesh = am
		mi.material_override = _model_material()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = 220.0
		mi.set_meta("keep", true)
		ch.floors[g["f"]].add_child(mi)
		mi.global_transform = Transform3D.IDENTITY
		all_mmis.append(mi)
	if not smoke.is_empty():
		_smoke_mat = ShaderMaterial.new()
		var s2 := Shader.new()
		s2.code = SMOKE_SHADER
		_smoke_mat.shader = s2
		var puff := SphereMesh.new()
		puff.radius = 0.7
		puff.height = 1.4
		puff.radial_segments = 8
		puff.rings = 4
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = puff
		mm.instance_count = smoke.size() * 4
		for i in smoke.size():
			var sp := rng.randf_range(0.12, 0.2)
			for k in 4:
				mm.set_instance_transform(i * 4 + k, Transform3D(Basis(), smoke[i]))
				mm.set_instance_custom_data(i * 4 + k, Color(k * 0.25 + rng.randf() * 0.05, 0, 0, sp))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = _smoke_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.extra_cull_margin = 16.0
		mi.set_meta("keep", true)
		ch.floors["roofs"].add_child(mi)
		mi.global_transform = Transform3D.IDENTITY


## Every route row as texels: column 0 (points, loop time), then two per point:
## (x, z, arrive, depart) and (face, job, carry, 0).
func _path_texture() -> ImageTexture:
	var h := maxi(paths.size(), 1)
	var img := Image.create(65, h, false, Image.FORMAT_RGBAF)
	for r in paths.size():
		var row: Array = paths[r]
		img.set_pixel(0, r, Color(row.size(), row[row.size() - 1][2], 0, 0))
		for i in row.size():
			var q: Array = row[i]
			img.set_pixel(1 + 2 * i, r, Color(q[0], q[1], q[2], q[3]))
			img.set_pixel(2 + 2 * i, r, Color(q[4], q[5], q[6], 0))
	return ImageTexture.create_from_image(img)


# ---------- the looks ----------

## A part's colour: a Color is fixed; DRESS(shade) takes the instance's colour; FUR(shade) the
## instance's fur.
func DRESS(shade := 1.0) -> Vector2:
	return Vector2(1, shade)


func FUR(shade := 1.0) -> Vector2:
	return Vector2(2, shade)


## The instance's trim colour (ribbons, sashes, hat bands, aprons).
func ACC(shade := 1.0) -> Vector2:
	return Vector2(3, shade)


const WICKER := Color(0.72, 0.55, 0.32)
const WOOD := Color(0.45, 0.32, 0.2)
const STEEL := Color(0.75, 0.77, 0.8)
const SACK := Color(0.8, 0.72, 0.52)


## One part of a look: a mesh at a spot, its colour and what moves it.
func _q(parts: Array, mesh: PrimitiveMesh, pos: Vector3, col, role := 0, scl := Vector3.ONE, rot := Basis()) -> void:
	parts.append([mesh, pos, col, scl, rot, role])


func _legs(parts: Array, col, shoe = Color(0.14, 0.11, 0.09), col_l = null) -> void:
	for s in [1, -1]:
		var role := R_RLEG if s > 0 else R_LLEG
		_q(parts, _cyl(0.075, 0.07, 0.44, 6), Vector3(0.08 * s, 0.22, 0), col if s > 0 or col_l == null else col_l, role)
		_q(parts, _box(Vector3(0.12, 0.07, 0.2)), Vector3(0.08 * s, 0.035, -0.04), shoe, role)


func _arms(parts: Array, sleeve, x := 0.24, sleeve_l = null) -> void:
	for s in [1, -1]:
		var role := R_RARM if s > 0 else R_LARM
		_q(parts, _caps(0.065, 0.38), Vector3(x * s, 0.76, 0), sleeve if s > 0 or sleeve_l == null else sleeve_l, role)
		_q(parts, _sph(0.07), Vector3(x * s, 0.56, 0), FUR(1.1), role)


## A flat cap with a peak.
func _cap(parts: Array, y: float, col, role: int) -> void:
	_q(parts, _cyl(0.2, 0.21, 0.08, 8), Vector3(0, y, 0), col, role)
	_q(parts, _box(Vector3(0.24, 0.025, 0.13)), Vector3(0, y - 0.03, -0.2), col, role)


func _straw_hat(parts: Array, y: float, role: int, brim := 0.34) -> void:
	_q(parts, _cyl(brim, brim, 0.03, 10), Vector3(0, y, 0), Color(0.88, 0.75, 0.42), role)
	_q(parts, _cyl(0.15, 0.17, 0.14, 8), Vector3(0, y + 0.08, 0), Color(0.88, 0.75, 0.42), role)


func _tricorn(parts: Array, y: float, role: int) -> void:
	_q(parts, _cyl(0.29, 0.29, 0.02, 3), Vector3(0, y - 0.02, 0), GOLD, role, Vector3.ONE, Basis(Vector3.UP, PI * 0.5))
	_q(parts, _cyl(0.28, 0.28, 0.06, 3), Vector3(0, y, 0), BLACK, role, Vector3.ONE, Basis(Vector3.UP, PI * 0.5))
	_q(parts, _cyl(0.13, 0.15, 0.12, 6), Vector3(0, y + 0.07, 0), BLACK, role)


func _basket(parts: Array, p: Vector3, role: int, r := 0.16, fill = null) -> void:
	_q(parts, _cyl(r, r * 0.8, r, 6), p, WICKER, role)
	_q(parts, _box(Vector3(0.02, r * 1.2, 0.02)), p + Vector3(0, r * 0.8, 0), WICKER.darkened(0.2), role)
	if fill != null:
		_q(parts, _sph(r * 0.8), p + Vector3(0, r * 0.45, 0), fill, role, Vector3(1, 0.5, 1))


func _look_mesh(look: String) -> ArrayMesh:
	if _meshes.has(look):
		return _meshes[look]
	var P: Array = []
	match look:
		"gown":
			_q(P, _cone(0.12, 0.46, 0.64, 10), Vector3(0, 0.32, 0), DRESS(), R_SKIRT)
			_q(P, _cone(0.45, 0.47, 0.06, 10), Vector3(0, 0.04, 0), DRESS(0.75), R_SKIRT)
			_q(P, _caps(0.16, 0.5), Vector3(0, 0.74, 0), DRESS())
			_q(P, _box(Vector3(0.4, 0.07, 0.07)), Vector3(0, 0.62, -0.13), ACC())  # sash
			_q(P, _sph(0.035), Vector3(0, 0.94, -0.15), WHITE)  # pearl
			_arms(P, DRESS(0.9), 0.21)
			_head(P, 1.12)
			_q(P, _sph(0.06), Vector3(0.14, 1.27, -0.05), ACC(1.15), R_HEAD)  # a flower
			_q(P, _cyl(0.1, 0.12, 0.05, 6), Vector3(0, 1.33, -0.02), GOLD, R_SLOT_HEAD + 0)  # tiara
			_q(P, _box(Vector3(0.05, 0.06, 0.04)), Vector3(0, 1.38, -0.12), ACC(1.2), R_SLOT_HEAD + 0)
			_q(P, _cyl(0.32, 0.32, 0.03, 10), Vector3(0, 1.31, 0), ACC(), R_SLOT_HEAD + 1)  # a hat with a feather
			_q(P, _cyl(0.15, 0.17, 0.13, 8), Vector3(0, 1.38, 0), ACC(0.8), R_SLOT_HEAD + 1)
			_q(P, _box(Vector3(0.05, 0.32, 0.03)), Vector3(0.12, 1.52, 0.08), WHITE, R_SLOT_HEAD + 1, Vector3.ONE, Basis(Vector3(0, 0, 1), -0.4))
			_q(P, _cyl(0.17, 0.17, 0.02, 6), Vector3(0.24, 0.64, -0.14), ACC(1.1), R_SLOT_RH + 2, Vector3(1, 1, 0.55), Basis(Vector3.RIGHT, PI * 0.5))  # fan
			_q(P, _cyl(0.015, 0.015, 1.1, 4), Vector3(-0.24, 0.95, -0.05), WOOD, R_SLOT_LH + 3)  # parasol
			_q(P, _cone(0.02, 0.5, 0.22, 8), Vector3(-0.24, 1.55, -0.05), ACC(1.05), R_SLOT_LH + 3)
		"suit", "musician":
			_legs(P, Color(0.12, 0.12, 0.15))
			_q(P, _caps(0.19, 0.58), Vector3(0, 0.72, 0), DRESS())
			_q(P, _box(Vector3(0.3, 0.32, 0.06)), Vector3(0, 0.48, 0.15), DRESS(0.8))  # coat tails
			_q(P, _box(Vector3(0.14, 0.26, 0.05)), Vector3(0, 0.78, -0.18), WHITE)
			_q(P, _box(Vector3(0.13, 0.06, 0.05)), Vector3(0, 0.92, -0.2), ACC())  # cravat
			_arms(P, DRESS(0.9))
			_head(P, 1.13)
			if look == "suit":
				_q(P, _cyl(0.2, 0.2, 0.03, 10), Vector3(0, 1.33, 0), BLACK, R_SLOT_HEAD + 0)  # top hat
				_q(P, _cyl(0.13, 0.13, 0.26, 8), Vector3(0, 1.47, 0), BLACK, R_SLOT_HEAD + 0)
				_q(P, _box(Vector3(0.27, 0.04, 0.27)), Vector3(0, 1.38, 0), ACC(0.8), R_SLOT_HEAD + 0)
				_tricorn(P, 1.33, R_SLOT_HEAD + 1)
				_q(P, _cyl(0.02, 0.02, 0.6, 4), Vector3(0.25, 0.27, -0.06), Color(0.25, 0.15, 0.1), R_SLOT_RH + 2)  # cane
				_q(P, _sph(0.045), Vector3(0.25, 0.6, -0.06), GOLD, R_SLOT_RH + 2)
				_q(P, _cone(0.06, 0.0, 0.12, 6), Vector3(0.24, 0.68, -0.12), Color(0.75, 0.12, 0.2), R_SLOT_RH + 3)  # wine
				_q(P, _cyl(0.012, 0.012, 0.1, 4), Vector3(0.24, 0.58, -0.12), WHITE, R_SLOT_RH + 3)
			else:
				_q(P, _box(Vector3(0.14, 0.32, 0.06)), Vector3(0.12, 0.98, -0.18), Color(0.55, 0.3, 0.14), R_SLOT + 0)  # fiddle
				_q(P, _cyl(0.015, 0.015, 0.5, 4), Vector3(-0.05, 1.05, -0.22), Color(0.3, 0.2, 0.12), R_SLOT + 0, Vector3.ONE, Basis(Vector3(0, 0, 1), 1.0))
				_q(P, _cone(0.03, 0.13, 0.45, 8), Vector3(0.05, 1.02, -0.4), GOLD, R_SLOT + 1, Vector3.ONE, Basis(Vector3.RIGHT, -PI * 0.5))  # horn
				_q(P, _cyl(0.22, 0.22, 0.26, 8), Vector3(0, 0.66, -0.34), ACC(), R_SLOT + 2)  # drum
				_q(P, _cyl(0.23, 0.23, 0.03, 8), Vector3(0, 0.8, -0.34), WHITE, R_SLOT + 2)
				_q(P, _cyl(0.2, 0.2, 0.03, 10), Vector3(0, 1.33, 0), BLACK, R_SLOT_HEAD + 3)
				_q(P, _cyl(0.13, 0.13, 0.22, 8), Vector3(0, 1.45, 0), BLACK, R_SLOT_HEAD + 3)
		"waiter":
			_legs(P, Color(0.12, 0.12, 0.15))
			_q(P, _caps(0.19, 0.58), Vector3(0, 0.72, 0), DRESS())
			_q(P, _box(Vector3(0.14, 0.26, 0.05)), Vector3(0, 0.78, -0.18), WHITE)
			_q(P, _box(Vector3(0.12, 0.05, 0.04)), Vector3(0, 0.92, -0.2), BLACK)
			_arms(P, DRESS(0.9))
			_head(P, 1.13)
			_q(P, _box(Vector3(0.08, 0.3, 0.14)), Vector3(-0.29, 0.72, -0.04), WHITE, R_SLOT_LH + 0)  # a towel over the arm
			_q(P, _cyl(0.26, 0.26, 0.03, 8), Vector3(0, 0.86, -0.42), Color(0.85, 0.86, 0.88), R_CARRY)  # the tray
			_q(P, _cyl(0.04, 0.03, 0.14, 6), Vector3(-0.08, 0.94, -0.4), Color(0.6, 0.95, 0.7), R_CARRY)
			_q(P, _cyl(0.04, 0.03, 0.14, 6), Vector3(0.08, 0.94, -0.46), Color(0.95, 0.75, 0.5), R_CARRY)
			_q(P, _cyl(0.04, 0.03, 0.14, 6), Vector3(0.0, 0.94, -0.32), Color(0.8, 0.2, 0.3), R_CARRY)
		"cook":
			_legs(P, Color(0.85, 0.84, 0.8))
			_q(P, _caps(0.19, 0.58), Vector3(0, 0.72, 0), DRESS())
			_q(P, _box(Vector3(0.32, 0.46, 0.04)), Vector3(0, 0.56, -0.2), ACC(1.1))  # apron
			_q(P, _box(Vector3(0.22, 0.07, 0.07)), Vector3(0, 0.95, -0.15), ACC(0.8))  # neckerchief
			_arms(P, DRESS(0.95))
			_head(P, 1.13)
			_q(P, _cyl(0.15, 0.15, 0.26, 8), Vector3(0, 1.42, 0), WHITE, R_SLOT_HEAD + 0)  # toque
			_q(P, _sph(0.2), Vector3(0, 1.58, 0), WHITE, R_SLOT_HEAD + 0)
			_q(P, _cyl(0.2, 0.21, 0.09, 8), Vector3(0, 1.3, 0), ACC(), R_SLOT_HEAD + 1)  # kerchief cap
			_q(P, _cyl(0.015, 0.015, 0.5, 4), Vector3(0.25, 0.74, -0.08), STEEL, R_SLOT_RH + 2)  # ladle
			_q(P, _sph(0.06), Vector3(0.25, 0.48, -0.08), STEEL, R_SLOT_RH + 2)
			_q(P, _box(Vector3(0.03, 0.16, 0.22)), Vector3(0.25, 0.5, -0.17), STEEL, R_SLOT_RH + 3)  # cleaver
			_q(P, _cyl(0.2, 0.2, 0.18, 8), Vector3(0, 0.88, -0.42), Color(0.35, 0.35, 0.38), R_CARRY)  # a pot of something
			_q(P, _sph(0.17), Vector3(0, 0.98, -0.42), Color(0.88, 0.58, 0.3), R_CARRY, Vector3(1, 0.5, 1))
		"maid":
			_q(P, _cone(0.14, 0.42, 0.7, 10), Vector3(0, 0.35, 0), DRESS(), R_SKIRT)
			_q(P, _caps(0.17, 0.5), Vector3(0, 0.76, 0), DRESS())
			_q(P, _box(Vector3(0.32, 0.56, 0.04)), Vector3(0, 0.42, -0.27), WHITE, R_SKIRT)  # apron
			_q(P, _box(Vector3(0.22, 0.14, 0.04)), Vector3(0, 0.88, -0.17), WHITE)
			_arms(P, DRESS(0.9), 0.21)
			_head(P, 1.12)
			_q(P, _cyl(0.16, 0.18, 0.08, 8), Vector3(0, 1.3, 0), WHITE, R_SLOT_HEAD + 0)  # mob cap
			_q(P, _sph(0.23, true), Vector3(0, 1.16, 0.02), ACC(), R_SLOT_HEAD + 1)  # headscarf
			_q(P, _cyl(0.02, 0.02, 0.6, 4), Vector3(0.24, 0.82, -0.06), WOOD, R_SLOT_RH + 2)  # feather duster
			_q(P, _sph(0.12), Vector3(0.24, 1.15, -0.06), Color(0.95, 0.8, 0.85), R_SLOT_RH + 2)
			_q(P, _cyl(0.02, 0.02, 1.3, 4), Vector3(0.25, 0.6, -0.05), WOOD, R_SLOT_RH + 3)  # broom
			_q(P, _cone(0.04, 0.15, 0.3, 6), Vector3(0.25, 0.1, -0.05), Color(0.85, 0.72, 0.4), R_SLOT_RH + 3)
			_basket(P, Vector3(0, 0.82, -0.38), R_CARRY, 0.24, WHITE)  # the laundry
		"gardener":
			_legs(P, Color(0.35, 0.28, 0.2))
			_q(P, _caps(0.19, 0.58), Vector3(0, 0.72, 0), DRESS())
			_q(P, _box(Vector3(0.32, 0.5, 0.04)), Vector3(0, 0.6, -0.2), Color(0.45, 0.35, 0.2))
			_arms(P, DRESS(0.9))
			_head(P, 1.13)
			_straw_hat(P, 1.32, R_SLOT_HEAD + 0)
			_cap(P, 1.3, ACC(0.8), R_SLOT_HEAD + 1)
			_q(P, _cyl(0.02, 0.02, 1.3, 4), Vector3(0.26, 0.68, -0.06), WOOD, R_SLOT_RH + 2)  # hoe
			_q(P, _box(Vector3(0.2, 0.04, 0.14)), Vector3(0.26, 0.05, -0.12), STEEL, R_SLOT_RH + 2)
			_q(P, _cyl(0.12, 0.12, 0.22, 6), Vector3(-0.26, 0.42, -0.04), Color(0.55, 0.6, 0.62), R_SLOT_LH + 3)  # watering can
			_q(P, _cyl(0.02, 0.025, 0.3, 4), Vector3(-0.26, 0.5, -0.24), Color(0.55, 0.6, 0.62), R_SLOT_LH + 3, Vector3.ONE, Basis(Vector3.RIGHT, -1.0))
			_basket(P, Vector3(0, 0.82, -0.38), R_CARRY, 0.22, Color(0.9, 0.45, 0.15))
		"footman":
			_legs(P, WHITE, BLACK)
			_q(P, _caps(0.19, 0.6), Vector3(0, 0.73, 0), DRESS())
			_q(P, _box(Vector3(0.3, 0.06, 0.3)), Vector3(0, 0.98, 0), GOLD)  # epaulettes
			_q(P, _box(Vector3(0.06, 0.4, 0.04)), Vector3(0, 0.75, -0.19), GOLD)
			_arms(P, DRESS(0.9))
			_head(P, 1.13)
			_q(P, _sph(0.2), Vector3(0, 1.28, 0.04), WHITE, R_HEAD)  # powdered wig
			_q(P, _sph(0.07), Vector3(0, 1.18, 0.21), WHITE, R_HEAD)
			_tricorn(P, 1.42, R_SLOT_HEAD + 0)
			_q(P, _cyl(0.02, 0.02, 0.4, 4), Vector3(0.25, 0.74, -0.1), GOLD, R_SLOT_RH + 1)  # candelabra
			_q(P, _box(Vector3(0.36, 0.03, 0.04)), Vector3(0.25, 0.92, -0.1), GOLD, R_SLOT_RH + 1)
			for dx in [-0.15, 0.0, 0.15]:
				_q(P, _cyl(0.025, 0.025, 0.14, 4), Vector3(0.25 + dx, 1.0, -0.1), WHITE, R_SLOT_RH + 1)
				_q(P, _sph(0.03), Vector3(0.25 + dx, 1.1, -0.1), Color(1.0, 0.8, 0.3), R_SLOT_RH + 1)
			_q(P, _cyl(0.26, 0.26, 0.03, 8), Vector3(0, 0.86, -0.42), Color(0.85, 0.86, 0.88), R_CARRY)  # silver tray
			_q(P, _sph(0.17, true), Vector3(0, 0.88, -0.42), Color(0.88, 0.89, 0.92), R_CARRY)
		"porter":
			_legs(P, Color(0.35, 0.28, 0.2))
			_q(P, _caps(0.19, 0.58), Vector3(0, 0.72, 0), DRESS())
			_q(P, _cyl(0.2, 0.2, 0.07, 8), Vector3(0, 0.55, 0), Color(0.25, 0.18, 0.12))  # belt
			_q(P, _box(Vector3(0.22, 0.07, 0.07)), Vector3(0, 0.95, -0.15), ACC())  # neckerchief
			_arms(P, DRESS(0.9))
			_head(P, 1.13)
			_cap(P, 1.3, ACC(0.75), R_SLOT_HEAD + 0)
			_straw_hat(P, 1.32, R_SLOT_HEAD + 1, 0.28)
			_q(P, _sph(0.26), Vector3(0.18, 1.12, 0.1), SACK, R_SLOT + 2)  # a sack on the shoulder
			_q(P, _box(Vector3(0.52, 0.42, 0.42)), Vector3(0, 0.8, -0.42), Color(0.6, 0.45, 0.28), R_CARRY)  # a crate
			_q(P, _box(Vector3(0.54, 0.06, 0.44)), Vector3(0, 0.9, -0.42), Color(0.38, 0.26, 0.15), R_CARRY)
		"soldier":
			_legs(P, Color(0.15, 0.15, 0.17))
			_q(P, _caps(0.2, 0.6), Vector3(0, 0.72, 0), DRESS())
			_q(P, _cone(0.2, 0.26, 0.24, 8), Vector3(0, 0.5, 0), DRESS(0.85))
			_q(P, _box(Vector3(0.3, 0.3, 0.08)), Vector3(0, 0.8, -0.18), GOLD)
			_arms(P, DRESS(0.9))
			_head(P, 1.13)
			_q(P, _sph(0.22, true), Vector3(0, 1.22, 0), GOLD, R_HEAD)  # helmet
			_q(P, _box(Vector3(0.06, 0.22, 0.3)), Vector3(0, 1.44, 0.04), ACC(), R_SLOT_HEAD + 0)  # plume
			_q(P, _cyl(0.025, 0.025, 1.9, 4), Vector3(0.26, 0.95, -0.04), WOOD, R_SLOT_RH + 1)  # spear
			_q(P, _cone(0.0, 0.06, 0.2, 4), Vector3(0.26, 1.98, -0.04), STEEL, R_SLOT_RH + 1)
			_q(P, _box(Vector3(0.04, 0.6, 0.08)), Vector3(0.25, 0.28, -0.08), STEEL, R_SLOT_RH + 3)  # sword
			_q(P, _box(Vector3(0.16, 0.03, 0.06)), Vector3(0.25, 0.56, -0.08), GOLD, R_SLOT_RH + 3)
			_q(P, _cyl(0.26, 0.26, 0.05, 8), Vector3(-0.34, 0.7, -0.02), ACC(), R_SLOT_LH + 2, Vector3.ONE, Basis(Vector3(0, 0, 1), PI * 0.5))  # shield
			_q(P, _sph(0.06), Vector3(-0.37, 0.7, -0.02), GOLD, R_SLOT_LH + 2)
		"sweep":
			_legs(P, Color(0.12, 0.12, 0.15))
			_q(P, _caps(0.19, 0.58), Vector3(0, 0.72, 0), DRESS())
			_arms(P, DRESS(0.9))
			_head(P, 1.13)
			_q(P, _cyl(0.13, 0.13, 0.3, 8), Vector3(0, 1.48, 0), BLACK, R_HEAD)
			_q(P, _cyl(0.025, 0.025, 1.6, 4), Vector3(0.26, 0.9, -0.04), WOOD, R_RARM)
			_q(P, _sph(0.16), Vector3(0.26, 1.75, -0.04), BLACK, R_RARM)
		"towns":
			_legs(P, DRESS(0.55), Color(0.3, 0.2, 0.12))
			_q(P, _caps(0.19, 0.58), Vector3(0, 0.72, 0), DRESS())
			_q(P, _cone(0.19, 0.25, 0.26, 8), Vector3(0, 0.52, 0), DRESS(0.9))  # tunic skirt
			_q(P, _cyl(0.2, 0.2, 0.06, 8), Vector3(0, 0.64, 0), Color(0.3, 0.2, 0.12))  # belt
			_q(P, _box(Vector3(0.24, 0.08, 0.08)), Vector3(0, 0.95, -0.15), ACC())
			_arms(P, DRESS(0.85))
			_head(P, 1.13)
			_q(P, _sph(0.24, true), Vector3(0, 1.15, 0.04), ACC(0.85), R_SLOT_HEAD + 0)  # hood
			_q(P, _box(Vector3(0.3, 0.22, 0.08)), Vector3(0, 1.0, 0.18), ACC(0.8), R_SLOT_HEAD + 0)
			_cap(P, 1.3, Color(0.4, 0.3, 0.2), R_SLOT_HEAD + 1)
			_basket(P, Vector3(-0.25, 0.45, -0.06), R_SLOT_LH + 2, 0.15, Color(0.85, 0.65, 0.35))
			_q(P, _cyl(0.025, 0.025, 1.2, 4), Vector3(0.25, 0.6, -0.06), WOOD, R_SLOT_RH + 3)  # walking stick
			_q(P, _sph(0.24), Vector3(0, 0.85, -0.38), SACK, R_CARRY, Vector3(1, 0.9, 0.8))
		"towna":
			_q(P, _cone(0.13, 0.42, 0.66, 10), Vector3(0, 0.33, 0), DRESS(), R_SKIRT)
			_q(P, _box(Vector3(0.3, 0.5, 0.04)), Vector3(0, 0.4, -0.25), Color(0.92, 0.9, 0.82), R_SKIRT)
			_q(P, _caps(0.17, 0.5), Vector3(0, 0.75, 0), DRESS(0.85))
			_q(P, _cyl(0.2, 0.25, 0.14, 8), Vector3(0, 0.9, 0), ACC())  # shawl
			_arms(P, DRESS(0.85), 0.21)
			_head(P, 1.12)
			_q(P, _sph(0.23, true), Vector3(0, 1.16, 0.02), ACC(1.1), R_SLOT_HEAD + 0)  # kerchief
			_q(P, _sph(0.25, true), Vector3(0, 1.14, 0.05), WHITE, R_SLOT_HEAD + 1, Vector3.ONE, Basis(Vector3.RIGHT, 0.5))  # bonnet
			_basket(P, Vector3(-0.24, 0.45, -0.06), R_SLOT_LH + 2, 0.15, Color(0.85, 0.2, 0.2))
			for k in 3:
				_q(P, _sph(0.06), Vector3(0.22 + k * 0.04, 0.72 + (k % 2) * 0.05, -0.12), ACC(1.25), R_SLOT_RH + 3)  # flowers
			_basket(P, Vector3(0, 0.82, -0.38), R_CARRY, 0.24, Color(0.9, 0.3, 0.25))
		"kid":
			_legs(P, DRESS(0.6))
			_q(P, _caps(0.19, 0.55), Vector3(0, 0.72, 0), DRESS())
			_q(P, _box(Vector3(0.24, 0.08, 0.08)), Vector3(0, 0.93, -0.15), ACC())
			_arms(P, DRESS(0.9))
			_head(P, 1.13)
			_cap(P, 1.3, ACC(), R_SLOT_HEAD + 0)
			_q(P, _box(Vector3(0.2, 0.1, 0.08)), Vector3(0, 1.34, 0.1), ACC(1.15), R_SLOT_HEAD + 1)  # hair bow
			_q(P, _cyl(0.015, 0.015, 0.5, 4), Vector3(0.25, 0.78, -0.08), WOOD, R_SLOT_RH + 2)  # a paper windmill
			for k in 4:
				_q(P, _box(Vector3(0.12, 0.12, 0.01)), Vector3(0.25, 1.03, -0.1), ACC(1.2 - k * 0.1), R_SLOT_RH + 2, Vector3.ONE, Basis(Vector3(0, 0, 1), k * PI * 0.5 + 0.4))
			_q(P, _sph(0.13), Vector3(-0.25, 0.48, -0.14), ACC(1.1), R_SLOT_LH + 3)  # a ball
		"scribe":
			_q(P, _cone(0.17, 0.34, 0.95, 8), Vector3(0, 0.475, 0), DRESS(), R_SKIRT)
			_q(P, _caps(0.18, 0.5), Vector3(0, 0.8, 0), DRESS())
			_q(P, _box(Vector3(0.2, 0.08, 0.06)), Vector3(0, 0.96, -0.15), WHITE)
			_q(P, _box(Vector3(0.05, 0.3, 0.03)), Vector3(0, 0.78, -0.18), GOLD)  # chain of office
			_arms(P, DRESS(0.9))
			_head(P, 1.13)
			_q(P, _box(Vector3(0.07, 0.05, 0.02)), Vector3(-0.07, 1.17, -0.21), Color(0.2, 0.2, 0.22), R_HEAD)  # spectacles
			_q(P, _box(Vector3(0.07, 0.05, 0.02)), Vector3(0.07, 1.17, -0.21), Color(0.2, 0.2, 0.22), R_HEAD)
			_q(P, _sph(0.17, true), Vector3(0, 1.26, 0), ACC(), R_SLOT_HEAD + 0)  # skullcap
			_q(P, _cyl(0.16, 0.2, 0.22, 8), Vector3(0, 1.38, 0), ACC(0.8), R_SLOT_HEAD + 1)
			_q(P, _box(Vector3(0.02, 0.26, 0.06)), Vector3(0.25, 0.7, -0.1), WHITE, R_RARM)  # quill
			for k in 3:
				_q(P, _box(Vector3(0.36, 0.08, 0.26)), Vector3(0, 0.82 + k * 0.08, -0.38), [Color(0.55, 0.2, 0.2), Color(0.2, 0.3, 0.5), Color(0.3, 0.45, 0.25)][k], R_CARRY, Vector3.ONE, Basis(Vector3.UP, k * 0.2))
		"groom":
			_legs(P, Color(0.35, 0.28, 0.2), Color(0.2, 0.14, 0.1))
			_q(P, _caps(0.19, 0.58), Vector3(0, 0.72, 0), Color(0.9, 0.88, 0.82))
			_q(P, _caps(0.205, 0.42), Vector3(0, 0.75, 0), DRESS())  # waistcoat
			_arms(P, Color(0.9, 0.88, 0.82))
			_head(P, 1.13)
			_cap(P, 1.3, Color(0.35, 0.28, 0.2), R_SLOT_HEAD + 0)
			_q(P, _cyl(0.02, 0.02, 1.5, 4), Vector3(0.26, 0.7, -0.06), WOOD, R_SLOT_RH + 2)  # pitchfork
			for dx in [-0.06, 0.0, 0.06]:
				_q(P, _box(Vector3(0.015, 0.25, 0.015)), Vector3(0.26 + dx, 1.55, -0.06), STEEL, R_SLOT_RH + 2)
			_q(P, _cyl(0.14, 0.11, 0.22, 6), Vector3(-0.26, 0.38, -0.04), Color(0.5, 0.4, 0.3), R_SLOT_LH + 3)  # bucket
			_q(P, _box(Vector3(0.5, 0.36, 0.42)), Vector3(0, 0.84, -0.42), Color(0.88, 0.78, 0.42), R_CARRY)  # hay
		"jester":
			_legs(P, ACC(), BLACK, DRESS())
			_q(P, _caps(0.19, 0.58), Vector3(0, 0.72, 0), DRESS())
			for k in 3:
				_q(P, _box(Vector3(0.1, 0.1, 0.04)), Vector3(0, 0.55 + k * 0.15, -0.19), ACC(), 0, Vector3.ONE, Basis(Vector3(0, 0, 1), PI * 0.25))
			_q(P, _cone(0.12, 0.3, 0.12, 6), Vector3(0, 0.98, 0), ACC(0.9))  # collar
			_arms(P, ACC(), 0.24, DRESS())
			_head(P, 1.13)
			for s in [1, -1]:
				_q(P, _cone(0.02, 0.12, 0.42, 6), Vector3(0.16 * s, 1.42, 0), ACC() if s > 0 else DRESS(), R_HEAD, Vector3.ONE, Basis(Vector3(0, 0, 1), -0.8 * s))
				_q(P, _sph(0.05), Vector3(0.33 * s, 1.58, 0), GOLD, R_HEAD)
			_q(P, _sph(0.07), Vector3(0, 1.78, -0.34), ACC(1.2), R_SLOT + 0)  # juggling balls
			_q(P, _sph(0.07), Vector3(0.22, 1.6, -0.32), GOLD, R_SLOT + 0)
			_q(P, _sph(0.07), Vector3(-0.22, 1.64, -0.3), WHITE, R_SLOT + 0)
		"hen":
			_q(P, _sph(0.3), Vector3(0, 0.72, 0.05), DRESS(), 0, Vector3(1, 0.85, 1.3))
			_q(P, _box(Vector3(0.07, 0.28, 0.2)), Vector3(0, 0.95, 0.38), DRESS(0.8), 0, Vector3.ONE, Basis(Vector3.RIGHT, 0.5))
			for s in [1, -1]:
				_q(P, _sph(0.2), Vector3(0.24 * s, 0.74, 0.06), DRESS(0.85), 0, Vector3(0.35, 0.8, 1.2))
				_q(P, _cyl(0.03, 0.03, 0.44, 4), Vector3(0.08 * s, 0.22, 0), Color(0.95, 0.75, 0.25), R_RLEG if s > 0 else R_LLEG)
				_q(P, _box(Vector3(0.1, 0.03, 0.16)), Vector3(0.08 * s, 0.02, -0.04), Color(0.95, 0.75, 0.25), R_RLEG if s > 0 else R_LLEG)
			_q(P, _sph(0.16), Vector3(0, 1.1, -0.25), DRESS(), R_HEAD)
			_q(P, _box(Vector3(0.04, 0.1, 0.16)), Vector3(0, 1.27, -0.24), Color(0.9, 0.15, 0.15), R_HEAD)  # comb
			_q(P, _cone(0.0, 0.05, 0.12, 4), Vector3(0, 1.08, -0.42), Color(0.95, 0.75, 0.25), R_HEAD, Vector3.ONE, Basis(Vector3.RIGHT, -PI * 0.5))
			_q(P, _box(Vector3(0.05, 0.08, 0.04)), Vector3(0, 0.98, -0.35), Color(0.9, 0.15, 0.15), R_HEAD)
			for s in [1, -1]:
				_q(P, _box(Vector3(0.03, 0.03, 0.02)), Vector3(0.09 * s, 1.14, -0.37), BLACK, R_HEAD)
		"dog":
			_q(P, _caps(0.2, 0.85), Vector3(0, 0.6, 0.25), DRESS(), 0, Vector3.ONE, Basis(Vector3.RIGHT, PI * 0.5))
			for s in [1, -1]:
				for z in [-0.05, 0.55]:
					_q(P, _cyl(0.06, 0.055, 0.44, 5), Vector3(0.12 * s, 0.22, z), DRESS(0.9))
			_q(P, _sph(0.19), Vector3(0, 0.98, -0.18), DRESS(), R_HEAD)
			_q(P, _box(Vector3(0.14, 0.12, 0.2)), Vector3(0, 0.93, -0.36), DRESS(1.1), R_HEAD)
			_q(P, _box(Vector3(0.06, 0.05, 0.04)), Vector3(0, 0.97, -0.46), BLACK, R_HEAD)
			for s in [1, -1]:
				_q(P, _box(Vector3(0.07, 0.2, 0.11)), Vector3(0.16 * s, 0.96, -0.14), DRESS(0.6), R_HEAD)
				_q(P, _box(Vector3(0.03, 0.03, 0.02)), Vector3(0.07 * s, 1.03, -0.36), BLACK, R_HEAD)
			_q(P, _cyl(0.15, 0.17, 0.05, 6), Vector3(0, 0.83, -0.08), ACC(), 0)  # collar
			_q(P, _box(Vector3(0.05, 0.05, 0.36)), Vector3(0, 0.82, 0.7), DRESS(0.9), R_TAIL, Vector3.ONE, Basis(Vector3.RIGHT, 0.7))
		"horse":
			_q(P, _caps(0.33, 1.5), Vector3(0, 1.15, 0.6), DRESS(), 0, Vector3.ONE, Basis(Vector3.RIGHT, PI * 0.5))
			for s in [1, -1]:
				for z in [0.0, 1.15]:
					_q(P, _cyl(0.07, 0.06, 1.0, 5), Vector3(0.17 * s, 0.5, z), DRESS(0.9))
					_q(P, _box(Vector3(0.13, 0.08, 0.15)), Vector3(0.17 * s, 0.04, z - 0.02), Color(0.15, 0.12, 0.1))
			_q(P, _box(Vector3(0.22, 0.78, 0.32)), Vector3(0, 1.38, -0.14), DRESS(), R_HEAD, Vector3.ONE, Basis(Vector3.RIGHT, -0.55))
			_q(P, _box(Vector3(0.24, 0.26, 0.56)), Vector3(0, 1.66, -0.5), DRESS(1.05), R_HEAD, Vector3.ONE, Basis(Vector3.RIGHT, 0.45))
			_q(P, _box(Vector3(0.2, 0.18, 0.12)), Vector3(0, 1.5, -0.74), DRESS(0.7), R_HEAD)
			_q(P, _box(Vector3(0.07, 0.74, 0.12)), Vector3(0, 1.52, 0.02), DRESS(0.35), R_HEAD, Vector3.ONE, Basis(Vector3.RIGHT, -0.55))  # mane
			for s in [1, -1]:
				_q(P, _prism(Vector3(0.07, 0.14, 0.05)), Vector3(0.07 * s, 1.86, -0.36), DRESS(0.8), R_HEAD)
				_q(P, _box(Vector3(0.02, 0.04, 0.04)), Vector3(0.12 * s, 1.72, -0.56), BLACK, R_HEAD)
			_q(P, _box(Vector3(0.1, 0.7, 0.12)), Vector3(0, 0.95, 1.42), DRESS(0.35), 0, Vector3.ONE, Basis(Vector3.RIGHT, 0.3))  # tail
			_q(P, _box(Vector3(0.72, 0.06, 0.62)), Vector3(0, 1.48, 0.52), ACC(), R_SLOT + 0)  # saddle cloth
			_q(P, _box(Vector3(0.34, 0.12, 0.42)), Vector3(0, 1.54, 0.52), Color(0.35, 0.22, 0.12), R_SLOT + 0)
		"cat":
			_q(P, _sph(0.28), Vector3(0, 0.6, 0.1), DRESS(), 0, Vector3(0.9, 1.15, 1.1))
			for s in [1, -1]:
				_q(P, _cyl(0.05, 0.05, 0.42, 4), Vector3(0.08 * s, 0.21, -0.14), DRESS(0.95))
			_q(P, _sph(0.22), Vector3(0, 1.05, -0.05), DRESS(), R_HEAD)
			for s in [1, -1]:
				_q(P, _prism(Vector3(0.12, 0.16, 0.05)), Vector3(0.12 * s, 1.27, -0.05), DRESS(0.7), R_HEAD)
				_q(P, _box(Vector3(0.04, 0.04, 0.02)), Vector3(0.08 * s, 1.08, -0.25), Color(0.3, 0.75, 0.3), R_HEAD)
			_q(P, _box(Vector3(0.04, 0.03, 0.03)), Vector3(0, 1.0, -0.27), Color(0.9, 0.5, 0.55), R_HEAD)
			_q(P, _box(Vector3(0.07, 0.07, 0.5)), Vector3(0.12, 0.08, 0.6), DRESS(0.85), R_TAIL)
		"statue":
			P.append([_cyl(0.2, 0.42, 1.0, 10), Vector3(0, 0.5, 0), DRESS()])
			P.append([_caps(0.2, 0.6), Vector3(0, 1.1, 0), DRESS()])
			P.append([_sph(0.22), Vector3(0, 1.52, 0), DRESS()])
			P.append([_prism(Vector3(0.13, 0.18, 0.05)), Vector3(-0.12, 1.74, 0), DRESS()])
			P.append([_prism(Vector3(0.13, 0.18, 0.05)), Vector3(0.12, 1.74, 0), DRESS()])
			P.append([_cyl(0.03, 0.03, 1.2, 6), Vector3(0.3, 1.2, -0.1), DRESS(0.85)])
		"bird":
			P.append([_sph(0.12), Vector3(0, 0.12, 0), DRESS(), Vector3(1.0, 0.85, 1.5)])
			P.append([_sph(0.07), Vector3(0, 0.22, -0.15), DRESS(0.85)])
			P.append([_cone(0.0, 0.025, 0.06, 5), Vector3(0, 0.21, -0.23), Color(0.9, 0.6, 0.3), Vector3.ONE, Basis(Vector3.RIGHT, -PI * 0.5)])
			P.append([_box(Vector3(0.24, 0.02, 0.14)), Vector3(0.18, 0.15, 0.0), DRESS(0.9)])
			P.append([_box(Vector3(0.24, 0.02, 0.14)), Vector3(-0.18, 0.15, 0.0), DRESS(0.9)])
			P.append([_box(Vector3(0.1, 0.02, 0.14)), Vector3(0, 0.13, 0.2), DRESS(0.8)])
		"cart":
			P.append([_box(Vector3(1.4, 0.6, 1.0)), Vector3(0, 0.6, 0), DRESS()])
			P.append([_box(Vector3(1.2, 0.25, 0.8)), Vector3(0, 0.95, 0), Color(0.5, 1.0, 0.65)])
			for x in [-0.5, 0.5]:
				for z in [-0.55, 0.55]:
					P.append([_cyl(0.22, 0.22, 0.08, 10), Vector3(x, 0.24, z), Color(0.2, 0.2, 0.22), Vector3.ONE, Basis(Vector3.RIGHT, PI * 0.5)])
	var m := _bake_parts(P)
	_meshes[look] = m
	return m


func _head(parts: Array, y: float) -> void:
	_q(parts, _sph(0.21), Vector3(0, y, 0), FUR(), R_HEAD)
	_q(parts, _sph(0.09), Vector3(0, y - 0.05, -0.17), FUR(1.3), R_HEAD)
	_q(parts, _sph(0.025), Vector3(0, y - 0.01, -0.26), Color(0.3, 0.2, 0.2), R_HEAD)  # nose
	_q(parts, _sph(0.03), Vector3(-0.08, y + 0.04, -0.18), Color(0.15, 0.35, 0.55), R_HEAD)  # blue Tonkinese eyes
	_q(parts, _sph(0.03), Vector3(0.08, y + 0.04, -0.18), Color(0.15, 0.35, 0.55), R_HEAD)
	_q(parts, _prism(Vector3(0.13, 0.18, 0.05)), Vector3(-0.12, y + 0.2, 0), FUR(0.6), R_HEAD)
	_q(parts, _prism(Vector3(0.13, 0.18, 0.05)), Vector3(0.12, y + 0.2, 0), FUR(0.6), R_HEAD)
	_q(parts, _box(Vector3(0.07, 0.45, 0.07)), Vector3(0, 0.45, 0.26), FUR(0.7), 0, Vector3.ONE, Basis(Vector3.RIGHT, -0.7))  # tail


func _bake_parts(parts: Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for part in parts:
		var pm: PrimitiveMesh = part[0]
		var scl: Vector3 = part[3] if part.size() > 3 else Vector3.ONE
		var rot: Basis = part[4] if part.size() > 4 else Basis()
		var xf := Transform3D((rot * Basis.from_scale(scl)), part[1])
		var vc := Color.WHITE
		var uv := Vector2.ZERO
		var uv2 := Vector2.ZERO
		if part[2] is Color:
			var c: Color = part[2]
			uv = Vector2(c.r, c.g)
			uv2 = Vector2(c.b, 1)
		else:
			var spec: Vector2 = part[2]
			if spec.x > 1.5:
				uv = Vector2(spec.y, 0)
				uv2 = Vector2(0, 3 if spec.x > 2.5 else 2)
			else:
				var k := clampf(spec.y, 0.0, 1.0)
				vc = Color(k, k, k)
		vc.a = float(part[5] if part.size() > 5 else 0) / 31.0  # what moves it (see the shader)
		var arr := pm.get_mesh_arrays()
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var ns: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		var nb := xf.basis.inverse().transposed()
		for i in idx:
			st.set_color(vc)
			st.set_uv(uv)
			st.set_uv2(uv2)
			st.set_normal((nb * ns[i]).normalized())
			st.add_vertex(xf * vs[i])
	return st.commit()


func _sph(r: float, half := false) -> PrimitiveMesh:
	if r < 0.05:
		return _box(Vector3.ONE * r * 1.6)  # eyes, noses, pearls: a tiny box reads the same
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 6
	s.rings = 3
	s.is_hemisphere = half
	return s


func _caps(r: float, h: float) -> CapsuleMesh:
	var c := CapsuleMesh.new()
	c.radius = r
	c.height = maxf(h, r * 2.0)
	c.radial_segments = 6
	c.rings = 1
	return c


func _cyl(rt: float, rb: float, h: float, sides: int) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = rt
	c.bottom_radius = rb
	c.height = h
	c.radial_segments = mini(sides, 6)
	c.rings = 0
	return c


func _cone(rt: float, rb: float, h: float, sides: int) -> CylinderMesh:
	return _cyl(rt, rb, h, sides)


func _box(s: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = s
	return b


func _prism(s: Vector3) -> PrismMesh:
	var p := PrismMesh.new()
	p.size = s
	return p


# ---------- static bits (food, flowers, lamps, canvases): one MultiMesh per kind ----------

func bit(f: String, kind: String, p: Vector3, col: Color, scl := Vector3.ONE, yaw := 0.0, glow := 0.0, _emit := Color.BLACK, roll := 0.0) -> void:
	# glow comes in a few strengths, so a handful of materials cover everything
	glow = 0.0 if glow <= 0.0 else (0.5 if glow < 0.9 else (1.2 if glow < 2.0 else 3.0))
	var cell := bit_cell
	if cell == "clutter" or cell == "fill":
		cell = "%s%d_%d" % [cell, floori(p.x / 90.0), floori(p.z / 90.0)]
	elif cell == "facade":  # windows: split too, or one map-wide batch is culled from its middle
		cell = "%s%d_%d" % [cell, floori(p.x / 120.0), floori(p.z / 120.0)]
	cell += _room_tag(p)
	var key := "%s|%s|%.1f|%s" % [f, kind, glow, cell]
	if not bit_groups.has(key):
		bit_groups[key] = {"f": f, "mesh": _bit_mesh(kind), "xf": [], "col": [], "glow": glow, "cell": cell}
	var b := Basis(Vector3.UP, yaw) * Basis(Vector3(0, 0, 1), roll) * Basis.from_scale(scl)
	bit_groups[key]["xf"].append(Transform3D(b, p))
	bit_groups[key]["col"].append(col)


var _bits_mats := {}


## Batches never straddle a room's walls, so a room's insides can be switched off as one (chapter 5).
func _room_tag(p: Vector3) -> String:
	if not ch.has_method("room_at"):
		return ""
	var r: String = ch.room_at(p)
	return "" if r == "" else "@" + r

func _bits_mat(glow: float) -> ShaderMaterial:
	if not _bits_mats.has(glow):
		var m := ShaderMaterial.new()
		var sh := Shader.new()
		sh.code = BITS_SHADER
		m.shader = sh
		m.set_shader_parameter("glow", glow)
		_bits_mats[glow] = m
	return _bits_mats[glow]


func _bit_mesh(kind: String) -> Mesh:
	match kind:
		"ball":
			var b := SphereMesh.new()
			b.radius = 0.5
			b.height = 1.0
			b.radial_segments = 6
			b.rings = 3
			return b
		"cyl":
			var c := CylinderMesh.new()
			c.top_radius = 0.5
			c.bottom_radius = 0.5
			c.height = 1.0
			c.radial_segments = 7
			c.rings = 0
			return c
		"cone":
			return _cone(0.0, 0.5, 1.0, 6)
		"ring":
			var t := TorusMesh.new()
			t.inner_radius = 0.42
			t.outer_radius = 0.5
			t.rings = 10
			t.ring_segments = 4
			return t
	return _box(Vector3.ONE)


# ---------- real models (Quaternius props): one MultiMesh per model per 90 m cell ----------

## Small things stop drawing sooner: nobody sees a mug from across the lawn.
const MODEL_NEAR := {"Table_Plate": 45.0, "Mug": 45.0, "Bottle_1": 45.0, "Book_Stack_1": 55.0, "Book_Stack_2": 55.0, "Coin_Pile": 45.0, "Bucket_Wooden_1": 70.0, "Pot_1": 60.0}

var model_groups := {}
var bake_groups := {}  # "f|cell" -> {"f", "items": [[name, xform, colour]]}
var _model_meshes := {}
var _model_mat: ShaderMaterial

## Place a model from assets/props, standing on p. scl may stretch it (Vector3) or not (float).
func model(f: String, name: String, p: Vector3, yaw := 0.0, scl = 1.0, col := Color.WHITE, roll := 0.0) -> void:
	# always in cells (bigger than the bits': many kinds, fewer of each): one batch spread over the
	# whole map is judged by its middle, and would vanish near the edges
	var size := 150.0 if bit_cell in ["fill", "clutter"] else 300.0  # the fill's many small things cull closer
	var cell := "%s%d_%d" % [bit_cell if bit_cell != "" else "m", floori(p.x / size), floori(p.z / size)] + _room_tag(p)
	if bit_cell == "facade":  # never moves, many kinds: baked into one mesh per cell, one draw
		var s3: Vector3 = scl if scl is Vector3 else Vector3.ONE * float(scl)
		var bk := "%s|%s" % [f, cell]
		if not bake_groups.has(bk):
			bake_groups[bk] = {"f": f, "items": []}
		bake_groups[bk]["items"].append([name, Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3(0, 0, 1), roll) * Basis.from_scale(s3), p), col])
		return
	var key := "%s|%s|%s" % [f, name, cell]
	if not model_groups.has(key):
		model_groups[key] = {"f": f, "name": name, "xf": [], "col": [], "cell": cell}
	var s: Vector3 = scl if scl is Vector3 else Vector3.ONE * float(scl)
	var b := Basis(Vector3.UP, yaw) * Basis(Vector3(0, 0, 1), roll) * Basis.from_scale(s)
	model_groups[key]["xf"].append(Transform3D(b, p))
	model_groups[key]["col"].append(col)


## The model's own size, for fitting it into a footprint.
func model_size(name: String) -> AABB:
	return _model_mesh(name).get_aabb()


func _model_mesh(name: String) -> Mesh:
	if not _model_meshes.has(name):
		var ps: PackedScene = load("res://assets/props/%s.gltf" % name)
		var inst := ps.instantiate()
		var mi: MeshInstance3D = inst.find_children("*", "MeshInstance3D", true, false)[0]
		_model_meshes[name] = mi.mesh
		inst.free()
	return _model_meshes[name]


func _model_material() -> ShaderMaterial:
	if _model_mat == null:
		_model_mat = ShaderMaterial.new()
		var sh := Shader.new()
		sh.code = MODEL_SHADER
		_model_mat.shader = sh
		_model_mat.set_shader_parameter("sheets", load("res://assets/props/prop_sheets.png"))
	return _model_mat


func lamp(f: String, p: Vector3, col := Color(1.0, 0.78, 0.45)) -> void:
	bit(f, "ball", p, col, Vector3.ONE * 0.45, 0.0, 3.0, col)


## A tiered cake on a table top.
func cake(f: String, p: Vector3) -> void:
	var c: Color = [Color(1.0, 0.82, 0.88), Color(0.98, 0.95, 0.85), Color(0.75, 0.55, 0.4), Color(0.8, 0.95, 0.85)][rng.randi() % 4]
	bit(f, "cyl", p + Vector3(0, 0.12, 0), c, Vector3(0.6, 0.24, 0.6))
	bit(f, "cyl", p + Vector3(0, 0.34, 0), c, Vector3(0.42, 0.2, 0.42))
	bit(f, "ball", p + Vector3(0, 0.5, 0), Color(0.9, 0.2, 0.3), Vector3.ONE * 0.1)


## A table top covered in food.
func feast(f: String, a: Vector3, b: Vector3, top: float) -> void:
	var n := int(a.distance_to(b) / 0.7)
	for i in n:
		var p := a.lerp(b, (i + 0.5) / float(n)) + Vector3(rng.randf_range(-0.3, 0.3), top, rng.randf_range(-0.3, 0.3))
		match rng.randi() % 6:
			0:
				cake(f, p)
			1:
				bit(f, "ball", p + Vector3(0, 0.14, 0), Color(0.82, 0.6, 0.3), Vector3(0.4, 0.26, 0.6))  # a loaf
			2:
				bit(f, "cyl", p + Vector3(0, 0.05, 0), Color(0.9, 0.9, 0.92), Vector3(0.5, 0.04, 0.5))
				for k in 3:
					bit(f, "ball", p + Vector3(rng.randf_range(-0.12, 0.12), 0.14, rng.randf_range(-0.12, 0.12)), [Color(0.9, 0.2, 0.2), Color(0.95, 0.75, 0.2), Color(0.4, 0.75, 0.3)][k], Vector3.ONE * 0.13)
			3:
				bit(f, "cyl", p + Vector3(0, 0.12, 0), GOLD, Vector3(0.5, 0.24, 0.5))  # a punch bowl
				bit(f, "cyl", p + Vector3(0, 0.25, 0), Color(0.85, 0.3, 0.45), Vector3(0.42, 0.02, 0.42), 0.0, 0.6, Color(0.85, 0.3, 0.45))
			4:
				for k in 3:
					bit(f, "cyl", p + Vector3(k * 0.15 - 0.15, 0.1, 0), [Color(0.6, 0.95, 0.7), Color(0.95, 0.85, 0.5), Color(0.9, 0.4, 0.5)][k], Vector3(0.07, 0.2, 0.07))
			_:
				bit(f, "ball", p + Vector3(0, 0.12, 0), Color(0.85, 0.55, 0.3), Vector3(0.55, 0.22, 0.4))  # a roast


func flowers(f: String, c: Vector3, n: int, spread: float) -> void:
	for i in n:
		var p := c + Vector3(rng.randf_range(-spread, spread), 0, rng.randf_range(-spread, spread))
		var col: Color = [Color(0.95, 0.35, 0.5), Color(1.0, 0.85, 0.3), Color(0.7, 0.5, 0.95), Color(1.0, 0.98, 0.95), Color(0.95, 0.5, 0.25)][rng.randi() % 5]
		bit(f, "ball", p + Vector3(0, 0.35, 0), col, Vector3.ONE * rng.randf_range(0.18, 0.3))
		bit(f, "cyl", p + Vector3(0, 0.15, 0), Color(0.25, 0.5, 0.25), Vector3(0.04, 0.3, 0.04))


## A coloured painting in a gold frame on a wall. n is the wall's inward normal.
func painting(f: String, c: Vector3, n: Vector3, w: float, h: float) -> void:
	var yaw := atan2(n.x, n.z)
	var col: Color = [Color(0.3, 0.45, 0.7), Color(0.75, 0.4, 0.3), Color(0.35, 0.6, 0.4), Color(0.8, 0.7, 0.4), Color(0.55, 0.35, 0.6), Color(0.25, 0.3, 0.35)][rng.randi() % 6]
	bit(f, "box", c, GOLD, Vector3(w + 0.4, h + 0.4, 0.12), yaw)
	bit(f, "box", c + n * 0.08, col, Vector3(w, h, 0.04), yaw, 0.35, Color(0.6, 0.55, 0.5))
	# a little sun or moon in the picture
	bit(f, "ball", c + n * 0.11 + Vector3(0, h * 0.2, 0) + Vector3(n.z, 0, -n.x) * w * 0.25, Color(1.0, 0.92, 0.6), Vector3(h * 0.22, h * 0.22, 0.04), yaw)


func smoke_at(p: Vector3) -> void:
	smoke.append(p)


func chimney(f: String, p: Vector3) -> void:
	ch._bx(f, Vector3(2.2, 4.0, 2.2), p + Vector3(0, 2.0, 0), ch._mat(Color(0.5, 0.36, 0.3)))
	ch._bx(f, Vector3(2.6, 0.4, 2.6), p + Vector3(0, 4.1, 0), ch._mat(Color(0.35, 0.3, 0.28)), false)
	bit(f, "box", p + Vector3(0, 4.32, 0), Color(1.0, 0.55, 0.2), Vector3(1.6, 0.05, 1.6), 0.0, 2.0, Color(1.0, 0.5, 0.2))
	smoke_at(p + Vector3(0, 4.6, 0))


func prop(f: String, path: String, world: Vector3, yaw := 0.0, scl := 1.0, solid := false) -> void:
	ch._prop(f, path, world - ch.ORIGIN[f], yaw, scl, solid)


func flock(f: String, c: Vector3, n: int, r: float) -> void:
	var pal := rng.randi() % 2
	var spd := rng.randf_range(0.25, 0.4)
	var base := rng.randf()
	for i in n:
		folk(f, "bird", c + Vector3(rng.randf_range(-2, 2), rng.randf_range(-2, 2), rng.randf_range(-2, 2)), 0.0, FLY, r + rng.randf_range(-2.0, 2.0), spd, fmod(base + i * 0.012, 1.0), pal, 1.6)


func perched(f: String, a: Vector3, b: Vector3, n: int) -> void:
	for i in n:
		var p := a.lerp(b, rng.randf())
		folk(f, "bird", p, rng.randf() * TAU, CHAT, 0.0, rng.randf_range(1.5, 3.0), -1.0, -1, 1.5)


# ---------- the ground: lawns, the stable yard, vegetable plots ----------

func _lawns() -> void:
	var lawn := Perf.surface("grass", Color(0.3, 0.5, 0.28), 0.95)
	var dirt := Perf.surface("dirt", Color(0.5, 0.4, 0.28), 0.95)
	var soil := Perf.surface("dirt", Color(0.36, 0.26, 0.18), 0.95)
	var gravel := Perf.surface("sand", Color(0.7, 0.66, 0.56), 0.95)
	var patches := [
		["hall", lawn, -278, -97, 92, 258],  # the orchard
		["hall", dirt, 97, 278, 92, 258],  # the stable yard
		["hall", soil, 82, 278, -98, -12],  # the kitchen garden
		["hall", lawn, 202, 278, -10, 92],  # the drying green
		["hall", lawn, -278, -202, -98, 28],  # round the bridge house
		["hall", gravel, -200, 80, -21.5, -10.5],  # the strip under the wall-run
		["bailey", lawn, -165, -40, 266, 396],  # the market green
		["bailey", lawn, 40, 165, 266, 396],  # the training green
	]
	for pt in patches:
		ch._bx(pt[0], Vector3(pt[3] - pt[2], 0.04, pt[5] - pt[4]), Vector3((pt[2] + pt[3]) * 0.5, 0.09, (pt[4] + pt[5]) * 0.5), pt[1], false)
	# gravel paths through the orchard and round the courtyard beds
	for z in [130.0, 175.0, 220.0]:
		ch._bx("hall", Vector3(180, 0.05, 3), Vector3(-187, 0.12, z), gravel, false)
	ch._bx("hall", Vector3(3, 0.05, 166), Vector3(-180, 0.12, 175), gravel, false)
	var bed := Perf.surface("grass", Color(0.24, 0.42, 0.24), 0.95)
	for x in [-65.0, -25.0, 25.0, 65.0]:
		for z in [130.0, 175.0, 220.0]:
			ch._bx("hall", Vector3(22, 0.04, 18), Vector3(x, 0.1, z), bed, false)


# ---------- the Hourglass Hall: the ball ----------

func _hall() -> void:
	var f := "hall"
	tag = "ball"
	var marble := Perf.surface("plaster", Color(0.92, 0.88, 0.8), 0.6)
	var pillars: Array = []
	for x in [-46.0, 46.0]:
		for z in [-4.0, 10.0, 24.0, 56.0, 70.0, 84.0]:
			ch._cy(f, 1.3, 30.0, Vector3(x, 15, z), marble, 12)
			ch._cy(f, 1.9, 1.2, Vector3(x, 0.6, z), ch._mat(GOLD, 0.35, 0.7), 12, false)
			ch._cy(f, 1.9, 1.2, Vector3(x, 29.2, z), ch._mat(GOLD, 0.35, 0.7), 12, false)
			pillars.append(Vector3(x, 2.5, z))
	# balconies down both long walls, with guests leaning on the rails
	for s in [-1.0, 1.0]:
		ch._bx(f, Vector3(10, 0.6, 116), Vector3(s * 53, 9.3, 40), marble)
		ch._bx(f, Vector3(0.2, 1.1, 116), Vector3(s * 48.1, 10.15, 40), ch._mat(GOLD, 0.35, 0.7), false)
		for z in range(-16, 98, 3):
			bit(f, "cyl", Vector3(s * 48.1, 10.05, z), Color(0.95, 0.92, 0.85), Vector3(0.12, 0.9, 0.12))
		for z in range(-12, 96, 8):
			lamp(f, Vector3(s * 48.3, 11.0, z))
	# drapes on every wall above the balconies, a great royal banner behind the throne
	var drape_cols := [Color(0.15, 0.45, 0.3), Color(0.85, 0.68, 0.25), Color(0.45, 0.25, 0.55)]
	var k := 0
	for z in range(-10, 96, 12):
		for s in [-1.0, 1.0]:
			bit(f, "box", Vector3(s * 57.85, 19, z), drape_cols[k % 3], Vector3(0.2, 15, 4))
			bit(f, "box", Vector3(s * 57.75, 26.6, z), GOLD, Vector3(0.25, 0.5, 4.3))
		k += 1
	for x in range(-50, 51, 12):
		if absi(x) < 8:
			continue
		bit(f, "box", Vector3(x, 17, -17.85), drape_cols[k % 3], Vector3(4, 18, 0.2))
		bit(f, "box", Vector3(x, 17, 97.85), drape_cols[(k + 1) % 3], Vector3(4, 18, 0.2))
		k += 1
	bit(f, "box", Vector3(0, 16, -17.8), Color(0.12, 0.42, 0.28), Vector3(12, 22, 0.2))
	bit(f, "ball", Vector3(0, 19, -17.6), GOLD, Vector3(5, 5, 0.2), 0.0, 1.0, GOLD)  # the hourglass sun
	# the golden ring round the vault, rugs under the tables
	bit(f, "ring", Vector3(0, 0.12, 40), GOLD, Vector3(16, 0.4, 16), 0.0, 0.6, GOLD)
	# the band
	ch._bx(f, Vector3(12, 0.8, 8), Vector3(36, 0.4, 2), ch._mat(Color(0.45, 0.32, 0.2), 0.6))
	for i in 9:
		var p := Vector3(33.5 + (i / 3) * 2.6, 0.8, -0.8 + (i % 3) * 2.2)
		folk(f, "musician", p, PI * 0.5, HOP, 0.0, 2.2, -1.0, i % 3)
		bit(f, "box", p + Vector3(-0.6, 0.6, 0), Color(0.2, 0.15, 0.1), Vector3(0.3, 0.04, 0.4))
	folk(f, "suit", Vector3(30.6, 0.8, 1.4), -PI * 0.5, HOP, 0.0, 3.0, -1.0, 1, 1.1)  # the conductor, facing the band
	# buffets either side, piled with food
	var cloth := Plush.fabric(Color(0.97, 0.96, 0.93))
	var tables := [[Vector3(-38, 0, 14), Vector3(-38, 0, 34)], [Vector3(-38, 0, 48), Vector3(-38, 0, 68)],
		[Vector3(38, 0, 18), Vector3(38, 0, 34)], [Vector3(38, 0, 48), Vector3(38, 0, 64)]]
	var avoid: Array = pillars.duplicate()
	for t in tables:
		var a: Vector3 = t[0]
		var b: Vector3 = t[1]
		ch._bx(f, Vector3(2.4, 1.0, b.z - a.z), (a + b) * 0.5 + Vector3(0, 0.5, 0), cloth)
		feast(f, a + Vector3(0, 0, 0.6), b - Vector3(0, 0, 0.6), 1.0)
		for z in range(int(a.z) + 1, int(b.z), 3):
			folk(f, "waiter" if rng.randf() < 0.3 else ["gown", "suit"][rng.randi() % 2], Vector3(a.x + (2.0 if a.x < 0 else -2.0), 0, z), PI * 0.5 if a.x < 0 else -PI * 0.5, CHAT)
		avoid.append(Vector3((a.x + b.x) * 0.5, 4.0, (a.z + b.z) * 0.5))
		for z2 in [a.z, (a.z + b.z) * 0.5, b.z]:
			avoid.append(Vector3(a.x, 2.0, z2))
	avoid.append(Vector3(36, 5.0, 2))  # the band
	avoid.append(Vector3(0, 6.0, 40))  # the vault
	# the banquet tables: food and a ring of guests round each
	for x in [-30.0, -20.0, 20.0, 30.0]:
		for z in [20.0, 45.0, 70.0]:
			feast(f, Vector3(x - 2.6, 0, z), Vector3(x + 2.6, 0, z), 1.0)
			for i in 4:
				for s in [-1.0, 1.0]:
					var p := Vector3(x - 2.1 + i * 1.4, 0, z + s * 1.7)
					folk(f, ["gown", "suit"][rng.randi() % 2], p, 0.0 if s > 0 else PI, CHAT)
			avoid.append(Vector3(x, 3.0, z))
	# the dance floor: couples waltzing all down the carpet
	var couples := 0
	var tries := 0
	while couples < 70 and tries < 400:
		tries += 1
		var c := Vector3(rng.randf_range(-15, 15), 0, rng.randf_range(4, 92))
		if c.distance_to(Vector3(0, 0, 40)) < 9.0:
			continue
		var ok := true
		for a in avoid:
			if Vector2(c.x - a.x, c.z - a.z).length() < 1.6 + a.y * 0.5:
				ok = false
				break
		if not ok:
			continue
		avoid.append(Vector3(c.x, 0.5, c.z))
		var ph := rng.randf()
		var sp := rng.randf_range(1.1, 1.6)
		folk(f, "gown", c, 0.0, WALTZ, 0.45, sp, ph)
		folk(f, "suit", c, 0.0, WALTZ, 0.45, sp, fmod(ph + 0.5, 1.0))
		couples += 1
	# people talking everywhere else, people walking between them, waiters with trays
	for i in 48:
		var c := _free_spot(-55, 55, -8, 96, avoid, 2.6)
		if absf(c.x) < 15.0 and c.z > 4.0 and c.z < 92.0:
			continue  # not on the dance floor
		cluster(f, ["gown", "suit", "suit", "gown", "gown"], c, rng.randi_range(4, 7), rng.randf_range(1.1, 1.6))
		avoid.append(Vector3(c.x, 1.2, c.z))
	_walk_in(f, ["gown", "suit"], -44, -18, -10, 96, 18, 6, 18, 0.0, 0.9, 0.0)
	_walk_in(f, ["gown", "suit"], 18, 44, -10, 96, 18, 6, 18, 0.0, 0.9, 0.0)
	_walk_in(f, ["waiter"], -44, 44, -8, 96, 26, 8, 22, 0.0, 1.3)
	# on the balconies
	for s in [-1.0, 1.0]:
		var z := -14.0
		while z < 96.0:
			z += rng.randf_range(3.0, 7.0)
			var n := rng.randi_range(2, 4)
			for i in n:
				folk(f, ["gown", "suit"][rng.randi() % 2], Vector3(s * rng.randf_range(49.2, 50.5), 9.6, z + i * 0.8), -PI * 0.5 if s < 0 else PI * 0.5, CHAT)
		_walk_in(f, ["gown", "suit", "waiter"], s * 52 - 2, s * 52 + 2, -14, 94, 6, 10, 26, 9.6, 0.9, PI * 0.5)
	# courtiers bowing before the king, and his guard of honour
	for i in 10:
		folk(f, ["gown", "suit"][i % 2], Vector3(-9 + i * 2, 0, -3.5 + rng.randf_range(-0.5, 0.5)), 0.0, CHAT, 0.0, 0.6)
	for x in [-14.0, -10.0, 10.0, 14.0]:
		folk(f, "soldier", Vector3(x, 1.0, -12), PI, STILL, 0.0, 1.0, -1.0, 0, 1.15)
	# a fountain of punch and towers of cake at the vault's foot
	for a in 8:
		var p := Vector3(0, 0, 40) + Vector3(cos(a * TAU / 8), 0, sin(a * TAU / 8)) * 8.0
		flowers(f, p, 4, 0.5)
	tag = ""


# ---------- the kitchens ----------

func _kitchen() -> void:
	var f := "hall"
	var counter: Material = ch._mat(Color(0.55, 0.5, 0.45), 0.6, 0.2)
	# more prep tables and everything on them
	for t in [[Vector3(76, 0, 15), Vector3(94, 0, 15)], [Vector3(76, 0, 65), Vector3(94, 0, 65)], [Vector3(164, 0, 60), Vector3(180, 0, 60)]]:
		var a: Vector3 = t[0]
		var b: Vector3 = t[1]
		ch._bx(f, Vector3(b.x - a.x, 1.0, 2), (a + b) * 0.5 + Vector3(0, 0.5, 0), counter)
		feast(f, a, b, 1.0)
	for z in [20.0, 40.0, 60.0]:
		feast(f, Vector3(101, 0, z), Vector3(149, 0, z), 1.0)
		# a rack of hanging pots over each counter
		ch._bx(f, Vector3(48, 0.12, 0.12), Vector3(125, 3.6, z), ch._mat(Color(0.25, 0.22, 0.2), 0.5, 0.6), false)
		for x in range(103, 148, 3):
			bit(f, "cyl", Vector3(x, 3.1, z), Color(0.55, 0.38, 0.25) if x % 2 else Color(0.4, 0.42, 0.45), Vector3(0.5, 0.45, 0.5))
	# the great hearth at the east end, with a spit and a cauldron
	ch._bx(f, Vector3(3, 7, 16), Vector3(196.5, 3.5, 40), ch._mat(Color(0.45, 0.3, 0.25)))
	bit(f, "box", Vector3(194.9, 1.6, 40), Color(1.0, 0.5, 0.15), Vector3(0.3, 2.8, 11), 0.0, 3.0, Color(1.0, 0.45, 0.12))
	ch._bx(f, Vector3(0.15, 0.15, 12), Vector3(193.5, 2.0, 40), ch._mat(Color(0.3, 0.3, 0.32), 0.5, 0.7), false)
	bit(f, "ball", Vector3(193.5, 2.0, 40), Color(0.8, 0.5, 0.25), Vector3(1.0, 0.9, 2.2))  # a whole roast on the spit
	ch._cy(f, 1.1, 1.4, Vector3(191.5, 0.7, 47), ch._mat(Color(0.2, 0.2, 0.22), 0.5, 0.6), 12)
	bit(f, "cyl", Vector3(191.5, 1.42, 47), Color(0.5, 0.9, 0.5), Vector3(1.9, 0.04, 1.9), 0.0, 1.2, Color(0.4, 0.9, 0.5))
	# shelves, sacks and barrels round the walls
	for x in range(66, 140, 8):
		prop(f, "dungeon/shelves.gltf", Vector3(x, 0, 87), PI, 2.0, true)
	for c in [Vector3(66, 0, -4), Vector3(66, 0, 86), Vector3(160, 0, -5), Vector3(130, 0, -5)]:
		prop(f, "dungeon/box_stacked.gltf", c, rng.randf() * TAU, 2.0, true)
		prop(f, "dungeon/keg.gltf", c + Vector3(3, 0, 0), 0.0, 2.0, true)
	for i in 14:
		model(f, "Bag", Vector3(rng.randf_range(155, 185), 0, rng.randf_range(-6, 2)), rng.randf() * TAU, 1.1)  # flour sacks
	# washing up: tubs and towers of plates
	for x in [72.0, 80.0, 88.0]:
		ch._cy(f, 1.0, 0.9, Vector3(x, 0.45, 76), ch._mat(Color(0.55, 0.4, 0.28)), 12)
		bit(f, "cyl", Vector3(x, 0.92, 76), Color(0.6, 0.8, 0.95), Vector3(1.8, 0.04, 1.8), 0.0, 0.4, Color(0.5, 0.7, 0.9))
		for s in 3:
			bit(f, "cyl", Vector3(x + 1.6, 0.3 + s * 0.04, 78 + s * 0.6), WHITE, Vector3(0.5, 0.6, 0.5))
	for x in range(70, 196, 10):
		for z in [10.0, 30.0, 50.0, 70.0]:
			lamp(f, Vector3(x, 8.0, z))
	# the cooks, the maids, the waiters running food to the hall
	_walk_in(f, ["cook"], 98, 152, 26, 34, 10, 14, 40, 0.0, 1.2, 0.0)
	_walk_in(f, ["cook"], 98, 152, 46, 54, 10, 14, 40, 0.0, 1.2, 0.0)
	_walk_in(f, ["cook"], 98, 152, 66, 74, 8, 14, 40, 0.0, 1.2, 0.0)
	for x in [80.0, 100.0, 140.0, 170.0]:
		cluster(f, ["cook"], Vector3(x, 0, 80.5), 3, 1.3)
	for z in [20.0, 40.0, 60.0]:
		for i in 5:
			folk(f, "cook", Vector3(104 + i * 10 + rng.randf_range(-2, 2), 0, z + 1.6), 0.0, WORK, [STIR, SCRUB, CHOP][rng.randi() % 3], rng.randf_range(0.8, 1.3))
			folk(f, "cook", Vector3(104 + i * 10 + rng.randf_range(-2, 2), 0, z - 1.6), PI, WORK, [STIR, SCRUB, CHOP][rng.randi() % 3], rng.randf_range(0.8, 1.3))
	_walk_in(f, ["waiter"], 62, 100, 28, 52, 14, 20, 36, 0.0, 1.5, 0.0)
	_walk_in(f, ["gown"], 155, 190, 20, 80, 6, 10, 30, 0.0, 1.0)
	cluster(f, ["cook", "waiter"], Vector3(176, 0, 70), 4, 1.4)
	_walk_in(f, ["porter"], 66, 160, -4, 6, 6, 20, 50, 0.0, 1.0, 0.0)


# ---------- the royal study and treasury ----------

func _study() -> void:
	var f := "hall"
	for x in [-178.0, -164.0, -150.0]:
		for z in [3.0, 10.0, 17.0, 24.0, 56.0, 63.0, 70.0, 77.0]:
			prop(f, "office/bookcaseClosedWide.glb", Vector3(x, 0, z), PI * 0.5, 2.0, true)
	for nook in [Vector3(-125, 0, 12), Vector3(-125, 0, 70), Vector3(-90, 0, 14)]:
		prop(f, "furniture/rug_rectangle_A.gltf", nook, 0.0, 4.0)
		prop(f, "furniture/armchair.gltf", nook + Vector3(-3, 0, 0), PI * 0.5, 2.0, true)
		prop(f, "furniture/armchair.gltf", nook + Vector3(3, 0, 0), -PI * 0.5, 2.0, true)
		prop(f, "furniture/couch.gltf", nook + Vector3(0, 0, -3.5), 0.0, 2.0, true)
		prop(f, "furniture/lamp_standing.gltf", nook + Vector3(4.5, 0, -3), 0.0, 2.0)
		prop(f, "furniture/book_set.gltf", nook + Vector3(0, 0.0, 0), 0.0, 2.0)
		cluster(f, ["suit", "gown", "suit"], nook + Vector3(0, 0, 2.5), 4, 1.4)
	for p in [Vector3(-140, 0, 28), Vector3(-140, 0, 52), Vector3(-100, 0, 28), Vector3(-100, 0, 52)]:
		ch._bx(f, Vector3(1.6, 1.2, 1.6), p + Vector3(0, 0.6, 0), ch._mat(Color(0.85, 0.83, 0.78)))
		folk(f, "statue", p + Vector3(0, 1.2, 0), PI if p.z < 40 else 0.0, STILL, 0.0, 1.0, -1.0, 0, 1.3)
		cluster(f, ["gown", "suit"], p + Vector3(3.5, 0, 0), 3, 1.1)
	# the globe
	ch._cy(f, 0.25, 1.4, Vector3(-110, 0.7, 58), ch._mat(GOLD, 0.3, 0.8), 8)
	bit(f, "ball", Vector3(-110, 2.5, 58), Color(0.25, 0.5, 0.75), Vector3.ONE * 2.2)
	bit(f, "ring", Vector3(-110, 2.5, 58), GOLD, Vector3(2.6, 2.6, 2.6), 0.0)
	# paintings on the long walls
	for x in range(-192, -64, 10):
		painting(f, Vector3(x, 6, -7.9), Vector3(0, 0, 1), 5.0, 3.4)
		painting(f, Vector3(x, 6, 87.9), Vector3(0, 0, -1), 5.0, 3.4)
	# the treasury corner: gold everywhere
	for i in 10:
		prop(f, "dungeon/chest_gold.gltf", Vector3(rng.randf_range(-84, -66), 0, rng.randf_range(58, 76)), rng.randf() * TAU, 1.8)
		prop(f, "dungeon/coin_stack_large.gltf", Vector3(rng.randf_range(-84, -66), 0, rng.randf_range(56, 80)), rng.randf() * TAU, 2.2)
	for i in 40:
		bit(f, "cyl", Vector3(rng.randf_range(-86, -64), 0.05, rng.randf_range(54, 84)), GOLD, Vector3(0.3, 0.06, 0.3), 0.0, 0.8, GOLD)
	for c in [Vector3(-196, 0, -6), Vector3(-66, 0, -6), Vector3(-66, 0, 86), Vector3(-196, 0, 86), Vector3(-120, 0, 40), Vector3(-80, 0, 40)]:
		prop(f, "office/pottedPlant.glb", c, 0.0, 2.2)
	for x in range(-190, -64, 12):
		for z in [10.0, 40.0, 70.0]:
			lamp(f, Vector3(x, 7.5, z))
	# scholars, clerks, guests on a tour of the treasures
	_walk_in(f, ["suit"], -174, -168, 0, 28, 4, 8, 20, 0.0, 0.8, PI * 0.5)
	_walk_in(f, ["suit"], -160, -154, 52, 80, 4, 8, 20, 0.0, 0.8, PI * 0.5)
	_walk_in(f, ["gown", "suit"], -140, -66, 30, 50, 14, 10, 40, 0.0, 0.9, 0.0)
	for i in 8:
		cluster(f, ["gown", "suit"], _free_spot(-140, -70, 0, 84, [Vector3(-125, 4, 12), Vector3(-125, 4, 70), Vector3(-90, 4, 14), Vector3(-75, 10, 68), Vector3(-110, 3, 58)], 2.0), rng.randi_range(3, 5), 1.2)
	cluster(f, ["suit"], Vector3(-182, 0, 37), 3, 1.6)  # clerks round the ledger desk


# ---------- the north gallery: portraits, statues, strollers (seen through its glass roof) ----------

func _gallery() -> void:
	var f := "roofs"
	ch._bx(f, Vector3(274, 0.05, 62), Vector3(-60, 0.03, -55), Perf.surface("tiles", Color(0.86, 0.82, 0.76), 0.6), false)
	ch._bx(f, Vector3(270, 0.06, 6), Vector3(-60, 0.07, -55), Perf.surface("carpet", Color(0.55, 0.12, 0.16), 0.95), false)
	for x in range(-194, 76, 9):
		painting(f, Vector3(x, 6.5, -85.9), Vector3(0, 0, 1), 5.0, 3.6)
		painting(f, Vector3(x, 6.5, -24.1), Vector3(0, 0, -1), 5.0, 3.6)
		if x % 2 == 0:
			painting(f, Vector3(x + 4, 13.0, -85.9), Vector3(0, 0, 1), 3.0, 2.4)
			painting(f, Vector3(x + 4, 13.0, -24.1), Vector3(0, 0, -1), 3.0, 2.4)
	var plinth: Material = ch._mat(Color(0.85, 0.83, 0.78))
	var spots: Array = []
	for x in range(-186, 70, 24):
		for z in [-44.0, -66.0]:
			ch._bx(f, Vector3(2.4, 1.5, 2.4), Vector3(x, 0.75, z), plinth)
			folk(f, "statue", Vector3(x, 1.5, z), 0.0 if z > -55 else PI, STILL, 0.0, 1.0, -1.0, 0, 2.2)
			spots.append(Vector3(x, 3.0, z))
			if rng.randf() < 0.6:
				cluster(f, ["gown", "suit"], Vector3(x, 0, z + (4.0 if z > -55 else -4.0)), rng.randi_range(2, 4), 1.1)
		prop(f, "office/pottedPlant.glb", Vector3(x + 12, 0, -28), 0.0, 2.2)
		prop(f, "office/pottedPlant.glb", Vector3(x + 12, 0, -82), 0.0, 2.2)
		ch._bx(f, Vector3(3, 0.5, 0.8), Vector3(x + 12, 0.25, -50), ch._mat(Color(0.4, 0.28, 0.18)), false)  # benches
		ch._bx(f, Vector3(3, 0.5, 0.8), Vector3(x + 12, 0.25, -60), ch._mat(Color(0.4, 0.28, 0.18)), false)
	for x in range(-180, 76, 30):
		for a in 10:
			lamp(f, Vector3(x, 15, -55) + Vector3(cos(a * TAU / 10), 0, sin(a * TAU / 10)) * 2.2)
		bit(f, "ring", Vector3(x, 15, -55), GOLD, Vector3(4.6, 3.0, 4.6))
	_walk_in(f, ["gown", "suit"], -195, 75, -60, -50, 30, 20, 50, 0.0, 0.8, 0.0)
	for i in 30:
		var x := rng.randf_range(-192, 72)
		var z: float = [-81.0, -29.0][rng.randi() % 2]
		cluster(f, ["gown", "suit"], Vector3(x, 0, z), rng.randi_range(2, 3), 0.9)


## The glass roof over the gallery (walkable): a glass slab and an iron frame.
func glass_roof(f: String, x0: float, x1: float, z0: float, z1: float, y: float) -> void:
	ch._bx(f, Vector3(x1 - x0, 0.3, z1 - z0), Vector3((x0 + x1) * 0.5, y - 0.15, (z0 + z1) * 0.5), glass())
	var iron: Material = ch._mat(Color(0.22, 0.24, 0.26), 0.5, 0.6)
	var x := x0
	while x <= x1 + 0.1:
		ch._bx(f, Vector3(0.3, 0.12, z1 - z0), Vector3(x, y + 0.02, (z0 + z1) * 0.5), iron, false)
		x += 8.0
	ch._bx(f, Vector3(x1 - x0, 0.12, 0.3), Vector3((x0 + x1) * 0.5, y + 0.02, (z0 + z1) * 0.5), iron, false)
	# a stone rim round the edge
	for s in [z0 + 1.0, z1 - 1.0]:
		ch._bx(f, Vector3(x1 - x0, 0.3, 2.0), Vector3((x0 + x1) * 0.5, y - 0.15, s), ch._mat(Color(0.32, 0.3, 0.34)), false)
	for s in [x0 + 1.0, x1 - 1.0]:
		ch._bx(f, Vector3(2.0, 0.3, z1 - z0), Vector3(s, y - 0.15, (z0 + z1) * 0.5), ch._mat(Color(0.32, 0.3, 0.34)), false)


# ---------- the courtyard gardens ----------

func _courtyard() -> void:
	var f := "hall"
	var hedge: Material = ch._mat(Color(0.16, 0.36, 0.2))
	for x in [-65.0, -25.0, 25.0, 65.0]:
		for z in [130.0, 175.0, 220.0]:
			for s in [-1.0, 1.0]:
				ch._bx(f, Vector3(22, 0.9, 1.0), Vector3(x, 0.45, z + s * 9.0), hedge)
				ch._bx(f, Vector3(1.0, 0.9, 6.0), Vector3(x + s * 11.0, 0.45, z - 6.0), hedge)
				ch._bx(f, Vector3(1.0, 0.9, 6.0), Vector3(x + s * 11.0, 0.45, z + 6.0), hedge)
			bit(f, "ball", Vector3(x, 1.4, z), Color(0.18, 0.42, 0.24), Vector3(2.6, 2.8, 2.6))  # topiary
			bit(f, "cyl", Vector3(x, 0.3, z), Color(0.5, 0.35, 0.22), Vector3(0.4, 0.6, 0.4))
			flowers(f, Vector3(x - 6, 0, z), 14, 3.5)
			flowers(f, Vector3(x + 6, 0, z), 14, 3.5)
	# the great fountain on the avenue
	ch._cy(f, 7.0, 1.0, Vector3(0, 0.5, 180), Perf.surface("rock", Color(0.65, 0.65, 0.66), 0.8), 24)
	bit(f, "cyl", Vector3(0, 1.0, 180), Color(0.3, 0.65, 0.85), Vector3(13, 0.1, 13), 0.0, 0.8, Color(0.25, 0.55, 0.75))
	ch._cy(f, 0.8, 4.0, Vector3(0, 3.0, 180), Perf.surface("rock", Color(0.7, 0.7, 0.7), 0.8), 10)
	folk(f, "statue", Vector3(0, 5.0, 180), 0.0, STILL, 0.0, 1.0, 0.0, 0, 2.4)
	for a in 12:
		bit(f, "ball", Vector3(0, 1.2, 180) + Vector3(cos(a * TAU / 12), 0, sin(a * TAU / 12)) * 6.4, Color(0.8, 0.92, 1.0), Vector3(0.35, 0.8, 0.35), 0.0, 1.0, Color(0.6, 0.8, 1.0))
	# giant statues guarding the inner gate
	for x in [-16.0, 16.0]:
		ch._bx(f, Vector3(4, 3, 4), Vector3(x, 1.5, 248), ch._mat(Color(0.6, 0.6, 0.62)))
		folk(f, "statue", Vector3(x, 3, 248), 0.0, STILL, 0.0, 1.0, 0.0, 0, 5.5)
	# lamps down the avenue with strings of lights across
	for z in range(112, 250, 12):
		for x in [-9.0, 9.0]:
			ch._cy(f, 0.15, 4.0, Vector3(x, 2, z), ch._mat(Color(0.15, 0.14, 0.13)), 6, false)
			lamp(f, Vector3(x, 4.3, z))
		for i in 7:
			lamp(f, Vector3(-7.5 + i * 2.5, 5.2 - 0.6 * sin(PI * i / 6.0), z), [Color(1.0, 0.5, 0.5), Color(1.0, 0.85, 0.4), Color(0.5, 0.9, 0.6), Color(0.6, 0.7, 1.0)][i % 4])
	# lanterns between the colonnade's columns
	for z in range(116, 250, 12):
		for x in [-95.0, 95.0]:
			lamp(f, Vector3(x, 10.5, z))
	# guests in the gardens: strolling couples, groups by the beds and the fountain, performers
	_walk_in(f, ["gown", "suit"], -6, 6, 104, 250, 16, 20, 60, 0.0, 0.9, PI * 0.5)
	_walk_in(f, ["gown", "suit"], -90, -10, 104, 250, 28, 10, 30, 0.0, 0.85)
	_walk_in(f, ["gown", "suit"], 10, 90, 104, 250, 28, 10, 30, 0.0, 0.85)
	for a in 8:
		var p := Vector3(0, 0, 180) + Vector3(cos(a * TAU / 8), 0, sin(a * TAU / 8)) * 9.0
		cluster(f, ["gown", "suit"], p, 3, 1.0)
	for x in [-45.0, -5.0, 45.0]:
		for z in [152.0, 198.0]:
			cluster(f, ["gown", "suit", "gown"], Vector3(x + 2.0, 0, z), rng.randi_range(3, 6), 1.3)
	for p in [Vector3(-30, 0, 115), Vector3(30, 0, 115), Vector3(-50, 0, 240), Vector3(50, 0, 240)]:
		for i in 3:
			folk(f, "musician", p + Vector3(i * 1.3, 0, 0), 0.0, HOP, 0.0, 2.0, -1.0, i % 3)
		cluster(f, ["gown", "suit"], p + Vector3(1.3, 0, -3.5), 6, 2.0)
	for i in 50:
		folk(f, "bird", Vector3(rng.randf_range(-90, 90), 0, rng.randf_range(108, 250)), rng.randf() * TAU, CHAT, 0.0, rng.randf_range(2.0, 3.5), -1.0, -1, 1.5)
	flock(f, Vector3(0, 30, 180), 24, 18.0)
	flock(f, Vector3(-60, 26, 140), 16, 10.0)
	flock(f, Vector3(60, 34, 220), 18, 14.0)


# ---------- the grounds between the walls and the palace ----------

func _grounds() -> void:
	var f := "hall"
	# west: the orchard and rose garden
	prop(f, "nature/CommonTree_1.gltf", Vector3(-230, 0, 120), 0.0, 1.6)
	for i in 34:
		var p := Vector3(rng.randf_range(-265, -110), 0, rng.randf_range(100, 250))
		if absf(p.x + 180) < 8.0:
			continue
		prop(f, ["nature/CommonTree_1.gltf", "nature/CommonTree_2.gltf", "nature/CommonTree_3.gltf"][i % 3], p, rng.randf() * TAU, rng.randf_range(1.2, 1.8))
	ch._scatter(f, "nature/Bush_Common_Flowers.gltf", Vector2(-185, 175) - Vector2(ch.ORIGIN[f].x, ch.ORIGIN[f].z), Vector2(150, 150), 80, 1.0, 1.6, Callable(), 31)
	for z in range(110, 250, 20):
		cluster(f, ["gown", "suit"], Vector3(rng.randf_range(-250, -120), 0, z), rng.randi_range(2, 4), 1.1)
	_walk_in(f, ["gown", "suit"], -260, -110, 100, 250, 24, 10, 40, 0.0, 0.8)
	# a gazebo with a string quartet
	ch._cy(f, 6.0, 0.5, Vector3(-180, 0.25, 175), ch._mat(Color(0.92, 0.9, 0.85)), 12)
	for a in 8:
		ch._cy(f, 0.25, 4.0, Vector3(-180, 2.5, 175) + Vector3(cos(a * TAU / 8), 0, sin(a * TAU / 8)) * 5.4, ch._mat(Color(0.95, 0.93, 0.88)), 6)
	ch._cyl(f, 0.0, 6.8, 3.0, Vector3(-180, 6.0, 175) - ch.ORIGIN[f], Perf.surface("rooftiles", Color(0.2, 0.42, 0.3), 0.8), 8, false)
	for i in 4:
		folk(f, "musician", Vector3(-181.5 + i, 0.5, 175), 0.0, HOP, 0.0, 1.5, -1.0, i % 3)
	cluster(f, ["gown", "suit"], Vector3(-180, 0.5, 178), 6, 2.6)
	# east: the stables and the carriage park
	var wood: Material = ch._mat(Color(0.45, 0.32, 0.2))
	for z in range(110, 250, 16):
		for x in [130.0, 160.0, 190.0, 220.0, 250.0]:
			if rng.randf() < 0.25:
				continue
			_carriage(f, Vector3(x, 0, z), PI * 0.5 * (1 if rng.randf() < 0.5 else -1))
	for i in 16:
		cluster(f, ["suit", "porter", "porter"], _free_spot(110, 265, 105, 250, [], 0.0), rng.randi_range(2, 4), 1.2)
	_walk_in(f, ["porter"], 105, 265, 100, 250, 24, 14, 40, 0.0, 1.0)
	for i in 30:
		bit(f, "box", Vector3(rng.randf_range(110, 270), 0.5, rng.randf_range(100, 255)), Color(0.85, 0.75, 0.4), Vector3(1.4, 1.0, 1.0), rng.randf() * TAU)  # hay bales
	for z in [120.0, 180.0, 240.0]:
		ch._bx(f, Vector3(4, 0.8, 1.2), Vector3(108, 0.4, z), wood)
	# north-east: the kitchen garden, laundry lines and the gardeners
	for x in range(95, 270, 6):
		for z in range(-90, -20, 5):
			bit(f, "ball", Vector3(x + rng.randf_range(-0.5, 0.5), 0.3, z), [Color(0.3, 0.6, 0.3), Color(0.45, 0.7, 0.3), Color(0.9, 0.5, 0.2), Color(0.8, 0.2, 0.25)][posmod(x / 6 + z, 4)], Vector3(1.2, 0.6, 1.2))
	_walk_in(f, ["porter", "cook"], 95, 270, -95, -18, 20, 10, 30, 0.0, 0.8)
	for x in range(210, 270, 14):
		for z in [10.0, 40.0, 70.0]:
			_laundry(f, Vector3(x, 0, z), 10.0, 3.0)
	_walk_in(f, ["gown"], 205, 270, 0, 85, 10, 10, 30, 0.0, 0.8)
	# north-west, round the bridge house: a well, wood stacks, the soldiers' cook fire
	ch._cy(f, 1.5, 1.2, Vector3(-240, 0.6, 0), ch._mat(Color(0.5, 0.48, 0.45)), 12)
	for i in 6:
		prop(f, "dungeon/crates_stacked.gltf", Vector3(-265 + i * 9, 0, -60), 0.0, 2.0, true)
	cluster(f, ["porter", "cook"], Vector3(-240, 0, -30), 6, 2.2)
	bit(f, "cone", Vector3(-240, 0.6, -30), Color(1.0, 0.5, 0.15), Vector3(1.0, 1.2, 1.0), 0.0, 3.0, Color(1.0, 0.5, 0.15))
	_walk_in(f, ["porter"], -270, -205, -95, 25, 12, 10, 30, 0.0, 0.9)
	# the strip between the wings and the gallery: lanterns and topiary
	for x in range(-196, 78, 8):
		lamp(f, Vector3(x, 3.5, -16))
		if absf(x + 140) > 5.0 and absf(x + 119) > 3.0 and absf(x + 160) > 3.0:
			bit(f, "ball", Vector3(x + 4, 0.9, -16), Color(0.16, 0.4, 0.22), Vector3(1.6, 1.8, 1.6))


## A guest's car (a long black limousine or a saloon) with a chauffeur waiting by the door.
func _carriage(f: String, p: Vector3, yaw: float) -> void:
	var cols := [Color(0.06, 0.06, 0.07), Color(0.06, 0.06, 0.07), Color(0.85, 0.86, 0.88), Color(0.15, 0.2, 0.32), Color(0.4, 0.08, 0.1)]
	var c: Color = cols[rng.randi() % cols.size()]
	var fwd := Vector3(-sin(yaw), 0, -cos(yaw))
	var side := Vector3(cos(yaw), 0, -sin(yaw))
	var long := 5.6 if rng.randf() < 0.5 else 4.2
	bit(f, "box", p + Vector3(0, 0.7, 0), c, Vector3(1.9, 0.75, long), yaw)
	bit(f, "box", p + Vector3(0, 1.35, 0) - fwd * 0.2, c, Vector3(1.7, 0.6, long - 2.2), yaw)
	bit(f, "box", p + Vector3(0, 1.35, 0) - fwd * 0.2, Color(0.12, 0.16, 0.22), Vector3(1.74, 0.46, long - 2.3), yaw)
	for e in [-1.0, 1.0]:
		for s in [-1.0, 1.0]:
			bit(f, "cyl", p + side * s * 0.95 + fwd * e * (long * 0.5 - 0.9) + Vector3(0, 0.36, 0), Color(0.06, 0.06, 0.07), Vector3(0.72, 0.25, 0.72), yaw, 0.0, Color.BLACK, PI * 0.5)
		bit(f, "box", p + fwd * (long * 0.5 + 0.01) + side * e * 0.62 + Vector3(0, 0.78, 0), Color(1.0, 0.97, 0.85), Vector3(0.36, 0.14, 0.04), yaw, 1.2)
		bit(f, "box", p - fwd * (long * 0.5 + 0.01) + side * e * 0.62 + Vector3(0, 0.78, 0), Color(1.0, 0.15, 0.1), Vector3(0.36, 0.14, 0.04), yaw, 1.2)
	bit(f, "cyl", p + fwd * (long * 0.5 - 0.3) + side * 0.6 + Vector3(0, 1.35, 0), Color(0.15, 0.45, 0.3), Vector3(0.04, 0.5, 0.04), yaw)  # a little pennant
	folk(f, "suit", p + side * 1.6 + Vector3(0, 0, 0), yaw, CHAT, 5.0 if rng.randf() < 0.4 else 0.0, 0.8, -1.0, 0)  # the chauffeur


func _laundry(f: String, p: Vector3, length: float, h: float) -> void:
	for s in [-0.5, 0.5]:
		ch._cy(f, 0.08, h, p + Vector3(s * length, h * 0.5, 0), ch._mat(Color(0.4, 0.3, 0.2)), 6, false)
	ch._bx(f, Vector3(length, 0.03, 0.03), p + Vector3(0, h - 0.1, 0), ch._mat(Color(0.85, 0.85, 0.8)), false)
	var n := int(length / 1.4)
	for i in n:
		var col: Color = [Color(0.95, 0.95, 0.92), Color(0.9, 0.5, 0.6), Color(0.5, 0.7, 0.95), Color(0.95, 0.85, 0.4), Color(0.6, 0.85, 0.6)][rng.randi() % 5]
		bit(f, "box", p + Vector3(-length * 0.5 + 0.7 + i * 1.4, h - 0.75, 0), col, Vector3(1.0, 1.2, 0.05))


# ---------- the bailey: carriages arriving, a market, soldiers on drill ----------

func _bailey() -> void:
	var f := "bailey"
	# guests' cars queued down the west of the road, guests getting out and walking in
	for z in range(280, 392, 14):
		_carriage(f, Vector3(-28, 0, z), PI)
		cluster(f, ["gown", "suit"], Vector3(-22, 0, z + 3), rng.randi_range(2, 4), 1.0)
	_walk_in(f, ["gown", "suit"], -20, -12, 262, 395, 26, 20, 70, 0.0, 1.0, PI * 0.5)
	# the market for the ball: stalls with vendors and customers
	var awn := [Color(0.85, 0.3, 0.3), Color(0.3, 0.55, 0.8), Color(0.95, 0.8, 0.35), Color(0.35, 0.65, 0.4)]
	for x in [-150.0, -90.0]:
		for z in range(285, 390, 18):
			var c: Color = awn[posmod(int(z) / 18 + int(x), 4)]
			# white pop-up marquees with a coloured valance, over clothed tables
			ch._bx(f, Vector3(5, 1.0, 2.0), Vector3(x, 0.5, z), ch._mat(Color(0.95, 0.95, 0.93)))
			ch._bx(f, Vector3(5.6, 0.15, 3.2), Vector3(x, 3.0, z + 0.4), ch._mat(Color(0.97, 0.97, 0.96)), false)
			ch._bx(f, Vector3(5.64, 0.3, 3.24), Vector3(x, 2.82, z + 0.4), Plush.fabric(c), false)
			for s in [-2.4, 2.4]:
				ch._cy(f, 0.06, 3.0, Vector3(x + s, 1.5, z + 0.9), ch._mat(Color(0.78, 0.79, 0.81), 0.4, 0.6), 6, false)
			feast(f, Vector3(x - 2.0, 0, z), Vector3(x + 2.0, 0, z), 1.0)
			folk(f, ["porter", "cook"][rng.randi() % 2], Vector3(x, 0, z - 1.6), 0.0, CHAT, 0.0, 1.6)
			cluster(f, ["gown", "suit", "porter"], Vector3(x, 0, z + 3.6), rng.randi_range(2, 5), 1.2)
			lamp(f, Vector3(x, 2.6, z + 1.4))
	_walk_in(f, ["gown", "suit", "porter"], -165, -75, 270, 395, 30, 10, 40, 0.0, 0.9)
	# soldiers on drill, marching in step on the parade ground
	for sq in 4:
		var base := Vector3(-30 + (sq % 2) * 40, 0, 272 + (sq / 2) * 10)
		var ph := rng.randf()
		for r in 3:
			for c in 6:
				folk(f, "soldier", base + Vector3(c * 1.4 - 3.5, 0, r * 1.6), 0.0, MARCH, 24.0, 1.4, ph, 0, 1.0)
	folk(f, "soldier", Vector3(-10, 0, 268), 0.0, HOP, 0.0, 1.2, -1.0, 1, 1.1)  # the drill sergeant
	# the training yard: dummies, targets and sparring pairs
	for i in 8:
		var p := Vector3(90 + (i % 4) * 14, 0, 290 + (i / 4) * 14)
		ch._cy(f, 0.12, 2.0, p + Vector3(0, 1.0, 0), ch._mat(Color(0.45, 0.32, 0.2)), 6, false)
		bit(f, "ball", p + Vector3(0, 1.6, 0), Color(0.85, 0.78, 0.6), Vector3(0.8, 1.0, 0.6))
		folk(f, "soldier", p + Vector3(0, 0, 1.6), 0.0, HOP, 0.0, 2.5, -1.0, i % 2)
	for i in 6:
		var p := Vector3(150, 0, 300 + i * 12)
		ch._cy(f, 1.2, 0.2, p + Vector3(0, 1.6, 0), ch._mat(Color(0.95, 0.92, 0.85)), 16, false)
		bit(f, "cyl", p + Vector3(0, 1.6, -0.12), Color(0.85, 0.2, 0.2), Vector3(1.4, 0.05, 1.4), 0.0)
	for i in 8:
		var p := Vector3(rng.randf_range(80, 140), 0, rng.randf_range(330, 390))
		folk(f, "soldier", p, 0.0, HOP, 0.0, 3.0, 0.0, 0)
		folk(f, "soldier", p + Vector3(0, 0, -1.6), PI, HOP, 0.0, 3.0, 0.5, 1)
	# porters at the powder dock
	_walk_in(f, ["porter"], 48, 90, 326, 345, 10, 10, 24, 0.0, 1.1, 0.0)
	for i in 10:
		prop(f, "dungeon/barrel_large.gltf", Vector3(66 + (i % 5) * 2.2, 0, 326 + (i / 5) * 2.2), 0.0, 2.0)
	# the fountain: musicians and a crowd
	for a in 10:
		var p := Vector3(0, 0, 330) + Vector3(cos(a * TAU / 10), 0, sin(a * TAU / 10)) * 13.5
		if p.x > 4.0 and p.z > 326.0:
			continue  # the convoy's stop
		cluster(f, ["gown", "suit", "porter"], p, 3, 1.0)
	for i in 60:
		folk(f, "bird", Vector3(rng.randf_range(-200, 200), 0, rng.randf_range(265, 395)), rng.randf() * TAU, CHAT, 0.0, rng.randf_range(2.0, 3.5), -1.0, -1, 1.5)
	flock(f, Vector3(0, 30, 330), 24, 16.0)
	flock(f, Vector3(-150, 28, 300), 18, 12.0)
	flock(f, Vector3(150, 32, 360), 18, 12.0)
	# barracks chimneys
	for z in [370.0, 330.0, 290.0]:
		for x in [-245.0, -175.0, 175.0, 245.0]:
			chimney(f, Vector3(x, 12, z + 8))
	# flags on every tower (in cells: one batch round the whole wall would be judged by its middle)
	bit_cell = "fill"
	for p in [Vector2(-288, 400), Vector2(288, 400), Vector2(-288, 300), Vector2(288, 300), Vector2(-288, 200), Vector2(288, 200),
			Vector2(-288, 100), Vector2(288, 100), Vector2(-288, 0), Vector2(288, 0), Vector2(-16, 406), Vector2(16, 406)]:
		ch._cy(f, 0.12, 6.0, Vector3(p.x, 37, p.y), ch._mat(Color(0.3, 0.25, 0.2)), 6, false)
		bit(f, "box", Vector3(p.x + 1.6, 39, p.y), Color(0.15, 0.5, 0.32), Vector3(3.2, 2.0, 0.08))
	bit_cell = ""


# ---------- the Powder Road: guests arriving with the convoy ----------

func _road() -> void:
	var f := "bailey"
	for z in range(418, 540, 13):
		_carriage(f, Vector3(-7, 0, z), 0.0)
	_walk_in(f, ["gown", "suit", "porter"], 6, 10, 410, 540, 18, 20, 60, 0.0, 1.0, PI * 0.5)
	for z in range(412, 540, 20):
		for x in [-12.0, 12.0]:
			ch._cy(f, 0.12, 3.5, Vector3(x, 1.75, z), ch._mat(Color(0.15, 0.14, 0.13)), 6, false)
			lamp(f, Vector3(x, 3.8, z))


# ---------- the roofs ----------

func _roofs() -> void:
	var f := "roofs"
	# kitchen roof: chimneys, laundry, chimney sweeps
	for x in [72.0, 102.0, 132.0, 162.0, 192.0]:
		chimney(f, Vector3(x, 20, -5))
	for x in [78.0, 118.0, 158.0, 194.0]:
		chimney(f, Vector3(x, 20, 85))
	for x in range(80, 190, 14):
		_laundry(f, Vector3(x, 20, 74), 10.0, 2.6)
	_walk_in(f, ["sweep"], 70, 196, 0, 20, 4, 20, 50, 20.0, 0.8, 0.0)
	# study roof: chimneys on the south edge, away from the roof team's line
	for x in [-188.0, -158.0, -128.0, -98.0, -70.0]:
		chimney(f, Vector3(x, 20, 85))
	chimney(f, Vector3(-70, 20, -5))
	# the bridge house
	chimney(f, Vector3(-240, 18, 47.5))
	chimney(f, Vector3(-215, 18, 32.5))
	# the gallery roof garden: planters, benches, lanterns
	var planter: Material = ch._mat(Color(0.5, 0.36, 0.28))
	for x in range(-194, 76, 10):
		if absf(x) < 16:
			continue
		ch._bx(f, Vector3(6, 0.7, 2), Vector3(x, 20.35, -84.5), planter)
		flowers(f, Vector3(x, 20.7, -84.5), 8, 2.4)
		if (x > -40 and (x < -12 or x > 32)) or x < -175:
			ch._bx(f, Vector3(6, 0.7, 2), Vector3(x, 20.35, -25.5), planter)
			flowers(f, Vector3(x, 20.7, -25.5), 8, 2.4)
	for x in [-180.0, -60.0, 40.0]:
		chimney(f, Vector3(x, 20, -80))
	for x in range(-196, 80, 12):
		lamp(f, Vector3(x, 21.4, -87.2))
		lamp(f, Vector3(x, 21.4, -22.8))
	# lanterns round the wing roofs
	for x in range(62, 200, 12):
		lamp(f, Vector3(x, 21.2, -9.6))
		lamp(f, Vector3(x, 21.2, 89.6))
		lamp(f, Vector3(-x, 21.2, -9.6))
		lamp(f, Vector3(-x, 21.2, 89.6))
	# weathervanes and flags on the corners
	for p in [Vector3(-198, 20, -8), Vector3(-62, 20, 88), Vector3(62, 20, -8), Vector3(198, 20, 88), Vector3(-198, 20, -86), Vector3(78, 20, -86)]:
		ch._cy(f, 0.1, 5.0, p + Vector3(0, 2.5, 0), ch._mat(Color(0.3, 0.25, 0.2)), 6, false)
		bit(f, "box", p + Vector3(1.4, 4.4, 0), Color(0.15, 0.5, 0.32), Vector3(2.8, 1.6, 0.06))
		bit(f, "cone", p + Vector3(0, 5.3, 0), GOLD, Vector3(0.4, 0.6, 0.4))
	# the wall-walk: braziers on the inside edge, cannons through the crenels, pigeons on the merlons
	for z in range(-80, 396, 24):
		for s in [-1.0, 1.0]:
			ch._cy(f, 0.1, 1.2, Vector3(s * 278.6, 18.6, z), ch._mat(Color(0.25, 0.22, 0.2)), 6, false)
			bit(f, "cyl", Vector3(s * 278.6, 19.3, z), Color(0.3, 0.28, 0.26), Vector3(0.8, 0.3, 0.8))
			bit(f, "cone", Vector3(s * 278.6, 19.65, z), Color(1.0, 0.55, 0.2), Vector3(0.5, 0.6, 0.5), 0.0, 3.0, Color(1.0, 0.5, 0.15))
	for z in range(-85, 400, 20):
		for s in [-1.0, 1.0]:
			bit(f, "cyl", Vector3(s * 281.2, 18.55, z), Color(0.2, 0.2, 0.22), Vector3(0.5, 2.0, 0.5), 0.0, 0.0, Color.BLACK, PI * 0.5)
	for s in [-1.0, 1.0]:
		perched(f, Vector3(s * 281.4, 19.4, -90), Vector3(s * 281.4, 19.4, 395), 60)
	# pigeons on the roof edges and wheeling above
	perched(f, Vector3(-198, 20, -9.4), Vector3(-62, 20, -9.4), 20)
	perched(f, Vector3(62, 20, 89.4), Vector3(198, 20, 89.4), 20)
	perched(f, Vector3(-198, 20, -87.4), Vector3(78, 20, -87.4), 30)
	flock(f, Vector3(-120, 34, 40), 20, 14.0)
	flock(f, Vector3(130, 36, 40), 20, 16.0)
	flock(f, Vector3(-60, 34, -55), 22, 18.0)
	flock(f, Vector3(0, 50, 40), 18, 26.0)
	flock(f, Vector3(-260, 30, 160), 14, 10.0)
	bit_cell = "clutter"
	_roof_clutter()


# ---------- the cellars: powder carts, porters, torches ----------

func _cellars() -> void:
	var f := "cellars"
	var y := -16.0
	for z in range(-14, 100, 12):
		for x in [-58.6, 58.6]:
			if x > 0 and z > -16 and z < 0:
				continue  # wall B
			bit(f, "box", Vector3(x, y + 4.0, z), Color(0.3, 0.22, 0.14), Vector3(0.3, 0.8, 0.3))
			bit(f, "cone", Vector3(x, y + 4.6, z), Color(1.0, 0.6, 0.2), Vector3(0.35, 0.5, 0.35), 0.0, 3.5, Color(1.0, 0.55, 0.2))
	for x in range(-54, 58, 12):
		for z in [-19.4, 99.4]:
			bit(f, "box", Vector3(x, y + 4.0, z), Color(0.3, 0.22, 0.14), Vector3(0.3, 0.8, 0.3))
			bit(f, "cone", Vector3(x, y + 4.6, z), Color(1.0, 0.6, 0.2), Vector3(0.35, 0.5, 0.35), 0.0, 3.5, Color(1.0, 0.55, 0.2))
	# rails down the aisles and powder carts rolling along them
	for x in [-22.0, 22.0]:
		for s in [-0.5, 0.5]:
			ch._bx(f, Vector3(0.12, 0.1, 110), Vector3(x + s, y + 0.05, 40), ch._mat(Color(0.35, 0.33, 0.32), 0.4, 0.7), false)
		for i in 3:
			folk(f, "cart", Vector3(x, y, 40), PI * 0.5, STROLL, 90.0, 2.2, i / 3.0, 0, 1.2)
	# crates and kegs between the shelves, green powder spilt on the floor
	for c in [Vector3(-20, y, -6), Vector3(20, y, 2), Vector3(-20, y, 86), Vector3(20, y, 92), Vector3(-54, y, 94), Vector3(-6, y, 94)]:
		prop(f, ["dungeon/crates_stacked.gltf", "dungeon/keg.gltf", "dungeon/barrel_small_stack.gltf"][rng.randi() % 3], c, rng.randf() * TAU, 2.0, true)
	for i in 50:
		var p := Vector3(rng.randf_range(-56, 56), y + 0.03, rng.randf_range(-16, 96))
		bit(f, "cyl", p, Color(0.45, 0.95, 0.6), Vector3(rng.randf_range(0.5, 1.6), 0.02, rng.randf_range(0.5, 1.6)), 0.0, 1.0, Color(0.4, 0.9, 0.55))
	# powder barrels stacked in every free corner, sack piles, workbenches
	var lanes := [[-27.0, -17.0], [17.0, 27.0], [-9.0, -3.0], [3.0, 9.0], [-56.0, -52.0], [52.0, 56.0]]
	for i in 110:
		var ln: Array = lanes[i % lanes.size()]
		var p := Vector3(rng.randf_range(ln[0], ln[1]), y, rng.randf_range(-16, 96))
		if absf(absf(p.x) - 22.0) < 1.6 or (absf(p.x) < 10.0 and p.z > 30.0 and p.z < 50.0) or p.distance_to(Vector3(54, y, 80)) < 6.0:
			continue  # rails, wall A, the cellar team's start
		for k in rng.randi_range(1, 4):
			var q := p + Vector3(rng.randf_range(-0.9, 0.9), 0, rng.randf_range(-0.9, 0.9))
			model(f, "Barrel", q, rng.randf() * TAU, Vector3(1.25, 1.2, 1.25))
			bit(f, "cyl", q + Vector3(0, 1.09, 0), Color(0.45, 0.95, 0.6), Vector3(0.6, 0.03, 0.6), 0.0, 1.0)
	for i in 30:
		var p := Vector3(rng.randf_range(-56, 56), y, rng.randf_range(-16, 96))
		if absf(absf(p.x) - 22.0) < 2.0 or (absf(p.x) < 3.0 and p.z > 30.0 and p.z < 50.0):
			continue
		for k in 4:
			if k == 3:
				model(f, "Bag", p + Vector3(0, 0.45, 0), rng.randf() * TAU, 1.0, Color.WHITE, PI * 0.45)
			else:
				model(f, "Bag", p + Vector3(rng.randf_range(-0.6, 0.6), 0, rng.randf_range(-0.6, 0.6)), rng.randf() * TAU, rng.randf_range(0.95, 1.15))
	# porters hauling powder sacks up and down the aisles
	_walk_in(f, ["porter"], -36.5, -34.5, -14, 96, 6, 30, 90, y, 1.1, PI * 0.5)
	_walk_in(f, ["porter"], 34.5, 36.5, -14, 96, 6, 30, 90, y, 1.1, PI * 0.5)
	_walk_in(f, ["porter"], -8, -2, -14, 96, 4, 20, 40, y, 1.0, PI * 0.5)
	cluster(f, ["porter"], Vector3(-40, y, 92), 4, 1.3)
	cluster(f, ["porter"], Vector3(40, y, -12), 3, 1.3)


## Every prop model samples one texture array (four trim sheets); UV2.x says which sheet.
const MODEL_SHADER := """
shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform sampler2DArray sheets : source_color, filter_linear_mipmap, repeat_enable;
varying vec3 tint;
varying float layer;
void vertex() {
	tint = COLOR.rgb;  // the model's own tint (made linear on import) times the instance tint
	layer = UV2.x + 0.5;
}
void fragment() {
	if (layer > 14.0) {  // window glass: warm light inside, or dark (the instance's alpha says which)
		ALBEDO = vec3(0.04, 0.05, 0.07);
		EMISSION = vec3(1.0, 0.72, 0.38) * 1.8 * COLOR.a;
		ROUGHNESS = 0.2;
	} else {
		ALBEDO = texture(sheets, vec3(UV, floor(layer))).rgb * tint;
		ROUGHNESS = 0.8;
	}
}
"""


const BITS_SHADER := """
shader_type spatial;
render_mode cull_back, specular_disabled;
uniform float glow = 0.0;
varying vec3 tint;
void vertex() {
	tint = pow(COLOR.rgb, vec3(2.2));
}
void fragment() {
	ALBEDO = tint;
	ROUGHNESS = 0.75;
	EMISSION = tint * glow;
}
"""


# ---------- roof clutter: every roof packed with stuff, with a clear path along the run ----------

var clutter_body: StaticBody3D

## Paths the roof team runs (pairs of xz points) and spots to keep clear (x, z, radius).
const RUN_LANES := [
	[Vector2(-252, 38), Vector2(-214, 40)], [Vector2(-205, 41), Vector2(-188, 40)], [Vector2(-188, 40), Vector2(-150, 4)],
	[Vector2(-166, 4), Vector2(-120.2, 0)], [Vector2(-120.2, 0), Vector2(-120.2, -8)],
	[Vector2(-120.2, -26), Vector2(-60, -40)], [Vector2(-60, -40), Vector2(0, -82)], [Vector2(0, -82), Vector2(12, -24)],
	[Vector2(-50, -22), Vector2(11.2, -86.5)], [Vector2(-60, -40), Vector2(-50, -22)],
	# guards' beats
	[Vector2(-180, 60), Vector2(-90, 60)], [Vector2(-160, 5), Vector2(-135, 5)], [Vector2(-100, -40), Vector2(-30, -40)], [Vector2(-40, -70), Vector2(20, -70)],
]
const ZIP_LANES := [[Vector2(-280, 150), Vector2(-252, 40)], [Vector2(-215, 40), Vector2(-166, 4)]]
const KEEP_CLEAR := [
	Vector3(-150, 2, 4.0), Vector3(0, -85, 5.0), Vector3(-100, 20, 2.5), Vector3(15, -80, 2.5), Vector3(-90, 50, 3.0), Vector3(-40, -50, 3.0),
	Vector3(11.2, -88, 3.5), Vector3(-215, 40, 3.0), Vector3(-252, 40, 3.0), Vector3(-166, 4, 3.0), Vector3(-262, 36, 1.6), Vector3(-238, 44, 1.6), Vector3(-225, 38, 1.6),
	Vector3(-140, 4, 1.6), Vector3(-90, -32, 1.6), Vector3(-30, -50, 1.6), Vector3(-10, -70, 1.6),
	Vector3(-240, 47.5, 2.0), Vector3(-215, 32.5, 2.0), Vector3(-70, -5, 2.5), Vector3(-180, -80, 2.5), Vector3(-60, -80, 2.5), Vector3(40, -80, 2.5),
]
## Boxes kept clear (x0, z0, x1, z1): the shed runs, the ramps, the wall-run gap.
const KEEP_RECTS := [
	Rect2(-193, 66.5, 70, 7), Rect2(-114, -63.5, 74, 7), Rect2(8, -26, 24, 6), Rect2(-162, -22, 46, 12),
	Rect2(-112, 25.5, 35, 5.5), Rect2(-192, -77.5, 35, 5.5),
]


func _seg_dist(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.001), 0.0, 1.0)
	return p.distance_to(a + ab * t)


## 0: keep clear, 1: low things only (beside a path), 2: anything.
func _clutter_room(p: Vector2) -> int:
	for k in KEEP_CLEAR:
		if p.distance_to(Vector2(k.x, k.y)) < k.z + 0.9:
			return 0
	for r in KEEP_RECTS:
		if (r as Rect2).grow(0.9).has_point(p):
			return 0
	for l in ZIP_LANES:
		if _seg_dist(p, l[0], l[1]) < 3.0:
			return 0
	var near := 99.0
	for i in RUN_LANES.size():
		var l: Array = RUN_LANES[i]
		var d := _seg_dist(p, l[0], l[1])
		if i >= RUN_LANES.size() - 4:
			d += 0.5  # guards' beats need less room than the run
		near = minf(near, d)
	if near < 1.7:
		return 0
	return 1 if near < 3.4 else 2


func _solid(size: Vector3, center: Vector3, yaw := 0.0) -> void:
	var col := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	col.shape = sh
	clutter_body.add_child(col)
	col.transform = Transform3D(Basis(Vector3.UP, yaw), center)


func _wood() -> Color:
	return Color(0.55, 0.4, 0.25).lerp(Color(0.72, 0.56, 0.36), rng.randf())


func _roof_clutter() -> void:
	var f := "roofs"
	clutter_body = StaticBody3D.new()
	clutter_body.set_meta("keep", true)
	ch.floors[f].add_child(clutter_body)
	clutter_body.global_transform = Transform3D.IDENTITY
	rng.seed = 5150
	# the wall-walk: crates, barrels, powder kegs and cannonballs hugging both sides
	var z := 268.0
	var s := 1.0
	while z > 44.0:
		if absf(z - 168.0) > 2.0 and absf(z - 158.0) > 2.0 and fmod(z, 25.0) > 1.5:
			_clutter_low(f, Vector3(-280 + s * 1.25, 18, z), rng.randf() * TAU)
			if rng.randf() < 0.4:
				_clutter_low(f, Vector3(-280 + s * 1.25, 18, z - 1.3), rng.randf() * TAU)
		s = -s
		z -= rng.randf_range(2.6, 4.4)
	# the roofs: a jittered grid, as full as it gets away from the paths
	for area in [[Rect2(-276, 32, 74, 16), 18.0], [Rect2(-197, -7, 134, 89), 20.0], [Rect2(-197, -82, 274, 54), 20.0]]:
		var r: Rect2 = area[0]
		var y: float = area[1]
		var x := r.position.x + 1.5
		while x < r.end.x - 1.0:
			var zz := r.position.y + 1.5
			while zz < r.end.y - 1.0:
				var p := Vector2(x + rng.randf_range(-1.1, 1.1), zz + rng.randf_range(-1.1, 1.1))
				p = p.clamp(r.position + Vector2.ONE, r.end - Vector2.ONE)
				var room := _clutter_room(p)
				if room > 0 and rng.randf() < 0.78:
					var at := Vector3(p.x, y, p.y)
					if room == 1 or rng.randf() < 0.45:
						_clutter_low(f, at, rng.randf() * TAU)
					else:
						_clutter_big(f, at, rng.randf() * TAU)
				zz += 4.2
			x += 4.2
	bit_cell = ""


## Waist-high or lower: you vault it without slowing.
func _clutter_low(f: String, p: Vector3, yaw: float) -> void:
	var r := rng.randf()
	if r < 0.3:  # a crate, sometimes with a smaller one on top
		var w := rng.randf_range(0.8, 1.1)
		model(f, "Crate_Wooden", p, yaw, Vector3(w / 0.85, w / 0.9, w / 0.9))
		_solid(Vector3.ONE * w, p + Vector3(0, w * 0.5, 0), yaw)
		if rng.randf() < 0.3:
			model(f, "Crate_Wooden", p + Vector3(0, w, 0), yaw + 0.4, 0.6)
	elif r < 0.52:  # barrels
		var n := 1 + rng.randi() % 3
		for i in n:
			var q := p + Vector3(cos(yaw + i * 2.1), 0, sin(yaw + i * 2.1)) * (0.0 if n == 1 else 0.55)
			var c: Color = [Color.WHITE, Color(0.75, 1.0, 0.8), Color(1.0, 0.75, 0.7)][rng.randi() % 3]
			model(f, "Barrel", q, rng.randf() * TAU, Vector3(1.25, 1.1, 1.25), c)
		_solid(Vector3(1.8 if n > 1 else 0.9, 1.0, 1.8 if n > 1 else 0.9), p + Vector3(0, 0.5, 0), yaw)
	elif r < 0.66:  # sacks of flour and powder
		for i in 3:
			model(f, "Bag", p + Vector3(rng.randf_range(-0.45, 0.45), 0, rng.randf_range(-0.45, 0.45)), rng.randf() * TAU, rng.randf_range(0.9, 1.1))
		model(f, "Bag", p + Vector3(0, 0.45, 0), rng.randf() * TAU, 0.9, Color.WHITE, PI * 0.45)
		_solid(Vector3(1.4, 0.7, 1.4), p + Vector3(0, 0.35, 0), yaw)
	elif r < 0.78:  # a planter full of flowers
		bit(f, "box", p + Vector3(0, 0.3, 0), Color(0.5, 0.36, 0.28), Vector3(1.8, 0.6, 0.8), yaw)
		bit(f, "box", p + Vector3(0, 0.62, 0), Color(0.3, 0.5, 0.25), Vector3(1.6, 0.12, 0.6), yaw)
		for i in 6:
			var q := p + Basis(Vector3.UP, yaw) * Vector3(rng.randf_range(-0.7, 0.7), 0.8, rng.randf_range(-0.2, 0.2))
			bit(f, "ball", q, [Color(0.95, 0.35, 0.5), Color(1.0, 0.85, 0.3), Color(0.7, 0.5, 0.95), Color(1.0, 0.98, 0.95)][rng.randi() % 4], Vector3.ONE * 0.22)
		_solid(Vector3(1.8, 0.65, 0.8), p + Vector3(0, 0.32, 0), yaw)
	elif r < 0.88:  # a stack of spare roof tiles and planks
		for i in 3:
			bit(f, "box", p + Vector3(0, 0.12 + i * 0.2, 0), Color(0.72, 0.36, 0.25) if i % 2 == 0 else _wood(), Vector3(1.6 - i * 0.2, 0.18, 1.0), yaw + i * 0.15)
		_solid(Vector3(1.6, 0.6, 1.0), p + Vector3(0, 0.3, 0), yaw)
	else:  # cannonballs and a powder keg, or a coil of rope and buckets (no collider: kicked about)
		if rng.randf() < 0.5:
			for i in 4:
				bit(f, "ball", p + Vector3((i % 2) * 0.36 - 0.18, 0.17 + (0.3 if i == 3 else 0.0), (i / 2) * 0.36 - 0.18), Color(0.18, 0.18, 0.2), Vector3.ONE * 0.34)
		else:
			bit(f, "ring", p + Vector3(0, 0.06, 0), Color(0.8, 0.7, 0.5), Vector3(1.0, 1.4, 1.0))
			bit(f, "cyl", p + Vector3(0.7, 0.2, 0.3), Color(0.55, 0.5, 0.45), Vector3(0.4, 0.4, 0.4))
		bit(f, "cyl", p + Vector3(-0.6, 0.35, -0.2), Color(0.25, 0.4, 0.3), Vector3(0.55, 0.7, 0.55))


## Taller things: climb them, go round them, jump between them.
func _clutter_big(f: String, p: Vector3, yaw: float) -> void:
	var b := Basis(Vector3.UP, yaw)
	var r := rng.randf()
	if r < 0.2:  # a crate stack: two or three high, steps up the side
		var h := 2 + rng.randi() % 2
		for i in h:
			var o := b * Vector3(0.0 if i < 2 else 0.5, 0, -0.5 * i)
			model(f, "Crate_Wooden", p + o + Vector3(0, i * 1.05, 0), yaw + rng.randf_range(-0.1, 0.1), Vector3(1.24, 1.17, 1.17))
			_solid(Vector3.ONE * 1.05, p + o + Vector3(0, i * 1.05 + 0.5, 0), yaw)
		var o2 := b * Vector3(1.1, 0, 0)
		model(f, "Crate_Wooden", p + o2, yaw, Vector3(1.18, 1.12, 1.12))
		_solid(Vector3.ONE, p + o2 + Vector3(0, 0.5, 0), yaw)
	elif r < 0.33:  # a water tank on legs
		for s in [Vector3(-0.9, 0, -0.9), Vector3(0.9, 0, -0.9), Vector3(-0.9, 0, 0.9), Vector3(0.9, 0, 0.9)]:
			bit(f, "box", p + b * s + Vector3(0, 0.6, 0), Color(0.3, 0.22, 0.15), Vector3(0.18, 1.2, 0.18), yaw)
		bit(f, "cyl", p + Vector3(0, 2.1, 0), Color(0.35, 0.55, 0.5), Vector3(2.6, 1.8, 2.6))
		bit(f, "cone", p + Vector3(0, 3.3, 0), Color(0.3, 0.45, 0.42), Vector3(2.8, 0.6, 2.8))
		_solid(Vector3(2.4, 2.6, 2.4), p + Vector3(0, 1.9, 0), yaw)
	elif r < 0.45:  # a little shed with a pitched roof
		bit(f, "box", p + Vector3(0, 1.0, 0), Color(0.78, 0.72, 0.6), Vector3(2.6, 2.0, 2.0), yaw)
		bit(f, "box", p + Vector3(0, 2.15, 0), [Color(0.62, 0.22, 0.2), Color(0.2, 0.42, 0.32), Color(0.25, 0.3, 0.5)][rng.randi() % 3], Vector3(2.9, 0.3, 2.3), yaw)
		bit(f, "box", p + b * Vector3(0, 0.8, 1.01), Color(0.35, 0.25, 0.15), Vector3(0.8, 1.5, 0.05), yaw)
		bit(f, "box", p + b * Vector3(0.9, 1.3, 1.01), Color(1.0, 0.8, 0.45), Vector3(0.45, 0.45, 0.05), yaw, 1.5)
		_solid(Vector3(2.6, 2.3, 2.0), p + Vector3(0, 1.15, 0), yaw)
	elif r < 0.57:  # scaffolding with a plank deck at 2.2 m: climb on, jump off
		for s in [Vector3(-1.4, 0, -0.7), Vector3(1.4, 0, -0.7), Vector3(-1.4, 0, 0.7), Vector3(1.4, 0, 0.7)]:
			bit(f, "box", p + b * s + Vector3(0, 1.4, 0), Color(0.45, 0.35, 0.22), Vector3(0.12, 2.8, 0.12), yaw)
		bit(f, "box", p + Vector3(0, 2.15, 0), _wood(), Vector3(3.0, 0.12, 1.6), yaw)
		bit(f, "box", p + b * Vector3(0, 2.8, -0.7), Color(0.45, 0.35, 0.22), Vector3(3.0, 0.08, 0.08), yaw)
		bit(f, "box", p + b * Vector3(0.6, 2.45, 0.2), Color(0.72, 0.36, 0.25), Vector3(0.8, 0.5, 0.6), yaw)
		_solid(Vector3(3.0, 0.2, 1.6), p + Vector3(0, 2.15, 0), yaw)
		model(f, "Crate_Wooden", p + b * Vector3(-0.5, 0, 0), yaw, Vector3(1.18, 1.12, 1.12))
		_solid(Vector3.ONE, p + b * Vector3(-0.5, 0.5, 0), yaw)  # a crate to step up from
	elif r < 0.68:  # a chimney stack with pots
		bit(f, "box", p + Vector3(0, 1.3, 0), Color(0.55, 0.38, 0.3), Vector3(1.4, 2.6, 1.0), yaw)
		bit(f, "box", p + Vector3(0, 2.65, 0), Color(0.4, 0.32, 0.28), Vector3(1.6, 0.15, 1.2), yaw)
		for s in [-0.35, 0.35]:
			bit(f, "cyl", p + b * Vector3(s, 2.95, 0), Color(0.7, 0.42, 0.3), Vector3(0.3, 0.45, 0.3))
		_solid(Vector3(1.4, 2.6, 1.0), p + Vector3(0, 1.3, 0), yaw)
	elif r < 0.77:  # a pigeon coop on a post, pigeons about
		bit(f, "box", p + Vector3(0, 0.9, 0), Color(0.35, 0.28, 0.2), Vector3(0.2, 1.8, 0.2))
		bit(f, "box", p + Vector3(0, 2.2, 0), Color(0.9, 0.86, 0.78), Vector3(1.4, 0.9, 1.0), yaw)
		bit(f, "cone", p + Vector3(0, 2.95, 0), Color(0.62, 0.22, 0.2), Vector3(1.8, 0.6, 1.4), yaw + PI * 0.25)
		for i in 3:
			folk(f, "bird", p + Vector3(rng.randf_range(-1.5, 1.5), 0.05, rng.randf_range(-1.5, 1.5)), rng.randf() * TAU, HOP, 0.0, 1.0)
		_solid(Vector3(0.3, 1.8, 0.3), p + Vector3(0, 0.9, 0))
	elif r < 0.88:  # a washing line full of laundry (walk under it)
		var l := 4.0
		for s in [-0.5, 0.5]:
			bit(f, "box", p + b * Vector3(s * l, 1.2, 0), Color(0.4, 0.3, 0.2), Vector3(0.1, 2.4, 0.1), yaw)
		bit(f, "box", p + Vector3(0, 2.3, 0), Color(0.85, 0.85, 0.8), Vector3(l, 0.03, 0.03), yaw)
		for i in 5:
			var c: Color = [Color(0.95, 0.95, 0.9), Color(0.6, 0.75, 0.95), Color(0.95, 0.6, 0.65), Color(0.95, 0.88, 0.5), Color(0.7, 0.9, 0.7)][rng.randi() % 5]
			bit(f, "box", p + b * Vector3(-1.6 + i * 0.8, 1.95, 0), c, Vector3(0.6, rng.randf_range(0.5, 0.8), 0.03), yaw)
		_solid(Vector3(0.12, 2.4, 0.12), p + b * Vector3(-0.5 * l, 1.2, 0), yaw)
		_solid(Vector3(0.12, 2.4, 0.12), p + b * Vector3(0.5 * l, 1.2, 0), yaw)
	else:  # a low wall of stacked stone blocks: a ledge to vault
		var l2 := rng.randf_range(2.5, 4.5)
		bit(f, "box", p + Vector3(0, 0.45, 0), Color(0.6, 0.57, 0.52), Vector3(l2, 0.9, 0.7), yaw)
		bit(f, "box", p + Vector3(0, 0.93, 0), Color(0.5, 0.47, 0.43), Vector3(l2 + 0.1, 0.08, 0.8), yaw)
		lamp(f, p + b * Vector3(l2 * 0.5 - 0.2, 1.2, 0))
		_solid(Vector3(l2, 0.95, 0.7), p + Vector3(0, 0.47, 0), yaw)
