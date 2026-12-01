implement Data;

include "sys.m";
	sys: Sys;

include "vtab.m";
	vtab: Vtab;

include "data.m";

appendability(l: list of ref Rules->Ability, a: ref Rules->Ability): list of ref Rules->Ability
{
	if(l == nil)
		return a :: nil;
	return hd l :: appendability(tl l, a);
}

appenditem(l: list of ref Rules->Item, i: ref Rules->Item): list of ref Rules->Item
{
	if(l == nil)
		return i :: nil;
	return hd l :: appenditem(tl l, i);
}

appendeffect(l: list of ref Rules->Effect, e: ref Rules->Effect): list of ref Rules->Effect
{
	if(l == nil)
		return e :: nil;
	return hd l :: appendeffect(tl l, e);
}

appendenemy(l: list of ref Enemy, e: ref Enemy): list of ref Enemy
{
	if(l == nil)
		return e :: nil;
	return hd l :: appendenemy(tl l, e);
}

hasprefix(s, p: string): int
{
	return len s >= len p && s[0:len p] == p;
}

parseint(s: string, def: int): int
{
	if(len s == 0)
		return def;
	i := 0;
	neg := 0;
	if(s[0] == '-'){
		neg = 1;
		i = 1;
	}
	if(i >= len s)
		return def;
	v := 0;
	for(; i < len s; i++){
		c := int s[i];
		if(c < '0' || c > '9')
			return def;
		v = v * 10 + (c - '0');
	}
	if(neg)
		v = -v;
	return v;
}

parserange(s: string): (int, int, int)
{
	inits();
	if(hasprefix(s, "random:[") && len s > 9 && s[len s - 1] == ']'){
		inner := s[8:len s - 1];
		(n, toks) := sys->tokenize(inner, ",");
		if(n != 2)
			return (0, 0, 0);
		lo := parseint(hd toks, -1);
		hi := parseint(hd tl toks, -1);
		if(lo < 0 || hi < lo)
			return (0, 0, 0);
		return (lo, hi, 0);
	}
	v := parseint(s, 0);
	if(v < 0)
		return (0, 0, 0);
	return (v, v, v);
}

inits()
{
	if(sys == nil)
		sys = load Sys Sys->PATH;
	if(vtab == nil)
		vtab = load Vtab Vtab->PATH;
}

statok(s: string): int
{
	case s {
	"physical" or "agility" or "willpower" or "charisma" or "intelligence" =>
		return 1;
	}
	return 0;
}

parseeffect(e: ref Vtab->Entry): ref Rules->Effect
{
	kind := 0;
	case vtab->get(e, "kind") {
	"stat" =>	kind = Rules->STAT;
	"dot" =>	kind = Rules->DOT;
	"skip" =>	kind = Rules->SKIP;
	"ward" =>	kind = Rules->WARD;
	}
	return ref Rules->Effect(vtab->get(e, "id"), vtab->get(e, "name"),
		kind, vtab->get(e, "stat"),
		parseint(vtab->get(e, "delta"), 0),
		parseint(vtab->get(e, "magnitude"), 0),
		parseint(vtab->get(e, "turns"), 1),
		parseint(vtab->get(e, "chance"), 0),
		vtab->get(e, "text"));
}

parsereq(s: string): list of (string, int)
{
	out: list of (string, int);
	if(len s == 0)
		return nil;
	(n, toks) := sys->tokenize(s, ",");
	for(; toks != nil; toks = tl toks){
		(nn, parts) := sys->tokenize(hd toks, ":");
		if(nn == 2){
			name := hd parts;
			val := parseint(hd tl parts, 0);
			out = (name, val) :: out;
		}
	}
	return out;
}

parseability(e: ref Vtab->Entry): ref Rules->Ability
{
	return ref Rules->Ability(vtab->get(e, "id"), vtab->get(e, "name"),
		vtab->get(e, "class"), vtab->get(e, "stat"),
		vtab->get(e, "target"), vtab->get(e, "effect"),
		vtab->get(e, "text"),
		parseint(vtab->get(e, "power"), 0),
		parseint(vtab->get(e, "scale"), 0),
		parseint(vtab->get(e, "cost"), 0),
		parseint(vtab->get(e, "accuracy"), 90),
		parsereq(vtab->get(e, "requires")));
}

parseitem(e: ref Vtab->Entry): ref Rules->Item
{
	return ref Rules->Item(vtab->get(e, "id"), vtab->get(e, "name"),
		vtab->get(e, "slot"), vtab->get(e, "use"),
		vtab->get(e, "stat"), vtab->get(e, "text"),
		parseint(vtab->get(e, "power"), 0),
		parseint(vtab->get(e, "scale"), 0),
		parseint(vtab->get(e, "defense"), 0),
		parseint(vtab->get(e, "stackable"), 0),
		parseint(vtab->get(e, "price"), 0),
		parseint(vtab->get(e, "physical"), 0),
		parseint(vtab->get(e, "agility"), 0),
		parseint(vtab->get(e, "willpower"), 0),
		parseint(vtab->get(e, "charisma"), 0),
		parseint(vtab->get(e, "intelligence"), 0));
}

parselist(s: string): list of string
{
	inits();
	out: list of string;
	if(len s == 0)
		return nil;
	(n, toks) := sys->tokenize(s, " \t");
	for(; toks != nil; toks = tl toks)
		out = hd toks :: out;
	return out;
}

