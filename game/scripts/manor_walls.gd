class_name ManorWalls
extends RefCounted
## The walls, floors and ceilings inside Glenwood castle (manor.gd): a mesh for each room, and one shader that draws panelling, fluted walnut, brass,
## parquet, terrazzo and coved ceilings by position, so nothing has to be downloaded. COLOR.r says what a corner belongs to, in tenths:
## 0 wall, 1 floor, 2 ceiling, 3 pale stone trim, 4 a window's view, 5 stair carpet, 6 walnut.
## UV is metres from the middle of that wall (or floor), UV2 its half-length and its height (or the floor's half sizes).

const CODE := """
shader_type spatial;
//SCREEN
uniform vec3 wall : source_color = vec3(0.85, 0.80, 0.70);
uniform vec3 wood : source_color = vec3(0.36, 0.235, 0.15);
uniform vec3 ground : source_color = vec3(0.69, 0.53, 0.37);
uniform vec3 accent : source_color = vec3(0.13, 0.20, 0.35);
uniform int dado = 1;      // 0 none, 1 fluted to the waist, 2 timber to the ceiling, 3 tiles to head height
uniform int paper = 0;     // 0 plain panels, 1 scallops, 2 stripes
uniform int tread = 0;     // 0 herringbone, 1 terrazzo, 2 chequered marble, 3 carpet, 4 garden court, 5 little tiles, 6 the moon clock, 7 sprung boards
uniform int above = 0;     // 0 a coved ceiling, 1 a painted night sky, 2 a glass roof
uniform float clock = 0.5;
uniform float night = 0.0;
uniform vec3 top : source_color = vec3(0.30, 0.50, 0.85);
uniform vec3 low : source_color = vec3(0.70, 0.82, 0.95);
uniform vec3 lamp : source_color = vec3(1.0, 0.80, 0.54);
uniform sampler2D grain : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D veins : source_color, filter_linear_mipmap, repeat_enable;
varying vec3 n_w;
varying vec3 at;
const vec3 BRASS = vec3(0.52, 0.33, 0.10);

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.99, 78.23))) * 4375.5); }
float tex(vec2 p) { return LIN(texture(grain, p).rgb).g; }

void vertex() {
	n_w = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

vec3 heavens(vec3 d) {  // what's outside a window: sky, hills, meadow
	vec3 s = mix(LIN(low), LIN(top), smoothstep(0.0, 0.7, d.y));
	float a = atan(d.x, d.z);
	float ridge = 0.05 + 0.035 * sin(a * 7.0) + 0.02 * sin(a * 17.0 + 1.0);
	vec3 land = mix(vec3(0.10, 0.16, 0.06), LIN(low) * vec3(0.5, 0.62, 0.7), smoothstep(-0.25, 0.05, d.y));
	return mix(mix(land, s, smoothstep(ridge - 0.006, ridge + 0.006, d.y)), vec3(0.010, 0.016, 0.042), night * 0.93);
}

vec3 timber(vec2 p, float id) {
	float s = tex(vec2(p.y * 0.10, p.x * 1.9) + id * 0.37);
	return LIN(wood) * (0.45 + 1.1 * s + 0.5 * tex(vec2(p.y * 0.04, p.x * 0.5) + id * 0.71));
}

void fragment() {
	int part = int(COLOR.r * 10.0 + 0.5);
	float soft = clamp(1.0 - length(fwidth(UV)) * 7.0, 0.0, 1.0);
	float fine = clamp(1.0 - length(fwidth(UV)) * 26.0, 0.0, 1.0);
	vec3 c = LIN(wall);
	vec3 e = vec3(0.0);
	vec2 k = vec2(0.0);  // which way the surface leans: along, up
	float rough = 0.8;
	float shine = 0.0;
	if (part == 0) {
		float u = UV.x; float h = UV.y; float half_ = UV2.x; float H = UV2.y;
		float g = tex(vec2(u, h) * 0.4);
		c *= 0.90 + 0.16 * g;
		float sill = dado == 0 ? 0.24 : (dado == 3 ? 2.9 : 1.15);
		bool tall = H > 9.0;
		float storey = tall && h > 8.0 ? 8.5 : 0.0;
		float lo = storey > 0.0 ? 9.3 : sill + 0.22;
		float hi = tall && storey == 0.0 ? 7.1 : H - 1.15;
		float n = max(1.0, round(2.0 * half_ / 2.5));
		float w = 2.0 * half_ / n;
		float x = (fract((u + half_) / w) - 0.5) * w;
		vec2 in_ = vec2(w * 0.5 - 0.17 - abs(x), min(h - lo, hi - h));
		float d = min(in_.x, in_.y);
		if (dado == 2 && h < hi + 0.35) { c = timber(vec2(u, h), floor((u + half_) / w)); rough = 0.42; shine = 0.35; }
		float ridge = smoothstep(0.0, 0.018, d) - smoothstep(0.035, 0.06, d) + 0.7 * (smoothstep(0.10, 0.11, d) - smoothstep(0.115, 0.13, d));
		if (d > -0.02 && d < 0.14) {
			vec2 way = in_.x < in_.y ? vec2(-sign(x), 0.0) : vec2(0.0, h - lo < hi - h ? -1.0 : 1.0);
			k += way * (smoothstep(0.0, 0.012, d) * (1.0 - smoothstep(0.018, 0.03, d)) - smoothstep(0.035, 0.045, d) * (1.0 - smoothstep(0.05, 0.062, d))) * 1.4 * soft;
			c *= 1.0 + 0.16 * ridge * soft; c *= 1.0 - 0.34 * soft * (smoothstep(0.016, 0.0, abs(d)) + smoothstep(0.012, 0.0, abs(d - 0.062)) + 0.6 * smoothstep(0.010, 0.0, abs(d - 0.128)));
		}
		if (d > 0.13 && dado != 2) {
			c *= 1.05;
			if (paper == 1) {  // fans, tone on tone, with a thread of gold
				vec2 q = vec2(u / 0.56, h / 0.28);
				float best = 9.0; float ring = 0.0;
				for (int i = 0; i < 2; i++) {
					float row = floor(q.y) - float(i);
					float cx = (fract(q.x + 0.5 * mod(row, 2.0)) - 0.5) * 0.56;
					float r = length(vec2(cx, h - row * 0.28));
					if (r < 0.28 && best > 1.0) { best = r; }
				}
				ring = smoothstep(0.018, 0.0, abs(best - 0.268)) + 0.55 * smoothstep(0.012, 0.0, abs(best - 0.19)) + 0.4 * smoothstep(0.012, 0.0, abs(best - 0.11));
				c = mix(LIN(wall) * 0.86, mix(LIN(wall), BRASS, 0.6) * 1.15, clamp(ring, 0.0, 1.0) * 0.55 * fine) * (0.9 + 0.2 * g);
			} else if (paper == 2) {
				c *= mix(0.93, 1.05, mix(0.5, step(0.5, fract(u / 0.42)), soft));
			}
		}
		if (h < sill && dado == 1) {  // half-round reeds of walnut
			float r = fract((u + half_) / 0.09) - 0.5;
			c = timber(vec2(u, h), floor((u + half_) / 0.09)) * mix(0.9, 0.55 + 0.6 * cos(r * 3.0), soft);
			k = vec2(r * 2.2 * soft, 0.0);
			rough = 0.40; shine = 0.35;
			if (h < 0.17 || h > sill - 0.09) { c = timber(vec2(h * 2.0, u), 3.0); k = vec2(0.0); }
		} else if (h < sill && dado == 3) {  // long glazed tiles, laid upright
			vec2 q = vec2(u / 0.16, h / 0.48 + 0.5 * mod(floor(u / 0.16), 2.0));
			vec2 f = 0.5 - abs(fract(q) - 0.5);
			float joint = smoothstep(0.0, 0.05, min(f.x, f.y * 3.0));
			c = LIN(accent) * (0.75 + 0.5 * hash(floor(q))) * mix(1.0, mix(0.5, 1.0, joint), fine);
			rough = 0.16; shine = 0.9;
		} else if (h < 0.24 && dado != 1) { c = timber(vec2(h * 2.0, u), 3.0) * 0.8; rough = 0.45; }
		if (abs(h - sill - 0.012) < 0.016 || (tall && abs(h - 8.28) < 0.02)) { c = BRASS; rough = 0.28; shine = 1.0; k = vec2(0.0); }
		float cor = H - h;  // the cornice: three soft steps, and lamplight hidden above them
		if (above != 2 && cor < 0.95) {
			float st = cor / 0.30;
			c = LIN(vec3(0.90, 0.86, 0.78)) * (0.80 + 0.20 * fract(st));
			k = vec2(0.0, -0.5 * step(0.72, fract(st)) * soft);
			e += LIN(lamp) * 0.55 * smoothstep(0.55, 0.0, cor);
		}
		if (tall && h > 7.3 && h < 8.5) { float q = (h - 7.3) / 1.2; if (abs(h - 8.28) > 0.03) c = LIN(vec3(0.88, 0.84, 0.76)) * (0.85 + 0.15 * step(0.3, fract(q * 3.0))); }
		c *= mix(0.66, 1.0, smoothstep(0.0, 0.8, h)) * mix(0.84, 1.0, smoothstep(0.0, 0.7, half_ - abs(u)));
	} else if (part == 1) {
		vec2 p = UV; vec2 S = UV2;
		float d = min(S.x - abs(p.x), S.y - abs(p.y));
		float g = tex(p * 0.33);
		vec3 oak = vec3(0.0);
		if (tread == 0 || tread == 3 || tread == 7) {
			vec2 q = vec2(p.x + p.y, p.y - p.x) * 0.7071 / 0.15;
			vec2 f = floor(q); vec2 r = fract(q);
			float m = mod(f.x - f.y, 10.0);
			float along; float across; vec2 id;
			if (m < 5.0) { along = m + r.x; across = r.y; id = vec2(f.x - m, f.y); }
			else { along = 9.0 - m + r.y; across = r.x; id = vec2(f.x + 0.5, f.y - 9.0 + m); }
			if (tread == 7) { across = fract(p.x / 0.14); id = vec2(floor(p.x / 0.14), floor(p.y / 2.2 + hash(vec2(floor(p.x / 0.14), 2.0)))); along = p.y / 0.14; }
			float o = hash(id);
			float s = tex(vec2(along * 0.018 + o * 3.1, across * 0.16 + o * 7.7));
			oak = LIN(tread == 3 ? vec3(0.55, 0.40, 0.26) : ground) * (0.50 + 0.95 * s) * (0.80 + 0.40 * o);
			float j = min(min(across, 1.0 - across), tread == 7 ? 1.0 : min(along, 5.0 - along));
			oak *= mix(0.96, mix(0.45, 1.0, smoothstep(0.0, 0.05, j)), fine);
			c = oak; rough = 0.34 + 0.2 * s; shine = 0.55;
			if (tread == 0 && d < 0.62) { c = timber(d < 0.6 ? vec2(d, p.x + p.y) : p, floor(d / 0.3)) * 1.1; }
			if (tread == 0 && (abs(d - 0.62) < 0.018)) { c = BRASS; rough = 0.25; shine = 1.0; }
		}
		if (tread == 1 || tread == 6) {  // chips of marble in pale cement, brass strips between the bays
			vec3 t = LIN(ground) * (0.82 + 0.25 * g);
			for (int i = 0; i < 2; i++) {
				float sz = i == 0 ? 0.060 : 0.033;
				vec2 q = p / sz + float(i) * 17.0; vec2 f = floor(q);
				vec2 o = vec2(hash(f), hash(f + 9.1)) * 0.5 + 0.25;
				vec2 dd = fract(q) - o; float an = hash(f + 3.3) * 6.28;
				dd = vec2(dd.x * cos(an) - dd.y * sin(an), (dd.x * sin(an) + dd.y * cos(an)) * 1.5);
				float chip = smoothstep(0.30, 0.24, abs(dd.x) + abs(dd.y)) * step(0.35, hash(f + 5.0));
				float pick = hash(f + 7.0);
				vec3 cc = pick < 0.4 ? vec3(0.62, 0.55, 0.44) : (pick < 0.65 ? vec3(0.20, 0.17, 0.15) : (pick < 0.85 ? LIN(accent) * 1.6 : vec3(0.42, 0.24, 0.13)));
				t = mix(t, cc, chip * 0.8 * fine);
			}
			c = t; rough = 0.17; shine = 1.0;
			vec2 bay = S * 2.0 / max(vec2(1.0), round(S * 2.0 / 2.6));
			vec2 b = abs(fract((p + S) / bay) - 0.5) * bay;
			if (tread == 1 && max(b.x - bay.x * 0.5, b.y - bay.y * 0.5) > -0.011 && d > 0.05) { c = BRASS; rough = 0.25; }
			if (d < 0.45) { c = vec3(0.035, 0.038, 0.045) * (0.8 + 0.6 * g); }
			if (abs(d - 0.45) < 0.014) { c = BRASS; }
		}
		if (tread == 6) {  // the moon clock: a ring of twenty-four hours, and a moon that walks round it with the real hour of the game
			float r = length(p); float a = atan(p.x, p.y); float tau = 6.28318;
			vec3 ink = LIN(accent) * (0.5 + 0.6 * g);
			if (r < 7.6) { c = ink; }
			if (r < 5.2) { c = mix(ink, vec3(0.55, 0.50, 0.42) * (0.8 + 0.4 * g), step(r, 5.15)); }
			float pet = abs(fract(a / tau * 12.0) - 0.5) * 2.0;  // a twelve-pointed star of two marbles
			float star = mix(1.4, 4.9, pow(pet, 1.6));
			if (r < star) { c = (fract(a / tau * 12.0 + 0.5) < 0.5 ? vec3(0.10, 0.085, 0.07) : vec3(0.62, 0.50, 0.33)) * (0.8 + 0.45 * g); }
			if (r < 1.25) { c = ink; }
			if (abs(r - 7.6) < 0.045 || abs(r - 5.2) < 0.03 || abs(r - 1.25) < 0.025 || (r < 5.15 && abs(r - star) < 0.018)) { c = BRASS; rough = 0.22; }
			float hr = fract(a / tau * 24.0 + 0.5) - 0.5; float six = fract(a / tau * 4.0 + 0.125) < 0.25 ? 1.0 : 0.0;
			if (r > 6.7 - 0.5 * six && r < 7.4 && abs(hr) * tau / 24.0 * r < 0.03 + 0.03 * six) { c = BRASS; }
			float ma = (clock - 0.5) * tau; vec2 mo = vec2(sin(ma), cos(ma)) * 6.0;
			float md = length(p - mo);
			if (md < 0.62) { float shade = tex((p - mo) * 0.7); c = vec3(0.80, 0.74, 0.60) * (0.6 + 0.8 * shade); e += c * 0.8; }
			else if (md < 0.70) { c = BRASS; }
		}
		if (tread == 2) {
			vec2 cells = max(vec2(1.0), round(S * 2.0 / 1.25)); vec2 q = (p + S) / (S * 2.0) * cells;
			float odd = mod(floor(q.x) + floor(q.y), 2.0);
			float v = LIN(texture(veins, p * 0.22 + hash(floor(q)) * 3.7).rgb).g;
			c = (odd > 0.5 ? LIN(ground) * (0.45 + 1.1 * v) : LIN(accent) * (0.30 + 1.6 * v));
			vec2 j = 0.5 - abs(fract(q) - 0.5); c *= mix(1.0, mix(0.6, 1.0, smoothstep(0.0, 0.012, min(j.x, j.y))), fine);
			rough = 0.14; shine = 1.0;
		} else if (tread == 3) {  // a carpet to within a stride of the walls
			if (d > 0.9) {
				float b = d - 0.9;
				float pile = 0.82 + 0.35 * tex(p * 2.7);
				c = LIN(accent) * pile;
				vec2 q = p / 1.3; vec2 f = abs(fract(q) - 0.5); float dia = f.x + f.y;
				c = mix(c, LIN(ground) * pile, (smoothstep(0.03, 0.0, abs(dia - 0.42)) + 0.6 * smoothstep(0.03, 0.0, abs(dia - 0.26))) * 0.5 * soft);
				if (b < 0.55) { c = LIN(accent) * 0.6 * pile; if (abs(b - 0.16) < 0.035 || abs(b - 0.42) < 0.02) c = LIN(ground) * pile; }
				rough = 0.95; shine = 0.0;
				c *= mix(0.5, 1.0, smoothstep(0.0, 0.05, b));
			} else { c *= mix(0.62, 1.0, smoothstep(0.9, 0.84, d)); }
		} else if (tread == 4) {  // a court: clipped grass in four squares, gravel between
			float path = min(abs(p.x), abs(p.y)); float rim = d;
			float r = length(p);
			bool walk = path < 1.7 || rim < 2.6 || r < 6.6;
			if (walk) { c = vec3(0.50, 0.42, 0.30) * (0.62 + 0.8 * tex(p * 1.3)); rough = 0.95; }
			else { c = mix(vec3(0.050, 0.110, 0.028), vec3(0.090, 0.170, 0.040), step(0.5, fract(p.x / 1.6))) * (0.5 + 1.4 * tex(p * 1.1)); rough = 1.0; }
			float edge = min(min(abs(path - 1.7), abs(rim - 2.6)), 9.0);
			if ((edge < 0.10 && r > 6.5 && rim > 2.5 && path > 1.6) || (abs(r - 6.6) < 0.10 && path > 1.6)) { c = LIN(vec3(0.84, 0.80, 0.72)) * (0.8 + 0.3 * g); }
		} else if (tread == 5) {
			vec2 q = p / 0.13; vec2 f = floor(q); vec2 j = 0.5 - abs(fract(q) - 0.5);
			float fl = step(mod(f.x, 6.0), 0.5) * step(mod(f.y, 6.0), 0.5);
			c = mix(LIN(ground), LIN(accent), fl) * (0.86 + 0.24 * hash(f)) * mix(0.97, mix(0.62, 1.0, smoothstep(0.0, 0.07, min(j.x, j.y))), fine);
			if (d > 0.5 && d < 0.78) { c = LIN(accent) * (0.8 + 0.3 * hash(f)); }
			rough = 0.24; shine = 0.7;
		} else if (tread == 7) {
			if (abs(d - 1.2) < 0.03) { c = LIN(vec3(0.92, 0.88, 0.80)); }
		}
		c *= mix(0.62, 1.0, smoothstep(0.0, 0.7, d));
	} else if (part == 2) {
		vec2 p = UV; vec2 S = UV2; float d = min(S.x - abs(p.x), S.y - abs(p.y));
		if (above == 1) {
			c = mix(vec3(0.012, 0.022, 0.07), vec3(0.03, 0.06, 0.15), smoothstep(0.0, 8.0, d));
			vec2 q = p / 1.1; vec2 f = floor(q); vec2 o = vec2(hash(f), hash(f + 4.0)) * 0.7 + 0.15;
			float s = length((fract(q) - o) * 1.1); float big = hash(f + 8.0);
			float star = smoothstep(0.03 + 0.05 * big * big, 0.0, s);
			c = mix(c, BRASS * 1.4, star); e += vec3(1.0, 0.78, 0.42) * star * 0.8;
			if (d < 1.0) { c = LIN(vec3(0.90, 0.86, 0.78)); e += LIN(lamp) * 0.45 * smoothstep(1.0, 0.1, d); }
			if (abs(d - 1.0) < 0.03) { c = BRASS; }
		} else if (above == 2) {
			vec3 sky_ = heavens(normalize((INV_VIEW_MATRIX * vec4(-VIEW, 0.0)).xyz + vec3(0.0, 0.2, 0.0)));
			vec2 j = abs(fract(p / vec2(1.25, 2.5)) - 0.5) * vec2(1.25, 2.5);
			float bar = step(0.585, j.x) + step(1.20, j.y);
			c = bar > 0.0 ? vec3(0.03, 0.035, 0.04) : vec3(0.02); e += bar > 0.0 ? vec3(0.0) : sky_ * 0.9; rough = 0.3;
		} else {
			c = LIN(vec3(0.97, 0.94, 0.88)) * (1.0 + 0.10 * tex(p * 0.5));
			e += LIN(lamp) * 0.50 * smoothstep(1.5, 0.1, d) * step(d, 1.5);
			if (d > 1.5 && d < 1.66) { c *= 0.72; }
			if (abs(d - 2.0) < 0.02 || abs(d - 2.12) < 0.012) { c = BRASS; }
		}
	} else if (part == 3) {
		float v = LIN(texture(veins, UV * 0.25).rgb).g;
		c = LIN(vec3(0.86, 0.83, 0.77)) * (0.60 + 0.65 * v); rough = 0.25; shine = 0.7;
	} else if (part == 4) {
		c = vec3(0.01); rough = 0.1;
		e = heavens(normalize((INV_VIEW_MATRIX * vec4(-VIEW, 0.0)).xyz)) * 0.95;
		float ed = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0); e += LIN(lamp) * 0.25 * ed;
	} else if (part == 5) {
		float b = UV2.x - abs(UV.x); if (UV2.y > 0.8) { b = min(b, UV2.y - abs(UV.y)); } float pile = 0.8 + 0.4 * tex(UV * 2.3);
		c = LIN(accent) * pile; if (abs(b - 0.16) < 0.03 || abs(b - 0.28) < 0.015) { c = LIN(vec3(0.80, 0.62, 0.34)) * pile; }
		else if (UV2.y > 0.8 && b > 0.5) { vec2 q = UV / 1.1; vec2 f = abs(fract(q) - 0.5); float dia = f.x + f.y; c = mix(c, LIN(vec3(0.72, 0.60, 0.42)) * pile, smoothstep(0.03, 0.0, abs(dia - 0.40)) * 0.45 * soft); } rough = 0.95;
	} else {
		c = timber(UV.yx, 1.0); rough = 0.4; shine = 0.35;
	}
	if (part == 0 || part == 1) {
		vec3 al = normalize(cross(vec3(0.0, 1.0, 0.0), n_w) + vec3(1e-5));
		NORMAL = normalize(NORMAL + 0.5 * (VIEW_MATRIX * vec4(part == 0 ? al * k.x + vec3(0.0, k.y, 0.0) : vec3(0.0), 0.0)).xyz);
	}
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	e += mix(LIN(lamp), LIN(low), 0.35 * (1.0 - night)) * shine * (0.012 + 0.34 * edge) * 0.8;
	ALBEDO = OUT(c);
	ROUGHNESS = rough;
	SPECULAR = 0.5;
	EMISSION = GLOW(c, e);
}
"""

