implement Input;

include "input.m";

new(): ref Parser
{
	return ref Parser(0, 0, 0, 0, 0, 0, 0);
}

reset(p: ref Parser)
{
	if(p == nil)
		return;
	p.down = 0;
	p.held = 0;
	p.moved = 0;
	p.x = p.y = p.x0 = p.y0 = 0;
}

ev(kind, x, y, x0, y0, w, h: int, key: string): ref Event
{
	return ref Event(kind, x, y, x0, y0, w, h, key);
}

atoi(s: string, def: int): int
{
	if(len s == 0)
		return def;
	i := 0;
	while(i < len s && (s[i] == ' ' || s[i] == '\t'))
		i++;
	if(i >= len s)
		return def;
	v := 0;
	for(; i < len s; i++){
		c := int s[i];
		if(c < '0' || c > '9')
			return def;
		v = v * 10 + (c - '0');
	}
	return v;
}

appendstr(l: list of string, s: string): list of string
{
	if(l == nil)
		return s :: nil;
	return hd l :: appendstr(tl l, s);
}

fields(s: string): list of string
{
	out: list of string;
	i := 0;
	for(;;){
		while(i < len s && (s[i] == ' ' || s[i] == '\t'))
			i++;
		if(i >= len s)
			break;
		j := i;
		while(j < len s && s[j] != ' ' && s[j] != '\t')
			j++;
		out = appendstr(out, s[i:j]);
		i = j;
	}
	return out;
}

trim(s: string): string
{
	while(len s > 0 && (s[len s - 1] == '\n' || s[len s - 1] == '\r'))
		s = s[0:len s - 1];
	return s;
}

down(p: ref Parser, x, y: int)
{
	p.down = 1;
	p.held = 0;
	p.moved = 0;
	p.x = p.x0 = x;
	p.y = p.y0 = y;
}

up(p: ref Parser, x, y: int): ref Event
{
	if(!p.down)
		return nil;
	p.x = x;
	p.y = y;
	p.down = 0;
	if(p.held || p.moved){
		p.held = 0;
		p.moved = 0;
		return nil;
	}
	return ev(TAP, x, y, p.x0, p.y0, 0, 0, "");
}

# The older appkit client wrote a fixed 49-byte "m"/"r" record.
# m: x at 1, y at 13, buttons at 25.  r: resize.
record(p: ref Parser, rec: string): ref Event
{
	if(rec[0] == 'r'){
		reset(p);
		return ev(SCREEN, 0, 0, 0, 0, 0, 0, "");
	}
	if(rec[0] != 'm')
		return nil;
	x := atoi(rec[1:12], -1);
	y := atoi(rec[13:24], -1);
	btn := atoi(rec[25:36], -1);
	if(x < 0 || y < 0 || btn < 0)
		return nil;
	if(btn != 0){
		if(p.down){
			p.moved = 1;
			p.x = x;
			p.y = y;
			return ev(DRAG, x, y, p.x0, p.y0, 0, 0, "");
		}
		down(p, x, y);
		return nil;
	}
	return up(p, x, y);
}

feed(p: ref Parser, line: string): ref Event
{
	if(p == nil)
		return nil;
	line = trim(line);
	if(len line == 0)
		return nil;
	if(len line == 49 && (line[0] == 'm' || line[0] == 'r'))
		return record(p, line);

	f := fields(line);
	if(f == nil)
		return nil;
	cmd := hd f;
	rest := tl f;

	if(cmd == "key"){
		if(rest == nil)
			return nil;
		return ev(KEY, 0, 0, 0, 0, 0, 0, hd rest);
	}
	if(cmd == "screen"){
		if(rest == nil || tl rest == nil)
			return nil;
		w := atoi(hd rest, -1);
		h := atoi(hd tl rest, -1);
		if(w < 0 || h < 0)
			return nil;
		reset(p);
		return ev(SCREEN, 0, 0, 0, 0, w, h, "");
	}
	if(cmd != "down" && cmd != "move" && cmd != "up" && cmd != "hold")
		return nil;
	if(rest == nil || tl rest == nil)
		return nil;
	x := atoi(hd rest, -1);
	y := atoi(hd tl rest, -1);
	if(x < 0 || y < 0)
		return nil;

	case cmd {
	"down" =>
		down(p, x, y);
		return nil;
	"move" =>
		if(!p.down)
			return nil;
		if(x != p.x || y != p.y)
			p.moved = 1;
		p.x = x;
		p.y = y;
		return ev(DRAG, x, y, p.x0, p.y0, 0, 0, "");
	"hold" =>
		if(!p.down)
			return nil;
		p.held = 1;
		return ev(HOLD, x, y, p.x0, p.y0, 0, 0, "");
	"up" =>
		return up(p, x, y);
	}
	return nil;
}
