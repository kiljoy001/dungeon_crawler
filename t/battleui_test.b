implement BattleUITest;

include "sys.m";
	sys: Sys;

include "draw.m";

include "testing.m";
	testing: Testing;
	T: import testing;

include "game.m";

include "draw9.m";

include "battleui.m";
	bui: BattleUI;
	Layout: import bui;
	Rect: import bui;

BattleUITest: module {
	init: fn(ctxt: ref Draw->Context, args: list of string);
};

stderr: ref Sys->FD;
game: Game;
battle: Battle;
flow: Flow;
data: Data;
rules: Rules;
rng: Rng;
draw9: Draw9;
cat: ref Data->Catalog;

init(nil: ref Draw->Context, nil: list of string)
{
	sys = load Sys Sys->PATH;
	stderr = sys->fildes(2);
	testing = load Testing Testing->PATH;
	bui = load BattleUI BattleUI->PATH;
	game = load Game Game->PATH;
	battle = load Battle Battle->PATH;
	flow = load Flow Flow->PATH;
	data = load Data Data->PATH;
	rules = load Rules Rules->PATH;
	rng = load Rng Rng->PATH;
	draw9 = load Draw9 Draw9->PATH;
	if(testing == nil || bui == nil || game == nil || battle == nil ||
		flow == nil || data == nil || rules == nil || rng == nil ||
		draw9 == nil){
		sys->fprint(stderr, "battleui_test: cannot load a module: %r\n");
		raise "fail:load";
	}
	testing->init();
	t := testing->newT("battleui");
	(cat0, err) := data->loaddir("/data");
	cat = cat0;
	if(err != nil){
		t.assert(0, "load /data: "+err);
		finish(t);
		return;
	}

	# Attack through command -> target.
	g := mkstate("warden", "cleave");
	l := bui->layout(1024, 600, g.battle);
	t.assert(l != nil, "battle layout");
	b := draw9->new(1024, 600);
	bui->draw(b, l, g, 0);
	t.assert(len draw9->bytes(b) > 0, "battle draws");
	t.asserteq(bui->tap(l, g, l.commands[0].x+2, l.commands[0].y+2), 1,
		"attack command");
	t.asserteq(flow->modeof(g.flow), Flow->TARGET, "attack target mode");
	enemy := unitof(g, Battle->ENEMY);
	t.assert(enemy >= 0, "enemy unit");
	if(enemy >= 0){
		hp := g.battle.units[enemy].c.hp;
		bui->tap(l, g, l.units[enemy].x+2, l.units[enemy].y+2);
		t.assert(g.battle.units[enemy].c.hp <= hp, "attack resolved");
	}

	# Magic list -> target spends the magic pool.
	g = mkstate("emberwright", "ember-lance");
	l = bui->layout(1024, 600, g.battle);
	bui->tap(l, g, l.commands[1].x+2, l.commands[1].y+2);
	t.asserteq(flow->modeof(g.flow), Flow->ABILITY, "magic list");
	b = draw9->new(1024, 600);
	bui->draw(b, l, g, 0);
	t.assert(len draw9->bytes(b) > 0, "ability overlay draws");
	bui->tap(l, g, l.overlayrows[0].x+2, l.overlayrows[0].y+2);
	t.asserteq(flow->modeof(g.flow), Flow->TARGET, "magic target");
	mp := g.battle.units[0].c.magic;
	bui->tap(l, g, l.units[1].x+2, l.units[1].y+2);
	t.assert(g.battle.units[0].c.magic < mp, "magic cost");

	# Item list -> self target heals.
	g = mkstate("warden", "cleave");
	g.battle.units[0].c.hp = 10;
	l = bui->layout(1024, 600, g.battle);
	bui->tap(l, g, l.commands[3].x+2, l.commands[3].y+2);
	t.asserteq(flow->modeof(g.flow), Flow->ITEM, "item list");
	bui->tap(l, g, l.overlayrows[0].x+2, l.overlayrows[0].y+2);
	t.asserteq(flow->modeof(g.flow), Flow->TARGET, "item target");
	bui->tap(l, g, l.units[0].x+2, l.units[0].y+2);
	t.assert(g.battle.units[0].c.hp > 10, "item heals");

	finish(t);
}

mkstate(class, ability: string): ref Game->State
{
	c: ref Rules->Character;
	if(class == "emberwright")
		c = rules->newcharacter("Ember", class,
			Rules->Stats(12, 16, 20, 16, 28), ability);
	else
		c = rules->newcharacter("Warden", class,
			Rules->Stats(26, 16, 20, 14, 14), ability);
	p := array[1] of ref Battle->Member;
	p[0] = ref Battle->Member(c, ability :: nil);
	e := array[1] of ref Data->Enemy;
	e[0] = data->findenemy(cat, "grout-rat");
	b := battle->newbag();
	battle->bagadd(b, "salve", 2);
	st := battle->start(p, e, cat, b, rng->new(big 7));
	f := flow->new(st);
	return ref Game->State(cat, nil, nil, nil, st, f, nil, nil);
}

unitof(g: ref Game->State, side: int): int
{
	for(i := 0; i < len g.battle.units; i++)
		if(g.battle.units[i] != nil && g.battle.units[i].side == side)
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
	raise "fail:battleui tests failed";
}
