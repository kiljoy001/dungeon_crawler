include "explore.m";

Room: module
{
	PATH: con "/dis/lib/vault/room.dis";

	Torch: adt
	{
		x, y, face, seed: int;	# face points from the wall into the room
	};

	Beam: adt
	{
		x, y, along, seed: int;	# along 0 = east/west, 1 = north/south
	};

	Decor: adt
	{
		torches: list of ref Torch;
		beams: list of ref Beam;
		dustseed, dustcount: int;
	};

	generate:	fn(f: ref Explore->Floor, seed: int): ref Decor;
	flicker:	fn(seed, ms: int): int;
	dustpos:	fn(seed, i, ms, w, h: int): (int, int, int);
};
