MBAI = MBAI or {}

MBAI.RoundSerial = MBAI.RoundSerial or 0
MBAI.WinChatSerial = MBAI.WinChatSerial or -1
MBAI.PendingWinChatTimer = MBAI.PendingWinChatTimer or nil

hook.Add("OnStartRound", "MBAI_ResetOnStartRound", function()
    MBAI.RoundSerial = (MBAI.RoundSerial or 0) + 1
    MBAI.WinChatSerial = -1
    if MBAI.PendingWinChatTimer and timer.Exists(MBAI.PendingWinChatTimer) then
        timer.Remove(MBAI.PendingWinChatTimer)
    end
    MBAI.PendingWinChatTimer = nil

    for _, bot in ipairs(player.GetBots()) do
        MBAI.resetBotState(bot, "OnStartRound")
        bot.MBAI_WasRoundActive = true
    end
end)

MBAI.WIN_MESSAGES = {
    "Boa sorte na proxima!",
    "Achei facil!",
    "Foi uma boa partida!",
    "Quase me pegou!",
    "Treine mais um pouco!",
    "Essa foi minha!",
    "Nos vemos na proxima rodada!",
    "GG!"
}

function MBAI.chooseWinMessage(bot)
    local choices = {}
    for _, message in ipairs(MBAI.WIN_MESSAGES) do
        if message ~= bot.MBAI_LastWinMessage then table.insert(choices, message) end
    end
    if #choices == 0 then choices = MBAI.WIN_MESSAGES end
    local message = choices[math.random(#choices)]
    bot.MBAI_LastWinMessage = message
    return message
end

hook.Add("OnEndRound", "MBAI_ResetOnEndRound", function()
    local serial = MBAI.RoundSerial or 0
    local winner = GAMEMODE and GAMEMODE.RoundWinner or nil

    -- OnEndRound pode ser disparado mais de uma vez por algumas versões do gamemode.
    if MBAI.WinChatSerial ~= serial then
        MBAI.WinChatSerial = serial
        if MBAI.CV_WIN_CHAT:GetBool() and IsValid(winner) and winner:IsBot() then
            local message = MBAI.chooseWinMessage(winner)
            local timerName = "MBAI_WinChat_" .. tostring(serial)
            MBAI.PendingWinChatTimer = timerName
            timer.Create(timerName, math.Rand(0.8, 1.8), 1, function()
                if MBAI.RoundSerial ~= serial then return end
                if IsValid(winner) then winner:Say(message, false) end
                if MBAI.PendingWinChatTimer == timerName then MBAI.PendingWinChatTimer = nil end
            end)
        end
    end

    for _, bot in ipairs(player.GetBots()) do
        MBAI.resetBotState(bot, "OnEndRound")
        bot.MBAI_WasRoundActive = false
    end
end)

function MBAI.installOverride()
    if not GAMEMODE or GAMEMODE.Name ~= "Melonbomber" then return false end
    if GAMEMODE.MBAI_Installed then return true end

    GAMEMODE.MBAI_OriginalBotMove = GAMEMODE.BotMove
    GAMEMODE.BotMove = MBAI.enhancedBotMove
    GAMEMODE.MBAI_Installed = true
    print(MBAI.TAG .. "IA v1.0.2 instalada no Melonbomber.")
    return true
end

hook.Add("Initialize", "MBAI_InstallInitialize", function()
    timer.Simple(0, MBAI.installOverride)
end)

hook.Add("InitPostEntity", "MBAI_InstallPostEntity", function()
    timer.Simple(0, MBAI.installOverride)
end)

hook.Add("OnReloaded", "MBAI_InstallReloaded", function()
    timer.Simple(0, MBAI.installOverride)
end)
