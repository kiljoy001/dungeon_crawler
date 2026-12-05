implement Material;

include "sys.m";
	sys: Sys;

include "vtab.m";
	vtab: Vtab;

include "material.m";

inits()
{
	if(sys == nil)
		sys = load Sys Sys->PATH;
	if(vtab == nil)
		vtab = load Vtab Vtab->PATH;
}

appendm(l: list of ref M, m: ref M): list of ref M
{
	if(l == nil)
		return m :: nil;
	return hd l :: appendm(tl l, m);
}

clamp(v, lo, hi: int): int
{
	if(v < lo)
		return lo;
	if(v > hi)
		return hi;
	return v;
}

hascol(t: ref Vtab->Tab, c: string): int
{
	for(cl := t.cols; cl != nil; cl = tl cl)
		if(hd cl == c)
			return 1;
	return 0;
}

hexval(c: int): int
{
	if(c >= '0' && c <= '9')
		return c - '0';
	if(c >= 'a' && c <= 'f')
		return c - 'a' + 10;
	if(c >= 'A' && c <= 'F')
		return c - 'A' + 10;
	return -1;
}

parsecolor(s: string): (int, int)
{
	if(len s != 8)
		return (0, 0);
	v := 0;
	for(i := 0; i < 8; i++){
		h := hexval(int s[i]);
		if(h < 0)
			return (0, 0);
		v = (v << 4) | h;
	}
	return (v, 1);
}

num(s: string): (int, int)
{
	if(len s == 0)
		return (0, 0);
	v := 0;
	for(i := 0; i < len s; i++){
		c := int s[i];
		if(c < '0' || c > '9')
			return (0, 0);
		v = v * 10 + (c - '0');
	}
	return (v, 1);
}

patternok(p: string): int
{
	case p {
	"brick" or "stone" or "plank" or "rivet" or "wave" or "lava" =>
		return 1;
	}
	return 0;
}

parse(text: string): (list of ref M, string)
{
	inits();
	if(sys == nil || vtab == nil)
		return (nil, "materials: cannot load Sys or Vtab");
	t := vtab->parse(text);
	if(t == nil)
		return (nil, "materials: no schema");
	if(t.schema != "material")
		return (nil, "materials: wrong schema");
	cols := "id" :: "name" :: "pattern" :: "base" :: "light" ::
		"dark" :: "scale" :: "wear" :: "rough" :: "spec" ::
		"seed" :: nil;
	for(cl := cols; cl != nil; cl = tl cl)
		if(!hascol(t, hd cl))
			return (nil, "materials: missing column "+hd cl);
	out: list of ref M;
	seen: list of string;
	for(el := t.entries; el != nil; el = tl el){
		e := hd el;
		id := vtab->get(e, "id");
		if(id == "")
			return (nil, "material with empty id");
		for(sl := seen; sl != nil; sl = tl sl)
			if(hd sl == id)
				return (nil, "duplicate material id "+id);
		seen = id :: seen;
		pattern := vtab->get(e, "pattern");
		if(!patternok(pattern))
			return (nil, "material "+id+": bad pattern "+pattern);
		(base, bok) := parsecolor(vtab->get(e, "base"));
		(light, lok) := parsecolor(vtab->get(e, "light"));
		(dark, dok) := parsecolor(vtab->get(e, "dark"));
		if(!bok || !lok || !dok)
			return (nil, "material "+id+": bad colour");
		(scale, sok) := num(vtab->get(e, "scale"));
		(wear, wok) := num(vtab->get(e, "wear"));
		(rough, rok) := num(vtab->get(e, "rough"));
		(spec, pok) := num(vtab->get(e, "spec"));
		(seed, eok) := num(vtab->get(e, "seed"));
		if(!sok || !wok || !rok || !pok || !eok)
			return (nil, "material "+id+": bad number");
		if(scale < 2 || scale > 16)
			return (nil, "material "+id+": scale out of range");
		if(wear > 100)
			return (nil, "material "+id+": wear out of range");
		if(rough > 255 || spec > 255)
			return (nil, "material "+id+": rough/spec out of range");
		name := vtab->get(e, "name");
		if(name == "")
			name = id;
		out = appendm(out, ref M(id, name, pattern, base, light, dark,
			scale, wear, rough, spec, seed));
	}
	return (out, nil);
}

find(l: list of ref M, id: string): ref M
{
	for(; l != nil; l = tl l)
		if((hd l).id == id)
			return hd l;
	return nil;
}

