implement Folk;

include "sys.m";
	sys: Sys;
include "rng.m";
include "folk.m";

rngmod: Rng;

inits()
{
	if(sys == nil)
		sys = load Sys Sys->PATH;
	if(rngmod == nil)
		rngmod = load Rng Rng->PATH;
}

below(rng: ref Rng->State, n: int): int
{
	return int ((big rngmod->nextu(rng) * big n) >> 31);
}

apart(x, y, x2, y2: int): int
{
	dx := x - x2;
	dy := y - y2;
	if(dx < 0)
		dx = -dx;
	if(dy < 0)
		dy = -dy;
	return dx + dy;
}

cell(st: ref Street, x, y: int): int
{
	if(y < 0 || y >= st.h || x < 0 || x >= len st.rows[y])
		return '#';
	return st.rows[y][x];
}

# Whether they may walk there: the streets, and across a doorstep.
walked(st: ref Street, x, y: int): int
{
	case cell(st, x, y) {
	'.' or 'S' or 'W' or 'A' or 'R' or 'I' =>
		for(l := st.shut; l != nil; l = tl l)
			if((hd l).t0 == x && (hd l).t1 == y)
				return 0;
		return 1;
	}
	return 0;
}

# Whether they may stop there: in no doorway, and in nobody's way.
stood(st: ref Street, x, y: int): int
{
	return cell(st, x, y) == '.' && walked(st, x, y);
}

at(st: ref Street, x, y, but: int): int
{
	for(i := 0; i < len st.who; i++)
		if(i != but && st.who[i] != nil && st.who[i].x == x && st.who[i].y == y)
			return i;
	return -1;
}

DX := array[] of { 0, 1, 0, -1 };
DY := array[] of { -1, 0, 1, 0 };

way(x, y, x2, y2: int): int
{
	if(x2 > x)
		return 'e';
	if(x2 < x)
		return 'w';
	if(y2 < y)
		return 'n';
	if(y2 > y)
		return 's';
	return 'o';
}

# The steps from a cell to the nearest place to stand by a spot, nearest first.
route(st: ref Street, x, y, tx, ty: int): list of (int, int)
{
	from := array[st.w * st.h] of { * => -1 };
	queue := array[st.w * st.h] of int;
	n := 0;
	queue[n++] = y * st.w + x;
	from[y * st.w + x] = y * st.w + x;
	best := -1;
	bestd := 1000;
	for(i := 0; i < n; i++){
		cx := queue[i] % st.w;
		cy := queue[i] / st.w;
		d := apart(cx, cy, tx, ty);
		if(d < bestd && stood(st, cx, cy)){
			best = queue[i];
			bestd = d;
		}
		for(k := 0; k < 4; k++){
			nx := cx + DX[k];
			ny := cy + DY[k];
			if(!walked(st, nx, ny) || from[ny * st.w + nx] >= 0)
				continue;
			from[ny * st.w + nx] = queue[i];
			queue[n++] = ny * st.w + nx;
		}
	}
	out: list of (int, int);
	here := y * st.w + x;
	while(best >= 0 && best != here){
		out = (best % st.w, best / st.w) :: out;
		best = from[best];
	}
	return out;
}

# Another errand than the last.
errand(st: ref Street, w: ref Walker)
{
	n := 0;
	for(l := w.stops; l != nil; l = tl l)
		n++;
	w.balked = 0;
	w.path = nil;
	for(tries := 0; tries < 8 && n > 0; tries++){
		k := below(st.rng, n);
		l = w.stops;
		while(k-- > 0)
			l = tl l;
		if(hd l == w.bound)
			continue;
		for(s := st.spots; s != nil; s = tl s){
			(name, x, y) := hd s;
			if(name == hd l){
				w.bound = name;
				w.path = route(st, w.x, w.y, x, y);
				return;
			}
		}
	}
	w.stay = 4;
}

