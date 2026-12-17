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
	};

	newbag:	fn(): ref Bag;
	bagadd:	fn(b: ref Bag, id: string, n: int);
	bagcount:	fn(b: ref Bag, id: string): int;
	bagremove:	fn(b: ref Bag, id: string): int;

	weapontype:	fn(it: ref Rules->Item): string;
	weaponstatus:	fn(it: ref Rules->Item): (string, int);
	proficient:	fn(c: ref Rules->Character, it: ref Rules->Item): int;
	basicability:	fn(st: ref State, c: ref Rules->Character): ref Rules->Ability;
	start:	fn(party: array of ref Member, enemies: array of ref Data->Enemy,
			cat: ref Data->Catalog, bag: ref Bag,
			rng: ref Rng->State): ref State;
	current:	fn(st: ref State): int;
	side:	fn(st: ref State, i: int): int;
	valid:	fn(st: ref State, a: ref Action): string;
	act:	fn(st: ref State, a: ref Action): list of ref Event;
	enemyact:	fn(st: ref State): list of ref Event;
	result:	fn(st: ref State): int;
};
