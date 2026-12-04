implement Rumor;

include "data.m";
include "explore.m";
include "rumor.m";

rngmod: Rng;

inits()
{
	if(rngmod == nil)
		rngmod = load Rng Rng->PATH;
}

featurename(c: int): string
{
	case c {
	'T' =>	return "the chest";
	'!' =>	return "the fixed post";
	'>' =>	return "the stair down";
	'B' =>	return "the boss door";
	}
	return "the mark";
}

pickfeature(w: ref Explore->Walk, rng: ref Rng->State): ref Topic
{
	n := 0;
	for(y := 0; y < len w.rows; y++)
		for(x := 0; x < len w.rows[y]; x++){
			c := w.rows[y][x];
			if(c == 'T' || c == '!' || c == '>' || c == 'B')
				n++;
		}
	if(n == 0)
		return nil;
	k := rngmod->range(rng, n);
	for(y = 0; y < len w.rows; y++)
		for(x = 0; x < len w.rows[y]; x++){
			c := w.rows[y][x];
			if(c != 'T' && c != '!' && c != '>' && c != 'B')
				continue;
			if(k == 0)
				return ref Topic(FEATURE,
					"feature:"+string y+":"+string x,
					featurename(c));
			k = k - 1;
		}
	return nil;
}

pickitem(cat: ref Data->Catalog, rng: ref Rng->State): ref Topic
{
	n := 0;
	for(l := cat.items; l != nil; l = tl l)
		n++;
	if(n == 0)
		return nil;
	k := rngmod->range(rng, n);
	for(itl := cat.items; itl != nil; itl = tl itl){
		if(k == 0){
			it := hd itl;
			return ref Topic(ITEM, it.id, it.name);
		}
		k = k - 1;
	}
	return nil;
}

pickenemy(cat: ref Data->Catalog, rng: ref Rng->State): ref Topic
{
	n := 0;
	for(l := cat.enemies; l != nil; l = tl l)
		n++;
	if(n == 0)
		return nil;
	k := rngmod->range(rng, n);
	for(enl := cat.enemies; enl != nil; enl = tl enl){
		if(k == 0){
			e := hd enl;
			return ref Topic(ENEMY, e.id, e.name);
		}
		k = k - 1;
	}
	return nil;
}

choose(cat: ref Data->Catalog, walk: ref Explore->Walk,
	rng: ref Rng->State): (ref Topic, int)
{
	if(cat == nil || walk == nil || walk.f == nil || rng == nil)
		return (nil, 0);
	inits();
	if(rngmod == nil)
		return (nil, 0);
	kind := rngmod->range(rng, 6);
	t: ref Topic;
	case kind {
	FLOOR =>
		t = ref Topic(FLOOR, walk.f.id, walk.f.name);
	FEATURE =>
		t = pickfeature(walk, rng);
	ITEM =>
		t = pickitem(cat, rng);
	ENEMY =>
		t = pickenemy(cat, rng);
	STAIR =>
		t = ref Topic(STAIR, walk.f.id+":stairs", "the stair down");
	GOLD =>
		t = ref Topic(GOLD, "vault-gold", "the vault gold");
	}
	if(t == nil)
		t = ref Topic(FLOOR, walk.f.id, walk.f.name);
	truth := 0;
	if(rngmod->range(rng, 100) < 60)
		truth = 1;
	return (t, truth);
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

world(cat: ref Data->Catalog, walk: ref Explore->Walk, t: ref Topic,
	truth: int, npc: ref Data->NPC, party: string): string
{
	w := "Floor: "+walk.f.name+" (depth "+string walk.f.depth+")\n";
	w += "Player: ("+string walk.x+", "+string walk.y+"), steps "+
		string walk.steps+"\n";
	if(party != "")
		w += "Party: "+party+"\n";
	if(npc != nil)
		w += "NPC: "+npc.name+"\n";
	w += "Topic: "+t.name+" ("+kindname(t.kind)+")\n";
	if(truth)
		w += "Directive: this rumor is TRUE; the engine has verified "+
			"the topic exists.  Point at it.\n";
	else
		w += "Directive: this rumor is FALSE; the engine has planted "+
			"nothing.  State it as a plausible claim, not a fact.\n";
	w += "Describe only.  Do not invent state, items, places or outcomes.";
	return w;
}

request(t: ref Topic, npc: ref Data->NPC): string
{
	name := "the stranger";
	if(npc != nil)
		name = npc.name;
	return "The player asks "+name+" about "+t.name+".";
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
	return subst((hd cands).text, "{name}", t.name);
}

record(npcid: string, t: ref Topic, truth: int,
	text: string): ref Record
{
	return ref Record(npcid, t.name, text, t.kind, truth);
}
