-- Right-click menu that triggers each trait on demand. Off by default: Options, Mods, Project Reverse.
-- Single-player only.
require "ProjectReverse/Common"
local PR = ProjectReverse

local function stats(player) return player:getStats() end
local function hour() return getGameTime():getWorldAgeHours() end

-- Lowers health to about this much, through the body parts, like real damage.
local function hurtTo(player, health)
    local body = player:getBodyDamage()
    for _ = 1, 200 do
        if body:getOverallBodyHealth() <= health then break end
        body:ReduceGeneralHealth(20)
        body:calculateOverallHealth()
    end
end

local function spawn(player, count, distance)
    local facing = player:getForwardDirection()
    local x, y = player:getX() + facing:getX() * distance, player:getY() + facing:getY() * distance
    local made = addZombiesInOutfit(math.floor(x), math.floor(y), math.floor(player:getZ()), count, nil, 50)
    local size = made and made:size() or 0
    for i = 0, size - 1 do made:get(i):spotted(player, true) end
    if size == 0 then player:Say("Debug: no room for zombies there") end
    return size
end

local function removeZombies(player)
    local zombies, near = getCell():getZombieList(), {}
    for i = 0, zombies:size() - 1 do
        local z = zombies:get(i)
        if math.abs(z:getX() - player:getX()) <= 30 and math.abs(z:getY() - player:getY()) <= 30 then table.insert(near, z) end
    end
    for _, z in ipairs(near) do
        z:removeFromWorld()
        z:removeFromSquare()
    end
end

-- Puts the character in a need, then runs the real check, so the trait has to notice it by itself.
local function need(stat, value)
    return function(player)
        PR.memory(player).packageAt = nil
        if stat then stats(player):set(CharacterStat[stat], value) else hurtTo(player, 35) end
        PR.checkCare(player)
    end
end

local function healthy(player)
    player:getBodyDamage():RestoreToFullHealth()
    for _, name in ipairs({ "HUNGER", "THIRST", "FATIGUE", "STRESS", "UNHAPPINESS", "PANIC" }) do
        stats(player):set(CharacterStat[name], 0)
    end
    stats(player):set(CharacterStat.TEMPERATURE, 37)
end

local function dragDown(player)
    PR.memory(player).visionAt = nil
    player:setHitReaction("EndDeath")
    player:setDeathDragDown(true)
end

local function die(player)
    PR.memory(player).letDie = true -- Last Vision stays out of it
    hurtTo(player, 0)
    player:setHealth(0)
end

local function left(at, days)
    if not at then return "ready" end
    local hours = days * 24 - (hour() - at)
    if hours <= 0 then return "ready" end
    return "in " .. math.ceil(hours) .. " h"
end

local function status(player)
    local mind = PR.memory(player)
    local text = "Package " .. left(mind.packageAt, PR.setting("CareDays")) .. ", Last Vision " .. left(mind.visionAt, PR.setting("VisionDays"))
        .. ", deaths " .. (mind.deaths or 0) .. ", unhappiness " .. math.floor(stats(player):get(CharacterStat.UNHAPPINESS))
        .. ", health " .. math.floor(player:getBodyDamage():getOverallBodyHealth())
    PR.log("INFO", "status", { "text", '"' .. text .. '"' })
    player:Say(text)
end

local function package(name, damaged) return function(player) PR.sendPackage(player, name, damaged) end end

PR.DEBUG_MENU = {
    { "Show status", status },
    { "Two Minds", {
        { "Gain 10 Electrical XP", function(p) addXpNoMultiplier(p, Perks.Electricity, 10) end },
        { "Bad dream now", function(p) PR.haveDream(p) end },
    } },
    { "Send me a package", {
        { "Weapons", package("zombies", false) }, { "Medical", package("wounds", false) },
        { "Water", package("thirst", false) }, { "Food", package("hunger", false) },
        { "Warm clothes", package("cold", false) }, { "Books", package("distress", false) },
        { "Weapons, damaged", package("zombies", true) },
    } },
    { "Put me in need", {
        { "Very hungry", need("HUNGER", 0.5) }, { "Very thirsty", need("THIRST", 0.75) },
        { "Freezing", need("TEMPERATURE", 34) }, { "Badly wounded", need(nil) },
        { "Very unhappy", need("UNHAPPINESS", 65) }, { "Healthy and calm again", healthy },
    } },
    { "Premonition", {
        { "Unseen zombie behind me", function(p) spawn(p, 1, -5) end },
        { "Drag me down now", dragDown },
        { "Recharge Last Vision", function(p) PR.memory(p).visionAt = nil end },
        { "Die for real", die },
    } },
    { "Zombies", {
        { "Spawn 3", function(p) spawn(p, 3, 8) end },
        { "Spawn 12", function(p) spawn(p, 12, 8) end },
        { "Remove nearby", removeZombies },
    } },
}

local function run(player, name, action)
    PR.log("INFO", "debug_menu", { "action", '"' .. name .. '"' })
    local ok, err = pcall(action, player)
    if not ok then
        PR.log("ERROR", "debug_menu_failed", { "action", '"' .. name .. '"', "error", '"' .. tostring(err) .. '"' })
        player:Say("Debug: that failed, see the log")
    end
end

local function fill(context, menu, player)
    for _, entry in ipairs(menu) do
        local name, action = entry[1], entry[2]
        if type(action) == "table" then
            local sub = ISContextMenu:getNew(context)
            context:addSubMenu(context:addOption(name), sub)
            fill(sub, action, player)
        else
            context:addOption(name, player, run, name, action)
        end
    end
end

local function onMenu(num, context, worldObjects, test)
    if test or not PR.debugMenu or isClient() then return end
    local player = getSpecificPlayer(num)
    if not player or player:isDead() or not PR.hasTrait(player, "premonition") then return end
    fill(context, { { "Project Reverse: debug", PR.DEBUG_MENU } }, player)
end

Events.OnFillWorldObjectContextMenu.Add(onMenu)
