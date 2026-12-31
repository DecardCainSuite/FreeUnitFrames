-- FreeUnitFrames - core: settings, media, tags, events
-- Unit frames built on oUF (MIT). Layout and options are our own code.

local ADDON, ns = ...
local oUF = ns.oUF
ns.oUF = oUF

ns.MEDIA = "Interface\\AddOns\\" .. ADDON .. "\\Media\\"
ns.WHITE = "Interface\\Buttons\\WHITE8x8"

-- ------------------------------------------------------------ units
-- order = order of the selector in the options window
ns.UNITS = { "player", "target", "targettarget", "focus", "focustarget", "pet", "party", "raid", "boss" }
ns.UNIT_LABEL = {
    player = "Player", target = "Target", targettarget = "Target of Target", focus = "Focus",
    focustarget = "Focus Target", pet = "Pet", party = "Party", raid = "Raid", boss = "Boss",
}
ns.UNIT_SHORT = {
    player = "Player", target = "Target", targettarget = "ToT", focus = "Focus",
    focustarget = "Focus T.", pet = "Pet", party = "Party", raid = "Raid", boss = "Boss",
}
ns.GROUP_UNITS = { party = true, raid = true, boss = true }

-- ------------------------------------------------------------ defaults
local function text(enable, format, point, x, y, size)
    return {
        enable = enable, format = format, point = point, x = x, y = y, size = size or 0,
        attach = "HEALTH",          -- HEALTH, POWER or FRAME
        font = "INHERIT",           -- INHERIT (General) or a font key
        width = 0,                  -- max width (0 = no limit, long text is cut)
        outline = "INHERIT",        -- INHERIT (General), NONE, OUTLINE, THICKOUTLINE
        useColor = false,           -- off: white, or the colour codes of the tags ([raidcolor]...)
        color = { 1, 1, 1 },
    }
end
ns.NewText = function(name)
    local t = text(true, "[name]", "CENTER", 0, 0)
    t.name = name
    t.id = tostring(math.floor((GetTime and GetTime() or 0) * 1000)) .. tostring(math.random(100, 999))
    return t
end

-- Aura filter presets. Each sets: who (all / mine / others), types (only auras with one
-- of these game flags; none ticked = no restriction), durationMode (any / timed / permanent)
-- and maxDuration (seconds, 0 = no limit).
ns.AURA_PRESETS = {
    { key = "all",         label = "Everything (Blizzard-like)", who = "all",    types = {}, durationMode = "any" },
    { key = "mine",        label = "Mine only",                  who = "mine",   types = {}, durationMode = "any" },
    { key = "others",      label = "Others only",                who = "others", types = {}, durationMode = "any" },
    { key = "dispellable", label = "What I can dispel",          who = "all",    types = { dispellable = true }, durationMode = "any" },
    { key = "raid",        label = "Raid-relevant",              who = "all",    types = { raid = true }, durationMode = "any" },
    { key = "cc",          label = "Crowd control",              who = "all",    types = { cc = true }, durationMode = "any" },
    { key = "defensive",   label = "Defensive cooldowns",        who = "all",    types = { defensive = true, external = true }, durationMode = "any" },
    { key = "timed",       label = "Timed only (no permanent)",  who = "all",    types = {}, durationMode = "timed" },
    { key = "permanent",   label = "Permanent only",             who = "all",    types = {}, durationMode = "permanent" },
    { key = "myshort",     label = "My short effects (< 1 min)", who = "mine",   types = {}, durationMode = "timed", maxDuration = 60 },
}
function ns.ApplyAuraPreset(c, key)
    for _, pr in ipairs(ns.AURA_PRESETS) do
        if pr.key == key then
            c.preset = key
            c.who = pr.who
            c.types = {}
            for k, v in pairs(pr.types) do c.types[k] = v end
            c.durationMode = pr.durationMode
            c.maxDuration = pr.maxDuration or 0
            return true
        end
    end
end
-- old settings (v0.1 had a single "filter" value)
local function MigrateAuraFilter(c)
    if c and c.filter ~= nil then
        ns.ApplyAuraPreset(c, c.filter == "dispellable" and "dispellable" or c.filter)
        c.filter = nil
    end
end

local function auras(enable, size, perRow, rows, side, gx, gy, x, y, filter)
    return {
        enable = enable, size = size, perRow = perRow, rows = rows, spacing = 2,
        side = side, growthX = gx, growthY = gy, x = x, y = y, filter = filter,
        anchorTo = "FRAME", showDuration = true, showCount = true, typeBorder = true,
        durationSize = 0, countSize = 0, durationPoint = "CENTER",   -- 0 = size from the icon size
        -- text look (duration numbers and stack counts): font INHERIT = General font; outline INHERIT = General outline
        durationFont = "INHERIT", durationOutline = "OUTLINE", durationColor = { 1, 1, 1 },
        countFont = "INHERIT", countOutline = "OUTLINE", countColor = { 1, 1, 1 },
    }
end

-- Temporary weapon enchants / poisons of the player (own row of icons). place: BUFFS = after the buff rows
-- (buff icon size and spacing), FRAME = detached, next to the unit frame, SCREEN = free on the screen (mover).
-- Never anchored to an aura container.
local function enchants()
    return {
        enable = true, place = "BUFFS",
        size = 0, spacing = 2,                      -- size 0 = the buff icon size (detached rows only)
        growth = "RIGHT",                           -- RIGHT, LEFT, UP, DOWN
        anchor = "BOTTOM", x = 0, y = -4,           -- FRAME: point of the unit frame the row hangs from
        screen = { "CENTER", 0, -120 },             -- SCREEN: point, x, y from the screen
        showDuration = true, showCount = true,      -- showCount = charges (poisons)
        durationSize = 0, countSize = 0, durationPoint = "CENTER",
        durationFont = "INHERIT", durationOutline = "OUTLINE", durationColor = { 1, 1, 1 },
        countFont = "INHERIT", countOutline = "OUTLINE", countColor = { 1, 1, 1 },
    }
end

