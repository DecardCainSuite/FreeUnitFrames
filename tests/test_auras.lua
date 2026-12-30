-- Aura zones: what each zone shows with the Free UI layout, and that the other settings are left alone.
local n, bad = 0, 0
local function eq(what, got, want)
    n = n + 1
    if got ~= want then bad = bad + 1; io.write("FAIL ", what, "\n   got  ", tostring(got), "\n   want ", tostring(want), "\n") end
end
local function shown(ct)
    local t = {}
    for i, s in ipairs(ct.shown or {}) do t[i] = (s[1].mine and "*" or "") .. s[1].key end
    return table.concat(t, " ")
end
local function zone(f, i) return shown(f.fufZones[i]) end
local function frame(u) return _G["FreeUnitFrames_" .. u] end

World()
Login()
local before = NS.Copy(FreeUnitFramesDB.profiles)
local cur = NS.CurrentProfile()

-- a profile that did not choose the zones keeps its two blocks
eq("zones off by default", NS.ZonesOn(NS.Unit("target")), false)
eq("old profile: no zone frame", #(frame("target").fufZones or {}), 0)
eq("old profile: class buffs off", NS.Unit("player").classBuffs.mode, "OFF")

-- the wizard's profile
NS.SetProfile("Free UI", cur)
NS.ApplyLayoutPreset("freeui")
local party = Members("party", { "party1", "party2", "party3", "party4" })
local raid = Members("raid", { "raid1", "raid2", "raid3", "raid4", "raid5" })
NS.UpdateAll(); DrawAuras()
local p, t, tt, fo = frame("player"), frame("target"), frame("targettarget"), frame("focus")

eq("blocks hidden", tostring(p.Buffs:IsShown()) .. tostring(p.Debuffs:IsShown()), "falsefalse")
eq("player cooldowns", zone(p, 1), "*eva *snd *sprint renew pws")
eq("player debuffs", zone(p, 2), "kidney *band crip")
eq("enemy: my debuffs", zone(t, 1), "*kidney *rup *dp *garrote")
eq("enemy: buffs, rogue", zone(t, 2), "wall shout brage free")
eq("enemy: others' debuffs", zone(t, 3), "sunder ff hmark swp sting clap demo")
eq("target of target", zone(tt, 1), "")
eq("focus debuffs", zone(fo, 1), "*swp *rup")
eq("focus buffs", zone(fo, 2), "barrier")
eq("party defensive", zone(party[1], 1), "wall")
eq("party heals", zone(party[4], 2), "*renew")
eq("party debuffs", zone(party[1], 3), "coa rend")
eq("party boss debuff first", zone(party[3], 3), "bomb")
eq("raid defensive", zone(raid[1], 1), "wall")
eq("raid debuffs, rogue", zone(raid[1], 3), "")

-- a friend on the same frame: other filters, at once, in combat too
COMBAT, SECRETS = true, true
local enemy = U.target
U.target = { name = "Ally", class = "WARRIOR", ally = true, auras = Auras("fort mark renew *rejuv wall *swp sunder bomb crip") }
t:UpdateAllElements("test"); DrawAuras()
eq("friend: buffs", zone(t, 2), "wall *rejuv renew")
eq("friend: my debuffs", zone(t, 1), "*swp")
eq("friend: others", zone(t, 3), "bomb sunder crip")
U.target = enemy
t:UpdateAllElements("test"); DrawAuras()
eq("enemy again", zone(t, 1), "*kidney *rup *dp *garrote")
COMBAT, SECRETS = false, false

-- an aura never shows twice on a frame
for name, f in pairs({ player = p, target = t, focus = fo, p1 = party[1], p4 = party[4] }) do
    local seen = {}
    for _, ct in ipairs(f.fufZones) do for _, s in ipairs(ct.shown) do
        eq(name .. " twice " .. s[1].key, seen[s[1]] and true or false, false); seen[s[1]] = true
    end end
end

-- a priest: the buffs to purge come first, the soonest to end first, whatever their duration
KNOWN[988], DISPELS = 0, { Magic = true, Disease = true, Purge = true }
Fire("SPELLS_CHANGED"); Advance(1); DrawAuras()
eq("priest: purge", zone(t, 2), "free renew fort mark wall shout brage")
eq("priest: dispellable on party", zone(party[2], 3), "frost rend")
eq("priest: raid", zone(raid[1], 3), "frost")
KNOWN[988], DISPELS = nil, nil
Fire("SPELLS_CHANGED"); Advance(1); DrawAuras()
eq("rogue again", zone(t, 2), "wall shout brage free")

-- class buffs: one mark per buff the group can give; the game's slot covers it when the buff is there
GROUPSIZE = 5
Fire("GROUP_ROSTER_UPDATE"); Advance(1); DrawAuras()
local row = p.fufClassRow
local function marks() local o = {} for _, f in ipairs(NS.CLASS_BUFFS) do if row.byKey[f.key] and row.byKey[f.key]:IsShown() then o[#o + 1] = f.key end end return table.concat(o, " ") end
eq("class buffs expected (rogue: no intellect)", marks(), "fort mark bless")
eq("class buffs there", (function() local c = 0 for _ in ipairs(p.ClassAuras.shown) do c = c + 1 end return c end)(), 3)
U.player.auras = Auras("fort kings"); DrawAuras()
eq("one missing", #p.ClassAuras.shown, 2)
NS.Unit("player").classBuffs.mode = "MISSING"; NS.UpdateUnit("player"); Advance(1); DrawAuras()
eq("missing mode", (function() local c = 0 for _, b in ipairs(row.marks) do if b:IsShown() then c = c + 1 end end return c end)(), 1)
SECRETS = true; Fire("UNIT_AURA", "player"); Advance(1)
eq("missing mode, secret: nothing", (function() local c = 0 for _, b in ipairs(row.marks) do if b:IsShown() then c = c + 1 end end return c end)(), 0)
SECRETS = false
NS.Unit("player").classBuffs.mode = "ACTIVE"; NS.UpdateUnit("player"); DrawAuras()
eq("active mode", shown(p.ClassAuras), "fort kings")
NS.Unit("player").classBuffs.mode = "CHECK"; NS.UpdateUnit("player"); Advance(1); DrawAuras()
eq("check again", #p.ClassAuras.shown, 2)

-- a druid sees who lacks Mark of the Wild; a rogue sees nothing
local function lack(f) local c = 0 for _, b in ipairs(f.fufMissing and f.fufMissing.marks or {}) do if b:IsShown() then c = c + 1 end end return c end
eq("rogue: no missing mark", lack(raid[1]), 0)

-- restyle in a battleground: no error, the size follows when the game allows it
SECRETS = true
NS.Unit("player").zones.list[1].size = 40; NS.UpdateUnit("player")
SECRETS = false
Fire("ADDON_RESTRICTION_STATE_CHANGED"); Advance(1); DrawAuras()
NS.Unit("player").zones.list[1].size = 28; NS.UpdateUnit("player")

-- blocks: several kinds ticked do not repeat an aura
local c = NS.Unit("target")
NS.SetZones(c, "target", false)
c.buffs.enable = true
c.buffs.types = { defensive = true, cancelable = true }
NS.UpdateUnit("target"); DrawAuras()
eq("blocks: kinds in order, no doubles", shown(t.Buffs), "wall fort mark shout brage free renew")
c.buffs.types = {}; c.buffs.durationMode = "timed"
U.target.auras = Auras("devo fort"); NS.UpdateUnit("target"); DrawAuras()
eq("blocks: has an end", shown(t.Buffs), "fort")
eq("zones hidden", tostring(t.fufZones[1]:IsShown()), "false")

-- samples (test mode), every frame, then back
NS.SetTestMode(true); NS.SetTestMode(false)
NS.SetZones(c, "target", true); NS.UpdateUnit("target")

-- the other profiles did not change
local function same(a, b, path)
    for k, v in pairs(a) do
        if type(v) == "table" then if type(b[k]) ~= "table" then return path .. k end local d = same(v, b[k], path .. k .. "."); if d then return d end
        elseif b[k] ~= v then return path .. k end
    end
end
for name, pr in pairs(before) do
    if name ~= "Free UI" then eq("profile kept: " .. name, same(pr, FreeUnitFramesDB.profiles[name], "") or same(FreeUnitFramesDB.profiles[name], pr, "") or "same", "same") end
end
-- a duration and a stack count on one icon never cover each other, on every icon size and place (0.17.0)
for _, dp in ipairs({ "CENTER", "TOP", "BOTTOM" }) do
    for size = 20, 40 do for _, n in ipairs({ 0, 10 }) do for _, narrow in ipairs({ false, true }) do
        local d, dy, corner, cy = NS.AuraTextPlan({ countSize = n, durationSize = 0, durationPoint = dp, showCount = true, showDuration = true }, size, narrow)
        local c = n > 0 and n or math.max(8, math.floor(size * 0.45))
        -- bottom and top of the digits (0.7 of the size, in the middle of the text's box)
        local mid = dp == "CENTER" and size / 2 + dy or (dp == "TOP" and size + dy - d / 2 or dy + d / 2)
        local cmid = corner == "BOTTOMRIGHT" and cy + c / 2 or size + cy - c / 2
        local gap = math.abs(mid - cmid) - 0.35 * d - 0.35 * c
        eq("texts apart " .. dp .. " " .. size .. " " .. n .. " " .. tostring(narrow), gap >= 2, true)
        eq("inside " .. dp .. " " .. size, mid + 0.35 * d <= size + 1 and mid - 0.35 * d >= -1, true)
    end end end
end
eq("no stacks: centred as before", select(2, NS.AuraTextPlan({ countSize = 0, durationSize = 0, showCount = false, showDuration = true }, 28)), 0)
-- the game's raid frames: hidden while ours are on, never moved in a fight, given back when ours are off (0.17.0)
do
    local f = CreateFrame("Frame", "CompactRaidFrameContainer", UIParent)
    local move = f.SetParent
    f.SetParent = function(self, p) if COMBAT then error("protected") end move(self, p) end
    local raid = NS.Unit("raid")
    local was = raid.enable
    raid.enable = false; NS.HideNativeRaid()
    eq("raid off: the game's frames stay", f:GetParent() == UIParent and f:GetAlpha(), 1)
    raid.enable = true; COMBAT = true; NS.UpdateUnit("raid")
    eq("in a fight: see-through", f:GetAlpha(), 0); eq("in a fight: not moved", f:GetParent() == UIParent, true)
    COMBAT = false; NS.HideNativeRaid()
    eq("after the fight: hidden", f:GetParent():IsShown(), false)
    NS.UpdateUnit("raid"); eq("again: same place", f:GetParent() ~= UIParent, true)
    raid.enable = false; NS.UpdateUnit("raid")
    eq("raid off again: given back", f:GetParent() == UIParent and f:GetAlpha(), 1)
    raid.enable = was; NS.UpdateUnit("raid")
end
-- the focus castbar: under the frame, clear of the ToT debuffs; the preset's old place follows, a moved bar stays (0.17.0)
do
    local was = NS.CurrentProfile()
    local function Load(name, w, x)
        FreeUnitFramesDB.profiles[name] = { units = { focus = { width = 200, castbar = { enable = true, icon = true, width = w, height = 38, x = x, y = 40 } } } }
        NS.SetProfile(name)
        local c = NS.Unit("focus").castbar
        return c.width .. " " .. c.height .. " " .. c.x .. " " .. c.y
    end
    eq("focus castbar: old place follows", Load("fc1", 239, -40), "160 24 40 -3")
    eq("focus castbar: moved bar stays", Load("fc2", 239, -39), "239 38 -39 40")
    NS.SetProfile("fc1")
    local f = NS.Object("focus")
    local p, rel, rp, x, y = f.Castbar:GetPoint(1)
    eq("focus castbar: under the frame", p == "TOPLEFT" and rel == f and rp == "BOTTOMLEFT" and y < 0, true)
    eq("focus castbar: ends at the frame's edge", x + f.Castbar:GetWidth(), 200)
    -- Free UI places: ToT centre 365, focus centre 611
    local z, n = NS.DefaultZones("targettarget")[1], 0
    for _, q in pairs(z.quota) do n = n + q end
    eq("focus castbar: clear of the ToT debuffs", 365 + 70 + z.x + n * (z.size + z.spacing) - z.spacing <= 611 - 100 + 40, true)
    NS.SetProfile(was); FreeUnitFramesDB.profiles.fc1, FreeUnitFramesDB.profiles.fc2 = nil, nil
end
for _, e in ipairs(ERR) do bad = bad + 1; io.write("ERROR ", e, "\n") end
for _, e in ipairs(FreeUnitFramesDB.errors or {}) do bad = bad + 1; io.write("ERROR ", e.where, ": ", e.error, "\n") end
io.write(n - bad, " of ", n, " checks passed\n")
FAILED = bad > 0
