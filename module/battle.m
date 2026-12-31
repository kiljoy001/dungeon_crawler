include "data.m";

Battle: module
{
	PATH: con "/dis/lib/vault/battle.dis";

	PARTY: con 0;
	ENEMY: con 1;

	ONGOING, VICTORY, DEFEAT, FLED: con iota;

	ATTACK, MAGIC, PSYCHO, ITEM, GUARD, FLEE: con iota;

	EVTURN, EVHIT, EVMISS, EVDAMAGE, EVHEAL, EVEFFECT, EVDOWN,
	EVRESOURCE, EVLOOT, EVXP, EVGOLD, EVVICTORY, EVDEFEAT, EVFLED,
	EVMESSAGE, EVGUARD, EVITEM: con iota;

	Member: adt
	{
		c: ref Rules->Character;
		abilities: list of string;
	};

	Combatant: adt
	{
		side, slot, maxhp: int;
		c: ref Rules->Character;
		abilities: list of string;
		ai, target, loot: string;
		xp, gmin, gmax, boss: int;
		shape: string;
		back: int;		# stands behind the front row
		threat: int;		# what a hero has done that foes mind
	};

	Action: adt
	{
		kind: int;
		ability: string;
		item: string;
		target: int;		# index in State.units
	};

	Event: adt
	{
		kind, actor, target, amount: int;
		text: string;
	};

	Bag: adt
	{
		stacks: list of (string, int);
	};

	State: adt
	{
		units: array of ref Combatant;
		order: array of int;
		turn, round, result: int;
		rng: ref Rng->State;
		cat: ref Data->Catalog;
		bag: ref Bag;
		gold: int;
		log: list of ref Event;
		# The skills heroes have used since a foe last acted, latest
		# first: who, and which.
		chain: list of (int, string);
		combo: string;		# what the last act of a hero set off, or ""
		met: list of int;	# and whose skills met in it, the last to act last
	};

	newbag:	fn(): ref Bag;
	bagadd:	fn(b: ref Bag, id: string, n: int);
	bagcount:	fn(b: ref Bag, id: string): int;
	bagremove:	fn(b: ref Bag, id: string): int;

	weapontype:	fn(it: ref Rules->Item): string;
	weaponstatus:	fn(it: ref Rules->Item): (string, int);
	proficient:	fn(c: ref Rules->Character, it: ref Rules->Item): int;
	# Whether the weapon a skill is struck with, if it is, is in hand.
	armed:	fn(st: ref State, c: ref Rules->Character, ab: ref Rules->Ability): int;
	# The plain attack c makes with what is in their hand.
	basic:	fn(cat: ref Data->Catalog, c: ref Rules->Character): ref Rules->Ability;
	basicability:	fn(st: ref State, c: ref Rules->Character): ref Rules->Ability;
	# A monster of the table as it is met at a level, one of so many.
	grown:	fn(e: ref Data->Enemy, level, count: int): ref Data->Enemy;
	bothpools:	fn(cat: ref Data->Catalog, ab: ref Rules->Ability): int;
	# The effect by which a skill hands the fallen its user's own health,
	# or nil if that is not what it does.
	gives:	fn(cat: ref Data->Catalog, ab: ref Rules->Ability): ref Rules->Effect;
	# The chance in a hundred that one unit's act hits another.
	hitchance:	fn(st: ref State, actor, target: int, ab: ref Rules->Ability): int;
	# The level of the monsters a party meets on a floor.
	foelevels:	fn(depth: int): (int, int);
	start:	fn(party: array of ref Member, enemies: array of ref Data->Enemy,
			cat: ref Data->Catalog, bag: ref Bag,
			rng: ref Rng->State): ref State;
	current:	fn(st: ref State): int;
	side:	fn(st: ref State, i: int): int;
	# Whether unit i is behind foes who still stand in front of it.
	covered:	fn(st: ref State, i: int): int;
	# Whether the actor's ability, or its weapon when that is "",
	# can be aimed at the target.
	thrown:	fn(it: ref Rules->Item): int;	# a boomerang, of either weight
	# The armour, helm, gloves and boots a hero is seen in: each its id in
	# items.tab after a slash, with its rarity after a star if it was found.
	worn:	fn(cat: ref Data->Catalog, c: ref Rules->Character): string;
	# How much of the foes' eye a hero has drawn, in a hundred.
	minded:	fn(st: ref State, i: int): int;
	reaches:	fn(st: ref State, actor: int, ability: string, target: int): int;
	# What a skill of the actor's would set off, used now.
	comboof:	fn(st: ref State, actor: int, ability: string): ref Data->Combo;
	valid:	fn(st: ref State, a: ref Action): string;
	act:	fn(st: ref State, a: ref Action): list of ref Event;
	enemyact:	fn(st: ref State): list of ref Event;
	result:	fn(st: ref State): int;
	# How the fight stands: the party's part of the two sides' strength
	# together, in a hundred.  50 is an even fight.
	odds:	fn(st: ref State): int;
};
