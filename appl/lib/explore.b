implement Explore;

include "explore.m";

splitrows(s: string): array of string
{
	out := array[0] of string;
	i := 0;
	for(;;){
		j := i;
		while(j < len s && s[j] != '\n')
			j++;
		out = appendrow(out, s[i:j]);
		if(j >= len s)
			break;
		i = j + 1;
	}
	return out;
}

appendrow(a: array of string, s: string): array of string
{
	n := array[len a + 1] of string;
	n[0:] = a;
	n[len a] = s;
	return n;
}

spaces(n: int): string
{
	s := "";
	for(i := 0; i < n; i++)
		s += " ";
	return s;
}

setcell(row: string, x: int, c: int): string
{
	if(x < 0 || x >= len row)
		return row;
	# The cell itself, not its number: string of an int is decimal.
	r := row;
	r[x] = c;
	return r;
}

findentrance(rows: array of string): (int, int)
{
	for(y := 0; y < len rows; y++)
		for(x := 0; x < len rows[y]; x++)
			if(rows[y][x] == 'E')
				return (x, y);
	return (-1, -1);
}

# In a maze's dark stretch (',') the party cannot see to map.
indark(w: ref Walk): int
{
	return w != nil && w.y >= 0 && w.y < len w.rows && w.x >= 0 &&
		w.x < len w.rows[w.y] && w.rows[w.y][w.x] == ',';
}

# The facing a one-way door ('1' to '4') lets through, or -1.
oneway(c: int): int
{
	if(c >= '1' && c <= '4')
		return NORTH + c - '1';
	return -1;
}

reveal(w: ref Walk)
{
	if(indark(w))
		return;
	here := level(w.f, w.x, w.y);
	far := 3;
	if(raised(w.rows, w.x, w.y) || overlooks(w.rows, w.x, w.y))
		far = 6;	# the whole hall is laid out below
	for(dy := -far; dy <= far; dy++)
		for(dx := -far; dx <= far; dx++){
			if(dx*dx + dy*dy > far*far)
				continue;
			x := w.x + dx;
			y := w.y + dy;
			if(x < 0 || y < 0 || y >= len w.rows || x >= len w.rows[y] || level(w.f, x, y) != here)
				continue;
			# over the rail, the hall below
			for(k := here - 1; k > 0 && w.rows[y][x] == 'o'; k--){
				(gx, gy) := ground(w.f, x, y);
				(x, y) = onlevel(w.f, k, gx, gy);
				if(x < 0)
					break;
			}
			if(x < 0)
				continue;
			if(level(w.f, x, y) != here)
				w.state.seen[w.y + dy] = setcell(w.state.seen[w.y + dy], w.x + dx, 'o');
			ch := int w.rows[y][x];
			idx := y * w.f.width + x;
			# Secret doors ('D') look like walls and traps ('^') look like floor until discovered
			if(ch == 'D' && !opened(w, idx))
				ch = '#';
			else if((ch == '^' || ch == 'Z') && !opened(w, idx))
				ch = '.';
			# nor can it see into one
			else if(ch == ',')
				continue;
			w.state.seen[y] = setcell(w.state.seen[y], x, ch);
		}
}

walkable(rows: array of string, x, y: int): int
{
	if(y < 0 || y >= len rows || x < 0 || x >= len rows[y])
		return 0;
	c := int rows[y][x];
	return c != '#' && c != '~' && c != 'D' && c != 'O' && c != '<' && c != 'o' && oneway(c) < 0;
}

new(f: ref Floor): ref Walk
{
	if(f == nil)
		return nil;
	rows := splitrows(f.map);
	(x, y) := findentrance(rows);
	if(x < 0)
		return nil;
	w := newat(f, x, y);
	if(w == nil)
		return nil;
	faceopen(w);
	return w;
}

