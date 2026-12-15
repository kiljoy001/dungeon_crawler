implement Draw9;

include "draw9.m";

RGBA32: con int 16r08182848;

put32(b: array of byte, o, v: int): int
{
	b[o] = byte v;
	b[o+1] = byte (v >> 8);
	b[o+2] = byte (v >> 16);
	b[o+3] = byte (v >> 24);
	return o + 4;
}

put16(b: array of byte, o, v: int): int
{
	b[o] = byte v;
	b[o+1] = byte (v >> 8);
	return o + 2;
}

putrect(b: array of byte, o, x, y, w, h: int): int
{
	o = put32(b, o, x);
	o = put32(b, o, y);
	o = put32(b, o, x + w);
	o = put32(b, o, y + h);
	return o;
}

grow(b: ref Batch, n: int)
{
	if(b.n + n <= len b.b)
		return;
	nb := len b.b * 2;
	while(nb < b.n + n)
		nb *= 2;
	nb2 := array[nb] of byte;
	nb2[0:] = b.b[0:b.n];
	b.b = nb2;
}

new(w, h: int): ref Batch
{
	return ref Batch(array[16384] of byte, 0, w, h, 0, 1, 2);
}

reset(b: ref Batch)
{
	if(b != nil){
		# Images and font atlases live on the draw server across
		# batches; only the byte batch is discarded.  A new Batch
		# (a new connection or resize) starts with fontready = 0.
		b.n = 0;
	}
}

# A one-pixel solid image, then a draw command.  This is the same
# sequence the Wada AppKit uses; image 1 is redefined each time.
solid(b: ref Batch, color: int)
{
	grow(b, 80);
	buf := b.b;
	o := b.n;
	buf[o] = byte 'b'; o++;
	o = put32(buf, o, 1);		# image
	o = put32(buf, o, 0);		# screen
	buf[o] = byte 0; o++;		# refresh
	o = put32(buf, o, RGBA32);
	buf[o] = byte 0; o++;		# repl
	o = putrect(buf, o, 0, 0, 1, 1);
	o = putrect(buf, o, 0, 0, 1, 1);
	o = put32(buf, o, color);
	b.n = o;
}

op(b: ref Batch, op: int)
{
	if(b == nil)
		return;
	grow(b, 2);
	b.b[b.n] = byte 'O';
	b.b[b.n+1] = byte op;
	b.n += 2;
}

rect(b: ref Batch, x, y, w, h, color: int)
{
	if(b == nil || w <= 0 || h <= 0)
		return;
	solid(b, color);
	grow(b, 80);
	buf := b.b;
	o := b.n;
	buf[o] = byte 'd'; o++;
	o = put32(buf, o, 0);		# dst
	o = put32(buf, o, 1);		# src
	o = put32(buf, o, 0);		# mask
	o = putrect(buf, o, x, y, w, h);
	o = put32(buf, o, 0);		# srcpoint x
	o = put32(buf, o, 0);		# srcpoint y
	o = put32(buf, o, 0);		# maskpoint x
	o = put32(buf, o, 0);		# maskpoint y
	b.n = o;
}

putpoint(b: array of byte, o, x, y: int): int
{
	o = put32(b, o, x);
	o = put32(b, o, y);
	return o;
}

# Upload an RGBA image.  The Wada appkit path defines the image with
# 'b' and writes its pixels with 'w'; the image id must not collide
# with the solid-fill image (1) or the font atlases.
image(b: ref Batch, id, w, h: int, pix: array of byte, repl: int)
{
	if(b == nil || id <= 0 || w <= 0 || h <= 0)
		return;
	if(len pix < w*h*4)
		return;
	grow(b, 80);
	buf := b.b;
	o := b.n;
	buf[o] = byte 'b'; o++;
	o = put32(buf, o, id);
	o = put32(buf, o, 0);
	buf[o] = byte 0; o++;
	o = put32(buf, o, RGBA32);
	buf[o] = byte repl; o++;
	o = putrect(buf, o, 0, 0, w, h);
	o = putrect(buf, o, 0, 0, w, h);
	o = put32(buf, o, -1);
	buf[o] = byte 'w'; o++;
	o = put32(buf, o, id);
	o = putrect(buf, o, 0, 0, w, h);
	b.n = o;
	grow(b, w*h*4);
	b.b[o:] = pix[0:w*h*4];
	b.n += w*h*4;
}

