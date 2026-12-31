implement Event;

include "sys.m";
	sys: Sys;
include "game.m";
	game: Game;
	data: Data;
include "history.m";
	history: History;
include "spice.m";
	spice: Spice;
include "pub.m";
	pub: Pub;
include "lore.m";
	lore: Lore;
include "event.m";

rules: Rules;
rngmod: Rng;

inits()
{
	if(sys != nil)
		return;
	sys = load Sys Sys->PATH;
	game = load Game Game->PATH;
	data = load Data Data->PATH;
	history = load History History->PATH;
	spice = load Spice Spice->PATH;
	pub = load Pub Pub->PATH;
	lore = load Lore Lore->PATH;
	rules = load Rules Rules->PATH;
	rngmod = load Rng Rng->PATH;
	nouns = ref Data->Event;
}

below(r: ref Rng->State, n: int): int
{
	if(n <= 1)
		return 0;
	return int ((big rngmod->nextu(r) * big n) >> 31);
}

hash(s: string): int
{
	h := 7;
	for(i := 0; i < len s; i++)
		h = (h * 31 + s[i]) & 16r7FFFFFFF;
	h ^= h >> 15;
	h = (h * 16r2545 + 12345) & 16r7FFFFFFF;
	return h ^ (h >> 13);
}

# Dice of their own, made from the run and the moment, so that nothing else
# of the run moves for an event and a loaded game goes as it went.
dice(g: ref Game->State, what: string): ref Rng->State
{
	r := rngmod->new(big hash(string g.run.seed + ":" + string g.run.playtime + ":" + what));
	for(i := 0; i < 3; i++)
		rngmod->nextu(r);
	return r;
}

words(s: string): list of string
{
	(nil, l) := sys->tokenize(s, " ");
	return l;
}

member(w, s: string): int
{
	for(l := words(s); l != nil; l = tl l)
		if(hd l == w)
			return 1;
	return 0;
}

# "gold:5d" is ("gold", "5d").
halves(s: string): (string, string)
{
	for(i := 0; i < len s; i++)
		if(s[i] == ':')
			return (s[0:i], s[i+1:]);
	return (s, "");
}

# The table by its moments, sorted out once.
Moment: adt
{
	at: string;
	l: array of ref Data->Event;
};
moments: list of ref Moment;
sorted: ref Data->Catalog;

eventsat(cat: ref Data->Catalog, at: string): array of ref Data->Event
{
	if(sorted != cat){
		moments = nil;
		sorted = cat;
	}
	for(m := moments; m != nil; m = tl m)
		if((hd m).at == at)
			return (hd m).l;
	n := 0;
	for(l := cat.events; l != nil; l = tl l)
		if(member(at, (hd l).at))
			n++;
	a := array[n] of ref Data->Event;
	n = 0;
	for(l = cat.events; l != nil; l = tl l)
		if(member(at, (hd l).at))
			a[n++] = hd l;
	moments = ref Moment(at, a) :: moments;
	return a;
}

last(g: ref Game->State): int
{
	n := -GAP;
	for(l := g.run.facts; l != nil; l = tl l)
		if((hd l).verb == "event" && (hd l).day > n)
			n = (hd l).day;
	return n;
}

happened(g: ref Game->State): int
{
	n := 0;
	for(l := g.run.facts; l != nil; l = tl l)
		if((hd l).verb == "event")
			n++;
	return n;
}

did(g: ref Game->State, tag: string): int
{
	inits();
	return lore->has(g.run, "did", tag);
}

# Stands for an event of the nouns, until the facts say which: see meet.
nouns: ref Data->Event;

rolled(g: ref Game->State, at: string): list of ref Data->Event
{
	inits();
	if(g == nil || g.run == nil || g.cat == nil || g.walk == nil)
		return nil;
	if(int g.run.playtime - last(g) < GAP)
		return nil;
	a := eventsat(g.cat, at);
	r := dice(g, at);
	out: list of ref Data->Event;
	# Starting anywhere: none is before another for its place in the table.
	k := below(r, len a);
	for(i := 0; i < len a; i++)
		if(below(r, a[i].odds) == 0)
			out = a[(i + k) % len a] :: out;
	if(at == "step" && below(r, NOUNODDS) == 0)
		out = nouns :: out;
	return out;
}

