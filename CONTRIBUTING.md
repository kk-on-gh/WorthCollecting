# Writing notes

Worth Collecting builds each guide from ForeverDB's data. `Data/Notes.lua` adds what the data can't say: steps it misses, tips, and how to tell a step is done. Notes are keyed by the collectible's item ID.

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

## The whole note

| Field | What it's for |
|---|---|
| `steps = { ... }` | The steps, below. |
| `after = "text"` | What to do once you have it, shown under the last step. |
| `kind = "keep"`, `"stock"` or `"key"` | Fun items only: keep one, used up, or opens something else. |
| `source = "promo"` | It only came from a promotion (a Collector's Edition, BlizzCon, a code). It then says "Promotion" instead of "Missing", and stays out of the Missing list and counts until you have it. The data's own ways are kept out of the guide, unless the note has `steps`. |
| `source = "shop"` | The same, for something that comes with a Shop purchase (a pack or edition): it says "Shop". |
| `how = "text"` | For a promotion or the Shop: how it was or is had, shown where the steps would be. |
| `verified = { who = "name", when = "2026-12-13" }` | For `source = "promo"` or `"shop"`: you checked it can't be had in game. Without it, it shows "Not yet confirmed". |
| `sources = { "url", ... }` | Where you found it out, for whoever checks it next. |

`RESEARCH.md` lists everything nobody has written a note for yet. It's rebuilt each time the extract runs.

## A step

Each step is one of these:

| Field | The step |
|---|---|
| `buy = itemId` | Buy this item. The vendor comes from the data. |
| `quest = questId` | Do this quest. Its giver comes from the data. |
| `find = "NPC name"`, `map = mapId` | Go find this NPC. |
| `action = "dance"`, `target = "NPC name"` | Do an emote at this NPC: dance, wave, hug, kiss, cheer, bow, salute, roar, flex, pet, sit or sleep. |
| `use = itemId` | Use this item. |
| `wait = "text"` | Anything else, in your own words. |

A `buy` or `quest` step that's already in the data is matched to it, and the data's own steps for it stay in order around yours.

Any step can also have:

- `tip = "text"`: shown under the step.
- `where = "text"`: more about where it is, shown after the zone or dungeon ("Behind the bar in the Grim Guzzler"). For someone with no place in the data at all, it's the only location shown; without it, that step says "Location not known yet".
- `verified = { who = "name", when = "2026-12-12" }`: you checked it in game. Without it, the tip shows "Not yet confirmed".
- `done = { ... }`: how Worth Collecting knows the step is finished, so the guide moves on by itself.

## When a step is done

Without `done`, each step has its own check:

- buy, kill, loot: the item is in your bags or bank.
- quest: handed in.
- find: you target the NPC.
- emote: the NPC says or emotes anything in chat after.

`done` replaces those. Any one of its checks is enough:

| Check | Done when |
|---|---|
| `quest = questId` | That quest is handed in. |
| `item = itemId`, `count = n` | You have that many (1 without `count`) in your bags or bank. |
| `aura = spellId` | You have that buff or debuff. |
| `known = spellId` | You've learned that spell or recipe. |
| `target = true` | You target the step's NPC. A name or NPC ID instead of `true` means that NPC. |
| `heard = "words"` | The step's NPC says these words in chat (any case). `heard = true` means any line. `from = "name"` or an NPC ID listens to someone else. |
| `manual = true` | Never by itself: only Next moves on. |

Targeting and chat only count on the step the guide is on, so nothing that happens earlier skips you ahead. A step also counts as done once a later one is.

To get an NPC's exact words, open the guide, play the step, then open the debug report (Options, Debug report). Every line the guide's NPCs say is under "Recent events", marked `[heard]`, with the NPC's ID.

## Writing a tip

Plain words, one or two short sentences, saying what to do. No em-dashes. Say where something is, or what to watch for, not the story of how you found out.
