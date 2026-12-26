extends Node
## What the ground does to defenses, on all fifteen islands: from how many sides ships can land, whether command finds a place for everything, how much
## of each way in its guns see, and whether the big rocket's platforms have water. res://dev/look_cover.tscn (no picture needed: --headless)


func _ready() -> void:
	add_child(World.new())
	await get_tree().process_frame
	_water()
	var bad := 0
	for site: String in Isles.NAMES:
		var w := Isles.fresh(1, 5)
		w.d.isles[0].site = site
		var from := Time.get_ticks_msec()
		var ways := Cover.ways(site)
		var ways_ms := Time.get_ticks_msec() - from
		from = Time.get_ticks_msec()
		w.d.isles[0].posts = []
		for k: String in Supply.ORDER:
			for n in int(Supply.KINDS[k].most):
				w.d.isles[0].posts.append([k, 0, 0])
		from = Time.get_ticks_msec()
		var all := Cover.posts(w, 0)
		var slots_ms := Time.get_ticks_msec() - from
		var close := 0
		var wrong := []
		for i in all.size():
			for j in i:
				close += int((all[i][1] as Vector2).distance_to(all[j][1]) < float(Supply.KINDS[all[i][0]].size) + float(Supply.KINDS[all[j][0]].size))
			var why := Cover.why_not(site, all[i][0], all[i][1], all.slice(0, i) if not all[i][1] in Orders.FLAK else [])
			if why != "" and not all[i][1] in Orders.FLAK:
				wrong.append("%s: %s" % [all[i][0], why])
		var guns := all.filter(func(p: Array) -> bool: return p[0] == "coast").map(func(p: Array) -> Vector2: return p[1])
		var fire := []
		for v: Array in ways:
			if Cover.under_fire(site, v, guns) < Cover.HELD_S:
				wrong.append("no gun sees who comes from %d deg" % roundi(rad_to_deg((v[0] as Vector2).angle())))
			fire.append("%d deg, beach at %d m, water to %d: 1 gun %d s, all %d s" % [roundi(rad_to_deg((v[0] as Vector2).angle())), v[1], v[2], Cover.under_fire(site, v, guns.slice(0, 1)), Cover.under_fire(site, v, guns)])
		from = Time.get_ticks_usec()
		if not guns.is_empty():
			Cover.fan(Cover.middle(site), guns[0], "coast", Cover.SHIP, 120, 40.0)
		var fan_ms := (Time.get_ticks_usec() - from) / 1000.0
		from = Time.get_ticks_msec()
		var sea := Cover.launch_sea(Cover.middle(site))
		var sea_ms := Time.get_ticks_msec() - from
		var fault := close > 0 or not wrong.is_empty() or sea == Vector3.INF
		bad += int(fault)
		print("COVER %-12s %s ways %d (%d ms) slots %d ms fan %.1f ms  too close: %d  wrong: %s  rocket %s (%d ms)" % [site, "LOOK" if fault else "ok  ", ways.size(), ways_ms, slots_ms, fan_ms, close, wrong,
			"%.1f km away" % (((sea + Trident.BASE - Cover.middle(site)) * Vector3(1, 0, 1)).length() / 1000.0) if sea != Vector3.INF else "NOWHERE", sea_ms])
		for f: String in fire:
			print("COVER      ", f)
	bad += _proofs()
	print("COVER islands with something to look at: %d of %d" % [bad, Isles.NAMES.size()])
	get_tree().quit()


## What once was wrong: guns that move when one is lost, a factory that comes back on top of a gun, guns inside our own hangars.
func _proofs() -> int:
	var wrong := 0
	for site: String in Isles.NAMES:
		var w := Isles.fresh(1, 5)
		var q: Dictionary = w.d.isles[0]
		q.site = site
		q.works = 1
		q.posts = [["flak", 0, 0], ["flak", 0, 0], ["coast", 0, 0], ["flak", 0, 0], ["power", 0, 0]]
		Cover.settle(w, 0)
		var was := Cover.posts(w, 0).map(func(p: Array) -> Vector2: return p[1])
		q.posts.remove_at(1)
		was.remove_at(1)
		var ok := Cover.posts(w, 0).map(func(p: Array) -> Vector2: return p[1]) == was
		var hall: Array = Cover.gear(w, 0).filter(func(s: Array) -> bool: return s[0] == "works")
		q.works = 2
		ok = ok and Cover.gear(w, 0).all(func(s: Array) -> bool: return s[0] != "works")
		if not hall.is_empty():
			ok = ok and Cover.why_not(site, "flak", Vector2(hall[0][1], hall[0][2]), []) != ""
		for b: Array in Stage.SHEDS:
			ok = ok and Cover.why_not(site, "coast", Vector2(b[0], b[1]), []) != ""
		if not ok:
			wrong += 1
			print("COVER WRONG on %s" % site)
	return wrong


## Between how many neighbours is there open water for a convoy? (Where there is none, it flies.)
func _water() -> void:
	var seas := 0
	var pairs := 0
	var slowest := 0
	for n in 40:
		var v := Isles.fresh(1, n * 31 + 2)
		for l: Array in v.d.links:
			var a := Stage.site_at(v.d.isles[int(l[0])].site)
			var from := Time.get_ticks_msec()
			pairs += 1
			seas += int(not Convoy.lane(a, World.near(Stage.site_at(v.d.isles[int(l[1])].site), a)).is_empty())
			slowest = maxi(slowest, Time.get_ticks_msec() - from)
	print("COVER open water for a convoy: %d of %d pairs of islands, found in at most %d ms" % [seas, pairs, slowest])
