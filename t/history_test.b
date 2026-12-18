implement HistoryTest;

include "sys.m";
	sys: Sys;

include "draw.m";

include "testing.m";
	testing: Testing;
	T: import testing;

include "data.m";
	data: Data;

	rngmod: Rng;

include "history.m";
	hist: History;
	Chronicle: import hist;
	Gospel: import hist;

HistoryTest: module {
	init: fn(ctxt: ref Draw->Context, args: list of string);
};

stderr: ref Sys->FD;
cat: ref Data->Catalog;

init(nil: ref Draw->Context, nil: list of string)
{
	sys = load Sys Sys->PATH;
	stderr = sys->fildes(2);
	testing = load Testing Testing->PATH;
	data = load Data Data->PATH;
	hist = load History History->PATH;
	if(testing == nil || data == nil || hist == nil){
		sys->fprint(stderr, "history_test: cannot load a module: %r\n");
		raise "fail:load";
	}
	testing->init();
	t := testing->newT("history");
	(cat, err) := data->loaddir("/data");
	if(err != nil){
		t.assert(0, "load /data: "+err);
		finish(t);
		return;
	}

	ch := hist->generate(cat, big 7);
	t.assert(ch != nil, "chronicle generated");
	if(ch == nil){
		finish(t);
		return;
	}
	t.assert(len ch.town > 0, "town named");
	t.assert(len ch.founder > 0, "founder named");
	t.assert(len ch.faction > 0, "town faction named");
	t.assert(len ch.tradegood > 0, "trade good named");
	t.assert(len ch.problem > 0, "town problem named");
	t.assert(len ch.factions >= 3, "at least three factions");
	t.assert(len ch.relics >= 2, "at least two relics");
	t.assert(len ch.events >= 3, "at least three events");
	for(l := ch.factions; l != nil; l = tl l){
		f := hd l;
		t.assert(f != nil && len f.name > 0, "faction named");
		t.assert(f != nil && len f.trait > 0, "faction has a trait");
	}
	for(l2 := ch.relics; l2 != nil; l2 = tl l2){
		r := hd l2;
		t.assert(r != nil && len r.name > 0, "relic named");
		t.assert(r != nil && len r.place > 0, "relic has a place");
	}
	for(l3 := ch.events; l3 != nil; l3 = tl l3)
		t.assert(len (hd l3) > 0, "event text");

	# Same seed gives the same history, field for field.
	ch2 := hist->generate(cat, big 7);
	t.assert(ch2 != nil, "second chronicle generated");
	if(ch2 != nil){
		t.assertseq(ch2.town, ch.town, "town deterministic");
		t.assertseq(ch2.founder, ch.founder, "founder deterministic");
		t.assertseq(ch2.faction, ch.faction, "faction deterministic");
		t.assertseq(ch2.tradegood, ch.tradegood, "trade deterministic");
		t.assertseq(ch2.problem, ch.problem, "problem deterministic");
		t.asserteq(len ch2.relics, len ch.relics, "relic count deterministic");
		if(ch.relics != nil && ch2.relics != nil){
			t.assertseq((hd ch2.relics).name, (hd ch.relics).name,
				"first relic deterministic");
			t.assertseq((hd ch2.relics).place, (hd ch.relics).place,
				"first relic place deterministic");
		}
		t.asserteq(len ch2.events, len ch.events, "event count deterministic");
		if(ch.events != nil && ch2.events != nil)
			t.assertseq(hd ch2.events, hd ch.events,
				"first event deterministic");
	}

	# A different seed still yields a whole history.
	ch3 := hist->generate(cat, big 8);
	t.assert(ch3 != nil, "other seed chronicle");
	if(ch3 != nil){
		t.assert(len ch3.founder > 0, "other seed founder");
		t.assert(len ch3.relics >= 2, "other seed relics");
	}

	# Gospel frames vary: the same event (a sealer called
	# down) is not written in the same words every age.
	# Strip names, places and years, then count the shapes.
	{
		shapes := array[16] of string;
		distinct := 0;
		for(seed := big 1; seed <= big 16; seed++){
			cx := hist->generate(cat, seed);
			if(cx == nil || cx.sealers == nil)
				continue;
			w := hd cx.sealers;
			if(w == nil || w.gospels == nil)
				continue;
			txt := (hd w.gospels).text;
			# Drop the leading "In <year>," if present.
			ci := findsub(txt, ",");
			if(ci >= 0 && ci < 8)
				txt = txt[ci + 1:];
			txt = stripall(txt, w.name);
			txt = stripall(txt, w.burden);
			txt = stripall(txt, (hd w.gospels).place);
			n := int seed - 1;
			shapes[n] = txt;
			same := 0;
			for(k := 0; k < n; k++)
				if(shapes[k] == txt)
					same = 1;
			if(!same)
				distinct++;
		}
		t.assert(distinct >= 3,
			"calling gospel frame varies across ages");
	}

	# The town entry line names the town, founder, and faction.
	line := hist->townline(ch);
	t.assert(len line > 0, "town line");
	t.assert(findsub(line, ch.town) >= 0, "town line names town");
	t.assert(findsub(line, ch.founder) >= 0, "town line names founder");
	t.assert(findsub(line, "ancient elves") >= 0,
		"town line names the ancient elves");

	# The first age belongs to the ancient elves: they held the
	# deep before the human sealers, and they vanished from it.
	# The first human age opens by answering their failing seal.
	if(ch.sealers != nil && tl ch.sealers != nil){
		elf := hd ch.sealers;
		human := hd tl ch.sealers;
		elfsaid := "";
		vanishyear := 0;
		for(gl := elf.gospels; gl != nil; gl = tl gl){
			elfsaid += (hd gl).text + "\n";
			vanishyear = (hd gl).year;
		}
		t.assert(findsub(elfsaid, "ancient elves") >= 0,
			"the first age is the ancient elves'");
		t.assert(findsub(elfsaid, "vanish") >= 0,
			"the elf age tells of the vanishing");
		if(human != nil && human.gospels != nil){
			t.assert(vanishyear < (hd human.gospels).year,
				"the elves vanished before the human ages");
			t.assert(findsub((hd human.gospels).text,
				elf.name) >= 0,
				"the first human age answers the elf seal");
		}
	}
	t.assert(findsub(line, ch.faction) >= 0, "town line names faction");

	# A lead names one relic and its floor, under a relic topic,
	# and the same RNG state gives the same lead.
	(topic1, text1) := hist->lead(ch, rngstate(big 3));
	t.assert(len topic1 > 6 && topic1[0:6] == "relic:", "lead topic");
	t.assert(len text1 > 0, "lead text");
	found := 0;
	for(l4 := ch.relics; l4 != nil; l4 = tl l4){
		r := hd l4;
		if(findsub(text1, r.name) >= 0 && findsub(text1, r.place) >= 0)
			found = 1;
	}
	t.assert(found, "lead names a relic and its place");
	(topic2, text2) := hist->lead(ch, rngstate(big 3));
	t.assertseq(topic2, topic1, "lead topic deterministic");
	t.assertseq(text2, text1, "lead text deterministic");

	# Relics are placed: a real item, on a real floor, with the
	# warden who lost it and a power drawn from that story.  A
	# relic is always gear, never a consumable: a salve from the
	# starter kit must not pass for a returned relic.
	for(l5 := ch.relics; l5 != nil; l5 = tl l5){
		r := hd l5;
		t.assert(len r.itemid > 0, "relic has an item id");
		rit := data->finditem(cat, r.itemid);
		t.assert(rit != nil, "relic item exists");
		if(rit != nil)
			t.assert(rit.slot == "weapon" || rit.slot == "armor" ||
				rit.slot == "charm", "relic item is gear");
		t.assert(data->findfloor(cat, r.site) != nil,
			"relic site is a floor");
		t.assert(len r.sealer > 0, "relic names its sealer");
		t.assert(len r.affix > 0, "relic has a power");
	}

	# Five ages, five sealers (the ancient elves first), each
	# bound to one suppressed burden: at least five gospels in
	# order, each naming its sealer, and the ages before this
	# one ending in the leak.
	t.asserteq(len ch.sealers, 5, "five sealers");
	si := 0;
	for(l6 := ch.sealers; l6 != nil; l6 = tl l6){
		w := hd l6;
		t.assert(w != nil && len w.name > 0, "sealer named");
		t.assert(w != nil && len w.burden > 0, "sealer has a burden");
		if(w == nil)
			continue;
		t.assert(len w.gospels >= 5, "sealer life has gospels");
		seq := 0;
		last: ref Gospel;
		for(l7 := w.gospels; l7 != nil; l7 = tl l7){
			gp := hd l7;
			t.assert(gp.seq > seq, "gospels in order");
			seq = gp.seq;
			t.assert(gp.year > 0, "gospel dated");
			t.assert(len gp.place > 0, "gospel placed");
			t.assert(findsub(gp.text, w.name) >= 0,
				"gospel names its sealer");
			last = gp;
		}
		if(si < 3)
			t.assert(last != nil &&
				findsub(last.text, "broke") >= 0,
				"a past age ends when its seal broke");
		si++;
	}

	# Each age seals a different burden: the chain is not the
	# same leak told four times.
	seen: list of string;
	for(l16 := ch.sealers; l16 != nil; l16 = tl l16){
		w := hd l16;
		if(w == nil)
			continue;
		dup := 0;
		for(l17 := seen; l17 != nil; l17 = tl l17)
			if(hd l17 == w.burden)
				dup = 1;
		t.assert(!dup, "each age seals a different burden");
		seen = w.burden :: seen;
	}

	# Later sealers answer the age before: each sealer after
	# the first names the sealer before in the first gospel,
	# because a leak is what called them down.
	prevname := "";
	for(l10 := ch.sealers; l10 != nil; l10 = tl l10){
		w := hd l10;
		if(w == nil)
			continue;
		if(len prevname > 0 && w.gospels != nil)
			t.assert(findsub((hd w.gospels).text,
				prevname) >= 0,
				"later sealer answers the earlier leak");
		prevname = w.name;
	}

	# Every sealer leaves exactly one seal-tool in the world.
	for(l18 := ch.sealers; l18 != nil; l18 = tl l18){
		w := hd l18;
		if(w == nil)
			continue;
		mine := 0;
		for(l19 := ch.relics; l19 != nil; l19 = tl l19)
			if((hd l19).sealer == w.name)
				mine++;
		t.asserteq(mine, 1, "one seal-tool per sealer");
	}

	# A relic's power is a real affix in the catalog, not just an
	# adjective: a prefix the loot system can apply.
	for(l13 := ch.relics; l13 != nil; l13 = tl l13){
		r := hd l13;
		t.assert(r != nil && len r.power > 0, "relic has a power");
		if(r == nil)
			continue;
		isreal := 0;
		for(afl := cat.affixes; afl != nil; afl = tl afl){
			a := hd afl;
			if(a != nil && a.id == r.power && a.kind == "prefix")
				isreal = 1;
		}
		t.assert(isreal, "relic power is a real prefix affix");
	}

	# The town's event list is drawn from the same lives: at least
	# one event names a sealer.
	wevents := 0;
	for(l14 := ch.events; l14 != nil; l14 = tl l14)
		for(l15 := ch.sealers; l15 != nil; l15 = tl l15)
			if((hd l15) != nil &&
				findsub(hd l14, (hd l15).name) >= 0)
				wevents = 1;
	t.assert(wevents, "a town event names a sealer");

	# Sealers are deterministic too.
	ch4 := hist->generate(cat, big 7);
	if(ch4 != nil && ch.sealers != nil && ch4.sealers != nil){
		t.assertseq((hd ch4.sealers).name, (hd ch.sealers).name,
			"first sealer deterministic");
		t.assertseq((hd ch4.sealers).burden, (hd ch.sealers).burden,
			"first sealer burden deterministic");
		if((hd ch.sealers).gospels != nil &&
			(hd ch4.sealers).gospels != nil)
			t.assertseq((hd (hd ch4.sealers).gospels).text,
				(hd (hd ch.sealers).gospels).text,
				"first gospel deterministic");
	}

	# A told gospel is one of the written ones, under a gospel
	# topic, and repeats from the same RNG state.
	(gtopic, gtext) := hist->gospel(ch, rngstate(big 5));
	t.assert(len gtopic > 7 && gtopic[0:7] == "gospel:", "gospel topic");
	t.assert(len gtext > 0, "gospel text");
	written := 0;
	for(l8 := ch.sealers; l8 != nil; l8 = tl l8)
		for(l9 := (hd l8).gospels; l9 != nil; l9 = tl l9)
			if((hd l9).text == gtext)
				written = 1;
	t.assert(written, "told gospel is a written gospel");
	(gtopic2, gtext2) := hist->gospel(ch, rngstate(big 5));
	t.assertseq(gtopic2, gtopic, "gospel topic deterministic");
	t.assertseq(gtext2, gtext, "gospel text deterministic");

	# In written order: gospelat(0) is the first gospel of the
	# first sealer, gospelat(1) the next, and the well runs dry.
	if(ch.sealers != nil && (hd ch.sealers).gospels != nil){
		(atopic, atext) := hist->gospelat(ch, 0);
		t.assertseq(atext, (hd (hd ch.sealers).gospels).text,
			"gospelat 0 is the first gospel");
		t.assert(len atopic > 7 && atopic[0:7] == "gospel:",
			"gospelat topic");
		(btopic, btext) := hist->gospelat(ch, 1);
		t.assert(len btext > 0 && btext != atext,
			"gospelat 1 is the next gospel");
		(ztopic, etext) := hist->gospelat(ch, 100000);
		t.assertseq(etext, "", "gospelat past the end is empty");
	}

	finish(t);
}

rngstate(seed: big): ref Rng->State
{
	if(rngmod == nil)
		rngmod = load Rng Rng->PATH;
	return rngmod->new(seed);
}

stripall(s, p: string): string
{
	if(len p == 0)
		return s;
	out := "";
	rest := s;
	for(;;){
		j := findsub(rest, p);
		if(j < 0){
			out += rest;
			break;
		}
		out += rest[0:j] + "X";
		rest = rest[j + len p:];
	}
	return out;
}

findsub(s, p: string): int
{
	if(len p == 0)
		return 0;
	for(i := 0; i + len p <= len s; i++)
		if(s[i:i+len p] == p)
			return i;
	return -1;
}

finish(t: ref T)
{
	if(testing->done(t)){
		testing->summary(1, 0, 0);
		return;
	}
	testing->summary(1, 1, 0);
	raise "fail:history tests failed";
}
