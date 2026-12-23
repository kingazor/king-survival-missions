KLS = KLS or {}

KLS.Config = {
    Debug = false,
    InteractionDistance = 2.0,
    ScanRadius = 8.0,
    ScanInterval = 500,
    OpenDuration = 2000,
    RareFrom = 'rare',
    Lootables = {
        {
            label = 'Lixeira',
            tier = 'common',
            models = {
                'prop_trashcan_01a',
                'prop_trashcan_02a',
                'prop_trashcan_03a'
            }
        },
        {
            label = 'Saco de lixo',
            tier = 'common',
            models = {
                'prop_trashbag_01a',
                'prop_trashbag_02a'
            }
        },
        {
            label = 'Dumpster',
            tier = 'uncommon',
            models = {
                'prop_dumpster_01a'
            }
        },
        {
            label = 'Caixa',
            tier = 'uncommon',
            models = {
                'prop_box_wood_01a',
                'prop_crate_02a',
                'prop_ld_case_01',
                'prop_money_bag_01'
            }
        },
        {
            label = 'Caixa rara',
            tier = 'rare',
            models = {
                'prop_safebox_01'
            }
        }
    },
    Tiers = {
        common = {
            items = {
                { item = 'water', chance = 100, quantity = 1 },
                { item = 'sandwich', chance = 50, quantity = 1 },
                { item = 'wood', chance = 30, quantity = 5 }
            }
        },
        uncommon = {
            items = {
                { item = 'sandwich', chance = 100, quantity = 1 },
                { item = 'steel', chance = 60, quantity = 3 },
                { item = 'components', chance = 30, quantity = 2 }
            }
        },
        rare = {
            items = {
                { item = 'electronics', chance = 70, quantity = 1 },
                { item = 'gold', chance = 25, quantity = 1 },
                { item = 'diamond', chance = 5, quantity = 1 }
            }
        },
        epic = {
            items = {
                { item = 'electronics', chance = 100, quantity = 2 },
                { item = 'gold', chance = 80, quantity = 2 },
                { item = 'diamond', chance = 40, quantity = 1 }
            }
        }
    }
}

function KLS.MakeLootId(coords, modelHash)
    local x = math.floor(coords.x * 100 + 0.5)
    local y = math.floor(coords.y * 100 + 0.5)
    local z = math.floor(coords.z * 100 + 0.5)
    return string.format('pos:%d:%d:%d:%s', x, y, z, tostring(modelHash))
end
