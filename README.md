# Afterburn

A pixel war game in the air for Linux PCs: bombing raids, a gunship over a burning city, a robot eighty meters tall, dogfights,
takeoffs and landings, a rocket plane that goes to space, a rocket whose boosters come home, and the last battleship. Forty-three aircraft, three of them helicopters, thirty-six missions, four
towns you can take apart, and one long war for eight islands that change hands.

### [⬇ Download the game (77 MB)](https://github.com/papershoes22/afterburn/releases/latest/download/Afterburn-Linux.tar.gz)

![The title screen](pictures/title.jpg)

## Starting it on a Linux PC

1. Click the download link above. It saves a file called `Afterburn-Linux.tar.gz`.
2. Right click that file and choose **Extract**. You get a folder called `Afterburn`.
3. Open the folder and double-click the file `afterburn`.

If nothing happens, right click `afterburn` and choose **Run as a Program**, or open a terminal and type:

```
cd ~/Downloads/Afterburn
./afterburn
```

There is nothing to install, and it needs no internet. It wants a normal 64-bit Intel or AMD PC with a graphics chip that
supports Vulkan (most from the last eight years do). It fills the whole screen. **Quit** is on the title screen; in
flight, press Esc and choose **Leave** first.

## Four ways to fly

The game asks the first time, and you can change it any time under Options → **Steering**.

| | |
|---|---|
| **Aim** (start with this one) | Like mouse aim in War Thunder. You move a circle about the sky, and the plane rolls, pulls and flies to it by itself. Throttle, flaps and wheels are yours. |
| **Assisted** | You roll and pull with the stick or the arrow keys. A computer keeps the path when you let go, and stops you from pulling too hard. |
| **Full real** | Nobody helps. It stalls, and it spins. Pull far too hard for too long and the wings come off; fly far too fast and the flaps and wheels do. |
| **Simple** | Push the stick where you want to go. The plane banks, sets its flaps and keeps its speed by itself. |

## Controls

