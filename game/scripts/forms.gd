class_name Forms
## How Sheepy fights with each of his four weapons: guards, cuts and shots as a handful of poses.
## A pose is [when, [lean, spin, tilt, rise], right hand, right blade, left hand, left blade, [left leg, right leg], twirl].
##   when   0..1 the wind-up, 1 the moment it lands, 1..2 the cut going through, 2..3 the follow-through
##   lean   forwards is minus;  spin  about his own axis;  tilt  that axis leaning to his left (0.785 = 45 degrees)
##   hands and blades are directions: +x his right, +y up, -z ahead. A left hand of null holds the same weapon.
## For the guns, hands and barrel are given from the way he faces, so they stay on target as he turns.

const T := TAU
const D45 := PI / 4.0


static func _m(v: Vector3) -> Vector3:  # the same on his other side
	return Vector3(-v.x, v.y, v.z)


## Both blades doing the same, one each side.
static func _both(when: float, body: Array, h: Vector3, b: Vector3, legs: Array) -> Array:
	return [when, body, h, b, _m(h), _m(b), legs]


## A pose whose hands and blades are given from the ground, not from his leaning body: for landings.
static func _down(k: Array) -> Array:
	var b := (Basis.from_euler(Vector3(k[1][0], 0, k[1][2])) * Basis(Vector3.UP, k[1][1])).inverse()
	for i in [2, 3, 4, 5]:
		if k[i] != null:
			k[i] = b * (k[i] as Vector3).normalized()
	return k