## Sunlight through a window, lying on the floor and hanging in the air. Fades with the hour.
const BEAM := """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec3 sun : source_color = vec3(1.0, 0.86, 0.62);
uniform float day = 1.0;
void fragment() {
	vec2 q = UV;
	float a;
	if (COLOR.r > 0.5) {
		vec2 f = abs(fract(q * vec2(3.0, 5.0)) - 0.5);
		a = 0.30 * (1.0 - smoothstep(0.42, 0.47, max(f.x, f.y))) * smoothstep(0.0, 0.06, min(q.x, 1.0 - q.x)) * smoothstep(0.0, 0.1, q.y) * smoothstep(1.0, 0.75, q.y);
	} else {
		a = 0.045 * smoothstep(0.0, 0.3, q.x) * smoothstep(1.0, 0.7, q.x) * smoothstep(1.0, 0.1, q.y);
	}
	ALBEDO = sun;
	ALPHA = a * day * (COLOR.r > 0.5 ? 1.0 : smoothstep(2.0, 7.0, length(VERTEX)));  // never a curtain of light across the camera
}
"""

static var _shader: Shader
static var mats: Array = []
static var _beam_mat: ShaderMaterial
static var _now := [0.0, 0.5, Color(0.30, 0.50, 0.85), Color(0.70, 0.82, 0.95)]


