# Contributing

Thanks for helping! Most of Worth Collecting's guides come straight from ForeverDB's data. What the data can't know, people add by hand: steps it misses, tips, how to tell a step is done, and how to get things it has no source for. That all lives in one file, `Data/Notes.lua`, and it's all done on the GitHub website. Nothing to install.

## Your first change, step by step

You need a GitHub account, and to be added to the project (ask Malice).

### 1. Pick something

[RESEARCH.md](RESEARCH.md) lists every collectible nobody knows how to get yet. Or pick one you know a trick for that the guide doesn't mention.

Play it through in game first if you can, and jot down what you did, where, and anything that tripped you up.

### 2. Write the note

1. Open [Data/Notes.lua](Data/Notes.lua) and click the pencil icon at the top right of the file ("Edit this file").
2. Copy an existing note that looks like yours, paste it above the last `}` at the bottom, and change it. The parts are explained further down this page.
3. Click **Commit changes...** at the top right.
4. Write a short title, like "Note for the Jubling".
5. Pick **Create a new branch for this commit and start a pull request**, then click **Propose changes**.
6. On the next page, tick what's true in the checklist and click **Create pull request**.

A pull request is a suggested change. Nothing reaches the addon until Malice has looked at it and merged it.

### 3. Wait for the checks

At the bottom of the pull request, the checks run for a minute or two:

- **A green tick:** all good.
- **A red X:** click **Details**. A line starting with `FAIL:` says what's wrong and where, for example "note 19450: unknown field tipp" (a typo) or "Data/Notes.lua:30: '}' expected" (a missing comma or bracket near line 30).

To fix it, open the **Files changed** tab, click the `...` at the top right of the file, then **Edit file**. When you commit, keep **Commit directly to** your branch. The checks run again by themselves.

### 4. Review

Malice may leave comments, or suggest a change you can accept with **Commit suggestion**. Once it's merged, it ships in the next release. You can delete the branch when GitHub offers to.

## Finding the numbers

Notes use ID numbers, not names:

- **The collectible:** RESEARCH.md lists them. Otherwise, it's the number in the item's Wowhead link (`wowhead.com/forever/item=13335` is 13335).
- **Quests, spells and NPCs:** the same, from their links: `quest=7946`, `spell=3928`, `npc=10440`.
- **Maps and coordinates:** stand on the spot in game and type `/wcollect here`. A box opens with something like `map = 1431, at = { 41.2, 65.8 },` already selected: press Ctrl+C, then paste it into your step. Inside dungeons and raids there are no coordinates, so it says so.

If the collectible isn't in Worth Collecting's list at all, the checks say so. Mention it in the pull request and it gets added.

## Where facts come from

- **Your own play** is the best source.
- **Warcraft Wiki:** use the facts, write it in your own words, and put the page's link in `sources`.
- **Wowhead:** read it and note a fact in your own words. Never copy text or comments.
- **Other sites, Reddit, AI tools:** good leads, not proof. AI tools make up sources and details. Check them in game or on the wiki first.

## Marking it confirmed

Once you've done a step in game and it works as written, add `verified = { who = "YourName", when = "2026-12-15" }` to that step, with your name and the date. Without it, the guide shows the tip as "Not yet confirmed", which is fine: send it anyway.

## License

Worth Collecting is GPL-3.0. Anything you send is shared under the same license.

# The note format

Each note is keyed by the collectible's item ID. Here's the Excitable Slime's:

```lua
[275682] = { -- Excitable Slime
	steps = {
		{ buy = 278265, tip = "Buy one first: the slime loses interest fast." },
		{ find = "Excitable Slime", map = 1458 },
		{ action = "dance", target = "Excitable Slime", done = { heard = "wriggles" } },
		{ quest = 97583 },
	},
	after = "Target your slime and /dance: it dances back.",
	sources = { "https://warcraft.wiki.gg/wiki/Excitable_Slime" },
},
```

Text goes in "quotes", and every line inside `{ }` ends with a comma. Anything after `--` on a line is a comment for people reading the file, like the collectible's name.

## The whole note

