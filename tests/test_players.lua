-- 0.18.0: elite / rare marker, threat number, incoming heals and shields, totem buffs, raid frames in a party.
local n, bad = 0, 0
local function eq(what, got, want)
    n = n + 1
    if got ~= want then bad = bad + 1; io.write("FAIL ", what, "\n   got  ", tostring(got), "\n   want ", tostring(want), "\n") end
end
local function frame(u) return _G["FreeUnitFrames_" .. u] end
local function shown(ct) local t = {} for i, s in ipairs(ct.shown or {}) do t[i] = s[1].key end return table.concat(t, " ") end
World()
Login()
local t = frame("target")

-- the unit is not in frame.unit
eq("no unit field, as in game", t.unit, nil)
eq("unit of the frame", NS.UnitOf(t), "target")

-- elite / rare
local function mark() return tostring(t.fufClassif:IsShown()) .. " " .. tostring(t.fufRarityOutline:IsShown()) end
eq("normal: nothing", mark(), "false false")
for _, k in ipairs({ "elite", "rare", "rareelite", "worldboss" }) do
    U.target.kind = k; Fire("PLAYER_TARGET_CHANGED"); eq(k, mark(), "true true")
end
U.target.kind = "normal"; Fire("UNIT_CLASSIFICATION_CHANGED", "target"); eq("normal again", mark(), "false false")
local tt = frame("targettarget")
NS.Unit("targettarget").classif.enable = true; NS.UpdateUnit("targettarget")
U.targettarget.kind = "elite"; tt:UpdateAllElements("OnUpdate"); eq("target of target follows", tt.fufClassif:IsShown(), true)

-- threat number
eq("off by default", t.fufThreat:IsShown(), false)
NS.Unit("target").threatText.enable = true; NS.UpdateUnit("target")
U.target.threat = { 1, 86.6 }
Fire("UNIT_THREAT_LIST_UPDATE", "target"); eq("alone: nothing", t.fufThreat:IsShown(), false)
GROUPSIZE = 5
Fire("UNIT_THREAT_LIST_UPDATE", "target"); eq("group: shown", t.fufThreat:IsShown() and t.fufThreat:GetText(), "87%")
eq("glow on the enemy", t.ThreatIndicator:IsShown(), true)
U.target.threat = nil; Fire("UNIT_THREAT_LIST_UPDATE", "target"); eq("no threat: hidden", t.fufThreat:IsShown(), false)
eq("tag", NS.oUF.Tags.Methods["fuf:threat"]("target"), nil)
GROUPSIZE = 0

-- heals and shields: 2400 of 4000
local p = t.HealthPrediction
U.target.inc, U.target.absorb = { 300, 200 }, 400
Fire("UNIT_HEAL_PREDICTION", "target")
eq("my heals", p.healingPlayer:GetValue(), 300); eq("others", p.healingOther:GetValue(), 200); eq("shield", p.damageAbsorb:GetValue(), 400)
eq("shield fits", p.overDamageAbsorbIndicator:GetAlpha(), 0)
U.target.absorb = 3000; Fire("UNIT_ABSORB_AMOUNT_CHANGED", "target")
eq("shield cut", p.damageAbsorb:GetValue(), 1100); eq("shield larger: line", p.overDamageAbsorbIndicator:GetAlpha(), 1)
NS.Unit("target").prediction.heals = false; NS.UpdateUnit("target")
eq("heals off", tostring(p.healingPlayer) .. tostring(p.fufBars.healingPlayer:IsShown()), "nilfalse")
eq("shield alone", p.damageAbsorb:GetValue(), 1600)
NS.Unit("target").prediction.absorbs = false; NS.UpdateUnit("target")
eq("all off", tostring(t:IsElementEnabled("HealthPrediction") or false) .. tostring(p.fufBars.damageAbsorb:IsShown()), "falsefalse")
for _, v in ipairs({ { true, false }, { true, true }, { false, true } }) do
    local c = NS.Unit("target"); c.health.vertical, c.health.reverse = v[1], v[2]
    c.prediction.heals, c.prediction.absorbs = true, true; NS.UpdateUnit("target")
end
NS.SetTestMode(true); eq("test mode sample", p.healingPlayer:GetValue(), 10); NS.SetTestMode(false)
eq("back to the real numbers", p.healingPlayer:GetValue(), 300)

