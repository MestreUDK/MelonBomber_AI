MBAI = MBAI or {}

function MBAI.driveTo(ply, cmd, zone, x, y, node)
    if not node then return false end
    local target = MBAI.gridCenter(zone, node.x, node.y)
    local delta = target - ply:GetPos()
    delta.z = 0

    if delta:Length2D() < zone.grid.sqsize * 0.28 then
        table.remove(ply.MBAI_Path, 1)
        ply.MBAI_LastAction = CurTime()
        ply.MBAI_StuckTicks = 0
        return true
    end

    if delta:Length2D() > zone.grid.sqsize * 1.8 then
        ply.MBAI_Path = nil
        return false
    end

    cmd:SetViewAngles(delta:Angle())
    cmd:SetForwardMove(220)
    return true
end



local SPECIAL_NAMES = {
    [1] = "Speed Up", [2] = "Power Up", [3] = "Bomb Up", [4] = "Piercing",
    [5] = "Power Bomb", [6] = "Line Bomb", [7] = "Remote Control", [8] = "Bomb Kick"
}


function MBAI.emergencyEscapePath(ply, zone, x, y, danger)
    ply.MBAI_EscapeRejected = ply.MBAI_EscapeRejected or {}
    local now = CurTime()
    for k, untilTime in pairs(ply.MBAI_EscapeRejected) do
        if untilTime <= now then ply.MBAI_EscapeRejected[k] = nil end
    end

    local blocked = {}
    for k, v in pairs(ply.MBAI_Blocked or {}) do blocked[k] = v end
    for k, v in pairs(ply.MBAI_EscapeRejected) do blocked[k] = v end

    -- Durante a fuga, voltar imediatamente para a casa anterior é a principal
    -- causa do "samba" A-B-A-B. Ela fica proibida por um curto período.
    if ply.MBAI_EscapePreviousX and ply.MBAI_EscapePreviousY then
        blocked[MBAI.key(ply.MBAI_EscapePreviousX, ply.MBAI_EscapePreviousY)] = now + 0.9
    end

    local originX = ply.MBAI_BombOriginX or x
    local originY = ply.MBAI_BombOriginY or y
    local path, gx, gy = MBAI.bfs(zone, x, y, function(px, py)
        -- O destino precisa estar totalmente fora de qualquer linha de explosão,
        -- não apenas "seguro por enquanto".
        if MBAI.squareWillExplode(danger, px, py) then return false end
        if MBAI.countAdjacentOpen(zone, px, py) < 2 then return false end
        if MBAI.manhattan(px, py, originX, originY) < 2 then return false end
        gx, gy = px, py
        return true
    end, danger, {margin = 0.05, maxNodes = 650, allowDanger = true, blocked = blocked})

    if path then
        ply.MBAI_SafeDestinationX, ply.MBAI_SafeDestinationY = gx, gy
        ply.MBAI_EscapeLockedUntil = math.max(ply.MBAI_EscapeLockedUntil or 0, now + 1.25)
        ply.MBAI_EscapeStartedAt = ply.MBAI_EscapeStartedAt > 0 and ply.MBAI_EscapeStartedAt or now
    end
    return path
end

function MBAI.emergencyEscapeStep(ply, zone, x, y, danger)
    local best, bestScore
    local originX = ply.MBAI_BombOriginX or x
    local originY = ply.MBAI_BombOriginY or y
    for _, d in ipairs(MBAI.DIRS) do
        local nx, ny = x + d.x, y + d.y
        if MBAI.isWalkable(zone, nx, ny, x, y) and not MBAI.isTemporarilyBlocked(ply, nx, ny) then
            local score = 0
            if not MBAI.squareWillExplode(danger, nx, ny) then
                score = score + 1000
            else
                score = score + math.max(-100, MBAI.dangerTimeLeft(danger, nx, ny) * 100)
            end
            score = score + MBAI.manhattan(nx, ny, originX, originY) * 20
            score = score + MBAI.countAdjacentOpen(zone, nx, ny) * 8
            if ply.MBAI_EscapePreviousX == nx and ply.MBAI_EscapePreviousY == ny then
                score = score - 500
            end
            if not bestScore or score > bestScore then
                best, bestScore = {x = nx, y = ny}, score
            end
        end
    end
    if best then
        ply.MBAI_SafeDestinationX, ply.MBAI_SafeDestinationY = best.x, best.y
        return {best}
    end
