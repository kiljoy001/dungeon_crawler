implement SpiceTest;

include "sys.m";
	sys: Sys;

include "draw.m";

include "testing.m";
	testing: Testing;
	T: import testing;

include "data.m";
	data: Data;

	rngmod: Rng;

include "spice.m";
	sp: Spice;

SpiceTest: module {
	init: fn(ctxt: ref Draw->Context, args: list of string);
};

stderr: ref Sys->FD;
cat: ref Data->Catalog;

required := array[] of {
	"adjectives", "judgement", "nouns", "objectnouns",
	"personnouns", "placenouns", "charms", "actornouns",
	"dayparts", "townepithets", "colors", "colors.basic",
	"ordinal", "bodyparts", "bodyprefixes", "shapesflat",
	"shapessolid", "metals", "patterns", "townkinds",
	"professions", "professions.deeds", "gerunds",
	"proverbs", "phrases.sealing", "phrases.breaking",
	"phrases.founding", "phrases.dying", "phrases.dreaming",
	"phrases.warring", "phrases.trading", "gossip.leadins",
	"gossip.factions", "myth.days", "myth.places",
	"deepnames", "tombstones", "questhooks", "towngreetings",
};

elements := array[] of {
	"rust", "pale", "drowned", "ash", "hollow", "unlit",
};

slots := array[] of {
	"materials", "adjectives", "nouns", "practices", "endways",
};

init(nil: ref Draw->Context, nil: list of string)
{
	sys = load Sys Sys->PATH;
	stderr = sys->fildes(2);
	testing = load Testing Testing->PATH;
	data = load Data Data->PATH;
	rngmod = load Rng Rng->PATH;
	sp = load Spice Spice->PATH;
	if(testing == nil || data == nil || rngmod == nil || sp == nil){
		sys->fprint(stderr, "spice_test: cannot load a module: %r\n");
		raise "fail:load";
	}
	testing->init();
	t := testing->newT("spice");
	(cat, err) := data->loaddir("/data");
	if(err != nil){
		t.assert(0, "load /data: "+err);
		finish(t);
		return;
	}

	# The spice file loads and is not a token gesture:
	# hundreds of entries across every required category.
	t.assert(len cat.spice >= 240, "spice entries loaded");
	for(i := 0; i < len required; i++)
		t.assert(sp->count(cat, required[i]) >= 3,
			"category stocked: "+required[i]);
	for(i = 0; i < len elements; i++)
		for(j := 0; j < len slots; j++)
			t.assert(sp->count(cat,
				"elements."+elements[i]+"."+slots[j]) >= 3,
				"element slot stocked: "+elements[i]+
				"."+slots[j]);

	# Picks are real text from the named category, and the
	# same seed gives the same pick.
	a := sp->draw(cat, "proverbs", rngmod->new(big 7));
	b := sp->draw(cat, "proverbs", rngmod->new(big 7));
	t.assert(len a > 0, "draw returns text");
	t.assertseq(a, b, "draw deterministic for a seed");
	t.assert(sp->draw(cat, "no.such.category",
		rngmod->new(big 7)) == "", "unknown category is empty");

	# Hash picks (rumor assembly) are stable per key.
	h1 := sp->drawh(cat, "gossip.leadins", "the chest");
	h2 := sp->drawh(cat, "gossip.leadins", "the chest");
	t.assert(len h1 > 0, "hash draw returns text");
	t.assertseq(h1, h2, "hash draw stable");

	# Names are made, not listed: plenty of them, short enough
	# for the party's plates, and the same from the same RNG.
	seen: list of string;
	distinct := 0;
	r1 := rngmod->new(big 3);
	r2 := rngmod->new(big 3);
	for(k := 0; k < 400; k++){
		nm := sp->person(r1);
		t.assert(len nm >= 3 && len nm <= 7, "a made name fits: " + nm);
		t.assertseq(sp->person(r2), nm, "a made name is repeatable");
		t.assert(nm[0] >= 'A' && nm[0] <= 'Z', "a made name is capitalised");
		for(c := 1; c < len nm; c++)
			t.assert(nm[c] >= 'a' && nm[c] <= 'z', "a made name is one word");
		old := 0;
		for(sl := seen; sl != nil; sl = tl sl)
			if(hd sl == nm)
				old = 1;
		if(!old){
			distinct++;
			seen = nm :: seen;
		}
		t.assert(len sp->elf(r1) >= 5 && len sp->elf(r2) >= 5, "an elf's name");
	}
	t.assert(distinct >= 320, "few of 400 made names repeat");
	t.assertseq(sp->person(nil), "", "no name without an RNG");
	t.assertseq(sp->elf(nil), "", "no elf's name without an RNG");
	finish(t);
}

finish(t: ref T)
{
	if(testing->done(t)){
		sys->fprint(stderr, "=== PASS spice\n");
		return;
	}
	raise "fail:spice";
}
