implement Keepers;

include "sys.m";

include "save.m";
	rules: Rules;

include "keepers.m";

inits()
{
	if(rules == nil)
		rules = load Rules Rules->PATH;
}

name(trade: string): string
{
	case trade {
	"smith" =>	return "Hedda the Smith";
	"relief" =>	return "Linnet of the Relief Stall";
	"camp" =>	return "Wick the Trader";
	"inn" =>	return INNKEEPER;
	"pub" =>	return PUBLICAN;
	* =>		return "Old Tobin";
	}
}

walkers := array[] of {
	(" the lamplighter", "lamplighter"), (" the water carrier", "carrier"), (" of the watch", "watch"),
	(" the mason", "mason"), (" the shroud maker", "shrouds"), (" the old clerk", "clerk"),
};

faceof(who: string): string
{
	case who {
	"Watchman Vance" =>	return "guard";
	"Bramwell the Merchant" =>	return "merchant";
	"The threshold keeper" =>	return "keeper";
	"Maren of Threshold" =>	return "villager";
	INNKEEPER =>	return "inn";
	PUBLICAN =>	return "pub";
	"Sabra the Hunter" =>	return "hunter";
	"Old Garrick" =>	return "delver";
	"Fenn Lucky" =>	return "gambler";
	"Tansy Reed" =>	return "singer";
	"Osric the Clerk" =>	return "scribe";
	"The stair warden" =>	return "stairwarden";
	"The cistern girl" =>	return "cisterngirl";
	"The ash pilgrim" =>	return "ashpilgrim";
	"A road stranger" =>	return "stranger";
	}
	# Those who walk about have a name of their own in every run, and are known
	# by their trade (Lore's titles).
	for(i := 0; i < len walkers; i++){
		(title, face) := walkers[i];
		if(len who > len title && who[len who - len title:] == title)
			return face;
	}
	return "";
}

oneof(l: array of string, n: int): string
{
	if(n < 0)
		n = -n;
	return l[n % len l];
}

# How the party looks to someone across a counter: the first of them down,
# and whether any is badly hurt.
state(party: array of ref Save->Member): (string, int)
{
	hurt := 0;
	for(i := 0; i < len party; i++){
		m := party[i];
		if(m == nil || m.c == nil)
			continue;
		if(m.c.hp <= 0)
			return (m.c.name, 0);
		if(m.c.hp * 3 < rules->charmaxhp(m.c))
			hurt = 1;
	}
	return ("", hurt);
}

# Whether anyone in the party can wear or wield it.
fits(party: array of ref Save->Member, it: ref Rules->Item): int
{
	for(i := 0; i < len party; i++)
		if(party[i] != nil && party[i].c != nil && rules->unfit(party[i].c, it) == "")
			return 1;
	return 0;
}

greet(trade: string, party: array of ref Save->Member, n: int): string
{
	(down, hurt) := state(party);
	if(down != "")
		case trade {
		"smith" =>	return "That's " + down + " you're carrying.  Iron won't mend that.  Go and see Linnet.";
		"relief" =>	return "Oh, " + down + "!  Lay them here.  I have salts that will wake them, if you can pay for the jar.";
		"pub" =>	return "Put " + down + " by the fire.  It won't cure them, but it's warm.  What'll the rest of you have?";
		"camp" =>	return down + " won't walk out of here alone.  I've something for that.  I always do.";
		* =>	return "Dear me, is that " + down + "?  The relief stall is the place for it, my friends, not mine.";
		}
	if(hurt)
		case trade {
		"smith" =>	return "You're bleeding on my floor.  Better plate, or quicker feet.  I only sell the one.";
		"relief" =>	return "Sit down before you fall down.  The salve is the green one.";
		"pub" =>	return "That's a lot of red on you.  Sit, before you slide.  First thing's a clean cloth, and that's free.";
		"camp" =>	return "I smelled the blood before I saw your light.  So will they.  Buy something.";
		* =>	return "You look half dead!  Which half is buying?";
		}
	case trade {
	"smith" =>
		return oneof(array[] of {
			"Edges on the left, armour on the right.  Don't touch the hot ones.",
			"If it broke, you hit something you shouldn't have.  Show me what you want.",
			"I made most of these.  The rest I made better." }, n);
	"relief" =>
		return oneof(array[] of {
			"Cures and charms.  Take more than you think you need.  Everyone wishes they had.",
			"Good morning.  Nobody hurt?  Then let's keep it so.",
			"Read the label before you drink it.  Please." }, n);
	"pub" =>
		return oneof(array[] of {
			"Evening.  What'll it be?  It's all strong, and it all bites back.",
			"Mind your heads on the lantern.  Everybody does, once.",
			"Drink it here or take it down with you.  The regulars talk, if you wet their tongues." }, n);
	"camp" =>
		return oneof(array[] of {
			"No one follows me down here.  So I charge what I like.",
			"Keep your lamp low.  What do you need?",
			"I've been further down than you.  I came back up for the prices." }, n);
	}
	return oneof(array[] of {
		"Come in, come in!  A little of everything, and no questions about where it's from.",
		"Ah, customers!  Mind the step, mind the cat, mind the prices.",
		"If I haven't got it, you don't need it." }, n);
}

