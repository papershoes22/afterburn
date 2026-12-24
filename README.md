# Afterburn

A pixel jet game for Linux PCs: dogfights, bombing raids, takeoffs and landings, five planes,
thirteen missions and an Endless mode.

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
| Look around | Mouse or I J K L | Right stick |
| Throttle, afterburner | Shift | Left trigger |
| Brake (air and wheels) | Ctrl | Left bumper |
| Gun | Space | Right trigger |
| Missile, or drop a bomb | E | Right bumper |
| Switch missiles / bombs | R | D-pad left or right |
| Wheels up / down | G | D-pad down |
| Dodge missiles | Q | A |
| Change the view | V | Y |
| Next target | Tab | X |
| Look at the target | F (hold) | B (hold) |
| Pause | Esc or P | Menu / Start |

The game shows the same list under **Controls**.

## Your first flight

![On the runway](pictures/runway.png)

1. Choose **Campaign**, then **First Light**, then a plane. **Merlin** is the easiest one to learn.
2. **Taking off:** hold Shift until the game tells you to pull up, then hold ↑. Press G to put the wheels away.
3. **Turning:** this is a real plane, so roll to one side first, then hold ↑ to pull through the turn. The plane stays
   tilted when you let go: roll back the other way to fly straight again.
4. **Shooting:** hold Space and aim at the gold ring in front of the enemy. Let the gun cool now and then, or it jams.
5. **Missiles:** keep the enemy in front of you until it locks, then press E.
6. When an enemy missile comes at you, press Q.
7. **Landing:** wheels down (G), slow down with Ctrl, fly through the green gates down to the runway, then brake. If you'd
   rather not, hold F to skip the landing.

Finishing a mission opens the next one. Endless is open from the start. You have three jets in every mission. Hitting the
ground, the sea or another aircraft costs you one.

- **Too hard to steer?** Options → **Steering: Easy**. Then the plane banks and turns by itself wherever you point.
- **Up and down feel the wrong way round?** Options → **Stick up**.

## The planes

![The cockpit](pictures/cockpit.png)

| Plane | |
|---|---|
| **Merlin** | Good at everything. Start with this one. |
| **Swift** | Small and quick to turn, but can't take many hits. |
| **Peregrine** | The fastest and the highest: more than twice the speed of sound, and up to the edge of space. |
| **Condor** | Heavy and armored, with a big cannon and 8 bombs. |
| **Albatross** | The bomber: 20 bombs, a tail gunner, and flares against missiles. The only one that can't pass the speed of sound in level flight. |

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
| Make the planes and cockpits again: `tools/models.sh` | Blender 5.2 |
| Make the radio voices again: `tools/voice.py` | Python package `kokoro-onnx` and its two model files |

If a program isn't on your PATH, add its folder in a file `tools/local.sh`, for example `PATH=$HOME/blender:$PATH`. Git
ignores that file.

---

Made with the free [Godot Engine](https://godotengine.org). Its license, and those of the parts inside it, are in
`release/LICENSES.txt` here and in the download.
