-- LibFreeLayout-1.0 - one move mode for every Free addon, with or without Free Hub.
-- Each addon embeds this file; the highest MINOR loaded wins and keeps the frames already registered.
--
--   lib:Register(frame, { key, addon, label, get, set, default })
--       get() -> pos or nil, set(pos), default = pos.  pos = { point, x, y } relative to the same point of UIParent.
--   lib:Unlock(addon)  movers for that addon only;  lib:Unlock()  every registered frame;  lib:Lock()
--   lib:Export() -> { [key] = pos }            lib:Import(t, zoneWidth)  (out of combat)
--   lib.Normalize(cx, cy, w, h, W, H) -> pos     lib.ToZone(pos, W, zoneW) -> pos   (pure)
--   2: whole layouts (Free UI): lib:RegisterApplier(addon, fn) where fn(layout, opts) puts the addon on a
--      ready-made layout (its own look and the places in layout[key] = { point, x, y, w, h }, in pixels with a
--      pixel-perfect scale); lib:ApplyLayout(layout, opts) -> done, failed  (out of combat; reload afterwards)
--
--   3: one switch for every addon's own move mode: lib:RegisterUnlock(addon, set(on), get() -> on);
--      lib:SetAllUnlocked(on) (every registered move mode + the shared movers), lib:AnyUnlocked()
--
-- Positions stay in each addon's own profile (get/set), so profiles and standalone use keep working.
-- Nothing moves in combat: Unlock refuses, and entering combat locks.

local MAJOR, MINOR = "LibFreeLayout-1.0", 3
local lib = LibStub:NewLibrary(MAJOR, MINOR)
if not lib then return end

lib.entries = lib.entries or {}   -- key -> entry (kept across upgrades)
lib.order = lib.order or {}
lib.movers = lib.movers or {}
lib.appliers = lib.appliers or {}  -- addon -> fn(layout, opts)
lib.grid = 8

-- ------------------------------------------------------------ pure helpers
local function round(v) return math.floor(v + 0.5) end

-- frame centre (cx, cy), size (w, h), screen (W, H) -> nearest of the nine anchors, offset from the same point of the screen
function lib.Normalize(cx, cy, w, h, W, H)
    local h3, v3 = W / 3, H / 3
    local hp = cx < h3 and "LEFT" or cx > 2 * h3 and "RIGHT" or ""
    local vp = cy < v3 and "BOTTOM" or cy > 2 * v3 and "TOP" or ""
    local x = hp == "LEFT" and cx - w / 2 or hp == "RIGHT" and cx + w / 2 - W or cx - W / 2
    local y = vp == "BOTTOM" and cy - h / 2 or vp == "TOP" and cy + h / 2 - H or cy - H / 2
    local point = vp .. hp
    if point == "" then point = "CENTER" end
    return { point = point, x = round(x), y = round(y) }
end

-- move a side-anchored position into a centred zone of width zoneW (wide screens keep the UI near the centre)
function lib.ToZone(pos, W, zoneW)
    if not pos or not zoneW or zoneW >= W then return pos end
    local shift = (W - zoneW) / 2
    local x = pos.x
    if pos.point:find("LEFT") then x = x + shift elseif pos.point:find("RIGHT") then x = x - shift end
    return { point = pos.point, x = round(x), y = pos.y }
end

-- snap to the grid unless free
function lib.Snap(v, grid, free)
    if free or not grid or grid <= 1 then return round(v) end
    return round(v / grid) * grid
end

-- ------------------------------------------------------------ registry
local function Place(e)
    local pos = (e.get and e.get()) or e.default
    if not pos or InCombatLockdown() and e.frame:IsProtected() then return end
    e.frame:ClearAllPoints()
    e.frame:SetPoint(pos.point or "CENTER", UIParent, pos.point or "CENTER", pos.x or 0, pos.y or 0)
end
lib.Place = function(_, key) local e = lib.entries[key]; if e then Place(e) end end

