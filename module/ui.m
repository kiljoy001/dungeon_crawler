# Include Draw9, Input, Explore and Data before this file.

Ui: module
{
	PATH: con "/dis/lib/vault/ui.dis";

	# Direction indices for the D-pad.
	UP, RIGHT, DOWN, LEFT: con iota;

	Rect: adt
	{
		x, y, w, h: int;
	};

	A_FORWARD, A_BACK, A_TURNLEFT, A_TURNRIGHT,
	A_PARTY, A_BAG, A_LOG, A_RECALL, A_MENU, A_INSPECT: con iota;

	M_SAVE, M_LOAD, M_NEW, M_QUIT: con iota;

	Action: adt
	{
		kind: int;
	};

	Layout: adt
	{
		w, h, landscape: int;
		header, view, panel, minimap: Rect;
		dpad: array of Rect;	# UP, RIGHT, DOWN, LEFT
		party, bag, log, recall, menu: Rect;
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

	Member: adt
	{
		name, calling: string;
		level, xp, hp, maxhp, magic, maxmagic, psycho, maxpsycho: int;
	};

	exploreLayout:	fn(w, h, cols, rows: int): ref Layout;
	titleLayout:	fn(w, h: int): ref Title;
	menuLayout:	fn(w, h: int): ref Menu;
	menuAction:	fn(m: ref Menu, x, y: int): int;
	menuName:	fn(i: int): string;

	drawTitle:	fn(b: ref Draw9->Batch, t: ref Title);
	drawMenu:	fn(b: ref Draw9->Batch, m: ref Menu, selected: int);
	drawExplore:	fn(b: ref Draw9->Batch, l: ref Layout, w: ref Explore->Walk,
			cat: ref Data->Catalog, ms: int,
			party: array of ref Member);
	drawExplore3d:	fn(b: ref Draw9->Batch, l: ref Layout, w: ref Explore->Walk,
			cat: ref Data->Catalog, ms: int,
			party: array of ref Member);
	wherename:	fn(w: ref Explore->Walk): string;	# the header's words
	drawExploreMap:	fn(b: ref Draw9->Batch, l: ref Layout, w: ref Explore->Walk);
	drawExploreStatus: fn(b: ref Draw9->Batch, l: ref Layout,
			w: ref Explore->Walk, notice: string, view3d: int);
	# A message window over the foot of the view, as the old consoles
	# drew them: the whole text, wrapped, and a mark when more follows.
	drawMessage:	fn(b: ref Draw9->Batch, l: ref Layout, s: string, more: int);
	# The lines drawMessage breaks s into for a window of width w.
	messageLines:	fn(s: string, w: int): list of string;
	# Hit-test only; the caller applies the action (Game owns movement).
	exploreTap:	fn(l: ref Layout, w: ref Explore->Walk,
			ev: ref Input->Event): ref Action;
	# Who stands within a word of the party, and where: "" for no one.
	# contextInfo offers the talk.
	nearby:	fn(name: string, x, y: int);
	# The context verb, banner and hint for the party's cell.
	contextInfo:	fn(w: ref Explore->Walk): (string, string, string);
	guide:	fn(w: ref Explore->Walk): (string, string);
};
