extends CharacterBody3D
## A SOFOSTAP toy. One script for every toy: the kit sets their moves.
## When controlled, input drives them; otherwise a simple squad AI does.
## Light combo, heavy move, dodge roll, block and parry, finishers, knock-outs and revives.

signal health_changed(hp: float, max_hp: float)
signal combo_changed(count: int)
signal knocked_out

enum S { FREE, ATTACK, DODGE, HIT, FINISHER, KO, ABILITY }

const GRAVITY := 20.0
const ProjectileScript := preload("res://scripts/projectile.gd")
const Gadgets := preload("res://scripts/gadgets.gd")  # Rocket's gadgets, Little Bright's potions, Smanbow's spells
const PARRY_WINDOW := 0.22
const DODGE_TIME := 0.42
const REVIVE_TIME := 2.0
const CHARGE_TIME := 0.7
const PERFECT_WINDOW := 0.15
# the controlled toy turns this far toward the camera so a bit of its face shows
const FACE_TILT := -0.25

# start / active / recover are seconds; arm: 0 left, 1 right, 2 both.
# heavy "type": melee (default), slam (hits all around), shot (ranged, nearest in front).
# Each toy has two abilities (cooldowns) and an ultimate (charged by dealing damage).
# An ability is a short timeline: each effect fires "at" seconds in.
#   dash: rush forward hitting everything on the way    proj: throw / fire projectiles
#   aoe: hit everything within a radius (can tick)      leap: jump onto the nearest enemy
#   buff: boost damage / toughness / speed, heal         barrage: a volley at nearby enemies
const PINK := Color(1.0, 0.45, 0.7)
const PURPLE := Color(0.7, 0.3, 1.0)
const ICE := Color(0.55, 0.85, 1.0)
const FIRE := Color(1.0, 0.55, 0.2)
const STINK := Color(0.40, 0.42, 0.18)
const CARROT := Color(1.0, 0.5, 0.1)

const L_FAST := [
	{"dmg": 9.0, "stagger": 12.0, "start": 0.07, "active": 0.1, "recover": 0.2, "lunge": 2.4, "range": 1.5, "arm": 1},
	{"dmg": 9.0, "stagger": 12.0, "start": 0.07, "active": 0.1, "recover": 0.2, "lunge": 2.4, "range": 1.5, "arm": 0},
	{"dmg": 16.0, "stagger": 24.0, "start": 0.13, "active": 0.12, "recover": 0.36, "lunge": 4.2, "range": 1.7, "arm": 2, "knock": 4.0},
]
const L_HEAVY := [
	{"dmg": 15.0, "stagger": 20.0, "start": 0.14, "active": 0.12, "recover": 0.3, "lunge": 2.0, "range": 1.8, "arm": 1},
	{"dmg": 15.0, "stagger": 20.0, "start": 0.14, "active": 0.12, "recover": 0.3, "lunge": 2.0, "range": 1.8, "arm": 0},
	{"dmg": 26.0, "stagger": 40.0, "start": 0.22, "active": 0.14, "recover": 0.45, "lunge": 3.0, "range": 2.0, "arm": 2, "knock": 6.0},
]
const H_MELEE := {"dmg": 22.0, "stagger": 40.0, "start": 0.3, "active": 0.14, "recover": 0.42, "lunge": 4.8, "range": 1.9, "arm": 2, "knock": 7.0}
const H_SLAM := {"type": "slam", "dmg": 28.0, "stagger": 55.0, "start": 0.45, "active": 0.15, "recover": 0.55, "lunge": 1.0, "range": 2.9, "arm": 2, "knock": 8.0}

## Dragon, from photos of the real toy. His plush is sage green; the other colours are in models_src/dragon.sculta.
const DRAGON_LOOK := {"col": Color(0.42, 0.465, 0.36), "belly": Color(0.7, 0.66, 0.61), "body": Vector3(0.19, 0.38, 0.15), "head_r": 0.2, "extras": ["dragon"]}

