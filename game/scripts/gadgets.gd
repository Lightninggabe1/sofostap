extends RefCounted
## Gadgets, potions and spells: the moves that need more than a dash, a burst or a shot.
##
## Rocket rummages in his trash can, Little Bright mixes potions and Smanbow leafs through her
## spellbook: one of their ability slots is a BAG of moves. Each use takes the next one out, and
## the button shows what's coming. toy.gd hands any effect type it doesn't know to run() here.
##
## Effect types (an ability's "fx" entries):
##   beam    a straight line from the chest: hits everything along it (laser arms, frost lance)
##   turret  puts down a sentry bot that shoots the nearest soldier for a while
##   trap    puts down a trap that snaps shut on the first soldier to walk over it
##   flask   lobs a potion; where it lands it leaves a pool (heals, sleeps, burns or pulls)
##   chain   lightning that jumps from soldier to soldier
##   blink   a short teleport forward, with a burst where you leave and where you land
##   pull    yanks every soldier nearby in towards you

const ProjectileScript := preload("res://scripts/projectile.gd")

const CYAN := Color(0.36, 0.9, 1.0)
const RED := Color(1.0, 0.3, 0.25)
const STEEL := Color(0.75, 0.78, 0.85)
const GREEN := Color(0.45, 1.0, 0.55)
const PINK := Color(1.0, 0.55, 0.85)
const GOLD := Color(1.0, 0.85, 0.35)
const PURPLE := Color(0.7, 0.3, 1.0)
const ICE := Color(0.6, 0.88, 1.0)
const VIOLET := Color(0.55, 0.35, 1.0)

