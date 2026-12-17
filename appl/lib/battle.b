implement Battle;

include "battle.m";

rulesmod: Rules;
datamod: Data;
rngmod: Rng;

inits()
{
	if(rulesmod == nil)
		rulesmod = load Rules Rules->PATH;
	if(datamod == nil)
		datamod = load Data Data->PATH;
	if(rngmod == nil)
		rngmod = load Rng Rng->PATH;
}

max(a, b: int): int
{
	if(a > b)
		return a;
	return b;
}

min(a, b: int): int
{
	if(a < b)
		return a;
	return b;
}

# ---- event and list helpers ---------------------------------------

rev(l: list of ref Event): list of ref Event
{
	out: list of ref Event;
	for(; l != nil; l = tl l)
		out = hd l :: out;
	return out;
}

appendel(a, b: list of ref Event): list of ref Event
{
	if(a == nil)
		return b;
	return hd a :: appendel(tl a, b);
}

appendint(a: array of int, v: int): array of int
{
	n := array[len a + 1] of int;
	n[0:] = a;
	n[len a] = v;
	return n;
}

ev(kind, actor, target, amount: int, text: string): ref Event
{
	return ref Event(kind, actor, target, amount, text);
}

logev(st: ref State, e: ref Event)
{
	if(st != nil && e != nil)
		st.log = e :: st.log;
}

msg(st: ref State, s: string): list of ref Event
{
	e := ev(EVMESSAGE, -1, -1, 0, s);
	logev(st, e);
	return e :: nil;
}

effstats(c: ref Rules->Character): Rules->Stats
{
	return Rules->Stats(rulesmod->effective_stat(c, Rules->PHY),
		rulesmod->effective_stat(c, Rules->AGI),
		rulesmod->effective_stat(c, Rules->WIL),
		rulesmod->effective_stat(c, Rules->CHA),
		rulesmod->effective_stat(c, Rules->INT));
}

# ---- bag ----------------------------------------------------------

newbag(): ref Bag
{
	return ref Bag(nil);
}

appendkv(l: list of (string, int), kv: (string, int)): list of (string, int)
{
	if(l == nil)
		return kv :: nil;
	return hd l :: appendkv(tl l, kv);
}

bagadd(b: ref Bag, id: string, n: int)
{
	if(b == nil || n <= 0)
		return;
	out: list of (string, int);
	found := 0;
	for(l := b.stacks; l != nil; l = tl l){
		(sid, cnt) := hd l;
		if(sid == id){
			out = appendkv(out, (sid, cnt + n));
			found = 1;
		}else
			out = appendkv(out, (sid, cnt));
	}
	if(!found)
		out = appendkv(out, (id, n));
	b.stacks = out;
}

bagcount(b: ref Bag, id: string): int
{
	if(b == nil)
		return 0;
	for(l := b.stacks; l != nil; l = tl l){
		(sid, cnt) := hd l;
		if(sid == id)
			return cnt;
	}
	return 0;
}

bagremove(b: ref Bag, id: string): int
{
	if(b == nil)
		return -1;
	out: list of (string, int);
	removed := -1;
	for(l := b.stacks; l != nil; l = tl l){
		(sid, cnt) := hd l;
		if(sid == id && removed < 0){
			removed = cnt - 1;
			if(removed > 0)
				out = appendkv(out, (sid, removed));
		}else
			out = appendkv(out, (sid, cnt));
	}
	if(removed >= 0)
		b.stacks = out;
	return removed;
}

# ---- battle setup ------------------------------------------------

start(party: array of ref Member, enemies: array of ref Data->Enemy,
	cat: ref Data->Catalog, bag: ref Bag,
	rng: ref Rng->State): ref State
{
	inits();
	if(party == nil || cat == nil || rng == nil)
		return nil;
	if(bag == nil)
		bag = newbag();
	n := len party + len enemies;
	units := array[n] of ref Combatant;
	k := 0;
	for(i := 0; i < len party; i++){
		m := party[i];
		if(m == nil || m.c == nil)
			continue;
		units[k] = ref Combatant(PARTY, i, rulesmod->charmaxhp(m.c),
			m.c, m.abilities, "", "", "", 0, 0, 0, 0, "");
		k++;
	}
	for(i = 0; i < len enemies; i++){
		e := enemies[i];
		if(e == nil)
			continue;
		c := rulesmod->newcharacter(e.name, e.id, e.stats, "");
		hp := e.hfixed;
		if(hp <= 0){
			if(e.hmax > 0)
				hp = rngmod->roll(rng, e.hmin, e.hmax);
			else
				hp = rulesmod->charmaxhp(c);
		}
		if(hp < 1)
			hp = 1;
		c.hp = hp;
		c.magic = rulesmod->charmaxmagic(c);
		c.psycho = rulesmod->charmaxpsycho(c);
		units[k] = ref Combatant(ENEMY, i, hp, c, e.abilities,
			e.ai, e.target, e.loot, e.xp, e.gmin, e.gmax, e.boss,
			e.shape);
		k++;
	}
	if(k != n){
		n = k;
		trim := array[n] of ref Combatant;
		for(i = 0; i < n; i++)
			trim[i] = units[i];
		units = trim;
	}
	st := ref State(units, nil, 0, 0, ONGOING, rng, cat, bag, 0, nil);
	newround(st);
	checkend(st);
	return st;
}

