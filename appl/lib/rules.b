implement Rules;

include "sys.m";
	sys: Sys;

include "rules.m";

MOD:	con big 4294967296;
MULT:	con big 1664525;
INC:	con big 1013904223;

min(a, b: int): int
{
	if(a < b)
		return a;
	return b;
}

max(a, b: int): int
{
	if(a > b)
		return a;
	return b;
}

# ---- construction and stats ---------------------------------------

newcharacter(name, calling: string, s: Stats, innate: string): ref Character
{
	hp := maxhp(s);
	mp := maxmagic(s);
	pp := maxpsycho(s);
	return ref Character(name, calling, s, Stats(0, 0, 0, 0, 0), 0,
		1, 0, 0, hp, mp, pp,
		"", "", "", "", "", "", "", "", nil, 0, innate, HARDY);
}

statindex(name: string): int
{
	case name {
	"physical" =>	return PHY;
	"agility" =>	return AGI;
	"willpower" =>	return WIL;
	"charisma" =>	return CHA;
	"intelligence" =>	return INT;
	}
	return -1;
}

statname(i: int): string
{
	case i {
	PHY =>	return "physical";
	AGI =>	return "agility";
	WIL =>	return "willpower";
	CHA =>	return "charisma";
	INT =>	return "intelligence";
	}
	return "";
}

getstat(s: Stats, i: int): int
{
	case i {
	PHY =>	return s.physical;
	AGI =>	return s.agility;
	WIL =>	return s.willpower;
	CHA =>	return s.charisma;
	INT =>	return s.intelligence;
	}
	return 0;
}

clamp(v, lo, hi: int): int
{
	if(v < lo)
		return lo;
	if(v > hi)
		return hi;
	return v;
}

clampstat(v: int): int
{
	return clamp(v, 1, STATMAX);
}

# ---- derived values -----------------------------------------------

maxhp(s: Stats): int
{
	phy := clampstat(s.physical);
	wil := clampstat(s.willpower);
	return max(1, (phy * wil + 5) / 10);
}

maxmagic(s: Stats): int
{
	wil := clampstat(s.willpower);
	intel := clampstat(s.intelligence);
	return max(1, (wil * intel + 6) / 12);
}

maxpsycho(s: Stats): int
{
	wil := clampstat(s.willpower);
	cha := clampstat(s.charisma);
	return max(1, (wil * cha + 4) / 8);
}

# Quick on the feet, and a little by quick wits: agility, with a fifth
# part of it from the stat psycho runs on.
speed(s: Stats): int
{
	return 5*clampstat(s.agility) + clampstat(s.charisma);
}

guile(s: Stats): int
{
	cha := clampstat(s.charisma);
	intel := clampstat(s.intelligence);
	return clamp(cha + intel/10, 0, 100);
}

resolve(s: Stats): int
{
	return clamp((clampstat(s.willpower) + clampstat(s.charisma)) / 5, 0, RESOLVEMOST);
}

knowledge(s: Stats, stat_max: int): int
{
	if(stat_max <= 0)
		stat_max = 1;
	return clamp(clampstat(s.intelligence) * 100 / stat_max, 0, 100);
}

derived(s: Stats): Derived
{
	return Derived(maxhp(s), maxmagic(s), maxpsycho(s), speed(s), guile(s));
}

# ---- equipment, effective stats, pools ----------------------------

itembonus(i: ref Item): Stats
{
	if(i == nil)
		return Stats(0, 0, 0, 0, 0);
	return Stats(i.physical, i.agility, i.willpower, i.charisma, i.intelligence);
}

addbonus(c: ref Character, b: Stats)
{
	if(c == nil)
		return;
	c.bonus.physical += b.physical;
	c.bonus.agility += b.agility;
	c.bonus.willpower += b.willpower;
	c.bonus.charisma += b.charisma;
	c.bonus.intelligence += b.intelligence;
	clampcurrent(c);
}

permanentstats(c: ref Character): Stats
{
	if(c == nil)
		return Stats(1, 1, 1, 1, 1);
	return Stats(c.stats.physical + c.bonus.physical,
		c.stats.agility + c.bonus.agility,
		c.stats.willpower + c.bonus.willpower,
		c.stats.charisma + c.bonus.charisma,
		c.stats.intelligence + c.bonus.intelligence);
}

permanent_stat(c: ref Character, i: int): int
{
	if(c == nil)
		return 1;
	return clamp(getstat(c.stats, i) + getstat(c.bonus, i), 1, STATMAX);
}

