-- FreeUnitFrames - layout: builds every widget once, then applies the settings.
-- Values coming from the game can be "secret" on WoW Forever: this file never
-- compares or computes with unit data, oUF and Blizzard functions do that.

local ADDON, ns = ...
local oUF = ns.oUF
local WHITE = ns.WHITE

local DEBUFF_COLORS = {
    Magic   = { 0.20, 0.60, 1.00 },
    Curse   = { 0.60, 0.00, 1.00 },
    Disease = { 0.60, 0.40, 0.00 },
    Poison  = { 0.00, 0.60, 0.00 },
    None    = { 0.80, 0.00, 0.00 },
}

-- ------------------------------------------------------------ aura text look
-- kind = "duration" or "count": font, outline, colour and size come from the aura settings
-- (font / outline INHERIT = the General ones; size 0 = automatic from the icon size).
local function AuraTextStyle(fs, c, kind, iconSize, fixed)
    if not fs then return end
    local size = fixed or tonumber(c[kind .. "Size"]) or 0
    if size <= 0 then size = math.max(8, math.floor(iconSize * (kind == "duration" and 0.5 or 0.45))) end
    ns.SetFont(fs, size, c[kind .. "Outline"], c[kind .. "Font"])
    local col = c[kind .. "Color"]
    if type(col) == "table" then fs:SetTextColor(col[1] or 1, col[2] or 1, col[3] or 1) end
end

-- 0.17.0: the duration and the stack count of one icon never cover each other ("30m" under "135" on a poison, 30/12).
-- The count can be secret, so nothing depends on its value: with both texts on, the count keeps the bottom right corner
-- and a centred duration moves up by what is missing, 2 or 3 units on most icons. A duration at the bottom sends the
-- count to the top right corner. Digits are about 0.7 of the font size high, the outline adds 1.
-- Returns the size of the duration, how far up it goes, the corner of the count and its y (pure).
function ns.AuraTextPlan(c, size, narrow)
    local n, d = tonumber(c.countSize) or 0, tonumber(c.durationSize) or 0
    if n <= 0 then n = math.max(8, math.floor(size * 0.45)) end
    -- narrow: "30m" must fit in the width (weapon enchants always last minutes)
    if d <= 0 then d = math.max(8, math.floor(size * (narrow and 0.45 or 0.5))) end
    local place = c.durationPoint or "CENTER"
    if not (c.showCount and c.showDuration) then return d, place == "TOP" and 2 or (place == "BOTTOM" and -2 or 0), "BOTTOMRIGHT", 1 end
    if place == "BOTTOM" then return d, -2, "TOPRIGHT", 0 end
    if place == "TOP" then return d, 2, "BOTTOMRIGHT", -1 end
    local up = math.ceil(0.85 * n + 1 + 0.36 * d + 1 - size / 2)       -- top of the count, 1 free, half the duration
    local room = math.floor(size / 2 - 0.36 * d)                       -- not out of the icon
    return d, math.max(0, math.min(up, room)), "BOTTOMRIGHT", -1
end
local function AuraTexts(count, time, button, c, size, narrow)
    local d, dy, corner, cy = ns.AuraTextPlan(c, size, narrow)
    if count then
        AuraTextStyle(count, c, "count", size)
        count:ClearAllPoints(); count:SetPoint(corner, button, corner, narrow and 0 or 1, cy)
    end
    if time then
        AuraTextStyle(time, c, "duration", size, d)
        local dp = c.durationPoint or "CENTER"
        time:ClearAllPoints(); time:SetPoint(dp, button, dp, 0, dy)
    end
end

-- ------------------------------------------------------------ helpers
local function Edges(f, layer, size)
    f.fufEdges = f.fufEdges or {}
    size = size or 1
    local spec = { { "TOPLEFT", "TOPRIGHT", "h", 0, size }, { "BOTTOMLEFT", "BOTTOMRIGHT", "h", 0, -size },
                   { "TOPLEFT", "BOTTOMLEFT", "v", -size, 0 }, { "TOPRIGHT", "BOTTOMRIGHT", "v", size, 0 } }
    for i, p in ipairs(spec) do
        local e = f.fufEdges[i] or f:CreateTexture(nil, layer or "BORDER", nil, 7)
        e:SetTexture(WHITE)
        e:ClearAllPoints()
        -- edges sit just outside the frame
        if p[3] == "h" then
            e:SetPoint(p[1], f, p[1], -size, p[5]); e:SetPoint(p[2], f, p[2], size, p[5]); e:SetHeight(size)
        else
            e:SetPoint(p[1], f, p[1], p[4], 0); e:SetPoint(p[2], f, p[2], p[4], 0); e:SetWidth(size)
        end
        f.fufEdges[i] = e
    end
end
local function EdgeColor(f, r, g, b, a)
    if not f.fufEdges then return end
    for _, e in ipairs(f.fufEdges) do e:SetVertexColor(r, g, b, a or 1) end
end
local function EdgesShown(f, shown)
    if not f.fufEdges then return end
    for _, e in ipairs(f.fufEdges) do e:SetShown(shown) end
end
ns.Edges, ns.EdgeColor, ns.EdgesShown = Edges, EdgeColor, EdgesShown

-- Resolve a border setting { mode, useColor, color, size } against the General settings.
-- defaultShown: what INHERIT means for this element (normally the General "Border" switch).
local function ResolveBorder(b, defaultShown)
    local g = ns.Global()
    b = b or {}
    local shown
    if b.mode == "SHOW" then shown = true elseif b.mode == "HIDE" then shown = false else shown = defaultShown end
    local c = (b.useColor and b.color) or g.borderColor
    local size = (b.size and b.size > 0) and b.size or (g.borderSize or 1)
    return shown, c, size
end
ns.ResolveBorder = ResolveBorder

local function ApplyBorder(f, b, defaultShown, layer)
    local shown, c, size = ResolveBorder(b, defaultShown)
    Edges(f, layer or "BORDER", size)
    EdgeColor(f, c[1], c[2], c[3], c[4] or 1)
    EdgesShown(f, shown)
    return shown and size or 0
end
ns.ApplyBorder = ApplyBorder

local function Bar(parent, name)
    local b = CreateFrame("StatusBar", name, parent)
    b:SetStatusBarTexture(WHITE)
    b.bg = b:CreateTexture(nil, "BACKGROUND")
    b.bg:SetAllPoints()
    b.bg:SetTexture(WHITE)
    return b
end

-- frames that exist once (a bar can float anywhere on the screen); group frames are repeated
local SINGLE = { player = true, target = true, targettarget = true, focus = true, focustarget = true, pet = true }
function ns.CanFloat(key) return SINGLE[key] or false end
-- place a bar freely on the screen; pos = { point, x, y } in screen units (the frame scale is undone)
local function PlaceOnScreen(region, pos, key)
    local s = ns.UnitScale and ns.UnitScale(key) or 1
    region:ClearAllPoints()
    region:SetPoint(pos[1] or "CENTER", UIParent, pos[1] or "CENTER", (pos[2] or 0) / s, (pos[3] or 0) / s)
end

-- sample content (auras, cast, icons) is drawn in test mode, unlock mode and in the options preview
local function Samples(frame)
    return (ns.IsTestMode and ns.IsTestMode()) or (ns.IsUnlocked and ns.IsUnlocked()) or (frame and frame.fufIsPreview) or false
end
ns.Samples = Samples
-- the options preview always keeps its bars on itself (never on the screen, never on another frame)
local function Floats(frame) return SINGLE[frame.fufKey] and not frame.fufIsPreview end

local function SetElement(frame, name, on)
    if on then
        if not frame:IsElementEnabled(name) then frame:EnableElement(name) end
    else
        if frame:IsElementEnabled(name) then frame:DisableElement(name) end
    end
end