# Copy a rectangle from an uploaded image at 1:1.  Scaling is done by
# uploading pre-scaled images; draw9 'd' never scales.
blit(b: ref Batch, id, sx, sy, w, h, dx, dy: int)
{
	if(b == nil || id <= 0 || w <= 0 || h <= 0)
		return;
	grow(b, 64);
	buf := b.b;
	o := b.n;
	buf[o] = byte 'd'; o++;
	o = put32(buf, o, 0);
	o = put32(buf, o, id);
	o = put32(buf, o, 0);
	o = putrect(buf, o, dx, dy, w, h);
	o = putpoint(buf, o, sx, sy);
	o = putpoint(buf, o, 0, 0);
	b.n = o;
}

line(b: ref Batch, x0, y0, x1, y1, radius, color: int)
{
	if(b == nil)
		return;
	solid(b, color);
	grow(b, 64);
	buf := b.b;
	o := b.n;
	buf[o] = byte 'L'; o++;
	o = put32(buf, o, 0);		# dst
	o = putpoint(buf, o, x0, y0);
	o = putpoint(buf, o, x1, y1);
	o = put32(buf, o, 0);		# end0
	o = put32(buf, o, 0);		# end1
	o = put32(buf, o, radius);
	o = put32(buf, o, 1);		# src
	o = putpoint(buf, o, 0, 0);
	b.n = o;
}

