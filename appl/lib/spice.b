implement Spice;

include "data.m";
include "spice.m";

rngmod: Rng;

inits()
{
	if(rngmod == nil)
		rngmod = load Rng Rng->PATH;
}

count(cat: ref Data->Catalog, category: string): int
{
	if(cat == nil)
		return 0;
	n := 0;
	for(l := cat.spice; l != nil; l = tl l)
		if((hd l).category == category)
			n++;
	return n;
}

nth(cat: ref Data->Catalog, category: string, k: int): string
{
	for(l := cat.spice; l != nil; l = tl l){
		e := hd l;
		if(e.category != category)
			continue;
		if(k == 0)
			return e.text;
		k--;
	}
	return "";
}

draw(cat: ref Data->Catalog, category: string,
	rng: ref Rng->State): string
{
	if(cat == nil || rng == nil)
		return "";
	inits();
	if(rngmod == nil)
		return "";
	n := count(cat, category);
	if(n == 0)
		return "";
	return nth(cat, category, rngmod->range(rng, n));
}

hash(s: string): int
{
	h := 0;
	for(i := 0; i < len s; i++)
		h = (h*31 + int s[i]) & 16r7FFFFFFF;
	h = (h ^ (h >> 13)) & 16r7FFFFFFF;
	h = (h*17 + (h >> 7)) & 16r7FFFFFFF;
	return h;
}

drawh(cat: ref Data->Catalog, category: string, key: string): string
{
	if(cat == nil)
		return "";
	n := count(cat, category);
	if(n == 0)
		return "";
	return nth(cat, category, hash(key) % n);
}
