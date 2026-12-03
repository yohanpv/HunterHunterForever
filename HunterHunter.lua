local addonName = ...
local ADDON_ICON = "Interface\\AddOns\\HunterHunterForever\\Media\\HunterHunterLogo"
local ONBOARDING_VERSION = 24

-- French client: map family names to the English names used by the addon's tables.
local ForeverCompat = {
    families = {
        ["Ours"] = "Bear", ["Loup"] = "Wolf", ["Félin"] = "Cat", ["Sanglier"] = "Boar",
        ["Chauve-souris"] = "Bat", ["Charognard"] = "Carrion Bird", ["Crabe"] = "Crab",
        ["Crocilisque"] = "Crocolisk", ["Faucon-dragon"] = "Dragonhawk", ["Gorille"] = "Gorilla",
        ["Hyène"] = "Hyena", ["Chouette"] = "Owl", ["Raptor"] = "Raptor", ["Scorpide"] = "Scorpid",
        ["Serpent des vents"] = "Wind Serpent", ["Araignée"] = "Spider", ["Haut-trotteur"] = "Tallstrider",
        ["Tortue"] = "Turtle", ["Raie du Néant"] = "Nether Ray", ["Traqueur dimensionnel"] = "Warp Stalker",
        ["Ravageur"] = "Ravager", ["Sporoptère"] = "Sporebat", ["Serpent"] = "Serpent",
        ["Chien du Magma"] = "Core Hound", ["Renard"] = "Fox", ["Oiseau de proie"] = "Bird of Prey",
    },
}
-- WoW Forever: C_PetInfo.GetPetLoyalty returns a title, not necessarily a numeric level.
ForeverCompat.loyaltyLevels = {
    ["rebellious"] = 1, ["unruly"] = 2, ["submissive"] = 3, ["dependable"] = 4, ["faithful"] = 5, ["best friend"] = 6,
    ["rebelle"] = 1, ["indiscipliné"] = 2, ["soumis"] = 3, ["fiable"] = 4, ["fidèle"] = 5, ["meilleur ami"] = 6,
}
function ForeverCompat.LoyaltyLevel(loyalty)
    if type(loyalty) ~= "string" then return nil end
    local level = loyalty:match("(%d+)")
    if level then return level end
    local lower = loyalty:lower()
    for title, value in pairs(ForeverCompat.loyaltyLevels) do
        if lower:find(title, 1, true) then return tostring(value) end
    end
    return nil
end
-- French client: map pet ability names to the English names used by the addon's tables.
ForeverCompat.abilities = {
    -- Taken from the Forever client's pet spellbook
    ["Armure naturelle"] = "Natural Armor", ["Endurance supérieure"] = "Great Stamina",
    ["Griffe"] = "Claw", ["Grondement"] = "Growl",
    ["Résistance aux Arcanes"] = "Arcane Resistance", ["Résistance au Feu"] = "Fire Resistance",
    ["Résistance à la Nature"] = "Nature Resistance", ["Résistance au Givre"] = "Frost Resistance",
    ["Résistance à l'Ombre"] = "Shadow Resistance",
    -- Not verified on Forever
    ["Morsure"] = "Bite", ["Dérobade"] = "Cower", ["Plongeon"] = "Dive", ["Célérité"] = "Dash",
    ["Rôder"] = "Prowl", ["Hurlement furieux"] = "Furious Howl", ["Souffle de foudre"] = "Lightning Breath",
    ["Poison de scorpide"] = "Scorpid Poison", ["Bouclier de carapace"] = "Shell Shield",
}
-- French display: reverse tables (English name -> French name).
ForeverCompat.familyNamesFR = {}
for frenchName, englishName in pairs(ForeverCompat.families) do ForeverCompat.familyNamesFR[englishName] = frenchName end
ForeverCompat.abilityNamesFR = {}
for frenchName, englishName in pairs(ForeverCompat.abilities) do ForeverCompat.abilityNamesFR[englishName] = frenchName end
-- Language of the database records (creature names): only English and German versions exist.
function ForeverCompat.DataLanguage(language)
    return language == "deDE" and "deDE" or "enUS"
end

-- EllesmereUI: its pet frame replaces PetFrame, which it hides.
ForeverCompat.hookedPetFrames = {}
function ForeverCompat.GetPetAnchor()
    local euiPetFrame = _G.EllesmereUIUnitFrames_Pet
    if euiPetFrame then
        return euiPetFrame, true
    end
    return PetFrame, false
end
function ForeverCompat.RefreshPetAnchor(bars, onEnter, onLeave, onClick)
    local anchor, isEUI = ForeverCompat.GetPetAnchor()
    if not anchor then return end
    if not ForeverCompat.hookedPetFrames[anchor] then
        ForeverCompat.hookedPetFrames[anchor] = true
        anchor:HookScript("OnEnter", onEnter)
        anchor:HookScript("OnLeave", onLeave)
        anchor:HookScript("OnMouseDown", onClick or onEnter)
    end
    if ForeverCompat.currentPetAnchor ~= anchor then
        ForeverCompat.currentPetAnchor = anchor
        bars:ClearAllPoints()
        if isEUI then
            bars:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -2)
            bars:SetPoint("TOPRIGHT", anchor, "BOTTOMRIGHT", 0, -2)
        else
            bars:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 40, 9)
        end
        bars:SetFrameStrata(anchor:GetFrameStrata())
        bars:SetFrameLevel(anchor:GetFrameLevel() + 5)
    end
end
-- WoW Forever: some unit values are "secret" (addons may not use them in arithmetic or comparisons).
-- Plain() replaces them with nil, so the UI can show "-" instead of raising an error.
function ForeverCompat.Plain(...)
    local count = select("#", ...)
    local values = { ... }
    for index = 1, count do
        if HunterHunterForeverUI.IsSecret(values[index]) then
            values[index] = nil
        end
    end
    return unpack(values, 1, count)
end
-- A secret boolean cannot be tested (if, and, or, not): Flag() then returns the provided safe value.
function ForeverCompat.Flag(value, whenSecret)
    if HunterHunterForeverUI.IsSecret(value) then
        return whenSecret
    end
    return value
end
-- Option: do not show the pet and wild beast windows while in combat.
function ForeverCompat.HideForCombat()
    return HunterHunterForeverDB ~= nil and HunterHunterForeverDB.hideInCombat == true and InCombatLockdown() or false
end
function ForeverCompat.UnitCreatureFamily(unit)
    local family = ForeverCompat.Plain(UnitCreatureFamily(unit))
    return family and ForeverCompat.families[family] or family
end

