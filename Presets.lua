-- FreeUnitFrames - full layout presets (look AND place of every frame).
-- "Free UI": the frames of the Free UI layout (pixel-perfect scale): sizes, places, colours, texts, auras,
-- castbars and indicators. /fuf preset freeui, or Layout presets in the General tab; Free UI also puts the
-- frames at the places computed for the player's screen (applier at the end of this file).

local ADDON, ns = ...

local FONT, SIZE = "ARIALN", 14              -- a font of the game: presets never need another addon's files
                                             -- (Free UI's layout keeps the player's own font, see the applier)

-- text: format, point, attach (FRAME / HEALTH / POWER), x, y
local function T(format, point, attach, x, y, size)
    return { enable = true, format = format, point = point, attach = attach, x = x, y = y,
             size = size or SIZE, font = FONT, outline = "OUTLINE", useColor = false, width = 0 }
end
local OFF = { enable = false }

-- auras: size, per row, rows, spacing, side, growth x, growth y, x, y
local function A(size, perRow, rows, spacing, side, gx, gy, x, y)
    return { enable = true, size = size, perRow = perRow, rows = rows, spacing = spacing, side = side,
             growthX = gx, growthY = gy, x = x, y = y, anchorTo = "FRAME",
             showDuration = true, showCount = true, typeBorder = true,
             countFont = FONT, countOutline = "OUTLINE", countSize = 10, durationFont = FONT, durationOutline = "OUTLINE" }
end

-- indicator: size, point, x, y (x / y = centre of the icon from that point of the frame)
local function I(size, point, x, y) return { enable = true, size = size, point = point, x = x, y = y } end

-- castbar: green, red when it cannot be interrupted, dark background
local function C(t)
    t.enable = true
    t.color = { 0.02, 1.00, 0.00 }
    t.shieldColor = { 1.00, 0.00, 0.00 }
    t.bgColor = { 0.05, 0.05, 0.05, 1 }
    t.colorClass = false
    return t
end

