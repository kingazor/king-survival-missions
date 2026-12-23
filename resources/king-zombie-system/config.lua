KZS = KZS or {}

KZS.Config = {
    Debug = false,
    MaxZombies = 12,
    SpawnInterval = 5000,
    MinDistance = 10.0,
    MaxDistance = 35.0,
    LeashDistance = 100.0,
    Models = {
        'u_m_y_zombie_01',
        'u_f_y_zombie_01',
        'u_m_o_zombie_01'
    },
    Common = {
        Health = 100
    },
    Special = {
        Health = 250,
        Armor = 50,
        Chance = 15
    },
    Boss = {
        Health = 1500,
        Armor = 200,
        Chance = 1
    },
    Horde = {
        Size = 8,
        Health = 150,
        Radius = 20.0
    }
}
