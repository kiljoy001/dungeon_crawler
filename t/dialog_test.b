implement DialogTest;

include "sys.m";
	sys: Sys;

include "draw.m";

include "testing.m";
	testing: Testing;
	T: import testing;

include "dialog.m";
	dialog: Dialog;
	Runner: import dialog;

DialogTest: module {
	init: fn(ctxt: ref Draw->Context, args: list of string);
};

stderr: ref Sys->FD;

src: con "schema=dialog\n"+
	"\tcol=id\n"+
	"\tcol=text\n"+
	"\tcol=next\n"+
	"\tcol=choices\n"+
	"\n"+
	"id=start\n"+
	"\ttext=\"A door.\"\n"+
	"\tchoices=open:branch wait:end\n"+
	"\n"+
	"id=branch\n"+
	"\ttext=\"It opens.\"\n"+
	"\tnext=end\n"+
	"\n"+
	"id=end\n"+
	"\ttext=\"The end.\"\n"+
	"# end\n";

init(nil: ref Draw->Context, nil: list of string)
{
	sys = load Sys Sys->PATH;
	stderr = sys->fildes(2);
	testing = load Testing Testing->PATH;
	dialog = load Dialog Dialog->PATH;
	if(testing == nil || dialog == nil){
		sys->fprint(stderr, "dialog_test: cannot load a module: %r\n");
		raise "fail:load";
	}
	testing->init();
	t := testing->newT("dialog");

	(r, err) := dialog->loadtext(src, "start");
	t.assert(r != nil && err == nil, "inline load");
	if(r != nil){
		t.assertseq(dialog->text(r), "A door.", "start text");
		ch := dialog->choices(r);
		t.assertseq(hd ch, "open", "first label");
		t.assertseq(hd tl ch, "wait", "second label");
		t.asserteq(dialog->advance(r) != nil, 1, "choice required");
		t.assert(dialog->choose(r, 0) == nil, "choose branch");
		t.assertseq(dialog->text(r), "It opens.", "branch text");
		t.assert(dialog->advance(r) == nil, "advance branch");
		t.assertseq(dialog->text(r), "The end.", "end text");
		t.assert(dialog->advance(r) == nil, "advance to done");
		t.asserteq(dialog->done(r), 1, "done");
		t.assertseq(hd dialog->history(r), "start", "history start");
	}
	(r, err) = dialog->loadtext(src, "start");
	if(r != nil){
		t.assert(dialog->choose(r, 1) == nil, "choose wait");
		t.assertseq(dialog->text(r), "The end.", "wait branch");
		t.assert(dialog->choose(r, 0) != nil, "no choices at end");
	}
	t.assert(dialog->choose(nil, 0) != nil, "nil runner refused");

	(r, err) = dialog->loadtext(src, "missing");
	t.assert(r == nil && err != nil, "unknown start");
	(r, err) = dialog->loadtext("schema=dialog\n\nid=x\n\ttext=\"x\"\n\tnext=missing\n# end\n", "x");
	t.assert(r == nil && err != nil, "unknown next");
	(r, err) = dialog->loadtext("schema=dialog\n\nid=x\n\ttext=\"x\"\n\tchoices=a:missing\n# end\n", "x");
	t.assert(r == nil && err != nil, "unknown choice");
	(r, err) = dialog->loadtext("schema=dialog\n\nid=x\n\ttext=\"x\"\n\nid=x\n\ttext=\"y\"\n# end\n", "x");
	t.assert(r == nil && err != nil, "duplicate id");
	(r, err) = dialog->loadtext("not a table", "x");
	t.assert(r == nil && err != nil, "missing schema");

	# The shipped table loads and follows its branch.
	(text, e2) := readfile("/data/dialog.tab");
	t.assert(e2 == nil, "read shipped dialog");
	if(e2 == nil){
		(r, err) = dialog->loadtext(text, "stair-warning");
		t.assert(r != nil && err == nil, "shipped dialog loads");
		if(r != nil){
			t.assertseq(dialog->text(r),
				"The stair breathes cold air. Something below is awake.",
				"shipped text");
			t.assert(dialog->choose(r, 0) == nil, "shipped listen");
			t.assertseq(dialog->text(r),
				"Under the wind there is a slow, wet tapping.",
				"shipped branch");
			t.assert(dialog->advance(r) == nil, "shipped advance");
			t.assert(dialog->advance(r) == nil, "shipped done");
			t.asserteq(dialog->done(r), 1, "shipped done flag");
		}
	}

	# A one-node runner for generated text.
	r = dialog->single("A rumor from the stair.");
	t.assert(r != nil, "single runner");
	if(r != nil){
		t.assertseq(dialog->text(r), "A rumor from the stair.",
			"single text");
		t.assert(dialog->choices(r) == nil, "single choices");
		t.assert(dialog->advance(r) == nil, "single advance");
		t.asserteq(dialog->done(r), 1, "single done");
	}

	finish(t);
}

readfile(path: string): (string, string)
{
	fd := sys->open(path, Sys->OREAD);
	if(fd == nil)
		return (nil, path+": "+sys->sprint("%r"));
	buf := array[65536] of byte;
	n := sys->read(fd, buf, len buf);
	if(n <= 0)
		return (nil, path+": empty");
	return (string buf[0:n], nil);
}

finish(t: ref T)
{
	if(testing->done(t)){
		testing->summary(1, 0, 0);
		return;
	}
	testing->summary(1, 1, 0);
	raise "fail:dialog tests failed";
}
