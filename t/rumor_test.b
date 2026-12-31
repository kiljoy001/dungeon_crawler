implement RumorTest;

include "sys.m";
	sys: Sys;

include "draw.m";

include "testing.m";
	testing: Testing;
	T: import testing;

include "data.m";
	data: Data;

include "explore.m";
	explore: Explore;

	rngmod: Rng;

include "rumor.m";
	ru: Rumor;
	Topic: import ru;
	Record: import ru;
	FLOOR, FEATURE, ITEM, ENEMY, STAIR, GOLD: import ru;

RumorTest: module {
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
	explore = load Explore Explore->PATH;
	rngmod = load Rng Rng->PATH;
	ru = load Rumor Rumor->PATH;
	if(testing == nil || data == nil || explore == nil ||
		rngmod == nil || ru == nil){
		sys->fprint(stderr, "rumor_test: cannot load a module: %r\n");
		raise "fail:load";
	}
	testing->init();
	t := testing->newT("rumor");
	(cat, err) := data->loaddir("/data");
	if(err != nil){
		t.assert(0, "load /data: "+err);
		finish(t);
		return;
	}
	fl := tofloor(data->findfloor(cat, "upper-stair"));
	t.assert(fl != nil, "floor");
	if(fl == nil){
		finish(t);
		return;
	}
	walk := explore->new(fl);
	npc := data->npcfor(cat, fl.id);
	t.assert(npc != nil, "floor npc");

	# Same seed gives the same topic and truth.
	(t1, q1) := ru->choose(cat, walk, rngmod->new(big 7));
	(t2, q2) := ru->choose(cat, walk, rngmod->new(big 7));
	t.assert(t1 != nil && t2 != nil, "topics chosen");
	if(t1 != nil && t2 != nil){
		t.asserteq(t1.kind, t2.kind, "topic kind deterministic");
		t.assertseq(t1.id, t2.id, "topic id deterministic");
		t.asserteq(q1, q2, "truth deterministic");
	}
	if(t1 != nil){
		t.assert(t1.kind >= FLOOR && t1.kind <= GOLD, "topic kind range");
		t.assert(q1 == 0 || q1 == 1, "truth is boolean");
		t.assert(len ru->kindname(t1.kind) > 0, "kind has a name");
		fb := ru->fallback(cat, t1, q1);
		t.assert(len fb > 0, "fallback text");
		t.assert(findsub(fb, t1.name) >= 0, "fallback names topic");
		rec := ru->record("npc", t1, q1, fb);
		t.assert(rec != nil, "record");
		if(rec != nil){
			t.assertseq(rec.text, fb, "record keeps text");
			t.assertseq(rec.topic, t1.name, "record topic");
			t.asserteq(rec.truth, q1, "record truth");
		}
	}

	# A lead-in lowercases the body's first letter as a
	# letter, never as its character code: no digit may sit
	# glued to a lowercase word in the finished text.
	{
		names := array[] of {"the stair down", "a second stair",
			"the Cistern eel", "the boss door", "a Warding rapier",
			"the chest", "the Grout rat"};
		for(i := 0; i < len names; i++)
			for(tr := 0; tr <= 1; tr++){
				tp := ref Topic(ENEMY, "tid", names[i], "");
				fb := ru->fallback(cat, tp, tr);
				bad := 0;
				for(j := 0; j + 1 < len fb; j++)
					if(fb[j] >= '0' && fb[j] <= '9' &&
						fb[j + 1] >= 'a' && fb[j + 1] <= 'z')
						bad = 1;
				t.assert(!bad, "no character codes in: " + fb);
			}
	}

	# Every kind has a true and a false template that substitutes the name.
	kinds := array[] of {FLOOR, FEATURE, ITEM, ENEMY, STAIR, GOLD};
	for(i := 0; i < len kinds; i++)
		for(tr := 0; tr <= 1; tr++){
			tp := ref Topic(kinds[i], "test-id", "the test thing", "");
			fb := ru->fallback(cat, tp, tr);
			t.assert(len fb > 0, "fallback kind "+string kinds[i]);
			t.assert(findsub(fb, "the test thing") >= 0,
				"fallback substitutes name");
		}

	# Coda variety: assembled rumors (core plus a closing
	# sentence, Qud-style slot assembly) give more shapes
	# than the four core templates alone can.
	{
		names := array[] of {"the chest", "the stair down",
			"a seal lever", "the boss door",
			"the deep portal", "the fixed post",
			"the chest", "a seal lever"};
		norms := array[len names] of string;
		distinct := 0;
		for(i := 0; i < len names; i++){
			tp := ref Topic(FEATURE, "tid", names[i],
				"north, a short walk");
			fb := ru->fallback(cat, tp, 1);
			j := findsub(fb, names[i]);
			norm := fb;
			if(j >= 0)
				norm = fb[0:j] + "X" +
					fb[j + len names[i]:];
			norms[i] = norm;
			same := 0;
			for(k := 0; k < i; k++)
				if(norms[k] == norm)
					same = 1;
			if(!same)
				distinct++;
		}
		t.assert(distinct >= 6,
			"assembled rumors vary beyond core templates");
	}

	# The rumored item is held by a super monster: a named,
	# buffed individual of one of this floor's species.
	# It is deterministic per floor, so the rumor told in
	# town names the same prize the fight will pay.
	h1 := ru->holder(cat, fl);
	h2 := ru->holder(cat, fl);
	t.assert(h1 != nil, "floor has a holder");
	if(h1 != nil && h2 != nil){
		t.assertseq(h1.itemname, h2.itemname,
			"holder item deterministic");
		t.assertseq(h1.name, h2.name,
			"holder name deterministic");
		t.assertseq(h1.enemyid, h2.enemyid,
			"holder species deterministic");
		t.assert(len h1.itemid > 0, "holder item id set");
		t.assert(len h1.name > 0, "holder is named");
		# Another run's rooms, another monster in them.
		fl2 := ref *fl;
		fl2.roomseed = fl.roomseed + 1;
		h3 := ru->holder(cat, fl2);
		t.assert(h3 != nil && h3.name != h1.name, "another run names it otherwise");
		t.assert(h3 != nil && h3.itemid == h1.itemid && h3.enemyid == h1.enemyid,
			"and it is the same prize");
	}
	# choose() can offer the held item as a topic.
	sawitem := 0;
	for(sd := big 1; sd <= big 40; sd++){
		(ti, qi) := ru->choose(cat, walk, rngmod->new(sd));
		if(ti != nil && ti.kind == ITEM && qi == 1){
			sawitem = 1;
			if(h1 != nil)
				t.assertseq(ti.name, h1.itemname,
					"item topic names the held item");
		}
	}
	t.assert(sawitem, "choose offers the held item");

	# Different seed still yields a valid choice.
	(t3, q3) := ru->choose(cat, walk, rngmod->new(big 8));
	t.assert(t3 != nil, "second seed topic");
	t.assert(q3 == 0 || q3 == 1, "second seed truth");

	# Template variety: rumors are phrased by procgen
	# templates now, and one kind must not phrase every
	# topic the same way.
	{
		names := array[] of {"the chest", "the stair down",
			"a seal lever", "the boss door",
			"the deep portal", "the fixed post"};
		norms := array[len names] of string;
		distinct := 0;
		for(i := 0; i < len names; i++){
			tp := ref Topic(FEATURE, "tid", names[i],
				"north, a short walk");
			fb := ru->fallback(cat, tp, 1);
			j := findsub(fb, names[i]);
			norm := fb;
			if(j >= 0)
				norm = fb[0:j] + "X" +
					fb[j + len names[i]:];
			norms[i] = norm;
			same := 0;
			for(k := 0; k < i; k++)
				if(norms[k] == norm)
					same = 1;
			if(!same)
				distinct++;
		}
		t.assert(distinct >= 3,
			"fallback phrasing varies by topic");
	}

	# Rumors come from this floor's own state, not the catalog:
	# no random items, no vault gold, enemies only from the
	# floor's encounter table, and features tell the truth.
	seenstair := 0;
	seenfoe := 0;
	for(seed := big 1; seed < big 41; seed++){
		(tt, qq) := ru->choose(cat, walk, rngmod->new(seed));
		if(tt == nil)
			continue;
		t.assert(tt.kind != GOLD, "no vault gold topics");
		if(tt.kind == ITEM){
			# Item topics are the floor's held item,
			# never a random catalog entry.
			t.asserteq(qq, 1, "held item rumor is true");
			if(h1 != nil)
				t.assertseq(tt.name, h1.itemname,
					"item topic is the held item");
		}
		if(tt.kind == STAIR && qq == 1){
			seenstair = 1;
			t.assertseq(tt.name, "the stair down",
				"stair topic is the real stair");
			t.assert(findsub(tt.hint, "north") >= 0 ||
				findsub(tt.hint, "south") >= 0 ||
				findsub(tt.hint, "east") >= 0 ||
				findsub(tt.hint, "west") >= 0,
				"stair rumor points somewhere");
		}
		if(tt.kind == ENEMY && qq == 1){
			seenfoe = 1;
			t.assert(tt.name == "Grout rat" ||
				tt.name == "Glowmoth",
				"enemy rumor hunts this floor");
		}
		if(tt.kind == ENEMY && qq == 0)
			t.assert(tt.name != "Grout rat" &&
				tt.name != "Glowmoth",
				"false enemy is a stranger here");
		if(tt.kind == FEATURE)
			t.asserteq(qq, 1, "feature rumors are true");
	}
	t.assert(seenstair, "stair rumor drawn");
	t.assert(seenfoe, "enemy rumor drawn");

	finish(t);
}

tofloor(f: ref Data->Floor): ref Explore->Floor
{
	if(f == nil)
		return nil;
	return ref Explore->Floor(f.id, f.name, f.depth, f.width, f.height,
		f.rate, f.calm, f.encounters, f.fixedgroup, f.chests, f.boss, f.map,
		f.material, f.lightcolor, f.lightpower, f.lightrange, f.ambient,
		f.fog, f.roomseed, f.outdoor, nil);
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
	raise "fail:rumor tests failed";
}
