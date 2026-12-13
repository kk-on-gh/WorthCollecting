#!/usr/bin/env python3
"""Build Data/Sources.lua from an installed ForeverDB (GPL-3).

usage: python3 Tools/extract.py <AddOns dir>
Reads ForeverDB and ForeverDB_Full, keeps only what Worth Collecting needs,
and writes it in our own named-field schema.
"""
import glob
import os
import re
import shutil
import sys
from collections import defaultdict

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
OUT = os.path.join(ROOT, "Data", "Sources.lua")
LICENSES = os.path.join(ROOT, "Data", "Licenses")
FUN_LIST = os.path.join(ROOT, "Data", "fun-items.txt")
NOTES = os.path.join(ROOT, "Data", "Notes.lua")
RESEARCH = os.path.join(ROOT, "RESEARCH.md")

CHAIN_DEPTH = 15
LEARN_SPELL = 55884
ALLIANCE_BIT, HORDE_BIT = 1 << 32, 1 << 33
QUESTIE_ALLIANCE, QUESTIE_HORDE = 77, 178
LUA_KEYWORDS = set("and break do else elseif end false for function if in local nil not or repeat return then true until while".split())


def load(addons):
    """Return {source: {table: {key: raw value text}}} for 'core' and 'full'."""
    out = {}
    for src, folder in (("core", "ForeverDB"), ("full", "ForeverDB_Full")):
        tables = defaultdict(dict)
        files = sorted(glob.glob(os.path.join(addons, folder, "*.lua")))
        if not files and src == "core":
            sys.exit(f"no ForeverDB found in {addons}")
        for f in files:
            cur = None
            with open(f, encoding="utf-8", errors="replace") as fh:
                for line in fh:
                    m = re.match(r";\(function\(\) local t = D\.(\w+)", line)
                    if m:
                        cur = m.group(1)
                        continue
                    if cur:
                        m = re.match(r't\[("?[^\]]+?"?)\]=(.*)$', line.rstrip("\n"))
                        if m:
                            tables[cur][m.group(1).strip('"')] = m.group(2)
        out[src] = tables
    return out


class LuaParser:
    """Just enough Lua literal parsing for ForeverDB rows."""

    def __init__(self, s):
        self.s, self.i = s, 0

    def ws(self):
        while self.i < len(self.s) and self.s[self.i] in " \t\r\n":
            self.i += 1

    def value(self):
        self.ws()
        c = self.s[self.i]
        if c == "{":
            return self.table()
        if c == '"':
            return self.string()
        m = re.compile(r"-?\d+(\.\d+)?(e-?\d+)?").match(self.s, self.i)
        if m:
            self.i = m.end()
            t = m.group(0)
            return float(t) if ("." in t or "e" in t) else int(t)
        for word, val in (("nil", None), ("true", True), ("false", False)):
            if self.s.startswith(word, self.i):
                self.i += len(word)
                return val
        raise ValueError(f"bad value at {self.i}: {self.s[self.i:self.i+30]!r}")

    def string(self):
        self.i += 1
        buf = []
        while self.s[self.i] != '"':
            if self.s[self.i] == "\\":
                self.i += 1
                esc = self.s[self.i]
                buf.append({"n": "\n", "t": "\t"}.get(esc, esc))
            else:
                buf.append(self.s[self.i])
            self.i += 1
        self.i += 1
        return "".join(buf)

    def table(self):
        self.i += 1
        arr, hsh = [], {}
        while True:
            self.ws()
            if self.s[self.i] == "}":
                self.i += 1
                break
            if self.s[self.i] == "[":
                self.i += 1
                k = self.value()
                self.ws()
                self.i += 2  # ]=
                hsh[k] = self.value()
            else:
                m = re.compile(r"([A-Za-z_]\w*)\s*=").match(self.s, self.i)
                if m and not self.s.startswith(("nil", "true", "false"), self.i):
                    self.i = m.end()
                    hsh[m.group(1)] = self.value()
                else:
                    arr.append(self.value())
            self.ws()
            if self.s[self.i] == ",":
                self.i += 1
        if hsh and not arr:
            return hsh
        if hsh:
            for idx, v in enumerate(arr, 1):
                hsh[idx] = v
            return hsh
        return arr


