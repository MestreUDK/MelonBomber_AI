# Melonbomber AI Bots — v1.0.2 (by UDK)

Versão estável e modular do addon complementar para o gamemode **Melonbomber**.

## Instalação

1. Remova versões antigas da pasta `garrysmod/addons`.
2. Extraia a pasta `melonbomber_ai_v1_0_2` em `garrysmod/addons`.
3. Inicie uma partida multijogador local do Melonbomber.

## Estrutura modular

- `core.lua`: configurações, ConVars e utilidades gerais.
- `state.lua`: estado, reset e memória individual dos bots.
- `navigation.lua`: grade, perigo, busca de caminhos e leitura do mapa.
- `strategy.lua`: caixotes, poderes, pontuação e escolha de objetivos.
- `powers.lua`: Remote Control, Line Bomb e análise de poderes especiais.
- `movement.lua`: movimentação, fuga rígida e execução das decisões.
- `rounds.lua`: início/fim de rodada, mensagens de vitória e instalação da IA.
- `bots.lua`: criação, remoção e nomes aleatórios dos bots.
- `voting.lua`: votação automática de mapas.
- `settings.lua`: confirmações de ConVars e comandos administrativos.

## Comandos principais

```text
mb_bot_add [quantidade]
mb_bot_fill [total]
mb_bot_remove [quantidade]
mb_bot_removeall
mb_ai_enabled 0|1
mb_ai_difficulty 1|2|3
mb_ai_debug 0|1
mb_ai_reset
mb_ai_status
mb_ai_names "Nome1,Nome2,Nome3"
mb_ai_win_chat 0|1
mb_ai_vote_mode 0|1|2
mb_ai_vote_delay segundos
```

## Observações

- A dificuldade 2 preserva o comportamento equilibrado aprovado nos testes.
- A dificuldade 3 prioriza ataques contra jogadores próximos.
- Mensagens de vitória possuem proteção contra envio duplicado.
- O addon não modifica o `packed.gma` original.
- Alguns casos raros de oscilação em cantos ainda podem ocorrer e ficam registrados como limitação conhecida para manutenção futura.
