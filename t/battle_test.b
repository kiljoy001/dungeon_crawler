implement BattleTest;

include "sys.m";
	sys: Sys;

include "draw.m";

include "testing.m";
	testing: Testing;
	T: import testing;

include "battle.m";
	battle: Battle;
	Member: import battle;
	Action: import battle;
	Bag: import battle;
	State: import battle;
	Event: import battle;
	PARTY, ENEMY: import battle;
	ONGOING, VICTORY, DEFEAT, FLED: import battle;
	ATTACK, MAGIC, PSYCHO, ITEM, GUARD, FLEE: import battle;
	EVDAMAGE, EVMESSAGE, EVHIT, EVMISS, EVEFFECT, EVHEAL: import battle;

BattleTest: module {
	init: fn(ctxt: ref Draw->Context, args: list of string);
};

stderr: ref Sys->FD;
data: Data;
rules: Rules;
rng: Rng;
cat: ref Data->Catalog;

init(nil: ref Draw->Context, nil: list of string)
{
	sys = load Sys Sys->PATH;
	stderr = sys->fildes(2);
	testing = load Testing Testing->PATH;
	if(testing == nil){
		sys->fprint(stderr, "battle_test: cannot load %s: %r\n", Testing->PATH);
		raise "fail:load";
	}
	testing->init();
	battle = load Battle Battle->PATH;
	if(battle == nil){
		sys->fprint(stderr, "battle_test: cannot load %s: %r\n", Battle->PATH);
		raise "fail:load";
	}
	data = load Data Data->PATH;
	if(data == nil){
		sys->fprint(stderr, "battle_test: cannot load %s: %r\n", Data->PATH);
		raise "fail:load";
	}
	rules = load Rules Rules->PATH;
	if(rules == nil){
		sys->fprint(stderr, "battle_test: cannot load %s: %r\n", Rules->PATH);
		raise "fail:load";
	}
	rng = load Rng Rng->PATH;
	if(rng == nil){
		sys->fprint(stderr, "battle_test: cannot load %s: %r\n", Rng->PATH);
		raise "fail:load";
	}
	(catalog, err) := data->loaddir("/data");
	cat = catalog;
	if(err != nil){
		# err is declared in the tuple above; keep the message.
		t0 := testing->newT("battle");
		t0.assert(0, "load /data: "+err);
		finish(t0);
		return;
	}

	t := testing->newT("battle");

	# Turn order, units and starting state.
	(w, en) := onerat(5);
	st := battle->start(w, en, cat, bag(2), rng->new(big 5));
	t.assert(st != nil, "start returns state");
	t.asserteq(len st.units, 2, "two units");
	t.asserteq(st.round, 1, "round one");
	t.asserteq(st.result, ONGOING, "battle ongoing");
	t.asserteq(battle->side(st, 0), PARTY, "unit 0 party");
	t.asserteq(battle->side(st, 1), ENEMY, "unit 1 enemy");
	t.asserteq(len st.order, 2, "order has two units");
	t.asserteq(battle->current(st), 0, "party acts first");

	# The odds: the party's part of the strength in the fight, in a hundred.
	even := battle->odds(st);
	t.assert(even > 0 && even < 100, "a fight has odds");
	{
		c := st.units[0].c;
		was := c.hp;
		c.hp = was / 4 + 1;
		t.assert(battle->odds(st) < even, "a hurt hero's are worse");
		c.hp = was;
		foe := st.units[1].c;
		fwas := foe.hp;
		foe.hp = 1;
		t.assert(battle->odds(st) > even, "and a hurt foe's better");
		foe.hp = 0;
		t.asserteq(battle->odds(st), 100, "with no foe left it is won");
		foe.hp = fwas;
		c.hp = 0;
		t.asserteq(battle->odds(st), 0, "and with no hero, lost");
		c.hp = was;
		t.asserteq(battle->odds(st), even, "asking changes nothing");
		(p1, e1) := onerat(5);
		rat1 := e1[0];
		gang := battle->start(p1, array[] of { rat1, rat1, rat1 }, cat, bag(0), rng->new(big 5));
		t.assert(battle->odds(gang) < even, "three foes are worse than one");
	}
	t.asserteq(battle->odds(nil), 50, "no fight is an even one");

	# One foe's move hurts one hero, unless the move is one that reaches
	# them all.  Every kind of foe takes twenty turns against four.
	{
		wrong := "";
		many := 0;
		for(el := cat.enemies; el != nil; el = tl el){
			hw := array[4] of ref Battle->Member;
			for(hi := 0; hi < 4; hi++)
				hw[hi] = ref Battle->Member(rules->newcharacter("H" + string hi,
					"warden", Rules->Stats(20, 1, 20, 1, 14), "cleave"), nil);
			ms := battle->start(hw, array[1] of {battle->grown(hd el, 1, 1)},
				cat, bag(0), rng->new(big 77));
			for(n := 0; n < 20; n++){
				was := array[4] of int;
				for(hi = 0; hi < 4; hi++)
					was[hi] = hw[hi].c.hp = 500;
				while(battle->side(ms, battle->current(ms)) == PARTY)
					battle->act(ms, ref Battle->Action(Battle->GUARD, "", "",
						battle->current(ms)));
				for(hi = 0; hi < 4; hi++)
					was[hi] = hw[hi].c.hp;
				all := 0;
				for(evs := battle->enemyact(ms); evs != nil; evs = tl evs)
					for(al := cat.abilities; al != nil; al = tl al)
						if((hd al).name == (hd evs).text &&
							(hd al).target == "all-enemies")
							all = 1;
				hurt := 0;
				for(hi = 0; hi < 4; hi++)
					if(hw[hi].c.hp < was[hi])
						hurt++;
				if(hurt > 1 && all)
					many++;
				if(hurt > 1 && !all)
					wrong = (hd el).id;
			}
		}
		t.assertseq(wrong, "", "a foe's single blow hurts one hero");
		t.assert(many > 0, "a move that reaches them all does");
	}

	# A bleeding foe loses a share of its health at the start of each of its
	# next three turns, and the loss is named.
	{
		(bw, be) := onerat(5);
		fat := ref *be[0];
		fat.hfixed = 200;
		bs := battle->start(bw, array[1] of {fat}, cat, bag(2), rng->new(big 5));
		rules->addeffect(bs.units[1].c, data->findeffect(cat, "bleed"));
		lost := "";
		for(n := 0; n < 4; n++){
			while(battle->current(bs) == 0)
				battle->act(bs, ref Battle->Action(Battle->GUARD, "", "", 0));
			bs.units[0].c.hp = 500;
			for(evs := battle->enemyact(bs); evs != nil; evs = tl evs)
				if((hd evs).kind == Battle->EVDAMAGE && (hd evs).target == 1)
					lost += (hd evs).text + string (hd evs).amount + " ";
		}
		t.assertseq(lost, "Bleeding10 Bleeding10 Bleeding10 ", "a wound costs a foe health for three turns");
		t.asserteq(bs.units[1].c.hp, 170, "and it is gone from its health");
	}

	# The might every foe is given is not speed: grown to a hero's level, a
	# rat still acts after a wayfarer in every round.
	{
		wc := rules->newcharacter("Wen", "wayfarer",
			Rules->Stats(18, 26, 18, 20, 12), "slipstep");
		gw := array[1] of {ref Battle->Member(wc, "slipstep" :: nil)};
		rat := battle->grown(data->findenemy(cat, "grout-rat"), 1, 1);
		gs := battle->start(gw, array[1] of {rat}, cat, bag(2), rng->new(big 5));
		slow := gs.order[0] != 0;
		battle->act(gs, ref Battle->Action(Battle->GUARD, "", "", 0));
		battle->enemyact(gs);
		t.assert(!slow && gs.round == 2 && battle->current(gs) == 0,
			"a foe's might does not make it quick");
	}

	# The first move is the party's, though a foe is quicker, unless it is
	# more than half again as quick; the second round goes by speed.
	{
		(fw, fe) := onerat(5);
		hs := rules->speed(fw[0].c.stats);
		quick := ref *fe[0];
		quick.stats.charisma = 1;
		quick.stats.agility = (hs*13/10)/5;
		quick.hfixed = 900;
		fs := battle->start(fw, array[1] of {quick}, cat, bag(2), rng->new(big 5));
		t.assert(rules->speed(quick.stats) > hs && battle->current(fs) == 0,
			"a quicker foe does not take the first move");
		battle->act(fs, ref Battle->Action(Battle->GUARD, "", "", 0));
		battle->enemyact(fs);
		t.assert(fs.round == 2 && battle->current(fs) == 1,
			"and is first by its speed from the second round");
		quick.stats.agility = (hs*17/10)/5;
		fs = battle->start(fw, array[1] of {quick}, cat, bag(2), rng->new(big 5));
		t.asserteq(battle->current(fs), 1, "one far quicker does");
	}

	# A three-member party against two enemies.
	(p3, e2) := threeparty(8);
	sb := battle->start(p3, e2, cat, bag(2), rng->new(big 8));
	t.asserteq(len sb.units, 5, "three party and two enemies");
	t.asserteq(len sb.order, 5, "five in the order");
	loopbattle(sb, 120);
	t.assert(battle->result(sb) != ONGOING, "party battle resolves");

	# Attack, on a rat that will outlive it.
	st.units[1].c.hp = 60;
	hp0 := st.units[1].c.hp;
	a := ref Action(ATTACK, "", "", 1);
	ev := battle->act(st, a);
	t.assert(ev != nil, "attack returned events");
	t.assert(haskind(ev, EVDAMAGE) || haskind(ev, EVMISS), "attack hit or missed");
	if(haskind(ev, EVHIT))
		t.assert(st.units[1].c.hp < hp0, "attack reduced enemy hp");
	t.asserteq(st.units[1].c.hp, 39, "golden first attack hp");
	t.asserteq(battle->current(st) >= 0 || st.result != ONGOING, 1, "turn advanced");

	# Each floor breeds monsters of a range of levels.
	floors := array[] of { (0, 1, 2), (1, 1, 2), (2, 2, 4), (5, 8, 10), (90, 100, 100) };
	for(fi := 0; fi < len floors; fi++){
		(fd, wlo, whi) := floors[fi];
		(lo, hi) := battle->foelevels(fd);
		t.assert(lo == wlo && hi == whi, "each floor has its range of monster levels");
	}
	raw := data->findenemy(cat, "grout-rat");
	one := battle->grown(raw, 1, 4);
	big50 := battle->grown(raw, 50, 4);
	t.assert(big50.stats.physical > one.stats.physical && big50.hmin > one.hmin*4 &&
		big50.xp > one.xp*20 && raw.hmin == 18, "a grown monster is stronger and pays more");
	t.assert(battle->grown(raw, 1, 1).hmin > one.hmin*2, "a lone monster is hardier than one of a pack");

	# Skills go on for as long as a hero does: each calling learns on two
	# stats, to the end of both, and a stronger form takes its first's place.
	paths := array[] of {
		("Warden", "physical", "willpower"), ("Wayfarer", "agility", "charisma"),
		("Arcwright", "intelligence", "willpower"), ("Cantor", "charisma", "willpower"),
		("Mender", "willpower", "intelligence")};
	for(pi := 0; pi < len paths; pi++){
		(who, first, second) := paths[pi];
		for(sj := 0; sj < 2; sj++){
			sn := first;
			end := 95;
			if(sj == 1){
				sn = second;
				end = 85;
			}
			c := rules->newcharacter(who, who, Rules->Stats(10, 10, 10, 10, 10), "");
			ix := rules->statindex(sn);
			last := 36;
			gap := 0;
			for(;;){
				(nm, at) := rules->nextskill(cat.abilities, c, ix);
				if(nm == "")
					break;
				if(at - last > gap)
					gap = at - last;
				last = at;
				case sn {
				"physical" =>	c.stats.physical = at;
				"agility" =>	c.stats.agility = at;
				"willpower" =>	c.stats.willpower = at;
				"charisma" =>	c.stats.charisma = at;
				"intelligence" => c.stats.intelligence = at;
				}
			}
			t.assert(last >= end, who + " learns to the end of " + sn);
			t.assert(gap <= 28, who + " is never long without a new skill of " + sn);
		}
	}
	sm := rules->newcharacter("Sm", "Warden", Rules->Stats(44, 10, 32, 10, 10), "cleave");
	cl := data->findability(cat, "cleave");
	t.asserteq(rules->outgrown(cat.abilities, sm, cl), 0, "a skill stays while its next form is out of reach");
	sm.stats.physical = 45;
	t.asserteq(rules->outgrown(cat.abilities, sm, cl), 1, "and gives its place when it is learned");
	t.assertseq(rules->firstform(cat.abilities, data->findability(cat, "world-cleave")).id, "cleave", "a form knows its first");
	t.assert(battle->bothpools(cat, data->findability(cat, "soulfire-end")) &&
		!battle->bothpools(cat, cl), "every soulfire is fed from both pools");
	hl := data->findability(cat, "lay-hands");
	pol := data->findability(cat, "poultice");
	t.assert(hl.owner == "Warden" && pol.owner == "Wayfarer" && hl.target == "ally" &&
		pol.target == "ally" && hl.scope == "both" && pol.scope == "both", "warden and wayfarer can mend a friend, in a fight or out");
	# One swing for the front row: the back row is not touched by it.
	{
		sp := array[1] of ref Member;
		sp[0] = ref Member(rules->newcharacter("Sw", "Warden", Rules->Stats(90, 90, 60, 10, 10), "cleave"), nil);
		se := array[] of {data->findenemy(cat, "grout-rat"), data->findenemy(cat, "grout-rat"), data->findenemy(cat, "glowmoth")};
		ss := battle->start(sp, se, cat, bag(0), rng->new(big 7));
		t.assert(battle->valid(ss, ref Action(ATTACK, "wide-swing", "", 0)) == nil, "a swing needs no one target");
		front := 0;
		rear := 0;
		for(sl := battle->act(ss, ref Action(ATTACK, "wide-swing", "", 0)); sl != nil; sl = tl sl){
			se1 := hd sl;
			if(se1.kind == EVDAMAGE || se1.kind == EVMISS){
				if(se1.target == 3)
					rear++;
				else if(se1.target == 1 || se1.target == 2)
					front++;
			}
		}
		t.assert(front == 2 && rear == 0, "a wide swing meets the front row and not the back");
		weak := ref *ss;
		weak.units[0].c.stats.physical = 20;
		t.assert(battle->valid(weak, ref Action(ATTACK, "wide-swing", "", 0)) != nil, "a skill not learned cannot be used");
	}

	# Two rows: steel must clear the front one, spells need not.
	(p3, e2) = threeparty(8);
	st = battle->start(p3, e2, cat, bag(2), rng->new(big 8));
	t.assert(battle->covered(st, 3) == 0 && battle->covered(st, 4) == 1,
		"the glowmoth stands behind the rat");
	t.asserteq(battle->reaches(st, 0, "", 3), 1, "a blade reaches the front row");
	t.asserteq(battle->reaches(st, 0, "", 4), 0, "a blade does not reach the back row");
	t.asserteq(battle->reaches(st, 0, "cleave", 4), 0, "nor does a weapon art");
	t.asserteq(battle->reaches(st, 1, "ember-lance", 4), 1, "a spell reaches every row");
	t.asserteq(battle->reaches(st, 2, "dread-note", 4), 1, "a mind art reaches every row");
	t.asserteq(battle->reaches(st, 4, "", 0), 1, "the back row strikes the party");
	st.units[0].c.weapon = bowid();
	t.asserteq(battle->reaches(st, 0, "", 4), 1, "an arrow reaches the back row");
	for(wl := "healer-staff" :: "spark-wand" :: "clouded-orb" :: "clay-beads" :: "knell-bell" :: "reed-staff" :: "hook-wood" :: nil; wl != nil; wl = tl wl){
		st.units[0].c.weapon = hd wl;
		t.asserteq(battle->reaches(st, 0, "", 4), 1, "what is cast from reaches the back row");
		t.asserteq(battle->reaches(st, 0, "cleave", 4), 1, "and so does a skill done with it");
	}
	for(wl = "iron-sword" :: "boar-spear" :: "cracked-mace" :: "clay-censer" :: "field-scalpel" :: nil; wl != nil; wl = tl wl){
		st.units[0].c.weapon = hd wl;
		t.asserteq(battle->reaches(st, 0, "", 4), 0, "what is struck with does not");
		t.asserteq(battle->reaches(st, 0, "cleave", 4), 0, "nor does a skill done with it");
	}
	st.units[0].c.weapon = "";
	for(tn := 0; tn < len st.order; tn++)
		if(st.order[tn] == 0)
			st.turn = tn;
	t.asserteq(battle->current(st), 0, "the warden's turn");
	t.assertseq(battle->valid(st, ref Action(ATTACK, "", "", 4)),
		"the front row is in the way", "the blow at the back row is refused");
	st.units[3].c.hp = 0;
	t.asserteq(battle->reaches(st, 0, "", 4), 1, "with the front row down the back row is open");
	four := array[4] of { * => data->findenemy(cat, "grout-rat") };
	st = battle->start(p3, four, cat, bag(2), rng->new(big 8));
	t.assert(!battle->covered(st, 3) && !battle->covered(st, 4) &&
		battle->covered(st, 5) && battle->covered(st, 6), "four of a kind stand two and two");
	moths := array[2] of { * => data->findenemy(cat, "glowmoth") };
	st = battle->start(p3, moths, cat, bag(2), rng->new(big 8));
	t.assert(!battle->covered(st, 3) && !battle->covered(st, 4),
		"with no one in front, no one is behind");

	# A second fight for magic; the Arcwright acts first.
	(em, en2) := oneember(5);
	st = battle->start(em, en2, cat, bag(2), rng->new(big 5));
	t.asserteq(battle->current(st), 0, "ember acts first");
	mp0 := st.units[0].c.magic;
	a = ref Action(MAGIC, "ember-lance", "", 1);
	ev = battle->act(st, a);
	t.assert(ev != nil, "magic events");
	t.assert(st.units[0].c.magic < mp0, "magic cost paid");
	t.assert(haskind(ev, EVDAMAGE) || haskind(ev, EVMISS), "magic resolved");

	# Advance to the party's next turn, then try a spell without mana.
	while(battle->current(st) >= 0 &&
		battle->side(st, battle->current(st)) != PARTY)
		battle->enemyact(st);
	before := battle->current(st);
	st.units[0].c.magic = 0;
	a = ref Action(MAGIC, "ember-lance", "", 1);
	t.assert(battle->valid(st, a) != nil, "insufficient magic invalid");
	ev = battle->act(st, a);
	t.assert(ev != nil && (hd ev).kind == EVMESSAGE, "insufficient magic message");
	t.asserteq(battle->current(st), before, "invalid action keeps turn");

	# An ally buff applies its effect through the ally target path.
	(em2, en2b) := oneember(6);
	st = battle->start(em2, en2b, cat, bag(1), rng->new(big 6));
	t.asserteq(battle->current(st), 0, "ember acts first for ward");
	a = ref Action(MAGIC, "ash-ward", "", 0);
	t.assert(battle->valid(st, a) == nil, "ash ward valid");
	ev = battle->act(st, a);
	# A friend does not resist it.
	took := 0;
	for(ws := 1; ws <= 200; ws++){
		(wm, we) := oneember(ws);
		wst := battle->start(wm, we, cat, bag(1), rng->new(big ws));
		battle->act(wst, ref Action(MAGIC, "ash-ward", "", 0));
		if(rules->haseffect(wst.units[0].c, "warded")){
			took++;
			if(rules->ward(wst.units[0].c) != 35)
				t.fatal("ash ward magnitude");
		}
	}
	t.asserteq(took, 200, "a ward always takes on a friend");

	# It is there for three turns after the one it was cast in.
	(wm, we) := oneember(3);
	wst := battle->start(wm, we, cat, bag(1), rng->new(big 3));
	wst.units[0].c.stats.willpower = 90;
	wst.units[0].c.hp = rules->charmaxhp(wst.units[0].c);
	wst.units[1].c.hp = 9999;
	battle->act(wst, ref Action(MAGIC, "ash-ward", "", 0));
	held := 0;
	for(ws = 0; ws < 40 && rules->ward(wst.units[0].c) > 0; ws++){
		if(battle->current(wst) == 0){
			held++;
			battle->act(wst, ref Action(Battle->GUARD, "", "", 0));
		}else
			battle->enemyact(wst);
	}
	t.asserteq(held, 3, "a ward on oneself holds three turns after");

	# And a blow under it takes a third less.
	bitten := data->findability(cat, "bite");
	we0(wst).stats.physical = 140;
	unwarded := rules->attackdamage(we0(wst), wst.units[0].c, bitten, nil);
	rules->addeffect(wst.units[0].c, data->findeffect(cat, "warded"));
	t.asserteq(rules->attackdamage(we0(wst), wst.units[0].c, bitten, nil), unwarded * 65 / 100,
		"a ward takes a third off a blow");

	# Agility dodges a foe's blows, whatever might its level lends it.
	foe := battle->grown(data->findenemy(cat, "grout-rat"), 20, 1);
	(dm, nil) := oneember(3);
	dst := battle->start(dm, array[] of { foe }, cat, bag(1), rng->new(big 3));
	kind := foe.stats.agility - 28;
	dst.units[0].c.stats.agility = kind + 10;
	near := battle->hitchance(dst, 1, 0, bitten);
	t.asserteq(near, bitten.accuracy - 10, "a point more agility than its kind has is a point of dodge");
	dst.units[0].c.stats.agility = kind + 25;
	t.asserteq(battle->hitchance(dst, 1, 0, bitten), near - 15, "a point of agility is a point of dodge");
	dst.units[0].c.stats.agility = 150;
	t.asserteq(battle->hitchance(dst, 1, 0, bitten), 40, "dodge stops at sixty in a hundred");
	lance := data->findability(cat, "ember-lance");
	t.asserteq(battle->hitchance(dst, 1, 0, lance),
		rules->attackaccuracy(dst.units[1].c, dst.units[0].c, lance), "agility does not dodge magic");
	t.asserteq(battle->hitchance(dst, 0, 1, bitten),
		rules->attackaccuracy(dst.units[0].c, dst.units[1].c, bitten), "nor does a foe dodge by the heroes' rule");

	# A strike of the body is paid for with psycho, and a fighter's plain blow
	# gives a little back.  A foe's paid move hurts the resolute less.
	{
		(fw, fe) := threeparty(4);
		fs := battle->start(fw, fe, cat, bag(1), rng->new(big 4));
		while(battle->current(fs) >= 0 && fs.units[battle->current(fs)].side != Battle->PARTY)
			battle->enemyact(fs);
		me := battle->current(fs);
		foe := -1;
		for(fi := 0; fi < len fs.units; fi++)
			if(foe < 0 && fs.units[fi].side == Battle->ENEMY)
				foe = fi;
		c := fs.units[me].c;
		c.calling = "Warden";
		c.stats = Rules->Stats(60, 60, 40, 40, 20);
		c.psycho = 1;
		strike := ref Battle->Action(Battle->ATTACK, "cleave", "", foe);
		t.assertseq(battle->valid(fs, strike), "not enough psycho", "a strike of the body needs psycho");
		c.psycho = 50;
		fs.units[foe].c.hp = 9999;
		t.assertseq(battle->valid(fs, strike), nil, "a strike there is psycho for");
		battle->act(fs, strike);
		t.asserteq(c.psycho, 50 - data->findability(cat, "cleave").cost, "and it costs it");
		back := 0;
		for(n := 0; n < 200 && back == 0; n++){
			at := battle->current(fs);
			for(fi = 0; fi < len fs.units; fi++)
				fs.units[fi].c.hp = 9999;
			if(at != me){
				if(fs.units[at].side == Battle->PARTY)
					battle->act(fs, ref Battle->Action(Battle->GUARD, "", "", at));
				else
					battle->enemyact(fs);
				continue;
			}
			was := c.psycho;
			for(evs := battle->act(fs, ref Battle->Action(Battle->ATTACK, "", "", foe)); evs != nil; evs = tl evs)
				if((hd evs).kind == Battle->EVDAMAGE && (hd evs).actor == me)
					back = c.psycho - was;
		}
		t.asserteq(back, rules->charmaxpsycho(c) * 6 / 100, "a plain blow gives a fighter psycho back");
	}
	{
		took := array[2] of int;
		for(k := 0; k < 2; k++){
			took[k] = 0;
			(rw, re) := onerat(5);
			biter := ref *re[0];
			biter.hfixed = 9999;
			biter.abilities = "rend" :: nil;
			rs := battle->start(rw, array[1] of {biter}, cat, bag(1), rng->new(big 5));
			rc := rs.units[0].c;
			for(n := 0; n < 400; n++){
				rc.stats = Rules->Stats(20, 20, 20, 0 + k * 90, 20);
				rs.units[1].c.psycho = 50;
				rs.units[1].c.stats.physical = 100;
				rc.hp = 9999;
				rules->cleareffects(rc);
				if(battle->current(rs) == 0)
					battle->act(rs, ref Battle->Action(Battle->GUARD, "", "", 0));
				else
					for(evs := battle->enemyact(rs); evs != nil; evs = tl evs)
						if((hd evs).kind == Battle->EVDAMAGE && (hd evs).target == 0 && (hd evs).text == "Rend")
							took[k] += (hd evs).amount;
			}
		}
		t.assert(took[0] > 0 && took[1] * 10 < took[0] * 9, "resolve takes from what a foe pays for");
	}

	# Psycho.
	(bl, en3) := onebell(5);
	st = battle->start(bl, en3, cat, bag(2), rng->new(big 5));
	pp0 := st.units[0].c.psycho;
	a = ref Action(PSYCHO, "dread-note", "", 1);
	ev = battle->act(st, a);
	t.assert(ev != nil, "psycho events");
	t.assert(st.units[0].c.psycho < pp0, "psycho cost paid");

	# Cantor as mesmer: the siphon drains life into the
	# singer, backlash punishes the hexed for acting, and
	# enervation saps the target's presence.
	mm := array[1] of ref Member;
	mm[0] = ref Member(rules->newcharacter("Bell", "Cantor",
		Rules->Stats(14, 18, 20, 28, 14), "dread-note"),
		"dread-note" :: "hollow-chime" :: "requiem" ::
		"sanctuary-bell" :: nil);
	ee := array[1] of ref Data->Enemy;
	ee[0] = data->findenemy(cat, "grout-rat");
	st = battle->start(mm, ee, cat, bag(0), rng->new(big 21));
	st.units[0].c.hp = 5;
	ehp := st.units[1].c.hp;
	a = ref Action(PSYCHO, "hollow-chime", "", 1);
	t.assert(battle->valid(st, a) == nil, "siphon valid");
	ev = battle->act(st, a);
	t.assert(st.units[1].c.hp < ehp, "siphon damages the target");
	t.assert(st.units[0].c.hp > 5, "siphon feeds the singer");

	st = battle->start(mm, ee, cat, bag(0), rng->new(big 22));
	a = ref Action(PSYCHO, "requiem", "", 1);
	t.assert(battle->valid(st, a) == nil, "backlash valid");
	ev = battle->act(st, a);
	t.asserteq(rules->haseffect(st.units[1].c, "backlash"), 1,
		"backlash hex applied");
	ehp = st.units[1].c.hp;
	ev = battle->enemyact(st);
	t.assert(st.units[1].c.hp < ehp, "backlash punishes acting");

	# The share it takes goes by the levels of the two.
	{
		lvs := array[] of {(10, 10, 1000), (10, 30, 1200), (30, 10, 1000)};
		says := array[] of {"backlash takes a tenth at equal levels",
			"and more from a foe of a higher level",
			"and no less from one of a lower"};
		for(k := 0; k < len lvs; k++){
			(hl, fl, share) := lvs[k];
			mm[0].c.level = hl;
			lost := -1;
			for(n := 0; n < 40 && lost < 0; n++){
				mm[0].c.psycho = 50;
				mm[0].c.effects = nil;
				ls := battle->start(mm, array[1] of {battle->grown(ee[0], fl, 1)},
					cat, bag(0), rng->new(big (500 + n)));
				t.asserteq(ls.units[1].c.level, fl, "a monster has the level it was grown to");
				ls.units[0].c.hp = 9999;	# to outlast it
				while(battle->current(ls) != 0)
					battle->enemyact(ls);
				battle->act(ls, ref Action(PSYCHO, "requiem", "", 1));
				if(!rules->haseffect(ls.units[1].c, "backlash"))
					continue;
				for(l := battle->enemyact(ls); l != nil; l = tl l)
					if((hd l).text == "backlash")
						lost = (hd l).amount;
				t.asserteq(lost, ls.units[1].maxhp * share / 10000, says[k]);
			}
			t.assert(lost > 0, "the hex took hold");
		}
		mm[0].c.level = 1;
		mm[0].c.hp = rules->charmaxhp(mm[0].c);
		mm[0].c.effects = nil;
	}

	# It falls on the row of the foe chosen and on no other, and never on
	# the fallen.  A foe may shake it off, so many are sung.
	{
		er := array[4] of { * => ee[0] };
		hexed := array[5] of { * => 0 };
		for(n := 0; n < 30; n++){
			rs := battle->start(mm, er, cat, bag(0), rng->new(big (100 + n)));
			rs.units[0].c.psycho = 50;
			for(i := 1; i < 5; i++)
				rs.units[i].back = i > 3;
			rs.units[3].c.hp = 0;
			while(battle->current(rs) != 0)
				battle->enemyact(rs);
			battle->act(rs, ref Action(PSYCHO, "requiem", "", 1));
			for(i = 1; i < 5; i++)
				hexed[i] += rules->haseffect(rs.units[i].c, "backlash");
		}
		t.assert(hexed[1] > 10 && hexed[2] > 10, "backlash falls on the whole row");
		t.asserteq(hexed[4], 0, "and not on the row behind");
		t.asserteq(hexed[3], 0, "nor on the fallen");
	}

	st = battle->start(mm, ee, cat, bag(0), rng->new(big 23));
	kinds := array[] of {"physical", "magic", "psycho"};
	sure := array[len kinds] of int;
	for(k := 0; k < len kinds; k++)
		sure[k] = battle->hitchance(st, 1, 0, ref Rules->Ability("", "", kinds[k], "agility", "one", "", "", 0, 0, 0, 90, nil, "", "both", "", ""));
	a = ref Action(PSYCHO, "sanctuary-bell", "", 1);
	t.assert(battle->valid(st, a) == nil, "enervation valid");
	ev = battle->act(st, a);
	t.asserteq(rules->haseffect(st.units[1].c, "enervate"), 1,
		"enervation applied");
	for(k = 0; k < len kinds; k++)
		t.asserteq(battle->hitchance(st, 1, 0, ref Rules->Ability("", "", kinds[k], "agility", "one", "", "", 0, 0, 0, 90, nil, "", "both", "", "")),
			sure[k] - 30, "enervated, a foe misses more with what is " + kinds[k]);

	# Weapon families carry status chances: blades bleed,
	# blunt stuns, axes maim (hp cap), fire burns.
	(fid, fch) := battle->weaponstatus(data->finditem(cat, "iron-sword"));
	t.assertseq(fid, "bleed", "blade bleeds");
	(fid, fch) = battle->weaponstatus(data->finditem(cat, "war-maul"));
	t.assertseq(fid, "dazed", "blunt stuns");
	(fid, fch) = battle->weaponstatus(data->finditem(cat, "war-axe"));
	t.assertseq(fid, "maimed", "axe maims");
	(fid, fch) = battle->weaponstatus(data->finditem(cat, "ember-staff"));
	t.assertseq(fid, "sear", "fire burns");
	t.assert(fch > 0 && fch < 50, "status is a chance, not a promise");
	(fid, fch) = battle->weaponstatus(data->finditem(cat, "vault-spear"));
	t.assertseq(fid, "", "spear carries no status");

	# A maim lowers the health cap while it lasts.
	mc := rules->newcharacter("Maim", "Warden",
		Rules->Stats(20, 14, 24, 10, 10), "cleave");
	full := rules->charmaxhp(mc);
	rules->addeffect(mc, data->findeffect(cat, "maimed"));
	t.assert(rules->charmaxhp(mc) < full, "maim cuts the hp cap");

	# And a blade really can open a bleed in a fight.
	bled := 0;
	for(s2 := 0; s2 < 12 && !bled; s2++){
		(w8, en8) := oneringer(300 + s2);
		st = battle->start(w8, en8, cat, bag(0), rng->new(big (300 + s2)));
		st.units[0].c.weapon = "iron-sword";
		st.units[1].c.hp = 200;
		battle->act(st, ref Action(ATTACK, "", "", 1));
		if(rules->haseffect(st.units[1].c, "bleed"))
			bled = 1;
	}
	t.asserteq(bled, 1, "blade opens a bleed");

	# Item use heals and consumes a stack.
	(w4, en4) := onerat(7);
	st = battle->start(w4, en4, cat, bag(2), rng->new(big 7));
	st.units[0].c.hp = 10;
	a = ref Action(ITEM, "", "salve", 0);
	t.assert(battle->valid(st, a) == nil, "salve valid");
	ev = battle->act(st, a);
	t.assert(st.units[0].c.hp > 10, "salve healed");
	t.asserteq(battle->bagcount(st.bag, "salve"), 1, "salve consumed");

	# Guard sets the flag and restores some pools.
	(w5, en5) := onerat(9);
	st = battle->start(w5, en5, cat, bag(2), rng->new(big 9));
	st.units[0].c.magic = 0;
	st.units[0].c.psycho = 0;
	a = ref Action(GUARD, "", "", 0);
	ev = battle->act(st, a);
	t.asserteq(st.units[0].c.guarding, 1, "guard flag set");
	t.assert(st.units[0].c.magic > 0, "guard restores magic");
	t.assert(st.units[0].c.psycho > 0, "guard restores psycho");

	# A skip effect consumes the turn without performing the action.
	(w6a, en6a) := onerat(10);
	st = battle->start(w6a, en6a, cat, bag(1), rng->new(big 10));
	stun := ref Rules->Effect("stun", "Stun", Rules->SKIP, "", 0, 0, 1, 100,
		"Loses the next turn.");
	rules->addeffect(st.units[0].c, stun);
	ev = battle->act(st, ref Action(GUARD, "", "", 0));
	t.asserteq(st.units[0].c.guarding, 0, "skip consumes the action");
	t.assert(haskind(ev, EVMESSAGE), "skip produces a message");

	# Bosses cannot be fled.
	(w6, boss) := oneboss(3);
	st = battle->start(w6, boss, cat, bag(2), rng->new(big 3));
	a = ref Action(FLEE, "", "", 0);
	ev = battle->act(st, a);
	t.asserteq(st.result, ONGOING, "boss blocks flee");

	# A fast party can flee a normal encounter for some seed.
	fled := 0;
	for(seed := 1; seed < 40; seed++){
		(fw, fe) := onefast(6);
		fs := battle->start(fw, fe, cat, bag(1), rng->new(big seed));
		a = ref Action(FLEE, "", "", 0);
		ev = battle->act(fs, a);
		if(fs.result == FLED){
			fled = 1;
			break;
		}
	}
	t.asserteq(fled, 1, "flee succeeds for a fast party");

	# Victory, XP, gold and loot.
	(vw, ve) := onerat(11);
	vs := battle->start(vw, ve, cat, bag(1), rng->new(big 11));
	loopbattle(vs, 40);
	t.asserteq(vs.result, VICTORY, "battle victory");
	t.assert(vs.gold > 0, "victory gold");
	t.assert(vs.units[0].c.xp > 0, "victory xp");
	t.assert(len vs.log > 0, "victory log");

	# Every enemy carries a set of attacks, not one strike:
	# at least two abilities each, all of them real.
	for(el := cat.enemies; el != nil; el = tl el){
		e := hd el;
		n := 0;
		for(al := e.abilities; al != nil; al = tl al){
			n++;
			t.assert(data->findability(cat, hd al) != nil,
				"enemy ability exists: "+hd al);
		}
		t.assert(n >= 2, "enemy has a set of attacks: "+e.id);
	}

	# In a real fight the briar-hound uses more than one of
	# them, and its rend leaves the target bleeding.
	{
		names: list of string;
		bled := 0;
		for(s := 1; s <= 30; s++){
			(hw, he) := onehound(s);
			hs := battle->start(hw, he, cat, bag(0), rng->new(big s));
			if(hs == nil)
				continue;
			hs.units[0].c.hp = 600;
			hs.units[1].c.hp = 600;
			for(i := 0; i < 40 && battle->result(hs) == ONGOING; i++){
				cur := battle->current(hs);
				if(cur < 0)
					break;
				if(battle->side(hs, cur) == PARTY){
					battle->act(hs, ref Action(GUARD, "", "", cur));
				}else{
					ev := battle->enemyact(hs);
					for(evl := ev; evl != nil; evl = tl evl){
						ee := hd evl;
						if(ee.kind == EVDAMAGE ||
							ee.kind == EVMISS)
							names = addname(names, ee.text);
						if(ee.kind == EVEFFECT &&
							ee.text == "bleed")
							bled = 1;
					}
				}
			}
		}
		t.assert(countnames(names) >= 2,
			"hound uses a set of attacks, not one strike");
		t.assert(hasname(names, "Rend") || hasname(names, "Maul"),
			"hound uses a heavy or rending attack");
		t.assert(bled, "hound rend leaves the target bleeding");
	}

	# The Wayfarer fights with two blades: one basic attack
	# is two strikes, and critical hits are announced.
	{
		(wp, we) := oneway(31);
		ws := battle->start(wp, we, cat, bag(0), rng->new(big 31));
		ws.units[1].c.hp = 600;
		t.asserteq(battle->current(ws), 0, "wayfarer acts first");
		ev := battle->act(ws, ref Action(ATTACK, "", "", 1));
		strikes := 0;
		for(el := ev; el != nil; el = tl el){
			k := (hd el).kind;
			if(k == EVDAMAGE || k == EVMISS)
				strikes++;
		}
		t.asserteq(strikes, 2, "wayfarer basic attack strikes twice");

		(vp, ve) := onerat(37);
		vs2 := battle->start(vp, ve, cat, bag(0), rng->new(big 37));
		vs2.units[1].c.hp = 600;
		ev = battle->act(vs2, ref Action(ATTACK, "", "", 1));
		strikes = 0;
		for(el = ev; el != nil; el = tl el){
			k := (hd el).kind;
			if(k == EVDAMAGE || k == EVMISS)
				strikes++;
		}
		t.asserteq(strikes, 1, "other callings strike once");

		called := 0;
		for(s := 1; s <= 20; s++){
			(cp, ce) := oneway(s);
			cs := battle->start(cp, ce, cat, bag(0), rng->new(big s));
			cs.units[1].c.hp = 600;
			ev2 := battle->act(cs, ref Action(ATTACK, "", "", 1));
			for(el = ev2; el != nil; el = tl el)
				if((hd el).kind == EVMESSAGE &&
					(hd el).text == "critical hit")
					called = 1;
		}
		t.assert(called, "a critical hit is announced in battle");
	}

	# A heal can be critical too, and says so.
	{
		said := 0;
		for(hs := 1; hs <= 60 && !said; hs++){
			(hp, he) := oneway(hs);
			hp[0].c.stats.charisma = 60;
			hp[0].c.magic = 50;
			hb := battle->start(hp, he, cat, bag(0), rng->new(big hs));
			hb.units[0].c.hp = 1;
			for(hl := battle->act(hb, ref Action(MAGIC, "windspirit", "", 0)); hl != nil; hl = tl hl)
				if((hd hl).kind == EVMESSAGE && (hd hl).text == "critical heal")
					said = 1;
		}
		t.assert(said, "a critical heal is announced");
	}

	# The Mender heals the standing and raises the fallen.
	drawsout(t);
	{
		(mp, me) := onemender(41);
		ms := battle->start(mp, me, cat, bag(0), rng->new(big 41));
		t.asserteq(battle->current(ms), 0, "mender acts first");
		ms.units[1].c.hp = 10;
		ev := battle->act(ms, ref Action(MAGIC, "mend", "", 1));
		t.assert(haskind(ev, EVHEAL), "mend heals");
		t.assert(ms.units[1].c.hp > 10, "mend restores health");

		(rp, re) := onemender(43);
		rs := battle->start(rp, re, cat, bag(0), rng->new(big 43));
		rs.units[1].c.hp = 0;
		ev = battle->act(rs, ref Action(MAGIC, "threshold-grace", "", 1));
		t.assert(rs.units[1].c.hp > 0, "threshold-grace raises the fallen");
	}

	# The Warden raises with health of their own, and pays psycho too.
	{
		(gp, ge) := onemender(44);
		gp[0] = ref Member(rules->newcharacter("Ward", "Warden",
			Rules->Stats(40, 60, 68, 20, 14), "cleave"), "on-your-feet" :: nil);
		gp[1] = ref Member(rules->newcharacter("Med", "Mender",
			Rules->Stats(14, 16, 30, 20, 18), "mend"), "mend" :: nil);
		gs := battle->start(gp, ge, cat, bag(0), rng->new(big 44));
		t.asserteq(battle->current(gs), 0, "warden acts first");
		w := gs.units[0].c;
		m := gs.units[1].c;
		lift := ref Action(PSYCHO, "on-your-feet", "", 1);
		t.assert(battle->valid(gs, lift) != nil, "the transfer needs a downed ally");
		m.hp = 0;
		w.hp = 1;
		t.assert(battle->valid(gs, lift) != nil, "the last of one's health cannot be given");
		w.hp = 100;
		w.psycho = 23;
		t.assert(battle->valid(gs, lift) != nil, "the transfer needs its psycho");
		w.psycho = 60;
		w.stats.willpower = 67;
		t.assert(battle->valid(gs, lift) != nil, "the transfer needs willpower 68");
		w.stats.willpower = 68;
		battle->act(gs, lift);
		half := rules->charmaxhp(m) / 2;
		want := 30;
		if(want > half)
			want = half;
		t.asserteq(m.hp, want, "the transfer raises the fallen");
		t.asserteq(w.hp, 100 - want, "the transfer costs the warden that health");
		t.asserteq(w.psycho, 36, "the transfer costs psycho");
	}

	# Winning does not raise the fallen, and a fight that leaves no one
	# standing on either side is lost.
	{
		(vp, ve) := onemender(45);
		vs := battle->start(vp, ve, cat, bag(0), rng->new(big 45));
		vs.units[1].c.hp = 0;
		vs.units[2].c.hp = 1;
		loopbattle(vs, 80);
		t.asserteq(vs.result, VICTORY, "a fight won with one down");
		t.asserteq(vs.units[1].c.hp, 0, "victory does not raise the fallen");
		(np, ne) := onemender(46);
		np[0].c.hp = np[1].c.hp = 0;
		ns := battle->start(np, ne, cat, bag(0), rng->new(big 46));
		t.asserteq(ns.result, DEFEAT, "no one standing is a defeat");
	}

	# Drain the psycho pool to empty and the singer is
	# knocked out: the pool is a mind, not a mana bar.
	{
		(kp, ke) := oneringer(47);
		ks := battle->start(kp, ke, cat, bag(0), rng->new(big 47));
		t.asserteq(battle->current(ks), 0, "cantor acts first");
		ks.units[0].c.psycho = 7;
		ev := battle->act(ks, ref Action(PSYCHO, "dread-note", "", 1));
		t.asserteq(ks.units[0].c.psycho, 0, "pool drained");
		t.assert(rules->isskipped(ks.units[0].c),
			"empty pool knocks you out");
		t.assert(haskind(ev, EVMESSAGE), "knockout is announced");
	}

	# Defeat.
	(dw, de) := weakboss(13);
	ds := battle->start(dw, de, cat, bag(0), rng->new(big 13));
	loopbattle(ds, 80);
	t.asserteq(ds.result, DEFEAT, "battle defeat");

	# Same seed and same script produce the same outcome.
	h1 := runscript(big 21);
	h2 := runscript(big 21);
	(hp1, res1, n1) := h1;
	(hp2, res2, n2) := h2;
	t.asserteq(hp1, hp2, "deterministic hp");
	t.asserteq(hp1, 49, "golden seed 21 hp");
	t.asserteq(res1, VICTORY, "golden seed 21 result");
	t.asserteq(n1, 11, "golden seed 21 log length");
	t.asserteq(res1, res2, "deterministic result");
	t.asserteq(n1, n2, "deterministic log length");
	h3 := runscript(big 22);
	(hp3, res3, n3) := h3;
	t.asserteq(hp3, 51, "golden seed 22 hp");
	t.asserteq(res3, VICTORY, "golden seed 22 result");
	t.asserteq(n3, 10, "golden seed 22 log length");

	# The enemy AI takes a turn and produces events.
	(aw, ae2) := onerat(17);
	as := battle->start(aw, ae2, cat, bag(0), rng->new(big 17));
	if(battle->side(as, battle->current(as)) == PARTY)
		battle->act(as, ref Action(GUARD, "", "", 0));
	ev = battle->enemyact(as);
	t.assert(ev != nil, "enemy act events");

	# Weapon families: every calling owns at least two usable
	# weapon types, and proficiency changes the basic attack.
	maul := data->finditem(cat, "war-maul");
	t.assert(maul != nil, "war-maul exists");
	if(maul != nil)
		t.assertseq(battle->weapontype(maul), "maul", "war-maul type");
	staff := data->finditem(cat, "ember-staff");
	t.assert(staff != nil, "ember-staff exists");
	callings := array[] of {"warden", "wayfarer", "arcwright",
		"cantor", "mender"};
	for(ci := 0; ci < len callings; ci++){
		dummy := rules->newcharacter("T", callings[ci],
			Rules->Stats(16, 16, 16, 16, 16), "");
		types := 0;
		for(il := cat.items; il != nil; il = tl il){
			it := hd il;
			if(it.slot == "weapon" && it.generated == 0 &&
				battle->proficient(dummy, it) &&
				battle->weapontype(it) != "")
				types++;
		}
		t.assert(types >= 2, callings[ci]+" has two weapon types");
	}
	(wp, ep) := onerat(5);
	pst := battle->start(wp, ep, cat, bag(2), rng->new(big 5));
	wc := wp[0].c;
	wc.weapon = "war-maul";
	t.assert(battle->proficient(wc, maul) == 1, "warden owns mauls");
	wab := battle->basicability(pst, wc);
	way := rules->newcharacter("Way", "wayfarer",
		Rules->Stats(18, 26, 18, 20, 12), "slipstep");
	way.weapon = "war-maul";
	t.assert(battle->proficient(way, maul) == 0, "wayfarer does not own mauls");
	fab := battle->basicability(pst, way);
	if(wab != nil && fab != nil)
		t.assert(wab.power > fab.power,
			"same maul hits harder in proficient hands");
	emb := rules->newcharacter("Emb", "arcwright",
		Rules->Stats(12, 16, 20, 22, 26), "ember-lance");
	bare := battle->basicability(pst, emb);
	emb.weapon = "ember-staff";
	focused := battle->basicability(pst, emb);
	if(bare != nil && focused != nil){
		t.assertseq(focused.name, "Arc staff", "focus names the basic");
		t.assert(focused.power > bare.power,
			"focus strengthens the basic cast");
	}

	turnorder(t);
	boomerangs(t);
	combinations(t);
	spellswords(t);
	lurking(t);
	threats(t);
	wearing(t);
	finish(t);
}

