implement View;

include "view.m";

d9: Draw9;
materialimpl: Material;
roomimpl: Room;
datamod: Data;
exploremod: Explore;

BG:		con int 16r101018FF;
CEIL:		con int 16r242434FF;
FLOOR:		con int 16r303040FF;
FOG:		con int 16r101018FF;
MAPBG:		con int 16r181820FF;
MAPWALL:	con int 16r3A3444FF;
MAPFLOOR:	con int 16r232330FF;
MAPDOOR:	con int 16r8A6838FF;
MAPFEAT:	con int 16rC08040FF;
MAPPARTY:	con int 16r58F070FF;
BRACKET:	con int 16r302820FF;
GLOW:		con int 16r402010FF;
FLAME1:		con int 16rC06020FF;
FLAME2:		con int 16rE0A040FF;
FLAME3:		con int 16rF0E080FF;
CHEST_DARK:	con int 16r3A2818FF;
CHEST_LID:	con int 16r6A4A28FF;
GOLD:		con int 16rC0A040FF;
STAIR:		con int 16r4A4450FF;
GUARD:		con int 16r2A2C38FF;
GUARD_EYE:	con int 16rD04030FF;
BOSS:		con int 16r3A2028FF;
NPC_CLOAK:	con int 16r303040FF;
NPC_FACE:	con int 16rC0B090FF;
DUST:		con int 16r605850FF;
BEAM:		con int 16r2A2018FF;
BEAM_HI:	con int 16r4A3828FF;
TRUNK:		con int 16r3A2A18FF;
MOUNT:		con int 16r4A5A70FF;
MOUNT_L:	con int 16r6A7A90FF;

inits()
{
	if(d9 == nil)
		d9 = load Draw9 Draw9->PATH;
	if(materialimpl == nil)
		materialimpl = load Material Material->PATH;
	if(roomimpl == nil)
		roomimpl = load Room Room->PATH;
	if(datamod == nil)
		datamod = load Data Data->PATH;
	if(exploremod == nil)
		exploremod = load Explore Explore->PATH;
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
	cols := vw / 3;
	if(cols < 1)
		cols = 1;
	focal := (vw / 2) * S / K;
	if(focal < 1)
		focal = 1;
	return ref Scene(vw, vh, cols, focal, vh / 2, maxdepth);
}

# A door that has been opened no longer stops the eye.
doorpassed(w: ref Explore->Walk, x, y: int): int
{
	for(l := w.state.opened; l != nil; l = tl l)
		if(hd l == y * w.f.width + x)
			return 1;
	return 0;
}

cast(w: ref Explore->Walk, col: int, s: ref Scene): ref Ray
{
	if(w == nil || s == nil)
		return ref Ray(0, 1, 0, 0, 0, 0);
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
			return ref Ray(dist, side, '#', mapx, mapy, 0);
		c := int w.rows[mapy][mapx];
		if((c == 'O' && w.f.depth > 0) || (c == 'r' && w.rows[w.y][w.x] != 'r' && w.rows[w.y][w.x] != 'U'))
			c = '#';	# a pillar, or the wall under a gallery
		if(c == '#' || c == '~' || c == '<' || (c >= '1' && c <= '4') ||
			(c == '+' && !doorpassed(w, mapx, mapy))){
			if((c >= '1' && c <= '4') || c == '<')
				c = '+';
			wx := px + dx * dist / S;
			wy := py + dy * dist / S;
			u := 0;
			if(side == 0)
				u = wy - mapy * S;
			else
				u = wx - mapx * S;
			if(u < 0)
				u = 0;
			if(u >= S)
				u = S - 1;
			return ref Ray(dist, side, c, mapx, mapy, u);
		}
	}
	return ref Ray(maxd, side, 0, mapx, mapy, 0);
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

projectpoint(s: ref Scene, w: ref Explore->Walk, wx, wy, wz: int):
	(int, int, int, int)
{
	if(s == nil || w == nil)
		return (-1, 0, 0, 0);
	cx := w.x * S + S / 2;
	cy := w.y * S + S / 2;
	relx := wx - cx;
	rely := wy - cy;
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
	if(depth < S / 8)
		return (-1, 0, 0, 0);
	sx := s.vw / 2 + lat * s.focal / depth;
	sy := s.horizon - (wz - S / 2) * s.focal / depth;
	scale := s.focal * S / (depth * 64);
	if(scale < 1)
		scale = 1;
	if(scale > 4)
		scale = 4;
	return (sx, sy, depth / S, scale);
}

isqrt(n: int): int
{
	if(n <= 0)
		return 0;
	x := n;
	y := (x + 1) / 2;
	while(y < x){
		x = y;
		y = (x + n / x) / 2;
	}
	return x;
}

masonry(m: ref Material->M): int
{
	if(m == nil)
		return 0;
	case m.pattern {
	"brick" or "stone" or "rivet" =>
		return 1;
	}
	return 0;
}

defaultmat(): ref Material->M
{
	return ref Material->M("fallback", "Fallback", "brick",
		int 16r6A6054FF, int 16r9A8C78FF, int 16r2A2622FF,
		6, 30, 210, 18, 17);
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

insertprop(l: list of ref Prop, p: ref Prop): list of ref Prop
{
	if(l == nil || p.depth >= (hd l).depth)
		return p :: l;
	return hd l :: insertprop(tl l, p);
}

props(s: ref Scene, w: ref Explore->Walk, npcid: string):
	list of ref Prop
{
	out: list of ref Prop;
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
			kind := "";
			case cell {
			'C' =>
				kind = "chest";
			'T' =>
				if(opened(w, index))
					kind = "chest-open";
				else
					kind = "chest";
			'>' =>
				if(w.f.outdoor)
					kind = "cave";
				else
					kind = "stairs";
			'H' =>
				kind = "town";
			'S' or 'I' =>
				kind = "shop";
			'R' =>
				kind = "inn";
			'G' =>
				kind = "road";
			'X' =>
				kind = "exit";
			'!' =>
				if(!cleared(w, index))
					kind = "guardian";
			'B' =>
				if(!w.state.bossdone)
					kind = "boss";
			'E' =>
				if(npcid != "")
					kind = "npc";
			}
			if(kind == "")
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
			out = insertprop(out, ref Prop(kind, depth, sx, sy, scale));
		}
	}
	return out;
}