faceopen(w: ref Walk): int
{
	if(w == nil)
		return NORTH;
	for(d := 0; d < 4; d++){
		facing := d;
		# Preference order is east, south, west, north.
		case d {
		0 =>	facing = EAST;
		1 =>	facing = SOUTH;
		2 =>	facing = WEST;
		3 =>	facing = NORTH;
		}
		(dx, dy) := deltas(facing);
		if(walkable(w.rows, w.x + dx, w.y + dy)){
			w.facing = facing;
			return facing;
		}
	}
	return w.facing;
}

newat(f: ref Floor, x, y: int): ref Walk
{
	if(f == nil)
		return nil;
	rows := splitrows(f.map);
	if(y < 0 || y >= len rows || x < 0 || x >= len rows[y])
		return nil;
	seen := array[len rows] of string;
	for(i := 0; i < len rows; i++)
		seen[i] = spaces(len rows[i]);
	st := ref FloorState(f.id, seen, nil, nil, 0);
	w := ref Walk(f, rows, x, y, NORTH, st, 0, 0);
	reveal(w);
	return w;
}

# A great hall is two storeys high, with a railed gallery ('r') along its back
# wall. Over the rail there is only the drop, and between the ladder's two
# ends, the one right below the other, only the ladder.  Nor does anyone walk
# out over the rail of a hall on a level below.
ledge(a, b, dy: int): int
{
	return b == 'o' || dy != 0 && ((a == 'r') != (b == 'r') || (a == 'U' && b == 'U'));
}

overlooks(rows: array of string, x, y: int): int
{
	for(d := 0; d < 4; d++){
		(dx, dy) := deltas(d);
		(i, j) := (x + dx, y + dy);
		if(j >= 0 && j < len rows && i >= 0 && i < len rows[j] && rows[j][i] == 'o')
			return 1;
	}
	return 0;
}

level(f: ref Floor, x, y: int): int
{
	if(f != nil)
		for(i := 0; i < len f.levels; i++){
			l := f.levels[i];
			if(x >= l.x && x < l.x + l.w && y >= l.y && y < l.y + l.h)
				return i + 1;
		}
	return 1;
}

ground(f: ref Floor, x, y: int): (int, int)
{
	if(f == nil || len f.levels == 0)
		return (x, y);
	l := f.levels[level(f, x, y) - 1];
	return (x - l.x + l.gx, y - l.y + l.gy);
}

onlevel(f: ref Floor, level, gx, gy: int): (int, int)
{
	if(f == nil || level < 1 || level > len f.levels)
		return (-1, -1);
	l := f.levels[level - 1];
	x := gx - l.gx;
	y := gy - l.gy;
	if(x < 0 || y < 0 || x >= l.w || y >= l.h)
		return (-1, -1);
	return (l.x + x, l.y + y);
}

ladder(f: ref Floor, x, y: int): (int, int)
{
	if(f == nil || len f.levels == 0)
		return (-1, -1);
	at := y * (f.width + 1) + x;	# the map is its rows, a newline to each
	if(x < 0 || x >= f.width || at < 0 || at >= len f.map)
		return (-1, -1);
	up := 1;
	if(f.map[at] == ')')
		up = -1;
	else if(f.map[at] != '(')
		return (-1, -1);
	(gx, gy) := ground(f, x, y);
	return onlevel(f, level(f, x, y) + up, gx, gy);
}

# Off a great hall's ladder the party looks along the gallery, or out into the
# hall; off any other, the way it was looking.
offladder(w: ref Walk)
{
	if(raised(w.rows, w.x, w.y)){
		w.facing = WEST;
		if(w.rows[w.y][w.x+1] == 'r')
			w.facing = EAST;
	}else if(raised(w.rows, w.x, w.y - 1) && w.rows[w.y-1][w.x] == 'U')
		w.facing = SOUTH;
}

