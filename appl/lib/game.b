implement Game;

include "game.m";

include "loot.m";

include "trail.m";

savemod: Save;
datamod: Data;
exploremod: Explore;
rngmod: Rng;
rulesmod: Rules;
battlemod: Battle;
flowmod: Flow;
trailmod: Trail;
lootmod: Loot;

TRAILW: con 21;
TRAILH: con 15;

inits()
{
	if(savemod == nil)
		savemod = load Save Save->PATH;
	if(datamod == nil)
		datamod = load Data Data->PATH;
	if(exploremod == nil)
		exploremod = load Explore Explore->PATH;
	if(rngmod == nil)
		rngmod = load Rng Rng->PATH;
	if(rulesmod == nil)
		rulesmod = load Rules Rules->PATH;
	if(battlemod == nil)
		battlemod = load Battle Battle->PATH;
	if(flowmod == nil)
		flowmod = load Flow Flow->PATH;
	if(trailmod == nil)
		trailmod = load Trail Trail->PATH;
	if(lootmod == nil)
		lootmod = load Loot Loot->PATH;
}

tofloor(f: ref Data->Floor): ref Explore->Floor
{
	if(f == nil)
		return nil;
	return ref Explore->Floor(f.id, f.name, f.depth, f.width, f.height,
		f.rate, f.calm, f.encounters, f.fixedgroup, f.chests,
		f.boss, f.map, f.material, f.lightcolor, f.lightpower,
		f.lightrange, f.ambient, f.fog, f.roomseed, f.outdoor);
}

replacefloor(l: list of ref Explore->FloorState,
	st: ref Explore->FloorState): list of ref Explore->FloorState
{
	if(l == nil)
		return st :: nil;
	f := hd l;
	if(f.id == st.id)
		return st :: tl l;
	return f :: replacefloor(tl l, st);
}

sync(g: ref State)
{
	if(g == nil || g.walk == nil)
		return;
	g.run.floor = g.walk.f.id;
	g.run.x = g.walk.x;
	g.run.y = g.walk.y;
	g.run.facing = g.walk.facing;
	g.run.steps = g.walk.steps;
	g.run.calmsteps = g.walk.calm;
	g.run.rng = rngmod->save(g.rng);
	g.run.floors = replacefloor(g.run.floors, g.walk.state);
}

loadrun(cat: ref Data->Catalog, dir: string): (ref State, string)
{
	inits();
	if(savemod == nil || datamod == nil || exploremod == nil || rngmod == nil)
		return (nil, "game: cannot load modules");
	(run, err) := savemod->loaddir(dir);
	if(err != nil)
		return (nil, err);
	if(run == nil)
		return (nil, "game: no run");
	for(ll := run.loot; ll != nil; ll = tl ll){
		li := hd ll;
		if(datamod->finditem(cat, li.id) == nil)
			cat.items = li :: cat.items;
	}
	rng := rngmod->restore(run.rng);
	if(rng == nil)
		return (nil, "game: bad rng");
	fl: ref Explore->Floor;
	if(run.floor == "town"){
		fl = townfloor(cat);
	}else if(run.floor == "trail" || run.floor == "trail-return"){
		(tfl, dsx, dsy, dex, dey) := trailfloor(run.trailseed,
			run.trailmode);
		fl = tfl;
	}else
		fl = tofloor(datamod->findfloor(cat, run.floor));
	if(fl == nil)
		return (nil, "game: unknown floor "+run.floor);
	fs: ref Explore->FloorState;
	for(l := run.floors; l != nil; l = tl l)
		if((hd l).id == run.floor)
			fs = hd l;
	walk: ref Explore->Walk;
	if(fs == nil)
		walk = exploremod->new(fl);
	else
		walk = exploremod->newstate(fl, fs, run.x, run.y, run.facing,
			run.steps, run.calmsteps);
	if(walk == nil)
		return (nil, "game: bad floor state");
	return (ref State(cat, run, walk, rng, nil, nil, nil, nil), nil);
}

appendstr(l: list of string, s: string): list of string
{
	if(l == nil)
		return s :: nil;
	return hd l :: appendstr(tl l, s);
}

listcountstr(l: list of string): int
{
	n := 0;
	for(; l != nil; l = tl l)
		n++;
	return n;
}

