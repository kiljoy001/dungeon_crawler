implement BattleUITest;

include "sys.m";
	sys: Sys;

include "draw.m";

include "testing.m";
	testing: Testing;
	T: import testing;

include "game.m";

include "draw9.m";

include "icons.m";
	icons: Icons;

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
	icons = load Icons Icons->PATH;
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

	# A monster's health is not shown: the screen is the same whatever it is,
	# until the monster is beaten.
	g = mkstate("arcwright", "ember-lance");
	l = bui->layout(1024, 600, g.battle);
	foe := -1;
	for(hi := 0; hi < len g.battle.units; hi++)
		if(g.battle.units[hi].side == Battle->ENEMY)
			foe = hi;
	t.assert(foe >= 0, "a monster to hide the health of");
	if(foe >= 0){
		b = draw9->new(1024, 600);
		bui->draw(b, l, g, 0);
		whole := draw9->bytes(b);
		g.battle.units[foe].c.hp = 1;
		b = draw9->new(1024, 600);
		bui->draw(b, l, g, 0);
		t.assert(same(whole, draw9->bytes(b)), "a hurt monster looks as a whole one does");
		g.battle.units[foe].c.hp = 0;
		l = bui->layout(1024, 600, g.battle);
		t.asserteq(l.units[foe].w, 0, "a beaten monster has no place on the stage");
		b = draw9->new(1024, 600);
		bui->draw(b, l, g, 0);
		t.assert(!same(whole, draw9->bytes(b)), "a beaten monster is marked");
	}

	# What is on a hero is on their card.
	g = mkstate("arcwright", "ember-lance");
	l = bui->layout(1024, 600, g.battle);
	own := unitof(g, Battle->PARTY);
	b = draw9->new(1024, 600);
	bui->draw(b, l, g, 0);
	clear := draw9->bytes(b);
	rules->addeffect(g.battle.units[own].c, data->findeffect(cat, "warded"));
	b = draw9->new(1024, 600);
	bui->draw(b, l, g, 0);
	t.assert(!same(clear, draw9->bytes(b)), "a ward is shown on the hero's card");

	# A monster's name is shown only while it is selected: a tap on another
	# selects that one, and a tap on the one selected chooses it.
	# A weapon cannot be aimed over the front row's heads.
	g = mkfoes("warden", "cleave", "grout-rat" :: "glowmoth" :: nil);
	l = bui->layout(1024, 600, g.battle);
	bui->tap(l, g, l.commands[0].x+2, l.commands[0].y+2);
	front := unitnamed(g, "Grout rat");
	behind := unitnamed(g, "Glowmoth");
	t.asserteq(g.flow.target, front, "attack starts at the front row");
	blog := g.battle.log;
	bui->tap(l, g, l.units[behind].x+2, l.units[behind].y+2);
	t.assert(g.flow.target == front && g.battle.log == blog &&
		says(shown(l, g), "way"), "a tap on the back row says what is in the way");

	g = mkfoes("warden", "cleave", "grout-rat" :: "glowmoth" :: nil);
	g.battle.units[unitnamed(g, "Glowmoth")].back = 0;
	l = bui->layout(1024, 600, g.battle);
	rat := unitnamed(g, "Grout rat");
	moth := unitnamed(g, "Glowmoth");
	t.assert(rat >= 0 && moth >= 0, "two monsters to choose between");
	if(rat >= 0 && moth >= 0){
		scr := shown(l, g);
		t.assert(says(scr, "PARTY"), "the screen's words can be read");
		t.assert(!says(scr, "Grout rat") && !says(scr, "Glowmoth") &&
			!says(scr, "Grout ra"), "no monster is named before one is selected");
		bui->tap(l, g, l.commands[0].x+2, l.commands[0].y+2);
		first := g.flow.target;
		other := rat;
		if(first == rat)
			other = moth;
		scr = shown(l, g);
		t.assert(says(scr, g.battle.units[first].c.name) &&
			!says(scr, g.battle.units[other].c.name), "the selected monster alone is named");
		lg := g.battle.log;
		t.asserteq(bui->tap(l, g, l.units[other].x+2, l.units[other].y+2), 1,
			"another monster is tapped");
		t.assert(g.flow.target == other && g.battle.log == lg &&
			flow->modeof(g.flow) == Flow->TARGET, "the first tap only selects it");
		scr = shown(l, g);
		t.assert(says(scr, g.battle.units[other].c.name) &&
			!says(scr, g.battle.units[first].c.name), "the name follows the selection");
		bui->tap(l, g, l.units[other].x+2, l.units[other].y+2);
		t.assert(g.battle.log != lg, "the second tap chooses it");
	}

	# Magic list -> target spends the magic pool.
	g = mkstate("arcwright", "ember-lance");
	l = bui->layout(1024, 600, g.battle);
	bui->tap(l, g, l.commands[1].x+2, l.commands[1].y+2);
	t.asserteq(flow->modeof(g.flow), Flow->ABILITY, "magic list");
	b = draw9->new(1024, 600);
	bui->draw(b, l, g, 0);
	t.assert(len draw9->bytes(b) > 0, "ability overlay draws");
	last := l.overlayrows[len l.overlayrows - 1];
	t.assert(l.overlayrows[0].h >= 40, "a move's row is tall enough for a thumb");
	t.assert(last.y + last.h <= l.command.y - 22,
		"the moves end above the message and the commands");
	few := bui->choices(l, 6);
	t.assert(few[0].h >= 58, "six moves have room for their words at twice the size");
	for(fi := 1; fi < 6; fi++)
		t.assert(few[fi].y >= few[fi-1].y + few[fi-1].h, "the moves do not overlap");
	t.assert(few[5].y + few[5].h <= few[len few - 1].y, "the last move is above BACK");
	many := bui->choices(l, 7);
	t.assert(many[6].h > 0 && many[6].y + many[6].h <= last.y, "seven moves each have a row");
	room := len l.overlayrows - 1;
	most := bui->choices(l, room + 3);
	t.asserteq(len most, room + 4, "more moves than the panel has rows each have one");
	for(mi := 1; mi < room + 3; mi++)
		t.assert(most[mi].h >= 12 && most[mi].y >= most[mi-1].y + most[mi-1].h, "and they do not overlap");
	t.assert(most[room + 2].y + most[room + 2].h <= last.y && most[room + 3].y == last.y, "nor cover BACK");
	w2 := bui->wrap("one two three four", 9, 2);
	t.assert(len w2 == 2 && hd w2 == "one two" && hd tl w2 == "three..", "a long description ends in dots");
	t.assert(len bui->wrap("one two", 9, 2) == 1, "a short description is one line");
	bui->tap(l, g, few[5].x+2, few[5].y+2);
	t.asserteq(flow->modeof(g.flow), Flow->ABILITY, "a row with no move does nothing");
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

	# AoE ability kill resolves immediately from overlay and returns 2 (battle over).
	g = mkstate("arcwright", "cinder-burst");
	enemy = unitof(g, Battle->ENEMY);
	t.assert(enemy >= 0, "aoe enemy unit");
	if(enemy >= 0)
		g.battle.units[enemy].c.hp = 1;
	l = bui->layout(1024, 600, g.battle);
	t.asserteq(bui->tap(l, g, l.commands[1].x+2, l.commands[1].y+2), 1,
		"aoe magic list");
	t.asserteq(flow->modeof(g.flow), Flow->ABILITY, "aoe ability mode");
	rc := bui->tap(l, g, l.overlayrows[0].x+2, l.overlayrows[0].y+2);
	t.asserteq(flow->modeof(g.flow), Flow->OVER, "aoe kill ends battle");
	t.asserteq(rc, 2, "aoe kill tap returns 2");
	# Tapping again while already Flow->OVER must still return 2 (never trap).
	t.asserteq(bui->tap(l, g, l.commands[0].x+2, l.commands[0].y+2), 2,
		"tap while OVER returns 2");

	# Clicking BACK row in ability overlay cancels back to COMMAND.
	g = mkstate("arcwright", "ember-lance");
	l = bui->layout(1024, 600, g.battle);
	bui->tap(l, g, l.commands[1].x+2, l.commands[1].y+2);
	t.asserteq(flow->modeof(g.flow), Flow->ABILITY, "overlay open");
	backrow := l.overlayrows[len l.overlayrows - 1];
	t.asserteq(bui->tap(l, g, backrow.x+2, backrow.y+2), 1, "overlay back tap");
	t.asserteq(flow->modeof(g.flow), Flow->COMMAND, "overlay cancelled");

	# Clicking another bottom command directly from overlay switches cleanly.
	bui->tap(l, g, l.commands[1].x+2, l.commands[1].y+2);
	t.asserteq(flow->modeof(g.flow), Flow->ABILITY, "overlay reopen");
	t.asserteq(bui->tap(l, g, l.commands[0].x+2, l.commands[0].y+2), 1,
		"switch to attack from overlay");
	t.asserteq(flow->modeof(g.flow), Flow->TARGET, "switched to target mode");

	# The Mender's portrait shows in the battle party card, not
	# the blank default: her face reaches the draw stream.
	g = mkstate("mender", "mend");
	l = bui->layout(1024, 600, g.battle);
	b = draw9->new(1024, 600);
	bui->draw(b, l, g, 0);
	bb := draw9->bytes(b);
	t.assert(hascolor(bb, 16, 23, 39, 255), "the mender's face in battle");
	n0 := len bb;
	draw9->reset(b);
	bui->draw(b, l, g, 0);
	t.assert(len draw9->bytes(b) < n0 - 32*32*4, "a face is sent to the draw server once");

	# What is on a hero is an icon by the bars; the same icon, large, is in
	# the upper left box for the monster selected, and for none that is not.
	(gl, ink) := icons->glyph(ref Rules->Applied("poison", Rules->DOT, -1, 0, 2, 4));
	t.assert(len gl == 12 && len gl[0] == 12, "an icon is drawn");
	(wgl, wink) := icons->glyph(ref Rules->Applied("no-such", Rules->WARD, -1, 0, 2, 4));
	t.assert(wgl != nil && wink != ink, "one with no icon of its own has its kind's");
	pr := (ink >> 24) & 255;
	pg := (ink >> 16) & 255;
	pb := (ink >> 8) & 255;
	ill := g.battle.units[0].c;
	sick := g.battle.units[1].c;
	b = draw9->new(1024, 600);
	bui->draw(b, l, g, 0);
	t.assert(!hascolor(draw9->bytes(b), 255, pb, pg, pr), "no icon with nothing the matter");
	ill.effects = ref Rules->Applied("poison", Rules->DOT, -1, 0, 2, 4) :: nil;
	b = draw9->new(1024, 600);
	bui->draw(b, l, g, 0);
	t.assert(hascolor(draw9->bytes(b), 255, pb, pg, pr), "a poisoned hero has the icon");
	sick.effects = ill.effects;
	ill.effects = nil;
	b = draw9->new(1024, 600);
	bui->draw(b, l, g, 0);
	t.assert(!hascolor(draw9->bytes(b), 255, pb, pg, pr), "a monster's ills are not told until it is selected");
	bui->tap(l, g, l.commands[0].x + 2, l.commands[0].y + 2);
	b = draw9->new(1024, 600);
	bui->draw(b, l, g, 0);
	t.assert(hascolor(draw9->bytes(b), 255, pb, pg, pr), "and then they are, by the same icon");
	bui->tap(l, g, l.commands[0].x + 2, l.commands[0].y + 2);
	sick.effects = nil;

	# Four enemies share the stage: each name keeps to its own plate.
	(pn, ps) := bui->plate("Grout Rat", 120);
	t.assert(pn == "Grout Rat" && ps == 2, "a short name is written large");
	(pn, ps) = bui->plate("Corin the One-Eyed", 120);
	t.assert(pn == "Corin the One-Eyed" && ps == 1, "a long name is written small");
	(pn, ps) = bui->plate("Corin the One-Eyed", 60);
	t.assert(pn == "Corin the" && ps == 1, "a longer one loses its last words, got "+pn);
	(pn, ps) = bui->plate("Unbroken", 20);
	t.assert(len pn > 0 && draw9->textwidth(pn, ps) <= 20, "one long word is cut to fit");

	# A bar holds until the blow has landed, then what was lost drains.
	bui->quiet();
	(sh, pa) := bui->hpshown(0, 50, 1000);
	t.assert(sh == 50 && pa == 50, "a bar begins where its hero is");
	(sh, pa) = bui->hpshown(0, 30, 2000);
	t.assert(sh == 50 && pa == 50, "the bar waits for the blow");
	(sh, pa) = bui->hpshown(0, 30, 2600);
	t.assert(sh == 30 && pa > 30 && pa < 50, "what was lost shows pale, and falls");
	(sh, pa) = bui->hpshown(0, 10, 2600);
	t.assert(sh < 50 && sh > 30, "struck again, it goes on from where it had got to");
	(sh, pa) = bui->hpshown(0, 10, 9000);
	t.assert(sh == 10 && pa == 10, "and comes to rest");
	(sh, pa) = bui->hpshown(0, 40, 9000);
	(sh, pa) = bui->hpshown(0, 40, 9700);
	t.assert(sh > 10 && sh < 40 && pa == sh, "what is got back fills");
	(sh, pa) = bui->hpshown(20, 7, 9700);
	t.assert(sh == 7 && pa == 7, "any number of units");
	bui->quiet();
	(sh, pa) = bui->hpshown(0, 3, 9800);
	t.assert(sh == 3, "another fight begins afresh");
	bui->quiet();
	finish(t);
}