const KITS := {
	"ellen": {
		"name": "ELLEN", "el": "karate", "hp": 100.0, "speed": 5.2, "scale": 1.35, "model": "rabbit",
		"light": L_FAST, "heavy": H_MELEE,
		"abilities": [
			{"name": "KICK", "cd": 5.0, "dur": 0.55, "anim": "lunge", "fx": [{"t": "dash", "at": 0.08, "dist": 6.0, "dmg": 18.0, "stagger": 30.0, "launch": 7.0}]},
			{"name": "WHIRL", "cd": 7.0, "dur": 0.6, "anim": "spin", "fx": [{"t": "aoe", "at": 0.1, "radius": 2.4, "dmg": 8.0, "stagger": 12.0, "ticks": 3, "interval": 0.14, "color": PINK}]},
		],
		"ult": {"name": "100 KICKS", "dur": 1.6, "anim": "spin", "fx": [{"t": "aoe", "at": 0.1, "radius": 2.8, "dmg": 9.0, "stagger": 18.0, "ticks": 10, "interval": 0.13, "color": PINK}, {"t": "aoe", "at": 1.45, "radius": 3.2, "dmg": 25.0, "stagger": 60.0, "launch": 8.0, "color": Color(1, 0.85, 0.3)}]},
	},
	"william": {
		"name": "WILLIAM", "el": "dark", "hp": 150.0, "speed": 4.2, "scale": 1.45, "model": "teddy",
		"light": L_HEAVY, "heavy": H_SLAM,
		"abilities": [
			{"name": "DARK FIST", "cd": 4.0, "dur": 0.5, "anim": "throw", "fx": [{"t": "proj", "at": 0.2, "dmg": 25.0, "stagger": 35.0, "speed": 16.0, "color": PURPLE, "size": 0.16}]},
			{"name": "RAGE", "cd": 14.0, "dur": 0.5, "anim": "raise", "fx": [{"t": "buff", "at": 0.2, "dmg_mult": 1.6, "dur": 6.0, "color": PURPLE}]},
		],
		"ult": {"name": "ERUPTION", "dur": 1.2, "anim": "slam", "fx": [{"t": "aoe", "at": 0.6, "radius": 4.5, "dmg": 55.0, "stagger": 90.0, "launch": 9.0, "color": PURPLE}]},
	},
	"sheepy": {
		"name": "SHEEPY", "el": "gun", "hp": 110.0, "speed": 5.5, "scale": 1.0, "model": "lambkin", "height": 1.0,
		"light": [
			{"dmg": 7.0, "stagger": 9.0, "start": 0.06, "active": 0.09, "recover": 0.17, "lunge": 2.6, "range": 1.75, "arm": 1},
			{"dmg": 7.0, "stagger": 9.0, "start": 0.06, "active": 0.09, "recover": 0.17, "lunge": 2.6, "range": 1.75, "arm": 0},
			{"dmg": 8.0, "stagger": 10.0, "start": 0.06, "active": 0.09, "recover": 0.17, "lunge": 2.6, "range": 1.75, "arm": 1},
			{"dmg": 14.0, "stagger": 20.0, "start": 0.1, "active": 0.12, "recover": 0.32, "lunge": 3.8, "range": 1.9, "arm": 2, "knock": 4.0},
		],
		"heavy": {"type": "shot", "dmg": 18.0, "stagger": 22.0, "start": 0.16, "active": 0.05, "recover": 0.28, "lunge": 0.0, "range": 13.0, "arm": 1, "knock": 3.0},
		"abilities": [
			{"name": "FLURRY", "cd": 5.0, "dur": 0.5, "anim": "lunge", "fx": [{"t": "dash", "at": 0.05, "dist": 5.0, "dmg": 12.0, "stagger": 20.0}, {"t": "aoe", "at": 0.35, "radius": 2.0, "dmg": 10.0, "stagger": 14.0, "ticks": 2, "interval": 0.08, "color": Color(0.85, 0.9, 1.0)}]},
			{"name": "DOUBLE TAP", "cd": 4.0, "dur": 0.45, "anim": "throw", "fx": [{"t": "proj", "at": 0.1, "dmg": 16.0, "stagger": 18.0, "speed": 30.0, "color": Color(1, 0.9, 0.5), "size": 0.05}, {"t": "proj", "at": 0.25, "dmg": 16.0, "stagger": 18.0, "speed": 30.0, "color": Color(1, 0.9, 0.5), "size": 0.05}]},
		],
		"ult": {"name": "STAMPEDE", "dur": 1.6, "anim": "throw", "fx": [{"t": "barrage", "at": 0.1, "count": 10, "interval": 0.13, "dmg": 16.0, "stagger": 20.0, "speed": 32.0, "color": Color(1, 0.9, 0.5), "size": 0.05}]},
	},
	"snowy": {
		"name": "SNOWY", "el": "ice", "hp": 110.0, "speed": 4.8, "scale": 1.35, "model": "simple",
		"spec": {"col": Color(0.86, 0.88, 0.92), "body": Vector3(0.22, 0.24, 0.21), "head_r": 0.15, "extras": ["snowman", "carrot_nose", "top_hat", "scarf"]},
		"light": L_FAST, "heavy": H_MELEE,
		"abilities": [
			{"name": "SNOWBALL", "cd": 3.5, "dur": 0.45, "anim": "throw", "fx": [{"t": "proj", "at": 0.18, "dmg": 12.0, "stagger": 10.0, "speed": 15.0, "freeze": 2.0, "color": ICE, "size": 0.13}]},
			{"name": "FROST", "cd": 9.0, "dur": 0.5, "anim": "raise", "fx": [{"t": "aoe", "at": 0.2, "radius": 3.0, "dmg": 10.0, "stagger": 10.0, "freeze": 1.8, "color": ICE}]},
		],
		"ult": {"name": "BLIZZARD", "dur": 1.4, "anim": "raise", "fx": [{"t": "aoe", "at": 0.2, "radius": 5.5, "dmg": 8.0, "stagger": 10.0, "freeze": 3.5, "ticks": 4, "interval": 0.3, "color": ICE}]},
	},
	"rudolph": {
		"name": "RUDOLPH", "el": "fire", "hp": 130.0, "speed": 4.6, "scale": 1.12, "model": "reindeer", "height": 1.0,
		"light": L_HEAVY, "heavy": H_MELEE,
		"abilities": [
			{"name": "BOMB", "cd": 4.0, "dur": 0.5, "anim": "throw", "fx": [{"t": "proj", "at": 0.2, "dmg": 30.0, "stagger": 40.0, "speed": 9.0, "lob": true, "radius": 2.4, "launch": 6.0, "color": FIRE, "size": 0.15}]},
			{"name": "CHARGE", "cd": 6.0, "dur": 0.7, "anim": "lunge", "fx": [{"t": "dash", "at": 0.1, "dist": 8.0, "dmg": 22.0, "stagger": 40.0, "launch": 6.0}]},
		],
		"ult": {"name": "CARPET BOMB", "dur": 1.8, "anim": "throw", "fx": [{"t": "barrage", "at": 0.1, "count": 8, "interval": 0.18, "dmg": 26.0, "stagger": 35.0, "speed": 10.0, "lob": true, "radius": 2.2, "launch": 5.0, "color": FIRE, "size": 0.14}]},
	},
	"smanbow": {
		"name": "SMANBOW", "el": "magic", "hp": 95.0, "speed": 5.0, "scale": 1.35, "model": "simple",
		"spec": {"col": Color(0.98, 0.94, 1.0), "body": Vector3(0.21, 0.25, 0.2), "head_r": 0.16, "ears": "pointy", "tail": "bushy", "extras": ["horn", "mane"]},
		"light": L_FAST, "heavy": {"type": "shot", "dmg": 16.0, "stagger": 20.0, "start": 0.2, "active": 0.05, "recover": 0.3, "lunge": 0.0, "range": 12.0, "arm": 2, "knock": 3.0},
		"abilities": [
			{"name": "BLAST", "cd": 3.0, "dur": 0.45, "anim": "raise", "fx": [{"t": "proj", "at": 0.15, "dmg": 22.0, "stagger": 28.0, "speed": 20.0, "radius": 1.6, "color": PINK, "size": 0.14}]},
			{"name": "SHIELD", "cd": 15.0, "dur": 0.5, "anim": "raise", "fx": [{"t": "buff", "at": 0.2, "dr": 0.6, "dur": 6.0, "allies": 6.0, "color": Color(0.5, 0.8, 1.0)}]},
		],
		"ult": {"name": "DARK NOVA", "dur": 1.3, "anim": "raise", "fx": [{"t": "aoe", "at": 0.7, "radius": 5.0, "dmg": 50.0, "stagger": 80.0, "launch": 7.0, "color": PURPLE}]},
	},
	"waddle": {
		"name": "WADDLE", "el": "gun", "plain": true, "hp": 90.0, "speed": 5.4, "scale": 1.0, "model": "pip", "height": 1.0,
		"light": L_FAST, "heavy": H_MELEE,
		"abilities": [
			{"name": "SLIDE", "cd": 4.0, "dur": 0.6, "beat": 0.08, "anim": "lunge", "fx": [{"t": "dash", "at": 0.05, "dist": 7.0, "dmg": 14.0, "stagger": 25.0, "launch": 5.0}]},
			{"name": "FISH+ONION", "desc": "Two fish and an onion, straight down. Fills him up, patches him up and charges his ultimate.", "cd": 12.0, "dur": 0.75, "beat": 0.25, "anim": "raise", "fx": [{"t": "feed", "at": 0.3, "n": 2.0}, {"t": "buff", "at": 0.35, "ult": 45.0, "heal": 20.0, "color": STINK}]},
		],
		"ult": {"name": "SECRET WEAPON", "desc": "Turns round, and lets go of everything he has eaten. The more fish in him, the longer it lasts.", "dur": 2.6, "beat": 0.45, "anim": "spin", "fx": [{"t": "aoe", "at": 0.45, "radius": 4.6, "dmg": 13.0, "stagger": 25.0, "panic": 4.0, "ticks": 3, "interval": 0.22, "fish": true, "color": STINK}]},
	},
	"bruno": {
		"name": "BRUNO", "el": "dust", "hp": 160.0, "speed": 4.4, "scale": 1.5, "model": "simple",
		"spec": {"col": Color(0.62, 0.55, 0.45), "head": Color(0.68, 0.6, 0.5), "belly": Color(0.85, 0.8, 0.7), "body": Vector3(0.27, 0.27, 0.25), "head_r": 0.17, "ears": "floppy", "tail": "thin"},
		"light": L_HEAVY, "heavy": H_SLAM,
		"abilities": [
			{"name": "POUNCE", "cd": 5.0, "dur": 0.75, "anim": "leap", "fx": [{"t": "leap", "at": 0.0, "range": 8.0}, {"t": "aoe", "at": 0.45, "radius": 2.2, "dmg": 35.0, "stagger": 55.0, "launch": 5.0, "color": Color(0.9, 0.85, 0.7)}]},
			{"name": "GROWL", "cd": 10.0, "dur": 0.5, "anim": "raise", "fx": [{"t": "aoe", "at": 0.2, "radius": 6.0, "dmg": 0.0, "stagger": 25.0, "panic": 3.5, "color": Color(0.95, 0.7, 0.4)}]},
		],
		"ult": {"name": "OLD DOG'S FURY", "dur": 0.6, "anim": "raise", "fx": [{"t": "buff", "at": 0.3, "dmg_mult": 1.8, "speed": 1.35, "dr": 0.4, "heal": 40.0, "dur": 8.0, "color": Color(1, 0.6, 0.3)}]},
	},
	"vanilia": {
		"name": "VANILIA", "el": "carrot", "hp": 120.0, "speed": 4.6, "scale": 1.4, "model": "simple",
		"spec": {"col": Color(0.96, 0.9, 0.78), "body": Vector3(0.27, 0.26, 0.24), "head_r": 0.16, "ears": "long"},
		"light": L_FAST, "heavy": H_MELEE,
		"abilities": [
			{"name": "CARROTS", "cd": 3.5, "dur": 0.5, "anim": "throw", "fx": [{"t": "proj", "at": 0.15, "count": 3, "spread": 0.25, "dmg": 14.0, "stagger": 16.0, "speed": 18.0, "color": CARROT, "size": 0.08}]},
			{"name": "NUNCHUCKS", "cd": 6.0, "dur": 0.7, "anim": "spin", "fx": [{"t": "aoe", "at": 0.1, "radius": 2.3, "dmg": 11.0, "stagger": 16.0, "ticks": 4, "interval": 0.12, "color": Color(0.96, 0.9, 0.78)}]},
		],
		"ult": {"name": "CARROT RAIN", "dur": 1.8, "anim": "raise", "fx": [{"t": "barrage", "at": 0.1, "count": 12, "interval": 0.12, "dmg": 18.0, "stagger": 20.0, "speed": 9.0, "lob": true, "radius": 1.4, "color": CARROT, "size": 0.09}]},
	},
	"snorlax": {
		"name": "SNORLAX", "el": "dust", "hp": 200.0, "speed": 3.6, "scale": 1.85, "model": "snorlax",
		"spec": {"col": Color(0.15, 0.32, 0.38), "head": Color(0.15, 0.32, 0.38), "belly": Color(0.93, 0.88, 0.74), "body": Vector3(0.3, 0.28, 0.26), "head_r": 0.17, "ears": "pointy"},
		"light": L_HEAVY, "heavy": H_SLAM,
		"abilities": [
			{"name": "BODY SLAM", "cd": 6.0, "dur": 0.85, "anim": "leap", "fx": [{"t": "leap", "at": 0.0, "range": 6.0}, {"t": "aoe", "at": 0.5, "radius": 3.0, "dmg": 32.0, "stagger": 60.0, "launch": 8.0, "color": Color(0.9, 0.88, 0.75)}]},
			{"name": "BELLY", "cd": 12.0, "dur": 0.5, "anim": "raise", "fx": [{"t": "buff", "at": 0.2, "dr": 0.7, "dur": 5.0, "color": Color(0.9, 0.88, 0.75)}]},
		],
		"ult": {"name": "SLEEP QUAKE", "dur": 1.4, "anim": "slam", "fx": [{"t": "aoe", "at": 0.5, "radius": 5.5, "dmg": 30.0, "stagger": 120.0, "launch": 6.0, "color": Color(0.9, 0.88, 0.75)}, {"t": "buff", "at": 0.6, "heal": 50.0}]},
	},
	# ---- allies (never in the swap menu) ----
	"knight": {
		"name": "KNIGHT", "el": "karate", "hp": 110.0, "speed": 4.4, "scale": 1.3, "model": "simple", "ally": true,
		"spec": {"col": Color(0.62, 0.62, 0.66), "belly": Color(0.86, 0.66, 0.3), "body": Vector3(0.24, 0.26, 0.22), "head_r": 0.16, "ears": "round", "muzzle": Color(0.82, 0.82, 0.86)},
		"light": L_FAST, "heavy": H_MELEE,
		"abilities": [
			{"name": "SHIELD BASH", "cd": 6.0, "dur": 0.55, "anim": "lunge", "fx": [{"t": "dash", "at": 0.08, "dist": 5.0, "dmg": 14.0, "stagger": 35.0, "launch": 5.0}]},
			{"name": "SWEEP", "cd": 8.0, "dur": 0.6, "anim": "spin", "fx": [{"t": "aoe", "at": 0.1, "radius": 2.2, "dmg": 8.0, "stagger": 12.0, "ticks": 2, "interval": 0.15, "color": Color(0.86, 0.66, 0.3)}]},
		],
		"ult": {"name": "FOR QUINCER", "dur": 0.6, "anim": "raise", "fx": [{"t": "buff", "at": 0.3, "dmg_mult": 1.4, "dur": 6.0, "color": Color(0.86, 0.66, 0.3)}]},
	},
	"sailor": {
		"name": "SAILOR", "el": "karate", "hp": 95.0, "speed": 4.8, "scale": 1.15, "model": "simple", "ally": true,
		"spec": {"col": Color(0.3, 0.55, 0.72), "belly": Color(0.92, 0.96, 1.0), "body": Vector3(0.22, 0.24, 0.2), "head_r": 0.15, "ears": "pointy"},
		"light": L_FAST, "heavy": H_MELEE,
		"abilities": [
			{"name": "OAR SWING", "cd": 6.0, "dur": 0.6, "anim": "spin", "fx": [{"t": "aoe", "at": 0.1, "radius": 2.0, "dmg": 8.0, "stagger": 14.0, "ticks": 2, "interval": 0.15, "color": Color(0.5, 0.85, 1.0)}]},
			{"name": "SPLASH", "cd": 7.0, "dur": 0.55, "anim": "lunge", "fx": [{"t": "dash", "at": 0.08, "dist": 4.5, "dmg": 12.0, "stagger": 30.0, "launch": 4.0}]},
		],
		"ult": {"name": "FOR BALARIA", "dur": 0.6, "anim": "raise", "fx": [{"t": "buff", "at": 0.3, "dmg_mult": 1.4, "dur": 6.0, "color": Color(0.5, 0.85, 1.0)}]},
	},
	"guard": {
		"name": "HOME GUARD", "el": "karate", "hp": 105.0, "speed": 4.6, "scale": 1.2, "model": "simple", "ally": true,
		"spec": {"col": Color(0.95, 0.8, 0.35), "belly": Color(0.25, 0.3, 0.6), "body": Vector3(0.23, 0.25, 0.21), "head_r": 0.16, "ears": "pointy", "muzzle": Color(1.0, 0.92, 0.7)},
		"light": L_FAST, "heavy": H_MELEE,
		"abilities": [
			{"name": "PIKE THRUST", "cd": 6.0, "dur": 0.55, "anim": "lunge", "fx": [{"t": "dash", "at": 0.08, "dist": 4.5, "dmg": 14.0, "stagger": 30.0, "launch": 4.0}]},
			{"name": "RALLY", "cd": 9.0, "dur": 0.5, "anim": "raise", "fx": [{"t": "buff", "at": 0.2, "dmg_mult": 1.3, "dur": 5.0, "color": Color(0.45, 0.55, 1.0)}]},
		],
		"ult": {"name": "FOR GLENWOOD", "dur": 0.6, "anim": "raise", "fx": [{"t": "buff", "at": 0.3, "dmg_mult": 1.4, "dur": 6.0, "color": Color(0.45, 0.55, 1.0)}]},
	},
	# ---- Chapter 1 infiltrators ----
	"edith": {
		"double_jump": true,
		"name": "EDITH", "el": "karate", "hp": 90.0, "speed": 5.6, "scale": 1.25, "model": "simple",
		"spec": {"col": Color(0.42, 0.42, 0.48), "belly": Color(0.92, 0.9, 0.88), "body": Vector3(0.2, 0.24, 0.19), "head_r": 0.15, "ears": "pointy", "tail": "thin"},
		"light": L_FAST, "heavy": H_MELEE,
		"abilities": [
			{"name": "POUNCE", "cd": 5.0, "dur": 0.7, "anim": "leap", "fx": [{"t": "leap", "at": 0.0, "range": 7.0}, {"t": "aoe", "at": 0.4, "radius": 1.8, "dmg": 26.0, "stagger": 45.0, "color": Color(0.8, 0.8, 0.9)}]},
			{"name": "SCRATCH", "cd": 6.0, "dur": 0.6, "anim": "spin", "fx": [{"t": "aoe", "at": 0.1, "radius": 2.2, "dmg": 9.0, "stagger": 14.0, "ticks": 3, "interval": 0.13, "color": PINK}]},
		],
		"ult": {"name": "NINE LIVES", "dur": 0.6, "anim": "raise", "fx": [{"t": "buff", "at": 0.3, "dmg_mult": 1.7, "speed": 1.3, "dr": 0.3, "heal": 30.0, "dur": 7.0, "color": PINK}]},
	},
	"hedwig": {
		"name": "HEDWIG", "el": "dust", "hp": 85.0, "speed": 5.8, "scale": 1.2, "model": "simple",
		"spec": {"col": Color(0.97, 0.96, 0.92), "feet": Color(0.93, 0.87, 0.76), "body": Vector3(0.22, 0.25, 0.2), "head_r": 0.17, "extras": ["owl"]},
		"light": L_FAST, "heavy": H_MELEE,
		"abilities": [
			{"name": "DIVE", "cd": 4.5, "dur": 0.6, "anim": "lunge", "fx": [{"t": "dash", "at": 0.05, "dist": 7.0, "dmg": 18.0, "stagger": 30.0, "launch": 6.0}]},
			{"name": "SCREECH", "cd": 10.0, "dur": 0.5, "anim": "raise", "fx": [{"t": "aoe", "at": 0.2, "radius": 5.0, "dmg": 4.0, "stagger": 25.0, "panic": 3.0, "color": Color(0.95, 0.95, 1.0)}]},
		],
		"ult": {"name": "TALON STORM", "dur": 1.4, "anim": "spin", "fx": [{"t": "aoe", "at": 0.1, "radius": 3.0, "dmg": 10.0, "stagger": 18.0, "ticks": 8, "interval": 0.15, "color": Color(0.95, 0.95, 1.0)}]},
	},
	"rocket": {
		"name": "ROCKET", "el": "gun", "hp": 95.0, "speed": 5.2, "scale": 1.25, "model": "simple",
		"spec": {"col": Color(0.46, 0.43, 0.4), "head": Color(0.52, 0.49, 0.46), "belly": Color(0.86, 0.82, 0.74), "body": Vector3(0.21, 0.25, 0.2), "head_r": 0.16, "ears": "round", "tail": "bushy", "extras": ["mask"]},
		"light": L_FAST,
		"heavy": {"type": "shot", "dmg": 16.0, "stagger": 20.0, "start": 0.15, "active": 0.05, "recover": 0.26, "lunge": 0.0, "range": 13.0, "arm": 1, "knock": 3.0},
		"abilities": [
			{"name": "ZAP TRAP", "cd": 7.0, "dur": 0.5, "anim": "throw", "fx": [{"t": "proj", "at": 0.15, "dmg": 14.0, "stagger": 20.0, "speed": 9.0, "lob": true, "radius": 2.2, "freeze": 1.5, "color": Color(0.5, 0.9, 1.0), "size": 0.12}]},
			{"name": "ROBO ARMS", "cd": 5.0, "dur": 0.6, "anim": "spin", "fx": [{"t": "aoe", "at": 0.1, "radius": 2.4, "dmg": 12.0, "stagger": 18.0, "ticks": 2, "interval": 0.2, "color": Color(0.7, 0.75, 0.8)}]},
		],
		"ult": {"name": "HACKED TURRETS", "dur": 1.6, "anim": "throw", "fx": [{"t": "barrage", "at": 0.1, "count": 10, "interval": 0.13, "dmg": 15.0, "stagger": 18.0, "speed": 30.0, "color": Color(1, 0.9, 0.5), "size": 0.05}]},
	},
	"paddington": {
		"name": "PADDINGTON", "el": "gun", "plain": true, "hp": 120.0, "speed": 4.8, "scale": 1.0, "model": "bruin", "height": 1.0,
		"light": L_HEAVY, "heavy": H_MELEE,
		"abilities": [
			{"name": "MARMALADE", "cd": 4.0, "dur": 0.5, "beat": 0.2, "anim": "throw", "fx": [{"t": "proj", "at": 0.2, "dmg": 12.0, "stagger": 20.0, "speed": 12.0, "radius": 1.8, "freeze": 1.2, "color": Color(1.0, 0.6, 0.15), "size": 0.13}]},
			{"name": "HARD STARE", "desc": "He looks at one soldier until he knows everything about him, and everyone near him loses their nerve.", "cd": 10.0, "dur": 0.9, "beat": 0.3, "anim": "raise", "fx": [{"t": "study", "at": 0.3, "radius": 9.0, "one": true, "n": 3, "secs": 18.0}, {"t": "aoe", "at": 0.35, "radius": 4.5, "dmg": 0.0, "stagger": 35.0, "panic": 4.0, "color": Color(1.0, 0.7, 0.3)}]},
		],
		"ult": {"name": "SANDWICH BREAK", "dur": 0.8, "anim": "raise", "fx": [{"t": "buff", "at": 0.3, "heal": 60.0, "dr": 0.5, "dur": 6.0, "allies": 6.0, "color": Color(1.0, 0.6, 0.15)}]},
	},
	"haneda": {
		"name": "HANEDA", "el": "karate", "hp": 90.0, "speed": 5.4, "scale": 1.3, "model": "simple",
		"spec": {"col": Color(0.97, 0.97, 0.95), "body": Vector3(0.2, 0.24, 0.19), "head_r": 0.16, "ears": "long"},
		"light": L_FAST,
		"heavy": {"type": "shot", "dmg": 18.0, "stagger": 22.0, "start": 0.14, "active": 0.05, "recover": 0.25, "lunge": 0.0, "range": 12.0, "arm": 1, "knock": 2.0},
		"abilities": [
			{"name": "KNIFE FAN", "cd": 4.0, "dur": 0.45, "anim": "throw", "fx": [{"t": "proj", "at": 0.12, "count": 3, "spread": 0.22, "dmg": 13.0, "stagger": 14.0, "speed": 24.0, "color": Color(0.85, 0.9, 1.0), "size": 0.05}]},
			{"name": "SLICE", "cd": 5.0, "dur": 0.5, "anim": "lunge", "fx": [{"t": "dash", "at": 0.05, "dist": 6.0, "dmg": 16.0, "stagger": 24.0}]},
		],
		"ult": {"name": "OMAKASE", "dur": 1.5, "anim": "throw", "fx": [{"t": "barrage", "at": 0.1, "count": 12, "interval": 0.11, "dmg": 14.0, "stagger": 16.0, "speed": 26.0, "color": Color(0.85, 0.9, 1.0), "size": 0.05}]},
	},	# ---- Chapter 4: home in Glenwood ----
	"thor": {
		"name": "THOR", "el": "magic", "hp": 135.0, "speed": 4.7, "scale": 1.45, "model": "simple",
		"spec": {"col": Color(0.86, 0.72, 0.5), "head": Color(0.9, 0.78, 0.6), "belly": Color(0.3, 0.35, 0.5), "body": Vector3(0.25, 0.27, 0.23), "head_r": 0.16, "muzzle": Color(0.98, 0.9, 0.76), "extras": ["cape", "helmet", "hammer"]},
		"light": L_HEAVY, "heavy": H_SLAM,
		"abilities": [
			{"name": "HAMMER THROW", "cd": 4.0, "dur": 0.5, "anim": "throw", "fx": [{"t": "proj", "at": 0.18, "dmg": 26.0, "stagger": 40.0, "speed": 18.0, "radius": 1.8, "launch": 4.0, "color": Color(0.7, 0.85, 1.0), "size": 0.15}]},
			{"name": "THUNDERCLAP", "cd": 8.0, "dur": 0.6, "anim": "slam", "fx": [{"t": "aoe", "at": 0.3, "radius": 3.6, "dmg": 18.0, "stagger": 45.0, "freeze": 1.0, "color": Color(0.7, 0.85, 1.0)}]},
		],
		"ult": {"name": "STORM CALL", "dur": 1.8, "anim": "raise", "fx": [{"t": "aoe", "at": 0.2, "radius": 6.5, "dmg": 16.0, "stagger": 30.0, "ticks": 6, "interval": 0.25, "color": Color(0.7, 0.85, 1.0)}]},
	},
	"littlebright": {
		"name": "LITTLE BRIGHT", "el": "magic", "hp": 95.0, "speed": 5.0, "scale": 1.3, "model": "simple",
		"spec": {"col": Color(1.0, 0.97, 0.9), "body": Vector3(0.21, 0.25, 0.2), "head_r": 0.16, "ears": "pointy", "tail": "bushy", "extras": ["horn", "mane"]},
		"light": L_FAST, "heavy": {"type": "shot", "dmg": 14.0, "stagger": 18.0, "start": 0.2, "active": 0.05, "recover": 0.3, "lunge": 0.0, "range": 12.0, "arm": 2, "knock": 2.0},
		"abilities": [
			{"name": "MEND", "cd": 8.0, "dur": 0.5, "anim": "raise", "fx": [{"t": "buff", "at": 0.2, "heal": 35.0, "allies": 7.0, "color": Color(0.5, 1.0, 0.6)}]},
			{"name": "SPARKLE", "cd": 3.5, "dur": 0.45, "anim": "raise", "fx": [{"t": "proj", "at": 0.15, "count": 3, "spread": 0.2, "dmg": 12.0, "stagger": 14.0, "speed": 20.0, "color": Color(1.0, 0.95, 0.6), "size": 0.08}]},
		],
		"ult": {"name": "BRIGHT DAWN", "dur": 0.8, "anim": "raise", "fx": [{"t": "buff", "at": 0.4, "heal": 70.0, "dr": 0.4, "dur": 6.0, "allies": 9.0, "revive": true, "color": Color(1.0, 0.95, 0.6)}]},
	},
	"sophie": {
		"name": "SOPHIE", "el": "dust", "hp": 100.0, "speed": 5.6, "scale": 1.2, "model": "simple",
		"spec": {"col": Color(0.9, 0.6, 0.3), "belly": Color(0.98, 0.95, 0.9), "body": Vector3(0.23, 0.22, 0.24), "head_r": 0.15, "ears": "pointy", "tail": "puff", "extras": ["medic"]},
		"light": L_FAST, "heavy": H_MELEE,
		"abilities": [
			{"name": "ZOOMIES", "cd": 4.5, "dur": 0.6, "anim": "lunge", "fx": [{"t": "dash", "at": 0.05, "dist": 7.5, "dmg": 14.0, "stagger": 28.0, "launch": 4.0}]},
			{"name": "BANDAGE", "cd": 9.0, "dur": 0.5, "anim": "raise", "fx": [{"t": "buff", "at": 0.2, "heal": 25.0, "allies": 4.0, "color": Color(0.95, 0.35, 0.35)}]},
		],
		"ult": {"name": "FIRST AID", "dur": 0.7, "anim": "raise", "fx": [{"t": "buff", "at": 0.3, "heal": 45.0, "speed": 1.3, "dur": 6.0, "allies": 8.0, "revive": true, "color": Color(0.95, 0.35, 0.35)}]},
	},
	"chockles": {
		"name": "CHOCKLES", "el": "dust", "hp": 190.0, "speed": 3.9, "scale": 1.8, "model": "simple",
		"spec": {"col": Color(0.42, 0.28, 0.17), "head": Color(0.48, 0.32, 0.2), "belly": Color(0.7, 0.55, 0.38), "body": Vector3(0.29, 0.28, 0.26), "head_r": 0.17, "ears": "floppy", "extras": ["moose_antlers"]},
		"light": L_HEAVY, "heavy": H_SLAM,
		"abilities": [
			{"name": "ANTLER CHARGE", "cd": 6.0, "dur": 0.8, "anim": "lunge", "fx": [{"t": "dash", "at": 0.1, "dist": 9.0, "dmg": 24.0, "stagger": 50.0, "launch": 8.0}]},
			{"name": "BIG FISTS", "cd": 5.0, "dur": 0.6, "anim": "slam", "fx": [{"t": "aoe", "at": 0.3, "radius": 2.6, "dmg": 26.0, "stagger": 50.0, "launch": 6.0, "color": Color(0.85, 0.7, 0.5)}]},
		],
		"ult": {"name": "MOOSE QUAKE", "dur": 1.3, "anim": "slam", "fx": [{"t": "aoe", "at": 0.5, "radius": 5.0, "dmg": 45.0, "stagger": 100.0, "launch": 9.0, "color": Color(0.85, 0.7, 0.5)}]},
	},
	# ---- Chapter 5: the Powder Ball ----
	"flopsy": {
		"name": "FLOPSY", "el": "karate", "hp": 90.0, "speed": 5.6, "scale": 1.25, "model": "rabbit", "fur": Color(0.86, 0.8, 0.72), "double_jump": true,
		"light": L_FAST, "heavy": H_MELEE,
		"abilities": [
			{"name": "SKY KICK", "cd": 4.5, "dur": 0.7, "anim": "leap", "fx": [{"t": "leap", "at": 0.0, "range": 8.0}, {"t": "aoe", "at": 0.45, "radius": 2.0, "dmg": 22.0, "stagger": 40.0, "launch": 5.0, "color": PINK}]},
			{"name": "EAR SPIN", "cd": 6.0, "dur": 0.6, "anim": "spin", "fx": [{"t": "aoe", "at": 0.1, "radius": 2.3, "dmg": 8.0, "stagger": 14.0, "ticks": 3, "interval": 0.14, "color": PINK}]},
		],
		"ult": {"name": "MOON HOP", "dur": 1.4, "anim": "leap", "fx": [{"t": "aoe", "at": 0.2, "radius": 3.0, "dmg": 14.0, "stagger": 30.0, "launch": 7.0, "color": PINK}, {"t": "aoe", "at": 1.2, "radius": 3.6, "dmg": 30.0, "stagger": 70.0, "launch": 8.0, "color": Color(1, 0.9, 0.5)}]},
	},	# ---- Chapter 6: the Green Storm ----
	"lasagna": {
		"name": "LASAGNA", "el": "ice", "hp": 100.0, "speed": 5.0, "scale": 1.15, "model": "simple",
		"spec": {"col": Color(0.1, 0.12, 0.2), "belly": Color(0.95, 0.94, 0.9), "feet": Color(0.95, 0.65, 0.2), "beak": Color(0.98, 0.62, 0.18), "body": Vector3(0.22, 0.27, 0.2), "head_r": 0.15, "extras": ["beak", "sweater"], "sweater": Color(0.78, 0.22, 0.2)},
		"light": L_FAST, "heavy": H_MELEE, "slide": true,
		"abilities": [
			{"name": "BELLY SLIDE", "cd": 3.5, "dur": 0.75, "anim": "lunge", "fx": [{"t": "dash", "at": 0.05, "dist": 9.5, "dmg": 16.0, "stagger": 34.0, "launch": 6.0}]},
			{"name": "SPLASH DIVE", "cd": 7.0, "dur": 0.8, "anim": "leap", "fx": [{"t": "leap", "at": 0.0, "range": 7.0}, {"t": "aoe", "at": 0.5, "radius": 2.6, "dmg": 22.0, "stagger": 45.0, "launch": 6.0, "color": Color(0.6, 0.85, 1.0)}]},
		],
		"ult": {"name": "MUDSLIDE", "dur": 1.6, "anim": "lunge", "fx": [{"t": "dash", "at": 0.05, "dist": 12.0, "dmg": 26.0, "stagger": 60.0, "launch": 8.0}, {"t": "dash", "at": 0.8, "dist": 12.0, "dmg": 26.0, "stagger": 60.0, "launch": 8.0}]},
	},
	# ---- Chapter 7: Into Orlov Forest ----
	"fizz": {
		"name": "FIZZ", "el": "magic", "hp": 100.0, "speed": 5.0, "scale": 1.2, "model": "simple", "double_jump": true,
		"spec": {"col": Color(0.42, 0.55, 0.3), "head": Color(0.46, 0.6, 0.32), "belly": Color(0.86, 0.84, 0.6), "feet": Color(0.42, 0.55, 0.3), "body": Vector3(0.22, 0.22, 0.21), "head_r": 0.16, "ears": "round", "extras": ["xmas_tree"]},
		"light": L_FAST, "heavy": H_MELEE,
		"abilities": [
			{"name": "TINSEL WHIP", "cd": 4.0, "dur": 0.5, "anim": "spin", "fx": [{"t": "aoe", "at": 0.15, "radius": 2.4, "dmg": 12.0, "stagger": 22.0, "ticks": 2, "interval": 0.12, "color": Color(0.95, 0.85, 0.4)}]},
			{"name": "BAUBLE BOMB", "cd": 5.0, "dur": 0.45, "anim": "raise", "fx": [{"t": "proj", "at": 0.15, "dmg": 20.0, "stagger": 30.0, "speed": 16.0, "radius": 2.0, "color": Color(0.95, 0.25, 0.2), "size": 0.12}]},
		],
		"ult": {"name": "STAR TOPPER", "dur": 1.1, "anim": "raise", "fx": [{"t": "aoe", "at": 0.5, "radius": 5.0, "dmg": 36.0, "stagger": 70.0, "launch": 6.0, "color": Color(1.0, 0.9, 0.4)}]},
	},
	# Dragon on foot: under Orlov's leaves there's no room to fly
	"dragon": {
		"name": "DRAGON", "el": "fire", "hp": 150.0, "speed": 4.8, "scale": 1.5, "model": "simple",
		"spec": DRAGON_LOOK,
		"light": L_FAST, "heavy": H_MELEE,
		"abilities": [
			{"name": "FIRE BREATH", "cd": 3.5, "dur": 0.6, "anim": "raise", "fx": [{"t": "proj", "at": 0.1, "dmg": 18.0, "stagger": 24.0, "speed": 14.0, "radius": 2.2, "color": Color(1.0, 0.5, 0.15), "size": 0.2}, {"t": "proj", "at": 0.3, "dmg": 18.0, "stagger": 24.0, "speed": 14.0, "radius": 2.2, "color": Color(1.0, 0.5, 0.15), "size": 0.2}]},
			{"name": "WING BUFFET", "cd": 6.0, "dur": 0.6, "anim": "slam", "fx": [{"t": "aoe", "at": 0.3, "radius": 3.0, "dmg": 16.0, "stagger": 40.0, "launch": 7.0, "color": Color(0.9, 0.8, 0.5)}]},
		],
		"ult": {"name": "INFERNO", "dur": 1.2, "anim": "slam", "fx": [{"t": "aoe", "at": 0.5, "radius": 5.0, "dmg": 48.0, "stagger": 80.0, "launch": 7.0, "color": Color(1.0, 0.45, 0.1)}]},
	},
	# the night watch (Chapter 7): Gabriel and Hannah's shift lists
	"pretzy": {
		"name": "PRETZY", "el": "dust", "hp": 105.0, "speed": 4.9, "scale": 1.15, "model": "simple",
		"spec": {"col": Color(0.5, 0.36, 0.24), "belly": Color(0.75, 0.62, 0.46), "feet": Color(0.22, 0.2, 0.2), "body": Vector3(0.24, 0.22, 0.24), "head_r": 0.15, "ears": "round", "extras": ["bill"]},
		"light": L_FAST, "heavy": H_MELEE,
		"abilities": [
			{"name": "TAIL SLAP", "cd": 4.0, "dur": 0.5, "anim": "spin", "fx": [{"t": "aoe", "at": 0.2, "radius": 2.2, "dmg": 16.0, "stagger": 30.0, "launch": 4.0, "color": Color(0.7, 0.55, 0.4)}]},
			{"name": "WARM WELCOME", "cd": 10.0, "dur": 0.5, "anim": "raise", "fx": [{"t": "buff", "at": 0.2, "dr": 0.4, "dur": 6.0, "allies": 6.0, "color": Color(1.0, 0.8, 0.5)}]},
		],
		"ult": {"name": "RIVER RUSH", "dur": 1.2, "anim": "lunge", "fx": [{"t": "dash", "at": 0.05, "dist": 11.0, "dmg": 30.0, "stagger": 60.0, "launch": 7.0}]},
	},
	"timmy": {
		"name": "TIMMY", "el": "dust", "hp": 140.0, "speed": 4.2, "scale": 1.2, "model": "simple",
		"spec": {"col": Color(0.55, 0.62, 0.4), "belly": Color(0.85, 0.82, 0.62), "body": Vector3(0.26, 0.2, 0.26), "head_r": 0.14, "ears": "round", "extras": ["shell"], "shell": Color(0.34, 0.4, 0.22)},
		"light": L_HEAVY, "heavy": H_SLAM,
		"abilities": [
			{"name": "TOP SPIN", "cd": 4.5, "dur": 1.0, "anim": "spin", "fx": [{"t": "aoe", "at": 0.1, "radius": 2.4, "dmg": 9.0, "stagger": 16.0, "ticks": 5, "interval": 0.16, "color": Color(0.7, 0.8, 0.5)}]},
			{"name": "SHELL UP", "cd": 9.0, "dur": 0.5, "anim": "raise", "fx": [{"t": "buff", "at": 0.2, "dr": 0.6, "dur": 5.0, "color": Color(0.6, 0.75, 0.45)}]},
		],
		"ult": {"name": "GRUMPY TORNADO", "dur": 1.8, "anim": "spin", "fx": [{"t": "aoe", "at": 0.1, "radius": 3.6, "dmg": 12.0, "stagger": 26.0, "launch": 5.0, "ticks": 8, "interval": 0.2, "color": Color(0.7, 0.8, 0.5)}]},
	},
	"boubou": {
		"name": "BOUBOU", "el": "karate", "hp": 90.0, "speed": 5.4, "scale": 1.2, "model": "simple",
		"spec": {"col": Color(0.97, 0.96, 0.93), "body": Vector3(0.21, 0.24, 0.2), "head_r": 0.16, "ears": "long", "extras": ["stripe"]},
		"light": L_FAST, "heavy": H_MELEE,
		"abilities": [
			{"name": "RAINBOW KICK", "cd": 4.0, "dur": 0.6, "anim": "lunge", "fx": [{"t": "dash", "at": 0.05, "dist": 5.0, "dmg": 16.0, "stagger": 30.0, "launch": 5.0}]},
			{"name": "EAR SPIN", "cd": 6.0, "dur": 0.6, "anim": "spin", "fx": [{"t": "aoe", "at": 0.1, "radius": 2.2, "dmg": 8.0, "stagger": 14.0, "ticks": 3, "interval": 0.14, "color": PINK}]},
		],
		"ult": {"name": "RAINBOW HOP", "dur": 1.3, "anim": "leap", "fx": [{"t": "leap", "at": 0.0, "range": 7.0}, {"t": "aoe", "at": 0.6, "radius": 3.4, "dmg": 30.0, "stagger": 60.0, "launch": 7.0, "color": Color(1, 0.8, 0.4)}]},
	},
	"doudou": {
		"name": "DOUDOU", "el": "karate", "hp": 90.0, "speed": 5.6, "scale": 1.25, "model": "rabbit", "fur": Color(0.78, 0.66, 0.56), "double_jump": true,
		"light": L_FAST, "heavy": H_MELEE,
		"abilities": [
			{"name": "SKY KICK", "cd": 4.5, "dur": 0.7, "anim": "leap", "fx": [{"t": "leap", "at": 0.0, "range": 8.0}, {"t": "aoe", "at": 0.45, "radius": 2.0, "dmg": 22.0, "stagger": 40.0, "launch": 5.0, "color": PINK}]},
			{"name": "EAR SPIN", "cd": 6.0, "dur": 0.6, "anim": "spin", "fx": [{"t": "aoe", "at": 0.1, "radius": 2.3, "dmg": 8.0, "stagger": 14.0, "ticks": 3, "interval": 0.14, "color": PINK}]},
		],
		"ult": {"name": "MOON HOP", "dur": 1.4, "anim": "leap", "fx": [{"t": "aoe", "at": 0.2, "radius": 3.0, "dmg": 14.0, "stagger": 30.0, "launch": 7.0, "color": PINK}, {"t": "aoe", "at": 1.2, "radius": 3.6, "dmg": 30.0, "stagger": 70.0, "launch": 8.0, "color": Color(1, 0.9, 0.5)}]},
	},
	"melon": {
		"name": "MELON", "el": "dust", "hp": 125.0, "speed": 4.8, "scale": 1.15, "model": "simple",
		"spec": {"col": Color(0.45, 0.33, 0.24), "head": Color(0.86, 0.74, 0.6), "belly": Color(0.9, 0.8, 0.66), "feet": Color(0.86, 0.74, 0.6), "body": Vector3(0.26, 0.24, 0.24), "head_r": 0.15, "ears": "round", "extras": ["spines"]},
		"light": L_HEAVY, "heavy": H_SLAM, "roll": true,
		"abilities": [
			{"name": "ROLL OUT", "cd": 4.0, "dur": 0.9, "anim": "spin", "fx": [{"t": "dash", "at": 0.05, "dist": 10.0, "dmg": 18.0, "stagger": 40.0, "launch": 7.0}]},
			{"name": "PRICKLE GUARD", "cd": 9.0, "dur": 0.6, "anim": "raise", "fx": [{"t": "buff", "at": 0.2, "dr": 0.5, "dur": 6.0, "color": Color(0.9, 0.75, 0.5)}, {"t": "aoe", "at": 0.25, "radius": 2.2, "dmg": 10.0, "stagger": 30.0, "launch": 5.0, "color": Color(0.9, 0.75, 0.5)}]},
		],
		"ult": {"name": "BOWLING BALL", "dur": 1.8, "anim": "spin", "fx": [{"t": "dash", "at": 0.05, "dist": 14.0, "dmg": 30.0, "stagger": 80.0, "launch": 10.0}, {"t": "aoe", "at": 1.0, "radius": 3.4, "dmg": 20.0, "stagger": 50.0, "launch": 7.0, "color": Color(0.9, 0.75, 0.5)}]},
	},


}

