-- FreeUnitFrames - spawning, positions, movers, test mode

local ADDON, ns = ...

-- ------------------------------------------------------------ which group display for how many players (0.18.0)
-- Four displays: Party, Raid 10, Raid 20, Raid 40. Each one has the number of players it starts from; the one with the
-- highest number the group reaches is shown. The three raid displays share the look of the Raid card (texts, auras,
-- colours...). Each can have its own size, spacing, layout and place: what it does not have, it takes from the card.
--   units.raid.tiers = { raid10 = { enable, from, width, height, pos, group = { spacing, growth... } }, raid20, raid40 }
-- Displays that follow each other with the same settings are one and the same header (below): somebody who changes
-- nothing keeps the single raid header there was before.
do
ns.TIERS = { "raid10", "raid20", "raid40" }
ns.IS_TIER = { raid10 = true, raid20 = true, raid40 = true }
ns.UNIT_LABEL.raid10, ns.UNIT_LABEL.raid20, ns.UNIT_LABEL.raid40 = "Raid 10", "Raid 20", "Raid 40"

function ns.TierDefaults(first)
    return { raid10 = { enable = true, from = first or 6, group = {} }, raid20 = { enable = true, from = 11, group = {} },
             raid40 = { enable = true, from = 21, group = {} } }
end

-- ------------------------------------------------------------ settings of one display
-- Read and written like the settings of a unit. A value equal to the card's is not kept: it follows the card.
local function Raw(tier)
    local raid = ns.Unit("raid")
    local t = raid and raid.tiers and raid.tiers[tier]
    return t, raid
end
local OWN = { from = true, pos = true }
ns.TierCfg = {}
for _, tier in ipairs(ns.TIERS) do
    local group = setmetatable({}, {
        __index = function(_, k)
            local t, raid = Raw(tier)
            if not t then return end
            local v = t.group and t.group[k]
            if v == nil then v = raid.group[k] end
            return v
        end,
        __newindex = function(_, k, v)
            local t, raid = Raw(tier)
            if not t then return end
            t.group = t.group or {}
            if v == raid.group[k] then v = nil end
            t.group[k] = v
        end,
    })
    ns.TierCfg[tier] = setmetatable({}, {
        __index = function(_, k)
            local t, raid = Raw(tier)
            if not t then return end
            if k == "group" then return group end
            if k == "enable" then return (raid.enable and t.enable) and true or false end
            if k == "attachTo" or k == "attachPos" then return nil end      -- its own place is on the screen
            local v = t[k]
            if v == nil then v = raid[k] end
            return v
        end,
        __newindex = function(_, k, v)
            local t, raid = Raw(tier)
            if not t or k == "group" then return end
            if k == "enable" then
                if v and not raid.enable then       -- the card was off: only this display comes back
                    raid.enable = true
                    for _, o in ipairs(ns.TIERS) do raid.tiers[o].enable = false end
                end
            elseif not OWN[k] and v == raid[k] then v = nil end
            t[k] = v
        end,
    })
end
function ns.TierOwnPlace(tier)
    local t = Raw(tier)
    return t and type(t.pos) == "table" or false
end
-- the settings a real frame follows
function ns.FrameCfg(frame)
    return frame.fufTier and ns.TierCfg[frame.fufTier] or ns.Unit(frame.fufKey)
end

-- ------------------------------------------------------------ number of players a display starts from
function ns.DisplayFrom(key)
    if key == "party" then
        local g = ns.Unit("party").group
        return g.showSolo and 1 or math.max(2, tonumber(g.from) or 2)
    end
    local t = Raw(key)
    return t and tonumber(t.from) or 40
end
function ns.SetDisplayFrom(key, n)
    n = math.max(1, math.min(40, math.floor((tonumber(n) or 1) + 0.5)))
    if key == "party" then
        local g = ns.Unit("party").group
        g.showSolo = n == 1
        g.from = math.max(2, n)
    else
        ns.TierCfg[key].from = n
    end
end

-- ------------------------------------------------------------ who shows what
local DISPLAYS = { "party", "raid10", "raid20", "raid40" }
ns.DISPLAYS = DISPLAYS
local SAME = { "width", "height" }
local SAME_GROUP = { "growth", "spacing", "groupGrowth", "groupSpacing", "unitsPerGroup", "numGroups", "groupBy", "groupFilter", "showPlayer" }
local function Same(a, b)
    if ns.TierOwnPlace(a) or ns.TierOwnPlace(b) then return false end
    local x, y = ns.TierCfg[a], ns.TierCfg[b]
    for _, k in ipairs(SAME) do if x[k] ~= y[k] then return false end end
    for _, k in ipairs(SAME_GROUP) do if x.group[k] ~= y.group[k] then return false end end
    return true
end

-- { [display] = { first, last } } in players; a display that is never shown is not in it
function ns.DisplayRanges()
    local on, out = {}, {}
    for _, k in ipairs(DISPLAYS) do
        if k == "party" then on[k] = ns.Unit("party").enable else local t = Raw(k); on[k] = t and t.enable end
    end
    for p = 1, 40 do
        local best, from
        for _, k in ipairs(DISPLAYS) do
            local f = on[k] and ns.DisplayFrom(k)
            if f and p >= f and (not from or f >= from) then best, from = k, f end
        end
        if best then
            local r = out[best]
            if r then r[2] = p else out[best] = { p, p } end
        end
    end
    return out
end

