-- A stand-in for the parts of the game's API unit frames read: units, group headers, and the Aura Containers.
-- The containers follow the game's published interface code (Blizzard_AuraContainer): groups sorted by layoutIndex,
-- filter strings with "!" tokens, candidate filters, the rule on spell lists, and buttons that are locked while auras
-- are secret, except in initializeFrame.
PRINTED, ERR = {}, {}
gmatch, gsub, next = string.gmatch, string.gsub, next
PartyFrame = nil
print = function(...) local t = {} for i = 1, select("#", ...) do t[i] = tostring(select(i, ...)) end PRINTED[#PRINTED + 1] = table.concat(t, " ") end
geterrorhandler = function() return function(e) ERR[#ERR + 1] = tostring(e) .. (debug and debug.traceback("", 2) or "") end end
seterrorhandler = function() end
do   -- the game passes the arguments on
    local old = xpcall
    xpcall = function(f, h, ...) local a, n = { ... }, select("#", ...); return old(function() return f(unpack(a, 1, n)) end, h) end
end
debugstack = function() return "" end
date, time = os.date, os.time
STANDARD_TEXT_FONT = "Fonts\\FRIZQT__.TTF"
WOW_PROJECT_ID, WOW_PROJECT_CAMELOT, WOW_PROJECT_MAINLINE, WOW_PROJECT_CLASSIC = 99, 99, 1, 2
GetLocale = function() return "enUS" end
GetBuildInfo = function() return "1.60.1", "1", "", 16001 end
InCombatLockdown = function() return COMBAT or false end
UnitAffectingCombat = InCombatLockdown
IsShiftKeyDown = function() return false end
IsControlKeyDown, IsAltKeyDown = IsShiftKeyDown, IsShiftKeyDown
GetRealmName = function() return REALM or "Test" end
GetNormalizedRealmName = GetRealmName
IsLoggedIn = function() return true end
function Mixin(o, ...) for i = 1, select("#", ...) do for k, v in pairs((select(i, ...))) do o[k] = v end end return o end
function CreateFromMixins(...) return Mixin({}, ...) end
RAID_CLASS_COLORS, CUSTOM_CLASS_COLORS = {}, nil
for k, v in pairs({ WARRIOR = "c69b6d", PALADIN = "f48cba", HUNTER = "aad372", ROGUE = "fff468", PRIEST = "ffffff", SHAMAN = "0070dd", MAGE = "3fc7eb", WARLOCK = "8788ee", DRUID = "ff7c0a" }) do
    RAID_CLASS_COLORS[k] = { r = tonumber(v:sub(1, 2), 16) / 255, g = tonumber(v:sub(3, 4), 16) / 255, b = tonumber(v:sub(5, 6), 16) / 255, colorStr = "ff" .. v }
end
CreateColor = function(r, g, b, a)
    return { r = r, g = g, b = b, a = a or 1, GetRGB = function(s) return s.r, s.g, s.b end, GenerateHexColorMarkup = function(s) return ("|cff%02x%02x%02x"):format(s.r * 255, s.g * 255, s.b * 255) end, GetRGBA = function(s) return s.r, s.g, s.b, s.a end,
             SetRGBA = function(s, r2, g2, b2, a2) s.r, s.g, s.b, s.a = r2, g2, b2, a2 end, SetRGB = function(s, r2, g2, b2) s.r, s.g, s.b = r2, g2, b2 end,
             GenerateHexColor = function() return "ffffffff" end, WrapTextInColorCode = function(_, t) return t end }
end
CreateFont = function() return CreateFrame("Frame") end
FACTION_BAR_COLORS = {}
for i = 1, 8 do FACTION_BAR_COLORS[i] = { r = i < 4 and 0.8 or (i == 4 and 0.9 or 0), g = i < 4 and 0.2 or 0.6, b = 0 } end
PowerBarColor = setmetatable({ MANA = { r = 0, g = 0, b = 1 }, ENERGY = { r = 1, g = 1, b = 0 }, RAGE = { r = 1, g = 0, b = 0 } }, { __index = function() return { r = 1, g = 1, b = 1 } end })
DebuffTypeColor = {}
strjoin = function(sep, ...) return table.concat({ ... }, sep) end
mod, bit = math.fmod, { band = function() return 0 end, bor = function() return 0 end }
function CopyTable(t) local r = {} for k, v in pairs(t) do r[k] = type(v) == "table" and CopyTable(v) or v end return r end
ColorMixin = CreateColor(1, 1, 1)
issecrettable = function() return false end
SPELL_DISPEL_TYPES = {}
Enum = setmetatable({ SpellBookSpellBank = { Player = 0, Pet = 1 }, CustomAuraButtonDispelTypeTextureStyle = { PreserveAsset = 1 } },
    { __index = function(t, k) local v = setmetatable({}, { __index = function(e, n) rawset(e, n, 0) return 0 end }); rawset(t, k, v); return v end })
AuraUtil = { IsPriorityDebuff = function() return false end }
CurveConstants = setmetatable({}, { __index = function() return 1 end })
AnchorUtil = { FlowDirection = { Left = "L", Right = "R", Up = "U", Down = "D" } }
AuraContainerSortMethod = { Default = 0, BigDefensive = 1, Expiration = 4, ExpirationOnly = 5 }
AuraContainerSortDirection = { Normal = 0, Reverse = 1 }
SECRET = {}
issecretvalue = function(v) return v == SECRET end
canaccessvalue = function(v) return v ~= SECRET end
GameTooltip_SetDefaultAnchor = function() end
DRIVER = {}
RegisterStateDriver = function(f, k, v) DRIVER[f:GetName() or f] = v end
UnregisterStateDriver = function(f) DRIVER[f:GetName() or f] = nil end
RegisterAttributeDriver, UnregisterAttributeDriver = function() end, function() end
function RegisterUnitWatch(f) f._watch = true; f:SetShown(UnitExists(f:GetAttribute("unit"))) end
function UnregisterUnitWatch(f) f._watch = nil end
SecureHandlerSetFrameRef = function() end
AbbreviateNumbers = function(v) v = tonumber(v) or 0; return v >= 1000 and ("%.1fK"):format(v / 1000) or tostring(v) end
securecallfunction = function(f, ...) return f(...) end
C_AddOns = { GetAddOnMetadata = function(_, k) return k == "X-oUF" and "FreeUF" or "test" end, IsAddOnLoaded = function() return false end, GetAddOnInfo = function() end }
GetAddOnMetadata, IsAddOnLoaded = C_AddOns.GetAddOnMetadata, C_AddOns.IsAddOnLoaded

-- ------------------------------------------------------------ units: U[token] = { name, class, hp, hpmax, ally, player, dead, auras }
U = {}
KNOWN = {}
local function u(t) return U[t or ""] end
UnitExists = function(t) return u(t) and true or false end
UnitName = function(t) return u(t) and u(t).name end
UnitFullName, GetUnitName, UnitNameUnmodified = UnitName, UnitName, UnitName
UnitClass = function(t) local x = u(t); if x and x.class then return x.class, x.class, 1 end end
UnitClassBase = function(t) return u(t) and u(t).class end
UnitGUID = function(t) return u(t) and "GUID-" .. u(t).name end
UnitIsUnit = function(a, b) return u(a) ~= nil and u(a) == u(b) end
UnitIsPlayer = function(t) return u(t) and u(t).player ~= false or false end
UnitPlayerControlled = UnitIsPlayer
UnitIsConnected = function(t) return u(t) and true or false end
UnitIsVisible, UnitInRange, UnitPlayerOrPetInParty = UnitIsConnected, function() return true, true end, function(t) return u(t) and u(t).ally or false end
UnitIsDeadOrGhost = function(t) return u(t) and u(t).dead or false end
UnitIsDead, UnitIsGhost = UnitIsDeadOrGhost, function() return false end
UnitCanAssist = function(_, t) return u(t) and u(t).ally or false end
UnitCanAttack = function(_, t) return u(t) and not u(t).ally or false end
UnitIsFriend, UnitIsEnemy = UnitCanAssist, UnitCanAttack
UnitReaction = function(t) return u(t) and (u(t).ally and 5 or 2) end
UnitHealth = function(t) return u(t) and (u(t).hp or 3200) or 0 end
UnitHealthMax = function(t) return u(t) and (u(t).hpmax or 4000) or 0 end
UnitHealthPercent = function(t) return UnitHealth(t) / math.max(1, UnitHealthMax(t)) * 100 end
UnitHealthMissing = function(t) return UnitHealthMax(t) - UnitHealth(t) end
UnitPower, UnitPowerMax = function() return 70 end, function() return 100 end
UnitPowerPercent = function() return 70 end
UnitPowerType = function(t) local c = u(t) and u(t).class; if c == "ROGUE" then return 3, "ENERGY" elseif c == "WARRIOR" then return 1, "RAGE" end return 0, "MANA" end
UnitLevel, UnitEffectiveLevel = function() return 60 end, function() return 60 end
UnitClassification = function(t) return u(t) and u(t).kind or "normal" end
UnitIsTapDenied, UnitInParty, UnitInRaid = function() return false end, function() return false end, function() return false end
UnitGroupRolesAssigned = function() return "NONE" end
UnitThreatSituation = function(who, mob) local x = u(mob); return x and x.threat and who == "player" and x.threat[1] or nil end
UnitDetailedThreatSituation = function(who, mob) local x = u(mob); if x and x.threat and who == "player" then return x.threat[1] == 3, x.threat[1], x.threat[2], x.threat[2], 100 end end
UnitIsGroupLeader, UnitIsGroupAssistant, UnitIsPVP, UnitIsPVPFreeForAll, UnitIsMercenary = function() return false end, function() return false end, function() return false end, function() return false end, function() return false end
UnitFactionGroup = function() return "Horde", "Horde" end
UnitCastingInfo, UnitChannelInfo = function() end, function() end
UnitHasVehicleUI, UnitInVehicle, UnitUsingVehicle, UnitPhaseReason = function() return false end, function() return false end, function() return false end, function() end
UnitGetIncomingHeals, UnitGetTotalAbsorbs, UnitGetTotalHealAbsorbs = function() return 0 end, function() return 0 end, function() return 0 end
Enum.UnitDamageAbsorbClampMode = { MissingHealth = 0, MissingHealthWithoutIncomingHeals = 1, MaximumHealth = 2 }
Enum.UnitHealAbsorbClampMode = { MissingHealth = 0 }
Enum.UnitIncomingHealClampMode = { MissingHealth = 0, MaximumHealth = 1 }
-- the game's calculator: U[unit].inc = { mine, others }, U[unit].absorb
CreateUnitHealPredictionCalculator = function()
    local v = { over = 1 }
    function v:Reset() end
    function v:SetDamageAbsorbClampMode(m) assert(m); self.mode = m end
    function v:SetHealAbsorbClampMode(m) assert(m) end
    function v:SetIncomingHealClampMode(m) assert(m) end
    function v:SetIncomingHealOverflowPercent(p) self.over = p end
    function v:GetIncomingHeals()
        local miss = UnitHealthMax(self.u) * self.over - UnitHealth(self.u)
        local i = u(self.u).inc or { 0, 0 }
        local all = math.min(i[1] + i[2], miss); local mine = math.min(i[1], all)
        return all, mine, all - mine, i[1] + i[2] > miss
    end
    function v:GetDamageAbsorbs()
        local room, a = UnitHealthMax(self.u) - UnitHealth(self.u), u(self.u).absorb or 0
        if self.mode == 0 then room = room - (self:GetIncomingHeals()) end
        return math.min(a, room), a > room
    end
    function v:GetHealAbsorbs() return 0, false end
    return v
end
UnitGetDetailedHealPrediction = function(t, _, v) v.u = t end
UnitIsAFK, UnitIsDND, UnitRace, UnitSex = function() return false end, function() return false end, function() return "Orc", "Orc" end, function() return 2 end
UnitCreatureType, UnitGetAvailableRoles = function() return "Humanoid" end, function() end
UnitTokenFromGUID = function() end
UnitXP, UnitXPMax = function() return 1 end, function() return 2 end
GetRaidTargetIndex, GetReadyCheckStatus, GetPartyAssignment = function() end, function() end, function() end
GetComboPoints = function() return 0 end
IsResting, IsInInstance = function() return false end, function() return false, "none" end
GetNumGroupMembers = function() return GROUPSIZE or 0 end
IsInRaid, IsInGroup = function() return RAID or false end, function() return (GROUPSIZE or 0) > 0 end
GetWeaponEnchantInfo = function() if ENCHANTS then return true, 1500000, 90, 1, true, 1700000, 105, 2 end return false end
GetInventoryItemTexture = function(_, s) return s == 16 and "Interface\\Icons\\Ability_Rogue_DualWeild" or "Interface\\Icons\\Ability_Poisons" end
GetCreatureDifficultyColor = function() return { r = 1, g = 1, b = 0 } end
GetQuestDifficultyColor = GetCreatureDifficultyColor
GetCVar, SetCVar = function() return "1" end, function() end
C_SpellBook = { IsSpellKnown = function(id, bank) return KNOWN[id] == (bank or 0) end }
C_SpellBook.IsSpellKnownOrInSpellBook = C_SpellBook.IsSpellKnown
C_Spell = { GetSpellName = function(id) return "spell" .. id end, GetSpellInfo = function(id) return { name = "spell" .. id, spellID = id } end }
C_Secrets = { ShouldAurasBeSecret = function() return SECRETS or false end, ShouldUnitIdentityBeSecret = function() return false end, CanCompareUnitTokens = function() return true end }
C_UnitAuras = { GetAuraDataBySpellName = function(unit, name)
    if SECRETS then return SECRET end
    for _, a in ipairs(u(unit) and u(unit).auras or {}) do if "spell" .. a.id == name and not a.harm then return a end end
end, IsAuraFilteredOutByInstanceID = function() return true end, GetAuraSlots = function() end }
C_ClassColor = { GetClassColor = function(c) local x = RAID_CLASS_COLORS[c]; return x and CreateColor(x.r, x.g, x.b) end }
C_StringUtil = { RoundToNearestString = function(v) return tostring(v) end, WrapString = function(s, a, b) return (a or "") .. tostring(s) .. (b or "") end, TruncateWhenZero = function(v) return v end }
-- an object whose every method answers itself
local function Any() return setmetatable({}, { __index = function(t) return function() return t end end }) end
C_ColorUtil = { GenerateTextColorCode = function(c) return ("ff%02x%02x%02x"):format(c.r * 255, c.g * 255, c.b * 255) end }
C_CurveUtil = { CreateCurve = Any, CreateColorCurve = Any }
C_DurationUtil = { CreateDuration = Any }
setmetatable(_G, { __index = function(_, k)
    if type(k) == "string" and k:match("^C_") then
        local v = setmetatable({}, { __index = function() return function() end end }); rawset(_G, k, v); return v
    end
    if type(k) == "string" and (k:match("^Unit%u") or k == "HasLFGRestrictions" or k == "IsUnitModelReadyForUI" or k == "SetPortraitTexture") then rawset(_G, k, function() end); return _G[k] end
end })

-- ------------------------------------------------------------ frames
NO_FRAME = {}
local create = CreateFrame
local METHODS
do
    local mt = getmetatable(UIParent)
    local old = mt.__index
    METHODS = setmetatable({}, { __index = function(_, k) return old(nil, k) end })
    mt.__index = METHODS
end
local function method(name, fn) METHODS[name] = fn end
method("RegisterUnitEvent", function(self, e, a, b) self._events = self._events or {}; self._events[e] = { a, b }; return true end)
method("IsEventRegistered", function(self, e)
    local r = self._events and self._events[e]
    if type(r) == "table" then return true, r[1], r[2] end
    return r or false
end)
method("RegisterForClicks", function() end)
method("SetFrameRef", function() end)
method("Execute", function() end)
method("WrapScript", function() end)
method("SetHideCountdownNumbers", function(self, v) self._noNumbers = v end)
method("GetCountdownFontString", function(self) return self._cdText end)
method("SetCooldown", function(self, _, d) if self._cdText then self._cdText:SetText(self._noNumbers and "" or DUR(d)) end end)
method("SetReverseFill", function() end)
method("SetOrientation", function(self, o) self._orient = o end)
method("GetOrientation", function(self) return self._orient or "HORIZONTAL" end)
method("SetClipsChildren", function() end)
method("GetReverseFill", function() return false end)
method("SetShadowColor", function() end)
method("GetVertexOffset", function() return 0, 0 end)
method("SetMask", function() end)
method("SetAtlas", function(self) self:SetTexture("atlas") end)
method("SetPortraitTexture", function() end)
method("GetFrameRef", function() end)
local anim
anim = setmetatable({}, { __index = function(_, k) if k == "CreateAnimation" then return function() return anim end end if k == "Alpha" then return nil end return function() end end })
method("CreateAnimationGroup", function() return anim end)
method("SetUnit", function() end)
method("SetAlphaFromBoolean", function(self, v, a, b) self:SetAlpha(v and (a or 1) or (b or 0)) end)
method("HookScript", function(self, n, fn) local old = self._scripts[n]; self._scripts[n] = old and function(...) old(...); fn(...) end or fn end)
function DUR(d) d = tonumber(d) or 0; if d <= 0 then return "" elseif d >= 60 then return math.floor(d / 60 + 0.5) .. "m" end return tostring(math.floor(d)) end

function CreateFrame(kind, name, parent, template)
    if kind == "AuraContainer" then return NewContainer(name, parent) end
    local f = create(kind, name, parent, template)
    if name then name = name:gsub("%$parent", parent and parent._name or "") end
    if kind == "Cooldown" then f._cdText = f:CreateFontString(nil, "OVERLAY"); f._cdText:SetFont("x", 12, "OUTLINE"); f._cdText:SetPoint("CENTER") end
    if template and template:find("SecureGroup") then HEADERS = HEADERS or {}; HEADERS[#HEADERS + 1] = f end
    return f
end

-- ------------------------------------------------------------ aura containers
local TOKEN = {
    HELPFUL = function(a) return not a.harm end, HARMFUL = function(a) return a.harm end, PLAYER = function(a) return a.mine end,
    CROWD_CONTROL = function(a) return a.cc end, BIG_DEFENSIVE = function(a) return a.big end, EXTERNAL_DEFENSIVE = function(a) return a.ext end,
    -- what the character can remove: a dispel type on an ally's debuff, magic on an enemy's buff
    RAID_PLAYER_DISPELLABLE = function(a, x) if a.harm then return x.ally and a.dispel and DISPELS and DISPELS[a.dispel] end return not x.ally and a.dispel == "Magic" and DISPELS and DISPELS.Purge end,
    RAID = function(a) return a.raid end, CANCELABLE = function(a) return not a.harm end,
}
local function MatchFilter(a, x, filter)
    for tok in filter:gmatch("[^|]+") do
        local neg, t = tok:match("^(!?)(.+)$")
        local fn = assert(TOKEN[t], "bad filter token " .. tok)
        if (fn(a, x) and true or false) == (neg == "!") then return false end
    end
    return true
end
local CAND = { includeSpellIDs = 1, excludeSpellIDs = 1, maxDuration = 1, isBossAura = 1 }
local function MatchCandidates(a, x, c)
    if not c then return true end
    for k in pairs(c) do assert(CAND[k], "bad candidate filter " .. tostring(k)) end
    local identity = (not a.harm and x.ally) or (a.harm and not x.ally)
    if identity then
        if c.excludeSpellIDs and c.excludeSpellIDs[a.id] then return false end
        if c.includeSpellIDs and not c.includeSpellIDs[a.id] then return false end
    elseif c.includeSpellIDs then return false end
    if c.isBossAura ~= nil and (a.boss or false) ~= c.isBossAura then return false end
    if c.maxDuration and (a.dur == 0 or a.dur > c.maxDuration) then return false end
    return true
end
-- a game button refuses the addon while auras are secret, except while it is being made
local function NewButton(ct, init)
    local b = create("Button", nil, ct)
    b:Hide()
    b.SetIcon = function(_, t) b._icon = t end
    b.SetDurationCooldown = function(_, c) b._cd = c end
    b.SetApplicationCount = function(_, c) b._count = c end
    b.SetCancelAuraButtons = function(_, v) b._cancel = v end
    b.SetMouseMotionEnabled = function() end
    b.ClearDispelTypeTextures = function() b._dispelTex = nil end
    b.AddDispelTypeTexture = function(_, t) b._dispelTex = t end
    if init then init(b) end
    local real = { SetSize = b.SetSize }
    b.SetSize = function(...) if SECRETS then error("attempted to index a forbidden object") end return real.SetSize(...) end
    b._real = real
    return b
end
local DISPEL = { Magic = { 0.2, 0.6, 1 }, Curse = { 0.6, 0, 1 }, Disease = { 0.6, 0.4, 0 }, Poison = { 0, 0.6, 0 } }
local function Fill(b, a)
    b._aura = a
    if b._icon then b._icon:SetTexture("Interface\\Icons\\" .. a.icon) end
    if b._cd then b._cd:SetCooldown(0, a.dur) end
    if b._count then b._count:SetText(a.stacks or "") end
    if b._dispelTex then local c = DISPEL[a.dispel or ""] or { 0.8, 0, 0 }; b._dispelTex:SetVertexColor(c[1], c[2], c[3], 1) end
    b:Show()
end
CONTAINERS = {}
function NewContainer(name, parent)
    local ct = create("Frame", name, parent)
    CONTAINERS[#CONTAINERS + 1] = ct
    ct._groups, ct._order, ct._slots, ct._on = {}, {}, {}, true
    local M = {}
    function M.SetEnabled(_, v) ct._on = v end
    function M.SetUnit(_, t) assert(type(t) == "string"); ct._unit = t end
    function M.GetUnit() return ct._unit end
    function M.SetFlowLayoutAnchorPoint(_, p) ct._anchor = p end
    function M.SetFlowLayoutGrowthDirection(_, h, v) assert(h and v); ct._growH, ct._growV = h, v end
    function M.SetFlowLayoutPadding() end
    function M.SetFlowLayoutMaximumLineSize(_, s) ct._line = s end
    function M.AddAuraGroup(_, key, filter, o)
        assert(ct:IsVisible() or true); assert(not ct._groups[key], "group exists " .. key); MatchFilter({}, {}, filter)
        assert(type(o.maxFrameCount) == "number" and o.maxFrameCount >= 0 and o.maxFrameCount == math.floor(o.maxFrameCount), "maxFrameCount")
        assert(o.sortMethod and o.sortDirection, "sort")
        local g = { key = key, filter = filter, cand = o.candidateFilters, max = o.maxFrameCount, sort = o.sortMethod, layout = o.layout, init = o.initializeFrame, buttons = {}, n = #ct._order + 1 }
        for i = 1, 10 do g.buttons[i] = NewButton(ct, o.initializeFrame) end
        ct._groups[key] = g; ct._order[g.n] = g
    end
    local function group(key) return assert(ct._groups[key], "no group " .. tostring(key)) end
    function M.SetAuraGroupFilterString(_, k, f) MatchFilter({}, {}, f); group(k).filter = f end
    function M.SetAuraGroupCandidateFilters(_, k, c) group(k).cand = c end
    function M.SetAuraGroupMaxFrameCount(_, k, n) assert(type(n) == "number" and n >= 0 and n == math.floor(n)); group(k).max = n end
    function M.SetAuraGroupSortMethod(_, k, m) group(k).sort = m end
    function M.SetAuraGroupLayout(_, k, l) group(k).layout = l end
    function M.AddAuraSlot(_, key, filter, o)
        assert(not ct._slots[key]); MatchFilter({}, {}, filter)
        ct._slots[key] = { filter = filter, cand = o.candidateFilters, button = NewButton(ct, o.initializeFrame) }
        return ct._slots[key].button
    end
    function M.SetAuraSlotCandidateFilters(_, k, c) assert(ct._slots[k]).cand = c end
    function M.SetAuraSlotFilterString(_, k, f) assert(ct._slots[k]).filter = f end
    function M.UpdateAllAuras() ct:Draw() end
    function M.Draw()
        local x = U[ct._unit or ""]
        local shown = {}
        local groups = {}
        for i, g in ipairs(ct._order) do groups[i] = g; for _, b in ipairs(g.buttons) do b:Hide(); b._aura = nil end end
        for _, s in pairs(ct._slots) do s.button:Hide(); s.button._aura = nil end
        ct.shown = shown
        if not x or not ct._on or not ct._shown then return end
        table.sort(groups, function(a, b) local i, j = a.layout.layoutIndex or a.n, b.layout.layoutIndex or b.n; if i ~= j then return i < j end return a.n < b.n end)
        local px, py, line, lead = 0, 0, 0, false
        local sx, sy = ct._growH == "L" and -1 or 1, ct._growV == "U" and 1 or -1
        for _, g in ipairs(groups) do
            local list = {}
            for i, a in ipairs(x.auras or {}) do
                if MatchFilter(a, x, g.filter) and MatchCandidates(a, x, g.cand) then list[#list + 1] = { a, i } end
            end
            table.sort(list, function(p, q)
                if g.sort == 5 then if p[1].dur ~= q[1].dur then return p[1].dur < q[1].dur end
                elseif (p[1].mine or false) ~= (q[1].mine or false) then return p[1].mine or false end
                return p[2] < q[2]
            end)
            for i = 1, math.min(g.max, #list) do
                local l = g.layout
                local gap = lead and l.elementSpacing or 0
                if px + gap + l.elementWidth > ct._line + 0.01 then px, py, gap = 0, py + l.elementHeight + l.lineSpacing, 0 end
                g.buttons[i] = g.buttons[i] or NewButton(ct, g.init)
                local b = g.buttons[i]
                b._real.SetSize(b, l.elementWidth, l.elementHeight)
                b:ClearAllPoints()
                b:SetPoint(ct._anchor, ct, ct._anchor, sx * (px + gap), sy * py)
                Fill(b, list[i][1])
                px = px + gap + l.elementWidth; lead = true
                shown[#shown + 1] = { list[i][1], b, g.key }
            end
        end
        for k, s in pairs(ct._slots) do
            for _, a in ipairs(x.auras or {}) do
                if not s.button._aura and MatchFilter(a, x, s.filter) and MatchCandidates(a, x, s.cand) then Fill(s.button, a); shown[#shown + 1] = { a, s.button, k } end
            end
        end
    end
    for k, v in pairs(M) do ct[k] = v end
    return ct
end
function DrawAuras() for _, ct in ipairs(CONTAINERS) do ct:Draw() end end

-- ------------------------------------------------------------ login, and the members of the group headers
function Login()
    Fire("ADDON_LOADED", "FreeUnitFrames"); Fire("PLAYER_LOGIN"); Fire("PLAYER_ENTERING_WORLD"); Advance(1); Settle()
end
-- what the game's group header does: one button per unit, placed from the header's attributes
function Members(key, units)
    local h = _G["FreeUnitFrames_" .. key]
    h:GetParent():Show(); h:Show()
    local kids = { h:GetChildren() }
    for i, unit in ipairs(units) do
        local f = kids[i]
        if not f then
            f = CreateFrame("Button", h:GetName() .. "UnitButton" .. i, h)
            f:SetAttribute("unit", unit); f:SetAttribute("oUF-guessUnit", key == "party" and "party" or "raid")
            h.styleFunction(h, f:GetName())
            kids[i] = f
        end
        f:SetAttribute("unit", unit)   -- as in game: no "unit" field on the frame
        local cfg = NS.Unit(key)
        f:SetSize(cfg.width, cfg.height); f:ClearAllPoints()
        local p = h:GetAttribute("point"); local per = h:GetAttribute("unitsPerColumn") or 5
        local col, row = math.floor((i - 1) / per), (i - 1) % per
        if p == "LEFT" then f:SetPoint("TOPLEFT", h, "TOPLEFT", row * (cfg.width + h:GetAttribute("xOffset")), -col * (cfg.height + (h:GetAttribute("columnSpacing") or 0)))
        elseif p == "BOTTOM" then f:SetPoint("BOTTOMLEFT", h, "BOTTOMLEFT", col * (cfg.width + (h:GetAttribute("columnSpacing") or 0)), row * (cfg.height + h:GetAttribute("yOffset")))
        else f:SetPoint("TOPLEFT", h, "TOPLEFT", col * (cfg.width + (h:GetAttribute("columnSpacing") or 0)), -row * (cfg.height - h:GetAttribute("yOffset"))) end
        f:Show()
    end
    local cfg = NS.Unit(key)
    h:SetSize(cfg.width * (key == "raid" and 5 or 1), cfg.height * 5)
    return kids
end
for _, n in ipairs({ "PartyFrame", "CompactPartyFrame", "PlayerFrame", "TargetFrame", "FocusFrame", "PetFrame", "BossTargetFrameContainer", "CompactRaidFrameManager", "CompactRaidFrameContainer", "GameTooltip" }) do
    if not _G[n] then CreateFrame("Frame", n, UIParent) end
end
PartyFrame.PartyMemberFramePool = { EnumerateActive = function() return function() end end }
BossTargetFrameContainer.BossTargetFrames = {}
MAX_BOSS_FRAMES, MEMBERS_PER_RAID_GROUP = 5, 5
function SecureButton_GetUnit(f) return f:GetAttribute("unit") end
SecureButton_GetModifiedUnit = SecureButton_GetUnit
