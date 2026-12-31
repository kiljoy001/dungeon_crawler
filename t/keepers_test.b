implement KeepersTest;

include "sys.m";
	sys: Sys;

include "draw.m";

include "testing.m";
	testing: Testing;
	T: import testing;

include "save.m";
	rules: Rules;
	data: Data;

include "keepers.m";
	keepers: Keepers;

KeepersTest: module {
	init: fn(ctxt: ref Draw->Context, args: list of string);
};

stderr: ref Sys->FD;

hero(name: string, phy: int): ref Save->Member
{
	return ref Save->Member(rules->newcharacter(name, "warden",
		Rules->Stats(phy, 20, 20, 20, 20), ""), nil);
}

has(s, w: string): int
{
	for(i := 0; i + len w <= len s; i++)
		if(s[i:i + len w] == w)
			return 1;
	return 0;
}

init(nil: ref Draw->Context, nil: list of string)
{
	sys = load Sys Sys->PATH;
	stderr = sys->fildes(2);
	testing = load Testing Testing->PATH;
	rules = load Rules Rules->PATH;
	keepers = load Keepers Keepers->PATH;
	if(testing == nil || rules == nil || keepers == nil){
		sys->fprint(stderr, "keepers_test: cannot load a module: %r\n");
		raise "fail:load";
	}
	testing->init();
	t := testing->newT("keepers");

	party := array[] of { hero("Oson", 20), hero("Saben", 60) };
	blade := ref Rules->Item("blade", "Gate cleaver", "weapon", "", "physical", "", "maul",
		5, 0, 0, 0, 100, 0, 0, 0, 0, 0, "common", 0, 1, 1, ("physical", 50) :: nil, "");
	trades := array[] of { "smith", "goods", "relief", "camp" };
	for(i := 0; i < len trades; i++){
		tr := trades[i];
		for(j := 0; j < i; j++)
			t.assert(keepers->name(tr) != keepers->name(trades[j]), "each shop has its own keeper");
		for(what := Keepers->GREET; what <= Keepers->BUYING; what++)
			for(n := 0; n < 4; n++){
				s := keepers->speak(tr, what, party, blade, n);
				t.assert(s != "" && len s <= 220, tr + " has something to say that fits the window");
			}
		t.assert(keepers->speak(tr, Keepers->GREET, party, nil, 0) !=
			keepers->speak(tr, Keepers->GREET, party, nil, 1), "a keeper does not always greet alike");
		s := keepers->advise(tr, party, blade, "Saben", "Rust blade");
		t.assert(has(s, "Saben") && has(s, "Rust blade") && len s <= 220,
			"a keeper says whom a thing would better, and what it is better than");
		s = keepers->advise(tr, party, blade, "Saben", "");
		t.assert(has(s, "Saben") && len s <= 220, "or that they go without");
		fair := keepers->advise(tr, party, blade, "", "");
		t.assert(!has(fair, "Saben") && !has(fair, "Oson") && len fair <= 220, "and owns to it when it would better nobody");
		party[1].c.stats.physical = 20;
		s = keepers->advise(tr, party, blade, "", "");
		t.assert(!has(s, "Saben") && !has(s, "Oson") && s != fair, "and does not say so of one who cannot");
		party[1].c.stats.physical = 60;
		party[1].c.hp = 0;
		t.assert(has(keepers->speak(tr, Keepers->GREET, party, nil, 0), "Saben"),
			"a keeper sees who is down");
		party[1].c.hp = 1;
		t.assert(keepers->speak(tr, Keepers->GREET, party, nil, 0) ==
			keepers->speak(tr, Keepers->GREET, party, nil, 1), "or that someone is badly hurt");
		party[1].c.hp = rules->charmaxhp(party[1].c);
	}
	# Well, badly hurt, or with someone down: no two of them say it in the same words.
	all := array[] of { "smith", "goods", "relief", "camp", "pub", "inn" };
	same := "";
	for(how := 0; how < 3; how++){
		if(how > 0)
			party[1].c.hp = 2 - how;
		for(i = 0; i < len all; i++)
			for(j := 0; j < i; j++)
				for(what := Keepers->GREET; what <= Keepers->BUYING; what++)
					for(n := 0; n < 9; n++)
						if(keepers->speak(all[i], what, party, blade, n / 3) ==
						    keepers->speak(all[j], what, party, blade, n % 3))
							same = all[i] + " and " + all[j] + ": " + keepers->speak(all[i], what, party, blade, n / 3);
	}
	party[1].c.hp = rules->charmaxhp(party[1].c);
	t.assertseq(same, "", "no two keepers say the same thing");
	t.assert(keepers->inn(1, 0) != keepers->inn(0, 0), "the innkeeper knows who has paid");
	for(q := 0; q < 3; q++){
		ask := keepers->speak("inn", Keepers->GREET, party, nil, q);
		t.assert(has(ask, "8 gold") && len ask <= 220, "the innkeeper names the price");
	}
	party[1].c.hp = 0;
	t.assert(has(keepers->speak("inn", Keepers->GREET, party, nil, 0), "Saben") &&
		has(keepers->speak("inn", Keepers->GREET, party, nil, 0), "8 gold"), "and sees who is down");
	party[1].c.hp = rules->charmaxhp(party[1].c);
	t.assertseq(keepers->name("inn"), Keepers->INNKEEPER, "the inn is the innkeeper's");
	t.assertseq(keepers->faceof(Keepers->INNKEEPER), "inn", "the innkeeper has a face");
	t.assertseq(keepers->faceof("Watchman Vance"), "guard", "as has the gate's guard");
	t.assertseq(keepers->faceof("no one"), "", "no one has none");
	t.assertseq(keepers->faceof("Maren of Threshold"), "villager", "and Maren, one of her own");
	data = load Data Data->PATH;
	(cat, err) := data->loaddir("/data");
	if(err != nil){
		t.assert(0, "load /data: " + err);
		finish(t);
		return;
	}
	twice := "";
	trades = array[] of { "smith", "goods", "relief", "camp", "inn", "pub" };
	for(i = 0; i < len trades; i++)
		for(l := cat.npcs; l != nil; l = tl l)
			if((hd l).name == keepers->name(trades[i]))
				twice = (hd l).name;
	t.assertseq(twice, "", "no one is behind a counter and out in the street as well");
	finish(t);
}

finish(t: ref T)
{
	if(testing->done(t)){
		testing->summary(1, 0, 0);
		return;
	}
	testing->summary(1, 1, 0);
	raise "fail:keepers tests failed";
}
