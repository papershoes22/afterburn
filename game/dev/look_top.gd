extends Node
## The overhead view keeps the height by itself: from many places, heights and speeds, does it ever fly into the ground?
## (tools/run.sh 200 640 400 res://dev/look_top.tscn --)


func _ready() -> void:
	Snd.deaf = true
	var lost := 0
	var n := 0
	for id: String in ["merlin", "albatross", "shrike"]:
		for i in 40:
			seed(i * 7 + 1)
			var g := Game.new()
			g.plane = Planes.find(id)
			add_child(g)
			g.begin(-1)
			g.skill = 0.0
			g.safe = 1e9
			var p := g.player
			var a := randf() * TAU
			p.position = Vector3(cos(a), 0, sin(a)) * randf_range(500.0, 5000.0)
			p.position.y = World.solid_y(p.position.x, p.position.z) + [250.0, 900.0, 2500.0, 6000.0][i % 4]
			p.speed = [130.0, 220.0, 300.0][i % 3]
			p.face(Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU))
			p.lever = [0.35, 0.7, 1.0][i % 3]
			g.view = "top"
			var least := 1e9
			for f: Foe in g.foes.duplicate():
				g.drop(f)
			for k in 60 * 50:
				g.step_t = 0.0
				g.pad.steer = Vector2.from_angle(k * 0.004 + i) if i % 2 == 0 else Vector2.ZERO
				g.tick(1.0 / 60.0)
				least = minf(least, p.position.y - World.floor_y(p.position.x, p.position.z))
				if g.state != "fly":
					break
			n += 1
			if g.state != "fly":
				lost += 1
				print("AB %s start %d: %s at %.0f m/s, %s" % [id, i, g.state, p.speed, g.hurt_by])
			g.free()
	print("AB overhead: %d flights of 50 s, %d into the ground" % [n, lost])
	get_tree().quit()
