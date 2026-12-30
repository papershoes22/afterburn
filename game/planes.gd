class_name Planes
## The player's jets. gmax: how hard it turns, corner: the slowest speed (m/s) that still allows that, mil / burn: push without and
## with the afterburner (m/s2), top: level speed at the sea with the afterburner (m/s), ram: how much speed feeds the engine.
## load: how many of each kind of bomb (Bomb.KINDS), blast: how strong this plane's bombs are.
## flaps: the speeds (km/h, as the wing feels them) above which combat, take-off and landing flaps tear off (0 = it hasn't got that step),
## wheels: the same for the wheels, vne: for the whole plane (full real). lag: how slowly the engine follows the throttle. burner: has an
## afterburner. para: has a brake parachute. swings: its wings sweep back. jump: its nozzles turn down.
## stealth, stick, special, burn_s, sight, rotors, crew: see there. punch: what one of its missiles does, if that is more than usual (against armor, too).
## commands: it has no arms, others shoot for it (kit_owl.gd). card: what only it can do, in one line for the hangar.
## sag: what lift costs it (16 = a jet), off_at: rolling so fast its nose comes up (m/s), firm_at: with so
## much air under it the tail holds it firmly (Pa; a jet 3,000 = 250 km/h: whatever should fly slower than that needs less).
## slow: what simple steering slows down to with the brake held, lands: ... and with the wheels out, without the brake and with it (m/s).
## fish: where its torpedo hangs (fish_kit.gd). boat: its hull floats (kit_puffin.gd).
## pods: its engines turn and hold it up. gun.none: it has no gun. legs: the nose wheel, then the main ones (and more) of the right side.
## drops: its load comes down on parachutes (kit_stork.gd). sea: it lives on the water (kit_petrel.gd).
## below: a gunship with its guns in a turret under the belly, here. quiet: rotors hardly anybody hears (hands.gd: blades).
## perch: a gunship that starts lower than the AC-130 (metres over the ground).
## lifts: a crane, what it carries hangs on a cable (kit_hornbill.gd).
## seats: where else the player can sit (seats.gd). flares: throws those out instead of rolling. gunship: no gun in the nose, three on the left.