# "a+b" cut at the mark, and "" when there is none.
cut(s: string, mark: int): (string, string)
{
	for(i := 0; i < len s; i++)
		if(s[i] == mark)
			return (s[0:i], s[i+1:]);
	return (s, "");
}

# Which facts have asked already this run, and which have answered.
spent(g: ref Game->State): (list of string, list of string)
{
	a, b: list of string;
	for(l := g.run.facts; l != nil; l = tl l)
		if((hd l).verb == "event"){
			(x, y) := cut((hd l).what, '+');
			if(y != "")
				(a, b) = (x :: a, y :: b);
		}
	return (a, b);
}

# Two nouns whose facts, as things stand, lead the one to the other.
meet(g: ref Game->State, facts: list of ref Save->Fact): ref Data->Event
{
	r := dice(g, "nouns");
	(asked, answered) := spent(g);
	a: ref Data->Noun;
	fa: ref Data->NounFact;
	n := 0;
	for(l := g.cat.nouns; l != nil; l = tl l){
		f := lore->so(facts, hd l);
		if(f != nil && f.leads != "" && (hd l).look == 0 && !has(asked, (hd l).id + "." + f.id) && below(r, ++n) == 0)
			(a, fa) = (hd l, f);
	}
	if(a == nil)
		return nil;
	return towards(g, facts, r, a, fa, answered);
}

# What a, with this fact, leads the party to.
towards(g: ref Game->State, facts: list of ref Save->Fact, r: ref Rng->State,
	a: ref Data->Noun, fa: ref Data->NounFact, answered: list of string): ref Data->Event
{
	b: ref Data->Noun;
	fb: ref Data->NounFact;
	n := 0;
	for(l := g.cat.nouns; l != nil; l = tl l){
		f := lore->so(facts, hd l);
		if(f != nil && hd l != a && member((hd l).kind, fa.leads) && !has(answered, (hd l).id + "." + f.id) && below(r, ++n) == 0)
			(b, fb) = (hd l, f);
	}
	if(b == nil)
		return nil;
	return pair(a, fa, b, fb);
}

astray(g: ref Game->State, facts: list of ref Save->Fact): ref Data->Noun
{
	inits();
	if(g == nil || g.run == nil || g.cat == nil || g.walk == nil)
		return nil;
	r := rngmod->new(big hash(string g.run.seed + ":astray:" + g.walk.f.id + ":" + string g.walk.f.roomseed));
	rngmod->nextu(r);
	if(below(r, ASTRAY) != 0)
		return nil;
	(asked, nil) := spent(g);
	who: ref Data->Noun;
	n := 0;
	for(l := g.cat.nouns; l != nil; l = tl l){
		f := lore->so(facts, hd l);
		if((hd l).look != 0 && f != nil && f.leads != "" && !has(asked, (hd l).id + "." + f.id) && below(r, ++n) == 0)
			who = hd l;
	}
	return who;
}

met(g: ref Game->State, ch: ref History->Chronicle, facts: list of ref Save->Fact, who: string, behind: int): ref Happening
{
	inits();
	n := lore->noun(g.cat, who);
	if(n == nil)
		return nil;
	f := lore->so(facts, n);
	(asked, answered) := spent(g);
	if(f == nil || f.leads == "" || has(asked, n.id + "." + f.id))
		return nil;
	e := towards(g, facts, dice(g, "met"), n, f, answered);
	if(e == nil)
		return nil;
	h := fits(g, ch, facts, e);
	if(h == nil)
		return nil;
	g.run.facts = append(g.run.facts, ref Save->Fact("event", "", e.id, "", int g.run.playtime));
	if(behind && n.jump != "")
		h.text = n.jump + " " + h.text;
	return h;
}

change(n: ref Data->Noun, goes: string): string
{
	if(goes == "")
		return "";
	return " is:" + n.id + "." + goes;
}

