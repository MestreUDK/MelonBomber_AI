# 🍉 Melonbomber AI Bots

![Versão](https://img.shields.io/badge/vers%C3%A3o-1.0.2-brightgreen)
![Plataforma](https://img.shields.io/badge/plataforma-Garry%27s%20Mod-blue)
![Linguagem](https://img.shields.io/badge/linguagem-GLua-000080)
![Execução](https://img.shields.io/badge/execu%C3%A7%C3%A3o-server--side-orange)
[![Licença MIT](https://img.shields.io/badge/licen%C3%A7a-MIT-green)](LICENSE)

Addon de inteligência artificial para o gamemode **Melonbomber**, desenvolvido por **UDK**, com o objetivo de tornar as partidas contra bots mais dinâmicas, estratégicas e desafiadoras, inclusive quando não há outros jogadores humanos disponíveis.

A extensão aprimora a movimentação, a escolha de objetivos, o uso de bombas, a coleta de poderes e a tomada de decisões dos bots. Também oferece gerenciamento de participantes, níveis de dificuldade, votação automática de mapas e mensagens de vitória.

> **Versão atual: v1.0.2.** O projeto passou por uma série de versões beta e agora possui uma arquitetura modular, destinada a facilitar correções e futuras expansões. A versão foi testada em partidas locais, mas ainda possui limitações comportamentais conhecidas.
>
> Este é um addon complementar, não uma distribuição do gamemode. Ele não modifica o `packed.gma` original nem requer a substituição dos arquivos do Melonbomber.

## Sumário

- [Recursos](#recursos)
- [Compatibilidade e requisitos](#compatibilidade-e-requisitos)
- [Instalação](#instalação)
- [Início rápido](#início-rápido)
- [Comandos e configurações](#comandos-e-configurações)
- [Níveis de dificuldade](#níveis-de-dificuldade)
- [Como a inteligência artificial funciona](#como-a-inteligência-artificial-funciona)
- [Poderes e habilidades especiais](#poderes-e-habilidades-especiais)
- [Personalização dos bots](#personalização-dos-bots)
- [Votação automática de mapas](#votação-automática-de-mapas)
- [Estrutura do projeto](#estrutura-do-projeto)
- [Diagnóstico e solução de problemas](#diagnóstico-e-solução-de-problemas)
- [Limitações conhecidas](#limitações-conhecidas)
- [Histórico de desenvolvimento](#histórico-de-desenvolvimento)
- [Manutenção e contribuições](#manutenção-e-contribuições)
- [Créditos](#créditos)
- [Licença](#licença)

## Recursos

- Navegação pela grade da arena, sem depender de uma malha `.nav` para o cálculo de rotas da IA.
- Identificação de paredes, obstáculos, caixotes, bombas e poderes disponíveis.
- Busca de caminhos por largura (BFS), com avaliação de perigo e bloqueios temporários.
- Planejamento de ações ofensivas e verificação de rotas de fuga antes de plantar bombas normais.
- Estratégia adaptativa em três fases: expansão, fortalecimento e combate.
- Coleta de poderes com pontuação dinâmica, considerando distância e atributos atuais.
- Fuga de bombas próprias e adversárias, com tentativa de rotas alternativas.
- Detecção de movimentos repetitivos e mecanismos de recuperação de bots travados.
- Uso ativo de Remote Control e Line Bomb, sujeito às condições de segurança estimadas.
- Três níveis de dificuldade, com diferentes intervalos de decisão e critérios ofensivos.
- Nomes aleatórios personalizáveis, com numeração quando os nomes disponíveis se esgotam.
- Mensagens automáticas de vitória e votação de mapas.
- Comandos de administração, configurações persistentes e modo de depuração.
- Código organizado em módulos GLua executados no servidor.

## Compatibilidade e requisitos

| Requisito | Descrição |
| --- | --- |
| Jogo | Garry's Mod |
| Gamemode | Melonbomber (`melonbomber`) |
| Variante | MelonBomber FIXED (`rsmelonbomber`), desde que preserve as interfaces utilizadas pela IA |
| Tipo de partida | Multijogador local (listen server) ou ambiente de servidor compatível |
| Dependências | O gamemode e seus próprios conteúdos devem estar instalados |
| Internet | Não é exigida pela lógica da IA; pode ser necessária para obter o jogo, gamemode ou mapa |

O addon utiliza as funções e entidades do Melonbomber, como `GetGridPosFromEnt`, `PlayerPlaceBomb`, `PlayerAltFire`, `mb_melon` e `mb_pickup`. A instalação da IA verifica se `GAMEMODE.Name` é `Melonbomber`.

**Importante:** o modo **Um jogador / Singleplayer** não permite a criação de bots por este addon. Inicie um servidor multijogador local, mesmo que você seja o único jogador humano. Os testes realizados concentraram-se nesse tipo de partida; servidores dedicados e outras variantes não possuem garantia de compatibilidade.

## Instalação

1. Feche o Garry's Mod.
2. Certifique-se de que o Melonbomber e o mapa necessário estão instalados.
3. Baixe o ZIP do addon ou o código deste repositório. Quando utilizar o código-fonte, mantenha `addon.json` e `lua/` diretamente na pasta do addon.
4. Remova as versões anteriores de Melonbomber AI Bots para evitar conflitos de carregamento.
5. Extraia a pasta `melonbomber_ai_v1_0_2` no diretório `garrysmod/addons/`.

Caminho padrão de instalação do Steam no Windows (pode variar):

```text
C:\Program Files (x86)\Steam\steamapps\common\GarrysMod\garrysmod\addons\
```

Confira se o arquivo de inicialização está neste nível de pastas:

```text
garrysmod/
└── addons/
    └── melonbomber_ai_v1_0_2/
        ├── addon.json
        ├── README.md
        └── lua/
            ├── autorun/server/melonbomber_ai.lua
            └── melonbomber_ai/
```

Evite uma pasta duplicada, por exemplo `melonbomber_ai_v1_0_2/melonbomber_ai_v1_0_2/lua/`.

6. Abra o jogo, selecione Melonbomber e crie uma partida multijogador local com vagas suficientes para os bots.
7. Abra o console de desenvolvedor. Caso esteja desativado, habilite-o nas opções de teclado avançadas do Garry's Mod.
8. Verifique a instalação com `mb_ai_status`.

### Atualização e desinstalação

Para atualizar, substitua integralmente a pasta da versão anterior pela nova, sem misturar módulos de versões diferentes. Reinicie o jogo ou o servidor.

Para desinstalar, feche o jogo e exclua somente a pasta do addon. O Melonbomber original continuará instalado. As preferências arquivadas pelo Garry's Mod podem permanecer nas configurações do jogo.

## Início rápido

### Duelo contra um bot

```text
mb_ai_enabled 1
mb_ai_difficulty 2
mb_bot_add 1
```

### Partida com oito participantes

Em um servidor vazio de bots, com você como único humano e pelo menos oito vagas:

```text
mb_ai_difficulty 2
mb_bot_fill 8
```

O comando tenta completar a partida com sete bots. O total inclui jogadores humanos, não apenas bots.

### Partida mais agressiva

```text
mb_ai_difficulty 3
mb_ai_vote_mode 2
mb_ai_win_chat 1
mb_bot_add 7
```

Use `mb_bot_add 7` apenas quando houver sete vagas livres. Não execute o comando novamente a cada rodada: os bots permanecem conectados enquanto o servidor estiver ativo, salvo remoção ou desconexão.

## Comandos e configurações

Os comandos de gerenciamento e reset exigem privilégios administrativos ou acesso ao console do servidor. As ConVars são configurações do servidor.

### Gerenciamento de bots

| Comando | Função | Exemplo |
| --- | --- | --- |
| `mb_bot_add [quantidade]` | Adiciona bots. Sem argumento, adiciona um; quantidade limitada pelo código a 1–31 e pelas vagas do servidor. | `mb_bot_add 3` |
| `mb_bot_fill [total]` | Tenta completar o total de jogadores (humanos + bots). Padrão: 8; alvo de 1–32. | `mb_bot_fill 8` |
| `mb_bot_remove [quantidade]` | Remove a quantidade informada, até o número de bots presentes. Padrão: 1. | `mb_bot_remove 2` |
| `mb_bot_removeall` | Desconecta todos os bots retornados pelo servidor, inclusive os criados por outros meios. | `mb_bot_removeall` |
| `mb_ai_status` | Exibe situação da IA, dificuldade e quantidade de bots. | `mb_ai_status` |
| `mb_ai_reset` | Reinicia rotas e objetivos de busca, com prioridade temporária para abrir caixas. Não reinicia a rodada nem remove poderes. | `mb_ai_reset` |

> Na v1.0.2, use `mb_bot_fill` somente quando o total desejado for maior que o número atual de participantes: a função de adição limita a quantidade mínima a um bot, mesmo quando a diferença calculada é zero.

### Configurações (ConVars)

| Configuração | Valores aceitos | Padrão | Descrição |
| --- | --- | --- | --- |
| `mb_ai_enabled` | `0` / `1` | `1` | Desativa ou ativa as decisões e movimentação da IA aprimorada. Desativar não remove os bots nem restaura automaticamente a IA original. |
| `mb_ai_difficulty` | `1` / `2` / `3` | `2` | Fácil, normal ou difícil. |
| `mb_ai_debug` | `0` / `1` | `0` | Desativa ou ativa mensagens de diagnóstico da IA. |
| `mb_ai_names` | Texto separado por vírgulas | 24 nomes predefinidos | Lista de nomes disponíveis para novos bots. |
| `mb_ai_win_chat` | `0` / `1` | `1` | Controla mensagens de vitória programadas pelo addon. |
| `mb_ai_vote_mode` | `0` / `1` / `2` | `2` | Votação desativada, aleatória ou diversificada. |
| `mb_ai_vote_delay` | `0` a `12` segundos | `2.5` | Atraso base antes do voto de cada bot. |

As ConVars utilizam `FCVAR_ARCHIVE`, permitindo que o Garry's Mod salve os valores entre sessões. Os valores efetivos podem ser diferentes dos padrões caso tenham sido configurados anteriormente.

Para consultar uma configuração, digite seu nome sem argumento, por exemplo `mb_ai_difficulty`. Use ponto como separador decimal no console (`2.5`, não `2,5`).

## Níveis de dificuldade

| Característica | 1 — Fácil | 2 — Normal | 3 — Difícil |
| --- | ---: | ---: | ---: |
| Intervalo de referência para decisão | 0,72 s | 0,32 s | 0,15 s |
| Intervalo aleatório entre aprovações de bombas normais | 4,5–6,5 s | 2,8–4,2 s | 1,7–2,8 s |
| Pontuação de referência para expansão | 8 | 4 | 3 |
| Pontuação de referência para ataque | 8 | 6 | 4 |
| Ofensiva prioritária a até 4 casas | Não | Não | Sim |

Os intervalos correspondem a parâmetros do código, não à frequência garantida de ataques. A disponibilidade de bombas, a segurança da rota e a situação da arena podem adiar uma ação; alvos diretos de caixotes possuem tratamento próprio de pontuação.

- **Fácil:** reage mais lentamente e exige maior utilidade estimada para plantar bombas. É indicado para jogadores iniciantes.
- **Normal:** busca equilíbrio entre destruir caixotes, fortalecer os atributos e enfrentar adversários. É a configuração recomendada para partidas comuns.
- **Difícil:** toma decisões com mais frequência e aceita ataques de menor pontuação. Ao detectar adversário a até quatro casas de distância Manhattan (movimentos horizontais e verticais), e havendo capacidade para plantar, tenta priorizar uma posição ofensiva. Se necessário, tenta aproximar-se até duas casas. A coleta reativa de poderes e as situações de perigo ainda podem interromper esses planos.

```text
mb_ai_difficulty 1
mb_ai_difficulty 2
mb_ai_difficulty 3
```

Execute apenas a linha correspondente ao nível desejado. A dificuldade altera o comportamento, não concede poderes extras nem aumenta diretamente os atributos dos bots.

## Como a inteligência artificial funciona

A IA é baseada em regras, pontuação de utilidade e busca de caminhos. Não usa modelos generativos, aprendizado de máquina ou serviços externos.

### Fases estratégicas

| Fase | Objetivo predominante |
| --- | --- |
| `EXPANDIR` | Destruir caixotes, abrir corredores e obter as primeiras melhorias. |
| `FORTALECER` | Buscar poderes e melhorar a capacidade de combate enquanto ainda existem recursos úteis. |
| `COMBATER` | Dar maior importância aos adversários e às oportunidades ofensivas. |

A fase é recalculada conforme a situação da arena. Uma capacidade de pelo menos três bombas e alcance de pelo menos três casas caracteriza um bot preparado para o combate na avaliação interna, mas a presença de caixotes, poderes e sobreviventes também influencia a transição.

### Ciclo de decisão

Em linhas gerais, o bot executa o seguinte processo durante uma rodada ativa:

```mermaid
flowchart TD
    A[Leitura da arena e do estado do bot] --> B[Avaliar bombas e poderes especiais]
    B --> C{Perigo detectado?}
    C -->|Sim| D[Priorizar fuga e recalcular se necessário]
    C -->|Não| E[Selecionar objetivo estratégico]
    E --> F{Objetivo}
    F -->|Poder| G[Coletar melhoria]
    F -->|Caixote ou adversário| H[Buscar posição para plantar]
    F -->|Sem alvo imediato| I[Explorar ou reposicionar]
    H --> J{Existe rota de fuga estimada?}
    J -->|Sim| K[Plantar bomba e iniciar fuga]
    J -->|Não| I
    K --> D
    D --> A
    G --> A
    I --> A
```

O diagrama representa o fluxo conceitual; a implementação possui verificações de estado, ações especiais, prioridades e mecanismos de recuperação adicionais.

### Navegação e segurança

A busca BFS trabalha com casas da grade e movimentos ortogonais. O mapa de perigo registra posições previstas das explosões e seus tempos estimados. A IA considera obstáculos e tenta evitar casas perigosas e destinos com poucas saídas.

Antes de aprovar uma bomba normal, a IA simula sua área de explosão e procura um destino fora do perigo previsto, a pelo menos duas casas de distância Manhattan e com duas ou mais casas adjacentes caminháveis. A previsão é aproximada e não garante sobrevivência.

Após plantar, o bot entra em um estado de fuga. O sistema tenta preservar o destino, evitar retornos imediatos e recalcular a rota quando ela se torna inválida. Na ausência de uma rota completa, tenta uma alternativa local.

### Prevenção de travamentos

O addon mantém um histórico de até seis posições distintas consecutivas. Ao detectar o padrão `A → B → A → B`, pode rejeitar temporariamente as casas envolvidas e procurar uma terceira rota, inclusive durante a fuga.

Além disso, existem mecanismos de recuperação (*watchdogs*):

- Após aproximadamente 5 segundos sem plantar, o bot pode priorizar expansão ou ataque.
- Após 10 segundos sem plantar, pode reiniciar a busca por objetivos, respeitando os intervalos de recuperação.
- Um objetivo inativo pode ser descartado após cerca de 6 segundos sem progresso registrado.

Essas intervenções são condicionadas ao estado do bot e não devem ser interpretadas como erros de Lua.

## Poderes e habilidades especiais

A pontuação de coleta leva em conta o tipo de item, sua distância, os atributos do bot e os poderes já possuídos. Bomb Up e Power Up têm prioridade inicial elevada, particularmente quando a capacidade ou o alcance são baixos.

| Poder | Comportamento na v1.0.2 |
| --- | --- |
| Speed Up | Coleta com prioridade ajustada à velocidade atual. |
| Bomb Up | Prioriza aumentar a quantidade de bombas disponíveis quando baixa. |
| Power Up | Prioriza aumentar o alcance das explosões quando baixo. |
| Piercing | Coleta e utiliza o efeito nativo do gamemode; a previsão de explosões não modela integralmente a perfuração. |
| Power Bomb | Coleta e utiliza o efeito nativo; a simulação de fuga não reproduz integralmente seu alcance especial. |
| Line Bomb | Avalia linhas com caixotes ou adversários e tenta utilizar o ataque alternativo quando identifica utilidade e uma rota de fuga aproximada. |
| Remote Control | Avalia a bomba própria mais antiga, a presença de adversários/caixotes e a segurança estimada do bot antes de detonar. |
| Bomb Kick | Coleta o item e pode se beneficiar da mecânica nativa de contato; ainda não possui planejamento dedicado de chutes. |

### Remote Control

A IA tenta detonar a bomba quando estima que está fora da área de explosão e encontra uma destas condições:

- Adversário na área prevista, com bomba de pelo menos 1,05 s de idade.
- Caixotes na área prevista, sem adversários, após pelo menos 2 s.
- Bomba com idade de pelo menos 5,8 s, como tentativa de evitar que permaneça indefinidamente na arena.

Se o bot ainda estiver em perigo, a detonação pode ser adiada. A avaliação é feita periodicamente e o efeito final depende da lógica de `PlayerAltFire` do gamemode.

### Line Bomb

O bot procura uma direção útil e tenta utilizar a habilidade quando não possui bombas próprias na arena, respeitando um intervalo superior a 4 s desde a última ação especial registrada. A análise de segurança utiliza a simulação de uma bomba normal, não de toda a sequência de bombas.

## Personalização dos bots

### Nomes aleatórios

A lista padrão contém 24 nomes inspirados em Bleach:

```text
Ichigo, Rukia, Renji, Urahara, Yoruichi, Byakuya, Hitsugaya, Kenpachi,
Orihime, Chad, Uryu, Rangiku, Ikkaku, Yumichika, Soi Fon, Shinji,
Kyoraku, Ukitake, Mayuri, Nemu, Komamura, Grimmjow, Nelliel, Ulquiorra
```

A lista é embaralhada quando novos bots são adicionados. O código procura evitar nomes já utilizados pelos bots ativos, comparando os nomes sem distinção de maiúsculas e minúsculas. Se os nomes livres se esgotarem, usa sufixos numéricos, como `Ichigo 2 [BOT]`.

Para personalizar:

```text
mb_ai_names "UDK,Ichigo,Rukia,Grimmjow,Ulquiorra"
```

Use nomes distintos na lista, separados por vírgulas. O sufixo `[BOT]` é acrescentado automaticamente. Se a lista estiver vazia, o nome de reserva é `MelonBot`. Alterar a lista afeta apenas os bots criados posteriormente; para renomear todos, remova-os e adicione-os de novo.

### Mensagens automáticas de vitória

Quando o vencedor da rodada é um bot, a extensão pode enviar uma mensagem aleatória no chat, com um atraso de aproximadamente 0,8 a 1,8 s:

- Boa sorte na proxima!
- Achei facil!
- Foi uma boa partida!
- Quase me pegou!
- Treine mais um pouco!
- Essa foi minha!
- Nos vemos na proxima rodada!
- GG!

A v1.0.2 controla o envio por identificador de rodada e cancela timers pendentes ao iniciar outra rodada. Isso evita múltiplos agendamentos pelo próprio addon; eventuais duplicações do gamemode precisam ser investigadas separadamente.

```text
mb_ai_win_chat 1
mb_ai_win_chat 0
```

Use `1` para ativar ou `0` para desativar novos agendamentos de mensagens.

## Votação automática de mapas

Quando o Melonbomber abre sua votação, os bots podem participar automaticamente usando os mapas registrados pelo próprio gamemode.

| Modo | Comando | Comportamento |
| --- | --- | --- |
| Desativado | `mb_ai_vote_mode 0` | Não agenda novos votos automáticos. |
| Aleatório | `mb_ai_vote_mode 1` | Escolhe um mapa aleatoriamente. |
| Diversificado | `mb_ai_vote_mode 2` | Prefere mapas com menos votos registrados no momento da escolha, sorteando entre empates. |

O modo diversificado procura variar as escolhas, mas não garante um voto diferente por bot: as escolhas são calculadas ao abrir a sessão, antes do envio dos votos agendados.

```text
mb_ai_vote_mode 2
mb_ai_vote_delay 2.5
```

Além do atraso base, o código aplica pequenas variações e escalonamento entre os bots. Votos pendentes de uma sessão encerrada são invalidados. Alterações de modo durante uma votação já aberta não cancelam necessariamente os timers anteriormente agendados; configure antes da abertura da votação.

## Estrutura do projeto

```text
melonbomber_ai_v1_0_2/
├── addon.json
├── README.md
└── lua/
    ├── autorun/
    │   └── server/
    │       └── melonbomber_ai.lua
    └── melonbomber_ai/
        ├── core.lua
        ├── state.lua
        ├── navigation.lua
        ├── strategy.lua
        ├── powers.lua
        ├── movement.lua
        ├── rounds.lua
        ├── bots.lua
        ├── voting.lua
        └── settings.lua
```

| Arquivo | Responsabilidade |
| --- | --- |
| `addon.json` | Metadados do addon para o Garry's Mod. |
| `autorun/server/melonbomber_ai.lua` | Inicializa o namespace `MBAI` e inclui os módulos em ordem. |
| `core.lua` | ConVars, direções da grade, utilidades, confirmação de rodada ativa e debug. |
| `state.lua` | Memória individual, histórico, estados de fuga e reset de objetivos. |
| `navigation.lua` | Leitura da grade, BFS, mapa de perigo, distância, oscilação e contexto da rodada. |
| `strategy.lua` | Avaliação de utilidade, coleta de poderes, seleção de alvos e aprovação de bombas. |
| `powers.lua` | Detecção de upgrades, avaliação de bombas próprias, Remote Control e Line Bomb. |
| `movement.lua` | Execução do movimento, fuga, replanejamento, watchdogs e integração das decisões. |
| `rounds.lua` | Hooks de rodada, mensagens de vitória e substituição de `GAMEMODE.BotMove`. |
| `bots.lua` | Criação/remoção de bots, permissões, nomes e embaralhamento. |
| `voting.lua` | Seleção de mapas, votos automáticos e controle de sessões de votação. |
| `settings.lua` | Callbacks de configuração, mensagens de confirmação, status e reset manual. |

O carregador executa os módulos na ordem listada na árvore. As funções compartilhadas ficam em `MBAI`, enquanto os dados individuais usam campos `MBAI_*` nas entidades dos bots. A lógica é executada no servidor; não há interface gráfica própria ou banco de dados externo.

Para facilitar a manutenção, preserve a ordem de carregamento e verifique referências entre módulos antes de mover funções ou variáveis. A arquitetura modular organiza o código, mas não isola completamente falhas de execução entre componentes.

## Diagnóstico e solução de problemas

### Bots não aparecem ou não se movem

1. Confira se a partida é multijogador e possui vagas livres.
2. Certifique-se de que existe apenas uma versão do addon na pasta `addons`.
3. Verifique se a IA está ativada e consulte o status:

```text
mb_ai_enabled 1
mb_ai_debug 1
mb_ai_status
```

O console deve mostrar, na inicialização:

```text
[Melonbomber AI] IA v1.0.2 instalada no Melonbomber.
```

O status exibe a ativação, dificuldade e quantidade de bots. A apresentação pode variar entre o console do servidor e a execução como jogador.

Os bots só executam a IA de movimentação quando estão vivos, participando da rodada, descongelados e o gamemode está no estado de partida ativa. Não é esperado que se movam durante toda a espera entre rodadas.

Se um bot estiver preso a um objetivo, tente:

```text
mb_ai_reset
```

### Interpretação das mensagens de debug

| Mensagem / trecho | Significado |
| --- | --- |
| `fase=EXPANDIR` | Bot está priorizando abertura da arena e desenvolvimento. |
| `poder detectado` | Um item foi escolhido como objetivo de coleta. |
| `bomba aprovada` | A análise de utilidade e fuga aceitou uma bomba normal. |
| `cancelou bomba sem rota de fuga` | O bot rejeitou uma ação considerada insegura. |
| `perigo detectado; fuga travada` | Início de uma estratégia de fuga. |
| `oscilacao detectada` | O histórico indicou vai-e-volta; o bot tentará outra rota. |
| `rota de fuga invalidada` | Um obstáculo ou bloqueio temporário invalidou o caminho. |
| `area segura confirmada` | O estado de fuga foi encerrado após avaliação de segurança. |
| `ALERTA: 5s sem colocar bomba` | Mecanismo de recuperação estratégica. |
| `busca reiniciada` | O bot está descartando e recalculando objetivos. |
| `votou no mapa` | Envio de voto automático. |

Essas mensagens são informativas. Se repetirem excessivamente sem progresso, podem indicar uma limitação de navegação, mas não equivalem a uma exceção Lua.

Para desativar o debug em partidas comuns:

```text
mb_ai_debug 0
```

### Erros do próprio gamemode

Durante testes do Melonbomber, foram observados erros como:

```text
sv_killfeed.lua: Tried to use a NULL CTakeDamageInfo!
Warning! A net message (kill_feed_add) is already started!
```

Também houve relatos de inclusão ausente de `sv_ragdoll.lua` na variante FIXED. Esses problemas apontam para arquivos do gamemode, não para os módulos do addon, embora possam ser acionados por eventos de jogo envolvendo bots. A v1.0.2 não modifica nem corrige esses arquivos.

Erros que citam `addons/melonbomber_ai_.../lua/melonbomber_ai/` devem ser analisados com a pilha completa e a versão instalada. Em particular, falhas de `powers.lua` e de `voteSession` observadas nas versões modulares iniciais receberam correções nas v1.0.1 e v1.0.2.

## Limitações conhecidas

- A previsão de explosões é aproximada, incluindo reações em cadeia, bombas remotas, alcance especial e perfuração.
- Line Bomb não possui simulação completa da sequência de explosões; Bomb Kick ainda não tem estratégia específica.
- Podem ocorrer oscilações residuais, bloqueios temporários de rotas úteis e insistência em alvos próximos a cantos.
- A coleta pode escolher itens com pontuação nula ou negativa quando não encontra uma alternativa melhor.
- O nível difícil pode abandonar um ataque para coletar poderes ou devido à recuperação de objetivos.
- A IA não é invencível e pode ser derrotada por bombas, obstáculos, adversários ou blocos mortais da arena.
- `mb_bot_fill` possui a ressalva descrita na seção de comandos; a lista personalizada de nomes deve evitar entradas repetidas.
- O carregador contém a constante interna `MBAI.VERSION = "1.0.1"`, apesar de o manifesto e as mensagens de status identificarem a v1.0.2. Trata-se de uma inconsistência de metadados da versão distribuída.
- Compatibilidade com outras variantes, servidores dedicados e combinações de addons precisa ser testada separadamente.

## Histórico de desenvolvimento

Resumo das etapas do projeto, não um changelog exaustivo de todos os commits.

| Versão / etapa | Principais mudanças |
| --- | --- |
| Beta 0.1 | Base de movimentação, busca de objetivos, bombas, fuga e comandos iniciais. |
| Beta 0.2–0.4 | Refinamentos e testes da implementação inicial. |
| Beta 0.5–0.6 | Controle de rodada ativa, recuperação de travamentos e watchdog de atividade ofensiva. |
| Beta 0.7–0.8 | Alvos estáticos de caixotes e coleta ativa de poderes. |
| Beta 0.9–0.10 | Uso de Remote Control e Line Bomb, prioridades dinâmicas e melhorias de fuga. |
| Beta 0.11 | Fuga rígida, destinos persistentes e tentativa de evitar movimentos de retorno. |
| Beta 0.12 | Nomes aleatórios ampliados, nível difícil mais agressivo e mensagens de vitória. |
| v1.0 | Organização modular do código. |
| v1.0.1 | Correção de sintaxe em `powers.lua` e proteção na chamada de poderes especiais. |
| **v1.0.2** | Estado de votação inicializado, invalidação de timers antigos, proteção de mensagens de vitória por rodada, detecção de oscilação durante fugas e redução de mensagens repetitivas no debug. |

A v1.0.2 consolida a base funcional observada nos testes locais. Ela não representa a eliminação de todas as limitações da IA ou dos erros do gamemode.

## Manutenção e contribuições

Para relatar problemas neste repositório, utilize as Issues e informe:

- Versão do addon e variante do Melonbomber.
- Mapa, quantidade de participantes e nível de dificuldade.
- Passos para reproduzir o problema e comportamento esperado.
- Trecho completo do erro Lua, incluindo arquivo, linha e pilha de chamadas, ou log de debug relevante.

Antes de publicar uma alteração, confira a sintaxe de todos os módulos, as funções compartilhadas no namespace `MBAI` e a ordem de inclusão. Teste pelo menos um duelo, uma partida com vários bots, o nível difícil, poderes especiais, encerramento de rodada e votação de mapas. Confirme também que os comandos existentes continuam funcionando.

Possíveis melhorias futuras incluem uma previsão temporal mais completa de explosões em cadeia, estratégias específicas para Bomb Kick, segurança de Line Bomb, refinamento de fugas em corredores e prioridades de combate. São possibilidades de evolução, não funcionalidades já implementadas.

## Créditos

- **UDK (Vinícius Oliveira Moraes)** — desenvolvimento, idealização e testes do Melonbomber AI Bots.
- **Mechanical Mind** — criador do gamemode original Melonbomber.
- Garry's Mod e os respectivos autores dos conteúdos utilizados.

Este projeto é uma extensão independente. Os direitos sobre o gamemode, o jogo e os personagens que inspiram os nomes dos bots pertencem aos respectivos titulares. O addon não inclui o gamemode original.

## Licença

O código próprio do **Melonbomber AI Bots** é disponibilizado sob a licença [MIT](LICENSE).

Copyright © 2026 MestreUDK.

É permitido utilizar, copiar, modificar, publicar e redistribuir o código licenciado, inclusive para fins comerciais, desde que sejam preservados o aviso de direitos autorais e o texto da licença em todas as cópias ou partes substanciais do código.

O código é fornecido no estado em que se encontra (*as is*), sem garantias, conforme os termos do arquivo [LICENSE](LICENSE).

Este projeto é uma extensão independente e não oficial para o gamemode [Melonbomber](https://github.com/MechanicalMind/melonbomber), originalmente desenvolvido por MechanicalMind.

A licença MIT deste repositório não se estende ao Garry's Mod, ao gamemode original ou a conteúdos de terceiros, que permanecem sujeitos aos seus respectivos direitos e condições de utilização.

---

**Melonbomber AI Bots — by UDK**
