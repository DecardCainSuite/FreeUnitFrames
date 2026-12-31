-- (tests) shared with the other Free addons: the widget layer their pictures are drawn from.
-- A stand-in for the widget layer of the game: frames keep their anchors, sizes, scales, colours and texts, so
-- render.py can draw exactly what the addon's own Lua code laid out. Nothing here knows about any addon.
-- A method that is not implemented does nothing and is listed in MISSING, so nothing is skipped silently.

SCREEN_W, SCREEN_H = 1366, 768
MISSING = {}
strmatch, strfind, strsub, strlower, strupper, strlen, strrep, format, gsub = string.match, string.find, string.sub, string.lower, string.upper, string.len, string.rep, string.format, string.gsub
tinsert, tremove, floor, ceil, max, min, abs = table.insert, table.remove, math.floor, math.ceil, math.max, math.min, math.abs
math.huge = math.huge or 1e308
function wipe(t) for k in pairs(t) do t[k] = nil end return t end
function tContains(t, v) for _, x in ipairs(t) do if x == v then return true end end return false end
function strtrim(s) return (s:gsub("^%s+", ""):gsub("%s+$", "")) end
function strsplit(sep, s)
    local out, pos = {}, 1
    while true do
        local a, b = s:find(sep, pos, true)
        if not a then out[#out + 1] = s:sub(pos); break end
        out[#out + 1] = s:sub(pos, a - 1); pos = b + 1
    end
    return unpack(out)
end
function hooksecurefunc(a, b, c)
    local t, name, fn = a, b, c
    if type(a) == "string" then t, name, fn = _G, a, b end
    local old = t[name]
    t[name] = function(...) local r = { old(...) }; fn(...); return unpack(r) end
end

local GEN = 0
local function Touch() GEN = GEN + 1 end
local M = {}
local MT = { __index = function(t, k)
    local m = M[k]
    if m then return m end
    if type(k) == "string" and k:match("^%u%l") and (k:match("^Set") or k:match("^Enable") or k:match("^Register") or k:match("^Unregister") or k:match("^Clear") or k:match("^Raise") or k:match("^Lower")) then
        MISSING[k] = true
        return function() end
    end
end }
local ALL = {}

local function New(kind, name, parent)
    local f = setmetatable({ _kind = kind, _name = name, _parent = parent, _points = {}, _shown = true, _scripts = {}, _children = {}, _regions = {} }, MT)
    return f
end

-- ------------------------------------------------------------ geometry, in screen units
local AX = { TOPLEFT = 0, LEFT = 0, BOTTOMLEFT = 0, TOP = 0.5, CENTER = 0.5, BOTTOM = 0.5, TOPRIGHT = 1, RIGHT = 1, BOTTOMRIGHT = 1 }
local AY = { TOPLEFT = 1, TOP = 1, TOPRIGHT = 1, LEFT = 0.5, CENTER = 0.5, RIGHT = 0.5, BOTTOMLEFT = 0, BOTTOM = 0, BOTTOMRIGHT = 0 }
local function Scale(f) local s = 1; while f do s = s * (f._scale or 1); f = f._parent end return s end
MeasureText = function(text, size) return #text * size * 0.45 end     -- replaced by render.py
local function Plain(s)
    local w = 0
    s = s:gsub("|T[^:|]*:(%d+):?(%d*)[^|]*|t", function(h, ww) w = w + (tonumber(ww) or tonumber(h)) return "" end)
    return s:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|H.-|h", ""):gsub("|h", ""), w
end
local function LineWidth(s, f) local p, w = Plain(s); return w + MeasureText(p, f._font and f._font[2] or 12, f._font and f._font[3] or "") end
-- the lines of a text once wrapped to a width (nil = no limit)
function WrapText(f, width)
    local out = {}
    for para in ((f._text or "") .. "\n"):gmatch("(.-)\n") do
        if width and width > 0 and f._wordWrap ~= false and LineWidth(para, f) > width + 0.5 then
            local cur
            for word in para:gmatch("%S+") do
                local try = cur and (cur .. " " .. word) or word
                if cur and LineWidth(try, f) > width then out[#out + 1] = cur; cur = word else cur = try end
            end
            out[#out + 1] = cur or ""
        else out[#out + 1] = para end
    end
    return out
end
LINE = 1.17
local busy = {}
function Rect(f)
    if f._gen == GEN and f._rect then return f._rect end
    if f._isRoot then return { l = 0, r = SCREEN_W, b = 0, t = SCREEN_H } end
    if f._isBar then                      -- a status bar's texture covers the filled part
        local p = f._parent
        local q, a, b = Rect(p), p:GetMinMaxValues()
        local fr = b > a and math.max(0, math.min(1, ((p._value or 0) - a) / (b - a))) or 0
        f._rect, f._gen = { l = q.l, r = q.l + (q.r - q.l) * fr, t = q.t, b = q.b }, GEN
        return f._rect
    end
    if busy[f] then error("anchor loop: " .. tostring(f._name or f._kind)) end
    busy[f] = true
    local s = Scale(f)
    local pr = f._parent and Rect(f._parent) or { l = 0, r = SCREEN_W, b = 0, t = SCREEN_H }
    local L, R, CX, T, B, CY
    local ps = f._points
    if f._isScrollChild then
        ps = {}
        L = pr.l; T = pr.t + (f._parent._vscroll or 0) * s
    end
    for _, p in ipairs(ps) do
        local rel = p.rel and Rect(p.rel) or pr
        local x = rel.l + (rel.r - rel.l) * AX[p.relPoint] + p.x * s
        local y = rel.b + (rel.t - rel.b) * AY[p.relPoint] + p.y * s
        local ax, ay = AX[p.point], AY[p.point]
        if ax == 0 then L = x elseif ax == 1 then R = x else CX = x end
        if ay == 0 then B = y elseif ay == 1 then T = y else CY = y end
    end
    local w, h = f._w and f._w * s, f._h and f._h * s
    if L and R then w = R - L end
    if T and B then h = T - B end
    if f._kind == "FontString" or (f._kind == "EditBox" and f._multiLine) then
        if not w or w == 0 then
            local mw = 0
            for line in ((f._text or "") .. "\n"):gmatch("(.-)\n") do mw = math.max(mw, LineWidth(line, f)) end
            w = mw * s; f._limit = nil
        else f._limit = w / s end
        if not h or h == 0 then h = #WrapText(f, f._limit) * (f._font and f._font[2] or 12) * LINE * s end
    end
    w, h = w or 0, h or 0
    if not L then L = R and (R - w) or CX and (CX - w / 2) or pr.l end
    if not T then T = B and (B + h) or CY and (CY + h / 2) or pr.t end
    local r = { l = L, r = L + w, t = T, b = T - h }
    f._placed = #f._points > 0 or f._isScrollChild
    f._rect, f._gen = r, GEN
    busy[f] = nil
    return r
end

function M:SetPoint(point, a, b, c, d)
    Touch()
    local p = { point = point, relPoint = point, x = 0, y = 0 }
    if type(a) == "string" and not AX[a] then a = _G[a] end
    if type(a) == "table" then
        p.rel = a
        if type(b) == "string" then p.relPoint, p.x, p.y = b, c or 0, d or 0 else p.x, p.y = b or 0, c or 0 end
    elseif type(b) == "string" then p.relPoint, p.x, p.y = b, c or 0, d or 0     -- SetPoint(point, nil, relPoint, x, y)
    elseif type(a) == "string" then p.relPoint, p.x, p.y = a, b or 0, c or 0
    else p.x, p.y = a or 0, b or 0 end
    for i, q in ipairs(self._points) do if q.point == point then self._points[i] = p; return end end
    self._points[#self._points + 1] = p
end
function M:ClearAllPoints() Touch(); self._points = {} end
function M:SetAllPoints(rel) self:ClearAllPoints(); self:SetPoint("TOPLEFT", rel, "TOPLEFT", 0, 0); self:SetPoint("BOTTOMRIGHT", rel, "BOTTOMRIGHT", 0, 0) end
function M:GetNumPoints() return #self._points end
function M:GetPoint(i) local p = self._points[i or 1]; if p then return p.point, p.rel or self._parent, p.relPoint, p.x, p.y end end
function M:SetSize(w, h) Touch(); self._w, self._h = w, h or w end
function M:SetWidth(w) Touch(); self._w = w end
function M:SetHeight(h) Touch(); self._h = h end
function M:GetWidth() local r = Rect(self); return (r.r - r.l) / Scale(self) end
function M:GetHeight() local r = Rect(self); return (r.t - r.b) / Scale(self) end
function M:GetSize() return self:GetWidth(), self:GetHeight() end
function M:GetRect() return self:GetLeft(), self:GetBottom(), self:GetWidth(), self:GetHeight() end
function M:GetLeft() return Rect(self).l / Scale(self) end
function M:GetRight() return Rect(self).r / Scale(self) end
function M:GetTop() return Rect(self).t / Scale(self) end
function M:GetBottom() return Rect(self).b / Scale(self) end
function M:GetCenter() local r, s = Rect(self), Scale(self); return (r.l + r.r) / 2 / s, (r.t + r.b) / 2 / s end
function M:SetScale(s) Touch(); self._scale = s end
function M:GetScale() return self._scale or 1 end
function M:GetEffectiveScale() return Scale(self) end

-- ------------------------------------------------------------ state
local function Run(f, name, ...) local s = f._scripts and f._scripts[name]; if s then return s(f, ...) end end
RunScript = Run
function M:IsVisible() local f = self; while f do if not f._shown then return false end; f = f._parent end return true end
local function Tell(f, name) if f._shown then for _, c in ipairs(f._children or {}) do if c._shown then Run(c, name); Tell(c, name) end end end end
function M:Show() if self._shown then return end; self._shown = true; if self:IsVisible() then Run(self, "OnShow"); Tell(self, "OnShow") end end
function M:Hide() if not self._shown then return end; local v = self:IsVisible(); self._shown = false; if v then Run(self, "OnHide") end end
function M:SetShown(v) if v then self:Show() else self:Hide() end end
function M:IsShown() return self._shown end
function M:SetAlpha(a) self._alpha = a end
function M:GetAlpha() return self._alpha or 1 end
function M:SetParent(p)
    Touch()
    if self._parent then for i, c in ipairs(self._parent._children) do if c == self then table.remove(self._parent._children, i) break end end end
    self._parent = p
    if p then p._children[#p._children + 1] = self; if self._level then self:SetFrameLevel(p._level + 1) end end
end
function M:GetParent() return self._parent end
function M:GetChildren() return unpack(self._children or {}) end
function M:GetRegions() return unpack(self._regions or {}) end
function M:GetName() return self._name end
function M:GetObjectType() return self._kind end
function M:IsObjectType(t) return self._kind == t end
function M:SetID(i) self._id = i end
function M:GetID() return self._id or 0 end
function M:SetFrameStrata(s) self._strata = s end
function M:GetFrameStrata() return self._strata or (self._parent and self._parent:GetFrameStrata()) or "MEDIUM" end
-- a frame starts one level above its parent; moving a frame moves its children by as much
local function Shift(f, d) f._level = f._level + d; for _, c in ipairs(f._children) do Shift(c, d) end end
function M:SetFrameLevel(l) Shift(self, l - self._level) end
function M:GetFrameLevel() return self._level end
function M:SetClipsChildren(v) self._clips = v end
function M:SetScript(n, fn) self._scripts[n] = fn end
function M:GetScript(n) return self._scripts[n] end
function M:HookScript(n, fn) local old = self._scripts[n]; self._scripts[n] = old and function(...) old(...); fn(...) end or fn end
function M:RegisterEvent(e) self._events = self._events or {}; self._events[e] = true; return true end
function M:UnregisterEvent(e) if self._events then self._events[e] = nil end end
function M:UnregisterAllEvents() self._events = nil end
function M:SetAttribute(k, v) self._attrs = self._attrs or {}; self._attrs[k] = v end
function M:GetAttribute(k) return self._attrs and self._attrs[k] end
function M:SetEnabled(v) self._enabled = v and true or false end
function M:Enable() self._enabled = true end
function M:Disable() self._enabled = false end
function M:IsEnabled() return self._enabled ~= false end
function M:IsMouseOver() return false end
function M:StartMoving() end
function M:StopMovingOrSizing() end
function M:IsForbidden() return false end
function M:IsProtected() return false end
function M:Click(b) Run(self, "OnClick", b or "LeftButton") end

-- ------------------------------------------------------------ textures
function M:SetTexture(t) self._texture = t; if t == nil then self._color = nil; self._empty = true else self._empty = nil; self._color = nil end end
function M:GetTexture() return self._texture end
function M:SetColorTexture(r, g, b, a) self._texture, self._empty, self._color = nil, nil, { r, g, b, a or 1 } end
function M:SetVertexColor(r, g, b, a) self._vcolor = { r, g, b, a or 1 } end
function M:GetVertexColor() return unpack(self._vcolor or { 1, 1, 1, 1 }) end
function M:SetTexCoord(...) self._texcoord = { ... } end
function M:SetRotation(r) self._rotation = r end
function M:SetBlendMode(b) self._blend = b end
function M:SetDesaturated(v) self._desat = v and true or false end
function M:SetDrawLayer(l, s) self._layer, self._sub = l, s or 0 end

-- ------------------------------------------------------------ texts
function M:SetFont(p, s, fl) Touch(); self._font = { p, s, fl or "" }; return true end
function M:GetFont() if self._font then return unpack(self._font) end end
function M:SetText(t)
    Touch()
    if self._kind == "Button" and not self._fs then self._fs = self:CreateFontString(); self._fs:SetPoint("CENTER"); self._fs:SetFont("Fonts\\FRIZQT__.TTF", 12, "") end
    if self._fs then self._fs:SetText(t) return end
    self._text = t ~= nil and tostring(t) or ""
    if self._kind == "EditBox" then Run(self, "OnTextChanged", false) end
end
function M:SetFormattedText(f, ...) self:SetText(f:format(...)) end
function M:GetText() return self._text end
function M:SetTextColor(r, g, b, a) if type(r) == "table" then r, g, b, a = unpack(r) end self._color = { r, g, b, a or 1 } end
function M:GetTextColor() return unpack(self._color or { 1, 1, 1, 1 }) end
function M:SetJustifyH(j) self._justifyH = j end
function M:SetJustifyV(j) self._justifyV = j end
function M:SetWordWrap(v) Touch(); self._wordWrap = v end
function M:SetShadowOffset(x, y) self._shadow = x ~= 0 or y ~= 0 end
function M:GetStringWidth() local w = 0; for l in ((self._text or "") .. "\n"):gmatch("(.-)\n") do w = math.max(w, LineWidth(l, self)) end return w end
function M:GetStringHeight() local r = Rect(self); return #WrapText(self, self._limit) * (self._font and self._font[2] or 12) * LINE end
function M:SetTextInsets(l, r) self._insets = { l, r } end
function M:SetMultiLine(v) self._multiLine = v end
function M:HasFocus() return self._focus or false end
function M:SetFocus() self._focus = true; Run(self, "OnEditFocusGained") end
function M:ClearFocus() if self._focus then self._focus = false; Run(self, "OnEditFocusLost") end end
function M:HighlightText() end

-- ------------------------------------------------------------ bars, sliders, scroll frames
function M:SetMinMaxValues(a, b) Touch(); self._minv, self._maxv = a, b end
function M:GetMinMaxValues() return self._minv or 0, self._maxv or 1 end
function M:SetValue(v) Touch(); local old = self._value; self._value = v; if self._kind == "Slider" and old ~= v then Run(self, "OnValueChanged", v) end end
function M:GetValue() return self._value or 0 end
function M:SetStatusBarTexture(t) if not self._bar then self._bar = self:CreateTexture(nil, "ARTWORK"); self._bar._isBar = true; self._bar._empty = nil end self._bar._texture = t end
function M:GetStatusBarTexture() return self._bar end
function M:SetStatusBarColor(r, g, b, a) if not self._bar then self:SetStatusBarTexture("Interface\\Buttons\\WHITE8x8") end self._bar._vcolor = { r, g, b, a or 1 } end
function M:SetThumbTexture(t) self._thumb = self._thumb or self:CreateTexture(nil, "OVERLAY"); self._thumb._isThumb = true; self._thumb._empty = nil; self._thumb._texture = t end
function M:GetThumbTexture() return self._thumb end
function M:SetScrollChild(c) Touch(); if c._parent ~= self then c:SetParent(self) end c._isScrollChild = true; self._scrollChild = c; self._clips = true end
function M:SetVerticalScroll(v) Touch(); self._vscroll = v end
function M:GetVerticalScroll() return self._vscroll or 0 end
function M:GetVerticalScrollRange() return 0 end
function M:SetNormalTexture(t) self._nt = self._nt or self:CreateTexture(nil, "ARTWORK"); self._nt:SetAllPoints(); self._nt:SetTexture(t) end
function M:GetNormalTexture() return self._nt end
function M:SetHighlightTexture(t) self._ht = self._ht or self:CreateTexture(nil, "HIGHLIGHT"); self._ht:SetAllPoints(); self._ht:SetTexture(t) end
function M:GetHighlightTexture() return self._ht end

function M:CreateTexture(name, layer, template, sub)
    local t = New("Texture", name, self); t._layer, t._sub, t._empty = layer or "ARTWORK", sub or 0, true
    self._regions[#self._regions + 1] = t
    return t
end
-- a line between two anchored points
function M:CreateLine(name, layer)
    local t = New("Line", name, self); t._layer, t._sub = layer or "ARTWORK", 0
    self._regions[#self._regions + 1] = t
    return t
end
function M:SetStartPoint(p, rel, x, y) Touch(); self._from = { p, rel, x or 0, y or 0 } end
function M:SetEndPoint(p, rel, x, y) Touch(); self._to = { p, rel, x or 0, y or 0 } end
function M:SetThickness(v) self._thick = v end
function M:CreateFontString(name, layer)
    local t = New("FontString", name, self); t._layer, t._sub, t._text = layer or "ARTWORK", 0, ""
    self._regions[#self._regions + 1] = t
    return t
end

NO_FRAME = { AuraContainer = true }          -- frame types a scene cannot provide (their content comes from the game)
function CreateFrame(kind, name, parent, template)
    if NO_FRAME[kind] then error("unknown frame type " .. kind) end
    local f = New(kind, name, parent)
    if parent then parent._children[#parent._children + 1] = f end
    f._level = parent and parent._level + 1 or 0
    if name then _G[name] = f end
    ALL[#ALL + 1] = f
    if template == "UIPanelScrollFrameTemplate" then     -- its two arrows (grey: nothing to scroll)
        for _, d in ipairs({ { "Up", "TOPLEFT", "TOPRIGHT" }, { "Down", "BOTTOMLEFT", "BOTTOMRIGHT" } }) do
            local b = CreateFrame("Button", nil, f); b:SetSize(18, 16); b:SetPoint(d[2], f, d[3], 5, 0)
            local t = b:CreateTexture(nil, "ARTWORK"); t:SetAllPoints(); t:SetTexture("Interface\\Buttons\\UI-ScrollBar-Scroll" .. d[1] .. "Button-Disabled"); t:SetTexCoord(0.2, 0.8, 0.25, 0.75)
        end
    end
    if kind == "ItemButton" then            -- the game's bag button: icon, count, quality border
        f.icon = f:CreateTexture(nil, "BORDER"); f.icon:SetAllPoints()
        f.Count = f:CreateFontString(nil, "ARTWORK"); f.Count._sub = 2; f.Count:SetFont("Fonts\\ARIALN.TTF", 14, "OUTLINE"); f.Count:SetPoint("BOTTOMRIGHT", -5, 2)
        f.IconBorder = f:CreateTexture(nil, "OVERLAY"); f.IconBorder:SetAllPoints(); f.IconBorder:SetTexture("Interface\\Common\\WhiteIconFrame"); f.IconBorder:Hide()
    end
    return f
end
UIParent = CreateFrame("Frame", "UIParent"); UIParent._isRoot = true
UISpecialFrames, StaticPopupDialogs, SlashCmdList = {}, {}, {}

-- the game's functions on its item buttons
function SetItemButtonTexture(b, t) if t then b.icon:SetTexture(t); b.icon:Show() else b.icon:Hide() end end
function SetItemButtonCount(b, n) if n and n > 1 then b.Count:SetText(n); b.Count:Show() else b.Count:Hide() end end
function SetItemButtonDesaturated(b, v) b.icon:SetDesaturated(v) end
function SetItemButtonQuality(b, q)
    local c = q and ITEM_QUALITY_COLORS[q]
    if c then b.IconBorder:SetVertexColor(c.r, c.g, c.b); b.IconBorder:Show() else b.IconBorder:Hide() end
end

-- the game's tooltip: a plain dark box, filled by the addon's own lines
do
    local tt = CreateFrame("GameTooltip", "GameTooltip", UIParent)
    tt._shown = false; tt:SetFrameStrata("TOOLTIP")
    local edge = tt:CreateTexture(nil, "BACKGROUND", nil, -8); edge:SetPoint("TOPLEFT"); edge:SetPoint("BOTTOMRIGHT"); edge:SetColorTexture(0.36, 0.37, 0.42, 1)
    local bg = tt:CreateTexture(nil, "BACKGROUND", nil, -7); bg:SetPoint("TOPLEFT", 1, -1); bg:SetPoint("BOTTOMRIGHT", -1, 1); bg:SetColorTexture(0.035, 0.037, 0.05, 1)
    tt.lines = {}
    local function Clear() for _, l in ipairs(tt.lines) do l[1]:Hide(); l[2]:Hide() end tt.n, tt.wrapAt = 0, nil end
    Clear()
    function tt:SetOwner(o, a) Clear(); self._owner, self._anchor = o, a end
    function tt:IsOwned(o) return self._owner == o end
    function tt:AddDoubleLine(l, r, r1, g1, b1, r2, g2, b2)
        self.n = self.n + 1
        local e = self.lines[self.n]
        if not e then
            e = { self:CreateFontString(nil, "ARTWORK"), self:CreateFontString(nil, "ARTWORK") }
            for _, fs in ipairs(e) do fs:SetFont("Fonts\\FRIZQT__.TTF", 12, "") end
            self.lines[self.n] = e
        end
        e.wrap = nil
        e[1]:SetText(l or ""); e[2]:SetText(r or "")
        e[1]:SetTextColor(r1 or 1, g1 or 0.82, b1 or 0); e[2]:SetTextColor(r2 or 1, g2 or 0.82, b2 or 0)
        e[1]:Show(); e[2]:SetShown(r ~= nil)
    end
    function tt:AddLine(t, r, g, b, wrap) self:AddDoubleLine(t, nil, r, g, b); self.lines[self.n].wrap = wrap end
    function tt:Show()
        self._shown = true
        local w = 60
        for i = 1, self.n do
            local e = self.lines[i]
            for _, fs in ipairs(e) do fs:SetFont("Fonts\\FRIZQT__.TTF", i == 1 and 14 or 12, "") ; fs:SetJustifyH("LEFT") end
            local x = e[1]:GetStringWidth() + (e[2]._shown and e[2]:GetStringWidth() + 24 or 0)
            w = math.max(w, e.wrap and math.min(x, 230) or x)
        end
        local y = -9
        for i = 1, self.n do
            local e = self.lines[i]
            e[1]:ClearAllPoints(); e[1]:SetPoint("TOPLEFT", 10, y); e[1]._w = nil
            if e.wrap then e[1]:SetWidth(w) end
            e[2]:ClearAllPoints(); e[2]:SetPoint("TOPRIGHT", self, "TOPRIGHT", -10, y)
            y = y - e[1]:GetStringHeight() - 2.5
        end
        self:SetSize(w + 20, -y + 7)
        self:ClearAllPoints()
        if self._owner then
            local a = self._anchor
            if a == "ANCHOR_RIGHT" then self:SetPoint("BOTTOMLEFT", self._owner, "TOPRIGHT")
            elseif a == "ANCHOR_LEFT" then self:SetPoint("BOTTOMRIGHT", self._owner, "TOPLEFT")
            elseif a == "ANCHOR_BOTTOM" then self:SetPoint("TOP", self._owner, "BOTTOM")
            else self:SetPoint("BOTTOM", self._owner, "TOP") end
        end
    end
end

-- ------------------------------------------------------------ time and events
NOW = 1000
TIMERS = {}
function GetTime() return NOW end
CURSOR = { 0, 0 }
function GetCursorPosition() return CURSOR[1], CURSOR[2] end
C_Timer = {
    After = function(s, fn) TIMERS[#TIMERS + 1] = { NOW + s, fn } end,
}
function C_Timer.NewTicker(s, fn)
    local t = { Cancel = function(x) x.off = true end }
    local function again() if not t.off then fn(t); TIMERS[#TIMERS + 1] = { NOW + s, again } end end
    TIMERS[#TIMERS + 1] = { NOW + s, again }
    return t
end
function C_Timer.NewTimer(s, fn) local t = { NOW + s, fn }; t.Cancel = function(x) x[2] = nil end; TIMERS[#TIMERS + 1] = t; return t end
-- moves the clock forward: the timers due run in order, and OnUpdate runs on the shown frames
function Advance(sec, step)
    local stop = NOW + sec
    step = step or 0.05
    while NOW < stop - 1e-6 do
        NOW = NOW + step
        local due = {}
        for i = #TIMERS, 1, -1 do if TIMERS[i][1] <= NOW then table.insert(due, 1, table.remove(TIMERS, i)) end end
        table.sort(due, function(a, b) return a[1] < b[1] end)
        for _, t in ipairs(due) do if t[2] then t[2]() end end
        for i = 1, #ALL do local f = ALL[i]; if f._scripts.OnUpdate and f:IsVisible() then f._scripts.OnUpdate(f, step) end end
    end
end
function Fire(event, ...) for i = 1, #ALL do local f = ALL[i]; local r = f._events and f._events[event]; if r and (r == true or r[1] == (...) or r[2] == (...)) and f._scripts.OnEvent then f._scripts.OnEvent(f, event, ...) end end end
-- sizes settle: OnSizeChanged runs on every frame whose size changed, until nothing moves
function Settle()
    for _ = 1, 8 do
        local moved = false
        for i = 1, #ALL do
            local f = ALL[i]
            if f._scripts.OnSizeChanged then
                local w, h = f:GetSize()
                if math.abs(w - (f._lastW or -1)) > 0.01 or math.abs(h - (f._lastH or -1)) > 0.01 then
                    f._lastW, f._lastH = w, h; moved = true
                    f._scripts.OnSizeChanged(f, w, h)
                end
            end
        end
        if not moved then return end
    end
end

-- ------------------------------------------------------------ what render.py draws
local STRATA = { BACKGROUND = 1, LOW = 2, MEDIUM = 3, HIGH = 4, DIALOG = 5, FULLSCREEN = 6, FULLSCREEN_DIALOG = 7, TOOLTIP = 8 }
local LAYER = { BACKGROUND = 1, BORDER = 2, ARTWORK = 3, OVERLAY = 4 }
function Dump(root)
    local out, n = {}, 0
    local function add(r, alpha, clip, st, lv, layer, sub)
        n = n + 1
        if r._kind == "Line" then
            local s = Scale(r)
            local function at(p) local q = Rect(p[2]); return q.l + (q.r - q.l) * AX[p[1]] + p[3] * s, q.b + (q.t - q.b) * AY[p[1]] + p[4] * s end
            local x1, y1 = at(r._from); local x2, y2 = at(r._to)
            out[#out + 1] = { kind = "Line", l = x1, t = y1, r = x2, b = y2, alpha = alpha * (r._alpha or 1), st = st, lv = lv, la = layer, su = sub, n = n, color = r._color, thick = (r._thick or 1) * s }
            return
        end
        local q, s = Rect(r), Scale(r)
        if r._isBar then
            -- its rect is the filled part (see Rect)
        elseif r._isThumb then
            local p = r._parent; local e = Rect(p); local a, b = p:GetMinMaxValues()
            local w, h = (r._w or 6) * s, (r._h or 16) * s
            local x = e.l + (e.r - e.l - w) * (b > a and ((p._value or a) - a) / (b - a) or 0)
            q = { l = x, r = x + w, t = (e.t + e.b) / 2 + h / 2, b = (e.t + e.b) / 2 - h / 2 }
        elseif not r._placed and r._kind ~= "EditBox" then return end
        local e = { kind = r._kind, l = q.l, r = q.r, t = q.t, b = q.b, alpha = alpha * (r._alpha or 1), clip = clip, st = st, lv = lv, la = layer, su = sub, n = n,
            texture = r._texture, empty = r._empty, color = r._color, vcolor = r._vcolor, texcoord = r._texcoord, rotation = r._rotation, blend = r._blend, desat = r._desat, scale = s }
        if r._kind == "FontString" or r._kind == "EditBox" then
            e.size, e.flags, e.fontPath = r._font and r._font[2] or 12, r._font and r._font[3] or "", r._font and r._font[1] or ""
            e.justify = r._justifyH or (r._kind == "EditBox" and "LEFT" or "CENTER")
            e.justifyV = r._justifyV
            if r._insets then e.l = e.l + r._insets[1] * s; e.r = e.r - r._insets[2] * s end
            e.lines = WrapText(r, r._kind == "EditBox" and not r._multiLine and nil or r._limit)
            e.limit = r._limit
            e.top = r._multiLine
        end
        out[#out + 1] = e
    end
    local function walk(f, alpha, clip, st0, lv0)
        if not f._shown then return end
        alpha = alpha * (f._alpha or 1)
        local st = f._strata and STRATA[f._strata] or st0
        local lv = f._level
        for _, r in ipairs(f._regions) do if r._shown and r._layer ~= "HIGHLIGHT" then add(r, alpha, clip, st, lv, LAYER[r._layer] or 3, r._sub or 0) end end
        if f._kind == "EditBox" then add(f, alpha / (f._alpha or 1), clip, st, lv, 5, 0) end
        local outer = clip
        if f._clips then local q = Rect(f); clip = clip and { l = math.max(q.l, clip.l), r = math.min(q.r, clip.r), t = math.min(q.t, clip.t), b = math.max(q.b, clip.b) } or q end
        for _, c in ipairs(f._children) do walk(c, alpha, (f._scrollChild == nil or c._isScrollChild) and clip or outer, st, lv) end
    end
    walk(root, 1, nil, STRATA[root:GetFrameStrata()] or 3, root:GetFrameLevel() - 1)
    table.sort(out, function(a, b)
        if a.st ~= b.st then return a.st < b.st end
        if a.lv ~= b.lv then return a.lv < b.lv end
        if a.la ~= b.la then return a.la < b.la end
        if a.su ~= b.su then return a.su < b.su end
        -- the game draws a layer's texts above its textures
        if (a.kind == "FontString") ~= (b.kind == "FontString") then return b.kind == "FontString" end
        return a.n < b.n
    end)
    return out
end
