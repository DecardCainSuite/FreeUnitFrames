-- Opens the options window and clicks through the Auras page of every frame: no error, in both displays.
World()
Login()
NS.SetProfile("Free UI", NS.CurrentProfile())
NS.ApplyLayoutPreset("freeui")
NS.ToggleConfig()
Settle()
local bad = 0
-- one of the texts on a button is this one
local function says(b, label)
    for _, r in ipairs({ b:GetRegions() }) do if r.GetText and r:GetObjectType() == "FontString" and r:GetText() == label then return true end end
    if b.name and type(b.name) == "table" and b.name.GetText and b.name:GetText() == label then return true end
end
function Press(label, root)
    local hit
    local function walk(f)
        if hit or not f:IsShown() then return end
        if f._scripts and f._scripts.OnClick and says(f, label) then hit = f; return end
        for _, c in ipairs({ f:GetChildren() }) do walk(c) end
    end
    walk(root or UIParent)
    if not hit then return false end
    hit:Click(); Settle(); return true
end
local n = 0
for _, u in ipairs(NS.UNITS) do
    local name = NS.UNIT_SHORT[u]
    if not Press(name) then bad = bad + 1; io.write("no tab: ", name, "\n") end
    if Press("Auras") then
        for _, mode in ipairs({ "Blocks", "Zones" }) do
            Press(mode)
            local list = { "Buffs", "Debuffs", "Enchants", "Class buffs" }
            if mode == "Zones" then
                list = {}
                for i, z in ipairs(NS.Unit(u).zones.list) do list[i] = z.name end
                if u == "player" then list[#list + 1] = "Weapon enchants" end
                if u == "player" or u == "party" or u == "raid" then list[#list + 1] = "Class buffs" end
            end
            if mode == "Zones" and list[#list] == "Class buffs" then Press("Class buffs"); Press(list[1]) end    -- the page keeps the last choice
            for i, what in ipairs(list) do
                if mode == "Zones" then
                    -- open the list from the name it shows now
                    local open = i > 1 and list[i - 1] or list[1]
                    if i > 1 and not (Press(open) and Press(what)) then bad = bad + 1; io.write("zone not found: ", u, " ", what, "\n") end
                end
                if mode == "Blocks" then Press(what) end
                for _, v in ipairs({ "Layout", "Text", "Filter" }) do if Press(v) then n = n + 1 end end
            end
        end
    else bad = bad + 1; io.write("no Auras page: ", name, "\n") end
end
for _, e in ipairs(ERR) do bad = bad + 1; io.write("ERROR ", e, "\n") end
for _, e in ipairs(FreeUnitFramesDB.errors or {}) do bad = bad + 1; io.write("ERROR ", e.where, ": ", e.error, "\n") end
io.write(n, " views opened, ", bad, " problems\n")
FAILED = bad > 0
