implement TalkTest;

include "sys.m";
	sys: Sys;

include "draw.m";

include "testing.m";
	testing: Testing;
	T: import testing;

include "game.m";
	game: Game;
	data: Data;

include "history.m";
	hist: History;

TalkTest: module {
	init: fn(ctxt: ref Draw->Context, args: list of string);
};

Cmd: module {
	init: fn(ctxt: ref Draw->Context, args: list of string);
	talkTest: fn(g: ref Game->State): int;
	townTalkTest: fn(g: ref Game->State): int;
	addrTalkTest: fn(g: ref Game->State, addr: string): int;
	talkText: fn(g: ref Game->State, addr: string): string;
	purposeTest: fn(g: ref Game->State, npcid: string): string;
	townNpcAtTest: fn(g: ref Game->State): string;
};

stderr: ref Sys->FD;
deadaddr: con "tcp!127.0.0.1!1";

init(nil: ref Draw->Context, nil: list of string)
{
	sys = load Sys Sys->PATH;
	stderr = sys->fildes(2);
	testing = load Testing Testing->PATH;
	if(testing == nil){
		sys->fprint(stderr, "talk_test: cannot load %s: %r\n", Testing->PATH);
		raise "fail:load";
	}
	testing->init();
	t := testing->newT("talk");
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
	t.assert(game != nil && data != nil, "game modules load");
	if(cmd != nil && game != nil && data != nil){
		(cat, err) := data->loaddir("/data");
		t.assert(err == nil, "data for run");
		if(err == nil){
			(g, e2) := game->newrun(cat, big 5);
			t.assert(g != nil && e2 == nil, "new run");
			if(g != nil){
				# The stranger waits on the entrance cell.  A hold
				# there talks; with no 9P address the offline
				# fallback from /data/rumors.tab must answer.
				t.asserteq(cmd->talkTest(g), 1,
					"offline talk at the entrance starts a rumor");
				# A configured but unreachable server must fall
				# back too (DESIGN 13.4).  Start clean so this
				# is a first talk, not a reuse.
				g.run.rumors = nil;
				t.asserteq(cmd->addrTalkTest(g, deadaddr), 1,
					"down 9P server falls back to a rumor");
				# Each NPC tells at most two rumors, never the
				# same one twice: the second talk must tell a
				# new rumor and add one record, and the third
				# talk must add none.
				g.run.rumors = nil;
				txt1 := cmd->talkText(g, deadaddr);
				t.assert(len txt1 > 0,
					"live-down first talk starts a rumor");
				n := len g.run.rumors;
				txt2 := cmd->talkText(g, deadaddr);
				t.assert(len txt2 > 0,
					"live-down second talk starts a rumor");
				t.assert(txt2 != txt1,
					"live-down second talk tells a new rumor");
				t.asserteq(len g.run.rumors, n + 1,
					"live-down second talk adds one record");
				txt3 := cmd->talkText(g, deadaddr);
				t.assert(len txt3 > 0,
					"live-down third talk still answers");
				t.asserteq(len g.run.rumors, n + 1,
					"live-down third talk adds no record");
				# Townfolk encounters are rumors, not battles,
				# and must answer offline as well.
				if(game->entertown(g) == nil){
					t.asserteq(cmd->townTalkTest(g), 1,
						"offline townfolk encounter starts a rumor");
					# The first town telling is a history hook:
					# a relic lead or a keeper's gospel.
					if(g.run.rumors != nil){
						r := hd g.run.rumors;
						t.assert(findsub(r.text, "sleeps in") >= 0 ||
							findsub(r.text, "was lost in") >= 0 ||
							findsub(r.topic, "gospel:") >= 0 ||
							findsub(r.topic, "turnin:") >= 0,
							"town first talk is a history hook");
					}
					# Talk speaks to the real town NPC you
					# are standing by, not a district
					# guess: by the west shop it is the
					# merchant, by the east inn the
					# villager, in the square the keeper,
					# and at the north gate the guard.
					g.walk.x = 2; g.walk.y = 4;
					t.assertseq(cmd->townNpcAtTest(g),
						"town-merchant",
						"talk by the shop is the merchant");
					g.walk.x = 12; g.walk.y = 6;
					t.assertseq(cmd->townNpcAtTest(g),
						"town-villager",
						"talk by the inn is the villager");
					g.walk.x = 7; g.walk.y = 6;
					t.assertseq(cmd->townNpcAtTest(g),
						"threshold-keeper",
						"talk in the square is the keeper");
					g.walk.x = 7; g.walk.y = 2;
					t.assertseq(cmd->townNpcAtTest(g),
						"town-guard",
						"talk at the gate is the guard");
					# District guesses get these wrong:
					# the south-west corner is nearer the
					# keeper than the merchant, and the
					# north-east is nearer the villager
					# than the gate guard.
					g.walk.x = 4; g.walk.y = 13;
					t.assertseq(cmd->townNpcAtTest(g),
						"threshold-keeper",
						"south-west talk is the keeper");
					g.walk.x = 13; g.walk.y = 3;
					t.assertseq(cmd->townNpcAtTest(g),
						"town-villager",
						"north-east talk is the villager");
					# And a real talk there is recorded
					# under that NPC's own name.
					g.walk.x = 2; g.walk.y = 4;
					t.asserteq(cmd->townTalkTest(g), 1,
						"talk by the shop starts a rumor");
					if(g.run.rumors != nil)
						t.assertseq((hd g.run.rumors).npcid,
							"town-merchant",
							"shop rumor is the merchant's");
					# Town NPCs have jobs.  The merchant buys a
					# carried relic, the keeper rewards a return
					# and then tells the chronicle in order, the
					# guard trains for gold, and the villager
					# tells the other version.
					hist = load History History->PATH;
					t.assert(hist != nil, "history loads for purposes");
					if(hist != nil){
						ch := hist->generate(cat, g.run.seed);
						t.assert(ch != nil && ch.relics != nil,
							"chronicle for purposes");
						if(ch != nil && ch.relics != nil){
							rl := hd ch.relics;
							# An unclaimed copy proves nothing:
							# the merchant will not buy it and
							# the keeper will not reward it.
							g.run.bag = (rl.itemid, 1) :: nil;
							g.run.gold = 50;
							pt0 := cmd->purposeTest(g, "town-merchant");
							t.assertseq(pt0, "",
								"merchant ignores an unclaimed relic");
							t.assert(baghas(g, rl.itemid),
								"unclaimed relic stays in the bag");
							# A relic counts only once it was
							# claimed from its floor: file the
							# claim mark, as a chest would.
							g.run.rumors = (ref Save->Rumor("relic",
								rl.name, "", 1, 1)) :: g.run.rumors;
							g.run.gold = 0;
							pt := cmd->purposeTest(g, "town-merchant");
							t.assert(findsub(pt, rl.name) >= 0,
								"merchant names the relic");
							t.assert(baghas(g, rl.itemid) == 0,
								"merchant took the relic");
							t.assert(g.run.gold > 0,
								"merchant paid for the relic");
							g.run.bag = (rl.itemid, 1) :: nil;
							gold0 := g.run.gold;
							pt = cmd->purposeTest(g, "threshold-keeper");
							t.assert(findsub(pt, rl.name) >= 0,
								"keeper names the returned relic");
							t.assert(g.run.gold > gold0,
								"keeper paid a reward");
							pt = cmd->purposeTest(g, "threshold-keeper");
							t.assert(len pt > 0,
								"keeper then tells the chronicle");
							g.run.gold = 100;
							xp0 := g.run.party[0].c.xp;
							pt = cmd->purposeTest(g, "town-guard");
							t.asserteq(g.run.gold, 85,
								"guard charges 15 gold");
							t.assert(g.run.party[0].c.xp > xp0,
								"training grants xp");
							pt = cmd->purposeTest(g, "town-villager");
							t.assert(findsub(pt, "otherwise") >= 0,
								"villager tells it otherwise");
						}
					}
				}
			}
		}
	}
	if(testing->done(t)){
		testing->summary(1, 0, 0);
		return;
	}
	testing->summary(1, 1, 0);
	raise "fail:talk tests failed";
}

baghas(g: ref Game->State, id: string): int
{
	if(g == nil || g.run == nil)
		return 0;
	for(l := g.run.bag; l != nil; l = tl l){
		(it, n) := hd l;
		if(it == id && n > 0)
			return 1;
	}
	return 0;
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
