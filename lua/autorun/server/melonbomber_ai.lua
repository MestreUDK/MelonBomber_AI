-- Melonbomber AI Bots - beta 0.1
-- Addon complementar para o gamemode Melonbomber de Mechanical Mind.
-- Não altera o packed.gma original.

if CLIENT then return end

local TAG = "[Melonbomber AI] "
local CV_ENABLED = CreateConVar("mb_ai_enabled", "1", FCVAR_ARCHIVE, "Ativa a IA aprimorada dos bots.")
local CV_DIFFICULTY = CreateConVar("mb_ai_difficulty", "2", FCVAR_ARCHIVE, "Dificuldade dos bots: 1 facil, 2 normal, 3 dificil.", 1, 3)
local CV_DEBUG = CreateConVar("mb_ai_debug", "0", FCVAR_ARCHIVE, "Mostra mensagens de depuracao da IA.", 0, 1)
local CV_NAMES = CreateConVar("mb_ai_names", "Ichigo,Renji,Rukia,Urahara,Yoruichi,Byakuya,Hitsugaya,Kenpachi", FCVAR_ARCHIVE, "Nomes separados por virgula usados pelos bots.")

local DIRS = {
    {x = 1, y = 0},
    {x = -1, y = 0},
    {x = 0, y = 1},
    {x = 0, y = -1}
}

local function debugPrint(...)
    if not CV_DEBUG:GetBool() then return end
    print(TAG, ...)
end

local function key(x, y)
    return tostring(x) .. ":" .. tostring(y)
end

local function parseKey(k)
    local x, y = string.match(k, "([^:]+):([^:]+)")
    return tonumber(x), tonumber(y)
end

local function sameZone(a, b)
    return IsValid(a) and IsValid(b) and a == b
end

local function gridCenter(zone, x, y)
    local center = (zone:OBBMins() + zone:OBBMaxs()) / 2
    local pos = Vector(x * zone.grid.sqsize, y * zone.grid.sqsize) + center
    pos.z = zone:OBBMins().z
    return pos
end

local function entityAt(zone, x, y)
    if not IsValid(zone) or not zone.grid then return nil end
    return zone.grid:getSquare(x, y)
end

local function isSolid(zone, x, y)
    local ent = entityAt(zone, x, y)
    return IsValid(ent) and ent.gridSolid == true
end

local function inBounds(zone, x, y)
    if not IsValid(zone) or not zone.grid then return false end
    if x < -zone.grid.sizeLeft or x > zone.grid.sizeRight then return false end
    if y < -zone.grid.sizeUp or y > zone.grid.sizeDown then return false end
    return true
end

local function isWalkable(zone, x, y, allowStartX, allowStartY)
    if not inBounds(zone, x, y) then return false end
    if x == allowStartX and y == allowStartY then return true end
    return not isSolid(zone, x, y)
end

local function bombDangerSquares(zone)
    local danger = {}
    local now = CurTime()

    local function mark(x, y, explodeAt)
        local k = key(x, y)
        local old = danger[k]
        if not old or explodeAt < old then
            danger[k] = explodeAt
        end
    end

    for _, bomb in ipairs(ents.FindByClass("mb_melon")) do
        if IsValid(bomb) then
            local bz, bx, by = GAMEMODE:GetGridPosFromEnt(bomb)
            if sameZone(zone, bz) then
                local explodeAt = bomb.ExplodeTime or (now + 3)
                local length = 1
                if bomb.GetExplosionLength then
                    length = math.max(1, bomb:GetExplosionLength())
                end
                mark(bx, by, explodeAt)

                for _, d in ipairs(DIRS) do
                    for i = 1, length do
                        local nx, ny = bx + d.x * i, by + d.y * i
                        if not inBounds(zone, nx, ny) then break end
                        local ent = entityAt(zone, nx, ny)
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

local function squareSafe(danger, x, y, margin)
    local t = danger[key(x, y)]
    if not t then return true end
    return t > CurTime() + (margin or 0.65)
end

local function reconstruct(came, goalKey)
    local path = {}
    local k = goalKey
    while came[k] do
        local x, y = parseKey(k)
        table.insert(path, 1, {x = x, y = y})
        k = came[k]
    end
    return path
end

local function bfs(zone, sx, sy, predicate, danger, options)
    options = options or {}
    local queue = {{x = sx, y = sy}}
    local head = 1
    local visited = {[key(sx, sy)] = true}
    local came = {}
    local maxNodes = options.maxNodes or 500
    local seen = 0

    while head <= #queue and seen < maxNodes do
        local cur = queue[head]
        head = head + 1
        seen = seen + 1

        if not (cur.x == sx and cur.y == sy) and predicate(cur.x, cur.y) then
            return reconstruct(came, key(cur.x, cur.y)), cur.x, cur.y
        end

        for _, d in ipairs(DIRS) do
            local nx, ny = cur.x + d.x, cur.y + d.y
            local nk = key(nx, ny)
            if not visited[nk] and isWalkable(zone, nx, ny, sx, sy) then
                local safe = not danger or squareSafe(danger, nx, ny, options.margin or 0.65)
                if safe or options.allowDanger then
                    visited[nk] = true
                    came[nk] = key(cur.x, cur.y)
                    table.insert(queue, {x = nx, y = ny})
                end
            end
        end
    end
