implement DataTest;

include "sys.m";
	sys: Sys;

include "draw.m";

include "testing.m";
	testing: Testing;
	T: import testing;

include "data.m";
	data: Data;
	Catalog: import data;
	Enemy: import data;

DataTest: module {
	init: fn(ctxt: ref Draw->Context, args: list of string);
};

stderr: ref Sys->FD;

callcols: con "schema=calling\n"+
	"\tcol=id\n\tcol=name\n\tcol=physical\n\tcol=agility\n"+
	"\tcol=willpower\n\tcol=charisma\n\tcol=intelligence\n"+
	"\tcol=ability\n\tcol=kit\n\tcol=text\n\n";
namecols: con "schema=name\n\tcol=id\n\tcol=name\n\n";

callrow(id, name, ability, kit: string): string
{
	return "id="+id+"\n\tname="+name+
		"\n\tphysical=1\n\tagility=1\n\twillpower=1\n"+
		"\tcharisma=1\n\tintelligence=1\n"+
		"\tability="+ability+"\n\tkit="+kit+"\n\ttext=\"\"\n";
}

init(nil: ref Draw->Context, nil: list of string)
{
	sys = load Sys Sys->PATH;
	stderr = sys->fildes(2);
	testing = load Testing Testing->PATH;
	if(testing == nil){
		sys->fprint(stderr, "data_test: cannot load %s: %r\n", Testing->PATH);
		raise "fail:load";
	}
	testing->init();
	data = load Data Data->PATH;
	if(data == nil){
		sys->fprint(stderr, "data_test: cannot load %s: %r\n", Data->PATH);
		raise "fail:load";
	}

	t := testing->newT("data");

	# Value parsers.
	t.asserteq(data->parseint("42", 0), 42, "parse integer");
	t.asserteq(data->parseint("-7", 0), -7, "parse negative");
	t.asserteq(data->parseint("", 9), 9, "parse empty default");
	t.asserteq(data->parseint("4x", 9), 9, "parse garbage default");

	(lo, hi, fx) := data->parserange("random:[5,9]");
	t.asserteq(lo, 5, "range min");
	t.asserteq(hi, 9, "range max");
	t.asserteq(fx, 0, "range not fixed");
	(lo, hi, fx) = data->parserange("12");
	t.asserteq(lo, 12, "fixed min");
	t.asserteq(hi, 12, "fixed max");
	t.asserteq(fx, 12, "fixed value");

	# Real shipped tables.
	(cat, err) := data->loaddir("/data");
	if(err != nil){
		t.assert(0, "load /data: "+err);
		finish(t);
		return;
	}
	t.assert(cat != nil, "catalog not nil");
	t.asserteq(len cat.abilities, 117, "a hundred and seventeen abilities");
	t.asserteq(len cat.effects, 16, "sixteen effects");
	t.asserteq(len cat.items, 133, "every item is read");
	t.asserteq(len cat.enemies, 23, "twenty-three enemies");
	t.asserteq(len cat.floors, 9, "nine floors");
	t.asserteq(len cat.encounters, 4, "four fixed encounters");
	t.asserteq(len cat.callings, 5, "five callings");
	t.assert(len cat.names >= 4, "at least four names");
	t.asserteq(len cat.materials, 12, "twelve materials");
	t.assert(data->findmaterial(cat, "stone") != nil, "find stone");
	t.assert(data->findmaterial(cat, "plank") != nil, "find plank");
	t.assert(data->findmaterial(cat, "metal") != nil, "find metal");
	fl0 := data->findfloor(cat, "upper-stair");
	t.assert(fl0 != nil, "find upper-stair");
	if(fl0 != nil){
		t.assertseq(fl0.material, "stone", "floor material");
		t.asserteq(fl0.lightrange, 6, "floor light range");
		t.assert(fl0.roomseed > 0, "floor room seed");
	}
	f1 := data->findfloor(cat, "cistern");
	f2 := data->findfloor(cat, "ash-vault");
	t.assert(f1 != nil && f2 != nil, "other floors");
	t.assert(data->floorbydepth(cat, 2) == f1, "floor by depth");
	# Below the ash vault lie the buried works, the last depth:
	# the old people's alloy, and the custodian at the bottom.
	f3 := data->floorbydepth(cat, 4);
	t.assert(f3 != nil && f3.id == "buried-works", "the buried works are the fourth depth");
	if(f3 != nil){
		t.assertseq(f3.material, "alloy", "the works are alloy");
		t.assertseq(f3.boss, "custodian", "the custodian keeps the works");
	}
	t.assert(data->floorbydepth(cat, 5) == nil, "no fifth depth");
	# The lower pens breed the Pale Brood and nothing else, and keep
	# the First Litter for their fixed fight.
	pens := data->findfloor(cat, "lower-pens");
	brood := 0;
	if(pens != nil){
		for(el := pens.encounters; el != nil; el = tl el){
			(eid, nil) := hd el;
			case eid {
			"pen-whelp" or "stitched-hound" or "vat-born" or "graft-mother" =>
				brood++;
			* =>
				brood = -100;
			}
		}
		fx := data->findencounter(cat, pens.fixedgroup);
		t.assert(brood == 4 && fx != nil && fx.id == "first-litter" &&
			data->findenemy(cat, "first-litter") != nil &&
			pens.material == "brood",
			"the Pale Brood are bred in the pens");
	}else
		t.assert(0, "the Pale Brood are bred in the pens");
	if(f1 != nil && f2 != nil){
		t.assertseq(f1.material, "plank", "cistern material");
		t.assertseq(f2.material, "metal", "ash vault material");
		t.assert(f1.lightcolor != f2.lightcolor,
			"floors use different light colours");
		t.assert(f1.roomseed != f2.roomseed, "floors use different seeds");
	}
	t.assert(data->check(cat) == nil, "shipped data validates");

	warden := data->findcalling(cat, "warden");
	t.assert(warden != nil, "find warden");
	if(warden != nil){
		t.asserteq(warden.stats.physical, 30, "warden physical");
		t.asserteq(warden.stats.agility, 16, "warden agility");
		t.assertseq(warden.ability, "cleave", "warden ability");
		t.assertseq(hd warden.kit, "iron-sword", "warden kit weapon");
	}
	way := data->findcalling(cat, "wayfarer");
	t.assert(way != nil, "find wayfarer");
	if(way != nil)
		t.assertseq(way.ability, "slipstep", "wayfarer ability");
	t.asserteq(data->callingcount(cat), 5, "calling count");
	t.asserteq(data->namecount(cat), len cat.names, "name count");
	t.assert(data->callingat(cat, 0) != nil, "calling at zero");
	t.assertseq(data->callingat(cat, 0).id, "warden", "calling order");
	t.assert(data->nameat(cat, 0) != "", "first name");
	t.assertseq(data->nameidat(cat, 0), "bram", "first name id");
	t.assertseq(data->nameidat(cat, 999), "", "name id out of range");
	bram := data->findname(cat, "bram");
	t.assert(bram != nil, "find name id");
	if(bram != nil)
		t.assertseq(bram.name, "Bram", "name id maps to text");
	t.asserteq(len cat.npcs, 8, "eight npcs");
	t.asserteq(len cat.rumors, 58, "rumor templates with codas");
	wardennpc := data->npcfor(cat, "upper-stair");
	t.assert(wardennpc != nil, "npc for upper stair");
	if(wardennpc != nil)
		t.assertseq(wardennpc.id, "stair-warden", "floor npc id");
	townnpc := data->npcfor(cat, "town");
	t.assert(townnpc != nil, "npc for town");
	if(townnpc != nil)
		t.assertseq(townnpc.id, "threshold-keeper", "town npc id");
	stranger := data->npcfor(cat, "no-such-floor");
	t.assert(stranger != nil, "any-floor npc");
	if(stranger != nil)
		t.assertseq(stranger.where, "any", "any-floor npc where");

	lance := data->findability(cat, "ember-lance");
	t.assert(lance != nil, "find ember lance");
	if(lance != nil){
		t.assertseq(lance.class, "magic", "lance class");
		t.asserteq(lance.cost, 6, "lance cost");
		t.asserteq(lance.power, 8, "lance power");
		t.assertseq(lance.effect, "sear", "lance effect");
		t.assert(lance.requires != nil, "lance requirement");
	}
	sear := data->findeffect(cat, "sear");
	t.assert(sear != nil, "find sear");
	if(sear != nil){
		t.asserteq(sear.kind, 1, "sear is dot");
		t.asserteq(sear.magnitude, 3, "sear magnitude");
		t.asserteq(sear.turns, 3, "sear turns");
	}
	salve := data->finditem(cat, "salve");
	t.assert(salve != nil, "find salve");
	if(salve != nil){
		t.assertseq(salve.use, "heal:18", "salve use");
		t.asserteq(salve.stackable, 1, "salve stackable");
	}
	rat := data->findenemy(cat, "grout-rat");
	t.assert(rat != nil, "find rat");
	if(rat != nil){
		t.asserteq(rat.hmin, 18, "rat health min");
		t.asserteq(rat.hmax, 24, "rat health max");
		t.asserteq(rat.hfixed, 0, "rat health random");
		t.asserteq(rat.gmin, 2, "rat gold min");
		t.asserteq(rat.gmax, 6, "rat gold max");
		t.assertseq(rat.ai, "skirmisher", "rat ai");
		t.assert(rat.abilities != nil, "rat has abilities");
	}
	boss := data->findenemy(cat, "ash-warden");
	t.assert(boss != nil, "find boss");
	if(boss != nil){
		t.asserteq(boss.boss, 1, "boss flag");
		t.asserteq(len boss.abilities, 3, "boss three abilities");
	}
	fl := data->findfloor(cat, "upper-stair");
	t.assert(fl != nil, "find upper stair");
	if(fl != nil){
		t.asserteq(fl.width, 11, "floor width");
		t.asserteq(fl.height, 7, "floor height");
		t.assertseq(fl.fixedgroup, "stair-ambush", "floor fixed group");
		t.assert(fl.chests != nil, "floor chest");
		t.assert(fl.encounters != nil, "floor encounters");
	}
	enc := data->findencounter(cat, "stair-ambush");
	t.assert(enc != nil, "find encounter");
	if(enc != nil){
		t.asserteq(len enc.enemies, 3, "encounter enemies");
		t.asserteq(enc.flee, 1, "encounter flee");
	}

	# A bad reference is refused by the loader.
	badabilities := "schema=ability\n\tcol=id\n\tcol=name\n\nid=hit\n\tname=Hit\n# end\n";
	badeffects := "schema=effect\n\tcol=id\n\tcol=name\n\n# end\n";
	baditems := "schema=item\n\tcol=id\n\tcol=name\n\n# end\n";
	badenemies := "schema=enemy\n\tcol=id\n\tcol=name\n\tcol=abilities\n\n"+
		"id=x\n\tname=X\n\tabilities=missing\n# end\n";
	badcat: ref Catalog;
	(badcat, err) = data->loadtext(badabilities, badeffects, baditems, badenemies);
	t.assert(badcat == nil && err != nil, "unknown enemy ability refused");
	if(err != nil)
		t.assertseq(err, "enemy x: unknown ability missing", "bad ability error");

	# Missing schema is refused.
	nilcat: ref Catalog;
	err2: string;
	(nilcat, err2) = data->loadtext("not a table", badeffects, baditems, badenemies);
	t.assert(nilcat == nil && err2 != nil, "missing schema refused");

	# A calling must name real abilities and kit items.
	goodenemies := "schema=enemy\n\tcol=id\n\tcol=name\n\n# end\n";
	goodabilities := "schema=ability\n\tcol=id\n\tcol=name\n\n"+
		"id=cleave\n\tname=Cleave\n# end\n";
	badcallings := callcols + callrow("x", "X", "missing", "") + "# end\n";
	badcat2: ref Catalog;
	(badcat2, err) = data->loadtextfull(goodabilities, badeffects, baditems,
		goodenemies, "", "", badcallings, "");
	t.assert(badcat2 == nil && err != nil, "unknown calling ability refused");
	badkit := callcols + callrow("x", "X", "cleave", "missing") + "# end\n";
	(badcat2, err) = data->loadtextfull(goodabilities, badeffects, baditems,
		goodenemies, "", "", badkit, "");
	t.assert(badcat2 == nil && err != nil, "unknown kit item refused");

	# Required columns and unique ids.
	goodcallings := callcols + callrow("a", "A", "cleave", "") + "\n" +
		callrow("b", "B", "cleave", "") + "# end\n";
	goodnames := namecols + "id=a\n\tname=A\n\nid=b\n\tname=B\n# end\n";
	(vc, ve) := data->loadtextfull(goodabilities, badeffects, baditems,
		goodenemies, "", "", goodcallings, goodnames);
	t.assert(vc != nil && ve == nil, "valid callings and names load");

	shortcall := "schema=calling\n\tcol=id\n\tcol=name\n\n"+
		"id=a\n\tname=A\n# end\n";
	(badcat2, err) = data->loadtextfull(goodabilities, badeffects, baditems,
		goodenemies, "", "", shortcall, "");
	t.assert(badcat2 == nil && err != nil, "missing calling column refused");
	if(err != nil)
		t.assertseq(err, "callings: missing column physical",
			"missing column error");

	dupccall := callcols + callrow("a", "A", "cleave", "") + "\n" +
		callrow("a", "B", "cleave", "") + "# end\n";
	(badcat2, err) = data->loadtextfull(goodabilities, badeffects, baditems,
		goodenemies, "", "", dupccall, goodnames);
	t.assert(badcat2 == nil && err != nil, "duplicate calling id refused");

	dupnames := namecols + "id=a\n\tname=A\n\nid=a\n\tname=B\n# end\n";
	(badcat2, err) = data->loadtextfull(goodabilities, badeffects, baditems,
		goodenemies, "", "", goodcallings, dupnames);
	t.assert(badcat2 == nil && err != nil, "duplicate name id refused");

	dupabils := "schema=ability\n\tcol=id\n\tcol=name\n\n"+
		"id=cleave\n\tname=A\n\nid=cleave\n\tname=B\n# end\n";
	(badcat2, err) = data->loadtextfull(dupabils, badeffects, baditems,
		goodenemies, "", "", goodcallings, goodnames);
	t.assert(badcat2 == nil && err != nil, "duplicate ability id refused");

	# Numeric and range checks.
	rangcall := callcols + "id=a\n\tname=A\n\tphysical=41\n"+
		"\tagility=1\n\twillpower=1\n\tcharisma=1\n"+
		"\tintelligence=1\n\tability=cleave\n\tkit=\n\ttext=\"\"\n# end\n";
	(badcat2, err) = data->loadtextfull(goodabilities, badeffects, baditems,
		goodenemies, "", "", rangcall, "");
	t.assert(badcat2 == nil && err != nil, "calling stat out of range refused");

	nonnumcall := callcols + "id=a\n\tname=A\n\tphysical=x\n"+
		"\tagility=1\n\twillpower=1\n\tcharisma=1\n"+
		"\tintelligence=1\n\tability=cleave\n\tkit=\n\ttext=\"\"\n# end\n";
	(badcat2, err) = data->loadtextfull(goodabilities, badeffects, baditems,
		goodenemies, "", "", nonnumcall, "");
	t.assert(badcat2 == nil && err != nil, "calling stat not numeric refused");

	badacc := "schema=ability\n\tcol=id\n\tcol=name\n\tcol=accuracy\n"+
		"\tcol=cost\n\nid=a\n\tname=A\n\taccuracy=101\n\tcost=0\n# end\n";
	(badcat2, err) = data->loadtextfull(badacc, badeffects, baditems,
		goodenemies, "", "", "", "");
	t.assert(badcat2 == nil && err != nil, "ability accuracy out of range refused");

	badcost := "schema=ability\n\tcol=id\n\tcol=name\n\tcol=accuracy\n"+
		"\tcol=cost\n\nid=a\n\tname=A\n\taccuracy=90\n\tcost=-1\n# end\n";
	(badcat2, err) = data->loadtextfull(badcost, badeffects, baditems,
		goodenemies, "", "", "", "");
	t.assert(badcat2 == nil && err != nil, "ability cost out of range refused");

	badstack := "schema=item\n\tcol=id\n\tcol=name\n\tcol=stackable\n\n"+
		"id=x\n\tname=X\n\tstackable=2\n# end\n";
	(badcat2, err) = data->loadtextfull(goodabilities, badeffects, badstack,
		goodenemies, "", "", "", "");
	t.assert(badcat2 == nil && err != nil, "item stackable out of range refused");

	badrand := "schema=item\n\tcol=id\n\tcol=name\n\tcol=stackable\n"+
		"\tcol=power\n\nid=x\n\tname=X\n\tstackable=1\n"+
		"\tpower=random:[1,3]\n# end\n";
	(badcat2, err) = data->loadtextfull(goodabilities, badeffects, badrand,
		goodenemies, "", "", "", "");
	t.assert(badcat2 == nil && err != nil, "stackable random field refused");

	badenemy := "schema=enemy\n\tcol=id\n\tcol=name\n\tcol=health\n\n"+
		"id=x\n\tname=X\n\thealth=random:[9,2]\n# end\n";
	(badcat2, err) = data->loadtextfull(goodabilities, badeffects, baditems,
		badenemy, "", "", "", "");
	t.assert(badcat2 == nil && err != nil, "enemy health range refused");

	# The town table: one map, one shop, one inn, one gate.
	townhead := "schema=town\n\tcol=id\n\tcol=name\n\tcol=map\n"+
		"\tcol=rate\n\tcol=calm\n\tcol=material\n\tcol=lightcolor\n"+
		"\tcol=lightpower\n\tcol=lightrange\n\tcol=ambient\n"+
		"\tcol=fog\n\tcol=roomseed\n\n";
	townbody := "\trate=5\n\tcalm=3\n\tmaterial=stone\n"+
		"\tlightcolor=FFD8A0FF\n\tlightpower=180\n"+
		"\tlightrange=5\n\tambient=90\n\tfog=30\n\troomseed=1\n";
	towntext := townhead + "id=inline\n\tname=Inline\n"+
		"\tmap=\"#######&#10;#E.S..#&#10;#.###.#&#10;#R...G#&#10;#######\"\n"+
		townbody + "# end\n";
	combocols := "schema=combo\n\tcol=id\n\tcol=name\n\tcol=first\n\tcol=second\n"+
		"\tcol=third\n\tcol=power\n\tcol=target\n\tcol=effect\n\n";
	badcombos := array[] of {
		("id=x\n\tname=X\n\tfirst=cleave\n\tsecond=nothing\n\tpower=50\n\ttarget=one\n", "unknown ability"),
		("id=x\n\tname=X\n\tfirst=cleave\n\tsecond=deep-cleave\n\tpower=50\n\ttarget=one\n", "not a first form"),
		("id=x\n\tname=X\n\tfirst=cleave\n\tsecond=mend\n\tpower=50\n\ttarget=self\n", "bad target"),
		("id=x\n\tname=X\n\tfirst=cleave\n\tsecond=mend\n\tpower=0\n\ttarget=one\n", "no power"),
		("id=x\n\tname=X\n\tfirst=cleave\n\tpower=50\n\ttarget=one\n", "wants two parts"),
		("id=x\n\tname=X\n\tfirst=cleave\n\tsecond=mend\n\tpower=5\n\ttarget=one\n\teffect=nope\n", "unknown effect"),
		("id=mend\n\tname=X\n\tfirst=cleave\n\tsecond=mend\n\tpower=5\n\ttarget=one\n", "is an ability too"),
	};
	ncombo := len cat.combos;
	t.assert(ncombo >= 13, "the combinations are read");
	for(bi := 0; bi < len badcombos; bi++){
		(btext, why) := badcombos[bi];
		(nil, cberr) := data->loadcombotext(cat, combocols + btext + "# end\n");
		found := 0;
		for(ci := 0; ci + len why <= len cberr; ci++)
			if(cberr[ci:ci + len why] == why)
				found = 1;
		t.assert(found, "a combination is refused: " + why);
	}
	t.asserteq(len cat.combos, ncombo, "a refused table changes nothing");

	(tc, terr) := data->loadtowntext(cat, towntext);
	t.assert(tc != nil && terr == nil, "town text loads");
	if(tc != nil && tc.town != nil){
		t.assertseq(tc.town.id, "inline", "town id parsed");
		t.asserteq(tc.town.width, 7, "town width parsed");
		t.asserteq(tc.town.height, 5, "town height parsed");
	}
	badtown := townhead + "id=bad\n\tname=Bad\n"+
		"\tmap=\"#######&#10;#E.S..#&#10;#.###.#&#10;#R....#&#10;#######\"\n"+
		townbody + "# end\n";
	(tc, terr) = data->loadtowntext(cat, badtown);
	t.assert(tc == nil && terr != nil, "town without gate refused");
	unreach := townhead + "id=cut\n\tname=Cut\n"+
		"\tmap=\"#######&#10;#E#S..#&#10;#.#####&#10;#R...G#&#10;#######\"\n"+
		townbody + "# end\n";
	(tc, terr) = data->loadtowntext(cat, unreach);
	t.assert(tc == nil && terr != nil, "unreachable town cell refused");

	finish(t);
}

finish(t: ref T)
{
	if(testing->done(t)){
		testing->summary(1, 0, 0);
		return;
	}
	testing->summary(1, 1, 0);
	raise "fail:data tests failed";
}
