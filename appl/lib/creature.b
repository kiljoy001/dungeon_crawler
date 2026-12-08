implement Creature;

include "creature.m";

d9: Draw9;

# 16-phase smooth sine approximation (-100..100) for fluid Phantasy Star idle motion
SIN16 := array[] of {
	0, 38, 71, 92, 100, 92, 71, 38,
	0, -38, -71, -92, -100, -92, -71, -38
};

# Rich 16-bit Phantasy Star-inspired monster palettes (outline, dark, mid, light, accent)
OUTLINE:	con int 16r080A10FF;
SHADOW:		con int 16r06080EFF;
WHITE:		con int 16rF4F0E6FF;

BEAST_D:	con int 16r3D291EFF;
BEAST_M:	con int 16r6B4732FF;
BEAST_L:	con int 16r9E7254FF;
BEAST_H:	con int 16rC89C76FF;
BEAST_EYE:	con int 16rFFD038FF;
BEAST_CLAW:	con int 16rE0D8C8FF;
BEAST_RED:	con int 16rB83232FF;

FLY_D:		con int 16r2D3554FF;
FLY_M:		con int 16r4D5C8AFF;
FLY_L:		con int 16r8496C8FF;
FLY_GLOW:	con int 16r9CE8FFFF;
FLY_SPOT:	con int 16rFFD858FF;

EEL_D:		con int 16r163A42FF;
EEL_M:		con int 16r28666EFF;
EEL_L:		con int 16r4CA0A4FF;
EEL_H:		con int 16r8CE0D8FF;
EEL_FIN:	con int 16r70D4A8FF;

PILG_D:		con int 16r241B34FF;
PILG_M:		con int 16r42325CFF;
PILG_L:		con int 16r6A548CFF;
PILG_GOLD:	con int 16rD8A848FF;
PILG_GLOW:	con int 16r78F0FFFF;

SENT_D:		con int 16r2C323CFF;
SENT_M:		con int 16r4E5868FF;
SENT_L:		con int 16r808CA0FF;
SENT_H:		con int 16rB8C4D4FF;
SENT_VIS:	con int 16rFF4838FF;
SENT_CORE:	con int 16r58C8FFFF;

WARD_D:		con int 16r260E14FF;
WARD_M:		con int 16r561C24FF;
WARD_L:		con int 16r8C2E36FF;
WARD_GOLD:	con int 16rE8A838FF;
WARD_FIRE:	con int 16rFF7A28FF;
WARD_HOT:	con int 16rFFF098FF;

inits()
{
	if(d9 == nil)
		d9 = load Draw9 Draw9->PATH;
}

sin16(phase: int): int
{
	p := phase % 16;
	if(p < 0)
		p += 16;
	return SIN16[p];
}

# Draw one crisp pixel-art block on a 32x32 virtual grid scaled by ps.
px(b: ref Draw9->Batch, ox, oy, ps, gx, gy, gw, gh, col: int)
{
	if(gw <= 0 || gh <= 0)
		return;
	d9->rect(b, ox + gx*ps, oy + gy*ps, gw*ps, gh*ps, col);
}

# Soft layered ground shadow ellipse
drawshadow(b: ref Draw9->Batch, cx, basey, rw, ps: int)
{
	d9->rect(b, cx - rw, basey - ps, rw*2, ps*2, SHADOW);
	d9->rect(b, cx - rw*3/4, basey - ps*2, rw*3/2, ps*3, SHADOW);
}