torchworld(t: ref Room->Torch): (int, int)
{
	case t.face {
	0 =>
		return (t.x * S + S / 2, t.y * S + S / 10);
	1 =>
		return ((t.x + 1) * S - S / 10, t.y * S + S / 2);
	2 =>
		return (t.x * S + S / 2, (t.y + 1) * S - S / 10);
	3 =>
		return (t.x * S + S / 10, t.y * S + S / 2);
	}
	return (t.x * S + S / 2, t.y * S + S / 2);
}

lightsum(f: ref Explore->Floor, d: ref Room->Decor, hx, hy: int): (int, int)
{
	tsum := 0;
	for(tt := d.torches; tt != nil; tt = tl tt){
		t := hd tt;
		(tx, ty) := torchworld(t);
		dx := hx - tx;
		dy := hy - ty;
		dd := isqrt(dx*dx + dy*dy);
		r := f.lightrange * S;
		if(dd < r)
			tsum += f.lightpower * (r - dd) / r;
	}
	l := f.ambient + tsum;
	if(l < 0)
		l = 0;
	if(l > 255)
		l = 255;
	if(tsum > 255)
		tsum = 255;
	return (l, tsum);
}

scaleColor(c, f: int): int
{
	r := ((c >> 24) & 16rFF) * f / 255;
	g := ((c >> 16) & 16rFF) * f / 255;
	b := ((c >> 8) & 16rFF) * f / 255;
	return (r << 24) | (g << 16) | (b << 8) | 16rFF;
}

tintfor(f: ref Explore->Floor, tsum: int): int
{
	# Ambient carries the room's colour too; the torches only add
	# intensity.  A zero light colour falls back to neutral.
	lc := f.lightcolor;
	if(lc == 0)
		return int 16rFFFFFFFF;
	# Mix the room colour half-way to white so the material keeps its
	# own character instead of becoming a flat gel.
	r := (((lc >> 24) & 16rFF) + 255) / 2;
	g := (((lc >> 16) & 16rFF) + 255) / 2;
	b := (((lc >> 8) & 16rFF) + 255) / 2;
	return (r << 24) | (g << 16) | (b << 8) | 16rFF;
}

tintcolor(c, t: int): int
{
	r := ((c >> 24) & 16rFF) * ((t >> 24) & 16rFF) / 255;
	g := ((c >> 16) & 16rFF) * ((t >> 16) & 16rFF) / 255;
	b := ((c >> 8) & 16rFF) * ((t >> 8) & 16rFF) / 255;
	return (r << 24) | (g << 16) | (b << 8) | 16rFF;
}

