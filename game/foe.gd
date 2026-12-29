class_name Foe
extends Craft
## Everybody else in the sky, on the sea and on the ground - and Bishop, who flies like they do but for us.

## armor: how much of a bullet gets through (0.2 or less = thick concrete: Bomb.KINDS.hard counts). ruin: the model of what is left.
## chain / spread: it blows up and hurts its neighbours, this hard and this far. flat: only a hit on it counts. fall: "over" = tips over.
const TYPES := {
	"drone": {"part": "drone", "size": 1.9, "hp": 16, "grow": 5.0, "pts": 30, "go": [80.0, 110.0, 150.0], "turn": 0.5, "kind": "drone", "boom": 9.0,
		"tips": Vector3(5.6, 0, 0.5), "flames": [Vector3(0, -0.8, 3.6)], "wide": 0.3, "title": "DRONE"},
	"viper": {"part": "viper", "size": 1.75, "hp": 44, "grow": 4.5, "pts": 100, "go": [95.0, 172.0, 300.0], "turn": 1.0, "gmax": 8.2, "corner": 150.0, "kind": "air", "boom": 12.0,
		"tips": Vector3(6.5, 0.26, -1.6), "flames": [Vector3(0, 0, 7.6)], "wide": 0.55, "title": "VIPER"},
	"hornet": {"part": "hornet", "size": 1.75, "hp": 76, "grow": 4.5, "pts": 150, "go": [95.0, 164.0, 285.0], "turn": 0.88, "gmax": 7.2, "corner": 150.0, "kind": "air", "boom": 14.0, "rockets": true,
		"tips": Vector3(7.7, 0, 2.8), "flames": [Vector3(-2.5, 0.3, 8.9), Vector3(2.5, 0.3, 8.9)], "wide": 0.36, "title": "HORNET"},
	"vulture": {"part": "vulture", "size": 1.85, "hp": 400, "grow": 4.0, "pts": 1200, "go": [100.0, 192.0, 372.0], "turn": 1.25, "gmax": 11.5, "corner": 160.0, "kind": "air", "boom": 18.0, "rockets": true,
		"tips": Vector3(8.2, -0.7, 6.2), "flames": [Vector3(-0.74, 0, 8.0), Vector3(0.74, 0, 8.0)], "wide": 0.5, "title": "SABLE", "hot": Vector3(0.72, 0.36, 1.0)},
	"bishop": {"part": "merlin", "size": 1.6, "hp": 9999, "grow": 3.0, "pts": 0, "go": [95.0, 190.0, 350.0], "turn": 1.1, "gmax": 11.0, "corner": 165.0, "kind": "air", "boom": 12.0, "tint": Vector3(0.75, 1.1, 1.9),
		"tips": Vector3(6.7, -0.1, 5.7), "flames": [Vector3(-0.82, 0, 8.4), Vector3(0.82, 0, 8.4)], "wide": 0.5, "title": "BISHOP"},
	"bomber": {"part": "bomber", "size": 1.5, "hp": 135, "grow": 3.0, "pts": 300, "go": [64.0, 72.0, 80.0], "turn": 0.22, "kind": "path", "boom": 26.0, "sting": 0.75, "camo": 0.5,
		"tips": Vector3(19.0, 2.3, 3.6), "flames": [Vector3(-6.2, 1.2, 5.2), Vector3(6.2, 1.2, 5.2), Vector3(-11.6, 1.4, 6.0), Vector3(11.6, 1.4, 6.0)], "wide": 0.42, "title": "BOMBER"},
	"ferry": {"part": "ferry", "size": 1.7, "hp": 420, "grow": 0.0, "pts": 0, "go": [80.0, 104.0, 115.0], "turn": 0.2, "kind": "path", "boom": 28.0, "camo": 0.5,
		"tips": Vector3(18.0, 1.7, 0), "flames": [], "wide": 0.4, "title": "FERRY ONE"},
	"gunboat": {"part": "gunboat", "size": 1.7, "hp": 70, "grow": 5.0, "pts": 150, "go": [9.0, 13.0, 16.0], "turn": 0.10, "kind": "sea", "boom": 18.0, "title": "GUNBOAT",
		"guns": [Vector3(0, 2.6, -8.0)], "gun_size": 0.7},
	"sub": {"part": "sub", "size": 1.5, "hp": 190, "grow": 4.0, "pts": 500, "go": [6.0, 15.0, 15.0], "turn": 0.05, "kind": "sea", "boom": 30.0, "title": "SUBMARINE"},
	"destroyer": {"part": "destroyer", "size": 1.6, "hp": 300, "grow": 4.0, "pts": 600, "go": [8.0, 11.0, 13.0], "turn": 0.05, "kind": "sea", "boom": 40.0, "title": "DESTROYER",
		"guns": [Vector3(0, 5.2, -32), Vector3(0, 8.2, 18), Vector3(0, 4.4, 28)], "gun_size": 1.3},
	"cruiser": {"part": "cruiser", "size": 1.7, "hp": 760, "grow": 4.0, "pts": 1500, "go": [7.0, 9.0, 11.0], "turn": 0.03, "kind": "sea", "boom": 60.0, "title": "CRUISER",
		"guns": [Vector3(0, 7.8, -52), Vector3(0, 7.0, -38), Vector3(0, 12.8, 32), Vector3(0, 6.0, 48)], "gun_size": 1.9},
	"sam": {"part": "pad", "size": 1.5, "hp": 60, "grow": 5.0, "pts": 200, "go": [0.0, 0.0, 0.0], "turn": 0.0, "kind": "site", "boom": 24.0, "title": "LAUNCHER", "ruin": "ruin_pad"},
	"flak": {"part": "flak_pad", "size": 1.6, "hp": 55, "grow": 5.0, "pts": 150, "go": [0.0, 0.0, 0.0], "turn": 0.0, "kind": "site", "boom": 16.0, "title": "FLAK GUN", "ruin": "ruin_flak_pad", "sting": 0.55, "guns": [Vector3(0, 2.0, 0)], "gun_size": 1.0},
	# ---- what we build ourselves in the island war (tools/forts.py); beach.gd tells them when to shoot
	"coast": {"part": "coast_pad", "size": 1.3, "hp": 170, "grow": 4.0, "pts": 400, "go": [0.0, 0.0, 0.0], "turn": 0.0, "kind": "site", "boom": 26.0, "title": "COAST GUN", "ruin": "ruin_coast_pad", "camo": 0.0, "guns": [Vector3(0, 2.4, 0)], "gun_part": "coast_gun", "gun_size": 1.0},
	"gen": {"part": "gen", "size": 1.3, "hp": 150, "grow": 3.0, "pts": 400, "go": [0.0, 0.0, 0.0], "turn": 0.0, "kind": "site", "boom": 30.0, "title": "GENERATOR", "ruin": "ruin_gen", "camo": 0.0},
	"guard": {"part": "panzer", "size": 1.25, "hp": 230, "grow": 2.0, "pts": 250, "go": [0.0, 0.0, 0.0], "turn": 0.0, "kind": "site", "boom": 20.0, "title": "TANK", "camo": 0.8, "heat": 0.66, "ruin": "ruin_panzer", "armor": 0.32},
	"tank": {"part": "fuel_tank", "size": 1.6, "hp": 90, "grow": 2.0, "pts": 200, "go": [0.0, 0.0, 0.0], "turn": 0.0, "kind": "site", "boom": 40.0, "title": "FUEL TANK", "chain": 260.0, "ruin": "ruin_fuel_tank"},
	"works": {"part": "works", "size": 1.6, "hp": 1500, "grow": 2.0, "pts": 2500, "go": [0.0, 0.0, 0.0], "turn": 0.0, "kind": "site", "boom": 70.0, "title": "FOUNDRY", "armor": 0.10, "ruin": "ruin_works"},
	"bunker": {"part": "bunker", "size": 1.6, "hp": 520, "grow": 2.0, "pts": 700, "go": [0.0, 0.0, 0.0], "turn": 0.0, "kind": "site", "boom": 34.0, "title": "BUNKER", "armor": 0.10, "ruin": "ruin_bunker"},
	"shed": {"part": "shed", "size": 1.6, "hp": 420, "grow": 2.0, "pts": 500, "go": [0.0, 0.0, 0.0], "turn": 0.0, "kind": "site", "boom": 36.0, "title": "HANGAR", "armor": 0.35, "ruin": "ruin_shed"},
	"parked": {"part": "bomber", "size": 1.5, "hp": 130, "grow": 2.0, "pts": 400, "go": [0.0, 0.0, 0.0], "turn": 0.0, "kind": "site", "boom": 34.0, "title": "PARKED BOMBER", "camo": 0.5, "chain": 90.0, "ruin": "ruin_plane", "ruin_size": 1.6},
	"mast": {"part": "mast", "size": 1.9, "hp": 120, "grow": 6.0, "pts": 300, "go": [0.0, 0.0, 0.0], "turn": 0.0, "kind": "site", "boom": 28.0, "title": "RADAR MAST", "ruin": "ruin_mast", "fall": "over"},
	"jet": {"part": "viper", "size": 1.75, "hp": 44, "grow": 2.0, "pts": 250, "go": [0.0, 0.0, 0.0], "turn": 0.0, "kind": "site", "boom": 18.0, "title": "PARKED FIGHTER", "chain": 40.0, "ruin": "ruin_plane", "ruin_size": 0.75},
	"runway": {"part": "runway", "size": 1.0, "hp": 200, "grow": 1.0, "pts": 500, "go": [0.0, 0.0, 0.0], "turn": 0.0, "kind": "site", "boom": 24.0, "title": "RUNWAY", "gone": "CUT", "armor": 0.0, "flat": true, "ruin": "ruin_runway"},
	"tower": {"part": "tower", "size": 1.5, "hp": 260, "grow": 2.0, "pts": 700, "go": [0.0, 0.0, 0.0], "turn": 0.0, "kind": "site", "boom": 30.0, "title": "CONTROL TOWER", "armor": 0.35, "ruin": "ruin_tower"},
	"hq": {"part": "hq", "size": 1.4, "hp": 2300, "grow": 2.0, "pts": 4000, "go": [0.0, 0.0, 0.0], "turn": 0.0, "kind": "site", "boom": 70.0, "title": "HEADQUARTERS", "armor": 0.08, "ruin": "ruin_hq"},
	"barracks": {"part": "barracks", "size": 1.5, "hp": 110, "grow": 2.0, "pts": 200, "go": [0.0, 0.0, 0.0], "turn": 0.0, "kind": "site", "boom": 20.0, "title": "BARRACKS", "armor": 0.6, "ruin": "ruin_barracks"},
	"turbines": {"part": "turbines", "size": 1.4, "hp": 1500, "grow": 2.0, "pts": 2500, "go": [0.0, 0.0, 0.0], "turn": 0.0, "kind": "site", "boom": 60.0, "title": "TURBINE HALL", "armor": 0.10, "ruin": "ruin_turbines"},
	"cooler": {"part": "cooler", "size": 1.25, "hp": 620, "grow": 2.0, "pts": 900, "go": [0.0, 0.0, 0.0], "turn": 0.0, "kind": "site", "boom": 40.0, "title": "COOLING TOWER", "armor": 0.12, "ruin": "ruin_cooler"},
	"grid": {"part": "grid", "size": 1.3, "hp": 160, "grow": 2.0, "pts": 500, "go": [0.0, 0.0, 0.0], "turn": 0.0, "kind": "site", "boom": 26.0, "title": "TRANSFORMERS", "ruin": "ruin_grid"},
	"radome": {"part": "radome", "size": 1.4, "hp": 260, "grow": 2.0, "pts": 700, "go": [0.0, 0.0, 0.0], "turn": 0.0, "kind": "site", "boom": 30.0, "title": "RADAR DOME", "armor": 0.4, "ruin": "ruin_radome"},
	"rocket": {"part": "gantry", "size": 1.1, "hp": 215, "grow": 2.0, "pts": 1500, "go": [0.0, 0.0, 0.0], "turn": 0.0, "kind": "site", "boom": 60.0, "title": "ROCKET", "armor": 0.4, "ruin": "ruin_gantry"},
	"cracker": {"part": "r_column", "size": 1.0, "hp": 340, "grow": 2.0, "pts": 900, "go": [0.0, 0.0, 0.0], "turn": 0.0, "kind": "site", "boom": 60.0, "title": "CRACKING TOWERS", "armor": 0.45, "chain": 260.0, "spread": 64.0, "ruin": "ruin_r_column", "camo": 0.0},
	"sphere": {"part": "r_sphere", "size": 1.0, "hp": 260, "grow": 2.0, "pts": 700, "go": [0.0, 0.0, 0.0], "turn": 0.0, "kind": "site", "boom": 80.0, "title": "GAS SPHERES", "armor": 0.6, "chain": 420.0, "spread": 105.0, "ruin": "ruin_r_sphere", "camo": 0.0},
	"silo": {"part": "silo", "size": 1.0, "hp": 330, "grow": 2.0, "pts": 1500, "go": [0.0, 0.0, 0.0], "turn": 0.0, "kind": "site", "boom": 60.0, "title": "SILO", "armor": 0.12, "ruin": "ruin_silo", "camo": 0.0},
	"dam": {"part": "dam", "size": 1.0, "hp": 2600, "grow": 2.0, "pts": 6000, "go": [0.0, 0.0, 0.0], "turn": 0.0, "kind": "site", "boom": 90.0, "title": "DAM", "gone": "BROKEN", "armor": 0.04, "ruin": "ruin_dam", "camo": 0.0},
	"ammo": {"part": "ammo", "size": 1.3, "hp": 330, "grow": 2.0, "pts": 500, "go": [0.0, 0.0, 0.0], "turn": 0.0, "kind": "site", "boom": 56.0, "title": "MUNITIONS", "armor": 0.10, "chain": 400.0, "spread": 112.0, "ruin": "ruin_ammo"},
	"pens": {"part": "pens", "size": 1.2, "hp": 2300, "grow": 2.0, "pts": 4000, "go": [0.0, 0.0, 0.0], "turn": 0.0, "kind": "site", "boom": 80.0, "title": "SUBMARINE PENS", "armor": 0.05, "ruin": "ruin_pens", "foot": [-37.0, 30.0]},
	"crane": {"part": "crane", "size": 1.3, "hp": 100, "grow": 1.0, "pts": 300, "go": [0.0, 0.0, 0.0], "turn": 0.0, "kind": "site", "boom": 18.0, "title": "CRANE", "armor": 0.6, "ruin": "ruin_crane", "fall": "over", "foot": [-9.0, 9.0]},
	"store": {"part": "store", "size": 1.3, "hp": 260, "grow": 2.0, "pts": 400, "go": [0.0, 0.0, 0.0], "turn": 0.0, "kind": "site", "boom": 34.0, "title": "WAREHOUSE", "armor": 0.5, "ruin": "ruin_store"},
	"pump": {"part": "pump", "size": 1.3, "hp": 140, "grow": 2.0, "pts": 300, "go": [0.0, 0.0, 0.0], "turn": 0.0, "kind": "site", "boom": 28.0, "title": "PUMP HOUSE", "armor": 0.8, "chain": 120.0, "ruin": "ruin_pump"},
	"marcher": {"part": "marcher", "size": 1.0, "hp": 26, "grow": 1.4, "pts": 25, "go": [0.0, 5.2, 7.0], "turn": 1.0, "kind": "bot", "boom": 5.0, "title": "ROBOT", "camo": 0.0, "heat": 0.95, "ruin": "ruin_marcher",
		"gait": Vector4(2.5, 1.5, 1.0, 4.2), "step": 1.7},
	"crawler": {"part": "crawler", "size": 1.0, "hp": 150, "grow": 1.6, "pts": 150, "go": [0.0, 7.0, 11.0], "turn": 1.0, "kind": "bot", "boom": 14.0, "title": "CRAWLER", "camo": 0.0, "heat": 0.80, "ruin": "ruin_crawler",
		"guns": [Vector3(0, 2.7, 0.6)], "gun_size": 0.85, "sting": 0.5, "armor": 0.45},
	"strider": {"part": "strider", "size": 1.0, "hp": 900, "grow": 2.0, "pts": 800, "go": [0.0, 7.5, 9.0], "turn": 0.6, "kind": "bot", "boom": 34.0, "title": "STRIDER", "camo": 0.0, "heat": 0.78, "ruin": "ruin_strider",
		"gait": Vector4(19.0, 6.5, 2.0, 0.0), "step": 0.42, "sting": 0.6, "armor": 0.5},
	"colossus": {"part": "colossus", "size": 1.0, "hp": 9000, "grow": 0.0, "pts": 8000, "go": [0.0, 7.0, 8.0], "turn": 0.25, "kind": "bot", "boom": 80.0, "title": "COLOSSUS", "camo": 0.0, "heat": 0.72, "ruin": "ruin_colossus",
		"gait": Vector4(34.0, 13.0, 1.0, 58.0), "step": 0.20, "sting": 0.8, "armor": 0.20},      # (only what breaks concrete hurts it)
	"hive": {"part": "hive", "size": 1.0, "hp": 1700, "grow": 1.0, "pts": 1500, "go": [0.0, 0.0, 0.0], "turn": 0.0, "kind": "site", "boom": 60.0, "title": "HIVE", "camo": 0.0, "heat": 0.85, "armor": 0.30, "ruin": "ruin_hive"},
	"lorry": {"part": "lorry", "size": 1.15, "hp": 40, "grow": 2.0, "pts": 100, "go": [0.0, 15.0, 21.0], "turn": 1.0, "kind": "bot", "boom": 14.0, "title": "TRUCK", "heat": 0.60, "ruin": "ruin_truck", "chain": 70.0, "spread": 16.0},
	"tanker": {"part": "tanker", "size": 1.15, "hp": 34, "grow": 2.0, "pts": 180, "go": [0.0, 15.0, 21.0], "turn": 1.0, "kind": "bot", "boom": 30.0, "title": "FUEL TRUCK", "heat": 0.60, "ruin": "ruin_truck", "chain": 200.0, "spread": 40.0},
	"panzer": {"part": "panzer", "size": 1.25, "hp": 230, "grow": 2.0, "pts": 250, "go": [0.0, 8.0, 12.0], "turn": 0.8, "kind": "bot", "boom": 20.0, "title": "TANK", "camo": 0.8, "heat": 0.66, "ruin": "ruin_panzer", "armor": 0.32, "sting": 0.40,
		"chain": 60.0, "spread": 12.0},      # (its armor: shells and bombs, or a lot of patience)
	"gun_truck": {"part": "gun_truck", "size": 1.2, "hp": 62, "grow": 2.0, "pts": 180, "go": [0.0, 10.0, 16.0], "turn": 1.0, "kind": "bot", "boom": 14.0, "title": "GUN TRUCK", "camo": 0.8, "heat": 0.62, "ruin": "ruin_truck",
		"guns": [Vector3(0, 1.7, 1.4)], "gun_size": 0.62, "sting": 0.34, "chain": 50.0, "spread": 12.0},
	"roof_gun": {"part": "roof_gun", "size": 1.25, "hp": 44, "grow": 3.0, "pts": 150, "go": [0.0, 0.0, 0.0], "turn": 0.0, "kind": "site", "boom": 12.0, "title": "ROOF GUN", "heat": 0.62, "ruin": "ruin_roof", "sting": 0.36, "roof": true,
		"guns": [Vector3(0, 1.4, 0)], "gun_size": 0.7},
	"roof_sam": {"part": "roof_sam", "size": 1.25, "hp": 40, "grow": 3.0, "pts": 220, "go": [0.0, 0.0, 0.0], "turn": 0.0, "kind": "site", "boom": 16.0, "title": "LAUNCHER", "heat": 0.60, "ruin": "ruin_roof", "roof": true},
	"heli": {"part": "heli", "size": 1.35, "hp": 105, "grow": 3.0, "pts": 400, "go": [0.0, 46.0, 66.0], "turn": 1.0, "kind": "air", "boom": 14.0, "title": "HELICOPTER", "camo": 0.8, "heat": 0.80, "ruin": "ruin_heli", "sting": 0.38,
		"tips": Vector3(2.7, 0, 0)},
	"dock": {"part": "destroyer", "size": 1.6, "hp": 320, "grow": 4.0, "pts": 800, "go": [0.0, 0.0, 0.0], "turn": 0.0, "kind": "sea", "boom": 40.0, "title": "DESTROYER",
		"guns": [Vector3(0, 5.2, -32), Vector3(0, 8.2, 18), Vector3(0, 4.4, 28)], "gun_size": 1.3},
	"lander": {"part": "lander", "size": 1.6, "hp": 420, "grow": 3.0, "pts": 0, "go": [0.0, 25.0, 25.0], "turn": 0.05, "kind": "sea", "boom": 40.0, "camo": 0.0, "title": "OUR SHIP"},
	"lander_x": {"part": "lander_x", "size": 1.6, "hp": 270, "grow": 4.0, "pts": 700, "go": [0.0, 16.0, 16.0], "turn": 0.05, "kind": "sea", "boom": 40.0, "camo": 0.0, "title": "LANDING SHIP",
		"guns": [Vector3(-0.8, 4.6, 18.4), Vector3(-4.7, 3.9, 8.6)], "gun_size": 0.7, "sting": 0.8},
	# ---- supply runs (convoy.gd): ours and theirs, at sea and in the air
	"freighter": {"part": "freighter", "size": 1.6, "hp": 520, "grow": 3.0, "pts": 0, "go": [0.0, 15.0, 15.0], "turn": 0.05, "kind": "sea", "boom": 44.0, "camo": 0.0, "title": "SUPPLY SHIP"},
	"freighter_x": {"part": "freighter_x", "size": 1.6, "hp": 330, "grow": 4.0, "pts": 800, "go": [0.0, 15.0, 15.0], "turn": 0.05, "kind": "sea", "boom": 52.0, "camo": 0.0, "title": "SUPPLY SHIP", "chain": 160.0, "spread": 40.0,
		"guns": [Vector3(0, 10.2, -2.4)], "gun_size": 0.7, "sting": 0.8},
	"airlift": {"part": "ferry", "size": 1.5, "hp": 300, "grow": 0.0, "pts": 0, "go": [70.0, 92.0, 100.0], "turn": 0.2, "kind": "path", "boom": 28.0, "camo": 0.5,
		"tips": Vector3(18.0, 1.7, 0), "flames": [], "wide": 0.4, "title": "TRANSPORT"},
	"hauler": {"part": "ferry", "size": 1.5, "hp": 170, "grow": 2.0, "pts": 500, "go": [70.0, 92.0, 100.0], "turn": 0.2, "kind": "path", "boom": 28.0, "camo": 0.7, "tint": Vector3(0.62, 0.40, 0.38),
		"tips": Vector3(18.0, 1.7, 0), "flames": [], "wide": 0.4, "title": "TRANSPORT"},
	"cargo": {"part": "ferry", "size": 1.5, "hp": 260, "grow": 0.0, "pts": 0, "go": [66.0, 92.0, 100.0], "turn": 0.2, "kind": "path", "boom": 26.0, "camo": 0.5,
		"tips": Vector3(18.0, 1.7, 0), "flames": [], "wide": 0.4, "title": "TRANSPORT"},
	# ---- the sea fight (sea_fight.gd moves them all: mode "led"). box: what can be hit, in metres: the hull and what stands on it, not the masts
	"auk": {"part": "auk", "size": 1.0, "hp": 100000, "grow": 0.0, "pts": 0, "go": [0.0, 15.0, 18.0], "turn": 0.05, "kind": "sea", "boom": 60.0, "camo": 0.0, "title": "GREAT AUK", "box": AABB(Vector3(-17, -2, -138), Vector3(34, 26, 276))},
	"behemoth": {"part": "behemoth", "size": 1.0, "hp": 3400, "grow": 0.0, "pts": 12000, "go": [0.0, 13.0, 14.0], "turn": 0.03, "kind": "sea", "boom": 90.0, "camo": 0.0, "title": "BEHEMOTH", "box": AABB(Vector3(-21, -2, -146), Vector3(42, 30, 290))},
	"stinger": {"part": "stinger", "size": 1.3, "hp": 34, "grow": 3.0, "pts": 250, "go": [10.0, 33.0, 34.0], "turn": 0.5, "kind": "sea", "boom": 16.0, "camo": 0.0, "title": "TORPEDO BOAT"},
	"skimmer": {"part": "skimmer", "size": 1.5, "hp": 46, "grow": 4.0, "pts": 300, "go": [70.0, 94.0, 100.0], "turn": 0.4, "kind": "path", "boom": 14.0, "camo": 0.6, "tips": Vector3(9.5, 0.86, 0), "title": "TORPEDO PLANE"},
	"diver": {"part": "hornet", "size": 1.75, "hp": 58, "grow": 4.0, "pts": 300, "go": [90.0, 135.0, 190.0], "turn": 0.9, "kind": "path", "boom": 16.0, "tint": Vector3(0.75, 0.80, 0.62),
		"tips": Vector3(7.7, 0, 2.8), "flames": [Vector3(-2.5, 0.3, 8.9), Vector3(2.5, 0.3, 8.9)], "wide": 0.36, "title": "DIVE BOMBER"},
	"leviathan": {"part": "leviathan", "size": 1.0, "hp": 99999, "grow": 0.0, "pts": 0, "go": [24.0, 30.0, 32.0], "turn": 0.05, "kind": "boss", "boom": 90.0, "camo": 0.12, "title": "LEVIATHAN"},
	"boulder": {"part": "boulder", "size": 1.45, "hp": 9999, "grow": 0.5, "pts": 0, "go": [0.0, 0.0, 0.0], "turn": 0.0, "kind": "site", "boom": 14.0, "title": "BOULDER", "camo": 0.0, "heat": 0.1},      # (kit_hornbill.gd: in nobody's list, only the crane knows of it)
	"lev_engine": {"part": "lev_engine", "size": 1.0, "hp": 180, "grow": 4.0, "pts": 500, "go": [0.0, 0.0, 0.0], "turn": 0.0, "kind": "part", "boom": 30.0, "title": "ENGINE"},
	"lev_gun": {"part": "turret", "size": 2.6, "hp": 55, "grow": 4.0, "pts": 150, "go": [0.0, 0.0, 0.0], "turn": 0.0, "kind": "part", "boom": 14.0, "sting": 0.55, "title": "TURRET"},
	"lev_core": {"part": "lev_core", "size": 1.6, "hp": 360, "grow": 5.0, "pts": 3000, "go": [0.0, 0.0, 0.0], "turn": 0.0, "kind": "part", "boom": 50.0, "title": "REACTOR"},
	# ---- planes of ours that take orders (wingman.gd). bite, rounds, rest: their gun, darts: missiles, bay: a bomb, flares: how often they can throw some out
	"roc": {"part": "cuckoo_ball", "size": 1.0, "hp": 1500, "grow": 0.0, "pts": 0, "go": [30.0, 46.0, 92.0], "turn": 0.1, "kind": "path", "boom": 60.0, "title": "ROC", "box": AABB(Vector3(-11, -11, -48), Vector3(22, 23, 98))},      # (what stands for our airship while he is out: kit_roc.gd)
	"chick": {"part": "chick", "size": 1.6, "hp": 90, "grow": 3.0, "pts": 0, "go": [85.0, 200.0, 400.0], "turn": 0.50, "kind": "air", "boom": 8.0, "camo": 0.5, "tips": Vector3(2.05, 0, 1.2), "flames": [Vector3(0, 0, 2.5)], "wide": 0.13, "title": "DRONE",
		"bite": 3.0, "rounds": 6, "rest": 1.2, "flares": 4, "darts": 3, "mini": 0.55},
	"wing_merlin": {"part": "merlin", "size": 1.6, "hp": 110, "grow": 3.5, "pts": 0, "go": [95.0, 190.0, 380.0], "turn": 0.42, "kind": "air", "boom": 12.0, "tips": Vector3(6.7, -0.1, 5.7), "flames": [Vector3(-0.82, 0, 8.4), Vector3(0.82, 0, 8.4)], "wide": 0.5, "title": "MERLIN",
		"bite": 2.0, "rounds": 6, "rest": 1.5, "flares": 2, "darts": 1, "bay": true},
	"wing_swift": {"part": "swift", "size": 1.6, "hp": 85, "grow": 3.5, "pts": 0, "go": [95.0, 190.0, 370.0], "turn": 0.50, "kind": "air", "boom": 11.0, "tips": Vector3(4.9, 0.05, 3.7), "flames": [Vector3(0, 0.05, 7.1)], "wide": 0.62, "title": "SWIFT",
		"bite": 2.0, "rounds": 6, "rest": 1.3, "flares": 2, "darts": 1, "bay": true},
}