newrun(cat: ref Data->Catalog, seed: big): (ref State, string)
{
	inits();
	if(cat == nil)
		return (nil, "game: no catalog");
	callings: list of string;
	names: list of string;
	n := datamod->callingcount(cat);
	if(n < 3)
		return (nil, "game: need three callings");
	for(i := 0; i < 3; i++)
		callings = appendstr(callings, datamod->callingat(cat, i).id);
	if(datamod->namecount(cat) < 3)
		return (nil, "game: need three names");
	for(i = 0; i < 3; i++)
		names = appendstr(names, datamod->nameat(cat, i));
	return newrunwith(cat, seed, callings, names);
}

equipkit(c: ref Rules->Character, it: ref Rules->Item): int
{
	case it.slot {
	"weapon" =>
		if(c.weapon == ""){
			c.weapon = it.id;
			return 1;
		}
	"armor" =>
		if(c.armor == ""){
			c.armor = it.id;
			return 1;
		}
	"charm" =>
		if(c.charm == ""){
			c.charm = it.id;
			return 1;
		}
	}
	return 0;
}

newrunwith(cat: ref Data->Catalog, seed: big,
	callings, names: list of string): (ref State, string)
{
	inits();
	if(cat == nil || rulesmod == nil || exploremod == nil || rngmod == nil)
		return (nil, "game: cannot load modules");
	np := listcountstr(callings);
	if(np != listcountstr(names))
		return (nil, "game: party names do not match callings");
	if(np < 3 || np > 4)
		return (nil, "game: party must have three or four members");
	fl := tofloor(datamod->findfloor(cat, "upper-stair"));
	if(fl == nil)
		return (nil, "game: missing upper-stair");
	walk := exploremod->new(fl);
	rng := rngmod->new(seed);
	if(walk == nil || rng == nil)
		return (nil, "game: cannot start run");
	party := array[np] of ref Save->Member;
	bag: list of (string, int);
	used: list of string;
	cl := callings;
	nl := names;
	for(i := 0; i < np; i++){
		cid := hd cl;
		nm := hd nl;
		c := datamod->findcalling(cat, cid);
		if(c == nil)
			return (nil, "game: unknown calling "+cid);
		for(ul := used; ul != nil; ul = tl ul)
			if(hd ul == cid)
				return (nil, "game: duplicate calling "+cid);
		used = cid :: used;
		if(nm == "")
			return (nil, "game: empty name");
		abils: list of string;
		if(c.ability != "")
			abils = c.ability :: nil;
		party[i] = ref Save->Member(
			rulesmod->newcharacter(nm, c.name, c.stats, c.ability),
			abils);
		for(kl := c.kit; kl != nil; kl = tl kl){
			id := hd kl;
			it := datamod->finditem(cat, id);
			if(it == nil)
				return (nil, "game: unknown kit item "+id);
			if(!equipkit(party[i].c, it))
				bag = bagadd(bag, id, 1);
		}
		recomputebonus(party[i].c, cat);
		cl = tl cl;
		nl = tl nl;
	}
	bag = bagadd(bag, "waystone", 1);
	run := ref Save->Run(seed, rngmod->save(rng), 0, fl.id,
		walk.x, walk.y, walk.facing, walk.steps, walk.calm, 0, 0, 0,
		big 0, party, bag, walk.state :: nil, nil, nil);
	return (ref State(cat, run, walk, rng, nil, nil, nil, nil), nil);
}

bagid(bag: list of (string, int), index: int): string
{
	for(; bag != nil && index > 0; bag = tl bag)
		index--;
	if(bag == nil)
		return "";
	return (hd bag).t0;
}

bagAction(g: ref State, kind, index, member: int): string
{
	inits();
	if(g == nil || g.run == nil)
		return "no run";
	id := bagid(g.run.bag, index);
	if(id == "")
		return "no such item";
	if(kind == BAG_USE)
		return use(g, member, id);
	if(kind == BAG_EQUIP)
		return equip(g, member, id);
	return "unknown bag action";
}

save(g: ref State, dir: string): string
{
	inits();
	if(g == nil || g.run == nil || g.walk == nil || g.rng == nil)
		return "game: no run";
	sync(g);
	return savemod->store(dir, g.run);
}

max(a, b: int): int
{
	if(a > b)
		return a;
	return b;
}

