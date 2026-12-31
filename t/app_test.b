implement AppTest;

include "sys.m";
	sys: Sys;

include "draw.m";

include "testing.m";
	testing: Testing;
	T: import testing;

include "game.m";
	game: Game;
	data: Data;

include "dialog.m";
	dialog: Dialog;

include "history.m";
	history: History;

AppTest: module {
	init: fn(ctxt: ref Draw->Context, args: list of string);
};

Cmd: module {
	init: fn(ctxt: ref Draw->Context, args: list of string);
	bagTap: fn(g: ref Game->State, kind, index, member: int): string;
	stackTest: fn(): int;
	battleTest: fn(g: ref Game->State, w, h: int): int;
	dialogTest: fn(r: ref Dialog->Runner, w, h: int): int;
	uiTest: fn(w, h: int): int;
	createTest: fn(): ref Game->State;
	sceneRow: fn(w: ref Explore->Walk, y: int): string;
	sceneText: fn(g: ref Game->State, w: ref Explore->Walk): string;
	stepTest: fn(g: ref Game->State, step: ref Explore->Step): string;
	roomText: fn(): string;
	counterTest: fn(g: ref Game->State, step: ref Explore->Step): (string, string);
	lookTest: fn(g: ref Game->State): string;
	offersTest: fn(g: ref Game->State, yes: int): int;
	messageTest: fn(g: ref Game->State, step: ref Explore->Step): string;
	eventTest: fn(g: ref Game->State, id: string, yes: int): string;
	risenTest: fn(g: ref Game->State): string;
	partyStatTest: fn(g: ref Game->State, w, h, member, stat: int): int;
	partyTechTest: fn(g: ref Game->State, w, h, caster, k, target: int): string;
	shopTest: fn(g: ref Game->State, trade: string, w, h: int, taps: list of string): string;
	createCycleTest: fn(): int;
	createSeedTest: fn(): int;
	rumorTest: fn(g: ref Game->State): int;
	townTalkTest: fn(g: ref Game->State): int;
	townNpcAtTest: fn(g: ref Game->State): string;
	titleTapTest: fn(g: ref Game->State, w, h, row: int): int;
	menuTapTest: fn(g: ref Game->State, dir: string, w, h, row: int): int;
	pendingTest: fn(): ref Game->State;
	confirmTapTest: fn(g: ref Game->State, w, h, choice: int): int;
	fxClearTest: fn(): int;
	padTurnTest: fn(g: ref Game->State, d, now: int);
	resultsTest: fn(g: ref Game->State, w, h: int): int;
	resultsLevelTest: fn(g: ref Game->State, w, h: int): int;
	resultsDefeatTest: fn(g: ref Game->State, w, h: int): int;
	turnsTest: fn(g: ref Game->State, w, h: int): string;
	shownTest: fn(g: ref Game->State, w, h: int): string;
	innTest: fn(g: ref Game->State): int;
	pubTest: fn(g: ref Game->State, dir: string): string;
	ambushTest: fn(g: ref Game->State): string;
	wipedTest: fn(g: ref Game->State, dir: string, w, h: int): int;
};

burdenslugs := array[] of { "rust-choir", "pale-brood", "drowned-saint",
	"ash-parliament", "hollow-engine", "unlit-flock" };

ntext: con "schema=dialog\n"+
	"\tcol=id\n"+
	"\tcol=text\n"+
	"\tcol=next\n"+
	"\tcol=choices\n"+
	"\n"+
	"id=start\n"+
	"\ttext=\"A door.\"\n"+
	"\tchoices=open:branch wait:end\n"+
	"\n"+
	"id=branch\n"+
	"\ttext=\"It opens.\"\n"+
	"\tnext=end\n"+
	"\n"+
	"id=end\n"+
	"\ttext=\"The end.\"\n"+
	"# end\n";

stderr: ref Sys->FD;
menuDir: con "/tmp/vault-app-menu";

