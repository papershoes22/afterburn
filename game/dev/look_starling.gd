extends Node
## STARLING's flock (kit_starling.gd), without a picture: res://dev/look_starling.tscn [-- --fights]. Does it stay with him in a hard turn? How long does it need for one fighter, for four at once (beside it
## look_wing.tscn: GOSHAWK, OWL), for a flak gun and a boat, and how many birds does that cost? What does the wall catch? How long does a moment of thinking take?
## With a picture: --out DIR = the flock beside him, on somebody, round him, over a runway, at night. --look 2 = the graphics level.

const DT := 1.0 / 60.0

var g: Game


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	Snd.deaf = true
	Snd.opt.steer = 0
	add_child(Snd.new())
	if not a.has("--fights"):
		_stays()
		_costs()
	_fights()
	_melee()
	_ground()
	_wall()
	get_tree().quit()


func _begin(at := Vector3(5920, 1500, 6992)) -> Kit:
	if g:
		g.queue_free()
	seed(4)
	g = Game.new()
	g.plane = Planes.find("starling")
	add_child(g)
	g.begin(-1)
	g.steps = []
	g.sortie = 0
	g.safe = 1e9
	g.skill = 0.3
	g.player.position = at
	g.player.speed = g.player.cruise
	g.player.face(Vector3.FORWARD)
	g.player.wheels = false
	g.player.air_t = 9.0
	g.kit.again()
	return g.kit


func _go(secs: float, steer := Vector2.ZERO, each := Callable()) -> void:
	for i in int(secs / DT):
		g.pad.steer = steer
		g.tick(DT)
		if each.is_valid():
			each.call()


func _stays() -> void:
	for how: Array in [["straight on", Vector2.ZERO], ["a hard turn", Vector2(1, 0.2)], ["a climb", Vector2(0, 1)]]:
		var k := _begin()
		_go(3.0)
		var far := [0.0, 0.0, 999.0, 0]
		_go(8.0, how[1], func() -> void:
			for i in 60:
				if k.how[i] == 1:
					var d: float = (k.off[i] as Vector3).length()
					far[0] = maxf(far[0], d)
					far[1] += d
					far[3] += 1
					far[2] = minf(far[2], (g.player.frame.inverse() * (k.off[i] as Vector3) * Vector3(1, 1, 0)).length()))
		print("AB STARLING %s: %d there, %.0f m from him in the middle, %.0f at most, never nearer than %.0f m to the line he flies along" % [how[0], k.count(), far[1] / maxf(far[3], 1.0), far[0], far[2]])


func _costs() -> void:
	var k := _begin()
	_go(2.0)
	for what: String in ["with him", "on somebody", "a wall"]:
		if what == "on somebody":
			var f := g.spawn("destroyer", g.player.position + Vector3(0, 0, -3500), Vector3.FORWARD)
			f.hp = 1e9
			k._go_for(f)
			_go(1.5)
		if what == "a wall":
			k._wall()
			g.pad.trick_on = true
		var t := 0
		for i in 240:
			g.pad.trick_on = what == "a wall"
			g.tick(DT)
			var from := Time.get_ticks_usec()
			k.tick(DT)
			k.always(DT)
			t += Time.get_ticks_usec() - from
		print("AB STARLING thinking, %s: %.2f ms a moment, %d birds (%d out)" % [what, t / 240.0 / 1000.0, k.count(), k.count(2)])


func _fights() -> void:
	for what: String in ["viper", "hornet"]:
		var took := []
		var spent := 0
		for n in 8:
			var k := _begin()
			seed(100 + n)
			_go(2.0)
			var f := g.spawn(what, g.player.position + g.player.ahead() * 2600.0 + Vector3(600, 100, 0), Vector3.BACK)
			g.choice.who = f
			k.trick(false)
			var t := 0.0
			while is_instance_valid(f) and f.alive() and t < 60.0:
				_go(0.25)
				t += 0.25
				g.player.position = Vector3(5920, 1500, 6992)
				g.hull = 100.0
			took.append(t)
			spent += k.spent
		took.sort()
		print("AB STARLING against a %s: %.1f s in the middle (%.1f to %.1f), %.1f birds" % [what, took[4], took[0], took[7], spent / 8.0])


