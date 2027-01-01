class_name Sharpness
extends Node
## Keeps the game smooth on phones by drawing the world with fewer pixels when it falls behind, and with more when
## there's time to spare. The buttons and writing stay pin sharp: only the 3D picture changes size.
## A modern phone has 3.5 million pixels; at the old fixed setting it had to light 2.3 million of them every frame.

const START_LINES := 720.0  # how tall the 3D picture is to begin with
const BEST_LINES := 900.0
const LEAST_LINES := 430.0
const SLOW := 1000.0 / 48.0  # slower than this (ms a frame) and it gives up some sharpness
const EASY := 1000.0 / 58.0

var _ms := 0.0
var _n := 0
var _calm := 0  # easy spells in a row
var _rest := 2.0  # seconds to leave it alone
var _before := 0.0  # time a frame took before the last cut
var _was := 0.0  # and the scale it had
var _last := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_sharpen(START_LINES / _tall())


func _tall() -> float:
	return maxf(minf(get_window().size.x, get_window().size.y), 1.0)


func _sharpen(k: float) -> void:
	get_viewport().scaling_3d_scale = clampf(k, minf(LEAST_LINES / _tall(), 1.0), minf(BEST_LINES / _tall(), 1.0))


func _process(_delta: float) -> void:
	var now := Time.get_ticks_usec()
	var ms := (now - _last) / 1000.0
	_last = now
	if ms > 200.0 or get_tree().paused:
		return  # something was loading, or nobody's playing
	if _rest > 0.0:
		_rest -= ms / 1000.0
		return
	_ms += ms
	_n += 1
	if _ms < 1000.0:
		return
	var avg := _ms / _n
	_ms = 0.0
	_n = 0
	var k := get_viewport().scaling_3d_scale
	if _before > 0.0 and avg > _before * 0.94 and avg > SLOW:
		# fewer pixels didn't help, so they weren't what was slow: give the sharpness back
		_before = 0.0
		_sharpen(_was)
		_rest = 20.0
		return
	_before = 0.0
	if avg > SLOW:
		_calm = 0
		_before = avg
		_was = k
		_sharpen(k * clampf(sqrt(SLOW / avg), 0.75, 0.92))
		_rest = 0.5
	elif avg < EASY:
		_calm += 1
		if _calm >= 6:
			_calm = 0
			_sharpen(k * 1.07)
	else:
		_calm = 0