# Every party of the calling table's own heroes, whatever the seed.
turnorder(t: ref T)
{
	first := "";
	for(s := 1; s <= 40; s++){
		n := len cat.callings;
		m := array[n] of ref Member;
		i := 0;
		for(cl := cat.callings; cl != nil; cl = tl cl){
			who := rules->newcharacter((hd cl).name, (hd cl).id, (hd cl).stats, "");
			m[i++] = ref Member(who, nil);
		}
		e := array[1] of { data->findenemy(cat, "grout-rat") };
		st := battle->start(m, e, cat, bag(0), rng->new(big s));
		order := "";
		lead := "";
		last := 0;
		for(i = 0; i < len st.order; i++){
			u := st.units[st.order[i]];
			order += u.c.name + " ";
			if(u.side == Battle->PARTY && lead == "")
				lead = u.c.name;
			v := rules->speed(u.c.stats);
			if(i > 0 && v > last)
				t.fatal("a slower one went first: " + order);
			last = v;
		}
		if(lead != "Wayfarer")
			t.fatal("the first hero to act was " + lead);
		if(first == "")
			first = order;
		if(order != first)
			t.fatal("the order turned on the dice");
	}
	t.assert(first != "", "the order is by speed, and the wayfarer's is the greatest");
}

# A fight where everyone knows everything, in the order given.
met(callings: list of string, n: int): ref Battle->State
{
	m := array[len callings] of ref Member;
	for(i := 0; callings != nil; callings = tl callings){
		who := rules->newcharacter(hd callings, hd callings,
			Rules->Stats(99, 99, 99, 99, 99), "");
		who.magic = who.psycho = 999;
		m[i++] = ref Member(who, nil);
	}
	e := array[n] of ref Data->Enemy;
	for(i = 0; i < n; i++)
		e[i] = data->findenemy(cat, "grout-rat");
	st := battle->start(m, e, cat, bag(0), rng->new(big 5));
	k := 0;
	ord := array[len st.units] of int;
	for(i = 0; i < len st.units; i++)
		if(st.units[i].side == Battle->PARTY)
			ord[k++] = i;
	for(i = 0; i < len st.units; i++)
		if(st.units[i].side == Battle->ENEMY){
			ord[k++] = i;
			st.units[i].c.hp = 30000;
		}
	st.order = ord;
	st.turn = 0;
	return st;
}