drawbeast(b: ref Draw9->Batch, ox, oy, ps, ph: int)
{
	# Smooth breathing + subtle forward prowl + tail flick
	br := sin16(ph) * ps / 70;
	jaw := 0;
	if(sin16(ph + 4) > 55)
		jaw = 1;
	tail := sin16(ph * 2) / 45;

	# Tail (curled barbed tail on right)
	px(b, ox, oy + br, ps, 23, 18 + tail, 4, 2, OUTLINE);
	px(b, ox, oy + br, ps, 26, 15 + tail, 3, 4, OUTLINE);
	px(b, ox, oy + br, ps, 24, 18 + tail, 3, 1, BEAST_M);
	px(b, ox, oy + br, ps, 27, 16 + tail, 1, 3, BEAST_L);

	# Back hind leg
	px(b, ox, oy, ps, 19, 21, 5, 8, OUTLINE);
	px(b, ox, oy, ps, 20, 22, 3, 6, BEAST_D);
	px(b, ox, oy, ps, 18, 27, 5, 2, BEAST_CLAW);

	# Torso & hunched muscular back
	px(b, ox, oy + br, ps, 10, 12, 14, 11, OUTLINE);
	px(b, ox, oy + br, ps, 12, 10, 10, 3, OUTLINE);
	px(b, ox, oy + br, ps, 11, 13, 12, 9, BEAST_M);
	px(b, ox, oy + br, ps, 13, 11, 8, 3, BEAST_L);
	px(b, ox, oy + br, ps, 12, 13, 5, 3, BEAST_H);
	# Bristling dorsal fur tufts
	px(b, ox, oy + br, ps, 13, 9, 2, 2, BEAST_L);
	px(b, ox, oy + br, ps, 16, 9, 2, 2, BEAST_L);
	px(b, ox, oy + br, ps, 19, 10, 2, 2, BEAST_M);
	# Underbelly shadow
	px(b, ox, oy + br, ps, 13, 20, 9, 2, BEAST_D);

	# Front legs & sharp claws
	px(b, ox, oy, ps, 10, 20, 4, 9, OUTLINE);
	px(b, ox, oy, ps, 11, 21, 2, 7, BEAST_M);
	px(b, ox, oy, ps, 11, 21, 1, 5, BEAST_L);
	px(b, ox, oy, ps, 9, 27, 4, 2, BEAST_CLAW);
	px(b, ox, oy, ps, 15, 21, 4, 8, OUTLINE);
	px(b, ox, oy, ps, 16, 22, 2, 6, BEAST_D);
	px(b, ox, oy, ps, 14, 27, 3, 2, BEAST_CLAW);

	# Head, pointed ears, snarling snout & fangs
	hy := oy + br + br/2;
	px(b, ox, hy, ps, 4, 11, 10, 9, OUTLINE);
	px(b, ox, hy, ps, 5, 12, 8, 7, BEAST_M);
	px(b, ox, hy, ps, 6, 12, 6, 3, BEAST_L);
	# Ears
	px(b, ox, hy, ps, 8, 7, 3, 5, OUTLINE);
	px(b, ox, hy, ps, 12, 8, 3, 4, OUTLINE);
	px(b, ox, hy, ps, 9, 8, 1, 3, BEAST_H);
	px(b, ox, hy, ps, 13, 9, 1, 2, BEAST_L);
	# Snout & open jaw
	px(b, ox, hy, ps, 2, 14, 5, 4, OUTLINE);
	px(b, ox, hy, ps, 3, 15, 4, 2, BEAST_L);
	px(b, ox, hy, ps, 2, 15, 1, 1, OUTLINE);
	# Snarling mouth + white fangs
	px(b, ox, hy, ps, 3, 17, 5, 2 + jaw, BEAST_RED);
	px(b, ox, hy, ps, 3, 17, 1, 2, WHITE);
	px(b, ox, hy, ps, 6, 17, 1, 2, WHITE);
	# Glowing amber eye
	px(b, ox, hy, ps, 6, 13, 3, 2, OUTLINE);
	px(b, ox, hy, ps, 7, 13, 2, 2, BEAST_EYE);
	px(b, ox, hy, ps, 7, 13, 1, 1, WHITE);
}

