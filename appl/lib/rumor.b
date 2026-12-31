implement Rumor;

include "data.m";
include "explore.m";
include "rumor.m";
include "spice.m";
include "loot.m";

datamod: Data;
exploremod: Explore;
rngmod: Rng;
spicemod: Spice;
lootmod: Loot;

inits()
{
	if(datamod == nil)
		datamod = load Data Data->PATH;
	if(exploremod == nil)
		exploremod = load Explore Explore->PATH;
	if(rngmod == nil)
		rngmod = load Rng Rng->PATH;
	if(spicemod == nil)
		spicemod = load Spice Spice->PATH;
	if(lootmod == nil)
		lootmod = load Loot Loot->PATH;
}

featurename(c: int): string
{
	case c {
	'T' =>	return "the chest";
	'!' =>	return "the fixed post";
	'>' =>	return "the stair down";
	'B' =>	return "the boss door";
	'<' =>	return "the stair up";
	}
	return "the mark";
}

# Compass + rough distance from the player to a cell, in the
# words an NPC would use: "north-east, a short walk".
compass(dx, dy: int): string
{
	ns := "";
	ew := "";
	if(dy < 0)
		ns = "north";
	else if(dy > 0)
		ns = "south";
	if(dx > 0)
		ew = "east";
	else if(dx < 0)
		ew = "west";
	if(ns != "" && ew != "")
		return ns + "-" + ew;
	if(ns != "")
		return ns;
	if(ew != "")
		return ew;
	return "right here";
}

cellopened(w: ref Explore->Walk, x, y: int): int
{
	idx := y * w.f.width + x;
	for(l := w.state.opened; l != nil; l = tl l)
		if(hd l == idx)
			return 1;
	return 0;
}

hintfor(w: ref Explore->Walk, x, y: int): string
{
	up := exploremod->level(w.f, x, y) - exploremod->level(w.f, w.x, w.y);
	if(up > 0)
		return "up the ladder";
	if(up < 0)
		return "down the ladder";
	dx := x - w.x;
	dy := y - w.y;
	d := dx;
	if(d < 0)
		d = -d;
	dy2 := dy;
	if(dy2 < 0)
		dy2 = -dy2;
	d += dy2;
	band := "a long walk";
	if(d <= 3)
		band = "a few steps";
	else if(d <= 8)
		band = "a short walk";
	if(dx == 0 && dy == 0)
		return "right here";
	return compass(dx, dy) + ", " + band;
}

appendcand(l: list of ref Topic, tr: list of int,
	t: ref Topic, truth: int): (list of ref Topic, list of int)
{
	return (t :: l, truth :: tr);
}

countcands(l: list of ref Topic): int
{
	n := 0;
	for(; l != nil; l = tl l)
		n++;
	return n;
}

choose(cat: ref Data->Catalog, walk: ref Explore->Walk,
	rng: ref Rng->State): (ref Topic, int)
{
	if(cat == nil || walk == nil || walk.f == nil || rng == nil)
		return (nil, 0);
	inits();
	if(rngmod == nil)
		return (nil, 0);
	# True candidates come only from this floor: unopened
	# features, its stairs, its encounter table, its nature.
	tc: list of ref Topic;
	tt: list of int;
	for(y := 0; y < len walk.rows; y++)
		for(x := 0; x < len walk.rows[y]; x++){
			c := walk.rows[y][x];
			hint := hintfor(walk, x, y);
			if(c == '>')
				(tc, tt) = appendcand(tc, tt, ref Topic(STAIR,
					walk.f.id+":stairs", "the stair down", hint), 1);
			else if(c == 'T' && !cellopened(walk, x, y))
				(tc, tt) = appendcand(tc, tt, ref Topic(FEATURE,
					"feature:"+string y+":"+string x,
					"the chest", hint), 1);
			else if(c == 'P')
				(tc, tt) = appendcand(tc, tt, ref Topic(FEATURE,
					"feature:"+string y+":"+string x,
					"the deep portal", hint), 1);
			else if(c == 'B')
				(tc, tt) = appendcand(tc, tt, ref Topic(FEATURE,
					"feature:"+string y+":"+string x,
					"the boss door", hint), 1);
			else if(c == 'L' && !cellopened(walk, x, y))
				(tc, tt) = appendcand(tc, tt, ref Topic(FEATURE,
					"feature:"+string y+":"+string x,
					"a seal lever", hint), 1);
		}
	for(el := walk.f.encounters; el != nil; el = tl el){
		e := datamodfind(cat, (hd el).t0);
		if(e != nil)
			(tc, tt) = appendcand(tc, tt, ref Topic(ENEMY,
				e.id, e.name, e.text), 1);
	}
	# The held item: a super monster on this floor carries
	# it, and the rumor names the prize.
	hold := holder(cat, walk.f);
	if(hold != nil)
		(tc, tt) = appendcand(tc, tt, ref Topic(ITEM,
			"holder:" + walk.f.id, hold.itemname,
			"somewhere on this floor"), 1);
	fact := "the dark is honest here";
	case walk.f.material {
	"stone" =>	fact = "the stone sweats cold water";
	"metal" =>	fact = "the walls tick with heat";
	"plank" =>	fact = "the boards give underfoot";
	"ash" =>	fact = "ash sifts through the cracks";
	"alloy" =>	fact = "the lamps still come on for someone";
	"brood" =>	fact = "the walls are warm, and give a little";
	}
	if(walk.f.depth >= 7 && walk.f.material != "alloy" && walk.f.material != "brood")
		fact = "the dark down here moves when unwatched";
	(tc, tt) = appendcand(tc, tt, ref Topic(FLOOR,
		walk.f.id, walk.f.name, fact), 1);
	# Lies are specific: a second stair that is not there, an
	# enemy that does not hunt this floor.
	fc: list of ref Topic;
	dx := 1;
	if(rngmod->range(rng, 2) == 0)
		dx = -1;
	dy := 1;
	if(rngmod->range(rng, 2) == 0)
		dy = -1;
	fc = ref Topic(STAIR, walk.f.id+":second-stair",
		"a second stair", compass(dx, dy) + ", a short walk") :: fc;
	foreign := pickforeign(cat, walk, rng);
	if(foreign != nil)
		fc = foreign :: fc;
	if(rngmod->range(rng, 100) < 25 && fc != nil){
		k := rngmod->range(rng, countcands(fc));
		for(; k > 0; k--)
			fc = tl fc;
		return (hd fc, 0);
	}
	k := rngmod->range(rng, countcands(tc));
	tt2 := tt;
	for(; k > 0; k--){
		tc = tl tc;
		tt2 = tl tt2;
	}
	return (hd tc, hd tt2);
}