local BASE = {
    enable = true,
    width = 220, height = 38,
    scale = 1,                  -- size of the whole frame (multiplied by the General scale)
    barAlpha = 1,               -- opacity of the health and power bars (texts stay opaque)
    -- borders: mode INHERIT (General settings), SHOW or HIDE; own colour / thickness optional
    border = { mode = "INHERIT", useColor = false, color = { 0, 0, 0, 1 }, size = 0 },
    pos = { "CENTER", 0, 0 },
    health = { colorClass = true, colorReaction = true, colorTapped = true, color = { 0.20, 0.21, 0.24 },
               bgMode = "dark", bgColor = { 0.12, 0.12, 0.13 }, bgMult = 0.3, reverse = false, vertical = false },
    power = { enable = true, position = "BOTTOM", height = 8, gap = 1, colorPower = true, colorClass = false, color = { 0.30, 0.50, 0.85 },
              bgMode = "dark", bgColor = { 0.12, 0.12, 0.13 }, bgMult = 0.3,
              -- detach: NONE (inside the frame), FRAME (own box next to the frame) or SCREEN (anywhere, single frames)
              detach = "NONE", detAnchor = "BOTTOM", detX = 0, detY = -4, detW = 0, detH = 0, screen = { "CENTER", 0, -200 },
              border = { mode = "INHERIT", useColor = false, color = { 0, 0, 0, 1 }, size = 0 } },
    portrait = { enable = false, style = "3D", side = "LEFT", width = 0,
                 anchor = "LEFT", size = 0, detHeight = 0, x = -4, y = 0, alpha = 0.35,
                 -- 3D model
                 zoom = 1, distance = 1, modelX = 0, modelY = 0, rotation = 0, desaturate = 0, paused = false,
                 background = true, bgColor = { 0.06, 0.06, 0.07, 1 },
                 border = { mode = "INHERIT", useColor = false, color = { 0, 0, 0, 1 }, size = 0 } },
    texts = {
        name   = text(true, "[raidcolor][name]", "TOPLEFT", 4, -3),
        health = text(true, "[fuf:hpstatus]", "BOTTOMRIGHT", -4, 3),
        power  = text(false, "[fuf:pp]", "BOTTOMLEFT", 4, 3),
        level  = text(true, "[difficulty][smartlevel]", "TOPRIGHT", -4, -3),
        custom = {},            -- extra texts added by the user
    },
    castbar = { enable = false, width = 0, height = 18, icon = true, showName = true, showTime = true, x = 0, y = -4,
                color = { 1.00, 0.54, 0.24 }, shieldColor = { 0.60, 0.60, 0.62 },
                colorClass = false,                                  -- players: class colour instead of the bar colour
                onScreen = false, screen = { "CENTER", 0, -240 },   -- free on the screen (single frames)
                border = { mode = "INHERIT", useColor = false, color = { 0, 0, 0, 1 }, size = 0 } },
    buffs   = auras(false, 22, 8, 1, "TOP", "RIGHT", "UP", 0, 2, "all"),
    debuffs = auras(false, 26, 7, 1, "TOP", "RIGHT", "UP", 0, 2, "all"),
    raidIcon  = { enable = true, size = 18, point = "TOP", x = 0, y = 8 },
    leader    = { enable = true, size = 14, point = "TOPLEFT", x = 2, y = 8 },
    role      = { enable = false, size = 14, point = "TOPRIGHT", x = -2, y = 8 },   -- group role (tank / healer / damage)
    combat    = { enable = false, size = 18, point = "CENTER", x = 0, y = 0 },
    resting   = { enable = false, size = 18, point = "TOPLEFT", x = -6, y = 8 },
    -- 0.13.0: faction PvP flag (oUF PvPIndicator) and the elite / rare dragon (LEFT-side corner by default)
    pvp       = { enable = false, size = 20, point = "TOPRIGHT", x = 4, y = 8 },
    classif   = { enable = false, size = 20, point = "RIGHT", x = 16, y = 0, outline = false },   -- outline: a coloured frame edge
    readyCheck = { enable = true, size = 18, point = "CENTER", x = 0, y = 0 },
    threat    = { enable = true },
    threatText = { enable = false, size = 13, point = "BOTTOMLEFT", x = 20, y = 9 },   -- 0.18.0: target, focus and boss
    -- 0.18.0: incoming heals and shields, after the health fill
    prediction = { heals = true, absorbs = true, myColor = { 0.20, 0.85, 0.40, 0.75 }, otherColor = { 0.10, 0.55, 0.30, 0.75 },
                   absorbColor = { 0.55, 0.80, 1.00, 0.70 } },
    range     = { enable = false, alpha = 0.45 },
    classPower = { enable = false, height = 6, gap = 2, width = 0, where = "TARGET_TOP", visibility = "COMBAT_HOSTILE", onScreen = false, screen = { "CENTER", 0, -170 }, border = { mode = "INHERIT", useColor = false, color = { 0, 0, 0, 1 }, size = 0 },
                   -- look: BARS (fill the width), SQUARES, CIRCLES, DIAMONDS, STARS, VERTICAL (thin sticks), TALLY (hand-written marks)
                   style = "BARS", size = 16, thickness = 3, align = "CENTER",
                   colorMode = "POWER", color = { 1, 0.85, 0.2 }, color2 = { 1, 0.3, 0.15 },   -- POWER, CUSTOM, GRADIENT (color -> color2), CLASS
                   colorFull = false, fullColor = { 1, 0.25, 0.2 },                              -- other colour once every point is there
                   showEmpty = true, emptyColor = { 0.12, 0.12, 0.13, 1 },
                   inset = 0,                                                                    -- fill smaller than the point (share of its size)
                   animate = true, animSpeed = 1,
                   -- tally marks: line (1 hand-drawn, 2 pencil, 3 chalk, 4 plain), irregularity 0-2, new shapes each series,
                   -- space between marks (0 = auto), empty marks
                   line = 1, irregular = 1, newShapes = true, tallyGap = 0, tallyEmpty = false },
    -- hunter pet happiness: an icon on the pet frame (FRAME) or anywhere on the screen (SCREEN)
    happiness = { enable = false, style = "FACE", size = 20, place = "FRAME", point = "LEFT", x = -4, y = 0,
                  screen = { "CENTER", -485, -150 }, hideHappy = false, tooltip = true },
    -- 0.13.0: hunter pet experience, a thin bar just under the pet frame
    petXP = { enable = false, height = 3, width = 0, x = 0, y = -1, color = { 0.55, 0.35, 0.90 },
              onScreen = false, screen = { "CENTER", 0, -220 } },   -- onScreen: a mover, free on the screen
}

BASE.buffs.enchants = enchants()

-- 0.17.0: aura zones instead of the two blocks above (Auras.lua). Off: saved settings keep their blocks.
BASE.zones = { enable = false }
-- class buffs. Player: a row under the frame (OFF, CHECK, MISSING, ACTIVE). Party / raid: what a member lacks
-- (OFF, MINE = what I can cast, ALL = what the group can give), out of combat.
local function missing(size, max, x, y) return { scope = "OFF", size = size, spacing = 2, max = max, x = x, y = y } end

local OVERRIDES = {
    player = {
        pos = { "CENTER", -310, -190 },
        texts = { level = { enable = false } },
        castbar = { enable = true },
        combat = { enable = true }, resting = { enable = true },
        pvp = { enable = true },
        classPower = { enable = true },
        debuffs = { enable = true, filter = "all" },
        classBuffs = { mode = "OFF", size = 22, spacing = 2, x = 0, y = -3, showDuration = true },
    },
    target = {
        pos = { "CENTER", 310, -190 },
        castbar = { enable = true },
        buffs = { enable = true, side = "BOTTOM", growthY = "DOWN", y = -4 },
        pvp = { enable = true }, classif = { enable = true, outline = true },
        debuffs = { enable = true, filter = "mine" },
        range = { enable = true },
    },
    targettarget = {
        width = 120, height = 26, pos = { "CENTER", 505, -190 },
        power = { enable = false },
        texts = { name = { point = "CENTER", x = 0, y = 0 }, health = { enable = false }, level = { enable = false } },
        raidIcon = { size = 14 }, range = { enable = true },
    },
    focus = {
        width = 180, height = 30, pos = { "CENTER", 310, -275 },
        castbar = { enable = true },
        debuffs = { enable = true, size = 22, filter = "mine" },
        pvp = { enable = true }, classif = { enable = true, outline = true },
        texts = { level = { enable = false } },
        range = { enable = true },
    },
    focustarget = {
        width = 120, height = 26, pos = { "CENTER", 470, -275 },
        power = { enable = false },
        texts = { name = { point = "CENTER", x = 0, y = 0 }, health = { enable = false }, level = { enable = false } },
        range = { enable = true },
    },
    pet = {
        width = 130, height = 26, pos = { "CENTER", -485, -190 },
        power = { height = 5 },
        texts = { health = { enable = false }, level = { enable = false } },
        range = { enable = true },
        happiness = { enable = true },
        petXP = { enable = true },
    },
    party = {
        width = 190, height = 40, pos = { "LEFT", 30, 120 },
        texts = { level = { enable = false } },
        buffs = { enable = false },
        debuffs = { enable = true, size = 24, side = "RIGHT", growthX = "RIGHT", growthY = "DOWN", x = 4, y = 0, filter = "all" },
        range = { enable = true },
        role = { enable = true },
        group = { growth = "DOWN", spacing = 26, showPlayer = true, showSolo = false, from = 2 },
        missing = missing(20, 2, 2, 6),
    },
    raid = {
        width = 80, height = 40, pos = { "TOPLEFT", 30, -30 },
        power = { height = 4 },
        texts = {
            name = { format = "[raidcolor][name]", point = "CENTER", x = 0, y = 4, size = 11 },
            health = { format = "[fuf:status]", point = "CENTER", x = 0, y = -8, size = 10 },
            level = { enable = false },
        },
        debuffs = { enable = true, size = 16, perRow = 3, side = "BOTTOM", growthY = "UP", x = 2, y = 6, filter = "dispellable" },
        raidIcon = { size = 14 },
        leader = { size = 12 },
        role = { enable = true, size = 12 },
        range = { enable = true },
        group = { growth = "DOWN", spacing = 3, groupSpacing = 6, groupGrowth = "RIGHT", unitsPerGroup = 5, numGroups = 8,
                  groupBy = "GROUP", groupFilter = "1,2,3,4,5,6,7,8", showPlayer = true, raidOnly = true },   -- raidOnly: read once by PrepareProfile (0.18.0: tiers)
        missing = missing(20, 1, 2, 2),
    },
    boss = {
        width = 200, height = 36, pos = { "RIGHT", -260, 160 },
        castbar = { enable = true },
        classif = { enable = true, outline = true },
        debuffs = { enable = true, filter = "mine", side = "LEFT", growthX = "LEFT", growthY = "DOWN", x = -4, y = 0, size = 24, perRow = 5 },
        range = { enable = true },
        group = { growth = "DOWN", spacing = 34 },
    },
}