start(rows: array of string, spots: list of (string, int, int), shut: list of (int, int),
	looks: array of int, stops: array of list of string, seed: big, px, py: int): ref Street
{
	inits();
	if(len rows == 0)
		return nil;
	st := ref Street(rows, len rows[0], len rows, spots, shut, array[len looks] of ref Walker,
		rngmod->new(seed * big 40503 + big 9176), 0);
	for(i := 0; i < len looks; i++){
		x := y := 0;
		tries := 0;
		for(; tries < 400; tries++){
			x = below(st.rng, st.w);
			y = below(st.rng, st.h);
			if(stood(st, x, y) && at(st, x, y, -1) < 0 && apart(x, y, px, py) > 2)
				break;
		}
		if(tries == 400)
			continue;
		st.who[i] = ref Walker(looks[i], x, y, 'o', 's', below(st.rng, 4), 0, stops[i], "", nil);
	}
	return st;
}

within(l: list of (int, int), n: int): int
{
	for(; l != nil; l = tl l)
		if(--n < 0)
			return 0;
	return 1;
}

# What one who is lost does when they stop, one as often as another.
DOES: con "khhkci";

lost(rows: array of string, shut: list of (int, int), look: int, seed: big, px, py: int): ref Street
{
	inits();
	if(len rows == 0)
		return nil;
	w := 0;
	for(i := 0; i < len rows; i++)
		if(len rows[i] > w)
			w = len rows[i];
	st := ref Street(rows, w, len rows, nil, shut, array[1] of ref Walker,
		rngmod->new(seed * big 40503 + big 9176), 1);
	# How far each cell is from the party, on foot.
	far := array[st.w * st.h] of { * => -1 };
	queue := array[st.w * st.h] of int;
	n := 0;
	queue[n++] = py * st.w + px;
	far[py * st.w + px] = 0;
	at := -1;
	seen := 0;
	for(i = 0; i < n; i++){
		cx := queue[i] % st.w;
		cy := queue[i] / st.w;
		d := far[queue[i]];
		if(d >= NEAREST && d <= FURTHEST && stood(st, cx, cy) && below(st.rng, ++seen) == 0)
			at = queue[i];
		for(k := 0; k < 4; k++){
			nx := cx + DX[k];
			ny := cy + DY[k];
			if(!walked(st, nx, ny) || far[ny * st.w + nx] >= 0)
				continue;
			far[ny * st.w + nx] = d + 1;
			queue[n++] = ny * st.w + nx;
		}
	}
	if(at < 0)
		return nil;
	x := at % st.w;
	y := at / st.w;
	stops: list of string;
	room := 0;
	for(i = 0; i < n; i++){
		cx := queue[i] % st.w;
		cy := queue[i] / st.w;
		if(apart(cx, cy, x, y) <= 4 && stood(st, cx, cy) && (queue[i] == at || within(route(st, x, y, cx, cy), 7))){
			if(queue[i] != at)
				room++;
			name := string queue[i];
			st.spots = (name, cx, cy) :: st.spots;
			stops = name :: stops;
		}
	}
	if(room == 0)
		return nil;
	st.who[0] = ref Walker(look, x, y, 'k', "nesw"[below(st.rng, 4)], 2, 0, stops, "", nil);
	return st;
}

behind(w: ref Walker, px, py: int): int
{
	side := way(w.x, w.y, px, py);
	return side != 'o' && side != w.face;
}

meet(w: ref Walker, px, py, jump: int)
{
	w.face = way(w.x, w.y, px, py);
	w.path = nil;
	w.stay = 3;
	w.dir = 'o';
	if(jump)
		w.dir = 'j';
}

beat(st: ref Street, px, py: int): int
{
	if(st == nil)
		return 0;
	changed := 0;
	moved := array[len st.who] of { * => 0 };
	for(i := 0; i < len st.who; i++){
		w := st.who[i];
		if(w == nil || moved[i])
			continue;
		was := w.dir;
		if(!st.astray || w.stay == 0 && w.path != nil)
			w.dir = 'o';
		if(apart(w.x, w.y, px, py) <= 1)
			;	# they stop for whoever stops by them
		else if(w.stay > 0){
			if(st.astray && (w.dir == 'o' || w.dir == 'j' || going(w.dir)))
				w.dir = pause(st, w);
			w.stay--;
		}
		else if(w.path == nil)
			errand(st, w);
		else{
			(nx, ny) := hd w.path;
			o := at(st, nx, ny, i);
			if(nx == px && ny == py || o >= 0 && (moved[o] || !facing(st.who[o], w) ||
				apart(nx, ny, px, py) <= 1)){
				if(++w.balked > 2)
					errand(st, w);
			}else{
				if(o >= 0){
					# Two who meet in a lane pass each other.
					v := st.who[o];
					v.dir = v.face = way(v.x, v.y, w.x, w.y);
					(v.x, v.y) = (w.x, w.y);
					v.path = tl v.path;
					arrive(st, v);
					moved[o] = 1;
				}
				w.dir = w.face = way(w.x, w.y, nx, ny);
				(w.x, w.y) = (nx, ny);
				w.path = tl w.path;
				w.balked = 0;
				moved[i] = 1;
				arrive(st, w);
				changed = 1;
			}
		}
		if(w.dir != was)
			changed = 1;
	}
	return changed;
}

