-- Draft tuning. The integration must opt in before awarding XP.
return table.freeze({
    baseCost = 100,
    costPerLevel = 35,
    maxLevel = 500,
    awards = table.freeze({wave = 15, match = 40, victory = 60, boss = 35, quest = 25}),
})