## What's in each bag, by slot (null keeps the kit's own ability). All the moves in one bag
## share a cooldown, so the button's timer reads the same whichever comes next.
const BAGS := {
	"rocket": [[
		{"name": "LASER ARMS", "desc": "A red laser beam from his robot arms. Burns through every soldier in a line.", "cd": 4.0, "dur": 0.55, "anim": "throw", "fx": [
			{"t": "beam", "at": 0.15, "length": 13.0, "width": 0.9, "dmg": 26.0, "stagger": 30.0, "color": RED, "ticks": 3, "interval": 0.08}]},
		{"name": "CHAINSAW", "desc": "Revs up and charges in, grinding everyone he reaches.", "cd": 4.0, "dur": 0.75, "anim": "lunge", "fx": [
			{"t": "dash", "at": 0.05, "dist": 5.0, "dmg": 10.0, "stagger": 16.0},
			{"t": "aoe", "at": 0.1, "radius": 1.8, "dmg": 7.0, "stagger": 10.0, "ticks": 6, "interval": 0.09, "color": STEEL}]},
		{"name": "BEAR TRAP", "desc": "Sets a trap. The first soldier to step on it is caught and held.", "cd": 4.0, "dur": 0.45, "anim": "throw", "fx": [
			{"t": "trap", "at": 0.15, "dist": 2.5, "radius": 1.6, "dmg": 30.0, "stagger": 50.0, "freeze": 3.0, "life": 14.0, "color": STEEL}]},
		{"name": "SENTRY BOT", "desc": "A little trash-can robot that shoots the nearest soldier for 7 seconds.", "cd": 4.0, "dur": 0.45, "anim": "throw", "fx": [
			{"t": "turret", "at": 0.15, "life": 7.0, "interval": 0.45, "range": 13.0, "dmg": 9.0, "stagger": 10.0, "color": CYAN}]},
	], [
		{"name": "ROBO ARMS", "desc": "Grabs everyone nearby and yanks them in, then spins.", "cd": 5.0, "dur": 0.7, "anim": "spin", "fx": [
			{"t": "pull", "at": 0.08, "radius": 6.5, "dmg": 6.0, "stagger": 20.0, "color": STEEL},
			{"t": "aoe", "at": 0.35, "radius": 2.4, "dmg": 14.0, "stagger": 22.0, "ticks": 2, "interval": 0.15, "color": Color(0.7, 0.75, 0.8)}]},
	]],
	"littlebright": [null, [
		{"name": "HEALING DRAUGHT", "desc": "Thrown at the friend who's hurt most. Leaves a pool that heals.", "cd": 5.0, "dur": 0.5, "anim": "throw", "fx": [
			{"t": "flask", "at": 0.15, "aim": "ally", "radius": 3.2, "life": 5.0, "interval": 0.5, "heal": 7.0, "color": GREEN}]},
		{"name": "SLEEP MIST", "desc": "Thrown at the soldiers. A pink mist puts them to sleep.", "cd": 5.0, "dur": 0.5, "anim": "throw", "fx": [
			{"t": "flask", "at": 0.15, "aim": "enemy", "radius": 3.0, "life": 4.0, "interval": 0.5, "sleep": 2.5, "color": PINK}]},
		{"name": "SWIFT TONIC", "desc": "Everyone near her runs faster and hits harder for 7 seconds.", "cd": 5.0, "dur": 0.5, "anim": "raise", "fx": [
			{"t": "buff", "at": 0.2, "heal": 10.0, "speed": 1.4, "dmg_mult": 1.2, "dur": 7.0, "allies": 7.0, "color": GOLD}]},
		{"name": "FIZZ BOMB", "desc": "Bursts on the soldiers, then fizzes and burns. They panic.", "cd": 5.0, "dur": 0.5, "anim": "throw", "fx": [
			{"t": "flask", "at": 0.15, "aim": "enemy", "radius": 2.8, "life": 2.5, "interval": 0.4, "dmg": 9.0, "stagger": 14.0, "burst": 22.0, "panic": 2.0, "color": Color(1.0, 0.6, 0.2)}]},
	]],
	"smanbow": [[
		{"name": "BLAST", "desc": "A big pink magic shot that explodes.", "cd": 3.5, "dur": 0.45, "anim": "raise", "fx": [
			{"t": "proj", "at": 0.15, "dmg": 22.0, "stagger": 28.0, "speed": 20.0, "radius": 1.6, "color": Color(1.0, 0.45, 0.7), "size": 0.14}]},
		{"name": "CHAIN BOLT", "desc": "Lightning that jumps from soldier to soldier, up to five.", "cd": 3.5, "dur": 0.45, "anim": "raise", "fx": [
			{"t": "chain", "at": 0.15, "range": 11.0, "hop": 6.0, "hops": 5, "dmg": 18.0, "stagger": 22.0, "color": Color(0.75, 0.6, 1.0)}]},
		{"name": "FROST LANCE", "desc": "A freezing beam. Everyone it touches turns to ice.", "cd": 3.5, "dur": 0.5, "anim": "raise", "fx": [
			{"t": "beam", "at": 0.15, "length": 14.0, "width": 1.0, "dmg": 20.0, "stagger": 25.0, "freeze": 2.0, "color": ICE}]},
		{"name": "GRAVITY WELL", "desc": "A dark orb that sucks soldiers into the middle and crushes them.", "cd": 3.5, "dur": 0.5, "anim": "raise", "fx": [
			{"t": "flask", "at": 0.15, "aim": "enemy", "orb": true, "radius": 4.0, "life": 3.0, "interval": 0.25, "dmg": 4.0, "stagger": 6.0, "pull": 7.0, "burst": 20.0, "color": PURPLE}]},
		{"name": "BLINK", "desc": "Teleports a few steps forward, blasting both where she left and where she lands.", "cd": 3.5, "dur": 0.4, "anim": "raise", "fx": [
			{"t": "blink", "at": 0.05, "dist": 7.0, "radius": 2.4, "dmg": 16.0, "stagger": 30.0, "launch": 4.0, "color": VIOLET}]},
	], null],
	# ---- everyone else: each keeps their own move ("own") and gains a few that fit them ----
	"ellen": [["own",
		{"name": "FLYING KNEE", "desc": "Leaps onto the nearest soldier knee-first.", "cd": 5.0, "dur": 0.7, "anim": "leap", "fx": [{"t": "leap", "at": 0.0, "range": 8.0}, {"t": "aoe", "at": 0.42, "radius": 1.8, "dmg": 26.0, "stagger": 45.0, "launch": 6.0, "color": PINK}]},
		{"name": "PALM STRIKE", "desc": "One step and a flat palm that sends a soldier flying.", "cd": 5.0, "dur": 0.5, "anim": "lunge", "fx": [{"t": "dash", "at": 0.05, "dist": 3.0, "dmg": 30.0, "stagger": 70.0, "launch": 10.0}]},
		{"name": "CRESCENT KICK", "desc": "A wide spinning kick that knocks back everyone round her.", "cd": 5.0, "dur": 0.55, "anim": "spin", "fx": [{"t": "aoe", "at": 0.15, "radius": 2.8, "dmg": 18.0, "stagger": 35.0, "launch": 5.0, "color": Color(1.0, 0.45, 0.7)}]},
	], null],
	"william": [["own",
		{"name": "SHADOW GRAB", "desc": "Dark hands drag every soldier nearby in to his fists.", "cd": 4.0, "dur": 0.6, "anim": "raise", "fx": [{"t": "pull", "at": 0.1, "radius": 7.0, "dmg": 10.0, "stagger": 25.0, "color": Color(0.7, 0.3, 1.0)}]},
		{"name": "DARK WAVE", "desc": "A wall of dark magic rolls out in a straight line.", "cd": 4.0, "dur": 0.55, "anim": "slam", "fx": [{"t": "beam", "at": 0.2, "length": 11.0, "width": 1.5, "dmg": 30.0, "stagger": 45.0, "color": Color(0.7, 0.3, 1.0)}]},
		{"name": "CURSE", "desc": "Soldiers round him freeze in fear and panic.", "cd": 4.0, "dur": 0.5, "anim": "raise", "fx": [{"t": "aoe", "at": 0.2, "radius": 4.0, "dmg": 8.0, "stagger": 20.0, "freeze": 1.2, "panic": 3.0, "color": Color(0.7, 0.3, 1.0)}]},
	], null],
	"sheepy": [null, [
		{"name": "DOUBLE TAP", "desc": "Pistol: two quick shots.", "cd": 4.0, "dur": 0.45, "anim": "throw", "fx": [{"t": "proj", "at": 0.1, "dmg": 16.0, "stagger": 18.0, "speed": 30.0, "color": Color(1, 0.9, 0.5), "size": 0.05}, {"t": "proj", "at": 0.25, "dmg": 16.0, "stagger": 18.0, "speed": 30.0, "color": Color(1, 0.9, 0.5), "size": 0.05}]},
		{"name": "SHOTGUN", "desc": "A wide blast of pellets: best up close.", "cd": 4.0, "dur": 0.5, "anim": "throw", "fx": [{"t": "proj", "at": 0.12, "count": 6, "spread": 0.16, "dmg": 9.0, "stagger": 14.0, "speed": 26.0, "color": Color(1, 0.9, 0.5), "size": 0.04}]},
		{"name": "RIFLE", "desc": "One long, hard-hitting shot through everyone in line.", "cd": 4.0, "dur": 0.6, "anim": "throw", "fx": [{"t": "beam", "at": 0.25, "length": 20.0, "width": 0.6, "dmg": 34.0, "stagger": 35.0, "color": Color(1, 0.9, 0.5)}]},
	]],
	"snowy": [["own",
		{"name": "ICICLE", "desc": "A spear of ice that freezes everyone in a line.", "cd": 3.5, "dur": 0.5, "anim": "throw", "fx": [{"t": "beam", "at": 0.15, "length": 11.0, "width": 0.8, "dmg": 14.0, "stagger": 15.0, "freeze": 1.8, "color": Color(0.6, 0.88, 1.0)}]},
		{"name": "SNOW SENTRY", "desc": "A little snowman that throws freezing snowballs for 6 seconds.", "cd": 3.5, "dur": 0.45, "anim": "throw", "fx": [{"t": "turret", "at": 0.15, "life": 6.0, "interval": 0.7, "range": 11.0, "dmg": 6.0, "stagger": 8.0, "freeze": 0.8, "look": "snow", "color": Color(0.6, 0.88, 1.0)}]},
		{"name": "ICE SLIDE", "desc": "Slides through on a sheet of ice, freezing who he hits.", "cd": 3.5, "dur": 0.6, "anim": "lunge", "fx": [{"t": "dash", "at": 0.05, "dist": 7.0, "dmg": 10.0, "stagger": 15.0}, {"t": "aoe", "at": 0.3, "radius": 1.8, "dmg": 4.0, "stagger": 5.0, "freeze": 1.5, "color": Color(0.6, 0.88, 1.0)}]},
	], null],
	"rudolph": [["own",
		{"name": "CLUSTER BOMB", "desc": "Three bombs at once, spread across the crowd.", "cd": 4.0, "dur": 0.5, "anim": "throw", "fx": [{"t": "proj", "at": 0.2, "count": 3, "spread": 0.4, "dmg": 20.0, "stagger": 30.0, "speed": 9.0, "lob": true, "radius": 1.9, "launch": 4.0, "color": Color(1.0, 0.55, 0.2), "size": 0.12}]},
		{"name": "STICKY MINE", "desc": "Plants a mine. It blows up under the first soldier to walk over it.", "cd": 4.0, "dur": 0.45, "anim": "throw", "fx": [{"t": "trap", "at": 0.15, "dist": 2.5, "radius": 2.6, "dmg": 45.0, "stagger": 60.0, "launch": 8.0, "life": 16.0, "look": "mine", "color": Color(1.0, 0.55, 0.2)}]},
		{"name": "FIREBOMB", "desc": "A bomb that leaves the ground burning.", "cd": 4.0, "dur": 0.5, "anim": "throw", "fx": [{"t": "flask", "at": 0.15, "aim": "enemy", "radius": 2.8, "life": 3.0, "interval": 0.4, "dmg": 8.0, "stagger": 10.0, "burst": 24.0, "bomb": true, "color": Color(1.0, 0.55, 0.2)}]},
	], null],
	"waddle": [["own",
		{"name": "FISH TOSS", "desc": "Flings three fish. Slippery, and they hurt.", "cd": 4.0, "dur": 0.45, "anim": "throw", "fx": [{"t": "proj", "at": 0.15, "count": 3, "spread": 0.3, "dmg": 12.0, "stagger": 16.0, "speed": 16.0, "color": Color(0.6, 0.75, 0.9), "size": 0.09}]},
		{"name": "STINK CLOUD", "desc": "A pong so bad soldiers inside it panic and choke.", "cd": 4.0, "dur": 0.5, "anim": "throw", "fx": [{"t": "flask", "at": 0.15, "aim": "enemy", "radius": 3.2, "life": 4.0, "interval": 0.5, "dmg": 5.0, "stagger": 6.0, "panic": 2.5, "burst": 6.0, "color": Color(0.55, 0.9, 0.25)}]},
	], null],
	"bruno": [["own",
		{"name": "BODY DROP", "desc": "Jumps up and lands with his whole weight.", "cd": 5.0, "dur": 0.8, "anim": "leap", "fx": [{"t": "leap", "at": 0.0, "range": 7.0}, {"t": "aoe", "at": 0.5, "radius": 3.2, "dmg": 30.0, "stagger": 70.0, "launch": 7.0, "color": Color(0.85, 0.7, 0.5)}]},
		{"name": "BONE TOSS", "desc": "Hurls an old bone. It knocks the target down.", "cd": 5.0, "dur": 0.45, "anim": "throw", "fx": [{"t": "proj", "at": 0.15, "dmg": 28.0, "stagger": 55.0, "speed": 16.0, "launch": 5.0, "color": Color(0.95, 0.92, 0.82), "size": 0.12}]},
	], null],
	"vanilia": [["own",
		{"name": "CARROT BOMB", "desc": "A huge carrot lobbed into the crowd. It explodes.", "cd": 3.5, "dur": 0.5, "anim": "throw", "fx": [{"t": "proj", "at": 0.15, "dmg": 26.0, "stagger": 35.0, "speed": 10.0, "lob": true, "radius": 2.2, "launch": 5.0, "color": Color(1.0, 0.5, 0.1), "size": 0.16}]},
		{"name": "CARROT VOLLEY", "desc": "Six carrots fired off one after another.", "cd": 3.5, "dur": 0.9, "anim": "throw", "fx": [{"t": "barrage", "at": 0.1, "count": 6, "interval": 0.1, "dmg": 11.0, "stagger": 12.0, "speed": 20.0, "color": Color(1.0, 0.5, 0.1), "size": 0.08}]},
		{"name": "GIANT CARROT", "desc": "One giant carrot thrown so hard it goes straight through a line.", "cd": 3.5, "dur": 0.55, "anim": "throw", "fx": [{"t": "beam", "at": 0.2, "length": 12.0, "width": 0.8, "dmg": 32.0, "stagger": 40.0, "color": Color(1.0, 0.5, 0.1)}]},
	], null],
	"snorlax": [["own",
		{"name": "ROLL", "desc": "Curls up and rolls over everything in the way.", "cd": 6.0, "dur": 0.8, "anim": "lunge", "fx": [{"t": "dash", "at": 0.05, "dist": 10.0, "dmg": 24.0, "stagger": 50.0, "launch": 7.0}]},
		{"name": "SNORE", "desc": "A snore so deep everyone round him falls asleep too.", "cd": 6.0, "dur": 0.7, "anim": "raise", "fx": [{"t": "aoe", "at": 0.3, "radius": 4.0, "dmg": 0.0, "stagger": 10.0, "freeze": 2.5, "color": Color(0.7, 0.75, 1.0)}]},
	], null],
	"edith": [["own",
		{"name": "THROWING STARS", "desc": "Three silent stars from the shadows.", "cd": 5.0, "dur": 0.45, "anim": "throw", "fx": [{"t": "proj", "at": 0.12, "count": 3, "spread": 0.18, "dmg": 14.0, "stagger": 14.0, "speed": 26.0, "color": Color(0.95, 0.95, 1.0), "size": 0.05}]},
		{"name": "SMOKE PELLET", "desc": "A puff of smoke: soldiers inside can't see and wander about.", "cd": 5.0, "dur": 0.45, "anim": "throw", "fx": [{"t": "flask", "at": 0.15, "aim": "enemy", "radius": 3.0, "life": 3.5, "interval": 0.5, "sleep": 1.6, "panic": 2.0, "color": Color(0.6, 0.6, 0.66)}]},
		{"name": "CLAW FLURRY", "desc": "A blur of claws on everyone right next to her.", "cd": 5.0, "dur": 0.6, "anim": "spin", "fx": [{"t": "aoe", "at": 0.1, "radius": 1.9, "dmg": 9.0, "stagger": 12.0, "ticks": 4, "interval": 0.1, "color": Color(0.95, 0.95, 1.0)}]},
	], null],
	"hedwig": [["own",
		{"name": "FEATHER DARTS", "desc": "A spray of sharp feathers.", "cd": 4.5, "dur": 0.45, "anim": "throw", "fx": [{"t": "proj", "at": 0.12, "count": 4, "spread": 0.15, "dmg": 11.0, "stagger": 12.0, "speed": 24.0, "color": Color(0.95, 0.95, 1.0), "size": 0.05}]},
		{"name": "SNATCH", "desc": "Swoops, grabs a soldier and drops them from a height.", "cd": 4.5, "dur": 0.75, "anim": "leap", "fx": [{"t": "leap", "at": 0.0, "range": 9.0}, {"t": "aoe", "at": 0.45, "radius": 1.4, "dmg": 28.0, "stagger": 50.0, "launch": 12.0, "color": Color(0.95, 0.95, 1.0)}]},
	], null],
	"paddington": [["own",
		{"name": "STICKY JAR", "desc": "A jar of marmalade on the ground: whoever steps in it is stuck.", "cd": 4.0, "dur": 0.45, "anim": "throw", "fx": [{"t": "trap", "at": 0.15, "dist": 2.5, "radius": 2.0, "dmg": 10.0, "stagger": 20.0, "freeze": 3.0, "life": 14.0, "look": "jar", "color": Color(1.0, 0.6, 0.15)}]},
		{"name": "HAT TOSS", "desc": "Flings his hat. Something heavy was hidden in it.", "cd": 4.0, "dur": 0.45, "anim": "throw", "fx": [{"t": "proj", "at": 0.15, "dmg": 24.0, "stagger": 40.0, "speed": 15.0, "launch": 4.0, "color": Color(0.95, 0.35, 0.35), "size": 0.14}]},
	], null],
	"haneda": [["own",
		{"name": "CLEAVER", "desc": "Her big kitchen cleaver, thrown hard. It cuts through a line.", "cd": 4.0, "dur": 0.5, "anim": "throw", "fx": [{"t": "beam", "at": 0.18, "length": 12.0, "width": 0.7, "dmg": 30.0, "stagger": 30.0, "color": Color(0.85, 0.9, 1.0)}]},
		{"name": "WASABI BOMB", "desc": "Too hot! Soldiers in the cloud panic and burn.", "cd": 4.0, "dur": 0.5, "anim": "throw", "fx": [{"t": "flask", "at": 0.15, "aim": "enemy", "radius": 2.8, "life": 3.0, "interval": 0.4, "dmg": 7.0, "stagger": 8.0, "panic": 2.0, "burst": 14.0, "color": Color(0.55, 0.85, 0.3)}]},
	], null],
	"thor": [["own",
		{"name": "LIGHTNING", "desc": "Lightning that jumps between soldiers.", "cd": 4.0, "dur": 0.5, "anim": "raise", "fx": [{"t": "chain", "at": 0.15, "range": 12.0, "hop": 6.5, "hops": 4, "dmg": 22.0, "stagger": 30.0, "freeze": 0.6, "color": Color(0.7, 0.85, 1.0)}]},
		{"name": "STORM CLOUD", "desc": "A small storm sits over the soldiers and keeps striking.", "cd": 4.0, "dur": 0.5, "anim": "raise", "fx": [{"t": "flask", "at": 0.15, "aim": "enemy", "orb": true, "radius": 3.4, "life": 4.0, "interval": 0.5, "dmg": 9.0, "stagger": 14.0, "color": Color(0.7, 0.85, 1.0)}]},
	], null],
	"sophie": [["own",
		{"name": "BARK", "desc": "A sharp bark that makes soldiers jump and back off.", "cd": 4.5, "dur": 0.45, "anim": "raise", "fx": [{"t": "aoe", "at": 0.15, "radius": 4.0, "dmg": 4.0, "stagger": 30.0, "panic": 2.5, "color": Color(0.95, 0.7, 0.4)}]},
		{"name": "FETCH", "desc": "Throws a stick. It bonks the first soldier it hits.", "cd": 4.5, "dur": 0.45, "anim": "throw", "fx": [{"t": "proj", "at": 0.15, "dmg": 18.0, "stagger": 35.0, "speed": 16.0, "color": Color(0.6, 0.42, 0.25), "size": 0.1}]},
	], null],
	"chockles": [["own",
		{"name": "STOMP", "desc": "Stamps so hard the ground shakes and soldiers stumble.", "cd": 6.0, "dur": 0.6, "anim": "slam", "fx": [{"t": "aoe", "at": 0.3, "radius": 4.0, "dmg": 18.0, "stagger": 50.0, "freeze": 1.0, "color": Color(0.85, 0.7, 0.5)}]},
		{"name": "ANTLER TOSS", "desc": "Scoops up everyone in front and throws them in the air.", "cd": 6.0, "dur": 0.6, "anim": "lunge", "fx": [{"t": "dash", "at": 0.05, "dist": 3.0, "dmg": 10.0, "stagger": 30.0}, {"t": "aoe", "at": 0.25, "radius": 2.4, "dmg": 20.0, "stagger": 60.0, "launch": 12.0, "color": Color(0.85, 0.7, 0.5)}]},
	], null],
	"flopsy": [["own",
		{"name": "BUNNY HOP", "desc": "Three little hops, kicking whoever's under her.", "cd": 4.5, "dur": 0.9, "anim": "leap", "fx": [{"t": "aoe", "at": 0.15, "radius": 1.8, "dmg": 10.0, "stagger": 20.0, "launch": 4.0, "color": PINK}, {"t": "aoe", "at": 0.45, "radius": 1.8, "dmg": 10.0, "stagger": 20.0, "launch": 4.0, "color": PINK}, {"t": "aoe", "at": 0.75, "radius": 2.2, "dmg": 16.0, "stagger": 30.0, "launch": 6.0, "color": PINK}]},
		{"name": "DROP KICK", "desc": "Both feet first, flying forward.", "cd": 4.5, "dur": 0.55, "anim": "lunge", "fx": [{"t": "dash", "at": 0.05, "dist": 6.0, "dmg": 24.0, "stagger": 45.0, "launch": 8.0}]},
	], null],
}


