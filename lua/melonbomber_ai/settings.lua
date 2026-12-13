MBAI = MBAI or {}

cvars.AddChangeCallback("mb_ai_enabled", function(_, old, new)
    local enabled = tonumber(new) == 1
    MBAI.announce("IA " .. (enabled and "ativada." or "desativada."))
    if not enabled then
        for _, bot in ipairs(player.GetBots()) do MBAI.resetBotState(bot, "IA desativada") end
    end
end, "MBAI_EnabledConfirmation")

cvars.AddChangeCallback("mb_ai_difficulty", function(_, old, new)
    local value = math.Clamp(tonumber(new) or 2, 1, 3)
    MBAI.announce("Dificuldade definida como " .. MBAI.difficultyName(value) .. " (" .. value .. ").")
end, "MBAI_DifficultyConfirmation")

cvars.AddChangeCallback("mb_ai_debug", function(_, old, new)
    MBAI.announce("Debug " .. ((tonumber(new) or 0) == 1 and "ativado." or "desativado."))
end, "MBAI_DebugConfirmation")

cvars.AddChangeCallback("mb_ai_vote_mode", function(_, old, new)
    local value = math.Clamp(tonumber(new) or 2, 0, 2)
    MBAI.announce("Votacao dos bots definida como " .. MBAI.voteModeName(value) .. " (" .. value .. ").")
end, "MBAI_VoteModeConfirmation")

cvars.AddChangeCallback("mb_ai_vote_delay", function(_, old, new)
    MBAI.announce("Atraso base da votacao definido para " .. string.format("%.1f", tonumber(new) or 2.5) .. " segundo(s).")
end, "MBAI_VoteDelayConfirmation")

cvars.AddChangeCallback("mb_ai_win_chat", function(_, old, new)
    MBAI.announce("Mensagens de vitoria dos bots " .. ((tonumber(new) or 0) == 1 and "ativadas." or "desativadas."))
end, "MBAI_WinChatConfirmation")

concommand.Add("mb_ai_reset", function(ply)
    if not MBAI.isAdminConsole(ply) then return end
    local count = 0
    for _, bot in ipairs(player.GetBots()) do
        bot.MBAI_StaticTarget = nil
        bot.MBAI_ForceNewCrate = true
        MBAI.resetBotSearch(bot, "comando manual", "expand")
        bot.MBAI_LastBombAt = CurTime()
        bot.MBAI_NoBombAlerted = false
        count = count + 1
    end
    MBAI.announce("Busca da IA reiniciada para " .. count .. " bot(s); prioridade temporaria: abrir caixas.")
end, nil, "Reinicia rotas e objetivos dos bots. Ex.: mb_ai_reset")

concommand.Add("mb_ai_status", function(ply)
    if IsValid(ply) then
        ply:ChatPrint("Melonbomber AI v1.0.2: " .. (MBAI.CV_ENABLED:GetBool() and "ativada" or "desativada") .. ", dificuldade " .. MBAI.CV_DIFFICULTY:GetInt() .. ", bots " .. #player.GetBots())
    else
        print(MBAI.TAG .. "ativada=" .. tostring(MBAI.CV_ENABLED:GetBool()) .. " dificuldade=" .. MBAI.CV_DIFFICULTY:GetInt() .. " bots=" .. #player.GetBots())
    end
end)
