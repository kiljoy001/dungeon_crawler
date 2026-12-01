include "draw9.m";
include "battle.m";

Screen: module
{
	PATH: con "/dis/lib/vault/screen.dis";

	Rect: adt
	{
		x, y, w, h: int;
	};

	PartyMember: adt
	{
		c: ref Rules->Character;
		abilities: list of string;
	};

	PartyLayout: adt
	{
		w, h: int;
		header, body, tabs: Rect;
		tab: array of Rect;
		stats: array of Rect;	# five stat rows
		hpbar, mpbar, ppbar: Rect;
		abilities: Rect;
	};

	partyLayout:	fn(w, h, members: int): ref PartyLayout;
	drawParty:	fn(b: ref Draw9->Batch, l: ref PartyLayout,
			party: array of ref PartyMember, selected: int,
			cat: ref Data->Catalog);
};