unitok(st: ref State, i: int): int
{
	return st != nil && i >= 0 && i < len st.units && st.units[i] != nil;
}

side(st: ref State, i: int): int
{
	inits();
	if(!unitok(st, i))
		return -1;
	return st.units[i].side;
}

current(st: ref State): int
{
	inits();
	if(st == nil || st.result != ONGOING)
		return -1;
	if(st.turn < 0 || st.turn >= len st.order)
		return -1;
	return st.order[st.turn];
}

result(st: ref State): int
{
	inits();
	if(st == nil)
		return DEFEAT;
	return st.result;
}

better(st: ref State, i, j: int, initv: array of int): int
{
	if(initv[i] != initv[j])
		return initv[i] > initv[j];
	ui := st.units[i];
	uj := st.units[j];
	if(ui.side != uj.side)
		return ui.side == PARTY;
	return ui.slot < uj.slot;
}

newround(st: ref State)
{
	n := 0;
	idx := array[len st.units] of int;
	initv := array[len st.units] of int;
	for(i := 0; i < len st.units; i++){
		u := st.units[i];
		if(u != nil && u.c != nil && u.c.hp > 0){
			initv[i] = rulesmod->speed(effstats(u.c)) + rngmod->range(st.rng, 10);
			idx[n] = i;
			n++;
		}
	}
	for(a := 1; a < n; a++){
		key := idx[a];
		for(b := a; b > 0 && better(st, key, idx[b-1], initv); b--)
			idx[b] = idx[b-1];
		idx[b] = key;
	}
	st.order = array[n] of int;
	for(i = 0; i < n; i++)
		st.order[i] = idx[i];
	st.turn = 0;
	st.round++;
}

# ---- turn beginning and ending -----------------------------------

begin(st: ref State, i: int): (list of ref Event, int)
{
	out: list of ref Event;
	u := st.units[i];
	c := u.c;
	c.guarding = 0;
	dmg := rulesmod->tickeffects(c);
	if(dmg > 0){
		c.hp = max(0, c.hp - dmg);
		e := ev(EVDAMAGE, i, i, dmg, "effect");
		logev(st, e);
		out = appendel(out, e :: nil);
		if(c.hp <= 0){
			rulesmod->cleareffects(c);
			e = ev(EVDOWN, i, i, 0, c.name);
			logev(st, e);
			return (appendel(out, e :: nil), 0);
		}
	}
	if(rulesmod->isskipped(c)){
		rulesmod->useskip(c);
		e := ev(EVMESSAGE, i, i, 0, "stunned");
		logev(st, e);
		return (appendel(out, e :: nil), 1);
	}
	return (out, 0);
}

advance(st: ref State)
{
	st.turn++;
	while(st.turn < len st.order && st.units[st.order[st.turn]].c.hp <= 0)
		st.turn++;
	if(st.turn >= len st.order && st.result == ONGOING)
		newround(st);
}

checkend(st: ref State): int
{
	if(st == nil || st.result != ONGOING)
		return 1;
	pa := 0;
	ea := 0;
	for(i := 0; i < len st.units; i++){
		u := st.units[i];
		if(u.c.hp > 0){
			if(u.side == PARTY)
				pa++;
			else
				ea++;
		}
	}
	if(ea == 0){
		victory(st);
		return 1;
	}
	if(pa == 0){
		st.result = DEFEAT;
		e := ev(EVDEFEAT, -1, -1, 0, "the party is down");
		logev(st, e);
		return 1;
	}
	return 0;
}

# ---- victory, loot and xp ----------------------------------------

atoi(s: string): int
{
	v := 0;
	for(i := 0; i < len s; i++){
		c := int s[i];
		if(c < '0' || c > '9')
			break;
		v = v * 10 + (c - '0');
	}
	return v;
}

hasprefix(s, p: string): int
{
	return len s >= len p && s[0:len p] == p;
}

splitspace(s: string): list of string
{
	out: list of string;
	i := 0;
	for(;;){
		while(i < len s && (s[i] == ' ' || s[i] == '\t'))
			i++;
		if(i >= len s)
			break;
		j := i;
		while(j < len s && s[j] != ' ' && s[j] != '\t')
			j++;
		out = s[i:j] :: out;
		i = j;
	}
	# The list is reversed, but every caller only needs membership.
	return out;
}

splitcolon(s: string): (string, string)
{
	for(i := 0; i < len s; i++)
		if(s[i] == ':')
			return (s[0:i], s[i+1:]);
	return (s, "");
}

