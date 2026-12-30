BattleUI: module
{
	PATH: con "/dis/lib/vault/battleui.dis";

	Rect: adt
	{
		x, y, w, h: int;
	};

	Layout: adt
	{
		w, h: int;
		header, enemy, party, command, overlay: Rect;
		commands: array of Rect;
		units: array of Rect;
		overlayrows: array of Rect;
	};

	layout:	fn(w, h: int, st: ref Battle->State): ref Layout;
	draw:	fn(b: ref Draw9->Batch, l: ref Layout, g: ref Game->State,
			ms: int);
	draw3d:	fn(b: ref Draw9->Batch, l: ref Layout, g: ref Game->State,
			ms: int);
	# The hit point bars follow a blow: they hold until it has landed, and
	# what was lost shows pale and drains.  settling tells whether any is
	# still moving, ms being now; quiet forgets them, for another fight.
	settling:	fn(st: ref Battle->State, ms: int): int;
	quiet:	fn();
	# What a bar shows, and its pale part's end, of one who has hp.
	hpshown:	fn(i, hp, ms: int): (int, int);
	# An enemy's name as it fits a plate w wide, and its text scale.
	plate:	fn(name: string, w: int): (string, int);
	# Where n choices of a move or an item are drawn and tapped, BACK last.
	choices:	fn(l: ref Layout, n: int): array of Rect;
	# s in at most max lines of n letters.
	wrap:	fn(s: string, n, max: int): list of string;
	# 0 no action, 1 action/redraw, 2 battle over.
	tap:	fn(l: ref Layout, g: ref Game->State, x, y: int): int;
};