const LIST := [
	{
		"id": "merlin", "name": "MERLIN", "role": "ALL-ROUNDER", "size": 1.6, "hull": 100.0, "rack": 4, "reload": 6.5,
		"text": "Does everything well. If you only learn one jet, learn this one.",
		"gmax": 12.0, "corner": 168.0, "mil": 8.0, "burn": 14.0, "top": 356.0, "ram": 0.34, "pk": 1.25, "roll": 3.7, "cruise": 195.0,
		"gun": {"gap": 0.062, "dmg": 4.0, "heat": 0.0165}, "flames": [Vector3(-0.82, 0, 8.4), Vector3(0.82, 0, 8.4)], "wide": 0.5,
		"tips": Vector3(6.7, -0.1, 5.7), "eye": Vector3(0, 1.02, -4.35), "nose": 9.6, "tail": 8.4, "leg": 3.0, "legs": [Vector3(0, -0.7, -5.2), Vector3(1.55, -0.6, 1.6)], "load": {"iron": 2, "cluster": 1, "smart": 1}, "blast": 260.0,
		"flaps": [950, 600, 465], "wheels": 550, "vne": 1480, "lag": 1.5, "para": true,
	},
	{
		"id": "swift", "name": "SWIFT", "role": "DOGFIGHTER", "size": 1.6, "hull": 78.0, "rack": 3, "reload": 7.0,
		"text": "Small, light and quick to turn. Gets behind anything, and can't take many hits.",
		"gmax": 14.5, "corner": 152.0, "mil": 8.2, "burn": 12.8, "top": 344.0, "ram": 0.26, "pk": 1.35, "roll": 5.0, "cruise": 180.0,
		"gun": {"gap": 0.055, "dmg": 3.8, "heat": 0.0150}, "flames": [Vector3(0, 0.05, 7.1)], "wide": 0.62,
		"tips": Vector3(4.9, 0.05, 3.7), "eye": Vector3(0, 1.0, -2.75), "nose": 7.6, "tail": 7.0, "leg": 2.8, "legs": [Vector3(0, -0.7, -3.6), Vector3(1.25, -0.5, 1.3)], "load": {"iron": 2, "fire": 1}, "blast": 220.0,
		"flaps": [1200, 550, 465], "wheels": 500, "vne": 1455, "lag": 1.2, "para": true,
	},
	{
		"id": "peregrine", "name": "PEREGRINE", "role": "INTERCEPTOR", "size": 1.6, "hull": 92.0, "rack": 6, "reload": 5.0,
		"text": "Built to go very fast and very high. Two and a half times the speed of sound. Wide turns.",
		"gmax": 9.6, "corner": 196.0, "mil": 9.6, "burn": 18.5, "top": 440.0, "ram": 0.55, "pk": 1.10, "roll": 2.9, "cruise": 225.0,
		"gun": {"gap": 0.070, "dmg": 4.4, "heat": 0.0190}, "flames": [Vector3(-1.15, 0, 10.4), Vector3(1.15, 0, 10.4)], "wide": 0.66,
		"tips": Vector3(6.1, 0.35, 6.3), "eye": Vector3(0, 1.06, -6.6), "nose": 12.4, "tail": 10.2, "leg": 3.2, "legs": [Vector3(0, -0.8, -6.6), Vector3(1.7, -0.7, 2.2)], "load": {"smart": 2, "deep": 1}, "blast": 260.0,
		"flaps": [0, 640, 480], "wheels": 620, "vne": 1650, "lag": 2.0, "para": true,
	},
	{
		"id": "condor", "name": "CONDOR", "role": "HEAVY", "size": 1.6, "hull": 185.0, "rack": 4, "reload": 5.5,
		"text": "Armor, and a cannon that sinks ships. Slow to turn, slow to die.",
		"gmax": 8.8, "corner": 158.0, "mil": 7.4, "burn": 11.8, "top": 338.0, "ram": 0.22, "pk": 1.40, "roll": 2.5, "cruise": 175.0,
		"gun": {"gap": 0.090, "dmg": 9.0, "heat": 0.0200}, "flames": [Vector3(-1.75, 0.75, 7.4), Vector3(1.75, 0.75, 7.4)], "wide": 0.60,
		"cut": Vector3(0.9, 1.5, 1.2), "tips": Vector3(8.4, 0.25, 2.2), "eye": Vector3(0, 1.30, -5.7), "nose": 9.4, "tail": 9.0, "leg": 3.1, "legs": [Vector3(0, -0.9, -5.4), Vector3(2.4, -0.7, 0.8)], "load": {"iron": 4, "cluster": 2, "fire": 2, "deep": 1, "smart": 1}, "blast": 300.0,
		"flaps": [0, 740, 450], "wheels": 480, "vne": 1300, "lag": 1.7, "para": false,
	},
	{
		"id": "albatross", "name": "ALBATROSS", "role": "BOMBER", "size": 1.6, "hull": 330.0, "rack": 2, "reload": 9.0,
		"text": "Four engines, 22 bombs, a tail gunner and flares. Turns like a building, removes buildings.",
		"gmax": 5.0, "corner": 132.0, "mil": 5.6, "burn": 7.4, "top": 306.0, "ram": 0.20, "pk": 2.6, "roll": 1.35, "cruise": 165.0,
		"gun": {"gap": 0.085, "dmg": 4.0, "heat": 0.0150}, "flames": [Vector3(-3.6, -0.55, 3.6), Vector3(3.6, -0.55, 3.6), Vector3(-6.6, -0.35, 5.2), Vector3(6.6, -0.35, 5.2)], "wide": 0.42,
		"tips": Vector3(13.6, 0.55, 7.0), "eye": Vector3(0, 1.75, -11.6), "nose": 14.6, "tail": 13.6, "leg": 3.7, "legs": [Vector3(0, -1.1, -9.6), Vector3(2.6, -0.9, 1.6)], "load": {"iron": 12, "cluster": 3, "fire": 3, "deep": 3, "giant": 1}, "blast": 380.0,
		"flaps": [0, 620, 440], "wheels": 520, "vne": 1190, "lag": 2.4, "para": true,
		"tail_gun": true, "flares": true, "seats": ["tail"], "tail_seat": Vector3(0, 1.5, 14.9), "cut": Vector3(1.75, 4.4, 2.6),
	},
	{
		"id": "ac130", "name": "AC-130", "role": "GUNSHIP", "size": 1.6, "hull": 420.0, "rack": 0, "reload": 9.0,
		"text": "Circles a target and never lets go of it. Three guns on its left side: 25, 40 and 105 millimeters.",
		"gmax": 3.6, "corner": 104.0, "mil": 4.6, "burn": 4.6, "top": 172.0, "ram": 0.05, "pk": 3.0, "roll": 0.95, "cruise": 84.0,
		"gun": {"gap": 0.36, "dmg": 9.0, "heat": 0.0}, "flames": [], "wide": 0.3,
		"tips": Vector3(12.6, 1.64, -1.4), "eye": Vector3(0, 1.02, -7.4), "nose": 9.7, "tail": 9.6, "leg": 2.5, "legs": [Vector3(0, -1.0, -6.6), Vector3(1.4, -1.0, 0.4)], "load": {}, "blast": 100.0,
		"flaps": [0, 420, 330], "wheels": 400, "vne": 760, "lag": 2.0, "para": false, "burner": false,
		"flares": true, "seats": ["guns"], "gunship": true, "props": true, "cut": Vector3(1.6, 3.4, 2.2), "torn": Vector2(0, 6.6),
	},
	{
		"id": "shrike", "name": "SHRIKE", "role": "GUNFIGHTER", "size": 1.6, "hull": 96.0, "rack": 2, "reload": 9.0,
		"text": "The old one. No afterburner, a lazy engine, six guns, and turns tighter than any jet when slow.",
		"gmax": 10.5, "corner": 122.0, "mil": 7.4, "burn": 7.4, "top": 304.0, "ram": 0.12, "pk": 2.9, "roll": 3.1, "cruise": 170.0,
		"gun": {"gap": 0.036, "dmg": 3.6, "heat": 0.0088}, "flames": [Vector3(0, 0.02, 7.05)], "wide": 0.52,
		"tips": Vector3(6.4, -0.1, 3.1), "eye": Vector3(0, 1.12, -2.35), "nose": 6.3, "tail": 6.9, "leg": 2.7, "legs": [Vector3(0, -0.7, -4.2), Vector3(1.7, -0.5, 0.9)], "load": {"iron": 2, "fire": 1}, "blast": 200.0,
		"flaps": [590, 550, 360], "wheels": 460, "vne": 1160, "lag": 3.4, "para": false, "burner": false,
	},
	{
		"id": "gannet", "name": "GANNET", "role": "SWING-WING", "size": 1.6, "hull": 130.0, "rack": 6, "reload": 5.0,
		"text": "Spreads its wings to turn and to land, sweeps them back to run. The computer does it for you.",
		"gmax": 10.8, "corner": 168.0, "mil": 8.0, "burn": 14.6, "top": 392.0, "ram": 0.40, "pk": 1.15, "roll": 3.0, "cruise": 190.0,
		"gun": {"gap": 0.064, "dmg": 4.2, "heat": 0.0170}, "flames": [Vector3(-1.45, -0.1, 9.65), Vector3(1.45, -0.1, 9.65)], "wide": 0.62,
		"tips": Vector3(9.6, 0.2, 2.8), "tips_back": Vector3(5.8, 0.2, 7.0), "eye": Vector3(0, 1.22, -7.0), "nose": 11.6, "tail": 9.8, "leg": 3.2, "legs": [Vector3(0, -0.8, -6.4), Vector3(2.3, -0.6, 1.9)], "load": {"iron": 2, "smart": 2, "cluster": 1}, "blast": 280.0,
		"flaps": [1200, 870, 420], "wheels": 520, "vne": 1555, "lag": 1.8, "para": false, "swings": true,
	},
	{
		"id": "kingfisher", "name": "KINGFISHER", "role": "JUMP JET", "size": 1.6, "hull": 98.0, "rack": 4, "reload": 6.5,
		"text": "Turn the nozzles down and it stands still in the air. Needs no runway, has no afterburner.",
		"gmax": 9.8, "corner": 160.0, "mil": 12.6, "burn": 12.6, "top": 312.0, "ram": 0.02, "pk": 2.3, "roll": 3.4, "cruise": 180.0,
		"gun": {"gap": 0.060, "dmg": 4.4, "heat": 0.0165}, "flames": [Vector3(0, -0.35, 5.2)], "wide": 0.01,
		"tips": Vector3(5.3, 0.34, 3.1), "eye": Vector3(0, 1.25, -4.5), "nose": 8.2, "tail": 8.0, "leg": 2.6, "legs": [Vector3(0, -0.9, -3.6), Vector3(0.35, -0.9, 2.2)], "load": {"iron": 2, "smart": 1, "cluster": 1}, "blast": 240.0,
		"flaps": [0, 830, 555], "wheels": 650, "vne": 1140, "lag": 0.9, "para": false, "burner": false, "jump": true, "torn": Vector2(3.65, 2.9),
	},
	# ---- hard to see (veil.gd). stealth: how much of an ordinary plane an enemy sees of it, doors shut and guns quiet
	{
		"id": "harpy", "name": "HARPY", "role": "STEALTH FIGHTER", "size": 1.6, "hull": 96.0, "rack": 6, "reload": 5.5,
		"text": "They look right at it and see nothing, until it opens its doors. Fast, and it can turn.",
		"gmax": 13.2, "corner": 162.0, "mil": 10.2, "burn": 16.8, "top": 398.0, "ram": 0.44, "pk": 1.05, "roll": 3.9, "cruise": 215.0,
		"gun": {"gap": 0.058, "dmg": 4.2, "heat": 0.0165}, "flames": [Vector3(-0.92, 0.02, 8.7), Vector3(0.92, 0.02, 8.7)], "wide": 0.56,
		"tips": Vector3(6.9, 0.02, 3.5), "eye": Vector3(0, 1.08, -5.55), "nose": 10.6, "tail": 9.6, "leg": 3.0, "legs": [Vector3(0, -0.7, -5.6), Vector3(1.9, -0.6, 1.6)], "load": {"smart": 2}, "blast": 250.0,
		"flaps": [1000, 640, 465], "wheels": 540, "vne": 1580, "lag": 1.5, "para": false, "stealth": 0.20,
	},
	{
		"id": "jackdaw", "name": "JACKDAW", "role": "STEALTH STRIKE", "size": 1.6, "hull": 108.0, "rack": 4, "reload": 6.0,
		"text": "One big engine, and two bunker busters inside. Slips in, knocks, slips out.",
		"gmax": 10.4, "corner": 160.0, "mil": 8.6, "burn": 14.4, "top": 364.0, "ram": 0.34, "pk": 1.20, "roll": 3.4, "cruise": 198.0,
		"gun": {"gap": 0.062, "dmg": 4.4, "heat": 0.0175}, "flames": [Vector3(0, 0.02, 8.1)], "wide": 0.72,
		"tips": Vector3(5.6, 0.04, 2.3), "eye": Vector3(0, 1.14, -4.40), "nose": 8.6, "tail": 8.2, "leg": 2.8, "legs": [Vector3(0, -0.7, -4.4), Vector3(1.6, -0.6, 1.2)], "load": {"deep": 2, "smart": 2}, "blast": 330.0,
		"flaps": [980, 610, 460], "wheels": 520, "vne": 1500, "lag": 1.8, "para": false, "stealth": 0.26,
	},
	{
		"id": "nightjar", "name": "NIGHTJAR", "role": "STEALTH ATTACK", "size": 1.6, "hull": 88.0, "rack": 2, "reload": 9.0,
		"text": "Flat plates, no gun, two very heavy guided bombs. Fly in alone, hit two things, go home.",
		"gmax": 6.2, "corner": 150.0, "mil": 6.8, "burn": 6.8, "top": 296.0, "ram": 0.15, "pk": 2.4, "roll": 2.4, "cruise": 188.0,
		"gun": {"gap": 1.0, "dmg": 0.0, "heat": 0.0, "none": true}, "flames": [Vector3(-1.3, 0.18, 6.1), Vector3(1.3, 0.18, 6.1)], "wide": 0.20,
		"tips": Vector3(6.5, 0.02, 4.9), "eye": Vector3(0, 1.28, -3.85), "nose": 8.4, "tail": 8.0, "leg": 2.6, "legs": [Vector3(0, -0.6, -4.8), Vector3(1.7, -0.5, 1.0)], "load": {"smart": 2}, "blast": 640.0,
		"flaps": [0, 540, 430], "wheels": 520, "vne": 1100, "lag": 1.6, "para": true, "burner": false, "stealth": 0.15, "sight": true, "flares": true, "cut": Vector3(0.75, 1.5, 1.0),
	},
	{
		"id": "raven", "name": "RAVEN", "role": "STEALTH BOMBER", "size": 1.6, "hull": 215.0, "rack": 2, "reload": 9.0,
		"text": "A wing and nothing else. 21 bombs, many of them guided. No gun: nobody should see it.",
		"gmax": 4.6, "corner": 122.0, "mil": 6.2, "burn": 6.2, "top": 290.0, "ram": 0.15, "pk": 2.6, "roll": 1.45, "cruise": 172.0,
		"gun": {"gap": 1.0, "dmg": 0.0, "heat": 0.0, "none": true}, "flames": [], "wide": 0.3,
		"tips": Vector3(15.4, 0.10, 3.2), "eye": Vector3(0, 1.26, -4.75), "nose": 8.3, "tail": 3.8, "leg": 2.7, "legs": [Vector3(0, -0.5, -5.0), Vector3(2.6, -0.4, 0.2)], "load": {"smart": 8, "iron": 8, "deep": 4, "giant": 1}, "blast": 380.0,
		"flaps": [0, 520, 400], "wheels": 470, "vne": 1080, "lag": 2.3, "para": false, "burner": false, "stealth": 0.12, "flares": true, "cut": Vector3(1.45, 2.2, 1.6),
	},
	# ---- heavy bombers. stick: seconds between two bombs of a row
	{
		"id": "vulture8", "name": "VULTURE", "role": "HEAVY BOMBER", "size": 1.6, "hull": 520.0, "rack": 4, "reload": 9.0,
		"text": "Eight engines, 60 bombs. Hold the button and a whole street is gone. Turns like a continent.",
		"gmax": 3.8, "corner": 128.0, "mil": 5.6, "burn": 5.6, "top": 282.0, "ram": 0.15, "pk": 2.8, "roll": 0.95, "cruise": 160.0,
		"gun": {"gap": 1.0, "dmg": 0.0, "heat": 0.0, "none": true}, "wide": 0.36,
		"flames": [Vector3(-5.4, -0.30, -0.65), Vector3(5.4, -0.30, -0.65), Vector3(-6.6, -0.30, -0.65), Vector3(6.6, -0.30, -0.65), Vector3(-11.0, -0.42, 3.75), Vector3(11.0, -0.42, 3.75), Vector3(-12.2, -0.42, 3.75), Vector3(12.2, -0.42, 3.75)],
		"tips": Vector3(19.0, 0.56, 8.0), "eye": Vector3(0, 1.76, -13.75), "nose": 17.2, "tail": 17.4, "leg": 3.7, "legs": [Vector3(0, -1.2, -10.4), Vector3(1.9, -1.1, 4.2), Vector3(13.6, 0.4, 5.6)], "load": {"iron": 36, "cluster": 8, "fire": 8, "deep": 6, "giant": 2}, "blast": 360.0,
		"flaps": [0, 560, 420], "wheels": 480, "vne": 1080, "lag": 3.0, "para": true, "burner": false, "stick": 0.11,
		"tail_gun": true, "flares": true, "seats": ["tail"], "tail_seat": Vector3(0, 1.0, 18.4), "cut": Vector3(1.85, 4.8, 4.0),
	},
	{
		"id": "skua", "name": "SKUA", "role": "FAST BOMBER", "size": 1.6, "hull": 300.0, "rack": 4, "reload": 8.0,
		"text": "30 bombs, faster than sound, best at the height of the treetops. It is gone before they look up.",
		"gmax": 6.0, "corner": 150.0, "mil": 6.8, "burn": 12.8, "top": 372.0, "ram": 0.40, "pk": 1.30, "roll": 1.9, "cruise": 215.0,
		"gun": {"gap": 0.080, "dmg": 4.4, "heat": 0.0160}, "flames": [Vector3(-1.76, -0.72, 9.4), Vector3(1.76, -0.72, 9.4), Vector3(-2.84, -0.72, 9.4), Vector3(2.84, -0.72, 9.4)], "wide": 0.46,
		"tips": Vector3(14.2, 0.16, 2.5), "tips_back": Vector3(9.1, 0.16, 9.8), "eye": Vector3(0, 1.20, -11.7), "nose": 16.6, "tail": 14.8, "leg": 3.3, "legs": [Vector3(0, -1.0, -10.0), Vector3(2.0, -1.0, 2.4)], "load": {"iron": 16, "cluster": 6, "smart": 4, "deep": 4}, "blast": 340.0,
		"flaps": [0, 700, 480], "wheels": 560, "vne": 1520, "lag": 2.0, "para": false, "swings": true, "stick": 0.14,
		"flares": true, "cut": Vector3(1.35, 3.6, 2.0),
	},
	{
		"id": "pelican", "name": "PELICAN", "role": "OLD BOMBER", "size": 1.6, "hull": 420.0, "rack": 0, "reload": 9.0,
		"text": "Four propellers, 36 bombs, three gunners: tail, top, belly. It carries rocket planes, too.",
		"gmax": 3.6, "corner": 104.0, "mil": 5.0, "burn": 5.0, "top": 184.0, "ram": 0.05, "pk": 3.0, "roll": 1.0, "cruise": 112.0,
		"gun": {"gap": 0.075, "dmg": 3.8, "heat": 0.0130}, "flames": [], "wide": 0.3,
		"tips": Vector3(17.2, 0.68, -0.7), "eye": Vector3(0, 1.10, -10.75), "nose": 13.9, "tail": 14.6, "leg": 3.4, "legs": [Vector3(0, -1.0, -8.8), Vector3(4.0, -0.7, -0.6)], "load": {"iron": 20, "fire": 12, "cluster": 4}, "blast": 300.0,
		"flaps": [0, 400, 310], "wheels": 380, "vne": 680, "lag": 1.8, "para": false, "burner": false, "stick": 0.16, "props": true,
		"tail_gun": true, "flares": true, "seats": ["tail", "top", "belly"], "tail_seat": Vector3(0, 0.9, 15.4), "top_seat": Vector3(0, 2.5, -7.4), "belly_seat": Vector3(0, -2.3, 6.0), "cut": Vector3(1.7, 4.0, 3.6),
	},
	# ---- the rocket (xplane.gd). special: only for the sorties that ask for it. burn_s: seconds all four chambers can burn, slim: its drag
	{
		"id": "x1b", "name": "X-1B", "role": "ROCKET PLANE", "size": 1.6, "hull": 80.0, "rack": 0, "reload": 9.0,
		"text": "Bell's test plane of 1954. The real one never reached space. Ours has a stronger rocket.",
		"gmax": 8.0, "corner": 178.0, "mil": 34.0, "burn": 34.0, "top": 900.0, "ram": 0.0, "pk": 0.9, "roll": 2.6, "cruise": 150.0, "slim": 0.00012,
		"gun": {"gap": 1.0, "dmg": 0.0, "heat": 0.0, "none": true}, "flames": [Vector3(-0.17, 0.17, 5.55), Vector3(0.17, 0.17, 5.55), Vector3(-0.17, -0.17, 5.55), Vector3(0.17, -0.17, 5.55)], "wide": 0.17,
		"tips": Vector3(4.25, -0.05, 0.0), "eye": Vector3(0, 0.74, -2.55), "nose": 7.1, "tail": 5.6, "leg": 1.9, "legs": [Vector3(0, -0.45, -3.4), Vector3(0.55, -0.45, 1.2)], "load": {}, "blast": 100.0,
		"flaps": [0, 520, 430], "wheels": 470, "vne": 9000, "lag": 0.4, "para": false, "burner": false, "rocket": true, "special": true, "burn_s": 78.0, "cut": Vector3(0.42, 1.0, 0.62),
	},
	# ---- three boosters side by side (trident.gd flies it; of these numbers only the hangar uses any)
	{
		"id": "trident", "name": "TRIDENT", "role": "HEAVY ROCKET", "size": 1.0, "hull": 100.0, "rack": 0, "reload": 9.0,
		"text": "Two of its three boosters come home and land standing up. You bring in the right one.",
		"gmax": 4.0, "corner": 178.0, "mil": 34.0, "burn": 34.0, "top": 900.0, "ram": 0.0, "pk": 0.9, "roll": 1.0, "cruise": 150.0,
		"gun": {"gap": 1.0, "dmg": 0.0, "heat": 0.0, "none": true}, "flames": [], "wide": 1.0,
		"tips": Vector3(7.3, 0.0, 0.0), "eye": Vector3(0, 0, -45.0), "nose": 49.2, "tail": 26.0, "leg": 28.4, "legs": [], "load": {}, "blast": 100.0,
		"flaps": [0, 0, 0], "wheels": 0, "vne": 27500, "lag": 1.0, "para": false, "burner": false, "cabin": "merlin", "trident": true, "special": true,
	},
	# ---- not a plane at all (flagship.gd; of these numbers only the hangar uses any)
	{
		"id": "auk", "name": "GREAT AUK", "role": "THE LAST BATTLESHIP", "size": 1.0, "hull": 100.0, "rack": 0, "reload": 9.0,
		"text": "A museum piece until last week. Nine guns as long as a bus, and nothing in her that anybody could jam.",
		"gmax": 1.0, "corner": 178.0, "mil": 34.0, "burn": 34.0, "top": 900.0, "ram": 0.0, "pk": 0.9, "roll": 1.0, "cruise": 15.0,
		"gun": {"gap": 1.0, "dmg": 0.0, "heat": 0.0, "none": true}, "flames": [], "wide": 1.0,
		"tips": Vector3(17.0, 8.0, 0.0), "eye": Vector3(0, 40, -30.0), "nose": 60.0, "tail": 60.0, "leg": 0.0, "legs": [], "load": {}, "blast": 100.0,
		"flaps": [0, 0, 0], "wheels": 0, "vne": 66, "lag": 1.0, "para": false, "burner": false, "cabin": "merlin", "ship": true, "special": true,
	},
	# ---- the SR-71. The real one carried cameras and never a bomb; its brother, the YF-12, had three missiles in its belly
	{
		"id": "sr71", "name": "BLACKBIRD", "role": "MACH 3", "size": 1.6, "hull": 105.0, "rack": 3, "reload": 7.0,
		"text": "The SR-71, with missiles and guided bombs. Up high nothing catches it. Turns very wide.",
		"gmax": 5.6, "corner": 210.0, "mil": 8.4, "burn": 15.0, "top": 395.0, "ram": 2.1, "pk": 0.60, "roll": 1.9, "cruise": 250.0, "looks": [445.0, 19.0],
		"gun": {"gap": 1.0, "dmg": 0.0, "heat": 0.0, "none": true}, "flames": [Vector3(-3.62, 0, 10.4), Vector3(3.62, 0, 10.4)], "wide": 0.62,
		"tips": Vector3(6.8, 0.0, 8.5), "eye": Vector3(0, 0.80, -8.35), "nose": 13.5, "tail": 12.8, "leg": 3.1, "legs": [Vector3(0, -0.6, -5.2), Vector3(2.1, -0.4, 3.9)], "load": {"smart": 6, "deep": 1}, "blast": 330.0,
		"flaps": [0, 760, 560], "wheels": 640, "vne": 1850, "lag": 2.2, "para": true, "flares": true, "sight": true, "cut": Vector3(0.46, 1.55, 1.3), "torn": Vector2(0, 2.45),
	},
	# ---- taken from the enemy, and earned: earn = the rank it takes (Ranks.LIST). Their models are ours (prizes.py), his own have no moving parts
	{
		"id": "viper8", "name": "VIPER", "role": "TAKEN FROM THEM", "size": 1.6, "hull": 88.0, "rack": 4, "reload": 6.5, "earn": 3,
		"text": "Their everyday fighter. Wings swept forward: it rolls like nothing else.",
		"gmax": 13.4, "corner": 157.0, "mil": 8.0, "burn": 13.2, "top": 350.0, "ram": 0.30, "pk": 1.30, "roll": 5.6, "cruise": 185.0,
		"gun": {"gap": 0.058, "dmg": 4.0, "heat": 0.0158}, "flames": [Vector3(0, 0, 7.75)], "wide": 0.54,
		"tips": Vector3(6.5, 0.26, -1.8), "eye": Vector3(0, 1.04, -3.35), "nose": 8.6, "tail": 7.8, "leg": 2.9, "legs": [Vector3(0, -0.7, -4.4), Vector3(1.35, -0.5, 1.5)], "load": {"iron": 3, "fire": 1}, "blast": 230.0,
		"flaps": [1100, 560, 460], "wheels": 500, "vne": 1440, "lag": 1.3, "para": true,
	},
	{
		"id": "hornet8", "name": "HORNET", "role": "MISSILE CARRIER", "size": 1.6, "hull": 140.0, "rack": 6, "reload": 4.0, "earn": 5,
		"text": "Two booms, a broad back, and missiles that reload faster than on any other plane.",
		"gmax": 10.6, "corner": 160.0, "mil": 7.8, "burn": 13.0, "top": 336.0, "ram": 0.28, "pk": 1.35, "roll": 3.0, "cruise": 185.0,
		"gun": {"gap": 0.070, "dmg": 4.6, "heat": 0.0180}, "flames": [Vector3(-2.5, 0.30, 9.1), Vector3(2.5, 0.30, 9.1)], "wide": 0.44, "cut": Vector3(0.62, 2.4, 0.95),
		"tips": Vector3(7.7, 0.0, 2.7), "eye": Vector3(0, 1.14, -3.45), "nose": 7.4, "tail": 9.0, "leg": 3.0, "legs": [Vector3(0, -0.8, -4.3), Vector3(2.5, -0.4, 1.6)], "load": {"smart": 2, "cluster": 2}, "blast": 260.0,
		"flaps": [1000, 600, 465], "wheels": 520, "vne": 1430, "lag": 1.5, "para": true,
	},
	{
		"id": "sable8", "name": "SABLE", "role": "THE ACE'S OWN", "size": 1.6, "hull": 125.0, "rack": 6, "reload": 5.0, "earn": 6,
		"text": "The plane of the best pilot they had. Fast, and turns with anybody.",
		"gmax": 14.0, "corner": 165.0, "mil": 9.2, "burn": 16.5, "top": 405.0, "ram": 0.42, "pk": 1.15, "roll": 4.4, "cruise": 205.0,
		"gun": {"gap": 0.054, "dmg": 4.4, "heat": 0.0155}, "flames": [Vector3(-0.74, 0, 8.2), Vector3(0.74, 0, 8.2)], "wide": 0.6,
		"tips": Vector3(8.3, -0.75, 6.2), "eye": Vector3(0, 1.0, -4.55), "nose": 10.4, "tail": 8.4, "leg": 3.1, "legs": [Vector3(0, -0.6, -5.6), Vector3(1.7, -0.5, 2.0)], "load": {"smart": 2, "iron": 2}, "blast": 270.0,
		"flaps": [1050, 620, 470], "wheels": 560, "vne": 1560, "lag": 1.4, "para": true,
	},
	# ---- with rotors (rotor.gd). rotors: lift = what full collective gives (times its weight), fast: m/s level, climb: m/s, side: sideways m/s,
	# yaw: radians a second, wash: how far a blade reaches (m, as drawn), torque: how much full real has to work the pedals.
	# crew: gunners of ours who shoot by themselves (crew.gd): which seats, and their gun. his, reach: what it does, and how far, when the player sits there himself (else a quarter more than theirs)
	{
		"id": "cobra", "name": "COBRA", "role": "ATTACK HELICOPTER", "size": 1.6, "look": 8.6, "hull": 170.0, "rack": 8, "reload": 6.0,
		"text": "Rockets, missiles, and a turret under the nose: leave it to your gunner, or take it yourself.",
		"gmax": 2.6, "corner": 60.0, "mil": 9.0, "burn": 9.0, "top": 90.0, "ram": 0.0, "pk": 3.0, "roll": 1.7, "cruise": 62.0,
		"gun": {"gap": 0.16, "dmg": 0.0, "heat": 0.0, "none": true}, "flames": [], "wide": 0.2, "punch": 150.0, "pod_at": Vector3(1.10, -0.54, -1.1),
		"tips": Vector3(7.3, 2.28, 0.0), "eye": Vector3(0, 0.83, -1.30), "nose": 5.4, "tail": 8.7, "leg": 1.82, "legs": [], "load": {"rocket": 38}, "blast": 100.0,
		"flaps": [0, 0, 0], "wheels": 0, "vne": 352, "lag": 0.4, "para": false, "burner": false, "flares": true, "cut": Vector3(0.47, 3.1, 1.1),
		"rotors": {"lift": 1.46, "fast": 90.0, "climb": 14.0, "side": 24.0, "yaw": 1.25, "wash": 11.7, "torque": 1.0, "nose": 65.0, "lean": 100.0, "tail": 130.0, "heave": 16.2, "skid": 25.0, "lazy": 0.45},
		"seats": ["chin"], "chin_seat": Vector3(0, -0.62, -3.72), "crew": {"chin": {"gap": 0.085, "dmg": 8.0, "far": 1350.0}},
	},
	{
		"id": "heron", "name": "HERON", "role": "TRANSPORT HELICOPTER", "size": 1.6, "look": 9.6, "hull": 250.0, "rack": 4, "reload": 7.0,
		"text": "A gun in each open door. Fly past with your side to them, and your gunners do the rest.",
		"gmax": 2.3, "corner": 58.0, "mil": 8.0, "burn": 8.0, "top": 82.0, "ram": 0.0, "pk": 3.0, "roll": 1.35, "cruise": 58.0,
		"gun": {"gap": 0.16, "dmg": 0.0, "heat": 0.0, "none": true}, "flames": [], "wide": 0.2, "punch": 150.0, "pod_at": Vector3(2.76, 0.21, -1.1),
		"tips": Vector3(8.15, 2.46, 0.0), "eye": Vector3(0, 0.62, -3.02), "nose": 4.9, "tail": 10.4, "leg": 2.19, "legs": [], "load": {"rocket": 14}, "blast": 100.0,
		"flaps": [0, 0, 0], "wheels": 0, "vne": 322, "lag": 0.5, "para": false, "burner": false, "flares": true, "cut": Vector3(1.36, 2.0, 1.5),
		"rotors": {"lift": 1.38, "fast": 82.0, "climb": 12.0, "side": 20.0, "yaw": 1.0, "wash": 13.0, "torque": 0.8, "nose": 50.0, "lean": 75.0, "tail": 100.0, "heave": 12.6, "skid": 20.0, "lazy": 0.55},
		"seats": ["left", "right"], "left_seat": Vector3(-1.75, 0.10, -0.78), "right_seat": Vector3(1.75, 0.10, -0.78),
		"crew": {"left": {"gap": 0.060, "dmg": 4.2, "far": 1050.0}, "right": {"gap": 0.060, "dmg": 4.2, "far": 1050.0}},
	},
	{
		"id": "hornbill", "name": "HORNBILL", "role": "CRANE", "size": 1.6, "look": 13.0, "hull": 400.0, "rack": 0, "reload": 1e9, "card": "LIFTS TANKS AND DROPS THEM",
		"text": "A claw on a cable. Pick up what drives or stands there, and let it fall on somebody.",
		"gmax": 2.2, "corner": 54.0, "mil": 8.0, "burn": 8.0, "top": 74.0, "ram": 0.0, "pk": 3.0, "roll": 1.25, "cruise": 54.0,
		"gun": {"gap": 0.16, "dmg": 0.0, "heat": 0.0, "none": true}, "flames": [], "wide": 0.2,
		"tips": Vector3(9.7, 2.92, 0.0), "eye": Vector3(0, 0.12, -5.05), "nose": 10.0, "tail": 14.3, "leg": 3.10, "legs": [], "load": {}, "blast": 100.0,
		"flaps": [0, 0, 0], "wheels": 0, "vne": 290, "lag": 0.6, "para": false, "burner": false, "flares": true, "cut": Vector3(1.42, 2.2, 3.3), "lifts": true,
		"rotors": {"lift": 2.50, "fast": 78.0, "climb": 13.0, "side": 22.0, "yaw": 1.05, "wash": 15.5, "torque": 0.7, "nose": 52.0, "lean": 78.0, "tail": 105.0, "heave": 14.0, "skid": 20.0, "lazy": 0.50},
		"seats": ["aft"], "aft_seat": Vector3(0, -0.30, -2.45), "crew": {"aft": {"gap": 0.075, "dmg": 5.6, "far": 1100.0}},
		"how": [["{fire}:", "near a truck, a tank or a boulder. Let go of the sticks: it stops there and grabs it."], ["{fire} AGAIN:", "let go. The ring says where it falls, red means a hit."], ["{seat}:", "the claw down or up. With a load: it sets it down."], ["HOLD {seat}:", "the man who looks back and down, with a gun."]],
	},
	{
		"id": "osprey", "name": "OSPREY", "role": "TILTROTOR", "size": 1.6, "look": 12.5, "hull": 270.0, "rack": 2, "reload": 8.0,
		"text": "Rotors up, it hovers. Rotors forward, it is a plane and twice as fast. You turn them.",
		"gmax": 3.4, "corner": 98.0, "mil": 13.4, "burn": 13.4, "top": 157.0, "ram": -1.45, "pk": 3.0, "roll": 1.15, "cruise": 118.0,
		"gun": {"gap": 1.0, "dmg": 0.0, "heat": 0.0, "none": true}, "flames": [], "wide": 0.2,
		"tips": Vector3(12.9, 2.3, 0.0), "eye": Vector3(0, 0.74, -4.28), "nose": 6.6, "tail": 11.3, "leg": 2.45, "legs": [Vector3(0, -1.0, -4.9), Vector3(1.62, -0.95, 2.5)], "load": {"iron": 4, "smart": 2}, "blast": 280.0,
		"flaps": [0, 0, 0], "wheels": 420, "vne": 640, "lag": 0.6, "para": false, "burner": false, "flares": true, "cut": Vector3(1.42, 2.2, 1.6), "jump": true, "pods": true,
		"seats": ["belly", "tail"], "tail_seat": Vector3(0, 0.35, 11.4), "belly_seat": Vector3(0, -1.75, -1.2),
		"crew": {"belly": {"gap": 0.060, "dmg": 4.2, "far": 1050.0}, "tail": {"gap": 0.090, "dmg": 4.6, "far": 950.0}},
	},
	{
		"id": "potoo", "name": "POTOO", "role": "GHOST GUNSHIP", "size": 1.6, "look": 12.0, "hull": 250.0, "rack": 8, "reload": 7.0, "card": "HANGS UNSEEN, RAINS FIRE",
		"text": "Hangs right over them, quiet and unseen. Three guns under its belly, eight missiles.",
		"gmax": 3.4, "corner": 98.0, "mil": 13.4, "burn": 13.4, "top": 160.0, "ram": -1.45, "pk": 3.0, "roll": 1.15, "cruise": 116.0,
		"gun": {"gap": 1.0, "dmg": 0.0, "heat": 0.0, "none": true}, "flames": [], "wide": 0.2, "punch": 150.0, "perch": 420.0,
		"tips": Vector3(10.7, 1.46, 0.0), "eye": Vector3(0, 0.66, -4.55), "nose": 7.4, "tail": 12.9, "leg": 2.45, "legs": [Vector3(0, -1.0, -5.0), Vector3(1.5, -1.0, 1.35)], "load": {}, "blast": 100.0,
		"flaps": [0, 0, 0], "wheels": 420, "vne": 650, "lag": 0.6, "para": false, "burner": false, "flares": true, "cut": Vector3(1.9, 2.0, 1.9), "jump": true, "pods": true, "stealth": 0.10, "quiet": true,
		"seats": ["guns"], "gunship": true, "below": Vector3(0, -1.75, -0.30),
		"how": [["{seat}:", "to the guns. It flies right over them by itself, and hangs there."], ["LEFT STICK:", "at the guns: slide it anywhere. {flap_up}: higher. {flap_down}: lower."], ["{rocket}:", "at the guns: a missile to where you look."], ["", "From 450 m up nobody hears the 25 and the 40. The 105 and the missiles they notice."]],
	},
	# ---- ten more (tools/flock.py has their looks). Each is there for something nobody else can do: VISION.md
	{
		"id": "cormorant", "name": "CORMORANT", "role": "PROPELLER FIGHTER", "size": 1.6, "hull": 120.0, "rack": 0, "reload": 9.0,
		"text": "A round engine as wide as a door, bent wings, six guns, and a torpedo for ships.",
		"gmax": 9.5, "corner": 92.0, "mil": 9.5, "burn": 9.5, "top": 192.0, "ram": -0.55, "pk": 3.0, "roll": 2.7, "cruise": 140.0,
		"gun": {"gap": 0.036, "dmg": 4.6, "heat": 0.0088}, "flames": [], "wide": 0.3, "sag": 9.0, "off_at": 22.0, "firm_at": 1150.0, "turns": 14.8, "fish": Vector3(0, -1.42, -1.2), "card": "TORPEDO: LOW AND SLOW",
		"tips": Vector3(7.4, 0.30, -0.65), "eye": Vector3(0, 1.36, -0.55), "nose": 6.3, "tail": 7.0, "leg": 2.9, "legs": [Vector3(0, -0.5, 5.4), Vector3(2.7, -1.2, -1.6)], "load": {"fish": 1, "iron": 2, "fire": 1}, "blast": 220.0,
		"flaps": [420, 340, 280], "slow": 60.0, "lands": Vector2(54.0, 44.0), "wheels": 330, "vne": 860, "lag": 1.3, "para": false, "burner": false, "props": true,
		"how": [["{rocket}:", "torpedo in hand. Fly under 60 m and 250 mph."], ["{rocket} AGAIN:", "drop it, when the line lies on the gold ring."], ["HOLD {look}:", "go with the torpedo."], ["", "Six guns: short bursts. At full throttle the engine pulls it to the left."]],
	},
	{
		"id": "kite", "name": "KITE", "role": "DIVE BOMBER", "size": 1.6, "hull": 110.0, "rack": 0, "reload": 9.0,
		"text": "Dives straight down with a siren on each leg. A gunner sits with his back to you.",
		"gmax": 7.0, "corner": 78.0, "mil": 6.6, "burn": 6.6, "top": 119.0, "ram": -0.60, "pk": 3.0, "roll": 1.9, "cruise": 92.0,
		"gun": {"gap": 0.070, "dmg": 3.8, "heat": 0.0120}, "flames": [], "wide": 0.3,
		"tips": Vector3(7.75, 0.28, -0.6), "eye": Vector3(0, 1.34, -1.05), "nose": 6.8, "tail": 7.6, "leg": 3.1, "legs": [], "load": {"iron": 4, "deep": 1}, "blast": 220.0,
		"flaps": [330, 280, 230], "wheels": 0, "vne": 660, "lag": 1.4, "para": false, "burner": false, "props": true, "seats": ["rear"], "tail_gun": true, "rear_seat": Vector3(0, 1.42, 2.1),
		"fixed": true, "firm_at": 1100.0, "card": "STEEP DIVES SILENCE GUNS",
		"how": [["HOLD {brake}:", "dive. Nose straight down, from 1,000 m."], ["{rocket}:", "the bomb falls where the nose points. Then it pulls out by itself. Let go above 500 m."], ["{seat}:", "the gunner behind you."], ["", "The siren sends the crews at their guns into cover."]],
	},
	{
		"id": "swallow", "name": "SWALLOW", "role": "ACROBAT", "size": 1.6, "hull": 92.0, "rack": 4, "reload": 6.5,
		"text": "Nozzles that turn. It throws its nose round and shoots at whoever is behind it.",
		"gmax": 14.8, "corner": 150.0, "mil": 9.2, "burn": 15.2, "top": 417.0, "ram": 0.40, "pk": 1.20, "roll": 4.9, "cruise": 198.0,
		"gun": {"gap": 0.055, "dmg": 4.0, "heat": 0.0150}, "flames": [Vector3(-0.92, -0.06, 8.7), Vector3(0.92, -0.06, 8.7)], "wide": 0.46,
		"tips": Vector3(6.9, 0.02, 6.6), "eye": Vector3(0, 1.06, -5.75), "nose": 10.4, "tail": 9.4, "leg": 3.0, "legs": [Vector3(0, -0.7, -6.0), Vector3(1.5, -0.6, 2.0)], "load": {"iron": 2, "smart": 1}, "blast": 230.0,
		"flaps": [980, 600, 465], "wheels": 550, "vne": 1620, "lag": 1.1, "para": true, "agile": true, "firm_at": 1500.0, "card": "FLIPS AND SHOOTS BACKWARDS",
		"how": [["{seat}:", "flip. It looks back for a moment, and round again."], ["HOLD {seat}:", "it looks back longer."], ["", "Guns and missiles go backwards, too. Each flip costs more than half its speed. Under 250 mph it won't."]],
	},
	{
		"id": "petrel", "name": "PETREL", "role": "SHIP THAT FLIES", "size": 1.5, "hull": 900.0, "rack": 6, "reload": 40.0, "card": "UNSEEN, SIX BIG MISSILES",
		"text": "A ship that flies, below every radar. Big missiles, small ones for planes, two turrets.",
		"gmax": 1.8, "corner": 95.0, "mil": 6.0, "burn": 6.0, "top": 153.0, "ram": 0.0, "pk": 3.0, "roll": 0.8, "cruise": 125.0,
		"gun": {"gap": 1.0, "dmg": 0.0, "heat": 0.0, "none": true}, "flames": [], "wide": 0.36, "punch": 450.0,
		"tips": Vector3(11.1, 1.0, 0.0), "eye": Vector3(0, 2.24, -14.3), "nose": 19.0, "tail": 20.4, "leg": 2.4, "legs": [], "load": {}, "blast": 260.0,
		"flaps": [0, 0, 0], "wheels": 0, "vne": 640, "lag": 2.0, "para": false, "burner": false, "flares": true, "cut": Vector3(1.3, 2.4, 1.8), "sea": true,
		"seats": ["bow", "back"], "mounts": true, "bow_seat": Vector3(0, 1.45, -17.25), "back_seat": Vector3(0, 2.62, 9.4),
		"crew": {"bow": {"gap": 0.080, "dmg": 1.3, "far": 900.0, "his": 7.5, "reach": 1500.0}, "back": {"gap": 0.080, "dmg": 1.3, "far": 900.0, "his": 7.5, "reach": 1500.0}},
		"how": [["HOLD {boost}:", "all eight engines, and it comes out of the water."], ["{next}, {rocket}:", "pick a target, and a missile goes there, whichever way you face."], ["HOLD {fire}:", "both turrets at your target. {seat}: man one yourself."],
			["", "Pull: up, over low islands. Seen up there. Let go: down again."], ["", "The crew loads a big one every 40 seconds. All six at once: lie still in the green ring."]],
	},
	{
		"id": "stork", "name": "STORK", "role": "TRANSPORT", "size": 1.6, "hull": 380.0, "rack": 0, "reload": 9.0, "card": "SLOW, AND STOPS ANYWHERE",
		"text": "Opens its ramp, and the sky fills with parachutes. Stops on any short runway.",
		"gmax": 3.2, "corner": 62.0, "mil": 6.4, "burn": 6.4, "top": 217.0, "ram": 0.05, "pk": 2.6, "roll": 1.1, "cruise": 140.0, "slow": 74.0, "off_at": 26.0, "lands": Vector2(54.0, 38.0), "firm_at": 1050.0,
		"gun": {"gap": 1.0, "dmg": 0.0, "heat": 0.0, "none": true}, "flames": [], "wide": 0.6,
		"tips": Vector3(14.8, 1.9, 0.0), "eye": Vector3(0, 1.36, -9.9), "nose": 13.4, "tail": 15.4, "leg": 2.6, "legs": [Vector3(0, -1.2, -9.4), Vector3(1.8, -1.2, 0.0)], "load": {"men": 100, "crate": 8}, "blast": 1.0, "drops": true, "sight": true,
		"flaps": [0, 430, 330], "wheels": 420, "vne": 860, "lag": 1.8, "para": false, "burner": false, "flares": true, "cut": Vector3(1.4, 2.6, 1.8),
		"how": [["{rocket}:", "20 men jump, or a crate. Under 200 mph, over 110 m. From 1500 m up no flak reaches you."], ["{swap}:", "men or crates."], ["{roll}:", "flares. It has no gun."], ["", "On an island they go from gun to gun by themselves and hold the runway: nobody takes off."]],
	},
	{
		"id": "puffin", "name": "PUFFIN", "role": "FLYING BOAT", "size": 1.6, "hull": 260.0, "rack": 0, "reload": 9.0,
		"text": "Lands on the water and starts again from there. Five gunners keep fighters away.",
		"gmax": 3.4, "corner": 72.0, "mil": 7.4, "burn": 7.4, "top": 133.0, "ram": -0.55, "pk": 3.0, "roll": 1.2, "cruise": 98.0,
		"gun": {"gap": 0.075, "dmg": 4.2, "heat": 0.0110}, "flames": [], "wide": 0.3, "sag": 12.0, "off_at": 24.0, "firm_at": 1500.0, "fish": Vector3(4.3, 2.12, -0.5), "fish_size": 0.72, "card": "OR 8 DEPTH CHARGES",
		"tips": Vector3(10.4, 3.0, -0.2), "eye": Vector3(0, 1.56, -4.7), "nose": 8.9, "tail": 10.8, "leg": 2.2, "legs": [Vector3(0, -0.9, -5.6), Vector3(1.3, -0.8, 0.6)], "load": {"fish": 2}, "blast": 260.0,
		"flaps": [0, 300, 240], "slow": 52.0, "lands": Vector2(58.0, 48.0), "wheels": 300, "vne": 560, "lag": 1.2, "para": false, "burner": false, "flares": true, "props": true, "cut": Vector3(1.0, 2.0, 1.5), "boat": true,
		"seats": ["bow", "back", "port", "starboard", "stern"], "mounts": true, "bow_seat": Vector3(0, 1.30, -6.95), "back_seat": Vector3(0, 3.84, -0.20), "port_seat": Vector3(-1.15, 0.66, 3.35),
		"starboard_seat": Vector3(1.15, 0.66, 3.35), "stern_seat": Vector3(0, 0.92, 10.0),
		"crew": {"bow": {"gap": 0.075, "dmg": 1.0, "far": 600.0, "his": 5.0, "reach": 1100.0}, "back": {"gap": 0.075, "dmg": 1.0, "far": 600.0, "his": 5.0, "reach": 1100.0}, "port": {"gap": 0.075, "dmg": 1.0, "far": 600.0, "his": 5.0, "reach": 1100.0},
			"starboard": {"gap": 0.075, "dmg": 1.0, "far": 600.0, "his": 5.0, "reach": 1100.0}, "stern": {"gap": 0.075, "dmg": 1.0, "far": 600.0, "his": 5.0, "reach": 1100.0}},
		"how": [["{seat}:", "its five guns, one by one, landed too."], ["HOLD {seat}:", "when it has landed: torpedoes or depth charges."], ["{rocket}:", "torpedo in hand, low and slow. Again: drop it."], ["", "It lands on calm water: wheels up, flaps down. There it is mended."]], "torn": Vector2(7.1, 0),
	},
	{
		"id": "magpie", "name": "MAGPIE", "role": "RADAR THIEF", "size": 1.6, "hull": 110.0, "rack": 4, "reload": 7.5,
		"text": "Blinds their launchers and turns missiles round in flight. Fighters see it at once.",
		"gmax": 8.8, "corner": 150.0, "mil": 7.6, "burn": 7.6, "top": 319.0, "ram": 0.20, "pk": 1.9, "roll": 2.8, "cruise": 185.0,
		"gun": {"gap": 0.080, "dmg": 4.0, "heat": 0.0170}, "flames": [Vector3(-1.10, -0.22, 6.6), Vector3(1.10, -0.22, 6.6)], "wide": 0.42,
		"tips": Vector3(8.15, 0.04, 3.2), "eye": Vector3(0.36, 1.40, -5.3), "nose": 9.4, "tail": 9.6, "leg": 2.9, "legs": [Vector3(0, -0.8, -6.4), Vector3(1.5, -0.8, 1.4)], "load": {"smart": 1}, "blast": 220.0,
		"flaps": [760, 560, 420], "wheels": 520, "vne": 1260, "lag": 1.8, "para": true, "burner": false, "flares": true, "cut": Vector3(0.95, 2.4, 1.6), "card": "JAMS, AND TURNS MISSILES",
		"how": [["{seat}:", "jam. Launchers go blind, but fighters see you. Again: stop."], ["HOLD {seat}:", "a missile that comes for you turns round."], ["{rocket}:", "a missile finds a radar that is on. So don't jam that one."]],
	},
	{
		"id": "goshawk", "name": "GOSHAWK", "role": "DRONE LEADER", "size": 1.6, "hull": 120.0, "rack": 6, "reload": 5.5,
		"text": "Two drones ride on its wings. They let go on a word, and do as they are told.",
		"gmax": 11.2, "corner": 162.0, "mil": 8.6, "burn": 14.2, "top": 375.0, "ram": 0.34, "pk": 1.30, "roll": 3.3, "cruise": 195.0,
		"gun": {"gap": 0.065, "dmg": 4.5, "heat": 0.0165}, "flames": [Vector3(0, 0.0, 8.8)], "wide": 0.62,
		"tips": Vector3(9.2, 0.20, 3.8), "eye": Vector3(0, 1.26, -5.1), "nose": 9.6, "tail": 9.0, "leg": 2.9, "legs": [Vector3(0, -0.7, -5.4), Vector3(1.6, -0.6, 1.8)], "load": {"smart": 2}, "blast": 240.0,
		"flaps": [900, 600, 460], "wheels": 540, "vne": 1500, "lag": 1.5, "para": true, "card": "2 DRONES TAKE YOUR ORDERS",
		"how": [["{seat}:", "both drones attack the enemy you point at, then the next ones by themselves."], ["{seat} AGAIN:", "back to you."], ["HOLD {seat}:", "they fly out and draw missiles away."], ["", "Each has a gun and 3 small missiles. Beside you they reload and guard you. A lost one is back when you land."]],
	},
	{
		"id": "owl", "name": "OWL", "role": "FLYING RADAR", "size": 1.6, "hull": 300.0, "rack": 0, "reload": 9.0,
		"text": "Sees through fog and night, and sends our fighters where they are needed.",
		"gmax": 3.0, "corner": 104.0, "mil": 5.8, "burn": 5.8, "top": 236.0, "ram": 0.05, "pk": 2.4, "roll": 0.95, "cruise": 165.0,
		"gun": {"gap": 1.0, "dmg": 0.0, "heat": 0.0, "none": true}, "flames": [], "wide": 0.4,
		"tips": Vector3(18.0, 0.36, 7.9), "eye": Vector3(0, 1.62, -14.7), "nose": 17.4, "tail": 18.0, "leg": 3.3, "legs": [Vector3(0, -1.3, -13.0), Vector3(2.2, -1.0, 1.0)], "load": {}, "blast": 100.0,
		"flaps": [0, 460, 350], "wheels": 460, "vne": 960, "lag": 2.0, "para": false, "burner": false, "flares": true, "cut": Vector3(1.3, 2.4, 1.8), "commands": true, "card": "SEES ALL, LEADS 4 FIGHTERS",
		"how": [["{seat}:", "one of your four fighters goes for whom you point at. Again: one more."], ["HOLD {seat}:", "all four protect you."], ["{next}:", "pick one. On the ground they drop bombs."], ["{roll}:", "flares. It has no gun."]],
	},
	{
		"id": "sunbird", "name": "SUNBIRD", "role": "LASER PLANE", "size": 1.6, "hull": 300.0, "rack": 0, "reload": 9.0,
		"text": "Its bill opens, and out comes light. Whatever it points at burns, at once.",
		"gmax": 4.4, "corner": 106.0, "mil": 7.0, "burn": 7.0, "top": 262.0, "ram": 0.05, "pk": 2.0, "roll": 1.35, "cruise": 170.0,
		"gun": {"gap": 1.0, "dmg": 0.0, "heat": 0.0, "none": true}, "flames": [], "wide": 0.4,
		"tips": Vector3(16.9, 0.86, 7.6), "eye": Vector3(0, 1.80, -10.0), "nose": 20.0, "tail": 17.4, "leg": 3.4, "legs": [Vector3(0, -1.3, -9.6), Vector3(2.4, -1.1, 1.4)], "load": {}, "blast": 100.0,
		"flaps": [0, 480, 360], "wheels": 470, "vne": 1000, "lag": 1.9, "para": false, "burner": false, "flares": true, "cut": Vector3(1.3, 2.4, 1.8), "laser": true, "card": "A LASER: IT HITS AT ONCE",
		"how": [["HOLD {fire}:", "the laser. It burns planes, missiles and guns, and cuts wings off."], ["{seat}:", "it guards you: missiles, and whoever is behind you. Again: off."], ["HOLD {seat}:", "all it has at once. Then it has to cool down."], ["{roll}:", "flares."], ["", "Clouds stop the light. Long bursts make it too hot: watch the bar."]],
	},
	{
		"id": "cuckoo", "name": "CUCKOO", "role": "TEST PLANE", "size": 1.6, "hull": 110.0, "rack": 0, "reload": 9.0,
		"text": "An egg hangs under its belly, and at every take-off it holds another surprise.",
		"gmax": 11.6, "corner": 158.0, "mil": 8.4, "burn": 14.0, "top": 378.0, "ram": 0.36, "pk": 1.25, "roll": 3.6, "cruise": 195.0,
		"gun": {"gap": 0.065, "dmg": 4.0, "heat": 0.0165}, "flames": [Vector3(0, 0.0, 8.8)], "wide": 0.54,
		"tips": Vector3(7.7, 1.0, 3.6), "eye": Vector3(0, 1.20, -4.9), "nose": 9.4, "tail": 11.4, "leg": 3.1, "legs": [Vector3(0, -0.7, -5.6), Vector3(1.4, -0.6, 2.4)], "load": {}, "blast": 240.0,
		"flaps": [900, 600, 460], "wheels": 540, "vne": 1520, "lag": 1.5, "para": true, "egg": true, "card": "A SURPRISE EVERY TAKE-OFF",
		"how": [["{rocket}:", "whatever is in the egg. The panel at the top says what, and how many are left."], ["", "At every take-off it is another one, and 25 seconds after one is empty."], ["", "Grey: common. Green: uncommon. Blue: rare. Gold: very rare."], ["{fire}:", "an ordinary gun."], ["", "These are prototypes. Now and then one does what it likes."]],
	},
	{
		"id": "roc", "name": "ROC", "role": "FLYING CARRIER", "size": 1.6, "hull": 1500.0, "rack": 0, "reload": 9.0,
		"text": "An airship with seven guns, a heavy one below. In its claws a small fighter for you.",
		"gmax": 2.0, "corner": 40.0, "mil": 5.0, "burn": 5.0, "top": 72.0, "ram": 0.0, "pk": 3.4, "roll": 0.6, "cruise": 46.0,
		"gun": {"gap": 1.0, "dmg": 0.0, "heat": 0.0, "none": true}, "flames": [], "wide": 0.3, "props": true, "carries": true,
		"tips": Vector3(28.0, 5.2, 1.0), "eye": Vector3(0, -6.6, -14.6), "nose": 33.0, "tail": 37.0, "leg": 20.0, "legs": [Vector3(0, -7.0, -8.0), Vector3(2.0, -7.0, 6.0)], "load": {}, "blast": 100.0,
		"flaps": [0, 0, 0], "wheels": 400, "vne": 400, "lag": 2.4, "para": false, "burner": false, "flares": true, "cut": Vector3(1.4, 2.6, 2.2), "card": "CARRIES A FIGHTER",
		"seats": ["bow", "back", "port", "starboard", "stern", "keel", "under"], "mounts": true, "keel_seat": Vector3(0, -11.7, -9.0), "under_seat": Vector3(0, -8.2, 16.0), "bow_seat": Vector3(0, 7.5, -16.2), "back_seat": Vector3(0, 7.9, 8.6), "port_seat": Vector3(-7.1, -0.5, 11.2),
		"starboard_seat": Vector3(7.1, -0.5, 11.2), "stern_seat": Vector3(0, 0.6, 31.6),
		"crew": {"bow": {"gap": 0.080, "dmg": 1.4, "far": 900.0, "his": 8.0, "reach": 1500.0}, "back": {"gap": 0.080, "dmg": 1.4, "far": 900.0, "his": 8.0, "reach": 1500.0}, "port": {"gap": 0.080, "dmg": 1.4, "far": 900.0, "his": 8.0, "reach": 1500.0},
			"starboard": {"gap": 0.080, "dmg": 1.4, "far": 900.0, "his": 8.0, "reach": 1500.0}, "stern": {"gap": 0.080, "dmg": 1.4, "far": 900.0, "his": 8.0, "reach": 1500.0},
			"keel": {"gap": 5.5, "shell": 2, "dmg": 1.0, "far": 1600.0, "reach": 2800.0}, "under": {"gap": 0.080, "dmg": 1.4, "far": 900.0, "his": 8.0, "reach": 1500.0}},
		"how": [["{seat}:", "drop out in WREN, the fighter. Her crew flies on and shoots."], ["{seat} AGAIN:", "back into the claw: mended and loaded. By hand it is worth 500."], ["HOLD {fire}:", "all her guns at your target, the heavy one below too."], ["HOLD {seat}:", "man her seven guns, one by one."],
			["", "Three WRENs. Shot down, you are back aboard. If ROC falls, a jet is lost. She never lands: lie still over the runway."]],
	},
	{
		"id": "wren", "name": "WREN", "role": "PARASITE FIGHTER", "size": 1.6, "hull": 85.0, "rack": 3, "reload": 9.0,
		"text": "Small, quick, and at home in the claws of the big one.",
		"gmax": 13.0, "corner": 140.0, "mil": 9.4, "burn": 14.6, "top": 372.0, "ram": 0.32, "pk": 1.10, "roll": 4.8, "cruise": 190.0,
		"gun": {"gap": 0.060, "dmg": 4.0, "heat": 0.0150}, "flames": [Vector3(0, 0.0, 4.6)], "wide": 0.48,
		"tips": Vector3(4.7, 0.06, 0.6), "eye": Vector3(0, 1.26, -3.0), "nose": 8.4, "tail": 5.0, "leg": 2.0, "legs": [Vector3(0, -0.7, -3.2), Vector3(1.0, -0.6, 1.2)], "load": {}, "blast": 100.0,
		"flaps": [900, 600, 460], "wheels": 540, "vne": 1450, "lag": 1.1, "para": true, "special": true,
	},
	{
		"id": "x37b", "name": "X-37B", "role": "SMALL SHUTTLE", "size": 1.6, "hull": 90.0, "rack": 0, "reload": 9.0,
		"text": "Nobody is aboard: you fly it from the ground. Once round the world, and home without an engine.",
		"gmax": 5.0, "corner": 120.0, "mil": 0.0, "burn": 30.0, "top": 300.0, "ram": 0.0, "pk": 1.4, "roll": 1.6, "cruise": 150.0,
		"gun": {"gap": 1.0, "dmg": 0.0, "heat": 0.0, "none": true}, "flames": [Vector3(0.20, 0.08, 4.9)], "wide": 0.2,
		"tips": Vector3(2.3, -0.22, 2.8), "eye": Vector3(0, 0.66, -3.3), "nose": 4.6, "tail": 5.0, "leg": 1.7, "legs": [Vector3(0, -0.4, -3.2), Vector3(0.9, -0.4, 1.8)], "load": {}, "blast": 100.0,
		"flaps": [0, 0, 0], "wheels": 520, "vne": 27500, "lag": 0.4, "para": true, "burner": false, "special": true, "shuttle": true, "slim": 0.00018,
		"how": [["{rocket}:", "light it, drop the boosters, let the satellite go."], ["HOLD {rocket}:", "brake, when the red mark is on the H."], ["{seat}:", "open the bay, close it."], ["{roll}:", "in orbit time runs faster."], ["", "On the way down keep the dot in the ring. Then land without an engine: follow the green gates."]],
	},
	{
		"id": "starling", "name": "STARLING", "role": "FLOCK LEADER", "size": 1.6, "hull": 95.0, "rack": 2, "reload": 7.0, "flock": 60,
		"text": "Sixty small birds of steel fly wherever it flies, and pour over whoever you point at.",
		"gmax": 12.4, "corner": 158.0, "mil": 8.4, "burn": 13.4, "top": 352.0, "ram": 0.30, "pk": 1.30, "roll": 4.3, "cruise": 190.0,
		"gun": {"gap": 0.062, "dmg": 3.8, "heat": 0.0165}, "flames": [Vector3(0, 0.0, 8.7)], "wide": 0.58,
		"tips": Vector3(7.95, 0.02, 2.7), "eye": Vector3(0, 1.46, -4.5), "nose": 10.1, "tail": 9.0, "leg": 2.9, "legs": [Vector3(0, -0.6, -5.4), Vector3(1.35, -0.7, 1.4)], "load": {}, "blast": 200.0,
		"flaps": [900, 590, 455], "wheels": 530, "vne": 1460, "lag": 1.3, "para": true, "card": "60 DRONES FLY AS ONE",
		"how": [["{seat}:", "the flock pours over the enemy you point at, then over the next one. Every peck may cost a bird."], ["{seat} AGAIN:", "back to you."], ["HOLD {seat}:", "a wall around you. It catches missiles and bullets, as long as you hold."], ["", "New ones join you all the time, faster while they are few. Beside you they peck at whoever comes close."]],
	},
	{
		"id": "dipper", "name": "DIPPER", "role": "PLANE THAT SWIMS", "size": 1.6, "hull": 125.0, "rack": 4, "reload": 14.0, "swings": true, "dives": true,
		"text": "Flies into the sea and on below it. No radar looks down there. Torpedoes, and out again.",
		"gmax": 10.4, "corner": 150.0, "mil": 8.0, "burn": 12.6, "top": 330.0, "ram": 0.24, "pk": 1.45, "roll": 3.2, "cruise": 175.0,
		"gun": {"gap": 0.068, "dmg": 4.2, "heat": 0.0170}, "flames": [Vector3(0, 0.12, 8.3)], "wide": 0.42,
		"tips": Vector3(6.9, 0.04, 1.4), "tips_back": Vector3(3.6, 0.04, 5.6), "eye": Vector3(0, 1.50, -4.3), "nose": 9.2, "tail": 8.6, "leg": 3.0, "legs": [Vector3(0, -0.9, -4.8), Vector3(1.4, -0.9, 1.2)], "load": {}, "blast": 220.0,
		"flaps": [0, 560, 430], "wheels": 510, "vne": 1380, "lag": 1.4, "para": true, "card": "FLIES ON UNDER WATER",
		"how": [["FLY INTO THE SEA,", "or {seat}: it dives by itself. Slower than 450 mph."], ["{seat} AGAIN:", "up, and out with a leap. HOLD it: over the top, and back in by itself."],
			["{fire}:", "down there: a torpedo. It finds the ship ahead of you."], ["{tail}:", "the rudder, also when it creeps."], ["HOLD {view}:", "the periscope. {next}: the next one round. Pick a plane, leap, and your missile has it."], ["", "Nobody sees you below 8 m. Destroyers hear you when you are fast and near."]],
	},
	{
		"id": "emperor", "name": "EMPEROR", "role": "DEEP DIVER", "size": 1.6, "look": 12.5, "hull": 290.0, "rack": 2, "reload": 16.0, "swings": true, "dives": true,
		"text": "Clumsy up here. Down there nobody catches it, and nothing is too deep for it.",
		"gmax": 6.4, "corner": 128.0, "mil": 6.6, "burn": 9.8, "top": 262.0, "ram": 0.12, "pk": 1.6, "roll": 1.9, "cruise": 150.0,
		"gun": {"gap": 0.090, "dmg": 4.4, "heat": 0.0190}, "flames": [Vector3(0, 0.12, 10.9)], "wide": 0.50,
		"tips": Vector3(7.3, -0.14, 1.9), "tips_back": Vector3(5.2, -0.14, 6.6), "eye": Vector3(0, 2.02, -5.0), "nose": 12.1, "tail": 10.5, "leg": 3.4, "legs": [Vector3(0, -1.5, -5.4), Vector3(1.7, -1.5, 1.4)], "load": {}, "blast": 220.0,
		"flaps": [0, 500, 380], "wheels": 460, "vne": 1080, "lag": 1.9, "para": true, "card": "DIVES 10,935 M DEEP",
		"how": [["FLY INTO THE SEA,", "or {seat}: it dives by itself. Pull up hard, and it leaps out. HOLD {view}: periscope."], ["{seat}, DOWN THERE:", "the sonar. It lights up the dark, and what lives comes back orange."], ["HOLD {seat}:", "a shock. Whatever holds you lets go."], ["{fire}, {rocket}:", "the needle gun, a torpedo. With the afterburner it goes down or up a third faster."]],
	},
]

