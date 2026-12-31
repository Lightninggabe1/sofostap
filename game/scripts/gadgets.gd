extends RefCounted
## Gadgets, potions and spells: the moves that need more than a dash, a burst or a shot.
##
## Every toy has a choice on each key, picked on the gear wheel (gear_wheel.gd): MOVES is the
## library, LOADOUTS says who can pick what, WEAPONS what each toy holds. Squadmates the AI plays
## work through their whole list. toy.gd hands any effect type it doesn't know to run() here.
##
## Effect types (an ability's "fx" entries):
##   beam    a straight line from the chest: hits everything along it (laser arms, frost lance)
##   turret  puts down a sentry bot that shoots the nearest soldier for a while
##   trap    puts down a trap that snaps shut on the first soldier to walk over it
##   flask   lobs a potion; where it lands it leaves a pool (heals, sleeps, burns or pulls)
##   chain   lightning that jumps from soldier to soldier
##   blink   a short teleport forward, with a burst where you leave and where you land
##   pull    yanks every soldier nearby in towards you
##   wave    a crescent of light that flies ahead and cuts everyone it passes (moon_wave.gd)
##   study   Paddington finds the weak point of everyone in reach (research.gd); ring draws the circle closing in
##   volley  a string of aimed rounds, the studied first (research.gd)
##   hook    harpoon lines into soldiers, and them dragged in (rounds.gd);  blast  two fish at once out of Waddle
##   feed    fish into Waddle's tummy (larder.gd)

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

