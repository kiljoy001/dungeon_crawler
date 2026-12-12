# Generated world history.  A Chronicle is rolled once from the run
# seed: factions, the town founder, a trade good, a local problem,
# lost relics, and dated events.  Towns, NPCs, and rumors all read
# the same record, so the world agrees with itself.
# Include Data/Rng before this file; the app gets them through game.m.
History: module
{
	PATH: con "/dis/lib/vault/history.dis";

	Faction: adt
	{
		name, trait: string;
	};

	Relic: adt
	{
		name, place: string;	# item name, floor name
	};

	Chronicle: adt
	{
		town, founder, faction, tradegood, problem: string;
		factions: list of ref Faction;
		relics: list of ref Relic;
		events: list of string;
	};

	# Deterministic in the seed: same seed, same history.
	generate:	fn(cat: ref Data->Catalog, seed: big): ref Chronicle;

	# One line of town identity for the town entry message.
	townline:	fn(ch: ref Chronicle): string;

	# A rumor hook: (topic, text).  The text names a lost relic and
	# the floor it sleeps on, but not where on that floor.
	lead:	fn(ch: ref Chronicle, rng: ref Rng->State): (string, string);
};
