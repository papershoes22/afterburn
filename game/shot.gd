class_name Shot
extends RefCounted
## One bullet.

var pos := Vector3.ZERO
var vel := Vector3.ZERO
var life := 1.0
var mine := true
var dmg := 4.0
var col := Color(1.0, 0.9, 0.4)
var fat := 0.5
var tall := 12.0
var credit := true                # counts as the player's own
var counts := true                # ... and for the accuracy (the tail gunner's do not)
var by := ""                      # who fired it (for balancing)