static func material(look: Dictionary) -> ShaderMaterial:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = CODE.replace("//SCREEN", Bank.SCREEN)
	var m := ShaderMaterial.new()
	m.shader = _shader
	for k in look:
		m.set_shader_parameter(k, look[k])
	m.set_shader_parameter("grain", load("res://assets/mat/512/concrete_a.jpg"))
	m.set_shader_parameter("veins", load("res://assets/mat/512/marble_a.jpg"))
	mats.append(m)
	_tell(m)
	return m


static func _tell(m: ShaderMaterial) -> void:
	m.set_shader_parameter("night", _now[0])
	m.set_shader_parameter("clock", _now[1])
	m.set_shader_parameter("top", _now[2])
	m.set_shader_parameter("low", _now[3])


## daylight.gd, as the hours pass.
static func hour(night: float, clock: float, top: Color, low: Color) -> void:
	_now = [night, clock, top, low]
	for m in mats:
		_tell(m)
	if _beam_mat:
		_beam_mat.set_shader_parameter("day", clampf(1.0 - night * 1.3, 0.0, 1.0))


static func beam_material() -> ShaderMaterial:
	if _beam_mat == null:
		_beam_mat = ShaderMaterial.new()
		_beam_mat.shader = Shader.new()
		_beam_mat.shader.code = BEAM
		_beam_mat.set_shader_parameter("day", clampf(1.0 - _now[0] * 1.3, 0.0, 1.0))
	return _beam_mat


