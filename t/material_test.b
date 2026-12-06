implement MaterialTest;

include "sys.m";
	sys: Sys;

include "draw.m";

include "testing.m";
	testing: Testing;
	T: import testing;

include "material.m";
	material: Material;
	M: import material;

MaterialTest: module {
	init: fn(ctxt: ref Draw->Context, args: list of string);
};

stderr: ref Sys->FD;

init(nil: ref Draw->Context, nil: list of string)
{
	sys = load Sys Sys->PATH;
	stderr = sys->fildes(2);
	testing = load Testing Testing->PATH;
	if(testing == nil){
		sys->fprint(stderr, "material_test: cannot load %s: %r\n",
			Testing->PATH);
		raise "fail:load";
	}
	testing->init();
	material = load Material Material->PATH;
	if(material == nil){
		sys->fprint(stderr, "material_test: cannot load %s: %r\n",
			Material->PATH);
		raise "fail:load";
	}

	t := testing->newT("material");
	text := readfile("/data/materials.tab");
	if(text == nil){
		t.assert(0, "read materials.tab");
		finish(t);
		return;
	}
	(ms, err) := material->parse(text);
	t.assert(ms != nil && err == nil, "parse shipped materials");
	if(err != nil)
		t.assert(0, err);
	stone := material->find(ms, "stone");
	plank := material->find(ms, "plank");
	metal := material->find(ms, "metal");
	water := material->find(ms, "water");
	lava := material->find(ms, "lava");
	plaster := material->find(ms, "plaster");
	cobble := material->find(ms, "cobble");
	t.assert(stone != nil && plank != nil && metal != nil &&
		water != nil && lava != nil && plaster != nil &&
		cobble != nil, "all shipped materials");
	if(stone == nil || plank == nil || metal == nil ||
		water == nil || lava == nil || plaster == nil ||
		cobble == nil){
		finish(t);
		return;
	}
	t.assertseq(stone.pattern, "brick", "stone pattern");
	t.assertseq(plank.pattern, "plank", "plank pattern");
	t.assertseq(metal.pattern, "rivet", "metal pattern");

	# Determinism.
	t.asserteq(material->height(stone, 300, 400, 7),
		material->height(stone, 300, 400, 7), "height deterministic");
	t.asserteq(material->height(stone, 300, 400, 7),
		material->height(stone, 300, 400, 7), "height repeat");
	t.assert(material->height(stone, 300, 400, 7) !=
		material->height(stone, 300, 400, 8), "seed changes height");

	# Brick mortar and faces.
	t.assert(material->height(stone, 0, 0, 1) < 96, "brick mortar");
	t.assert(material->height(stone, 42, 0, 1) < 96, "brick row joint");
	t.assert(material->height(stone, 42, 85, 1) > 96, "brick face");
	t.assert(material->height(stone, 42, 85, 1) < 256, "brick face range");

	# Plank seams and grain.
	t.assert(material->height(plank, 0, 300, 1) < 96, "plank seam");
	t.assert(material->height(plank, 102, 300, 1) > 96, "plank face");

	# Rivet centres and panel seams.
	t.assert(material->height(metal, 128, 128, 1) > 220, "rivet centre");
	t.assert(material->height(metal, 0, 128, 1) < 96, "panel seam");

	# Wave and lava stay in range and vary.
	h := material->height(water, 100, 200, 1);
	t.assert(h >= 0 && h <= 255, "wave range");
	t.assert(material->height(water, 100, 200, 1) !=
		material->height(water, 500, 200, 1), "wave varies along u");
	h = material->height(lava, 100, 200, 1);
	t.assert(h >= 0 && h <= 255, "lava range");

	# Derived normal: points out of the wall, length about S.
	(nx, ny, nz) := material->normal(stone, 42, 85, 1);
	nlen := isqrt(nx*nx + ny*ny + nz*nz);
	t.assert(nz > 0, "normal points out");
	t.assert(nlen > 900 && nlen < 1100, "normal length");

	br := (stone.base >> 24) & 16rFF;
	bg := (stone.base >> 16) & 16rFF;
	bb := (stone.base >> 8) & 16rFF;
	t.assert(br > bg && bg > bb, "stone is warm");
	col := material->color(stone, 42, 85, 1, 60);
	cr := (col >> 24) & 16rFF;
	cg := (col >> 16) & 16rFF;
	cb := (col >> 8) & 16rFF;
	t.assert(cr > cg && cg > cb, "shaded stone stays warm");
	t.assert(cr > 10, "shaded stone is not black");
	# Light response is monotonic for the same sample.
	low := material->color(stone, 42, 85, 1, 30);
	high := material->color(stone, 42, 85, 1, 220);
	t.assert(channel(low) < channel(high), "light raises the face");

	# Bad fixtures.
	bad := fixture("id=x\n\tname=X\n\tpattern=noise\n\tbase=000000FF\n"+
		"\tlight=FFFFFFFF\n\tdark=000000FF\n\tscale=4\n\twear=0\n"+
		"\trough=0\n\tspec=0\n\tseed=1\n");
	(m1, e1) := material->parse(bad);
	t.assert(e1 != nil, "bad pattern refused");
	bad = fixture("id=x\n\tname=X\n\tpattern=brick\n\tbase=0000FF\n"+
		"\tlight=FFFFFFFF\n\tdark=000000FF\n\tscale=4\n\twear=0\n"+
		"\trough=0\n\tspec=0\n\tseed=1\n");
	(m2, e2) := material->parse(bad);
	t.assert(e2 != nil, "bad colour refused");
	bad = fixture("id=x\n\tname=X\n\tpattern=brick\n\tbase=000000FF\n"+
		"\tlight=FFFFFFFF\n\tdark=000000FF\n\tscale=1\n\twear=0\n"+
		"\trough=0\n\tspec=0\n\tseed=1\n");
	(m3, e3) := material->parse(bad);
	t.assert(e3 != nil, "bad scale refused");
	dup := "id=x\n\tname=X\n\tpattern=brick\n\tbase=000000FF\n"+
		"\tlight=FFFFFFFF\n\tdark=000000FF\n\tscale=4\n\twear=0\n"+
		"\trough=0\n\tspec=0\n\tseed=1\n";
	bad = fixture(dup + dup);
	(m4, e4) := material->parse(bad);
	t.assert(e4 != nil, "duplicate refused");

	finish(t);
}

channel(c: int): int
{
	return ((c >> 24) & 16rFF) + ((c >> 16) & 16rFF) +
		((c >> 8) & 16rFF);
}

fixture(body: string): string
{
	return "schema=material\n\tcol=id\n\tcol=name\n\tcol=pattern\n"+
		"\tcol=base\n\tcol=light\n\tcol=dark\n\tcol=scale\n"+
		"\tcol=wear\n\tcol=rough\n\tcol=spec\n\tcol=seed\n\n"+body+
		"# end\n";
}

readfile(path: string): string
{
	fd := sys->open(path, Sys->OREAD);
	if(fd == nil)
		return nil;
	buf := array[262144] of byte;
	n := sys->read(fd, buf, len buf);
	if(n <= 0)
		return nil;
	return string buf[0:n];
}

isqrt(n: int): int
{
	if(n <= 0)
		return 0;
	x := n;
	y := (x + 1) / 2;
	while(y < x){
		x = y;
		y = (x + n / x) / 2;
	}
	return x;
}

finish(t: ref T)
{
	if(testing->done(t)){
		testing->summary(1, 0, 0);
		return;
	}
	testing->summary(1, 1, 0);
	raise "fail:material tests failed";
}