drawprop(b: ref Draw9->Batch, p: ref Prop, x, y: int)
{
	cx := x + p.sx;
	by := y + p.y;
	s := p.scale;
	if(s < 1)
		s = 1;
	case p.kind {
	"chest" =>
		cw := 12 * s;
		ch := 7 * s;
		d9->rect(b, cx - cw/2, by - ch, cw, ch, CHEST_DARK);
		d9->rect(b, cx - cw/2, by - ch, cw, ch/2, CHEST_LID);
		d9->rect(b, cx - 2, by - ch/2 - 2, 4, 4, GOLD);
	"chest-open" =>
		cw := 12 * s;
		ch := 7 * s;
		d9->rect(b, cx - cw/2, by - ch, cw, ch, CHEST_DARK);
		d9->rect(b, cx - cw/2, by - ch - 3*s, cw, 3*s, CHEST_LID);
		d9->rect(b, cx - cw/2 + 2, by - ch + 2, cw - 4,
			ch/2, GOLD);
	"stairs" =>
		for(i := 0; i < 3; i++)
			d9->rect(b, cx - 8*s, by - (i+1)*3*s,
				16*s, 3*s, STAIR);
	"exit" =>
		cw := 12 * s;
		ch := 9 * s;
		d9->rect(b, cx - cw/2, by - ch, cw, ch,
			int 16r201810FF);
		d9->rect(b, cx - cw/2 - s, by - ch - s, cw + 2*s,
			s, int 16r9A7A40FF);
		d9->rect(b, cx - cw/4, by - ch/2, cw/2, ch/2,
			int 16rF0C060FF);
	"cave" =>
		cw := 14 * s;
		ch := 10 * s;
		d9->rect(b, cx - cw/2, by - ch, cw, ch,
			int 16r101010FF);
		d9->rect(b, cx - cw/2 - s, by - ch - s, cw + 2*s,
			s, int 16r5A5A60FF);
		d9->rect(b, cx - cw/3, by - ch/2, cw/3, ch/2,
			int 16r000000FF);
	"shop" or "inn" =>
		tw := 56 * s;
		th := 40 * s;
		body := int 16r6A4A2EFF;
		roof := int 16r9A4030FF;
		if(p.kind == "inn")
			roof = int 16r305080FF;
		d9->rect(b, cx - tw/2, by - th, tw, th, body);
		d9->rect(b, cx - tw/2 - 3*s, by - th, tw + 6*s,
			4*s, roof);
		d9->rect(b, cx - tw/2 - s, by - th - 4*s, tw + 2*s,
			3*s, roof);
		d9->rect(b, cx - tw/4, by - th - 7*s, tw/2,
			3*s, roof);
		d9->rect(b, cx - 6*s, by - 18*s, 12*s, 18*s,
			int 16r2A1A10FF);
		d9->rect(b, cx - tw/2 + 6*s, by - 26*s, 10*s,
			8*s, int 16rE8C070FF);
		d9->rect(b, cx + tw/2 - 16*s, by - 26*s, 10*s,
			8*s, int 16rE8C070FF);
		sign := "SHOP";
		if(p.kind == "inn")
			sign = "INN";
		ts := 1;
		if(s >= 2)
			ts = 2;
		sw := len sign * 6 * ts;
		d9->rect(b, cx - sw/2 - 3*s, by - th + 4*s,
			sw + 6*s, 9*s, int 16r241810FF);
		d9->text(b, cx - sw/2, by - th + 6*s, ts,
			int 16rF0D080FF, sign);
		# A lantern by the door and a crate at the corner.
		d9->rect(b, cx + tw/2 - 12*s, by - 20*s, 4*s,
			4*s, int 16rF0C060FF);
		d9->rect(b, cx - tw/2 + 4*s, by - 6*s, 6*s,
			6*s, int 16r4A3826FF);
	"road" =>
		tw := 20 * s;
		th := 22 * s;
		# A town gate: pillars, lintel, portcullis and a dark arch.
		d9->rect(b, cx - tw/2, by - th, tw, th,
			int 16r1A120CFF);
		d9->rect(b, cx - tw/2 - 3*s, by - th, 3*s, th,
			int 16r6A5038FF);
		d9->rect(b, cx + tw/2, by - th, 3*s, th,
			int 16r6A5038FF);
		d9->rect(b, cx - tw/2 - 4*s, by - th - 3*s,
			tw + 8*s, 3*s, int 16r8A6A48FF);
		for(g0 := 0; g0 < 3; g0++)
			d9->rect(b, cx - tw/2 + g0*tw/3, by - th - 5*s,
				tw/7, 2*s, int 16r8A6A48FF);
		for(g1 := 1; g1 < 4; g1++)
			d9->rect(b, cx - tw/2 + g1*tw/4, by - th,
				s, th, int 16r3A2A18FF);
		for(g2 := 1; g2 < 3; g2++)
			d9->rect(b, cx - tw/2, by - th + g2*th/3,
				tw, s, int 16r3A2A18FF);
		if(s >= 2)
			d9->text(b, cx - 12, by - th - 15, 1,
				int 16rF0D080FF, "GATE");
	"town" =>
		tw := 16 * s;
		th := 11 * s;
		d9->rect(b, cx - tw/2, by - th, tw, th,
			int 16r7A5636FF);
		d9->rect(b, cx - tw/2 - s, by - th, tw + 2*s,
			2*s, int 16r9A4030FF);
		d9->rect(b, cx - tw/2 + s, by - th + 2*s, tw - 2*s,
			s, int 16r5A3A24FF);
		d9->rect(b, cx - 2*s, by - 4*s, 4*s, 4*s,
			int 16r2A1A10FF);
		d9->line(b, cx - tw/2, by - th - 2*s, cx - tw/2,
			by - th, 2, int 16r9A4030FF);
	"guardian" =>
		w := 10 * s;
		h := 20 * s;
		d9->rect(b, cx - w/2, by - h, w, h, GUARD);
		d9->rect(b, cx - 3*s, by - h - 5*s, 6*s, 5*s, GUARD);
		d9->rect(b, cx - 2*s, by - h - 3*s, s, s, GUARD_EYE);
		d9->rect(b, cx + s, by - h - 3*s, s, s, GUARD_EYE);
	"boss" =>
		w := 16 * s;
		h := 26 * s;
		d9->rect(b, cx - w/2, by - h, w, h, BOSS);
		d9->rect(b, cx - 4*s, by - h - 6*s, 8*s, 6*s, BOSS);
		d9->rect(b, cx - 3*s, by - h - 4*s, 2*s, s, FLAME1);
		d9->rect(b, cx + s, by - h - 4*s, 2*s, s, FLAME1);
		d9->line(b, cx - w/2, by - h/2, cx - w, by - h/4, 1,
			GOLD);
	"npc" =>
		d9->rect(b, cx - 6*s, by - 14*s, 12*s, 14*s, NPC_CLOAK);
		d9->rect(b, cx - 4*s, by - 19*s, 8*s, 5*s, NPC_CLOAK);
		d9->rect(b, cx - 2*s, by - 18*s, 4*s, 3*s, NPC_FACE);
		d9->line(b, cx + 5*s, by - 16*s, cx + 7*s, by, 1,
			CHEST_LID);
	}
}

hash2(a, b, c: int): int
{
	x := a*73856093 ^ b*19349663 ^ c*83492791;
	x = x ^ (x >> 13);
	x = x * 1274126177;
	x = x ^ (x >> 16);
	return x & 16rFF;
}

pilaster(mx, my, u, seed: int): int
{
	if(hash2(mx, my, seed) % 6 != 0)
		return 0;
	return u > S * 2 / 5 && u < S * 3 / 5;
}

clamp(v, lo, hi: int): int
{
	if(v < lo)
		return lo;
	if(v > hi)
		return hi;
	return v;
}

