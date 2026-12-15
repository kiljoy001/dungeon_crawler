implement Draw9Test;

include "sys.m";
	sys: Sys;

include "draw.m";

include "testing.m";
	testing: Testing;
	T: import testing;

include "draw9.m";
	draw9: Draw9;

Draw9Test: module {
	init: fn(ctxt: ref Draw->Context, args: list of string);
};

stderr: ref Sys->FD;

init(nil: ref Draw->Context, nil: list of string)
{
	sys = load Sys Sys->PATH;
	stderr = sys->fildes(2);
	testing = load Testing Testing->PATH;
	if(testing == nil){
		sys->fprint(stderr, "draw9_test: cannot load %s: %r\n", Testing->PATH);
		raise "fail:load";
	}
	testing->init();
	draw9 = load Draw9 Draw9->PATH;
	if(draw9 == nil){
		sys->fprint(stderr, "draw9_test: cannot load %s: %r\n", Draw9->PATH);
		raise "fail:load";
	}

	t := testing->newT("draw9");
	b := draw9->new(800, 600);
	t.assert(b != nil, "batch");
	t.asserteq(b.w, 800, "batch width");
	t.asserteq(b.h, 600, "batch height");
	t.asserteq(len draw9->bytes(b), 0, "empty batch");

	draw9->rect(b, 10, 20, 30, 40, int 16rFF0000FF);
	bytes := draw9->bytes(b);
	t.assert(len bytes > 0, "rect bytes");
	t.asserteq(int bytes[0], 'b', "rect starts with image");
	t.asserteq(findcmd(bytes, 'd') >= 0, 1, "rect has draw command");
	t.asserteq(findcmd(bytes, 'b') >= 0, 1, "rect has image command");

	# A line is a solid image plus the L command.
	before := len bytes;
	draw9->line(b, 1, 2, 30, 40, 1, 16r00FF00FF);
	bytes = draw9->bytes(b);
	t.assert(len bytes > before, "line appends bytes");
	t.asserteq(findcmd(bytes[before:], 'L') >= 0, 1, "line command");

	# Image upload and blit.
	draw9->reset(b);
	pix := array[2*1*4] of byte;
	pix[0] = byte 16r11;
	pix[1] = byte 16r22;
	pix[2] = byte 16r33;
	pix[3] = byte 16rFF;
	draw9->image(b, 40, 2, 1, pix, 0);
	bytes = draw9->bytes(b);
	t.asserteq(int bytes[0], 'b', "image starts with define");
	t.asserteq(findcmd(bytes, 'w') >= 0, 1, "image write command");
	# 'b' is 33 bytes; 'w' header is 5, then the 8-byte pixel payload.
	wo := findcmd(bytes, 'w');
	t.asserteq(get32(bytes, wo+1), 40, "image id");
	t.asserteq(get32(bytes, wo+5), 0, "image rect minx");
	t.asserteq(get32(bytes, wo+13), 2, "image rect maxx");
	t.asserteq(get32(bytes, wo+17), 1, "image rect maxy");
	t.asserteq(int bytes[wo+21], 16r11, "image payload r");
	t.asserteq(int bytes[wo+24], 16rFF, "image payload a");

	draw9->reset(b);
	draw9->blit(b, 40, 1, 0, 2, 1, 100, 200);
	bytes = draw9->bytes(b);
	t.asserteq(int bytes[0], 'd', "blit is a draw command");
	t.asserteq(get32(bytes, 1), 0, "blit destination");
	t.asserteq(get32(bytes, 5), 40, "blit source image");
	t.asserteq(get32(bytes, 9), 0, "blit mask");
	t.asserteq(get32(bytes, 13), 100, "blit dst x");
	t.asserteq(get32(bytes, 17), 200, "blit dst y");
	t.asserteq(get32(bytes, 21), 102, "blit dst x1");
	t.asserteq(get32(bytes, 25), 201, "blit dst y1");
	t.asserteq(get32(bytes, 29), 1, "blit src x");
	t.asserteq(get32(bytes, 33), 0, "blit src y");

	# Invalid image data is rejected instead of writing a short payload.
	draw9->reset(b);
	draw9->image(b, 41, 2, 2, pix, 0);
	t.asserteq(len draw9->bytes(b), 0, "short image rejected");
	draw9->reset(b);
	draw9->blit(b, 40, 0, 0, 0, 1, 0, 0);
	t.asserteq(len draw9->bytes(b), 0, "empty blit rejected");

	# Text is a run of 5x7 glyph cells drawn as rectangles.
	t.asserteq(draw9->textwidth("A", 1), 6, "text width one");
	t.asserteq(draw9->textwidth("AB", 2), 24, "text width scale");
	t.asserteq(draw9->textwidth("A", 0), 6, "scale floor");
	t.asserteq(draw9->textwidth("A", 9), 18, "scale ceiling");
	before = len draw9->bytes(b);
	used := draw9->text(b, 5, 6, 1, int 16rFFFFFFFF, "A");
	t.asserteq(used, 6, "text advance");
	bytes = draw9->bytes(b);
	t.assert(len bytes > before, "text bytes");
	t.asserteq(findcmd(bytes[before:], 's') >= 0, 1, "text draws with font string op");
	t.asserteq(findcmd(bytes[before:], 'w') >= 0, 1, "font atlas upload");
	t.asserteq(findcmd(bytes[before:], 'i') >= 0, 1, "font header");

	# Scale 2 uses its own atlas string operation.
	before = len draw9->bytes(b);
	used = draw9->text(b, 5, 20, 2, int 16rFFFFFFFF, "Hi");
	t.asserteq(used, 24, "scale 2 advance");
	bytes = draw9->bytes(b);
	t.asserteq(findcmd(bytes[before:], 's') >= 0, 1, "scale 2 string op");
	t.asserteq(findcmd(bytes[before:], 'w') >= 0, 1, "scale 2 atlas upload");

	# Space advances without drawing.
	before = len bytes;
	used = draw9->text(b, 5, 6, 1, int 16rFFFFFFFF, " ");
	t.asserteq(used, 6, "space advance");
	bytes = draw9->bytes(b);
	t.asserteq(len bytes, before, "space draws nothing");

	# Typographic punctuation must not become question marks:
	# the em dash counts as one character, not three '?' bytes.
	t.asserteq(draw9->textwidth("A—A", 1), 18, "em dash width");
	before = len draw9->bytes(b);
	used = draw9->text(b, 5, 6, 1, int 16rFFFFFFFF, "A—A");
	t.asserteq(used, 18, "em dash advance");
	bytes = draw9->bytes(b);
	t.assert(len bytes > before, "em dash draws");
	# The ampersand has its own glyph, distinct from '?'.
	gm := draw9->glyphmask(int '&');
	gq := draw9->glyphmask(int '?');
	t.assert(gm != nil && gq != nil && gm[0] != gq[0],
		"ampersand glyph is its own");

	# Unknown characters fall back to '?', not an empty or crashing text run.
	before = len bytes;
	used = draw9->text(b, 5, 6, 1, int 16rFFFFFFFF, "\u0001");
	t.assert(used > 0, "unknown advances");
	bytes = draw9->bytes(b);
	t.assert(len bytes > before, "unknown draws fallback");

	# Pixel-level atlas check: uploaded cells match the glyph rows.
	checkatlas(t, 1);
	checkatlas(t, 2);

	# Reset discards the batch.
	draw9->reset(b);
	t.asserteq(len draw9->bytes(b), 0, "reset empty");
	t.asserteq(b.n, 0, "reset count");

	# A large text run forces the buffer to grow.
	b = draw9->new(100, 100);
	for(i := 0; i < 40; i++)
		draw9->text(b, 0, i*8, 3, int 16rFFFFFFFF, "VAULTFALL 123");
	t.assert(len draw9->bytes(b) > 16384, "buffer grows");

	finish(t);
}