# 5x7 glyphs, one row each, bit 4 at the left.  Letters are stored
# lower-case; upper-case input maps to them.  Unknown characters use
# '?', so no input can produce an empty box.
glyph(c: int): array of int
{
	if(c >= 'A' && c <= 'Z')
		c += 'a' - 'A';
	case c {
	'0' =>	return array[] of {16r0E, 16r11, 16r13, 16r15, 16r19, 16r11, 16r0E};
	'1' =>	return array[] of {16r04, 16r0C, 16r04, 16r04, 16r04, 16r04, 16r0E};
	'2' =>	return array[] of {16r0E, 16r11, 16r01, 16r02, 16r04, 16r08, 16r1F};
	'3' =>	return array[] of {16r1F, 16r02, 16r04, 16r02, 16r01, 16r11, 16r0E};
	'4' =>	return array[] of {16r02, 16r06, 16r0A, 16r12, 16r1F, 16r02, 16r02};
	'5' =>	return array[] of {16r1F, 16r10, 16r1E, 16r01, 16r01, 16r11, 16r0E};
	'6' =>	return array[] of {16r06, 16r08, 16r10, 16r1E, 16r11, 16r11, 16r0E};
	'7' =>	return array[] of {16r1F, 16r01, 16r02, 16r04, 16r08, 16r08, 16r08};
	'8' =>	return array[] of {16r0E, 16r11, 16r11, 16r0E, 16r11, 16r11, 16r0E};
	'9' =>	return array[] of {16r0E, 16r11, 16r11, 16r0F, 16r01, 16r02, 16r0C};
	'a' =>	return array[] of {16r00, 16r00, 16r0E, 16r01, 16r0F, 16r11, 16r0F};
	'b' =>	return array[] of {16r10, 16r10, 16r16, 16r19, 16r11, 16r11, 16r1E};
	'c' =>	return array[] of {16r00, 16r00, 16r0E, 16r10, 16r10, 16r11, 16r0E};
	'd' =>	return array[] of {16r01, 16r01, 16r0D, 16r13, 16r11, 16r11, 16r0F};
	'e' =>	return array[] of {16r00, 16r00, 16r0E, 16r11, 16r1F, 16r10, 16r0E};
	'f' =>	return array[] of {16r06, 16r09, 16r08, 16r1C, 16r08, 16r08, 16r08};
	'g' =>	return array[] of {16r00, 16r0F, 16r11, 16r11, 16r0F, 16r01, 16r0E};
	'h' =>	return array[] of {16r10, 16r10, 16r16, 16r19, 16r11, 16r11, 16r11};
	'i' =>	return array[] of {16r04, 16r00, 16r0C, 16r04, 16r04, 16r04, 16r0E};
	'j' =>	return array[] of {16r02, 16r00, 16r06, 16r02, 16r02, 16r12, 16r0C};
	'k' =>	return array[] of {16r10, 16r10, 16r12, 16r14, 16r18, 16r14, 16r12};
	'l' =>	return array[] of {16r0C, 16r04, 16r04, 16r04, 16r04, 16r04, 16r0E};
	'm' =>	return array[] of {16r00, 16r00, 16r1A, 16r15, 16r15, 16r11, 16r11};
	'n' =>	return array[] of {16r00, 16r00, 16r16, 16r19, 16r11, 16r11, 16r11};
	'o' =>	return array[] of {16r00, 16r00, 16r0E, 16r11, 16r11, 16r11, 16r0E};
	'p' =>	return array[] of {16r00, 16r00, 16r1E, 16r11, 16r1E, 16r10, 16r10};
	'q' =>	return array[] of {16r00, 16r00, 16r0D, 16r13, 16r0F, 16r01, 16r01};
	'r' =>	return array[] of {16r00, 16r00, 16r16, 16r19, 16r10, 16r10, 16r10};
	's' =>	return array[] of {16r00, 16r00, 16r0E, 16r10, 16r0E, 16r01, 16r1E};
	't' =>	return array[] of {16r08, 16r08, 16r1C, 16r08, 16r08, 16r09, 16r06};
	'u' =>	return array[] of {16r00, 16r00, 16r11, 16r11, 16r11, 16r13, 16r0D};
	'v' =>	return array[] of {16r00, 16r00, 16r11, 16r11, 16r11, 16r0A, 16r04};
	'w' =>	return array[] of {16r00, 16r00, 16r11, 16r11, 16r15, 16r15, 16r0A};
	'x' =>	return array[] of {16r00, 16r00, 16r11, 16r0A, 16r04, 16r0A, 16r11};
	'y' =>	return array[] of {16r00, 16r00, 16r11, 16r11, 16r0F, 16r01, 16r0E};
	'z' =>	return array[] of {16r00, 16r00, 16r1F, 16r02, 16r04, 16r08, 16r1F};
	'.' =>	return array[] of {16r00, 16r00, 16r00, 16r00, 16r00, 16r0C, 16r0C};
	'_' =>	return array[] of {16r00, 16r00, 16r00, 16r00, 16r00, 16r00, 16r1F};
	'-' =>	return array[] of {16r00, 16r00, 16r00, 16r1F, 16r00, 16r00, 16r00};
	':' =>	return array[] of {16r00, 16r0C, 16r0C, 16r00, 16r0C, 16r0C, 16r00};
	'%' =>	return array[] of {16r18, 16r19, 16r02, 16r04, 16r08, 16r13, 16r03};
	'?' =>	return array[] of {16r0E, 16r11, 16r01, 16r02, 16r04, 16r00, 16r04};
	'!' =>	return array[] of {16r04, 16r04, 16r04, 16r04, 16r04, 16r00, 16r04};
	',' =>	return array[] of {16r00, 16r00, 16r00, 16r00, 16r0C, 16r04, 16r08};
	16r27 =>	return array[] of {16r04, 16r04, 16r00, 16r00, 16r00, 16r00, 16r00};
	'(' =>	return array[] of {16r02, 16r04, 16r08, 16r08, 16r08, 16r04, 16r02};
	')' =>	return array[] of {16r08, 16r04, 16r02, 16r02, 16r02, 16r04, 16r08};
	'/' =>	return array[] of {16r01, 16r01, 16r02, 16r04, 16r08, 16r10, 16r10};
	'+' =>	return array[] of {16r00, 16r04, 16r04, 16r1F, 16r04, 16r04, 16r00};
	'=' =>	return array[] of {16r00, 16r00, 16r1F, 16r00, 16r1F, 16r00, 16r00};
	'*' =>	return array[] of {16r00, 16r0A, 16r04, 16r1F, 16r04, 16r0A, 16r00};
	';' =>	return array[] of {16r00, 16r0C, 16r0C, 16r00, 16r0C, 16r04, 16r08};
	'&' =>	return array[] of {16r0C, 16r12, 16r0A, 16r04, 16r0A, 16r12, 16r0D};
	'<' =>	return array[] of {16r01, 16r02, 16r04, 16r08, 16r04, 16r02, 16r01};
	'>' =>	return array[] of {16r10, 16r08, 16r04, 16r02, 16r04, 16r08, 16r10};
	'[' =>	return array[] of {16r0E, 16r08, 16r08, 16r08, 16r08, 16r08, 16r0E};
	']' =>	return array[] of {16r0E, 16r02, 16r02, 16r02, 16r02, 16r02, 16r0E};
	'~' =>	return array[] of {16r00, 16r00, 16r0C, 16r12, 16r09, 16r00, 16r00};
	'|' =>	return array[] of {16r04, 16r04, 16r04, 16r04, 16r04, 16r04, 16r04};
	'"' =>	return array[] of {16r0A, 16r0A, 16r00, 16r00, 16r00, 16r00, 16r00};
	}
	if(c == ' ')
		return nil;
	return glyph('?');
}

# Expose the glyph rows for pixel-level tests of the atlas upload.
glyphmask(c: int): array of int
{
	return glyph(c);
}