# The gallery is all of the row between its end walls, chest and ladder too.
raised(rows: array of string, x, y: int): int
{
	if(y < 0 || y >= len rows || x < 0 || x >= len rows[y])
		return 0;
	row := rows[y];
	for(i := x; i >= 0 && row[i] != '#'; i--)
		if(row[i] == 'r')
			return 1;
	for(i = x; i < len row && row[i] != '#'; i++)
		if(row[i] == 'r')
			return 1;
	return 0;
}

deltas(facing: int): (int, int)
{
	case facing {
	NORTH =>	return (0, -1);
	EAST =>	return (1, 0);
	SOUTH =>	return (0, 1);
	WEST =>	return (-1, 0);
	}
	return (0, 0);
}

turn(w: ref Walk, d: int): int
{
	if(w == nil)
		return NORTH;
	w.facing = ((w.facing + d) % 4 + 4) % 4;
	return w.facing;
}

turnleft(w: ref Walk): int
{
	return turn(w, -1);
}

turnright(w: ref Walk): int
{
	return turn(w, 1);
}

forward(w: ref Walk, roll: int): ref Step
{
	if(w == nil)
		return step(BLOCKED, -1, 1, "", "");
	(dx, dy) := deltas(w.facing);
	return move(w, dx, dy, roll);
}

back(w: ref Walk, roll: int): ref Step
{
	if(w == nil)
		return step(BLOCKED, -1, 1, "", "");
	(dx, dy) := deltas(w.facing);
	return move(w, -dx, -dy, roll);
}

opened(w: ref Walk, index: int): int
{
	for(l := w.state.opened; l != nil; l = tl l)
		if(hd l == index)
			return 1;
	return 0;
}

cleared(w: ref Walk, index: int): int
{
	for(l := w.state.cleared; l != nil; l = tl l)
		if(hd l == index)
			return 1;
	return 0;
}

leversleft(w: ref Walk): int
{
	n := 0;
	for(y := 0; y < len w.rows; y++)
		for(x := 0; x < len w.rows[y]; x++)
			if(w.rows[y][x] == 'L' && !opened(w, y * w.f.width + x))
				n++;
	return n;
}

# Wandering leaks: none above absolute depth 4, one from 4,
# two from 6.  The deep floors are where the seals are old.
leakcount(w: ref Walk): int
{
	if(w == nil || w.f == nil || w.f.outdoor)
		return 0;
	if(w.f.depth >= 6)
		return 2;
	if(w.f.depth >= 4)
		return 1;
	return 0;
}

# A leak's cell at the walk's current step count.  It drifts
# through walls, so its path is a seeded walk over the open
# cells that pays no mind to the corridors between them.
leakpos(w: ref Walk, k: int): (int, int)
{
	cells: list of int;
	arr: array of int;
	n := 0;
	i := 0;
	st := 0;
	pk := 0;
	idx := 0;
	if(w == nil || leakcount(w) == 0)
		return (-1, -1);
	for(y := 0; y < len w.rows; y++)
		for(x := 0; x < len w.rows[y]; x++)
			if((w.rows[y][x] == '.' || w.rows[y][x] == 'E') && level(w.f, x, y) == 1){
				cells = (y * w.f.width + x) :: cells;
				n++;
			}
	if(n == 0)
		return (-1, -1);
	arr = array[n] of int;
	i = n - 1;
	for(l := cells; l != nil; l = tl l){
		arr[i] = hd l;
		i--;
	}
	st = w.f.roomseed * 1103515245 + k * 12345 + 6789;
	for(s := 0; s <= w.steps; s++){
		st = st * 1103515245 + 12345;
		pk = (st >> 16) & 16r7FFF;
	}
	idx = arr[pk % n];
	return (idx % w.f.width, idx / w.f.width);
}

chestitem(w: ref Walk, index: int): string
{
	for(l := w.f.chests; l != nil; l = tl l){
		(ix, item) := hd l;
		if(ix == index)
			return item;
	}
	return "";
}

