# The gear wheel: what each key is for

Press **R** (or tap the gear button on a phone) and let go. The wheel opens and time stops. Swipe to a slice, then click (or tap) to put it on its key. Every toy has a choice on every key, and every key has one job, the same for every toy:

| Key | Colour | Job | What belongs there |
|---|---|---|---|
| **J** | blue | **WEAPON** | What's in their hands. Changes the J attack string and the K heavy. Only toys that hold a weapon have this: Sheepy, Paddington, Waddle, Haneda, Thor and Vanilia. |
| **U** | orange | **MOVE** | Something they do with their own body: a dash, a leap, a kick, a spin, a slam. Up close. |
| **I** | purple | **POWER** | Something they throw, shoot, set down, cast, drink or shout: gadgets, potions, spells, bombs, guns, buffs. |
| **O** | gold | **ULTIMATE** | The big one, when the meter is full. Two to choose from. |

Rules:

- Every toy has at least **4 moves on U**, at least **4 powers on I** and **2 ultimates on O**.
- The first one in each list is what the toy starts with: usually its own original move.
- Squadmates the computer plays work through their whole list, so you see every move in a fight.
- A toy with weapons has its weapon's special move first on U, so it changes when you change weapon on J.

Source of truth: `game/scripts/gadgets.gd` (`LOADOUTS`, `MOVES`, `WEAPONS`).

## Every toy

| Toy | U · MOVE | I · POWER | O · ULTIMATE |
|---|---|---|---|
| **Ellen** | Kick, Flying Knee, Palm Strike, Crescent Kick, Whirl | Focus, Ki Wave, Battle Cry, Calm Breath | 100 Kicks, Moonlight Kick |
| **William** | Haymaker, Ground Pound, Double Fist, Shadow Step | Dark Fist, Shadow Grab, Dark Wave, Curse, Rage | Eruption, Dark Moon |
| **Sheepy** | *his weapon's special*, Sheep Charge, Leaping Cut, Wool Roll | Double Tap, Shotgun, Rifle, Grenade | Stampede, Blade Storm |
| **Snowy** | Ice Slide, Snow Punch, Avalanche Roll, Shapeshift Pounce | Snowball, Frost, Icicle, Snow Sentry | Blizzard, Ice Age |
| **Rudolph** | Charge, Antler Hook, Belly Flop, Sleigh Run | Bomb, Cluster Bomb, Sticky Mine, Firebomb, Nose Flare | Carpet Bomb, Big Red One |
| **Smanbow** | Blink, Horn Charge, Buck, Star Dash | Blast, Chain Bolt, Frost Lance, Gravity Well, Shield | Dark Nova, Meteor Shower |
| **Waddle** | *his weapon's special*, Slide, Waddle Spin, Peck Peck, Flipper Slap | Fish + Onion, Fish Toss, Stink Cloud, Onion Bomb | Secret Weapon, Big Stink |
| **Bruno** | Pounce, Body Drop, Shoulder Barge, Tail Sweep | Growl, Bone Toss, Sneak, Watchman's Whistle | Old Dog's Fury, Last Stand |
| **Vanilia** | *her weapon's special*, Ear Whip, Rabbit Kick, Belly Bounce | Carrots, Carrot Bomb, Carrot Volley, Giant Carrot | Carrot Rain, Harvest |
| **Snorlax** | Body Slam, Roll, Swipe, Belly Bump | Belly, Snore, Snack Time, Yawn | Sleep Quake, Big Sit |
| **Edith** | Pounce, Scratch, Claw Flurry, Shadow Pounce | Throwing Stars, Smoke Pellet, Vanish, Yarn Trap | Nine Lives, Silent Night |
| **Hedwig** | Dive, Snatch, Talon Rake, Wing Gust | Screech, Feather Darts, Scout's Eye, Owl Pellet | Talon Storm, Night Hunt |
| **Rocket** | Chainsaw, Robo Arms, Shock Punch, Jet Hop | Laser Arms, Bear Trap, Sentry Bot, Zap Trap | Hacked Turrets, Mech Suit |
| **Paddington** | *his weapon's special*, Quickdraw, Bear Hug, Suitcase Swing, Stumble Charge | Study, Marmalade, Hard Stare, Sticky Jar, Hat Toss, Radio Call | Case Closed, Sandwich Break, Air Strike |
| **Haneda** | *her weapon's special*, Slice, Spin Cut, Fillet Dash, Rolling Cut | Knife Fan, Cleaver, Wasabi Bomb, Chef's Special | Omakase, Knife Rain |
| **Thor** | *his weapon's special*, Hammer Smash, Thunder Charge, Hammer Spin, Uppercut | Hammer Throw, Thunderclap, Lightning, Storm Cloud | Storm Call, Hurricane |
| **Little Bright** | Horn Jab, Gallop, Bright Kick, Sunbeam Step | Mend, Sparkle, Healing Draught, Sleep Mist, Swift Tonic, Fizz Bomb | Bright Dawn, Miracle |
| **Sophie** | Zoomies, Tumble, Nip, Butt Bump | Bandage, Bark, Fetch, Medkit | First Aid, Good Girl |
| **Chockles** | Antler Charge, Big Fists, Stomp, Antler Toss | Moose Call, Log Throw, Boulder, Friendly Hug | Moose Quake, Timber |
| **Flopsy** | Sky Kick, Ear Spin, Bunny Hop, Drop Kick | Carrot Toss, Dust Kick, Spring Step, Clover | Moon Hop, Moon Drop |
| **Doudou** | Sky Kick, Ear Spin, Bunny Hop, Split Kick | Carrot Toss, Dust Kick, Spring Step, Clover | Moon Hop, Star Hop |
| **Boubou** | Rainbow Kick, Ear Spin, Rainbow Hop, Paw Flurry | Rainbow Beam, Rainbow Shield, Carrot Toss, Clover | Rainbow Hop, Prism |
| **Lasagna** | Belly Slide, Splash Dive, Flipper Spin, Ice Skate | Water Jet, Ice Patch, Sweater Puff, Snowball Barrage | Mudslide, Tidal Wave |
| **Fizz** | Tinsel Whip, Tongue Lash, Frog Hop, Pine Spin | Bauble Bomb, Fairy Lights, Pine Needles, Rain Cloud | Star Topper, Black Baubles |
| **Dragon** | Wing Buffet, Tail Whip, Claw Dive, Flame Dash | Fire Breath, Fireball, Flame Line, Roar | Inferno, Firestorm |
| **Pretzy** | Tail Slap, Bill Scoop, River Roll, Paddle Spin | Warm Welcome, Spur Sting, Bubbles, Splash | River Rush, Welcome Home |
| **Timmy** | Top Spin, Shell Slide, Headbutt, Shell Drop | Shell Up, Grumble, Old Stare, Lettuce | Grumpy Tornado, Shell Quake |
| **Melon** | Roll Out, Spiky Bounce, Spiky Spin, Curl Charge | Prickle Guard, Quill Shot, Apple Toss, Guard Friends | Bowling Ball, Pincushion |

