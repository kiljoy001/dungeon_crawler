implement Icons;

include "sys.m";

include "rules.m";

include "draw9.m";

include "icons.m";

sys: Sys;
d9: Draw9;

callings := array[] of { "warden", "wayfarer", "arcwright", "cantor", "mender" };
sizes := array[] of { 32, 48, 64 };
# After the classes' faces in the file, one each of these, FACE on a side.
people := array[] of { "smith", "goods", "relief", "camp", "inn", "guard", "keeper", "merchant", "villager",
	"lamplighter", "carrier", "watch", "mason", "shrouds", "clerk",
	"pub", "hunter", "delver", "gambler", "singer", "scribe",
	"stairwarden", "cisterngirl", "ashpilgrim", "stranger" };
faces: array of byte;	# data/portraits.bin, as build_portraits.py writes it
looked: int;

COLOURS: con 64;
FIRSTID: con 16;	# images of the draw server below this are the fonts

BACK:	con int 16r0C0A0CFF;
HELP:	con int 16r4C90B0FF;
HARM:	con int 16r8C3A2CFF;

names := array[] of { "sear", "bleed", "poison", "fear", "warded", "dazed", "knockout", "backlash", "enervate", "maimed", "in-the-wall", "down", "up" };
colours := array[] of { int 16rFF8A32FF, int 16rE8323CFF, int 16r7ED24AFF, int 16rB98CFFFF, int 16r7FD0F0FF, int 16rFFE05AFF, int 16rA8B4FFFF, int 16rFF5AB4FF, int 16rC878C8FF, int 16rE0D8C8FF, int 16r8878C0FF, int 16rE07A5AFF, int 16r8AE07AFF };
glyphs := array[] of {
	array[] of { ".....#......", ".....##.....", "....###.....", "...####..#..",
		"..#####.##..", "..########..", ".####+####..", ".###+++####.",
		".###+++####.", ".####+#####.", "..########..", "...######..." },
	array[] of { ".....#......", ".....#......", "....###.....", "....###.....",
		"...#####....", "...#####....", "..#######...", ".###+#####..",
		".##++#####..", ".###+#####..", "..#######...", "...#####...." },
	array[] of { "...######...", "..########..", ".##########.", ".##..##..##.",
		".##..##..##.", ".##########.", "..###..###..", "...######...",
		"...#.##.#...", "............", ".##......##.", "...##..##..." },
	array[] of { "............", "...######...", ".###....###.", "##..####..##",
		"#..##++##..#", "#..##++##..#", "##..####..##", ".###....###.",
		"...######...", "............", "..#..#..#...", "..#..#..#..." },
	array[] of { ".....##.....", ".###.##.###.", ".##########.", ".####++####.",
		".####++####.", ".##++++++##.", ".##++++++##.", ".####++####.",
		"..###++###..", "..########..", "...######...", ".....##....." },
	array[] of { ".....##.....", ".....##.....", "....####....", "############",
		".##########.", "..########..", "...######...", "..########..",
		"..###..###..", ".###....###.", ".#........#.", "............" },
	array[] of { ".......#####", "..........#.", ".........#..", "........#...",
		".......#####", "............", ".######.....", ".....##.....",
		"....##......", "...##.......", "..##........", ".######....." },
	array[] of { "....#.......", "...##.......", "..########..", ".##########.",
		"..########..", "...##...###.", "....#....##.", ".........##.",
		"........###.", ".##########.", ".#########..", "............" },
	array[] of { ".##....###..", "####..#####.", "#####..#####", "####..######",
		"#####..#####", ".####..####.", ".###..#####.", "..###..###..",
		"...#..###...", "....#.##....", ".....##.....", "............" },
	array[] of { ".........##.", "........####", ".......#####", "......###.#.",
		".....##.....", "...#...#....", "....#...#...", ".....##.....",
		".#.###......", "#####.......", "####........", ".##........." },
	array[] of { "############", "#..........#", "#....##....#", "#...####...#",
		"#...+##+...#", "#....##....#", "#..######..#", "#.#.####.#.#",
		"#.#.####.#.#", "#...####...#", "#...#..#...#", "############" },
	array[] of { "............", "....####....", "....####....", "....####....",
		"....####....", "....####....", ".##########.", "..########..",
		"...######...", "....####....", ".....##.....", "............" },
	array[] of { "............", ".....##.....", "....####....", "...######...",
		"..########..", ".##########.", "....####....", "....####....",
		"....####....", "....####....", "....####....", "............" }
};

inits()
{
	if(d9 != nil)
		return;
	sys = load Sys Sys->PATH;
	d9 = load Draw9 Draw9->PATH;
}

readfaces()
{
	if(looked)
		return;
	looked = 1;
	want := 0;
	for(i := 0; i < len sizes; i++)
		want += len callings * (COLOURS*3 + sizes[i]*sizes[i]);
	fd := sys->open("/data/portraits.bin", Sys->OREAD);
	if(fd == nil)
		return;
	all := want + len people * (COLOURS*3 + FACE*FACE);
	buf := array[all] of byte;
	n := 0;
	while(n < all){
		k := sys->read(fd, buf[n:], all - n);
		if(k <= 0)
			break;
		n += k;
	}
	if(n >= want)
		faces = buf[0:n];
}

