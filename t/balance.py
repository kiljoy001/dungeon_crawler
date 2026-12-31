#!/usr/bin/env python3
"""Fights by the thousand, by the game's own formulas and tables.

    t/balance.py check             win rates to hold against the real engine's
    t/balance.py hex               how many acts Backlash takes to kill
    t/balance.py sweep             its share, against the level gap
    t/balance.py classes           each calling in every party there can be
    t/balance.py walk              a fight's length as a random walk
    t/balance.py runs              a whole descent: how often it ends in a wipe
    t/balance.py starts            the same from the gear the game gives, with
                                   richer kits, fewer fights and more healing
    t/balance.py sets              from a full set of gear, with health for each
                                   level gained by physical (--hp for the rest)
    t/balance.py blades            casters who train for a spellsword's line,
                                   beside those who do not

-n fights for each figure (1000), -s first seed, -j processes.

The numbers come from data/*.tab and the constants from appl/lib/*.b as they
stand.  The formulas are those of rules.b and battle.b; when they change
there, change them here, and hold `check` against the engine again.
What a player does, the gear at a level and the steps on a floor are guesses,
so compare figures with each other and not with a real player's.
"""
import argparse, itertools, math, os, random, re, statistics as sta
from multiprocessing import Pool

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
STATS = ("physical", "agility", "willpower", "charisma", "intelligence")
PHY, AGI, WIL, CHA, INT = range(5)
IDX = {s: i for i, s in enumerate(STATS)}


def table(name):
    rows = []
    for line in open(f"{ROOT}/data/{name}.tab"):
        line = line.strip()
        if line.startswith("#") or "=" not in line:
            continue
        k, v = line.split("=", 1)
        if k in ("schema", "col"):
            continue
        if k == "id":
            rows.append({})
        rows[-1][k] = v.strip('"')
    return rows


def constant(file, name):
    m = re.search(rf"^{name}:\s*con\s+(\d+)", open(f"{ROOT}/appl/lib/{file}.b").read(), re.M)
    if not m:
        raise SystemExit(f"{name} is not in {file}.b")
    return int(m[1])


MIGHT, MIGHTGROW, LIFE, LIFEGROW, BOSSLIFE, BOSSGROW, DOTSHARE, AMBUSH, DODGEMOST = (
    constant("battle", n) for n in
    ("MIGHT", "MIGHTGROW", "LIFE", "LIFEGROW", "BOSSLIFE", "BOSSGROW", "DOTSHARE", "AMBUSH", "DODGEMOST"))
MISSMOST = constant("battle", "MISSMOST")
HABIT, DRAW, FADE, PRESENCE = (constant("battle", n) for n in ("HABIT", "DRAW", "FADE", "PRESENCE"))
HEXMIN, HEXMAX = constant("rules", "BACKLASHMIN"), constant("rules", "BACKLASHMAX")
PACK = [int(x) for x in re.search(r"packlife := array\[\] of \{([^}]*)\}",
        open(f"{ROOT}/appl/lib/battle.b").read())[1].split(",")]
SIGMA = [int(x) for x in re.search(r"sigma := array\[\] of \{([^}]*)\}",
         open(f"{ROOT}/appl/lib/explore.b").read())[1].split(",") if x.strip()]


def needs(row):
    return [(IDX[a], int(b)) for a, b in (x.split(":") for x in row.get("requires", "").split())]


class Ability:
    def __init__(self, r):
        self.id, self.name, self.cls = r["id"], r["name"], r["class"]
        self.stat = IDX.get(r.get("stat"), -1)
        self.power, self.scale, self.cost, self.accuracy = (
            int(r.get(k) or 0) for k in ("power", "scale", "cost", "accuracy"))
        self.target, self.effect = r["target"], r.get("effect", "")
        self.owner, self.prior = r.get("owner", "").lower(), r.get("prior", "")
        self.needs = needs(r)
        self.mix = self.scale if r.get("arm") else 0    # a spellsword's strike: so much of physical too
        if r.get("arm") == "censer":
            self.effect = "smoke"


def swing(cls, stat, power, scale, accuracy):
    return Ability(dict(id="", name="", target="one", stat=STATS[stat], power=power,
                        scale=scale, cost=0, accuracy=accuracy, **{"class": cls}))


EFFECT = {r["id"]: (r["kind"], IDX.get(r.get("stat"), -1), int(r.get("delta") or 0),
                    int(r["magnitude"] or 0), int(r["turns"] or 0), int(r["chance"] or 0))
          for r in table("effects")}
ABILITY = {r["id"]: Ability(r) for r in table("abilities")}
EFFECT["smoke"] = ("smoke", -1, 0, 0, 0, 0)     # what the censer has in it, when it is laid
SMOKE = ("sear", "poison", "magic")


def smoke(rng, it):
    """What a censer found or bought has in it: each of three, or not."""
    return dict(it, smoke=[k for k in SMOKE if rng.random() < .5]) if it.get("wtype") == "censer" else it


for a in ABILITY.values():
    p = a
    while p.prior:
        p = ABILITY[p.prior]
    a.line = p.id
    a.next = next((b for b in ABILITY.values() if b.prior == a.id), None)
    a.both = a.line == "soulfire-ruin"
ITEMS = table("items")
for it in ITEMS:
    it["needs"] = needs(it)
    it["bonus"] = [int(it.get(s) or 0) for s in STATS]
ITEM = {it["id"]: it for it in ITEMS}
CALLING = {r["id"]: r for r in table("callings")}
ENEMY = {r["id"]: r for r in table("enemies")}
GROUP = {r["id"]: r["enemies"].split() for r in table("encounters")}
FLOORS = sorted((r for r in table("floors") if int(r["depth"]) > 0), key=lambda r: int(r["depth"]))
COMBOS = [([c[k].split() for k in ("first", "second", "third") if c.get(k)],
           int(c["power"]), c["target"], c.get("effect", "")) for c in table("combos")]
PATH = dict(warden=(PHY, WIL), wayfarer=(AGI, CHA), arcwright=(INT, CHA),
            cantor=(CHA, WIL), mender=(WIL, INT))
FAMILY = dict(warden="blade axe maul spear great-boomerang", wayfarer="knives rapier bow boomerang",
              arcwright="staff wand orb", cantor="handbell chime-staff",
              mender="staff scalpel beads")
SCHOOL = dict(physical=(AGI, PHY, "wayfarer"), magic=(INT, WIL, "arcwright"),
              psycho=(CHA, WIL, "cantor"))
# Whose plain attack goes over the front row: castfrom and thrown in battle.b.
FAR = "staff wand orb beads handbell chime-staff boomerang great-boomerang".split()
SLOTS = "weapon armor helm gloves boots charm ring amulet".split()


HPGROW = HPBASE = 10
SECOND = constant("battle", "SECONDWIND")   # psycho a fighter's plain blow gives back, in hundredths of the whole
RESOLVE = 1         # willpower and charisma turn part of a foe's spells and techniques

# The weapon each caster's own strikes are struck with, for one who trains for them.  A strike is of the caster's own school, to hit and to resist,
# but reaches only as far as the arm; it adds the weapon's power to its own and
# takes from the caster's first stat and from physical alike.
BLADE = dict(arcwright="blade", cantor="bell-mace", mender="censer")
THIRDS = False      # + spends evenly on physical and the caster's two stats, not half and half
CENSER = 6          # so much of a mender's whole mana, in a hundred, back for an act whose censer hits


def blades(more=100):
    """Make the spellswords' skills so much of what the game has them, in a hundred."""
    for a in ABILITY.values():
        if a.mix:
            a.power, a.scale = a.power*more//100, a.scale*more//100
            a.mix = a.scale


def clamp(v, lo, hi):
    return lo if v < lo else hi if v > hi else v


def quot(a, b):
    """Limbo divides towards nought."""
    return a // b if a >= 0 else -(-a // b)


