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
	createCycleTest: fn(): int;
};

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
				wi := findbag(g.run.bag, "iron-shard");
				si := findbag(g.run.bag, "salve");
				t.assert(wi >= 0 && si >= 0, "starter kit items");
				t.assert(cmd->bagTap(g, Game->BAG_EQUIP, wi, 0) == nil,
					"app equip dispatch");
				t.assertseq(g.run.party[0].c.weapon, "iron-shard",
					"equipped weapon");
				g.run.party[0].c.hp = 10;
				si = findbag(g.run.bag, "salve");
				t.assert(si >= 0, "salve still in bag");
				t.assert(cmd->bagTap(g, Game->BAG_USE, si, 0) == nil,
					"app use dispatch");
				t.assert(g.run.party[0].c.hp > 10, "salve healed");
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
	finish(t);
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