victory(st: ref State)
{
	sumxp := 0;
	for(i := 0; i < len st.units; i++){
		u := st.units[i];
		if(u.side == ENEMY && u.c.hp <= 0)
			sumxp += u.xp;
	}
	for(i = 0; i < len st.units; i++){
		u := st.units[i];
		if(u.side != ENEMY || u.c.hp > 0)
			continue;
		gold := u.gmin;
		if(u.gmax > u.gmin)
			gold = rngmod->roll(st.rng, u.gmin, u.gmax);
		st.gold += gold;
		logev(st, ev(EVGOLD, i, -1, gold, u.c.name));

		for(l := splitspace(u.loot); l != nil; l = tl l){
			(id, chance) := splitcolon(hd l);
			ch := atoi(chance);
			if(id != "" && ch > 0 && rngmod->range(st.rng, 100) < ch){
				bagadd(st.bag, id, 1);
				logev(st, ev(EVLOOT, i, -1, 1, id));
			}
		}
	}
	for(i = 0; i < len st.units; i++){
		u := st.units[i];
		if(u.side != PARTY)
			continue;
		amount := sumxp;
		if(u.c.hp <= 0)
			amount = (sumxp + 1) / 2;
		levels := rulesmod->gainxp(u.c, amount);
		logev(st, ev(EVXP, i, -1, amount, u.c.name));
		if(levels > 0)
			logev(st, ev(EVMESSAGE, i, -1, levels, "level up"));
		if(u.c.hp <= 0){
			u.c.hp = 1;
			logev(st, ev(EVHEAL, i, i, 1, u.c.name));
		}
	}
	st.result = VICTORY;
	logev(st, ev(EVVICTORY, -1, -1, st.gold, "victory"));
}

# ---- targeting ----------------------------------------------------

opposing(st: ref State, actor: int, alive: int): array of int
{
	out := array[0] of int;
	a := st.units[actor];
	for(i := 0; i < len st.units; i++){
		u := st.units[i];
		if(u.side != a.side && (!alive || u.c.hp > 0))
			out = appendint(out, i);
	}
	return out;
}

sameside(st: ref State, actor: int, alive: int): array of int
{
	out := array[0] of int;
	a := st.units[actor];
	for(i := 0; i < len st.units; i++){
		u := st.units[i];
		if(u.side == a.side && (!alive || u.c.hp > 0))
			out = appendint(out, i);
	}
	return out;
}

chooseopp(st: ref State, actor: int, rule: string): int
{
	cands := opposing(st, actor, 1);
	if(len cands == 0)
		return -1;
	if(rule == "random")
		return cands[rngmod->range(st.rng, len cands)];
	best := cands[0];
	for(i := 1; i < len cands; i++){
		a := st.units[cands[i]].c.hp;
		b := st.units[best].c.hp;
		if(rule == "strongest" && a > b)
			best = cands[i];
		if(rule != "strongest" && a < b)
			best = cands[i];
	}
	return best;
}

chooseally(st: ref State, actor: int): int
{
	cands := sameside(st, actor, 1);
	if(len cands == 0)
		return actor;
	best := cands[0];
	for(i := 1; i < len cands; i++)
		if(st.units[cands[i]].c.hp < st.units[best].c.hp)
			best = cands[i];
	return best;
}

abilitytargets(st: ref State, actor: int, ab: ref Rules->Ability, target: int): array of int
{
	case ab.target {
	"self" =>	return array[1] of { * => actor };
	"all-enemies" =>	return opposing(st, actor, 1);
	"all-allies" =>	return sameside(st, actor, 1);
	"ally" =>	return array[1] of { * => target };
	}
	return array[1] of { * => target };
}

# ---- actions ------------------------------------------------------

# Weapon families: each calling is proficient with its own set.
# Anyone may equip any weapon, but foreign families lose a
# quarter of their power and scaling in basic attacks.
weapontype(it: ref Rules->Item): string
{
	if(it == nil || it.slot != "weapon")
		return "";
	return it.wtype;
}

# What a weapon leaves behind, and how often: blades open
# bleeding, blunt force stuns, axes maim the health cap,
# and fire weapons burn.  (effect id, percent chance)
weaponstatus(it: ref Rules->Item): (string, int)
{
	if(it == nil)
		return ("", 0);
	if(it.id == "ember-staff" || it.id == "cinder-orb")
		return ("sear", 25);
	case weapontype(it) {
	"blade" or "rapier" or "scalpel" or "knives" =>
		return ("bleed", 25);
	"maul" =>
		return ("dazed", 15);
	"axe" =>
		return ("maimed", 20);
	}
	return ("", 0);
}

# Roll the attack's family status after a hit: basic swings
# use the weapon, named fire arts can set a burn alight.
weaponproc(st: ref State, actor, target: int,
	ab: ref Rules->Ability): list of ref Event
{
	if(ab == nil || actor < 0 || actor >= len st.units ||
		target < 0 || target >= len st.units)
		return nil;
	eid := "";
	chance := 0;
	if(ab.id == ""){
		it := datamod->finditem(st.cat, st.units[actor].c.weapon);
		(eid, chance) = weaponstatus(it);
	}else if(ab.id == "ember-lance" || ab.id == "cinder-burst" ||
		ab.id == "soulfire-ruin"){
		eid = "sear";
		chance = 30;
	}
	if(eid == "" || haseffectid(st.units[target].c, eid))
		return nil;
	if(rngmod->range(st.rng, 100) >= chance)
		return nil;
	tmp := ref Rules->Ability("", "", ab.class, ab.stat, "one",
		eid, "", 0, 0, 0, 100, nil, "", "battle");
	out := applyeffect(st, actor, target, tmp);
	# A fresh maim clamps health to the cut cap at once.
	tc := st.units[target].c;
	if(eid == "maimed" && tc.hp > rulesmod->charmaxhp(tc))
		tc.hp = rulesmod->charmaxhp(tc);
	return out;
}