parseenemy(e: ref Vtab->Entry): ref Enemy
{
	(hmin, hmax, hfixed) := parserange(vtab->get(e, "health"));
	(gmin, gmax, gf) := parserange(vtab->get(e, "gold"));
	if(gf)
		gmin = gmax = gf;
	return ref Enemy(vtab->get(e, "id"), vtab->get(e, "name"),
		Rules->Stats(parseint(vtab->get(e, "physical"), 0),
			parseint(vtab->get(e, "agility"), 0),
			parseint(vtab->get(e, "willpower"), 0),
			parseint(vtab->get(e, "charisma"), 0),
			parseint(vtab->get(e, "intelligence"), 0)),
		hmin, hmax, hfixed,
		parselist(vtab->get(e, "abilities")),
		vtab->get(e, "ai"), vtab->get(e, "target"),
		vtab->get(e, "loot"), vtab->get(e, "text"),
		parseint(vtab->get(e, "xp"), 0), gmin, gmax,
		parseint(vtab->get(e, "boss"), 0));
}

loadtext(abilitytext, effecttext, itemtext, enemytext: string): (ref Catalog, string)
{
	inits();
	if(sys == nil || vtab == nil)
		return (nil, "cannot load Sys or Vtab");

	cat := ref Catalog(nil, nil, nil, nil);
	at := vtab->parse(abilitytext);
	et := vtab->parse(effecttext);
	it := vtab->parse(itemtext);
	nt := vtab->parse(enemytext);
	if(at == nil)
		return (nil, "abilities: no schema");
	if(et == nil)
		return (nil, "effects: no schema");
	if(it == nil)
		return (nil, "items: no schema");
	if(nt == nil)
		return (nil, "enemies: no schema");

	for(el := at.entries; el != nil; el = tl el)
		cat.abilities = appendability(cat.abilities, parseability(hd el));
	for(el = et.entries; el != nil; el = tl el)
		cat.effects = appendeffect(cat.effects, parseeffect(hd el));
	for(el = it.entries; el != nil; el = tl el)
		cat.items = appenditem(cat.items, parseitem(hd el));
	for(el = nt.entries; el != nil; el = tl el)
		cat.enemies = appendenemy(cat.enemies, parseenemy(hd el));

	err := check(cat);
	if(err != nil)
		return (nil, err);
	return (cat, nil);
}

readfile(path: string): (string, string)
{
	inits();
	fd := sys->open(path, Sys->OREAD);
	if(fd == nil)
		return (nil, path+": "+sys->sprint("%r"));
	buf := array[1048576] of byte;
	n := 0;
	for(;;){
		m := sys->read(fd, buf[n:], len buf - n);
		if(m <= 0)
			break;
		n += m;
		if(n == len buf)
			return (nil, path+": too large");
	}
	return (string buf[0:n], nil);
}

loaddir(dir: string): (ref Catalog, string)
{
	d := dir;
	if(len d > 0 && d[len d - 1] != '/')
		d += "/";
	(ab, ae) := readfile(d+"abilities.tab");
	if(ae != nil) return (nil, ae);
	(ef, ee) := readfile(d+"effects.tab");
	if(ee != nil) return (nil, ee);
	(it, ie) := readfile(d+"items.tab");
	if(ie != nil) return (nil, ie);
	(en, ne) := readfile(d+"enemies.tab");
	if(ne != nil) return (nil, ne);
	return loadtext(ab, ef, it, en);
}

check(cat: ref Catalog): string
{
	inits();
	if(cat == nil)
		return "nil catalog";
	for(al := cat.abilities; al != nil; al = tl al){
		a := hd al;
		if(a.id == "")
			return "ability with empty id";
		if(a.effect != "" && findeffect(cat, a.effect) == nil)
			return "ability "+a.id+": unknown effect "+a.effect;
		for(rl := a.requires; rl != nil; rl = tl rl){
			(s, v) := hd rl;
			if(!statok(s))
				return "ability "+a.id+": unknown stat "+s;
		}
	}
	for(ml := cat.items; ml != nil; ml = tl ml)
		if((hd ml).id == "")
			return "item with empty id";
	for(el := cat.enemies; el != nil; el = tl el){
		e := hd el;
		if(e.id == "")
			return "enemy with empty id";
		for(bl := e.abilities; bl != nil; bl = tl bl)
			if(findability(cat, hd bl) == nil)
				return "enemy "+e.id+": unknown ability "+hd bl;
		for(ll := parselist(e.loot); ll != nil; ll = tl ll){
			(n, parts) := sys->tokenize(hd ll, ":");
			if(n != 2 || finditem(cat, hd parts) == nil)
				return "enemy "+e.id+": bad loot "+hd ll;
		}
	}
	return nil;
}

findability(cat: ref Catalog, id: string): ref Rules->Ability
{
	if(cat == nil)
		return nil;
	for(l := cat.abilities; l != nil; l = tl l)
		if((hd l).id == id)
			return hd l;
	return nil;
}

finditem(cat: ref Catalog, id: string): ref Rules->Item
{
	if(cat == nil)
		return nil;
	for(l := cat.items; l != nil; l = tl l)
		if((hd l).id == id)
			return hd l;
	return nil;
}

findeffect(cat: ref Catalog, id: string): ref Rules->Effect
{
	if(cat == nil)
		return nil;
	for(l := cat.effects; l != nil; l = tl l)
		if((hd l).id == id)
			return hd l;
	return nil;
}

findenemy(cat: ref Catalog, id: string): ref Enemy
{
	if(cat == nil)
		return nil;
	for(l := cat.enemies; l != nil; l = tl l)
		if((hd l).id == id)
			return hd l;
	return nil;
}
