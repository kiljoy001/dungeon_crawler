implement Dialog;

include "sys.m";
	sys: Sys;

include "vtab.m";

include "dialog.m";

vtab: Vtab;

inits()
{
	if(sys == nil)
		sys = load Sys Sys->PATH;
	if(vtab == nil)
		vtab = load Vtab Vtab->PATH;
}

appendstr(l: list of string, s: string): list of string
{
	if(l == nil)
		return s :: nil;
	return hd l :: appendstr(tl l, s);
}

appendnode(l: list of ref Node, n: ref Node): list of ref Node
{
	if(l == nil)
		return n :: nil;
	return hd l :: appendnode(tl l, n);
}

parsechoices(s: string): list of (string, string)
{
	out: list of (string, string);
	if(len s == 0)
		return nil;
	(n, toks) := sys->tokenize(s, " \t");
	for(; toks != nil; toks = tl toks){
		(nn, parts) := sys->tokenize(hd toks, ":");
		if(nn != 2)
			return nil;
		out = appendpair(out, (hd parts, hd tl parts));
	}
	return out;
}

appendpair(l: list of (string, string), p: (string, string)): list of (string, string)
{
	if(l == nil)
		return p :: nil;
	return hd l :: appendpair(tl l, p);
}

findnode(nodes: list of ref Node, id: string): ref Node
{
	for(; nodes != nil; nodes = tl nodes)
		if((hd nodes).id == id)
			return hd nodes;
	return nil;
}

loadtext(text, start: string): (ref Runner, string)
{
	inits();
	if(sys == nil || vtab == nil)
		return (nil, "dialog: cannot load modules");
	tab := vtab->parse(text);
	if(tab == nil)
		return (nil, "dialog: no schema");
	if(tab.schema != "dialog")
		return (nil, "dialog: wrong schema");
	nodes: list of ref Node;
	for(l := tab.entries; l != nil; l = tl l){
		e := hd l;
		id := vtab->get(e, "id");
		if(id == "")
			return (nil, "dialog: empty node id");
		if(findnode(nodes, id) != nil)
			return (nil, "dialog: duplicate node "+id);
		chs := parsechoices(vtab->get(e, "choices"));
		if(chs == nil && len vtab->get(e, "choices") > 0)
			return (nil, "dialog: bad choices in "+id);
		nodes = appendnode(nodes, ref Node(id, vtab->get(e, "text"),
			vtab->get(e, "next"), chs));
	}
	if(nodes == nil)
		return (nil, "dialog: no nodes");
	for(dl := nodes; dl != nil; dl = tl dl){
		n := hd dl;
		if(n.nextid != "" && findnode(nodes, n.nextid) == nil)
			return (nil, "dialog: unknown next "+n.id+" -> "+n.nextid);
		for(cl := n.choices; cl != nil; cl = tl cl){
			(label, target) := hd cl;
			if(label == "" || findnode(nodes, target) == nil)
				return (nil, "dialog: unknown choice in "+n.id);
		}
	}
	cur := findnode(nodes, start);
	if(cur == nil)
		return (nil, "dialog: unknown start "+start);
	return (ref Runner(nodes, cur, cur.id :: nil, 0), nil);
}

single(text: string): ref Runner
{
	n := ref Node("single", text, "", nil);
	return ref Runner(n :: nil, n, "single" :: nil, 0);
}

text(r: ref Runner): string
{
	if(r == nil || r.cur == nil)
		return "";
	return r.cur.text;
}

choices(r: ref Runner): list of string
{
	out: list of string;
	if(r == nil || r.cur == nil)
		return out;
	for(l := r.cur.choices; l != nil; l = tl l)
		out = appendstr(out, (hd l).t0);
	return out;
}

choose(r: ref Runner, index: int): string
{
	if(r == nil || r.cur == nil || r.done)
		return "dialog: no choice";
	if(index < 0)
		return "dialog: bad choice";
	cl := r.cur.choices;
	for(; cl != nil && index > 0; cl = tl cl)
		index--;
	if(cl == nil)
		return "dialog: bad choice";
	target := (hd cl).t1;
	n := findnode(r.nodes, target);
	if(n == nil)
		return "dialog: missing node "+target;
	r.cur = n;
	r.history = appendstr(r.history, n.id);
	return nil;
}

advance(r: ref Runner): string
{
	if(r == nil || r.cur == nil || r.done)
		return nil;
	if(r.cur.choices != nil)
		return "dialog: choice required";
	if(r.cur.nextid == ""){
		r.done = 1;
		return nil;
	}
	n := findnode(r.nodes, r.cur.nextid);
	if(n == nil)
		return "dialog: missing node "+r.cur.nextid;
	r.cur = n;
	r.history = appendstr(r.history, n.id);
	return nil;
}

done(r: ref Runner): int
{
	return r == nil || r.done;
}

history(r: ref Runner): list of string
{
	if(r == nil)
		return nil;
	return r.history;
}
