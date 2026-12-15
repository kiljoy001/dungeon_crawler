# histdrive: regression driver for the DisVM GC bug behind
# "CONSP stale pointer in History at pc 334".  Loads the real
# catalog, generates histories for seeds [lo, hi), and exercises
# gospelat/lead/gospel.  Build with:
#   limbo -I module -I $EMUROOT/module -o build/root/dis/histdrive.dis t/histdrive.b
# after a normal make dis, then run HistoryDriverTests in disvm-sharp.
implement HistDrive;

include "sys.m";
	sys: Sys;
include "draw.m";
include "data.m";
include "history.m";

HistDrive: module { init: fn(ctxt: ref Draw->Context, args: list of string); };

countsealers(l: list of ref History->Sealer): int
{
	n := 0;
	for(; l != nil; l = tl l)
		n++;
	return n;
}

countrelics(l: list of ref History->Relic): int
{
	n := 0;
	for(; l != nil; l = tl l)
		n++;
	return n;
}

countstr(l: list of string): int
{
	n := 0;
	for(; l != nil; l = tl l)
		n++;
	return n;
}

init(nil: ref Draw->Context, args: list of string)
{
	sys = load Sys Sys->PATH;
	stderr := sys->fildes(2);
	data := load Data Data->PATH;
	history := load History History->PATH;
	rngmod := load Rng Rng->PATH;
	if(data == nil || history == nil || rngmod == nil){
		sys->fprint(stderr, "histdrive: load fail %r\n");
		return;
	}
	lo := big 0;
	hi := big 400;
	if(args != nil && tl args != nil)
		lo = big hd tl args;
	if(args != nil && tl args != nil && tl tl args != nil)
		hi = big hd tl tl args;
	(cat, err) := data->loaddir("/data");
	if(err != nil){
		sys->fprint(stderr, "histdrive: data: %s\n", err);
		return;
	}
	for(s := lo; s < hi; s++){
		ch := history->generate(cat, s);
		if(ch == nil){
			sys->fprint(stderr, "histdrive: generate nil at %bd\n", s);
			return;
		}
		if(s % big 50 == big 0)
			sys->fprint(stderr, "histdrive: seed %bd ok sealers=%d relics=%d events=%d\n",
				s, countsealers(ch.sealers), countrelics(ch.relics),
				countstr(ch.events));
		r := rngmod->new(s);
		for(i := 0; i < 12; i++){
			(topic, text) := history->gospelat(ch, i);
			if(topic == "" && text != "")
				sys->fprint(stderr, "histdrive: odd gospel\n");
		}
		(lt, lx) := history->lead(ch, r);
		(gt, gx) := history->gospel(ch, r);
		if(lt == "" && gt == "")
			sys->fprint(stderr, "histdrive: empty hooks at %bd\n", s);
	}
	sys->fprint(stderr, "histdrive: done\n");
}
