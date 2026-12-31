# The people who go about the town, or are lost below it: where each is, and the
# errand they are on.
# They walk a cell at a beat, stand a while where they were going, and stop for
# the party when it comes near.
Folk: module
{
	PATH: con "/dis/lib/vault/folk.dis";

	BEAT: con 2400;		# ms to a cell

	Walker: adt
	{
		look, x, y: int;
		dir: int;		# the way they came to this cell, as 'n'; 'o' for standing,
				# or what one who is lost does meanwhile: see lost
		face: int;		# the way they last went, and look
		stay: int;		# beats they stand yet
		balked: int;		# beats they have been kept from going on
		stops: list of string;
		bound: string;		# where they are going, or are
		path: list of (int, int);
	};

	Street: adt
	{
		rows: array of string;
		w, h: int;
		spots: list of (string, int, int);
		shut: list of (int, int);	# where others stand all day
		who: array of ref Walker;
		rng: ref Rng->State;
		astray: int;		# they are lost, and not about any errand
	};

	# rows is the town's map; stops are the spots each goes to, by name, and
	# looks how each is drawn.  None begins beside the party, at px, py.
	start:	fn(rows: array of string, spots: list of (string, int, int), shut: list of (int, int),
			looks: array of int, stops: array of list of string, seed: big, px, py: int): ref Street;
	# One beat, with the party at px, py: whether any of them moved or stopped.
	beat:	fn(st: ref Street, px, py: int): int;
	# The one within a step of the party, whom it faces before others; -1 for none.
	near:	fn(st: ref Street, px, py, fx, fy: int): int;
	# The party has come from ox, oy to where it is: whoever was there
	# changes places with it.  Their number, or -1.
	giveway:	fn(st: ref Street, px, py, ox, oy: int): int;
	# Somebody lost on a floor, looking as look: they go round and round one
	# part of it, NEAREST to FURTHEST steps from the party when it comes, and
	# when they stop they look about (k), feel along the wall (h), crouch over
	# their tracks (c) or sit down (i).  nil when the floor has no room for it.
	NEAREST: con 5;
	FURTHEST: con 16;
	lost:	fn(rows: array of string, shut: list of (int, int), look: int, seed: big, px, py: int): ref Street;
	# Whether the party, beside them, is where they are not looking.
	behind:	fn(w: ref Walker, px, py: int): int;
	# They have seen the party, or jump at it (j), and stay where they are.
	meet:	fn(w: ref Walker, px, py, jump: int);
	# "place walk:0:2:n 4 7 4 7": number, look, way, and the cell.
	lines:	fn(st: ref Street): string;
};