var kit_id := "ellen"
var kit: Dictionary
var controlled := false
var main  # untyped: reads the squad list and the controlled toy
var camera_rig  # untyped: reads the camera script's yaw

var max_hp := 100.0
var hp := 100.0
var speed := 5.0
var state := S.FREE
var state_t := 0.0
var attack: Dictionary = {}
var combo_step := 0
var attack_hit := false
var queued := ""
var queued_t := 0.0
var move_input := Vector2.ZERO  # set by the touch joystick
var touch_block := false
var block_time := 99.0
var invuln := 0.0
var combo := 0
var combo_timer := 0.0
var energy := 100.0  # burnt by moves that stay on (Dragon's claws); comes back when they're off
var energy_rest := 0.0
var channels := {}  # the ones that are on: id -> {fx, slot, t, tick, quiet}
var flame_lit := false  # fire is coming out this very frame (not while he rolls)
var smoking := 0.0  # seconds until Dragon's fire is back: his nostrils smoke till then
var rig_anim = null  # a toy with a body of its own (drake.gd) poses itself
var dodge_dir := Vector3.ZERO
var tally := {}  # what became of the hits that came at us: dodged, perfect, block, parry, hit (lessons read it)
var face_yaw := 0.0
var finisher_target: Node3D = null
var finisher_victim = null
var finisher_done := false
var revive_progress := 0.0
var ai_cd := 0.0
var ai_dir := Vector3.ZERO
var ai_target = null  # the enemy this squadmate is working on
var duel_target = null  # fair fights: the one enemy this squadmate keeps busy
var ai_ability_cd := 2.0
var ai_slot := Vector3.ZERO
var ai_slot_t := 0.0
var ai_moving := false
var ai_sneak_t := 0.0
var ai_sneak_dir := Vector3.ZERO
var ai_sneak_mode := 0  # 0 free, 1 steering round a cone, 2 waiting, 3 leaving a cone
var ai_post = null  # Vector3 or null: in a brawl, where this toy holds when nobody's near
var ally := false  # a friendly soldier (Quincer knight): fights like a squadmate, never played

var ult := 0.0  # 0..100
var cooldowns := [0.0, 0.0]
var ability: Dictionary = {}
var ability_done: Array = []
var bag_i := [0, 0]  # which move comes out of each ability slot's bag next (gadgets.gd)
var weapon_i := 0
var ult_i := 0  # which ultimate is on O (gadgets.gd LOADOUTS "o")  # which of this toy's weapons is in its hands (gadgets.gd WEAPONS)
var dash_dir := Vector3.ZERO
var dash_speed := 0.0
var dash_t := 0.0
var dash_fx: Dictionary = {}
var dash_hit: Array = []
var leap_target := Vector3.ZERO
var buff_t := 0.0
var buff_dmg := 1.0
var might := 1.0  # free roam: toy level (stash.gd); 1 in every story chapter
var buff_dr := 0.0
var buff_speed := 1.0
var touch_heavy := false
var touch_light := false
var rounds := 12  # left in a weapon that has to be loaded (gadgets.gd WEAPONS "mag")
var since_shot := 0.0
var dive := -1.0  # which way a sideways move goes: -1 his left, 1 his right
var hauled := 0.0  # seconds left of being pulled along his own harpoon line
var stream_t := 0.0  # how long the constant stream has been running
var wet_t := 0.0
var pal  # the Waddle from the squad that this Sheepy is holding, if there is one
var carried_by  # ... and the Sheepy holding this Waddle
var charge := 0.0
var charged := false
var aura: OmniLight3D
var word_cd := 0.0
var disguised := false  # Snowy in a lab coat: scientists ignore him, guards only notice up close
var disguise_ok := false  # set by the mission while he's on the lab floor
var disguise_break := 0.0  # attacking blows the disguise for a few seconds
var coat: Node3D
var takedown := false
# Chapter 5 parkour (off unless a level turns it on): JUMP, vaulting, wall-runs on tapestries
# (group "runwall"), bounces off awnings and drums (group "bouncer")
var parkour := false
var flow := 0.0  # parkour: builds up while you keep running, and makes you faster (0..1)
var zip_a := Vector3.ZERO  # riding a zip line from zip_a to zip_b
var zip_b := Vector3.ZERO
var zip_u := -1.0  # how far along (0..1), -1 when not on one
var zip_cd := 0.0
var jumps_left := 0
var air_t := 0.0
var mantle_t := 0.0
var mantle_len := 0.3
var mantle_a := Vector3.ZERO
var mantle_b := Vector3.ZERO
var wallrun_t := 0.0
var wall_n := Vector3.ZERO
var wall_along := Vector3.ZERO  # which way along the wall the run goes
var wallrun_cd := 0.0
var wallrun_said := -1.0  # the WALL-RUN label shows once per leap
var edge_d := 0.0  # an auto-jump's gap: the jump carries you across it whatever your speed
var pace := 1.0
var last_dir := Vector3.ZERO  # the stick, in the world, this frame (attacks aim with it)  # a level's walking pace (Chapter 5 slows everyone down indoors)
const FLOW_BOOST := 0.3  # top speed from flow: +30% (was +75%, far too fast to take anything in)
const WALLRUN_TIME := 2.0
var down_t := 0.0  # how long this toy has been knocked out (Rekindle)
var spark := false  # Rekindle: a little star waiting for Little Bright's beacon

var model: Node3D
var pivot: Node3D
var body: Node3D
var hip := 0.3
var arms: Array
var ears: Array
var anim_t := 0.0
var tag: Label3D


func setup(id: String, m) -> void:
	kit_id = id
	main = m


