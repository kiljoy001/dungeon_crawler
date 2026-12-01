implement Vaultfall;

include "sys.m";
	sys: Sys;

include "draw.m";

include "ui.m";
	ui: Ui;
	draw9: Draw9;
	input: Input;
	explore: Explore;

Vaultfall: module {
	init: fn(ctxt: ref Draw->Context, args: list of string);
};

stderr: ref Sys->FD;
datadir: string;
checkonly: int;

init(nil: ref Draw->Context, args: list of string)
{
	sys = load Sys Sys->PATH;
	stderr = sys->fildes(2);
	datadir = "/data";
	checkonly = 0;
	for(l := tl args; l != nil; l = tl l){
		a := hd l;
		if(a == "-check")
			checkonly = 1;
		else if(len a > 6 && a[0:6] == "-data=")
			datadir = a[6:];
	}
	data := load Data Data->PATH;
	draw9 = load Draw9 Draw9->PATH;
	input = load Input Input->PATH;
	ui = load Ui Ui->PATH;
	explore = load Explore Explore->PATH;
	rng := load Rng Rng->PATH;
	if(data == nil || draw9 == nil || input == nil || ui == nil ||
		explore == nil || rng == nil){
		sys->fprint(stderr, "vaultfall: cannot load a module: %r\n");
		return;
	}
	(cat, err) := data->loaddir(datadir);
	if(err != nil){
		sys->fprint(stderr, "vaultfall: data: %s\n", err);
		return;
	}
	if(checkonly){
		sys->fprint(stderr, "vaultfall: data ok\n");
		return;
	}
	fl := data->findfloor(cat, "upper-stair");
	if(fl == nil){
		sys->fprint(stderr, "vaultfall: no upper-stair floor\n");
		return;
	}
	walk := explore->new(fl);
	run(walk, rng->new(big 1), fl.width, fl.height);
}

run(walk: ref Explore->Walk, rng: ref Rng->State, cols, rows: int)
{
	fd := sys->open("/dev/draw/new", Sys->OREAD);
	if(fd == nil){
		sys->fprint(stderr, "vaultfall: draw/new: %r\n");
		return;
	}
	buf := array[256] of byte;
	n := sys->read(fd, buf, len buf);
	if(n <= 0){
		sys->fprint(stderr, "vaultfall: draw geometry: %r\n");
		return;
	}
	(id, w, h, ok) := geometry(string buf[0:n]);
	if(!ok){
		sys->fprint(stderr, "vaultfall: bad draw geometry\n");
		return;
	}
	datafd := sys->open(sys->sprint("/dev/draw/%d/data", id), Sys->OWRITE);
	if(datafd == nil){
		sys->fprint(stderr, "vaultfall: draw data: %r\n");
		return;
	}
	mouse := sys->open("/dev/mouse", Sys->OREAD);
	if(mouse == nil){
		sys->fprint(stderr, "vaultfall: mouse: %r\n");
		return;
	}
	p := input->new();
	batch := draw9->new(w, h);
	redraw(datafd, batch, walk, w, h, cols, rows);
	line := "";
	mbuf := array[1024] of byte;
	for(;;){
		n = sys->read(mouse, mbuf, len mbuf);
		if(n <= 0)
			break;
		line += string mbuf[0:n];
		for(;;){
			i := indexof(line, '\n');
			if(i < 0)
				break;
			ev := input->feed(p, line[0:i]);
			line = line[i+1:];
			if(ev == nil)
				continue;
			if(ev.kind == Input->SCREEN){
				if(ev.w > 0 && ev.h > 0){
					w = ev.w;
					h = ev.h;
					batch = draw9->new(w, h);
				}
				redraw(datafd, batch, walk, w, h, cols, rows);
				continue;
			}
			if(ev.kind == Input->TAP || ev.kind == Input->HOLD){
				l := ui->exploreLayout(w, h, cols, rows);
				ui->exploreTap(l, walk, ev, rng);
			}
			redraw(datafd, batch, walk, w, h, cols, rows);
		}
	}
}

redraw(fd: ref Sys->FD, b: ref Draw9->Batch, walk: ref Explore->Walk,
	w, h, cols, rows: int)
{
	if(b == nil || b.w != w || b.h != h)
		b = draw9->new(w, h);
	draw9->reset(b);
	l := ui->exploreLayout(w, h, cols, rows);
	ui->drawExplore(b, l, walk);
	bytes := draw9->bytes(b);
	if(len bytes > 0 && sys->write(fd, bytes, len bytes) != len bytes)
		sys->fprint(stderr, "vaultfall: short draw write: %r\n");
}

geometry(s: string): (int, int, int, int)
{
	(n, toks) := sys->tokenize(s, " \t\r\n");
	if(n < 8)
		return (0, 0, 0, 0);
	id := int hd toks;
	toks = tl toks;
	toks = tl toks;
	toks = tl toks;
	toks = tl toks;
	x0 := int hd toks; toks = tl toks;
	y0 := int hd toks; toks = tl toks;
	x1 := int hd toks; toks = tl toks;
	y1 := int hd toks;
	if(x1 <= x0 || y1 <= y0)
		return (0, 0, 0, 0);
	return (id, x1-x0, y1-y0, 1);
}

indexof(s: string, c: int): int
{
	for(i := 0; i < len s; i++)
		if(int s[i] == c)
			return i;
	return -1;
}
