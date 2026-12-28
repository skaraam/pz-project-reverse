-- Settings in Options, Mods.
require "ProjectReverse/Log"
local PR = ProjectReverse
if not (PZAPI and PZAPI.ModOptions) then return end

local options = PZAPI.ModOptions:create("ProjectReverse", "Project Reverse")
local level = options:addComboBox("logLevel", "IGUI_ProjectReverse_LogLevel")
for i, name in ipairs(PR.LEVEL_NAMES) do level:addItem(name, i == PR.logLevel) end
options:addTickBox("effects", "IGUI_ProjectReverse_Effects", true)
options:addTickBox("debugMenu", "IGUI_ProjectReverse_DebugMenu", false)

local function apply()
    local value = options:getOption("logLevel"):getValue()
    if value then PR.logLevel = value end
    PR.effects = options:getOption("effects"):getValue() ~= false
    PR.debugMenu = options:getOption("debugMenu"):getValue() == true
end
options.apply = apply
Events.OnGameStart.Add(apply)
