# Afterburn: a pixel war game in the air

What to know before changing anything, for people and for their Claudes. How to play and how to set up: README.md.
The code, models, pictures, sounds, music and words are all made for this game, most of them by the scripts in tools/.

Godot 4.7.2. The Steam Deck comes first (1280 x 800, sticks and triggers); it also fits 16:9, 4K and ultrawide screens.

## Working on it together
- ★ **Read [`VISION.md`](VISION.md) first**: what the game is about, what is decided, what is only an idea, who decides. Something new has to fit it. If it doesn't,
  say so and ask before you build. When something there gets decided or built, change that page in the same pull request.
- Two people and two Claudes work on this, and neither Claude knows what the other one was told. Leave notes: a commit says what changed and why, a
  pull request fills in the form (`.github/pull_request_template.md`), above all "Not tested" and "For whoever goes on from here". Read the open pull requests and the last
  merged ones before you start (`gh pr list --state all`), and open a draft first if you plan something bigger.
- `git pull` before you start. One branch for each change, then a pull request. Nothing goes straight into `main`, and only the owner merges.
- **An idea, or something that should be better? Write a request instead of building it**, unless the person you work for says to build it. Most of the
  building is done on the owner's side. Look first whether it's there already (`gh issue list --state all --search "..."`), read `VISION.md`, ask the person what you
  don't know (not the code: what they want to see, why, how they'll know it's right), then:
  `gh issue create --label enhancement --title "Idea: ..." --body-file FILE`, with these headings, short and in their words: *What is it? / What do you want? / What makes it
  fun, or what bothered you? / How will you know it's right? / How much do you want it? / Your computer and graphics setting / Anything else?*
  Show them the text before you send it. No code, no plan of how to build it, except where they care about it.
- Building a request: only when the owner has picked it. Write "Closes #N" in the pull request, and say there how to try it out.
- New things are measured at all three levels of graphics (`--look 0`, `2`, `1`). MEDIUM is somebody's everyday setting: a chip built into the processor, a
  4K screen, about 720 lines. A Steam Deck at `--look 2` is a fair stand-in for it.
- Everything in this repository is public: no names, addresses, passwords or private notes, in files or in commit messages. Your own notes go in
  `CLAUDE.local.md` and your computer's paths in `tools/local.sh`; git ignores both.
- `tools/lint.sh` says "all clean" and the test pilot has flown what you touched (`tools/play.sh`) before a pull request.
- Git can't merge two versions of `game/data/*` or of the sounds. They are made by the scripts: merge the script, then run it again. If you are about
  to change the map, the models or the cockpits, say so first, so that two people don't do it at once.
- How planes fly, how hard sorties are and how the controls work are matters of taste: ask the person you work for, don't decide alone.
- `build/` is never uploaded. The finished game goes on the Releases page.

## How it is put together (game/)
- `main.gd` starts everything and stacks three pictures: the world (about 400 lines tall, HEAVY up to 1440), the cockpit (`cabin.gd`, its own small space) and the
  lettering (about 267 lines), each blown up by a whole number. It reads the pad, keys and mouse, saves, and drops the world one step coarser for
  the rest of the flight if its picture needs over 11.5 ms (12 on a screen with 60 pictures a second: `world_ms`) for 4 s. The next flight starts a step finer again.
- `craft.gd` is how things fly: real forces for fighters (`fly`), simple paths for bombers and drones (`glide`), wheels (`_roll`). `att` = how it
  really lies, `frame` = the same nose without the bank. `planes.gd` = the player's planes, all their numbers and limits (`SHOW` = their order in
  the hangar, `special` = only for the sorties that ask for it).
- `veil.gd` (`game.veil`) = how well the enemy sees the player. The only place that decides it: whoever shoots, chases or locks on asks
  `veil.sees(foe, reach)` first; `blur()` and `grip()` say how badly they aim. Ordinary planes are always seen. A stealth plane shows only its
  `stealth` share until bomb doors, guns, the afterburner, wheels, the air brake or being close give it away.
- `xplane.gd` (`game.xplane`) = the X-1B: hanging under PELICAN, four chambers, fuel, small jets, heat, and its sortie's steps (`{"x": ...}`). The
  flying is in `craft.gd` (`rocket`: an engine without air, `_small_jets`, `_steepest` = falling belly first).
- `trident.gd` (`game.trident`) = TRIDENT HEAVY, the big rocket, and its sortie's steps (`{"t": ...}`). Nothing of it goes through `craft.gd`: while
  `trident.has()`, `Game._fly` hands every moment to `Trident.fly`, which moves the player itself (launch platform, climb, boosters off, one
  booster landing, orbit), with its own camera (`rig`), sounds and panel (`Hud._trident`). The three platforms are placed from Haven's field, not
  on the map. `PULL_BACK`, `RING`, `ENGINE`, `BURN_S` and `soft` say how hard it is. Its models have a file of their own, `data/trident.bin.gz`
  (`tools/trident.py`), so that they don't get in the way of `models.bin.gz`.
- Four ways to steer (`Snd.opt.steer`): 0 simple (`auto` + `want`, the engine follows `push`), 1 assisted (`_by_hand`: the stick asks for G, a
  computer keeps the path), 2 full real (`bare`, `_full_real`: the stick sets the wing's angle; stalls, spins, no limits), 3 aim (`guided`, `guide`,
  `_instructor`: War Thunder's mouse aim; `aim.gd` moves the circle and its camera). There is no trim: it was hard to use, so the plane carries
  itself. In 1, 2 and 3 the engine follows `lever` (0 to 1, up to 1.1 with the afterburner) while `by_lever` is on. Enemies, Bishop and every
  autopilot use `push`.
- `press.gd` = which buttons are down: ask `Press.on`, `hit`, `strength`, `axis`, never `Input`. While the pad is in use, mouse and keys don't count (Steam
  can turn a pad into a mouse at the same time, and both pulled at the same sight). `Main._tap_or_hold` = buttons with two jobs (Y and View).
- `choice.gd` (`game.choice`) = the target he has picked himself (`who`), and the missiles' lock (`locks`, which writes `mark`). A house or a place on
  the ground becomes a `spot`, a `Foe` that is in no list. `Strike._best_for_guided` and `line_up` ask it first.
- `spy.gd` (`game.spy`) = the binoculars: a camera of their own (`rig`), the plane and the cockpit out of the picture, `World.see_through` for the haze.
  While `spy.on` the right stick and the d-pad are theirs. `air_map.gd` = the big map in flight; `AirMap.airfields` = every runway of a sortie.
- `hands.gd` (`game.hands`) = throttle, flaps, nozzles, wheels, brake parachute, every sound that lasts (`sounds`), what tears off, and the one-line tips a player sees once
  (`teach`). `HANDS`, `KEYS` and `MOUSE` in `main.gd` = every key and button, laid out like War Thunder's. What the two sticks do depends on
  `game.grip()`: "stick", "point" (AIM), "gun" (gunners, bomb camera), "both" (helicopters) or "hover".
- `seats.gd` (`game.seats`) = who the player is: "pilot", a gunner in one of the `DOMES` ("tail", "top", "belly") or "guns" (AC-130). The plane flies itself meanwhile. Also the
  gunship's three guns, its circle and its thermal picture (`thermal` in the shaders: every material has a `heat`).
- `rotor.gd` (`player.rotor`, only for planes with `rotors`) = how a helicopter flies: `Craft._air_step` hands over to it, in all four ways of
  steering (`_helped` for simple, assisted and AIM, `_by_hand` for full real). `lift` = how much more it can carry than it weighs, `_push` = ground effect, thin air
  and its own wash (`sunk`), `keep` / `go` / `steady` = who holds the speed. `lever` is the blades' pitch, `REST` = it carries itself. Helicopters start low and
  near (`Stage._clear_of`), land without gates anywhere level, and have `gear_out` false for good.
- Both sticks (`Snd.both()`, option `heli`, pad only): `rotor.gd: _both_sticks` is a flight model of its own, all the way down; the four ways of steering don't count then
  (`Snd.easy`, `full`, `aims` say no). `Main._both` reads the sticks, `Game.grip()` says "both". Its numbers stand in `planes.gd` (`nose`, `lean`, `tail`, `heave`, `skid`, `lazy`) and were read
  off Battlefield 6's panel in players' films: `look_both.tscn` measures ours against them. `Aim.behind` = the camera that lets one see the tail swing.