hash(a, b, c: int): int
{
	x := a*73856093 ^ b*19349663 ^ c*83492791;
	x = x ^ (x >> 13);
	x = x * 1274126177;
	x = x ^ (x >> 16);
	return x & 16rFF;
}

height(m: ref M, u, v, seed: int): int
{
	if(m == nil)
		return 128;
	if(u < 0) u = 0;
	if(u >= S) u = S - 1;
	if(v < 0) v = 0;
	if(v >= S) v = S - 1;
	s := m.scale;
	if(s < 2)
		s = 2;
	sd := seed + m.seed;
	case m.pattern {
	"brick" =>
		row := v * s / S;
		cols := s * 2;
		off := 0;
		if(row % 2 != 0)
			off = S / (cols * 2);
		uu := ((u + off) * cols) % S;
		vv := (v * s) % S;
		if(uu < S / 32 || vv < S / 24)
			return 32 + hash(row, uu, sd) % 20;
		return 148 + hash(row, ((u + off) * cols) / S,
			sd + m.wear*7) % 72;
	"stone" =>
		cu := (u * s) / S;
		cv := (v * s) / S;
		uu := (u * s) % S;
		vv := (v * s) % S;
		if(uu < S / 24 || vv < S / 24)
			return 28 + hash(cu, cv, sd) % 24;
		return 118 + hash(cu, cv, sd) % 104;
	"plank" =>
		uu := (u * s) % S;
		grain := hash(u / 8, v / 24, sd) % 60;
		if(uu < S / 20)
			return 38 + grain / 2;
		return 148 + grain;
	"rivet" =>
		uu := (u * s) % S;
		vv := (v * s) % S;
		if(uu < S / 32 || vv < S / 32)
			return 36 + hash(u, v, sd) % 18;
		du := uu - S / 2;
		if(du < 0)
			du = -du;
		dv := vv - S / 2;
		if(dv < 0)
			dv = -dv;
		r := S / 9;
		if(du*du + dv*dv < r*r)
			return 226 + hash(u / 4, v / 4, sd) % 24;
		return 142 + hash(u / S, v / S, sd) % 56;
	"wave" =>
		w := (v + (u * s) / S + sd) % 256;
		h := 128 + (w - 128) / 2;
		h += hash(u / 16, v / 16, sd) % 24 - 12;
		return clamp(h, 0, 255);
	"lava" =>
		h := 88 + hash(u / 24, v / 24, sd) % 120;
		if(hash(u / 64, v / 64, sd + 1) % 100 < m.wear)
			h = 34 + hash(u / 8, v / 8, sd) % 24;
		return h;
	}
	return 128;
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

normal(m: ref M, u, v, seed: int): (int, int, int)
{
	e := 8;
	hx := height(m, u + e, v, seed) - height(m, u - e, v, seed);
	hy := height(m, u, v + e, seed) - height(m, u, v - e, seed);
	nx := -hx * 4;
	ny := -hy * 4;
	nz := 512;
	n := isqrt(nx*nx + ny*ny + nz*nz);
	if(n < 1)
		n = 1;
	return (nx * S / n, ny * S / n, nz * S / n);
}

colorflat(m: ref M, u, v, seed, lum: int): int
{
	if(m == nil)
		return int 16r808080FF;
	h := height(m, u, v, seed);
	src := m.base;
	if(h < 96)
		src = m.dark;
	else if(h > 196)
		src = m.light;
	f := clamp(lum + 48, 48, 255);
	r := (src >> 24) & 16rFF;
	g := (src >> 16) & 16rFF;
	b := (src >> 8) & 16rFF;
	return ((r * f / 255) << 24) | ((g * f / 255) << 16) |
		((b * f / 255) << 8) | 16rFF;
}

color(m: ref M, u, v, seed, lum: int): int
{
	if(m == nil)
		return int 16r808080FF;
	h := height(m, u, v, seed);
	(nx, ny, nz) := normal(m, u, v, seed);
	dot := (nx * (-160) + ny * (-160) + nz * 512) / S;
	f := clamp(lum + dot / 8 + 84, 48, 255);
	src := m.base;
	if(h < 96)
		src = m.dark;
	else if(h > 196)
		src = m.light;
	if(h > 220)
		f = clamp(f + m.spec / 6, 24, 255);
	r := (src >> 24) & 16rFF;
	g := (src >> 16) & 16rFF;
	b := (src >> 8) & 16rFF;
	return ((r * f / 255) << 24) | ((g * f / 255) << 16) |
		((b * f / 255) << 8) | 16rFF;
}
