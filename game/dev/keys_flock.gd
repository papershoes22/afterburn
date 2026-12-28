extends "res://dev/keys_rotors.gd"
## The part of the control test (keys.gd) about the ten planes with something of their own (kit.gd): --part flock, or --part flock --only cormorant,kite.
## Each has a file of its own beside this one, flock_NAME.gd, with a function run(k): k is this test (k.tap, k.check, k.wait, k._take, k.m.game ...).


func _flock() -> void:
	var only: PackedStringArray = Main.args[Main.args.find("--only") + 1].split(",") if Main.args.has("--only") else PackedStringArray()
	for id: String in Planes.SHOW:
		var path := "res://dev/flock_%s.gd" % id
		if not ResourceLoader.exists(path) or (not only.is_empty() and not id in only):
			continue
		print("AB ---- %s" % id)
		await (load(path) as GDScript).new().run(self)


## Damage by parts: --part wounds (keys_wounds.gd).
func _wounds() -> void:
	await (load("res://dev/keys_wounds.gd") as GDScript).new().run(self)
