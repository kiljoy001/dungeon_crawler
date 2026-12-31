implement RoomTest;

include "sys.m";
	sys: Sys;

include "draw.m";

include "testing.m";
	testing: Testing;
	T: import testing;

include "room.m";
	room: Room;
	Torch: import room;
	Beam: import room;
	Decor: import room;

RoomTest: module {
	init: fn(ctxt: ref Draw->Context, args: list of string);
};

stderr: ref Sys->FD;

init(nil: ref Draw->Context, nil: list of string)
{
	sys = load Sys Sys->PATH;
	stderr = sys->fildes(2);
	testing = load Testing Testing->PATH;
	if(testing == nil){
		sys->fprint(stderr, "room_test: cannot load %s: %r\n",
			Testing->PATH);
		raise "fail:load";
	}
	testing->init();
	room = load Room Room->PATH;
	if(room == nil){
		sys->fprint(stderr, "room_test: cannot load %s: %r\n",
			Room->PATH);
		raise "fail:load";
	}

	t := testing->newT("room");
	fl := ref Explore->Floor("test", "Test", 1, 7, 5, 0, 0,
		nil, "", nil, "", "#######\n#E....#\n#.###.#\n#.....#\n#######",
		"stone", int 16rFFB46AFF, 170, 5, 36, 64, 42, 0, nil);
	d := room->generate(fl, 42);
	t.assert(d != nil, "decor");
	if(d == nil){ finish(t); return; }
	t.assert(d.torches != nil, "at least one torch");
	t.assert(d.dustcount >= 10 && d.dustcount <= 23, "dust count");
	t.assert(d.dustseed >= 0, "dust seed");
	nt := 0;
	for(tt := d.torches; tt != nil; tt = tl tt)
		nt++;
	t.assert(nt >= 1 && nt <= 13, "torch count bounded");
	nb := 0;
	for(bl := d.beams; bl != nil; bl = tl bl)
		nb++;
	t.assert(nb >= 0 && nb <= 8, "beam count bounded");

	# Every torch sits on a wall and points at an open cell.
	rows := splitrows(fl.map);
	for(tt2 := d.torches; tt2 != nil; tt2 = tl tt2){
		torch := hd tt2;
		t.assert(cellat(rows, torch.x, torch.y) == '#' ||
			cellat(rows, torch.x, torch.y) == '~',
			"torch on a wall");
		nx := torch.x;
		ny := torch.y;
		case torch.face {
		0 => ny--;
		1 => nx++;
		2 => ny++;
		3 => nx--;
		}
		c := cellat(rows, nx, ny);
		t.assert(c != '#' && c != '~', "torch faces floor");
	}

	# Same seed, same decor; a different seed changes it.
	d2 := room->generate(fl, 42);
	t.asserteq(len d2.torches, len d.torches, "same torch count");
	t.asserteq(d2.dustseed, d.dustseed, "same dust seed");
	d3 := room->generate(fl, 43);
	t.assert(d3.dustseed != d.dustseed, "seed changes dust");
	same := 1;
	if(len d3.torches != len d.torches)
		same = 0;
	else {
		l1 := d.torches;
		l2 := d3.torches;
		for(; l1 != nil; l1 = tl l1){
			a := hd l1;
			b := hd l2;
			if(a.x != b.x || a.y != b.y || a.face != b.face)
				same = 0;
			l2 = tl l2;
		}
	}
	t.asserteq(same, 0, "seed changes torch placement");

	# Flicker is bounded, deterministic and time-varying.
	f0 := room->flicker(7, 0);
	f1 := room->flicker(7, 1000);
	t.assert(f0 >= 20 && f0 <= 95, "flicker low bound");
	t.assert(f1 >= 20 && f1 <= 95, "flicker high bound");
	t.asserteq(room->flicker(7, 1000), f1, "flicker deterministic");
	t.assert(f0 != f1, "flicker changes with time");

	# Dust stays inside the viewport and is deterministic.
	inside := 1;
	for(i := 0; i < 40; i++){
		(x, y, a) := room->dustpos(11, i, 333, 320, 200);
		if(x < 0 || x >= 320 || y < 0 || y >= 200 ||
			a < 0 || a > 255)
			inside = 0;
	}
	t.asserteq(inside, 1, "dust in bounds");
	(xa, ya, aa) := room->dustpos(11, 3, 333, 320, 200);
	(xb, yb, ab) := room->dustpos(11, 3, 333, 320, 200);
	t.asserteq(xa, xb, "dust x deterministic");
	t.asserteq(ya, yb, "dust y deterministic");
	t.asserteq(aa, ab, "dust alpha deterministic");

	finish(t);
}

splitrows(s: string): array of string
{
	out := array[0] of string;
	i := 0;
	for(;;){
		j := i;
		while(j < len s && s[j] != '\n')
			j++;
		n := array[len out + 1] of string;
		n[0:] = out;
		n[len out] = s[i:j];
		out = n;
		if(j >= len s)
			break;
		i = j + 1;
	}
	return out;
}

cellat(rows: array of string, x, y: int): int
{
	if(y < 0 || y >= len rows || x < 0 || x >= len rows[y])
		return '#';
	return int rows[y][x];
}

finish(t: ref T)
{
	if(testing->done(t)){
		testing->summary(1, 0, 0);
		return;
	}
	testing->summary(1, 1, 0);
	raise "fail:room tests failed";
}
