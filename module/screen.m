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
		plus: array of Rect;	# what raises each, while there are points for it
		hpbar, mpbar, ppbar: Rect;
		abilities: Rect;
	};

	BagLayout: adt
	{
		w, h: int;
		header, body, entries, detail: Rect;
		rows: array of Rect;
		equip: array of Rect;	# weapon, armor, charm, helm, boots, gloves, ring, amulet
		use: Rect;
		equipbtn: Rect;		# explicit EQUIP action button
		members: array of Rect;	# party recipient tabs
		off, vis: int;		# scroll window into the bag
		track, thumb: Rect;	# left-side scrollbar (empty if it fits)
	};

	B_SELECT, B_USE, B_EQUIP, B_MEMBER, B_SCROLL: con iota;

	BagAction: adt
	{
		kind, index: int;
	};

	LogLayout: adt
	{
		w, h: int;
		header, body: Rect;
		rows: array of Rect;
	};

	CreateLayout: adt
	{
		w, h: int;
		header: Rect;
		slots, name: array of Rect;	# the four who go
		cards: array of Rect;		# one per calling
		start: Rect;
	};

	C_SLOT, C_CARD, C_NAME, C_START: con iota;

	CreateAction: adt
	{
		kind, index: int;
	};

	ConfirmLayout: adt
	{
		w, h: int;
		header, body, yes, no: Rect;
	};

	LevelLayout: adt
	{
		w, h: int;
		header, body: Rect;
		rows: array of Rect;	# five stats
		plus, minus: array of Rect;
		done: Rect;
	};

	L_PLUS, L_MINUS, L_DONE: con iota;

	LevelAction: adt
	{
		kind, index: int;
	};

	EndLayout: adt
	{
		w, h: int;
		header, title, body, prompt: Rect;
		other: Rect;	# the second button, if there are two
		rows: array of Rect;
	};

	TownLayout: adt
	{
		w, h: int;
		header, art, stock, detail, buy, sell, retire: Rect;
		rows: array of Rect;
		room: int;	# the view shows the room behind the windows
	};

	T_SELECT, T_BUY, T_SELL, T_LEAVE: con iota;

	TownAction: adt
	{
		kind, index: int;
	};

	BattleLayout: adt
	{
		w, h: int;
		header, enemy, log, party, command: Rect;
		commands: array of Rect;	# ATTACK..FLEE
		overlay: Rect;			# ability/item overlay
		overlayrows: array of Rect;	# up to 8 rows
	};

	bagLayout:	fn(w, h, items, off: int): ref BagLayout;
	drawBag:	fn(b: ref Draw9->Batch, l: ref BagLayout,
			bag: list of (string, int), cat: ref Data->Catalog,
			party: array of ref PartyMember, selected, member: int);
	drawBagGold:	fn(b: ref Draw9->Batch, l: ref BagLayout, gold: int);
	drawBagMsg:	fn(b: ref Draw9->Batch, l: ref BagLayout, msg: string);
	tapBag:		fn(l: ref BagLayout, items, selected: int,
			x, y: int): ref BagAction;

	logLayout:	fn(w, h, lines: int): ref LogLayout;
	drawLog:	fn(b: ref Draw9->Batch, l: ref LogLayout,
			lines: list of string, selected: int);
	tapLog:		fn(l: ref LogLayout, x, y: int): int;

	partyLayout:	fn(w, h, members: int): ref PartyLayout;
	skilllisted:	fn(c: ref Rules->Character, ab: ref Rules->Ability): int;
	drawParty:	fn(b: ref Draw9->Batch, l: ref PartyLayout,
			party: array of ref PartyMember, selected: int,
			cat: ref Data->Catalog);
	tapParty:	fn(l: ref PartyLayout, x, y: int): int;
	# The stat whose + is at x, y, or -1.
	tapPartyStat:	fn(l: ref PartyLayout, x, y: int): int;
	# The party screen's field techniques: one button each under the
	# pools, a row of up to four, and a line for what came of the last.
	partyTechRects:	fn(l: ref PartyLayout, n: int): array of Rect;
	drawPartyTechs:	fn(b: ref Draw9->Batch, l: ref PartyLayout,
			labels: array of string, usable: array of int,
			pending: int, msg: string);
	tapPartyTech:	fn(l: ref PartyLayout, n, x, y: int): int;

	createLayout:	fn(w, h: int): ref CreateLayout;
	# party holds a calling's index for each slot; slot is the one a
	# tapped calling will fill.
	drawCreate:	fn(b: ref Draw9->Batch, l: ref CreateLayout,
		cat: ref Data->Catalog, party: array of int,
		names: array of string, slot: int);
	tapCreate:	fn(l: ref CreateLayout, x, y: int): ref CreateAction;

	confirmLayout:	fn(w, h: int): ref ConfirmLayout;
	drawConfirm:	fn(b: ref Draw9->Batch, l: ref ConfirmLayout,
			prompt: string);
	drawYesNo:	fn(b: ref Draw9->Batch, l: ref ConfirmLayout);
	tapConfirm:	fn(l: ref ConfirmLayout, x, y: int): int;

	callingkit:	fn(c: ref Data->Calling): string;

	levelLayout:	fn(w, h: int): ref LevelLayout;
	drawLevel:	fn(b: ref Draw9->Batch, l: ref LevelLayout,
			cat: ref Data->Catalog, c: ref Rules->Character);
	tapLevel:	fn(l: ref LevelLayout, x, y: int): ref LevelAction;

	endLayout:	fn(w, h, lines, buttons: int): ref EndLayout;
	drawEnd:	fn(b: ref Draw9->Batch, l: ref EndLayout,
			title: string, lines, buttons: list of string);
	# 1 the first button, 2 the second, 3 the words, 0 nothing.
	tapEnd:		fn(l: ref EndLayout, x, y: int): int;

	# Past TOWNROWS items the last row turns the page, TOWNROWS-1 to a page.
	TOWNROWS: con 12;
	townLayout:	fn(w, h, items: int): ref TownLayout;
	# The same over a picture of the room: the wares in a window at the left,
	# what the keeper says along the foot.  Fewer than no items is the inn,
	# which has no shelf: buy is its bed.
	roomLayout:	fn(w, h, items: int): ref TownLayout;
	# A shop: items is the list shown, the shop's stock to buy from or,
	# when selling, what the party carries that has a price.
	# left is how many of each row the shelf still holds (nil when selling).
	# The keeper has a face (icons->person), a name, and is saying words.
	drawTown:	fn(b: ref Draw9->Batch, l: ref TownLayout,
			items: array of ref Rules->Item, left: array of int,
			bag: list of (string, int),
			gold, selected, complete, selling: int, msg, face, keeper, words: string);
	# The public house's tables: who is in (the selected one sat with, or
	# -1), and what they are saying.  treat is what the first button says.
	tableLayout:	fn(w, h, people: int): ref TownLayout;
	drawTables:	fn(b: ref Draw9->Batch, l: ref TownLayout, people: array of string,
			selected, gold: int, treat, msg, face, who, words: string);
	tapTown:	fn(l: ref TownLayout, items, selected, x, y: int): ref TownAction;

	battleLayout:	fn(w, h: int): ref BattleLayout;
	drawBattle:	fn(b: ref Draw9->Batch, l: ref BattleLayout,
			st: ref Battle->State, selectedcmd: int);
	drawFlow:	fn(b: ref Draw9->Batch, l: ref BattleLayout,
			f: ref Flow->State);
	tapBattle:	fn(l: ref BattleLayout, f: ref Flow->State,
			x, y: int): list of ref Battle->Event;
};
