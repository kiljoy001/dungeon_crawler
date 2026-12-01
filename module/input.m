Input: module
{
	PATH: con "/dis/lib/vault/input.dis";

	NONE, TAP, DRAG, HOLD, KEY, SCREEN: con iota;

	Event: adt
	{
		kind, x, y, x0, y0, w, h: int;
		key: string;
	};

	Parser: adt
	{
		down, held, moved: int;
		x, y, x0, y0: int;
	};

	new:	fn(): ref Parser;
	feed:	fn(p: ref Parser, line: string): ref Event;
	reset:	fn(p: ref Parser);
};