static func all() -> Dictionary:
	var out_r := Vector3(0.98, 0.12, 0.1)
	return {
		"silverwake": {
			"guard": [0, [-0.10, -0.35, 0, -0.015], Vector3(0.55, -0.82, -0.2), Vector3(0.30, -0.12, -0.95), Vector3(-0.55, -0.78, 0.3), Vector3(-0.60, -0.10, 0.80), [0.32, -0.32]],
			"block": _both(0, [-0.12, 0, 0, -0.03], Vector3(-0.15, 0.0, -0.98), Vector3(-0.50, 0.85, -0.2), [0.3, -0.3]),
			"light": [
				[  # down across him from the right shoulder
					[0.6, [-0.02, -0.95, 0, 0.0], Vector3(0.70, 0.65, 0.2), Vector3(0.45, 0.75, 0.5), Vector3(-0.5, -0.7, -0.3), Vector3(-0.5, -0.3, -0.8), [0.5, -0.4]],
					[1.0, [-0.25, 0.0, 0, -0.01], Vector3(0.40, 0.2, -0.9), Vector3(0.55, 0.4, -0.75), Vector3(-0.6, -0.6, 0.1), Vector3(-0.7, -0.3, 0.3), [0.2, 0.1]],
					[1.6, [-0.36, 0.85, 0, -0.04], Vector3(-0.35, -0.6, -0.75), Vector3(-0.75, -0.45, -0.45), Vector3(-0.7, -0.4, 0.5), Vector3(-0.6, -0.2, 0.8), [-0.5, 0.6]],
					[3.0, [-0.26, 0.70, 0, -0.03], Vector3(-0.30, -0.7, -0.6), Vector3(-0.85, -0.35, -0.1), Vector3(-0.7, -0.5, 0.4), Vector3(-0.6, -0.2, 0.8), [-0.4, 0.5]]],
				[  # the left blade comes up through the gap, and its light flies on
					[0.5, [-0.34, 1.15, 0, -0.06], Vector3(0.2, -0.7, -0.6), Vector3(-0.3, -0.3, -0.9), Vector3(-0.8, -0.5, 0.3), Vector3(-0.8, -0.35, 0.5), [-0.6, 0.6]],
					[1.0, [-0.16, 0.10, 0, 0.0], Vector3(0.6, -0.6, -0.2), Vector3(0.6, -0.3, -0.7), Vector3(-0.35, -0.1, -0.95), Vector3(-0.35, 0.1, -0.93), [0.0, 0.0]],
					[1.6, [0.06, -0.85, 0, 0.03], Vector3(0.7, -0.6, 0.2), Vector3(0.7, -0.3, 0.6), Vector3(0.30, 0.75, -0.55), Vector3(0.62, 0.72, -0.2), [0.6, -0.5]],
					[3.0, [0.0, -0.70, 0, 0.0], Vector3(0.7, -0.65, 0.2), Vector3(0.7, -0.3, 0.6), Vector3(0.25, 0.65, -0.7), Vector3(0.70, 0.65, 0.1), [0.5, -0.4]]],
				[  # a long thrust, the whole body behind it
					[0.5, [-0.10, -1.10, 0, -0.04], Vector3(0.80, -0.2, 0.6), Vector3(0.75, 0.05, -0.6), Vector3(-0.3, -0.2, -0.9), Vector3(-0.2, 0.5, -0.85), [0.6, -0.6]],
					[1.0, [-0.46, 0.45, 0, -0.05], Vector3(0.35, 0.05, -0.95), Vector3(0.42, 0.02, -0.9), Vector3(-0.8, -0.1, 0.6), Vector3(-0.8, 0.1, 0.55), [-0.9, 0.8]],
					[3.0, [-0.42, 0.40, 0, -0.05], Vector3(0.32, 0.0, -0.95), Vector3(0.38, 0.0, -0.9), Vector3(-0.8, -0.2, 0.6), Vector3(-0.8, 0.0, 0.6), [-0.8, 0.8]]],
				[  # off the ground, spinning at 45 degrees with both blades out, and down in a cross
					_both(0.22, [-0.28, -0.70, 0.0, -0.09], Vector3(0.80, -0.5, 0.2), Vector3(0.80, -0.4, 0.4), [0.5, -0.5]),
					_both(0.52, [-0.10, 2.10, 0.62, 0.20], out_r, out_r, [0.5, 0.2]),
					_both(0.82, [-0.10, 4.70, D45, 0.30], out_r, out_r, [0.7, 0.3]),
					_both(1.08, [-0.30, T - 0.05, 0.22, 0.10], Vector3(0.30, 0.45, -0.85), Vector3(0.35, 0.75, -0.55), [0.4, -0.2]),
					_both(1.40, [-0.46, T, 0.0, -0.05], Vector3(-0.25, -0.25, -0.93), Vector3(-0.72, 0.0, -0.69), [0.6, -0.7]),
					_both(3.0, [-0.40, T, 0.0, -0.05], Vector3(-0.20, -0.35, -0.9), Vector3(-0.82, 0.0, -0.55), [0.55, -0.6])]],
			"heavy": [  # drawn right back, light pouring in, then let go all at once
				_both(0.5, [-0.50, 0, 0, -0.09], Vector3(0.65, -0.35, 0.65), Vector3(0.50, 0.0, 0.85), [0.7, -0.7]),
				_both(0.92, [-0.56, 0, 0, -0.11], Vector3(0.65, -0.25, 0.72), Vector3(0.42, 0.1, 0.90), [0.75, -0.75]),
				_both(1.10, [-0.20, 0, 0, 0.06], Vector3(0.70, 0.1, -0.7), Vector3(0.85, 0.2, -0.5), [0.2, -0.3]),
				_both(1.45, [0.06, 0, 0, 0.05], Vector3(-0.35, 0.5, -0.78), Vector3(-0.68, 0.62, -0.38), [0.1, -0.4]),
				_both(3.0, [0.02, 0, 0, 0.0], Vector3(-0.30, 0.4, -0.85), Vector3(-0.75, 0.55, -0.3), [0.2, -0.4])],
			"ability": [  # two turns on a tilted axis, the light thrown off the end of them
				_both(0.35, [-0.34, -0.80, 0, -0.10], Vector3(0.75, -0.5, 0.35), Vector3(0.75, -0.3, 0.6), [0.6, -0.6]),
				_both(1.0, [-0.12, T * 0.75, D45, 0.32], out_r, out_r, [0.7, 0.2]),
				_both(1.55, [-0.12, T * 1.45, -0.55, 0.34], out_r, out_r, [0.2, 0.7]),
				_both(2.1, [-0.40, T * 2.0 + 0.1, 0.0, -0.06], Vector3(0.85, -0.2, -0.45), Vector3(0.90, 0.1, -0.35), [0.7, -0.7]),
				_both(3.0, [-0.34, T * 2.0, 0.0, -0.06], Vector3(0.80, -0.4, 0.2), Vector3(0.75, -0.15, 0.6), [0.6, -0.6])]},
		"eventide": {
			"guard": [0, [-0.10, -0.55, 0, -0.02], Vector3(0.55, -0.82, 0.15), Vector3(0.72, -0.17, 0.66), Vector3(-0.60, -0.78, -0.2), Vector3.FORWARD, [0.35, -0.35]],
			"block": [0, [-0.14, 0.1, 0, -0.04], Vector3(0.35, -0.05, -0.93), Vector3(-0.90, 0.38, -0.2), null, null, [0.35, -0.35]],
			"light": [
				[  # dragged low behind him, then up through whoever is there
					[0.65, [-0.42, -1.05, 0, -0.10], Vector3(0.65, -0.65, 0.4), Vector3(0.70, -0.18, 0.70), null, null, [0.8, -0.7]],
					[1.0, [-0.22, 0.05, 0, -0.02], Vector3(0.45, -0.25, -0.85), Vector3(0.62, -0.05, -0.78), null, null, [0.4, -0.2]],
					[1.35, [0.02, 0.85, 0, 0.04], Vector3(-0.05, 0.60, -0.80), Vector3(-0.15, 0.80, -0.55), null, null, [-0.3, 0.3]],
					[1.9, [0.10, 1.30, 0, 0.02], Vector3(-0.30, 0.85, -0.2), Vector3(-0.62, 0.72, 0.30), null, null, [-0.6, 0.4]],
					[3.0, [0.02, 1.10, 0, -0.01], Vector3(-0.30, 0.70, -0.4), Vector3(-0.75, 0.55, 0.35), null, null, [-0.5, 0.4]]],
				[  # the corkscrew: low and wound up, off one foot, right round at 45 degrees with the blade at full reach, and down
					[0.30, [-0.40, 1.75, 0.10, -0.08], Vector3(0.70, -0.60, 0.40), Vector3(0.90, -0.30, 0.30), Vector3(-0.8, -0.3, 0.4), Vector3.FORWARD, [-0.8, 0.8]],
					[0.52, [-0.18, 3.10, 0.60, 0.10], Vector3(0.95, -0.20, 0.2), Vector3(0.97, -0.15, 0.2), Vector3(-0.9, 0.1, -0.2), Vector3.FORWARD, [0.3, 0.9]],
					[0.74, [-0.06, 4.75, D45, 0.30], out_r, Vector3(0.99, 0.10, 0.05), Vector3(-0.95, 0.1, -0.2), Vector3.FORWARD, [0.9, 0.2]],
					[0.92, [-0.05, T - 0.35, 0.60, 0.34], Vector3(0.70, 0.72, -0.05), Vector3(0.55, 0.83, 0.10), Vector3(-0.8, 0.2, 0.4), Vector3.FORWARD, [0.9, -0.3]],
					[1.10, [-0.45, T + 0.12, 0.15, 0.08], Vector3(0.20, 0.35, -0.92), Vector3(0.15, 0.35, -0.93), Vector3(-0.7, 0.1, 0.6), Vector3.FORWARD, [0.7, -0.6]],
					_down([1.30, [-0.58, T + 0.20, 0.0, -0.05], Vector3(0.15, -0.50, -0.85), Vector3(0.05, -0.10, -0.99), Vector3(-0.7, 0.3, 0.7), Vector3.FORWARD, [0.95, -0.75]]),
					_down([3.0, [-0.50, T + 0.12, 0.0, -0.05], Vector3(0.18, -0.55, -0.82), Vector3(0.08, -0.10, -0.99), Vector3(-0.8, 0.1, 0.6), Vector3.FORWARD, [0.85, -0.7]])],
				[  # one whole turn, low, arms wide: everybody round him
					[0.45, [-0.38, -1.15, -0.10, -0.10], Vector3(0.80, -0.45, 0.4), Vector3(0.88, -0.10, 0.45), Vector3(-0.8, -0.2, -0.5), Vector3.FORWARD, [0.8, -0.7]],
					[1.0, [-0.24, 1.10, -0.22, -0.02], Vector3(0.97, -0.05, 0.0), Vector3(0.98, 0.0, -0.1), Vector3(-0.95, 0.0, 0.2), Vector3.FORWARD, [0.2, 0.5]],
					[1.55, [-0.14, 4.20, 0.28, 0.05], Vector3(0.97, 0.05, 0.0), Vector3(0.98, 0.05, 0.0), Vector3(-0.95, 0.1, 0.1), Vector3.FORWARD, [0.6, 0.0]],
					[2.1, [-0.30, T + 0.55, 0.0, -0.07], Vector3(0.80, -0.20, -0.5), Vector3(0.90, -0.05, -0.4), Vector3(-0.8, -0.1, 0.5), Vector3.FORWARD, [-0.7, 0.8]],
					[3.0, [-0.26, T + 0.35, 0.0, -0.06], Vector3(0.75, -0.45, -0.3), Vector3(0.92, -0.12, -0.2), Vector3(-0.8, -0.3, 0.4), Vector3.FORWARD, [-0.5, 0.6]]]],
			"heavy": [  # wide and deep, drawn back and held while the blade drinks light; then everything at once
				[0.45, [-0.46, -1.15, 0, -0.08], Vector3(0.70, -0.45, 0.55), Vector3(0.62, -0.05, 0.78), null, null, [0.95, -0.9]],
				[0.92, [-0.52, -1.30, 0, -0.09], Vector3(0.70, -0.35, 0.62), Vector3(0.52, 0.02, 0.85), null, null, [1.0, -0.95]],
				[1.04, [0.05, -0.30, 0, 0.16], Vector3(0.45, 0.80, 0.0), Vector3(0.40, 0.88, 0.20), null, null, [0.6, 0.2]],
				[1.22, [-0.40, 0.10, 0, 0.12], Vector3(0.15, 0.50, -0.85), Vector3(0.10, 0.45, -0.89), null, null, [0.5, -0.5]],
				_down([1.45, [-0.62, 0.20, 0, -0.06], Vector3(0.10, -0.50, -0.86), Vector3(0.03, -0.10, -0.99), null, null, [1.0, -0.8]]),
				_down([2.3, [-0.56, 0.18, 0, -0.06], Vector3(0.12, -0.55, -0.83), Vector3(0.05, -0.10, -0.99), null, null, [1.0, -0.8]]),
				_down([3.0, [-0.30, -0.10, 0, -0.04], Vector3(0.35, -0.75, -0.50), Vector3(0.45, -0.14, -0.88), null, null, [0.6, -0.5]])],
			"ability": [  # the corkscrew twice over, high, and the ground splits where it lands
				[0.20, [-0.46, -1.10, 0, -0.09], Vector3(0.75, -0.50, 0.45), Vector3(0.85, -0.20, 0.45), Vector3(-0.8, -0.3, 0.3), Vector3.FORWARD, [0.9, -0.8]],
				[0.42, [-0.12, 2.00, 0.55, 0.28], out_r, Vector3(0.98, 0.0, 0.1), Vector3(-0.95, 0.0, -0.2), Vector3.FORWARD, [0.3, 0.9]],
				[0.64, [-0.05, 6.40, D45, 0.62], out_r, Vector3(0.99, 0.10, 0.05), Vector3(-0.95, 0.1, -0.2), Vector3.FORWARD, [0.9, 0.2]],
				[0.84, [-0.05, T * 2.0 - 1.7, 0.70, 0.66], Vector3(0.80, 0.60, 0.0), Vector3(0.70, 0.71, 0.05), Vector3(-0.8, 0.2, 0.4), Vector3.FORWARD, [0.9, -0.3]],
				[0.97, [-0.35, T * 2.0 + 0.05, 0.20, 0.30], Vector3(0.25, 0.60, -0.75), Vector3(0.20, 0.70, -0.68), Vector3(-0.7, 0.1, 0.6), Vector3.FORWARD, [0.7, -0.6]],
				_down([1.12, [-0.62, T * 2.0 + 0.20, 0.0, -0.06], Vector3(0.12, -0.50, -0.86), Vector3(0.03, -0.10, -0.99), Vector3(-0.7, 0.3, 0.7), Vector3.FORWARD, [1.0, -0.8]]),
				_down([2.3, [-0.56, T * 2.0 + 0.18, 0.0, -0.06], Vector3(0.12, -0.55, -0.83), Vector3(0.05, -0.10, -0.99), Vector3(-0.8, 0.1, 0.6), Vector3.FORWARD, [1.0, -0.8]]),
				_down([3.0, [-0.30, T * 2.0 - 0.1, 0.0, -0.04], Vector3(0.40, -0.75, -0.45), Vector3(0.50, -0.14, -0.85), Vector3(-0.7, -0.5, 0.3), Vector3.FORWARD, [0.6, -0.5]])]},
		"duskhammer": {
			"guard": [0, [-0.06, -0.35, 0, -0.01], Vector3(0.15, -0.72, -0.68), Vector3(-0.15, -0.42, -0.90), null, null, [0.3, -0.25]],
			"block": [0, [-0.12, 0, 0, -0.03], Vector3(-0.1, -0.05, -1), Vector3(-0.60, 0.78, -0.2), null, null, [0.3, -0.3]],
			"light": [
				[  # square on, both paws
					[0.6, [-0.12, -0.30, 0, -0.03], Vector3(-0.02, 0.02, -1), Vector3(0, 0.02, -1), null, null, [0.45, -0.45]],
					[3.0, [-0.08, -0.30, 0, -0.02], Vector3(-0.02, 0.0, -1), Vector3(0, 0.0, -1), null, null, [0.45, -0.45]]],
				[  # side on, one paw, the other out behind for balance
					[0.6, [-0.06, 1.20, 0, -0.02], Vector3(0.05, 0.05, -1), Vector3(0, 0.02, -1), Vector3(-0.3, -0.5, 0.8), Vector3.FORWARD, [-0.5, 0.5]],
					[3.0, [-0.02, 1.10, 0, -0.02], Vector3(0.05, 0.0, -1), Vector3(0, 0.0, -1), Vector3(-0.3, -0.6, 0.7), Vector3.FORWARD, [-0.5, 0.5]]],
				[  # leaning away over his heel
					[0.6, [0.12, -1.00, 0.28, -0.03], Vector3(0.10, 0.02, -1), Vector3(0, 0.02, -1), Vector3(-0.5, -0.3, 0.8), Vector3.FORWARD, [0.7, -0.3]],
					[3.0, [0.08, -0.90, 0.22, -0.03], Vector3(0.10, 0.0, -1), Vector3(0, 0.0, -1), Vector3(-0.5, -0.4, 0.7), Vector3.FORWARD, [0.6, -0.3]]]],
			"heavy": [  # down on his heels while it charges; the shot throws him back, and he spins it home
				[0.45, [-0.34, -0.60, 0, -0.10], Vector3(0.12, -0.45, -0.88), Vector3(0.0, -0.18, -0.98), null, null, [0.85, -0.8]],
				[0.90, [-0.38, -0.70, 0, -0.12], Vector3(0.08, -0.12, -0.99), Vector3(0, 0.0, -1), null, null, [0.9, -0.9]],
				[1.0, [-0.20, -0.60, 0, -0.08], Vector3(0.05, 0.05, -1), Vector3(0, 0.0, -1), null, null, [0.8, -0.8]],
				[1.7, [0.36, -0.85, 0, 0.04], Vector3(0.15, 0.80, -0.6), Vector3(0.05, 0.90, -0.42), Vector3(-0.6, 0.1, -0.5), Vector3.FORWARD, [0.7, 0.2], 0.0],
				[2.2, [0.10, -0.60, 0, 0.0], Vector3(0.35, -0.10, -0.93), Vector3(0, 0.15, -0.98), Vector3(-0.6, -0.5, 0.2), Vector3.FORWARD, [0.4, -0.3], 3.6],
				[2.7, [-0.02, -0.45, 0, -0.01], Vector3(0.30, -0.50, -0.8), Vector3(-0.05, -0.25, -0.96), Vector3(-0.5, -0.6, -0.2), Vector3.FORWARD, [0.3, -0.3], T],
				[3.0, [-0.06, -0.35, 0, -0.01], Vector3(0.15, -0.70, -0.70), Vector3(-0.15, -0.40, -0.90), null, null, [0.3, -0.25], T]]},
		"nightpiercer": {
			"guard": [0, [-0.08, -0.60, 0, -0.015], Vector3(0.20, -0.72, -0.62), Vector3(-0.62, -0.32, -0.72), null, null, [0.32, -0.3]],
			"block": [0, [-0.12, -0.2, 0, -0.03], Vector3(0.35, -0.45, -0.8), Vector3(-0.78, 0.60, -0.15), null, null, [0.3, -0.3]],
			"light": [[  # into the shoulder, weight forward
				[0.6, [-0.16, -0.62, 0, -0.03], Vector3(0.10, -0.32, -0.94), Vector3(0, 0.0, -1), null, null, [0.5, -0.5]],
				[3.0, [-0.13, -0.60, 0, -0.03], Vector3(0.10, -0.34, -0.93), Vector3(0, 0.0, -1), null, null, [0.5, -0.5]]]],
			"heavy": [  # down low, vanes open
				[0.6, [-0.26, -0.75, 0, -0.12], Vector3(0.10, -0.28, -0.95), Vector3(0, 0.02, -1), null, null, [1.05, -0.9]],
				[2.2, [-0.18, -0.72, 0, -0.11], Vector3(0.10, -0.28, -0.95), Vector3(0, 0.02, -1), null, null, [1.0, -0.9]],
				[3.0, [-0.10, -0.62, 0, -0.03], Vector3(0.15, -0.60, -0.75), Vector3(-0.40, -0.20, -0.88), null, null, [0.4, -0.4]]],
			"ability": [  # over sideways at 45 degrees, firing all the way across
				[0.35, [-0.20, -1.20, 0.20, -0.06], Vector3(0.05, -0.30, -0.95), Vector3(-0.32, 0.0, -0.95), null, null, [0.7, -0.6]],
				[1.0, [-0.06, -0.85, D45, 0.34], Vector3(0.10, -0.30, -0.95), Vector3(-0.16, -0.02, -0.98), null, null, [0.9, 0.3]],
				[1.7, [-0.06, -0.40, -0.45, 0.34], Vector3(0.12, -0.30, -0.95), Vector3(0.14, -0.02, -0.98), null, null, [0.2, 0.9]],
				[2.3, [-0.28, -0.60, 0.0, -0.10], Vector3(0.10, -0.32, -0.94), Vector3(0.20, 0.0, -0.98), null, null, [0.9, -0.9]],
				[3.0, [-0.16, -0.60, 0.0, -0.04], Vector3(0.12, -0.45, -0.88), Vector3(-0.1, -0.1, -0.98), null, null, [0.5, -0.5]]]},
	}
