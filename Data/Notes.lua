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

	-- Collector's Edition (2004): the "Welcome!" quests were only offered to CE accounts
	[13582] = { source = "promo", how = "Only for accounts with the original 2004 Collector's Edition: a \"Welcome!\" quest lets each character pick one of the three. A newer version of all three comes with the Skyborne Epic Pack and other Forever editions.", sources = { "https://warcraft.wiki.gg/wiki/Zergling_Leash" } }, -- Zergling Leash
	[13583] = { source = "promo", how = "Only for accounts with the original 2004 Collector's Edition: a \"Welcome!\" quest lets each character pick one of the three. A newer version of all three comes with the Skyborne Epic Pack and other Forever editions.", sources = { "https://warcraft.wiki.gg/wiki/Panda_Collar" } }, -- Panda Collar
	[13584] = { source = "promo", how = "Only for accounts with the original 2004 Collector's Edition: a \"Welcome!\" quest lets each character pick one of the three. A newer version of all three comes with the Skyborne Epic Pack and other Forever editions.", sources = { "https://warcraft.wiki.gg/wiki/Diablo_Stone" } }, -- Diablo Stone
	-- the newer copies, and Pachimari
	[281166] = { source = "shop", verified = { who = "Malice", when = "2026-12-13" }, how = "Comes with the Skyborne Epic Pack, the Forever Collector's Edition or the Warcraft Forever Collection.", sources = { "https://warcraft.wiki.gg/wiki/Panda_Collar", "https://warcraft.wiki.gg/wiki/Skyborne_Epic_Pack" } }, -- Panda Collar
	[281167] = { source = "shop", verified = { who = "Malice", when = "2026-12-13" }, how = "Comes with the Skyborne Epic Pack, the Forever Collector's Edition or the Warcraft Forever Collection.", sources = { "https://warcraft.wiki.gg/wiki/Zergling_Leash", "https://warcraft.wiki.gg/wiki/Skyborne_Epic_Pack" } }, -- Zergling Leash
	[281168] = { source = "shop", verified = { who = "Malice", when = "2026-12-13" }, how = "Comes with the Skyborne Epic Pack, the Forever Collector's Edition or the Warcraft Forever Collection.", sources = { "https://warcraft.wiki.gg/wiki/Diablo_Stone", "https://warcraft.wiki.gg/wiki/Skyborne_Epic_Pack" } }, -- Diablo Stone
	[280614] = { source = "shop", verified = { who = "Malice", when = "2026-12-13" }, how = "Comes with the Skyborne Epic Pack, the Forever Collector's Edition or the Warcraft Forever Collection.", sources = { "https://warcraft.wiki.gg/wiki/Pachimari", "https://warcraft.wiki.gg/wiki/Skyborne_Epic_Pack" } }, -- Pachimari

	[211527] = { -- Cozy Sleeping Bag
		kind = "keep",
		steps = {
			{ quest = 79976, tip = "The last of a trail of notes and hidden objects that starts in the Barrens (Horde) or Westfall (Alliance)." },
		},
		after = "Lost it? Rix Xizzix, Lost and Found in Booty Bay, sells another.",
	},
}