# The logistic curve, in thousandths, from -3.5 to 4 by halves.
sigma := array[] of {
	29, 47, 76, 119, 182, 269, 378, 500, 622, 731, 818, 881, 924, 953, 971, 982,
};

# The percent chance that this step meets monsters, steps after the
# last meeting: none until calm steps have passed, then rising along
# an S to four times rate.  The mean wait is what a flat roll of rate
# would give; the very short waits and the very long ones are gone.
chance(rate, calm, steps: int): int
{
	if(rate <= 0 || steps < calm)
		return 0;
	if(rate >= 100)
		return 100;
	top := 4 * rate;
	if(top > 100)
		top = 100;
	i := (steps - calm) * rate * 2 / 25;
	if(i >= len sigma)
		i = len sigma - 1;
	return (top * sigma[i] + 500) / 1000;
}

step(kind, index, count: int, item, encounter: string): ref Step
{
	return ref Step(kind, index, count, item, encounter);
}

descend(w: ref Walk, next: ref Floor): ref Walk
{
	if(w == nil || next == nil)
		return nil;
	return new(next);
}

newstate(f: ref Floor, st: ref FloorState, x, y, facing,
	steps, calm: int): ref Walk
{
	if(f == nil || st == nil)
		return nil;
	rows := splitrows(f.map);
	if(y < 0 || y >= len rows || x < 0 || x >= len rows[y])
		return nil;
	if(len st.seen != len rows)
		return nil;
	facing = ((facing % 4) + 4) % 4;
	w := ref Walk(f, rows, x, y, facing, st, steps, calm);
	reveal(w);
	return w;
}

# Whether a door ('+') or an iron gate ('=') stands shut on a cell.
isshut(w: ref Walk, x, y: int): int
{
	if(w == nil || y < 0 || y >= len w.rows || x < 0 || x >= len w.rows[y])
		return 0;
	c := w.rows[y][x];
	return (c == '+' || c == '=') && !opened(w, y * w.f.width + x);
}

isopened(w: ref Walk, index: int): int
{
	return opened(w, index);
}

iswall(w: ref Walk, x, y: int): int
{
	if(y < 0 || y >= len w.rows || x < 0 || x >= len w.rows[y])
		return 1;
	c := w.rows[y][x];
	if(c == 'D')
		return !opened(w, y * w.f.width + x);
	return c == '#' || c == '~';
}

search(w: ref Walk): ref Step
{
	if(w == nil)
		return step(BLOCKED, -1, 1, "", "");
	# Check the tile directly ahead first, then all 4 cardinal neighbors for secret doors ('D')
	(fx, fy) := deltas(w.facing);
	for(d := 0; d < 5; d++){
		dx := 0;
		dy := 0;
		case d {
		0 =>	dx = fx; dy = fy;
		1 =>	dx = 0;  dy = -1;
		2 =>	dx = 1;  dy = 0;
		3 =>	dx = 0;  dy = 1;
		4 =>	dx = -1; dy = 0;
		}
		nx := w.x + dx;
		ny := w.y + dy;
		if(ny < 0 || ny >= len w.rows || nx < 0 || nx >= len w.rows[ny])
			continue;
		if(w.rows[ny][nx] == 'D'){
			idx := ny * w.f.width + nx;
			if(!opened(w, idx)){
				w.state.opened = idx :: w.state.opened;
				reveal(w);
				return step(SECRET, idx, 1, "", "");
			}
		}
	}
	return step(BLOCKED, -1, 1, "", "");
}

doorkind(c: int): int
{
	case c {
	'H' =>	return TOWN;
	'X' =>	return EXIT;
	'S' or 'W' or 'A' or 'I' =>	return SHOP;
	'R' =>	return REST;
	'G' =>	return GATE;
	'Y' =>	return LOST;	# a sealed door to a lost place
	}
	return -1;
}

