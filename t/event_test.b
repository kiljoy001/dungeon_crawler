implement EventTest;

# The small things that happen (data/events.tab): the whole table holds
# together, every one of them can be come by and leaves no name unfilled,
# they come neither too thick nor too thin, and one follows on another.

include "sys.m";
	sys: Sys;

include "draw.m";

include "testing.m";
	testing: Testing;
	T: import testing;

include "game.m";
	game: Game;
	data: Data;

include "history.m";
	history: History;

include "pub.m";

include "lore.m";
	lore: Lore;

include "spice.m";
	spice: Spice;

include "event.m";
	event: Event;

EventTest: module {
	init: fn(ctxt: ref Draw->Context, args: list of string);
};

has(s, w: string): int
{
	for(i := 0; i + len w <= len s; i++)
		if(s[i:i + len w] == w)
			return 1;
	return 0;
}

byid(cat: ref Data->Catalog, id: string): ref Data->Event
{
	for(l := cat.events; l != nil; l = tl l)
		if((hd l).id == id)
			return hd l;
	return nil;
}

# A run of its own, on the floor so many down.
at(cat: ref Data->Catalog, seed, depth: int): ref Game->State
{
	(g, nil) := game->newrun(cat, big seed * big 7919 + big 11);
	g.run.trailseed = seed * 7919 + 1;
	if(depth > 0){
		if(game->expedition(g) != nil)
			return nil;
		while(g.walk.f.depth < depth)
			if(game->descend(g) != nil)
				return nil;
	}
	return g;
}

facts(g: ref Game->State, ch: ref History->Chronicle): list of ref Save->Fact
{
	return ref Save->Fact("fell", "Odric", "an ash drake", "the third floor", 0) ::
		lore->known(ch, g.run, nil);
}

words(s: string): list of string
{
	(nil, l) := sys->tokenize(s, " ");
	return l;
}

# Make so what the event wants to be so, as far as a test can.
arrange(g: ref Game->State, e: ref Data->Event)
{
	c := g.run.party[1].c;
	here := history->midplace(history->placename(g.walk.f.name));
	for(w := words(e.when); w != nil; w = tl w){
		s := hd w;
		if(len s > 4 && s[0:4] == "did:")
			lore->add(g.run, 0, "did", c.name, s[4:], here);
		else if(len s > 4 && s[0:4] == "has:")
			g.run.bag = (s[4:], 1) :: g.run.bag;
		else if(len s > 8 && s[0:8] == "calling:")
			c.calling = s[8:];
		else if(s[0] == '!' && len s > 5 && s[0:5] == "!has:")
			g.run.bag = nil;
		else if(s == "hurt")
			c.hp = 1;
		else if(s == "down")
			c.hp = 0;
		else if(len s > 6 && s[0:6] == "gold<=")
			g.run.gold = 0;
		else if(len s > 6 && s[0:6] == "gold>=")
			g.run.gold = 500;
		else if(len s > 5 && s[3:5] == ">="){
			c.stats.physical = c.stats.agility = c.stats.willpower = 60;
			c.stats.charisma = c.stats.intelligence = 60;
		}
	}
	if(e.fact != "")
		case hd words(e.fact) {
		"took" or "gave" or "sold" or "slew" or "lost" or "found" =>
			lore->add(g.run, 0, hd words(e.fact), c.name, "the Iron elbow", here);
		}
}

