Trail: module
{
	PATH: con "/dis/lib/vault/trail.dis";

	# mode 0 is the outbound trail: the far end is `>` into the
	# vault.  mode 1 is the return trail: the far end is plain floor.
	# Returns (map, entrance x/y, far x/y).
	generate:	fn(seed, w, h, mode: int): (string, int, int, int, int);
};
