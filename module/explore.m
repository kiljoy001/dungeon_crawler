Explore: module
{
	PATH: con "/dis/lib/vault/explore.dis";

	BLOCKED, MOVED, CHEST, FIXED, BOSS, STAIRS, ENCOUNTER: con iota;

	Floor: adt
	{
		id, name: string;
		depth, width, height, rate, calm: int;
		encounters: list of (string, int);
		fixedgroup: string;
		chests: list of (int, string);
		boss, map: string;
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
		x, y: int;
		state: ref FloorState;
		steps, calm: int;
	};

	Step: adt
	{
		kind, index, count: int;
		item, encounter: string;
	};

	new:	fn(f: ref Floor): ref Walk;
	newat:	fn(f: ref Floor, x, y: int): ref Walk;
	newstate:	fn(f: ref Floor, st: ref FloorState, x, y, steps, calm: int): ref Walk;
	descend:	fn(w: ref Walk, next: ref Floor): ref Walk;
	move:	fn(w: ref Walk, dx, dy: int, roll: int): ref Step;
	markbattle:	fn(w: ref Walk, index: int, won: int);
	markboss:	fn(w: ref Walk, won: int);
};