| | Keyboard and mouse | Gamepad (Xbox layout) |
|---|---|---|
| **Aim:** move the circle | Mouse | Right stick |
| **Aim:** more engine, less engine | Shift, Ctrl | Left stick up, down |
| **Aim:** roll by hand | A D | Left stick sideways |
| Zoom | Right mouse button | Left trigger (Aim, gunners) |
| Roll, climb and dive (the other three ways) | A D, W S or the arrow keys | Left stick |
| More engine, less engine (the other three ways) | Shift, Ctrl | Left trigger, left bumper |
| Look around | Mouse; in Aim hold C and move it | Right stick; in Aim hold B and move it |
| Guns | Left mouse button, or B | Right trigger |
| Drop a bomb, fire a missile | Space | Right bumper |
| Next weapon: missiles, then each kind of bomb | T (back: Y) | D-pad right (back: left) |
| **Pick a target:** what you point at; again: the next one; hold: let the plane choose | X | X |
| **The big map:** where the airfields are | M | Hold View / Back |
| **Binoculars:** look far away (again to put them down) | Hold V | Hold Y |
| Binoculars: look round, closer or further | Mouse, wheel | Right stick, D-pad up and down |
| Dipper, Emperor, under water: the rudder | Q E | Right stick sideways (Aim: left stick) |
| Dipper, Emperor, under water: the periscope, up and down again | Hold V, V | Hold Y, Y |
| Periscope: the next ship or plane round; a torpedo at what lies under the cross | X, left mouse button | X, right trigger |
| Dodge missiles: roll, or flares | Z | A |
| X-1B: let go of the bomber, then light one more chamber | Space (or Shift) | Right bumper (or the throttle) |
| X-1B: one chamber less | Ctrl | Left stick down (Aim), left bumper |
| X-1B, coasting in space: time runs faster, and back | Z | A |
| Trident Heavy: light the engines, drop the side boosters | Space | Right bumper |
| Trident Heavy: keep the dot in the ring, move over the platform | Arrow keys | Left stick |
| Trident Heavy: landing engine | Space (hold) | Right bumper or left trigger (hold) |
| X-37B: light the rocket, drop the boosters, let go, let the satellite go; hold: brake | Space | Right bumper |
| X-37B: open and close the bay | N | Press the left stick in |
| X-37B, in orbit: time runs faster, and back | Z | A |
| Go with your last bomb, missile or rocket; otherwise: look at the target | C (hold) | B (hold) |
| That camera: look round it | Mouse | Left stick (or the right one) |
| That camera: nearer, further | Wheel (zoom: right mouse button) | Left trigger, right trigger |
| **Change seats:** pilot, a bomber's gunners, the gunship's guns | N | Press the left stick in |
| **The trick** of a plane that has one ([what only one plane can do](#what-only-one-plane-can-do)): tap, or hold | N | Press the left stick in |
| Change the view | V | Y |
| Flaps down / up a step | F / R | D-pad down / up |
| **Jump jet and Osprey:** HOVER / FLY (Full real: the nozzles a step down / back) | F / R | D-pad down / up |
| Wheels up / down; rolling after a landing: brake parachute | G | View / Back |
| Air brake; on the ground: wheel brakes | H | Left bumper |
| Rudder | Q and E | Right stick, after pressing it in (Assisted, Full real) |
| Pause | Esc or P | Menu / Start |
| **Helicopters:** rockets, guided missile | Left mouse button, Space | Right trigger, right bumper |
| Helicopters: tell the gunners to hold their fire, or to fire at will | T | D-pad right |
| Helicopters: up, down | Shift, Ctrl | Left stick up, down |
| Helicopters: the tail, to swing the nose round | Q and E (Assisted, Full real) | Left stick sideways |
| Helicopters: nose down and forward, back, lean | Aim: W S, A D. Assisted, Full real: S W, A D (or the other way round: Options → **Stick up**) | Right stick |
| Helicopters: stop, and stand there (not in Full real; in Simple, held on, it backs away slowly) | H | Left bumper (hold) |
| Helicopters: take a gun yourself, and back | N | D-pad up, and back: press the left stick in |

A gamepad and a mouse don't mix: while you use the pad, the game ignores the mouse and the keyboard for two seconds.

The game shows the same list under **Controls**. How fast the circle moves is under Options → **Aim speed**.

Options → **Graphics** has three levels. **Normal** is for a Steam Deck and older PCs. **Medium** is for newer PCs without a big graphics card: sharper where the
PC can carry it, with bigger fireballs, more smoke and wreckage, sunbeams, and trees and houses further out. It finds out by itself how sharp the
picture can be, which takes a few seconds. **Heavy** is for a PC with a big graphics card:
a picture as sharp as your monitor, smooth light instead of drawn lines and steps, much bigger fireballs, thick smoke that throws shadows, more wreckage and fire, soft shadows, sunbeams, and
every tree and house much further out. If it's too much for your PC, the game notices after a few seconds and draws the picture coarser.

- **Throttle:** the lever stays where you put it. The white line is the lever, the green bar is the engine catching up. Keep pushing
  past 100 % for the afterburner.
- **Flaps** have three steps: combat (tighter turns at low speed), take-off and landing. Each has a top speed, shown in the hangar.
- **The rudder** (Assisted, Full real) turns the nose, and where you let go it stays: for the last bit on to a target. The path comes after it a moment later.
- **Out of a spin** (Full real): let go of the stick and wait. The opposite rudder makes it quicker.

## Your first flight

![On the runway](pictures/runway.jpg)

1. Choose **Air Campaign**, then **First Light**, then a plane. **Merlin** is the easiest one to learn. All of them stand on one board, a shelf for each kind. A green corner is the best one for the
   mission, dark ones are no use there. The mouse (or the right stick) turns the camera round the plane, and X shows its details: how to use it, and how fast is too fast for flaps and wheels.
2. **Taking off:** hold Shift until the game tells you to raise the circle, then move the mouse up a little. Press G to put the
   wheels away and R twice for the flaps.
3. **Turning:** put the circle where you want to go. The plane rolls and pulls by itself.
4. **Shooting:** hold the left mouse button and aim at the gold ring in front of the enemy. Let the gun cool now and then, or it jams.
5. **Missiles:** keep the enemy in front of you until it locks, then press Space.
6. When an enemy missile comes at you, press Z.
7. **Landing:** slow down with Ctrl, wheels down (G), flaps down (F, three times), fly through the green gates down to the runway,
   then hold H to brake. If you'd rather not, hold C to skip the landing.

In the air campaign, finishing a mission opens the next one. Everything else is open from the start. You have three jets in every
mission. Hitting the ground, a building, the sea or another aircraft costs you one.

**Your rank.** Every flight brings points, in every part of the game, lost ones a little too, and nothing is ever taken away. Nine ranks lead from Cadet to
General, and three planes come with them: the enemy's own, captured (see [The planes](#the-planes)). All the others are yours from the start.

## The island war

**Island War** on the title screen: eight islands, seven of them theirs, and one long war for all of them. It takes an evening or two. The war
stands still while the game is off.

![The map of the war](pictures/islands.jpg)

1. **Pick an island** on the map. Only those next to one of yours can be reached.
2. **Pick a plan.** Blind their launchers first, cut the runway, or come in from the sea below their radar. If there's a factory, you can also just
   burn it down: then they attack less often. Take it whole, and it works for you.
3. **Clear the way.** You take off from your own island. Hold C (B on a pad) to skip the flight there; a short tap only puts that line away.
   When the flak is silent, three landing ships come in, and two transports behind them.
   Gunboats and fighters go for the ships. One has to reach the beach, but the more get through, the more guns the island will have.
4. **It's yours.** The flag goes up, and you can land on your new runway. If you bombed it, it takes two days to repair. Every whole runway of yours
   repairs your plane and brings new bombs: the nearest one is home, and the big map (M, or hold View) shows them all.
5. **They come back.** The radio warns you a day before. Meet their landing ships at sea, wait for them at the beach, or sit down at one of your own guns.
   If two of them get ashore, the island is lost, and they use your runway. Or leave it to command and do something else that day.

![Landing ships on their way in](pictures/landing.jpg)

### Building, supplies, and the big rocket

None of this takes a day, and all of it is up to you: as long as you don't touch it, command builds and sends by itself.

![Placing a coast gun](pictures/defenses.jpg)

- **Build defenses** on any island of yours: flak, coast guns, launchers with a radar, generators, tanks, a depot. You put each one where you want it, on a
  model of the island: colors and lines show how high the ground is, and you can tilt it, turn it and go closer (right stick and triggers; I J K L and
  the wheel). The arrows are the sides from which ships can land, with the seconds your coast guns have them in their sights. The enemy likes the red ones.
- **Read the ground before you build.** With a gun in your hand, only the land where it can stand keeps its color. Its card says whether that is a hilltop
  or a valley, cuts the land open along its line of sight, and shows what it can't see (red) and what it changes on every side.
- **Crossfire.** Two coast guns that stand far apart hit both sides of a ship: half as much damage again. The water where that happens is gold. Where you
  put your guns also counts when command holds the island without you.
- **Rehearse their landing.** Watch their ships run into your guns on the model, from every side in turn, before they really come.
- **Power.** Coast guns, launchers and radar need generators. Too few, or one bombed, and all of them go dark at once.
- **Supplies.** Haven and the factories make crates, and crates pay for everything. One route leaves every island: set it once, and it runs every night.
  Oil goes to Haven's refinery, fuel to the launch site. Convoys beside the enemy can be sunk.
- **Fly along,** once a day at first light (that, or stopping an air raid): the day is still yours after it. *Escort our supplies*: the convoy takes twice as much, by sea or by air, and what you bring through arrives. *Hunt their
  supplies*: sink or shoot down what an island of theirs lives on, and it has fewer guns, and they need longer for their next attack.
- **Weather.** Every land has its own, and the map says what today and tomorrow bring. In a **storm** half the fighters stay on the ground, gusts throw your
  plane about, and enemy ships wait for a better day. In **fog** nobody sees farther than half as usual, and nobody finds a convoy.
- **Night.** Tick *Go in at night* for an attack: they see you half as far, until your burner or your gun gives you away, but no transports land in the dark.
  Some of their attacks come at night, too. A radar makes your guns see in the dark, in fog and in storms.
- **Air raids.** The evening before, you hear where their bombers go: hangars, runway, crates. *Stop their bombers* at first light, or leave it to the
  island's flak and launchers; the map says how many they stop.
- **Submarines** hunt your supply ships. Look for the white streak of a periscope. A bomb close by hurts them under water, but they have to come up to fire.
- **Something on the way.** Crates also buy one more landing ship, a destroyer, or bombers that are there before you.
- **Make it better.** Guns and launchers have two more steps: they load faster, aim and zoom better and take more hits. A hard runway takes more bombs to break,
  and bigger hangars give you four or five jets instead of three for every mission from that island.
- **Man the guns.** Take a coast gun, a flak gun or a launcher yourself, and change whenever you like. If none of your big guns sees the beach they come
  to, the crews pull one there for you. *Try the guns* is the same as practice, on any day: it takes no day and costs nothing.
  - **Planes, too.** A coast gun's shell bursts when it passes within 12 meters of a plane, and one is enough for a fighter. The small white ring is where a plane will be if it flies straight on: aim there, and
    time it.
  - **Follow your shell.** Hold B (C on a keyboard) after a shot, and the camera flies along with it, or with the launcher's missile, and stays to show
    what it did. The left stick or the mouse looks round it. The gun loads meanwhile; let go, and you are back at it.
  - **Correct the next one.** The spotter calls out where a shell came down (SHORT 40 M, BEHIND 60 M), a cross marks the place, and the rangefinder
    beside the sight says how far the ship is and how long a shell needs.
  - **Zoom in steps.** While you zoom, D-pad up and down or the wheel go nearer and back: 5 and 10 times at a coast gun, 2 and 4 at the others. Every
    step of *make it better* adds one, up to 20 and 8 times.
- **The big rocket.** One island has the launch site, a different one in every war. For six fuel you launch a satellite (you see every gun they have, and hear
  of attacks a day earlier) or crates for an island in need. Land the booster, and the next rocket is ready in two days instead of three. If they hold
  the site, their satellite sees you: then nobody sneaks in below their radar, and they know where your guns are.

![At a coast gun](pictures/coastgun.jpg)

An island of theirs that is cut off from its friends runs out of guns. One of yours gets no more supplies, except from above. The last
island is their headquarters: bring something heavy.

## The war

![A street in Port Vesper](pictures/robots.jpg)

**The War** on the title screen: twenty-three missions, all open from the start. The first eight take the enemy's columns, runways, power
stations and harbors apart. Then nobody answers from the city of Port Vesper anymore.

- **Fire Mission:** midnight, a gunship, three guns. Machines walk through the streets to the stadium, where the last people wait for
  the boats. Everything hot is a target. The stadium is not.
- **Street by Street:** the city is empty, and the machines turn it into a factory. Take the streets away from them. Small robots need
  the bridges; without them they wade through the river, slowly.
- **Colossus:** eighty meters tall. Bullets and small shells don't hurt it: bring bunker busters or the 105 millimeter gun. When its
  eye lights up, turn away.

### Beyond the islands

The world is about 33 kilometers across. The islands are a quarter of it. Fly east, and you reach the desert; north or south, the ice.

- **The desert coast:** dunes, a salt lake, and a canyon two hundred meters deep. In **Black Gold** you burn down a refinery at dusk. In
  **Below the Rim** you hunt a convoy at the bottom of the canyon: as long as you fly lower than 200 meters above the ground, the
  launchers on the rim can't see you.

![The canyon](pictures/canyon.jpg)

- **The frozen north:** mountains, glaciers and ice on the sea. **Under the Ice** goes up a fjord to a submarine base. **Cold Launch** is
  six rocket silos, a snowstorm and seven minutes.

![The fjord](pictures/fjord.jpg)

- **The jungle:** a volcano, and a river with a dam. In **High Water** you break it, and the water takes the valley with it. In
  **Last Plane Out** you hold robots off three transports from the gunship, at night, in the rain.

![The dam above Mokara](pictures/dam.jpg)

![... and the water on its way to the town](pictures/flood.jpg)

Each of them has a runway of ours. When you need bombs there, that's where you land.

### Free Fire

A whole town, bombs that never run out, and somebody who holds it. Choose the town in the hangar with Q and E (L1 and R1 on a gamepad): the city of
Port Vesper, Safran in the desert, Koldvik in the ice, or Mokara in the jungle.
They come in waves: robots and tanks in the streets, guns and launchers on the roofs, helicopters, fighters, hives, striders, sooner or
later a Colossus. Every wave is drawn anew, so no two are alike, and each is bigger than the one before. The list at the top right says
who is left. When a wave is beaten the game asks: **Next wave**, **Just bomb the place**, or **Head home**.

- A house with a gun on it is a house too many: bring it down, and the gun comes with it.
- Tanks shell the buildings around them. They shrug off bullets. Bombs, missiles and the gunship's bigger guns are for them.
- Any plane will do. The **AC-130** gets bigger waves than the others.

### Things break where you hit them

All 625 buildings of the city, 300 to 600 in each of the other towns, the camps, truck parks and fuel dumps around every enemy base, the
bases themselves, and every house in every village. A hit tears a hole, and you look into the rooms behind it. Whatever has lost its
hold comes down: a corner, a few floors, the whole top of a tower. Rubble stays, fire eats its way up, fuel and gas blow up whatever
stands beside them.

What makes the hole matters, as in real life:

| | |
|---|---|
| Bullets, and the gunship's **25 mm** | break windows, chip fronts, start small fires. They never bring a building down, however long you shoot. |
| **40 mm** | wrecks small houses, and tears pieces off bigger ones |
| **105 mm** | takes out whole sections. A few in the same place and the building goes, or loses its top. |
| Bombs | all of that at once |

Tents, trucks, fuel drums and oil tanks are not buildings: bullets will do.

### So does your plane, and it flies on

Every hit lands somewhere: a wing tip, half a wing, an aileron, one half of the tail, a fin, an engine. Each can take only so much, and then it comes off and tumbles away behind you. As long as
the hull holds, you are still flying, only differently:

| Gone | What you feel |
|---|---|
| **A wing tip** | The plane leans to that side. Hold against it. |
| **Half a wing** | The same, much stronger, and most of all when you pull hard. Turn towards the whole wing. Lose the other one as well and it is over. |
| **Ailerons** | It rolls slowly. The rudder helps. |
| **Half the tail, or all of it** | The nose follows badly. Without any tail the throttle is your elevator: more climbs, less sinks. |
| **A fin** | The nose swings from side to side. |
| **An engine** | Less power, and a pull to the dead side. If it was the only one, you are a glider: look for a runway, or eject. |

**Simple**, **Aim** and **Assisted** hold against most of it for you. **Full real** leaves it all to you. A small picture of the plane at the top left shows what is damaged (gold, then red) and what
is gone. A wing tip that brushes a tree or a roof costs you the tip, not the plane. Land, come to a stop, and everything is put back on. The enemy's planes lose their wings the same way.

Helicopters, the Osprey, Petrel and everything that goes to space have only their hull.

### The gunship

![The gunship's thermal camera](pictures/gunship.jpg)

The **AC-130** circles its target by itself, and you sit at the guns.

| | |
|---|---|
| Move the sight | Mouse or right stick. It stays on the spot when you let go. |
| Fire | Left mouse button or right trigger |
| The three guns | 1, 2, 3 on the keyboard; D-pad or X on a gamepad |
| Zoom | Right mouse button or left trigger |
| Thermal picture or plain | V or Y |
| Move the circle it flies | A D W S, the arrow keys or the left stick |
| Flares | Z or A |
| Fly it yourself | N, or press the left stick in. The crew keeps shooting. |

The **25 mm** is for single robots and helicopters, the **40 mm** for groups and vehicles, the **105 mm** for hives, striders and anything built of
concrete. It takes four seconds to load.

### The gunners

![The tail gunner's seat](pictures/tailgunner.jpg)

In the **Albatross**, the **Vulture** and the **Pelican** press N (or the left stick) to climb into the tail. The Pelican has two more
seats, on its back and under its belly, with guns that turn all the way round: press again. The plane keeps flying by itself; the arrow keys or the left
stick still turn it and make it climb. Aim at the gold ring in front of a fighter, not at the fighter. **Long Way Home** is a whole
mission from back there.

## The helicopters, and the Osprey

![Through the sight under the Cobra's nose](pictures/cobra.jpg)

The **Cobra**, the **Heron** and the **Hornbill** hover. In every way of steering except Full real they do it by themselves (the Hornbill there, too): let go of everything, and they keep their height.
With *Both sticks, help*, or in Assisted, they stop below about 30 mph and fly on above it; Simple always stops; in Aim the circle decides; with *Both sticks*
alone nobody holds them but you. They start lower and closer to the fight than a jet does.

**With a gamepad** a helicopter has sticks of its own, the way Battlefield has them, whatever you chose for the planes. The left stick is up and down, and
the tail: push it sideways and the nose swings round while the machine flies on as before. The right stick tips the nose (away from you is down, and off you
go) and leans it. Options → **Helicopter**: *Both sticks, help* levels it and keeps its height when you let go; *Both sticks* leaves all that to you;
*Like a plane* is the table below. Options → **Helicopter lift** puts up and down on the triggers instead; the rockets and the zoom go to the bumpers then,
the missile to Y, the view to R3, and holding L3 stops it.

- **To stop fast,** pull the nose up, or swing the tail round until you fly sideways: broadside the air brakes hard. Or hold the left bumper.
- **To circle a target,** lean to one side and push the tail to the other, so that the nose stays on it.

**With mouse and keyboard,** or with *Like a plane*:

| | |
|---|---|
| **Aim** | It turns to the circle. Put the circle below the horizon, and it flies forward, the lower the faster. Circle level: it stops and stands. A D slide it sideways, W S say how fast. Hold the zoom, and it stays where it is, or keeps its speed. |
| **Assisted** | Lean it with the stick: nose down is forward. Let go, and it keeps its speed, or stands. The pedals turn it on the spot. |
| **Full real** | Shift and Ctrl set the blades, and the lever stays. You hold it still yourself, with stick and pedals. |
| **Simple** | The stick turns it and makes it climb or sink. Hold Shift to go forward; let go, and it stops. |

- **Rockets** go where the ring on the ground is. The ring turns red when something of theirs will be there. Hold the trigger for a row of them.
- **The gunners** look for targets by themselves and take the one you picked with X first. They shoot well, but you shoot better.
- **Sit down at a gun yourself:** press N (on a gamepad: D-pad up, and to go back press the left stick in). In the Cobra you get the turret under the nose, with a sight that zooms and shows the distance, and you can
  fire the guided missiles from there. In the Heron there is a gun in each door. The helicopter goes on hovering, or flies on, as you left it.

![At the Heron's open door](pictures/heron.jpg)

- **Landing:** no gates, no wheels. Fly to the ring beside the runway, stop, and let it down slowly. They repair it and bring new rockets.
- **SETTLING:** straight down and fast, a helicopter sinks into the air its own blades push down, and more lift doesn't help. Fly forward out of it. (With a gamepad's two sticks nobody has to
  mind that.)
- High up the air gets too thin to stand in. It still flies there as long as it moves.

The **Osprey** is both. With its rotors up it hovers and lands like a helicopter; with its rotors forward it is a plane, and nearly twice as fast. Press F (D-pad
down) once: **HOVER**. A computer turns the rotors up, brakes, and keeps the height until it stands. Press R (D-pad up) once: **FLY**, and it goes forward again as fast
as the wing takes over. Standing in the air it moves like the helicopters: on a gamepad with their two sticks, by mouse it turns to the circle, W S are forward and back,
A D to the side, Shift and Ctrl up and down (in Assisted S W are forward and back). With Simple steering the Osprey turns its rotors all by itself. In Full real you turn the rotors yourself, a step at a time. Put the wheels down before you land. The trigger tells its
gunners, under the belly and in the tail, to hold their fire or to fire at will, and it carries bombs.

## The last battleship

![GREAT AUK fires, her convoy beside her](pictures/battleship.jpg)

**The Last Battleship**, under *The War*: five transports have to get through, and a ninety-year-old museum ship is all that is left to go with them.
You are her captain. Pick one of three ways through (the page says what the weather is like there today, and most of what has been seen), and no two trips
are alike: torpedo planes, dive bombers, torpedo boats, destroyers, submarines, a cruiser, and at the end BEHEMOTH, who is bigger than you are.
You win if at least half of the transports get through.

Press the left stick in (N on a keyboard) to go from the bridge to the big guns, to the flak, and back. Whatever you don't sit at, her crew works, less well.
The left stick or the arrow keys steer her from everywhere.

- **The big guns.** Nine barrels in three turrets that need time to turn. Aim at the gold ring. The range is only a guess at first: fire one barrel
  (right bumper, Space), see where it comes down, and the ring closes. Then fire everything that is loaded (right trigger, left mouse button). Every ship
  colors her own splashes: yours are green.
- **Follow your shell,** hear the spotter, zoom in steps: all as at the coast guns.
- **At night** the smaller guns keep a star shell burning over the ship you are after. In fog the ring still shows where the radar has her, and everybody fights
  at close quarters.
- **Don't let them find yours.** Their salvos come closer and closer. Turn hard, or make smoke (D-pad up, R), and they have to begin again.
- **Show them the bow or a slant,** and most shells bounce off the armor. Your broadside has all nine guns, but it is a big target.
- **Torpedoes** leave a white line. Turn the bow towards them, and they run past. D-pad left (Y) turns the whole convoy away.
- **What is hit breaks:** turrets, engines, rudder, radar. Fires eat her up, water slows her down. D-pad down (F) says what the damage party does first.
- **The jump jet on her stern** (D-pad right, T): fly it yourself while her crew runs the ship. Near her, the seat button brings you back down; landing on
  the pad by hand is worth points. There is only one.
- **Choices.** Wait for the one with engine trouble? Take the short cut with the old mines? D-pad left or right. Say nothing, and the mate decides.

**In the island war** she lies at Haven, as long as the refinery is yours. *Escort our supplies* asks whether you fly or take her: she burns three fuel, half a
rocket, but command loads three times as much. What breaks on her stays broken until the dock has mended it, and if she sinks, she is gone for that war. Sink
BEHEMOTH, and every landing of theirs has one ship less.

## Finding your way, and your target

**The map** (M, or hold View on a pad) shows every airfield with its distance and direction: blue is ours, red is theirs. The one in the white
frame is where you can land for repairs and new bombs. Everything waits while you look. It is in the pause menu, too.

**Binoculars** (hold V, or Y on a pad) take your plane out of the picture and bring things three, six or twelve times nearer. They cut through
the haze, and every airfield has its name on it. Your left hand flies on meanwhile. Press the button once more to put them down.

**Your target.** Left alone, missiles and guided bombs go for whatever is nearest to your nose. Point at something and press X, and it is your
target: it keeps an arrow and its name, also behind your back. Press X again for the next one, hold it to let the plane choose again. A guided
bomb waits until your target is in reach, and takes no other. Through the binoculars or the bomb sight you can pick anything at all: one
house in a street, or a spot on the ground.

## Bombing

![Through the bomb sight](pictures/sight.jpg)

1. Press T until you have the bomb you want.
2. Press V for the **bomb sight** (all bombers, Condor, Nightjar and Blackbird). The cross lies where a bomb dropped now would land. The plane keeps level and
   holds its height by itself: ← → steers it, ↑ ↓ changes the height. With the other planes, aim with the ring on the ground.
3. Fly so that the target runs down the line to the cross. When it turns red, press Space.
4. Now hold C: the **bomb camera** follows the bomb down and stays to show you what it did. Move the mouse (or the left stick) to look
   round it, and use the wheel (or the left trigger) to get nearer. Your plane flies on by itself. Let go, and you're back in it.

Out of bombs? Land at Haven (or at the strip of the land you're in), stop on the runway, and the ground crew loads you up again.

![The bomb camera](pictures/bombcam.jpg)

| Bomb | Good for |
|---|---|
| **Iron** | Everything ordinary. Drop a row of them. |
| **Cluster** | Opens in the air and lets out eighteen small ones: parked planes, guns, trucks, robots. Useless against concrete. |
| **Fire** | A wall of flame that keeps burning and sets houses alight: fuel, huts, old streets. |
| **Buster** | Digs itself in before it goes off. Thick concrete and Colossus. It has to hit the roof. |
| **Guided** | Steers itself to the target marked in blue. |
| **The Big One** | Albatross and Raven carry one, the Vulture two. Drop it from high up. |

A runway only counts when the bomb hits it. Without electricity the launchers of a base are dead.

## The planes

![The cockpit](pictures/cockpit.jpg)

| Plane | |
|---|---|
| **Merlin** | Good at everything. Start with this one. |
| **Swift** | Small and quick to turn, but can't take many hits. |
| **Peregrine** | A needle with two huge engines: more than twice the speed of sound, and up to the edge of space. |
| **Blackbird** | The SR-71. Three times the speed of sound, 24 kilometers up. Three missiles, six guided bombs and a bomb sight; no gun, and very wide turns. |
| **Condor** | Heavy and armored, with a big cannon, 10 bombs and a bomb sight. |
| **Albatross** | The bomber: 22 bombs, a bomb sight, a tail gunner's seat, and flares against missiles. Too heavy to pass the speed of sound in level flight. |
| **AC-130** | The gunship: four propellers, three guns on its left side, and a thermal camera. |
| **Shrike** | An old one: no afterburner, an engine that takes its time, six guns, and a tighter turn than any other jet once it gets slow. It only breaks the sound barrier in a dive. |
| **Gannet** | Wings that swing: spread for turning and landing, swept back for speed. A computer does it, as in the real ones. |
| **Kingfisher** | The jump jet. Press F once (D-pad down), and it brakes and stands still in the air; R (D-pad up), and it flies on. In between it moves like a helicopter. In Full real you turn the nozzles yourself. |

![The Kingfisher coming down on its engine](pictures/hover.jpg)

**Helicopters, and one that is half of each**

| Aircraft | |
|---|---|
| **Cobra** | The gunship: narrow, two seats, 38 rockets, eight guided missiles, and a turret under the nose. 200 mph. |
| **Heron** | The big one: a gunner in each door, 14 rockets, four guided missiles, and it takes a lot of hits. |
| **Hornbill** | The crane: a claw on a cable. It picks up trucks, tanks, Striders, guns and boulders and drops them on somebody else, and it fetches pilots off the ground. No rockets, one gunner, who looks back and down. |
| **Osprey** | Turns its two rotors up to land and forward to fly. 350 mph, six bombs, gunners under the belly and in the tail. |
| **Potoo** | The ghost gunship: Osprey's rotors in rings, the AC-130's three guns in a turret under its belly, eight missiles behind its lips, and hardly to be seen or heard. It hangs right over them by itself while you shoot. |

**What only one plane can do.** All of these are there from the start; how each of them works stands [further down](#what-only-one-plane-can-do).

| Plane | |
|---|---|
| **Cormorant** | The propeller fighter: six guns and a torpedo. Half as fast as a jet, and it turns inside every one of them. |
| **Kite** | The dive bomber: a siren on each leg, one big bomb, four small ones, and a gunner behind you. 265 mph: take somebody along. |
| **Swallow** | The acrobat: throws its nose round and shoots at whoever is behind it. |
| **Petrel** | A ship that flies: it rides on the air a few meters above the water, below every radar. Six big missiles that go for what you have picked, two small ones for planes, two gun turrets. With all engines it climbs over the islands, but up there everybody sees it. |
| **Stork** | The transport: 100 paratroopers and eight crates, and it stops on any short runway. It takes an island all by itself, without a ship. No gun. |
| **Puffin** | The flying boat: lands on calm water and is at home there. Two torpedoes or eight depth charges, and five gunners. In a storm it needs a runway. |
| **Dipper** | The plane that swims: it dives into the sea and flies on under water, unseen, with four torpedoes, and leaps out again. |
| **Emperor** | The deep diver: clumsy in the air, a fighter under water. It goes down to the bottom of the Mariana Trench, 10,935 meters, with a sonar that lights up the dark, a needle gun, six torpedoes, and a shock for whatever takes hold of it. |
| **Magpie** | The radar thief, two seats side by side: blinds their launchers and sends missiles back. Every fighter comes for it. |
| **Goshawk** | The drone leader: two drones ride on its wings and do as they are told. |
| **Starling** | The flock leader: sixty small drones fly around it like birds, pour over whoever you point at, or close round you as a wall. |
| **Owl** | The flying radar: no gun, no bombs. It sees everybody through fog and night, and four fighters do what you say. They hunt it. |
| **Sunbird** | The laser plane: its bill opens, and whatever it points at burns, at once. It is slow and gets hot, clouds stop the light, and walls stay up: the hangar says where it is no use. No missiles, no bombs. |
| **Cuckoo** | The test plane: under its belly hangs an egg, and what is in it is another prototype weapon at every take-off, from common to very rare. |
| **Roc** | The flying carrier: an airship with an eagle's head, seven guns, two of them under its belly (one is a 105 mm, for bunkers and houses), and in its claws Wren, a small fighter. Drop out, fight, and hook on again in the air. It hides from nobody. |

**Taken from the enemy.** These three are earned: the hangar shows them from the start and says what rank they take.

| Plane | |
|---|---|
| **Viper** (Captain) | Their everyday fighter. Wings swept forward: it rolls like nothing else. |
| **Hornet** (Lieutenant Colonel) | Two booms, a broad back, and missiles that are loaded again faster than on any other plane. |
| **Sable** (Colonel) | The plane of the best pilot they had. Fast, and turns with anybody. |

**Heavy bombers**

| Plane | |
|---|---|
| **Vulture** | Eight engines and 60 bombs. Hold the button down and it lays a whole street flat. It needs a lot of sky to turn. |
| **Skua** | 30 bombs, faster than sound, with wings that sweep back. At its best low over the trees. |
| **Pelican** | The old one: four propellers, 36 bombs, and gunners in the tail, on the back and under the belly. |

**Stealth planes**

| Plane | |
|---|---|
| **Harpy** | The fighter they don't see coming: two engines, six missiles, everything it carries is inside. |
| **Jackdaw** | One big engine, two bunker busters and two guided bombs. |
| **Nightjar** | Flat plates, no gun, two very heavy guided bombs. |
| **Raven** | A flying wing with 21 bombs, more than half of them guided or bunker busters, and no gun. |

![Raven on its way to the power station](pictures/raven.jpg)

A stealth plane is not invisible. Fighters, missile launchers and flak notice it much later than any other plane, and they aim worse at it.
**SEEN** at the top left shows how much of it they see, and how many of them know where you are. Open bomb doors, firing, the
afterburner, wheels and the air brake give you away, and so does coming too close. Stay quiet for a few seconds, and they lose you again.

## What only one plane can do

One button does it for all of them: **N**, or the left stick pressed in. Tapping it and holding it are two different things.

- **Swallow, the flip.** Tap: the nose goes round, looks back for a moment, and round again. Hold: it looks back for up to a second and a half. Guns and missiles go that way, too. Every flip
  costs more than half its speed, and below about 250 mph it won't do it.
- **Magpie, the jammer.** Tap: on, and off again. Launchers near you go blind, guns aim badly, and every fighter knows where you are. Hold: the nearest missile that is coming for you turns round and
  flies to whoever fired it. The bar shows how long you can go on. Its own four missiles find any radar that is switched on, so don't jam the one you want to hit.
- **Goshawk, the drones.** Point at an enemy, or pick one (X). Whoever the drones would go for wears the button. Tap: both attack it, with guns and three small missiles each, and then the next
  enemy near you, until you tap again: they come back, load new missiles and guard you. Hold: they fly out to the sides and draw missiles away for 14 seconds. The panel at the top right says what they are doing, how many missiles they have, and what the
  button would do now. They can't hurt thick concrete and heavy tanks. Lost ones are back after a landing.
- **Starling, the flock.** Point at an enemy, or pick one (X). Tap: the flock pours over it in a stream, flies round it in a cloud and pecks until it falls, then goes on to the next one near it. Tap again with
  nobody before you: back to you. Hold: they close round you, and as long as you hold, missiles and most bullets end in that wall. Each peck may cost a bird; new ones join all the time, faster while they are few.
  Somebody close behind you gets a few of them by himself. Thick walls and tanks are too much for them; a destroyer takes two flocks.
- **Sunbird, the laser.** Hold the trigger: the bill opens, and the ray burns whoever wears the four small corners, up to 2,200 meters away. No aiming ahead. Rest it on a plane for a moment, and a wing comes off.
  Tap L3 (N): from then on it guards you by itself. The bill burns missiles from the front, the two long tail feathers those from behind and whoever sits on your tail. Hold: everything at once, and then it has to cool. After about five seconds it is too hot and needs a rest; the gills on
  its sides glow. Clouds stop the light, haze and rain shorten it, and it can't bring a house down.
- **Cuckoo, the egg.** When it leaves the ground the egg makes up its mind; 25 seconds after one is empty there is another. The panel at the top says what it is, and Space (R1) works it. The gun is a gun.
  Grey, common: **Hornets' Nest** (hold: small rockets, and each finds somebody), **Blunderbuss** (a cloud of iron, up to 1,400 meters, and it kicks), **Rubber Balls** (they bounce from one to the next). Green, uncommon: **Lightning** (it jumps from plane
  to plane), **Big Bertha** (a shell as big as a car, and it throws you back). Blue, rare: **Boomerang** (through everybody and back to you), **Black Hole** (eats everybody near it, you too). Gold, very rare:
  the **Golden Egg** (every shot is another one). They are prototypes: now and then one does what it likes.
- **Roc, the carrier.** Tap: you drop out in Wren, the small fighter (a gun and three missiles), and Roc's crew flies on and shoots by itself. Tap again, less than 2.6 kilometers away: they talk you back into
  the claw, where Wren is mended and reloaded. By hand it is worth 500 points: come in from behind, slowly, under the claw. Aboard, hold the trigger: every gun that can turn there fires at your target (X picks one), and the
  heavy gun under the cabin breaks bunkers, runways and houses. Hold L3: man Roc's seven guns yourself, one after another; the last two look down. There are three Wrens; shot down in one, you are fished out and
  back aboard. If Roc itself is shot down, a jet is lost, wherever you are. It never lands: stop in the green ring over the runway and lie still.
- **Hornbill, the claw.** Fly near something and pull the trigger, then let go of the sticks: Hornbill stops over it by itself, the claw goes down, takes it and comes up again. That works from 75 meters
  away, with trucks, tanks, Striders, small robots, guns, launchers, fuel tanks, parked planes, small boats, and the boulders that lie about near the target and at home. The trigger again lets go. The ring
  on the ground says where the load comes down, and turns red when somebody is in it. It hits like a big bomb, the harder the heavier it is. From less than nine meters up it just stands there again, and a
  boulder can be used over and over. Tap (L3, N): the claw down or up by hand; with a load on it: set it down. Its computer always helps, in every way of steering: let go of everything, and it stands still.
  Too heavy: hives, radar masts, Colossus, warships. Hold: the man at the back window, with a gun. He leaves alone what you are about to pick up.
- **Hornbill, pilots on the ground.** Orange smoke is one of ours. Near him the claw finds him by itself, he holds on, and up he goes: 800 points.
- **Potoo, the ghost gunship.** It flies like Osprey, and hardly anybody sees or hears it. Sit down at its guns: it flies right over the place by itself and hangs there, and you look straight down. The left stick
  slides it anywhere, D-pad up and down (R and F) lift it and let it down, and what you look at for a moment, far away, it flies over to. Three guns like the AC-130's, and the button for missiles sends one of
  eight to wherever the sight lies. From 450 meters up nobody notices the 25 and the 40; the 105 and the missiles give it away for a moment. Nearer than 175 meters anybody sees it.
- **Owl, the fighters.** Tap: the nearest one goes for whoever you point at or have picked; tap again for one more. Hold: all four come and protect you. They have a bomb each for what stands on the
  ground. Flown in the island war, Owl finds out where they attack next.
- **Dipper, under water.** Fly into the sea, slower than 450 mph, or tap: it dives in by itself. Down there it flies on with its wings swung back, down to 70 meters deep, over the real sea floor. It keeps off the
  ground by itself. The button for missiles, or the trigger: a torpedo, which looks for the ship ahead of you by itself. One is enough for most ships, a cruiser takes four. Nobody sees you below 8 meters, and a
  missile that was after you loses you. But destroyers, gunboats and torpedo boats listen: the faster and the nearer you are, the better they hear you, and then depth charges come down. Slow down, or get away.
  Tap again, or pull up hard at the surface: it leaps out and flies, and what it brings along from the air carries it on when it is back in the water. **Hold** the button down there, and it is a dolphin: out, a second and
  a half for you to aim and fire, over the top, and in again by itself (tap in the air: it stays up). The **rudder** swings its nose round, also when it creeps, and together with the stick it turns nearly on the spot; on
  a pad that is the right stick, always, down there, and with B held it looks round instead. Submarines can be hunted down there, too.
- **The periscope** (Dipper and Emperor, under water: hold V, or Y on a pad). It comes up to nine meters by itself, creeps along there, where nobody sees it, and up goes the tube. Look round with the right stick or the
  mouse, the D-pad or the wheel brings things nearer. The ring beside the glass shows every ship and every plane it can see, your bow up. X turns the glass to the next one round and picks it. The trigger sends a torpedo to
  the ship under the cross, wherever your bow points. And a plane you have picked is locked as soon as you leap, even behind you: pick, leap, fire, and back in. V or Y takes it down again, and so does pushing the stick.
- **Emperor, under water.** In it goes like Dipper; out again by pulling up hard at the surface. Down there the trick button is the **sonar**: a wave runs out, the walls light up, and everything alive comes back orange.
  Hold it for the **shock**: whatever holds you lets go, whatever comes at you turns away; then it charges for 13 seconds. The trigger is the needle gun, the button for missiles a torpedo, which finds animals as well as
  ships. Full throttle takes it down or up a third faster. Its screws and feet fold out in the water.
- **The Mariana Trench** lies 13 kilometers north-east of Haven, and its walls are real: five kilometers long, 10,935 meters deep. Dipper gets down to 4,000 meters, Emperor to the bottom. Two missions of The War go there.
  **Challenger Deep**: find the research boat Limpet, take three people aboard, and come up again. **The Trench**: no enemy, no clock. Twelve kinds of life are waiting to be found, from a shoal in the sun to whatever
  lies at the bottom, and what you have found stands in **the log** (X on the mission, or in the pause menu under water). Some of them bite. If you are lost down there, the next plane is sent down to where you were.
- **Puffin, the gunners and the load.** Tap: sit down at one of its guns, in the nose, on top, on the left, on the right, in the tail; once more, and you are the pilot again. In the air, on the water and
  on the ground. All five shoot by themselves, too. None of them reaches far down: stay low over the water, where nobody gets under you. Hold, when it has landed: torpedoes, or depth charges for submarines.

**Diving with the Kite.** Get 1,000 meters above the target, put the nose down and hold the air brake (H, left bumper). The bomb falls where the nose points. The siren sends the crews at their guns into
cover for a few seconds. Let the bomb go above 500 meters; when you let go of the button, the Kite pulls out by itself. Its wheels always stay out.

**Torpedoes (Cormorant, Puffin).** Press the bomb button to take it in hand. Fly lower than 60 meters and slower than 250 mph. The line on the water is the way it will run, the gold ring is where the ship
will be. Bring the line on to the ring, and when it turns red, press again. Hold the look button to go with it.

**The ship that flies (Petrel).** It starts lying in the water: all engines, and after twenty seconds it comes up. The faster, the higher, up to 12 meters, and down there no radar sees you. Pull, and with all its
engines it climbs, up to 440 meters; let go, and it sinks back to the water. If there is land ahead and you do nothing, it climbs over it by itself in the last moment there is, and comes down again behind it. Only
what is too steep for that is a wall: then the words LAND AHEAD tell you which way to turn, and the brake makes it turn tighter. Pick a target (X), and Space (R1) sends one of the six big missiles there, up to 9.5
kilometers away and whichever way you are facing; for a plane the same button sends a small one. The crew loads a big one every 40 seconds. Hold the trigger: both turrets fire at your target; left alone they look after
themselves. L3 (N): sit down at one of them. Whoever shoots is seen. To come home, lie still in the ring near our runway: there it is repaired and reloaded, and a tug turns it round.

**Paratroopers and crates (Stork).** Fly slower than 200 mph (Simple: hold the brake) and higher than 110 meters, and press the bomb button: twenty men jump, or one crate. T changes between the two. The ring shows
where they come down. They open their parachutes low, so let them jump from as high as you like: from 1,500 meters up no flak reaches you. **An island from the air:** order any attack and fly it with Stork.
Put them down near a gun or on the runway. They go on to the next gun by themselves, and while they sit on the runway no fighter takes off from it. When the guns are silent and enough of them stand at the
runway, the island is ours, without a ship. And an island of ours that no ship reaches can be given crates: **Bring them crates**.

**A gun from one island to another (Hornbill).** The order **Carry a gun here**: you start from another island of ours, take one of its guns on the hook, and set it down where you want it. A green ring says that
it can stand there; a red one says why not. It costs no crates and no day, once a day. If it falls, it is gone.

**Landing on water (Puffin).** Wheels up, flaps down, slower than 160 mph, and let it sink slowly. Stand still, and it is repaired and reloaded. To start: full throttle, and pull. When one of ours is shot
down over the sea, there is orange smoke: stand beside it for a moment, and he climbs in.

The **Cormorant** pulls to the left when you open the throttle at low speed (not with Simple steering). It needs only 70 meters to start, so a runway of ours that they have bombed is still good enough.

## To space

![The Earth from the X-1B](pictures/space.jpg)

**Edge of Space** is a mission of its own (The War, near the end of the list), and only the **X-1B** flies it. It is a real plane: Bell built it, it
flew from 1954 to 1958 hanging under a bomber, and it was the first to try small jets for steering where the air is too thin. The real one never
reached space. This one has a stronger rocket.

1. You hang under Pelican, nine kilometers up. Press Space to let go.
2. Press Space again for each of the four rocket chambers, and raise the nose to about 60 degrees. The fuel lasts 78 seconds.
3. The panel shows how high you will get (**TOP**). Above 80 kilometers you are in space, and nothing weighs anything. Small jets of gas turn
   you now. They don't last forever.
4. On the way down put the nose on the horizon and keep it there. The plane has to fall belly first, high up, so that it slows down before
   the air gets thick. Watch **SKIN**: above 640 degrees it comes apart.
5. There is no engine for the landing. Come in steep through the green gates, use the air brake (H), and put the wheels down late.

## Once Round the Earth

A mission of its own (The War, near the end of the list), and only the **X-37B** flies it, the smallest of all space shuttles. Nobody is aboard: you sit at a desk on the ground.

1. It stands on top of Trident. Press Space to light the engines, keep the dot in the ring, and drop the side boosters.
2. In orbit let go of the rocket, open the bay (N), and let the satellite go.
3. Let the time run (Z). When their satellite comes in sight, hold more engine (Shift, L2) and fly up to it, slower and slower (Ctrl, L1), to 36 meters: three pictures.
4. Close the bay before you come home, or the heat gets in.
5. When the red mark lies on the H, hold Space for eight seconds: that is the brake.
6. Keep the dot in the ring. Too high, and it skips; too low, and it burns. For a while there is no radio.
7. Follow the gates, and put the wheels down late. There is no engine and no second try.

You have three shuttles, and only the part that went wrong is flown again. In the island war the shuttle is the third thing the big rocket can take up: it takes their satellite out of the sky, or makes
ours last longer, and if you land it whole, the next flight costs less.

## Trident Heavy

![One of the boosters on its way home](pictures/trident.jpg)

A mission of The War, and no plane at all: three boosters side by side on a platform in the sea, and twenty-seven engines.

1. The countdown holds at three. Press Space to light the engines.
2. The wind pushes the nose about. Bring the dot back into the ring with the arrow keys or the left stick.
3. After a minute the two side boosters are empty. Press Space to drop them.
4. The left booster flies home by itself. The right one is yours. The computer keeps it upright, you move it: get over the right-hand platform
   while it falls.
5. Wait until the screen says **ENGINE: HOLD SPACE**, then hold Space until the booster stands. Too early and it runs out of fuel, too late and
   it can't stop. With SIMPLE steering the computer lights the engine if you forget.

Then the middle one carries its satellite to space. You have three tries, and a booster you lose costs only the landing, not the launch.

Things to try: hold Shift in level flight until you break the sound barrier. Or take Peregrine up to 12,000 meters, go flat
out, and pull up.

## Your progress

It's saved in the folder `.local/share/afterburn` in your home folder. To remove the game, delete that folder and the
`Afterburn` folder.

## Working on the game

Everything the game is made of is in this repository. If you work with Claude Code, open it in this folder: it reads
[`CLAUDE.md`](CLAUDE.md), which explains how the game is put together, how to test it and how we work together.
Where the game is going, what is decided and what is still open stands in [`VISION.md`](VISION.md).

### Getting started

You need [Godot 4.7.2](https://godotengine.org/download/archive/4.7.2-stable/) (the standard one, not .NET), started as
`godot` from a terminal.

```
git clone https://github.com/papershoes22/afterburn.git
cd afterburn
godot --headless --path game --import
godot --path game
```

The third line lets Godot read all the files and is only needed the first time. The last one starts the game. To open it
in Godot's editor, add `--editor`.

### An idea, but no wish to build it?

Write it down under [Issues](https://github.com/papershoes22/afterburn/issues/new/choose), *An idea for the game*. Or tell your Claude, which knows how to file it.

### Sending a change back

1. Make a branch: `git switch -c my-change`
2. Commit your work and push it: `git push -u origin my-change`
3. Open a pull request on this page.

If you aren't a collaborator here yet, press **Fork** at the top of this page first and clone your own copy instead.

### What's here

| Folder | What it is |
|---|---|
| `game/` | The Godot project: code, shaders, map, models, sounds, voices |
| `game/dev/` | The test pilot that flies the missions by itself, and test pictures. Not in the finished game |
| `tools/` | Scripts that build and test the game and make its map, models, pictures, sounds and music |
| `release/` | The two text files that go out with the finished game |

### The tools

You only need these for the scripts in `tools/`; playing and changing the code needs just Godot.

| To do this | You need |
|---|---|
| Check the code: `tools/lint.sh` | `gdlint` (Python package `gdtoolkit`), `ruff`, `shellcheck` |
| Let the test pilot fly: `tools/play.sh 100 1280 800 --sortie 0 --shots 4` | `gamescope` (without it you get a normal window) and ImageMagick |
| Make the finished game: `tools/build.sh` | the linters above, and Godot's export templates (in the editor: Editor → Manage Export Templates) |
| Make the map, pictures, sounds and music again | Python with `numpy`, `scipy` and `pillow`; `ffmpeg` for the music |
| Make the planes, buildings and cockpits again: `tools/models.sh` | Blender 5.2 |
| Make the radio voices again: `tools/voice.py` | Python package `kokoro-onnx` and its two model files |

If a program isn't on your PATH, add its folder in a file `tools/local.sh`, for example `PATH=$HOME/blender:$PATH`. Git
ignores that file.

---

Made with the free [Godot Engine](https://godotengine.org). Its license, and those of the parts inside it, are in
`release/LICENSES.txt` here and in the download.
