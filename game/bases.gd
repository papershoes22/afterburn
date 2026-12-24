class_name Bases
## The enemy's bases: what stands where. [what, metres east, metres south, turned by (radians, to the left)]. The ground they stand on, with
## its roads and fences, is a model of its own (yard_... in tools/buildings.py) laid out in the same numbers.

const EAST := -1.5708
const WEST := 1.5708

const DEPOT := [["tank", -150, -90], ["tank", -88, -96], ["tank", 88, -84], ["tank", 150, -90], ["tank", -150, 66], ["tank", -88, 60], ["tank", 92, 72], ["tank", 154, 66],
	["shed", -34, -52, 1.57], ["pump", 36, -30], ["store", -30, 152, 1.57], ["barracks", 90, 146], ["barracks", 118, 146],
	["flak", -190, -180], ["flak", 190, -176], ["flak", -96, 176]]

const WORKS := [["works", 0, 0], ["bunker", -150, 150, 0.4], ["bunker", 158, 130, -0.5], ["bunker", 10, -168], ["store", -150, -70], ["pump", -150, 0, 1.57], ["barracks", 160, -84], ["barracks", 190, -84],
	["tank", 150, -160], ["flak", -200, -110], ["flak", 200, -150], ["flak", -90, 200], ["flak", 110, 200], ["sam", -196, 20], ["sam", 190, 14]]

const AIRBASE := [["runway", 0, -344], ["runway", 0, -172], ["runway", 0, 0], ["runway", 0, 172], ["runway", 0, 344],
	["parked", 108, -290, WEST], ["parked", 108, -215, WEST], ["parked", 108, -140, WEST], ["parked", 108, -40, WEST], ["parked", 108, 35, WEST], ["parked", 108, 110, WEST], ["parked", 108, 215, WEST],
	["shed", -100, -190, EAST], ["shed", -100, -20, EAST], ["shed", -100, 150, EAST], ["tower", -96, 66, EAST], ["barracks", -106, -112], ["barracks", -78, -112],
	["flak", 130, -390], ["flak", -120, -360], ["flak", 134, 330], ["flak", -124, 350]]

const AIRSTRIP := [["runway", 0, -344], ["runway", 0, -172], ["runway", 0, 0], ["runway", 0, 172], ["runway", 0, 344],
	["tower", 112, 0, WEST], ["jet", 104, -108, WEST], ["jet", 104, -80, WEST], ["jet", 104, -52, WEST], ["jet", 104, 52, WEST], ["jet", 104, 80, WEST], ["jet", 104, 108, WEST],
	["shed", 118, -180, WEST], ["shed", 118, 180, WEST], ["barracks", -112, -90], ["barracks", -84, -90], ["barracks", -112, -20], ["store", -98, 60],
	["tank", -110, 130], ["tank", -110, 170], ["pump", -76, 150, 1.57], ["flak", -92, -300], ["flak", 104, -390], ["flak", 104, 390], ["flak", -92, 320], ["flak", -120, -190]]

const HARBOR := [["pens", 2, -130], ["dock", 64, 0], ["dock", 64, 151], ["crane", 22, -30], ["crane", 22, 62], ["crane", 22, 152],
	["store", -52, -18], ["store", -52, 56], ["store", -52, 130], ["tank", -132, -180], ["tank", -132, -138], ["tank", -132, -96], ["barracks", -122, 0], ["barracks", -122, 60], ["pump", -66, -180, 1.57],
	["flak", -132, -34], ["flak", 14, 212], ["flak", -60, -110], ["flak", -136, 196], ["sam", -128, 128]]

const POWER := [["turbines", 0, -20], ["cooler", -104, -118], ["cooler", -104, -58], ["cooler", -50, -130], ["grid", 108, -96, 1.57], ["store", -96, 34, 1.57], ["pump", -150, -10], ["barracks", 100, 120], ["barracks", 130, 120],
	["tank", 0, 130], ["tank", -40, 130], ["flak", -190, -190], ["flak", 186, -110], ["flak", 180, 180], ["flak", -160, 150], ["sam", -190, 30], ["sam", 190, 30]]

const COMMAND := [["hq", 0, -10], ["radome", -122, -96], ["radome", 126, -104], ["mast", 0, -156], ["barracks", -136, 20], ["barracks", -108, 20], ["barracks", -136, 90], ["barracks", -108, 90], ["bunker", -44, 190], ["bunker", 44, 190],
	["ammo", 126, -28, WEST], ["store", 126, 60], ["flak", -190, -170], ["flak", 190, -170], ["flak", -196, 100], ["flak", 196, 100], ["flak", 0, 206], ["sam", -190, -40], ["sam", 190, -20]]

const ROCKETS := [["rocket", -112, -70], ["rocket", 0, -136], ["rocket", 112, -70], ["bunker", -44, 14], ["store", -110, 130, 1.57], ["store", -40, 136, 1.57], ["tank", 112, 150], ["tank", 60, 2], ["pump", 160, 14], ["barracks", 176, 120],
	["flak", -190, -150], ["flak", 190, -150], ["flak", -60, -190], ["flak", 70, -196], ["flak", -190, 160], ["sam", -196, 10], ["sam", 192, -40]]

const ARSENAL := [["ammo", -132, -122], ["ammo", -44, -122], ["ammo", 44, -122], ["ammo", 132, -122], ["ammo", -132, -42], ["ammo", -44, -42], ["ammo", 44, -42], ["ammo", 132, -42], ["ammo", -132, 36], ["ammo", -44, 36], ["ammo", 44, 36], ["ammo", 132, 36],
	["store", -120, 146, 1.57], ["store", -46, 146, 1.57], ["barracks", 150, 146], ["tower", 26, 140], ["flak", -204, -190], ["flak", 204, -190], ["flak", -204, 120], ["flak", 204, 120], ["flak", 0, -196], ["sam", -200, -40], ["sam", 206, -40]]
