Rng: module
{
	PATH: con "/dis/lib/vault/rng.dis";

	# State is a 32-bit unsigned LCG value in a big.  It is a big
	# because int marks the top half and the multiply is wider than int.
	State: adt
	{
		s: big;
	};

	new:	fn(seed: big): ref State;
	nextu:	fn(r: ref State): int;		# 0 .. 2^31-1
	range:	fn(r: ref State, n: int): int;	# 0 .. n-1, -1 if n <= 0
	roll:	fn(r: ref State, lo, hi: int): int;	# inclusive; -1 if hi < lo
	save:	fn(r: ref State): string;	# decimal state
	restore:	fn(s: string): ref State;
};
