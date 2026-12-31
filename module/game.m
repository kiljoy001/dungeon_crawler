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
	# a step to the left (d < 0) or right, facing the same way
	strafe:	fn(g: ref State, d: int): ref Explore->Step;
	turn:	fn(g: ref State, d: int): int;
	descend:	fn(g: ref State): string;
	upto:	fn(g: ref State): (string, string);
	climb:	fn(g: ref State): string;
	deepdrop:	fn(g: ref State): string;
	droptarget:	fn(g: ref State): ref Explore->Floor;
	search:	fn(g: ref State): ref Explore->Step;
	draught:	fn(g: ref State): (string, int);	# a Wayfarer by a secret door: who, and its cell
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
	enterpens:	fn(g: ref State): string;
	# The town board's work: what it offers now, taking one (its name
	# from the caller, who has the words), what is here on this floor,
	# finding it, and being paid at the board for all that is done.
	offers:	fn(g: ref State): list of ref Save->Quest;
	takequest:	fn(g: ref State, q: ref Save->Quest);
	questhere:	fn(g: ref State): list of ref Save->Quest;
	questfound:	fn(g: ref State, index: int): ref Save->Quest;
	# Dig where a tale from the public house said to: (1, the prize) for
	# a true one, (0, nil) for a lie, (-1, nil) where there is no such place.
	cachefound:	fn(g: ref State, index: int): (int, ref Rules->Item);
	payquests:	fn(g: ref State): list of (ref Save->Quest, string);
	mazemap:	fn(w, h, depth, seed: int): string;
	pensfloor:	fn(cat: ref Data->Catalog, outer: ref Explore->Floor): ref Explore->Floor;
	dungeonfloor:	fn(cat: ref Data->Catalog, id: string, trailseed, ow, oh: int): ref Explore->Floor;
	addpensdoor:	fn(m: string, w, h, fseed, bdepth, isboss: int): string;
	expedition:	fn(g: ref State): string;
	returnTrail:	fn(g: ref State, complete: int): string;
	entertown:	fn(g: ref State): string;
	# How often the town has restocked: the days of the party's life there.
	restocks:	fn(g: ref State): int;
	# Who stands on the floor the party is on, below ground: "npc stair-warden"
	# and their cell, a few steps from the way in and in nobody's way.
	resident:	fn(g: ref State): ref TownPlace;
	# Whether the dark passenger is on the party's floor, HAUNTS floors in a
	# hundred from the second down, and has not been beaten there: the seed of
	# where, or 0.  One comes at a floor's strength, half as hardy again as the
	# hardiest that floor breeds, and alone (startbattle, of a Step whose item
	# is "passenger").
	HAUNTS: con 12;
	haunted:	fn(g: ref State): big;
	STRANGE: con 25;	# one floor in so many, of those with nobody, has the road stranger
	isperson:	fn(p: ref TownPlace): int;	# one of the town's people, not a landmark
	rest:	fn(g: ref State): string;
	recallskill:	fn(g: ref State): string;
	# Shops' shelves: what a trade sets out when it restocks, what is
	# left now, and a purchase that takes one from the shelf.  The
	# shelves restock when the party comes back to town from below.
	# Deeper shops carry better gear; each shelf's count is rolled in a
	# range at every restock.
	shopdepth:	fn(g: ref State): int;
	besttier:	fn(depth: int): int;
	stocks:	fn(g: ref State, trade: string, it: ref Rules->Item): int;
	shelfrange:	fn(trade: string, it: ref Rules->Item): (int, int);
	shelfsize:	fn(g: ref State, trade, item: string): int;
	instock:	fn(g: ref State, trade, item: string): int;
	buyfrom:	fn(g: ref State, trade, item: string): string;
	# How a shop finds itself as the party comes in, for its music:
	# "lively" when the spare gear in the bag would sell for at least
	# the dearest thing on the shelves, or else "high", "fair" or "low"
	# by the shelves' worth against what they usually hold.
	shopair:	fn(g: ref State, trade: string): string;
	# Techniques usable outside battle (scope explore or both) that the
	# member's calling and stats allow, by id, in catalog order.
	fieldtechs:	fn(g: ref State, member: int): list of string;
	# Cast a field technique: (error, report).  "recall" as the error
	# means the recall chant was sung and the party goes to town.
	fieldtech:	fn(g: ref State, caster, target: int, id: string): (string, string);
	# Whether a field technique asks which member it is for.
	fieldtargeted:	fn(g: ref State, id: string): int;
	menu:	fn(g: ref State, action, dir: string): (ref State, string);
	equip:	fn(g: ref State, member: int, item: string): string;
	# By how much a thing betters what a member has on in its place, for the
	# way they fight; 0 or less when it does not, or they cannot wear it.
	betters:	fn(g: ref State, member: int, it: ref Rules->Item): int;
	# Whom in the party a thing betters most, or -1, and the name of what
	# they would take off for it, or "".
	bestfor:	fn(g: ref State, it: ref Rules->Item): (int, string);
	use:	fn(g: ref State, member: int, item: string): string;
	bagAction:	fn(g: ref State, kind, index, member: int): string;
	startbattle:	fn(g: ref State, step: ref Explore->Step): string;
	endbattle:	fn(g: ref State): int;
};
