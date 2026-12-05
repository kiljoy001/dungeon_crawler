implement View;

include "view.m";

d9: Draw9;

BG:		con int 16r101018FF;
CEIL:		con int 16r16161FFF;
FLOOR:		con int 16r1E1E26FF;
FOG:		con int 16r101018FF;
WALL_NS:	con int 16r5A5268FF;
WALL_EW:	con int 16r413A4EFF;
WATER_NS:	con int 16r28506CFF;
WATER_EW:	con int 16r1E3A50FF;
DOOR:		con int 16r9A7440FF;
MAPBG:		con int 16r181820FF;
MAPWALL:	con int 16r3A3444FF;
MAPFLOOR:	con int 16r232330FF;
MAPDOOR:	con int 16r8A6838FF;
MAPFEAT:	con int 16rC08040FF;
MAPPARTY:	con int 16rE0A040FF;

inits()
{
	if(d9 == nil)
		d9 = load Draw9 Draw9->PATH;
}

scene(vw, vh, maxdepth: int): ref Scene
{
	if(vw < 1)
		vw = 1;
	if(vh < 1)
		vh = 1;
	if(maxdepth < 1)
		maxdepth = 1;
	if(maxdepth > 12)
		maxdepth = 12;
	cols := vw / 2;
	if(cols < 1)
		cols = 1;
	focal := (vw / 2) * S / K;
	if(focal < 1)
		focal = 1;
	return ref Scene(vw, vh, cols, focal, vh / 2, maxdepth);
}

cast(w: ref Explore->Walk, col: int, s: ref Scene): ref Ray
{
	if(w == nil || s == nil)
		return ref Ray(0, 1, 0);
	cols := s.cols;
	if(cols < 1)
		cols = 1;
	lat := ((2 * col - cols) * K) / cols;
	dx, dy: int;
	case w.facing {
	Explore->NORTH =>
		dx = lat;
		dy = -S;
	Explore->EAST =>
		dx = S;
		dy = lat;
	Explore->SOUTH =>
		dx = -lat;
		dy = S;
	Explore->WEST =>
		dx = -S;
		dy = -lat;
	}
	px := w.x * S + S / 2;
	py := w.y * S + S / 2;
	mapx := w.x;
	mapy := w.y;
	stepx, stepy, sdx, sdy, dsx, dsy: int;
	far := 1 << 29;
	if(dx > 0){
		stepx = 1;
		sdx = ((mapx + 1) * S - px) * S / dx;
		dsx = S * S / dx;
	}else if(dx < 0){
		stepx = -1;
		sdx = (mapx * S - px) * S / dx;
		dsx = S * S / (-dx);
	}else{
		stepx = 0;
		sdx = far;
		dsx = far;
	}
	if(dy > 0){
		stepy = 1;
		sdy = ((mapy + 1) * S - py) * S / dy;
		dsy = S * S / dy;
	}else if(dy < 0){
		stepy = -1;
		sdy = (mapy * S - py) * S / dy;
		dsy = S * S / (-dy);
	}else{
		stepy = 0;
		sdy = far;
		dsy = far;
	}
	dist := 0;
	side := 1;
	maxd := s.maxdepth * S;
	for(i := 0; i < 256; i++){
		if(sdx < sdy){
			mapx += stepx;
			dist = sdx;
			sdx += dsx;
			side = 0;
		}else{
			mapy += stepy;
			dist = sdy;
			sdy += dsy;
			side = 1;
		}
		if(dist > maxd)
			break;
		if(mapy < 0 || mapy >= len w.rows || mapx < 0 ||
			mapx >= len w.rows[mapy])
			return ref Ray(dist, side, '#');
		c := int w.rows[mapy][mapx];
		if(c == '#' || c == '~' || c == '+')
			return ref Ray(dist, side, c);
	}
	return ref Ray(maxd, side, 0);
}

shade(color, dist, maxdepth: int): int
{
	if(dist <= 0)
		return color;
	maxd := maxdepth * S;
	if(maxd < 1)
		maxd = S;
	if(dist > maxd)
		dist = maxd;
	f := 256 - (dist * 216) / maxd;
	if(f < 40)
		f = 40;
	r := (color >> 24) & 16rFF;
	g := (color >> 16) & 16rFF;
	b := (color >> 8) & 16rFF;
	return ((r * f / 256) << 24) | ((g * f / 256) << 16) |
		((b * f / 256) << 8) | 16rFF;
}

strip(s: ref Scene, dist, col: int): (int, int, int, int)
{
	if(s == nil || dist <= 0 || s.cols < 1)
		return (0, 0, 0, 0);
	half := s.focal * S / (2 * dist);
	top := s.horizon - half;
	bot := s.horizon + half;
	if(top < 0)
		top = 0;
	if(bot > s.vh)
		bot = s.vh;
	x0 := col * s.vw / s.cols;
	x1 := (col + 1) * s.vw / s.cols;
	return (x0, top, x1 - x0, bot - top);
}

project(s: ref Scene, w: ref Explore->Walk, tx, ty: int): (int, int, int, int)
{
	if(s == nil || w == nil)
		return (0, 0, 0, 0);
	relx := tx - w.x;
	rely := ty - w.y;
	depth, lat: int;
	case w.facing {
	Explore->NORTH =>
		depth = -rely;
		lat = relx;
	Explore->EAST =>
		depth = relx;
		lat = rely;
	Explore->SOUTH =>
		depth = rely;
		lat = -relx;
	Explore->WEST =>
		depth = -relx;
		lat = -rely;
	}
	if(depth <= 0)
		return (0, 0, 0, 0);
	sx := s.vw / 2 + lat * s.focal / depth;
	y := s.horizon + s.focal / (2 * depth);
	scale := s.focal / (depth * 64);
	if(scale < 1)
		scale = 1;
	if(scale > 4)
		scale = 4;
	return (sx, y, depth, scale);
}

