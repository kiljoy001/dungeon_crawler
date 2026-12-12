implement TrailReturnTest;

include "sys.m";
	sys: Sys;

include "draw.m";

include "testing.m";
	testing: Testing;
	T: import testing;

include "game.m";
	game: Game;
	State: import game;

TrailReturnTest: module {
	init: fn(ctxt: ref Draw->Context, args: list of string);
};

stderr: ref Sys->FD;
data: Data;
explore: Explore;

init(nil: ref Draw->Context, nil: list of string)
{
	sys = load Sys Sys->PATH;
	stderr = sys->fildes(2);
	testing = load Testing Testing->PATH;
	game = load Game Game->PATH;
	data = load Data Data->PATH;
	explore = load Explore Explore->PATH;
	if(testing == nil || game == nil || data == nil || explore == nil){
		sys->fprint(stderr, "trail_return_test: cannot load a module: %r\n");
		raise "fail:load";
	}
	testing->init();
	t := testing->newT("trail_return");

	(cat, err) := data->loaddir("/data");
	t.assert(cat != nil, "load /data: "+err);
	if(cat == nil){ finish(t); return; }

	# The trail-return enemies must resolve in the real catalog.
	t.assert(data->findenemy(cat, "briar-hound") != nil,
		"briar-hound resolves");
	t.assert(data->findenemy(cat, "carrion-crow") != nil,
		"carrion-crow resolves");

	(g, e2) := game->newrun(cat, big 12345);
	t.assert(g != nil, "new run: "+e2);
	if(g == nil){ finish(t); return; }

	e3 := game->returnTrail(g, 0);
	t.assert(e3 == nil, "return trail: "+e3);
	t.assertseq(g.walk.f.id, "trail-return", "on the return trail");

	# A fight against each trail-return enemy must start.
	for(ids := "briar-hound" :: "carrion-crow" :: nil; ids != nil;
			ids = tl ids){
		step := ref Explore->Step(Explore->ENCOUNTER, 0, 1, "", hd ids);
		be := game->startbattle(g, step);
		t.assert(be == nil, "battle starts vs "+hd ids+": "+be);
		t.assert(g.battle != nil, "battle state vs "+hd ids);
		if(g.battle != nil){
			game->endbattle(g);
			g.battle = nil;
			g.flow = nil;
		}
	}

	# The return-trail chest holds generated loot (the "loot" table).
	ce := game->chest(g, "loot");
	t.assert(ce == nil, "loot chest opens: "+ce);
	t.assert(g.drops != nil, "loot chest drops an item");

	finish(t);
}

finish(t: ref T)
{
	if(testing->done(t)){
		testing->summary(1, 0, 0);
		return;
	}
	testing->summary(1, 1, 0);
	raise "fail:trail return tests failed";
}
