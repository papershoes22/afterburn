extends Node
## CUCKOO's eggs without a picture: how often each comes, and what each does to four enemies in 40 seconds, who defend themselves. tools/run.sh 300 640 400 --headless res://dev/look_eggs.tscn

const DT := 1.0 / 60.0
const KIT := preload("res://kit_cuckoo.gd")

var g: Game


func _ready() -> void:
	Snd.deaf = true
	Snd.opt.steer = 0
	add_child(Snd.new())
	var n := {}
	var was := ""
	for i in 20000:
		was = KIT.pick(was)
		n[was] = int(n.get(was, 0)) + 1
	for id: String in KIT.EGGS:
		print("AB    %-14s %-10s %4.1f %%" % [KIT.EGGS[id].name, KIT.WORDS[KIT.EGGS[id].rare], n[id] / 200.0])
	for id: String in KIT.EGGS:
		var gone := 0
		var hurt := 0.0
		var shots := 0
		for round_nr in 5:
			var q := _fight(id, round_nr)
			gone += int(q[0])
			hurt += float(q[1])
			shots += int(q[2])
		print("AB    %-14s %.1f of 4 gone in 40 s, %.0f shots, %.0f of his own hull lost" % [KIT.EGGS[id].name, gone / 5.0, shots / 5.0, hurt / 5.0])
	get_tree().quit()


## He flies straight at the nearest of them all the time, and shoots when it says it is for somebody.
func _fight(id: String, nr: int) -> Array:
	if g:
		g.queue_free()
	seed(40 + nr)
	g = Game.new()
	g.plane = Planes.find("cuckoo")
	add_child(g)
	g.begin(-1)
	g.steps = []
	g.sortie = 0
	g.skill = 0.3
	var p := g.player
	p.position = Vector3(5920, 1500, 6992)
	p.speed = p.cruise
	p.face(Vector3.FORWARD)
	var k := g.kit
	var all: Array[Foe] = []
	for i in 4:
		all.append(g.spawn("viper" if i < 3 else "hornet", p.position + Vector3(300 * i - 450, 60 * i, -2600), Vector3.BACK))
	k.lay(id)
	var used := 0
	var hurt := 0.0
	for i in int(40.0 / DT):
		if k.id == "":
			k.lay(id)
		var near: Foe = k._nearest(p.position, 1e9, [])
		if near:
			var to := (near.position + near.vel * 0.6 - p.position).normalized()
			var d := p.ahead().slerp(to, minf(1.0, 0.75 * DT / maxf(p.ahead().angle_to(to), 0.001)))
			p.position.y = maxf(p.position.y, 700.0)
			p.face(d.normalized())
			p.vel = p.ahead() * p.speed
		p.speed = lerpf(p.speed, 200.0, 0.01)
		g.pad.rocket = k.next != null and k.wait <= 0.0 and not KIT.EGGS[k.id].get("held", false)
		g.pad.release = k.next != null
		used += int(k.next != null and k.wait <= 0.0)
		var had := g.hull
		g.tick(DT)
		hurt += maxf(had - g.hull, 0.0)
		g.hull = float(g.plane.hull)
	return [all.filter(func(f: Variant) -> bool: return not is_instance_valid(f) or not (f as Foe).alive()).size(), hurt, used]