hurtby(evs: list of ref Event, st: ref Battle->State): int
{
	who := 0;
	for(; evs != nil; evs = tl evs){
		e := hd evs;
		if(e.kind == Battle->EVDAMAGE && st.units[e.target].side == Battle->ENEMY)
			who |= 1 << e.target;
	}
	return who;
}

bits(n: int): int
{
	k := 0;
	for(; n; n >>= 1)
		k += n & 1;
	return k;
}

combinations(t: ref T)
{
	st := met("arcwright" :: "wayfarer" :: "warden" :: nil, 3);
	foe := len st.units - 1;
	w := st.order[1];
	t.assert(battle->comboof(st, w, "windspirit") == nil, "nothing meets a skill used alone");
	battle->act(st, ref Action(Battle->MAGIC, "pyre", "", foe));
	t.assertseq(st.combo, "", "the first skill sets nothing off");
	cb := battle->comboof(st, w, "gale-spirit");
	t.assert(cb != nil && cb.id == "firestorm", "the menu knows what a skill would set off");
	kind := Battle->PSYCHO;
	if(data->findability(cat, "gale-spirit").class == "magic")
		kind = Battle->MAGIC;
	evs := battle->act(st, ref Action(kind, "gale-spirit", "", w));
	t.assertseq(st.combo, "firestorm", "flame and wind meet, whatever their rank");
	t.assert(st.met != nil && hd st.met == st.order[0] && tl st.met != nil && hd tl st.met == w && tl tl st.met == nil,
		"it is known whose skills met");
	t.asserteq(bits(hurtby(evs, st)), 3, "the joint blow reaches every foe in both rows");
	t.assert(st.chain == nil, "a combination uses up the skills that made it");
	battle->act(st, ref Action(Battle->ATTACK, "cleave", "", st.order[3]));
	t.assertseq(st.combo, "", "and they do not serve twice");

	# Three together, in any order.
	st = met("warden" :: "arcwright" :: "arcwright" :: nil, 3);
	foe = st.order[3];
	battle->act(st, ref Action(Battle->ATTACK, "cleave", "", foe));
	battle->act(st, ref Action(Battle->GUARD, "", "", st.order[1]));
	battle->act(st, ref Action(Battle->MAGIC, "immolate", "", foe));
	t.assertseq(st.combo, "", "blade and flame alone are nothing");
	st.turn = 1;
	battle->act(st, ref Action(Battle->MAGIC, "ember-lance", "", foe));
	t.assertseq(st.combo, "threefold-ruin", "three skills make the greatest of them");
	t.asserteq(len st.met, 3, "and three made it");

	# One hero is not two.
	st = met("arcwright" :: "warden" :: nil, 3);
	foe = st.order[2];
	battle->act(st, ref Action(Battle->MAGIC, "immolate", "", foe));
	st.turn = 0;
	battle->act(st, ref Action(Battle->MAGIC, "ember-lance", "", foe));
	t.assertseq(st.combo, "", "one hero alone cannot meet themself");

	# A foe's turn between them parts them; a stunned foe's does not.
	for(stunned := 0; stunned < 2; stunned++){
		st = met("arcwright" :: "warden" :: nil, 3);
		foe = st.order[2];
		battle->act(st, ref Action(Battle->MAGIC, "ember-lance", "", foe));
		st.turn = 2;
		if(stunned)
			rules->addeffect(st.units[foe].c, data->findeffect(cat, "dazed"));
		battle->enemyact(st);
		st.turn = 1;
		battle->act(st, ref Action(Battle->ATTACK, "cleave", "", foe));
		if(stunned)
			t.assertseq(st.combo, "lightning-rod", "a stunned foe does not part them");
		else
			t.assertseq(st.combo, "", "a foe that acts between two skills parts them");
	}

	# Healing meets too.
	st = met("mender" :: "warden" :: nil, 3);
	for(i := 0; i < 2; i++)
		st.units[st.order[i]].c.hp = 1;
	for(i = 0; i < 2; i++){
		id := "field-dressing";
		if(i)
			id = "lay-hands";
		ab := data->findability(cat, id);
		k := Battle->MAGIC;
		if(ab.class == "psycho")
			k = Battle->PSYCHO;
		evs = battle->act(st, ref Action(k, id, "", st.order[1]));
	}
	t.assertseq(st.combo, "many-hands", "two healers' work meets");
	healed := 0;
	for(; evs != nil; evs = tl evs)
		if((hd evs).kind == Battle->EVHEAL)
			healed |= 1 << (hd evs).target;
	t.asserteq(bits(healed), 2, "and reaches the whole party");
}

