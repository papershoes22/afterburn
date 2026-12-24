class_name Planes
## The player's jets. gmax: how hard it turns, corner: the slowest speed (m/s) that still allows that, mil / burn: push without and
## with the afterburner (m/s2), top: level speed at the sea with the afterburner (m/s), ram: how much speed feeds the engine.
## load: how many of each kind of bomb (Bomb.KINDS), blast: how strong this plane's bombs are.

const LIST := [
	{
		"id": "merlin", "name": "MERLIN", "role": "ALL-ROUNDER", "size": 1.6, "hull": 100.0, "rack": 4, "reload": 6.5,
		"text": "Does everything well. If you only learn one jet, learn this one.",
		"gmax": 12.0, "corner": 168.0, "mil": 8.0, "burn": 14.0, "top": 356.0, "ram": 0.34, "pk": 1.25, "roll": 3.7, "cruise": 195.0,
		"gun": {"gap": 0.062, "dmg": 4.0, "heat": 0.0165}, "flames": [Vector3(-0.82, 0, 8.4), Vector3(0.82, 0, 8.4)], "wide": 0.5,
		"tips": Vector3(6.7, -0.1, 5.7), "eye": Vector3(0, 1.02, -4.35), "nose": 9.6, "tail": 8.4, "leg": 3.0, "legs": [Vector3(0, -0.7, -5.2), Vector3(1.55, -0.6, 1.6)], "load": {"iron": 2, "cluster": 1, "smart": 1}, "blast": 260.0,
	},
	{
		"id": "swift", "name": "SWIFT", "role": "DOGFIGHTER", "size": 1.6, "hull": 78.0, "rack": 3, "reload": 7.0,
		"text": "Small, light and quick to turn. Gets behind anything, and can't take many hits.",
		"gmax": 14.5, "corner": 152.0, "mil": 8.2, "burn": 12.8, "top": 344.0, "ram": 0.26, "pk": 1.35, "roll": 5.0, "cruise": 180.0,
		"gun": {"gap": 0.055, "dmg": 3.8, "heat": 0.0150}, "flames": [Vector3(0, 0.05, 7.1)], "wide": 0.62,
		"tips": Vector3(4.9, 0.05, 3.7), "eye": Vector3(0, 1.0, -2.75), "nose": 7.6, "tail": 7.0, "leg": 2.8, "legs": [Vector3(0, -0.7, -3.6), Vector3(1.25, -0.5, 1.3)], "load": {"iron": 2, "fire": 1}, "blast": 220.0,
	},
	{
		"id": "peregrine", "name": "PEREGRINE", "role": "INTERCEPTOR", "size": 1.6, "hull": 92.0, "rack": 6, "reload": 5.0,
		"text": "Built to go very fast and very high. Two and a half times the speed of sound, wide in the turns.",
		"gmax": 9.6, "corner": 196.0, "mil": 9.6, "burn": 18.5, "top": 440.0, "ram": 0.55, "pk": 1.10, "roll": 2.9, "cruise": 225.0,
		"gun": {"gap": 0.070, "dmg": 4.4, "heat": 0.0190}, "flames": [Vector3(-1.15, 0, 10.4), Vector3(1.15, 0, 10.4)], "wide": 0.66,
		"tips": Vector3(6.1, 0.35, 6.3), "eye": Vector3(0, 1.06, -6.6), "nose": 12.4, "tail": 10.2, "leg": 3.2, "legs": [Vector3(0, -0.8, -6.6), Vector3(1.7, -0.7, 2.2)], "load": {"smart": 2, "deep": 1}, "blast": 260.0,
	},
	{
		"id": "condor", "name": "CONDOR", "role": "HEAVY", "size": 1.6, "hull": 185.0, "rack": 4, "reload": 5.5,
		"text": "Armor, and a cannon that sinks ships. Slow to turn, slow to die.",
		"gmax": 8.8, "corner": 158.0, "mil": 7.4, "burn": 11.8, "top": 338.0, "ram": 0.22, "pk": 1.40, "roll": 2.5, "cruise": 175.0,
		"gun": {"gap": 0.090, "dmg": 9.0, "heat": 0.0200}, "flames": [Vector3(-1.75, 0.75, 7.4), Vector3(1.75, 0.75, 7.4)], "wide": 0.60,
		"cut": Vector3(0.9, 1.5, 1.2), "tips": Vector3(8.4, 0.25, 2.2), "eye": Vector3(0, 1.30, -5.7), "nose": 9.4, "tail": 9.0, "leg": 3.1, "legs": [Vector3(0, -0.9, -5.4), Vector3(2.4, -0.7, 0.8)], "load": {"iron": 4, "cluster": 2, "fire": 2, "deep": 1, "smart": 1}, "blast": 300.0,
	},
	{
		"id": "albatross", "name": "ALBATROSS", "role": "BOMBER", "size": 1.6, "hull": 330.0, "rack": 2, "reload": 9.0,
		"text": "Four engines, twenty-two bombs of five kinds, a tail gunner and flares. Turns like a building, removes buildings.",
		"gmax": 5.0, "corner": 132.0, "mil": 5.6, "burn": 7.4, "top": 306.0, "ram": 0.20, "pk": 2.6, "roll": 1.35, "cruise": 165.0,
		"gun": {"gap": 0.085, "dmg": 4.0, "heat": 0.0150}, "flames": [Vector3(-3.6, -0.55, 3.6), Vector3(3.6, -0.55, 3.6), Vector3(-6.6, -0.35, 5.2), Vector3(6.6, -0.35, 5.2)], "wide": 0.42,
		"tips": Vector3(13.6, 0.55, 7.0), "eye": Vector3(0, 1.75, -11.6), "nose": 14.6, "tail": 13.6, "leg": 3.7, "legs": [Vector3(0, -1.1, -9.6), Vector3(2.6, -0.9, 1.6)], "load": {"iron": 12, "cluster": 3, "fire": 3, "deep": 3, "giant": 1}, "blast": 380.0,
		"tail_gun": true, "cut": Vector3(1.75, 4.4, 2.6),
	},
]


static func find(id: String) -> Dictionary:
	for p: Dictionary in LIST:
		if p.id == id:
			return p
	return LIST[0]


## How many bombs it carries, all kinds together.
static func bombs(p: Dictionary) -> int:
	var n := 0
	for k: String in p.load:
		n += int(p.load[k])
	return n


## 0..1 for the bars in the hangar.
static func bars(p: Dictionary) -> Array:
	return [["SPEED", inverse_lerp(285.0, 445.0, p.top)], ["CLIMB", inverse_lerp(5.5, 19.0, p.burn)], ["TURN", inverse_lerp(3.5, 14.8, p.gmax)], ["ROLL", inverse_lerp(0.8, 5.1, p.roll)],
		["ARMOR", inverse_lerp(30.0, 330.0, p.hull)], ["GUN", inverse_lerp(30.0, 102.0, p.gun.dmg / p.gun.gap)], ["MISSILES", float(p.rack) / 6.0], ["BOMBS", bombs(p) * float(p.blast) / 8360.0]]
