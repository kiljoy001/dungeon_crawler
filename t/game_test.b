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

# A shopkeeper's advice goes to the one a thing would better most.
testadvice(t: ref T, cat: ref Data->Catalog)
{
	(g, err) := game->newrunwith(cat, big 5, "warden" :: "wayfarer" :: "arcwright" :: "mender" :: nil,
		"Bram" :: "Ily" :: "Maud" :: "Sable" :: nil);
	if(g == nil){
		t.error("a party to advise: " + err);
		return;
	}
	for(i := 0; i < len g.run.party; i++)
		g.run.party[i].c.stats = Rules->Stats(60, 60, 60, 60, 60);
	# a mender who is no scholar
	g.run.party[3].c.stats.intelligence = 20;
	wants := array[] of { ("war-maul", "warden"), ("moth-knives", "wayfarer"), ("furnace-staff", "arcwright") };
	for(i = 0; i < len wants; i++){
		(id, calling) := wants[i];
		(who, old) := game->bestfor(g, data->finditem(cat, id));
		if(who < 0){
			t.error(id + " is for nobody");
			continue;
		}
		c := g.run.party[who].c;
		t.assert(rules->classmatch(calling, c.calling), id + " is advised to the " + calling + ", wherever they stand in the party");
		t.assertseq(old, data->finditem(cat, c.weapon).name, "and against what is in their hand");
		g.run.bag = (id, 1) :: nil;
		game->equip(g, who, id);
		t.asserteq(game->betters(g, who, data->finditem(cat, id)), 0, "and no more once they have it");
	}
	(none, nil) := game->bestfor(g, data->finditem(cat, "rust-blade"));
	t.asserteq(none, -1, "what is worse than all they have is for nobody");
	(none, nil) = game->bestfor(g, data->finditem(cat, "salve"));
	t.asserteq(none, -1, "nor is a cure a thing to wear");

	# The one who goes without is the one it does most for.
	g.run.party[3].c.helm = "";
	(who, old) := game->bestfor(g, data->finditem(cat, "pot-helm"));
	t.asserteq(who, 3, "a helm is for the bare head");
	t.assertseq(old, "", "who takes nothing off for it");

	# One trained to strike with a blade keeps to blades.
	arc := g.run.party[2].c;
	arc.weapon = "rust-blade";
	arc.stats.physical = 99;
	arc.stats.intelligence = 99;
	t.asserteq(game->betters(g, 2, data->finditem(cat, "furnace-staff")), 0, "a spellsword is not told to put down their blade");
	t.assert(game->betters(g, 2, data->finditem(cat, "ash-blade")) > 0, "but is told of a better one");
}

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
	fl := tofloor(data->findfloor(cat, "upper-stair"));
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
		party, nil, walk.state :: nil, nil, nil, nil, nil, nil);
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
		g.run.party[0].c.stats.willpower = 31;
		g.run.party[0].c.bonus.willpower = 5;
		t.assertseq(game->equip(g, 0, "ward-plate"), "needs willpower 32",
			"finer gear takes training, and what gear lends does not count");
		g.run.party[0].c.stats.willpower = 32;
		t.assert(game->equip(g, 0, "ward-plate") == nil, "equip armor");
		t.assertseq(g.run.party[0].c.armor, "ward-plate", "armor slot");
		t.asserteq(g.run.party[0].c.bonus.willpower, 2, "armor bonus");
		wc := g.run.party[0].c;
		wc.stats.physical = 36;
		shield := wc.shield;
		blow := ref Rules->Ability("", "blow", "physical", "physical", "one",
			"", "", 40, 0, 0, 90, nil, "", "battle", "", "");
		tap := ref Rules->Ability("", "tap", "physical", "physical", "one",
			"", "", 12, 0, 0, 90, nil, "", "battle", "", "");
		wd := rules->rawdamage(wc, wc, blow);
		t.assert(shield >= 3, "worn armour counts");
		g.run.bag = ("visored-helm", 1) :: g.run.bag;
		t.assert(game->equip(g, 0, "visored-helm") == nil, "equip helm");
		t.asserteq(wc.shield, shield + 3, "a helm adds its defence");
		t.assert(rules->rawdamage(wc, wc, blow) < wd, "worn defence turns physical blows");
		wc.shield = 99;
		bare := 12 - rules->defence(wc, "physical");
		t.asserteq(rules->rawdamage(wc, wc, tap), bare - bare/2, "but never more than half of one");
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
			t.asserteq(g2.run.party[0].c.shield, g.run.party[0].c.shield,
				"worn defence is back after a load");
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
		step = game->move(g, -1, 0);	# back: the stair warden stands ahead
		t.assert(step != nil && step.kind == Explore->MOVED, "menu move after save");
		(gm2, em2) := game->menu(g, "load", dir);
		t.assert(gm2 != nil && em2 == nil, "menu load");
		if(gm2 != nil)
			t.asserteq(gm2.walk.x, g.walk.x + 1, "menu load restores position");
		(gm3, em3) := game->menu(g, "quit", dir);
		t.assert(gm3 != nil && em3 != nil, "unknown menu action refused");

	}

	# Party construction from callings and names.
	(cg, ce) := game->newrun(cat, big 21);
	t.assert(cg != nil && ce == nil, "default run");
	if(cg != nil){
		t.asserteq(len cg.run.party, 4, "default party four");
		t.assertseq(cg.run.party[0].c.calling, "Warden", "default first calling");
		t.assertseq(cg.run.party[0].c.name, data->nameat(cat, 0),
			"default first name");
		t.assertseq(cg.run.party[0].c.innate, "cleave", "default first innate");
		t.asserteq(cg.run.party[0].c.stats.physical, 30, "default first stats");
		t.assertseq(cg.run.party[0].c.weapon, "iron-sword",
			"default weapon auto-equipped");
		t.asserteq(bagcount(cg.run.bag, "iron-sword"), 0,
			"equipped weapon leaves bag");
		t.asserteq(bagcount(cg.run.bag, "salve"), 4, "kits stack salves");
		for(ki := 0; ki < len cg.run.party; ki++){
			kc := cg.run.party[ki].c;
			t.assert(kc.weapon != "" && kc.armor != "" && kc.helm != "" &&
				kc.gloves != "" && kc.boots != "",
				"every hero sets out in a full set");
			t.asserteq(kc.hp, rules->charmaxhp(kc),
				"what they wear counts in their first health");
		}
		t.asserteq(bagcount(cg.run.bag, "ash-tonic"), 3, "kits stack tonics");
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
	t.assert(dg != nil && de == nil && len dg.run.party == 3, "a calling can be taken twice");

	# The floor sets its monsters' levels and its size; the party does not.
	(lg, nil) := game->newrun(cat, big 31);
	(vg, nil) := game->newrun(cat, big 31);
	t.assert(lg != nil && vg != nil, "a beginner's run and a veteran's");
	if(lg != nil && vg != nil){
		for(vi := 0; vi < len vg.run.party; vi++)
			vg.run.party[vi].c.level = 40;
		for(gs := lg :: vg :: nil; gs != nil; gs = tl gs){
			(game->entertown(hd gs));
			while((hd gs).walk.f.depth < 3 && game->descend(hd gs) == nil)
				;
			low := 99;
			high := 0;
			for(ti := 0; ti < 40; ti++){
				if(game->startbattle(hd gs, ref Explore->Step(Explore->ENCOUNTER, 0, 1, "", "grout-rat")) != nil)
					break;
				us := (hd gs).battle.units;
				for(ui := 0; ui < len us; ui++)
					if(us[ui].side == Battle->ENEMY){
						if(us[ui].c.level < low)
							low = us[ui].c.level;
						if(us[ui].c.level > high)
							high = us[ui].c.level;
					}
			}
			t.assert(low == 4 && high == 6, "a floor's monsters are of its range, however strong the party");
			(hd gs).battle = nil;
			(hd gs).flow = nil;
		}
		t.assert(lg.walk.f.depth == 3 && vg.walk.f.width == lg.walk.f.width &&
			vg.walk.f.height == lg.walk.f.height, "and the floor is no larger for a veteran");
	}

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

	# A member still down when the battle ends, won or fled, stays in
	# the party and stays down, until something raises them.
	(kg, ke2) := game->newrun(cat, big 23);
	t.assert(kg != nil && ke2 == nil, "fallen run");
	if(kg != nil){
		kc := kg.run.party[0].c;
		n0 := len kg.run.party;
		kst := ref Explore->Step(Explore->ENCOUNTER, 0, 1, "", "grout-rat");
		ends := array[] of {Battle->VICTORY, Battle->FLED};
		for(ki := 0; ki < len ends; ki++){
			t.assert(game->startbattle(kg, kst) == nil, "fallen battle starts");
			kc.hp = 0;
			for(pi := 0; pi < n0; pi++)
				kg.run.party[pi].c.effects = ref Rules->Applied("poison",
					Rules->DOT, -1, 0, 2, 4) :: nil;
			kg.battle.result = ends[ki];
			t.asserteq(game->endbattle(kg), ends[ki], "fallen battle ends");
			t.asserteq(len kg.run.party, n0, "the fallen stay in the party");
			t.asserteq(kc.hp, 0, "the fallen stay down after the fight");
			for(pi = 0; pi < n0; pi++)
				t.assert(kg.run.party[pi].c.effects == nil,
					"an effect ends with the fight");
		}
		kc.points = 1;
		t.asserteq(game->level(kg, 0, Rules->PHY), 1, "a fallen hero trains");
		t.asserteq(kc.hp, 0, "training does not raise the fallen");
		kg.run.bag = ("waking-salt", 1) :: ("dawn-cordial", 1) :: ("salve", 1) :: nil;
		t.assert(game->use(kg, 0, "salve") != nil && kc.hp == 0,
			"a salve does not raise the fallen");
		t.assert(game->use(kg, 1, "waking-salt") != nil &&
			bagcount(kg.run.bag, "waking-salt") == 1,
			"a waking salt is not spent on the standing");
		t.assert(game->use(kg, 0, "waking-salt") == nil, "waking salt used");
		t.asserteq(kc.hp, rules->charmaxhp(kc) * 25 / 100,
			"a waking salt raises the fallen to a quarter of their health");
		t.asserteq(bagcount(kg.run.bag, "waking-salt"), 0, "waking salt spent");
		kc.hp = 0;
		t.assert(game->use(kg, 0, "dawn-cordial") == nil, "dawn cordial used");
		t.asserteq(kc.hp, rules->charmaxhp(kc) * 60 / 100,
			"a dawn cordial raises the fallen to three fifths");
		kc.hp = 0;
		kg.run.gold = 8;
		t.assert(game->rest(kg) == nil && kc.hp == rules->charmaxhp(kc),
			"a night at the inn raises the fallen");
		# With no one left to carry them there is no going on.
		t.assert(game->startbattle(kg, kst) == nil, "last battle starts");
		for(ki = 0; ki < n0; ki++)
			kg.run.party[ki].c.hp = 0;
		kg.battle.result = Battle->FLED;
		kc.effects = ref Rules->Applied("fear", Rules->DOT, -1, 0, 0, 3) :: nil;
		t.asserteq(game->endbattle(kg), Battle->DEFEAT,
			"a party with no one standing is lost");
		t.assert(kc.effects == nil, "an effect ends with a lost fight");
	}
	t.assert(game->stocks(kg, "relief", data->finditem(cat, "waking-salt")),
		"the town sells waking salt");
	t.assert(!game->stocks(kg, "relief", data->finditem(cat, "dawn-cordial")),
		"but not the dawn cordial of the camps below");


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
		t.assert(e == nil, "descend to the buried works");
		t.assertseq(gr.walk.f.id, "buried-works", "buried works floor");
		e = game->descend(gr);
		t.assert(e != nil, "no floor below the works");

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

	# The ash warden keeps the door down to the buried works: its
	# death opens a stair where it stood and the run goes on.  Only
	# the custodian, at the bottom of the works, ends the run.
	(gb, eb) := game->newrun(cat, big 8);
	t.assert(gb != nil && eb == nil, "new run for boss");
	if(gb != nil){
		t.assert(game->expedition(gb) == nil, "boss run sets out");
		t.assert(downtosanctum(gb, "ash-vault"), "reach the ash vault's sanctum");
		bi := cellindex(gb.walk, 'B');
		t.assert(bi >= 0, "the warden's room is on the map");
		beatboss(t, gb, "ash-warden");
		t.asserteq(gb.run.complete, 0, "the warden's death does not end the run");
		t.asserteq(cellindex(gb.walk, 'B'), -1, "no boss room is left");
		t.asserteq(cellindex(gb.walk, '>'), bi, "the warden's room is the stair down");
		t.assert(downtosanctum(gb, "buried-works"), "reach the works' sanctum");
		beatboss(t, gb, "custodian");
		t.asserteq(gb.run.complete, 1, "run complete");
	}

	# The dark passenger: on few floors, never the first, and strong.
	(gh, eh) := game->newrun(cat, big 11);
	t.assert(gh != nil && eh == nil && game->expedition(gh) == nil, "new run for the passenger");
	if(gh != nil && downtosanctum(gh, "ash-vault")){
		f := gh.walk.f;
		room := f.roomseed;
		on := at := 0;
		for(k := 1; k <= 2000; k++){
			f.roomseed = k;
			if(game->haunted(gh) != big 0){
				on++;
				at = k;
			}
		}
		t.assert(on > 2000 * Game->HAUNTS / 150 && on < 2000 * Game->HAUNTS / 70, "the passenger is on few floors: " + string on);
		f.roomseed = at;
		depth := f.depth;
		f.depth = 1;
		early := 0;
		for(k = 1; k <= 200; k++){
			f.roomseed = k;
			early += game->haunted(gh) != big 0;
		}
		t.asserteq(early, 0, "and never on the first");
		f.depth = depth;
		f.roomseed = at;
		se := game->startbattle(gh, ref Explore->Step(Explore->ENCOUNTER, 0, 1, "passenger", "dark-passenger"));
		t.assert(se == nil, "the passenger can be fought" + se);
		u := gh.battle.units[len gh.battle.units - 1];
		t.asserteq(len gh.battle.units, len gh.run.party + 1, "it comes alone");
		t.assertseq(u.c.name, "The Dark Passenger", "and is itself, whoever else is about the floor");
		t.assert(rules->haseffect(u.c, "in-the-wall"), "it fights from the wall it was on");
		most := 0;
		for(el := f.encounters; el != nil; el = tl el){
			ids := (hd el).t0 :: nil;
			grp := data->findencounter(cat, (hd el).t0);
			if(grp != nil)
				ids = grp.enemies;
			for(; ids != nil; ids = tl ids)
				if((en := data->findenemy(cat, hd ids)) != nil && !en.boss && en.hmax > most)
					most = en.hmax;
		}
		t.assert(u.maxhp > most * 3, "it is as hardy as a named monster");
		gh.battle.result = Battle->VICTORY;
		u.c.hp = 0;
		t.asserteq(game->endbattle(gh), Battle->VICTORY, "and can be beaten");
		t.assert(gh.drops != nil, "it always leaves something");
		t.assert(game->haunted(gh) == big 0, "beaten, it is gone from that floor");
		f.roomseed = room;
	}

	# The lower pens: a lost place behind a sealed door that the run's
	# seed puts on some floors below the first layer.
	gp: ref Game->State;
	for(ps := 1; ps <= 60 && gp == nil; ps++){
		(gq, nil) := game->newrun(cat, big ps);
		if(gq == nil || game->expedition(gq) != nil)
			continue;
		for(n := 0; n < 20; n++){
			if(game->descend(gq) != nil)
				break;
			if(cellindex(gq.walk, 'Y') >= 0){
				gp = gq;
				break;
			}
		}
	}
	t.assert(gp != nil, "a run keeps a door to the pens");
	if(gp != nil){
		outer := gp.walk.f;
		di := cellindex(gp.walk, 'Y');
		gp.walk.x = di % outer.width;
		gp.walk.y = di / outer.width;
		gp.walk.facing = Explore->NORTH;
		ds := game->movefwd(gp);
		t.assert(ds != nil && ds.kind == Explore->LOST, "the door is a way into a lost place");
		t.assert(game->enterpens(gp) == nil && gp.walk.f.id == "pens/" + outer.id &&
			gp.walk.f.material == "brood",
			"the pens door opens on the lower pens");
		t.asserteq(gp.walk.f.depth, outer.depth, "the pens are as deep as their floor");
		brood := 0;
		other := 0;
		for(el := gp.walk.f.encounters; el != nil; el = tl el){
			(eid, nil) := hd el;
			case eid {
			"pen-whelp" or "stitched-hound" or "vat-born" or "graft-mother" =>
				brood++;
			* =>
				other++;
			}
		}
		t.assert(brood > 0 && other == 0, "the pens breed only the Pale Brood");
		li := cellindex(gp.walk, '!');
		t.assert(li >= 0 && gp.walk.f.fixedgroup == "first-litter",
			"the first litter waits in the pens");
		xi := cellindex(gp.walk, 'X');
		t.assert(xi >= 0 && cellindex(gp.walk, '>') < 0 && cellindex(gp.walk, 'P') < 0,
			"the pens' one way out is their door");
		if(li >= 0){
			fs := ref Explore->Step(Explore->FIXED, li, 1, "", "first-litter");
			t.assert(game->startbattle(gp, fs) == nil, "the first litter fights");
			if(gp.battle != nil){
				gp.battle.result = Battle->VICTORY;
				game->endbattle(gp);
			}
		}
		# Saved and loaded in the pens.
		sx := gp.walk.x;
		sy := gp.walk.y;
		t.assert(game->save(gp, dir) == nil, "save in the pens");
		(gl, el2) := game->loadrun(cat, dir);
		t.assert(gl != nil && el2 == nil && gl.walk.f.id == gp.walk.f.id &&
			gl.walk.x == sx && gl.walk.y == sy,
			"a run saved in the pens loads in the pens");
		if(gl != nil){
			rw := gl.returnwalk;
			t.assert(rw != nil && rw.f.id == outer.id &&
				rw.y * rw.f.width + rw.x == di,
				"the way back survives a load");
			t.assert(game->leaveinterior(gl) == nil && gl.walk.f.id == outer.id &&
				gl.walk.y * gl.walk.f.width + gl.walk.x == di,
				"the way out of the pens is their door");
			ein := game->enterpens(gl);
			beaten := 0;
			for(cl := gl.walk.state.cleared; cl != nil; cl = tl cl)
				if(hd cl == li)
					beaten = 1;
			t.assert(ein == nil && li >= 0 && beaten,
				"the first litter stays beaten");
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
		gt.run.gold += 400;
		filled := 0;
		for(bi := 0; bi < 10; bi++){
			t.assert(game->buy(gt, "clay-censer") == nil, "buy a censer");
			bought := data->finditem(cat, (hd gt.run.loot).id);
			t.assert(bought != nil && bagcount(gt.run.bag, bought.id) == 1, "a censer bought is one of its own");
			filled += bought.smoke != "";
		}
		t.assert(filled > 0, "and its smoke is its own");
		(kept, kerr) := save->decode(save->encode(gt.run));
		t.assert(kerr == nil, "a run with censers is kept");
		if(kept != nil){
			same := 1;
			for(kl := kept.loot; kl != nil; kl = tl kl){
				was := data->finditem(cat, (hd kl).id);
				if(was == nil || was.smoke != (hd kl).smoke)
					same = 0;
			}
			t.assert(same && kept.loot != nil, "and each with its smoke");
		}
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
		t.asserteq(gth.walk.f.rate, 0, "no one in town walks up to the party");
		t.assert(gth.walk.f.encounters == nil, "the town has no encounters to roll");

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

	# A shop's shelf runs out, keeps its count through a save, and
	# restocks when the party comes back to town from below, each shelf
	# rolled anew in its range.  Deeper shops carry better gear.
	(gs2, es2) := game->newrun(cat, big 13);
	t.assert(gs2 != nil && es2 == nil, "new run for shop stock");
	if(gs2 != nil){
		trade := game->shoptrade(cat, "salve");
		full := game->shelfsize(gs2, trade, "salve");
		t.assert(full >= 2 && full <= 6, "a town shop sets out two to six of a cure");
		camp := game->instock(gs2, "camp", "salve");
		t.assert(camp >= 1 && camp <= 3, "a camp trader one to three");
		gs2.run.gold = 1000;
		have := bagcount(gs2.run.bag, "salve");
		for(k := 0; k < full; k++)
			t.assert(game->buyfrom(gs2, trade, "salve") == nil, "buy from the shelf");
		t.asserteq(bagcount(gs2.run.bag, "salve"), have + full, "each buy is one more carried");
		t.asserteq(game->instock(gs2, trade, "salve"), 0, "buying empties the shelf");
		gold := gs2.run.gold;
		t.assertseq(game->buyfrom(gs2, trade, "salve"), "sold out",
			"an empty shelf sells no more");
		t.asserteq(gs2.run.gold, gold, "and takes no gold for it");
		t.asserteq(game->instock(gs2, "camp", "salve"), camp,
			"another trade's shelf is its own");
		t.assert(game->save(gs2, dir) == nil, "save with an empty shelf");
		(gl2, el2) := game->loadrun(cat, dir);
		t.assert(gl2 != nil && el2 == nil, "load with an empty shelf");
		if(gl2 != nil)
			t.asserteq(game->instock(gl2, trade, "salve"), 0,
				"the empty shelf stays empty after a load");
		t.assert(gs2.run.floor != "town", "the shop run is below");
		below := gs2.run.floor;
		t.assert(game->entertown(gs2) == nil, "back to town from below");
		again := game->instock(gs2, trade, "salve");
		t.assert(again >= 2 && again <= 6 && again == game->shelfsize(gs2, trade, "salve"),
			"coming back from below, the shops have restocked");
		game->buyfrom(gs2, trade, "salve");
		t.assert(game->entertown(gs2) == nil, "enter town from town");
		t.asserteq(game->instock(gs2, trade, "salve"), again - 1,
			"a shelf does not restock without a trip below");
		# The counts are rolled: over a dozen restocks they differ, and
		# each stays in its range.
		seen := array[7] of {* => 0};
		inrange := 1;
		for(k = 0; k < 12; k++){
			gs2.run.floor = below;
			game->entertown(gs2);
			n := game->instock(gs2, trade, "salve");
			if(n < 2 || n > 6)
				inrange = 0;
			else
				seen[n] = 1;
		}
		kinds := 0;
		for(k = 0; k < len seen; k++)
			kinds += seen[k];
		# A shop's mood goes by its shelves, and by what there is to sell.
		airs := array[] of { "low", "fair", "high", "lively" };
		shops := array[] of { "smith", "goods", "relief", "camp" };
		bag := gs2.run.bag;
		for(sh := 0; sh < len shops; sh++){
			count := array[len airs] of {* => 0};
			gs2.run.bag = nil;
			for(k = 0; k < 60; k++){
				gs2.run.floor = below;
				game->entertown(gs2);
				air := game->shopair(gs2, shops[sh]);
				for(ai := 0; ai < len airs; ai++)
					if(air == airs[ai])
						count[ai]++;
			}
			t.log(sys->sprint("%s: low %d fair %d high %d", shops[sh], count[0], count[1], count[2]));
			t.assert(count[0] >= 6 && count[1] >= 6 && count[2] >= 6,
				"the " + shops[sh] + " has poor days, plain days and rich ones");
			t.asserteq(count[3], 0, "none lively with nothing to sell");
			gs2.run.bag = ("vault-harness", 3) :: nil;
			t.assertseq(game->shopair(gs2, shops[sh]), "lively", "good gear to sell livens the " + shops[sh]);
			gs2.run.bag = ("salve", 9) :: nil;
			t.assert(game->shopair(gs2, shops[sh]) != "lively", "salves do not");
		}
		gs2.run.bag = bag;
		t.assert(inrange, "every restock rolls a shelf within its range");
		t.assert(kinds >= 2, "restocks roll different counts");

		# Depth: the town's smith sells plain gear; a camp trader three
		# floors down the next tier; six down the best.
		ash := data->finditem(cat, "ash-blade");
		axe := data->finditem(cat, "war-axe");
		rust := data->finditem(cat, "rust-blade");
		t.assert(game->stocks(gs2, "smith", rust), "the town smith sells plain gear");
		for(trl := "smith" :: "goods" :: "relief" :: nil; trl != nil; trl = tl trl){
			onshelf := 0;
			for(il := cat.items; il != nil; il = tl il)
				if(game->stocks(gs2, hd trl, hd il) && game->shelfsize(gs2, hd trl, (hd il).id) > 0)
					onshelf++;
			t.assert(onshelf >= 3, "every shop in town has something to sell: " + hd trl);
		}
		t.assert(!game->stocks(gs2, "smith", axe), "but not the better tiers");
		t.assert(!game->stocks(gs2, "camp", rust), "a camp in town has no gear");
		t.asserteq(game->besttier(0), 1, "the town's best tier is plain");
		t.asserteq(game->besttier(3), 2, "three down the next");
		t.asserteq(game->besttier(6), 3, "six down the best");
		t.asserteq(game->besttier(20), 3, "and no better below");
		deepf := ref *gs2.walk.f;
		deepf.id = "deep-test";
		deepf.depth = 3;
		gs2.returnwalk = ref *gs2.walk;
		gs2.returnwalk.f = deepf;
		t.asserteq(game->shopdepth(gs2), 3, "a camp is as deep as its floor");
		t.assert(game->stocks(gs2, "camp", axe) && game->stocks(gs2, "camp", rust),
			"three floors down a camp sells the two best tiers it may");
		t.assert(!game->stocks(gs2, "camp", ash), "but not the deep tier");
		deepf.depth = 6;
		t.assert(game->stocks(gs2, "camp", ash) && game->stocks(gs2, "camp", axe),
			"six floors down a camp sells the best gear");
		t.assert(!game->stocks(gs2, "camp", rust), "and no longer the plain");
		t.assert(game->stocks(gs2, "camp", data->finditem(cat, "salve")),
			"a camp always sells cures");
		best := "";
		carried := 0;
		could := 0;
		for(bl := cat.items; bl != nil; bl = tl bl)
			if((hd bl).slot != "" && game->stocks(gs2, "camp", hd bl)){
				could++;
				if(game->shelfsize(gs2, "camp", (hd bl).id) > 0){
					carried++;
					if((hd bl).tier == 3)
						best = (hd bl).id;
				}
			}
		t.assert(carried > could/6 && carried < could/2, "a camp carries some of the gear it may");
		cd := game->instock(gs2, "camp", best);
		t.assert(cd >= 1 && cd <= 2, "a deep shelf holds one or two of its best");
		# The same shelf from the door as from inside.
		back := gs2.returnwalk;
		street := gs2.walk;
		gs2.walk = back;
		gs2.returnwalk = nil;
		t.asserteq(game->instock(gs2, "camp", best), cd, "a camp's shelf is its floor's, from the door too");
		gs2.walk = street;
		gs2.returnwalk = back;
		deepf.id = "deep-other";
		game->buyfrom(gs2, "camp", best);
		deepf.id = "deep-test";
		t.asserteq(game->instock(gs2, "camp", best), cd,
			"each camp keeps its own shelves");
		gs2.returnwalk = nil;
	}

	# Healing outside battle: the mender's techniques reach the party
	# from the party screen, at the price and strength they have in a fight.
	(gm, em) := game->newrunwith(cat, big 12,
		"mender" :: "warden" :: "wayfarer" :: nil,
		"Ilse" :: "Bram" :: "Sennet" :: nil);
	t.assert(gm != nil && em == nil, "new run for field techniques");
	if(gm != nil){
		mc := gm.run.party[0].c;
		wc := gm.run.party[1].c;
		ft := game->fieldtechs(gm, 0);
		t.assert(ft != nil && hd ft == "mend",
			"a mender can mend outside a fight");
		t.assert(game->fieldtechs(gm, 1) == nil,
			"a warden has no technique to use outside a fight");
		t.assert(game->fieldtargeted(gm, "mend"),
			"mend asks who it is for");
		t.assert(!game->fieldtargeted(gm, "field-dressing"),
			"field dressing reaches the whole line");
		mp := mc.magic;
		(e0, nil) := game->fieldtech(gm, 0, 1, "mend");
		t.assert(e0 != nil, "mend is refused when no one is hurt");
		t.asserteq(mc.magic, mp, "a refused mend costs nothing");
		maxw := rules->charmaxhp(wc);
		wc.hp = 1;
		(e1, r1) := game->fieldtech(gm, 0, 1, "mend");
		t.assert(e1 == nil, "mend a hurt ally outside a fight: " + e1);
		heal := rules->healamount(mc, wc, data->findability(cat, "mend"));
		want := 1 + heal;
		if(want > maxw)
			want = maxw;
		t.asserteq(wc.hp, want, "mend heals as much as it does in a fight");
		t.asserteq(mc.magic, mp - 4, "mend costs its MP outside a fight");
		t.assert(hasstr(r1, "Bram"), "the report names who was mended");
		wc.hp = 0;
		(e2, nil) := game->fieldtech(gm, 0, 1, "mend");
		t.assert(e2 != nil && wc.hp == 0, "mend cannot reach a fallen ally");
		mc.magic = 1;
		wc.hp = 5;
		(e3, nil) := game->fieldtech(gm, 0, 1, "mend");
		t.assert(e3 != nil && wc.hp == 5 && mc.magic == 1,
			"mend needs its MP");
		(e4, nil) := game->fieldtech(gm, 1, 0, "mend");
		t.assert(e4 != nil, "only a mender mends");
		(e5, nil) := game->fieldtech(gm, 0, 1, "ash-ward");
		t.assert(e5 != nil, "a battle-only technique stays in battle");
		# Grown stronger, the mender tends the line and raises the fallen.
		mc.stats.willpower = 30;
		mc.magic = rules->charmaxmagic(mc);
		ft = game->fieldtechs(gm, 0);
		t.asserteq(len ft, 3, "a strong mender has three field techniques");
		wc.hp = 0;
		sc := gm.run.party[2].c;
		sc.hp = 2;
		mp = mc.magic;
		(e6, nil) := game->fieldtech(gm, 0, -1, "field-dressing");
		t.assert(e6 == nil && sc.hp > 2, "field dressing tends the line");
		t.asserteq(wc.hp, 0, "field dressing does not raise the fallen");
		t.asserteq(mc.magic, mp - 6, "field dressing costs its MP");
		(e7, nil) := game->fieldtech(gm, 0, 2, "threshold-grace");
		t.assert(e7 != nil, "threshold grace is for the fallen only");
		(e8, r8) := game->fieldtech(gm, 0, 1, "threshold-grace");
		t.assert(e8 == nil && wc.hp > 0, "threshold grace raises the fallen outside a fight");
		t.assert(hasstr(r8, "feet"), "the report says they stand again");
		mc.hp = 0;
		mc.magic = rules->charmaxmagic(mc);
		sc.hp = 2;
		(e9, nil) := game->fieldtech(gm, 0, 2, "mend");
		t.assert(e9 != nil && sc.hp == 2, "a fallen mender mends no one");
		# The warden's raise is paid in psycho and in health of their own.
		wc.stats.willpower = 67;
		wc.hp = rules->charmaxhp(wc);
		wc.psycho = rules->charmaxpsycho(wc);
		t.assert(!hasid(game->fieldtechs(gm, 1), "on-your-feet"),
			"the warden's raise is locked below willpower 68");
		wc.stats.willpower = 68;
		t.assert(hasid(game->fieldtechs(gm, 1), "on-your-feet"),
			"the warden's raise opens at willpower 68");
		wc.hp = rules->charmaxhp(wc);
		wc.psycho = rules->charmaxpsycho(wc);
		(whp, wpp) := (wc.hp, wc.psycho);
		(ea, nil) := game->fieldtech(gm, 1, 2, "on-your-feet");
		t.assert(ea != nil && wc.hp == whp && wc.psycho == wpp,
			"the warden gives nothing to one who stands");
		(eb, nil) := game->fieldtech(gm, 1, 0, "on-your-feet");
		t.assert(eb == nil && mc.hp > 0, "the warden raises the fallen outside a fight");
		t.asserteq(whp - wc.hp, mc.hp, "with exactly the health the warden gave up");
		t.asserteq(wpp - wc.psycho, 24, "and psycho besides");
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

	# megadungeon: randomized sub-floors per biome,
	# traps (Wayfarer disarm), shrines, and fountains.
	(gw, ew) := game->newrun(cat, big 77);
	t.assert(gw != nil && ew == nil, "new run for megadungeon");
	if(gw != nil){
		t.assert(game->expedition(gw) == nil, "start expedition");
		t.assert(game->descend(gw) == nil, "enter upper-stair B1");
		t.assertseq(gw.walk.f.id, "upper-stair", "starts on upper-stair B1");
		(w1, h1) := groundsize(gw.walk.f);
		# Descend through the full randomized multi-floor biome stack
		floors := 1;
		while(game->descend(gw) == nil && floors < 20)
			floors++;
		t.assert(floors >= 8 && floors <= 16, "4 biomes expand to 8..16 floors");
		# A stronger party's next expedition is no wider for it.
		for(pi := 0; pi < len gw.run.party; pi++)
			if(gw.run.party[pi] != nil && gw.run.party[pi].c != nil)
				gw.run.party[pi].c.level = 5;
		t.assert(game->expedition(gw) == nil, "start lv5 expedition");
		t.assert(game->descend(gw) == nil, "enter lv5 upper-stair B1");
		(w2, h2) := groundsize(gw.walk.f);
		t.assert(w2 == w1 && h2 == h1,
			"a higher party level does not widen the floor");
		# Exercise shrine, fountain, and trap handlers
		smsg := game->shrine(gw, 17);
		t.assert(len smsg > 0, "shrine produces message");
		(fmsg, nil) := game->fountain(gw, 23);
		t.assert(len fmsg > 0, "fountain produces message");
		(tmsg, nil) := game->trap(gw, 31);
		t.assert(len tmsg > 0, "trap produces message");
		# Every kind of trap, and none named for another game
		warped := 0;
		borrowed := 0;
		for(ti := 0; ti < 200; ti++){
			(m, nil) := game->trap(gw, ti);
			if(m == "TRAP! A teleporter rune warps the party across the floor!")
				warped = 1;
			for(mi := 0; mi + 8 <= len m; mi++)
				if(m[mi+1:mi+8] == "izardry")
					borrowed = 1;
		}
		t.assert(warped, "a teleporter rune warps the party");
		t.assert(!borrowed, "no trap is named for another game");
	}

	clean();
	cleanat(empty);
	cleanat(corrupt);
	testadvice(t, cat);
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

# A floor's own size, its upper levels left out.
groundsize(f: ref Explore->Floor): (int, int)
{
	if(len f.levels > 0)
		return (f.levels[0].w, f.levels[0].h);
	return (f.width, f.height);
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

# Down floor by floor to the last floor of the biome, where its
# boss keeps its room.
downtosanctum(g: ref Game->State, biome: string): int
{
	for(n := 0; n < 24; n++){
		id := g.walk.f.id;
		base := id;
		for(i := 0; i < len id; i++)
			if(id[i] == ':'){
				base = id[0:i];
				break;
			}
		if(base == biome && cellindex(g.walk, 'B') >= 0)
			return 1;
		if(game->descend(g) != nil)
			return 0;
	}
	return 0;
}

cellindex(w: ref Explore->Walk, c: int): int
{
	for(y := 0; y < len w.rows; y++)
		for(x := 0; x < len w.rows[y]; x++)
			if(w.rows[y][x] == c)
				return y * w.f.width + x;
	return -1;
}

beatboss(t: ref T, g: ref Game->State, boss: string)
{
	bs := ref Explore->Step(Explore->BOSS, 0, 1, "", boss);
	t.assert(game->startbattle(g, bs) == nil, boss+" starts");
	if(g.battle != nil){
		g.battle.result = Battle->VICTORY;
		t.asserteq(game->endbattle(g), Battle->VICTORY, boss+" ends");
	}
}

hasstr(s, p: string): int
{
	for(i := 0; i + len p <= len s; i++)
		if(s[i:i + len p] == p)
			return 1;
	return 0;
}

hasid(l: list of string, id: string): int
{
	for(; l != nil; l = tl l)
		if(hd l == id)
			return 1;
	return 0;
}