local function FreeUILook()
    local g = ns.Global()
    g.font, g.fontSize, g.outline = FONT, SIZE, "OUTLINE"
    g.texture, g.bgTexture = "fuf-flat", "fuf-flat"
    g.bgColor = { 0.06, 0.06, 0.06, 0.8 }              -- transparent dark backdrop
    g.border, g.borderColor, g.borderSize = true, { 0, 0, 0, 1 }, 1
    g.scale = 1
    g.manaColor = { 0.00, 1.00, 0.97 }

    -- class / reaction colour at 70 %, dark missing part
    local health = { colorClass = true, colorReaction = true, colorTapped = true, color = { 0.05, 0.05, 0.05 },
                     bgMode = "dark", bgColor = { 0.05, 0.05, 0.05, 0.75 }, fillAlpha = 0.7, reverse = false, vertical = false }
    local function power(h)
        return { enable = h and true or false, position = "BOTTOM", height = h or 4, gap = 1, colorPower = true, colorClass = false,
                 bgMode = "dark", bgColor = { 0.05, 0.05, 0.05, 1 }, detach = "NONE" }
    end
    local noIcons = { raidIcon = OFF, leader = OFF, role = OFF, combat = OFF, resting = OFF, readyCheck = OFF }
    local function base(t)
        t.enable = true; t.scale = 1; t.barAlpha = 1
        t.health = health
        t.portrait = OFF
        for k, v in pairs(noIcons) do if t[k] == nil then t[k] = v end end
        t.threat = t.threat or OFF
        t.range = t.range or OFF
        return t
    end

    ns.SetLook("player", base({
        width = 280, height = 54, pos = { "BOTTOM", -321, 480 },
        power = power(4),
        texts = {
            name   = T("[name]", "CENTER", "FRAME", 0, 10),
            health = T("[fuf:hpshort] - [fuf:perhpn<%]", "CENTER", "FRAME", 0, -10),
            power  = T("[fuf:perppn<%]", "CENTER", "POWER", 0, 0),
            level  = OFF,
        },
        -- free on the screen: icon (26) + bar = 297 wide, centred 421 above the bottom
        castbar = C({ width = 297, height = 26, icon = true, showName = false, showTime = true, spark = false,
                      onScreen = true, screen = { "BOTTOM", 14.5, 421 } }),
        buffs   = A(30, 3, 1, 1, "TOP", "LEFT", "UP", -2, -43),
        debuffs = A(54, 4, 1, 1, "TOP", "LEFT", "UP", 0, 164),
        classPower = OFF,
        leader = I(12, "TOPLEFT", 6, 1),
    }))
    ns.SetLook("target", base({
        width = 280, height = 54, pos = { "BOTTOM", 320, 480 },
        power = power(4),
        texts = {
            name   = T("[name][ ||r» >fuf:targetnamec]", "CENTER", "FRAME", 0, 10),
            health = T("[fuf:perhpn<%] - [fuf:hpshort]", "CENTER", "FRAME", 0, -10),
            power  = T("[fuf:perppnc<%]", "LEFT", "FRAME", 3, -16),
            level  = OFF,
        },
        castbar = C({ width = 281, height = 24, icon = true, showName = true, showTime = true, spark = true,
                      onScreen = true, screen = { "BOTTOM", 333.5, 455 } }),
        -- 10 per row, size from the frame width: (280 - 9) / 10; buffs sit on top of the two debuff rows
        debuffs = A(27.1, 10, 2, 1, "TOP", "LEFT", "UP", 0, 0),
        buffs   = A(27.1, 10, 1, 1, "TOP", "LEFT", "UP", 0, 55.2),
        raidIcon = I(40, "RIGHT", 22, 1),
        classif = { size = 20, point = "LEFT", x = -14, y = 0 },
        leader = I(12, "TOPRIGHT", -6, 1),
    }))
    ns.SetLook("targettarget", base({
        width = 140, height = 28, pos = { "BOTTOM", 391, 429 },
        power = power(4),
        texts = { name = T("[name]", "CENTER", "FRAME", 0, 0), health = OFF, power = OFF, level = OFF },
        castbar = OFF,
        -- 7 per row, (140 - 6) / 7; buffs centred on the right side, debuffs below their right end
        buffs   = A(19.14, 7, 1, 1, "RIGHT", "RIGHT", "DOWN", 0, -4.43),
        debuffs = A(19.14, 7, 1, 1, "RIGHT", "RIGHT", "DOWN", 140, -34.57),
    }))
    ns.SetLook("focus", base({
        width = 200, height = 40, pos = { "BOTTOM", 611, 460 },
        power = power(nil),
        texts = { name = T("[name]", "CENTER", "FRAME", 0, 0), health = OFF, power = OFF, level = OFF },
        -- 0.17.0: castbar under the frame like the target's (it was over the health bar, its spell name on top of the
        -- unit's name), against the right edge: the left side is where the debuffs of the target's target end
        castbar = C({ width = 160, height = 24, icon = true, showName = true, showTime = true, spark = true,
                      onScreen = false, x = 40, y = -3 }),
        debuffs = A(32.5, 6, 2, 1, "TOP", "LEFT", "UP", 0, 0),
        buffs   = A(32.5, 6, 3, 1, "TOP", "LEFT", "UP", 0, 66),
        raidIcon = I(40, "RIGHT", 22, 1),
        classif = { size = 20, point = "LEFT", x = -14, y = 0 },
    }))
    ns.SetLook("focustarget", { enable = false })
    ns.SetLook("pet", base({
        width = 140, height = 28, pos = { "BOTTOM", -344, 418 },
        power = power(nil),
        texts = { name = T("[fuf:pethappy]", "CENTER", "FRAME", 0, 0), health = OFF, power = OFF, level = OFF },
        castbar = OFF,
        buffs = OFF, debuffs = OFF,
        happiness = { enable = false },
    }))
    ns.SetLook("party", base({
        width = 220, height = 63, pos = { "BOTTOM", -713, 480 },
        power = power(7),
        texts = {
            name   = T("[fuf:name10][ ||r- >fuf:healermana<%]", "CENTER", "HEALTH", 0, 0),
            health = OFF,
            power  = T("||cFF007ACC[perpp<%]||r", "RIGHT", "POWER", -2, 0),
            level  = OFF,
        },
        castbar = OFF,
        buffs   = A(24, 3, 1, -1, "BOTTOM", "RIGHT", "UP", 0, 23),      -- inside the frame, bottom left
        debuffs = A(31, 4, 2, 1, "RIGHT", "RIGHT", "DOWN", 1, 0),
        role = { enable = true, size = 14, point = "LEFT", x = 9, y = 0, noDamager = true },
        raidIcon = I(14, "RIGHT", -10, 0),
        leader = I(12, "TOPLEFT", 6, 1),
        readyCheck = I(18, "RIGHT", -11, 0),
        range = { enable = true, alpha = 0.5 },
        group = { growth = "DOWN", spacing = 1, showPlayer = false, showSolo = false },
    }))
    ns.SetLook("raid", base({
        -- groups of 5 side by side, groups below each other; top of group 1 at 437 (same as ElvUI raid 6-20)
        width = 108, height = 50, pos = { "BOTTOMLEFT", 576, 30 },
        power = power(nil),
        texts = { name = T("[fuf:name5]", "CENTER", "FRAME", 0, 0), health = OFF, power = OFF, level = OFF },
        castbar = OFF,
        buffs   = A(20, 3, 1, -1, "BOTTOM", "RIGHT", "UP", 0, 19),      -- inside, bottom left
        debuffs = A(20, 3, 1, -1, "BOTTOM", "LEFT", "UP", 0, 19),       -- inside, bottom right
        role = { enable = true, size = 14, point = "LEFT", x = 9, y = 0, noDamager = true },
        raidIcon = I(12, "TOPRIGHT", -6, -6),
        leader = I(12, "TOPLEFT", 6, 1),
        readyCheck = I(14, "TOP", 0, -8),
        range = { enable = true, alpha = 0.5 },
        group = { growth = "RIGHT", spacing = 1, groupGrowth = "DOWN", groupSpacing = 1, unitsPerGroup = 5, numGroups = 8,
                  groupBy = "GROUP", groupFilter = "1,2,3,4,5,6,7,8", showPlayer = true, raidOnly = true },
    }))
    ns.Unit("raid").tiers = ns.TierDefaults()   -- 0.18.0: one size for every raid, as this layout is made
    ns.SetLook("boss", base({
        width = 220, height = 53, pos = { "BOTTOMRIGHT", -1369, 468 },
        power = power(nil),
        texts = {
            name   = T("[name]", "CENTER", "FRAME", 0, 10),
            health = T("[fuf:perhpn<%] - [fuf:hpshort]", "CENTER", "FRAME", 0, -10),
            power  = T("[fuf:perppnc<%]", "LEFT", "FRAME", 3, -16),
            level  = OFF,
        },
        castbar = C({ width = 221, height = 24, icon = true, showName = true, showTime = true, spark = true,
                      onScreen = false, x = 0, y = -3 }),
        buffs   = A(26, 4, 2, 1, "RIGHT", "RIGHT", "DOWN", 1, 0),
        debuffs = A(26, 4, 2, 1, "LEFT", "LEFT", "DOWN", -1, 0),
        raidIcon = I(40, "RIGHT", 22, 1),
        classif = { size = 20, point = "RIGHT", x = -14, y = 0 },
        group = { growth = "DOWN", spacing = 26 },
    }))
    for _, u in ipairs({ "player", "target", "targettarget", "focus", "party", "raid", "boss" }) do
        local c = ns.Unit(u)
        ns.ApplyAuraPreset(c.buffs, "all")
        ns.ApplyAuraPreset(c.debuffs, "all")
    end
    -- 0.17.0: aura zones (Auras.lua) take over from the blocks above; the blocks stay ready for "Aura display: Blocks"
    for _, u in ipairs(ns.UNITS) do
        local c = ns.Unit(u)
        c.zones = { enable = u ~= "focustarget", list = ns.DefaultZones(u) }
    end
    -- weapon enchants: from the other end of the row of cooldowns (3 places of 28 from the left edge)
    local e = ns.Unit("player").buffs.enchants
    e.enable, e.place, e.growth, e.size, e.spacing = true, "FRAME", "RIGHT", 28, 2
    e.anchor, e.x, e.y = "TOP", -96, 3
    -- class buffs: the check row under the player, and what I can give to who lacks it
    ns.Unit("player").classBuffs.mode = "CHECK"
    ns.Unit("party").missing.scope, ns.Unit("raid").missing.scope = "MINE", "MINE"