-- The raid headers needed: { [display] = { first, last } } where a display also stands for those after it that look the
-- same. Second value: { [display] = the one that stands for it }.
function ns.TierLeads(ranges)
    ranges = ranges or ns.DisplayRanges()
    local list, leads, of = {}, {}, {}
    for _, k in ipairs(ns.TIERS) do if ranges[k] then list[#list + 1] = k end end
    table.sort(list, function(a, b) return ranges[a][1] < ranges[b][1] end)
    local prev
    for _, k in ipairs(list) do
        local r = ranges[k]
        if prev and leads[prev][2] + 1 == r[1] and Same(prev, k) then
            leads[prev][2] = r[2]
        else
            prev = k
            leads[k] = { r[1], r[2] }
        end
        of[k] = prev
    end
    return leads, of
end

-- Macro condition true from n players on. raidN / partyN follow the roster at once, in combat too. partyN is the N-th
-- other member of my group of five: it is there only with N + 1 players or more, in a raid as well.
local function AtLeast(n)
    if n <= 2 then return "[@party1,exists][@raid1,exists][group]" end
    if n <= 5 then return ("[@party%d,exists][@raid%d,exists]"):format(n - 1, n) end
    return ("[@raid%d,exists]"):format(n)
end
function ns.RangeCondition(r)
    if not r then return "hide" end
    local s = r[2] < 40 and AtLeast(r[2] + 1) .. " hide; " or ""
    return s .. (r[1] <= 1 and "show" or AtLeast(r[1]) .. " show; hide")
end

-- ------------------------------------------------------------ the display chosen in the options (test mode shows it)
local edited = "raid20"
function ns.EditedDisplay() return edited end
function ns.EditDisplay(key)
    edited = key
    if ns.IsTestMode and ns.IsTestMode() then ns.UpdateUnit("raid") end
end

-- the layout and content of one raid display given to the two others (not the sizes, spacing or places)
function ns.CopyTierLayout(from)
    for _, tier in ipairs(ns.TIERS) do
        if tier ~= from then
            for _, k in ipairs(SAME_GROUP) do
                if k ~= "spacing" then ns.TierCfg[tier].group[k] = ns.TierCfg[from].group[k] end
            end
        end
    end
end

-- "Suggested sizes": larger frames for ten players, smaller ones for forty, from the size of the card
function ns.SuggestTierSizes()
    local raid = ns.Unit("raid")
    for tier, f in pairs({ raid10 = { 1.39, 1.12 }, raid20 = { 1, 1 }, raid40 = { 0.89, 0.72 } }) do
        ns.TierCfg[tier].width = math.floor(raid.width * f[1] + 0.5)
        ns.TierCfg[tier].height = math.floor(raid.height * f[2] + 0.5)
    end
end
end
local oUF = ns.oUF

local frames = {}    -- key -> { frame, ... }   (every styled frame)
local objects = {}   -- key -> single frame or header (what gets positioned)
local holders = {}   -- key -> plain anchor frame
local unlocked, testMode = false, false

local spawningPreview = false
function ns.RegisterFrame(frame)
    if spawningPreview then return end   -- the options preview is not one of the real frames
    local key = frame.fufKey
    frames[key] = frames[key] or {}
    table.insert(frames[key], frame)
end

function ns.IsSpawningPreview() return spawningPreview end
function ns.IsUnlocked() return unlocked end
function ns.IsTestMode() return testMode end
function ns.Object(key) return objects and objects[key] end

-- ------------------------------------------------------------ holders (positions)
local function Holder(key)
    local h = holders[key]
    if not h then
        h = CreateFrame("Frame", "FreeUnitFrames_" .. key .. "Holder", UIParent)
        h:SetSize(10, 10)
        h:SetClampedToScreen(true)
        h:SetMovable(true)
        holders[key] = h
    end
    return h
end

-- A frame can be attached to another one: its holder is then pinned (top-left corner to
-- top-left corner) to the other holder, so moving the parent moves the attached frames too.
local function Creates_Cycle(key, to)
    local n, t = 0, to
    while t and n < 20 do
        if t == key then return true end
        local c = ns.Unit(t)
        t = c and c.attachTo
        n = n + 1
    end
    return false
end
ns.AttachCycle = Creates_Cycle

local function AttachTarget(key)
    local cfg = ns.Unit(key)
    local to = cfg and cfg.attachTo
    if not to or to == key or not ns.Unit(to) or Creates_Cycle(key, to) then return nil end
    return to
end
ns.AttachTarget = AttachTarget

local function PlaceHolder(key)
    local cfg = ns.Unit(key)
    local h = Holder(key)
    h:ClearAllPoints()
    local to = AttachTarget(key)
    if to then
        local ap = cfg.attachPos or { 0, 0 }
        h:SetPoint("TOPLEFT", Holder(to), "TOPLEFT", ap[1] or 0, ap[2] or 0)
        return
    end
    local pos = cfg.pos
    h:SetPoint(pos[1], UIParent, pos[1], pos[2], pos[3])
end

-- rect of a holder in UIParent units
local function HolderRect(key)
    local h = holders[key]
    if not h then return nil end
    local l, b, w, hh = h:GetRect()
    if not l then return nil end
    local s = h:GetEffectiveScale() / UIParent:GetEffectiveScale()
    return l * s, b * s, w * s, hh * s
end

-- store where a holder is (rect l, b, w, h) as its saved place: screen anchor, or offset from its parent
local function StorePlace(key, l, b, w, hh)
    local cfg = ns.Unit(key)
    local to = AttachTarget(key)
    if to then
        local pl, pb, pw, ph = HolderRect(to)
        if pl then
            cfg.attachPos = { math.floor(l - pl + 0.5), math.floor((b + hh) - (pb + ph) + 0.5) }
            return
        end
    end
    if type(cfg.pos) ~= "table" then cfg.pos = { "CENTER", 0, 0 } end
    local point = cfg.pos[1] or "CENTER"
    local sx, sy = UIParent:GetSize()
    local x, y
    if point:find("LEFT") then x = l elseif point:find("RIGHT") then x = l + w - sx else x = l + w / 2 - sx / 2 end
    if point:find("TOP") then y = b + hh - sy elseif point:find("BOTTOM") then y = b else y = b + hh / 2 - sy / 2 end
    cfg.pos = { point, math.floor(x + 0.5), math.floor(y + 0.5) }
end

-- attach `key` to the frame `to` (nil = detach). The frame stays exactly where it is.
function ns.Attach(key, to)
    if InCombatLockdown() then return false end
    local cfg = ns.Unit(key)
    if not cfg then return false end
    if to == key or (to and (not ns.Unit(to) or Creates_Cycle(key, to))) then return false end
    local l, b, w, hh = HolderRect(key)
    cfg.attachTo = to
    if l then StorePlace(key, l, b, w, hh) elseif to then cfg.attachPos = { 0, 0 } end
    PlaceHolder(key)
    if ns.UpdateMover then ns.UpdateMover(key) end
    if ns.OnChanged then ns.OnChanged() end
    return true
end

-- frames that may be chosen as parent of `key`
function ns.AttachChoices(key)
    local out = {}
    for _, u in ipairs(ns.UNITS) do
        if u ~= key and not Creates_Cycle(key, u) then out[#out + 1] = u end
    end
    return out
end

local Columns        -- below: the groups a raid display is made of
-- size of the holder = size of what it holds (headers: estimated)
local function HolderSize(key)
    local cfg = ns.Unit(key)
    local w, h = cfg.width, cfg.height
    local g = cfg.group
    if key == "party" or key == "boss" then
        local n = (key == "party") and 5 or 5
        if g.growth == "UP" or g.growth == "DOWN" then h = n * h + (n - 1) * g.spacing else w = n * w + (n - 1) * g.spacing end
    elseif key == "raid" or ns.IS_TIER[key] then
        local per, groups = g.unitsPerGroup, ns.IS_TIER[key] and Columns(key) or g.numGroups
        if g.growth == "UP" or g.growth == "DOWN" then
            h = per * h + (per - 1) * g.spacing
            w = groups * w + (groups - 1) * g.groupSpacing
        else
            w = per * w + (per - 1) * g.spacing
            h = groups * h + (groups - 1) * g.groupSpacing
        end
    end
    return w, h
end

-- ------------------------------------------------------------ headers
local GROWTH = {
    DOWN  = { point = "TOP",    x = 0,  y = -1, start = "TOP" },
    UP    = { point = "BOTTOM", x = 0,  y = 1,  start = "BOTTOM" },
    RIGHT = { point = "LEFT",   x = 1,  y = 0,  start = "LEFT" },
    LEFT  = { point = "RIGHT",  x = -1, y = 0,  start = "RIGHT" },
}
local COLUMN_ANCHOR = { RIGHT = "LEFT", LEFT = "RIGHT", DOWN = "TOP", UP = "BOTTOM" }

local function CornerFor(growth, groupGrowth)
    local v = (growth == "UP" or groupGrowth == "UP") and "BOTTOM" or "TOP"
    local h = (growth == "LEFT" or groupGrowth == "LEFT") and "RIGHT" or "LEFT"
    return v .. h
end

local function ConfigFunc(cfg)
    return format([[
        self:SetWidth(%d)
        self:SetHeight(%d)
    ]], cfg.width, cfg.height)
end

-- 0.18.0: each display (party, raid10, raid20, raid40) is shown for a range of players (DisplayRanges, above). A raid display that
-- looks the same as the one before it has no header of its own.
local ranges, leads, leadOf = {}, {}, {}
local function ReadRanges()
    ranges = ns.DisplayRanges()
    leads, leadOf = ns.TierLeads(ranges)
end
local function RangeOf(key) if key == "party" then return ranges.party end return leads[key] end
-- what the headers depend on, besides their own settings
local function RangeText(key)
    local r = RangeOf(key)
    return r and ns.Unit(key).enable and r[1] .. "-" .. r[2] or "-"
end
-- Columns a header may fill: no more than its display needs. A roster change reaches the header before the state driver
-- hides it; without this limit it would make one frame too many in a fight, which oUF cannot finish.
function Columns(key)
    local r = RangeOf(key)
    if key == "party" then return math.ceil(math.max(5, r and r[2] or 5) / 5) end
    local g = ns.Unit(key).group
    local per, n = math.max(1, tonumber(g.unitsPerGroup) or 5), tonumber(g.numGroups) or 8
    return r and math.min(n, math.ceil(math.max(5, r[2]) / per)) or n
end
-- test mode shows one raid display: the one chosen in the options, else the largest one
local function TestTier()
    local t = leadOf[ns.EditedDisplay()]
    if t then return t end
    for _, k in ipairs(ns.TIERS) do if leads[k] and (not t or leads[k][2] > leads[t][2]) then t = k end end
    return t
end

local function HeaderVisibility(key)
    if not ns.Unit(key).enable then return "hide" end
    if testMode then return (key == "party" or key == TestTier()) and "show" or "hide" end
    -- 05/12 (EllesmereUI's finding): the [group] condition keeps the state it had before combat until combat
    -- ends, so a group joined mid-fight still reads as solo; unit tokens (party1, raid1) follow the roster at
    -- once. [group] stays OR'd in for a group with no other member.
    return ns.RangeCondition(RangeOf(key))
end

-- 0.15.1: the header is HIDDEN while its attributes are written, and the caller shows it again. A visible header places
-- its members again after every single SetAttribute, with whatever is set so far: loading the interface while already
-- in a raid (a /reload in a battleground) placed them with the default "TOP", then on one line, and the game never
-- removes the anchors it no longer uses. Each member kept two anchors and the raid was drawn as a staircase. The
-- game's code also failed on the attributes still missing (groupingOrder, columnAnchorPoint).
local function ApplyHeaderAttributes(header, key)
    local cfg = ns.Unit(key)
    local g = cfg.group
    local gr = GROWTH[g.growth] or GROWTH.DOWN
    -- 0.12.1: a new growth direction uses other anchor points; the header only adds its own, so the children's
    -- old anchors are cleared first (out of combat), as ElvUI does
    header:Hide()
    if not InCombatLockdown() then
        local kids = { header:GetChildren() }   -- one call, not one per child (audit: select loop)
        for _, child in ipairs(kids) do
            if child and child.fufKey then child:ClearAllPoints() end
        end
    end
    header:SetAttribute("oUF-initialConfigFunction", ConfigFunc(cfg))
    header:SetAttribute("point", gr.point)
    header:SetAttribute("xOffset", gr.x * g.spacing)
    header:SetAttribute("yOffset", gr.y * g.spacing)
    header:SetAttribute("showPlayer", g.showPlayer and true or false)
    if key == "party" then
        -- the party display used for more than 5 players: columns of 5, and raid members too
        local wide = ranges.party and ranges.party[2] > 5
        header:SetAttribute("unitsPerColumn", wide and 5 or nil)
        header:SetAttribute("maxColumns", wide and Columns("party") or nil)
        header:SetAttribute("columnSpacing", wide and g.spacing or nil)
        header:SetAttribute("columnAnchorPoint", wide and ((g.growth == "UP" or g.growth == "DOWN") and "LEFT" or "TOP") or nil)
    else
        header:SetAttribute("groupFilter", g.groupFilter)
        header:SetAttribute("groupBy", g.groupBy ~= "NONE" and g.groupBy or nil)
        header:SetAttribute("groupingOrder", g.groupBy == "CLASS"
            and "WARRIOR,PALADIN,ROGUE,HUNTER,SHAMAN,DRUID,PRIEST,MAGE,WARLOCK,DEATHKNIGHT,MONK,DEMONHUNTER,EVOKER"
            or (g.groupBy == "ASSIGNEDROLE" and "TANK,HEALER,DAMAGER,NONE" or "1,2,3,4,5,6,7,8"))
        header:SetAttribute("maxColumns", Columns(key))
        header:SetAttribute("unitsPerColumn", g.unitsPerGroup)
        header:SetAttribute("columnSpacing", g.groupSpacing)
        header:SetAttribute("columnAnchorPoint", COLUMN_ANCHOR[g.groupGrowth] or "LEFT")
        header:SetAttribute("sortMethod", "INDEX")
    end
    -- resize existing children (out of combat only)
    local kids = { header:GetChildren() }   -- one call, not one per child (audit: select loop)
    for _, child in ipairs(kids) do
        if child and child.fufKey then child:SetSize(cfg.width, cfg.height) end
    end
end

-- places a header needs: never more than the players its display is shown for
local function HeaderSlots(key)
    return math.min(40, Columns(key) * (key == "party" and 5 or tonumber(ns.Unit(key).group.unitsPerGroup) or 5))
end

local function TestAttributes(header, key)
    if testMode then
        local n = key == "party" and 5 or HeaderSlots(key)
        header:SetAttribute("startingIndex", -(n - 1))
        header:SetAttribute("showSolo", true)
        header:SetAttribute("showParty", true)
        header:SetAttribute("showRaid", true)
    else
        local r = RangeOf(key)
        header:SetAttribute("startingIndex", 1)
        header:SetAttribute("showSolo", r and r[1] <= 1 or false)
        header:SetAttribute("showParty", key == "party" or (r and r[1] <= 5) or false)
        header:SetAttribute("showRaid", key ~= "party" or (r and r[2] > 5) or false)
    end
end

-- The game's group header makes a child frame only when a member first shows up. If that happens in combat,
-- oUF cannot finish setting the frame up (protected calls are refused) and the group stays hidden until combat
-- ends. So every child is made out of combat ahead of time: the header briefly shows all its slots (same trick
-- as test mode), then TestAttributes / SetVisibility give it back its normal rules in the same update.
-- 05/12: as ElvUI and EllesmereUI do it, the group header itself is never hidden by a visibility driver: it sits
-- in a secure container (one per group key) and only that container is shown and hidden by the state driver. The
-- game's header skips roster updates while it is not visible; kept shown inside its container, it re-reads the
-- roster as soon as the container shows (its own OnShow) and on every roster change after that, in combat too.
local containers = {}
local function Container(key)
    local c = containers[key]
    if not c then
        c = CreateFrame("Frame", "FreeUnitFrames_" .. (key == "raid10" and "raid" or key) .. "Group", UIParent, "SecureHandlerStateTemplate")
        c:SetAllPoints(UIParent)
        containers[key] = c
    end
    return c
end
ns.GroupContainer = function(key) return containers[key] end

local function PrecreateChildren(header, key)
    if InCombatLockdown() or testMode or not ns.Unit(key).enable then return end
    local n = HeaderSlots(key)
    if select("#", header:GetChildren()) >= n then return end
    -- the whole parent chain must be visible for the header to build its buttons
    Container(key):Show()
    header:SetAttribute("startingIndex", -(n - 1))
    header:SetAttribute("showSolo", true)
    header:SetAttribute("showParty", true)
    header:SetAttribute("showRaid", true)
    -- header:SetVisibility("custom show")   -- (before 05/12: the header had its own visibility driver)
    header:Show()
end

local function SpawnHeader(key)
    local cfg = ns.Unit(key)
    local attrs = {
        ["oUF-initialConfigFunction"] = ConfigFunc(cfg),
        showParty = key == "party",       -- the rest: TestAttributes
        showRaid = key ~= "party",
        showPlayer = cfg.group.showPlayer,
        showSolo = false,
    }
    -- the first raid display keeps the name the raid header always had
    local header = oUF:SpawnHeader("FreeUnitFrames_" .. (key == "raid10" and "raid" or key), nil, attrs)
    header.fufKey = key == "party" and key or "raid"
    header.fufTier = key ~= "party" and key or nil
    header:Hide()   -- before it joins its visible container: no member is placed until the layout is set
    header:SetParent(Container(key))
    ApplyHeaderAttributes(header, key)
    header:Show()
    return header
end

-- ------------------------------------------------------------ boss (5 single frames)
local function SpawnBoss()
    local list = {}
    for i = 1, 5 do
        local f = oUF:Spawn("boss" .. i, "FreeUnitFrames_Boss" .. i)
        list[i] = f
    end
    return list
end

local function PlaceBoss(list, cfg)
    local g = cfg.group
    local gr = GROWTH[g.growth] or GROWTH.DOWN
    local h = holders.boss
    for i, f in ipairs(list) do
        f:ClearAllPoints()
        if i == 1 then
            f:SetPoint(CornerFor(g.growth), h, CornerFor(g.growth), 0, 0)
        else
            local prev = list[i - 1]
            local opp = ({ TOP = "BOTTOM", BOTTOM = "TOP", LEFT = "RIGHT", RIGHT = "LEFT" })[gr.point]
            f:SetPoint(gr.point, prev, opp, gr.x * g.spacing, gr.y * g.spacing)
        end
    end
end

-- ------------------------------------------------------------ enable / disable single frames
local function SetSingleEnabled(f, on, unit)
    if on then
        if testMode then
            UnregisterUnitWatch(f)
            f:SetAttribute("unit", "player")
            f:Show()
        else
            f:SetAttribute("unit", unit)
            RegisterUnitWatch(f)
        end
    else
        UnregisterUnitWatch(f)
        f:Hide()
    end
end

-- ------------------------------------------------------------ the game's raid frames
-- 0.17.0: oUF hides the game's party frames but not its raid frames: both raids were on screen (30/12). While our raid
-- frames are on, the game's container goes under a hidden frame; its groups are its children, so those made later are
-- hidden with it. Nothing else of the game's code is touched (no events removed, no field written), and the raid
-- manager (markers, ready check) stays. The container holds protected buttons: moved out of combat only; until then it
-- is see-through, which the game allows at any time. Raid frames off: the container goes back where it was.
local nativeShelf, nativeParent, nativeWant, nativeHooked
function ns.HideNativeRaid()
    local f = _G.CompactRaidFrameContainer
    if not f or (f.IsForbidden and f:IsForbidden()) then return end
    local g, cfg = ns.Global(), ns.Unit("raid")
    local hide = (cfg and cfg.enable and g and g.hideBlizzard ~= false) and true or false
    if hide then      -- 0.18.0: every display off: nothing of ours to show for a raid, the game's frames stay
        local r = ns.DisplayRanges()
        hide = (r.raid10 or r.raid20 or r.raid40 or (r.party and r.party[2] > 5)) and true or false
    end
    if not hide and not nativeWant and not nativeParent then return end   -- never touched
    nativeWant = hide
    f:SetAlpha(hide and 0 or 1)
    if InCombatLockdown() then return end   -- PLAYER_REGEN_ENABLED below
    if hide then
        if not nativeShelf then
            nativeShelf = CreateFrame("Frame", nil, UIParent)
            nativeShelf:SetAllPoints()
            nativeShelf:Hide()
        end
        if f:GetParent() ~= nativeShelf then
            nativeParent = f:GetParent()
            f:SetParent(nativeShelf)
        end
        if not nativeHooked then
            nativeHooked = true
            hooksecurefunc(f, "SetParent", function(_, p)
                if nativeWant and p ~= nativeShelf then C_Timer.After(0, ns.HideNativeRaid) end
            end)
        end
    elseif nativeParent then
        f:SetParent(nativeParent)
        nativeParent = nil
    end
end
do
    local ev = CreateFrame("Frame")
    for _, e in ipairs({ "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_ENABLED", "GROUP_ROSTER_UPDATE" }) do ev:RegisterEvent(e) end
    ev:SetScript("OnEvent", function() if objects.raid then ns.Safe("game raid frames", ns.HideNativeRaid) end end)
end

-- ------------------------------------------------------------ public update API
-- global scale x frame scale. The object is scaled, its holder (position) is not:
-- the object is pinned to the holder with no offset, so it grows around that point.
function ns.UnitScale(key)
    local g, u = ns.Global(), ns.Unit(key)
    local s = (g and tonumber(g.scale) or 1) * (u and tonumber(u.scale) or 1)
    if not s or s <= 0 then s = 1 end
    return s
end

local function PositionObject(key)
    local obj = objects[key]
    local cfg = ns.Unit(key)
    PlaceHolder(key)
    local h = holders[key]
    local w, hh = HolderSize(key)
    local s = ns.UnitScale(key)
    h:SetSize(w * s, hh * s)
    if ns.IS_TIER[key] then return end
    if key == "boss" then
        for _, f in ipairs(obj) do f:SetScale(s) end
    elseif key ~= "raid" then
        obj:SetScale(s)
    end
    if key == "boss" then
        PlaceBoss(obj, cfg)
    elseif key == "raid" then
        -- the raid displays: PositionTier
    elseif key == "party" then
        obj:ClearAllPoints()
        obj:SetPoint(CornerFor(cfg.group.growth, cfg.group.groupGrowth), h, CornerFor(cfg.group.growth, cfg.group.groupGrowth), 0, 0)
    else
        obj:ClearAllPoints()
        obj:SetPoint("CENTER", h, "CENTER", 0, 0)
    end
end

-- a raid display stands at the starting corner of the raid's place, or at its own place
local function PositionTier(tier)
    local obj, cfg = objects[tier], ns.Unit(tier)
    local h = holders.raid
    if ns.TierOwnPlace(tier) then
        Holder(tier); PositionObject(tier)
        h = holders[tier]
    end
    local corner = CornerFor(cfg.group.growth, cfg.group.groupGrowth)
    obj:SetScale(ns.UnitScale(tier))
    obj:ClearAllPoints()
    obj:SetPoint(corner, h, corner, 0, 0)
end

-- gives a raid display its own place (where it is now), or puts it back at the raid's place
function ns.SetTierOwnPlace(tier, on)
    if InCombatLockdown() or ns.TierOwnPlace(tier) == (on and true or false) then return end
    local pos
    if on then
        local l, b, w, hh = HolderRect("raid")
        if not l then return end
        local cfg, s = ns.Unit(tier), ns.UnitScale(tier)
        local tw, th = HolderSize(tier)
        local corner = CornerFor(cfg.group.growth, cfg.group.groupGrowth)
        if corner:find("RIGHT") then l = l + w - tw * s end
        if corner:find("TOP") then b = b + hh - th * s end
        -- held by its starting corner: it stays there when the size or the number of groups changes
        local sx, sy = UIParent:GetSize()
        local x = corner:find("RIGHT") and l + tw * s - sx or l
        local y = corner:find("TOP") and b + th * s - sy or b
        pos = { corner, math.floor(x + 0.5), math.floor(y + 0.5) }
    end
    ns.Unit(tier).pos = pos
    ns.UpdateUnit("raid")
end

-- shows or hides the container of a group from its rules (out of combat)
local function DriveContainer(key)
    local c = Container(key)
    local cond = HeaderVisibility(key)
    if cond == "hide" then
        UnregisterStateDriver(c, "visibility"); c:Hide()
    else
        RegisterStateDriver(c, "visibility", cond)
    end
end

local function RefreshHeader(key)
    local obj = objects[key]
    ApplyHeaderAttributes(obj, key)
    PrecreateChildren(obj, key)
    TestAttributes(obj, key)
    -- obj:SetVisibility(HeaderVisibility(key))   -- (before 05/12: driver on the header itself)
    if obj.visibility then UnregisterAttributeDriver(obj, "state-visibility"); obj.visibility = nil end
    obj:Show()
    DriveContainer(key)
    obj.fufRange = RangeText(key)
end
local function RefreshRaid()
    for _, tier in ipairs(ns.TIERS) do
        if leads[tier] and ns.Unit(tier).enable then
            objects[tier] = objects[tier] or SpawnHeader(tier)
            RefreshHeader(tier)
            PositionTier(tier)
        elseif objects[tier] then
            DriveContainer(tier)
            objects[tier].fufRange = RangeText(tier)
        end
    end
end

function ns.UpdateUnit(key)
    if ns.IS_TIER[key] then key = "raid" end
    if not objects[key] then return end
    if key == "raid" then ns.Safe("game raid frames", ns.HideNativeRaid) end
    if InCombatLockdown() then ns.Queue(key); return end
    local cfg = ns.Unit(key)
    local obj = objects[key]
    if key == "party" or key == "raid" then
        ReadRanges()
        if key == "party" then RefreshHeader("party") end
        -- one display starts where the other stops: the other one follows
        if key == "raid" and objects.party and objects.party.fufRange ~= RangeText("party") then RefreshHeader("party") end
        if key == "party" and objects.raid then
            for _, tier in ipairs(ns.TIERS) do
                if RangeText(tier) ~= (objects[tier] and objects[tier].fufRange or "-") then key = "raid" end
            end
            if key == "raid" then PositionObject("party"); PositionObject("raid"); RefreshRaid(); key = "party" end
        end
    elseif key == "boss" then
        for i, f in ipairs(obj) do SetSingleEnabled(f, cfg.enable, "boss" .. i) end
    else
        SetSingleEnabled(obj, cfg.enable, key)
    end
    PositionObject(key)
    if key == "raid" then RefreshRaid() end
    for _, f in ipairs(frames[key] or {}) do ns.Safe("apply " .. key, ns.ApplyFrame, f) end
    -- combo points can sit on the target frame: follow its size
    if key == "target" then
        for _, f in ipairs(frames.player or {}) do ns.Safe("apply player", ns.ApplyFrame, f) end
    end
    if ns.UpdateMover then ns.UpdateMover(key) end
end

function ns.UpdateAll()
    if InCombatLockdown() then ns.Queue(); return end
    for _, key in ipairs(ns.UNITS) do ns.Safe("update " .. key, ns.UpdateUnit, key) end
end

function ns.SpawnAll()
    for _, key in ipairs(ns.UNITS) do
        Holder(key)
        PlaceHolder(key)
        ns.Safe("spawn " .. key, function()
            if key == "party" then
                ReadRanges()
                objects.party = SpawnHeader("party")
            elseif key == "raid" then
                ReadRanges()
                objects.raid10 = SpawnHeader("raid10")
                objects.raid = objects.raid10
            elseif key == "boss" then
                objects[key] = SpawnBoss()
            else
                objects[key] = oUF:Spawn(key, "FreeUnitFrames_" .. key)
            end
        end)
    end
    ns.UpdateAll()
end

-- ------------------------------------------------------------ test mode
function ns.SetTestMode(on)
    if InCombatLockdown() then
        print("|cffff8a3dFreeUnitFrames|r: not available in combat.")
        return
    end
    testMode = on and true or false
    ns.UpdateAll()
    if ns.OnChanged then ns.OnChanged() end
end

-- leave test mode and lock movers when combat starts
-- (PLAYER_REGEN_DISABLED fires just before the combat lockdown begins)
local guard = CreateFrame("Frame")
guard:RegisterEvent("PLAYER_REGEN_DISABLED")
guard:SetScript("OnEvent", function()
    if testMode then   -- leave test mode when the fight starts (no lockdown test here: it did not hold for this event)
        testMode = false
        ns.UpdateAll()
        if ns.OnChanged then ns.OnChanged() end
    end
    if unlocked then
        unlocked = false
        if ns.HideGridToolbar then ns.HideGridToolbar() end
        if not InCombatLockdown() then ns.UpdateAll() end
        if ns.UpdateMovers then ns.UpdateMovers() end
    end
end)

-- ------------------------------------------------------------ movers
local movers = {}
local barMovers = {}
local C_ACCENT = { 1.00, 0.54, 0.24 }

-- Unlock mode helpers from LibFreeGrid: optional grid overlay, snap to grid / to other frames, and a small
-- toolbar (with a Lock button) shown while unlocked. Settings live in FreeUnitFramesDB.grid (account-wide).
local LFG = LibStub and LibStub("LibFreeGrid-1.0", true)
local grid, gridBar
local function Grid()
    if not LFG then return nil end
    if not grid then
        local db = ns.GetDB()
        if not db then return nil end
        db.grid = db.grid or {}
        grid = LFG:Attach(db.grid)
    end
    return grid
end
ns.Grid = Grid
local function GridToolbar()
    local g = Grid()
    if not g then return nil end
    if not gridBar then
        gridBar = g:Toolbar(g.settings, function() end, function() ns.SetUnlocked(false) end, "Free Unit Frames")
    end
    return gridBar
end
ns.GridToolbar = GridToolbar
function ns.HideGridToolbar() if gridBar then gridBar:Hide() end end
-- rects (left, bottom, width, height in UIParent units) of the other visible movers
local function OtherRects(skipKey, skipFrame)
    local out = {}
    local function add(f, ref)
        if f == skipFrame or not f:IsShown() then return end
        local l, b, w, h = f:GetRect()
        if not l then return end
        local s = (ref or f):GetEffectiveScale() / UIParent:GetEffectiveScale()
        out[#out + 1] = { l * s, b * s, w * s, h * s }
    end
    for k, om in pairs(movers) do
        if k ~= skipKey and holders[k] then add(holders[k]) end
    end
    return out, add
end

-- Snap a moved frame (rect in screen units) to the edges and centres of the other frames
-- and to the centre of the screen. Returns the corrected left / bottom.
local SNAP = 10
local function Snap(key, l, b, w, h)
    local sx, sy = UIParent:GetSize()
    local xs, ys = { sx / 2 - w / 2 }, { sy / 2 - h / 2 }
    for k, om in pairs(movers) do
        local oh = holders[k]
        if k ~= key and om:IsShown() and oh then
            local ol, ob, ow, ohh = oh:GetRect()
            if ol then
                local s = oh:GetEffectiveScale() / UIParent:GetEffectiveScale()
                ol, ob, ow, ohh = ol * s, ob * s, ow * s, ohh * s
                -- same left / right edge, side by side (touching), same centre
                for _, x in ipairs({ ol, ol + ow - w, ol + ow, ol - w, ol + ow / 2 - w / 2 }) do xs[#xs + 1] = x end
                for _, y in ipairs({ ob, ob + ohh - h, ob + ohh, ob - h, ob + ohh / 2 - h / 2 }) do ys[#ys + 1] = y end
            end
        end
    end
    local function best(v, list)
        local bestV, bestD = v, SNAP + 1
        for _, c in ipairs(list) do
            local d = math.abs(c - v)
            if d < bestD then bestV, bestD = c, d end
        end
        return bestV
    end
    return best(l, xs), best(b, ys)
end

local function Mover(key)
    local m = movers[key]
    if m then return m end
    local h = holders[key]
    if not h then return nil end
    m = CreateFrame("Button", nil, UIParent)
    m:SetFrameStrata("HIGH")   -- under the options window (DIALOG), over the frames
    m:SetAllPoints(h)
    m:RegisterForDrag("LeftButton")
    m:EnableMouse(true)
    local bg = m:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(); bg:SetTexture(ns.WHITE); bg:SetVertexColor(0.07, 0.074, 0.085, 0.55)
    ns.Edges(m, "BORDER", 1)
    ns.EdgeColor(m, C_ACCENT[1], C_ACCENT[2], C_ACCENT[3], 0.9)
    local label = m:CreateFontString(nil, "OVERLAY")
    label:SetFont("Fonts\\ARIALN.TTF", 12, "OUTLINE")
    label:SetPoint("CENTER")
    label:SetText(ns.UNIT_LABEL[key])
    label:SetTextColor(C_ACCENT[1], C_ACCENT[2], C_ACCENT[3])
    m:SetScript("OnDragStart", function() if not InCombatLockdown() then h:StartMoving() end end)
    m:SetScript("OnDragStop", function()
        h:StopMovingOrSizing()
        -- store relative to the chosen anchor point of the screen (or to the parent frame)
        local l, b, w, hh = HolderRect(key)
        if not l then return end
        local g = Grid()
        if g then
            local others = OtherRects(key)
            for id, bm in pairs(barMovers) do
                if bm:IsShown() then
                    local bl, bb, bw, bh = bm:GetRect()
                    if bl then others[#others + 1] = { bl, bb, bw, bh } end
                end
            end
            l, b = g:Snap(l, b, w, hh, others)                           -- LibFreeGrid (Alt = free)
        elseif not IsAltKeyDown() then l, b = Snap(key, l, b, w, hh) end -- hold Alt to place freely
        StorePlace(key, l, b, w, hh)
        PlaceHolder(key)
        if ns.OnChanged then ns.OnChanged() end
    end)
    m:SetScript("OnMouseWheel", function(_, d)
        local cfg = ns.Unit(key)
        if AttachTarget(key) then
            cfg.attachPos = cfg.attachPos or { 0, 0 }
            if IsShiftKeyDown() then cfg.attachPos[1] = cfg.attachPos[1] + d else cfg.attachPos[2] = cfg.attachPos[2] + d end
        else
            if IsShiftKeyDown() then cfg.pos[2] = cfg.pos[2] + d else cfg.pos[3] = cfg.pos[3] + d end
        end
        PlaceHolder(key)
        if ns.OnChanged then ns.OnChanged() end
    end)
    m:RegisterForClicks("RightButtonUp")
    m:SetScript("OnClick", function(self, button)
        if button == "RightButton" then ns.ShowAttachMenu(key, self) end
    end)
    m.sub = m:CreateFontString(nil, "OVERLAY")
    m.sub:SetFont("Fonts\\ARIALN.TTF", 10, "OUTLINE")
    m.sub:SetPoint("TOP", label, "BOTTOM", 0, -1)
    m.sub:SetTextColor(0.85, 0.85, 0.9)
    m:EnableMouseWheel(true)
    m:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine(ns.UNIT_LABEL[key], C_ACCENT[1], C_ACCENT[2], C_ACCENT[3])
        GameTooltip:AddLine("Drag to move: snaps to the other frames, the screen centre and the grid when enabled in the Unlock toolbar (hold Alt to place freely). Mouse wheel: up/down, Shift + wheel: left/right.", 1, 1, 1, true)
        local to = AttachTarget(key)
        if to then
            GameTooltip:AddLine("Attached to " .. ns.UNIT_LABEL[to] .. ": it moves with it.", 0.6, 1, 0.6, true)
            GameTooltip:AddLine("Right-click: attach to another frame, or detach.", 0.8, 0.8, 0.85, true)
        else
            if not ns.IS_TIER[key] then GameTooltip:AddLine("Right-click: attach to another frame, so they move together.", 0.8, 0.8, 0.85, true) end
        end
        GameTooltip:Show()
    end)
    m:SetScript("OnLeave", function() GameTooltip:Hide() end)
    movers[key] = m
    return m
end

-- movers for bars that float freely on the screen (power, castbar, combo points of single frames)
local BAR_LABEL = { power = "power", castbar = "castbar", classPower = "combo points", enchants = "weapon enchants", happiness = "happiness", petXP = "pet XP" }
local BAR_KINDS = { "power", "castbar", "classPower", "enchants", "happiness", "petXP" }
-- the settings table of a floating element (weapon enchants live inside the buffs settings)
local function BarCfg(cfg, which)
    if which == "enchants" then return cfg.buffs and cfg.buffs.enchants end
    return cfg[which]
end
local function BarRegion(f, which)
    if which == "power" then return f.Power
    elseif which == "castbar" then return f.Castbar
    elseif which == "enchants" then return f.fufEnchants
    elseif which == "happiness" then return ns.HappinessFrame and ns.HappinessFrame()
    elseif which == "petXP" then return f.fufPetXP
    else return f.ClassPower and f.ClassPower.fufHolder end
end
local function BarFloating(cfg, which)
    local c = BarCfg(cfg, which)
    if not c or not c.enable then return false end
    if which == "power" then return c.detach == "SCREEN" end
    if which == "enchants" or which == "happiness" then return c.place == "SCREEN" end
    return c.onScreen and true or false
end
local function BarMover(key, which)
    local id = key .. "." .. which
    local m = barMovers[id]
    if m then return m end
    m = CreateFrame("Button", nil, UIParent)
    m:SetFrameStrata("HIGH")   -- under the options window (DIALOG), over the frames
    m:SetMovable(true)
    m:RegisterForDrag("LeftButton")
    m:EnableMouse(true)
    local bg = m:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(); bg:SetTexture(ns.WHITE); bg:SetVertexColor(0.07, 0.074, 0.085, 0.55)
    ns.Edges(m, "BORDER", 1)
    ns.EdgeColor(m, C_ACCENT[1], C_ACCENT[2], C_ACCENT[3], 0.9)
    local label = m:CreateFontString(nil, "OVERLAY")
    label:SetFont("Fonts\\ARIALN.TTF", 11, "OUTLINE")
    label:SetPoint("CENTER")
    label:SetText(ns.UNIT_LABEL[key] .. " " .. BAR_LABEL[which])
    label:SetTextColor(C_ACCENT[1], C_ACCENT[2], C_ACCENT[3])
    local function save()
        local c = BarCfg(ns.Unit(key), which)
        c.screen = c.screen or { "CENTER", 0, 0 }
        local point = c.screen[1] or "CENTER"
        local sx, sy = UIParent:GetSize()
        local l, b, w, hh = m:GetRect()
        if not l then return end
        local x, y
        if point:find("LEFT") then x = l elseif point:find("RIGHT") then x = l + w - sx else x = l + w / 2 - sx / 2 end
        if point:find("TOP") then y = b + hh - sy elseif point:find("BOTTOM") then y = b else y = b + hh / 2 - sy / 2 end
        c.screen = { point, math.floor(x + 0.5), math.floor(y + 0.5) }
    end
    m:SetScript("OnDragStart", function(self)
        if InCombatLockdown() then return end
        local l, t = self:GetLeft(), self:GetTop()
        local w, h = self:GetSize()
        self:ClearAllPoints()
        self:SetSize(w, h)
        if l and t then self:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", l, t) end
        self:StartMoving()
    end)
    m:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local g = Grid()
        local l, b, w, h = self:GetRect()
        if g and l then
            local others = OtherRects(nil, self)
            for id, bm in pairs(barMovers) do
                if bm ~= self and bm:IsShown() then
                    local bl, bb, bw, bh = bm:GetRect()
                    if bl then others[#others + 1] = { bl, bb, bw, bh } end
                end
            end
            local nl, nb = g:Snap(l, b, w, h, others)
            if nl ~= l or nb ~= b then
                self:ClearAllPoints()
                self:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", nl, nb)
            end
        end
        save()
        ns.UpdateUnit(key)
        if ns.OnChanged then ns.OnChanged() end
    end)
    m:SetScript("OnMouseWheel", function(_, d)
        local c = BarCfg(ns.Unit(key), which)
        c.screen = c.screen or { "CENTER", 0, 0 }
        if IsShiftKeyDown() then c.screen[2] = (c.screen[2] or 0) + d else c.screen[3] = (c.screen[3] or 0) + d end
        ns.UpdateUnit(key)
        if ns.OnChanged then ns.OnChanged() end
    end)
    m:EnableMouseWheel(true)
    m:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine(ns.UNIT_LABEL[key] .. " " .. BAR_LABEL[which], C_ACCENT[1], C_ACCENT[2], C_ACCENT[3])
        GameTooltip:AddLine("Drag to move. Mouse wheel: up/down, Shift + wheel: left/right.", 1, 1, 1, true)
        GameTooltip:Show()
    end)
    m:SetScript("OnLeave", function() GameTooltip:Hide() end)
    barMovers[id] = m
    return m
end
local function UpdateBarMovers(key)
    local cfg = ns.Unit(key)
    local f = objects[key]
    for _, which in ipairs(BAR_KINDS) do
        local id = key .. "." .. which
        local region = f and type(f) == "table" and f.GetObjectType and BarRegion(f, which)
        -- the happiness icon lives on its own: it can be moved even with the pet frame turned off
        local show = unlocked and (cfg.enable or which == "happiness") and ns.CanFloat and ns.CanFloat(key) and region and BarFloating(cfg, which)
        if show then
            local m = BarMover(key, which)
            m:ClearAllPoints()
            m:SetAllPoints(region)
            m:Show()
        elseif barMovers[id] then
            barMovers[id]:Hide()
        end
    end
end

-- ------------------------------------------------------------ attach menu (right-click on a mover)
local menu
local function AttachMenu()
    if menu then return menu end
    menu = CreateFrame("Frame", "FreeUnitFramesAttachMenu", UIParent)
    menu:SetFrameStrata("FULLSCREEN_DIALOG")
    menu:SetClampedToScreen(true)
    menu:EnableMouse(true)
    menu:SetWidth(190)
    local bg = menu:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(); bg:SetTexture(ns.WHITE); bg:SetVertexColor(0.09, 0.094, 0.105, 0.97)
    ns.Edges(menu, "BORDER", 1)
    ns.EdgeColor(menu, C_ACCENT[1], C_ACCENT[2], C_ACCENT[3], 0.8)
    menu.title = menu:CreateFontString(nil, "OVERLAY")
    menu.title:SetFont("Fonts\\ARIALN.TTF", 12, "OUTLINE")
    menu.title:SetPoint("TOPLEFT", 10, -8)
    menu.title:SetTextColor(C_ACCENT[1], C_ACCENT[2], C_ACCENT[3])
    menu.rows = {}
    tinsert(UISpecialFrames, "FreeUnitFramesAttachMenu")
    -- close when the mouse has left it for a moment
    menu:SetScript("OnUpdate", function(self, el)
        if self:IsMouseOver(6, -6, -6, 6) then self.away = 0 else
            self.away = (self.away or 0) + el
            if self.away > 1.2 then self:Hide() end
        end
    end)
    return menu
end

function ns.ShowAttachMenu(key, owner)
    if InCombatLockdown() or ns.IS_TIER[key] then return end   -- a raid display's own place is on the screen
    local mn = AttachMenu()
    local items = {}
    local cur = AttachTarget(key)
    for _, u in ipairs(ns.AttachChoices(key)) do
        items[#items + 1] = { text = "Attach to " .. ns.UNIT_LABEL[u], to = u, on = (cur == u) }
    end
    if cur then items[#items + 1] = { text = "Detach (place on the screen)", detach = true } end
    mn.title:SetText(ns.UNIT_LABEL[key])
    for i, it in ipairs(items) do
        local r = mn.rows[i]
        if not r then
            r = CreateFrame("Button", nil, mn)
            r:SetHeight(20)
            r.hl = r:CreateTexture(nil, "HIGHLIGHT"); r.hl:SetAllPoints(); r.hl:SetTexture(ns.WHITE); r.hl:SetVertexColor(1, 1, 1, 0.08)
            r.text = r:CreateFontString(nil, "OVERLAY"); r.text:SetFont("Fonts\\ARIALN.TTF", 12, ""); r.text:SetPoint("LEFT", 10, 0)
            mn.rows[i] = r
        end
        r:ClearAllPoints()
        r:SetPoint("TOPLEFT", 1, -24 - (i - 1) * 20); r:SetPoint("TOPRIGHT", -1, -24 - (i - 1) * 20)
        r.text:SetText(it.text)
        if it.on then r.text:SetTextColor(C_ACCENT[1], C_ACCENT[2], C_ACCENT[3])
        elseif it.detach then r.text:SetTextColor(1, 0.55, 0.5)
        else r.text:SetTextColor(0.9, 0.9, 0.92) end
        r:SetScript("OnClick", function()
            mn:Hide()
            if it.detach then ns.Attach(key, nil) else ns.Attach(key, it.to) end
        end)
        r:Show()
    end
    for i = #items + 1, #mn.rows do mn.rows[i]:Hide() end
    mn:SetHeight(30 + #items * 20)
    mn:ClearAllPoints()
    local x, y = GetCursorPosition()
    local s = UIParent:GetEffectiveScale()
    mn:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x / s - 10, y / s + 10)
    mn.away = 0
    mn:Show()
end

function ns.UpdateMover(key)
    local cfg = ns.Unit(key)
    local show = unlocked and cfg.enable and objects[key]
    if key == "raid" then
        -- the raid's place, unless every display has its own; then one mover for each display that has its own
        local shared
        for _, tier in ipairs(ns.TIERS) do
            if leads[tier] and not ns.TierOwnPlace(tier) then shared = true end
            ns.UpdateMover(tier)
        end
        show = show and shared
    elseif ns.IS_TIER[key] then
        show = show and leads[key] and ns.TierOwnPlace(key)
    end
    local m = show and Mover(key)
    if m then
        local to = AttachTarget(key)
        m.sub:SetText(to and ("attached to " .. ns.UNIT_LABEL[to]) or "")
        m:Show()
    elseif movers[key] then movers[key]:Hide() end
    if ns.IS_TIER[key] then return end
    UpdateBarMovers(key)
end

function ns.UpdateMovers()
    for _, key in ipairs(ns.UNITS) do ns.UpdateMover(key) end
    if ns.OnChanged then ns.OnChanged() end
end

function ns.SetUnlocked(on)
    if on and InCombatLockdown() then
        print("|cffff8a3dFreeUnitFrames|r: frames cannot be moved in combat.")
        return
    end
    unlocked = on and true or false
    if not unlocked and menu then menu:Hide() end
    local bar = GridToolbar()
    if bar then if unlocked then bar:Show() else bar:Hide() end end
    ns.UpdateAll()          -- shows / hides the sample indicator icons
    ns.UpdateMovers()
end

-- ------------------------------------------------------------ options preview
-- A plain (non secure) copy of a unit frame showing the player, drawn inside the options.
-- It is not clickable, works in combat, and shows sample auras / cast / icons.
local previewFrame, previewFailed
function ns.PreviewFrame(parent)
    if previewFrame or previewFailed then return previewFrame end
    if not oUF or not oUF.Spawn then previewFailed = true; return nil end
    -- check that the plain template exists on this client
    local okT = pcall(CreateFrame, "Frame", nil, nil, "BackdropTemplate")
    local template = okT and "BackdropTemplate" or nil
    if not template then previewFailed = true; return nil end
    spawningPreview = true
    local f
    ns.Safe("preview", function() f = oUF:Spawn("player", "FreeUnitFrames_OptionsPreview", template) end)
    spawningPreview = false
    if not f then previewFailed = true; return nil end
    if UnregisterUnitWatch then pcall(UnregisterUnitWatch, f) end
    f.fufIsPreview = true
    f:EnableMouse(false)
    f:SetParent(parent)
    f:ClearAllPoints()
    f:SetPoint("CENTER", parent, "CENTER", 0, 0)
    previewFrame = f
    return f
end

-- show `key`'s settings on the preview frame, scaled to fit `maxW`
function ns.UpdatePreview(key, maxW)
    local f = previewFrame
    if not f then return end
    if not key or key == "global" then key = "player" end
    local cfg = ns.Unit(key)
    if not cfg then return end
    f.fufKey = key
    if InCombatLockdown() then   -- 0.12.1: secure preview frame: no scale / show in combat, redo after
        ns.previewPending = { key, maxW }
        if not ns.previewWait then
            ns.previewWait = CreateFrame("Frame")
            ns.previewWait:SetScript("OnEvent", function(w)
                w:UnregisterEvent("PLAYER_REGEN_ENABLED")
                local p = ns.previewPending; ns.previewPending = nil
                if p then ns.UpdatePreview(p[1], p[2]) end
            end)
        end
        ns.previewWait:RegisterEvent("PLAYER_REGEN_ENABLED")
        return
    end
    local w = cfg.width or 200
    local s = ns.UnitScale(key)
    if maxW and w * s > maxW then s = maxW / w end
    f:SetScale(math.max(0.3, s))
    ns.Safe("apply preview", ns.ApplyFrame, f)
    f:Show()
end

-- LibFreeLayout 3: this addon's move mode joins the global unlock (Free Hub › Unlock all, /fhub unlock)
do local LFL = LibStub and LibStub("LibFreeLayout-1.0", true)
    if LFL and LFL.RegisterUnlock then LFL:RegisterUnlock("FreeUnitFrames", function(on) ns.SetUnlocked(on) end, function() return ns.IsUnlocked() end) end end