func _ready() -> void:
	kit = KITS[kit_id]
	if Gadgets.has_bag(kit_id):
		kit = kit.duplicate(true)  # our own copy: the gear wheel swaps what's on each key
		for i in 2:
			var b := bag_moves(i)
			if not b.is_empty():
				kit["abilities"][i] = b[0]
		var us := ult_moves()
		if not us.is_empty():
			kit["ult"] = us[0]
	max_hp = kit["hp"]
	hp = max_hp
	speed = kit["speed"]
	add_to_group("toys")
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.32
	cap.height = 1.0
	col.shape = cap
	col.position.y = 0.5
	add_child(col)
	# toys are on their own layer (3): they walk through each other, so a crowd of squadmates
	# never boxes the player in, but still bump into the world (1) and enemies (2)
	collision_layer = 4
	collision_mask = 3 | CrowdBodies.LAYER  # the world, enemies, and passers-by
	# stairs: stay stuck to the steps running down (the default 0.1 m snap launched toys off each
	# flight in little hops) and keep full speed going up
	floor_snap_length = 0.45
	floor_constant_speed = true
	# squadmates pass through each other, so the pack can never wall the player in
	for t in get_tree().get_nodes_in_group("toys"):
		if t != self:
			add_collision_exception_with(t)
			t.add_collision_exception_with(self)
	match kit["model"]:
		"teddy":
			model = Plush.make_teddy()
		"sheep":
			model = Plush.make_sheep()
		"simple":
			model = Plush.make_simple(kit["spec"])
		"lambkin":
			model = preload("res://scripts/lambkin.gd").build()
		"bruin":
			model = preload("res://scripts/bruin.gd").build()
		"pip":
			model = preload("res://scripts/pip.gd").build()
		"reindeer":
			model = preload("res://scripts/reindeer.gd").build()
		"snorlax":
			model = preload("res://scripts/snorlax.gd").build()
		"scan":
			model = ToyModel.make_scanned(kit["scan"], kit["height"], kit.get("scan_yaw", 0.0), kit.get("props", []), kit.get("fabric", "fleece"))
		_:
			model = Plush.make_rabbit(kit.get("fur", Color(0.74, 0.62, 0.48)))
	model.scale = Vector3.ONE * kit["scale"]
	if FX.lite and not kit["model"] in ["lambkin", "bruin", "pip", "reindeer", "snorlax", "scan"]:
		Plush.weld(model)
	add_child(model)
	pivot = model.get_meta("pivot")
	body = model.get_meta("body")
	hip = model.get_meta("hip")
	arms = model.get_meta("arms")
	ears = model.get_meta("ears", [])
	rig_anim = model.get_meta("rig_anim") if model.has_meta("rig_anim") else null
	if not Gadgets.weapons(kit_id).is_empty():
		equip_weapon(0)

	Plush.add_ground_shadow(self, 0.45)
	aura = OmniLight3D.new()
	aura.omni_range = 2.5
	aura.light_energy = 0.0
	aura.position.y = 0.8
	aura.visible = false
	add_child(aura)

	tag = Label3D.new()
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.no_depth_test = true
	tag.font_size = 44
	tag.outline_size = 10
	tag.outline_modulate = Color(0.05, 0.03, 0.1)
	tag.pixel_size = 0.004
	tag.position.y = 1.6
	tag.visible = false
	add_child(tag)


func display_name() -> String:
	return kit["name"]


# ---------- input ----------

func press(action: String) -> void:
	# a move that's on goes off at once, whatever he's in the middle of
	if controlled and action in ["ability_1", "ability_2"]:
		var id := channel_id(0 if action == "ability_1" else 1)
		if channels.has(id):
			stop_channel(id)
			return
	queued = action
	queued_t = 0.35


func set_touch_heavy(on: bool) -> void:
	touch_heavy = on


func set_touch_light(on: bool) -> void:
	touch_light = on


func light_held() -> bool:
	return controlled and (Input.is_action_pressed("light") or touch_light)


func heavy_held() -> bool:
	if controlled:
		return Input.is_action_pressed("heavy") or touch_heavy
	return false


func set_touch_block(on: bool) -> void:
	if on and not touch_block:
		block_time = 0.0
	touch_block = on


func _unhandled_input(event: InputEvent) -> void:
	if not controlled:
		return
	for a in ["light", "heavy", "dodge", "finisher", "ability_1", "ability_2", "ultimate"]:
		if event.is_action_pressed(a):
			press(a)
	if event.is_action_pressed("block"):
		block_time = 0.0
	if parkour and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_Q:
		press("jump")


func is_blocking() -> bool:
	if state != S.FREE:
		return false
	if controlled:
		return Input.is_action_pressed("block") or touch_block
	return false


func is_down() -> bool:
	return state == S.KO


func _input_dir() -> Vector3:
	if not controlled:
		return ai_dir
	var v := Input.get_vector("move_left", "move_right", "move_forward", "move_back") + move_input
	if v.length() > 1.0:
		v = v.normalized()
	if v.length() < 0.05:
		return Vector3.ZERO
	var yaw: float = camera_rig.yaw if camera_rig else 0.0
	return Vector3(v.x, 0, v.y).rotated(Vector3.UP, yaw)


# ---------- main loop ----------

func _physics_process(delta: float) -> void:
	# an unlit aura still costs a light pass on phones, so hide it while it's off
	aura.visible = aura.light_energy > 0.01
	state_t += delta
	block_time += delta
	invuln = maxf(invuln - delta, 0.0)
	word_cd -= delta
	if carried_by != null:
		_carried()
		return
	since_shot += delta
	if since_shot > 4.0 and rounds < _mag():
		rounds = _mag()  # nobody's looking: he tops them up as he walks
	if kit_id == "waddle" or has_pal():
		Larder.tick(self, delta)
	hauled = maxf(hauled - delta, 0.0)
	for i in cooldowns.size():
		cooldowns[i] = maxf(cooldowns[i] - delta, 0.0)
	if main.infinite_ult:
		ult = 100.0
	if buff_t > 0.0:
		buff_t -= delta
		if buff_t <= 0.0:
			buff_dmg = 1.0
			buff_dr = 0.0
			buff_speed = 1.0
			aura.light_energy = 0.0
	if queued_t > 0.0:
		queued_t -= delta
		if queued_t <= 0.0:
			queued = ""
	if combo_timer > 0.0:
		combo_timer -= delta
		if combo_timer <= 0.0 and combo > 0:
			combo = 0
			combo_changed.emit(0)
	if not controlled and state != S.KO:
		_ai(delta)

	var dir := _input_dir()
	last_dir = dir
	match state:
		S.FREE:
			_state_free(delta, dir)
		S.ATTACK:
			_state_attack(delta, dir)
		S.DODGE:
			_state_dodge()
		S.HIT:
			_damp(delta, 8.0)
			if state_t >= 0.3:
				state = S.FREE
		S.FINISHER:
			_state_finisher(delta)
		S.KO:
			_damp(delta, 10.0)
			_state_down(delta)
		S.ABILITY:
			_state_ability(delta)

	if smoking > 0.0:
		smoking -= delta
		if smoking <= 0.0 and rig_anim:
			rig_anim.set_smoke(false)
	if energy < 100.0 or not channels.is_empty():
		_channels_tick(delta)
	var own_y := parkour and _parkour(delta, dir)
	if not own_y:
		if is_on_floor():
			velocity.y = -0.5
		else:
			velocity.y -= GRAVITY * delta
	if mantle_t <= 0.0:
		move_and_slide()
	finisher_target = _find_finisher_target()
	_update_disguise(delta)
	_animate(delta)


func _damp(delta: float, rate: float) -> void:
	var k := 1.0 - exp(-rate * delta)
	velocity.x = lerpf(velocity.x, 0.0, k)
	velocity.z = lerpf(velocity.z, 0.0, k)


func _state_free(delta: float, dir: Vector3) -> void:
	var spd: float = speed * pace * buff_speed * _channel_pace() * (0.4 if is_blocking() else 1.0) * (1.0 + FLOW_BOOST * flow)
	var k := 1.0 - exp(-12.0 * delta)
	velocity.x = lerpf(velocity.x, dir.x * spd, k)
	velocity.z = lerpf(velocity.z, dir.z * spd, k)
	if controlled and camera_rig and not is_blocking():
		face_yaw = camera_rig.yaw  # over-the-shoulder: face where the camera looks
	elif dir != Vector3.ZERO and not is_blocking():
		face_yaw = _yaw_of(dir)
	elif is_blocking():
		var t := _nearest_enemy(5.0)
		if t:
			face_yaw = _yaw_to(t.global_position)
	match queued:
		"light":
			# sneaking up on an unaware guard: the attack button does the silent takedown
			if controlled and finisher_target and not finisher_target.is_staggered():
				_start_finisher()
				return
			combo_step = 0
			# attacking while running turns the opener into a longer dash strike
			var running := Vector2(velocity.x, velocity.z).length() > speed * pace * 0.7
			_start_attack(kit["light"][0], running)
		"heavy":
			_start_attack(kit["heavy"])
		"dodge":
			_start_dodge(dir)
		"finisher":
			if finisher_target and finisher_target.is_staggered():  # takedowns are on the attack button
				_start_finisher()
		"ability_1":
			_try_ability(0)
		"ability_2":
			_try_ability(1)
		"ultimate":
			if ult >= 100.0:
				ult = 0.0
				_start_ability(kit["ult"])
				if controlled:
					FX.big_moment(FX.el_color(_el(kit["ult"]["fx"][0])))
				FX.number(global_position + Vector3(0, 1.9, 0), kit["ult"]["name"] + "!", Color(1.0, 0.85, 0.3), true)
				if not controlled:  # squadmates take turns with their ultimates
					var us := ult_moves()
					if us.size() > 1:
						equip_ult((ult_i + 1) % us.size())


# ---------- squad AI ----------

func _ai(delta: float) -> void:
	ai_cd -= delta
	ai_ability_cd -= delta
	ai_dir = Vector3.ZERO
	var leader = main.controlled_toy()
	ai_target = null
	# 1. help a downed teammate if nobody is right on top of us
	var downed = _nearest_downed_ally(9.0)
	var threat := _nearest_enemy(2.0)
	if downed and not threat:
		var to: Vector3 = downed.global_position - global_position
		to.y = 0.0
		if to.length() > 0.9:
			ai_dir = to.normalized()
		_ai_sneak(delta)
		return
	# a team you're not playing right now stays where it is (hiding), only fighting back up close
	if not ally and main.get("mission") != null and not main.toys.has(self):
		var near = _nearest_enemy(3.0)
		if near:
			ai_target = near
			_ai_fight(near, leader)
		return
	# fair fights: until the player has beaten their share, each squadmate keeps one enemy busy
	if not controlled and main.has_method("duel_held") and main.duel_held():
		var mine = _duel_pick(leader)
		if mine:
			ai_target = mine
			mine.duel_by = self
			_ai_fight(mine, leader)
			return
		_ai_follow(delta, leader)
		_ai_sneak(delta)
		return
	duel_target = null
	# in a big fight (the mission says so) everyone takes on their own opponent
	if _brawl():
		var mine = _ai_pick_own_target()
		if mine:
			ai_target = mine
			_ai_fight(mine, leader)
			return
		if ai_post != null:
			var tp: Vector3 = ai_post - global_position
			tp.y = 0.0
			if tp.length() > 1.0:
				ai_dir = tp.normalized()
			return
	# 2. back up the player: fight what's near them (never a guard who hasn't seen anyone)
	var target = _ai_pick_target(leader)  # untyped: calls is_winding_up()
	if target:
		ai_target = target
		_ai_fight(target, leader)
		return
	# 3. otherwise keep our own spot beside the toy the player is controlling
	_ai_follow(delta, leader)
	_ai_sneak(delta)


## Fair fights: stick with our own opponent; otherwise take the nearest one nobody has,
## never the one the player is on, and always leave the player enough to beat.
func _duel_pick(leader):
	if duel_target != null and is_instance_valid(duel_target) and duel_target.is_alive() and main.in_fight(duel_target):
		return duel_target
	duel_target = null
	var need: int = main.fight_quota - main.fight_kills
	var free: Array = []
	for e in _enemies():
		if not e.is_alive() or e.unaware or e.kind == "scientist" or not e.is_visible_in_tree() or not main.in_fight(e):
			continue
		var taken := false
		for t in _toys():
			if t != self and t.get("duel_target") == e:
				taken = true
				break
		if not taken:
			free.append(e)
	if free.size() <= need:
		return null  # these are the player's
	var theirs = null
	if leader != null and leader != self:
		var near_d := 3.0
		for e in free:
			var dl: float = (e.global_position - leader.global_position).length()
			if dl < near_d:
				near_d = dl
				theirs = e
	var best = null
	var best_d := 30.0
	for e in free:
		if e == theirs:
			continue
		var d: float = (e.global_position - global_position).length()
		if d < best_d:
			best_d = d
			best = e
	duel_target = best
	return best


## Squadmates stand in a loose fan beside and a little behind the player, each in
## their own spot, facing the way the player faces, so they never box them in.
func _ai_follow(delta: float, leader) -> void:
	if leader == null or leader == self:
		return
	ai_slot_t -= delta
	if ai_slot_t <= 0.0:
		ai_slot_t = 0.2
		ai_slot = _ai_slot_pos(leader)
	var to: Vector3 = ai_slot - global_position
	to.y = 0.0
	var d := to.length()
	var lead_v := Vector2(leader.velocity.x, leader.velocity.z).length()
	# hysteresis: set off when the spot is properly away, settle when close
	if d > 0.7 or (ai_moving and d > 0.25):
		ai_moving = true
		var pace := clampf(d / 1.4, 0.35, 1.0)
		if d > 4.0 or lead_v > 1.0:
			pace = 1.0
		ai_dir = to / d * pace
	else:
		ai_moving = false
		if lead_v < 0.5:
			face_yaw = lerp_angle(face_yaw, leader.face_yaw, 1.0 - exp(-4.0 * delta))


