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
	if(mode == 0){
		if(h < 5)
			h = 5;
	}else if(h < 7)
		h = 7;
	grid := array[h] of array of int;
	x, y: int;
	for(y = 0; y < h; y++){
		grid[y] = array[w] of int;
		for(x = 0; x < w; x++)
			grid[y][x] = int '#';
	}
	if(mode == 0){
		# Wide forest approach opening into a sunlit woodland clearing before the vault.
		carve(grid, 1, 3);
		carve(grid, 2, 3);
		for(x = 2; x <= 7; x++)
			carve(grid, x, 3);
		# Open woodland clearing in the middle of the approach
		for(y = 1; y <= 3; y++)
			for(x = 3; x <= 7; x++)
				carve(grid, x, y);
		grid[3][1] = int 'H';
		grid[3][2] = int 'E';
		grid[1][7] = int '>';
		# The lift is come at from its front alone: a tree stands beside it.
		grid[1][6] = int '#';
		out0 := "";
		for(y = 0; y < h; y++){
			rb0 := array[w] of byte;
			for(x = 0; x < w; x++)
				rb0[x] = byte grid[y][x];
			out0 += string rb0;
			if(y < h - 1)
				out0 += "\n";
		}
		return (out0, 2, 3, 7, 1);
	}
	# Maze cells sit on odd coordinates x=3..w-2, y=1..h-2.
	# The gate/entrance strip is at x=1/2 on the bottom row.
	startx := 3;
	starty := h - 2;
	ex := 2;
	ey := h - 2;
	carve(grid, startx, starty);
	stack := array[w*h] of int;
	top := 0;
	stack[0] = starty*w + startx;
	counter := 0;
	while(top >= 0){
		idx := stack[top];
		x = idx % w;
		y = idx / w;
		off := hash(seed, counter, 1) % 4;
		counter++;
		found := 0;
		for(k := 0; k < 4; k++){
			d := (off + k) % 4;
			dx := 0;
			dy := 0;
			case d {
			0 =>	dx = 2;
			1 =>	dy = 2;
			2 =>	dx = -2;
			3 =>	dy = -2;
			}
			nx := x + dx;
			ny := y + dy;
			if(nx < 3 || nx > w - 2 || ny < 1 || ny > h - 2)
				continue;
			if(grid[ny][nx] != int '#')
				continue;
			carve(grid, (x + nx)/2, (y + ny)/2);
			carve(grid, nx, ny);
			top++;
			stack[top] = ny*w + nx;
			found = 1;
			break;
		}
		if(!found)
			top--;
	}
	# Carve 3 NetHack-style open forest clearings (3x3 glens) inside the maze
	if(w >= 13 && h >= 11){
		for(rm := 0; rm < 3; rm++){
			rx := 4 + (hash(seed, rm, 7) % (w - 8));
			ry := 2 + (hash(seed, rm, 11) % (h - 6));
			for(dy := 0; dy < 3; dy++)
				for(dx := 0; dx < 3; dx++)
					carve(grid, rx + dx, ry + dy);
		}
	}
	# The town gate, entrance and a small chest alcove.
	carve(grid, 1, ey);
	carve(grid, 2, ey);
	grid[ey][1] = int 'H';
	grid[ey][2] = int 'E';
	carve(grid, 2, ey - 1);
	carve(grid, 1, ey - 1);
	grid[ey - 1][1] = int 'T';
	if(mode == 0)
		grid[1][w - 2] = int '>';
	else
		grid[1][w - 2] = int '.';

	out := "";
	for(y = 0; y < h; y++){
		rb := array[w] of byte;
		for(x = 0; x < w; x++)
			rb[x] = byte grid[y][x];
		out += string rb;
		if(y < h - 1)
			out += "\n";
	}
	return (out, ex, ey, w - 2, 1);
}
