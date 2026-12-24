class_name Sorties
## The campaign: what is said, and what happens in each sortie, step by step.

## Radio lines: who says it, and what. tools/voice.py speaks every one of these.
const LINES := {
	"1a": ["HAVEN", "Kestrel, Haven Tower. Runway is yours. Light the burners and get off my island."],
	"1b": ["HAVEN", "Good climb. We put some target drones up for you. Follow the marker and knock them down with your guns."],
	"1c": ["HAVEN", "Clean shooting. Two more drones, and these ones run. Hold them in front of you for a missile lock."],
	"1d": ["BISHOP", "Kestrel, this is Bishop. I have two contacts coming in low from the east, and they are not drones."],
	"1e": ["HAVEN", "Those are Corvane fighters! Kestrel, you are weapons free. Defend the islands!"],
	"1f": ["BISHOP", "Two for two on your first morning. Come on home, kid. I'm buying."],
	"2a": ["BISHOP", "I'm on your wing, Kestrel. Three Vipers over the strait. Pick one and stay with it."],
	"2b": ["BISHOP", "More of them, up high. If one gets behind you, roll. It throws their aim off."],
	"2c": ["HAVEN", "Bishop, Kestrel, last group is turning in. Five contacts."],
	"2d": ["BISHOP", "Sky's clear. That was no patrol, Haven. They're testing us."],
	"3a": ["HAVEN", "Scramble, scramble! Heavy bombers on course for the airfield. If they get overhead, we lose the runway."],
	"3b": ["BISHOP", "Watch the tail guns. Come at them from the side or from underneath."],
	"3c": ["HAVEN", "Second bomber group, coming from the other side! Kestrel, turn around!"],
	"3d": ["HAVEN", "We're hit! The field is still open, but we can't take another one like that!"],
	"3e": ["HAVEN", "All bombers down. You have a lot of friends on the ground today, Kestrel."],
	"4a": ["BISHOP", "Gunboats in the channel, running supplies for something big. Stay low and they can't track you."],
	"4b": ["HAVEN", "Kestrel, fighters are coming to cover the boats."],
	"4c": ["BISHOP", "There's what they were feeding. A destroyer. Put your missiles into her and keep moving."],
	"4d": ["BISHOP", "She's going down! Look at that. Good work, kid."],
	"5a": ["FERRY", "Kestrel, this is Ferry One. We have two hundred people aboard and no guns. Please stay close."],
	"5b": ["HAVEN", "Contacts closing on the ferry. Get between them, Kestrel."],
	"5c": ["FERRY", "They're all over us! Get them off, get them off!"],
	"5d": ["HAVEN", "New type, twin booms. Those are Hornets, and they carry missiles. When the tone screams, roll."],
	"5e": ["FERRY", "I can see the mainland. Kestrel, from everybody back here, thank you."],
	"6a": ["BISHOP", "Two Vipers and one jet I don't know. Black, with violet tails. Oh, no. Kestrel, that's Sable."],
	"6b": ["SABLE", "So you're the one shooting down my students. Let's see how you fly."],
	"6c": ["SABLE", "Not bad. You're wasted on those islands."],
	"6d": ["SABLE", "Enough. You've earned another day, Kestrel. Don't waste it."],
	"6e": ["BISHOP", "You made Sable run. Nobody makes Sable run."],
	"7a": ["HAVEN", "Weather is terrible, and they're using it. Contacts inside the storm. Trust your instruments."],
	"7b": ["BISHOP", "I've lost you in the cloud, Kestrel. You're on your own up there."],
	"7c": ["HAVEN", "Bombers in the storm! They think we can't see them. Prove them wrong."],
	"7d": ["HAVEN", "Scope is clean. Get out of that weather before it gets you."],
	"8a": ["BISHOP", "Their radar islands go dark tonight. Take out the masts first and the missile sites go half blind."],
	"8b": ["HAVEN", "Launch, launch! Missile in the air! Roll when it's close!"],
	"8c": ["BISHOP", "Radar's gone! Now clean up the launchers."],
	"8d": ["HAVEN", "Night fighters are up. Finish it, Kestrel."],
	"8e": ["BISHOP", "Not one light left on their side of the map. Beautiful."],
	"9a": ["HAVEN", "This is it. The whole Corvane fleet, one cruiser and her escorts. Sink the escorts or go for the heart, your call."],
	"9b": ["BISHOP", "Flak's heavy! Keep turning, and never fly straight at the cruiser."],
	"9c": ["HAVEN", "Fighters off the coast, coming in fast."],
	"9d": ["BISHOP", "The cruiser is finished! Their fleet is finished!"],
	"9e": ["HAVEN", "Kestrel, stand by. Something very large just appeared on radar."],
	"10a": ["HAVEN", "That is not a ship. It's flying. They call it Leviathan, and it's heading for Haven."],
	"10b": ["BISHOP", "The hull is armor. Hit the four engines. Everything that big has to breathe."],
	"10c": ["HAVEN", "Two engines out! It's slowing down!"],
	"10d": ["SABLE", "I told you not to waste it, Kestrel. One of us goes home tonight."],
	"10e": ["SABLE", "Well flown. I mean it."],
	"10f": ["BISHOP", "Last engine's gone! There's a reactor on her back, wide open. Finish her!"],
	"10g": ["HAVEN", "She's breaking up! Get clear, Kestrel, get clear!"],
	"10h": ["BISHOP", "Look at that sunset, kid. That one's ours."],
	"eject1": ["HAVEN", "Kestrel is hit! Good chute, good chute. A new jet is on its way to you."],
	"eject2": ["BISHOP", "I see your chute. Hang on, kid, your ride's coming."],
	"eject3": ["HAVEN", "That is our last jet, Kestrel. Bring it back."],
	"lost": ["HAVEN", "Kestrel is down, and we have nothing left to send. All units, fall back."],
	"lostf": ["HAVEN", "Ferry One is gone. Come home, Kestrel. There's nothing left to guard."],
	"lostb": ["HAVEN", "The runway's gone. We can't... all units, scatter. Scatter."],
	"low": ["BISHOP", "You're smoking, Kestrel. Be careful out there."],
	"kill1": ["BISHOP", "Splash one!"],
	"kill2": ["HAVEN", "Good kill, good kill."],
	"kill3": ["BISHOP", "That's a hit! He's going down!"],
	"six": ["BISHOP", "Kestrel, one's behind you. Break!"],
	"end1": ["HAVEN", "New wave on the scope, Kestrel. Here they come."],
	"end2": ["HAVEN", "More contacts. They don't give up, so neither do we."],
	"end3": ["BISHOP", "Big one coming in. Stay sharp."],
	"mach1": ["HAVEN", "That was the sound barrier, Kestrel. Half the windows on my island just rattled."],
	"high1": ["HAVEN", "Ten thousand meters, Kestrel. The air is getting thin. Keep your speed up."],
	"high2": ["HAVEN", "Twenty thousand meters. Nobody else flies up there, Kestrel. What does it look like?"],
	"crash1": ["HAVEN", "Kestrel is down! Get the next jet in the air, now!"],
	"crash2": ["HAVEN", "We saw the smoke, Kestrel. A new jet is on its way. Watch the ground this time."],
	"nobombs": ["HAVEN", "You're out of bombs, Kestrel. Land at Haven and we'll load you up again."],
	"land1": ["HAVEN", "Haven Tower. Runway is clear and the wind is calm. Wheels down, nice and slow."],
	"land2": ["HAVEN", "Welcome home, Kestrel. The ground crew is on its way."],
	"b1a": ["HAVEN", "That destroyer was carrying fuel, and we know where it was going. Big tanks, on the west island. Burn them."],
	"b1b": ["BISHOP", "Flak guns all around those tanks. Go in, drop, and get out. Don't circle over them."],
	"b1c": ["HAVEN", "I can see the smoke from here! Fighters coming your way, Kestrel, and they are not happy."],
	"b1d": ["HAVEN", "That's all of it. No fuel, no bombers. Come home and land, Kestrel."],
	"b2a": ["HAVEN", "This is the one we've been looking for. That foundry builds every missile they've fired at you."],
	"b2b": ["BISHOP", "It's built like a fortress. Your gun won't scratch it. Put the bombs through the roof."],
	"b2c": ["BISHOP", "Direct hit! Half the roof just came off! Do that again!"],
	"b2d": ["HAVEN", "The foundry is gone. The runway lights are on for you, Kestrel."],
	"b3a": ["HAVEN", "Their last airfield. Every bomber they have left is parked on it. Catch them on the ground."],
	"b3b": ["BISHOP", "Bombers in a row, wing to wing. Somebody is about to have a very bad day."],
	"b3c": ["HAVEN", "Fighters in the air! Some of them got away from you, Kestrel."],
	"b3d": ["BISHOP", "Nothing left down there that flies. Let's go home."],
}

