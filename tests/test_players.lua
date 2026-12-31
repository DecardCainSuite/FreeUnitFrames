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

-- ------------------------------------------------------------ one display per group size (Spawn.lua)
local r, pa = NS.Unit("raid"), NS.Unit("party")
local function rule(k) return DRIVER["FreeUnitFrames_" .. k .. "Group"] end
local function attr(k, a) return _G["FreeUnitFrames_" .. k]:GetAttribute(a) end
eq("raid from 6", rule("raid"), "[@raid6,exists] show; hide")
eq("party until 5", rule("party"), "[@raid6,exists] hide; [@party1,exists][@raid1,exists][group] show; hide")
eq("nothing changed: a single raid header", tostring(_G.FreeUnitFrames_raid20) .. tostring(_G.FreeUnitFrames_raid40), "nilnil")
eq("raid header: raid only", tostring(attr("raid", "showParty")) .. tostring(attr("raid", "showRaid")), "falsetrue")

-- what the game's macro conditions give for a group of n players: in a party, in a raid (my own group has five members)
local function holds(cond, n, raid)
    for clause in (cond .. ";"):gmatch("%s*(.-)%s*;") do
        local result, any, ok = clause:match("(%a+)$"), false, false
        for c in clause:gmatch("%[(.-)%]") do
            any = true
            local kind, i = c:match("^@(%a+)(%d+),exists$"); i = tonumber(i)
            if c == "group" then ok = ok or n > 1 or raid
            elseif kind == "raid" then ok = ok or (raid and n >= i)
            elseif kind == "party" then ok = ok or math.min(n, 5) - 1 >= i end
        end
        if not any or ok then return result == "show" end
    end