drawtown(b: ref Draw9->Batch, x, y, w, h: int,
	walk: ref Explore->Walk, cat: ref Data->Catalog, ms: int)
{
	inits();
	if(b == nil || walk == nil || walk.f == nil || w < 1 || h < 1)
		return;
	f := walk.f;
	mat := datamod->findmaterial(cat, f.material);
	if(mat == nil)
		mat = defaultmat();
	s := scene(w, h, MAXDEPTH);
	tint0 := tintfor(f, 0);

	# Daylight sky.
	for(si := 0; si < 8; si++){
		y0 := y + s.horizon * si / 8;
		y1 := y + s.horizon * (si+1) / 8;
		r := 30 + si * 8;
		g := 52 + si * 12;
		bl := 96 + si * 20;
		d9->rect(b, x, y0, w, y1 - y0,
			(r << 24) | (g << 16) | (bl << 8) | 16rFF);
	}
	# Distant roofs and a low sun.
	for(ri := 0; ri < 8; ri++){
		bx := x + w * ri / 8;
		bw := w / 8 + 12;
		bh := 18 + hash2(f.roomseed, ri, 3) % 34;
		c := tintcolor(int 16r5A4A3AFF, tint0);
		d9->rect(b, bx, y + s.horizon - bh, bw, bh, c);
		d9->rect(b, bx - 2, y + s.horizon - bh - 5, bw + 4, 5,
			tintcolor(int 16r8A4030FF, tint0));
	}
	d9->rect(b, x + w*3/4, y + h/12, w/24, w/24,
		int 16rF0E0A0FF);

	# Cobbles in perspective.
	depths := array[7] of int;
	depths[0] = S / 2;
	depths[1] = S;
	depths[2] = 3 * S / 2;
	depths[3] = 2 * S;
	depths[4] = 3 * S;
	depths[5] = 4 * S;
	depths[6] = 6 * S;
	for(ddi := 0; ddi < 6; ddi++){
		d0 := depths[ddi];
		d1 := depths[ddi+1];
		fy0 := s.horizon + (S / 2) * s.focal / d0;
		fy1 := s.horizon + (S / 2) * s.focal / d1;
		if(fy0 > h)
			fy0 = h;
		if(fy1 < s.horizon)
			fy1 = s.horizon;
		if(fy0 <= fy1)
			continue;
		c := int 16r9A8E78FF;
		if(ddi % 2 == 0)
			c = int 16r8E826CFF;
		c = tintcolor(c, tint0);
		d9->rect(b, x, y + fy1, w, fy0 - fy1, c);
		for(pi := 0; pi < 10; pi++){
			hv := hash2(f.roomseed, ddi*17 + pi, 11);
			px := x + w*(hv % 97) / 97;
			py := y + fy1 + (fy0 - fy1)*((hv/3) % 91) / 91;
			pw := 5 + hv % 13;
			ph := 2 + hv % 4;
			pc := int 16r6E6452FF;
			if(hv % 3 == 0)
				pc = int 16rA89C84FF;
			d9->rect(b, px, py, pw, ph,
				tintcolor(pc, tint0));
		}
	}
	linecol := tintcolor(int 16r5A5044FF, tint0);
	for(ti := 1; ti < 7; ti++)
		d9->line(b, x + w/2, y + s.horizon, x + w * ti / 7,
			y + h, 1, linecol);
	for(hj := 1; hj < 6; hj++){
		yy := s.horizon + (h - s.horizon) * hj / 6;
		d9->line(b, x, y + yy, x + w, y + yy, 1, linecol);
	}

	# Street walls are building fronts, not dungeon stone.
	beam := tintcolor(int 16r3A2A18FF, tint0);
	roof := tintcolor(int 16r8A4030FF, tint0);
	win := int 16r2A2018FF;
	warm := int 16rE8C070FF;
	for(col := 0; col < s.cols; col++){
		ray := cast(walk, col, s);
		if(ray.cell == 0 || ray.dist <= 0)
			continue;
		(x0, top, sw, sh) := strip(s, ray.dist, col);
		if(sw <= 0)
			continue;
		bot := s.horizon + (S / 2) * s.focal / ray.dist;
		if(bot > h)
			bot = h;
		if(top < 0)
			top = 0;
		if(bot <= top)
			continue;
		th := bot - top;
		btop := top - th/2;
		if(btop < 0)
			btop = 0;
		th2 := bot - btop;
		for(k := 0; k < 3; k++){
			band := th2 * k / 3;
			bh := th2 / 3 + 1;
			c := materialimpl->colorflat(mat, ray.u,
				S * k / 3, f.roomseed, f.ambient);
			c = tintcolor(c, tint0);
			d9->rect(b, x + x0, y + btop + band, sw, bh, c);
		}
		d9->rect(b, x + x0, y + btop - 5, sw, 5, roof);
		d9->rect(b, x + x0, y + btop, sw, 2, beam);
		d9->rect(b, x + x0, y + btop + th2/2, sw, 1, beam);
		d9->rect(b, x + x0, y + bot - 7, sw, 7,
			int 16r4A3A2AFF);
		if(ray.u < 3 || ray.u > S - 3)
			d9->rect(b, x + x0, y + btop, 1, th2, beam);
		if(sw > 10 && th2 > 28){
			hv := (ray.mx*5 + ray.my*3) % 7;
			if(hv >= 2 && hv <= 5){
				ww := sw / 2;
				wh := th2 / 4;
				wx := x + x0 + sw / 4;
				wy := y + btop + th2 / 3;
				d9->rect(b, wx - 1, wy - 1, ww + 2, wh + 2,
					beam);
				d9->rect(b, wx, wy, ww, wh, win);
				d9->rect(b, wx + 1, wy + 1, ww - 2,
					wh - 2, warm);
			}else if(hv == 6){
				dw := sw / 3;
				dh := th2 / 3;
				d9->rect(b, x + x0 + sw/3, y + bot - dh,
					dw, dh, win);
				d9->rect(b, x + x0 + sw/3, y + bot - dh,
					dw, 2, beam);
			}
		}
	}
	for(pl := props(s, walk, ""); pl != nil; pl = tl pl)
		drawprop(b, hd pl, x, y);
}

