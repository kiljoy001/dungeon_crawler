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

	# A super monster: a named, buffed individual of one of
	# the floor's species, holding the floor's rumored item
	# (the Grim Dawn / Diablo superunique pattern).  The
	# holder is a pure function of the floor, so the rumor
	# told beforehand names the prize the fight will pay.
	Holder: adt
	{
		enemyid, itemid, itemname, name: string;
	};

	# Topics are derived from the floor's own state: its
	# features, its encounter table, its stairs.  Roughly one
	# rumor in four is a specific lie (a second stair, a
	# stranger enemy).
	choose:	fn(cat: ref Data->Catalog, walk: ref Explore->Walk,
			rng: ref Rng->State): (ref Topic, int);

	kindname:	fn(kind: int): string;

	# The floor's holder, or nil when the floor breeds
	# nothing or holds no item worth naming.
	# Which way a cell is from the party, and how far: "north-east, a short walk".
	hintfor:	fn(w: ref Explore->Walk, x, y: int): string;
	holder:	fn(cat: ref Data->Catalog, f: ref Explore->Floor):
		ref Holder;

	# The holder's item instance, regenerated exactly as
	# holder() first derives it (same seed, same dice), so
	# the prize can be paid into the bag on the kill.
	holderitem:	fn(cat: ref Data->Catalog, f: ref Explore->Floor):
		ref Rules->Item;

	# Offline phrasing from data/rumors.tab, same topic and truth.
	fallback:	fn(cat: ref Data->Catalog, t: ref Topic, truth: int): string;

	record:	fn(npcid: string, t: ref Topic, truth: int,
			text: string): ref Record;
};
