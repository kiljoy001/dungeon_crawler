Icons: module
{
	PATH: con "/dis/lib/vault/icons.dis";

	SMALL: con 14;	# a status icon's side at scale 1

	# A calling's face in a frame of its colour, 32, 48 or 64 pixels on a side.
	portrait:	fn(b: ref Draw9->Batch, x, y, size: int, calling: string);

	# The face of one of the townspeople (Keepers->faceof, or a shop's trade),
	# FACE pixels on a side.  0 when there is none to draw.
	FACE: con 96;
	person:	fn(b: ref Draw9->Batch, x, y: int, id: string): int;

	# The mark of something that is on a fighter, by its effect's id, or by
	# its kind when it has none of its own.
	status:	fn(b: ref Draw9->Batch, x, y, scale: int, a: ref Rules->Applied);

	classcolor:	fn(calling: string): int;

	# What is drawn of an icon, for tests: 12 rows of 12.
	glyph:	fn(a: ref Rules->Applied): (array of string, int);
};
