implement Save;

include "sys.m";
	sys: Sys;

include "save.m";

vtab: Vtab;

rulesmod: Rules;
rngmod: Rng;

inits()
{
	if(sys == nil)
		sys = load Sys Sys->PATH;
	if(vtab == nil)
		vtab = load Vtab Vtab->PATH;
	if(rulesmod == nil)
		rulesmod = load Rules Rules->PATH;
	if(rngmod == nil)
		rngmod = load Rng Rng->PATH;
}

atoi(s: string): int
{
	v := 0;
	i := 0;
	if(len s > 0 && s[0] == '-'){
		i = 1;
	}
	for(; i < len s; i++){
		c := int s[i];
		if(c < '0' || c > '9')
			break;
		v = v * 10 + (c - '0');
	}
	if(len s > 0 && s[0] == '-')
		v = -v;
	return v;
}

joinrows(rows: array of string): string
{
	out := "";
	for(i := 0; i < len rows; i++){
		if(i > 0)
			out += "\n";
		out += rows[i];
	}
	return out;
}

splitrows(s: string): array of string
{
	out := array[0] of string;
	if(len s == 0)
		return out;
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

appendstr(l: list of string, s: string): list of string
{
	if(l == nil)
		return s :: nil;
	return hd l :: appendstr(tl l, s);
}

appendint(l: list of int, n: int): list of int
{
	if(l == nil)
		return n :: nil;
	return hd l :: appendint(tl l, n);
}

joinlist(l: list of string): string
{
	out := "";
	for(; l != nil; l = tl l){
		if(len out > 0)
			out += " ";
		out += hd l;
	}
	return out;
}

splitlist(s: string): list of string
{
	out: list of string;
	(n, toks) := sys->tokenize(s, " \t");
	for(; toks != nil; toks = tl toks)
		out = appendstr(out, hd toks);
	return out;
}

joinints(l: list of int): string
{
	out := "";
	for(; l != nil; l = tl l){
		if(len out > 0)
			out += " ";
		out += string hd l;
	}
	return out;
}

splitints(s: string): list of int
{
	out: list of int;
	(n, toks) := sys->tokenize(s, " \t");
	for(; toks != nil; toks = tl toks)
		out = appendint(out, atoi(hd toks));
	return out;
}

appendmember(a: array of ref Member, m: ref Member): array of ref Member
{
	n := array[len a + 1] of ref Member;
	n[0:] = a;
	n[len a] = m;
	return n;
}

appendlootitem(l: list of ref Rules->Item, i: ref Rules->Item):
	list of ref Rules->Item
{
	if(l == nil)
		return i :: nil;
	return hd l :: appendlootitem(tl l, i);
}

appendrumor(l: list of ref Rumor, r: ref Rumor): list of ref Rumor
{
	if(l == nil)
		return r :: nil;
	return hd l :: appendrumor(tl l, r);
}

appendstack(l: list of (string, int), x: (string, int)): list of (string, int)
{
	if(l == nil)
		return x :: nil;
	return hd l :: appendstack(tl l, x);
}

appendfloor(l: list of ref Explore->FloorState, f: ref Explore->FloorState): list of ref Explore->FloorState
{
	if(l == nil)
		return f :: nil;
	return hd l :: appendfloor(tl l, f);
}

newentry(): ref Vtab->Entry
{
	return ref Vtab->Entry(nil);
}

put(e: ref Vtab->Entry, k, v: string)
{
	vtab->set(e, k, v);
}

appendentry(l: list of ref Vtab->Entry, e: ref Vtab->Entry): list of ref Vtab->Entry
{
	if(l == nil)
		return e :: nil;
	return hd l :: appendentry(tl l, e);
}

# FNV-1a over the serialised text, decimal.  Covers every field,
# so a torn or edited save is refused instead of loading wrong.
checksum(s: string): string
{
	h: big = big 2166136261;
	b := array of byte s;
	for(i := 0; i < len b; i++){
		h = h ^ big int b[i];
		h = (h * big 16777619) & big 4294967295;
	}
	return string h;
}

# ---- encode -------------------------------------------------------

encode(r: ref Run): string
{
	inits();
	if(r == nil)
		return "";
	tab := ref Vtab->Tab("vaultfall-save", "kind" :: "id" :: nil, nil);

	meta := newentry();
	put(meta, "kind", "meta");
	put(meta, "version", string VERSION);
	put(meta, "seed", string r.seed);
	put(meta, "rng", r.rng);
	put(meta, "gold", string r.gold);
	put(meta, "floor", r.floor);
	put(meta, "x", string r.x);
	put(meta, "y", string r.y);
	put(meta, "facing", string r.facing);
	put(meta, "steps", string r.steps);
	put(meta, "calmsteps", string r.calmsteps);
	put(meta, "complete", string r.complete);
	put(meta, "trailseed", string r.trailseed);
	put(meta, "trailmode", string r.trailmode);
	put(meta, "playtime", string r.playtime);
	tab.entries = appendentry(tab.entries, meta);

	for(i := 0; i < len r.party; i++){
		m := r.party[i];
		if(m == nil || m.c == nil)
			continue;
		c := m.c;
		e := newentry();
		put(e, "kind", "pc");
		put(e, "id", string i);
		put(e, "name", c.name);
		put(e, "calling", c.calling);
		put(e, "level", string c.level);
		put(e, "xp", string c.xp);
		put(e, "points", string c.points);
		put(e, "physical", string c.stats.physical);
		put(e, "agility", string c.stats.agility);
		put(e, "willpower", string c.stats.willpower);
		put(e, "charisma", string c.stats.charisma);
		put(e, "intelligence", string c.stats.intelligence);
		put(e, "bphysical", string c.bonus.physical);
		put(e, "bagility", string c.bonus.agility);
		put(e, "bwillpower", string c.bonus.willpower);
		put(e, "bcharisma", string c.bonus.charisma);
		put(e, "bintelligence", string c.bonus.intelligence);
		put(e, "hp", string c.hp);
		put(e, "magic", string c.magic);
		put(e, "psycho", string c.psycho);
		put(e, "weapon", c.weapon);
		put(e, "armor", c.armor);
		put(e, "charm", c.charm);
		put(e, "helm", c.helm);
		put(e, "boots", c.boots);
		put(e, "gloves", c.gloves);
		put(e, "ring", c.ring);
		put(e, "amulet", c.amulet);
		put(e, "innate", c.innate);
		put(e, "abilities", joinlist(m.abilities));
		eff := "";
		for(el := c.effects; el != nil; el = tl el){
			x := hd el;
			if(eff != "")
				eff += " ";
			eff += sys->sprint("%s:%d:%d:%d:%d:%d", x.id, x.kind, x.stat, x.delta, x.magnitude, x.turns);
		}
		if(eff != "")
			put(e, "effects", eff);
		tab.entries = appendentry(tab.entries, e);
	}

	for(l := r.bag; l != nil; l = tl l){
		(id, count) := hd l;
		e := newentry();
		put(e, "kind", "inv");
		put(e, "id", id);
		put(e, "count", string count);
		tab.entries = appendentry(tab.entries, e);
	}

	for(sl := r.sold; sl != nil; sl = tl sl){
		(sid, sn) := hd sl;
		e := newentry();
		put(e, "kind", "sold");
		put(e, "id", sid);
		put(e, "count", string sn);
		tab.entries = appendentry(tab.entries, e);
	}

	for(qul := r.quests; qul != nil; qul = tl qul){
		q := hd qul;
		e := newentry();
		put(e, "kind", "quest");
		put(e, "id", string q.seed);
		put(e, "qkind", string q.kind);
		put(e, "depth", string q.depth);
		put(e, "gold", string q.gold);
		put(e, "state", string q.state);
		put(e, "trail", string q.trail);
		put(e, "name", q.name);
		tab.entries = appendentry(tab.entries, e);
	}

	for(fl := r.floors; fl != nil; fl = tl fl){
		f := hd fl;
		e := newentry();
		put(e, "kind", "floor");
		put(e, "id", f.id);
		put(e, "seen", joinrows(f.seen));
		put(e, "opened", joinints(f.opened));
		put(e, "cleared", joinints(f.cleared));
		put(e, "bossdone", string f.bossdone);
		tab.entries = appendentry(tab.entries, e);
	}
	for(ll := r.loot; ll != nil; ll = tl ll){
		li := hd ll;
		e := newentry();
		put(e, "kind", "loot");
		put(e, "id", li.id);
		put(e, "name", li.name);
		put(e, "slot", li.slot);
		put(e, "use", li.use);
		put(e, "stat", li.stat);
		put(e, "text", li.text);
		put(e, "wtype", li.wtype);
		put(e, "power", string li.power);
		put(e, "scale", string li.scale);
		put(e, "defense", string li.defense);
		put(e, "stackable", string li.stackable);
		put(e, "price", string li.price);
		put(e, "physical", string li.physical);
		put(e, "agility", string li.agility);
		put(e, "willpower", string li.willpower);
		put(e, "charisma", string li.charisma);
		put(e, "intelligence", string li.intelligence);
		put(e, "rarity", li.rarity);
		put(e, "generated", string li.generated);
		put(e, "ilevel", string li.ilevel);
		req := "";
		for(ql := li.requires; ql != nil; ql = tl ql){
			(qs, qn) := hd ql;
			if(req != "")
				req += " ";
			req += qs + ":" + string qn;
		}
		put(e, "requires", req);
		put(e, "smoke", li.smoke);
		tab.entries = appendentry(tab.entries, e);
	}
	for(rl := r.rumors; rl != nil; rl = tl rl){
		rr := hd rl;
		e := newentry();
		put(e, "kind", "rumor");
		put(e, "npcid", rr.npcid);
		put(e, "topic", rr.topic);
		put(e, "text", rr.text);
		put(e, "rkind", string rr.kind);
		put(e, "truth", string rr.truth);
		tab.entries = appendentry(tab.entries, e);
	}
	for(kl := r.facts; kl != nil; kl = tl kl){
		f := hd kl;
		e := newentry();
		put(e, "kind", "fact");
		put(e, "verb", f.verb);
		put(e, "who", f.who);
		put(e, "name", f.what);
		put(e, "place", f.place);
		put(e, "day", string f.day);
		tab.entries = appendentry(tab.entries, e);
	}
	# Stamp the checksum last: hash the text with the field
	# blank, then write the hash into the same field.
	put(meta, "checksum", "");
	blank := vtab->serialise(tab);
	put(meta, "checksum", checksum(blank));
	return vtab->serialise(tab);
}

# ---- decode -------------------------------------------------------

requirements(s: string): list of (string, int)
{
	out: list of (string, int);
	(nil, toks) := sys->tokenize(s, " ");
	for(; toks != nil; toks = tl toks){
		(n, f) := sys->tokenize(hd toks, ":");
		if(n == 2)
			out = (hd f, atoi(hd tl f)) :: out;
	}
	return out;
}

# What a drink has left in someone, until the next fight or a night's sleep.
drunk(s: string): list of ref Rules->Applied
{
	out: list of ref Rules->Applied;
	(nil, toks) := sys->tokenize(s, " ");
	for(; toks != nil; toks = tl toks){
		(n, f) := sys->tokenize(hd toks, ":");
		if(n != 6)
			continue;
		v := array[5] of int;
		id := hd f;
		f = tl f;
		for(i := 0; i < 5; i++){
			v[i] = atoi(hd f);
			f = tl f;
		}
		if(v[4] <= 0 || v[4] > 20)
			continue;
		out = ref Rules->Applied(id, v[0], v[1], v[2], v[3], v[4]) :: out;
	}
	back: list of ref Rules->Applied;
	for(; out != nil; out = tl out)
		back = hd out :: back;
	return back;
}

decodechar(e: ref Vtab->Entry): (ref Member, string)
{
	stats := Rules->Stats(atoi(vtab->get(e, "physical")),
		atoi(vtab->get(e, "agility")),
		atoi(vtab->get(e, "willpower")),
		atoi(vtab->get(e, "charisma")),
		atoi(vtab->get(e, "intelligence")));
	c := rulesmod->newcharacter(vtab->get(e, "name"),
		vtab->get(e, "calling"), stats, vtab->get(e, "innate"));
	c.bonus = Rules->Stats(atoi(vtab->get(e, "bphysical")),
		atoi(vtab->get(e, "bagility")),
		atoi(vtab->get(e, "bwillpower")),
		atoi(vtab->get(e, "bcharisma")),
		atoi(vtab->get(e, "bintelligence")));
	c.level = atoi(vtab->get(e, "level"));
	c.xp = atoi(vtab->get(e, "xp"));
	c.points = atoi(vtab->get(e, "points"));
	c.hp = atoi(vtab->get(e, "hp"));
	c.magic = atoi(vtab->get(e, "magic"));
	c.psycho = atoi(vtab->get(e, "psycho"));
	c.weapon = vtab->get(e, "weapon");
	c.armor = vtab->get(e, "armor");
	c.charm = vtab->get(e, "charm");
	c.helm = vtab->get(e, "helm");
	c.boots = vtab->get(e, "boots");
	c.gloves = vtab->get(e, "gloves");
	c.ring = vtab->get(e, "ring");
	c.amulet = vtab->get(e, "amulet");
	c.effects = drunk(vtab->get(e, "effects"));
	c.guarding = 0;
	rulesmod->clampcurrent(c);
	return (ref Member(c, splitlist(vtab->get(e, "abilities"))), nil);
}

decode(text: string): (ref Run, string)
{
	inits();
	tab := vtab->parse(text);
	if(tab == nil)
		return (nil, "save: no schema");
	if(tab.schema != "vaultfall-save")
		return (nil, "save: wrong schema");
	meta := vtab->find(tab, "kind", "meta");
	if(meta == nil)
		return (nil, "save: no meta");
	version := atoi(vtab->get(meta, "version"));
	if(version < 1 || version > VERSION)
		return (nil, "save: unsupported version "+string version);
	if(version >= 4){
		want := vtab->get(meta, "checksum");
		if(want == "")
			return (nil, "save: missing checksum");
		vtab->set(meta, "checksum", "");
		if(checksum(vtab->serialise(tab)) != want)
			return (nil, "save: checksum mismatch");
	}
	rngs := vtab->get(meta, "rng");
	r := rngmod->restore(rngs);
	if(r == nil)
		return (nil, "save: bad rng state");

	slots := array[4] of ref Member;
	np := 0;
	for(l := tab.entries; l != nil; l = tl l){
		e := hd l;
		if(vtab->get(e, "kind") != "pc")
			continue;
		slot := atoi(vtab->get(e, "id"));
		if(slot < 0 || slot > 3 || slots[slot] != nil)
			return (nil, "save: bad party slot");
		(m, err) := decodechar(e);
		if(err != nil)
			return (nil, err);
		if(m == nil || m.c == nil)
			return (nil, "save: bad party member");
		slots[slot] = m;
		np++;
	}
	if(np == 0 || np > 4)
		return (nil, "save: party size");
	party := array[np] of ref Member;
	k := 0;
	for(i := 0; i < 4; i++)
		if(slots[i] != nil){
			party[k] = slots[i];
			k++;
		}

	bag: list of (string, int);
	for(l = tab.entries; l != nil; l = tl l){
		e := hd l;
		if(vtab->get(e, "kind") != "inv")
			continue;
		id := vtab->get(e, "id");
		count := atoi(vtab->get(e, "count"));
		if(id == "" || count <= 0)
			return (nil, "save: bad inventory entry");
		bag = appendstack(bag, (id, count));
	}

	floors: list of ref Explore->FloorState;
	for(l = tab.entries; l != nil; l = tl l){
		e := hd l;
		if(vtab->get(e, "kind") != "floor")
			continue;
		id := vtab->get(e, "id");
		if(id == "")
			return (nil, "save: bad floor entry");
		floors = appendfloor(floors,
			ref Explore->FloorState(id, splitrows(vtab->get(e, "seen")),
				splitints(vtab->get(e, "opened")),
				splitints(vtab->get(e, "cleared")),
				atoi(vtab->get(e, "bossdone"))));
	}
	loot: list of ref Rules->Item;
	for(l = tab.entries; l != nil; l = tl l){
		e := hd l;
		if(vtab->get(e, "kind") != "loot")
			continue;
		id := vtab->get(e, "id");
		if(id == "")
			return (nil, "save: bad loot entry");
		loot = appendlootitem(loot,
			ref Rules->Item(id, vtab->get(e, "name"),
				vtab->get(e, "slot"), vtab->get(e, "use"),
				vtab->get(e, "stat"), vtab->get(e, "text"),
				vtab->get(e, "wtype"),
				atoi(vtab->get(e, "power")),
				atoi(vtab->get(e, "scale")),
				atoi(vtab->get(e, "defense")),
				atoi(vtab->get(e, "stackable")),
				atoi(vtab->get(e, "price")),
				atoi(vtab->get(e, "physical")),
				atoi(vtab->get(e, "agility")),
				atoi(vtab->get(e, "willpower")),
				atoi(vtab->get(e, "charisma")),
				atoi(vtab->get(e, "intelligence")),
				vtab->get(e, "rarity"),
				atoi(vtab->get(e, "generated")),
				atoi(vtab->get(e, "ilevel")), 0,
				requirements(vtab->get(e, "requires")),
				vtab->get(e, "smoke")));
	}
	rumors: list of ref Rumor;
	for(l = tab.entries; l != nil; l = tl l){
		e := hd l;
		if(vtab->get(e, "kind") != "rumor")
			continue;
		npcid := vtab->get(e, "npcid");
		text := vtab->get(e, "text");
		# Empty text is a told-marker (vaultfall mark()), not
		# corruption; rejecting it made every later load fail.
		if(npcid == "")
			return (nil, "save: bad rumor");
		rumors = appendrumor(rumors,
			ref Rumor(npcid, vtab->get(e, "topic"), text,
				atoi(vtab->get(e, "rkind")),
				atoi(vtab->get(e, "truth"))));
	}
	# Saves before shops kept stock have no sold entries: full shelves.
	sold: list of (string, int);
	for(l = tab.entries; l != nil; l = tl l){
		e := hd l;
		if(vtab->get(e, "kind") != "sold")
			continue;
		sn := atoi(vtab->get(e, "count"));
		if(sn < 0)
			return (nil, "save: bad sold count");
		sold = (vtab->get(e, "id"), sn) :: sold;
	}
	# Saves before the board gave work have no quest entries.
	back: list of ref Quest;
	for(l = tab.entries; l != nil; l = tl l){
		e := hd l;
		if(vtab->get(e, "kind") != "quest")
			continue;
		q := ref Quest(atoi(vtab->get(e, "qkind")), atoi(vtab->get(e, "id")),
			atoi(vtab->get(e, "depth")), atoi(vtab->get(e, "gold")),
			atoi(vtab->get(e, "state")), atoi(vtab->get(e, "trail")),
			vtab->get(e, "name"));
		if(q.kind < QHUNT || q.kind > QFIND || q.state < QTAKEN || q.state > QPAID ||
			q.depth < 1 || q.gold < 0 || q.name == "")
			return (nil, "save: bad quest");
		back = q :: back;
	}
	quests: list of ref Quest;
	for(; back != nil; back = tl back)
		quests = hd back :: quests;
	# Saves before the town heard news have no facts.
	fback, facts: list of ref Fact;
	for(l = tab.entries; l != nil; l = tl l){
		e := hd l;
		if(vtab->get(e, "kind") != "fact")
			continue;
		if(vtab->get(e, "verb") == "")
			return (nil, "save: bad fact");
		fback = ref Fact(vtab->get(e, "verb"), vtab->get(e, "who"), vtab->get(e, "name"),
			vtab->get(e, "place"), atoi(vtab->get(e, "day"))) :: fback;
	}
	for(; fback != nil; fback = tl fback)
		facts = hd fback :: facts;
	floor := vtab->get(meta, "floor");
	if(floor == "")
		return (nil, "save: no current floor");
	facing := 0;
	if(version >= 2){
		facing = atoi(vtab->get(meta, "facing"));
		if(facing < 0 || facing > 3)
			return (nil, "save: bad facing");
	}

	trailseed := 0;
	trailmode := 0;
	if(version >= 3){
		trailseed = atoi(vtab->get(meta, "trailseed"));
		trailmode = atoi(vtab->get(meta, "trailmode"));
		if(trailseed < 0 || (trailmode != 0 && trailmode != 1))
			return (nil, "save: bad trail seed");
	}
	return (ref Run(big vtab->get(meta, "seed"), rngs,
		atoi(vtab->get(meta, "gold")), floor,
		atoi(vtab->get(meta, "x")), atoi(vtab->get(meta, "y")),
		facing,
		atoi(vtab->get(meta, "steps")), atoi(vtab->get(meta, "calmsteps")),
		atoi(vtab->get(meta, "complete")),
		trailseed, trailmode,
		big vtab->get(meta, "playtime"),
		party, bag, floors, loot, rumors, sold, quests, facts), nil);
}

# ---- files --------------------------------------------------------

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

writefile(path, text: string): string
{
	inits();
	fd := sys->create(path, Sys->OWRITE, 8r600);
	if(fd == nil)
		return path+": "+sys->sprint("%r");
	b := array of byte text;
	if(sys->write(fd, b, len b) != len b)
		return path+": short write";
	return nil;
}

dirpath(dir, name: string): string
{
	if(len dir > 0 && dir[len dir - 1] == '/')
		return dir + name;
	return dir + "/" + name;
}

readcur(dir: string): int
{
	(s, err) := readfile(dirpath(dir, "save.cur"));
	if(err != nil || len s == 0)
		return -1;
	n := atoi(s);
	if(n != 0 && n != 1)
		return -1;
	return n;
}

store(dir: string, r: ref Run): string
{
	inits();
	if(r == nil)
		return "save: nil run";
	cur := readcur(dir);
	slot := 0;
	if(cur >= 0)
		slot = 1 - cur;
	text := encode(r);
	if(text == "")
		return "save: encode failed";
	e := writefile(dirpath(dir, "save."+string slot), text);
	if(e != nil)
		return "save slot: "+e;
	return writefile(dirpath(dir, "save.cur"), string slot+"\n");
}

loadslot(dir: string, slot: int): (ref Run, string)
{
	(text, err) := readfile(dirpath(dir, "save."+string slot));
	if(err != nil)
		return (nil, err);
	return decode(text);
}

loaddir(dir: string): (ref Run, string)
{
	inits();
	cur := readcur(dir);
	if(cur >= 0){
		(r, err) := loadslot(dir, cur);
		if(err == nil)
			return (r, nil);
		(r2, err2) := loadslot(dir, 1 - cur);
		if(err2 == nil)
			return (r2, nil);
		return (nil, "both save slots failed: "+err+" / "+err2);
	}
	# Missing save.cur: try both slots.
	(r, err) := loadslot(dir, 0);
	if(err == nil)
		return (r, nil);
	(r2, err2) := loadslot(dir, 1);
	if(err2 == nil)
		return (r2, nil);
	return (nil, "both save slots failed: "+err+" / "+err2);
}