func _ai_slot_pos(leader) -> Vector3:
	var k := 0
	for t in main.toys:
		if t == self:
			break
		if t != leader and not t.is_down():
			k += 1
	var fwd: Vector3 = leader._forward()
	var right := Vector3(-fwd.z, 0.0, fwd.x)
	var side := -1.0 if k % 2 == 0 else 1.0
	var row := k / 2
	var tight: bool = main.get("mission") != null
	var out := (1.1 if tight else 1.4) + row * 0.9
	var back := 0.5 + row * 0.9
	var goal: Vector3 = leader.global_position + right * side * out - fwd * back
	# don't pick a spot inside a wall: stop short of it
	var from: Vector3 = leader.global_position + Vector3(0, 0.5, 0)
	var q := PhysicsRayQueryParameters3D.create(from, goal + Vector3(0, 0.5, 0), 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty():
		var p: Vector3 = hit["position"]
		var back_off: Vector3 = (from - p).normalized() * 0.45
		goal = Vector3(p.x + back_off.x, leader.global_position.y, p.z + back_off.z)
	return goal


## Big fights: the mission sets brawl, and squadmates spread out and fight on their own.
func _brawl() -> bool:
	var m = main.get("mission")
	if m == null or m.get("brawl") != true:
		return false
	# only the team you're playing (and the knights) brawl; the others stay hidden where they are
	return ally or main.toys.has(self)


## In a brawl: the nearest enemy that nobody else is already fighting, anywhere in the area.
## Someone already on it counts as a few metres further away, so the squad fans out.
func _ai_pick_own_target():
	var best = null
	var best_score := 30.0
	for e in _enemies():
		if not e.is_alive() or e.unaware or e.kind == "scientist" or not e.is_visible_in_tree():
			continue
		var d: float = (e.global_position - global_position).length()
		if d > 28.0:
			continue
		var claimed := 0
		for t in _toys():
			if t == self or t.is_down():
				continue
			if t.ai_target == e or (t.controlled and (t.global_position - e.global_position).length() < 3.0):
				claimed += 1
		var score := d + claimed * 7.0
		if e == ai_target:
			score -= 2.0  # stick with who we're fighting
		if score < best_score:
			best_score = score
			best = e
	return best


## The enemy nearest the player (so we stay with them), within reach of us.
func _ai_pick_target(leader):
	var anchor: Vector3 = leader.global_position if leader and leader != self else global_position
	var best = null
	var best_d := 11.0
	for e in _enemies():
		if not e.is_alive() or e.unaware or e.kind == "scientist":
			continue
		var mine: float = (e.global_position - global_position).length()
		if mine > 10.0:
			continue
		var d: float = (e.global_position - anchor).length()
		if d < best_d:
			best_d = d
			best = e
	return best


## Support, not a show: one squadmate at a time works on an enemy while any other
## waits a step back, attacks are paced, abilities are rare, ultimates are saved
## for a crowd or a player in trouble.
func _ai_fight(target, leader) -> void:
	# a boss (meta "boss_ring") is the player's fight: squadmates keep outside his ring, and
	# only step in when his guard is broken
	for b in get_tree().get_nodes_in_group("boss_ring"):
		if not b.is_alive() or b.is_staggered():
			continue
		var off: Vector3 = global_position - b.global_position
		off.y = 0.0
		var ring: float = b.get_meta("boss_ring", 6.0)
		if off.length() < ring:
			ai_dir = off.normalized() if off.length() > 0.1 else Vector3.RIGHT
			return
		if target == b:
			face_yaw = _yaw_of(-off)
			return  # watch from the ring
	var to2: Vector3 = target.global_position - global_position
	to2.y = 0.0
	var d := to2.length()
	var reach: float = kit["light"][0]["range"]
	var shooter: bool = kit["heavy"].get("type", "") == "shot" or kit["heavy"].has("wave")
	# facing a shield head on? (light hits bounce off it)
	var shielded: bool = target.kind == "shield" and d > 0.01 and target._forward().dot(-to2 / d) > 0.3
	# is another squadmate already closer in on this one?
	var second := false
	var brawl := _brawl()
	for t in ([] if brawl else _toys()):
		if t == self or t.controlled or t.is_down() or t.ai_target != target:
			continue
		if (t.global_position - target.global_position).length() < d - 0.1:
			second = true
			break
	if ai_cd <= 0.0 and state == S.FREE and d < 7.0:
		var crowd := 0
		for e in _enemies():
			if e.is_alive() and not e.unaware and (e.global_position - global_position).length() < 5.0:
				crowd += 1
		var in_trouble: bool = leader != null and leader != self and leader.hp < leader.max_hp * 0.35
		if ult >= 100.0 and (crowd >= 3 or in_trouble):
			face_yaw = _yaw_of(to2)
			press("ultimate")
			ai_cd = 1.5
			ai_ability_cd = 8.0
			return
		if ai_ability_cd <= 0.0:
			for i in 2:
				if ability_ready(i) and randf() < (0.5 if brawl else 0.25):
					face_yaw = _yaw_of(to2)
					press("ability_%d" % (i + 1))
					ai_cd = 1.0
					ai_ability_cd = randf_range(3.5, 6.0) if brawl else randf_range(7.0, 11.0)
					return
			ai_ability_cd = randf_range(1.5, 3.0)  # not this time: think again shortly
	if shooter and d > 3.0 and d < 11.0 and ai_cd <= 0.0 and randf() < 0.3:
		face_yaw = _yaw_of(to2)
		press("heavy")
		ai_cd = randf_range(1.4, 2.2)
	elif second:
		# hang back a step to the side and wait our turn
		var hold := 2.8
		if d > hold + 0.5:
			ai_dir = to2 / d * 0.7
		elif d < hold - 0.6:
			ai_dir = -to2 / d * 0.6
		else:
			face_yaw = _yaw_of(to2)
		if target.is_winding_up() and d < 2.2 and ai_cd <= 0.0 and state == S.FREE:
			press("dodge")
			ai_cd = 0.8
	elif d > reach * 0.85:
		ai_dir = to2 / d
		if shielded and d < 3.0:  # come at a shield from the side it isn't on
			ai_dir = ai_dir.rotated(Vector3.UP, 0.9 if get_index() % 2 == 0 else -0.9)
	elif ai_cd <= 0.0 and state == S.FREE:
		if finisher_target and not main.duel_held():
			press("finisher")
		elif target.is_winding_up() and randf() < 0.4:
			press("dodge")
		else:
			press("heavy" if randf() < (0.6 if shielded else (0.3 if brawl else 0.15)) else "light")
		ai_cd = randf_range(0.35, 0.7) if brawl else randf_range(0.55, 1.0)
	elif state == S.ATTACK and ai_cd <= 0.0 and combo_step < (3 if brawl else 1) and randf() < (0.7 if brawl else 0.35):
		press("light")  # sometimes a second hit, never the whole string


# ---------- squad stealth ----------

## Keep squadmates out of the vision cones of guards who haven't noticed anyone,
## so switching to one of them never lands you in plain sight. Turns ai_dir aside,
## or holds still, when the next step would be seen; walks out if already seen.
func _ai_sneak(delta: float) -> void:
	ai_sneak_t -= delta
	if ai_sneak_t > 0.0:
		match ai_sneak_mode:
			1:
				if ai_dir != Vector3.ZERO:
					ai_dir = ai_sneak_dir * ai_dir.length()
			2:
				ai_dir = Vector3.ZERO
			3:
				ai_dir = ai_sneak_dir
		return
	ai_sneak_t = 0.12
	ai_sneak_mode = 0
	var watchers := []
	for e in _enemies():
		if e.unaware and e.is_alive() and e.is_visible_in_tree() \
				and (e.global_position - global_position).length() < e.view_range + 3.0:
			watchers.append(e)
	if watchers.is_empty():
		ai_sneak_t = 0.3
		return
	if _seen_at(watchers, global_position):
		ai_sneak_mode = 3  # we're in plain view: get out by the quickest clear way
		ai_sneak_t = 0.08
		ai_sneak_dir = _cone_exit(watchers, ai_dir)
		ai_dir = ai_sneak_dir
		return
	if ai_dir == Vector3.ZERO:
		return
	var pace := ai_dir.length()
	var base := ai_dir / pace
	for turn in [0.0, 0.6, -0.6, 1.2, -1.2, 1.8, -1.8]:
		var dir: Vector3 = base.rotated(Vector3.UP, turn)
		if not _seen_at(watchers, global_position + dir * 0.9):
			ai_sneak_mode = 1
			ai_sneak_dir = dir
			ai_dir = dir * pace
			return
	ai_sneak_mode = 2  # every way forward is watched: wait for them to look away
	ai_dir = Vector3.ZERO


## Could any of these guards see a squadmate standing at `pos`? (Their own sight
## rule, with a little margin round the edge of the cone.)
func _seen_at(watchers: Array, pos: Vector3) -> bool:
	var space := get_world_3d().direct_space_state
	for e in watchers:
		var flat: Vector3 = pos - e.global_position
		flat.y = 0.0
		var d := flat.length()
		if d > e.view_range + 0.6 or d < 0.01:
			continue
		if e._forward().dot(flat / d) < e.view_cos - 0.1:
			continue
		var eye: Vector3 = e.global_position + Vector3(0, 1.15 * e.size, 0)
		var q := PhysicsRayQueryParameters3D.create(eye, pos + Vector3(0, 0.6, 0), 1)
		if space.intersect_ray(q).is_empty():
			return true
	return false


## The way out of sight: try directions all round and take the one that reaches
## an unseen, unblocked spot soonest, leaning toward where we wanted to go.
func _cone_exit(watchers: Array, wanted: Vector3) -> Vector3:
	var space := get_world_3d().direct_space_state
	var from := global_position + Vector3(0, 0.5, 0)
	var want := wanted.normalized() if wanted != Vector3.ZERO else Vector3.ZERO
	var best := Vector3.ZERO
	var best_score := -INF
	for reach in [1.2, 2.4, 3.6]:
		for i in 16:
			var dir := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 16.0)
			var q := PhysicsRayQueryParameters3D.create(from, from + dir * (reach + 0.35), 1)
			if not space.intersect_ray(q).is_empty():
				continue  # a wall that way
			if _seen_at(watchers, global_position + dir * reach):
				continue
			var score := dir.dot(want) * 0.5
			for e in watchers:  # rather not walk toward a guard
				var away: Vector3 = global_position - e.global_position
				away.y = 0.0
				score += dir.dot(away.normalized()) * 0.3
			if score > best_score:
				best_score = score
				best = dir
		if best != Vector3.ZERO:
			return best
	# nowhere clear nearby: back straight away from the nearest guard
	var e0 = watchers[0]
	var back: Vector3 = global_position - e0.global_position
	back.y = 0.0
	return back.normalized()


func _nearest_downed_ally(max_dist: float):
	var best = null
	var best_d := max_dist
	for t in _toys():
		if t == self or not t.is_down():
			continue
		var d: float = (t.global_position - global_position).length()
		if d < best_d:
			best_d = d
			best = t
	return best


# ---------- attacks ----------

func _start_attack(a: Dictionary, running := false) -> void:
	a = _loaded(a)
	attack = a
	stream_t = 0.0
	state = S.ATTACK
	state_t = 0.0
	attack_hit = false
	charge = 0.0
	charged = false
	queued = ""
	var max_lock := 14.0 if a.get("type", "") == "shot" else 3.5
	_aim(max_lock)
	var fwd := _forward()
	var lunge: float = a["lunge"] * (2.2 if running else 1.0)
	velocity.x = fwd.x * lunge
	velocity.z = fwd.z * lunge
	var quiet := 0.0 if controlled else -6.0
	if a.has("burst") or a.get("snd", "") == "none":
		pass  # each round makes its own noise as it goes
	elif a.has("snd"):
		SFX.at(a["snd"], global_position + Vector3(0, 0.7, 0), quiet, 0.07, false, 0.0)
	elif a.get("type", "") == "shot":
		SFX.at("shoot", global_position + Vector3(0, 0.7, 0), quiet)
	else:
		SFX.at("swing_heavy" if _is_heavy(a) else "swing", global_position + Vector3(0, 0.7, 0), quiet - 2.0, 0.12, false, 0.0)


func _is_heavy(a: Dictionary) -> bool:
	return a == kit["heavy"]


func _state_attack(delta: float, dir: Vector3) -> void:
	_damp(delta, 9.0)
	var a := attack
	if a.get("type", "") == "reload" and dir != Vector3.ZERO:  # loading doesn't root him
		velocity.x = dir.x * speed * pace * 0.6
		velocity.z = dir.z * speed * pace * 0.6
	if hauled > 0.0:
		velocity.x = dash_dir.x * dash_speed
		velocity.z = dash_dir.z * dash_speed
	if a.has("stream") and attack_hit and _stream(delta, a, dir):
		return
	# steer: during the wind-up and the recovery you turn where the stick points (onto the
	# enemy that way if there is one); only the swing itself is locked
	var swinging: bool = state_t >= a["start"] and state_t < a["start"] + a["active"]
	if controlled and dir.length() > 0.3 and not swinging:
		var want := _yaw_of(dir)
		var t := _enemy_towards(dir, 4.0)
		if t:
			want = _yaw_to(t.global_position)
		face_yaw = lerp_angle(face_yaw, want, 1.0 - exp(-22.0 * delta))
	# once the hit has landed, dodge or jump cuts the rest of the move short
	if attack_hit and queued == "dodge":
		combo_step = 0
		_start_dodge(dir)
		return
	if attack_hit and queued == "jump" and parkour:
		combo_step = 0
		state = S.FREE  # the jump itself happens in _parkour this frame
		return
	# hold heavy to charge it: stronger, launches, and breaks shields
	if _is_heavy(a) and not a.has("stream") and not attack_hit and state_t >= a["start"] * 0.9 and heavy_held() and charge < CHARGE_TIME:
		charge += delta
		state_t = a["start"] * 0.9
		aura.light_color = Color(1.0, 0.85, 0.3)
		aura.light_energy = 2.0 * charge / CHARGE_TIME
		if charge >= CHARGE_TIME and not charged:
			charged = true
			FX.puff(global_position + Vector3(0, 0.9, 0), Color(1.0, 0.85, 0.3), 14, 0.05)
		return
	if not attack_hit and state_t >= a["start"]:
		attack_hit = true
		_do_hit(a)
	if a.has("auto") and light_held() and state_t >= a["start"] + a["active"] * 0.5:
		queued = "light"  # the trigger's still down
	if state_t >= a["start"] + a["active"] * 0.6:  # chain the next hit a touch sooner
		var heavy := _is_heavy(a)
		var lights: Array = kit["light"]
		if queued == "light" and not heavy and (combo_step < lights.size() - 1 or a.has("auto")) and a.get("type", "") != "reload":
			combo_step = (combo_step + 1) % lights.size()
			_start_attack(lights[combo_step])
			return
		if queued == "heavy" and not heavy:
			combo_step = 0
			_start_attack(kit["heavy"])
			return
	if state_t >= a["start"] + a["active"] + a["recover"]:
		state = S.FREE
		combo_step = 0


## What pulling the trigger really does: with nothing left in it he loads it instead (or feeds Waddle).
func _loaded(a: Dictionary) -> Dictionary:
	if Gadgets.weapons(kit_id).is_empty() or a.get("type", "") == "reload":
		return a
	var w: Dictionary = Gadgets.weapons(kit_id)[weapon_i]
	var dry := false
	if w.has("mag"):
		dry = rounds <= 0
		since_shot = 0.0
	elif w.has("fish"):
		dry = Larder.tummy < Larder.SHOT
	if not dry:
		return a
	combo_step = 0
	return w["reload"]


func _mag() -> int:
	var ws := Gadgets.weapons(kit_id)
	return int(ws[weapon_i].get("mag", 0)) if weapon_i < ws.size() else 0


## The constant stream: as long as the button is down and there is fish left, wherever he looks. True while it runs.
func _stream(delta: float, a: Dictionary, dir: Vector3) -> bool:
	stream_t += delta
	var w: Arsenal = rig_anim.held(1) if rig_anim else null
	var more: bool = stream_t < 0.35 or (heavy_held() if controlled else stream_t < 1.4)
	if w == null or not more or not Larder.spend(Larder.STREAM * delta):
		return false
	state_t = a["start"] + a["active"] * 0.5
	if controlled and camera_rig:
		# where he looks, eased onto the soldier nearest that line
		var look := Vector3.FORWARD.rotated(Vector3.UP, camera_rig.yaw)
		var goal: float = camera_rig.yaw
		var best := cos(0.65)
		for e in _enemies():
			var to: Vector3 = (e.global_position - global_position) * Vector3(1, 0, 1)
			if e.is_alive() and to.length() < a["range"] and look.dot(to.normalized()) > best:
				best = look.dot(to.normalized())
				goal = _yaw_to(e.global_position)
		face_yaw = lerp_angle(face_yaw, goal, 1.0 - exp(-12.0 * delta))
	elif _nearest_enemy(8.0):
		face_yaw = lerp_angle(face_yaw, _yaw_to(_nearest_enemy(8.0).global_position), 1.0 - exp(-8.0 * delta))
	velocity.x = dir.x * speed * pace * 0.45
	velocity.z = dir.z * speed * pace * 0.45
	var fwd := _forward()
	Rounds.stream(self, w, fwd, a["range"])
	SFX.at("stream", w.muzzle(), -3.0 if controlled else -11.0, 0.05, false, 0.22)
	wet_t += delta
	if wet_t < 0.1:
		return true
	wet_t = 0.0
	var far: float = a["range"]
	for e in _enemies():
		if not e.is_alive():
			continue
		var to: Vector3 = (e.global_position - global_position) * Vector3(1, 0, 1)
		var d := to.length()
		if d < a["range"] and (d < 0.5 or fwd.dot(to / d) > cos(atan2(0.55, d) + 0.05)):
			far = minf(far, d)
			e.take_hit(a["dmg"] * buff_dmg * might, a["stagger"], fwd * a.get("knock", 1.0), false, {"source": self})
			Rounds.splat(e.global_position + Vector3(0, 0.6, 0), fwd, 0.6)
			combo_timer = 2.5
	if fmod(stream_t, 0.4) < 0.1:
		Larder.puddle(self, global_position + fwd * maxf(far - 0.3, 1.2))
	return true


func _do_hit(a: Dictionary) -> void:
	match a.get("type", ""):
		"reload":
			if _mag() > 0:
				rounds = _mag()
			elif Larder.meal() > 0:
				FX.number(global_position + Vector3(0, 1.5, 0), "FED", Color(0.75, 0.85, 0.9))
			elif controlled:
				FX.number(global_position + Vector3(0, 1.5, 0), "NO FISH", Color(1.0, 0.6, 0.4))
			return
		"hook":
			var hooked := Rounds.hook(self, a.merged({"power": 1.5 if charged else 1.0}))
			if hooked > 0:
				combo += hooked
				combo_timer = 2.5
				combo_changed.emit(combo)
			aura.light_energy = 0.0
			return
	if a.has("stream"):
		return
	if a.has("fish") and not Larder.spend(a["fish"]):
		return
	if a.has("burst"):  # Nightpiercer: so many rounds a squeeze, each finding its own target
		var one := a.duplicate()
		one.erase("burst")
		one["power"] = 1.8 if _is_heavy(a) and charged else 1.0
		if _is_heavy(a) and charged:
			aura.light_energy = 0.0
		for k in (mini(int(a["burst"]), rounds) if _mag() > 0 else int(a["burst"])):
			var its := one
			if a.has("alt"):  # one gun, then the other
				its = one.merged({"arm": k % 2}, true)
			get_tree().create_timer(a.get("gap", 0.065) * k).timeout.connect(_burst_round.bind(a, its))
		return
	if a.has("wave"):  # Silverwake: the cut flies on as a crescent of light
		var w: Dictionary = {"t": "wave"}.merged(a["wave"])
		w["dmg"] *= 1.8 if _is_heavy(a) and charged else 1.0
		Gadgets.run(self, w)
	var fwd := _forward()
	var heavy := _is_heavy(a)
	var kind: String = a.get("type", "melee")
	var hits := 0
	var power: float = buff_dmg * might * a.get("power", 1.8 if heavy and charged else 1.0)
	var extra := {"source": self, "launch": 7.5 if heavy and charged else 0.0}
	if heavy and charged:
		aura.light_energy = 0.0
	if a.has("eye"):
		extra["eye"] = a["eye"]
	if _mag() > 0:
		rounds = maxi(rounds - int(a.get("cost", 1)), 0)
		since_shot = 0.0
	if kind == "shot":
		var best = null
		var best_d: float = a["range"]
		for e in _enemies():
			if not e.is_alive():
				continue
			var to: Vector3 = e.global_position - global_position
			to.y = 0.0
			var d := to.length()
			var sure: float = 0.35 if a.has("eye") and e.weak != null else 1.0  # his guns go to what he has studied
			if d < a["range"] and d * sure < best_d and fwd.dot(to / maxf(d, 0.01)) > 0.6:
				best_d = d * sure
				best = e
		var muzzle := global_position + Vector3(0, 0.75, 0) + fwd * 0.45
		var end: Vector3 = muzzle + fwd * a["range"]
		if best:
			end = best.global_position + Vector3(0, 0.7, 0)
			if a.has("eye") and best.weak != null and is_instance_valid(best.weak):
				end = best.weak.spot()
			if a.has("pierce"):  # straight through, and on into everyone behind
				var line: Vector3 = ((end - global_position) * Vector3(1, 0, 1)).normalized()
				for e in _enemies():
					var to: Vector3 = (e.global_position - global_position) * Vector3(1, 0, 1)
					var along := to.dot(line)
					if e != best and e.is_alive() and along > 0.0 and along < a["range"] and (to - line * along).length() < a["pierce"]:
						e.take_hit(a["dmg"] * power, a["stagger"] * power, line * a.get("knock", 1.5), true, extra)
						hits += 1
				end = muzzle + line * a["range"]
			best.take_hit(a["dmg"] * power, a["stagger"] * power, fwd * a.get("knock", 1.5), not a.has("soft"), extra)
			if not kit.has("plain") and not a.has("soft"):
				FX.burst(best.global_position + Vector3(0, 0.7, 0), "gun")
			hits += 1
		if not (rig_anim and rig_anim.has_method("shot") and rig_anim.shot(self, a, end)):
			FX.tracer(muzzle, end)
			FX.flash(muzzle, Color(1.0, 0.85, 0.5), 3.0, 3.0, 0.08)
	else:
		for e in _enemies():
			if not e.is_alive():
				continue
			var to: Vector3 = e.global_position - global_position
			to.y = 0.0
			var d := to.length()
			if d > a["range"] + 0.4:
				continue
			if kind != "slam" and d > 0.3 and fwd.dot(to / d) < 0.3:
				continue
			var push: Vector3 = (to / maxf(d, 0.01)) if kind == "slam" else fwd
			e.take_hit(a["dmg"] * power, a["stagger"] * power, push * a.get("knock", 1.5), heavy, extra)
			if hits == 0:
				SFX.at("hit_heavy" if heavy else "hit", e.global_position + Vector3(0, 0.7, 0), 0.0 if controlled else -6.0, 0.12, false, 0.0)
				if controlled:
					FX.burst(e.global_position + Vector3(0, 0.7, 0), _el(), heavy and charged)
					if heavy and not kit.has("plain"):
						FX.word(e.global_position + Vector3(0, 1.4, 0), _el(), charged)
				elif heavy:
					FX.burst(e.global_position + Vector3(0, 0.7, 0), _el())
				MFX.dash_hit(self, ability, e)  # squadmates: only their big hits get the full effect
			hits += 1
		if kind == "slam" and not a.has("quiet"):
			FX.ring(global_position + Vector3(0, 0.05, 0), a["range"], FX.el_color(_el()))
			FX.burst(global_position + Vector3(0, 0.3, 0), _el(), true)
			FX.shake(0.5 if controlled else 0.2)
	if channels.has("claws"):
		_claw_marks(a, hits)
	if rig_anim and rig_anim.has_method("landed"):
		rig_anim.landed(self, a)
	if hits > 0:
		combo += hits
		combo_timer = 2.5
		combo_changed.emit(combo)
		if controlled:
			FX.hitstop(0.09 if heavy else 0.05)
			FX.shake(0.4 if heavy else 0.18)