## Every move a toy can pick on the gear wheel, by name. LOADOUTS says who gets what.
const MOVES := {
	"LASER ARMS": {"name": "LASER ARMS", "desc": "A red laser beam from his robot arms. Burns through every soldier in a line.", "cd": 4.0, "dur": 0.55, "anim": "throw", "fx": [
			{"t": "beam", "at": 0.15, "length": 13.0, "width": 0.9, "dmg": 26.0, "stagger": 30.0, "color": RED, "ticks": 3, "interval": 0.08}]},
	"CHAINSAW": {"name": "CHAINSAW", "desc": "Revs up and charges in, grinding everyone he reaches.", "cd": 4.0, "dur": 0.75, "anim": "lunge", "fx": [
			{"t": "dash", "at": 0.05, "dist": 5.0, "dmg": 10.0, "stagger": 16.0},
			{"t": "aoe", "at": 0.1, "radius": 1.8, "dmg": 7.0, "stagger": 10.0, "ticks": 6, "interval": 0.09, "color": STEEL}]},
	"BEAR TRAP": {"name": "BEAR TRAP", "desc": "Sets a trap. The first soldier to step on it is caught and held.", "cd": 4.0, "dur": 0.45, "anim": "throw", "fx": [
			{"t": "trap", "at": 0.15, "dist": 2.5, "radius": 1.6, "dmg": 30.0, "stagger": 50.0, "freeze": 3.0, "life": 14.0, "color": STEEL}]},
	"SENTRY BOT": {"name": "SENTRY BOT", "desc": "A little trash-can robot that shoots the nearest soldier for 7 seconds.", "cd": 4.0, "dur": 0.45, "anim": "throw", "fx": [
			{"t": "turret", "at": 0.15, "life": 7.0, "interval": 0.45, "range": 13.0, "dmg": 9.0, "stagger": 10.0, "color": CYAN}]},
	"ROBO ARMS": {"name": "ROBO ARMS", "desc": "Grabs everyone nearby and yanks them in, then spins.", "cd": 5.0, "dur": 0.7, "anim": "spin", "fx": [
			{"t": "pull", "at": 0.08, "radius": 6.5, "dmg": 6.0, "stagger": 20.0, "color": STEEL},
			{"t": "aoe", "at": 0.35, "radius": 2.4, "dmg": 14.0, "stagger": 22.0, "ticks": 2, "interval": 0.15, "color": Color(0.7, 0.75, 0.8)}]},
	"HEALING DRAUGHT": {"name": "HEALING DRAUGHT", "desc": "Thrown at the friend who's hurt most. Leaves a pool that heals.", "cd": 5.0, "dur": 0.5, "anim": "throw", "fx": [
			{"t": "flask", "at": 0.15, "aim": "ally", "radius": 3.2, "life": 5.0, "interval": 0.5, "heal": 7.0, "color": GREEN}]},
	"SLEEP MIST": {"name": "SLEEP MIST", "desc": "Thrown at the soldiers. A pink mist puts them to sleep.", "cd": 5.0, "dur": 0.5, "anim": "throw", "fx": [
			{"t": "flask", "at": 0.15, "aim": "enemy", "radius": 3.0, "life": 4.0, "interval": 0.5, "sleep": 2.5, "color": PINK}]},
	"SWIFT TONIC": {"name": "SWIFT TONIC", "desc": "Everyone near her runs faster and hits harder for 7 seconds.", "cd": 5.0, "dur": 0.5, "anim": "raise", "fx": [
			{"t": "buff", "at": 0.2, "heal": 10.0, "speed": 1.4, "dmg_mult": 1.2, "dur": 7.0, "allies": 7.0, "color": GOLD}]},
	"FIZZ BOMB": {"name": "FIZZ BOMB", "desc": "Bursts on the soldiers, then fizzes and burns. They panic.", "cd": 5.0, "dur": 0.5, "anim": "throw", "fx": [
			{"t": "flask", "at": 0.15, "aim": "enemy", "radius": 2.8, "life": 2.5, "interval": 0.4, "dmg": 9.0, "stagger": 14.0, "burst": 22.0, "panic": 2.0, "color": Color(1.0, 0.6, 0.2)}]},
	"BLAST": {"name": "BLAST", "desc": "A big pink magic shot that explodes.", "cd": 3.5, "dur": 0.45, "anim": "raise", "fx": [
			{"t": "proj", "at": 0.15, "dmg": 22.0, "stagger": 28.0, "speed": 20.0, "radius": 1.6, "color": Color(1.0, 0.45, 0.7), "size": 0.14}]},
	"CHAIN BOLT": {"name": "CHAIN BOLT", "desc": "Lightning that jumps from soldier to soldier, up to five.", "cd": 3.5, "dur": 0.45, "anim": "raise", "fx": [
			{"t": "chain", "at": 0.15, "range": 11.0, "hop": 6.0, "hops": 5, "dmg": 18.0, "stagger": 22.0, "color": Color(0.75, 0.6, 1.0)}]},
	"FROST LANCE": {"name": "FROST LANCE", "desc": "A freezing beam. Everyone it touches turns to ice.", "cd": 3.5, "dur": 0.5, "anim": "raise", "fx": [
			{"t": "beam", "at": 0.15, "length": 14.0, "width": 1.0, "dmg": 20.0, "stagger": 25.0, "freeze": 2.0, "color": ICE}]},
	"GRAVITY WELL": {"name": "GRAVITY WELL", "desc": "A dark orb that sucks soldiers into the middle and crushes them.", "cd": 3.5, "dur": 0.5, "anim": "raise", "fx": [
			{"t": "flask", "at": 0.15, "aim": "enemy", "orb": true, "radius": 4.0, "life": 3.0, "interval": 0.25, "dmg": 4.0, "stagger": 6.0, "pull": 7.0, "burst": 20.0, "color": PURPLE}]},
	"BLINK": {"name": "BLINK", "desc": "Teleports a few steps forward, blasting both where she left and where she lands.", "cd": 3.5, "dur": 0.4, "anim": "raise", "fx": [
			{"t": "blink", "at": 0.05, "dist": 7.0, "radius": 2.4, "dmg": 16.0, "stagger": 30.0, "launch": 4.0, "color": VIOLET}]},
	"FLYING KNEE": {"name": "FLYING KNEE", "desc": "Leaps onto the nearest soldier knee-first.", "cd": 5.0, "dur": 0.7, "anim": "leap", "fx": [{"t": "leap", "at": 0.0, "range": 8.0}, {"t": "aoe", "at": 0.42, "radius": 1.8, "dmg": 26.0, "stagger": 45.0, "launch": 6.0, "color": PINK}]},
	"PALM STRIKE": {"name": "PALM STRIKE", "desc": "One step and a flat palm that sends a soldier flying.", "cd": 5.0, "dur": 0.5, "anim": "lunge", "fx": [{"t": "dash", "at": 0.05, "dist": 3.0, "dmg": 30.0, "stagger": 70.0, "launch": 10.0}]},
	"CRESCENT KICK": {"name": "CRESCENT KICK", "desc": "A wide spinning kick that knocks back everyone round her.", "cd": 5.0, "dur": 0.55, "anim": "spin", "fx": [{"t": "aoe", "at": 0.15, "radius": 2.8, "dmg": 18.0, "stagger": 35.0, "launch": 5.0, "color": Color(1.0, 0.45, 0.7)}]},
	"SHADOW GRAB": {"name": "SHADOW GRAB", "desc": "Dark hands drag every soldier nearby in to his fists.", "cd": 4.0, "dur": 0.6, "anim": "raise", "fx": [{"t": "pull", "at": 0.1, "radius": 7.0, "dmg": 10.0, "stagger": 25.0, "color": Color(0.7, 0.3, 1.0)}]},
	"DARK WAVE": {"name": "DARK WAVE", "desc": "A wall of dark magic rolls out in a straight line.", "cd": 4.0, "dur": 0.55, "anim": "slam", "fx": [{"t": "beam", "at": 0.2, "length": 11.0, "width": 1.5, "dmg": 30.0, "stagger": 45.0, "color": Color(0.7, 0.3, 1.0)}]},
	"CURSE": {"name": "CURSE", "desc": "Soldiers round him freeze in fear and panic.", "cd": 4.0, "dur": 0.5, "anim": "raise", "fx": [{"t": "aoe", "at": 0.2, "radius": 4.0, "dmg": 8.0, "stagger": 20.0, "freeze": 1.2, "panic": 3.0, "color": Color(0.7, 0.3, 1.0)}]},
	"DOUBLE TAP": {"name": "DOUBLE TAP", "desc": "Pistol: two quick shots.", "cd": 4.0, "dur": 0.45, "anim": "throw", "fx": [{"t": "proj", "at": 0.1, "dmg": 16.0, "stagger": 18.0, "speed": 30.0, "color": Color(1, 0.9, 0.5), "size": 0.05}, {"t": "proj", "at": 0.25, "dmg": 16.0, "stagger": 18.0, "speed": 30.0, "color": Color(1, 0.9, 0.5), "size": 0.05}]},
	"SHOTGUN": {"name": "SHOTGUN", "desc": "A wide blast of pellets: best up close.", "cd": 4.0, "dur": 0.5, "anim": "throw", "fx": [{"t": "proj", "at": 0.12, "count": 6, "spread": 0.16, "dmg": 9.0, "stagger": 14.0, "speed": 26.0, "color": Color(1, 0.9, 0.5), "size": 0.04}]},
	"RIFLE": {"name": "RIFLE", "desc": "One long, hard-hitting shot through everyone in line.", "cd": 4.0, "dur": 0.6, "anim": "throw", "fx": [{"t": "beam", "at": 0.25, "length": 20.0, "width": 0.6, "dmg": 34.0, "stagger": 35.0, "color": Color(1, 0.9, 0.5)}]},
	"ICICLE": {"name": "ICICLE", "desc": "A spear of ice that freezes everyone in a line.", "cd": 3.5, "dur": 0.5, "anim": "throw", "fx": [{"t": "beam", "at": 0.15, "length": 11.0, "width": 0.8, "dmg": 14.0, "stagger": 15.0, "freeze": 1.8, "color": Color(0.6, 0.88, 1.0)}]},
	"SNOW SENTRY": {"name": "SNOW SENTRY", "desc": "A little snowman that throws freezing snowballs for 6 seconds.", "cd": 3.5, "dur": 0.45, "anim": "throw", "fx": [{"t": "turret", "at": 0.15, "life": 6.0, "interval": 0.7, "range": 11.0, "dmg": 6.0, "stagger": 8.0, "freeze": 0.8, "look": "snow", "color": Color(0.6, 0.88, 1.0)}]},
	"ICE SLIDE": {"name": "ICE SLIDE", "desc": "Slides through on a sheet of ice, freezing who he hits.", "cd": 3.5, "dur": 0.6, "anim": "lunge", "fx": [{"t": "dash", "at": 0.05, "dist": 7.0, "dmg": 10.0, "stagger": 15.0}, {"t": "aoe", "at": 0.3, "radius": 1.8, "dmg": 4.0, "stagger": 5.0, "freeze": 1.5, "color": Color(0.6, 0.88, 1.0)}]},
	"CLUSTER BOMB": {"name": "CLUSTER BOMB", "desc": "Three bombs at once, spread across the crowd.", "cd": 4.0, "dur": 0.5, "anim": "throw", "fx": [{"t": "proj", "at": 0.2, "count": 3, "spread": 0.4, "dmg": 20.0, "stagger": 30.0, "speed": 9.0, "lob": true, "radius": 1.9, "launch": 4.0, "color": Color(1.0, 0.55, 0.2), "size": 0.12}]},
	"STICKY MINE": {"name": "STICKY MINE", "desc": "Plants a mine. It blows up under the first soldier to walk over it.", "cd": 4.0, "dur": 0.45, "anim": "throw", "fx": [{"t": "trap", "at": 0.15, "dist": 2.5, "radius": 2.6, "dmg": 45.0, "stagger": 60.0, "launch": 8.0, "life": 16.0, "look": "mine", "color": Color(1.0, 0.55, 0.2)}]},
	"FIREBOMB": {"name": "FIREBOMB", "desc": "A bomb that leaves the ground burning.", "cd": 4.0, "dur": 0.5, "anim": "throw", "fx": [{"t": "flask", "at": 0.15, "aim": "enemy", "radius": 2.8, "life": 3.0, "interval": 0.4, "dmg": 8.0, "stagger": 10.0, "burst": 24.0, "bomb": true, "color": Color(1.0, 0.55, 0.2)}]},
	"FISH TOSS": {"name": "FISH TOSS", "desc": "Flings three fish. Slippery, and they hurt.", "cd": 4.0, "dur": 0.45, "anim": "throw", "fx": [{"t": "proj", "at": 0.15, "count": 3, "spread": 0.3, "dmg": 12.0, "stagger": 16.0, "speed": 16.0, "color": Color(0.6, 0.75, 0.9), "size": 0.09}]},
	"STINK CLOUD": {"name": "STINK CLOUD", "desc": "A stench so bad soldiers inside it panic and choke.", "cd": 4.0, "dur": 0.5, "anim": "throw", "fx": [{"t": "flask", "at": 0.15, "aim": "enemy", "radius": 3.2, "life": 4.0, "interval": 0.5, "dmg": 5.0, "stagger": 6.0, "panic": 2.5, "burst": 6.0, "gas": true, "color": Color(0.36, 0.38, 0.15)}]},
	"BODY DROP": {"name": "BODY DROP", "desc": "Jumps up and lands with his whole weight.", "cd": 5.0, "dur": 0.8, "anim": "leap", "fx": [{"t": "leap", "at": 0.0, "range": 7.0}, {"t": "aoe", "at": 0.5, "radius": 3.2, "dmg": 30.0, "stagger": 70.0, "launch": 7.0, "color": Color(0.85, 0.7, 0.5)}]},
	"BONE TOSS": {"name": "BONE TOSS", "desc": "Hurls an old bone. It knocks the target down.", "cd": 5.0, "dur": 0.45, "anim": "throw", "fx": [{"t": "proj", "at": 0.15, "dmg": 28.0, "stagger": 55.0, "speed": 16.0, "launch": 5.0, "color": Color(0.95, 0.92, 0.82), "size": 0.12}]},
	"CARROT BOMB": {"name": "CARROT BOMB", "desc": "A huge carrot lobbed into the crowd. It explodes.", "cd": 3.5, "dur": 0.5, "anim": "throw", "fx": [{"t": "proj", "at": 0.15, "dmg": 26.0, "stagger": 35.0, "speed": 10.0, "lob": true, "radius": 2.2, "launch": 5.0, "color": Color(1.0, 0.5, 0.1), "size": 0.16}]},
	"CARROT VOLLEY": {"name": "CARROT VOLLEY", "desc": "Six carrots fired off one after another.", "cd": 3.5, "dur": 0.9, "anim": "throw", "fx": [{"t": "barrage", "at": 0.1, "count": 6, "interval": 0.1, "dmg": 11.0, "stagger": 12.0, "speed": 20.0, "color": Color(1.0, 0.5, 0.1), "size": 0.08}]},
	"GIANT CARROT": {"name": "GIANT CARROT", "desc": "One giant carrot thrown so hard it goes straight through a line.", "cd": 3.5, "dur": 0.55, "anim": "throw", "fx": [{"t": "beam", "at": 0.2, "length": 12.0, "width": 0.8, "dmg": 32.0, "stagger": 40.0, "color": Color(1.0, 0.5, 0.1)}]},
	"ROLL": {"name": "ROLL", "desc": "Curls up and rolls over everything in the way.", "cd": 6.0, "dur": 0.8, "anim": "lunge", "fx": [{"t": "dash", "at": 0.05, "dist": 10.0, "dmg": 24.0, "stagger": 50.0, "launch": 7.0}]},
	"SNORE": {"name": "SNORE", "desc": "A snore so deep everyone round him falls asleep too.", "cd": 6.0, "dur": 0.7, "anim": "raise", "fx": [{"t": "aoe", "at": 0.3, "radius": 4.0, "dmg": 0.0, "stagger": 10.0, "freeze": 2.5, "color": Color(0.7, 0.75, 1.0)}]},
	"THROWING STARS": {"name": "THROWING STARS", "desc": "Three silent stars from the shadows.", "cd": 5.0, "dur": 0.45, "anim": "throw", "fx": [{"t": "proj", "at": 0.12, "count": 3, "spread": 0.18, "dmg": 14.0, "stagger": 14.0, "speed": 26.0, "color": Color(0.95, 0.95, 1.0), "size": 0.05}]},
	"SMOKE PELLET": {"name": "SMOKE PELLET", "desc": "A puff of smoke: soldiers inside can't see and wander about.", "cd": 5.0, "dur": 0.45, "anim": "throw", "fx": [{"t": "flask", "at": 0.15, "aim": "enemy", "radius": 3.0, "life": 3.5, "interval": 0.5, "sleep": 1.6, "panic": 2.0, "color": Color(0.6, 0.6, 0.66)}]},
	"CLAW FLURRY": {"name": "CLAW FLURRY", "desc": "A blur of claws on everyone right next to her.", "cd": 5.0, "dur": 0.6, "anim": "spin", "fx": [{"t": "aoe", "at": 0.1, "radius": 1.9, "dmg": 9.0, "stagger": 12.0, "ticks": 4, "interval": 0.1, "color": Color(0.95, 0.95, 1.0)}]},
	"FEATHER DARTS": {"name": "FEATHER DARTS", "desc": "A spray of sharp feathers.", "cd": 4.5, "dur": 0.45, "anim": "throw", "fx": [{"t": "proj", "at": 0.12, "count": 4, "spread": 0.15, "dmg": 11.0, "stagger": 12.0, "speed": 24.0, "color": Color(0.95, 0.95, 1.0), "size": 0.05}]},
	"SNATCH": {"name": "SNATCH", "desc": "Swoops, grabs a soldier and drops them from a height.", "cd": 4.5, "dur": 0.75, "anim": "leap", "fx": [{"t": "leap", "at": 0.0, "range": 9.0}, {"t": "aoe", "at": 0.45, "radius": 1.4, "dmg": 28.0, "stagger": 50.0, "launch": 12.0, "color": Color(0.95, 0.95, 1.0)}]},
	"STICKY JAR": {"name": "STICKY JAR", "desc": "A jar of marmalade on the ground: whoever steps in it is stuck.", "cd": 4.0, "dur": 0.45, "anim": "throw", "fx": [{"t": "trap", "at": 0.15, "dist": 2.5, "radius": 2.0, "dmg": 10.0, "stagger": 20.0, "freeze": 3.0, "life": 14.0, "look": "jar", "color": Color(1.0, 0.6, 0.15)}]},
	"HAT TOSS": {"name": "HAT TOSS", "desc": "Flings his hat. Something heavy was hidden in it.", "cd": 4.0, "dur": 0.45, "anim": "throw", "fx": [{"t": "proj", "at": 0.15, "dmg": 24.0, "stagger": 40.0, "speed": 15.0, "launch": 4.0, "color": Color(0.95, 0.35, 0.35), "size": 0.14}]},
	"CLEAVER": {"name": "CLEAVER", "desc": "Her big kitchen cleaver, thrown hard. It cuts through a line.", "cd": 4.0, "dur": 0.5, "anim": "throw", "fx": [{"t": "beam", "at": 0.18, "length": 12.0, "width": 0.7, "dmg": 30.0, "stagger": 30.0, "color": Color(0.85, 0.9, 1.0)}]},
	"WASABI BOMB": {"name": "WASABI BOMB", "desc": "Too hot! Soldiers in the cloud panic and burn.", "cd": 4.0, "dur": 0.5, "anim": "throw", "fx": [{"t": "flask", "at": 0.15, "aim": "enemy", "radius": 2.8, "life": 3.0, "interval": 0.4, "dmg": 7.0, "stagger": 8.0, "panic": 2.0, "burst": 14.0, "color": Color(0.55, 0.85, 0.3)}]},
	"LIGHTNING": {"name": "LIGHTNING", "desc": "Lightning that jumps between soldiers.", "cd": 4.0, "dur": 0.5, "anim": "raise", "fx": [{"t": "chain", "at": 0.15, "range": 12.0, "hop": 6.5, "hops": 4, "dmg": 22.0, "stagger": 30.0, "freeze": 0.6, "color": Color(0.7, 0.85, 1.0)}]},
	"STORM CLOUD": {"name": "STORM CLOUD", "desc": "A small storm sits over the soldiers and keeps striking.", "cd": 4.0, "dur": 0.5, "anim": "raise", "fx": [{"t": "flask", "at": 0.15, "aim": "enemy", "orb": true, "radius": 3.4, "life": 4.0, "interval": 0.5, "dmg": 9.0, "stagger": 14.0, "color": Color(0.7, 0.85, 1.0)}]},
	"BARK": {"name": "BARK", "desc": "A sharp bark that makes soldiers jump and back off.", "cd": 4.5, "dur": 0.45, "anim": "raise", "fx": [{"t": "aoe", "at": 0.15, "radius": 4.0, "dmg": 4.0, "stagger": 30.0, "panic": 2.5, "color": Color(0.95, 0.7, 0.4)}]},
	"FETCH": {"name": "FETCH", "desc": "Throws a stick. It bonks the first soldier it hits.", "cd": 4.5, "dur": 0.45, "anim": "throw", "fx": [{"t": "proj", "at": 0.15, "dmg": 18.0, "stagger": 35.0, "speed": 16.0, "color": Color(0.6, 0.42, 0.25), "size": 0.1}]},
	"STOMP": {"name": "STOMP", "desc": "Stamps so hard the ground shakes and soldiers stumble.", "cd": 6.0, "dur": 0.6, "anim": "slam", "fx": [{"t": "aoe", "at": 0.3, "radius": 4.0, "dmg": 18.0, "stagger": 50.0, "freeze": 1.0, "color": Color(0.85, 0.7, 0.5)}]},
	"ANTLER TOSS": {"name": "ANTLER TOSS", "desc": "Scoops up everyone in front and throws them in the air.", "cd": 6.0, "dur": 0.6, "anim": "lunge", "fx": [{"t": "dash", "at": 0.05, "dist": 3.0, "dmg": 10.0, "stagger": 30.0}, {"t": "aoe", "at": 0.25, "radius": 2.4, "dmg": 20.0, "stagger": 60.0, "launch": 12.0, "color": Color(0.85, 0.7, 0.5)}]},
	"BUNNY HOP": {"name": "BUNNY HOP", "desc": "Three little hops, kicking whoever's under her.", "cd": 4.5, "dur": 0.9, "anim": "leap", "fx": [{"t": "aoe", "at": 0.15, "radius": 1.8, "dmg": 10.0, "stagger": 20.0, "launch": 4.0, "color": PINK}, {"t": "aoe", "at": 0.45, "radius": 1.8, "dmg": 10.0, "stagger": 20.0, "launch": 4.0, "color": PINK}, {"t": "aoe", "at": 0.75, "radius": 2.2, "dmg": 16.0, "stagger": 30.0, "launch": 6.0, "color": PINK}]},
	"DROP KICK": {"name": "DROP KICK", "desc": "Both feet first, flying forward.", "cd": 4.5, "dur": 0.55, "anim": "lunge", "fx": [{"t": "dash", "at": 0.05, "dist": 6.0, "dmg": 24.0, "stagger": 45.0, "launch": 8.0}]},
	"FOCUS": {"name": "FOCUS", "desc": "One deep breath: for 6 seconds she hits harder and moves faster.", "cd": 9.0, "dur": 0.4, "anim": "raise", "fx": [{"t": "buff", "at": 0.2, "color": PINK, "dmg_mult": 1.4, "speed": 1.25, "dur": 6.0}]},
	"KI WAVE": {"name": "KI WAVE", "desc": "Pushes both palms out: a wave of force rolls down the line.", "cd": 5.0, "dur": 0.5, "anim": "throw", "fx": [{"t": "beam", "at": 0.18, "length": 11.0, "width": 1.2, "dmg": 24.0, "stagger": 40.0, "color": PINK, "launch": 4.0}]},
	"BATTLE CRY": {"name": "BATTLE CRY", "desc": "A karate shout. Friends nearby fight harder; soldiers flinch.", "cd": 12.0, "dur": 0.5, "anim": "raise", "fx": [{"t": "buff", "at": 0.2, "color": PINK, "dmg_mult": 1.25, "dur": 6.0, "allies": 7.0}, {"t": "aoe", "at": 0.15, "radius": 3.5, "dmg": 0.0, "stagger": 25.0, "color": PINK, "panic": 1.5}]},
	"CALM BREATH": {"name": "CALM BREATH", "desc": "Steadies herself and gets some health back.", "cd": 12.0, "dur": 0.6, "anim": "raise", "fx": [{"t": "buff", "at": 0.2, "color": GREEN, "heal": 30.0}]},
	"MOONLIGHT KICK": {"name": "MOONLIGHT KICK", "desc": "Leaps sky-high and comes down heel-first on the crowd.", "dur": 1.2, "anim": "leap", "fx": [{"t": "leap", "at": 0.0, "range": 11.0}, {"t": "aoe", "at": 0.5, "radius": 4.2, "dmg": 70.0, "stagger": 100.0, "color": Color(1.0, 0.85, 0.3), "launch": 10.0}]},
	"HAYMAKER": {"name": "HAYMAKER", "desc": "One huge swinging punch that sends a soldier flying.", "cd": 5.0, "dur": 0.55, "anim": "lunge", "fx": [{"t": "dash", "at": 0.05, "dist": 3.0, "dmg": 40.0, "stagger": 80.0, "launch": 11.0}]},
	"GROUND POUND": {"name": "GROUND POUND", "desc": "Jumps on the nearest soldier, both fists first.", "cd": 5.0, "dur": 0.8, "anim": "leap", "fx": [{"t": "leap", "at": 0.0, "range": 8.0}, {"t": "aoe", "at": 0.45, "radius": 2.8, "dmg": 32.0, "stagger": 60.0, "color": PURPLE, "launch": 6.0}]},
	"DOUBLE FIST": {"name": "DOUBLE FIST", "desc": "Swings both fists round: everyone next to him gets hit twice.", "cd": 5.0, "dur": 0.6, "anim": "spin", "fx": [{"t": "aoe", "at": 0.15, "radius": 2.4, "dmg": 16.0, "stagger": 30.0, "color": PURPLE, "ticks": 2.0, "interval": 0.18, "launch": 4.0}]},
	"SHADOW STEP": {"name": "SHADOW STEP", "desc": "Melts into shadow and steps out further on, punching where he lands.", "cd": 5.0, "dur": 0.4, "anim": "raise", "fx": [{"t": "blink", "at": 0.05, "dist": 6.0, "radius": 2.2, "dmg": 20.0, "stagger": 35.0, "color": PURPLE}]},
	"DARK MOON": {"name": "DARK MOON", "desc": "A black moon drops on the soldiers, drags them in and crushes them.", "dur": 1.0, "anim": "raise", "fx": [{"t": "flask", "at": 0.15, "aim": "enemy", "radius": 5.0, "life": 3.5, "interval": 0.25, "color": PURPLE, "orb": true, "dmg": 8.0, "stagger": 10.0, "pull": 9.0, "burst": 50.0}]},
	"SHEEP CHARGE": {"name": "SHEEP CHARGE", "desc": "Head down, horns first: charges through the line.", "cd": 5.0, "dur": 0.6, "anim": "lunge", "fx": [{"t": "dash", "at": 0.05, "dist": 8.0, "dmg": 22.0, "stagger": 45.0, "launch": 6.0}]},
	"LEAPING CUT": {"name": "LEAPING CUT", "desc": "Jumps at the nearest soldier, swords coming down.", "cd": 5.0, "dur": 0.75, "anim": "leap", "fx": [{"t": "leap", "at": 0.0, "range": 8.0}, {"t": "aoe", "at": 0.45, "radius": 2.0, "dmg": 30.0, "stagger": 45.0, "color": Color(0.85, 0.9, 1.0)}]},
	"WOOL ROLL": {"name": "WOOL ROLL", "desc": "Curls into a ball of wool and rolls over everyone.", "cd": 5.0, "dur": 0.7, "anim": "lunge", "fx": [{"t": "dash", "at": 0.05, "dist": 9.0, "dmg": 14.0, "stagger": 30.0}, {"t": "aoe", "at": 0.3, "radius": 1.8, "dmg": 8.0, "stagger": 12.0, "color": Color(0.95, 0.95, 1.0), "ticks": 2.0, "interval": 0.1}]},
	"GRENADE": {"name": "GRENADE", "desc": "Pulls the pin and lobs it into the crowd.", "cd": 5.0, "dur": 0.5, "anim": "throw", "fx": [{"t": "proj", "at": 0.15, "dmg": 34.0, "stagger": 45.0, "speed": 10.0, "color": Color(0.55, 0.6, 0.45), "size": 0.11, "lob": true, "radius": 2.6, "launch": 6.0}]},
	"BLADE STORM": {"name": "BLADE STORM", "desc": "Spins with both swords out, cutting everyone round him again and again.", "dur": 1.5, "anim": "spin", "fx": [{"t": "aoe", "at": 0.1, "radius": 3.0, "dmg": 12.0, "stagger": 18.0, "color": Color(0.85, 0.9, 1.0), "ticks": 9.0, "interval": 0.14}, {"t": "aoe", "at": 1.4, "radius": 3.4, "dmg": 30.0, "stagger": 60.0, "color": Color(0.85, 0.9, 1.0), "launch": 7.0}]},
	"SNOW PUNCH": {"name": "SNOW PUNCH", "desc": "A big snowy fist: the soldier it hits freezes solid.", "cd": 4.0, "dur": 0.5, "anim": "lunge", "fx": [{"t": "dash", "at": 0.05, "dist": 3.0, "dmg": 20.0, "stagger": 30.0}, {"t": "aoe", "at": 0.25, "radius": 1.5, "dmg": 4.0, "stagger": 5.0, "color": ICE, "freeze": 2.0}]},
	"AVALANCHE ROLL": {"name": "AVALANCHE ROLL", "desc": "Turns into a giant snowball and rolls through them.", "cd": 5.0, "dur": 0.75, "anim": "lunge", "fx": [{"t": "dash", "at": 0.05, "dist": 10.0, "dmg": 18.0, "stagger": 40.0, "launch": 5.0}]},
	"SHAPESHIFT POUNCE": {"name": "SHAPESHIFT POUNCE", "desc": "Shifts into a snow wolf, pounces, and freezes who he lands on.", "cd": 5.0, "dur": 0.75, "anim": "leap", "fx": [{"t": "leap", "at": 0.0, "range": 8.0}, {"t": "aoe", "at": 0.45, "radius": 2.2, "dmg": 22.0, "stagger": 35.0, "color": ICE, "freeze": 1.5}]},
	"ICE AGE": {"name": "ICE AGE", "desc": "Everything round him freezes for five seconds.", "dur": 1.0, "anim": "raise", "fx": [{"t": "aoe", "at": 0.4, "radius": 6.5, "dmg": 20.0, "stagger": 30.0, "color": ICE, "freeze": 5.0}]},
	"ANTLER HOOK": {"name": "ANTLER HOOK", "desc": "Scoops a soldier up on his antlers and flings him.", "cd": 5.0, "dur": 0.6, "anim": "lunge", "fx": [{"t": "dash", "at": 0.05, "dist": 3.0, "dmg": 14.0, "stagger": 30.0}, {"t": "aoe", "at": 0.25, "radius": 2.0, "dmg": 20.0, "stagger": 55.0, "color": Color(1.0, 0.5, 0.15), "launch": 12.0}]},
	"BELLY FLOP": {"name": "BELLY FLOP", "desc": "Jumps and lands tummy-first. Very heavy.", "cd": 5.0, "dur": 0.8, "anim": "leap", "fx": [{"t": "leap", "at": 0.0, "range": 7.0}, {"t": "aoe", "at": 0.45, "radius": 3.0, "dmg": 30.0, "stagger": 65.0, "color": Color(0.75, 0.55, 0.35), "launch": 6.0}]},
	"SLEIGH RUN": {"name": "SLEIGH RUN", "desc": "A long gallop that tramples everything in the way.", "cd": 6.0, "dur": 0.8, "anim": "lunge", "fx": [{"t": "dash", "at": 0.05, "dist": 13.0, "dmg": 18.0, "stagger": 35.0, "launch": 5.0}]},
	"NOSE FLARE": {"name": "NOSE FLARE", "desc": "His red nose flashes so bright soldiers run away.", "cd": 9.0, "dur": 0.45, "anim": "raise", "fx": [{"t": "aoe", "at": 0.15, "radius": 4.5, "dmg": 6.0, "stagger": 25.0, "color": Color(1.0, 0.2, 0.2), "panic": 3.0}]},
	"BIG RED ONE": {"name": "BIG RED ONE", "desc": "His biggest bomb. One huge blast.", "dur": 1.2, "anim": "throw", "fx": [{"t": "proj", "at": 0.3, "dmg": 90.0, "stagger": 120.0, "speed": 8.0, "color": Color(1.0, 0.5, 0.15), "size": 0.3, "lob": true, "radius": 5.0, "launch": 10.0}]},
	"HORN CHARGE": {"name": "HORN CHARGE", "desc": "Horn first, she gallops straight through them.", "cd": 4.5, "dur": 0.6, "anim": "lunge", "fx": [{"t": "dash", "at": 0.05, "dist": 8.0, "dmg": 20.0, "stagger": 35.0, "launch": 5.0}]},
	"BUCK": {"name": "BUCK", "desc": "Kicks out with both back legs: everyone behind and round her goes flying.", "cd": 4.5, "dur": 0.5, "anim": "spin", "fx": [{"t": "aoe", "at": 0.15, "radius": 2.4, "dmg": 18.0, "stagger": 45.0, "color": Color(1.0, 0.45, 0.7), "launch": 8.0}]},
	"STAR DASH": {"name": "STAR DASH", "desc": "Dashes through, leaving a burst of stars where she stops.", "cd": 4.5, "dur": 0.6, "anim": "lunge", "fx": [{"t": "dash", "at": 0.05, "dist": 7.0, "dmg": 12.0, "stagger": 20.0}, {"t": "aoe", "at": 0.32, "radius": 2.4, "dmg": 16.0, "stagger": 25.0, "color": Color(1.0, 0.85, 0.5)}]},
	"METEOR SHOWER": {"name": "METEOR SHOWER", "desc": "Pink meteors rain down on the soldiers.", "dur": 1.8, "anim": "raise", "fx": [{"t": "barrage", "at": 0.1, "count": 10.0, "interval": 0.14, "dmg": 26.0, "stagger": 35.0, "speed": 10.0, "color": Color(1.0, 0.45, 0.7), "size": 0.15, "lob": true, "radius": 2.0, "launch": 4.0}]},
	"WADDLE SPIN": {"name": "WADDLE SPIN", "desc": "Spins round and round, flippers out.", "cd": 4.0, "dur": 0.6, "anim": "spin", "fx": [{"t": "aoe", "at": 0.15, "radius": 2.0, "dmg": 9.0, "stagger": 14.0, "color": Color(0.6, 0.75, 0.9), "ticks": 3.0, "interval": 0.12}]},
	"PECK PECK": {"name": "PECK PECK", "desc": "Runs up and pecks a soldier lots of times.", "cd": 4.0, "dur": 0.6, "anim": "lunge", "fx": [{"t": "dash", "at": 0.05, "dist": 3.0, "dmg": 8.0, "stagger": 10.0}, {"t": "aoe", "at": 0.25, "radius": 1.5, "dmg": 6.0, "stagger": 10.0, "color": Color(1.0, 0.8, 0.4), "ticks": 4.0, "interval": 0.08}]},
	"FLIPPER SLAP": {"name": "FLIPPER SLAP", "desc": "A big wet slap that knocks soldiers over.", "cd": 4.0, "dur": 0.45, "anim": "slam", "fx": [{"t": "aoe", "at": 0.15, "radius": 2.2, "dmg": 16.0, "stagger": 45.0, "color": Color(0.6, 0.75, 0.9), "launch": 6.0}]},
	"ONION BOMB": {"name": "ONION BOMB", "desc": "Throws an onion. Soldiers near it cry and run.", "cd": 5.0, "dur": 0.45, "anim": "throw", "fx": [{"t": "flask", "at": 0.15, "aim": "enemy", "radius": 3.0, "life": 3.0, "interval": 0.4, "gas": true, "color": Color(0.36, 0.38, 0.15), "dmg": 6.0, "stagger": 8.0, "burst": 18.0, "panic": 2.5}]},
	"BIG STINK": {"name": "BIG STINK", "desc": "The worst of it, all at once. Every soldier nearby panics and chokes.", "dur": 1.0, "anim": "raise", "fx": [{"t": "flask", "at": 0.3, "aim": "enemy", "radius": 6.0, "life": 5.0, "interval": 0.4, "gas": true, "color": Color(0.36, 0.38, 0.15), "dmg": 8.0, "stagger": 10.0, "burst": 25.0, "panic": 5.0}]},
	"SHOULDER BARGE": {"name": "SHOULDER BARGE", "desc": "Puts his shoulder down and barges through.", "cd": 5.0, "dur": 0.6, "anim": "lunge", "fx": [{"t": "dash", "at": 0.05, "dist": 7.0, "dmg": 26.0, "stagger": 55.0, "launch": 7.0}]},
	"TAIL SWEEP": {"name": "TAIL SWEEP", "desc": "Swings round low and knocks everyone's legs out.", "cd": 5.0, "dur": 0.5, "anim": "spin", "fx": [{"t": "aoe", "at": 0.15, "radius": 2.6, "dmg": 14.0, "stagger": 50.0, "color": Color(0.9, 0.82, 0.62), "launch": 3.0}]},
	"SNEAK": {"name": "SNEAK", "desc": "Old watchman's trick: quick and hard to hit for 6 seconds.", "cd": 10.0, "dur": 0.4, "anim": "raise", "fx": [{"t": "buff", "at": 0.2, "color": Color(0.6, 0.6, 0.66), "speed": 1.4, "dr": 0.5, "dmg_mult": 1.2, "dur": 6.0}]},
	"WATCHMAN'S WHISTLE": {"name": "WATCHMAN'S WHISTLE", "desc": "Whistles the squad together: friends nearby hit harder and take less.", "cd": 12.0, "dur": 0.5, "anim": "raise", "fx": [{"t": "buff", "at": 0.2, "color": GOLD, "dmg_mult": 1.25, "dr": 0.75, "dur": 6.0, "allies": 8.0}]},
	"LAST STAND": {"name": "LAST STAND", "desc": "For 8 seconds he takes almost nothing and hits twice as hard.", "dur": 0.8, "anim": "raise", "fx": [{"t": "buff", "at": 0.3, "color": Color(0.95, 0.7, 0.4), "dr": 0.35, "dmg_mult": 2.0, "dur": 8.0}, {"t": "aoe", "at": 0.4, "radius": 3.5, "dmg": 20.0, "stagger": 60.0, "color": Color(0.9, 0.82, 0.62), "launch": 6.0}]},
	"EAR WHIP": {"name": "EAR WHIP", "desc": "Dashes in and cracks her long ears like whips.", "cd": 4.0, "dur": 0.55, "anim": "lunge", "fx": [{"t": "dash", "at": 0.05, "dist": 5.0, "dmg": 12.0, "stagger": 20.0}, {"t": "aoe", "at": 0.3, "radius": 2.0, "dmg": 12.0, "stagger": 20.0, "color": Color(1.0, 0.5, 0.1), "ticks": 2.0, "interval": 0.1}]},
	"RABBIT KICK": {"name": "RABBIT KICK", "desc": "Both big back feet, straight into a soldier.", "cd": 4.0, "dur": 0.5, "anim": "lunge", "fx": [{"t": "dash", "at": 0.05, "dist": 4.0, "dmg": 26.0, "stagger": 55.0, "launch": 9.0}]},
	"BELLY BOUNCE": {"name": "BELLY BOUNCE", "desc": "Hops high and lands with her whole round tummy.", "cd": 5.0, "dur": 0.8, "anim": "leap", "fx": [{"t": "leap", "at": 0.0, "range": 7.0}, {"t": "aoe", "at": 0.45, "radius": 2.8, "dmg": 26.0, "stagger": 55.0, "color": Color(0.95, 0.92, 0.82), "launch": 6.0}]},
	"HARVEST": {"name": "HARVEST", "desc": "Carrots burst up out of the ground all round her.", "dur": 1.4, "anim": "slam", "fx": [{"t": "aoe", "at": 0.2, "radius": 4.5, "dmg": 14.0, "stagger": 25.0, "color": Color(1.0, 0.5, 0.1), "ticks": 5.0, "interval": 0.22, "launch": 5.0}]},
	"SWIPE": {"name": "SWIPE", "desc": "A big lazy paw swipe that knocks soldiers away.", "cd": 5.0, "dur": 0.55, "anim": "spin", "fx": [{"t": "aoe", "at": 0.15, "radius": 2.6, "dmg": 28.0, "stagger": 55.0, "color": Color(0.9, 0.82, 0.62), "launch": 7.0}]},
	"BELLY BUMP": {"name": "BELLY BUMP", "desc": "Bumps a soldier with his tummy. He flies.", "cd": 5.0, "dur": 0.5, "anim": "lunge", "fx": [{"t": "dash", "at": 0.05, "dist": 3.0, "dmg": 22.0, "stagger": 70.0, "launch": 13.0}]},
	"SNACK TIME": {"name": "SNACK TIME", "desc": "Eats a snack. Gets a lot of health back.", "cd": 14.0, "dur": 0.8, "anim": "raise", "fx": [{"t": "buff", "at": 0.2, "color": GREEN, "heal": 50.0}]},
	"YAWN": {"name": "YAWN", "desc": "A yawn so big the soldiers it reaches nod off.", "cd": 8.0, "dur": 0.6, "anim": "raise", "fx": [{"t": "flask", "at": 0.15, "aim": "enemy", "radius": 3.2, "life": 4.0, "interval": 0.5, "color": Color(0.7, 0.75, 1.0), "sleep": 2.5}]},
	"BIG SIT": {"name": "BIG SIT", "desc": "Jumps as high as he can and sits on everyone.", "dur": 1.3, "anim": "leap", "fx": [{"t": "leap", "at": 0.0, "range": 12.0}, {"t": "aoe", "at": 0.55, "radius": 5.0, "dmg": 65.0, "stagger": 110.0, "color": Color(0.9, 0.82, 0.62), "launch": 9.0}]},
	"SHADOW POUNCE": {"name": "SHADOW POUNCE", "desc": "Vanishes and reappears further on, claws out.", "cd": 4.5, "dur": 0.4, "anim": "raise", "fx": [{"t": "blink", "at": 0.05, "dist": 6.0, "radius": 2.0, "dmg": 22.0, "stagger": 30.0, "color": Color(0.6, 0.6, 0.66)}]},
	"VANISH": {"name": "VANISH", "desc": "Slips into the shadows: hard to hit and quick for 6 seconds.", "cd": 10.0, "dur": 0.4, "anim": "raise", "fx": [{"t": "buff", "at": 0.2, "color": Color(0.6, 0.6, 0.66), "speed": 1.4, "dr": 0.4, "dur": 6.0}]},
	"YARN TRAP": {"name": "YARN TRAP", "desc": "Leaves a ball of yarn. The first soldier to step in it gets tangled.", "cd": 6.0, "dur": 0.45, "anim": "throw", "fx": [{"t": "trap", "at": 0.15, "dist": 2.5, "radius": 1.8, "dmg": 12.0, "stagger": 25.0, "life": 14.0, "color": PINK, "freeze": 3.5}]},
	"SILENT NIGHT": {"name": "SILENT NIGHT", "desc": "Moves so quietly every soldier near her falls asleep.", "dur": 1.0, "anim": "raise", "fx": [{"t": "aoe", "at": 0.4, "radius": 6.0, "dmg": 20.0, "stagger": 20.0, "color": Color(0.6, 0.6, 0.66), "freeze": 4.0}]},
	"TALON RAKE": {"name": "TALON RAKE", "desc": "Swoops low and rakes everyone she flies over.", "cd": 4.5, "dur": 0.6, "anim": "lunge", "fx": [{"t": "dash", "at": 0.05, "dist": 8.0, "dmg": 14.0, "stagger": 20.0}, {"t": "aoe", "at": 0.3, "radius": 1.8, "dmg": 8.0, "stagger": 12.0, "color": Color(0.95, 0.95, 1.0), "ticks": 2.0, "interval": 0.1}]},
	"WING GUST": {"name": "WING GUST", "desc": "Beats her wings hard and blows soldiers off their feet.", "cd": 5.0, "dur": 0.5, "anim": "slam", "fx": [{"t": "aoe", "at": 0.15, "radius": 3.2, "dmg": 10.0, "stagger": 45.0, "color": Color(0.7, 0.85, 1.0), "launch": 7.0}]},
	"SCOUT'S EYE": {"name": "SCOUT'S EYE", "desc": "Spots every weak point: friends nearby hit harder for 7 seconds.", "cd": 12.0, "dur": 0.4, "anim": "raise", "fx": [{"t": "buff", "at": 0.2, "color": GOLD, "dmg_mult": 1.3, "speed": 1.15, "dur": 7.0, "allies": 9.0}]},
	"OWL PELLET": {"name": "OWL PELLET", "desc": "Yuck. Drops one on the soldiers and they run.", "cd": 6.0, "dur": 0.45, "anim": "throw", "fx": [{"t": "flask", "at": 0.15, "aim": "enemy", "radius": 2.8, "life": 3.0, "interval": 0.5, "color": Color(0.6, 0.5, 0.4), "dmg": 5.0, "stagger": 8.0, "burst": 14.0, "panic": 2.5}]},
	"NIGHT HUNT": {"name": "NIGHT HUNT", "desc": "A storm of feathers from above, aimed at every soldier in sight.", "dur": 1.6, "anim": "raise", "fx": [{"t": "barrage", "at": 0.1, "count": 14.0, "interval": 0.1, "dmg": 14.0, "stagger": 18.0, "speed": 26.0, "color": Color(0.95, 0.95, 1.0), "size": 0.06}]},
	"SHOCK PUNCH": {"name": "SHOCK PUNCH", "desc": "A robot-arm punch with a battery in it. Stuns.", "cd": 4.0, "dur": 0.5, "anim": "lunge", "fx": [{"t": "dash", "at": 0.05, "dist": 3.0, "dmg": 20.0, "stagger": 35.0}, {"t": "aoe", "at": 0.25, "radius": 1.6, "dmg": 6.0, "stagger": 10.0, "color": CYAN, "freeze": 1.5}]},
	"JET HOP": {"name": "JET HOP", "desc": "A rocket boot blast up and onto the nearest soldier.", "cd": 5.0, "dur": 0.75, "anim": "leap", "fx": [{"t": "leap", "at": 0.0, "range": 9.0}, {"t": "aoe", "at": 0.45, "radius": 2.4, "dmg": 24.0, "stagger": 40.0, "color": Color(1.0, 0.6, 0.2), "launch": 6.0}]},
	"MECH SUIT": {"name": "MECH SUIT", "desc": "Climbs into a trash-can mech: 8 seconds of armour and huge hits.", "dur": 0.9, "anim": "raise", "fx": [{"t": "buff", "at": 0.3, "color": CYAN, "dr": 0.35, "dmg_mult": 1.8, "speed": 1.2, "dur": 8.0}, {"t": "aoe", "at": 0.5, "radius": 3.0, "dmg": 25.0, "stagger": 50.0, "color": CYAN, "launch": 6.0}]},
	"BEAR HUG": {"name": "BEAR HUG", "desc": "Pulls soldiers in for a hug. A very tight hug.", "cd": 5.0, "dur": 0.6, "anim": "spin", "fx": [{"t": "pull", "at": 0.1, "radius": 4.5, "dmg": 6.0, "stagger": 20.0, "color": Color(1.0, 0.6, 0.15)}, {"t": "aoe", "at": 0.35, "radius": 2.0, "dmg": 22.0, "stagger": 45.0, "color": Color(1.0, 0.6, 0.15)}]},
	"SUITCASE SWING": {"name": "SUITCASE SWING", "desc": "Swings his old suitcase round. It's heavy.", "cd": 5.0, "dur": 0.55, "anim": "spin", "fx": [{"t": "aoe", "at": 0.15, "radius": 2.6, "dmg": 20.0, "stagger": 45.0, "color": Color(0.75, 0.55, 0.35), "launch": 6.0}]},
	"STUDY": {"name": "STUDY", "desc": "One pass with the scanner. Everyone it touches shows a weak point for ten seconds: the squad hits them harder, and his revolvers go for the spot and do double.", "cd": 6.0, "dur": 0.75, "beat": 0.16, "prop": "scanner", "anim": "raise", "fx": [{"t": "study", "at": 0.14, "radius": 9.0, "secs": 10.0}]},
	"QUICKDRAW": {"name": "QUICKDRAW", "desc": "Both guns out and four rounds gone before anyone has moved. The studied go first.", "cd": 4.0, "dur": 0.75, "beat": 0.16, "anim": "aim", "fx": [{"t": "volley", "at": 0.16, "n": 4, "gap": 0.07, "range": 13.0, "wide": 0.2, "dmg": 20.0, "stagger": 26.0, "knock": 3.0}]},
	"CASE CLOSED": {"name": "CASE CLOSED", "desc": "Feet planted, brim down. A ring closes on everyone he can find, and then he goes through them one after another.", "dur": 3.1, "beat": 0.95, "anim": "aim", "fx": [{"t": "study", "at": 0.1, "radius": 13.0, "secs": 9.0, "quiet": true}, {"t": "ring", "at": 0.1, "radius": 12.0, "secs": 0.8}, {"t": "volley", "at": 0.95, "n": 16, "gap": 0.095, "range": 14.0, "wide": -2.0, "turn": true, "dmg": 26.0, "stagger": 34.0, "knock": 3.0}]},
	"STUMBLE CHARGE": {"name": "STUMBLE CHARGE", "desc": "Trips forward by accident, knocking everyone over.", "cd": 5.0, "dur": 0.6, "anim": "lunge", "fx": [{"t": "dash", "at": 0.05, "dist": 7.0, "dmg": 16.0, "stagger": 45.0, "launch": 6.0}]},
	"RADIO CALL": {"name": "RADIO CALL", "desc": "Radios the squad: friends nearby get faster and tougher.", "cd": 12.0, "dur": 0.5, "anim": "raise", "fx": [{"t": "buff", "at": 0.2, "color": Color(0.5, 0.8, 1.0), "speed": 1.25, "dr": 0.75, "dur": 7.0, "allies": 10.0}]},
	"AIR STRIKE": {"name": "AIR STRIKE", "desc": "Radios Dragon: fireballs rain down on the soldiers.", "dur": 1.8, "anim": "raise", "fx": [{"t": "barrage", "at": 0.1, "count": 8.0, "interval": 0.18, "dmg": 28.0, "stagger": 40.0, "speed": 10.0, "color": Color(1.0, 0.5, 0.15), "size": 0.15, "lob": true, "radius": 2.4, "launch": 5.0}]},
	"SPIN CUT": {"name": "SPIN CUT", "desc": "Spins with a knife in each paw.", "cd": 4.5, "dur": 0.55, "anim": "spin", "fx": [{"t": "aoe", "at": 0.15, "radius": 2.2, "dmg": 9.0, "stagger": 14.0, "color": Color(0.85, 0.9, 1.0), "ticks": 3.0, "interval": 0.12}]},
	"FILLET DASH": {"name": "FILLET DASH", "desc": "A long, fast dash, slicing everyone she passes.", "cd": 5.0, "dur": 0.55, "anim": "lunge", "fx": [{"t": "dash", "at": 0.05, "dist": 9.0, "dmg": 24.0, "stagger": 30.0}]},
	"ROLLING CUT": {"name": "ROLLING CUT", "desc": "Rolls in and cuts on the way up.", "cd": 4.5, "dur": 0.7, "anim": "leap", "fx": [{"t": "leap", "at": 0.0, "range": 7.0}, {"t": "aoe", "at": 0.42, "radius": 1.8, "dmg": 26.0, "stagger": 35.0, "color": Color(0.85, 0.9, 1.0)}]},
	"CHEF'S SPECIAL": {"name": "CHEF'S SPECIAL", "desc": "Hands round sushi: friends nearby heal up.", "cd": 12.0, "dur": 0.6, "anim": "raise", "fx": [{"t": "buff", "at": 0.2, "color": GREEN, "heal": 25.0, "allies": 7.0}]},
	"KNIFE RAIN": {"name": "KNIFE RAIN", "desc": "Throws a dozen knives as fast as she can.", "dur": 1.5, "anim": "throw", "fx": [{"t": "barrage", "at": 0.1, "count": 12.0, "interval": 0.1, "dmg": 16.0, "stagger": 20.0, "speed": 28.0, "color": Color(0.85, 0.9, 1.0), "size": 0.05}]},
	"HAMMER SMASH": {"name": "HAMMER SMASH", "desc": "Leaps and brings the hammer down on the nearest soldier.", "cd": 5.0, "dur": 0.8, "anim": "leap", "fx": [{"t": "leap", "at": 0.0, "range": 8.0}, {"t": "aoe", "at": 0.45, "radius": 2.8, "dmg": 34.0, "stagger": 60.0, "color": Color(0.7, 0.85, 1.0), "launch": 7.0}]},
	"THUNDER CHARGE": {"name": "THUNDER CHARGE", "desc": "Charges in with lightning crackling round him.", "cd": 5.0, "dur": 0.6, "anim": "lunge", "fx": [{"t": "dash", "at": 0.05, "dist": 8.0, "dmg": 18.0, "stagger": 30.0}, {"t": "aoe", "at": 0.3, "radius": 2.2, "dmg": 10.0, "stagger": 15.0, "color": Color(0.7, 0.85, 1.0), "freeze": 0.6}]},
	"HAMMER SPIN": {"name": "HAMMER SPIN", "desc": "Whirls the hammer round on its strap.", "cd": 5.0, "dur": 0.6, "anim": "spin", "fx": [{"t": "aoe", "at": 0.15, "radius": 2.6, "dmg": 12.0, "stagger": 25.0, "color": Color(0.7, 0.85, 1.0), "ticks": 3.0, "interval": 0.14, "launch": 3.0}]},
	"UPPERCUT": {"name": "UPPERCUT", "desc": "Hammer from below: the soldier goes up, up, up.", "cd": 4.5, "dur": 0.5, "anim": "lunge", "fx": [{"t": "dash", "at": 0.05, "dist": 3.0, "dmg": 30.0, "stagger": 70.0, "launch": 14.0}]},
	"HURRICANE": {"name": "HURRICANE", "desc": "A whirlwind pulls the soldiers in and throws them about.", "dur": 1.6, "anim": "raise", "fx": [{"t": "pull", "at": 0.1, "radius": 8.0, "dmg": 10.0, "stagger": 25.0, "color": Color(0.7, 0.85, 1.0)}, {"t": "aoe", "at": 0.4, "radius": 3.5, "dmg": 12.0, "stagger": 25.0, "color": Color(0.7, 0.85, 1.0), "ticks": 5.0, "interval": 0.2, "launch": 5.0}]},
	"HORN JAB": {"name": "HORN JAB", "desc": "A quick poke with her horn.", "cd": 4.0, "dur": 0.45, "anim": "lunge", "fx": [{"t": "dash", "at": 0.05, "dist": 4.0, "dmg": 18.0, "stagger": 30.0, "launch": 4.0}]},
	"GALLOP": {"name": "GALLOP", "desc": "Gallops off fast, out of trouble.", "cd": 4.0, "dur": 0.5, "anim": "lunge", "fx": [{"t": "dash", "at": 0.05, "dist": 9.0, "dmg": 6.0, "stagger": 10.0}, {"t": "buff", "at": 0.3, "color": GOLD, "speed": 1.3, "dur": 3.0}]},
	"BRIGHT KICK": {"name": "BRIGHT KICK", "desc": "Kicks out behind her in a flash of light.", "cd": 4.5, "dur": 0.5, "anim": "spin", "fx": [{"t": "aoe", "at": 0.15, "radius": 2.3, "dmg": 16.0, "stagger": 40.0, "color": Color(1.0, 0.95, 0.6), "launch": 7.0}]},
	"SUNBEAM STEP": {"name": "SUNBEAM STEP", "desc": "Steps through a sunbeam and comes out further on.", "cd": 5.0, "dur": 0.4, "anim": "raise", "fx": [{"t": "blink", "at": 0.05, "dist": 6.0, "radius": 2.0, "dmg": 12.0, "stagger": 20.0, "color": Color(1.0, 0.95, 0.6)}]},
	"MIRACLE": {"name": "MIRACLE", "desc": "Gets every friend nearby back up and makes them twice as strong.", "dur": 0.9, "anim": "raise", "fx": [{"t": "buff", "at": 0.4, "color": Color(1.0, 0.95, 0.6), "heal": 40.0, "dmg_mult": 1.6, "speed": 1.2, "dur": 7.0, "allies": 10.0, "revive": true}]},
	"TUMBLE": {"name": "TUMBLE", "desc": "Rolls head over heels into the nearest soldier.", "cd": 4.5, "dur": 0.7, "anim": "leap", "fx": [{"t": "leap", "at": 0.0, "range": 7.0}, {"t": "aoe", "at": 0.42, "radius": 2.0, "dmg": 18.0, "stagger": 35.0, "color": Color(0.95, 0.7, 0.4), "launch": 5.0}]},
	"NIP": {"name": "NIP", "desc": "Darts in and nips an ankle.", "cd": 3.5, "dur": 0.4, "anim": "lunge", "fx": [{"t": "dash", "at": 0.05, "dist": 4.0, "dmg": 16.0, "stagger": 40.0}]},
	"BUTT BUMP": {"name": "BUTT BUMP", "desc": "A fluffy corgi bottom, right in their faces.", "cd": 4.5, "dur": 0.5, "anim": "spin", "fx": [{"t": "aoe", "at": 0.15, "radius": 2.0, "dmg": 12.0, "stagger": 45.0, "color": Color(0.95, 0.7, 0.4), "launch": 7.0}]},
	"MEDKIT": {"name": "MEDKIT", "desc": "Throws a medkit to the friend who's hurt most. It keeps healing.", "cd": 8.0, "dur": 0.5, "anim": "throw", "fx": [{"t": "flask", "at": 0.15, "aim": "ally", "radius": 3.2, "life": 5.0, "interval": 0.5, "color": Color(0.95, 0.35, 0.35), "heal": 7.0}]},
	"GOOD GIRL": {"name": "GOOD GIRL", "desc": "Wags so hard the whole squad perks up: healed and faster.", "dur": 0.8, "anim": "raise", "fx": [{"t": "buff", "at": 0.3, "color": Color(0.95, 0.7, 0.4), "heal": 30.0, "speed": 1.35, "dmg_mult": 1.3, "dur": 7.0, "allies": 9.0}]},
	"MOOSE CALL": {"name": "MOOSE CALL", "desc": "A huge bellow. Soldiers all round him run.", "cd": 10.0, "dur": 0.6, "anim": "raise", "fx": [{"t": "aoe", "at": 0.15, "radius": 6.0, "dmg": 0.0, "stagger": 30.0, "color": Color(0.75, 0.55, 0.35), "panic": 3.5}]},
	"LOG THROW": {"name": "LOG THROW", "desc": "Pulls up a log and throws it. It knocks soldiers down in a line.", "cd": 5.0, "dur": 0.6, "anim": "throw", "fx": [{"t": "beam", "at": 0.25, "length": 12.0, "width": 1.4, "dmg": 30.0, "stagger": 60.0, "color": Color(0.75, 0.55, 0.35), "launch": 5.0}]},
	"BOULDER": {"name": "BOULDER", "desc": "Lobs a big rock into the crowd.", "cd": 5.0, "dur": 0.6, "anim": "throw", "fx": [{"t": "proj", "at": 0.25, "dmg": 36.0, "stagger": 70.0, "speed": 9.0, "color": Color(0.6, 0.58, 0.55), "size": 0.22, "lob": true, "radius": 2.6, "launch": 7.0}]},
	"FRIENDLY HUG": {"name": "FRIENDLY HUG", "desc": "A big moose hug for everyone nearby. Heals them.", "cd": 12.0, "dur": 0.7, "anim": "raise", "fx": [{"t": "buff", "at": 0.2, "color": GREEN, "heal": 25.0, "dr": 0.8, "dur": 5.0, "allies": 6.0}]},
	"TIMBER": {"name": "TIMBER", "desc": "Knocks a whole tree over onto the soldiers.", "dur": 1.2, "anim": "slam", "fx": [{"t": "beam", "at": 0.55, "length": 14.0, "width": 3.0, "dmg": 60.0, "stagger": 100.0, "color": Color(0.75, 0.55, 0.35), "launch": 8.0}]},
	"CARROT TOSS": {"name": "CARROT TOSS", "desc": "Throws a carrot. Hard.", "cd": 3.5, "dur": 0.45, "anim": "throw", "fx": [{"t": "proj", "at": 0.15, "dmg": 18.0, "stagger": 25.0, "speed": 18.0, "color": Color(1.0, 0.5, 0.1), "size": 0.09}]},
	"DUST KICK": {"name": "DUST KICK", "desc": "Kicks dirt in their eyes. They stumble about.", "cd": 6.0, "dur": 0.45, "anim": "throw", "fx": [{"t": "flask", "at": 0.15, "aim": "enemy", "radius": 2.8, "life": 2.5, "interval": 0.5, "color": Color(0.9, 0.82, 0.62), "sleep": 1.4, "panic": 1.5}]},
	"SPRING STEP": {"name": "SPRING STEP", "desc": "Springy legs: faster and harder kicks for 6 seconds.", "cd": 10.0, "dur": 0.4, "anim": "raise", "fx": [{"t": "buff", "at": 0.2, "color": PINK, "speed": 1.35, "dmg_mult": 1.25, "dur": 6.0}]},
	"CLOVER": {"name": "CLOVER", "desc": "A lucky clover: heals her and the friends next to her.", "cd": 12.0, "dur": 0.5, "anim": "raise", "fx": [{"t": "buff", "at": 0.2, "color": GREEN, "heal": 20.0, "allies": 5.0}]},
	"FLOPSY:MOON DROP": {"name": "MOON DROP", "desc": "Jumps so high she nearly reaches the moon, then lands on them.", "dur": 1.3, "anim": "leap", "fx": [{"t": "leap", "at": 0.0, "range": 12.0}, {"t": "aoe", "at": 0.55, "radius": 4.0, "dmg": 55.0, "stagger": 90.0, "color": PINK, "launch": 10.0}]},
	"DOUDOU:BUNNY HOP": {"name": "BUNNY HOP", "desc": "Three little hops, kicking whoever's under her.", "cd": 4.5, "dur": 0.9, "anim": "leap", "fx": [{"t": "aoe", "at": 0.15, "radius": 1.8, "dmg": 10.0, "stagger": 20.0, "color": Color(0.7, 0.85, 1.0), "launch": 4.0}, {"t": "aoe", "at": 0.45, "radius": 1.8, "dmg": 10.0, "stagger": 20.0, "color": Color(0.7, 0.85, 1.0), "launch": 4.0}, {"t": "aoe", "at": 0.75, "radius": 2.2, "dmg": 16.0, "stagger": 30.0, "color": Color(0.7, 0.85, 1.0), "launch": 6.0}]},
	"SPLIT KICK": {"name": "SPLIT KICK", "desc": "Kicks out both ways at once.", "cd": 4.5, "dur": 0.5, "anim": "spin", "fx": [{"t": "aoe", "at": 0.15, "radius": 2.4, "dmg": 20.0, "stagger": 40.0, "color": Color(0.7, 0.85, 1.0), "launch": 6.0}]},
	"STAR HOP": {"name": "STAR HOP", "desc": "Hops from soldier to soldier, kicking each one.", "dur": 1.6, "anim": "leap", "fx": [{"t": "leap", "at": 0.0, "range": 10.0}, {"t": "aoe", "at": 0.45, "radius": 2.4, "dmg": 30.0, "stagger": 50.0, "color": Color(0.7, 0.85, 1.0), "launch": 5.0}, {"t": "aoe", "at": 0.9, "radius": 3.0, "dmg": 20.0, "stagger": 40.0, "color": Color(0.7, 0.85, 1.0), "ticks": 3.0, "interval": 0.15}]},
	"RAINBOW HOP": {"name": "RAINBOW HOP", "desc": "A huge hop that lands in a splash of colour.", "cd": 4.5, "dur": 0.75, "anim": "leap", "fx": [{"t": "leap", "at": 0.0, "range": 8.0}, {"t": "aoe", "at": 0.45, "radius": 2.4, "dmg": 22.0, "stagger": 40.0, "color": Color(1.0, 0.6, 0.85), "launch": 5.0}]},
	"PAW FLURRY": {"name": "PAW FLURRY", "desc": "Lots of little punches, very fast.", "cd": 4.0, "dur": 0.6, "anim": "lunge", "fx": [{"t": "dash", "at": 0.05, "dist": 3.0, "dmg": 6.0, "stagger": 8.0}, {"t": "aoe", "at": 0.2, "radius": 1.6, "dmg": 6.0, "stagger": 9.0, "color": Color(1.0, 0.6, 0.85), "ticks": 5.0, "interval": 0.07}]},
	"RAINBOW BEAM": {"name": "RAINBOW BEAM", "desc": "The stripe on her tummy fires a rainbow.", "cd": 5.0, "dur": 0.5, "anim": "raise", "fx": [{"t": "beam", "at": 0.18, "length": 12.0, "width": 1.0, "dmg": 24.0, "stagger": 30.0, "color": Color(1.0, 0.6, 0.85)}]},
	"RAINBOW SHIELD": {"name": "RAINBOW SHIELD", "desc": "A bubble of colour round her and her friends: they take less damage.", "cd": 12.0, "dur": 0.5, "anim": "raise", "fx": [{"t": "buff", "at": 0.2, "color": Color(1.0, 0.6, 0.85), "dr": 0.6, "dur": 6.0, "allies": 6.0}]},
	"PRISM": {"name": "PRISM", "desc": "Splits the light: rainbow beams hit everything round her.", "dur": 1.2, "anim": "raise", "fx": [{"t": "aoe", "at": 0.2, "radius": 5.0, "dmg": 14.0, "stagger": 25.0, "color": Color(1.0, 0.6, 0.85), "ticks": 4.0, "interval": 0.2, "launch": 4.0}]},
	"FLIPPER SPIN": {"name": "FLIPPER SPIN", "desc": "Spins like a top, flippers out.", "cd": 4.0, "dur": 0.6, "anim": "spin", "fx": [{"t": "aoe", "at": 0.15, "radius": 2.0, "dmg": 10.0, "stagger": 16.0, "color": Color(0.4, 0.7, 1.0), "ticks": 3.0, "interval": 0.12}]},
	"ICE SKATE": {"name": "ICE SKATE", "desc": "Skates a long way on his belly, freezing who he hits.", "cd": 5.0, "dur": 0.7, "anim": "lunge", "fx": [{"t": "dash", "at": 0.05, "dist": 11.0, "dmg": 12.0, "stagger": 20.0}, {"t": "aoe", "at": 0.3, "radius": 1.6, "dmg": 4.0, "stagger": 5.0, "color": ICE, "freeze": 1.2}]},
	"WATER JET": {"name": "WATER JET", "desc": "Spits a jet of icy water down the line.", "cd": 4.5, "dur": 0.5, "anim": "raise", "fx": [{"t": "beam", "at": 0.18, "length": 11.0, "width": 0.9, "dmg": 20.0, "stagger": 30.0, "color": Color(0.4, 0.7, 1.0), "launch": 3.0}]},
	"ICE PATCH": {"name": "ICE PATCH", "desc": "Leaves a patch of ice. The first soldier on it freezes.", "cd": 6.0, "dur": 0.45, "anim": "throw", "fx": [{"t": "trap", "at": 0.15, "dist": 2.5, "radius": 2.2, "dmg": 10.0, "stagger": 20.0, "life": 14.0, "color": ICE, "freeze": 3.0}]},
	"SWEATER PUFF": {"name": "SWEATER PUFF", "desc": "Puffs up his woolly jumper: takes less damage for 6 seconds.", "cd": 10.0, "dur": 0.4, "anim": "raise", "fx": [{"t": "buff", "at": 0.2, "color": Color(0.85, 0.3, 0.3), "dr": 0.5, "dur": 6.0}]},
	"SNOWBALL BARRAGE": {"name": "SNOWBALL BARRAGE", "desc": "Four snowballs, one after another.", "cd": 5.0, "dur": 0.7, "anim": "throw", "fx": [{"t": "barrage", "at": 0.1, "count": 4.0, "interval": 0.12, "dmg": 10.0, "stagger": 12.0, "speed": 18.0, "color": ICE, "size": 0.1, "freeze": 0.8}]},
	"TIDAL WAVE": {"name": "TIDAL WAVE", "desc": "A wall of water rolls out and washes the soldiers away.", "dur": 1.1, "anim": "slam", "fx": [{"t": "beam", "at": 0.45, "length": 15.0, "width": 4.0, "dmg": 45.0, "stagger": 90.0, "color": Color(0.4, 0.7, 1.0), "launch": 8.0}]},
	"TONGUE LASH": {"name": "TONGUE LASH", "desc": "A long sticky tongue drags soldiers in.", "cd": 4.5, "dur": 0.5, "anim": "lunge", "fx": [{"t": "pull", "at": 0.1, "radius": 5.0, "dmg": 10.0, "stagger": 25.0, "color": Color(1.0, 0.5, 0.6)}, {"t": "aoe", "at": 0.3, "radius": 1.8, "dmg": 14.0, "stagger": 20.0, "color": Color(1.0, 0.5, 0.6)}]},
	"FROG HOP": {"name": "FROG HOP", "desc": "A big frog hop onto the nearest soldier.", "cd": 4.5, "dur": 0.75, "anim": "leap", "fx": [{"t": "leap", "at": 0.0, "range": 9.0}, {"t": "aoe", "at": 0.45, "radius": 2.4, "dmg": 24.0, "stagger": 40.0, "color": Color(0.4, 0.7, 0.3), "launch": 5.0}]},
	"PINE SPIN": {"name": "PINE SPIN", "desc": "Spins round, needles out.", "cd": 4.0, "dur": 0.55, "anim": "spin", "fx": [{"t": "aoe", "at": 0.15, "radius": 2.2, "dmg": 8.0, "stagger": 12.0, "color": Color(0.3, 0.6, 0.3), "ticks": 3.0, "interval": 0.12}]},
	"FAIRY LIGHTS": {"name": "FAIRY LIGHTS", "desc": "His string of lights jumps from soldier to soldier.", "cd": 5.0, "dur": 0.5, "anim": "raise", "fx": [{"t": "chain", "at": 0.15, "range": 11.0, "hop": 6.0, "hops": 5.0, "dmg": 16.0, "stagger": 22.0, "color": Color(0.95, 0.85, 0.4)}]},
	"PINE NEEDLES": {"name": "PINE NEEDLES", "desc": "Shakes off a spray of sharp needles.", "cd": 4.0, "dur": 0.45, "anim": "throw", "fx": [{"t": "proj", "at": 0.15, "dmg": 10.0, "stagger": 12.0, "speed": 22.0, "color": Color(0.3, 0.6, 0.3), "size": 0.05, "count": 5.0, "spread": 0.14}]},
	"RAIN CLOUD": {"name": "RAIN CLOUD", "desc": "A rain frog's cloud: it sits over the soldiers and soaks them.", "cd": 6.0, "dur": 0.5, "anim": "raise", "fx": [{"t": "flask", "at": 0.15, "aim": "enemy", "radius": 3.4, "life": 4.0, "interval": 0.5, "color": Color(0.4, 0.7, 1.0), "orb": true, "dmg": 6.0, "stagger": 10.0, "sleep": 0.8}]},
	"BLACK BAUBLES": {"name": "BLACK BAUBLES", "desc": "Every ornament turns black and flies at the soldiers.", "dur": 1.6, "anim": "raise", "fx": [{"t": "barrage", "at": 0.1, "count": 12.0, "interval": 0.11, "dmg": 18.0, "stagger": 24.0, "speed": 18.0, "color": Color(0.15, 0.15, 0.2), "size": 0.1, "radius": 1.4}]},
	"TAIL WHIP": {"name": "TAIL WHIP", "desc": "Swings his tail round and knocks everyone over.", "cd": 4.5, "dur": 0.5, "anim": "spin", "fx": [{"t": "aoe", "at": 0.15, "radius": 3.0, "dmg": 18.0, "stagger": 50.0, "color": Color(0.3, 0.6, 0.35), "launch": 6.0}]},
	"CLAW DIVE": {"name": "CLAW DIVE", "desc": "A wing-flap jump, claws first, onto the nearest soldier.", "cd": 5.0, "dur": 0.8, "anim": "leap", "fx": [{"t": "leap", "at": 0.0, "range": 10.0}, {"t": "aoe", "at": 0.45, "radius": 2.6, "dmg": 32.0, "stagger": 55.0, "color": Color(1.0, 0.5, 0.15), "launch": 6.0}]},
	"FLAME DASH": {"name": "FLAME DASH", "desc": "Charges through wrapped in fire.", "cd": 5.0, "dur": 0.6, "anim": "lunge", "fx": [{"t": "dash", "at": 0.05, "dist": 8.0, "dmg": 20.0, "stagger": 35.0}, {"t": "aoe", "at": 0.3, "radius": 2.0, "dmg": 10.0, "stagger": 14.0, "color": Color(1.0, 0.5, 0.15), "ticks": 2.0, "interval": 0.1}]},
	"EMBER CLAWS": {"name": "EMBER CLAWS", "desc": "Glowing claws slide out and he loses his temper: fast five-hit slashes that heal him, and nothing can knock him out. Burns energy until you press it again.", "cd": 1.0, "dur": 0.55, "anim": "raise", "channel": "claws", "fx": [{"t": "channel", "id": "claws", "at": 0.27, "drain": 7.0, "speed": 1.25, "dr": 0.35, "leech": 3.0, "color": Color(1.0, 0.5, 0.15),
			"light": [
				{"dmg": 10.0, "stagger": 11.0, "start": 0.06, "active": 0.09, "recover": 0.13, "lunge": 3.4, "range": 1.9, "arm": 1},
				{"dmg": 10.0, "stagger": 11.0, "start": 0.06, "active": 0.09, "recover": 0.13, "lunge": 3.4, "range": 1.9, "arm": 0},
				{"dmg": 12.0, "stagger": 13.0, "start": 0.06, "active": 0.09, "recover": 0.13, "lunge": 3.4, "range": 1.9, "arm": 1},
				{"dmg": 12.0, "stagger": 13.0, "start": 0.06, "active": 0.09, "recover": 0.13, "lunge": 3.4, "range": 1.9, "arm": 0},
				{"dmg": 24.0, "stagger": 34.0, "start": 0.13, "active": 0.12, "recover": 0.28, "lunge": 5.5, "range": 2.2, "arm": 2, "knock": 5.0}],
			"heavy": {"dmg": 34.0, "stagger": 50.0, "start": 0.22, "active": 0.12, "recover": 0.32, "lunge": 9.0, "range": 2.3, "arm": 2, "knock": 6.0}}]},
	"DRAGONFLAME": {"name": "DRAGONFLAME", "desc": "A deep breath, then a roaring cone of fire for up to four seconds, hotter the longer it burns. Then his fire is spent and has to cool down for a good while. Press it again to stop early and wait less.", "cd": 14.0, "dur": 0.42, "anim": "raise", "channel": "flame", "fx": [{"t": "channel", "id": "flame", "at": 0.36, "burn": 4.0, "rest": 14.0, "speed": 0.6, "dmg": 5.0, "stagger": 6.0, "length": 6.5, "angle": 0.42, "interval": 0.15, "color": Color(1.0, 0.5, 0.15)}]},
	"FIREBALL": {"name": "FIREBALL", "desc": "One big fireball lobbed into the crowd.", "cd": 4.5, "dur": 0.5, "anim": "raise", "fx": [{"t": "proj", "at": 0.15, "dmg": 34.0, "stagger": 45.0, "speed": 11.0, "color": Color(1.0, 0.5, 0.15), "size": 0.24, "lob": true, "radius": 2.8, "launch": 6.0}]},
	"FLAME LINE": {"name": "FLAME LINE", "desc": "A long breath of fire straight down the line.", "cd": 5.0, "dur": 0.6, "anim": "raise", "fx": [{"t": "beam", "at": 0.18, "length": 13.0, "width": 1.4, "dmg": 12.0, "stagger": 15.0, "color": Color(1.0, 0.5, 0.15), "ticks": 3.0, "interval": 0.1}]},
	"ROAR": {"name": "ROAR", "desc": "The leader roars. Soldiers flee; friends fight harder.", "cd": 12.0, "dur": 0.6, "anim": "raise", "fx": [{"t": "aoe", "at": 0.15, "radius": 6.0, "dmg": 0.0, "stagger": 30.0, "color": Color(1.0, 0.5, 0.15), "panic": 3.0}, {"t": "buff", "at": 0.25, "color": Color(1.0, 0.5, 0.15), "dmg_mult": 1.25, "dur": 6.0, "allies": 9.0}]},
	"FIRESTORM": {"name": "FIRESTORM", "desc": "Breathes fire into the sky: it comes down on every soldier near.", "dur": 1.8, "anim": "raise", "fx": [{"t": "barrage", "at": 0.1, "count": 10.0, "interval": 0.15, "dmg": 26.0, "stagger": 35.0, "speed": 10.0, "color": Color(1.0, 0.5, 0.15), "size": 0.18, "lob": true, "radius": 2.4, "launch": 5.0}]},
	"BILL SCOOP": {"name": "BILL SCOOP", "desc": "Scoops a soldier up with her bill and tosses him.", "cd": 4.5, "dur": 0.55, "anim": "lunge", "fx": [{"t": "dash", "at": 0.05, "dist": 3.0, "dmg": 14.0, "stagger": 30.0}, {"t": "aoe", "at": 0.25, "radius": 1.8, "dmg": 16.0, "stagger": 50.0, "color": Color(0.75, 0.55, 0.35), "launch": 11.0}]},
	"RIVER ROLL": {"name": "RIVER ROLL", "desc": "Rolls along like she's in the river.", "cd": 4.5, "dur": 0.6, "anim": "lunge", "fx": [{"t": "dash", "at": 0.05, "dist": 9.0, "dmg": 16.0, "stagger": 30.0, "launch": 4.0}]},
	"PADDLE SPIN": {"name": "PADDLE SPIN", "desc": "Spins on the spot, flat tail out.", "cd": 4.5, "dur": 0.55, "anim": "spin", "fx": [{"t": "aoe", "at": 0.15, "radius": 2.4, "dmg": 10.0, "stagger": 20.0, "color": Color(0.4, 0.7, 1.0), "ticks": 2.0, "interval": 0.15, "launch": 4.0}]},
	"SPUR STING": {"name": "SPUR STING", "desc": "Platypus spurs: the soldier she stings freezes up.", "cd": 5.0, "dur": 0.45, "anim": "throw", "fx": [{"t": "proj", "at": 0.15, "dmg": 18.0, "stagger": 25.0, "speed": 18.0, "color": Color(0.7, 0.5, 0.9), "size": 0.07, "freeze": 1.8}]},
	"BUBBLES": {"name": "BUBBLES", "desc": "A cloud of sleepy river bubbles.", "cd": 6.0, "dur": 0.5, "anim": "raise", "fx": [{"t": "flask", "at": 0.15, "aim": "enemy", "radius": 3.0, "life": 4.0, "interval": 0.5, "color": Color(0.4, 0.7, 1.0), "sleep": 2.2}]},
	"SPLASH": {"name": "SPLASH", "desc": "A big splash: soldiers near her get knocked back.", "cd": 5.0, "dur": 0.45, "anim": "slam", "fx": [{"t": "aoe", "at": 0.15, "radius": 3.2, "dmg": 12.0, "stagger": 40.0, "color": Color(0.4, 0.7, 1.0), "launch": 5.0}]},
	"WELCOME HOME": {"name": "WELCOME HOME", "desc": "Everyone nearby is healed, shielded and gets back up.", "dur": 0.9, "anim": "raise", "fx": [{"t": "buff", "at": 0.4, "color": Color(1.0, 0.8, 0.5), "heal": 50.0, "dr": 0.5, "dur": 6.0, "allies": 9.0, "revive": true}]},
	"SHELL SLIDE": {"name": "SHELL SLIDE", "desc": "Slides along on his shell, bowling soldiers over.", "cd": 5.0, "dur": 0.7, "anim": "lunge", "fx": [{"t": "dash", "at": 0.05, "dist": 11.0, "dmg": 18.0, "stagger": 45.0, "launch": 5.0}]},
	"HEADBUTT": {"name": "HEADBUTT", "desc": "Pops his head out and headbutts. Hard.", "cd": 4.5, "dur": 0.45, "anim": "lunge", "fx": [{"t": "dash", "at": 0.05, "dist": 3.0, "dmg": 28.0, "stagger": 60.0, "launch": 8.0}]},
	"SHELL DROP": {"name": "SHELL DROP", "desc": "Jumps and lands shell-first.", "cd": 5.0, "dur": 0.8, "anim": "leap", "fx": [{"t": "leap", "at": 0.0, "range": 7.0}, {"t": "aoe", "at": 0.45, "radius": 2.8, "dmg": 28.0, "stagger": 60.0, "color": Color(0.4, 0.6, 0.35), "launch": 6.0}]},
	"GRUMBLE": {"name": "GRUMBLE", "desc": "Grumbles so crossly soldiers back away.", "cd": 8.0, "dur": 0.5, "anim": "raise", "fx": [{"t": "aoe", "at": 0.15, "radius": 4.5, "dmg": 0.0, "stagger": 25.0, "color": Color(0.4, 0.6, 0.35), "panic": 3.0}]},
	"OLD STARE": {"name": "OLD STARE", "desc": "A long, cross stare. The soldiers in front freeze.", "cd": 8.0, "dur": 0.5, "anim": "raise", "fx": [{"t": "beam", "at": 0.18, "length": 9.0, "width": 2.2, "dmg": 6.0, "stagger": 20.0, "color": Color(0.4, 0.6, 0.35), "freeze": 2.5}]},
	"LETTUCE": {"name": "LETTUCE", "desc": "Munches some lettuce and feels better.", "cd": 12.0, "dur": 0.8, "anim": "raise", "fx": [{"t": "buff", "at": 0.2, "color": GREEN, "heal": 40.0}]},
	"SHELL QUAKE": {"name": "SHELL QUAKE", "desc": "Slams down on his shell so hard the ground jumps.", "dur": 1.0, "anim": "slam", "fx": [{"t": "aoe", "at": 0.45, "radius": 5.0, "dmg": 45.0, "stagger": 90.0, "color": Color(0.4, 0.6, 0.35), "freeze": 1.5, "launch": 6.0}]},
	"SPIKY BOUNCE": {"name": "SPIKY BOUNCE", "desc": "Curls up, bounces high, lands spikes first.", "cd": 4.5, "dur": 0.75, "anim": "leap", "fx": [{"t": "leap", "at": 0.0, "range": 8.0}, {"t": "aoe", "at": 0.45, "radius": 2.2, "dmg": 24.0, "stagger": 40.0, "color": Color(0.75, 0.55, 0.35), "launch": 5.0}]},
	"SPIKY SPIN": {"name": "SPIKY SPIN", "desc": "Spins in a spiky ball.", "cd": 4.0, "dur": 0.55, "anim": "spin", "fx": [{"t": "aoe", "at": 0.15, "radius": 2.0, "dmg": 9.0, "stagger": 14.0, "color": Color(0.75, 0.55, 0.35), "ticks": 3.0, "interval": 0.12}]},
	"CURL CHARGE": {"name": "CURL CHARGE", "desc": "A long roll at full speed.", "cd": 5.0, "dur": 0.7, "anim": "lunge", "fx": [{"t": "dash", "at": 0.05, "dist": 12.0, "dmg": 20.0, "stagger": 40.0, "launch": 5.0}]},
	"QUILL SHOT": {"name": "QUILL SHOT", "desc": "Fires five quills at once.", "cd": 4.0, "dur": 0.45, "anim": "throw", "fx": [{"t": "proj", "at": 0.15, "dmg": 10.0, "stagger": 12.0, "speed": 24.0, "color": Color(0.75, 0.55, 0.35), "size": 0.05, "count": 5.0, "spread": 0.15}]},
	"APPLE TOSS": {"name": "APPLE TOSS", "desc": "Lobs an apple from her back. It bursts on them.", "cd": 4.5, "dur": 0.5, "anim": "throw", "fx": [{"t": "proj", "at": 0.15, "dmg": 24.0, "stagger": 35.0, "speed": 10.0, "color": Color(0.9, 0.25, 0.2), "size": 0.12, "lob": true, "radius": 2.0, "launch": 4.0}]},
	"GUARD FRIENDS": {"name": "GUARD FRIENDS", "desc": "Stands in front of her friends: everyone near takes less damage.", "cd": 12.0, "dur": 0.5, "anim": "raise", "fx": [{"t": "buff", "at": 0.2, "color": Color(0.75, 0.55, 0.35), "dr": 0.55, "dur": 6.0, "allies": 7.0}]},
	"PINCUSHION": {"name": "PINCUSHION", "desc": "Quills fly out all round her, again and again.", "dur": 1.4, "anim": "spin", "fx": [{"t": "aoe", "at": 0.15, "radius": 4.5, "dmg": 14.0, "stagger": 22.0, "color": Color(0.75, 0.55, 0.35), "ticks": 5.0, "interval": 0.2}]},
}

