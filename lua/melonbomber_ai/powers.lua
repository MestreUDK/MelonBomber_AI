MBAI = MBAI or {}

function MBAI.hasUpgrade(ply, id)
    return IsValid(ply) and ply.HasUpgrade and ply:HasUpgrade(id)
end

function MBAI.ownedBombs(ply)
    local bombs = {}
    for _, ent in ipairs(ents.FindByClass("mb_melon")) do
        if IsValid(ent) and ent.GetBombOwner and ent:GetBombOwner() == ply then
            bombs[#bombs + 1] = ent
        end
    end
    table.sort(bombs, function(a, b)
        local at = a.GetCreateTime and a:GetCreateTime() or a.CreateTime or 0
        local bt = b.GetCreateTime and b:GetCreateTime() or b.CreateTime or 0
        return at < bt
    end)
    return bombs
end

function MBAI.bombAge(bomb)
    if not IsValid(bomb) then return 0 end
    local t = bomb.GetCreateTime and bomb:GetCreateTime() or bomb.CreateTime or CurTime()
    return CurTime() - t
end

function MBAI.bombBlastContains(zone, bomb, tx, ty)
    if not IsValid(bomb) then return false end
    local bz, bx, by = GAMEMODE:GetGridPosFromEnt(bomb)
    if not MBAI.sameZone(zone, bz) then return false end
    if bx == tx and by == ty then return true end
    local length = bomb.GetExplosionLength and math.max(1, bomb:GetExplosionLength()) or 1
    local hit = false
    MBAI.explosionRay(zone, bx, by, length, function(nx, ny)
        if nx == tx and ny == ty then hit = true end
    end)
    return hit
end

function MBAI.remoteBombUtility(ply, zone, bomb)
    local boxes, enemies = 0, 0
    local bz, bx, by = GAMEMODE:GetGridPosFromEnt(bomb)
    if not MBAI.sameZone(zone, bz) then return 0, 0, 0 end
    local length = bomb.GetExplosionLength and math.max(1, bomb:GetExplosionLength()) or 1
    MBAI.explosionRay(zone, bx, by, length, function(nx, ny, ent)
        if MBAI.isBreakable(ent) then boxes = boxes + 1 end
        for _, other in ipairs(player.GetAll()) do
            if other ~= ply and IsValid(other) and other:Alive() and other:GetNWBool("RoundInGame", false) then
                local oz, ox, oy = GAMEMODE:GetGridPosFromEnt(other)
                if MBAI.sameZone(zone, oz) and ox == nx and oy == ny then enemies = enemies + 1 end
            end
        end
    end)
    return boxes * 3 + enemies * 8, boxes, enemies
end

function MBAI.useSpecialPowers(gm, ply, zone, x, y, danger)
    local now = CurTime()
    if now < (ply.MBAI_NextSpecialThink or 0) then return false end
    ply.MBAI_NextSpecialThink = now + 0.20

    local bombs = MBAI.ownedBombs(ply)
    if MBAI.hasUpgrade(ply, 7) and #bombs > 0 then
        local bomb = bombs[1]
        local age = MBAI.bombAge(bomb)
        if age >= 1.05 then
            local unsafe = MBAI.bombBlastContains(zone, bomb, x, y)
            local utility, boxes, enemies = MBAI.remoteBombUtility(ply, zone, bomb)
            local mustDetonate = age >= 5.8
            local attackWindow = enemies > 0 and age >= 1.05
            local crateWindow = enemies == 0 and boxes > 0 and age >= 2.0
            if not unsafe and (attackWindow or crateWindow or mustDetonate) then
                gm:PlayerAltFire(ply)
                ply.MBAI_LastSpecialAt = now
                ply.MBAI_LastAction = now
                local reason = attackWindow and "jogador na explosao" or (crateWindow and "caixas e bot seguro" or "limite de tempo")
                MBAI.debugPrint(ply:Nick(), "detonou Remote Control; motivo=" .. reason .. " idade=" .. string.format("%.1f", age) .. "s caixas=" .. boxes .. " inimigos=" .. enemies .. " score=" .. utility)
                return true
            elseif mustDetonate and unsafe then
                local path = MBAI.bfs(zone, x, y, function(px, py)
                    return not MBAI.bombBlastContains(zone, bomb, px, py) and MBAI.squareSafe(danger, px, py, 0.4)
                end, danger, {margin = 0.15, maxNodes = 260, allowDanger = true})
                if path then
                    ply.MBAI_Path = path
                    ply.MBAI_PathReason = "remote_escape"
                    ply.MBAI_GoalUntil = now + 2.5
                    MBAI.debugPrint(ply:Nick(), "Remote Control aguardando fuga antes da detonacao obrigatoria")
                end
            end
        end
        return false
    end

    -- Line Bomb: uso conservador. Só ativa quando não há bombas próprias,
    -- existe uma linha útil à frente e há rota de fuga segura.
    if MBAI.hasUpgrade(ply, 6) and #bombs == 0 and now - (ply.MBAI_LastSpecialAt or 0) > 4.0 then
        local dirs = {
            {x=1,y=0,key=IN_MOVERIGHT}, {x=-1,y=0,key=IN_MOVELEFT},
            {x=0,y=1,key=IN_FORWARD}, {x=0,y=-1,key=IN_BACK}
        }
        local best, bestScore
        for _, d in ipairs(dirs) do
            local score = 0
            for i=1, math.max(2, ply:GetMaxBombs()) do
                local nx, ny = x + d.x*i, y + d.y*i
                if not MBAI.inBounds(zone,nx,ny) then break end
                local ent = MBAI.entityAt(zone,nx,ny)
                if IsValid(ent) and ent.gridSolid then
                    if MBAI.isBreakable(ent) then score = score + 4 end
                    break
                end
                for _, other in ipairs(player.GetAll()) do
                    if other ~= ply and IsValid(other) and other:Alive() then
                        local oz, ox, oy = GAMEMODE:GetGridPosFromEnt(other)
                        if MBAI.sameZone(zone,oz) and ox==nx and oy==ny then score = score + 7 end
                    end
                end
            end
            if score >= 8 and (not bestScore or score > bestScore) then best, bestScore = d, score end
        end
        if best and MBAI.findEscapeAfterBomb(ply, zone, x, y) then
            ply.LastMoveKeyDown = best.key
            gm:PlayerAltFire(ply)
            ply.MBAI_LastSpecialAt = now
            ply.MBAI_LastBombAt = now
            ply.MBAI_LastAction = now
            MBAI.debugPrint(ply:Nick(), "usou Line Bomb; score=" .. bestScore)
            return true
        end
    end
    return false
end