-- WoW Forever: some pet APIs may be missing or fail depending on the client.
local function SafeCall(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, a, b, c, d = pcall(fn, ...)
    if ok then return a, b, c, d end
    return nil
end

local function GetLanguage()
    if HunterHunterForeverDB and HunterHunterForeverDB.language then
        return HunterHunterForeverDB.language
    end
    local clientLocale = GetLocale()
    if clientLocale == "deDE" or clientLocale == "frFR" then
        return clientLocale
    end
    return "enUS"
end

local function L(key)
    local language = GetLanguage()
    local locale = HunterHunterLocale[language] or HunterHunterLocale.enUS
    return locale[key] or HunterHunterLocale.enUS[key] or key
end

if HunterHunterTracking then HunterHunterTracking.localize = L end

local _, playerClass = UnitClass("player")
if playerClass ~= "HUNTER" then
    return
end

local HAPPINESS = {
    [1] = { key = "unhappy", value = 1, color = { 0.85, 0.15, 0.12 } },
    [2] = { key = "content", value = 2, color = { 0.95, 0.65, 0.10 } },
    [3] = { key = "happy", value = 3, color = { 0.15, 0.75, 0.25 } },
}

local FOOD_KEYS = {
    Meat = "meat", Fish = "fish", Cheese = "cheese", Bread = "bread",
    Fungus = "fungus", Fruit = "fruit", ["Raw Meat"] = "rawMeat", ["Raw Fish"] = "rawFish",
    Viande = "meat", Poisson = "fish", Fromage = "cheese", Pain = "bread", Champignon = "fungus",
    ["Viande crue"] = "rawMeat", ["Poisson cru"] = "rawFish",
}

local function TranslateFoodList(foodList)
    if not foodList or foodList == "" then
        return L("unknown")
    end
    local translated = {}
    for food in foodList:gmatch("[^,]+") do
        food = food:match("^%s*(.-)%s*$")
        table.insert(translated, FOOD_KEYS[food] and L(FOOD_KEYS[food]) or food)
    end
    return table.concat(translated, ", ")
end

local function TranslateZoneList(zoneList)
    if GetLanguage() == "enUS" or not zoneList then return zoneList or L("unknown") end
    local translated = {}
    for zone in zoneList:gmatch("[^;]+") do
        zone = zone:match("^%s*(.-)%s*$")
        local zoneNames = GetLanguage() == "frFR" and HunterHunterZoneNamesFR or HunterHunterZoneNamesDE
        table.insert(translated, (zoneNames and zoneNames[zone]) or zone)
    end
    return table.concat(translated, "; ")
end

local LOYALTY_COLORS = {
    [1] = { 0.85, 0.08, 0.08 },
    [2] = { 1.00, 0.30, 0.22 },
    [3] = { 1.00, 0.50, 0.08 },
    [4] = { 1.00, 0.82, 0.08 },
    [5] = { 0.55, 0.85, 0.18 },
    [6] = { 0.12, 0.72, 0.20 },
}

local PET_ROLES = {
    -- Petopia's TBC family categories: offense, defense and general.
    ["Bat"] = "Schaden", ["Fledermaus"] = "Schaden",
    ["Cat"] = "Schaden", ["Katze"] = "Schaden",
    ["Owl"] = "Schaden", ["Eule"] = "Schaden",
    ["Raptor"] = "Schaden",
    ["Ravager"] = "Schaden", ["Felshetzer"] = "Schaden",
    ["Spider"] = "Schaden", ["Spinne"] = "Schaden",
    ["Wind Serpent"] = "Schaden", ["Windnatter"] = "Schaden",

    ["Bear"] = "Tank", ["Baer"] = "Tank", ["B\195\164r"] = "Tank",
    ["Boar"] = "Tank", ["Eber"] = "Tank",
    ["Crab"] = "Tank", ["Krebs"] = "Tank",
    ["Crocolisk"] = "Tank", ["Krokilisk"] = "Tank",
    ["Gorilla"] = "Tank",
    ["Nether Ray"] = "Tank", ["Netherrochen"] = "Tank",
    ["Scorpid"] = "Tank", ["Skorpid"] = "Tank",
    ["Tallstrider"] = "Tank", ["Weitschreiter"] = "Tank",
    ["Turtle"] = "Tank", ["Schildkroete"] = "Tank", ["Schildkr\195\182te"] = "Tank",
    ["Warp Stalker"] = "Tank", ["Sphaerenjaeger"] = "Tank", ["Sph\195\164renj\195\164ger"] = "Tank",

    ["Carrion Bird"] = "Universal", ["Aasvogel"] = "Universal",
    ["Dragonhawk"] = "Universal", ["Drachenfalke"] = "Universal",
    ["Hyena"] = "Universal", ["Hyaene"] = "Universal", ["Hy\195\164ne"] = "Universal",
    ["Serpent"] = "Universal", ["Schlange"] = "Universal",
    ["Sporebat"] = "Universal", ["Sporensegler"] = "Universal",
    ["Wolf"] = "Universal",
}

local FAMILY_NAMES_EN = {
    ["Fledermaus"]="Bat", ["Bär"]="Bear", ["Eber"]="Boar", ["Aasvogel"]="Carrion Bird", ["Katze"]="Cat",
    ["Krebs"]="Crab", ["Krokilisk"]="Crocolisk", ["Drachenfalke"]="Dragonhawk", ["Gorilla"]="Gorilla",
    ["Hyäne"]="Hyena", ["Netherrochen"]="Nether Ray", ["Eule"]="Owl", ["Raptor"]="Raptor", ["Felshetzer"]="Ravager",
    ["Skorpid"]="Scorpid", ["Schlange"]="Serpent", ["Spinne"]="Spider", ["Sporensegler"]="Sporebat",
    ["Weitschreiter"]="Tallstrider", ["Schildkröte"]="Turtle", ["Sphärenjäger"]="Warp Stalker",
    ["Windnatter"]="Wind Serpent", ["Wolf"]="Wolf", ["Fuchs"]="Fox", ["Greifvogel"]="Bird of Prey",
    ["Kernhund"]="Core Hound",
}
local FAMILY_NAMES_DE = {
    Bat="Fledermaus", Bear="Bär", Boar="Eber", ["Carrion Bird"]="Aasvogel", Cat="Katze", Crab="Krebs",
    Crocolisk="Krokilisk", Dragonhawk="Drachenfalke", Gorilla="Gorilla", Hyena="Hyäne", ["Nether Ray"]="Netherrochen",
    Owl="Eule", Raptor="Raptor", Ravager="Felshetzer", Scorpid="Skorpid", Serpent="Schlange", Spider="Spinne",
    Sporebat="Sporensegler", Tallstrider="Weitschreiter", Turtle="Schildkröte", ["Warp Stalker"]="Sphärenjäger",
    ["Wind Serpent"]="Windnatter", Wolf="Wolf", Fox="Fuchs", ["Bird of Prey"]="Greifvogel", ["Core Hound"]="Kernhund",
}

local ROLE_KEYS = { Schaden = "damageRole", Tank = "tankRole", Universal = "universalRole" }

local function DisplayFamilyName(name)
    if GetLanguage() == "enUS" then
        return FAMILY_NAMES_EN[name] or name
    end
    if GetLanguage() == "frFR" then
        local englishName = FAMILY_NAMES_EN[name] or name
        return ForeverCompat.familyNamesFR[englishName] or englishName
    end
    return FAMILY_NAMES_DE[name] or name
end

local function DisplayRole(family)
    local role = PET_ROLES[family] or "Universal"
    return L(ROLE_KEYS[role] or "universalRole")
end

local CLASSIFICATIONS = {
    normal = { key = "normal", color = "ffffffff" }, rare = { key = "rare", color = "ff0070dd" },
    elite = { key = "elite", color = "ffffd100" }, rareelite = { key = "rareElite", color = "ffa335ee" },
    worldboss = { key = "boss", color = "ffff8000" },
}

local function ClassificationName(classification)
    return L(classification.key)
end

local ABILITY_MAX_RANKS = {
    ["Bite"] = 8, ["Biss"] = 8, ["Beißen"] = 8,
    ["Claw"] = 8, ["Klaue"] = 8,
    ["Cower"] = 6, ["Ducken"] = 6,
    ["Growl"] = 7, ["Knurren"] = 7,
    ["Dash"] = 3, ["Spurt"] = 3,
    ["Dive"] = 3, ["Sturzflug"] = 3,
    ["Prowl"] = 3, ["Schleichen"] = 3,
    ["Charge"] = 6, ["Sturmangriff"] = 6,
    ["Demoralizing Screech"] = 4, ["Scorpid Poison"] = 4, ["Skorpidgift"] = 4,
    ["Lightning Breath"] = 6, ["Blitzschlagatem"] = 6,
    ["Furious Howl"] = 4, ["Wutgeheul"] = 4,
    ["Thunderstomp"] = 4, ["Donnerstampfer"] = 4,
    ["Lava Breath"] = 2,
    ["Dismember"] = 5, ["Dust Cloud"] = 5, ["Mine!"] = 5, ["Pinch"] = 5,
    ["Savage Rend"] = 5, ["Swipe"] = 5, ["Tendon Rip"] = 5, ["Web"] = 5,
    ["Trickster's Dance"] = 1,
    ["Shell Shield"] = 1, ["Panzerschild"] = 1,
    ["Arcane Resistance"] = 4, ["Arkanwiderstand"] = 4,
    ["Fire Resistance"] = 4, ["Feuerwiderstand"] = 4,
    ["Frost Resistance"] = 4, ["Frostwiderstand"] = 4,
    ["Great Stamina"] = 10, ["Gro\195\159e Ausdauer"] = 10,
    ["Natural Armor"] = 10, ["Nat\195\188rliche R\195\188stung"] = 10,
    ["Nature Resistance"] = 4, ["Naturwiderstand"] = 4,
    ["Shadow Resistance"] = 4, ["Schattenwiderstand"] = 4,
}

local TRAINER_ABILITIES = {
    "Growl", "Great Stamina", "Natural Armor", "Arcane Resistance", "Fire Resistance",
    "Nature Resistance", "Frost Resistance", "Shadow Resistance",
}

local TRAINER_ABILITIES_DE = {
    "Knurren", "Gro\195\159e Ausdauer", "Nat\195\188rliche R\195\188stung", "Arkanwiderstand", "Feuerwiderstand",
    "Naturwiderstand", "Frostwiderstand", "Schattenwiderstand",
}

local TRAINER_NAMES = {
    Growl = true, Knurren = true,
    ["Great Stamina"] = true, ["Gro\195\159e Ausdauer"] = true,
    ["Natural Armor"] = true, ["Nat\195\188rliche R\195\188stung"] = true,
    ["Arcane Resistance"] = true, Arkanwiderstand = true,
    ["Fire Resistance"] = true, Feuerwiderstand = true,
    ["Nature Resistance"] = true, Naturwiderstand = true,
    ["Frost Resistance"] = true, Frostwiderstand = true,
    ["Shadow Resistance"] = true, Schattenwiderstand = true,
}

local ABILITY_LEVELS = {
    Bite = { 1, 8, 16, 24, 32, 40, 48, 56, 64 }, Biss = { 1, 8, 16, 24, 32, 40, 48, 56, 64 }, ["Beißen"] = { 1, 8, 16, 24, 32, 40, 48, 56, 64 },
    Claw = { 1, 8, 16, 24, 32, 40, 48, 56, 64 }, Klaue = { 1, 8, 16, 24, 32, 40, 48, 56, 64 },
    Cower = { 5, 15, 25, 35, 45, 55, 65 }, Ducken = { 5, 15, 25, 35, 45, 55, 65 },
    Growl = { 1, 10, 20, 30, 40, 50, 60, 70 }, Knurren = { 1, 10, 20, 30, 40, 50, 60, 70 },
    Dash = { 30, 40, 50 }, Spurt = { 30, 40, 50 }, Dive = { 30, 40, 50 }, Sturzflug = { 30, 40, 50 },
    Prowl = { 30, 40, 50 }, Schleichen = { 30, 40, 50 },
    Charge = { 1, 12, 24, 36, 48, 60 }, Sturmangriff = { 1, 12, 24, 36, 48, 60 },
    ["Demoralizing Screech"] = { 8, 24, 48, 56 },
    Dismember = { 12, 24, 36, 48, 60 }, ["Dust Cloud"] = { 12, 24, 36, 48, 60 },
    ["Mine!"] = { 10, 20, 30, 40, 50 }, Pinch = { 12, 24, 36, 48, 60 },
    ["Savage Rend"] = { 12, 24, 36, 48, 60 }, Swipe = { 12, 24, 36, 48, 60 },
    ["Tendon Rip"] = { 12, 24, 36, 48, 60 }, Web = { 12, 24, 36, 48, 60 },
    ["Trickster's Dance"] = { 20 },
    ["Lava Breath"] = { 48, 48 },
    ["Lightning Breath"] = { 1, 12, 24, 36, 48, 60 }, Blitzschlagatem = { 1, 12, 24, 36, 48, 60 },
    ["Great Stamina"] = { 1, 12, 18, 24, 30, 36, 42, 48, 54, 60 },
    ["Gro\195\159e Ausdauer"] = { 1, 12, 18, 24, 30, 36, 42, 48, 54, 60 },
    ["Natural Armor"] = { 1, 12, 18, 24, 30, 36, 42, 48, 54, 60 },
    ["Nat\195\188rliche R\195\188stung"] = { 1, 12, 18, 24, 30, 36, 42, 48, 54, 60 },
    ["Arcane Resistance"] = { 20, 30, 40, 50 }, Arkanwiderstand = { 20, 30, 40, 50 },
    ["Fire Resistance"] = { 20, 30, 40, 50 }, Feuerwiderstand = { 20, 30, 40, 50 },
    ["Nature Resistance"] = { 20, 30, 40, 50 }, Naturwiderstand = { 20, 30, 40, 50 },
    ["Frost Resistance"] = { 20, 30, 40, 50 }, Frostwiderstand = { 20, 30, 40, 50 },
    ["Shadow Resistance"] = { 20, 30, 40, 40 }, Schattenwiderstand = { 20, 30, 40, 40 },
    Avoidance = { 30, 60 }, Vermeidung = { 30, 60 },
    ["Cobra Reflexes"] = { 30 }, Kobrareflexe = { 30 },
}

local ABILITY_COSTS = {
    Bite = { 1, 4, 7, 10, 13, 17, 21, 25, 29 }, Biss = { 1, 4, 7, 10, 13, 17, 21, 25, 29 }, ["Beißen"] = { 1, 4, 7, 10, 13, 17, 21, 25, 29 },
    Claw = { 1, 4, 7, 10, 13, 17, 21, 25, 29 }, Klaue = { 1, 4, 7, 10, 13, 17, 21, 25, 29 },
    Cower = { 8, 10, 12, 14, 16, 18, 21 }, Ducken = { 8, 10, 12, 14, 16, 18, 21 },
    Growl = { 0, 0, 0, 0, 0, 0, 0, 0 }, Knurren = { 0, 0, 0, 0, 0, 0, 0, 0 },
    Dash = { 15, 20, 25 }, Spurt = { 15, 20, 25 },
    Dive = { 15, 20, 25 }, Sturzflug = { 15, 20, 25 },
    Prowl = { 15, 20, 25 }, Schleichen = { 15, 20, 25 },
    ["Great Stamina"] = { 5, 10, 15, 25, 50, 75, 100, 125, 150, 185 },
    ["Gro\195\159e Ausdauer"] = { 5, 10, 15, 25, 50, 75, 100, 125, 150, 185 },
    ["Natural Armor"] = { 1, 5, 10, 15, 25, 50, 75, 100, 125, 150 },
    ["Nat\195\188rliche R\195\188stung"] = { 1, 5, 10, 15, 25, 50, 75, 100, 125, 150 },
    ["Arcane Resistance"] = { 5, 15, 45, 90 }, Arkanwiderstand = { 5, 15, 45, 90 },
    ["Fire Resistance"] = { 5, 15, 45, 90 }, Feuerwiderstand = { 5, 15, 45, 90 },
    ["Nature Resistance"] = { 5, 15, 45, 90 }, Naturwiderstand = { 5, 15, 45, 90 },
    ["Frost Resistance"] = { 5, 15, 45, 90 }, Frostwiderstand = { 5, 15, 45, 90 },
    ["Shadow Resistance"] = { 5, 15, 45, 90 }, Schattenwiderstand = { 5, 15, 45, 90 },
    Avoidance = { 15, 25 }, Vermeidung = { 15, 25 },
    ["Cobra Reflexes"] = { 15 }, Kobrareflexe = { 15 },
}

for _, definition in pairs(HunterHunterAbilityLibraryRanks or {}) do
    local ability = definition.ability
    ABILITY_LEVELS[ability] = ABILITY_LEVELS[ability] or {}
    ABILITY_COSTS[ability] = ABILITY_COSTS[ability] or {}
    ABILITY_LEVELS[ability][definition.rank] = definition.level
    ABILITY_COSTS[ability][definition.rank] = definition.cost
end

local CanonicalAbilityName
local NormalizeAbilityName
local WILD_SOURCE_FAMILIES = {
    Bite = "Wölfe, Spinnen, Katzen, Raptoren, Krokilisken u. a.", Biss = "Wölfe, Spinnen, Katzen, Raptoren, Krokilisken u. a.", ["Beißen"] = "Wölfe, Spinnen, Katzen, Raptoren, Krokilisken u. a.",
    Claw = "Katzen, Bären, Eulen, Krebse und Skorpide", Klaue = "Katzen, Bären, Eulen, Krebse und Skorpide",
    Cower = "Katzen, Fledermäuse und Weitschreiter", Ducken = "Katzen, Fledermäuse und Weitschreiter",
    Dash = "Katzen, Wölfe, Hyänen, Raptoren und Felshetzer", Spurt = "Katzen, Wölfe, Hyänen, Raptoren und Felshetzer",
    Dive = "Fledermäuse, Eulen, Aasvögel und Windnattern", Sturzflug = "Fledermäuse, Eulen, Aasvögel und Windnattern",
    Prowl = "Katzen", Schleichen = "Katzen",
    Charge = "Eber", Sturmangriff = "Eber",
    Screech = "Fledermäuse, Eulen und Aasvögel", Kreischen = "Fledermäuse, Eulen und Aasvögel",
    ["Scorpid Poison"] = "Skorpide", Skorpidgift = "Skorpide",
    ["Lightning Breath"] = "Windnattern", Blitzschlagatem = "Windnattern",
    ["Furious Howl"] = "Wölfe", Wutgeheul = "Wölfe",
    Thunderstomp = "Gorillas", Gore = "Eber und Felshetzer", ["Aufspie\195\159en"] = "Eber und Felshetzer",
    ["Fire Breath"] = "Drachenfalken", Feueratem = "Drachenfalken",
    ["Poison Spit"] = "Schlangen", ["Gift spucken"] = "Schlangen",
    Warp = "Sphärenjäger", ["Sph\195\164renverschiebung"] = "Sphärenjäger",
    ["Shell Shield"] = "Schildkröten", Panzerschild = "Schildkröten",
}

local WILD_SOURCE_FAMILY_KEYS = {
    Bite={"Wolf","Spider","Cat","Raptor","Crocolisk"}, Claw={"Cat","Bear","Owl","Crab","Scorpid"},
    Cower={"Cat","Bat","Tallstrider"}, Dash={"Cat","Wolf","Hyena","Raptor","Ravager"},
    Dive={"Bat","Owl","Carrion Bird","Wind Serpent"}, Prowl={"Cat"}, Charge={"Boar"},
    Screech={"Bat","Owl","Carrion Bird"}, ["Scorpid Poison"]={"Scorpid"}, ["Lightning Breath"]={"Wind Serpent"},
    ["Furious Howl"]={"Wolf"}, Thunderstomp={"Gorilla"}, Gore={"Boar","Ravager"},
    ["Fire Breath"]={"Dragonhawk"}, ["Poison Spit"]={"Serpent"}, Warp={"Warp Stalker"}, ["Shell Shield"]={"Turtle"},
    ["Demoralizing Screech"]={"Carrion Bird"}, Dismember={"Crocolisk"}, ["Dust Cloud"]={"Tallstrider"},
    ["Lava Breath"]={"Core Hound"}, ["Mine!"]={"Bird of Prey"}, Pinch={"Crab"}, ["Savage Rend"]={"Raptor"},
    Swipe={"Bear"}, ["Tendon Rip"]={"Hyena"}, ["Trickster's Dance"]={"Fox"}, Web={"Spider"},
}

local function GetAbilityFamilyList(name)
    local families = WILD_SOURCE_FAMILY_KEYS[CanonicalAbilityName(name)]
    if not families then return WILD_SOURCE_FAMILIES[name] end
    local display = {}
    for _, family in ipairs(families) do table.insert(display, DisplayFamilyName(family)) end
    return table.concat(display, ", ")
end

local ABILITY_DESCRIPTIONS = {
    Bite = "Verursacht Nahkampfschaden.", Biss = "Verursacht Nahkampfschaden.", ["Beißen"] = "Verursacht Nahkampfschaden.",
    Claw = "Verursacht schnellen Nahkampfschaden.", Klaue = "Verursacht schnellen Nahkampfschaden.",
    Cower = "Verringert die Bedrohung des Begleiters.", Ducken = "Verringert die Bedrohung des Begleiters.",
    Growl = "Erhöht die Bedrohung gegen das Ziel.", Knurren = "Erhöht die Bedrohung gegen das Ziel.",
    Dash = "Erhöht vorübergehend die Bewegungsgeschwindigkeit.", Spurt = "Erhöht vorübergehend die Bewegungsgeschwindigkeit.",
    Dive = "Erhöht vorübergehend die Fluggeschwindigkeit.", Sturzflug = "Erhöht vorübergehend die Fluggeschwindigkeit.",
    Prowl = "Versetzt den Begleiter in Verstohlenheit.", Schleichen = "Versetzt den Begleiter in Verstohlenheit.",
    ["Great Stamina"] = "Erhöht die Ausdauer des Begleiters.", ["Gro\195\159e Ausdauer"] = "Erhöht die Ausdauer des Begleiters.",
    ["Natural Armor"] = "Erhöht die Rüstung des Begleiters.", ["Nat\195\188rliche R\195\188stung"] = "Erhöht die Rüstung des Begleiters.",
    Avoidance = "Verringert erlittenen Flächenschaden.", Vermeidung = "Verringert erlittenen Flächenschaden.",
    ["Cobra Reflexes"] = "Erhöht das Angriffstempo bei verringertem Trefferschaden.", Kobrareflexe = "Erhöht das Angriffstempo bei verringertem Trefferschaden.",
    Gift = "Vergiftet das Ziel. Diese Wildtierfähigkeit wird beim Zähmen nicht übernommen.",
    Charge="Stürmt auf den Gegner zu, hält ihn kurz fest und verstärkt den nächsten Angriff.", Screech="Verursacht Schaden und verringert die Nahkampfangriffskraft von Gegnern.",
    ["Scorpid Poison"]="Vergiftet den Gegner mit einem stapelbaren Schaden-über-Zeit-Effekt.", ["Lightning Breath"]="Atmet Blitze auf den Gegner.",
    ["Furious Howl"]="Erhöht den körperlichen Schaden naher Gruppenmitglieder.", Thunderstomp="Verursacht Schaden und Bedrohung bei nahen Gegnern.",
    Gore="Spießt den Gegner auf und kann doppelten Schaden verursachen.", ["Fire Breath"]="Atmet Feuer in einem Kegel vor dem Begleiter.",
    ["Poison Spit"]="Spuckt Gift auf den Gegner.", Warp="Teleportiert den Begleiter zu seinem Ziel.", ["Shell Shield"]="Verringert für kurze Zeit den erlittenen Schaden.",
    ["Arcane Resistance"]="Erhöht den Arkanwiderstand.", ["Fire Resistance"]="Erhöht den Feuerwiderstand.",
    ["Nature Resistance"]="Erhöht den Naturwiderstand.", ["Frost Resistance"]="Erhöht den Frostwiderstand.",
    ["Shadow Resistance"]="Erhöht den Schattenwiderstand.",
}
local ABILITY_DESCRIPTIONS_EN = {
    Bite="Bites the enemy, causing damage.", Claw="Claws the enemy, causing damage.", Cower="Reduces the pet's threat.",
    Growl="Taunts the target and increases threat.", Dash="Temporarily increases movement speed.", Dive="Temporarily increases movement speed.",
    Prowl="Puts the pet into stealth.", ["Great Stamina"]="Increases the pet's stamina.", ["Natural Armor"]="Increases the pet's armor.",
    Avoidance="Reduces damage taken from area attacks.", ["Cobra Reflexes"]="Increases attack speed but reduces damage per hit.",
    Gift="Poisons the target. This wild ability is not retained when tamed.",
    Charge="Charges the enemy, briefly immobilizing it and empowering the next attack.", Screech="Damages enemies and reduces their melee attack power.",
    ["Scorpid Poison"]="Poisons the enemy with a stacking damage-over-time effect.", ["Lightning Breath"]="Breathes lightning at the enemy.",
    ["Furious Howl"]="Increases the physical damage of nearby party members.", Thunderstomp="Damages and threatens nearby enemies.",
    Gore="Gores the enemy and can deal double damage.", ["Fire Breath"]="Breathes fire in a cone in front of the pet.",
    ["Poison Spit"]="Spits poison at the enemy.", Warp="Teleports the pet to its target.", ["Shell Shield"]="Reduces damage taken for a short time.",
    ["Arcane Resistance"]="Increases Arcane resistance.", ["Fire Resistance"]="Increases Fire resistance.",
    ["Nature Resistance"]="Increases Nature resistance.", ["Frost Resistance"]="Increases Frost resistance.",
    ["Shadow Resistance"]="Increases Shadow resistance.",
}

local function GetAbilityDescription(data)
    local clientLanguage = (GetLocale() == "deDE" or GetLocale() == "frFR") and GetLocale() or "enUS"
    local getSpellDescription = GetSpellDescription or (C_Spell and C_Spell.GetSpellDescription)
    if GetLanguage() == clientLanguage and data.spellID and getSpellDescription then
        local description = ForeverCompat.Plain(getSpellDescription(data.spellID))
        if description and description ~= "" then return description end
    end
    local canonical = CanonicalAbilityName(data.name)
    if GetLanguage() ~= "deDE" then
        return ABILITY_DESCRIPTIONS_EN[canonical]
    end
    return ABILITY_DESCRIPTIONS[data.name] or ABILITY_DESCRIPTIONS[canonical]
end

local FAMILY_ABILITIES = {
    ["Bat"] = { "Bite", "Cower", "Growl", "Dive", "Screech" },
    ["Fledermaus"] = { "Beißen", "Ducken", "Knurren", "Sturzflug", "Kreischen" },
    ["Bear"] = { "Bite", "Claw", "Cower", "Growl" },
    ["Baer"] = { "Beißen", "Klaue", "Ducken", "Knurren" },
    ["B\195\164r"] = { "Beißen", "Klaue", "Ducken", "Knurren" },
    ["Boar"] = { "Bite", "Cower", "Growl", "Charge", "Gore" },
    ["Eber"] = { "Beißen", "Ducken", "Knurren", "Sturmangriff", "Aufspie\195\159en" },
    ["Carrion Bird"] = { "Bite", "Claw", "Cower", "Growl", "Dive", "Screech" },
    ["Aasvogel"] = { "Beißen", "Klaue", "Ducken", "Knurren", "Sturzflug", "Kreischen" },
    ["Cat"] = { "Bite", "Claw", "Cower", "Growl", "Dash", "Prowl" },
    ["Katze"] = { "Beißen", "Klaue", "Ducken", "Knurren", "Spurt", "Schleichen" },
    ["Crab"] = { "Claw", "Cower", "Growl" },
    ["Krebs"] = { "Klaue", "Ducken", "Knurren" },
    ["Crocolisk"] = { "Bite", "Cower", "Growl" },
    ["Krokilisk"] = { "Beißen", "Ducken", "Knurren" },
    ["Dragonhawk"] = { "Bite", "Cower", "Growl", "Dive", "Fire Breath" },
    ["Drachenfalke"] = { "Beißen", "Ducken", "Knurren", "Sturzflug", "Feueratem" },
    ["Gorilla"] = { "Bite", "Cower", "Growl", "Thunderstomp" },
    ["Hyena"] = { "Bite", "Cower", "Growl", "Dash" },
    ["Hyaene"] = { "Beißen", "Ducken", "Knurren", "Spurt" },
    ["Hy\195\164ne"] = { "Beißen", "Ducken", "Knurren", "Spurt" },
    ["Nether Ray"] = { "Bite", "Cower", "Growl", "Dive" },
    ["Netherrochen"] = { "Beißen", "Ducken", "Knurren", "Sturzflug" },
    ["Owl"] = { "Claw", "Cower", "Growl", "Dive", "Screech" },
    ["Eule"] = { "Klaue", "Ducken", "Knurren", "Sturzflug", "Kreischen" },
    ["Raptor"] = { "Bite", "Claw", "Cower", "Growl", "Dash" },
    ["Ravager"] = { "Bite", "Cower", "Growl", "Dash", "Gore" },
    ["Felshetzer"] = { "Beißen", "Ducken", "Knurren", "Spurt", "Aufspie\195\159en" },
    ["Scorpid"] = { "Claw", "Cower", "Growl", "Scorpid Poison" },
    ["Skorpid"] = { "Klaue", "Ducken", "Knurren", "Skorpidgift" },
    ["Serpent"] = { "Bite", "Cower", "Growl", "Poison Spit" },
    ["Schlange"] = { "Beißen", "Ducken", "Knurren", "Gift spucken" },
    ["Spider"] = { "Bite", "Cower", "Growl" },
    ["Spinne"] = { "Beißen", "Ducken", "Knurren" },
    ["Sporebat"] = { "Bite", "Cower", "Growl", "Dive" },
    ["Sporensegler"] = { "Beißen", "Ducken", "Knurren", "Sturzflug" },
    ["Tallstrider"] = { "Bite", "Cower", "Growl", "Dash" },
    ["Weitschreiter"] = { "Beißen", "Ducken", "Knurren", "Spurt" },
    ["Turtle"] = { "Bite", "Cower", "Growl", "Shell Shield" },
    ["Schildkroete"] = { "Beißen", "Ducken", "Knurren", "Panzerschild" },
    ["Schildkr\195\182te"] = { "Beißen", "Ducken", "Knurren", "Panzerschild" },
    ["Warp Stalker"] = { "Bite", "Cower", "Growl", "Warp" },
    ["Sphaerenjaeger"] = { "Beißen", "Ducken", "Knurren", "Sph\195\164renverschiebung" },
    ["Sph\195\164renj\195\164ger"] = { "Beißen", "Ducken", "Knurren", "Sph\195\164renverschiebung" },
    ["Wind Serpent"] = { "Bite", "Cower", "Growl", "Dive", "Lightning Breath" },
    ["Windnatter"] = { "Beißen", "Ducken", "Knurren", "Sturzflug", "Blitzschlagatem" },
    ["Wolf"] = { "Bite", "Cower", "Growl", "Dash", "Furious Howl" },
    ["Bird of Prey"] = { "Claw", "Cower", "Growl", "Dive", "Mine!" },
    ["Greifvogel"] = { "Klaue", "Ducken", "Knurren", "Sturzflug", "Meins!" },
    ["Core Hound"] = { "Bite", "Cower", "Growl", "Lava Breath" },
    ["Kernhund"] = { "Beißen", "Ducken", "Knurren", "Lavaatem" },
    ["Fox"] = { "Bite", "Cower", "Growl", "Dash", "Trickster's Dance" },
    ["Fuchs"] = { "Beißen", "Ducken", "Knurren", "Spurt", "Trickstertanz" },
}

-- Forever replaces and expands several original family ability sets.
FAMILY_ABILITIES["Bear"] = { "Bite", "Claw", "Cower", "Growl", "Dash", "Swipe" }
FAMILY_ABILITIES["Boar"] = { "Bite", "Cower", "Growl", "Charge", "Dash" }
FAMILY_ABILITIES["Carrion Bird"] = { "Bite", "Claw", "Cower", "Growl", "Dive", "Demoralizing Screech" }
FAMILY_ABILITIES["Crab"] = { "Claw", "Cower", "Growl", "Dash", "Pinch", "Shell Shield" }
FAMILY_ABILITIES["Crocolisk"] = { "Bite", "Claw", "Cower", "Growl", "Dash", "Dismember" }
FAMILY_ABILITIES["Hyena"] = { "Bite", "Cower", "Growl", "Dash", "Tendon Rip" }
FAMILY_ABILITIES["Raptor"] = { "Bite", "Claw", "Cower", "Growl", "Dash", "Savage Rend" }
FAMILY_ABILITIES["Scorpid"] = { "Claw", "Cower", "Growl", "Dash", "Scorpid Poison" }
FAMILY_ABILITIES["Spider"] = { "Bite", "Cower", "Growl", "Dash", "Web" }
FAMILY_ABILITIES["Tallstrider"] = { "Bite", "Cower", "Growl", "Dash", "Dust Cloud" }
FAMILY_ABILITIES["Turtle"] = { "Bite", "Cower", "Growl", "Dash", "Shell Shield" }
FAMILY_ABILITIES["Gorilla"] = { "Bite", "Cower", "Growl", "Dash", "Thunderstomp" }
FAMILY_ABILITIES["Bär"] = { "Beißen", "Klaue", "Ducken", "Knurren", "Spurt", "Prankenhieb" }
FAMILY_ABILITIES["Eber"] = { "Beißen", "Ducken", "Knurren", "Sturmangriff", "Spurt" }
FAMILY_ABILITIES["Aasvogel"] = { "Beißen", "Klaue", "Ducken", "Knurren", "Sturzflug", "Demoralisierendes Kreischen" }
FAMILY_ABILITIES["Krebs"] = { "Klaue", "Ducken", "Knurren", "Spurt", "Kneifen", "Panzerschild" }
FAMILY_ABILITIES["Krokilisk"] = { "Beißen", "Klaue", "Ducken", "Knurren", "Spurt", "Zerfleischen" }
FAMILY_ABILITIES["Hyäne"] = { "Beißen", "Ducken", "Knurren", "Spurt", "Sehnenriss" }
FAMILY_ABILITIES["Spinne"] = { "Beißen", "Ducken", "Knurren", "Spurt", "Netz" }
FAMILY_ABILITIES["Weitschreiter"] = { "Beißen", "Ducken", "Knurren", "Spurt", "Staubwolke" }
FAMILY_ABILITIES["Schildkröte"] = { "Beißen", "Ducken", "Knurren", "Spurt", "Panzerschild" }

local ABILITY_ICONS = {
    Bite = "Interface\\Icons\\Ability_Druid_FerociousBite", Biss = "Interface\\Icons\\Ability_Druid_FerociousBite", ["Beißen"] = "Interface\\Icons\\Ability_Druid_FerociousBite",
    Claw = "Interface\\Icons\\Ability_Druid_Rake", Klaue = "Interface\\Icons\\Ability_Druid_Rake",
    Cower = "Interface\\Icons\\Ability_Druid_Cower", Ducken = "Interface\\Icons\\Ability_Druid_Cower",
    Growl = "Interface\\Icons\\Ability_Physical_Taunt", Knurren = "Interface\\Icons\\Ability_Physical_Taunt",
    Dash = "Interface\\Icons\\Ability_Druid_Dash", Spurt = "Interface\\Icons\\Ability_Druid_Dash",
    Prowl = "Interface\\Icons\\Ability_Druid_SupriseAttack", Schleichen = "Interface\\Icons\\Ability_Druid_SupriseAttack",
    Dive = "Interface\\Icons\\Spell_Shadow_BurningSpirit", Sturzflug = "Interface\\Icons\\Spell_Shadow_BurningSpirit",
    Charge = "Interface\\Icons\\Ability_Hunter_Pet_Boar", Sturmangriff = "Interface\\Icons\\Ability_Hunter_Pet_Boar",
    Screech = "Interface\\Icons\\Ability_Hunter_Pet_Bat", Kreischen = "Interface\\Icons\\Ability_Hunter_Pet_Bat",
    ["Scorpid Poison"] = "Interface\\Icons\\Ability_PoisonSting", Skorpidgift = "Interface\\Icons\\Ability_PoisonSting",
    ["Lightning Breath"] = "Interface\\Icons\\Spell_Nature_Lightning", Blitzschlagatem = "Interface\\Icons\\Spell_Nature_Lightning",
    ["Lava Breath"] = "Interface\\Icons\\Spell_Fire_WindsOfWoe",
    ["Furious Howl"] = "Interface\\Icons\\Ability_Hunter_Pet_Wolf", Wutgeheul = "Interface\\Icons\\Ability_Hunter_Pet_Wolf",
    Thunderstomp = "Interface\\Icons\\Ability_Hunter_Pet_Gorilla",
    ["Demoralizing Screech"] = "Interface\\Icons\\Ability_Hunter_Pet_Bat",
    Dismember = "Interface\\Icons\\Ability_Hunter_Pet_Crocolisk",
    ["Dust Cloud"] = "Interface\\Icons\\Spell_Nature_Sleep",
    ["Mine!"] = "Interface\\Icons\\Spell_Nature_NaturesWrath",
    Pinch = "Interface\\Icons\\Ability_Hunter_Pet_Crab",
    ["Savage Rend"] = "Interface\\Icons\\Ability_Hunter_Pet_Raptor",
    Swipe = "Interface\\Icons\\INV_Misc_MonsterClaw_03",
    ["Tendon Rip"] = "Interface\\Icons\\Ability_Hunter_Pet_Hyena",
    ["Trickster's Dance"] = "Interface\\Icons\\Ability_Hunter_AspectOfTheFox",
    Web = "Interface\\Icons\\Spell_Nature_Web",
    Gore = "Interface\\Icons\\INV_Weapon_ShortBlade_28", ["Aufspie\195\159en"] = "Interface\\Icons\\INV_Weapon_ShortBlade_28",
    ["Fire Breath"] = "Interface\\Icons\\Spell_Fire_Burnout", Feueratem = "Interface\\Icons\\Spell_Fire_Burnout",
    ["Poison Spit"] = "Interface\\Icons\\Spell_Nature_CorrosiveBreath", ["Gift spucken"] = "Interface\\Icons\\Spell_Nature_CorrosiveBreath",
    Warp = "Interface\\Icons\\Spell_Arcane_Arcane04", ["Sph\195\164renverschiebung"] = "Interface\\Icons\\Spell_Arcane_Arcane04",
    ["Shell Shield"] = "Interface\\Icons\\Ability_Hunter_Pet_Turtle", Panzerschild = "Interface\\Icons\\Ability_Hunter_Pet_Turtle",
    ["Great Stamina"] = "Interface\\Icons\\Spell_Nature_UnyeildingStamina", ["Gro\195\159e Ausdauer"] = "Interface\\Icons\\Spell_Nature_UnyeildingStamina",
    ["Natural Armor"] = "Interface\\Icons\\Spell_Nature_SpiritArmor", ["Nat\195\188rliche R\195\188stung"] = "Interface\\Icons\\Spell_Nature_SpiritArmor",
    ["Arcane Resistance"] = "Interface\\Icons\\Spell_Nature_StarFall", Arkanwiderstand = "Interface\\Icons\\Spell_Nature_StarFall",
    ["Fire Resistance"] = "Interface\\Icons\\Spell_Fire_FireArmor", Feuerwiderstand = "Interface\\Icons\\Spell_Fire_FireArmor",
    ["Nature Resistance"] = "Interface\\Icons\\Spell_Nature_ResistNature", Naturwiderstand = "Interface\\Icons\\Spell_Nature_ResistNature",
    ["Frost Resistance"] = "Interface\\Icons\\Spell_Frost_FrostWard", Frostwiderstand = "Interface\\Icons\\Spell_Frost_FrostWard",
    ["Shadow Resistance"] = "Interface\\Icons\\Spell_Shadow_AntiShadow", Schattenwiderstand = "Interface\\Icons\\Spell_Shadow_AntiShadow",
    Avoidance = "Interface\\Icons\\Spell_Magic_LesserInvisibilty", Vermeidung = "Interface\\Icons\\Spell_Magic_LesserInvisibilty",
    ["Cobra Reflexes"] = "Interface\\Icons\\Spell_Nature_GuardianWard", Kobrareflexe = "Interface\\Icons\\Spell_Nature_GuardianWard",
}

local ABILITY_ALIASES = {
    Bite = { "biss", "bei\195\159en", "beissen", "beisen", "bite" }, Biss = { "biss", "bei\195\159en", "beissen", "beisen", "bite" }, ["Beißen"] = { "biss", "bei\195\159en", "beissen", "beisen", "bite" },
    Claw = { "klaue", "claw" }, Klaue = { "klaue", "claw" },
    Cower = { "ducken", "cower" }, Ducken = { "ducken", "cower" },
    Growl = { "knurren", "growl" }, Knurren = { "knurren", "growl" },
    Dash = { "spurt", "dash" }, Spurt = { "spurt", "dash" },
    Prowl = { "schleichen", "prowl" }, Schleichen = { "schleichen", "prowl" },
    Dive = { "sturzflug", "dive" }, Sturzflug = { "sturzflug", "dive" },
    Charge = { "sturmattacke", "sturmangriff", "charge" }, Sturmangriff = { "sturmattacke", "sturmangriff", "charge" },
    ["Demoralizing Screech"] = { "demoralizing screech", "demoralisierendes kreischen" },
    Dismember = { "dismember", "zerfleischen" }, ["Dust Cloud"] = { "dust cloud", "staubwolke" },
    ["Mine!"] = { "mine!", "meins!" }, Pinch = { "pinch", "kneifen" },
    ["Savage Rend"] = { "savage rend", "wilder riss" }, Swipe = { "swipe", "prankenhieb" },
    ["Tendon Rip"] = { "tendon rip", "sehnenriss" }, ["Trickster's Dance"] = { "trickster's dance", "trickstertanz" },
    Web = { "web", "netz" }, ["Lava Breath"] = { "lava breath", "lavaatem" },
    Screech = { "kreischen", "screech" }, Kreischen = { "kreischen", "screech" },
    ["Scorpid Poison"] = { "skorpidgift", "scorpid poison" }, Skorpidgift = { "skorpidgift", "scorpid poison" },
    ["Lightning Breath"] = { "blitzschlagatem", "lightning breath" }, Blitzschlagatem = { "blitzschlagatem", "lightning breath" },
    ["Furious Howl"] = { "wutgeheul", "furious howl" }, Wutgeheul = { "wutgeheul", "furious howl" },
    ["Fire Breath"] = { "feueratem", "fire breath" }, Feueratem = { "feueratem", "fire breath" },
    ["Poison Spit"] = { "gift spucken", "poison spit" }, ["Gift spucken"] = { "gift spucken", "poison spit" },
    Gore = { "aufspie\195\159en", "gore" }, ["Aufspie\195\159en"] = { "aufspie\195\159en", "gore" },
    ["Shell Shield"] = { "panzerschild", "shell shield" }, Panzerschild = { "panzerschild", "shell shield" },
    Thunderstomp = { "donnerstampfer", "donnerstampf", "thunderstomp" },
    Warp = { "sph\195\164rensprung", "sph\195\164renverschiebung", "warp" }, ["Sph\195\164renverschiebung"] = { "sph\195\164rensprung", "sph\195\164renverschiebung", "warp" },
    ["Great Stamina"] = { "gro\195\159e ausdauer", "great stamina" }, ["Gro\195\159e Ausdauer"] = { "gro\195\159e ausdauer", "great stamina" },
    ["Natural Armor"] = { "nat\195\188rliche r\195\188stung", "natural armor" }, ["Nat\195\188rliche R\195\188stung"] = { "nat\195\188rliche r\195\188stung", "natural armor" },
    ["Arcane Resistance"] = { "arkanwiderstand", "arcane resistance" }, Arkanwiderstand = { "arkanwiderstand", "arcane resistance" },
    ["Fire Resistance"] = { "feuerwiderstand", "fire resistance" }, Feuerwiderstand = { "feuerwiderstand", "fire resistance" },
    ["Nature Resistance"] = { "naturwiderstand", "nature resistance" }, Naturwiderstand = { "naturwiderstand", "nature resistance" },
    ["Frost Resistance"] = { "frostwiderstand", "frost resistance" }, Frostwiderstand = { "frostwiderstand", "frost resistance" },
    ["Shadow Resistance"] = { "schattenwiderstand", "shadow resistance" }, Schattenwiderstand = { "schattenwiderstand", "shadow resistance" },
    Avoidance = { "vermeidung", "avoidance" }, Vermeidung = { "vermeidung", "avoidance" },
    ["Cobra Reflexes"] = { "kobrareflexe", "cobra reflexes" }, Kobrareflexe = { "kobrareflexe", "cobra reflexes" },
    Gift = { "gift", "poison" },
}

local WILD_ABILITY_KEYS = {
    Biss = "Bite", ["Beißen"] = "Bite", Bite = "Bite",
    Klaue = "Claw", Claw = "Claw",
    Ducken = "Cower", Cower = "Cower",
    Spurt = "Dash", Dash = "Dash",
    Sturzflug = "Dive", Dive = "Dive",
    Feueratem = "Fire Breath", ["Fire Breath"] = "Fire Breath",
    Wutgeheul = "Furious Howl", ["Furious Howl"] = "Furious Howl",
    ["Aufspießen"] = "Gore", Gore = "Gore",
    Blitzschlagatem = "Lightning Breath", ["Lightning Breath"] = "Lightning Breath",
    ["Gift spucken"] = "Poison Spit", ["Poison Spit"] = "Poison Spit",
    Schleichen = "Prowl", Prowl = "Prowl",
    Skorpidgift = "Scorpid Poison", ["Scorpid Poison"] = "Scorpid Poison",
    Kreischen = "Screech", Screech = "Screech",
    Panzerschild = "Shell Shield", ["Shell Shield"] = "Shell Shield",
    Donnerstampfer = "Thunderstomp", Thunderstomp = "Thunderstomp",
    Sturmangriff = "Charge", Charge = "Charge",
    ["Demoralizing Screech"] = "Demoralizing Screech", Dismember = "Dismember", ["Dust Cloud"] = "Dust Cloud",
    ["Mine!"] = "Mine!", Pinch = "Pinch", ["Savage Rend"] = "Savage Rend", Swipe = "Swipe",
    ["Tendon Rip"] = "Tendon Rip", ["Trickster's Dance"] = "Trickster's Dance", Web = "Web",
    ["Lava Breath"] = "Lava Breath",
    ["Sphärenverschiebung"] = "Warp", Warp = "Warp",
    Knurren = "Growl", Growl = "Growl", ["Große Ausdauer"] = "Great Stamina", ["Great Stamina"] = "Great Stamina",
    ["Natürliche Rüstung"] = "Natural Armor", ["Natural Armor"] = "Natural Armor", Arkanwiderstand = "Arcane Resistance",
    ["Arcane Resistance"] = "Arcane Resistance", Feuerwiderstand = "Fire Resistance", ["Fire Resistance"] = "Fire Resistance",
    Naturwiderstand = "Nature Resistance", ["Nature Resistance"] = "Nature Resistance", Frostwiderstand = "Frost Resistance",
    ["Frost Resistance"] = "Frost Resistance", Schattenwiderstand = "Shadow Resistance", ["Shadow Resistance"] = "Shadow Resistance",
    Vermeidung = "Avoidance", Avoidance = "Avoidance", Kobrareflexe = "Cobra Reflexes", ["Cobra Reflexes"] = "Cobra Reflexes",
}

local WILD_ABILITY_NAMES_DE = {
    Bite = "Beißen",
    Charge = "Sturmangriff",
    ["Demoralizing Screech"] = "Demoralisierendes Kreischen", Dismember = "Zerfleischen", ["Dust Cloud"] = "Staubwolke",
    ["Mine!"] = "Meins!", Pinch = "Kneifen", ["Savage Rend"] = "Wilder Riss", Swipe = "Prankenhieb",
    ["Tendon Rip"] = "Sehnenriss", ["Trickster's Dance"] = "Trickstertanz", Web = "Netz",
    ["Lava Breath"] = "Lavaatem",
    Claw = "Klaue",
    Cower = "Ducken",
    Dash = "Spurt",
    Dive = "Sturzflug",
    ["Fire Breath"] = "Feueratem",
    ["Furious Howl"] = "Wutgeheul",
    Gore = "Aufspießen",
    ["Lightning Breath"] = "Blitzschlagatem",
    ["Poison Spit"] = "Gift spucken",
    Prowl = "Schleichen",
    ["Scorpid Poison"] = "Skorpidgift",
    Screech = "Kreischen",
    ["Shell Shield"] = "Panzerschild",
    Thunderstomp = "Donnerstampfer",
    Warp = "Sphärenverschiebung",
    Growl = "Knurren", ["Great Stamina"] = "Große Ausdauer", ["Natural Armor"] = "Natürliche Rüstung",
    ["Arcane Resistance"] = "Arkanwiderstand", ["Fire Resistance"] = "Feuerwiderstand",
    ["Nature Resistance"] = "Naturwiderstand", ["Frost Resistance"] = "Frostwiderstand",
    ["Shadow Resistance"] = "Schattenwiderstand", Avoidance = "Vermeidung", ["Cobra Reflexes"] = "Kobrareflexe",
}

CanonicalAbilityName = function(name)
    name = name and ForeverCompat.abilities[name] or name
    local normalized = NormalizeAbilityName and NormalizeAbilityName(name) or (name or ""):lower()
    if WILD_ABILITY_KEYS[name] then return WILD_ABILITY_KEYS[name] end
    for canonical, aliases in pairs(ABILITY_ALIASES) do
        if normalized == (NormalizeAbilityName and NormalizeAbilityName(canonical) or canonical:lower()) then
            return WILD_ABILITY_KEYS[canonical] or canonical
        end
        for _, alias in ipairs(aliases) do
            if normalized == (NormalizeAbilityName and NormalizeAbilityName(alias) or alias:lower()) then
                return WILD_ABILITY_KEYS[canonical] or canonical
            end
        end
    end
    return name
end

local function DisplayAbilityName(name)
    local canonical = CanonicalAbilityName(name)
    if GetLanguage() == "enUS" then
        return canonical
    end
    if GetLanguage() == "frFR" then
        return ForeverCompat.abilityNamesFR[canonical] or canonical
    end
    return WILD_ABILITY_NAMES_DE[canonical] or name
end

local wildAbilitySourceCache = {}
local KNOWN_WILD_SOURCE_GAPS = {}
for key, definition in pairs(HunterHunterAbilityLibraryRanks or {}) do
    if definition.noKnownSource then KNOWN_WILD_SOURCE_GAPS[key] = true end
end
local function GetWildAbilitySource(name, rank)
    local key = WILD_ABILITY_KEYS[name] or name
    local cacheKey = key .. ":" .. rank
    if wildAbilitySourceCache[cacheKey] then
        return wildAbilitySourceCache[cacheKey]
    end

    local matches = {}
    for _, beast in pairs(_G.HunterHunterWildBeasts or {}) do
        if beast.abilities and beast.abilities[key] == rank then
            table.insert(matches, beast)
        end
    end
    local normalMatches = {}
    for _, beast in ipairs(matches) do
        if not beast.rare and not beast.elite then
            table.insert(normalMatches, beast)
        end
    end
    if #normalMatches > 0 then
        matches = normalMatches
    end
    table.sort(matches, function(left, right)
        local leftClassification = (left.rare and 1 or 0) + (left.elite and 2 or 0)
        local rightClassification = (right.rare and 1 or 0) + (right.elite and 2 or 0)
        if leftClassification ~= rightClassification then
            return leftClassification < rightClassification
        end
        local leftLevel = left.level and left.level[1] or 999
        local rightLevel = right.level and right.level[1] or 999
        if leftLevel == rightLevel then
            return (left.name or "") < (right.name or "")
        end
        return leftLevel < rightLevel
    end)

    if #matches == 0 then
        local levels = ABILITY_LEVELS[key] or ABILITY_LEVELS[name]
        wildAbilitySourceCache[cacheKey] = { levels and levels[rank] }
        return wildAbilitySourceCache[cacheKey]
    end

    local source = { matches[1].level and matches[1].level[1] or nil }
    for index = 1, math.min(#matches, 3) do
        table.insert(source, matches[index])
    end
    source.total = #matches
    wildAbilitySourceCache[cacheKey] = source
    return source
end

local function GetNPCID(unit)
    local guid = ForeverCompat.Plain(UnitGUID(unit))
    if not guid then
        return nil
    end
    local _, _, _, _, _, npcID = strsplit("-", guid)
    return tonumber(npcID)
end

NormalizeAbilityName = function(name)
    local value = (name or ""):lower()
    value = value:gsub("%s*%([^%)]*%)", "")
    value = value:gsub("%s+rang%s+%d+", "")
    value = value:gsub("%s+rank%s+%d+", "")
    value = value:gsub("%s+%d+$", "")
    value = value:gsub("^%s+", ""):gsub("%s+$", "")
    return value
end

local function GetAbilityRank(name, rankText)
    return tonumber((rankText or ""):match("[Rr]ang%s*(%d+)"))
        or tonumber((rankText or ""):match("[Rr]ank%s*(%d+)"))
        or tonumber((rankText or ""):match("(%d+)"))
        or tonumber((name or ""):match("[Rr]ang%s*(%d+)"))
        or tonumber((name or ""):match("[Rr]ank%s*(%d+)"))
        or tonumber((name or ""):match("(%d+)%s*%)?%s*$"))
        or 1
end

local function GetHunterKnownRank(name)
    if not HunterHunterForeverDB or not HunterHunterForeverDB.hunterPetAbilities then
        return 0
    end

    local canonical = CanonicalAbilityName(name)
    local knownRank = HunterHunterForeverDB.hunterPetAbilities[NormalizeAbilityName(canonical)] or 0
    local aliases = ABILITY_ALIASES[canonical] or ABILITY_ALIASES[name] or { name }
    for _, alias in ipairs(aliases) do
        knownRank = math.max(knownRank, HunterHunterForeverDB.hunterPetAbilities[NormalizeAbilityName(alias)] or 0)
    end
    return knownRank
end

local function IsBeastTrainingVisible()
    for _, frameName in ipairs({ "BeastTrainingFrame", "PetTrainingFrame", "CraftFrame" }) do
        local trainingFrame = _G[frameName]
        if trainingFrame and trainingFrame:IsShown() then
            return true
        end
    end
    return false
end

local function GetLiveTrainingRank(name)
    if not IsBeastTrainingVisible() or not GetNumCrafts or not GetCraftInfo then
        return 0
    end

    local wantedCanonical = CanonicalAbilityName(name)
    local highestRank = 0
    for index = 1, GetNumCrafts() do
        local craftName, rankText, craftType = GetCraftInfo(index)
        if craftName and craftType ~= "header" then
            if CanonicalAbilityName(craftName) == wantedCanonical then
                highestRank = math.max(highestRank, GetAbilityRank(craftName, rankText))
            end
        end
    end
    if highestRank > 0 then
        HunterHunterForeverDB = HunterHunterForeverDB or {}
        HunterHunterForeverDB.hunterPetAbilities = HunterHunterForeverDB.hunterPetAbilities or {}
        local canonicalKey = NormalizeAbilityName(CanonicalAbilityName(name))
        HunterHunterForeverDB.hunterPetAbilities[canonicalKey] = math.max(HunterHunterForeverDB.hunterPetAbilities[canonicalKey] or 0, highestRank)
    end
    return highestRank
end

local function IsHunterAbilityKnown(name, rank, source)
    rank = tonumber(rank) or 0
    if rank <= 0 then
        return false
    end
    if source == "trainer" then
        return true
    end
    return math.max(GetHunterKnownRank(name), GetLiveTrainingRank(name)) >= rank
end

local pendingTame

local function GetPetStorageKey()
    local guid = ForeverCompat.Plain(UnitGUID("pet"))
    if guid then
        return guid
    end

    local name = UnitName("pet")
    local family = ForeverCompat.UnitCreatureFamily("pet")
    return name and family and (name .. "|" .. family) or nil
end

local function SaveTamedPetOrigin()
    if not pendingTame or not pendingTame.confirmed or pendingTame.expires < GetTime() or not UnitExists("pet") then
        return
    end

    local family = ForeverCompat.UnitCreatureFamily("pet")
    if family ~= pendingTame.family then
        return
    end

    local key = GetPetStorageKey()
    if key then
        local origin = {
            classification = pendingTame.classification,
            npcID = pendingTame.npcID,
            originalName = pendingTame.name,
        }
        HunterHunterForeverDB.petOrigins[key] = origin
        HunterHunterForeverDB.petOrigins[(UnitName("pet") or "") .. "|" .. family] = origin
        pendingTame = nil
    end
end

local function GetPetClassifications()
    local key = GetPetStorageKey()
    local origins = HunterHunterForeverDB and HunterHunterForeverDB.petOrigins
    local origin = key and origins and origins[key]
    if not origin and origins then
        local name = UnitName("pet")
        local family = ForeverCompat.UnitCreatureFamily("pet")
        origin = name and family and origins[name .. "|" .. family]
    end
    return ForeverCompat.Plain(UnitClassification("pet")) or "normal", origin and origin.classification
end

local function CreateBar(parent, height)
    local bar = CreateFrame("StatusBar", nil, parent)
    bar:SetHeight(height)
    bar:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
    bar:SetMinMaxValues(0, 1)

    local background = bar:CreateTexture(nil, "BACKGROUND")
    background:SetAllPoints()
    background:SetColorTexture(0.05, 0.05, 0.05, 0.85)

    return bar, background
end

local frame = CreateFrame("Frame", addonName .. "Frame", UIParent)
frame:SetSize(72, 14)
frame:SetPoint("TOPLEFT", PetFrame, "BOTTOMLEFT", 40, 9)
frame:EnableMouse(true)
frame:Hide()

local xpBar, xpBackground = CreateBar(frame, 6)
xpBar:SetPoint("TOPLEFT", 0, 0)
xpBar:SetPoint("TOPRIGHT", 0, 0)
xpBar:SetStatusBarColor(0.58, 0.55, 1.00)
xpBackground:SetColorTexture(0.20, 0.18, 0.38, 0.95)

local loyaltyBar, loyaltyBackground = CreateBar(frame, 6)
loyaltyBar:SetPoint("TOPLEFT", xpBar, "BOTTOMLEFT", 0, -2)
loyaltyBar:SetPoint("TOPRIGHT", xpBar, "BOTTOMRIGHT", 0, -2)
loyaltyBar:SetMinMaxValues(0, 6)
loyaltyBar:SetStatusBarColor(1, 0.70, 0.08)
loyaltyBackground:SetColorTexture(0.22, 0.14, 0.02, 0.95)

local loyaltyText = loyaltyBar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
loyaltyText:SetPoint("CENTER", 0, 0)
loyaltyText:SetTextColor(1, 1, 1)

local currentHappiness
local currentDamage
local currentLoyaltyRate
local currentLoyalty
local currentLoyaltyLevel
local currentXP = 0
local currentXPMax = 0

local petInfo = CreateFrame("Frame", addonName .. "PetInfo", UIParent, "BackdropTemplate")
petInfo:SetSize(500, 539)
petInfo:SetFrameStrata("FULLSCREEN_DIALOG")
petInfo:SetClampedToScreen(true)
petInfo:SetBackdrop({
    bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
    edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
    tile = true,
    tileSize = 16,
    edgeSize = 16,
    insets = { left = 4, right = 4, top = 4, bottom = 4 },
})
petInfo:SetBackdropColor(0.03, 0.03, 0.03, 0.96)
petInfo:EnableMouse(true)
petInfo:Hide()

local function CreateOnboardingPulse(parent, portrait, fallbackX, fallbackY, size, showCallout)
    local pulse = CreateFrame("Frame", nil, parent)
    pulse:SetSize(size or 64, size or 64)
    if portrait then
        pulse:SetPoint("CENTER", portrait, "CENTER")
    else
        pulse:SetPoint("CENTER", parent, "TOPLEFT", fallbackX or 0, fallbackY or 0)
    end
    pulse:SetFrameLevel(parent:GetFrameLevel() + 10)
    pulse:EnableMouse(false)

    local glow = pulse:CreateTexture(nil, "OVERLAY")
    glow:SetAllPoints()
    glow:SetTexture("Interface\\AddOns\\HunterHunterForever\\Media\\OnboardingRing")
    glow:SetBlendMode("ADD")
    glow:SetVertexColor(1, 1, 1)

    if showCallout ~= false then
        local callout = CreateFrame("Frame", nil, pulse, "BackdropTemplate")
        callout:SetSize(92, 24)
        callout:SetPoint("TOP", pulse, "BOTTOM", 0, 2)
        callout:SetFrameLevel(pulse:GetFrameLevel() + 1)
        callout:SetBackdrop({
            bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
            edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
            edgeSize = 10,
            insets = { left = 3, right = 3, top = 3, bottom = 3 },
        })
        callout:SetBackdropColor(0.02, 0.02, 0.02, 0.95)
        callout:SetBackdropBorderColor(1, 0.82, 0, 1)
        callout:EnableMouse(false)

        local calloutText = callout:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        calloutText:SetPoint("CENTER", 0, 1)
        calloutText:SetText("HunterHunter")
        calloutText:SetTextColor(1, 0.9, 0)
    end

    local animation = pulse:CreateAnimationGroup()
    local fadeOut = animation:CreateAnimation("Alpha")
    fadeOut:SetFromAlpha(1)
    fadeOut:SetToAlpha(0.25)
    fadeOut:SetDuration(0.8)
    fadeOut:SetOrder(1)
    fadeOut:SetSmoothing("IN_OUT")
    local fadeIn = animation:CreateAnimation("Alpha")
    fadeIn:SetFromAlpha(0.25)
    fadeIn:SetToAlpha(1)
    fadeIn:SetDuration(0.8)
    fadeIn:SetOrder(2)
    fadeIn:SetSmoothing("IN_OUT")
    animation:SetLooping("REPEAT")
    pulse.animation = animation
    pulse:Hide()
    return pulse
end

local petOnboardingPulse = CreateOnboardingPulse(PetFrame, _G.PetPortrait, 25.5, -24.5)
petOnboardingPulse:ClearAllPoints()
petOnboardingPulse:SetPoint("CENTER", _G.PetPortrait, "CENTER", -2, -1)

local function SetPulseShown(pulse, shown)
    if shown then
        pulse:Show()
        if not pulse.animation:IsPlaying() then pulse.animation:Play() end
    else
        pulse.animation:Stop()
        pulse:SetAlpha(1)
        pulse:Hide()
    end
end

local function RefreshPetOnboardingPulse()
    local shouldPulse = HunterHunterOnboardingState.ShouldPulse(
        not HunterHunterForeverDB or HunterHunterForeverDB.onboardingPulse ~= false,
        HunterHunterForeverDB and HunterHunterForeverDB.petInfoViewed,
        UnitExists("pet"),
        UnitExists("pet")
    )
    SetPulseShown(petOnboardingPulse, shouldPulse)
    if petInfo.settingsOnboardingPulse then
        SetPulseShown(petInfo.settingsOnboardingPulse,
            (not HunterHunterForeverDB or HunterHunterForeverDB.onboardingPulse ~= false)
            and HunterHunterForeverDB and HunterHunterForeverDB.petInfoViewed
            and not HunterHunterForeverDB.settingsButtonViewed)
    end
end

local infoTitle = petInfo:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
infoTitle:SetPoint("TOP", 0, -12)

petInfo.addonLabel = petInfo:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
petInfo.addonLabel:SetPoint("TOP", infoTitle, "BOTTOM", 0, -2)
petInfo.addonLabel:SetText("HunterHunter")
petInfo.addonLabel:SetTextColor(0.55, 0.68, 0.78)
petInfo.addonLabel:SetAlpha(0.55)

local infoClassification = petInfo:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
infoClassification:SetPoint("LEFT", infoTitle, "RIGHT", 7, 0)
infoClassification:SetJustifyH("LEFT")

local settingsButton = CreateFrame("Button", nil, petInfo)
settingsButton:SetSize(22, 22)
settingsButton:SetPoint("TOPRIGHT", -8, -8)
settingsButton:SetNormalTexture("Interface\\Icons\\Trade_Engineering")
settingsButton:GetNormalTexture():SetTexCoord(0.08, 0.92, 0.08, 0.92)
settingsButton:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
settingsButton:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText(L("settings"))
    GameTooltip:Show()
end)
settingsButton:SetScript("OnLeave", GameTooltip_Hide)
petInfo.settingsOnboardingPulse = CreateOnboardingPulse(settingsButton, settingsButton, 0, 0, 38, false)

local settingsFrame = CreateFrame("Frame", addonName .. "Settings", UIParent, "BackdropTemplate")
settingsFrame:SetSize(620, 430)
settingsFrame:SetPoint("CENTER")
settingsFrame:SetFrameStrata("HIGH")
settingsFrame:SetClampedToScreen(true)
settingsFrame:SetMovable(true)
settingsFrame:EnableMouse(true)
settingsFrame:RegisterForDrag("LeftButton")
settingsFrame:SetScript("OnDragStart", settingsFrame.StartMoving)
settingsFrame:SetScript("OnDragStop", settingsFrame.StopMovingOrSizing)
settingsFrame:SetBackdrop({
    bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
    edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
    tile = true, tileSize = 32, edgeSize = 32,
    insets = { left = 10, right = 10, top = 10, bottom = 10 },
})
settingsFrame:Hide()
table.insert(UISpecialFrames, settingsFrame:GetName())
WorldMapFrame:HookScript("OnHide", function()
    if settingsFrame:IsShown() then settingsFrame:SetFrameStrata("HIGH") end
end)

local settingsHeader = settingsFrame:CreateTexture(nil, "ARTWORK")
settingsHeader:SetTexture("Interface\\DialogFrame\\UI-DialogBox-Header")
settingsHeader:SetSize(320, 64)
settingsHeader:SetPoint("TOP", 0, 12)

local settingsTitle = settingsFrame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
settingsTitle:SetPoint("TOP", 0, -4)
settingsTitle:SetText("HunterHunter")

local closeSettingsButton = CreateFrame("Button", nil, settingsFrame, "UIPanelCloseButton")
closeSettingsButton:SetPoint("TOPRIGHT", -5, -5)

local navigation = CreateFrame("Frame", nil, settingsFrame, "BackdropTemplate")
navigation:SetPoint("TOPLEFT", 18, -42)
navigation:SetPoint("BOTTOMLEFT", 18, 18)
navigation:SetWidth(145)
navigation:SetBackdrop({ bgFile = "Interface\\Tooltips\\UI-Tooltip-Background" })
navigation:SetBackdropColor(0.02, 0.02, 0.02, 0.55)

local content = CreateFrame("Frame", nil, settingsFrame, "BackdropTemplate")
content:SetPoint("TOPLEFT", navigation, "TOPRIGHT", 10, 0)
content:SetPoint("BOTTOMRIGHT", -18, 18)
content:SetBackdrop({ bgFile = "Interface\\Tooltips\\UI-Tooltip-Background", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 12 })
content:SetBackdropColor(0.02, 0.02, 0.02, 0.72)
content:SetBackdropBorderColor(0.35, 0.35, 0.35, 0.8)

local pageKeys = { "overview", "abilityLibrary", "help", "settings", "language", "about" }
local pages = {}
local pageButtons = {}
local selectedPage = "overview"

local function SelectSettingsPage(pageKey)
    settingsFrame:SetHeight(pageKey == "abilityLibrary" and 510 or 430)
    selectedPage = pageKey
    for _, key in ipairs(pageKeys) do
        pages[key]:SetShown(key == pageKey)
        if key == pageKey then
            pageButtons[key]:LockHighlight()
        else
            pageButtons[key]:UnlockHighlight()
        end
        pageButtons[key]:GetFontString():SetTextColor(key == pageKey and 1 or 0.85, key == pageKey and 0.82 or 0.85, key == pageKey and 0 or 0.85)
    end
    if pageKey == "settings" and settingsFrame.ResizeForSettings then
        C_Timer.After(0, function()
            if selectedPage == "settings" then settingsFrame.ResizeForSettings() end
        end)
    end
    if pageKey == "help" and settingsFrame.ResizeForHelp then
        C_Timer.After(0, function()
            if selectedPage == "help" then settingsFrame.ResizeForHelp() end
        end)
    end
end

for index, key in ipairs(pageKeys) do
    local pageKey = key
    local button = CreateFrame("Button", nil, navigation, "UIPanelButtonTemplate")
    button:SetSize(125, 28)
    button:SetPoint("TOP", 0, -12 - ((index - 1) * 36))
    button:SetScript("OnClick", function() SelectSettingsPage(pageKey) end)
    pageButtons[pageKey] = button

    local page = CreateFrame("Frame", nil, content)
    page:SetAllPoints()
    page:Hide()
    pages[pageKey] = page
end

pages.abilityLibrary.library = HunterHunterAbilityLibrary.Create(pages.abilityLibrary, {
    sources = HunterHunterAbilityLibrarySources,
    beasts = HunterHunterWildBeasts,
    icons = ABILITY_ICONS,
    maxRanks = ABILITY_MAX_RANKS,
    displayAbilityName = DisplayAbilityName,
    displayFamilyName = DisplayFamilyName,
    translateZoneList = TranslateZoneList,
    getLanguage = function() return ForeverCompat.DataLanguage(GetLanguage()) end,
    localize = L,
})
pages.abilityLibrary.library:SetBeastClickHandler(function(npcID, source, _, _, _, zone)
    if HunterHunterMapPins.GetPointCount(npcID, zone) == 0 then return end
    local name = ForeverCompat.DataLanguage(GetLanguage()) == "enUS" and source.en or source.name
    settingsFrame:SetFrameStrata("BACKGROUND")
    local pinCount = HunterHunterMapPins.Show(npcID, zone, name)
    print(string.format(L("mapPinsShown"), pinCount))
end)

local overviewIcon = pages.overview:CreateTexture(nil, "ARTWORK")
overviewIcon:SetSize(64, 64)
overviewIcon:SetPoint("TOPLEFT", 24, -25)
overviewIcon:SetTexture(ADDON_ICON)
overviewIcon:SetTexCoord(0, 1, 0, 1)

local overviewTitle = pages.overview:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
overviewTitle:SetPoint("TOPLEFT", overviewIcon, "TOPRIGHT", 16, -4)
overviewTitle:SetWidth(280)
overviewTitle:SetJustifyH("LEFT")
local overviewText = pages.overview:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
overviewText:SetPoint("TOPLEFT", overviewIcon, "BOTTOMLEFT", 0, -22)
overviewText:SetWidth(330)
overviewText:SetJustifyH("LEFT")
overviewText:SetJustifyV("TOP")

local helpTitle = pages.help:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
helpTitle:SetPoint("TOPLEFT", 24, -24)

local helpUI = {
    categoryKeys = { "helpPet", "helpBeasts", "helpHunter" }, buttons = {}, selected = "helpPet",
    page = 1, frame = 1, elapsed = 0,
    mediaPages = {
        helpPet = {
            [1] = {
                "Interface\\AddOns\\HunterHunterForever\\Media\\Help\\Pet\\Page1\\Frame1",
                "Interface\\AddOns\\HunterHunterForever\\Media\\Help\\Pet\\Page1\\Frame2",
                "Interface\\AddOns\\HunterHunterForever\\Media\\Help\\Pet\\Page1\\Frame3",
            },
            [2] = {
                "Interface\\AddOns\\HunterHunterForever\\Media\\Help\\Pet\\Page2\\Frame1",
            },
            [3] = {
                "Interface\\AddOns\\HunterHunterForever\\Media\\Help\\Pet\\Page3\\Frame1",
            },
            [4] = {
                "Interface\\AddOns\\HunterHunterForever\\Media\\Help\\Pet\\Page4\\Frame1",
                "Interface\\AddOns\\HunterHunterForever\\Media\\Help\\Pet\\Page4\\Frame2",
                "Interface\\AddOns\\HunterHunterForever\\Media\\Help\\Pet\\Page4\\Frame3",
                "Interface\\AddOns\\HunterHunterForever\\Media\\Help\\Pet\\Page4\\Frame4",
            },
            [5] = {
                "Interface\\AddOns\\HunterHunterForever\\Media\\Help\\Pet\\Page5\\Frame1",
                "Interface\\AddOns\\HunterHunterForever\\Media\\Help\\Pet\\Page5\\Frame2",
                "Interface\\AddOns\\HunterHunterForever\\Media\\Help\\Pet\\Page5\\Frame3",
            },
            [6] = {
                "Interface\\AddOns\\HunterHunterForever\\Media\\Help\\Pet\\Page6\\Frame1",
            },
            [7] = {
                "Interface\\AddOns\\HunterHunterForever\\Media\\Help\\Pet\\Page7\\Frame1",
            },
        },
        helpBeasts = {
            [1] = {
                "Interface\\AddOns\\HunterHunterForever\\Media\\Help\\WildBeasts\\Page1\\Frame1",
                "Interface\\AddOns\\HunterHunterForever\\Media\\Help\\WildBeasts\\Page1\\Frame2",
                "Interface\\AddOns\\HunterHunterForever\\Media\\Help\\WildBeasts\\Page1\\Frame3",
            },
        },
        helpHunter = {
            [1] = {
                "Interface\\AddOns\\HunterHunterForever\\Media\\Help\\Hunter\\Page1\\Frame1",
            },
        },
    },
    frameDurations = {
        helpPet = { [1] = { 0.9, 0.55, 1.0 }, [4] = { 0.8, 0.55, 0.9, 1.2 }, [5] = { 0.8, 0.55, 1.8 } },
        helpBeasts = { [1] = { 0.9, 0.55, 1.0 } },
    },
    pageTextKeys = {
        helpPet = { [1] = "helpPetText", [2] = "helpPetTrainerText", [3] = "helpPetWildText", [4] = "helpPetRanksText", [5] = "helpPetLoyaltyText", [6] = "helpPetActiveLimitText", [7] = "helpPetLearnedAlertText" },
        helpBeasts = { [1] = "helpBeastsText" },
        helpHunter = { [1] = "helpHunterText" },
    },
}
do
    for index, key in ipairs(helpUI.categoryKeys) do
        local categoryKey = key
        local button = CreateFrame("Button", nil, pages.help, "UIPanelButtonTemplate")
        button:SetSize(104, 25)
        button:SetPoint("TOPLEFT", 24 + ((index - 1) * 110), -53)
        helpUI.buttons[categoryKey] = button
    end

    local media = CreateFrame("Frame", nil, pages.help, "BackdropTemplate")
    media:SetPoint("TOPLEFT", 24, -89)
    media:SetSize(210, 210)
    media:SetBackdrop({ bgFile = "Interface\\Tooltips\\UI-Tooltip-Background", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 12 })
    media:SetBackdropColor(0.02, 0.02, 0.02, 0.9)
    media:SetBackdropBorderColor(0.35, 0.35, 0.35, 0.8)
    helpUI.media = media:CreateTexture(nil, "ARTWORK")
    helpUI.media:SetPoint("TOPLEFT", 7, -7)
    helpUI.media:SetPoint("BOTTOMRIGHT", -7, 7)
    helpUI.media:SetTexture(ADDON_ICON)
    helpUI.media:SetTexCoord(0, 1, 0, 1)
    helpUI.mediaText = media:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    helpUI.mediaText:SetPoint("CENTER")
    helpUI.mediaText:SetWidth(180)

    local text = pages.help:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    text:SetPoint("TOPLEFT", media, "TOPRIGHT", 14, -2)
    text:SetWidth(160)
    text:SetJustifyH("LEFT")
    text:SetJustifyV("TOP")

    helpUI.previousPage = CreateFrame("Button", nil, pages.help, "UIPanelButtonTemplate")
    helpUI.previousPage:SetSize(28, 22)
    helpUI.previousPage:SetPoint("BOTTOMLEFT", media, "BOTTOMLEFT", 0, -29)
    helpUI.previousPage:SetText("<")
    helpUI.pageText = pages.help:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    helpUI.pageText:SetPoint("CENTER", media, "BOTTOM", 0, -18)
    helpUI.nextPage = CreateFrame("Button", nil, pages.help, "UIPanelButtonTemplate")
    helpUI.nextPage:SetSize(28, 22)
    helpUI.nextPage:SetPoint("BOTTOMRIGHT", media, "BOTTOMRIGHT", 0, -29)
    helpUI.nextPage:SetText(">")

    function helpUI:RefreshMedia()
        local pagesForCategory = self.mediaPages[self.selected]
        local frames = pagesForCategory and pagesForCategory[self.page]
        local textKeys = self.pageTextKeys[self.selected]
        text:SetText(L(textKeys and textKeys[self.page] or self.selected .. "Text"))
        self.previousPage:SetShown(pagesForCategory ~= nil)
        self.nextPage:SetShown(pagesForCategory ~= nil)
        self.pageText:SetShown(pagesForCategory ~= nil)
        if frames then
            self.frame = math.min(self.frame, #frames)
            self.media:SetTexture(frames[self.frame])
            self.mediaText:Hide()
            self.pageText:SetText(L("page") .. " " .. self.page .. "/" .. #pagesForCategory)
            self.previousPage:SetEnabled(self.page > 1)
            self.nextPage:SetEnabled(self.page < #pagesForCategory)
        else
            self.media:SetTexture(ADDON_ICON)
            self.mediaText:SetText(L("mediaComingSoon"))
            self.mediaText:Show()
        end
        settingsFrame.ResizeForHelp = function()
            local frameTop = settingsFrame:GetTop()
            local mediaBottom = media:GetBottom()
            if not frameTop or not mediaBottom then return end
            local textBottom = text:GetTop() and (text:GetTop() - text:GetStringHeight()) or mediaBottom
            local contentBottom = math.min(mediaBottom - 29, textBottom)
            settingsFrame:SetHeight(math.max(430, (frameTop - contentBottom) + 28))
        end
        if settingsFrame:IsShown() and selectedPage == "help" then
            C_Timer.After(0, function()
                if selectedPage == "help" then settingsFrame.ResizeForHelp() end
            end)
        end
    end

    function helpUI:Select(categoryKey)
        self.selected = categoryKey
        self.page = 1
        self.frame = 1
        self.elapsed = 0
        for _, key in ipairs(self.categoryKeys) do
            if key == categoryKey then
                self.buttons[key]:LockHighlight()
            else
                self.buttons[key]:UnlockHighlight()
            end
        end
        self:RefreshMedia()
    end

    helpUI.previousPage:SetScript("OnClick", function()
        helpUI.page = math.max(1, helpUI.page - 1)
        helpUI.frame = 1
        helpUI.elapsed = 0
        helpUI:RefreshMedia()
    end)
    helpUI.nextPage:SetScript("OnClick", function()
        local pagesForCategory = helpUI.mediaPages[helpUI.selected]
        helpUI.page = math.min(pagesForCategory and #pagesForCategory or 1, helpUI.page + 1)
        helpUI.frame = 1
        helpUI.elapsed = 0
        helpUI:RefreshMedia()
    end)
    pages.help:SetScript("OnUpdate", function(_, elapsed)
        local pagesForCategory = helpUI.mediaPages[helpUI.selected]
        local frames = pagesForCategory and pagesForCategory[helpUI.page]
        if not frames then return end
        helpUI.elapsed = helpUI.elapsed + elapsed
        local categoryDurations = helpUI.frameDurations[helpUI.selected]
        local durations = categoryDurations and categoryDurations[helpUI.page]
        if helpUI.elapsed < (durations and durations[helpUI.frame] or 0.6) then return end
        helpUI.elapsed = 0
        helpUI.frame = (helpUI.frame % #frames) + 1
        helpUI:RefreshMedia()
    end)

    for _, key in ipairs(helpUI.categoryKeys) do
        local categoryKey = key
        helpUI.buttons[key]:SetScript("OnClick", function() helpUI:Select(categoryKey) end)
    end
    helpUI:Select(helpUI.selected)
end

local optionsUI = {}
optionsUI.minimapButton = CreateFrame("CheckButton", nil, pages.settings, "UICheckButtonTemplate")
optionsUI.minimapButton:SetPoint("TOPLEFT", 24, -28)
optionsUI.minimapText = pages.settings:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
optionsUI.minimapText:SetPoint("LEFT", optionsUI.minimapButton, "RIGHT", 2, 0)
optionsUI.minimapText:SetWidth(300)
optionsUI.minimapText:SetJustifyH("LEFT")

optionsUI.quiverColorButton = CreateFrame("CheckButton", nil, pages.settings, "UICheckButtonTemplate")
optionsUI.quiverColorButton:SetPoint("TOPLEFT", 24, -70)
optionsUI.quiverColorText = pages.settings:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
optionsUI.quiverColorText:SetPoint("LEFT", optionsUI.quiverColorButton, "RIGHT", 2, 0)
optionsUI.quiverColorText:SetWidth(330)
optionsUI.quiverColorText:SetJustifyH("LEFT")

optionsUI.quiverBlock = CreateFrame("Frame", nil, pages.settings)
optionsUI.quiverBlock:SetHeight(96)
optionsUI.quiverRows = {}
for index = 1, 3 do
    local row = CreateFrame("Frame", nil, optionsUI.quiverBlock)
    row:SetHeight(30)
    row:SetPoint("TOPLEFT", 0, -((index - 1) * 31))
    row:SetPoint("TOPRIGHT", 0, -((index - 1) * 31))
    optionsUI.quiverRows[index] = row
end

optionsUI.quiverYellowText = pages.settings:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
optionsUI.quiverYellowText:SetPoint("LEFT", optionsUI.quiverRows[2], "LEFT", 0, 0)
optionsUI.quiverYellowText:SetJustifyH("LEFT")
optionsUI.quiverYellowInput = CreateFrame("EditBox", nil, pages.settings, "InputBoxTemplate")
optionsUI.quiverYellowInput:SetSize(70, 22)
optionsUI.quiverYellowInput:SetAutoFocus(false)
optionsUI.quiverYellowInput:SetNumeric(true)
optionsUI.quiverYellowInput:SetMaxLetters(6)

optionsUI.quiverRedText = pages.settings:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
optionsUI.quiverRedText:SetPoint("LEFT", optionsUI.quiverRows[3], "LEFT", 0, 0)
optionsUI.quiverRedText:SetJustifyH("LEFT")
optionsUI.quiverRedInput = CreateFrame("EditBox", nil, pages.settings, "InputBoxTemplate")
optionsUI.quiverRedInput:SetSize(70, 22)
optionsUI.quiverRedInput:SetAutoFocus(false)
optionsUI.quiverRedInput:SetNumeric(true)
optionsUI.quiverRedInput:SetMaxLetters(6)

optionsUI.quiverPreviews = {}
for index, preview in ipairs({
    "Interface\\AddOns\\HunterHunterForever\\Media\\Options\\QuiverWhite",
    "Interface\\AddOns\\HunterHunterForever\\Media\\Options\\QuiverYellow",
    "Interface\\AddOns\\HunterHunterForever\\Media\\Options\\QuiverRed",
}) do
    local texture = pages.settings:CreateTexture(nil, "ARTWORK")
    texture:SetSize(140, 32)
    texture:SetPoint("RIGHT", optionsUI.quiverRows[index], "RIGHT", 0, 0)
    texture:SetTexture(preview)
    texture:SetTexCoord(0, 1, 0, 1)
    optionsUI.quiverPreviews[index] = texture
end

optionsUI.ammoQualityButton = CreateFrame("CheckButton", nil, pages.settings, "UICheckButtonTemplate")
optionsUI.ammoQualityButton:SetPoint("TOPLEFT", optionsUI.quiverBlock, "BOTTOMLEFT", -28, -10)
optionsUI.ammoQualityText = pages.settings:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
optionsUI.ammoQualityText:SetPoint("LEFT", optionsUI.ammoQualityButton, "RIGHT", 2, 0)
optionsUI.ammoQualityText:SetWidth(360)
optionsUI.ammoQualityText:SetJustifyH("LEFT")

optionsUI.onboardingButton = CreateFrame("CheckButton", nil, pages.settings, "UICheckButtonTemplate")
optionsUI.onboardingButton:SetPoint("TOPLEFT", optionsUI.ammoQualityButton, "BOTTOMLEFT", 0, -14)
optionsUI.onboardingText = pages.settings:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
optionsUI.onboardingText:SetPoint("LEFT", optionsUI.onboardingButton, "RIGHT", 2, 0)
optionsUI.onboardingText:SetWidth(300)
optionsUI.onboardingText:SetJustifyH("LEFT")

optionsUI.learnedAlertButton = CreateFrame("CheckButton", nil, pages.settings, "UICheckButtonTemplate")
optionsUI.learnedAlertButton:SetPoint("TOPLEFT", optionsUI.onboardingButton, "BOTTOMLEFT", 0, -14)
optionsUI.learnedAlertText = pages.settings:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
optionsUI.learnedAlertText:SetPoint("LEFT", optionsUI.learnedAlertButton, "RIGHT", 2, 0)
optionsUI.learnedAlertText:SetWidth(300)
optionsUI.learnedAlertText:SetJustifyH("LEFT")

optionsUI.petBarsButton = CreateFrame("CheckButton", nil, pages.settings, "UICheckButtonTemplate")
optionsUI.petBarsButton:SetPoint("TOPLEFT", optionsUI.learnedAlertButton, "BOTTOMLEFT", 0, -14)
optionsUI.petBarsText = pages.settings:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
optionsUI.petBarsText:SetPoint("LEFT", optionsUI.petBarsButton, "RIGHT", 2, 0)
optionsUI.petBarsText:SetWidth(300)
optionsUI.petBarsText:SetJustifyH("LEFT")

optionsUI.hideInCombatButton = CreateFrame("CheckButton", nil, pages.settings, "UICheckButtonTemplate")
optionsUI.hideInCombatButton:SetPoint("TOPLEFT", optionsUI.petBarsButton, "BOTTOMLEFT", 0, -14)
optionsUI.hideInCombatText = pages.settings:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
optionsUI.hideInCombatText:SetPoint("LEFT", optionsUI.hideInCombatButton, "RIGHT", 2, 0)
optionsUI.hideInCombatText:SetWidth(360)
optionsUI.hideInCombatText:SetJustifyH("LEFT")

-- Tracking warning (requires Improved Tracking) and key binding for the matching tracking spell.
optionsUI.trackingWarningButton = CreateFrame("CheckButton", nil, pages.settings, "UICheckButtonTemplate")
optionsUI.trackingWarningButton:SetPoint("TOPLEFT", optionsUI.hideInCombatButton, "BOTTOMLEFT", 0, -14)
optionsUI.trackingWarningText = pages.settings:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
optionsUI.trackingWarningText:SetPoint("LEFT", optionsUI.trackingWarningButton, "RIGHT", 2, 0)
optionsUI.trackingWarningText:SetWidth(360)
optionsUI.trackingWarningText:SetJustifyH("LEFT")
optionsUI.trackingTalentText = pages.settings:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
optionsUI.trackingTalentText:SetPoint("TOPLEFT", optionsUI.trackingWarningText, "BOTTOMLEFT", 0, -2)
optionsUI.trackingTalentText:SetWidth(360)
optionsUI.trackingTalentText:SetJustifyH("LEFT")

optionsUI.trackingKeyLabel = pages.settings:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
optionsUI.trackingKeyLabel:SetPoint("TOPLEFT", optionsUI.trackingWarningButton, "BOTTOMLEFT", 6, -24)
optionsUI.trackingKeyButton = CreateFrame("Button", nil, pages.settings, "UIPanelButtonTemplate")
optionsUI.trackingKeyButton:SetSize(140, 22)
optionsUI.trackingKeyButton:SetPoint("LEFT", optionsUI.trackingKeyLabel, "RIGHT", 10, 0)
optionsUI.trackingKeyButton:RegisterForClicks("LeftButtonUp", "RightButtonUp")
optionsUI.trackingKeyHelp = pages.settings:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
optionsUI.trackingKeyHelp:SetPoint("LEFT", optionsUI.trackingKeyButton, "RIGHT", 10, 0)

-- Fit the window to the Options page content (its length depends on the language).
settingsFrame.ResizeForSettings = function()
    local frameTop, frameLeft = settingsFrame:GetTop(), settingsFrame:GetLeft()
    local bottom = optionsUI.trackingKeyButton:GetBottom()
    if not frameTop or not frameLeft or not bottom then return end
    settingsFrame:SetHeight(math.max(430, (frameTop - bottom) + 40))
    local right = math.max(optionsUI.trackingKeyHelp:GetLeft() + optionsUI.trackingKeyHelp:GetStringWidth(),
        optionsUI.trackingWarningText:GetLeft() + optionsUI.trackingWarningText:GetWidth())
    settingsFrame:SetWidth(math.max(settingsFrame:GetWidth(), (right - frameLeft) + 40))
end

local languageUI = {}
languageUI.label = pages.language:CreateFontString(nil, "OVERLAY", "GameFontNormal")
languageUI.label:SetPoint("TOPLEFT", 24, -28)
languageUI.germanButton = CreateFrame("CheckButton", nil, pages.language, "UICheckButtonTemplate")
languageUI.germanButton:SetPoint("TOPLEFT", 24, -50)
languageUI.germanText = pages.language:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
languageUI.germanText:SetPoint("LEFT", languageUI.germanButton, "RIGHT", 2, 0)
languageUI.englishButton = CreateFrame("CheckButton", nil, pages.language, "UICheckButtonTemplate")
languageUI.englishButton:SetPoint("TOPLEFT", 154, -50)
languageUI.englishText = pages.language:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
languageUI.englishText:SetPoint("LEFT", languageUI.englishButton, "RIGHT", 2, 0)
languageUI.frenchButton = CreateFrame("CheckButton", nil, pages.language, "UICheckButtonTemplate")
languageUI.frenchButton:SetPoint("TOPLEFT", 284, -50)
languageUI.frenchText = pages.language:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
languageUI.frenchText:SetPoint("LEFT", languageUI.frenchButton, "RIGHT", 2, 0)

local aboutIcon = pages.about:CreateTexture(nil, "ARTWORK")
aboutIcon:SetSize(72, 72)
aboutIcon:SetPoint("TOP", 0, -28)
aboutIcon:SetTexture(ADDON_ICON)
aboutIcon:SetTexCoord(0, 1, 0, 1)
local aboutText = pages.about:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
aboutText:SetPoint("TOP", aboutIcon, "BOTTOM", 0, -18)
aboutText:SetWidth(330)
aboutText:SetJustifyH("CENTER")

local minimapLauncher = CreateFrame("Button", addonName .. "MinimapButton", Minimap)
minimapLauncher:SetSize(32, 32)
minimapLauncher:SetFrameStrata("MEDIUM")
minimapLauncher:SetFrameLevel(8)
minimapLauncher:RegisterForClicks("LeftButtonUp", "RightButtonUp")
minimapLauncher:RegisterForDrag("LeftButton")

local minimapIcon = minimapLauncher:CreateTexture(nil, "ARTWORK")
minimapIcon:SetSize(26, 26)
minimapIcon:SetPoint("CENTER")
minimapIcon:SetTexture(ADDON_ICON)
minimapIcon:SetTexCoord(0, 1, 0, 1)
local minimapHighlight = minimapLauncher:CreateTexture(nil, "HIGHLIGHT")
minimapHighlight:SetSize(24, 24)
minimapHighlight:SetPoint("CENTER")
minimapHighlight:SetTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
minimapHighlight:SetBlendMode("ADD")

local function UpdateMinimapPosition()
    local angle = math.rad((HunterHunterForeverDB and HunterHunterForeverDB.minimapAngle) or 225)
    minimapLauncher:ClearAllPoints()
    minimapLauncher:SetPoint("CENTER", Minimap, "CENTER", 80 * math.cos(angle), 80 * math.sin(angle))
end

local function SetMinimapShown(shown)
    HunterHunterForeverDB = HunterHunterForeverDB or {}
    HunterHunterForeverDB.showMinimap = shown
    minimapLauncher:SetShown(shown)
    optionsUI.minimapButton:SetChecked(shown)
end

local function ToggleSettings(pageKey)
    if settingsFrame:IsShown() and (not pageKey or selectedPage == pageKey) then
        settingsFrame:Hide()
        return
    end
    SelectSettingsPage(pageKey or selectedPage)
    settingsFrame:Show()
end

local function OpenAbilityLibrary(abilityName)
    local ability = CanonicalAbilityName(abilityName)
    if not pages.abilityLibrary.library:SelectAbility(ability) then return end
    GameTooltip:Hide()
    SelectSettingsPage("abilityLibrary")
    settingsFrame:SetFrameStrata("HIGH")
    settingsFrame:Show()
end

minimapLauncher:SetScript("OnClick", function() ToggleSettings("settings") end)

-- Chat commands: /hh or /hunterhunter opens the window on the Options page;
-- "aide"/"help", "catalogue"/"library" and "langue"/"language" open other pages.
SLASH_HUNTERHUNTERFOREVER1 = "/hh"
SLASH_HUNTERHUNTERFOREVER2 = "/hunterhunter"
SlashCmdList.HUNTERHUNTERFOREVER = function(message)
    local argument = strtrim((message or ""):lower())
    local pagesByArgument = {
        aide = "help", help = "help", hilfe = "help",
        catalogue = "abilityLibrary", library = "abilityLibrary", bibliothek = "abilityLibrary",
        langue = "language", language = "language", sprache = "language",
        apercu = "overview", overview = "overview",
    }
    ToggleSettings(pagesByArgument[argument] or "settings")
end
minimapLauncher:SetScript("OnDragStart", function(self)
    self:SetScript("OnUpdate", function()
        local centerX, centerY = Minimap:GetCenter()
        local cursorX, cursorY = GetCursorPosition()
        local scale = UIParent:GetEffectiveScale()
        HunterHunterForeverDB.minimapAngle = math.deg(math.atan2((cursorY / scale) - centerY, (cursorX / scale) - centerX))
        UpdateMinimapPosition()
    end)
end)
minimapLauncher:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
minimapLauncher:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_LEFT")
    GameTooltip:SetText("HunterHunter")
    GameTooltip:AddLine(L("launcherHint"), 1, 1, 1)
    GameTooltip:AddLine(L("moveHint"), 0.7, 0.7, 0.7)
    GameTooltip:Show()
end)
minimapLauncher:SetScript("OnLeave", GameTooltip_Hide)

if HunterHunterBroker then
    HunterHunterBroker.OnClick = function() ToggleSettings("settings") end
    HunterHunterBroker.OnTooltipShow = function(tooltip)
        tooltip:AddLine("HunterHunter")
        tooltip:AddLine(L("launcherHint"), 1, 1, 1)
    end
end

local RefreshLocalizedUI
local ShowPetInfo
local UpdateAmmoCount
local RefreshTargetOnboardingPulse
local UpdateDisplay
local learnedAlert
local function SetLanguage(language)
    HunterHunterForeverDB = HunterHunterForeverDB or {}
    HunterHunterForeverDB.language = language
    languageUI.germanButton:SetChecked(language == "deDE")
    languageUI.englishButton:SetChecked(language == "enUS")
    languageUI.frenchButton:SetChecked(language == "frFR")
    if RefreshLocalizedUI then RefreshLocalizedUI() end
    if UnitExists("pet") then ShowPetInfo(frame) end
end

languageUI.germanButton:SetScript("OnClick", function() SetLanguage("deDE") end)
languageUI.englishButton:SetScript("OnClick", function() SetLanguage("enUS") end)
languageUI.frenchButton:SetScript("OnClick", function() SetLanguage("frFR") end)
optionsUI.minimapButton:SetScript("OnClick", function(self) SetMinimapShown(self:GetChecked() and true or false) end)
optionsUI.RefreshQuiverThresholds = function()
    local shown = not HunterHunterForeverDB or HunterHunterForeverDB.quiverColorWarning ~= false
    optionsUI.quiverYellowText:SetShown(shown)
    optionsUI.quiverYellowInput:SetShown(shown)
    optionsUI.quiverRedText:SetShown(shown)
    optionsUI.quiverRedInput:SetShown(shown)
    for _, preview in ipairs(optionsUI.quiverPreviews) do preview:SetShown(shown) end
end
optionsUI.LayoutQuiverBlock = function()
    local labelWidth = math.ceil(math.max(optionsUI.quiverYellowText:GetStringWidth(), optionsUI.quiverRedText:GetStringWidth())) + 8
    local requiredBlockWidth = labelWidth + 10 + 70 + 14 + 140
    local requiredFrameWidth = 259 + requiredBlockWidth
    settingsFrame:SetWidth(math.max(620, requiredFrameWidth))
    optionsUI.quiverColorText:SetWidth(settingsFrame:GetWidth() - 290)
    optionsUI.quiverBlock:ClearAllPoints()
    optionsUI.quiverBlock:SetPoint("TOPLEFT", optionsUI.quiverColorText, "BOTTOMLEFT", -18, -10)
    optionsUI.quiverBlock:SetWidth(settingsFrame:GetWidth() - 259)
    optionsUI.quiverYellowText:SetWidth(labelWidth)
    optionsUI.quiverRedText:SetWidth(labelWidth)
    optionsUI.quiverYellowInput:ClearAllPoints()
    optionsUI.quiverYellowInput:SetPoint("LEFT", optionsUI.quiverYellowText, "RIGHT", 10, 0)
    optionsUI.quiverRedInput:ClearAllPoints()
    optionsUI.quiverRedInput:SetPoint("LEFT", optionsUI.quiverRedText, "RIGHT", 10, 0)
end
optionsUI.CommitQuiverThresholds = function()
    HunterHunterForeverDB = HunterHunterForeverDB or {}
    local yellow = math.max(1, tonumber(optionsUI.quiverYellowInput:GetText()) or HunterHunterForeverDB.quiverYellowThreshold or 1000)
    local red = math.max(1, tonumber(optionsUI.quiverRedInput:GetText()) or HunterHunterForeverDB.quiverRedThreshold or 200)
    red = math.min(red, yellow)
    HunterHunterForeverDB.quiverYellowThreshold = yellow
    HunterHunterForeverDB.quiverRedThreshold = red
    optionsUI.quiverYellowInput:SetText(yellow)
    optionsUI.quiverRedInput:SetText(red)
    if UpdateAmmoCount then UpdateAmmoCount() end
end
optionsUI.quiverYellowInput:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
optionsUI.quiverYellowInput:SetScript("OnEditFocusLost", optionsUI.CommitQuiverThresholds)
optionsUI.quiverRedInput:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
optionsUI.quiverRedInput:SetScript("OnEditFocusLost", optionsUI.CommitQuiverThresholds)
optionsUI.quiverColorButton:SetScript("OnClick", function(self)
    HunterHunterForeverDB = HunterHunterForeverDB or {}
    HunterHunterForeverDB.quiverColorWarning = self:GetChecked() and true or false
    optionsUI.RefreshQuiverThresholds()
    if UpdateAmmoCount then UpdateAmmoCount() end
end)
optionsUI.ammoQualityButton:SetScript("OnClick", function(self)
    HunterHunterForeverDB = HunterHunterForeverDB or {}
    HunterHunterForeverDB.ammoQualityWarning = self:GetChecked() and true or false
    if UpdateAmmoCount then UpdateAmmoCount() end
end)
optionsUI.onboardingButton:SetScript("OnClick", function(self)
    HunterHunterForeverDB = HunterHunterForeverDB or {}
    HunterHunterForeverDB.onboardingPulse = self:GetChecked() and true or false
    RefreshPetOnboardingPulse()
    if RefreshTargetOnboardingPulse then RefreshTargetOnboardingPulse() end
end)
optionsUI.learnedAlertButton:SetScript("OnClick", function(self)
    HunterHunterForeverDB = HunterHunterForeverDB or {}
    HunterHunterForeverDB.learnedAbilityAlert = self:GetChecked() and true or false
    if not HunterHunterForeverDB.learnedAbilityAlert and learnedAlert then learnedAlert:Hide() end
end)
optionsUI.petBarsButton:SetScript("OnClick", function(self)
    HunterHunterForeverDB = HunterHunterForeverDB or {}
    HunterHunterForeverDB.petProgressBars = self:GetChecked() and true or false
    if UpdateDisplay then UpdateDisplay() end
end)
optionsUI.hideInCombatButton:SetScript("OnClick", function(self)
    HunterHunterForeverDB = HunterHunterForeverDB or {}
    HunterHunterForeverDB.hideInCombat = self:GetChecked() and true or false
end)
optionsUI.RefreshTracking = function()
    local tracking = HunterHunterTracking
    local hasTalent = tracking and tracking.HasImprovedTracking()
    optionsUI.trackingWarningButton:SetEnabled(hasTalent == true)
    optionsUI.trackingWarningButton:SetChecked(hasTalent == true and HunterHunterForeverDB ~= nil and HunterHunterForeverDB.trackingWarning == true)
    optionsUI.trackingTalentText:SetText(hasTalent == true and "" or L("trackingTalentRequired"))
    local key = HunterHunterForeverDB and HunterHunterForeverDB.trackingKey
    if optionsUI.trackingKeyCapturing then
        optionsUI.trackingKeyButton:SetText(L("trackingKeyPrompt"))
    else
        optionsUI.trackingKeyButton:SetText((tracking and tracking.KeyText(key)) or L("trackingKeyNone"))
    end
end
optionsUI.trackingWarningButton:SetScript("OnClick", function(self)
    HunterHunterForeverDB = HunterHunterForeverDB or {}
    HunterHunterForeverDB.trackingWarning = self:GetChecked() and true or false
end)
optionsUI.StopKeyCapture = function()
    optionsUI.trackingKeyCapturing = false
    optionsUI.trackingKeyButton:EnableKeyboard(false)
    optionsUI.RefreshTracking()
end
optionsUI.trackingKeyButton:SetScript("OnClick", function(self, mouseButton)
    HunterHunterForeverDB = HunterHunterForeverDB or {}
    -- The mouse button that was just captured as a binding must not start a new capture or clear it.
    if optionsUI.trackingKeyJustCaptured then
        optionsUI.trackingKeyJustCaptured = nil
        return
    end
    if mouseButton == "RightButton" then
        HunterHunterForeverDB.trackingKey = nil
        if HunterHunterTracking then HunterHunterTracking.ApplyBinding() end
        optionsUI.StopKeyCapture()
        return
    end
    optionsUI.trackingKeyCapturing = true
    self:EnableKeyboard(true)
    optionsUI.RefreshTracking()
end)
optionsUI.trackingKeyButton:SetScript("OnKeyDown", function(self, key)
    if not optionsUI.trackingKeyCapturing then return end
    if key == "ESCAPE" then
        optionsUI.StopKeyCapture()
        return
    end
    if key == "LSHIFT" or key == "RSHIFT" or key == "LCTRL" or key == "RCTRL" or key == "LALT" or key == "RALT" then
        return
    end
    optionsUI.SaveTrackingKey(key)
end)
optionsUI.SaveTrackingKey = function(key)
    local prefix = (IsAltKeyDown() and "ALT-" or "") .. (IsControlKeyDown() and "CTRL-" or "") .. (IsShiftKeyDown() and "SHIFT-" or "")
    HunterHunterForeverDB = HunterHunterForeverDB or {}
    HunterHunterForeverDB.trackingKey = prefix .. key
    if HunterHunterTracking then HunterHunterTracking.ApplyBinding() end
    optionsUI.StopKeyCapture()
end
-- Mouse buttons and wheel while capturing (over the button). Left and right buttons need a
-- modifier, since a plain left click starts the capture and a plain right click clears the key.
optionsUI.trackingMouseKeys = {
    LeftButton = "BUTTON1", RightButton = "BUTTON2", MiddleButton = "BUTTON3",
    Button4 = "BUTTON4", Button5 = "BUTTON5",
}
optionsUI.trackingKeyButton:HookScript("OnMouseDown", function(self, mouseButton)
    if not optionsUI.trackingKeyCapturing then return end
    local key = optionsUI.trackingMouseKeys[mouseButton]
    if not key then return end
    local hasModifier = IsAltKeyDown() or IsControlKeyDown() or IsShiftKeyDown()
    if (mouseButton == "LeftButton" or mouseButton == "RightButton") and not hasModifier then return end
    if mouseButton == "LeftButton" or mouseButton == "RightButton" then
        optionsUI.trackingKeyJustCaptured = true
    end
    optionsUI.SaveTrackingKey(key)
end)
optionsUI.trackingKeyButton:EnableMouseWheel(true)
optionsUI.trackingKeyButton:SetScript("OnMouseWheel", function(self, delta)
    if not optionsUI.trackingKeyCapturing then return end
    optionsUI.SaveTrackingKey(delta > 0 and "MOUSEWHEELUP" or "MOUSEWHEELDOWN")
end)
optionsUI.trackingKeyButton:SetScript("OnHide", function()
    if optionsUI.trackingKeyCapturing then optionsUI.StopKeyCapture() end
end)
settingsButton:SetScript("OnClick", function()
    HunterHunterForeverDB = HunterHunterForeverDB or {}
    HunterHunterForeverDB.settingsButtonViewed = true
    RefreshPetOnboardingPulse()
    languageUI.germanButton:SetChecked(GetLanguage() == "deDE")
    languageUI.englishButton:SetChecked(GetLanguage() == "enUS")
    languageUI.frenchButton:SetChecked(GetLanguage() == "frFR")
    helpUI:Select("helpPet")
    if not settingsFrame:IsShown() or selectedPage ~= "help" then
        settingsFrame:ClearAllPoints()
        settingsFrame:SetPoint("LEFT", petInfo, "RIGHT", 14, 0)
    end
    ToggleSettings("help")
end)
SelectSettingsPage("overview")

local petModel = CreateFrame("PlayerModel", nil, petInfo)
petModel:SetSize(160, 125)
petModel:SetPoint("TOP", 0, -64)
local modelPetGUID

local primaryStatLines = {}
local primaryStatLabelTexts = {}
local primaryStatLabels = {
    { id = "Stärke", key = "strength" }, { id = "Beweglichkeit", key = "agility" },
    { id = "Ausdauer", key = "stamina" }, { id = "Intelligenz", key = "intellect" },
    { id = "Willenskraft", key = "spirit" },
}
for index, stat in ipairs(primaryStatLabels) do
    local labelText = petInfo:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    labelText:SetPoint("TOPLEFT", 40, -69 - ((index - 1) * 18))
    labelText:SetText(L(stat.key))
    labelText:SetTextColor(1, 0.82, 0)
    primaryStatLabelTexts[index] = labelText

    local valueText = petInfo:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    valueText:SetPoint("TOPLEFT", 138, -69 - ((index - 1) * 18))
    primaryStatLines[stat.id] = valueText
end

local combatStatLines = {}
local combatStatLabelTexts = {}
local combatStatLabels = {
    { id = "Angriffskraft", key = "attackPower" }, { id = "Schaden", key = "damage" },
    { id = "Zauberbonus", key = "spellBonus" }, { id = "Rüstung", key = "armor" },
    { id = "Angriffstempo", key = "attackSpeed" },
}
for index, stat in ipairs(combatStatLabels) do
    local labelText = petInfo:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    labelText:SetPoint("TOPLEFT", 322, -69 - ((index - 1) * 18))
    labelText:SetText(L(stat.key))
    labelText:SetTextColor(1, 0.82, 0)
    combatStatLabelTexts[index] = labelText

    local valueText = petInfo:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    valueText:SetPoint("TOPLEFT", 420, -69 - ((index - 1) * 18))
    combatStatLines[stat.id] = valueText
end

local resistanceValues = {}
local resistanceTitle = petInfo:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
resistanceTitle:SetPoint("TOPLEFT", 360, -397)
resistanceTitle:SetText("Widerst\195\164nde")

local resistances = {
    { key = "Arkan", localeKey = "arcane", icon = "Interface\\Icons\\Spell_Nature_WispSplode" },
    { key = "Feuer", localeKey = "fire", icon = "Interface\\Icons\\Spell_Fire_Fire" },
    { key = "Natur", localeKey = "nature", icon = "Interface\\Icons\\Spell_Nature_ProtectionformNature" },
    { key = "Frost", localeKey = "frost", icon = "Interface\\Icons\\Spell_Frost_FrostWard" },
    { key = "Schatten", localeKey = "shadow", icon = "Interface\\Icons\\Spell_Shadow_AntiShadow" },
}
for index, resistance in ipairs(resistances) do
    local icon = petInfo:CreateTexture(nil, "ARTWORK")
    icon:SetSize(20, 20)
    icon:SetPoint("TOPLEFT", 360, -416 - ((index - 1) * 23))
    icon:SetTexture(resistance.icon)
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

    local valueText = petInfo:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    valueText:SetPoint("LEFT", icon, "RIGHT", 5, 0)
    resistanceValues[resistance.key] = valueText
end

local abilityDivider = petInfo:CreateTexture(nil, "BACKGROUND")
abilityDivider:SetWidth(1)
abilityDivider:SetColorTexture(0.45, 0.45, 0.45, 0.35)

local function CreateAbilityGroup(title, x)
    local group = {}
    group.title = petInfo:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    group.title:SetPoint("TOPLEFT", x, -283)
    group.title:SetWidth(210)
    group.title:SetJustifyH("CENTER")
    group.title:SetText(title)

    group.buttons = {}
    for index = 1, 10 do
        local button = CreateFrame("Button", nil, petInfo)
        button:SetSize(32, 32)
        button:SetPoint("TOPLEFT", x + 4 + (((index - 1) % 5) * 39), -303 - (math.floor((index - 1) / 5) * 39))
        button:EnableMouse(true)

        button.icon = button:CreateTexture(nil, "ARTWORK")
        button.icon:SetAllPoints()
        button.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

        button.rank = button:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
        button.rank:SetPoint("BOTTOMRIGHT", 1, -1)

        button.knownFill = button:CreateTexture(nil, "OVERLAY")
        button.knownFill:SetPoint("TOPLEFT", 0, 0)
        button.knownFill:SetPoint("BOTTOMRIGHT", 0, 0)
        button.knownFill:SetColorTexture(0.05, 0.8, 0.15, 0.3)
        button.knownFill:Hide()

        button.knownPulse = button.knownFill:CreateAnimationGroup()
        local pulseOut = button.knownPulse:CreateAnimation("Alpha")
        pulseOut:SetFromAlpha(0.35)
        pulseOut:SetToAlpha(1)
        pulseOut:SetDuration(1.2)
        pulseOut:SetOrder(1)
        pulseOut:SetSmoothing("IN_OUT")
        local pulseIn = button.knownPulse:CreateAnimation("Alpha")
        pulseIn:SetFromAlpha(1)
        pulseIn:SetToAlpha(0.35)
        pulseIn:SetDuration(1.2)
        pulseIn:SetOrder(2)
        pulseIn:SetSmoothing("IN_OUT")
        button.knownPulse:SetLooping("REPEAT")

        button.knownBorder = button:CreateTexture(nil, "OVERLAY")
        button.knownBorder:SetTexture("Interface\\Buttons\\UI-ActionButton-Border")
        button.knownBorder:SetBlendMode("ADD")
        button.knownBorder:SetPoint("CENTER")
        button.knownBorder:SetSize(54, 54)
        button.knownBorder:Hide()

        button.borderLines = {}
        for borderIndex = 1, 4 do
            local line = button:CreateTexture(nil, "OVERLAY")
            line:SetColorTexture(0.65, 0.65, 0.65, 1)
            button.borderLines[borderIndex] = line
        end
        button.borderLines[1]:SetPoint("TOPLEFT", -2, 2)
        button.borderLines[1]:SetPoint("TOPRIGHT", 2, 2)
        button.borderLines[1]:SetHeight(1)
        button.borderLines[2]:SetPoint("BOTTOMLEFT", -2, -2)
        button.borderLines[2]:SetPoint("BOTTOMRIGHT", 2, -2)
        button.borderLines[2]:SetHeight(1)
        button.borderLines[3]:SetPoint("TOPLEFT", -2, 2)
        button.borderLines[3]:SetPoint("BOTTOMLEFT", -2, -2)
        button.borderLines[3]:SetWidth(1)
        button.borderLines[4]:SetPoint("TOPRIGHT", 2, 2)
        button.borderLines[4]:SetPoint("BOTTOMRIGHT", 2, -2)
        button.borderLines[4]:SetWidth(1)
        for _, line in ipairs(button.borderLines) do
            line:Hide()
        end
        button:Hide()
        group.buttons[index] = button
    end
    return group
end

local trainerAbilityGroup = CreateAbilityGroup(L("trainerAvailable"), 12)
local wildAbilityGroup = CreateAbilityGroup(L("tameOthers"), 258)

local petInfoPinned = false

local function SetAbilityMouseEnabled(enabled)
    for _, group in ipairs({ trainerAbilityGroup, wildAbilityGroup }) do
        for _, button in ipairs(group.buttons) do
            button:EnableMouse(enabled)
        end
    end
end

local function UnpinPetInfo()
    petInfoPinned = false
    GameTooltip:Hide()
    petInfo:Hide()
end

table.insert(UISpecialFrames, petInfo:GetName())
petInfo:SetScript("OnHide", function()
    petInfoPinned = false
    petInfo.hhOutsideSince = nil
    GameTooltip:Hide()
end)
WorldFrame:HookScript("OnMouseDown", UnpinPetInfo)
hooksecurefunc("ShowUIPanel", function(panel)
    if panel ~= settingsFrame and petInfo:IsShown() then
        UnpinPetInfo()
    end
end)

local infoLines = {}
local infoLineLabels = {}
local lineLabels = {
    { id="Familie", key="family" }, { id="Rolle", key="role" }, { id="Zufriedenheit", key="happiness" },
    { id="Schaden", key="damage" }, { id="Loyalität", key="loyalty" },
    { id="Trainingspunkte", key="trainingPoints" }, { id="Futter", key="food" },
}
for index, label in ipairs(lineLabels) do
    local labelText = petInfo:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    labelText:SetPoint("TOPLEFT", 14, -412 - ((index - 1) * 15))
    labelText:SetText(L(label.key))
    labelText:SetTextColor(1, 0.82, 0)
    infoLineLabels[index] = labelText

    local valueText = petInfo:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    valueText:SetPoint("TOPRIGHT", -14, -412 - ((index - 1) * 15))
    valueText:SetWidth(205)
    valueText:SetJustifyH("LEFT")
    infoLines[label.id] = valueText
end

local loyaltyTrendButton = CreateFrame("Frame", nil, petInfo)
loyaltyTrendButton:SetSize(15, 15)
loyaltyTrendButton:EnableMouse(true)
loyaltyTrendButton:Hide()

local loyaltyTrendIcon = loyaltyTrendButton:CreateTexture(nil, "OVERLAY")
loyaltyTrendIcon:SetAllPoints()

local loyaltyTrendDirection
loyaltyTrendButton:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    if loyaltyTrendDirection == "up" then
        GameTooltip:AddLine(L("loyaltyUp"), 0.2, 1, 0.2)
        GameTooltip:AddLine(L("loyaltyUpText"), 1, 1, 1, true)
        GameTooltip:AddLine(L("loyaltyUpHelp"), 0.8, 0.8, 0.8, true)
    elseif loyaltyTrendDirection == "down" then
        GameTooltip:AddLine(L("loyaltyDown"), 1, 0.2, 0.2)
        GameTooltip:AddLine(L("loyaltyDownText"), 1, 1, 1, true)
        GameTooltip:AddLine(L("loyaltyDownHelp"), 0.8, 0.8, 0.8, true)
    else
        GameTooltip:AddLine(L("loyaltyNeutral"), 0.8, 0.8, 0.8)
        GameTooltip:AddLine(L("loyaltyNeutralText"), 1, 1, 1, true)
        GameTooltip:AddLine(L("loyaltyNeutralHelp"), 0.8, 0.8, 0.8, true)
    end
    GameTooltip:Show()
end)
loyaltyTrendButton:SetScript("OnLeave", GameTooltip_Hide)

local infoXPLabel = petInfo:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
infoXPLabel:SetPoint("TOPLEFT", 14, -330)
infoXPLabel:SetText(L("experience"))

local infoXPText = petInfo:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
infoXPText:SetPoint("TOPRIGHT", -14, -330)

local infoXPBar, infoXPBackground = CreateBar(petInfo, 10)
infoXPBar:SetPoint("TOPLEFT", 14, -346)
infoXPBar:SetPoint("TOPRIGHT", -14, -346)
infoXPBar:SetStatusBarColor(0.58, 0.55, 1.00)
infoXPBackground:SetColorTexture(0.20, 0.18, 0.38, 0.95)

local infoLoyaltyLabel = petInfo:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
infoLoyaltyLabel:SetPoint("TOPLEFT", 14, -370)
infoLoyaltyLabel:SetText(L("loyalty"))

local infoLoyaltyText = petInfo:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
infoLoyaltyText:SetPoint("TOPRIGHT", -14, -370)

local infoLoyaltyBar, infoLoyaltyBackground = CreateBar(petInfo, 10)
infoLoyaltyBar:SetPoint("TOPLEFT", 14, -386)
infoLoyaltyBar:SetPoint("TOPRIGHT", -14, -386)
infoLoyaltyBar:SetMinMaxValues(0, 6)
infoLoyaltyBackground:SetColorTexture(0.12, 0.12, 0.12, 0.95)

local infoLoyaltyBarText = infoLoyaltyBar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
infoLoyaltyBarText:SetPoint("CENTER", 0, 0)
infoLoyaltyBarText:SetTextColor(1, 1, 1)

local function GetFoodText()
    -- WoW Forever: GetPetFoodTypes may be missing; try the C_PetInfo variant without erroring.
    local getFoodTypes = GetPetFoodTypes or (C_PetInfo and C_PetInfo.GetPetFoodTypes)
    local foods = {}
    if type(getFoodTypes) == "function" then
        local results = { pcall(getFoodTypes) }
        if results[1] then
            table.remove(results, 1)
            foods = type(results[1]) == "table" and results[1] or results
        end
    end
    if #foods == 0 then
        return L("unknown")
    end

    for index, food in ipairs(foods) do
        foods[index] = FOOD_KEYS[food] and L(FOOD_KEYS[food]) or food
    end
    return table.concat(foods, ", ")
end

local function GetAvailableRank(name, petLevel)
    local availableRank = 0
    local nextLevel
    for rank, level in ipairs(ABILITY_LEVELS[name] or {}) do
        if petLevel >= level then
            availableRank = rank
        else
            nextLevel = level
            break
        end
    end
    return availableRank, nextLevel
end

local abilityTooltipDivider = GameTooltip:CreateTexture(nil, "ARTWORK")
abilityTooltipDivider:SetColorTexture(0.45, 0.45, 0.45, 0.8)
abilityTooltipDivider:SetHeight(1)
abilityTooltipDivider:Hide()
GameTooltip:HookScript("OnTooltipCleared", function() abilityTooltipDivider:Hide() end)

local function ShowAbilityTooltip(button)
    local data = button.data
    if not data then
        return
    end

    abilityTooltipDivider:Hide()
    GameTooltip:SetOwner(button, "ANCHOR_RIGHT")
    GameTooltip:AddLine(DisplayAbilityName(data.name), 1, 0.82, 0)
    local description = GetAbilityDescription(data)
    if description then
        GameTooltip:AddLine(description, 1, 1, 1, true)
    end
    GameTooltip:AddDoubleLine(L("abilityRank"), data.learnedRank .. " / " .. data.maxRank, 1, 1, 1, 1, 1, 1)
    local learnedText
    if data.unit == "target" then
        learnedText = data.learnedRank > 0 and L("detectedWild") or L("notDetectedWild")
    else
        learnedText = data.learnedRank > 0 and L("learnedPet") or L("notLearnedPet")
    end
    GameTooltip:AddLine(learnedText, data.learnedRank > 0 and 0.2 or 1, data.learnedRank > 0 and 1 or 0.35, 0.2)
    if data.source == "trainer" then
        GameTooltip:AddDoubleLine(L("trainerLearnable"), L("yes"), 1, 1, 1, 0.2, 1, 0.2)
    elseif data.source == "wild" and data.unit ~= "target" then
        local hunterKnownRank = data.hunterKnownRank or math.max(GetHunterKnownRank(data.name), GetLiveTrainingRank(data.name))
        local hunterKnown = hunterKnownRank > 0
        local hunterKnownText = hunterKnown and (L("yes") .. " (" .. L("rank") .. " " .. hunterKnownRank .. ")") or L("no")
        GameTooltip:AddDoubleLine(L("unlockedHunter"), hunterKnownText, 1, 1, 1, hunterKnown and 0.2 or 1, hunterKnown and 1 or 0.25, 0.2)
    end

    if data.learnedRank < data.maxRank then
        GameTooltip:AddLine(" ")
        if IsShiftKeyDown() then
            GameTooltip:AddLine(L("higherRanks"), 1, 0.82, 0)
            for rank = data.learnedRank + 1, data.maxRank do
                local level = data.levels and data.levels[rank]
                local cost = data.costs and data.costs[rank]
                local wildSource = data.source == "wild" and GetWildAbilitySource(data.name, rank)
                if wildSource then
                    level = wildSource[1] or level
                end

                local parts = { "R" .. rank }
                if level then
                    table.insert(parts, L("level") .. " " .. level)
                end
                if data.source == "trainer" then
                    table.insert(parts, L("petTrainer"))
                elseif wildSource and #wildSource > 1 then
                    local sourceBeast = wildSource[2]
                    local sourceName = ForeverCompat.DataLanguage(GetLanguage()) == "enUS" and sourceBeast.en or sourceBeast.name
                    table.insert(parts, sourceName .. " (" .. TranslateZoneList(sourceBeast.zone) .. ")")
                    local additionalSources = (wildSource.total or (#wildSource - 1)) - 1
                    if additionalSources > 0 then
                        table.insert(parts, "+" .. additionalSources .. " " .. L("more"))
                    end
                elseif wildSource then
                    local sourceKey = CanonicalAbilityName(data.name) .. ":" .. rank
                    table.insert(parts, L(KNOWN_WILD_SOURCE_GAPS[sourceKey] and "noWildTrainingSource" or "noKnownSource"))
                else
                    table.insert(parts, L("unknownWildSource"))
                end
                if cost then
                    table.insert(parts, cost .. " TP")
                end
                GameTooltip:AddLine(table.concat(parts, " · "), 0.85, 0.85, 0.85, true)
            end
            GameTooltip:AddLine(L("directRank"), 0.6, 0.8, 1, true)
        else
            GameTooltip:AddLine(data.source == "trainer" and L("nextRanksTrainer") or L("nextRanksWild"), 1, 0.82, 0, true)
            GameTooltip:AddLine(L("holdShift"), 0.6, 0.8, 1, true)
        end
    end

    GameTooltip:AddLine(" ")
    local dividerAnchor = _G[GameTooltip:GetName() .. "TextLeft" .. GameTooltip:NumLines()]
    abilityTooltipDivider:ClearAllPoints()
    abilityTooltipDivider:SetPoint("LEFT", dividerAnchor, "LEFT", 0, 0)
    abilityTooltipDivider:SetPoint("RIGHT", GameTooltip, "RIGHT", -10, 0)
    abilityTooltipDivider:Show()
    GameTooltip:AddLine(L("rightClickAbilityLibrary"), 0.6, 0.8, 1, true)
    GameTooltip:AddLine(" ")
    local sourceText = data.source == "trainer" and L("petTrainer")
        or data.source == "creature" and L("creatureOnly")
        or L("tameAndFight")
    GameTooltip:AddDoubleLine(L("source"), sourceText, 1, 1, 1, 1, 1, 1)
    if data.source == "creature" then
        GameTooltip:AddLine(L("lostOnTame"), 1, 0.35, 0.25, true)
    end
    if data.families then
        GameTooltip:AddLine(L("learnableFrom") .. ": " .. (GetAbilityFamilyList(data.name) or data.families), 0.8, 0.8, 0.8, true)
    end
    GameTooltip:Show()
    button.lastShiftState = IsShiftKeyDown()
end

local function UpdateAbilityTooltipModifier(button)
    local shiftState = IsShiftKeyDown()
    if button.lastShiftState ~= shiftState and GameTooltip:IsOwned(button) then
        ShowAbilityTooltip(button)
    end
end

local function FillAbilityGroup(group, names, learned, source)
    for index, button in ipairs(group.buttons) do
        local name = names[index]
        if name then
            local known = learned[name]
            local learnedRank = known and known.rank or 0
            local maxRank = ABILITY_MAX_RANKS[name] or 1
            local hunterKnownRank = source == "wild" and math.max(GetHunterKnownRank(name), GetLiveTrainingRank(name)) or 0
            local bright, hunterKnowsAbility = HunterHunterAbilityVisualState.Resolve(learnedRank, hunterKnownRank, source)
            button.icon:SetTexture((known and known.icon) or ABILITY_ICONS[name] or "Interface\\Icons\\INV_Misc_QuestionMark")
            button.icon:SetDesaturated(not bright)
            button.icon:SetAlpha(bright and 1 or 0.35)
            button.rank:SetText(learnedRank .. "/" .. maxRank)
            if source == "wild" then
                button.knownBorder:Hide()
                button.knownPulse:Stop()
                button.knownFill:Hide()
                for _, line in ipairs(button.borderLines) do
                    if hunterKnowsAbility then
                        line:SetColorTexture(0.1, 1, 0.2, 1)
                        if line:GetWidth() <= 2 then
                            if _ == 1 or _ == 2 then line:SetHeight(2) else line:SetWidth(2) end
                        end
                    else
                        line:SetColorTexture(0.35, 0.35, 0.35, 0.9)
                        if _ == 1 or _ == 2 then line:SetHeight(1) else line:SetWidth(1) end
                    end
                    line:Show()
                end
            else
                button.knownBorder:Hide()
                button.knownFill:Hide()
                button.knownPulse:Stop()
                for _, line in ipairs(button.borderLines) do
                    line:Hide()
                end
            end
            local abilitySource = name == "Gift" and "creature" or TRAINER_NAMES[name] and "trainer" or "wild"
            button.data = {
                costs = ABILITY_COSTS[name],
                families = source == "wild" and WILD_SOURCE_FAMILIES[name] or nil,
                learnedRank = learnedRank,
                hunterKnownRank = hunterKnownRank,
                levels = ABILITY_LEVELS[name],
                maxRank = maxRank,
                name = name,
                source = source,
                spellID = known and known.spellID,
            }
            button:SetScript("OnEnter", ShowAbilityTooltip)
            button:SetScript("OnLeave", GameTooltip_Hide)
            button:SetScript("OnUpdate", UpdateAbilityTooltipModifier)
            button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
            button:SetScript("OnClick", function(self, mouseButton)
                if mouseButton == "RightButton" and self.data then
                    OpenAbilityLibrary(self.data.name)
                end
            end)
            button:Show()
        else
            button.data = nil
            button.knownBorder:Hide()
            button.knownFill:Hide()
            button.knownPulse:Stop()
            for _, line in ipairs(button.borderLines) do
                line:Hide()
            end
            button:Hide()
        end
    end
end

local function LayoutBars(y)
    infoXPLabel:ClearAllPoints()
    infoXPLabel:SetPoint("TOPLEFT", 14, y)
    infoXPText:ClearAllPoints()
    infoXPText:SetPoint("TOPRIGHT", -14, y)
    infoXPBar:ClearAllPoints()
    infoXPBar:SetPoint("TOPLEFT", 14, y - 16)
    infoXPBar:SetPoint("TOPRIGHT", -14, y - 16)

    infoLoyaltyLabel:ClearAllPoints()
    infoLoyaltyLabel:SetPoint("TOPLEFT", 14, y - 40)
    infoLoyaltyText:ClearAllPoints()
    infoLoyaltyText:SetPoint("TOPRIGHT", -14, y - 40)
    infoLoyaltyBar:ClearAllPoints()
    infoLoyaltyBar:SetPoint("TOPLEFT", 14, y - 56)
    infoLoyaltyBar:SetPoint("TOPRIGHT", -14, y - 56)

    return y - 82
end

local function LayoutDetails(detailsY)
    for index, label in ipairs(infoLineLabels) do
        label:ClearAllPoints()
        label:SetPoint("TOPLEFT", 14, detailsY - ((index - 1) * 15))
        local value = infoLines[lineLabels[index].id]
        if value then
            value:ClearAllPoints()
            value:SetPoint("TOPLEFT", 130, detailsY - ((index - 1) * 15))
        end
    end
    petInfo:SetHeight(math.max(-detailsY + (#infoLineLabels * 15) + 12, 539))
end

local function UpdateAbilities(family)
    local petSpells = {}
    -- WoW Forever: the spellbook API moved to C_SpellBook; keep the old one as a fallback.
    local petBank = Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Pet
    local useSpellBookAPI = C_SpellBook and C_SpellBook.HasPetSpells and C_SpellBook.GetSpellBookItemInfo and petBank
    local numSpells = 0
    if useSpellBookAPI then
        numSpells = C_SpellBook.HasPetSpells() or 0
    elseif type(HasPetSpells) == "function" then
        numSpells = HasPetSpells() or 0
    end
    for index = 1, numSpells do
        local name, rank, spellID, icon
        if useSpellBookAPI then
            local info = C_SpellBook.GetSpellBookItemInfo(index, petBank)
            if info then
                name, rank, spellID, icon = info.name, info.subName, info.spellID, info.iconID
            end
        elseif type(GetSpellBookItemName) == "function" then
            name, rank, spellID = GetSpellBookItemName(index, BOOKTYPE_PET)
            icon = GetSpellBookItemTexture(index, BOOKTYPE_PET)
        end
        if name then
            table.insert(petSpells, {
                name = name,
                icon = icon,
                rank = GetAbilityRank(name, rank),
                spellID = spellID,
            })
        end
    end
    local learned = HunterHunterAbilityLookup.Index(petSpells, CanonicalAbilityName)

    local localeIsGerman = GetLocale() == "deDE"
    local trainerAbilities = localeIsGerman and TRAINER_ABILITIES_DE or TRAINER_ABILITIES
    local wildAbilities = {}
    for _, name in ipairs(FAMILY_ABILITIES[family] or {}) do
        if not TRAINER_NAMES[name] then
            table.insert(wildAbilities, name)
        end
    end

    FillAbilityGroup(trainerAbilityGroup, trainerAbilities, learned, "trainer")
    FillAbilityGroup(wildAbilityGroup, wildAbilities, learned, "wild")
    abilityDivider:ClearAllPoints()
    abilityDivider:SetPoint("TOP", petInfo, "TOP", 0, -281)
    abilityDivider:SetPoint("BOTTOM", petInfo, "TOP", 0, -381)
    LayoutBars(-193)
    LayoutDetails(-397)
end

ShowPetInfo = function(self)
    if ForeverCompat.HideForCombat() then
        petInfo:Hide()
        return
    end
    if not UnitExists("pet") then
        return
    end

    local family = ForeverCompat.UnitCreatureFamily("pet")
    local happiness = HAPPINESS[currentHappiness]
    local totalTrainingPoints, spentTrainingPoints = SafeCall(GetPetTrainingPoints or (C_PetInfo and C_PetInfo.GetPetTrainingPoints))
    local availableTrainingPoints = totalTrainingPoints and (totalTrainingPoints - (spentTrainingPoints or 0)) or 0
    local loyaltyValue = tonumber(currentLoyaltyLevel) or 0
    local loyaltyDetails = loyaltyValue > 0 and (loyaltyValue .. "/6 - " .. L("loyalty" .. loyaltyValue)) or "-"
    local loyaltyColor = LOYALTY_COLORS[loyaltyValue] or LOYALTY_COLORS[1]
    local xpPercent = currentXPMax > 0 and math.floor((currentXP / currentXPMax) * 100 + 0.5) or 100
    local attackPowerBase, attackPowerBuff, attackPowerDebuff = ForeverCompat.Plain(UnitAttackPower("pet"))
    local minDamage, maxDamage = ForeverCompat.Plain(UnitDamage("pet"))
    local _, armor = ForeverCompat.Plain(UnitArmor("pet"))
    local attackSpeed = ForeverCompat.Plain(UnitAttackSpeed("pet"))
    local rangedAPBase, rangedAPBuff, rangedAPDebuff = ForeverCompat.Plain(UnitRangedAttackPower("player"))
    local spellBonus = ComputePetBonus and rangedAPBase and ForeverCompat.Plain(ComputePetBonus("PET_BONUS_RAP_TO_SPELLDMG", rangedAPBase + (rangedAPBuff or 0) + (rangedAPDebuff or 0)))

    for index, stat in ipairs(primaryStatLabels) do
        local _, effectiveStat = ForeverCompat.Plain(UnitStat("pet", index))
        primaryStatLines[stat.id]:SetText(effectiveStat or "-")
    end
    combatStatLines["Angriffskraft"]:SetText(attackPowerBase and (attackPowerBase + (attackPowerBuff or 0) + (attackPowerDebuff or 0)) or "-")
    combatStatLines["Schaden"]:SetText(minDamage and maxDamage and string.format("%.0f - %.0f", minDamage, maxDamage) or "-")
    combatStatLines["Zauberbonus"]:SetText(spellBonus and string.format("%.2f", spellBonus) or "-")
    combatStatLines["Rüstung"]:SetText(armor or "-")
    combatStatLines["Angriffstempo"]:SetText(attackSpeed and string.format("%.2f", attackSpeed) or "-")
    resistanceValues["Arkan"]:SetText(select(2, ForeverCompat.Plain(UnitResistance("pet", 6))) or "-")
    resistanceValues["Feuer"]:SetText(select(2, ForeverCompat.Plain(UnitResistance("pet", 2))) or "-")
    resistanceValues["Natur"]:SetText(select(2, ForeverCompat.Plain(UnitResistance("pet", 3))) or "-")
    resistanceValues["Frost"]:SetText(select(2, ForeverCompat.Plain(UnitResistance("pet", 4))) or "-")
    resistanceValues["Schatten"]:SetText(select(2, ForeverCompat.Plain(UnitResistance("pet", 5))) or "-")

    local currentKey, originKey = GetPetClassifications()
    local classification = CLASSIFICATIONS[currentKey] or CLASSIFICATIONS.normal
    local titleClassification = "|c" .. classification.color .. ClassificationName(classification) .. "|r"
    local originText
    if not originKey then
        originText = L("origin") .. ": " .. L("unknown")
    elseif originKey ~= currentKey then
        local origin = CLASSIFICATIONS[originKey] or CLASSIFICATIONS.normal
        originText = L("origin") .. ": |c" .. origin.color .. ClassificationName(origin) .. "|r"
    else
        originText = L("origin") .. ": |c" .. classification.color .. ClassificationName(classification) .. "|r"
    end
    infoTitle:SetText((ForeverCompat.Plain(UnitName("pet")) or "Begleiter") .. " " .. (ForeverCompat.Plain(UnitLevel("pet")) or "?") .. " (" .. titleClassification .. ")")
    infoClassification:SetText(originText)
    infoLines["Familie"]:SetText(family and DisplayFamilyName(family) or L("unknown"))
    infoLines["Rolle"]:SetText(DisplayRole(family))
    infoLines["Zufriedenheit"]:SetText(happiness and L(happiness.key) or "-")
    infoLines["Schaden"]:SetText(currentDamage and (currentDamage .. "%") or "-")
    infoLines["Loyalität"]:SetText(loyaltyDetails)
    loyaltyTrendButton:ClearAllPoints()
    loyaltyTrendButton:SetPoint("LEFT", infoLines["Loyalität"], "LEFT", infoLines["Loyalität"]:GetStringWidth() + 4, 0)
    if currentLoyaltyRate and currentLoyaltyRate > 0 then
        loyaltyTrendDirection = "up"
        loyaltyTrendIcon:SetTexture("Interface\\Buttons\\UI-ScrollBar-ScrollUpButton-Up")
        loyaltyTrendIcon:SetVertexColor(0.2, 1, 0.2)
    elseif currentLoyaltyRate and currentLoyaltyRate < 0 then
        loyaltyTrendDirection = "down"
        loyaltyTrendIcon:SetTexture("Interface\\Buttons\\UI-ScrollBar-ScrollDownButton-Up")
        loyaltyTrendIcon:SetVertexColor(1, 0.2, 0.2)
    else
        loyaltyTrendDirection = "neutral"
        loyaltyTrendIcon:SetTexture("Interface\\Buttons\\UI-MinusButton-Up")
        loyaltyTrendIcon:SetVertexColor(0.7, 0.7, 0.7)
    end
    loyaltyTrendButton:Show()
    if availableTrainingPoints < 0 then
        infoLines["Trainingspunkte"]:SetText(availableTrainingPoints .. " (" .. L("throughAbilities") .. ")")
        infoLines["Trainingspunkte"]:SetTextColor(1, 0.25, 0.2)
    else
        infoLines["Trainingspunkte"]:SetText(availableTrainingPoints)
        infoLines["Trainingspunkte"]:SetTextColor(1, 1, 1)
    end
    infoLines["Futter"]:SetText(GetFoodText())
    UpdateAbilities(family)

    infoXPBar:SetMinMaxValues(0, math.max(currentXPMax, 1))
    infoXPBar:SetValue(currentXP)
    infoXPText:SetText(currentXPMax > 0 and (xpPercent .. "%") or L("max"))
    infoLoyaltyBar:SetValue(loyaltyValue)
    infoLoyaltyBar:SetStatusBarColor(unpack(loyaltyColor))
    infoLoyaltyText:SetText(loyaltyValue > 0 and (loyaltyValue .. "/6") or "-/6")
    local loyaltyName = loyaltyValue > 0 and L("loyalty" .. loyaltyValue) or "-"
    infoLoyaltyBarText:SetText(loyaltyValue > 0 and (loyaltyValue .. "/6 - " .. loyaltyName) or loyaltyName)

    if not petInfo:IsShown() then
        local cursorX, cursorY = GetCursorPosition()
        local scale = UIParent:GetEffectiveScale()
        petInfo:ClearAllPoints()
        petInfo:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", (cursorX / scale) + 12, (cursorY / scale) - 12)
    end
    local petGUID = ForeverCompat.Plain(UnitGUID("pet"))
    if modelPetGUID ~= petGUID then
        modelPetGUID = petGUID
        petModel:SetUnit("pet")
        petModel:SetPortraitZoom(0.1)
        petModel:SetRotation(0.35)
    end
    petInfo:Show()
end

local function HidePetInfo()
    -- OnUpdate below handles this reliably even when the info window overlaps the cursor.
end

local function PinPetInfo()
    if not UnitExists("pet") then
        return
    end
    HunterHunterForeverDB = HunterHunterForeverDB or {}
    HunterHunterForeverDB.petInfoViewed = true
    RefreshPetOnboardingPulse()
    ShowPetInfo(frame)
    petInfoPinned = true
end

-- Hover: the window is shown and closes as soon as the mouse leaves the pet frame, the bars and the window.
-- Click: the window stays pinned so abilities can be hovered; a click in the world or Escape closes it.
ForeverCompat.HoverPetInfo = function()
    if not UnitExists("pet") then
        return
    end
    HunterHunterForeverDB = HunterHunterForeverDB or {}
    HunterHunterForeverDB.petInfoViewed = true
    RefreshPetOnboardingPulse()
    ShowPetInfo(frame)
end

frame:SetScript("OnEnter", ForeverCompat.HoverPetInfo)
frame:SetScript("OnLeave", HidePetInfo)
frame:SetScript("OnMouseDown", PinPetInfo)
PetFrame:HookScript("OnEnter", ForeverCompat.HoverPetInfo)
PetFrame:HookScript("OnLeave", HidePetInfo)
PetFrame:HookScript("OnMouseDown", PinPetInfo)
if PetFrame then ForeverCompat.hookedPetFrames[PetFrame] = true end

local function IsCursorInside(region, cursorX, cursorY)
    local left, bottom, width, height = region:GetRect()
    return left and cursorX >= left and cursorX <= left + width
        and cursorY >= bottom and cursorY <= bottom + height
end

petInfo:SetScript("OnUpdate", function(self)
    local cursorX, cursorY = GetCursorPosition()
    local scale = UIParent:GetEffectiveScale()
    cursorX = cursorX / scale
    cursorY = cursorY / scale

    if not petInfoPinned
        and not IsCursorInside(ForeverCompat.currentPetAnchor or PetFrame, cursorX, cursorY)
        and not IsCursorInside(frame, cursorX, cursorY)
        and not IsCursorInside(petInfo, cursorX, cursorY) then
        self.hhOutsideSince = self.hhOutsideSince or GetTime()
        if GetTime() - self.hhOutsideSince > 0.3 then
            self:Hide()
        end
    else
        self.hhOutsideSince = nil
    end
end)

local targetInfo = CreateFrame("Frame", addonName .. "TargetInfo", UIParent, "BackdropTemplate")
targetInfo:SetSize(360, 491)
targetInfo:SetFrameStrata("DIALOG")
targetInfo:SetClampedToScreen(true)
targetInfo:SetBackdrop({
    bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
    edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
    tile = true,
    tileSize = 16,
    edgeSize = 16,
    insets = { left = 4, right = 4, top = 4, bottom = 4 },
})
targetInfo:SetBackdropColor(0.03, 0.03, 0.03, 0.96)
targetInfo:EnableMouse(true)
targetInfo:Hide()

local targetOnboardingPulse = CreateOnboardingPulse(TargetFrame, _G.TargetFramePortrait, 176, -48)

local function TargetIsBeast()
    local creatureType, creatureTypeID = UnitCreatureType("target")
    return ForeverCompat.Flag(UnitExists("target"), false) and not ForeverCompat.Flag(UnitIsPlayer("target"), true)
        and HunterHunterForeverUI.IsBeast(creatureType, creatureTypeID, _G.BEAST)
end

RefreshTargetOnboardingPulse = function()
    SetPulseShown(targetOnboardingPulse, HunterHunterOnboardingState.ShouldPulse(
        not HunterHunterForeverDB or HunterHunterForeverDB.onboardingPulse ~= false,
        HunterHunterForeverDB and HunterHunterForeverDB.targetInfoViewed,
        ForeverCompat.Flag(UnitExists("target"), false),
        TargetIsBeast()
    ))
end

local targetTitle = targetInfo:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
targetTitle:SetPoint("TOP", 0, -12)

targetInfo.addonLabel = targetInfo:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
targetInfo.addonLabel:SetPoint("TOP", targetTitle, "BOTTOM", 0, -2)
targetInfo.addonLabel:SetText("HunterHunter")
targetInfo.addonLabel:SetTextColor(0.55, 0.68, 0.78)
targetInfo.addonLabel:SetAlpha(0.55)

local targetModel = CreateFrame("PlayerModel", nil, targetInfo)
targetModel:SetSize(180, 145)
targetModel:SetPoint("TOP", 0, -52)

local targetStatValues = {}
local targetStatLabelTexts = {}
local targetStatLabels = { {id="Leben",key="health"}, {id="Schaden",key="damage"}, {id="Rüstung",key="armor"} }
for index, label in ipairs(targetStatLabels) do
    local labelText = targetInfo:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    labelText:SetPoint("TOPLEFT", 16, -84 - ((index - 1) * 22))
    labelText:SetText(L(label.key))
    targetStatLabelTexts[index] = labelText

    local valueText = targetInfo:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    valueText:SetPoint("TOPLEFT", 78, -84 - ((index - 1) * 22))
    targetStatValues[label.id] = valueText
end

local targetResistanceTitle = targetInfo:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
targetResistanceTitle:SetPoint("TOPRIGHT", -14, -57)
targetResistanceTitle:SetText("Widerst\195\164nde")

local targetResistanceValues = {}
for index, resistance in ipairs(resistances) do
    local icon = targetInfo:CreateTexture(nil, "ARTWORK")
    icon:SetSize(20, 20)
    icon:SetPoint("TOPRIGHT", -42, -74 - ((index - 1) * 23))
    icon:SetTexture(resistance.icon)
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

    local valueText = targetInfo:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    valueText:SetPoint("LEFT", icon, "RIGHT", 5, 0)
    targetResistanceValues[resistance.key] = valueText
end

local targetLabels = {}
local targetValues = {}
local targetDetailLabels = {
    {id="Familie",key="family"}, {id="Typ",key="type"}, {id="Zähmbar",key="tameable"},
    {id="Nahrung",key="diet"}, {id="Angriffstempo",key="attackSpeed"}, {id="Grund",key="reason"},
}
for index, label in ipairs(targetDetailLabels) do
    local labelText = targetInfo:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    labelText:SetPoint("TOPLEFT", 16, -202 - ((index - 1) * 18))
    labelText:SetText(L(label.key))
    targetLabels[index] = labelText

    local valueText = targetInfo:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    valueText:SetPoint("TOPLEFT", 105, -202 - ((index - 1) * 18))
    valueText:SetWidth(235)
    valueText:SetJustifyH("LEFT")
    targetValues[label.id] = valueText
end

local targetAbilityTitle = targetInfo:CreateFontString(nil, "OVERLAY", "GameFontNormal")
targetAbilityTitle:SetPoint("TOPLEFT", 16, -318)
targetAbilityTitle:SetText(L("possibleAbilities"))

local targetAbilityButtons = {}
for index = 1, 8 do
    local button = CreateFrame("Frame", nil, targetInfo)
    button:SetSize(30, 30)
    button:SetPoint("TOPLEFT", 16 + ((index - 1) * 40), -339)

    button.icon = button:CreateTexture(nil, "ARTWORK")
    button.icon:SetAllPoints()
    button.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

    button.rank = button:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
    button.rank:SetPoint("BOTTOMRIGHT", 1, -1)

    button.hunterKnownFill = button:CreateTexture(nil, "OVERLAY")
    button.hunterKnownFill:SetAllPoints()
    button.hunterKnownFill:SetColorTexture(0.05, 0.8, 0.15, 0.2)
    button.hunterKnownFill:Hide()

    button.hunterKnownPulse = button.hunterKnownFill:CreateAnimationGroup()
    local targetPulseOut = button.hunterKnownPulse:CreateAnimation("Alpha")
    targetPulseOut:SetFromAlpha(0.35)
    targetPulseOut:SetToAlpha(1)
    targetPulseOut:SetDuration(1.2)
    targetPulseOut:SetOrder(1)
    targetPulseOut:SetSmoothing("IN_OUT")
    local targetPulseIn = button.hunterKnownPulse:CreateAnimation("Alpha")
    targetPulseIn:SetFromAlpha(1)
    targetPulseIn:SetToAlpha(0.35)
    targetPulseIn:SetDuration(1.2)
    targetPulseIn:SetOrder(2)
    targetPulseIn:SetSmoothing("IN_OUT")
    button.hunterKnownPulse:SetLooping("REPEAT")

    button.hunterKnownBorder = {}
    for borderIndex = 1, 4 do
        local line = button:CreateTexture(nil, "OVERLAY")
        line:SetColorTexture(0.1, 1, 0.2, 0.8)
        button.hunterKnownBorder[borderIndex] = line
    end
    button.hunterKnownBorder[1]:SetPoint("TOPLEFT", -2, 2)
    button.hunterKnownBorder[1]:SetPoint("TOPRIGHT", 2, 2)
    button.hunterKnownBorder[1]:SetHeight(1)
    button.hunterKnownBorder[2]:SetPoint("BOTTOMLEFT", -2, -2)
    button.hunterKnownBorder[2]:SetPoint("BOTTOMRIGHT", 2, -2)
    button.hunterKnownBorder[2]:SetHeight(1)
    button.hunterKnownBorder[3]:SetPoint("TOPLEFT", -2, 2)
    button.hunterKnownBorder[3]:SetPoint("BOTTOMLEFT", -2, -2)
    button.hunterKnownBorder[3]:SetWidth(1)
    button.hunterKnownBorder[4]:SetPoint("TOPRIGHT", 2, 2)
    button.hunterKnownBorder[4]:SetPoint("BOTTOMRIGHT", 2, -2)
    button.hunterKnownBorder[4]:SetWidth(1)
    for _, line in ipairs(button.hunterKnownBorder) do
        line:Hide()
    end

    button.creatureBorder = {}
    for borderIndex = 1, 4 do
        local line = button:CreateTexture(nil, "OVERLAY")
        line:SetColorTexture(1, 0.12, 0.08, 1)
        button.creatureBorder[borderIndex] = line
    end
    button.creatureBorder[1]:SetPoint("TOPLEFT", -2, 2)
    button.creatureBorder[1]:SetPoint("TOPRIGHT", 2, 2)
    button.creatureBorder[1]:SetHeight(2)
    button.creatureBorder[2]:SetPoint("BOTTOMLEFT", -2, -2)
    button.creatureBorder[2]:SetPoint("BOTTOMRIGHT", 2, -2)
    button.creatureBorder[2]:SetHeight(2)
    button.creatureBorder[3]:SetPoint("TOPLEFT", -2, 2)
    button.creatureBorder[3]:SetPoint("BOTTOMLEFT", -2, -2)
    button.creatureBorder[3]:SetWidth(2)
    button.creatureBorder[4]:SetPoint("TOPRIGHT", 2, 2)
    button.creatureBorder[4]:SetPoint("BOTTOMRIGHT", 2, -2)
    button.creatureBorder[4]:SetWidth(2)
    for _, line in ipairs(button.creatureBorder) do
        line:Hide()
    end
    button:EnableMouse(true)
    button:SetScript("OnEnter", ShowAbilityTooltip)
    button:SetScript("OnLeave", GameTooltip_Hide)
    button:SetScript("OnUpdate", UpdateAbilityTooltipModifier)
    button:SetScript("OnMouseUp", function(self, mouseButton)
        if mouseButton == "RightButton" and self.data then
            OpenAbilityLibrary(self.data.name)
        end
    end)
    button:Hide()
    targetAbilityButtons[index] = button
end

local loreTitle = targetInfo:CreateFontString(nil, "OVERLAY", "GameFontNormal")
loreTitle:SetPoint("TOPLEFT", 16, -380)
loreTitle:SetText(L("beastLore"))

local loreText = targetInfo:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
loreText:SetPoint("TOPLEFT", 16, -401)
loreText:SetWidth(328)
loreText:SetJustifyH("LEFT")
loreText:SetJustifyV("TOP")

local scanTooltip = CreateFrame("GameTooltip", addonName .. "TargetScanTooltip", UIParent, "GameTooltipTemplate")
scanTooltip:SetOwner(UIParent, "ANCHOR_NONE")

local function TargetHasBeastLore()
    -- WoW Forever: UnitDebuff no longer exists; use C_UnitAuras when available.
    if C_UnitAuras and C_UnitAuras.GetDebuffDataByIndex then
        for index = 1, 40 do
            -- WoW Forever: when the target's auras are secret, the call itself raises an error; stop reading.
            local ok, aura = pcall(C_UnitAuras.GetDebuffDataByIndex, "target", index)
            if not ok or not aura then
                break
            end
            if ForeverCompat.Plain(aura.spellId) == 1462 then
                return true
            end
        end
        return false
    end
    if type(UnitDebuff) ~= "function" then
        return false
    end
    for index = 1, 40 do
        local name, _, _, _, _, _, _, _, _, spellID = UnitDebuff("target", index)
        if not name then
            break
        end
        if spellID == 1462 then
            return true
        end
    end
    return false
end

local function ReadTooltipLines(tooltip)
    local lines = {}
    local tameable
    for index = 1, tooltip:NumLines() do
        for _, side in ipairs({ "Left", "Right" }) do
            local line = _G[tooltip:GetName() .. "Text" .. side .. index]
            local text = line and line:GetText()
            if text and text ~= "" then
                local lower = text:lower()
                if lower:find("cannot be tamed", 1, true) or lower:find("nicht gez", 1, true)
                    or (lower:find("apprivois", 1, true) and lower:find("ne peut pas", 1, true)) then
                    tameable = false
                elseif lower:find("apprivois", 1, true) or lower:find("tameable", 1, true) or lower:find("z\195\164hmbar", 1, true) or lower:find("zaehmbar", 1, true) then
                    tameable = true
                end
                if index > 2 and not lower:find("level", 1, true) and not lower:find("stufe", 1, true) and not lower:find("niveau", 1, true) then
                    table.insert(lines, text)
                end
            end
        end
    end
    return tameable, lines
end

local function ReadTargetTooltip()
    scanTooltip:ClearLines()
    scanTooltip:SetUnit("target")
    local tameable, lines = ReadTooltipLines(scanTooltip)
    scanTooltip:Hide()

    local _, tooltipUnit = GameTooltip:GetUnit()
    if GameTooltip:IsShown() and tooltipUnit and ForeverCompat.Flag(UnitIsUnit(tooltipUnit, "target"), false) then
        local visibleTameable, visibleLines = ReadTooltipLines(GameTooltip)
        if visibleTameable ~= nil then
            tameable = visibleTameable
        end
        local seen = {}
        for _, text in ipairs(lines) do
            seen[text] = true
        end
        for _, text in ipairs(visibleLines) do
            if not seen[text] then
                table.insert(lines, text)
                seen[text] = true
            end
        end
    end
    return tameable, lines
end

local function GetTargetTameStatus(hasLore, databaseRecord)
    local creatureType, creatureTypeID = UnitCreatureType("target")
    local targetLevel = ForeverCompat.Plain(UnitLevel("target")) or 0
    if not HunterHunterForeverUI.IsBeast(creatureType, creatureTypeID, _G.BEAST) then
        return false, L("notTameable")
    end
    local family = ForeverCompat.UnitCreatureFamily("target")
    if targetLevel > (ForeverCompat.Plain(UnitLevel("player")) or 0) then
        if (databaseRecord and databaseRecord.tameable) or (family and FAMILY_ABILITIES[family]) then
            return true, L("tooHigh"), true
        end
        return nil, L("tooHigh"), true
    end
    if not hasLore then
        if databaseRecord and databaseRecord.tameable then
            return true, L("databaseTameable")
        end
        return nil, L("useLoreCheck")
    end
    if not family then
        return false, L("notTameableFamily")
    end
    if hasLore then
        local tameable = ReadTargetTooltip()
        if tameable == true then
            return true, L("yes")
        elseif tameable == false then
            return false, L("notTameable")
        end
    end
    return nil, L("useLoreReason")
end

local function UpdateTargetAbilities(family, hasLore, tooltipLines, databaseRecord)
    local abilities = {}
    for _, name in ipairs(FAMILY_ABILITIES[family] or {}) do
        table.insert(abilities, name)
    end
    local tooltipText = table.concat(tooltipLines or {}, " "):lower()
    local tooltipHasAbilityData = tooltipText:find("abilities", 1, true)
        or tooltipText:find("faehigkeiten", 1, true)
        or tooltipText:find("f\195\164higkeiten", 1, true)
        or tooltipText:find("begleiterf", 1, true)
    local databaseRanks = {}
    if databaseRecord and databaseRecord.abilities then
        for canonicalName, rank in pairs(databaseRecord.abilities) do
            local displayName = WILD_ABILITY_NAMES_DE[canonicalName] or canonicalName
            databaseRanks[displayName] = rank
            local alreadyListed = false
            for _, listedName in ipairs(abilities) do
                if WILD_ABILITY_KEYS[listedName] == canonicalName or listedName == displayName then
                    alreadyListed = true
                    break
                end
            end
            if not alreadyListed then
                table.insert(abilities, displayName)
            end
        end
    end

    local tooltipDetectedAbilities = {}
    local creatureOnlyAbilities = {}
    local tooltipAbilityIcons = {}
    if tooltipHasAbilityData then
        for _, parsedAbility in ipairs(HunterHunterTooltipAbilityParser.Parse(tooltipLines)) do
            local parsedName = parsedAbility.name
            local canonicalName = CanonicalAbilityName(parsedName)
            -- Bestiary lists trainable family abilities, not necessarily abilities carried by this NPC.
            if not WILD_ABILITY_NAMES_DE[canonicalName] and not TRAINER_NAMES[canonicalName] then
                local displayName = parsedName
                tooltipDetectedAbilities[displayName] = true
                tooltipAbilityIcons[displayName] = parsedAbility.icon
                local alreadyListed = false
                for _, listedName in ipairs(abilities) do
                    if CanonicalAbilityName(listedName) == canonicalName then
                        alreadyListed = true
                        break
                    end
                end
                if not alreadyListed then
                    table.insert(abilities, displayName)
                end
                creatureOnlyAbilities[displayName] = true
            end
        end
    end
    for index, button in ipairs(targetAbilityButtons) do
        local name = abilities[index]
        if name then
            local aliases = ABILITY_ALIASES[name] or { name:lower() }
            local matchPosition
            local matchedName
            if hasLore or tooltipHasAbilityData then
                for _, alias in ipairs(aliases) do
                    matchPosition = tooltipText:find(alias, 1, true)
                    if matchPosition then
                        matchedName = alias
                        break
                    end
                end
            end
            local canonicalName = WILD_ABILITY_KEYS[name] or name
            local databaseRank = databaseRanks[name] or (databaseRecord and databaseRecord.abilities and databaseRecord.abilities[canonicalName])
            local known = databaseRank ~= nil or tooltipDetectedAbilities[name] == true
            local rank
            if databaseRank then
                rank = tostring(databaseRank)
            elseif known then
                local followingText = tooltipText:sub(matchPosition + #matchedName)
                rank = followingText:match("rang%s*(%d+)") or followingText:match("rank%s*(%d+)")
            end
            local detectedRank = tonumber(rank) or (known and 1 or 0)

            button.icon:SetTexture(tooltipAbilityIcons[name] or (name == "Gift" and "Interface\\Icons\\Ability_PoisonSting") or ABILITY_ICONS[name] or "Interface\\Icons\\INV_Misc_QuestionMark")
            button.icon:SetDesaturated(not known)
            button.icon:SetAlpha(known and 1 or 0.35)
            button.rank:SetText(rank or (known and "1" or ""))
            local abilitySource = creatureOnlyAbilities[name] and "creature" or TRAINER_NAMES[name] and "trainer" or "wild"
            button.data = {
                costs = ABILITY_COSTS[name],
                families = WILD_SOURCE_FAMILIES[name],
                learnedRank = detectedRank,
                levels = ABILITY_LEVELS[name],
                maxRank = ABILITY_MAX_RANKS[name] or 1,
                name = name,
                source = abilitySource,
                unit = "target",
            }
            local hunterKnowsRank = abilitySource ~= "creature" and IsHunterAbilityKnown(name, detectedRank, abilitySource)
            button.hunterKnownPulse:Stop()
            button.hunterKnownFill:Hide()
            for _, line in ipairs(button.hunterKnownBorder) do
                line:SetShown(hunterKnowsRank)
            end
            for _, line in ipairs(button.creatureBorder) do
                line:SetShown(abilitySource == "creature")
            end
            button:Show()
        else
            button.data = nil
            button.hunterKnownPulse:Stop()
            button.hunterKnownFill:Hide()
            for _, line in ipairs(button.hunterKnownBorder) do
                line:Hide()
            end
            for _, line in ipairs(button.creatureBorder) do
                line:Hide()
            end
            button:Hide()
        end
    end

end

local function UpdateTargetStats(hasLore)
    local maxHealth = ForeverCompat.Plain(UnitHealthMax("target"))
    targetStatValues["Leben"]:SetText(maxHealth or "-")

    if not hasLore then
        targetStatValues["Schaden"]:SetText("?")
        targetStatValues["Rüstung"]:SetText("?")
        for _, resistance in ipairs(resistances) do
            targetResistanceValues[resistance.key]:SetText("?")
        end
        return
    end

    local minDamage, maxDamage, _, _, positiveDamage, negativeDamage, damagePercent = ForeverCompat.Plain(UnitDamage("target"))
    local baseArmor = ForeverCompat.Plain(UnitArmor("target"))

    damagePercent = damagePercent and damagePercent ~= 0 and damagePercent or 1
    local damageModifier = (positiveDamage or 0) + (negativeDamage or 0)
    local baseMinDamage = ((minDamage or 0) / damagePercent) - damageModifier
    local baseMaxDamage = ((maxDamage or 0) / damagePercent) - damageModifier

    targetStatValues["Schaden"]:SetText(minDamage and maxDamage and string.format("%.0f - %.0f", baseMinDamage, baseMaxDamage) or L("unknown"))
    targetStatValues["Rüstung"]:SetText(baseArmor or L("unknown"))
    targetResistanceValues["Arkan"]:SetText(ForeverCompat.Plain(UnitResistance("target", 6)) or "-")
    targetResistanceValues["Feuer"]:SetText(ForeverCompat.Plain(UnitResistance("target", 2)) or "-")
    targetResistanceValues["Natur"]:SetText(ForeverCompat.Plain(UnitResistance("target", 3)) or "-")
    targetResistanceValues["Frost"]:SetText(ForeverCompat.Plain(UnitResistance("target", 4)) or "-")
    targetResistanceValues["Schatten"]:SetText(ForeverCompat.Plain(UnitResistance("target", 5)) or "-")
end

local targetModelGUID
local function ShowTargetInfo()
    if ForeverCompat.HideForCombat() then
        targetInfo:Hide()
        return
    end
    local creatureType, creatureTypeID = UnitCreatureType("target")
    if not ForeverCompat.Flag(UnitExists("target"), false) or not HunterHunterForeverUI.IsBeast(creatureType, creatureTypeID, _G.BEAST) or ForeverCompat.Flag(UnitIsPlayer("target"), true) or ForeverCompat.Flag(UnitPlayerControlled("target"), true) then
        targetInfo:Hide()
        return
    end
    HunterHunterForeverDB = HunterHunterForeverDB or {}
    HunterHunterForeverDB.targetInfoViewed = true
    RefreshTargetOnboardingPulse()

    local classificationKey = ForeverCompat.Plain(UnitClassification("target")) or "normal"
    local classification = CLASSIFICATIONS[classificationKey] or CLASSIFICATIONS.normal
    local hasLore = TargetHasBeastLore()
    local npcID = GetNPCID("target")
    local databaseRecord = npcID and _G.HunterHunterWildBeasts and _G.HunterHunterWildBeasts[npcID]
    local tameable, reason, levelTooHigh = GetTargetTameStatus(hasLore, databaseRecord)
    local family = ForeverCompat.UnitCreatureFamily("target")
    local _, tooltipLines = ReadTargetTooltip()

    local targetDisplayName = GetLanguage() ~= "frFR" and databaseRecord and (GetLanguage() == "enUS" and databaseRecord.en or databaseRecord.name) or ForeverCompat.Plain(UnitName("target")) or L("beast")
    targetTitle:SetText(targetDisplayName .. " " .. (ForeverCompat.Plain(UnitLevel("target")) or "?") .. " |c" .. classification.color .. "(" .. ClassificationName(classification) .. ")|r")
    local databaseFamily = databaseRecord and databaseRecord.family
    targetValues["Familie"]:SetText(DisplayFamilyName(family or databaseFamily or L("unknown")))
    targetValues["Typ"]:SetText(L("beast"))
    targetValues["Nahrung"]:SetText(databaseRecord and TranslateFoodList(databaseRecord.diet) or L("unknown"))
    targetValues["Angriffstempo"]:SetText(databaseRecord and databaseRecord.speed and string.format("%.2f", databaseRecord.speed) or L("unknown"))
    if tameable == true and levelTooHigh then
        targetValues["Zähmbar"]:SetText("|cff33ff33" .. L("yes") .. "|r |cffff3333(" .. L("tooHigh") .. ")|r")
        targetValues["Grund"]:SetText("")
        targetLabels[6]:Hide()
        targetValues["Grund"]:Hide()
    else
        targetValues["Zähmbar"]:SetText(tameable == true and ("|cff33ff33" .. L("yes") .. "|r") or tameable == false and ("|cffff3333" .. L("no") .. "|r") or ("|cffffcc33" .. L("unknown") .. "|r"))
        targetLabels[6]:Show()
        targetValues["Grund"]:Show()
        targetValues["Grund"]:SetText(reason)
    end
    local showReason = targetLabels[6]:IsShown() and reason ~= L("databaseTameable")
    targetLabels[6]:SetShown(showReason)
    targetValues["Grund"]:SetShown(showReason)
    targetAbilityTitle:ClearAllPoints()
    targetAbilityTitle:SetPoint("TOPLEFT", 16, showReason and -318 or -300)
    for index, button in ipairs(targetAbilityButtons) do
        button:ClearAllPoints()
        button:SetPoint("TOPLEFT", 16 + ((index - 1) * 40), showReason and -339 or -321)
    end
    UpdateTargetAbilities(family, hasLore, tooltipLines, databaseRecord)
    UpdateTargetStats(hasLore)

    if databaseRecord then
        loreTitle:Hide()
        loreText:Hide()
        targetInfo:SetHeight(showReason and 397 or 379)
    elseif hasLore then
        loreTitle:Show()
        loreText:Show()
        targetInfo:SetHeight(491)
        loreTitle:SetText(L("beastLore"))
        if #tooltipLines > 0 then
            loreText:SetText(table.concat(tooltipLines, "\n"))
        else
            loreText:SetText(L("loreNoData"))
        end
    else
        loreTitle:Show()
        loreText:Show()
        targetInfo:SetHeight(491)
        loreTitle:SetText(L("beastLore"))
        loreText:SetText(L("useBeastLore"))
    end

    if not targetInfo:IsShown() then
        local cursorX, cursorY = GetCursorPosition()
        local scale = UIParent:GetEffectiveScale()
        targetInfo:ClearAllPoints()
        targetInfo:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", (cursorX / scale) + 12, (cursorY / scale) - 12)
    end
    local guid = ForeverCompat.Plain(UnitGUID("target"))
    if targetModelGUID ~= guid then
        targetModelGUID = guid
        targetModel:SetUnit("target")
        targetModel:SetPortraitZoom(0.1)
        targetModel:SetRotation(0.35)
    end
    targetInfo:Show()
end

HunterHunterForeverTargetHover = { frames = {}, seen = {}, elapsed = 0 }
HunterHunterForeverUI.AddUniqueFrame(HunterHunterForeverTargetHover.frames, HunterHunterForeverTargetHover.seen, TargetFrame)
HunterHunterForeverUI.AddUniqueFrame(HunterHunterForeverTargetHover.frames, HunterHunterForeverTargetHover.seen, TargetFrame.TargetFrameContent)
HunterHunterForeverUI.AddUniqueFrame(HunterHunterForeverTargetHover.frames, HunterHunterForeverTargetHover.seen,
    TargetFrame.TargetFrameContent and TargetFrame.TargetFrameContent.TargetFrameContentMain)

function HunterHunterForeverTargetHover.OnLeave()
    C_Timer.After(0.1, function()
        local hovered = false
        for _, hoverFrame in ipairs(HunterHunterForeverTargetHover.frames) do
            if hoverFrame:IsMouseOver() then hovered = true break end
        end
        if not hovered and not targetInfo:IsMouseOver() then
            targetInfo:Hide()
        end
    end)
end
for _, hoverFrame in ipairs(HunterHunterForeverTargetHover.frames) do
    hoverFrame:HookScript("OnEnter", ShowTargetInfo)
    hoverFrame:HookScript("OnLeave", HunterHunterForeverTargetHover.OnLeave)
end

HunterHunterForeverTargetHover.watcher = CreateFrame("Frame")
HunterHunterForeverTargetHover.watcher:SetScript("OnUpdate", function(_, elapsed)
    HunterHunterForeverTargetHover.elapsed = HunterHunterForeverTargetHover.elapsed + elapsed
    if HunterHunterForeverTargetHover.elapsed < 0.1 then return end
    HunterHunterForeverTargetHover.elapsed = 0
    if targetInfo:IsShown() or not TargetIsBeast() then return end
    if ForeverCompat.Flag(UnitExists("mouseover"), false) and ForeverCompat.Flag(UnitIsUnit("mouseover", "target"), false) then ShowTargetInfo() return end
    for _, hoverFrame in ipairs(HunterHunterForeverTargetHover.frames) do
        if hoverFrame:IsMouseOver() then ShowTargetInfo() return end
    end
end)
WorldFrame:HookScript("OnMouseDown", function()
    targetInfo:Hide()
end)

local targetEvents = CreateFrame("Frame")
targetEvents:RegisterEvent("PLAYER_TARGET_CHANGED")
targetEvents:RegisterEvent("UNIT_AURA")
targetEvents:SetScript("OnEvent", function(_, event, unit)
    if event == "PLAYER_TARGET_CHANGED" then
        targetInfo:Hide()
        targetModelGUID = nil
        RefreshTargetOnboardingPulse()
    elseif unit == "target" and targetInfo:IsShown() then
        ShowTargetInfo()
    end
end)

learnedAlert = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
learnedAlert:SetSize(430, 74)
learnedAlert:SetPoint("CENTER", UIParent, "CENTER", 0, 80)
learnedAlert:SetFrameStrata("DIALOG")
learnedAlert:SetBackdrop({
    bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
    edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
    tile = true,
    tileSize = 16,
    edgeSize = 16,
    insets = { left = 4, right = 4, top = 4, bottom = 4 },
})
learnedAlert:SetBackdropColor(0.02, 0.08, 0.02, 0.92)
learnedAlert:Hide()

local learnedAlertTitle = learnedAlert:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
learnedAlertTitle:SetPoint("TOP", 0, -12)
learnedAlertTitle:SetTextColor(0.25, 1, 0.35)
learnedAlertTitle:SetText(L("learnedTitle"))

local learnedAlertText = learnedAlert:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
learnedAlertText:SetPoint("TOP", learnedAlertTitle, "BOTTOM", 0, -8)

local learnedAnimation = learnedAlert:CreateAnimationGroup()
local fadeIn = learnedAnimation:CreateAnimation("Alpha")
fadeIn:SetFromAlpha(0)
fadeIn:SetToAlpha(1)
fadeIn:SetDuration(0.9)
fadeIn:SetOrder(1)

local hold = learnedAnimation:CreateAnimation("Alpha")
hold:SetFromAlpha(1)
hold:SetToAlpha(1)
hold:SetDuration(2.2)
hold:SetOrder(2)

local fadeOut = learnedAnimation:CreateAnimation("Alpha")
fadeOut:SetFromAlpha(1)
fadeOut:SetToAlpha(0)
fadeOut:SetDuration(1.4)
fadeOut:SetOrder(3)

learnedAnimation:SetScript("OnFinished", function()
    learnedAlert:Hide()
    learnedAlert:SetAlpha(1)
end)

local function ShowLearnedAlert(name, rank)
    if HunterHunterForeverDB and HunterHunterForeverDB.learnedAbilityAlert == false then return end
    learnedAnimation:Stop()
    learnedAlertText:SetText(DisplayAbilityName(name) .. (rank and (" - " .. L("rank") .. " " .. rank) or ""))
    learnedAlert:SetAlpha(1)
    learnedAlert:Show()
    learnedAnimation:Play()
end

local function RecordHunterAbility(name, rank, showAlert)
    if not name or name == "" then
        return false
    end
    HunterHunterForeverDB = HunterHunterForeverDB or {}
    HunterHunterForeverDB.hunterPetAbilities = HunterHunterForeverDB.hunterPetAbilities or {}

    local canonical = CanonicalAbilityName(name)
    local key = NormalizeAbilityName(canonical)
    local previousRank = HunterHunterForeverDB.hunterPetAbilities[key] or 0
    rank = tonumber(rank) or 1
    if rank <= previousRank then
        return false
    end

    HunterHunterForeverDB.hunterPetAbilities[key] = rank
    for _, alias in ipairs(ABILITY_ALIASES[canonical] or ABILITY_ALIASES[name] or {}) do
        local aliasKey = NormalizeAbilityName(alias)
        if (HunterHunterForeverDB.hunterPetAbilities[aliasKey] or 0) < rank then
            HunterHunterForeverDB.hunterPetAbilities[aliasKey] = rank
        end
    end
    if showAlert then
        ShowLearnedAlert(name, rank)
    end
    if petInfo:IsShown() then
        ShowPetInfo(frame)
    end
    return true
end

local function ScanBeastTraining()
    if not IsBeastTrainingVisible() or not GetNumCrafts or not GetCraftInfo then
        return
    end
    for index = 1, GetNumCrafts() do
        local name, rankText, craftType = GetCraftInfo(index)
        local canonical = name and CanonicalAbilityName(name)
        if name and craftType ~= "header" and (ABILITY_MAX_RANKS[canonical] or ABILITY_MAX_RANKS[name]) then
            RecordHunterAbility(name, GetAbilityRank(name, rankText), false)
        end
    end
end

local function MigrateKnownAbilityAliases()
    if not HunterHunterForeverDB or not HunterHunterForeverDB.hunterPetAbilities then return end
    for canonical, aliases in pairs(ABILITY_ALIASES) do
        local canonicalKey = NormalizeAbilityName(CanonicalAbilityName(canonical))
        local highestRank = HunterHunterForeverDB.hunterPetAbilities[canonicalKey] or 0
        for _, alias in ipairs(aliases) do
            highestRank = math.max(highestRank, HunterHunterForeverDB.hunterPetAbilities[NormalizeAbilityName(alias)] or 0)
        end
        if highestRank > 0 then HunterHunterForeverDB.hunterPetAbilities[canonicalKey] = highestRank end
    end
end

RefreshLocalizedUI = function()
    settingsTitle:SetText("HunterHunter")
    for _, key in ipairs(pageKeys) do pageButtons[key]:SetText(L(key)) end
    overviewTitle:SetText(L("overviewTitle"))
    overviewText:SetText(L("overviewText"))
    helpTitle:SetText(L("helpTitle"))
    for _, key in ipairs(helpUI.categoryKeys) do helpUI.buttons[key]:SetText(L(key)) end
    helpUI:Select(helpUI.selected)
    pages.abilityLibrary.library:RefreshLocale()
    aboutText:SetText(L("aboutText"))
    languageUI.label:SetText(L("language"))
    languageUI.germanText:SetText(L("german"))
    languageUI.englishText:SetText(L("english"))
    languageUI.frenchText:SetText(L("french"))
    optionsUI.minimapText:SetText(L("minimapIcon"))
    optionsUI.quiverColorText:SetText(L("quiverColorWarning"))
    optionsUI.quiverYellowText:SetText(L("quiverYellowThreshold"))
    optionsUI.quiverRedText:SetText(L("quiverRedThreshold"))
    optionsUI.ammoQualityText:SetText(L("ammoQualityWarning"))
    optionsUI.LayoutQuiverBlock()
    optionsUI.onboardingText:SetText(L("onboardingPulse"))
    optionsUI.learnedAlertText:SetText(L("learnedAbilityAlert"))
    optionsUI.petBarsText:SetText(L("petProgressBars"))
    optionsUI.hideInCombatText:SetText(L("hideInCombat"))
    optionsUI.trackingWarningText:SetText(L("trackingWarningOption"))
    optionsUI.trackingKeyLabel:SetText(L("trackingKey"))
    optionsUI.trackingKeyHelp:SetText(L("trackingKeyHelp"))
    languageUI.germanButton:SetChecked(GetLanguage() == "deDE")
    languageUI.englishButton:SetChecked(GetLanguage() == "enUS")
    languageUI.frenchButton:SetChecked(GetLanguage() == "frFR")
    optionsUI.quiverColorButton:SetChecked(not HunterHunterForeverDB or HunterHunterForeverDB.quiverColorWarning ~= false)
    optionsUI.quiverYellowInput:SetText((HunterHunterForeverDB and HunterHunterForeverDB.quiverYellowThreshold) or 1000)
    optionsUI.quiverRedInput:SetText((HunterHunterForeverDB and HunterHunterForeverDB.quiverRedThreshold) or 200)
    optionsUI.ammoQualityButton:SetChecked(not HunterHunterForeverDB or HunterHunterForeverDB.ammoQualityWarning ~= false)
    optionsUI.RefreshQuiverThresholds()
    optionsUI.onboardingButton:SetChecked(not HunterHunterForeverDB or HunterHunterForeverDB.onboardingPulse ~= false)
    optionsUI.learnedAlertButton:SetChecked(not HunterHunterForeverDB or HunterHunterForeverDB.learnedAbilityAlert ~= false)
    optionsUI.petBarsButton:SetChecked(not HunterHunterForeverDB or HunterHunterForeverDB.petProgressBars ~= false)
    optionsUI.hideInCombatButton:SetChecked(HunterHunterForeverDB ~= nil and HunterHunterForeverDB.hideInCombat == true)
    optionsUI.RefreshTracking()

    for index, stat in ipairs(primaryStatLabels) do primaryStatLabelTexts[index]:SetText(L(stat.key)) end
    for index, stat in ipairs(combatStatLabels) do combatStatLabelTexts[index]:SetText(L(stat.key)) end
    resistanceTitle:SetText(L("resistances"))
    trainerAbilityGroup.title:SetText(L("trainerAvailable"))
    wildAbilityGroup.title:SetText(L("tameOthers"))
    for index, label in ipairs(lineLabels) do infoLineLabels[index]:SetText(L(label.key)) end
    infoXPLabel:SetText(L("experience"))
    infoLoyaltyLabel:SetText(L("loyalty"))

    for index, label in ipairs(targetStatLabels) do targetStatLabelTexts[index]:SetText(L(label.key)) end
    targetResistanceTitle:SetText(L("resistances"))
    for index, label in ipairs(targetDetailLabels) do targetLabels[index]:SetText(L(label.key)) end
    targetAbilityTitle:SetText(L("possibleAbilities"))
    learnedAlertTitle:SetText(L("learnedTitle"))

    if petInfo:IsShown() and UnitExists("pet") then ShowPetInfo(frame) end
    if targetInfo:IsShown() and ForeverCompat.Flag(UnitExists("target"), false) then ShowTargetInfo() end
end

-- Close the windows as soon as combat starts when the option is on.
ForeverCompat.combatEvents = CreateFrame("Frame")
ForeverCompat.combatEvents:RegisterEvent("PLAYER_REGEN_DISABLED")
ForeverCompat.combatEvents:SetScript("OnEvent", function()
    if HunterHunterForeverDB and HunterHunterForeverDB.hideInCombat then
        petInfo:Hide()
        targetInfo:Hide()
    end
end)

local abilityLearningEvents = CreateFrame("Frame")
local trainingScanElapsed = 0
pcall(abilityLearningEvents.RegisterEvent, abilityLearningEvents, "CRAFT_SHOW")
pcall(abilityLearningEvents.RegisterEvent, abilityLearningEvents, "CRAFT_UPDATE")
abilityLearningEvents:RegisterEvent("CHAT_MSG_SYSTEM")
abilityLearningEvents:SetScript("OnUpdate", function(_, elapsed)
    trainingScanElapsed = trainingScanElapsed + elapsed
    if trainingScanElapsed < 0.5 then
        return
    end
    trainingScanElapsed = 0
    if IsBeastTrainingVisible() then
        ScanBeastTraining()
    end
end)
abilityLearningEvents:SetScript("OnEvent", function(_, event, message)
    if event == "CRAFT_SHOW" or event == "CRAFT_UPDATE" then
        C_Timer.After(0.1, ScanBeastTraining)
        return
    end

    -- WoW Forever: chat messages can be secret strings, which cannot be parsed; skip them.
    message = ForeverCompat.Plain(message)
    if not message then
        return
    end
    local text = message:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
    local name, rank = text:match("[Yy]ou have learned a new spell:%s*(.-)%s*%([Rr]ank%s*(%d+)%)")
    if not name then
        name, rank = text:match("[Dd]u hast einen neuen Zauber erlernt:%s*(.-)%s*%([Rr]ang%s*(%d+)%)")
    end
    if not name then
        name, rank = text:match("[Vv]ous avez appris un nouveau sort%s*:%s*(.-)%s*%([Rr]ang%s*(%d+)%)")
    end
    name = name and ForeverCompat.abilities[name] or name
    if not name and (text:lower():find("erlernt", 1, true) or text:lower():find("learned", 1, true)
        or text:lower():find("appris", 1, true)) then
        for abilityName in pairs(ABILITY_MAX_RANKS) do
            if text:lower():find(abilityName:lower(), 1, true) then
                name = abilityName
                rank = text:match("[Rr]ang%s*(%d+)") or text:match("[Rr]ank%s*(%d+)") or text:match("(%d+)")
                break
            end
        end
        -- French client: ability names are French, map them back to the English keys.
        if not name then
            for frenchName, englishName in pairs(ForeverCompat.abilities) do
                if text:lower():find(frenchName:lower(), 1, true) then
                    name = englishName
                    rank = text:match("[Rr]ang%s*(%d+)") or text:match("(%d+)")
                    break
                end
            end
        end
    end
    if name and ABILITY_MAX_RANKS[name] then
        RecordHunterAbility(name, rank, true)
    end
end)

UpdateDisplay = function()
    if not UnitExists("pet") then
        frame:Hide()
        petInfo:Hide()
        modelPetGUID = nil
        return
    end

    -- WoW Forever: GetPetHappiness may be missing; carry on without happiness instead of hiding everything.
    currentHappiness, currentDamage, currentLoyaltyRate = SafeCall(GetPetHappiness)

    currentXP, currentXPMax = SafeCall(GetPetExperience)
    currentXP = currentXP or 0
    currentXPMax = currentXPMax or 0
    xpBar:SetMinMaxValues(0, math.max(currentXPMax, 1))
    xpBar:SetValue(currentXP)

    currentLoyalty = SafeCall(GetPetLoyalty or (C_PetInfo and C_PetInfo.GetPetLoyalty))
    local loyaltyLevel = ForeverCompat.LoyaltyLevel(currentLoyalty)
    local loyaltyValue = tonumber(loyaltyLevel) or 0
    currentLoyaltyLevel = loyaltyLevel
    loyaltyBar:SetValue(loyaltyValue)
    local loyaltyColor = LOYALTY_COLORS[loyaltyValue] or LOYALTY_COLORS[1]
    loyaltyBar:SetStatusBarColor(unpack(loyaltyColor))
    loyaltyText:SetText(loyaltyValue > 0 and (loyaltyValue .. "/6") or "-/6")

    ForeverCompat.RefreshPetAnchor(frame, ForeverCompat.HoverPetInfo, HidePetInfo, PinPetInfo)
    local petAnchor = ForeverCompat.currentPetAnchor
    frame:SetShown((not HunterHunterForeverDB or HunterHunterForeverDB.petProgressBars ~= false)
        and petAnchor ~= nil and petAnchor:IsVisible())
    if petInfo:IsShown() then
        ShowPetInfo(frame)
    end
end

frame:RegisterEvent("PLAYER_ENTERING_WORLD")
frame:RegisterEvent("UNIT_PET")
frame:RegisterEvent("UNIT_HAPPINESS")
frame:RegisterEvent("UNIT_PET_EXPERIENCE")
frame:RegisterEvent("UNIT_LEVEL")
frame:RegisterEvent("PET_BAR_UPDATE")
frame:SetScript("OnEvent", function(_, event, unit)
    if unit and unit ~= "pet" and event ~= "UNIT_PET" then
        return
    end
    UpdateDisplay()
end)

local elapsed = 0
frame:SetScript("OnUpdate", function(_, delta)
    elapsed = elapsed + delta
    if elapsed >= 0.5 then
        elapsed = 0
        UpdateDisplay()
    end
end)

UpdateAmmoCount = HunterHunterAmmunition.Initialize(function()
    return not HunterHunterForeverDB or HunterHunterForeverDB.quiverColorWarning ~= false,
        (HunterHunterForeverDB and HunterHunterForeverDB.quiverYellowThreshold) or 1000,
        (HunterHunterForeverDB and HunterHunterForeverDB.quiverRedThreshold) or 200,
        not HunterHunterForeverDB or HunterHunterForeverDB.ammoQualityWarning ~= false
end, function()
    return L("betterAmmoTitle"), L("betterAmmoWarning")
end, function()
    return L("outdatedAmmoTitle"), L("equipAmmoLeftClick"), L("hunterHunterNotice")
end)

local tameEventFrame = CreateFrame("Frame")
tameEventFrame:RegisterEvent("ADDON_LOADED")
tameEventFrame:RegisterEvent("UNIT_SPELLCAST_START")
tameEventFrame:RegisterEvent("UNIT_SPELLCAST_SUCCEEDED")
tameEventFrame:RegisterEvent("UNIT_SPELLCAST_FAILED")
tameEventFrame:RegisterEvent("UNIT_SPELLCAST_INTERRUPTED")
tameEventFrame:RegisterEvent("UNIT_PET")
local initializationState = {}
local function InitializeAddon()
    HunterHunterForeverUI.RunOnce(initializationState, "initialized", function()
        HunterHunterForeverDB = HunterHunterForeverDB or {}
        HunterHunterForeverDB.petOrigins = HunterHunterForeverDB.petOrigins or {}
        HunterHunterForeverDB.hunterPetAbilities = HunterHunterForeverDB.hunterPetAbilities or {}
        if HunterHunterForeverDB.showMinimap == nil then HunterHunterForeverDB.showMinimap = true end
        if HunterHunterForeverDB.quiverColorWarning == nil then HunterHunterForeverDB.quiverColorWarning = true end
        if HunterHunterForeverDB.quiverYellowThreshold == nil then HunterHunterForeverDB.quiverYellowThreshold = 1000 end
        if HunterHunterForeverDB.quiverRedThreshold == nil then HunterHunterForeverDB.quiverRedThreshold = 200 end
        if HunterHunterForeverDB.ammoQualityWarning == nil then HunterHunterForeverDB.ammoQualityWarning = true end
        if HunterHunterForeverDB.onboardingPulse == nil then HunterHunterForeverDB.onboardingPulse = true end
        if HunterHunterForeverDB.learnedAbilityAlert == nil then HunterHunterForeverDB.learnedAbilityAlert = true end
        if HunterHunterForeverDB.petProgressBars == nil then HunterHunterForeverDB.petProgressBars = true end
        HunterHunterOnboardingState.ApplyVersion(HunterHunterForeverDB, ONBOARDING_VERSION)
        UpdateMinimapPosition()
        SetMinimapShown(HunterHunterForeverDB.showMinimap)
        MigrateKnownAbilityAliases()
        RefreshLocalizedUI()
        RefreshPetOnboardingPulse()
        RefreshTargetOnboardingPulse()
    end)
end
tameEventFrame:SetScript("OnEvent", function(_, event, unit, castGUID, spellID)
    castGUID, spellID = ForeverCompat.Plain(castGUID, spellID)
    if event == "ADDON_LOADED" then
        if unit == addonName then
            -- SavedVariables are loaded after the explicit initialization at the end of the file:
            -- recreate the sub-tables that may be missing from an incomplete save.
            HunterHunterForeverDB = HunterHunterForeverDB or {}
            HunterHunterForeverDB.petOrigins = HunterHunterForeverDB.petOrigins or {}
            HunterHunterForeverDB.hunterPetAbilities = HunterHunterForeverDB.hunterPetAbilities or {}
            InitializeAddon()
        end
        return
    end

    if event == "UNIT_SPELLCAST_START" and unit == "player" and spellID == 1515 and ForeverCompat.Flag(UnitExists("target"), false) then
        pendingTame = {
            castGUID = castGUID,
            classification = ForeverCompat.Plain(UnitClassification("target")) or "normal",
            expires = GetTime() + 30,
            family = ForeverCompat.UnitCreatureFamily("target"),
            name = ForeverCompat.Plain(UnitName("target")),
            npcID = GetNPCID("target"),
        }
    elseif event == "UNIT_SPELLCAST_SUCCEEDED" and unit == "player" and spellID == 1515 and pendingTame then
        pendingTame.confirmed = true
        C_Timer.After(0.5, SaveTamedPetOrigin)
        C_Timer.After(1.5, SaveTamedPetOrigin)
    elseif (event == "UNIT_SPELLCAST_FAILED" or event == "UNIT_SPELLCAST_INTERRUPTED")
        and unit == "player" and pendingTame and pendingTame.castGUID == castGUID then
        pendingTame = nil
    elseif event == "UNIT_PET" and unit == "player" then
        RefreshPetOnboardingPulse()
        C_Timer.After(0.2, SaveTamedPetOrigin)
    end
end)

-- Forever can expose the addon UI before the expected ADDON_LOADED branch is observed.
-- All declarations are complete here, so initialize explicitly and keep the event as a fallback.
InitializeAddon()
