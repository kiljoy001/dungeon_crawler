include "rules.m";

Data: module
{
	PATH: con "/dis/lib/vault/data.dis";

	# An enemy template.  Health and gold may be fixed or a range;
	# ranges are rolled when an instance is created.
	Enemy: adt
	{
		id, name: string;
		stats: Rules->Stats;
		hmin, hmax, hfixed: int;
		abilities: list of string;
		ai, target, loot, text: string;
		xp, gmin, gmax, boss: int;
	};

	Encounter: adt
	{
		id, name: string;
		enemies: list of string;
		flee: int;
		text: string;
	};

	Floor: adt
	{
		id, name: string;
		depth, width, height, rate, calm: int;
		encounters: list of (string, int);	# enemy id, weight
		fixedgroup: string;				# encounter id or ""
		chests: list of (int, string);		# cell index, item id
		boss: string;				# enemy or encounter id or ""
		map: string;				# rows separated by newline
	};

	Catalog: adt
	{
		abilities: list of ref Rules->Ability;
		items: list of ref Rules->Item;
		effects: list of ref Rules->Effect;
		enemies: list of ref Enemy;
		floors: list of ref Floor;
		encounters: list of ref Encounter;
	};

	loadtext:	fn(abilities, effects, items, enemies: string): (ref Catalog, string);
	loadtextfull:	fn(abilities, effects, items, enemies, floors, encounters: string):
			(ref Catalog, string);
	loaddir:	fn(dir: string): (ref Catalog, string);
	check:	fn(cat: ref Catalog): string;

	findability:	fn(cat: ref Catalog, id: string): ref Rules->Ability;
	finditem:	fn(cat: ref Catalog, id: string): ref Rules->Item;
	findeffect:	fn(cat: ref Catalog, id: string): ref Rules->Effect;
	findenemy:	fn(cat: ref Catalog, id: string): ref Enemy;
	findfloor:	fn(cat: ref Catalog, id: string): ref Floor;
	findencounter:	fn(cat: ref Catalog, id: string): ref Encounter;

	parseint:	fn(s: string, def: int): int;
	parserange:	fn(s: string): (int, int, int);	# min, max, fixed
};