pair(a: ref Data->Noun, fa: ref Data->NounFact, b: ref Data->Noun, fb: ref Data->NounFact): ref Data->Event
{
	names := array[] of { ("{it}", b.name), ("{by}", a.name) };
	return ref Data->Event(a.id + "." + fa.id + "+" + b.id + "." + fb.id, "step", "", "", "",
		spice->fill(fa.open + " " + fb.show + " " + fa.ask, names), NOUNODDS, 0,
		fa.does + " " + fb.turndo + change(a, fa.goes) + change(b, fb.turnto),
		spice->fill(fa.take + " " + fb.turn, names), "", "",
		fa.nodo + change(a, fa.nogoes), spice->fill(fa.no, names));
}

paired(cat: ref Data->Catalog, id: string): ref Data->Event
{
	inits();
	(x, y) := cut(id, '+');
	if(y == ""){
		for(l := cat.events; l != nil; l = tl l)
			if((hd l).id == id)
				return hd l;
		return nil;
	}
	(a, fa) := nounfact(cat, x);
	(b, fb) := nounfact(cat, y);
	if(fa == nil || fb == nil)
		return nil;
	return pair(a, fa, b, fb);
}

nounfact(cat: ref Data->Catalog, s: string): (ref Data->Noun, ref Data->NounFact)
{
	(x, y) := cut(s, '.');
	n := lore->noun(cat, x);
	if(n == nil)
		return (nil, nil);
	return (n, lore->nounfact(n, y));
}

pairs(cat: ref Data->Catalog): list of string
{
	inits();
	out: list of string;
	for(l := cat.nouns; l != nil; l = tl l)
		for(f := (hd l).facts; f != nil; f = tl f)
			if((hd f).leads != "")
				for(m := cat.nouns; m != nil; m = tl m)
					if(hd m != hd l && member((hd m).kind, (hd f).leads))
						for(k := (hd m).facts; k != nil; k = tl k)
							out = (hd l).id + "." + (hd f).id + "+" + (hd m).id + "." + (hd k).id :: out;
	return out;
}

standing(m: ref Save->Member): int
{
	return m != nil && m.c != nil && m.c.hp > 0;
}

floorname(g: ref Game->State): string
{
	return history->midplace(history->placename(g.walk.f.name));
}

carried(g: ref Game->State, id: string): int
{
	for(l := g.run.bag; l != nil; l = tl l){
		(it, n) := hd l;
		if(it == id && n > 0)
			return 1;
	}
	return 0;
}

# "depth>=3" is ("depth", 1, 3), "gold<=5" ("gold", -1, 5); 0 for no comparison.
compare(s: string): (string, int, int)
{
	for(i := 0; i + 2 < len s; i++)
		if((s[i] == '<' || s[i] == '>') && s[i+1] == '='){
			way := 1;
			if(s[i] == '<')
				way = -1;
			return (s[0:i], way, int s[i+2:]);
		}
	return (s, 0, 0);
}

best(g: ref Game->State, stat: int): (int, int)
{
	most := who := -1;
	for(i := 0; i < len g.run.party; i++)
		if(standing(g.run.party[i])){
			v := rules->effective_stat(g.run.party[i].c, stat);
			if(v > most)
				(most, who) = (v, i);
		}
	return (most, who);
}

# Whether one of an event's wants is so, and the hero who makes it so, or -1.
holds(g: ref Game->State, ch: ref History->Chronicle, facts: list of ref Save->Fact, want: string): (int, int)
{
	if(want[0] == '!'){
		(ok, nil) := holds(g, ch, facts, want[1:]);
		return (!ok, -1);
	}
	(what, way, n) := compare(want);
	if(way != 0){
		v := who := -1;
		case what {
		"depth" =>	v = g.walk.f.depth;
		"gold" =>	v = g.run.gold;
		"day" =>	v = game->restocks(g);
		"steps" =>	v = int g.run.playtime;
		"level" =>
			for(i := 0; i < len g.run.party; i++)
				if(g.run.party[i] != nil && g.run.party[i].c.level > v)
					v = g.run.party[i].c.level;
		* =>
			(v, who) = best(g, rules->statindex(statname(what)));
		}
		return (way > 0 && v >= n || way < 0 && v <= n, who);
	}
	arg: string;
	(what, arg) = halves(want);
	case what {
	"hurt" or "down" or "calling" =>
		for(i := 0; i < len g.run.party; i++){
			m := g.run.party[i];
			if(m == nil || m.c == nil)
				continue;
			if(what == "down" && m.c.hp <= 0 ||
				what == "hurt" && m.c.hp > 0 && m.c.hp * 2 < rules->charmaxhp(m.c) ||
				what == "calling" && m.c.hp > 0 && m.c.calling == arg)
				return (1, i);
		}
		return (0, -1);
	"has" =>
		return (carried(g, arg), -1);
	"did" =>
		return (did(g, arg), -1);
	"is" =>
		(n, f) := nounfact(g.cat, arg);
		return (f != nil && lore->so(facts, n) == f, -1);
	"in" =>
		return (floorname(g) == place(arg), -1);
	"burden" =>
		return (ch != nil && history->floorburden(ch, g.walk.f.name, g.walk.f.depth) == arg, -1);
	"trouble" =>
		return (ch != nil && history->problemslug(ch) == arg, -1);
	}
	return (0, -1);
}

