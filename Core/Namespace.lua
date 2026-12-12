local ADDON_NAME, ns = ...
WorthCollecting = ns
ns.name = ADDON_NAME

local FACTIONS = { Alliance = "A", Horde = "H" }
ns.FACTION_NAMES = { A = "Alliance", H = "Horde" }

function ns.PlayerFaction()
	return FACTIONS[UnitFactionGroup and UnitFactionGroup("player") or ""]
end

function ns.Print(msg)
	print("|cffd9a54aWorth Collecting|r: " .. msg)
end