-- totem buffs: "mine" keeps them when the game no longer says whose they are; other classes are not touched
SPELLS.stream = { id = 10461, key = "stream", icon = "x", dur = 0 }
SPELLS.soe = { id = 10441, key = "soe", icon = "x", dur = 0 }
local b = NS.Unit("player").buffs
b.enable = true; NS.ApplyAuraPreset(b, "mine"); b.durationMode, b.maxDuration = "all", 0
U.player.auras = Auras("*stream soe fort *renew")
NS.UpdateUnit("player"); DrawAuras()
eq("rogue: only mine", shown(frame("player").Buffs), "stream renew")
local cl = UnitClass
local z = { kind = "HELPFUL", quota = { mine = 3, short = 2 }, maxDuration = 0 }
eq("rogue: zone groups", #NS.ZoneGroups("party", z), 2)
NS.ResetShaman(); UnitClass = function(x) if x == "player" then return "Shaman", "SHAMAN", 7 end return cl(x) end
NS.UpdateUnit("player"); DrawAuras()
eq("shaman: both totems, once", shown(frame("player").Buffs), "renew stream soe")
eq("shaman: zone groups", #NS.ZoneGroups("party", z), 3)
z.maxDuration = 120; eq("shaman: zone with an end", #NS.ZoneGroups("party", z), 2)
UnitClass = cl; NS.ResetShaman(); NS.UpdateUnit("player"); DrawAuras()
eq("rogue again", shown(frame("player").Buffs), "stream renew")

-- raid frames in a party
local r, pa = NS.Unit("raid"), NS.Unit("party")
local function rule(k) return DRIVER["FreeUnitFrames_" .. k .. "Group"] end
eq("raid from 6", rule("raid"), "[@raid6,exists] show; hide")
eq("party until 5", rule("party"), "[@raid6,exists] hide; [@party1,exists][@raid1,exists][group] show; hide")
eq("raid header: raid only", frame("raid"):GetAttribute("showParty"), false)
r.group.raidOnly = false; NS.UpdateUnit("raid")
eq("raid header: party too", frame("raid"):GetAttribute("showParty"), true)
eq("raid shown in a party", rule("raid"), "[@raid1,exists][@party1,exists][group] show; hide")
eq("party gives way", rule("party"), nil); eq("party hidden", frame("party"):GetParent():IsShown(), false)
pa.group.showSolo = true; NS.UpdateUnit("party")
eq("party alone only", rule("party"), "[@raid1,exists][@party1,exists][group] hide; show")
r.enable = false; NS.UpdateUnit("raid"); eq("raid off: party back", rule("party"), "[@raid6,exists] hide; show")
r.enable, r.group.raidOnly, pa.group.showSolo = true, true, false; NS.UpdateUnit("raid"); NS.UpdateUnit("party")
eq("as before", rule("party"), "[@raid6,exists] hide; [@party1,exists][@raid1,exists][group] show; hide")

-- Free UI: the dragon is clear of the raid marker, for a profile made before too; a moved one stays
NS.SetProfile("Free UI", NS.CurrentProfile()); NS.ApplyLayoutPreset("freeui")
eq("preset: dragon left", NS.Unit("target").classif.point .. NS.Unit("target").classif.x, "LEFT-14")
FreeUnitFramesDB.profiles.old = { units = { target = { raidIcon = { enable = true, size = 40, point = "RIGHT", x = 22, y = 1 } } } }
NS.SetProfile("old"); eq("old profile follows", NS.Unit("target").classif.point, "LEFT")
FreeUnitFramesDB.profiles.old2 = { units = { target = { classif = { x = 30 }, raidIcon = { enable = true, size = 40, point = "RIGHT", x = 22, y = 1 } } } }
NS.SetProfile("old2"); eq("moved dragon stays", NS.Unit("target").classif.point .. NS.Unit("target").classif.x, "RIGHT30")

for _, e in ipairs(ERR) do bad = bad + 1; io.write("ERROR ", e, "\n") end
for _, e in ipairs(FreeUnitFramesDB.errors or {}) do bad = bad + 1; io.write("ERROR ", e.where, ": ", e.error, "\n") end
io.write(n - bad, " of ", n, " checks passed\n")
FAILED = bad > 0