statname(s: string): string
{
	case s {
	"phy" =>	return "physical";
	"agi" =>	return "agility";
	"wil" =>	return "willpower";
	"cha" =>	return "charisma";
	"int" =>	return "intelligence";
	}
	return "";
}

place(s: string): string
{
	case s {
	"stair" =>	return "the upper stair";
	"cistern" =>	return "the cistern";
	"ash" =>	return "the ash vault";
	"works" =>	return "the buried works";
	}
	return "";
}

# One of the facts an event is about, any that will do: "tool here", "fell".
bound(g: ref Game->State, want: string, facts: list of ref Save->Fact, r: ref Rng->State): ref Save->Fact
{
	w := words(want);
	here := "";
	if(tl w != nil)
		here = floorname(g);
	got: ref Save->Fact;
	n := 0;
	for(l := facts; l != nil; l = tl l){
		f := hd l;
		if(f.verb != hd w || here != "" && f.place != here)
			continue;
		if(below(r, ++n) == 0)
			got = f;
	}
	return got;
}

mentions(s, w: string): int
{
	for(i := 0; i + len w <= len s; i++)
		if(s[i:i + len w] == w)
			return 1;
	return 0;
}

all(e: ref Data->Event): string
{
	return e.text + " " + e.say + " " + e.bad + " " + e.no;
}

choose(g: ref Game->State, ch: ref History->Chronicle, facts: list of ref Save->Fact,
	l: list of ref Data->Event): ref Happening
{
	inits();
	for(; l != nil; l = tl l){
		e := hd l;
		if(e == nouns && (e = meet(g, facts)) == nil)
			continue;
		h := fits(g, ch, facts, e);
		if(h != nil){
			g.run.facts = append(g.run.facts, ref Save->Fact("event", "", h.e.id, "", int g.run.playtime));
			return h;
		}
	}
	return nil;
}

append(l: list of ref Save->Fact, f: ref Save->Fact): list of ref Save->Fact
{
	if(l == nil)
		return f :: nil;
	return hd l :: append(tl l, f);
}

fits(g: ref Game->State, ch: ref History->Chronicle, facts: list of ref Save->Fact, e: ref Data->Event): ref Happening
{
	if(lore->has(g.run, "event", e.id))
		return nil;
	hero := -1;
	for(w := words(e.when); w != nil; w = tl w){
		(ok, who) := holds(g, ch, facts, hd w);
		if(!ok)
			return nil;
		if(who >= 0)
			hero = who;
	}
	r := dice(g, e.id);
	f := ref Save->Fact("", "", "", "", 0);
	if(e.fact != ""){
		f = bound(g, e.fact, facts, r);
		if(f == nil)
			return nil;
	}
	up: list of int;
	for(i := 0; i < len g.run.party; i++)
		if(standing(g.run.party[i]) && i != hero)
			up = i :: up;
	if(hero < 0){
		if(up == nil)
			return nil;
		hero = nthof(up, below(r, len up));
		up = without(up, hero);
	}
	other := "";
	if(up != nil)
		other = g.run.party[nthof(up, below(r, len up))].c.name;
	else if(mentions(all(e), "{other}"))
		return nil;
	foe := "";
	if(g.walk.f.encounters != nil){
		(id, nil) := hd g.walk.f.encounters;
		foe = lower(foename(g.cat, id));
	}else if(mentions(all(e), "{foe}"))
		return nil;
	what := f.what;
	case f.verb {
	"tool" or "took" or "gave" or "sold" =>
		what = history->called(what);
	}
	town := faction := "";
	if(ch != nil)
		(town, faction) = (ch.town, ch.faction);
	cast := "";
	if(e.cast != ""){
		# the same person for the same part all through the run
		cr := rngmod->new(big hash(string g.run.seed + ":" + e.cast));
		rngmod->nextu(cr);
		cast = spice->person(cr);
	}
	h := ref Happening(e, "", array[] of {
		("{hero}", g.run.party[hero].c.name), ("{other}", other),
		("{lead}", g.run.party[0].c.name),
		("{who}", f.who), ("{what}", what), ("{place}", f.place),
		("{here}", floorname(g)), ("{town}", town), ("{faction}", faction),
		("{foe}", foe), ("{cast}", cast), ("{gold}", ""), ("{prize}", ""),
	}, hero, r);
	if(mentions(e.id, "+")){
		more := lore->nounnames(g.cat, ch, g.run.seed);
		names := array[len h.names + len more] of (string, string);
		names[0:] = h.names;
		names[len h.names:] = more;
		h.names = names;
	}
	if(asks(h))
		h.text = worded(h, e.text);
	else
		(h.text, nil, nil) = carry(g, h, e.does, e.text);
	return h;
}

