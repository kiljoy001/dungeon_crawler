implement Rng;

include "rng.m";

MOD:	con big 4294967296;
MULT:	con big 1664525;
INC:	con big 1013904223;
HALF:	con big 2147483648;

new(seed: big): ref State
{
	s := seed % MOD;
	if(s < big 0)
		s += MOD;
	return ref State(s);
}

nextu(r: ref State): int
{
	r.s = (MULT * r.s + INC) % MOD;
	return int (r.s >> 1);
}

range(r: ref State, n: int): int
{
	if(n <= 0)
		return -1;
	lim := HALF - (HALF % big n);
	for(;;){
		v := big nextu(r);
		if(v < lim)
			return int (v % big n);
	}
}

roll(r: ref State, lo, hi: int): int
{
	if(hi < lo)
		return -1;
	n := hi - lo + 1;
	if(n <= 0)
		return -1;
	return lo + range(r, n);
}

save(r: ref State): string
{
	return string r.s;
}

restore(s: string): ref State
{
	if(len s == 0)
		return nil;
	v := big 0;
	for(i := 0; i < len s; i++){
		c := int s[i];
		if(c < '0' || c > '9')
			return nil;
		v = v * big 10 + big (c - '0');
	}
	return ref State(v % MOD);
}
