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
- **Quests and maps:** the same, from the quest's link (`quest=7946`). Map numbers are in the notes that already use them, or ask.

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

Text goes in "quotes", and every line inside `{ }` ends with a comma.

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

Plain words, one or two short sentences, saying what to do. Say where something is, or what to watch for, not the story of how you found out.