## What each toy can put on each key (the gear wheel, R). The first one is what it starts with.
##   u  MOVE: something it does with its own body: a dash, a leap, a kick, a spin, a slam
##   i  POWER: something it throws, shoots, sets down, casts, drinks or shouts
##   o  ULTIMATE: the big one, when the meter is full
## "own0" / "own1" are the toy's own two abilities in toy.gd KITS, "ult" its own ultimate,
## "weapon" the special move of the weapon in its hands (WEAPONS, on J).
const LOADOUTS := {
	"ellen": {
		"u": ["own0", "FLYING KNEE", "PALM STRIKE", "CRESCENT KICK", "own1"],
		"i": ["FOCUS", "KI WAVE", "BATTLE CRY", "CALM BREATH"],
		"o": ["ult", "MOONLIGHT KICK"],
	},
	"william": {
		"u": ["HAYMAKER", "GROUND POUND", "DOUBLE FIST", "SHADOW STEP"],
		"i": ["own0", "SHADOW GRAB", "DARK WAVE", "CURSE", "own1"],
		"o": ["ult", "DARK MOON"],
	},
	"sheepy": {
		"u": ["weapon", "SHEEP CHARGE", "LEAPING CUT", "WOOL ROLL"],
		"i": ["own1", "SHOTGUN", "RIFLE", "GRENADE"],
		"o": ["ult", "BLADE STORM"],
	},
	"snowy": {
		"u": ["ICE SLIDE", "SNOW PUNCH", "AVALANCHE ROLL", "SHAPESHIFT POUNCE"],
		"i": ["own0", "own1", "ICICLE", "SNOW SENTRY"],
		"o": ["ult", "ICE AGE"],
	},
	"rudolph": {
		"u": ["own1", "ANTLER HOOK", "BELLY FLOP", "SLEIGH RUN"],
		"i": ["own0", "CLUSTER BOMB", "STICKY MINE", "FIREBOMB", "NOSE FLARE"],
		"o": ["ult", "BIG RED ONE"],
	},
	"smanbow": {
		"u": ["BLINK", "HORN CHARGE", "BUCK", "STAR DASH"],
		"i": ["BLAST", "CHAIN BOLT", "FROST LANCE", "GRAVITY WELL", "own1"],
		"o": ["ult", "METEOR SHOWER"],
	},
	"waddle": {
		"u": ["weapon", "own0", "WADDLE SPIN", "PECK PECK", "FLIPPER SLAP"],
		"i": ["own1", "FISH TOSS", "STINK CLOUD", "ONION BOMB"],
		"o": ["ult", "BIG STINK"],
	},
	"bruno": {
		"u": ["own0", "BODY DROP", "SHOULDER BARGE", "TAIL SWEEP"],
		"i": ["own1", "BONE TOSS", "SNEAK", "WATCHMAN'S WHISTLE"],
		"o": ["ult", "LAST STAND"],
	},
	"vanilia": {
		"u": ["weapon", "EAR WHIP", "RABBIT KICK", "BELLY BOUNCE"],
		"i": ["own0", "CARROT BOMB", "CARROT VOLLEY", "GIANT CARROT"],
		"o": ["ult", "HARVEST"],
	},
	"snorlax": {
		"u": ["own0", "ROLL", "SWIPE", "BELLY BUMP"],
		"i": ["own1", "SNORE", "SNACK TIME", "YAWN"],
		"o": ["ult", "BIG SIT"],
	},
	"edith": {
		"u": ["own0", "own1", "CLAW FLURRY", "SHADOW POUNCE"],
		"i": ["THROWING STARS", "SMOKE PELLET", "VANISH", "YARN TRAP"],
		"o": ["ult", "SILENT NIGHT"],
	},
	"hedwig": {
		"u": ["own0", "SNATCH", "TALON RAKE", "WING GUST"],
		"i": ["own1", "FEATHER DARTS", "SCOUT'S EYE", "OWL PELLET"],
		"o": ["ult", "NIGHT HUNT"],
	},
	"rocket": {
		"u": ["CHAINSAW", "ROBO ARMS", "SHOCK PUNCH", "JET HOP"],
		"i": ["LASER ARMS", "BEAR TRAP", "SENTRY BOT", "own0"],
		"o": ["ult", "MECH SUIT"],
	},
	"paddington": {
		"u": ["weapon", "QUICKDRAW", "BEAR HUG", "SUITCASE SWING", "STUMBLE CHARGE"],
		"i": ["STUDY", "own0", "own1", "STICKY JAR", "HAT TOSS", "RADIO CALL"],
		"o": ["CASE CLOSED", "ult", "AIR STRIKE"],
	},
	"haneda": {
		"u": ["weapon", "own1", "SPIN CUT", "FILLET DASH", "ROLLING CUT"],
		"i": ["own0", "CLEAVER", "WASABI BOMB", "CHEF'S SPECIAL"],
		"o": ["ult", "KNIFE RAIN"],
	},
	"thor": {
		"u": ["weapon", "HAMMER SMASH", "THUNDER CHARGE", "HAMMER SPIN", "UPPERCUT"],
		"i": ["own0", "own1", "LIGHTNING", "STORM CLOUD"],
		"o": ["ult", "HURRICANE"],
	},
	"littlebright": {
		"u": ["HORN JAB", "GALLOP", "BRIGHT KICK", "SUNBEAM STEP"],
		"i": ["own0", "own1", "HEALING DRAUGHT", "SLEEP MIST", "SWIFT TONIC", "FIZZ BOMB"],
		"o": ["ult", "MIRACLE"],
	},
	"sophie": {
		"u": ["own0", "TUMBLE", "NIP", "BUTT BUMP"],
		"i": ["own1", "BARK", "FETCH", "MEDKIT"],
		"o": ["ult", "GOOD GIRL"],
	},
	"chockles": {
		"u": ["own0", "own1", "STOMP", "ANTLER TOSS"],
		"i": ["MOOSE CALL", "LOG THROW", "BOULDER", "FRIENDLY HUG"],
		"o": ["ult", "TIMBER"],
	},
	"flopsy": {
		"u": ["own0", "own1", "BUNNY HOP", "DROP KICK"],
		"i": ["CARROT TOSS", "DUST KICK", "SPRING STEP", "CLOVER"],
		"o": ["ult", "FLOPSY:MOON DROP"],
	},
	"doudou": {
		"u": ["own0", "own1", "DOUDOU:BUNNY HOP", "SPLIT KICK"],
		"i": ["CARROT TOSS", "DUST KICK", "SPRING STEP", "CLOVER"],
		"o": ["ult", "STAR HOP"],
	},
	"boubou": {
		"u": ["own0", "own1", "RAINBOW HOP", "PAW FLURRY"],
		"i": ["RAINBOW BEAM", "RAINBOW SHIELD", "CARROT TOSS", "CLOVER"],
		"o": ["ult", "PRISM"],
	},
	"lasagna": {
		"u": ["own0", "own1", "FLIPPER SPIN", "ICE SKATE"],
		"i": ["WATER JET", "ICE PATCH", "SWEATER PUFF", "SNOWBALL BARRAGE"],
		"o": ["ult", "TIDAL WAVE"],
	},
	"fizz": {
		"u": ["own0", "TONGUE LASH", "FROG HOP", "PINE SPIN"],
		"i": ["own1", "FAIRY LIGHTS", "PINE NEEDLES", "RAIN CLOUD"],
		"o": ["ult", "BLACK BAUBLES"],
	},
	"dragon": {
		"u": ["EMBER CLAWS", "own1", "TAIL WHIP", "CLAW DIVE", "FLAME DASH"],
		"i": ["DRAGONFLAME", "own0", "FIREBALL", "FLAME LINE", "ROAR"],
		"o": ["ult", "FIRESTORM"],
	},
	"pretzy": {
		"u": ["own0", "BILL SCOOP", "RIVER ROLL", "PADDLE SPIN"],
		"i": ["own1", "SPUR STING", "BUBBLES", "SPLASH"],
		"o": ["ult", "WELCOME HOME"],
	},
	"timmy": {
		"u": ["own0", "SHELL SLIDE", "HEADBUTT", "SHELL DROP"],
		"i": ["own1", "GRUMBLE", "OLD STARE", "LETTUCE"],
		"o": ["ult", "SHELL QUAKE"],
	},
	"melon": {
		"u": ["own0", "SPIKY BOUNCE", "SPIKY SPIN", "CURL CHARGE"],
		"i": ["own1", "QUILL SHOT", "APPLE TOSS", "GUARD FRIENDS"],
		"o": ["ult", "PINCUSHION"],
	},
}


