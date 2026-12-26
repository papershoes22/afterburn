class_name Ranks
## The pilot's rank. Every flight counts, in every part of the game, lost ones a little too; nothing is ever taken away. Some planes are earned with
## it: `earn` in planes.gd = the rank it takes. Saved as save.pilot = the points; whatever he did before there were ranks counts (from_past).

const LIST := [
	["CADET", 0], ["LIEUTENANT", 300], ["FIRST LIEUTENANT", 800], ["CAPTAIN", 1600], ["MAJOR", 2800], ["LIEUTENANT COLONEL", 4500], ["COLONEL", 7000],
	["BRIGADIER", 10500], ["GENERAL", 15000],
]
const GRADES := {"S": 100, "A": 70, "B": 40, "C": 20}
const WON := 100
const WAR := 140                  # a day of the island war that went well
const LOST := 25


static func rank(points: int) -> int:
	var n := 0
	for i in LIST.size():
		if points >= int(LIST[i][1]):
			n = i
	return n


static func title(points: int) -> String:
	return LIST[rank(points)][0]


## How far it is to the next one, 0 to 1 (at the top: 1).
static func way(points: int) -> float:
	var n := rank(points)
	return 1.0 if n == LIST.size() - 1 else inverse_lerp(float(LIST[n][1]), float(LIST[n + 1][1]), points)


## What a flight brings. r: Game.result. plan: what the order was, in the island war.
static func earned(r: Dictionary, plan := "") -> int:
	var shot := mini(int(r.get("kills", 0)) * 4, 80)
	if plan == "drill":                               # practice: not nothing, but nobody becomes a general that way
		return 10
	if int(r.sortie) < 0:
		return int(r.get("wave", 0)) * 15 + shot
	if int(r.sortie) == Sorties.FREE:
		return int(r.get("waves", 0)) * 30 + mini(int(r.get("razed", 0)), 60) + shot
	if not r.won:
		return LOST + shot
	return (WAR if int(r.sortie) == Sorties.ISLE else WON) + int(GRADES.get(r.get("grade", ""), 0)) + shot


## For a save from before there were ranks: what he has done so far, as if it had counted.
static func from_past(save: Dictionary, war: Isles) -> int:
	var sum := int(save.get("best_wave", 0)) * 15
	for k: String in save.get("done", {}):
		sum += WON + int(GRADES.get((save.done[k] as Dictionary).get("grade", ""), 0))
	if war:
		sum += (int(war.d.taken) + int(war.d.held)) * WAR
	return sum


## The planes that came with the step from one number of points to another.
static func new_planes(from: int, to: int) -> Array:
	return Planes.LIST.filter(func(p: Dictionary) -> bool: return int(p.get("earn", 0)) > rank(from) and int(p.get("earn", 0)) <= rank(to))


static func locked(p: Dictionary, points: int) -> bool:
	return int(p.get("earn", 0)) > rank(points) and not Main.args.has("--all")