## Weapons: what's in a toy's hands. Picking one on the wheel changes the normal attack string
## (J), the heavy attack (K), the special move on U and the blade you see. "own" keeps the kit's.
const STEEL_SLASH := Color(0.85, 0.9, 1.0)
const WEAPONS := {
	"sheepy": [
		{"name": "TWIN BLADES", "look": "twin", "desc": "His own two short swords: quick cuts, and his pistol for the heavy.",
			"light": "own", "heavy": "own",
			"ability": {"name": "FLURRY", "desc": "A dash and a flurry of cuts.", "cd": 5.0, "dur": 0.5, "anim": "lunge", "fx": [{"t": "dash", "at": 0.05, "dist": 5.0, "dmg": 12.0, "stagger": 20.0}, {"t": "aoe", "at": 0.35, "radius": 2.0, "dmg": 10.0, "stagger": 14.0, "ticks": 2, "interval": 0.08, "color": STEEL_SLASH}]}},
		{"name": "DUAL KATANAS", "look": "katanas", "desc": "Two long, light blades. A fast five-cut string with a long reach.",
			"light": [
				{"dmg": 6.0, "stagger": 8.0, "start": 0.05, "active": 0.08, "recover": 0.13, "lunge": 2.8, "range": 1.95, "arm": 1},
				{"dmg": 6.0, "stagger": 8.0, "start": 0.05, "active": 0.08, "recover": 0.13, "lunge": 2.8, "range": 1.95, "arm": 0},
				{"dmg": 7.0, "stagger": 9.0, "start": 0.05, "active": 0.08, "recover": 0.13, "lunge": 2.8, "range": 1.95, "arm": 1},
				{"dmg": 7.0, "stagger": 9.0, "start": 0.05, "active": 0.08, "recover": 0.13, "lunge": 2.8, "range": 1.95, "arm": 0},
				{"dmg": 15.0, "stagger": 22.0, "start": 0.1, "active": 0.1, "recover": 0.3, "lunge": 4.5, "range": 2.1, "arm": 2, "knock": 4.0}],
			"heavy": {"dmg": 26.0, "stagger": 34.0, "start": 0.2, "active": 0.12, "recover": 0.34, "lunge": 7.0, "range": 2.1, "arm": 2, "knock": 5.0},
			"ability": {"name": "IAI SLASH", "desc": "Blinks past the line, both blades drawn. Everyone he passes is cut.", "cd": 5.0, "dur": 0.55, "anim": "lunge", "fx": [{"t": "dash", "at": 0.05, "dist": 9.0, "dmg": 28.0, "stagger": 35.0}, {"t": "aoe", "at": 0.4, "radius": 1.6, "dmg": 10.0, "stagger": 15.0, "color": STEEL_SLASH}]}},
		{"name": "GREATSWORD", "look": "greatsword", "desc": "A huge two-handed blade. Slow, heavy swings that knock soldiers over.",
			"light": [
				{"dmg": 22.0, "stagger": 38.0, "start": 0.22, "active": 0.14, "recover": 0.38, "lunge": 1.6, "range": 2.6, "arm": 1, "knock": 4.0},
				{"dmg": 24.0, "stagger": 42.0, "start": 0.24, "active": 0.14, "recover": 0.4, "lunge": 1.6, "range": 2.6, "arm": 0, "knock": 4.0},
				{"dmg": 42.0, "stagger": 85.0, "start": 0.34, "active": 0.16, "recover": 0.6, "lunge": 2.2, "range": 2.9, "arm": 2, "knock": 9.0}],
			"heavy": {"type": "slam", "dmg": 48.0, "stagger": 95.0, "start": 0.55, "active": 0.15, "recover": 0.6, "lunge": 1.0, "range": 3.2, "arm": 2, "knock": 10.0},
			"ability": {"name": "CLEAVE", "desc": "Brings the blade down so hard a shockwave runs along the ground.", "cd": 5.0, "dur": 0.7, "anim": "slam", "fx": [{"t": "beam", "at": 0.35, "length": 8.0, "width": 1.8, "dmg": 40.0, "stagger": 70.0, "launch": 6.0, "color": STEEL_SLASH}]}},
		{"name": "SCYTHE", "look": "scythe", "desc": "A long scythe. Every swing sweeps all the way round him.",
			"light": [
				{"type": "slam", "dmg": 11.0, "stagger": 14.0, "start": 0.12, "active": 0.12, "recover": 0.26, "lunge": 1.4, "range": 2.6, "arm": 1},
				{"type": "slam", "dmg": 11.0, "stagger": 14.0, "start": 0.12, "active": 0.12, "recover": 0.26, "lunge": 1.4, "range": 2.6, "arm": 0},
				{"type": "slam", "dmg": 22.0, "stagger": 30.0, "start": 0.18, "active": 0.14, "recover": 0.42, "lunge": 2.0, "range": 2.9, "arm": 2, "knock": 6.0}],
			"heavy": {"type": "slam", "dmg": 30.0, "stagger": 50.0, "start": 0.4, "active": 0.15, "recover": 0.5, "lunge": 1.0, "range": 3.5, "arm": 2, "knock": 7.0},
			"ability": {"name": "REAP", "desc": "Hooks every soldier nearby in, then sweeps them all.", "cd": 5.0, "dur": 0.8, "anim": "spin", "fx": [{"t": "pull", "at": 0.08, "radius": 6.0, "dmg": 6.0, "stagger": 20.0, "color": Color(0.6, 0.5, 0.75)}, {"t": "aoe", "at": 0.35, "radius": 3.0, "dmg": 14.0, "stagger": 25.0, "ticks": 3, "interval": 0.12, "color": Color(0.6, 0.5, 0.75)}]}},
		{"name": "RAPIER", "look": "rapier", "desc": "One thin, long blade. Fast pokes from further away than anyone else.",
			"light": [
				{"dmg": 8.0, "stagger": 10.0, "start": 0.05, "active": 0.08, "recover": 0.15, "lunge": 3.4, "range": 2.5, "arm": 1},
				{"dmg": 8.0, "stagger": 10.0, "start": 0.05, "active": 0.08, "recover": 0.15, "lunge": 3.4, "range": 2.5, "arm": 1},
				{"dmg": 9.0, "stagger": 11.0, "start": 0.05, "active": 0.08, "recover": 0.15, "lunge": 3.4, "range": 2.5, "arm": 1},
				{"dmg": 20.0, "stagger": 28.0, "start": 0.1, "active": 0.1, "recover": 0.3, "lunge": 5.0, "range": 2.7, "arm": 1, "knock": 4.0}],
			"heavy": {"dmg": 32.0, "stagger": 40.0, "start": 0.22, "active": 0.1, "recover": 0.3, "lunge": 8.0, "range": 2.8, "arm": 1, "knock": 5.0},
			"ability": {"name": "RIPOSTE", "desc": "En garde: for 4 seconds he takes less damage and hits much harder.", "cd": 5.0, "dur": 0.4, "anim": "raise", "fx": [{"t": "buff", "at": 0.15, "dr": 0.6, "dmg_mult": 1.6, "dur": 4.0, "color": STEEL_SLASH}]}},
	],
}


