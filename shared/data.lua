KSM = KSM or {}

KSM.Data = {
    Cycles = {
        daily = { name = "Diárias" },
        weekly = { name = "Semanais" },
        monthly = { name = "Mensais" }
    },
    Difficulties = {
        [1] = { name = "Fácil", minRank = 1 },
        [2] = { name = "Normal", minRank = 2 },
        [3] = { name = "Difícil", minRank = 3 },
        [4] = { name = "Extremo", minRank = 7 },
        [5] = { name = "Lendário", minRank = 8 }
    },
    Categories = {
        hunting = { name = "Caçada", target = "zombies" },
        gathering = { name = "Coleta", target = "resources" },
        looting = { name = "Saque", target = "loot" },
        crafting = { name = "Fabricação", target = "crafting" },
        exploration = { name = "Exploração", target = "pois" },
        events = { name = "Eventos", target = "events" },
        special = { name = "Zumbis especiais", target = "special_zombies" },
        advanced = { name = "Componentes avançados", target = "advanced_components" },
        rareLoot = { name = "Loot raro", target = "rare_loot" },
        bosses = { name = "Chefes PvE", target = "bosses" },
        hordes = { name = "Hordes", target = "hordes" },
        loyalty = { name = "Fidelidade", target = "daily_completions" }
    },
    TargetTypes = {
        zombies = "Zumbis eliminados",
        resources = "Recursos coletado",
        loot = "Pontos de loot abertos",
        crafting = "Itens fabricados",
        pois = "POIs explorados",
        events = "Eventos PvE concluídos",
        special_zombies = "Zumbis especiais eliminados",
        advanced_components = "Componentes avançados",
        rare_loot = "Loot raro encontrado",
        bosses = "Chefes PvE derrotados",
        hordes = "Hordas completadas",
        daily_completions = "Diárias concluídas"
    },
    Ranks = {
        [1] = "Novato",
        [2] = "Sobrevivente",
        [3] = "Explorador",
        [4] = "Caçador",
        [5] = "Veterano",
        [6] = "Exterminador",
        [7] = "Elite",
        [8] = "Lenda"
    },
    StreakRewards = {
        [3] = { type = "xp_percent", value = 5, label = "+5% XP" },
        [7] = { type = "item", item = "sandwich", quantity = 1, label = "Caixa incomum" },
        [14] = { type = "item", item = "tunalcan", quantity = 1, label = "Caixa rara" },
        [21] = { type = "xp_percent", value = 10, label = "+10% XP" },
        [30] = { type = "item", item = "electronics", quantity = 1, label = "Caixa épica" }
    },
    Targets = {
        daily = {
            [1] = { zombies = 20, resources = 30, loot = 3, crafting = 2, pois = 1 },
            [2] = { zombies = 40, resources = 60, loot = 6, crafting = 4, pois = 2 },
            [3] = { zombies = 70, resources = 100, loot = 10, crafting = 6, pois = 3, events = 1 }
        },
        weekly = {
            [1] = { zombies = 300, resources = 500, loot = 30, crafting = 20, pois = 5, events = 3 },
            [2] = { zombies = 600, resources = 1000, loot = 60, crafting = 40, pois = 10, events = 5 },
            [3] = { zombies = 1000, resources = 1500, loot = 100, crafting = 60, pois = 15, events = 8 }
        },
        monthly = {
            [3] = { special_zombies = 25, advanced_components = 25, rare_loot = 10, bosses = 2, hordes = 5, daily_completions = 20 },
            [4] = { special_zombies = 50, advanced_components = 50, rare_loot = 25, bosses = 3, hordes = 10, daily_completions = 35 },
            [5] = { special_zombies = 100, advanced_components = 100, rare_loot = 50, bosses = 5, hordes = 20, daily_completions = 45 }
        }
    },
    Rewards = {
        daily = {
            [1] = {
                xp = 100,
                ms = 100,
                guaranteed = {
                    { type = "materials", rarity = 1, quantity = 10 },
                    { type = "item", item = "water", quantity = 2 }
                },
                bonus = { chance = 5, rarity = 2 }
            },
            [2] = {
                xp = 150,
                ms = 150,
                guaranteed = {
                    { type = "materials", rarity = 2, quantity = 10 }
                },
                bonus = { chance = 10, rarity = 3 }
            },
            [3] = {
                xp = 200,
                ms = 200,
                guaranteed = {
                    { type = "materials", rarity = 3, quantity = 5 }
                },
                bonus = { chance = 5, rarity = 4 }
            }
        },
        weekly = {
            [1] = {
                xp = 500,
                ms = 500,
                guaranteed = {
                    { type = "box", box = "supply", rarity = 2 }
                },
                bonus = { chance = 10, rarity = 3 }
            },
            [2] = {
                xp = 750,
                ms = 750,
                guaranteed = {
                    { type = "box", box = "supply", rarity = 3 }
                },
                bonus = { chance = 15, rarity = 4 }
            },
            [3] = {
                xp = 1000,
                ms = 1000,
                guaranteed = {
                    { type = "box", box = "war", rarity = 4 }
                },
                bonus = { chance = 10, rarity = 5 }
            }
        },
        monthly = {
            [3] = {
                xp = 2500,
                ms = 2500,
                guaranteed = {
                    { type = "box", box = "war", rarity = 4 },
                    { type = "materials", rarity = 3, quantity = 5 }
                },
                bonus = { chance = 10, rarity = 5 }
            },
            [4] = {
                xp = 5000,
                ms = 5000,
                guaranteed = {
                    { type = "box", box = "war", rarity = 5 },
                    { type = "materials", rarity = 4, quantity = 10 }
                },
                bonus = { chance = 5, rarity = 6 }
            },
            [5] = {
                xp = 10000,
                ms = 10000,
                guaranteed = {
                    { type = "box", box = "war", rarity = 5 },
                    { type = "materials", rarity = 5, quantity = 1 },
                    { type = "title", value = "Lenda das Missões" }
                },
                bonus = { chance = 10, rarity = 6 }
            }
        }
    }
}
