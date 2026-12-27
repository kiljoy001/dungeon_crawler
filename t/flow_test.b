implement FlowTest;

include "sys.m";
	sys: Sys;

include "draw.m";

include "testing.m";
	testing: Testing;
	T: import testing;

include "flow.m";
	flow: Flow;
	State: import flow;

FlowTest: module {
	init: fn(ctxt: ref Draw->Context, args: list of string);
};

stderr: ref Sys->FD;
data: Data;
rules: Rules;
battle: Battle;
rng: Rng;
cat: ref Data->Catalog;

init(nil: ref Draw->Context, nil: list of string)
{
	sys = load Sys Sys->PATH;
	stderr = sys->fildes(2);
	testing = load Testing Testing->PATH;
	flow = load Flow Flow->PATH;
	data = load Data Data->PATH;
	rules = load Rules Rules->PATH;
	battle = load Battle Battle->PATH;
	rng = load Rng Rng->PATH;
	if(testing == nil || flow == nil || data == nil || rules == nil ||
		battle == nil || rng == nil){
		sys->fprint(stderr, "flow_test: cannot load a module: %r\n");
		raise "fail:load";
	}
	testing->init();
	t := testing->newT("flow");
	(cat0, err) := data->loaddir("/data");
	cat = cat0;
	if(err != nil){
		t.assert(0, "load /data: "+err);
		finish(t);
		return;
	}

	# Attack: command -> target -> engine.
	st := fight("warden", "ember-lance");
	f := flow->new(st);
	t.asserteq(flow->modeof(f), flow->COMMAND, "attack command mode");
	ev := flow->command(f, Battle->ATTACK);
	t.asserteq(flow->modeof(f), flow->TARGET, "attack target mode");
	t.assert(flow->targets(f) != nil, "attack targets");
	hp0 := st.units[1].c.hp;
	ev = flow->target(f, 1);
	t.assert(ev != nil, "attack events");
	t.assert(st.units[1].c.hp < hp0, "attack resolved");
	t.assert(flow->modeof(f) == flow->FOES || flow->modeof(f) == flow->OVER,
		"attack hands the turn on");

	# Magic spends the magic pool.
	st = fight("arcwright", "ember-lance");
	f = flow->new(st);
	ev = flow->command(f, Battle->MAGIC);
	t.asserteq(flow->modeof(f), flow->ABILITY, "magic ability mode");
	t.assert(flow->abilities(f) != nil, "magic abilities");
	t.assert(hasstr(flow->abilities(f), "cinder-burst"),
		"stat-unlocked magic appears");
	mp0 := st.units[0].c.magic;
	ev = flow->ability(f, "ember-lance");
	t.asserteq(flow->modeof(f), flow->TARGET, "magic target mode");
	ev = flow->target(f, 1);
	t.assert(st.units[0].c.magic < mp0, "magic cost paid");

	# Psycho spends the psycho pool.
	st = fight("cantor", "dread-note");
	f = flow->new(st);
	ev = flow->command(f, Battle->PSYCHO);
	t.asserteq(flow->modeof(f), flow->ABILITY, "psycho ability mode");
	t.assert(flow->abilities(f) != nil, "psycho abilities");
	pp0 := st.units[0].c.psycho;
	ev = flow->ability(f, "dread-note");
	ev = flow->target(f, 1);
	t.assert(st.units[0].c.psycho < pp0, "psycho cost paid");

	# Defend/guard is immediate and sets guard.
	st = fight("warden", "cleave");
	f = flow->new(st);
	ev = flow->command(f, Battle->GUARD);
	t.assert(ev != nil, "guard events");
	t.asserteq(st.units[0].c.guarding, 1, "guard flag");

	# Item use heals and consumes a stack.
	st = fight("warden", "cleave");
	st.units[0].c.hp = 10;
	f = flow->new(st);
	ev = flow->command(f, Battle->ITEM);
	t.asserteq(flow->modeof(f), flow->ITEM, "item mode");
	t.assert(flow->items(f) != nil, "items");
	ev = flow->item(f, "salve");
	t.asserteq(flow->modeof(f), flow->TARGET, "item target mode");
	ev = flow->target(f, 0);
	t.assert(st.units[0].c.hp > 10, "item healed");
	t.asserteq(battle->bagcount(st.bag, "salve"), 1, "item consumed");

	# Healing cannot target a downed ally; revive can.
	rev := ref Rules->Item("revive-tonic", "Revive tonic", "", "revive", "", "", "",
		0, 0, 0, 1, 0, 0, 0, 0, 0, 0, "common", 0, 0, 0, nil, "");
	cat.items = rev :: cat.items;
	st = fight2();
	st.units[1].c.hp = 0;
	f = flow->new(st);
	ev = flow->command(f, Battle->ITEM);
	t.assert(flow->items(f) != nil, "two-item list");
	ev = flow->item(f, "salve");
	t.assert(!hasint(flow->targets(f), 1), "heal excludes downed ally");
	ev = flow->target(f, 1);
	t.assert(ev == nil, "heal cannot target downed ally");
	ev = flow->command(f, Battle->ITEM);
	ev = flow->item(f, "revive-tonic");
	t.assert(hasint(flow->targets(f), 1), "revive includes downed ally");
	t.assert(!hasint(flow->targets(f), 0), "revive leaves out those who stand");
	ev = flow->target(f, 1);
	t.assert(st.units[1].c.hp > 0, "revive raises ally");
	t.asserteq(battle->bagcount(st.bag, "revive-tonic"), 0, "revive consumed");
	st = fight2();
	st.units[1].c.hp = 1;
	f = flow->new(st);
	flow->command(f, Battle->ITEM);
	flow->item(f, "revive-tonic");
	t.asserteq(flow->modeof(f), flow->ITEM, "a revive with no one down asks for no target");

	# Each calling has its own kit: it sees its signature
	# skills, never another calling's, however its stats grow.
	{
		wk := kitof("Warden", Rules->Stats(30, 16, 20, 14, 14), "cleave");
		t.assert(hasstr(wk, "cleave") && hasstr(wk, "sunder") &&
			hasstr(wk, "ash-ward") && hasstr(wk, "iron-oath"),
			"warden kit: cleave, sunder, ash-ward, iron-oath");
		t.assert(!hasstr(wk, "ember-lance") && !hasstr(wk, "dread-note") &&
			!hasstr(wk, "slipstep") && !hasstr(wk, "sanctuary-bell"),
			"warden sees no other calling's skills");
		wf := kitof("Wayfarer", Rules->Stats(18, 26, 18, 20, 12), "slipstep");
		t.assert(hasstr(wf, "slipstep") && hasstr(wf, "phantom-rend") &&
			hasstr(wf, "windspirit"),
			"wayfarer kit: slipstep, phantom-rend, windspirit: " +
			kitstr(wf));
		t.assert(!hasstr(wf, "cleave") && !hasstr(wf, "ember-lance") &&
			!hasstr(wf, "dread-note"),
			"wayfarer sees no other calling's skills");
		ew := kitof("Arcwright", Rules->Stats(12, 16, 20, 22, 26), "ember-lance");
		t.assert(hasstr(ew, "ember-lance") && hasstr(ew, "cinder-burst") &&
			hasstr(ew, "soulfire-ruin"),
			"emberwright kit: ember-lance, cinder-burst, soulfire-ruin: " +
			kitstr(ew));
		t.assert(!hasstr(ew, "cleave") && !hasstr(ew, "dread-note") &&
			!hasstr(ew, "hollow-chime") && !hasstr(ew, "slipstep"),
			"emberwright sees no other calling's skills");
		br := kitof("Cantor", Rules->Stats(12, 18, 22, 30, 14), "dread-note");
		t.assert(hasstr(br, "dread-note") && hasstr(br, "hollow-chime") &&
			hasstr(br, "sanctuary-bell"),
			"bellringer kit: dread-note, hollow-chime, sanctuary-bell");
		t.assert(!hasstr(br, "ember-lance") && !hasstr(br, "cleave") &&
			!hasstr(br, "slipstep") && !hasstr(br, "iron-oath"),
			"bellringer sees no other calling's skills");

		# The Mender is the party's healer: her own kit, and
		# nobody else's skills.
		md := kitof("Mender", Rules->Stats(14, 16, 28, 20, 18), "mend");
		t.assert(hasstr(md, "mend") && hasstr(md, "field-dressing"),
			"mender kit: mend, field-dressing");
		t.assert(!hasstr(md, "ember-lance") &&
			!hasstr(md, "sanctuary-bell") && !hasstr(md, "iron-oath"),
			"mender sees no other calling's skills");
		t.assert(!hasstr(md, "threshold-grace"),
			"threshold-grace locked at first");
		t.assert(hasstr(kitof("Mender",
			Rules->Stats(14, 16, 30, 20, 18), "mend"), "threshold-grace"),
			"threshold-grace opens at willpower 30");

		# The grace can be aimed at the fallen, and raises them.
		{
			mp := array[2] of ref Battle->Member;
			mc := rules->newcharacter("Med", "Mender",
				Rules->Stats(14, 30, 30, 20, 18), "mend");
			wc := rules->newcharacter("Ward", "Warden",
				Rules->Stats(30, 16, 20, 14, 14), "cleave");
			mp[0] = ref Battle->Member(mc,
				"mend" :: "threshold-grace" :: nil);
			mp[1] = ref Battle->Member(wc, "cleave" :: nil);
			fe := array[1] of ref Data->Enemy;
			fe[0] = data->findenemy(cat, "grout-rat");
			fs := battle->start(mp, fe, cat, battle->newbag(),
				rng->new(big 9));
			fs.units[1].c.hp = 0;
			ff := flow->new(fs);
			flow->command(ff, Battle->MAGIC);
			flow->ability(ff, "threshold-grace");
			fev := flow->target(ff, 1);
			t.assert(fev != nil && fs.units[1].c.hp > 0,
				"threshold-grace raises the fallen");
		}

		# One late skill per calling, earned by growing the
		# calling's own stat past its starting value.
		t.assert(!hasstr(wf, "throat-cut"), "throat-cut locked at first");
		t.assert(hasstr(kitof("Wayfarer",
			Rules->Stats(18, 30, 18, 20, 12), "slipstep"), "throat-cut"),
			"throat-cut opens at agility 30");
		t.assert(!hasstr(ew, "immolate"), "immolate locked at first");
		t.assert(hasstr(kitof("Arcwright",
			Rules->Stats(12, 16, 20, 22, 30), "ember-lance"), "immolate"),
			"immolate opens at intelligence 30");
		t.assert(!hasstr(kitof("Cantor",
			Rules->Stats(12, 18, 22, 22, 14), "dread-note"), "requiem"),
			"requiem locked below charisma 26");
		t.assert(hasstr(br, "requiem"), "requiem opens at charisma 26");
		t.assert(!hasstr(wk, "last-stand"), "last-stand locked at first");
		t.assert(hasstr(kitof("Warden",
			Rules->Stats(30, 16, 26, 14, 14), "cleave"), "last-stand"),
			"last-stand opens at willpower 26");
	}

	# A move that cannot be paid for stays on the list, and says why it
	# cannot be used; it works again once the pool is back.
	st = fight("arcwright", "ember-lance");
	had := st.units[0].c.magic;
	st.units[0].c.magic = 0;
	f = flow->new(st);
	flow->command(f, Battle->MAGIC);
	t.assert(hasstr(flow->abilities(f), "ember-lance"), "a move not paid for is still listed");
	t.assertseq(flow->lacks(f, "ember-lance"), "MP", "and says what is short");
	t.assert(flow->ability(f, "ember-lance") == nil &&
		flow->modeof(f) == Flow->ABILITY && f.message != "", "and is not used up to nothing");
	st.units[0].c.magic = had;
	flow->ability(f, "ember-lance");
	t.asserteq(flow->modeof(f), Flow->TARGET, "it can be used once the pool is back");

	# Foes act one turn at a time, and only when told to.
	st = fight("warden", "cleave");
	st.units[1].c.hp = 500;
	f = flow->new(st);
	hhp := st.units[0].c.hp;
	flow->command(f, Battle->GUARD);
	t.asserteq(flow->modeof(f), Flow->FOES, "a foe's turn waits to be taken");
	t.asserteq(st.units[0].c.hp, hhp, "and no one is hurt before it is");
	t.assert(flow->command(f, Battle->GUARD) == nil &&
		flow->modeof(f) == Flow->FOES, "no command is taken on a foe's turn");
	t.asserteq(flow->cancel(f), Flow->FOES, "nor is it called off");
	t.assert(flow->foe(f) != nil, "the foe takes it");
	t.asserteq(flow->modeof(f), Flow->COMMAND, "and the hero is next");
	t.assert(flow->foe(f) == nil, "a foe has no turn on a hero's");

	# Back cancels an unfinished command.
	st = fight("warden", "cleave");
	f = flow->new(st);
	flow->command(f, Battle->ATTACK);
	t.asserteq(flow->cancel(f), flow->COMMAND, "cancel target");
	t.asserteq(flow->cancel(f), flow->COMMAND, "cancel keeps command");

	finish(t);
}

