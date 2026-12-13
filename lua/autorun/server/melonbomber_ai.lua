-- Melonbomber AI Bots - v1.0.2
-- Carregador modular do addon.
if CLIENT then return end

MBAI = MBAI or {}
MBAI.VERSION = "1.0.1"

local MODULES = {
    "core.lua",
    "state.lua",
    "navigation.lua",
    "strategy.lua",
    "powers.lua",
    "movement.lua",
    "rounds.lua",
    "bots.lua",
    "voting.lua",
    "settings.lua"
}

for _, fileName in ipairs(MODULES) do
    include("melonbomber_ai/" .. fileName)
end
