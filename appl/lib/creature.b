implement Creature;

include "creature.m";

d9: Draw9;

BEAST:		con int 16r6A5040FF;
BEAST_L:	con int 16r9A7A60FF;
EYE:		con int 16rE0C040FF;
FLYER:		con int 16r8A90B0FF;
WING:		con int 16rB0B8D0FF;
GLOW:		con int 16rD0E0FFFF;
EEL:		con int 16r3A6A70FF;
EEL_L:		con int 16r5A9AA0FF;
PILGRIM:	con int 16r5A4A6AFF;
HOOD:		con int 16r3A3048FF;
FACE:		con int 16rD0C0A0FF;
SENTINEL:	con int 16r5A5E66FF;
SENT_L:		con int 16r8A8E96FF;
VISOR:		con int 16rC05040FF;
WARDEN:		con int 16r4A2028FF;
WARD_L:		con int 16r7A3038FF;
EMBER:		con int 16rF08040FF;

inits()
{
	if(d9 == nil)
		d9 = load Draw9 Draw9->PATH;
}

hash(a, b: int): int
{
	x := a*73856093 ^ b*19349663;
	x = x ^ (x >> 13);
	x = x * 1274126177;
	x = x ^ (x >> 16);
	return x & 16rFF;
}

min(a, b: int): int
{
	if(a < b)
		return a;
	return b;
}