drawflyer(b: ref Draw9->Batch, ox, oy, ps, ph: int)
{
	# Fluid hovering arc + sweeping 16-phase wingbeat
	hov := sin16(ph) * ps / 24;
	wing := sin16(ph * 2) / 28;	# -3..+3 grid rows

	# Left swept wing (outline + layered feathers + glowing eyespot)
	px(b, ox, oy + hov, ps, 1, 8 + wing, 12, 9, OUTLINE);
	px(b, ox, oy + hov, ps, 2, 9 + wing, 10, 7, FLY_M);
	px(b, ox, oy + hov, ps, 3, 9 + wing, 8, 3, FLY_L);
	px(b, ox, oy + hov, ps, 4, 10 + wing, 5, 1, FLY_GLOW);
	px(b, ox, oy + hov, ps, 5, 12 + wing, 3, 3, FLY_D);
	px(b, ox, oy + hov, ps, 6, 13 + wing, 2, 2, FLY_SPOT);
	# Lower left wing lobe
	px(b, ox, oy + hov, ps, 4, 16 + wing/2, 8, 5, OUTLINE);
	px(b, ox, oy + hov, ps, 5, 16 + wing/2, 6, 4, FLY_D);
	px(b, ox, oy + hov, ps, 6, 17 + wing/2, 4, 2, FLY_M);

	# Right swept wing
	px(b, ox, oy + hov, ps, 19, 8 + wing, 12, 9, OUTLINE);
	px(b, ox, oy + hov, ps, 20, 9 + wing, 10, 7, FLY_M);
	px(b, ox, oy + hov, ps, 21, 9 + wing, 8, 3, FLY_L);
	px(b, ox, oy + hov, ps, 23, 10 + wing, 5, 1, FLY_GLOW);
	px(b, ox, oy + hov, ps, 24, 12 + wing, 3, 3, FLY_D);
	px(b, ox, oy + hov, ps, 24, 13 + wing, 2, 2, FLY_SPOT);
	# Lower right wing lobe
	px(b, ox, oy + hov, ps, 20, 16 + wing/2, 8, 5, OUTLINE);
	px(b, ox, oy + hov, ps, 21, 16 + wing/2, 6, 4, FLY_D);
	px(b, ox, oy + hov, ps, 22, 17 + wing/2, 4, 2, FLY_M);

	# Central thorax & glowing segmented abdomen
	px(b, ox, oy + hov, ps, 12, 11, 8, 13, OUTLINE);
	px(b, ox, oy + hov, ps, 13, 12, 6, 11, FLY_D);
	px(b, ox, oy + hov, ps, 14, 13, 4, 9, FLY_M);
	px(b, ox, oy + hov, ps, 14, 15, 4, 1, FLY_GLOW);
	px(b, ox, oy + hov, ps, 14, 18, 4, 1, FLY_GLOW);
	px(b, ox, oy + hov, ps, 15, 21, 2, 2, FLY_SPOT);

	# Head, feathered antennae & luminous eyes
	px(b, ox, oy + hov, ps, 13, 7, 6, 5, OUTLINE);
	px(b, ox, oy + hov, ps, 14, 8, 4, 3, FLY_L);
	px(b, ox, oy + hov, ps, 14, 9, 1, 2, FLY_SPOT);
	px(b, ox, oy + hov, ps, 17, 9, 1, 2, FLY_SPOT);
	px(b, ox, oy + hov, ps, 11, 4, 2, 3, FLY_GLOW);
	px(b, ox, oy + hov, ps, 19, 4, 2, 3, FLY_GLOW);
	px(b, ox, oy + hov, ps, 12, 6, 2, 2, FLY_L);
	px(b, ox, oy + hov, ps, 18, 6, 2, 2, FLY_L);
}

draweel(b: ref Draw9->Batch, ox, oy, ps, ph: int)
{
	# Sinuous 9-segment undulating sea/cistern serpent with traveling wave
	for(i := 0; i < 8; i++){
		sx := 24 - i*2;
		sy := 22 - i*2 + sin16(ph + i*2) / 38;
		sw := 5;
		sh := 5;
		if(i > 5){
			sw = 4;
			sh = 4;
		}
		px(b, ox, oy, ps, sx, sy, sw + 2, sh + 2, OUTLINE);
		px(b, ox, oy, ps, sx + 1, sy + 1, sw, sh, EEL_D);
		px(b, ox, oy, ps, sx + 1, sy + 1, sw - 1, sh - 2, EEL_M);
		if(i % 2 == 0)
			px(b, ox, oy, ps, sx + 2, sy + 1, 2, 1, EEL_H);
		# Translucent dorsal fin crest
		px(b, ox, oy, ps, sx + 1, sy - 1, 3, 2, EEL_FIN);
	}
	# Rising fanged head on upper-left
	hy := 8 + sin16(ph) / 40;
	px(b, ox, oy, ps, 4, hy, 10, 8, OUTLINE);
	px(b, ox, oy, ps, 5, hy + 1, 8, 6, EEL_M);
	px(b, ox, oy, ps, 6, hy + 1, 6, 3, EEL_L);
	px(b, ox, oy, ps, 7, hy + 2, 2, 2, BEAST_EYE);
	px(b, ox, oy, ps, 7, hy + 2, 1, 1, WHITE);
	# Snapping jaw & fangs
	px(b, ox, oy, ps, 3, hy + 5, 6, 2, BEAST_RED);
	px(b, ox, oy, ps, 4, hy + 5, 1, 2, WHITE);
	px(b, ox, oy, ps, 7, hy + 5, 1, 2, WHITE);
	# Water ripples at base
	rw := 10 + sin16(ph + 4) / 40;
	px(b, ox, oy, ps, 16 - rw, 27, rw*2, 1, EEL_H);
	px(b, ox, oy, ps, 16 - rw + 3, 29, rw*2 - 6, 1, EEL_L);
}