drawoutdoor(b: ref Draw9->Batch, x, y, w, h: int,
	walk: ref Explore->Walk, cat: ref Data->Catalog, ms: int)
{
	inits();
	if(b == nil || walk == nil || walk.f == nil || w < 1 || h < 1)
		return;
	f := walk.f;
	treemat := datamod->findmaterial(cat, f.material);
	if(treemat == nil)
		treemat = defaultmat();
	ground := datamod->findmaterial(cat, "dirt");
	if(ground == nil)
		ground = defaultmat();
	s := scene(w, h, MAXDEPTH);
	tint0 := tintfor(f, 0);

	# Sky: deep blue overhead to pale at the horizon.
	for(si := 0; si < 8; si++){
		y0 := y + s.horizon * si / 8;
		y1 := y + s.horizon * (si+1) / 8;
		r := 24 + si * 8;
		g := 44 + si * 12;
		bl := 84 + si * 20;
		d9->rect(b, x, y0, w, y1 - y0,
			(r << 24) | (g << 16) | (bl << 8) | 16rFF);
	}
	# Distant mountains.
	for(mi := 0; mi < 4; mi++){
		mx := x + w * (12 + mi*24) / 100;
		mh := 24 + hash2(f.roomseed, mi, 9) % 48;
		base := y + s.horizon;
		for(k := 0; k < 5; k++){
			ww := mh * (5 - k) / 2;
			c := MOUNT;
			if(k < 2)
				c = MOUNT_L;
			d9->rect(b, mx - ww/2, base - (k+1)*mh/5,
				ww, mh/5 + 1, c);
		}
	}
	# Ground bands.
	depths := array[7] of int;
	depths[0] = S / 2;
	depths[1] = S;
	depths[2] = 3 * S / 2;
	depths[3] = 2 * S;
	depths[4] = 3 * S;
	depths[5] = 4 * S;
	depths[6] = 6 * S;
	for(ddi := 0; ddi < 6; ddi++){
		d0 := depths[ddi];
		d1 := depths[ddi+1];
		fy0 := s.horizon + (S / 2) * s.focal / d0;
		fy1 := s.horizon + (S / 2) * s.focal / d1;
		if(fy0 > h)
			fy0 = h;
		if(fy1 < s.horizon)
			fy1 = s.horizon;
		if(fy0 <= fy1)
			continue;
		mid := (d0 + d1) / 2;
		c := materialimpl->colorflat(ground, (mid*3) % S,
			(mid/2) % S, f.roomseed, f.ambient);
		c = tintcolor(c, tint0);
		d9->rect(b, x, y + fy1, w, fy0 - fy1, c);
	}
	linecol := tintcolor(materialimpl->colorflat(ground, 0, 0,
		f.roomseed, 50), tint0);
	for(ti := 1; ti < 7; ti++){
		lbx := x + w * ti / 7;
		d9->line(b, x + w/2, y + s.horizon, lbx, y + h, 1,
			linecol);
	}

	# Tree lines, ez-tree growth profile: each tree cell grows a
	# seeded silhouette - a tapered trunk, stratified branch
	# slots, and one leaf cluster per branch end - instead of two
	# flat colour bands.  A tree is shorter than the wall height,
	# so sky stays visible above the canopy.
	cols := s.cols;
	for(col := 0; col < cols; col++){
		ray := cast(walk, col, s);
		dist := ray.dist;
		if(ray.cell == 0 || dist <= 0)
			dist = s.maxdepth * S;
		(x0, top0, sw, sh0) := strip(s, dist, col);
		if(sw <= 0)
			continue;
		top := s.horizon - (45 * s.focal * S) / (100 * dist);
		bot := s.horizon + (5 * s.focal * S) / (10 * dist);
		if(top < 0)
			top = 0;
		if(bot > h)
			bot = h;
		if(bot <= top)
			continue;
		th := bot - top;
		seed := f.roomseed;
		u := ray.u;
		mid := top + th * 55 / 100;
		canopy := materialimpl->colorflat(treemat, ray.u, S/3,
			seed, f.ambient);
		under := materialimpl->colorflat(treemat, ray.u, 3*S/4,
			seed, f.ambient * 3 / 4);
		if(ray.side == 0){
			canopy = scaleColor(canopy, 220);
			under = scaleColor(under, 220);
		}
		canopy = tintcolor(canopy, tint0);
		under = tintcolor(under, tint0);
		trunkc := tintcolor(TRUNK, tint0);

		# Leaf clusters at stratified branch slots; the canopy
		# top follows the highest cluster covering this slice,
		# with a rounded dome falloff toward each cluster edge.
		ctop := top + th / 3;
		ctone := canopy;
		for(k := 0; k < 5; k++){
			ck := (k * 2 + 1) * S / 10 +
				(hash2(ray.mx + k, ray.my, seed) % 17 - 8);
			rk := S / 5 + hash2(ray.mx, ray.my + k, seed) % (S / 8 + 1);
			du := u - ck;
			if(du < 0)
				du = -du;
			if(du < rk){
				hk := top + hash2(ray.mx + k * 3, ray.my, seed) % (th / 5 + 1);
				ct := hk + (bot - hk) * du * du / (rk * rk) * 7 / 10;
				if(ct < ctop){
					ctop = ct;
					if(hash2(ray.mx, ray.my + k * 7, seed) % 2 == 0)
						ctone = under;
					else
						ctone = canopy;
				}
			}
		}
		if(ctop < top)
			ctop = top;
		# Canopy body, with occasional sky gaps between clusters.
		gap := hash2(ray.mx * 3 + u / (S / 16 + 1), ray.my, seed) % 11 == 0;
		if(!gap && mid > ctop)
			d9->rect(b, x + x0, y + ctop, sw, mid - ctop, ctone);
		if(bot > mid)
			d9->rect(b, x + x0, y + mid, sw, bot - mid, under);
		# Branch bars running from the trunk out to each cluster.
		for(bk := 0; bk < 5; bk++){
			ck := (bk * 2 + 1) * S / 10 +
				(hash2(ray.mx + bk, ray.my, seed) % 17 - 8);
			span := ck - S / 2;
			if(span < 0)
				span = -span;
			if(span < 8)
				continue;
			rel := u - S / 2;
			if(rel < 0)
				rel = -rel;
			if(rel > span)
				continue;
			hk := top + hash2(ray.mx + bk * 3, ray.my, seed) % (th / 5 + 1);
			yb := mid - (mid - hk) * rel / span;
			bh := th / 60 + 1;
			if(yb > ctop && yb < bot)
				d9->rect(b, x + x0, y + yb, sw, bh, trunkc);
		}
		# Tapered trunk: wide at the ground, narrow at the canopy.
		tc := S / 2 + (hash2(ray.mx, ray.my, seed) % 21 - 10);
		dt := u - tc;
		if(dt < 0)
			dt = -dt;
		if(dt <= S / 22 && bot > mid)
			d9->rect(b, x + x0, y + mid, sw, bot - mid, trunkc);
		if(dt <= S / 13){
			mtop := mid - th / 10;
			if(bot > mtop)
				d9->rect(b, x + x0, y + mtop, sw, bot - mtop, trunkc);
		}
	}

	for(pl := props(s, walk, ""); pl != nil; pl = tl pl)
		drawprop(b, hd pl, x, y);
	for(di := 0; di < 12; di++){
		(dx, dy, a) := roomimpl->dustpos(f.roomseed, di, ms, w, h);
		if(dx < 0 || dy < 0 || dx >= w || dy >= h)
			continue;
		c := 60 + a / 4;
		d9->rect(b, x + dx, y + dy, 1, 1,
			(c << 24) | (c << 16) | (c << 8) | 16rFF);
	}
}

