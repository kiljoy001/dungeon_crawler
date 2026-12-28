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

	Run: adt
	{
		seed: big;
		rng: string;		# Rng state text
		gold: int;
		floor: string;
		x, y, facing, steps, calmsteps, complete: int;
		trailseed, trailmode: int;
		playtime: big;
		party: array of ref Member;
		bag: list of (string, int);
		floors: list of ref Explore->FloorState;
		loot: list of ref Rules->Item;
		rumors: list of ref Rumor;
		# What has gone from the shops' shelves since they last
		# restocked: ("trade:item", count).
		sold: list of (string, int);
		quests: list of ref Quest;
	};

	encode:	fn(r: ref Run): string;
	decode:	fn(text: string): (ref Run, string);
	store:	fn(dir: string, r: ref Run): string;
	loaddir:	fn(dir: string): (ref Run, string);
};
