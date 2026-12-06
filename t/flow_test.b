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
	t.assert(flow->modeof(f) == flow->COMMAND || flow->modeof(f) == flow->OVER,
		"attack returns control");

	# Magic spends the magic pool.
	st = fight("emberwright", "ember-lance");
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
	st = fight("bellringer", "dread-note");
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
	rev := ref Rules->Item("revive-tonic", "Revive tonic", "", "revive", "", "",
		0, 0, 0, 1, 0, 0, 0, 0, 0, 0, "common", 0, 0, 0);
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
	ev = flow->target(f, 1);
	t.assert(st.units[1].c.hp > 0, "revive raises ally");
	t.asserteq(battle->bagcount(st.bag, "revive-tonic"), 0, "revive consumed");

	# Back cancels an unfinished command.
	st = fight("warden", "cleave");
	f = flow->new(st);
	flow->command(f, Battle->ATTACK);
	t.asserteq(flow->cancel(f), flow->COMMAND, "cancel target");
	t.asserteq(flow->cancel(f), flow->COMMAND, "cancel keeps command");

	finish(t);
}

fight2(): ref Battle->State
{
	c1 := rules->newcharacter("Bram", "warden",
		Rules->Stats(26, 16, 20, 14, 14), "cleave");
	c2 := rules->newcharacter("Maud", "bellringer",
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
	if(class == "emberwright")
		c = rules->newcharacter("Tester", class,
			Rules->Stats(12, 16, 20, 16, 28), ability);
	if(class == "bellringer")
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
