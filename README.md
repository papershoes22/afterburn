# Afterburn

A pixel jet game for Linux PCs: dogfights, bombing raids, takeoffs and landings, eight planes,
nineteen missions and an Endless mode.

### [⬇ Download the game (60 MB)](https://github.com/papershoes22/afterburn/releases/latest/download/Afterburn-Linux.tar.gz)

![The title screen](pictures/title.png)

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

## Controls

| | Keyboard | Gamepad (Xbox layout) |
|---|---|---|
| Roll left / right | ← → or A D | Left stick |
| Climb / dive | ↑ ↓ or W S | Left stick |
| Rudder | Q and E | Right stick, after pressing it in |
| Look around | Mouse or I J K L | Right stick |
| More engine; past 100 %: afterburner | Shift | Left trigger |
| Less engine; keep holding: air brake (on the ground: wheel brakes) | Ctrl | Left bumper |
| Air brake alone | H | |
| Flaps down / up a step (jump jet: turn the nozzles) | F / R | D-pad down / up |
| Wheels up / down; rolling after a landing: brake parachute | G | View / Back |
| Trim | 1 2 nose, 3 4 roll, 5 6 rudder | Hold the stick where you want it, press it in |
| Trim for level flight | 0 | Hold the left stick pressed in |
| Gun | Space | Right trigger |
| Missile, or drop a bomb | X | Right bumper |
| Next weapon: missiles, then each kind of bomb | T (back: Y) | D-pad right (back: left) |
| Dodge missiles | Z | A |
| Change the view | V | Y |
| Next target | Tab | X |
| Bomb camera: follow the bomb you just dropped | C (hold) | B (hold) |
| Look at the target | C (hold) | B (hold) |
| Pause | Esc or P | Menu / Start |

The game shows the same list under **Controls**.

## Three ways to fly

The game asks the first time, and you can change it any time under Options → **Steering**.

| | |
|---|---|
| **Simple** | Push the stick where you want to go. The plane banks, trims, sets its flaps and keeps its speed by itself. Hold the throttle for power. |
| **Assisted** | You roll and pull, and the throttle, flaps, rudder and air brake are yours. A computer keeps the path when you let go, and stops you from pulling too hard. |
| **Full real** | Nobody helps. The plane has to be trimmed, and every change of speed or flaps upsets the trim. Pull harder than it was built for and the wings come off; fly too fast and the flaps and wheels do. It stalls, and then it spins. |

- **Throttle:** the lever stays where you put it. The white line is the lever, the green bar is the engine catching up.
- **Flaps** have three steps: combat (tighter turns at low speed), take-off and landing. Each has a top speed, shown in the hangar.
- **Trim** moves the stick's middle, so you don't have to hold it. In full real, trim again whenever the speed changes.
- **Out of a spin:** let go of the stick, push the rudder against the turn, wait for speed, then pull gently.

## Your first flight

![On the runway](pictures/runway.png)

1. Choose **Campaign**, then **First Light**, then a plane. **Merlin** is the easiest one to learn.
2. **Taking off:** hold Shift until the game tells you to pull up, then hold ↑. Press G to put the wheels away and R twice for the
   flaps.
3. **Turning:** this is a real plane, so roll to one side first, then hold ↑ to pull through the turn. The plane stays
   tilted when you let go: roll back the other way to fly straight again.
4. **Shooting:** hold Space and aim at the gold ring in front of the enemy. Let the gun cool now and then, or it jams.
5. **Missiles:** keep the enemy in front of you until it locks, then press X.
6. When an enemy missile comes at you, press Z.
7. **Landing:** slow down with Ctrl, wheels down (G), flaps down (F, three times), fly through the green gates down to the runway,
   then hold Ctrl to brake. If you'd rather not, hold C to skip the landing.

In the campaign, finishing a mission opens the next one. The six bombing missions and Endless are open from the start. You have three jets in every mission. Hitting the
ground, the sea or another aircraft costs you one.

- **Too hard to steer?** Options → **Steering: Simple**. Then the plane banks and turns by itself wherever you point.
- **Up and down feel the wrong way round?** Options → **Stick up**.

## Bombing

![Through the bomb sight](pictures/sight.png)

Choose **Bombing Missions** on the title screen: an airstrip, a power station, an arsenal, a harbor, a rocket base and the enemy's
headquarters. The hangar suggests the **Albatross**.

1. Press T until you have the bomb you want.
2. Press V for the **bomb sight** (Albatross and Condor). The cross lies where a bomb dropped now would land. The plane keeps level and
   holds its height by itself: ← → steers it, ↑ ↓ changes the height. With the other planes, aim with the ring on the ground.
3. Fly so that the target runs down the line to the cross. When it turns red, press X.
4. Now hold C: the **bomb camera** follows the bomb down and stays to show you what it did. Your plane flies on by itself. Let go, and
   you're back in it.

Out of bombs? Land at Haven, stop on the runway, and the ground crew loads you up again.

![The bomb camera](pictures/bombcam.png)

| Bomb | Good for |
|---|---|
| **Iron** | Everything ordinary. Drop a row of them. |
| **Cluster** | Opens in the air and lets out eighteen small ones: parked planes, guns, launchers. Useless against concrete. |
| **Fire** | A wall of flame that keeps burning: fuel, huts, anything that isn't concrete. |
| **Buster** | Digs itself in before it goes off. Thick concrete: submarine pens, bunkers, headquarters. It has to hit the roof. |
| **Guided** | Steers itself to the target marked in blue. |
| **The Big One** | The Albatross carries one. Drop it from high up. |

A runway only counts when the bomb hits it. Ammunition and fuel blow up whatever stands beside them. Without electricity the
launchers of a base are dead.

## The planes

![The cockpit](pictures/cockpit.png)

| Plane | |
|---|---|
| **Merlin** | Good at everything. Start with this one. |
| **Swift** | Small and quick to turn, but can't take many hits. |
| **Peregrine** | The fastest and the highest: more than twice the speed of sound, and up to the edge of space. |
| **Condor** | Heavy and armored, with a big cannon, 10 bombs and a bomb sight. |
| **Albatross** | The bomber: 22 bombs, a bomb sight, a tail gunner, and flares against missiles. Too heavy to pass the speed of sound in level flight. |
| **Shrike** | An old one: no afterburner, an engine that takes its time, six guns, and the tightest turn of all once it gets slow. It only breaks the sound barrier in a dive. |
| **Gannet** | Wings that swing: spread for turning and landing, swept back for speed. A computer does it, as in the real ones. |
| **Kingfisher** | The jump jet. Turn the nozzles down (F, three times) and put the throttle in the middle, and it stands still in the air. More engine goes up, less goes down. |

![The Kingfisher coming down on its engine](pictures/hover.png)

Things to try: hold Shift in level flight until you break the sound barrier. Or take Peregrine up to 12,000 meters, go flat
out, and pull up.

## Your progress

It's saved in the folder `.local/share/afterburn` in your home folder. To remove the game, delete that folder and the
`Afterburn` folder.

## Working on the game

Everything the game is made of is in this repository. If you work with Claude Code, open it in this folder: it reads
[`CLAUDE.md`](CLAUDE.md), which explains how the game is put together, how to test it and how we work together.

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