-- 0.18.0: the unit a frame shows. Our oUF keeps it in __unit; "frame.unit" does not exist there, so what read it alone
-- never ran in game (elite / rare marker, class colour of the target's castbar, smooth power).
local function UnitOf(frame)
    return frame.__unit or (frame.GetAttribute and frame:GetAttribute("unit")) or nil
end
ns.UnitOf = UnitOf

local function Indicator(frame, layer)
    local t = frame.fufOverlay:CreateTexture(nil, layer or "OVERLAY", nil, 7)
    t:SetSize(16, 16)
    return t
end

-- ------------------------------------------------------------ auras
-- Filters use the game's own aura flags (computed by oUF with C_UnitAuras, never secret).
-- Durations can be secret for some units: when unknown, the duration rules let the aura through.
local TYPE_FLAGS = {
    dispellable = "auraIsRaidPlayerDispellable",
    raid        = "auraIsRaid",
    cc          = "auraIsCrowdControl",
    defensive   = "auraIsBigDefensive",
    external    = "auraIsExternalDefensive",
    cancelable  = "auraIsCancelable",
}
local function AuraFilter(_, element, _, button, aura, ...)
    local f = element.fufFilter
    if not f then return true end
    -- who cast it
    if f.who ~= "all" then
        local mine = button.isPlayer or (aura and aura.auraIsPlayer) or false
        if f.who == "mine" and not mine then return false end
        if f.who == "others" and mine then return false end
    end
    -- type flags: keep the aura if it has at least one ticked flag
    if f.types and next(f.types) then
        local any, known = false, false
        for k, on in pairs(f.types) do
            if on then
                local v = aura and aura[TYPE_FLAGS[k]]
                if v ~= nil then known = true end
                if v then any = true; break end
            end
        end
        if known and not any then return false end
    end
    -- duration (5th value after aura in the CustomFilter arguments = duration)
    if f.durationMode ~= "any" or (f.maxDuration or 0) > 0 then
        local duration = select(5, ...)
        if oUF:NotSecretValue(duration) and duration ~= nil then
            if f.durationMode == "timed" and duration <= 0 then return false end
            if f.durationMode == "permanent" and duration > 0 then return false end
            if (f.maxDuration or 0) > 0 and duration > f.maxDuration then return false end
        end
    end
    return true
end

local function AuraPostCreate(element, button)
    button.fufBg = button:CreateTexture(nil, "BACKGROUND")
    button.fufBg:SetAllPoints()
    button.fufBg:SetTexture(WHITE)
    button.fufBg:SetVertexColor(0, 0, 0, 1)
    button.Icon:ClearAllPoints()
    button.Icon:SetPoint("TOPLEFT", 1, -1)
    button.Icon:SetPoint("BOTTOMRIGHT", -1, 1)
    button.Icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    button.Cooldown:ClearAllPoints()
    button.Cooldown:SetPoint("TOPLEFT", 1, -1)
    button.Cooldown:SetPoint("BOTTOMRIGHT", -1, 1)
    if button.Cooldown.SetDrawEdge then button.Cooldown:SetDrawEdge(false) end
    button.Cooldown:SetReverse(true)
    if button.Overlay then button.Overlay:SetTexture(nil); button.Overlay.Show = button.Overlay.Hide; button.Overlay:Hide() end
    button.Count:ClearAllPoints()
    button.Count:SetPoint("BOTTOMRIGHT", 1, 1)
    if element.fufCfg then AuraTextStyle(button.Count, element.fufCfg, "count", element.size or 20) else ns.SetFont(button.Count, element.fufCountSize) end
    if button.Text then button.Text:Hide() end
    if ns.MasqueAdd then ns.MasqueAdd(button) end
end

local function AuraPostUpdate(element, _, button, _, _, _, _, debuffType)
    button.Cooldown:SetHideCountdownNumbers(not element.fufDuration)
    button.Count:SetShown(element.fufCount)
    if element.fufTypeBorder and button.isDebuff then
        local key = oUF:NotSecretValue(debuffType) and debuffType or "None"
        local c = DEBUFF_COLORS[key] or DEBUFF_COLORS.None
        button.fufBg:SetVertexColor(c[1], c[2], c[3], 1)
    else
        button.fufBg:SetVertexColor(0, 0, 0, 1)
    end
end

local function BuildAurasOUF(frame, key)
    local name = frame:GetName() and (frame:GetName() .. key) or nil
    local el = CreateFrame("Frame", name, frame)
    el:SetSize(1, 1)
    el.CustomFilter = AuraFilter
    el.PostCreateButton = AuraPostCreate
    el.PostUpdateButton = AuraPostUpdate
    el.tooltipAnchor = "ANCHOR_BOTTOMRIGHT"
    frame[key] = el
end

local function ApplyAurasOUF(frame, key, c, buffsEl)
    local el = frame[key]
    if not c.enable then SetElement(frame, key, false); el:Hide(); return end
    local size, sp = c.size, c.spacing
    el.size = size
    el.spacing = sp
    el.num = c.perRow * c.rows
    el.maxCols = c.perRow
    el["growth-x"] = c.growthX
    el["growth-y"] = c.growthY
    el.initialAnchor = (c.growthY == "UP" and "BOTTOM" or "TOP") .. (c.growthX == "RIGHT" and "LEFT" or "RIGHT")
    el.fufFilter = { who = c.who or "all", types = c.types or {}, durationMode = c.durationMode or "any", maxDuration = c.maxDuration or 0 }
    el.fufDuration = c.showDuration
    el.fufCount = c.showCount
    el.fufTypeBorder = c.typeBorder
    el.fufCountSize = math.max(8, math.floor(size * 0.45))
    el.fufCfg = c
    el:SetSize(c.perRow * (size + sp) - sp, c.rows * (size + sp) - sp)
    el:ClearAllPoints()
    local h = (c.growthX == "RIGHT") and "LEFT" or "RIGHT"
    local v = (c.growthY == "UP") and "BOTTOM" or "TOP"
    local anchor = frame
    if key == "Debuffs" and c.anchorTo == "BUFFS" and buffsEl and buffsEl:IsShown() then anchor = buffsEl end
    if c.side == "TOP" then
        el:SetPoint("BOTTOM" .. h, anchor, "TOP" .. h, c.x, c.y)
    elseif c.side == "BOTTOM" then
        el:SetPoint("TOP" .. h, anchor, "BOTTOM" .. h, c.x, c.y)
    elseif c.side == "LEFT" then
        el:SetPoint(v .. "RIGHT", anchor, v .. "LEFT", c.x, c.y)
    else
        el:SetPoint(v .. "LEFT", anchor, v .. "RIGHT", c.x, c.y)
    end
    -- existing buttons: refresh fonts / sizes
    for i = 1, #el do
        local b = el[i]
        if b and b.Count then AuraTextStyle(b.Count, c, "count", size) end
    end
    el:Show()
    SetElement(frame, key, true)
end

-- ------------------------------------------------------------ auras on WoW Forever (Aura Containers)
-- Since patch 12.1 (WoW Forever 1.60), aura data is secret: addons can no longer read
-- auras themselves (oUF's aura element is switched off on these clients). Blizzard gives
-- "Aura Containers" instead: the game fills the buttons, the addon only chooses filters,
-- layout and looks. This is what ElvUI does too.
local USE_CONTAINERS = false
do
    local ok, test = pcall(CreateFrame, "AuraContainer", nil, UIParent, "CustomAuraContainerTemplate, DisableUntrustedLayoutScriptsTemplate")
    if ok and test then USE_CONTAINERS = true; test:Hide() end
end
ns.USE_AURA_CONTAINERS = USE_CONTAINERS

local FLOW = AnchorUtil and AnchorUtil.FlowDirection
local SORT_METHOD = _G.AuraContainerSortMethod
local SORT_DIR = _G.AuraContainerSortDirection
local DISPEL_STYLE = Enum and Enum.CustomAuraButtonDispelTypeTextureStyle
local TYPE_TOKENS = {
    dispellable = "RAID_PLAYER_DISPELLABLE", raid = "RAID", cc = "CROWD_CONTROL",
    defensive = "BIG_DEFENSIVE", external = "EXTERNAL_DEFENSIVE", cancelable = "CANCELABLE",
}

local PURGE_EDGE = { 0.71, 0.55, 1.00 }

local function StyleButton(container, button)
    local c = container.fufCfg
    if not button.fufIcon then
        local border = button:CreateTexture(nil, "BACKGROUND", nil, -2)
        border:SetTexture(WHITE); border:SetAllPoints(); border:SetVertexColor(0, 0, 0, 1)
        button.fufBorder = border
        local dispel = button:CreateTexture(nil, "BACKGROUND", nil, -1)
        dispel:SetTexture(WHITE); dispel:SetAllPoints()
        button.fufDispel = dispel
        local icon = button:CreateTexture(nil, "ARTWORK")
        icon:SetPoint("TOPLEFT", 1, -1); icon:SetPoint("BOTTOMRIGHT", -1, 1)
        icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        button.fufIcon = icon
        local cd = CreateFrame("Cooldown", nil, button, "CooldownFrameTemplate")
        cd:SetAllPoints(icon)
        if cd.SetDrawEdge then cd:SetDrawEdge(false) end
        cd:SetReverse(true)
        button.fufCooldown = cd
        local tf = CreateFrame("Frame", nil, button)
        tf:SetAllPoints(); tf:SetFrameLevel(cd:GetFrameLevel() + 1)
        local count = tf:CreateFontString(nil, "OVERLAY")
        ns.SetFont(count)
        count:SetPoint("BOTTOMRIGHT", 1, 1)
        button.fufCount = count
        if button.SetIcon then button:SetIcon(icon) end
        if button.SetDurationCooldown then button:SetDurationCooldown(cd) end
        if button.SetApplicationCount then button:SetApplicationCount(count) end
        if ns.MasqueAdd then ns.MasqueAdd(button) end
    end
    if not c then return end
    button:SetSize(c.size, c.size)
    if button.SetMouseMotionEnabled then pcall(button.SetMouseMotionEnabled, button, true) end   -- refused under restriction: not fatal (audit)
    -- right-click to cancel only on your own player frame (never on the target, even when it is you)
    if button.SetCancelAuraButtons then
        if container.fufKeyUnit == "player" and container.fufHelpful then
            pcall(button.SetCancelAuraButtons, button, "RightButtonUp")   -- refused under restriction: not fatal (audit)
            ns.EnsureCancelCVar()
        else
            pcall(button.SetCancelAuraButtons, button, nil)
        end
    end
    button.fufCount:SetShown(c.showCount and true or false)
    button.fufCooldown:SetHideCountdownNumbers(not c.showDuration)
    -- duration numbers: size and place (Blizzard draws them; their format can't be changed)
    local cdText = button.fufCooldown.GetCountdownFontString and button.fufCooldown:GetCountdownFontString()
    AuraTexts(button.fufCount, cdText, button, c, c.size)
    -- border coloured by debuff type: Blizzard colours this texture itself
    if button.ClearDispelTypeTextures then button:ClearDispelTypeTextures() end
    local purge = container.fufPurge[button]       -- a buff you can remove from an enemy: a violet edge
    button.fufDispel:SetVertexColor(purge and PURGE_EDGE[1] or 0, purge and PURGE_EDGE[2] or 0, purge and PURGE_EDGE[3] or 0, 1)
    local inset = purge and 2 or 1
    button.fufIcon:ClearAllPoints()
    button.fufIcon:SetPoint("TOPLEFT", inset, -inset); button.fufIcon:SetPoint("BOTTOMRIGHT", -inset, inset)
    if c.typeBorder and container.fufHarmful and button.AddDispelTypeTexture then
        button:AddDispelTypeTexture(button.fufDispel, {
            style = DISPEL_STYLE and DISPEL_STYLE.PreserveAsset or nil,
            showWhenHarmful = true, showWhenHelpful = false, showWithoutDispelType = true,
        })
    end
end

local function BuildAurasContainer(frame, key)
    local name = frame:GetName() and (frame:GetName() .. key) or nil
    local ct = CreateFrame("AuraContainer", name, frame, "CustomAuraContainerTemplate, DisableUntrustedLayoutScriptsTemplate")
    ct:Hide()
    ct:SetSize(1, 1)
    ct.fufKnown, ct.fufActive, ct.fufButtons, ct.fufPurge = {}, {}, {}, {}
    ct.fufHarmful = (key == "Debuffs")
    ct.fufHelpful = (key == "Buffs")
    frame[key] = ct
    return ct
end

-- ------------------------------------------------------------ aura preview (test / unlock mode)
-- Aura containers only show real auras, so the layout is drawn with sample icons.
local SAMPLE_BUFFS = { "Spell_Holy_WordFortitude", "Spell_Nature_Regeneration", "Spell_Holy_MagicalSentry", "Spell_Holy_PowerWordShield",
    "Ability_Warrior_BattleShout", "Spell_Nature_LightningShield", "Spell_Holy_GreaterBlessingofKings", "Spell_Frost_FrostArmor02" }
local SAMPLE_DEBUFFS = { "Spell_Shadow_ShadowWordPain", "Spell_Nature_Slow", "Spell_Shadow_CurseOfTounges", "Spell_Fire_Immolation",
    "Ability_Warrior_Sunder", "Spell_Frost_FrostNova", "Spell_Nature_FaerieFire", "Spell_Shadow_AbominationExplosion" }
local SAMPLE_TYPE = { { 0.20, 0.60, 1.00 }, { 0.60, 0.00, 1.00 }, { 0.60, 0.40, 0.00 }, { 0.00, 0.60, 0.00 }, { 0.80, 0.00, 0.00 } }
local SAMPLE_TIME = { "12", "4m", "", "38", "2m", "", "9", "55" }
-- samples of a zone: one icon per place, in the order of its kinds
local SAMPLE_KIND = {
    def = "Ability_Warrior_ShieldWall", mine = "Spell_Holy_Renew", short = "Spell_Holy_PowerWordShield", purge = "Spell_Holy_WordFortitude",
    boss = "Spell_Shadow_AbominationExplosion", dispel = "Spell_Frost_FrostBolt02", cc = "Spell_Nature_Polymorph",
    hmine = "Ability_Rogue_Rupture", other = "Ability_Warrior_Sunder",
}
local SAMPLE_EDGE = { purge = PURGE_EDGE, dispel = SAMPLE_TYPE[1] }
local function ZoneSamples(frame, c, max)
    local out, helpful = {}, c.kind == "HELPFUL"
    for _, k in ipairs(ns.ZONE_KINDS[c.kind]) do
        local n = c.quota and tonumber(c.quota[k.key]) or 0
        if not ns.ZoneKindOn(frame.fufKey, c.kind, k.key) or (k.key == "purge" and not ns.CanPurge()) then n = 0 end
        for _ = 1, n do
            if #out < max then
                out[#out + 1] = { SAMPLE_KIND[(k.key == "mine" and not helpful) and "hmine" or k.key],
                                  SAMPLE_EDGE[k.key] or (helpful and { 0, 0, 0 } or SAMPLE_TYPE[5]) }
            end
        end
    end
    return out
end
-- max: a zone (its samples follow its limits); nil: a simple block
local function AuraPreview(frame, key, ct, c, show, max)
    local pv = frame["fufPreview" .. key]
    if not show then
        if pv then pv:Hide() end
        ct:SetAlpha(1)
        return
    end
    if not pv then
        pv = CreateFrame("Frame", nil, frame)
        pv.icons = {}
        pv.fufPreviewOf = key
        frame["fufPreview" .. key] = pv
    end
    pv:SetFrameLevel(frame:GetFrameLevel() + 6)
    -- same place as the container, but never anchored to it (anchoring to an aura container is forbidden)
    pv:ClearAllPoints()
    local a = ct.fufAnchor
    if a then
        local rel = a[2]
        if rel and rel ~= frame and rel.fufPreviewOf then rel = frame["fufPreview" .. rel.fufPreviewOf] or frame end
        pv:SetPoint(a[1], rel or frame, a[3], a[4], a[5])
    else
        pv:SetPoint("BOTTOMLEFT", frame, "TOPLEFT", 0, 6)
    end
    local zone = max and ZoneSamples(frame, c, max)
    local rows = zone and math.max(1, math.ceil(#zone / c.perRow)) or c.rows
    pv:SetSize(c.perRow * (c.size + c.spacing) - c.spacing, rows * (c.size + c.spacing) - c.spacing)
    ct:SetAlpha(0)     -- hide the real auras of the test unit while the samples are shown
    local size, sp = c.size, c.spacing
    local n = zone and #zone or math.min(c.perRow * c.rows, 8)
    local h = (c.growthX == "RIGHT") and "LEFT" or "RIGHT"
    local v = (c.growthY == "UP") and "BOTTOM" or "TOP"
    local dx = (c.growthX == "RIGHT") and 1 or -1
    local dy = (c.growthY == "UP") and 1 or -1
    local harmful = ct.fufHarmful
    for i = 1, math.max(n, #pv.icons) do
        local b = pv.icons[i]
        if i <= n then
            if not b then
                b = CreateFrame("Frame", nil, pv)
                b.border = b:CreateTexture(nil, "BACKGROUND"); b.border:SetAllPoints(); b.border:SetTexture(WHITE)
                b.icon = b:CreateTexture(nil, "ARTWORK"); b.icon:SetPoint("TOPLEFT", 1, -1); b.icon:SetPoint("BOTTOMRIGHT", -1, 1)
                b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
                b.time = b:CreateFontString(nil, "OVERLAY")
                b.count = b:CreateFontString(nil, "OVERLAY")
                pv.icons[i] = b
            end
            local col, row = (i - 1) % c.perRow, math.floor((i - 1) / c.perRow)
            b:SetSize(size, size)
            b:ClearAllPoints()
            b:SetPoint(v .. h, pv, v .. h, dx * col * (size + sp), dy * row * (size + sp))
            b.icon:SetTexture("Interface\\Icons\\" .. (zone and zone[i][1] or (harmful and SAMPLE_DEBUFFS or SAMPLE_BUFFS)[(i - 1) % 8 + 1]))
            local bc = (harmful and c.typeBorder) and SAMPLE_TYPE[(i - 1) % 5 + 1] or { 0, 0, 0 }
            if zone then bc = c.typeBorder and zone[i][2] or { 0, 0, 0 } end
            b.border:SetVertexColor(bc[1], bc[2], bc[3], 1)
            AuraTexts(b.count, b.time, b, c, size)
            b.time:SetText(c.showDuration and SAMPLE_TIME[(i - 1) % 8 + 1] or "")
            b.count:SetText((c.showCount and i % 3 == 0) and tostring(i % 5 + 1) or "")
            b:Show()
        elseif b then
            b:Hide()
        end
    end
    pv:Show()
end

-- 0.15.1: the game denies addons any access to its aura buttons while auras are secret (combat, battlegrounds...),
-- except inside initializeFrame, where every new button is styled. Calling SetSize on one after that is an error, which
-- stopped the whole frame half set up (no cast bar, no icons). Existing buttons are therefore restyled only when the
-- game allows it; otherwise the container is noted and done when the restriction ends.
local owed, owedWait = {}, nil
local function RestyleButtons(ct)
    owed[ct] = nil
    for button in pairs(ct.fufButtons) do
        if not ct.fufFresh[button] then
            local ok, err = pcall(StyleButton, ct, button)
            if not ok then
                if not tostring(err):find("forbidden object", 1, true) then
                    ns.Safe("aura button", error, err, 0)
                    return
                end
                owed[ct] = true
                if not owedWait then
                    owedWait = CreateFrame("Frame")
                    owedWait:SetScript("OnEvent", function(self)
                        if self.fufBusy or not next(owed) then return end
                        self.fufBusy = true
                        -- a moment later: the restriction event can come just before the change
                        C_Timer.After(0.2, function()
                            self.fufBusy = nil
                            local list = {}
                            for c in pairs(owed) do list[#list + 1] = c end
                            for _, c in ipairs(list) do RestyleButtons(c) end
                        end)
                    end)
                    for _, e in ipairs({ "PLAYER_REGEN_ENABLED", "PLAYER_ENTERING_WORLD", "ADDON_RESTRICTION_STATE_CHANGED" }) do
                        owedWait:RegisterEvent(e)
                    end
                end
                return
            end
        end
    end
end

-- the groups (filters) of one simple block, from our settings: { key, filter, max, candidates }
-- 0.17.0: several kinds ticked: always in this order, and each filter leaves out the kinds before it (no aura twice)
local TYPE_ORDER = { "dispellable", "defensive", "external", "cc", "raid", "cancelable" }
local function ContainerGroups(key, c)
    local base = (key == "Buffs") and "HELPFUL" or "HARMFUL"
    if c.who == "mine" then base = base .. "|PLAYER" elseif c.who == "others" then base = base .. "|!PLAYER" end
    -- a maximum also hides what never ends: "Has an end" is a very long maximum
    local maxD = ((c.maxDuration or 0) > 0) and c.maxDuration or (c.durationMode == "timed" and 1e9) or nil
    local candidates = maxD and { maxDuration = maxD } or nil
    local num = c.perRow * c.rows
    local groups, without = {}, ""
    for _, t in ipairs(TYPE_ORDER) do
        if c.types and c.types[t] then
            groups[#groups + 1] = { key = "fuf_" .. t, filter = base .. "|" .. TYPE_TOKENS[t] .. without, max = num, candidates = candidates }
            without = without .. "|!" .. TYPE_TOKENS[t]
        end
    end
    if #groups == 0 then
        groups[1] = { key = "fuf_all", filter = base, max = num, candidates = candidates }
        -- 0.18.0: a shaman's totem buffs, found by their spell (Auras.lua: ns.MyTotemBuffs)
        local totems = key == "Buffs" and c.who == "mine" and not maxD and ns.MyTotemBuffs()
        if totems then
            groups[1].candidates = { excludeSpellIDs = totems }
            groups[2] = { key = "fuf_totems", filter = "HELPFUL", max = num, candidates = { includeSpellIDs = totems } }
        end
    end
    return groups
end

-- ------------------------------------------------------------ weapon enchants (player)
-- The game keeps temporary weapon enchants apart from auras, so the aura containers never show them.
-- They get their own row of icons: after the buff rows (default), detached next to the unit frame, or free on the
-- screen. Always placed relative to the unit frame / the screen, never to an aura container.
local ENCHANT_SLOTS = { 16, 17, 18 }
-- sample enchants (preview, test and unlock mode): { icon, seconds left, charges }
local ENCHANT_SAMPLES = {
    { "Interface\\Icons\\Ability_Poisons", 1500, 135 },
    { "Interface\\Icons\\Spell_Nature_RockBiter", 540, 0 },
}
local OPPOSITE = { TOPLEFT = "BOTTOMRIGHT", TOP = "BOTTOM", TOPRIGHT = "BOTTOMLEFT", LEFT = "RIGHT", CENTER = "CENTER",
                   RIGHT = "LEFT", BOTTOMLEFT = "TOPRIGHT", BOTTOM = "TOP", BOTTOMRIGHT = "TOPLEFT" }
local GROW = { RIGHT = { "LEFT", 1, 0 }, LEFT = { "RIGHT", -1, 0 }, UP = { "BOTTOM", 0, 1 }, DOWN = { "TOP", 0, -1 } }

-- right-click cancel of auras needs right-drag freelook: a player who set CursorFreelookStartDelta to 0 gets 0.001.
-- Only that exact value is changed, out of combat (audit: right-click cancel CVar).
function ns.EnsureCancelCVar()
    if InCombatLockdown() then return end
    local get = (C_CVar and C_CVar.GetCVar) or GetCVar
    local set = (C_CVar and C_CVar.SetCVar) or SetCVar
    if not (get and set) then return end
    local ok, v = pcall(get, "CursorFreelookStartDelta")
    if ok and v == "0" then pcall(set, "CursorFreelookStartDelta", "0.001") end
end

local function EnchantUpdate(ef)
    if not ef:IsShown() then return end
    local e, geo = ef.fufCfg, ef.fufGeo
    if not (e and geo) then return end
    local data
    if ef.fufSample then
        data = {}
        for i, smp in ipairs(ENCHANT_SAMPLES) do data[i] = { true, smp[2] * 1000, smp[3] } end
        data[3] = {}
    else
        local ok, mh, mhT, mhC, _, oh, ohT, ohC, _, rg, rgT, rgC = pcall(GetWeaponEnchantInfo)
        if not ok then return end
        data = { { mh, mhT, mhC }, { oh, ohT, ohC }, { rg, rgT, rgC } }
    end
    local n = 0
    local size, sp = geo.size, geo.spacing
    local g = GROW[geo.growth] or GROW.RIGHT
    for i, d in ipairs(data) do
        local b = ef.buttons[i]
        local has = false
        pcall(function() has = d[1] and true or false end)
        if has then
            n = n + 1
            b:SetSize(size, size)
            b:ClearAllPoints()
            b:SetPoint(g[1], ef, g[1], g[2] * (n - 1) * (size + sp), g[3] * (n - 1) * (size + sp))
            if ef.fufSample then
                b.icon:SetTexture(ENCHANT_SAMPLES[i][1])
            else
                b.icon:SetTexture(GetInventoryItemTexture("player", ENCHANT_SLOTS[i]))
            end
            b.cd:SetHideCountdownNumbers(not e.showDuration)
            ns.Safe("weapon enchant swipe", function()   -- errors are logged, not swallowed
                if ef.fufSample then
                    if not b.fufSampled then
                        b.fufSampled = true
                        b.fufEnd = nil
                        b.cd:SetCooldown(GetTime() - 300, ENCHANT_SAMPLES[i][2] + 300)
                    end
                    return
                end
                if b.fufSampled then b.fufSampled = nil; b.fufEnd = nil; b.cd:Clear() end
                local ms = d[2]
                if not oUF:NotSecretValue(ms) then return end   -- 0.12.1: secret in combat: keep the running swipe
                if ms and ms > 0 then
                    local now = GetTime()
                    local finish = now + ms / 1000
                    if not b.fufEnd or math.abs(b.fufEnd - finish) > 1 then
                        b.fufEnd = finish
                        b.cd:SetCooldown(now, ms / 1000)
                    end
                else
                    b.fufEnd = nil
                    b.cd:Clear()
                end
            end)
            -- charges (poisons): shown when there is at least one
            b.count:SetText("")
            if e.showCount then ns.Safe("charge count", function()   -- errors are logged, not swallowed
                if not oUF:NotSecretValue(d[3]) then b.count:SetText(d[3]); return end   -- 0.12.1: secret: shown as given, no compare
                if d[3] and d[3] > 0 then b.count:SetText(d[3]) end
            end) end
            b:Show()
        else
            b.fufEnd, b.fufSampled = nil, nil
            b:Hide()
        end
    end
end

-- where the buff container sits: { point, relativeTo, relativePoint, x, y }
local function ContainerPoint(frame, key, c, buffsEl)
    local h = (c.growthX == "RIGHT") and "LEFT" or "RIGHT"
    local v = (c.growthY == "UP") and "BOTTOM" or "TOP"
    local anchor = frame
    if key == "Debuffs" and c.anchorTo == "BUFFS" and buffsEl and buffsEl:IsShown() then anchor = buffsEl end
    if c.side == "INSIDE" then return { v .. h, anchor, v .. h, c.x, c.y }, anchor   -- zones: from a corner of the frame
    elseif c.side == "TOP" then return { "BOTTOM" .. h, anchor, "TOP" .. h, c.x, c.y }, anchor
    elseif c.side == "BOTTOM" then return { "TOP" .. h, anchor, "BOTTOM" .. h, c.x, c.y }, anchor
    elseif c.side == "LEFT" then return { v .. "RIGHT", anchor, v .. "LEFT", c.x, c.y }, anchor
    else return { v .. "LEFT", anchor, v .. "RIGHT", c.x, c.y }, anchor end
end

local function BuildEnchantRow(frame)
    local ef = CreateFrame("Frame", nil, frame)
    ef.buttons = {}
    for i = 1, 3 do
        local b = CreateFrame("Button", nil, ef)
        local bg = b:CreateTexture(nil, "BACKGROUND"); bg:SetAllPoints(); bg:SetColorTexture(0, 0, 0, 1)
        b.icon = b:CreateTexture(nil, "ARTWORK")
        b.icon:SetPoint("TOPLEFT", 1, -1); b.icon:SetPoint("BOTTOMRIGHT", -1, 1)
        b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        b.cd = CreateFrame("Cooldown", nil, b, "CooldownFrameTemplate")
        b.cd:SetAllPoints(b.icon); b.cd:SetReverse(true); b.cd:SetDrawEdge(false)
        -- the stack text lives above the cooldown swipe
        local tf = CreateFrame("Frame", nil, b)
        tf:SetAllPoints(); tf:SetFrameLevel(b.cd:GetFrameLevel() + 1)
        b.count = tf:CreateFontString(nil, "OVERLAY"); ns.SetFont(b.count, 10)
        b.count:SetPoint("BOTTOMRIGHT", -1, 1)
        b.slot = ENCHANT_SLOTS[i]
        b:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_BOTTOMLEFT")
            GameTooltip:SetInventoryItem("player", self.slot)
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave", function() GameTooltip:Hide() end)
        b:Hide()
        ef.buttons[i] = b
    end
    ef:RegisterUnitEvent("UNIT_INVENTORY_CHANGED", "player")
    ef:RegisterEvent("PLAYER_ENTERING_WORLD")
    ef:SetScript("OnEvent", EnchantUpdate)
    C_Timer.NewTicker(1, function() EnchantUpdate(ef) end)
    frame.fufEnchants = ef
    return ef
end

-- bc = the buffs settings (bc.enchants = the row's own settings); pt = where the buff container sits
-- off = no buff block (zones): the row takes its place
local function ApplyEnchants(frame, bc, pt, off)
    local e = bc.enchants
    local ef = frame.fufEnchants
    if frame.fufKey ~= "player" or not e or not e.enable then
        if ef then ef:Hide() end
        return
    end
    ef = ef or BuildEnchantRow(frame)
    ef.fufCfg = e
    ef.fufSample = Samples(frame) and true or false
    local place = e.place or "BUFFS"
    local size, sp, growth
    if place == "BUFFS" then
        size, sp = bc.size, bc.spacing
        growth = (bc.growthX == "LEFT") and "LEFT" or "RIGHT"
    else
        size = (e.size and e.size > 0) and e.size or bc.size
        sp = e.spacing or 2
        growth = GROW[e.growth] and e.growth or "RIGHT"
    end
    ef.fufGeo = { size = size, spacing = sp, growth = growth }
    local vertical = (growth == "UP" or growth == "DOWN")
    local len = 3 * size + 2 * sp
    ef:SetSize(vertical and size or len, vertical and len or size)
    ef:ClearAllPoints()
    if place == "SCREEN" and Floats(frame) then
        PlaceOnScreen(ef, e.screen or { "CENTER", 0, -120 }, frame.fufKey)
    elseif place == "BUFFS" then
        local dy = (bc.growthY == "UP") and 1 or -1
        local rows = (bc.enable and not off) and bc.rows or 0
        ef:SetPoint(pt[1], frame, pt[3], pt[4], pt[5] + dy * rows * (size + sp))
    else
        local a = e.anchor or "BOTTOM"
        ef:SetPoint(OPPOSITE[a] or "TOP", frame, a, e.x or 0, e.y or 0)
    end
    -- text look
    for _, b in ipairs(ef.buttons) do
        local cdText = b.cd.GetCountdownFontString and b.cd:GetCountdownFontString()
        AuraTexts(b.count, cdText, b, e, size, true)
    end
    ef:Show()
    EnchantUpdate(ef)
end

local function HideContainer(frame, key, ct, c)
    if ct.SetEnabled then ct:SetEnabled(false) end
    ct:Hide()
    AuraPreview(frame, key, ct, c, false)
end

-- limit of a group; a group of the other side (friend / enemy) is closed with a limit of 0
local function GroupMax(ct, g)
    if g.side and g.side ~= ct.fufSide then return 0 end
    return g.max
end

-- one container: place, size, unit, then its groups in order of priority
local function SetupContainer(frame, key, ct, c, rows, pt, groups)
    ct.fufCfg = c
    ct.fufKeyUnit = frame.fufKey
    ct.fufFresh = {}   -- buttons made from here on are styled with the current settings when they are made
    local size, sp = c.size, c.spacing
    ct:SetSize(c.perRow * (size + sp) - sp, rows * (size + sp) - sp)
    ct:ClearAllPoints()
    local h = (c.growthX == "RIGHT") and "LEFT" or "RIGHT"
    local v = (c.growthY == "UP") and "BOTTOM" or "TOP"
    ct:SetPoint(pt[1], pt[2], pt[3], pt[4], pt[5])
    ct.fufAnchor = pt
    -- unit first, and shown: the container only builds its groups while it is shown (as in ElvUI)
    local unit = UnitOf(frame)
    ct:SetUnit(unit or ""); ct.fufUnit = unit or ""
    if ct.SetEnabled then ct:SetEnabled(true) end
    ct:Show()
    -- flow layout
    ct:SetFlowLayoutAnchorPoint(v .. h)
    if FLOW then
        ct:SetFlowLayoutGrowthDirection(c.growthX == "LEFT" and FLOW.Left or FLOW.Right, c.growthY == "DOWN" and FLOW.Down or FLOW.Up)
    end
    ct:SetFlowLayoutPadding(0, 0, 0, 0)
    ct:SetFlowLayoutMaximumLineSize(c.perRow * (size + sp))
    local sortD = SORT_DIR and SORT_DIR.Normal
    local wanted = {}
    for _, g in ipairs(groups) do wanted[g.key] = true end
    for gk in pairs(ct.fufActive) do
        if not wanted[gk] then ct:SetAuraGroupMaxFrameCount(gk, 0); ct.fufActive[gk] = nil end
    end
    for i, g in ipairs(groups) do
        local gk = g.key
        local layout = { elementWidth = size, elementHeight = size, elementSpacing = sp, lineSpacing = sp, groupSpacing = sp, layoutIndex = i }
        -- the game's order (mine first), or the first to end first
        local sortM = SORT_METHOD and (g.expiring and SORT_METHOD.ExpirationOnly or SORT_METHOD.Default)
        if ct.fufKnown[gk] then
            ct:SetAuraGroupCandidateFilters(gk, g.candidates)
            ct:SetAuraGroupFilterString(gk, g.filter)
            ct:SetAuraGroupMaxFrameCount(gk, GroupMax(ct, g))
            if sortM then ct:SetAuraGroupSortMethod(gk, sortM, sortD) end
            ct:SetAuraGroupLayout(gk, layout)
        else
            ct:AddAuraGroup(gk, g.filter, {
                initializeFrame = function(button)
                    ct.fufButtons[button], ct.fufFresh[button] = true, true
                    if g.purge then ct.fufPurge[button] = true end
                    StyleButton(ct, button)
                end,
                candidateFilters = g.candidates,
                maxFrameCount = GroupMax(ct, g),
                sortMethod = sortM, sortDirection = sortD,
                layout = layout,
            })
            ct.fufKnown[gk] = g.filter
        end
        ct.fufActive[gk] = g.filter
    end
    ct.fufGroups = groups
    RestyleButtons(ct)
    if ct.UpdateAllAuras then ct:UpdateAllAuras() end
end

-- the simple blocks (buffs, debuffs). off = the frame shows its zones instead
local function ApplyAurasContainer(frame, key, c, buffsEl, off)
    local ct = frame[key]
    local pt, anchor = ContainerPoint(frame, key, c, buffsEl)
    -- weapon enchants of the player: their own row, whether the buffs are shown or not
    if key == "Buffs" then ApplyEnchants(frame, c, pt, off) end
    if off or not c.enable then HideContainer(frame, key, ct, c); return end
    if anchor ~= frame then anchor.fufPreviewOf = "Buffs" end
    SetupContainer(frame, key, ct, c, c.rows, pt, ContainerGroups(key, c))
    AuraPreview(frame, key, ct, c, Samples(frame))
end

-- ------------------------------------------------------------ aura zones (0.17.0, what they show: Auras.lua)
-- the zones follow the unit: an enemy and a friend do not have the same filters
local function ZoneSides(frame, unit)
    if not frame.fufZones then return end
    local side = "friend"
    if ns.ZONE_TWO_SIDED[frame.fufKey] then
        local foe = ns.UnitIsFoe(unit)
        if foe == nil then return end          -- no unit, or not told: as it was
        side = foe and "foe" or "friend"
    end
    for _, ct in ipairs(frame.fufZones) do
        if ct.fufSide ~= side then
            ct.fufSide = side
            for _, g in ipairs(ct.fufGroups or {}) do
                if ct.fufKnown[g.key] then ct:SetAuraGroupMaxFrameCount(g.key, GroupMax(ct, g)) end
            end
        end
    end
end

local function ZonesOn(cfg)
    local z = cfg.zones
    return (USE_CONTAINERS and z and z.enable and type(z.list) == "table") and true or false
end
ns.ZonesOn = ZonesOn

local function ApplyZones(frame, cfg)
    local list = ZonesOn(cfg) and cfg.zones.list or {}
    frame.fufZones = frame.fufZones or {}
    local unit = UnitOf(frame)
    for i = 1, math.max(#list, #frame.fufZones) do
        local z, key = list[i], "Zone" .. i
        local ct = frame[key]
        local max = z and z.enable and ns.ZoneMax(frame.fufKey, z) or 0
        if max > 0 then
            if not ct then ct = BuildAurasContainer(frame, key); frame.fufZones[i] = ct end
            ct.fufHarmful, ct.fufHelpful = z.kind == "HARMFUL", z.kind == "HELPFUL"
            local foe = ns.ZONE_TWO_SIDED[frame.fufKey] and ns.UnitIsFoe(unit)
            ct.fufSide = foe and "foe" or "friend"
            local rows = math.ceil(max / z.perRow)
            local pt = ContainerPoint(frame, key, z)
            if frame.fufIsPreview then
                ct.fufAnchor = pt      -- samples only
                ct:Hide()
            else
                SetupContainer(frame, key, ct, z, rows, pt, ns.ZoneGroups(frame.fufKey, z))
            end
            AuraPreview(frame, key, ct, z, Samples(frame), max)
        elseif ct then
            HideContainer(frame, key, ct, z or ct.fufCfg)
        elseif i > #frame.fufZones then
            -- keep the list without holes: an unused zone still gets its (empty) container
            ct = BuildAurasContainer(frame, key); frame.fufZones[i] = ct
        end
    end
end

-- ------------------------------------------------------------ class buffs
-- Player: a row of the class buffs the group can give. CHECK: a grey icon per buff, that the game covers with the real
-- one while it is on you (an aura slot: it also works in combat). MISSING: only what is not there, out of combat.
-- ACTIVE: only the ones you have. Party and raid: an icon on a member who lacks a buff, out of combat.
local MISS_RED = { 1.00, 0.23, 0.19 }
local function MarkIcon(parent)
    local b = CreateFrame("Frame", nil, parent)
    b.border = b:CreateTexture(nil, "BACKGROUND"); b.border:SetAllPoints(); b.border:SetTexture(WHITE)
    b.border:SetVertexColor(MISS_RED[1], MISS_RED[2], MISS_RED[3], 1)
    b.icon = b:CreateTexture(nil, "ARTWORK"); b.icon:SetPoint("TOPLEFT", 1, -1); b.icon:SetPoint("BOTTOMRIGHT", -1, 1)
    b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    b.icon:SetDesaturated(true); b.icon:SetVertexColor(0.75, 0.75, 0.75)
    b:Hide()
    return b
end
local ALL_CLASS_BUFFS = {}
for _, f in ipairs(ns.CLASS_BUFFS) do for id in pairs(f.ids) do ALL_CLASS_BUFFS[id] = true end end

-- text look of the row: the first zone, or the General fonts
local function RowLook(c)
    return { size = c.size, spacing = c.spacing, perRow = 8, growthX = "LEFT", growthY = "DOWN",
             showDuration = c.showDuration ~= false, showCount = false, typeBorder = false,
             durationSize = 0, countSize = 0, durationOutline = "OUTLINE", durationPoint = "CENTER" }
end

local function PlaceMarks(host, marks, n, c, corner, dx)
    for i, b in ipairs(marks) do
        if i <= n then
            b:SetSize(c.size, c.size)
            b:ClearAllPoints()
            b:SetPoint(corner, host, corner, dx * (i - 1) * (c.size + c.spacing), 0)
            b:Show()
        else b:Hide() end
    end
end

-- a slot in use or not (a slot out of use watches an empty list of spells)
local function SlotOn(ct, f, on)
    on = on and true or false
    if ct.fufSlots[f.key] == on then return end
    ct.fufSlots[f.key] = on
    ct:SetAuraSlotCandidateFilters(f.key, { includeSpellIDs = on and f.ids or {} })
end

local function ClassRow(frame, c)
    local row = frame.fufClassRow
    local mode = c and c.mode or "OFF"
    if mode == "OFF" then
        if row then row:Hide() end
        if frame.ClassAuras then HideContainer(frame, "ClassAuras", frame.ClassAuras, RowLook(c or { size = 22, spacing = 2 })) end
        return
    end
    if not row then
        row = CreateFrame("Frame", nil, frame)
        row.marks = {}
        frame.fufClassRow = row
    end
    row:SetFrameLevel(frame:GetFrameLevel() + 2)
    row:SetSize(8 * (c.size + c.spacing), c.size)
    row:ClearAllPoints()
    row:SetPoint("TOPRIGHT", frame, "BOTTOMRIGHT", c.x or 0, c.y or -3)
    row:Show()
    local samples = Samples(frame)
    if frame.fufIsPreview then
        if frame.ClassAuras then frame.ClassAuras:Hide() end
        return
    end
    local ct = frame.ClassAuras or BuildAurasContainer(frame, "ClassAuras")
    ct.fufHelpful, ct.fufHarmful = true, false
    if mode == "MISSING" then HideContainer(frame, "ClassAuras", ct, RowLook(c)); return end
    local pt = { "TOPRIGHT", frame, "BOTTOMRIGHT", c.x or 0, c.y or -3 }
    local groups = {}
    if mode == "ACTIVE" then
        groups[1] = { key = "class", filter = "HELPFUL", max = 8, candidates = { includeSpellIDs = ALL_CLASS_BUFFS } }
    end
    SetupContainer(frame, "ClassAuras", ct, RowLook(c), 1, pt, groups)
    ct:SetFrameLevel(frame:GetFrameLevel() + 4)      -- over the grey icons
    ct:SetAlpha(samples and 0 or 1)
    -- one slot per family, glued to its grey icon (only the grey icons move, never the game's buttons)
    row.byKey = row.byKey or {}
    ct.fufSlots = ct.fufSlots or {}
    for _, f in ipairs(ns.CLASS_BUFFS) do
        local base = row.byKey[f.key]
        if not base then
            base = MarkIcon(row)
            base.icon:SetTexture(f.icon)
            base:EnableMouse(true)
            base:SetScript("OnEnter", function(self)
                GameTooltip:SetOwner(self, "ANCHOR_BOTTOMRIGHT")
                GameTooltip:AddLine(f.label, 1, 1, 1)
                GameTooltip:AddLine("Not on you", MISS_RED[1], MISS_RED[2], MISS_RED[3])
                GameTooltip:Show()
            end)
            base:SetScript("OnLeave", function() GameTooltip:Hide() end)
            row.byKey[f.key] = base
        end
        if mode == "CHECK" and ct.fufSlots[f.key] == nil then
            ct:AddAuraSlot(f.key, "HELPFUL", {
                candidateFilters = { includeSpellIDs = f.ids },
                sortMethod = SORT_METHOD and SORT_METHOD.Default, sortDirection = SORT_DIR and SORT_DIR.Normal,
                initializeFrame = function(button)
                    ct.fufButtons[button], ct.fufFresh[button] = true, true
                    StyleButton(ct, button)
                    button:ClearAllPoints()
                    button:SetAllPoints(base)
                end,
            })
            ct.fufSlots[f.key] = true
        end
        if ct.fufSlots[f.key] ~= nil and mode ~= "CHECK" then SlotOn(ct, f, false) end
    end
end

-- which icons the row shows: when the group or the settings change (never in combat: the game's buttons hang on them)
local function UpdateClassRow(frame, c)
    local row = frame.fufClassRow
    if not row or not c or c.mode == "OFF" then return end
    local samples = Samples(frame)
    local byKey = row.byKey or {}
    if samples then
        for _, b in pairs(byKey) do b:Hide() end
        while #row.marks < 3 do row.marks[#row.marks + 1] = MarkIcon(row) end
        PlaceMarks(row, row.marks, 3, c, "TOPRIGHT", -1)
        for i, b in ipairs(row.marks) do
            local miss = (i == 2) or c.mode == "MISSING"
            if c.mode == "ACTIVE" then miss = false end
            b.icon:SetTexture(ns.CLASS_BUFFS[i].icon)
            b.icon:SetDesaturated(miss)
            local col = miss and MISS_RED or { 0, 0, 0 }
            b.border:SetVertexColor(col[1], col[2], col[3], 1)
        end
        return
    end
    for _, b in ipairs(row.marks) do b:Hide() end
    local list
    if c.mode == "CHECK" then
        if InCombatLockdown() then return end
        list = {}
        local on = {}
        for i, f in ipairs(ns.ExpectedBuffs("player", "ALL")) do list[i] = byKey[f.key]; on[f.key] = true end
        for k, b in pairs(byKey) do if not on[k] then b:Hide() end end
        for _, f in ipairs(ns.CLASS_BUFFS) do
            if frame.ClassAuras and frame.ClassAuras.fufSlots[f.key] ~= nil then SlotOn(frame.ClassAuras, f, on[f.key]) end
        end
        PlaceMarks(row, list, #list, c, "TOPRIGHT", -1)
    else
        for _, b in pairs(byKey) do b:Hide() end
        if c.mode ~= "MISSING" then return end
        local miss = ns.MissingBuffs("player", "ALL")
        for i, f in ipairs(miss) do
            row.marks[i] = row.marks[i] or MarkIcon(row)
            row.marks[i].icon:SetTexture(f.icon)
        end
        PlaceMarks(row, row.marks, #miss, c, "TOPRIGHT", -1)
    end
end

-- party / raid member: the class buffs it lacks
local function UpdateMissing(frame, c)
    local m = frame.fufMissing
    if not c or c.scope == "OFF" then if m then m:Hide() end; return end
    if not m then
        m = CreateFrame("Frame", nil, frame)
        m.marks = {}
        frame.fufMissing = m
    end
    m:SetFrameLevel(frame:GetFrameLevel() + 7)
    m:SetSize(c.size, c.size)
    m:ClearAllPoints()
    m:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", c.x or 2, c.y or 2)
    m:Show()
    local list
    if Samples(frame) then list = { ns.CLASS_BUFFS[2] }
    else list = ns.MissingBuffs(UnitOf(frame) or "", c.scope, c.max) end
    for i, f in ipairs(list) do
        m.marks[i] = m.marks[i] or MarkIcon(m)
        m.marks[i].icon:SetTexture(f.icon)
    end
    PlaceMarks(m, m.marks, #list, c, "BOTTOMLEFT", 1)
end

local classFrames = {}
local function ApplyClassBuffs(frame, cfg)
    if not USE_CONTAINERS then return end
    -- the preview card is reused for every unit
    local pc, mc = frame.fufKey == "player" and cfg.classBuffs or nil, cfg.missing
    ClassRow(frame, pc)
    UpdateClassRow(frame, pc)
    UpdateMissing(frame, mc)
    classFrames[frame] = ((pc and pc.mode ~= "OFF") or (mc and mc.scope ~= "OFF")) and true or nil
    ns.classBuffsUsed = next(classFrames) and true or false
end
function ns.RefreshClassBuffs()
    for frame in pairs(classFrames) do
        local cfg = ns.FrameCfg(frame)
        if cfg and not frame.fufIsPreview then
            if frame.fufKey == "player" then UpdateClassRow(frame, cfg.classBuffs) end
            UpdateMissing(frame, cfg.missing)
        end
    end
end

-- keeps the containers on the right unit (group frames change unit, target changes...)
local function ContainersUpdate(self)
    local unit = UnitOf(self)
    ZoneSides(self, unit)
    local function update(ct)
        if ct and ct.fufCfg and ct:IsShown() then
            if ct.fufUnit ~= (unit or "") then ct:SetUnit(unit or ""); ct.fufUnit = unit or "" end   -- only on a new unit
            if ct.UpdateAllAuras then ct:UpdateAllAuras() end
        end
    end
    update(self.Buffs); update(self.Debuffs); update(self.ClassAuras)
    for _, ct in ipairs(self.fufZones or {}) do update(ct) end
end
-- a duel, a mind control, a PvP flag: the same unit becomes an enemy or a friend
local function SideChanged(self, _, unit)
    if unit and unit == UnitOf(self) then ZoneSides(self, unit) end
end
if USE_CONTAINERS then
    oUF:AddElement("FUFAuraContainers", ContainersUpdate,
        function(self)
            if ns.ZONE_TWO_SIDED[self.fufKey] and not self.__eventless and not self.fufIsPreview then
                self:RegisterEvent("UNIT_FACTION", SideChanged)
                self:RegisterEvent("UNIT_FLAGS", SideChanged)
            end
            return self.FUFAuraContainers and true
        end,
        function(self)
            self:UnregisterEvent("UNIT_FACTION", SideChanged)
            self:UnregisterEvent("UNIT_FLAGS", SideChanged)
        end)
end

local function BuildAuras(frame, key)
    if USE_CONTAINERS then
        BuildAurasContainer(frame, key)
        frame.FUFAuraContainers = true
    else
        BuildAurasOUF(frame, key)
    end
end
local function ApplyAuras(frame, key, c, buffsEl, off)
    if USE_CONTAINERS then return ApplyAurasContainer(frame, key, c, buffsEl, off) end
    return ApplyAurasOUF(frame, key, c, buffsEl)
end

-- ------------------------------------------------------------ castbar
-- class colour of a unit as { r, g, b }, or nil (NPCs, unknown, secret values)
function ns.UnitClassColor(unit, key)
    local token
    if key == "player" or unit == "player" then
        local _, t = UnitClass("player"); token = t
    elseif unit then
        local ok, isPlayer = pcall(UnitIsPlayer, unit)
        if ok and oUF:NotSecretValue(isPlayer) and isPlayer then
            local ok2, _, t = pcall(UnitClass, unit)
            if ok2 and oUF:NotSecretValue(t) then token = t end
        end
    end
    if not token then return nil end
    local col = (oUF.colors and oUF.colors.class and oUF.colors.class[token]) or (RAID_CLASS_COLORS and RAID_CLASS_COLORS[token])
    if not col then return nil end
    local r, g, b = col.r or col[1], col.g or col[2], col.b or col[3]
    if col.GetRGB then r, g, b = col:GetRGB() end
    if not r then return nil end
    return { r, g, b }
end

local function CastColor(element)
    local c = element.fufColor
    local frame = element.__owner
    -- class colour for players (NPCs keep the custom colour)
    if element.fufClassColor and frame then
        local cc = ns.UnitClassColor(UnitOf(frame), frame.fufKey)
        if cc then c = cc end
    end
    if c then element:SetStatusBarColor(c[1], c[2], c[3]) end
    if element.fufShieldColor and oUF:NotSecretValue(element.notInterruptible) and element.notInterruptible then
        local s = element.fufShieldColor
        element:SetStatusBarColor(s[1], s[2], s[3])
    end
end

local function BuildCastbar(frame)
    local cb = Bar(frame, frame:GetName() and (frame:GetName() .. "Castbar") or nil)
    cb:SetFrameLevel(frame:GetFrameLevel() + 2)
    Edges(cb, "BORDER", 1)
    cb.Text = cb:CreateFontString(nil, "OVERLAY")
    cb.Text:SetPoint("LEFT", 4, 0)
    cb.Text:SetJustifyH("LEFT")
    cb.Time = cb:CreateFontString(nil, "OVERLAY")
    cb.Time:SetPoint("RIGHT", -4, 0)
    cb.Time:SetJustifyH("RIGHT")
    ns.SetFont(cb.Text, 11)
    ns.SetFont(cb.Time, 11)
    cb.Text:SetPoint("RIGHT", cb.Time, "LEFT", -4, 0)
    cb.Spark = cb:CreateTexture(nil, "OVERLAY")
    cb.Spark:SetTexture("Interface\\CastingBar\\UI-CastingBar-Spark")
    cb.Spark:SetBlendMode("ADD")
    cb.Spark:SetSize(12, 24)
    cb.Spark:SetPoint("CENTER", cb:GetStatusBarTexture(), "RIGHT", 0, 0)
    cb.Icon = cb:CreateTexture(nil, "ARTWORK")
    cb.Icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    cb.IconBg = cb:CreateTexture(nil, "BACKGROUND", nil, -1)
    cb.IconBg:SetTexture(WHITE)
    cb.IconBg:SetVertexColor(0, 0, 0, 1)
    cb.timeToHold = 0.4
    cb.PostCastStart = CastColor
    -- 0.12.1: a failed or interrupted cast is held full in a muted red (the bar was left in a stray colour)
    local function FailColor(el) el:SetStatusBarColor(0.78, 0.22, 0.18) end
    cb.PostCastFail = FailColor
    cb.PostCastInterrupted = FailColor
    cb.PostCastInterruptible = CastColor
    cb.PostChannelStart = CastColor
    frame.Castbar = cb
end

local function ApplyCastbar(frame, c, cfg)
    local cb = frame.Castbar
    if not c.enable then SetElement(frame, "Castbar", false); cb:Hide(); return end
    local g = ns.Global()
    local h = c.height
    local w = (c.width and c.width > 0) and c.width or cfg.width
    local bShown, _, bSz = ResolveBorder(c.border, g.border)
    local bs = bShown and bSz or 0
    local iconGap = 2 * bs + 1          -- the icon border and the bar border just touch
    local iconW = c.icon and (h + iconGap) or 0
    cb:ClearAllPoints()
    if c.onScreen and Floats(frame) then
        PlaceOnScreen(cb, c.screen or { "CENTER", 0, -240 }, frame.fufKey)
    else
        cb:SetPoint("TOPLEFT", frame, "BOTTOMLEFT", c.x + iconW, c.y - bs)
    end
    cb:SetSize(math.max(1, w - iconW), h)
    cb:SetStatusBarTexture(ns.Texture())
    cb.bg:SetTexture(ns.Texture(g.bgTexture))
    if type(c.bgColor) == "table" then
        cb.bg:SetVertexColor(c.bgColor[1], c.bgColor[2], c.bgColor[3], c.bgColor[4] or 1)
    else
        cb.bg:SetVertexColor(c.color[1] * 0.2, c.color[2] * 0.2, c.color[3] * 0.2, 0.9)
    end
    local bsize = ApplyBorder(cb, c.border, g.border)
    local _, bcol = ResolveBorder(c.border, g.border)
    cb.IconBg:SetVertexColor(bcol[1], bcol[2], bcol[3], bsize > 0 and (bcol[4] or 1) or 0)
    cb.fufColor = c.color
    cb.fufClassColor = c.colorClass or nil
    -- colour right away too (test mode, and the first cast)
    do
        local col = c.color
        if c.colorClass then
            if frame.fufIsPreview then col = ns.SimClassColor(frame) or col
            else col = ns.UnitClassColor(UnitOf(frame), frame.fufKey) or col end
        end
        if col then cb:SetStatusBarColor(col[1], col[2], col[3]) end
    end
    cb.fufShieldColor = c.shieldColor
    cb.Spark:SetHeight(h * 2)
    cb.Spark:SetAlpha(c.spark == false and 0 or 1)   -- spark = bright line at the end of the fill
    ns.SetFont(cb.Text, math.max(9, math.min(14, math.floor(h * 0.62))))
    ns.SetFont(cb.Time, math.max(9, math.min(14, math.floor(h * 0.62))))
    cb.Text:SetShown(c.showName)
    cb.Time:SetShown(c.showTime)
    cb.Icon:ClearAllPoints()
    cb.Icon:SetPoint("TOPRIGHT", cb, "TOPLEFT", -iconGap, 0)
    cb.Icon:SetSize(h, h)
    cb.Icon:SetShown(c.icon)
    cb.IconBg:ClearAllPoints()
    local o = math.max(bsize, 0)
    cb.IconBg:SetPoint("TOPLEFT", cb.Icon, -o, o)
    cb.IconBg:SetPoint("BOTTOMRIGHT", cb.Icon, o, -o)
    cb.IconBg:SetShown(c.icon)
    if Samples(frame) then
        -- sample cast, so the castbar can be seen and placed
        SetElement(frame, "Castbar", false)
        cb.fufSample = true
        cb:SetMinMaxValues(0, 1); cb:SetValue(0.62)
        cb.Text:SetText("Frostbolt"); cb.Time:SetText("1.2")
        cb.Icon:SetTexture("Interface\\Icons\\Spell_Frost_FrostBolt02")
        cb:SetAlpha(1)
        cb:Show()
        return
    end
    if cb.fufSample then cb.fufSample = nil; cb:Hide() end
    SetElement(frame, "Castbar", true)
end

-- ------------------------------------------------------------ bar backgrounds
-- "dark": fixed colour. "tint": the bar colour darkened (like ElvUI's backdrop
-- multiplier). Bar colours can be secret on Forever: fall back to the fixed colour then.
function ns.BarBackground(element, _, color, r, g, b)
    local bg = element.bg
    if not bg then return end
    local fixed = element.fufBgColor or { 0.12, 0.12, 0.13 }
    if element.fufBgMode == "tint" then
        if color and color.GetRGB then r, g, b = color:GetRGB() end
        if not r and element.fufCustom then r, g, b = unpack(element.fufCustom) end
        if not r then r, g, b = element:GetStatusBarColor() end
        if oUF:NotSecretValue(r) and oUF:NotSecretValue(g) and oUF:NotSecretValue(b) and r then
            local m = element.fufBgMult or 0.3
            bg:SetVertexColor(r * m, g * m, b * m, 1)
            return
        end
    end
    bg:SetVertexColor(fixed[1], fixed[2], fixed[3], fixed[4] or 1)
end

-- ------------------------------------------------------------ class power (combo points)
-- Drawing, styles and animations live in Combo.lua; here the holder is placed and sized.
local function BuildClassPower(frame)
    ns.ComboBuild(frame)
end

local function ApplyClassPower(frame, c, cfg)
    local cp = frame.ClassPower
    if not cp then return end
    if not c.enable then
        if cp.fufDriver then UnregisterStateDriver(cp.fufHolder, "visibility"); cp.fufDriver = nil end   -- else it would show it again
        SetElement(frame, "ClassPower", false); cp.fufHolder:Hide(); return
    end
    cp.fufHolder:ClearAllPoints()
    local w = cfg.width
    if c.onScreen and Floats(frame) then
        PlaceOnScreen(cp.fufHolder, c.screen or { "CENTER", 0, -170 }, frame.fufKey)
    else
        -- above / below the player frame, or on the target frame (combo points belong to the target)
        local where = c.where or "TARGET_TOP"
        local anchor = frame
        if where:find("TARGET") and not frame.fufIsPreview then
            local tf = ns.Object and ns.Object("target")
            if tf and tf.GetObjectType then
                anchor = tf
                local tc = ns.Unit("target")
                w = tc and tc.width or w
                -- the target frame may be scaled differently: follow it
                local s = (ns.UnitScale and ns.UnitScale("target") or 1) / (ns.UnitScale and ns.UnitScale(frame.fufKey) or 1)
                w = w * s
            end
        end
        if where:find("BOTTOM") then
            cp.fufHolder:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -(c.gap + 1))
        else
            cp.fufHolder:SetPoint("BOTTOMLEFT", anchor, "TOPLEFT", 0, c.gap + 1)
        end
    end
    -- bars use "Height"; every other look uses "Size" (height of one point)
    local style = c.style or "BARS"
    local h = (style == "BARS") and c.height or (c.size or 16)
    cp.fufHolder:SetSize((c.width and c.width > 0) and c.width or w, h)
    -- when to show: always, with an attackable target, or in combat with one (default)
    local preview = Samples(frame)
    local cond = ({ ALWAYS = nil, HOSTILE = "[@target,exists,harm,nodead] show; hide",
                    COMBAT_HOSTILE = "[combat,@target,exists,harm,nodead] show; hide" })[c.visibility or "COMBAT_HOSTILE"]
    if cp.fufDriver then UnregisterStateDriver(cp.fufHolder, "visibility"); cp.fufDriver = nil end
    if cond and not preview then
        RegisterStateDriver(cp.fufHolder, "visibility", cond)
        cp.fufDriver = true
    else
        cp.fufHolder:Show()
    end
    if frame.fufIsPreview then return end      -- the preview draws its sample (ApplyPreviewSim)
    if preview then
        -- test / unlock mode: 3 sample points so the bar can be seen and placed
        SetElement(frame, "ClassPower", false)
        ns.ComboSample(cp, c, false)
        return
    end
    ns.ComboLive(cp)
    SetElement(frame, "ClassPower", true)
    ns.ComboApply(cp, c)
end

-- ------------------------------------------------------------ simulated state (options preview)
-- The options preview never shows a real unit: it draws a made-up one (health 65 %, power 40 %, a sample name,
-- level, class, unit type) so every setting can be tried, whatever you are targeting. Tag texts are evaluated
-- against the sample values. The real frames are not touched.
local SIM_HEALTH, SIM_POWER = 0.65, 0.40
local SIM_CLASSES = { "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "SHAMAN", "MAGE", "WARLOCK", "DRUID", "DEATHKNIGHT" }
ns.SIM_TYPES = {
    { key = "AUTO", label = "Automatic (by frame)" }, { key = "PLAYER", label = "Player (class colour)" },
    { key = "FRIENDLY", label = "Friendly NPC" }, { key = "NEUTRAL", label = "Neutral NPC" },
    { key = "HOSTILE", label = "Hostile NPC" }, { key = "TAPPED", label = "Tapped NPC" },
}
local SIM_AUTO = { target = "HOSTILE", targettarget = "HOSTILE", focus = "HOSTILE", focustarget = "HOSTILE", boss = "HOSTILE", pet = "FRIENDLY" }
local SIM_NAMES = { PLAYER = "Decard", FRIENDLY = "Stormwind Guard", NEUTRAL = "Wild Boar", HOSTILE = "Training Dummy", TAPPED = "Mottled Boar" }
local SIM_POWER_TOKEN = { WARRIOR = "RAGE", ROGUE = "ENERGY", DEATHKNIGHT = "RUNIC_POWER" }
local FALLBACK_REACTION = { FRIENDLY = { 0.29, 0.69, 0.30 }, NEUTRAL = { 0.85, 0.77, 0.36 }, HOSTILE = { 0.78, 0.25, 0.25 } }
local REACTION_INDEX = { FRIENDLY = 5, NEUTRAL = 4, HOSTILE = 2 }
local FALLBACK_POWER = { MANA = { 0, 0, 1 }, RAGE = { 1, 0, 0 }, ENERGY = { 1, 1, 0 }, RUNIC_POWER = { 0, 0.82, 1 }, COMBO_POINTS = { 1, 0.85, 0.2 } }

local function RGBOf(c)
    if type(c) ~= "table" then return nil end
    if c.GetRGB then return c:GetRGB() end
    return c.r or c[1], c.g or c[2], c.b or c[3]
end
local function ClassRGB(class)
    if not class then return nil end
    local c = (oUF.colors and oUF.colors.class and oUF.colors.class[class]) or (RAID_CLASS_COLORS and RAID_CLASS_COLORS[class])
    return RGBOf(c)
end
local function PowerRGB(token)
    local c = (oUF.colors and oUF.colors.power and oUF.colors.power[token]) or (PowerBarColor and PowerBarColor[token]) or FALLBACK_POWER[token]
    return RGBOf(c)
end
ns.PowerRGB = PowerRGB
local function ReactionRGB(typ)
    if typ == "TAPPED" then typ = "HOSTILE" end
    local idx = REACTION_INDEX[typ or "FRIENDLY"] or 5
    local c = oUF.colors and oUF.colors.reaction and oUF.colors.reaction[idx]
    local r, g, b = RGBOf(c)
    if r then return r, g, b end
    c = FALLBACK_REACTION[typ] or FALLBACK_REACTION.FRIENDLY
    return c[1], c[2], c[3]
end
local function Hex(r, g, b)
    local function byte(v) return math.max(0, math.min(255, math.floor((v or 1) * 255 + 0.5))) end
    return format("|cff%02x%02x%02x", byte(r), byte(g), byte(b))
end

local function PlayerClass()
    local ok, _, token = pcall(UnitClass, "player")
    return (ok and type(token) == "string") and token or "WARRIOR"
end
-- classes offered by the preview selector
function ns.SimClassList()
    local out, seen = {}, {}
    local function add(token)
        if seen[token] then return end
        seen[token] = true
        local label = (LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[token]) or (token:sub(1, 1) .. token:sub(2):lower())
        out[#out + 1] = { key = token, label = label }
    end
    for _, t in ipairs(SIM_CLASSES) do
        if not RAID_CLASS_COLORS or RAID_CLASS_COLORS[t] then add(t) end
    end
    add(PlayerClass())
    return out
end
-- the simulated class / unit type (account-wide, kept in FreeUnitFramesDB.preview)
function ns.GetSim()
    local db = ns.GetDB()
    local st = db and db.preview or {}
    return { class = st.class or PlayerClass(), type = st.type or "AUTO", classIsDefault = st.class == nil }
end
function ns.SetSim(field, value)
    local db = ns.GetDB()
    if not db then return end
    db.preview = db.preview or {}
    if field == "type" and value == "AUTO" then value = nil end
    db.preview[field] = value
end

local function SimData(frame)
    local st = ns.GetSim()
    local key = frame.fufKey
    local typ = st.type
    if typ == "AUTO" then typ = SIM_AUTO[key] or "PLAYER" end
    local isPlayer = (typ == "PLAYER")
    local class = st.class
    local token = SIM_POWER_TOKEN[class] or "MANA"
    local ppMax = (token == "MANA") and 54200 or 100
    local hpMax = 187400
    local lvl = isPlayer and 60 or 62
    local ok, plvl = pcall(UnitLevel, "player")
    if ok and type(plvl) == "number" and plvl > 0 then lvl = isPlayer and plvl or plvl + 2 end
    local name = SIM_NAMES[typ]
    if key == "boss" then name = "Hogger" elseif key == "pet" then name = "Whiskers" end
    return {
        type = typ, isPlayer = isPlayer, class = isPlayer and class or nil, userClass = class,
        name = name, level = lvl, elite = (typ == "HOSTILE" and key == "boss"),
        hp = math.floor(hpMax * SIM_HEALTH), hpMax = hpMax, pp = math.floor(ppMax * SIM_POWER), ppMax = ppMax, powerToken = token,
    }
end
ns.SimData = SimData

-- number shortened like the game does (1.2K, 3.4M)
local function Abbr(n)
    if n >= 1e6 then return format("%.1fM", n / 1e6) elseif n >= 1e3 then return format("%.1fK", n / 1e3) end
    return tostring(math.floor(n))
end
local function Level(d)
    local c = GetQuestDifficultyColor and GetQuestDifficultyColor(d.level)
    local r, g, b = RGBOf(c)
    return Hex(r or 1, g or 0.82, b or 0), tostring(d.level)
end
local function SimTags()
    local T = {}
    local function pct(d, dec) return format(dec and "%.1f%%" or "%d%%", d.hp / d.hpMax * 100) end
    T["name"] = function(d) return d.name end
    T["raidcolor"] = function(d) if d.class then local r, g, b = ClassRGB(d.class); if r then return Hex(r, g, b) end end end
    T["powercolor"] = function(d) local r, g, b = PowerRGB(d.powerToken); if r then return Hex(r, g, b) end end
    T["difficulty"] = function(d) return (Level(d)) end
    T["smartlevel"] = function(d) return tostring(d.level) end
    T["level"] = T["smartlevel"]
    T["classification"] = function(d) return d.elite and "Elite" or "" end
    T["shortclassification"] = function(d) return d.elite and "+" or "" end
    T["smartclass"] = function(d) return d.class and ((LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[d.class]) or d.class:sub(1, 1) .. d.class:sub(2):lower()) or "" end
    T["class"] = T["smartclass"]
    T["race"] = function(d) return d.isPlayer and "Human" or "" end
    T["creature"] = function(d) return d.isPlayer and "" or "Humanoid" end
    T["sex"] = function() return "Male" end
    T["faction"] = function(d) return d.type == "HOSTILE" and "Horde" or "Alliance" end
    T["group"] = function(d) return d.isPlayer and "1" or "" end
    for _, k in ipairs({ "status", "dead", "offline", "leader", "resting", "pvp", "threat", "threatcolor", "affix" }) do T[k] = function() return "" end end
    T["curhp"] = function(d) return tostring(d.hp) end
    T["maxhp"] = function(d) return tostring(d.hpMax) end
    T["perhp"] = function(d) return format("%d", d.hp / d.hpMax * 100) end
    T["missinghp"] = function(d) return tostring(d.hpMax - d.hp) end
    T["curpp"] = function(d) return tostring(d.pp) end
    T["maxpp"] = function(d) return tostring(d.ppMax) end
    T["perpp"] = function(d) return format("%d", d.pp / d.ppMax * 100) end
    T["missingpp"] = function(d) return tostring(d.ppMax - d.pp) end
    -- our own tags
    T["fuf:hp"] = function(d) return Abbr(d.hp) end
    T["fuf:maxhp"] = function(d) return Abbr(d.hpMax) end
    T["fuf:perhp"] = function(d) return pct(d, true) end
    T["fuf:perhp0"] = function(d) return pct(d, false) end
    T["fuf:hpfull"] = function(d) return format("%s / %s", Abbr(d.hp), Abbr(d.hpMax)) end
    T["fuf:hpstatus"] = function(d) return format("%s | %s", Abbr(d.hp), pct(d, true)) end
    T["fuf:status"] = function(d) return pct(d, false) end
    T["fuf:targetname"] = function(d)
        local r, g, b = ClassRGB("WARRIOR")
        return r and format("%s%s|r", Hex(r, g, b), "Thrall") or "Thrall"
    end
    T["fuf:level"] = function(d) local col, txt = Level(d); return format("%s%s|r", col, txt) end
    T["fuf:pp"] = function(d) return Abbr(d.pp) end
    T["fuf:perpp"] = function(d) return format("%d%%", d.pp / d.ppMax * 100) end
    T["fuf:ppfull"] = function(d) return format("%s / %s", Abbr(d.pp), Abbr(d.ppMax)) end
    return T
end
local SIM_TAGS = SimTags()

-- Evaluate an oUF tag string ("[raidcolor][name] [fuf:hpstatus]", with [prefix$>tag<$suffix]) against sample data.
-- Tags we have no sample for fall back to the real oUF tag on your own character.
function ns.EvalTagString(fmt, d)
    return (tostring(fmt or ""):gsub("%[([^%[%]]-)%]", function(inner)
        local prefix, rest = inner:match("^(.-)%$>(.*)$")
        rest = rest or inner
        local name, suffix = rest:match("^(.-)<%$(.*)$")
        name = (name or rest):gsub("%b()", "")
        local val
        local fn = SIM_TAGS[name]
        if fn then
            local ok, r = pcall(fn, d)
            if ok then val = r end
        else
            local real = oUF.Tags and oUF.Tags.Methods and oUF.Tags.Methods[name]
            if type(real) == "function" then
                local ok, r = pcall(function() return format("%s", real("player", "player")) end)
                if ok then val = r end
            end
        end
        -- a secret value (the game hides some numbers) cannot be compared or joined by addon code: no sample then
        if oUF.NotSecretValue and not oUF:NotSecretValue(val) then return "" end   -- secret test first (0.12.1)
        if val == nil or val == "" then return "" end
        return (prefix or "") .. val .. (suffix or "")
    end))
end

-- class colour of the simulated unit, or nil (NPC)
function ns.SimClassColor(frame)
    local d = frame.fufSim or SimData(frame)
    if not d.class then return nil end
    local r, g, b = ClassRGB(d.class)
    return r and { r, g, b } or nil
end

-- ------------------------------------------------------------ build (style function)
-- ------------------------------------------------------------ elite / rare marker, pet XP bar (0.13.0)
local CLASSIF_ATLAS = { elite = "nameplates-icon-elite-gold", worldboss = "nameplates-icon-elite-gold",
                        rare = "nameplates-icon-elite-silver", rareelite = "nameplates-icon-elite-silver" }
-- outline colour: gold for elite and boss, silver for rare
local CLASSIF_RGB = { elite = { 1, 0.82, 0.2 }, worldboss = { 1, 0.82, 0.2 },
                      rare = { 0.78, 0.82, 0.88 }, rareelite = { 0.78, 0.82, 0.88 } }

-- the unit's classification ("elite", "rare", "rareelite", "worldboss", "normal"...); a sample in test mode
local function ClassifKind(frame)
    if Samples(frame) then return "elite" end
    local unit = UnitOf(frame)
    if unit and UnitExists(unit) then
        local cl = UnitClassification(unit)
        if oUF:NotSecretValue(cl) and cl then return cl end
    end
end

-- the dragon beside the frame (Show) and the coloured edge around it (Outline)
local function ClassifShow(frame)
    local c = frame.fufClassifCfg
    local kind = c and (c.enable or c.outline) and ClassifKind(frame) or nil
    local el, ol = frame.fufClassif, frame.fufRarityOutline
    if el then
        if c and c.enable and kind and CLASSIF_ATLAS[kind] then
            el:SetAtlas(CLASSIF_ATLAS[kind])
            el:Show()
        else
            el:Hide()
        end
    end
    if ol then
        local rgb = c and c.outline and kind and CLASSIF_RGB[kind]
        if rgb then
            EdgeColor(ol, rgb[1], rgb[2], rgb[3], 1)
            ol:Show()
        else
            ol:Hide()
        end
    end
end

local function BuildClassif(frame)
    local el = Indicator(frame)
    el:Hide()
    frame.fufClassif = el
    local ol = CreateFrame("Frame", nil, frame)
    -- placed around the border by ApplyFrame
    ol:SetFrameLevel(math.max(0, frame:GetFrameLevel() - 1))
    Edges(ol, "BACKGROUND", 2)
    ol:Hide()
    frame.fufRarityOutline = ol
    local ev = CreateFrame("Frame", nil, frame)
    for _, e in ipairs({ "PLAYER_TARGET_CHANGED", "PLAYER_FOCUS_CHANGED", "INSTANCE_ENCOUNTER_ENGAGE_UNIT",
                         "UNIT_CLASSIFICATION_CHANGED", "PLAYER_ENTERING_WORLD" }) do
        ev:RegisterEvent(e)
    end
    ev:SetScript("OnEvent", function(_, event, unit)
        if event == "UNIT_CLASSIFICATION_CHANGED" and unit ~= UnitOf(frame) then return end
        ClassifShow(frame)
    end)
end

-- read again with every full update of the frame: a frame with no events of its own (target of target) follows too
oUF:AddElement("FUFClassif", function(self) ClassifShow(self) end,
    function(self) return self.fufClassif and true end, function() end)

function ns.ApplyClassif(frame, c)
    local el = frame.fufClassif
    if not el then return end
    frame.fufClassifCfg = c
    if c and c.enable then
        el:ClearAllPoints()
        el:SetSize(c.size, c.size)
        el:SetPoint("CENTER", frame, c.point, c.x, c.y)
    end
    ClassifShow(frame)
end

-- hunter pet experience: a thin bar under the pet frame, or free on the screen (a mover in unlock mode)
local function BuildPetXP(frame)
    local xp = Bar(frame, frame:GetName() and (frame:GetName() .. "PetXP") or nil)
    xp:SetMinMaxValues(0, 1)
    xp:SetValue(0)
    xp:Hide()
    frame.fufPetXP = xp
    local ev = CreateFrame("Frame", nil, frame)
    for _, e in ipairs({ "UNIT_PET_EXPERIENCE", "PET_UI_UPDATE", "PLAYER_ENTERING_WORLD" }) do ev:RegisterEvent(e) end
    ev:SetScript("OnEvent", function() ns.UpdatePetXP(frame) end)
end

function ns.UpdatePetXP(frame)
    local xp, c = frame.fufPetXP, frame.fufPetXPCfg
    if not (xp and c and c.enable) then return end
    local cur, max
    if Samples(frame) then
        cur, max = 60, 100
    elseif UnitExists("pet") and GetPetExperience then
        local ok, a, b = pcall(GetPetExperience)
        if ok then cur, max = a, b end
    end
    if oUF:NotSecretValue(cur) and oUF:NotSecretValue(max) and cur and max and max > 0 then
        xp:SetMinMaxValues(0, max)
        xp:SetValue(cur)
        xp:Show()
    else
        xp:Hide()
    end
end

function ns.ApplyPetXP(frame, c)
    local xp = frame.fufPetXP
    if not xp then return end
    frame.fufPetXPCfg = c
    if not (c and c.enable) then xp:Hide(); return end
    local h = c.height or 3
    local w = (c.width and c.width > 0) and c.width or nil
    xp:ClearAllPoints()
    if c.onScreen and Floats(frame) then
        PlaceOnScreen(xp, c.screen or { "CENTER", 0, -220 }, frame.fufKey)
        xp:SetSize(w or frame:GetWidth(), h)
    else
        xp:SetPoint("TOPLEFT", frame, "BOTTOMLEFT", c.x or 0, c.y or -1)
        if w then
            xp:SetSize(w, h)
        else
            xp:SetPoint("TOPRIGHT", frame, "BOTTOMRIGHT", c.x or 0, c.y or -1)
            xp:SetHeight(h)
        end
    end
    local col = c.color or { 0.55, 0.35, 0.90 }
    xp:SetStatusBarColor(col[1], col[2], col[3])
    xp.bg:SetVertexColor(0.06, 0.06, 0.07, 0.8)
    ns.UpdatePetXP(frame)
end

-- ------------------------------------------------------------ threat number (0.18.0)
-- Your threat on the enemy, 100 % = it turns to you. The number can be secret: it only goes through the game's own
-- rounding, and is never compared.
local THREAT_UNITS = { target = true, focus = true, boss = true }
ns.THREAT_UNITS = THREAT_UNITS
local function ThreatPercent(unit)
    if not unit or not UnitExists(unit) or not (IsInGroup() or UnitExists("pet")) then return end
    local ok, _, status, pct = pcall(UnitDetailedThreatSituation, "player", unit)
    if not ok then return end
    if not oUF:NotSecretValue(pct) then
        if C_StringUtil and C_StringUtil.RoundToNearestString then return C_StringUtil.RoundToNearestString(pct), status end
        return
    end
    if not pct or pct <= 0 then return end
    return tostring(math.floor(pct + 0.5)), status
end
ns.ThreatPercent = ThreatPercent

local function ThreatTextUpdate(self)
    local fs, c = self.fufThreat, self.fufThreatCfg
    if not (fs and c and c.enable and THREAT_UNITS[self.fufKey]) then
        if fs then fs:Hide() end
        return
    end
    local text, status
    if Samples(self) then text, status = "87", 1 else text, status = ThreatPercent(UnitOf(self)) end
    if oUF:NotSecretValue(text) and not text then fs:Hide(); return end
    local col = oUF:NotSecretValue(status) and status and status > 0 and oUF.colors.threat[status]
    if col then fs:SetTextColor(col:GetRGB()) else fs:SetTextColor(1, 1, 1) end
    fs:SetFormattedText("%s%%", text)
    fs:Show()
end
local function BuildThreatText(frame)
    local fs = frame.fufOverlay:CreateFontString(nil, "OVERLAY")
    ns.SetFont(fs)
    fs:SetWordWrap(false)
    fs:Hide()
    frame.fufThreat = fs
end
oUF:AddElement("FUFThreatText", ThreatTextUpdate,
    function(self)
        if not self.fufThreat then return end
        if THREAT_UNITS[self.fufKey] and not self.fufIsPreview then
            self:RegisterEvent("UNIT_THREAT_LIST_UPDATE", ThreatTextUpdate)
            self:RegisterEvent("UNIT_THREAT_SITUATION_UPDATE", ThreatTextUpdate)
            self:RegisterEvent("GROUP_ROSTER_UPDATE", ThreatTextUpdate, true)
        end
        return true
    end,
    function(self)
        self:UnregisterEvent("UNIT_THREAT_LIST_UPDATE", ThreatTextUpdate)
        self:UnregisterEvent("UNIT_THREAT_SITUATION_UPDATE", ThreatTextUpdate)
        self:UnregisterEvent("GROUP_ROSTER_UPDATE", ThreatTextUpdate)
        self.fufThreat:Hide()
    end)
function ns.ApplyThreatText(frame, c)
    local fs = frame.fufThreat
    if not fs then return end
    frame.fufThreatCfg = c
    if c and c.enable then
        ns.SetFont(fs, c.size, "OUTLINE")
        fs:ClearAllPoints()
        fs:SetPoint("CENTER", frame, c.point, c.x, c.y)
    end
    ThreatTextUpdate(frame)
end

-- ------------------------------------------------------------ incoming heals and shields (0.18.0)
-- oUF's HealthPrediction: three bars that follow each other after the health fill (my heals, the others', shields).
-- The game computes and cuts the numbers (they can be secret); the bars are as long as the health bar and clipped to it.
local PREDICT = { "healingPlayer", "healingOther", "damageAbsorb" }
local function BuildPrediction(frame)
    if not (oUF.isModern and CreateUnitHealPredictionCalculator) then return end
    local health = frame.Health
    local clip = CreateFrame("Frame", nil, health)
    clip:SetAllPoints()
    clip:SetClipsChildren(true)
    clip:SetFrameLevel(health:GetFrameLevel())
    local el = { fufClip = clip, fufBars = {}, maxOverflow = 1 }
    for _, k in ipairs(PREDICT) do
        local b = CreateFrame("StatusBar", nil, clip)
        b:SetStatusBarTexture(WHITE)
        b:SetFrameLevel(health:GetFrameLevel())
        b:SetMinMaxValues(0, 1); b:SetValue(0)
        el.fufBars[k] = b
    end
    -- a shield larger than the missing health: a bright line at the full end of the bar
    local over = clip:CreateTexture(nil, "OVERLAY")
    over:SetTexture(WHITE)
    over:Hide()
    el.fufOver = over
    -- test and unlock mode: sample amounts
    el.PostUpdate = function(e)
        if Samples(frame) then ns.PredictionSample(frame) end
    end
    frame.HealthPrediction = el
end
function ns.PredictionSample(frame)
    local el = frame.HealthPrediction
    for k, v in pairs({ healingPlayer = 10, healingOther = 6, damageAbsorb = 10 }) do
        if el[k] then el[k]:SetMinMaxValues(0, 100); el[k]:SetValue(v); el[k]:Show() end
    end
    if el.overDamageAbsorbIndicator then el.overDamageAbsorbIndicator:SetAlpha(0) end
end
function ns.ApplyPrediction(frame, cfg)
    local el, c = frame.HealthPrediction, cfg.prediction
    if not el then return end
    local on = c and (c.heals or c.absorbs) and not frame.fufIsPreview
    SetElement(frame, "HealthPrediction", false)
    local bars, health = el.fufBars, frame.Health
    for _, k in ipairs(PREDICT) do bars[k]:Hide(); el[k] = nil end
    el.fufOver:Hide(); el.overDamageAbsorbIndicator = nil
    if not c or not (c.heals or c.absorbs) then return end
    if c.heals then el.healingPlayer, el.healingOther = bars.healingPlayer, bars.healingOther end
    if c.absorbs then
        el.damageAbsorb, el.overDamageAbsorbIndicator = bars.damageAbsorb, el.fufOver
        el.fufOver:SetAlpha(0); el.fufOver:Show()
    end
    local modes = Enum and Enum.UnitDamageAbsorbClampMode
    if modes then el.damageAbsorbClampMode = c.heals and modes.MissingHealth or modes.MissingHealthWithoutIncomingHeals end
    local vertical, reverse = cfg.health.vertical, cfg.health.reverse and true or false
    local color = { healingPlayer = c.myColor, healingOther = c.otherColor, damageAbsorb = c.absorbColor }
    local from = health:GetStatusBarTexture()
    for _, k in ipairs(PREDICT) do
        local b = el[k]
        if b then
            local col = color[k]
            b:SetStatusBarTexture(ns.Texture())
            b:SetStatusBarColor(col[1], col[2], col[3], col[4] or 1)
            b:SetOrientation(vertical and "VERTICAL" or "HORIZONTAL")
            b:SetReverseFill(reverse)
            b:ClearAllPoints()
            if vertical then
                local a, z = reverse and "TOP" or "BOTTOM", reverse and "BOTTOM" or "TOP"
                b:SetPoint(a .. "LEFT", from, z .. "LEFT"); b:SetPoint(a .. "RIGHT", from, z .. "RIGHT")
                b:SetHeight(math.max(1, cfg.height))
            else
                local a, z = reverse and "RIGHT" or "LEFT", reverse and "LEFT" or "RIGHT"
                b:SetPoint("TOP" .. a, from, "TOP" .. z); b:SetPoint("BOTTOM" .. a, from, "BOTTOM" .. z)
                b:SetWidth(math.max(1, cfg.width))
            end
            from = b:GetStatusBarTexture()
        end
    end
    local o, col = el.fufOver, c.absorbColor
    o:SetVertexColor(col[1], col[2], col[3], 1)
    o:ClearAllPoints()
    if vertical then
        local z = reverse and "BOTTOM" or "TOP"
        o:SetPoint(z .. "LEFT"); o:SetPoint(z .. "RIGHT"); o:SetHeight(3)
    else
        local z = reverse and "LEFT" or "RIGHT"
        o:SetPoint("TOP" .. z); o:SetPoint("BOTTOM" .. z); o:SetWidth(3)
    end
    el.isHoriz, el.size = nil, nil       -- oUF measures the health bar again
    if on then SetElement(frame, "HealthPrediction", true) else ns.PredictionSample(frame) end
end

local function Style(frame, unit)
    frame:RegisterForClicks("AnyUp")
    -- 06/12 (EllesmereUI): up-only secure buttons must say so, or "cast on key down" makes them act on a press
    -- they never receive
    if not InCombatLockdown() then frame:SetAttribute("useOnKeyDown", false) end
    if ns.IsSpawningPreview and ns.IsSpawningPreview() then frame.fufIsPreview = true end
    -- HookScript: group frames use the secure enter/leave handlers of their header
    -- unit tooltip on mouse-over (own handler: the Blizzard one is not there on every client)
    frame:HookScript("OnEnter", function(self)
        local unit = UnitOf(self)
        if not unit or (GameTooltip.IsForbidden and GameTooltip:IsForbidden()) then return end
        -- the unit frame is a secure button: the tooltip's owner is an unprotected frame (UIParent)
        if GameTooltip_SetDefaultAnchor then GameTooltip_SetDefaultAnchor(GameTooltip, UIParent) else GameTooltip:SetOwner(UIParent, "ANCHOR_BOTTOMRIGHT") end
        pcall(GameTooltip.SetUnit, GameTooltip, unit)
        GameTooltip:Show()
        self.fufTooltip = true
    end)
    frame:HookScript("OnLeave", function(self)
        if self.fufTooltip then self.fufTooltip = nil; GameTooltip:Hide() end
    end)

    local key = frame.fufKey or (unit and unit:gsub("%d+$", ""):gsub("^party.*", "party"):gsub("^raid.*", "raid"):gsub("^boss.*", "boss"))
    if frame:GetParent() and frame:GetParent().fufKey then key = frame:GetParent().fufKey; frame.fufTier = frame:GetParent().fufTier end
    frame.fufKey = key

    frame.colors = setmetatable({ health = oUF:CreateColor(0.2, 0.2, 0.2) }, { __index = oUF.colors })

    frame.fufBg = frame:CreateTexture(nil, "BACKGROUND", nil, -7)
    frame.fufBg:SetAllPoints()
    frame.fufBg:SetTexture(WHITE)
    Edges(frame, "BORDER", 1)

    -- threat: a 2px coloured outline around the frame (only the outline, the inside stays untouched)
    local threat = CreateFrame("Frame", nil, frame)
    threat:SetPoint("TOPLEFT", -1, 1)
    threat:SetPoint("BOTTOMRIGHT", 1, -1)
    threat:SetFrameLevel(math.max(0, frame:GetFrameLevel() - 1))
    Edges(threat, "BORDER", 2)          -- over the elite / rare outline, which has the same place
    threat.SetVertexColor = function(self, r, g, b) EdgeColor(self, r, g, b, 1) end
    threat:Hide()
    -- 0.18.0: on an enemy, "threat" is yours on it: asked without you, the game has no answer. In a group or with a
    -- pet only: alone, everything you fight is on you.
    threat.PreUpdate = function(el, u)
        el.feedbackUnit = nil
        if not ns.ZONE_TWO_SIDED[key] or not u or not UnitExists(u) then return end
        local ok, foe = pcall(UnitCanAttack, "player", u)
        if ok and oUF:NotSecretValue(foe) and foe and (IsInGroup() or UnitExists("pet")) then el.feedbackUnit = "player" end
    end
    frame.ThreatIndicator = threat

    local health = Bar(frame)
    health.colorDisconnected = true
    health.colorHealth = true
    frame.Health = health
    BuildPrediction(frame)

    local power = Bar(frame)
    power.frequentUpdates = true
    -- the game only sends power events on server ticks; reading it ~20 times a second shows regen as it happens
    -- attached by ApplyFrame only while the bar is live (see fufLive there)
    power.fufTick = function(self, elapsed)
        self.fufT = (self.fufT or 0) + elapsed
        if self.fufT < 0.05 then return end
        self.fufT = 0
        local owner = self.__owner
        if self.ForceUpdate and owner and UnitOf(owner) then
            self:ForceUpdate()
            for _, fs in ipairs(owner.fufPowerTexts or {}) do
                if fs:IsShown() and fs.UpdateTag then fs:UpdateTag() end
            end
        end
    end
    frame.Power = power

    local ph = CreateFrame("Frame", nil, frame)
    ph:SetFrameLevel(frame:GetFrameLevel() + 1)
    ph.bg = ph:CreateTexture(nil, "BACKGROUND", nil, -7)
    ph.bg:SetAllPoints()
    ph.bg:SetTexture(WHITE)
    Edges(ph, "BORDER", 1)
    ph:Hide()
    local model = CreateFrame("PlayerModel", nil, ph)
    model:SetAllPoints()
    model:Hide()
    local tex = ph:CreateTexture(nil, "ARTWORK")
    tex:SetAllPoints()
    tex:Hide()
    -- 3D: oUF resets zoom and camera on every unit change, so our settings are re-applied after it
    model.PostUpdate = function(el) ns.ApplyModel(el) end
    -- 2D portraits: crop the round frame; class icons come from an atlas and keep their own coords
    tex.PostUpdate = function(el) if not el.useClassBase then el:SetTexCoord(0.15, 0.85, 0.15, 0.85) end end
    frame.fufPortraitHolder, frame.fufPortraitModel, frame.fufPortraitTex = ph, model, tex
    frame.Portrait = model

    local overlay = CreateFrame("Frame", nil, frame)
    overlay:SetAllPoints()
    overlay:SetFrameLevel(frame:GetFrameLevel() + 6)
    frame.fufOverlay = overlay

    frame.fufTexts = {}
    for _, k in ipairs({ "name", "health", "power", "level" }) do ns.TextString(frame, k) end

    BuildAuras(frame, "Buffs")
    BuildAuras(frame, "Debuffs")
    BuildCastbar(frame)
    if key == "player" then BuildClassPower(frame) end

    frame.RaidTargetIndicator = Indicator(frame)
    frame.LeaderIndicator = Indicator(frame)
    frame.GroupRoleIndicator = Indicator(frame)
    frame.ReadyCheckIndicator = Indicator(frame)
    if key == "player" then
        frame.CombatIndicator = Indicator(frame)
        frame.RestingIndicator = Indicator(frame)
    end
    frame.PvPIndicator = Indicator(frame)
    BuildClassif(frame)
    BuildThreatText(frame)
    if key == "pet" then BuildPetXP(frame) end
    frame.Range = { insideAlpha = 1, outsideAlpha = 0.45 }

    ns.RegisterFrame(frame)
    -- settings are applied once oUF has finished setting the frame up (see below)
end

-- ------------------------------------------------------------ texts
function ns.TextString(frame, key)
    local fs = frame.fufTexts[key]
    if not fs then
        fs = frame.fufOverlay:CreateFontString(nil, "OVERLAY")
        ns.SetFont(fs) -- a FontString needs a font before any SetText
        fs:SetWordWrap(false)
        frame.fufTexts[key] = fs
    end
    return fs
end

local function ApplyText(frame, fs, t)
    if t and t.enable and t.format and t.format ~= "" then
        ns.SetFont(fs, t.size, t.outline, t.font)
        local target = (t.attach == "POWER" and frame.Power:IsShown() and frame.Power) or (t.attach == "FRAME" and frame) or frame.Health
        fs:ClearAllPoints()
        t.point = t.point or "CENTER"
        fs:SetPoint(t.point, target, t.point, t.x or 0, t.y or 0)
        local j = t.point:find("LEFT") and "LEFT" or (t.point:find("RIGHT") and "RIGHT" or "CENTER")
        fs:SetJustifyH(j)
        fs:SetWidth((t.width and t.width > 0) and t.width or 0)
        local mode = t.colorMode or (t.useColor and "CUSTOM" or "TAGS")
        local c = (mode == "CUSTOM" and t.color) or { 1, 1, 1 }
        fs:SetTextColor(c[1], c[2], c[3])
        local fmt = t.format
        if mode == "CLASS" then fmt = "[raidcolor]" .. fmt .. "|r"
        elseif mode == "POWER" then fmt = "[powercolor]" .. fmt .. "|r" end
        if frame.fufIsPreview then
            -- the options preview shows sample values: no tag, the text is computed from the sample data
            if fs.fufFormat then frame:Untag(fs); fs.fufFormat = nil end
            fs:SetText(ns.EvalTagString(fmt, SimData(frame)))
            fs:Show()
            return
        end
        if fs.fufFormat ~= fmt then frame:Tag(fs, fmt); fs.fufFormat = fmt end
        if fmt:find("pp") or fmt:find("mana") or fmt:find("power") then
            frame.fufPowerTexts = frame.fufPowerTexts or {}
            local found
            for _, x in ipairs(frame.fufPowerTexts) do if x == fs then found = true end end
            if not found then table.insert(frame.fufPowerTexts, fs) end
        end
        fs:Show()
        if fs.UpdateTag then fs:UpdateTag() end
    else
        if fs.fufFormat then frame:Untag(fs); fs.fufFormat = nil end
        fs:Hide()
    end
end

local function ApplyTexts(frame, cfg)
    local used = {}
    for _, k in ipairs({ "name", "health", "power", "level" }) do
        ApplyText(frame, ns.TextString(frame, k), cfg.texts[k]); used[k] = true
    end
    for _, t in ipairs(cfg.texts.custom or {}) do
        local key = "c:" .. tostring(t.id)
        ApplyText(frame, ns.TextString(frame, key), t); used[key] = true
    end
    for key, fs in pairs(frame.fufTexts) do
        if not used[key] then ApplyText(frame, fs, nil) end -- deleted custom text
    end
end

-- ------------------------------------------------------------ 3D portrait camera
-- zoom: 0 = whole body, 1 = face. distance: camera distance (1 = default).
-- modelX/modelY move the camera view, rotation turns the model (degrees).
function ns.ApplyModel(model)
    local frame = model.__owner or model:GetParent():GetParent()
    local cfg = frame and frame.fufKey and ns.FrameCfg(frame)
    if not cfg then return end
    local p = cfg.portrait
    if model.state == false then return end -- question mark model: leave it alone
    model:SetPortraitZoom(p.zoom or 1)
    model:SetCamDistanceScale(p.distance or 1)
    if model.SetViewTranslation then model:SetViewTranslation((p.modelX or 0) * 100, (p.modelY or 0) * 100) end
    model:SetRotation(math.rad(p.rotation or 0))
    if model.SetDesaturation then model:SetDesaturation(p.desaturate or 0) end
    if model.SetPaused then model:SetPaused(p.paused and true or false) end
    if model.SetModelAlpha then model:SetModelAlpha(p.side == "OVERLAY" and (p.alpha or 0.35) or 1) end
end

-- ------------------------------------------------------------ apply settings to one frame
-- sample icons shown in test mode / unlock mode, so indicators can be placed without a group
local PREVIEW = {
    RaidTargetIndicator = { "Interface\\TargetingFrame\\UI-RaidTargetingIcons", 0.75, 1, 0.25, 0.5 },   -- skull
    LeaderIndicator     = { "Interface\\GroupFrame\\UI-Group-LeaderIcon", 0, 1, 0, 1 },
    GroupRoleIndicator  = { "Interface\\LFGFrame\\UI-LFG-ICON-PORTRAITROLES", 0, 19 / 64, 22 / 64, 41 / 64 },   -- tank
    ReadyCheckIndicator = { "Interface\\RaidFrame\\ReadyCheck-Ready", 0, 1, 0, 1 },
    CombatIndicator     = { "Interface\\CharacterFrame\\UI-StateIcon", 0.5, 1, 0, 0.49 },
    RestingIndicator    = { "Interface\\CharacterFrame\\UI-StateIcon", 0, 0.5, 0, 0.421875 },
    PvPIndicator        = { "Interface\\TargetingFrame\\UI-PVP-FFA", 0, 1, 0, 1 },
}
local function PlaceIndicator(frame, el, name, c, enabledFor)
    if not el then return end
    local on = c and c.enable and (enabledFor == nil or enabledFor)
    if on then
        el:ClearAllPoints()
        el:SetSize(c.size, c.size)
        el:SetPoint("CENTER", frame, c.point, c.x, c.y)
    end
    local preview = on and Samples(frame)
    if preview and PREVIEW[name] then
        -- the element would hide the icon (no group, no ready check...): turn it off and show a sample
        SetElement(frame, name, false)
        local t = PREVIEW[name]
        el:SetTexture(t[1])
        el:SetTexCoord(t[2], t[3], t[4], t[5])
        el.fufPreview = true
        el:Show()
        return
    end
    if el.fufPreview then
        -- back to the real element: give it back its default look
        el.fufPreview = nil
        local t = PREVIEW[name]
        if t then el:SetTexture(t[1]); el:SetTexCoord(t[2], t[3], t[4], t[5]) end
        el:Hide()
    end
    SetElement(frame, name, on and true or false)
    if not on then el:Hide() end
end

-- ------------------------------------------------------------ options preview: draw the sample state
-- Every live oUF element is switched off on the preview frame (they would show the real player and overwrite
-- the sample values), then bars, portrait, combo points and threat are drawn by hand.
local LIVE_ELEMENTS = { "Health", "Power", "Portrait", "ClassPower", "Castbar", "ThreatIndicator", "Range", "FUFAuraContainers",
    "RaidTargetIndicator", "LeaderIndicator", "GroupRoleIndicator", "ReadyCheckIndicator", "CombatIndicator", "RestingIndicator",
    "HealthPrediction", "FUFThreatText" }
local CLASS_ICONS = "Interface\\TargetingFrame\\UI-Classes-Circles"

local function ApplyPreviewSim(frame, cfg)
    local d = SimData(frame)
    frame.fufSim = d
    for _, name in ipairs(LIVE_ELEMENTS) do
        if frame:IsElementEnabled(name) then frame:DisableElement(name) end
    end
    local hc, pc = cfg.health, cfg.power

    -- health: 65 %, coloured like oUF would (tapped, class, reaction, then the custom colour)
    local health = frame.Health
    local r, g, b
    if d.type == "TAPPED" and hc.colorTapped then r, g, b = 0.6, 0.6, 0.6
    elseif d.isPlayer and hc.colorClass then r, g, b = ClassRGB(d.class)
    elseif hc.colorReaction then r, g, b = ReactionRGB(d.type) end
    if not r then r, g, b = hc.color[1], hc.color[2], hc.color[3] end
    health:SetMinMaxValues(0, d.hpMax)
    health:SetValue(d.hp)
    health:SetStatusBarColor(r, g, b)
    ns.BarBackground(health, "player", nil, r, g, b)
    health:Show()

    -- power: 40 %
    local power = frame.Power
    if pc.enable and (pc.height or 0) > 0 then
        local pr, pg, pb
        if pc.colorPower then pr, pg, pb = PowerRGB(d.powerToken)
        elseif pc.colorClass and d.class then pr, pg, pb = ClassRGB(d.class) end
        if not pr then pr, pg, pb = pc.color[1], pc.color[2], pc.color[3] end
        power:SetMinMaxValues(0, d.ppMax)
        power:SetValue(d.pp)
        power:SetStatusBarColor(pr, pg, pb)
        ns.BarBackground(power, "player", nil, pr, pg, pb)
        power:Show()
    else
        power:Hide()
    end

    -- portrait: the 3D model of your character, or the class icon / your portrait for the flat styles
    local p = cfg.portrait
    if p.enable then
        local want = frame.Portrait
        want:Show()
        if want == frame.fufPortraitModel then
            pcall(want.SetUnit, want, "player")
            ns.ApplyModel(want)
        else
            local done = false
            if p.style ~= "class" and SetPortraitTexture then done = pcall(SetPortraitTexture, want, "player") end
            if p.style == "class" or not done then
                local tc = CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[d.userClass]
                want:SetTexture(CLASS_ICONS)
                if tc then want:SetTexCoord(tc[1], tc[2], tc[3], tc[4]) else want:SetTexCoord(0, 1, 0, 1) end
            end
        end
    end

    -- combo points: 3 of 5, written again when their look changes
    local cp = frame.ClassPower
    if cp then
        local c = ns.Unit("player").classPower
        local key = frame.fufKey
        local wanted = key == "player" or (key == "target" and not c.onScreen and (c.where or "TARGET_TOP"):find("TARGET"))
        if c and c.enable and wanted then
            cp.fufHolder:Show()
            local sig = table.concat({ tostring(c.style), tostring(c.animate), tostring(c.animSpeed), tostring(c.size), tostring(c.thickness),
                tostring(c.line), tostring(c.irregular), tostring(c.tallyGap), tostring(c.newShapes) }, "|")
            ns.ComboSample(cp, c, cp.fufPreviewSig ~= sig and c.animate)
            cp.fufPreviewSig = sig
        else
            cp.fufHolder:Hide()
        end
    end

    -- pet happiness: a sample icon (pet card)
    if ns.HappinessPreview then ns.HappinessPreview(frame, cfg) end

    -- threat: a sample outline
    local threat = frame.ThreatIndicator
    if cfg.threat.enable then
        EdgeColor(threat, 1, 0.55, 0, 1)
        EdgesShown(threat, true)
        threat:Show()
    else
        threat:Hide()
    end
    frame:SetAlpha(1)
end

-- 0.12.1: the game's own player cast bar is hidden while our player cast bar is on ("Hide game frames"): by alpha
-- only, kept at 0 through a SetAlpha hook (it fades itself in and out); oUF only hides the player frame
local nativeCastHidden = {}
function ns.HideNativeCastbar(hide)
    for _, n in ipairs({ "PlayerCastingBarFrame", "CastingBarFrame" }) do
        local f = _G[n]
        if f and f.SetAlpha then
            if nativeCastHidden[f] == nil then
                hooksecurefunc(f, "SetAlpha", function(self, a)
                    if nativeCastHidden[self] and a ~= 0 then self:SetAlpha(0) end
                end)
            end
            -- as ElvUI does for the game's cast bar: no events (its interrupt fade played an alpha animation over
            -- our alpha 0) and hidden; given back only by a /reload
            if hide and not nativeCastHidden[f] then
                if f.UnregisterAllEvents then f:UnregisterAllEvents() end
                if f.Hide then f:Hide() end
            elseif not hide and nativeCastHidden[f] then
                ns.Print("the game's cast bar comes back after a /reload.")
            end
            nativeCastHidden[f] = hide and true or false
            f:SetAlpha(hide and 0 or 1)
        end
    end
end
function ns.ApplyFrame(frame)
    local key = frame.fufKey
    local cfg = ns.FrameCfg(frame)       -- a raid frame follows its display (Raid 10, 20 or 40)
    local g = ns.Global()
    if not cfg then return end
    if key == "player" and frame ~= ns.previewFrame then
        ns.HideNativeCastbar((g and g.hideBlizzard ~= false) and not (g and g.keepBlizzardCast) and cfg.enable ~= false and cfg.castbar and cfg.castbar.enable and true or false)
    end

    if not InCombatLockdown() then frame:SetSize(cfg.width, cfg.height) end

    -- background / border
    frame.fufBg:SetVertexColor(unpack(g.bgColor))
    local fb = ApplyBorder(frame, cfg.border, g.border)
    -- threat outline sits just outside the frame border
    frame.ThreatIndicator:ClearAllPoints()
    frame.ThreatIndicator:SetPoint("TOPLEFT", -fb, fb)
    frame.ThreatIndicator:SetPoint("BOTTOMRIGHT", fb, -fb)
    frame.fufRarityOutline:ClearAllPoints()
    frame.fufRarityOutline:SetPoint("TOPLEFT", -fb, fb)
    frame.fufRarityOutline:SetPoint("BOTTOMRIGHT", fb, -fb)

    -- geometry ----------------------------------------------------------
    -- The frame is a box: portrait (left/right) and power bar (any side) take
    -- room inside it, the health bar fills the rest. Nothing overlaps.
    local W, H = cfg.width, cfg.height
    local p = cfg.portrait
    local pc = cfg.power
    local inside = p.enable and (p.side == "LEFT" or p.side == "RIGHT")
    local pw = inside and ((p.width and p.width > 0) and p.width or H) or 0
    local L = (inside and p.side == "LEFT") and (pw + 1) or 0
    local R = (inside and p.side == "RIGHT") and (pw + 1) or 0
    local T, B = 0, 0
    local det = pc.enable and (pc.detach or "NONE") or "NONE"
    if det == "SCREEN" and not Floats(frame) then det = "FRAME" end
    local thick = (pc.enable and det == "NONE") and pc.height or 0   -- room taken inside the frame
    local pos = pc.position or "BOTTOM"

    local power = frame.Power
    power.fufLive = (SINGLE[key] and pc.enable and not frame.fufIsPreview) and true or nil
    power:SetScript("OnUpdate", power.fufLive and power.fufTick or nil)   -- no per-frame work for a bar that is not live
    power:ClearAllPoints()
    if pc.enable and det ~= "NONE" then
        -- detached: own box, own size, own border
        local pwW = (pc.detW and pc.detW > 0) and pc.detW or W
        local pwH = (pc.detH and pc.detH > 0) and pc.detH or (pc.height or 8)
        power:SetSize(pwW, pwH)
        if det == "SCREEN" then
            PlaceOnScreen(power, pc.screen or { "CENTER", 0, -200 }, key)
        else
            local a = pc.detAnchor or "BOTTOM"
            local opposite = ({ LEFT = "RIGHT", RIGHT = "LEFT", TOP = "BOTTOM", BOTTOM = "TOP" })[a] or "TOP"
            power:SetPoint(opposite, frame, a, pc.detX or 0, pc.detY or 0)
        end
        power:SetOrientation(pwH > pwW and "VERTICAL" or "HORIZONTAL")
        ApplyBorder(power, pc.border, g.border)
    elseif power.fufEdges then
        EdgesShown(power, false)
    end
    if thick > 0 then
        local gap = pc.gap or 0
        if pos == "BOTTOM" then
            power:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", L, 0)
            power:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -R, 0)
            power:SetHeight(thick)
            B = thick + gap
        elseif pos == "TOP" then
            power:SetPoint("TOPLEFT", frame, "TOPLEFT", L, 0)
            power:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -R, 0)
            power:SetHeight(thick)
            T = thick + gap
        elseif pos == "LEFT" then
            power:SetPoint("TOPLEFT", frame, "TOPLEFT", L, 0)
            power:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", L, 0)
            power:SetWidth(thick)
            L = L + thick + gap
        else -- RIGHT
            power:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -R, 0)
            power:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -R, 0)
            power:SetWidth(thick)
            R = R + thick + gap
        end
        power:SetOrientation((pos == "LEFT" or pos == "RIGHT") and "VERTICAL" or "HORIZONTAL")
    end

    local health = frame.Health
    health:ClearAllPoints()
    health:SetPoint("TOPLEFT", frame, "TOPLEFT", L, -T)
    health:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -R, B)
    health:SetStatusBarTexture(ns.Texture())
    health.bg:SetTexture(ns.Texture(g.bgTexture))
    health:SetOrientation(cfg.health.vertical and "VERTICAL" or "HORIZONTAL")
    health:SetReverseFill(cfg.health.reverse and true or false)
    local hc = cfg.health
    health.colorClass = hc.colorClass
    health.colorClassPet = false
    health.colorReaction = hc.colorReaction
    health.colorTapping = hc.colorTapped
    frame.colors.health = oUF:CreateColor(hc.color[1], hc.color[2], hc.color[3])
    health.fufBgMode, health.fufBgColor, health.fufBgMult = hc.bgMode, hc.bgColor, hc.bgMult
    health.PostUpdateColor = ns.BarBackground
    ns.BarBackground(health)
    health:SetAlpha(cfg.barAlpha or 1)
    power:SetAlpha(cfg.barAlpha or 1)
    -- opacity of the health fill only (the background under it keeps its own colour and alpha)
    local htex = health:GetStatusBarTexture()
    if htex then htex:SetAlpha(hc.fillAlpha or 1) end
    ns.ApplyPrediction(frame, cfg)
    -- own mana colour (General settings), other power types keep the oUF colours
    local mc = g.manaColor
    if type(mc) == "table" then
        local col = oUF:CreateColor(mc[1] or 0, mc[2] or 0, mc[3] or 1)
        frame.colors.power = setmetatable({ MANA = col, [0] = col }, { __index = oUF.colors.power })
    else
        frame.colors.power = nil
    end

    if pc.enable and (pc.height or 0) > 0 then
        power:SetStatusBarTexture(ns.Texture())
        power.__texture = power:GetStatusBarTexture() and power:GetStatusBarTexture():GetTexture() or power.__texture
        power.bg:SetTexture(ns.Texture(g.bgTexture))
        power.colorPower = pc.colorPower
        power.colorClass = pc.colorClass
        power.colorDisconnected = true
        local custom = not pc.colorPower and not pc.colorClass
        power.fufCustom = custom and pc.color or nil
        if custom then power:SetStatusBarColor(pc.color[1], pc.color[2], pc.color[3]) end
        power.fufBgMode, power.fufBgColor, power.fufBgMult = pc.bgMode, pc.bgColor, pc.bgMult
        power.PostUpdateColor = ns.BarBackground
        ns.BarBackground(power)
        power:Show()
        SetElement(frame, "Power", true)
    else
        SetElement(frame, "Power", false)
        power:Hide()
    end

    -- portrait --------------------------------------------------------------
    local holder, model, tex = frame.fufPortraitHolder, frame.fufPortraitModel, frame.fufPortraitTex
    local want = (p.style == "3D") and model or tex
    if frame.Portrait ~= want or not p.enable then
        SetElement(frame, "Portrait", false)
        model:Hide(); tex:Hide()
        frame.Portrait = want
    end
    if p.enable then
        holder:ClearAllPoints()
        local overlay = (p.side == "OVERLAY")
        if p.side == "LEFT" then
            holder:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
            holder:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 0, 0)
            holder:SetWidth(pw)
        elseif p.side == "RIGHT" then
            holder:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, 0)
            holder:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, 0)
            holder:SetWidth(pw)
        elseif overlay then
            holder:SetAllPoints(health)
        else -- DETACHED: own square next to the frame
            local size = (p.size and p.size > 0) and p.size or H
            local a = p.anchor or "LEFT"
            local opposite = ({ LEFT = "RIGHT", RIGHT = "LEFT", TOP = "BOTTOM", BOTTOM = "TOP" })[a] or "RIGHT"
            holder:SetSize(size, (p.detHeight and p.detHeight > 0) and p.detHeight or size)
            holder:SetPoint(opposite, frame, a, p.x or 0, p.y or 0)
        end
        holder:SetFrameLevel(health:GetFrameLevel() + (overlay and 1 or 0))
        holder:SetAlpha(overlay and (p.alpha or 0.35) or 1)
        local showBg = (not overlay) and p.background ~= false
        holder.bg:SetShown(showBg)
        local bc = p.bgColor or g.bgColor
        holder.bg:SetVertexColor(bc[1], bc[2], bc[3], bc[4] or 1)
        -- General: a detached portrait gets a border like the frame; inside the frame it shares the frame border
        if overlay then EdgesShown(holder, false)
        else ApplyBorder(holder, p.border, p.side == "DETACHED" and g.border) end
        holder:Show()
        -- style switches must force a refresh (the element only redraws when the unit changes)
        tex.useClassBase = (p.style == "class") or nil
        want.guid, want.state = nil, nil
        SetElement(frame, "Portrait", true)
        want:Show()
        if want == model then ns.ApplyModel(model) end
    else
        holder:Hide()
    end

    -- texts
    ApplyTexts(frame, cfg)

    -- auras / castbar / class power
    local zones = ZonesOn(cfg)
    ApplyAuras(frame, "Buffs", cfg.buffs, nil, zones)
    ApplyAuras(frame, "Debuffs", cfg.debuffs, frame.Buffs, zones)
    if USE_CONTAINERS then ApplyZones(frame, cfg); ApplyClassBuffs(frame, cfg) end
    ApplyCastbar(frame, cfg.castbar, cfg)
    if frame.ClassPower then
        -- the options preview of the target card shows your combo points when they sit on the target frame
        local cpc = cfg.classPower
        if frame.fufIsPreview and key ~= "player" then cpc = ns.Unit("player").classPower end
        ApplyClassPower(frame, cpc, cfg)
    end

    -- indicators
    PlaceIndicator(frame, frame.RaidTargetIndicator, "RaidTargetIndicator", cfg.raidIcon)
    PlaceIndicator(frame, frame.LeaderIndicator, "LeaderIndicator", cfg.leader)
    PlaceIndicator(frame, frame.GroupRoleIndicator, "GroupRoleIndicator", cfg.role)
    -- option: tank and healer icons only (no icon for damage dealers)
    frame.GroupRoleIndicator.fufNoDamager = (cfg.role and cfg.role.noDamager) or nil
    frame.GroupRoleIndicator.PostUpdate = function(el, role)
        if el.fufNoDamager and oUF:NotSecretValue(role) and role == "DAMAGER" then el:Hide() end
    end
    PlaceIndicator(frame, frame.ReadyCheckIndicator, "ReadyCheckIndicator", cfg.readyCheck)
    PlaceIndicator(frame, frame.CombatIndicator, "CombatIndicator", cfg.combat)
    PlaceIndicator(frame, frame.RestingIndicator, "RestingIndicator", cfg.resting)
    PlaceIndicator(frame, frame.PvPIndicator, "PvPIndicator", cfg.pvp)
    ns.ApplyClassif(frame, cfg.classif)
    ns.ApplyThreatText(frame, cfg.threatText)
    if key == "pet" and not frame.fufIsPreview and ns.ApplyHappiness then ns.ApplyHappiness(frame) end
    if frame.fufPetXP then ns.ApplyPetXP(frame, cfg.petXP) end

    SetElement(frame, "ThreatIndicator", cfg.threat.enable)
    if not cfg.threat.enable then frame.ThreatIndicator:Hide() end

    frame.Range.outsideAlpha = cfg.range.alpha
    -- The game only reports range for party/raid members (UnitInRange); for a target,
    -- focus or boss it always answers "out of range", which faded those frames.
    local groupFrame = (key == "party" or key == "raid") and not frame.fufIsPreview
    SetElement(frame, "Range", cfg.range.enable and groupFrame)
    if not (cfg.range.enable and groupFrame) then frame:SetAlpha(1) end

    -- test mode: show sample auras
    local test = ns.IsTestMode and ns.IsTestMode()
    if not USE_CONTAINERS then
        frame.Buffs.forceShow = test or nil
        frame.Debuffs.forceShow = test or nil
    end

    if frame.fufIsPreview then
        ApplyPreviewSim(frame, cfg)     -- sample state, no live unit
        return
    end
    if UnitOf(frame) then
        frame:UpdateAllElements("ElvUI_UpdateAllElements")
    end
end

-- oUF enables every element after the style function; apply our settings
-- (sizes, enabled/disabled elements, tags) right after that.
oUF:RegisterInitCallback(function(frame)
    if frame.fufKey and ns.GetDB() then ns.Safe("apply " .. frame.fufKey, ns.ApplyFrame, frame) end
end)

oUF:RegisterStyle("FreeUnitFrames", Style)
oUF:SetActiveStyle("FreeUnitFrames")
