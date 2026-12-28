-- Premonition, part 3. After a real death, the next Time Traveler is you again and remembers. The old body vanishes.
require "ProjectReverse/Common"
local PR = ProjectReverse

local HALF = { Axe = true, Blunt = true, SmallBlunt = true, LongBlade = true, SmallBlade = true, Spear = true, Aiming = true, Reloading = true }
local LOST = { Fitness = true, Strength = true, Sprinting = true, Lightfoot = true, Nimble = true, Sneak = true }
local VANISH_TICKS = 60 -- let the game finish the death first
local REMEMBERED_DEATH = 20 -- unhappiness at the start, for each past death
local MOST_DEATHS = 3 -- the start doesn't get worse after this many

-- Saved with the world, not with a character. One mind for each player.
local function minds()
    local store = ModData.getOrCreate("ProjectReverse")
    store.minds = store.minds or {}
    return store.minds
end

local function keyOf(player)
    if isServer() then return player:getUsername() end
    return "player" .. player:getPlayerNum()
end

local function kept(id)
    if LOST[id] then return 0 end
    return HALF[id] and 0.5 or 1
end

local function eachSkill(fn)
    for i = 0, PerkFactory.PerkList:size() - 1 do
        local perk = PerkFactory.PerkList:get(i)
        fn(perk, perk:getId())
    end
end

local function saveMind(player)
    if not PR.hasTrait(player, "premonition") then return end
    local mind = PR.memory(player)
    if not mind.awake then return end -- the old memories must arrive first
    mind.key = keyOf(player)
    local saved = { xp = {}, recipes = {}, deaths = mind.deaths or 0, dead = false }
    eachSkill(function(perk, id)
        local xp = player:getXp():getXP(perk) * kept(id)
        if xp > 0 then saved.xp[id] = xp end
    end)
    local recipes = player:getKnownRecipes()
    for i = 0, recipes:size() - 1 do saved.recipes[i + 1] = recipes:get(i) end
    minds()[mind.key] = saved
    PR.log("TRACE", "mind_saved", { "key", mind.key, "recipes", #saved.recipes })
end

local function remember(player, mind, saved)
    local skills, recipes = 0, 0
    PR.givingMemory = true -- so Two Minds doesn't add its bonus to old XP
    eachSkill(function(perk, id)
        local missing = (saved.xp[id] or 0) - player:getXp():getXP(perk)
        if missing > 0 then
            addXpNoMultiplier(player, perk, missing)
            skills = skills + 1
        end
    end)
    PR.givingMemory = false
    local known = player:getKnownRecipes()
    for _, recipe in ipairs(saved.recipes) do
        if not known:contains(recipe) then
            player:learnRecipe(recipe)
            recipes = recipes + 1
        end
    end
    mind.deaths = saved.deaths + 1
    player:getStats():add(CharacterStat.UNHAPPINESS, REMEMBERED_DEATH * math.min(mind.deaths, MOST_DEATHS))
    PR.log("INFO", "second_chance", { "deaths", mind.deaths, "skills", skills, "recipes", recipes })
    PR.show(player, "memory")
end

-- Once for each new character, in their first minute.
local function wake(player)
    if not PR.hasTrait(player, "premonition") then return end
    local mind = PR.memory(player)
    if mind.awake then return end
    local all, key = minds(), keyOf(player)
    local saved = all[key]
    if saved and saved.dead and PR.setting("SecondChance") then
        all[key] = nil -- first, so a failure can't give it twice
        local ok, err = pcall(remember, player, mind, saved)
        PR.givingMemory = false
        if not ok then PR.log("ERROR", "second_chance_failed", { "error", '"' .. tostring(err) .. '"' }) end
    end
    mind.awake = true
    saveMind(player)
end

-- In single-player only. A server never gets this event, so it uses the last save.
local function onPlayerDeath(player)
    if isClient() or not PR.hasTrait(player, "premonition") then return end
    saveMind(player)
end

local vanishing = {}
local function onDeadBody(body)
    if isClient() or not PR.setting("SecondChance") or not body:isPlayer() then return end
    local mind = body:getModData().ProjectReverse
    local saved = mind and mind.key and minds()[mind.key]
    if not saved then return end
    saved.dead = true
    table.insert(vanishing, { body = body, ticks = VANISH_TICKS, key = mind.key })
    PR.log("INFO", "death_remembered", { "key", mind.key })
end

-- The dead player still watches the place where they died.
local function showVanish(key, square)
    local count = isServer() and getOnlinePlayers():size() or getNumActivePlayers()
    for i = 0, count - 1 do
        local player = nil
        if isServer() then player = getOnlinePlayers():get(i) else player = getSpecificPlayer(i) end
        if player and keyOf(player) == key then PR.show(player, "vanish", square) end
    end
end

local function vanish(body, key)
    local square = body:getSquare()
    if not square then return PR.log("WARN", "body_already_gone") end
    local container, items = body:getContainer(), {}
    for i = 0, container:getItems():size() - 1 do items[i + 1] = container:getItems():get(i) end
    for _, item in ipairs(items) do
        container:Remove(item)
        square:AddWorldInventoryItem(item, ZombRandFloat(0.1, 0.9), ZombRandFloat(0.1, 0.9), 0)
    end
    square:removeCorpse(body, false)
    showVanish(key, square)
    PR.log("INFO", "body_vanished", { "items", #items, "x", square:getX(), "y", square:getY(), "z", square:getZ() })
end

local function onTick()
    for i = #vanishing, 1, -1 do
        local entry = vanishing[i]
        entry.ticks = entry.ticks - 1
        if entry.ticks <= 0 then
            table.remove(vanishing, i)
            local ok, err = pcall(vanish, entry.body, entry.key)
            if not ok then PR.log("ERROR", "vanish_failed", { "error", '"' .. tostring(err) .. '"' }) end
        end
    end
end

Events.EveryOneMinute.Add(function() if not isClient() then PR.eachPlayer(wake) end end)
Events.EveryTenMinutes.Add(function() if not isClient() then PR.eachPlayer(saveMind) end end)
Events.OnPlayerDeath.Add(onPlayerDeath)
Events.OnDeadBodySpawn.Add(onDeadBody)
Events.OnTick.Add(onTick)