move(w: ref Walk, dx, dy: int, roll: int): ref Step
{
	if(w == nil)
		return step(BLOCKED, -1, 1, "", "");
	nx := w.x + dx;
	ny := w.y + dy;
	# Purposeful doorway entry: only enter a door/shop/inn/gate/portal
	# when standing on its threshold, facing the doorway wall, and stepping
	# forward into it.  Never auto-enter just by walking past or backing up.
	if(w.y >= 0 && w.y < len w.rows && w.x >= 0 && w.x < len w.rows[w.y]){
		dk := doorkind(w.rows[w.y][w.x]);
		if(dk >= 0 && (w.rows[w.y][w.x] != 'A' || w.f.id == "town") && iswall(w, nx, ny)){
			(fx, fy) := deltas(w.facing);
			if(dx == fx && dy == fy)
				return step(dk, w.y * w.f.width + w.x, 1, "", "");
		}
	}
	if(ny < 0 || ny >= len w.rows || nx < 0 || nx >= len w.rows[ny])
		return step(BLOCKED, -1, 1, "", "");
	cell := w.rows[ny][nx];
	if(ledge(w.rows[w.y][w.x], cell, dy)){
		if(cell != 'U' || w.rows[w.y][w.x] != 'U')
			return step(BLOCKED, -1, 1, "ledge", "");
		w.x = nx;
		w.y = ny;
		w.steps++;
		offladder(w);
		reveal(w);
		return step(CLIMB, ny * w.f.width + nx, 1, "", "");
	}
	# a town's well, or a pillar below ('O'), stands in the way as a wall does
	if(cell == '#' || cell == '~' || cell == 'O')
		return step(BLOCKED, -1, 1, "", "");
	# The town board stands in the way too, and is read by walking up to it.
	if(cell == 'K'){
		(fx, fy) := deltas(w.facing);
		if(dx != fx || dy != fy)
			return step(BLOCKED, -1, 1, "", "");
		return step(BOARD, ny * w.f.width + nx, 1, "", "");
	}
	# A stair up is cut into the wall, and is climbed by walking at it.
	if(cell == '<'){
		(fx, fy) := deltas(w.facing);
		if(dx != fx || dy != fy)
			return step(BLOCKED, -1, 1, "", "");
		return step(UPSTAIR, ny * w.f.width + nx, 1, "", "");
	}
	if(cell == 'D' && !opened(w, ny * w.f.width + nx))
		return step(BLOCKED, ny * w.f.width + nx, 1, "hollow", "");
	# A shut door opens to a party that walks at it, and stays open;
	# opening it is not a step.  Backing or sidling into one is a bump.
	# A gate moves only for its wheel.
	if(isshut(w, nx, ny)){
		(fx, fy) := deltas(w.facing);
		if(cell == '=')
			return step(BLOCKED, ny * w.f.width + nx, 1, "gate", "");
		if(dx != fx || dy != fy)
			return step(BLOCKED, ny * w.f.width + nx, 1, "door", "");
		w.state.opened = ny * w.f.width + nx :: w.state.opened;
		reveal(w);
		return step(DOOR, ny * w.f.width + nx, 1, "door", "");
	}
	# A one-way door lets the party through to its far side and shuts
	# behind it; from there it is a wall with no handle.
	if((way := oneway(cell)) >= 0){
		(ox, oy) := deltas(way);
		if(way != w.facing || dx != ox || dy != oy)
			return step(BLOCKED, ny * w.f.width + nx, 1, "oneway", "");
		door := ny * w.f.width + nx;
		w.x = nx + ox;
		w.y = ny + oy;
		reveal(w);
		w.steps++;
		w.calm++;
		return step(DOOR, door, 1, "oneway", "");
	}
	w.x = nx;
	w.y = ny;
	reveal(w);
	w.steps++;
	w.calm++;
	index := ny * w.f.width + nx;

	# Portals never fire on step-on.  Stepping into the pens' door
	# or a vortex only stands the party in its frame; entering
	# is a choice, made with Inspect (see activate).  Town doors
	# (H/S/R/G) keep the doorway rule: they replace wall tiles.
	if(cell == 'X' || cell == 'P')
		return step(MOVED, index, 1, "", "");
	# The inn rests on step-on, like a shrine: players step on
	# the door and expect rest, not a second step into the wall.
	if(cell == 'R')
		return step(REST, index, 1, "", "");
	if(doorkind(cell) >= 0 && (cell != 'A' || w.f.id == "town"))
		return step(MOVED, index, 1, "", "");
	if(cell == 'C' && !opened(w, index)){
		w.state.opened = index :: w.state.opened;
		return step(CHEST, index, 1, "loot", "");
	}
	if(cell == 'T' && !opened(w, index)){
		item := chestitem(w, index);
		w.state.opened = index :: w.state.opened;
		return step(CHEST, index, 1, item, "");
	}
	if(cell == '!' && !cleared(w, index))
		return step(FIXED, index, 1, "", w.f.fixedgroup);
	if(cell == 'B' && !w.state.bossdone)
		return step(BOSS, index, 1, "", w.f.boss);
	if(cell == 'L' && !opened(w, index)){
		w.state.opened = index :: w.state.opened;
		return step(LEVER, index, leversleft(w), "", "");
	}
	# A spinner sets the party down facing some other way, every time.
	if(cell == 'Z'){
		if(!opened(w, index))
			w.state.opened = index :: w.state.opened;
		turn(w, 1 + (roll / 7) % 3);
		reveal(w);
		return step(SPIN, index, 1, "", "");
	}
	# The hoard at a maze's heart.
	if(cell == 'Q' && !opened(w, index)){
		w.state.opened = index :: w.state.opened;
		return step(CHEST, index, 1, "hoard", "");
	}
	# A chain wheel, once turned, raises every gate on its level.
	if(cell == 'J' && !opened(w, index)){
		w.state.opened = index :: w.state.opened;
		n := 0;
		for(gy := 0; gy < len w.rows; gy++)
			for(gx := 0; gx < len w.rows[gy]; gx++)
				if(w.rows[gy][gx] == '=' && isshut(w, gx, gy) && level(w.f, gx, gy) == level(w.f, nx, ny)){
					w.state.opened = gy * w.f.width + gx :: w.state.opened;
					n++;
				}
		return step(DOOR, index, n, "wheel", "");
	}
	# A gallery's keeper, a strong one of what the floor breeds.
	if(cell == 'M' && !cleared(w, index) && w.f.encounters != nil){
		(kid, nil) := hd w.f.encounters;
		return step(FIXED, index, 1, "keeper", kid);
	}
	# What a quest from the town board has put here: a named beast at
	# its lair, a lost thing, a lost person.
	if(cell == 'h' && !cleared(w, index) && w.f.encounters != nil){
		(hid, nil) := hd w.f.encounters;
		return step(FIXED, index, 1, "hunt", hid);
	}
	if((cell == 'g' || cell == 'v' || cell == 'b') && !opened(w, index)){
		w.state.opened = index :: w.state.opened;
		return step(QUEST, index, 1, "", "");
	}
	# A ladder joins its pair: the gallery end of a vertical
	# room.  Stepping on one end climbs to the other.
	if(cell == 'U'){
		for(yy := 0; yy < len w.rows; yy++)
			for(xx := 0; xx < len w.rows[yy]; xx++)
				if(w.rows[yy][xx] == 'U' &&
					(xx != nx || yy != ny)){
					w.x = xx;
					w.y = yy;
					offladder(w);
					reveal(w);
					return step(CLIMB,
						yy * w.f.width + xx,
						1, "", "");
				}
		return step(MOVED, index, 1, "", "");
	}
	if(cell == '(' || cell == ')')
		return climb(w);
	# (Deep portals also wait for activate; see below.)
	if(cell == '>'){
		left := leversleft(w);
		if(left > 0)
			return step(LEVER, index, left, "sealed", "");
		return step(STAIRS, index, 1, "", "");
	}
	if(cell == '^' && !opened(w, index)){
		w.state.opened = index :: w.state.opened;
		reveal(w);
		return step(TRAP, index, 1, "", "");
	}
	if(cell == 'A' && !opened(w, index)){
		w.state.opened = index :: w.state.opened;
		return step(SHRINE, index, 1, "", "");
	}
	if(cell == 'F' && !opened(w, index)){
		w.state.opened = index :: w.state.opened;
		return step(FOUNTAIN, index, 1, "", "");
	}
	# A notice posted on the wall beside the cell: read each time
	# the party stands there.
	if(cell == 'N')
		return step(NOTICE, index, 1, "", "");

	# A wandering leak that has drifted onto the party's cell
	# is a fight with whatever the floor breeds.
	for(k := 0; k < leakcount(w); k++){
		(lx, ly) := leakpos(w, k);
		if(lx == w.x && ly == w.y && w.f.encounters != nil){
			total := 0;
			for(l := w.f.encounters; l != nil; l = tl l)
				total += (hd l).t1;
			if(total > 0){
				sel := (roll / 100) % total;
				for(l = w.f.encounters; l != nil; l = tl l){
					(eid, weight) := hd l;
					if(sel < weight){
						w.calm = 0;
						return step(ENCOUNTER,
							index, 1, "leak", eid);
					}
					sel -= weight;
				}
			}
		}
	}

	if(roll % 100 < chance(w.f.rate, w.f.calm, w.calm)){
		total := 0;
		for(l := w.f.encounters; l != nil; l = tl l)
			total += (hd l).t1;
		if(total > 0){
			sel := (roll / 100) % total;
			id := "";
			for(l = w.f.encounters; l != nil; l = tl l){
				(eid, weight) := hd l;
				if(sel < weight){
					id = eid;
					break;
				}
				sel -= weight;
			}
			if(id != ""){
				w.calm = 0;
				count := 1 + ((roll / 1000) % 4);
				return step(ENCOUNTER, index, count, "", id);
			}
		}
	}
	return step(MOVED, index, 1, "", "");
}

