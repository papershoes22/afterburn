# Where Afterburn is going

For everybody who works on the game, and for their Claudes. Read this before you plan something new. How the code is put together stands in
[`CLAUDE.md`](CLAUDE.md).

## What the game is about

**Flying, fighting and breaking things.** Everything else has to help that, or it stays out. Four rules follow from it:

1. **Whatever you build or own is either a target or a weapon.** Nothing just stands there and produces.
2. **A minute on the map is enough.** Then you fly.
3. **If you'd rather not, command does it alone**, only less well than you.
4. **It has to run on all three kinds of machine:** a Steam Deck (Normal), a PC with graphics built into the processor (Medium), and one with a big graphics
   card (Heavy). Bigger ones get more to look at, never something else to play.

It looks like a pixel game, talks like people on a radio, and explains itself while you play.

## The big idea: the island war

One long war over a chain of islands. Ground changes hands: we take an island, move our gear in, it becomes our airfield, until the enemy
comes, pushes us off and uses it himself. It can be won, and it can be lost. It stands still while the game is off.

| Step | What | |
|---|---|---|
| 1 | The war itself: islands that change hands, the front line, landings, invasions, repairs, factories | **built** (1.4) |
| 2 | Building defenses: place guns, buildings and units on an island you hold; attack plans; the big rocket's launch site | **built** (1.5) |
| 2, more of it | Practice at the guns, every own runway repairs, supply runs to escort and to hunt, better guns, runways and hangars, the pilot's rank, weather and night, air raids, submarines, following your own shells, rangefinder and better sights at the guns, GREAT AUK (the last battleship) to take a convoy through | **built** |
| 3 | Two players in one war | next, not started |
| 4 | One shared war on a server | last |

The missions, Free Fire and Endless stay beside it as they are.

### Step 2, as it was decided and built

- Placing defenses feels like a tower defense game on a real map: high ground and lines of crossfire count, mountains really block guns and
  radar, the map shows what a gun covers while you place it, and the enemy looks for the gap. The player is the commander here: the ground has to be readable at a
  glance (a model of the island, heights, dead ground), every gun says what it changes before it is built, and what is planned can be rehearsed.
- You can sit down at any gun and fire it yourself.
- Supplies from the islands you hold pay for it. Only three things: **supply routes** you set once and that repeat, **a power grid** that goes dark
  when it's overloaded or bombed, and **short chains** such as oil field, refinery, fuel.
- Left out on purpose: conveyor belts, recipes, factory floors, and carrying crates by hand.
- **The big rocket gets a launch site on one of the islands.** Whoever holds it can launch once every few days, flown by the player as in Trident Heavy, or
  by command, which does it less well.
  - What goes up is a satellite that shows the enemy's guns and warns of an attack a day earlier, or supplies for an island that is cut off.
  - **Boosters that come home fly again:** land yours, and the next launch comes sooner; lose it, and it takes longer.
  - The enemy wants the site too. If he has it, his satellite sees us.
  - It never takes an island by itself: that is what planes are for.
- Decided with it: the launch site is on a different island in every war; three days between two launches, two if the booster lands; a launch costs fuel
  from the islands you hold.

What came out of trying it:

- The enemy only knows where the gap is when his satellite is up, otherwise he guesses. If he always knew, no coast gun would ever fire.
- A launch takes no day. Otherwise it was never worth flying it yourself.
- Whoever mans the guns gets a big one that sees their beach. Otherwise he often only watched.
- Command builds and sends by itself until the player does. A launch waits for the player, who flies it or hands it to command.

Then the owner asked for more of it, "make this a full game":

- Supply runs are flown for real, by sea and by air: ours to escort, theirs to hunt. Whoever leaves them alone still has the routes that run every night.
  One a day, and it takes no day, like a launch: when it cost the whole day, nobody was better off for flying one.
- Upgrades cost crates like everything else: two steps for guns, for the runway and for the hangars. A better gun shoots faster, not farther: what the map
  shows stays true.
- Weather and night count: storms, fog and darkness change how far everybody sees, what flies and what sails. The map says it a day ahead, so that it is
  something to plan with, never bad luck.
