include "rng.m";

Rules: module
{
	PATH: con "/dis/lib/vault/rules.dis";

	# Stat indexes.
	PHY, AGI, WIL, CHA, INT: con iota;
	STATS: con 5;

	# Effect kinds.
	STAT, DOT, SKIP, WARD, DRAIN, BACKFIRE: con iota;

	Stats: adt
	{
		physical, agility, willpower, charisma, intelligence: int;
	};

	Derived: adt
	{
		health, magic, psycho, speed, guile: int;
	};

	Effect: adt
	{
		id, name: string;
		kind: int;
		stat: string;		# stat name for STAT, else ""
		delta, magnitude, turns, chance: int;
		text: string;
	};

	Applied: adt
	{
		id: string;
		kind: int;
		stat: int;		# index, -1 when unused
		delta, magnitude, turns: int;
	};

	Item: adt
	{
		id, name, slot, use, stat, text, wtype: string;
		power, scale, defense, stackable, price: int;
		physical, agility, willpower, charisma, intelligence: int;
		rarity: string;
		generated, ilevel, tier: int;
	};

	Ability: adt
	{
		id, name, class, stat, target, effect, text: string;
		power, scale, cost, accuracy: int;
		requires: list of (string, int);
		owner, scope: string;	# calling restriction; battle/explore/both
	};

	Character: adt
	{
		name, calling: string;
		stats: Stats;		# base
		bonus: Stats;		# equipment
		level, xp, points: int;
		hp, magic, psycho: int;	# current pools
		weapon, armor, charm: string;
		helm, boots, gloves, ring, amulet: string;
		effects: list of ref Applied;
		guarding: int;
		innate: string;
	};

	newcharacter:	fn(name, calling: string, s: Stats, innate: string): ref Character;

	statindex:	fn(name: string): int;
	statname:	fn(i: int): string;
	getstat:	fn(s: Stats, i: int): int;
	clamp:	fn(v, lo, hi: int): int;
	clampstat:	fn(v: int): int;

	maxhp:	fn(s: Stats): int;
	maxmagic:	fn(s: Stats): int;
	maxpsycho:	fn(s: Stats): int;
	speed:	fn(s: Stats): int;
	guile:	fn(s: Stats): int;
	knowledge:	fn(s: Stats, stat_max: int): int;
	derived:	fn(s: Stats): Derived;

	itembonus:	fn(i: ref Item): Stats;
	addbonus:	fn(c: ref Character, b: Stats);
	permanentstats:	fn(c: ref Character): Stats;
	permanent_stat:	fn(c: ref Character, i: int): int;
	effective_stat:	fn(c: ref Character, i: int): int;
	charmaxhp:	fn(c: ref Character): int;
	charmaxmagic:	fn(c: ref Character): int;
	charmaxpsycho:	fn(c: ref Character): int;
	clampcurrent:	fn(c: ref Character);
	ward:	fn(c: ref Character): int;	# percent reduction, 0..90
	isskipped:	fn(c: ref Character): int;
	useskip:	fn(c: ref Character): int;

	addeffect:	fn(c: ref Character, e: ref Effect);
	tickeffects:	fn(c: ref Character): int;	# DOT damage this turn
	backlash:	fn(c: ref Character): int;	# act-and-pay damage owed
	expireeffects:	fn(c: ref Character);		# at end of turn
	cleareffects:	fn(c: ref Character);
	haseffect:	fn(c: ref Character, id: string): int;
	effectchance:	fn(e: ref Effect, caster_stat: int, target: ref Character): int;

	requirementmet:	fn(c: ref Character, reqs: list of (string, int)): int;
	canuse:	fn(c: ref Character, a: ref Ability): int;
	classmatch:	fn(owner, calling: string): int;

	attackpower:	fn(actor: ref Character, a: ref Ability): int;
	defence:	fn(target: ref Character, class: string): int;
	rawdamage:	fn(actor: ref Character, target: ref Character, a: ref Ability): int;
	attackaccuracy:	fn(actor: ref Character, target: ref Character, a: ref Ability): int;
	critchance:	fn(c: ref Character, class: string): int;
	attackdamagecrit:	fn(actor: ref Character, target: ref Character, a: ref Ability,
		rng: ref Rng->State): (int, int);
	attackdamage:	fn(actor: ref Character, target: ref Character, a: ref Ability,
				rng: ref Rng->State): int;

	xptonext:	fn(level: int): int;
	gainxp:	fn(c: ref Character, amount: int): int;	# levels gained
	spendpoint:	fn(c: ref Character, stat: int): int;
};
