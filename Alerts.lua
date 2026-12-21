-- FreeUnitFrames - alerts (0.14.1, WORK IN PROGRESS: off by default, General > Alerts).
-- 1) Low health: the player frame flashes (and optionally plays a sound) once each time your health falls under the
--    threshold. It re-arms when health rises above threshold + 5. Health is read only when it is not a secret value:
--    in combat the game may hide it, and then the alert stays silent (nothing is guessed).
-- 2) Distance arrows: a party / raid member out of interaction range (UnitInRange == false, a plain boolean) gets an
--    arrow beside its frame. The arrow points at the member when UnitPosition gives both positions on the same map;
--    otherwise it is a plain arrow without direction. Direction sign is untested in game.
-- Nothing here touches protected frames: only our own child frames are created and shown / hidden.

local ADDON, ns = ...
ns.Print = ns.Print or function(m) print("|cffff8a3dFreeUnitFrames|r: " .. m) end

local oUF = ns.oUF

ns.ALERT_DEFAULTS = {
    lowHealth = false,      -- flash the player frame when health is low
    lowThreshold = 30,      -- percent
    lowFlash = true,        -- the flash itself
    lowSound = false,       -- a sound with it
    arrows = false,         -- arrows toward party / raid members out of range
}

local function A()
    local g = ns.Global and ns.Global()
    if not g then return ns.ALERT_DEFAULTS end
    g.alerts = g.alerts or {}
    for k, v in pairs(ns.ALERT_DEFAULTS) do if g.alerts[k] == nil then g.alerts[k] = v end end
    return g.alerts
end
ns.AlertSettings = A

-- a value the client may hide in combat: returns it when it is readable, else nil
local function Plain(v)
    if v == nil then return nil end
    if oUF and oUF.NotSecretValue then
        local ok, plain = pcall(oUF.NotSecretValue, oUF, v)
        if not ok or not plain then return nil end
    end
    return v
end

-- ------------------------------------------------------------ low health
local function HealthPct(unit)
    local curve = CurveConstants and CurveConstants.ScaleTo100
    if UnitHealthPercent and curve then
        local ok, p = pcall(UnitHealthPercent, unit, true, curve)
        p = ok and Plain(p)
        if p then return p end
    end
    local ok1, cur = pcall(UnitHealth, unit)
    local ok2, mx = pcall(UnitHealthMax, unit)
    cur, mx = ok1 and Plain(cur), ok2 and Plain(mx)
    if cur and mx and mx > 0 then return cur / mx * 100 end
    return nil
end

local function Flash(f)
    if f.fufLowFlash then return f.fufLowFlash end
    local g = CreateFrame("Frame", nil, f)
    g:SetAllPoints(f)
    g:SetFrameLevel(f:GetFrameLevel() + 9)
    g:EnableMouse(false)
    local t = g:CreateTexture(nil, "OVERLAY")
    t:SetAllPoints(g)
    t:SetColorTexture(1, 0.1, 0.1, 1)
    g.tex = t
    g.t0 = 0
    g:Hide()
    g:SetScript("OnUpdate", function(self, dt)
        self.t0 = self.t0 + dt
        local s = self.t0
        if s >= 1.5 then self:Hide(); return end
        -- three quick pulses that fade out
        self.tex:SetAlpha(0.45 * (1 - s / 1.5) * math.abs(math.sin(s * math.pi * 3)))
    end)
    f.fufLowFlash = g
    return g
end

local function Sound()
    pcall(PlaySound, (SOUNDKIT and SOUNDKIT.RAID_WARNING) or 8959, "Master")
end

local function LowAlert()
    local a = A()
    local f = _G["FreeUnitFrames_player"]
    if a.lowFlash and f then
        local g = Flash(f)
        g.t0 = 0
        g:Show()
    end
    if a.lowSound then Sound() end
end

local low = false   -- true while below the threshold: one alert per crossing
function ns.CheckLowHealth()
    local a = A()
    if not a.lowHealth then low = false; return end
    local p = HealthPct("player")
    if not p then return end   -- secret or unknown: keep the state, say nothing
    local th = tonumber(a.lowThreshold) or 30
    if p <= th then
        if not low then low = true; LowAlert() end
    elseif p > th + 5 then
        low = false
    end