function lib:Register(frame, o)
    assert(frame and o and o.key, "LibFreeLayout: frame and key needed")
    local e = lib.entries[o.key]
    if not e then lib.order[#lib.order + 1] = o.key end
    lib.entries[o.key] = { frame = frame, key = o.key, addon = o.addon or "?", label = o.label or o.key,
                           get = o.get, set = o.set, default = o.default }
    Place(lib.entries[o.key])
    return lib.entries[o.key]
end

function lib:Export()
    local t = {}
    for _, key in ipairs(lib.order) do
        local e = lib.entries[key]
        local pos = (e.get and e.get()) or e.default
        if pos then t[key] = { point = pos.point, x = pos.x, y = pos.y } end
    end
    return t
end

function lib:Import(t, zoneW)
    if InCombatLockdown() then return false end
    local W = UIParent:GetWidth()
    for key, pos in pairs(t or {}) do
        local e = lib.entries[key]
        if e and e.set then e.set(lib.ToZone(pos, W, zoneW)); Place(e) end
    end
    return true
end

-- ------------------------------------------------------------ whole layouts
function lib:RegisterApplier(addon, fn) lib.appliers[addon] = fn end
function lib:Appliers()
    local t = {}
    for addon in pairs(lib.appliers) do t[#t + 1] = addon end
    table.sort(t)
    return t
end
function lib:ApplyLayout(layout, opts)
    if InCombatLockdown and InCombatLockdown() then return {}, { "in combat" } end
    local done, failed = {}, {}
    for _, addon in ipairs(lib:Appliers()) do
        local ok, err = pcall(lib.appliers[addon], layout, opts or {})
        if ok then done[#done + 1] = addon else failed[#failed + 1] = addon .. ": " .. tostring(err) end
    end
    return done, failed
end

-- ------------------------------------------------------------ movers
local function Save(e, m)
    local s = UIParent:GetEffectiveScale() / m:GetEffectiveScale()
    local cx, cy = m:GetCenter()
    local W, H = UIParent:GetWidth(), UIParent:GetHeight()
    local pos = lib.Normalize(cx / s, cy / s, m:GetWidth() / s, m:GetHeight() / s, W, H)
    if e.set then e.set(pos) end
    Place(e)
    m:ClearAllPoints(); m:SetAllPoints(e.frame)
end

local function Nudge(e, m, dx, dy)
    local pos = (e.get and e.get()) or e.default or { point = "CENTER", x = 0, y = 0 }
    if e.set then e.set({ point = pos.point, x = (pos.x or 0) + dx, y = (pos.y or 0) + dy }) end
    Place(e)
end

local function Mover(e)
    local m = lib.movers[e.key]
    if not m then
        m = CreateFrame("Frame", nil, UIParent)
        m:SetFrameStrata("DIALOG"); m:SetMovable(true); m:EnableMouse(true); m:RegisterForDrag("LeftButton")
        m:SetClampedToScreen(true)
        m.bg = m:CreateTexture(nil, "BACKGROUND"); m.bg:SetAllPoints(); m.bg:SetColorTexture(1, 0.54, 0.24, 0.25)
        m.label = m:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall"); m.label:SetPoint("CENTER")
        m:SetScript("OnDragStart", function(self) self:StartMoving() end)
        m:SetScript("OnDragStop", function(self)
            self:StopMovingOrSizing()
            local s = self:GetEffectiveScale()
            local x, y = self:GetLeft(), self:GetBottom()
            local g = lib.grid
            local free = IsShiftKeyDown and IsShiftKeyDown()
            self:ClearAllPoints()
            self:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", lib.Snap(x, g, free), lib.Snap(y, g, free))
            Save(self.entry, self)
        end)
        m:SetScript("OnEnter", function(self) self.bg:SetColorTexture(1, 0.54, 0.24, 0.45); self:EnableKeyboard(true) end)
        m:SetScript("OnLeave", function(self) self.bg:SetColorTexture(1, 0.54, 0.24, 0.25); self:EnableKeyboard(false) end)
        m:SetScript("OnKeyDown", function(self, key)
            local step = (IsShiftKeyDown and IsShiftKeyDown()) and 10 or 1
            local d = { UP = { 0, step }, DOWN = { 0, -step }, LEFT = { -step, 0 }, RIGHT = { step, 0 } }
            if d[key] then
                if self.SetPropagateKeyboardInput then self:SetPropagateKeyboardInput(false) end
                Nudge(self.entry, self, d[key][1], d[key][2])
            elseif self.SetPropagateKeyboardInput then self:SetPropagateKeyboardInput(true) end
        end)
        lib.movers[e.key] = m
    end
    m.entry = e
    m.label:SetText(e.label)
    m:ClearAllPoints(); m:SetAllPoints(e.frame)
    return m
end

local gridFrame
local function ShowGrid(show)
    if show and not gridFrame then
        gridFrame = CreateFrame("Frame", nil, UIParent); gridFrame:SetAllPoints(); gridFrame:SetFrameStrata("BACKGROUND")
        local W, H, step = UIParent:GetWidth(), UIParent:GetHeight(), 64
        for x = 0, W / 2, step do
            for _, sx in ipairs({ W / 2 + x, W / 2 - x }) do
                local t = gridFrame:CreateTexture(nil, "BACKGROUND"); t:SetColorTexture(1, 1, 1, x == 0 and 0.35 or 0.08)
                t:SetPoint("TOPLEFT", sx, 0); t:SetPoint("BOTTOMLEFT", sx, 0); t:SetWidth(1)
            end
        end
        for y = 0, H / 2, step do
            for _, sy in ipairs({ H / 2 + y, H / 2 - y }) do
                local t = gridFrame:CreateTexture(nil, "BACKGROUND"); t:SetColorTexture(1, 1, 1, y == 0 and 0.35 or 0.08)
                t:SetPoint("BOTTOMLEFT", 0, sy); t:SetPoint("BOTTOMRIGHT", 0, sy); t:SetHeight(1)
            end
        end
    end
    if gridFrame then gridFrame:SetShown(show) end
end

lib.unlocked = false
function lib:Unlock(addon)
    if InCombatLockdown() then
        print("|cffff8a3dFree|r: moving frames waits until the end of combat.")
        return false
    end
    for _, key in ipairs(lib.order) do
        local e = lib.entries[key]
        local m = Mover(e)
        m:SetShown(addon == nil or e.addon == addon)
    end
    ShowGrid(true)
    lib.unlocked = addon or true
    return true
end

function lib:Lock()
    for _, m in pairs(lib.movers) do m:Hide() end
    ShowGrid(false)
    lib.unlocked = false
end

function lib:Toggle(addon)
    if lib.unlocked then lib:Lock() else lib:Unlock(addon) end
end

-- 3: every addon's own move mode (its toolbar, grid and movers stay its own), switched together
lib.unlockers = lib.unlockers or {}
function lib:RegisterUnlock(addon, set, get)
    if type(set) == "function" then lib.unlockers[addon] = { set = set, get = get } end
end
function lib:AnyUnlocked()
    for _, u in pairs(lib.unlockers) do
        if u.get then local ok, v = pcall(u.get); if ok and v then return true end end
    end
    return lib.unlocked and true or false
end
function lib:SetAllUnlocked(on)
    if on and InCombatLockdown() then
        print("|cffff8a3dFree|r: moving frames waits until the end of combat.")
        return false
    end
    for addon, u in pairs(lib.unlockers) do
        local ok, err = pcall(u.set, on and true or false)
        if not ok then print("|cffff8a3dFree|r: " .. addon .. ": " .. tostring(err)) end
    end
    if on then
        local any = false
        for _ in pairs(lib.entries) do any = true; break end
        if any then lib:Unlock() end
    else lib:Lock() end
    return true
end
function lib:ToggleAll() return lib:SetAllUnlocked(not lib:AnyUnlocked()) end

-- entering combat locks; the game's Edit Mode opens and closes every mover
if not lib.watcher then
    lib.watcher = CreateFrame("Frame")
    lib.watcher:RegisterEvent("PLAYER_REGEN_DISABLED")
    lib.watcher:SetScript("OnEvent", function() if lib.unlocked then lib:Lock() end end)
    if EventRegistry and EventRegistry.RegisterCallback then
        pcall(EventRegistry.RegisterCallback, EventRegistry, "EditMode.Enter", function() lib:Unlock() end, lib)
        pcall(EventRegistry.RegisterCallback, EventRegistry, "EditMode.Exit", function() lib:Lock() end, lib)
    end
end
