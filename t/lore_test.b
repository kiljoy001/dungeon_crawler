implement LoreTest;

# What is so, who in town knows it and how they say it (lore), over many
# seeds: every one of them has words of their own for whatever they may know,
# no word is left unfilled, and the party's news goes round.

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

include "spice.m";
	spice: Spice;

include "pub.m";
	pub: Pub;

include "lore.m";
	lore: Lore;

include "keepers.m";
	keepers: Keepers;

include "draw9.m";
	draw9: Draw9;

include "icons.m";
	icons: Icons;

LoreTest: module {
	init: fn(ctxt: ref Draw->Context, args: list of string);
};

has(s, w: string): int
{
	for(i := 0; i + len w <= len s; i++)
		if(s[i:i + len w] == w)
			return 1;
	return 0;
}

SEEDS: con 60;

# Everyone in town or below it with something to say has a face in the talk window, painted,
# and nobody else's.
portraits(t: ref T, cat: ref Data->Catalog)
{
	keepers = load Keepers Keepers->PATH;
	pub = load Pub Pub->PATH;
	draw9 = load Draw9 Draw9->PATH;
	icons = load Icons Icons->PATH;
	if(keepers == nil || pub == nil || draw9 == nil || icons == nil){
		t.assert(0, "load the talk window's modules");
		return;
	}
	faces: list of (string, string);	# a face, and whose
	bad := "";
	for(seed := 1; seed <= 12; seed++){
		(g, nil) := game->newrun(cat, big seed * big 7919);
		who := lore->people(cat, history->generate(cat, g.run.seed), g.run.seed);
		for(i := 0; i < len who; i++)
			faces = (keepers->faceof(who[i].title), who[i].trade) :: faces;
	}
	regulars := array[] of { "", "hunter", "delver", "gambler", "singer", "clerk" };
	for(i := 0; i < len regulars; i++)
		faces = (keepers->faceof(pub->name(regulars[i])), "pub " + regulars[i]) :: faces;
	for(tr := "smith" :: "goods" :: "relief" :: "camp" :: "inn" :: nil; tr != nil; tr = tl tr)
		faces = (hd tr, "shop " + hd tr) :: faces;
	for(nl := cat.npcs; nl != nil; nl = tl nl)
		faces = (keepers->faceof((hd nl).name), (hd nl).id) :: faces;
	b := draw9->new(1024, 600);
	for(l := faces; l != nil; l = tl l){
		(face, whose) := hd l;
		if(face == "" || !icons->person(b, 0, 0, face))
			bad += " " + whose;
		for(m := tl l; m != nil; m = tl m)
			if((hd m).t0 == face && (hd m).t1 != whose)
				bad += " " + whose + "=" + (hd m).t1;
	}
	t.assertseq(bad, "", "everyone who talks has a painted face of their own");
	# All of them sent once, none is sent again.
	draw9->reset(b);
	icons->person(b, 0, 0, "smith");
	one := len draw9->bytes(b);
	draw9->reset(b);
	icons->person(b, 0, 0, "scribe");
	t.assert(one < Icons->FACE * Icons->FACE && len draw9->bytes(b) == one, "a face is sent to the screen once");
}