draw(b: ref Draw9->Batch, x, y, w, h: int, walk: ref Explore->Walk,
	cat: ref Data->Catalog, ms: int)
{
	inits();
	if(b == nil || walk == nil || walk.f == nil || w < 1 || h < 1)
		return;
	f := walk.f;
	if(f.id == "town"){
		drawtown(b, x, y, w, h, walk, cat, ms);
		return;
	}
	if(f.outdoor){
		drawoutdoor(b, x, y, w, h, walk, cat, ms);
		return;
	}
	mat := datamod->findmaterial(cat, f.material);
	if(mat == nil)
		mat = defaultmat();
	dec := roomimpl->generate(f, f.roomseed);
	doormat := datamod->findmaterial(cat, "plank");
	if(doormat == nil)
		doormat = mat;
	s := scene(w, h, MAXDEPTH);
	tint0 := tintfor(f, 0);
	# Depth bands, not screen bands: near tiles are taller.
	depths := array[7] of int;
	depths[0] = S / 2;
	depths[1] = S;
	depths[2] = 3 * S / 2;
	depths[3] = 2 * S;
	depths[4] = 3 * S;
	depths[5] = 4 * S;
	depths[6] = 6 * S;
	for(ddi := 0; ddi < 6; ddi++){
		d0 := depths[ddi];
		d1 := depths[ddi+1];
		mid := (d0 + d1) / 2;
		hx := walk.x * S + S / 2;
		hy := walk.y * S + S / 2;
		case walk.facing {
		Explore->NORTH =>	hy -= mid;
		Explore->EAST =>	hx += mid;
		Explore->SOUTH =>	hy += mid;
		Explore->WEST =>	hx -= mid;
		}
		(dlum, dtsum) := lightsum(f, dec, hx, hy);
		u := (mid * 3) % S;
		v := (mid / 2) % S;
		# Ceiling.
		cy0 := s.horizon - (S / 2) * s.focal / d0;
		cy1 := s.horizon - (S / 2) * s.focal / d1;
		if(cy0 < 0)
			cy0 = 0;
		if(cy1 > s.horizon)
			cy1 = s.horizon;
		if(cy1 > cy0){
			dc := materialimpl->colorflat(mat, u, v, f.roomseed,
				dlum * 6 / 10);
			dc = tintcolor(dc, tint0);
			d9->rect(b, x, y + cy0, w, cy1 - cy0, dc);
		}
		# Floor.
		fy0 := s.horizon + (S / 2) * s.focal / d0;
		fy1 := s.horizon + (S / 2) * s.focal / d1;
		if(fy0 > h)
			fy0 = h;
		if(fy1 < s.horizon)
			fy1 = s.horizon;
		if(fy0 > fy1){
			dc := materialimpl->colorflat(mat, u, v, f.roomseed, dlum);
			dc = tintcolor(dc, tint0);
			d9->rect(b, x, y + fy1, w, fy0 - fy1, dc);
		}
	}
	# Perspective tile lines.  Walls draw over them.
	linecol := tintcolor(materialimpl->colorflat(mat, 0, 0, f.roomseed, 34),
		tint0);
	for(ti := 1; ti < 7; ti++){
		lbx := x + w * ti / 7;
		d9->line(b, x + w/2, y + s.horizon, lbx, y + h, 1, linecol);
	}
	for(tj := 1; tj < 4; tj++){
		lbx := x + w * tj / 4;
		d9->line(b, x + w/2, y + s.horizon, lbx, y, 1, linecol);
	}
	for(ddi = 1; ddi < 6; ddi++){
		yy := s.horizon + (S / 2) * s.focal / depths[ddi];
		if(yy < s.horizon || yy >= h)
			continue;
		d9->rect(b, x, y + yy, w, 1, linecol);
		yc := s.horizon - (S / 2) * s.focal / depths[ddi];
		if(yc >= 0 && yc < s.horizon)
			d9->rect(b, x, y + yc, w, 1, linecol);
	}
	cols := s.cols;
	us := array[cols] of int;
	lums := array[cols] of int;
	x0s := array[cols] of int;
	sws := array[cols] of int;
	tops := array[cols] of int;
	shs := array[cols] of int;
	rws := array[cols] of int;
	tints := array[cols] of int;
	rcells := array[cols] of int;
	mxs := array[cols] of int;
	mys := array[cols] of int;
	for(col := 0; col < cols; col++){
		ray := cast(walk, col, s);
		dist := ray.dist;
		if(ray.cell == 0 || dist <= 0)
			dist = s.maxdepth * S;
		hx := ray.mx * S + S / 2;
		hy := ray.my * S + S / 2;
		(lum, tsum) := lightsum(f, dec, hx, hy);
		tint := tintfor(f, tsum);
		fogf := dist * f.fog * 4 / (s.maxdepth * S);
		if(fogf < 0)
			fogf = 0;
		if(fogf > 230)
			fogf = 230;
		lum = lum * (255 - fogf) / 255;
		(x0, top, sw, sh) := strip(s, dist, col);
		rr := mat.scale;
		if(rr < 1)
			rr = 1;
		if(rr > 4)
			rr = 4;
		if(sh < rr * 2)
			rr = 1;
		us[col] = ray.u;
		lums[col] = lum;
		x0s[col] = x0;
		sws[col] = sw;
		tops[col] = top;
		shs[col] = sh;
		rws[col] = rr;
		tints[col] = tint;
		rcells[col] = ray.cell;
		mxs[col] = ray.mx;
		mys[col] = ray.my;
	}
	maxrows := mat.scale;
	if(maxrows < 1)
		maxrows = 1;
	if(maxrows > 4)
		maxrows = 4;
	for(r := 0; r < maxrows; r++){
		runx := -1;
		runw := 0;
		runy := 0;
		runh := 0;
		runcol := 0;
		runu := 0;
		runlum := 0;
		runtint := 0;
		for(col = 0; col < cols; col++){
			rows := rws[col];
			sw := sws[col];
			sh := shs[col];
			if(rows < 1 || sw <= 0 || sh <= 0 || r >= rows)
				continue;
			bh := sh / rows;
			if(bh < 1)
				bh = 1;
			y0 := tops[col] + r * bh;
			y1 := y0 + bh;
			if(r == rows - 1)
				y1 = tops[col] + sh;
			if(y1 <= y0)
				continue;
			v := (r * S + S / 2) / rows;
			dm := mat;
			if(rcells[col] == '+')
				dm = doormat;
			colr := materialimpl->color(dm, us[col], v,
				f.roomseed, lums[col]);
			colr = tintcolor(colr, tints[col]);
			if(rcells[col] == '+' && (r == 0 ||
				us[col] < S / 14 || us[col] > S - S / 14)){
				colr = materialimpl->colorflat(dm, us[col], 0,
					f.roomseed, lums[col] / 2);
				colr = tintcolor(colr, tints[col]);
			}else if(rcells[col] != '+' && pilaster(mxs[col],
				mys[col], us[col], f.roomseed)){
				colr = materialimpl->colorflat(dm, us[col], S / 2,
					f.roomseed, clamp(lums[col] + 40, 0, 255));
				colr = tintcolor(colr, tints[col]);
			}
			x0 := x0s[col];
			if(runx >= 0 && colr == runcol && y0 == runy &&
				y1 - y0 == runh && x0 == runx + runw){
				runw += sw;
				continue;
			}
			if(runx >= 0){
				d9->rect(b, x + runx, y + runy, runw, runh,
					runcol);
				if(r > 0 && runw > 2 && masonry(mat)){
					mc := materialimpl->color(mat, runu, 0,
						f.roomseed, runlum);
					mc = tintcolor(mc, runtint);
					d9->rect(b, x + runx, y + runy, runw,
						1, mc);
				}
			}
			runx = x0;
			runw = sw;
			runy = y0;
			runh = y1 - y0;
			runcol = colr;
			runu = us[col];
			runlum = lums[col];
			runtint = tints[col];
		}
		if(runx >= 0){
			d9->rect(b, x + runx, y + runy, runw, runh, runcol);
			if(r > 0 && runw > 2 && masonry(mat)){
				mc := materialimpl->color(mat, runu, 0,
					f.roomseed, runlum);
				mc = tintcolor(mc, runtint);
				d9->rect(b, x + runx, y + runy, runw, 1, mc);
			}
		}
	}
	d9->rect(b, x, y + s.horizon, w, 1, BG);

	# Ceiling beams from the room generator.
	for(bl := dec.beams; bl != nil; bl = tl bl){
		bm := hd bl;
		(bx, by, depth, scale) := projectpoint(s, walk,
			bm.x * S + S / 2, bm.y * S + S / 2, S * 95 / 100);
		if(depth <= 0 || depth > s.maxdepth)
			continue;
		if(bx < -w || bx > 2*w)
			continue;
		col := bx * s.cols / s.vw;
		if(col >= 0 && col < s.cols){
			ray := cast(walk, col, s);
			if(ray.dist > 0 && ray.dist < depth * S - S / 2)
				continue;
		}
		bw := s.focal / depth;
		if(bw < 4)
			bw = 4;
		bh := scale * 2;
		if(bh < 2)
			bh = 2;
		d9->rect(b, x + bx - bw/2, y + by, bw, bh, BEAM);
		d9->rect(b, x + bx - bw/2, y + by, bw, 1, BEAM_HI);
	}

	# Floor props, far to near.
	for(pl := props(s, walk, ""); pl != nil; pl = tl pl)
		drawprop(b, hd pl, x, y);

	# Torches: bracket, glow, flame.
	for(tt := dec.torches; tt != nil; tt = tl tt){
		t := hd tt;
		(tx, ty) := torchworld(t);
		(sx, sy, depth, scale) := projectpoint(s, walk, tx, ty,
			S * 7 / 10);
		if(depth <= 0)
			continue;
		if(sx < -40 || sx > w + 40)
			continue;
		col := sx * s.cols / s.vw;
		if(col >= 0 && col < s.cols){
			ray := cast(walk, col, s);
			if(ray.dist > 0 && ray.dist < depth * S - S / 2)
				continue;
		}
		fl := roomimpl->flicker(t.seed, ms);
		lc := f.lightcolor;
		if(lc == 0)
			lc = int 16rFFB46AFF;
		fw := 2 * scale + fl / 24;
		if(fw < 2)
			fw = 2;
		fh := 4 * scale + fl / 12;
		if(fh < 3)
			fh = 3;
		d9->rect(b, x + sx - 2, y + sy, 4, fh / 2, BRACKET);
		d9->rect(b, x + sx - fw, y + sy - 2*fh, 2*fw, 2*fh,
			scaleColor(lc, 45));
		d9->rect(b, x + sx - fw/2, y + sy - fh, fw, fh,
			scaleColor(lc, 120));
		d9->rect(b, x + sx - fw/3, y + sy - fh*2/3, 2*fw/3,
			fh*2/3, scaleColor(lc, 190));
		d9->rect(b, x + sx - fw/4, y + sy - fh/2, fw/2, fh/2,
			scaleColor(lc, 255));
	}

	# Dust motes.
	for(di := 0; di < dec.dustcount; di++){
		(dx, dy, a) := roomimpl->dustpos(dec.dustseed, di, ms, w, h);
		if(dx < 0 || dy < 0 || dx >= w || dy >= h)
			continue;
		c := 40 + a / 3;
		d9->rect(b, x + dx, y + dy, 1, 1,
			(c << 24) | (c << 16) | (c << 8) | 16rFF);
	}
}

