# Headless rumor logic.  Include Data/Explore/Rng before this file;
# the app already gets them through game.m.
Rumor: module
{
	PATH: con "/dis/lib/vault/rumor.dis";

	FLOOR, FEATURE, ITEM, ENEMY, STAIR, GOLD: con iota;

	Topic: adt
	{
		kind: int;
		id, name: string;
	};

	Record: adt
	{
		npcid, topic, text: string;
		kind, truth: int;
	};

	# Topic first, then truth (60%).  Consumes the run RNG in a fixed
	# order: kind, optional selection, truth.
	choose:	fn(cat: ref Data->Catalog, walk: ref Explore->Walk,
			rng: ref Rng->State): (ref Topic, int);

	kindname:	fn(kind: int): string;

	# Pure text assembly for the pinned world and the talk request.
	world:	fn(cat: ref Data->Catalog, walk: ref Explore->Walk,
			t: ref Topic, truth: int, npc: ref Data->NPC,
			party: string): string;
	request:	fn(t: ref Topic, npc: ref Data->NPC): string;

	# Offline phrasing from data/rumors.tab, same topic and truth.
	fallback:	fn(cat: ref Data->Catalog, t: ref Topic, truth: int): string;

	record:	fn(npcid: string, t: ref Topic, truth: int,
			text: string): ref Record;
};