hascolor(b: array of byte, c0, c1, c2, c3: int): int
{
	for(i := 0; i + 4 <= len b; i++)
		if(int b[i] == c0 && int b[i+1] == c1 &&
			int b[i+2] == c2 && int b[i+3] == c3)
			return 1;
	return 0;
}

shown(l: ref BattleUI->Layout, g: ref Game->State): array of byte
{
	b := draw9->new(1024, 600);
	bui->draw(b, l, g, 0);
	return draw9->bytes(b);
}

says(b: array of byte, s: string): int
{
	# The stream carries two bytes a letter.
	w := array[2*len s] of { * => byte 0 };
	for(k := 0; k < len s; k++)
		w[2*k] = byte s[k];
	for(i := 0; i + len w <= len b; i++){
		for(j := 0; j < len w && b[i+j] == w[j]; j++)
			;
		if(j == len w)
			return 1;
	}
	return 0;
}

unitnamed(g: ref Game->State, name: string): int
{
	for(i := 0; i < len g.battle.units; i++)
		if(g.battle.units[i] != nil && g.battle.units[i].c.name == name)
			return i;
	return -1;
}

mkstate(class, ability: string): ref Game->State
{
	return mkfoes(class, ability, "grout-rat" :: nil);
}

mkfoes(class, ability: string, foes: list of string): ref Game->State
{
	c: ref Rules->Character;
	if(class == "mender")
		c = rules->newcharacter("Sella", class,
			Rules->Stats(14, 16, 28, 20, 18), ability);
	else if(class == "arcwright")
		c = rules->newcharacter("Ember", class,
			Rules->Stats(12, 16, 20, 16, 28), ability);
	else
		c = rules->newcharacter("Warden", class,
			Rules->Stats(26, 16, 20, 14, 14), ability);
	p := array[1] of ref Battle->Member;
	p[0] = ref Battle->Member(c, ability :: nil);
	e := array[len foes] of ref Data->Enemy;
	for(i := 0; foes != nil; foes = tl foes)
		e[i++] = data->findenemy(cat, hd foes);
	b := battle->newbag();
	battle->bagadd(b, "salve", 2);
	st := battle->start(p, e, cat, b, rng->new(big 7));
	f := flow->new(st);
	return ref Game->State(cat, nil, nil, nil, nil, st, f, nil, nil);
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

same(a, b: array of byte): int
{
	if(len a != len b)
		return 0;
	for(i := 0; i < len a; i++)
		if(a[i] != b[i])
			return 0;
	return 1;
}