## The order in the hangar: fighters, the two for the ground, helicopters, bombers, the gunship. (New planes go to the end of LIST: old saves know them by id.)
const SHOW: Array[String] = ["merlin", "swift", "peregrine", "sr71", "gannet", "swallow", "goshawk", "harpy", "jackdaw", "shrike", "cormorant", "kingfisher", "viper8", "hornet8", "sable8", "magpie", "condor", "nightjar", "kite",
	"cobra", "heron", "hornbill", "osprey", "potoo", "sunbird", "cuckoo", "roc", "puffin", "petrel", "albatross", "skua", "vulture8", "raven", "pelican", "ac130", "stork", "owl", "starling", "dipper", "emperor", "x1b", "x37b", "trident", "auk"]


## The same planes on shelves, for the page where one is picked (picker.gd). Seven fit side by side, and there is room for seven rows.
const KINDS := [
	["FIGHTERS", ["merlin", "swift", "peregrine", "sr71", "gannet", "swallow", "harpy", "shrike", "cormorant", "viper8", "hornet8", "sable8"]],
	["ATTACK, AND AN AIRSHIP", ["jackdaw", "kingfisher", "condor", "nightjar", "kite", "ac130", "roc"]],
	["BOMBERS", ["albatross", "skua", "vulture8", "raven", "pelican"]],
	["DIVERS", ["dipper", "emperor"], "beside"],
	["HELICOPTERS", ["cobra", "heron", "hornbill", "osprey", "potoo"]],
	["EXPERIMENTS", ["sunbird", "cuckoo"], "beside"],              # (on the same row as the ones before it, if there is room)
	["SPECIALISTS", ["goshawk", "starling", "magpie", "owl", "stork", "puffin", "petrel"]]]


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


