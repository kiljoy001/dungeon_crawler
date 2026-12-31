# The people who go about the town: where each is, and the errand they are on.
# They walk a cell at a beat, stand a while where they were going, and stop for
# the party when it comes near.
Folk: module
{
	PATH: con "/dis/lib/vault/folk.dis";

	BEAT: con 2400;		# ms to a cell

	Walker: adt
	{
		look, x, y: int;
		dir: int;		# the way they came to this cell, as 'n'; 'o' for standing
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
	# "place walk:0:2:n 4 7 4 7": number, look, way, and the cell.
	lines:	fn(st: ref Street): string;
};
