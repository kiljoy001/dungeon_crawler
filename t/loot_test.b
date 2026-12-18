implement LootTest;

include "sys.m";
	sys: Sys;

include "draw.m";

include "testing.m";
	testing: Testing;
	T: import testing;

include "data.m";
	data: Data;
	rng: Rng;

include "loot.m";
	loot: Loot;

LootTest: module {
	init: fn(ctxt: ref Draw->Context, args: list of string);
};

stderr: ref Sys->FD;

init(nil: ref Draw->Context, nil: list of string)
{
	sys = load Sys Sys->PATH;
	stderr = sys->fildes(2);
	testing = load Testing Testing->PATH;
	if(testing == nil){
		sys->fprint(stderr, "loot_test: cannot load %s: %r\n",
			Testing->PATH);
		raise "fail:load";
	}
	testing->init();
	rng = load Rng Rng->PATH;
	data = load Data Data->PATH;
	loot = load Loot Loot->PATH;
	if(rng == nil || data == nil || loot == nil){
		sys->fprint(stderr, "loot_test: cannot load modules: %r\n");
		raise "fail:load";
	}
	t := testing->newT("loot");
	(cat, err) := data->loaddir("/data");
	if(err != nil){
		t.assert(0, "load /data: "+err);
		finish(t);
		return;
	}
	t.assert(cat.affixes != nil, "affixes loaded");
	t.assert(cat.rarities != nil, "rarities loaded");

	r := rng->new(big 77);
	li := loot->gen(cat, r, 1, "common");
	t.assert(li != nil, "common loot");
	if(li != nil){
		t.assertseq(li.rarity, "common", "common rarity");
		t.asserteq(li.generated, 1, "loot generated flag");
		t.asserteq(li.ilevel, 1, "loot level");
		t.assert(li.slot == "weapon" || li.slot == "armor" ||
			li.slot == "charm", "loot slot");
		t.assert(li.id != "", "loot id");
		t.assert(li.price > 0, "loot price");
	}
	r = rng->new(big 77);
	li2 := loot->gen(cat, r, 1, "common");
	t.assert(li2 != nil, "common loot repeat");
	if(li != nil && li2 != nil)
		t.assertseq(li.name, li2.name, "same seed same loot");

	r = rng->new(big 5);
	rare := loot->gen(cat, r, 2, "rare");
	t.assert(rare != nil, "forced rare");
	if(rare != nil)
		t.assertseq(rare.rarity, "rare", "forced rarity");
	r = rng->new(big 5);
	leg := loot->gen(cat, r, 3, "legendary");
	t.assert(leg != nil, "legendary");
	if(leg != nil){
		t.assertseq(leg.rarity, "legendary", "legendary rarity");
		t.assert(len leg.name > len "Iron sword", "affixed name");
	}

	# Generated weapons keep their family through generation.
	sawweapon := 0;
	for(seed := big 1; seed < big 60 && !sawweapon; seed++){
		gi := loot->gen(cat, rng->new(seed), 2, "");
		if(gi != nil && gi.slot == "weapon"){
			sawweapon = 1;
			t.assert(gi.wtype != "", "generated weapon keeps its type");
		}
	}
	t.assert(sawweapon, "generated a weapon while checking types");

	# A catalog without loot tables cannot generate.
	empty := ref Data->Catalog(nil, nil, nil, nil, nil, nil, nil,
		nil, nil, nil, nil, nil, nil, nil, nil);
	t.assert(loot->gen(empty, rng->new(big 1), 1, "") == nil,
		"empty catalog refused");

	finish(t);
}

finish(t: ref T)
{
	if(testing->done(t)){
		testing->summary(1, 0, 0);
		return;
	}
	testing->summary(1, 1, 0);
	raise "fail:loot tests failed";
}