## Weapons: what's in a toy's hands. Picking one on the wheel changes the normal attack string
## (J), the heavy attack (K), the special move on U and the blade you see. "own" keeps the kit's.
const STEEL_SLASH := Color(0.85, 0.9, 1.0)
const MOONLIGHT := Color(0.62, 0.75, 1.0)
const WEAPONS := {
	"paddington": [
		{"name": "WITNESS & VERDICT", "look": "witness", "gun": 1, "mag": 12, "desc": "A pair of heavy service revolvers from the late nineties. Witness opens the weak point, Verdict goes through it.",
			"light": [
				{"type": "shot", "auto": true, "eye": 2.0, "dmg": 13.0, "stagger": 13.0, "start": 0.07, "active": 0.2, "recover": 0.14, "lunge": 0.0, "range": 16.0, "arm": 0, "snd": "none", "knock": 1.4},
				{"type": "shot", "auto": true, "eye": 2.0, "dmg": 13.0, "stagger": 13.0, "start": 0.07, "active": 0.2, "recover": 0.14, "lunge": 0.0, "range": 16.0, "arm": 1, "snd": "none", "knock": 1.4},
				{"type": "shot", "auto": true, "eye": 2.0, "dmg": 13.0, "stagger": 13.0, "start": 0.07, "active": 0.2, "recover": 0.14, "lunge": 0.0, "range": 16.0, "arm": 0, "snd": "none", "knock": 1.4},
				{"type": "shot", "auto": true, "eye": 2.0, "dmg": 13.0, "stagger": 13.0, "start": 0.07, "active": 0.2, "recover": 0.14, "lunge": 0.0, "range": 16.0, "arm": 1, "snd": "none", "knock": 1.4},
				{"type": "shot", "auto": true, "eye": 2.0, "cost": 2, "dmg": 30.0, "stagger": 34.0, "start": 0.14, "active": 0.26, "recover": 0.24, "lunge": -1.4, "range": 16.0, "arm": 2, "snd": "none", "knock": 5.0}],
			"heavy": {"type": "shot", "burst": 6, "alt": true, "gap": 0.075, "eye": 2.0, "dmg": 13.0, "stagger": 16.0, "start": 0.26, "active": 0.5, "recover": 0.4, "lunge": 0.0, "range": 16.0, "arm": 1, "snd": "cylinder", "knock": 1.6},
			"reload": {"type": "reload", "pose": "reload", "dmg": 0.0, "stagger": 0.0, "start": 0.3, "active": 0.26, "recover": 0.3, "lunge": 0.0, "range": 0.0, "arm": 2, "snd": "reload"},
			"ability": {"name": "CROSSFIRE", "desc": "Throws himself sideways, flat on the air, and empties both guns on the way. The stick says which side.", "cd": 4.5, "dur": 0.85, "beat": 0.16, "anim": "aim", "fx": [{"t": "dash", "side": true, "at": 0.10, "time": 0.36, "dist": 4.6, "dmg": 0.0, "stagger": 0.0}, {"t": "volley", "at": 0.14, "n": 8, "gap": 0.055, "range": 14.0, "wide": 0.2, "dmg": 14.0, "stagger": 16.0, "knock": 1.5}]}},
		{"name": "LONG VERDICT", "look": "verdict", "gun": 2, "mag": 6, "desc": "Both revolvers locked together behind one long barrel. Slow, and it goes straight through a line of them.",
			"light": [{"type": "shot", "auto": true, "eye": 2.0, "pierce": 0.6, "dmg": 40.0, "stagger": 46.0, "start": 0.16, "active": 0.6, "recover": 0.26, "lunge": -0.8, "range": 24.0, "arm": 1, "snd": "none", "knock": 5.0}],
			"heavy": {"type": "shot", "eye": 2.4, "pierce": 0.8, "dmg": 74.0, "stagger": 90.0, "start": 0.42, "active": 0.14, "recover": 0.6, "lunge": -1.8, "range": 28.0, "arm": 1, "snd": "cylinder", "knock": 9.0},
			"reload": {"type": "reload", "pose": "reload", "dmg": 0.0, "stagger": 0.0, "start": 0.4, "active": 0.4, "recover": 0.35, "lunge": 0.0, "range": 0.0, "arm": 1, "snd": "reload"},
			"ability": {"name": "LAST WORD", "desc": "Down on one knee, one slow breath, one round. Whatever is in the line is out of the argument.", "cd": 6.0, "dur": 1.25, "beat": 0.55, "anim": "aim", "fx": [{"t": "volley", "at": 0.55, "n": 1, "range": 28.0, "wide": 0.4, "dmg": 60.0, "stagger": 60.0, "knock": 6.0}, {"t": "beam", "at": 0.56, "look": "round", "length": 26.0, "width": 0.9, "dmg": 70.0, "stagger": 90.0, "launch": 5.0, "snd": "long_rifle", "color": Color(1.0, 0.56, 0.13)}]}},
	],
	"waddle": [
		{"name": "SLIPSTREAM", "look": "slipstream", "desc": "A curved blade strapped along each flipper. Wherever his flippers go, the edge goes first.",
			"light": [
				{"dmg": 11.0, "stagger": 12.0, "start": 0.08, "active": 0.09, "recover": 0.15, "lunge": 3.4, "range": 1.8, "arm": 1, "snd": "blade_light"},
				{"dmg": 11.0, "stagger": 12.0, "start": 0.08, "active": 0.09, "recover": 0.15, "lunge": 3.4, "range": 1.8, "arm": 0, "snd": "blade_light"},
				{"type": "slam", "quiet": true, "dmg": 20.0, "stagger": 26.0, "start": 0.28, "active": 0.14, "recover": 0.26, "lunge": 5.0, "range": 2.1, "arm": 2, "snd": "blade_spin", "knock": 3.0},
				{"type": "slam", "quiet": true, "dmg": 28.0, "stagger": 44.0, "start": 0.22, "active": 0.26, "recover": 0.34, "lunge": 7.0, "range": 2.3, "arm": 2, "snd": "blade_spin", "knock": 6.0}],
			"heavy": {"dmg": 46.0, "stagger": 64.0, "start": 0.30, "active": 0.12, "recover": 0.34, "lunge": 6.5, "range": 2.1, "arm": 2, "snd": "blade_draw", "knock": 7.0},
			"ability": {"name": "TORPEDO", "desc": "Head first and flat out, turning on his own length like a drill, straight through all of them.", "cd": 4.5, "dur": 0.8, "beat": 0.14, "anim": "lunge", "fx": [{"t": "dash", "at": 0.12, "time": 0.42, "dist": 9.5, "dmg": 34.0, "stagger": 50.0, "launch": 5.0}]}},
		{"name": "LONGLINE", "look": "longline", "gun": 1, "desc": "A harpoon launcher over his shoulder, on forty metres of line. K hooks a soldier in, or hauls Waddle across to a big one.",
			"light": [
				{"type": "shot", "auto": true, "dmg": 26.0, "stagger": 30.0, "start": 0.12, "active": 0.42, "recover": 0.2, "lunge": -0.4, "range": 17.0, "arm": 1, "snd": "none", "knock": 3.0},
				{"type": "shot", "auto": true, "dmg": 26.0, "stagger": 30.0, "start": 0.12, "active": 0.42, "recover": 0.2, "lunge": -0.4, "range": 17.0, "arm": 1, "snd": "none", "knock": 3.0}],
			"heavy": {"type": "hook", "dmg": 24.0, "stagger": 55.0, "start": 0.26, "active": 0.35, "recover": 0.25, "lunge": 0.0, "range": 13.0, "arm": 1, "snd": "none"},
			"ability": {"name": "DEEP HAUL", "desc": "Five lines out at once. He sits back on them and drags the lot to his feet.", "cd": 6.0, "dur": 1.0, "beat": 0.24, "anim": "aim", "fx": [{"t": "hook", "at": 0.24, "n": 5, "wide": 0.2, "range": 13.0, "dmg": 26.0, "stagger": 60.0}]}},
	],
	"sheepy": [
		{"name": "SILVERWAKE", "look": "silverwake", "desc": "Two hilts that hold blades of pure moonlight. The light flies on past the end of the cut.",
			"light": [
				{"dmg": 10.0, "stagger": 11.0, "start": 0.09, "active": 0.09, "recover": 0.16, "lunge": 3.0, "range": 2.0, "arm": 1, "snd": "blade_light"},
				{"dmg": 10.0, "stagger": 11.0, "start": 0.09, "active": 0.09, "recover": 0.16, "lunge": 3.0, "range": 2.0, "arm": 0, "snd": "blade_light", "wave": {"dmg": 7.0, "stagger": 9.0, "range": 9.0, "width": 0.8}},
				{"dmg": 12.0, "stagger": 13.0, "start": 0.10, "active": 0.08, "recover": 0.18, "lunge": 4.4, "range": 2.2, "arm": 1, "snd": "blade_light"},
				{"dmg": 22.0, "stagger": 30.0, "start": 0.30, "active": 0.12, "recover": 0.32, "lunge": 4.0, "range": 2.3, "arm": 2, "snd": "blade_spin", "knock": 4.0, "wave": {"dmg": 12.0, "stagger": 16.0, "range": 10.0, "width": 1.2, "cross": true}}],
			"heavy": {"dmg": 24.0, "stagger": 32.0, "start": 0.28, "active": 0.12, "recover": 0.36, "lunge": 3.0, "range": 2.2, "arm": 2, "snd": "blade_draw", "knock": 5.0, "wave": {"dmg": 20.0, "stagger": 28.0, "range": 13.0, "width": 1.6, "cross": true}},
			"ability": {"name": "CRESCENT STORM", "desc": "Turns through the air with both blades out and throws five crescents of moonlight in a fan.", "cd": 5.0, "dur": 0.75, "beat": 0.3, "anim": "spin", "fx": [{"t": "aoe", "at": 0.12, "radius": 2.4, "dmg": 12.0, "stagger": 18.0, "color": MOONLIGHT}, {"t": "wave", "at": 0.3, "count": 5, "spread": 0.3, "dmg": 16.0, "stagger": 24.0, "range": 12.0, "width": 1.1, "color": MOONLIGHT}]}},
		{"name": "EVENTIDE", "look": "eventide", "desc": "A curved blade longer than he is, with light running in the steel. Slow, and nobody stays standing.",
			"light": [
				{"dmg": 27.0, "stagger": 44.0, "start": 0.24, "active": 0.14, "recover": 0.34, "lunge": 2.4, "range": 2.9, "arm": 1, "snd": "blade_heavy", "knock": 4.0},
				{"dmg": 38.0, "stagger": 70.0, "start": 0.46, "active": 0.14, "recover": 0.40, "lunge": 4.2, "range": 3.0, "arm": 2, "snd": "blade_corkscrew", "knock": 5.0, "crash": true},
				{"type": "slam", "dmg": 48.0, "stagger": 90.0, "start": 0.30, "active": 0.24, "recover": 0.50, "lunge": 2.4, "range": 3.2, "arm": 2, "snd": "blade_heavy", "knock": 9.0}],
			"heavy": {"type": "slam", "dmg": 56.0, "stagger": 100.0, "start": 0.55, "active": 0.15, "recover": 0.6, "lunge": 1.0, "range": 3.4, "arm": 2, "snd": "blade_draw", "knock": 10.0, "crash": true},
			"ability": {"name": "TIDEBREAK", "desc": "Corkscrews high into the air, comes down blade first and splits the ground in a long line.", "cd": 5.0, "dur": 1.05, "beat": 0.6, "anim": "spin", "fx": [{"t": "beam", "at": 0.62, "look": "rift", "length": 9.0, "width": 1.9, "dmg": 48.0, "stagger": 75.0, "launch": 6.0, "color": MOONLIGHT}]}},
		{"name": "DUSKHAMMER", "look": "duskhammer", "gun": 1, "desc": "A hand cannon. One round at a time, and each one ends an argument.",
			"light": [
				{"type": "shot", "dmg": 34.0, "stagger": 42.0, "start": 0.10, "active": 0.05, "recover": 0.34, "lunge": -0.6, "range": 18.0, "arm": 1, "snd": "none", "knock": 5.0},
				{"type": "shot", "dmg": 34.0, "stagger": 42.0, "start": 0.10, "active": 0.05, "recover": 0.34, "lunge": -0.6, "range": 18.0, "arm": 1, "snd": "none", "knock": 5.0},
				{"type": "shot", "dmg": 34.0, "stagger": 42.0, "start": 0.10, "active": 0.05, "recover": 0.34, "lunge": -0.6, "range": 18.0, "arm": 1, "snd": "none", "knock": 5.0}],
			"heavy": {"type": "shot", "dmg": 58.0, "stagger": 80.0, "start": 0.36, "active": 0.10, "recover": 0.52, "lunge": -1.6, "range": 20.0, "arm": 1, "snd": "blade_draw", "knock": 9.0},
			"ability": {"name": "SUNDERING SHOT", "desc": "Holds one round until it burns, then puts it through everyone in the line.", "cd": 5.0, "dur": 0.95, "beat": 0.36, "anim": "aim", "fx": [{"t": "beam", "at": 0.36, "length": 16.0, "width": 1.0, "dmg": 62.0, "stagger": 80.0, "launch": 4.0, "snd": "handcannon", "color": MOONLIGHT}]}},
		{"name": "NIGHTPIERCER", "look": "nightpiercer", "gun": 2, "desc": "A rifle with three rails round one line of light. Every squeeze is a burst of three.",
			"light": [
				{"type": "shot", "burst": 3, "dmg": 10.0, "stagger": 11.0, "start": 0.07, "active": 0.2, "recover": 0.16, "lunge": 0.0, "range": 16.0, "arm": 1, "knock": 1.2},
				{"type": "shot", "burst": 3, "dmg": 10.0, "stagger": 11.0, "start": 0.07, "active": 0.2, "recover": 0.16, "lunge": 0.0, "range": 16.0, "arm": 1, "knock": 1.2},
				{"type": "shot", "burst": 3, "dmg": 10.0, "stagger": 11.0, "start": 0.07, "active": 0.2, "recover": 0.16, "lunge": 0.0, "range": 16.0, "arm": 1, "knock": 1.2},
				{"type": "shot", "burst": 3, "dmg": 10.0, "stagger": 11.0, "start": 0.07, "active": 0.2, "recover": 0.26, "lunge": 0.0, "range": 16.0, "arm": 1, "knock": 1.2}],
			"heavy": {"type": "shot", "burst": 6, "dmg": 10.0, "stagger": 14.0, "start": 0.24, "active": 0.4, "recover": 0.3, "lunge": 0.0, "range": 17.0, "arm": 1, "knock": 1.6},
			"ability": {"name": "STARFALL", "desc": "Throws himself over sideways and fires right across the crowd.", "cd": 5.0, "dur": 0.8, "beat": 0.28, "anim": "aim", "fx": [
				{"t": "proj", "at": 0.12, "count": 5, "spread": 0.12, "dmg": 9.0, "stagger": 12.0, "speed": 30.0, "color": MOONLIGHT, "size": 0.05},
				{"t": "proj", "at": 0.30, "count": 5, "spread": 0.17, "dmg": 9.0, "stagger": 12.0, "speed": 30.0, "color": MOONLIGHT, "size": 0.05},
				{"t": "proj", "at": 0.48, "count": 5, "spread": 0.12, "dmg": 9.0, "stagger": 12.0, "speed": 30.0, "color": MOONLIGHT, "size": 0.05}]}},
		{"name": "WADDLE", "look": "waddle", "gun": 2, "fish": true, "desc": "One paw round his beak, the other on his tummy. J: rapid fire. K, held: a constant stream. Runs on fish, and a meal lasts a very long time.",
			"light": [{"type": "shot", "auto": true, "soft": true, "fish": 1.0 / 60.0, "dmg": 8.0, "stagger": 8.0, "start": 0.03, "active": 0.15, "recover": 0.12, "lunge": 0.0, "range": 15.0, "arm": 1, "snd": "none", "knock": 0.6}],
			"heavy": {"type": "shot", "stream": true, "dmg": 6.5, "stagger": 6.0, "start": 0.18, "active": 0.1, "recover": 0.2, "lunge": 0.0, "range": 7.5, "arm": 1, "snd": "none", "knock": 0.8},
			"reload": {"type": "reload", "pose": "reload", "dmg": 0.0, "stagger": 0.0, "start": 0.28, "active": 0.22, "recover": 0.3, "lunge": 0.0, "range": 0.0, "arm": 1, "snd": "fish"},
			"ability": {"name": "FULL RELEASE", "desc": "Winds him right up and lets two whole fish go at once. Nobody in front of it stays standing.", "cd": 6.0, "dur": 1.0, "beat": 0.42, "anim": "aim", "fx": [{"t": "blast", "at": 0.42, "fish": 2.0, "range": 7.5, "dmg": 60.0, "stagger": 90.0, "launch": 6.0, "knock": 9.0}]}},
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
	"haneda": [
		{"name": "CHEF'S KNIVES", "look": "santoku", "desc": "Her two kitchen knives: quick cuts up close, and a thrown knife for the heavy.",
			"light": "own",
			"heavy": "own",
			"ability": {"name": "DICE", "desc": "Darts in and dices everyone round her, very fast.", "cd": 4.5, "dur": 0.6, "anim": "lunge", "fx": [{"t": "dash", "at": 0.05, "dist": 5.0, "dmg": 10.0, "stagger": 15.0}, {"t": "aoe", "at": 0.3, "radius": 2.0, "dmg": 7.0, "stagger": 10.0, "ticks": 4, "interval": 0.07, "color": Color(0.85, 0.9, 1.0)}]}},
		{"name": "CLEAVER", "look": "cleaver", "desc": "One huge butcher's cleaver. Three big chops that knock soldiers down.",
			"light": [
				{"dmg": 20.0, "stagger": 36.0, "start": 0.18, "active": 0.12, "recover": 0.32, "lunge": 1.8, "range": 2.2, "arm": 1, "knock": 4.0},
				{"dmg": 22.0, "stagger": 40.0, "start": 0.18, "active": 0.12, "recover": 0.34, "lunge": 1.8, "range": 2.2, "arm": 1, "knock": 4.0},
				{"dmg": 38.0, "stagger": 80.0, "start": 0.28, "active": 0.14, "recover": 0.5, "lunge": 2.4, "range": 2.4, "arm": 1, "knock": 9.0}],
			"heavy": {"type": "slam", "dmg": 44.0, "stagger": 90.0, "start": 0.5, "active": 0.15, "recover": 0.55, "lunge": 1.0, "range": 3.0, "arm": 2, "knock": 10.0},
			"ability": {"name": "CHOP", "desc": "Brings the cleaver down so hard it splits the ground in front of her.", "cd": 5.0, "dur": 0.65, "anim": "slam", "fx": [{"t": "beam", "at": 0.3, "length": 7.0, "width": 1.6, "dmg": 38.0, "stagger": 70.0, "launch": 6.0, "color": Color(0.85, 0.9, 1.0)}]}},
		{"name": "YANAGIBA", "look": "yanagiba", "desc": "A long, thin sushi knife. Clean slices from further away.",
			"light": [
				{"dmg": 9.0, "stagger": 11.0, "start": 0.06, "active": 0.09, "recover": 0.16, "lunge": 3.0, "range": 2.4, "arm": 1},
				{"dmg": 9.0, "stagger": 11.0, "start": 0.06, "active": 0.09, "recover": 0.16, "lunge": 3.0, "range": 2.4, "arm": 1},
				{"dmg": 10.0, "stagger": 12.0, "start": 0.06, "active": 0.09, "recover": 0.16, "lunge": 3.0, "range": 2.4, "arm": 1},
				{"dmg": 22.0, "stagger": 30.0, "start": 0.1, "active": 0.1, "recover": 0.3, "lunge": 4.6, "range": 2.6, "arm": 1, "knock": 4.0}],
			"heavy": {"dmg": 32.0, "stagger": 40.0, "start": 0.22, "active": 0.1, "recover": 0.3, "lunge": 8.0, "range": 2.7, "arm": 1, "knock": 5.0},
			"ability": {"name": "SASHIMI CUT", "desc": "One perfect slice: she flashes past the line and everyone in it is cut.", "cd": 5.0, "dur": 0.55, "anim": "lunge", "fx": [{"t": "dash", "at": 0.05, "dist": 10.0, "dmg": 34.0, "stagger": 40.0}]}},
		{"name": "THROWING KNIVES", "look": "throwknives", "desc": "A fan of little knives. Her normal attacks are throws, from far away.",
			"light": [
				{"type": "shot", "dmg": 8.0, "stagger": 10.0, "start": 0.06, "active": 0.05, "recover": 0.16, "lunge": 0.0, "range": 12.0, "arm": 1, "knock": 1.5},
				{"type": "shot", "dmg": 8.0, "stagger": 10.0, "start": 0.06, "active": 0.05, "recover": 0.16, "lunge": 0.0, "range": 12.0, "arm": 0, "knock": 1.5},
				{"type": "shot", "dmg": 8.0, "stagger": 10.0, "start": 0.06, "active": 0.05, "recover": 0.16, "lunge": 0.0, "range": 12.0, "arm": 1, "knock": 1.5},
				{"type": "shot", "dmg": 14.0, "stagger": 20.0, "start": 0.1, "active": 0.05, "recover": 0.3, "lunge": 0.0, "range": 12.0, "arm": 2, "knock": 3.0}],
			"heavy": {"type": "shot", "dmg": 26.0, "stagger": 30.0, "start": 0.2, "active": 0.05, "recover": 0.3, "lunge": 0.0, "range": 14.0, "arm": 1, "knock": 3.0},
			"ability": {"name": "KNIFE STORM", "desc": "Throws seven knives at once in a wide fan.", "cd": 5.0, "dur": 0.5, "anim": "throw", "fx": [{"t": "proj", "at": 0.15, "count": 7, "spread": 0.13, "dmg": 12.0, "stagger": 14.0, "speed": 28.0, "color": Color(0.85, 0.9, 1.0), "size": 0.05}]}},
	],
	"thor": [
		{"name": "STORM HAMMER", "look": "hammer", "desc": "His own hammer: heavy swings, and a slam that shakes the ground.",
			"light": "own",
			"heavy": "own",
			"ability": {"name": "THUNDER SLAM", "desc": "Slams the hammer down: lightning bursts out all round him.", "cd": 5.0, "dur": 0.7, "anim": "slam", "fx": [{"t": "aoe", "at": 0.35, "radius": 3.3, "dmg": 32.0, "stagger": 60.0, "freeze": 0.8, "launch": 6.0, "color": Color(0.7, 0.85, 1.0)}]}},
		{"name": "BATTLE AXE", "look": "axe", "desc": "A big two-handed axe. Wide swings that hit everyone in front.",
			"light": [
				{"dmg": 20.0, "stagger": 32.0, "start": 0.2, "active": 0.14, "recover": 0.34, "lunge": 1.8, "range": 2.5, "arm": 1, "knock": 4.0},
				{"dmg": 20.0, "stagger": 32.0, "start": 0.2, "active": 0.14, "recover": 0.34, "lunge": 1.8, "range": 2.5, "arm": 0, "knock": 4.0},
				{"dmg": 40.0, "stagger": 75.0, "start": 0.3, "active": 0.15, "recover": 0.55, "lunge": 2.2, "range": 2.8, "arm": 2, "knock": 9.0}],
			"heavy": {"dmg": 46.0, "stagger": 85.0, "start": 0.4, "active": 0.15, "recover": 0.5, "lunge": 6.0, "range": 2.8, "arm": 2, "knock": 9.0},
			"ability": {"name": "WHIRLING AXE", "desc": "Spins with the axe held out: everyone round him gets hit again and again.", "cd": 5.0, "dur": 0.8, "anim": "spin", "fx": [{"t": "aoe", "at": 0.1, "radius": 2.8, "dmg": 14.0, "stagger": 25.0, "ticks": 4, "interval": 0.14, "launch": 3.0, "color": Color(0.85, 0.9, 1.0)}]}},
		{"name": "TWIN HAMMERS", "look": "twinhammers", "desc": "A small hammer in each fist. Quicker, and he never stops swinging.",
			"light": [
				{"dmg": 13.0, "stagger": 20.0, "start": 0.1, "active": 0.1, "recover": 0.22, "lunge": 2.2, "range": 1.9, "arm": 1},
				{"dmg": 13.0, "stagger": 20.0, "start": 0.1, "active": 0.1, "recover": 0.22, "lunge": 2.2, "range": 1.9, "arm": 0},
				{"dmg": 14.0, "stagger": 22.0, "start": 0.1, "active": 0.1, "recover": 0.22, "lunge": 2.2, "range": 1.9, "arm": 1},
				{"dmg": 14.0, "stagger": 22.0, "start": 0.1, "active": 0.1, "recover": 0.22, "lunge": 2.2, "range": 1.9, "arm": 0},
				{"dmg": 28.0, "stagger": 50.0, "start": 0.16, "active": 0.12, "recover": 0.4, "lunge": 3.0, "range": 2.1, "arm": 2, "knock": 7.0}],
			"heavy": {"type": "slam", "dmg": 34.0, "stagger": 65.0, "start": 0.42, "active": 0.15, "recover": 0.5, "lunge": 1.0, "range": 3.0, "arm": 2, "knock": 8.0},
			"ability": {"name": "DRUM ROLL", "desc": "Hammers the ground with both, faster and faster.", "cd": 5.0, "dur": 0.9, "anim": "slam", "fx": [{"t": "aoe", "at": 0.1, "radius": 2.6, "dmg": 10.0, "stagger": 22.0, "ticks": 5, "interval": 0.13, "color": Color(0.7, 0.85, 1.0)}, {"t": "aoe", "at": 0.8, "radius": 3.2, "dmg": 24.0, "stagger": 50.0, "launch": 6.0, "color": Color(0.7, 0.85, 1.0)}]}},
		{"name": "STORM SPEAR", "look": "spear", "desc": "A long spear that crackles. Long pokes, and the heavy throws a lightning bolt.",
			"light": [
				{"dmg": 12.0, "stagger": 16.0, "start": 0.08, "active": 0.1, "recover": 0.2, "lunge": 3.0, "range": 2.6, "arm": 1},
				{"dmg": 12.0, "stagger": 16.0, "start": 0.08, "active": 0.1, "recover": 0.2, "lunge": 3.0, "range": 2.6, "arm": 1},
				{"dmg": 26.0, "stagger": 40.0, "start": 0.14, "active": 0.12, "recover": 0.36, "lunge": 4.5, "range": 2.8, "arm": 1, "knock": 6.0}],
			"heavy": {"type": "shot", "dmg": 30.0, "stagger": 40.0, "start": 0.22, "active": 0.05, "recover": 0.32, "lunge": 0.0, "range": 14.0, "arm": 1, "knock": 4.0},
			"ability": {"name": "SKY SPEAR", "desc": "Hurls the spear: a bolt of lightning down the whole line.", "cd": 5.0, "dur": 0.55, "anim": "throw", "fx": [{"t": "beam", "at": 0.2, "length": 14.0, "width": 0.9, "dmg": 34.0, "stagger": 40.0, "freeze": 0.6, "color": Color(0.7, 0.85, 1.0)}]}},
	],
	"vanilia": [
		{"name": "EAR NUNCHUCKS", "look": "none", "desc": "Her own long ears, swung like nunchucks. Fast, and they never miss.",
			"light": [
				{"dmg": 8.0, "stagger": 11.0, "start": 0.06, "active": 0.09, "recover": 0.17, "lunge": 2.4, "range": 1.8, "arm": 1},
				{"dmg": 8.0, "stagger": 11.0, "start": 0.06, "active": 0.09, "recover": 0.17, "lunge": 2.4, "range": 1.8, "arm": 0},
				{"dmg": 8.0, "stagger": 11.0, "start": 0.06, "active": 0.09, "recover": 0.17, "lunge": 2.4, "range": 1.8, "arm": 1},
				{"dmg": 9.0, "stagger": 12.0, "start": 0.06, "active": 0.09, "recover": 0.17, "lunge": 2.4, "range": 1.8, "arm": 0},
				{"dmg": 18.0, "stagger": 28.0, "start": 0.12, "active": 0.12, "recover": 0.34, "lunge": 4.0, "range": 2.0, "arm": 2, "knock": 5.0}],
			"heavy": "own",
			"ability": {"name": "NUNCHUCKS", "desc": "Spins her ears round and round: everyone next to her is hit three times.", "cd": 5.0, "dur": 0.6, "anim": "spin", "fx": [{"t": "aoe", "at": 0.1, "radius": 2.4, "dmg": 10.0, "stagger": 16.0, "ticks": 3, "interval": 0.14, "color": Color(1.0, 0.5, 0.1)}]}},
		{"name": "BO STAFF", "look": "bostaff", "desc": "A long wooden staff. Long reach, and the heavy sweeps all the way round.",
			"light": [
				{"dmg": 11.0, "stagger": 16.0, "start": 0.08, "active": 0.1, "recover": 0.2, "lunge": 2.4, "range": 2.5, "arm": 1},
				{"dmg": 11.0, "stagger": 16.0, "start": 0.08, "active": 0.1, "recover": 0.2, "lunge": 2.4, "range": 2.5, "arm": 0},
				{"dmg": 12.0, "stagger": 18.0, "start": 0.08, "active": 0.1, "recover": 0.2, "lunge": 2.4, "range": 2.5, "arm": 1},
				{"dmg": 22.0, "stagger": 36.0, "start": 0.14, "active": 0.12, "recover": 0.36, "lunge": 3.5, "range": 2.7, "arm": 2, "knock": 6.0}],
			"heavy": {"type": "slam", "dmg": 30.0, "stagger": 55.0, "start": 0.36, "active": 0.15, "recover": 0.48, "lunge": 1.0, "range": 3.3, "arm": 2, "knock": 8.0},
			"ability": {"name": "POLE VAULT", "desc": "Vaults on the staff onto the nearest soldier.", "cd": 5.0, "dur": 0.8, "anim": "leap", "fx": [{"t": "leap", "at": 0.0, "range": 10.0}, {"t": "aoe", "at": 0.45, "radius": 2.4, "dmg": 28.0, "stagger": 50.0, "launch": 6.0, "color": Color(0.75, 0.55, 0.35)}]}},
		{"name": "CARROT CLUB", "look": "carrotclub", "desc": "A giant carrot from her garden, used as a club. Slow, and it hits like a tree.",
			"light": [
				{"dmg": 24.0, "stagger": 42.0, "start": 0.24, "active": 0.14, "recover": 0.4, "lunge": 1.6, "range": 2.3, "arm": 1, "knock": 5.0},
				{"dmg": 26.0, "stagger": 46.0, "start": 0.24, "active": 0.14, "recover": 0.42, "lunge": 1.6, "range": 2.3, "arm": 0, "knock": 5.0},
				{"dmg": 46.0, "stagger": 90.0, "start": 0.34, "active": 0.16, "recover": 0.6, "lunge": 2.0, "range": 2.6, "arm": 2, "knock": 10.0}],
			"heavy": {"type": "slam", "dmg": 52.0, "stagger": 100.0, "start": 0.55, "active": 0.15, "recover": 0.6, "lunge": 1.0, "range": 3.2, "arm": 2, "knock": 10.0},
			"ability": {"name": "CARROT CRUSH", "desc": "Jumps and brings the giant carrot down on the crowd.", "cd": 5.5, "dur": 0.85, "anim": "leap", "fx": [{"t": "leap", "at": 0.0, "range": 8.0}, {"t": "aoe", "at": 0.5, "radius": 3.0, "dmg": 42.0, "stagger": 85.0, "launch": 8.0, "color": Color(1.0, 0.5, 0.1)}]}},
		{"name": "TONFA", "look": "tonfa", "desc": "Two short batons along her arms. Lots of quick, hard little hits.",
			"light": [
				{"dmg": 7.0, "stagger": 12.0, "start": 0.05, "active": 0.08, "recover": 0.14, "lunge": 2.2, "range": 1.6, "arm": 1},
				{"dmg": 7.0, "stagger": 12.0, "start": 0.05, "active": 0.08, "recover": 0.14, "lunge": 2.2, "range": 1.6, "arm": 0},
				{"dmg": 7.0, "stagger": 12.0, "start": 0.05, "active": 0.08, "recover": 0.14, "lunge": 2.2, "range": 1.6, "arm": 1},
				{"dmg": 7.0, "stagger": 12.0, "start": 0.05, "active": 0.08, "recover": 0.14, "lunge": 2.2, "range": 1.6, "arm": 0},
				{"dmg": 8.0, "stagger": 14.0, "start": 0.05, "active": 0.08, "recover": 0.14, "lunge": 2.2, "range": 1.6, "arm": 1},
				{"dmg": 18.0, "stagger": 34.0, "start": 0.12, "active": 0.1, "recover": 0.32, "lunge": 3.6, "range": 1.8, "arm": 2, "knock": 6.0}],
			"heavy": {"dmg": 28.0, "stagger": 50.0, "start": 0.22, "active": 0.12, "recover": 0.34, "lunge": 6.5, "range": 2.0, "arm": 2, "knock": 7.0},
			"ability": {"name": "TONFA SPIN", "desc": "Spins the batons round her arms and rushes forward.", "cd": 4.5, "dur": 0.6, "anim": "lunge", "fx": [{"t": "dash", "at": 0.05, "dist": 6.0, "dmg": 12.0, "stagger": 20.0}, {"t": "aoe", "at": 0.3, "radius": 1.9, "dmg": 8.0, "stagger": 14.0, "ticks": 3, "interval": 0.08, "color": Color(0.75, 0.55, 0.35)}]}},
	],
}


static func weapons(id: String) -> Array:
	return WEAPONS.get(id, [])


## Put weapon `look` in the toy's hands: removes what's there and builds the new blade(s).
## strip_props: also take off meshes already on the arms (Sheepy's scanned-in blades). Never for
## the simple toys: their arms ARE meshes.
static func dress_weapon(arms: Array, look: String, height := 1.0, strip_props := false) -> void:
	if arms.size() < 2:
		return
	for arm in arms:
		for c in (arm as Node3D).get_children():
			if (strip_props and c is MeshInstance3D) or c.name.begins_with("Weapon"):
				arm.remove_child(c)  # now, so the new one can take the name
				c.queue_free()
	var h := height
	# look -> [model, one in each paw?, how far in towards the middle]
	var kit: Array = LOOKS.get(look, [])
	if kit.is_empty():  # "none": Vanilia's ears are the nunchucks
		return
	for k in ([0, 1] if kit[1] else [1]):
		var side := -1.0 if k == 0 else 1.0
		var w := Node3D.new()
		w.name = "Weapon"
		(arms[k] as Node3D).add_child(w)
		w.position = Vector3(side * 0.05 if kit[2] == 0.0 else -kit[2] * h, -h * 0.22, -h * 0.05)
		if kit.size() > 3:
			w.rotation.x = -PI / 2
			w.position = Vector3(0, -h * 0.2, -h * 0.03)
		if look == "scythe":
			w.rotation.x = -0.5  # the pole leans up and forward
		if look == "throwknives":
			for f in 3:
				Plush.part(w, kit[0], null, Vector3.ZERO, Vector3.ONE * h).rotation.y = (f - 1) * 0.35
		elif look in Arsenal.LOOKS:
			var a := Arsenal.build(look)
			a.scale = Vector3.ONE * h
			w.add_child(a)
		else:
			Plush.part(w, kit[0], null, Vector3.ZERO, Vector3.ONE * h)


const LOOKS := {
	# Sheepy's own four (arsenal.gd); a fourth value means a gun: it points along the arm
	"silverwake": ["", true, 0.0], "eventide": ["", false, 0.06],
	"duskhammer": ["", false, 0.0, true], "nightpiercer": ["", false, 0.0, true],
	"witness": ["", true, 0.0, true], "verdict": ["", false, 0.0, true], "slipstream": ["", true, 0.0], "longline": ["", false, 0.0, true], "waddle": ["", false, 0.0, true],
	"twin": ["twin", true, 0.0], "katanas": ["katana", true, 0.0], "greatsword": ["greatsword", false, 0.06],
	"scythe": ["scythe", false, 0.0], "rapier": ["rapier", false, 0.0],
	"santoku": ["santoku", true, 0.0], "cleaver": ["cleaver", false, 0.0], "yanagiba": ["yanagiba", false, 0.0], "throwknives": ["throwknife", true, 0.0],
	"hammer": ["stormhammer", false, 0.0], "axe": ["axe", false, 0.06], "twinhammers": ["smallhammer", true, 0.0], "spear": ["spear", false, 0.0],
	"bostaff": ["bostaff", false, 0.0], "carrotclub": ["carrotclub", false, 0.05], "tonfa": ["tonfa", true, 0.0],
}


static func has_bag(id: String) -> bool:
	return LOADOUTS.has(id) or WEAPONS.has(id)


## The raw list a toy can pick from on key "u", "i" or "o" ([] if none). Toy.choices resolves
## "own0", "ult" and the rest into real moves.
static func loadout(id: String, key: String) -> Array:
	return LOADOUTS.get(id, {}).get(key, [])


## The same for ability slot i (0 = U, 1 = I).
static func bag(id: String, i: int) -> Array:
	return loadout(id, "u" if i == 0 else "i")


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
		"wave":
			for k in int(fx.get("count", 1)):
				var w = preload("res://scripts/moon_wave.gd").new()
				w.setup(t, fx, t._forward().rotated(Vector3.UP, (k - (int(fx.get("count", 1)) - 1) / 2.0) * fx.get("spread", 0.0)))
		"study":
			Research.sweep(t, fx)
		"volley":
			Research.volley(t, fx)
		"ring":
			t.invuln = maxf(t.invuln, 2.6)  # nobody interrupts this
			Research.close_in(t, fx)
		"hook":
			Rounds.hook(t, fx)
			t.dash_t = maxf(t.dash_t, 0.0)
		"blast":
			Rounds.blast(t, fx)
		"feed":
			Larder.feed(fx["n"])
		_:
			return false
	return true


# ---------- helpers ----------

static func _hit(t, e, fx: Dictionary, dir: Vector3, mult := 1.0) -> void:
	if not is_instance_valid(e) or not e.is_alive():
		return
	if fx.get("panic", 0.0) > 0.0:
		e.panic(fx["panic"])
	var dmg: float = fx.get("dmg", 0.0) * mult * (t.buff_dmg * t.might if is_instance_valid(t) else 1.0)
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
	if fx.get("look", "") == "rift":  # not a beam at all: the ground splits
		if t.rig_anim and t.rig_anim.has_method("crash"):
			t.rig_anim.crash(t, 1.5)
		MFX.rift(t.global_position + fwd * 1.0, fwd, length, col)
		_beam_hits(t, fx, a, fwd, length)
		return
	if fx.get("look", "") == "round":  # a rifle round: the shot itself is drawn by rounds.gd
		_beam_hits(t, fx, a, fwd, length)
		return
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
		SFX.at("el_ice" if fx.has("freeze") else fx.get("snd", "shoot"), a, -4.0)
	_beam_hits(t, fx, a, fwd, length)


## Everybody along the line.
static func _beam_hits(t, fx: Dictionary, a: Vector3, fwd: Vector3, length: float) -> void:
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
		p.dmg = fx["dmg"] * t.buff_dmg * t.might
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
		if fx.get("look", "") != "jar":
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
	elif fx.has("gas"):  # nothing that shines: a clod, or an onion
		var clod := StandardMaterial3D.new()
		clod.albedo_color = Color(0.20, 0.13, 0.07) if fx["burst"] != 18.0 else Color(0.62, 0.36, 0.13)
		clod.roughness = 0.45
		_mesh(flask, _ball(0.12), clod, Vector3.ZERO)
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
	light.light_energy = 0.0 if fx.has("gas") else 1.2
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
	var gas: bool = fx.has("gas")
	if gas:
		MFX.haze(at + Vector3(0, 0.35, 0), Color(col, 0.8), 14, r * 0.75, r * 0.25, Vector2(1.5, 4.0), 1.6)
		MFX.haze(at + Vector3(0, 0.5, 0), Color(col, 0.6), 22, r * 0.7, r * 0.7, Vector2(0.1, 0.5), 2.2, fx.get("life", 4.0) - 0.6)
	else:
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
	if gas:
		fog.visible = false
		disc.visible = false
	if fx.get("orb", false):
		var core := _mesh(root, _ball(0.5), _glow(Color(0.08, 0.0, 0.15), 0.0), Vector3(0, 1.0, 0))
		var halo := _mesh(root, _ball(0.75), _glow(col, 3.0, 0.4), Vector3(0, 1.0, 0))
		var spin := core.create_tween().set_loops()
		spin.tween_property(halo, "scale", Vector3.ONE * 1.25, 0.25)
		spin.tween_property(halo, "scale", Vector3.ONE, 0.25)
	var light := OmniLight3D.new()
	light.light_color = col
	light.light_energy = 0.0 if gas else 1.5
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