effective_stat(c: ref Character, i: int): int
{
	if(c == nil)
		return 1;
	v := getstat(c.stats, i) + getstat(c.bonus, i);
	for(el := c.effects; el != nil; el = tl el){
		e := hd el;
		if(e.kind == STAT && e.stat == i)
			v += e.delta;
	}
	return clamp(v, 1, STATMAX);
}

charmaxhp(c: ref Character): int
{
	if(c == nil)
		return 1;
	cap := maxhp(permanentstats(c));
	# Each level gained hardens a hero by a part of their physical.
	if(c.level > 1)
		cap += (c.level - 1) * permanent_stat(c, PHY) * c.hardy / 100;
	# A maim cuts the cap itself while it lasts.
	for(el := c.effects; el != nil; el = tl el)
		if((hd el).id == "maimed")
			cap -= (hd el).magnitude;
	if(cap < 1)
		cap = 1;
	return cap;
}

charmaxmagic(c: ref Character): int
{
	if(c == nil)
		return 1;
	return maxmagic(permanentstats(c));
}

charmaxpsycho(c: ref Character): int
{
	if(c == nil)
		return 1;
	return maxpsycho(permanentstats(c));
}

clampcurrent(c: ref Character)
{
	if(c == nil)
		return;
	c.hp = clamp(c.hp, 0, charmaxhp(c));
	c.magic = clamp(c.magic, 0, charmaxmagic(c));
	c.psycho = clamp(c.psycho, 0, charmaxpsycho(c));
}

ward(c: ref Character): int
{
	w := 0;
	if(c == nil)
		return 0;
	for(el := c.effects; el != nil; el = tl el){
		e := hd el;
		if(e.kind == WARD)
			w += e.magnitude;
	}
	return clamp(w, 0, 90);
}

isskipped(c: ref Character): int
{
	if(c == nil)
		return 0;
	for(el := c.effects; el != nil; el = tl el)
		if((hd el).kind == SKIP)
			return 1;
	return 0;
}

useskip(c: ref Character): int
{
	# The turn is consumed; expireeffects() decrements the duration.
	return isskipped(c);
}

# ---- effects ------------------------------------------------------

appendapplied(l: list of ref Applied, a: ref Applied): list of ref Applied
{
	if(l == nil)
		return a :: nil;
	return hd l :: appendapplied(tl l, a);
}

addeffect(c: ref Character, e: ref Effect)
{
	if(c == nil || e == nil)
		return;
	for(el := c.effects; el != nil; el = tl el){
		a := hd el;
		if(a.id == e.id){
			a.kind = e.kind;
			a.stat = statindex(e.stat);
			a.delta = e.delta;
			a.magnitude = e.magnitude;
			a.turns = e.turns;
			return;
		}
	}
	c.effects = ref Applied(e.id, e.kind, statindex(e.stat),
		e.delta, e.magnitude, e.turns) :: c.effects;
}

tickeffects(c: ref Character): int
{
	total := 0;
	if(c == nil)
		return 0;
	for(el := c.effects; el != nil; el = tl el){
		a := hd el;
		if(a.kind == DOT)
			total += a.magnitude;
	}
	return total;
}

unsteady(c: ref Character): int
{
	n := 0;
	if(c != nil)
		for(el := c.effects; el != nil; el = tl el)
			if((hd el).kind == MISS)
				n += (hd el).magnitude;
	return n;
}

unseen(c: ref Character): int
{
	n := 0;
	if(c != nil)
		for(el := c.effects; el != nil; el = tl el){
			if((hd el).id == "sear")
				return 0;
			if((hd el).kind == HIDE)
				n += (hd el).magnitude;
		}
	return n;
}

reveal(c: ref Character): int
{
	n := 0;
	out: list of ref Applied;
	if(c == nil)
		return 0;
	for(el := c.effects; el != nil; el = tl el)
		if((hd el).kind == HIDE)
			n = 1;
		else
			out = appendapplied(out, hd el);
	c.effects = out;
	return n;
}

backlash(c: ref Character, whole: int): int
{
	total := 0;
	if(c == nil)
		return 0;
	for(el := c.effects; el != nil; el = tl el){
		a := hd el;
		if(a.kind == BACKFIRE)
			total += max(1, whole * a.magnitude / 10000);
	}
	return total;
}

BACKLASHMIN:	con 1000;	# hundredths of a percent
BACKLASHMAX:	con 6000;

