MBAI = MBAI or {}

function MBAI.isAdminConsole(ply)
    return not IsValid(ply) or ply:IsAdmin()
end

function MBAI.botNames()
    local result = {}
    for name in string.gmatch(MBAI.CV_NAMES:GetString(), "([^,]+)") do
        name = string.Trim(name)
        if name ~= "" then table.insert(result, name) end
    end
    if #result == 0 then result = {"MelonBot"} end
    return result
end

function MBAI.shuffledCopy(source)
    local copy = table.Copy(source)
    for i = #copy, 2, -1 do
        local j = math.random(i)
        copy[i], copy[j] = copy[j], copy[i]
    end
    return copy
end

function MBAI.currentBotBaseNames()
    local used = {}
    for _, bot in ipairs(player.GetBots()) do
        if IsValid(bot) then
            local base = string.gsub(bot:Nick(), "%s*%[BOT%]%s*$", "")
            used[string.lower(base)] = true
        end
    end
    return used
end

function MBAI.addBots(amount)
    if game.SinglePlayer() then
        print(MBAI.TAG .. "Nao e possivel criar player bots no modo Um jogador. Inicie um servidor multijogador local.")
        return
    end
    amount = math.Clamp(tonumber(amount) or 1, 1, 31)
    local names = MBAI.shuffledCopy(MBAI.botNames())
    local used = MBAI.currentBotBaseNames()
    local available = {}
    for _, name in ipairs(names) do
        if not used[string.lower(name)] then table.insert(available, name) end
    end

    local added = 0
    for i = 1, amount do
        local base
        if #available > 0 then
            base = table.remove(available, 1)
        else
            local seed = names[((i - 1) % #names) + 1]
            local suffix = 2
            base = seed .. " " .. tostring(suffix)
            while used[string.lower(base)] do
                suffix = suffix + 1
                base = seed .. " " .. tostring(suffix)
            end
        end
        used[string.lower(base)] = true
        local bot = player.CreateNextBot(base .. " [BOT]")
        if IsValid(bot) then added = added + 1 end
    end
    print(MBAI.TAG .. "Bots adicionados: " .. added)
end

concommand.Add("mb_bot_add", function(ply, _, args)
    if not MBAI.isAdminConsole(ply) then return end
    MBAI.addBots(args[1])
end, nil, "Adiciona bots ao Melonbomber. Ex.: mb_bot_add 3")

concommand.Add("mb_bot_fill", function(ply, _, args)
    if not MBAI.isAdminConsole(ply) then return end
    local target = math.Clamp(tonumber(args[1]) or 8, 1, 32)
    MBAI.addBots(math.max(0, target - #player.GetAll()))
end, nil, "Completa a partida ate o total informado. Ex.: mb_bot_fill 8")

concommand.Add("mb_bot_removeall", function(ply)
    if not MBAI.isAdminConsole(ply) then return end
    for _, bot in ipairs(player.GetBots()) do
        bot:Kick("Bots removidos")
    end
    print(MBAI.TAG .. "Todos os bots foram removidos.")
end, nil, "Remove todos os bots.")

concommand.Add("mb_bot_remove", function(ply, _, args)
    if not MBAI.isAdminConsole(ply) then return end
    local amount = math.Clamp(tonumber(args[1]) or 1, 1, 31)
    local bots = player.GetBots()
    for i = 1, math.min(amount, #bots) do
        if IsValid(bots[i]) then bots[i]:Kick("Bot removido") end
    end
end, nil, "Remove uma quantidade de bots. Ex.: mb_bot_remove 2")

local voteSession = 0
local scheduledVoteSession = -1

