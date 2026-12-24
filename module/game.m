include "save.m";

Game: module
{
	PATH: con "/dis/lib/vault/game.dis";

	State: adt
	{
		cat: ref Data->Catalog;
		run: ref Save->Run;
		walk: ref Explore->Walk;
		returnwalk: ref Explore->Walk;
		rng: ref Rng->State;
		battle: ref Battle->State;
		flow: ref Flow->State;
		bst: ref Explore->Step;
		drops: list of string;
	};

	BAG_USE, BAG_EQUIP: con iota;

	# A place in the generated town (towngen): what stands there or
	# who ("npc " and the NPC's where, as "npc town-gate"), and the
	# cells it covers, x..x2 by y..y2.
	TownPlace: adt
	{
		name: string;
		x, y, x2, y2: int;
	};

	# The town for a run's seed: its map (rows split by newline),
	# width, height and places; the same for the same seed.
	towngen:	fn(seed: big): (string, int, int, list of ref TownPlace);
	townplaces:	fn(seed: big): list of ref TownPlace;
	newrun:	fn(cat: ref Data->Catalog, seed: big): (ref State, string);
	newrunwith:	fn(cat: ref Data->Catalog, seed: big,
			callings, names: list of string): (ref State, string);
	loadrun:	fn(cat: ref Data->Catalog, dir: string): (ref State, string);
	save:	fn(g: ref State, dir: string): string;
	move:	fn(g: ref State, dx, dy: int): ref Explore->Step;
	movefwd:	fn(g: ref State): ref Explore->Step;
	moveback:	fn(g: ref State): ref Explore->Step;
	turn:	fn(g: ref State, d: int): int;
	descend:	fn(g: ref State): string;
	deepdrop:	fn(g: ref State): string;
	droptarget:	fn(g: ref State): ref Explore->Floor;
	search:	fn(g: ref State): ref Explore->Step;
	trap:	fn(g: ref State, index: int): (string, int);
	shrine:	fn(g: ref State, index: int): string;
	fountain:	fn(g: ref State, index: int): (string, int);
	level:	fn(g: ref State, member, stat: int): int;
	chest:	fn(g: ref State, item: string): string;
	buy:	fn(g: ref State, item: string): string;
	sell:	fn(g: ref State, item: string): string;
	shoptrade:	fn(cat: ref Data->Catalog, item: string): string;
	enterinterior:	fn(g: ref State, kind: string): string;
	leaveinterior:	fn(g: ref State): string;
	expedition:	fn(g: ref State): string;
	returnTrail:	fn(g: ref State, complete: int): string;
	entertown:	fn(g: ref State): string;
	rest:	fn(g: ref State): string;
	recallskill:	fn(g: ref State): string;
	menu:	fn(g: ref State, action, dir: string): (ref State, string);
	equip:	fn(g: ref State, member: int, item: string): string;
	use:	fn(g: ref State, member: int, item: string): string;
	bagAction:	fn(g: ref State, kind, index, member: int): string;
	startbattle:	fn(g: ref State, step: ref Explore->Step): string;
	endbattle:	fn(g: ref State): int;
};
