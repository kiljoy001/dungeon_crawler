implement Loot;

include "data.m";

include "loot.m";

rngmod: Rng;

inits()
{
	if(rngmod == nil)
		rngmod = load Rng Rng->PATH;
}

# Loot is rolled by what it is worn as, then for which: weapons
# three times as often as each of the rest.
slots := array[] of {
	"weapon", "weapon", "weapon", "armor", "helm", "gloves", "boots",
	"charm", "ring", "amulet",
};

countitems(cat: ref Data->Catalog, slot: string, level: int): int
{
	n := 0;
	for(l := cat.items; l != nil; l = tl l)
		if((hd l).tier > 0 && (hd l).tier <= level && (hd l).slot == slot)
			n++;
	return n;
}

baseat(cat: ref Data->Catalog, slot: string, level, n: int): ref Rules->Item
{
	for(l := cat.items; l != nil; l = tl l){
		it := hd l;
		if(it.tier <= 0 || it.tier > level || it.slot != slot)
			continue;
		if(n-- == 0)
			return it;
	}
	return nil;
}

pickbase(cat: ref Data->Catalog, rng: ref Rng->State, level: int): ref Rules->Item
{
	k := rngmod->range(rng, len slots);
	for(i := 0; i < len slots; i++){
		slot := slots[(k + i) % len slots];
		n := countitems(cat, slot, level);
		if(n > 0)
			return baseat(cat, slot, level, rngmod->range(rng, n));
	}
	return nil;
}

countaffix(cat: ref Data->Catalog, kind: string): int
{
	n := 0;
	for(l := cat.affixes; l != nil; l = tl l)
		if((hd l).kind == kind)
			n++;
	return n;
}

affixat(cat: ref Data->Catalog, kind: string, n: int): ref Data->Affix
{
	for(l := cat.affixes; l != nil; l = tl l){
		a := hd l;
		if(a.kind != kind)
			continue;
		if(n == 0)
			return a;
		n--;
	}
	return nil;
}

hasstr(l: list of string, s: string): int
{
	for(; l != nil; l = tl l)
		if(hd l == s)
			return 1;
	return 0;
}

pickrarity(cat: ref Data->Catalog, rng: ref Rng->State,
	forced: string): ref Data->Rarity
{
	if(forced != ""){
		for(l := cat.rarities; l != nil; l = tl l)
			if((hd l).id == forced)
				return hd l;
	}
	total := 0;
	for(l := cat.rarities; l != nil; l = tl l)
		total += (hd l).weight;
	if(total <= 0)
		return nil;
	roll := rngmod->range(rng, total);
	for(l = cat.rarities; l != nil; l = tl l){
		r := hd l;
		if(roll < r.weight)
			return r;
		roll -= r.weight;
	}
	return nil;
}

applyaffix(li: ref Rules->Item, a: ref Data->Affix, level: int)
{
	v := a.delta + (level - 1) * a.scale / 2;
	case a.stat {
	"power" =>	li.power += v;
	"defense" =>	li.defense += v;
	"physical" =>	li.physical += v;
	"agility" =>	li.agility += v;
	"willpower" =>	li.willpower += v;
	"charisma" =>	li.charisma += v;
	"intelligence" =>	li.intelligence += v;
	}
}

newid(rng: ref Rng->State): string
{
	inits();
	return "loot-" + string (int rngmod->nextu(rng)) + "-" +
		string (int rngmod->nextu(rng));
}

smoke(li: ref Rules->Item, rng: ref Rng->State)
{
	inits();
	if(li == nil || li.wtype != "censer")
		return;
	ids := array[] of { "sear", "poison", "magic" };
	says := array[] of { "burns", "poisons", "gives magic back" };
	li.smoke = "";
	what := "";
	# One wide draw for the three: the low bits of draws in a row are not
	# free of each other.
	mix := rngmod->range(rng, 1000) / 125;
	for(i := 0; i < len ids; i++){
		if((mix & (1 << i)) == 0)
			continue;
		if(what != ""){
			li.smoke += " ";
			what += ", ";
		}
		li.smoke += ids[i];
		what += says[i];
	}
	if(what == "")
		what = "is only smoke";
	li.text = "Its smoke " + what + ".  " + li.text;
}

gen(cat: ref Data->Catalog, rng: ref Rng->State, level: int,
	forced: string): ref Rules->Item
{
	inits();
	if(cat == nil || rng == nil || cat.rarities == nil ||
		cat.affixes == nil || level < 1)
		return nil;
	r := pickrarity(cat, rng, forced);
	if(r == nil)
		return nil;
	b := pickbase(cat, rng, level);
	if(b == nil)
		return nil;

	li := ref Rules->Item("", b.name, b.slot, b.use, b.stat, b.text,
		b.wtype,
		b.power * r.mult / 100, b.scale,
		b.defense * r.mult / 100, 0,
		b.price * r.mult / 100,
		b.physical, b.agility, b.willpower, b.charisma,
		b.intelligence, r.id, 1, level, 0,
		b.requires, "");

	pre := "";
	suf := "";
	chosen: list of string;
	for(i := 0; i < r.affixes; i++){
		kind := "prefix";
		if(i == 1 || i == 2)
			kind = "suffix";
		if(countaffix(cat, kind) == 0)
			continue;
		a: ref Data->Affix;
		for(try := 0; try < 8; try++){
			a = affixat(cat, kind, rngmod->range(rng,
				countaffix(cat, kind)));
			# Power is a weapon's: on anything worn it would do nothing.
			if(a != nil && a.stat == "power" && b.slot != "weapon")
				a = nil;
			if(a != nil && !hasstr(chosen, a.id))
				break;
		}
		if(a == nil || hasstr(chosen, a.id))
			continue;
		chosen = a.id :: chosen;
		applyaffix(li, a, level);
		if(kind == "prefix")
			pre += a.text + " ";
		else if(suf == "")
			suf = " " + a.text;
		else
			suf += " " + a.text;
	}
	li.name = pre + b.name + suf;
	li.price += level*2 + len chosen*3;
	li.id = newid(rng);
	li.text = b.text + "  " + r.text + " level " + string level + ".";
	smoke(li, rng);
	return li;
}

