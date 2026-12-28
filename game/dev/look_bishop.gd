extends Node
## Does Bishop stay out of the water and the hills? res://dev/look_bishop.tscn, without a picture. He never crashes, so nothing else would tell. He hunts fighters and landing ships over the sea and between
## the hills of an island, as he does when the player is at a gun: how low he gets, and how often he is under it.

const DT := 1.0 / 60.0


func _ready() -> void:
	Snd.deaf = true
	add_child(Snd.new())
	var w := World.new()                              # (it reads where everything is)
	add_child(w)
	w.queue_free()
	for place: Array in [["over the sea", World.sites.sea[0]], ["over Haven", World.sites.field]]:
		for what: Array in [["ships", 5, 0], ["fighters", 0, 4], ["both", 4, 3]]:
			_hunt(place[0], Vector3(place[1][0], 0, place[1][1]), what[0], what[1], what[2])
	get_tree().quit()


func _hunt(where: String, at: Vector3, what: String, ships: int, jets: int) -> void:
	var under := 0
	var dips := 0
	var least := 1e9
	var secs := 0.0
	for s in 6:
		seed(s + 3)
		var g := Game.new()
		add_child(g)
		g.begin(-1)
		g.steps = []
		g.sortie = 0
		g.safe = 1e9
		g.middle = at
		for f in g.foes.duplicate():
			g.drop(f)
		var b := g.spawn("bishop", at + Vector3(0, 420, 900), Vector3.FORWARD)
		b.side = 0
		var was := false
		for i in int(150.0 / DT):
			g.player.position = at + Vector3(0, 900, 0)      # (he only has to be somewhere)
			g.player.speed = g.player.cruise
			if i % 120 == 0:
				var left := [g.foes.filter(func(f: Foe) -> bool: return f.type == "lander" and f.alive()).size(), g.foes.filter(func(f: Foe) -> bool: return f.type == "viper" and f.alive()).size()]
				if left[0] < ships:
					g.spawn("lander", g._sea_spot(at, 900.0, i / 120), Vector3.RIGHT)
				if left[1] < jets:
					g.spawn("viper", at + Vector3(randf_range(-900, 900), randf_range(150, 700), randf_range(-900, 900)), Vector3.BACK)
			g.tick(DT)
			var h := b.position.y - World.floor_y(b.position.x, b.position.z)
			least = minf(least, h)
			under += int(h < 1.5)
			dips += int(h < 1.5 and not was)
			was = h < 1.5
			secs += DT
		g.free()
	print("AB %-12s %-8s: lowest %6.1f m, under it %d times, %.1f s of %d" % [where, what, least, dips, under * DT, int(secs)])
