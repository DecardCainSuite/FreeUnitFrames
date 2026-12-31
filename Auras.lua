-- FreeUnitFrames - aura zones: what each group of icons shows, and where (0.17.0).
-- A frame shows its auras either the simple way (one block of buffs, one of debuffs: Core.lua) or by zones. A zone is
-- one block of icons with its own place, size and a limit per kind of aura, in order of priority. An aura has one kind
-- only, so it never shows twice. The icons are drawn by the game (Aura Containers): this file only picks filters.

local ADDON, ns = ...
local oUF = ns.oUF

-- ------------------------------------------------------------ spell lists (every rank)
local function set(...)
    local t = {}
    for i = 1, select("#", ...) do t[(select(i, ...))] = true end
    return t
end

-- defensive cooldowns, used on friendly units (the game does not allow a spell list on enemies: its own flags are used)
ns.DEFENSIVES = set(
    22812, 22842, 22845,                                     -- Barkskin, Frenzied Regeneration
    11958, 11426, 13031, 13032, 13033,                       -- Ice Block, Ice Barrier
    1463, 8494, 8495, 10191, 10192, 10193,                   -- Mana Shield
    642, 1020, 498, 5573,                                    -- Divine Shield, Divine Protection
    1022, 5599, 10278, 6940, 20729,                          -- Blessing of Protection, Blessing of Sacrifice
    5277, 871, 12975, 12976, 20230, 19263,                   -- Evasion, Shield Wall, Last Stand, Retaliation, Deterrence
    6229, 11739, 11740, 28610)                               -- Shadow Ward

-- 0.18.0: buffs of a shaman's totems. The totem casts them: once it is replaced or gone, the game no longer says they are
-- yours, although the buff stays a moment. A shaman's "mine" finds them by their spell instead.
local TOTEM_BUFFS = set(
    8072, 8156, 8157, 10403, 10404, 10405, 8076, 8162, 8163, 10441, 25362,           -- Stoneskin, Strength of Earth
    8182, 10476, 10477, 8185, 10534, 10535, 10596, 10598, 10599,                     -- Frost, Fire, Nature Resistance
    8178, 8836, 10626, 25360, 15108, 15109, 15110, 25909, 6495,                      -- Grounding, Grace of Air, Windwall, Tranquil Air, Sentry
    5672, 6371, 6372, 10460, 10461, 5677, 10491, 10493, 10494,                       -- Healing Stream, Mana Spring
    16190, 16191, 17354, 17355, 17359, 17360)                                        -- Mana Tide

-- class buffs: one family counts as present with any of its spells. mana = only useful to mana users,
-- own = asked for only when this character can cast it (talents of the others are unknown)
ns.CLASS_BUFFS = {
    { key = "fort", label = "Power Word: Fortitude", class = "PRIEST", icon = "Interface\\Icons\\Spell_Holy_WordFortitude",
      ids = set(1243, 1244, 1245, 2791, 10937, 10938, 10939, 10940, 13864, 23947, 23948, 21562, 21564, 450086) },
    { key = "mark", label = "Mark of the Wild", class = "DRUID", icon = "Interface\\Icons\\Spell_Nature_Regeneration",
      ids = set(1126, 5232, 5234, 5286, 5287, 6756, 8907, 8908, 9884, 9885, 16878, 24752, 364163, 1291335, 1310503, 21849, 21850) },
    { key = "bless", label = "Blessing", class = "PALADIN", icon = "Interface\\Icons\\Spell_Magic_MageArmor",
      ids = set(19740, 19834, 19835, 19836, 19837, 19838, 25291, 25782, 25916,       -- Might
                19742, 19850, 19852, 19853, 19854, 25290, 25894, 25918,              -- Wisdom
                20217, 1213408, 25898, 1038, 1912, 25895) },                         -- Kings, Salvation
    { key = "int", label = "Arcane Intellect", class = "MAGE", icon = "Interface\\Icons\\Spell_Holy_MagicalSentry", mana = true,
      ids = set(1459, 1460, 1461, 10156, 10157, 13326, 16876, 364161, 23028) },
    { key = "spirit", label = "Divine Spirit", class = "PRIEST", icon = "Interface\\Icons\\Spell_Holy_DivineSpirit", mana = true, own = true,
      ids = set(14752, 14818, 14819, 16875, 27841, 27681) },
}
local MANA_USER = { DRUID = true, HUNTER = true, MAGE = true, PALADIN = true, PRIEST = true, SHAMAN = true, WARLOCK = true }

