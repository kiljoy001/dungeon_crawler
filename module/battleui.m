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
	# 0 no action, 1 action/redraw, 2 battle over.
	tap:	fn(l: ref Layout, g: ref Game->State, x, y: int): int;
};
