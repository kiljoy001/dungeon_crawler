implement TrailTest;

include "sys.m";
	sys: Sys;

include "draw.m";

include "testing.m";
	testing: Testing;
	T: import testing;

include "trail.m";
	trail: Trail;

TrailTest: module {
	init: fn(ctxt: ref Draw->Context, args: list of string);
};

stderr: ref Sys->FD;

init(nil: ref Draw->Context, nil: list of string)
{
	sys = load Sys Sys->PATH;
	stderr = sys->fildes(2);
	testing = load Testing Testing->PATH;
	if(testing == nil){
		sys->fprint(stderr, "trail_test: cannot load %s: %r\n",
			Testing->PATH);
		raise "fail:load";
	}
	testing->init();
	trail = load Trail Trail->PATH;
	if(trail == nil){
		sys->fprint(stderr, "trail_test: cannot load %s: %r\n",
			Trail->PATH);
		raise "fail:load";
	}

	t := testing->newT("trail");
	# Outbound: a short, safe approach.
	(map, sx, sy, ex, ey) := trail->generate(7, 9, 5, 0);
	rows := splitrows(map);
	t.asserteq(len rows, 5, "short row count");
	for(i := 0; i < len rows; i++)
		t.asserteq(len rows[i], 9, "short row width "+string i);
	t.asserteq(int rows[sy][sx], 'E', "short entrance");
	t.asserteq(int rows[sy][1], 'H', "short town gate");
	t.asserteq(int rows[ey][ex], '>', "short vault stairs");
	t.assert(rows[ey][ex-1] == '#' && rows[ey][ex+1] == '#' && rows[ey+1][ex] == '.', "the vault's lift is come at from its front alone");
	t.asserteq(reaches(rows, sx, sy, ex, ey), 1, "short path connects");
	(map2, sx2, sy2, ex2, ey2) := trail->generate(7, 9, 5, 0);
	t.assertseq(map2, map, "short path is fixed");

	# Return: the forest maze.
	(ret, rsx, rsy, rex, rey) := trail->generate(7, 21, 15, 1);
	rrows := splitrows(ret);
	t.asserteq(len rrows, 15, "maze row count");
	for(i2 := 0; i2 < len rrows; i2++)
		t.asserteq(len rrows[i2], 21, "maze row width "+string i2);
	t.assert(int rrows[rey][rex] != '>', "return trail has no stairs");
	t.asserteq(int rrows[rsy][rsx], 'E', "return entrance");
	t.asserteq(reaches(rrows, rsx, rsy, rex, rey), 1,
		"return path connects");
	t.assert(deadends(rrows) > 4, "maze has dead ends");
	t.asserteq(int rrows[rsy-1][1], 'T', "maze chest");
	(ret2, rx2, ry2, rx3, ry3) := trail->generate(8, 21, 15, 1);
	t.assert(ret2 != ret, "different seed different maze");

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

reaches(rows: array of string, sx, sy, ex, ey: int): int
{
	h := len rows;
	w := len rows[0];
	vis := array[h*w] of int;
	q := array[h*w] of int;
	head := 0;
	tail := 0;
	q[tail++] = sy*w + sx;
	vis[sy*w + sx] = 1;
	while(head < tail){
		idx := q[head++];
		x := idx % w;
		y := idx / w;
		if(x == ex && y == ey)
			return 1;
		for(d := 0; d < 4; d++){
			nx := x;
			ny := y;
			case d {
			0 =>	ny--;
			1 =>	nx++;
			2 =>	ny++;
			3 =>	nx--;
			}
			if(nx < 0 || nx >= w || ny < 0 || ny >= h)
				continue;
			if(rows[ny][nx] == '#')
				continue;
			ni := ny*w + nx;
			if(vis[ni])
				continue;
			vis[ni] = 1;
			q[tail++] = ni;
		}
	}
	return 0;
}

deadends(rows: array of string): int
{
	n := 0;
	h := len rows;
	w := len rows[0];
	for(y := 1; y < h-1; y++)
		for(x := 1; x < w-1; x++){
			if(rows[y][x] == '#')
				continue;
			open := 0;
			if(rows[y-1][x] != '#') open++;
			if(rows[y+1][x] != '#') open++;
			if(rows[y][x-1] != '#') open++;
			if(rows[y][x+1] != '#') open++;
			if(open == 1)
				n++;
		}
	return n;
}

finish(t: ref T)
{
	if(testing->done(t)){
		testing->summary(1, 0, 0);
		return;
	}
	testing->summary(1, 1, 0);
	raise "fail:trail tests failed";
}