static func weapons(id: String) -> Array:
	return WEAPONS.get(id, [])


## Put weapon `look` in the toy's hands: removes what's there and builds the new blade(s).
static func dress_weapon(arms: Array, look: String, height := 1.0) -> void:
	if arms.size() < 2:
		return
	for arm in arms:
		for c in (arm as Node3D).get_children():
			if c is MeshInstance3D or c.name.begins_with("Weapon"):
				arm.remove_child(c)  # now, so the new one can take the name
				c.queue_free()
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color(0.84, 0.88, 0.96)
	steel.metallic = 0.9
	steel.roughness = 0.22
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.16, 0.12, 0.12)
	dark.roughness = 0.7
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color(0.95, 0.75, 0.3)
	gold.metallic = 0.8
	gold.roughness = 0.3
	var h := height
	var hold := func(arm: Node3D, side: float) -> Node3D:
		var w := Node3D.new()
		w.name = "Weapon"
		arm.add_child(w)
		w.position = Vector3(side * 0.05, -h * 0.22, -h * 0.05)
		return w
	match look:
		"twin":
			for k in 2:
				var w: Node3D = hold.call(arms[k], -1.0 if k == 0 else 1.0)
				_mesh(w, _box(Vector3(0.021, 0.049, 0.59) * h), steel, Vector3(0, 0, -h * 0.2))
				_mesh(w, _box(Vector3(0.1, 0.03, 0.03) * h), dark, Vector3(0, 0, h * 0.08))
		"katanas":
			for k in 2:
				var w: Node3D = hold.call(arms[k], -1.0 if k == 0 else 1.0)
				var blade := _mesh(w, _box(Vector3(0.016, 0.04, 0.8) * h), steel, Vector3(0, 0.03 * h, -h * 0.32))
				blade.rotation.x = 0.08  # a slight curve up
				_mesh(w, _cyl(0.045 * h, 0.045 * h, 0.012 * h, 10), gold, Vector3(0, 0, h * 0.09)).rotation.x = PI * 0.5
				_mesh(w, _box(Vector3(0.03, 0.03, 0.18) * h), dark, Vector3(0, 0, h * 0.19))
		"greatsword":
			var w: Node3D = hold.call(arms[1], 1.0)
			w.position.x = -0.06 * h  # held in front, between both paws
			_mesh(w, _box(Vector3(0.03, 0.14, 1.05) * h), steel, Vector3(0, 0, -h * 0.5))
			_mesh(w, _prism_tip(h), steel, Vector3(0, 0, -h * 1.06))
			_mesh(w, _box(Vector3(0.34, 0.05, 0.05) * h), gold, Vector3(0, 0, h * 0.04))
			_mesh(w, _box(Vector3(0.04, 0.04, 0.26) * h), dark, Vector3(0, 0, h * 0.18))
		"scythe":
			var w: Node3D = hold.call(arms[1], 1.0)
			w.rotation.x = -0.5  # the pole leans up and forward
			_mesh(w, _cyl(0.022 * h, 0.022 * h, 1.4 * h, 8), dark, Vector3(0, 0, -h * 0.35)).rotation.x = PI * 0.5
			var blade := _mesh(w, _box(Vector3(0.62, 0.1, 0.015) * h), steel, Vector3(-0.3 * h, 0, -h * 1.02))
			blade.rotation.z = -0.25
			_mesh(w, _box(Vector3(0.06, 0.06, 0.06) * h), gold, Vector3(0, 0, -h * 1.04))
		"rapier":
			var w: Node3D = hold.call(arms[1], 1.0)
			_mesh(w, _box(Vector3(0.012, 0.012, 0.95) * h), steel, Vector3(0, 0, -h * 0.42))
			var guard := _mesh(w, _ball(0.06 * h), gold, Vector3(0, 0, h * 0.06))
			guard.scale = Vector3(1, 1, 0.5)
			_mesh(w, _box(Vector3(0.025, 0.025, 0.12) * h), dark, Vector3(0, 0, h * 0.14))


