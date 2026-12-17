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

	# A three-member party against two enemies.
	(p3, e2) := threeparty(8);
	sb := battle->start(p3, e2, cat, bag(2), rng->new(big 8));
	t.asserteq(len sb.units, 5, "three party and two enemies");
	t.asserteq(len sb.order, 5, "five in the order");
	loopbattle(sb, 120);
	t.assert(battle->result(sb) != ONGOING, "party battle resolves");

	# Attack.
	hp0 := st.units[1].c.hp;
	a := ref Action(ATTACK, "", "", 1);
	ev := battle->act(st, a);
	t.assert(ev != nil, "attack returned events");
	t.assert(haskind(ev, EVDAMAGE) || haskind(ev, EVMISS), "attack hit or missed");
	if(haskind(ev, EVHIT))
		t.assert(st.units[1].c.hp < hp0, "attack reduced enemy hp");
	t.asserteq(st.units[1].c.hp, 1, "golden first attack hp");
	t.asserteq(battle->current(st) >= 0 || st.result != ONGOING, 1, "turn advanced");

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
	t.asserteq(rules->haseffect(st.units[0].c, "warded"), 1, "ash ward applied");
	t.asserteq(rules->ward(st.units[0].c), 35, "ash ward magnitude");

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

	st = battle->start(mm, ee, cat, bag(0), rng->new(big 23));
	cha := rules->statindex("charisma");
	cha0 := rules->effective_stat(st.units[1].c, cha);
	a = ref Action(PSYCHO, "sanctuary-bell", "", 1);
	t.assert(battle->valid(st, a) == nil, "enervation valid");
	ev = battle->act(st, a);
	t.asserteq(rules->haseffect(st.units[1].c, "enervate"), 1,
		"enervation applied");
	t.assert(rules->effective_stat(st.units[1].c, cha) < cha0,
		"enervation saps presence");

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

	# The Mender heals the standing and raises the fallen.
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
	t.asserteq(hp1, 51, "golden seed 21 hp");
	t.asserteq(res1, VICTORY, "golden seed 21 result");
	t.asserteq(n1, 9, "golden seed 21 log length");
	t.asserteq(res1, res2, "deterministic result");
	t.asserteq(n1, n2, "deterministic log length");
	h3 := runscript(big 22);
	(hp3, res3, n3) := h3;
	t.asserteq(hp3, 52, "golden seed 22 hp");
	t.asserteq(res3, VICTORY, "golden seed 22 result");
	t.asserteq(n3, 6, "golden seed 22 log length");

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

	finish(t);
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
				if(st.units[j].side == ENEMY && st.units[j].c.hp > 0){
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

finish(t: ref T)
{
	if(testing->done(t)){
		testing->summary(1, 0, 0);
		return;
	}
	testing->summary(1, 1, 0);
	raise "fail:battle tests failed";
}