const GROUND: Array[String] = ["site", "sea", "bot"]      # what bombs are for
const BUILDINGS: Array[String] = ["shed", "tower", "barracks", "hq", "turbines", "cooler", "works", "bunker", "radome", "ammo", "pens", "store", "pump", "dam", "silo"]      # bullets chip them, and no more
const BULLET_PROOF := 0.35        # ... so much of their strength no bullet can take
const CLEAR_S := 1.4              # so long before they meet a fighter turns away from him ...
const CLEAR_M := 34.0             # ... if it would pass nearer than this

var type := ""
var tag := ""                     # which group it belongs to, for the sortie's goals
var route: Array[Vector3] = []    # robots and trucks: the corners still ahead of them
var squad := -1                   # who it marches with in Free Fire (siege.gd), which leg of the way comes next, how far beside the others
var stretch := 0
var aside := Vector3.ZERO         # ... and where it stands at a crossing
var lane := Vector3.ZERO
var pace := 0.0                   # where in the step its legs are
var halt := 0.0                   # it stands still for so long
var beam_t := 6.0
var beam_at := Vector3.ZERO
var beam_way := Vector3.ZERO
var t: Dictionary
var kind := "air"
var hp := 40.0
var full := 40.0
var side := 1                     # 1 theirs, 0 ours
var skill := 0.3
var mode := "circle"
var mode_t := 0.0
var hunt := false                 # allowed to go for the kill right now
var orbit := randf() * TAU
var jink := Vector2.ZERO
var break_dir := Vector3.UP
var burst := 0
var gap := 0.0                    # until the next round
var rest := 1.5                   # until the next burst
var rocket_t := 9.0
var tailed := 0.0                 # how long somebody has been behind us
var dying := -1.0
var gone := false
var fled := false
var goal := Vector3.ZERO          # where bombers and the ferry are going
var prey: Craft                   # who we were sent after, if not the player
var lively := false
var guns: Array[Node3D] = []
var spin_part: Node3D
var hull_part: Foe                # the boss we are bolted to
var bolt := Vector3.ZERO
var flip := false
var shut := false                 # can't be hurt yet
var smoke_t := 0.0
var box: AABB
var foot: AABB                    # the building itself, without the margin
var rooms: Rooms                  # what is left of it, room by room (null: whole, or it has none)
var cut_up: Rooms.Plan            # how it is cut into rooms: then its real shape is what gets hit, not a box round it
var dark := false                 # no electricity
var twirl := 0.0
var lead_k := 1.0                 # how well this burst is led
var corner_v := 150.0
var dizzy := 0.0                  # how long we have been going round in circles
var knows := 0.0                  # so many seconds more it knows where the player is (veil.gd)
var ducks := 0.0                  # so many seconds more its crew stays in cover: nobody shoots (kit_kite.gd)
var level := 1                    # one of our guns: how good it is (Supply.RATE and the others)