static func _prism_tip(h: float) -> PrismMesh:
	var p := PrismMesh.new()
	p.size = Vector3(0.14 * h, 0.18 * h, 0.03 * h)
	return p


static func has_bag(id: String) -> bool:
	return BAGS.has(id) or WEAPONS.has(id)


## The moves in slot i's bag, or [] if that slot is a plain ability. "own" stands for the toy's
## own ability in that slot (toy.gd swaps it in: see Toy.bag_moves).
static func bag(id: String, i: int) -> Array:
	if not BAGS.has(id):
		return []
	var b = BAGS[id][i]
	return b if b != null else []


## Run one effect toy.gd doesn't know. Returns false if it isn't one of ours either.
static func run(t, fx: Dictionary) -> bool:
	match fx["t"]:
		"beam":
			var ticks: int = fx.get("ticks", 1)
			for k in ticks:
				t.get_tree().create_timer(fx.get("interval", 0.0) * k).timeout.connect(_beam.bind(t, fx, k == 0))
		"turret":
			_turret(t, fx)
		"trap":
			_trap(t, fx)
		"flask":
			_flask(t, fx)
		"chain":
			_chain(t, fx)
		"blink":
			_blink(t, fx)
		"pull":
			_pull(t, fx)
		_:
			return false
	return true


