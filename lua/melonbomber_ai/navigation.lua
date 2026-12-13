MBAI = MBAI or {}

function MBAI.key(x, y)
    return tostring(x) .. ":" .. tostring(y)
end

function MBAI.parseKey(k)
    local x, y = string.match(k, "([^:]+):([^:]+)")
    return tonumber(x), tonumber(y)
end

function MBAI.sameZone(a, b)
    return IsValid(a) and IsValid(b) and a == b
end

function MBAI.gridCenter(zone, x, y)
    local center = (zone:OBBMins() + zone:OBBMaxs()) / 2
    local pos = Vector(x * zone.grid.sqsize, y * zone.grid.sqsize) + center
    pos.z = zone:OBBMins().z
    return pos
end

function MBAI.entityAt(zone, x, y)
    if not IsValid(zone) or not zone.grid then return nil end
    return zone.grid:getSquare(x, y)
end

function MBAI.isSolid(zone, x, y)
    local ent = MBAI.entityAt(zone, x, y)
    return IsValid(ent) and ent.gridSolid == true
end

function MBAI.inBounds(zone, x, y)
    if not IsValid(zone) or not zone.grid then return false end
    if x < -zone.grid.sizeLeft or x > zone.grid.sizeRight then return false end
    if y < -zone.grid.sizeUp or y > zone.grid.sizeDown then return false end
    return true
end

function MBAI.isWalkable(zone, x, y, allowStartX, allowStartY)
    if not MBAI.inBounds(zone, x, y) then return false end
    if x == allowStartX and y == allowStartY then return true end
    return not MBAI.isSolid(zone, x, y)
end

function MBAI.bombDangerSquares(zone)
    local danger = {}
    local now = CurTime()

    local function mark(x, y, explodeAt)
        local k = MBAI.key(x, y)
        local old = danger[k]
        if not old or explodeAt < old then
            danger[k] = explodeAt
        end
    end

    for _, bomb in ipairs(ents.FindByClass("mb_melon")) do
        if IsValid(bomb) then
            local bz, bx, by = GAMEMODE:GetGridPosFromEnt(bomb)
            if MBAI.sameZone(zone, bz) then
                local explodeAt = bomb.ExplodeTime or (now + 3)
                local length = 1
                if bomb.GetExplosionLength then
                    length = math.max(1, bomb:GetExplosionLength())
                end
                mark(bx, by, explodeAt)

                for _, d in ipairs(MBAI.DIRS) do
                    for i = 1, length do
                        local nx, ny = bx + d.x * i, by + d.y * i
                        if not MBAI.inBounds(zone, nx, ny) then break end
                        local ent = MBAI.entityAt(zone, nx, ny)
                        if IsValid(ent) then
                            if ent.gridType ~= "wall" then
                                mark(nx, ny, explodeAt)
                            end
                            if ent:GetClass() ~= "mb_melon" and ent:GetClass() ~= "mb_pickup" then
                                break
                            end
                        else
                            mark(nx, ny, explodeAt)
                        end
                    end
                end
            end
        end
    end
    return danger
end

function MBAI.squareSafe(danger, x, y, margin)
    local t = danger[MBAI.key(x, y)]
    if not t then return true end
    return t > CurTime() + (margin or 0.65)
end

function MBAI.isEscapeReason(reason)
    return reason == "escape" or reason == "post_bomb_escape" or reason == "remote_escape" or reason == "escape_locked"
end

function MBAI.squareWillExplode(danger, x, y)
    return danger[MBAI.key(x, y)] ~= nil
end

function MBAI.dangerTimeLeft(danger, x, y)
    local t = danger[MBAI.key(x, y)]
    return t and (t - CurTime()) or math.huge
end

function MBAI.reconstruct(came, goalKey)
    local path = {}
    local k = goalKey
    while came[k] do
        local x, y = MBAI.parseKey(k)
        table.insert(path, 1, {x = x, y = y})
        k = came[k]
    end
    return path
end

function MBAI.bfs(zone, sx, sy, predicate, danger, options)
    options = options or {}
    local queue = {{x = sx, y = sy}}
    local head = 1
    local visited = {[MBAI.key(sx, sy)] = true}
    local came = {}
    local maxNodes = options.maxNodes or 500
    local seen = 0

    while head <= #queue and seen < maxNodes do
        local cur = queue[head]
        head = head + 1
        seen = seen + 1

        if not (cur.x == sx and cur.y == sy) and predicate(cur.x, cur.y) then
            return MBAI.reconstruct(came, MBAI.key(cur.x, cur.y)), cur.x, cur.y
        end

        for _, d in ipairs(MBAI.DIRS) do
            local nx, ny = cur.x + d.x, cur.y + d.y
            local nk = MBAI.key(nx, ny)
            local blocked = options.blocked and options.blocked[nk] and options.blocked[nk] > CurTime()
            if not visited[nk] and not blocked and MBAI.isWalkable(zone, nx, ny, sx, sy) then
                local safe = not danger or MBAI.squareSafe(danger, nx, ny, options.margin or 0.65)
                if safe or options.allowDanger then
                    visited[nk] = true
                    came[nk] = MBAI.key(cur.x, cur.y)
                    table.insert(queue, {x = nx, y = ny})
                end
            end
        end
    end
