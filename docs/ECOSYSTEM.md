# KING SURVIVAL ECOSYSTEM

Este branch adiciona dois recursos independentes:

```text
resources/king-zombie-system
resources/king-loot-system
```

Eles se integram à KING SURVIVAL MISSIONS pelos exports de progresso. A resource de missões é opcional para o funcionamento básico de zumbis e loot.

## Requisitos

- FiveM com Lua 5.4/CfxLua.
- Qbox ou QB-Core.
- oxmysql para persistir os loots abertos.
- ox_inventory ou inventário Qbox para entregar itens.
- KING SURVIVAL MISSIONS para receber progresso de missões.

## Instalação

1. Copie `resources/king-zombie-system` e `resources/king-loot-system` para a pasta `resources` do servidor.
2. Garanta a ordem de inicialização no `server.cfg`:

```text
ensure oxmysql
ensure qbx_core
ensure king-survival-missions
ensure king-zombie-system
ensure king-loot-system
```

3. Ajuste os modelos em cada `config.lua`.
4. Reinicie os recursos.

## Comandos e permissões

- `/kszhorde`: spawna uma horda; requer `ksz.admin` ou `ksm.admin`.
- `/kszboss`: spawna um zumbi chefe; requer `ksz.admin` ou `ksm.admin`.
- `/kslreset`: reseta todos os loots abertos; requer `ksl.admin` ou `ksm.admin`.

Exemplo de permissão:

```text
add_ace group admin ksz.admin allow
add_ace group admin ksl.admin allow
```

## KING ZOMBIE SYSTEM

O recurso cria zumbis ao redor do jogador, com tipos comum, especial e chefe. Hordas são geradas por comando administrativo e só são concluídas quando todos os zumbis da horda são eliminados.

Configurações principais em `resources/king-zombie-system/config.lua`:

- Número máximo de zumbis.
- Intervalo e distância de spawn.
- Modelos de peds.
- Vida e armadura por tipo.
- Chance de zumbis especiais e chefes.
- Tamanho e vida das hordas.

## KING LOOT SYSTEM

O recurso não usa pontos fixos de loot. Ele escaneia objetos próximos e permite lootar lixeiras, sacos de lixo, dumpsters e caixas cujos modelos estão configurados em `Lootables`.

O jogador segura **E** próximo ao objeto para abrir. Cada objeto recebe um ID baseado na posição arredondada e no hash do modelo. Esse ID é persistido na tabela `ksl_opened_loot`, impedindo que o mesmo objeto seja lootado novamente.

Configurações principais em `resources/king-loot-system/config.lua`:

- Modelos, labels e tiers em `Lootables`.
- Itens, quantidades e chances por tier.
- Raio e intervalo da varredura.
- Distância de interação e duração da abertura.
- Tier a partir do qual o loot também conta como raro para as missões.

## Integração com missões

| Evento | Target | Event ID |
|---|---|---|
| Zumbi eliminado | `zombies` | `zombie-zombies:<spawnId>` |
| Zumbi especial eliminado | `special_zombies` | `zombie-special:<spawnId>` |
| Chefe eliminado | `bosses` | `zombie-boss:<spawnId>` |
| Horda concluída | `hordes` | `zombie-horde:<hordeId>` |
| Objeto lootado | `loot` | `loot-open:<lootId>` |
| Loot raro ou épico | `rare_loot` | `loot-rare:<lootId>` |

Os IDs são distintos por target para evitar que o sistema de idempotência das missões descarte eventos relacionados ao mesmo ato no jogo. No loot, `lootId` é dinámico e baseado no objeto.

## Limitações

- Os modelos de props/peds precisam existir no jogo e podem precisar ser ajustados.
- A detecção de loot depende de `GetGamePool('CObject')`; objetos que não forem retornados por essa pool não serão detectados.
- A validação de zumbis e loots é básica e deve ser reviada antes de uso competitivo.
- Testes em servidor FiveM real ainda são necessários.
