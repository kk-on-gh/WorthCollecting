local _, ns = ...

-- mirrors CHANGELOG.md, newest first. the game can't read that file
ns.CHANGELOG = {
	{
		version = "0.1-alpha2", date = "2026-12-17", shipped = true,
		sections = {
			{ heading = "Added", items = {
				"A Wowhead button under Guide Me gives you the item's Forever page link to copy into your browser.",
				"For note writers: /wcollect here shows your map and coordinates, ready to paste into a note. Notes can now place a step at exact coordinates, or send you to a spot with no NPC.",
			}},
			{ heading = "Changed", items = {
				"Worth Collecting has its own icon: a loot bag, on the minimap button, in the addon list and on the About page.",
			}},
		},
	},
	{
		version = "0.1-alpha", date = "2026-12-14", shipped = true,
		sections = {
			{ heading = "Added", items = {
				"Mounts, pets, toys and fun items, with what you have and what you're missing.",
				"Search, and filters by kind, by have or missing, and by how it's had: untick Buying it to see only what takes more than gold.",
				"Pick one to see how to get it, step by step, with where each step is. The main way is one you can actually do; the rest are listed under it.",
				"Toys and fun items show what they do and their flavor text, like their tooltip.",
				"Guide Me walks you through it in a small window: a waypoint to each step, Find to target, mark and ping who you need, and a button for an emote a step asks for.",
				"Guide Me moves on by itself when a step is done: the item is in your bags, the quest is handed in, you target who you were looking for, or they answer your emote in chat.",
				"Guide Me closes once you have what it was guiding you to, and says so in chat.",
				"Steps inside a dungeon or raid say which one, and Go and Guide Me's waypoints lead to its entrance.",
				"Crafted collectibles show how to make them: where to get the recipe, the profession and skill, and what it needs. Ones made from another item say which, and how many.",
				"Collectibles that only came from a promotion (the Collector's Edition pets) or are sold in the Shop (Pachimari and the newer Collector's Edition pets) say so and how they're had, and stay out of Missing and the counts until you have them.",
				"In Options, Guide: pick which marker Find puts on, or none, and whether it pings.",
				"Hand-written tips on top of the data for the Excitable Slime, Night Watchman's Torch and Cozy Sleeping Bag, marked \"Not yet confirmed\" until checked in game.",
				"No other addon needed: the item data comes from ForeverDB, built in.",
			}},
		},
	},
}
