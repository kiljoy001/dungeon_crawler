implement Data;

include "sys.m";
	sys: Sys;

include "vtab.m";
	vtab: Vtab;

include "data.m";

materialimpl: Material;

reverse(l: list of string): list of string
{
	out: list of string;
	for(; l != nil; l = tl l)
		out = hd l :: out;
	return out;
}

reversenames(l: list of ref Name): list of ref Name
{
	out: list of ref Name;
	for(; l != nil; l = tl l)
		out = hd l :: out;
	return out;
}

hasprefix(s, p: string): int
{
	return len s >= len p && s[0:len p] == p;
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

parsehex(s: string, def: int): int
{
	if(len s != 8)
		return def;
	v := 0;
	for(i := 0; i < 8; i++){
		h := hexval(int s[i]);
		if(h < 0)
			return def;
		v = (v << 4) | h;
	}
	return v;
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
	if(materialimpl == nil)
		materialimpl = load Material Material->PATH;
}

backwards(l: list of ref Vtab->Entry): list of ref Vtab->Entry
{
	out: list of ref Vtab->Entry;
	for(; l != nil; l = tl l)
		out = hd l :: out;
	return out;
}

shapeok(s: string): int
{
	case s {
	"beast" or "flyer" or "eel" or "pilgrim" or "sentinel" or "warden" =>
		return 1;
	}
	return 0;
}

itemrarity(s: string): string
{
	if(s == "")
		return "common";
	return s;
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
	"drain" =>	kind = Rules->DRAIN;
	"backfire" =>	kind = Rules->BACKFIRE;
	"give" =>	kind = Rules->GIVE;
	"cure" =>	kind = Rules->CURE;
	"miss" =>	kind = Rules->MISS;
	"hide" =>	kind = Rules->HIDE;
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
	(n, toks) := sys->tokenize(s, ", ");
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
		parsereq(vtab->get(e, "requires")),
		vtab->get(e, "owner"), vtab->get(e, "scope"),
		vtab->get(e, "prior"), vtab->get(e, "arm"));
}

parseitem(e: ref Vtab->Entry): ref Rules->Item
{
	return ref Rules->Item(vtab->get(e, "id"), vtab->get(e, "name"),
		vtab->get(e, "slot"), vtab->get(e, "use"),
		vtab->get(e, "stat"), vtab->get(e, "text"),
		vtab->get(e, "wtype"),
		parseint(vtab->get(e, "power"), 0),
		parseint(vtab->get(e, "scale"), 0),
		parseint(vtab->get(e, "defense"), 0),
		parseint(vtab->get(e, "stackable"), 0),
		parseint(vtab->get(e, "price"), 0),
		parseint(vtab->get(e, "physical"), 0),
		parseint(vtab->get(e, "agility"), 0),
		parseint(vtab->get(e, "willpower"), 0),
		parseint(vtab->get(e, "charisma"), 0),
		parseint(vtab->get(e, "intelligence"), 0),
		itemrarity(vtab->get(e, "rarity")), 0, 0,
		parseint(vtab->get(e, "tier"), 0),
		parsereq(vtab->get(e, "requires")), vtab->get(e, "smoke"));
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
	shape := vtab->get(e, "shape");
	if(shape == "")
		shape = "beast";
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
		parseint(vtab->get(e, "boss"), 0), shape,
		vtab->get(e, "rank") == "back", 1);
}


parseaffix(e: ref Vtab->Entry): ref Affix
{
	return ref Affix(vtab->get(e, "id"), vtab->get(e, "kind"),
		vtab->get(e, "text"), vtab->get(e, "stat"),
		parseint(vtab->get(e, "delta"), 0),
		parseint(vtab->get(e, "scale"), 0),
		parseint(vtab->get(e, "weight"), 0));
}

parserarity(e: ref Vtab->Entry): ref Rarity
{
	return ref Rarity(vtab->get(e, "id"), vtab->get(e, "text"),
		parseint(vtab->get(e, "weight"), 0),
		parseint(vtab->get(e, "affixes"), 0),
		parseint(vtab->get(e, "mult"), 100),
		parsehex(vtab->get(e, "color"), 0));
}

parseweights(s: string): list of (string, int)
{
	out: list of (string, int);
	(n, toks) := sys->tokenize(s, " \t");
	for(; toks != nil; toks = tl toks){
		(nn, parts) := sys->tokenize(hd toks, ":");
		if(nn == 2)
			out = (hd parts, parseint(hd tl parts, 0)) :: out;
	}
	return out;
}

parsechests(s: string): list of (int, string)
{
	out: list of (int, string);
	(n, toks) := sys->tokenize(s, " \t");
	for(; toks != nil; toks = tl toks){
		(nn, parts) := sys->tokenize(hd toks, ":");
		if(nn == 2)
			out = (parseint(hd parts, -1), hd tl parts) :: out;
	}
	return out;
}


getrow(rows: list of string, y: int): string
{
	for(; y > 0 && rows != nil; y--)
		rows = tl rows;
	if(rows == nil)
		return "";
	return hd rows;
}

reachable(rows: list of string, width, height, start: int): array of int
{
	vis := array[width * height] of int;
	queue := array[width * height] of int;
	head := 0;
	tail := 0;
	queue[tail++] = start;
	vis[start] = 1;
	while(head < tail){
		idx := queue[head++];
		x := idx % width;
		y := idx / width;
		for(d := 0; d < 4; d++){
			nx := x;
			ny := y;
			if(d == 0) nx++;
			else if(d == 1) nx--;
			else if(d == 2) ny++;
			else ny--;
			if(nx < 0 || ny < 0 || nx >= width || ny >= height)
				continue;
			nidx := ny * width + nx;
			if(vis[nidx])
				continue;
			row := getrow(rows, ny);
			if(nx >= len row)
				continue;
			if(row[nx] == '#' || row[nx] == '~')
				continue;
			vis[nidx] = 1;
			queue[tail++] = nidx;
		}
	}
	return vis;
}

