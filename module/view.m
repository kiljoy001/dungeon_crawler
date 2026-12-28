include "draw9.m";
include "data.m";
include "room.m";

View: module
{
	PATH: con "/dis/lib/vault/view.dis";

	# Fixed-point subcell scale.  One map cell is S units.
	S:	con 1024;
	# tan(half field of view) * S, for a 66-degree horizontal view.
	K:	con 665;
	MAXDEPTH:	con 6;

	Ray: adt
	{
		dist: int;	# subcell units along the view axis; 0 = open
		side: int;	# 0 = x-face (east/west), 1 = y-face (north/south)
		cell: int;	# map character, 0 when the ray ran out
		mx, my, u: int;	# wall cell and coordinate along the face
	};

	Scene: adt
	{
		vw, vh: int;
		cols, focal, horizon, maxdepth: int;
	};

	Prop: adt
	{
		kind: string;	# chest, chest-open, stairs, guardian, boss, npc
		depth, sx, y, scale: int;
	};

	scene:		fn(vw, vh, maxdepth: int): ref Scene;
	cast:		fn(w: ref Explore->Walk, col: int, s: ref Scene): ref Ray;
	shade:		fn(color, dist, maxdepth: int): int;
	strip:		fn(s: ref Scene, dist, col: int): (int, int, int, int);
	project:	fn(s: ref Scene, w: ref Explore->Walk, tx, ty: int):
			(int, int, int, int);
	projectpoint:	fn(s: ref Scene, w: ref Explore->Walk, wx, wy, wz: int):
			(int, int, int, int);
	props:		fn(s: ref Scene, w: ref Explore->Walk, npcid: string):
			list of ref Prop;
	draw:		fn(b: ref Draw9->Batch, x, y, w, h: int,
			walk: ref Explore->Walk, cat: ref Data->Catalog, ms: int);
	automap:	fn(b: ref Draw9->Batch, x, y, w, h: int,
			walk: ref Explore->Walk);
	# After a turn on the spot: only the party's mark and what is under it.
	automapturn:	fn(b: ref Draw9->Batch, x, y, w, h: int,
			walk: ref Explore->Walk);
};
