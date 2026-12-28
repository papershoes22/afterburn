class_name Rafts
extends Node3D
## Pilots of ours in the water. Whoever of us is shot down over the sea gets out, and sits in a rubber boat with orange smoke until somebody fetches him: PUFFIN, if it
## stands on the water beside him for a moment (kit_puffin.gd). Nobody else can, so for nobody else are there any.

const FALLS_S := 4.0              # so long he hangs under his parachute
const NEAR := 45.0
const CLIMBS_S := 3.0             # so long he needs to climb in
const PAYS := 800

var g: Game
var coming: Array = []            # [seconds until he is down, where]
var all: Array = []               # [the boat, until its next puff of smoke]
var known: Array[int] = []        # whose fall has been seen already
var aboard := 0.0                 # how far he has climbed in: 0 .. 1
var saved := 0


func _init(game: Game) -> void:
	g = game


func tick(dt: float, boat: Hull) -> void:
	for f in g.falling:
		if f.side == 0 and f.kind in ["air", "path"] and f.type != "bishop" and not f.get_instance_id() in known:      # (Bishop is never shot down; what falls under his name is our own last jet)
			known.append(f.get_instance_id())
			_gets_out(f)
	for q: Array in coming.duplicate():
		q[0] -= dt
		if q[0] <= 0.0:
			coming.erase(q)
			_down(q[1])
	var near: Array = []
	for q: Array in all:
		var n: Node3D = q[0]
		n.position.y = 0.25 + 0.2 * sin(g.clock * 1.4 + n.position.x)
		n.rotation = Vector3(0.05 * sin(g.clock * 1.1), n.rotation.y + 0.06 * dt, 0.06 * sin(g.clock * 0.9 + 1.0))
		q[1] -= dt
		if q[1] <= 0.0 and n.position.distance_squared_to(g.cam.position) < 4.0e7:
			q[1] = 0.28
			g.fx.puff(n.position + Vector3(1.2, 1.0, 0.4), Vector3(2.6, 7.0, 1.4), 1.2, randf_range(7.0, 11.0), 6.5, Color(1.0, 0.46, 0.10), 0, 4.5, 0.35)
		if boat.on and g.player.speed < 3.0 and Vector2(n.position.x - g.player.position.x, n.position.z - g.player.position.z).length() < NEAR:
			near = q
	if near.is_empty():
		aboard = 0.0
		return
	aboard += dt / CLIMBS_S
	if aboard >= 1.0:
		aboard = 0.0
		(near[0] as Node3D).queue_free()
		all.erase(near)
		saved += 1
		g.score += PAYS
		g.say_feed("PILOT ABOARD  +%d" % PAYS, Pix.GOLD)
		g.say("pf2")
		Snd.play("clunk", -2.0)
		Snd.play("accept", -6.0)


## The nearest water to where he comes down, if there is any.
func _gets_out(f: Foe) -> void:
	var from := f.position + Vector3(f.vel.x, 0, f.vel.z) * 1.5
	for i in 30:
		var at := from + Vector3.RIGHT.rotated(Vector3.UP, i * 2.4) * i * 9.0
		if World.land(at.x, at.z) < -4.0:
			coming.append([FALLS_S, Vector3(at.x, 0.0, at.z)])
			g.say_feed("HE IS OUT, AND COMES DOWN OVER THE WATER", Pix.BLUE)
			return


func _down(at: Vector3) -> void:
	var n := Models.make("raft", 1.7, 0.0)
	add_child(n)
	n.position = at
	n.rotation.y = randf() * TAU
	all.append([n, 0.0])
	g.fx.splash(at + Vector3.UP, 4.0)
	g.say_feed("PILOT IN THE WATER", Pix.GOLD)
	g.say("pf1")


func draw(c: Control, w: float, h: float, hud: Hud) -> void:
	for q: Array in all:
		var at := (q[0] as Node3D).position + Vector3.UP * 2.0
		var far := at.distance_to(g.player.position)
		var p := hud._see(at)
		if p.z > 0.0 and p.x > 6.0 and p.x < w - 6.0 and p.y > 6.0 and p.y < h * (0.78 if hud.k > 0.5 else 0.95):
			var o := Vector2(p.x, p.y).round()
			hud._bracket(c, o, 6.0, Pix.FIRE, 3.0)
			Pix.text(c, o + Vector2(0, -17), "PILOT %.1f KM" % (far / 1000.0) if far > 400.0 else "PILOT %d M" % int(far), Pix.FIRE, 1, 1)
		else:
			hud._edge(c, p, Pix.FIRE, w, h * (0.80 if hud.k > 0.5 else 1.0), 5.0)
	if aboard > 0.0:
		Pix.text(c, Vector2(w * 0.5, h * 0.44), "HE IS CLIMBING IN", Pix.GREEN, 1, 1)
		Pix.bar(c, Vector2(w * 0.5 - 50, h * 0.44 + 12), 20, aboard, Pix.GREEN)