max(a, b: int): int
{
	if(a > b)
		return a;
	return b;
}

min(a, b: int): int
{
	if(a < b)
		return a;
	return b;
}

# Where the automap's cells go: the size of one, and the corner of the first.
mapgrid(x, y, w, h: int, walk: ref Explore->Walk): (int, int, int, int, int)
{
	rows := len walk.rows;
	cols := 0;
	for(i := 0; i < rows; i++)
		if(len walk.rows[i] > cols)
			cols = len walk.rows[i];
	if(rows < 1 || cols < 1)
		return (0, 0, 0, 0, 0);
	cell := w / cols;
	if(cell > h / rows)
		cell = h / rows;
	if(cell < 2)
		cell = 2;
	return (cell, x + (w - cell * cols) / 2, y + (h - cell * rows) / 2, cols, rows);
}

mapcells(b: ref Draw9->Batch, cell, mx, my: int, walk: ref Explore->Walk, x0, y0, x1, y1: int)
{
	for(yy := max(0, y0); yy <= y1 && yy < len walk.rows; yy++)
		for(xx := max(0, x0); xx <= x1 && xx < len walk.rows[yy]; xx++){
			c := walk.state.seen[yy][xx];
			if(c == ' ')
				continue;
			colr := MAPFLOOR;
			case c {
			'#' or '~' or 'O' =>
				colr = MAPWALL;
			'+' or '=' or 'D' or '1' to '4' =>
				colr = MAPDOOR;
			'o' =>
				colr = int 16r26304AFF;	# a hall below
			'(' or ')' =>
				colr = int 16rFF9A3CFF;	# a ladder to another level
			'r' =>
				colr = int 16r9A8CC8FF;	# a gallery overhead
			'K' =>
				colr = int 16rFFF08AFF;	# the town board
			'F' =>
				colr = int 16r4CC8F0FF;
			'^' or 'Z' =>
				colr = int 16rD84A38FF;
			'>' or '<' or 'T' or '!' or 'B' or 'H' or 'X' or 'C' or 'S' or 'R' or 'G' or 'A' or 'J' or 'M' or 'Q' or 'h' or 'g' or 'v' or 'b' or 'I' =>
				colr = MAPFEAT;
			}
			d9->rect(b, mx + xx*cell, my + yy*cell,
				cell, cell, colr);
		}
}

