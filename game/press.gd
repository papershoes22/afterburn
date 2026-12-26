class_name Press
extends RefCounted
## Which buttons are down. Everything else asks here, not Input, for one reason: some programs turn a gamepad into a mouse and a keyboard at the
## same time (Steam does, for games it knows nothing about). Then a push of the right stick is also a mouse that moves, and the two pull at the
## same gun sight. So whoever has the pad in his hands gets the pad and nothing else: for GRACE seconds after its last sign of life mouse and
## keys don't count. (Not on a Steam Deck: the grips on its back can be set to keys, and its pads to a mouse.)

const GRACE := 2.0
const ALWAYS: Array[String] = ["map"]      # keys that count all the same: no program sends them by itself

static var pad_t := 99.0          # seconds since somebody touched the pad
static var deck := false


## Every action gets a twin that only the pad can press.
static func twins(keys: Dictionary, more: Array) -> void:
	deck = OS.get_environment("SteamDeck") == "1"
	for a: String in keys.keys() + more:
		if a in ALWAYS:
			continue
		InputMap.add_action("pad " + a, InputMap.action_get_deadzone(a))
		for e in InputMap.action_get_events(a):
			if e is InputEventJoypadButton or e is InputEventJoypadMotion:
				InputMap.action_add_event("pad " + a, e)


## Is the pad in his hands?
static func by_pad() -> bool:
	return pad_t < GRACE and not deck


static func heard(e: InputEvent) -> void:
	if e is InputEventJoypadButton or (e is InputEventJoypadMotion and absf((e as InputEventJoypadMotion).axis_value) > 0.2):
		pad_t = 0.0


static func _of(a: String) -> String:
	return a if not by_pad() or a in ALWAYS else "pad " + a


static func on(a: String) -> bool:
	return Input.is_action_pressed(_of(a))


static func hit(a: String) -> bool:
	return Input.is_action_just_pressed(_of(a))


static func strength(a: String) -> float:
	return Input.get_action_strength(_of(a))


static func axis(less: String, more: String) -> float:
	return Input.get_axis(_of(less), _of(more))
