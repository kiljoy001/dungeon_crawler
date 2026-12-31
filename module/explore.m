Explore: module
{
	PATH: con "/dis/lib/vault/explore.dis";

	BLOCKED, MOVED, CHEST, FIXED, BOSS, STAIRS, ENCOUNTER, TOWN, EXIT, SHOP, REST, GATE,
	TRAP, SHRINE, FOUNTAIN, SECRET, LEVER, CLIMB, DEEPPORTAL, NOTICE, BOARD, LOST, DOOR, SPIN, QUEST, UPSTAIR: con iota;
	NORTH, EAST, SOUTH, WEST: con iota;

	Floor: adt
	{
		id, name: string;
		depth, width, height, rate, calm: int;
		encounters: list of (string, int);
		fixedgroup: string;
		chests: list of (int, string);
		boss, map: string;
		material: string;
		lightcolor, lightpower, lightrange, ambient, fog, roomseed: int;
		outdoor: int;
		levels: array of ref Level;	# nil for a floor of one
	};

	# A floor may have levels one over the other, set side by side on its map:
	# '(' is the foot of a ladder up, ')' the head of one down, and 'o' the open
	# air of a hall on a level below.  A level is the cells x, y, w by h of the
	# map, and lies over the ground (the first of them) from the cell gx, gy.
	Level: adt
	{
		x, y, w, h, gx, gy: int;
	};

	FloorState: adt
	{
		id: string;
		seen: array of string;	# one row per cell; ' ' unseen
		opened: list of int;	# chest cell indices
		cleared: list of int;	# fixed-battle indices won
		bossdone: int;
	};

	Walk: adt
	{
		f: ref Floor;
		rows: array of string;
		x, y, facing: int;
		state: ref FloorState;
		steps, calm: int;
	};

	Step: adt
	{
		kind, index, count: int;
		item, encounter: string;	# BLOCKED's item says by what: hollow, gate, oneway, door, person
	};

	new:	fn(f: ref Floor): ref Walk;
	newat:	fn(f: ref Floor, x, y: int): ref Walk;
	newstate:	fn(f: ref Floor, st: ref FloorState, x, y, facing,
			steps, calm: int): ref Walk;
	descend:	fn(w: ref Walk, next: ref Floor): ref Walk;
	deltas:	fn(facing: int): (int, int);
	# A great hall's gallery is a strip of 'r' a storey up along its back wall.
	ledge:	fn(a, b, dy: int): int;	# no walking from cell a to cell b
	raised:	fn(rows: array of string, x, y: int): int;	# a cell of a gallery
	level:	fn(f: ref Floor, x, y: int): int;	# 1 is the level the stair comes to
	ground:	fn(f: ref Floor, x, y: int): (int, int);	# the ground's cell under a cell
	onlevel:	fn(f: ref Floor, level, gx, gy: int): (int, int);	# a level's cell over the ground's, or -1
	ladder:	fn(f: ref Floor, x, y: int): (int, int);	# the other end of a ladder between levels, or -1
	overlooks:	fn(rows: array of string, x, y: int): int;	# at the rail of a hall below
	faceopen:	fn(w: ref Walk): int;
	turnleft:	fn(w: ref Walk): int;
	turnright:	fn(w: ref Walk): int;
	forward:	fn(w: ref Walk, roll: int): ref Step;
	back:	fn(w: ref Walk, roll: int): ref Step;
	move:	fn(w: ref Walk, dx, dy: int, roll: int): ref Step;
	search:	fn(w: ref Walk): ref Step;
	isopened:	fn(w: ref Walk, index: int): int;
	isshut:	fn(w: ref Walk, x, y: int): int;
	oneway:	fn(c: int): int;
	indark:	fn(w: ref Walk): int;
	chance:	fn(rate, calm, steps: int): int;
	ismaze:	fn(f: ref Floor): int;
	leversleft:	fn(w: ref Walk): int;
	leakcount:	fn(w: ref Walk): int;
	leakpos:	fn(w: ref Walk, k: int): (int, int);
	activate:	fn(w: ref Walk): ref Step;
	markbattle:	fn(w: ref Walk, index: int, won: int);
	markboss:	fn(w: ref Walk, won: int);
};
