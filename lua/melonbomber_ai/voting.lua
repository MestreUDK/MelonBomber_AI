MBAI = MBAI or {}

MBAI.VoteSession = MBAI.VoteSession or 0
MBAI.LastMapVoting = MBAI.LastMapVoting or false

function MBAI.availableMapKeys()
    local keys = {}
    if not MapTypes then return keys end
    for _, map in pairs(MapTypes) do
        if map and map.key then table.insert(keys, map.key) end
    end
    table.sort(keys)
    return keys
end

function MBAI.chooseBotVote(keys, mode)
    if #keys == 0 then return nil end
    if mode == 1 then return keys[math.random(#keys)] end
    local counts = {}
    for _, k in ipairs(keys) do counts[k] = 0 end
    if GAMEMODE and GAMEMODE.MapVotes then
        for _, map in pairs(GAMEMODE.MapVotes) do
            if map and map.key and counts[map.key] ~= nil then
                counts[map.key] = counts[map.key] + 1
            end
        end
    end
    local minCount, choices
    for _, k in ipairs(keys) do
        local c = counts[k]
        if minCount == nil or c < minCount then
            minCount, choices = c, {k}
        elseif c == minCount then
            table.insert(choices, k)
        end
    end
    return choices[math.random(#choices)]
end

function MBAI.submitBotVote(bot, mapKey)
    if not IsValid(bot) or not GAMEMODE or not GAMEMODE.MapVoting or not MapTypes then return end
    local found
    for _, map in pairs(MapTypes) do
        if map.key == mapKey then found = map break end
    end
    if not found then return end
    GAMEMODE.MapVotes = GAMEMODE.MapVotes or {}
    GAMEMODE.MapVotes[bot] = found
    if GAMEMODE.NetworkMapVotes then GAMEMODE:NetworkMapVotes() end
    MBAI.debugPrint(bot:Nick(), "votou no mapa " .. mapKey)
end

hook.Add("Think", "MBAI_AutoMapVote", function()
    if not GAMEMODE or GAMEMODE.Name ~= "Melonbomber" then return end

    local mapVoting = GAMEMODE.MapVoting == true
    if mapVoting and not MBAI.LastMapVoting then
        MBAI.VoteSession = (MBAI.VoteSession or 0) + 1
        local session = MBAI.VoteSession
        local keys = MBAI.availableMapKeys()
        local mode = MBAI.CV_VOTE_MODE:GetInt()

        if mode > 0 and #keys > 0 then
            for i, bot in ipairs(player.GetBots()) do
                local chosen = MBAI.chooseBotVote(keys, mode)
                local delay = MBAI.CV_VOTE_DELAY:GetFloat()
                    + (i - 1) * math.Rand(0.35, 0.9)
                    + math.Rand(0, 1.2)

                timer.Simple(delay, function()
                    if session ~= MBAI.VoteSession then return end
                    if not GAMEMODE or GAMEMODE.MapVoting ~= true then return end
                    MBAI.submitBotVote(bot, chosen)
                end)
            end
        end
    elseif not mapVoting and MBAI.LastMapVoting then
        -- Invalida todos os timers que ainda pertençam à votação encerrada.
        MBAI.VoteSession = (MBAI.VoteSession or 0) + 1
    end

    MBAI.LastMapVoting = mapVoting
end)