# Every event happens somewhere, and says it with no name left out.
everyone(t: ref T, cat: ref Data->Catalog)
{
	n := missing := unfilled := long := 0;
	floors := array[18] of ref Game->State;
	for(l := cat.events; l != nil; l = tl l){
		e := hd l;
		n++;
		h: ref Event->Happening;
		g: ref Game->State;
	Search:
		for(seed := 1; seed < 40; seed++){
			top := 0;
			if(!has(e.at, "street") && !has(e.at, "town") && !has(e.at, "rest"))
				top = 1;
			for(d := top; d <= top * 17; d += 1 + (seed > 2)){
				g = nil;
				if(seed == 1 && d < len floors){
					if(floors[d] == nil)
						floors[d] = at(cat, seed, d);
					if(floors[d] != nil){
						g = ref *floors[d];
						(g.run, nil) = again(floors[d].run);
					}
				}else if(needy(e))
					g = at(cat, seed, d);
				if(g == nil)
					continue;
				ch := history->generate(cat, g.run.seed);
				arrange(g, e);
				if(has(e.when, "day>="))
					g.run.sold = ("#restock", 9) :: nil;
				h = event->choose(g, ch, facts(g, ch), e :: nil);
				if(h != nil)
					break Search;
			}
		}
		if(h == nil){
			t.log("never: " + e.id);
			missing++;
			continue;
		}
		said := h.text;
		if(event->asks(h))
			for(which := Event->YES; which <= Event->BAD; which++){
				if(which == Event->BAD && e.risk == 0)
					continue;
				(s, nil, nil) := event->outcome(g, h, which);
				said += "\n" + s;
				if(s == "" || len s > 330)
					long++;
			}
		if(has(said, "{") || has(said, "}") || has(said, "  ")){
			t.log("unfilled: " + e.id + ": " + said);
			unfilled++;
		}
		if(len h.text > 420 || event->asks(h) && len h.text > 330){
			t.log("long: " + e.id + " " + string len h.text);
			long++;
		}
		for(i := 0; i < len g.run.party; i++)
			if(g.run.party[i].c.hp < 0 || g.run.gold < 0)
				t.error(e.id + " takes more than there is");
	}
	t.log(string n + " events");
	t.assert(n >= 180, "there are hundreds of them");
	t.asserteq(missing, 0, "every event can happen");
	t.asserteq(unfilled, 0, "no name is left unfilled");
	t.asserteq(long, 0, "each can be read in its window");
}

needy(e: ref Data->Event): int
{
	return has(e.when, "burden:") || has(e.when, "trouble:") || e.fact != "";
}

saves: Save;

again(r: ref Save->Run): (ref Save->Run, string)
{
	if(saves == nil)
		saves = load Save Save->PATH;
	return saves->decode(saves->encode(r));
}

# How thick they come: a run walked floor by floor with nothing else in it.
pace(t: ref T, cat: ref Data->Catalog)
{
	n := steps := close := 0;
	before: list of string;		# what the run before had
	alike := 0;
	for(seed := 1; seed <= 6; seed++){
		g := at(cat, seed, 1);
		ch := history->generate(cat, g.run.seed);
		last := -1000;
		met := 0;
		seen: list of string;
		for(;;){
			for(i := 0; i < 300; i++){
				g.run.playtime++;
				steps++;
				l := event->rolled(g, "step");
				if(l == nil)
					continue;
				h := event->choose(g, ch, facts(g, ch), l);
				if(h == nil)
					continue;
				if(event->asks(h))
					event->settle(g, h, i & 1);
				n++;
				if(int g.run.playtime - last < Event->GAP)
					close++;
				last = int g.run.playtime;
				seen = h.e.id :: seen;
				if(has(h.e.id, "+"))
					met++;
				for(s := before; s != nil; s = tl s)
					if(hd s == h.e.id)
						alike++;
			}
			if(game->descend(g) != nil)
				break;
		}
		t.assert(event->happened(g) > 10, "a run has its share");
		before = seen;
		t.log(string met + " of " + string event->happened(g) + " made of nouns");
	}
	t.log(sys->sprint("%d events in %d steps, one in %d; %d as in the run before", n, steps, steps / n, alike));
	t.assert(steps / n >= 90 && steps / n <= 260, "one every hundred steps or two");
	t.asserteq(close, 0, "never one on the heels of another");
	t.assert(alike * 2 < n, "most of a run's are not those of the run before");
}

# The dog: shared with, it follows; left alone, it does not.
follows(t: ref T, cat: ref Data->Catalog)
{
	for(yes := 0; yes < 2; yes++){
		g := at(cat, 5, 1);
		ch := history->generate(cat, g.run.seed);
		t.assert(event->choose(g, ch, facts(g, ch), byid(cat, "dog-warns") :: nil) == nil, "no dog before the dog");
		h := event->choose(g, ch, facts(g, ch), byid(cat, "stray-dog") :: nil);
		t.assert(h != nil && event->asks(h), "the dog waits for an answer");
		event->settle(g, h, yes);
		t.asserteq(event->did(g, "dog"), yes, "the sausage is remembered");
		t.assert(event->choose(g, ch, facts(g, ch), byid(cat, "stray-dog") :: nil) == nil, "nothing happens twice");
		(g.run, nil) = again(g.run);
		t.asserteq(event->did(g, "dog"), yes, "and is kept in the save");
		h = event->choose(g, ch, facts(g, ch), byid(cat, "dog-warns") :: nil);
		t.asserteq(h != nil, yes, "the dog follows whoever fed it");
	}
}

