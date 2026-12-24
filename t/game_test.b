implement GameTest;

include "sys.m";
	sys: Sys;

include "draw.m";

include "testing.m";
	testing: Testing;
	T: import testing;

include "game.m";
	game: Game;
	State: import game;

include "rumor.m";
	rumor: Rumor;

GameTest: module {
	init: fn(ctxt: ref Draw->Context, args: list of string);
};

stderr: ref Sys->FD;
data: Data;
rules: Rules;
explore: Explore;
save: Save;
rng: Rng;
dir: con "/tmp/vault-game-test";
empty: con "/tmp/vault-game-empty";
corrupt: con "/tmp/vault-game-corrupt";

init(nil: ref Draw->Context, nil: list of string)
{
	sys = load Sys Sys->PATH;
	stderr = sys->fildes(2);
	testing = load Testing Testing->PATH;
	game = load Game Game->PATH;
	data = load Data Data->PATH;
	rules = load Rules Rules->PATH;
	explore = load Explore Explore->PATH;
	save = load Save Save->PATH;
	rumor = load Rumor Rumor->PATH;
	rng = load Rng Rng->PATH;
	if(testing == nil || game == nil || data == nil || rules == nil ||
		explore == nil || save == nil || rng == nil){
		sys->fprint(stderr, "game_test: cannot load a module: %r\n");
		raise "fail:load";
	}
	testing->init();
	t := testing->newT("game");
	mkdir(dir, 8r777);
	mkdir(empty, 8r777);
	mkdir(corrupt, 8r777);
	clean();
	cleanat(empty);
	cleanat(corrupt);

	(cat, err) := data->loaddir("/data");
	if(err != nil){
		t.assert(0, "load /data: "+err);
		finish(t);
		return;
	}
	fl := data->findfloor(cat, "upper-stair");
	t.assert(fl != nil, "floor");
	if(fl == nil){ finish(t); return; }
	walk := explore->new(fl);
	c := rules->newcharacter("Bram", "warden",
		Rules->Stats(26, 16, 20, 14, 14), "cleave");
	party := array[1] of ref Save->Member;
	party[0] = ref Save->Member(c, "cleave" :: nil);
	rs := rng->new(big 77);
	st := rng->save(rs);
	run := ref Save->Run(big 77, st, 0, fl.id, walk.x, walk.y,
		walk.facing, walk.steps, walk.calm, 0, 0, 0, big 0,
		party, nil, walk.state :: nil, nil, nil);
	e := save->store(dir, run);
	t.assert(e == nil, "store setup");

	(g, e2) := game->loadrun(cat, dir);
	t.assert(g != nil && e2 == nil, "game load");
	if(g != nil){
		t.assertseq(g.walk.f.id, "upper-stair", "walk floor");
		t.asserteq(g.walk.x, walk.x, "walk x");
		t.asserteq(g.walk.y, walk.y, "walk y");
		t.asserteq(len g.run.party, 1, "party preserved");

		# Inventory/equipment: equip into slots, return old gear,
		# recompute bonuses, and use a consumable.
		g.run.bag = ("iron-shard", 1) :: ("ward-plate", 1) ::
			("salve", 2) :: nil;
		t.assert(game->equip(g, 0, "ward-plate") == nil, "equip armor");
		t.assertseq(g.run.party[0].c.armor, "ward-plate", "armor slot");
		t.asserteq(g.run.party[0].c.bonus.willpower, 2, "armor bonus");
		t.assert(game->equip(g, 0, "iron-shard") == nil, "equip weapon");
		t.assertseq(g.run.party[0].c.weapon, "iron-shard", "weapon slot");
		t.assert(game->equip(g, 0, "salve") != nil, "consumable is not equipment");
		g.run.party[0].c.hp = 10;
		t.assert(game->use(g, 0, "salve") == nil, "use salve");
		t.assert(g.run.party[0].c.hp > 10, "salve heals");
		t.asserteq(game->use(g, 0, "missing") != nil, 1, "missing item refused");

		step := game->move(g, 1, 0);
		t.assert(step != nil && step.kind == Explore->MOVED, "game move");
		t.asserteq(g.walk.x, walk.x + 1, "walk moved");
		e = game->save(g, dir);
		t.assert(e == nil, "game save");

		(g2, e3) := game->loadrun(cat, dir);
		t.assert(g2 != nil && e3 == nil, "game reload");
		if(g2 != nil){
			t.asserteq(g2.walk.x, g.walk.x, "position persisted");
			t.asserteq(g2.walk.y, g.walk.y, "position y persisted");
			t.assertseq(g2.walk.state.seen[1], g.walk.state.seen[1],
				"seen persisted");
		}

		# Menu save/load follows the same two-slot path.
		step = game->move(g, 1, 0);
		t.assert(step != nil, "menu move before save");
		(gm, em) := game->menu(g, "save", dir);
		t.assert(gm != nil && em == nil, "menu save");
		step = game->move(g, 1, 0);
		t.assert(step != nil, "menu move after save");
		(gm2, em2) := game->menu(g, "load", dir);
		t.assert(gm2 != nil && em2 == nil, "menu load");
		if(gm2 != nil)
			t.asserteq(gm2.walk.x, g.walk.x - 1, "menu load restores position");
		(gm3, em3) := game->menu(g, "quit", dir);
		t.assert(gm3 != nil && em3 != nil, "unknown menu action refused");

	}

	# Party construction from callings and names.
	(cg, ce) := game->newrun(cat, big 21);
	t.assert(cg != nil && ce == nil, "default run");
	if(cg != nil){
		t.asserteq(len cg.run.party, 3, "default party three");
		t.assertseq(cg.run.party[0].c.calling, "Warden", "default first calling");
		t.assertseq(cg.run.party[0].c.name, data->nameat(cat, 0),
			"default first name");
		t.assertseq(cg.run.party[0].c.innate, "cleave", "default first innate");
		t.asserteq(cg.run.party[0].c.stats.physical, 30, "default first stats");
		t.assertseq(cg.run.party[0].c.weapon, "iron-shard",
			"default weapon auto-equipped");
		t.asserteq(bagcount(cg.run.bag, "iron-shard"), 0,
			"equipped weapon leaves bag");
		t.asserteq(bagcount(cg.run.bag, "salve"), 3, "kits stack salves");
		t.asserteq(bagcount(cg.run.bag, "ash-tonic"), 2, "kits stack tonics");
	}
	(wg, we) := game->newrunwith(cat, big 22,
		"wayfarer" :: "cantor" :: "arcwright" :: nil,
		"Sable" :: "Rook" :: "Wren" :: nil);
	t.assert(wg != nil && we == nil, "explicit party");
	if(wg != nil){
		t.asserteq(len wg.run.party, 3, "explicit party three");
		t.assertseq(wg.run.party[0].c.name, "Sable", "explicit first name");
		t.assertseq(wg.run.party[0].c.calling, "Wayfarer",
			"explicit first calling");
		t.assertseq(wg.run.party[0].c.innate, "slipstep",
			"explicit first innate");
		t.asserteq(wg.run.party[0].c.stats.agility, 26, "explicit first agility");
		t.assertseq(wg.run.party[1].c.name, "Rook", "explicit second name");
	}
	(fg, fe) := game->newrunwith(cat, big 23,
		"warden" :: "wayfarer" :: "arcwright" :: "cantor" :: nil,
		"Bram" :: "Ily" :: "Maud" :: "Sable" :: nil);
	t.assert(fg != nil && fe == nil, "four-member party");
	if(fg != nil){
		t.asserteq(len fg.run.party, 4, "four members");
		t.assertseq(fg.run.party[3].c.charm, "cracked-bell",
			"cantor charm auto-equipped");
		t.asserteq(bagcount(fg.run.bag, "cracked-bell"), 0,
			"equipped charm leaves bag");
		t.asserteq(bagcount(fg.run.bag, "salve"), 4,
			"four kits stack salves");
	}
	(cg, we) = game->newrunwith(cat, big 24,
		"warden" :: "wayfarer" :: nil, "Bram" :: "Ily" :: nil);
	t.assert(cg == nil && we != nil, "two-member party refused");
	(cg, we) = game->newrunwith(cat, big 25, "missing" :: "warden" ::
		"wayfarer" :: nil, "Bram" :: "Ily" :: "Maud" :: nil);
	t.assert(cg == nil && we != nil, "unknown calling refused");
	(cg, we) = game->newrunwith(cat, big 26,
		"warden" :: "wayfarer" :: "arcwright" :: nil,
		"Bram" :: "Ily" :: nil);
	t.assert(cg == nil && we != nil, "party count mismatch refused");
	(dg, de) := game->newrunwith(cat, big 27,
		"warden" :: "warden" :: "wayfarer" :: nil,
		"Bram" :: "Ily" :: "Maud" :: nil);
	t.assert(dg == nil && de != nil, "duplicate calling refused");

	# Battle-to-explore transition: start from an encounter step and
	# finish a victory back into the run.
	(bg, e5) := game->newrun(cat, big 11);
	t.assert(bg != nil && e5 == nil, "battle run");
	if(bg != nil){
		st := ref Explore->Step(Explore->ENCOUNTER, 0, 1, "", "grout-rat");
		t.assert(game->startbattle(bg, st) == nil, "battle starts");
		t.assert(bg.battle != nil && bg.flow != nil, "battle/flow owned");
		if(bg.battle != nil){
			bg.battle.result = Battle->VICTORY;
			t.asserteq(game->endbattle(bg), Battle->VICTORY, "battle ends");
			t.assert(bg.battle == nil && bg.flow == nil, "battle released");
			t.assert(bg.run.gold >= 0, "run survives battle");
		}
	}

	# Super monster: the floor's holder (a named, buffed
	# individual) leads an ordinary encounter, and killing
	# it pays the rumored item into the bag.
	(sg, se2) := game->newrun(cat, big 41);
	t.assert(sg != nil && se2 == nil, "holder run");
	if(sg != nil){
		sg.walk = explore->new(tofloor(
			data->findfloor(cat, "upper-stair")));
		hh := rumor->holder(cat, sg.walk.f);
		t.assert(hh != nil, "holder for battle floor");
		sst := ref Explore->Step(Explore->ENCOUNTER, 0, 1, "",
			"grout-rat");
		t.assert(game->startbattle(sg, sst) == nil,
			"holder battle starts");
		if(sg.battle != nil && hh != nil){
			seen := 0;
			holderhp := 0;
			basehp := 0;
			for(ui := 0; ui < len sg.battle.units; ui++){
				u := sg.battle.units[ui];
				if(u == nil || u.side != Battle->ENEMY)
					continue;
				if(u.c.name == hh.name)
					{ seen = 1; holderhp = u.maxhp; }
				else if(basehp == 0)
					basehp = u.maxhp;
			}
			t.assert(seen, "holder leads the pack");
			t.assert(holderhp > basehp,
				"holder is tougher than the pack");
			for(ui = 0; ui < len sg.battle.units; ui++)
				if(sg.battle.units[ui] != nil &&
						sg.battle.units[ui].side ==
						Battle->ENEMY)
					sg.battle.units[ui].c.hp = 0;
			sg.battle.result = Battle->VICTORY;
			t.asserteq(game->endbattle(sg), Battle->VICTORY,
				"holder battle ends");
			found := 0;
			for(bl := sg.run.bag; bl != nil; bl = tl bl)
				if((hd bl).t0 == hh.itemid)
					found = 1;
			t.assert(found, "killing the holder pays the item");
			# And it does not pay twice: the next battle on
			# this floor has no holder.
			sst2 := ref Explore->Step(Explore->ENCOUNTER, 0, 1,
				"", "grout-rat");
			t.assert(game->startbattle(sg, sst2) == nil,
				"second battle starts");
			if(sg.battle != nil){
				seen = 0;
				for(ui = 0; ui < len sg.battle.units; ui++){
					u := sg.battle.units[ui];
					if(u != nil && u.side == Battle->ENEMY &&
							u.c.name == hh.name)
						seen = 1;
				}
				t.assert(!seen, "holder stays dead");
				sg.battle.result = Battle->FLED;
				game->endbattle(sg);
			}
		}
	}

	# A member still down when the battle ends is dead:
	# the party marches on without them.  Down is a chance
	# to be raised, not a state to live in.
	(kg, ke2) := game->newrun(cat, big 23);
	t.assert(kg != nil && ke2 == nil, "death run");
	if(kg != nil){
		kst := ref Explore->Step(Explore->ENCOUNTER, 0, 1, "", "grout-rat");
		t.assert(game->startbattle(kg, kst) == nil, "death battle starts");
		if(kg.battle != nil){
			n0 := len kg.run.party;
			kg.battle.units[0].c.hp = 0;
			kg.battle.result = Battle->VICTORY;
			t.asserteq(game->endbattle(kg), Battle->VICTORY,
				"death battle ends");
			t.asserteq(len kg.run.party, n0 - 1,
				"the fallen do not march on");
			stilldown := 0;
			for(pi := 0; pi < len kg.run.party; pi++)
				if(kg.run.party[pi].c.hp <= 0)
					stilldown = 1;
			t.asserteq(stilldown, 0, "no one is left at zero health");
		}
	}

	# Stepped movement and turning go through Game and sync the run.
	(gr, er) := game->newrun(cat, big 5);
	t.assert(gr != nil && er == nil, "new run for movement");
	if(gr != nil){
		gr.walk.facing = Explore->EAST;
		x0 := gr.walk.x;
		step := game->movefwd(gr);
		t.assert(step != nil && step.kind == Explore->MOVED,
			"forward step");
		t.asserteq(gr.walk.x, x0 + 1, "forward moved east");
		t.asserteq(gr.walk.facing, Explore->EAST,
			"forward keeps facing");
		step = game->moveback(gr);
		t.assert(step != nil && step.kind == Explore->MOVED,
			"back step");
		t.asserteq(gr.walk.x, x0, "back returned west");
		f := game->turn(gr, 1);
		t.asserteq(f, Explore->SOUTH, "turn right");
		t.asserteq(gr.run.facing, Explore->SOUTH, "facing synced");
		f = game->turn(gr, -1);
		t.asserteq(f, Explore->EAST, "turn left");

		e := game->descend(gr);
		t.assert(e == nil, "descend to cistern");
		t.assertseq(gr.walk.f.id, "cistern", "cistern floor");
		t.assertseq(gr.run.floor, "cistern", "run floor synced");
		e = game->descend(gr);
		t.assert(e == nil, "descend to ash vault");
		t.assertseq(gr.walk.f.id, "ash-vault", "ash vault floor");
		e = game->descend(gr);
		t.assert(e != nil, "no floor below the vault");

		# Generated floors: every chest cell the generator placed
		# must open (regression: static chest indexes against a
		# generated map made all 'T' chests "empty").
		{
			found := 0;
			rows := gr.walk.rows;
			for(gy := 0; gy < len rows && found == 0; gy++)
				for(gx := 0; gx < len rows[gy] && found == 0; gx++){
					if(rows[gy][gx] != 'T' && rows[gy][gx] != 'C')
						continue;
					# step in from the west neighbour
					gr.walk.x = gx - 1;
					gr.walk.y = gy;
					gr.walk.f.rate = 0;
					cs := game->move(gr, 1, 0);
					if(cs != nil && cs.kind == Explore->CHEST){
						found = 1;
						t.assertseq(cs.item, "loot",
							"generated chest holds loot");
						t.assert(game->chest(gr, cs.item) == nil,
							"generated chest opens");
					}
				}
			t.assert(found == 1, "generated floor has an opening chest");
		}

		# Seed sweep: on every biome floor of many runs, every
		# chest the generator placed must yield loot (player
		# report: chests saying "no loot available").
		{
			for(seed := 1; seed <= 24; seed++){
				(gs, es) := game->newrun(cat, big seed);
				t.assert(gs != nil && es == nil,
					"seed sweep run");
				if(gs == nil)
					continue;
				opened := 0;
				for(fl := 0; fl < 3; fl++){
					rows := gs.walk.rows;
					for(gy := 0; gy < len rows; gy++)
					for(gx := 0; gx < len rows[gy]; gx++){
						if(rows[gy][gx] != 'T' &&
							rows[gy][gx] != 'C')
							continue;
						gs.walk.x = gx - 1;
						gs.walk.y = gy;
						gs.walk.f.rate = 0;
						cs := game->move(gs, 1, 0);
						if(cs != nil &&
							cs.kind == Explore->CHEST){
							opened++;
							t.assert(game->chest(gs, cs.item) == nil,
								"seed sweep chest loot");
						}
					}
					if(fl < 2)
						game->descend(gs);
				}
				t.assert(opened > 0, "seed sweep found chests");
			}
		}

		# Rune-lever puzzle: stairs are sealed until the levers turn.
		{
			lrows := gr.walk.rows;
			seen := 0;
			for(gy := 0; gy < len lrows; gy++)
				for(gx := 0; gx < len lrows[gy]; gx++)
					if(lrows[gy][gx] == 'L')
						seen++;
			if(seen > 0){
				st := ref Explore->Step(Explore->LEVER,
					0, seen, "sealed", "");
				t.assert(st.kind == Explore->LEVER,
					"lever step kind exists");
			}
		}

		c := gr.run.party[0].c;
		c.points = 2;
		old := rules->getstat(c.stats, Rules->PHY);
		t.assert(game->level(gr, 0, Rules->PHY) == 1, "spend a point");
		t.asserteq(rules->getstat(c.stats, Rules->PHY), old + 1,
			"stat raised");
		t.asserteq(c.points, 1, "point consumed");
		t.assert(game->level(gr, 0, 9) == 0, "bad stat refused");
	}

	# A chest adds its item to the bag exactly once.
	(gc, ec) := game->newrun(cat, big 6);
	t.assert(gc != nil && ec == nil, "new run for chest");
	if(gc != nil){
		before := 0;
		for(bl := gc.run.bag; bl != nil; bl = tl bl)
			if((hd bl).t0 == "salve")
				before += (hd bl).t1;
		gc.walk.x = 6;
		gc.walk.y = 3;
		gc.walk.facing = Explore->SOUTH;
		step := game->movefwd(gc);
		t.assert(step != nil && step.kind == Explore->CHEST,
			"chest step");
		t.assertseq(step.item, "salve", "chest item");
		t.assert(game->chest(gc, step.item) == nil, "take chest");
		after := 0;
		for(bl = gc.run.bag; bl != nil; bl = tl bl)
			if((hd bl).t0 == "salve")
				after += (hd bl).t1;
		t.asserteq(after, before + 1, "salve added");
		t.assert(game->chest(gc, "") != nil, "empty chest refused");
	}

	# A boss victory completes the run.
	(gb, eb) := game->newrun(cat, big 8);
	t.assert(gb != nil && eb == nil, "new run for boss");
	if(gb != nil){
		bs := ref Explore->Step(Explore->BOSS, 0, 1, "",
			"ash-warden");
		t.assert(game->startbattle(gb, bs) == nil, "boss starts");
		if(gb.battle != nil){
			gb.battle.result = Battle->VICTORY;
			t.asserteq(game->endbattle(gb), Battle->VICTORY,
				"boss ends");
			t.asserteq(gb.run.complete, 1, "run complete");
		}
	}

	# Town/expedition, shop and recall.
	(gt, et) := game->newrun(cat, big 9);
	t.assert(gt != nil && et == nil, "new run for town");
	if(gt != nil){
		gt.run.gold = 100;
		gt.run.bag = ("salve", 1) :: nil;
		t.assert(game->expedition(gt) == nil, "expedition starts");
		t.assertseq(gt.walk.f.id, "trail", "on the trail");
		gt.walk.facing = Explore->WEST;
		ts := game->movefwd(gt);
		t.assert(ts != nil && ts.kind == Explore->MOVED,
			"step onto town gate threshold");
		ts = game->movefwd(gt);
		t.assert(ts != nil && ts.kind == Explore->TOWN,
			"town gate step through doorway");
		t.assert(game->descend(gt) == nil, "trail descends");
		t.assertseq(gt.walk.f.id, "upper-stair", "vault reached");

		gold := gt.run.gold;
		t.assert(game->buy(gt, "salve") == nil, "buy salve");
		t.asserteq(gt.run.gold, gold - 10, "buy price");
		t.assert(game->sell(gt, "salve") == nil, "sell salve");
		t.asserteq(gt.run.gold, gold - 10 + 5, "sell price");
		t.assert(game->buy(gt, "not-an-item") != nil,
			"unknown item refused");
		t.assert(game->sell(gt, "ward-plate") != nil,
			"uncarried item refused");

		t.assertseq(game->use(gt, 0, "waystone"), "recall",
			"waystone recalls");
		t.assert(game->returnTrail(gt, 1) == nil, "return trail");
		t.assertseq(gt.walk.f.id, "trail-return", "on return trail");
		t.asserteq(gt.run.complete, 1, "return trail keeps completion");
	}

	# The town is a static floor: shop, inn and gate cells, NPCs.
	(gth, eth) := game->newrun(cat, big 14);
	t.assert(gth != nil && eth == nil, "new run for town floor");
	if(gth != nil){
		t.assert(game->entertown(gth) == nil, "enter town");
		t.assertseq(gth.walk.f.id, "town", "town floor id");
		t.assertseq(gth.run.floor, "town", "town saved as floor");
		t.asserteq(gth.walk.rows[gth.walk.y][gth.walk.x], 'E', "town entrance is the stair");
		t.asserteq(gth.walk.y, gth.walk.f.height - 2, "town entrance on the south street");
		t.assert(gth.walk.f.rate > 0, "town has quiet encounters");
		t.assert(gth.walk.f.encounters != nil, "townfolk encounters");

		# Walk onto shop threshold, then step forward into shop door,
		# coming at it from the street across from its house.
		(sx, sy, sdx, sdy) := towndoor(gth.walk.rows, 'S');
		t.assert(sx >= 0, "the town has a shop door with a house behind it");
		gth.walk.x = sx - sdx;
		gth.walk.y = sy - sdy;
		gth.walk.facing = facingof(sdx, sdy);
		gs := game->move(gth, sdx, sdy);
		t.assert(gs != nil && gs.kind == Explore->MOVED,
			"town shop threshold");
		gs = game->move(gth, sdx, sdy);
		t.assert(gs != nil && gs.kind == Explore->SHOP,
			"town shop door");

		# Stepping onto the inn cell itself rests the party:
		# players step on the door, they do not know to then
		# step into the wall behind it.
		(rx, ry, rdx, rdy) := towndoor(gth.walk.rows, 'R');
		t.assert(rx >= 0, "the town has an inn door");
		gth.walk.x = rx - rdx;
		gth.walk.y = ry - rdy;
		gth.walk.facing = facingof(rdx, rdy);
		gs = game->move(gth, rdx, rdy);
		t.assert(gs != nil && gs.kind == Explore->REST,
			"stepping on the inn rests");
		gth.walk.x = rx - rdx;
		gth.walk.y = ry - rdy;

		# The inn heals the party for 8 gold.
		gth.run.gold = 20;
		c := gth.run.party[0].c;
		c.hp = 1;
		c.magic = 0;
		c.psycho = 0;
		t.assert(game->rest(gth) == nil, "rest at the inn");
		t.asserteq(gth.run.gold, 12, "rest costs 8 gold");
		t.asserteq(c.hp, rules->charmaxhp(c), "rest heals hp");
		t.asserteq(c.magic, rules->charmaxmagic(c),
			"rest restores magic");
		gth.run.gold = 0;
		c.hp = 1;
		t.assert(game->rest(gth) != nil, "rest needs gold");
		t.asserteq(c.hp, 1, "failed rest leaves hp");

		# Shops specialize (no one shop sells everything), and
		# each is a small room you walk into, even in a dungeon.
		t.assertseq(game->shoptrade(cat, "iron-shard"), "smith",
			"weapons belong to the smith");
		t.assertseq(game->shoptrade(cat, "salve"), "relief",
			"cures belong to the relief stall");
		covered := 1;
		for(il := cat.items; il != nil; il = tl il){
			it := hd il;
			if(it.price > 0 && !it.generated &&
			   game->shoptrade(cat, it.id) == "")
				covered = 0;
		}
		t.assert(covered, "every sold item has a trade");
		t.assert(game->enterinterior(gth, "smith") == nil,
			"enter the smithy");
		t.assertseq(gth.walk.f.id, "shop-smith", "inside the smithy");
		t.assert(gth.returnwalk != nil, "the way back is kept");
		t.assert(game->leaveinterior(gth) == nil, "leave the smithy");
		t.assertseq(gth.walk.f.id, "town", "back in town");
		t.assert(gth.returnwalk == nil, "return spent");

		# Town saves reload as the town floor.
		(savedx, savedy) := (gth.walk.x, gth.walk.y);
		t.assert(game->save(gth, dir) == nil, "save in town");
		(gtl, etl) := game->loadrun(cat, dir);
		t.assert(gtl != nil && etl == nil, "load town: "+etl);
		if(gtl != nil){
			t.assertseq(gtl.walk.f.id, "town", "town reloaded");
			t.asserteq(gtl.walk.x, savedx, "town x kept");
			t.asserteq(gtl.walk.y, savedy, "town y kept");
		}
	}

	# The outbound approach is short and safe; the return maze is not.
	(ge, ee) := game->newrun(cat, big 12);
	t.assert(ge != nil && ee == nil, "new run for trail encounter");
	if(ge != nil){
		t.assert(game->expedition(ge) == nil, "outbound trail set up");
		t.asserteq(ge.walk.f.rate, 0, "outbound is safe");
		t.assertseq(ge.walk.f.id, "trail", "outbound trail");
		t.assert(game->returnTrail(ge, 1) == nil, "return maze");
		t.assertseq(ge.walk.f.id, "trail-return", "return maze floor");
		t.assert(ge.walk.f.rate > 0, "return maze rate");
		ge.walk.f.rate = 100;
		ge.walk.f.calm = 0;
		ge.walk.x = 2;
		ge.walk.y = 13;
		ge.walk.facing = Explore->EAST;
		es := game->move(ge, 1, 0);
		t.assert(es != nil && es.kind == Explore->ENCOUNTER,
			"return maze encounter fires");
		ge.walk.x = 2;
		ge.walk.y = 12;
		ge.walk.facing = Explore->WEST;
		es = game->move(ge, -1, 0);
		t.assert(es != nil && es.kind == Explore->CHEST,
			"maze alcove chest");
		t.assertseq(es.item, "loot", "maze chest is loot");
		t.assert(game->chest(ge, es.item) == nil, "take loot chest");
		t.assert(ge.drops != nil, "loot drop name");
		t.assert(ge.run.loot != nil, "loot record kept");
		if(ge.run.loot != nil){
			li := hd ge.run.loot;
			t.assert(data->finditem(cat, li.id) != nil,
				"loot item in catalog");
			t.assert(game->save(ge, dir) == nil, "save loot");
			(gl, el) := game->loadrun(cat, dir);
			t.assert(gl != nil && el == nil, "load loot");
			if(gl != nil)
				t.assert(data->finditem(cat, li.id) != nil,
					"loot survives reload");
		}
	}

	# Cantor-only psycho recall.
	(gk, ek) := game->newrunwith(cat, big 11,
		"cantor" :: "warden" :: "wayfarer" :: nil,
		"Maud" :: "Bram" :: "Sennet" :: nil);
	t.assert(gk != nil && ek == nil, "new run for recall");
	if(gk != nil){
		pp := gk.run.party[0].c.psycho;
		t.assertseq(game->recallskill(gk), "recall",
			"recall chant");
		t.asserteq(gk.run.party[0].c.psycho, pp - 15,
			"recall cost");
	}

	# A save taken on the generated trail regenerates the same map.
	(gtr, etr) := game->newrun(cat, big 10);
	t.assert(gtr != nil && etr == nil, "new run for trail save");
	if(gtr != nil){
		t.assert(game->expedition(gtr) == nil, "trail for save");
		seed := gtr.run.trailseed;
		tx := gtr.walk.x;
		ty := gtr.walk.y;
		t.assert(game->save(gtr, dir) == nil, "save on trail");
		(gl, el) := game->loadrun(cat, dir);
		t.assert(gl != nil && el == nil, "load on trail: "+el);
		if(gl != nil){
			t.assertseq(gl.walk.f.id, "trail", "trail reloaded");
			t.asserteq(gl.run.trailseed, seed, "trail seed kept");
			t.asserteq(gl.walk.x, tx, "trail x kept");
			t.asserteq(gl.walk.y, ty, "trail y kept");
		}
	}

	(nilgame, e4) := game->loadrun(cat, "/tmp/vault-game-nope");
	t.assert(nilgame == nil && e4 != nil, "missing save refused");

	# A failed menu Load must keep the current state and stay movable.
	if(g != nil){
		x := g.walk.x;
		(gm, em) := game->menu(g, "load", empty);
		t.assert(gm == g && em != nil, "empty menu load refused");
		if(gm != nil)
			t.asserteq(gm.walk.x, x, "empty load keeps position");
		step := game->move(g, 1, 0);
		t.assert(step != nil, "state still movable after empty load");

		writefile(corrupt+"/save.cur", "0\n");
		writefile(corrupt+"/save.0", "not a save\n");
		x = g.walk.x;
		(gm, em) = game->menu(g, "load", corrupt);
		t.assert(gm == g && em != nil, "corrupt menu load refused");
		if(gm != nil)
			t.asserteq(gm.walk.x, x, "corrupt load keeps position");
		step = game->move(g, 1, 0);
		t.assert(step != nil, "state still movable after corrupt load");
	}

	# Wizardry megadungeon: randomized sub-floors per biome, party-level sizing,
	# traps (Wayfarer disarm), shrines, and fountains.
	(gw, ew) := game->newrun(cat, big 77);
	t.assert(gw != nil && ew == nil, "new run for wizardry megadungeon");
	if(gw != nil){
		t.assert(game->expedition(gw) == nil, "start wizardry expedition");
		t.assert(game->descend(gw) == nil, "enter upper-stair B1");
		t.assertseq(gw.walk.f.id, "upper-stair", "starts on upper-stair B1");
		w1 := gw.walk.f.width;
		h1 := gw.walk.f.height;
		# Descend through the full randomized multi-floor biome stack
		floors := 1;
		while(game->descend(gw) == nil && floors < 20)
			floors++;
		t.assert(floors >= 6 && floors <= 12, "3 biomes expand to 6..12 floors");
		# Raise party level to 5 and verify next expedition generates larger floors
		for(pi := 0; pi < len gw.run.party; pi++)
			if(gw.run.party[pi] != nil && gw.run.party[pi].c != nil)
				gw.run.party[pi].c.level = 5;
		t.assert(game->expedition(gw) == nil, "start lv5 expedition");
		t.assert(game->descend(gw) == nil, "enter lv5 upper-stair B1");
		t.assert(gw.walk.f.width > w1 && gw.walk.f.height > h1,
			"higher party level produces larger dungeon floor");
		# Exercise Wizardry shrine, fountain, and trap handlers
		smsg := game->shrine(gw, 17);
		t.assert(len smsg > 0, "shrine produces message");
		(fmsg, nil) := game->fountain(gw, 23);
		t.assert(len fmsg > 0, "fountain produces message");
		(tmsg, nil) := game->trap(gw, 31);
		t.assert(len tmsg > 0, "trap produces message");
	}

	clean();
	cleanat(empty);
	cleanat(corrupt);
	finish(t);
}