kitstr(l: list of string): string
{
	out := "";
	for(l2 := l; l2 != nil; l2 = tl l2)
		out += hd l2 + " ";
	return out;
}

# The union of the magic and psycho menus for one fresh
# character: everything that calling can pick in a fight.
kitof(class: string, s: Rules->Stats, innate: string): list of string
{
	cc := rules->newcharacter("Tester", class, s, innate);
	p := array[1] of ref Battle->Member;
	p[0] = ref Battle->Member(cc, innate :: nil);
	e := array[1] of ref Data->Enemy;
	e[0] = data->findenemy(cat, "grout-rat");
	out: list of string;
	for(cmd := Battle->MAGIC; cmd <= Battle->PSYCHO; cmd++){
		st := battle->start(p, e, cat, battle->newbag(), rng->new(big 5));
		f := flow->new(st);
		flow->command(f, cmd);
		for(l := flow->abilities(f); l != nil; l = tl l)
			if(!hasstr(out, hd l))
				out = hd l :: out;
	}
	return out;
}

fight2(): ref Battle->State
{
	c1 := rules->newcharacter("Bram", "warden",
		Rules->Stats(26, 16, 20, 14, 14), "cleave");
	c2 := rules->newcharacter("Maud", "cantor",
		Rules->Stats(14, 18, 20, 28, 14), "dread-note");
	c2.hp = 0;
	p := array[2] of ref Battle->Member;
	p[0] = ref Battle->Member(c1, "cleave" :: nil);
	p[1] = ref Battle->Member(c2, "dread-note" :: nil);
	e := array[1] of ref Data->Enemy;
	e[0] = data->findenemy(cat, "grout-rat");
	b := battle->newbag();
	battle->bagadd(b, "salve", 2);
	battle->bagadd(b, "revive-tonic", 1);
	return battle->start(p, e, cat, b, rng->new(big 5));
}