classis(c: ref Rules->Character, id: string): int
{
	return c != nil && rulesmod->classmatch(id, c.calling);
}

proficient(c: ref Rules->Character, it: ref Rules->Item): int
{
	wt := weapontype(it);
	if(c == nil || wt == "")
		return 0;
	if(classis(c, "warden"))
		return wt == "blade" || wt == "axe" || wt == "maul" ||
			wt == "spear";
	if(classis(c, "wayfarer"))
		return wt == "knives" || wt == "rapier" || wt == "bow";
	if(classis(c, "arcwright"))
		return wt == "staff" || wt == "wand" || wt == "orb";
	if(classis(c, "cantor"))
		return wt == "handbell" || wt == "censer" ||
			wt == "chime-staff";
	if(classis(c, "mender"))
		return wt == "staff" || wt == "scalpel" || wt == "beads";
	return 0;
}

basicability(st: ref State, c: ref Rules->Character): ref Rules->Ability
{
	it := datamod->finditem(st.cat, c.weapon);
	prof := proficient(c, it);
	if(classis(c, "arcwright")){
		if(it != nil && prof)
			return ref Rules->Ability("", it.name, "magic", "intelligence", "one",
				"", "", 5 + it.power / 2, it.scale + 10, 0, 92, nil, "", "battle");
		return ref Rules->Ability("", "Arc spark", "magic", "intelligence", "one",
			"", "", 5, 55, 0, 92, nil, "", "battle");
	}
	if(classis(c, "cantor")){
		if(it != nil && prof)
			return ref Rules->Ability("", it.name, "psycho", "charisma", "one",
				"", "", 4 + it.power / 2, it.scale + 10, 0, 92, nil, "", "battle");
		return ref Rules->Ability("", "Toll spark", "psycho", "charisma", "one",
			"", "", 4, 45, 0, 92, nil, "", "battle");
	}
	if(it == nil || it.power <= 0){
		if(classis(c, "warden"))
			return ref Rules->Ability("", "heavy strike", "physical", "physical", "one",
				"", "", 6, 70, 0, 90, nil, "", "battle");
		if(classis(c, "wayfarer"))
			return ref Rules->Ability("", "quick feint", "physical", "agility", "one",
				"", "", 4, 50, 0, 94, nil, "", "battle");
		return ref Rules->Ability("", "fists", "physical", "physical", "one",
			"", "", 1, 40, 0, 90, nil, "", "battle");
	}
	if(!prof)
		return ref Rules->Ability("", it.name, "physical", it.stat, "one",
			"", "", it.power * 3 / 4, it.scale * 3 / 4, 0, 86, nil, "", "battle");
	if(classis(c, "warden"))
		return ref Rules->Ability("", it.name, "physical", "physical", "one",
			"", "", it.power + 4, it.scale + 25, 0, 90, nil, "", "battle");
	if(classis(c, "wayfarer"))
		return ref Rules->Ability("", it.name, "physical", "agility", "one",
			"", "", it.power + 1, it.scale + 5, 0, 94, nil, "", "battle");
	# Mender and any other calling: trained hands, modest bonus.
	return ref Rules->Ability("", it.name, "physical", it.stat, "one",
		"", "", it.power + 2, it.scale + 10, 0, 92, nil, "", "battle");
}

applyeffect(st: ref State, actor: int, target: int, ab: ref Rules->Ability): list of ref Event
{
	if(ab.effect == "")
		return nil;
	e := datamod->findeffect(st.cat, ab.effect);
	if(e == nil)
		return nil;
	if(e.kind == Rules->DRAIN)
		return nil;	# instant, handled with the damage
	statv := 0;
	i := rulesmod->statindex(ab.stat);
	if(i >= 0)
		statv = rulesmod->effective_stat(st.units[actor].c, i);
	ch := rulesmod->effectchance(e, statv, st.units[target].c);
	if(ch < 100 && rngmod->range(st.rng, 100) >= ch){
		evv := ev(EVMESSAGE, actor, target, 0, "resisted");
		logev(st, evv);
		return evv :: nil;
	}
	rulesmod->addeffect(st.units[target].c, e);
	evv := ev(EVEFFECT, actor, target, e.turns, e.id);
	logev(st, evv);
	return evv :: nil;
}

damageto(st: ref State, actor: int, target: int, ab: ref Rules->Ability): list of ref Event
{
	return damagetop(st, actor, target, ab, 1000);
}

