-- Two Minds: faster learning and less panic, but discontent and bad dreams.
require "ProjectReverse/Common"
local PR = ProjectReverse

local VANILLA_PANIC = 7 -- panic per newly seen zombie, from the game's BodyDamage class
local DREAM_STRESS = 0.5 -- stress goes from 0 to 1
local DREAM_MIN_HOURS = 3
local SHAKEN_HOURS = 7 * 24 -- after cheating death, unhappiness rises twice as fast for this long
local PER_DEATH, MOST_DEATHS = 0.25, 4 -- each remembered death adds a quarter, up to double

local function hasTwoMinds(player) return PR.hasTrait(player, "twominds") end

-- The game has already added the normal XP when this runs, so only the extra part is added here.
local adding = false
local function onAddXp(player, perk, amount)
    if adding or PR.givingMemory or isClient() or not amount or amount <= 0 then return end
    -- Fast Learner leaves these two out as well.
    if perk == Perks.Fitness or perk == Perks.Strength then return end
    if not instanceof(player, "IsoPlayer") or not hasTwoMinds(player) then return end
    local extra = amount * (PR.setting("TwoMindsXp") - 1)
    if extra <= 0 then return end
    adding = true
    local ok, err = pcall(addXpNoMultiplier, player, perk, extra)
    adding = false
    if not ok then
        PR.log("ERROR", "xp_bonus_failed", { "error", '"' .. tostring(err) .. '"' })
    elseif PR.logs("DEBUG") then
        PR.log("DEBUG", "xp_bonus", { "perk", perk, "normal", amount, "extra", extra })
    end
end

-- Only changes the vanilla value, so another mod's change to it is left alone.
local function calm(player)
    local body = player:getBodyDamage()
    local wanted = VANILLA_PANIC * PR.setting("TwoMindsPanic")
    if body:getPanicIncreaseValue() == VANILLA_PANIC and wanted ~= VANILLA_PANIC then
        body:setPanicIncreaseValue(wanted)
        PR.log("DEBUG", "panic_set", { "from", VANILLA_PANIC, "to", wanted })
    end
end

-- Cheating death and remembering old deaths make it worse.
local function sadness(mind, now)
    local rate = 1 + PER_DEATH * math.min(mind.deaths or 0, MOST_DEATHS)
    if mind.visionAt and now - mind.visionAt < SHAKEN_HOURS then rate = rate * 2 end
    return rate
end

local function discontent(player, mind, now)
    local hours = now - (mind.moodAt or now)
    mind.moodAt = now
    if hours <= 0 then return end
    local amount = PR.setting("TwoMindsUnhappiness") / 24 * math.min(hours, 24) * sadness(mind, now)
    if amount <= 0 then return end
    player:getStats():add(CharacterStat.UNHAPPINESS, amount)
    if PR.logs("TRACE") then
        PR.log("TRACE", "discontent", { "added", amount, "now", player:getStats():get(CharacterStat.UNHAPPINESS) })
    end
end

function PR.haveDream(player)
    player:getStats():add(CharacterStat.STRESS, DREAM_STRESS)
    PR.show(player, "dream")
end

local function dream(player, mind, now)
    if player:isAsleep() then
        mind.asleepAt = mind.asleepAt or now
        return
    end
    if not mind.asleepAt then return end
    local slept = now - mind.asleepAt
    mind.asleepAt = nil
    local dreamed = slept >= DREAM_MIN_HOURS and ZombRand(100) < PR.setting("TwoMindsDreamChance")
    PR.log("DEBUG", "woke_up", { "hours", slept, "dreamed", dreamed })
    if dreamed then PR.haveDream(player) end
end

local function updatePlayer(player)
    if not hasTwoMinds(player) then return end
    calm(player)
    if isClient() then return end -- in multiplayer, the server handles mood
    local mind, now = PR.memory(player), getGameTime():getWorldAgeHours()
    discontent(player, mind, now)
    dream(player, mind, now)
end

local function everyMinute() PR.eachPlayer(updatePlayer) end

local function onCreatePlayer(index, player)
    PR.log("INFO", "player_ready", { "version", PR.VERSION, "index", index, "twoMinds", hasTwoMinds(player),
        "xp", PR.setting("TwoMindsXp"), "panic", PR.setting("TwoMindsPanic"),
        "unhappinessPerDay", PR.setting("TwoMindsUnhappiness"), "dreamChance", PR.setting("TwoMindsDreamChance") })
    updatePlayer(player)
end

Events.AddXP.Add(onAddXp)
Events.EveryOneMinute.Add(everyMinute)
Events.OnCreatePlayer.Add(onCreatePlayer)
