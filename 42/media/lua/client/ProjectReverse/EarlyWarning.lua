-- Premonition, part 1. A cue when a zombie that you can't see is coming for you.
require "ProjectReverse/Common"
local PR = ProjectReverse

local CHECK_MS = 500
local CUE_MS = 4000 -- between two cues
local FORGET_MS = 30000 -- the same zombie isn't announced again within this time
local CROWD, CROWD_MS, CROWD_STRESS = 5, 60000, 0.15 -- too many warnings at once cause stress
local BODY_RANGE = 8 -- tiles around a body whose mind is in a machine. Nobody can look out for it, so any zombie counts.
local HIDDEN = 0.5 -- the game fades zombies out when the character can't see them

local states = {}

-- The nearest new threat, and how many there are.
local function newThreats(player, state, now, range)
    local num, zombies = player:getPlayerNum(), getCell():getZombieList()
    local x, y, floor, away = PR.bodyPlace(player)
    if away then range = math.min(range, BODY_RANGE) end
    local nearest, best, count = nil, range * range, 0
    for i = 0, zombies:size() - 1 do
        local z = zombies:get(i)
        local dx, dy = z:getX() - x, z:getY() - y
        local distance = dx * dx + dy * dy
        if distance <= range * range and not z:isDead() and not state.seen[z] and math.floor(z:getZ()) == math.floor(floor)
            and (away or z:getTarget() == player and z:getTargetAlpha(num) < HIDDEN) then
            count = count + 1
            state.fresh[count] = z
            if distance <= best then nearest, best = z, distance end
        end
    end
    return nearest, count, away
end

local function warn(player)
    local range = PR.setting("WarningRange")
    if range <= 0 then return end
    local num, now = player:getPlayerNum(), getTimestampMs()
    local state = states[num] or { seen = {}, checkAt = 0, cueAt = 0, crowdAt = 0 }
    states[num] = state
    if now < state.checkAt then return end
    state.checkAt = now + CHECK_MS
    if player:isDead() or player:isAsleep() or now < state.cueAt or not PR.hasTrait(player, "premonition") then return end

    for zombie, untilMs in pairs(state.seen) do
        if now >= untilMs then state.seen[zombie] = nil end
    end
    state.fresh = {}
    local nearest, count, away = newThreats(player, state, now, range)
    if not nearest then return end
    for i = 1, count do state.seen[state.fresh[i]] = now + FORGET_MS end
    state.cueAt = now + CUE_MS

    local where = away and "body" or PR.direction(player, nearest:getX(), nearest:getY())
    HaloTextHelper.addBadText(player, getText("IGUI_ProjectReverse_Warning_" .. where))
    PR.zap(player)
    local crowd = count >= CROWD and now >= state.crowdAt
    if crowd then
        state.crowdAt = now + CROWD_MS
        player:getStats():add(CharacterStat.STRESS, CROWD_STRESS)
    end
    PR.log("DEBUG", "early_warning", { "where", where, "zombies", count, "stressed", crowd })
end

Events.OnPlayerUpdate.Add(warn)