datamodfind(cat: ref Data->Catalog, id: string): ref Data->Enemy
{
	for(l := cat.enemies; l != nil; l = tl l)
		if((hd l).id == id)
			return hd l;
	return nil;
}

pickforeign(cat: ref Data->Catalog, walk: ref Explore->Walk,
	rng: ref Rng->State): ref Topic
{
	# An enemy that does not hunt this floor.
	n := 0;
	for(l := cat.enemies; l != nil; l = tl l){
		id := (hd l).id;
		hunts := 0;
		for(el := walk.f.encounters; el != nil; el = tl el)
			if((hd el).t0 == id)
				hunts = 1;
		if(!hunts)
			n++;
	}
	if(n == 0)
		return nil;
	k := rngmod->range(rng, n);
	for(l2 := cat.enemies; l2 != nil; l2 = tl l2){
		id2 := (hd l2).id;
		hunts2 := 0;
		for(el2 := walk.f.encounters; el2 != nil; el2 = tl el2)
			if((hd el2).t0 == id2)
				hunts2 = 1;
		if(hunts2)
			continue;
		if(k == 0){
			e := hd l2;
			return ref Topic(ENEMY, e.id, e.name, "");
		}
		k--;
	}
	return nil;
}



holderitemrng(cat: ref Data->Catalog, f: ref Explore->Floor,
	srng: ref Rng->State): ref Rules->Item
{
	forced := "";
	if(f.depth >= 8)
		forced = "epic";
	else if(f.depth >= 4)
		forced = "rare";
	level := f.depth;
	if(level < 1)
		level = 1;
	return lootmod->gen(cat, srng, level, forced);
}

holderitem(cat: ref Data->Catalog, f: ref Explore->Floor):
	ref Rules->Item
{
	if(cat == nil || f == nil)
		return nil;
	inits();
	if(rngmod == nil || lootmod == nil)
		return nil;
	return holderitemrng(cat, f,
		rngmod->new(big hash(f.id + ":holder")));
}

holder(cat: ref Data->Catalog, f: ref Explore->Floor): ref Holder
{
	if(cat == nil || f == nil || f.encounters == nil)
		return nil;
	inits();
	if(rngmod == nil || lootmod == nil)
		return nil;
	# Pure in the floor: seeded from its id, so every
	# caller (rumor, battle, reward) derives the same holder.
	srng := rngmod->new(big hash(f.id + ":holder"));
	li := holderitemrng(cat, f, srng);
	if(li == nil)
		return nil;
	total := 0;
	for(l := f.encounters; l != nil; l = tl l)
		total += (hd l).t1;
	if(total <= 0)
		return nil;
	sel := rngmod->range(srng, total);
	enemyid := "";
	for(l2 := f.encounters; l2 != nil; l2 = tl l2){
		(eid, w) := hd l2;
		if(sel < w){
			enemyid = eid;
			break;
		}
		sel -= w;
	}
	if(enemyid == "")
		return nil;
	name := "";
	# The name is of this run's floor, by the seed its rooms were
	# built from: another run meets another monster here.
	if(spicemod != nil)
		name = spicemod->person(rngmod->new(big hash(f.id +
			":name") + big f.roomseed));
	if(name == "")
		name = "Nameless";
	epi := "";
	if(spicemod != nil)
		epi = spicemod->draw(cat, "bodyprefixes", srng);
	if(epi == "")
		epi = "marked";
	return ref Holder(enemyid, li.id, li.name,
		name + " the " + epi);
}

