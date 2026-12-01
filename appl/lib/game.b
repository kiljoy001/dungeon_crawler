implement Game;

include "game.m";

savemod: Save;
datamod: Data;
exploremod: Explore;
rngmod: Rng;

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