going(dir: int): int
{
	return dir == 'n' || dir == 'e' || dir == 's' || dir == 'w';
}

# What they stop for.  A wall is felt along only where there is one to feel.
pause(st: ref Street, w: ref Walker): int
{
	d := DOES[below(st.rng, len DOES)];
	if(d == 'h'){
		for(k := 0; k < 4; k++)
			if(cell(st, w.x + DX[k], w.y + DY[k]) == '#'){
				w.face = way(0, 0, DX[k], DY[k]);
				return d;
			}
		d = 'k';
	}
	return d;
}

arrive(st: ref Street, w: ref Walker)
{
	if(w.path == nil)
		w.stay = 3 + below(st.rng, 6);
}

# Whether v means to step where w is.
facing(v, w: ref Walker): int
{
	return v.stay == 0 && v.path != nil && (hd v.path).t0 == w.x && (hd v.path).t1 == w.y;
}

near(st: ref Street, px, py, fx, fy: int): int
{
	best := -1;
	if(st != nil)
		for(i := 0; i < len st.who; i++){
			w := st.who[i];
			if(w == nil || apart(w.x, w.y, px, py) > 1)
				continue;
			if(best < 0 || w.x == px + fx && w.y == py + fy)
				best = i;
		}
	return best;
}

giveway(st: ref Street, px, py, ox, oy: int): int
{
	if(st == nil || px == ox && py == oy)
		return -1;
	i := at(st, px, py, -1);
	if(i < 0)
		return -1;
	w := st.who[i];
	# One who cannot stand where the party was goes to any free cell by it.
	(nx, ny) := (ox, oy);
	if(apart(px, py, ox, oy) != 1 || !walked(st, ox, oy) || at(st, ox, oy, i) >= 0){
		nx = -1;
		for(k := 0; k < 4 && nx < 0; k++)
			if(walked(st, px + DX[k], py + DY[k]) && at(st, px + DX[k], py + DY[k], i) < 0)
				(nx, ny) = (px + DX[k], py + DY[k]);
		if(nx < 0)
			return i;
	}
	w.dir = w.face = way(px, py, nx, ny);
	(w.x, w.y) = (nx, ny);
	# Where they were going they go to from here.
	w.path = nil;
	for(s := st.spots; s != nil; s = tl s)
		if((hd s).t0 == w.bound)
			w.path = route(st, w.x, w.y, (hd s).t1, (hd s).t2);
	return i;
}

lines(st: ref Street): string
{
	out := "";
	if(st != nil)
		for(i := 0; i < len st.who; i++){
			w := st.who[i];
			if(w != nil)
				out += sys->sprint("place walk:%d:%d:%c %d %d %d %d\n", i, w.look, w.dir, w.x, w.y, w.x, w.y);
		}
	return out;
}

# Whether the party can go there, through a door or over whatever is on the
# floor: all but what is walled, and the way out of the floor.
passed(st: ref Street, x, y: int): int
{
	case cell(st, x, y) {
	'#' or ' ' or '~' or 'D' or 'O' or 'o' or '=' or '<' or '>' or 'X' or 'Y' or 'B' =>
		return 0;
	}
	return 1;
}

# How far each cell is from the party on foot, -1 for out of reach.
paces(st: ref Street, px, py: int): array of int
{
	far := array[st.w * st.h] of { * => -1 };
	queue := array[st.w * st.h] of int;
	n := 0;
	queue[n++] = py * st.w + px;
	far[py * st.w + px] = 0;
	for(i := 0; i < n; i++)
		for(k := 0; k < 4; k++){
			nx := queue[i] % st.w + DX[k];
			ny := queue[i] / st.w + DY[k];
			if(!passed(st, nx, ny) || far[ny * st.w + nx] >= 0)
				continue;
			far[ny * st.w + nx] = far[queue[i]] + 1;
			queue[n++] = ny * st.w + nx;
		}
	return far;
}

