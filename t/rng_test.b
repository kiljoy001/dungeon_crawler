implement RngTest;

include "sys.m";
	sys: Sys;

include "draw.m";

include "testing.m";
	testing: Testing;
	T: import testing;

include "rng.m";
	rng: Rng;

RngTest: module {
	init: fn(ctxt: ref Draw->Context, args: list of string);
};

stderr: ref Sys->FD;

init(nil: ref Draw->Context, nil: list of string)
{
	sys = load Sys Sys->PATH;
	stderr = sys->fildes(2);
	testing = load Testing Testing->PATH;
	if(testing == nil){
		sys->fprint(stderr, "rng_test: cannot load %s: %r\n", Testing->PATH);
		raise "fail:load";
	}
	testing->init();
	rng = load Rng Rng->PATH;
	if(rng == nil){
		sys->fprint(stderr, "rng_test: cannot load %s: %r\n", Rng->PATH);
		raise "fail:load";
	}

	t := testing->newT("rng");

	# Pinned sequence for the 32-bit LCG.
	want0 := array[6] of int;
	want0[0] = 506952111;
	want0[1] = 598217881;
	want0[2] = 1759935348;
	want0[3] = 1434233242;
	want0[4] = 824799873;
	want0[5] = 1335321411;
	checkseq(t, big 0, want0, "seed 0");

	want1 := array[6] of int;
	want1[0] = 507784374;
	want1[1] = 793002733;
	want1[2] = 1082851519;
	want1[3] = 1513725282;
	want1[4] = 108541616;
	want1[5] = 793534623;
	checkseq(t, big 1, want1, "seed 1");

	want12345 := array[6] of int;
	want12345[0] = 43814434;
	want12345[1] = 35536233;
	want12345[2] = 1166418187;
	want12345[3] = 1363446078;
	want12345[4] = 1954273500;
	want12345[5] = 241509595;
	checkseq(t, big 12345, want12345, "seed 12345");

	wantmax := array[6] of int;
	wantmax[0] = 506119849;
	wantmax[1] = 403433028;
	wantmax[2] = 289535530;
	wantmax[3] = 1354741201;
	wantmax[4] = 1541058131;
	wantmax[5] = 1877108198;
	checkseq(t, big 4294967295, wantmax, "seed 4294967295");

	# Negative seed is normalised, not an error.
	checkseq(t, big -1, wantmax, "seed -1");

	# Bound checks over many draws.
	r := rng->new(big 424242);
	t.assert(r != nil, "new returns state");
	bad := 0;
	i := 0;
	for(i = 0; i < 10000; i++){
		v := rng->range(r, 7);
		if(v < 0 || v >= 7)
			bad++;
	}
	t.asserteq(bad, 0, "range(7) in bounds");

	t.asserteq(rng->range(r, 0), -1, "range(0) rejected");
	t.asserteq(rng->range(r, -3), -1, "range(negative) rejected");
	loops := 0;
	for(i = 0; i < 1000; i++){
		v := rng->roll(r, 5, 9);
		if(v < 5 || v > 9)
			loops++;
	}
	t.asserteq(loops, 0, "roll range in bounds");
	t.asserteq(rng->roll(r, 7, 7), 7, "roll(a,a)");
	t.asserteq(rng->roll(r, 9, 5), -1, "roll(hi<lo) rejected");

	# Save and restore resume the exact sequence.
	r = rng->new(big 99);
	for(i = 0; i < 3; i++)
		rng->nextu(r);
	saved := rng->save(r);
	after := array[8] of int;
	for(i = 0; i < len after; i++)
		after[i] = rng->nextu(r);
	r = rng->restore(saved);
	t.assert(r != nil, "restore returns state");
	for(i = 0; i < len after; i++)
		t.asserteq(rng->nextu(r), after[i], "restored draw "+string i);

	r = rng->restore("0");
	t.assert(r != nil, "restore zero");
	for(i = 0; i < len want0; i++)
		t.asserteq(rng->nextu(r), want0[i], "restored seed 0 draw "+string i);

	# A saved state is decimal text, not a platform-sized integer.
	r = rng->new(big 1);
	for(i = 0; i < 17; i++)
		rng->nextu(r);
	t.assert(len rng->save(r) > 0, "save is non-empty text");

	finish(t);
}

checkseq(t: ref T, seed: big, want: array of int, label: string)
{
	r := rng->new(seed);
	if(r == nil){
		t.assert(0, label+": new returned nil");
		return;
	}
	i := 0;
	for(i = 0; i < len want; i++)
		t.asserteq(rng->nextu(r), want[i], label+" draw "+string i);
}

finish(t: ref T)
{
	if(testing->done(t)){
		testing->summary(1, 0, 0);
		return;
	}
	testing->summary(1, 1, 0);
	raise "fail:rng tests failed";
}