drawpilgrim(b: ref Draw9->Batch, ox, oy, ps, ph: int)
{
	# Spectral floating cloak with gentle drift + glowing lantern staff
	fl := sin16(ph) * ps / 28;
	wisp := sin16(ph + 5) / 45;

	# Ornate staff + glowing spirit lantern on right
	px(b, ox, oy + fl/2, ps, 23, 6, 3, 22, OUTLINE);
	px(b, ox, oy + fl/2, ps, 24, 7, 1, 20, PILG_GOLD);
	px(b, ox, oy + fl/2, ps, 21, 5, 7, 4, OUTLINE);
	px(b, ox, oy + fl/2, ps, 22, 6, 5, 2, PILG_GOLD);
	px(b, ox, oy + fl/2, ps, 22, 9, 5, 5, OUTLINE);
	px(b, ox, oy + fl/2, ps, 23, 10, 3, 3, PILG_GLOW);
	px(b, ox, oy + fl/2, ps, 24, 11, 1, 1, WHITE);

	# Layered tattered robe
	px(b, ox, oy + fl, ps, 8, 12, 14, 15, OUTLINE);
	px(b, ox, oy + fl, ps, 9, 13, 12, 13, PILG_D);
	px(b, ox, oy + fl, ps, 11, 13, 8, 12, PILG_M);
	px(b, ox, oy + fl, ps, 12, 14, 3, 10, PILG_L);
	# Gold stole trim down center
	px(b, ox, oy + fl, ps, 14, 13, 2, 11, PILG_GOLD);
	# Tattered hem wisps
	px(b, ox, oy + fl, ps, 9, 26 + wisp, 2, 2, PILG_D);
	px(b, ox, oy + fl, ps, 14, 26 - wisp, 3, 2, PILG_M);
	px(b, ox, oy + fl, ps, 19, 26 + wisp, 2, 2, PILG_D);

	# Deep hood & twin glowing spectral eyes
	px(b, ox, oy + fl, ps, 10, 4, 10, 9, OUTLINE);
	px(b, ox, oy + fl, ps, 11, 5, 8, 7, PILG_M);
	px(b, ox, oy + fl, ps, 12, 5, 4, 3, PILG_L);
	px(b, ox, oy + fl, ps, 12, 7, 6, 5, OUTLINE);
	px(b, ox, oy + fl, ps, 13, 9, 1, 1, PILG_GLOW);
	px(b, ox, oy + fl, ps, 16, 9, 1, 1, PILG_GLOW);
}

drawsentinel(b: ref Draw9->Batch, ox, oy, ps, ph: int)
{
	# Heavy armored guardian with pulsing rune core & halberd
	br := sin16(ph) * ps / 85;

	# Halberd on right
	px(b, ox, oy + br, ps, 25, 3, 3, 26, OUTLINE);
	px(b, ox, oy + br, ps, 26, 4, 1, 24, SENT_L);
	px(b, ox, oy + br, ps, 21, 4, 5, 7, OUTLINE);
	px(b, ox, oy + br, ps, 22, 5, 3, 5, SENT_H);
	px(b, ox, oy + br, ps, 22, 5, 1, 5, WHITE);

	# Heavy armored greaves
	px(b, ox, oy, ps, 9, 21, 5, 8, OUTLINE);
	px(b, ox, oy, ps, 17, 21, 5, 8, OUTLINE);
	px(b, ox, oy, ps, 10, 22, 3, 6, SENT_M);
	px(b, ox, oy, ps, 18, 22, 3, 6, SENT_M);
	px(b, ox, oy, ps, 10, 22, 1, 5, SENT_H);
	px(b, ox, oy, ps, 18, 22, 1, 5, SENT_H);

	# Broad chestplate & pauldrons
	px(b, ox, oy + br, ps, 6, 10, 19, 12, OUTLINE);
	px(b, ox, oy + br, ps, 7, 11, 17, 10, SENT_D);
	px(b, ox, oy + br, ps, 9, 11, 13, 9, SENT_M);
	px(b, ox, oy + br, ps, 10, 12, 11, 3, SENT_L);
	# Pauldrons
	px(b, ox, oy + br, ps, 5, 10, 5, 6, OUTLINE);
	px(b, ox, oy + br, ps, 6, 11, 3, 4, SENT_H);
	px(b, ox, oy + br, ps, 21, 10, 5, 6, OUTLINE);
	px(b, ox, oy + br, ps, 22, 11, 3, 4, SENT_H);
	# Pulsing chest rune core
	coreCol := SENT_CORE;
	if(sin16(ph * 2) > 40)
		coreCol = WHITE;
	px(b, ox, oy + br, ps, 13, 14, 5, 4, OUTLINE);
	px(b, ox, oy + br, ps, 14, 15, 3, 2, coreCol);

	# Helmet & glowing crimson visor slit
	px(b, ox, oy + br, ps, 11, 4, 9, 7, OUTLINE);
	px(b, ox, oy + br, ps, 12, 5, 7, 5, SENT_L);
	px(b, ox, oy + br, ps, 13, 5, 3, 2, SENT_H);
	px(b, ox, oy + br, ps, 12, 7, 7, 2, OUTLINE);
	px(b, ox, oy + br, ps, 13, 7, 5, 1, SENT_VIS);
}

