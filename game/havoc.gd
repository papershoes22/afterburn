class_name Havoc
## How much of a mess there may be: every number that decides how many pieces fly, how long they stay and how far they are seen, in one
## place, so that a heavier or a lighter picture only has to change these.

# ---- broken buildings (rooms.gd, town.gd)
const PAGES := 24                 # room for so many times 65,536 rooms of damaged buildings (each 128 KB on the graphics chip)
const PIECES := 16                # parts of buildings that fall at the same time; what comes on top only makes dust
const PIECE_FROM := 7             # fewer rooms than this come down as rubble, not as a piece
const SPLIT := 3                  # a long building comes down in up to so many parts
const PIECES_SEEN := 2600.0       # further away than this (metres) nobody sees the difference
const HEAPS := 260                # so many heaps of rubble stay beside buildings that have lost a part
const BUSY := 2.4                 # milliseconds a frame for working out what breaks; the rest waits for the next one

# ---- what flies about (fx.gd)
const PUFFS := 9000               # smoke, fire, dust and sparks at the same time
const SHARDS := 2600              # bits of wall and metal
const SHARD_STAYS := Vector2(9.0, 22.0)      # and so many seconds they lie there
const TRACERS := 900
const RUBBLE := 1.0               # more or fewer bits for every hit
const DUST := 1.0

# ---- fires
const COLUMNS := 26               # so many big fires at once send up a column of smoke
const BURNING_SEEN := 14          # burning buildings that show flames at the same time
const BLASTS := 2                 # so many second explosions out of one building that comes down