# How far the party's mark reaches from the middle of its cell.
markreach(cell: int): int
{
	return max(5, cell / 2);
}

# The party on the map: a small green triangle that points where it faces,
# with a dark edge to stand out on any cell.
mapmark(b: ref Draw9->Batch, cell, mx, my: int, walk: ref Explore->Walk)
{
	# In the dark the party does not know where on the map it is.
	if(walk.y < len walk.rows && walk.x < len walk.rows[walk.y] &&
		walk.rows[walk.y][walk.x] == ',')
		return;
	cx := mx + walk.x * cell + cell / 2;
	cy := my + walk.y * cell + cell / 2;
	far := markreach(cell);
	for(pass := 0; pass < 2; pass++){
		r := far - pass;
		colr := BG;
		if(pass == 1)
			colr = MAPPARTY;
		for(i := 0; i <= 2 * r; i++){
			# i along it from the point, half as wide each side
			side := (i * (r * 4 / 5) + r) / (2 * r);
			case walk.facing {
			Explore->NORTH =>	d9->rect(b, cx - side, cy - r + i, 2 * side + 1, 1, colr);
			Explore->SOUTH =>	d9->rect(b, cx - side, cy + r - i, 2 * side + 1, 1, colr);
			Explore->EAST =>	d9->rect(b, cx + r - i, cy - side, 1, 2 * side + 1, colr);
			* =>	d9->rect(b, cx - r + i, cy - side, 1, 2 * side + 1, colr);
			}
		}
	}
}

# The map shows the level the party is on, and no other.
onelevel(w: ref Explore->Walk): ref Explore->Walk
{
	if(w.f == nil || len w.f.levels < 2)
		return w;
	l := w.f.levels[exploremod->level(w.f, w.x, w.y) - 1];
	rows := array[l.h] of string;
	seen := array[l.h] of string;
	for(y := 0; y < l.h; y++){
		rows[y] = w.rows[l.y + y][l.x:l.x + l.w];
		seen[y] = w.state.seen[l.y + y][l.x:l.x + l.w];
	}
	st := ref *w.state;
	st.seen = seen;
	return ref Explore->Walk(w.f, rows, w.x - l.x, w.y - l.y, w.facing, st, w.steps, w.calm);
}

automap(b: ref Draw9->Batch, x, y, w, h: int, walk: ref Explore->Walk)
{
	inits();
	if(b == nil || walk == nil || w < 4 || h < 4)
		return;
	walk = onelevel(walk);
	(cell, mx, my, cols, rows) := mapgrid(x, y, w, h, walk);
	if(cell == 0)
		return;
	d9->rect(b, mx, my, cell * cols, cell * rows, MAPBG);
	mapcells(b, cell, mx, my, walk, 0, 0, cols - 1, rows - 1);
	mapmark(b, cell, mx, my, walk);
}

# The party has turned where it stands: its mark, and the cells under it.
automapturn(b: ref Draw9->Batch, x, y, w, h: int, walk: ref Explore->Walk)
{
	inits();
	if(b == nil || walk == nil || w < 4 || h < 4)
		return;
	walk = onelevel(walk);
	(cell, mx, my, cols, rows) := mapgrid(x, y, w, h, walk);
	if(cell == 0)
		return;
	n := (markreach(cell) + cell - 1) / cell;
	x0 := max(0, walk.x - n);
	y0 := max(0, walk.y - n);
	x1 := min(cols - 1, walk.x + n);
	y1 := min(rows - 1, walk.y + n);
	d9->rect(b, mx + x0 * cell, my + y0 * cell, (x1 - x0 + 1) * cell, (y1 - y0 + 1) * cell, MAPBG);
	mapcells(b, cell, mx, my, walk, x0, y0, x1, y1);
	mapmark(b, cell, mx, my, walk);
}