end

function MBAI.enhancedBotMove(gm, ply, cmd)
    if not MBAI.CV_ENABLED:GetBool() or not ply:Alive() then return end
    cmd:SetForwardMove(0)
    cmd:SetSideMove(0)

    -- A IA so planeja e se move durante o estado PLAYING do Melonbomber.
    if not MBAI.roundIsActive(gm, ply) then
        if ply.MBAI_WasRoundActive then
            MBAI.resetBotState(ply, "rodada encerrada")
        end
        ply.MBAI_WasRoundActive = false
        return
    end
    if not ply.MBAI_WasRoundActive then
        MBAI.resetBotState(ply, "inicio da rodada")
        ply.MBAI_WasRoundActive = true
    end

    local zone, x, y = gm:GetGridPosFromEnt(ply)
    if not IsValid(zone) or not zone.grid then return end

    local now = CurTime()
    local difficulty = MBAI.CV_DIFFICULTY:GetInt()
    local thinkDelay = ({[1] = 0.72, [2] = 0.32, [3] = 0.15})[difficulty]
    local danger = MBAI.bombDangerSquares(zone)

    if MBAI.useSpecialPowers and MBAI.useSpecialPowers(gm, ply, zone, x, y, danger) then
        return
    end

    MBAI.rememberGridPosition(ply, x, y)
    MBAI.cleanupBlocked(ply)
    ply.MBAI_LastAction = ply.MBAI_LastAction or now

    -- Detecta o padrão A-B-A-B também durante a fuga. As duas casas ficam
    -- temporariamente rejeitadas e o destino atual é abandonado, evitando
    -- que a busca seguinte recrie exatamente o mesmo vai-e-volta.
    local pairA, pairB = MBAI.oscillationPair(ply)
    if pairA and pairB and now >= (ply.MBAI_LastOscillationAt or 0) + 0.8 then
        ply.MBAI_LastOscillationAt = now
        ply.MBAI_LastOscillationPair = pairA .. "|" .. pairB
        local ax, ay = MBAI.parseKey(pairA)
        local bx, by = MBAI.parseKey(pairB)
        local untilTime = now + 3.0
        ply.MBAI_Blocked = ply.MBAI_Blocked or {}
        ply.MBAI_EscapeRejected = ply.MBAI_EscapeRejected or {}
        if ax and ay then
            ply.MBAI_Blocked[pairA] = untilTime
            ply.MBAI_EscapeRejected[pairA] = untilTime
        end
        if bx and by then
            ply.MBAI_Blocked[pairB] = untilTime
            ply.MBAI_EscapeRejected[pairB] = untilTime
        end

        if MBAI.isEscapeReason(ply.MBAI_PathReason) then
            local alternative = MBAI.emergencyEscapePath(ply, zone, x, y, danger)
                or MBAI.emergencyEscapeStep(ply, zone, x, y, danger)
            ply.MBAI_Path = alternative
            ply.MBAI_PathReason = "escape_locked"
            ply.MBAI_GoalUntil = now + 3.5
            ply.MBAI_EscapeReplanAt = now + 0.25
        else
            ply.MBAI_Path = nil
            ply.MBAI_PathReason = nil
            ply.MBAI_GoalUntil = 0
            ply.MBAI_NextThink = 0
        end
        ply.MBAI_GridHistory = {}
        MBAI.debugPrint(ply:Nick(), "oscilacao detectada entre " .. pairA .. " e " .. pairB .. "; escolhendo terceira rota")
    end

    -- Detecta falta de progresso, mas nao pune a fuga logo apos plantar.
    local escaping = MBAI.isEscapeReason(ply.MBAI_PathReason)
    local escapeGrace = (ply.MBAI_EscapeGraceUntil or 0) > now
    if not ply.MBAI_ProgressCheck or now >= ply.MBAI_ProgressCheck then
        local pos = ply:GetPos()
        if not escapeGrace and ply.MBAI_Path and #ply.MBAI_Path > 0 and ply.MBAI_LastProgressPos then
            local moved = pos:Distance(ply.MBAI_LastProgressPos)
            if moved < math.max(8, zone.grid.sqsize * 0.12) then
                ply.MBAI_StuckTicks = (ply.MBAI_StuckTicks or 0) + 1
            else
                ply.MBAI_StuckTicks = 0
                ply.MBAI_LastAction = now
            end
        else
            ply.MBAI_StuckTicks = 0
        end
        ply.MBAI_LastProgressPos = pos
        ply.MBAI_ProgressCheck = now + 0.65
    end

    if not escaping and MBAI.oscillating(ply) then
        ply.MBAI_StuckTicks = math.max(ply.MBAI_StuckTicks or 0, 3)
    end

    if not escapeGrace and (ply.MBAI_StuckTicks or 0) >= 4 then
        local bad = ply.MBAI_Path and ply.MBAI_Path[1]
        ply.MBAI_Blocked = ply.MBAI_Blocked or {}
        if bad and not escaping then
            ply.MBAI_Blocked[MBAI.key(bad.x, bad.y)] = now + 2.5
            MBAI.debugPrint(ply:Nick(), "travado; bloqueando temporariamente casa " .. bad.x .. "," .. bad.y .. " e recalculando")
        elseif bad then
            ply.MBAI_EscapeRejected = ply.MBAI_EscapeRejected or {}
            ply.MBAI_EscapeRejected[MBAI.key(bad.x, bad.y)] = now + 3.5
            ply.MBAI_EscapeFailures = (ply.MBAI_EscapeFailures or 0) + 1
            MBAI.debugPrint(ply:Nick(), "fuga sem progresso; rejeitando casa " .. bad.x .. "," .. bad.y .. " e tentando destino alternativo")
            local newEscape = MBAI.emergencyEscapePath(ply, zone, x, y, danger)
            if newEscape then
                ply.MBAI_Path = newEscape
                ply.MBAI_PathReason = "escape"
                ply.MBAI_GoalUntil = now + 3.0
                ply.MBAI_NextThink = now + 0.15
            else
                ply.MBAI_Path = nil
                ply.MBAI_PathReason = nil
            end
        else
            MBAI.debugPrint(ply:Nick(), "travado; recalculando objetivo")
            ply.MBAI_Path = nil
            ply.MBAI_PathReason = nil
        end
        if not escaping then
            ply.MBAI_Path = nil
            ply.MBAI_PathReason = nil
            ply.MBAI_GoalUntil = 0
            ply.MBAI_NextThink = 0
        end
        ply.MBAI_StuckTicks = 0
        ply.MBAI_GridHistory = {}
    end

    -- Modo de fuga rígido: se a casa atual está na linha de qualquer bomba,
    -- nenhum objetivo ofensivo pode disputar o controle da movimentação.
    local currentThreat = MBAI.squareWillExplode(danger, x, y)
    if currentThreat and not MBAI.isEscapeReason(ply.MBAI_PathReason) then
        ply.MBAI_Path = MBAI.emergencyEscapePath(ply, zone, x, y, danger) or MBAI.emergencyEscapeStep(ply, zone, x, y, danger)
        ply.MBAI_PathReason = "escape_locked"
        ply.MBAI_GoalUntil = now + 4.0
        ply.MBAI_NextThink = now + 0.15
        ply.MBAI_EscapeLockedUntil = now + 1.35
        ply.MBAI_EscapeStartedAt = now
        MBAI.debugPrint(ply:Nick(), "perigo detectado; fuga travada para destino=" .. tostring(ply.MBAI_SafeDestinationX) .. "," .. tostring(ply.MBAI_SafeDestinationY))
    end

    -- Mesmo quando a rota chega ao fim, a fuga só termina depois que o bot está
    -- fora de todas as linhas de explosão e passou o curto período de trava.
    if MBAI.isEscapeReason(ply.MBAI_PathReason) and (not ply.MBAI_Path or #ply.MBAI_Path == 0) then
        if currentThreat or now < (ply.MBAI_EscapeLockedUntil or 0) then
            if now >= (ply.MBAI_EscapeReplanAt or 0) then
                ply.MBAI_Path = MBAI.emergencyEscapePath(ply, zone, x, y, danger) or MBAI.emergencyEscapeStep(ply, zone, x, y, danger)
                ply.MBAI_PathReason = "escape_locked"
                ply.MBAI_GoalUntil = now + 3.0
                ply.MBAI_EscapeReplanAt = now + 0.18
            end
        else
            MBAI.debugPrint(ply:Nick(), "area segura confirmada; encerrando fuga")
            ply.MBAI_PathReason = nil
            ply.MBAI_GoalUntil = 0
            ply.MBAI_EscapeStartedAt = 0
            ply.MBAI_EscapeInvalidCount = 0
        end
    end

    -- Atualiza a variável após qualquer transição acima.
    escaping = MBAI.isEscapeReason(ply.MBAI_PathReason)

    -- Relogio de acao: o bot nao pode passar a rodada apenas indo e voltando.
    -- Aos 5 s sem bomba, acende alerta e força busca por caixas. Aos 10 s,
    -- limpa toda a busca e exige abrir caixas; sem caixas, exige atacar.
    ply.MBAI_LastBombAt = ply.MBAI_LastBombAt or now
    local noBombFor = now - ply.MBAI_LastBombAt
    if not escaping and noBombFor >= 5.0 and not ply.MBAI_NoBombAlerted then
        ply.MBAI_NoBombAlerted = true
        local ctx = MBAI.roundContext(ply, zone)
        local forced = ctx.boxes > 0 and "expand" or "attack"
        ply.MBAI_ForcedAction = forced
        ply.MBAI_ForcedActionUntil = now + 6.0
        MBAI.debugPrint(ply:Nick(), "ALERTA: 5s sem colocar bomba; prioridade forcada=" .. forced)
        ply.MBAI_Path = nil
        ply.MBAI_PathReason = nil
        ply.MBAI_GoalUntil = 0
        ply.MBAI_NextThink = 0
    end
    if not escaping and noBombFor >= 10.0 and (not ply.MBAI_LastForcedResetAt or now - ply.MBAI_LastForcedResetAt >= 5.0) then
        local ctx = MBAI.roundContext(ply, zone)
        local forced = ctx.boxes > 0 and "expand" or "attack"
        ply.MBAI_ForceNewCrate = true
        ply.MBAI_StaticTarget = nil
        MBAI.resetBotSearch(ply, "10s sem acao ofensiva", forced)
        ply.MBAI_LastForcedResetAt = now
        ply.MBAI_NoBombAlerted = true
    end

    -- Watchdog geral: muito tempo sem avançar, coletar ou plantar algo útil.
    if not escaping and now - ply.MBAI_LastAction > 6.0 then
        MBAI.debugPrint(ply:Nick(), "watchdog acionado; descartando objetivo inativo")
        ply.MBAI_Path = nil
        ply.MBAI_PathReason = nil
        ply.MBAI_GoalUntil = 0
        ply.MBAI_NextThink = 0
        ply.MBAI_LastAction = now
    end

    -- Varredura reativa de poderes: nao espera o objetivo de caixote expirar.
    -- A cada meio segundo, um item alcancavel interrompe planos ofensivos, mas
    -- nunca interrompe uma fuga ativa.
    if not escaping and now >= (ply.MBAI_PostBombUntil or 0) and ply.MBAI_PathReason ~= "collect_power" and now >= (ply.MBAI_LastPickupScan or 0) then
        ply.MBAI_LastPickupScan = now + 0.5
        local ppath, pickup, pgx, pgy, pscore = MBAI.choosePickupTarget(ply, zone, x, y, danger)
        if ppath and IsValid(pickup) then
            ply.MBAI_Path = ppath
            ply.MBAI_PathReason = "collect_power"
            ply.MBAI_PickupTarget = pickup
            ply.MBAI_PickupTargetX, ply.MBAI_PickupTargetY = pgx, pgy
            ply.MBAI_GoalUntil = now + math.max(4.0, #ppath * 0.75 + 2.0)
            ply.MBAI_NextThink = now + thinkDelay
            ply.MBAI_StaticTarget = nil
            MBAI.debugPrint(ply:Nick(), "interrompeu objetivo para coletar " .. MBAI.pickupName(pickup) .. " em " .. pgx .. "," .. pgy .. "; score=" .. tostring(pscore))
        end
    end

    -- Se o poder sumiu, ele foi coletado/destruido por alguem. Libera o alvo
    -- imediatamente para o bot voltar a procurar caixotes.
    if ply.MBAI_PathReason == "collect_power" and not MBAI.pickupTargetStillValid(ply, zone, danger) then
        MBAI.debugPrint(ply:Nick(), "poder coletado ou indisponivel; retomando estrategia")
        ply.MBAI_PickupTarget = nil
        ply.MBAI_Path = nil
        ply.MBAI_PathReason = nil
        ply.MBAI_GoalUntil = 0
        ply.MBAI_NextThink = 0
        ply.MBAI_LastAction = now
    end

    -- Um objetivo com caminho valido persiste ate terminar ou expirar.
    local pathMissing = not ply.MBAI_Path or #ply.MBAI_Path == 0
    local goalExpired = ply.MBAI_GoalUntil and ply.MBAI_GoalUntil <= now
    local needsPlan = pathMissing or goalExpired
    if needsPlan and (not ply.MBAI_NextThink or ply.MBAI_NextThink <= now) then
        ply.MBAI_NextThink = now + thinkDelay + math.Rand(0, thinkDelay * 0.45)
        local oldReason, oldPhase = ply.MBAI_PathReason, ply.MBAI_Phase
        ply.MBAI_Path, ply.MBAI_PathReason = MBAI.selectGoal(ply, zone, x, y, danger)
        local durations = {
            escape = 3.2, escape_locked = 4.0, post_bomb_escape = 3.6, remote_escape = 3.5, recover = 1.8,
            collect_power = 7.0, pickup = 4.5, prepare_crate_bomb = 8.0, prepare_expand_bomb = 5.0, prepare_attack_bomb = 4.0,
            approach = 3.2, explore = 1.8
        }
        ply.MBAI_GoalUntil = now + (durations[ply.MBAI_PathReason] or 2.2)
        if MBAI.CV_DEBUG:GetBool() and (oldReason ~= ply.MBAI_PathReason or oldPhase ~= ply.MBAI_Phase) then
            MBAI.debugPrint(ply:Nick(), "fase=" .. tostring(ply.MBAI_Phase) .. " objetivo=" .. tostring(ply.MBAI_PathReason))
        end
    end

    if MBAI.shouldPlaceBomb(ply, zone, x, y) then
        gm:PlayerPlaceBomb(ply)
        ply.MBAI_LastAction = now
        ply.MBAI_LastBombAt = now
        ply.MBAI_NoBombAlerted = false
        ply.MBAI_LastForcedResetAt = nil
        ply.MBAI_ForcedAction = nil
        ply.MBAI_ForcedActionUntil = 0
        ply.MBAI_StaticTarget = nil
        ply.MBAI_ForceNewCrate = false
        ply.MBAI_EscapeLockedUntil = now + 1.5
        ply.MBAI_EscapeStartedAt = now
        ply.MBAI_EscapePreviousX, ply.MBAI_EscapePreviousY = x, y
        ply.MBAI_EscapeInvalidCount = 0
        ply.MBAI_GoalUntil = now + 3.6
        local specials = {}
        if MBAI.hasUpgrade(ply, 4) then specials[#specials+1] = "Piercing" end
        if MBAI.hasUpgrade(ply, 5) then specials[#specials+1] = "Power Bomb" end
        if MBAI.hasUpgrade(ply, 7) then specials[#specials+1] = "Remote Control" end
        MBAI.debugPrint(ply:Nick(), "colocou bomba e iniciou fuga" .. (#specials > 0 and "; especiais=" .. table.concat(specials, ",") or ""))
    end

    if ply.MBAI_Path and #ply.MBAI_Path > 0 then
        local node = ply.MBAI_Path[1]
        local temporarilyBlocked = MBAI.isTemporarilyBlocked(ply, node.x, node.y)
        local walkable = MBAI.isWalkable(zone, node.x, node.y, x, y)
        if temporarilyBlocked or not walkable then
            -- Durante a fuga, nao descarte a rota por bloqueios temporarios criados pelo proprio detector.
            if MBAI.isEscapeReason(ply.MBAI_PathReason) then
                local badKey = MBAI.key(node.x, node.y)
                ply.MBAI_EscapeRejected = ply.MBAI_EscapeRejected or {}
                ply.MBAI_EscapeRejected[badKey] = now + 3.5
                ply.MBAI_Blocked[badKey] = nil
                local why = temporarilyBlocked and "bloqueio temporario" or "casa nao caminhavel"
                MBAI.debugPrint(ply:Nick(), "rota de fuga invalidada (" .. why .. ") em " .. node.x .. "," .. node.y .. "; escolhendo outro destino")
                ply.MBAI_EscapeInvalidCount = (ply.MBAI_EscapeInvalidCount or 0) + 1
                local newEscape
                if now >= (ply.MBAI_EscapeReplanAt or 0) then
                    newEscape = MBAI.emergencyEscapePath(ply, zone, x, y, danger)
                    if not newEscape then newEscape = MBAI.emergencyEscapeStep(ply, zone, x, y, danger) end
                    ply.MBAI_EscapeReplanAt = now + 0.18
                end
                if newEscape then
                    ply.MBAI_Path = newEscape
                    ply.MBAI_PathReason = "escape_locked"
                    ply.MBAI_GoalUntil = now + 3.5
                    ply.MBAI_NextThink = now + 0.15
                else
                    -- Não volte para objetivos ofensivos enquanto ainda houver perigo.
                    ply.MBAI_Path = MBAI.emergencyEscapeStep(ply, zone, x, y, danger)
                    ply.MBAI_PathReason = "escape_locked"
                    ply.MBAI_NextThink = now + 0.18
                end
                return
            else
                local why = temporarilyBlocked and "bloqueio temporario" or "casa nao caminhavel"
                MBAI.debugPrint(ply:Nick(), "rota invalidada (" .. why .. ") em " .. node.x .. "," .. node.y .. "; reiniciando busca")
                local badKey = MBAI.key(node.x, node.y)
                local forcedNow = ply.MBAI_ForcedAction
                MBAI.resetBotSearch(ply, "rota invalida", forcedNow)
                ply.MBAI_Blocked[badKey] = now + 1.2
                return
            end
        end
        if MBAI.isEscapeReason(ply.MBAI_PathReason) then
            -- Se a rota manda voltar para a casa anterior, tente uma saída local
            -- melhor antes de aceitar a inversão.
            if ply.MBAI_EscapePreviousX == node.x and ply.MBAI_EscapePreviousY == node.y then
                local alternative = MBAI.emergencyEscapeStep(ply, zone, x, y, danger)
                if alternative and (alternative[1].x ~= node.x or alternative[1].y ~= node.y) then
                    if now >= (ply.MBAI_LastReturnDebugAt or 0) + 1.0 then
                        MBAI.debugPrint(ply:Nick(), "retorno para " .. node.x .. "," .. node.y .. " bloqueado durante fuga")
                        ply.MBAI_LastReturnDebugAt = now
                    end
                    ply.MBAI_Path = alternative
                    node = alternative[1]
                end
            end
            ply.MBAI_EscapePreviousX, ply.MBAI_EscapePreviousY = x, y
        end
        MBAI.driveTo(ply, cmd, zone, x, y, node)
    end
end

