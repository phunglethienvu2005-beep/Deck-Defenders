local function goal(id, title, event, target, icon)
    return table.freeze({id = id, title = title, event = event, target = target, icon = icon,
        description = string.format("%s — %d", title, target)})
end

return table.freeze({
    daily = table.freeze({
        goal("kills", "Enemies defeated", "kills", 100),
        goal("matches", "Matches completed", "matches", 3),
        goal("wins", "Victories", "wins", 2),
        goal("placements", "Units placed", "placements", 10),
        goal("upgrades", "Units upgraded", "upgrades", 5),
        goal("summons", "Summons completed", "summons", 1),
    }),
    weekly = table.freeze({
        goal("kills", "Enemies defeated", "kills", 2000),
        goal("wins", "Victories", "wins", 15),
        goal("matches", "Matches completed", "matches", 30),
        goal("summons", "Summons completed", "summons", 10),
        goal("bosses", "Bosses defeated", "bosses", 5),
    }),
    achievements = table.freeze({
        goal("firstVictory", "First Victory", "wins", 1, "★"),
        goal("defender", "Defender", "kills", 1000, "◆"),
        goal("towerMaster", "Tower Master", "placements", 100, "▲"),
        goal("collector", "Collector", "owned", 11, "▦"),
        goal("mythicHunter", "Mythic Hunter", "mythic", 1, "✦"),
        goal("secretAwakening", "Secret Awakening", "allMightSecret", 1, "✧"),
        goal("veteran", "Veteran", "wins", 100, "✪"),
        goal("bossSlayer", "Boss Slayer", "bosses", 10, "⚔"),
    }),
    -- Proposed rewards only. The detached modules do not credit currency.
    rewards = table.freeze({
        daily = table.freeze({kills = 20, matches = 20, wins = 25, placements = 15, upgrades = 15, summons = 25}),
        weekly = table.freeze({kills = 100, wins = 125, matches = 125, summons = 150, bosses = 100}),
        achievements = table.freeze({firstVictory = 25, defender = 50, towerMaster = 50, collector = 100,
            mythicHunter = 50, secretAwakening = 100, veteran = 100, bossSlayer = 75}),
    }),
    attendance = table.freeze({10, 15, 20, 25, 30, 40, 60}),
})
