implement ExploreTest;

include "sys.m";
	sys: Sys;

include "draw.m";

include "testing.m";
	testing: Testing;
	T: import testing;

include "explore.m";
	explore: Explore;
	Walk: import explore;
	Step: import explore;
	BLOCKED, MOVED, CHEST, FIXED, BOSS, STAIRS, ENCOUNTER, EXIT,
	SHOP, REST, GATE: import explore;
	NORTH, EAST, SOUTH, WEST: import explore;

include "data.m";
	data: Data;

ExploreTest: module {
	init: fn(ctxt: ref Draw->Context, args: list of string);
};

stderr: ref Sys->FD;
cat: ref Data->Catalog;

init(nil: ref Draw->Context, nil: list of string)
{
	sys = load Sys Sys->PATH;
	stderr = sys->fildes(2);
	testing = load Testing Testing->PATH;
	if(testing == nil){
		sys->fprint(stderr, "explore_test: cannot load %s: %r\n", Testing->PATH);
		raise "fail:load";
	}
	testing->init();
	explore = load Explore Explore->PATH;
	if(explore == nil){
		sys->fprint(stderr, "explore_test: cannot load %s: %r\n", Explore->PATH);
		raise "fail:load";
	}
	data = load Data Data->PATH;
	if(data == nil){
		sys->fprint(stderr, "explore_test: cannot load %s: %r\n", Data->PATH);
		raise "fail:load";
	}
	(cat0, err) := data->loaddir("/data");
	cat = cat0;
	if(err != nil){
		t0 := testing->newT("explore");
		t0.assert(0, "load /data: "+err);
		finish(t0);
		return;
	}

	t := testing->newT("explore");
	fl := tofloor(data->findfloor(cat, "upper-stair"));
	t.assert(fl != nil, "floor loaded");
	if(fl == nil){
		finish(t);
		return;
	}
	fl.rate = 0;		# deterministic movement tests
	fl.calm = 0;

	w := explore->new(fl);
	t.assert(w != nil, "new walk");
	t.asserteq(w.x, 1, "entrance x");
	t.asserteq(w.y, 1, "entrance y");
	t.asserteq(w.facing, EAST, "entrance faces open east");
	w.facing = NORTH;
	t.assertseq(w.state.id, "upper-stair", "floor state id");
	t.assert(w.state.seen[1][1] != ' ', "entrance seen");
	t.assert(w.state.seen[1][9] == ' ', "distance is fogged");
	# What is seen is the cell itself, kept in place: a seen row is
	# as wide as its floor and holds the floor's own cells.
	wide := 1;
	same := 1;
	for(sy := 0; sy < len w.state.seen; sy++){
		if(len w.state.seen[sy] != fl.width)
			wide = 0;
		for(sx := 0; sx < len w.state.seen[sy] && sx < len w.rows[sy]; sx++)
			if(w.state.seen[sy][sx] != ' ' && w.state.seen[sy][sx] != w.rows[sy][sx])
				same = 0;
	}
	t.assert(wide, "a seen row is as wide as its floor");
	t.assert(same, "a seen cell is the floor's own cell");
	ws := explore->newstate(fl, w.state, 2, 1, EAST, 7, 3);
	t.assert(ws != nil, "newstate walk");
	if(ws != nil){
		t.asserteq(ws.x, 2, "newstate x");
		t.asserteq(ws.facing, EAST, "newstate facing");
		t.asserteq(ws.steps, 7, "newstate steps");
		t.asserteq(ws.calm, 3, "newstate calm");
		t.assertseq(ws.state.seen[1], w.state.seen[1], "newstate seen");
	}

	# Turning is free and cycles through the four facings.
	t.asserteq(explore->turnleft(w), WEST, "turn left from north");
	t.asserteq(explore->turnleft(w), SOUTH, "turn left again");
	t.asserteq(explore->turnright(w), WEST, "turn right");
	t.asserteq(explore->turnright(w), NORTH, "turn right again");
	t.asserteq(explore->turnright(w), EAST, "turn right from north");
	t.asserteq(w.steps, 0, "turning advances no step");
	t.asserteq(w.calm, 0, "turning keeps the cooldown");

	# Forward and back use the facing delta and both count as steps.
	fret := explore->forward(w, 12345);
	t.asserteq(fret.kind, MOVED, "forward from entrance");
	t.asserteq(w.x, 2, "forward x");
	t.asserteq(w.facing, EAST, "forward keeps facing");
	t.asserteq(w.steps, 1, "forward step");
	fret = explore->back(w, 12345);
	t.asserteq(fret.kind, MOVED, "back from east");
	t.asserteq(w.x, 1, "back x");
	t.asserteq(w.facing, EAST, "back keeps facing");
	t.asserteq(w.steps, 2, "back is a step");
	explore->turnleft(w);
	t.asserteq(w.facing, NORTH, "turn left from east");
	beforesteps := w.steps;
	fret = explore->forward(w, 12345);
	t.asserteq(fret.kind, BLOCKED, "forward into the wall");
	t.asserteq(w.y, 1, "blocked forward keeps y");
	t.asserteq(w.facing, NORTH, "blocked forward keeps facing");
	t.asserteq(w.steps, beforesteps, "blocked forward is not a step");

	# Movement and walls.
	ret := explore->move(w, 1, 0, 12345);
	t.asserteq(ret.kind, MOVED, "move right");
	t.asserteq(w.x, 2, "x moved");
	t.asserteq(w.state.seen[1][3] != ' ', 1, "adjacent seen");
	before := w.x;
	ret = explore->move(w, -2, 0, 12345);
	t.asserteq(ret.kind, BLOCKED, "wall blocks");
	t.asserteq(w.x, before, "blocked keeps position");
	ret = explore->move(w, -10, 0, 12345);
	t.asserteq(ret.kind, BLOCKED, "out of bounds blocks");

	# Chest, fixed battle, stairs.
	w = explore->newat(fl, 6, 3);
	ret = explore->move(w, 0, 1, 12345);
	t.asserteq(ret.kind, CHEST, "chest trigger");
	t.assertseq(ret.item, "salve", "chest item");
	t.assert(ret.index == 50, "chest index");
	ret = explore->move(w, 0, 1, 12345);
	t.asserteq(ret.kind, MOVED, "chest does not retrigger");

	# Backing into a feature still fires it.  The seed cell is the
	# stairs tile at (6,5); placing the party there fires nothing.
	w = explore->newat(fl, 6, 5);
	explore->turnright(w);
	explore->turnright(w);
	t.asserteq(w.facing, SOUTH, "back test faces south");
	ret = explore->back(w, 12345);
	t.asserteq(ret.kind, CHEST, "backing into the chest fires it");
	t.assertseq(ret.item, "salve", "back chest item");

	w = explore->newat(fl, 6, 2);
	ret = explore->move(w, 0, 1, 12345);
	t.asserteq(ret.kind, FIXED, "fixed battle trigger");
	t.assertseq(ret.encounter, "stair-ambush", "fixed group");
	fixedsteps := w.steps;
	explore->turnleft(w);
	explore->turnright(w);
	t.asserteq(w.x, 6, "turning on a feature keeps x");
	t.asserteq(w.y, 3, "turning on a feature keeps y");
	t.asserteq(w.steps, fixedsteps, "turning on a feature is free");
	explore->markbattle(w, ret.index, 0);
	ret = explore->move(w, 0, -1, 12345);
	ret = explore->move(w, 0, 1, 12345);
	t.asserteq(ret.kind, FIXED, "lost fixed battle can be retried");
	explore->markbattle(w, ret.index, 1);
	ret = explore->move(w, 0, -1, 12345);
	ret = explore->move(w, 0, 1, 12345);
	t.asserteq(ret.kind, MOVED, "won fixed battle is one-shot");

	w = explore->newat(fl, 1, 2);
	ret = explore->move(w, 0, 1, 12345);
	t.asserteq(ret.kind, CHEST, "loot cache trigger");
	t.assertseq(ret.item, "loot", "loot cache item");

	w = explore->newat(fl, 3, 5);
	ret = explore->move(w, 1, 0, 12345);
	t.asserteq(ret.kind, MOVED, "a door out does not fire on step-on");
	ret = explore->activate(w);
	t.asserteq(ret.kind, EXIT, "a door out offers the way when activated");

	w = explore->newat(fl, 7, 4);
	ret = explore->move(w, 0, 1, 12345);
	t.asserteq(ret.kind, STAIRS, "stairs trigger");
	cis := tofloor(data->findfloor(cat, "cistern"));
	next := explore->descend(w, cis);
	t.assert(next != nil, "descend returns next walk");
	if(next != nil){
		t.assertseq(next.state.id, "cistern", "descended floor");
		t.asserteq(next.x, 1, "next entrance x");
		t.assertseq(w.state.id, "upper-stair", "old floor state kept");
	}

	# Town cells: shop, inn and gate are walkable features.
	townf := ref Explore->Floor("town", "Threshold", 0, 7, 5, 0, 0,
		nil, "", nil, "",
		"#######\n#E.S..#\n#.###.#\n#R...G#\n#######",
		"stone", int 16rFFD8A0FF, 180, 5, 90, 30, 1, 0, nil);
	t.assert(townf != nil, "town floor");
	if(townf != nil){
		w = explore->newat(townf, 2, 1);
		ret = explore->move(w, 1, 0, 12345);
		t.asserteq(ret.kind, MOVED, "walking past shop does not auto-enter");
		w.facing = Explore->NORTH;
		ret = explore->move(w, 0, -1, 12345);
		t.asserteq(ret.kind, SHOP, "shop triggers when facing door and stepping in");

		w = explore->newat(townf, 2, 3);
		ret = explore->move(w, -1, 0, 12345);
		t.asserteq(ret.kind, REST, "walking onto inn rests at once");

		w = explore->newat(townf, 4, 3);
		ret = explore->move(w, 1, 0, 12345);
		t.asserteq(ret.kind, MOVED, "walking onto gate does not auto-exit");
		# Backing into the gate wall while facing away must not exit.
		w.facing = Explore->WEST;
		ret = explore->move(w, 1, 0, 12345);
		t.asserteq(ret.kind, BLOCKED, "backing into gate is blocked");
		w.facing = Explore->EAST;
		ret = explore->move(w, 1, 0, 12345);
		t.asserteq(ret.kind, GATE, "town gate triggers when facing gate and stepping in");
	}

	# Boss on the last floor.
	bossf := tofloor(data->findfloor(cat, "ash-vault"));
	t.assert(bossf != nil, "boss floor");
	bossf.rate = 0;
	w = explore->newat(bossf, 7, 2);
	ret = explore->move(w, 0, 1, 12345);
	t.asserteq(ret.kind, BOSS, "boss trigger");
	t.assertseq(ret.encounter, "ash-warden", "boss enemy");
	explore->markboss(w, 1);
	ret = explore->move(w, 0, -1, 12345);
	ret = explore->move(w, 0, 1, 12345);
	t.asserteq(ret.kind, MOVED, "boss is one-shot after win");

	# Random encounter and cooldown.  Force the rate so the test is
	# about the mechanism, not a lucky seed.
	fl.rate = 100;
	fl.calm = 0;
	w = explore->newat(fl, 1, 4);
	ret = explore->move(w, 0, 1, 54321);
	t.asserteq(ret.kind, ENCOUNTER, "random encounter");
	t.assert(ret.encounter != "", "encounter id");
	t.assert(ret.count >= 1 && ret.count <= 4, "encounter group size");
	t.asserteq(w.calm, 0, "encounter resets cooldown");

	# The chance of a meeting climbs an S, and keeps the rate's mean wait.
	t.asserteq(explore->chance(8, 6, 5), 0, "no meeting in the quiet steps");
	t.asserteq(explore->chance(0, 0, 500), 0, "a floor with no rate has no meetings");
	t.asserteq(explore->chance(100, 0, 0), 100, "a rate of 100 always meets");
	for(rt := 5; rt <= 12; rt++){
		alive := 1.0;
		mean := 0.0;
		early := 0.0;
		last := 0;
		falls := 0;
		for(n := 1; n < 600; n++){
			c := explore->chance(rt, 5, n);
			if(c < last)
				falls++;
			last = c;
			mean += real n * alive * real c / 100.0;
			alive *= 1.0 - real c / 100.0;
			if(n == 5 + 50/rt)
				early = 1.0 - alive;
		}
		flat := 4.0 + 100.0 / real rt;
		t.asserteq(falls, 0, "the chance never falls while the party walks");
		t.assert(mean > flat - 1.5 && mean < flat + 1.5, "the mean wait is the rate's");
		t.assert(early < 0.25, "a meeting soon after the last is rare");
		t.asserteq(last > 2*rt, 1, "a long quiet walk nearly always ends in one");
	}

	# Same seed and same moves choose the same encounter.
	w = explore->newat(fl, 1, 4);
	w2 := explore->newat(fl, 1, 4);
	r1 := explore->move(w, 0, 1, 54321);
	r2 := explore->move(w2, 0, 1, 54321);
	t.assertseq(r1.encounter, r2.encounter, "deterministic encounter");

	# A secret door blocks like wall, sounds hollow when bumped, and opens
	# only to a search made beside it.
	smap := "#######\n#E.D..#\n#######";
	sf := ref Explore->Floor("secret-test", "Secret", 1, 7, 3,
		0, 0, nil, "", nil, "", smap, "stone",
		0, 20, 4, 170, 12, 7, 0, nil);
	sw := explore->newat(sf, 1, 1);
	ret = explore->search(sw);
	t.asserteq(ret.kind, Explore->BLOCKED, "search finds nothing away from the door");
	ret = explore->move(sw, 1, 0, 0);
	t.asserteq(ret.kind, Explore->MOVED, "walk up to the secret door");
	ret = explore->move(sw, 1, 0, 0);
	t.asserteq(ret.kind, Explore->BLOCKED, "secret door blocks like wall");
	t.assertseq(ret.item, "hollow", "secret door sounds hollow");
	t.asserteq(sw.x, 2, "blocked by the secret door");
	ret = explore->search(sw);
	t.asserteq(ret.kind, Explore->SECRET, "search finds the secret door");
	t.asserteq(ret.index, 1 * 7 + 3, "found door's cell");
	t.assert(explore->isopened(sw, 1 * 7 + 3), "found door is open");
	ret = explore->search(sw);
	t.asserteq(ret.kind, Explore->BLOCKED, "a found door is not found twice");
	ret = explore->move(sw, 1, 0, 0);
	t.asserteq(ret.kind, Explore->MOVED, "walk through the found door");
	t.asserteq(sw.x, 3, "standing in the doorway");

	# A notice is read by standing at it, every time, and is no wall.
	nmap := "#####\n#ENE#\n#####";
	nf := ref Explore->Floor("notice-test", "Notice", 1, 5, 3,
		0, 0, nil, "", nil, "", nmap, "stone",
		0, 20, 4, 170, 12, 7, 0, nil);
	nw := explore->newat(nf, 1, 1);
	ret = explore->move(nw, 1, 0, 0);
	t.asserteq(ret.kind, Explore->NOTICE, "standing at a notice reads it");
	t.asserteq(ret.index, 1 * 5 + 2, "the notice's cell");
	t.asserteq(nw.x, 2, "a notice is no wall");
	ret = explore->move(nw, 1, 0, 0);
	t.asserteq(ret.kind, Explore->MOVED, "walking on past it");
	ret = explore->move(nw, -1, 0, 0);
	t.asserteq(ret.kind, Explore->NOTICE, "and back, it is read again");

	# The town board stands in the way, and is read by walking up to it.
	kmap := "#####\n#EK.#\n#####";
	kf := ref Explore->Floor("town", "Board", 0, 5, 3,
		0, 0, nil, "", nil, "", kmap, "plaster",
		0, 20, 4, 170, 12, 7, 0, nil);
	kw := explore->newat(kf, 1, 1);
	kw.facing = Explore->EAST;
	ret = explore->move(kw, 1, 0, 0);
	t.asserteq(ret.kind, Explore->BOARD, "walking up to the town board reads it");
	t.asserteq(kw.x, 1, "and the party stands before it");
	kw.facing = Explore->NORTH;
	ret = explore->move(kw, 1, 0, 0);
	t.asserteq(ret.kind, Explore->BLOCKED, "sidling into it does not");

	# A shut door opens to a party that faces it, and is then a passage.
	# rows: "#E+.#=.#J#" would touch; a hall keeps each apart.
	df := ref Explore->Floor("door-test", "Doors", 1, 9, 3,
		0, 0, ("grout-rat", 1) :: nil, "", nil, "", "#########\n#.+.=.JM#\n#########", "", 0, 0, 0, 0, 0, 0, 0, nil);
	dw := explore->newat(df, 1, 1);
	dw.facing = WEST;
	ds := explore->move(dw, 1, 0, 0);
	t.asserteq(ds.kind, BLOCKED, "backing into a door does not open it");
	t.assertseq(ds.item, "door", "and says why");
	dw.facing = EAST;
	t.assert(explore->isshut(dw, 2, 1), "a door starts shut");
	ds = explore->forward(dw, 0);
	t.asserteq(ds.kind, Explore->DOOR, "walking at a door opens it");
	t.assert(dw.x == 1 && dw.steps == 0, "opening a door is not a step");
	t.assert(!explore->isshut(dw, 2, 1), "an opened door stays open");
	t.asserteq(explore->forward(dw, 0).kind, MOVED, "the open door is a passage");
	explore->forward(dw, 0);
	ds = explore->forward(dw, 0);
	t.asserteq(ds.kind, BLOCKED, "a gate does not open to a push");
	t.assertseq(ds.item, "gate", "and says it is a gate");
	dw.x = 5;
	ds = explore->forward(dw, 0);
	t.asserteq(ds.kind, Explore->DOOR, "a wheel turns when stepped on");
	t.asserteq(ds.count, 1, "and raises the floor's gate");
	t.assert(!explore->isshut(dw, 4, 1), "the gate is open");
	ds = explore->forward(dw, 0);
	t.asserteq(ds.kind, FIXED, "a keeper fights");
	t.assertseq(ds.encounter, "grout-rat", "it is one of the floor's own");
	explore->markbattle(dw, ds.index, 1);
	dw.x = 6;
	t.asserteq(explore->forward(dw, 0).kind, MOVED, "a beaten keeper stays beaten");

	# A maze's one-way door, spinner, darkness and hoard.
	mf := ref Explore->Floor("maze-test", "Maze", 1, 10, 3,
		0, 0, nil, "", nil, "", "##########\n#.2.Z.,,Q#\n##########", "", 0, 0, 0, 0, 0, 0, 0, nil);
	mz := explore->newat(mf, 1, 1);
	mz.facing = EAST;
	ms := explore->forward(mz, 0);
	t.asserteq(ms.kind, Explore->DOOR, "a one-way door opens from its handle's side");
	t.asserteq(mz.x, 3, "and puts the party through");
	mz.facing = WEST;
	ms = explore->forward(mz, 0);
	t.asserteq(ms.kind, BLOCKED, "it has no handle on the far side");
	t.asserteq(mz.x, 3, "and does not let the party back");
	t.asserteq(mz.state.seen[1][4], '.', "a spinner looks like floor");
	for(si := 0; si < 3; si++){
		mz.x = 3;
		mz.facing = EAST;
		ms = explore->forward(mz, si * 7);
		t.asserteq(ms.kind, Explore->SPIN, "a spinner turns the party each time");
		t.assert(mz.x == 4 && mz.facing != EAST, "it is set down facing elsewhere");
	}
	t.asserteq(mz.state.seen[1][4], 'Z', "a spinner stepped on is on the map");
	t.asserteq(mz.state.seen[1][6], ' ', "the dark is not mapped from outside");
	mz.x = 5;
	mz.facing = EAST;
	explore->forward(mz, 0);
	explore->forward(mz, 0);
	t.assert(explore->indark(mz), "the party walks in the dark");
	t.asserteq(mz.state.seen[1][8], ' ', "and maps nothing from it");
	ms = explore->forward(mz, 0);
	t.asserteq(ms.kind, CHEST, "the hoard opens");
	t.assertseq(ms.item, "hoard", "as a hoard");

	# Rune-lever puzzle: the stair is sealed until the lever turns.
	lmap := "######\n#E..>#\n#.##.#\n#..L.#\n######";
	lf := ref Explore->Floor("lever-test", "Levers", 1, 6, 5,
		0, 0, nil, "", nil, "", lmap, "stone",
		0, 20, 4, 170, 12, 7, 0, nil);
	lw := explore->newat(lf, 1, 1);
	ret = explore->move(lw, 1, 0, 0);
	ret = explore->move(lw, 1, 0, 0);
	ret = explore->move(lw, 1, 0, 0);
	t.asserteq(ret.kind, 16, "sealed stair reports LEVER");
	t.assertseq(ret.item, "sealed", "sealed stair item");
	ret = explore->move(lw, -1, 0, 0);
	ret = explore->move(lw, -1, 0, 0);
	ret = explore->move(lw, -1, 0, 0);
	ret = explore->move(lw, 0, 1, 0);
	ret = explore->move(lw, 0, 1, 0);
	ret = explore->move(lw, 1, 0, 0);
	ret = explore->move(lw, 1, 0, 0);
	t.asserteq(ret.kind, 16, "stepping on lever reports LEVER");
	t.asserteq(ret.count, 0, "last lever clears the seal");
	ret = explore->move(lw, 1, 0, 0);
	ret = explore->move(lw, 0, -1, 0);
	ret = explore->move(lw, 0, -1, 0);
	t.asserteq(ret.kind, STAIRS, "opened stair descends");

	# A door out at a room centre, surrounded by floor, still
	# does not fire on step-on; the party stands in it and
	# chooses with activate.
	pmap := "#####\n#EX.#\n#...#\n#####";
	pf := ref Explore->Floor("portal-test", "Portal", 1, 5, 4,
		0, 0, nil, "", nil, "", pmap, "stone",
		0, 20, 4, 170, 12, 7, 0, nil);
	pw := explore->newat(pf, 1, 1);
	ret = explore->move(pw, 1, 0, 0);
	t.asserteq(ret.kind, MOVED, "a door out does not fire on step-on");
	ret = explore->activate(pw);
	t.asserteq(ret.kind, EXIT, "and offers it from the middle of a room");

	finish(t);
}

tofloor(f: ref Data->Floor): ref Explore->Floor
{
	if(f == nil)
		return nil;
	return ref Explore->Floor(f.id, f.name, f.depth, f.width, f.height,
		f.rate, f.calm, f.encounters, f.fixedgroup, f.chests, f.boss, f.map,
		f.material, f.lightcolor, f.lightpower, f.lightrange, f.ambient,
		f.fog, f.roomseed, f.outdoor, nil);
}

finish(t: ref T)
{
	if(testing->done(t)){
		testing->summary(1, 0, 0);
		return;
	}
	testing->summary(1, 1, 0);
	raise "fail:explore tests failed";
}