nthof(l: list of int, n: int): int
{
	for(; n > 0; n--)
		l = tl l;
	return hd l;
}

without(l: list of int, n: int): list of int
{
	out: list of int;
	for(; l != nil; l = tl l)
		if(hd l != n)
			out = hd l :: out;
	return out;
}

# "an iron helm", "a cuirass", but "twin fangs".
one(s: string): string
{
	n := len s;
	if(n < 2 || s[n-1] == 's' && s[n-2] != 's')
		return s;
	case s[0] {
	'a' or 'e' or 'i' or 'o' or 'u' =>	return "an " + s;
	}
	return "a " + s;
}

foename(cat: ref Data->Catalog, id: string): string
{
	e := data->findenemy(cat, id);
	if(e != nil)
		return e.name;
	return id;
}

lower(s: string): string
{
	if(s != "" && s[0] >= 'A' && s[0] <= 'Z')
		s[0] += 'a' - 'A';
	return s;
}

asks(h: ref Happening): int
{
	return h.e.say != "";
}

# The words with a choice made at each "{this|that}", and then the names.
worded(h: ref Happening, s: string): string
{
	out := "";
	for(i := 0; i < len s; i++){
		if(s[i] != '{'){
			out[len out] = s[i];
			continue;
		}
		for(j := i; j < len s && s[j] != '}'; j++)
			;
		if(j == len s)
			return out + s[i:];
		in := s[i+1:j];
		if(mentions(in, "|")){
			(n, l) := sys->tokenize(in, "|");
			for(k := below(h.dice, n); k > 0; k--)
				l = tl l;
			out += hd l;
		}else
			out += s[i:j+1];
		i = j;
	}
	return capitals(spice->fill(out, h.names));
}

# A name put at the head of a sentence begins with a capital.
capitals(s: string): string
{
	first := 1;
	for(i := 0; i < len s; i++)
		case s[i] {
		'.' or '?' or '!' =>
			# but not after "Now?" when it goes on: he says
			first = i + 1 < len s && (s[i+1] == ' ' || s[i+1] == '"' &&
				(s[i] == '.' || i + 2 < len s && s[i+2] != ' '));
		' ' or '"' =>
			;
		* =>
			if(first && s[i] >= 'a' && s[i] <= 'z')
				s[i] += 'A' - 'a';
			first = 0;
		}
	return s;
}

name(h: ref Happening, mark, val: string)
{
	for(i := 0; i < len h.names; i++){
		(m, nil) := h.names[i];
		if(m == mark)
			h.names[i] = (m, val);
	}
}

settle(g: ref Game->State, h: ref Happening, yes: int): (string, string, int)
{
	inits();
	which := NO;
	if(yes){
		which = YES;
		if(h.e.risk > 0 && below(h.dice, h.e.risk) == 0)
			which = BAD;
	}
	return outcome(g, h, which);
}