damagetop(st: ref State, actor: int, target: int, ab: ref Rules->Ability,
	permille: int): list of ref Event
{
	out: list of ref Event;
	if(!unitok(st, target))
		return out;
	a := st.units[actor];
	t := st.units[target];
	# Down is not dead yet: an ally's healing power can
	# still reach the fallen and raise them.
	if(t.c.hp <= 0 && !(a.side == t.side && ab.power > 0))
		return out;

	# Ally/self abilities: heal if power > 0, plus apply any beneficial effect.
	if(a.side == t.side){
		if(ab.power > 0){
			statv := 0;
			si := rulesmod->statindex(ab.stat);
			if(si >= 0)
				statv = rulesmod->effective_stat(a.c, si);
			heal := ab.power + (statv * ab.scale) / 100;
			if(heal < 1)
				heal = 1;
			mhp := rulesmod->charmaxhp(t.c);
			before := t.c.hp;
			t.c.hp += heal;
			if(t.c.hp > mhp)
				t.c.hp = mhp;
			gained := t.c.hp - before;
			if(gained > 0){
				evh := ev(EVHEAL, actor, target, gained, t.c.name + " +" + string gained + " HP");
				logev(st, evh);
				out = appendel(out, evh :: nil);
			}
		}
		out = appendel(out, applyeffect(st, actor, target, ab));
		return out;
	}

	acc := rulesmod->attackaccuracy(a.c, t.c, ab);
	if(rngmod->range(st.rng, 100) >= acc){
		e := ev(EVMISS, actor, target, 0, ab.name);
		logev(st, e);
		return e :: nil;
	}
	(dmg, iscrit) := rulesmod->attackdamagecrit(a.c, t.c, ab, st.rng);
	if(permille < 1000)
		dmg = max(1, dmg * permille / 1000);
	t.c.hp = max(0, t.c.hp - dmg);
	e := ev(EVDAMAGE, actor, target, dmg, ab.name);
	logev(st, e);
	out = appendel(out, e :: nil);
	if(iscrit){
		ce := ev(EVMESSAGE, actor, target, 0, "critical hit");
		logev(st, ce);
		out = appendel(out, ce :: nil);
	}
	# A draining art feeds the caster what it took.
	if(ab.effect != ""){
		de := datamod->findeffect(st.cat, ab.effect);
		if(de != nil && de.kind == Rules->DRAIN){
			mhp := rulesmod->charmaxhp(a.c);
			before := a.c.hp;
			a.c.hp += dmg;
			if(a.c.hp > mhp)
				a.c.hp = mhp;
			if(a.c.hp > before){
				evh := ev(EVHEAL, actor, actor,
					a.c.hp - before, a.c.name + " drains");
				logev(st, evh);
				out = appendel(out, evh :: nil);
			}
		}
	}
	if(t.c.hp <= 0){
		rulesmod->cleareffects(t.c);
		e = ev(EVDOWN, actor, target, 0, t.c.name);
		logev(st, e);
		out = appendel(out, e :: nil);
	}else{
		out = appendel(out, applyeffect(st, actor, target, ab));
		out = appendel(out, weaponproc(st, actor, target, ab));
	}
	return out;
}

numafter(s, p: string): int
{
	if(!hasprefix(s, p))
		return 0;
	return atoi(s[len p:]);
}

useitem(st: ref State, actor: int, a: ref Action): list of ref Event
{
	if(bagcount(st.bag, a.item) <= 0)
		return msg(st, "item not carried");
	it := datamod->finditem(st.cat, a.item);
	if(it == nil || it.use == "")
		return msg(st, "item cannot be used");
	u := st.units[actor];
	t := a.target;
	if(!unitok(st, t))
		return msg(st, "bad item target");
	tu := st.units[t];
	out: list of ref Event;

	if(hasprefix(it.use, "heal:")){
		if(tu.c.hp <= 0 || tu.side != u.side)
			return msg(st, "heal needs a living ally");
		tu.c.hp = min(rulesmod->charmaxhp(tu.c), tu.c.hp + numafter(it.use, "heal:"));
		out = ev(EVHEAL, actor, t, numafter(it.use, "heal:"), it.name) :: nil;
	}else if(hasprefix(it.use, "restore-magic:")){
		if(tu.c.hp <= 0 || tu.side != u.side)
			return msg(st, "restore needs a living ally");
		tu.c.magic = min(rulesmod->charmaxmagic(tu.c),
			tu.c.magic + numafter(it.use, "restore-magic:"));
		out = ev(EVRESOURCE, actor, t, numafter(it.use, "restore-magic:"), it.name) :: nil;
	}else if(hasprefix(it.use, "restore-psycho:")){
		if(tu.c.hp <= 0 || tu.side != u.side)
			return msg(st, "restore needs a living ally");
		tu.c.psycho = min(rulesmod->charmaxpsycho(tu.c),
			tu.c.psycho + numafter(it.use, "restore-psycho:"));
		out = ev(EVRESOURCE, actor, t, numafter(it.use, "restore-psycho:"), it.name) :: nil;
	}else if(it.use == "revive"){
		if(tu.c.hp > 0 || tu.side != u.side)
			return msg(st, "revive needs a downed ally");
		tu.c.hp = max(1, rulesmod->charmaxhp(tu.c) / 4);
		out = ev(EVHEAL, actor, t, tu.c.hp, it.name) :: nil;
	}else if(it.use == "cleanse"){
		if(tu.c.hp <= 0 || tu.side != u.side)
			return msg(st, "cleanse needs a living ally");
		rulesmod->cleareffects(tu.c);
		out = ev(EVEFFECT, actor, t, 0, "cleanse") :: nil;
	}else if(hasprefix(it.use, "bomb:")){
		if(tu.side == u.side || tu.c.hp <= 0)
			return msg(st, "bomb needs a living enemy");
		dmg := max(1, numafter(it.use, "bomb:") - rulesmod->defence(tu.c, "magic"));
		tu.c.hp = max(0, tu.c.hp - dmg);
		out = ev(EVDAMAGE, actor, t, dmg, it.name) :: nil;
		if(tu.c.hp <= 0){
			rulesmod->cleareffects(tu.c);
			out = appendel(out, ev(EVDOWN, actor, t, 0, tu.c.name) :: nil);
		}
	}else
		return msg(st, "unknown item use");

	bagremove(st.bag, a.item);
	e := ev(EVITEM, actor, t, 0, it.name);
	logev(st, e);
	out = appendel(e :: nil, out);
	for(l := out; l != nil; l = tl l)
		logev(st, hd l);
	return out;
}

