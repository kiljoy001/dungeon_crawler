implement ContentTest;

include "sys.m";
	sys: Sys;

include "draw.m";

include "testing.m";
	testing: Testing;
	T: import testing;

include "data.m";
	data: Data;

ContentTest: module {
	init: fn(ctxt: ref Draw->Context, args: list of string);
};

stderr: ref Sys->FD;

init(nil: ref Draw->Context, nil: list of string)
{
	sys = load Sys Sys->PATH;
	stderr = sys->fildes(2);
	testing = load Testing Testing->PATH;
	data = load Data Data->PATH;
	if(testing == nil || data == nil){
		sys->fprint(stderr, "content_test: cannot load a module: %r\n");
		raise "fail:load";
	}
	testing->init();
	t := testing->newT("content");
	(cat, err) := data->loaddir("/data");
	if(err != nil){
		t.assert(0, "load /data: "+err);
		finish(t);
		return;
	}
	t.assert(data->check(cat) == nil, "catalog validates");

	# Content floor: the tables must be a playable set, not stubs.
	t.assert(len cat.abilities >= 8, "at least eight abilities");
	t.assert(len cat.enemies >= 6, "at least six enemies");
	t.assert(len cat.floors == 9, "nine floors (4 dungeon + 4 shop interiors + the lower pens)");
	t.assert(len cat.encounters >= 2, "at least two fixed encounters");

	# Ability classes, targets, costs and effects are coherent.
	for(al := cat.abilities; al != nil; al = tl al){
		a := hd al;
		t.assert(a.power >= 0 && a.scale >= 0 && a.cost >= 0, "ability numbers");
		t.assert(a.accuracy >= 1 && a.accuracy <= 100, "ability accuracy");
		t.assert(a.class == "physical" || a.class == "magic" || a.class == "psycho",
			"ability class "+a.id);
		if(a.class == "physical")
			t.asserteq(a.cost, 0, "physical cost "+a.id);
		if(a.class != "physical")
			t.assert(a.cost > 0, "pool ability cost "+a.id);
		t.assert(a.target == "one" || a.target == "row" || a.target == "all-enemies" ||
			a.target == "self" || a.target == "ally" ||
			a.target == "ally-down" ||
			a.target == "all-allies", "ability target "+a.id);
		if(a.effect != "")
			t.assert(data->findeffect(cat, a.effect) != nil,
				"ability effect "+a.id);
		for(rl := a.requires; rl != nil; rl = tl rl)
			t.assert(rules_statok(hd rl), "ability requirement "+a.id);
	}

	# Enemies have usable abilities, positive xp and a boss at the end.
	best := 0;
	for(el := cat.enemies; el != nil; el = tl el){
		e := hd el;
		t.assert(e.xp > 0, "enemy xp "+e.id);
		t.assert(e.abilities != nil, "enemy abilities "+e.id);
		t.assert(e.hmax > 0 || e.hfixed > 0, "enemy health "+e.id);
		if(e.boss)
			best = e.xp;
		for(bl := e.abilities; bl != nil; bl = tl bl)
			t.assert(data->findability(cat, hd bl) != nil,
				"enemy ability "+e.id);
	}
	boss := data->findenemy(cat, "ash-warden");
	t.assert(boss != nil && boss.boss == 1, "final boss exists");
	if(boss != nil)
		t.assert(boss.xp > 40, "boss xp stands out");

	# Floor progression and encounter groups.  Shop interiors
	# (depth 0) are calm rooms: no encounters by design.
	for(fl := cat.floors; fl != nil; fl = tl fl){
		f := hd fl;
		t.assert(f.width > 1 && f.height > 1, "floor "+f.id);
		if(f.depth > 0){
			t.assert(f.encounters != nil, "floor encounters "+f.id);
			for(tl2 := f.encounters; tl2 != nil; tl2 = tl tl2){
				(eid, weight) := hd tl2;
				t.assert(weight > 0 && data->findenemy(cat, eid) != nil,
					"floor encounter "+f.id);
			}
			if(f.fixedgroup != "")
				t.assert(data->findencounter(cat, f.fixedgroup) != nil,
					"floor fixed "+f.id);
		}
	}
	for(xl := cat.encounters; xl != nil; xl = tl xl){
		x := hd xl;
		n := 0;
		for(el := x.enemies; el != nil; el = tl el){
			t.assert(data->findenemy(cat, hd el) != nil, "group enemy "+x.id);
			n++;
		}
		t.assert(n >= 1 && n <= 4, "group size "+x.id);
	}

	finish(t);
}

rules_statok(r: (string, int)): int
{
	(s, n) := r;
	return (s == "physical" || s == "agility" || s == "willpower" ||
		s == "charisma" || s == "intelligence") && n >= 1 && n <= 99;
}

finish(t: ref T)
{
	if(testing->done(t)){
		testing->summary(1, 0, 0);
		return;
	}
	testing->summary(1, 1, 0);
	raise "fail:content tests failed";
}
