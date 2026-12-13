MBAI = MBAI or {}

function MBAI.resetBotState(ply, reason)
    if not IsValid(ply) or not ply:IsBot() then return end
    ply.MBAI_Path = nil
    ply.MBAI_PathReason = nil
    ply.MBAI_GoalUntil = 0
    ply.MBAI_NextThink = 0
    ply.MBAI_StuckTicks = 0
    ply.MBAI_GridHistory = {}
    ply.MBAI_Blocked = {}
    ply.MBAI_LastProgressPos = nil
    ply.MBAI_ProgressCheck = nil
    ply.MBAI_LastAction = CurTime()
    ply.MBAI_PostBombUntil = 0
    ply.MBAI_EscapeGraceUntil = 0
    ply.MBAI_BombOriginX = nil
    ply.MBAI_BombOriginY = nil
    ply.MBAI_LastBombAt = CurTime()
    ply.MBAI_NoBombAlerted = false
    ply.MBAI_ForcedAction = nil
    ply.MBAI_ForcedActionUntil = 0
    ply.MBAI_ResetCount = 0
    ply.MBAI_StaticTarget = nil
    ply.MBAI_ForceNewCrate = false
    ply.MBAI_TargetGridX, ply.MBAI_TargetGridY = nil, nil
    ply.MBAI_PickupTarget = nil
    ply.MBAI_PickupTargetX, ply.MBAI_PickupTargetY = nil, nil
    ply.MBAI_LastPickupScan = 0
    ply.MBAI_LastPickupCount = 0
    ply.MBAI_NextSpecialThink = 0
    ply.MBAI_RemoteArmedAt = nil
    ply.MBAI_LastSpecialAt = 0
    ply.MBAI_FailedAttackCells = {}
    ply.MBAI_EscapeRejected = {}
    ply.MBAI_EscapeFailures = 0
    ply.MBAI_SafeDestinationX, ply.MBAI_SafeDestinationY = nil, nil
    ply.MBAI_EscapeLockedUntil = 0
    ply.MBAI_EscapeStartedAt = 0
    ply.MBAI_EscapePreviousX, ply.MBAI_EscapePreviousY = nil, nil
    ply.MBAI_EscapeReplanAt = 0
    ply.MBAI_EscapeInvalidCount = 0
    ply.MBAI_LastOscillationAt = 0
    ply.MBAI_LastOscillationPair = nil
    ply.MBAI_LastReturnDebugAt = 0
    ply.MBAI_LastPhase = nil
    ply.MBAI_LastAggressiveTarget = nil
    ply.MBAI_LastWinMessage = nil
    if reason then MBAI.debugPrint(ply:Nick(), "estado reiniciado: " .. reason) end
end

function MBAI.resetBotSearch(ply, reason, forceAction)
    if not IsValid(ply) or not ply:IsBot() then return end
    ply.MBAI_Path = nil
    ply.MBAI_PathReason = nil
    ply.MBAI_GoalUntil = 0
    ply.MBAI_NextThink = 0
    ply.MBAI_StuckTicks = 0
    ply.MBAI_GridHistory = {}
    ply.MBAI_Blocked = {}
    ply.MBAI_LastProgressPos = nil
    ply.MBAI_ProgressCheck = nil
    ply.MBAI_LastAction = CurTime()
    ply.MBAI_PickupTarget = nil
    ply.MBAI_PickupTargetX, ply.MBAI_PickupTargetY = nil, nil
    ply.MBAI_ResetCount = (ply.MBAI_ResetCount or 0) + 1
    if forceAction then
        ply.MBAI_ForcedAction = forceAction
        ply.MBAI_ForcedActionUntil = CurTime() + 6.0
    end
    MBAI.debugPrint(ply:Nick(), "busca reiniciada" .. (reason and ": " .. reason or "") .. (forceAction and "; forcar=" .. forceAction or ""))
end