outcome(g: ref Game->State, h: ref Happening, which: int): (string, string, int)
{
	inits();
	case which {
	YES =>	return carry(g, h, h.e.does, h.e.say);
	BAD =>	return carry(g, h, h.e.baddo, h.e.bad);
	}
	return carry(g, h, h.e.nodo, h.e.no);
}

# "5d" is five for each floor down.
amount(g: ref Game->State, s: string): int
{
	n := int s;
	if(len s > 0 && s[len s - 1] == 'd'){
		d := g.walk.f.depth;
		if(d < 1)
			d = 1;
		n *= d;
	}
	return n;
}

share(cur, max, percent, least: int): int
{
	cur += max * percent / 100;
	if(cur > max)
		cur = max;
	if(cur < least)
		cur = least;
	return cur;
}

# Do what an event does, and put it in words.
carry(g: ref Game->State, h: ref Happening, doing, text: string): (string, string, int)
{
	foe := "";
	many := 1;
	hero := g.run.party[h.hero].c;
	for(l := words(doing); l != nil; l = tl l){
		(what, arg) := halves(hd l);
		n := amount(g, arg);
		case what {
		"gold" =>
			if(g.run.gold + n < 0)
				n = -g.run.gold;
			g.run.gold += n;
			if(n < 0)
				n = -n;
			name(h, "{gold}", string n);
		"hp" =>
			hero.hp = share(hero.hp, rules->charmaxhp(hero), n, 1);
		"magic" =>
			hero.magic = share(hero.magic, rules->charmaxmagic(hero), n, 0);
		"psycho" =>
			hero.psycho = share(hero.psycho, rules->charmaxpsycho(hero), n, 0);
		"allhp" or "allmagic" or "allpsycho" or "xp" =>
			for(i := 0; i < len g.run.party; i++){
				if(!standing(g.run.party[i]))
					continue;
				c := g.run.party[i].c;
				case what {
				"allhp" =>	c.hp = share(c.hp, rules->charmaxhp(c), n, 1);
				"allmagic" =>	c.magic = share(c.magic, rules->charmaxmagic(c), n, 0);
				"allpsycho" =>	c.psycho = share(c.psycho, rules->charmaxpsycho(c), n, 0);
				"xp" =>	rules->gainxp(c, n);
				}
			}
		"item" =>
			bag(g, arg, 1);
		"take" =>
			bag(g, arg, -1);
		"prize" =>
			it := pub->prize(g.cat, hash(h.e.id + string g.run.seed), g.walk.f.depth);
			if(it != nil){
				bag(g, it.id, 1);
				name(h, "{prize}", one(lower(it.name)));
			}
		"fight" =>
			(foe, arg) = halves(arg);
			if(arg != "")
				many = int arg;
			if(foe == "" && g.walk.f.encounters != nil)
				(foe, nil) = hd g.walk.f.encounters;
		"did" =>
			day := game->restocks(g);
			if(g.walk.f.id != "town")
				day++;		# news when they are next in town
			who := g.run.party[h.hero].c.name;
			lore->add(g.run, day, "did", who, arg, floorname(g));
		"is" =>
			(noun, fact) := cut(arg, '.');
			day := game->restocks(g);
			if(g.walk.f.id != "town")
				day++;
			lore->become(g.run, day, noun, fact);
		"map" =>
			chart(g);
		}
	}
	return (worded(h, text), foe, many);
}

bag(g: ref Game->State, id: string, n: int)
{
	out: list of (string, int);
	found := 0;
	for(l := g.run.bag; l != nil; l = tl l){
		(it, have) := hd l;
		if(it == id){
			have += n;
			found = 1;
		}
		if(have > 0)
			out = (it, have) :: out;
	}
	if(!found && n > 0)
		out = (id, n) :: out;
	g.run.bag = nil;
	for(; out != nil; out = tl out)
		g.run.bag = hd out :: g.run.bag;
}