# Mean of the blows a thrower lands, the crits among them, and who is hurt.
throws(t: ref T, calling, weapon: string, target: int): (int, int, int)
{
	crits := 0;
	blows := 0;
	hurt := 0;
	for(s := 1; s <= 200; s++){
		who := rules->newcharacter("Thrower", calling,
			Rules->Stats(30, 30, 20, 14, 14), "");
		who.weapon = weapon;
		m := array[1] of { ref Member(who, nil) };
		e := array[4] of ref Data->Enemy;
		for(i := 0; i < 4; i++)
			e[i] = data->findenemy(cat, "grout-rat");
		st := battle->start(m, e, cat, bag(0), rng->new(big s));
		if(st == nil)
			continue;
		first := -1;
		for(i = 0; i < len st.units; i++)
			if(st.units[i].side == Battle->ENEMY){
				if(first < 0)
					first = i;
				st.units[i].c.hp = 500;
			}
		me := 0;
		while(me < len st.units && st.units[me].side != Battle->PARTY)
			me++;
		st.order = array[1] of { me };
		st.turn = 0;
		out := battle->act(st, ref Action(Battle->ATTACK, "", "", first + target));
		for(; out != nil; out = tl out){
			if((hd out).kind == Battle->EVDAMAGE){
				blows++;
				hurt |= 1 << ((hd out).target - first);
			}
			if((hd out).text == "critical hit")
				crits++;
		}
	}
	t.assert(blows > 0, weapon + " lands");
	return (blows, crits, hurt);
}

