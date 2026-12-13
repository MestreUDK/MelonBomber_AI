MBAI = MBAI or {}

function MBAI.bombUtility(ply, zone, x, y, objective, context)
    context = context or MBAI.roundContext(ply, zone)
    objective = objective or "balanced"
    local power = math.max(1, ply:GetBombPower())
    local score, boxes, enemies = 0, 0, 0
    local hitPlayers = {}
    local boxValue = objective == "expand" and 4 or (context.phase == "EXPANDIR" and 3.5 or 3)
    local enemyValue = objective == "attack" and 7 or (context.phase == "EXPANDIR" and 2.5 or (context.phase == "FORTALECER" and 4.5 or 7))
    if MBAI.CV_DIFFICULTY:GetInt() == 3 and objective == "attack" then enemyValue = 10 end

    MBAI.explosionRay(zone, x, y, power, function(nx, ny, ent)
        if MBAI.isBreakable(ent) then
            boxes = boxes + 1
            score = score + boxValue
        end
        for _, other in ipairs(player.GetAll()) do
            if IsValid(other) and other ~= ply and other:Alive() and not hitPlayers[other] then
                local oz, ox, oy = GAMEMODE:GetGridPosFromEnt(other)
                if MBAI.sameZone(zone, oz) and ox == nx and oy == ny then
                    hitPlayers[other] = true
                    enemies = enemies + 1
                    score = score + enemyValue
                    if MBAI.countAdjacentOpen(zone, ox, oy) <= 1 then score = score + (objective == "attack" and 3 or 1) end
                end
            end
        end
    end)

    for _, bomb in ipairs(ents.FindByClass("mb_melon")) do
        if IsValid(bomb) then
            local bz, bx, by = GAMEMODE:GetGridPosFromEnt(bomb)
            if MBAI.sameZone(zone, bz) then
                local dist = MBAI.manhattan(x, y, bx, by)
                if dist == 0 then return -999, boxes, enemies end
                if dist <= 2 then score = score - 5 end
            end
        end
    end

    local exits = MBAI.countAdjacentOpen(zone, x, y)
    if exits <= 1 then score = score - 12 elseif exits == 2 then score = score - 2 end
    if objective == "expand" and boxes == 0 then score = score - 30 end
    if objective == "attack" and enemies == 0 then score = score - 30 end
    if boxes == 0 and enemies == 0 then score = score - 20 end
    return score, boxes, enemies
end

function MBAI.countOwnedBombs(ply)
    local n = 0
    for _, ent in ipairs(ents.FindByClass("mb_melon")) do
        if IsValid(ent) and ent.GetBombOwner and ent:GetBombOwner() == ply then n = n + 1 end
    end
    return n
end

function MBAI.simulatedDangerAfterBomb(ply, zone, x, y)
    local danger = MBAI.bombDangerSquares(zone)
    local fakeTime = CurTime() + 2.8
    danger[MBAI.key(x, y)] = fakeTime
    MBAI.explosionRay(zone, x, y, math.max(1, ply:GetBombPower()), function(nx, ny, ent)
        danger[MBAI.key(nx, ny)] = fakeTime
    end)
    return danger
end

function MBAI.findEscapeAfterBomb(ply, zone, x, y)
    local danger = MBAI.simulatedDangerAfterBomb(ply, zone, x, y)
    local path = MBAI.bfs(zone, x, y, function(px, py)
        return not danger[MBAI.key(px, py)] and MBAI.manhattan(px, py, x, y) >= 2 and MBAI.countAdjacentOpen(zone, px, py) >= 2
    end, danger, {margin = 0.2, maxNodes = 220, allowDanger = true})
    return path
end

local PICKUP_PRIORITY = {
    [3] = 100, -- Bomb Up
    [2] = 95,  -- Power Up
    [1] = 80,  -- Speed Up
    [4] = 76,  -- Piercing
    [8] = 72,  -- Bomb Kick
    [7] = 68,  -- Remote control
    [6] = 64,  -- Line Bomb
    [5] = 60   -- Power Bomb
}

