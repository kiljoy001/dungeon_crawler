implement CreatureTest;

include "sys.m";
	sys: Sys;

include "draw.m";

include "testing.m";
	testing: Testing;
	T: import testing;

include "creature.m";
	creature: Creature;
	draw9: Draw9;

CreatureTest: module {
	init: fn(ctxt: ref Draw->Context, args: list of string);
};

stderr: ref Sys->FD;

init(nil: ref Draw->Context, nil: list of string)
{
	sys = load Sys Sys->PATH;
	stderr = sys->fildes(2);
	testing = load Testing Testing->PATH;
	if(testing == nil){
		sys->fprint(stderr, "creature_test: cannot load %s: %r\n",
			Testing->PATH);
		raise "fail:load";
	}
	testing->init();
	draw9 = load Draw9 Draw9->PATH;
	creature = load Creature Creature->PATH;
	if(creature == nil || draw9 == nil){
		sys->fprint(stderr, "creature_test: cannot load %s: %r\n",
			Creature->PATH);
		raise "fail:load";
	}

	t := testing->newT("creature");
	shapes := "beast flyer eel pilgrim sentinel warden";
	(nshape, tokens) := sys->tokenize(shapes, " ");
	for(sl := tokens; sl != nil; sl = tl sl){
		shape := hd sl;
		b := draw9->new(120, 120);
		creature->draw(b, 0, 0, 120, 120, shape, 7, 0);
		by := draw9->bytes(b);
		t.assert(len by > 0, shape+" draws");
		c0 := checksum(by);
		draw9->reset(b);
		creature->draw(b, 0, 0, 120, 120, shape, 7, 0);
		t.asserteq(checksum(draw9->bytes(b)), c0, shape+" deterministic");
		draw9->reset(b);
		creature->draw(b, 0, 0, 120, 120, shape, 7, 450);
		t.assert(checksum(draw9->bytes(b)) != c0,
			shape+" animates");
	}

	# Two shapes should not produce the same batch.
	a := draw9->new(80, 80);
	creature->draw(a, 0, 0, 80, 80, "beast", 3, 0);
	b := draw9->new(80, 80);
	creature->draw(b, 0, 0, 80, 80, "sentinel", 3, 0);
	t.assert(checksum(draw9->bytes(a)) != checksum(draw9->bytes(b)),
		"different silhouettes");

	# A tiny box is safe.
	b = draw9->new(10, 10);
	draw9->reset(b);
	creature->draw(b, 0, 0, 1, 1, "beast", 1, 0);
	t.assert(len draw9->bytes(b) == 0, "tiny box is inert");

	finish(t);
}

checksum(b: array of byte): int
{
	h := 0;
	for(i := 0; i < len b; i++)
		h = (h * 31 + int b[i]) & 16r7FFFFFFF;
	return h;
}

finish(t: ref T)
{
	if(testing->done(t)){
		testing->summary(1, 0, 0);
		return;
	}
	testing->summary(1, 1, 0);
	raise "fail:creature tests failed";
}