init(nil: ref Draw->Context, nil: list of string)
{
	sys = load Sys Sys->PATH;
	stderr = sys->fildes(2);
	testing = load Testing Testing->PATH;
	if(testing == nil){
		sys->fprint(stderr, "app_test: cannot load %s: %r\n", Testing->PATH);
		raise "fail:load";
	}
	testing->init();
	mkdir(menuDir, 8r777);
	t := testing->newT("app");
	cmd := load Cmd "/dis/vault/vaultfall.dis";
	t.assert(cmd != nil, "app command loads");
	if(cmd != nil){
		{
			cmd->init(nil, "vaultfall" :: "-check" :: "-data=/data" :: nil);
		} exception e {
		"*" =>
			t.assert(0, "app check: "+e);
		}
	}

	game = load Game Game->PATH;
	history = load History History->PATH;
	data = load Data Data->PATH;
	dialog = load Dialog Dialog->PATH;
	t.assert(game != nil && data != nil && dialog != nil, "game modules load");
	if(game != nil && data != nil){
		(cat, err) := data->loaddir("/data");
		t.assert(err == nil, "data for run");
		if(err == nil){
			(g, e2) := game->newrun(cat, big 5);
			t.assert(g != nil && e2 == nil, "new run");
			if(g != nil && cmd != nil){
				t.assertseq(g.run.party[0].c.weapon, "iron-sword",
					"kit auto-equipped");
				si := findbag(g.run.bag, "salve");
				t.assert(si >= 0, "salve in bag");
				g.run.party[0].c.hp = 10;
				t.assert(cmd->bagTap(g, Game->BAG_USE, si, 0) == nil,
					"app use dispatch");
				t.assert(g.run.party[0].c.hp > 10, "salve healed");
				# Equip dispatch with a spare weapon.
				g.run.party[0].c.weapon = "";
				g.run.bag = ("iron-shard", 1) :: g.run.bag;
				wi := findbag(g.run.bag, "iron-shard");
				t.assert(wi >= 0, "spare weapon in bag");
				t.assert(cmd->bagTap(g, Game->BAG_EQUIP, wi, 0) == nil,
					"app equip dispatch");
				t.assertseq(g.run.party[0].c.weapon, "iron-shard",
					"equipped weapon");
				st := ref Explore->Step(Explore->ENCOUNTER, 0, 1,
					"", "grout-rat");
				t.assert(game->startbattle(g, st) == nil,
					"app battle starts");
				t.assert(g.battle != nil && g.flow != nil,
					"app battle state");
				if(g.battle != nil && g.flow != nil)
					t.asserteq(cmd->battleTest(g, 1024, 600), 1,
						"app battle tap dispatch");
			}
		}
		if(cmd != nil){
			ng := cmd->createTest();
			t.assert(ng != nil, "creation makes a party");
			if(ng != nil){
				t.asserteq(len ng.run.party, 4, "a party is four");
				t.assertseq(ng.run.party[0].c.calling, "Cantor", "a tapped class fills the first place");
				t.assertseq(ng.run.party[1].c.calling, "Cantor", "then the next, and a class can be taken twice");
				t.assertseq(ng.run.party[2].c.calling, "Arcwright", "places not touched keep theirs");
				t.assertseq(ng.run.party[3].c.calling, "Warden", "any place can be picked first");
				t.assert(len ng.run.party[0].c.name >= 3, "creation name");
				t.assert(ng.run.seed >= History->MADENAMES, "a new run's people have made names");
				again := cmd->createTest();
				same := 0;
				for(ni := 0; again != nil && ni < 4; ni++)
					if(again.run.party[ni].c.name == ng.run.party[ni].c.name)
						same++;
				t.assert(again != nil && same < 4, "another party has other names");
			}
			t.asserteq(cmd->createCycleTest(), 1,
				"no two of a party share a name");

			# The 3D view's rows: an opened chest is floor again,
			# a turned lever and a found secret door are lower-cased,
			# and the cells not yet opened are sent as they are.
			(sg, se) := game->newrun(cat, big 5);
			t.assert(sg != nil && se == nil && sg.walk != nil, "scene row run");
			if(sg != nil && sg.walk != nil){
				w := sg.walk;
				w.rows = array[] of { "########", "#LLDDCT#", "########" };
				w.f = ref *w.f;
				w.f.width = 8;
				w.state.opened = 8 + 2 :: 8 + 4 :: 8 + 6 :: nil;
				t.assertseq(cmd->sceneRow(w, 1), "#LlDdC.#",
					"scene row lowers a turned lever and a found door");
				t.assertseq(cmd->sceneRow(w, 0), "########",
					"scene row keeps rock");
			}

			# A dungeon floor's scene names the burden it shows; the
			# town's does not.
			(bg, be) := game->newrun(cat, big 9);
			t.assert(bg != nil && be == nil && bg.walk != nil, "burden run");
			if(bg != nil && bg.walk != nil){
				t.assert(!bg.walk.f.outdoor && bg.walk.f.depth > 0,
					"a run starts on a dungeon floor");
				st := cmd->sceneText(bg, bg.walk);
				known := 0;
				for(k := 0; k < len burdenslugs; k++)
					if(findsub(st, "\nburden " + burdenslugs[k] + "\n") >= 0)
						known++;
				t.asserteq(known, 1, "a dungeon scene names one known burden");
				# A notice on the floor is read out from the chronicle.
				nidx := -1;
				for(ny := 0; ny < len bg.walk.rows && nidx < 0; ny++)
					for(nx := 0; nx < len bg.walk.rows[ny]; nx++)
						if(bg.walk.rows[ny][nx] == 'N'){
							nidx = ny * bg.walk.f.width + nx;
							break;
						}
				t.assert(nidx >= 0, "the first floor has a notice");
				if(nidx >= 0){
					told := cmd->stepTest(bg, ref Explore->Step(Explore->NOTICE, nidx, 1, "", ""));
					ch := history->generate(cat, bg.run.seed);
					t.assertseq(told, history->sign(cat, ch, bg.walk.f.name, bg.walk.f.depth, nidx, 0),
						"standing at a notice reads the chronicle's notice");
					t.assert(len told > 40, "and it says something");
					mt := cmd->messageTest(bg, ref Explore->Step(Explore->NOTICE, nidx, 1, "", ""));
					t.asserteq(findsub(mt, "MESSAGE 1: " + told + "\n"), 0,
						"a notice opens the message window with its whole text");
					t.assert(findsub(mt, "\nEXPLORE") > 0,
						"a tap closes the window and the party walks on");
				}
				t.assertseq(cmd->messageTest(bg, ref Explore->Step(Explore->MOVED, 0, 0, "", "")),
					"EXPLORE", "a plain step opens no window");
				t.asserteq(findsub(st, "burden "), findsub(st, "\nburden ") + 1,
					"the burden line is a line of its own");
				# A small event is asked about, answered and read, and
				# whoever it wakes comes on when it has been read.
				ev := cmd->eventTest(bg, "stray-dog", 1);
				t.assert(findsub(ev, "ASKED: A dog is sitting ") == 0 &&
					findsub(ev, "MESSAGE: The dog eats it in one bite") > 0 &&
					findsub(ev, "explore") > 0, "a yes is answered in the message window: " + ev);
				t.assertseq(cmd->eventTest(bg, "stray-dog", 1), "NOTHING", "and it does not come again");
				bg.run.gold = 50;
				bg.run.party[0].c.stats.agility = 40;
				fought := 0;
				for(tries := 0; tries < 60 && !fought; tries++){
					bg.run.playtime++;
					keep := bg.run.facts;
					ev = cmd->eventTest(bg, "warm-stone", 1);
					bg.run.facts = keep;
					fought = findsub(ev, "It was asleep behind it.\nbattle") > 0;
				}
				t.assert(fought, "a yes that goes wrong ends in a fight, once it is read");
				te := game->entertown(bg);
				t.assert(te == nil && bg.walk != nil && bg.walk.f.id == "town", "back in town");
				if(bg.walk != nil){
					tst := cmd->sceneText(bg, bg.walk);
					t.asserteq(findsub(tst, "\nburden "), -1,
						"the town scene names no burden");
					tch := history->generate(cat, bg.run.seed);
					t.assert(findsub(tst, "\ntown " + history->problemslug(tch) + "\n") >= 0,
						"the town scene names the town's trouble");
					t.assert(findsub(tst, "\nplace npc:town-gate ") >= 0 && findsub(tst, "\nplace well ") >= 0 &&
						findsub(tst, "\nplace barn ") >= 0,
						"the town scene says where its people and landmarks stand");
					# Those who go about are in it too, and one of
					# them met in the street says who they are, once.
					(sx, sy) := (bg.walk.x, bg.walk.y);
					met := 0;
					for(wi := 0; wi < 5; wi++){
						ww := findsub(tst, "\nplace walk:" + string wi + ":");
						t.assert(ww >= 0, "the town scene says where those who walk about are");
						if(ww < 0 || met)
							continue;
						(nil, wl) := sys->tokenize(tst[ww:], " \n");
						(bg.walk.x, bg.walk.y) = (int hd tl tl wl, int hd tl tl tl wl);
						who := cmd->townNpcAtTest(bg);
						if(findsub(who, "folk:") != 0)
							continue;	# one with a place is as near
						met = 1;
						t.asserteq(cmd->townTalkTest(bg), 1, "one who walks about can be talked to");
						r0 := hd bg.run.rumors;
						t.assert(r0.npcid == who && r0.topic == "hello" && len r0.text > 20,
							"and says who they are");
						t.asserteq(cmd->townTalkTest(bg), 1, "and then something else");
						t.assert((hd bg.run.rumors).topic != "hello", "not the same again");
					}
					t.assert(met, "someone who walks about is met");
					(bg.walk.x, bg.walk.y) = (sx, sy);
					# The board, read three times, tells three notices in turn.
					kidx := -1;
					for(ky := 0; ky < len bg.walk.rows && kidx < 0; ky++)
						for(kx := 0; kx < len bg.walk.rows[ky]; kx++)
							if(bg.walk.rows[ky][kx] == 'K'){
								kidx = ky * bg.walk.f.width + kx;
								break;
							}
					t.assert(kidx >= 0, "the town has its board");
					kstep := ref Explore->Step(Explore->BOARD, kidx, 1, "", "");
					bmoney := bg.run.gold;
					t.asserteq(len game->offers(bg), 3, "the board has three pieces of work");
					cmd->stepTest(bg, kstep);
					t.asserteq(cmd->offersTest(bg, 1), 3, "each is taken by saying yes");
					t.asserteq(len bg.run.quests, 3, "and all are the party's to do");
					t.asserteq(bg.run.gold, bmoney, "with nothing paid yet");
					b0 := cmd->stepTest(bg, kstep);
					b1 := cmd->stepTest(bg, kstep);
					t.assertseq(b0, history->board(cat, tch, 0, bg.run.party[0].c.name, 0),
						"the board's first notice is read first");
					t.assert(b1 != b0 && findsub(b1, "by order of") >= 0,
						"and the next one after it");
					bg.walk.x = kidx % bg.walk.f.width;
					bg.walk.y = kidx / bg.walk.f.width + 1;
					bg.walk.facing = Explore->NORTH;
					b2 := cmd->lookTest(bg);
					t.assert(b2 != "" && b2 != b1 && b2 == history->board(cat, tch, 2, bg.run.party[0].c.name, 0),
						"facing the board, E reads it too");
				}
			}
			t.asserteq(cmd->createSeedTest(), 1,
				"creation seeds differ");
			# A new run wakes in town: talk needs someone in reach,
			# so stand by the townsperson nearest the stair.
			if(ng != nil && ng.walk != nil && ng.walk.f.id == "town")
				standby(ng);
			t.asserteq(cmd->rumorTest(ng), 1,
				"app rumor fallback");
			(mg, me) := game->newrun(cat, big 31);
			t.assert(mg != nil && me == nil, "menu run");
			if(mg != nil){
				t.asserteq(cmd->titleTapTest(nil, 1024, 600, 1), 2,
					"title continue without save");
				t.asserteq(cmd->titleTapTest(mg, 1024, 600, 0), 3,
					"title new run opens create");
				t.asserteq(cmd->titleTapTest(mg, 1024, 600, 2), 4,
					"title about opens dialog");
				t.asserteq(cmd->titleTapTest(mg, 1024, 600, 1), 1,
					"title continue enters explore");
				t.asserteq(cmd->menuTapTest(mg, menuDir, 1024, 600, 0),
					6, "menu save asks");
				t.asserteq(cmd->confirmTapTest(mg, 1024, 600, 1), 1,
					"confirm save");
				t.assert(fileexists(menuDir+"/save.cur"),
					"save file written");
				mg.run.gold = 77;
				t.asserteq(cmd->menuTapTest(mg, menuDir, 1024, 600, 1),
					6, "menu load asks");
				t.asserteq(cmd->confirmTapTest(mg, 1024, 600, 1), 8,
					"confirm load pending");
				lg := cmd->pendingTest();
				t.assert(lg != nil, "loaded state");
				if(lg != nil)
					t.assert(lg.run.gold != 77,
						"load restores saved gold");
				t.asserteq(cmd->menuTapTest(mg, menuDir, 1024, 600, 0),
					6, "menu save asks again");
				t.asserteq(cmd->confirmTapTest(mg, 1024, 600, 0), 5,
					"confirm no returns to menu");
				mg.run.gold = 55;
				t.asserteq(cmd->menuTapTest(mg, menuDir, 1024, 600, 2),
					3, "menu new run opens create");
				(ng2, ne2) := game->menu(mg, "load", menuDir);
				t.assert(ng2 != nil && ne2 == nil, "new run autosaves");
				if(ng2 != nil)
					t.asserteq(ng2.run.gold, 55, "new run saved gold");
				(wg, nil) := game->menu(mg, "load", menuDir);
				t.asserteq(cmd->wipedTest(wg, menuDir, 1024, 600),
					len wg.run.party, "continue after a fall wakes the saved party");
				t.assert(game->save(mg, menuDir) == nil, "saved again");
				mg.run.gold = 99;
				t.asserteq(cmd->menuTapTest(mg, menuDir, 1024, 600, 3),
					7, "menu quit sets flag");
				(qg, qe) := game->menu(mg, "load", menuDir);
				t.assert(qg != nil && qe == nil, "quit autosaves");
				if(qg != nil)
					t.asserteq(qg.run.gold, 99, "quit saved gold");
			}
		}
	}
	if(cmd != nil && dialog != nil){
		(r, de) := dialog->loadtext(ntext, "start");
		t.assert(r != nil && de == nil, "dialog source loads");
		if(r != nil){
			t.asserteq(cmd->dialogTest(r, 1024, 600), 1,
				"app dialog tap dispatch");
			t.assertseq(dialog->text(r), "It opens.",
				"app dialog advanced");
		}
	}
	if(cmd != nil)
		t.asserteq(cmd->stackTest(), 1, "screen stack push/pop");
	if(cmd != nil)
		t.asserteq(cmd->uiTest(1024, 600), 1, "app ui module dispatch");
	# A stale battle fx tag must not survive into the next
	# battle (it fired a phantom spell at battle start).
	t.assert(cmd->fxClearTest() == 1, "battle start clears stale fx");

	# A turn button turns; tapped twice, quickly, it steps sideways.
	(cat5, ce5) := data->loaddir("/data");
	t.assert(ce5 == nil, "data for the turn buttons");
	(pg, pe) := game->newrun(cat5, big 5);
	t.assert(pg != nil && pe == nil, "a run for the turn buttons");
	if(pg != nil){
		pg.walk.facing = Explore->NORTH;
		px := pg.walk.x;
		py := pg.walk.y;
		cmd->padTurnTest(pg, 1, 1000);
		t.assert(pg.walk.facing == Explore->EAST && pg.walk.x == px,
			"one tap turns");
		cmd->padTurnTest(pg, 1, 1200);
		t.assert(pg.walk.facing == Explore->NORTH && pg.walk.x == px + 1 &&
			pg.walk.y == py, "two quick taps sidestep, facing as before");
		cmd->padTurnTest(pg, 1, 1300);
		t.assert(pg.walk.facing == Explore->EAST && pg.walk.x == px + 1,
			"a third tap is a first tap again");
		cmd->padTurnTest(pg, 1, 1651);
		t.assert(pg.walk.facing == Explore->SOUTH && pg.walk.x == px + 1,
			"two slow taps turn about");
		cmd->padTurnTest(pg, -1, 1700);
		t.assert(pg.walk.facing == Explore->EAST && pg.walk.x == px + 1,
			"the other button is no second tap");
		cmd->padTurnTest(pg, 1, 1750);
		pg.walk.facing = Explore->NORTH;
		cmd->padTurnTest(pg, -1, 9000);
		cmd->padTurnTest(pg, -1, 9100);
		t.assert(pg.walk.facing == Explore->NORTH && pg.walk.x == px,
			"the left button sidesteps left");
	}

	# A shop sells what its row shows and buys what the party carries.
	if(cmd != nil){
		(cat4, ce4) := data->loaddir("/data");
		t.assert(ce4 == nil, "data for the shop run");
		(sg4, se4) := game->newrun(cat4, big 7);
		t.assert(sg4 != nil && se4 == nil, "shop run");
		if(sg4 != nil){
			# The smithy's second row, as the screen draws it.
			want := "";
			k := 0;
			for(il := cat4.items; il != nil; il = tl il){
				it := hd il;
				if(it.price > 0 && !it.generated &&
					game->shoptrade(cat4, it.id) == "smith"){
					if(k == 1)
						want = it.id;
					k++;
				}
			}
			sg4.run.gold = 10000;
			before := bagcount(sg4.run.bag, want);
			bm := cmd->shopTest(sg4, "smith", 1024, 600, "1" :: "buy" :: nil);
			t.assert(want != "" && bagcount(sg4.run.bag, want) == before + 1,
				"buying a shop's row buys the thing on that row: " + bm);
			# Sell something the smithy does not stock: the bag's salve.
			sg4.run.bag = ("salve", 2) :: sg4.run.bag;
			salve := data->finditem(cat4, "salve");
			gold := sg4.run.gold;
			first := "";
			for(bl := sg4.run.bag; bl != nil && first == ""; bl = tl bl){
				fi := data->finditem(cat4, (hd bl).t0);
				if(fi != nil && fi.price > 0)
					first = fi.id;
			}
			sm := cmd->shopTest(sg4, "smith", 1024, 600, "sell" :: "0" :: "sell" :: nil);
			t.assertseq(first, "salve", "the sell list starts with the bag's first thing of value");
			t.asserteq(bagcount(sg4.run.bag, "salve"), 1,
				"a shop buys what the party carries, whatever it stocks: " + sm);
			t.asserteq(sg4.run.gold, gold + salve.price / 2, "and pays half its price");
			row0 := "";
			for(il = cat4.items; il != nil && row0 == ""; il = tl il)
				if((hd il).price > 0 && !(hd il).generated &&
					game->shoptrade(cat4, (hd il).id) == "smith")
					row0 = (hd il).id;
			r0 := bagcount(sg4.run.bag, row0);
			sv := bagcount(sg4.run.bag, "salve");
			sm = cmd->shopTest(sg4, "smith", 1024, 600, "sell" :: "buy" :: "0" :: "buy" :: nil);
			t.assert(bagcount(sg4.run.bag, row0) == r0 + 1 && bagcount(sg4.run.bag, "salve") == sv,
				"BUY goes back to the shop's own stock: " + sm);
		}
	}

	# A shop's door opens on its counter: no floor is entered.
	if(cmd != nil){
		(cat6, ce6) := data->loaddir("/data");
		t.assert(ce6 == nil, "data for the doors");
		(sg6, nil) := game->newrun(cat6, big 9);
		t.assert(sg6 != nil && game->entertown(sg6) == nil, "a party in the street");
		doors := "WSAR";
		rooms := array[] of { "smith", "goods", "relief", "inn" };
		for(di := 0; di < len doors; di++){
			(dx, dy) := (-1, -1);
			for(yy := 0; yy < len sg6.walk.rows; yy++)
				for(xx := 0; xx < len sg6.walk.rows[yy]; xx++)
					if(sg6.walk.rows[yy][xx] == doors[di])
						(dx, dy) = (xx, yy);
			t.assert(dx >= 0, "the town has the door " + doors[di:di+1]);
			if(dx < 0)
				continue;
			sg6.walk.x = dx;
			sg6.walk.y = dy;
			kind := Explore->SHOP;
			if(doors[di] == 'R')
				kind = Explore->REST;
			(room, said) := cmd->counterTest(sg6, ref Explore->Step(kind, 0, 1, "", ""));
			t.assertseq(room, rooms[di], "a door opens on its own counter");
			t.assert(said != "", "and the keeper speaks first");
			t.assert(findsub(cmd->roomText(), "kind shop-" + rooms[di]) == 0, "the view is told whose room it is");
			t.assert(sg6.walk.f.id == "town" && sg6.returnwalk == nil, "the party has not left the street");
		}
		# A camp trader's, below; and a save from inside an old shop.
		street := sg6.walk;
		for(yy := 0; yy < len street.rows; yy++)
			for(xx := 0; xx < len street.rows[yy]; xx++)
				if(street.rows[yy][xx] == 'S')
					(street.x, street.y) = (xx, yy);
		ff := ref *street.f;
		sg6.walk.f = ff;
		ff.id = "deep-test";
		(cr, nil) := cmd->counterTest(sg6, ref Explore->Step(Explore->SHOP, 0, 1, "", ""));
		t.assertseq(cr, "camp", "below ground a counter is a camp trader's");
		ff.id = "shop-smith";
		(cr, nil) = cmd->counterTest(sg6, ref Explore->Step(Explore->SHOP, 0, 1, "", ""));
		t.assertseq(cr, "smith", "a game saved inside an old shop still finds its keeper");
	}

	# A shop's row runs out as the party buys from it.
	if(cmd != nil){
		(cat5, ce5) := data->loaddir("/data");
		t.assert(ce5 == nil, "data for the stock run");
		(sg5, se5) := game->newrun(cat5, big 8);
		t.assert(sg5 != nil && se5 == nil, "stock run");
		if(sg5 != nil){
			first := "";
			for(il := cat5.items; il != nil && first == ""; il = tl il)
				if(game->stocks(sg5, "relief", hd il))
					first = (hd il).id;
			sg5.run.gold = 10000;
			n := game->shelfsize(sg5, "relief", first);
			taps: list of string;
			for(k := 0; k < n + 1; k++)
				taps = "0" :: "buy" :: taps;
			before := bagcount(sg5.run.bag, first);
			msg := cmd->shopTest(sg5, "relief", 1024, 600, taps);
			t.asserteq(bagcount(sg5.run.bag, first), before + n,
				"the shop sells a row until its shelf is empty");
			t.assertseq(msg, "sold out", "then says it is sold out");
		}
	}

	# Healing from the party screen: the mender's button, then whom.
	if(cmd != nil){
		(cat3, ce3) := data->loaddir("/data");
		t.assert(ce3 == nil, "data for the party screen run");
		(pg, pe) := game->newrunwith(cat3, big 12,
			"mender" :: "warden" :: "wayfarer" :: nil,
			"Ilse" :: "Bram" :: "Sennet" :: nil);
		t.assert(pg != nil && pe == nil, "party screen run");
		if(pg != nil){
			wc := pg.run.party[1].c;
			wc.points = 1;
			will := wc.stats.willpower;
			t.asserteq(cmd->partyStatTest(pg, 1024, 600, 1, Rules->WIL), 0, "a point kept back is spent on the party page");
			t.asserteq(wc.stats.willpower, will + 1, "and the stat goes up");
			cmd->partyStatTest(pg, 1024, 600, 1, Rules->WIL);
			t.asserteq(wc.stats.willpower, will + 1, "with none left, nothing is raised");
			wc.hp = 1;
			pm := cmd->partyTechTest(pg, 1024, 600, 0, 0, -1);
			t.asserteq(findsub(pm, "TAP WHO"), findsub(pm, "Mend: ") + 6,
				"the party screen asks whom mend is for");
			t.asserteq(wc.hp, 1, "nothing is cast before the target is chosen");
			pm = cmd->partyTechTest(pg, 1024, 600, 0, 0, 1);
			t.assert(wc.hp > 1, "tapping the hurt ally mends them");
			t.assert(findsub(pm, "Bram +") > 0, "and the screen says by how much");
			sc := pg.run.party[2].c;
			sc.hp = 1;
			wc.hp = 1;
			pm = cmd->partyTechTest(pg, 1024, 600, 0, 1, -1);
			t.assert(wc.hp > 1 && sc.hp > 1,
				"field dressing tends the whole line at once");
			t.assertseq(cmd->partyTechTest(pg, 1024, 600, 1, 0, -1), "no button",
				"a warden's sheet has no technique button");
		}
	}

	# The killing blow plays before the results screen:
	# the battle stays live with its fx, then results
	# show, then dismiss returns to the explore screen.
	if(cmd != nil){
		(cat2, ce2) := data->loaddir("/data");
		t.assert(ce2 == nil, "data for results run");
		(rg2, re2) := game->newrun(cat2, big 41);
		t.assert(rg2 != nil && re2 == nil, "results run");
		if(rg2 != nil){
			kst := ref Explore->Step(Explore->ENCOUNTER, 0, 1,
				"", "grout-rat");
			t.assert(game->startbattle(rg2, kst) == nil,
				"results battle starts");
			# No one is to gain a level by it.
			for(xi := 0; xi < len rg2.run.party; xi++)
				rg2.run.party[xi].c.level = 9;
			t.asserteq(cmd->resultsTest(rg2, 1024, 600), 7,
				"kill plays, results show, dismiss returns");
			t.assert(game->startbattle(rg2, kst) == nil,
				"level-up results battle starts");
			t.asserteq(cmd->resultsLevelTest(rg2, 1024, 600), 7,
				"results with level-up spend and return");
			t.assert(game->startbattle(rg2, kst) == nil,
				"defeat results battle starts");
			t.asserteq(cmd->resultsDefeatTest(rg2, 1024, 600), 15,
				"defeat results dismiss to a clean mode");
			(lg, nil) := game->newrun(rg2.cat, big 51);
			t.assertseq(cmd->risenTest(lg), "message levelup explore kept",
				"a level gained outside a fight opens the step-up screen, once");
			tst := ref Explore->Step(Explore->FIXED, 0, 1, "", "stair-ambush");
			(ag, nil) := game->newrun(rg2.cat, big 9);
			sys->create("/tmp/pubapp", Sys->OREAD, Sys->DMDIR | 8r755);
			t.assertseq(cmd->ambushTest(ag), "explore", "a trap's ambush, won, goes back to the floor");
			(pg, nil) := game->newrun(rg2.cat, big 31);
			t.assertseq(cmd->pubTest(pg, "/tmp/pubapp"), "", "an evening at the public house, by its buttons");
			in2 := cmd->innTest(rg2);
			t.asserteq(in2 & 3, 3, "a night at the inn shows on the party's bars");
			t.asserteq(in2 & 4, 4, "the inn asks before it takes the gold");
			for(hi := 0; hi < len rg2.run.party; hi++)
				rg2.run.party[hi].c.hp = 400;
			t.assert(game->startbattle(rg2, tst) == nil, "turns battle starts");
			t.assertseq(cmd->turnsTest(rg2, 1024, 600), "",
				"no one is hurt but on a turn that is shown");
			for(hi = 0; hi < len rg2.run.party; hi++)
				rg2.run.party[hi].c.hp = 400;
			t.assert(game->startbattle(rg2, tst) == nil, "shown battle starts");
			t.assertseq(cmd->shownTest(rg2, 1024, 600), "",
				"what a hero does is shown as itself, and what each got back is told");
		}
	}

	finish(t);
}