parsefloor(e: ref Vtab->Entry): ref Floor
{
	material := vtab->get(e, "material");
	if(material == "")
		material = "stone";
	lightcolor := parsehex(vtab->get(e, "lightcolor"), 0);
	if(lightcolor == 0)
		lightcolor = int 16rFFB46AFF;
	return ref Floor(vtab->get(e, "id"), vtab->get(e, "name"),
		parseint(vtab->get(e, "depth"), 0),
		parseint(vtab->get(e, "width"), 0),
		parseint(vtab->get(e, "height"), 0),
		parseint(vtab->get(e, "rate"), 0),
		parseint(vtab->get(e, "calm"), 0),
		parseweights(vtab->get(e, "encounters")),
		vtab->get(e, "fixed"),
		parsechests(vtab->get(e, "chests")),
		vtab->get(e, "boss"),
		vtab->get(e, "map"),
		material,
		lightcolor,
		parseint(vtab->get(e, "lightpower"), 170),
		parseint(vtab->get(e, "lightrange"), 5),
		parseint(vtab->get(e, "ambient"), 36),
		parseint(vtab->get(e, "fog"), 64),
		parseint(vtab->get(e, "roomseed"), 1),
		parseint(vtab->get(e, "outdoor"), 0));
}

parseencounter(e: ref Vtab->Entry): ref Encounter
{
	return ref Encounter(vtab->get(e, "id"), vtab->get(e, "name"),
		parselist(vtab->get(e, "enemies")),
		parseint(vtab->get(e, "flee"), 1),
		vtab->get(e, "text"));
}

requirecols(t: ref Vtab->Tab, label, cols: string): string
{
	(n, toks) := sys->tokenize(cols, " ");
	if(n == 0)
		return nil;
	for(; toks != nil; toks = tl toks){
		col := hd toks;
		found := 0;
		for(cl := t.cols; cl != nil; cl = tl cl)
			if(hd cl == col){
				found = 1;
				break;
			}
		if(!found)
			return label+": missing column "+col;
	}
	return nil;
}

parsestrict(s: string): (int, int)
{
	if(len s == 0)
		return (0, 0);
	i := 0;
	neg := 0;
	if(s[0] == '-'){
		neg = 1;
		i = 1;
	}
	if(i >= len s)
		return (0, 0);
	v := 0;
	for(; i < len s; i++){
		c := int s[i];
		if(c < '0' || c > '9')
			return (0, 0);
		v = v*10 + (c - '0');
	}
	if(neg)
		v = -v;
	return (v, 1);
}

validrandom(s: string): int
{
	if(len s < 10 || s[0:8] != "random:[" || s[len s-1] != ']')
		return 0;
	(n, toks) := sys->tokenize(s[8:len s-1], ",");
	if(n != 2)
		return 0;
	(a, aok) := parsestrict(hd toks);
	(b, bok) := parsestrict(hd tl toks);
	if(!aok || !bok)
		return 0;
	return a >= 0 && b >= a;
}

validatecallings(t: ref Vtab->Tab): string
{
	fields := "physical agility willpower charisma intelligence";
	for(el := t.entries; el != nil; el = tl el){
		e := hd el;
		id := vtab->get(e, "id");
		(n, toks) := sys->tokenize(fields, " ");
		if(n == 0)
			return nil;
		for(; toks != nil; toks = tl toks){
			f := hd toks;
			(v, ok) := parsestrict(vtab->get(e, f));
			if(!ok)
				return "calling "+id+": "+f+" is not a number";
			if(v < 1 || v > 40)
				return "calling "+id+": "+f+" out of range";
		}
	}
	return nil;
}

validateabilities(t: ref Vtab->Tab): string
{
	fields := "power scale cost accuracy";
	for(el := t.entries; el != nil; el = tl el){
		e := hd el;
		id := vtab->get(e, "id");
		(n, toks) := sys->tokenize(fields, " ");
		if(n == 0)
			return nil;
		for(; toks != nil; toks = tl toks){
			f := hd toks;
			raw := vtab->get(e, f);
			if(raw == "")
				continue;
			(v, ok) := parsestrict(raw);
			if(!ok)
				return "ability "+id+": "+f+" is not a number";
			if(f == "cost" && (v < 0 || v > 99))
				return "ability "+id+": cost out of range";
			if(f == "accuracy" && (v < 0 || v > 100))
				return "ability "+id+": accuracy out of range";
			if((f == "power" || f == "scale") &&
				(v < 0 || v > 999))
				return "ability "+id+": "+f+" out of range";
		}
	}
	return nil;
}

validateitems(t: ref Vtab->Tab): string
{
	fields := "power scale defense price physical agility willpower "+
		"charisma intelligence";
	for(el := t.entries; el != nil; el = tl el){
		e := hd el;
		id := vtab->get(e, "id");
		sv := 0;
		sraw := vtab->get(e, "stackable");
		if(sraw != ""){
			(sv0, sok) := parsestrict(sraw);
			if(!sok)
				return "item "+id+": stackable is not a number";
			sv = sv0;
		}
		if(sv != 0 && sv != 1)
			return "item "+id+": stackable out of range";
		(n, toks) := sys->tokenize(fields, " ");
		if(n == 0)
			return nil;
		for(; toks != nil; toks = tl toks){
			f := hd toks;
			raw := vtab->get(e, f);
			if(raw == "")
				continue;
			if(hasprefix(raw, "random:[")){
				if(sv == 1)
					return "item "+id+": stackable "+f+
						" is random";
				if(!validrandom(raw))
					return "item "+id+": bad random "+f;
			}else{
				(v, ok) := parsestrict(raw);
				if(!ok)
					return "item "+id+": "+f+
						" is not a number";
				if(v < 0)
					return "item "+id+": "+f+" out of range";
			}
		}
	}
	return nil;
}