draw(b: ref Draw9->Batch, x, y, w, h: int, shape: string, seed, ms: int)
{
	inits();
	if(b == nil || w < 8 || h < 8)
		return;
	cx := x + w/2;
	base := y + h - 2;
	s := h / 4;
	if(s < 3)
		s = 3;
	if(s > w / 6)
		s = w / 6;
	if(s < 2)
		s = 2;
	bob := (ms / 180) % 4;
	if(bob > 1)
		bob = 3 - bob;

	case shape {
	"flyer" =>
		bw := 2 * s;
		bh := 3 * s;
		by := base - bh - bob * s / 3;
		d9->rect(b, cx - 2*bw, base - 3, 4*bw, 3,
			int 16r1A120CFF);
		flap := (ms / 150) % 2;
		wy := by - s/2;
		if(flap == 1)
			wy = by + s/2;
		d9->rect(b, cx - 2*bw, wy, bw, s, WING);
		d9->rect(b, cx + bw, wy, bw, s, WING);
		d9->rect(b, cx - 2*bw, wy, bw, s/3, GLOW);
		d9->rect(b, cx + bw, wy, bw, s/3, GLOW);
		d9->line(b, cx - bw/2, wy + s/2, cx - 2*bw, wy, 1, FLYER);
		d9->line(b, cx + bw/2, wy + s/2, cx + 2*bw, wy, 1, FLYER);
		d9->rect(b, cx - bw/2, by, bw, bh, FLYER);
		d9->rect(b, cx - bw/2, by + bh/3, bw, 2, GLOW);
		d9->rect(b, cx - bw/2, by + 2*bh/3, bw, 2, GLOW);
		d9->rect(b, cx - s/2, by - s/2, s, s, FLYER);
		d9->rect(b, cx - s/2, by - s/2, s/3, s/3, EYE);
		d9->rect(b, cx + s/6, by - s/2, s/3, s/3, EYE);
		d9->line(b, cx - s/2, by - s/2, cx - s, by - s, 1, WING);
		d9->line(b, cx + s/2, by - s/2, cx + s, by - s, 1, WING);
	"eel" =>
		n := 5;
		sw := s * 2;
		for(i := 0; i < n; i++){
			dy := (i % 2) * s / 2 - bob * s / 3;
			col := EEL;
			if(i % 2 == 0)
				col = EEL_L;
			d9->rect(b, cx - n*sw/2 + i*sw, base - s - dy,
				sw - 1, s, col);
		}
		d9->rect(b, cx + n*sw/2 - sw/2, base - s - s/2 - bob*s/3,
			sw, s/2, EEL);
		d9->rect(b, cx + n*sw/2 - s/4, base - s - s/4,
			s/3, s/3, EYE);
		d9->line(b, cx - n*sw/2, base - s/2, cx - n*sw/2 - s,
			base - s/2 - bob, 2, EEL);
	"pilgrim" =>
		hh := 4 * s;
		top := base - hh;
		for(i := 0; i < 4; i++){
			ww := 4*s - i*s/2;
			d9->rect(b, cx - ww/2, base - (i+1)*s,
				ww, s, PILGRIM);
		}
		d9->rect(b, cx - s, top - s/2 + bob, 2*s, s, HOOD);
		d9->rect(b, cx - s/2, top - s/2 + bob, s, s/2, FACE);
		d9->line(b, cx + 3*s, base, cx + 3*s, top - s/2 + bob,
			2, HOOD);
	"sentinel" =>
		hh := 4 * s;
		top := base - hh + bob;
		d9->rect(b, cx - 2*s, base - s, s, s, SENTINEL);
		d9->rect(b, cx + s, base - s, s, s, SENTINEL);
		d9->rect(b, cx - 3*s/2, top + s, 3*s, 2*s, SENTINEL);
		d9->rect(b, cx - 3*s/2, top + s, 3*s, s/3, SENT_L);
		d9->rect(b, cx - s, top, 2*s, s, SENT_L);
		d9->rect(b, cx - s/2, top + s/3, s, s/3, VISOR);
		d9->line(b, cx + 2*s, base, cx + 2*s, top + s/2, 2, SENT_L);
		d9->line(b, cx + 2*s, top + s/2, cx + 3*s, top, 2, SENT_L);
	"warden" =>
		hh := 5 * s;
		top := base - hh + bob;
		for(i := 0; i < 3; i++){
			ww := 5*s - i*s;
			d9->rect(b, cx - ww/2, base - (i+1)*2*s/3,
				ww, 2*s/3, WARDEN);
		}
		d9->rect(b, cx - 3*s/2, top, 3*s, 2*s, WARDEN);
		d9->rect(b, cx - 3*s/2, top, 3*s, s/3, WARD_L);
		d9->rect(b, cx - s, top - s/2, 2*s, s, WARDEN);
		d9->rect(b, cx - s/2, top, s/3, s/3, EMBER);
		d9->rect(b, cx + s/4, top, s/3, s/3, EMBER);
		d9->line(b, cx - s, top - s/2, cx - 2*s, top - 2*s, 2,
			WARD_L);
		d9->line(b, cx + s, top - s/2, cx + 2*s, top - 2*s, 2,
			WARD_L);
		d9->line(b, cx - 3*s/2, top + s, cx - 4*s, base, 3, WARD_L);
	* =>
		bw := 4 * s;
		bh := 3 * s;
		by := base - bh - s - bob * s / 3;
		d9->rect(b, cx - bw/2 - s/2, base - 3, bw + s, 3,
			int 16r1A120CFF);
		for(k := 0; k < 4; k++){
			lx := cx - bw/2 + k*(bw/4) + s/3;
			d9->rect(b, lx, base - s, s/2, s - 3, BEAST);
			d9->rect(b, lx, base - 4, s/2, 3, BEAST_L);
		}
		d9->rect(b, cx - bw/2, by, bw, bh, BEAST);
		d9->rect(b, cx - bw/2, by, bw, s/2, BEAST_L);
		d9->rect(b, cx - bw/2, by + bh - s/3, bw, s/3,
			int 16r4A3428FF);
		for(k = 1; k < 4; k++)
			d9->rect(b, cx - bw/2 + k*bw/4, by + s/3,
				s/6, bh - s/3, int 16r5A4030FF);
		hx := cx + bw/2 - s/2;
		d9->rect(b, hx, by + bh/3, 2*s, s, BEAST);
		d9->rect(b, hx, by + bh/3, 2*s, s/3, BEAST_L);
		d9->rect(b, hx + 2*s, by + bh/2, s, s/2, BEAST_L);
		d9->rect(b, hx + 2*s + s/2, by + bh/2, s/4, s/4,
			int 16r1A120CFF);
		d9->rect(b, hx + s/2, by + bh/3 + s/4, s/4, s/4, EYE);
		d9->rect(b, hx, by + bh/3 - s/3, s/2, s/2, BEAST_L);
		d9->line(b, cx - bw/2, by + bh/2, cx - bw/2 - s,
			by + bh/2 - s/2, 2, BEAST);
		d9->line(b, cx - bw/2 - s, by + bh/2 - s/2,
			cx - bw/2 - 2*s, by + bh/2, 2, BEAST_L);
		for(k3 := 0; k3 < 3; k3++)
			d9->rect(b, cx - bw/2 + k3*bw/3, by - s/3,
				s/2, s/3, BEAST_L);
	}
}