# What was done goes round the town, by one mouth.
news(t: ref T, cat: ref Data->Catalog)
{
	g := at(cat, 5, 0);
	ch := history->generate(cat, g.run.seed);
	lore->add(g.run, 0, "did", "Maud", "child", "the cistern");
	told := 0;
	who := lore->people(cat, ch, g.run.seed);
	for(n := 0; n < len who; n++)
		for(i := 0; i < 12; i++){
			(topic, text, truth) := lore->talk(cat, ch, g.run, lore->known(ch, g.run, nil), who, n, 3);
			if(topic == "")
				break;
			g.run.rumors = ref Save->Rumor(lore->id(who[n]), topic, text, 0, truth) :: g.run.rumors;
			if(has(text, "You brought that child up. Out of the cistern."))
				told++;
		}
	t.asserteq(told, 1, "one of the town has heard of it");
}

# A yes can go wrong, and leaves them fighting.
fights(t: ref T, cat: ref Data->Catalog)
{
	g := at(cat, 5, 2);
	ch := history->generate(cat, g.run.seed);
	h := event->choose(g, ch, facts(g, ch), byid(cat, "nest") :: nil);
	t.assert(h != nil, "the nest is there");
	(nil, foe, many) := event->outcome(g, h, Event->BAD);
	t.assert(data->findenemy(cat, foe) != nil && many == 1, "its owner comes home");
	gold := g.run.gold;
	(nil, foe, nil) = event->outcome(g, h, Event->YES);
	t.assert(foe == "" && g.run.gold == gold + 18, "or does not, and there is gold by the floor");
	# None of the vault's dice are touched.
	was := g.run.playtime;
	rs := g.rng.s;
	for(i := 0; i < 500; i++){
		g.run.playtime++;
		event->rolled(g, "step");
	}
	g.run.playtime = was;
	t.assert(rs == g.rng.s, "events throw dice of their own");
}

cutat(s: string, c: int): (string, string)
{
	for(i := 0; i < len s; i++)
		if(s[i] == c)
			return (s[0:i], s[i+1:]);
	return (s, "");
}

# Those among the nouns who can be met wandering a floor.
strays(t: ref T, cat: ref Data->Catalog)
{
	floors := some := asked := jumped := again := loose := 0;
	for(seed := 1; seed <= 60; seed++){
		g := at(cat, seed, 2);
		if(g == nil)
			continue;
		floors++;
		ch := history->generate(cat, g.run.seed);
		n := event->astray(g, facts(g, ch));
		if(n == nil)
			continue;
		some++;
		if(n != event->astray(g, facts(g, ch)))
			t.error("a floor has now one, now another");
		if(n.look == 0 || n.kind != "person")
			t.error(n.id + " cannot be seen");
		h := event->met(g, ch, facts(g, ch), n.id, seed % 2);
		if(h == nil)
			continue;
		if(event->asks(h) && has(h.text, "?"))
			asked++;
		if(seed % 2 && has(h.text, n.jump))
			jumped++;
		if(seed % 2 == 0 && has(h.text, n.jump))
			loose++;
		if(len h.text > 420)
			t.error("too long: " + h.text);
		if(event->met(g, ch, facts(g, ch), n.id, 0) != nil)
			again++;
	}
	# However deep they are found, they have something to say.
	dumb := deep := 0;
	for(seed = 1; seed <= 60; seed++)
		for(depth := 1; depth <= 14; depth++){
			g := at(cat, seed, depth);
			if(g == nil)
				break;
			ch := history->generate(cat, g.run.seed);
			n := event->astray(g, facts(g, ch));
			if(n == nil)
				continue;
			deep++;
			if(event->met(g, ch, facts(g, ch), n.id, 1) == nil)
				dumb++;
		}
	t.assert(deep > 40, "there are some on " + string deep + " floors of every depth");
	t.asserteq(dumb, 0, "nobody jumps and then says nothing");
	t.log(string some + " of " + string floors + " floors have somebody lost, " + string asked + " ask");
	t.assert(some * 6 > floors && some * 3 < floors * 2, "a floor in a few has somebody lost on it");
	t.assert(asked > some / 2, "and they ask something of whoever comes");
	t.assert(jumped > 0 && loose == 0, "they jump only when come up on from behind");
	t.asserteq(again, 0, "they ask it once");
}