- HOVER and FLY (`Craft.hop`: 1 to the hover and stay, 2 off again; `Hands._hop_key`, `_hop`): a computer turns the nozzles; full real has the steps instead. `hop_in` = it stands on its engine, and
  on a pad `Stage.hovers()` gives him the helicopter's sticks (`grip()` = "hover"). What he still holds from before counts for nothing until he lets go once (`Main.calm_l`, `calm_r`). `look_hover.tscn`.
- The rudder under his own feet (`Craft._by_foot`, assisted and full real) turns the nose and leaves it there; the path comes after it. `look_rudder.tscn`. In AIM the tail brings the
  nose on to the circle (`near_by`, `yaw_to`): `look_circle.tscn`.
- `Strike.sent` / `arrived` / `with_dart` = the bomb camera goes with a missile or a rocket, too. Whoever fires something he may want to follow has to call `sent`.
- OSPREY is KINGFISHER with other engines: `jump` plus `pods`. `nozzle` 0 to .918 turns the pods, near the ground never further forward than the rotors have room.
- `crew.gd` (`game.crew`) = gunners who shoot by themselves (`crew` in `planes.gd`: how fast, how hard, how far), each in the arc of his seat in `Seats.DOMES`. `fire()` = the pilot's own trigger (PETREL, ROC): all who
  can turn there, at his target, without a pause. A gun with `shell` fires one of `Seats.GUNS` (`Seats.shell_to`): ROC's heavy one, for walls, and for houses when houses have to go.
  `pods.gd` (`game.pods`) = rockets without guidance: `load.rocket` counts them, `ring` = where one would land and whether something is there by then.
  Trigger = rockets, release button = missile, next weapon = a word to the gunners (`Hands.arms`).
- Their models: `tools/rotors.py`, alone with `-- rotors`, in `data/rotors.bin.gz` with `rotors_moves.json` and `rotors_cabins.json`. A rotor is a hub, blades (seen when it
  turns slowly) and a `disc` (`rotor.gdshader`: what is left of the blades at full speed).