## best: the jet the hangar suggests; targets: what stands on an enemy base; land: come home (or hold the look button to skip it).
## start: "runway" or "air"; par: seconds for a good time; near: where it happens ("field", ["sea", n], ["land", n])
## What stands on the enemy's three bases: [what, east, south, turned by].
const DEPOT := [["tank", -150, -90], ["tank", -88, -96], ["tank", 88, -84], ["tank", 150, -90], ["tank", -150, 66], ["tank", -88, 60], ["tank", 92, 72], ["tank", 154, 66],
	["flak", -190, -180], ["flak", 190, -176], ["flak", 0, 184], ["shed", 0, -10, 1.57]]
const WORKS := [["works", 0, 0], ["bunker", -150, 120, 0.4], ["bunker", 158, 110, -0.5], ["bunker", 10, -168], ["flak", -200, -90], ["flak", 200, -96], ["flak", -90, 200], ["flak", 104, 204], ["sam", -196, 20], ["sam", 200, 14]]
const AIRBASE := [["parked", 78, -300, 1.57], ["parked", 78, -225, 1.57], ["parked", 78, -150, 1.57], ["parked", 78, -40, 1.57], ["parked", 78, 35, 1.57], ["parked", 78, 110, 1.57], ["parked", 78, 215, 1.57],
	["shed", -92, -190, -1.57], ["shed", -92, -20, -1.57], ["shed", -92, 150, -1.57], ["flak", 130, -380], ["flak", -120, -360], ["flak", 134, 330], ["flak", -124, 350]]