func _burst_round(a: Dictionary, one: Dictionary) -> void:
	if state == S.ATTACK and attack == a:  # knocked over or rolled away: the rest stays in the barrel
		_do_hit(one)


# ---------- abilities ----------

## Which element an effect looks like: its colour if it has a signature one, else the toy's own.
func _el(fx: Dictionary = {}) -> String:
	if fx.has("color"):
		var c: Color = fx["color"]
		for el in ["dark", "ice", "fire", "stink", "carrot"]:
			if c.is_equal_approx(FX.el_color(el)) or c.is_equal_approx(_legacy_color(el)):
				return el
	return kit.get("el", "dust")


func _legacy_color(el: String) -> Color:
	match el:
		"dark":
			return PURPLE
		"ice":
			return ICE
		"fire":
			return FIRE
		"stink":
			return STINK
		"carrot":
			return CARROT
	return Color.BLACK


func add_ult(amount: float) -> void:
	var was := ult
	ult = minf(ult + amount, 100.0)
	if controlled and was < 100.0 and ult >= 100.0:
		SFX.play("ult_ready", -2.0)


func ability_ready(i: int) -> bool:
	return cooldowns[i] <= 0.0


func _try_ability(i: int) -> void:
	if not ability_ready(i):
		return
	var ab: Dictionary = kit["abilities"][i]
	if ab.has("channel"):
		if channels.has(ab["channel"]):
			return
		if energy < CHANNEL_MIN and float(ab["fx"][0].get("drain", 0.0)) > 0.0:
			if controlled:
				FX.number(global_position + Vector3(0, 1.7, 0), "OUT OF PUFF", Color(1.0, 0.7, 0.4))
			return
		channel_slot = i
	cooldowns[i] = ab["cd"]
	_start_ability(ab)
	_next_from_bag(i)


## A bag slot when a squadmate uses it: the next gadget, potion or spell comes out, so they use
## the lot. The toy you play keeps what you picked on the gear wheel (gear_wheel.gd).
func _next_from_bag(i: int) -> void:
	if controlled:
		return
	var b := bag_moves(i)
	if b.size() < 2:
		return
	bag_i[i] = (bag_i[i] + 1) % b.size()
	kit["abilities"][i] = b[bag_i[i]]


## Weapon k in this toy's hands: its attack string, heavy, U move and the blade you see.
func equip_weapon(k: int) -> void:
	var ws := Gadgets.weapons(kit_id)
	if k < 0 or k >= ws.size():
		return
	var w: Dictionary = ws[k]
	if w["look"] == "waddle" and not _take_pal():
		return
	if w["look"] != "waddle":
		_let_pal_go()
	weapon_i = k
	rounds = _mag()
	kit["light"] = KITS[kit_id]["light"] if w["light"] is String else w["light"]
	kit["heavy"] = KITS[kit_id]["heavy"] if w["heavy"] is String else w["heavy"]
	if _picked_u() == "weapon":
		kit["abilities"][0] = w["ability"]  # its special is on U while that's what U holds
	combo_step = 0
	if arms.size() >= 2:
		# the scanned toys have a height; the simple ones are smaller under their scale
		Gadgets.dress_weapon(arms, w["look"], kit.get("height", 0.85), kit.has("props"))
	var prop := body.find_child("PropHammer", true, false) if body != null else null
	if prop != null:
		prop.visible = false  # Thor's hammer on his back: it's in his hand now
	if has_pal() and controlled and rig_anim and is_inside_tree() and main and main.hud:
		if main.has_meta("show_flip") or (not main._testing() and Stash.first("flip_waddle")):
			Stash.save()
			FlipScene.play(main, self)
		else:
			rig_anim.held(1).flip()


func has_pal() -> bool:
	return Gadgets.weapons(kit_id).size() > weapon_i and Gadgets.weapons(kit_id)[weapon_i]["look"] == "waddle"


## Sheepy picks Waddle up. If he's in this squad it's really him, and he can't fight on his own meanwhile; on any other
## mission he comes along inside Sheepy's kit.
func _take_pal() -> bool:
	if pal != null:
		return true
	for t in _toys():
		if t.kit_id == "waddle" and t != self and t.carried_by == null and t.main == main and main != null and main.toys.has(t):
			if t.is_down():
				FX.number(global_position + Vector3(0, 1.7, 0), "WADDLE IS DOWN", Color(1.0, 0.6, 0.4))
				return false
			pal = t
			t.carried_by = self
			t.model.visible = false
			t.velocity = Vector3.ZERO
			t.collision_layer = 0
	return true


## And puts him down again, on his feet.
func _let_pal_go() -> void:
	if pal == null:
		return
	var p = pal
	pal = null
	if not is_instance_valid(p):
		return
	p.carried_by = null
	p.model.visible = true
	p.collision_layer = 4
	p.global_position = global_position + _forward().rotated(Vector3.UP, -1.2) * 0.8 + Vector3(0, 0.1, 0)
	p.state = S.FREE
	p.invuln = 0.8


## Every frame while he's being held: he goes where Sheepy goes. Tap his picture and he wriggles free.
func _carried() -> void:
	if not is_instance_valid(carried_by) or carried_by.is_queued_for_deletion():
		carried_by = null
		model.visible = true
		collision_layer = 4
		return
	invuln = 0.5
	global_position = carried_by.global_position
	if controlled or carried_by.is_down():
		carried_by.equip_weapon(0)


## Everything this toy can put on slot i (0 = U moves, 1 = I powers): gadgets.gd LOADOUTS.
func bag_moves(i: int) -> Array:
	var out: Array = []
	for m in Gadgets.bag(kit_id, i):
		out.append(_resolve(m))
	return out


## The ultimates it can put on O.
func ult_moves() -> Array:
	var out: Array = []
	for m in Gadgets.loadout(kit_id, "o"):
		out.append(_resolve(m))
	return out


func equip_ult(k: int) -> void:
	var us := ult_moves()
	if k >= 0 and k < us.size():
		ult_i = k
		kit["ult"] = us[k]


func _picked_u() -> String:
	var raw := Gadgets.bag(kit_id, 0)
	return str(raw[bag_i[0]]) if bag_i[0] < raw.size() else ""


func _resolve(m) -> Dictionary:
	if m is Dictionary:
		return m
	match str(m):
		"own0":
			return KITS[kit_id]["abilities"][0]
		"own1":
			return KITS[kit_id]["abilities"][1]
		"ult":
			return KITS[kit_id]["ult"]
		"weapon":
			var ws := Gadgets.weapons(kit_id)
			return ws[clampi(weapon_i, 0, ws.size() - 1)]["ability"]
	return Gadgets.MOVES[m]


## The gear wheel puts move k of slot i's bag into that slot's button.
func equip_from_bag(i: int, k: int) -> void:
	var b := bag_moves(i)
	if k < 0 or k >= b.size():
		return
	stop_channel(channel_id(i))  # before the button changes, or nothing could turn it off
	bag_i[i] = k
	kit["abilities"][i] = b[k]


func _start_ability(ab: Dictionary) -> void:
	ability = ab
	ability_done = []
	state = S.ABILITY
	state_t = 0.0
	queued = ""
	dash_t = 0.0
	hauled = 0.0
	var stick := last_dir
	if ab["fx"].any(func(f): return f.has("side")):  # sideways: he keeps facing them, and the stick says which way
		var across := stick.dot(_forward().cross(Vector3.UP))
		dive = signf(across) if absf(across) > 0.25 else -dive
		last_dir = Vector3.ZERO
	_aim(14.0)
	last_dir = stick
	MFX.start(self, ab)


func _state_ability(delta: float) -> void:
	var effects: Array = ability["fx"]
	for i in effects.size():
		var fx: Dictionary = effects[i]
		if not ability_done.has(i) and state_t >= fx.get("at", 0.0):
			ability_done.append(i)
			_run_effect(fx)
	if dash_t > 0.0:
		dash_t -= delta
		if dash_fx.has("time"):  # through them, not up against them
			collision_mask = 1 if dash_t > 0.0 else 3 | CrowdBodies.LAYER
		velocity.x = dash_dir.x * dash_speed
		velocity.z = dash_dir.z * dash_speed
		for e in _enemies():
			if e.is_alive() and not dash_hit.has(e) and (e.global_position - global_position).length() < 1.3:
				dash_hit.append(e)
				e.take_hit(dash_fx["dmg"] * buff_dmg * might, dash_fx["stagger"], dash_dir * 4.0, true, {"source": self, "launch": dash_fx.get("launch", 0.0)})
				FX.burst(e.global_position + Vector3(0, 0.7, 0), _el())
				if dash_hit.size() == 1 and not kit.has("plain"):
					FX.word(e.global_position + Vector3(0, 1.4, 0), _el())
				if controlled:
					FX.hitstop(0.04)
	else:
		_damp(delta, 10.0)
	if state_t >= ability["dur"]:
		state = S.FREE
		collision_mask = 3 | CrowdBodies.LAYER  # the world, enemies, and passers-by


func _run_effect(fx: Dictionary) -> void:
	var fwd := _forward()
	var look := MFX.key(self, ability)
	MFX.effect(self, ability, fx)
	var col: Color = fx.get("color", Color.WHITE)
	match fx["t"]:
		"dash":
			dash_dir = fwd if not fx.has("side") else fwd.cross(Vector3.UP) * dive
			dash_t = fx.get("time", 0.28)
			dash_speed = fx["dist"] / dash_t
			dash_fx = fx
			dash_hit = []
			invuln = maxf(invuln, 0.3)
		"leap":
			var t := _nearest_enemy(fx["range"])
			var goal: Vector3 = t.global_position if t else global_position + fwd * 3.0
			var to := goal - global_position
			to.y = 0.0
			var d := maxf(to.length() - 0.8, 0.0)
			dash_dir = to.normalized() if to.length() > 0.01 else fwd
			dash_t = 0.4
			dash_speed = d / dash_t
			dash_fx = {"dmg": 0.0, "stagger": 0.0}
			dash_hit = []
			invuln = maxf(invuln, 0.45)
		"proj":
			var count: int = fx.get("count", 1)
			var spread: float = fx.get("spread", 0.0)
			for k in count:
				var off := (k - (count - 1) / 2.0) * spread
				_fire(fwd.rotated(Vector3.UP, off), fx, _nearest_enemy(16.0), look)
		"barrage":
			for k in int(fx["count"]):
				get_tree().create_timer(fx["interval"] * k).timeout.connect(_barrage_shot.bind(fx, look))
		"aoe":
			var ticks: int = fx.get("ticks", 1)
			if fx.has("fish"):  # everything he has eaten goes into it
				ticks += int(ceil(Larder.tummy))
				Larder.tummy = 0.0
			for k in ticks:
				get_tree().create_timer(fx.get("interval", 0.0) * k).timeout.connect(_aoe_tick.bind(fx, ability))
		"buff":
			var radius: float = fx.get("allies", 0.0)
			for t in _toys():
				var near: bool = radius > 0.0 and (t.global_position - global_position).length() < radius
				if near and t.is_down() and fx.get("revive", false):
					t.revive(0.6)  # healers' ultimates get knocked-out friends back up
				if t == self or (near and not t.is_down()):
					t.apply_buff(fx)
			add_ult(fx.get("ult", 0.0))
		"channel":
			start_channel(fx)
		_:
			Gadgets.run(self, fx)  # beams, sentry bots, traps, potions, chain lightning, blinks
	if fx["t"] != "buff" and fx["t"] != "leap":
		FX.puff(global_position + Vector3(0, 0.8, 0) + fwd * 0.4, col, 8, 0.05)


func apply_buff(fx: Dictionary) -> void:
	if fx.has("dur"):
		buff_t = fx["dur"]
		buff_dmg = fx.get("dmg_mult", 1.0)
		buff_dr = fx.get("dr", 0.0)
		buff_speed = fx.get("speed", 1.0)
		aura.light_color = fx.get("color", Color.WHITE)
		aura.light_energy = 1.8
	if fx.has("heal"):
		hp = minf(hp + fx["heal"], max_hp)
		health_changed.emit(hp, max_hp)
		FX.number(global_position + Vector3(0, 1.5, 0), "+%d" % int(fx["heal"]), Color(0.5, 1.0, 0.6))
	FX.burst(global_position + Vector3(0, 0.6, 0), _el(fx) if fx.has("color") else "magic")


func _fire(dir: Vector3, fx: Dictionary, target, look := "") -> void:
	var p = ProjectileScript.new()
	p.look = look
	p.source = self
	p.dmg = fx["dmg"] * buff_dmg * might
	p.stagger = fx["stagger"]
	p.radius = fx.get("radius", 0.0)
	p.freeze = fx.get("freeze", 0.0)
	p.launch = fx.get("launch", 0.0)
	p.color = fx.get("color", Color.WHITE)
	p.size = fx.get("size", 0.1)
	p.el = _el(fx)
	var spd: float = fx["speed"]
	if fx.get("lob", false):
		# arc it onto the target (or a spot ahead)
		var goal: Vector3 = target.global_position if target else global_position + dir * 6.0
		var flat := goal - global_position
		flat.y = 0.0
		var tt := clampf(flat.length() / spd, 0.35, 1.2)
		p.gravity = 18.0
		p.vel = flat / tt + Vector3(0, 0.5 * 18.0 * tt - 0.9 / tt, 0)
		p.life = 3.0
	else:
		p.vel = dir * spd
	get_tree().current_scene.add_child(p)
	p.global_position = global_position + Vector3(0, 0.9, 0) + dir * 0.5
	MFX.fired(self, look, p.global_position, dir)


func _barrage_shot(fx: Dictionary, look := "") -> void:
	if state == S.KO or not is_inside_tree():
		return
	var enemies: Array = _enemies().filter(func(e): return e.is_alive() and (e.global_position - global_position).length() < 14.0)
	var target = enemies.pick_random() if not enemies.is_empty() else null
	var dir := _forward()
	if target:
		var to: Vector3 = target.global_position - global_position
		to.y = 0.0
		dir = to.normalized()
		face_yaw = _yaw_of(dir)
	_fire(dir, fx, target, look)


func _aoe_tick(fx: Dictionary, ab: Dictionary = {}) -> void:
	if not is_inside_tree():
		return
	var radius: float = fx["radius"]
	var col: Color = fx.get("color", Color.WHITE)
	var el := _el(fx)
	if not MFX.aoe_tick(self, ab, fx):
		if kit.has("plain"):  # only the ground it was done on
			MFX.haze(global_position + Vector3(0, 0.1, 0), Color(0.62, 0.57, 0.50, 0.45), 8, 0.9, 0.5, Vector2(1.5, 3.0), 0.7)
		else:
			FX.ring(global_position + Vector3(0, 0.05, 0), radius, FX.el_color(el))
			FX.burst(global_position + Vector3(0, 0.4, 0), el, radius > 3.0)
	if controlled:
		FX.shake(0.25)
	var hit := false
	for e in _enemies():
		if not e.is_alive():
			continue
		var to: Vector3 = e.global_position - global_position
		to.y = 0.0
		if to.length() > radius:
			continue
		hit = true
		if fx.get("panic", 0.0) > 0.0:
			e.panic(fx["panic"])
		if fx["dmg"] > 0.0 or fx["stagger"] > 0.0:
			e.take_hit(fx["dmg"] * buff_dmg * might, fx["stagger"], to.normalized() * 3.0, true, {"source": self, "launch": fx.get("launch", 0.0), "freeze": fx.get("freeze", 0.0), "quiet": fx["dmg"] <= 0.0})
	if hit:
		if word_cd <= 0.0 and not kit.has("plain"):
			word_cd = 0.6  # one word per ability, not one per tick (kit dictionaries are read-only)
			FX.word(global_position + Vector3(0, 1.8, 0), el, radius > 3.0)
		if controlled:
			FX.hitstop(0.04)


# ---------- moves that stay on: the claws burn energy, the flame has to cool down after (Dragon) ----------

const CHANNEL_MIN := 15.0  # energy needed to switch one on
const ENERGY_BACK := 12.0  # a second, once everything's been off for a moment
var channel_slot := 0


## How much is left in a move that stays on, 0..1: the seconds of a burn, or his energy.
func channel_left(i: int) -> float:
	var fx: Dictionary = kit["abilities"][i]["fx"][0]
	if fx.has("burn"):
		var c: Dictionary = channels.get(channel_id(i), {})
		return clampf(1.0 - float(c.get("t", 0.0)) / float(fx["burn"]), 0.0, 1.0)
	return energy / 100.0


func channel_id(i: int) -> String:
	return str(kit["abilities"][i].get("channel", ""))


