Draw9: module
{
	PATH: con "/dis/lib/vault/draw9.dis";

	Batch: adt
	{
		b: array of byte;
		n: int;
		w, h: int;
		fontready: int;
		pics: big;		# which of Icons' pictures the server has, a bit each
		fontid, imgid: int;
	};

	new:	fn(w, h: int): ref Batch;
	reset:	fn(b: ref Batch);
	op:	fn(b: ref Batch, op: int);
	rect:	fn(b: ref Batch, x, y, w, h, color: int);
	line:	fn(b: ref Batch, x0, y0, x1, y1, radius, color: int);
	image:	fn(b: ref Batch, id, w, h: int, pix: array of byte, repl: int);
	blit:	fn(b: ref Batch, id, sx, sy, w, h, dx, dy: int);
	text:	fn(b: ref Batch, x, y, scale, color: int, s: string): int;
	textwidth:	fn(s: string, scale: int): int;
	glyphmask:	fn(c: int): array of int;	# 5x7 rows, for pixel checks
	bytes:	fn(b: ref Batch): array of byte;
};