bagcount(bag: list of (string, int), id: string): int
{
	for(; bag != nil; bag = tl bag){
		(sid, n) := hd bag;
		if(sid == id)
			return n;
	}
	return 0;
}

appendstack(l: list of (string, int), kv: (string, int)): list of (string, int)
{
	if(l == nil)
		return kv :: nil;
	return hd l :: appendstack(tl l, kv);
}

bagadd(bag: list of (string, int), id: string, n: int): list of (string, int)
{
	out: list of (string, int);
	found := 0;
	for(l := bag; l != nil; l = tl l){
		(sid, cnt) := hd l;
		if(sid == id){
			out = appendstack(out, (sid, cnt+n));
			found = 1;
		}else
			out = appendstack(out, hd l);
	}
	if(!found)
		out = appendstack(out, (id, n));
	return out;
}

bagtake(bag: list of (string, int), id: string, n: int): list of (string, int)
{
	out: list of (string, int);
	for(l := bag; l != nil; l = tl l){
		(sid, cnt) := hd l;
		if(sid == id){
			cnt -= n;
			if(cnt <= 0)
				continue;
		}
		out = appendstack(out, (sid, cnt));
	}
	return out;
}

recomputebonus(c: ref Rules->Character, cat: ref Data->Catalog)
{
	b := Rules->Stats(0, 0, 0, 0, 0);
	ids := c.weapon :: c.armor :: c.charm :: nil;
	for(; ids != nil; ids = tl ids){
		it := datamod->finditem(cat, hd ids);
		if(it != nil){
			b.physical += it.physical;
			b.agility += it.agility;
			b.willpower += it.willpower;
			b.charisma += it.charisma;
			b.intelligence += it.intelligence;
		}
	}
	c.bonus = b;
	rulesmod->clampcurrent(c);
}

equip(g: ref State, member: int, item: string): string
{
	inits();
	if(g == nil || g.run == nil || member < 0 || member >= len g.run.party)
		return "no such member";
	m := g.run.party[member];
	if(m == nil || m.c == nil)
		return "no such member";
	it := datamod->finditem(g.cat, item);
	if(it == nil)
		return "no such item";
	if(it.slot != "weapon" && it.slot != "armor" && it.slot != "charm")
		return "item is not equipment";
	if(bagcount(g.run.bag, item) <= 0)
		return "item not carried";
	old := "";
	if(it.slot == "weapon") old = m.c.weapon;
	if(it.slot == "armor") old = m.c.armor;
	if(it.slot == "charm") old = m.c.charm;
	g.run.bag = bagtake(g.run.bag, item, 1);
	if(old != "")
		g.run.bag = bagadd(g.run.bag, old, 1);
	if(it.slot == "weapon") m.c.weapon = item;
	if(it.slot == "armor") m.c.armor = item;
	if(it.slot == "charm") m.c.charm = item;
	recomputebonus(m.c, g.cat);
	return nil;
}

use(g: ref State, member: int, item: string): string
{
	inits();
	if(g == nil || g.run == nil || member < 0 || member >= len g.run.party)
		return "no such member";
	m := g.run.party[member];
	if(m == nil || m.c == nil)
		return "no such member";
	if(bagcount(g.run.bag, item) <= 0)
		return "item not carried";
	it := datamod->finditem(g.cat, item);
	if(it == nil || it.use == "")
		return "item cannot be used";
	if(it.use == "recall"){
		g.run.bag = bagtake(g.run.bag, item, 1);
		return "recall";
	}
	c := m.c;
	if(len it.use > 5 && it.use[0:5] == "heal:"){
		if(c.hp <= 0)
			return "cannot heal a downed member";
		n := datamod->parseint(it.use[5:], 0);
		c.hp = rulesmod->clamp(c.hp + n, 0, rulesmod->charmaxhp(c));
	}else if(len it.use > 14 && it.use[0:14] == "restore-magic:"){
		if(c.hp <= 0)
			return "cannot restore a downed member";
		n := datamod->parseint(it.use[14:], 0);
		c.magic = rulesmod->clamp(c.magic + n, 0, rulesmod->charmaxmagic(c));
	}else if(len it.use > 15 && it.use[0:15] == "restore-psycho:"){
		if(c.hp <= 0)
			return "cannot restore a downed member";
		n := datamod->parseint(it.use[15:], 0);
		c.psycho = rulesmod->clamp(c.psycho + n, 0, rulesmod->charmaxpsycho(c));
	}else if(it.use == "cleanse"){
		if(c.hp <= 0)
			return "cannot cleanse a downed member";
		rulesmod->cleareffects(c);
	}else if(it.use == "revive"){
		if(c.hp > 0)
			return "member is not downed";
		c.hp = max(1, rulesmod->charmaxhp(c) / 4);
	}else
		return "item cannot be used here";
	g.run.bag = bagtake(g.run.bag, item, 1);
	return nil;
}