findcmd(b: array of byte, c: int): int
{
	for(i := 0; i < len b; i++)
		if(int b[i] == c)
			return i;
	return -1;
}

get32(b: array of byte, o: int): int
{
	return int b[o] | (int b[o+1] << 8) | (int b[o+2] << 16) |
		(int b[o+3] << 24);
}

checkatlas(t: ref T, scale: int)
{
	b := draw9->new(800, 600);
	draw9->text(b, 0, 0, scale, int 16rFFFFFFFF, "A");
	bytes := draw9->bytes(b);
	t.assert(len bytes > 72, "atlas batch bytes");
	if(len bytes <= 72)
		return;
	t.asserteq(int bytes[0], 'b', "atlas image command");
	t.asserteq(int bytes[51], 'w', "atlas write command");
	aw := get32(bytes, 64);
	ch := get32(bytes, 68);
	t.asserteq(aw, 95*5*scale, "atlas width scale "+string scale);
	t.asserteq(ch, 7*scale, "atlas height scale "+string scale);
	alen := aw*ch*4;
	t.assert(len bytes >= 72+alen, "atlas payload length");
	if(len bytes < 72+alen)
		return;
	atlas := bytes[72:72+alen];
	chars := "Aaz09?!.,_-:/()";
	bad := 0;
	for(i := 0; i < len chars; i++){
		c := int chars[i];
		g := draw9->glyphmask(c);
		gx := (c-32)*5*scale;
		for(row := 0; row < 7; row++)
			for(col := 0; col < 5; col++){
				on := g != nil && (g[row] & (16r10 >> col)) != 0;
				o := ((row*scale)*aw + gx + col*scale)*4;
				want := 0;
				if(on)
					want = 255;
				if(int atlas[o] != want)
					bad++;
			}
	}
	t.asserteq(bad, 0, "atlas pixels match glyphs scale "+string scale);

	# Unknown bytes map to the '?' cell.  A new batch is needed
	# because reset keeps the uploaded atlas on the server.
	b = draw9->new(800, 600);
	draw9->text(b, 0, 0, scale, int 16rFFFFFFFF, "\u0001");
	bytes = draw9->bytes(b);
	atlas = bytes[72:72+alen];
	gg := draw9->glyphmask('?');
	qx := ('?'-32)*5*scale;
	bad = 0;
	for(row := 0; row < 7; row++)
		for(col := 0; col < 5; col++){
			on := gg != nil && (gg[row] & (16r10 >> col)) != 0;
			o := ((row*scale)*aw + qx + col*scale)*4;
			want := 0;
			if(on)
				want = 255;
			if(int atlas[o] != want)
				bad++;
		}
	t.asserteq(bad, 0, "unknown glyph falls back to ? scale "+string scale);
}

finish(t: ref T)
{
	if(testing->done(t)){
		testing->summary(1, 0, 0);
		return;
	}
	testing->summary(1, 1, 0);
	raise "fail:draw9 tests failed";
}