end

table.insert(ns.LAYOUT_PRESETS, { key = "freeui", label = "Free UI (every frame, with places)", apply = FreeUILook })

-- Free UI layout: profile "Free UI", the look above, then the places of this screen's layout
-- (keys UF:player, UF:target, UF:targettarget, UF:focus, UF:pet, UF:party, UF:raid, UF:boss, UF:castbar,
-- UF:targetcast, UF:classbar). opts.W / opts.H = the screen in pixels.
local LFL = LibStub("LibFreeLayout-1.0", true)
if LFL and LFL.RegisterApplier then
    LFL:RegisterApplier(ADDON, function(layout, o)
        if InCombatLockdown() then error("in combat") end
        local W, H = o.W, o.H
        -- 0.16.0: Free UI gives a class its own profile when its aura pack changes the places (o.profile)
        ns.SetProfile(o.profile or "Free UI", ns.CurrentProfile())
        -- the aura pack was installed after the layout: only the combo points change
        if o.only == "pack" then
            local cp = ns.Unit("player").classPower
            if o.comboInPack and cp then cp.enable = false; ns.UpdateAll() end
            return
        end
        -- 0.17.0: the font the player already uses stays (new players have Arial Narrow; a font missing on this
        -- computer is drawn with Arial Narrow by LibFreeMedia)
        local default = FONT
        local font = ns.Global().font
        if type(font) == "string" and font ~= "" then FONT = font end
        local ok, err = pcall(ns.ApplyLayoutPreset, "freeui")
        FONT = default
        if not ok then error(err, 0) end
        for unit, key in pairs({ player = "UF:player", target = "UF:target", targettarget = "UF:targettarget", focus = "UF:focus",
                                 pet = "UF:pet", party = "UF:party", boss = "UF:boss" }) do
            local e, c = layout[key], ns.Unit(unit)
            if e and c then c.pos = { e.point, e.x, e.y } end
        end
        -- raid: cell width from the zone, the frame's top at the zone's top (the header holds every group, top down);
        -- 0.16.0: above the chat (narrow screens) its bottom at the zone's bottom, so 40 players do not cover the chat
        local e, c = layout["UF:raid"], ns.Unit("raid")
        if e and c and W and H then
            local g = c.group or {}
            local per, sp = g.unitsPerGroup or 5, g.spacing or 1
            local groups, gsp = g.numGroups or 8, g.groupSpacing or 1
            c.width = math.floor((e.w - (per - 1) * sp) / per)
            local top = e.rect[2] + e.h / 2 + H / 2
            local holderH = groups * c.height + (groups - 1) * gsp
            local y = o.row == "narrow" and (e.rect[2] - e.h / 2 + H / 2) or (top - holderH)
            c.pos = { "BOTTOMLEFT", math.floor(e.rect[1] - e.w / 2 + W / 2 + 0.5), math.floor(y + 0.5) }
        end
        -- cast bars on the screen: the bar right of its icon, the whole at the zone's place
        for unit, key in pairs({ player = "UF:castbar", target = "UF:targetcast" }) do
            local z, u = layout[key], ns.Unit(unit)
            if z and u and u.castbar then
                local cb = u.castbar
                cb.onScreen, cb.width = true, z.w
                local iconW = cb.icon and (cb.height + 1) or 0
                cb.screen = { "BOTTOM", math.floor(z.rect[1] + iconW / 2 + 0.5), z.y }
            end
        end
        -- class resource (combo points, holy power...) above the cast bar
        local z, pl = layout["UF:classbar"], ns.Unit("player")
        if z and pl then
            pl.classPower = pl.classPower or {}
            local cp = pl.classPower
            cp.enable, cp.onScreen = not o.comboInPack, true   -- off when the aura pack shows them already
            cp.screen = { "BOTTOM", 0, z.y }
            cp.width, cp.height = z.w, z.h
        end
        ns.UpdateAll()
    end)
end