init(nil: ref Draw->Context, nil: list of string)
{
	sys = load Sys Sys->PATH;
	testing = load Testing Testing->PATH;
	data = load Data Data->PATH;
	game = load Game Game->PATH;
	history = load History History->PATH;
	spice = load Spice Spice->PATH;
	lore = load Lore Lore->PATH;
	if(testing == nil || data == nil || game == nil || history == nil || spice == nil || lore == nil){
		sys->fprint(sys->fildes(2), "lore_test: cannot load a module: %r\n");
		raise "fail:load";
	}
	testing->init();
	t := testing->newT("lore");
	(cat, err) := data->loaddir("/data");
	if(err != nil){
		t.assert(0, "load /data: " + err);
		finish(t);
		return;
	}

	trades := array[] of { "lamplighter", "carrier", "watch", "mason", "shrouds", "clerk" };
	verbs := array[] of { "hello", "kin", "side", "friend", "trouble", "raised", "war", "sealed", "broke", "casts",
		"tool", "hid", "fell", "found", "took", "gave", "sold", "slew", "lost", "wrong", "ask", "idle" };
	for(i := 0; i < len trades; i++)
		for(j := 0; j < len verbs; j++)
			t.assert(spice->count(cat, "folk." + trades[i] + "." + verbs[j]) > 0,
				"each trade has words of its own: " + trades[i] + " " + verbs[j]);
	portraits(t, cat);
	placed := array[] of { "threshold-keeper", "town-guard", "town-merchant", "town-villager",
		"stair-warden", "cistern-girl", "ash-pilgrim", "road-stranger" };
	for(i = 4; i < len placed; i++)
		for(vl := "hello" :: "kin" :: "friend" :: "way" :: "prize" :: "hid" :: "sealed" :: "casts" :: "tool" :: "fell" :: "took" ::
			"slew" :: "lost" :: "found" :: "wrong" :: "ask" :: "idle" :: nil; vl != nil; vl = tl vl)
			t.assert(spice->count(cat, "folk." + placed[i] + "." + hd vl) > 0,
				"each of those below has words of their own: " + placed[i] + " " + hd vl);

	names: list of string;
	wrongs := mosts := asks := 0;
	leasts := 1000;
	rooms := lostrooms := masons := 0;
	bad := "";
	for(s := 1; s <= SEEDS; s++){
		seed := big s * big 7919 + big 13;
		(g, e) := game->newrun(cat, seed);
		if(g == nil){
			t.assert(0, "new run: " + e);
			break;
		}
		ch := history->generate(cat, g.run.seed);
		who := lore->people(cat, ch, g.run.seed);
		again := lore->people(cat, ch, g.run.seed);
		if(len who != Lore->PEOPLE + len placed)
			bad = "wrong number of people";
		for(i = 0; i < len who; i++){
			if(who[i].name != again[i].name || who[i].trade != again[i].trade)
				bad = "not the same people twice";
			if(who[i].friend == i)
				bad = who[i].title + " is their own friend";
			for(j = 0; j < i; j++)
				if(who[i].name == who[j].name || who[i].trade == who[j].trade)
					bad = "two of one name or trade";
			if(i < Lore->PEOPLE)
				names = who[i].name :: names;
		}
		if(ch.relics == nil)
			continue;
		r := hd ch.relics;
		lore->add(g.run, 2, "took", "Ama", r.name, "the cistern");
		lore->add(g.run, 2, "slew", "Ama", "the ash warden", "the ash vault");
		lore->add(g.run, 2, "lost", "Bel", "", "the cistern");
		n := len g.run.facts;
		lore->add(g.run, 3, "took", "Ama", r.name, "the cistern");
		if(len g.run.facts != n || n != 3 || !lore->has(g.run, "took", r.name) || lore->has(g.run, "sold", r.name))
			bad = "a thing done is written down once";
		facts := lore->known(ch, g.run, nil);
		casts := 0;
		for(cl := facts; cl != nil; cl = tl cl)
			if((hd cl).verb == "casts" && ch.sealers != nil && (hd cl).who == (hd ch.sealers).name)
				casts++;
		if(casts != 1)
			bad = "the first keeper's shadow is not told of";
		beaten := ref *g.run;
		lore->add(beaten, 2, "slew", "Ama", "the Dark Passenger", "the cistern");
		for(cl = lore->known(ch, beaten, nil); cl != nil; cl = tl cl)
			if((hd cl).verb == "casts")
				bad = "the shadow is said to walk after it is beaten";
		for(fl := facts; fl != nil; fl = tl fl)
			if((hd fl).verb == "tool" && (hd fl).what == r.name)
				bad = "a tool the party has is said to lie below yet";

		# The party's own news: at the gate at once, across the town in
		# a while, and everywhere the day after.
		for(i = 0; i < len who; i++){
			f := hd g.run.facts;
			at0 := lore->knows(who[i], f, seed, 2, 0) != Lore->NO;
			at60 := lore->knows(who[i], f, seed, 2, 60) != Lore->NO;
			next := lore->knows(who[i], f, seed, 3, 0) != Lore->NO;
			if(!at60 || !next || lore->knows(who[i], f, seed, 1, 60) != Lore->NO && who[i].trade != "watch" && who[i].trade != "town-guard")
				bad = "news does not cross the town";
			if((who[i].trade == "watch" || who[i].trade == "town-guard") && !at0)
				bad = "the watch does not have it from the gate";
		}

		# What the keepers walled up: one to a place, known by the floor
		# it is on, and to the mason.
		for(fl = lore->hidden(ch); fl != nil; fl = tl fl){
			rooms++;
			h := hd fl;
			at := lore->hiddenat(ch, h.place + " (B3)");
			if(at == nil || lore->key(at) != lore->key(h))
				lostrooms++;
			for(i = 0; i < len who; i++)
				if(who[i].trade == "mason" && lore->knows(who[i], h, seed, 3, 0) != Lore->RIGHT)
					masons++;
		}

		# Those who live below are right about where they live.
		for(i = 0; i < len who; i++)
			for(fl = facts; fl != nil; fl = tl fl)
				if(who[i].home != "" && (hd fl).place == who[i].home && (hd fl).day == 0 &&
					lore->knows(who[i], hd fl, seed, 3, 0) != Lore->RIGHT)
					bad = who[i].title + " does not know their own floor: " + lore->key(hd fl);

		# Each of them, talked to until there is nothing more.
		for(i = 0; i < len who; i++){
			told: list of string;
			first := "";
			for(n = 0; n < 60; n++){
				(topic, text, truth) := lore->talk(cat, ch, g.run, facts, who, i, 3);
				if(n == 0)
					first = topic;
				if(text == "" && who[i].look >= 0 && topic != "")
					bad = who[i].title + " says nothing for " + topic;
				if(has(text, "{") || has(text, "  ,") || len text > 330)
					bad = "badly said: " + text;
				if(text != "" && text[0] >= 'a' && text[0] <= 'z')
					bad = "begins small: " + text;
				if(topic == "")
					break;
				for(rl := g.run.rumors; rl != nil; rl = tl rl)
					if((hd rl).npcid == lore->id(who[i]) && (hd rl).text == text)
						bad = "the same words twice: " + text;
				for(l := told; l != nil; l = tl l)
					if(hd l == topic)
						bad = who[i].title + " says it twice: " + topic;
				told = topic :: told;
				if(has(topic, "ask:"))
					asks++;
				if(truth == 0)
					wrongs++;
				else if(has(topic, "tool:") || has(topic, "hid:") && who[i].trade != "carrier")
					for(fl = facts; fl != nil; fl = tl fl)
						if(lore->key(hd fl) == topic && !has(text, (hd fl).place))
							bad = "right, and in the wrong place: " + text;
				g.run.rumors = ref Save->Rumor(lore->id(who[i]), topic, text, 1, truth) :: g.run.rumors;
			}
			if(n == 60)
				bad = "never done talking";
			if(i < Lore->PEOPLE){
				if(first != "hello")
					bad = "does not say who they are first";
				if(n > mosts)
					mosts = n;
				if(n < leasts)
					leasts = n;
			}
		}
	}
	t.assert(rooms >= SEEDS * 4 && lostrooms == 0, "a room that is opened is known by its floor: " + string rooms);
	t.asserteq(masons, 0, "the mason knows of every walled-up room");
	t.assertseq(bad, "", "the town's people know their facts and say them");
	t.assert(leasts >= 7, "there is something to hear from each of them: " + string leasts + " to " + string mosts);
	t.assert(wrongs > SEEDS / 2, "some of it is wrong: " + string wrongs);
	t.assert(asks > SEEDS, "and they send the party to one another: " + string asks);
	d := 0;
	for(; names != nil; names = tl names){
		seen := 0;
		for(l := tl names; l != nil; l = tl l)
			if(hd l == hd names)
				seen = 1;
		if(!seen)
			d++;
	}
	t.assert(d > SEEDS * 3, "names differ from town to town: " + string d);
	finish(t);
}

finish(t: ref T)
{
	if(testing->done(t)){
		testing->summary(1, 0, 0);
		return;
	}
	testing->summary(1, 1, 0);
	raise "fail:lore tests failed";
}