## Four of theirs at once, as in look_wing.tscn.
func _melee() -> void:
	for skill: float in [0.2, 0.45, 0.7]:
		var shot := 0
		var spent := 0
		var secs := 0.0
		for n in 6:
			var k := _begin()
			g.skill = skill
			seed(300 + n)
			_go(2.0)
			var all: Array[Foe] = []
			for i in 4:
				all.append(g.spawn("viper" if i < 3 else "hornet", Vector3(5920 + 300 * i, 1500, 3500), Vector3.BACK))
			for i in 120:
				var left := all.filter(func(f: Variant) -> bool: return is_instance_valid(f) and (f as Foe).alive())
				if left.is_empty():
					break
				if k.after == null:
					g.choice.who = left[0]
					k.trick(false)
				_go(0.5)
				secs += 0.5
				g.player.position = Vector3(5920, 1500, 6992)
				g.hull = 1e6
			spent += k.spent
			shot += all.filter(func(f: Variant) -> bool: return not is_instance_valid(f) or not (f as Foe).alive()).size()
		print("AB STARLING four at once, skill %.2f: %.1f of 4 shot down within a minute, %.0f s, %.0f birds" % [skill, shot / 6.0, secs / 6.0, spent / 6.0])


func _ground() -> void:
	for what: String in ["flak", "gun_truck", "gunboat", "destroyer", "strider"]:
		var k := _begin()
		_go(1.0)
		var at := g.field + Vector3(300, 0, -900) if not what in ["gunboat", "destroyer"] else g._sea_spot(g.middle + Vector3(3000, 0, 3000), 100.0, 0)
		at.y = World.floor_y(at.x, at.z)
		var f := g.spawn(what, at, Vector3.FORWARD)
		f.halt = 9999.0
		g.player.position = at + Vector3(0, 700, 2200)
		var t := 0.0
		while is_instance_valid(f) and f.alive() and t < 120.0:
			if k.after == null:
				g.choice.who = f
				k.trick(false)
			_go(0.5)
			t += 0.5
			g.player.position = at + Vector3(0, 700, 2200)
			g.hull = 100.0
		print("AB STARLING against a %s: %.0f s, %s, %d birds, %d left" % [what, t, "gone" if t < 120.0 else "still there", k.spent, k.count()])


## Missiles from all sides, and a gun behind him: with the wall and without.
func _wall() -> void:
	for on: bool in [false, true]:
		var k := _begin()
		_go(2.0)
		g.safe = 0.0
		var hurt := 0.0
		var fired := 0
		for i in 60 * 30:
			g.pad.trick_on = on
			if on and not k.walls:
				k.trick(true)
			if i % 120 == 60:
				var m := Missile.new()
				m.mine = false
				m.by = "test"
				m.target = g.player
				m.position = g.player.position + Vector3(900, 100, 0).rotated(Vector3.UP, i)
				m.vel = (g.player.position - m.position).normalized() * 300.0
				g.rockets.append(m)
				g.add_child(m)
				fired += 1
			if i % 12 == 0:
				var s := Shot.new()
				s.mine = false
				s.by = "test"
				s.pos = g.player.position + g.player.frame.z * 420.0 + Fx.anywhere() * 3.0
				s.vel = g.player.vel - g.player.frame.z * 900.0
				s.life = 1.0
				s.dmg = 2.0
				g.shots.append(s)
			var was := g.hull
			g.tick(DT)
			hurt += maxf(was - g.hull, 0.0)
			g.hull = g.plane.hull
			g.state = "fly"
		print("AB STARLING %s: %d of %d missiles caught, %.0f of the hull lost in 30 s, %d birds left" % ["with the wall" if on else "without it", k.caught, fired, hurt, k.count()])
