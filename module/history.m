# Generated world history, after Caves of Qud: historical entities
# (wardens, places, relics) carry state, events are chosen first and
# rationalized from that state afterwards, and each event leaves one
# gospel.  A Chronicle is rolled once from the run seed, so towns,
# NPCs, shrines, and rumors all read the same record.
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

	Warden: adt
	{
		name, domain, title, weapon, ally: string;
		gospels: list of ref Gospel;
	};

	Relic: adt
	{
		name, itemid, place, site, warden, affix: string;
		# power is a real affix id from the catalog (a prefix the
		# loot system can apply), drawn from the warden's domain.
		power: string;
	};

	Chronicle: adt
	{
		town, founder, faction, tradegood, problem: string;
		factions: list of ref Faction;
		relics: list of ref Relic;
		events: list of string;
		wardens: list of ref Warden;
	};

	# Deterministic in the seed: same seed, same history.
	generate:	fn(cat: ref Data->Catalog, seed: big): ref Chronicle;

	# One line of town identity for the town entry message.
	townline:	fn(ch: ref Chronicle): string;

	# A rumor hook: (topic, text).  The text names a lost relic and
	# the floor it sleeps on, but not where on that floor.
	lead:	fn(ch: ref Chronicle, rng: ref Rng->State): (string, string);

	# One gospel from a warden's life: (topic, text).
	gospel:	fn(ch: ref Chronicle, rng: ref Rng->State): (string, string);

	# The n-th gospel in written order (0-based), for keepers who
	# tell a life from the beginning.  ("", "") past the end.
	gospelat:	fn(ch: ref Chronicle, n: int): (string, string);
};
