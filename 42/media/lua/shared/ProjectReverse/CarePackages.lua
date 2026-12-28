-- Finally Understood: in dire need, your older self sends a package with what you need.
require "ProjectReverse/Common"
local PR = ProjectReverse

local MIN_HOURS = 1 -- between packages, even when the sandbox setting is 0
local ZOMBIE_RANGE = 10 -- tiles
local DAMAGED_CONDITION = 0.4
local NOTES_PER_NEED = 2

-- The limits are where the game's own status icons reach their third level, out of four.
local VERY_HUNGRY, VERY_THIRSTY, VERY_UNHAPPY, VERY_STRESSED = 0.45, 0.7, 60, 0.75
local COLD_BODY = 35 -- degrees Celsius, the second level
local LOW_HEALTH, HURT_HEALTH, MANY_BLEEDING = 40, 70, 3

local function stat(player, name) return player:getStats():get(CharacterStat[name]) end

local function zombiesNear(player)
    local zombies = getCell():getZombieList()
    local count = 0
    for i = 0, zombies:size() - 1 do
        local z = zombies:get(i)
        local dx, dy = z:getX() - player:getX(), z:getY() - player:getY()
        if not z:isDead() and dx * dx + dy * dy <= ZOMBIE_RANGE * ZOMBIE_RANGE
            and math.floor(z:getZ()) == math.floor(player:getZ()) then
            count = count + 1
        end
    end
    return count
end

local function isHurt(player)
    local body = player:getBodyDamage()
    local health, bleeding = body:getOverallBodyHealth(), body:getNumPartsBleeding()
    return health < LOW_HEALTH or bleeding >= MANY_BLEEDING or (bleeding > 0 and health < HURT_HEALTH)
end

-- The weapon for the character's best fighting skill. On a tie, the first one.
local WEAPONS = {
    { "Blunt", { "Base.BaseballBat", "Base.Crowbar" } }, { "SmallBlunt", { "Base.Nightstick", "Base.Hammer" } },
    { "Axe", { "Base.HandAxe", "Base.Axe" } }, { "LongBlade", "Base.Machete" }, { "SmallBlade", "Base.HuntingKnife" },
    { "Spear", "Base.SpearHuntingKnife" },
}
local function bestWeapon(player)
    local best, bestLevel = nil, -1
    for _, entry in ipairs(WEAPONS) do
        local level = player:getPerkLevel(Perks[entry[1]])
        if level > bestLevel then best, bestLevel = entry[2], level end
    end
    return best
end

