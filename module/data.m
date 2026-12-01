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

	Catalog: adt
	{
		abilities: list of ref Rules->Ability;
		items: list of ref Rules->Item;
		effects: list of ref Rules->Effect;
		enemies: list of ref Enemy;
	};

	loadtext:	fn(abilities, effects, items, enemies: string): (ref Catalog, string);
	loaddir:	fn(dir: string): (ref Catalog, string);
	check:	fn(cat: ref Catalog): string;

	findability:	fn(cat: ref Catalog, id: string): ref Rules->Ability;
	finditem:	fn(cat: ref Catalog, id: string): ref Rules->Item;
	findeffect:	fn(cat: ref Catalog, id: string): ref Rules->Effect;
	findenemy:	fn(cat: ref Catalog, id: string): ref Enemy;

	parseint:	fn(s: string, def: int): int;
	parserange:	fn(s: string): (int, int, int);	# min, max, fixed
};
