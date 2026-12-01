implement VtabTest;

include "sys.m";
	sys: Sys;

include "draw.m";

include "testing.m";
	testing: Testing;
	T: import testing;

include "vtab.m";
	vtab: Vtab;
	Tab: import vtab;
	Entry: import vtab;

VtabTest: module {
	init: fn(ctxt: ref Draw->Context, args: list of string);
};

stderr: ref Sys->FD;

init(nil: ref Draw->Context, nil: list of string)
{
	src := "schema=test\n"+
		"\tcol=id\n"+
		"\tcol=name\n"+
		"\tcol=text\n"+
		"\n"+
		"id=a\n"+
		"\tname=Alpha\n"+
		"\ttext=\"line1&#10;line2 &amp; more\"\n"+
		"\n"+
		"id=b\n"+
		"\tname=Beta\n"+
		"\tmap=\"#..&#10;.#.&#10;..#\"\n"+
		"\tnote=one\n"+
		"\tnote=two\n"+
		"# end\n";
	sys = load Sys Sys->PATH;
	stderr = sys->fildes(2);
	testing = load Testing Testing->PATH;
	if(testing == nil){
		sys->fprint(stderr, "vtab_test: cannot load %s: %r\n", Testing->PATH);
		raise "fail:load";
	}
	testing->init();
	vtab = load Vtab Vtab->PATH;
	if(vtab == nil){
		sys->fprint(stderr, "vtab_test: cannot load %s: %r\n", Vtab->PATH);
		raise "fail:load";
	}

	t := testing->newT("vtab");
	tab := vtab->parse(src);
	if(tab == nil){
		t.assert(0, "parse returned nil");
		finish(t);
		return;
	}
	t.assertseq(tab.schema, "test", "schema");
	t.asserteq(len tab.cols, 3, "three columns");
	t.asserteq(len tab.entries, 2, "two entries");

	a := vtab->find(tab, "id", "a");
	b := vtab->find(tab, "id", "b");
	t.assert(a != nil, "find a");
	t.assert(b != nil, "find b");
	if(a != nil){
		t.assertseq(vtab->get(a, "name"), "Alpha", "a name");
		t.assertseq(vtab->get(a, "text"), "line1\nline2 & more", "a text decoded");
		t.asserteq(vtab->has(a, "text"), 1, "a has text");
		t.asserteq(vtab->has(a, "map"), 0, "a lacks map");
	}
	if(b != nil){
		t.assertseq(vtab->get(b, "name"), "Beta", "b name");
		t.assertseq(vtab->get(b, "map"), "#..\n.#.\n..#", "b map newlines");
		t.assertseq(vtab->get(b, "note"), "one", "first duplicate wins in reader");
	}

	# Everything the writer emits must parse back to the same cells.
	out := vtab->serialise(tab);
	tab2 := vtab->parse(out);
	if(tab2 == nil){
		t.assert(0, "round-trip parse returned nil");
		finish(t);
		return;
	}
	t.assertseq(tab2.schema, "test", "round-trip schema");
	t.asserteq(len tab2.entries, 2, "round-trip entries");
	b2 := vtab->find(tab2, "id", "b");
	t.assert(b2 != nil, "round-trip find b");
	if(b2 != nil)
		t.assertseq(vtab->get(b2, "map"), "#..\n.#.\n..#", "round-trip map newlines");
	a2 := vtab->find(tab2, "id", "a");
	if(a2 != nil)
		t.assertseq(vtab->get(a2, "text"), "line1\nline2 & more", "round-trip text");

	# Escape and unescape are inverses for the entity set.
	nasty := "a&b\"c<d>e\nf\tg\rh";
	t.assertseq(vtab->unescape(vtab->escape(nasty)), nasty, "escape/unescape");

	# Missing schema is not a table.
	t.assert(vtab->parse("id=x\n\tname=y\n") == nil, "missing schema refused");

	# CRLF and extra indentation are accepted.
	crlf := "schema=x\r\n\tcol=id\r\n\r\nid=z\r\n\t\tname=Zed\r\n# end\r\n";
	ct := vtab->parse(crlf);
	t.assert(ct != nil, "CRLF parse");
	if(ct != nil){
		cz := vtab->find(ct, "id", "z");
		t.assert(cz != nil, "CRLF find");
		if(cz != nil)
			t.assertseq(vtab->get(cz, "name"), "Zed", "extra indentation and CRLF");
	}

	# A quoted value with no special characters still parses.
	q := vtab->parse("schema=q\n\nid=1\n\tname=\"Plain\"\n# end\n");
	t.assert(q != nil, "quoted plain parse");
	if(q != nil){
		e := vtab->find(q, "id", "1");
		if(e != nil)
			t.assertseq(vtab->get(e, "name"), "Plain", "quoted plain value");
	}

	# set replaces the first occurrence and appends when absent.
	if(a != nil){
		vtab->set(a, "name", "Aleph");
		t.assertseq(vtab->get(a, "name"), "Aleph", "set existing");
		vtab->set(a, "extra", "yes");
		t.assertseq(vtab->get(a, "extra"), "yes", "set new");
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
	raise "fail:vtab tests failed";
}