validateenemies(t: ref Vtab->Tab): string
{
	for(el := t.entries; el != nil; el = tl el){
		e := hd el;
		id := vtab->get(e, "id");
		fields := "health gold";
		(n, toks) := sys->tokenize(fields, " ");
		if(n == 0)
			return nil;
		for(; toks != nil; toks = tl toks){
			f := hd toks;
			raw := vtab->get(e, f);
			if(raw == "")
				continue;
			if(hasprefix(raw, "random:[")){
				if(!validrandom(raw))
					return "enemy "+id+": bad random "+f;
			}else{
				(v, ok) := parsestrict(raw);
				if(!ok || v < 0)
					return "enemy "+id+": "+f+
						" out of range";
			}
		}
		xraw := vtab->get(e, "xp");
		if(xraw != ""){
			(xv, xok) := parsestrict(xraw);
			if(!xok || xv < 0)
				return "enemy "+id+": xp out of range";
		}
	}
	return nil;
}

parsecalling(e: ref Vtab->Entry): ref Calling
{
	return ref Calling(vtab->get(e, "id"), vtab->get(e, "name"),
		Rules->Stats(parseint(vtab->get(e, "physical"), 0),
			parseint(vtab->get(e, "agility"), 0),
			parseint(vtab->get(e, "willpower"), 0),
			parseint(vtab->get(e, "charisma"), 0),
			parseint(vtab->get(e, "intelligence"), 0)),
		vtab->get(e, "ability"),
		reverse(parselist(vtab->get(e, "kit"))),
		vtab->get(e, "text"));
}

parsenpc(e: ref Vtab->Entry): ref NPC
{
	return ref NPC(vtab->get(e, "id"), vtab->get(e, "name"),
		vtab->get(e, "voice"), vtab->get(e, "where"),
		vtab->get(e, "text"));
}

parserumor(e: ref Vtab->Entry): ref RumorTemplate
{
	return ref RumorTemplate(vtab->get(e, "id"), vtab->get(e, "kind"),
		vtab->get(e, "text"), parseint(vtab->get(e, "truth"), 0));
}

rumorkind(s: string): int
{
	case s {
	"floor" or "feature" or "item" or "enemy" or "stair" or "gold" or "coda" =>
		return 1;
	}
	return 0;
}

loadnpctext(cat: ref Catalog, npctext, rumorText: string): (ref Catalog, string)
{
	inits();
	if(cat == nil)
		return (nil, "nil catalog");
	if(len npctext > 0){
		nt := vtab->parse(npctext);
		if(nt == nil)
			return (nil, "npcs: no schema");
		cerr := requirecols(nt, "npcs", "id name voice where text");
		if(cerr != nil)
			return (nil, cerr);
		for(el := backwards(nt.entries); el != nil; el = tl el)
			cat.npcs = parsenpc(hd el) :: cat.npcs;
	}
	if(len rumorText > 0){
		rt := vtab->parse(rumorText);
		if(rt == nil)
			return (nil, "rumors: no schema");
		cerr := requirecols(rt, "rumors", "id kind truth text");
		if(cerr != nil)
			return (nil, cerr);
		for(el := backwards(rt.entries); el != nil; el = tl el)
			cat.rumors = parserumor(hd el) :: cat.rumors;
	}
	err := checked(cat);
	if(err != nil)
		return (nil, err);
	return (cat, nil);
}

parsespice(e: ref Vtab->Entry): ref Spice
{
	return ref Spice(vtab->get(e, "category"),
		vtab->get(e, "text"));
}

loadspicetext(cat: ref Catalog, spicetext: string): (ref Catalog, string)
{
	inits();
	if(cat == nil)
		return (nil, "nil catalog");
	if(len spicetext > 0){
		st := vtab->parse(spicetext);
		if(st == nil)
			return (nil, "spice: no schema");
		cerr := requirecols(st, "spice", "id category text");
		if(cerr != nil)
			return (nil, cerr);
		for(el := backwards(st.entries); el != nil; el = tl el)
			cat.spice = parsespice(hd el) :: cat.spice;
	}
	return (cat, nil);
}

loadeventtext(cat: ref Catalog, eventtext: string): (ref Catalog, string)
{
	inits();
	if(cat == nil)
		return (nil, "nil catalog");
	t := vtab->parse(eventtext);
	if(t == nil)
		return (nil, "events: no schema");
	cerr := requirecols(t, "events", "id at odds when fact cast text does say risk baddo bad nodo no");
	if(cerr != nil)
		return (nil, cerr);
	for(el := backwards(t.entries); el != nil; el = tl el){
		e := hd el;
		cat.events = ref Event(vtab->get(e, "id"), vtab->get(e, "at"), vtab->get(e, "when"),
			vtab->get(e, "fact"), vtab->get(e, "cast"), vtab->get(e, "text"),
			parseint(vtab->get(e, "odds"), 0), parseint(vtab->get(e, "risk"), 0),
			vtab->get(e, "does"), vtab->get(e, "say"), vtab->get(e, "baddo"), vtab->get(e, "bad"),
			vtab->get(e, "nodo"), vtab->get(e, "no")) :: cat.events;
	}
	return (cat, nil);
}

loadnountext(cat: ref Catalog, nountext: string): (ref Catalog, string)
{
	inits();
	if(cat == nil)
		return (nil, "nil catalog");
	t := vtab->parse(nountext);
	if(t == nil)
		return (nil, "nouns: no schema");
	err := requirecols(t, "nouns", "id kind name look jump start tell show turn turndo turnto leads open ask take does goes no nodo nogoes");
	if(err != nil)
		return (nil, err);
	# A noun's own row comes first and its facts, "noun.fact", after it.
	facts: list of ref NounFact;
	for(el := backwards(t.entries); el != nil; el = tl el){
		e := hd el;
		id := vtab->get(e, "id");
		for(i := 0; i < len id && id[i] != '.'; i++)
			;
		if(i == len id){
			if(facts == nil)
				return (nil, "nouns: no facts of " + id);
			cat.nouns = ref Noun(id, vtab->get(e, "kind"), vtab->get(e, "name"),
				parseint(vtab->get(e, "look"), 0), vtab->get(e, "jump"), facts) :: cat.nouns;
			facts = nil;
			continue;
		}
		facts = ref NounFact(id[i+1:], parseint(vtab->get(e, "start"), 0),
			vtab->get(e, "tell"), vtab->get(e, "show"),
			vtab->get(e, "turn"), vtab->get(e, "turndo"), vtab->get(e, "turnto"),
			vtab->get(e, "leads"), vtab->get(e, "open"), vtab->get(e, "ask"),
			vtab->get(e, "take"), vtab->get(e, "does"), vtab->get(e, "goes"),
			vtab->get(e, "no"), vtab->get(e, "nodo"), vtab->get(e, "nogoes")) :: facts;
	}
	if(facts != nil)
		return (nil, "nouns: facts of nothing");
	return (cat, nil);
}