backlashshare(e: ref Effect, caster, target: ref Character): int
{
	if(e == nil || caster == nil || target == nil)
		return 0;
	return clamp(e.magnitude * (100 + target.level - caster.level),
		BACKLASHMIN, BACKLASHMAX);
}

expireeffects(c: ref Character)
{
	if(c == nil)
		return;
	out: list of ref Applied;
	for(el := c.effects; el != nil; el = tl el){
		a := hd el;
		a.turns--;
		if(a.turns > 0)
			out = appendapplied(out, a);
	}
	c.effects = out;
}

cleareffects(c: ref Character)
{
	if(c != nil)
		c.effects = nil;
}

cure(c: ref Character): int
{
	n := 0;
	if(c == nil)
		return 0;
	out: list of ref Applied;
	for(el := c.effects; el != nil; el = tl el)
		if((hd el).kind == DOT)
			n++;
		else
			out = appendapplied(out, hd el);
	c.effects = out;
	return n;
}

haseffect(c: ref Character, id: string): int
{
	if(c == nil)
		return 0;
	for(el := c.effects; el != nil; el = tl el)
		if((hd el).id == id)
			return 1;
	return 0;
}

effectchance(e: ref Effect, caster_stat: int, target: ref Character): int
{
	if(e == nil)
		return 0;
	res := e.chance + caster_stat/2 - effective_stat(target, WIL)/2;
	return clamp(res, 5, 95);
}

# ---- requirements -------------------------------------------------

# Judged by the stats a hero was born with and has trained, as what they may
# wear is (unfit): what gear lends teaches nobody a skill.
requirementmet(c: ref Character, reqs: list of (string, int)): int
{
	for(rl := reqs; rl != nil; rl = tl rl){
		(s, need) := hd rl;
		i := statindex(s);
		if(c == nil || i < 0 || getstat(c.stats, i) < need)
			return 0;
	}
	return 1;
}

# Ability owners name a calling ("Arcwright"); characters
# may carry the calling's name or its id ("arcwright").
classmatch(owner, calling: string): int
{
	if(len owner != len calling)
		return 0;
	for(i := 0; i < len owner; i++){
		a := owner[i];
		b := calling[i];
		if(a >= 'A' && a <= 'Z')
			a += 'a' - 'A';
		if(b >= 'A' && b <= 'Z')
			b += 'a' - 'A';
		if(a != b)
			return 0;
	}
	return 1;
}

# Judged by the stats a hero was born with and has trained, not by
# what gear lends: gear does not open the way to more gear.
unfit(c: ref Character, it: ref Item): string
{
	if(c == nil || it == nil)
		return "";
	for(l := it.requires; l != nil; l = tl l){
		(name, n) := hd l;
		if(getstat(c.stats, statindex(name)) < n)
			return "needs " + name + " " + string n;
	}
	return "";
}

firstform(all: list of ref Ability, a: ref Ability): ref Ability
{
	for(n := 0; a != nil && a.prior != "" && n < 9; n++){
		p: ref Ability;
		for(l := all; l != nil; l = tl l)
			if((hd l).id == a.prior)
				p = hd l;
		if(p == nil)
			break;
		a = p;
	}
	return a;
}

nextform(all: list of ref Ability, a: ref Ability): ref Ability
{
	for(; a != nil && all != nil; all = tl all)
		if((hd all).prior == a.id)
			return hd all;
	return nil;
}

outgrown(all: list of ref Ability, c: ref Character, a: ref Ability): int
{
	n := nextform(all, a);
	return n != nil && canuse(c, n);
}

nextskill(all: list of ref Ability, c: ref Character, stat: int): (string, int)
{
	name := "";
	at := 0;
	if(c == nil)
		return (name, at);
	for(; all != nil; all = tl all){
		a := hd all;
		if(a.owner == "" || !classmatch(a.owner, c.calling))
			continue;
		for(l := a.requires; l != nil; l = tl l){
			(s, n) := hd l;
			if(statindex(s) == stat && n > getstat(c.stats, stat) && (at == 0 || n < at))
				(name, at) = (a.name, n);
		}
	}
	return (name, at);
}

canuse(c: ref Character, a: ref Ability): int
{
	if(c == nil || a == nil)
		return 0;
	if(c.innate != "" && c.innate == a.id)
		return 1;
	return requirementmet(c, a.requires);
}

# ---- combat maths -------------------------------------------------

