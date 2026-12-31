implement Lore;

include "save.m";
	Fact: import Save;
include "history.m";
include "spice.m";
include "pub.m";
include "lore.m";

rngmod: Rng;
spice: Spice;
history: History;

inits()
{
	if(rngmod == nil)
		rngmod = load Rng Rng->PATH;
	if(spice == nil)
		spice = load Spice Spice->PATH;
	if(history == nil)
		history = load History History->PATH;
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

rev(l: list of ref Fact): list of ref Fact
{
	out: list of ref Fact;
	for(; l != nil; l = tl l)
		out = hd l :: out;
	return out;
}

key(f: ref Fact): string
{
	return f.verb + ":" + f.who + ":" + f.what;
}

has(run: ref Save->Run, verb, what: string): int
{
	if(run != nil)
		for(l := run.facts; l != nil; l = tl l)
			if((hd l).verb == verb && (hd l).what == what)
				return 1;
	return 0;
}

add(run: ref Save->Run, day: int, verb, who, what, place: string)
{
	if(run == nil || verb == "")
		return;
	f := ref Fact(verb, who, what, place, day);
	for(l := run.facts; l != nil; l = tl l)
		if(key(hd l) == key(f))
			return;
	run.facts = rev(f :: rev(run.facts));
}

PASSENGER: con "the Dark Passenger";

known(ch: ref History->Chronicle, run: ref Save->Run, mine: list of ref Pub->Deed): list of ref Fact
{
	inits();
	out: list of ref Fact;
	if(run != nil)
		for(l := run.facts; l != nil; l = tl l)
			out = hd l :: out;
	for(; mine != nil; mine = tl mine){
		d := hd mine;
		if(d.ours && d.kind == Pub->FELL)
			out = ref Fact("fell", d.who, d.foe, "the " + nth(d.depth) + " floor", 0) :: out;
	}
	if(ch == nil)
		return rev(out);
	out = ref Fact("trouble", "", ch.problem, ch.town, 0) :: out;
	for(hl := hidden(ch); hl != nil; hl = tl hl)
		out = hd hl :: out;
	out = ref Fact("raised", ch.founder, ch.faction, ch.town, 0) :: out;
	if(ch.factions != nil && tl ch.factions != nil)
		out = ref Fact("war", ch.faction, (hd tl ch.factions).name, trade(ch.tradegood), 0) :: out;
	for(s := ch.sealers; s != nil; s = tl s){
		place := "the vault";
		if((hd s).gospels != nil)
			place = history->midplace(history->placename((hd (hd s).gospels).place));
		out = ref Fact("sealed", (hd s).name, (hd s).burden, place, 0) :: out;
		if(tl s != nil)		# all but the youngest have failed
			out = ref Fact("broke", (hd s).name, (hd s).burden, place, 0) :: out;
		# The first of them went through the seal, and left a shadow.
		if(s == ch.sealers && !has(run, "slew", PASSENGER))
			out = ref Fact("casts", (hd s).name, PASSENGER, place, 0) :: out;
	}
	for(r := ch.relics; r != nil; r = tl r)
		if(!has(run, "took", (hd r).name))
			out = ref Fact("tool", (hd r).sealer, (hd r).name,
				history->midplace(history->placename((hd r).place)), 0) :: out;
	# The nouns, a few after each of the rest, so that nobody has to be heard
	# out about the seals first.
	mixed: list of ref Fact;
	nl := ch.nouns;
	for(out = rev(out); out != nil || nl != nil; ){
		if(out != nil){
			mixed = hd out :: mixed;
			out = tl out;
		}
		for(i := 0; i < 4 && nl != nil; nl = tl nl){
			(who, what) := hd nl;
			if(run == nil || changed(run, who) == nil){
				mixed = ref Fact("is", who, what, "", 0) :: mixed;
				i++;
			}
		}
	}
	return rev(mixed);
}

noun(cat: ref Data->Catalog, id: string): ref Data->Noun
{
	for(l := cat.nouns; l != nil; l = tl l)
		if((hd l).id == id)
			return hd l;
	return nil;
}

nounfact(n: ref Data->Noun, id: string): ref Data->NounFact
{
	for(l := n.facts; l != nil; l = tl l)
		if((hd l).id == id)
			return hd l;
	return nil;
}

changed(run: ref Save->Run, n: string): ref Fact
{
	for(l := run.facts; l != nil; l = tl l)
		if((hd l).verb == "is" && (hd l).who == n)
			return hd l;
	return nil;
}

so(facts: list of ref Fact, n: ref Data->Noun): ref Data->NounFact
{
	for(l := facts; l != nil; l = tl l)
		if((hd l).verb == "is" && (hd l).who == n.id)
			return nounfact(n, (hd l).what);
	return nil;
}

become(run: ref Save->Run, day: int, noun, fact: string)
{
	f := changed(run, noun);
	if(f != nil){
		f.what = fact;
		f.day = day;
	}else
		run.facts = rev(ref Fact("is", noun, fact, "", day) :: rev(run.facts));
}

nounnames(cat: ref Data->Catalog, ch: ref History->Chronicle, seed: big): array of (string, string)
{
	inits();
	keeper := burden := town := faction := "";
	if(ch != nil){
		(town, faction) = (ch.town, ch.faction);
		if(ch.sealers != nil)
			(keeper, burden) = ((hd ch.sealers).name, (hd ch.sealers).burden);
	}
	p := people(cat, ch, seed)[0];
	return array[] of {
		("{keeper}", keeper), ("{burden}", burden), ("{town}", town), ("{faction}", faction),
		("{folk}", p.title), ("{home}", p.name), ("{lost}", p.kin),
	};
}

# What the keepers walled up below, one room for each part of the vault, and
# with what in it.
stores := array[] of {
	"the tools they had left", "the last of the wages", "food for a winter",
	"what they took off the dead", "the lamps they could not carry", "the things people gave them to mind",
};

# No two rooms hold the same.
store(had: list of ref Fact, by: string): string
{
	k := hash(by);
	for(n := 0; n < len stores; n++){
		what := stores[(k + n) % len stores];
		for(l := had; l != nil; l = tl l)
			if((hd l).what == what)
				break;
		if(l == nil)
			return what;
	}
	return stores[k % len stores];
}

hidden(ch: ref History->Chronicle): list of ref Fact
{
	inits();
	out: list of ref Fact;
	if(ch == nil)
		return nil;
	for(s := ch.sealers; s != nil; s = tl s){
		if((hd s).gospels == nil)
			continue;
		place := history->midplace(history->placename((hd (hd s).gospels).place));
		for(l := out; l != nil; l = tl l)
			if((hd l).place == place)
				break;
		if(l == nil)
			out = ref Fact("hid", (hd s).name, store(out, (hd s).name + place + ch.town), place, 0) :: out;
	}
	# Where none of them is said to have worked, one of them did all the same.
	vault := array[] of { "the upper stair", "the cistern", "the ash vault", "the buried works" };
	n := len ch.sealers;
	for(i := 0; i < len vault && n > 0; i++){
		for(l := out; l != nil; l = tl l)
			if((hd l).place == vault[i])
				break;
		if(l != nil)
			continue;
		s := ch.sealers;
		for(k := hash(vault[i] + ch.town + ch.founder) % n; k > 0; k--)
			s = tl s;
		out = ref Fact("hid", (hd s).name, store(out, (hd s).name + vault[i] + ch.town), vault[i], 0) :: out;
	}
	return rev(out);
}

# Whose room it is that was walled up on a floor of this name, or nil.
hiddenat(ch: ref History->Chronicle, floor: string): ref Fact
{
	inits();
	floor = history->midplace(floor);
	for(l := hidden(ch); l != nil; l = tl l){
		p := (hd l).place;
		if(len floor >= len p && floor[0:len p] == p)
			return hd l;
	}
	return nil;
}

# What a war was over: "the copper ring trade".
trade(good: string): string
{
	if(good != "" && good[0] >= 'A' && good[0] <= 'Z')
		good[0] += 'a' - 'A';
	return "the " + good + " trade";
}

nth(n: int): string
{
	case n {
	1 =>	return "first";
	2 =>	return "second";
	3 =>	return "third";
	4 =>	return "fourth";
	5 =>	return "fifth";
	}
	return "deep";
}

ours(f: ref Fact): int
{
	case f.verb {
	"took" or "gave" or "sold" or "slew" or "lost" or "found" =>	return 1;
	"is" =>	return f.day > 0;
	}
	return 0;
}

# The trades: what they are called, how they are drawn, and where the work
# or the want of it takes them.
Trade: adt
{
	id, title: string;
	look: int;
	stops: list of string;
};

trades: array of Trade;

settrades()
{
	if(trades == nil)
		trades = array[] of {
			Trade("lamplighter", "the lamplighter", 0, "square" :: "gate" :: "lowstreet" :: "hatch" :: nil),
			Trade("carrier", "the water carrier", 1, "well" :: "npc town-inn" :: "lowstreet" :: "pub" :: nil),
			Trade("watch", "of the watch", 2, "gate" :: "hatch" :: "square" :: "barn" :: nil),
			Trade("mason", "the mason", 3, "barn" :: "lowstreet" :: "gate" :: "pub" :: nil),
			Trade("shrouds", "the shroud maker", 4, "stair" :: "square" :: "npc town-shop" :: "lowstreet" :: nil),
			Trade("clerk", "the old clerk", 5, "square" :: "pub" :: "npc town-shop" :: "well" :: nil),
		};
}

below(rng: ref Rng->State, n: int): int
{
	return int ((big rngmod->nextu(rng) * big n) >> 31);
}

people(cat: ref Data->Catalog, ch: ref History->Chronicle, seed: big): array of ref Person
{
	inits();
	settrades();
	# Dice of their own: nothing else of the run moves for them.
	rng := rngmod->new(seed * big 69069 + big 4177);
	away := below(rng, len trades);
	places := array[] of { "the upper stair", "the cistern", "the ash vault" };
	used: list of string;
	if(ch != nil){
		used = ch.founder :: nil;
		for(s := ch.sealers; s != nil; s = tl s)
			used = (hd s).name :: used;
	}
	named: list of ref Data->NPC;
	if(cat != nil)
		for(nl := cat.npcs; nl != nil; nl = tl nl)
			if(spice->count(cat, "folk." + (hd nl).id + ".took") > 0)
				named = hd nl :: named;
	out := array[PEOPLE + len named] of ref Person;
	n := 0;
	for(i := 0; i < len trades; i++){
		if(i == away)
			continue;
		t := trades[i];
		name, kin: string;
		(name, used) = newname(rng, used);
		(kin, used) = newname(rng, used);
		out[n] = ref Person(t.id, name, name + " " + t.title, t.look, kin,
			places[below(rng, len places)], (n + 1 + below(rng, PEOPLE - 1)) % PEOPLE, t.stops, "");
		n++;
	}
	for(; named != nil; named = tl named)
		out[n++] = ref Person((hd named).id, (hd named).name, (hd named).name, -1, "", "",
			below(rng, PEOPLE), nil, homeof(cat, (hd named).where));
	return out;
}

# The part of the vault a floor is, as facts name places: "" for the town's.
homeof(cat: ref Data->Catalog, where: string): string
{
	for(l := cat.floors; l != nil; l = tl l)
		if((hd l).id == where && (hd l).depth > 0)
			return history->midplace(history->placename((hd l).name));
	return "";
}

newname(rng: ref Rng->State, used: list of string): (string, list of string)
{
	for(;;){
		n := spice->person(rng);
		taken := 0;
		for(l := used; l != nil; l = tl l)
			if(hd l == n)
				taken = 1;
		if(!taken)
			return (n, n :: used);
	}
}

id(p: ref Person): string
{
	if(p.look < 0)
		return p.trade;
	return "folk:" + p.trade;
}

# News is this many steps of the party's in crossing the town, at the most.
ACROSS: con 60;

knows(p: ref Person, f: ref Fact, seed: big, day, steps: int): int
{
	h := hash(p.trade + ":" + key(f) + ":" + string seed);
	sure := RIGHT;
	if(h / 1000 % 5 == 0)
		sure = WRONG;
	if(ours(f)){
		# The watch has it from the gate.
		if(p.trade == "watch" || p.trade == "town-guard")
			return RIGHT;
		if(day > f.day || day == f.day && steps >= h % ACROSS)
			return sure;
		return NO;
	}
	# Nobody is wrong about where they live.
	if(p.home != "" && f.place == p.home)
		return RIGHT;
	case f.verb {
	"trouble" or "way" or "prize" =>
		return RIGHT;
	"hid" =>
		# A mason knows a wall that was put up after the rest.
		if(p.trade == "mason")
			return RIGHT;
		if(h % 100 < 45)
			return sure;
	"fell" =>
		if(h % 100 < 60)
			return RIGHT;
	"is" =>
		if(h % 100 < 20)
			return sure;
	"raised" or "war" =>
		if(h % 100 < 40)
			return RIGHT;
	* =>
		if(h % 100 < 35)
			return sure;
	}
	return NO;
}

# The same kind of thing said of someone else: how it is got wrong.
muddled(cat: ref Data->Catalog, f: ref Fact, facts: list of ref Fact): ref Fact
{
	if(f.verb == "is"){
		# another of the things it might have been
		n := noun(cat, f.who);
		for(o := n.facts; o != nil; o = tl o)
			if((hd o).start && (hd o).id != f.what)
				return ref Fact(f.verb, f.who, (hd o).id, f.place, f.day);
		return f;
	}
	for(l := facts; l != nil; l = tl l){
		o := hd l;
		if(o.verb == f.verb && o.who != f.who && o.place != f.place)
			return ref Fact(f.verb, f.who, f.what, o.place, f.day);
	}
	for(l = facts; l != nil; l = tl l)
		if((hd l).verb == f.verb && (hd l).who != f.who)
			return ref Fact(f.verb, (hd l).who, f.what, f.place, f.day);
	return f;
}

told(run: ref Save->Run, id, topic: string): int
{
	for(l := run.rumors; l != nil; l = tl l)
		if((hd l).npcid == id && (hd l).topic == topic)
			return 1;
	return 0;
}

worded(run: ref Save->Run, text: string): int
{
	for(l := run.rumors; l != nil; l = tl l)
		if((hd l).text == text)
			return 1;
	return 0;
}

# Their k-th way of saying a kind of thing: "" when they have no more, for
# nobody says the same words twice about two things.
line(cat: ref Data->Catalog, p: ref Person, what: string, k: int): string
{
	return spice->nth(cat, "folk." + p.trade + "." + what, k);
}

# How many things of a kind they have told already, got wrong or not.
toldof(run: ref Save->Run, id, kind: string, truth: int): int
{
	n := 0;
	for(l := run.rumors; l != nil; l = tl l){
		r := hd l;
		if(r.npcid == id && len r.topic > len kind && r.topic[0:len kind] == kind && (truth < 0 || r.truth == truth))
			n++;
	}
	return n;
}

# How often they have been wrong about the party.
mistaken(run: ref Save->Run, id: string): int
{
	return toldof(run, id, "took:", 0) + toldof(run, id, "gave:", 0) + toldof(run, id, "sold:", 0) +
		toldof(run, id, "slew:", 0) + toldof(run, id, "lost:", 0) + toldof(run, id, "found:", 0);
}

tell(cat: ref Data->Catalog, f: ref Fact): string
{
	n := noun(cat, f.who);
	if(n == nil || (nf := nounfact(n, f.what)) == nil)
		return "";
	return nf.tell;
}

say(cat: ref Data->Catalog, run: ref Save->Run, text: string, ch: ref History->Chronicle, p, friend: ref Person, f: ref Fact, lead: string): string
{
	who := what := place := "";
	if(f != nil){
		(who, what, place) = (f.who, f.what, f.place);
		case f.verb {
		"tool" or "took" or "gave" or "sold" =>
			what = history->called(what);
		}
	}
	if(f != nil && f.verb == "is")
		text = spice->fill(text, nounnames(cat, ch, run.seed));
	return sentences(spice->fill(text, array[] of {
		("{who}", who), ("{what}", what), ("{place}", place),
		("{name}", p.name), ("{kin}", p.kin), ("{kinplace}", p.kinplace),
		("{friend}", friend.title), ("{fname}", friend.name), ("{lead}", lead),
		("{town}", ch.town), ("{faction}", ch.faction),
	}));
}

# A name put at the head of a sentence begins with a capital.
sentences(s: string): string
{
	first := 1;
	for(i := 0; i < len s; i++)
		case s[i] {
		'.' or '?' or '!' =>
			first = i + 1 < len s && s[i+1] == ' ';
		' ' =>
			;
		* =>
			if(first && s[i] >= 'a' && s[i] <= 'z')
				s[i] += 'A' - 'a';
			first = 0;
		}
	return s;
}

# What of a fact a passer-by would be sent to someone else to ask about.
subject(f: ref Fact): string
{
	case f.verb {
	"sealed" or "broke" =>	return f.what;
	"tool" =>		return history->called(f.what);
	"fell" =>		return f.who;
	"war" =>		return "the " + f.what;
	}
	return "";
}

talk(cat: ref Data->Catalog, ch: ref History->Chronicle, run: ref Save->Run,
	facts: list of ref Fact, who: array of ref Person, n, day: int): (string, string, int)
{
	inits();
	if(ch == nil || run == nil || who == nil || n < 0 || n >= len who)
		return ("", "", 0);
	p := who[n];
	friend := who[p.friend];
	me := id(p);
	lead := "you";
	if(len run.party > 0 && run.party[0] != nil && run.party[0].c != nil)
		lead = run.party[0].c.name;
	text := line(cat, p, "hello", 0);
	if(text != "" && !told(run, me, "hello"))
		return ("hello", say(cat, run, text, ch, p, friend, nil, lead), 1);
	# What the party has done comes first, the latest of it before the rest.
	news := rev(facts);
	for(l := news; l != nil; l = tl l){
		f := hd l;
		if((f.verb == "did" || f.verb == "is" && ours(f)) && n == hash(key(f)) % PEOPLE && day >= f.day && !told(run, me, key(f))){
			# One of them has heard, and only that one brings it up.
			if(f.verb == "is")
				text = tell(cat, f);
			else
				text = spice->nth(cat, "news." + f.what, 0);
			if(text != "")
				return (key(f), say(cat, run, text, ch, p, friend, f, lead), 1);
		}
		if(!ours(f) || f.verb == "is" || told(run, me, key(f)))
			continue;
		k := knows(p, f, run.seed, day, run.steps);
		text = "";
		if(k == RIGHT)
			text = line(cat, p, f.verb, toldof(run, me, f.verb + ":", 1));
		else if(k == WRONG)
			text = line(cat, p, "wrong", mistaken(run, me));
		if(text != "")
			return (key(f), say(cat, run, text, ch, p, friend, f, lead), k == RIGHT);
	}
	# Then the town's trouble, which anybody will talk about; whose side they
	# are on; and only then who they lost, and what they know of below.
	for(l = facts; l != nil; l = tl l){
		f := hd l;
		if(f.verb != "trouble" || told(run, me, key(f)))
			continue;
		text = line(cat, p, f.verb, 0);
		if(text != "")
			return (key(f), say(cat, run, text, ch, p, friend, f, lead), 1);
	}
	for(first := "side" :: "kin" :: nil; first != nil; first = tl first){
		text = line(cat, p, hd first, 0);
		if(text != "" && !told(run, me, hd first))
			return (hd first, say(cat, run, text, ch, p, friend, nil, lead), 1);
	}
	for(l = facts; l != nil; l = tl l){
		f := hd l;
		if(ours(f) || told(run, me, key(f)))
			continue;
		k := knows(p, f, run.seed, day, run.steps);
		if(k == NO)
			continue;
		g := f;
		if(k == WRONG)
			g = muddled(cat, f, facts);
		if(g == f)
			k = RIGHT;
		said := toldof(run, me, f.verb + ":", -1);
		if(f.verb == "way" || f.verb == "prize"){
			# another floor's, or another vault's: the words will do again
			c := spice->count(cat, "folk." + p.trade + "." + f.verb);
			if(c > 0)
				said %= c;
		}
		if(f.verb == "is" && n < PEOPLE && !(n == 0 && f.who == "lost"))	# who lost them has said so
			text = tell(cat, g);
		else
			text = line(cat, p, f.verb, said);
		if(text != ""){
			text = say(cat, run, text, ch, p, friend, g, lead);
			# not in the very words somebody else has used
			if(f.verb != "is" || !worded(run, text))
				return (key(f), text, k == RIGHT);
		}
	}
	# Whom they think well of.
	text = line(cat, p, "friend", 0);
	if(text != "" && !told(run, me, "friend"))
		return ("friend", say(cat, run, text, ch, p, friend, nil, lead), 1);
	# Who would know what they do not.
	text = line(cat, p, "ask", toldof(run, me, "ask:", -1));
	for(l = facts; text != "" && l != nil; l = tl l){
		f := hd l;
		s := subject(f);
		if(s == "" || told(run, me, "ask:" + s) || knows(p, f, run.seed, day, run.steps) != NO ||
			knows(friend, f, run.seed, day, run.steps) == NO || told(run, id(friend), key(f)))
			continue;
		return ("ask:" + s, say(cat, run, text, ch, p, friend, ref Fact(f.verb, f.who, s, f.place, 0), lead), 1);
	}
	n = spice->count(cat, "folk." + p.trade + ".idle");
	if(n == 0)
		return ("", "", 1);
	return ("", say(cat, run, line(cat, p, "idle", (run.steps / 7 + day) % n), ch, p, friend, nil, lead), 1);
}