## The light from one window: piece space, the window looking along -Z.
static func beam_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var quad := func(a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color) -> void:
		for q in [[a, Vector2(0, 0)], [b, Vector2(1, 0)], [c, Vector2(1, 1)], [a, Vector2(0, 0)], [c, Vector2(1, 1)], [d, Vector2(0, 1)]]:
			st.set_color(col)
			st.set_uv(q[1])
			st.add_vertex(q[0])
	quad.call(Vector3(-0.6, 0.03, -1.1), Vector3(1.3, 0.03, -1.1), Vector3(2.5, 0.03, -6.0), Vector3(0.6, 0.03, -6.0), Color.WHITE)
	for k in 3:
		var x := -0.7 + 0.7 * k
		quad.call(Vector3(x, 1.0, -0.1), Vector3(x, 5.2, -0.1), Vector3(x + 1.5, 0.05, -6.0), Vector3(x + 0.35, 0.05, -1.2), Color.BLACK)
	return st.commit()


# ---------- building ----------

var st := SurfaceTool.new()


func _init() -> void:
	st.begin(Mesh.PRIMITIVE_TRIANGLES)


func _v(p: Vector3, n: Vector3, part: int, uv: Vector2, uv2: Vector2) -> void:
	st.set_color(Color(part * 0.1, 0, 0))
	st.set_normal(n)
	st.set_uv(uv)
	st.set_uv2(uv2)
	st.add_vertex(p)