## The planes a sortie can be flown with (only: what it asks for, empty = whatever is not special).
static func fleet(only: Array) -> Array:
	var out := []
	for id in SHOW:
		var p := find(id)
		if (id in only) if not only.is_empty() else not p.has("special"):
			out.append(p)
	return out


## Why a helicopter ("no_rotors" of a sortie or an order), OWL, or a plane with a file of its own (kit.gd: no_use) is no use there, or "". Better to read it in the hangar than to
## find out up there.
static func why_not(p: Dictionary, about: Dictionary) -> String:
	if p.has("commands"):                             # OWL: its fighters have one bomb each. That is enough for a gun or a runway, not for a town, a convoy at sea, or these two
		for s: Dictionary in about.get("steps", []):
			if s.get("run", "") is String and s.get("run", "") == "theirs" and not about.isle.run.air:
				return "FOUR SMALL BOMBS WON'T STOP A CONVOY"
			if s.has("raze") or s.has("boss") or s.get("bots") is Dictionary and (s.bots as Dictionary).has("colossus"):
				return "FOUR SMALL BOMBS ARE NOT ENOUGH FOR THAT"
	if p.has("rotors") and about.has("no_rotors"):
		return about.no_rotors
	return Kit.why_not(p.id, about)


## What its gunners fire off in a second, the best of them.
static func _crew_fire(p: Dictionary) -> float:
	var most := 0.0
	for k: String in p.crew:
		most = maxf(most, float(p.crew[k].dmg) / float(p.crew[k].gap))
	return most


## 0..1 for the bars in the hangar. (turns: a slow one turns tighter than its G say. looks: a plane whose engines only wake up high and fast says here how it compares.)
static func bars(p: Dictionary) -> Array:
	return [["SPEED", inverse_lerp(285.0, 445.0, p.get("looks", [p.top])[0])], ["CLIMB", inverse_lerp(5.5, 19.0, p.get("looks", [0.0, p.burn])[1])], ["TURN", inverse_lerp(3.5, 14.8, p.get("turns", p.gmax))], ["ROLL", inverse_lerp(0.8, 5.1, p.roll)],
		["ARMOR", inverse_lerp(30.0, 520.0, p.hull)], ["GUN", inverse_lerp(30.0, 102.0, p.gun.dmg / p.gun.gap) if not p.has("gunship") and not p.has("crew") and not p.has("laser") else (1.0 if p.has("gunship") or p.has("laser") else inverse_lerp(30.0, 102.0, maxf(_crew_fire(p), p.gun.dmg / p.gun.gap)))], ["MISSILES", float(p.rack) / 6.0], ["BOMBS", pow(bombs(p) * float(p.blast) / 21600.0, 0.6)]]