# An empty psycho pool knocks the caster out: the pool is a
# mind, not a mana bar.  Two turns out cold, then guarding
# and rest bring it back.
maybeknockout(st: ref State, actor: int): list of ref Event
{
	u := st.units[actor];
	if(u == nil || u.c == nil || u.c.psycho > 0)
		return nil;
	e := datamod->findeffect(st.cat, "knockout");
	if(e != nil)
		rulesmod->addeffect(u.c, e);
	ev1 := ev(EVMESSAGE, actor, actor, 0, "knocked out");
	logev(st, ev1);
	return ev1 :: nil;
}

resolve(st: ref State, actor: int, a: ref Action): list of ref Event
{
	out := resolve0(st, actor, a);
	# A backlashed unit pays for acting, whatever it did.
	if(actor >= 0 && actor < len st.units &&
		st.units[actor] != nil && st.units[actor].c.hp > 0){
		dmg := rulesmod->backlash(st.units[actor].c);
		if(dmg > 0){
			u := st.units[actor];
			u.c.hp = max(0, u.c.hp - dmg);
			e := ev(EVDAMAGE, actor, actor, dmg, "backlash");
			logev(st, e);
			out = appendel(out, e :: nil);
			if(u.c.hp <= 0){
				rulesmod->cleareffects(u.c);
				e = ev(EVDOWN, actor, actor, 0, u.c.name);
				logev(st, e);
				out = appendel(out, e :: nil);
			}
		}
	}
	return out;
}

resolve0(st: ref State, actor: int, a: ref Action): list of ref Event
{
	u := st.units[actor];
	case a.kind {
	ATTACK =>
		ab := basicability(st, u.c);
		if(a.ability != ""){
			found := datamod->findability(st.cat, a.ability);
			if(found != nil)
				ab = found;
		}
		out := damageto(st, actor, a.target, ab);
		# The Wayfarer fights with two blades: a basic attack
		# is a main-hand strike and an off-hand strike at 55%,
		# each rolled on its own.  If the first blade drops
		# the target, the second finds another living foe.
		if(a.ability == "" && ab.class == "physical" &&
			rulesmod->classmatch("wayfarer", u.c.calling)){
			t2 := a.target;
			if(t2 < 0 || t2 >= len st.units ||
				st.units[t2] == nil || st.units[t2].c.hp <= 0){
				t2 = -1;
				for(i := 0; i < len st.units; i++){
					tu := st.units[i];
					if(tu != nil && tu.side != u.side &&
						tu.c.hp > 0){
						t2 = i;
						break;
					}
				}
			}
			if(t2 >= 0)
				out = appendel(out,
					damagetop(st, actor, t2, ab, 550));
		}
		return out;
	MAGIC =>
		ab := datamod->findability(st.cat, a.ability);
		if(ab == nil)
			return msg(st, "no such ability");
		u.c.magic = max(0, u.c.magic - ab.cost);
		if(ab.id == "soulfire-ruin")
			u.c.psycho = max(0, u.c.psycho - ab.cost);
		out := ev(EVRESOURCE, actor, actor, ab.cost, ab.name) :: nil;
		for(tlist := abilitytargets(st, actor, ab, a.target); len tlist > 0;
			tlist = tlist[1:]){
			t := tlist[0];
			out = appendel(out, damageto(st, actor, t, ab));
		}
		if(ab.id == "soulfire-ruin")
			out = appendel(out, maybeknockout(st, actor));
		return out;
	PSYCHO =>
		ab := datamod->findability(st.cat, a.ability);
		if(ab == nil)
			return msg(st, "no such ability");
		u.c.psycho = max(0, u.c.psycho - ab.cost);
		out := ev(EVRESOURCE, actor, actor, ab.cost, ab.name) :: nil;
		for(tlist := abilitytargets(st, actor, ab, a.target); len tlist > 0;
			tlist = tlist[1:]){
			t := tlist[0];
			out = appendel(out, damageto(st, actor, t, ab));
		}
		out = appendel(out, maybeknockout(st, actor));
		return out;
	ITEM =>
		return useitem(st, actor, a);
	GUARD =>
		u.c.guarding = 1;
		u.c.magic = min(rulesmod->charmaxmagic(u.c),
			u.c.magic + max(1, rulesmod->charmaxmagic(u.c) / 10));
		u.c.psycho = min(rulesmod->charmaxpsycho(u.c),
			u.c.psycho + max(1, rulesmod->charmaxpsycho(u.c) / 10));
		e := ev(EVGUARD, actor, actor, 0, "guard");
		logev(st, e);
		return e :: nil;
	FLEE =>
		return fleefrom(st, actor);
	}
	return msg(st, "unknown action");
}