## Four corners going round; the face looks along n whichever way they go.
func quad(ps: Array, n: Vector3, part: int, uvs: Array, uv2: Vector2) -> void:
	var order := [0, 1, 2, 0, 2, 3]
	if (ps[1] - ps[0]).cross(ps[2] - ps[0]).dot(n) > 0.0:
		order = [0, 2, 1, 0, 3, 2]
	for i in order:
		_v(ps[i], n, part, uvs[i], uv2)


## A wall from a to b (on the floor), looking along n, `tall` high, with holes [[u0, u1, v0, v1, arched]] measured from a.
func wall(a: Vector3, b: Vector3, n: Vector3, tall: float, holes: Array) -> void:
	var run := a.distance_to(b)
	var us := [0.0, run]
	var vs := [0.0, tall]
	for h in holes:
		us.append_array([h[0], h[1]])
		vs.append_array([h[2], h[3]])
	us.sort()
	vs.sort()
	var dir := (b - a) / run
	# u grows along cross(up, n), as the shader leans its mouldings
	var flip := -1.0 if Vector3.UP.cross(n).dot(dir) < 0.0 else 1.0
	var put := func(u: float, v: float) -> Array:
		return [a + dir * u + Vector3(0, v, 0), Vector2((u - run * 0.5) * flip, v)]
	for i in us.size() - 1:
		for j in vs.size() - 1:
			if us[i + 1] - us[i] < 0.001 or vs[j + 1] - vs[j] < 0.001:
				continue
			var m := Vector2((us[i] + us[i + 1]) * 0.5, (vs[j] + vs[j + 1]) * 0.5)
			if holes.any(func(h): return m.x > h[0] and m.x < h[1] and m.y > h[2] and m.y < h[3]):
				continue
			var c := [put.call(us[i], vs[j]), put.call(us[i + 1], vs[j]), put.call(us[i + 1], vs[j + 1]), put.call(us[i], vs[j + 1])]
			quad(c.map(func(q): return q[0]), n, 0, c.map(func(q): return q[1]), Vector2(run * 0.5, tall))
	for h in holes:
		if not h[4]:
			continue
		var r: float = (h[1] - h[0]) * 0.5
		var mid: float = (h[0] + h[1]) * 0.5
		var sp: float = h[3] - r
		var steps := 10
		for k in steps:
			var t0 := PI * k / steps
			var t1 := PI * (k + 1) / steps
			var p0 := Vector2(mid + cos(t0) * r, sp + sin(t0) * r)
			var p1 := Vector2(mid + cos(t1) * r, sp + sin(t1) * r)
			var top0 := Vector2(p0.x, h[3])
			var top1 := Vector2(p1.x, h[3])
			var c := [put.call(p0.x, p0.y), put.call(p1.x, p1.y), put.call(top1.x, top1.y), put.call(top0.x, top0.y)]
			quad(c.map(func(q): return q[0]), n, 0, c.map(func(q): return q[1]), Vector2(run * 0.5, tall))
			# the thickness of the wall, seen in the arch
			var mn := Vector2(mid, sp) - (p0 + p1) * 0.5
			quad([c[0][0], c[1][0], c[1][0] - n * 0.26, c[0][0] - n * 0.26], (dir * mn.x + Vector3.UP * mn.y).normalized(), 3, [Vector2(k, 0), Vector2(k + 1, 0), Vector2(k + 1, 0.3), Vector2(k, 0.3)], Vector2.ONE)
		for s in [0, 1]:
			var e0: Vector3 = put.call(h[s], h[2])[0]
			var e1: Vector3 = put.call(h[s], sp)[0]
			quad([e0, e1, e1 - n * 0.26, e0 - n * 0.26], dir * (1.0 if s == 0 else -1.0), 3, [Vector2(0, 0), Vector2(0, 4), Vector2(0.3, 4), Vector2(0.3, 0)], Vector2.ONE)