lower(s: string): string
{
	for(i := 0; i < len s; i++)
		if(s[i] >= 'A' && s[i] <= 'Z')
			s[i] += 'a' - 'A';
	return s;
}

which(calling: string): int
{
	calling = lower(calling);
	for(i := 0; i < len callings; i++)
		if(callings[i] == calling)
			return i;
	return -1;
}

classcolor(calling: string): int
{
	case which(calling) {
	0 =>	return int 16r8AA2BAFF;
	1 =>	return int 16r4CC078FF;
	2 =>	return int 16rF27030FF;
	3 =>	return int 16rB072F0FF;
	4 =>	return int 16r34C98EFF;
	}
	return int 16rD49B4BFF;
}

portrait(b: ref Draw9->Batch, x, y, size: int, calling: string)
{
	inits();
	if(b == nil)
		return;
	c := which(calling);
	s := 0;
	while(s < len sizes - 1 && sizes[s] < size)
		s++;
	size = sizes[s];
	d9->rect(b, x + 2, y + 2, size, size, int 16r060504FF);
	readfaces();
	if(c >= 0 && faces != nil)
		face(b, x, y, c, s);
	else{
		d9->rect(b, x, y, size, size, int 16r141114FF);
		if(calling != "")
			d9->text(b, x + size/2 - 5, y + size/2 - 7, 2, classcolor(calling), calling[0:1]);
	}
	edge(b, x, y, size, classcolor(calling));
}

edge(b: ref Draw9->Batch, x, y, size, col: int)
{
	d9->rect(b, x, y, size, 1, col);
	d9->rect(b, x, y + size - 1, size, 1, col);
	d9->rect(b, x, y, 1, size, col);
	d9->rect(b, x + size - 1, y, 1, size, col);
}

# A face is sent once to a draw server and copied from there after, as the
# fonts are.
face(b: ref Draw9->Batch, x, y, c, s: int)
{
	o := 0;
	for(i := 0; i < len sizes; i++)
		o += c * (COLOURS*3 + sizes[i]*sizes[i]);
	for(i = 0; i < s; i++)
		o += COLOURS*3 + sizes[i]*sizes[i];
	picture(b, x, y, c * len sizes + s, sizes[s], o);
}

person(b: ref Draw9->Batch, x, y: int, id: string): int
{
	inits();
	if(b == nil)
		return 0;
	readfaces();
	o := 0;
	for(i := 0; i < len sizes; i++)
		o += len callings * (COLOURS*3 + sizes[i]*sizes[i]);
	for(i = 0; i < len people && people[i] != id; i++)
		o += COLOURS*3 + FACE*FACE;
	if(i == len people || o + COLOURS*3 + FACE*FACE > len faces)
		return 0;
	picture(b, x, y, len callings * len sizes + i, FACE, o);
	edge(b, x, y, FACE, int 16rD49B4BFF);
	return 1;
}

# The nth picture, size on a side, at o in the file.
picture(b: ref Draw9->Batch, x, y, n, size, o: int)
{
	bit := big 1 << n;
	if((b.pics & bit) == big 0){
		pal := faces[o:o + COLOURS*3];
		ink := faces[o + COLOURS*3:];
		pix := array[size*size*4] of byte;
		for(i := 0; i < size*size; i++){
			k := (int ink[i] & (COLOURS-1)) * 3;
			pix[4*i:] = pal[k:k+3];
			pix[4*i+3] = byte 255;
		}
		d9->image(b, FIRSTID + n, size, size, pix, 0);
		b.pics |= bit;
	}
	d9->blit(b, FIRSTID + n, 0, 0, size, size, x, y);
}

find(id: string): int
{
	for(i := 0; i < len names; i++)
		if(names[i] == id)
			return i;
	return -1;
}

glyph(a: ref Rules->Applied): (array of string, int)
{
	if(a == nil)
		return (nil, 0);
	i := find(a.id);
	if(i < 0)
		case a.kind {
		Rules->WARD =>	i = find("warded");
		Rules->SKIP =>	i = find("dazed");
		Rules->DOT =>	i = find("bleed");
		Rules->BACKFIRE =>	i = find("backlash");
		* =>
			i = find("down");
			if(a.delta > 0)
				i = find("up");
		}
	return (glyphs[i], colours[i]);
}

status(b: ref Draw9->Batch, x, y, scale: int, a: ref Rules->Applied)
{
	inits();
	(rows, col) := glyph(a);
	if(b == nil || rows == nil)
		return;
	side := SMALL * scale;
	d9->rect(b, x, y, side, side, BACK);
	rim := HARM;
	if(a.kind == Rules->WARD || a.delta > 0)
		rim = HELP;
	edge(b, x, y, side, rim);
	for(r := 0; r < len rows; r++)
		for(i := 0; i < len rows[r]; ){
			j := i + 1;
			while(j < len rows[r] && rows[r][j] == rows[r][i])
				j++;
			ink := col;
			if(rows[r][i] == '+')
				ink = int 16rFFF6DCFF;
			if(rows[r][i] != '.')
				d9->rect(b, x + (1+i)*scale, y + (1+r)*scale, (j-i)*scale, scale, ink);
			i = j;
		}
}
