include "rules.m";
include "material.m";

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
		shape: string;		# procedural creature family
		back: int;		# fights from behind the front row
		level: int;		# as grown
	};

	Encounter: adt
	{
		id, name: string;
		enemies: list of string;
		flee: int;
		text: string;
	};

	Calling: adt
	{
		id, name: string;
		stats: Rules->Stats;
		ability: string;
		kit: list of string;
		text: string;
	};

	Name: adt
	{
		id, name: string;
	};

	NPC: adt
	{
		id, name, voice, where, text: string;
	};

	RumorTemplate: adt
	{
		id, kind, text: string;
		truth: int;
	};

	# One entry of the spice file: the slot libraries the
	# generators draw from, the way Qud draws from its
	# spice.  Category is dotted ("elements.rust.signs").
	Spice: adt
	{
		category, text: string;
	};

	Affix: adt
	{
		id, kind, text, stat: string;
		delta, scale, weight: int;
	};

	Rarity: adt
	{
		id, text: string;
		weight, affixes, mult, color: int;
	};

	Town: adt
	{
		id, name, map, material: string;
		width, height, rate, calm, lightcolor, lightpower, lightrange,
		ambient, fog, roomseed: int;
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
		material: string;			# material id
		lightcolor, lightpower, lightrange, ambient, fog, roomseed: int;
		outdoor: int;
	};

	# Skills of two or three heroes that meet and become one more blow.
	Combo: adt
	{
		id, name: string;
		parts: array of list of string;	# first forms that will do for each
		target, effect, text: string;
		power: int;		# hundredths of the parts' power together
	};

	# A small thing that happens, now and then: see Event.
	Event: adt
	{
		id, at, when, fact, cast, text: string;
		odds, risk: int;
		does, say, baddo, bad, nodo, no: string;
	};

	# A person, a thing or a place (data/nouns.tab) and the few facts that can
	# be so of it, one at a time.  See Event for what is made of them.
	NounFact: adt
	{
		id: string;
		start: int;		# whether a run may begin with it
		tell: string;		# how the town has it
		show: string;		# what is seen of the noun when another leads to it
		turn, turndo, turnto: string;	# what comes of a yes then, and the fact after
		leads: string;		# the kinds it can lead the party to, or ""
		open, ask: string;	# how it does, with {it} for the other
		take, does, goes: string;	# a yes, and the fact after
		no, nodo, nogoes: string;
	};
	Noun: adt
	{
		id, kind, name: string;	# kind is person, thing or place
		look: int;	# how a person met below is drawn (Folk's walkers), 0 for not at all
		jump: string;	# what they do when they are come up on from behind
		facts: list of ref NounFact;
	};

	Catalog: adt
	{
		abilities: list of ref Rules->Ability;
		items: list of ref Rules->Item;
		effects: list of ref Rules->Effect;
		enemies: list of ref Enemy;
		floors: list of ref Floor;
		encounters: list of ref Encounter;
		callings: list of ref Calling;
		names: list of ref Name;
		npcs: list of ref NPC;
		rumors: list of ref RumorTemplate;
		spice: list of ref Spice;
		materials: list of ref Material->M;
		affixes: list of ref Affix;
		rarities: list of ref Rarity;
		town: ref Town;
		combos: list of ref Combo;
		events: list of ref Event;
		nouns: list of ref Noun;
	};

	loadtext:	fn(abilities, effects, items, enemies: string): (ref Catalog, string);
	loadtextfull:	fn(abilities, effects, items, enemies, floors, encounters,
			callings, names: string): (ref Catalog, string);
	loadnpctext:	fn(cat: ref Catalog, npctext, rumorText: string):
			(ref Catalog, string);
	loadspicetext:	fn(cat: ref Catalog, spicetext: string):
			(ref Catalog, string);
	loadmaterialtext:	fn(cat: ref Catalog, materialtext: string):
			(ref Catalog, string);
	loadloottext:	fn(cat: ref Catalog, affixtext, raritytext: string):
			(ref Catalog, string);
	loadtowntext:	fn(cat: ref Catalog, towntext: string):
			(ref Catalog, string);
	loadcombotext:	fn(cat: ref Catalog, combotext: string):
			(ref Catalog, string);
	loadeventtext:	fn(cat: ref Catalog, eventtext: string):
			(ref Catalog, string);
	loadnountext:	fn(cat: ref Catalog, nountext: string): (ref Catalog, string);
	loaddir:	fn(dir: string): (ref Catalog, string);
	# Whether a town record holds together: one E, R and G, a shop,
	# only the cells a town has, and its doors reached from E; nil if so.
	checktown:	fn(t: ref Town): string;
	check:	fn(cat: ref Catalog): string;

	findability:	fn(cat: ref Catalog, id: string): ref Rules->Ability;
	finditem:	fn(cat: ref Catalog, id: string): ref Rules->Item;
	findeffect:	fn(cat: ref Catalog, id: string): ref Rules->Effect;
	findenemy:	fn(cat: ref Catalog, id: string): ref Enemy;
	findfloor:	fn(cat: ref Catalog, id: string): ref Floor;
	floorbydepth:	fn(cat: ref Catalog, depth: int): ref Floor;
	findencounter:	fn(cat: ref Catalog, id: string): ref Encounter;
	findcalling:	fn(cat: ref Catalog, id: string): ref Calling;
	findname:	fn(cat: ref Catalog, id: string): ref Name;
	findnpc:	fn(cat: ref Catalog, id: string): ref NPC;
	npcfor:	fn(cat: ref Catalog, floor: string): ref NPC;
	findmaterial:	fn(cat: ref Catalog, id: string): ref Material->M;

	callingcount:	fn(cat: ref Catalog): int;
	callingat:	fn(cat: ref Catalog, i: int): ref Calling;
	namecount:	fn(cat: ref Catalog): int;
	nameat:	fn(cat: ref Catalog, i: int): string;
	nameidat:	fn(cat: ref Catalog, i: int): string;

	parseint:	fn(s: string, def: int): int;
	parserange:	fn(s: string): (int, int, int);	# min, max, fixed
};