-- ------------------------------------------------------------ what this character knows
local function Known(id, pet)
    local B, S = Enum and Enum.SpellBookSpellBank, C_SpellBook
    local fn = S and (S.IsSpellKnownOrInSpellBook or S.IsSpellKnown)
    if not fn then return false end
    local ok, v = pcall(fn, id, B and (pet and B.Pet or B.Player) or nil)
    return ok and v == true
end
local function KnowsAny(ids)
    for id in pairs(ids) do if Known(id) then return true end end
    return false
end

-- the totem buffs when this character is a shaman, else nil
local shaman
function ns.MyTotemBuffs()
    if shaman == nil then
        local ok, _, token = pcall(UnitClass, "player")
        if ok and token and oUF:NotSecretValue(token) then shaman = token == "SHAMAN" end
    end
    return shaman and TOTEM_BUFFS or nil
end
function ns.ResetShaman() shaman = nil end     -- tests

-- offensive dispels: Purge, Dispel Magic, Tranquilizing Shot, Spellsteal; Devour Magic of the felhunter
local PURGE, PET_PURGE = { 370, 8012, 528, 988, 19801, 30449 }, { 19505, 19731, 19734, 19736 }
local canPurge = false
function ns.CanPurge() return canPurge end
local function ReadPurge()
    local was = canPurge
    canPurge = false
    for _, id in ipairs(PURGE) do if Known(id) then canPurge = true end end
    for _, id in ipairs(PET_PURGE) do if Known(id, true) then canPurge = true end end
    return was ~= canPurge
end

-- ------------------------------------------------------------ kinds of auras
-- order = priority (the first kinds take the first icons). label / short: options.
ns.ZONE_KINDS = {
    HELPFUL = {
        { key = "purge", label = "I can purge it" }, { key = "def", label = "Defensive" },
        { key = "mine", label = "Mine" }, { key = "short", label = "From others" },
    },
    HARMFUL = {
        { key = "boss", label = "Boss" }, { key = "dispel", label = "I can dispel it" }, { key = "cc", label = "Crowd control" },
        { key = "mine", label = "Mine" }, { key = "other", label = "Others" },
    },
}
-- units that can be an enemy or a friend (their filters follow the unit)
local TWO_SIDED = { target = true, targettarget = true, focus = true, focustarget = true, boss = true }
-- on these frames a debuff cast by yourself is just another debuff
local OWN_SIDE = { player = true, party = true, raid = true, pet = true }
ns.ZONE_TWO_SIDED = TWO_SIDED

