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

TalkTest: module {
	init: fn(ctxt: ref Draw->Context, args: list of string);
};

Cmd: module {
	init: fn(ctxt: ref Draw->Context, args: list of string);
	talkTest: fn(g: ref Game->State): int;
	townTalkTest: fn(g: ref Game->State): int;
	addrTalkTest: fn(g: ref Game->State, addr: string): int;
	talkText: fn(g: ref Game->State, addr: string): string;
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
					# it names a lost relic and its floor.
					if(g.run.rumors != nil){
						r := hd g.run.rumors;
						t.assert(findsub(r.text, "sleeps in") >= 0 ||
							findsub(r.text, "was lost in") >= 0,
							"town first talk is a relic lead");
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

findsub(s, p: string): int
{
	if(len p == 0)
		return 0;
	for(i := 0; i + len p <= len s; i++)
		if(s[i:i+len p] == p)
			return i;
	return -1;
}
