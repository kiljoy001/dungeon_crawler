include "rng.m";

Rules: module
{
	PATH: con "/dis/lib/vault/rules.dis";

	# Stat indexes.
	PHY, AGI, WIL, CHA, INT: con iota;
	STATS: con 5;

	# Effect kinds.
	STAT, DOT, SKIP, WARD, DRAIN, BACKFIRE, GIVE, CURE, MISS, HIDE: con iota;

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
		requires: list of (string, int);	# trained stats it takes to wear
		smoke: string;	# what a censer does: of sear, poison and magic, or ""
	};

	Ability: adt
	{
		id, name, class, stat, target, effect, text: string;
		power, scale, cost, accuracy: int;
		requires: list of (string, int);
		owner, scope: string;	# calling restriction; battle/explore/both
		prior: string;		# the skill this one is a stronger form of
		arm: string;		# the kind of weapon it is struck with, or ""
	};

	MAXLEVEL: con 100;
	TRAINMAX: con 99;	# as far as points can raise a stat
	STATMAX: con 150;	# and as far as gear and effects can

	Character: adt
	{
		name, calling: string;
		stats: Stats;		# base
		bonus: Stats;		# equipment
		shield: int;		# equipment's defence against physical blows
		level, xp, points: int;
		hp, magic, psycho: int;	# current pools
		weapon, armor, charm: string;
		helm, boots, gloves, ring, amulet: string;
		effects: list of ref Applied;
		guarding: int;
		innate: string;
		hardy: int;		# health a level gained, in hundredths of physical
	};

	HARDY: con 10;		# a hero's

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
	# How much of the harm of a foe's spells and techniques, whatever is paid
	# for with magic or psycho, a hero shrugs off, in a hundred.
	resolve:	fn(s: Stats): int;
	RESOLVEMOST: con 40;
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
	backlash:	fn(c: ref Character, whole: int): int;	# act-and-pay damage owed
	# What a backfire laid by one on another takes at each act, in hundredths
	# of a percent of the whole health: the effect's percent, and a hundredth
	# part of that more for each level the target has over the caster.
	backlashshare:	fn(e: ref Effect, caster, target: ref Character): int;
	expireeffects:	fn(c: ref Character);		# at end of turn
	cleareffects:	fn(c: ref Character);
	# Rid them of what does harm turn by turn; how many there were.
	cure:	fn(c: ref Character): int;
	haseffect:	fn(c: ref Character, id: string): int;
	effectchance:	fn(e: ref Effect, caster_stat: int, target: ref Character): int;

	requirementmet:	fn(c: ref Character, reqs: list of (string, int)): int;
	canuse:	fn(c: ref Character, a: ref Ability): int;
	classmatch:	fn(owner, calling: string): int;

	attackpower:	fn(actor: ref Character, a: ref Ability): int;
	defence:	fn(target: ref Character, class: string): int;
	# "" if c is trained enough to wear it, or what it takes.
	# The first form of a skill's line; whether c has a stronger form
	# of it; the form after it; and the next skill training a stat will
	# bring, with the number it takes ("" when there is none).
	firstform:	fn(all: list of ref Ability, a: ref Ability): ref Ability;
	outgrown:	fn(all: list of ref Ability, c: ref Character, a: ref Ability): int;
	nextform:	fn(all: list of ref Ability, a: ref Ability): ref Ability;
	nextskill:	fn(all: list of ref Ability, c: ref Character, stat: int): (string, int);
	# A heal is a share of the target's health that grows with the
	# healer's stat; healcrit is its chance in a hundred to be half
	# as much again.
	healamount:	fn(c, target: ref Character, a: ref Ability): int;
	healcrit:	fn(c: ref Character, a: ref Ability): int;
	# What a hero hands a fallen one of their own health: the effect's
	# magnitude in a hundred of what they have, never the last of it nor
	# more than half of what the other can hold.  0 if there is none to give.
	giveamount:	fn(c, target: ref Character, e: ref Effect): int;
	# How much of a fallen hero's health an item's use brings back, in a
	# hundred ("revive" is 25, "revive:60" is 60), or 0 if it raises no one.
	# What a drink gives back and does to the drinker ("drink:8:4:heavy,
	# fuddled"): magic, psycho and the effects' ids.  (0, 0, nil) for a
	# thing that is not a drink.
	pour:	fn(itemuse: string): (int, int, list of string);
	raising:	fn(itemuse: string): int;
	unfit:	fn(c: ref Character, it: ref Item): string;
	rawdamage:	fn(actor: ref Character, target: ref Character, a: ref Ability): int;
	# How much likelier it is to miss, in a hundred, with an attack of any kind.
	unsteady:	fn(c: ref Character): int;
	# How much harder they are to hit for being in a wall's shadow, which
	# nobody on fire is; and out of it with them, 1 if they were in it.
	unseen:	fn(c: ref Character): int;
	reveal:	fn(c: ref Character): int;
	attackaccuracy:	fn(actor: ref Character, target: ref Character, a: ref Ability): int;
	critchance:	fn(c: ref Character, class: string): int;
	attackdamagewith:	fn(actor: ref Character, target: ref Character, a: ref Ability,
		rng: ref Rng->State, more, mult: int): (int, int);
	attackdamagecrit:	fn(actor: ref Character, target: ref Character, a: ref Ability,
		rng: ref Rng->State): (int, int);
	attackdamage:	fn(actor: ref Character, target: ref Character, a: ref Ability,
				rng: ref Rng->State): int;

	xptonext:	fn(level: int): int;
	gainxp:	fn(c: ref Character, amount: int): int;	# levels gained
	spendpoint:	fn(c: ref Character, stat: int): int;
};