# Upload the 5x7 font once as an atlas, then draw scale-1 text with
# the draw9 font/string operations.  Scale 2-3 stays on the rectangle
# path until a scaled font is built.
fontsetup(b: ref Batch, scale: int)
{
	if(b == nil || scale < 1 || scale > 3)
		return;
	bit := 1 << (scale-1);
	if(b.fontready & bit)
		return;
	fontid := scale;
	imgid := 1 + scale;
	cols := 95;
	cw := 5*scale;
	ch := 7*scale;
	aw := cols*cw;
	atlas := array[aw*ch*4] of byte;
	for(c := 32; c < 127; c++){
		g := glyph(c);
		gx := (c-32)*cw;
		for(row := 0; row < 7; row++)
			for(col := 0; col < 5; col++)
				if(g != nil && (g[row] & (16r10 >> col)) != 0){
					for(sy := 0; sy < scale; sy++)
						for(sx := 0; sx < scale; sx++){
							o := (((row*scale+sy)*aw) +
								gx + col*scale + sx)*4;
							atlas[o] = byte 255;
							atlas[o+1] = byte 255;
							atlas[o+2] = byte 255;
							atlas[o+3] = byte 255;
						}
				}
	}
	grow(b, 80);
	buf := b.b;
	o := b.n;
	buf[o] = byte 'b'; o++;
	o = put32(buf, o, imgid);
	o = put32(buf, o, 0);
	buf[o] = byte 0; o++;
	o = put32(buf, o, RGBA32);
	buf[o] = byte 1; o++;
	o = putrect(buf, o, 0, 0, aw, ch);
	o = putrect(buf, o, 0, 0, aw, ch);
	o = put32(buf, o, -1);
	buf[o] = byte 'w'; o++;
	o = put32(buf, o, imgid);
	o = putrect(buf, o, 0, 0, aw, ch);
	b.n = o;
	grow(b, len atlas);
	buf = b.b;
	o = b.n;
	buf[o:] = atlas;
	o += len atlas;
	buf[o] = byte 'i'; o++;
	o = put32(buf, o, fontid);
	o = put32(buf, o, 95);
	buf[o] = byte ch; o++;
	b.n = o;
	for(c = 32; c < 127; c++){
		grow(b, 48);
		buf = b.b;
		o = b.n;
		buf[o] = byte 'l'; o++;
		o = put32(buf, o, fontid);
		o = put32(buf, o, imgid);
		o = put16(buf, o, c);
		o = putrect(buf, o, (c-32)*cw, 0, cw, ch);
		o = putpoint(buf, o, 0, 0);
		buf[o] = byte 0; o++;
		buf[o] = byte (6*scale); o++;
		b.n = o;
	}
	b.fontready |= bit;

}

text(b: ref Batch, x, y, scale, color: int, s: string): int
{
	if(scale < 1)
		scale = 1;
	if(scale > 3)
		scale = 3;
	spaces := 1;
	for(i := 0; i < len s; i++)
		if(s[i] != ' ')
			spaces = 0;
	if(spaces)
		return len s * 6 * scale;
	fontsetup(b, scale);
	solid(b, color);
	# UI coordinates are the top of the glyph cell; the draw9 string
	# operation places glyphs from the baseline.
	y += 7 * scale;
	idx := array[len s] of int;
	for(i = 0; i < len s; i++){
		c := int s[i];
		# Typographic runes the 5x7 font has no glyph for map to
		# their ASCII kin instead of '?': dashes, curly quotes,
		# ellipsis and the middot.  (Notices are full of em
		# dashes, and each one used to render as '?'.)
		case c {
		16r2013 or 16r2014 =>	c = '-';
		16r2018 or 16r2019 =>	c = '\'';
		16r201C or 16r201D =>	c = '"';
		16r2026 or 16r00B7 =>	c = '.';
		}
		if(c < 32 || c > 126)
			c = '?';
		idx[i] = c;
	}
	grow(b, 64 + 2*len idx);
	buf := b.b;
	o := b.n;
	buf[o] = byte 's'; o++;
	o = put32(buf, o, 0);
	o = put32(buf, o, 1);
	o = put32(buf, o, scale);
	o = put32(buf, o, x);
	o = put32(buf, o, y);
	o = putrect(buf, o, 0, 0, b.w, b.h);
	o = put32(buf, o, 0);
	o = put32(buf, o, 0);
	o = put16(buf, o, len idx);
	for(i = 0; i < len idx; i++)
		o = put16(buf, o, idx[i]);
	b.n = o;
	return len s * 6 * scale;

}

textwidth(s: string, scale: int): int
{
	if(scale < 1)
		scale = 1;
	if(scale > 3)
		scale = 3;
	return len s * 6 * scale;
}

bytes(b: ref Batch): array of byte
{
	if(b == nil || b.n == 0)
		return array[0] of byte;
	out := array[b.n] of byte;
	out[0:] = b.b[0:b.n];
	return out;
}
