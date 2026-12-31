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
		t.assert(li.slot != "", "loot slot");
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

	# A censer comes with a smoke of its own.
	pot := data->finditem(cat, "clay-censer");
	mixes: list of string;
	r = rng->new(big 9);
	smokeless := 0;
	for(ci := 0; ci < 400; ci++){
		c := ref *pot;
		loot->smoke(c, r);
		smokeless += c.smoke == "";
		if(c.smoke == "")
			t.assert(c.text[0:len "Its smoke is only smoke."] == "Its smoke is only smoke.", "one with nothing in it says so");
		else
			t.assert(c.text != pot.text, "a censer says what its smoke does");
		seen := 0;
		for(ml := mixes; ml != nil; ml = tl ml)
			seen += hd ml == c.smoke;
		if(!seen)
			mixes = c.smoke :: mixes;
	}
	t.asserteq(len mixes, 8, "every mix of the three is found, and none of them");
	t.assert(smokeless > 30 && smokeless < 75, "about one in eight has nothing in it");
	blade := ref *data->finditem(cat, "iron-sword");
	loot->smoke(blade, r);
	t.assert(blade.smoke == "" && blade.text == data->finditem(cat, "iron-sword").text, "nothing else has smoke");
	fromgen := 0;
	for(seed = big 1; seed < big 3000; seed++){
		gi := loot->gen(cat, rng->new(seed), 1, "");
		if(gi != nil && gi.wtype == "censer" && gi.smoke != "")
			fromgen++;
	}
	t.assert(fromgen > 0, "a censer found has its smoke");

	# Every slot has gear at every tier, and is found as loot.
	slots := array[] of {"weapon", "armor", "helm", "gloves", "boots",
		"charm", "ring", "amulet"};
	for(si := 0; si < len slots; si++){
		for(tier := 1; tier <= 3; tier++){
			kinds := 0;
			for(il := cat.items; il != nil; il = tl il)
				if((hd il).slot == slots[si] && (hd il).tier == tier)
					kinds++;
			t.assert(kinds >= 3, "a slot has three types at every quality");
		}
		found := 0;
		for(seed = big 1; seed < big 300 && !found; seed++){
			gi := loot->gen(cat, rng->new(seed), 1, "");
			found = gi != nil && gi.slot == slots[si];
		}
		t.assert(found, "a slot is found as loot");
	}

	# Plain gear anyone can wear; finer gear asks for one trained stat,
	# the best for more of it, and none for more than a hero can reach.
	open := 1;
	gated := 1;
	for(gl := cat.items; gl != nil; gl = tl gl){
		it := hd gl;
		if(it.slot == "")
			continue;
		if(it.tier <= 1 && it.requires != nil)
			open = 0;
		if(it.tier >= 2){
			if(it.requires == nil || tl it.requires != nil)
				gated = 0;
			else{
				(nil, need) := hd it.requires;
				if(need < 32 || need > 60 || (it.tier == 3 && need < 48))
					gated = 0;
			}
		}
	}
	t.assert(open, "anyone can wear plain gear");
	t.assert(gated, "each finer base asks for one trained stat");
	kept := 0;
	for(seed = big 1; seed < big 200 && !kept; seed++){
		gi := loot->gen(cat, rng->new(seed), 3, "");
		if(gi != nil && gi.requires != nil)
			kept = 1;
	}
	t.assert(kept, "made loot asks what its base asks");

	# Types of one quality are worth the same, and a better quality more.
	for(si = 0; si < len slots; si++){
		if(slots[si] == "weapon")
			continue;
		prev := 0;
		for(tier := 1; tier <= 3; tier++){
			lo := 99;
			hi := 0;
			for(il := cat.items; il != nil; il = tl il){
				it := hd il;
				if(it.slot != slots[si] || it.tier != tier)
					continue;
				w := it.defense + it.physical + it.agility +
					it.willpower + it.charisma + it.intelligence;
				if(w < lo)
					lo = w;
				if(w > hi)
					hi = w;
			}
			t.asserteq(lo, hi, "types of one quality are worth the same");
			t.assert(lo > prev, "a better base is worth more");
			prev = hi;
		}
	}

	# A catalog without loot tables cannot generate.
	empty := ref Data->Catalog(nil, nil, nil, nil, nil, nil, nil, nil,
		nil, nil, nil, nil, nil, nil, nil, nil, nil, nil);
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
