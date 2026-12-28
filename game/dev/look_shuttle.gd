extends Node
## The small shuttle's way home, flown by the test pilot in every way of steering, without a picture and as fast as it goes. What comes of it, one line each:
## tools/run.sh 300 640 400 --headless res://dev/look_shuttle.tscn -- [--from fire] [--ways 0,1,2,3] [--misses -700,0,400] [--times 2] [--lazy] [--clumsy] [--log]
## --from: glide (only the last twenty kilometers), fire (from the edge of the air), turn (from before the engine), orbit, ride (all of it, on top of TRIDENT).

const DT := 1.0 / 60.0

var a: PackedStringArray


func _arg(k: String, d: String) -> String:
	return a[a.find(k) + 1] if a.has(k) else d


func _ready() -> void:
	a = OS.get_cmdline_user_args()
	Main.args = PackedStringArray(["--bot", "--plane", "x37b"])
	Snd.deaf = true
	add_child(Snd.new())
	var from := _arg("--from", "fire")
	for miss: String in _arg("--misses", "0").split(","):
		for way: String in _arg("--ways", "0,1,2,3").split(","):
			for n in int(_arg("--times", "1")):
				await _fly(from, int(way), float(miss), n)
	get_tree().quit()


func _fly(from: String, way: int, miss: float, n: int) -> void:
	seed(n * 13 + way)
	var m := Main.new()
	m.sv = SubViewport.new()
	add_child(m.sv)
	var b: RefCounted = (load("res://dev/bot.gd") as GDScript).new(m)
	b.started = true
	Snd.opt.steer = way                               # (he has chosen the circle for himself)
	Main.by_pad = true
	b.o["miss"] = str(miss)
	for k: String in ["lazy", "clumsy", "log"]:
		if a.has("--" + k):
			b.o[k] = "1"
	if from != "ride":
		b.o["at"] = from
	var g := Game.new()
	g.plane = Planes.find("x37b")
	m.sv.add_child(g)
	var which := 0
	while Sorties.LIST[which].id != "shuttle":
		which += 1
	g.begin(which)
	g.jets = 1
	var lost := ""
	var i := 0
	var worst := 0.0
	var brakes := 0
	var top := -9999.0
	var low := 9999.0
	while i < 60 * 1500 and not g.state in ["won", "lost"]:
		b.play(g, DT)
		if from == "fire" and i == 0:                 # as if the engine had burned so many km too early or too late
			g.kit.miss_from = miss
			g.kit.burnt = 1.0
		if g.state == "crash" and lost == "":
			lost = "LOST: %s at %d m, %.1f km from the runway, %d m/s, %d km off" % [", ".join(PackedStringArray(g.hurt_by.keys())), int(g.wreck.y), Vector2(g.wreck.x - g.field.x, g.wreck.z - g.field.z).length() / 1000.0, int(g.player.speed), int(g.kit.too_far()) if g.kit.act == "down" else 0]
		if g.kit.act == "glide" and not g.player.wheels and g.state == "fly":
			top = maxf(top, g.kit.over_path())
			low = minf(low, g.kit.over_path())
			brakes += int(g.player.brake)
		worst = maxf(worst, g.player.gee)
		g.tick(DT)
		i += 1
		if i % 240 == 0:
			await get_tree().process_frame
	var p := g.player
	var end := lost if lost != "" else ("home" if g.kit.home else "NOT HOME (%s %s)" % [g.state, g.kit.act])
	print("AB %-5s %-8s miss %5d #%d: %s" % [from, ["simple", "assisted", "full", "aim"][way], int(miss), n, end])
	print("AB       %d s, hottest %d C, hull %d%%, in the ring %d%%, gates %d m above to %d below, air brake %d s, %.1f g, down at %.1f m/s, %d m beside the middle, stands %d m from it" % [int(g.clock), int(g.kit.hottest),
		int(100.0 * g.hull / float(g.plane.hull)), int(100.0 * g.kit.good / maxf(g.kit.all, 0.1)), int(top), int(-low), brakes / 60, worst, g.kit.touched, int(p.position.x - g.field.x), int(absf(p.position.z - g.field.z))])
	m.sv.queue_free()
	m.free()
	await get_tree().process_frame