# Up or down the ladder the party is on, to the level it leads to.
climb(w: ref Walk): ref Step
{
	(x, y) := ladder(w.f, w.x, w.y);
	if(x < 0)
		return step(MOVED, w.y * w.f.width + w.x, 1, "", "");
	way := "up";
	if(w.rows[w.y][w.x] == ')')
		way = "down";
	(w.x, w.y) = (x, y);
	faceopen(w);
	reveal(w);
	return step(CLIMB, y * w.f.width + x, 1, way, "");
}

# What the party is standing in, used on purpose: the pens' door
# offers the way out, a vortex offers the drop, and plain
# floor offers nothing.  Portals are entered by choice only.
activate(w: ref Walk): ref Step
{
	if(w == nil || w.y < 0 || w.y >= len w.rows ||
		w.x < 0 || w.x >= len w.rows[w.y])
		return nil;
	index := w.y * w.f.width + w.x;
	case w.rows[w.y][w.x] {
	'X' =>	return step(EXIT, index, 1, "", "");
	'P' =>	return step(DEEPPORTAL, index, 1, "", "");
	'(' or ')' =>	return climb(w);
	}
	return nil;
}

markbattle(w: ref Walk, index: int, won: int)
{
	if(w == nil || !won || cleared(w, index))
		return;
	w.state.cleared = index :: w.state.cleared;
}

markboss(w: ref Walk, won: int)
{
	if(w == nil || !won)
		return;
	w.state.bossdone = 1;
}

# Whether a floor is a maze, by its name.
ismaze(f: ref Floor): int
{
	tag := " Maze)";
	return f != nil && len f.name > len tag &&
		f.name[len f.name - len tag:] == tag;
}