# Whom a foe goes for in 400 tries, by slot: the fight set as set() left it
# before each.
blows(aim: string, threat: array of int, guard: int): array of int
{
	phys := array[] of { 40, 20, 20, 20 };
	hits := array[4] of { * => 0 };
	for(n := 0; n < 400; n++){
		hw := array[4] of ref Battle->Member;
		for(i := 0; i < 4; i++)
			hw[i] = ref Battle->Member(rules->newcharacter("H" + string i,
				"warden", Rules->Stats(phys[i], 60, 20, 60, 14), "cleave"), nil);
		e := battle->grown(data->findenemy(cat, "iron-reaver"), 1, 1);
		if(e == nil)
			return hits;
		e.target = aim;
		e.ai = "brute";
		e.abilities = nil;
		st := battle->start(hw, array[1] of { e }, cat, bag(0), rng->new(big (900 + n)));
		for(i = 0; i < 4; i++){
			hw[i].c.hp = 900 - 100 * i;
			st.units[i].threat = threat[i];
		}
		while(battle->side(st, battle->current(st)) == PARTY)
			st.turn++;
		hw[guard & 3].c.guarding = guard >= 0;
		for(evs := battle->enemyact(st); evs != nil; evs = tl evs)
			if(((hd evs).kind == Battle->EVDAMAGE || (hd evs).kind == Battle->EVMISS) &&
				(hd evs).target >= 0 && (hd evs).target < 4)
				hits[(hd evs).target]++;
	}
	return hits;
}