end

local ev = CreateFrame("Frame")
for _, e in ipairs({ "UNIT_HEALTH", "UNIT_MAXHEALTH" }) do pcall(ev.RegisterEvent, ev, e) end
ev:SetScript("OnEvent", function(_, _, unit)
    if unit == "player" then ns.Safe("low health", ns.CheckLowHealth) end
end)

-- ------------------------------------------------------------ distance arrows
local ARROW_TEX = "Interface\\Minimap\\ROTATING-MINIMAPGUIDEARROW"

local function Arrow(f)
    if f.fufArrow then return f.fufArrow end
    local g = CreateFrame("Frame", nil, f)
    g:SetSize(20, 20)
    g:SetPoint("LEFT", f, "RIGHT", 4, 0)
    g:SetFrameLevel(f:GetFrameLevel() + 10)
    g:EnableMouse(false)
    local t = g:CreateTexture(nil, "OVERLAY")
    t:SetAllPoints(g)
    t:SetTexture(ARROW_TEX)
    t:SetVertexColor(1, 0.54, 0.24, 1)   -- the suite's accent
    g.tex = t
    g:Hide()
    f.fufArrow = g
    return g
end

-- atan2 written out: math.atan2 is missing from Lua 5.4 (the test client), math.atan takes one argument here
local function Atan2(y, x)
    if x > 0 then return math.atan(y / x) end
    if x < 0 then return math.atan(y / x) + (y >= 0 and math.pi or -math.pi) end
    if y > 0 then return math.pi / 2 elseif y < 0 then return -math.pi / 2 end
    return 0
end

-- angle from the player's facing to the unit, in radians (counter-clockwise), or nil when not reliable.
-- UnitPosition returns (y, x, z, instance) as HereBeDragons reads it: y is north-south, x east-west.
local function Bearing(unit)
    if not (UnitPosition and GetPlayerFacing) then return nil end
    local ok1, py, px, _, pm = pcall(UnitPosition, "player")
    local ok2, my, mx, _, mm = pcall(UnitPosition, unit)
    local ok3, face = pcall(GetPlayerFacing)
    if not (ok1 and ok2 and ok3) then return nil end
    py, px, pm = Plain(py), Plain(px), Plain(pm)
    my, mx, mm = Plain(my), Plain(mx), Plain(mm)
    face = Plain(face)
    if not (py and px and my and mx and face and pm and mm) or pm ~= mm then return nil end
    local dy, dx = my - py, mx - px
    if dy * dy + dx * dx < 0.25 then return 0 end   -- same spot
    -- forward vector of the player, in the same (y, x) axes; the sign of x is to be checked in game
    local fy, fx = math.cos(face), -math.sin(face)
    local cross = fy * dx - fx * dy
    local dot = fy * dy + fx * dx
    return Atan2(cross, dot)
end

function ns.UpdateArrows()
    local on = A().arrows
    for _, f in ipairs(ns.GroupFrames and ns.GroupFrames() or {}) do
        local unit = f.unit or (f.GetAttribute and f:GetAttribute("unit"))
        local show = false
        if on and unit and unit ~= "player" and UnitExists(unit) and f:IsVisible() then
            local ok, inR, checked = pcall(UnitInRange, unit)
            -- and/or would turn a plain false into nil: test the pcall result first
            local inRange, known = nil, nil
            if ok then inRange, known = Plain(inR), Plain(checked) end
            if inRange == false and known then
                local g = Arrow(f)
                local a = Bearing(unit)
                g.tex:SetRotation(a or 0)   -- no reliable position: a plain arrow, no direction
                g:Show()
                show = true
            end
        end
        if not show and f.fufArrow then f.fufArrow:Hide() end
    end
end

-- polled 4 times a second, and only while arrows are on (one more pass after switching them off hides them)
local acc, wasOn = 0, false
local tick = CreateFrame("Frame")
tick:SetScript("OnUpdate", function(_, dt)
    acc = acc + dt
    if acc < 0.25 then return end
    acc = 0
    local on = A().arrows and true or false
    if on or wasOn then
        wasOn = on
        ns.Safe("arrows", ns.UpdateArrows)
    end
end)