loadmaterialtext(cat: ref Catalog, materialtext: string):
	(ref Catalog, string)
{
	inits();
	if(cat == nil)
		return (nil, "nil catalog");
	if(len materialtext == 0){
		if(cat.floors != nil)
			return (nil, "materials: no table");
		return (cat, nil);
	}
	if(materialimpl == nil)
		return (nil, "materials: cannot load Material module");
	(l, err) := materialimpl->parse(materialtext);
	if(err != nil)
		return (nil, err);
	cat.materials = l;
	err = checked(cat);
	if(err != nil)
		return (nil, err);
	return (cat, nil);
}

loadloottext(cat: ref Catalog, affixtext, raritytext: string):
	(ref Catalog, string)
{
	inits();
	if(cat == nil)
		return (nil, "nil catalog");
	if(len affixtext > 0){
		at := vtab->parse(affixtext);
		if(at == nil)
			return (nil, "affixes: no schema");
		cerr := requirecols(at, "affixes",
			"id kind text stat delta scale weight");
		if(cerr != nil)
			return (nil, cerr);
		for(el := backwards(at.entries); el != nil; el = tl el)
			cat.affixes = parseaffix(hd el) :: cat.affixes;
	}
	if(len raritytext > 0){
		rt := vtab->parse(raritytext);
		if(rt == nil)
			return (nil, "rarities: no schema");
		cerr := requirecols(rt, "rarities",
			"id weight affixes mult color text");
		if(cerr != nil)
			return (nil, cerr);
		for(el := backwards(rt.entries); el != nil; el = tl el)
			cat.rarities = parserarity(hd el) :: cat.rarities;
	}
	err := checked(cat);
	if(err != nil)
		return (nil, err);
	return (cat, nil);
}

parsetown(e: ref Vtab->Entry): ref Town
{
	(nr, rows) := sys->tokenize(vtab->get(e, "map"), "\n");
	w0 := 0;
	if(rows != nil)
		w0 = len hd rows;
	return ref Town(vtab->get(e, "id"), vtab->get(e, "name"),
		vtab->get(e, "map"), vtab->get(e, "material"),
		w0, nr,
		parseint(vtab->get(e, "rate"), 0),
		parseint(vtab->get(e, "calm"), 0),
		parsehex(vtab->get(e, "lightcolor"), int 16rFFD8A0FF),
		parseint(vtab->get(e, "lightpower"), 180),
		parseint(vtab->get(e, "lightrange"), 5),
		parseint(vtab->get(e, "ambient"), 80),
		parseint(vtab->get(e, "fog"), 40),
		parseint(vtab->get(e, "roomseed"), 1));
}

checktown(t: ref Town): string
{
	if(t == nil || t.id == "" || t.name == "" || t.map == "")
		return "town: empty record";
	(nr, rows) := sys->tokenize(t.map, "\n");
	if(nr < 3)
		return "town: map too small";
	width := len hd rows;
	e := 0;
	shop := 0;
	rest := 0;
	gate := 0;
	y := 0;
	start: int;
	x: int;
	vis: array of int;
	for(rl := rows; rl != nil; rl = tl rl){
		row := hd rl;
		if(len row != width)
			return "town: row width";
		for(x = 0; x < len row; x++){
			case row[x] {
			'E' =>	e++;
			'S' or 'W' or 'A' or 'I' =>	shop++;
			'R' =>	rest++;
			'G' =>	gate++;
			'#' or '.' or 'K' or 'O' =>
				;
			* =>
				return "town: bad map character";
			}
		}
		y++;
	}
	if(e != 1 || shop < 1 || rest != 1 || gate != 1)
		return "town: needs one E, at least one shop (S/W/A), one R and one G";
	# Reachability from the entrance.
	start = -1;
	for(y = 0; y < nr && start < 0; y++){
		row := getrow(rows, y);
		for(x = 0; x < len row; x++)
			if(row[x] == 'E'){
				start = y*width + x;
				break;
			}
	}
	if(start < 0)
		return "town: no entrance";
	vis = reachable(rows, width, nr, start);
	for(y = 0; y < nr; y++){
		row := getrow(rows, y);
		for(x = 0; x < len row; x++)
			if((row[x] == 'S' || row[x] == 'R' ||
				row[x] == 'G') && !vis[y*width + x])
				return "town: unreachable "+string row[x];
	}
	if(t.rate < 0 || t.rate > 100 || t.calm < 0)
		return "town: bad rate/calm";
	if(t.lightpower < 0 || t.lightpower > 255 ||
		t.lightrange < 1 || t.lightrange > 12 ||
		t.ambient < 0 || t.ambient > 255 ||
		t.fog < 0 || t.fog > 255)
		return "town: bad light";
	return nil;
}

loadtowntext(cat: ref Catalog, towntext: string): (ref Catalog, string)
{
	inits();
	if(cat == nil)
		return (nil, "nil catalog");
	if(len towntext == 0)
		return (cat, nil);
	tt := vtab->parse(towntext);
	if(tt == nil)
		return (nil, "town: no schema");
	cerr := requirecols(tt, "town",
		"id name map rate calm material lightcolor lightpower lightrange ambient fog roomseed");
	if(cerr != nil)
		return (nil, cerr);
	if(tt.entries == nil)
		return (nil, "town: no record");
	cat.town = parsetown(hd tt.entries);
	cerr = checktown(cat.town);
	if(cerr != nil)
		return (nil, cerr);
	return (cat, nil);
}