- `kit.gd` (`game.kit`) = what only one plane can do. Ten planes have a file of their own for it, `kit_NAME.gd` (found by the plane's id), every other plane has the empty one. The game asks it at fixed
  places (`flies`, `tick`, `always`, `trigger`, `release`, `touch`, `rig`, `draw`, `tips`, `seen` ...) and knows no plane by name. The trick = the seat button (L3, N), tapped or held; `card` in
  `planes.gd` = its one line in the hangar. Their checks: `dev/flock_NAME.gd`, run by `--part flock` (`--only NAME`). Their models: `tools/flock.py`, alone with `-- flock`, in `data/flock.bin.gz` with
  `flock_moves.json` and `flock_cabins.json`.
  - `kit_x37b.gd` = the small shuttle: its mission's steps (`{"k": ...}`), orbit, braking, the way down; the launch is TRIDENT's (`Trident.rides`), the glide `craft.gd`'s. In the island war: the order
    `shuttle`, rules in `supply.gd`. `Stage.by_itself()` = nobody's sticks but the kit's. `look_shuttle.tscn` flies the way home in all four ways of steering.
  - `kit_magpie.gd` = jammer and turned missiles (`Kit.blur`, `seen`). `kit_kite.gd` = dive, siren (`Foe.ducks`), pull-out; `kit_swallow.gd` = the flip: `Kit.nose()` is where the guns point, `player.ahead()` stays
    where it flies. `look_kite.tscn`, `look_swallow.tscn`, `look_tricks.tscn`.
  - `kit_sunbird.gd` = the laser: `ray.gd` / `ray.gdshader` = a ray of light from here to there (drawn once at the start of a flight, or the picture stands still at the first shot), `_ends` = what stops it
    (ground, wall, cloud), `NEAR_NOSE` = how far to the side its mirror turns. With 7 degrees it needed six times as long for BLUE PATROL as MERLIN: a slow plane gets nobody before its nose.
    Its bill is the moving part `bill` (`Craft.doors`), the glowing gills are `hot`. `look_sunbird.tscn` = big pictures.
  - `kit_cuckoo.gd` = eight prototype weapons (`EGGS`: how rare, how many shots, how often one does what it likes; `fire(what, odd)`), another at every take-off. Their things fly in `always`. `pit.gdshader` = the
    black hole. After a change `look_eggs.tscn`: how often each comes, and what it does to four enemies in 40 seconds (3 to 4 of them, all eight); `--far` = what each does at six distances
    (the BLUNDERBUSS did nothing beyond 800 m), `--shots` = every single shot in real fights.
  - `kit_roc.gd` = the airship and WREN, the small fighter in its claws. `Stage.change_over` puts him into another plane in the middle of a flight and back; the kit stays (`g.kit` is ROC's while he flies WREN), the
    cockpit is built anew (`new_seat`, main.gd). While he is out the ship is `big` (a Craft the kit moves) and `stand_in` (a Foe of our side that can be shot at). `fishes` = a crash of the small one is none.
    `bot_roc.gd` flies it. Its model alone: `look_sunbird.tscn -- --plane roc`.
  - `kit_hornbill.gd` = the crane: a weight on a rope (`_swing`), what it can hold and how heavy that is (`MASS`), what the claw goes for by itself (`_seek`, `goal`, `guide`), where a load would come down (`lands`, the
    ring), how hard it falls (`_smash`), boulders (`rocks`: Foes in nobody's list, side 0), pilots on the ground (`men`), our own guns in the order `move` (`Supply.claw_from`, `carried`). What hangs there is `shut` and
    `led`, and `Kit.on_us` keeps him from crashing into it. The weight goes into the blades' own numbers (`_weigh`). Its computer always helps (`Hands.alone`), and with the claw down and hands off it stands over
    the thing (`Rotor.spot`). `spares` = what its own gunner leaves alone. `bot_hornbill.gd` flies it (`play.sh ... --isle airstrip,move,0.3 --posts flak:1 --plane hornbill`). After a change:
    `look_crane.tscn` = somebody who is no machine flies it (eyes a quarter of a second late, unsteady thumbs): `--free --ring` as it is meant, `--probe` = the moment the claw closes, at every speed.
  - `kit_potoo.gd` = OSPREY plus the AC-130 plus stealth: at its guns the kit moves it itself (`_hang`: right over the place), the guns are `seats.gd`'s, in a turret under the belly (`below` in `planes.gd`,
    `Seats._look_below`: the sight goes through straight down as well, up in the picture is where the nose points). `Kit.bang` = how much of a gunshot each gives away, `near` = how close anybody sees it (veil.gd).
    `look_potoo.tscn` = where it hangs and who notices what.
  - `wingman.gd` = planes of ours that take orders (a `Foe` with side 0), `flight.gd` = what their leaders share, `kit_goshawk.gd`, `kit_owl.gd`; `look_wing.tscn [-- --only owl --fights --ground]`.
  - `kit_starling.gd` = the flock: sixty birds as rows in a few arrays (`how`: with him, after somebody, coming), no nodes and no `Foe`s, drawn as two MultiMeshes (wings up, wings down: `starlet_up`, `starlet_down`).
    With him a bird is worked out from him, so that none falls behind however fast he is; `_place` = the shape of the cloud, `_in_the_wall`, `_after`. `BITE`, `COST`, `DODGES`, `JOINS` = how strong it is:
    `look_starling.tscn` (four fighters at once take 27 s and 40 birds; GOSHAWK's drones a minute). Thinking costs 0.1 ms.
  - `kit_diver.gd` (`Diver`) = what DIPPER and EMPEROR share, `kit_dipper.gd` and `kit_emperor.gd` only their own numbers and tricks: `under` is its own way of flying (`_swim`), `touch` lets it in, `_comes_out` lets it leap; `eels` = torpedoes that steer, `_listen` = who hears it (speed, distance, depth), `charges` =
    depth charges, `keels` = the red part of ships' hulls (their models end at the water), `motes.gdshader` = what drifts by. `Kit.deep()` = he is down there: camera, warnings, wind and shadow ask it; `Kit.swims(at)` =
    water deep enough. `bot_dipper.gd` flies it (FLEET in about a minute, MERLIN four).
  - In and out of the water nothing may jump: `eye_at` pushes the camera to his side of the surface within half a second (it used to be one picture: 28 m), the engine's push builds up and dies away (the camera's distance hangs
    on it), `_goes_in` / `_comes_out` keep speed, lean and path, and `_bend` is the way back over the top, moved by the kit itself. `returns` = this leap comes back by itself. `turn_v` = stick (`turns`) and rudder (`tail`); on a pad the
    right stick is the rudder down there (`Main._head`). After a change: `look_leap.tscn` (no picture; `--jumps` names every frame in which something jumps, `--plane emperor`), then `--part flock --only dipper [--bits leap,scope]`.
  - `periscope.gd` (`Kit.tube`, null = none) = the binoculars under water: spy.gd and hud.gd ask it. `ask` brings the plane to periscope depth first (`rise`, `pace`), `seen` = whom it can see (a hill in between hides them), `_next_one` turns
    the glass, `under_cross` = whom a torpedo would go for. What he has picked is locked after a leap wherever it is (`Diver.lock_round`, `KNOWS_S`).
  - THE TRENCH: `trench.gd` = its walls as sums (`gap`: how much free water, sideways mostly), the same ones as in `trench.gdshaderinc`: change both, then `look_trench.tscn` compares 4,096 places and says whether nothing but
    deep sea lies over it. `Trench.room(at)` = the same for any place in any sea, `away` = which way out of the rock, `way_on` = for whoever steers by himself, `shelf` = a ledge to lay something on. `World.land` knows nothing
    of it (70 m, flat). `deep.gdshader` with `TRENCH` draws it (`World._deep_shader`); `lamp_p`, `ping_w` and the four fires (`Fx.light(..., hue)`, `sea_light`) are global, so rock, animals and planes are lit alike.
  - `beasts.gd` (`game.beasts`) = who lives where, brought at `COMES` and taken away at `GOES`; shoals, kelp and visitors in any other sea; `LOG` and what has been found (`Snd.opt.deep`, saved with the options). `beast.gd` =
    one of the big ones: a line of 24 places from nose to tail, the nose swims and the rest follows (`_trail`), `beast.gdshader` bends the model along it. Dangerous ones are `Foe`s of the kind "beast" (`shut` = he can't tell where
    it is), `LIVES` = the depths nobody gets it out of. `the_eye.gd` = the bottom. `log_page.gd` = the log's picture. Models: `tools/abyss.py`, alone with `-- abyss`, in `data/abyss.bin.gz`. Pictures: `look_beasts.tscn`.
    Checks: `--part flock --only emperor [--bits eye,kraken]`. The missions' steps are `{"k": ...}` too (`Diver.step`, EMPEROR's `_story`); `bot_emperor.gd` flies them.
  - `World.under(eye)` = the picture under water: `deep.gdshader` instead of the land's shader (its own full-screen square, never both), and the water's light and haze in the same global numbers every other shader reads
    (air.gdshaderinc), so that everything else needs to know nothing. The sea floor is the map's own height below zero, 70 m at the deepest. `look_deep.tscn` = eight views, `--cost`. `Snd.muffle` = how it sounds.
  - `tin_fish.gd` = a torpedo in the water, `fish_kit.gd` = its sight, `hull.gd` = a boat's hull (landing on water, floating, starting), `rafts.gd` = pilots in the sea, PUFFIN's five gunners are `crew.gd` and `Seats.DOMES` (`mounts`: their barrels turn, `Craft.aims`; `look_gunners.tscn` measures their fights), `kit_cormorant.gd`, `kit_puffin.gd`;
    `look_seabirds.tscn`.
  - `kit_petrel.gd` = a way of flying of its own (`flies`): a hull that rides on the air above the water; `berth` = where it is at home, `no_use` = where it is no use. `_over` = the computer that lifts it over
    land, towers and ships when nobody does (as late as it can: up there it is seen), `_wall` = what is too steep for that. `look_petrel.tscn` flies it 176 times straight at a coast: 3 lost with nobody at the stick,
    2 with somebody who heeds the warning (170 and 95 before that computer). Its big missile (`Skimmer`) takes what he has picked, without a lock.
  - `kit_stork.gd` = paratroopers and crates; an
    island from the air goes through the same orders (`Kit.mission` changes the steps, `report` says what came of it), the order `bring` is new.
    STORK has to take an island alone: `bot_stork.gd` flies it (`play.sh ... --isle seal+island,blind,0.9 --plane stork --high 1600 --fast 4`, `--wide 350` = a pilot who can't aim); before the men opened their parachutes
    low and went on from gun to gun by themselves it won two of six. `look_petrel.tscn`, `look_stork.tscn`, `bot_petrel.gd`, `bot_stork.gd`.
  - Slow planes need numbers of their own in `planes.gd`: `firm_at` (how much air the tail needs: without it nothing flies level below about 250 km/h), `sag`, `off_at`, `lands`.
- Moving parts (flaps, ailerons, tails, rudders, air brakes, swinging wings, nozzles): `with p.moving(...)` or `p.hinged(...)` in `models.py` tags the
  faces; the script writes the whole plane (`merlin`: shadows, wingmen, wrecks), the body without them (`merlin_b`), each part (`merlin_m1` ...) and
  `data/moves.json` with their hinges. `Craft.dress_plane` puts them together, `_show_surfaces` turns them.
- `wounds.gd` (`game.wounds`) = what has been shot off the player's plane: which part a hit goes to (`_where`), what each can take (`SHARE`), what flies off (`let_fly`), a wing tip in a tree (`clips`),
  the small picture. `Craft` flies by the numbers it writes (`area`, `ail_k`, `tail_k`, `fin_k`, `eng_k`: `_with_what_is_left`, `_torn`, `more_lift`). No plane has a model for it: the shaders leave
  out what is missing (`wound.gdshaderinc`, in the model's own metres; `inside.gdshader` = the hollow behind it), and `Wounds.dress` tells any plane's materials. `rip` = an enemy loses a wing.
  Where to cut comes from the moving parts (`moves.json`): a new plane needs nothing, or `torn` in `planes.gd` where the usual place would leave something hanging in the air (PUFFIN's float stayed behind when
  its struts went with the wing tip): `look_wounds.tscn -- --list | grep CUT | tools/torn.py` says so for all of them. And look at it: `look_wounds.tscn -- --list` = what each can lose, `--fly` = does each still fly in every way of
  steering, `--out DIR --three` = pictures. Checks: `--part wounds` (`dev/keys_wounds.gd`); `--step hitch` = does the picture stand still when the first piece comes off (55 ms on a Deck, until
  `Wounds.warm_up` drew that shader once at the start of a flight: whatever has a shader of its own and turns up in the middle of a fight needs that).
- `picker.gd` = THE BOARD, the page where a plane is picked: shelves (`KINDS` in `planes.gd`: a new plane has to stand on one of them), details on X (`how` in `planes.gd` = how to use it, line by line, `{seat}` = the button).
  `album.gd` = its small pictures, taken from the models while the game starts and the screen is still black: nothing to paint. `turntable.gd` = the camera round the plane there. Checks: `--part board`.
- GOSHAWK's drones have small missiles (`darts`, `mini` in `Foe.TYPES`, `Missile.small`) that load again beside him; their panel says what the button would do now (`kit_goshawk.gd: _would`). One down, they take the next one (`_goes_on`). Measure for its strength: its two drones alone are as good as OWL's four fighters
  (four enemies at once, nearly all of them down in a minute). After a change: `look_wing.tscn -- --only goshawk --fights`, and `owl` beside it.
- `stage.gd` = what a sortie is made of (spawning, questions about it); `game.gd` builds on it: one sortie's rules, guns, crashes, landing,
  cameras, and the step runner that plays a sortie's story. `sorties.gd` = every radio line and every sortie as a list of steps; from number
  `STRIKES` on they are THE WAR (all open from the start), the last one (`FREE`) is free fire. `only` = the planes a sortie can be flown with.
- The world is one square of 32,768 m that repeats without a seam. A quarter of it are the islands, with Haven in their middle
  (`World.LEFT`, `World.TOP`); everything old stands on them, so their numbers never change (`world_gen.py: old_islands`). The other three
  are the desert (east), the frozen north (its fjord opens towards Haven's north) and the jungle (`tools/lands.py`). `World.climate(x, z)` says
  how much of each a place is; the shader has the same sums, and draws other ground, trees, houses, water and air by it. The map is two
  pictures: heights alone (`world.bin.zst`, read at every step of a ray) and `cover.pix` (forest, rock, distance to the coast, and "odd":
  ground of a kind of its own, which is salt, ice, lava or the lake behind the dam, depending on the land).
- `sites.json`: every place a sortie needs. Those on the islands are given where they lie round Haven, those beyond in their own land: use them
  as they are (`Stage.place_of`), never the nearest copy. `lines` = the canyon, the fjord, the valley below the dam. `grounds` = level ground
  for a runway and a camp on many islands, with free approaches and how near ships can come; nothing uses it yet.
- A sortie's `home` is the airfield that is ours in it (`Sorties.HOMES`, `Stage.settle_home`): `game.field` is always that one.
- `flood.gd` = the water after the dam breaks: a strip along the valley's line, whatever it reaches is swept away.
- `town.gd` (`game.town`) = buildings by the hundred: the city (`data/city.json`), the three other towns (`data/safran.json`, `koldvik.json`,
  `mokara.json`; `town.here` = the plan of the one that stands, `town.centre` = its middle) and the camps round the bases (`Bases.around`). One MultiMesh for
  each kind, a grid to find them, no thinking. It also fells the villages' houses, which only the land's shader draws (`World.house`). Everything
  that explodes goes through `strike.blast`, which asks the town as well.
- `rooms.gd` = buildings that break where they are hit. `tools/rooms.py` cuts every building's model into rooms of about 2.7 x 3 x 2.7 m
  (`data/rooms.json`); from its first wound on a building has a `Rooms`: two bytes a room, what is left and how black it is, in one stack of
  pictures on the graphics chip. `toon.gdshader` with `OPEN` (switched on by `Models.open_up`) walks each eye ray through the missing rooms
  until it meets a floor, a wall or a room, and only that version writes DEPTH; whole buildings keep the fast shader. `Town.wound` takes the
  bite, `Town._settle` decides what falls (`Rooms.cut_at`: a floor that has lost too much; `Rooms.loosen`: what hangs out too far),
  `Town._fall_of` makes a falling piece out of the same model with its own rooms. The bases' buildings (`Foe`, kind "site") use the same
  rooms for their looks and for what gets hit; whether they fall their strength decides. Without rooms, all or nothing: cranes, water
  towers, the gasholders, gas stations, bridges, watchtowers, munitions bunkers, trees and the villages' houses.
- Bullets never bring a building down: `Town.peck` and `Game.gun_harm` keep that promise, `look_break.tscn -- --proof` checks it. Whatever
  is new and shoots small rounds has to go through them. `Seats.GUNS` says what the 40 and 105 mm do (`bite`, `tear`, `wall`).
- `siege.gd` (`game.siege`) = the waves of Free Fire (step `{"siege": "here"}`, over the town chosen from `Sorties.PLACES`): `UNITS` = what each enemy costs, `THEMES` = the deck. It works
  round any town centre: `start(middle)`; in the four towns they keep to the streets, elsewhere they find their own way (`way`). Between waves it asks
  (`Stage.siege_asks` -> `Screens.show_wave`). New enemies: `Foe.TYPES` and `tools/army.py`. A new kind of building with a flat roof belongs
  in `Siege.ROOFS`, and in `WHAT` of `tools/rooms.py` if it is to break room by room.
- THE ISLAND WAR is nine files. The first four are the war itself, the others what we build and send (step 2, below). `isles.gd` = its rules and nothing else: a dictionary (`d`) that is saved as it is, what can be ordered
  (`plans`), what an order leads to (`after`), what the enemy does at night. It knows no planes and no pictures, so that two players or a
  server can use it later: keep it that way. `orders.gd` turns an order into a mission with the same kind of steps as `sorties.gd`
  (`Sorties.ISLE`; its own steps: `trip`, `ours`, `landing`, `take`, `invasion`, `repelled`). `beach.gd` (`game.beach`) = those steps: where ships can
  land (`find`), the landing ships and what is sent against them, transports, our flak, the flag, and the result for the rules (`report`).
  `warmap.gd` = the map on the screen. After a change to the rules: `look_isles.tscn` plays a thousand wars in seconds (`tools/run.sh` or `--headless`).
- Step 2 of it: `supply.gd` = crates, oil, fuel, routes, what can be built (`KINDS`), support for attacks, the rocket's days and fuel. Rules only, all of
  it lies in the same dictionary: an island's `posts` are `[kind, east, south]` from its runway's middle, `(0, 0)` = command finds a place.
  `cover.gd` = what the ground does to them: `ways` (where ships can land), `sees` and `fan` (what a gun reaches), `why_not` and `slots` (where something can stand),
  `gap` and `way_taken` (where they come), `gear` (where the factory, oil field, launch site stand). Everything about an island is worked out once and kept.
  `post.gd` (`game.beach.post`) = MAN THE GUNS: one more seat (`seats.at = "post"`), and the shells of all coast guns (`Beach._pull_a_gun` = the one the crews bring if none sees the beach). `fort_map.gd` = one island from close up, with the
  cursor. `beach.gd` puts it all on the ground (`_our_posts`), switches the power (`relight`) and says what is left. Their models: `tools/forts.py`, `data/forts.bin.gz`.
  The island in it is a model (`table.gd`, `table.gdshader`: a mesh lifted by the shader from the game's own heights; tints, lines, light from the north-north-west, what
  the guns see as rows of a picture made by `Cover.fan`), in a viewport of its own that `Main._lay_table` puts under a hole in the lettering (`hole.gdshader`).
  `fort_card.gd` = what there is to know about the gun in his hand, `rehearsal.gd` = their landing played through with the crews' own numbers (change those in `foe.gd` or `post.gd`,
  and it follows; the ship's size and strength stand there again). `Cover.lane` = a way in piece by piece: who sees it, from how far apart. Crossfire: `Cover.CROSS`,
  `Post.CROSS_MORE`, `Post._crossed`. An island's `ground` = how well the player's guns stand (`Cover.worth`), which `Isles.alone` adds.
  How strong guns are: `Post.HIS`, `THEIRS`, `LOAD_S`, `CREW_S`; what they are worth to command: `Supply.KINDS.worth`.
- `shell_cam.gd` (`game.beach.post.eye`) = at those guns: the camera that follows his last shell or missile while the look button is held (`on`), and the
  spotter (`missed_by`, `marks`). Whatever draws or steers there asks `eye.on` as well as `strike.watching`. The zoom's steps: `Post.POWER`, one more for
  each level of the gun; `clear` = how much haze good glass takes away, much less in bad weather and at night, so that `veil.gd` keeps the last word.
- GREAT AUK, the last battleship (sortie `auk`, and `escort` with `"auk": true` in the island war), is six files. `flagship.gd` (`game.ship`) = the ship: seats
  ("guns", "flak", "bridge", all with `seats.at = "ship"`), helm, gunnery, what her crews do without him, damage, the steps `{"s": ...}`. `sea_fight.gd` (`ship.sea`) = the battle: the three
  ways through (`LANES`), convoy, what comes when (`due`), planes, boats, torpedoes, smoke, choices (`ask`), and all big shells: `_lands` is the only place where they hit ships, `_worth` the
  only one that says how much more a hit counts. `rival.gd` = a ship that shoots back. `deck_jet.gd` (`ship.jet`) = the jump jet: while `ship.away`, `game.player` is an ordinary plane and
  the ship runs herself. `hulk.gd` = her looks and BEHEMOTH's, turrets that turn. `ship_panel.gd` = her panel. Ask `ship.aboard()` (he is at one of her posts) or `ship.on` (she is part of the mission).
  Both sides find the range the same way: `fix` (0 to 1, how well it is known) and `bias` (how far off until then); turning and smoke take it away. `BIG_FAST` and `FALL` = how high a shell's arc is: with a flat one nearly every shell strikes a ship's side, and nobody has to
  find the range. Nobody to fight for 7 s: `_hurry` brings what comes next. Models: `tools/dread.py`,
  `data/dread.bin.gz`, alone with `-- dread`. In the war's dictionary: `auk` (what is left of her), `big` (BEHEMOTH still sails); the rules are in `supply.gd` (`why_no_auk`, `auk_back`).
- Supply runs (orders `hunt`, `escort`): `convoy.gd` (`game.convoy`) = the ships or planes, their lane (`lane`: open water between two islands), who guards and who
  attacks them, what came through (`report`). `Orders._run` makes the mission, `Isles._run_over` says what comes of it: at once, one a day (`d.ran`), no night in between. `drill` = practice at the
  guns: `Main.next_day` lets the war know nothing of it.
- Weather and night: `Isles.sky(i, ahead)` = clear, storm or fog, worked out from the war's seed (nothing of it is saved); `Orders._sky` turns it into the
  mission's `day`, `murk` (how much of everybody's sight is left, `SEES`), `night` and `gusts`. In the air only `veil.gd` decides what that means (`dim`, `share`,
  `crews` = our own guns, which need a radar then); `Game._gusts` = what a storm does to the plane. `d.dark` = their next attack comes at night.
- Air raids: `raiders.gd` (`game.raiders`, steps `airraid`, `stopped`), the order `intercept`; what bombs cost: `Isles._bombed`, what the guns stop alone:
  `Isles.umbrella`. Submarines: `subs.gd` (`game.convoy.subs`): under water a `Foe` is `shut`, so nothing can lock on to it; `Strike.blast` tells it about bombs.
- Every whole runway of ours is home: `Beach.our_runways` and `_nearest_runway` move `game.field` to the nearest one. Never remember `game.field` over a flight.
- Better guns: a post may have a fourth number, its level (`Supply.level`), and `RATE`, `AIM`, `TOUGH`, `WORTH` say what that does; `Foe.improve` puts walls round it
  (`ring_2`, `ring_3` in `tools/forts.py`). `tarmac` and `hangar` are numbers of the island (`Supply.FIELD`).
- `ranks.gd` = points and ranks (`save.pilot`), counted in `Main._done`. `earn` in `planes.gd` = the rank a plane takes. Their models: `tools/prizes.py`, and a
  cockpit each in `models.py`.
- A war from 1.4 goes on: `Isles.from_save` checks what it reads and `_mend` adds what is missing. Whatever is added to the dictionary has to go there.
- Side 0 is ours, also on the ground and at sea: `Foe._site` lets our flak look for one of theirs, `Foe._sail` steers ships that have somewhere to go
  ("sail", "ashore", "stalk"), `Game._shots` lets their fire hit our ships. Whoever spawns something of ours has to set `side = 0`.
- `Stage.way_in` = some runways have a mountain at one end (`free_end`). Take-off, the landing gates, the pointer home, enemy fighters and the test pilot
  ask it; so must whatever else starts or lands somewhere.
- `havoc.gd` = every number that says how much of a mess there may be (pieces, dust, smoke, how long and how far).
- `look.gd` = how much the picture may cost: three levels, everything that differs between them in one place. 0 = NORMAL, the Steam Deck and
  ordinary PCs, 1 = HEAVY, a big graphics card, 2 = MEDIUM, in between (last because saves remember the number; `ORDER` = as the menu goes).
  `rich()` = MEDIUM and HEAVY, `heavy()` = only HEAVY. MEDIUM starts at 720 lines and gets coarser in up to three steps (`COARSER`, `_keep_up`). The player switches under Options, GRAPHICS (`Main.set_look`, at once); tests with `--look 0`, `1` or `2` and `--lines 720`.
  HEAVY is as sharp as the monitor (`LINES`) and has bigger blasts (`BLAST`: only to look at, damage is the same at every level).
  Shaders ask `lavish` (1 only for HEAVY); the land's shader gets other numbers written into it (`LAND`).
  The look (since 12-26, picked by the owner): refined pixel art, the same on all three. No dots between two tones: clean steps (`rung` in `air.gdshaderinc`, `steps` in the
  land's shader; HEAVY has twice as many), five hues from shade to light (`five`), light that turns gold and shade that turns blue (`painted_light`: whatever is lit goes through
  it). Clouds: `BIG` and `TALL` stand in the shader and in `world.gd`, which asks them for flying into one; `clouds` = towers, `deck` = the same from high above. `low_mist`,
  `beams` = mist in the valleys and the sun in it. `city_burns()` = is the night red from below. `heaven` = what metal and glass reflect. HEAVY has no ink lines
  (`outline.gdshader`) and smooth edges (`Look.EDGES`).
  Fine detail has to fade BEFORE it gets smaller than a pixel (`w` = metres for one pixel), and a colour step needs a soft edge, or it flickers in flight:
  `look_moments.tscn -- --calm` moves the camera by half a pixel and counts what jumps (jungle on MEDIUM: 2.4 % with the old look, 8 % at first, 4.8 % now).
  `look_moments.tscn` = eight frozen moments at any level, with what they cost; `look_rich.tscn -- --scene blast` (or `night`, `low`, `street`) = four more.
- Rounds in the air are all drawn by `Fx.draw_tracers` with `tracer.gdshader`: at least a pixel or two wide at any distance, white hot for the
  thermal camera. The gunship's fall and keep the plane's own speed; `Seats._shoot` aims ahead of both.
- `machines.gd` (`game.machines`) = robots, hives, trucks (`Foe` kind "bot"): streets, bridges, roads, the giant and its beam. A robot has no moving
  parts: the shader swings whatever hangs below its hip (`walk.gdshaderinc`, `gait` in `Foe.TYPES`).
- `ground.gd` = burnt ground, dirt roads and fallen houses as two small pictures for the shader. `sun_cam.gd` = the shadows: a camera on layer 20
  that looks along the sun and notes distances (`cast_sun` in `war.gdshaderinc`). Whatever should throw a shadow needs that layer
  (`Models.make` sets it). `war.gd` = flak, far fires, searchlights and the last touch on the picture (`grade.gdshader`).
- `strike.gd` (`game.strike`) = bombs: letting go, the fall, each kind's blast, buildings coming down into their ruins, fires, craters, the bomb
  camera, the bomb sight; also what a base does while it can (fighters taking off, a countdown, its electricity). `bomb.gd` = the kinds and
  their numbers, `planes.gd` = who carries how many of each (`load`), `bases.gd` = what stands where on the nine enemy bases.
- `foe.gd` = everybody else and the ground targets (the TYPES table has all their numbers). `hud.gd` = sights, markers, radio, the bomb camera's
  and the bomb sight's picture (`scope.gdshader` = its eyepiece). `screens.gd` = menus.
- `air.gdshaderinc` = haze and the bend of the world, shared by every shader. `terrain.gdshader` draws the whole world in one full-screen square: one
  ray per pixel over the height map, a second through the clouds, then the sky up to space. Above `GLOBE_LO` the far ground turns into `globe`:
  continents and weather from five sizes of noise, because the map repeats; `limb` = the thin blue air seen from outside. `world.gd` has the times of day and the same sums
  for the ground (`sunk`, `thin`, `roof_y` must stay equal to the shader's).
- A face with alpha .62, .65 or .68 is a front with windows: `toon.gdshader` draws them, lit, dark, broken or burning. Never model windows for the
  city.
- `cabin.gdshader`: the sun comes through the real openings of the cockpit. `data/cabins.json` tells the game where the screens are.
- A base = levelled ground on the map (`world_gen.py`, which also marks it .32 "rocky": no houses there) + its yard, one model with the roads and
  fences (`yard_...` in `buildings.py`) + the buildings (`bases.gd`, in the same metres east and south) + for each building a `ruin_...` model.
- `dev/` = the test pilot and test pictures. Not in the real build.

## Tools (tools/)
- Make the parts: `world_gen.py` (uses `lands.py`; needs `zstd`, about 4 GB and a few minutes), `noise_gen.py` (maps, mountain shadows, enemy bases, the city's ground), `models.sh` (Blender: `models.py` =
  machines and cockpits, `buildings.py` = the bases, `city.py` = the city, its ruins, its streets and where everything stands, `towns.py` = the same for
  the three other towns, and the refinery, the silos, the dam, `robots.py`,
  `fleet.py` = the bombers, stealth planes and the X-1B, `prizes.py` = the enemy's fighters as the player flies them, `forts.py` = the coast gun and the generator, alone with `-- forts`, `trident.py` = the big rocket and its platforms, alone with `-- trident`, `rotors.py` = COBRA, HERON, HORNBILL, OSPREY and POTOO, alone with `-- rotors`, `dread.py` = the battleships, their planes and boats, alone with `-- dread`, `army.py` = tanks, helicopters, roof guns, `shapes.py` = what all use; at the end `rooms.py`, which can also run alone in two seconds), `faces.py` (uses `cockpit.py`; strip the pictures afterwards, Blender writes paths into them), `font.py`, `sfx.py`,
  `music.py`, `voice.py` (Kokoro; rerun with a line's id after changing it).
- `gaps.py` = does a piece of a plane hang in the air? (Reads the finished models; run it after changing or adding a plane. What hangs under a wing needs a `pylon`.) `names.py` (part of `lint.sh`) = does one name stand
  for two things? Two branches that do that merge without a word, and then a whole file doesn't load: it happened five times when the ten planes were joined.
- `lint.sh` must say "all clean". `build.sh` = build/afterburn, `build.sh Test` = the same with the test pilot in it. A new class file needs
  `tools/run.sh import` before the game finds it.
- `play.sh SECS W H --sortie N --plane swift --view cycle --shots 4` flies and takes pictures (N counts from 0, or is
  a sortie's id; 13 to 33 = the war, 34 = free fire, 35 = the island war (use `--isle` or `--war`); free fire with `--place 0` to `3` = which town; -1 = Endless). It flies by the circle; `--stick`, `--full` and `--easy` = the other three ways. More: `--log`, `--easy`, `--up 20000`, `--dive`, `--land`, `--head 0.4,0`, `--from S`, `--view sight`, `--kind fire`, `--bombcam`
  (holds the bomb camera after each drop), `--camonly` (pictures only then), `--waves 5` (Free Fire: goes home after so many). `tour.sh "0 1 2" "1 2" --plane condor` flies many and prints one line each.
  `AB_WHO="--keys pad" tools/play.sh 1200 1280 800 --shots 1` presses every control, `--part trident` (or `ship`) after it only that piece, `--keys keys` the same by keyboard and mouse (start with an empty AB_DATA folder). `soak.sh 720` watches memory.
- `res://dev/look_flight.tscn` prints every plane's speeds, turns, climb and stall; `look_aim.tscn` how each flies to the circle, and the gunship's
  round; `look_space.tscn -- --out DIR --day noon` = the world from 9 to 140 km up; `look_hands.tscn` what throttle, flaps, full real, spins and the nozzles do; `look_kick.tscn` whether full real calms down after a kick; `look_rotors.tscn` how the helicopters and OSPREY hover, climb, turn, stop and land in every way of steering; `look_top.tscn` flies the overhead view from 120 places and counts who hits the ground; `look_planes.tscn -- --out DIR` = pictures of
  the planes with everything moving (`--nose` = their windows from close up). `look_city.tscn --hurt 20 --day burning --bots --thermal` = the city; `--place 1` to `3` = the other towns; `look_areas.tscn` = the three
  lands from the ground, from flight height and from high up; `look_flood.tscn` = the dam breaks; `look_war.tscn --sortie 21 --at marcher`
  = close-ups of robots and trucks; `look_count.tscn` = how many buildings each place has; `look_cost.tscn` = what the city costs the graphics chip
  (start it with `AB_HZ=1000` and `--disable-vsync`: with little to do the chip clocks down and every number is too high).
  `look_break.tscn --kinds c_tower --gun 2 --hits 4 --same` = shells (0, 1, 2), `bomb` or `rocket` on one building, `--base command` = on a base's;
  `look_guns.tscn --gun 0` = the gunship's fire from five places; `look_siege.tscn --at safran` = do the waves work in another town, or round a base (`--at command`);
  `look_war.tscn --sortie 33 --theme 1 --at panzer` = one theme's enemies from close up;
  `look.sh world` / `look_models.tscn --only merlin` = pictures;
  `play.sh 420 1280 800 --sortie auk --lane ice --today 1 --deck subs,cruiser` = the battleship's mission with this way, weather and enemy (`--jet 40` = he takes the jump jet then, `--clumsy 0.03` = a
  captain who can't aim); `look_dread.tscn -- --out DIR --hurt 0.7 --list 8` = both battleships from all sides;
  `look_bases.tscn --hurt 0.7` = every base, whole or bombed; `look_bombs.tscn --day night` = each kind of bomb going off.
- The island war: `look_isles.tscn -- --wars 1000` = the rules alone, wars won and lost by players of different skill (`--who command`, `player`, `nothing` or `old`: who builds);
  `look_cover.tscn` = on every island, where guns can stand, what they see of each way in, whether the rocket has water; `look_beach.tscn` = where ships can land
  and whether every gun finds a place, on all islands (both need no picture); `look_approach.tscn` = is the way down free; `look_landing.tscn -- --out DIR --isle airstrip,blind,0.5` = a landing seen from
  outside, with nobody to protect it; `look_navy.tscn` = the ships; `look_map.tscn -- --out DIR --war 5` = every page of the map; `look_table.tscn -- --out DIR` = every island as a model, `--page` = the whole page with guns, a card and a rehearsal. The test pilot: `play.sh 300 1280 800 --isle seal+island,cut,0.4` = one order
  (`escort --auk` = with the battleship, `--with ship,destroyer,bombs`, `--gives oil`, `--seen`, `--sky storm` or `fog`, `--with night`, `--dark`; to defend: `airstrip,guns,0.6` with `--posts coast:2,power:1,flak:3`, and `--clumsy 0.014` = a gunner who hits with one shot in four, `--shellcam` = he goes with every shell, `--glass 2` = the zoom's third step, `coast:2:3` = two of level 3; the rocket: `dune_field,sat,0.5 --gives launch --plane trident`),
  `--war 5` = a whole war, order after order (give it `--fast 6 --secs 14000 --hurry`; `--all` = he builds, launches and sits at guns, too).
- `land_check.py 200 SEED` = is any land missing? Run it after any change to `terrain.gdshader`, with a seed not used while tuning. And once more with `--low`: seen from the
  ground, as at a coast gun (0.06 % is what is left there; from the air 0.02).
- All of it runs off-screen, silent, memory-capped, with its saves in build/. Several at once: give each its own AB_DATA and AB_OUT.

## Rules learned here
- Files the game reads raw must not end in .png: the export swaps those for converted ones (12-24: the first real build had no maps).
- A picture drawn with draw_texture must be kept in a variable, or it draws white.
- Test the exported build, not just the project.
- The control test on a machine with a real stick (a Steam Deck): that stick is never quite at zero and keeps sending, so an imaginary one gets no turn.
  `--keys pad --part stick` pushes the real one at every picture.
- Never stop test runs by name (`pkill gamescope` could close a game somebody is playing).
- Two pilots that turn towards each other circle for ever: an enemy that has turned too long flies straight for a moment.
- A ray that runs out of steps shows sky or sea where a mountain stands. It must speed up near the end, never stop; but hurrying too early
  makes the edges speckle, so save steps first (longer ones well above or below a cloud).
- Smoke, fire and dust share one ring of particles (`Look.PUFFS`): too many at once and the newest wipe out the first. A big blast that sets off
  twenty buildings lost its own cloud that way.
- The bomb sight and the bomb camera are views like the others: whatever is drawn or steered must ask `scoped()` / `strike.watching`.
- A new control needs a key and a button, a line in `Screens._controls`, README.md and HOW TO PLAY.txt, and a check in `dev/keys.gd` (its hands
  are `keys_hands.gd`; map, binoculars and targets are in `keys_eyes.gd`, helicopters in `keys_rotors.gd`, changing over from one way, view, seat or page to another in `keys_over.gd`, what is still held down meanwhile in `keys_held.gd`, practice, upgrades, runways and ranks in `keys_war.gd`).
- `Foe` extends `Craft`: a new variable in one must not have the name of one in the other (`full` was taken).
- An autopilot that aims at a height needs a limit on its slope. The overhead view had none and dived nearly straight down from high up.
- A player's save must survive an update. `_load` in main.gd shows how old saves are carried over.
- The engine's extra depth pass drew the land twice (its shader walks a ray for every pixel). It is off in `project.godot`; leave it off.
- `Dictionary` steps in `sorties.gd` are read-only, and a lambda that runs later must not hold a `Foe`: it may be gone by then.
- The player's VULTURE is `vulture8` in the code: the enemy's ace was `vulture` first. Two models must not share a name.
- Bishop can't be killed, so nothing tells you when he does what would kill anybody else: he flew 400 m under the sea. `Foe._pulls_out` keeps him up, `look_bishop.tscn` measures it.
- A plane that has to be asked for (`special`) is not in `Planes.fleet([])`. Loops over the hangar go through `Screens.fleet`, not `Planes.LIST`.
- After adding a class file, one import; before that every script that names it fails to parse.
- Everything a blast sets off at once has to share a budget (`Havoc.BUSY`): wounds wait in `Town.jobs`, the rest of a frame belongs to the game.
- A `Foe` that dies is freed some seconds later. Lists that keep them (`Beach.ships`, `cargo`) have to notice in time; a typed variable or lambda that
  gets a freed one is an error every frame, and the mission never ends.
- What a mission is about can be reached before it is over (the way home comes last). If it counts afterwards, ask what happened (`Beach.reached`), not
  whether `win` was called.
- Hitting a building's box is not hitting the building: aerials made the boxes twice as high as the roofs, and bombs went off in the air.
- An enemy that always knows the best way makes the player's work useless: nothing he built ever fired. Let him guess sometimes.
- A line of sight has to ask for trees, too (`World.treetops`): command put its guns where the hills left the sea open and the forest didn't. And a way in
  that no gun can see from anywhere is none (`Cover._can_be_held`). `look_cover.tscn` says so if one is left.
- Near the horizon a line of sight meets the water far behind the ship: a gunner's shell has to be aimed at the distance of the ship, not of the water.
- Enemies that wander one by one make the end of a wave a search. Those who come together march together (`Siege.march_on`).
- What costs time in `terrain.gdshader` (steps of a ray, how far trees and houses are drawn, the gap between trees) stands together at its top.
  `look_medium.tscn -- --look 2` changes one of these numbers at a time and prints what it costs. The clouds are a third of the land's time.
- The land's shader comes in two versions (`WALKS`, chosen by `World._tread`): a fast one for the air, and a careful one for an eye less than 45 m above the ground. With the fast
  one a gunner saw whole rows of trees and the mountains behind them torn into strips: a ray knew how steeply the land rises, but not that trees stand on it, and later it had to
  run. `World.dress` draws a speck with the other version for some pictures, so that it is ready when it is needed.
- `data/tops.pix` (`world_gen.py tops`, two seconds) = the highest thing in squares of 64, 256 and 1,024 m, and where trees and houses stand. A ray that is higher crosses the
  square in one step (`LEAPS` in the land's shader), and near the ground no step is shorter than 4 m, because the map has a height only every 8. Through a gun's sight, where every
  ray skims over the ground, that took a third (NORMAL) and two fifths (MEDIUM) of the time away, and less land is missing than before.
- The NVIDIA driver (620.73) can crash while it builds the land's shader (always at the same place in libnvidia-gpucomp). Forms that did it: a ray's exact meeting with four trees
  inside the walk, a textureGather there, `LEAPS` with HEAVY's numbers. So HEAVY has the older walk (look.gd takes `LEAPS` out). After a change there start the game at all three
  levels. Twice it came in the middle of a long test, and never again in the same place: why is not known.
- Whatever drifts for ever (`cloud_off`) has to wrap at the size it is drawn at, or it jumps once an hour.
- Whether a village's house stands is asked once, at its middle (`stands` in the shader = `World.house`), never where the ray happens to be: houses at a
  village's edge were drawn as torn halves that no bomb could hit. Nearer than `WALL_T` a ray meets the walls exactly (`free_way`); `look_house.tscn` compares it
  with the slow, exact picture.
- A new sortie goes before `FREE` in the list; count `FREE` and `ISLE` up. In code ask for a sortie by its id, not its number.
- Land steeper than about 5 metres up for one across costs the ray many steps: `lands.py: not_too_steep`.
- Glass and its frames: `canopy` in `shapes.py` lays the bars on the curve of the glass. Straight strips over it stuck out like a gate.
- What is cut away round the pilot (`cut`) is counted from his seat, not from the plane's middle: in a long plane he saw the inside of its nose.
- `Fx.puff`: a puff comes to rest after speed / drag metres and goes on at `rise` metres a second all the while: that is a speed, no pull. And look at a colour in
  front of the sky it will stand before: orange splashes in an evening haze were invisible.
- A wide slab with few corners gets its shading from those corners alone and comes out dark: see `baked` in `models.py`.

- Whoever takes over the sticks, the camera or the speed has to forget what the last one left: a key still held flew the jet into the ground, a speed remembered from
  before sent a hovering helicopter off. `Main._changes` (pad), `Main._stale_keys` (keys), `Rotor.was_free`, `mouse_free` in the cameras; `Stage.from_above`, `has_both`, `stands_by_pad` say whose
  buttons they are. Every such fault gets a check in `keys_over.gd`.
- Off from the hover (`Craft.hop` 2) the wing leads and the engine gives what is left (`_leads`, `wing_now`). The other way round each waited for the other, and it sank.
  `hop_way` = where he wants to go meanwhile by the circle, `Aim.lifted` = how much of the circle's height is only the wing's angle.
- What flies slowly meets what flies fast: a helicopter's pilot (and the test pilot) must look along the bend it is flying, not along its nose, or it turns into the hill.
- Whoever stands in the air can't get out of the way: fighters broke off their attack a moment before him in any direction, and one pass in forty ended inside him (a HERON lost a whole mission to it, a
  hovering AC-130 pilot three planes). `Foe._not_into` turns them away in time; `look_ram.tscn -- --craft cobra --secs 600` counts passes, hits and how near they came. New enemies that attack by flying at him need it, too.
- What takes hold of something takes over its speed, not the other way round, and it closes where the thing is: HORNBILL's claw closed six metres above a boulder, which jumped up to it, fell with the crane and burst
  as soon as the pilot was a second late. The test pilot never was: whoever checks what a hand does has to be slow and unsteady, too (`look_crane.tscn`).
- Gunners of ours shoot at what their own pilot is about to pick up, unless somebody tells them (`Kit.spares`): 17 of 20 trucks were gone before the claw was there.
- A name in braces in `how` (`planes.gd`) is a button; `Picker._with_keys` knows all of `Main.KEYS`. Before, `{fire}` stood there as it is.
- Two rules that both write the same number: the stronger one has to be asked last. "Stay just below the surface" beat "too shallow, get out", and DIPPER swam on over land, 27 m up in the air.
- A name of one's own must not be one of the engine's (`_set`, `_get`, `_notification`): the file doesn't load, and only whoever flies that plane finds out. `build/`-side checks don't help: load every script once.
- Never smooth what is already limited: PETREL's missile turned by so many degrees a frame, and then only a fourteenth of that went into its flight. It flew past everything that did not lie right ahead, and the check with a
  ship straight before it said ok. Whoever checks a missile has to let it turn, too.
- A guided bomb comes down somewhere else than one that only falls: ask `Bomb.way_free` whether a hill stands in its way.
- A missile that bursts "near enough" does what the last picture before it left of the way: one made for tanks took between a third and two thirds of one, by luck. It bursts on what it was meant for (`Game._rockets`).
- In the control test "AB lost" says when, where and by what a plane was lost. A row of bad checks that make no sense begins with such a line.
- A ring on the ground says where something lands in two seconds. Whoever asks "is somebody there?" has to ask where they will be by then.
- A see-through shader that throws pixels away still pays for all of them: whatever hardly changes across it (haze) belongs in `vertex()`.
- A number on the screen says what it is: speeds are MPH and go through `Pix.mph` (m/s) or `Pix.limit` (the km/h in `planes.gd`), heights are M. Inside the game everything stays in metres and seconds.
- A camera that is nowhere (`Vector3.INF`) for one moment poisons whatever is only ever moved a little towards a new value: the haze stayed "not a number" for the rest of the flight, a black world with
  one white patch. Whoever gives a camera its place has to have one from the first moment.
- A map read as rows and columns is [z, x], not [x, z]: the trench first lay half under an island, and a plane left alone there "swam" up and out, as it should over shallow water. `look_trench.tscn` asks the map now.
- Whatever hangs on a number that a change of state sets at once jumps with it: the camera's distance on the engine's thrust, its height on "is he under water". One frame of 28 m looks like a cut. `look_leap.tscn --jumps` finds them.
- Spray is lit like smoke: in the shade it is brown, and a big white splash was a rock before the camera. Water of one's own takes `Diver.SEA`.
- A goal at the bottom of a dark place needs a mark from everywhere, not only from close by: whoever came down 1.6 km beside LIMPET never found her (the test pilot swam to and fro for five minutes).
- "Is it between where the wave was and where it is now?" misses whoever comes towards it: from one picture to the next he slips through. The sonar didn't hear every fourth animal that swam at him. Ask "is it inside, and not reached yet?"
- `play.sh` shows equal lines once: a check that is repeated twenty times and is good stands there once.
- `free` is the engine's own word on every object: no function may be called that.
- A single quad has a front and a back like any other face: the kraken's golden iris was turned inwards and nobody saw it.
- A sound that lives below 80 Hz is silence on a Steam Deck's speakers: give it something between 100 and 2000 Hz as well.

## Making a release
`tools/build.sh`, then put `build/afterburn`, `game/art/icon.png` and the two files from `release/` in a folder called Afterburn, pack it as
Afterburn-Linux.tar.gz (`tar` keeps the file startable) and attach it to a new release. Keep that name: the README's download link points to it.
Unpack the finished file somewhere fresh and start it once before telling anybody.

## Speed
Version 1.1 on a Steam Deck (six test flights at 1280 x 800): 90 frames a second throughout, graphics 4 to 8 ms a frame on average, 15 at worst.
The war version draws more and needs less: on the same desktop chip, flat out, 0.19 to 0.25 ms a frame against 0.35 to 0.38 for 1.1 (the shadow
camera adds 0.16 every other frame). On a Steam Deck (ten test flights of 45 to 85 s at 1280 x 800, seven of them in the new missions):
90 frames a second, graphics 3.6 to 4.6 ms a frame on average, 7.3 at worst. One single second fell to 65, and didn't when that flight was
repeated. The land (`terrain.gdshader`) is still the dearest part.
The new planes cost nothing extra (same chip, flat out: 0.21 to 0.26 ms, side by side with 1.2: 0.22 to 0.25). Space is the cheapest place there
is (0.08), because no ray has to walk over any land. Not measured on a Deck.
The world four times as big: the same chip needs 0.14 to 0.27 ms in the new lands, and the old sorties cost what they did or a little less (the ray
reads heights alone now). About 83 MB more memory, 0.13 s more loading, 7 MB more to download. Not measured on a Deck.
Everything together, same chip, flat out: at 1280 x 800 the same five flights need 0.22 to 0.24 ms (version 1.2: 0.20 to 0.25). At 3440 x 1440, eight
flights of up to a minute: NORMAL 0.29 to 0.42 ms. HEAVY was 0.58 to 1.22 at 720 lines; as sharp as the monitor and with the bigger blasts it is
1.8 to 4.2 ms on average, 8.1 at worst, 200 to 425 frames a second.
On a Steam Deck, NORMAL, five flights of 45 to 60 s (the city twice, the gunship at night, Safran, Koldvik): 90 frames a second, graphics 3.2 to
4.5 ms on average, 16 at worst. Version 1.4 there: the island war 2.7 to 3.9 ms, Trident Heavy 2.8,
the jungle, the dam, the silos and the canyon 3.1 to 4.5, space 1.1: 90 frames a second in all of them (space fell to 72 for one second). MEDIUM (`--look 2`): the
island war 9.5 to 9.7 ms and still 90; over the burning city it got one step coarser by itself.
With step 2 (version 1.5), same chip, flat out: at 1280 x 800 a gun battle, a beach and an attack with everything 0.19 to 0.23 ms (an old mission beside them 0.22); at
3440 x 1440 MEDIUM 0.64 to 0.70, HEAVY 2.5 to 2.9. On a Steam Deck, eleven flights of 45 to 75 s: 90 frames a second; graphics 3.0 to 5.6 ms on NORMAL (gun battle, beach, two
attacks), the rocket 2.3; MEDIUM 6.2 to 9.7, once one step coarser by itself, one single second at 84. The cursor on the island's map: 1.3 ms, its shading 39 ms on another core.
The island war, same chip, flat out: 0.18 to 0.23 ms at 1280 x 800, like the old missions (0.22 beside it); HEAVY at 3440 x 1440 2.5 to 2.9.
With weather, raids and submarines, same chip: the land alone in seven frozen views on MEDIUM at 1280 x 720 takes 3.03 ms together instead of 3.35, on HEAVY 2 percent more
than without the exact house walls. Test flights in storm, fog and night on NORMAL at 1280 x 800: 0.23 to 0.27 ms a frame. Whole flights side by side with the version before, and a Steam Deck: not measured.
The new look, same chip, flat out, six frozen moments (`look_moments`), before and after: NORMAL at 640 x 400 0.28 and 0.27 ms (four of them: city and night cheaper, coast and jungle 2 percent
dearer), MEDIUM at 1280 x 720 0.67 and 0.71, HEAVY at 3440 x 1440 4.2 and 4.5. On a Steam Deck, the six moments: NORMAL 3.8 and 4.1 ms, MEDIUM 9.0 and 9.7 (a big blast close by
11.1 and 12.9); whole flights, three missions twice each: NORMAL 2.97 and 2.97, MEDIUM 9.90 and 9.78.
A battle at a coast gun, mostly through its sight, 60 s: NORMAL 0.56 before and 0.58 now, MEDIUM 2.19 and 1.56 (same chip). On a Steam Deck only the version before `LEAPS` was
measured: NORMAL 7.8 (1.7) and 10.7 ms, MEDIUM 30 and 40, far too much for it. Everything joined there: NORMAL battleship 2.4, COBRA over the city 3.9, OSPREY 3.4.
The helicopters and OSPREY, same chip, flat out, the same mission over the city at 1280 x 800 (MERLIN beside them): NORMAL 0.27 to 0.28 ms a frame (0.23), MEDIUM 0.66 to 0.71
(0.69), HEAVY 1.09 to 1.17 (1.03). They fly lower and slower, so they see more of the city. The veil of the blades first cost 0.11 ms on MEDIUM because it worked out the haze for
every pixel; now it does that at its corners and costs nothing that can be measured. Not measured on a Deck.
The battleship's fight, same chip, flat out: 0.18 to 0.20 ms at 1280 x 800, at 3440 x 1440 0.58 on MEDIUM and 2.8 to 3.1 on HEAVY (an old mission beside them: 0.19, 0.67, 3.3).
Not measured on a Deck.
The ten new planes on a Steam Deck, eleven flights of 50 s at 1280 x 800, NORMAL: 88 to 90 frames a second in every single second, graphics 2.8 to 4.3 ms a frame (MERLIN beside them 3.6). MEDIUM, four
of them: 88 to 90, graphics 9.6 to 9.7 ms (MERLIN 9.4); GOSHAWK over an air base got one step coarser by itself.
HORNBILL and POTOO, same chip, flat out, 28 s of the same mission, with HERON, OSPREY and the AC-130 beside them: NORMAL at 1280 x 800 0.24 and 0.21 ms a frame (0.19, 0.22, 0.19), MEDIUM 0.68
and 0.52 (0.52, 0.58, 0.57), HEAVY at 3440 x 1440 3.6 and 3.0 (2.6, 2.5, 2.8). HORNBILL's model costs nothing extra: flown the same way as HERON it needs the same (2.5 and 2.5, 0.52 and 0.52). It hangs lower,
and its camera looks down at the claw, so there is more land in the picture. Not measured on a Deck.
STARLING's sixty birds and DIPPER under water, same chip, flat out, 40 s of a mission, MERLIN beside them: MEDIUM 0.55 and 0.56 ms a frame (0.52, 0.58), HEAVY 0.72 and 0.57 (0.72, 0.78), all at 1280 x 800. The water
alone (`look_deep.tscn -- --cost`) needs 0.03 to 0.07 ms on NORMAL where the land from 400 m up needs 0.15, 0.03 to 0.15 instead of 0.38 on MEDIUM. Not measured on a Deck.
The trench, same chip, flat out, at 1280 x 800: eleven views 0.10 to 0.17 ms on NORMAL, 0.18 to 0.37 on MEDIUM, 0.07 to 0.44 on HEAVY (`look_trench.tscn -- --cost`). The whole mission CHALLENGER DEEP, animals and all, 150 s: 0.19,
0.46 and 0.61 ms a frame on average (MERLIN over the islands beside it: 0.22, 0.56, 0.76). Everything with a shader of its own is drawn once as a speck when somebody who dives takes off (`Beasts.warm`): before that single
moments took 20 ms, now 6. Not measured on a Deck.
Through the periscope (`look_deep.tscn -- --cost --scope`: all round, its three steps, two places), same chip: NORMAL 0.15 to 0.23 ms on average, 0.31 at worst (the same place from 400 m up: 0.15), MEDIUM 0.38 to 0.56 and 0.75 (0.38),
HEAVY 0.94 to 1.13 and 1.60 (0.55), all at 1280 x 800 or less. Not measured on a Deck.
Never rebuild a game file while a test is running from it: it reads its sounds and pictures from that file as it goes.
