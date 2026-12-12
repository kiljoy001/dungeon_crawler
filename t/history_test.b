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

	# The town entry line names the town, founder, and faction.
	line := hist->townline(ch);
	t.assert(len line > 0, "town line");
	t.assert(findsub(line, ch.town) >= 0, "town line names town");
	t.assert(findsub(line, ch.founder) >= 0, "town line names founder");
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

	finish(t);
}

rngstate(seed: big): ref Rng->State
{
	if(rngmod == nil)
		rngmod = load Rng Rng->PATH;
	return rngmod->new(seed);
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
