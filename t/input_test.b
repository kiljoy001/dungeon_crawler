implement InputTest;

include "sys.m";
	sys: Sys;

include "draw.m";

include "testing.m";
	testing: Testing;
	T: import testing;

include "input.m";
	input: Input;
	Event: import input;
	TAP, DRAG, HOLD, KEY, SCREEN: import input;

InputTest: module {
	init: fn(ctxt: ref Draw->Context, args: list of string);
};

stderr: ref Sys->FD;

init(nil: ref Draw->Context, nil: list of string)
{
	sys = load Sys Sys->PATH;
	stderr = sys->fildes(2);
	testing = load Testing Testing->PATH;
	if(testing == nil){
		sys->fprint(stderr, "input_test: cannot load %s: %r\n", Testing->PATH);
		raise "fail:load";
	}
	testing->init();
	input = load Input Input->PATH;
	if(input == nil){
		sys->fprint(stderr, "input_test: cannot load %s: %r\n", Input->PATH);
		raise "fail:load";
	}

	t := testing->newT("input");
	p := input->new();
	t.assert(p != nil, "parser");

	# A tap is down then up with no hold and no movement.
	t.assert(input->feed(p, "down 10 20") == nil, "down is silent");
	e := input->feed(p, "up 10 20");
	t.assert(e != nil, "tap event");
	if(e != nil){
		t.asserteq(e.kind, TAP, "tap kind");
		t.asserteq(e.x, 10, "tap x");
		t.asserteq(e.y, 20, "tap y");
	}

	# A move is a drag and suppresses the tap.
	t.assert(input->feed(p, "down 5 6") == nil, "second down");
	e = input->feed(p, "move 8 9");
	t.assert(e != nil, "drag event");
	if(e != nil){
		t.asserteq(e.kind, DRAG, "drag kind");
		t.asserteq(e.x, 8, "drag x");
		t.asserteq(e.y, 9, "drag y");
		t.asserteq(e.x0, 5, "drag start x");
		t.asserteq(e.y0, 6, "drag start y");
	}
	t.assert(input->feed(p, "up 8 9") == nil, "drag end is not a tap");

	# A hold suppresses the tap even if pointer coordinates move.
	t.assert(input->feed(p, "down 1 2") == nil, "hold down");
	e = input->feed(p, "hold 1 2");
	t.assert(e != nil, "hold event");
	if(e != nil){
		t.asserteq(e.kind, HOLD, "hold kind");
		t.asserteq(e.x, 1, "hold x");
		t.asserteq(e.y, 2, "hold y");
	}
	t.assert(input->feed(p, "up 3 4") == nil, "held up is silent");

	# Keys and screen notifications.
	e = input->feed(p, "key menu");
	t.assert(e != nil && e.kind == KEY, "key event");
	if(e != nil)
		t.assertseq(e.key, "menu", "key menu");
	e = input->feed(p, "key back");
	t.assert(e != nil && e.kind == KEY, "back event");
	if(e != nil)
		t.assertseq(e.key, "back", "key back");
	e = input->feed(p, "screen 600 1024");
	t.assert(e != nil && e.kind == SCREEN, "screen event");
	if(e != nil){
		t.asserteq(e.w, 600, "screen width");
		t.asserteq(e.h, 1024, "screen height");
	}

	# Bad and out-of-order records change nothing.
	t.assert(input->feed(p, "move 4 5") == nil, "move without down");
	t.assert(input->feed(p, "down 1") == nil, "short down");
	t.assert(input->feed(p, "key") == nil, "key without name");
	t.assert(input->feed(p, "wat 1 2") == nil, "unknown command");
	t.assert(input->feed(p, "") == nil, "empty line");

	# tap again after a reset still works.
	input->reset(p);
	t.assert(input->feed(p, "down 7 8") == nil, "reset down");
	e = input->feed(p, "up 7 8");
	t.assert(e != nil && e.kind == TAP, "tap after reset");

	# Old appkit 49-byte m record: button 1 is down, button 0 is up.
	p = input->new();
	rec1 := sys->sprint("m%11d %11d %11d %11d ", 12, 34, 1, 0);
	rec0 := sys->sprint("m%11d %11d %11d %11d ", 12, 34, 0, 0);
	t.asserteq(len rec1, 49, "record length");
	t.assert(input->feed(p, rec1) == nil, "record down");
	e = input->feed(p, rec0);
	t.assert(e != nil && e.kind == TAP, "record tap");
	if(e != nil){
		t.asserteq(e.x, 12, "record x");
		t.asserteq(e.y, 34, "record y");
	}

	finish(t);
}

finish(t: ref T)
{
	if(testing->done(t)){
		testing->summary(1, 0, 0);
		return;
	}
	testing->summary(1, 1, 0);
	raise "fail:input tests failed";
}
