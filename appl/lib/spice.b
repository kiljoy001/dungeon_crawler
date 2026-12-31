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

# Names.  A head, sometimes a middle, and a tail; a try that is too
# long, stutters, or is a word already is made again.
NAMEMAX: con 7;

heads := array[] of {
	"Al", "Ald", "Bar", "Bel", "Ber", "Bran", "Bryn", "Cal",
	"Ced", "Cor", "Dar", "Del", "Dun", "Ead", "Ed", "Eld", "Ell",
	"Fen", "Gar", "Ger", "Gil", "God", "Had", "Hal", "Har", "Hel",
	"Hob", "Jor", "Kel", "Ken", "Lam", "Lor", "Mal", "Mar", "Mer",
	"Mort", "Ner", "Nor", "Os", "Per", "Ros", "Row", "Sab", "Sel",
	"Tam", "Thal", "Tor", "Ul", "Ver", "Wil", "Win", "Wyn",
};

mids := array[] of { "", "", "ar", "el", "in", "or" };

tails := array[] of {
	"a", "ald", "an", "ard", "en", "ena", "ery", "eth", "ia",
	"ian", "ic", "in", "is", "ith", "ock", "olf", "on", "und",
	"us", "win",
};

notnames := array[] of {
	"Baron", "Caloric", "Delis", "Gerund", "Halon", "Lama",
	"Malaria", "Rosin", "Torus", "Winery",
};

elfheads := array[] of {
	"Ael", "Vael", "Thal", "Ilva", "Cor", "Nim", "Sael", "Orel",
	"Eil", "Lue", "Myr", "Sil", "Fael", "Ith", "Naer", "Ysel",
};

elftails := array[] of {
	"ora", "ith", "une", "eth", "hael", "ael", "enna", "ien",
	"wyn", "aris", "uil", "oth", "ane", "iel", "essa", "olan",
};

# Whether a pair of letters is said twice running, as in "Harar".
stutters(s: string): int
{
	for(i := 0; i + 4 <= len s; i++)
		if(s[i:i+2] == s[i+2:i+4])
			return 1;
	return 0;
}

# 0 .. n-1 by the high bits of the draw.  Rng->range takes the low ones,
# which in this generator follow one another closely: three in a row
# for a name's parts gave a fifth fewer names.
below(rng: ref Rng->State, n: int): int
{
	return int ((big rngmod->nextu(rng) * big n) >> 31);
}

person(rng: ref Rng->State): string
{
	if(rng == nil)
		return "";
	inits();
	if(rngmod == nil)
		return "";
	name := "";
	for(tries := 0; tries < 50; tries++){
		name = heads[below(rng, len heads)] +
			mids[below(rng, len mids)] +
			tails[below(rng, len tails)];
		bad := len name > NAMEMAX || stutters(name);
		for(i := 0; i < len notnames; i++)
			if(notnames[i] == name)
				bad = 1;
		if(!bad)
			return name;
	}
	return "Oren";
}

elf(rng: ref Rng->State): string
{
	if(rng == nil)
		return "";
	inits();
	if(rngmod == nil)
		return "";
	return elfheads[below(rng, len elfheads)] +
		elftails[below(rng, len elftails)];
}

fill(text: string, names: array of (string, string)): string
{
	out := "";
	for(i := 0; i < len text; ){
		k := 0;
		for(; k < len names; k++){
			(mark, name) := names[k];
			if(i + len mark <= len text && text[i:i + len mark] == mark){
				out += name;
				i += len mark;
				break;
			}
		}
		if(k == len names)
			out[len out] = text[i++];
	}
	return out;
}
