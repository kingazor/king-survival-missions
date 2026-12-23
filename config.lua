KSM = KSM or {}

KSM.Config = {
    Debug = false,
    Command = "missions",
    AdminCommand = "ksmadmin",
    Keybind = "F7",
    ResetHour = 20,
    Slots = {
        daily = 3,
        weekly = 4,
        monthly = 3
    },
    Currency = {
        Code = "MS",
        Caps = {
            daily = 500,
            weekly = 3500,
            monthly = 20000
        }
    },
    Streak = {
        AllowedMisses = 1
    },
    RankThresholds = {
        [1] = 0,
        [2] = 1000,
        [3] = 3000,
        [4] = 7000,
        [5] = 15000,
        [6] = 30000,
        [7] = 60000,
        [8] = 100000
    },
    Integration = {
        QboxResource = "qbx_core",
        QbResource = "qb-core",
        OxInventoryResource = "ox_inventory",
        MmopgResource = "king-mmorpg",
        MmopgExport = "AddXP",
        ZombieResource = "king-zombie-system",
        LootResource = "king-loot-system"
    },
    Items = {
        Materials = {
            [1] = "wood",
            [2] = "steel",
            [3] = "components",
            [4] = "electronics",
            [5] = "gold",
            [6] = "diamond"
        },
        Boxes = {
            supply = {
                [2] = "sandwich",
                [3] = "tunalcan"
            },
            war = {
                [4] = "electronics",
                [5] = "gold"
            }
        }
    }
}
