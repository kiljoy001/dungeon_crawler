include "vtab.m";
include "flow.m";
include "explore.m";

Save: module
{
	PATH: con "/dis/lib/vault/save.dis";
	VERSION: con 4;

	Member: adt
	{
		c: ref Rules->Character;
		abilities: list of string;
	};

	Rumor: adt
	{
		npcid, topic, text: string;
		kind, truth: int;
	};

	# Work taken from the town board.  The seed picks its words and its
	# place; trail is the dungeon it was done in, whose floors keep it.
	QHUNT, QFETCH, QFIND: con iota;
	QTAKEN, QDONE, QPAID: con iota;
	Quest: adt
	{
		kind, seed, depth, gold, state, trail: int;
		name: string;
	};

	# Something that is so because the party did it, or it befell them:
	# "took", by whom, of what, where, and the visit to town (restocks)
	# it is news on.  What the chronicle says is not kept: see Lore.
	Fact: adt
	{
		verb, who, what, place: string;
		day: int;
	};

	Run: adt
	{
		seed: big;
		rng: string;		# Rng state text
		gold: int;
		floor: string;
		x, y, facing, steps, calmsteps, complete: int;
		trailseed, trailmode: int;
		playtime: big;		# steps taken in all; steps is this floor's
		party: array of ref Member;
		bag: list of (string, int);
		floors: list of ref Explore->FloorState;
		loot: list of ref Rules->Item;
		rumors: list of ref Rumor;
		# What has gone from the shops' shelves since they last
		# restocked: ("trade:item", count).
		sold: list of (string, int);
		quests: list of ref Quest;
		facts: list of ref Fact;	# oldest first
	};

	encode:	fn(r: ref Run): string;
	decode:	fn(text: string): (ref Run, string);
	store:	fn(dir: string, r: ref Run): string;
	loaddir:	fn(dir: string): (ref Run, string);
};