local GLOBAL_DEFAULTS = {
    texture = "fuf-flat",
    bgTexture = "fuf-flat",
    font = "ARIALN",
    fontSize = 12,
    outline = "NONE",
    bgColor = { 0.06, 0.06, 0.07, 0.85 },
    borderColor = { 0, 0, 0, 1 },
    border = true,
    borderSize = 1,
    hideBlizzard = true,
    keepBlizzardCast = false,   -- 0.13.0: show the game's own cast bar too (the castbar of the player frame stays)
    scale = 1,                  -- size of every frame (each frame can add its own scale)
}

local function copy(t)
    if type(t) ~= "table" then return t end
    local r = {}
    for k, v in pairs(t) do r[k] = copy(v) end
    return r
end
ns.Copy = copy

local function merge(dst, src) -- deep merge src into dst (src wins)
    for k, v in pairs(src) do
        if type(v) == "table" and type(dst[k]) == "table" and #v == 0 then merge(dst[k], v) else dst[k] = copy(v) end
    end
    return dst
end

local function fill(dst, def) -- add missing keys only
    for k, v in pairs(def) do
        if dst[k] == nil then dst[k] = copy(v)
        elseif type(v) == "table" and type(dst[k]) == "table" and #v == 0 then fill(dst[k], v) end
    end
    return dst
end

function ns.UnitDefaults(unit)
    local d = copy(BASE)
    merge(d, OVERRIDES[unit] or {})
    MigrateAuraFilter(d.buffs)
    MigrateAuraFilter(d.debuffs)
    if unit == "raid" then d.tiers = ns.TierDefaults() end
    return d
end

-- ------------------------------------------------------------ saved settings & profiles
-- FreeUnitFramesDB = {
--   profiles    = { [name] = { units = {...}, global = {...} } },
--   profileKeys = { ["Name - Realm"] = profileName },   -- which profile each character uses
--   minimap, errors, version                           -- account-wide
-- }
local db, prof, charKey
function ns.GetDB() return prof and db end
function ns.Unit(unit) return prof and (prof.units[unit] or (ns.TierCfg and ns.TierCfg[unit])) end   -- raid10, raid20, raid40: Spawn.lua
function ns.Global() return prof and prof.global end

local function PrepareProfile(pr)
    pr.units = pr.units or {}
    for _, u in ipairs(ns.UNITS) do
        local old = pr.units[u]
        local had = old and old.debuffs and old.debuffs.filter
        local hadB = old and old.buffs and old.buffs.filter
        -- 0.18.0: Party / Raid 10 / Raid 20 / Raid 40 (Spawn.lua). "Only in raids of 6+" turned off = raid frames from 2 players
        if u == "raid" then
            old = old or {}
            old.tiers = fill(old.tiers or {}, ns.TierDefaults(old.group and old.group.raidOnly == false and 2 or 6))
        end
        pr.units[u] = fill(old or {}, ns.UnitDefaults(u))
        if had then pr.units[u].debuffs.filter = had end
        if hadB then pr.units[u].buffs.filter = hadB end
        MigrateAuraFilter(pr.units[u].buffs)
        MigrateAuraFilter(pr.units[u].debuffs)
    end
    -- 0.17.0: the focus castbar the layout presets put over the frame goes under it (Presets.lua). Only when its place
    -- and size are still exactly the preset's: a castbar the player moved or resized stays.
    local fc = pr.units.focus.castbar
    if fc.width == 239 and fc.height == 38 and fc.x == -40 and fc.y == 40 and not fc.onScreen then
        fc.width, fc.height, fc.x, fc.y = 160, 24, 40, -3
    end
    -- 0.18.0: with the raid marker of the Free UI layout (40, right of the frame), the dragon left at its default place
    -- would sit under it, and the threat number on the power text
    for u, at in pairs({ target = { "LEFT", -14 }, focus = { "LEFT", -14 }, boss = { "RIGHT", -14 } }) do
        local c, r, t = pr.units[u].classif, pr.units[u].raidIcon, pr.units[u].threatText
        if r.enable and r.size == 40 and r.point == "RIGHT" and r.x == 22 then
            if c.size == 20 and c.point == "RIGHT" and c.x == 16 and c.y == 0 then c.point, c.x = at[1], at[2] end
            if t.point == "BOTTOMLEFT" and t.x == 20 and t.y == 9 then t.point, t.x, t.y = "LEFT", 20, 12 end
        end
    end
    pr.global = fill(pr.global or {}, GLOBAL_DEFAULTS)
    pr.global.minimap = nil -- the minimap button is account-wide (db.minimap)
    return pr
end

local function InitDB()
    FreeUnitFramesDB = FreeUnitFramesDB or {}
    db = FreeUnitFramesDB
    db.profiles = db.profiles or {}
    db.profileKeys = db.profileKeys or {}
    -- v0.1/v0.2 kept one set of settings at the root: it becomes the "Default" profile
    local legacy = (db.units or db.global) and true or false
    if db.units or db.global then
        local old = db.global or {}
        db.minimap = db.minimap or old.minimap
        db.profiles.Default = db.profiles.Default or { units = db.units, global = old }
        db.units, db.global = nil, nil
    end
    db.minimap = db.minimap or { hide = false }
    db.grid = db.grid or {}          -- unlock mode: snap / grid settings (LibFreeGrid fills the defaults), account-wide
    db.preview = db.preview or {}    -- options preview: simulated class / unit type (nil = automatic)
    if (db.version or 0) < 2 then
        for _, pr in pairs(db.profiles) do if pr.global then pr.global.outline = "NONE" end end
    end
    db.version = 3
    -- 0.12: the full name ("Decard Exe"; UnitName gives the first name only on this server, so two characters with the
    -- same first name shared a profile). A character with no full-name key takes over its old first-name key's profile
    -- (its own copy when that was the old per-character profile, named after the first name).
    local LFP = LibStub and LibStub("LibFreeProfiles-1.0", true)
    local first, realm = UnitName("player"), GetRealmName()
    if realm == "" then realm = nil end
    local name = (LFP and LFP.FullName and LFP.FullName()) or first
    charKey = (name or "?") .. " - " .. (realm or "?")
    local pname = db.profileKeys[charKey]
    if not pname and first and name then
        local olds = { (first or "?") .. " - " .. (realm or "?"), name .. " - ?", first .. " - ?", name .. " - ", first .. " - " }
        for _, ok in ipairs(olds) do
            local old = ok ~= charKey and db.profileKeys[ok]
            if old and db.profiles[old] then
                pname = old
                if old == first and name ~= first then
                    pname = name
                    if not db.profiles[pname] then db.profiles[pname] = copy(db.profiles[old]) end
                end
                db.profileKeys[charKey] = pname
                break
            end
        end
    end
    if not pname and legacy then
        pname = "Default"        -- settings migrated from v0.1/v0.2 stay on the shared Default profile
    elseif not pname then
        -- first login of this character: its own profile, a deep copy of "Default" (which holds the shipped defaults)
        db.profiles.Default = PrepareProfile(db.profiles.Default or {})
        pname = name or "Default"
        if not name or name == "?" then
            pname = "Default"
        elseif db.profiles[pname] then
            -- a profile with that name exists: reuse it unless another character already uses it
            for k, v in pairs(db.profileKeys) do if v == pname and k ~= charKey then pname = charKey; break end end
        end
        if not db.profiles[pname] then db.profiles[pname] = copy(db.profiles.Default) end
    end
    db.profiles[pname] = db.profiles[pname] or {}
    db.profileKeys[charKey] = pname
    prof = PrepareProfile(db.profiles[pname])