# Every part must name first forms the catalog has.
loadcombotext(cat: ref Catalog, combotext: string): (ref Catalog, string)
{
	inits();
	if(cat == nil)
		return (nil, "nil catalog");
	if(len combotext == 0)
		return (cat, nil);
	ct := vtab->parse(combotext);
	if(ct == nil)
		return (nil, "combos: no schema");
	cerr := requirecols(ct, "combos", "id name first second power target");
	if(cerr != nil)
		return (nil, cerr);
	seen: list of string;
	out: list of ref Combo;
	for(el := ct.entries; el != nil; el = tl el){
		e := hd el;
		c := ref Combo(vtab->get(e, "id"), vtab->get(e, "name"), nil,
			vtab->get(e, "target"), vtab->get(e, "effect"),
			vtab->get(e, "text"), parseint(vtab->get(e, "power"), 0));
		derr := dupcheck(seen, c.id, "combo");
		if(derr != nil)
			return (nil, derr);
		seen = c.id :: seen;
		if(findability(cat, c.id) != nil)
			return (nil, "combo "+c.id+": is an ability too");
		if(c.target != "one" && c.target != "all-enemies" && c.target != "all-allies")
			return (nil, "combo "+c.id+": bad target "+c.target);
		if(c.power <= 0)
			return (nil, "combo "+c.id+": no power");
		if(c.effect != "" && findeffect(cat, c.effect) == nil)
			return (nil, "combo "+c.id+": unknown effect "+c.effect);
		first := parselist(vtab->get(e, "first"));
		second := parselist(vtab->get(e, "second"));
		third := parselist(vtab->get(e, "third"));
		if(first == nil || second == nil)
			return (nil, "combo "+c.id+": wants two parts");
		if(third == nil)
			c.parts = array[2] of { first, second };
		else
			c.parts = array[3] of { first, second, third };
		for(i := 0; i < len c.parts; i++)
			for(l := c.parts[i]; l != nil; l = tl l){
				ab := findability(cat, hd l);
				if(ab == nil)
					return (nil, "combo "+c.id+": unknown ability "+hd l);
				if(ab.prior != "")
					return (nil, "combo "+c.id+": "+hd l+" is not a first form");
			}
		out = c :: out;
	}
	cat.combos = nil;
	for(; out != nil; out = tl out)
		cat.combos = hd out :: cat.combos;
	return (cat, nil);
}

loadtext(abilitytext, effecttext, itemtext, enemytext: string): (ref Catalog, string)
{
	inits();
	if(sys == nil || vtab == nil)
		return (nil, "cannot load Sys or Vtab");

	return loadtextfull(abilitytext, effecttext, itemtext, enemytext,
		"", "", "", "");
}