| Field | What it's for |
|---|---|
| `steps = { ... }` | The steps, below. |
| `after = "text"` | What to do once you have it, shown under the last step. |
| `kind = "keep"`, `"stock"` or `"key"` | Fun items only, below. |
| `source = "promo"` | It only came from a promotion (a Collector's Edition, BlizzCon, a code). It then says "Promotion" instead of "Missing", and stays out of the Missing list and counts until you have it. The data's own ways are kept out of the guide, unless the note has `steps`. |
| `source = "shop"` | The same, for something that comes with a Shop purchase (a pack or edition): it says "Shop". |
| `how = "text"` | For a promotion or the Shop: how it was or is had, shown where the steps would be. |
| `verified = { who = "name", when = "2026-12-13" }` | For `source = "promo"` or `"shop"`: you checked it can't be had in game. Without it, it shows "Not yet confirmed". |
| `sources = { "url", ... }` | Where you found it out, for whoever checks it next. |

### `source` or `sources`?

They look alike but do different jobs:

- **`sources`**, with an s, is a list of links to where you found things out. Any note can have one. Nobody sees it in game: it's for the next person who checks the note.
- **`source`**, no s, says the collectible can't be had by playing: `"promo"` or `"shop"`. Only those notes have it.

Pachimari has both:

```lua
[280614] = { -- Pachimari
	source = "shop",
	how = "Comes with the Skyborne Epic Pack, the Forever Collector's Edition or the Warcraft Forever Collection.",
	verified = { who = "Malice", when = "2026-12-13" },
	sources = {
		"https://warcraft.wiki.gg/wiki/Pachimari",
		"https://warcraft.wiki.gg/wiki/Skyborne_Epic_Pack",
	},
},
```

### Fun items

Fun items say what kind they are:

- `kind = "keep"`: having one is enough (Cozy Sleeping Bag).
- `kind = "stock"`: it gets used up, so how many you have matters (Noggenfogger Elixir).
- `kind = "key"`: you need it for something else (Night Watchman's Torch).

```lua
[211527] = { -- Cozy Sleeping Bag
	kind = "keep",
	steps = {
		{ quest = 79976, tip = "The last of a trail of notes and hidden objects that starts in the Barrens (Horde) or Westfall (Alliance)." },
	},
	after = "Lost it? Rix Xizzix, Lost and Found in Booty Bay, sells another.",
},
```

`RESEARCH.md` lists everything nobody has written a note for yet. It's rebuilt each time the extract runs.

## A step

Each step is one of these:

| Field | The step | For example |
|---|---|---|
| `buy = itemId` | Buy this item. The vendor comes from the data. | `{ buy = 11325 }` |
| `quest = questId` | Do this quest. Its giver comes from the data. | `{ quest = 7946 }` |
| `find = "NPC name"`, `map = mapId` | Go find this NPC. | `{ find = "Night Watch Guard", map = 1431 }` |
| `action = "dance"`, `target = "NPC name"` | Do an emote at this NPC: dance, wave, hug, kiss, cheer, bow, salute, roar, flex, pet, sit or sleep. | `{ action = "dance", target = "Excitable Slime" }` |
| `use = itemId` | Use this item. | `{ use = 279450 }` |
| `wait = "text"` | Anything else, in your own words. | `{ wait = "Come back when the Darkmoon Faire is in town." }` |
| `go = "label"`, `map = mapId`, `at = { x, y }` | Go to a spot that has no NPC, named by the label. Needs `map` and `at`. | `{ go = "The old well", map = 1431, at = { 62.1, 30.4 } }` |

Any step can also have:

- `tip = "text"`: shown under the step.
- `map = mapId`, `at = { x, y }`: exactly where, from `/wcollect here`. It replaces the data's spots for that step, and Go and Guide Me's waypoints lead there. Several spots go in one list: `at = { 41.2, 65.8, 43.0, 60.1 }`. Not on `use` or `wait` steps: put a `go` step before them instead.
- `where = "text"`: more about where it is, shown after the zone or dungeon ("Behind the bar in the Grim Guzzler"). For someone with no place in the data at all, it's the only location shown; without it, that step says "Location not known yet".
- `verified = { who = "name", when = "2026-12-12" }`: you checked it in game. Without it, the tip shows "Not yet confirmed".
- `done = { ... }`: how Worth Collecting knows the step is finished, so the guide moves on by itself. See below.

A `buy` or `quest` step that's already in the data is matched to it, and the data's own steps for it stay in order around yours. So a note only needs the steps it adds something to. The Jubling's data already has both of these steps, with the vendor and the quest giver. The note adds where the vendor stands and a tip:

```lua
[19450] = { -- A Jubling's Tiny Home
	steps = {
		{ buy = 11325, where = "Behind the bar in the Grim Guzzler" },
		{ quest = 7946, tip = "Morja is only there while the Darkmoon Faire is in town." },
	},
},
```

A step that needs you somewhere with no NPC, then something done there, is a `go` step followed by the doing. This one is made up:

```lua
		{ go = "The old well", map = 1431, at = { 62.1, 30.4 } },
		{ use = 280612, tip = "Use it standing right next to the well." },
```

Once you've done a step in game, add `verified` to it:

```lua
		{ quest = 7946, tip = "Morja is only there while the Darkmoon Faire is in town.",
			verified = { who = "YourName", when = "2026-12-15" } },
```

## When a step is done

Without `done`, each step has its own check:

- buy, kill, loot: the item is in your bags or bank.
- quest: handed in.
- find: you target the NPC.
- emote: the NPC says or emotes anything in chat after.
- use, wait and go steps you write: never by themselves, only Next moves on.

`done` replaces those. Add it when the usual check is wrong for that step. Any one of its checks is enough:

| Check | Done when |
|---|---|
| `quest = questId` | That quest is handed in. |
| `item = itemId`, `count = n` | You have that many (1 without `count`) in your bags or bank. |
| `aura = spellId` | You have that buff or debuff. |
| `known = spellId` | You've learned that spell or recipe. |
| `target = true` | You target the step's NPC. A name or NPC ID instead of `true` means that NPC. |
| `heard = "words"` | The step's NPC says these words in chat (any case). `heard = true` means any line. `from = "name"` or an NPC ID listens to someone else. |
| `manual = true` | Never by itself: only Next moves on. |

Some examples:

```lua
-- the slime's own line, not just anything it says
{ action = "dance", target = "Excitable Slime", done = { heard = "wriggles" } },

-- it takes 6 to make the Alcaz Operative Insignia, not 1
{ wait = "Collect Fractured Insignias.", done = { item = 279450, count = 6 } },

-- done once the schematic is learned, even after the scroll is gone
{ use = 4408, done = { known = 3928 } },

-- targeting isn't really the end of this step: only Next moves on
{ find = "Night Watch Guard", map = 1431, done = { manual = true } },
```

Targeting and chat only count on the step the guide is on, so nothing that happens earlier skips you ahead. A step also counts as done once a later one is.

To get an NPC's exact words, open the guide, play the step, then open the debug report (Options, Debug report). Every line the guide's NPCs say is under "Recent events", marked `[heard]`, with the NPC's ID.

## Writing a tip

Plain words, one or two short sentences, saying what to do. Say where something is, or what to watch for, not the story of how you found out.