def parse(text):
    return LuaParser(text).value() if text is not None else None


def field(row, n):
    """1-based field of a parsed positional row, or None."""
    if isinstance(row, list) and len(row) >= n:
        return row[n - 1]
    if isinstance(row, dict):
        return row.get(n)
    return None


def faction_of(mask):
    if not mask:
        return None
    if mask & ALLIANCE_BIT and not mask & HORDE_BIT:
        return "A"
    if mask & HORDE_BIT and not mask & ALLIANCE_BIT:
        return "H"
    low = mask & 0xFFFFFFFF
    a, h = bool(low & QUESTIE_ALLIANCE), bool(low & QUESTIE_HORDE)
    if a and not h:
        return "A"
    if h and not a:
        return "H"
    return None


def read_id_list(path):
    ids = []
    if os.path.exists(path):
        for line in open(path, encoding="utf-8"):
            m = re.match(r"\s*(\d+)", line)
            if m:
                ids.append(int(m.group(1)))
    return ids


def notes_ids(path):
    if not os.path.exists(path):
        return []
    return [int(x) for x in re.findall(r"^\s*\[(\d+)\]\s*=\s*\{", open(path, encoding="utf-8").read(), re.M)]


def money(copper):
    g, rest = divmod(int(copper), 10000)
    sv, c = divmod(rest, 100)
    return " ".join(f"{n}{u}" for n, u in ((g, "g"), (sv, "s"), (c, "c")) if n) or "0c"


def lua(v):
    if v is None:
        return "nil"
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, (int, float)):
        return repr(v)
    if isinstance(v, str):
        return '"' + v.replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n") + '"'
    if isinstance(v, list):
        return "{" + ",".join(lua(x) for x in v) + "}"
    if isinstance(v, dict):
        parts = []
        for k, x in v.items():
            if x is None:
                continue
            plain = isinstance(k, str) and re.match(r"^[A-Za-z_]\w*$", k) and k not in LUA_KEYWORDS
            key = k if plain else f"[{lua(k)}]"
            parts.append(f"{key}={lua(x)}")
        return "{" + ",".join(parts) + "}"
    raise TypeError(type(v))


