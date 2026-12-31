implement ViewTest;

include "sys.m";
	sys: Sys;

include "draw.m";

include "testing.m";
	testing: Testing;
	T: import testing;

include "view.m";
	draw9: Draw9;
	explore: Explore;
	view: View;
	Ray: import view;
	Scene: import view;
	Prop: import view;
	NORTH, EAST, SOUTH, WEST: import explore;

ViewTest: module {
	init: fn(ctxt: ref Draw->Context, args: list of string);
};

stderr: ref Sys->FD;

init(nil: ref Draw->Context, nil: list of string)
{
	sys = load Sys Sys->PATH;
	stderr = sys->fildes(2);
	testing = load Testing Testing->PATH;
	if(testing == nil){
		sys->fprint(stderr, "view_test: cannot load %s: %r\n", Testing->PATH);
		raise "fail:load";
	}
	testing->init();
	explore = load Explore Explore->PATH;
	if(explore == nil){
		sys->fprint(stderr, "view_test: cannot load %s: %r\n", Explore->PATH);
		raise "fail:load";
	}
	view = load View View->PATH;
	if(view == nil){
		sys->fprint(stderr, "view_test: cannot load %s: %r\n", View->PATH);
		raise "fail:load";
	}
	draw9 = load Draw9 Draw9->PATH;
	if(draw9 == nil){
		sys->fprint(stderr, "view_test: cannot load %s: %r\n", Draw9->PATH);
		raise "fail:load";
	}

	t := testing->newT("view");
	fl := mkfloor("#######\n#E.T..#\n#.#.#.#\n#.#!#.#\n#.#B#.#\n#.....#\n#######", "boss");
	w := explore->newat(fl, 1, 1);
	t.assert(w != nil, "walk");
	if(w == nil){ finish(t); return; }

	s := view->scene(600, 400, 6);
	t.assert(s != nil, "scene");
	t.asserteq(s.cols, 200, "scene columns");
	t.asserteq(s.focal, 461, "scene focal");
	t.asserteq(s.horizon, 200, "scene horizon");

	# Cardinal rays from the entrance.
	r := view->cast(w, s.cols/2, s);
	t.assert(r != nil, "north ray");
	if(r != nil){
		t.asserteq(r.dist, 512, "north wall is half a cell away");
		t.asserteq(r.side, 1, "north wall is a y-face");
		t.asserteq(r.cell, '#', "north wall cell");
	}
	explore->turnright(w);
	r = view->cast(w, s.cols/2, s);
	t.asserteq(r.dist, 4608, "east wall distance");
	t.asserteq(r.side, 0, "east wall is an x-face");
	explore->turnright(w);
	r = view->cast(w, s.cols/2, s);
	t.asserteq(r.dist, 4608, "south wall distance");
	t.asserteq(r.side, 1, "south wall is a y-face");
	explore->turnright(w);
	r = view->cast(w, s.cols/2, s);
	t.asserteq(r.dist, 512, "west wall distance");
	t.asserteq(r.side, 0, "west wall is an x-face");
	explore->turnright(w);

	# An off-axis ray never reaches a wall closer than the centre ray
	# in a one-cell corridor.
	centre := view->cast(w, s.cols/2, s);
	left := view->cast(w, 0, s);
	right := view->cast(w, s.cols-1, s);
	t.assert(left != nil && right != nil, "edge rays");
	if(left != nil && right != nil && centre != nil){
		t.assert(left.dist >= centre.dist, "left edge is not closer");
		t.assert(right.dist >= centre.dist, "right edge is not closer");
	}

	# A side opening shortens one edge ray.  The party stands in a
	# room whose east side is open one cell before the north wall.
	sidefl := mkfloor("#######\n#E.#..#\n#..#..#\n#.....#\n#######", "");
	sidew := explore->newat(sidefl, 2, 2);
	sidew.facing = NORTH;
	sidecentre := view->cast(sidew, s.cols/2, s);
	sideright := view->cast(sidew, s.cols-1, s);
	t.assert(sidecentre != nil && sideright != nil, "side rays");
	if(sidecentre != nil && sideright != nil)
		t.assert(sideright.dist < sidecentre.dist,
			"right edge sees the near side wall");

	# The strips tile the viewport exactly once.
	prev := 0;
	inside := 1;
	for(col := 0; col < s.cols; col++){
		(x0, top, sw, sh) := view->strip(s, 1024, col);
		if(x0 != prev || sw <= 0)
			inside = 0;
		if(top < 0 || top + sh > s.vh)
			inside = 0;
		prev = x0 + sw;
	}
	t.asserteq(inside, 1, "strips tile the viewport");
	t.asserteq(prev, 600, "strips cover the full width");
	(nx, ntop, nw, nh) := view->strip(s, 512, 10);
	(fx, ftop, fw, fh) := view->strip(s, 6144, 10);
	t.asserteq(nx, fx, "same column x");
	t.assert(nh > fh, "near wall is taller than far wall");

	# Shading is monotonic and leaves a zero distance unchanged.
	base := int 16r808080FF;
	t.asserteq(view->shade(base, 0, 6), base, "zero distance keeps colour");
	near := view->shade(base, 1024, 6);
	far := view->shade(base, 6144, 6);
	t.assert(((near >> 24) & 16rFF) > ((far >> 24) & 16rFF),
		"distance darkens the wall");

	# Projection.
	w = explore->newat(fl, 1, 1);
	explore->turnright(w);
	(sx, sy, depth, scale) := view->project(s, w, 2, 1);
	t.asserteq(sx, 300, "ahead is centred");
	t.asserteq(depth, 1, "ahead depth");
	t.asserteq(scale, 4, "ahead scale is capped");
	t.asserteq(sy, 430, "floor anchor");
	(sx, sy, depth, scale) = view->project(s, w, 1, 2);
	t.asserteq(depth, 0, "right side is behind an east-facing camera");
	(sx, sy, depth, scale) = view->project(s, w, 2, 2);
	t.asserteq(depth, 1, "diagonal depth");
	t.asserteq(sx, 761, "diagonal to the right");
	(sx, sy, depth, scale) = view->project(s, w, 2, 0);
	t.assert(sx < 300, "diagonal to the left");
	explore->turnright(w);
	(sx, sy, depth, scale) = view->project(s, w, 1, 2);
	t.asserteq(sx, 300, "south-facing centre");
	t.asserteq(depth, 1, "south-facing depth");

	# Billboards: closed chest, open chest, boss, NPC, occlusion.
	w = explore->newat(fl, 2, 1);
	explore->turnright(w);
	bbs := view->props(s, w, "");
	t.assert(len bbs == 1, "one billboard ahead");
	if(bbs != nil){
		t.assertseq((hd bbs).kind, "chest", "closed chest prop");
		t.asserteq((hd bbs).depth, 1, "chest depth");
		t.asserteq((hd bbs).sx, 300, "chest centred");
	}
	w.state.opened = 10 :: nil;
	bbs = view->props(s, w, "");
	t.assert(len bbs == 1, "opened chest still drawn");
	if(bbs != nil)
		t.assertseq((hd bbs).kind, "chest-open", "open chest prop");

	w = explore->newat(fl, 3, 3);
	explore->turnright(w);
	explore->turnright(w);
	bbs = view->props(s, w, "");
	t.assert(len bbs == 1, "boss billboard");
	if(bbs != nil)
		t.assertseq((hd bbs).kind, "boss", "boss prop");
	w.state.bossdone = 1;
	bbs = view->props(s, w, "");
	t.asserteq(len bbs, 0, "beaten boss is gone");

	# The entrance NPC is a billboard when the party faces it.
	w = explore->newat(fl, 2, 1);
	explore->turnright(w);
	explore->turnright(w);
	explore->turnright(w);
	bbs = view->props(s, w, "stair-warden");
	found := 0;
	for(l := bbs; l != nil; l = tl l)
		if((hd l).kind == "npc")
			found = 1;
	t.asserteq(found, 1, "entrance NPC billboard");

	# A wall between the camera and the chest hides it.
	occl := mkfloor("#######\n#E#T..#\n#.....#\n#.....#\n#######", "");
	w = explore->new(occl);
	explore->turnright(w);
	bbs = view->props(s, w, "");
	t.asserteq(len bbs, 0, "wall occludes the billboard");

	# Drawing never crashes and always emits a batch.
	w = explore->newat(fl, 2, 1);
	explore->turnright(w);
	b := draw9->new(200, 150);
	view->draw(b, 0, 0, 200, 150, w, nil, 0);
	t.assert(len draw9->bytes(b) > 0, "view draws strips");
	c0 := checksum(draw9->bytes(b));
	draw9->reset(b);
	view->draw(b, 0, 0, 200, 150, w, nil, 500);
	c1 := checksum(draw9->bytes(b));
	t.assert(c0 != c1, "torch/dust animation changes the frame");
	draw9->reset(b);
	view->automap(b, 0, 0, 80, 80, w);
	t.assert(len draw9->bytes(b) > 0, "automap draws");
	# The party's mark is drawn last, from its point to its base, so the last
	# box is its base: behind it, and across the way it faces.
	marked := explore->newat(fl, 1, 1);
	way4 := array[] of {
		"the party's mark on the map points north", "the party's mark on the map points east",
		"the party's mark on the map points south", "the party's mark on the map points west"};
	for(way := 0; way < 4; way++){
		marked.facing = way;
		draw9->reset(b);
		if(way % 2)
			view->automapturn(b, 0, 0, 80, 80, marked);
		else
			view->automap(b, 0, 0, 80, 80, marked);
		(bx, by, bw, bh) := lastbox(draw9->bytes(b));
		wide := bw > 3 && bh == 1;
		if(way % 2)
			wide = bh > 3 && bw == 1;
		(tx, ty, nil, nil) := boxbefore(draw9->bytes(b), 8);
		behind := by > ty;
		case way {
		Explore->EAST =>	behind = bx < tx;
		Explore->SOUTH =>	behind = by < ty;
		Explore->WEST =>	behind = bx > tx;
		}
		t.assert(wide && behind, way4[way]);
	}
	b = draw9->new(1, 1);
	draw9->reset(b);
	view->draw(b, 0, 0, 1, 1, w, nil, 0);
	t.assert(len draw9->bytes(b) >= 0, "tiny view is safe");

	# The outdoor branch draws a road/sky scene.
	ofl := mkfloor("#######\n#.....#\n#.###.#\n#.....#\n#######", "");
	ofl.outdoor = 1;
	ow := explore->newat(ofl, 1, 1);
	b = draw9->new(320, 200);
	view->draw(b, 0, 0, 320, 200, ow, nil, 0);
	t.assert(len draw9->bytes(b) > 0, "outdoor draws");

	finish(t);
}

