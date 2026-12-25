extends Node
## How the planes fly to the circle (AIM), and how the gunship and the bomber hold their course while the player shoots:
## res://dev/look_aim.tscn [-- --only merlin]. For each: how long until the nose is on a point 90 degrees to the side, behind, above and
## below; how far it overshoots; how still it then holds.


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var only: String = a[a.find("--only") + 1] if a.has("--only") else ""
	Snd.deaf = true
	Snd.opt.steer = 3
	add_child(Snd.new())
	for p: Dictionary in Planes.fleet([]):
		if only != "" and p.id != only:
			continue
		seed(4)
		var g := Game.new()
		g.plane = p
		add_child(g)
		g.begin(Sorties.FREE)
		var line := ""
		for t: Array in [["90 right", 90.0, 0.0], ["45 left", -45.0, 0.0], ["behind", 178.0, 0.0], ["up 60", 0.0, 60.0], ["down 40", 0.0, -40.0], ["5 right", 5.0, 0.0], ["8 up 8 left", -8.0, 8.0]]:
			g.player.position = Vector3(5920, 1800, 6992)
			g.player.speed = float(p.cruise) * 1.15
			g.player.face(Vector3.FORWARD)
			g.player.lever = 0.9
			g.player.rpm = 0.9
			g.aim.reset()
			for i in 60:
				_go(g)
			var way := Basis(Vector3.UP, deg_to_rad(-float(t[1]))) * Basis(Vector3.RIGHT, deg_to_rad(float(t[2])))
			g.aim.look_at_dir(-way.z)
			var on := -1.0
			var over := 0.0
			var last := 0.0
			var most := 0.0
			for i in 1800:
				_go(g)
				var off := rad_to_deg((-g.player.att.z).angle_to(g.aim.dir()))
				most = maxf(most, g.player.gee)
				if on < 0.0 and off < 2.0:
					on = i / 60.0
				elif on >= 0.0 and i / 60.0 < on + 4.0:
					over = maxf(over, off)
				if i > 1500:
					last = maxf(last, off)
				if on >= 0.0 and i / 60.0 > on + 4.0 and i < 1500:
					break
			line += "  %s: %.1f s, then %.1f off, %.1f G" % [t[0], on, over, most]
		print("AB %-10s %s" % [p.name, line])
		if p.has("seats"):
			g.player.position = Vector3(5920, 1000, 8400)
			g.player.speed = p.cruise
			g.player.face(Vector3.FORWARD)
			g.goal_of = ""
			g.seats.sit(p.seats[0])
			g.seats.hub = Vector3(5920, 9, 6992)
			g.seats.spot = g.seats.hub
			for i in 7200:
				_go(g)
				if i % 600 == 0:
					var flat := Vector2(g.player.position.x - 5920, g.player.position.z - 6992).length()
					print("AB   %s %3d s: %4d m from the middle, %4d m high, %3d m/s, bank %3d, %.1f G, stalled %s, lever %.1f thrust %.2f" % [g.seats.at, i / 60, int(flat), int(g.player.position.y), int(g.player.speed), int(rad_to_deg(g.player.bank)), g.player.gee, g.player.stalled, g.player.lever, g.player.thrust])
		g.queue_free()
		await get_tree().process_frame
	get_tree().quit()


func _go(g: Game) -> void:
	g.hull = 100.0
	g.state = "fly"
	g._fly(1.0 / 60.0)
	g.seats.tick(1.0 / 60.0)
