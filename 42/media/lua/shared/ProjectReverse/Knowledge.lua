-- Knowledge from the Future: the blueprints a Time Traveler knows from the start.
--
-- Other mods can add their own. Once all mods are loaded, call this for each recipe, by its name without the module:
--     Events.OnGameStart.Add(function()
--         if ProjectReverse and ProjectReverse.addBlueprint then ProjectReverse.addBlueprint("MyRecipe") end
--     end)
-- This function never changes, so mods that use it keep working.
require "ProjectReverse/Common"
local PR = ProjectReverse

local blueprints, known = {}, {}

function PR.addBlueprint(recipe)
    if type(recipe) ~= "string" or recipe == "" then return PR.log("WARN", "blueprint_ignored", { "recipe", recipe }) end
    if known[recipe] then return end
    known[recipe] = true
    table.insert(blueprints, recipe)
    PR.log("DEBUG", "blueprint_added", { "recipe", recipe })
end

-- Checked again and again, so it doesn't matter when a mod adds its blueprints or when the character was made.
function PR.teach(player)
    if not PR.hasTrait(player, "knowledgefromthefuture") then return end
    local learned, count = player:getKnownRecipes(), 0
    for _, recipe in ipairs(blueprints) do
        if not learned:contains(recipe) then
            player:learnRecipe(recipe)
            count = count + 1
        end
    end
    if count > 0 then PR.log("INFO", "blueprints_known", { "new", count, "all", #blueprints }) end
end

local function everyMinute()
    if isClient() then return end -- in multiplayer, the server teaches
    PR.eachPlayer(PR.teach)
end

Events.EveryOneMinute.Add(everyMinute)
