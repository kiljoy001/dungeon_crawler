include "draw9.m";

Creature: module
{
	PATH: con "/dis/lib/vault/creature.dis";

	# Draw a procedural creature inside the box.  shape names the
	# silhouette family; seed fixes its small variations; ms drives
	# the idle motion.  No image or mesh data is used.
	draw:	fn(b: ref Draw9->Batch, x, y, w, h: int,
			shape: string, seed, ms: int);
};
