-- Helpers shared by all traits.
require "ProjectReverse/Log"
local PR = ProjectReverse

function PR.hasTrait(player, name)
    local trait = CharacterTrait.get(ResourceLocation.of("projectreverse:" .. name))
    return trait ~= nil and player:hasTrait(trait)
end

-- Saved with the character.
function PR.memory(player)
    local data = player:getModData()
    data.ProjectReverse = data.ProjectReverse or {}
    return data.ProjectReverse
end

-- Calls fn(player) for every living player this side is responsible for.
function PR.eachPlayer(fn)
    local online = isServer() and getOnlinePlayers() or nil
    local count = online and online:size() or getNumActivePlayers()
    for i = 0, count - 1 do
        local player = nil
        if online then player = online:get(i) else player = getSpecificPlayer(i) end
        if player and not player:isDead() then fn(player) end
    end
end

-- Where the body is, and whether the mind is somewhere else. Scrap Gadgets leaves the body behind while you control a machine.
function PR.bodyPlace(player)
    if ScrapGadgets and ScrapGadgets.bodyPlace then return ScrapGadgets.bodyPlace(player) end
    return player:getX(), player:getY(), player:getZ(), false
end

-- Where a point is, seen from the player: ahead, behind, left or right.
function PR.direction(player, x, y)
    local facing = player:getForwardDirection()
    local dx, dy = x - player:getX(), y - player:getY()
    local ahead = facing:getX() * dx + facing:getY() * dy
    local right = facing:getX() * dy - facing:getY() * dx -- y grows to the south
    if math.abs(ahead) >= math.abs(right) then return ahead > 0 and "ahead" or "behind" end
    return right > 0 and "right" or "left"
end

-- Plays an effect on the player's own screen. See client/ProjectReverse/Effects.lua.
function PR.show(player, kind, square)
    square = square or player:getCurrentSquare()
    if not square then return end
    local x, y, z = square:getX(), square:getY(), square:getZ()
    if isServer() then
        sendServerCommand(player, "ProjectReverse", "effect", { kind = kind, x = x, y = y, z = z })
    else
        PR.playEffect(player, kind, x, y, z)
    end
end

return PR