# ---------- helpers ----------

static func _hit(t, e, fx: Dictionary, dir: Vector3, mult := 1.0) -> void:
	if not is_instance_valid(e) or not e.is_alive():
		return
	if fx.get("panic", 0.0) > 0.0:
		e.panic(fx["panic"])
	var dmg: float = fx.get("dmg", 0.0) * mult * (t.buff_dmg if is_instance_valid(t) else 1.0)
	e.take_hit(dmg, fx.get("stagger", 0.0), dir, true, {"source": t if is_instance_valid(t) else null,
		"launch": fx.get("launch", 0.0), "freeze": fx.get("freeze", 0.0), "quiet": dmg <= 0.0})


static func _alive(t, at: Vector3, r: float) -> Array:
	var out: Array = []
	for e in t.get_tree().get_nodes_in_group("enemies"):
		if e.is_alive():
			var d: Vector3 = e.global_position - at
			d.y = 0.0
			if d.length() < r:
				out.append(e)
	return out


static func _scene(t) -> Node:
	return t.get_tree().current_scene


static func _glow(c: Color, energy := 3.0, alpha := 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(c, alpha)
	if alpha < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = energy
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


static func _mesh(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	mi.position = pos
	return mi


static func _box(s: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = s
	return b


static func _cyl(rt: float, rb: float, h: float, sides := 12) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = rt
	c.bottom_radius = rb
	c.height = h
	c.radial_segments = sides
	c.rings = 1
	return c


static func _ball(r: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 12
	s.rings = 6
	return s


## Where a thrown thing should land: on the nearest soldier, the most hurt friend, or ahead.
static func _aim_spot(t, aim: String, reach: float) -> Vector3:
	if aim == "ally":
		var best = null
		var worst := 0.98
		for o in t.get_tree().get_nodes_in_group("toys"):
			if o.is_down() or (o.global_position - t.global_position).length() > reach:
				continue
			var frac: float = o.hp / o.max_hp
			if frac < worst:
				worst = frac
				best = o
		if best != null:
			return best.global_position
		return t.global_position + t._forward() * 1.5
	var e = t._nearest_enemy(reach)
	if e != null:
		return e.global_position
	return t.global_position + t._forward() * 6.0


# ---------- beam: laser arms, frost lance ----------

static func _beam(t, fx: Dictionary, first: bool) -> void:
	if not is_instance_valid(t) or not t.is_inside_tree():
		return
	var fwd: Vector3 = t._forward()
	var e0 = t._nearest_enemy(fx["length"])
	if e0 != null:
		var to: Vector3 = e0.global_position - t.global_position
		to.y = 0.0
		if to.length() > 0.1 and to.normalized().dot(fwd) > 0.5:
			fwd = to.normalized()  # snap onto a soldier roughly in front
			t.face_yaw = t._yaw_of(fwd)
	var a: Vector3 = t.global_position + Vector3(0, 0.85, 0) + fwd * 0.5
	var length: float = fx["length"]
	# stop at walls
	var ray := PhysicsRayQueryParameters3D.create(a, a + fwd * length)
	ray.exclude = [t.get_rid()]
	ray.collision_mask = 1
	var hit: Dictionary = t.get_world_3d().direct_space_state.intersect_ray(ray)
	if not hit.is_empty() and not (hit["collider"] in t.get_tree().get_nodes_in_group("enemies")):
		length = maxf((hit["position"] - a).length(), 1.0)
	var col: Color = fx.get("color", RED)
	# the beam: a bright core and a soft glow round it
	var root := Node3D.new()
	_scene(t).add_child(root)
	root.global_position = a + fwd * length * 0.5
	root.look_at(a + fwd * length, Vector3.UP)
	var core := _mesh(root, _box(Vector3(0.09, 0.09, length)), _glow(Color(1, 1, 1).lerp(col, 0.35), 6.0), Vector3.ZERO)
	var halo := _mesh(root, _box(Vector3(0.32, 0.32, length)), _glow(col, 2.5, 0.45), Vector3.ZERO)
	var tw := root.create_tween()
	tw.set_parallel(true)
	tw.tween_property(core, "scale", Vector3(0.1, 0.1, 1), 0.35)
	tw.tween_property(halo, "scale", Vector3(0.1, 0.1, 1), 0.35)
	tw.chain().tween_callback(root.queue_free)
	FX.flash(a, col, 3.0, 4.0, 0.15)
	if first:
		SFX.at("el_ice" if fx.has("freeze") else "shoot", a, -4.0)
	var w: float = fx.get("width", 0.8)
	var mult := 1.0 / float(fx.get("ticks", 1))
	for e in t.get_tree().get_nodes_in_group("enemies"):
		if not e.is_alive():
			continue
		var rel: Vector3 = e.global_position + Vector3(0, 0.6, 0) - a
		var along := rel.dot(fwd)
		if along < 0.0 or along > length:
			continue
		var side := rel - fwd * along
		side.y = 0.0
		if side.length() < w:
			_hit(t, e, fx, fwd * 3.0, mult)
			FX.burst(e.global_position + Vector3(0, 0.7, 0), "ice" if fx.has("freeze") else "fire")


# ---------- turret: Rocket's sentry bot ----------

static func _turret(t, fx: Dictionary) -> void:
	var right: Vector3 = t._forward().cross(Vector3.UP)
	var root := Node3D.new()
	_scene(t).add_child(root)
	root.global_position = t.global_position + t._forward() * 1.2 + right * 0.8
	var col: Color = fx.get("color", CYAN)
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.34, 0.37, 0.44)
	dark.metallic = 0.6
	dark.roughness = 0.4
	# a little trash-can robot: a bin body, a domed lid with an eye, a gun on top, three legs
	_mesh(root, _cyl(0.24, 0.2, 0.5), dark, Vector3(0, 0.45, 0))
	_mesh(root, _ball(0.24), dark, Vector3(0, 0.7, 0))
	var head := Node3D.new()
	root.add_child(head)
	head.position = Vector3(0, 0.78, 0)
	_mesh(head, _box(Vector3(0.08, 0.08, 0.5)), dark, Vector3(0, 0.05, -0.25))
	_mesh(head, _ball(0.06), _glow(col, 5.0), Vector3(0, 0.06, -0.2))
	for k in 3:
		var a := TAU * k / 3.0
		var leg := _mesh(root, _box(Vector3(0.05, 0.45, 0.05)), dark, Vector3(cos(a) * 0.2, 0.2, sin(a) * 0.2))
		leg.rotation = Vector3(sin(a) * 0.4, 0, -cos(a) * 0.4)
	var ring := _mesh(root, _cyl(0.5, 0.5, 0.02, 24), _glow(col, 2.0, 0.35), Vector3(0, 0.02, 0))
	var glow := OmniLight3D.new()
	glow.light_color = col
	glow.light_energy = 1.0
	glow.omni_range = 3.0
	root.add_child(glow)
	glow.position.y = 0.9
	root.scale = Vector3(1, 0.05, 1)
	var pop := root.create_tween()
	pop.tween_property(root, "scale", Vector3.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	FX.puff(root.global_position + Vector3(0, 0.3, 0), Color(0.6, 0.62, 0.7), 10, 0.06)
	SFX.at("poof", root.global_position, -4.0)
	MFX.label(root.global_position + Vector3(0, 1.3, 0), "SENTRY ONLINE", col, 44)
	var timer := Timer.new()
	timer.wait_time = fx.get("interval", 0.5)
	root.add_child(timer)
	var left := [fx.get("life", 6.0)]
	timer.timeout.connect(func() -> void:
		left[0] -= timer.wait_time
		ring.rotation.y += 0.6
		if left[0] <= 0.0 or not is_instance_valid(t):
			var tw := root.create_tween()
			tw.tween_property(root, "scale", Vector3(1, 0.05, 1), 0.15)
			tw.tween_callback(root.queue_free)
			FX.puff(root.global_position + Vector3(0, 0.4, 0), Color(0.6, 0.62, 0.7), 8, 0.06)
			timer.stop()
			return
		var best = null
		var bd: float = fx.get("range", 12.0)
		for e in root.get_tree().get_nodes_in_group("enemies"):
			if e.is_alive():
				var d: float = (e.global_position - root.global_position).length()
				if d < bd:
					bd = d
					best = e
		if best == null:
			return
		var to: Vector3 = best.global_position - root.global_position
		to.y = 0.0
		head.look_at(head.global_position + to, Vector3.UP)
		var p = ProjectileScript.new()
		p.source = t
		p.dmg = fx["dmg"] * t.buff_dmg
		p.stagger = fx["stagger"]
		p.color = col
		p.size = 0.05
		p.el = "ice" if fx.get("look", "") == "snow" else "gun"
		p.freeze = fx.get("freeze", 0.0)
		p.size = 0.1 if fx.get("look", "") == "snow" else 0.05
		p.vel = to.normalized() * (18.0 if fx.get("look", "") == "snow" else 30.0)
		root.get_tree().current_scene.add_child(p)
		p.global_position = head.global_position + to.normalized() * 0.4
		FX.flash(p.global_position, col, 2.0, 2.5, 0.08))
	timer.start()


# ---------- trap: Rocket's bear trap ----------

static func _trap(t, fx: Dictionary) -> void:
	var root := Node3D.new()
	_scene(t).add_child(root)
	root.global_position = t.global_position + t._forward() * fx.get("dist", 2.0)
	root.global_position.y = t.global_position.y + 0.02
	var col: Color = fx.get("color", STEEL)
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color(0.62, 0.64, 0.7)
	steel.metallic = 0.8
	steel.roughness = 0.3
	_mesh(root, _cyl(0.45, 0.45, 0.06, 16), steel, Vector3(0, 0.03, 0))
	var jaws: Array = []
	for s in [-1.0, 1.0]:
		var hinge := Node3D.new()
		root.add_child(hinge)
		hinge.position = Vector3(0, 0.06, 0)
		var jaw := _mesh(hinge, _box(Vector3(0.9, 0.04, 0.42)), steel, Vector3(0, 0, s * 0.21))
		for k in 5:
			_mesh(jaw, _box(Vector3(0.05, 0.12, 0.05)), steel, Vector3(-0.36 + k * 0.18, 0.06, s * 0.19))
		hinge.rotation.x = s * 1.3  # wide open
		jaws.append([hinge, s])
	var blink := _mesh(root, _ball(0.05), _glow(Color(1.0, 0.3, 0.2), 4.0), Vector3(0, 0.1, 0))
	FX.puff(root.global_position + Vector3(0, 0.2, 0), Color(0.6, 0.62, 0.7), 6, 0.05)
	SFX.at("poof", root.global_position, -6.0)
	var timer := Timer.new()
	timer.wait_time = 0.1
	root.add_child(timer)
	var left := [fx.get("life", 12.0)]
	timer.timeout.connect(func() -> void:
		left[0] -= 0.1
		blink.visible = fmod(left[0], 0.8) < 0.4
		if left[0] <= 0.0:
			root.queue_free()
			return
		var near: Array = _alive(t, root.global_position, fx.get("radius", 1.5)) if is_instance_valid(t) else []
		if near.is_empty():
			return
		timer.stop()
		for j in jaws:
			var tw := root.create_tween()
			tw.tween_property(j[0], "rotation:x", 0.0, 0.06)
		FX.shake(0.3)
		SFX.at("block", root.global_position, 0.0)
		MFX.label(root.global_position + Vector3(0, 1.4, 0), "SNAP!", col, 64)
		FX.burst(root.global_position + Vector3(0, 0.5, 0), "dust", true)
		for e in near:
			_hit(t, e, fx, Vector3.ZERO)
		var gone := root.create_tween()
		gone.tween_interval(fx.get("freeze", 2.0))
		gone.tween_property(root, "scale", Vector3(1, 0.05, 1), 0.2)
		gone.tween_callback(root.queue_free))
	timer.start()


# ---------- flask: potions (and Smanbow's gravity orb) ----------

static func _flask(t, fx: Dictionary) -> void:
	var col: Color = fx.get("color", GREEN)
	var goal := _aim_spot(t, fx.get("aim", "enemy"), 14.0)
	var start: Vector3 = t.global_position + Vector3(0, 1.0, 0) + t._forward() * 0.4
	var flask := Node3D.new()
	_scene(t).add_child(flask)
	flask.global_position = start
	if fx.get("orb", false):
		_mesh(flask, _ball(0.22), _glow(col, 4.0), Vector3.ZERO)
		_mesh(flask, _ball(0.12), _glow(Color(0.05, 0.0, 0.1), 0.0), Vector3.ZERO)
	else:
		var glass := StandardMaterial3D.new()
		glass.albedo_color = Color(0.9, 0.95, 1.0, 0.35)
		glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		glass.roughness = 0.05
		_mesh(flask, _ball(0.15), glass, Vector3.ZERO)
		_mesh(flask, _ball(0.12), _glow(col, 2.5), Vector3(0, -0.02, 0))
		_mesh(flask, _cyl(0.05, 0.06, 0.16, 8), glass, Vector3(0, 0.18, 0))
		_mesh(flask, _cyl(0.06, 0.05, 0.06, 8), _glow(Color(0.55, 0.38, 0.25), 0.0), Vector3(0, 0.28, 0))
	var light := OmniLight3D.new()
	light.light_color = col
	light.light_energy = 1.2
	light.omni_range = 2.0
	flask.add_child(light)
	var flight := clampf(Vector2(goal.x - start.x, goal.z - start.z).length() / 12.0, 0.3, 0.9)
	var tw := flask.create_tween()
	tw.tween_method(func(u: float) -> void:
		var p := start.lerp(goal, u)
		p.y = lerpf(start.y, goal.y + 0.1, u) + sin(u * PI) * 2.2
		flask.global_position = p
		flask.rotation.z = u * 8.0, 0.0, 1.0, flight)
	tw.tween_callback(func() -> void:
		var at := flask.global_position
		flask.queue_free()
		_pool(t, fx, Vector3(at.x, goal.y, at.z)))
	SFX.at("throw", start, -6.0)


## Where a potion lands: a glowing pool that works on whoever stands in it.
static func _pool(t, fx: Dictionary, at: Vector3) -> void:
	if not is_instance_valid(t):
		return
	var col: Color = fx.get("color", GREEN)
	var r: float = fx.get("radius", 3.0)
	FX.burst(at + Vector3(0, 0.4, 0), "magic", true)
	FX.ring(at + Vector3(0, 0.05, 0), r, col)
	SFX.at("poof" if not fx.get("orb", false) else "el_dark", at, -2.0)
	if fx.get("burst", 0.0) > 0.0:
		for e in _alive(t, at, r):
			var d: Vector3 = e.global_position - at
			d.y = 0.0
			_hit(t, e, {"dmg": fx["burst"], "stagger": 30.0, "panic": fx.get("panic", 0.0)}, d.normalized() * 4.0)
	var root := Node3D.new()
	_scene(t).add_child(root)
	root.global_position = at + Vector3(0, 0.04, 0)
	var disc := _mesh(root, _cyl(r, r, 0.03, 32), _glow(col, 1.4, 0.2 if fx.get("orb", false) else 0.32), Vector3.ZERO)
	var rim := _mesh(root, _cyl(r, r, 0.05, 32), _glow(col, 3.0, 0.0), Vector3.ZERO)
	rim.visible = false
	var fog := CPUParticles3D.new()
	fog.mesh = _ball(0.25)
	fog.material_override = _glow(col, 1.5, 0.35)
	fog.amount = 18
	fog.lifetime = 1.4
	fog.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	fog.emission_sphere_radius = r * 0.8
	fog.direction = Vector3.UP
	fog.spread = 20.0
	fog.gravity = Vector3(0, 0.6, 0)
	fog.initial_velocity_min = 0.2
	fog.initial_velocity_max = 0.6
	fog.scale_amount_min = 0.6
	fog.scale_amount_max = 1.6
	root.add_child(fog)
	fog.position.y = 0.3
	if fx.get("orb", false):
		var core := _mesh(root, _ball(0.5), _glow(Color(0.08, 0.0, 0.15), 0.0), Vector3(0, 1.0, 0))
		var halo := _mesh(root, _ball(0.75), _glow(col, 3.0, 0.4), Vector3(0, 1.0, 0))
		var spin := core.create_tween().set_loops()
		spin.tween_property(halo, "scale", Vector3.ONE * 1.25, 0.25)
		spin.tween_property(halo, "scale", Vector3.ONE, 0.25)
	var light := OmniLight3D.new()
	light.light_color = col
	light.light_energy = 1.5
	light.omni_range = r + 1.5
	root.add_child(light)
	light.position.y = 1.0
	var timer := Timer.new()
	timer.wait_time = fx.get("interval", 0.5)
	root.add_child(timer)
	var left := [fx.get("life", 4.0)]
	var slept := {}
	timer.timeout.connect(func() -> void:
		left[0] -= timer.wait_time
		disc.rotation.y += 0.3
		if left[0] <= 0.0 or not is_instance_valid(t):
			timer.stop()
			fog.emitting = false
			var tw := root.create_tween()
			tw.tween_property(disc, "scale", Vector3(0.05, 1, 0.05), 0.4)
			tw.tween_interval(1.0)
			tw.tween_callback(root.queue_free)
			return
		var c := root.global_position
		if fx.has("heal"):
			for o in root.get_tree().get_nodes_in_group("toys"):
				if o.is_down():
					continue
				var d: Vector3 = o.global_position - c
				d.y = 0.0
				if d.length() < r and o.hp < o.max_hp:
					o.apply_buff({"heal": fx["heal"], "color": col})
		for e in _alive(t, c, r):
			var d: Vector3 = e.global_position - c
			d.y = 0.0
			if fx.has("sleep") and not slept.has(e):
				slept[e] = true
				_hit(t, e, {"dmg": 0.0, "stagger": 0.0, "freeze": fx["sleep"]}, Vector3.ZERO)
				MFX.label(e.global_position + Vector3(0, 1.6, 0), "Zzz", col, 56, 1.2, 1.6)
			if fx.has("pull"):
				# drag them towards the middle; the closer they get, the harder it squeezes
				var inward: Vector3 = -d.normalized() * fx["pull"] * clampf(d.length() / r, 0.3, 1.0)
				_hit(t, e, fx, inward)
			elif fx.get("dmg", 0.0) > 0.0:
				_hit(t, e, fx, d.normalized() * 1.0))
	timer.start()


# ---------- chain: Smanbow's chain bolt ----------

static func _chain(t, fx: Dictionary) -> void:
	var col: Color = fx.get("color", VIOLET)
	var first = t._nearest_enemy(fx.get("range", 10.0))
	var from: Vector3 = t.global_position + Vector3(0, 1.0, 0) + t._forward() * 0.4
	if first == null:
		MFX.bolt(from, from + t._forward() * 5.0 + Vector3(0, -0.6, 0), col)
		return
	t.face_yaw = t._yaw_to(first.global_position)
	var hit: Array = []
	var cur = first
	var mult := 1.0
	for k in int(fx.get("hops", 4)):
		if cur == null:
			break
		var to: Vector3 = cur.global_position + Vector3(0, 0.8, 0)
		MFX.bolt(from, to, col)
		FX.flash(to, col, 2.5, 3.0, 0.12)
		_hit(t, cur, fx, (to - from).normalized() * 2.0, mult)
		hit.append(cur)
		from = to
		mult *= 0.85  # each jump a little weaker
		var nxt = null
		var bd: float = fx.get("hop", 6.0)
		for e in t.get_tree().get_nodes_in_group("enemies"):
			if e.is_alive() and not hit.has(e):
				var d: float = (e.global_position - cur.global_position).length()
				if d < bd:
					bd = d
					nxt = e
		cur = nxt
	SFX.at("el_magic", t.global_position, -3.0)
	if hit.size() >= 3:
		MFX.label(first.global_position + Vector3(0, 2.0, 0), "CHAIN x%d" % hit.size(), col, 56)


# ---------- blink: Smanbow's short teleport ----------

static func _blink(t, fx: Dictionary) -> void:
	var col: Color = fx.get("color", VIOLET)
	var fwd: Vector3 = t._forward()
	var a: Vector3 = t.global_position
	var dist: float = fx.get("dist", 6.0)
	var ray := PhysicsRayQueryParameters3D.create(a + Vector3(0, 0.6, 0), a + Vector3(0, 0.6, 0) + fwd * dist)
	ray.exclude = [t.get_rid()]
	var hit: Dictionary = t.get_world_3d().direct_space_state.intersect_ray(ray)
	if not hit.is_empty():
		dist = maxf((hit["position"] - (a + Vector3(0, 0.6, 0))).length() - 0.7, 0.0)
	var b := a + fwd * dist
	for p in [a, b]:
		FX.ring(p + Vector3(0, 0.05, 0), fx.get("radius", 2.0), col)
		FX.burst(p + Vector3(0, 0.6, 0), "dark", true)
		for e in _alive(t, p, fx.get("radius", 2.0)):
			var d: Vector3 = e.global_position - p
			d.y = 0.0
			_hit(t, e, fx, d.normalized() * 4.0)
	t.global_position = b
	t.velocity = Vector3.ZERO
	t.invuln = maxf(t.invuln, 0.35)
	SFX.at("dodge", b + Vector3(0, 0.5, 0), -2.0)


# ---------- pull: Rocket's robo arms grab everyone in reach ----------

static func _pull(t, fx: Dictionary) -> void:
	var col: Color = fx.get("color", STEEL)
	var c: Vector3 = t.global_position
	for e in _alive(t, c, fx.get("radius", 6.0)):
		var d: Vector3 = e.global_position - c
		d.y = 0.0
		if d.length() < 1.2:
			continue
		MFX.bolt(c + Vector3(0, 0.9, 0), e.global_position + Vector3(0, 0.8, 0), col, 0.25)
		_hit(t, e, fx, -d.normalized() * clampf(d.length() * 2.2, 4.0, 13.0))
	FX.ring(c + Vector3(0, 0.05, 0), fx.get("radius", 6.0), col)
	SFX.at("swing_heavy", c, -4.0)