func set_up(what: String, how_good: float) -> void:
	type = what
	t = TYPES[what]
	kind = t.kind
	skill = how_good
	hp = t.hp
	full = hp
	slow = t.go[0]
	cruise = t.go[1]
	fast = t.go[2]
	speed = cruise
	if t.has("gmax"):
		set_wings({"gmax": t.gmax, "corner": t.corner, "mil": 7.5, "burn": 12.5, "ram": 0.3, "pk": 1.3, "roll": 2.4 + 1.6 * float(t.turn), "cruise": cruise, "top": fast})
		corner_v = t.corner
	yaw_rate = 1.05 * float(t.turn)
	pitch_rate = 1.05 * float(t.turn)
	var m := dress(t.part, t.size, t.get("camo", 1.0))
	if t.has("tint"):
		mats[0].set_shader_parameter("tint", t.tint)
	mats[0].set_shader_parameter("heat", t.get("heat", 0.34 if kind == "site" else 0.55))
	if t.has("gait"):
		for w: ShaderMaterial in [mats[0], mats[0].next_pass]:
			w.set_shader_parameter("gait", t.gait)
	pace = randf() * TAU
	box = m.mesh.get_aabb()
	foot = AABB(box.position * float(t.size), box.size * float(t.size))
	if t.has("foot"):                                 # what sticks out over the water does not count
		foot.position.x = float(t.foot[0]) * float(t.size)
		foot.size.x = float(t.foot[1] - t.foot[0]) * float(t.size)
	box = foot.grow(t.grow)
	if t.has("box"):
		foot = t.box
		box = t.box
	if kind == "site":
		cut_up = Rooms.plan(t.part)
	if t.has("tips"):
		var w: Vector3 = t.tips
		tips = [Vector3(-w.x, w.y, w.z), w]
	light_up(t.get("flames", []), t.get("wide", 0.5), t.get("hot", Vector3(1.0, 0.45, 0.12)))
	rocket_t = randf_range(6.0, 11.0) - skill * 3.0
	for g: Vector3 in t.get("guns", []):
		var n := wear(t.get("gun_part", "turret"), g, float(t.gun_size))
		guns.append(n)
	if what == "sam":
		spin_part = wear("launcher", Vector3(0, 1.2, 0), 1.5)
		box.size.y += 20.0
	elif what == "roof_sam":
		spin_part = wear("launcher", Vector3(0, 1.0, 0), 0.5)
		box.size.y += 5.0
	elif what in ["panzer", "guard"]:
		spin_part = wear("panzer_turret", Vector3(0, 1.80, 0.3), 1.0, 0.8)
	elif what == "heli":
		spin_part = wear("heli_rotor", Vector3(0, 2.32, -0.2), 1.0, 0.0)
		(spin_part.get("material_override") as ShaderMaterial).next_pass = null      # (a dark edge round its disc would fill it)
	elif what == "mast":
		spin_part = wear("dish", Vector3(0, 17.5, 0), 1.25)
		box.size.y += 14.0
	elif what == "lev_gun":
		guns.append(body)
	elif what == "rocket":
		spin_part = wear("big_rocket", Vector3.ZERO, 1.0, 0.0)
		box.size.y = 46.0
	elif what == "silo":
		spin_part = wear("silo_rocket", Vector3.ZERO, 1.0, 0.0)
		box.size.y = 16.0
	elif what == "jet":
		_legs()
	elif what == "skimmer":
		(wear("skimmer_prop", Vector3.ZERO, 1.0, 0.0).get("material_override") as ShaderMaterial).next_pass = null