# Put the stair down, and what is around it, on the party's map.
chart(g: ref Game->State)
{
	rows := g.walk.rows;
	for(y := 0; y < len rows; y++)
		for(x := 0; x < len rows[y]; x++)
			if(rows[y][x] == '>')
				for(j := y - 2; j <= y + 2; j++)
					for(i := x - 2; i <= x + 2; i++)
						if(j >= 0 && j < len rows && j < len g.walk.state.seen &&
							i >= 0 && i < len g.walk.state.seen[j]){
							c := rows[j][i];
							case c {
							'>' or '.' or '#' or '+' or '=' or 'O' =>
								;
							* =>
								# what is hidden stays so
								continue;
							}
							g.walk.state.seen[j][i] = c;
						}
}

add(l: list of string, s: string): list of string
{
	return s :: l;
}

# Whether a text comes to its end: a stop, and its quotation marks in pairs.
whole(s: string): int
{
	if(s == "")
		return 1;
	marks := 0;
	for(i := 0; i < len s; i++)
		if(s[i] == '"')
			marks++;
		else if(s[i] == '\\')
			return 0;
	n := len s - 1;
	while(n > 0 && (s[n] == '"' || s[n] == '\''))
		n--;
	case s[n] {
	'.' or '?' or '!' or ':' =>	return marks % 2 == 0;
	}
	return 0;
}

faults(cat: ref Data->Catalog): list of string
{
	inits();
	out, tags, ids: list of string;
	for(l := cat.events; l != nil; l = tl l){
		e := hd l;
		for(d := words(e.does + " " + e.baddo + " " + e.nodo); d != nil; d = tl d){
			(what, arg) := halves(hd d);
			if(what == "did")
				tags = arg :: tags;
		}
	}
	for(l = cat.events; l != nil; l = tl l){
		e := hd l;
		me := e.id + ": ";
		if(has(ids, e.id))
			out = add(out, me + "twice");
		ids = e.id :: ids;
		if(e.odds < 2)
			out = add(out, me + "no odds");
		if(e.text == "")
			out = add(out, me + "no text");
		for(xl := e.text :: e.say :: e.bad :: e.no :: nil; xl != nil; xl = tl xl)
			if(!whole(hd xl))
				out = add(out, me + "cut short: " + hd xl);
		if(e.risk > 0 && (e.bad == "" || e.say == ""))
			out = add(out, me + "a risk of nothing");
		if(e.risk == 0 && (e.bad != "" || e.baddo != ""))
			out = add(out, me + "a bad end that cannot come");
		if(e.say != "" && e.no == "")
			out = add(out, me + "nothing said to a no");
		if(words(e.at) == nil)
			out = add(out, me + "no moment");
		for(w := words(e.at); w != nil; w = tl w)
			case hd w {
			"step" or "trail" or "street" or "floor" or "town" or "win" or "rest" =>	;
			* =>	out = add(out, me + "no moment " + hd w);
			}
		if(e.fact != ""){
			w = words(e.fact);
			case hd w {
			"sealed" or "broke" or "tool" or "raised" or "war" or "trouble" or "hid" or "fell" or
			"took" or "gave" or "sold" or "slew" or "lost" or "found" =>	;
			* =>	out = add(out, me + "no fact " + hd w);
			}
			if(tl w != nil && hd tl w != "here")
				out = add(out, me + "fact " + e.fact);
		}
		for(w = words(e.when); w != nil; w = tl w){
			s := hd w;
			if(s[0] == '!')
				s = s[1:];
			(what, way, nil) := compare(s);
			if(way != 0){
				case what {
				"depth" or "gold" or "day" or "steps" or "level" =>	;
				* =>
					if(statname(what) == "")
						out = add(out, me + "wants " + s);
				}
				continue;
			}
			arg: string;
			(what, arg) = halves(s);
			ok := 0;
			case what {
			"hurt" or "down" =>	ok = 1;
			"calling" =>	ok = data->findcalling(cat, arg) != nil;
			"has" =>	ok = data->finditem(cat, arg) != nil;
			"did" =>	ok = has(tags, arg);
			"is" =>
				(nil, nf) := nounfact(cat, arg);
				ok = nf != nil;
			"in" =>	ok = place(arg) != "";
			"burden" or "trouble" =>	ok = arg != "";
			}
			if(!ok)
				out = add(out, me + "wants " + s);
		}
		for(d := words(e.does + " " + e.baddo + " " + e.nodo); d != nil; d = tl d){
			if(!effect(cat, hd d))
				out = add(out, me + "does " + hd d);
		}
		if(e.say == "" && mentions(e.does, "fight"))
			out = add(out, me + "a fight nobody asked for");
		if(mentions(all(e), "{cast}") && e.cast == "")
			out = add(out, me + "nobody cast");
		if((mentions(all(e), "{who}") || mentions(all(e), "{what}") || mentions(all(e), "{place}")) && e.fact == "")
			out = add(out, me + "names of no fact");
	}
	for(sl := cat.spice; sl != nil; sl = tl sl)
		if(len (hd sl).category > 5 && (hd sl).category[0:5] == "news."){
			if(!has(tags, (hd sl).category[5:]))
				out = add(out, (hd sl).category + ": news of nothing");
			if(!whole((hd sl).text))
				out = add(out, (hd sl).category + ": cut short: " + (hd sl).text);
		}
	for(nl := cat.nouns; nl != nil; nl = tl nl)
		out = nounfaults(cat, hd nl, out);
	return out;
}