kindname(kind: int): string
{
	case kind {
	FLOOR =>	return "floor";
	FEATURE =>	return "feature";
	ITEM =>	return "item";
	ENEMY =>	return "enemy";
	STAIR =>	return "stair";
	GOLD =>	return "gold";
	}
	return "floor";
}

findfrom(s: string, start: int, pat: string): int
{
	if(len pat == 0 || start < 0)
		return -1;
	for(i := start; i + len pat <= len s; i++)
		if(s[i:i+len pat] == pat)
			return i;
	return -1;
}

subst(s: string, pat, val: string): string
{
	out := "";
	i := 0;
	for(;;){
		j := findfrom(s, i, pat);
		if(j < 0){
			out += s[i:];
			break;
		}
		out += s[i:j] + val;
		i = j + len pat;
	}
	return out;
}

hash(s: string): int
{
	h := 0;
	for(i := 0; i < len s; i++)
		h = (h*31 + int s[i]) & 16r7FFFFFFF;
	# Mix the high bits down: names that differ only in
	# their first letters must not land on the same template.
	h = (h ^ (h >> 13)) & 16r7FFFFFFF;
	h = (h*17 + (h >> 7)) & 16r7FFFFFFF;
	return h;
}

fallback(cat: ref Data->Catalog, t: ref Topic, truth: int): string
{
	if(cat == nil || t == nil)
		return "I have heard nothing worth repeating.";
	k := kindname(t.kind);
	cands: list of ref Data->RumorTemplate;
	for(l := cat.rumors; l != nil; l = tl l){
		r := hd l;
		if(r.kind == k && r.truth == truth)
			cands = r :: cands;
	}
	if(cands == nil)
		return "I have heard of "+t.name+", but I cannot say more.";
	n := 0;
	for(cl := cands; cl != nil; cl = tl cl)
		n++;
	idx := hash(t.name) % n;
	for(; idx > 0; idx = idx - 1)
		cands = tl cands;
	text := subst(subst((hd cands).text, "{name}", t.name),
		"{hint}", t.hint);
	# Some tellings open with a gossip lead-in from the
	# spice, hashed so the same topic opens the same way.
	if(spicemod != nil && hash(t.name + "lead") % 5 < 2){
		lead := spicemod->drawh(cat, "gossip.leadins",
			t.name);
		if(len lead > 0 && len text > 0){
			body := text;
			# Lead-ins that end mid-sentence ("...and ")
			# want the next word lower-case.
			if(len lead < 3 || lead[len lead - 3:] != ".  "){
				c := int body[0];
				if(c >= 'A' && c <= 'Z'){
					# string(int) prints the code as digits
					# (the "116here" bug); go through bytes
					# so the letter itself is spliced in.
					bs := array of byte body;
					bs[0] = byte (c + 32);
					body = string bs;
				}
			}
			text = lead + body;
		}
	}
	# Slot assembly, the Qud way: most rumors also draw a
	# closing sentence from the coda list, chosen by a
	# different hash so core and coda vary independently.
	codas: list of ref Data->RumorTemplate;
	for(l2 := cat.rumors; l2 != nil; l2 = tl l2)
		if((hd l2).kind == "coda")
			codas = (hd l2) :: codas;
	if(codas != nil){
		m := 0;
		for(cl2 := codas; cl2 != nil; cl2 = tl cl2)
			m++;
		h2 := hash(t.name + t.hint + "coda");
		if(h2 % 4 != 0){
			cod := "";
			if(spicemod != nil && h2 % 3 == 0)
				cod = spicemod->drawh(cat,
					"proverbs", t.name);
			if(len cod == 0){
				j := h2 % m;
				cl3 := codas;
				for(; j > 0; j--)
					cl3 = tl cl3;
				cod = (hd cl3).text;
			}
			text += "  " + subst(cod, "{name}", t.name);
		}
	}
	return text;
}

record(npcid: string, t: ref Topic, truth: int,
	text: string): ref Record
{
	return ref Record(npcid, t.name, text, t.kind, truth);
}
