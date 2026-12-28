-- The trait points of the Time Traveler come from the sandbox settings. The game reads an occupation's points only once from the scripts and can't change them,
-- so the occupation is made anew with the right number whenever the screen with the occupations opens.
require "OptionScreens/CharacterCreationProfession"
require "ProjectReverse/Log"
local PR = ProjectReverse

local function wantedPoints()
    local option = getSandboxOptions():getOptionByName("ProjectReverse.TimeTravelerPoints")
    return option and option:getValue() or 0
end

-- Everything stays the same, only the points change.
local function copyWith(old, points)
    local fresh = CharacterProfessionDefinition.addCharacterProfessionDefinition(old:getType(), "UI_prof_ProjectReverseTimeTraveler", points, "UI_profdesc_ProjectReverseTimeTraveler", "profession_timetraveler")
    fresh:setDescription(old:getDescription()) -- the game adds the skills to it
    local traits, recipes = old:getGrantedTraits(), old:getGrantedRecipes()
    for i = 0, traits:size() - 1 do fresh:addGrantedTrait(traits:get(i)) end
    for i = 0, recipes:size() - 1 do fresh:addGrantedRecipe(recipes:get(i)) end
    for perk, level in pairs(transformIntoKahluaTable(old:getXpBoosts())) do fresh:addXPBoost(perk, level:intValue()) end
    return fresh
end

function PR.applyPoints(screen)
    local old = CharacterProfessionDefinition.getCharacterProfessionDefinition(CharacterProfession.get(ResourceLocation.of("projectreverse:timetraveler")))
    local points = wantedPoints()
    if not old or old:getCost() == points then return end
    local fresh = copyWith(old, points)
    for _, entry in ipairs(screen.listboxProf and screen.listboxProf.items or {}) do
        if entry.item:getType() == fresh:getType() then entry.item = fresh end
    end
    if screen.profession and screen.profession:getType() == fresh:getType() then
        screen.profession, screen.cost = fresh, fresh:getCost()
    end
    PR.log("INFO", "occupation_points", { "points", points, "before", old:getCost() })
end

local setVisible = CharacterCreationProfession.setVisible
function CharacterCreationProfession:setVisible(visible, joypadData)
    if visible then
        local ok, err = pcall(PR.applyPoints, self)
        if not ok then PR.log("ERROR", "occupation_points_failed", { "error", '"' .. tostring(err) .. '"' }) end
    end
    return setVisible(self, visible, joypadData)
end