menu(g: ref State, action, dir: string): (ref State, string)
{
	inits();
	if(g == nil)
		return (nil, "game: no run");
	if(action == "save"){
		e := save(g, dir);
		if(e != nil)
			return (g, e);
		return (g, nil);
	}
	if(action == "load"){
		(r, e) := loadrun(g.cat, dir);
		if(e != nil)
			return (g, e);
		return (r, nil);
	}
	return (g, "game: unknown menu action");
}

appendenemy(a: array of ref Data->Enemy, e: ref Data->Enemy): array of ref Data->Enemy
{
	n := array[len a + 1] of ref Data->Enemy;
	n[0:] = a;
	n[len a] = e;
	return n;
}

startbattle(g: ref State, step: ref Explore->Step): string
{
	inits();
	if(g == nil || step == nil)
		return "no encounter";
	if(step.kind != Explore->ENCOUNTER && step.kind != Explore->FIXED &&
		step.kind != Explore->BOSS)
		return "not an encounter";
	if(battlemod == nil || flowmod == nil)
		return "battle modules missing";
	ids: list of string;
	group := datamod->findencounter(g.cat, step.encounter);
	if(group != nil){
		ids = group.enemies;
	}else{
		for(i := 0; i < step.count; i++)
			ids = step.encounter :: ids;
	}
	enemies: array of ref Data->Enemy;
	for(; ids != nil; ids = tl ids){
		e := datamod->findenemy(g.cat, hd ids);
		if(e == nil)
			return "unknown enemy "+hd ids;
		enemies = appendenemy(enemies, e);
	}
	if(len enemies == 0)
		return "empty encounter";
	party := array[len g.run.party] of ref Battle->Member;
	for(i := 0; i < len party; i++){
		m := g.run.party[i];
		party[i] = ref Battle->Member(m.c, m.abilities);
	}
	bag := battlemod->newbag();
	for(l := g.run.bag; l != nil; l = tl l){
		(id, n) := hd l;
		battlemod->bagadd(bag, id, n);
	}
	b := battlemod->start(party, enemies, g.cat, bag, g.rng);
	if(b == nil)
		return "battle did not start";
	g.battle = b;
	g.flow = flowmod->new(b);
	g.bst = step;
	return nil;
}

endbattle(g: ref State): int
{
	inits();
	if(g == nil || g.battle == nil)
		return -1;
	res := battlemod->result(g.battle);
	if(res == Battle->VICTORY || res == Battle->FLED){
		g.run.bag = g.battle.bag.stacks;
		g.run.gold += g.battle.gold;
	}
	if(res == Battle->VICTORY && g.bst != nil){
		if(g.bst.kind == Explore->FIXED)
			exploremod->markbattle(g.walk, g.bst.index, 1);
		if(g.bst.kind == Explore->BOSS){
			exploremod->markboss(g.walk, 1);
			g.run.complete = 1;
		}
	}
	g.drops = nil;
	if(res == Battle->VICTORY){
		for(i := 0; i < len g.battle.units; i++){
			u := g.battle.units[i];
			if(u == nil || u.side != Battle->ENEMY)
				continue;
			chance := 20;
			if(u.boss)
				chance = 100;
			if(rngmod->range(g.rng, 100) >= chance)
				continue;
			level := 1;
			if(g.walk != nil && g.walk.f != nil &&
				g.walk.f.depth > 1)
				level = g.walk.f.depth;
			forced := "";
			if(u.boss)
				forced = "epic";
			li := genloot(g, level, forced);
			if(li != nil){
				g.run.bag = bagadd(g.run.bag, li.id, 1);
				g.drops = appendstr(g.drops, li.name);
			}
		}
	}
	g.battle = nil;
	g.flow = nil;
	g.bst = nil;
	return res;
}