wearing(t: ref T)
{
	c := rules->newcharacter("H", "warden", Rules->Stats(60, 20, 20, 20, 20), "cleave");
	t.assertseq(battle->worn(cat, c), "////", "a hero with nothing on is seen in nothing");
	c.armor = "scale-coat";
	c.boots = "hobnail-boots";
	t.assertseq(battle->worn(cat, c), "/scale-coat///hobnail-boots", "a hero is seen in what they wear");
	b := data->finditem(cat, "vault-harness");
	it := ref *b;
	(it.id, it.name, it.generated, it.rarity) = ("L1", "Stout " + b.name + " of Embers", 1, "epic");
	cat.items = it :: cat.items;
	c.armor = "L1";
	t.assertseq(battle->worn(cat, c), "/vault-harness*epic///hobnail-boots", "a found thing looks like what it is, by its rarity");
	cat.items = tl cat.items;
}

threats(t: ref T)
{
	none := array[4] of { * => 0 };
	h := blows("weakest", none, -1);
	t.assert(h[3] > 300 && h[0] + h[1] + h[2] == 0, "a foe no one has troubled goes by its habit");
	h = blows("weakest", array[] of { 0, 100, 0, 0 }, -1);
	t.assert(h[1] > 120 && h[3] > 120 && h[0] + h[2] == 0,
		"half the time a foe goes for who has hurt it");
	h = blows("random", array[] of { 100, 100, 0, 0 }, -1);
	t.assert(h[0] > 2 * h[1], "the sturdier hero is minded more for the same");
	h = blows("weakest", none, 0);
	t.assert(h[0] > 180 && h[3] > 90, "the sturdiest hero, guarding, draws most of the blows");
	h = blows("weakest", none, 1);
	t.assert(h[1] == 0, "a lesser one guards only itself");

	# What makes a hero minded, and how it fades.
	hw := array[2] of ref Battle->Member;
	for(i := 0; i < 2; i++)
		hw[i] = ref Battle->Member(rules->newcharacter("H" + string i,
			"mender", Rules->Stats(20, 60, 20, 60, 14), "mend"), "mend" :: nil);
	e := battle->grown(data->findenemy(cat, "iron-reaver"), 30, 1);
	hurt := healed := who := began := 0;
	st: ref State;
	evs: list of ref Event;
	for(seed := 4; seed < 40 && hurt == 0; seed++){
		st = battle->start(hw, array[1] of { e }, cat, bag(0), rng->new(big seed));
		t.assert(battle->minded(st, 0) >= 49 && battle->minded(st, 1) >= 49,
			"heroes alike are minded alike as a fight begins");
		began = st.units[0].threat;
		who = battle->current(st);
		if(battle->side(st, who) != PARTY)
			continue;
		for(evs = battle->act(st, ref Battle->Action(Battle->ATTACK, "", "", 2)); evs != nil; evs = tl evs)
			if((hd evs).kind == Battle->EVDAMAGE)
				hurt += (hd evs).amount;
	}
	t.assert(hurt > 0 && st.units[who].threat == began + hurt && battle->minded(st, who) > 50,
		"damage dealt is threat: " + string hurt + " " + string st.units[who].threat + " " + string battle->minded(st, who));
	hw[who].c.hp = 1;
	next := battle->current(st);
	hw[next].c.magic = 90;
	for(evs = battle->act(st, ref Battle->Action(Battle->MAGIC, "mend", "", who)); evs != nil; evs = tl evs)
		if((hd evs).kind == Battle->EVHEAL)
			healed += (hd evs).amount;
	now := began + healed / 2;
	if(st.round > 1)
		now = now * 3 / 4;
	t.assert(healed > 1 && next != who && st.units[next].threat == now, "half of what is healed is threat");
	was := st.units[who].threat;
	r := st.round;
	while(st.round == r && battle->result(st) == ONGOING){
		if(battle->side(st, battle->current(st)) == PARTY)
			battle->act(st, ref Battle->Action(Battle->GUARD, "", "", battle->current(st)));
		else
			battle->enemyact(st);
	}
	t.asserteq(st.units[who].threat, was * 3 / 4, "threat fades by a quarter each round");
}