function MBAI.pickupType(ent)
    if IsValid(ent) and ent.GetPickupType then
        return tonumber(ent:GetPickupType()) or 0
    end
    return 0
end

function MBAI.pickupName(ent)
    local typ = MBAI.pickupType(ent)
    local info = GAMEMODE and GAMEMODE.Pickups and GAMEMODE.Pickups[typ]
    return info and (info.name or info.Name) or ("tipo " .. tostring(typ))
end

-- Escolhe ativamente um poder. A distancia reduz a pontuacao, mas Bomb Up e
-- Power Up recebem prioridade maior. So aceita itens com uma rota segura real.
function MBAI.choosePickupTarget(ply, zone, x, y, danger)
    local bestPath, bestEnt, bestX, bestY, bestScore
    for _, ent in ipairs(ents.FindByClass("mb_pickup")) do
        if IsValid(ent) then
            local ez, ex, ey = GAMEMODE:GetGridPosFromEnt(ent)
            if MBAI.sameZone(zone, ez) and MBAI.squareSafe(danger, ex, ey, 1.0) then
                local path = MBAI.bfs(zone, x, y, function(px, py)
                    return px == ex and py == ey
                end, danger, {margin = 0.9, maxNodes = 650, blocked = ply.MBAI_Blocked})
                if path then
                    local dist = #path
                    local typ = MBAI.pickupType(ent)
                    local score = (PICKUP_PRIORITY[typ] or 55) - dist * 3
                    -- Valor contextual: evita atravessar o mapa por melhorias que ja estao altas.
                    if typ == 3 then
                        score = score + (ply:GetMaxBombs() <= 1 and 35 or (ply:GetMaxBombs() == 2 and 15 or -25))
                    elseif typ == 2 then
                        score = score + (ply:GetBombPower() <= 1 and 35 or (ply:GetBombPower() == 2 and 15 or -25))
                    elseif typ == 1 then
                        local speed = ply:GetRunSpeed()
                        score = score + (speed < 280 and 20 or (speed > 360 and -30 or 0))
                    elseif typ >= 4 and typ <= 8 and ply.HasUpgrade and ply:HasUpgrade(typ) then
                        score = score - 45
                    end
                    -- Itens muito proximos devem interromper qualquer plano ofensivo.
                    if dist <= 2 then score = score + 25 elseif dist <= 5 then score = score + 10 end
                    if not bestScore or score > bestScore then
                        bestPath, bestEnt, bestX, bestY, bestScore = path, ent, ex, ey, score
                    end
                end
            end
        end
    end
    return bestPath, bestEnt, bestX, bestY, bestScore
end

function MBAI.pickupTargetStillValid(ply, zone, danger)
    local ent = ply.MBAI_PickupTarget
    if not IsValid(ent) or ent:GetClass() ~= "mb_pickup" then return false end
    local ez, ex, ey = GAMEMODE:GetGridPosFromEnt(ent)
    if not MBAI.sameZone(zone, ez) or not MBAI.squareSafe(danger, ex, ey, 0.8) then return false end
    return true
end