-- The groups of one zone: { key, filter, max, side = "friend" / "foe" / nil, candidates, expiring }, in order of display.
-- Each filter leaves out the kinds of higher priority, whatever their limit: a limit of 0 hides a kind.
function ns.ZoneGroups(unitKey, z)
    local out, q = {}, z.quota or {}
    local function add(key, side, filter, max, candidates, extra)
        max = tonumber(max) or 0
        if max <= 0 then return end
        local g = extra or {}
        g.key, g.side, g.filter, g.max, g.candidates = (side == "foe" and "x_" or "f_") .. z.kind .. "_" .. key, side, filter, max, candidates
        out[#out + 1] = g
    end
    local two = TWO_SIDED[unitKey]
    local maxD = (tonumber(z.maxDuration) or 0) > 0 and z.maxDuration or nil
    if z.kind == "HELPFUL" then
        local rest = { excludeSpellIDs = ns.DEFENSIVES, maxDuration = maxD }
        add("def", "friend", "HELPFUL", q.def, { includeSpellIDs = ns.DEFENSIVES })
        -- totem buffs have no end: a zone with a longest duration leaves them out, as before
        local totems = not maxD and (tonumber(q.mine) or 0) > 0 and ns.MyTotemBuffs()
        if totems then
            local no = {}
            for id in pairs(ns.DEFENSIVES) do no[id] = true end
            for id in pairs(totems) do no[id] = true end
            rest = { excludeSpellIDs = no }
        end
        add("mine", "friend", "HELPFUL|PLAYER", q.mine, rest)
        if totems then add("totems", "friend", "HELPFUL", q.mine, { includeSpellIDs = totems }) end
        add("short", "friend", "HELPFUL|!PLAYER", q.short, rest)
        if two then
            local no = ""
            if canPurge then
                add("purge", "foe", "HELPFUL|RAID_PLAYER_DISPELLABLE", q.purge, nil, { expiring = true, purge = true })
                no = "|!RAID_PLAYER_DISPELLABLE"
            end
            local def = tonumber(q.def) or 0
            add("def", "foe", "HELPFUL|BIG_DEFENSIVE" .. no, def > 1 and def - 1 or def)
            add("ext", "foe", "HELPFUL|EXTERNAL_DEFENSIVE|!BIG_DEFENSIVE" .. no, def > 1 and 1 or 0)
            add("short", "foe", "HELPFUL|!BIG_DEFENSIVE|!EXTERNAL_DEFENSIVE" .. no, q.short, maxD and { maxDuration = maxD } or nil)
        end
    else
        local function lim(boss) return (maxD or boss ~= nil) and { isBossAura = boss, maxDuration = maxD } or nil end
        local d, c = "|!RAID_PLAYER_DISPELLABLE", "|!CROWD_CONTROL"
        add("boss", "friend", "HARMFUL", q.boss, { isBossAura = true })
        add("dispel", "friend", "HARMFUL|RAID_PLAYER_DISPELLABLE", q.dispel, { isBossAura = false })
        add("cc", "friend", "HARMFUL|CROWD_CONTROL" .. d, q.cc, { isBossAura = false })
        if OWN_SIDE[unitKey] then
            add("other", "friend", "HARMFUL" .. d .. c, q.other, lim(false))
        else
            add("mine", "friend", "HARMFUL|PLAYER" .. d .. c, q.mine, lim(false))
            add("other", "friend", "HARMFUL|!PLAYER" .. d .. c, q.other, lim(false))
        end
        if two then
            add("cc", "foe", "HARMFUL|CROWD_CONTROL", q.cc)
            add("mine", "foe", "HARMFUL|PLAYER" .. c, q.mine, lim())
            add("other", "foe", "HARMFUL|!PLAYER" .. c, q.other, lim())
        end
    end
    return out
end

-- does a kind exist on this frame (options and samples)
function ns.ZoneKindOn(unitKey, kind, key)
    if key == "purge" then return TWO_SIDED[unitKey] and true or false end
    if kind == "HARMFUL" and key == "mine" then return not OWN_SIDE[unitKey] end
    return true
end
-- buffs or debuffs in a zone (options): the limits of the other kinds start with something to see
function ns.SetZoneKind(z, kind)
    if z.kind == kind then return end
    z.kind, z.maxDuration = kind, kind == "HELPFUL" and 120 or 0
    z.quota = kind == "HELPFUL" and { purge = 0, def = 2, mine = 3, short = 2 } or { boss = 1, dispel = 2, cc = 1, mine = 3, other = 2 }
end

-- most icons a zone can show at once (friend or enemy, whichever is more)
function ns.ZoneMax(unitKey, z)
    local n = { friend = 0, foe = 0 }
    for _, g in ipairs(ns.ZoneGroups(unitKey, z)) do n[g.side] = n[g.side] + g.max end
    return math.max(n.friend, n.foe)
end

-- true = enemy filters, false = friend filters, nil = no unit. Same question as the game's own spell list rule.
function ns.UnitIsFoe(unit)
    if not unit or not UnitExists(unit) then return nil end
    local ok, help = pcall(UnitCanAssist, "player", unit, true, true)
    if not ok or not oUF:NotSecretValue(help) then return nil end
    return not help
end

-- ------------------------------------------------------------ zones of the Free UI layout
-- side: TOP, BOTTOM, LEFT, RIGHT (outside the frame) or INSIDE; the first icon sits in the corner the row grows from
local function Z(name, kind, side, gx, gy, x, y, size, perRow, quota, extra)
    local z = {
        enable = true, name = name, kind = kind, side = side, growthX = gx, growthY = gy, x = x, y = y,
        size = size, perRow = perRow, spacing = 2, quota = quota, maxDuration = kind == "HELPFUL" and 120 or 0,
        showDuration = true, showCount = true, typeBorder = true,
        durationSize = 0, durationPoint = "CENTER", durationFont = "ARIALN", durationOutline = "OUTLINE", durationColor = { 1, 1, 1 },
        countSize = 10, countFont = "ARIALN", countOutline = "OUTLINE", countColor = { 1, 1, 1 },
    }
    for k, v in pairs(extra or {}) do z[k] = v end
    for _, k in ipairs(ns.ZONE_KINDS[kind]) do quota[k.key] = quota[k.key] or 0 end
    return z
end
local B, D = "HELPFUL", "HARMFUL"
local ZONES = {
    player = function() return {
        Z("Cooldowns", B, "TOP", "LEFT", "UP", 0, 3, 28, 7, { def = 2, mine = 3, short = 2 }),
        Z("Debuffs", D, "TOP", "LEFT", "UP", 0, 34, 32, 8, { boss = 1, dispel = 3, cc = 2, other = 2 }),
    } end,
    target = function() return {
        Z("My debuffs", D, "TOP", "RIGHT", "UP", 0, 9, 32, 8, { boss = 0, dispel = 2, cc = 1, mine = 5, other = 0 }),
        Z("Buffs", B, "TOP", "RIGHT", "UP", 0, 44, 26, 9, { purge = 4, def = 2, mine = 3, short = 3 }),
        Z("Others' debuffs", D, "TOP", "RIGHT", "UP", 0, 73, 20, 10, { boss = 1, dispel = 0, cc = 0, mine = 0, other = 9 }),
    } end,
    targettarget = function() return {
        Z("Debuffs", D, "RIGHT", "RIGHT", "DOWN", 2, -1, 26, 4, { boss = 1, dispel = 1, cc = 1, mine = 1, other = 0 }),
    } end,
    focus = function() return {
        Z("My debuffs", D, "TOP", "RIGHT", "UP", 0, 3, 30, 6, { boss = 0, dispel = 1, cc = 2, mine = 3, other = 0 }),
        Z("Buffs", B, "TOP", "RIGHT", "UP", 0, 36, 22, 8, { purge = 3, def = 2, mine = 0, short = 3 }),
    } end,
    pet = function() return {
        Z("Buffs", B, "LEFT", "LEFT", "DOWN", -2, -2, 24, 2, { def = 0, mine = 2, short = 0 }),
        Z("Debuffs", D, "RIGHT", "RIGHT", "DOWN", 2, -2, 24, 2, { boss = 0, dispel = 2, cc = 0, other = 0 }),
    } end,
    party = function() return {
        Z("Defensive", B, "INSIDE", "LEFT", "DOWN", -3, -16, 28, 2, { def = 2, mine = 0, short = 0 }),
        Z("My heals", B, "INSIDE", "RIGHT", "DOWN", 3, -3, 20, 4, { def = 0, mine = 4, short = 0 }),
        Z("Debuffs", D, "RIGHT", "RIGHT", "DOWN", 3, 0, 30, 6, { boss = 1, dispel = 2, cc = 1, other = 2 }),
    } end,
    raid = function() return {
        Z("Defensive", B, "INSIDE", "LEFT", "DOWN", -2, -2, 22, 1, { def = 1, mine = 0, short = 0 }),
        Z("My heals", B, "INSIDE", "RIGHT", "DOWN", 2, -2, 14, 4, { def = 0, mine = 4, short = 0 }, { spacing = 1, showDuration = false }),
        Z("Debuffs", D, "INSIDE", "LEFT", "UP", -2, 2, 20, 3, { boss = 1, dispel = 2, cc = 0, other = 0 }, { spacing = 1 }),
    } end,
    boss = function() return {
        Z("My debuffs", D, "LEFT", "LEFT", "DOWN", -3, 0, 30, 5, { boss = 0, dispel = 0, cc = 1, mine = 4, other = 0 }),
        Z("Buffs", B, "RIGHT", "RIGHT", "DOWN", 3, 0, 26, 6, { purge = 2, def = 1, mine = 0, short = 3 }),
    } end,
}
ZONES.focustarget = ZONES.targettarget
function ns.DefaultZones(unitKey) return ZONES[unitKey] and ZONES[unitKey]() or {} end

-- switch a frame between the simple blocks and the zones (options). The zones start from the Free UI ones.
function ns.SetZones(cfg, unitKey, on)
    cfg.zones = cfg.zones or {}
    cfg.zones.list = cfg.zones.list or {}
    if on and #cfg.zones.list == 0 then cfg.zones.list = ns.DefaultZones(unitKey) end
    cfg.zones.enable = on and true or false
end

-- ------------------------------------------------------------ class buffs: who can cast what
local function ClassOf(unit)
    local ok, _, token = pcall(UnitClass, unit)
    if ok and token and oUF:NotSecretValue(token) then return token end
end
local myClass
local function MyClass() myClass = myClass or ClassOf("player"); return myClass end

-- families this character can cast right now
local castable = {}
local function ReadCastable()
    for _, f in ipairs(ns.CLASS_BUFFS) do castable[f.key] = f.class == MyClass() and KnowsAny(f.ids) or false end
end

local present = {}      -- classes of the group
local function ReadGroup()
    wipe(present)
    if MyClass() then present[MyClass()] = true end
    local n = GetNumGroupMembers and GetNumGroupMembers() or 0
    local raid = IsInRaid and IsInRaid()
    for i = 1, n do
        local c = ClassOf(raid and ("raid" .. i) or ("party" .. i))
        if c then present[c] = true end
    end
end

-- the families expected on a unit. scope: ALL = whatever the group can give, MINE = only what I can cast
function ns.ExpectedBuffs(unit, scope)
    local out, class = {}, ClassOf(unit)
    for _, f in ipairs(ns.CLASS_BUFFS) do
        local can = castable[f.key]
        if not can and scope == "ALL" and not f.own then can = present[f.class] and f.class ~= MyClass() end
        if can and (not f.mana or (class and MANA_USER[class])) then out[#out + 1] = f end
    end
    return out
end

-- true / false = the buff is there or not, nil = the game keeps it secret (combat, battleground match, encounter)
local names = {}
local function FamilyNames(f)
    local t = names[f.key]
    if not t then
        t = {}
        local seen = {}
        for id in pairs(f.ids) do
            local ok, n = pcall(C_Spell.GetSpellName, id)
            if ok and type(n) == "string" and not seen[n] then seen[n] = true; t[#t + 1] = n end
        end
        if #t > 0 then names[f.key] = t end
    end
    return t
end
function ns.AurasReadable()
    if InCombatLockdown() then return false end
    if C_Secrets and C_Secrets.ShouldAurasBeSecret then
        local ok, s = pcall(C_Secrets.ShouldAurasBeSecret)
        if not ok or not oUF:NotSecretValue(s) or s then return false end
    end
    return true
end
function ns.HasClassBuff(unit, f)
    if not ns.AurasReadable() then return nil end
    local list = FamilyNames(f)
    if #list == 0 then return nil end
    for _, n in ipairs(list) do
        local ok, a = pcall(C_UnitAuras.GetAuraDataBySpellName, unit, n, "HELPFUL")
        if not ok or not oUF:NotSecretValue(a) then return nil end
        if a then return true end
    end
    return false
end

-- families missing on a unit; nothing when the answer is not known
function ns.MissingBuffs(unit, scope, max)
    local out = {}
    if scope == "OFF" or not ns.AurasReadable() then return out end
    for _, fn in ipairs({ UnitExists, UnitIsConnected, UnitIsVisible }) do
        local ok, v = pcall(fn, unit)
        if not ok or not oUF:NotSecretValue(v) or not v then return out end
    end
    local ok, dead = pcall(UnitIsDeadOrGhost, unit)
    if not ok or not oUF:NotSecretValue(dead) or dead then return out end
    for _, f in ipairs(ns.ExpectedBuffs(unit, scope)) do
        if #out >= (max or 99) then break end
        if ns.HasClassBuff(unit, f) == false then out[#out + 1] = f end
    end
    return out
end

-- ------------------------------------------------------------ events
-- one refresh at most every 0.4 s for all frames (drawn by Layout.lua: ns.RefreshClassBuffs)
local wait
local function Refresh()
    if wait then return end
    wait = true
    C_Timer.After(0.4, function()
        wait = nil
        if ns.RefreshClassBuffs then ns.Safe("class buffs", ns.RefreshClassBuffs) end
    end)
end
local purgeOwed
local watch = CreateFrame("Frame")
watch:SetScript("OnEvent", function(_, event, unit)
    if event == "UNIT_AURA" then
        if ns.classBuffsUsed and not InCombatLockdown() then Refresh() end
        return
    end
    if event == "UNIT_PET" and unit ~= "player" then return end
    if event == "SPELLS_CHANGED" or event == "UNIT_PET" or event == "PLAYER_ENTERING_WORLD" or event == "TRAIT_CONFIG_UPDATED" then
        ReadCastable()
        if ReadPurge() then purgeOwed = true end
    end
    if event == "GROUP_ROSTER_UPDATE" or event == "PLAYER_ENTERING_WORLD" then ReadGroup() end
    -- a dispel learnt, or a felhunter called: the filters of the target change
    if purgeOwed and not InCombatLockdown() and ns.GetDB() and ns.UpdateUnit then
        purgeOwed = nil
        for u in pairs(TWO_SIDED) do
            local c = ns.Unit(u)
            if c and c.enable and c.zones and c.zones.enable then ns.Safe("zones " .. u, ns.UpdateUnit, u) end
        end
    end
    Refresh()
end)
for _, e in ipairs({ "PLAYER_ENTERING_WORLD", "GROUP_ROSTER_UPDATE", "SPELLS_CHANGED", "UNIT_PET", "TRAIT_CONFIG_UPDATED",
                     "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "ADDON_RESTRICTION_STATE_CHANGED", "UNIT_AURA", "UNIT_CONNECTION" }) do
    pcall(watch.RegisterEvent, watch, e)
end
function ns.ReadAuraKnowledge() ReadCastable(); ReadGroup(); ReadPurge(); purgeOwed = nil end
