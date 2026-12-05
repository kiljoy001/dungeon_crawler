Material: module
{
	PATH: con "/dis/lib/vault/material.dis";

	# Wall coordinates are fixed point in 0..S-1.
	S: con 1024;

	M: adt
	{
		id, name, pattern: string;
		base, light, dark: int;	# RRGGBBAA
		scale, wear, rough, spec, seed: int;
	};

	parse:	fn(text: string): (list of ref M, string);
	find:	fn(l: list of ref M, id: string): ref M;

	# Procedural height field (0..255) at wall coordinate (u,v).
	height:	fn(m: ref M, u, v, seed: int): int;
	# Derived normal, length about S.
	normal:	fn(m: ref M, u, v, seed: int): (int, int, int);
	# Shade the material.  lum is 0..255 after lights and fog.
	color:	fn(m: ref M, u, v, seed, lum: int): int;
	# Flat-plane shading: same height choice without the wall normal.
	colorflat:	fn(m: ref M, u, v, seed, lum: int): int;
};