## Weapons (J)

Each weapon changes the J attack string, the K heavy, the special move at the top of U, and what you see in the toy's hands.

| Toy | Weapon | How it fights | Special on U |
|---|---|---|---|
| Sheepy | Silverwake | a blade of moonlight in each hand: quick cuts, every other one lets a crescent fly; so does the heavy | Crescent Storm |
| Sheepy | Eventide | a curved heavy blade longer than he is: rising cut, 45° corkscrew into the ground, full-circle sweep; charged slam | Tidebreak |
| Sheepy | Duskhammer | hand cannon: one big shot a press, a charged one on the heavy | Sundering Shot |
| Sheepy | Nightpiercer | three-railed rifle: a burst of 3 a press, 6 on the heavy | Starfall |
| Sheepy | Waddle | one paw round his beak, one on his tummy. J held: rapid fire; K held: a constant stream. Runs on fish (60 shots or 10 s of stream each, he holds 6) | Full Release (two fish) |
| Paddington | Witness & Verdict | twin late-90s revolvers, 12 rounds: left, right, left, right, both; K fans six | Crossfire (a sideways dive, firing) |
| Paddington | Long Verdict | both revolvers locked into a rifle, 6 rounds, straight through a line of them | Last Word |
| Waddle | Slipstream | a blade along each flipper: two cuts, a 45° barrel roll, a low belly spin; K shuts them like shears | Torpedo |
| Waddle | Longline | harpoon launcher on his shoulder; K hooks a soldier in, or hauls Waddle to a big one | Deep Haul |
| Sheepy | Twin Blades | his old quick cuts, pistol heavy | Flurry |
| Sheepy | Dual Katanas | 5 fast cuts, lunge heavy | Iai Slash |
| Sheepy | Scythe | every swing sweeps all round him | Reap |
| Sheepy | Rapier | 4 long-reach pokes, lunge heavy | Riposte |
| Haneda | Chef's Knives | her own quick cuts, thrown-knife heavy | Dice |
| Haneda | Cleaver | 3 big chops, slam heavy | Chop |
| Haneda | Yanagiba | 4 long, clean slices, lunge heavy | Sashimi Cut |
| Haneda | Throwing Knives | every attack is a throw, from far away | Knife Storm |
| Thor | Storm Hammer | his own heavy swings, slam heavy | Thunder Slam |
| Thor | Battle Axe | 3 wide swings, charging chop heavy | Whirling Axe |
| Thor | Twin Hammers | 5 quick hammer hits, slam heavy | Drum Roll |
| Thor | Storm Spear | long pokes, heavy throws a lightning bolt | Sky Spear |
| Vanilia | Ear Nunchucks | her ears, 5 fast hits | Nunchucks |
| Vanilia | Bo Staff | long reach, heavy sweeps all round | Pole Vault |
| Vanilia | Carrot Club | 3 huge slow hits, slam heavy | Carrot Crush |
| Vanilia | Tonfa | 6 quick hard little hits, lunge heavy | Tonfa Spin |