floorof(rows: array of string, shut: list of (int, int), seed: big): ref Street
{
	w := 0;
	for(i := 0; i < len rows; i++)
		if(len rows[i] > w)
			w = len rows[i];
	return ref Street(rows, w, len rows, nil, shut, nil, rngmod->new(seed * big 40503 + big 9176), 1);
}

# How far off a stretch of wall is seen from, straight before it.
VIEW: con 3;

# A stretch of wall to stand on, from so many steps of the party to so many:
# one that goes on past it, for it to go along, and, if there are any such,
# that is seen from some way off.
stand(st: ref Street, h: ref Haunt, px, py, least, most: int): int
{
	far := paces(st, px, py);
	seen := plain := 0;
	(wasx, wasy) := (h.x, h.y);
	for(y := 0; y < st.h; y++)
		for(x := 0; x < st.w; x++){
			d := far[y * st.w + x];
			if(d < least || d > most || !stood(st, x, y) || x == wasx && y == wasy)
				continue;
			for(k := 0; k < 4; k++){
				(wx, wy) := (x - DX[k], y - DY[k]);
				(ax, ay) := (1, 0);
				if(k == 1 || k == 3)
					(ax, ay) = (0, 1);
				if(cell(st, wx, wy) != '#' || cell(st, wx + ax, wy + ay) != '#' ||
					cell(st, x + ax, y + ay) != '.')
					continue;
				open := 1;
				while(open < VIEW && walked(st, x + DX[k] * open, y + DY[k] * open))
					open++;
				if(open == VIEW && below(st.rng, ++seen) == 0 ||
					open < VIEW && seen == 0 && below(st.rng, ++plain) == 0)
					(h.x, h.y, h.dir) = (x, y, k);
			}
		}
	h.near = 0;
	return seen + plain > 0;
}

haunt(rows: array of string, shut: list of (int, int), seed: big, px, py: int): ref Haunt
{
	inits();
	if(len rows == 0)
		return nil;
	h := ref Haunt(-1, -1, 0, 0, 0);
	if(!stand(floorof(rows, shut, seed), h, px, py, 8, 24))
		return nil;
	return h;
}

# Whether a party at px, py looks towards the wall the thing is on.
sees(h: ref Haunt, px, py, facing: int): int
{
	(x, y) := (h.x - DX[h.dir] - px, h.y - DY[h.dir] - py);
	ahead := x * DX[facing] + y * DY[facing];
	aside := x * DY[facing] + y * DX[facing];
	if(aside < 0)
		aside = -aside;
	return ahead > 0 && aside <= ahead;
}

stalk(h: ref Haunt, rows: array of string, shut: list of (int, int), seed: big, px, py, facing: int): int
{
	inits();
	if(h == nil || len rows == 0)
		return STAYED;
	st := floorof(rows, shut, seed + big (h.slips * 131 + py * 997 + px));
	if(h.y < 0 || h.y >= st.h || h.x < 0 || h.x >= st.w)
		return STAYED;
	d := paces(st, px, py)[h.y * st.w + h.x];
	out := (px - h.x) * DX[h.dir] + (py - h.y) * DY[h.dir];
	if(h.slips >= SLIPS && d == out && out <= 2)
		return COMES;
	if(h.slips < SLIPS && (h.near > 0 || d >= 0 && d <= SEEN && sees(h, px, py, facing)))
		h.near++;
	# It has had its steps to go in, or been left behind.
	if(h.near > SEEN){
		if(!stand(st, h, px, py, 6, 11))
			return STAYED;
		h.slips++;
		return WENT;
	}
	if((d < 0 || d > 16) && stand(st, h, px, py, 6, 11))
		return WENT;
	return STAYED;
}

shade(h: ref Haunt): string
{
	if(h == nil)
		return "";
	(x, y) := (h.x - DX[h.dir], h.y - DY[h.dir]);
	return sys->sprint("place shade:%d:%d %d %d %d %d\n", h.dir, h.slips >= SLIPS, x, y, x, y);
}