func flat(x0: float, z0: float, x1: float, z1: float, y: float, part: int, up := true) -> void:
	var c := Vector3((x0 + x1) * 0.5, y, (z0 + z1) * 0.5)
	var h := Vector2(absf(x1 - x0), absf(z1 - z0)) * 0.5
	var ps := []
	var uvs := []
	for q in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		ps.append(c + Vector3(q.x * h.x, 0, q.y * h.y))
		uvs.append(Vector2(q.x * h.x, -q.y * h.y))
	quad(ps, Vector3.UP if up else Vector3.DOWN, part, uvs, h)


## A round room: its wall (with gaps, each [angle, half-angle, height]), its floor and, if wanted, a dome over it.
func drum(c: Vector3, r: float, tall: float, gaps: Array, dome := 0.0) -> void:
	var n := 72
	for i in n:
		var t0 := TAU * i / n
		var t1 := TAU * (i + 1) / n
		var d0 := Vector3(sin(t0), 0, cos(t0))
		var d1 := Vector3(sin(t1), 0, cos(t1))
		var from := 0.0
		for g in gaps:
			if absf(angle_difference((t0 + t1) * 0.5, g[0])) < g[1]:
				from = g[2]
		var y := Vector3.UP
		var u0 := -r * (t0 - PI)
		var u1 := -r * (t1 - PI)
		for q in [[0, d0, from, u0], [1, d1, from, u1], [2, d1, tall, u1], [0, d0, from, u0], [2, d1, tall, u1], [3, d0, tall, u0]]:
			_v(c + q[1] * r + y * q[2], -q[1], 0, Vector2(q[3], q[2]), Vector2(r * PI, tall))
		var h := Vector2(r, r) * 1.02
		for q in [Vector3.ZERO, d1, d0]:
			_v(c + q * r, y, 1, Vector2(q.x, -q.z) * r, h)
		if dome > 0.0:
			for k in 10:
				var b0 := PI * 0.5 * k / 10.0
				var b1 := PI * 0.5 * (k + 1) / 10.0
				var at := func(d: Vector3, b: float) -> Array:
					var p: Vector3 = d * r * cos(b) + y * (tall + dome * sin(b))
					var nn: Vector3 = -(d * cos(b) / r + y * sin(b) / dome).normalized()
					return [c + p, nn, Vector2(d.x, d.z) * r * (1.0 - b / (PI * 0.5))]
				var a0: Array = at.call(d0, b0)
				var a1: Array = at.call(d1, b0)
				var a2: Array = at.call(d1, b1)
				var a3: Array = at.call(d0, b1)
				for q in [a0, a1, a2, a0, a2, a3]:
					_v(q[0], q[1], 2, q[2], Vector2(r, r) * 1.6)
		else:
			for q in [Vector3.ZERO, d0, d1]:
				_v(c + q * r + y * tall, -y, 2, Vector2(q.x, -q.z) * r, h)


func block(size: Vector3, at: Vector3, part := 3) -> void:
	var h := size * 0.5
	for ax in 3:
		for s in [-1.0, 1.0]:
			var n := Vector3.ZERO
			n[ax] = s
			var a := (ax + 1) % 3
			var b := (ax + 2) % 3
			var ps := []
			var uvs := []
			for q in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				var p := Vector3.ZERO
				p[ax] = s * h[ax]
				p[a] = q.x * h[a]
				p[b] = q.y * h[b]
				ps.append(at + p)
				uvs.append(Vector2(p.x if ax != 0 else p.z, p.z if ax == 1 else p.y))
			quad(ps, n, part, uvs, Vector2(h.x, h.z if ax == 1 else h.y) if ax != 0 else Vector2(h.z, h.y))


func done(m: Material) -> MeshInstance3D:
	st.index()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = m
	mi.set_meta("keep", true)
	return mi