func start_channel(fx: Dictionary) -> void:
	var id: String = fx["id"]
	if channels.has(id):
		return
	channels[id] = {"fx": fx, "slot": channel_slot, "t": 0.0, "tick": 0.0, "quiet": 0.0}
	var p := global_position + Vector3(0, 0.8, 0)
	if id == "claws":
		kit["light"] = fx["light"]
		kit["heavy"] = fx["heavy"]
		combo_step = 0
		SFX.at("claws_out", p)
		FX.ring(global_position + Vector3(0, 0.05, 0), 2.2, FIRE)
		FX.burst(p, "fire")
		if controlled:
			FX.shake(0.3)


func stop_channel(id: String) -> void:
	if not channels.has(id):
		return
	var c: Dictionary = channels[id]
	channels.erase(id)
	# a move with a "rest" has to cool down for a while: a full burn costs all of it, a short puff at least a third
	var fx: Dictionary = c["fx"]
	cooldowns[c["slot"]] = maxf(float(fx["rest"]) * clampf(c["t"] / float(fx["burn"]), 0.35, 1.0), 1.0) if fx.has("rest") else 1.0
	if id == "claws":
		kit["light"] = KITS[kit_id]["light"]
		kit["heavy"] = KITS[kit_id]["heavy"]
		combo_step = 0
	elif id == "flame":
		_flame_off()
		smoking = cooldowns[c["slot"]]
		if rig_anim:
			rig_anim.set_smoke(true)


func _flame_off() -> void:
	flame_lit = false
	if rig_anim:
		rig_anim.set_flame(self, false)


func _channel_pace() -> float:
	var k := 1.0
	for c in channels.values():
		k *= float(c["fx"].get("speed", 1.0))
	return k


func _channels_tick(delta: float) -> void:
	if main.infinite_ult:
		energy = 100.0
	if channels.is_empty():
		energy_rest += delta
		if energy_rest > 1.0:
			energy = minf(energy + ENERGY_BACK * delta, 100.0)
		return
	var spent := 0.0
	for id in channels.keys():
		var c: Dictionary = channels[id]
		if state == S.KO:
			stop_channel(id)
			continue
		if id == "flame" and state in [S.DODGE, S.FINISHER, S.ABILITY]:
			_flame_off()  # it stops for a roll, and costs nothing meanwhile
			continue
		spent += float(c["fx"].get("drain", 0.0)) * delta
		c["t"] += delta
		if id == "flame":
			_flame_tick(c, delta)
		if not controlled:  # a squadmate puts it away when there's nobody left to use it on
			c["quiet"] = 0.0 if _nearest_enemy(7.0) else c["quiet"] + delta
			if c["quiet"] > 1.5:
				stop_channel(id)
		if c["fx"].has("burn") and c["t"] >= float(c["fx"]["burn"]) and channels.has(id):
			stop_channel(id)
			if controlled:
				FX.number(global_position + Vector3(0, 1.7, 0), "OUT OF PUFF", Color(1.0, 0.7, 0.4), true)
	if spent <= 0.0:
		energy_rest += delta
		if energy_rest > 1.0:
			energy = minf(energy + ENERGY_BACK * delta, 100.0)
		return
	energy_rest = 0.0
	energy -= spent
	if energy <= 0.0:
		energy = 0.0
		stop_channel("claws")
		if controlled:
			FX.number(global_position + Vector3(0, 1.7, 0), "OUT OF PUFF", Color(1.0, 0.7, 0.4), true)


## A cone of fire from his mouth: everyone in it, several times a second, hotter the longer it burns.
func _flame_tick(c: Dictionary, delta: float) -> void:
	var fx: Dictionary = c["fx"]
	flame_lit = true
	if not controlled:
		var near := _nearest_enemy(fx["length"])
		if near:
			face_yaw = _yaw_to(near.global_position)
	var fwd := _forward()
	if rig_anim:
		rig_anim.set_flame(self, true, fwd)
	c["tick"] -= delta
	if c["tick"] > 0.0:
		return
	c["tick"] = fx["interval"]
	var heat := 1.0 + minf(c["t"] / 2.0, 1.0)
	var from := global_position + Vector3(0, 0.8, 0)
	for e in _enemies():
		if not e.is_alive():
			continue
		var to: Vector3 = e.global_position - global_position
		to.y = 0.0
		var d := to.length()
		if d > fx["length"] or (d > 0.8 and fwd.dot(to / d) < cos(fx["angle"])):
			continue
		if not _ray(from, e.global_position + Vector3(0, 0.7, 0)).is_empty():
			continue  # behind a wall
		e.take_hit(fx["dmg"] * heat * buff_dmg * might, fx["stagger"], fwd * 1.2, true, {"source": self})
		if randf() < 0.3:
			FX.burst(e.global_position + Vector3(0, 0.7, 0), "fire")


## The claws' three glowing scratches through the air, and the life he takes back with each hit.
func _claw_marks(a: Dictionary, hits: int) -> void:
	var at := global_position + Vector3(0, 0.75, 0) + _forward() * 0.9
	var tilt: float = {0: 0.7, 1: -0.7}.get(int(a["arm"]), 0.0)
	for k in 3:
		MFX.slash(at + Vector3(0, (k - 1) * 0.17, 0), FIRE if k != 1 else Color(1.0, 0.8, 0.4), 0.95, tilt + k * 0.06, false, 0.22)
		if int(a["arm"]) == 2:
			MFX.slash(at + Vector3(0, (k - 1) * 0.17, 0), FIRE, 0.95, PI + k * 0.06, false, 0.22)
	if hits > 0 and hp < max_hp:
		hp = minf(hp + float(channels["claws"]["fx"]["leech"]) * hits, max_hp)
		health_changed.emit(hp, max_hp)


# ---------- dodge ----------

func _start_dodge(dir: Vector3) -> void:
	queued = ""
	if dir == Vector3.ZERO:
		dir = -_forward()
	dodge_dir = dir.normalized()
	state = S.DODGE
	state_t = 0.0
	invuln = 0.32
	SFX.at("dodge", global_position + Vector3(0, 0.5, 0), -3.0 if controlled else -9.0)
	face_yaw = _yaw_of(dodge_dir)


func _state_dodge() -> void:
	var spd := lerpf(11.0, 3.0, clampf(state_t / DODGE_TIME, 0.0, 1.0))
	velocity.x = dodge_dir.x * spd
	velocity.z = dodge_dir.z * spd
	if state_t >= DODGE_TIME:
		state = S.FREE


# ---------- getting hit ----------

## Called by enemies. Returns what happened so the enemy can react.
func receive_hit(dmg: float, attacker, unblockable: bool) -> String:
	var perfect := invuln > 0.0 and state == S.DODGE and state_t < PERFECT_WINDOW
	var what := _receive_hit(dmg, attacker, unblockable)
	if what == "hit" and is_blocking() and not unblockable:
		what = "block"  # (only for the count: the enemy still hears "hit")
	var key := "perfect" if perfect else what
	tally[key] = int(tally.get(key, 0)) + 1
	return "hit" if what == "block" else what


func _receive_hit(dmg: float, attacker, unblockable: bool) -> String:
	if state == S.KO:
		return "none"
	var head := global_position + Vector3(0, 1.3, 0)
	if invuln > 0.0:
		if state == S.DODGE and state_t < PERFECT_WINDOW:
			# perfect dodge: time slows and the ultimate charges
			FX.number(head, "PERFECT!", Color(0.5, 0.95, 1.0), true)
			FX.hitstop(0.6, 0.3)
			SFX.play("perfect")
			add_ult(15.0)
		else:
			FX.number(head, "DODGED", Color(0.5, 0.95, 1.0))
		return "dodged"
	var blocking := is_blocking()
	if blocking and not unblockable:
		if block_time < PARRY_WINDOW:
			FX.number(head, "PARRY!", Color(1.0, 0.85, 0.3), true)
			FX.puff(global_position + _forward() * 0.6 + Vector3(0, 0.6, 0), Color(1.0, 0.85, 0.4), 18)
			FX.hitstop(0.22, 0.08)
			FX.shake(0.3)
			SFX.at("parry", head)
			if attacker:
				attacker.parried()
			return "parry"
		dmg *= 0.2
		FX.number(head, "BLOCK", Color(0.8, 0.85, 1.0))
		SFX.at("block", head, -3.0)
	# Tension without frustration: hits hurt less once a toy is low,
	# and squadmates the player isn't controlling take less damage.
	if hp < max_hp * 0.35:
		dmg *= 0.5
	if not controlled:
		dmg *= 0.6
	dmg *= 1.0 - buff_dr
	if channels.has("claws"):
		dmg *= 1.0 - float(channels["claws"]["fx"].get("dr", 0.0))
		if dmg >= hp:  # too angry to fall over: it costs energy instead, until there's none left
			dmg = maxf(hp - 1.0, 0.0)
			energy = maxf(energy - 20.0, 0.0)
			FX.number(head, "TOO ANGRY!", Color(1.0, 0.5, 0.2), true)
	hp = maxf(hp - dmg, 0.0)
	health_changed.emit(hp, max_hp)
	FX.puff(global_position + Vector3(0, 0.6, 0), Color(1, 1, 1), 10)
	SFX.at("hurt", head, -2.0 if controlled else -8.0, 0.15)
	if controlled:
		FX.shake(0.25)
	if hp <= 0.0:
		SFX.at("ko", head)
		state = S.KO
		state_t = 0.0
		revive_progress = 0.0
		knocked_out.emit()
		return "ko"
	if not blocking or unblockable:
		state = S.HIT
		state_t = 0.0
		if attacker:  # traps and fans hit with no attacker: they set the knockback themselves
			var away: Vector3 = global_position - attacker.global_position
			away.y = 0.0
			velocity = away.normalized() * 4.0
	return "hit"


func _state_down(delta: float) -> void:
	down_t += delta
	if spark:
		return  # a star now: only Little Bright's beacon brings them back
	# a teammate standing next to a downed toy revives them
	var helper := false
	for t in _toys():
		if t != self and not t.is_down() and (t.global_position - global_position).length() < 1.4:
			helper = true
			break
	if helper:
		revive_progress += delta
	else:
		revive_progress = maxf(revive_progress - delta * 0.5, 0.0)
	tag.visible = true
	if revive_progress > 0.0:
		tag.text = "REVIVING %d%%" % int(revive_progress / REVIVE_TIME * 100.0)
		tag.modulate = Color(0.55, 1.0, 0.7)
	else:
		tag.text = "DOWN"
		tag.modulate = Color(1.0, 0.45, 0.4)
	if revive_progress >= REVIVE_TIME:
		revive(0.5)


func revive(fraction := 1.0) -> void:
	SFX.at("revive", global_position + Vector3(0, 1, 0))
	hp = max_hp * fraction
	health_changed.emit(hp, max_hp)
	state = S.FREE
	state_t = 0.0
	invuln = 1.5
	revive_progress = 0.0
	down_t = 0.0
	spark = false
	model.visible = true
	tag.visible = false
	FX.puff(global_position + Vector3(0, 0.6, 0), Color(0.6, 1.0, 0.75), 20)



# ---------- parkour (Chapter 5) ----------

const JUMP_V := 8.2


func _jumps() -> int:
	return 2 if kit.get("double_jump", false) else 1


