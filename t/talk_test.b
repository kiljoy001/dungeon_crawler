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
	stepTestTalks: fn(g: ref Game->State): int;
	talkText: fn(g: ref Game->State): string;
	purposeTest: fn(g: ref Game->State, npcid: string): string;
	townNpcAtTest: fn(g: ref Game->State): string;
};

stderr: ref Sys->FD;

# Stand the party on a walkable cell next to somebody, looking at them.
beside(g: ref Game->State, p: ref Game->TownPlace)
{
	dx := array[] of { 0, -1, 0, 1 };	# they are north, east, south, west
	dy := array[] of { 1, 0, -1, 0 };
	for(d := 0; d < 4; d++){
		(x, y) := (p.x + dx[d], p.y + dy[d]);
		if(g.walk.rows[y][x] == '.'){
			(g.walk.x, g.walk.y, g.walk.facing) = (x, y, d);
			return;
		}
	}
}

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
				# The way in is empty: whoever lives here stands a
				# few steps on, and answers only from beside them.
				t.asserteq(cmd->talkTest(g), 0, "nobody unseen answers at the way in");
				p := game->resident(g);
				t.assert(p != nil && p.name == "npc stair-warden", "the stair warden stands on the upper stair");
				if(p != nil){
					beside(g, p);
					t.asserteq(cmd->talkTest(g), 1, "beside them, E talks");
					t.assert(findsub((hd g.run.rumors).text, "I'm the warden here") >= 0,
						"and they say who they are, in words of their own");
					said: list of string;
					way := again := 0;
					for(k := 0; k < 30; k++){
						s := cmd->talkText(g);
						t.assert(len s > 0, "they always answer");
						if(findsub(s, "The way down?") >= 0)
							way++;
						for(sl := said; sl != nil && k < 6; sl = tl sl)
							if(hd sl == s)
								again++;
						said = s :: said;
					}
					t.asserteq(way, 1, "they tell the way to the stair down, once");
					t.asserteq(again, 0, "and do not repeat themselves");
				}
				# In town no one walks up to the party: talk is
				# pressed for, standing by whoever is to answer.
				if(game->entertown(g) == nil){
					t.asserteq(g.walk.f.rate, 0, "the town rolls no meetings");
					t.assert(g.walk.f.encounters == nil, "and has no townfolk encounters");
					rn := len g.run.rumors;
					t.asserteq(cmd->stepTestTalks(g), 0,
						"a step in town starts no talk");
					t.asserteq(len g.run.rumors, rn, "and tells nothing");
					# Pressing talk with no one near: no answer.
					ex := g.walk.x;
					ey := g.walk.y;
					far := 1;
					for(pl0 := game->townplaces(g.run.seed); pl0 != nil; pl0 = tl pl0)
						if(len (hd pl0).name > 4 && (hd pl0).name[0:4] == "npc " &&
							abs((hd pl0).x - ex) + abs((hd pl0).y - ey) <= 1)
							far = 0;
					if(far){
						t.asserteq(cmd->townTalkTest(g), 0,
							"no one answers out of earshot");
						t.asserteq(len g.run.rumors, rn, "and nothing is told");
					}
					# Beside the nearest townsperson to the stair, a press answers.
					bd := 1000;
					bx := ex;
					by := ey;
					for(pl0 = game->townplaces(g.run.seed); pl0 != nil; pl0 = tl pl0){
						p0 := hd pl0;
						if(len p0.name > 4 && p0.name[0:4] == "npc " &&
							abs(p0.x - ex) + abs(p0.y - ey) < bd){
							bd = abs(p0.x - ex) + abs(p0.y - ey);
							bx = p0.x;
							by = p0.y;
						}
					}
					g.walk.x = bx;
					g.walk.y = by;
					t.asserteq(cmd->townTalkTest(g), 1,
						"pressing talk by a townsperson starts a rumor");
					# The first town telling is a history hook:
					# a lead to one of the chronicle's relics, in
					# any of its four tellings, or a keeper's gospel.
					if(g.run.rumors != nil){
						r := hd g.run.rumors;
						hk := load History History->PATH;
						lead := 0;
						if(hk != nil){
							hch := hk->generate(cat, g.run.seed);
							for(rl := hch.relics; hch != nil && rl != nil; rl = tl rl)
								if((r.topic == (hd rl).name || r.topic == "relic:" + (hd rl).name) &&
									findsub(r.text, (hd rl).name) >= 0)
									lead = 1;
						}
						t.assert(lead ||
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
					# Each stands where the town's streets put
					# them (game->townplaces).
					who := array[] of {
						("town-shop", "town-merchant", "talk by the shop is the merchant"),
						("town-inn", "town-villager", "talk by the inn is the villager"),
						("town", "threshold-keeper", "talk in the square is the keeper"),
						("town-gate", "town-guard", "talk at the gate is the guard"),
					};
					for(wi := 0; wi < len who; wi++){
						(where, npcid, why) := who[wi];
						stood := 0;
						for(pl := game->townplaces(g.run.seed); pl != nil; pl = tl pl)
							if((hd pl).name == "npc " + where){
								g.walk.x = (hd pl).x;
								g.walk.y = (hd pl).y;
								stood = 1;
								break;
							}
						t.assert(stood, "the town has a place for " + where);
						t.assertseq(cmd->townNpcAtTest(g), npcid, why);
					}
					# Talk carries a step and no further: beside
					# the merchant's spot it is the merchant; from a
					# corner out of reach of anyone, no one answers.
					where2id := array[] of {
						("town-shop", "town-merchant"), ("town-inn", "town-villager"),
						("town", "threshold-keeper"), ("town-gate", "town-guard"),
					};
					corners := array[] of {
						(1, 1), (g.walk.f.width - 2, 1),
						(1, g.walk.f.height - 2), (g.walk.f.width - 2, g.walk.f.height - 2),
					};
					for(ci := 0; ci < len corners; ci++){
						(qx, qy) := corners[ci];
						nd := 1000;
						for(pl := game->townplaces(g.run.seed); pl != nil; pl = tl pl){
							p := hd pl;
							if(len p.name > 4 && p.name[0:4] == "npc " && abs(p.x - qx) + abs(p.y - qy) < nd)
								nd = abs(p.x - qx) + abs(p.y - qy);
						}
						g.walk.x = qx;
						g.walk.y = qy;
						got := cmd->townNpcAtTest(g);
						if(nd > 1){
							t.assertseq(got, "", "from a corner no one answers");
							continue;
						}
						nearest := 0;
						for(pl = game->townplaces(g.run.seed); pl != nil; pl = tl pl){
							p := hd pl;
							if(len p.name < 5 || p.name[0:4] != "npc " || abs(p.x - qx) + abs(p.y - qy) != nd)
								continue;
							for(wi = 0; wi < len where2id; wi++){
								(wh, id) := where2id[wi];
								if(wh == p.name[4:] && id == got)
									nearest = 1;
							}
						}
						t.assert(nearest, "corner talk is the nearest townsperson: " + got);
					}
					for(ps := game->townplaces(g.run.seed); ps != nil; ps = tl ps)
						if((hd ps).name == "npc town-shop"){
							besides := array[] of {(1, 0), (-1, 0), (0, 1), (0, -1)};
							for(bi := 0; bi < len besides; bi++){
								(dx, dy) := besides[bi];
								g.walk.x = (hd ps).x + dx;
								g.walk.y = (hd ps).y + dy;
								if(cmd->townNpcAtTest(g) == "town-merchant")
									break;
							}
							t.assertseq(cmd->townNpcAtTest(g), "town-merchant",
								"a step beside the merchant is close enough to talk");
							t.asserteq(cmd->stepTestTalks(g), 0,
								"walking up to the merchant starts no talk");
							g.walk.x = (hd ps).x + 2;
							g.walk.y = (hd ps).y + 2;
							t.assert(cmd->townNpcAtTest(g) != "town-merchant",
								"two steps off the merchant does not hear");
						}
					# And a real talk there is recorded
					# under that NPC's own name.
					for(pl := game->townplaces(g.run.seed); pl != nil; pl = tl pl)
						if((hd pl).name == "npc town-shop"){
							g.walk.x = (hd pl).x;
							g.walk.y = (hd pl).y;
						}
					t.asserteq(cmd->townTalkTest(g), 1,
						"talk by the shop starts a rumor");
					if(g.run.rumors != nil)
						t.assertseq((hd g.run.rumors).npcid,
							"town-merchant",
							"shop rumor is the merchant's");
					# Town NPCs have jobs.  The merchant buys a
					# carried relic, the keeper rewards a return
					# and then names the next relic out, the
					# guard trains for gold, and the villager
					# gives town knowledge (inn, shops, folk).
					# Nobody recites the chronicle as small
					# talk: those lines all start "In 40,".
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
							t.assert(findsub(pt, "Bring it back to me") >= 0,
								"keeper then names the next relic out");
							t.assert(findsub(pt, "In 40") < 0,
								"keeper does not recite the chronicle");
							g.run.gold = 100;
							xp0 := g.run.party[0].c.xp;
							pt = cmd->purposeTest(g, "town-guard");
							t.asserteq(g.run.gold, 85,
								"guard charges 15 gold");
							t.assert(g.run.party[0].c.xp > xp0,
								"training grants xp");
							pt = cmd->purposeTest(g, "town-villager");
							t.assert(findsub(pt, "inn") >= 0 &&
								findsub(pt, "8 gold") >= 0,
								"villager gives inn prices, not lore");
							t.assert(findsub(pt, "In 40") < 0,
								"villager does not recite the chronicle");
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

abs(n: int): int
{
	if(n < 0)
		return -n;
	return n;
}
