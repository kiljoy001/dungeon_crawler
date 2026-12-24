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
	createCycleTest: fn(): int;
	createSeedTest: fn(): int;
	rumorTest: fn(g: ref Game->State): int;
	titleTapTest: fn(g: ref Game->State, w, h, row: int): int;
	menuTapTest: fn(g: ref Game->State, dir: string, w, h, row: int): int;
	pendingTest: fn(): ref Game->State;
	confirmTapTest: fn(g: ref Game->State, w, h, choice: int): int;
	fxClearTest: fn(): int;
	resultsTest: fn(g: ref Game->State, w, h: int): int;
	resultsLevelTest: fn(g: ref Game->State, w, h: int): int;
	resultsDefeatTest: fn(g: ref Game->State, w, h: int): int;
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
				t.assertseq(g.run.party[0].c.weapon, "iron-shard",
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
				t.asserteq(len ng.run.party, 3, "creation party three");
				t.assertseq(ng.run.party[0].c.calling, "Wayfarer",
					"creation calling");
				t.assertseq(ng.run.party[0].c.name, data->nameat(cat, 4),
					"creation name");
			}
			t.asserteq(cmd->createCycleTest(), 1,
				"creation cycle skips used callings");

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
					t.assertseq(told, history->notice(ch, bg.walk.f.name, bg.walk.f.depth, nidx),
						"standing at a notice reads the chronicle's notice");
					t.assert(len told > 40, "and it says something");
				}
				t.asserteq(findsub(st, "burden "), findsub(st, "\nburden ") + 1,
					"the burden line is a line of its own");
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
					b0 := cmd->stepTest(bg, kstep);
					b1 := cmd->stepTest(bg, kstep);
					t.assertseq(b0, history->board(cat, tch, 0, bg.run.party[0].c.name, 0),
						"the board's first notice is read first");
					t.assert(b1 != b0 && findsub(b1, "by order of") >= 0,
						"and the next one after it");
				}
			}
			t.asserteq(cmd->createSeedTest(), 1,
				"creation seeds differ");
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
			t.asserteq(cmd->resultsTest(rg2, 1024, 600), 7,
				"kill plays, results show, dismiss returns");
			t.assert(game->startbattle(rg2, kst) == nil,
				"level-up results battle starts");
			t.asserteq(cmd->resultsLevelTest(rg2, 1024, 600), 7,
				"results with level-up spend and return");
			t.assert(game->startbattle(rg2, kst) == nil,
				"defeat results battle starts");
			t.asserteq(cmd->resultsDefeatTest(rg2, 1024, 600), 3,
				"defeat results dismiss to a clean mode");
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
