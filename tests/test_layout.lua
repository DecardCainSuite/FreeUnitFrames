-- Opens every page of the options, in each of its states, at four widths (narrow Free Hub, natural, wide): no text or
-- control may cover another one, run out of the page or go under the footer.
World(); Login()
NS.SetProfile("Free UI", NS.CurrentProfile()); NS.ApplyLayoutPreset("freeui")
NS.GetDB().previewHidden = true
NS.ToggleConfig(); Settle()
local win = FreeUnitFramesOptions
local S = NS.OptionsState
-- the game rounds the width of small letters up: measured on a picture of the game, sizes 11 and 13
local function WIDE(size) return size <= 11 and 1.2 or size <= 12 and 1.12 or 1.05 end

-- widths of the letters of Arial Narrow, from the space on, in thousandths of the size
local LETTERS = { 228,228,291,456,456,729,547,157,273,273,319,479,228,273,228,228,456,456,456,456,456,456,456,456,456,456,228,228,479,479,479,456,832,547,547,592,592,547,501,638,592,228,410,547,456,683,592,638,547,638,592,547,501,592,547,774,547,547,501,228,228,228,385,456,273,456,456,410,456,456,228,456,456,182,182,410,182,683,456,456,456,456,273,410,228,456,410,592,410,410,410,274,213,274,479 }
MeasureText = function(t, size)
    local w = 0
    for c in t:gmatch("[%z\1-\127\194-\244][\128-\191]*") do w = w + (LETTERS[c:byte() - 31] or 500) end
    return w / 1000 * size * WIDE(size)
end

local function parentOf(a, b) while b do if b == a then return true end b = b._parent end end
local function name(r)
    if r._kind == "FontString" then return '"' .. (r._text or ""):sub(1, 44) .. '"' end
    for _, x in ipairs(r._regions or {}) do if x._kind == "FontString" and x._text and x._text ~= "" then return r._kind .. ' "' .. x._text:sub(1, 30) .. '"' end end
    local row = r._parent
    for _, x in ipairs(row and row._regions or {}) do if x._kind == "FontString" and x._text and x._text ~= "" then return r._kind .. ' of "' .. x._text:sub(1, 30) .. '"' end end
    return r._kind
