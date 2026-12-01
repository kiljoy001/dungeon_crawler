include "draw9.m";
include "input.m";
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

	A_NONE, A_MOVE, A_PARTY, A_BAG, A_MENU, A_INSPECT: con iota;
	M_SAVE, M_LOAD, M_NEW, M_QUIT: con iota;

	Action: adt
	{
		kind, dx, dy: int;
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

	Menu: adt
	{
		w, h: int;
		header: Rect;
		rows: array of Rect;	# Save, Load, New run, Quit
	};

	exploreLayout:	fn(w, h, cols, rows: int): ref Layout;
	titleLayout:	fn(w, h: int): ref Title;
	menuLayout:	fn(w, h: int): ref Menu;
	menuAction:	fn(m: ref Menu, x, y: int): int;
	menuName:	fn(i: int): string;

	drawTitle:	fn(b: ref Draw9->Batch, t: ref Title);
	drawMenu:	fn(b: ref Draw9->Batch, m: ref Menu, selected: int);
	drawExplore:	fn(b: ref Draw9->Batch, l: ref Layout, w: ref Explore->Walk);
	exploreTap:	fn(l: ref Layout, w: ref Explore->Walk,
			ev: ref Input->Event, rng: ref Rng->State):
			(ref Action, ref Explore->Step);
};