end

function MBAI.manhattan(ax, ay, bx, by)
    return math.abs(ax - bx) + math.abs(ay - by)
end

function MBAI.cleanupBlocked(ply)
    if not ply.MBAI_Blocked then return end
    local now = CurTime()
    for k, untilTime in pairs(ply.MBAI_Blocked) do
        if untilTime <= now then ply.MBAI_Blocked[k] = nil end
    end
end

function MBAI.isTemporarilyBlocked(ply, x, y)
    MBAI.cleanupBlocked(ply)
    return ply.MBAI_Blocked and (ply.MBAI_Blocked[MBAI.key(x, y)] or 0) > CurTime()
end

function MBAI.rememberGridPosition(ply, x, y)
    ply.MBAI_GridHistory = ply.MBAI_GridHistory or {}
    local k = MBAI.key(x, y)
    if ply.MBAI_GridHistory[#ply.MBAI_GridHistory] ~= k then
        table.insert(ply.MBAI_GridHistory, k)
        while #ply.MBAI_GridHistory > 6 do table.remove(ply.MBAI_GridHistory, 1) end
    end
end

function MBAI.oscillating(ply)
    local h = ply.MBAI_GridHistory or {}
    local n = #h
    return n >= 4 and h[n] == h[n - 2] and h[n - 1] == h[n - 3]
end

function MBAI.oscillationPair(ply)
    if not MBAI.oscillating(ply) then return nil end
    local h = ply.MBAI_GridHistory or {}
    local n = #h
    return h[n - 1], h[n]
end

function MBAI.isBreakable(ent)
    return IsValid(ent) and ent.gridBreakable == true
end

function MBAI.bombAt(zone, x, y)
    local ent = MBAI.entityAt(zone, x, y)
    return IsValid(ent) and ent:GetClass() == "mb_melon"
end

function MBAI.countAdjacentOpen(zone, x, y)
    local count = 0
    for _, d in ipairs(MBAI.DIRS) do
        if MBAI.isWalkable(zone, x + d.x, y + d.y, x, y) then count = count + 1 end
    end
    return count
end

function MBAI.nearestEnemyDistance(zone, x, y, owner)
    local best
    for _, other in ipairs(player.GetAll()) do
        if IsValid(other) and other ~= owner and other:Alive() then
            local oz, ox, oy = GAMEMODE:GetGridPosFromEnt(other)
            if MBAI.sameZone(zone, oz) then
                local dist = MBAI.manhattan(x, y, ox, oy)
                if not best or dist < best then best = dist end
            end
        end
    end
    return best
end

function MBAI.explosionRay(zone, x, y, power, callback)
    for _, d in ipairs(MBAI.DIRS) do
        for i = 1, power do
            local nx, ny = x + d.x * i, y + d.y * i
            if not MBAI.inBounds(zone, nx, ny) then break end
            local ent = MBAI.entityAt(zone, nx, ny)
            callback(nx, ny, ent, i)
            if IsValid(ent) and ent:GetClass() ~= "mb_pickup" and ent:GetClass() ~= "mb_melon" then
                break
            end
        end
    end
end

function MBAI.roundContext(ply, zone)
    local boxes, pickups, alive = 0, 0, 0
    for gx = -zone.grid.sizeLeft, zone.grid.sizeRight do
        for gy = -zone.grid.sizeUp, zone.grid.sizeDown do
            local ent = MBAI.entityAt(zone, gx, gy)
            if MBAI.isBreakable(ent) then boxes = boxes + 1 end
            if IsValid(ent) and ent:GetClass() == "mb_pickup" then pickups = pickups + 1 end
        end
    end
    for _, other in ipairs(player.GetAll()) do
        if IsValid(other) and other:Alive() then
            local oz = GAMEMODE:GetGridPosFromEnt(other)
            if MBAI.sameZone(zone, oz) then alive = alive + 1 end
        end
    end
    local bombs = math.max(1, ply:GetMaxBombs())
    local power = math.max(1, ply:GetBombPower())
    local underpowered = bombs <= 1 or power <= 1
    local combatReady = bombs >= 3 and power >= 3
    local phase
    if underpowered or (boxes >= 8 and not combatReady) then
        phase = "EXPANDIR"
    elseif (pickups > 0 or boxes >= 3) and not (combatReady and alive <= 2) then
        phase = "FORTALECER"
    else
        phase = "COMBATER"
    end
    return {boxes = boxes, pickups = pickups, alive = alive, underpowered = underpowered, combatReady = combatReady, bombs = bombs, power = power, phase = phase}
end

