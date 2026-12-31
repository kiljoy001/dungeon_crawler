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

# The lowest and highest level of the monsters a floor breeds: each floor
# down is two levels harder, whoever comes to it, and a party that has
# outgrown a floor finds it easy.
foelevels(depth: int): (int, int)
{
	mid := 1 + (max(1, depth) - 1) * 2;
	return (max(1, min(mid - 1, Rules->MAXLEVEL)), min(mid + 1, Rules->MAXLEVEL));
}

# Set by simulated fights so that a party of four in gear of its level
# wins about six in ten by plain attacks alone, and most by its skills.
MIGHT: con 28;			# points on every stat of the table's
MIGHTGROW: con 115;		# and hundredths of a point per level
LIFE: con 180;			# percent of the table's health
LIFEGROW: con 17;		# and percent per level
BOSSLIFE: con 420;		# the same for a boss, who fights alone
BOSSGROW: con 27;

# A few are each hardier than one of many, so a lone monster is a fight.
packlife := array[] of {100, 250, 160, 120, 100};

grown(e: ref Data->Enemy, level, count: int): ref Data->Enemy
{
	if(e == nil)
		return nil;
	n := max(0, level - 1);
	g := ref *e;
	g.level = n + 1;
	up := MIGHT + n * MIGHTGROW / 100;
	g.stats.physical += up;
	g.stats.agility += up;
	g.stats.willpower += up;
	g.stats.charisma += up;
	g.stats.intelligence += up;
	life := (LIFE + n * LIFEGROW) * packlife[max(1, min(count, 4))] / 100;
	if(e.boss)
		life = BOSSLIFE + n * BOSSGROW;
	g.hmin = e.hmin * life / 100;
	g.hmax = e.hmax * life / 100;
	g.hfixed = e.hfixed * life / 100;
	g.xp = e.xp * (2 + n) / 2;
	g.gmin = e.gmin * (10 + n) / 10;
	g.gmax = e.gmax * (10 + n) / 10;
	return g;
}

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
			m.c, m.abilities, "", "", "", 0, 0, 0, 0, "", 0,
			rulesmod->charmaxhp(m.c) / PRESENCE);
		k++;
	}
	for(i = 0; i < len enemies; i++){
		e := enemies[i];
		if(e == nil)
			continue;
		c := rulesmod->newcharacter(e.name, e.id, e.stats, "");
		c.level = max(1, e.level);
		c.hardy = 0;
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
			e.shape, e.back, 0);
		k++;
	}
	if(k != n){
		n = k;
		trim := array[n] of ref Combatant;
		for(i = 0; i < n; i++)
			trim[i] = units[i];
		units = trim;
	}
	formrows(units);
	st := ref State(units, nil, 0, 0, ONGOING, rng, cat, bag, 0, nil, nil, "", nil);
	newround(st);
	checkend(st);
	return st;
}

# Foes who would all stand behind have no one to stand behind: they
# hold the front.  Three or four with no rank between them make two
# rows, the last of them behind.
formrows(units: array of ref Combatant)
{
	n := 0;
	back := 0;
	for(i := 0; i < len units; i++)
		if(units[i].side == ENEMY){
			n++;
			back += units[i].back;
		}
	if(back > 0 && back < n)
		return;
	k := 0;
	for(i = 0; i < len units; i++)
		if(units[i].side == ENEMY)
			units[i].back = n >= 3 && k++ >= (n + 1) / 2;
}

covered(st: ref State, i: int): int
{
	if(!unitok(st, i) || !st.units[i].back)
		return 0;
	for(j := 0; j < len st.units; j++){
		u := st.units[j];
		if(u != nil && u.side == st.units[i].side && !u.back && u.c.hp > 0)
			return 1;
	}
	return 0;
}

# Steel and fists reach the front row; spells, mind arts, arrows,
# thrown boomerangs, and staves, wands and their like reach them all.  A
# skill reaches as far as the weapon it is done with.
reaches(st: ref State, actor: int, ability: string, target: int): int
{
	inits();
	if(!unitok(st, actor) || !unitok(st, target))
		return 0;
	if(st.units[actor].side == st.units[target].side || !covered(st, target))
		return 1;
	c := st.units[actor].c;
	ab: ref Rules->Ability;
	if(ability == "")
		ab = basicability(st, c);
	else
		ab = datamod->findability(st.cat, ability);
	it := datamod->finditem(st.cat, c.weapon);
	return ab == nil || (ab.class != "physical" && ab.arm == "") || weapontype(it) == "bow" ||
		thrown(it) || castfrom(it);
}

# What is not struck with but cast from where one stands, as it is drawn
# (WEAPONS, webgpu/moves.js), in whoever's hands.
castfrom(it: ref Rules->Item): int
{
	case weapontype(it) {
	"staff" or "wand" or "orb" or "beads" or "handbell" or "chime-staff" =>
		return 1;
	}
	return 0;
}

# Boomerangs: they fly along a whole row and back, and find the weak
# spot often, but no single blow of them is a great one.  Light or
# heavy, they can be thrown over the front row.
CRITMORE:	con 25;		# in a hundred, over the thrower's own
CRITMULT:	con 125;	# where others do 150 or 175
LIGHTSHARE:	con 1350;	# of the blow, to each it passes
HEAVYSHARE:	con 850;

thrown(it: ref Rules->Item): int
{
	wt := weapontype(it);
	return wt == "boomerang" || wt == "great-boomerang";
}