end
local function displays(n, raid)
    local out = {}
    for _, k in ipairs({ "party", "raid", "raid20", "raid40" }) do if rule(k) and holds(rule(k), n, raid) then out[#out + 1] = k end end
    return table.concat(out, "+")
end
-- exactly one display for every size, and the one asked for
local function check(what, want)
    local bad
    for n = 1, 40 do
        for _, raid in ipairs(n > 5 and { true } or { true, false }) do
            if not (n == 1 and raid) then
                local got = displays(n, raid)
                if got ~= want(n) then bad = bad or (n .. (raid and " in a raid" or " in a party") .. ": " .. got .. ", not " .. want(n)) end
            end
        end
    end
    eq(what, bad, nil)
end
check("as before", function(n) return n < 2 and "" or n < 6 and "party" or "raid" end)

local card = t; local t = NS.TierCfg
r.width, r.height = 108, 50
t.raid10.width, t.raid10.height, t.raid40.width, t.raid40.height = 150, 56, 96, 36; NS.UpdateUnit("raid")
check("three raid displays", function(n) return n < 2 and "" or n < 6 and "party" or n < 11 and "raid" or n < 21 and "raid20" or "raid40" end)
local function count(k) return select("#", _G["FreeUnitFrames_" .. k]:GetChildren()) end
eq("own size", _G.FreeUnitFrames_raid40:GetAttribute("oUF-initialConfigFunction"):match("Width%((%d+)%)"), "96")
local kids = Members("raid40", { "raid1", "raid2" })
eq("frame of a display", kids[1].fufKey .. " " .. kids[1].fufTier .. " " .. NS.FrameCfg(kids[1]).height, "raid raid40 36")
eq("the card keeps its size", r.width .. " " .. t.raid20.width .. " " .. tostring(r.tiers.raid20.width), "108 108 nil")
t.raid40.width = 108; eq("same as the card: follows it", r.tiers.raid40.width, nil); t.raid40.width = 96
NS.UpdateUnit("raid")
eq("same corner for all", select(2, _G.FreeUnitFrames_raid40:GetPoint(1)) == select(2, _G.FreeUnitFrames_raid:GetPoint(1)), true)

-- raid frames from 2 players
r.tiers.raid10.enable, pa.enable = true, true
NS.SetDisplayFrom("raid10", 2); NS.UpdateUnit("raid")
check("raid look from 2", function(n) return n < 2 and "" or n < 11 and "raid" or n < 21 and "raid20" or "raid40" end)
eq("shows a party", attr("raid", "showParty"), true); eq("raid 20 does not", attr("raid20", "showParty"), false)
eq("party has no turn", rule("party"), nil)
-- party until 10
r.tiers.raid10.enable = false; NS.UpdateUnit("raid")
check("party until 10", function(n) return n < 2 and "" or n < 11 and "party" or n < 21 and "raid20" or "raid40" end)
eq("party shows raid members", tostring(attr("party", "showRaid")) .. attr("party", "unitsPerColumn"), "true5")
r.tiers.raid10.enable = true; NS.SetDisplayFrom("raid10", 6); NS.UpdateUnit("raid")
eq("party of 5 again", tostring(attr("party", "showRaid")) .. tostring(attr("party", "unitsPerColumn")), "falsenil")
-- odd numbers
NS.SetDisplayFrom("party", 4); NS.SetDisplayFrom("raid10", 5); NS.SetDisplayFrom("raid20", 25); NS.SetDisplayFrom("raid40", 25); NS.UpdateUnit("party")
check("odd numbers", function(n) return n < 4 and "" or n < 5 and "party" or n < 25 and "raid" or "raid40" end)
NS.SetDisplayFrom("party", 1); NS.UpdateUnit("party"); eq("alone too", displays(1), "party"); eq("alone: solo", attr("party", "showSolo"), true)
NS.SetDisplayFrom("party", 2); NS.SetDisplayFrom("raid10", 6); NS.SetDisplayFrom("raid20", 11); NS.SetDisplayFrom("raid40", 21); NS.UpdateUnit("party")
check("back", function(n) return n < 2 and "" or n < 6 and "party" or n < 11 and "raid" or n < 21 and "raid20" or "raid40" end)
-- raid card off: party stays a party of 5
r.enable = false; NS.UpdateUnit("raid"); check("raid off", function(n) return n >= 2 and n < 6 and "party" or "" end)
r.enable = true; pa.enable = false; NS.UpdateUnit("party"); check("party off", function(n) return n < 6 and "" or n < 11 and "raid" or n < 21 and "raid20" or "raid40" end)
pa.enable = true; NS.UpdateUnit("party")
-- own place: where it was, then on its own
local l1, t1 = _G.FreeUnitFrames_raid40:GetLeft(), _G.FreeUnitFrames_raid40:GetTop()
NS.SetTierOwnPlace("raid40", true)
eq("own place: does not move", math.abs(_G.FreeUnitFrames_raid40:GetLeft() - l1) < 1 and math.abs(_G.FreeUnitFrames_raid40:GetTop() - t1) < 1, true)
t.raid40.pos = { "TOPLEFT", 50, -60 }; NS.UpdateUnit("raid")
eq("moved alone", math.floor(_G.FreeUnitFrames_raid40:GetLeft() + 0.5) .. " " .. tostring(r.pos[1] ~= "TOPLEFT"), "50 true")
NS.SetUnlocked(true); NS.SetUnlocked(false)
NS.SetTierOwnPlace("raid40", false); eq("back at the raid's place", math.floor(_G.FreeUnitFrames_raid40:GetLeft() + 0.5), math.floor(l1 + 0.5))
-- test mode: one raid display at a time
NS.SetTestMode(true); NS.EditDisplay("raid10")
eq("test: the chosen one", tostring(rule("raid")) .. tostring(rule("raid20")) .. tostring(rule("raid40")), "shownilnil")
eq("test: ten places", attr("raid", "startingIndex"), -9)
NS.SetTestMode(false); NS.EditDisplay("raid20")
-- in a fight: nothing is touched, done after it
COMBAT = true; local before = rule("raid"); NS.SetDisplayFrom("raid10", 3); NS.UpdateUnit("raid"); eq("in combat: later", rule("raid"), before)
COMBAT = false; Fire("PLAYER_REGEN_ENABLED"); eq("after the fight", displays(3, false), "raid"); NS.SetDisplayFrom("raid10", 6)
NS.SuggestTierSizes(); eq("suggested sizes", t.raid10.width .. "x" .. t.raid10.height .. " " .. t.raid40.width .. "x" .. t.raid40.height, "150x56 96x36")
NS.ResetTab("raid", "group"); NS.UpdateUnit("raid"); eq("reset: one header again", tostring(rule("raid")) .. tostring(rule("raid20")), "[@raid6,exists] show; hidenil")
-- an older profile
FreeUnitFramesDB.profiles.o1 = { units = { raid = { width = 90, group = { raidOnly = false } } } }; NS.SetProfile("o1")
eq("6+ was off: raid from 2", displays(4, false) .. NS.DisplayFrom("raid10"), "raid2")
FreeUnitFramesDB.profiles.o2 = { units = { raid = { width = 90, group = { raidOnly = true } }, party = { group = { showSolo = true } } } }; NS.SetProfile("o2")
eq("6+ was on: as before", displays(1) .. displays(5, false) .. displays(6, true), "partypartyraid")

-- the level takes the game's colour for the unit, not the quest colour
do
    local names = { [0] = "trivial", "standard", "difficult", "verydifficult", "impossible" }
    local was = { QuestDifficultyColors, GetDifficultyColor, C_PlayerInfo, C_QuestLog, UnitLevel, UnitEffectiveLevel, UnitCanAttack }
    QuestDifficultyColors = { trivial = { r = 0.5, g = 0.5, b = 0.5 }, standard = { r = 0.25, g = 0.75, b = 0.25 },
        difficult = { r = 1, g = 0.82, b = 0 }, verydifficult = { r = 1, g = 0.5, b = 0.25 }, impossible = { r = 1, g = 0.1, b = 0.1 } }
    GetDifficultyColor = function(d) return QuestDifficultyColors[names[d]] end
    local answer
    C_PlayerInfo = { GetContentDifficultyCreatureForPlayer = function() if answer == "error" then error("no unit") end return answer end }
    C_QuestLog = { GetTrivialRange = function() return 8 end }
    UnitLevel = function(u) return u == "player" and 60 or 53 end
    UnitEffectiveLevel, UnitCanAttack = UnitLevel, function() return true end
    local function name(u, l) local r, g = NS.LevelColour(u, l); for k, c in pairs(QuestDifficultyColors) do if c.r == r and c.g == g then return k end end end
    for d = 0, 4 do answer = d; eq("game says " .. names[d], name("target", 53), names[d]) end
    local M = FreeUnitFramesTags or (NS.oUF or oUF).Tags.Methods
    answer = 1
    eq("tag [difficulty]", M["difficulty"]("target"), "|cff40bf40")
    eq("tag [fuf:level]", M["fuf:level"]("target"), "|cff40bf4053|r")
    answer = "error"
    for l, want in pairs({ [51] = "trivial", [52] = "standard", [57] = "standard", [58] = "difficult", [62] = "difficult", [63] = "verydifficult", [65] = "impossible" }) do
        eq("no answer, level " .. l, name("target", l), want)
    end
    eq("skull", name("target", -1), "impossible"); eq("preview", name(nil, 60), "difficult")
    UnitCanAttack = function() return false end; eq("friend: no colour", M["difficulty"]("target"), nil)
    QuestDifficultyColors, GetDifficultyColor, C_PlayerInfo, C_QuestLog, UnitLevel, UnitEffectiveLevel, UnitCanAttack = unpack(was, 1, 7)
end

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
