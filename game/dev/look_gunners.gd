extends Node
## PUFFIN's five gunners, without a picture: res://dev/look_gunners.tscn. It flies straight on, low and high, and so many fighters come for it. With the gunners and with nobody at the guns: how many are
## shot down, what is left of it, and how long it lives. -- --try 1.8/650,2.4/550 = with these guns instead (damage of a round / how far).

const DT := 1.0 / 60.0
const SECS := 80.0

var guns := Vector2.ZERO
var skill := 0.3


func _ready() -> void:
	Snd.deaf = true
	Snd.opt.steer = 0
	add_child(Snd.new())
	var a := OS.get_cmdline_user_args()
	if a.has("--try"):
		for q: String in a[a.find("--try") + 1].split(","):
			guns = Vector2(float(q.get_slice("/", 0)), float(q.get_slice("/", 1)))
			print("AB ---- %.1f a round, %d m" % [guns.x, int(guns.y)])
			for hard: float in [0.3, 0.6]:
				skill = hard
				for many: int in [1, 2, 4]:
					_fight("puffin", 300.0, many, false)
		get_tree().quit()
		return
	for who: String in ["puffin", "heron", "pelican"]:
		for high: float in [70.0, 900.0]:
			for many: int in [1, 2, 4]:
				for held: bool in ([false, true] if who == "puffin" else [false]):
					_fight(who, high, many, held)
	get_tree().quit()


func _fight(who: String, high: float, many: int, held: bool) -> void:
	var shot := 0
	var left := 0.0
	var lived := 0.0
	var lost := 0
	const SEEDS := 8
	for s in SEEDS:
		seed(s + 11)
		var g := Game.new()
		g.plane = Planes.find(who)
		add_child(g)
		g.begin(-1)
		g.steps = []
		g.sortie = 0
		g.safe = 0.0
		g.skill = skill
		g.jets = 1
		g.crew.hold = held
		if guns != Vector2.ZERO:
			g.plane = g.plane.duplicate(true)
			for seat: String in g.plane.crew:
				g.plane.crew[seat].dmg = guns.x
				g.plane.crew[seat].far = guns.y
		var sea: Array = World.sites.sea[0]
		var p := g.player
		p.position = Vector3(sea[0], high, sea[1])
		p.speed = p.cruise
		p.face(Vector3.FORWARD.rotated(Vector3.UP, s * 0.8))
		for f in g.foes.duplicate():
			g.drop(f)
		for i in many:
			var from := p.position + Vector3(sin(i * 1.9 + s), 0.12, cos(i * 1.9 + s)) * (1500.0 + i * 260.0)
			g.spawn("viper", from, (p.position - from).normalized())
		var t := 0.0
		while t < SECS and g.state == "fly":
			g.pad.steer = Vector2(0.0, clampf((maxf(high, World.floor_y(p.position.x, p.position.z) + high) - p.position.y) * 0.01 - p.vel.y * 0.03, -0.5, 0.8))
			g.tick(DT)
			t += DT
			if not g.foes.any(func(f: Foe) -> bool: return f.side == 1 and f.alive()):
				break
		lived += t
		lost += int(g.state != "fly")
		left += maxf(g.hull, 0.0) / float(g.plane.hull) if g.state == "fly" else 0.0
		shot += many - g.foes.filter(func(f: Foe) -> bool: return f.side == 1 and f.alive()).size()
		g.free()
	print("AB %-8s skill %.1f %4d m, %d fighters, %-15s shot down %.1f, lost %d of %d, hull left %3d%%, %.0f s" % [who, skill, int(high), many, "nobody at them:" if held else "gunners:", shot / float(SEEDS), lost, SEEDS, int(left * 100.0 / SEEDS), lived / SEEDS])