end

function ns.CurrentProfile() return db and db.profileKeys[charKey] end
function ns.ProfileList()
    local out = {}
    for name in pairs(db.profiles) do out[#out + 1] = name end
    table.sort(out)
    return out
end
local function Switched()
    if ns.UpdateAll then ns.UpdateAll() end
    if ns.OnChanged then ns.OnChanged() end
end
-- Use (and create if needed) a profile for this character. copyFrom: start as a copy of that profile.
function ns.SetProfile(name, copyFrom)
    if not name or name == "" then return end
    if InCombatLockdown() then print("|cffff8a3dFreeUnitFrames|r: profiles cannot be changed in combat."); return end
    if not db.profiles[name] then
        db.profiles[name] = (copyFrom and db.profiles[copyFrom]) and copy(db.profiles[copyFrom]) or {}
    end
    db.profileKeys[charKey] = name
    prof = PrepareProfile(db.profiles[name])
    Switched()
end
function ns.CopyProfileFrom(name)
    local cur = ns.CurrentProfile()
    if not db.profiles[name] or name == cur then return end
    db.profiles[cur] = copy(db.profiles[name])
    prof = PrepareProfile(db.profiles[cur])
    Switched()
end
function ns.ResetProfile()
    local cur = ns.CurrentProfile()
    db.profiles[cur] = {}
    prof = PrepareProfile(db.profiles[cur])
    Switched()
end
function ns.DeleteProfile(name)
    if not db.profiles[name] or name == ns.CurrentProfile() then return end
    db.profiles[name] = nil
    for k, v in pairs(db.profileKeys) do if v == name then db.profileKeys[k] = "Default" end end
    db.profiles.Default = db.profiles.Default or {}
    if ns.OnChanged then ns.OnChanged() end
end
-- export / import (one line of text, read back without running any code)
local LFP = LibStub and LibStub("LibFreeProfiles-1.0", true)
function ns.ExportProfile()
    if not LFP then return end
    LFP:ShowExport("Export profile: " .. (ns.CurrentProfile() or "?"), LFP.Encode("FreeUnitFrames", db.profiles[ns.CurrentProfile()]))
end
function ns.ImportProfile()
    if not LFP then return end
    LFP:ShowImport("Import a Free Unit Frames profile", "Imported", function(text, name)
        if InCombatLockdown() then return false, "Not in combat." end
        local ok, data = LFP.Decode("FreeUnitFrames", text)
        if not ok then return false, data end
        if type(data.units) ~= "table" and type(data.global) ~= "table" then return false, "The text holds no unit frame settings." end
        name = (name and name ~= "") and name or "Imported"
        db.profiles[name] = data
        db.profileKeys[charKey] = name
        prof = PrepareProfile(db.profiles[name])
        Switched()
        return true, name
    end)
end
function ns.ProfileUsers(name)
    local n = 0
    for _, v in pairs(db.profileKeys) do if v == name then n = n + 1 end end
    return n
end

function ns.ResetUnit(unit)
    prof.units[unit] = ns.UnitDefaults(unit)
end

-- Copy the look of one unit onto another: colours, textures, fonts, sizes, borders, formats...
-- Never the placement: where the frame is, where its texts, auras, castbar, portrait and bars sit.
local KEEP = { pos = true, enable = true, group = true, tiers = true }
local PLACEMENT = {
    pos = true, point = true, x = true, y = true, side = true, anchor = true, attach = true,
    growthX = true, growthY = true, anchorTo = true, onScreen = true, screen = true, where = true,
    attachTo = true, attachPos = true,
    detach = true, detAnchor = true, detX = true, detY = true, position = true, modelX = true, modelY = true,
    place = true, growth = true,
}
local function copyLook(src, dst)
    for k, v in pairs(src) do
        if not PLACEMENT[k] then
            if type(v) == "table" and type(dst[k]) == "table" and #v == 0 then
                copyLook(v, dst[k])                      -- sub-settings: go inside
            elseif type(v) == "table" and type(dst[k]) == "table" and k == "custom" then
                -- custom texts: keep the placement of the ones that exist on both sides
                for i, t in ipairs(v) do
                    if dst[k][i] then copyLook(t, dst[k][i]) else dst[k][i] = copy(t) end
                end
            else
                dst[k] = copy(v)
            end
        end
    end
end
function ns.CopyUnit(from, to)
    if from == to then return end
    local src, dst = prof.units[from], prof.units[to]
    if not (src and dst) then return end
    for k, v in pairs(src) do
        if not KEEP[k] then
            if type(v) == "table" and type(dst[k]) == "table" then copyLook(v, dst[k]) else dst[k] = copy(v) end
        end
    end
end

-- Reset one tab of the options for one unit (or the General page)
ns.TAB_KEYS = {
    frame = { "width", "height", "scale", "pos", "barAlpha", "border" },
    portrait = { "portrait" },
    bars = { "health", "power", "prediction" },
    combo = { "classPower" },
    texts = { "texts" },
    auras = { "buffs", "debuffs" },
    castbar = { "castbar" },
    detach = { "power.detach", "power.detAnchor", "power.detX", "power.detY", "power.detW", "power.detH", "power.screen", "power.border",
               "castbar.onScreen", "castbar.screen" },
    indicators = { "raidIcon", "leader", "role", "readyCheck", "combat", "resting", "pvp", "classif", "petXP", "threat", "threatText", "range" },
    happiness = { "happiness" },
    group = { "group", "tiers" },
}
function ns.ResetTab(unit, tab)
    local d = ns.UnitDefaults(unit)
    local u = prof.units[unit]
    if not (u and d) then return end
    if tab == "frame" then u.attachTo, u.attachPos = nil, nil end
    for _, path in ipairs(ns.TAB_KEYS[tab] or {}) do
        local v = ns.GetPath(d, path)
        if v ~= nil then ns.SetPath(u, path, copy(v)) end
    end
end
function ns.ResetGlobal()
    local keepMinimap = prof.global and prof.global.minimap
    prof.global = copy(GLOBAL_DEFAULTS)
    prof.global.minimap = keepMinimap
end

-- Dotted-path helpers ("health.colorClass")
function ns.GetPath(t, path)
    for key in path:gmatch("[^%.]+") do
        if type(t) ~= "table" then return nil end
        t = t[tonumber(key) or key]
    end
    return t
end
function ns.SetPath(t, path, value)
    local keys = {}
    for key in path:gmatch("[^%.]+") do keys[#keys + 1] = tonumber(key) or key end
    for i = 1, #keys - 1 do
        t[keys[i]] = t[keys[i]] or {}
        t = t[keys[i]]
    end
    t[keys[#keys]] = value
end

-- ------------------------------------------------------------ media
local LSM = LibStub and LibStub("LibSharedMedia-3.0", true)
ns.LSM = LSM

local BUILTIN_TEX = {
    { key = "fuf-flat",   label = "Flat",   path = ns.WHITE },
    { key = "fuf-smooth", label = "Smooth", path = ns.MEDIA .. "bar-smooth" },
    { key = "fuf-glass",  label = "Glass",  path = ns.MEDIA .. "bar-glass" },
    { key = "fuf-stripe", label = "Stripes", path = ns.MEDIA .. "bar-stripe" },
    { key = "blizzard",   label = "Blizzard", path = "Interface\\TargetingFrame\\UI-StatusBar" },
    { key = "blizzard-raid", label = "Blizzard Raid", path = "Interface\\RaidFrame\\Raid-Bar-Hp-Fill" },
}
local function list(builtin, kind)
    local out, seen = {}, {}
    for _, it in ipairs(builtin) do out[#out + 1] = it; seen[it.label] = true end
    if LSM then
        local names = LSM:List(kind)
        for _, name in ipairs(names) do
            if not seen[name] then out[#out + 1] = { key = "lsm:" .. name, label = name, path = LSM:Fetch(kind, name) } end
        end
    end
    return out
end
function ns.TextureList() return list(BUILTIN_TEX, "statusbar") end
-- fonts: LibFreeMedia lists only the fonts that really load (ARIALN, FRIZQT, MORPHEUS, SKURRI, PTSANS, EXPRESSWAY, HOMESPUN, lsm:*)
local LFM = LibStub and LibStub("LibFreeMedia-1.0", true)
ns.LFM = LFM
function ns.FontList()
    if LFM then return LFM:ListFonts() end
    return { { key = "ARIALN", label = "Arial Narrow", path = "Fonts\\ARIALN.TTF" } }
end

local function fetch(builtin, kind, key, fallback)
    for _, it in ipairs(builtin) do if it.key == key then return it.path end end
    if LSM and type(key) == "string" and key:sub(1, 4) == "lsm:" then
        local p = LSM:Fetch(kind, key:sub(5), true)
        if p then return p end
    end
    return fallback
end
function ns.Texture(key) return fetch(BUILTIN_TEX, "statusbar", key or prof.global.texture, ns.WHITE) end
function ns.FontPath(key)
    key = key or (prof and prof.global and prof.global.font)
    if LFM then return LFM:FontPath(key) end
    return "Fonts\\ARIALN.TTF"
end

-- Outline styles: NONE = plain with a drop shadow, CLEAN = plain without shadow,
-- OUTLINE, THICKOUTLINE, MONOCHROMEOUTLINE (crisp pixel outline, best with pixel fonts)
ns.OUTLINE_LIST = {
    { key = "NONE", label = "Shadow" }, { key = "CLEAN", label = "None" }, { key = "OUTLINE", label = "Outline" },
    { key = "THICKOUTLINE", label = "Thick outline" }, { key = "MONOCHROMEOUTLINE", label = "Pixel outline" },
}
local OUTLINE_FLAGS = { NONE = "", CLEAN = "", OUTLINE = "OUTLINE", THICKOUTLINE = "THICKOUTLINE", MONOCHROMEOUTLINE = "OUTLINE, MONOCHROME" }
function ns.SetFont(fs, size, outlineOverride, fontKey)
    local g = prof.global
    local o = (outlineOverride and outlineOverride ~= "INHERIT") and outlineOverride or g.outline
    local flags = OUTLINE_FLAGS[o] or ""
    size = (size and size > 0) and size or g.fontSize
    local key = (fontKey and fontKey ~= "INHERIT") and fontKey or g.font
    if LFM then
        LFM:SetFont(fs, key, size, flags)
    else
        local path = ns.FontPath(key)
        if not fs:SetFont(path, size, flags) then fs:SetFont(STANDARD_TEXT_FONT, size, flags) end
    end
    if o == "NONE" then fs:SetShadowOffset(1, -1); fs:SetShadowColor(0, 0, 0, 1) else fs:SetShadowOffset(0, 0) end
end

-- ------------------------------------------------------------ tags
-- Values may be "secret" on WoW Forever: never compare or do maths on them,
-- only pass them to Blizzard formatting functions.
do
    local Methods, Events = oUF.Tags.Methods, oUF.Tags.Events
    local ScaleTo100 = CurveConstants and CurveConstants.ScaleTo100
    local Abbr = AbbreviateNumbers or function(v) return v end

    local function status(u)
        if UnitIsDead(u) then return "Dead" elseif UnitIsGhost(u) then return "Ghost"
        elseif not UnitIsConnected(u) then return "Offline" end
    end
    local function hpPercent(u, fmt)
        if UnitHealthPercent and ScaleTo100 then return format(fmt, UnitHealthPercent(u, true, ScaleTo100)) end
        local m, hp = UnitHealthMax(u), UnitHealth(u)
        if not (oUF:NotSecretValue(m) and oUF:NotSecretValue(hp)) then return "" end   -- secret: no arithmetic
        return format(fmt, m > 0 and hp / m * 100 or 0)
    end
    local function ppPercent(u, fmt)
        if UnitPowerPercent and ScaleTo100 then return format(fmt, UnitPowerPercent(u, nil, true, ScaleTo100)) end
        local m, p = UnitPowerMax(u), UnitPower(u)
        if not (oUF:NotSecretValue(m) and oUF:NotSecretValue(p)) then return "" end   -- secret: no arithmetic
        return format(fmt, m > 0 and p / m * 100 or 0)
    end

    local HP = "UNIT_HEALTH UNIT_MAXHEALTH UNIT_CONNECTION PLAYER_FLAGS_CHANGED"

    -- every tag is wrapped: a failing tag shows nothing instead of raising errors on each update
    local Methods = setmetatable({}, { __newindex = function(_, k, fn)
        oUF.Tags.Methods[k] = function(...)
            local ok, r = pcall(fn, ...)
            if ok then return r end
            if ns.Safe then ns.Safe("tag " .. k, error, r) end
        end
    end })
    local PP = "UNIT_POWER_FREQUENT UNIT_MAXPOWER UNIT_DISPLAYPOWER"

    Methods["fuf:hp"] = function(u) return Abbr(UnitHealth(u)) end
    Events["fuf:hp"] = HP
    Methods["fuf:maxhp"] = function(u) return Abbr(UnitHealthMax(u)) end
    Events["fuf:maxhp"] = HP
    Methods["fuf:perhp"] = function(u) return hpPercent(u, "%.1f%%") end
    Events["fuf:perhp"] = HP
    Methods["fuf:perhp0"] = function(u) return hpPercent(u, "%d%%") end
    Events["fuf:perhp0"] = HP
    Methods["fuf:hpfull"] = function(u) return status(u) or format("%s / %s", Abbr(UnitHealth(u)), Abbr(UnitHealthMax(u))) end
    Events["fuf:hpfull"] = HP
    Methods["fuf:hpstatus"] = function(u) return status(u) or format("%s | %s", Abbr(UnitHealth(u)), hpPercent(u, "%.1f%%")) end
    Events["fuf:hpstatus"] = HP
    Methods["fuf:status"] = function(u) return status(u) or hpPercent(u, "%d%%") end
    Events["fuf:status"] = HP
    -- name of the unit's own target, in its class colour ("Rawg - Rawg" on the target frame)
    Methods["fuf:targetname"] = function(u)
        local t = u .. "target"
        if not UnitExists(t) then return end
        local name = UnitName(t)
        if not oUF:NotSecretValue(name) then return name end   -- secret name: never formatted in Lua (audit)
        local _, class = UnitClass(t)
        local c = oUF:NotSecretValue(class) and class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
        if c and c.colorStr then return format("|c%s%s|r", c.colorStr, name) end
        return format("%s", name)
    end
    Events["fuf:targetname"] = "UNIT_TARGET UNIT_NAME_UPDATE"
    -- 0.18.0: the colour of a level, asked to the game for this very unit, as its own target frame does. The quest rule
    -- (GetQuestDifficultyColor, GetCreatureDifficultyColor), used before, turns grey too early on Forever. When the game
    -- does not answer (or without a unit): the rule of its own nameplate level (Blizzard_NamePlateLevelFrame, Camelot).
    function ns.LevelColour(unit, level)
        local names = QuestDifficultyColors
        if level and level <= 0 then
            local c = names and names.impossible
            return c and c.r or 1, c and c.g or 0.1, c and c.b or 0.1
        end
        if unit and C_PlayerInfo and C_PlayerInfo.GetContentDifficultyCreatureForPlayer and GetDifficultyColor then
            local ok, d = pcall(C_PlayerInfo.GetContentDifficultyCreatureForPlayer, unit)
            if ok and oUF:NotSecretValue(d) and d then
                local c = GetDifficultyColor(d)
                if c then return c.r, c.g, c.b end
            end
        end
        local mine = (UnitEffectiveLevel or UnitLevel)("player")
        local range = C_QuestLog and C_QuestLog.GetTrivialRange and C_QuestLog.GetTrivialRange()
        if names and level and oUF:NotSecretValue(mine) and mine and oUF:NotSecretValue(range) and range then
            local diff = level - mine
            local c = names[(diff < -range and "trivial") or (diff <= -3 and "standard") or (diff <= 2 and "difficult")
                or (diff <= 4 and "verydifficult") or "impossible"]
            if c then return c.r, c.g, c.b end
        end
        return 1, 0.82, 0
    end
    local function levelHex(u, l)
        local r, g, b = ns.LevelColour(u, l)
        return format("|cff%02x%02x%02x", math.floor(r * 255 + 0.5), math.floor(g * 255 + 0.5), math.floor(b * 255 + 0.5))
    end
    -- the colour before a level in a text ("[difficulty][smartlevel]"): oUF's own tag follows the quest rule
    Methods["difficulty"] = function(u)
        local attack = UnitCanAttack("player", u)
        if not oUF:NotSecretValue(attack) or not attack then return end
        local l = (UnitEffectiveLevel or UnitLevel)(u)
        if not oUF:NotSecretValue(l) then l = nil end
        return levelHex(u, l)
    end
    Events["difficulty"] = "UNIT_FACTION UNIT_LEVEL PLAYER_LEVEL_UP"
    -- your own level changes the colour of every level on screen: read again once the game has it
    local up = CreateFrame("Frame")
    up:RegisterEvent("PLAYER_LEVEL_UP")
    up:SetScript("OnEvent", function()
        C_Timer.After(0.5, function()
            for _, f in ipairs(oUF.objects or {}) do
                if f.UpdateTags and f:IsVisible() then ns.Safe("level colour", f.UpdateTags, f) end
            end
        end)
    end)
    -- level coloured by difficulty (yellow = same level), "??" for skull units
    Methods["fuf:level"] = function(u)
        local l = UnitLevel(u)
        if not oUF:NotSecretValue(l) then return format("%s", l) end
        local text = (l and l > 0) and tostring(l) or "??"
        return levelHex(u, l) .. text .. "|r"
    end
    Events["fuf:level"] = "UNIT_LEVEL PLAYER_LEVEL_UP UNIT_FACTION"
    -- 0.18.0: your threat on this enemy ("87"), nothing without a group or a pet
    if oUF.Tags.SharedEvents then oUF.Tags.SharedEvents.GROUP_ROSTER_UPDATE = true end
    Methods["fuf:threat"] = function(u) return ns.ThreatPercent and (ns.ThreatPercent(u)) end
    Events["fuf:threat"] = "UNIT_THREAT_LIST_UPDATE UNIT_THREAT_SITUATION_UPDATE GROUP_ROSTER_UPDATE"
    Methods["fuf:pp"] = function(u) return Abbr(UnitPower(u)) end
    Events["fuf:pp"] = PP
    Methods["fuf:perpp"] = function(u) return ppPercent(u, "%d%%") end
    Events["fuf:perpp"] = PP
    Methods["fuf:ppfull"] = function(u) return format("%s / %s", Abbr(UnitPower(u)), Abbr(UnitPowerMax(u))) end
    Events["fuf:ppfull"] = PP

    -- ---------------------------------------------------------------- tags of the "Free UI" preset
    -- Written for Free Unit Frames (same look as the texts of that ElvUI profile, not its code).
    -- Secret values (Forever) only go through Blizzard functions (format, AbbreviateNumbers, curves).
    local floor = math.floor
    local SHORT_STEPS = { { 1e12, "T" }, { 1e9, "B" }, { 1e6, "M" }, { 1e3, "K" } }
    local shortOpts
    if CreateAbbreviateConfig then
        local data = {}
        for i, s in ipairs(SHORT_STEPS) do
            data[i] = { breakpoint = s[1], abbreviation = s[2], significandDivisor = s[1] / 10, fractionDivisor = 10, abbreviationIsGlobal = false }
        end
        local ok, cfg = pcall(CreateAbbreviateConfig, data)
        if ok and cfg then shortOpts = { config = cfg } end
    end
    -- 1234 -> 1.2K, 156400 -> 156.4K, 1620000 -> 1.6M (one decimal, cut, not rounded)
    local function Short(v)
        if oUF:NotSecretValue(v) then
            v = tonumber(v) or 0
            for _, s in ipairs(SHORT_STEPS) do
                if v >= s[1] then return format("%s%s", floor(v / (s[1] / 10)) / 10, s[2]) end
            end
            return tostring(floor(v))
        end
        if shortOpts then
            local ok, r = pcall(Abbr, v, shortOpts)
            if ok and r then return r end
        end
        return Abbr(v)
    end
    ns.ShortValue = Short

    local function Hex(c)
        if not c then return "|cffcccccc" end
        local r, g, b = c.r or c[1] or 1, c.g or c[2] or 1, c.b or c[3] or 1
        return format("|cff%02x%02x%02x", floor(r * 255 + 0.5), floor(g * 255 + 0.5), floor(b * 255 + 0.5))
    end
    -- power colour of the unit (mana: the colour chosen in the General settings, if any)
    local function PowerHex(u)
        local ptype, token = UnitPowerType(u)
        local g = ns.Global and ns.Global()
        if (token == "MANA" or ptype == 0) and g and g.manaColor then return Hex(g.manaColor) end
        local pc = oUF.colors.power
        local c = (oUF:NotSecretValue(token) and token and pc[token]) or (oUF:NotSecretValue(ptype) and pc[ptype]) or pc.MANA
        return Hex(c)
    end
    -- class colour for players, reaction colour for NPCs
    local function UnitHex(u)
        if UnitIsPlayer(u) then
            local _, class = UnitClass(u)
            if oUF:NotSecretValue(class) and class then
                local c = (RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]) or oUF.colors.class[class]
                if c then return Hex(c) end
            elseif oUF:NotSecretValue(class) and class and C_ClassColor and C_ClassColor.GetClassColor then
                local c = C_ClassColor.GetClassColor(class)
                if c and c.GenerateHexColorMarkup then return c:GenerateHexColorMarkup() end
            end
        else
            local r = UnitReaction(u, "player")
            if oUF:NotSecretValue(r) and r and oUF.colors.reaction[r] then return Hex(oUF.colors.reaction[r]) end
        end
        return "|cffcccccc"
    end
    local function Wrap(text, hex)
        if oUF:NotSecretValue(text) and text == nil then return end   -- secret test first, then nil
        if not oUF:NotSecretValue(text) then
            if C_StringUtil and C_StringUtil.WrapString then return C_StringUtil.WrapString(text, hex, "|r") end
            return text
        end
        return hex .. text .. "|r"
    end

    -- current health, short ("156.4K")
    Methods["fuf:hpshort"] = function(u) return Short(UnitHealth(u)) end
    Events["fuf:hpshort"] = HP
    -- health percent as a whole number, without the % sign (add it with [fuf:perhpn<%])
    Methods["fuf:perhpn"] = function(u) return hpPercent(u, "%d") end
    Events["fuf:perhpn"] = HP

    -- power percent as a whole number, nothing when the bar is empty or full
    local hideEnds
    local function PowerPctHidden(u)
        local cur, mx = UnitPower(u), UnitPowerMax(u)
        if oUF:NotSecretValue(cur) and oUF:NotSecretValue(mx) then
            if not mx or mx == 0 or cur == mx then return end
            local p = floor(cur / mx * 100 + 0.5)
            if p > 0 then return tostring(p) end
            return
        end
        if not (UnitPowerPercent and C_StringUtil and C_StringUtil.TruncateWhenZero) then return end
        if not hideEnds and C_CurveUtil and C_CurveUtil.CreateCurve and Enum and Enum.LuaCurveType then
            -- steps 0..99 for 0..99 %, and full = 0: both ends then read as zero and are dropped
            hideEnds = C_CurveUtil.CreateCurve()
            hideEnds:SetType(Enum.LuaCurveType.Step)
            for i = 0, 99 do hideEnds:AddPoint(i / 100, i) end
            hideEnds:AddPoint(1, 0)
        end
        if not hideEnds then return end
        local t = C_StringUtil.TruncateWhenZero(UnitPowerPercent(u, nil, true, hideEnds))
        if not oUF:NotSecretValue(t) or (t and t ~= "") then return t end
    end
    Methods["fuf:perppn"] = function(u) return PowerPctHidden(u) end
    Events["fuf:perppn"] = PP
    Methods["fuf:perppnc"] = function(u) return Wrap(PowerPctHidden(u), PowerHex(u)) end
    Events["fuf:perppnc"] = PP

    -- name of the unit's target, class colour (players) or reaction colour (NPCs)
    Methods["fuf:targetnamec"] = function(u)
        local t = u .. "target"
        if not UnitExists(t) then return end
        local name = UnitName(t)
        if oUF:NotSecretValue(name) and name == nil then return end   -- secret test first, then nil
        return Wrap(name, UnitHex(t))
    end
    Events["fuf:targetnamec"] = "UNIT_TARGET UNIT_NAME_UPDATE UNIT_FACTION"

    -- names cut to 5 / 10 letters on friendly units (enemies keep their full name)
    local function Cut(s, n)
        local out, i = {}, 0
        for ch in s:gmatch("[%z\1-\127\194-\244][\128-\191]*") do
            i = i + 1
            if i > n then break end
            out[i] = ch
        end
        return table.concat(out)
    end
    local function ShortName(n)
        return function(u)
            local name = UnitName(u)
            if not oUF:NotSecretValue(name) then return name end   -- secret test before any compare (0.12.1)
            if name == nil then return end
            local friend = UnitIsFriend(u, "player")
            if oUF:NotSecretValue(friend) and friend then return Cut(name, n) end
            return name
        end
    end
    Methods["fuf:name5"] = ShortName(5)
    Events["fuf:name5"] = "UNIT_NAME_UPDATE UNIT_FACTION"
    Methods["fuf:name10"] = ShortName(10)
    Events["fuf:name10"] = "UNIT_NAME_UPDATE UNIT_FACTION"

    -- mana percent of group members flagged healer (mana colour), nothing for the others
    if oUF.Tags.SharedEvents then oUF.Tags.SharedEvents.PLAYER_ROLES_ASSIGNED = true end
    Methods["fuf:healermana"] = function(u)
        local role = UnitGroupRolesAssigned and UnitGroupRolesAssigned(u)
        if not (oUF:NotSecretValue(role) and role and role == "HEALER") then return end
        if UnitInPartyIsAI then
            local ai = UnitInPartyIsAI(u)
            if oUF:NotSecretValue(ai) and ai then return end
        end
        local mana = (Enum and Enum.PowerType and Enum.PowerType.Mana) or 0
        local hex = Hex((ns.Global and ns.Global() and ns.Global().manaColor) or oUF.colors.power.MANA)
        if UnitPowerPercent and ScaleTo100 then
            return Wrap(format("%d", UnitPowerPercent(u, mana, true, ScaleTo100)), hex)
        end
        local mx, cur = UnitPowerMax(u, mana), UnitPower(u, mana)
        if not (oUF:NotSecretValue(mx) and oUF:NotSecretValue(cur)) then return end   -- secret: no arithmetic (audit)
        if not mx or mx == 0 then return end
        return Wrap(format("%d", cur / mx * 100), hex)
    end
    Events["fuf:healermana"] = PP .. " GROUP_ROSTER_UPDATE PLAYER_ROLES_ASSIGNED"

    -- hunter pet: its happiness in colour ("Happy"), any other pet: "Pet"
    local HAPPY_COLORS = { { 0.69, 0.31, 0.31 }, { 0.65, 0.63, 0.35 }, { 0.33, 0.59, 0.33 } }
    if oUF.Tags.SharedEvents then oUF.Tags.SharedEvents.PET_UI_UPDATE = true end
    Methods["fuf:pethappy"] = function(u)
        local ok, hasUI, isHunter = pcall(HasPetUI)
        local same = UnitIsUnit("pet", u)
        if ok and hasUI and isHunter and oUF:NotSecretValue(same) and same then
            local fn = (C_PetInfo and C_PetInfo.GetPetHappiness) or GetPetHappiness
            local h = fn and fn()
            if oUF:NotSecretValue(h) and h and HAPPY_COLORS[h] then
                return Hex(HAPPY_COLORS[h]) .. (_G["PET_HAPPINESS" .. h] or ({ "Unhappy", "Content", "Happy" })[h]) .. "|r"
            end
        end
        return "Pet"
    end
    Events["fuf:pethappy"] = "UNIT_NAME_UPDATE UNIT_HAPPINESS PET_UI_UPDATE UNIT_PET"
end

-- Presets offered in the options window (any oUF tag string can also be typed)
ns.TAG_PRESETS = {
    name = {
        { key = "[raidcolor][name]", label = "Name (class colour)" },
        { key = "[name]", label = "Name" },
        { key = "[raidcolor][name]|r [fuf:level]", label = "Name + level" },
        { key = "[fuf:level] [raidcolor][name]", label = "Level + name" },
        { key = "[fuf:level] [raidcolor][name]|r - [fuf:targetname]", label = "Level + name - target" },
    },
    health = {
        { key = "[fuf:hpstatus]", label = "2.3K | 100.0%" },
        { key = "[fuf:hp]", label = "2.3K" },
        { key = "[fuf:hpfull]", label = "2.3K / 2.3K" },
        { key = "[fuf:perhp]", label = "100.0%" },
        { key = "[fuf:status]", label = "100% (or Dead/Offline)" },
        { key = "[missinghp]", label = "Missing health" },
    },
    power = {
        { key = "[fuf:pp]", label = "1.9K" },
        { key = "[fuf:ppfull]", label = "1.9K / 1.9K" },
        { key = "[fuf:perpp]", label = "100%" },
        { key = "[powercolor][fuf:pp]", label = "1.9K (power colour)" },
    },
    level = {
        { key = "[fuf:level]", label = "Level (difficulty colour)" },
        { key = "[difficulty][smartlevel]", label = "Level (oUF colour)" },
        { key = "[smartlevel]", label = "Level" },
        { key = "[difficulty][smartlevel] [shortclassification]", label = "Level + elite" },
        { key = "[smartclass]", label = "Class" },
    },
}

-- ------------------------------------------------------------ error capture
-- Errors are printed once and kept in FreeUnitFramesDB.errors (last 30) so they
-- can be read after logging out, even without an error-display addon.
local reported = {}
function ns.Safe(label, fn, ...)
    local args, n = { ... }, select("#", ...)
    local ok, err = xpcall(function() return fn(unpack(args, 1, n)) end, function(e)
        return tostring(e) .. "\n" .. (debugstack and debugstack(2, 8, 0) or "")
    end)
    if not ok then
        if db then
            db.errors = db.errors or {}
            table.insert(db.errors, { time = date and date("%Y-%m-%d %H:%M:%S") or "", where = label, error = err })
            while #db.errors > 30 do table.remove(db.errors, 1) end
        end
        local first = (err or ""):match("^[^\n]*")
        if not reported[label .. first] then
            reported[label .. first] = true
            print("|cffff8a3dFreeUnitFrames|r error (" .. label .. "): " .. first)
        end
    end
    return ok
end

do
    local all = {}
    for _, group in ipairs({ "name", "health", "power", "level" }) do
        for _, it in ipairs(ns.TAG_PRESETS[group]) do all[#all + 1] = it end
    end
    all[#all + 1] = { key = "[fuf:perpp]", label = "Power %" }
    all[#all + 1] = { key = "[fuf:threat<%]", label = "My threat % (enemy)" }
    all[#all + 1] = { key = "[classification]", label = "Classification" }
    all[#all + 1] = { key = "[status]", label = "Status (Dead / Offline / Zzz)" }
    ns.TAG_PRESETS.custom = all
end

-- ------------------------------------------------------------ layout presets
-- Change looks only: positions, castbars and portraits are left as they are.
local function T(enable, format, point, x, y, size)
    return { enable = enable, format = format, point = point, x = x, y = y, attach = "HEALTH",
             size = size or 11, font = "ARIALN", outline = "INHERIT", useColor = false, width = 0 }
end
local function setLook(u, look)
    local c = prof.units[u]
    for k, v in pairs(look) do
        if type(v) == "table" and type(c[k]) == "table" and #v == 0 then
            for k2, v2 in pairs(v) do
                if type(v2) == "table" and type(c[k][k2]) == "table" and #v2 == 0 then
                    for k3, v3 in pairs(v2) do c[k][k2][k3] = copy(v3) end
                else
                    c[k][k2] = copy(v2)
                end
            end
        else
            c[k] = copy(v)
        end
    end
end
ns.SetLook = setLook   -- used by Presets.lua

-- mana text colour picked from the reference screenshot (brightest pixel of "1.9K": 20, 108, 198)
local function MANA(t) t.useColor = true; t.color = { 20 / 255, 108 / 255, 198 / 255 }; return t end

ns.LAYOUT_PRESETS = {
    { key = "elvui", label = "ElvUI dark (player, target, ToT)", apply = function()
        -- dark health, clearly lighter missing part: the lost health must stand out
        local health = { colorClass = false, colorReaction = false, colorTapped = true, color = { 0.09, 0.09, 0.10 },
                         bgMode = "dark", bgColor = { 0.38, 0.38, 0.41 }, reverse = false, vertical = false }
        local power = { enable = true, position = "BOTTOM", height = 6, gap = 1, colorPower = false, colorClass = false,
                        color = { 0.27, 0.29, 0.33 }, bgMode = "dark", bgColor = { 0.06, 0.06, 0.07 } }
        setLook("player", {
            enable = true, width = 330, height = 40, barAlpha = 0.8, health = health, power = power,
            texts = {
                name   = T(true, "[raidcolor][name]|r [fuf:level]", "TOPRIGHT", -4, -3, 12),
                health = T(true, "[fuf:hpstatus]", "BOTTOMRIGHT", -4, 3, 11),
                power  = MANA(T(true, "[fuf:pp]", "BOTTOMLEFT", 4, 3, 11)),
                level  = T(false, "[difficulty][smartlevel]", "TOPRIGHT", -4, -3),
            },
            buffs = { enable = true, size = 26, perRow = 8, rows = 2, spacing = 2, side = "BOTTOM", growthX = "RIGHT", growthY = "DOWN", x = 0, y = -6, anchorTo = "FRAME" },
            debuffs = { enable = true, size = 30, perRow = 8, rows = 1, spacing = 2, side = "TOP", growthX = "RIGHT", growthY = "UP", x = 0, y = 6, anchorTo = "FRAME" },
        })
        ns.ApplyAuraPreset(prof.units.player.buffs, "all")
        ns.ApplyAuraPreset(prof.units.player.debuffs, "all")
        setLook("target", {
            enable = true, width = 330, height = 40, barAlpha = 0.8, health = health, power = power,
            texts = {
                name   = T(true, "[fuf:level] [raidcolor][name]|r - [fuf:targetname]", "TOPLEFT", 4, -3, 12),
                health = T(true, "[fuf:hpstatus]", "BOTTOMLEFT", 4, 3, 11),
                power  = MANA(T(true, "[fuf:pp]", "BOTTOMRIGHT", -4, 3, 11)),
                level  = T(false, "[difficulty][smartlevel]", "TOPRIGHT", -4, -3),
            },
            buffs = { enable = true, size = 26, perRow = 8, rows = 2, spacing = 2, side = "BOTTOM", growthX = "LEFT", growthY = "DOWN", x = 0, y = -6, anchorTo = "FRAME" },
            debuffs = { enable = true, size = 30, perRow = 8, rows = 1, spacing = 2, side = "TOP", growthX = "LEFT", growthY = "UP", x = 0, y = 6, anchorTo = "FRAME" },
        })
        ns.ApplyAuraPreset(prof.units.target.buffs, "all")
        ns.ApplyAuraPreset(prof.units.target.debuffs, "all")
        setLook("targettarget", {
            enable = true, width = 100, height = 22, barAlpha = 0.8, health = health, power = { enable = false },
            texts = {
                name   = T(true, "[raidcolor][name]", "CENTER", 0, 0, 11),
                health = T(false, "[fuf:hpstatus]", "BOTTOMRIGHT", -4, 3),
                power  = T(false, "[fuf:pp]", "BOTTOMLEFT", 4, 3),
                level  = T(false, "[difficulty][smartlevel]", "TOPRIGHT", -4, -3),
            },
            buffs = { enable = false }, debuffs = { enable = false },
        })
    end },
}

function ns.ApplyLayoutPreset(key)
    for _, pr in ipairs(ns.LAYOUT_PRESETS) do
        if pr.key == key then
            pr.apply()
            ns.UpdateAll()
            if ns.OnChanged then ns.OnChanged() end
            print("|cffff8a3dFreeUnitFrames|r: preset \"" .. pr.label .. "\" applied.")
            return true
        end
    end
end

-- ------------------------------------------------------------ apply / combat queue
local pending = {}
local queueFrame = CreateFrame("Frame")
queueFrame:SetScript("OnEvent", function(self)
    self:UnregisterEvent("PLAYER_REGEN_ENABLED")
    local all = pending.__all
    local units = pending
    pending = {}
    if all then ns.UpdateAll() else for u in pairs(units) do ns.UpdateUnit(u) end end
    print("|cffff8a3dFreeUnitFrames|r: changes made during combat have been applied.")
end)

function ns.Queue(unit)
    if unit then pending[unit] = true else pending.__all = true end
    queueFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
end

-- ------------------------------------------------------------ boot
local boot = CreateFrame("Frame")
boot:RegisterEvent("ADDON_LOADED")
boot:RegisterEvent("PLAYER_LOGIN")
boot:SetScript("OnEvent", function(self, event, name)
    if event == "PLAYER_LOGIN" then
        -- settings are loaded at login: the character name (needed for profiles) is known by then
        InitDB()
        db.errors = {}
        if ns.ReadAuraKnowledge then ns.Safe("aura knowledge", ns.ReadAuraKnowledge) end
        ns.SpawnAll()
        if ns.InitMinimap then ns.Safe("minimap", ns.InitMinimap) end
    end
end)

SLASH_FREEUNITFRAMES1 = "/fuf"
SLASH_FREEUNITFRAMES2 = "/freeunitframes"
SlashCmdList.FREEUNITFRAMES = function(msg)
    msg = (msg or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
    if msg == "unlock" or msg == "lock" or msg == "move" then
        ns.SetUnlocked(not ns.IsUnlocked())
    elseif msg == "test" then
        ns.SetTestMode(not ns.IsTestMode())
    elseif msg:match("^preset") then
        local key = msg:match("^preset%s+(%S+)") or "elvui"
        if not ns.ApplyLayoutPreset(key) then print("|cffff8a3dFreeUnitFrames|r: unknown preset. Try /fuf preset elvui or /fuf preset freeui") end
    elseif msg == "reset" then
        for _, u in ipairs(ns.UNITS) do ns.ResetUnit(u) end
        ns.UpdateAll()
        print("|cffff8a3dFreeUnitFrames|r: all frames reset.")
    else
        ns.ToggleConfig()
    end
end