const LIST := [
	{
		"id": "first", "music": "day", "name": "FIRST LIGHT", "day": "dawn", "start": "runway", "par": 190, "near": "field", "skill": 0.10, "wing": false,
		"brief": "Your first morning at Haven, the last free airfield in the islands. Take off, shoot down the target drones and get to know your jet.",
		"steps": [
			{"goal": "TAKE OFF"}, {"say": "1a"}, {"air": true},
			{"goal": "SHOOT DOWN THE DRONES"}, {"say": "1b"}, {"foes": {"drone": 3}, "side": "front", "far": 1500}, {"hint": "steer"}, {"wait": 5.0}, {"hint": "gun"}, {"clear": 0},
			{"say": "1c"}, {"foes": {"drone": 2}, "side": "front", "far": 1700, "lively": true}, {"wait": 3.0}, {"hint": "missile"}, {"clear": 0},
			{"hint": "view"}, {"wait": 3.0}, {"say": "1d"}, {"wait": 5.0}, {"say": "1e"}, {"goal": "DEFEND THE ISLANDS"}, {"foes": {"viper": 2}, "side": "front", "far": 2300}, {"wait": 2.0}, {"hint": "roll"}, {"clear": 0},
			{"wait": 1.2}, {"say": "1f"}, {"land": true}, {"win": true},
		],
	},
	{
		"id": "patrol", "music": "day", "name": "BLUE PATROL", "day": "noon", "start": "air", "par": 170, "near": ["sea", 3], "skill": 0.22, "wing": true,
		"brief": "Corvane fighters are crossing the strait in daylight. Fly out with Bishop on your wing and turn them back.",
		"steps": [
			{"goal": "SHOOT DOWN THE FIGHTERS"}, {"say": "2a"}, {"foes": {"viper": 3}, "side": "front", "far": 2300}, {"clear": 1},
			{"say": "2b"}, {"foes": {"viper": 4}, "side": "around", "far": 2100}, {"heal": 20}, {"clear": 1},
			{"say": "2c"}, {"foes": {"viper": 5}, "side": "front", "far": 2300}, {"heal": 20}, {"clear": 0},
			{"wait": 1.2}, {"say": "2d"}, {"win": true},
		],
	},
	{
		"id": "bombers", "music": "chase", "name": "BOMBER STREAM", "day": "afternoon", "start": "runway", "par": 230, "near": "field", "skill": 0.30, "wing": true,
		"brief": "Two groups of heavy bombers are on course for Haven. The runway survives two hits. It won't survive three.",
		"steps": [
			{"goal": "STOP THE BOMBERS"}, {"say": "3a"}, {"air": true}, {"foes": {"bomber": 3, "viper": 2}, "side": "north", "far": 8600, "to": "field"}, {"say": "3b"}, {"clear": 1, "of": "bomber"},
			{"wait": 2.0}, {"say": "3c"}, {"foes": {"bomber": 3, "viper": 3}, "side": "south", "far": 9600, "to": "field"}, {"heal": 30}, {"clear": 0, "of": "bomber"}, {"goal": "SHOOT DOWN THE FIGHTERS"}, {"clear": 0},
			{"wait": 1.2}, {"say": "3e"}, {"win": true},
		],
	},
	{
		"id": "gunboats", "music": "chase", "name": "GUNBOAT ALLEY", "day": "noon", "start": "air", "par": 240, "near": ["sea", 9], "skill": 0.38, "wing": false,
		"brief": "Gunboats are running supplies through the channel. Sink them, then find out who the supplies are for.",
		"steps": [
			{"goal": "SINK THE GUNBOATS"}, {"say": "4a"}, {"foes": {"gunboat": 5}, "side": "sea", "far": 1500}, {"clear": 2, "of": "gunboat"},
			{"say": "4b"}, {"foes": {"viper": 3}, "side": "around", "far": 2200}, {"clear": 0},
			{"heal": 35}, {"say": "4c"}, {"goal": "SINK THE DESTROYER"}, {"foes": {"destroyer": 1, "viper": 2}, "side": "sea", "far": 2100}, {"wait": 6.0}, {"hint": "bomb"}, {"clear": 0, "of": "destroyer"},
			{"say": "4d"}, {"win": true},
		],
	},
	{
		"id": "depot", "music": "chase", "name": "FIRE ON THE WATER", "day": "sunset", "start": "runway", "par": 290, "near": "depot", "skill": 0.40, "wing": true, "best": "albatross",
		"brief": "The destroyer was feeding a fuel depot on the west island. Eight tanks. Bomb them, then bring your aircraft home and land it.",
		"steps": [
			{"goal": "TAKE OFF"}, {"targets": DEPOT, "at": "depot"}, {"say": "b1a"}, {"air": true}, {"goal": "BOMB THE FUEL TANKS"}, {"clear": 8, "of": "tank", "near": 3200}, {"hint": "bomb"}, {"say": "b1b"}, {"clear": 4, "of": "tank"},
			{"say": "b1c"}, {"foes": {"viper": 3}, "side": "around", "far": 2600}, {"clear": 0, "of": "tank"}, {"goal": "SHOOT DOWN THE FIGHTERS"}, {"clear": 0, "of": "viper"},
			{"wait": 1.0}, {"say": "b1d"}, {"land": true}, {"win": true},
		],
	},
	{
		"id": "shepherd", "music": "day", "name": "SHEPHERD", "day": "dawn", "start": "air", "par": 215, "near": ["sea", 14], "skill": 0.44, "wing": true,
		"brief": "Ferry One is carrying two hundred people to the mainland. Keep every fighter off it until it gets there.",
		"steps": [
			{"goal": "PROTECT FERRY ONE"}, {"ferry": true}, {"say": "5a"}, {"wait": 6.0}, {"say": "5b"}, {"foes": {"viper": 4}, "side": "front", "far": 2300, "to": "ferry"}, {"clear": 0},
			{"wait": 3.0}, {"say": "5c"}, {"foes": {"viper": 5}, "side": "around", "far": 2200, "to": "ferry"}, {"heal": 25}, {"clear": 0},
			{"wait": 3.0}, {"say": "5d"}, {"foes": {"hornet": 3, "viper": 2}, "side": "behind", "far": 2300, "to": "ferry"}, {"heal": 25}, {"clear": 0},
			{"wait": 1.2}, {"say": "5e"}, {"win": true},
		],
	},
	{
		"id": "sable", "music": "ace", "name": "SABLE", "day": "sunset", "start": "air", "par": 190, "near": ["land", 6], "skill": 0.52, "wing": false,
		"brief": "Somebody out there is teaching the Vipers how to fly. Find the teacher.",
		"steps": [
			{"goal": "SHOOT DOWN THE FIGHTERS"}, {"say": "6a"}, {"foes": {"viper": 2, "vulture": 1}, "side": "front", "far": 2500}, {"wait": 5.0}, {"say": "6b"}, {"goal": "BEAT SABLE"}, {"half": "vulture", "at": 0.6}, {"say": "6c"},
			{"half": "vulture", "at": 0.12}, {"say": "6d"}, {"flee": "vulture"}, {"goal": "SHOOT DOWN THE FIGHTERS"}, {"clear": 0},
			{"wait": 1.0}, {"say": "6e"}, {"win": true},
		],
	},
	{
		"id": "thunder", "music": "storm", "name": "THUNDERHEAD", "day": "storm", "start": "air", "par": 230, "near": "field", "skill": 0.58, "wing": false,
		"brief": "The worst storm of the year, and they are hiding inside it. You will hear them before you see them.",
		"steps": [
			{"goal": "CLEAR THE STORM"}, {"say": "7a"}, {"foes": {"hornet": 2, "viper": 2}, "side": "front", "far": 2000}, {"wait": 9.0}, {"say": "7b"}, {"clear": 1},
			{"heal": 30}, {"say": "7c"}, {"goal": "STOP THE BOMBERS"}, {"foes": {"bomber": 3, "hornet": 1}, "side": "north", "far": 7200, "to": "field"}, {"clear": 0, "of": "bomber"}, {"goal": "CLEAR THE STORM"}, {"clear": 1},
			{"heal": 35}, {"foes": {"hornet": 2, "viper": 2}, "side": "around", "far": 2000}, {"clear": 0},
			{"wait": 1.2}, {"say": "7d"}, {"win": true},
		],
	},
	{
		"id": "night", "music": "night", "name": "NIGHT WATCH", "day": "night", "start": "runway", "par": 260, "near": ["land", 11], "skill": 0.64, "wing": true,
		"brief": "Two radar masts guide every missile on their side of the map. Bring them down first. Then the launchers.",
		"steps": [
			{"goal": "DESTROY THE RADAR MASTS"}, {"air": true}, {"foes": {"mast": 2, "sam": 4}, "side": "ground", "far": 0}, {"say": "8a"}, {"near": 2300}, {"say": "8b"}, {"clear": 0, "of": "mast"},
			{"goal": "DESTROY THE LAUNCHERS"}, {"say": "8c"}, {"heal": 30}, {"clear": 1, "of": "sam"},
			{"say": "8d"}, {"foes": {"hornet": 3}, "side": "around", "far": 2100}, {"clear": 0},
			{"wait": 1.2}, {"say": "8e"}, {"land": true}, {"win": true},
		],
	},
	{
		"id": "foundry", "music": "boss", "name": "THE FOUNDRY", "day": "dawn", "start": "runway", "par": 330, "near": "works", "skill": 0.66, "wing": true, "best": "albatross",
		"brief": "One factory builds every missile they fire at you. It has thick walls, four flak guns and launchers of its own. Put your bombs through the roof.",
		"steps": [
			{"goal": "TAKE OFF"}, {"targets": WORKS, "at": "works"}, {"say": "b2a"}, {"air": true}, {"goal": "BOMB THE FOUNDRY"}, {"clear": 1, "of": "works", "near": 3000}, {"say": "b2b"}, {"half": "works", "at": 0.55},
			{"say": "b2c"}, {"heal": 30}, {"foes": {"hornet": 1, "viper": 2}, "side": "around", "far": 2500}, {"clear": 0, "of": "works"}, {"goal": "DESTROY THE BUNKERS"}, {"clear": 0, "of": "bunker"},
			{"wait": 1.0}, {"say": "b2d"}, {"land": true}, {"win": true},
		],
	},
	{
		"id": "fleet", "music": "chase", "name": "THE FLEET", "day": "afternoon", "start": "air", "par": 300, "near": ["sea", 27], "skill": 0.72, "wing": true,
		"brief": "One cruiser, two destroyers and their gunboats. If the cruiser gets through the strait, Haven is finished.",
		"steps": [
			{"goal": "SINK THE CRUISER"}, {"say": "9a"}, {"foes": {"cruiser": 1, "destroyer": 2, "gunboat": 3, "viper": 2}, "side": "sea", "far": 2700}, {"wait": 11.0}, {"say": "9b"}, {"heal": 30}, {"half": "cruiser", "at": 0.6},
			{"say": "9c"}, {"foes": {"hornet": 1, "viper": 3}, "side": "around", "far": 2300}, {"heal": 40}, {"half": "cruiser", "at": 0.3}, {"heal": 30}, {"clear": 0, "of": "cruiser"},
			{"say": "9d"}, {"wait": 5.0}, {"say": "9e"}, {"wait": 1.0}, {"win": true},
		],
	},
	{
		"id": "airbase", "music": "chase", "name": "SILENT RUNWAY", "day": "noon", "start": "runway", "par": 330, "near": "airbase", "skill": 0.72, "wing": true, "best": "albatross",
		"brief": "Their last airfield, with every bomber they have left parked beside the runway. Catch them on the ground.",
		"steps": [
			{"goal": "TAKE OFF"}, {"targets": AIRBASE, "at": "airbase", "strip": "enemy_strip"}, {"say": "b3a"}, {"air": true}, {"goal": "BOMB THE PARKED BOMBERS"}, {"clear": 7, "of": "parked", "near": 3000}, {"say": "b3b"}, {"clear": 3, "of": "parked"},
			{"say": "b3c"}, {"heal": 30}, {"foes": {"viper": 3, "hornet": 1}, "side": "around", "far": 2500}, {"clear": 0, "of": "parked"}, {"goal": "BOMB THE HANGARS"}, {"clear": 0, "of": "shed"},
			{"wait": 1.0}, {"say": "b3d"}, {"land": true}, {"win": true},
		],
	},
	{
		"id": "leviathan", "music": "boss", "name": "LEVIATHAN", "day": "sunset", "start": "runway", "par": 380, "near": "field", "skill": 0.80, "wing": true,
		"brief": "It is two hundred and fifty meters long, it flies, and it is coming here. This is the last sortie, one way or the other.",
		"steps": [
			{"goal": "INTERCEPT LEVIATHAN"}, {"say": "10a"}, {"air": true}, {"boss": true}, {"near": 2000}, {"goal": "DESTROY THE FOUR ENGINES"}, {"say": "10b"}, {"clear": 3, "of": "lev_engine"}, {"heal": 25}, {"foes": {"viper": 2}, "side": "around", "far": 2000}, {"clear": 2, "of": "lev_engine"},
			{"say": "10c"}, {"heal": 45}, {"say": "10d"}, {"foes": {"vulture": 1, "hornet": 1}, "side": "front", "far": 2300}, {"clear": 0, "of": "vulture"},
			{"say": "10e"}, {"heal": 45}, {"clear": 1, "of": "lev_engine"}, {"heal": 25}, {"clear": 0, "of": "lev_engine"},
			{"goal": "DESTROY THE REACTOR"}, {"say": "10f"}, {"heal": 30}, {"foes": {"hornet": 1}, "side": "around", "far": 2100}, {"clear": 0, "of": "lev_core"},
			{"say": "10g"}, {"wait": 7.5}, {"say": "10h"}, {"land": true}, {"win": true},
		],
	},
]

const ENDING := "Leviathan went into the sea at sunset, and the Corvane fleet turned for home.\n\nThe lamps are lit along the runway at Haven. Tomorrow there will be another patrol, and another after that. Tonight, the sky belongs to nobody but you."


static func grade(score: float) -> String:
	return "S" if score >= 95.0 else ("A" if score >= 82.0 else ("B" if score >= 64.0 else "C"))
