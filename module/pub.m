# The public house: who is drinking there tonight, what the parties of
# this world have done, and how each of its regulars tells it.
# Include Save, Data, Rng and History before this file.
Pub: module
{
	PATH: con "/dis/lib/vault/pub.dis";

	# What a party did, or what became of it.
	SLEW, FELL, FLED, HOARD: con iota;

	Deed: adt
	{
		kind: int;
		seed: int;	# its own, positive: what it left is drawn from it
		who: string;	# who led them
		size, left: int;	# how many went down, how many came up
		depth: int;
		foe: string;	# what they met, by name
		ours: int;	# done by a party of the player's own
		day: int;	# the visit to town it was news on
	};

	# A thing told across a table.  deed is what it is about, if it is
	# about one, and truth is 0 where there is nothing in it.
	Tale: adt
	{
		topic, text: string;
		deed: ref Deed;
		truth: int;
	};

	# The regulars, by id: hunter, delver, gambler, singer, clerk.  Three
	# or four of them are in on any one day.
	present:	fn(seed: big, day: int): list of string;
	name:	fn(id: string): string;	# "" is the publican, at the bar
	greet:	fn(id: string, party: array of ref Save->Member, n: int): string;
	# What they say when the party buys and they have nothing left to tell.
	spent:	fn(id: string): string;

	# What a round for the table costs a party of this level.
	round:	fn(level: int): int;
	levelof:	fn(run: ref Save->Run): int;
	ASKS: con 2;		# how many rounds loosen one tongue in a visit

	# Sit down with one of them.  The first time in a visit they may be
	# telling something already: nil if not.  A tale is kept in the run's
	# rumours, and is not told twice.  mine is loaddeeds.
	sit:	fn(cat: ref Data->Catalog, ch: ref History->Chronicle, run: ref Save->Run,
			id: string, mine: list of ref Deed, day: int): ref Tale;
	# Buy the table a round: a tale, or none and why; "" is that they
	# have nothing left to tell, and then nothing is paid.
	treat:	fn(cat: ref Data->Catalog, ch: ref History->Chronicle, run: ref Save->Run,
			id: string, mine: list of ref Deed, day: int): (ref Tale, string);
	OVERHEAR: con 35;	# in a hundred, that they start without one

	# What other parties have been doing, newest first: DAYS days of news.
	DAYS: con 3;
	world:	fn(cat: ref Data->Catalog, seed: big, day: int): list of ref Deed;

	# What was lying with a party that fell: plain gear as good as the
	# floor, the same for the same deed.
	prize:	fn(cat: ref Data->Catalog, seed, depth: int): ref Rules->Item;

	# The n-th thing id tells on a day: nil when there is nothing.  told
	# are the topics the party has heard already.
	tale:	fn(cat: ref Data->Catalog, ch: ref History->Chronicle, id: string,
			deeds: list of ref Deed, told: list of string, seed: big, day, n: int): ref Tale;

	# The player's own parties' deeds, kept beside the saves and outliving
	# them: the KEEP latest.
	KEEP: con 24;
	loaddeeds:	fn(dir: string): list of ref Deed;
	adddeed:	fn(dir: string, d: ref Deed): string;
};