mkfloor(map, boss: string): ref Explore->Floor
{
	rows := 0;
	width := 0;
	for(i := 0; i <= len map; i++){
		if(i == len map || map[i] == '\n'){
			if(rows == 0)
				width = i;
			rows++;
		}
	}
	return ref Explore->Floor("test", "Test", 1, width, rows,
		0, 0, nil, "", nil, boss, map, "stone",
		int 16rFFB46AFF, 170, 5, 36, 64, 42, 0, nil);
}

# The box of the nth fill from the end of a batch, all of one colour.
boxbefore(b: array of byte, n: int): (int, int, int, int)
{
	two := draw9->new(9, 9);
	draw9->reset(two);
	draw9->rect(two, 0, 0, 1, 1, 255);
	one := len draw9->bytes(two);
	draw9->rect(two, 0, 0, 1, 1, 255);
	each := len draw9->bytes(two) - one;	# a fill, and setting its colour
	o := len b - n * each - 45 + 13;
	v := array[4] of int;
	for(i := 0; i < 4; i++)
		v[i] = int b[o+4*i] | int b[o+4*i+1] << 8 | int b[o+4*i+2] << 16 | int b[o+4*i+3] << 24;
	return (v[0], v[1], v[2] - v[0], v[3] - v[1]);
}

lastbox(b: array of byte): (int, int, int, int)
{
	return boxbefore(b, 0);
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
	raise "fail:view tests failed";
}