def main():
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    addons = sys.argv[1]
    db = load(addons)
    core, full = db["core"], db["full"]

    def row(table, key, prefer="core"):
        key = str(key)
        order = (core, full) if prefer == "core" else (full, core)
        for src in order:
            if key in src.get(table, {}):
                return parse(src[table][key])
        return None

    DESCRIBED = ("toy", "fun")

    def flavor(iid):
        info = row("iinfo", iid, prefer="full")
        text = field(info, 11) if isinstance(info, list) else None
        if isinstance(text, str) and text and not text.startswith("Teaches you how to summon"):
            return " ".join(text.split())

    def use_text(spell):
        s = row("spell", spell, prefer="full") if spell else None
        d = s.get("d") if isinstance(s, dict) else None
        if isinstance(d, str) and d and "$" not in d:
            return " ".join(d.split())

    def describe(iid, spell):
        out = {}
        if use_text(spell):
            out["use"] = use_text(spell)
        if flavor(iid):
            out["desc"] = flavor(iid)
        return out

    toc = open(os.path.join(addons, "ForeverDB", "ForeverDB.toc"), encoding="utf-8").read()
    version = re.search(r"## Version:\s*(\S+)", toc).group(1)

    # companion creatures: their spots are where players had the pet out
    companions = set()
    species_item = {}
    for sid, text in core["bpet"].items():
        creature = field(parse(text), 1)
        if creature:
            companions.add(int(creature))
    for cid, text in core.get("ctype", {}).items():
        if "Non-combat Pet" in text:
            companions.add(int(cid))
    for sid, text in core["bpitem"].items():
        for it in parse(text) or []:
            species_item[int(it)] = int(sid)

    kinds = {}
    for key, text in core["item"].items():
        r = parse(text)
        cls, sub = field(r, 5), field(r, 6)
        if cls == 15 and sub == 5:
            kinds[int(key)] = "mount"
        elif cls == 15 and sub == 2:
            kinds[int(key)] = "pet"
    for key in core["toy"]:
        kinds[int(key)] = "toy"
    for it in species_item:
        kinds.setdefault(it, "pet")
    fun = set(read_id_list(FUN_LIST)) | set(notes_ids(NOTES))
    for it in fun:
        kinds.setdefault(it, "fun")

    items, quests, npcs, objs = {}, {}, {}, {}
    need_items = set(kinds)
    quest_ids, npc_ids, obj_ids = set(), set(), set()

    # made by a spell: a profession recipe (skill line in sla) or another item's use effect
    made_by = defaultdict(set)
    for src in (core, full):
        for spell, text in src.get("smake", {}).items():
            made_by[int(parse(text))].add(int(spell))
    use_of, teaches = defaultdict(set), defaultdict(set)
    for iid, text in core.get("ieff", {}).items():
        for effect in parse(text) or []:
            spell, trigger = field(effect, 1), field(effect, 2)
            if isinstance(spell, int):
                if trigger == 0:
                    use_of[spell].add(int(iid))
                elif trigger == 6:
                    teaches[spell].add(int(iid))
    trained_by = defaultdict(set)
    for nid, text in core.get("trainer", {}).items():
        r = parse(text)
        for spell in (r.get("s") or {}) if isinstance(r, dict) else ():
            trained_by[int(spell)].add(int(nid))
    reagent_ids = set()

    def made_of(iid):
        for spell in sorted(made_by.get(iid, ())):
            info = row("spell", spell, prefer="full") or {}
            reag = info.get("reag") if isinstance(info, dict) else None
            reag = sorted((int(k), int(v)) for k, v in (reag or {}).items())
            line = row("sla", spell)
            if line and isinstance(line, list) and line and isinstance(line[0], list):
                skill = field(line[0], 1)
                rank = field(row("skt", spell), 2)
                m = {"spell": spell, "skill": skill}
                if rank:
                    m["rank"] = rank
                if reag:
                    m["reag"] = [[i, n] for i, n in reag]
                    reagent_ids.update(i for i, _ in reag)
                if teaches.get(spell):
                    m["recipe"] = sorted(teaches[spell])
                    need_items.update(m["recipe"])
                if trained_by.get(spell):
                    m["trainers"] = sorted(trained_by[spell])
                    npc_ids.update(m["trainers"])
                return m
            users = sorted(use_of.get(spell, ()))
            if users:
                count = dict(reag).get(users[0], 1)
                need_items.add(users[0])
                return {"spell": spell, "from": users[0], "count": count}
        return None

    def pairs_of(v):
        v = v or []
        return [(int(v[i]), v[i + 1] if i + 1 < len(v) else 0) for i in range(0, len(v), 2)]

    def item_sources(iid):
        out = {}
        sellers = set(int(x) for x in (row("vend", iid) or []))
        d = [(n, c) for n, c in pairs_of(row("drop", iid)) if not (c == 0 and n in sellers)]
        if d:
            out["drop"] = [[n, c] for n, c in d]
            npc_ids.update(n for n, _ in d)
        d = row("odrop", iid)
        if d:
            out["odrop"] = [[o, c] for o, c in pairs_of(d)]
            obj_ids.update(o for o, _ in pairs_of(d))
        d = row("idrop", iid)
        if d:
            out["idrop"] = [[i, c] for i, c in pairs_of(d)]
        d = row("vend", iid)
        if d:
            out["vend"] = [int(x) for x in d]
            npc_ids.update(out["vend"])
        d = row("rew", iid)
        if d:
            out["rew"] = [int(x) for x in d]
            quest_ids.update(out["rew"])
        d = row("start", iid)
        if d:
            out["starts"] = d if isinstance(d, int) else field(d, 1)
        if str(iid) in core.get("world", {}):
            out["world"] = True
        return out

    # quests: rewards, then prerequisites, then items the quests need
    pending = list(need_items)
    seen_items = set()
    depth = 0
    while pending and depth < CHAIN_DEPTH:
        depth += 1
        for iid in pending:
            if iid in seen_items:
                continue
            seen_items.add(iid)
            r = row("item", iid)
            if not r:
                continue
            entry = {"n": field(r, 1), "q": field(r, 2), "icon": field(r, 8)}
            if iid in kinds:
                entry["k"] = kinds[iid]
            if iid in species_item:
                entry["sp"] = species_item[iid]
            entry.update(item_sources(iid))
            for effect in row("ieff", iid) or []:
                spell, trigger = field(effect, 1), field(effect, 2)
                if trigger == 6:
                    entry["teach"] = spell
                elif trigger == 0 and spell != LEARN_SPELL and "spell" not in entry:
                    entry["spell"] = spell
            if entry.get("k") in DESCRIBED:
                entry.update(describe(iid, entry.get("spell")))
            made = made_of(iid)
            if made:
                entry["made"] = made
            price = row("iprice", iid)
            if entry.get("vend") and price and field(price, 1):
                entry["cost"] = field(price, 1)
            for container, _ in entry.get("idrop", []):
                if container not in seen_items:
                    need_items.add(container)
            items[iid] = entry
        frontier = set(quest_ids) - set(quests)
        extra_items = set()
        while frontier:
            nxt = set()
            for qid in frontier:
                q = row("quest", qid)
                x = row("qx", qid) or []
                if not q and not x:
                    continue
                entry = {"n": field(q, 1), "lvl": field(q, 2), "min": field(q, 3)}
                fac = faction_of(field(x, 1))
                if fac:
                    entry["fac"] = fac
                # Questie's preQuestSingle (any one) and preQuestGroup (all)
                pre_any = field(x, 3)
                if pre_any:
                    entry["pre"] = [int(p) for p in pre_any]
                    nxt.update(entry["pre"])
                pre_all = field(x, 4)
                if pre_all:
                    entry["preAll"] = [int(p) for p in pre_all]
                    nxt.update(entry["preAll"])
                if field(x, 7):
                    entry["next"] = field(x, 7)
                need = field(x, 10)
                if need:
                    entry["needs"] = [int(i) for i in need]
                    extra_items.update(entry["needs"])
                if field(x, 11) is not None:
                    entry["zone"] = field(x, 11)
                if field(x, 13) == 1:
                    entry["repeatable"] = True
                if str(qid) in core.get("qnoclient", {}):
                    entry["hidden"] = True
                for tname, key in (("qg", "from"), ("qe", "to")):
                    g = row(tname, qid)
                    if g:
                        entry[key] = list(g)
                        for ref in g:
                            (npc_ids if ref[0] == "c" else obj_ids).add(int(ref[1:]))
                quests[qid] = entry
            nxt -= set(quests)
            frontier = nxt
        pending = [i for i in (need_items | extra_items) if i not in seen_items]
        need_items |= extra_items

    # reagents: names only, their own sources would swamp the data
    for iid in sorted(reagent_ids - set(items)):
        r = row("item", iid)
        if r:
            items[iid] = {"n": field(r, 1), "q": field(r, 2), "icon": field(r, 8)}

    maps_used = set()

    def spots(ref):
        s = row("spm", ref) or row("spz", ref, prefer="full")
        if not isinstance(s, dict):
            return None
        out = {}
        for m, coords in s.items():
            if isinstance(m, int) and coords:
                out[m] = [int(c) for c in coords]
                maps_used.add(m)
        return out or None

    # dungeons and raids: instance map -> name and entrances (D.area ties areas to instance maps, D.dng has entrances)
    dng_by_area, dng_by_name = {}, {}
    for aid, text in core.get("dng", {}).items():
        r = parse(text)
        name, ent = field(r, 1), field(r, 3)
        if name:
            d = {"n": name, "ent": ent or []}
            dng_by_area[int(aid)] = d
            dng_by_name.setdefault(name, d)
    inst_areas = defaultdict(list)
    for aid, text in core.get("area", {}).items():
        r = parse(text)
        name, m, parent = field(r, 1), field(r, 2), field(r, 3)
        if m not in (None, 0, 1) and not parent and name:
            inst_areas[m].append((int(aid), name))
    entrances = (parse(core["spf"]["Entrances"]) if "Entrances" in core.get("spf", {}) else None) or {}
    instances = {}

    def instance(m):
        if m in instances:
            return instances[m]
        d = None
        # D.dng also has other expansions' dungeons under reused area IDs: those have no entrances here
        for aid, name in sorted(inst_areas.get(m, [])):
            c = dng_by_area.get(aid)
            if not d and c and (c["n"] == name or c["ent"]):
                d = c
        for aid, name in sorted(inst_areas.get(m, [])):
            d = d or dng_by_name.get(name)
        e = entrances.get(m) if isinstance(entrances, dict) else None
        if not d and isinstance(e, dict) and e.get("name"):
            d = dng_by_name.get(e["name"]) or {"n": e["name"], "ent": []}
        if not d:
            instances[m] = None
            return None
        at = {}
        ent = d["ent"]
        for i in range(0, len(ent) - 2, 3):
            at.setdefault(int(ent[i]), []).extend([int(ent[i + 1]), int(ent[i + 2])])
            maps_used.add(int(ent[i]))
        instances[m] = {"n": d["n"], "at": at or None}
        return instances[m]

    # no spots outside: the dungeon its raw spawn is in
    def inside(ref):
        s = row("spw", ref) or row("spw", ref, prefer="full")
        for entry in (s if isinstance(s, list) else []):
            m = field(entry, 1) if isinstance(entry, list) else None
            if isinstance(m, int) and m not in (0, 1) and instance(m):
                return m
        return None

    for nid in sorted(npc_ids):
        r = row("npc", nid)
        if not r:
            continue
        entry = {"n": field(r, 1), "sub": field(r, 2)}
        fac = row("nfac", nid)
        if fac:
            entry["fac"] = fac
        if nid in companions:
            entry["pet"] = True
        else:
            entry["at"] = spots(f"c{nid}")
            if not entry["at"]:
                entry["inst"] = inside(f"c{nid}")
        npcs[nid] = entry
    for oid in sorted(obj_ids):
        r = row("obj", oid)
        if not r:
            continue
        name = r if isinstance(r, str) else field(r, 1)
        objs[oid] = {"n": name, "at": spots(f"o{oid}")}
        if not objs[oid]["at"]:
            objs[oid]["inst"] = inside(f"o{oid}")

    maps = {}
    for mid in sorted(maps_used):
        r = row("umap", mid)
        if r:
            maps[mid] = field(r, 1)

    holidays = {}
    for hid, text in core.get("hol", {}).items():
        name = field(parse(text), 1)
        if name:
            holidays[int(hid)] = name

    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    with open(OUT, "w", encoding="utf-8", newline="\n") as fh:
        w = fh.write
        w("-- Generated by Tools/extract.py from ForeverDB " + version + " (GPL-3.0). Do not edit.\n")
        w("-- ForeverDB: https://github.com/foreverfraddons/forever-db, by Fatedfr. Its sources and\n")
        w("-- their licences are listed in Data/Licenses/LICENSE-DATA.txt.\n")
        w("-- items: n name, q quality, k kind, sp pet species, drop/odrop {{npc or object, chance per 10000}},\n")
        w("-- instances: dungeons and raids by instance map, n name, at entrances\n")
        w("--   made: by a spell; spell, skill line, rank needed, reag {{item, count}}, recipe {items that teach it},\n")
        w("--   trainers {npcs}; or from = item whose use makes it, count of them it takes\n")
        w("--   idrop {{container item, chance}}, vend {npcs}, rew {quests}, cost copper, spell on use, teach spell learned\n")
        w("--   toys and fun items: use its Use: text, desc its flavor text\n")
        w("-- quests: pre any one of, preAll all of, needs items, from/to givers and enders (c npc, o object)\n")
        w("-- npcs/objects: at {[uiMap]={x,y,x,y,...}} on a 0-1000 scale; pet = companion creature, no spots;\n")
        w("--   inst = the instance map it's inside, when it has no spots outside\n")
        w("local _, ns = ...\n")
        w("local S = {}\nns.Sources = S\n")
        w(f'S.version = {lua(version)}\n')
        for name, tbl in (("items", items), ("quests", quests), ("npcs", npcs), ("objects", objs)):
            w(f"S.{name} = {{\n")
            for k in sorted(tbl):
                w(f"\t[{k}]={lua(tbl[k])},\n")
            w("}\n")
        w("S.instances = {\n")
        for k in sorted(m for m, v in instances.items() if v):
            w(f"\t[{k}]={lua(instances[k])},\n")
        w("}\n")
        w("S.maps = " + lua(maps) + "\n")
        w("S.holidays = " + lua(holidays) + "\n")

    # what nobody knows yet: collectibles with no source and no note
    SOURCES = ("drop", "odrop", "idrop", "vend", "rew", "made")
    noted = set(notes_ids(NOTES))
    by_name = defaultdict(list)
    for iid, e in items.items():
        if e.get("n"):
            by_name[e["n"]].append(iid)
    todo = defaultdict(list)
    for iid in sorted(items):
        e = items[iid]
        if not e.get("k") or not e.get("n") or iid in noted or any(e.get(k) for k in SOURCES):
            continue
        clues = []
        price = row("iprice", iid, prefer="full")
        if isinstance(price, list) and field(price, 1):
            clues.append(f"listed price {money(field(price, 1))}")
        if flavor(iid):
            clues.append(f'says "{flavor(iid)}"')
        spell = row("spell", e["spell"], prefer="full") if e.get("spell") else None
        if isinstance(spell, dict) and spell.get("n"):
            d = use_text(e["spell"])
            clues.append(f"use: {spell['n']}" + (f' ("{d}")' if d else ""))
        twins = [t for t in by_name[e["n"]] if t != iid and any(items[t].get(k) for k in SOURCES)]
        if twins:
            clues.append("another item with this name has a source: " + ", ".join(str(t) for t in twins))
        todo[e["k"]].append((iid, e["n"], clues))
    with open(RESEARCH, "w", encoding="utf-8", newline="\n") as fh:
        w = fh.write
        w("# Research list\n\n")
        w("Collectibles ForeverDB has no source for, and no note covers yet. Generated by `Tools/extract.py`: don't edit by hand.\n\n")
        w("Found out how to get one? Add a note for it in `Data/Notes.lua` (see CONTRIBUTING.md), with steps, ")
        w('or `source = "promo"` if it only came from a promotion. Next time the extract runs, it drops off this list.\n')
        total = sum(len(v) for v in todo.values())
        w(f"\n{total} to go, from ForeverDB {version}. A listed price is the item's price in the game data, not proof a vendor sells it.\n")
        for kind, title in (("mount", "Mounts"), ("pet", "Pets"), ("toy", "Toys"), ("fun", "Fun items")):
            if not todo.get(kind):
                continue
            w(f"\n## {title} ({len(todo[kind])})\n\n")
            for iid, name, clues in todo[kind]:
                w(f"- [ ] **{name}** ({iid})" + (": " + "; ".join(clues) if clues else "") + "\n")

    os.makedirs(LICENSES, exist_ok=True)
    for f in glob.glob(os.path.join(addons, "ForeverDB", "LICENSE-*.txt")):
        if not f.endswith("LICENSE-GPL.txt"):
            shutil.copy(f, LICENSES)

    size = os.path.getsize(OUT)
    counts = {k: 0 for k in ("mount", "pet", "toy", "fun")}
    for e in items.values():
        if e.get("k") in counts:
            counts[e["k"]] += 1
    print(f"ForeverDB {version}: {len(items)} items ({counts}), {len(quests)} quests, "
          f"{len(npcs)} npcs ({sum(1 for e in npcs.values() if e.get('inst'))} inside), {len(objs)} objects, "
          f"{len([v for v in instances.values() if v])} instances, {len(maps)} maps -> {size/1024:.0f} KB")


if __name__ == "__main__":
    main()