end
local cut = {}
local function collect()
    local out, scale = {}, win:GetEffectiveScale()
    local function text(r)
        if not r._shown or not r._text or r._text == "" or (r._alpha or 1) == 0 then return end
        local q = Rect(r)
        local w = r:GetStringWidth() * scale
        if r._limit then
            if r._wordWrap == false and w > q.r - q.l + 1 then cut[r._text] = true end
            w = math.min(w, q.r - q.l)
        end
        local j = r._justifyH or "CENTER"
        local l = j == "LEFT" and q.l or j == "RIGHT" and q.r - w or (q.l + q.r - w) / 2
        local h = r:GetStringHeight() * scale
        local m = (q.t + q.b) / 2
        out[#out + 1] = { r = r, l = l, rr = l + w, t = m + h / 2 - 1, b = m - h / 2 + 1 }
    end
    local function walk(f)
        if not f._shown then return end
        local k = f._kind
        if f ~= win and (k == "Button" or k == "EditBox" or k == "Slider") then
            local q = Rect(f)
            if q.r - q.l > 1 then out[#out + 1] = { r = f, l = q.l, rr = q.r, t = q.t, b = q.b } end
        end
        for _, r in ipairs(f._regions) do if r._kind == "FontString" then text(r) end end
        for _, c in ipairs(f._children) do walk(c) end
    end
    walk(win)
    return out
end
local seen, bad, views, W0 = {}, 0, 0, win:GetWidth()
local function report(where, what)
    if seen[what] then return end
    seen[what] = true; bad = bad + 1; io.write(where, ": ", what, "\n")
end
local footer
for _, f in ipairs(win._children) do for _, b in ipairs(f._children) do for _, r in ipairs(b._regions) do if r._text == "Unlock" then footer = f end end end end
local function measure(where, widths)
    for _, w in ipairs(widths) do
        win:SetSize(w, 720); win:Refresh(); Settle(); views = views + 1
        local at = where .. " (" .. w .. ")"
        local L, q = collect(), Rect(win)
        for i, a in ipairs(L) do
            if a.b < q.b + 59 and not parentOf(footer, a.r) then report(at, name(a.r) .. " under the footer") end
            if a.r._kind == "EditBox" and a.rr - a.l < 40 then report(at, name(a.r) .. " too small to type in") end
            if a.l < q.l - 1 or a.rr > q.r + 1 or a.b < q.b - 1 then report(at, name(a.r) .. " out of the window") end
            for j = i + 1, #L do
                local b = L[j]
                if math.min(a.rr, b.rr) - math.max(a.l, b.l) > 1.5 and math.min(a.t, b.t) - math.max(a.b, b.b) > 1.5
                    and not parentOf(a.r, b.r) and not parentOf(b.r, a.r) then
                    report(at, name(a.r) .. " x " .. name(b.r))
                end
            end
        end
    end
end
-- the page as it is, then with each of its switches turned over: some rows come and go with them
local function look(where)
    measure(where, { W0 - 164, W0, 1232, 1600 })
    local sw = {}
    local function walk(f)
        if not f._shown then return end
        if f._kind == "Button" and f._w == 34 and f._h == 18 and f._scripts.OnClick then sw[#sw + 1] = f end
        for _, c in ipairs(f._children) do walk(c) end
    end
    walk(win)
    for _, b in ipairs(sw) do
        b:Click(); measure(where .. " + " .. name(b), { W0 - 164, 1232 })
        b:Click()
    end
end
local function says(b, label)
    for _, r in ipairs(b._regions) do if r._kind == "FontString" and r._text == label then return true end end
    if type(b.name) == "table" and b.name._text == label then return true end
end
local function Press(label)
    local hit
    local function walk(f)
        if hit or not f._shown then return end
        if f._scripts and f._scripts.OnClick and says(f, label) then hit = f; return end
        for _, c in ipairs(f._children) do walk(c) end
    end
    walk(win)
    if hit then hit:Click(); Settle() end
    return hit ~= nil
end
-- the settings that show or hide rows, tried one after the other
local function each(root, path, values, fn)
    local was = NS.GetPath(root, path)
    if was == nil then return end
    for _, v in ipairs(values) do NS.SetPath(root, path, v); fn(path .. "=" .. tostring(v)) end
    NS.SetPath(root, path, was)
end

for _, g in ipairs({ "Media, frames, profiles", "Healer (work in progress)", "Alerts" }) do
    Press("General"); if Press(g) then look("General > " .. g) else report("General", "no page " .. g) end
end
for _, u in ipairs(NS.UNITS) do
    Press(NS.UNIT_SHORT[u])
    local c = NS.Unit(u)
    local function on(tab, fn) if Press(tab) then fn(u .. " > " .. tab) end end
    on("Frame", function(t)
        look(t)
        each(c, "border.mode", { "INHERIT", "SHOW", "HIDE" }, function(s) look(t .. " " .. s) end)
        each(c, "attachTo", { "player" }, function(s) look(t .. " " .. s) end)
        if u ~= "player" then c.attachTo = "player"; look(t .. " attached"); c.attachTo = nil end
    end)
    on("Portrait", function(t) look(t); each(c, "portrait.enable", { true }, function(s) each(c, "portrait.style", { "3D", "2D", "class" }, function(s2) look(t .. s2) end); look(t .. s) end) end)
    on("Bars", function(t) look(t)
        each(c, "health.bgMode", { "dark", "custom", "class", "CUSTOM" }, function(s) look(t .. " " .. s) end)
        each(c, "power.enable", { true, false }, function(s) look(t .. " " .. s) end)
    end)
    on("Texts", function(t)
        for _, k in ipairs({ "name", "health", "power", "level" }) do S.text = k; look(t .. " " .. k) end
        S.text = "name"; if Press("+ Add text") then look(t .. " custom"); Press("Delete") end
    end)
    on("Auras", function(t)
        for _, zones in ipairs({ false, true }) do
            local was = c.zones and c.zones.enable
            if c.zones then c.zones.enable = zones end
            local list = { "buffs", "debuffs", "enchants", "class" }
            if zones then for i = 1, #(c.zones and c.zones.list or {}) do list[#list + 1] = "zones.list." .. i end end
            for _, a in ipairs(list) do for _, v in ipairs({ "layout", "text", "filter" }) do
                S.aura, S.auraView = a, v; look(t .. (zones and " zones " or " blocks ") .. a .. " " .. v)
            end end
            if c.zones then c.zones.enable = was end
        end
        S.aura, S.auraView = "buffs", "layout"
    end)
    on("Castbar", function(t) look(t); each(c, "castbar.enable", { true, false }, function(s) each(c, "castbar.onScreen", { true, false }, function(s2) look(t .. s .. s2) end) end) end)
    on("Detach", function(t) look(t)
        each(c, "power.detach", { "SCREEN", "FRAME", "NONE" }, function(s) each(c, "castbar.onScreen", { true, false }, function(s2) look(t .. s .. s2) end) end)
    end)
    on("Indicators", function(t)
        for _, k in ipairs({ "raidIcon", "leader", "role", "readyCheck", "combat", "resting", "pvp", "classif" }) do S.ind = k; look(t .. " " .. k) end
        S.ind = "raidIcon"
    end)
    on("Happiness", look)
    on("Group", function(t)
        look(t)
        if u == "raid" then for _, d in ipairs(NS.DISPLAYS) do NS.EditDisplay(d); look(t .. " " .. d) end end
    end)
    on("Combo points", function(t)
        local cp = NS.Unit("player").classPower
        for _, st in ipairs({ "BARS", "SQUARES", "CIRCLES", "DIAMONDS", "STARS", "VERTICAL", "TALLY" }) do
            for _, scr in ipairs({ true, false }) do for _, v in ipairs({ "look", "colours", "anim", "place" }) do
                cp.enable, cp.style, cp.onScreen, S.comboView = true, st, scr, v; look(t .. " " .. st .. " " .. v .. tostring(scr))
            end end
        end
    end)
end
for _, e in ipairs(ERR) do bad = bad + 1; io.write("ERROR ", e, "\n") end
for _, e in ipairs(FreeUnitFramesDB.errors or {}) do bad = bad + 1; io.write("ERROR ", e.where, ": ", e.error, "\n") end
for t in pairs(cut) do io.write("cut (whole text in a tooltip): ", t, "\n") end
io.write(views, " views, ", bad, " overlaps or errors\n")
FAILED = bad > 0
