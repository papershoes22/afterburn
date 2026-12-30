class_name Veil
extends RefCounted
## How well the enemy sees the player. The one place that decides it: whoever wants to shoot at him, chase him or lock on to him asks
## sees(). For an ordinary plane the answer is always "as far as you can see anyway". A stealth plane shows only a part of itself
## (Planes: stealth) until something gives it away: doors open, a gun or a missile, the afterburner, wheels, or being close.

const CLOSE := 420.0              # nearer than this (m) nobody can miss it
const EYES := 3600.0              # how far a fighter sees an ordinary plane
const KNOWS := 5.0                # whoever has seen it goes on for so many seconds after it is gone
## What gives it away: how much it adds.
const DOORS := 0.75
const GUN := 0.60
const BURNER := 0.40
const WHEELS := 0.35
const BRAKE := 0.20

var g: Game
var now := 1.0                    # how much of an ordinary plane they see: 0..1
var why := ""                     # what shows most: for the panel
var loud := 0.0                   # seconds the last shot still shows
var watched := 0                  # how many of them know where we are
var count_t := 0.0
var murk := 1.0                   # what the weather and the night leave of everybody's sight: 1 = a clear day (the island war: Orders.SEES)
var dark := false                 # ... because it is night: then fire and light show from far away


func _init(game: Game) -> void:
	g = game


func hides() -> bool:
	return g.plane.has("stealth")


## Bad weather, or night: nobody sees as far as usual.
func dim() -> bool:
	return murk < 0.99


## So much of their usual reach they see us at.
func share() -> float:
	var shows := g.kit.loud()
	if dark:
		shows += (0.35 if g.player.boost else 0.0) + (0.40 if loud > 0.0 else 0.0)
	return now * minf(murk + shows, 1.0)


## How far the crews of our own guns see: as ever with a radar that works.
func crews() -> float:
	return 1.0 if not dim() or g.beach.eyes() else murk


## A shot, a missile or a bomb has left the plane.
func noise(secs := 2.5) -> void:
	loud = maxf(loud, secs)


func tick(dt: float) -> void:
	loud = maxf(loud - dt, 0.0)
	if not hides():
		now = 1.0
		why = ("BURNER" if g.player.boost else ("GUNFIRE" if loud > 0.0 else "")) if dark else ""
		if why == "" and dim() and watched > 0 and g.kit.loud() > 0.0:
			why = "RADAR"
		_count(dt)
		return
	var p := g.player
	var to: float = g.plane.stealth
	var most := 0.0
	why = ""
	for q: Array in [["DOORS", DOORS * p.doors], ["GUNFIRE", GUN * g.kit.bang() if loud > 0.0 else 0.0], ["BURNER", BURNER if p.boost else 0.0], ["WHEELS", WHEELS * p.gear], ["AIR BRAKE", BRAKE if p.brake else 0.0]]:
		to += q[1]
		if q[1] > most:
			most = q[1]
			why = q[0]
	to = minf(to, 1.0)
	now = move_toward(now, to, dt * (2.5 if to > now else 0.45))
	_count(dt)


func _count(dt: float) -> void:
	count_t -= dt
	if count_t <= 0.0:
		count_t = 0.25
		watched = 0
		for f in g.foes:
			if f.side == 1 and f.alive() and f.knows > 0.0 and f.kind != "drone":
				watched += 1


## Does he see the player from where he is? reach: how far he would see an ordinary plane.
func sees(f: Foe, reach := EYES) -> bool:
	if not hides() and not dim() and g.kit.seen(f) >= 1.0:
		return true
	if f.position.distance_to(g.player.position) < maxf(reach * share() * g.kit.seen(f), CLOSE * g.kit.near()):
		f.knows = KNOWS
	return f.knows > 0.0


## How far off they aim: 1 = as always.
func blur() -> float:
	if not hides():
		return 1.0 if not dim() else lerpf(1.7, 1.0, smoothstep(0.3, 0.95, share()))
	return lerpf(2.6, 1.0, smoothstep(0.2, 0.9, share()))


## How well a missile holds on to the player.
func grip() -> float:
	return 1.0 if not hides() else lerpf(0.45, 1.0, smoothstep(0.15, 0.8, now))