loadtextfull(abilitytext, effecttext, itemtext, enemytext, floortext,
	encountertext, callingtext, nametext: string): (ref Catalog, string)
{
	inits();
	if(sys == nil || vtab == nil)
		return (nil, "cannot load Sys or Vtab");

	cat := ref Catalog(nil, nil, nil, nil, nil, nil, nil, nil, nil, nil, nil,
		nil, nil, nil, nil, nil, nil, nil);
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
	cerr := requirecols(at, "abilities", "id name");
	if(cerr != nil)
		return (nil, cerr);
	cerr = requirecols(et, "effects", "id name");
	if(cerr != nil)
		return (nil, cerr);
	cerr = requirecols(it, "items", "id name");
	if(cerr != nil)
		return (nil, cerr);
	cerr = requirecols(nt, "enemies", "id name");
	if(cerr != nil)
		return (nil, cerr);
	cerr = validateabilities(at);
	if(cerr != nil)
		return (nil, cerr);
	cerr = validateitems(it);
	if(cerr != nil)
		return (nil, cerr);
	cerr = validateenemies(nt);
	if(cerr != nil)
		return (nil, cerr);

	for(el := backwards(at.entries); el != nil; el = tl el)
		cat.abilities = parseability(hd el) :: cat.abilities;
	for(el = backwards(et.entries); el != nil; el = tl el)
		cat.effects = parseeffect(hd el) :: cat.effects;
	for(el = backwards(it.entries); el != nil; el = tl el)
		cat.items = parseitem(hd el) :: cat.items;
	for(el = backwards(nt.entries); el != nil; el = tl el)
		cat.enemies = parseenemy(hd el) :: cat.enemies;

	if(len floortext > 0){
		ft := vtab->parse(floortext);
		if(ft == nil)
			return (nil, "floors: no schema");
		cerr = requirecols(ft, "floors", "id name");
		if(cerr != nil)
			return (nil, cerr);
		for(el = backwards(ft.entries); el != nil; el = tl el)
			cat.floors = parsefloor(hd el) :: cat.floors;
	}
	if(len encountertext > 0){
		xt := vtab->parse(encountertext);
		if(xt == nil)
			return (nil, "encounters: no schema");
		cerr = requirecols(xt, "encounters", "id name");
		if(cerr != nil)
			return (nil, cerr);
		for(el = backwards(xt.entries); el != nil; el = tl el)
			cat.encounters = parseencounter(hd el) :: cat.encounters;
	}
	if(len callingtext > 0){
		ct := vtab->parse(callingtext);
		if(ct == nil)
			return (nil, "callings: no schema");
		cerr = requirecols(ct, "callings",
			"id name physical agility willpower charisma intelligence ability kit text");
		if(cerr != nil)
			return (nil, cerr);
		cerr = validatecallings(ct);
		if(cerr != nil)
			return (nil, cerr);
		for(el = backwards(ct.entries); el != nil; el = tl el)
			cat.callings = parsecalling(hd el) :: cat.callings;
	}
	if(len nametext > 0){
		nt2 := vtab->parse(nametext);
		if(nt2 == nil)
			return (nil, "names: no schema");
		cerr = requirecols(nt2, "names", "id name");
		if(cerr != nil)
			return (nil, cerr);
		for(el = nt2.entries; el != nil; el = tl el)
			cat.names = ref Name(vtab->get(hd el, "id"),
				vtab->get(hd el, "name")) :: cat.names;
		cat.names = reversenames(cat.names);
	}

	err := checked(cat);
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
	buf := array[16384] of byte;
	n := 0;
	for(;;){
		m := sys->read(fd, buf[n:], len buf - n);
		if(m <= 0)
			break;
		n += m;
		if(n >= 1048576)
			return (nil, path+": too large");
		if(n == len buf){
			more := array[2 * n] of byte;
			more[0:] = buf;
			buf = more;
		}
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
	(fl, fe) := readfile(d+"floors.tab");
	if(fe != nil) return (nil, fe);
	(xc, xe) := readfile(d+"encounters.tab");
	if(xe != nil) return (nil, xe);
	(cl, ce) := readfile(d+"callings.tab");
	if(ce != nil) return (nil, ce);
	(nm, nme) := readfile(d+"names.tab");
	if(nme != nil) return (nil, nme);
	(npc, npce) := readfile(d+"npcs.tab");
	if(npce != nil) return (nil, npce);
	(rum, rume) := readfile(d+"rumors.tab");
	if(rume != nil) return (nil, rume);
	(mat, mate) := readfile(d+"materials.tab");
	if(mate != nil) return (nil, mate);
	(afx, afxe) := readfile(d+"affixes.tab");
	if(afxe != nil) return (nil, afxe);
	(rar, rare) := readfile(d+"rarities.tab");
	if(rare != nil) return (nil, rare);
	(spc, spce) := readfile(d+"spice.tab");
	if(spce != nil) return (nil, spce);
	(twn, twne) := readfile(d+"town.tab");
	if(twne != nil) return (nil, twne);
	(cmb, cmbe) := readfile(d+"combos.tab");
	if(cmbe != nil) return (nil, cmbe);
	(evs, evse) := readfile(d+"events.tab");
	if(evse != nil) return (nil, evse);
	(nns, nnse) := readfile(d+"nouns.tab");
	if(nnse != nil) return (nil, nnse);
	# The catalog is checked once, when all of it is in.
	whole = 1;
	(cat, err) := loadtextfull(ab, ef, it, en, fl, xc, cl, nm);
	whole = 0;
	if(err != nil)
		return (nil, err);
	cat2: ref Catalog;
	whole = 1;
	(cat2, err) = loadnpctext(cat, npc, rum);
	whole = 0;
	if(err != nil)
		return (nil, err);
	cat3: ref Catalog;
	whole = 1;
	(cat3, err) = loadmaterialtext(cat2, mat);
	whole = 0;
	if(err != nil)
		return (nil, err);
	cat4: ref Catalog;
	whole = 1;
	(cat4, err) = loadloottext(cat3, afx, rar);
	whole = 0;
	if(err != nil)
		return (nil, err);
	cat5: ref Catalog;
	(cat5, err) = loadspicetext(cat4, spc);
	if(err != nil)
		return (nil, err);
	cat6: ref Catalog;
	(cat6, err) = loadtowntext(cat5, twn);
	if(err != nil)
		return (nil, err);
	err = check(cat6);
	if(err != nil)
		return (nil, err);
	(cat6, err) = loadcombotext(cat6, cmb);
	if(err != nil)
		return (nil, err);
	(cat6, err) = loadeventtext(cat6, evs);
	if(err != nil)
		return (nil, err);
	return loadnountext(cat6, nns);
}

dupcheck(seen: list of string, id, kind: string): string
{
	for(; seen != nil; seen = tl seen)
		if(hd seen == id)
			return "duplicate "+kind+" id "+id;
	return nil;
}

# Set while loaddir has more to load, and will check it all.
whole: int;

checked(cat: ref Catalog): string
{
	if(whole)
		return nil;
	return check(cat);
}

check(cat: ref Catalog): string
{
	inits();
	if(cat == nil)
		return "nil catalog";
	seenids: list of string;
	duperr: string;
	for(al := cat.abilities; al != nil; al = tl al){
		a := hd al;
		if(a.id == "")
			return "ability with empty id";
		duperr = dupcheck(seenids, a.id, "ability");
		if(duperr != nil)
			return duperr;
		seenids = a.id :: seenids;
		if(a.effect != "" && findeffect(cat, a.effect) == nil)
			return "ability "+a.id+": unknown effect "+a.effect;
		if(a.scope != "" && a.scope != "battle" &&
			a.scope != "explore" && a.scope != "both")
			return "ability "+a.id+": unknown scope "+a.scope;
		if(a.prior != "" && (a.prior == a.id || findability(cat, a.prior) == nil))
			return "ability "+a.id+": unknown prior "+a.prior;
		if(a.owner != ""){
			found := 0;
			for(cl := cat.callings; cl != nil; cl = tl cl)
				if((hd cl).id == a.owner ||
					(hd cl).name == a.owner)
					found = 1;
			if(!found)
				return "ability "+a.id+": unknown owner "+a.owner;
		}
		for(rl := a.requires; rl != nil; rl = tl rl){
			(s, v) := hd rl;
			if(!statok(s))
				return "ability "+a.id+": unknown stat "+s;
		}
	}
	seenids = nil;
	for(ml := cat.items; ml != nil; ml = tl ml){
		id := (hd ml).id;
		if(id == "")
			return "item with empty id";
		duperr = dupcheck(seenids, id, "item");
		if(duperr != nil)
			return duperr;
		seenids = id :: seenids;
		it := hd ml;
		if(it.tier < 0 || it.tier > 9)
			return "item "+id+": tier out of range";
		if(it.rarity == "")
			return "item "+id+": empty rarity";
	}
	seenids = nil;
	for(afl := cat.affixes; afl != nil; afl = tl afl){
		a := hd afl;
		if(a.id == "")
			return "affix with empty id";
		if(a.kind != "prefix" && a.kind != "suffix")
			return "affix "+a.id+": bad kind";
		if(a.stat != "power" && a.stat != "defense" && !statok(a.stat))
			return "affix "+a.id+": bad stat";
		if(a.weight <= 0)
			return "affix "+a.id+": bad weight";
		duperr = dupcheck(seenids, a.id, "affix");
		if(duperr != nil)
			return duperr;
		seenids = a.id :: seenids;
	}
	seenids = nil;
	for(rrl := cat.rarities; rrl != nil; rrl = tl rrl){
		r := hd rrl;
		if(r.id == "")
			return "rarity with empty id";
		if(r.weight <= 0 || r.affixes < 0 || r.affixes > 3 ||
			r.mult <= 0)
			return "rarity "+r.id+": bad values";
		duperr = dupcheck(seenids, r.id, "rarity");
		if(duperr != nil)
			return duperr;
		seenids = r.id :: seenids;
	}
	seenids = nil;
	for(efl := cat.effects; efl != nil; efl = tl efl){
		id := (hd efl).id;
		if(id == "")
			return "effect with empty id";
		duperr = dupcheck(seenids, id, "effect");
		if(duperr != nil)
			return duperr;
		seenids = id :: seenids;
	}
	seenids = nil;
	for(el := cat.enemies; el != nil; el = tl el){
		e := hd el;
		if(e.id == "")
			return "enemy with empty id";
		duperr = dupcheck(seenids, e.id, "enemy");
		if(duperr != nil)
			return duperr;
		seenids = e.id :: seenids;
		if(!shapeok(e.shape))
			return "enemy "+e.id+": unknown shape "+e.shape;
		for(bl := e.abilities; bl != nil; bl = tl bl)
			if(findability(cat, hd bl) == nil)
				return "enemy "+e.id+": unknown ability "+hd bl;
		for(ll := parselist(e.loot); ll != nil; ll = tl ll){
			(n, parts) := sys->tokenize(hd ll, ":");
			if(n != 2 || finditem(cat, hd parts) == nil)
				return "enemy "+e.id+": bad loot "+hd ll;
		}
	}

	seenids = nil;
	for(cl := cat.callings; cl != nil; cl = tl cl){
		c := hd cl;
		if(c.id == "")
			return "calling with empty id";
		if(c.name == "")
			return "calling "+c.id+": empty name";
		duperr = dupcheck(seenids, c.id, "calling");
		if(duperr != nil)
			return duperr;
		seenids = c.id :: seenids;
		if(c.ability != "" && findability(cat, c.ability) == nil)
			return "calling "+c.id+": unknown ability "+c.ability;
		for(kl := c.kit; kl != nil; kl = tl kl)
			if(finditem(cat, hd kl) == nil)
				return "calling "+c.id+": unknown kit item "+hd kl;
	}
	seenids = nil;
	for(nl := cat.names; nl != nil; nl = tl nl){
		n := hd nl;
		if(n.id == "" || n.name == "")
			return "name with empty id or text";
		duperr = dupcheck(seenids, n.id, "name");
		if(duperr != nil)
			return duperr;
		seenids = n.id :: seenids;
	}

	seenids = nil;
	for(nl2 := cat.npcs; nl2 != nil; nl2 = tl nl2){
		n2 := hd nl2;
		if(n2.id == "" || n2.name == "" || n2.voice == "" ||
			n2.where == "")
			return "npc with empty field";
		duperr = dupcheck(seenids, n2.id, "npc");
		if(duperr != nil)
			return duperr;
		seenids = n2.id :: seenids;
	}
	seenids = nil;
	for(rml := cat.rumors; rml != nil; rml = tl rml){
		r2 := hd rml;
		if(r2.id == "" || r2.text == "")
			return "rumor with empty field";
		if(!rumorkind(r2.kind))
			return "rumor "+r2.id+": unknown kind "+r2.kind;
		if(r2.truth != 0 && r2.truth != 1)
			return "rumor "+r2.id+": truth must be 0 or 1";
		duperr = dupcheck(seenids, r2.id, "rumor");
		if(duperr != nil)
			return duperr;
		seenids = r2.id :: seenids;
	}
	for(spl := cat.spice; spl != nil; spl = tl spl){
		sp2 := hd spl;
		if(sp2.category == "" || sp2.text == "")
			return "spice entry with empty field";
	}

	seenids = nil;
	for(xl := cat.encounters; xl != nil; xl = tl xl){
		x := hd xl;
		if(x.id == "")
			return "encounter with empty id";
		duperr = dupcheck(seenids, x.id, "encounter");
		if(duperr != nil)
			return duperr;
		seenids = x.id :: seenids;
		if(x.enemies == nil)
			return "encounter "+x.id+": no enemies";
		for(el := x.enemies; el != nil; el = tl el)
			if(findenemy(cat, hd el) == nil)
				return "encounter "+x.id+": unknown enemy "+hd el;
	}
	seenids = nil;
	for(fl := cat.floors; fl != nil; fl = tl fl){
		f := hd fl;
		if(f.id == "")
			return "floor with empty id";
		duperr = dupcheck(seenids, f.id, "floor");
		if(duperr != nil)
			return duperr;
		seenids = f.id :: seenids;
		if(f.width <= 0 || f.height <= 0)
			return "floor "+f.id+": bad size";
		if(f.rate < 0 || f.rate > 100 || f.calm < 0)
			return "floor "+f.id+": bad rate/calm";
		if(f.lightpower < 0 || f.lightpower > 255 ||
			f.lightrange < 1 || f.lightrange > 12 ||
			f.ambient < 0 || f.ambient > 255 ||
			f.fog < 0 || f.fog > 255)
			return "floor "+f.id+": bad light/fog";
		if(cat.materials != nil && findmaterial(cat, f.material) == nil)
			return "floor "+f.id+": unknown material "+f.material;
		(nr, rows) := sys->tokenize(f.map, "\n");
		if(nr != f.height)
			return "floor "+f.id+": row count";
		e := 0;
		t := 0;
		stairs := 0;
		boss := 0;
		y := 0;
		for(rl := rows; rl != nil; rl = tl rl){
			row := hd rl;
			if(len row != f.width)
				return "floor "+f.id+": row width";
			for(x := 0; x < len row; x++){
				case row[x] {
				'E' =>	e++;
				'T' =>	t++;
				'>' =>	stairs++;
				'B' =>	boss++;
				'#' or '.' or '+' or '!' or '~' or 'H' or 'X' or 'C' or 'S' or 'N' =>
					;
				* =>
					return "floor "+f.id+": bad map character";
				}
			}
			y++;
		}
		if(e != 1)
			return "floor "+f.id+": needs one entrance";
		if(f.boss != ""){
			if(boss != 1)
				return "floor "+f.id+": needs one boss";
			if(findenemy(cat, f.boss) == nil &&
				findencounter(cat, f.boss) == nil)
				return "floor "+f.id+": unknown boss "+f.boss;
		}else if(stairs != 1 && f.depth > 0)
			return "floor "+f.id+": needs one stairs down";
		if(f.fixedgroup != "" && findencounter(cat, f.fixedgroup) == nil)
			return "floor "+f.id+": unknown fixed group "+f.fixedgroup;
		nchest := 0;
		for(cl := f.chests; cl != nil; cl = tl cl){
			(ix, item) := hd cl;
			if(ix < 0 || ix >= f.width * f.height)
				return "floor "+f.id+": chest index";
			if(finditem(cat, item) == nil)
				return "floor "+f.id+": chest item";
			# index -> row/col; rows is the tokenised map.
			rr := ix / f.width;
			cc := ix % f.width;
			rl2 := rows;
			for(k := 0; k < rr && rl2 != nil; k++)
				rl2 = tl rl2;
			if(rl2 == nil || cc >= len (hd rl2) || (hd rl2)[cc] != 'T')
				return "floor "+f.id+": chest not on a T";
			nchest++;
		}
		if(nchest != t)
			return "floor "+f.id+": chest count";
		start := -1;
		for(y = 0; y < f.height && start < 0; y++){
			row := getrow(rows, y);
			for(x := 0; x < len row; x++)
				if(row[x] == 'E'){
					start = y * f.width + x;
					break;
				}
		}
		if(start < 0)
			return "floor "+f.id+": no entrance";
		vis := reachable(rows, f.width, f.height, start);
		for(y = 0; y < f.height; y++){
			row := getrow(rows, y);
			for(x := 0; x < len row; x++)
				if((row[x] == 'T' || row[x] == '!' || row[x] == '>' || row[x] == 'B' || row[x] == 'X' || row[x] == 'C') &&
					!vis[y * f.width + x])
					return "floor "+f.id+": unreachable special cell";
		}
		for(wl := f.encounters; wl != nil; wl = tl wl){
			(eid, weight) := hd wl;
			if(weight <= 0 || findenemy(cat, eid) == nil)
				return "floor "+f.id+": bad encounter entry";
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

findfloor(cat: ref Catalog, id: string): ref Floor
{
	if(cat == nil)
		return nil;
	for(l := cat.floors; l != nil; l = tl l)
		if((hd l).id == id)
			return hd l;
	return nil;
}

floorbydepth(cat: ref Catalog, depth: int): ref Floor
{
	if(cat == nil)
		return nil;
	for(l := cat.floors; l != nil; l = tl l)
		if((hd l).depth == depth)
			return hd l;
	return nil;
}

findencounter(cat: ref Catalog, id: string): ref Encounter
{
	if(cat == nil)
		return nil;
	for(l := cat.encounters; l != nil; l = tl l)
		if((hd l).id == id)
			return hd l;
	return nil;
}

findcalling(cat: ref Catalog, id: string): ref Calling
{
	if(cat == nil)
		return nil;
	for(l := cat.callings; l != nil; l = tl l)
		if((hd l).id == id)
			return hd l;
	return nil;
}

findname(cat: ref Catalog, id: string): ref Name
{
	if(cat == nil)
		return nil;
	for(l := cat.names; l != nil; l = tl l)
		if((hd l).id == id)
			return hd l;
	return nil;
}

findnpc(cat: ref Catalog, id: string): ref NPC
{
	if(cat == nil)
		return nil;
	for(l := cat.npcs; l != nil; l = tl l)
		if((hd l).id == id)
			return hd l;
	return nil;
}

npcfor(cat: ref Catalog, floor: string): ref NPC
{
	if(cat == nil)
		return nil;
	for(l := cat.npcs; l != nil; l = tl l)
		if((hd l).where == floor)
			return hd l;
	for(l = cat.npcs; l != nil; l = tl l)
		if((hd l).where == "any")
			return hd l;
	return nil;
}

findmaterial(cat: ref Catalog, id: string): ref Material->M
{
	if(cat == nil)
		return nil;
	if(materialimpl == nil)
		inits();
	return materialimpl->find(cat.materials, id);
}

callingcount(cat: ref Catalog): int
{
	if(cat == nil)
		return 0;
	n := 0;
	for(l := cat.callings; l != nil; l = tl l)
		n++;
	return n;
}

callingat(cat: ref Catalog, i: int): ref Calling
{
	if(cat == nil || i < 0)
		return nil;
	l := cat.callings;
	for(; l != nil && i > 0; l = tl l)
		i--;
	if(l == nil)
		return nil;
	return hd l;
}

namecount(cat: ref Catalog): int
{
	if(cat == nil)
		return 0;
	n := 0;
	for(l := cat.names; l != nil; l = tl l)
		n++;
	return n;
}

nameat(cat: ref Catalog, i: int): string
{
	if(cat == nil || i < 0)
		return "";
	l := cat.names;
	for(; l != nil && i > 0; l = tl l)
		i--;
	if(l == nil)
		return "";
	return (hd l).name;
}

nameidat(cat: ref Catalog, i: int): string
{
	if(cat == nil || i < 0)
		return "";
	l := cat.names;
	for(; l != nil && i > 0; l = tl l)
		i--;
	if(l == nil)
		return "";
	return (hd l).id;
}
