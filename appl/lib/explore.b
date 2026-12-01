implement Explore;

include "explore.m";

rngmod: Rng;

inits()
{
	if(rngmod == nil)
		rngmod = load Rng Rng->PATH;
}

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
	return row[0:x] + string c + row[x+1:];
}

findentrance(rows: array of string): (int, int)
{
	for(y := 0; y < len rows; y++)
		for(x := 0; x < len rows[y]; x++)
			if(rows[y][x] == 'E')
				return (x, y);
	return (-1, -1);
}

reveal(w: ref Walk)
{
	for(dy := -3; dy <= 3; dy++)
		for(dx := -3; dx <= 3; dx++){
			if(dx*dx + dy*dy > 9)
				continue;
			x := w.x + dx;
			y := w.y + dy;
			if(x < 0 || y < 0 || y >= len w.rows || x >= len w.rows[y])
				continue;
			w.state.seen[y] = setcell(w.state.seen[y], x, int w.rows[y][x]);
		}
}

new(f: ref Data->Floor): ref Walk
{
	if(f == nil)
		return nil;
	rows := splitrows(f.map);
	(x, y) := findentrance(rows);
	if(x < 0)
		return nil;
	return newat(f, x, y);
}

newat(f: ref Data->Floor, x, y: int): ref Walk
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
	w := ref Walk(f, rows, x, y, st, 0, 0);
	reveal(w);
	return w;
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

chestitem(w: ref Walk, index: int): string
{
	for(l := w.f.chests; l != nil; l = tl l){
		(ix, item) := hd l;
		if(ix == index)
			return item;
	}
	return "";
}

step(kind, index, count: int, item, encounter: string): ref Step
{
	return ref Step(kind, index, count, item, encounter);
}

randomencounter(w: ref Walk, rng: ref Rng->State): string
{
	total := 0;
	for(l := w.f.encounters; l != nil; l = tl l)
		total += (hd l).t1;
	if(total <= 0 || rng == nil)
		return "";
	roll := rngmod->range(rng, total);
	for(l = w.f.encounters; l != nil; l = tl l){
		(id, weight) := hd l;
		if(roll < weight)
			return id;
		roll -= weight;
	}
	return "";
}

descend(w: ref Walk, next: ref Data->Floor): ref Walk
{
	if(w == nil || next == nil)
		return nil;
	return new(next);
}

newstate(f: ref Data->Floor, st: ref FloorState, x, y, steps, calm: int): ref Walk
{
	if(f == nil || st == nil)
		return nil;
	rows := splitrows(f.map);
	if(y < 0 || y >= len rows || x < 0 || x >= len rows[y])
		return nil;
	if(len st.seen != len rows)
		return nil;
	return ref Walk(f, rows, x, y, st, steps, calm);
}

move(w: ref Walk, dx, dy: int, rng: ref Rng->State): ref Step
{
	inits();
	if(w == nil || rng == nil)
		return step(BLOCKED, -1, 1, "", "");
	nx := w.x + dx;
	ny := w.y + dy;
	if(ny < 0 || ny >= len w.rows || nx < 0 || nx >= len w.rows[ny])
		return step(BLOCKED, -1, 1, "", "");
	cell := w.rows[ny][nx];
	if(cell == '#' || cell == '~')
		return step(BLOCKED, -1, 1, "", "");
	w.x = nx;
	w.y = ny;
	reveal(w);
	w.steps++;
	w.calm++;
	index := ny * w.f.width + nx;

	if(cell == 'T' && !opened(w, index)){
		item := chestitem(w, index);
		w.state.opened = index :: w.state.opened;
		return step(CHEST, index, 1, item, "");
	}
	if(cell == '!' && !cleared(w, index))
		return step(FIXED, index, 1, "", w.f.fixedgroup);
	if(cell == 'B' && !w.state.bossdone)
		return step(BOSS, index, 1, "", w.f.boss);
	if(cell == '>')
		return step(STAIRS, index, 1, "", "");

	if(w.f.rate > 0 && w.calm >= w.f.calm){
		if(rngmod->range(rng, 100) < w.f.rate){
			id := randomencounter(w, rng);
			if(id != ""){
				w.calm = 0;
				return step(ENCOUNTER, index, 1 + rngmod->range(rng, 4), "", id);
			}
		}
	}
	return step(MOVED, index, 1, "", "");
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