end

local function adjacentBreakable(zone, x, y)
    for _, d in ipairs(DIRS) do
        local ent = entityAt(zone, x + d.x, y + d.y)
        if IsValid(ent) and ent.gridBreakable then return true end
    end
    return false
end

local function adjacentEnemy(zone, x, y, owner, distance)
    distance = distance or 1
    for _, other in ipairs(player.GetAll()) do
        if IsValid(other) and other ~= owner and other:Alive() then
            local oz, ox, oy = GAMEMODE:GetGridPosFromEnt(other)
            if sameZone(zone, oz) and math.abs(ox - x) + math.abs(oy - y) <= distance then
                return true
            end
        end
    end
    return false
end

local function hasEscapeAfterBomb(ply, zone, x, y)
    local danger = bombDangerSquares(zone)
    local power = math.max(1, ply:GetBombPower())
    local fakeTime = CurTime() + 2.8
    danger[key(x, y)] = fakeTime

    for _, d in ipairs(DIRS) do
        for i = 1, power do
            local nx, ny = x + d.x * i, y + d.y * i
            if not inBounds(zone, nx, ny) then break end
            local ent = entityAt(zone, nx, ny)
            if IsValid(ent) then
                if ent.gridType ~= "wall" then danger[key(nx, ny)] = fakeTime end
                if ent:GetClass() ~= "mb_pickup" then break end
            else
                danger[key(nx, ny)] = fakeTime
            end
        end
    end

    local path = bfs(zone, x, y, function(px, py)
        return not danger[key(px, py)] and math.abs(px - x) + math.abs(py - y) >= 2
    end, danger, {margin = 0.25, maxNodes = 160})
    return path ~= nil, path
end

local function selectGoal(ply, zone, x, y, danger)
    -- Prioridade absoluta: sair da linha de uma explosao proxima.
    if not squareSafe(danger, x, y, 1.05) then
        local path = bfs(zone, x, y, function(px, py)
            return squareSafe(danger, px, py, 1.5)
        end, danger, {margin = 0.25, maxNodes = 300, allowDanger = true})
        return path, "escape"
    end

    -- Melhorias disponiveis.
    local pickupPath = bfs(zone, x, y, function(px, py)
        local ent = entityAt(zone, px, py)
        return IsValid(ent) and ent:GetClass() == "mb_pickup"
    end, danger, {margin = 0.7, maxNodes = 400})
    if pickupPath then return pickupPath, "pickup" end

    -- Posicao de onde seja util colocar bomba.
    local attackPath = bfs(zone, x, y, function(px, py)
        return adjacentBreakable(zone, px, py) or adjacentEnemy(zone, px, py, ply, CV_DIFFICULTY:GetInt() >= 3 and 3 or 2)
    end, danger, {margin = 0.7, maxNodes = 400})
    if attackPath then return attackPath, "attack" end

    -- Aproxima-se de outro jogador.
    local enemyPath = bfs(zone, x, y, function(px, py)
        return adjacentEnemy(zone, px, py, ply, 2)
    end, danger, {margin = 0.7, maxNodes = 400})
    if enemyPath then return enemyPath, "enemy" end

    -- Exploracao: escolhe uma casa segura distante.
    local candidates = {}
    for _, d in ipairs(DIRS) do
        local nx, ny = x + d.x, y + d.y
        if isWalkable(zone, nx, ny, x, y) and squareSafe(danger, nx, ny, 0.7) then
            table.insert(candidates, {{x = nx, y = ny}})
        end
    end
    if #candidates > 0 then return table.Random(candidates), "wander" end
end

local function countOwnedBombs(ply)
    local n = 0
    for _, ent in ipairs(ents.FindByClass("mb_melon")) do
        if IsValid(ent) and ent.GetBombOwner and ent:GetBombOwner() == ply then n = n + 1 end
    end
    return n
end

local function shouldPlaceBomb(ply, zone, x, y)
    if countOwnedBombs(ply) >= ply:GetMaxBombs() then return false end
    if IsValid(entityAt(zone, x, y)) then return false end
    if ply.MBAI_NextBomb and ply.MBAI_NextBomb > CurTime() then return false end

    local useful = adjacentBreakable(zone, x, y)
    local difficulty = CV_DIFFICULTY:GetInt()
    if adjacentEnemy(zone, x, y, ply, difficulty >= 3 and 3 or 2) then useful = true end
    if not useful then return false end

    local canEscape, escapePath = hasEscapeAfterBomb(ply, zone, x, y)
    if not canEscape then return false end

    ply.MBAI_NextBomb = CurTime() + ({[1] = 2.5, [2] = 1.3, [3] = 0.65})[difficulty]
    ply.MBAI_Path = escapePath
    ply.MBAI_PathReason = "post_bomb_escape"
    return true
end