## Three thin legs with wheels, for standing on.
func _legs() -> void:
	for at: Vector3 in [Vector3(0, -0.4, -4.6), Vector3(-1.5, -0.4, 1.6), Vector3(1.5, -0.4, 1.6)]:
		var l := wear("leg_nose" if at.x == 0.0 else "leg_main", at, 1.0, 0.0)
		l.scale.y = 0.62
		l.add_to_group("wheels")


## A fighter at the end of its own runway, about to take off.
func start_roll() -> void:
	_legs()
	mode = "takeoff"
	mode_t = 0.0
	speed = 0.0
	vel = Vector3.ZERO


func _take_off(dt: float) -> void:
	mode_t += dt
	speed += 17.0 * dt
	boost = true
	thrust = 1.0
	var flat := Vector3(ahead().x, 0, ahead().z).normalized()
	var up := smoothstep(76.0, 104.0, speed) * 0.26
	frame = Basis.looking_at((flat + Vector3.UP * up).normalized(), Vector3.UP)
	att = frame * Basis(Vector3.RIGHT, 0.10 * smoothstep(62.0, 80.0, speed))
	vel = ahead() * speed
	position += vel * dt
	bank = 0.0
	if speed > 120.0:
		mode = "circle"
		for l in body.get_children():
			if l.is_in_group("wheels"):
				mats.erase((l as MeshInstance3D).material_override)
				l.queue_free()


## The player's old jet, falling: his own model, not Bishop's.
func redress(p: Dictionary) -> void:
	body.queue_free()
	mats.clear()
	flames.clear()
	dress(p.id, p.size)
	light_up(p.flames, p.wide)


func alive() -> bool:
	return dying < 0.0 and not gone and not fled


## Is it what the sortie is about? (Its type, or the group it came with.)
func meant(what: String) -> bool:
	return what != "" and (type == what or tag == what)


func big() -> bool:
	return kind in ["path", "sea", "site", "part", "boss"] or type in ["strider", "colossus"]


