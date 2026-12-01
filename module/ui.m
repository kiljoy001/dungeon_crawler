include "draw9.m";
include "explore.m";

Ui: module
{
	PATH: con "/dis/lib/vault/ui.dis";

	# Direction indices for the D-pad and map deltas.
	UP, RIGHT, DOWN, LEFT: con iota;

	Rect: adt
	{
		x, y, w, h: int;
	};

	Layout: adt
	{
		w, h, landscape: int;
		header, map, panel: Rect;
		cell, mx, my: int;	# map cell size and origin
		dpad: array of Rect;	# UP, RIGHT, DOWN, LEFT
		party, bag, menu: Rect;
	};

	Title: adt
	{
		w, h: int;
		title, subtitle: Rect;
		rows: array of Rect;	# New run, Continue, About
	};

	exploreLayout:	fn(w, h, cols, rows: int): ref Layout;
	titleLayout:	fn(w, h: int): ref Title;

	drawTitle:	fn(b: ref Draw9->Batch, t: ref Title);
	drawExplore:	fn(b: ref Draw9->Batch, l: ref Layout, w: ref Explore->Walk);
};