# The nouns: what is made of every two of them that go together reads whole
# in its window, and each fact asks and answers somewhere.
nouns(t: ref T, cat: ref Data->Catalog)
{
	l := event->pairs(cat);
	t.log(string len cat.nouns + " nouns, " + string len l + " events of them");
	t.assert(len cat.nouns >= 100 && len l > 10000, "a hundred nouns make events by the thousand");
	g := at(cat, 5, 2);
	(kept, nil) := again(g.run);
	ch := history->generate(cat, g.run.seed);
	kn := facts(g, ch);
	long := unmade := unfilled := 0;
	tried: list of string;
	for(; l != nil; l = tl l){
		(a, b) := cutat(hd l, '+');
		fresh := !in("a" + a, tried) || !in("b" + b, tried);
		if(!fresh)
			continue;
		tried = "a" + a :: "b" + b :: tried;
		(g.run, nil) = again(kept);
		(an, af) := cutat(a, '.');
		(bn, bf) := cutat(b, '.');
		lore->become(g.run, 0, an, af);
		lore->become(g.run, 0, bn, bf);
		h := event->choose(g, ch, kn, event->paired(cat, hd l) :: nil);
		if(h == nil){
			t.log("never: " + hd l);
			unmade++;
			continue;
		}
		(no, nil, nil) := event->outcome(g, h, Event->NO);
		(yes, nil, nil) := event->outcome(g, h, Event->YES);
		all := h.text + "\n" + yes + "\n" + no;
		if(has(all, "{") || has(all, "}") || has(all, "  ")){
			t.log("unfilled: " + hd l + ": " + all);
			unfilled++;
		}
	}
	# The longest of each beside the longest of the other.
	for(k := "person" :: "thing" :: "place" :: nil; k != nil; k = tl k){
		show := turn := asks := takes := 0;
		w1, w2: string;
		for(nl := cat.nouns; nl != nil; nl = tl nl)
			for(fl := (hd nl).facts; fl != nil; fl = tl fl){
				f := hd fl;
				if((hd nl).kind == hd k){
					if(len f.show > show)
						(show, w1) = (len f.show, (hd nl).id + "." + f.id);
					if(len f.turn > turn)
						turn = len f.turn;
				}
				if(has(f.leads, hd k)){
					if(len f.open + len f.ask > asks)
						(asks, w2) = (len f.open + len f.ask, (hd nl).id + "." + f.id);
					if(len f.take > takes)
						takes = len f.take;
				}
			}
		if(show + asks + 20 > 330 || turn + takes + 20 > 330){
			t.log(sys->sprint("long: %s: %d asked (%s, %s), %d answered", hd k, show + asks, w2, w1, turn + takes));
			long++;
		}
	}
	t.asserteq(unmade, 0, "every fact of every noun has its event");
	t.asserteq(unfilled, 0, "and says it with no name left out");
	t.asserteq(long, 0, "any two of them can be read in the window");
}

in(s: string, l: list of string): int
{
	for(; l != nil; l = tl l)
		if(hd l == s)
			return 1;
	return 0;
}