opened(w: ref Explore->Walk, index: int): int
{
	for(l := w.state.opened; l != nil; l = tl l)
		if(hd l == index)
			return 1;
	return 0;
}

cleared(w: ref Explore->Walk, index: int): int
{
	for(l := w.state.cleared; l != nil; l = tl l)
		if(hd l == index)
			return 1;
	return 0;
}

insertbb(l: list of ref Billboard, b: ref Billboard): list of ref Billboard
{
	if(l == nil || b.depth >= (hd l).depth)
		return b :: l;
	return hd l :: insertbb(tl l, b);
}

billboards(s: ref Scene, w: ref Explore->Walk, npcid: string):
	list of ref Billboard
{
	out: list of ref Billboard;
	if(s == nil || w == nil)
		return nil;
	x0 := w.x - s.maxdepth;
	x1 := w.x + s.maxdepth;
	y0 := w.y - s.maxdepth;
	y1 := w.y + s.maxdepth;
	for(y := y0; y <= y1; y++){
		if(y < 0 || y >= len w.rows)
			continue;
		for(x := x0; x <= x1; x++){
			if(x < 0 || x >= len w.rows[y])
				continue;
			if(x == w.x && y == w.y)
				continue;
			cell := int w.rows[y][x];
			index := y * w.f.width + x;
			id := "";
			case cell {
			'T' =>
				if(opened(w, index))
					id = "prop-chest-open";
				else
					id = "prop-chest";
			'>' =>
				id = "prop-stairs";
			'!' =>
				if(!cleared(w, index))
					id = "prop-guardian";
			'B' =>
				if(!w.state.bossdone)
					id = w.f.boss;
			'E' =>
				if(npcid != "")
					id = npcid;
			}
			if(id == "")
				continue;
			(sx, sy, depth, scale) := project(s, w, x, y);
			if(depth <= 0 || depth > s.maxdepth)
				continue;
			if(sx < -64 || sx > s.vw + 64)
				continue;
			col := sx * s.cols / s.vw;
			if(col >= 0 && col < s.cols){
				ray := cast(w, col, s);
				if(ray.dist > 0 && ray.dist < depth * S - S / 2)
					continue;
			}
			out = insertbb(out, ref Billboard(id, depth, sx, sy, scale));
		}
	}
	return out;
}

draw(b: ref Draw9->Batch, x, y, w, h: int, walk: ref Explore->Walk)
{
	inits();
	if(b == nil || walk == nil || w < 1 || h < 1)
		return;
	s := scene(w, h, MAXDEPTH);
	d9->rect(b, x, y, w, s.horizon, CEIL);
	d9->rect(b, x, y + s.horizon, w, h - s.horizon, FLOOR);
	for(col := 0; col < s.cols; col++){
		ray := cast(walk, col, s);
		dist := ray.dist;
		if(ray.cell == 0 || dist <= 0){
			dist = s.maxdepth * S;
			ray.cell = '#';
		}
		base := WALL_NS;
		case ray.cell {
		'#' =>
			if(ray.side == 0)
				base = WALL_EW;
		'~' =>
			base = WATER_NS;
			if(ray.side == 0)
				base = WATER_EW;
		'+' =>
			base = DOOR;
		}
		colr := shade(base, dist, s.maxdepth);
		# strip() clamps to the scene height; the view is the same
		# height, so the strip is already window-local.
		(x0, top, sw, sh) := strip(s, dist, col);
		if(sw <= 0 || sh <= 0)
			continue;
		d9->rect(b, x + x0, y + top, sw, sh, colr);
	}
	d9->rect(b, x, y + s.horizon, w, 1, BG);
}

automap(b: ref Draw9->Batch, x, y, w, h: int, walk: ref Explore->Walk)
{
	inits();
	if(b == nil || walk == nil || w < 4 || h < 4)
		return;
	rows := len walk.rows;
	cols := 0;
	for(i := 0; i < rows; i++)
		if(len walk.rows[i] > cols)
			cols = len walk.rows[i];
	if(rows < 1 || cols < 1)
		return;
	cell := w / cols;
	if(cell > h / rows)
		cell = h / rows;
	if(cell < 2)
		cell = 2;
	mw := cell * cols;
	mh := cell * rows;
	mx := x + (w - mw) / 2;
	my := y + (h - mh) / 2;
	d9->rect(b, mx, my, mw, mh, MAPBG);
	for(yy := 0; yy < rows; yy++)
		for(xx := 0; xx < len walk.rows[yy]; xx++){
			c := walk.state.seen[yy][xx];
			if(c == ' ')
				continue;
			colr := MAPFLOOR;
			case c {
			'#' or '~' =>
				colr = MAPWALL;
			'+' =>
				colr = MAPDOOR;
			'>' or 'T' or '!' or 'B' =>
				colr = MAPFEAT;
			}
			d9->rect(b, mx + xx*cell, my + yy*cell,
				cell, cell, colr);
		}
	px := mx + walk.x * cell;
	py := my + walk.y * cell;
	inset := cell / 4;
	d9->rect(b, px + inset, py + inset, cell - 2*inset,
		cell - 2*inset, MAPPARTY);
	fx := px + cell/2 - 1;
	fy := py + cell/2 - 1;
	case walk.facing {
	Explore->NORTH =>
		fy = py + 1;
	Explore->EAST =>
		fx = px + cell - 3;
	Explore->SOUTH =>
		fy = py + cell - 3;
	Explore->WEST =>
		fx = px + 1;
	}
	d9->rect(b, fx, fy, 2, 2, BG);
}
