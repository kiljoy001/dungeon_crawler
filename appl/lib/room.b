implement Room;

include "room.m";

hash(a, b, c, d: int): int
{
	x := a*73856093 ^ b*19349663 ^ c*83492791 ^ d*int 16r9E3779B1;
	x = x ^ (x >> 13);
	x = x * 1274126177;
	x = x ^ (x >> 16);
	return x & 16rFF;
}

clamp(v, lo, hi: int): int
{
	if(v < lo)
		return lo;
	if(v > hi)
		return hi;
	return v;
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

isopen(c: int): int
{
	case c {
	'.' or '+' or 'E' or 'H' or 'X' or 'C' or 'T' or '!' or '>' or 'B' or 'S' or 'R' or 'G' or '=' or 'J' or 'M' or 'Q' or 'Z' or 'h' or 'g' or 'v' or 'b' or 'I' or ',' or '1' to '4' =>
		return 1;
	}
	return 0;
}

appendtorch(l: list of ref Torch, t: ref Torch): list of ref Torch
{
	if(l == nil)
		return t :: nil;
	return hd l :: appendtorch(tl l, t);
}

appendbeam(l: list of ref Beam, b: ref Beam): list of ref Beam
{
	if(l == nil)
		return b :: nil;
	return hd l :: appendbeam(tl l, b);
}

generate(f: ref Explore->Floor, seed: int): ref Decor
{
	if(f == nil)
		return nil;
	rows := splitrows(f.map);
	torches: list of ref Torch;
	beams: list of ref Beam;
	count := 0;
	beamsn := 0;
	for(y := 0; y < len rows; y++)
		for(x := 0; x < len rows[y]; x++){
			c := int rows[y][x];
			if(c == '#' || c == '~'){
				for(face := 0; face < 4; face++){
					nx := x;
					ny := y;
					case face {
					0 => ny--;
					1 => nx++;
					2 => ny++;
					3 => nx--;
					}
					if(!isopen(cellat(rows, nx, ny)))
						continue;
					h := hash(x, y, face, seed);
					if(h % 3 == 0 && count < 10){
						torches = appendtorch(torches,
							ref Torch(x, y, face, h));
						count++;
					}
				}
			}
		}
	# Guarantee a light near the entrance so the first view is lit.
	if(count < 10){
		found := 0;
		for(y := 0; y < len rows && !found; y++)
			for(x := 0; x < len rows[y] && !found; x++){
				if(int rows[y][x] != 'E')
					continue;
				if(cellat(rows, x, y - 1) == '#'){
					torches = appendtorch(torches, ref Torch(x,
						y - 1, 2, hash(x, y, 1, seed)));
					count++;
				}
				if(cellat(rows, x + 1, y) == '#'){
					torches = appendtorch(torches, ref Torch(x + 1,
						y, 3, hash(x, y, 2, seed)));
					count++;
				}
				if(cellat(rows, x, y + 1) == '#'){
					torches = appendtorch(torches, ref Torch(x,
						y + 1, 0, hash(x, y, 3, seed)));
					count++;
				}
				if(cellat(rows, x - 1, y) == '#'){
					torches = appendtorch(torches, ref Torch(x - 1,
						y, 1, hash(x, y, 4, seed)));
					count++;
				}
				found = 1;
			}
	}
	if(count == 0){
		# A room with no torch by chance still gets one at the
		# first wall face that opens onto floor.
		found := 0;
		for(y := 0; y < len rows && !found; y++)
			for(x := 0; x < len rows[y] && !found; x++){
				c := int rows[y][x];
				if(c != '#' && c != '~')
					continue;
				for(face := 0; face < 4 && !found; face++){
					nx := x;
					ny := y;
					case face {
					0 => ny--;
					1 => nx++;
					2 => ny++;
					3 => nx--;
					}
					if(isopen(cellat(rows, nx, ny))){
						torches = ref Torch(x, y, face,
							hash(x, y, face, seed)) :: nil;
						found = 1;
					}
				}
			}
	}
	for(yy := 0; yy < len rows; yy++)
		for(xx := 0; xx < len rows[yy]; xx++){
			if(!isopen(int rows[yy][xx]))
				continue;
			if(hash(xx, yy, 9, seed) % 13 != 0 || beamsn >= 8)
				continue;
			along := 0;
			if(!isopen(cellat(rows, xx - 1, yy)) &&
				!isopen(cellat(rows, xx + 1, yy)))
				along = 1;
			beams = appendbeam(beams,
				ref Beam(xx, yy, along, hash(xx, yy, 11, seed)));
			beamsn++;
		}
	dustseed := hash(seed, 3, 5, 7);
	dustcount := 10 + hash(seed, 5, 3, 1) % 14;
	return ref Decor(torches, beams, dustseed, dustcount);
}

flicker(seed, ms: int): int
{
	if(ms < 0)
		ms = 0;
	t := ms / 90;
	a := hash(seed, t, 1, 0) % 41 - 20;
	b := hash(seed, t - 1, 2, 0) % 41 - 20;
	v := 56 + (a + b) / 2;
	v += (t * 7 + seed) % 21 - 10;
	return clamp(v, 20, 95);
}

dustpos(seed, i, ms, w, h: int): (int, int, int)
{
	if(w < 1)
		w = 1;
	if(h < 1)
		h = 1;
	x := (hash(seed, i, 1, 0) * w / 255 + ms / 60) % w;
	y := hash(seed, i, 2, 0) * h / 255 - ms / 90;
	y = ((y % h) + h) % h;
	a := 30 + hash(seed, i, 3, 0) % 130;
	return (x, y, a);
}
