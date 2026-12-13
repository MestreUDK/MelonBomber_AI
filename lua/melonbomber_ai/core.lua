MBAI = MBAI or {}

-- Melonbomber AI Bots - v1.0.2
-- Addon complementar para o gamemode Melonbomber de Mechanical Mind.
-- Não altera o packed.gma original.

if CLIENT then return end

MBAI.TAG = "[Melonbomber AI] "
MBAI.CV_ENABLED = CreateConVar("mb_ai_enabled", "1", FCVAR_ARCHIVE, "Ativa a IA aprimorada dos bots.")
MBAI.CV_DIFFICULTY = CreateConVar("mb_ai_difficulty", "2", FCVAR_ARCHIVE, "Dificuldade dos bots: 1 facil, 2 normal, 3 dificil.", 1, 3)
MBAI.CV_DEBUG = CreateConVar("mb_ai_debug", "0", FCVAR_ARCHIVE, "Mostra mensagens de depuracao da IA.", 0, 1)
MBAI.CV_NAMES = CreateConVar("mb_ai_names", "Ichigo,Rukia,Renji,Urahara,Yoruichi,Byakuya,Hitsugaya,Kenpachi,Orihime,Chad,Uryu,Rangiku,Ikkaku,Yumichika,Soi Fon,Shinji,Kyoraku,Ukitake,Mayuri,Nemu,Komamura,Grimmjow,Nelliel,Ulquiorra", FCVAR_ARCHIVE, "Nomes separados por virgula usados pelos bots.")
MBAI.CV_WIN_CHAT = CreateConVar("mb_ai_win_chat", "1", FCVAR_ARCHIVE, "Permite mensagens automaticas quando um bot vence.", 0, 1)
MBAI.CV_VOTE_MODE = CreateConVar("mb_ai_vote_mode", "2", FCVAR_ARCHIVE, "Votacao dos bots: 0 desativada, 1 aleatoria, 2 diversificada.", 0, 2)
MBAI.CV_VOTE_DELAY = CreateConVar("mb_ai_vote_delay", "2.5", FCVAR_ARCHIVE, "Atraso base, em segundos, antes dos bots votarem.", 0, 12)

MBAI.DIRS = {
    {x = 1, y = 0},
    {x = -1, y = 0},
    {x = 0, y = 1},
    {x = 0, y = -1}
}

function MBAI.debugPrint(...)
    if not MBAI.CV_DEBUG:GetBool() then return end
    print(MBAI.TAG, ...)
end

function MBAI.announce(message)
    print(MBAI.TAG .. message)
    for _, ply in ipairs(player.GetHumans()) do
        if IsValid(ply) and ply:IsAdmin() then
            ply:ChatPrint(MBAI.TAG .. message)
        end
    end
end

function MBAI.difficultyName(value)
    return ({[1] = "Facil", [2] = "Normal", [3] = "Dificil"})[value] or "Desconhecida"
end

function MBAI.voteModeName(value)
    return ({[0] = "Desativada", [1] = "Aleatoria", [2] = "Diversificada"})[value] or "Desconhecida"
end

function MBAI.roundIsActive(gm, ply)
    if not gm or not gm.GetGameState or gm:GetGameState() ~= 2 then return false end
    if not IsValid(ply) or not ply:GetNWBool("RoundInGame", false) then return false end
    return ply:Alive() and not ply:IsFrozen()
end

