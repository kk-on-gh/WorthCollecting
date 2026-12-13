-- Curated notes, keyed by item ID. GPL-3.0 like the rest of the addon.
-- Only what the data can't say. Fields, done = { ... } and how to write a tip: see CONTRIBUTING.md.
-- A step or tip without verified = { who, when } shows as "not yet confirmed".
local _, ns = ...

ns.Notes = {
	[275682] = { -- Excitable Slime
		steps = {
			{ buy = 278265, tip = "Buy one first: the slime loses interest fast." },
			{ find = "Excitable Slime", map = 1458, tip = "They swim in the green canal. Stand on the bank, you can't dance in water." },
			{ action = "dance", target = "Excitable Slime", done = { heard = "wriggles in place" },
				tip = "Keep dancing until chat says it wriggles in place while facing you, then right-click it. The ! often doesn't show." },
			{ quest = 97583, tip = "Anyone nearby can take the quest once it wriggles." },
		},
		after = "Target your slime and /dance: it dances back.",
		sources = { "https://warcraft.wiki.gg/wiki/Excitable_Slime" },
	},

	[280612] = { -- Night Watchman's Torch
		kind = "key",
		steps = {
			{ find = "Night Watch Guard", map = 1431, tip = "A dead guard on the ground, at one of these spots. The quest starts from the body." },
		},
		after = "Lights a torch for 5 minutes. Use it in the Ruins of Ban'aethal on Zephras Isle for the Dawn Waker secret.",
	},

	[19450] = { -- A Jubling's Tiny Home
		steps = {
			{ buy = 11325, where = "Behind the bar in the Grim Guzzler" },
			{ quest = 7946, tip = "Morja is only there while the Darkmoon Faire is in town." },
		},
	},

	-- Collector's Edition (2004): the "Welcome!" quests were only offered to CE accounts,
	-- and the Panda Collar's caretakers have no spots
	[13582] = { source = "promo" }, -- Zergling Leash
	[13583] = { source = "promo" }, -- Panda Collar
	[13584] = { source = "promo" }, -- Diablo Stone
	-- newer copies of the CE pets, and Pachimari: no source in the data
	[281166] = { source = "promo" }, -- Panda Collar
	[281167] = { source = "promo" }, -- Zergling Leash
	[281168] = { source = "promo" }, -- Diablo Stone
	[280614] = { source = "promo" }, -- Pachimari

	[211527] = { -- Cozy Sleeping Bag
		kind = "keep",
		steps = {
			{ quest = 79976, tip = "The last of a trail of notes and hidden objects that starts in the Barrens (Horde) or Westfall (Alliance)." },
		},
		after = "Lost it? Rix Xizzix, Lost and Found in Booty Bay, sells another.",
	},
}
