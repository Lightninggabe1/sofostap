class_name Film
extends Node
## Plays a cutscene written as a list of shots, so changing a shot is changing a line. Each shot is a dictionary:
##   n      its number in the plan            secs  how long it lasts
##   a, b   where the camera starts and ends: [where it is, what it looks at]. Leave b out for a still camera
##   fov    how wide the lens is, or [from, to]        hand  how much it shakes as if held (0 is a tripod)
##   on     a node the camera rides with (a, b are then measured from it)
##   start  called as the shot begins: puts everyone where they belong, so skipping or jumping in always works
##   act    called every frame with (seconds in, 0..1 through)
##   cues   [[seconds, sound, loudness] or [seconds, Callable], ...]
##   say    [[seconds, who, words, how long], ...]
##   dark   [fade in from black, fade out to black], in seconds
##   see    nodes that must be in the picture half way through (film tests check it)
## One tap shows SKIP; a second tap within two seconds skips.

signal ended(skipped: bool)
signal cut(shot: Dictionary)

var cam: Camera3D
var shots: Array = []
var i := -1
var t := 0.0
var playing := false
var black := 0.0
var line := []  # [who, words]
var skip_t := 0.0
var clock := 0.0
var _done_cues := {}


func play(camera: Camera3D, list: Array) -> void:
	cam = camera
	shots = list
	i = -1
	playing = true
	skip_t = 0.0
	_next()


func tap() -> void:
	if not playing:
		return
	if skip_t > 0.0:
		_finish(true)
	else:
		skip_t = 2.0


func _finish(skipped: bool) -> void:
	playing = false
	line = []
	ended.emit(skipped)


func _next() -> void:
	i += 1
	t = 0.0
	_done_cues = {}
	line = []
	if i >= shots.size():
		_finish(false)
		return
	var s: Dictionary = shots[i]
	if s.has("start"):
		s["start"].call()
	_frame(s)
	cut.emit(s)


func _process(delta: float) -> void:
	if not playing:
		return
	clock += delta
	skip_t = maxf(skip_t - delta, 0.0)
	t += delta
	var s: Dictionary = shots[i]
	if t >= s["secs"]:
		_next()
		return
	_frame(s)


func _frame(s: Dictionary) -> void:
	var u := clampf(t / float(s["secs"]), 0.0, 1.0)
	if s.has("act"):
		s["act"].call(t, u)
	var cues: Array = s.get("cues", [])
	for k in cues.size():
		if t >= cues[k][0] and not _done_cues.has(k):
			_done_cues[k] = true
			if cues[k][1] is Callable:
				cues[k][1].call()
			else:
				SFX.play(cues[k][1], cues[k][2], 0.0, 0.0)
	line = []
	for l in s.get("say", []):
		if t >= l[0] and t < l[0] + l[3]:
			line = [l[1], l[2]]
	var d: Array = s.get("dark", [0.0, 0.0])
	black = 0.0
	if d[0] > 0.0:
		black = maxf(black, 1.0 - t / d[0])
	if d[1] > 0.0:
		black = maxf(black, 1.0 - (s["secs"] - t) / d[1])
	if not s.has("a"):
		return
	var k := u * u * (3.0 - 2.0 * u)
	var a: Array = s["a"]
	var b: Array = s.get("b", a)
	var at: Vector3 = a[0].lerp(b[0], k)
	var to: Vector3 = a[1].lerp(b[1], k)
	if s.has("on"):
		at = s["on"].global_transform * at
		to = s["on"].global_transform * to
	var h: float = s.get("hand", 0.0)
	if h > 0.0:
		at += Vector3(sin(clock * 1.7) + 0.5 * sin(clock * 3.1), sin(clock * 2.3) + 0.5 * sin(clock * 4.3), 0.0) * 0.012 * h
		to += Vector3(sin(clock * 1.3 + 1.0), sin(clock * 1.9 + 2.0), 0.0) * 0.02 * h
	cam.global_transform = Transform3D(Basis.IDENTITY, at).looking_at(to, Vector3.UP)
	var f = s.get("fov", 45.0)
	cam.fov = lerpf(f[0], f[1], k) if f is Array else f
