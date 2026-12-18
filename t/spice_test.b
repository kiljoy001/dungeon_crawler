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