nounfaults(cat: ref Data->Catalog, n: ref Data->Noun, out: list of string): list of string
{
	if(n.name == "" || n.kind != "person" && n.kind != "thing" && n.kind != "place")
		out = add(out, n.id + ": no such kind of thing");
	if(lore->noun(cat, n.id) != n)
		out = add(out, n.id + ": twice");
	starts := 0;
	for(l := n.facts; l != nil; l = tl l){
		f := hd l;
		me := n.id + "." + f.id + ": ";
		if(lore->nounfact(n, f.id) != f)
			out = add(out, me + "twice");
		if(f.start)
			starts++;
		else{
			ways := 0;
			for(o := n.facts; o != nil; o = tl o)
				if((hd o).turnto == f.id || (hd o).goes == f.id || (hd o).nogoes == f.id)
					ways++;
			if(ways == 0)
				out = add(out, me + "can never be so");
		}
		if(f.tell == "" || f.show == "" || f.turn == "")
			out = add(out, me + "not all told");
		for(tl0 := f.tell :: f.show :: f.turn :: f.open :: f.ask :: f.take :: f.no :: nil; tl0 != nil; tl0 = tl tl0)
			if(!whole(hd tl0))
				out = add(out, me + "cut short: " + hd tl0);
		for(g := f.turnto :: f.goes :: f.nogoes :: nil; g != nil; g = tl g)
			if(hd g != "" && lore->nounfact(n, hd g) == nil)
				out = add(out, me + "becomes " + hd g);
		if(f.leads == "")
			continue;
		if(!mentions(f.open, "{it}"))
			out = add(out, me + "leads to nothing");
		if(f.ask == "" || f.take == "" || f.no == "")
			out = add(out, me + "asks and does not answer");
		for(w := words(f.leads); w != nil; w = tl w)
			case hd w {
			"person" or "thing" or "place" =>	;
			* =>	out = add(out, me + "leads to " + hd w);
			}
		for(d := words(f.does + " " + f.nodo); d != nil; d = tl d)
			if(!effect(cat, hd d))
				out = add(out, me + "does " + hd d);
	}
	for(l = n.facts; l != nil; l = tl l)
		for(d := words((hd l).turndo); d != nil; d = tl d)
			if(!effect(cat, hd d))
				out = add(out, n.id + "." + (hd l).id + ": does " + hd d);
	if(starts == 0)
		out = add(out, n.id + ": nothing to begin with");
	return out;
}

# Whether this is something an event can do.
effect(cat: ref Data->Catalog, s: string): int
{
	(what, arg) := halves(s);
	case what {
	"gold" or "hp" or "magic" or "psycho" or "allhp" or "allmagic" or "allpsycho" or "xp" =>
		return int arg != 0;
	"item" or "take" =>	return data->finditem(cat, arg) != nil;
	"prize" or "map" =>	return 1;
	"did" =>	return arg != "";
	"is" =>
		(nil, f) := nounfact(cat, arg);
		return f != nil;
	"fight" =>
		(arg, nil) = halves(arg);
		return arg == "" || data->findenemy(cat, arg) != nil || data->findencounter(cat, arg) != nil;
	}
	return 0;
}

has(l: list of string, s: string): int
{
	for(; l != nil; l = tl l)
		if(hd l == s)
			return 1;
	return 0;
}
