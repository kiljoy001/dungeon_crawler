implement RulesTest;

include "sys.m";
	sys: Sys;

include "draw.m";

include "testing.m";
	testing: Testing;
	T: import testing;

include "rules.m";
	rules: Rules;
	rng: Rng;
	Stats: import rules;
	Derived: import rules;
	Effect: import rules;
	Item: import rules;
	Ability: import rules;
	Character: import rules;
	PHY, AGI, WIL, CHA, INT: import rules;
	STAT, DOT, SKIP, WARD: import rules;

RulesTest: module {
	init: fn(ctxt: ref Draw->Context, args: list of string);
};

stderr: ref Sys->FD;

abil(id, class, stat: string, power, scale, cost, accuracy: int): ref Ability
{
	return ref Ability(id, id, class, stat, "one", "", "",
		power, scale, cost, accuracy, nil, "", "battle", "", "");
}

init(nil: ref Draw->Context, nil: list of string)
{
	sys = load Sys Sys->PATH;
	stderr = sys->fildes(2);
	testing = load Testing Testing->PATH;
	if(testing == nil){
		sys->fprint(stderr, "rules_test: cannot load %s: %r\n", Testing->PATH);
		raise "fail:load";
	}
	testing->init();
	rng = load Rng Rng->PATH;
	if(rng == nil){
		sys->fprint(stderr, "rules_test: cannot load %s: %r\n", Rng->PATH);
		raise "fail:load";
	}
	rules = load Rules Rules->PATH;
	if(rules == nil){
		sys->fprint(stderr, "rules_test: cannot load %s: %r\n", Rules->PATH);
		raise "fail:load";
	}

	t := testing->newT("rules");
	w := Stats(26, 16, 20, 14, 14);

	# Derived values.
	t.asserteq(rules->maxhp(w), 52, "warden health");
	t.asserteq(rules->maxmagic(w), 23, "warden magic");
	t.asserteq(rules->maxpsycho(w), 35, "warden psycho");
	t.asserteq(rules->speed(w), 94, "warden speed");
	t.asserteq(rules->guile(w), 15, "warden guile");
	t.asserteq(rules->resolve(w), 6, "resolve is a fifth of willpower and charisma, in a hundred");
	t.asserteq(rules->resolve(Stats(10, 10, 150, 150, 10)), 40, "and stops at forty");

	d := rules->derived(w);
	t.asserteq(d.health, 52, "derived health");
	t.asserteq(d.magic, 23, "derived magic");
	t.asserteq(d.psycho, 35, "derived psycho");
	t.asserteq(d.speed, 94, "derived speed");
	t.asserteq(d.guile, 15, "derived guile");

	low := Stats(1, 1, 1, 1, 1);
	t.asserteq(rules->maxhp(low), 1, "minimum health");
	t.asserteq(rules->maxmagic(low), 1, "minimum magic");
	t.asserteq(rules->maxpsycho(low), 1, "minimum psycho");
	t.asserteq(rules->speed(low), 6, "minimum speed");
	base := rules->speed(Stats(20, 20, 20, 20, 20));
	t.asserteq(rules->speed(Stats(20, 21, 20, 20, 20)) - base, 5, "agility makes most of speed");
	t.asserteq(rules->speed(Stats(20, 20, 20, 21, 20)) - base, 1, "psycho's stat makes a little");
	t.asserteq(rules->speed(Stats(99, 20, 99, 20, 99)), base, "and no other stat makes any");

	# Knowledge clamps and cannot divide by zero.
	t.asserteq(rules->knowledge(w, 40), 35, "knowledge at forty");
	t.asserteq(rules->knowledge(low, 40), 2, "knowledge at one");
	t.asserteq(rules->knowledge(w, 0), 100, "knowledge zero max is clamped");
	t.asserteq(rules->knowledge(w, 5), 100, "knowledge clamps at 100");

	# Stat lookup and clamps.
	t.asserteq(rules->statindex("physical"), PHY, "statindex physical");
	t.asserteq(rules->statindex("intelligence"), INT, "statindex intelligence");
	t.asserteq(rules->statindex("bogus"), -1, "statindex unknown");
	t.asserteq(rules->getstat(w, WIL), 20, "getstat willpower");
	t.asserteq(rules->clamp(-2, 1, 99), 1, "clamp low");
	t.asserteq(rules->clamp(1000, 1, 99), 99, "clamp high");

	# Character construction sets pools from permanent stats.
	# Wayfarer is the crit calling: highest crit chance in the party.
	wf := rules->newcharacter("Way", "wayfarer",
		Stats(18, 26, 18, 20, 12), "slipstep");
	wd0 := rules->newcharacter("Ward", "warden",
		Stats(30, 16, 20, 14, 14), "cleave");
	t.assert(rules->critchance(wf, "physical") > rules->critchance(wd0, "physical"),
		"wayfarer crit chance leads");
	c := rules->newcharacter("Warden", "warden", w, "cleave");
	t.assert(c != nil, "newcharacter");
	t.asserteq(c.level, 1, "level one");
	t.asserteq(c.hp, 52, "current hp at max");
	t.asserteq(c.magic, 23, "current magic at max");
	t.asserteq(c.psycho, 35, "current psycho at max");
	t.asserteq(c.points, 0, "no points at level one");

	# Equipment adds, effects add, and temporary effects can be removed.
	plate := ref Item("ward-plate", "Ward plate", "armor", "", "", "", "",
		0, 0, 3, 0, 40, 0, 0, 2, 0, 0, "common", 0, 0, 0, nil, "");
	b := rules->itembonus(plate);
	t.asserteq(b.willpower, 2, "item willpower bonus");
	rules->addbonus(c, b);
	t.asserteq(rules->permanent_stat(c, WIL), 22, "permanent stat with equipment");
	t.asserteq(rules->effective_stat(c, WIL), 22, "effective stat with equipment");
	t.asserteq(rules->charmaxhp(c), 57, "pool maximum uses equipment");
	t.asserteq(rules->charmaxmagic(c), 26, "magic maximum uses equipment");

	fear := ref Effect("fear", "Fear", STAT, "physical", -4, 0, 3, 40,
		"Physical power is reduced.");
	rules->addeffect(c, fear);
	t.asserteq(rules->effective_stat(c, PHY), 22, "fear reduces physical");
	t.asserteq(rules->permanent_stat(c, PHY), 26, "fear does not change base");
	t.asserteq(rules->haseffect(c, "fear"), 1, "fear present");

	# Refresh does not stack.
	rules->expireeffects(c);
	rules->addeffect(c, fear);
	for(el := c.effects; el != nil; el = tl el)
		if((hd el).id == "fear")
			t.asserteq((hd el).turns, 3, "refresh restores duration");

	# DOT ticks and expires after its three turns.
	sear := ref Effect("sear", "Searing", DOT, "", 0, 3, 3, 35,
		"Takes damage each turn.");
	rules->addeffect(c, sear);
	t.asserteq(rules->tickeffects(c), 3, "sear dot damage");
	rules->expireeffects(c);
	t.asserteq(rules->tickeffects(c), 3, "sear second tick");
	rules->expireeffects(c);
	t.asserteq(rules->tickeffects(c), 3, "sear third tick");
	rules->expireeffects(c);
	t.asserteq(rules->tickeffects(c), 0, "sear expired");
	t.asserteq(rules->haseffect(c, "sear"), 0, "sear gone");

	# Wards reduce incoming damage.
	warded := ref Effect("warded", "Warded", WARD, "", 0, 35, 2, 100,
		"Damage is reduced.");
	rules->addeffect(c, warded);
	t.asserteq(rules->ward(c), 35, "ward magnitude");

	# What a backlash takes: a quarter, more from one of a higher level.
	hex := ref Effect("backlash", "Backlashed", Rules->BACKFIRE, "", 0, 25, 3, 80, "");
	chanter := rules->newcharacter("S", "Cantor", Stats(12, 18, 22, 30, 14), "");
	foe := rules->newcharacter("F", "", Stats(12, 18, 22, 30, 14), "");
	chanter.level = foe.level = 50;
	t.asserteq(rules->backlashshare(hex, chanter, foe), 2500, "a quarter at equal levels");
	foe.level = 51;
	t.asserteq(rules->backlashshare(hex, chanter, foe), 2525, "a hundredth part more for a level");
	foe.level = 1;
	chanter.level = 100;
	t.asserteq(rules->backlashshare(hex, chanter, foe), 1000, "never under a tenth");
	foe.level = 900;
	t.asserteq(rules->backlashshare(hex, chanter, foe), 6000, "nor over six tenths");

	# Clear effects.
	rules->addeffect(c, fear);
	rules->cleareffects(c);
	t.asserteq(rules->haseffect(c, "fear"), 0, "effects cleared");
	t.asserteq(rules->ward(c), 0, "clear removes ward");

	# Pool clamping after equipment or load.
	c.hp = 999;
	c.magic = 999;
	c.psycho = 999;
	rules->clampcurrent(c);
	t.asserteq(c.hp, 57, "hp clamped to equipped max");
	t.asserteq(c.magic, 26, "magic clamped to equipped max");
	t.asserteq(c.psycho, rules->charmaxpsycho(c), "psycho clamped");

	# Requirements use permanent stats and the innate is a bypass handled
	# by the caller; this function is the threshold check.
	cleave := ref Ability("cleave", "Cleave", "physical", "physical", "one",
		"", "", 7, 60, 0, 88, ("physical", 20) :: nil, "", "battle", "", "");
	t.asserteq(rules->requirementmet(c, cleave.requires), 1, "cleave requirement met");
	weak := rules->newcharacter("Weak", "none", Stats(10, 10, 10, 10, 10), "");
	t.asserteq(rules->requirementmet(weak, cleave.requires), 0, "cleave requirement missed");
	weak.bonus.physical = 90;
	t.asserteq(rules->requirementmet(weak, cleave.requires), 0, "gear does not teach a skill");
	weak.bonus.physical = 0;

	# What burns, bleeds or sickens is drawn out, and nothing else.
	ill := rules->newcharacter("Ill", "warden", w, "");
	rules->addeffect(ill, ref Effect("sear", "Searing", Rules->DOT, "", 0, 3, 3, 35, ""));
	rules->addeffect(ill, ref Effect("poison", "Poisoned", Rules->DOT, "", 0, 2, 5, 45, ""));
	rules->addeffect(ill, ref Effect("warded", "Warded", Rules->WARD, "", 0, 35, 3, 100, ""));
	t.asserteq(rules->cure(ill), 2, "a cure takes the burning and the poison");
	t.assert(rules->haseffect(ill, "warded") && rules->tickeffects(ill) == 0, "and leaves the ward");
	t.asserteq(rules->cure(ill), 0, "there is nothing to cure twice");
	t.asserteq(rules->canuse(c, cleave), 1, "canuse threshold");
	t.asserteq(rules->canuse(weak, cleave), 0, "canuse locked");

	# Damage: power, defence, guard, accuracy.
	ratstats := Stats(12, 16, 8, 6, 6);
	rat := rules->newcharacter("Rat", "rat", ratstats, "");
	t.asserteq(rules->attackpower(c, cleave), 22, "cleave power");
	t.asserteq(rules->defence(rat, "physical"), 3, "physical defence");
	t.asserteq(rules->rawdamage(c, rat, cleave), 19, "raw damage");
	t.asserteq(rules->attackaccuracy(c, rat, cleave), 88, "physical accuracy");

	rat.guarding = 1;
	t.asserteq(rules->defence(rat, "physical"), 7, "guard defence");
	t.asserteq(rules->rawdamage(c, rat, cleave), 15, "guarded raw damage");
	rat.guarding = 0;

	magic := abil("ember", "magic", "intelligence", 8, 80, 6, 92);
	# Arcwright stats: INT 28, target WIL 8 -> 92 + 14 - 4 = 102, clamp 98.
	emb := rules->newcharacter("Ember", "arcwright", Stats(12, 16, 20, 16, 28), "ember-lance");
	t.asserteq(rules->attackpower(emb, magic), 30, "magic power");
	t.asserteq(rules->defence(rat, "magic"), 2, "magic defence");
	t.asserteq(rules->attackaccuracy(emb, rat, magic), 98, "magic accuracy clips");

	# The old decorator bug: scale zero must still return the base power.
	zero := abil("bash", "physical", "physical", 7, 0, 0, 90);
	t.asserteq(rules->attackpower(c, zero), 7, "scale zero base power");
	t.asserteq(rules->rawdamage(c, rat, zero), 4, "scale zero still damages");

	# A ward lowers the resolved damage for the same roll.
	rA := rng->new(big 77);
	savedstate := rng->save(rA);
	plain := rules->attackdamage(c, rat, cleave, rA);
	rB := rng->restore(savedstate);
	rules->addeffect(rat, warded);
	wardeddam := rules->attackdamage(c, rat, cleave, rB);
	t.assert(wardeddam < plain, "ward reduces resolved damage");
	rules->cleareffects(rat);

	# Attack damage is deterministic within the variance band;
	# critical hits (x1.5 here) form a second, higher band.
	r := rng->new(big 7);
	bad := 0;
	crits := 0;
	for(i := 0; i < 200; i++){
		dam := rules->attackdamage(c, rat, cleave, r);
		if(dam >= 25 && dam <= 30)
			crits++;
		else if(dam < 17 || dam > 20)
			bad++;
	}
	t.asserteq(bad, 0, "damage variance band");
	t.assert(crits > 0, "critical hits occur");
	t.assert(rules->attackdamage(c, rat, cleave, r) > 0, "damage always positive");

	# The game names callings by display name ("Wayfarer");
	# the crit bonus must answer to that too, not only the id.
	wf2 := rules->newcharacter("Way", "Wayfarer",
		Stats(18, 26, 18, 20, 12), "slipstep");
	t.asserteq(rules->critchance(wf2, "physical"), rules->critchance(wf, "physical"),
		"crit chance answers to calling name and id alike");
	t.assert(rules->critchance(wf2, "physical") >= 20,
		"wayfarer crit chance is the class bonus, not agility alone");

	# Crit scales with agility and strength together:
	# chance = 3 + 35% of agility + 15% of physical, +8 for
	# the Wayfarer, capped at 50.
	t.asserteq(rules->critchance(wf2, "physical"), 22,
		"crit scales with agility and strength (wayfarer)");
	t.asserteq(rules->critchance(wd0, "physical"), 13,
		"crit scales with agility and strength (warden)");

	# The same system serves the other schools: magic crits
	# scale on intelligence and willpower, dread crits on
	# charisma and willpower, each with its calling's bonus,
	# and no bonus outside your own school.
	spell := abil("ember", "magic", "intelligence", 8, 80, 6, 92);
	t.asserteq(rules->critchance(emb, "magic"), 23,
		"magic crit scales with intelligence (emberwright)");
	bellc := rules->newcharacter("Bell", "Cantor",
		Stats(12, 18, 22, 30, 14), "dread-note");
	t.asserteq(rules->critchance(bellc, "psycho"), 24,
		"psycho crit scales with charisma (bellringer)");
	t.asserteq(rules->critchance(emb, "physical"), 10,
		"no class bonus outside your own school");

	# Spell crits are reported too.
	mflags := 0;
	r3 := rng->new(big 11);
	for(k := 0; k < 200; k++){
		(dm2, ic2) := rules->attackdamagecrit(emb, rat, spell, r3);
		if(ic2 && dm2 > 0)
			mflags++;
	}
	t.assert(mflags > 0, "magic crits are reported");

	# Damage reports whether it critted, so the battle can say so.
	flags := 0;
	r2 := rng->new(big 7);
	for(j := 0; j < 200; j++){
		(dm, ic) := rules->attackdamagecrit(wf2, rat, cleave, r2);
		if(ic && dm > 0)
			flags++;
	}
	t.assert(flags > 0, "crits are reported, not silent");

	# Effect chance uses the caster stat and target willpower.
	ch := rules->effectchance(fear, 26, rat);
	t.asserteq(ch, 40 + 13 - 4, "effect chance");
	t.asserteq(rules->effectchance(fear, 1, rat) >= 5, 1, "effect chance floor");

	# Heals: a share of the target's health, from the heal's own stat and,
	# behind it, the stat of psycho.
	# Each level gained hardens a hero by a tenth of their physical.
	hard := rules->newcharacter("H", "warden", Rules->Stats(30, 16, 20, 14, 14), "");
	t.asserteq(rules->charmaxhp(hard), 60, "a hero of the first level has what their stats give");
	hard.level = 11;
	t.asserteq(rules->charmaxhp(hard), 90, "ten levels give ten tenths of physical");
	hard.level = 1;
	hard.hp = 10;
	rules->gainxp(hard, 20);
	t.asserteq(hard.hp, 13, "and the health is gained with the level");
	hard.hp = 0;
	rules->gainxp(hard, 80);
	t.asserteq(hard.hp, 0, "but a level does not raise the fallen");

	mend := ref Ability("", "mend", "magic", "willpower", "ally", "", "", 10, 55, 0, 100, nil, "", "both", "", "");
	round := ref *mend;
	round.target = "all-allies";
	novice := rules->newcharacter("Low", "mender", Stats(14, 16, 28, 20, 18), "");
	adept := rules->newcharacter("High", "mender", Stats(60, 16, 90, 20, 18), "");
	singer := rules->newcharacter("Loud", "mender", Stats(14, 16, 28, 60, 18), "");
	t.assert(rules->healamount(novice, novice, mend) >= 25, "a first heal is no less than it was");
	t.assert(rules->healamount(adept, adept, mend)*100/rules->charmaxhp(adept) >= 35,
		"a trained healer mends a good share of great health");
	t.assert(rules->healamount(novice, adept, round) < rules->healamount(novice, adept, mend),
		"one heal for all mends each less");
	t.assert(rules->healamount(singer, adept, mend) > rules->healamount(novice, adept, mend) &&
		rules->healcrit(singer, mend) > rules->healcrit(novice, mend), "psycho's stat stands behind a heal");
	t.assert(rules->healcrit(adept, mend) > rules->healcrit(novice, mend) && rules->healcrit(adept, mend) <= 50,
		"a better healer has more critical heals");

	# XP thresholds, level-up points, and stat spending.
	x := rules->newcharacter("New", "none", Stats(10, 10, 10, 10, 10), "");
	t.asserteq(rules->xptonext(1), 20, "xp level 1");
	t.asserteq(rules->xptonext(2), 80, "xp level 2");
	t.asserteq(rules->xptonext(10), 2000, "xp level 10");
	t.asserteq(rules->gainxp(x, 19), 0, "partial xp");
	t.asserteq(x.level, 1, "still level one");
	t.asserteq(rules->gainxp(x, 1), 1, "level up");
	t.asserteq(x.level, 2, "level two");
	t.asserteq(x.xp, 0, "xp reset on level");
	t.asserteq(x.points, 2, "two points gained");

	oldhp := rules->charmaxhp(x);
	t.asserteq(rules->spendpoint(x, PHY), 1, "spend physical");
	t.asserteq(x.stats.physical, 11, "physical increased");
	t.asserteq(x.points, 1, "point consumed");
	t.asserteq(rules->charmaxhp(x) > oldhp, 1, "max hp grew");
	t.asserteq(rules->spendpoint(x, PHY), 1, "spend second");
	t.asserteq(rules->spendpoint(x, PHY), 0, "no points left");
	x.stats.physical = Rules->TRAINMAX;
	x.points = 1;
	t.asserteq(rules->spendpoint(x, PHY), 0, "stat cap");
	x.stats.physical = 98;
	t.asserteq(rules->spendpoint(x, PHY), 1, "training goes to 99");
	x.bonus.physical = 200;
	t.asserteq(rules->effective_stat(x, PHY), Rules->STATMAX, "gear can take a stat past training, to its own end");
	vet := rules->newcharacter("Vet", "none", Stats(10, 10, 10, 10, 10), "");
	total := 0;
	for(lv := 1; lv < 100; lv++)
		total += rules->xptonext(lv);
	t.asserteq(rules->gainxp(vet, total), 99, "a hero can reach level 100");
	t.asserteq(vet.level, 100, "level one hundred");
	t.asserteq(vet.points, 198, "two points for each level");
	t.asserteq(rules->gainxp(vet, 10000000), 0, "and no further");

	finish(t);
}

finish(t: ref T)
{
	if(testing->done(t)){
		testing->summary(1, 0, 0);
		return;
	}
	testing->summary(1, 1, 0);
	raise "fail:rules tests failed";
}