## World-only ray (layer 1): walls, floors, roofs. Characters are ignored.
func _ray(a: Vector3, b: Vector3) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(a, b, 1)
	q.exclude = [get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(q)


## Jumps, vaults, wall-runs and bounces. Returns true when it set the vertical speed itself
## this frame (gravity is skipped).
func _parkour(delta: float, dir: Vector3) -> bool:
	zip_cd -= delta
	wallrun_cd -= delta
	if zip_u >= 0.0:
		return _zip_ride(delta)
	# flow: keep running and you get faster; stop, get hit or fight and it drains
	var running := state == S.FREE and dir.length() > 0.6 and Vector2(velocity.x, velocity.z).length() > speed * pace * 0.6
	flow = clampf(flow + (delta * 0.8 if running or wallrun_t > 0.0 else -delta * (3.0 if state != S.FREE else 1.5)), 0.0, 1.0)
	if state == S.FREE and zip_cd <= 0.0 and _zip_grab(dir):
		return true
	if mantle_t > 0.0:
		mantle_t -= delta
		var k := 1.0 - clampf(mantle_t / mantle_len, 0.0, 1.0)
		global_position = mantle_a.lerp(mantle_b, k) + Vector3(0, sin(k * PI) * 0.35, 0)
		velocity = Vector3.ZERO
		if mantle_t <= 0.0:
			global_position = mantle_b
			# keep running: come off the vault at full speed instead of from a standstill
			var on := Vector3(mantle_b.x - mantle_a.x, 0, mantle_b.z - mantle_a.z).normalized()
			velocity = on * speed * pace * (1.0 + FLOW_BOOST * flow)
		return true
	if state != S.FREE:
		wallrun_t = 0.0
		return false
	if is_on_floor():
		wallrun_said = -1.0
		air_t = 0.0
		wallrun_t = 0.0
		jumps_left = _jumps()
		var under := _ray(global_position + Vector3(0, 0.3, 0), global_position + Vector3(0, -0.4, 0))
		if not under.is_empty() and (under["collider"] as Node).is_in_group("bouncer"):
			velocity.y = 13.5
			FX.puff(global_position + Vector3(0, 0.2, 0), Color(1.0, 0.9, 0.6), 10)
			if controlled:
				SFX.play("ui_tap", -4.0)
			return true
	else:
		air_t += delta
		edge_d = 0.0
	var moving := dir.length() > 0.3
	# vault up anything waist- to head-high you run into
	if moving and mantle_t <= 0.0 and _try_mantle(dir):
		return true
	# running at a roof's edge with somewhere to land: jump it for you (no button needed)
	if controlled and moving and is_on_floor() and flow > 0.3 and queued == "" and _edge_ahead(dir):
		queued = "jump"
	if wallrun_t > 0.0:
		wallrun_t -= delta
		# still beside the wall? (looking straight at it, and a little ahead, for when you've
		# caught its front corner)
		var from := global_position + Vector3(0, 0.6, 0)
		var w := {}
		for ahead in [0.0, 0.6, 1.2]:
			w = _ray(from + wall_along * ahead, from + wall_along * ahead - wall_n * 1.4)
			if not w.is_empty() and (w["collider"] as Node).is_in_group("runwall"):
				break
			w = {}
		if w.is_empty() or wallrun_t <= 0.0:
			wallrun_t = 0.0
			wallrun_cd = 0.4  # no instant re-grab: you've run off the end or let go
		else:
			wall_n = Vector3(w["normal"].x, 0, w["normal"].z).normalized()
			if moving:  # steer along the wall with the stick; let go and you keep running
				var want := dir - wall_n * dir.dot(wall_n)
				if want.length() > 0.2 and want.normalized().dot(wall_along) > -0.3:
					wall_along = want.normalized()
			wall_along = (wall_along - wall_n * wall_along.dot(wall_n)).normalized()
			var run_v := maxf(speed * pace * 1.35, 7.0)
			# hug the wall (a little push into it), and sink only slowly
			var gap: float = (global_position + Vector3(0, 0.6, 0)).distance_to(w["position"])
			velocity.x = wall_along.x * run_v - wall_n.x * (1.0 + gap * 2.0)
			velocity.z = wall_along.z * run_v - wall_n.z * (1.0 + gap * 2.0)
			velocity.y = lerpf(velocity.y, 0.3, 1.0 - exp(-6.0 * delta))
			face_yaw = _yaw_of(wall_along)
			if queued == "jump":
				queued = ""
				velocity = wall_n * 6.0 + wall_along * run_v * 0.9 + Vector3(0, JUMP_V, 0)
				wallrun_t = 0.0
				jumps_left = maxi(_jumps() - 1, 1)
				FX.puff(global_position + Vector3(0, 0.6, 0), Color(0.9, 0.95, 1.0), 8)
			return true
	elif not is_on_floor() and air_t > 0.05 and wallrun_cd <= 0.0:
		var hit := _runwall_near(dir)
		if not hit.is_empty():
			wall_n = Vector3(hit["normal"].x, 0, hit["normal"].z).normalized()
			# run the way you were heading (or facing), along the wall
			var head := Vector3(velocity.x, 0, velocity.z)
			if dir.length() > 0.3:
				head = dir
			if head.length() < 0.5:
				head = Vector3(sin(face_yaw), 0, cos(face_yaw))
			var along := head - wall_n * head.dot(wall_n)
			if along.length() < 0.15:
				along = Vector3.UP.cross(wall_n)
			wall_along = along.normalized()
			wallrun_t = WALLRUN_TIME
			velocity.y = maxf(velocity.y, 2.5)
			if controlled and air_t > wallrun_said:
				FX.number(global_position + Vector3(0, 1.6, 0), "WALL-RUN", Color(0.7, 0.95, 1.0))
				wallrun_said = air_t + 99.0  # once per leap
			return true
	if queued == "jump":
		queued = ""
		if is_on_floor() or air_t < 0.15:
			velocity.y = JUMP_V
			if edge_d > 0.0:  # an auto-jump: carry right across the gap, slow pace or not
				var flat := Vector3(velocity.x, 0, velocity.z)
				var need := (edge_d + 1.5) / (2.0 * JUMP_V / GRAVITY)
				if flat.length() < need:
					var fwd := (dir if dir.length() > 0.3 else flat).normalized()
					velocity.x = fwd.x * need
					velocity.z = fwd.z * need
				edge_d = 0.0
			jumps_left = _jumps() - 1
			air_t = 0.2
			FX.puff(global_position + Vector3(0, 0.1, 0), Color(0.9, 0.88, 0.8), 6)
			return true
		if jumps_left > 0:
			jumps_left -= 1
			velocity.y = JUMP_V * 0.92
			FX.puff(global_position + Vector3(0, 0.3, 0), Color(1.0, 0.8, 0.9), 8)
			return true
	return false


## Running into a ledge between 0.3 m and 2.5 m high with room on top: climb onto it.
func _try_mantle(dir: Vector3) -> bool:
	var fwd := Vector3(dir.x, 0, dir.z).normalized()
	var chest := global_position + Vector3(0, 0.45, 0)
	var hit := _ray(chest, chest + fwd * 0.7)
	if hit.is_empty():
		hit = _ray(global_position + Vector3(0, 0.2, 0), global_position + Vector3(0, 0.2, 0) + fwd * 0.7)
		if hit.is_empty():
			return false
	var c: Node = hit["collider"]
	if c.is_in_group("noclimb") or absf((hit["normal"] as Vector3).y) > 0.5:
		return false
	var over: Vector3 = hit["position"] + fwd * 0.45
	var top := _ray(Vector3(over.x, global_position.y + 2.8, over.z), Vector3(over.x, global_position.y + 0.15, over.z))
	if top.is_empty():
		return false
	var h: float = top["position"].y - global_position.y
	if h < 0.3 or h > 2.5:
		return false
	var p: Vector3 = top["position"]
	if not _ray(p + Vector3(0, 0.1, 0), p + Vector3(0, 1.2, 0)).is_empty():
		return false  # no room to stand up there
	mantle_a = global_position
	mantle_b = p + Vector3(0, 0.05, 0) + fwd * 0.1
	mantle_len = 0.1 + h * 0.06
	mantle_t = mantle_len
	wallrun_t = 0.0
	jumps_left = _jumps()
	return true

## A roof edge ahead with a landing within a jump: true if it's worth jumping.
func _edge_ahead(dir: Vector3) -> bool:
	var fwd := Vector3(dir.x, 0, dir.z).normalized()
	var p := global_position
	if not _ray(p + fwd * 0.8 + Vector3(0, 0.4, 0), p + fwd * 0.8 + Vector3(0, -1.6, 0)).is_empty():
		return false  # the ground goes on
	for d in [3.0, 4.5, 6.0, 7.5]:
		var h := _ray(p + fwd * d + Vector3(0, 2.5, 0), p + fwd * d + Vector3(0, -4.0, 0))
		if not h.is_empty() and (h["normal"] as Vector3).y > 0.7:
			edge_d = d
			return true
	return false


## A tapestry (group "runwall") you've jumped at: touching it, or within reach in any direction.
func _runwall_near(dir: Vector3) -> Dictionary:
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		var o = c.get_collider()
		if o is Node and (o as Node).is_in_group("runwall"):
			return {"normal": c.get_normal(), "position": c.get_position()}
	var tries: Array = []
	if dir.length() > 0.3:
		var side := dir.cross(Vector3.UP).normalized()
		tries = [dir.normalized(), side, -side]
	for k in 8:
		tries.append(Vector3(sin(TAU * k / 8.0), 0, cos(TAU * k / 8.0)))
	var from := global_position + Vector3(0, 0.6, 0)
	for d in tries:
		var w := _ray(from, from + d * 1.2)
		if not w.is_empty() and (w["collider"] as Node).is_in_group("runwall"):
			return w
	return {}


## Zip lines (group "zip", metas "a" and "b"): run into the start and you're on.
func _zip_grab(dir: Vector3) -> bool:
	for z in get_tree().get_nodes_in_group("zip"):
		var a: Vector3 = z.get_meta("a")
		var b: Vector3 = z.get_meta("b")
		var d := Vector2(global_position.x - a.x, global_position.z - a.z).length()
		var dy := global_position.y - (a.y - 1.6)
		if d < 1.8 and dy > -4.6 and dy < 1.8 and (not controlled or dir.dot(Vector3(b.x - a.x, 0, b.z - a.z).normalized()) > 0.2):
			zip_a = a
			zip_b = b
			zip_u = 0.0
			wallrun_t = 0.0
			mantle_t = 0.0
			flow = 1.0
			if controlled:
				FX.number(global_position + Vector3(0, 1.8, 0), "ZIP!", Color(0.7, 0.95, 1.0))
				SFX.play("ui_tap", -4.0)
			return true
	return false


func _zip_ride(delta: float) -> bool:
	var length := zip_a.distance_to(zip_b)
	zip_u = minf(zip_u + delta * 20.0 / maxf(length, 1.0), 1.0)
	var on := zip_a.lerp(zip_b, zip_u) - Vector3(0, sin(zip_u * PI) * minf(length * 0.006, 0.6), 0)
	var along := (zip_b - zip_a).normalized()
	var want := on - Vector3(0, 1.6, 0)
	if global_position.distance_to(want) > 3.0 and zip_u > 0.1:
		zip_u = 1.0  # snagged on something: let go
	velocity = (want - global_position) / maxf(delta, 0.001)
	face_yaw = _yaw_of(Vector3(along.x, 0, along.z)) if not controlled else face_yaw
	var off := zip_u >= 1.0 or queued == "jump"
	if off:
		queued = ""
		zip_u = -1.0
		zip_cd = 1.2
		velocity = Vector3(along.x, 0, along.z).normalized() * speed * 1.6 + Vector3(0, 4.0, 0)
		air_t = 0.2
		jumps_left = _jumps()
	return true


# ---------- finisher ----------

func _find_finisher_target() -> Node3D:
	if state == S.KO:
		return null
	for e in _enemies():
		if e.is_alive() and e.is_staggered():
			var d: float = (e.global_position - global_position).length()
			if d < 2.6:
				return e
	if controlled:
		for e in _enemies():
			if e.can_takedown(self):
				return e
	return null


func _start_finisher() -> void:
	finisher_victim = finisher_target
	takedown = not finisher_victim.is_staggered()
	queued = ""
	state = S.FINISHER
	state_t = 0.0
	invuln = 1.0
	finisher_done = false
	face_yaw = _yaw_to(finisher_victim.global_position)
	model.rotation.y = face_yaw
	finisher_victim.begin_finisher()


func _state_finisher(delta: float) -> void:
	if is_instance_valid(finisher_victim):
		var to: Vector3 = finisher_victim.global_position - global_position
		to.y = 0.0
		if to.length() > 0.9:
			var k := 1.0 - exp(-14.0 * delta)
			velocity.x = lerpf(velocity.x, to.normalized().x * 8.0, k)
			velocity.z = lerpf(velocity.z, to.normalized().z * 8.0, k)
		else:
			_damp(delta, 20.0)
	if not finisher_done and state_t >= 0.38:
		finisher_done = true
		if is_instance_valid(finisher_victim):
			finisher_victim.finish(_forward())
		hp = minf(hp + 15.0, max_hp)
		health_changed.emit(hp, max_hp)
		combo += 1
		combo_timer = 2.5
		combo_changed.emit(combo)
		FX.number(global_position + Vector3(0, 1.6, 0), "TAKEDOWN" if takedown else "FINISHER  +15", Color(0.6, 0.9, 1.0) if takedown else Color(1.0, 0.85, 0.3), true)
		if controlled and not takedown:
			FX.hitstop(0.16, 0.05)
			FX.shake(0.6)
	if state_t >= 0.8:
		state = S.FREE


# ---------- helpers ----------

func _enemies() -> Array:
	return get_tree().get_nodes_in_group("enemies")


func _toys() -> Array:
	return get_tree().get_nodes_in_group("toys")


func _forward() -> Vector3:
	return Vector3(-sin(face_yaw), 0.0, -cos(face_yaw))


func _yaw_of(dir: Vector3) -> float:
	return atan2(-dir.x, -dir.z)


func _yaw_to(p: Vector3) -> float:
	return _yaw_of(p - global_position)


## Soft lock-on before an attack. The controlled toy only locks onto enemies in
## front of the camera, so it never swings round to face the screen; with no one
## there it attacks where the camera looks.
func _aim(max_dist: float) -> void:
	var t: Node3D = null
	if controlled and last_dir.length() > 0.3:
		# pushing the stick: hit the enemy that way, or swing that way
		t = _enemy_towards(last_dir, max_dist)
		if t == null:
			face_yaw = _yaw_of(last_dir)
			model.rotation.y = face_yaw
			return
	elif controlled and camera_rig:
		var cam_fwd: Vector3 = camera_rig.forward()
		var best_d := max_dist
		for e in _enemies():
			if not e.is_alive():
				continue
			var to: Vector3 = e.global_position - global_position
			to.y = 0.0
			var d := to.length()
			if d < best_d and (d < 0.6 or cam_fwd.dot(to / d) > 0.35):
				best_d = d
				t = e
		if t == null:
			face_yaw = camera_rig.yaw
			return
	else:
		t = _nearest_enemy(max_dist)
	if t:
		face_yaw = _yaw_to(t.global_position)
		model.rotation.y = face_yaw


## The nearest living enemy within 60 degrees of a direction (soft lock-on).
func _enemy_towards(d: Vector3, max_dist: float) -> Node3D:
	var f := Vector3(d.x, 0, d.z).normalized()
	var best: Node3D = null
	var best_score := INF
	for e in _enemies():
		if not e.is_alive():
			continue
		var to: Vector3 = e.global_position - global_position
		to.y = 0.0
		var dist := to.length()
		if dist > max_dist:
			continue
		var c := 1.0 if dist < 0.6 else f.dot(to / dist)
		if c < 0.5:
			continue
		var score := dist * (2.0 - c)  # near and straight ahead wins
		if score < best_score:
			best_score = score
			best = e
	return best


func _nearest_enemy(max_dist: float) -> Node3D:
	var best: Node3D = null
	var best_d := max_dist
	for e in _enemies():
		if not e.is_alive():
			continue
		var d: float = (e.global_position - global_position).length()
		if d < best_d:
			best_d = d
			best = e
	return best


# ---------- procedural animation ----------

func _animate(delta: float) -> void:
	var k := 1.0 - exp(-18.0 * delta)
	var spd := Vector2(velocity.x, velocity.z).length()
	var move := clampf(spd / speed, 0.0, 1.0) if state == S.FREE else 0.0
	anim_t += delta * (2.0 + 9.0 * move)
	var turn := 25.0 if state == S.FREE else 40.0
	var show_face := FACE_TILT if controlled and state == S.FREE and not is_blocking() else 0.0
	model.rotation.y = lerp_angle(model.rotation.y, face_yaw + show_face, 1.0 - exp(-turn * delta))

	if rig_anim and rig_anim.has_method("fight") and rig_anim.fight(self, delta, move):
		return  # Sheepy with one of his own weapons

	var piv := Vector3.ZERO
	var piv_y := hip
	var body_y := sin(anim_t * 1.0) * 0.006 + absf(sin(anim_t)) * 0.05 * move
	var arm_l := Vector3(sin(anim_t) * 0.7 * move, 0, -0.35)
	var arm_r := Vector3(-sin(anim_t) * 0.7 * move, 0, 0.35)
	var ear_x := 0.15 + 0.35 * move + sin(anim_t * 2.0) * 0.1 * move
	piv.x = -0.18 * move

	# a gun is carried low and ready; a long one in both paws
	var gun: int = Gadgets.weapons(kit_id)[weapon_i].get("gun", 0) if weapon_i < Gadgets.weapons(kit_id).size() else 0
	if gun > 0:
		arm_r = Vector3(0.95 + arm_r.x * 0.15, 0, 0.05)
	if gun > 1:
		arm_l = Vector3(1.1 + arm_l.x * 0.1, 0, 0.45)

	match state:
		S.ATTACK:
			var a := attack
			var swing := clampf((state_t - a["start"] * 0.5) / (a["start"] * 0.5 + a["active"]), 0.0, 1.0)
			var kind: String = a.get("type", "melee")
			if (_is_heavy(a) and kind != "shot") and state_t < a["start"]:
				arm_l = Vector3(-2.6, 0, -0.3)  # wind up overhead
				arm_r = Vector3(-2.6, 0, 0.3)
				piv.x = 0.2
			elif kind == "shot":
				arm_r = Vector3(1.57, 0, 0.0)  # arm out, aiming
				piv.y = 0.25
				if gun > 0:
					piv.y = 0.0
					arm_r.x += 0.5 * maxf(0.0, 1.0 - absf(state_t - a["start"] - 0.05) / 0.08) * (1.0 if gun == 1 else 0.2)  # it kicks
				if gun > 1:
					arm_l = Vector3(1.5, 0, 0.55)
			else:
				var reach := Vector3(1.7 * swing, 0, 0)
				match int(a["arm"]):
					0:
						arm_l = reach + Vector3(0, 0, -0.15)
					1:
						arm_r = reach + Vector3(0, 0, 0.15)
					2:
						arm_l = reach + Vector3(0, 0, 0.25)
						arm_r = reach + Vector3(0, 0, -0.25)
				piv.x = -0.35 * swing
				if kind == "slam":
					piv.x = -0.6 * swing
					piv_y = hip + (1.0 - swing) * 0.25
				elif int(a["arm"]) != 2:
					piv.y = (0.35 if int(a["arm"]) == 1 else -0.35) * swing
			ear_x = 0.6
		S.DODGE:
			piv.x = -TAU * clampf(state_t / DODGE_TIME, 0.0, 1.0)
			arm_l = Vector3(1.2, 0, -0.6)
			arm_r = Vector3(1.2, 0, 0.6)
			ear_x = 1.2
		S.HIT:
			piv.x = 0.35
			ear_x = -0.3
		S.FINISHER:
			piv.y = -TAU * clampf(state_t / 0.45, 0.0, 1.0)
			piv_y = hip + sin(clampf(state_t / 0.6, 0.0, 1.0) * PI) * 0.45
			arm_l = Vector3(0.4, 0, -1.2)
			arm_r = Vector3(0.4, 0, 1.2)
			ear_x = 1.0
		S.KO:
			piv.x = 1.45
			piv_y = hip * 0.6
			ear_x = -0.6
		S.ABILITY:
			var p := clampf(state_t / maxf(ability["dur"], 0.01), 0.0, 1.0)
			match ability.get("anim", "raise"):
				"lunge":
					piv.x = -0.7
					arm_l = Vector3(1.6, 0, -0.5)
					arm_r = Vector3(1.6, 0, 0.5)
				"spin":
					piv.y = -TAU * 2.0 * p
					arm_l = Vector3(0.3, 0, -1.4)
					arm_r = Vector3(0.3, 0, 1.4)
				"aim":
					arm_r = Vector3(1.57, 0, 0.0)
					if gun > 1:
						arm_l = Vector3(1.5, 0, 0.55)
				"throw":
					arm_r = Vector3(-2.4 + 4.0 * clampf(p * 2.5, 0.0, 1.0), 0, 0.2)
					piv.x = -0.2 * p
				"slam":
					var up := clampf(p * 2.0, 0.0, 1.0)
					arm_l = Vector3(-2.8 * up if p < 0.5 else 1.6, 0, -0.3)
					arm_r = Vector3(-2.8 * up if p < 0.5 else 1.6, 0, 0.3)
					piv_y = hip + (0.4 * up if p < 0.5 else 0.0)
				"leap":
					piv_y = hip + sin(clampf(state_t / 0.45, 0.0, 1.0) * PI) * 1.2
					piv.x = -0.5
					arm_l = Vector3(-1.5, 0, -0.6)
					arm_r = Vector3(-1.5, 0, 0.6)
				_:
					arm_l = Vector3(-2.6, 0, -0.5)
					arm_r = Vector3(-2.6, 0, 0.5)
			ear_x = 0.9
	if wallrun_t > 0.0 and state == S.FREE:
		# running along the wall: leaning away from it, feet on it, arms out for balance
		var n_loc: Vector3 = model.global_transform.basis.orthonormalized().inverse() * wall_n
		piv.x += 0.55 * n_loc.z
		piv.z -= 0.55 * n_loc.x
		arm_l = Vector3(sin(anim_t) * 0.9, 0, -1.1)
		arm_r = Vector3(-sin(anim_t) * 0.9, 0, 1.1)
		ear_x = 1.1
	if is_blocking():
		arm_l = Vector3(1.4, 0, 0.9)
		arm_r = Vector3(1.4, 0, -0.9)
		piv.x = -0.1
		ear_x = -0.2
	elif rig_anim:
		var o: Dictionary = rig_anim.pose(self, {"piv": piv, "y": piv_y, "l": arm_l, "r": arm_r}, delta)
		piv = o["piv"]
		piv_y = o["y"]
		arm_l = o["l"]
		arm_r = o["r"]
		if state == S.ATTACK and channels.has("claws"):
			k = 1.0 - exp(-40.0 * delta)  # claw swipes snap

	if state == S.DODGE or state == S.FINISHER or (state == S.ABILITY and ability.get("anim", "") == "spin"):
		pivot.rotation = piv  # spins need to be exact, not smoothed
	else:
		# after a full spin, wrap so it doesn't unwind backwards
		pivot.rotation.x = wrapf(pivot.rotation.x, -PI, PI)
		pivot.rotation.y = wrapf(pivot.rotation.y, -PI, PI)
		pivot.rotation = pivot.rotation.lerp(piv, k)
	pivot.position.y = lerpf(pivot.position.y, piv_y, k)
	body.position.y = -hip + body_y
	(arms[0] as Node3D).rotation = (arms[0] as Node3D).rotation.lerp(arm_l, k)
	(arms[1] as Node3D).rotation = (arms[1] as Node3D).rotation.lerp(arm_r, k)
	for i in ears.size():
		var ear: Node3D = ears[i]
		ear.rotation.x = lerpf(ear.rotation.x, ear_x + sin(anim_t * 1.3 + i) * 0.04, k * 0.6)


# ---------- Snowy's disguise ----------

func _update_disguise(delta: float) -> void:
	if state == S.ATTACK or state == S.ABILITY:
		disguise_break = 4.0
	disguise_break = maxf(disguise_break - delta, 0.0)
	var on := disguise_ok and disguise_break <= 0.0 and state != S.KO
	if on == disguised:
		return
	disguised = on
	if coat == null:
		coat = Node3D.new()
		var c := MeshInstance3D.new()
		var cm := CapsuleMesh.new()
		cm.radius = 0.3
		cm.height = 0.8
		c.mesh = cm
		c.material_override = Plush.fabric(Color(0.78, 0.9, 0.95))
		c.position = Vector3(0, 0.3, 0)
		coat.add_child(c)
		var g := MeshInstance3D.new()
		var gm := BoxMesh.new()
		gm.size = Vector3(0.3, 0.07, 0.06)
		g.mesh = gm
		var glass := StandardMaterial3D.new()
		glass.albedo_color = Color(0.4, 1.0, 0.6)
		glass.emission_enabled = true
		glass.emission = Color(0.3, 1.0, 0.55)
		g.material_override = glass
		g.position = Vector3(0, 0.78, -0.17)
		coat.add_child(g)
		body.add_child(coat)
	coat.visible = on
	FX.puff(global_position + Vector3(0, 0.7, 0), Color(0.9, 0.95, 1.0), 14)
	if controlled:
		FX.number(global_position + Vector3(0, 1.7, 0), "DISGUISED" if on else "DISGUISE BLOWN", Color(0.75, 0.9, 1.0), true)