local BOOKS = {
    "Base.Book_Philosophy", "Base.Book_SciFi", "Base.Book_Fantasy", "Base.Book_AdventureNonFiction", "Base.Book_Nature",
    "Base.Book_Travel", "Base.Paperback_SciFi", "Base.Paperback_Science", "Base.Paperback_AdventureNonFiction",
}
local function comfort(player)
    if player:hasTrait(CharacterTrait.ILLITERATE) then
        return { "Base.PillsAntiDep", "Base.Chocolate", "Base.Chocolate" }
    end
    local first = ZombRand(#BOOKS) + 1
    local second = first % #BOOKS + 1
    return { BOOKS[first], BOOKS[second], "Base.Chocolate" }
end

local SNACK = { "Base.BeefJerky", "Base.GranolaBar", "Base.Crisps", "Base.DehydratedMeatStick" }
local CAN = { "Base.TinnedSoup", "Base.TinnedBeans", "Base.CannedChili", "Base.CannedBolognese", "Base.CannedPeaches" }

-- Most urgent first. Only the first need that applies is answered.
-- A list in place of an item means one of these, at random.
PR.NEEDS = {
    { name = "zombies",
      dire = function(p) return zombiesNear(p) >= PR.setting("CareZombies") end,
      items = function(p) return { bestWeapon(p), "Base.HuntingKnife", "Base.Bandage", "Base.Bandage" } end },
    { name = "wounds",
      dire = isHurt,
      items = function() return { "Base.Bandage", "Base.Bandage", "Base.Bandage", { "Base.Disinfectant", "Base.AlcoholWipes" }, "Base.SutureNeedle", "Base.Pills" } end },
    { name = "thirst",
      dire = function(p) return stat(p, "THIRST") >= VERY_THIRSTY end,
      items = function() return { "Base.WaterBottle", "Base.WaterBottle", "Base.Canteen" } end },
    { name = "hunger",
      dire = function(p) return stat(p, "HUNGER") >= VERY_HUNGRY end,
      items = function() return { { "Base.PeanutButter", "Base.JamFruit" }, SNACK, SNACK, "Base.TinOpener", CAN, CAN } end },
    { name = "cold",
      dire = function(p) return stat(p, "TEMPERATURE") < COLD_BODY end,
      items = function() return { { "Base.Jumper_PoloNeck", "Base.Jumper_VNeck" }, { "Base.Hat_WoolyHat", "Base.Hat_Beany" }, "Base.Scarf_White", "Base.Gloves_LeatherGloves", "Base.Socks_Heavy", { "Base.Lighter", "Base.Matches" } } end },
    { name = "distress",
      dire = function(p) return stat(p, "UNHAPPINESS") >= VERY_UNHAPPY or stat(p, "STRESS") >= VERY_STRESSED end,
      items = comfort },
}

local function findNeed(player)
    for _, need in ipairs(PR.NEEDS) do
        if need.dire(player) then return need end
    end
    return nil
end

-- Somewhere a person can stand: a floor, with no furniture, tree, car or fire on it.
local function isOpen(square)
    return square:isSolidFloor() and square:isFree(false) and not square:isVehicleIntersecting() and not square:haveFire()
end

local function zombieAt(square)
    local zombies = getCell():getZombieList()
    for i = 0, zombies:size() - 1 do
        local z = zombies:get(i)
        local dx, dy = z:getX() - square:getX(), z:getY() - square:getY()
        if not z:isDead() and dx * dx + dy * dy < 4 then return true end
    end
    return false
end

-- Walks outward from the player, tile by tile, and never through walls, windows or closed doors.
-- So every tile in the result can be reached on foot, in at most `steps` steps.
local function reachable(here, steps)
    local found, seen = {}, { [here:getX() .. "," .. here:getY()] = true }
    local edge = { here }
    for step = 1, steps do
        local nextEdge = {}
        for _, from in ipairs(edge) do
            for _, d in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do
                local x, y = from:getX() + d[1], from:getY() + d[2]
                local key = x .. "," .. y
                if not seen[key] then
                    local square = getCell():getGridSquare(x, y, here:getZ())
                    if square and isOpen(square) and not from:isBlockedTo(square) then
                        seen[key] = true
                        table.insert(nextEdge, square)
                        table.insert(found, { square = square, steps = step })
                    end
                end
            end
        end
        edge = nextEdge
    end
    return found
end

-- A random tile that the player can walk to. Closer when zombies are the problem.
local function landingSquare(player, need)
    local here = player:getCurrentSquare()
    if not here then return nil end
    local nearest, farthest = 2, 6
    if need.name == "zombies" then nearest, farthest = 1, 2 end
    local all, good = reachable(here, farthest), {}
    for _, entry in ipairs(all) do
        if entry.steps >= nearest and not zombieAt(entry.square) then table.insert(good, entry) end
    end
    if #good == 0 then good = all end
    if #good == 0 then return here end
    return good[ZombRand(#good) + 1].square
end

local function writeNote(need)
    local note = instanceItem("Base.SheetPaper2")
    note:setName(getText("IGUI_ProjectReverse_NoteName"))
    note:setCustomName(true)
    note:addPage(1, getText("IGUI_ProjectReverse_Note_" .. need.name .. "_" .. (ZombRand(NOTES_PER_NEED) + 1)))
    return note
end

-- Damaged on the way: about half of the things are gone and weapons are worn.
local function buildPackage(player, need, damaged)
    local parcel = instanceItem("Base.Parcel_Large")
    parcel:getModData().ProjectReversePackage = true -- so the glow finds it
    local contents = parcel:getInventory()
    local wanted, sent = need.items(player), {}
    local keep = damaged and math.ceil(#wanted / 2) or #wanted
    for i = 1, keep do
        local id = wanted[i]
        if type(id) == "table" then id = id[ZombRand(#id) + 1] end
        local item = instanceItem(id)
        if item then
            if damaged and instanceof(item, "HandWeapon") then
                item:setCondition(math.max(1, math.floor(item:getConditionMax() * DAMAGED_CONDITION)))
            end
            contents:AddItem(item)
            table.insert(sent, id)
        else
            PR.log("ERROR", "care_item_missing", { "item", id })
        end
    end
    contents:AddItem(writeNote(need))
    return parcel, sent
end

local function send(player, need, damaged)
    local square = landingSquare(player, need)
    if not square then return end
    local parcel, sent = buildPackage(player, need, damaged)
    square:AddWorldInventoryItem(parcel, ZombRandFloat(0.25, 0.75), ZombRandFloat(0.25, 0.75), 0)
    PR.memory(player).packageAt = getGameTime():getWorldAgeHours()
    PR.log("INFO", "care_package", { "need", need.name, "damaged", damaged, "x", square:getX(), "y", square:getY(),
        "z", square:getZ(), "items", table.concat(sent, ",") })
    PR.show(player, "package", square)
end

-- For the debug menu: sends a package without checking the need or the waiting time.
function PR.sendPackage(player, name, damaged)
    for _, need in ipairs(PR.NEEDS) do
        if need.name == name then send(player, need, damaged) end
    end
end

function PR.checkCare(player)
    if not PR.hasTrait(player, "finallyunderstood") then return end
    local mind, now = PR.memory(player), getGameTime():getWorldAgeHours()
    local wait = math.max(PR.setting("CareDays") * 24, MIN_HOURS)
    if mind.packageAt and now - mind.packageAt < wait then return end
    -- The aim has to be exact, so not in a moving car. A sleeper would miss it.
    if player:getVehicle() or player:isAsleep() then return end
    local _, _, _, away = PR.bodyPlace(player)
    if away then return end -- it would land at the machine you control, not at you
    local need = findNeed(player)
    if PR.logs("TRACE") then PR.log("TRACE", "care_check", { "need", need and need.name or "none", "zombies", zombiesNear(player) }) end
    if need then send(player, need, ZombRand(100) < PR.setting("CareDamagedChance")) end
end

local function everyMinute()
    if isClient() then return end -- in multiplayer, the server sends packages
    PR.eachPlayer(function(player)
        local ok, err = pcall(PR.checkCare, player)
        if not ok then PR.log("ERROR", "care_check_failed", { "error", '"' .. tostring(err) .. '"' }) end
    end)
end

Events.EveryOneMinute.Add(everyMinute)
