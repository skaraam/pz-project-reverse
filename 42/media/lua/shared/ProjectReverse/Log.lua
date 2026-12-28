-- Shared table, settings and logger for Project Reverse.
ProjectReverse = ProjectReverse or {}
local PR = ProjectReverse

PR.VERSION = "0.7.0"
PR.LEVEL_NAMES = { "TRACE", "DEBUG", "INFO", "WARN", "ERROR" }
PR.LEVELS = { TRACE = 1, DEBUG = 2, INFO = 3, WARN = 4, ERROR = 5 }
PR.debugMenu = false
PR.effects = true
PR.logLevel = 3 -- INFO. Players change it in Options, Mods. See client/ProjectReverse/Options.lua.

local DEFAULTS = { TwoMindsXp = 1.5, TwoMindsPanic = 0.5, TwoMindsUnhappiness = 10, TwoMindsDreamChance = 20,
    CareDays = 14, CareZombies = 8, CareDamagedChance = 25,
    WarningRange = 6, VisionDays = 30, SecondChance = true, TimeTravelerPoints = 0 }

function PR.setting(name)
    local vars = SandboxVars and SandboxVars.ProjectReverse
    local value = vars and vars[name]
    if value == nil then return DEFAULTS[name] end
    return value
end

function PR.logs(level) return PR.LEVELS[level] >= PR.logLevel end

-- fields is a flat list: { "key", value, "key", value }
function PR.log(level, event, fields)
    if not PR.logs(level) then return end
    local line = "[ProjectReverse] level=" .. level .. " event=" .. event
    if fields then
        for i = 1, #fields, 2 do
            line = line .. " " .. tostring(fields[i]) .. "=" .. tostring(fields[i + 1])
        end
    end
    print(line)
end

return PR