move(g: ref State, dx, dy: int): ref Explore->Step
{
	inits();
	if(g == nil || g.walk == nil || g.rng == nil)
		return nil;
	step := exploremod->move(g.walk, dx, dy, rngmod->range(g.rng, 1000000));
	sync(g);
	return step;
}

movefwd(g: ref State): ref Explore->Step
{
	inits();
	if(g == nil || g.walk == nil || g.rng == nil)
		return nil;
	step := exploremod->forward(g.walk,
		rngmod->range(g.rng, 1000000));
	sync(g);
	return step;
}

moveback(g: ref State): ref Explore->Step
{
	inits();
	if(g == nil || g.walk == nil || g.rng == nil)
		return nil;
	step := exploremod->back(g.walk,
		rngmod->range(g.rng, 1000000));
	sync(g);
	return step;
}

turn(g: ref State, d: int): int
{
	inits();
	if(g == nil || g.walk == nil)
		return -1;
	facing: int;
	if(d < 0)
		facing = exploremod->turnleft(g.walk);
	else
		facing = exploremod->turnright(g.walk);
	sync(g);
	return facing;
}

genloot(g: ref State, level: int, forced: string): ref Rules->Item
{
	if(g == nil || g.run == nil || g.rng == nil)
		return nil;
	li := lootmod->gen(g.cat, g.rng, level, forced);
	if(li == nil)
		return nil;
	g.run.loot = li :: g.run.loot;
	g.cat.items = li :: g.cat.items;
	return li;
}

chest(g: ref State, item: string): string
{
	inits();
	if(g == nil || g.run == nil)
		return "game: no run";
	g.drops = nil;
	if(item == "" )
		return "game: empty chest";
	if(item == "loot"){
		level := 1;
		if(g.walk != nil && g.walk.f != nil && g.walk.f.depth > 1)
			level = g.walk.f.depth;
		li := genloot(g, level, "");
		if(li == nil)
			return "game: no loot available";
		g.run.bag = bagadd(g.run.bag, li.id, 1);
		g.drops = li.name :: nil;
		return nil;
	}
	g.run.bag = bagadd(g.run.bag, item, 1);
	return nil;
}

level(g: ref State, member, stat: int): int
{
	inits();
	if(g == nil || g.run == nil || member < 0 ||
		member >= len g.run.party || g.run.party[member] == nil ||
		g.run.party[member].c == nil)
		return 0;
	return rulesmod->spendpoint(g.run.party[member].c, stat);
}

trailfloor(seed, mode: int): (ref Explore->Floor, int, int, int, int)
{
	w := TRAILW;
	h := TRAILH;
	if(mode == 0){
		w = 9;
		h = 5;
	}
	(map, sx, sy, ex, ey) := trailmod->generate(seed, w, h, mode);
	id := "trail";
	if(mode == 1)
		id = "trail-return";
	rate := 0;
	calm := 0;
	encs: list of (string, int);
	chests: list of (int, string);
	if(mode == 1){
		rate = 10;
		calm = 5;
		encs = ("briar-hound", 50) :: ("carrion-crow", 50) :: nil;
		chests = ((h - 3)*w + 1, "loot") :: nil;
	}
	f := ref Explore->Floor(id, "The outside path", 0,
		w, h,
		rate, calm, encs, "", chests, "", map, "tree",
		int 16rFFF0D0FF, 20, 4, 170, 12, seed, 1);
	return (f, sx, sy, ex, ey);
}

townfloor(cat: ref Data->Catalog): ref Explore->Floor
{
	if(cat == nil || cat.town == nil)
		return nil;
	t := cat.town;
	return ref Explore->Floor("town", t.name, 0, t.width, t.height,
		t.rate, t.calm, ("townsfolk", 1) :: nil, "", nil, "",
		t.map, t.material, t.lightcolor, t.lightpower,
		t.lightrange, t.ambient, t.fog, t.roomseed, 1);
}

entertown(g: ref State): string
{
	inits();
	if(g == nil || g.run == nil || g.cat == nil)
		return "game: no run";
	fl := townfloor(g.cat);
	if(fl == nil)
		return "game: no town";
	w := exploremod->new(fl);
	if(w == nil)
		return "game: cannot enter town";
	w.facing = Explore->NORTH;
	g.walk = w;
	sync(g);
	return nil;
}

