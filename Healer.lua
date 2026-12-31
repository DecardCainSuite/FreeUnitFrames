-- FreeUnitFrames - healer tools (0.12, WORK IN PROGRESS: off by default, General › Healer).
-- On the party and raid frames: click casting (a spell per mouse button and modifier), the dispel spell of your class
-- on one click, a coloured frame around a member who has something you can dispel, and "mouseover" macros you put on
-- your bars (they cast on the frame under the cursor, else on your target). Untested in a real group: Thibault has
-- no healer yet. Secure attributes are only set out of combat (changes made in combat wait for its end).

local ADDON, ns = ...
ns.Print = ns.Print or function(m) print("|cffff8a3dFreeUnitFrames|r: " .. m) end

ns.HEALER_DEFAULTS = {
    enabled = false,
    left = "target", right = "menu", middle = "DISPEL",
    shiftLeft = "", ctrlLeft = "", altLeft = "", shiftRight = "", ctrlRight = "", altRight = "",
    highlight = true,
    hover1 = "", hover2 = "", hover3 = "",
}

-- the dispel spells of each class, best first (pure data)
ns.DISPEL_SPELLS = {
    PRIEST = { 988, 527, 552, 528 },           -- Dispel Magic (ranks), Abolish Disease, Cure Disease
    PALADIN = { 4987, 1152 },                  -- Cleanse, Purify
    DRUID = { 2782, 2893, 8946 },              -- Remove Curse, Abolish Poison, Cure Poison
    SHAMAN = { 526, 2870 },                    -- Cure Poison, Cure Disease
    MAGE = { 475 },                            -- Remove Lesser Curse
}

local function H()
    local g = ns.Global and ns.Global()
    if not g then return ns.HEALER_DEFAULTS end
    g.healer = g.healer or {}
    for k, v in pairs(ns.HEALER_DEFAULTS) do if g.healer[k] == nil then g.healer[k] = v end end
    return g.healer
end
ns.HealerSettings = H

local function Known(id)
    if C_SpellBook and C_SpellBook.IsSpellKnown then local ok, k = pcall(C_SpellBook.IsSpellKnown, id); if ok and k then return true end end
    if IsSpellKnown then local ok, k = pcall(IsSpellKnown, id); if ok and k then return true end end
    if IsPlayerSpell then local ok, k = pcall(IsPlayerSpell, id); if ok and k then return true end end
    return false
end
local function SpellName(id)
    if C_Spell and C_Spell.GetSpellName then local ok, n = pcall(C_Spell.GetSpellName, id); if ok and n then return n end end
    if GetSpellInfo then local n = GetSpellInfo(id); if n then return n end end
end
function ns.DispelSpell()
    local _, class = UnitClass("player")
    for _, id in ipairs(ns.DISPEL_SPELLS[class] or {}) do
        if Known(id) then return SpellName(id) end
    end
end

-- the attributes of one binding (pure): value "" = nothing, "target", "menu", "DISPEL" or a spell name
-- returns { [attr] = value } for prefix ("shift-") and button number
function ns.BindingAttributes(prefix, btn, value, dispel)
    local t = {}
    value = tostring(value or "")
    if value == "" then t[prefix .. "type" .. btn] = nil; return t end
    if value == "target" then t[prefix .. "type" .. btn] = "target"
    elseif value == "menu" then t[prefix .. "type" .. btn] = "togglemenu"
    elseif value == "DISPEL" then
        if dispel then t[prefix .. "type" .. btn] = "spell"; t[prefix .. "spell" .. btn] = dispel end
    else t[prefix .. "type" .. btn] = "spell"; t[prefix .. "spell" .. btn] = value end
    return t
end

local BINDS = {
    { "left", "", 1 }, { "right", "", 2 }, { "middle", "", 3 },
    { "shiftLeft", "shift-", 1 }, { "ctrlLeft", "ctrl-", 1 }, { "altLeft", "alt-", 1 },
    { "shiftRight", "shift-", 2 }, { "ctrlRight", "ctrl-", 2 }, { "altRight", "alt-", 2 },
}

