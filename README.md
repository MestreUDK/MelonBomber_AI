# Melonbomber AI Bots — Beta 0.1

Addon complementar criado para a versão do Melonbomber enviada pelo usuário. Ele não modifica o `packed.gma` original.

## Instalação

1. Feche o Garry's Mod.
2. Extraia a pasta `melonbomber_ai_beta` em:

```text
C:\Program Files (x86)\Steam\steamapps\common\GarrysMod\garrysmod\addons\
```

O arquivo principal deverá ficar em:

```text
garrysmod\addons\melonbomber_ai_beta\lua\autorun\server\melonbomber_ai.lua
```

3. Abra o Garry's Mod.
4. Inicie uma partida local no gamemode Melonbomber.
5. Abra o console e use:

```text
mb_bot_add 3
```

## Comandos

```text
mb_bot_add 3       adiciona 3 bots
mb_bot_fill 8      completa a partida até haver 8 jogadores
mb_bot_remove 2    remove 2 bots
mb_bot_removeall   remove todos os bots
mb_ai_status       mostra o estado da extensão
```

## Configurações

```text
mb_ai_enabled 1       ativa a IA
mb_ai_difficulty 1    fácil
mb_ai_difficulty 2    normal
mb_ai_difficulty 3    difícil
mb_ai_debug 1         mostra mensagens no console
```

Os valores são salvos pelo Garry's Mod por usarem `FCVAR_ARCHIVE`.

## O que esta beta faz

- movimentação pela grade do Melonbomber;
- procura de melhorias;
- procura de caixas destrutíveis;
- colocação de bombas somente quando encontra rota de fuga;
- cálculo aproximado das áreas e do tempo das explosões;
- fuga de bombas próprias e inimigas;
- aproximação de outros jogadores;
- três velocidades de reação.

## Limitações conhecidas

- É uma primeira beta e ainda precisa ser testada dentro do jogo real.
- Explosões em cadeia são estimadas, não simuladas perfeitamente.
- Poderes especiais, bombas remotas, chutes e mapas alternativos ainda não possuem estratégia dedicada.
- Em corredores muito fechados, um bot pode recalcular o caminho repetidamente.
- O addon foi adaptado especificamente à estrutura dos arquivos enviados.

## Diagnóstico

Caso os bots fiquem parados, execute:

```text
mb_ai_debug 1
mb_ai_status
```

Confira também se o console mostrou:

```text
[Melonbomber AI] IA beta instalada no Melonbomber.
```

Para desinstalar, apague apenas a pasta `melonbomber_ai_beta`. O Melonbomber original permanecerá intacto.
