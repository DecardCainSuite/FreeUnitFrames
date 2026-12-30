-- Made-up units with real auras: { id, name, icon, seconds (0 = no end), flags }
local function A(id, name, icon, dur, f) local a = { id = id, name = name, icon = icon, dur = dur } for k, v in pairs(f or {}) do a[k] = v end return a end
local function D(id, name, icon, dur, f) local a = A(id, name, icon, dur, f); a.harm = true; return a end
local S = {
    fort = A(10938, "Fortitude", "Spell_Holy_WordFortitude", 1800, { dispel = "Magic" }), mark = A(9885, "Mark", "Spell_Nature_Regeneration", 1800, { dispel = "Magic" }),
    kings = A(20217, "Kings", "Spell_Magic_MageArmor", 300, { dispel = "Magic" }), int = A(10157, "Intellect", "Spell_Holy_MagicalSentry", 1800, { dispel = "Magic" }),
    food = A(24799, "Well Fed", "Spell_Misc_Food", 900), devo = A(10293, "Devotion Aura", "Spell_Holy_DevotionAura", 0),
    snd = A(6774, "Slice and Dice", "Ability_Rogue_SliceDice", 21), eva = A(5277, "Evasion", "Spell_Shadow_ShadowWard", 15, { big = true }),
    sprint = A(11305, "Sprint", "Ability_Rogue_Sprint", 15), renew = A(25315, "Renew", "Spell_Holy_Renew", 15, { dispel = "Magic" }),
    pws = A(10901, "Shield", "Spell_Holy_PowerWordShield", 30, { dispel = "Magic" }), wall = A(871, "Shield Wall", "Ability_Warrior_ShieldWall", 10, { big = true }),
    shout = A(25289, "Battle Shout", "Ability_Warrior_BattleShout", 120), brage = A(18499, "Berserker Rage", "Spell_Nature_AncestralGuardian", 10),
    free = A(1044, "Freedom", "Spell_Holy_SealOfValor", 10, { dispel = "Magic" }), rejuv = A(25299, "Rejuvenation", "Spell_Nature_Rejuvenation", 12, { dispel = "Magic" }),
    bop = A(10278, "Protection", "Spell_Holy_SealOfProtection", 10, { ext = true, dispel = "Magic" }), barrier = A(13033, "Ice Barrier", "Spell_Ice_Lament", 60, { dispel = "Magic" }),
    crip = D(11201, "Crippling Poison", "Ability_PoisonSting", 12, { dispel = "Poison" }), rend = D(11574, "Rend", "Ability_Gouge", 21), coa = D(11713, "Agony", "Spell_Shadow_CurseOfSargeras", 24, { dispel = "Curse" }),
    kidney = D(8643, "Kidney Shot", "Ability_Rogue_KidneyShot", 6, { cc = true }), band = D(11196, "Recently Bandaged", "INV_Misc_Bandage_08", 60), ff = D(9907, "Faerie Fire", "Spell_Nature_FaerieFire", 40, { dispel = "Magic" }),
    weak = D(6788, "Weakened Soul", "Spell_Holy_AshesToAshes", 15), sunder = D(11597, "Sunder", "Ability_Warrior_Sunder", 30, { stacks = 5 }), hmark = D(14325, "Hunter's Mark", "Ability_Hunter_SniperShot", 120, { dispel = "Magic" }),
    swp = D(10894, "Pain", "Spell_Shadow_ShadowWordPain", 18, { dispel = "Magic" }), rup = D(11275, "Rupture", "Ability_Rogue_Rupture", 16), dp = D(11356, "Deadly Poison", "Ability_Rogue_DualWeild", 12, { dispel = "Poison", stacks = 5 }),
    garrote = D(11290, "Garrote", "Ability_Rogue_Garrote", 18), sting = D(25295, "Serpent Sting", "Ability_Hunter_Quickshot", 15, { dispel = "Poison" }), clap = D(11581, "Thunder Clap", "Spell_Nature_ThunderClap", 30),
    demo = D(11556, "Demo Shout", "Ability_Warrior_WarCry", 30), bomb = D(20475, "Living Bomb", "INV_Enchant_EssenceAstralSmall", 8, { boss = true }), frost = D(25304, "Frostbolt", "Spell_Frost_FrostBolt02", 9, { dispel = "Magic" }),
}
SPELLS = S
-- auras by name; a leading * = cast by the player
function Auras(list)
    local out = {}
    for w in list:gmatch("%S+") do
        local mine, k = w:match("^(%*?)(%w+)$")
        local a = {}
        for x, y in pairs(assert(S[k], k)) do a[x] = y end
        a.key, a.mine = k, mine == "*"
        out[#out + 1] = a
    end
    return out
end
local function P(name, class, ally, list, hp) return { name = name, class = class, ally = ally, auras = Auras(list), hp = hp } end
function World()
    U.player = P("Decard", "ROGUE", true, "*food fort mark kings devo *snd *eva *sprint renew pws crip rend coa kidney *band")
    U.target = P("Grubnash", "WARRIOR", false, "fort mark shout wall brage free renew sunder ff hmark swp *rup *dp *garrote *kidney sting clap demo", 2400)
    U.targettarget = P("Morka", "WARRIOR", true, "fort mark kings shout renew wall coa sunder rend")
    U.focus = P("Zeldrin", "MAGE", false, "int barrier *swp coa *rup sunder")
    U.party1 = P("Morka", "WARRIOR", true, "fort mark kings shout renew pws wall coa rend sunder")
    U.party2 = P("Selene", "PRIEST", true, "fort mark kings frost rend", 2600)
    U.party3 = P("Aldor", "PALADIN", true, "mark kings bop bomb")
    U.party4 = P("Fern", "DRUID", true, "mark kings renew *renew crip frost", 1900)
    U.boss1 = P("Boss", nil, false, "brage wall renew sunder swp *rup *dp *garrote demo")
    U.boss1.player = false
    local classes = { "WARRIOR", "PRIEST", "MAGE", "DRUID", "ROGUE", "PALADIN", "HUNTER", "WARLOCK" }
    local lists = { "fort mark kings renew pws wall coa frost crip", "fort mark kings renew rend", "mark kings barrier bomb", "fort mark kings", "fort mark kings eva pws coa", "fort kings renew", "fort mark kings rejuv", "fort mark kings swp" }
    for i = 1, 20 do U["raid" .. i] = P("Raider" .. i, classes[(i - 1) % 8 + 1], true, lists[(i - 1) % 8 + 1], 4000 - (i * 370) % 2500) end
    ENCHANTS = true
end
