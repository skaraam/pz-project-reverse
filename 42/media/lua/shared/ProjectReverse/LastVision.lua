-- Premonition, part 2. The attack that would kill you misses, once, and then it needs a long time to recharge.
require "ProjectReverse/Common"
local PR = ProjectReverse

local NEAR_DEATH, SAFE_HEALTH = 15, 30 -- out of 100
local ATTACK_RANGE, STUMBLE_RANGE = 2, 3.5 -- tiles
local GUARD_MS = 5000 -- time to run
local TIRED, SAD = 0.7, 30

local guards, notReady = {}, {}

local function zombiesWithin(player, range, fn)
    local zombies = getCell():getZombieList()
    local count = 0
    for i = 0, zombies:size() - 1 do
        local z = zombies:get(i)
        local dx, dy = z:getX() - player:getX(), z:getY() - player:getY()
        if not z:isDead() and dx * dx + dy * dy <= range * range and math.floor(z:getZ()) == math.floor(player:getZ()) then
            count = count + 1
            if fn then fn(z) end
        end
    end
    return count
end

-- When zombies drag the player down, the game plays an animation before the death. That leaves time to step in.
local function threat(player)
    if player:isDeathDragDown() or player:getHitReaction() == "EndDeath" then return "dragged_down" end
    if player:getBodyDamage():getOverallBodyHealth() < NEAR_DEATH and zombiesWithin(player, ATTACK_RANGE) > 0 then return "attack" end
    return nil
end

-- Wounds and infection stay. Only enough health comes back to survive the moment.
local function rescue(player)
    player:setDeathDragDown(false)
    player:setHitReaction("")
    player:setKnockedDown(false)
    local body = player:getBodyDamage()
    for _ = 1, 100 do -- each round is spread over all wounded body parts
        if body:getOverallBodyHealth() >= SAFE_HEALTH then break end
        body:AddGeneralHealth(20)
        body:calculateOverallHealth()
    end
    player:setHealth(math.max(player:getHealth(), body:getOverallBodyHealth() / 100))
end

local function ready(mind)
    local now = getGameTime():getWorldAgeHours()
    return not mind.visionAt or now - mind.visionAt >= PR.setting("VisionDays") * 24
end

local function trigger(player, reason, mind)
    local before = player:getBodyDamage():getOverallBodyHealth()
    rescue(player)
    local stumbled = zombiesWithin(player, STUMBLE_RANGE, function(z) z:knockDown(false) end)
    mind.visionAt = getGameTime():getWorldAgeHours()
    guards[player:getPlayerNum()] = getTimestampMs() + GUARD_MS
    local stats = player:getStats()
    stats:set(CharacterStat.FATIGUE, math.max(stats:get(CharacterStat.FATIGUE), TIRED))
    stats:add(CharacterStat.UNHAPPINESS, SAD)
    PR.log("INFO", "last_vision", { "reason", reason, "healthBefore", before,
        "healthAfter", player:getBodyDamage():getOverallBodyHealth(), "stumbled", stumbled, "dead", player:isDead() })
    PR.show(player, "vision")
end

local function onPlayerUpdate(player)
    if isClient() or player:isOnKillDone() or player:isOnDeathDone() then return end
    local reason = threat(player)
    if not reason or not PR.hasTrait(player, "premonition") then return end
    local num, now, mind = player:getPlayerNum(), getTimestampMs(), PR.memory(player)
    if mind.letDie then return end -- set by the debug menu
    if guards[num] and now < guards[num] then
        rescue(player)
    elseif ready(mind) then
        notReady[num] = nil
        trigger(player, reason, mind)
    elseif not notReady[num] or now >= notReady[num] then
        notReady[num] = now + 10000
        PR.log("INFO", "last_vision_not_ready", { "reason", reason, "usedAtHour", mind.visionAt })
    end
end

Events.OnPlayerUpdate.Add(onPlayerUpdate)