boomerangs(t: ref T)
{
	(b, c, hurt) := throws(t, "wayfarer", "hook-wood", 0);
	t.asserteq(hurt, 3, "a boomerang passes along the row, and no other");
	(nil, nil, hurt) = throws(t, "wayfarer", "hook-wood", 2);
	t.asserteq(hurt, 12, "the light boomerang flies over the front row");
	(kb, kc, nil) := throws(t, "wayfarer", "twin-fangs", 0);
	t.assert(c * 100 / b > kc * 100 / kb + 12, "a boomerang crits more often than knives");
	(nil, nil, hurt) = throws(t, "warden", "iron-elbow", 0);
	t.asserteq(hurt, 3, "the heavy boomerang takes the front row");
	(nil, nil, hurt) = throws(t, "warden", "iron-elbow", 2);
	t.asserteq(hurt, 12, "or flies over it to the back one");

	wd := rules->newcharacter("Wd", "warden", Rules->Stats(30, 30, 20, 14, 14), "");
	wf := rules->newcharacter("Wf", "wayfarer", Rules->Stats(30, 30, 20, 14, 14), "");
	light := data->finditem(cat, "hook-wood");
	heavy := data->finditem(cat, "iron-elbow");
	t.assert(battle->proficient(wd, heavy) && !battle->proficient(wd, light),
		"the heavy boomerang is the warden's");
	t.assert(battle->proficient(wf, light) && !battle->proficient(wf, heavy),
		"the light boomerang is the wayfarer's");

	rat := rules->newcharacter("Rat", "", Rules->Stats(10, 10, 10, 10, 10), "");
	ab := ref Rules->Ability("", "x", "physical", "agility", "one", "", "",
		40, 0, 0, 100, nil, "", "battle", "", "");
	for(s := 1; s < 200; s++){
		(nd, nc) := rules->attackdamagewith(wf, rat, ab, rng->new(big s), 0, 0);
		(sd, sc) := rules->attackdamagewith(wf, rat, ab, rng->new(big s), 0, 125);
		if(nc){
			t.assert(sc && sd < nd, "its crit is a small one");
			break;
		}
	}
}

bowid(): string
{
	for(l := cat.items; l != nil; l = tl l)
		if((hd l).wtype == "bow")
			return (hd l).id;
	return "";
}

threeparty(seed: int): (array of ref Member, array of ref Data->Enemy)
{
	m := array[3] of ref Member;
	m[0] = ref Member(rules->newcharacter("Warden", "warden",
		Rules->Stats(26, 16, 20, 14, 14), "cleave"), "cleave" :: nil);
	m[1] = ref Member(rules->newcharacter("Ember", "arcwright",
		Rules->Stats(12, 16, 20, 16, 28), "ember-lance"),
		"ember-lance" :: "ash-ward" :: nil);
	m[2] = ref Member(rules->newcharacter("Bell", "cantor",
		Rules->Stats(14, 18, 20, 28, 14), "dread-note"),
		"dread-note" :: nil);
	e := array[2] of ref Data->Enemy;
	e[0] = data->findenemy(cat, "grout-rat");
	e[1] = data->findenemy(cat, "glowmoth");
	return (m, e);
}

bag(n: int): ref Bag
{
	b := battle->newbag();
	if(n > 0)
		battle->bagadd(b, "salve", n);
	return b;
}

oneringer(seed: int): (array of ref Member, array of ref Data->Enemy)
{
	m := array[1] of ref Member;
	m[0] = ref Member(rules->newcharacter("Bell", "Cantor",
		Rules->Stats(12, 30, 22, 30, 14), "dread-note"), "dread-note" :: nil);
	e := array[1] of ref Data->Enemy;
	e[0] = data->findenemy(cat, "grout-rat");
	return (m, e);
}

# The Mender draws out what burns and sickens, from one or from all, and is
# not let waste the magic on the well.
drawsout(t: ref T)
{
	(m, e) := onemender(1);
	m[0].c.stats.agility = 90;
	st := battle->start(m, e, cat, bag(0), rng->new(big 5));
	for(n := 0; n < 20 && battle->current(st) != 0; n++)
		battle->act(st, ref Battle->Action(Battle->GUARD, "", "", battle->current(st)));
	t.asserteq(battle->current(st), 0, "the mender's turn comes");
	st.units[0].c.magic = 60;
	ward := st.units[1].c;
	one := ref Battle->Action(Battle->MAGIC, "draw-out", "", 1);
	t.assert(battle->valid(st, one) != nil, "there is nothing to draw out of the well");
	rules->addeffect(ward, data->findeffect(cat, "poison"));
	rules->addeffect(ward, data->findeffect(cat, "warded"));
	t.assert(battle->valid(st, ref Battle->Action(Battle->MAGIC, "draw-out", "", 0)) != nil, "nor of one who is not the sick one");
	t.assert(battle->valid(st, one) == nil, "a poisoned friend can be helped");
	was := st.units[0].c.magic;
	battle->act(st, one);
	t.assert(!rules->haseffect(ward, "poison"), "the poison is drawn out");
	t.assert(st.units[0].c.magic < was, "for magic");
	all := data->findability(cat, "clean-linen");
	t.assert(!rules->canuse(st.units[0].c, all), "doing it for everyone takes more will");
	st.units[0].c.stats.willpower = 48;
	t.assert(rules->canuse(st.units[0].c, all), "and is learned in time");
}

onemender(seed: int): (array of ref Member, array of ref Data->Enemy)
{
	m := array[2] of ref Member;
	m[0] = ref Member(rules->newcharacter("Med", "Mender",
		Rules->Stats(14, 30, 30, 20, 18), "mend"),
		"mend" :: "threshold-grace" :: nil);
	m[1] = ref Member(rules->newcharacter("Ward", "Warden",
		Rules->Stats(30, 16, 20, 14, 14), "cleave"), "cleave" :: nil);
	e := array[1] of ref Data->Enemy;
	e[0] = data->findenemy(cat, "grout-rat");
	return (m, e);
}

oneway(seed: int): (array of ref Member, array of ref Data->Enemy)
{
	m := array[1] of ref Member;
	m[0] = ref Member(rules->newcharacter("Way", "Wayfarer",
		Rules->Stats(18, 26, 18, 20, 12), "slipstep"), "slipstep" :: nil);
	e := array[1] of ref Data->Enemy;
	e[0] = data->findenemy(cat, "grout-rat");
	return (m, e);
}

onehound(seed: int): (array of ref Member, array of ref Data->Enemy)
{
	m := array[1] of ref Member;
	m[0] = ref Member(rules->newcharacter("Warden", "warden",
		Rules->Stats(26, 16, 20, 14, 14), "cleave"), "cleave" :: nil);
	e := array[1] of ref Data->Enemy;
	e[0] = data->findenemy(cat, "briar-hound");
	return (m, e);
}

hasname(l: list of string, s: string): int
{
	for(l2 := l; l2 != nil; l2 = tl l2)
		if(hd l2 == s)
			return 1;
	return 0;
}

addname(l: list of string, s: string): list of string
{
	if(hasname(l, s))
		return l;
	return s :: l;
}

countnames(l: list of string): int
{
	n := 0;
	for(l2 := l; l2 != nil; l2 = tl l2)
		n++;
	return n;
}

onerat(seed: int): (array of ref Member, array of ref Data->Enemy)
{
	m := array[1] of ref Member;
	m[0] = ref Member(rules->newcharacter("Warden", "warden",
		Rules->Stats(26, 16, 20, 14, 14), "cleave"), "cleave" :: nil);
	e := array[1] of ref Data->Enemy;
	e[0] = data->findenemy(cat, "grout-rat");
	return (m, e);
}

we0(st: ref State): ref Rules->Character
{
	return st.units[1].c;
}

oneember(seed: int): (array of ref Member, array of ref Data->Enemy)
{
	m := array[1] of ref Member;
	m[0] = ref Member(rules->newcharacter("Ember", "arcwright",
		Rules->Stats(12, 16, 20, 16, 28), "ember-lance"),
		"ember-lance" :: "ash-ward" :: nil);
	e := array[1] of ref Data->Enemy;
	e[0] = data->findenemy(cat, "grout-rat");
	return (m, e);
}

onebell(seed: int): (array of ref Member, array of ref Data->Enemy)
{
	m := array[1] of ref Member;
	m[0] = ref Member(rules->newcharacter("Bell", "cantor",
		Rules->Stats(14, 18, 20, 28, 14), "dread-note"),
		"dread-note" :: nil);
	e := array[1] of ref Data->Enemy;
	e[0] = data->findenemy(cat, "grout-rat");
	return (m, e);
}

onefast(seed: int): (array of ref Member, array of ref Data->Enemy)
{
	m := array[1] of ref Member;
	m[0] = ref Member(rules->newcharacter("Fast", "wayfarer",
		Rules->Stats(16, 40, 16, 16, 18), "cleave"), "cleave" :: nil);
	e := array[1] of ref Data->Enemy;
	e[0] = data->findenemy(cat, "grout-rat");
	return (m, e);
}

oneboss(seed: int): (array of ref Member, array of ref Data->Enemy)
{
	m := array[1] of ref Member;
	m[0] = ref Member(rules->newcharacter("Warden", "warden",
		Rules->Stats(26, 16, 20, 14, 14), "cleave"), "cleave" :: nil);
	e := array[1] of ref Data->Enemy;
	e[0] = data->findenemy(cat, "ash-warden");
	return (m, e);
}