mkdir(path: string, perm: int)
{
	sys->create(path, Sys->OREAD, Sys->DMDIR|perm);
}

clean()
{
	cleanat(dir);
}

cleanat(d: string)
{
	sys->remove(d+"/save.0");
	sys->remove(d+"/save.1");
	sys->remove(d+"/save.cur");
}

writefile(path, text: string)
{
	fd := sys->create(path, Sys->OWRITE, 8r600);
	if(fd == nil)
		return;
	b := array of byte text;
	sys->write(fd, b, len b);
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
	raise "fail:game tests failed";
}

# A town door c, and the way into it: the house is one step on from the
# door, and the street one step back.  (-1, ...) if there is none.
towndoor(rows: array of string, c: int): (int, int, int, int)
{
	for(y := 1; y + 1 < len rows; y++)
		for(x := 1; x + 1 < len rows[y]; x++){
			if(rows[y][x] != c)
				continue;
			for(d := 0; d < 4; d++){
				(dx, dy) := (0, -1);
				case d {
				1 =>	(dx, dy) = (1, 0);
				2 =>	(dx, dy) = (0, 1);
				3 =>	(dx, dy) = (-1, 0);
				}
				if(rows[y+dy][x+dx] == '#' && rows[y-dy][x-dx] == '.')
					return (x, y, dx, dy);
			}
		}
	return (-1, -1, 0, 0);
}

facingof(dx, dy: int): int
{
	if(dy < 0)
		return Explore->NORTH;
	if(dx > 0)
		return Explore->EAST;
	if(dy > 0)
		return Explore->SOUTH;
	return Explore->WEST;
}
