# KING SURVIVAL MISSIONS

Recurso FiveM/Qbox para missões de sobrevivência zumbi com diárias, semanais, mensais, dificuldades, ranks, sequências e recompensas.

## Funcionalidades

- Painel NUI com Diárias, Semanais e Mensais.
- Catálogo inicial com 52 missões e sorteio por conta.
- Progresso individual por personagem.
- Recompensas de XP, MS, itens, materiais, caixas e títulos.
- Roll de bônus e tetos de MS por ciclo.
- Ranks de reputação baseados no XP de missões.
- Sequência diária tolerante a uma falta.
- Painel administrativo NUI para criar, editar, ativar e desativar missões.
- Histórico de resgates e proteção contra duplo resgate.
- Eventos de progresso com ID opcional para idempotência.

## Requisitos

- FiveM com Lua 5.4/CfxLua.
- Qbox ou QB-Core.
- oxmysql.
- ox_inventory ou inventário Qbox/QB-Core para entregar itens.
- KING MMORPG opcional para receber XP externamente.

## Instalação

1. Copie a resource para `resources/king-survival-missions`.
2. Garanta que `oxmysql` e `qbx_core` sejam iniciados antes dela no `server.cfg`.
3. Reinicie a resource.
4. As tabelas são criadas automaticamente. O esquema também está em `sql/schema.sql`.
5. Dê a permissão `ksm.admin` aos administradores:

```text
add_ace group admin ksm.admin allow
```

## Uso

- `F7` ou `/missions`: abre o painel do jogador.
- `/ksmadmin`: abre o painel administrativo para quem tem `ksm.admin`.
- `/ksmprogress <target> <amount>`: adiciona progresso para testes.
- `/ksmrank <1-8>`: define o rank para testes.

Tipos de alvo disponíveis:

```text
zombies
resources
loot
crafting
pois
events
special_zombies
advanced_components
rare_loot
bosses
hordes
daily_completions
```

## Integração com outros sistemas

Os sistemas KING ZOMBIE, KING LOOT e KING MMORPG podem chamar os exports abaixo. O ID do evento é opcional, mas recomendado para evitar contagem duplicada.

```lua
exports['king-survival-missions']:progress(playerSource, 'zombies', 1, 'zombie-kill-12345')
exports['king-survival-missions']:progress(playerSource, 'loot', 1, 'loot-open-12345')
exports['king-survival-missions']:progress(playerSource, 'bosses', 1, 'boss-kill-12345')
```

Outros exports:

```lua
local data = exports['king-survival-missions']:getPanelData(playerSource)
local ok, result = exports['king-survival-missions']:claim(playerSource, assignmentId)
```

O XP também é acumulado no perfil `ksm_profiles`. Se o export `AddXP` do KING MMORPG estiver disponível, o valor é enviado externamente; caso contrário, o XP continua registrado no perfil da resource.

## Configuração

Edite `config.lua` para ajustar:

- Horário de renovação.
- Quantidade de missões por ciclo.
- Tetos de MS.
- Itens usados para materiais e caixas.
- Limites de XP por rank.
- Recursos e exports das integrações.

As renovações usam o horário local do servidor: diário às 20h, semanal na segunda às 20h e mensal no dia 1 às 20h.

## Estrutura de recompensas

```json
{
  "xp": 500,
  "ms": 500,
  "guaranteed": [
    { "type": "box", "box": "supply", "rarity": 2 },
    { "type": "materials", "rarity": 3, "quantity": 5 },
    { "type": "title", "value": "Sobrevivente" }
  ],
  "bonus": { "chance": 10, "rarity": 4 }
}
```

Tipos garantidos aceitos: `item`, `materials`, `box` e `title`.

## Balanceamento

Os alvos e recompensas iniciais estão documentados em `docs/BALANCE.md`.

## Limitações desta versão

- A entrega de caixas como itens depende dos itens configurados no inventário do servidor.
- As integrações externas devem chamar o export `progress` no momento do evento no jogo.
- Testes em servidor FiveM real ainda são necessários antes de uso em produção.
