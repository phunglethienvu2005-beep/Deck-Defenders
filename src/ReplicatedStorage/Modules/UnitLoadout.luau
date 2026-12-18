local Loadout = {}

Loadout.slotCount = 6
Loadout.unlockedSlots = Loadout.slotCount
Loadout.starters = table.freeze({"IceHero", "CrimsonHero"})
Loadout.units = table.freeze({
    IceHero = table.freeze({rarity = "Rare", summonable = true, name = "Ice Hero", element = "Ice", price = 500, range = 22, damage = 30,
        attackRate = 1.2, skillDamage = 120, skillAoE = 12, skillSlow = 0.4, skillName = "Glacial Burst", placementLimit = 4}),
    CrimsonHero = table.freeze({rarity = "Rare", summonable = true, name = "Crimson Hero", element = "Fire", price = 800, range = 22, damage = 45,
        attackRate = 1.2, skillDamage = 112, skillAoE = 14, skillMult = 2.5, skillName = "Crimson Slash", placementLimit = 4}),
    Xiao = table.freeze({rarity = "Epic", summonable = true, name = "Xiao", element = "Wind", price = 700, range = 22, damage = 37,
        attackRate = 1.25, skillDamage = 110, skillAoE = 10, skillName = "Jade Plunge",
        skillVFX = "Xiao", studioOnly = true, placementLimit = 4}),
    D4C = table.freeze({rarity = "Epic", summonable = true, name = "D4C", element = "Space", price = 750, range = 23, damage = 35,
        attackRate = 1.35, skillDamage = 118, skillAoE = 9, skillName = "Rift Collision",
        skillVFX = "D4C", studioOnly = true, placementLimit = 4}),
    KingCrimson = table.freeze({rarity = "Legendary", summonable = true, name = "King Crimson", element = "Time", price = 800, range = 21, damage = 46,
        attackRate = 1.4, skillDamage = 132, skillAoE = 8, skillName = "Crimson Break",
        skillVFX = "KingCrimson", studioOnly = true, placementLimit = 4}),
    Flame = table.freeze({rarity = "Legendary", summonable = true, name = "Flame", element = "Fire", price = 800, range = 22, damage = 40,
        attackRate = 1.4, skillDamage = 120, skillAoE = 9, skillName = "Burning Fist",
        skillVFX = "Flame", studioOnly = true, placementLimit = 4}),
    Gojo = table.freeze({rarity = "Mythic", summonable = true, name = "Gojo Satoru", element = "Space", price = 900, range = 26, damage = 66,
        attackRate = 2.5, skillDamage = 140, skillAoE = 10, skillName = "Limitless Impact",
        evolvedSkillName = "Hollow Purple", skillUnlockLevel = 4, purpleLineWidth = 10,
        skillVFX = "Gojo", studioOnly = true, placementLimit = 4}),
    Broly = table.freeze({name = "Broly (LSSJ)", element = "Energy", rarity = "Legendary", summonable = true,
        price = 1000, range = 30, damage = 80, attackRate = 2.5, placementLimit = 4,
        skillName = "Electric Blast", skillVFX = "Broly", indicatorShape = "Line", lineWidth = 8,
        castDelay = 0.45, travel = 0.5, studioOnly = true}),
    Zuki = table.freeze({name = "Zuki", element = "Lightning", rarity = "Mythic", summonable = true,
        price = 1100, range = 25, damage = 95, attackRate = 6, minSPA = 6, placementLimit = 4,
        skillName = "Thunder God", skillVFX = "Zuki", skillAoE = 9,
        castDelay = 0.65, studioOnly = true}),
    AllMight = table.freeze({name = "All Might", element = "Power", rarity = "Secret", summonable = true,
        price = 1200, range = 28, damage = 110, attackRate = 8, minSPA = 8, placementLimit = 4,
        skillName = "Detroit Smash", skillVFX = "AllMight", skillAoE = 10,
        castDelay = 1.5, damageInterval = 0.5, damageTicks = 8, leap = true, studioOnly = true}),
    Shigeo = table.freeze({name = "Shigeo (Mob)", element = "Farm", role = "Farm", rarity = "Epic", summonable = true,
        price = 550, range = 10.2, placementLimit = 3, maxUpgrade = 4, studioOnly = true,
        upgradeCosts = table.freeze({1000, 1750, 2500, 3000}),
        farmIncome = table.freeze({240, 600, 1200, 2100, 3000}),
        indicatorShape = "Single"}),
})

function Loadout.upgradeCost(unitName, currentLevel)
    local stats = Loadout.units[unitName]
    if stats and stats.upgradeCosts then return stats.upgradeCosts[currentLevel + 1] end
    return math.floor((stats and stats.price or 500) * (0.8 + currentLevel * 0.45))
end

function Loadout.slots(encoded)
    local slots = if typeof(encoded) == "string" then string.split(encoded, "|") else {}
    for index, id in ipairs(slots) do
        if not Loadout.units[id] then slots[index] = "" end
    end
    return slots
end

function Loadout.contains(encoded, id)
    if not Loadout.units[id] then return false end
    local slots = Loadout.slots(encoded)
    for i = 1, Loadout.unlockedSlots do
        if slots[i] == id then return true end
    end
    return false
end

function Loadout.hasUnits(encoded)
    local slots = Loadout.slots(encoded)
    for i = 1, Loadout.unlockedSlots do
        if Loadout.units[slots[i]] then return true end
    end
    return false
end

function Loadout.change(slots, owned, action, id)
    if action == "UnequipAll" then
        if id ~= nil then return false, "InvalidRequest" end
        for i = 1, Loadout.unlockedSlots do slots[i] = "" end
        return true
    end
    if action ~= "Equip" and action ~= "Unequip" then return false, "InvalidRequest" end
    if typeof(id) ~= "string" or not Loadout.units[id] or not owned[id] then return false, "NotOwned" end
    local slot, firstEmpty
    for i = 1, Loadout.unlockedSlots do
        if slots[i] == id then slot = i end
        if not Loadout.units[slots[i]] and not firstEmpty then firstEmpty = i end
    end
    if action == "Unequip" then
        if not slot then return false, "NotEquipped" end
        slots[slot] = ""
        return true
    end
    if slot then return false, "AlreadyEquipped" end
    if not firstEmpty then return false, "LoadoutFull" end
    slots[firstEmpty] = id
    return true
end

return Loadout
