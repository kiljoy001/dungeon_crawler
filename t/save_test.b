implement SaveTest;

include "sys.m";
	sys: Sys;

include "draw.m";

include "testing.m";
	testing: Testing;
	T: import testing;

include "save.m";
	save: Save;
	Member: import save;
	Run: import save;
	Rumor: import save;


SaveTest: module {
	init: fn(ctxt: ref Draw->Context, args: list of string);
};

stderr: ref Sys->FD;
rules: Rules;
rng: Rng;
dir: con "/tmp/vault-save-test";

init(nil: ref Draw->Context, nil: list of string)
{
	sys = load Sys Sys->PATH;
	stderr = sys->fildes(2);
	testing = load Testing Testing->PATH;
	if(testing == nil){
		sys->fprint(stderr, "save_test: cannot load %s: %r\n", Testing->PATH);
		raise "fail:load";
	}
	testing->init();
	save = load Save Save->PATH;
	if(save == nil){
		sys->fprint(stderr, "save_test: cannot load %s: %r\n", Save->PATH);
		raise "fail:load";
	}
	rules = load Rules Rules->PATH;
	if(rules == nil){
		sys->fprint(stderr, "save_test: cannot load %s: %r\n", Rules->PATH);
		raise "fail:load";
	}
	rng = load Rng Rng->PATH;
	if(rng == nil){
		sys->fprint(stderr, "save_test: cannot load %s: %r\n", Rng->PATH);
		raise "fail:load";
	}

	t := testing->newT("save");
	mkdir(dir, 8r777);
	clean();

	c := rules->newcharacter("Sennet", "wayfarer",
		Rules->Stats(18, 32, 17, 18, 20), "cleave");
	c.level = 3;
	c.xp = 64;
	c.points = 2;
	c.hp = 31;
	c.magic = 26;
	c.psycho = 34;
	c.weapon = "iron-shard";
	c.armor = "boiled-hide";
	c.charm = "ash-seal";
	c.helm = "iron-cap";
	c.boots = "mud-treads";
	c.gloves = "scribe-wraps";
	c.ring = "tin-band";
	c.amulet = "ward-pendant";
	c.bonus = Rules->Stats(0, 0, 2, 0, 0);
	abilities := "cleave" :: "ember-lance" :: "dread-note" :: nil;
	party := array[1] of ref Member;
	party[0] = ref Member(c, abilities);

	r := rng->new(big 9);
	for(i := 0; i < 7; i++)
		rng->nextu(r);
	state := rng->save(r);
	seen := array[2] of string;
	seen[0] = "##";
	seen[1] = "..";
	fstate := ref Explore->FloorState("upper-stair", seen, 50 :: 12 :: nil, 39 :: 3 :: nil, 0);
	bag := ("salve", 2) :: ("ash-tonic", 1) :: nil;
	rumors := ref Rumor("stair-warden", "the stair down",
		"I saw it go down.", 4, 1) :: nil;
	run := ref Run(big 9, state, 37, "upper-stair", 2, 1, 2, 12, 3, 0, 0, 0,
		big 1830, party, bag, fstate :: nil, nil, rumors,
		("goods:salve", 2) :: ("smith:short-sword", 1) :: nil,
		ref Save->Quest(Save->QFIND, 4711, 3, 45, Save->QDONE, 99, "Ama Lind") ::
		ref Save->Quest(Save->QHUNT, 12, 2, 52, Save->QTAKEN, 0, "Old Marrow") :: nil,
		ref Save->Fact("took", "Ama Lind", "Odric's lantern", "the cistern", 2) ::
		ref Save->Fact("lost", "Ama Lind", "", "the ash vault", 3) :: nil);

	# Encode and decode the whole run.
	text := save->encode(run);
	t.assert(len text > 0, "encoded text");
	(r2, err) := save->decode(text);
	t.assert(r2 != nil && err == nil, "decode run");
	if(r2 != nil){
		t.asserteq(r2.gold, 37, "gold");
		sold := 0;
		for(sl := r2.sold; sl != nil; sl = tl sl){
			if((hd sl).t0 == "goods:salve" && (hd sl).t1 == 2)
				sold++;
			if((hd sl).t0 == "smith:short-sword" && (hd sl).t1 == 1)
				sold++;
		}
		t.asserteq(sold, 2, "what left the shops' shelves is saved");
		t.asserteq(len r2.facts, 2, "what the party has done is saved");
		if(len r2.facts == 2){
			f := hd r2.facts;
			t.assert(f.verb == "took" && f.who == "Ama Lind" && f.what == "Odric's lantern" &&
				f.place == "the cistern" && f.day == 2 && (hd tl r2.facts).verb == "lost",
				"each thing as it was, in order");
		}
		t.assertseq(r2.floor, "upper-stair", "floor id");
		t.asserteq(r2.x, 2, "x");
		t.asserteq(r2.facing, 2, "facing");
		t.asserteq(r2.trailseed, 0, "trail seed");
		t.asserteq(r2.trailmode, 0, "trail mode");
		t.asserteq(r2.calmsteps, 3, "calmsteps");
		t.asserteq(len r2.party, 1, "party size");
		if(len r2.party == 1){
			c2 := r2.party[0].c;
			t.assertseq(c2.name, "Sennet", "name");
			t.asserteq(c2.level, 3, "level");
			t.asserteq(c2.stats.agility, 32, "stat");
			t.asserteq(c2.bonus.willpower, 2, "equipment bonus");
			t.asserteq(c2.hp, 31, "hp");
			t.assertseq(c2.weapon, "iron-shard", "weapon slot");
			t.assertseq(c2.armor, "boiled-hide", "armor slot");
			t.assertseq(c2.charm, "ash-seal", "charm slot");
			t.assertseq(c2.helm, "iron-cap", "helm slot");
			t.assertseq(c2.boots, "mud-treads", "boots slot");
			t.assertseq(c2.gloves, "scribe-wraps", "gloves slot");
			t.assertseq(c2.ring, "tin-band", "ring slot");
			t.assertseq(c2.amulet, "ward-pendant", "amulet slot");
			t.assert(r2.party[0].abilities != nil, "abilities");
			t.assertseq(hd r2.party[0].abilities, "cleave", "ability order first");
			t.assertseq(hd tl r2.party[0].abilities, "ember-lance", "ability order second");
		}
		t.asserteq(len r2.bag, 2, "bag size");
		t.asserteq(len r2.rumors, 1, "rumor count");
		if(r2.rumors != nil){
			rr := hd r2.rumors;
			t.assertseq(rr.npcid, "stair-warden", "rumor npc");
			t.assertseq(rr.text, "I saw it go down.", "rumor text");
			t.asserteq(rr.truth, 1, "rumor truth");
			t.asserteq(rr.kind, 4, "rumor kind");
		}
		t.asserteq(len r2.floors, 1, "floor count");
		if(len r2.floors == 1){
			f2 := hd r2.floors;
			t.assertseq(f2.seen[0], "##", "seen row 0");
			t.assertseq(f2.seen[1], "..", "seen row 1");
			t.asserteq(hd f2.opened, 50, "opened index first");
			t.asserteq(hd tl f2.opened, 12, "opened index order");
			t.asserteq(hd f2.cleared, 39, "cleared index first");
			t.asserteq(hd tl f2.cleared, 3, "cleared index order");
		}
		# RNG resumes from the same state.
		rr := rng->restore(r2.rng);
		t.assert(rr != nil, "restore saved rng");
		t.asserteq(rng->nextu(rr), rng->nextu(r), "rng state matches");
	}

	# Two generations and fallback to the other slot.
	run.gold = 38;
	e0 := save->store(dir, run);
	t.assert(e0 == nil, "store first");
	(r3, e1) := save->loaddir(dir);
	t.assert(r3 != nil && e1 == nil, "load first");
	if(r3 != nil) t.asserteq(r3.gold, 38, "first load gold");
	cur := readint(dir+"/save.cur");
	t.asserteq(cur, 0, "first store slot 0");

	run.gold = 39;
	e2 := save->store(dir, run);
	t.assert(e2 == nil, "store second");
	(r4, e3) := save->loaddir(dir);
	t.assert(r4 != nil && e3 == nil, "load second");
	if(r4 != nil) t.asserteq(r4.gold, 39, "second load gold");
	cur = readint(dir+"/save.cur");
	t.asserteq(cur, 1, "second store slot 1");

	# Corrupt the newest slot; the older one must load.
	writefile(dir+"/save.1", "garbage\n");
	(r5, e4) := save->loaddir(dir);
	t.assert(r5 != nil && e4 == nil, "fallback load");
	if(r5 != nil) t.asserteq(r5.gold, 38, "fallback gold");

	# Missing save.cur: both slots are tried.
	sys->remove(dir+"/save.cur");
	(r6, e5) := save->loaddir(dir);
	t.assert(r6 != nil && e5 == nil, "load without cur");

	# A version-1 save has no facing or trail and loads as north.
	old := replacefirst(text, "version=4", "version=1");
	old = replacefirst(old, "\tfacing=2\n", "");
	old = replacefirst(old, "\ttrailseed=0\n", "");
	old = replacefirst(old, "\ttrailmode=0\n", "");
	(r8, e7) := save->decode(old);
	t.assert(r8 != nil && e7 == nil, "version 1 save loads");
	if(r8 != nil)
		t.asserteq(r8.facing, 0, "version 1 faces north");

	# A version-2 save has facing but no trail fields.
	old = replacefirst(text, "version=4", "version=2");
	old = replacefirst(old, "\ttrailseed=0\n", "");
	old = replacefirst(old, "\ttrailmode=0\n", "");
	(r8b, e7b) := save->decode(old);
	t.assert(r8b != nil && e7b == nil, "version 2 save loads");
	if(r8b != nil)
		t.asserteq(r8b.facing, 2, "version 2 keeps facing");

	# A bad facing is refused.
	bad := replacefirst(text, "facing=2", "facing=9");
	(r9, e8) := save->decode(bad);
	t.assert(r9 == nil && e8 != nil, "bad facing refused");

	# Newer schema is refused.
	bad = replacefirst(text, "version=4", "version=5");
	(r7, e6) := save->decode(bad);
	t.assert(r7 == nil && e6 != nil, "newer version refused");

	(qr, qe) := save->decode(save->encode(run));
	t.assert(qe == nil && qr != nil && len qr.quests == 2, "quests are saved");
	if(qr != nil && len qr.quests == 2){
		q := hd qr.quests;
		t.assert(q.kind == Save->QFIND && q.seed == 4711 && q.depth == 3 && q.gold == 45 &&
			q.state == Save->QDONE && q.trail == 99 && q.name == "Ama Lind",
			"a quest comes back as it was, and in its order");
	}
	# A told-marker rumor carries empty text (vaultfall mark()).
	# It must round-trip, or every load after an autosave fails.
	marked := ref Run(big 9, state, 37, "upper-stair", 2, 1, 2, 12, 3, 0, 0, 0,
		big 1830, party, bag, fstate :: nil, nil,
		ref Rumor("stair-warden", "the stair down", "", 1, 1) :: rumors, nil, nil, nil);
	mtext := save->encode(marked);
	t.assert(len mtext > 0, "marker run encodes");
	(rm, em) := save->decode(mtext);
	t.assert(rm != nil && em == nil, "marker rumor decodes");
	if(rm != nil){
		t.asserteq(len rm.rumors, 2, "marker rumor count");
		if(rm.rumors != nil)
			t.assertseq((hd rm.rumors).text, "", "marker text stays empty");
	}

	# A version-3 save (written before checksums) still loads.
	old3 := replacefirst(text, "version=4", "version=3");
	(r12, e12) := save->decode(old3);
	t.assert(r12 != nil && e12 == nil, "version 3 save loads");
	if(r12 != nil)
		t.asserteq(r12.facing, 2, "version 3 keeps facing");

	# A tampered payload is refused, not loaded with wrong state.
	bad = replacefirst(text, "gold=37", "gold=38");
	(r10, e9) := save->decode(bad);
	t.assert(r10 == nil && e9 != nil, "tampered gold refused");

	# A tampered current slot falls back to the older slot.
	run.gold = 40;
	t.assert(save->store(dir, run) == nil, "store third");
	run.gold = 41;
	t.assert(save->store(dir, run) == nil, "store fourth");
	cur = readint(dir+"/save.cur");
	slotpath := dir+"/save."+string cur;
	writefile(slotpath, replacefirst(readtext(slotpath), "gold=41", "gold=99"));
	(r11, e10) := save->loaddir(dir);
	t.assert(r11 != nil && e10 == nil, "tampered slot falls back");
	if(r11 != nil) t.asserteq(r11.gold, 40, "fallback after tamper gold");

	clean();
	finish(t);
}