## Where a line from a to b touches us, or null.
func struck(a: Vector3, b: Vector3) -> Variant:
	var inv := body.global_transform.orthonormalized().affine_inverse()
	var la := inv * a
	var lb := inv * b
	if kind == "boss":                                # a long egg, not its box
		for i in 4:
			var p := la.lerp(lb, i / 3.0)
			var k := 1.0 - pow(p.z / 126.0, 2.0)
			if k > 0.0 and Vector2(p.x / 28.0, p.y / 27.0).length_squared() < sqrt(k):
				return a.lerp(b, i / 3.0)
		return null
	if cut_up:
		var u := Rooms.meets(cut_up, rooms.r if rooms else cut_up.start, la / float(t.size), lb / float(t.size))
		return null if u < 0.0 else a.lerp(b, u)
	var hit: Variant = box.intersects_segment(la, lb)
	if hit == null and box.has_point(la):
		return a
	return null if hit == null else body.global_transform.orthonormalized() * (hit as Vector3)


## How far a place on the ground is from our walls: 0 = it is on us.
func gap_to(at: Vector3) -> float:
	var q := body.global_transform.orthonormalized().affine_inverse() * at - foot.get_center()
	return Vector2(maxf(absf(q.x) - foot.size.x * 0.5, 0.0), maxf(absf(q.z) - foot.size.z * 0.5, 0.0)).length()


func think(g: Game, dt: float) -> void:
	knows = maxf(knows - dt, 0.0)
	ducks = maxf(ducks - dt, 0.0)
	if mode == "led":                                 # somebody else moves it (sea_fight.gd, rival.gd, flagship.gd)
		if side == 1 and g.flying() and not g.ship.aboard():      # (their light guns, when the jump jet comes near)
			if type == "behemoth":
				_gunner(g, dt, 1900.0, 9, 0.09, 0.9, 480.0)
			elif type in ["destroyer", "cruiser"]:
				_gunner(g, dt, 1500.0, 5, 0.13, 1.6, 430.0)
		if kind == "path" and hp < full * 0.6 and fmod(twirl + g.fx.now, 0.08) < dt:
			g.fx.puff(position, vel * 0.2 + Fx.anywhere() * 3.0, 2.0, 6.0, 1.3, Color(0.24, 0.23, 0.26), 0, 5.0, 1.2)
		return
	if mode == "takeoff":
		_take_off(dt)
		return
	match kind:
		"air":
			if type == "heli":
				_hover(g, dt)
			else:
				_fighter(g, dt)
		"drone": _drone(g, dt)
		"path": _path(g, dt)
		"sea": _sea(g, dt)
		"site": _site(g, dt)
		"boss": _boss(g, dt)
		"part": _part(g, dt)
		"bot": g.machines.think(self, dt)
	if hp < full * 0.5 and kind != "part" and type != "marcher":
		smoke_t -= dt
		if smoke_t <= 0.0:
			smoke_t = 0.05 if not big() else 0.11
			var s := 2.0 if not big() else 7.0
			g.fx.puff(position + Vector3.UP * (12.0 if kind == "sea" else 0.0), vel * 0.2 + Fx.anywhere() * 3.0, s, s * 2.6, 1.3, Color(0.24, 0.23, 0.26), 0, 5.0, 1.2)


func _drone(g: Game, dt: float) -> void:
	mode_t -= dt
	if mode_t < 0.0:
		mode_t = randf_range(1.2, 2.6)
		jink = Vector2(randf_range(-1, 1), randf_range(-0.3, 0.3)) if lively else Vector2(0.12, 0.0)
	want = jink
	var flat := ahead().y
	want.y -= flat * 1.5
	_mind_the_ground(g)
	glide(dt)


func _mind_the_ground(g: Game) -> bool:
	var low := World.floor_y(position.x, position.z)
	var soon := position + vel * 1.5
	var top := low
	for i in range(1, 6):
		var q := position + vel * i * 0.8
		top = maxf(top, World.floor_y(q.x, q.z))
	var danger := top + 90.0 - minf(position.y, soon.y)
	if danger > 0.0:
		var f := Vector3(ahead().x, 0, ahead().z).normalized() + Vector3.UP * clampf(0.30 + danger / 130.0, 0.30, 2.0)
		var keep := want.x
		aim_at(f, 3.2)
		want.x = lerpf(want.x, keep, 0.4)
		return true
	if position.y > g.roof:
		want.y = minf(want.y, -0.4 - ahead().y)
	return false


func _fighter(g: Game, dt: float) -> void:
	mode_t -= dt
	rest -= dt
	rocket_t -= dt
	if side == 1 and tag == "hunter" and g.beach.on == "landing":      # sent after our ships: whichever is still on its way
		if not is_instance_valid(prey) or not (prey as Foe).alive() or (prey as Foe).mode in ["ashore", "parked", "gone"]:
			prey = g.beach.any_of_ours(true)
	elif side == 1 and tag == "raider" and g.beach.on == "invasion":      # after our guns
		if not is_instance_valid(prey) or not (prey as Foe).alive():
			prey = g.beach.any_post()
			if prey == null:
				tag = ""
	var who: Craft = prey if is_instance_valid(prey) and (not hunt or type == "bishop" or prey is Wingman and prey.position.distance_to(position) < Wingman.FACES) else (g.player as Craft)
	if side == 0:
		who = g.mark_for(self)
	if fled:
		want = Vector2(0, clampf(0.25 - ahead().y, -0.4, 0.6))
		push = 1.0
		burn = 40.0
		fly(dt)
		return
	if who == null or (who == g.player and (not g.flying() or (side == 1 and not g.veil.sees(self)))):
		who = null
	var tail: Craft = g.player if side == 1 else null
	if tail and g.flying():
		var away := position - tail.position
		if away.length() < 750.0 and tail.ahead().dot(away.normalized()) > 0.965:
			tailed += dt
		else:
			tailed = maxf(tailed - dt * 0.7, 0.0)
	if tailed > lerpf(2.4, 0.7, skill) and mode != "dodge":
		mode = "dodge"
		mode_t = randf_range(1.4, 2.6)
		tailed = 0.0
		jink = Vector2([-1.0, 1.0].pick_random(), randf_range(-0.7, 0.9))
		if randf() < skill * 0.8:
			roll_over(jink.x)
	boost = false
	brake = false
	effort = lerpf(0.62, 1.0, skill)
	if side == 1 and g.flying():
		_not_into(g.player)
	match mode:
		"dodge":
			want = jink
			boost = skill > 0.4
			if mode_t < 0.0:
				mode = "circle"
		"rest":                                       # nobody turns for ever: straight on for a moment, and that is the chance
			want = Vector2(0.16 * sin(mode_t * 2.0 + orbit), clampf(-ahead().y * 1.2, -0.4, 0.4))
			effort = 0.5
			boost = true
			if mode_t < 0.0:
				mode = "circle"
		"break":
			aim_at(break_dir, 2.0)
			boost = true
			if mode_t < 0.0:
				mode = "circle"
		_:
			if who == null:
				orbit += dt * 0.25
				var c := g.middle + Vector3(cos(orbit), 0, sin(orbit)) * 1000.0
				c.y = maxf(position.y - 40.0, 420.0)
				effort = 0.4
				aim_at(c - position, 1.4)
			else:
				_chase(g, dt, who)
	_mind_the_ground(g)
	if g.gap_to_friend(self) < 40.0:
		want.y = clampf(want.y + 0.6, -1, 1)
	push = 1.0 if boost else 0.0
	if type == "bishop":
		_pulls_out()
	fly(dt)
	if type == "bishop" and position.y < _shelf():    # (the last few metres: nothing gets him down there)
		position.y = _shelf()
		vel = Vector3(vel.x, maxf(vel.y, speed * 0.06), vel.z).normalized() * speed
		face(vel.normalized())


## On its way right into him: off to the side, while there is time. Whoever stands in the air can't get out of the way, and one attack in forty ended with both of them gone (look_ram.tscn).
func _not_into(who: Craft) -> void:
	var to := who.position - position
	var by := vel - who.vel
	var soon := to.dot(by) / maxf(by.length_squared(), 1.0)
	if soon < 0.0 or soon > CLEAR_S or ahead().dot(to) < 0.0:      # (whoever flies into it from behind has done that himself)
		return
	var off := to - by * soon                         # where he will be, seen from it, when they are nearest
	if off.length() > CLEAR_M:
		return
	mode = "break"
	mode_t = maxf(mode_t, 1.2)
	burst = 0
	break_dir = (ahead() + (att.y - off / CLEAR_M * 1.5).normalized() * 1.3).normalized()      # (the way its wings pull already, and away from him)
	effort = 1.0


## Bishop never crashes: so he breaks off every dive while there is room to pull out, or one would see him fly through the water and come out again.
func _pulls_out() -> void:
	var down := clampf(-vel.y / maxf(speed, 1.0), 0.0, 1.0)
	var needs := speed * speed / (G * gmax * 0.42) * (1.0 - sqrt(1.0 - down * down)) + speed * down * 0.5 + 45.0
	var low := 0.0
	for i in 7:
		var q := position + vel * i * 0.45
		low = maxf(low, World.floor_y(q.x, q.z))
	if position.y - low < needs:
		aim_at(Vector3(ahead().x, 0, ahead().z).normalized() + Vector3.UP * 0.9, 3.6)
		push = 1.0


