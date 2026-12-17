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
		# Where it is, when the topic is tied to a place:
		# "north-east, a short walk".  Empty otherwise.
		hint: string;
	};

	Record: adt
	{
		npcid, topic, text: string;
		kind, truth: int;
	};

	# Topics are derived from the floor's own state: its
	# features, its encounter table, its stairs.  Roughly one
	# rumor in four is a specific lie (a second stair, a
	# stranger enemy).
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
