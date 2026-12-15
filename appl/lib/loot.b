implement Loot;

include "data.m";

include "loot.m";

rngmod: Rng;

inits()
{
	if(rngmod == nil)
		rngmod = load Rng Rng->PATH;
}

countitems(cat: ref Data->Catalog, level: int): int
{
	n := 0;
	for(l := cat.items; l != nil; l = tl l){
		it := hd l;
		if(it.tier > 0 && it.tier <= level &&
			(it.slot == "weapon" || it.slot == "armor" ||
			it.slot == "charm"))
			n++;
	}
	return n;
}

baseat(cat: ref Data->Catalog, level, n: int): ref Rules->Item
{
	for(l := cat.items; l != nil; l = tl l){
		it := hd l;
		if(it.tier <= 0 || it.tier > level)
			continue;
		if(it.slot != "weapon" && it.slot != "armor" &&
			it.slot != "charm")
			continue;
		if(n == 0)
			return it;
		n--;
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
	ni := countitems(cat, level);
	if(ni == 0)
		return nil;
	b := baseat(cat, level, rngmod->range(rng, ni));
	if(b == nil)
		return nil;

	li := ref Rules->Item("", b.name, b.slot, b.use, b.stat, b.text,
		b.wtype,
		b.power * r.mult / 100, b.scale,
		b.defense * r.mult / 100, 0,
		b.price * r.mult / 100,
		b.physical, b.agility, b.willpower, b.charisma,
		b.intelligence, r.id, 1, level, 0);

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
	li.id = "loot-" + string (int rngmod->nextu(rng)) + "-" +
		string (int rngmod->nextu(rng));
	li.text = b.text + "  " + r.text + " level " + string level + ".";
	return li;
}