func _shelf() -> float:
	return World.floor_y(position.x, position.z) + 12.0


func _chase(g: Game, dt: float, who: Craft) -> void:
	var to := who.position - position
	var dist := to.length()
	if not hunt and who == g.player:                  # wait for a turn: circle wide, look dangerous
		orbit += dt * 0.26
		var c := who.position + who.vel * 1.4 + Vector3(cos(orbit) * 800.0, 60.0 + 90.0 * sin(orbit * 1.7), sin(orbit) * 800.0)
		c.y -= maxf(c.y - 900.0, 0.0) * 0.25              # fights drift down, not up
		effort = 0.42
		aim_at(c - position, 1.8)
		boost = position.distance_to(c) > 900.0
		return
	var lead := to + (who.vel - vel * 0.15) * (dist / 640.0)
	aim_at(lead, 2.8)
	var nose := ahead().dot(lead.normalized())
	dizzy = dizzy + dt if nose < 0.5 else maxf(dizzy - dt * 2.0, 0.0)
	if dizzy > 5.0 + 4.0 * skill:
		dizzy = 0.0
		mode = "rest"
		mode_t = randf_range(3.2, 5.0) - 1.4 * skill
		return
	var closing := (vel - who.vel).dot(to / maxf(dist, 1.0))
	boost = (dist > 1000.0 and nose > 0.6) or speed < corner_v * 0.9
	brake = dist < 420.0 and nose > 0.7 and closing > 40.0
	if dist < 120.0 or (dist < 430.0 and to.normalized().dot(who.ahead()) < -0.6) or dist < closing * 0.8:
		mode = "break"
		mode_t = randf_range(1.6, 2.6)
		break_dir = (ahead() + frame.x * [-1.2, 1.2].pick_random() + Vector3.UP * (randf_range(0.1, 0.8) if position.y < 900.0 else randf_range(-0.8, 0.2))).normalized()
		return
	if burst > 0:
		gap -= dt
		if gap <= 0.0:
			gap = 0.10
			burst -= 1
			g.foe_shoots(self, position + ahead() * 14.0, (lead.normalized() if nose > 0.97 else ahead()), 560.0 + speed * 0.4)
	elif rest <= 0.0 and nose > 0.982 and dist < 820.0:
		burst = 3 + int(skill * 4.0)
		gap = 0.0
		rest = randf_range(1.3, 2.5) - skill * 0.7
	if t.has("rockets") and rocket_t <= 0.0 and nose > 0.88 and dist > 380.0 and dist < 1500.0:
		if who == g.player and g.rockets_at_me() < (2 if type == "vulture" else 1):
			rocket_t = randf_range(10.0, 15.0) - skill * 4.0
			g.foe_rocket(self, who)
		elif who != g.player:
			rocket_t = 9.0
			g.foe_rocket(self, who)


## The helicopter: low over the roofs, sideways round us, with a gun under its chin and now and then a missile.
func _hover(g: Game, dt: float) -> void:
	twirl += dt
	spin_part.rotation.y = fmod(twirl * 33.0, TAU)
	mode_t -= dt
	rocket_t -= dt
	var me := g.player.position
	var to := me - position
	var c := g.siege.mid if g.siege.on else g.middle
	var sees := g.flying() and to.length() < 2400.0 and g.veil.sees(self, 2400.0)
	if mode_t <= 0.0:
		mode_t = randf_range(3.5, 7.5)
		orbit += randf_range(0.5, 1.5) * [-1.0, 1.0].pick_random()
		flip = randf() < 0.4                          # closer, or back again
	var at := c + Vector3(cos(orbit), 0, sin(orbit)) * (280.0 if flip else 620.0)
	if sees:                                          # it keeps us in front of its nose, not too near
		at = at.lerp(Vector3(me.x, 0, me.z) + Vector3(cos(orbit), 0, sin(orbit)) * 700.0, 0.35)
	var low := 0.0
	for i in 5:
		var q := position + vel * i * 0.8
		low = maxf(low, g.solid(q.x, q.z))
	at.y = maxf(low + 34.0, minf(low + (60.0 if flip else 130.0) + maxf(me.y - low, 0.0) * 0.22, 700.0))
	vel = vel.move_toward((at - position).limit_length(fast if (at - position).length() > 300.0 else cruise), 17.0 * dt)
	position += vel * dt
	position.y = maxf(position.y, low + 14.0)
	speed = vel.length()
	var flat := Vector3(to.x, 0, to.z) if sees and to.length() < 1500.0 else Vector3(vel.x, 0, vel.z)
	if flat.length() > 1.0:
		var now := Vector3(-frame.z.x, 0, -frame.z.z).normalized()
		var on := flat.normalized()
		now = now.slerp(on, 1.0 - exp(-1.8 * dt)).normalized() if now.dot(on) > -0.98 else now.rotated(Vector3.UP, 0.1)
		frame = Basis.looking_at(now, Vector3.UP)
	var l := frame.inverse() * vel
	att = frame * Basis(Vector3.RIGHT, clampf(l.z * 0.0052, -0.34, 0.30)) * Basis(Vector3.BACK, clampf(-l.x * 0.0060, -0.36, 0.36))
	bank = 0.0
	if not sees:
		return
	var nose := (-frame.z).angle_to(Vector3(to.x, 0, to.z))
	if nose < 0.9:
		_gunner(g, dt, 1250.0, 6, 0.085, 2.7, 620.0)
	if rocket_t <= 0.0 and nose < 0.5 and to.length() > 420.0 and to.length() < 1900.0 and g.rockets_at_me() < 2:
		rocket_t = randf_range(15.0, 24.0) - skill * 5.0
		g.foe_rocket(self, g.player, position + att * Vector3([-1.9, 1.9].pick_random(), -1.0, -4.0), (to.normalized() + Vector3.UP * 0.12).normalized())


func _path(g: Game, dt: float) -> void:
	if type == "cargo":                               # ours, on its way to a new airfield
		if mode == "cargo":
			g.beach.bring_in(self, dt)
		elif fled:
			position += vel * dt
		return
	var to := goal - position
	if type in ["airlift", "hauler"]:                 # a supply run: straight there (convoy.gd says when it has arrived)
		to.y = clampf(to.y, -40.0, 40.0)
		aim_at(to, 0.9)
		want *= 0.5
		glide(dt)
		return
	to.y = clampf(to.y, -80.0, 80.0)
	aim_at(to, 1.2)
	want *= 0.7
	glide(dt)
	if Vector2(to.x, to.z).length() < 130.0 and type == "bomber":
		g.bombs_away(self)
	if type == "bomber" and side == 1:
		_gunner(g, dt, 780.0, 3, 0.16, 1.5, 480.0)


## Everything on the ground stands on the ground, however uneven.
func settle() -> void:
	position.y = World.floor_y(position.x, position.z) + stands_at() if kind != "sea" else 0.0


## So high its middle is over the ground when it stands there.
func stands_at() -> float:
	return float({"parked": 3.7, "jet": 3.5, "runway": 0.4}.get(type, 0.2))


func _gunner(g: Game, dt: float, reach: float, rounds: int, every: float, pause: float, muzzle_v: float, who: Craft = null) -> void:
	## A crew with a gun that swings: bombers, boats, the boss's turrets. who: at whom, if not at the player.
	rest -= dt
	if ducks > 0.0:
		_in_cover(dt)
		return
	if who == null and side == 1:
		who = g.kit.bait(self)
	if who == null:
		who = g.player
		if not g.flying() or not g.veil.sees(self, reach * 1.25):
			return
	var from := body.global_position + Vector3.UP * (box.size.y * 0.3 if kind != "part" else 0.0)
	var to := who.position - from
	if who != g.player and (who as Foe).kind == "sea":
		to.y += 7.0
	var dist := to.length()
	var lead := to + who.vel * (dist / muzzle_v) * lead_k
	for n in guns:
		var aim := Basis.looking_at(lead.normalized(), Vector3.UP if absf(lead.normalized().y) < 0.97 else Vector3.BACK)
		var s := n.scale.x
		n.global_basis = Basis(n.global_basis.orthonormalized().slerp(aim, 1.0 - exp(-4.0 * dt))).scaled_local(Vector3.ONE * s * (1.0 if n == body else float(t.size)))
	if burst > 0:
		gap -= dt
		if gap <= 0.0:
			gap = every
			burst -= 1
			var muzzle := from
			if not guns.is_empty():
				var n: Node3D = guns.pick_random()
				muzzle = n.global_position + lead.normalized() * 12.0
			g.foe_shoots(self, muzzle, lead.normalized(), muzzle_v, true)
	elif rest <= 0.0 and dist < reach:
		var sees := true
		if kind == "part":                            # the hull is in the way
			sees = to.normalized().dot(hull_part.body.global_basis.orthonormalized() * (Vector3(bolt.x, bolt.y, 0).normalized())) > 0.2
		if sees:
			burst = rounds
			lead_k = randf_range(0.50 + skill * 0.35, 1.12)
			gap = 0.0
			rest = pause * randf_range(0.8, 1.5) * (1.35 - skill * 0.6)