mkdir(path: string, perm: int)
{
	sys->create(path, Sys->OREAD, Sys->DMDIR|perm);
}

fileexists(path: string): int
{
	fd := sys->open(path, Sys->OREAD);
	if(fd == nil)
		return 0;
	return 1;
}

findbag(bag: list of (string, int), id: string): int
{
	i := 0;
	for(; bag != nil; bag = tl bag){
		if((hd bag).t0 == id)
			return i;
		i++;
	}
	return -1;
}

finish(t: ref T)
{
	if(testing->done(t)){
		testing->summary(1, 0, 0);
		return;
	}
	testing->summary(1, 1, 0);
	raise "fail:app tests failed";
}

findsub(s, p: string): int
{
	if(len p == 0)
		return 0;
	for(i := 0; i + len p <= len s; i++)
		if(s[i:i+len p] == p)
			return i;
	return -1;
}

bagcount(bag: list of (string, int), id: string): int
{
	for(; bag != nil; bag = tl bag)
		if((hd bag).t0 == id)
			return (hd bag).t1;
	return 0;
}

# Put the party on the spot of the townsperson nearest it.
standby(g: ref Game->State)
{
	bd := 1000000;
	bx := g.walk.x;
	by := g.walk.y;
	for(pl := game->townplaces(g.run.seed); pl != nil; pl = tl pl){
		p := hd pl;
		if(len p.name <= 4 || p.name[0:4] != "npc ")
			continue;
		d := p.x - g.walk.x;
		if(d < 0) d = -d;
		e := p.y - g.walk.y;
		if(e < 0) e = -e;
		if(d + e < bd){
			bd = d + e;
			bx = p.x;
			by = p.y;
		}
	}
	g.walk.x = bx;
	g.walk.y = by;
}