advise(trade: string, party: array of ref Save->Member, it: ref Rules->Item, who, old: string): string
{
	inits();
	if(it == nil)
		return "";
	if(it.slot == "")
		case trade {
		"pub" =>	return it.text;
		"smith" =>	return "The " + it.name + "?  Not my work, but it's sound.";
		"relief" =>	return "The " + it.name + ".  It does what it says, and I say so myself.";
		"camp" =>	return it.name + ".  You'll be glad of it one floor from now.";
		* =>	return "The " + it.name + "!  I sell a good many of those.";
		}
	if(!fits(party, it))
		case trade {
		"smith" =>	return "None of you is fit for the " + it.name + " yet.  Train, then come back.";
		"camp" =>	return "The " + it.name + "?  It would wear you, not the other way about.";
		* =>	return "The " + it.name + " is more than any of you can manage yet, I'm afraid.";
		}
	if(who == "")
		case trade {
		"smith" =>	return "The " + it.name + "?  You've as good on you already, or better.  Keep your gold.";
		"relief" =>	return "Keep your money, dears.  The " + it.name + " is no better than what you have on.";
		"camp" =>	return "The " + it.name + " won't get you any further down than what you're wearing.";
		* =>	return "The " + it.name + "?  Lovely thing, but you've all got as good on you.  Don't tell anyone I said so.";
		}
	if(old == "")
		case trade {
		"smith" =>	return who + " has nothing of the kind.  Start with the " + it.name + ".";
		"relief" =>	return "The " + it.name + " is for " + who + ", who is going without.";
		"camp" =>	return who + " is walking about down here with nothing there at all.  Take the " + it.name + ".";
		* =>	return "The " + it.name + "?  Look at " + who + ", going without one!  Made for each other.";
		}
	case trade {
	"smith" =>	return who + " should carry the " + it.name + ".  It's better than the " + old + ", and I'd not say it if it wasn't so.";
	"relief" =>	return "I think the " + it.name + " would do " + who + " more good than the " + old + ".";
	"camp" =>	return who + " wants the " + it.name + ".  The " + old + " won't do, further down.";
	}
	return "The " + it.name + "?  On " + who + "!  You'd never look at that " + old + " again.";
}

speak(trade: string, what: int, party: array of ref Save->Member, it: ref Rules->Item, n: int): string
{
	inits();
	if(trade == "inn")
		return innask(party, n);
	t := 3;
	case trade {
	"smith" =>	t = 0;
	"relief" =>	t = 1;
	"camp" =>	t = 2;
	"pub" =>	t = 4;
	}
	case what {
	GREET =>	return greet(trade, party, n);
	BOUGHT =>
		return (array[] of { "Good choice.  Bring it back in one piece.",
			"Keep it where you can reach it.", "Yours.  No returns.",
			"A pleasure!  Anything else?",
			"Slowly, now.  The first one is always free of regret." })[t];
	SOLD =>
		return (array[] of { "I'll melt it down, or mend it.  Here's your gold.",
			"Someone will need it.  Thank you.", "Heavier purse, lighter pack.  Smart.",
			"Oh, I know just the person for this!", "I only buy barrels." })[t];
	POOR =>
		return (array[] of { "That's not enough gold.  Steel isn't free, and nor am I.",
			"I'm sorry, that isn't enough.  I have to buy the jars too.",
			"Come back when you're richer.  Or luckier.",
			"Ah.  A little short, are we?",
			"I don't keep a slate.  The people who owed me went downstairs." })[t];
	NONELEFT =>
		return (array[] of { "Sold the last one.  I'll have more forged when you're back.",
			"I've none left.  Try again after your next trip.", "Gone.  You were slow.",
			"The last one went this morning!  Try me after your next trip.",
			"Barrel's dry.  There'll be more when you're back." })[t];
	SELLING =>
		return (array[] of { "Let's see it, then.  Half what it's worth, and I say what it's worth.",
			"If you don't need it, somebody will.  I pay half.", "Show me.  Half price, no story needed.",
			"Selling?  I pay half, and I throw in a smile.", "I only buy barrels." })[t];
	NOTHING =>
		return (array[] of { "Point at something.", "Which one, dear?", "Pick.", "Which one takes your fancy?", "Name your poison." })[t];
	}
	return (array[] of { "Speak up, the bellows are loud.", "What do you need?", "Well?", "What will you have?", "What'll it be?" })[t];
}

# At the inn's desk, before the party has said whether it stays.
innask(party: array of ref Save->Member, n: int): string
{
	(down, hurt) := state(party);
	if(down != "")
		return "Bring " + down + " in out of the cold.  I've seen worse get up again after a night here.  It's 8 gold.";
	if(hurt)
		return "Look at the state of you.  There's hot water, and beds made up.  8 gold for all of you.";
	return oneof(array[] of {
		"There's stew on, and beds upstairs.  8 gold the night, for all of you.",
		"Staying?  8 gold, and I wake you before the bell.",
		"You've the look of people going down tomorrow.  Sleep first.  It's 8 gold." }, n);
}

inn(rested: int, n: int): string
{
	if(!rested)
		return "It's 8 gold a night, and I can't feed a promise.  Come back when you have it.";
	return oneof(array[] of {
		"You slept like stones.  That will be the 8 gold.  Did you hear it in the night, that tone under the floor?",
		"Up already?  Bread's on the table.  8 gold, and come back tonight, all of you.",
		"I kept the lamp lit for you.  I do it for everyone who goes down.  8 gold, thank you." }, n);
}