mkdir(path: string, perm: int)
{
	sys->create(path, Sys->OREAD, Sys->DMDIR|perm);
}

clean()
{
	sys->remove(dir+"/save.0");
	sys->remove(dir+"/save.1");
	sys->remove(dir+"/save.cur");
}

readint(path: string): int
{
	fd := sys->open(path, Sys->OREAD);
	if(fd == nil)
		return -1;
	buf := array[32] of byte;
	n := sys->read(fd, buf, len buf);
	if(n <= 0)
		return -1;
	s := string buf[0:n];
	v := 0;
	for(i := 0; i < len s; i++){
		c := int s[i];
		if(c < '0' || c > '9')
			break;
		v = v * 10 + (c - '0');
	}
	return v;
}

readtext(path: string): string
{
	fd := sys->open(path, Sys->OREAD);
	if(fd == nil)
		return "";
	buf := array[65536] of byte;
	n := sys->read(fd, buf, len buf);
	if(n <= 0)
		return "";
	return string buf[0:n];
}

writefile(path, s: string)
{
	fd := sys->create(path, Sys->OWRITE, 8r600);
	if(fd == nil)
		return;
	b := array of byte s;
	sys->write(fd, b, len b);
}

replacefirst(s, old, new: string): string
{
	for(i := 0; i + len old <= len s; i++)
		if(s[i:i+len old] == old)
			return s[0:i] + new + s[i+len old:];
	return s;
}

finish(t: ref T)
{
	if(testing->done(t)){
		testing->summary(1, 0, 0);
		return;
	}
	testing->summary(1, 1, 0);
	raise "fail:save tests failed";
}