fleefrom(st: ref State, actor: int): list of ref Event
{
	for(i := 0; i < len st.units; i++)
		if(st.units[i].side == ENEMY && st.units[i].boss)
			return msg(st, "the way is shut");
	ps := 0;
	pg := 0;
	pn := 0;
	es := 0;
	en := 0;
	for(i = 0; i < len st.units; i++){
		u := st.units[i];
		if(u.c.hp <= 0)
			continue;
		if(u.side == PARTY){
			ps += rulesmod->speed(effstats(u.c));
			pg += rulesmod->guile(effstats(u.c));
			pn++;
		}else{
			es += rulesmod->speed(effstats(u.c));
			en++;
		}
	}
	if(pn == 0 || en == 0)
		return msg(st, "cannot flee");
	ch := 40 + ps/pn - es/en + (pg/pn)/2;
	ch = rulesmod->clamp(ch, 10, 90);
	if(rngmod->range(st.rng, 100) < ch){
		st.result = FLED;
		e := ev(EVFLED, actor, -1, ch, "fled");
		logev(st, e);
		return e :: nil;
	}
	e := ev(EVMESSAGE, actor, -1, ch, "flee failed");
	logev(st, e);
	return e :: nil;
}

# ---- validation ---------------------------------------------------

validtarget(st: ref State, actor: int, target: int, want: int, allowdown: int): int
{
	if(!unitok(st, target))
		return 0;
	t := st.units[target];
	if(!allowdown && t.c.hp <= 0)
		return 0;
	if(want == PARTY)
		return t.side == PARTY;
	if(want == ENEMY)
		return t.side == ENEMY;
	return 1;
}

valid(st: ref State, a: ref Action): string
{
	inits();
	if(st == nil || a == nil)
		return "bad action";
	if(st.result != ONGOING)
		return "battle is over";
	actor := current(st);
	if(actor < 0)
		return "no turn";
	if(st.units[actor].side != PARTY)
		return "not the party's turn";
	case a.kind {
	ATTACK =>
		if(!validtarget(st, actor, a.target, ENEMY, 0))
			return "attack needs a living enemy";
	MAGIC or PSYCHO =>
		ab := datamod->findability(st.cat, a.ability);
		if(ab == nil)
			return "no such ability";
		want := "magic";
		if(a.kind == PSYCHO)
			want = "psycho";
		if(ab.class != want)
			return "wrong ability class";
		if(a.kind == MAGIC && st.units[actor].c.magic < ab.cost)
			return "not enough magic";
		if(a.kind == MAGIC && ab.id == "soulfire-ruin" && st.units[actor].c.psycho < ab.cost)
			return "not enough psycho";
		if(a.kind == PSYCHO && st.units[actor].c.psycho < ab.cost)
			return "not enough psycho";
		if(!rulesmod->canuse(st.units[actor].c, ab))
			return "ability locked";
		if(ab.target == "one" && !validtarget(st, actor, a.target, ENEMY, 0))
			return "ability needs a living enemy";
		if(ab.target == "ally" && !validtarget(st, actor, a.target, PARTY, 0))
			return "ability needs a living ally";
		if(ab.target == "ally-down" && !validtarget(st, actor, a.target, PARTY, 1))
			return "ability needs an ally";
	ITEM =>
		if(bagcount(st.bag, a.item) <= 0)
			return "item not carried";
		it := datamod->finditem(st.cat, a.item);
		if(it == nil || it.use == "")
			return "item cannot be used";
		if(hasprefix(it.use, "bomb:")){
			if(!validtarget(st, actor, a.target, ENEMY, 0))
				return "bomb needs a living enemy";
		}else if(it.use == "revive"){
			if(!validtarget(st, actor, a.target, PARTY, 1) ||
				st.units[a.target].c.hp > 0)
				return "revive needs a downed ally";
		}else{
			if(!validtarget(st, actor, a.target, PARTY, 0))
				return "item needs a living ally";
		}
	GUARD or FLEE =>
		;
	* =>
		return "unknown action";
	}
	return nil;
}

# ---- turns and AI ------------------------------------------------

act(st: ref State, a: ref Action): list of ref Event
{
	inits();
	if(st == nil)
		return nil;
	err := valid(st, a);
	if(err != nil)
		return msg(st, err);
	actor := current(st);
	(out, skipped) := begin(st, actor);
	if(skipped){
		rulesmod->expireeffects(st.units[actor].c);
		if(!checkend(st))
			advance(st);
		return out;
	}
	if(st.units[actor].c.hp <= 0){
		if(!checkend(st))
			advance(st);
		return out;
	}
	out = appendel(out, resolve(st, actor, a));
	rulesmod->expireeffects(st.units[actor].c);
	if(!checkend(st))
		advance(st);
	return out;
}

haseffectid(c: ref Rules->Character, id: string): int
{
	if(c == nil)
		return 0;
	for(l := c.effects; l != nil; l = tl l)
		if((hd l).id == id)
			return 1;
	return 0;
}

