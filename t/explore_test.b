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
	BLOCKED, MOVED, CHEST, FIXED, BOSS, STAIRS, ENCOUNTER: import explore;

ExploreTest: module {
	init: fn(ctxt: ref Draw->Context, args: list of string);
};

stderr: ref Sys->FD;
data: Data;
rng: Rng;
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
	rng = load Rng Rng->PATH;
	if(rng == nil){
		sys->fprint(stderr, "explore_test: cannot load %s: %r\n", Rng->PATH);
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
	fl := data->findfloor(cat, "upper-stair");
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
	t.assertseq(w.state.id, "upper-stair", "floor state id");
	ws := explore->newstate(fl, w.state, 2, 1, 7, 3);
	t.assert(ws != nil, "newstate walk");
	if(ws != nil){
		t.asserteq(ws.x, 2, "newstate x");
		t.asserteq(ws.steps, 7, "newstate steps");
		t.asserteq(ws.calm, 3, "newstate calm");
		t.assertseq(ws.state.seen[1], w.state.seen[1], "newstate seen");
	}
	t.assert(w.state.seen[1][1] != ' ', "entrance seen");
	t.assert(w.state.seen[1][9] == ' ', "distance is fogged");

	# Movement and walls.
	ret := explore->move(w, 1, 0, rng->new(big 1));
	t.asserteq(ret.kind, MOVED, "move right");
	t.asserteq(w.x, 2, "x moved");
	t.asserteq(w.state.seen[1][3] != ' ', 1, "adjacent seen");
	before := w.x;
	ret = explore->move(w, -2, 0, rng->new(big 1));
	t.asserteq(ret.kind, BLOCKED, "wall blocks");
	t.asserteq(w.x, before, "blocked keeps position");
	ret = explore->move(w, -10, 0, rng->new(big 1));
	t.asserteq(ret.kind, BLOCKED, "out of bounds blocks");

	# Chest, fixed battle, stairs.
	w = explore->newat(fl, 6, 3);
	ret = explore->move(w, 0, 1, rng->new(big 1));
	t.asserteq(ret.kind, CHEST, "chest trigger");
	t.assertseq(ret.item, "salve", "chest item");
	t.assert(ret.index == 50, "chest index");
	ret = explore->move(w, 0, 1, rng->new(big 1));
	t.asserteq(ret.kind, MOVED, "chest does not retrigger");

	w = explore->newat(fl, 6, 2);
	ret = explore->move(w, 0, 1, rng->new(big 1));
	t.asserteq(ret.kind, FIXED, "fixed battle trigger");
	t.assertseq(ret.encounter, "stair-ambush", "fixed group");
	explore->markbattle(w, ret.index, 0);
	ret = explore->move(w, 0, -1, rng->new(big 1));
	ret = explore->move(w, 0, 1, rng->new(big 1));
	t.asserteq(ret.kind, FIXED, "lost fixed battle can be retried");
	explore->markbattle(w, ret.index, 1);
	ret = explore->move(w, 0, -1, rng->new(big 1));
	ret = explore->move(w, 0, 1, rng->new(big 1));
	t.asserteq(ret.kind, MOVED, "won fixed battle is one-shot");

	w = explore->newat(fl, 7, 4);
	ret = explore->move(w, 0, 1, rng->new(big 1));
	t.asserteq(ret.kind, STAIRS, "stairs trigger");
	cis := data->findfloor(cat, "cistern");
	next := explore->descend(w, cis);
	t.assert(next != nil, "descend returns next walk");
	if(next != nil){
		t.assertseq(next.state.id, "cistern", "descended floor");
		t.asserteq(next.x, 1, "next entrance x");
		t.assertseq(w.state.id, "upper-stair", "old floor state kept");
	}

	# Boss on the last floor.
	bossf := data->findfloor(cat, "ash-vault");
	t.assert(bossf != nil, "boss floor");
	bossf.rate = 0;
	w = explore->newat(bossf, 7, 2);
	ret = explore->move(w, 0, 1, rng->new(big 1));
	t.asserteq(ret.kind, BOSS, "boss trigger");
	t.assertseq(ret.encounter, "ash-warden", "boss enemy");
	explore->markboss(w, 1);
	ret = explore->move(w, 0, -1, rng->new(big 1));
	ret = explore->move(w, 0, 1, rng->new(big 1));
	t.asserteq(ret.kind, MOVED, "boss is one-shot after win");

	# Random encounter and cooldown.  Force the rate so the test is
	# about the mechanism, not a lucky seed.
	fl.rate = 100;
	fl.calm = 0;
	w = explore->newat(fl, 1, 2);
	ret = explore->move(w, 0, 1, rng->new(big 5));
	t.asserteq(ret.kind, ENCOUNTER, "random encounter");
	t.assert(ret.encounter != "", "encounter id");
	t.assert(ret.count >= 1 && ret.count <= 4, "encounter group size");
	t.asserteq(w.calm, 0, "encounter resets cooldown");

	# Same seed and same moves choose the same encounter.
	w = explore->newat(fl, 1, 2);
	w2 := explore->newat(fl, 1, 2);
	r1 := explore->move(w, 0, 1, rng->new(big 5));
	r2 := explore->move(w2, 0, 1, rng->new(big 5));
	t.assertseq(r1.encounter, r2.encounter, "deterministic encounter");

	finish(t);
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