hasstr(l: list of string, s: string): int
{
	for(; l != nil; l = tl l)
		if(hd l == s)
			return 1;
	return 0;
}

hasint(l: list of int, n: int): int
{
	for(; l != nil; l = tl l)
		if(hd l == n)
			return 1;
	return 0;
}

fight(class, ability: string): ref Battle->State
{
	c := rules->newcharacter("Tester", class,
		Rules->Stats(26, 16, 20, 14, 14), ability);
	if(class == "arcwright")
		c = rules->newcharacter("Tester", class,
			Rules->Stats(12, 16, 20, 16, 28), ability);
	if(class == "cantor")
		c = rules->newcharacter("Tester", class,
			Rules->Stats(14, 18, 20, 28, 14), ability);
	p := array[1] of ref Battle->Member;
	p[0] = ref Battle->Member(c, ability :: nil);
	e := array[1] of ref Data->Enemy;
	e[0] = data->findenemy(cat, "grout-rat");
	b := battle->newbag();
	battle->bagadd(b, "salve", 2);
	return battle->start(p, e, cat, b, rng->new(big 5));
}

finish(t: ref T)
{
	if(testing->done(t)){
		testing->summary(1, 0, 0);
		return;
	}
	testing->summary(1, 1, 0);
	raise "fail:flow tests failed";
}