local pending = false
local function IsGroupFrame(f)
    local p = f and f.GetParent and f:GetParent()
    return p and (p.fufKey == "party" or p.fufKey == "raid")
end

function ns.ApplyHealerFrame(f, spell, resolved)   -- spell: the dispel spell, resolved once per pass by ApplyHealerAll
    if not IsGroupFrame(f) or not f.SetAttribute then return end
    if InCombatLockdown() then pending = true; return end
    local h = H()
    -- what we set last time goes first
    for k in pairs(f.fufHealAttrs or {}) do f:SetAttribute(k, nil) end
    f.fufHealAttrs = {}
    if not h.enabled then
        f:SetAttribute("type1", "target"); f:SetAttribute("type2", "togglemenu")
        return
    end
    local dispel = spell
    if not resolved then dispel = ns.DispelSpell() end
    for _, b in ipairs(BINDS) do
        for k, v in pairs(ns.BindingAttributes(b[2], b[3], h[b[1]], dispel)) do
            f:SetAttribute(k, v); f.fufHealAttrs[k] = true
        end
    end
    if f.RegisterForClicks then f:RegisterForClicks("AnyUp") end
    f:SetAttribute("useOnKeyDown", false)   -- 06/12: up-only clicks (see Layout.lua Style)
end

-- every party / raid frame (the headers' children)
local function GroupFrames()
    local out = {}
    for _, key in ipairs({ "party", "raid", "raid20", "raid40" }) do   -- one header per raid display (Spawn.lua)
        local hdr = _G["FreeUnitFrames_" .. key]
        if hdr then
            local i = 1
            while true do
                local c = hdr:GetAttribute("child" .. i) or _G[hdr:GetName() .. "UnitButton" .. i]
                if not c then break end
                out[#out + 1] = c
                i = i + 1
            end
        end
    end
    return out
end
ns.GroupFrames = GroupFrames

function ns.ApplyHealerAll()
    if ns.SyncDispelWatch then ns.SyncDispelWatch() end
    local spell = ns.DispelSpell()   -- one lookup for the whole pass
    for _, f in ipairs(GroupFrames()) do ns.Safe("healer bindings", ns.ApplyHealerFrame, f, spell, true) end
    if ns.UpdateDispelGlows then ns.UpdateDispelGlows() end
end

-- ------------------------------------------------------------ dispellable highlight
local function Glow(f)
    if f.fufDispelGlow then return f.fufDispelGlow end
    local g = CreateFrame("Frame", nil, f)
    g:SetPoint("TOPLEFT", -2, 2); g:SetPoint("BOTTOMRIGHT", 2, -2)
    g:SetFrameLevel(f:GetFrameLevel() + 8)
    g.edges = {}
    for i, pts in ipairs({ { "TOPLEFT", "TOPRIGHT", nil, 2 }, { "BOTTOMLEFT", "BOTTOMRIGHT", nil, 2 }, { "TOPLEFT", "BOTTOMLEFT", 2 }, { "TOPRIGHT", "BOTTOMRIGHT", 2 } }) do
        local t = g:CreateTexture(nil, "OVERLAY"); t:SetColorTexture(0.75, 0.35, 1, 1)
        t:SetPoint(pts[1]); t:SetPoint(pts[2])
        if pts[3] then t:SetWidth(pts[3]) else t:SetHeight(pts[4]) end
        g.edges[i] = t
    end
    g:Hide()
    f.fufDispelGlow = g
    return g
end
local COLOR = { Magic = { 0.2, 0.6, 1 }, Curse = { 0.6, 0, 1 }, Disease = { 0.6, 0.4, 0 }, Poison = { 0, 0.6, 0 } }
-- returns a colour (dispellable), nil (readable: nothing dispellable) or "unknown" (the read failed):
-- an unknown read keeps the glow as it was, it does not clear it (audit: unknown aura reads)
local UNKNOWN = "unknown"
local function Dispellable(unit)
    if not (C_UnitAuras and C_UnitAuras.GetAuraDataByIndex) or not unit then return nil end
    local ok, a = pcall(C_UnitAuras.GetAuraDataByIndex, unit, 1, "HARMFUL|RAID_PLAYER_DISPELLABLE")
    if not ok then return UNKNOWN end
    if a == nil then return nil end
    local okt, t = pcall(function() return a.dispelName end)   -- 0.12.1: payload may be secret
    if not okt then return UNKNOWN end
    if issecretvalue and issecretvalue(t) then t = nil end   -- secret type: default colour, still dispellable
    return COLOR[t] or { 0.75, 0.35, 1 }
end
function ns.UpdateDispelGlows(onlyUnit)
    local h = H()
    for _, f in ipairs(GroupFrames()) do
        local unit = ns.UnitOf(f)
        if not onlyUnit or unit == onlyUnit then
            local col = h.enabled and h.highlight and f:IsVisible() and Dispellable(unit)
            if col == UNKNOWN then   -- could not read: keep the last state
                -- nothing to do
            elseif col then
                local g = Glow(f)
                for _, e in ipairs(g.edges) do e:SetColorTexture(col[1], col[2], col[3], 1) end
                g:Show()
            elseif f.fufDispelGlow then f.fufDispelGlow:Hide() end
        end
    end
end

-- ------------------------------------------------------------ mouseover macros
function ns.MakeHoverMacros()
    if InCombatLockdown() then ns.Print("macros can be made after this fight.") return end
    local h, made = H(), 0
    for i = 1, 3 do
        local spell = tostring(h["hover" .. i] or ""):match("^%s*(.-)%s*$")
        if spell ~= "" then
            local name = "FUF Heal " .. i
            local body = "#showtooltip " .. spell .. "\n/stopspelltarget\n/cast [@mouseover,help,nodead][help,nodead][@player] " .. spell
            -- only a character macro (index above the account limit) is edited: a namesake in the account tab is left alone
            local idx = GetMacroIndexByName and GetMacroIndexByName(name) or 0
            local accountMax = MAX_ACCOUNT_MACROS or 120
            local ok
            if idx and idx > accountMax then ok = pcall(EditMacro, idx, name, "INV_MISC_QUESTIONMARK", body)
            else ok = pcall(CreateMacro, name, "INV_MISC_QUESTIONMARK", body, true) end
            if ok then made = made + 1 end
        end
    end
    ns.Print(made > 0 and (made .. " macro(s) \"FUF Heal n\" in your character macros: put them on your bars (/macro).") or "write a spell in Mouseover spell 1 to 3 first.")
end

local passQueued = false   -- one pass for a burst of roster / spell / zone events
local ev = CreateFrame("Frame")
for _, e in ipairs({ "PLAYER_REGEN_ENABLED", "GROUP_ROSTER_UPDATE", "PLAYER_ENTERING_WORLD", "SPELLS_CHANGED" }) do pcall(ev.RegisterEvent, ev, e) end
-- UNIT_AURA (every aura of every member) is only watched while the dispel highlight is on
local watchingAuras = false
function ns.SyncDispelWatch()
    local want = (H().enabled and H().highlight) and true or false
    if want == watchingAuras then return end
    watchingAuras = want
    if want then pcall(ev.RegisterEvent, ev, "UNIT_AURA") else ev:UnregisterEvent("UNIT_AURA") end
end
ev:SetScript("OnEvent", function(_, e, unit)
    if e == "UNIT_AURA" then
        if H().enabled and H().highlight and unit and (unit:find("^party") or unit:find("^raid") or unit == "player") then
            ns.Safe("dispel glow", ns.UpdateDispelGlows, unit)
        end
        return
    end
    if e == "PLAYER_REGEN_ENABLED" and not pending then return end
    pending = false
    if passQueued then return end
    passQueued = true
    C_Timer.After(0.3, function() passQueued = false; ns.Safe("healer", ns.ApplyHealerAll) end)
end)
if ns.ApplyFrame then
    hooksecurefunc(ns, "ApplyFrame", function(f) if IsGroupFrame(f) then ns.Safe("healer bindings", ns.ApplyHealerFrame, f) end end)
end