throwrow(st: ref State, actor, target: int, ab: ref Rules->Ability,
	it: ref Rules->Item): list of ref Event
{
	share := LIGHTSHARE;
	if(weapontype(it) == "great-boomerang")
		share = HEAVYSHARE;
	out: list of ref Event;
	row := 0;
	if(unitok(st, target))
		row = st.units[target].back;
	for(who := opposing(st, actor, 1); len who > 0; who = who[1:])
		if(st.units[who[0]].back == row)
			out = appendel(out, damagetop(st, actor, who[0], ab, share));
	return out;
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

# What a unit's blow is worth against the other side as it stands, in tenths
# of a point: its damage by its chance to land, over all who could be hit.
blowworth(st: ref State, i: int, ab: ref Rules->Ability): int
{
	u := st.units[i];
	opp := opposing(st, i, 1);
	if(ab == nil || len opp == 0)
		return 0;
	hit := struck(st, u.c, ab);
	n := 0;
	for(k := 0; k < len opp; k++)
		n += rulesmod->rawdamage(u.c, st.units[opp[k]].c, hit) *
			hitchance(st, i, opp[k], ab) / 10;
	# One that takes them all is worth the whole of it, and a row half.
	case ab.target {
	"all-enemies" =>	return n;
	"row" =>	return max(n / len opp, n / 2);
	}
	return n / len opp;
}

# What a unit's turn is worth: for a hero the mean of a plain blow and the best
# skill there is the power for, for a foe the mean of all it might do.
turnworth(st: ref State, i: int): int
{
	u := st.units[i];
	plain := blowworth(st, i, basicability(st, u.c));
	best := 0;
	sum := 0;
	n := 0;
	for(l := u.abilities; l != nil; l = tl l){
		ab := datamod->findability(st.cat, hd l);
		if(ab == nil || ab.power <= 0 ||
			ab.target == "ally" || ab.target == "self" || ab.target == "all-allies")
			continue;
		if(ab.class == "magic" && u.c.magic < ab.cost ||
			ab.class != "magic" && u.c.psycho < ab.cost)
			continue;
		if(u.side == PARTY && (!rulesmod->canuse(u.c, ab) || !armed(st, u.c, ab)))
			continue;
		w := blowworth(st, i, ab);
		best = max(best, w);
		sum += w;
		n++;
	}
	if(u.side == PARTY)
		return (plain + max(plain, best)) / 2;
	if(n == 0)
		return plain;
	return sum / n;
}

odds(st: ref State): int
{
	inits();
	if(st == nil)
		return 50;
	# A side is as strong as what it can take by what it deals; as its
	# members fall it deals less, so many weak ones count for less than one
	# as strong as them all.
	might := array[] of { 0.0, 0.0 };
	left := array[] of { 0, 0 };
	for(s := PARTY; s <= ENEMY; s++){
		n := hp := deals := 0;
		for(i := 0; i < len st.units; i++){
			u := st.units[i];
			if(u == nil || u.side != s || u.c == nil || u.c.hp <= 0)
				continue;
			n++;
			hp += u.c.hp;
			deals += turnworth(st, i);
		}
		left[s] = n;
		if(n > 0)
			might[s] = real hp * real deals * real (n + 1) / real (2 * n);
	}
	if(left[PARTY] > 0 && left[ENEMY] == 0)
		return 100;
	if(left[PARTY] == 0 && left[ENEMY] > 0)
		return 0;
	if(might[PARTY] + might[ENEMY] <= 0.0)
		return 50;
	return int (100.0 * might[PARTY] / (might[PARTY] + might[ENEMY]));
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

# How soon a unit acts.  The might every foe is given makes it hard to beat and
# not quick: without it a cave rat would outrun a wayfarer.  What it gains with
# its level counts, as a hero's own points do.
turnspeed(st: ref State, u: ref Combatant): int
{
	return rulesmod->speed(ownstats(st, u));
}

# A unit's stats with a foe's might taken from the two that make it quick.
ownstats(st: ref State, u: ref Combatant): Rules->Stats
{
	s := effstats(u.c);
	if(u.side == ENEMY){
		e := datamod->findenemy(st.cat, u.c.calling);
		if(e != nil && u.c.stats.agility >= e.stats.agility + MIGHT &&
			u.c.stats.charisma >= e.stats.charisma + MIGHT){
			s.agility -= MIGHT;
			s.charisma -= MIGHT;
		}
	}
	return s;
}

# The chance in a hundred that a unit's act hits another.  A foe's blow is
# dodged by agility against the foe's own, without its might: each point the
# hero has over it is a point more, up to DODGEMOST.
DODGEMOST: con 60;

aimed(st: ref State, actor, target: int, ab: ref Rules->Ability): int
{
	inits();
	a := st.units[actor];
	t := st.units[target];
	if(a.side != ENEMY || t.side != PARTY || ab == nil || ab.class != "physical")
		return rulesmod->attackaccuracy(a.c, t.c, ab);
	base := ab.accuracy;
	if(base <= 0)
		base = 90;
	edge := rulesmod->effective_stat(t.c, Rules->AGI) - ownstats(st, a).agility;
	if(edge < 0)
		edge /= 2;
	return rulesmod->clamp(base - edge, 100 - DODGEMOST, 98);
}

# Whoever is enervated misses more, with whatever they attack: it comes off
# last, below even what the nimblest dodge.
MISSMOST:	con 90;

hitchance(st: ref State, actor, target: int, ab: ref Rules->Ability): int
{
	inits();
	n := aimed(st, actor, target, ab);
	off := rulesmod->unsteady(st.units[actor].c);
	# What is in the wall is hard to hit by anything but fire.
	if(ab == nil || ab.effect != "sear")
		off += rulesmod->unseen(st.units[target].c);
	if(off > 0)
		n = max(100 - MISSMOST, n - off);
	return n;
}

# A foe takes the first move of a fight from the party only by being more
# than this many hundredths as fast as its fastest hero.
AMBUSH: con 150;

# The first move of a fight is the fastest hero's, unless a foe is far too
# fast for them; everyone after goes by speed.
openfirst(st: ref State, idx: array of int, n: int, initv: array of int)
{
	h := 0;
	while(h < n && st.units[idx[h]].side != PARTY)
		h++;
	if(h == 0 || h >= n || initv[idx[0]] * 100 > initv[idx[h]] * AMBUSH)
		return;
	first := idx[h];
	for(; h > 0; h--)
		idx[h] = idx[h-1];
	idx[0] = first;
}

# The order is by speed alone, which is by stats alone: no dice.
newround(st: ref State)
{
	for(k := 0; k < len st.units; k++)
		if(st.units[k] != nil)
			st.units[k].threat = st.units[k].threat * FADE / 100;
	n := 0;
	idx := array[len st.units] of int;
	initv := array[len st.units] of int;
	for(i := 0; i < len st.units; i++){
		u := st.units[i];
		if(u != nil && u.c != nil && u.c.hp > 0){
			initv[i] = turnspeed(st, u);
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
	if(st.round == 0)
		openfirst(st, idx, n, initv);
	st.order = array[n] of int;
	for(i = 0; i < n; i++)
		st.order[i] = idx[i];
	st.turn = 0;
	st.round++;
}

# ---- turn beginning and ending -----------------------------------

# What a wound or a burn that lasts takes each turn: its own magnitude, or
# DOTSHARE hundredths of the whole health if that is more, a boss's half that.
DOTSHARE: con 5;

ailing(st: ref State, u: ref Combatant): (int, string)
{
	total := 0;
	name := "";
	for(el := u.c.effects; el != nil; el = tl el){
		a := hd el;
		if(a.kind != Rules->DOT)
			continue;
		n := u.maxhp * DOTSHARE / 100;
		if(u.boss)
			n /= 2;
		total += max(a.magnitude, n);
		e := datamod->findeffect(st.cat, a.id);
		if(name == "" && e != nil)
			name = e.name;
	}
	return (total, name);
}

begin(st: ref State, i: int): (list of ref Event, int)
{
	out: list of ref Event;
	u := st.units[i];
	c := u.c;
	c.guarding = 0;
	(dmg, ail) := ailing(st, u);
	if(dmg > 0){
		c.hp = max(0, c.hp - dmg);
		e := ev(EVDAMAGE, i, i, dmg, ail);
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
	# No one gets up after a fight, so one that leaves no hero
	# standing is lost, whatever became of the foes.
	if(pa == 0){
		st.result = DEFEAT;
		e := ev(EVDEFEAT, -1, -1, 0, "the party is down");
		logev(st, e);
		return 1;
	}
	if(ea == 0){
		victory(st);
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

# Foes mind who hurts them and who heals: a hero's threat is the damage it has
# dealt and half the healing it has done, fading every round, and counts for
# more the sturdier the hero is.  A foe goes by its own habit HABIT times in a
# hundred and by threat the rest.  The sturdiest hero standing, on guard,
# steps in front of the others and draws DRAW blows in a hundred.
# Every hero walks in with a PRESENCE-th of its full health as threat, so the
# first to strike is not the only one minded.
HABIT: con 50;
DRAW: con 60;
FADE: con 75;
PRESENCE: con 4;

mind(u: ref Combatant): int
{
	p := effstats(u.c).physical;
	return u.threat * p * p;
}

minded(st: ref State, i: int): int
{
	inits();
	if(!unitok(st, i) || st.units[i].side != PARTY || st.units[i].c.hp <= 0)
		return 0;
	total := 0;
	for(who := sameside(st, i, 1); len who > 0; who = who[1:])
		total += mind(st.units[who[0]]) / 100;
	if(total <= 0)
		return 0;
	return mind(st.units[i]) / total;
}

# Whom a foe goes for.
choosehero(st: ref State, actor: int, rule: string): int
{
	cands := opposing(st, actor, 1);
	if(len cands == 0)
		return -1;
	stout := cands[0];
	total := 0;
	for(i := 0; i < len cands; i++){
		if(effstats(st.units[cands[i]].c).physical > effstats(st.units[stout].c).physical)
			stout = cands[i];
		total += mind(st.units[cands[i]]);
	}
	if(st.units[stout].c.guarding && rngmod->range(st.rng, 100) < DRAW)
		return stout;
	if(total > 0 && rngmod->range(st.rng, 100) >= HABIT){
		r := rngmod->range(st.rng, total);
		for(i = 0; i < len cands; i++){
			r -= mind(st.units[cands[i]]);
			if(r < 0)
				return cands[i];
		}
	}
	return chooseopp(st, actor, rule);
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

# The living who stand in the target's row, on its side.
rowof(st: ref State, target: int): array of int
{
	if(!unitok(st, target))
		return array[0] of int;
	out := array[0] of int;
	row := st.units[target].back;
	for(who := sameside(st, target, 1); len who > 0; who = who[1:])
		if(st.units[who[0]].back == row)
			out = appendint(out, who[0]);
	return out;
}

abilitytargets(st: ref State, actor: int, ab: ref Rules->Ability, target: int): array of int
{
	case ab.target {
	"self" =>	return array[1] of { * => actor };
	"all-enemies" =>	return opposing(st, actor, 1);
	"all-allies" =>	return sameside(st, actor, 1);
	"row" =>	return rowof(st, target);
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

worn(cat: ref Data->Catalog, c: ref Rules->Character): string
{
	inits();
	s := "";
	for(l := c.armor :: c.helm :: c.gloves :: c.boots :: nil; l != nil; l = tl l){
		s += "/";
		it := datamod->finditem(cat, hd l);
		if(it == nil)
			continue;
		if(!it.generated){
			s += it.id;
			continue;
		}
		# A found thing keeps the name of what it is among its others.
		like: ref Rules->Item;
		for(il := cat.items; il != nil; il = tl il){
			b := hd il;
			if(!b.generated && b.slot == it.slot && within(it.name, b.name) &&
				(like == nil || len b.name > len like.name))
				like = b;
		}
		if(like != nil)
			s += like.id + "*" + it.rarity;
	}
	return s;
}

within(s, t: string): int
{
	for(i := 0; i + len t <= len s; i++)
		if(s[i:i + len t] == t)
			return 1;
	return 0;
}

# What a weapon leaves behind, and how often: blades open
# bleeding, blunt force stuns, axes maim the health cap,
# and fire weapons burn.  (effect id, percent chance)
weaponstatus(it: ref Rules->Item): (string, int)
{
	if(it == nil)
		return ("", 0);
	if(it.wtype == "orb" || (it.wtype == "staff" && it.stat == "intelligence"))
		return ("sear", 25);
	case weapontype(it) {
	"bell-mace" =>
		return ("fear", 100);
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
	}else if(burns(rulesmod->firstform(st.cat.abilities, ab).id)){
		eid = "sear";
		chance = 30;
	}
	if(eid == "" || haseffectid(st.units[target].c, eid))
		return nil;
	if(rngmod->range(st.rng, 100) >= chance)
		return nil;
	tmp := ref Rules->Ability("", "", ab.class, ab.stat, "one",
		eid, "", 0, 0, 0, 100, nil, "", "battle", "", "");
	out := applyeffect(st, actor, target, tmp);
	# A fresh maim clamps health to the cut cap at once.
	tc := st.units[target].c;
	if(eid == "maimed" && tc.hp > rulesmod->charmaxhp(tc))
		tc.hp = rulesmod->charmaxhp(tc);
	return out;
}

# The weapon a skill is struck with, if the hero holds one of its kind.
heldarm(st: ref State, c: ref Rules->Character, ab: ref Rules->Ability): ref Rules->Item
{
	if(ab == nil || ab.arm == "" || c == nil)
		return nil;
	it := datamod->finditem(st.cat, c.weapon);
	if(weapontype(it) != ab.arm)
		return nil;
	return it;
}

armed(st: ref State, c: ref Rules->Character, ab: ref Rules->Ability): int
{
	inits();
	return ab == nil || ab.arm == "" || heldarm(st, c, ab) != nil;
}

# A skill struck with a weapon adds the weapon's power to its own, and
# takes from physical the same share as from the caster's own stat.
struck(st: ref State, c: ref Rules->Character, ab: ref Rules->Ability): ref Rules->Ability
{
	it := heldarm(st, c, ab);
	if(it == nil)
		return ab;
	ab = ref *ab;
	ab.power += it.power + rulesmod->effective_stat(c, Rules->PHY) * ab.scale / 100;
	return ab;
}

# What a mender's censer gives back when it does, in hundredths of their
# whole magic.
CENSERBACK: con 6;
# And of a fighter's whole psycho in a plain blow that hits.
SECONDWIND: con 6;

# Whether an act of the hero's is a blow of a mender's censer.
censing(st: ref State, c: ref Rules->Character, ab: ref Rules->Ability): int
{
	return (ab.id == "" || ab.arm == "censer") && classis(c, "mender") &&
		weapontype(datamod->finditem(st.cat, c.weapon)) == "censer";
}

# Whether a censer's smoke has a thing in it.
holds(it: ref Rules->Item, what: string): int
{
	if(it == nil)
		return 0;
	for(l := splitspace(it.smoke); l != nil; l = tl l)
		if(hd l == what)
			return 1;
	return 0;
}

# The smoke of a censer on a foe it hit: a burn or a poison, as it has them,
# always tried with a skill and one time in four with a plain swing.
smoke(st: ref State, actor, target: int, ab: ref Rules->Ability): list of ref Event
{
	it := datamod->finditem(st.cat, st.units[actor].c.weapon);
	eid := "";
	if(holds(it, "sear"))
		eid = "sear";
	if(holds(it, "poison") && (eid == "" || rngmod->range(st.rng, 100) < 50))
		eid = "poison";
	if(eid == "" || (ab.id == "" && rngmod->range(st.rng, 100) >= 25))
		return nil;
	return applyeffect(st, actor, target, ref Rules->Ability("", "", ab.class, ab.stat,
		"one", eid, "", 0, 0, 0, 100, nil, "", "battle", "", ""));
}

# What an act gives back when it hit: magic, if the censer has that in it, and
# psycho for a fighter's plain blow, which is what their strikes are paid with.
breathe(st: ref State, actor: int, ab: ref Rules->Ability, done: list of ref Event): list of ref Event
{
	c := st.units[actor].c;
	fights := st.units[actor].side == PARTY && ab.id == "" &&
		(classis(c, "warden") || classis(c, "wayfarer"));
	if(!fights && (!censing(st, c, ab) || !holds(datamod->finditem(st.cat, c.weapon), "magic")))
		return nil;
	hit := 0;
	for(; done != nil; done = tl done){
		e := hd done;
		if(e.kind == EVDAMAGE && e.actor == actor && e.target != actor)
			hit = 1;
	}
	if(!hit)
		return nil;
	what := " MP";
	n: int;
	if(fights){
		most := rulesmod->charmaxpsycho(c);
		n = min(most - c.psycho, max(1, most * SECONDWIND / 100));
		what = " PP";
	}else{
		most := rulesmod->charmaxmagic(c);
		n = min(most - c.magic, max(1, most * CENSERBACK / 100));
	}
	if(n <= 0)
		return nil;
	if(fights)
		c.psycho += n;
	else
		c.magic += n;
	e := ev(EVMESSAGE, actor, actor, n, "+" + string n + what);
	logev(st, e);
	return e :: nil;
}

burns(id: string): int
{
	return id == "ember-lance" || id == "cinder-burst" || id == "soulfire-ruin";
}

# Soulfire is fed from both pools.
bothpools(cat: ref Data->Catalog, ab: ref Rules->Ability): int
{
	inits();
	return ab != nil && cat != nil &&
		rulesmod->firstform(cat.abilities, ab).id == "soulfire-ruin";
}

gives(cat: ref Data->Catalog, ab: ref Rules->Ability): ref Rules->Effect
{
	inits();
	if(ab == nil || ab.effect == "")
		return nil;
	e := datamod->findeffect(cat, ab.effect);
	if(e == nil || e.kind != Rules->GIVE)
		return nil;
	return e;
}

cures(cat: ref Data->Catalog, ab: ref Rules->Ability): int
{
	if(ab == nil || ab.effect == "")
		return 0;
	e := datamod->findeffect(cat, ab.effect);
	return e != nil && e.kind == Rules->CURE;
}

# Whether any of those it would reach is losing health turn by turn.
curable(st: ref State, actor: int, ab: ref Rules->Ability, target: int): int
{
	for(i := 0; i < len st.units; i++){
		u := st.units[i];
		if(u.side == st.units[actor].side && u.c.hp > 0 &&
			(ab.target == "all-allies" || i == target) && rulesmod->tickeffects(u.c) > 0)
			return 1;
	}
	return 0;
}

# One hero raises another with health of their own.
give(st: ref State, actor, target: int, e: ref Rules->Effect): list of ref Event
{
	a := st.units[actor];
	t := st.units[target];
	if(a.side != t.side || t.c.hp > 0)
		return nil;
	n := rulesmod->giveamount(a.c, t.c, e);
	if(n <= 0)
		return nil;
	a.c.hp -= n;
	t.c.hp = n;
	out := ev(EVDAMAGE, actor, actor, n, "gives health") ::
		ev(EVHEAL, actor, target, n, t.c.name + " +" + string n + " HP") :: nil;
	for(l := out; l != nil; l = tl l)
		logev(st, hd l);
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
			wt == "spear" || wt == "great-boomerang";
	if(classis(c, "wayfarer"))
		return wt == "knives" || wt == "rapier" || wt == "bow" ||
			wt == "boomerang";
	if(classis(c, "arcwright"))
		return wt == "staff" || wt == "wand" || wt == "orb" || wt == "blade";
	if(classis(c, "cantor"))
		return wt == "handbell" || wt == "chime-staff" || wt == "bell-mace";
	if(classis(c, "mender"))
		return wt == "staff" || wt == "scalpel" || wt == "beads" || wt == "censer";
	return 0;
}

basicability(st: ref State, c: ref Rules->Character): ref Rules->Ability
{
	return basic(st.cat, c);
}

basic(cat: ref Data->Catalog, c: ref Rules->Character): ref Rules->Ability
{
	inits();
	it := datamod->finditem(cat, c.weapon);
	prof := proficient(c, it);
	# A caster's own arm: struck with, not cast through.
	if(prof && it.power > 0 && ((classis(c, "arcwright") && it.wtype == "blade") ||
		(classis(c, "cantor") && it.wtype == "bell-mace") ||
		(classis(c, "mender") && it.wtype == "censer")))
		return ref Rules->Ability("", it.name, "physical", "physical", "one",
			"", "", it.power + 2, it.scale + 10, 0, 92, nil, "", "battle", "", "");
	if(classis(c, "arcwright")){
		if(it != nil && prof)
			return ref Rules->Ability("", it.name, "magic", "intelligence", "one",
				"", "", 5 + it.power / 2, it.scale + 10, 0, 92, nil, "", "battle", "", "");
		return ref Rules->Ability("", "Arc spark", "magic", "intelligence", "one",
			"", "", 5, 55, 0, 92, nil, "", "battle", "", "");
	}
	if(classis(c, "cantor")){
		if(it != nil && prof)
			return ref Rules->Ability("", it.name, "psycho", "charisma", "one",
				"", "", 4 + it.power / 2, it.scale + 10, 0, 92, nil, "", "battle", "", "");
		return ref Rules->Ability("", "Toll spark", "psycho", "charisma", "one",
			"", "", 4, 45, 0, 92, nil, "", "battle", "", "");
	}
	if(it == nil || it.power <= 0){
		if(classis(c, "warden"))
			return ref Rules->Ability("", "heavy strike", "physical", "physical", "one",
				"", "", 6, 70, 0, 90, nil, "", "battle", "", "");
		if(classis(c, "wayfarer"))
			return ref Rules->Ability("", "quick feint", "physical", "agility", "one",
				"", "", 4, 50, 0, 94, nil, "", "battle", "", "");
		return ref Rules->Ability("", "fists", "physical", "physical", "one",
			"", "", 1, 40, 0, 90, nil, "", "battle", "", "");
	}
	if(!prof)
		return ref Rules->Ability("", it.name, "physical", it.stat, "one",
			"", "", it.power * 3 / 4, it.scale * 3 / 4, 0, 86, nil, "", "battle", "", "");
	if(classis(c, "warden"))
		return ref Rules->Ability("", it.name, "physical", "physical", "one",
			"", "", it.power + 4, it.scale + 25, 0, 90, nil, "", "battle", "", "");
	if(classis(c, "wayfarer"))
		return ref Rules->Ability("", it.name, "physical", "agility", "one",
			"", "", it.power + 1, it.scale + 5, 0, 94, nil, "", "battle", "", "");
	# Mender and any other calling: trained hands, modest bonus.
	return ref Rules->Ability("", it.name, "physical", it.stat, "one",
		"", "", it.power + 2, it.scale + 10, 0, 92, nil, "", "battle", "", "");
}

applyeffect(st: ref State, actor: int, target: int, ab: ref Rules->Ability): list of ref Event
{
	if(ab.effect == "")
		return nil;
	e := datamod->findeffect(st.cat, ab.effect);
	if(e == nil)
		return nil;
	if(e.kind == Rules->DRAIN || e.kind == Rules->GIVE)
		return nil;	# instant, handled with the damage
	if(e.kind == Rules->CURE){
		if(st.units[actor].side != st.units[target].side || rulesmod->cure(st.units[target].c) == 0)
			return nil;
		st.units[actor].threat += rulesmod->charmaxhp(st.units[target].c) / 10;
		cv := ev(EVEFFECT, actor, target, 0, e.id);
		logev(st, cv);
		return cv :: nil;
	}
	statv := 0;
	i := rulesmod->statindex(ab.stat);
	if(i >= 0)
		statv = rulesmod->effective_stat(st.units[actor].c, i);
	ch := rulesmod->effectchance(e, statv, st.units[target].c);
	# A friend's help is not resisted.
	if(st.units[actor].side == st.units[target].side)
		ch = 100;
	if(ch < 100 && rngmod->range(st.rng, 100) >= ch){
		evv := ev(EVMESSAGE, actor, target, 0, "resisted");
		logev(st, evv);
		return evv :: nil;
	}
	if(e.kind == Rules->BACKFIRE){
		e = ref *e;
		e.magnitude = rulesmod->backlashshare(e, st.units[actor].c, st.units[target].c);
	}
	if(e.kind == Rules->WARD && actor == target){
		# The turn it is cast in, which is about to end, is not one of its own.
		e = ref *e;
		e.turns++;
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
	if((ge := gives(st.cat, ab)) != nil)
		return give(st, actor, target, ge);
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
			heal := max(1, ab.power + (statv * ab.scale) / 100);
			great := 0;
			if(a.side == PARTY){
				heal = rulesmod->healamount(a.c, t.c, ab);
				if(rngmod->range(st.rng, 100) < rulesmod->healcrit(a.c, ab)){
					great = 1;
					heal = heal * 3 / 2;
				}
			}
			mhp := rulesmod->charmaxhp(t.c);
			before := t.c.hp;
			t.c.hp += heal;
			if(t.c.hp > mhp)
				t.c.hp = mhp;
			gained := t.c.hp - before;
			if(gained > 0){
				a.threat += gained / 2;
				evh := ev(EVHEAL, actor, target, gained, t.c.name + " +" + string gained + " HP");
				logev(st, evh);
				out = appendel(out, evh :: nil);
				if(great){
					ce := ev(EVMESSAGE, actor, target, 0, "critical heal");
					logev(st, ce);
					out = appendel(out, ce :: nil);
				}
			}
		}
		out = appendel(out, applyeffect(st, actor, target, ab));
		return out;
	}

	acc := hitchance(st, actor, target, ab);
	if(rngmod->range(st.rng, 100) >= acc){
		e := ev(EVMISS, actor, target, 0, ab.name);
		logev(st, e);
		return e :: nil;
	}
	more := 0;
	mult := 0;
	if(ab.id == "" && thrown(datamod->finditem(st.cat, a.c.weapon))){
		more = CRITMORE;
		mult = CRITMULT;
	}
	(dmg, iscrit) := rulesmod->attackdamagewith(a.c, t.c, struck(st, a.c, ab), st.rng, more, mult);
	if(permille != 1000)
		dmg = max(1, dmg * permille / 1000);
	# A foe's spell or technique, whatever it pays for, is shrugged off in part.
	if(a.side == ENEMY && t.side == PARTY && ab.id != "" && ab.cost > 0)
		dmg = max(1, dmg * (100 - rulesmod->resolve(effstats(t.c))) / 100);
	t.c.hp = max(0, t.c.hp - dmg);
	a.threat += dmg;
	e := ev(EVDAMAGE, actor, target, dmg, ab.name);
	logev(st, e);
	out = appendel(out, e :: nil);
	if(ab.effect == "sear" && rulesmod->reveal(t.c)){
		le := ev(EVMESSAGE, actor, target, 0, "out of the wall");
		logev(st, le);
		out = appendel(out, le :: nil);
	}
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
	}else if(censing(st, a.c, ab))
		out = appendel(out, smoke(st, actor, target, ab));
	else{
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
	}else if((up := rulesmod->raising(it.use)) > 0){
		if(tu.c.hp > 0 || tu.side != u.side)
			return msg(st, "revive needs a downed ally");
		tu.c.hp = max(1, rulesmod->charmaxhp(tu.c) * up / 100);
		out = ev(EVHEAL, actor, t, tu.c.hp, it.name) :: nil;
	}else if(hasprefix(it.use, "drink:")){
		if(tu.c.hp <= 0 || tu.side != u.side)
			return msg(st, "a drink needs a living ally");
		(mp, pp, after) := rulesmod->pour(it.use);
		tu.c.magic = min(rulesmod->charmaxmagic(tu.c), tu.c.magic + mp);
		tu.c.psycho = min(rulesmod->charmaxpsycho(tu.c), tu.c.psycho + pp);
		out = ev(EVRESOURCE, actor, t, mp + pp, it.name) :: nil;
		for(; after != nil; after = tl after)
			if((de := datamod->findeffect(st.cat, hd after)) != nil){
				rulesmod->addeffect(tu.c, de);
				out = appendel(out, ev(EVEFFECT, actor, t, de.turns, de.id) :: nil);
			}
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
		dmg := rulesmod->backlash(st.units[actor].c, st.units[actor].maxhp);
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
			if(found != nil){
				ab = found;
				# A strike of the body is paid for from the same pool as
				# the mind's, but nobody faints of it.
				u.c.psycho = max(0, u.c.psycho - ab.cost);
			}
		}
		if(ab.target == "all-enemies"){
			# Everyone the blow can reach as it begins.
			out: list of ref Event;
			who := opposing(st, actor, 1);
			can := array[len who] of int;
			for(i := 0; i < len who; i++)
				can[i] = reaches(st, actor, a.ability, who[i]);
			for(i = 0; i < len who; i++)
				if(can[i])
					out = appendel(out, damageto(st, actor, who[i], ab));
			return out;
		}
		it := datamod->finditem(st.cat, u.c.weapon);
		if(ab.id == "" && thrown(it))
{
			flew := throwrow(st, actor, a.target, ab, it);
			return appendel(flew, breathe(st, actor, ab, flew));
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
						tu.c.hp > 0 && reaches(st, actor, "", i)){
						t2 = i;
						break;
					}
				}
			}
			if(t2 >= 0)
				out = appendel(out,
					damagetop(st, actor, t2, ab, 550));
		}
		out = appendel(out, breathe(st, actor, ab, out));
		return out;
	MAGIC =>
		ab := datamod->findability(st.cat, a.ability);
		if(ab == nil)
			return msg(st, "no such ability");
		u.c.magic = max(0, u.c.magic - ab.cost);
		if(bothpools(st.cat, ab))
			u.c.psycho = max(0, u.c.psycho - ab.cost);
		out := ev(EVRESOURCE, actor, actor, ab.cost, ab.name) :: nil;
		for(tlist := abilitytargets(st, actor, ab, a.target); len tlist > 0;
			tlist = tlist[1:]){
			t := tlist[0];
			out = appendel(out, damageto(st, actor, t, ab));
		}
		if(bothpools(st.cat, ab))
			out = appendel(out, maybeknockout(st, actor));
		out = appendel(out, breathe(st, actor, ab, out));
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

hasid(l: list of string, id: string): int
{
	for(; l != nil; l = tl l)
		if(hd l == id)
			return 1;
	return 0;
}

lineof(st: ref State, id: string): string
{
	ab := datamod->findability(st.cat, id);
	if(ab == nil)
		return "";
	return rulesmod->firstform(st.cat.abilities, ab).id;
}

powerof(st: ref State, id: string): int
{
	ab := datamod->findability(st.cat, id);
	if(ab == nil)
		return 0;
	return ab.power;
}

# The parts not yet had, found in the chain, each from a hero of its own:
# their power together, or -1 if one is wanting.
chained(st: ref State, parts: array of list of string, had, who: int): int
{
	all := 1;
	for(i := 0; i < len parts; i++)
		if(!(had & (1 << i))){
			all = 0;
			for(l := st.chain; l != nil; l = tl l){
				(u, id) := hd l;
				if(who & (1 << u) || !hasid(parts[i], lineof(st, id)))
					continue;
				p := chained(st, parts, had | (1 << i), who | (1 << u));
				if(p >= 0)
					return p + powerof(st, id);
			}
		}
	if(all)
		return 0;
	return -1;
}

findcombo(st: ref State, actor: int, ability: string): (ref Data->Combo, int)
{
	if(st == nil || st.chain == nil || ability == "" || !unitok(st, actor) ||
		st.units[actor].side != PARTY)
		return (nil, 0);
	line := lineof(st, ability);
	for(l := st.cat.combos; l != nil; l = tl l){
		c := hd l;
		for(i := 0; i < len c.parts; i++){
			if(!hasid(c.parts[i], line))
				continue;
			p := chained(st, c.parts, 1 << i, 1 << actor);
			if(p >= 0)
				return (c, p + powerof(st, ability));
		}
	}
	return (nil, 0);
}

comboof(st: ref State, actor: int, ability: string): ref Data->Combo
{
	inits();
	(c, nil) := findcombo(st, actor, ability);
	return c;
}

# Whose skills made a combination, in the order they used them: the latest of
# each that had a part in it, and the one who completed it.
partners(st: ref State, c: ref Data->Combo, actor: int): list of int
{
	out := actor :: nil;
	need := len c.parts - 1;
	for(l := st.chain; l != nil && need > 0; l = tl l){
		(u, id) := hd l;
		seen := 0;
		for(o := out; o != nil; o = tl o)
			if(hd o == u)
				seen = 1;
		part := 0;
		for(i := 0; i < len c.parts; i++)
			if(hasid(c.parts[i], lineof(st, id)))
				part = 1;
		if(!seen && part){
			out = u :: out;
			need--;
		}
	}
	return out;
}

# The joint blow, struck by whoever completed it, with the stat of the
# skill that did.  It takes the chain with it.
joint(st: ref State, actor: int, a: ref Action): list of ref Event
{
	if(a.ability == "")
		return nil;
	(c, power) := findcombo(st, actor, a.ability);
	if(c == nil){
		st.chain = (actor, a.ability) :: st.chain;
		return nil;
	}
	ab := datamod->findability(st.cat, a.ability);
	class := ab.class;
	cj := ref Rules->Ability(c.id, c.name, class, ab.stat, c.target, c.effect,
		c.text, max(1, power * c.power / 100), max(50, ab.scale), 0, 100,
		nil, "", "battle", "", "");
	who := opposing(st, actor, 1);
	if(c.target == "all-allies")
		who = sameside(st, actor, 1);
	else if(c.target == "one" && len who > 0){
		t := who[0];
		if(unitok(st, a.target) && st.units[a.target].side != PARTY &&
			st.units[a.target].c.hp > 0)
			t = a.target;
		who = array[1] of { t };
	}
	if(len who == 0)
		return nil;
	st.combo = c.id;
	st.met = partners(st, c, actor);
	st.chain = nil;
	e := ev(EVMESSAGE, actor, actor, 0, c.name);
	logev(st, e);
	out := e :: nil;
	for(i := 0; i < len who; i++)
		out = appendel(out, damageto(st, actor, who[i], cj));
	return out;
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
		if(a.ability != ""){
			sk := datamod->findability(st.cat, a.ability);
			if(sk != nil && sk.requires != nil && !rulesmod->canuse(st.units[actor].c, sk))
				return "ability locked";
			if(sk != nil && st.units[actor].c.psycho < sk.cost)
				return "not enough psycho";
			if(sk != nil && sk.target == "all-enemies")
				return nil;
		}
		if(!validtarget(st, actor, a.target, ENEMY, 0))
			return "attack needs a living enemy";
		if(!reaches(st, actor, a.ability, a.target))
			return "the front row is in the way";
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
		if(a.kind == MAGIC && bothpools(st.cat, ab) && st.units[actor].c.psycho < ab.cost)
			return "not enough psycho";
		if(a.kind == PSYCHO && st.units[actor].c.psycho < ab.cost)
			return "not enough psycho";
		if(!rulesmod->canuse(st.units[actor].c, ab))
			return "ability locked";
		if(!armed(st, st.units[actor].c, ab))
			return "needs a " + ab.arm + " in hand";
		if((ab.target == "one" || ab.target == "row") && !validtarget(st, actor, a.target, ENEMY, 0))
			return "ability needs a living enemy";
		if(ab.arm != "" && !reaches(st, actor, ab.id, a.target))
			return "the front row is in the way";
		if(ab.target == "ally" && !validtarget(st, actor, a.target, PARTY, 0))
			return "ability needs a living ally";
		if(ab.target == "ally-down" && !validtarget(st, actor, a.target, PARTY, 1))
			return "ability needs an ally";
		if(cures(st.cat, ab) && !curable(st, actor, ab, a.target))
			return "nobody burns, bleeds or is poisoned";
		if(gives(st.cat, ab) != nil){
			if(st.units[a.target].c.hp > 0)
				return "ability needs a downed ally";
			if(st.units[actor].c.hp < 2)
				return "not enough health";
		}
	ITEM =>
		if(bagcount(st.bag, a.item) <= 0)
			return "item not carried";
		it := datamod->finditem(st.cat, a.item);
		if(it == nil || it.use == "")
			return "item cannot be used";
		if(hasprefix(it.use, "bomb:")){
			if(!validtarget(st, actor, a.target, ENEMY, 0))
				return "bomb needs a living enemy";
		}else if(rulesmod->raising(it.use) > 0){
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
	st.combo = "";
	st.met = nil;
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
	out = appendel(out, joint(st, actor, a));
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
chooseability(st: ref State, actor, opp: int): ref Rules->Ability
{
	u := st.units[actor];
	usable: list of ref Rules->Ability;
	for(l := u.abilities; l != nil; l = tl l){
		ab := datamod->findability(st.cat, hd l);
		if(ab == nil)
			continue;
		if(ab.class == "magic" && u.c.magic < ab.cost)
			continue;
		if(ab.class != "magic" && u.c.psycho < ab.cost)
			continue;
		# No going into the wall twice over, nor while alight.
		if(hides(st, ab) && (rulesmod->unseen(u.c) > 0 || haseffectid(u.c, "sear")))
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

hides(st: ref State, ab: ref Rules->Ability): int
{
	e := datamod->findeffect(st.cat, ab.effect);
	return e != nil && e.kind == Rules->HIDE;
}

aichoose(st: ref State, actor: int): ref Action
{
	u := st.units[actor];
	r := rngmod->range(st.rng, 100);
	# A lurker out of its wall goes back to it as often as not.
	if(u.ai == "lurker" && r < 50 && rulesmod->unseen(u.c) == 0 && !haseffectid(u.c, "sear"))
		for(l := u.abilities; l != nil; l = tl l){
			hab := datamod->findability(st.cat, hd l);
			if(hab != nil && hides(st, hab) && u.c.psycho >= hab.cost)
				return ref Action(abilitykind(hab), hab.id, "", actor);
		}
	mark := choosehero(st, actor, u.target);
	ab := chooseability(st, actor, mark);
	kind := ATTACK;
	if(u.ai == "caster"){
		if(r < 60 && ab != nil)
			kind = abilitykind(ab);
		else if(r >= 90)
			kind = GUARD;
	}else if(u.ai == "lurker"){
		if(r >= 40 && ab != nil)
			kind = abilitykind(ab);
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
		target = mark;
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
		* =>	target = mark;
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
	st.chain = nil;
	out = appendel(out, resolve(st, actor, a));
	rulesmod->expireeffects(st.units[actor].c);
	if(!checkend(st))
		advance(st);
	return out;
}
