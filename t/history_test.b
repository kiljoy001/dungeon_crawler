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

include "spice.m";
	spice: Spice;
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
	spice = load Spice Spice->PATH;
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
		t.assert(r != nil && (len r.place < 4 || (r.place[0:4] != "Thre" && r.place != "The Smithy" && r.place != "The Relief Stall" && r.place != "A Camp Trader")), "and it is not a shop");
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
		if(findsub(text1, r.name) >= 0 && findsub(text1, hist->midplace(r.place)) >= 0)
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

	# A floor shows the burden sealed there; elsewhere, the age as
	# old as the floor is deep.
	{
		ages: list of ref History->Sealer;
		for(sl := ch.sealers; sl != nil; sl = tl sl)
			ages = hd sl :: ages;	# young to old
		youngest := hd ages;
		oldest: ref History->Sealer;
		for(sl = ch.sealers; sl != nil && oldest == nil; sl = tl sl)
			oldest = hd sl;
		yplace := (hd youngest.gospels).place;
		t.assertseq(hist->floorburden(ch, yplace, 1), slugof(youngest.burden),
			"floor burden is the burden sealed there");
		t.assertseq(hist->floorburden(ch, yplace + " (B4)", 9), slugof(youngest.burden),
			"a generated floor keeps its place's burden");
		t.assertseq(hist->floorburden(ch, yplace + " (B4 Sanctum)", 9), slugof(youngest.burden),
			"a sanctum keeps its place's burden");
		t.assertseq(hist->floorburden(ch, "nowhere sealed", 1), slugof(youngest.burden),
			"an unsealed first floor shows the youngest age");
		t.assertseq(hist->floorburden(ch, "nowhere sealed", 99), slugof(oldest.burden),
			"an unsealed deep floor shows the oldest age");
		t.assertseq(hist->floorburden(nil, "x", 1), "", "no chronicle, no burden");
		seen := 0;
		for(d := 1; d <= 5; d++)
			if(hist->floorburden(ch, "nowhere sealed", d) != hist->floorburden(ch, "nowhere sealed", d + 1))
				seen++;
		t.assert(seen >= 3, "unsealed floors change burden with depth");
	}

	# Signs: a floor's first four tell one story of its burden, each floor
	# down has another, and what is past them is a notice as before.
	{
		all: list of string;
		blanks := 0; twice := 0; named := 0; people := 0; long := 0; script := 0;
		floors := 0;
		for(sd := 1; sd <= 60; sd++){
			c2 := hist->generate(cat, History->MADENAMES + big sd);
			for(dp := 1; dp <= 6; dp++){
				floors++;
				place := "nowhere sealed";
				old := findsub(hist->notice(c2, place, dp, 5), "Ward-script") == 0;
				for(sn := 0; sn < History->STORYSIGNS; sn++){
					txt := hist->sign(cat, c2, place, dp, sn * 40, sn);
					if(txt != hist->sign(cat, c2, place, dp, sn * 40, sn))
						twice++;
					if(len txt < 40 || findsub(txt, "{") >= 0 || findsub(txt, "}") >= 0)
						blanks++;
					if(len txt > 420)
						long++;
					if(old && sn < 3 && findsub(txt, "Ward-script") < 0)
						script++;
					dup := 0;
					for(al := all; al != nil; al = tl al)
						if(hd al == txt)
							dup = 1;
					if(!dup)
						all = txt :: all;
				}
				if(hist->sign(cat, c2, place, dp, 7, 4) != hist->notice(c2, place, dp, 7))
					named++;
			}
			one := hist->sign(cat, c2, "nowhere sealed", 1, 0, 0);
			if(one == hist->sign(cat, c2, "nowhere sealed", 1, 1, 1))
				people++;
		}
		t.asserteq(blanks, 0, "a sign says something, with every name filled in");
		t.asserteq(twice, 0, "a sign reads the same every time");
		t.asserteq(long, 0, "and is short enough to read on a wall");
		t.asserteq(script, 0, "the elves' floors have a story of their own");
		t.asserteq(named, 0, "a notice past the story is one of the keepers'");
		t.asserteq(people, 0, "a floor's signs are parts and not copies");
		t.assert(len all > 300, "runs do not read alike: " + string len all);
		bank := 0;
		keys := array[] of {"rust", "pale", "drowned", "ash", "hollow", "unlit"};
		for(ki := 0; ki < len keys; ki++)
			for(sc := 1; sc <= 4; sc++){
				nsg := spice->count(cat, "signs." + keys[ki] + "." + string sc);
				t.asserteq(nsg, History->STORYSIGNS, "each burden has four stories of four signs");
				bank += nsg;
			}
		t.asserteq(bank + spice->count(cat, "signs.elves.1"), 100, "a hundred signs in all");
	}

	# Notices: the same text each time a cell's notice is read, written
	# from the age its floor belongs to, in every form a keeper's stair
	# has (an order, the faction's notice, a crew's tally, a surveyor's
	# plate, an order with a later hand under it); on the elves' floors,
	# ward-script.
	{
		ages: list of ref History->Sealer;
		for(sl := ch.sealers; sl != nil; sl = tl sl)
			ages = hd sl :: ages;	# young to old
		youngest := hd ages;
		yplace := (hd youngest.gospels).place;
		n0 := hist->notice(ch, yplace + " (B2)", 2, 40);
		t.assert(len n0 > 0, "a notice has something written on it");
		t.assertseq(hist->notice(ch, yplace + " (B2)", 2, 40), n0, "a notice reads the same every time");
		t.assertseq(hist->notice(nil, yplace, 2, 40), "", "no chronicle, no notice");
		orders := 0; faction := 0; tally := 0; survey := 0; later := 0; other := 0;
		distinct: list of string;
		for(k := 0; k < 120; k++){
			txt := hist->notice(ch, yplace + " (B2)", 2, k * 37);
			if(findsub(txt, "By order of " + youngest.name) >= 0)
				orders++;
			else if(findsub(txt, "A notice of the " + ch.faction) >= 0)
				faction++;
			else if(findsub(txt, "worked " + youngest.name + "'s seal") >= 0 &&
				findsub(txt, "WENT DOWN") >= 0)
				tally++;
			else if(findsub(txt, yplace + ", surveyed for " + youngest.name) >= 0 &&
				findsub(txt, "(B2)") < 0)
				survey++;
			else if(findsub(txt, "in a later hand") >= 0)
				later++;
			else
				other++;
			dup := 0;
			for(dl := distinct; dl != nil; dl = tl dl)
				if(hd dl == txt)
					dup = 1;
			if(!dup)
				distinct = txt :: distinct;
		}
		t.assert(orders > 0, "a keeper's order names the keeper of the floor's seal");
		t.assert(faction > 0, "the town's faction posts notices of its own");
		t.assert(tally > 0, "a crew's tally counts who went down and who came up");
		t.assert(survey > 0, "a surveyor's plate names the place, not its floor");
		t.assert(later > 0, "some orders have a later hand under them");
		t.asserteq(other, 0, "every notice is one of the keepers' forms");
		t.assert(len distinct >= 12, "the stair is not papered with one notice");
		t.assert(findsub(hist->notice(ch, "nowhere sealed", 99, 5), "Ward-script") == 0,
			"the elves' floors carry ward-script, not notices");
	}

	# The town: its trouble named for the screen, and its board's
	# notices read in turn.
	{
		slugs := array[] of { "ash-well", "wolves", "burned-barn", "flood", "blue-lamps", "sealed-voice" };
		ps := hist->problemslug(ch);
		known := 0;
		for(i := 0; i < len slugs; i++)
			if(ps == slugs[i])
				known = 1;
		t.assert(known, "the town's trouble has its name: " + ps);
		t.assertseq(hist->problemslug(nil), "", "no chronicle, no trouble");
		seenslugs := 0;
		for(sd := big 1; sd <= big 40; sd++){
			c2 := hist->generate(cat, sd);
			if(c2 != nil && hist->problemslug(c2) != ps)
				seenslugs++;
		}
		t.assert(seenslugs > 0, "towns have different troubles");

		circ := hist->board(cat, ch, 0, "Bram", 0);
		t.assert(findsub(circ, ch.faction + " reminds the people of " + ch.town) >= 0,
			"the board's first notice is the faction's circular");
		t.assert(findsub(hist->board(cat, ch, 1, "Bram", 0), "by order of the " + ch.faction) >= 0,
			"the faction posts its order on the town's trouble");
		t.assert(findsub(hist->board(cat, ch, 2, "Bram", 0), "MISSING, last seen at the stair") >= 0,
			"the board lists the missing");
		t.assertseq(hist->board(cat, ch, 2, "Bram", 0), hist->board(cat, ch, 2, "Bram", 0),
			"the missing are the same names each time");
		for(sd3 := big 1; sd3 <= big 30; sd3++){
			c3 := hist->generate(cat, sd3);
			if(c3 == nil)
				continue;
			miss := hist->board(cat, c3, 2, "", 0);
			for(sl := c3.sealers; sl != nil; sl = tl sl)
				t.assert(findsub(miss, " " + (hd sl).name + ",") < 0 && findsub(miss, " " + (hd sl).name + ".") < 0,
					"none of the missing is a keeper: " + (hd sl).name);
		}
		tally0 := hist->board(cat, ch, 3, "Bram", 0);
		t.assert(findsub(tally0, "parties gone down the stair") >= 0, "the board keeps the year's tally");
		t.assert(findsub(tally0, "Bram") < 0, "a party that has walked no floors is not on it");
		t.assert(findsub(hist->board(cat, ch, 3, "Bram", 4), "Bram's party: 4 floors walked.  Came back.") >= 0,
			"a party that has been down is chalked last");
		mem := hist->board(cat, ch, 4, "Bram", 0);
		allnamed := 1;
		for(sl := ch.sealers; sl != nil; sl = tl sl)
			if(findsub(mem, (hd sl).name + ",") < 0 && findsub(mem, (hd sl).name + " of the ancient elves") < 0)
				allnamed = 0;
		t.assert(allnamed, "the memorial stone names every keeper");
		t.assertseq(hist->board(cat, ch, 5, "Bram", 0), circ, "the board's notices come round again");
		t.assertseq(hist->board(cat, nil, 0, "Bram", 0), "", "no chronicle, no board");
	}

	# New runs' people have made names; a run saved before keeps the
	# dozen it had, whose relics it is marked with.  All else is the
	# same record's shape.
	{
		names: list of string;
		for(sd9 := big 1; sd9 <= big 30; sd9++){
			old := hist->generate(cat, sd9);
			new := hist->generate(cat, sd9 + History->MADENAMES);
			again := hist->generate(cat, sd9 + History->MADENAMES);
			t.assert(listed(cat, old.founder), "an older run keeps its names");
			t.assertseq(again.founder, new.founder, "made founder deterministic");
			t.asserteq(len new.sealers, len old.sealers, "as many keepers");
			for(ol := tl old.sealers; ol != nil; ol = tl ol)
				t.assert(listed(cat, (hd ol).name), "an older run keeps its keepers");
			for(nl9 := new.sealers; nl9 != nil; nl9 = tl nl9){
				dup := 0;
				for(rest := tl nl9; rest != nil; rest = tl rest)
					if((hd rest).name == (hd nl9).name)
						dup = 1;
				t.assert(!dup, "no two keepers share a made name");
			}
			t.assert(findsub(hist->board(cat, new, 2, "", 0), "MISSING") >= 0, "the missing are posted");
			found9 := 0;
			for(sl9 := names; sl9 != nil; sl9 = tl sl9)
				if(hd sl9 == new.founder)
					found9 = 1;
			if(!found9)
				names = new.founder :: names;
		}
		t.assert(len names >= 25, "thirty towns have different founders");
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

slugof(b: string): string
{
	slugs := array[] of { "rust-choir", "pale-brood", "drowned-saint",
		"ash-parliament", "hollow-engine", "unlit-flock" };
	names := array[] of { "the Rust Choir", "the Pale Brood", "the Drowned Saint",
		"the Ash Parliament", "the Hollow Engine", "the Unlit Flock" };
	for(i := 0; i < len names; i++)
		if(names[i] == b)
			return slugs[i];
	return "?";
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

# Whether a name is one of the catalog's.
listed(cat: ref Data->Catalog, name: string): int
{
	for(l := cat.names; l != nil; l = tl l)
		if((hd l).name == name)
			return 1;
	return 0;
}
