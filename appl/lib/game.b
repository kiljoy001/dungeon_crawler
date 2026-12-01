implement Game;

include "game.m";

savemod: Save;
datamod: Data;
exploremod: Explore;
rngmod: Rng;
rulesmod: Rules;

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
	rng := rngmod->restore(run.rng);
	if(rng == nil)
		return (nil, "game: bad rng");
	fl := datamod->findfloor(cat, run.floor);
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
		walk = exploremod->newstate(fl, fs, run.x, run.y,
			run.steps, run.calmsteps);
	if(walk == nil)
		return (nil, "game: bad floor state");
	return (ref State(cat, run, walk, rng), nil);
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

bagadd(bag: list of (string, int), id: string, n: int): list of (string, int)
{
	out: list of (string, int);
	found := 0;
	for(l := bag; l != nil; l = tl l){
		(sid, cnt) := hd l;
		if(sid == id){
			out = (sid, cnt+n) :: out;
			found = 1;
		}else
			out = hd l :: out;
	}
	if(!found)
		out = (id, n) :: out;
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
		out = (sid, cnt) :: out;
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

move(g: ref State, dx, dy: int): ref Explore->Step
{
	inits();
	if(g == nil || g.walk == nil || g.rng == nil)
		return nil;
	step := exploremod->move(g.walk, dx, dy, g.rng);
	sync(g);
	return step;
}