function MBAI.bestBombPositionPath(ply, zone, x, y, danger, objective, maxDepth, context)
    local difficulty = MBAI.CV_DIFFICULTY:GetInt()
    context = context or MBAI.roundContext(ply, zone)
    objective = objective or "balanced"
    maxDepth = maxDepth or 8
    local threshold
    if objective == "expand" then threshold = ({[1] = 8, [2] = 4, [3] = 3})[difficulty]
    elseif objective == "attack" then threshold = ({[1] = 8, [2] = 6, [3] = 4})[difficulty]
    else threshold = ({[1] = 7, [2] = 5, [3] = 4})[difficulty] end
    local bestPath, bestScore, bestBoxes, bestEnemies

    local queue = {{x = x, y = y, path = {}}}
    local head, visited = 1, {[MBAI.key(x, y)] = true}
    while head <= #queue and head <= 360 do
        local cur = queue[head]
        head = head + 1
        if MBAI.squareSafe(danger, cur.x, cur.y, 0.9) then
            local utility, boxes, enemies = MBAI.bombUtility(ply, zone, cur.x, cur.y, objective, context)
            if utility >= threshold and (not bestScore or utility > bestScore) then
                local escape = MBAI.findEscapeAfterBomb(ply, zone, cur.x, cur.y)
                if escape then
                    bestScore, bestPath, bestBoxes, bestEnemies = utility, cur.path, boxes, enemies
                end
            end
        end
        if #cur.path < maxDepth then
            for _, d in ipairs(MBAI.DIRS) do
                local nx, ny = cur.x + d.x, cur.y + d.y
                local k = MBAI.key(nx, ny)
                if not visited[k] and not MBAI.isTemporarilyBlocked(ply, nx, ny) and MBAI.isWalkable(zone, nx, ny, x, y) and MBAI.squareSafe(danger, nx, ny, 0.75) then
                    visited[k] = true
                    local np = table.Copy(cur.path)
                    table.insert(np, {x = nx, y = ny})
                    table.insert(queue, {x = nx, y = ny, path = np})
                end
            end
        end
    end
    return bestPath, bestScore, bestBoxes, bestEnemies
end

-- Trata caixotes como alvos ofensivos estaticos. Em vez de procurar uma
-- posicao abstrata com boa pontuacao, escolhe uma casa de onde uma bomba
-- realmente atingira pelo menos um caixote.
function MBAI.crateHitFrom(zone, x, y, power, preferred)
    local hit
    MBAI.explosionRay(zone, x, y, math.max(1, power), function(nx, ny, ent)
        if hit then return end
        if MBAI.isBreakable(ent) and (not preferred or ent == preferred) then
            hit = ent
        end
    end)
    return hit
end

function MBAI.directCrateAttackPath(ply, zone, x, y, danger, preferred)
    local power = math.max(1, ply:GetBombPower())
    local currentHit = MBAI.crateHitFrom(zone, x, y, power, preferred)
    if currentHit and MBAI.squareSafe(danger, x, y, 0.9) and MBAI.findEscapeAfterBomb(ply, zone, x, y) then
        return {}, currentHit, x, y
    end

    local matchedTarget, goalX, goalY
    local path = MBAI.bfs(zone, x, y, function(px, py)
        if not MBAI.squareSafe(danger, px, py, 0.9) then return false end
        local target = MBAI.crateHitFrom(zone, px, py, power, preferred)
        if not target then return false end
        if not MBAI.findEscapeAfterBomb(ply, zone, px, py) then return false end
        matchedTarget, goalX, goalY = target, px, py
        return true
    end, danger, {margin = 0.75, maxNodes = 600, blocked = ply.MBAI_Blocked})

    return path, matchedTarget, goalX, goalY
end

function MBAI.chooseStaticCrateTarget(ply, zone, x, y, danger, forceNew)
    if not forceNew and IsValid(ply.MBAI_StaticTarget) and MBAI.isBreakable(ply.MBAI_StaticTarget) then
        local path, target, gx, gy = MBAI.directCrateAttackPath(ply, zone, x, y, danger, ply.MBAI_StaticTarget)
        if path then return path, target, gx, gy end
    end

    ply.MBAI_StaticTarget = nil
    local path, target, gx, gy = MBAI.directCrateAttackPath(ply, zone, x, y, danger, nil)
    if path and IsValid(target) then
        ply.MBAI_StaticTarget = target
        return path, target, gx, gy
    end
end