# What a yes changes is so from then on, is kept, and is told in town.
changes(t: ref T, cat: ref Data->Catalog)
{
	g := at(cat, 5, 2);
	ch := history->generate(cat, g.run.seed);
	pell := lore->noun(cat, "pell");
	other := 0;
	first := lore->so(facts(g, ch), pell).id;
	for(s := 1; s < 12; s++){
		h := at(cat, s, 0);
		f := lore->so(lore->known(history->generate(cat, h.run.seed), h.run, nil), pell);
		if(!f.start)
			t.error("a run begins with what only the party can bring about");
		if(f.id != first)
			other++;
	}
	t.assert(other > 0, "another run begins with another fact");
	lore->become(g.run, 1, "pell", "stole");
	lore->become(g.run, 1, "bell", "warns");
	strays(t, cat);
	h := event->choose(g, ch, facts(g, ch), event->paired(cat, "pell.stole+bell.warns") :: nil);
	t.assert(h != nil && event->asks(h) && has(h.text, "the black bell"), "one noun leads to another");
	event->settle(g, h, 1);
	(g.run, nil) = again(g.run);
	t.assertseq(lore->so(facts(g, ch), pell).id, "owes", "the one who asked is changed by a yes");
	t.assertseq(lore->so(facts(g, ch), lore->noun(cat, "bell")).id, "rung", "and so is what was asked about");
	n := 0;
	for(l := g.run.facts; l != nil; l = tl l)
		if((hd l).verb == "is")
			n++;
	t.asserteq(n, 2, "one fact at a time is so of a noun");
	who := lore->people(cat, ch, g.run.seed);
	told := twice := others := 0;
	for(p := 0; p < Lore->PEOPLE; p++)
		for(i := 0; i < 90; i++){
			(topic, text, truth) := lore->talk(cat, ch, g.run, lore->known(ch, g.run, nil), who, p, 5);
			if(topic == "")
				break;
			if(has(topic, "is:")){
				others++;
				for(rl := g.run.rumors; rl != nil; rl = tl rl)
					if((hd rl).text == text)
						twice++;
			}
			g.run.rumors = ref Save->Rumor(lore->id(who[p]), topic, text, 0, truth) :: g.run.rumors;
			if(has(text, "{"))
				t.error("unfilled: " + text);
			if(has(text, "Pell says she owes you one"))
				told++;
		}
	t.assert(others > 40, "the town knows of the nouns as it does of the seals");
	t.asserteq(twice, 0, "and no two of them say it in the same words");
	t.asserteq(told, 1, "and one of the town tells how things stand now");

	g.run.facts = nil;
	h = event->choose(g, ch, facts(g, ch), event->paired(cat, "gambler.wins+wick.trusts") :: nil);
	(yes, nil, nil) := event->outcome(g, h, Event->YES);
	t.assert(has(yes, "It's a ") || has(yes, "It's an ") || has(yes, "s."), "what is given is a thing: " + yes);
	h = event->choose(g, ch, facts(g, ch), event->paired(cat, "whisper.spies+theatre.trap") :: nil);
	(yes, nil, nil) = event->outcome(g, h, Event->YES);
	t.assert(has(yes, "\"Now?\""), "speech is kept");
	h = event->choose(g, ch, facts(g, ch), event->paired(cat, "monk.drinks+theatre.trap") :: nil);
	t.assert(has(h.text, "theatre?\" asks a man"), "a question goes on into who asked it");
}

init(nil: ref Draw->Context, args: list of string)
{
	sys = load Sys Sys->PATH;
	testing = load Testing Testing->PATH;
	game = load Game Game->PATH;
	data = load Data Data->PATH;
	history = load History History->PATH;
	lore = load Lore Lore->PATH;
	spice = load Spice Spice->PATH;
	event = load Event Event->PATH;
	testing->init();
	for(a := args; a != nil; a = tl a)
		if(hd a == "-v")
			testing->verbose(1);
	t := testing->newT("events");
	{
		if(event == nil){
			t.error("event: cannot load");
			raise "fail:event tests failed";
		}
		(cat, err) := data->loaddir("/data");
		t.assertseq(err, "", "data loads");
		wrong := event->faults(cat);
		for(l := wrong; l != nil; l = tl l)
			t.log("fault: " + hd l);
		t.asserteq(len wrong, 0, "the table names nothing that is not there");
		everyone(t, cat);
		pace(t, cat);
		follows(t, cat);
		news(t, cat);
		fights(t, cat);
		nouns(t, cat);
		changes(t, cat);
	}exception ex {
	"fail:*" =>
		;
	"*" =>
		t.error("broke: " + ex);
	}
	if(testing->done(t)){
		testing->summary(1, 0, 0);
		return;
	}
	testing->summary(1, 1, 0);
	raise "fail:event tests failed";
}
