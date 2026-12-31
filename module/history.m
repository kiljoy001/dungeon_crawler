# Generated world history: the chain of sealings and leaks.
# Historical entities (sealers, burdens, places, seal-tools) carry
# state, events are chosen first and rationalized from that state
# afterwards, and each event leaves one gospel.  A Chronicle is
# rolled once from the run seed, so towns, NPCs, shrines, and
# rumors all read the same record.
# Include Data/Rng before this file; the app gets them through game.m.
History: module
{
	PATH: con "/dis/lib/vault/history.dis";

	Faction: adt
	{
		name, trait: string;
	};

	Gospel: adt
	{
		seq, year: int;
		place, text, relic: string;	# relic "" when none
	};

	# One age's sealer: the figure who bound that age's burden
	# and left the seal-tool in the seal.
	Sealer: adt
	{
		name, burden, tool: string;
		gospels: list of ref Gospel;
	};

	Relic: adt
	{
		name, itemid, place, site, sealer, affix: string;
		# power is a real affix id from the catalog (a prefix the
		# loot system can apply), drawn from the age's burden.
		power: string;
	};

	Chronicle: adt
	{
		town, founder, faction, tradegood, problem: string;
		factions: list of ref Faction;
		relics: list of ref Relic;
		events: list of string;
		sealers: list of ref Sealer;
		nouns: list of (string, string);	# what is so of each of data/nouns.tab: (noun, fact)
		made: int;	# its people's names are made, not the catalog's
	};

	# Added to the seed of a new run, whose people's names are then
	# made from syllables.  It is above the bits the RNG keeps, so
	# nothing else of the run moves for it.  A run saved before
	# there were made names lacks it and keeps the names it had.
	MADENAMES:	con big 1 << 32;

	# Deterministic in the seed: same seed, same history.
	generate:	fn(cat: ref Data->Catalog, seed: big): ref Chronicle;

	# The town board's work: who or what it is about, and what the
	# board says of it, by kind (Save->QHUNT and on) and the quest's seed.
	workname:	fn(cat: ref Data->Catalog, ch: ref Chronicle, kind, seed: int): string;
	worktext:	fn(ch: ref Chronicle, kind, seed, depth, gold: int, name: string): string;

	# One line of town identity for the town entry message.
	townline:	fn(ch: ref Chronicle): string;

	# A relic as it is spoken of: "Aldelus's White staff", but "the Iron
	# elbow"; and a floor's name inside a sentence: "the upper stair".
	called:	fn(name: string): string;
	midplace:	fn(place: string): string;
	placename:	fn(place: string): string;	# without its " (B3)"

	# A rumor hook: (topic, text).  The text names a lost relic and
	# the floor it sleeps on, but not where on that floor.
	lead:		fn(ch: ref Chronicle, rng: ref Rng->State): (string, string);

	# One gospel from a sealer's life: (topic, text).
	gospel:		fn(ch: ref Chronicle, rng: ref Rng->State): (string, string);

	# The n-th gospel in written order (0-based), for keepers who
	# tell a life from the beginning.  ("", "") past the end.
	gospelat:	fn(ch: ref Chronicle, n: int): (string, string);

	# The burden a floor shows, as a slug ("rust-choir"): the
	# burden of the youngest age sealed at that place (a floor's
	# catalog name; a generated floor's " (B3)" is ignored), or,
	# where no age sealed one, the age as old as the floor is
	# deep: the youngest age on B1, the elves at the bottom.
	# "" for a chronicle with no ages.
	floorburden:	fn(ch: ref Chronicle, place: string, depth: int): string;

	# The notice posted at cell k of a floor (see floorburden for
	# which age a floor belongs to): an order of that age's keeper,
	# or of the town's faction, a crew's tally, a surveyor's plate,
	# or an elven ward; some with what came of it written under
	# them.  The same text every time it is read.
	notice:	fn(ch: ref Chronicle, place: string, depth: int, k: int): string;

	# What is on the n-th wall of a floor that has something posted,
	# from nought.  The first STORYSIGNS tell one story of the
	# floor's burden (data/spice.tab, signs.rust.1 and on), a sign
	# each: four stories to a burden, one after another as the
	# floors go down, its people named for the run.  Past them, or
	# with no such stories, it is notice's.
	STORYSIGNS:	con 4;
	sign:	fn(cat: ref Data->Catalog, ch: ref Chronicle, place: string, depth, k, n: int): string;

	# How the n-th part of the town is built, and why: (style, words).
	# 0 to 3 are its quarters, each put up after one of the human ages
	# and by what that age had learned; 4 is the square, which the
	# ruling faction built.  The styles are timber, cob, plank, brick,
	# iron, lamp and stone.
	QUARTERS:	con 5;
	quarter:	fn(ch: ref Chronicle, n: int): (string, string);

	# The town's trouble as a slug for the screen ("ash-well",
	# "wolves", "burned-barn", "flood", "blue-lamps",
	# "sealed-voice"); "" for none.
	problemslug:	fn(ch: ref Chronicle): string;

	# The n-th of the town board's BOARDNOTICES notices, read in
	# turn: the faction's circular, its order on the town's
	# trouble, the missing, the year's tally of parties (with the
	# party's own, led by lead, chalked last once it has walked
	# any floors), and the memorial stone of the keepers.
	BOARDNOTICES:	con 5;
	board:	fn(cat: ref Data->Catalog, ch: ref Chronicle, n: int, lead: string, walked: int): string;
};