attackpower(actor: ref Character, a: ref Ability): int
{
	if(a == nil)
		return 0;
	i := statindex(a.stat);
	base := 0;
	if(i >= 0)
		base = effective_stat(actor, i);
	return a.power + base * a.scale / 100;
}

defence(target: ref Character, class: string): int
{
	if(target == nil)
		return 0;
	d := 0;
	case class {
	"physical" =>
		d = effective_stat(target, PHY) / 4;
	"magic" =>
		d = effective_stat(target, WIL) / 4;
	"psycho" =>
		d = (effective_stat(target, WIL) + effective_stat(target, CHA)) / 8;
	}
	if(target.guarding)
		d += effective_stat(target, PHY) / 3;
	return d;
}

rawdamage(actor: ref Character, target: ref Character, a: ref Ability): int
{
	d := attackpower(actor, a) - defence(target, a.class);
	# What is worn turns a physical blow, but never more than half of it.
	if(a.class == "physical" && target != nil && d > 1)
		d -= min(target.shield, d / 2);
	return max(1, d);
}

attackaccuracy(actor: ref Character, target: ref Character, a: ref Ability): int
{
	if(a == nil)
		return 20;
	base := a.accuracy;
	if(base <= 0)
		base = 90;
	case a.class {
	"physical" =>
		base += effective_stat(actor, AGI)/2 - effective_stat(target, AGI)/2;
	"magic" =>
		base += effective_stat(actor, INT)/2 - effective_stat(target, WIL)/2;
	"psycho" =>
		base += effective_stat(actor, CHA)/2 - effective_stat(target, WIL)/2;
	}
	return clamp(base, 20, 98);
}

# The stat behind a heal's own: charisma, which psycho is struck with,
# or willpower for a heal that is itself of charisma.
healsupport(c: ref Character, a: ref Ability): int
{
	if(statindex(a.stat) == CHA)
		return effective_stat(c, WIL);
	return effective_stat(c, CHA);
}

healamount(c, target: ref Character, a: ref Ability): int
{
	if(c == nil || target == nil || a == nil)
		return 0;
	n := attackpower(c, a) + healsupport(c, a) * 15 / 100;
	share := n * 2 / 3;
	if(a.target == "all-allies")
		share = n / 3;
	return max(1, max(n, charmaxhp(target) * share / 100));
}

# As critchance: 35 in a hundred of the heal's own stat and 15 of the
# one behind it.
healcrit(c: ref Character, a: ref Ability): int
{
	if(c == nil || a == nil)
		return 0;
	ch := healsupport(c, a) * 15;
	i := statindex(a.stat);
	if(i >= 0)
		ch += effective_stat(c, i) * 35;
	ch = 3 + ch / 100;
	if(classmatch("mender", c.calling))
		ch += 8;
	return min(ch, 50);
}

giveamount(c, target: ref Character, e: ref Effect): int
{
	if(c == nil || target == nil || e == nil || e.kind != GIVE || c.hp < 2)
		return 0;
	n := max(1, c.hp * e.magnitude / 100);
	return min(min(n, c.hp - 1), max(1, charmaxhp(target) / 2));
}

raising(itemuse: string): int
{
	if(itemuse == "revive")
		return 25;
	if(len itemuse <= 7 || itemuse[0:7] != "revive:")
		return 0;
	return clamp(int itemuse[7:], 1, 100);
}

critchance(c: ref Character, class: string): int
{
	if(c == nil)
		return 0;
	# One crit system for every school, scaled on the two
	# stats that school fights with: 3% base, +0.35% per
	# point of the striking stat, +0.15% per point of the
	# supporting stat, +8% for the calling whose school it
	# is, never past half of all casts or swings.
	strike := AGI;
	support := PHY;
	bonus := "wayfarer";
	case class {
	"magic" =>
		strike = INT;
		support = WIL;
		bonus = "arcwright";
	"psycho" =>
		strike = CHA;
		support = WIL;
		bonus = "cantor";
	}
	ch := 3 + (effective_stat(c, strike) * 35 +
		effective_stat(c, support) * 15) / 100;
	if(classmatch(bonus, c.calling))
		ch += 8;
	if(ch > 50)
		ch = 50;
	return ch;
}

attackdamage(actor: ref Character, target: ref Character, a: ref Ability,
	rng: ref Rng->State): int
{
	(dmg, crit) := attackdamagecrit(actor, target, a, rng);
	return dmg;
}

attackdamagecrit(actor: ref Character, target: ref Character, a: ref Ability,
	rng: ref Rng->State): (int, int)
{
	return attackdamagewith(actor, target, a, rng, 0, 0);
}