drawwarden(b: ref Draw9->Batch, ox, oy, ps, ph: int)
{
	# Towering boss: horned Ash Warden with molten chest furnace & flaming blade
	br := sin16(ph) * ps / 65;
	fl := sin16(ph * 2) / 45;

	# Ragged crimson cape
	px(b, ox, oy + br, ps, 4, 11, 23, 17, OUTLINE);
	px(b, ox, oy + br, ps, 5, 12, 21, 15, WARD_D);
	px(b, ox, oy + br, ps, 6, 13, 19, 12, WARD_M);

	# Flaming greatsword on right
	px(b, ox, oy + br, ps, 25, 2 + fl, 4, 21, WARD_FIRE);
	px(b, ox, oy + br, ps, 26, 4 + fl, 2, 18, WARD_HOT);
	px(b, ox, oy + br, ps, 23, 21, 7, 2, WARD_GOLD);
	px(b, ox, oy + br, ps, 26, 23, 2, 5, WARD_D);

	# Armored torso & molten ember furnace
	px(b, ox, oy + br, ps, 8, 10, 15, 14, OUTLINE);
	px(b, ox, oy + br, ps, 9, 11, 13, 12, WARD_M);
	px(b, ox, oy + br, ps, 10, 11, 11, 4, WARD_L);
	# Molten furnace ribs
	px(b, ox, oy + br, ps, 12, 14, 7, 6, OUTLINE);
	px(b, ox, oy + br, ps, 13, 15, 5, 4, WARD_FIRE);
	px(b, ox, oy + br, ps, 14, 16, 3, 2, WARD_HOT);

	# Heavy legs
	px(b, ox, oy, ps, 9, 23, 5, 6, OUTLINE);
	px(b, ox, oy, ps, 17, 23, 5, 6, OUTLINE);
	px(b, ox, oy, ps, 10, 24, 3, 4, WARD_L);
	px(b, ox, oy, ps, 18, 24, 3, 4, WARD_L);

	# Horned obsidian helm & molten eyes
	px(b, ox, oy + br, ps, 10, 4, 11, 7, OUTLINE);
	px(b, ox, oy + br, ps, 11, 5, 9, 5, WARD_L);
	# Curved horns
	px(b, ox, oy + br, ps, 6, 2, 5, 4, OUTLINE);
	px(b, ox, oy + br, ps, 7, 3, 3, 2, WARD_GOLD);
	px(b, ox, oy + br, ps, 20, 2, 5, 4, OUTLINE);
	px(b, ox, oy + br, ps, 21, 3, 3, 2, WARD_GOLD);
	# Glowing eyes
	px(b, ox, oy + br, ps, 12, 7, 2, 2, WARD_HOT);
	px(b, ox, oy + br, ps, 17, 7, 2, 2, WARD_HOT);
}

draw(b: ref Draw9->Batch, x, y, w, h: int, shape: string, seed, ms: int)
{
	inits();
	if(b == nil || w < 8 || h < 8)
		return;
	# Pixel scale for a 32x32 sprite centered in (x, y, w, h)
	ps := w / 34;
	if(h / 34 < ps)
		ps = h / 34;
	if(ps < 1)
		ps = 1;
	ox := x + (w - 32*ps) / 2;
	oy := y + (h - 32*ps) / 2;
	ph := (ms / 75 + seed) % 16;

	drawshadow(b, ox + 16*ps, oy + 29*ps, 11*ps, ps);

	case shape {
	"flyer" =>
		drawflyer(b, ox, oy, ps, ph);
	"eel" =>
		draweel(b, ox, oy, ps, ph);
	"pilgrim" =>
		drawpilgrim(b, ox, oy, ps, ph);
	"sentinel" =>
		drawsentinel(b, ox, oy, ps, ph);
	"warden" =>
		drawwarden(b, ox, oy, ps, ph);
	* =>
		drawbeast(b, ox, oy, ps, ph);
	}
}