function MBAI.selectGoal(ply, zone, x, y, danger)
    if not MBAI.squareSafe(danger, x, y, 1.15) then
        local path = MBAI.bfs(zone, x, y, function(px, py)
            return MBAI.squareSafe(danger, px, py, 1.65) and MBAI.countAdjacentOpen(zone, px, py) >= 2
        end, danger, {margin = 0.15, maxNodes = 350, allowDanger = true})
        return path, "escape"
    end

    if ply.MBAI_PostBombUntil and ply.MBAI_PostBombUntil > CurTime() then
        local path = MBAI.bfs(zone, x, y, function(px, py)
            return MBAI.squareSafe(danger, px, py, 1.2) and MBAI.countAdjacentOpen(zone, px, py) >= 2
        end, danger, {margin = 0.5, maxNodes = 220, blocked = ply.MBAI_Blocked})
        if path then return path, "recover" end
    end

    local context = MBAI.roundContext(ply, zone)
    if ply.MBAI_Phase and ply.MBAI_Phase ~= context.phase then
        MBAI.debugPrint(ply:Nick(), "fase alterada: " .. tostring(ply.MBAI_Phase) .. " -> " .. tostring(context.phase))
    end
    ply.MBAI_Phase = context.phase

    -- DIFICULDADE 3: se houver um adversario a ate quatro casas e o bot
    -- puder plantar, a ofensiva tem prioridade sobre caixas e poderes.
    local difficulty = MBAI.CV_DIFFICULTY:GetInt()
    local closeEnemyDist = MBAI.nearestEnemyDistance(zone, x, y, ply)
    local canPlantNow = MBAI.countOwnedBombs(ply) < math.max(1, ply:GetMaxBombs()) and (ply.MBAI_NextBomb or 0) <= CurTime()
    if difficulty == 3 and closeEnemyDist and closeEnemyDist <= 4 and canPlantNow then
        local attackPath, score, boxes, enemies = MBAI.bestBombPositionPath(ply, zone, x, y, danger, "attack", 7, context)
        if attackPath then
            ply.MBAI_TargetScore, ply.MBAI_TargetBoxes, ply.MBAI_TargetEnemies = score, boxes, enemies
            MBAI.debugPrint(ply:Nick(), "dificuldade 3: ofensiva prioritaria; inimigo a " .. tostring(closeEnemyDist) .. " casa(s)")
            return attackPath, "prepare_attack_bomb"
        end

        local pressurePath = MBAI.bfs(zone, x, y, function(px, py)
            local dist = MBAI.nearestEnemyDistance(zone, px, py, ply)
            return dist and dist <= 2 and MBAI.countAdjacentOpen(zone, px, py) >= 2
        end, danger, {margin = 0.85, maxNodes = 260, blocked = ply.MBAI_Blocked})
        if pressurePath then
            MBAI.debugPrint(ply:Nick(), "dificuldade 3: aproximando para cercar adversario")
            return pressurePath, "aggressive_approach"
        end
    end

    -- PODER = ALVO DE COLETA PRIORITARIO. Depois que a fuga termina, um item
    -- visivel e alcancavel interrompe a busca por caixotes ou jogadores.
    local ppath, pickup, pgx, pgy, pscore = MBAI.choosePickupTarget(ply, zone, x, y, danger)
    if ppath and IsValid(pickup) then
        ply.MBAI_PickupTarget = pickup
        ply.MBAI_PickupTargetX, ply.MBAI_PickupTargetY = pgx, pgy
        ply.MBAI_StaticTarget = nil
        MBAI.debugPrint(ply:Nick(), "poder detectado=" .. MBAI.pickupName(pickup) .. "; posicao=" .. tostring(pgx) .. "," .. tostring(pgy) .. "; score=" .. tostring(pscore))
        return ppath, "collect_power"
    end

    -- CAIXOTE = ALVO ESTATICO. Durante EXPANDIR/FORTALECER, ou quando a acao
    -- foi forcada, o bot fixa um caixote e procura diretamente uma casa de ataque.
    -- Ele nao volta para explore enquanto existir uma rota valida para esse alvo.
    local forcedNow = ply.MBAI_ForcedActionUntil and ply.MBAI_ForcedActionUntil > CurTime() and ply.MBAI_ForcedAction or nil
    if context.boxes > 0 and (forcedNow == "expand" or context.phase ~= "COMBATER") then
        local cpath, crate, gx, gy = MBAI.chooseStaticCrateTarget(ply, zone, x, y, danger, ply.MBAI_ForceNewCrate == true)
        ply.MBAI_ForceNewCrate = false
        if cpath then
            ply.MBAI_StaticTarget = crate
            ply.MBAI_TargetGridX, ply.MBAI_TargetGridY = gx, gy
            ply.MBAI_TargetBoxes, ply.MBAI_TargetEnemies = 1, 0
            MBAI.debugPrint(ply:Nick(), "alvo estatico=caixote; posicao de ataque=" .. tostring(gx) .. "," .. tostring(gy))
            return cpath, "prepare_crate_bomb"
        end
    end

    -- Estado de acao forcada: depois de muito tempo sem bomba, para de perseguir
    -- e tenta obrigatoriamente abrir caixas. Se nao houver caixas, tenta atacar.
    local forced = ply.MBAI_ForcedActionUntil and ply.MBAI_ForcedActionUntil > CurTime() and ply.MBAI_ForcedAction or nil
    if forced == "expand" and context.boxes > 0 then
        local expandPath, score, boxes, enemies = MBAI.bestBombPositionPath(ply, zone, x, y, danger, "expand", 14, context)
        if expandPath then
            ply.MBAI_TargetScore, ply.MBAI_TargetBoxes, ply.MBAI_TargetEnemies = score, boxes, enemies
            return expandPath, "prepare_expand_bomb"
        end
    elseif forced == "attack" or (forced == "expand" and context.boxes <= 0) then
        local attackPath, score, boxes, enemies = MBAI.bestBombPositionPath(ply, zone, x, y, danger, "attack", 12, context)
        if attackPath then
            ply.MBAI_TargetScore, ply.MBAI_TargetBoxes, ply.MBAI_TargetEnemies = score, boxes, enemies
            return attackPath, "prepare_attack_bomb"
        end
    end

    local enemyDist = MBAI.nearestEnemyDistance(zone, x, y, ply)
    local canAttack = context.phase == "COMBATER" or (context.phase == "FORTALECER" and enemyDist and enemyDist <= 3) or (context.phase == "EXPANDIR" and enemyDist and enemyDist <= 2)

    -- Desenvolvimento primeiro: abre caixas e cria caminhos, sem atravessar a arena so para perseguir.
    if context.phase ~= "COMBATER" then
        local expandPath, score, boxes, enemies = MBAI.bestBombPositionPath(ply, zone, x, y, danger, "expand", context.phase == "EXPANDIR" and 7 or 9, context)
        if expandPath then
            ply.MBAI_TargetScore, ply.MBAI_TargetBoxes, ply.MBAI_TargetEnemies = score, boxes, enemies
            return expandPath, "prepare_expand_bomb"
        end
    end

    if canAttack then
        local attackPath, score, boxes, enemies = MBAI.bestBombPositionPath(ply, zone, x, y, danger, "attack", context.phase == "COMBATER" and 10 or 5, context)
        if attackPath then
            ply.MBAI_TargetScore, ply.MBAI_TargetBoxes, ply.MBAI_TargetEnemies = score, boxes, enemies
            return attackPath, "prepare_attack_bomb"
        end
    end

    -- Se ainda houver caixas, procura outra frente de expansao antes de perseguir o humano.
    if context.boxes > 0 then
        local expandPath, score, boxes, enemies = MBAI.bestBombPositionPath(ply, zone, x, y, danger, "expand", 11, context)
        if expandPath then
            ply.MBAI_TargetScore, ply.MBAI_TargetBoxes, ply.MBAI_TargetEnemies = score, boxes, enemies
            return expandPath, "prepare_expand_bomb"
        end
    end

    if canAttack then
        local enemyPath = MBAI.bfs(zone, x, y, function(px, py)
            local dist = MBAI.nearestEnemyDistance(zone, px, py, ply)
            return dist and dist <= 3 and MBAI.countAdjacentOpen(zone, px, py) >= 2
        end, danger, {margin = 0.8, maxNodes = 380})
        if enemyPath then return enemyPath, "approach" end
    end

    local candidates = {}
    for _, d in ipairs(MBAI.DIRS) do
        local nx, ny = x + d.x, y + d.y
        if not MBAI.isTemporarilyBlocked(ply, nx, ny) and MBAI.isWalkable(zone, nx, ny, x, y) and MBAI.squareSafe(danger, nx, ny, 0.8) then
            local weight = MBAI.countAdjacentOpen(zone, nx, ny)
            local nk = MBAI.key(nx, ny)
            for i, old in ipairs(ply.MBAI_GridHistory or {}) do
                if old == nk then weight = weight - (i >= #(ply.MBAI_GridHistory or {}) - 1 and 3 or 1) end
            end
            table.insert(candidates, {path = {{x = nx, y = ny}}, weight = weight})
        end
    end
    if #candidates > 0 then
        table.sort(candidates, function(a, b) return a.weight > b.weight end)
        local top = math.min(#candidates, 2)
        return candidates[math.random(1, top)].path, "explore"
    end
end

function MBAI.shouldPlaceBomb(ply, zone, x, y)
    if MBAI.countOwnedBombs(ply) >= ply:GetMaxBombs() then return false end
    if IsValid(MBAI.entityAt(zone, x, y)) then return false end
    if ply.MBAI_NextBomb and ply.MBAI_NextBomb > CurTime() then return false end
    if ply.MBAI_PathReason ~= "prepare_expand_bomb" and ply.MBAI_PathReason ~= "prepare_attack_bomb" and ply.MBAI_PathReason ~= "prepare_crate_bomb" then return false end
    if ply.MBAI_Path and #ply.MBAI_Path > 0 then return false end

    local difficulty = MBAI.CV_DIFFICULTY:GetInt()
    local objective = ply.MBAI_PathReason == "prepare_attack_bomb" and "attack" or "expand"
    local directCrate = ply.MBAI_PathReason == "prepare_crate_bomb"
    local context = MBAI.roundContext(ply, zone)
    local threshold
    if objective == "attack" then threshold = ({[1] = 8, [2] = 6, [3] = 4})[difficulty]
    else threshold = ({[1] = 8, [2] = 4, [3] = 3})[difficulty] end
    local score, boxes, enemies = MBAI.bombUtility(ply, zone, x, y, objective, context)
    if directCrate then
        local target = MBAI.crateHitFrom(zone, x, y, math.max(1, ply:GetBombPower()), IsValid(ply.MBAI_StaticTarget) and ply.MBAI_StaticTarget or nil)
        if not target then return false end
        boxes = math.max(1, boxes)
        score = math.max(score, threshold)
    elseif score < threshold then
        return false
    end

    local escapePath = MBAI.findEscapeAfterBomb(ply, zone, x, y)
    if not escapePath then
        MBAI.debugPrint(ply:Nick(), "cancelou bomba sem rota de fuga")
        return false
    end

    local cooldownMin = ({[1] = 4.5, [2] = 2.8, [3] = 1.7})[difficulty]
    local cooldownMax = ({[1] = 6.5, [2] = 4.2, [3] = 2.8})[difficulty]
    ply.MBAI_NextBomb = CurTime() + math.Rand(cooldownMin, cooldownMax)
    ply.MBAI_PostBombUntil = CurTime() + 3.2
    ply.MBAI_EscapeGraceUntil = CurTime() + 1.25
    ply.MBAI_BombOriginX, ply.MBAI_BombOriginY = x, y
    ply.MBAI_Path = escapePath
    ply.MBAI_PathReason = "post_bomb_escape"
    MBAI.debugPrint(ply:Nick(), "objetivo=" .. string.upper(objective) .. " fase=" .. context.phase .. " bomba aprovada score=" .. score .. " caixas=" .. boxes .. " inimigos=" .. enemies)
    return true
end