## Nobody stands at these guns for a moment: the barrels sink, and when the crew is back it has to find its target again.
func _in_cover(dt: float) -> void:
	burst = 0
	rest = maxf(rest, 0.5)
	for n in guns:
		var way := -n.global_basis.z.normalized()
		var s := n.scale.x
		var low := Basis.looking_at(Vector3(way.x, -0.35 * Vector2(way.x, way.z).length() - 0.01, way.z).normalized(), Vector3.UP if absf(way.y) < 0.97 else Vector3.BACK)
		n.global_basis = Basis(n.global_basis.orthonormalized().slerp(low, 1.0 - exp(-3.0 * dt))).scaled_local(Vector3.ONE * s * (1.0 if n == body else float(t.size)))


## A ship with somewhere to go. "sail": to its goal, and there it stays ("ashore"). "stalk": after one of our landing ships.
func _sail(g: Game, dt: float) -> void:
	twirl += dt
	if mode == "stalk" and not fled:
		if not is_instance_valid(prey) or not (prey as Foe).alive() or (prey as Foe).mode == "ashore":
			prey = g.beach.any_of_ours()
		if prey:
			var side := (position - prey.position).normalized().rotated(Vector3.UP, 0.5)
			goal = prey.position + side * 300.0
	var to := goal - position
	to.y = 0.0
	var dist := to.length()
	var go := 0.0 if mode == "ashore" else cruise * clampf(dist / 60.0, 0.35, 1.0) * (1.9 if mode == "stalk" else 1.0)
	var f := Vector3(ahead().x, 0, ahead().z).normalized()
	if dist > 1.0 and go > 0.0:
		var on := to / dist
		if mode == "sail" and side == 1 and dist > 350.0 and g.beach.post.gun:      # under the big guns nobody sails straight on
			on = on.rotated(Vector3.UP, 0.36 * sin(twirl * 0.27 + pace))
		for i in 3:                                   # not onto the land
			var q := position + on * (90.0 + 70.0 * i)
			if mode == "stalk" and World.land(q.x, q.z) > -9.0:
				on = on.rotated(Vector3.UP, 0.7)
		f = f.rotated(Vector3.UP, f.signed_angle_to(on, Vector3.UP) * (1.0 - exp(-0.5 * dt))).normalized()
	speed = move_toward(speed, go, 5.0 * dt)
	frame = Basis.looking_at(f, Vector3.UP)
	vel = f * speed
	position += vel * dt
	position.y = sin(twirl * 0.9) * 0.5 if mode != "ashore" else 0.5
	bank = sin(twirl * 0.7) * 0.02 if mode != "ashore" else 0.0
	att = frame * Basis(Vector3.BACK, bank)
	if mode == "sail" and dist < 12.0:
		mode = "ashore"
		speed = 0.0
		vel = Vector3.ZERO


func _sea(g: Game, dt: float) -> void:
	if mode == "deep":                                # a submarine: subs.gd moves it
		if position.y > -5.0:
			_wake(g, dt)
		return
	if mode in ["sail", "ashore", "stalk"]:
		_sail(g, dt)
		if side == 1 and not fled:
			var near: Craft = prey if mode == "stalk" and is_instance_valid(prey) and prey.position.distance_to(position) < 900.0 else null
			_gunner(g, dt, 1000.0, 3, 0.14, 1.7, 430.0, near)
		elif side == 0 and type == "destroyer":       # ours, beside the landing ships
			mode_t -= dt
			if mode_t <= 0.0 or not is_instance_valid(prey) or not (prey as Foe).alive():
				mode_t = 0.8
				prey = null
				var far := 1700.0
				for f in g.foes:
					if f.side == 1 and f.alive() and f.kind in ["air", "path", "sea"] and f.position.distance_to(position) < far:
						far = f.position.distance_to(position)
						prey = f
			if prey:
				_gunner(g, dt, 1700.0, 6, 0.12, 1.4, 620.0, prey)
		_wake(g, dt)
		return
	var f := ahead()
	f.y = 0.0
	f = f.normalized()
	var look := position + f * box.size.z * 1.2
	var turn := 0.15 * sin(twirl * 0.2)
	if World.land(look.x, look.z) > -12.0 and cruise > 0.0:
		turn = 1.0
	twirl += dt
	frame = Basis(Vector3.UP, turn * float(t.turn) * 3.0 * dt) * Basis.looking_at(f, Vector3.UP)
	vel = -frame.z * cruise
	position += vel * dt
	position.y = sin(twirl * 0.9) * 0.6
	bank = sin(twirl * 0.7) * 0.025
	att = frame * Basis(Vector3.BACK, bank)
	var n := guns.size()
	_gunner(g, dt, 900.0 + 180.0 * n, 2 + n, 0.13, 2.1 - n * 0.2, 430.0)
	_wake(g, dt)


func _wake(g: Game, dt: float) -> void:
	smoke_t -= dt * 0.5
	if fmod(twirl, 0.22) < dt and vel.length() > 2.0:
		var back := position + frame.z * box.size.z * 0.46
		back.y = 1.0
		g.fx.puff(back, frame.x * randf_range(-3, 3), box.size.x * 0.25, box.size.x * 0.6, 1.8, Color(0.92, 0.97, 1.0), 4, 0.0, 0.8)


func _site(g: Game, dt: float) -> void:
	vel = Vector3.ZERO
	twirl += dt
	if type == "mast":
		spin_part.rotation.y = twirl * 1.4
		return
	if side == 0:
		_ours(g, dt)
		return
	if type in ["flak", "roof_gun"]:
		_gunner(g, dt, 1400.0, 5, 0.11, 2.2 if not dark else 5.0, 620.0)
		return
	if type in ["cooler", "turbines", "works", "rocket", "silo"]:
		_steam(g)
		return
	if not type in ["sam", "roof_sam"] or dark:
		return
	var who := g.kit.bait(self)
	if who == null:
		who = g.player
		if not g.flying() or g.hidden() or not g.veil.sees(self, 2600.0):
			return
	var to := who.position - position
	var yaw := atan2(-to.x, -to.z)
	spin_part.rotation.y = lerp_angle(spin_part.rotation.y, yaw - body.rotation.y, 1.0 - exp(-2.5 * dt))
	rocket_t -= dt * (1.0 if g.count("mast") + g.count("radome") > 0 else (0.7 if type == "roof_sam" else 0.45))
	if rocket_t <= 0.0 and to.length() < 2100.0 and to.length() > 260.0 and g.rockets_at_me() < 2:
		rocket_t = randf_range(14.0, 21.0) - skill * 3.0
		g.foe_rocket(self, who, position + Vector3.UP * (20.0 if type == "sam" else 8.0), (Vector3(to.x, 0, to.z).normalized() + Vector3.UP * 0.8).normalized())


## One of our guns that has been made better: it takes more, and there is more round it.
func improve(to: int) -> void:
	level = clampi(to, 1, Supply.BEST)
	hp = float(t.hp) * Supply.TOUGH[level]
	full = hp
	for n in range(2, level + 1):
		wear("ring_%d" % n, Vector3.ZERO, 1.0 if type == "flak" else 1.25, 0.0)


## Something of ours on the ground: it looks for one of theirs that it can reach and see.
const OUR_GUNS := {"flak": [1700.0, ["air", "path", "sea", "drone"]], "coast": [3000.0, ["sea"]], "sam": [2400.0, ["air", "path"]], "guard": [950.0, ["sea"]]}


func _ours(g: Game, dt: float) -> void:
	if type == "gen" and not dark and fmod(twirl, 0.5) < dt:
		g.fx.puff(position + body.global_basis.orthonormalized() * Vector3([-6.8, 3.1].pick_random(), 13.0, 1.3), Vector3(2.0, 6.0, 3.0), 1.2, 5.0, 2.6, Color(0.26, 0.25, 0.26), 0, 2.0, 0.4)
	if not OUR_GUNS.has(type) or dark or g.beach.post.gun == self or g.state in ["won", "lost"]:
		return
	mode_t -= dt
	if mode_t <= 0.0 or not is_instance_valid(prey) or not (prey as Foe).alive() or (prey as Foe).side == 0:
		mode_t = 0.8
		prey = null
		var far: float = OUR_GUNS[type][0] * g.veil.crews()      # (in the dark and in fog only with a radar)
		for f in g.foes:
			if f.side == 1 and f.alive() and not f.fled and f.kind in OUR_GUNS[type][1] and f.position.distance_to(position) < far:
				if type == "coast" and not g.beach.in_sight(self, f):
					continue
				far = f.position.distance_to(position)
				prey = f
	if prey == null:
		return
	if type == "flak":
		_gunner(g, dt, 1700.0, 6 + level * 2 - 2, 0.11, 1.5 / Supply.RATE[level], 620.0, prey)
		return
	var it := prey as Foe
	var to := it.position - position
	rocket_t -= dt
	if type == "sam":
		spin_part.rotation.y = lerp_angle(spin_part.rotation.y, atan2(-to.x, -to.z) - body.rotation.y, 1.0 - exp(-2.5 * dt))
		if rocket_t <= 0.0 and to.length() > 260.0 and g.beach.eyes():
			rocket_t = randf_range(10.0, 15.0) / Supply.RATE[level]
			g.beach.post.launch(self, it)
		return
	if type == "guard":                               # a tank at the beach
		spin_part.rotation.y = lerp_angle(spin_part.rotation.y, atan2(-to.x, -to.z) - body.rotation.y, 1.0 - exp(-2.0 * dt))
		if rocket_t <= 0.0:
			rocket_t = randf_range(5.0, 7.0)
			var at := it.position + it.vel * (to.length() / Post.FAST) + Vector3(randf_range(-20, 20), 5.0, randf_range(-20, 20))
			var out := position + Vector3.UP * 3.5 + to.normalized() * 10.0
			g.beach.post.fire(out, Post.shot_at(out, at) * Post.FAST, 30.0, false)
		return
	var way := Post.shot_at(Post.muzzle(self, to.normalized()), Post.lead(position, it))
	for n in guns:
		var s := n.scale.x
		n.global_basis = Basis(n.global_basis.orthonormalized().slerp(Basis.looking_at(way, Vector3.UP), 1.0 - exp(-2.0 * dt))).scaled_local(Vector3.ONE * s * float(t.size))
	if rocket_t <= 0.0 and -guns[0].global_basis.z.normalized().dot(way) > 0.995:
		rocket_t = Post.CREW_S * randf_range(0.85, 1.2) / Supply.RATE[level]
		var miss := (9.0 + to.length() * 0.013) * Supply.AIM[level]      # they aim well, not perfectly
		var at := Post.lead(position, it) + Vector3(randfn(0.0, miss), 0, randfn(0.0, miss))
		var from := Post.muzzle(self, way)
		g.beach.post.fire(from, Post.shot_at(from, at) * Post.FAST, Post.THEIRS, false)


