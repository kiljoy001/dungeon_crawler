implement Trail;

include "trail.m";

hash(a, b, c: int): int
{
	x := a*73856093 ^ b*19349663 ^ c*83492791;
	x = x ^ (x >> 13);
	x = x * 1274126177;
	x = x ^ (x >> 16);
	return x & 16rFF;
}

carve(grid: array of array of int, x, y: int)
{
	if(y < 0 || y >= len grid || x < 0 || x >= len grid[y])
		return;
	grid[y][x] = int '.';
}

generate(seed, w, h, mode: int): (string, int, int, int, int)
{
	if(w < 9)
		w = 9;
	if(h < 7)
		h = 7;
	grid := array[h] of array of int;
	x, y: int;
	for(y = 0; y < h; y++){
		grid[y] = array[w] of int;
		for(x = 0; x < w; x++)
			grid[y][x] = int '#';
	}
	startx := 2;
	starty := h - 2;
	endx := w - 2;
	endy := 1;
	carve(grid, startx, starty);
	carve(grid, endx, endy);

	x = startx;
	y = starty;
	limit := w * h * 8;
	for(i := 0; i < limit && (x != endx || y != endy); i++){
		dx := 0;
		dy := 0;
		r := hash(seed, i, 1) % 100;
		if(r < 65){
			if(x < endx)
				dx = 1;
			else if(x > endx)
				dx = -1;
			else if(y > endy)
				dy = -1;
			else
				dy = 1;
		}else if(r < 80)
			dx = 1;
		else if(r < 90)
			dx = -1;
		else if(r < 96)
			dy = 1;
		else
			dy = -1;
		nx := x + dx;
		ny := y + dy;
		if(nx < 1 || nx > w - 2 || ny < 1 || ny > h - 2)
			continue;
		x = nx;
		y = ny;
		carve(grid, x, y);
		if(hash(seed, i, 2) % 4 == 0)
			carve(grid, x + 1, y);
		if(hash(seed, i, 3) % 5 == 0)
			carve(grid, x, y + 1);
	}
	# Fallback: an L-shaped path guarantees the entrance reaches
	# the far end even if the walk folded into itself.
	for(tx := startx; tx <= endx; tx++)
		carve(grid, tx, starty);
	for(ty := starty; ty >= endy; ty--)
		carve(grid, endx, ty);

	# Town gate one step west of the entrance.
	carve(grid, 1, starty);
	grid[starty][startx] = int 'E';
	grid[starty][1] = int 'H';
	if(mode == 0){
		# A small side alcove behind the gate.
		carve(grid, 1, starty - 1);
		carve(grid, 2, starty - 1);
		grid[starty - 1][1] = int 'T';
		grid[endy][endx] = int '>';
	}else
		grid[endy][endx] = int '.';

	out := "";
	for(y = 0; y < h; y++){
		rb := array[w] of byte;
		for(x = 0; x < w; x++)
			rb[x] = byte grid[y][x];
		out += string rb;
		if(y < h - 1)
			out += "\n";
	}
	return (out, startx, starty, endx, endy);
}