class Unit:
    """A hero or a monster, in a fight or between two."""

    def __init__(self, calling, stats, hero):
        self.calling, self.base, self.hero = calling, list(stats), hero
        self.bonus, self.shield, self.level, self.xp, self.points, self.trained = [0]*5, 0, 1, 0, 0, 0
        self.weapon, self.boss, self.back, self.guard, self.eff = None, 0, 0, 0, {}
        self.acts, self.worn, self.hardy = 0, None, 0
        self.blade, self.arm = 0, None    # a spellsword, and what they strike with
        self.refresh()

    def perm(self, i):
        return clamp(self.base[i] + self.bonus[i], 1, 150)

    def refresh(self):
        self.s = [self.base[i] + self.bonus[i] for i in range(5)]
        self.ward = 0
        for kind, stat, delta, mag, _ in self.eff.values():
            if kind == "stat" and stat >= 0:
                self.s[stat] += delta
            elif kind == "ward":
                self.ward += mag
        self.s = [clamp(v, 1, 150) for v in self.s]
        self.ward = clamp(self.ward, 0, 90)

    def cap(self):
        n = (self.perm(PHY) * self.perm(WIL) + 5) // 10
        if self.hero:
            # So much of physical, in a hundred, for each level gained.
            n += (self.level - 1) * self.perm(PHY) * HPGROW // 100
        if "maimed" in self.eff:
            n -= self.eff["maimed"][3]
        return max(1, n)

    def capm(self):
        return max(1, (self.perm(WIL) * self.perm(INT) + 6) // 12)

    def capp(self):
        return max(1, (self.perm(WIL) * self.perm(CHA) + 4) // 8)

    def fill(self):
        self.eff, self.guard = {}, 0
        self.refresh()
        self.hp = self.full = self.cap()
        self.mp, self.pp = self.capm(), self.capp()

    def worth(self, it):
        """What a thing is worth to its wearer: a weapon by its blow, the rest by points."""
        a, b = PATH[self.calling]
        v = sum(n*(2 if i == a or self.blade and i == PHY else 1.5 if i in (b, PHY, WIL) else .5) for i, n in enumerate(it["bonus"]))
        v += 2*int(it.get("defense") or 0)
        if it["slot"] == "weapon":
            w = self.basic(it)
            v += 2*(w.power + self.base[w.stat]*w.scale/100)*(1.5 if self.calling == "wayfarer" else 1)
        return v

    def place(self, it):
        """Where a thing is worn: a spellsword's own weapon beside the caster's."""
        return "arm" if self.blade and it.get("wtype") == BLADE[self.calling] else it["slot"]

    def better(self, it):
        """By how much a thing betters what is worn, or 0 if it cannot be worn."""
        if it["slot"] not in SLOTS or any(self.base[i] < n for i, n in it["needs"]):
            return 0
        old = self.worn.get(self.place(it))
        if old:
            return self.worth(it) - self.worth(old)
        if self.place(it) == "weapon":
            bare = self.basic(None)
            return self.worth(it) - 2*(bare.power + self.base[bare.stat]*bare.scale/100)*(
                1.5 if self.calling == "wayfarer" else 1)
        return self.worth(it)

    def wear(self, it):
        old = self.worn.get(self.place(it))
        self.worn[self.place(it)] = it
        self.outfit()
        self.hp = min(self.hp, self.cap())
        return old

    def outfit(self):
        """The dearest a hero of this level can wear, leaning to their own stat;
        or, for one whose gear is kept, what they have on."""
        if self.worn is not None:
            self.weapon, self.arm = self.worn.get("weapon"), self.worn.get("arm")
            on = [it for k, it in self.worn.items() if k != "weapon" or not self.arm]
            self.bonus = [sum(it["bonus"][i] for it in on) for i in range(5)]
            self.shield = sum(int(it.get("defense") or 0) for it in self.worn.values())
            return self.learn()
        main = PATH[self.calling][0]
        self.bonus, self.shield, self.weapon = [0]*5, 0, None
        for slot in SLOTS:
            best, score = None, -1
            for it in ITEMS:
                if it["slot"] != slot or int(it.get("tier") or 0) > 1 + self.level // 12:
                    continue
                if any(self.base[i] < n for i, n in it["needs"]):
                    continue
                if slot == "weapon" and it["wtype"] not in FAMILY[self.calling].split():
                    continue
                v = int(it.get("price") or 0) + 6 * it["bonus"][main]
                if slot == "weapon" and it["wtype"].endswith("boomerang"):
                    v = 0
                if v > score:
                    best, score = it, v
            if best:
                if slot == "weapon":
                    self.weapon = best
                self.bonus = [a + b for a, b in zip(self.bonus, best["bonus"])]
                self.shield += int(best.get("defense") or 0)
        if self.blade:
            self.arm = max((it for it in ITEMS if it.get("wtype") == BLADE[self.calling]
                            and int(it.get("tier") or 0) <= 1 + self.level // 12
                            and all(self.base[i] >= n for i, n in it["needs"])), key=lambda it: int(it["price"]))
        self.learn()

    def train(self):
        a, b = PATH[self.calling]
        while self.points > 0:
            # The hardy put two points in five into what health is made of.
            first = (WIL, PHY)[self.trained % 5 // 3] if self.hardy and self.trained % 5 in (1, 3) else (
                b if self.trained % 3 == 2 else a)
            if self.blade:
                # One point in two into physical, or two in three.
                first = a if self.trained % (self.blade + 1) == self.blade else PHY
                if THIRDS:
                    first = (PHY, a, b)[self.trained % 3]
            for i in (first, a, b, PHY, WIL, AGI, CHA, INT):
                if self.base[i] < 99:
                    self.base[i] += 1
                    break
            self.points -= 1
            self.trained += 1
        self.learn()

    def learn(self):
        self.refresh()
        can = lambda a: all(self.base[i] >= n for i, n in a.needs)
        self.skills = [a for a in ABILITY.values() if a.owner == self.calling and can(a)
                       and a.id != "recall-chant" and not (a.next and can(a.next))
                       and (not a.mix or self.arm)]
        self.swing = self.basic(self.weapon)
        self.swings = [self.swing] + ([self.basic(self.arm)] if self.arm else [])

    def basic(self, w):
        a = self.blow(w)
        a.weapon = w
        return a

    def blow(self, w):
        c = self.calling
        p, q = (int(w["power"]), int(w["scale"])) if w else (0, 0)
        if w and w["wtype"] == BLADE.get(c):
            return swing("physical", PHY, p + 2, q + 10, 92)
        if w and w["wtype"] not in FAMILY[c].split():
            if c in ("arcwright", "cantor"):
                w = None
            else:
                return swing("physical", IDX[w["stat"]], p*3//4, q*3//4, 86)
        if c == "arcwright":
            return swing("magic", INT, 5 + p//2, q + 10, 92) if w else swing("magic", INT, 5, 55, 92)
        if c == "cantor":
            return swing("psycho", CHA, 4 + p//2, q + 10, 92) if w else swing("psycho", CHA, 4, 45, 92)
        if c == "warden":
            return swing("physical", PHY, p + 4, q + 25, 90) if w else swing("physical", PHY, 6, 70, 90)
        if c == "wayfarer":
            return swing("physical", AGI, p + 1, q + 5, 94) if w else swing("physical", AGI, 4, 50, 94)
        return swing("physical", IDX[w["stat"]], p + 2, q + 10, 92) if w else swing("physical", PHY, 1, 40, 90)

    def gain(self, xp):
        self.xp += xp
        up = 0
        while self.level < 100 and self.xp >= 20 * self.level**2:
            self.xp -= 20 * self.level**2
            self.level += 1
            self.points += 2
            up = 1
        if up:
            hp, mp, pp = self.cap(), self.capm(), self.capp()
            self.train()
            self.outfit()
            if self.hp > 0:
                self.hp = min(self.cap(), self.hp + max(0, self.cap() - hp))
            self.mp = min(self.capm(), self.mp + max(0, self.capm() - mp))
            self.pp = min(self.capp(), self.pp + max(0, self.capp() - pp))


BUILT = {}


def hero(calling, level, hardy=0):
    """A calling's name, and + or ++ for one trained as a spellsword."""
    key = calling, level, hardy
    if key not in BUILT:
        name = calling.rstrip("+")
        u = Unit(name, [int(CALLING[name][s]) for s in STATS], 1)
        u.blade = len(calling) - len(name)
        u.level, u.points, u.hardy = level, 2 * (level - 1), hardy
        u.train()
        u.outfit()
        BUILT[key] = u
    old = BUILT[key]
    u = Unit.__new__(Unit)
    u.__dict__.update(old.__dict__)
    u.base, u.bonus, u.eff = list(old.base), list(old.bonus), {}
    u.fill()
    return u


def monster(rng, name, level, count):
    e = ENEMY[name]
    n = level - 1
    up = MIGHT + n * MIGHTGROW // 100
    u = Unit(name, [int(e[s]) + up for s in STATS], 0)
    u.level, u.boss = level, int(e["boss"])
    life = BOSSLIFE + n*BOSSGROW if u.boss else (LIFE + n*LIFEGROW) * PACK[clamp(count, 1, 4)] // 100
    lo, hi = (int(x) for x in re.findall(r"\d+", e["health"]))
    u.hp = u.full = max(1, rng.randint(lo * life // 100, hi * life // 100))
    u.mp, u.pp = u.capm(), u.capp()
    u.back = int(e.get("rank") == "back")
    u.moves = [ABILITY[a] for a in e["abilities"].split()]
    u.ai, u.aim = e["ai"], e["target"]
    u.quick = MIGHT
    return u


# ---- one fight ------------------------------------------------------

def speed(u):
    a, c = u.s[AGI], u.s[CHA]
    if not u.hero:
        a, c = max(1, a - u.quick), max(1, c - u.quick)
    return 5*a + c


def critchance(u, cls):
    a, b, own = SCHOOL[cls]
    return min(50, 3 + (u.s[a]*35 + u.s[b]*15)//100 + (8 if own == u.calling else 0))


def defence(t, cls):
    d = (t.s[PHY]//4 if cls == "physical" else t.s[WIL]//4 if cls == "magic"
         else (t.s[WIL] + t.s[CHA])//8)
    return d + t.s[PHY]//3 if t.guard else d


def hides(a):
    return bool(a.effect) and EFFECT[a.effect][0] == "hide"


def raw(u, t, a):
    d = a.power + u.s[a.stat]*a.scale//100 - defence(t, a.cls)
    if a.mix:
        d += int(u.arm["power"]) + u.s[PHY]*a.mix//100
    if a.cls == "physical" and d > 1:
        d -= min(t.shield, d//2)
    return max(1, d)


def hitchance(u, t, a):
    n = aimed(u, t, a)
    off = sum(e[3] for e in u.eff.values() if e[0] == "miss")
    if a.effect != "sear" and "sear" not in t.eff:
        off += sum(e[3] for e in t.eff.values() if e[0] == "hide")
    return max(100 - MISSMOST, n - off) if off else n


def aimed(u, t, a):
    if t.hero and not u.hero and a.cls == "physical":
        edge = t.s[AGI] - max(1, u.s[AGI] - u.quick)
        return clamp((a.accuracy or 90) - (edge if edge >= 0 else -(-edge//2)), 100 - DODGEMOST, 98)
    i, j = {"physical": (AGI, AGI), "magic": (INT, WIL), "psycho": (CHA, WIL)}[a.cls]
    return clamp((a.accuracy or 90) + u.s[i]//2 - t.s[j]//2, 20, 98)


def hexshare(base, caster, target):
    return clamp(base * (100 + target.level - caster.level), HEXMIN, HEXMAX)


class Fight:
    def __init__(self, rng, party, foes, policy, bag=None, base=None, careful=False):
        self.rng, self.party, self.foes, self.policy = rng, party, foes, policy
        self.bag = bag if bag is not None else {}
        self.base = EFFECT["backlash"][3] if base is None else base
        self.careful, self.chain, self.round = careful, [], 0
        back = sum(f.back for f in foes)
        if not 0 < back < len(foes):
            for k, f in enumerate(foes):
                f.back = int(len(foes) >= 3 and k >= (len(foes) + 1)//2)
        for u in party + foes:
            u.acts, u.guard, u.threat = 0, 0, 0
            u.full = u.full if not u.hero else u.cap()
            u.threat = u.full//PRESENCE if u.hero else 0

    def d100(self):
        return int(self.rng.random() * 100)

    def alive(self, side):
        return [u for u in side if u.hp > 0]

    def reach(self, u, a):
        up = self.alive(self.foes if u.hero else self.party)
        if not u.hero or a.cls != "physical" and not a.mix or (u.weapon and u.weapon["wtype"] == "bow"):
            return up
        held = getattr(a, "weapon", None) or u.weapon
        if held and held["wtype"] in FAR:
            return up
        front = [f for f in up if not f.back]
        return front or up

    def run(self, limit=400):
        """1 for a win, 0 for a wipe."""
        while self.round < limit:
            order = sorted(self.alive(self.party) + self.alive(self.foes),
                           key=lambda u: (-speed(u), not u.hero))
            if self.round == 0:
                h = next(u for u in order if u.hero)
                if speed(order[0])*100 <= speed(h)*AMBUSH:
                    order.remove(h)
                    order.insert(0, h)
            self.round += 1
            for u in self.party:
                u.threat = u.threat*FADE//100
            for u in order:
                if u.hp <= 0:
                    continue
                self.turn(u)
                if not self.alive(self.party):
                    return 0
                if not self.alive(self.foes):
                    return 1
        return 0

    def fall(self, u):
        if u.hp <= 0:
            u.hp = 0
            u.eff = {}
            u.refresh()

    def turn(self, u):
        u.guard = 0
        hurt = 0
        for kind, _, _, mag, _ in u.eff.values():
            if kind == "dot":
                n = u.full*DOTSHARE//100
                hurt += max(mag, n//2 if u.boss else n)
        if hurt:
            u.hp -= hurt
            self.fall(u)
            if u.hp <= 0:
                return
        if not any(e[0] == "skip" for e in u.eff.values()):
            u.acts += 1
            if u.hero:
                self.play(u)
            else:
                self.chain = []
                self.prowl(u)
                self.pay(u)
        self.expire(u)

    def expire(self, u):
        if u.eff:
            for k in list(u.eff):
                e = u.eff[k]
                if e[4] <= 1:
                    del u.eff[k]
                else:
                    u.eff[k] = e[:4] + (e[4] - 1,)
            u.refresh()

    def pay(self, u):
        if u.hp > 0 and "backlash" in u.eff:
            u.hp -= max(1, u.full*u.eff["backlash"][3]//10000)
            self.fall(u)

    def lay(self, u, t, a, eid=None):
        eid = eid or a.effect
        if not eid:
            return
        if eid == "smoke":
            has = [k for k in (u.arm or u.weapon).get("smoke", SMOKE) if k != "magic"]
            if not has:
                return
            eid = self.rng.choice(has)
        kind, stat, delta, mag, turns, chance = EFFECT[eid]
        if kind in ("drain", "give", "cure"):
            return
        v = u.s[a.stat] if a.stat >= 0 else 0
        ch = 100 if u.hero == t.hero else clamp(chance + v//2 - t.s[WIL]//2, 5, 95)
        if self.d100() >= ch:
            return
        if kind == "backfire":
            mag = hexshare(self.base, u, t)
        if kind == "ward" and u is t:
            turns += 1      # not counting the turn it is cast in
        t.eff[eid] = (kind, stat, delta, mag, turns)
        t.refresh()

    def strike(self, u, t, a, share=1000):
        if t.hp <= 0 and not (u.hero == t.hero and a.power > 0):
            return
        if u.hero == t.hero:
            if a.effect and EFFECT[a.effect][0] == "give":
                if t.hp <= 0 and u.hp >= 2:
                    n = min(max(1, u.hp*EFFECT[a.effect][3]//100), u.hp - 1, max(1, t.cap()//2))
                    u.hp -= n
                    t.hp = n
                return
            if a.power > 0:
                n = max(1, a.power + u.s[a.stat]*a.scale//100)
                if u.hero:
                    n = healamount(u, t, a)
                    side = u.s[WIL] if a.stat == CHA else u.s[CHA]
                    crit = min(50, 3 + (side*15 + u.s[a.stat]*35)//100 + (8 if u.calling == "mender" else 0))
                    if self.d100() < crit:
                        n = n*3//2
                was = t.hp
                t.hp = min(t.cap(), t.hp + n)
                if u.hero:
                    u.threat += (t.hp - was)//2
            self.lay(u, t, a)
            return
        if self.d100() >= hitchance(u, t, a):
            return
        d = max(1, raw(u, t, a) * (90 + int(self.rng.random()*21))//100)
        if self.d100() < critchance(u, a.cls):
            d = d*(175 if SCHOOL[a.cls][2] == u.calling else 150)//100
        if t.ward:
            d = max(1, d*(100 - t.ward)//100)
        if share != 1000:
            d = max(1, d*share//1000)
        if t.hero and a.id and a.cost and RESOLVE:
            d = max(1, d*(100 - min(40, (t.s[WIL] + t.s[CHA])//5))//100)
        t.hp -= d
        if u.hero:
            u.threat += d
        if a.effect == "sear":
            t.eff = {k: e for k, e in t.eff.items() if e[0] != "hide"}
        if a.effect and EFFECT[a.effect][0] == "drain":
            u.hp = min(max(u.hp, u.cap()), u.hp + d)
        if t.hp <= 0:
            self.fall(t)
            return
        self.lay(u, t, a)
        self.proc(u, t, a)

    def proc(self, u, t, a):
        eid, ch = "", 0
        held = getattr(a, "weapon", None)
        if a.id == "" and held:
            w = held["wtype"]
            if w == "bell-mace":
                eid, ch = "fear", 100
            elif w == "censer" and BLADE:
                eid, ch = "smoke", 25
            elif w == "orb" or w == "staff" and held["stat"] == "intelligence":
                eid, ch = "sear", 25
            elif w in ("blade", "rapier", "scalpel", "knives"):
                eid, ch = "bleed", 25
            elif w == "maul":
                eid, ch = "dazed", 15
            elif w == "axe":
                eid, ch = "maimed", 20
        elif a.id and getattr(a, "line", "") in ("ember-lance", "cinder-burst", "soulfire-ruin"):
            eid, ch = "sear", 30
        if eid and eid not in t.eff and self.d100() < ch:
            self.lay(u, t, a, eid)
            if eid == "maimed":
                t.hp = min(t.hp, t.cap())

    # -- monsters: aichoose and chooseability of battle.b --
    def pick(self, u):
        up = self.alive(self.party)
        big = max(up, key=lambda t: t.s[PHY])
        if big.guard and self.d100() < DRAW:
            return big
        total = sum(t.threat*t.s[PHY]**2 for t in up)
        if total > 0 and self.d100() >= HABIT:
            r = int(self.rng.random()*total)
            for t in up:
                r -= t.threat*t.s[PHY]**2
                if r < 0:
                    return t
        if u.aim == "random":
            return self.rng.choice(up)
        return (max if u.aim == "strongest" else min)(up, key=lambda t: t.hp)

    def choice(self, u, t):
        can = [a for a in u.moves if not (a.cls == "magic" and u.mp < a.cost or
               a.cls != "magic" and u.pp < a.cost) and
               not (hides(a) and ("sear" in u.eff or any(hides(m) and m.effect in u.eff for m in u.moves)))]
        if not can:
            return None
        if u.hp*2 < u.cap() and self.d100() < 60:
            for a in reversed(can):
                if a.target in ("ally", "self") and a.effect and a.effect not in u.eff:
                    return a
        own = ("ally", "self", "all-allies")
        if self.d100() < 70:
            new = [a for a in can if a.effect and a.target not in own and a.effect not in t.eff]
            if new:
                return self.rng.choice(new)
        return self.rng.choice([a for a in can if a.target not in own] or can)

    def prowl(self, u):
        mark = self.pick(u)
        r, a = self.d100(), self.choice(u, mark)
        kind = "attack"
        lair = next((m for m in u.moves if hides(m)), None) if u.ai == "lurker" else None
        if lair and r < 50 and lair.effect not in u.eff and "sear" not in u.eff and u.pp >= lair.cost:
            return self.use(u, lair, u)
        cast = a and a.cls != "physical"
        if u.ai == "lurker" and r >= 40 and cast:
            kind = "cast"
        if u.ai == "caster":
            kind = "cast" if r < 60 and cast else "guard" if r >= 90 else kind
        elif u.ai == "skirmisher":
            kind = "cast" if 50 <= r < 80 and cast else "guard" if r >= 80 else kind
        elif u.ai == "guardian":
            if u.hp*2 < u.cap() and r < 30:
                kind = "guard"
            elif r >= 70 and cast:
                kind = "cast"
        elif u.ai != "lurker" and r >= 80 and cast:
            kind = "cast"
        if kind == "guard":
            return self.guard(u)
        if kind == "attack":
            self.use(u, a if a and a.cls == "physical" else swing("physical", PHY, 1, 40, 90), mark)
        else:
            t = u
            if a.target == "ally":
                t = min(self.alive(self.foes), key=lambda f: f.hp)
            elif a.target not in ("self", "all-allies", "all-enemies"):
                t = mark
            self.use(u, a, t)

    def guard(self, u):
        u.guard = 1
        u.mp = min(u.capm(), u.mp + max(1, u.capm()//10))
        u.pp = min(u.capp(), u.pp + max(1, u.capp()//10))

    def use(self, u, a, t):
        mine, other = (self.party, self.foes) if u.hero else (self.foes, self.party)
        if a.cls == "magic":
            u.mp = max(0, u.mp - a.cost)
        if a.id and (a.cls != "magic" or getattr(a, "both", 0)):
            u.pp = max(0, u.pp - a.cost)
        if a.target == "all-enemies":
            who = self.reach(u, a)
        elif a.target == "all-allies":
            who = self.alive(mine)
        elif a.target == "row":
            who = [f for f in self.alive(other) if f.back == t.back]
        else:
            who = [t]
        was = sum(v.hp for v in who)
        for v in who:
            self.strike(u, v, a)
        if CENSER and u.hero and (a.mix or getattr(a, "weapon", None) is u.arm) and u.arm and (
                u.arm["wtype"] == "censer" and "magic" in u.arm.get("smoke", SMOKE)) and sum(v.hp for v in who) < was:
            u.mp = min(u.capm(), u.mp + max(1, u.capm()*CENSER//100))
        if not a.id and u.hero and u.calling in ("warden", "wayfarer") and sum(v.hp for v in who) < was:
            u.pp = min(u.capp(), u.pp + max(1, u.capp()*SECOND//100))
        if not a.id and u.calling == "wayfarer" and u.hero:
            if t.hp <= 0:
                t = next(iter(self.reach(u, a)), None)
            if t:
                self.strike(u, t, a, 550)
        if a.cost and (a.cls == "psycho" or getattr(a, "both", 0)) and u.pp <= 0:
            k = EFFECT["knockout"]
            u.eff["knockout"] = k[:5]

    # -- heroes --
    def meet(self, u, a, t):
        """The joint blow a skill sets off with others' since a foe last acted."""
        if not a.id:
            return
        for parts, power, target, effect in COMBOS:
            for i, p in enumerate(parts):
                if a.line in p:
                    n = self.rest(parts, {i}, {u})
                    if n is not None:
                        j = Ability(dict(id="", name="", target=target, effect=effect, stat=STATS[a.stat],
                                         power=max(1, (n + a.power)*power//100), scale=max(50, a.scale),
                                         cost=0, accuracy=100, **{"class": a.cls}))
                        who = self.alive(self.party if target == "all-allies" else self.foes)
                        if target == "one" and who:
                            who = [t if t in who else who[0]]
                        if who:
                            self.chain = []
                            for v in who:
                                self.strike(u, v, j)
                        return
        self.chain.insert(0, (u, a))

    def rest(self, parts, had, who):
        if len(had) == len(parts):
            return 0
        for i, p in enumerate(parts):
            if i in had:
                continue
            for u, a in self.chain:
                if u not in who and a.line in p:
                    n = self.rest(parts, had | {i}, who | {u})
                    if n is not None:
                        return n + a.power
        return None

    def usable(self, u, a):
        if a.cls == "magic" and u.mp < a.cost or a.both and u.pp <= a.cost:
            return False
        # Nobody faints of a strike of the body.
        return a.cls == "magic" or u.pp > a.cost - (a.cls == "physical")

    def play(self, u):
        a, t = self.decide(u)
        if a is None:
            return
        self.use(u, a, t)
        self.meet(u, a, t)

    def decide(self, u):
        foes = self.reach(u, u.swing)
        weak = min(foes, key=lambda f: f.hp)
        if self.policy == "guard":
            hexes = [a for a in u.skills if a.effect == "backlash" and self.usable(u, a)]
            if u.calling == "cantor" and hexes:
                return hexes[0], weak
            self.guard(u)
            return None, None
        if self.policy == "shield":
            up = self.alive(self.party)
            if u is max(up, key=lambda t: t.s[PHY]) and any(p.hp*5 < p.full*2 for p in up if p is not u):
                self.guard(u)
                return None, None
        if self.policy == "plain":
            return u.swing, weak
        skills = [a for a in u.skills if self.usable(u, a)]
        up = self.alive(self.party)
        if self.careful:
            down = [p for p in self.party if p.hp <= 0]
            if down:
                for a in skills:
                    if a.target == "ally-down" and (a.power or u.hp > u.full*0.6):
                        return a, down[0]
                if self.raiseby(down[0]):
                    return None, None
            low = [p for p in up if p.hp*2 < p.full]
            if len(low) > 1:
                all_ = [a for a in skills if a.target == "all-allies" and a.power]
                if all_:
                    return max(all_, key=lambda a: healamount(u, low[0], a)), low[0]
        if self.careful:
            # A ward over everyone while the fight has some way to go.
            bare = [p for p in up if not p.ward]
            if len(bare)*2 > len(up) and sum(f.hp for f in self.alive(self.foes)) > 2*sum(raw(p, weak, p.swing) for p in up):
                for a in skills:
                    if a.target == "all-allies" and a.effect == "warded":
                        return a, u
        low = [p for p in up if p.hp*2 < p.full]
        if low and (u.calling == "mender" or self.careful and any(p.hp*3 < p.full for p in low)):
            t = min(low, key=lambda p: p.hp*100//p.full)
            for a in skills:
                if a.target == "ally" and a.power:
                    return a, t
        if self.policy == "dim":
            # Enervation over them, while the fight has some way to go.
            up_ = self.alive(self.foes)
            bare = [f for f in up_ if "enervate" not in f.eff]
            if len(bare)*2 >= len(up_) and bare and sum(f.hp for f in up_) >= 3*sum(raw(p, weak, p.swing) for p in up):
                for a in skills:
                    if a.effect == "enervate":
                        return a, bare[0]
        if self.policy in ("hex", "wise"):
            for a in skills:
                if a.effect == "backlash":
                    bare = [f for f in self.alive(self.foes) if "backlash" not in f.eff]
                    if self.policy == "wise":
                        # Only while the fight has some way to go.
                        might = sum(raw(p, weak, p.swing) for p in up)
                        left = sum(f.hp for f in self.alive(self.foes))
                        if left < 3*might:
                            bare = []
                        else:
                            bare.sort(key=lambda f: -sum(g.back == f.back for g in bare))
                    if bare:
                        return a, bare[0]
        best, score, aim = u.swing, raw(u, weak, u.swing), weak
        for a in u.swings[1:]:
            t = min(self.reach(u, a), key=lambda f: f.hp)
            if raw(u, t, a) > score:
                best, score, aim = a, raw(u, t, a), t
        if u.calling == "wayfarer":
            score = score*155//100
        n = len(self.alive(self.foes))
        for a in skills:
            if a.target not in ("one", "all-enemies", "row") or a.power <= 0:
                continue
            t = min(self.reach(u, a), key=lambda f: f.hp)
            v = raw(u, t, a)*(n if a.target == "all-enemies" else 1 if a.target == "one"
                              else sum(f.back == t.back for f in self.alive(self.foes)))
            if v > score:
                best, score, aim = a, v, t
        return best, aim

    def raiseby(self, t):
        for name in ("waking-salt", "dawn-cordial"):
            if self.bag.get(name):
                self.bag[name] -= 1
                t.hp = max(1, t.cap()*raising(name)//100)
                return True
        return False


def raising(name):
    use = ITEM[name]["use"]
    return 25 if use == "revive" else int(use.split(":")[1])


def healamount(u, t, a):
    side = u.s[WIL] if a.stat == CHA else u.s[CHA]
    n = a.power + u.s[a.stat]*a.scale//100 + side*15//100
    share = n//3 if a.target == "all-allies" else n*2//3
    return max(1, n, t.cap()*share//100)


# ---- figures --------------------------------------------------------

NORMAL = [e for e, r in ENEMY.items() if r["boss"] == "0"]
BOSS = [e for e, r in ENEMY.items() if r["boss"] == "1"]
USUAL = ("warden", "wayfarer", "cantor", "mender")


def meeting(rng, kind, level, k):
    """mixed: any monsters, one to four; floor: of one kind, as floors breed them."""
    if kind == "boss":
        return [monster(rng, rng.choice(BOSS), level, 1)]
    n = 1 + k % 4
    if kind == "mixed":
        return [monster(rng, rng.choice(NORMAL), level, n) for _ in range(n)]
    f = rng.choice(FLOORS)
    names, w = zip(*((x.split(":")[0], int(x.split(":")[1])) for x in f["encounters"].split()))
    return [monster(rng, name, level, n) for name in rng.choices(names, w)*n]


def batch(job):
    """(party, hero level, foe level, kind, policy, base, careful, n, seed) -> wins, acts to kill, rounds"""
    party, level, foe, kind, policy, base, careful, n, seed = job
    wins, acts, rounds = 0, [], []
    for k in range(n):
        rng = random.Random(seed*1000003 + k)
        foes = meeting(rng, kind, foe, k)
        f = Fight(rng, [hero(c, level) for c in party], foes, policy, None, base, careful)
        wins += f.run()
        acts += [u.acts for u in foes if u.hp <= 0]
        rounds.append(f.round)
    return wins, acts, rounds


def spread(l):
    l = sorted(l)
    at = lambda p: l[min(len(l) - 1, int(len(l)*p))] if l else 0
    return f"{at(.05):3} {at(.25):3} {at(.5):3} {at(.75):3} {at(.95):3}"


def show(pool, labels, jobs):
    for label, (w, acts, rounds) in zip(labels, pool.imap(batch, jobs)):
        print(f"{label}  win {100*w/len(rounds):5.1f}%  acts a foe {sta.mean(acts) if acts else 0:5.1f}"
              f"  [{spread(acts)}]  rounds {sta.mean(rounds):4.1f}", flush=True)


HEAD = "in brackets: the 5th, 25th, 50th, 75th and 95th in a hundred"


def check(o, pool):
    print("A party of", *USUAL, "against", "monsters of its level;", HEAD)
    labels, jobs = [], []
    for kind in ("mixed", "boss"):
        for level in (1, 10, 20, 35):
            for policy in ("plain", "damage", "hex", "dim", "shield"):
                labels.append(f"{kind:5} level {level:2} {policy:6}")
                jobs.append((USUAL, level, level, kind, policy, None, False, o.n, o.s))
    show(pool, labels, jobs)


def hexes(o, pool):
    base = EFFECT["backlash"][3]
    print(f"Backlash at {base}%, kept between {HEXMIN/100:g}% and {HEXMAX/100:g}%;", HEAD)
    print("\nBy the hex alone: a cantor who will not fall sings it, no one strikes")
    for kind in ("normal", "boss"):
        for level in (10, 20, 35, 50):
            acts = []
            for k in range(o.n):
                rng = random.Random(o.s*1000003 + k)
                m = monster(rng, rng.choice(BOSS if kind == "boss" else NORMAL), level, 1)
                c = hero("cantor", max(level, 1))
                f = Fight(rng, [c], [m], "guard")
                while m.hp > 0 and m.acts < 200:
                    c.hp, c.pp, c.eff = 10**6, 10**4, {}
                    c.refresh()
                    m.moves = [a for a in m.moves if a.id != "mend"]
                    for u in (c, m):
                        if u.hp > 0:
                            f.turn(u)
                acts.append(m.acts)
            print(f"{kind:6} level {level:2}  mean {sta.mean(acts):5.1f}  [{spread(acts)}]", flush=True)
    print("\nIn a whole party's fight")
    labels, jobs = [], []
    for kind in ("floor", "boss"):
        for level in (10, 20, 35):
            for policy in ("damage", "hex", "wise"):
                labels.append(f"{kind:5} level {level:2} {policy:6}")
                jobs.append((USUAL, level, level, kind, policy, None, True, o.n, o.s))
    show(pool, labels, jobs)


def sweep(o, pool):
    level = o.level or 20
    print(f"Win rate in a hundred, a party of level {level} whose cantor sings Backlash when it is worth it")
    print(f"(share kept between {HEXMIN/100:g}% and {HEXMAX/100:g}%, as the game keeps it)")
    gaps = (-5, 0, 5, 10, 15, 20)
    for kind in ("floor", "boss"):
        print(f"\n{kind}: base" + "".join(f"  foe {g:+3}" for g in gaps))
        bases = (0, 5, 10, 15, 20, 25, 35)
        jobs = [(USUAL, level, max(1, level + g), kind, "wise" if b else "damage", b, True, o.n, o.s) for b in bases for g in gaps]
        got = [100*w/len(r) for w, _, r in pool.imap(batch, jobs)]
        for i, b in enumerate(bases):
            print(f"{'no hex' if not b else str(b) + '%':>10} " + "".join(f"  {x:7.1f}" for x in got[i*len(gaps):(i+1)*len(gaps)]))


def classes(o, pool):
    names = list(CALLING)
    trios = list(itertools.combinations_with_replacement(names, 3))
    print(f"Mean win rate of a calling as fourth beside each of the {len(trios)} trios there can be")
    print("(the same trios and the same dice for all five; +- is two standard errors)")
    for kind in ("floor", "boss"):
        levels = (1, 5, 10, 20, 35, 50)
        print(f"\n{kind:10}" + "".join(f"  level {l:2}    " for l in levels))
        jobs = [(tuple(sorted(t + (c,), key=names.index)), l, l, kind, "wise", None, True, max(20, o.n//5), o.s)
                for c in names for l in levels for t in trios]
        got = [w/len(r) for w, _, r in pool.imap(batch, jobs, chunksize=4)]
        se = 200*0.5/math.sqrt(len(trios)*max(20, o.n//5))
        rows = []
        for i, c in enumerate(names):
            row = [100*sta.mean(got[(i*len(levels)+j)*len(trios):][:len(trios)]) for j in range(len(levels))]
            rows.append((sta.mean(row), c, row))
        for m, c, row in sorted(rows, reverse=True):
            print(f"{c:10}" + "".join(f"  {x:5.1f} +-{se:3.1f}" for x in row) + f"   mean {m:5.1f}")


def blow(u, t, a, share=1.0):
    """Mean and variance of one blow."""
    p, c = hitchance(u, t, a)/100, critchance(u, a.cls)/100
    m = 1.75 if SCHOOL[a.cls][2] == u.calling else 1.5
    r = raw(u, t, a)*share
    v2 = sum(((90 + i)/100)**2 for i in range(21))/21
    mean = p*r*(1 + c*(m - 1))
    return mean, p*r*r*v2*(1 + c*(m*m - 1)) - mean*mean


def walk(o, pool):
    print("Rounds to bring down one lone monster by plain blows: its health as a walk down")
    print("with the blows' mean and variance (health/drift, and the spread of the first time")
    print("it meets nought), beside as many fights with heroes who do not fall")
    for kind, names in (("floor", ("grout-rat", "cistern-eel", "vault-sentinel")), ("boss", BOSS)):
        for level in (10, 20, 35):
            for name in names:
                mu = var = 0
                m = monster(random.Random(1), name, level, 1)
                party = [hero(c, level) for c in USUAL]
                for u in party:
                    for share in (1.0, .55) if u.calling == "wayfarer" else (1.0,):
                        a, b = blow(u, m, u.swing, share)
                        mu, var = mu + a, var + b
                got, life = [], []
                for k in range(o.n):
                    rng = random.Random(o.s*1000003 + k)
                    m = monster(rng, name, level, 1)
                    m.moves = []
                    m.ai = "still"
                    life.append(m.full)
                    f = Fight(rng, [hero(c, level) for c in USUAL], [m], "plain")
                    while m.hp > 0:
                        f.round += 1
                        for u in f.party:
                            u.hp = u.full
                            if m.hp > 0:
                                f.turn(u)
                    got.append(f.round)
                h = sta.mean(life)
                # Overshoot: the last round is a whole one, half of it wasted on average.
                print(f"{name:14} level {level:2}  health {h:6.0f}  drift {mu:5.1f} a round  "
                      f"walk {h/mu + .5:5.1f} +- {math.sqrt(h*var/mu**3):3.1f}   fights {sta.mean(got):5.1f} +- {sta.pstdev(got):3.1f}")


def chance(rate, calm, steps):
    if steps < calm:
        return 0
    return (min(100, 4*rate)*SIGMA[min(len(SIGMA) - 1, (steps - calm)*rate*2//25)] + 500)//1000


RARITY = [(r["id"], int(r["weight"]), int(r["affixes"]), int(r["mult"])) for r in table("rarities")]
AFFIX = {k: [(a["stat"], int(a["delta"]), int(a["scale"])) for a in table("affixes") if a["kind"] == k]
         for k in ("prefix", "suffix")}
GEARSLOTS = ["weapon"]*3 + "armor helm gloves boots charm ring amulet".split()
ARMS = dict(warden="iron-sword", wayfarer="twin-fangs", arcwright="ember-staff",
            cantor="knell-bell", mender="healer-staff")
COATS = dict(warden="scale-coat", wayfarer="leather-jerkin", arcwright="quilted-robe",
             cantor="quilted-robe", mender="quilted-robe")


def roll(rng, level, forced=""):
    """gen of loot.b: a thing found, of a base the depth allows, with its affixes."""
    r = next((r for r in RARITY if r[0] == forced), None) or rng.choices(RARITY, [r[1] for r in RARITY])[0]
    slot = rng.choice(GEARSLOTS)
    base = rng.choice([i for i in ITEMS if i["slot"] == slot and 0 < int(i.get("tier") or 0) <= level])
    it = dict(base, found=1, bonus=list(base["bonus"]), power=int(base.get("power") or 0)*r[3]//100,
              defense=int(base.get("defense") or 0)*r[3]//100)
    had = set()
    for i in range(r[2]):
        a = rng.choice([a for a in AFFIX["suffix" if i else "prefix"] if a[0] != "power" or slot == "weapon"])
        if a in had:
            continue
        had.add(a)
        v = a[1] + (level - 1)*a[2]//2
        if a[0] in IDX:
            it["bonus"][IDX[a[0]]] += v
        else:
            it[a[0]] += v
    it["price"] = int(base["price"])*r[3]//100 + level*2 + len(had)*3
    return smoke(rng, it)


def descend(job):
    party, start, steps, plan, rule, n, seed = job[:7]
    way = job[7] if len(job) > 7 else {}
    global HPGROW
    HPGROW = way.get("hp", HPBASE)
    # gear: best, the dearest their level can wear, kept up for nothing (runs);
    # kit, what the game gives; set, a town shop's weapon and armor of every
    # sort besides; town, everything it has.
    kept = way.get("gear", "best") != "best"
    fewer, rests, cheap = way.get("fights", 1), way.get("rests", 0), way.get("cures", 1)
    price = lambda name: max(1, int(int(ITEM[name]["price"])*cheap))
    out = []
    for k in range(n):
        rng = random.Random(seed*1000003 + k)
        heroes = [hero(c, start, way.get("hardy", 0)) for c in party]
        bag, gold, trips, downs = {"salve": 4, "waking-salt": int(any(c.startswith("mender") for c in party))}, way.get("gold", 0), 0, 0
        for h in heroes if kept else ():
            h.worn = {}
            kit = CALLING[h.calling]["kit"].split() + [way[k][h.calling] for k in ("arms", "coats") if k in way]
            for it in (ITEM[k] for k in kit):
                if it["slot"] and (h.place(it) not in h.worn or h.better(it) > 0):
                    h.worn[h.place(it)] = it
            if way["gear"] in ("town", "set"):
                for it in ITEMS:
                    if it.get("tier") == "1" and it["slot"] in (SLOTS if way["gear"] == "town" else SLOTS[:5]) and h.better(it) > 0:
                        h.worn[h.place(it)] = it
            h.outfit()
            h.fill()

        def find(it):
            """To whom it betters most; what it replaces, or it, is sold."""
            nonlocal gold
            while it:
                h = max(heroes, key=lambda h: h.better(it))
                if h.better(it) <= 0:
                    # Left with a trader, for half its price, at the next chance.
                    gold += max(1, int(it["price"])//2)
                    return
                it = h.wear(it)

        def shop(tier):
            """The best bargain of the shelves, as long as there is gold past the inn's."""
            nonlocal gold
            shelf = {it["id"]: rng.randint(1, 3) for it in ITEMS
                     if it["slot"] and int(it.get("tier") or 0) == tier and int(it["price"]) > 0}
            while True:
                deals = [(h.better(ITEM[i])/int(ITEM[i]["price"]), i) for i, k in shelf.items() if k > 0
                         and int(ITEM[i]["price"]) + 8 <= gold for h in heroes]
                v, i = max(deals, default=(0, ""))
                if v <= 0:
                    return
                shelf[i] -= 1
                gold -= int(ITEM[i]["price"])
                find(smoke(rng, ITEM[i]))

        def town(first=False):
            nonlocal gold
            if gold >= 8 and not first:
                gold -= 8
                for h in heroes:
                    h.fill()
            for name, want in (("waking-salt", 0 if plan == "no salts" else 2), ("salve", 6)):
                while not first and bag.get(name, 0) < want and gold >= price(name) + 8:
                    gold -= price(name)
                    bag[name] = bag.get(name, 0) + 1
            if kept:
                shop(1)
                if first:
                    for h in heroes:
                        h.fill()

        def sight(what, depth):
            """A shrine, a fountain or a chest, as game.b has them."""
            nonlocal gold
            up = [h for h in heroes if h.hp > 0]
            if what == "chest":
                return find(roll(rng, depth))
            k = rng.randrange(3 if what == "shrine" else 5)
            for h in up:
                cap, m, p = h.cap(), h.capm(), h.capp()
                if what == "shrine":
                    if k == 0:
                        h.hp = min(cap, h.hp + cap*35//100 + 4)
                        h.mp, h.pp = min(m, h.mp + m//2 + 3), min(p, h.pp + p//2 + 3)
                    else:
                        if k == 2:
                            h.hp = max(1, h.hp - max(2, cap*15//100))
                        h.gain(25 + depth*12 if k == 1 else 35 + depth*15)
                elif k == 0:
                    h.hp = cap
                elif k == 1:
                    h.mp, h.pp = m, p
                elif k == 3:
                    h.hp = max(1, h.hp - max(3, cap*20//100))
                elif k == 4:
                    h.mp, h.pp = h.mp*60//100, h.pp*60//100
            if what == "shrine" and k:
                gold += 18 + depth*8 if k == 1 else 45 + depth*15
            elif what == "fountain" and k == 2:
                gold += 32 + depth*12

        def mend():
            for h in heroes:
                if h.hp <= 0:
                    for u in heroes:
                        a = next((a for a in u.skills if u.hp > 0 and a.target == "ally-down" and
                                  (u.mp if a.cls == "magic" else u.pp - 1) >= a.cost), None)
                        if a and (a.power or u.hp > u.cap()*0.6):
                            if a.power:
                                h.hp = min(h.cap(), healamount(u, h, a))
                                u.mp -= a.cost
                            else:
                                g = min(max(1, u.hp*EFFECT[a.effect][3]//100), u.hp - 1, max(1, h.cap()//2))
                                u.hp -= g
                                u.pp -= a.cost
                                h.hp = g
                            break
                    else:
                        for name in ("waking-salt", "dawn-cordial"):
                            if h.hp <= 0 and bag.get(name):
                                bag[name] -= 1
                                h.hp = max(1, h.cap()*raising(name)//100)
            for h in heroes:
                while 0 < h.hp < h.cap()*0.7:
                    u, a = next(((u, a) for u in heroes for a in u.skills if u.hp > 0 and a.target == "ally"
                                 and a.power and a.cls == "magic" and u.mp >= a.cost), (None, None))
                    if a:
                        u.mp -= a.cost
                        h.hp = min(h.cap(), h.hp + healamount(u, h, a))
                    elif bag.get("salve"):
                        bag["salve"] -= 1
                        h.hp = min(h.cap(), h.hp + 18)
                    else:
                        break

        def fight(names, depth):
            nonlocal gold, downs
            mid = 1 + (depth - 1)*2
            foes = [monster(rng, x, clamp(mid if x in BOSS else rng.randint(max(1, mid - 1), mid + 1), 1, 100), len(names)) for x in names]
            for h in heroes:
                h.eff = {}
                h.refresh()
            if not Fight(rng, heroes, foes, "wise", bag, None, True).run():
                return False
            xp = 0
            for x, u in zip(names, list(foes)):
                e = ENEMY[x]
                lo, hi = (int(v)*(10 + u.level - 1)//10 for v in re.findall(r"\d+", e["gold"]))
                gold += rng.randint(lo, hi)
                xp += int(e["xp"])*(2 + u.level - 1)//2
                for l in e.get("loot", "").split():
                    name, c = l.split(":")
                    if rng.random()*100 < int(c):
                        if kept and ITEM[name]["slot"]:
                            find(ITEM[name])
                        else:
                            bag[name] = bag.get(name, 0) + 1
                if kept and (e["boss"] == "1" or rng.random() < .2):
                    find(roll(rng, depth, "epic" if e["boss"] == "1" else ""))
            for h in heroes:
                h.eff = {}
                h.refresh()
                down = h.hp <= 0
                downs += down
                h.gain(xp if not down else (xp + 1)//2)
                if down and rule == "old":
                    h.hp = 1
                if rests and h.hp > 0:
                    h.hp = min(h.cap(), h.hp + h.cap()*rests//100)
                    h.mp = min(h.capm(), h.mp + h.capm()*rests//100)
                    h.pp = min(h.capp(), h.pp + h.capp()*rests//100)
            mend()
            return True

        won, at = True, 0
        if kept:
            town(True)
        path = [(f, int(f["depth"]), f.get("fixed"), f.get("boss")) for f in FLOORS]
        if way.get("whole"):
            # Two to four floors of each kind, as a descent has them (biomecount).
            path = [(f, 0, k == 0 and f.get("fixed"), k == m - 1 and f.get("boss"))
                    for f in FLOORS for m in [rng.randint(2, 4)] for k in range(m)]
            path = [(f, i + 1, a, b) for i, (f, _, a, b) in enumerate(path)]
        for f, depth, fixed, boss in path:
            at = int(f["depth"])
            sights = {steps//5: "chest", 2*steps//5: "fountain", 3*steps//5: "shrine", 4*steps//5: "chest"} if kept else {}
            names, w = zip(*((x.split(":")[0], int(x.split(":")[1])) for x in f["encounters"].split()))
            calm, step, togo = 0, 0, steps
            while won and step < togo:
                step += 1
                calm += 1
                if step in sights:
                    sight(sights.pop(step), depth)
                if rng.random()*100 < fewer*chance(int(f["rate"]), int(f["calm"]), calm):
                    calm = 0
                    won = fight(rng.choices(names, w)*rng.randint(1, 4), depth)
                    worn = any(h.hp <= 0 for h in heroes) or sum(h.hp/h.cap() for h in heroes) < .45*len(heroes)
                    if won and plan != "press on" and worn and gold >= 8 and trips < 40:
                        # Back up and down again, through the same halls.
                        trips += 1
                        for _ in range(min(step, steps)):
                            calm += 1
                            if won and rng.random()*100 < fewer*chance(int(f["rate"]), int(f["calm"]), calm):
                                calm = 0
                                won = fight(rng.choices(names, w)*rng.randint(1, 4), depth)
                        if won:
                            town()
                            step, calm = 0, 0
            for g in ([GROUP[f["fixed"]]] if fixed else []) + ([[boss]] if boss else []):
                won = won and fight(g, depth)
            if not won:
                break
            if plan != "press on":
                town()
        out.append((won, at, trips, downs, sum(h.level for h in heroes)/4, gold))
    return out


def runs(o, pool):
    n = max(50, o.n//4)
    print(f"{n} descents of the {len(FLOORS)} floors from level {o.level or 1} with no gold, {o.steps} steps to cross a floor.")
    print("press on: never back to town.  careful: home to the inn (8 gold) when someone is down")
    print("or health is under 45%, and between floors, with 2 waking salts and 6 salves if they can")
    print("be paid for.  no salts: the same, buying none.  old rule: the fallen rise at 1 health")
    print("after a win.\n")
    print(f"{'party':34} {'plan':9} rule  wiped   by floor 1/2/3/4          trips  falls  last level")
    parties = [("warden", "wayfarer", "arcwright", "mender"), USUAL, ("warden", "wayfarer", "arcwright", "cantor")]
    keys = [(p, plan, rule) for p in parties for plan in ("press on", "careful", "no salts") for rule in ("new", "old")]
    parts = 8
    jobs = [(p, o.level or 1, o.steps, plan, rule, n//parts + 1, o.s + i) for p, plan, rule in keys for i in range(parts)]
    got = list(pool.imap(descend, jobs))
    for i, (p, plan, rule) in enumerate(keys):
        r = [x for part in got[i*parts:(i+1)*parts] for x in part]
        wiped = [100*sum(1 for x in r if not x[0] and x[1] == f)/len(r) for f in range(1, len(FLOORS) + 1)]
        print(f"{' '.join(p):34} {plan:9} {rule}  {sum(wiped):5.1f}%  " + " ".join(f"{w:5.1f}" for w in wiped) +
              f"  {sta.mean(x[2] for x in r):6.1f} {sta.mean(x[3] for x in r):6.1f} {sta.mean(x[4] for x in r):7.1f}", flush=True)


def starts(o, pool):
    kit, both = dict(gear="kit"), dict(arms=ARMS, coats=COATS)
    rows = [
        ("the simulator's old gear (best wearable, free)", {}),
        ("THE GAME AS IT IS: its kit, no gold", kit),
        ("  a weapon each", dict(kit, arms=ARMS)),
        ("  a coat each", dict(kit, coats=COATS)),
        ("  a weapon and a coat each", dict(kit, **both)),
        ("  50 gold", dict(kit, gold=50)),
        ("  100 gold", dict(kit, gold=100)),
        ("  200 gold", dict(kit, gold=200)),
        ("  400 gold", dict(kit, gold=400)),
        ("  a quarter fewer fights", dict(kit, fights=.75)),
        ("  half the fights", dict(kit, fights=.5)),
        ("  10% back after each fight", dict(kit, rests=10)),
        ("  25% back after each fight", dict(kit, rests=25)),
        ("  50% back after each fight", dict(kit, rests=50)),
        ("  all back after each fight", dict(kit, rests=100)),
        ("  cures at half price", dict(kit, cures=.5)),
        ("  cures at a quarter", dict(kit, cures=.25)),
        ("  two points in five put into health", dict(kit, hardy=1)),
        ("weapon and coat, 3/4 fights, 25% back, half-price cures", dict(kit, fights=.75, rests=25, cures=.5, **both)),
        ("weapon and coat, 1/2 fights, 50% back, half-price cures", dict(kit, fights=.5, rests=50, cures=.5, **both)),
        ("  the last, and points put into health", dict(kit, fights=.5, rests=50, cures=.5, hardy=1, **both)),
        ("as it is, all the floors a descent has (8 to 16)", dict(kit, whole=1)),
    ]
    if o.level != 1:
        rows.insert(2, ("  everything a town shop sells, on", dict(gear="town")))
    wipes(o, pool, rows)


def sets(o, pool):
    full = dict(gear="set")
    rows = [("THE GAME AS IT IS: its kit, no gold", dict(gear="kit")), ("a full set each", full)]
    rows += [(f"  and {n}% of physical in health a level", dict(full, hp=n)) for n in (5, 10, 15, 20, 30, 40, 50)]
    rows += [(f"  {n}% of physical, and 25% back after each fight", dict(full, hp=n, rests=25)) for n in (0, 10, 20, 30)]
    rows += [("the kit, and 20% of physical", dict(gear="kit", hp=20)),
             ("a full set, 20%, all the floors a descent has", dict(full, hp=20, whole=1))]
    for level in (1, 5, 10, 15, 30):
        print(f"level {level:2} health in a full set, by the share of physical a level")
        for c in CALLING:
            u = hero(c, level)
            u.worn = {}
            for it in ITEMS:
                if it.get("tier") == "1" and it["slot"] in SLOTS[:5] and u.better(it) > 0:
                    u.worn[it["slot"]] = it
            u.outfit()
            p = u.perm(PHY)
            print(f"  {c:10} physical {p:3}  " + "  ".join(f"{n}%: {u.cap() + (level - 1)*p*n//100:4}" for n in (0, 10, 20, 30, 50)))
    wipes(o, pool, rows)


CASTERS = ("arcwright", "cantor", "mender")


def swords(o, pool):
    """Pure casters beside those who train for the spellsword's line."""
    marks = ("", "+") if THIRDS else ("", "+", "++")
    print("+ spends evenly on physical and the caster's two stats." if THIRDS else
          "+ puts one point in two into physical, ++ two in three; the rest go to the caster's first stat.")
    print(f"A censer's hit gives back {CENSER}% of the mender's mana.")
    print(f"Health a level gained: {HPBASE}% of physical.  Skills at {o.more}% of the numbers chosen.\n")
    levels = (10, 20, 35)
    print("What they come to")
    for c in ("warden", "wayfarer") + CASTERS:
        for mark in marks if c in CASTERS else ("",):
            line = f"  {c + mark:12}"
            for l in levels:
                u = hero(c + mark, l)
                t = monster(random.Random(1), "vault-sentinel", l, 2)
                best = max([a for a in u.skills if a.target == "one" and a.power] + u.swings, key=lambda a: raw(u, t, a))
                line += f"  L{l}: phy {u.perm(PHY):2} main {u.perm(PATH[c][0]):2} hp {u.cap():3} best {best.id or 'swing':>18} {raw(u, t, best):3}"
            print(line)
    jobs, keys = [], []
    base = ("warden", "wayfarer")
    parties = [(base + ("arcwright", "mender"), "arcwright"), (base + ("arcwright", "mender"), "mender"),
               (USUAL, "cantor"), (USUAL, "mender")]
    for p, who in parties:
        for mark in marks:
            keys.append((p, who, mark))
            for kind, up in (("floor", 0), ("boss", 0), ("floor", 10), ("boss", 10)):
                for l in levels:
                    jobs.append((tuple(c + mark if c == who else c for c in p), l, l + up, kind, "wise", None, True, o.n*2, o.s))
    got = pool.imap(batch, jobs)
    print(f"\nWon in a hundred, a party against monsters of its level ({o.n*2} fights each, +-{200*math.sqrt(.25/o.n/2):.1f} at the most)")
    print(f"{'':42}" + "".join(f"{k:>10} 10    20    35" for k in ("floor", "boss", "floor+10", "boss+10")))
    for p, who, mark in keys:
        row = [100*w/len(x) for w, _, x in (next(got) for _ in range(12))]
        print(f"{' '.join(c + mark if c == who else c for c in p):50}" + "    ".join("".join(f"{x:6.1f}" for x in row[i:i+3]) for i in (0, 3, 6, 9)), flush=True)
    print()
    names = list(CALLING)
    trios = list(itertools.combinations_with_replacement(names, 3))
    who = names + [c + m for c in CASTERS for m in marks[1:]]
    n = max(20, o.n//5)
    order = lambda c: names.index(c.rstrip("+"))
    kinds = [("floor", 0), ("boss", 0), ("floor", 10), ("boss", 10)]
    jobs = [(tuple(sorted(t + (c,), key=order)), l, l + up, kind, "wise", None, True, n, o.s)
            for kind, up in kinds for c in who for l in levels for t in trios]
    got = pool.imap(batch, jobs, chunksize=4)
    print(f"Mean win rate as fourth beside each of the {len(trios)} trios of plain callings (+-{100/math.sqrt(len(trios)*n):.1f})")
    for kind, up in kinds:
        rows = []
        for c in who:
            row = [100*sta.mean(w/len(x) for w, _, x in (next(got) for _ in trios)) for _ in levels]
            rows.append((sta.mean(row), c, row))
        print(f"{kind + (f' +{up}' if up else ''):14}" + "".join(f"  L{l:<4}" for l in levels) + "   mean")
        for m, c, row in sorted(rows, reverse=True):
            print(f"  {c:12}" + "".join(f" {x:5.1f} " for x in row) + f"  {m:5.1f}", flush=True)
    n, parts = max(200, o.n), 16
    print(f"\nWiped in a hundred descents of the four floors, a full starting set each ({n} each, +-{200*math.sqrt(.25/n):.1f} at the most)")
    rows = [("warden", "wayfarer", "arcwright", "mender"), ("warden", "wayfarer", "arcwright+", "mender"),
            ("warden", "wayfarer", "arcwright", "mender+"), ("warden", "wayfarer", "arcwright+", "mender+"),
            ("warden", "wayfarer", "arcwright++", "mender++"),
            USUAL, ("warden", "wayfarer", "cantor+", "mender"), ("warden", "wayfarer", "cantor", "mender+"),
            ("warden", "wayfarer", "cantor+", "mender+"), ("warden", "wayfarer", "cantor++", "mender++")]
    if THIRDS:
        rows = [p for p in rows if not any(c.endswith("++") for c in p)]
    cols = [(l, plan) for l in (1, 15) for plan in ("press on", "careful")]
    way = dict(gear="set", hp=HPBASE)
    got = pool.imap(descend, [(p, l, o.steps, plan, "new", n//parts + 1, o.s + i, way)
                              for p in rows for l, plan in cols for i in range(parts)])
    print(f"{'':44}" + "".join(f"L{l} {plan}".rjust(15) for l, plan in cols))
    for p in rows:
        line = f"{' '.join(p):44}"
        for _ in cols:
            r = [x for _ in range(parts) for x in next(got)]
            line += f"{100*sum(not x[0] for x in r)/len(r):15.1f}"
        print(line, flush=True)


def wipes(o, pool, rows):
    n = max(200, o.n)
    print(f"{n} descents of the four floors for each figure (+-{200*math.sqrt(.25/n):.0f} at the most),"
          f" {o.steps} steps to a floor.  A floor has two")
    print("chests, a shrine and a fountain; what is found is worn or sold, what gold there is buys gear.")
    print("Wiped in a hundred, and in brackets on which floor.\n")
    parts = 16
    for level in ([o.level] if o.level else [1, 15]):
        rs = [r for r in rows if level != 1 or r[1].get("gear") != "town"]
        cols = [(p, plan) for p in (("warden", "wayfarer", "arcwright", "mender"), USUAL) for plan in ("press on", "careful")]
        jobs = [(p, level, o.steps, plan, "new", n//parts + 1, o.s + i, w) for _, w in rs for p, plan in cols for i in range(parts)]
        got = pool.imap(descend, jobs)
        print(f"level {level}{'':50}" + "".join(f"{p[2] + ', ' + plan:>27}" for p, plan in cols))
        for label, _ in rs:
            line = f"{label:57}"
            for _ in cols:
                r = [x for _ in range(parts) for x in next(got)]
                by = [100*sum(1 for x in r if not x[0] and x[1] == f)/len(r) for f in range(1, len(FLOORS) + 1)]
                line += f"{sum(by):7.1f} ({'/'.join(f'{b:.0f}' for b in by)})".rjust(27)
            print(line, flush=True)
        print()


def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    modes = dict(check=check, hex=hexes, sweep=sweep, classes=classes, walk=walk, runs=runs, starts=starts, sets=sets, blades=swords)
    p.add_argument("mode", choices=modes)
    p.add_argument("-n", type=int, default=1000)
    p.add_argument("-s", type=int, default=1)
    p.add_argument("-j", type=int, default=os.cpu_count())
    p.add_argument("--steps", type=int, default=60, help="to cross a floor, for runs")
    p.add_argument("--level", type=int, default=0, help="the heroes' in sweep (20), and at the start of runs (1)")
    p.add_argument("--hp", type=int, default=10, help="health a level, in hundredths of physical")
    p.add_argument("--more", type=int, default=100, help="the spellswords' skills, in hundredths of what they are")
    p.add_argument("--thirds", action="store_true", help="spellswords spend evenly on physical and their two stats")
    p.add_argument("--censer", type=int, default=6, help="mana a censer's hit gives back, in hundredths of the whole")
    o = p.parse_args()
    if o.mode == "blades":
        blades(o.more)
    global HPGROW, HPBASE, THIRDS, CENSER
    THIRDS, CENSER = o.thirds, o.censer
    HPGROW = HPBASE = o.hp
    with Pool(o.j) as pool:
        modes[o.mode](o, pool)


if __name__ == "__main__":
    main()
