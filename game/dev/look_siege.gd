extends Node
## Do the waves work in another town than Port Vesper, or round a base? res://dev/look_siege.tscn -- [--at command] [--waves 4]: raises that base, starts a
## siege in its middle without a pilot, and says who came, whether they move, and whether anybody got stuck in a house or in the sea.


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var arg := func(k: String, d: String) -> String: return a[a.find(k) + 1] if a.has(k) else d
	Snd.deaf = true
	add_child(Snd.new())
	seed(int(arg.call("--seed", "4")))
	var g := Game.new()
	add_child(g)
	g.begin(Sorties.LIST.find_custom(func(s: Dictionary) -> bool: return s.id == "free"))
	g.steps = []
	var where: String = arg.call("--at", "command")
	var c := g.place_of(where)
	if FileAccess.file_exists("res://data/%s.json" % where):
		g.town.raise_city(c, where)
	else:
		g.town.raise(Bases.around(where, c, []), c)
	g.siege.start(c)
	print("AB %s: %d buildings, its own way through: %s" % [where, g.town.blocks.size(), not g.siege.streets])
	for n in int(arg.call("--waves", "4")):
		g.siege.next()
		var was := {}
		var far := {}
		for i in 3000:
			g.hull = 100.0
			g.state = "fly"
			g.player.position = c + Vector3(0, 1500, 0)
			g.siege.tick(1.0 / 60.0)
			g._foes(1.0 / 60.0)
			g.machines.tick(1.0 / 60.0)
			g.town.tick(1.0 / 60.0)
			g.strike.tick(1.0 / 60.0)
			for f in g.foes:
				if f.tag == "siege":
					if was.has(f):
						far[f] = float(far.get(f, 0.0)) + f.position.distance_to(was[f])
					was[f] = f.position
			if i % 60 == 0:
				await get_tree().process_frame
		var stuck := 0
		var wet := 0
		var still := 0
		for f in g.foes:
			if f.tag != "siege" or f.kind != "bot":
				continue
			stuck += int(g.town.inside(f.position + Vector3.UP * 2.0) != null)
			wet += int(World.land(f.position.x, f.position.z) < 0.0)
			still += int(float(far.get(f, 0.0)) < 15.0)
		print("AB wave %d, %s: %s | on the ground: in a house %d, in the water %d, never moved %d" % [g.siege.wave, g.siege.title, g.siege.who(), stuck, wet, still])
		for f: Foe in g.foes.duplicate():
			if f.tag == "siege":
				g.drop(f)
		g.siege.later.clear()
	get_tree().quit()