# As attackdamagecrit, with a weapon that crits more often by more in a
# hundred and, if mult is not 0, for that many hundredths of the blow.
attackdamagewith(actor: ref Character, target: ref Character, a: ref Ability,
	rng: ref Rng->State, more, mult: int): (int, int)
{
	raw := rawdamage(actor, target, a);
	variance := 100;
	if(rng != nil){
		# The same 32-bit LCG and rejection bounds as Rng: battle
		# passes one run state, and the draw order must not depend
		# on a second module's private state.  rng_test pins the
		# sequence.
		lim := big 2147483648 - (big 2147483648 % big 21);
		for(;;){
			rng.s = (MULT * rng.s + INC) % MOD;
			v := rng.s >> 1;
			if(v < lim){
				variance = 90 + int (v % big 21);
				break;
			}
		}
	}
	dmg := max(1, raw * variance / 100);
	iscrit := 0;
	if(rng != nil){
		# Critical hit draw, after the variance draw so the pinned
		# sequence stays stable.  Wayfarers crit hardest.
		rng.s = (MULT * rng.s + INC) % MOD;
		croll := int ((rng.s >> 1) % big 100);
		if(croll < critchance(actor, a.class) + more){
			iscrit = 1;
			# The crit multiplier is 1.5, or 1.75 in the
			# hands of the calling whose school it is.
			if(mult != 0)
				;
			else if(actor != nil &&
				((a.class == "physical" && classmatch("wayfarer", actor.calling)) ||
				(a.class == "magic" && classmatch("arcwright", actor.calling)) ||
				(a.class == "psycho" && classmatch("cantor", actor.calling))))
				mult = 175;
			else
				mult = 150;
			dmg = max(1, dmg * mult / 100);
		}
	}
	w := ward(target);
	if(w > 0)
		dmg = max(1, dmg * (100 - w) / 100);
	return (dmg, iscrit);
}

# ---- progression --------------------------------------------------

xptonext(level: int): int
{
	if(level < 1)
		level = 1;
	return 20 * level * level;
}

gainxp(c: ref Character, amount: int): int
{
	if(c == nil)
		return 0;
	if(amount < 0)
		amount = 0;
	c.xp += amount;
	levels := 0;
	oldhp := charmaxhp(c);
	while(c.level < MAXLEVEL && c.xp >= xptonext(c.level)){
		c.xp -= xptonext(c.level);
		c.level++;
		c.points += 2;
		levels++;
	}
	# The fallen gain it when they are raised.
	if(c.hp > 0)
		c.hp += charmaxhp(c) - oldhp;
	return levels;
}

spendpoint(c: ref Character, stat: int): int
{
	if(c == nil || c.points <= 0)
		return 0;
	if(stat < PHY || stat > INT)
		return 0;
	case stat {
	PHY =>
		if(c.stats.physical >= TRAINMAX) return 0;
	AGI =>
		if(c.stats.agility >= TRAINMAX) return 0;
	WIL =>
		if(c.stats.willpower >= TRAINMAX) return 0;
	CHA =>
		if(c.stats.charisma >= TRAINMAX) return 0;
	INT =>
		if(c.stats.intelligence >= TRAINMAX) return 0;
	}
	oldhp := charmaxhp(c);
	oldmp := charmaxmagic(c);
	oldpp := charmaxpsycho(c);
	case stat {
	PHY =>	c.stats.physical++;
	AGI =>	c.stats.agility++;
	WIL =>	c.stats.willpower++;
	CHA =>	c.stats.charisma++;
	INT =>	c.stats.intelligence++;
	}
	c.points--;
	# A point spent on the fallen does not raise them.
	if(c.hp > 0)
		c.hp += charmaxhp(c) - oldhp;
	c.magic += charmaxmagic(c) - oldmp;
	c.psycho += charmaxpsycho(c) - oldpp;
	clampcurrent(c);
	return 1;
}

pour(itemuse: string): (int, int, list of string)
{
	if(sys == nil)
		sys = load Sys Sys->PATH;
	if(len itemuse <= 6 || itemuse[0:6] != "drink:")
		return (0, 0, nil);
	(n, l) := sys->tokenize(itemuse[6:], ":");
	if(n < 2)
		return (0, 0, nil);
	mp := int hd l;
	pp := int hd tl l;
	effects: list of string;
	if(n > 2)
		(nil, effects) = sys->tokenize(hd tl tl l, ",");
	return (mp, pp, effects);
}