## Busy places: steam over the cooling towers, smoke from the chimneys, cold vapour round a rocket.
func _steam(g: Game) -> void:
	if twirl < rest or dark or position.distance_squared_to(g.cam.position) > 2.5e7:
		return
	var b := body.global_basis.orthonormalized()
	var wind := Vector3(3.0, 0, 5.0)
	match type:
		"cooler":
			rest = twirl + 0.55
			g.fx.puff(position + Vector3(randf_range(-8, 8), 58, randf_range(-8, 8)), Vector3.UP * 7.0 + wind, 15.0, randf_range(34, 48), 6.5, Color(0.97, 0.98, 1.0), 0, 3.0, 0.3)
		"turbines":
			rest = twirl + 0.42
			g.fx.puff(position + b * Vector3([-33.6, 0.0, 33.6].pick_random(), 74, -29.4), Vector3.UP * 8.0 + wind * 1.4, 4.0, randf_range(15, 22), 5.0, Color(0.30, 0.29, 0.31), 0, 3.0, 0.35)
		"works":
			rest = twirl + 0.42
			g.fx.puff(position + b * ([Vector3(17, 35, 26), Vector3(24, 35, 26), Vector3(17, 35, 34)].pick_random() as Vector3) * 1.6, Vector3.UP * 8.0 + wind * 1.4, 4.0, randf_range(15, 22), 5.0, Color(0.26, 0.24, 0.25), 0, 3.0, 0.35)
		"rocket", "silo":
			rest = twirl + 0.30
			g.fx.puff(position + Vector3(randf_range(-3, 3), 4, randf_range(-3, 3)), Vector3(randf_range(-6, 6), 1, randf_range(-6, 6)), 3.0, randf_range(8, 13), 2.2, Color(0.96, 0.98, 1.0), 0, 0.5, 0.8)


func _boss(g: Game, dt: float) -> void:
	twirl += dt
	var engines := g.count("lev_engine")
	cruise = 12.0 + engines * 5.0
	var to := goal - position
	to.y = 0.0
	if to.length() < 1900.0:                          # circle Haven at a distance: there is always time to finish it
		to = to.rotated(Vector3.UP, 1.45)
	var f := ahead().slerp(to.normalized(), minf(1.0, 0.05 * dt)).normalized()
	f.y = 0.0
	frame = Basis.looking_at(f.normalized(), Vector3.UP)
	speed = lerpf(speed, cruise, 0.3 * dt)
	vel = -frame.z * speed
	position += vel * dt
	bank = sin(twirl * 0.25) * 0.02 + (4 - engines) * 0.012
	att = frame * Basis(Vector3.BACK, bank)
	if engines < 4 and fmod(twirl, 0.16) < dt:
		var at := body.global_transform * Vector3([-47.0, 47.0].pick_random(), 0, [-36.0, 34.0].pick_random())
		g.fx.puff(at, Vector3.UP * 6.0, 8.0, 22.0, 2.4, Color(0.2, 0.19, 0.22), 0, 9.0, 1.0)


func _part(g: Game, dt: float) -> void:
	var home := hull_part.body.global_transform
	position = home * bolt
	vel = hull_part.vel
	if type == "lev_gun":
		_gunner(g, dt, 760.0, 3, 0.15, 4.4, 430.0)
	else:
		frame = hull_part.frame * (Basis(Vector3.BACK, PI) if flip else Basis.IDENTITY)
		bank = hull_part.bank
		att = frame * Basis(Vector3.BACK, bank)


func show_foe(dt: float, now: float) -> void:
	if kind == "bot":
		blink = maxf(blink - dt * 7.0, 0.0)
		mats[0].set_shader_parameter("hurt", 0.6 if blink > 0.35 else 0.0)
		return
	if type == "lev_gun":
		blink = maxf(blink - dt * 7.0, 0.0)
		mats[0].set_shader_parameter("hurt", 0.75 if blink > 0.35 else 0.0)
		return
	show_body(dt, now)
	if kind == "site" and blink > 0.35:               # a whole building flashing white is too much
		for m in mats:
			m.set_shader_parameter("hurt", 0.0 if t.has("flat") else 0.28)


## Falling out of the sky. Returns true when there is nothing left to fall.
func fall(g: Game, dt: float) -> bool:
	dying -= dt
	twirl += dt
	smoke_t -= dt
	if kind == "sea":
		position.y -= dt * (2.4 + box.size.y * 0.05)
		frame = frame * Basis(Vector3.RIGHT, 0.045 * dt)
		if smoke_t <= 0.0:
			smoke_t = 0.10
			var o := frame.z * randf_range(-0.4, 0.4) * box.size.z
			g.fx.puff(position + o + Vector3.UP * 14.0, Vector3.UP * 8.0, 6.0, 20.0, 2.6, Color(0.16, 0.15, 0.17), 0, 10.0, 0.8)
			if randf() < 0.45:
				g.fx.puff(position + o + Vector3.UP * 10.0, Vector3.UP * 12.0, 5.0, 14.0, 0.8, Color.WHITE, 1, 4.0, 1.0)
		body.basis = frame.scaled_local(Vector3.ONE * float(t.size))
		return dying <= 0.0
	if kind == "boss":
		position += (vel + Vector3.DOWN * (12.0 + twirl)) * dt
		frame = frame * Basis(Vector3.RIGHT, -0.035 * dt) * Basis(Vector3.BACK, 0.03 * dt)
		body.basis = frame
		if smoke_t <= 0.0:
			smoke_t = 0.17
			var p := body.global_transform * Vector3(randf_range(-26, 26), randf_range(-22, 26), randf_range(-110, 110))
			g.fx.boom(p, randf_range(14, 34))
			g.bang(p, 1.0)
		return position.y < -30.0 or dying <= 0.0
	if type == "heli":                                # round and round, and down
		vel = vel * (1.0 - 0.35 * dt) + Vector3.DOWN * 15.0 * dt
		position += vel * dt
		spin_part.rotation.y += dt * 9.0
		frame = Basis(Vector3.UP, 5.2 * spin_way * dt) * frame
		att = frame * Basis(Vector3.BACK, 0.45 * spin_way) * Basis(Vector3.RIGHT, -0.25)
		show_body(dt, g.fx.now)
		if smoke_t <= 0.0:
			smoke_t = 0.03
			g.fx.puff(position + Vector3.UP * 2.0, Vector3.UP * 3.0 + Fx.anywhere() * 3.0, 2.4, 7.5, randf_range(1.2, 2.2), Color(0.17, 0.16, 0.19), 0, 4.0, 1.2)
			if randf() < 0.5:
				g.fx.puff(position + Vector3.UP, vel * 0.4 + Fx.anywhere() * 4.0, 2.0, 4.2, 0.45, Color.WHITE, 1, 0.0, 1.4)
		return g.town.inside(position) != null or position.y < World.floor_y(position.x, position.z) + 1.5
	speed = maxf(speed, 90.0)
	want = Vector2.ZERO
	var dive := (Vector3(ahead().x, 0, ahead().z).normalized() * 0.8 + Vector3.DOWN * 0.8).normalized()
	aim_at(dive, 0.7 if kind == "path" else 1.6)
	var was := bank
	glide(dt)
	if kind != "path":                                # out of control: over and over
		spin = 0.0
		bank = was + 7.5 * dt * spin_way
		att = frame * Basis(Vector3.BACK, bank)
	show_body(dt, g.fx.now)
	if smoke_t <= 0.0:
		smoke_t = 0.022 if kind != "path" else 0.05
		var s := 2.6 if kind != "path" else 7.0
		g.fx.puff(position + frame.z * 6.0, vel * 0.15 + Fx.anywhere() * 3.0, s, s * 2.6, randf_range(1.0, 1.9), Color(0.17, 0.16, 0.19), 0, 4.0, 1.4)
		if randf() < 0.55:
			g.fx.puff(position + frame.z * 4.0, vel * 0.5 + Fx.anywhere() * 4.0, s * 0.9, s * 1.7, 0.45, Color.WHITE, 1, 0.0, 1.4)
	return dying <= 0.0 or position.y < World.floor_y(position.x, position.z) + 3.0