local function driveTo(ply, cmd, zone, x, y, node)
    if not node then return false end
    local target = gridCenter(zone, node.x, node.y)
    local delta = target - ply:GetPos()
    delta.z = 0

    if delta:Length2D() < zone.grid.sqsize * 0.28 then
        table.remove(ply.MBAI_Path, 1)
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

local function enhancedBotMove(gm, ply, cmd)
    if not CV_ENABLED:GetBool() or not ply:Alive() then return end
    local zone, x, y = gm:GetGridPosFromEnt(ply)
    if not IsValid(zone) or not zone.grid then return end

    local now = CurTime()
    local difficulty = CV_DIFFICULTY:GetInt()
    local thinkDelay = ({[1] = 0.65, [2] = 0.28, [3] = 0.12})[difficulty]
    local danger = bombDangerSquares(zone)

    if shouldPlaceBomb(ply, zone, x, y) then
        gm:PlayerPlaceBomb(ply)
        debugPrint(ply:Nick(), "colocou bomba")
    end

    local needsPlan = not ply.MBAI_Path or #ply.MBAI_Path == 0 or not ply.MBAI_NextThink or ply.MBAI_NextThink <= now
    if needsPlan then
        ply.MBAI_NextThink = now + thinkDelay + math.Rand(0, thinkDelay * 0.35)
        ply.MBAI_Path, ply.MBAI_PathReason = selectGoal(ply, zone, x, y, danger)
    end

    if ply.MBAI_Path and #ply.MBAI_Path > 0 then
        local node = ply.MBAI_Path[1]
        if not isWalkable(zone, node.x, node.y, x, y) then
            ply.MBAI_Path = nil
            return
        end
        driveTo(ply, cmd, zone, x, y, node)
    end
end

local function installOverride()
    if not GAMEMODE or GAMEMODE.Name ~= "Melonbomber" then return false end
    if GAMEMODE.MBAI_Installed then return true end

    GAMEMODE.MBAI_OriginalBotMove = GAMEMODE.BotMove
    GAMEMODE.BotMove = enhancedBotMove
    GAMEMODE.MBAI_Installed = true
    print(TAG .. "IA beta instalada no Melonbomber.")
    return true
end

hook.Add("Initialize", "MBAI_InstallInitialize", function()
    timer.Simple(0, installOverride)
end)

hook.Add("InitPostEntity", "MBAI_InstallPostEntity", function()
    timer.Simple(0, installOverride)
end)

hook.Add("OnReloaded", "MBAI_InstallReloaded", function()
    timer.Simple(0, installOverride)
end)

local function isAdminConsole(ply)
    return not IsValid(ply) or ply:IsAdmin()
end

local function botNames()
    local result = {}
    for name in string.gmatch(CV_NAMES:GetString(), "([^,]+)") do
        name = string.Trim(name)
        if name ~= "" then table.insert(result, name) end
    end
    if #result == 0 then result = {"MelonBot"} end
    return result
end

local function addBots(amount)
    amount = math.Clamp(tonumber(amount) or 1, 1, 31)
    local names = botNames()
    local added = 0
    for i = 1, amount do
        local name = names[((#player.GetBots() + i - 1) % #names) + 1] .. " [BOT]"
        local bot = player.CreateNextBot(name)
        if IsValid(bot) then added = added + 1 end
    end
    print(TAG .. "Bots adicionados: " .. added)
end

concommand.Add("mb_bot_add", function(ply, _, args)
    if not isAdminConsole(ply) then return end
    addBots(args[1])
end, nil, "Adiciona bots ao Melonbomber. Ex.: mb_bot_add 3")

concommand.Add("mb_bot_fill", function(ply, _, args)
    if not isAdminConsole(ply) then return end
    local target = math.Clamp(tonumber(args[1]) or 8, 1, 32)
    addBots(math.max(0, target - #player.GetAll()))
end, nil, "Completa a partida ate o total informado. Ex.: mb_bot_fill 8")

concommand.Add("mb_bot_removeall", function(ply)
    if not isAdminConsole(ply) then return end
    for _, bot in ipairs(player.GetBots()) do
        bot:Kick("Bots removidos")
    end
    print(TAG .. "Todos os bots foram removidos.")
end, nil, "Remove todos os bots.")

concommand.Add("mb_bot_remove", function(ply, _, args)
    if not isAdminConsole(ply) then return end
    local amount = math.Clamp(tonumber(args[1]) or 1, 1, 31)
    local bots = player.GetBots()
    for i = 1, math.min(amount, #bots) do
        if IsValid(bots[i]) then bots[i]:Kick("Bot removido") end
    end
end, nil, "Remove uma quantidade de bots. Ex.: mb_bot_remove 2")

concommand.Add("mb_ai_status", function(ply)
    if IsValid(ply) then
        ply:ChatPrint("Melonbomber AI: " .. (CV_ENABLED:GetBool() and "ativada" or "desativada") .. ", dificuldade " .. CV_DIFFICULTY:GetInt() .. ", bots " .. #player.GetBots())
    else
        print(TAG .. "ativada=" .. tostring(CV_ENABLED:GetBool()) .. " dificuldade=" .. CV_DIFFICULTY:GetInt() .. " bots=" .. #player.GetBots())
    end
end)
