-- What the player sees and hears: lines, blue flashes, sounds, and a glow around a new package.
-- Only for this player's screen. In multiplayer the server asks for it, see PR.show.
require "ProjectReverse/Common"
local PR = ProjectReverse

local FLASH_MS = 130 -- each step of a flash: on, off, on, off
local GLOW_MS, BLINK_MS = 15000, 500
local BLUE = { 0.45, 0.8, 1 }

-- line: text to say. flashes: how many. blink: the screen goes dark for a moment.
local KINDS = {
    package = { flashes = 3, radius = 7, sounds = { "RadioZap", "StoreItemParcelLarge" }, glow = true },
    vision = { line = "LastVision", flashes = 2, radius = 9, sounds = { "RadioZap", "LightbulbBurnedOut" }, blink = true },
    vanish = { flashes = 4, radius = 8, sounds = { "RadioZap", "LightbulbBurnedOut" } },
    memory = { line = "SecondChance", flashes = 2, radius = 6, sounds = { "RadioZap" }, blink = true },
    dream = { line = "Dream" },
}

local active = {}

function PR.zap(player)
    if PR.effects then player:playSoundLocal("RadioZap") end
end

local function setLight(effect, on)
    if on and not effect.light then
        effect.light = getCell():addLamppost(effect.x, effect.y, effect.z, BLUE[1], BLUE[2], BLUE[3], effect.radius)
    elseif not on and effect.light then
        getCell():removeLamppost(effect.light)
        effect.light = nil
    end
end

-- Only parcels sent by this mod, never one that was already there.
local function setGlow(effect, on)
    local square = getCell():getGridSquare(effect.x, effect.y, effect.z)
    if not square then return end
    local objects = square:getWorldObjects()
    for i = 0, objects:size() - 1 do
        local object = objects:get(i)
        local item = object:getItem()
        if item and item:getModData().ProjectReversePackage then
            object:setOutlineHighlightCol(effect.num, BLUE[1], BLUE[2], BLUE[3], 1)
            object:setOutlineHighlight(effect.num, on)
        end
    end
end

function PR.playEffect(player, name, x, y, z)
    local kind = KINDS[name]
    if name == "package" then
        player:Say(getText("IGUI_ProjectReverse_Package_" .. PR.direction(player, x + 0.5, y + 0.5)))
    elseif kind.line then
        player:Say(getText("IGUI_ProjectReverse_" .. kind.line))
    end
    if PR.effects then
        for _, sound in ipairs(kind.sounds or {}) do player:playSoundLocal(sound) end
        if kind.blink then UIManager.FadeIn(player:getPlayerNum(), 1) end
    end
    local flashes = PR.effects and kind.flashes or 0
    if flashes > 0 or kind.glow then
        table.insert(active, { num = player:getPlayerNum(), x = x, y = y, z = z, radius = kind.radius,
            start = getTimestampMs(), steps = flashes * 2, glow = kind.glow })
    end
    PR.log("DEBUG", "effect", { "kind", name, "flashes", flashes })
end

-- Returns false when the effect is over.
local function update(effect)
    local age = getTimestampMs() - effect.start
    local step = math.floor(age / FLASH_MS)
    setLight(effect, step < effect.steps and step % 2 == 0)
    local glowing = effect.glow and age < GLOW_MS
    if effect.glow then setGlow(effect, glowing and math.floor(age / BLINK_MS) % 2 == 0) end
    return step < effect.steps or glowing
end

local function onTick()
    for i = #active, 1, -1 do
        local ok, running = pcall(update, active[i])
        if not ok then
            PR.log("ERROR", "effect_failed", { "error", '"' .. tostring(running) .. '"' })
            pcall(setLight, active[i], false)
        end
        if not ok or not running then table.remove(active, i) end
    end
end

local function onServerCommand(module, command, args)
    if module ~= "ProjectReverse" or command ~= "effect" or not KINDS[args.kind] then return end
    local player = getSpecificPlayer(0)
    if player then PR.playEffect(player, args.kind, args.x, args.y, args.z) end
end

Events.OnTick.Add(onTick)
Events.OnServerCommand.Add(onServerCommand)