# An enemy fights with its whole set, not its first usable
# attack: open with an effect the target is not already
# carrying, ward yourself when hurt, and otherwise vary.
chooseability(st: ref State, actor: int): ref Rules->Ability
{
	u := st.units[actor];
	usable: list of ref Rules->Ability;
	for(l := u.abilities; l != nil; l = tl l){
		ab := datamod->findability(st.cat, hd l);
		if(ab == nil)
			continue;
		if(ab.class == "magic" && u.c.magic < ab.cost)
			continue;
		if(ab.class == "psycho" && u.c.psycho < ab.cost)
			continue;
		if(ab.class == "physical" && ab.cost != 0)
			continue;
		usable = ab :: usable;
	}
	if(usable == nil)
		return nil;
	# Ward yourself when hurt and not already warded.
	if(u.c.hp * 2 < rulesmod->charmaxhp(u.c) &&
		rngmod->range(st.rng, 100) < 60){
		for(l2 := usable; l2 != nil; l2 = tl l2){
			ab := hd l2;
			if((ab.target == "ally" || ab.target == "self") &&
				len ab.effect > 0 &&
				!haseffectid(u.c, ab.effect))
				return ab;
		}
	}
	# Prefer an effect the target does not already carry.
	opp := chooseopp(st, actor, u.target);
	if(opp >= 0 && rngmod->range(st.rng, 100) < 70){
		fresh: list of ref Rules->Ability;
		for(l3 := usable; l3 != nil; l3 = tl l3){
			ab := hd l3;
			if(len ab.effect > 0 && ab.target != "ally" &&
				ab.target != "self" &&
				ab.target != "all-allies" &&
				!haseffectid(st.units[opp].c, ab.effect))
				fresh = ab :: fresh;
		}
		if(fresh != nil){
			n := 0;
			for(l4 := fresh; l4 != nil; l4 = tl l4)
				n++;
			k := rngmod->range(st.rng, n);
			for(l5 := fresh; l5 != nil; l5 = tl l5){
				if(k == 0)
					return hd l5;
				k--;
			}
		}
	}
	# Otherwise vary among the offensive attacks.
	off: list of ref Rules->Ability;
	for(l6 := usable; l6 != nil; l6 = tl l6){
		ab := hd l6;
		if(ab.target != "ally" && ab.target != "self" &&
			ab.target != "all-allies")
			off = ab :: off;
	}
	if(off == nil)
		off = usable;
	n := 0;
	for(l7 := off; l7 != nil; l7 = tl l7)
		n++;
	k := rngmod->range(st.rng, n);
	for(l8 := off; l8 != nil; l8 = tl l8){
		if(k == 0)
			return hd l8;
		k--;
	}
	return hd off;
}

aichoose(st: ref State, actor: int): ref Action
{
	u := st.units[actor];
	r := rngmod->range(st.rng, 100);
	ab := chooseability(st, actor);
	kind := ATTACK;
	if(u.ai == "caster"){
		if(r < 60 && ab != nil)
			kind = abilitykind(ab);
		else if(r >= 90)
			kind = GUARD;
	}else if(u.ai == "skirmisher"){
		if(r >= 50 && r < 80 && ab != nil)
			kind = abilitykind(ab);
		else if(r >= 80)
			kind = GUARD;
	}else if(u.ai == "guardian"){
		if(u.c.hp * 2 < rulesmod->charmaxhp(u.c) && r < 30)
			kind = GUARD;
		else if(r >= 70 && ab != nil)
			kind = abilitykind(ab);
	}else{		# brute and unknown
		if(r >= 80 && ab != nil)
			kind = abilitykind(ab);
	}
	if(kind == GUARD)
		return ref Action(GUARD, "", "", actor);
	target := -1;
	abil := "";
	if(kind == ATTACK){
		target = chooseopp(st, actor, u.target);
		# A chosen physical ability (bite, cleave) is the attack;
		# otherwise the basic weapon/fist attack runs.
		if(ab != nil && ab.class == "physical")
			abil = ab.id;
	}else{
		case ab.target {
		"self" =>	target = actor;
		"ally" =>	target = chooseally(st, actor);
		"all-allies" =>	target = actor;
		"all-enemies" =>	target = actor;
		* =>	target = chooseopp(st, actor, u.target);
		}
		abil = ab.id;
	}
	if(target < 0)
		return ref Action(GUARD, "", "", actor);
	return ref Action(kind, abil, "", target);
}

abilitykind(ab: ref Rules->Ability): int
{
	if(ab == nil)
		return ATTACK;
	if(ab.class == "magic")
		return MAGIC;
	if(ab.class == "psycho")
		return PSYCHO;
	return ATTACK;
}

enemyact(st: ref State): list of ref Event
{
	inits();
	if(st == nil)
		return nil;
	actor := current(st);
	if(actor < 0 || st.units[actor].side != ENEMY)
		return msg(st, "not an enemy turn");
	(out, skipped) := begin(st, actor);
	if(skipped){
		rulesmod->expireeffects(st.units[actor].c);
		if(!checkend(st))
			advance(st);
		return out;
	}
	if(st.units[actor].c.hp <= 0){
		if(!checkend(st))
			advance(st);
		return out;
	}
	a := aichoose(st, actor);
	out = appendel(out, resolve(st, actor, a));
	rulesmod->expireeffects(st.units[actor].c);
	if(!checkend(st))
		advance(st);
	return out;
}
