extends Node
## CUCKOO's eggs without a picture: how often each comes, and what each does to four enemies in 40 seconds, who defend themselves. tools/run.sh 300 640 400 --headless res://dev/look_eggs.tscn

const DT := 1.0 / 60.0
const KIT := preload("res://kit_cuckoo.gd")

var g: Game


func _ready() -> void:
	Snd.deaf = true
	Snd.opt.steer = 0
	add_child(Snd.new())
	if OS.get_cmdline_user_args().has("--shots"):
		_each_shot("blunder")
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--far"):
		_all_ranges()
		get_tree().quit()
		return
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
		var secs := 0.0
		for round_nr in 5:
			var q := _fight(id, round_nr)
			gone += int(q[0])
			hurt += float(q[1])
			shots += int(q[2])
			secs += float(q[3])
		print("AB    %-14s %.1f of 4 gone in 40 s, %.0f shots, %.0f of his own hull lost; all of them after %.0f s" % [KIT.EGGS[id].name, gone / 5.0, shots / 5.0, hurt / 5.0, secs / 5.0])
	get_tree().quit()


var says_each := false


## --shots: in real fights, from how far each shot came and what it did.
func _each_shot(id: String) -> void:
	says_each = true
	for nr in 5:
		_fight(id, nr)


## --far: what each does to somebody so far away in five seconds of shooting, and to three more round him. In VIPERs: 1.0 = one of them is down.
func _all_ranges() -> void:
	const FAR: Array[float] = [150.0, 300.0, 500.0, 800.0, 1200.0, 1600.0]
	print("AB    in 5 s, in VIPERs %8s" % " ".join(FAR.map(func(f: float) -> String: return "%6d m" % int(f))))
	for id: String in KIT.EGGS:
		if id == "gold":
			continue
		var line := ""
		for far in FAR:
			var sum := 0.0
			for nr in 4:
				sum += _at_range(id, far, nr)
			line += "%8.1f" % (sum / 4.0)
		print("AB    %-20s %s" % [KIT.EGGS[id].name, line])


func _at_range(id: String, far: float, nr: int) -> float:
	if g:
		g.queue_free()
	seed(90 + nr)
	g = Game.new()
	g.plane = Planes.find("cuckoo")
	add_child(g)
	g.begin(-1)
	g.steps = []
	g.sortie = 0
	g.skill = 0.3
	var p := g.player
	p.position = Vector3(5920, 1900, 6992)
	p.speed = p.cruise
	p.face(Vector3.FORWARD)
	var k := g.kit
	k.tame = true
	var all: Array[Foe] = []
	var places := [Vector3.ZERO, Vector3(220, 40, -120), Vector3(-200, -50, -260), Vector3(60, 90, -480)]
	for i in 4:
		var f: Foe = g.spawn("viper", p.position + Vector3(0, 0, -far) + (places[i] as Vector3), Vector3.FORWARD)
		f.hp = 4000.0
		f.full = 4000.0
		all.append(f)
	k.lay(id)
	var way := Vector3(sin(nr * 1.7) * 0.25, 0.04, -1.0).normalized()      # (they fly on, a little across his way, and don't defend themselves)
	for i in int(9.0 / DT):
		for f in all:
			if is_instance_valid(f):
				f.mode = "led"
				f.vel = way * p.speed
				f.speed = p.speed
				f.position += f.vel * DT
				f.frame = Basis.looking_at(way, Vector3.UP)
				f.att = f.frame
		p.face((all[0].position - p.position).normalized())
		p.vel = p.ahead() * p.speed
		if k.id == "":
			k.lay(id)
		var shoots := i < int(5.0 / DT)
		g.pad.rocket = shoots and k.next != null and k.wait <= 0.0 and not KIT.EGGS[k.id].get("held", false)
		g.pad.release = shoots and k.next != null
		g.tick(DT)
		g.hull = float(g.plane.hull)
	var sum := 0.0
	for f in all:
		sum += 4000.0 - f.hp if is_instance_valid(f) else 4000.0
	return sum / (44.0 + 4.5 * 0.3)


var shots_out: Array = []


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
	var took := 40.0
	for i in int(40.0 / DT):
		if took == 40.0 and all.all(func(f: Variant) -> bool: return not is_instance_valid(f) or not (f as Foe).alive()):
			took = i * DT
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
		if says_each and k.next != null and k.wait <= 0.0:
			var whom: Foe = k.next
			var had_hp := whom.hp
			var from_far := whom.position.distance_to(p.position)
			var off := rad_to_deg(p.ahead().angle_to(whom.position - p.position))
			shots_out.append([i, whom, had_hp, from_far, off])
		for q: Array in shots_out.duplicate():
			if i - int(q[0]) > int((float(q[3]) / 920.0 + 0.25) / DT):
				shots_out.erase(q)
				print("AB       from %4.0f m, %2.0f degrees off: %3.0f of %3.0f" % [q[3], q[4], float(q[2]) - (maxf(q[1].hp, 0.0) if is_instance_valid(q[1]) else 0.0), q[2]])
		var had := g.hull
		g.tick(DT)
		hurt += maxf(had - g.hull, 0.0)
		g.hull = float(g.plane.hull)
	return [all.filter(func(f: Variant) -> bool: return not is_instance_valid(f) or not (f as Foe).alive()).size(), hurt, used, took]