weakboss(seed: int): (array of ref Member, array of ref Data->Enemy)
{
	m := array[1] of ref Member;
	m[0] = ref Member(rules->newcharacter("Weak", "none",
		Rules->Stats(2, 2, 2, 2, 2), ""), nil);
	e := array[1] of ref Data->Enemy;
	e[0] = data->findenemy(cat, "ash-warden");
	return (m, e);
}

# Resolve a battle with a simple script: attack if a party turn, else
# let the AI act.  This is also the deterministic replay script.
loopbattle(st: ref State, limit: int)
{
	for(i := 0; i < limit && battle->result(st) == ONGOING; i++){
		cur := battle->current(st);
		if(cur < 0)
			break;
		if(battle->side(st, cur) == PARTY){
			# target the first living enemy
			target := 0;
			for(j := 0; j < len st.units; j++)
				if(st.units[j].side == ENEMY && st.units[j].c.hp > 0 &&
					!battle->covered(st, j)){
					target = j;
					break;
				}
			battle->act(st, ref Action(ATTACK, "", "", target));
		}else
			battle->enemyact(st);
	}
}

runscript(seed: big): (int, int, int)
{
	(m, e) := onerat(0);
	st := battle->start(m, e, cat, bag(1), rng->new(seed));
	loopbattle(st, 60);
	return (st.units[0].c.hp, st.result, len st.log);
}


haskind(evs: list of ref Event, kind: int): int
{
	for(l := evs; l != nil; l = tl l)
		if((hd l).kind == kind)
			return 1;
	return 0;
}

# One hero of a calling, trained, against a wall of a foe.
swordsman(calling: string, physical: int, weapon: string, seed: int): ref State
{
	m := array[1] of { ref Member(rules->newcharacter("S", calling,
		Rules->Stats(physical, 16, 40, 40, 40), ""), nil) };
	m[0].c.weapon = weapon;
	e := array[1] of { ref *data->findenemy(cat, "grout-rat") };
	e[0].stats = Rules->Stats(10, 1, 1, 1, 1);
	e[0].hfixed = 5000;
	return battle->start(m, e, cat, bag(0), rng->new(big seed));
}

# What the hero's act takes from the foe, and how much magic it leaves.
struckfor(st: ref State, kind: int, id: string): int
{
	st.turn = 0;
	st.order = array[] of { 0, 1 };
	was := st.units[1].c.hp;
	battle->act(st, ref Action(kind, id, "", 1));
	return was - st.units[1].c.hp;
}

# Casters trained in physical, and what they strike with.
spellswords(t: ref T)
{
	arms := array[] of {
		("arcwright", "iron-sword", "coil-cut", Battle->MAGIC),
		("cantor", "cracked-mace", "knell-blow", Battle->PSYCHO),
		("mender", "clay-censer", "smoke-lash", Battle->MAGIC)
	};
	for(i := 0; i < len arms; i++){
		(who, arm, skill, kind) := arms[i];
		st := swordsman(who, 30, arm, 3);
		st.order = array[] of { 0, 1 };
		c := st.units[0].c;
		t.assert(battle->proficient(c, data->finditem(cat, arm)), who + " is trained with " + arm);
		b := battle->basicability(st, c);
		t.assertseq(b.class + " " + b.stat, "physical physical", who + " strikes with the arm");
		t.assert(battle->valid(st, ref Action(kind, skill, "", 1)) == nil, who + "'s skill is struck with it");
		c.weapon = "spark-wand";
		t.assert(battle->valid(st, ref Action(kind, skill, "", 1)) != nil, "and not without it");
		c.weapon = arm;
		c.stats.physical = 19;
		t.assertseq(battle->valid(st, ref Action(kind, skill, "", 1)), "ability locked",
			"nor by one untrained in physical");
		weak := 0;
		strong := 0;
		for(s := 1; s <= 40; s++){
			weak += struckfor(swordsman(who, 20, arm, s), kind, skill);
			strong += struckfor(swordsman(who, 40, arm, s), kind, skill);
		}
		t.assert(strong > weak + 40 * 5, "physical goes into " + skill);
	}

	# As far as the arm goes, and no further.
	m := array[1] of { ref Member(rules->newcharacter("S", "arcwright",
		Rules->Stats(30, 60, 40, 40, 40), ""), nil) };
	m[0].c.weapon = "iron-sword";
	rat := data->findenemy(cat, "grout-rat");
	st := battle->start(m, array[] of { rat, rat, rat, rat }, cat, bag(0), rng->new(big 1));
	t.assert(battle->covered(st, 4), "the last of four is behind");
	t.assert(!battle->reaches(st, 0, "coil-cut", 4), "a blade does not pass the front row");
	t.assert(battle->reaches(st, 0, "ember-lance", 4), "a lance does");

	# What each leaves behind.  A censer does what its own smoke has in it.
	fear := 0;
	for(s := 1; s <= 200; s++){
		st = swordsman("cantor", 30, "cracked-mace", s);
		struckfor(st, Battle->ATTACK, "");
		fear += rules->haseffect(st.units[1].c, "fear");
	}
	t.assert(fear > 50, "a bell-mace's swing brings fear");
	pot := data->finditem(cat, "clay-censer");
	fills := array[] of { "", "sear", "poison", "magic", "sear poison magic" };
	for(i = 0; i < len fills; i++){
		pot.smoke = fills[i];
		sear := poison := wrong := plain := 0;
		mana := i == 3 || i == 4;
		for(s = 1; s <= 200; s++){
			st = swordsman("mender", 30, "clay-censer", s);
			most := rules->charmaxmagic(st.units[0].c);
			st.units[0].c.magic = 20;
			hit := struckfor(st, Battle->MAGIC, "smoke-lash");
			sear += rules->haseffect(st.units[1].c, "sear");
			poison += rules->haseffect(st.units[1].c, "poison");
			want := 20 - data->findability(cat, "smoke-lash").cost;
			if(hit > 0 && mana)
				want += most * 6 / 100;
			if(st.units[0].c.magic != want)
				wrong++;
			st = swordsman("mender", 30, "clay-censer", s);
			st.units[0].c.magic = 20;
			struckfor(st, Battle->ATTACK, "");
			plain += st.units[0].c.magic > 20;
		}
		t.assert((sear > 25) == (i == 1 || i == 4) && (sear > 0) == (i == 1 || i == 4),
			"a censer burns only if its smoke does");
		t.assert((poison > 25) == (i == 2 || i == 4) && (poison > 0) == (i == 2 || i == 4),
			"and poisons only if its smoke does");
		t.asserteq(wrong, 0, "one with magic in it gives back six in a hundred when it hits, and no other does");
		t.assert((plain > 100) == mana && (plain > 0) == mana, "a plain swing of it gives magic back too");
	}
	st = swordsman("mender", 30, "clay-censer", 2);
	st.units[0].c.magic = 30;
	struckfor(st, Battle->MAGIC, "cauterise");
	t.assert(st.units[0].c.magic <= 30, "a spell cast beside it does not");
	pot.smoke = "";

	# A monster's level does not harden it.
	e := battle->grown(rat, 40, 1);
	st = battle->start(m, array[] of { e }, cat, bag(0), rng->new(big 1));
	t.asserteq(rules->charmaxhp(st.units[1].c), rules->maxhp(e.stats), "levels harden heroes and not monsters");
}

# What fights from the wall: hard to hit there, but not with fire.
lurking(t: ref T)
{
	mm := array[1] of { ref Member(rules->newcharacter("Ash", "Arcwright", Rules->Stats(30, 30, 30, 30, 60), "ember-lance"),
		"ember-lance" :: nil) };
	ee := array[1] of { data->findenemy(cat, "dark-passenger") };
	st := battle->start(mm, ee, cat, bag(0), rng->new(big 5));
	d := st.units[1].c;
	blow := ref Rules->Ability("", "", "physical", "agility", "one", "", "", 0, 0, 0, 90, nil, "", "both", "", "");
	fire := data->findability(cat, "ember-lance");
	(sure, hot) := (battle->hitchance(st, 0, 1, blow), battle->hitchance(st, 0, 1, fire));
	wall := data->findeffect(cat, "in-the-wall");
	rules->addeffect(d, wall);
	t.asserteq(battle->hitchance(st, 0, 1, blow), sure - wall.magnitude, "in the wall, it is missed more");
	t.asserteq(battle->hitchance(st, 0, 1, fire), hot, "but not by fire");
	d.hp = 100000;
	for(i := 0; i < 40 && rules->haseffect(d, "in-the-wall"); i++){
		while(battle->current(st) != 0)
			battle->enemyact(st);
		rules->addeffect(d, wall);
		st.units[0].c.magic = 1000;
		st.units[0].c.hp = 1000;
		battle->act(st, ref Action(MAGIC, "ember-lance", "", 1));
	}
	t.assert(!rules->haseffect(d, "in-the-wall"), "fire that hits it brings it out of the wall");
	rules->cleareffects(d);
	rules->addeffect(d, wall);
	rules->addeffect(d, data->findeffect(cat, "sear"));
	t.asserteq(battle->hitchance(st, 0, 1, blow), sure, "alight, it is hidden by no wall");

	# Left to itself it goes back in, but never while it burns.
	back := burning := 0;
	for(s := 0; s < 60; s++){
		st = battle->start(mm, ee, cat, bag(0), rng->new(big (300 + s)));
		st.units[0].c.hp = 100000;
		st.units[1].c.hp = 100000;
		if(s >= 30)
			rules->addeffect(st.units[1].c, ref *data->findeffect(cat, "sear"));
		while(battle->current(st) != 1)
			battle->act(st, ref Action(GUARD, "", "", 0));
		battle->enemyact(st);
		if(rules->haseffect(st.units[1].c, "in-the-wall")){
			if(s >= 30)
				burning++;
			else
				back++;
		}
	}
	t.assert(back > 5 && back < 25, "it goes back into the wall about as often as not");
	t.asserteq(burning, 0, "but not while it burns");
}

finish(t: ref T)
{
	if(testing->done(t)){
		testing->summary(1, 0, 0);
		return;
	}
	testing->summary(1, 1, 0);
	raise "fail:battle tests failed";
}