- What hunts the player's side can be seen coming: air raids are announced the evening before, submarines leave a streak on the water.
- One free flight each morning: a supply run, theirs or ours, or stopping an air raid. So there is always something to give up.
- GREAT AUK, the last battleship, is a third way to bring a convoy through, beside flying with it and leaving it to command. Her port is where the refinery
  is; a trip costs three fuel, half a rocket, so it is one or the other. What breaks on her stays broken for days, and sunk she is gone for that war.
  BEHEMOTH, their biggest ship, exists once: whoever sinks it has one ship less in every landing. She also has a mission of her own in The War.
- Ranks come from every part of the game, and nothing is ever taken away. Planes that everybody had stay everybody's; only new ones are earned.

### Helicopters, and one that is half of each (built)

The owner asked for one or two helicopters and the Osprey, one of them a Cobra with a turret under its nose "that we can swap to or have a gunner man".

- **HORNBILL**, the crane, came later: until then nobody in the game could lift anything, or fetch a man off the land. It has no rockets: what it carries is its weapon. Its computer always helps and its claw finds things by itself (the owner: "hard to fly", "hard to use"): the fun is in what to drop on whom, not in the hovering.
- **POTOO** is OSPREY and the AC-130 in one, and hard to see and to hear: it hangs right over them as a helicopter and fires straight down (the owner's word after flying the first one, which hung beside them with its guns out of its side). Its price: the big gun and the missiles give it away for a moment, and low down anybody sees it.
- **COBRA, HERON, HORNBILL and OSPREY** belong to everybody from the start, in every part of the game. No rank, no price.
- Their guns have gunners of their own. Alone they shoot well enough; the player at the same gun hits more. That is rule 3 for a single aircraft.
- They hover by themselves unless somebody wants it otherwise. Nobody has to learn hovering before the fun starts.
- How a helicopter feels is measured against Battlefield: the same two sticks, a tail with weight, no rails in the air. With a gamepad that is how it
  flies, whatever somebody has chosen for the planes; a computer helps unless he switches it off. The jump jet and the Osprey hover with one button and the same two sticks.
- They are made for what stands and drives on the ground. Against fighters their missiles do two thirds of what a fighter's do: a volley of eight had beaten the enemy's best pilot in two seconds.
- What they can't do, the hangar says before the flight: SHEPHERD and supply runs by air, where the transports are faster than they are.

### Ten more aircraft (decided, being built)

Picked by the owner from finished models; all of them free from the start. Each is there for something nobody else can do, and pays for it somewhere.

| | Only this one can | What it can't |
|---|---|---|
| **CORMORANT**, propeller fighter | a torpedo that runs through the water by itself | half as fast as a jet |
| **KITE**, dive bomber | dive nearly straight down; its siren sends gun crews into cover for some seconds | the slowest of the ten |
| **SWALLOW**, acrobat | throw its nose round in flight and shoot backwards | every flip costs nearly all its speed |
| **PETREL**, rides on the air above the water | below every radar, six missiles that each sink a destroyer and find what he has picked anywhere round it; over the islands, too, if it has to | hide up there, turn like a plane |
| **STORK**, transport | paratroopers and crates: takes an island all by itself, from the air | shoot |
| **PUFFIN**, flying boat | land on the water and start again from there; depth charges; five gunners | land in a storm, or guard itself from below |
| **MAGPIE**, radar thief | blind launchers, turn missiles round that are already flying | hide: fighters find it at once |
| **GOSHAWK**, drone leader | two drones that take orders | turn well by itself |
| **OWL**, flying radar (AWACS) | see everything through fog and night, and send our fighters where they are needed | defend itself: only flares |
| **X-37B**, the small shuttle | once round the world and home, without an engine for the landing | anything at all down here |

Three more, picked by the owner from ideas in one line each ("all 3, let's do it"), and free as well:

| | Only this one can | What it can't |
|---|---|---|
| **SUNBIRD**, laser plane | hit at once, without aiming ahead; burn missiles on their way; cut wings off | shoot through a cloud, shoot for long, turn like a fighter, bring a house down |
| **CUCKOO**, prototype | another weapon at every take-off, common to very rare | choose |
| **ROC**, airship | carry a fighter: drop out, fight, hook on again in the air, repaired and reloaded; a broadside of seven guns, one of them for walls below | hide, or hurry |

Two more, picked by the owner from five ideas ("do starling", "do dipper"), and free as well:

| | Only this one can | What it can't |
|---|---|---|
| **STARLING**, flock leader | sixty drones that fly as one: a cloud, a stream, a wall against missiles | keep them: every peck may cost one. Break walls or tanks |
| **DIPPER**, plane that swims | dive into the sea and fly on under water, unseen; torpedoes from below; out again with a leap, and back in like a dolphin; a periscope to see who is up there | hide from whoever listens, if it is fast and near. Carry bombs |

One more, asked for by the owner ("give me another plane like the dipper that can go under the water"):

| | Only this one can | What it can't |
|---|---|---|
| **EMPEROR**, deep diver | go down to the bottom of the trench, 10,935 m; sonar, a shock, a gun that shoots under water | fight in the air: it is slow and clumsy up there |

Under water is a place of its own now ("develop the under water experience more. Allow us to go in the Mariana Trench and find deep sea monsters"): shoals, kelp, rays and whales in every sea, and the Mariana Trench,
a real place on the map, as deep as the real one. What lives there is found, not listed: the log fills up by going and looking. Two missions, CHALLENGER DEEP (a rescue) and THE TRENCH (no enemy, no clock). The big ones can
be driven off, and that counts as much as killing them. What lies at the bottom can't be killed.

- **The X-37B rides on TRIDENT HEAVY.** Its mission: launch, orbit, open the bay, once round the world, brake, the glowing way down, and a landing at Haven without an engine. In the island war
  it is a third thing the launch site can send up, beside the satellite and the crates, and like a booster that comes home it can fly again.

### Planes that lose pieces and fly on (decided, being built)

The owner: "having your tail halfway ripped off and still managing to fly and land and do stuff is a good feeling." Like War Thunder, but better if possible.

- **It is no second health bar.** The hull still says when it is over (only without both wings it is over at once). What comes off changes how the plane flies, and he can still win and land with it.
- **He sees it:** the piece tumbles away, the hollow wing stays, a small picture on the panel says what is missing. Every plane, every way of steering.
- **How hard it is depends on how he steers.** Whoever lets a computer help is helped here, too; full real leaves it all to him.
- **Landing mends everything.** So a shot-up plane is a reason to fly home, not to give up.

### Ideas, not decided

- A destroyed base belongs to whoever rebuilds it.
- Only radar and lookouts see planes, and the nearer they are, the better.
- Heavy bombers need a better runway than fighters.
- Defenses use up supplies all the time, so nobody can fortify everything.

### Open questions

- How long should one war last? Now: one or two evenings, eight islands.
- When two people play, are both pilots, or does one run the map and the guns?
- What should the islands be called? (`Isles.NAMES`)

## Who decides

The owner of this repository decides what gets built and what goes in. **Decided** means you may build it when its step has been started. **An idea** means
talk about it, sketch it, but don't build it yet. How planes fly, how hard something is and how the controls work are matters of taste: ask.

## Got an idea? You don't have to build it

Whoever plays the game and thinks of something writes a **request**: on the project's page under **Issues**, *New issue*, *An idea for the game*. Or ask your Claude to
do it: it knows the form from `CLAUDE.md`, asks what it needs to know, and writes it down. That takes a few minutes. The building is mostly done on the
owner's side, who also picks what comes next. The pull request that builds it closes the request, so you see when it's in.

## How we keep each other up to date

More than one person works on this, each with a Claude that knows nothing of the other's talks. What isn't written down here is lost.

- **Before something bigger**, open a draft pull request that says what you plan. Then nobody builds the same thing, or two things in the same place.
- **In every commit:** what changed and why, in words a player understands. The first line says what it does, not which file.
- **In every pull request:** fill in the form. It asks which part of this page it belongs to, what was tested, what was **not** tested, and what the next
  one should know.
- **When something here is decided, built or dropped**, change this page in the same pull request.
- Learned something the hard way? It goes into "Rules learned here" in `CLAUDE.md`.