rest(g: ref State): string
{
	inits();
	if(g == nil || g.run == nil)
		return "game: no run";
	cost := 8;
	if(g.run.gold < cost)
		return "game: not enough gold to rest";
	g.run.gold -= cost;
	for(i := 0; i < len g.run.party; i++){
		m := g.run.party[i];
		if(m == nil || m.c == nil)
			continue;
		c := m.c;
		c.hp = rulesmod->charmaxhp(c);
		c.magic = rulesmod->charmaxmagic(c);
		c.psycho = rulesmod->charmaxpsycho(c);
		c.effects = nil;
		c.guarding = 0;
	}
	return nil;
}

expedition(g: ref State): string
{
	inits();
	if(g == nil || g.run == nil || g.rng == nil)
		return "game: no run";
	seed := int rngmod->nextu(g.rng);
	g.run.trailseed = seed;
	g.run.trailmode = 0;
	(fl, sx, sy, ex, ey) := trailfloor(seed, 0);
	w := exploremod->newat(fl, sx, sy);
	if(w == nil)
		return "game: cannot make the trail";
	exploremod->faceopen(w);
	g.walk = w;
	g.run.floors = nil;
	g.run.complete = 0;
	g.run.steps = 0;
	g.run.calmsteps = 0;
	if(bagcount(g.run.bag, "waystone") == 0)
		g.run.bag = bagadd(g.run.bag, "waystone", 1);
	sync(g);
	return nil;
}

returnTrail(g: ref State, complete: int): string
{
	inits();
	if(g == nil || g.run == nil || g.rng == nil)
		return "game: no run";
	seed := int rngmod->nextu(g.rng);
	g.run.trailseed = seed;
	g.run.trailmode = 1;
	(fl, sx, sy, ex, ey) := trailfloor(seed, 1);
	w := exploremod->newat(fl, ex, ey);
	if(w == nil)
		return "game: cannot make the return trail";
	exploremod->faceopen(w);
	g.walk = w;
	g.run.complete = complete;
	sync(g);
	return nil;
}

descend(g: ref State): string
{
	inits();
	if(g == nil || g.walk == nil || g.walk.f == nil || g.cat == nil)
		return "game: no run";
	depth := 0;
	f := datamod->findfloor(g.cat, g.walk.f.id);
	if(f != nil)
		depth = f.depth;
	next := datamod->floorbydepth(g.cat, depth + 1);
	if(next == nil)
		return "game: no floor below "+g.walk.f.id;
	w := exploremod->descend(g.walk, tofloor(next));
	if(w == nil)
		return "game: cannot descend to "+next.id;
	g.walk = w;
	sync(g);
	return nil;
}

recallskill(g: ref State): string
{
	inits();
	if(g == nil || g.run == nil || g.cat == nil)
		return "game: no run";
	for(i := 0; i < len g.run.party; i++){
		m := g.run.party[i];
		if(m == nil || m.c == nil || m.c.calling != "Bellringer" ||
			m.c.hp <= 0)
			continue;
		ab := datamod->findability(g.cat, "recall-chant");
		if(ab == nil)
			return "game: no recall chant";
		if(m.c.psycho < ab.cost)
			return "not enough psycho";
		if(!rulesmod->canuse(m.c, ab))
			return "recall chant is locked";
		m.c.psycho -= ab.cost;
		return "recall";
	}
	return "no bellringer to sing the recall";
}

buy(g: ref State, item: string): string
{
	inits();
	if(g == nil || g.run == nil)
		return "game: no run";
	it := datamod->finditem(g.cat, item);
	if(it == nil || it.price <= 0)
		return "game: item is not for sale";
	if(g.run.gold < it.price)
		return "game: not enough gold";
	g.run.gold -= it.price;
	g.run.bag = bagadd(g.run.bag, item, 1);
	return nil;
}

sell(g: ref State, item: string): string
{
	inits();
	if(g == nil || g.run == nil)
		return "game: no run";
	it := datamod->finditem(g.cat, item);
	if(it == nil || it.price <= 0)
		return "game: item has no value";
	if(bagcount(g.run.bag, item) <= 0)
		return "game: item not carried";
	value := it.price / 2;
	if(value < 1)
		value = 1;
	g.run.gold += value;
	g.run.bag = bagtake(g.run.bag, item, 1);
	return nil;
}
