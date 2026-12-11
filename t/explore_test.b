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
	t.asserteq(ret.kind, EXIT, "waystone portal fires on step-on");
	w.facing = Explore->SOUTH;
	ret = explore->move(w, 0, 1, 12345);
	t.asserteq(ret.kind, EXIT, "waystone still offers exit from its tile");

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
		"stone", int 16rFFD8A0FF, 180, 5, 90, 30, 1, 0);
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
		t.asserteq(ret.kind, MOVED, "walking onto inn does not auto-enter");
		w.facing = Explore->WEST;
		ret = explore->move(w, -1, 0, 12345);
		t.asserteq(ret.kind, REST, "inn triggers when facing door and stepping in");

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

	# Same seed and same moves choose the same encounter.
	w = explore->newat(fl, 1, 4);
	w2 := explore->newat(fl, 1, 4);
	r1 := explore->move(w, 0, 1, 54321);
	r2 := explore->move(w2, 0, 1, 54321);
	t.assertseq(r1.encounter, r2.encounter, "deterministic encounter");

	# Rune-lever puzzle: the stair is sealed until the lever turns.
	lmap := "######\n#E..>#\n#.##.#\n#..L.#\n######";
	lf := ref Explore->Floor("lever-test", "Levers", 1, 6, 5,
		0, 0, nil, "", nil, "", lmap, "stone",
		0, 20, 4, 170, 12, 7, 0);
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

	# Waystone portal fires on step-on, even at a room centre
	# surrounded by floor (where the doorway rule can never fire).
	pmap := "#####\n#EX.#\n#...#\n#####";
	pf := ref Explore->Floor("portal-test", "Portal", 1, 5, 4,
		0, 0, nil, "", nil, "", pmap, "stone",
		0, 20, 4, 170, 12, 7, 0);
	pw := explore->newat(pf, 1, 1);
	ret = explore->move(pw, 1, 0, 0);
	t.asserteq(ret.kind, EXIT, "waystone portal fires on step-on");

	finish(t);
}

tofloor(f: ref Data->Floor): ref Explore->Floor
{
	if(f == nil)
		return nil;
	return ref Explore->Floor(f.id, f.name, f.depth, f.width, f.height,
		f.rate, f.calm, f.encounters, f.fixedgroup, f.chests, f.boss, f.map,
		f.material, f.lightcolor, f.lightpower, f.lightrange, f.ambient,
		f.fog, f.roomseed, f.outdoor);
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
