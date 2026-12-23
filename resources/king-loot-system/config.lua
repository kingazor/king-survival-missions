KLS = KLS or {}

KLS.Config = {
    Debug = false,
    InteractionDistance = 2.0,
    OpenDuration = 2000,
    RareFrom = 'rare',
    LootPoints = {
        {
            id = 'legion_common',
            coords = { x = -205.0, y = -953.0, z = 30.0 },
            model = 'prop_money_bag_01',
            tier = 'common'
        },
        {
            id = 'legion_uncommon',
            coords = { x = -210.0, y = -958.0, z = 30.0 },
            model = 'prop_ld_case_01',
            tier = 'uncommon'
        },
        {
            id = 'pillbox_rare',
            coords = { x = 150.0, y = -1040.0, z = 29.0 },
            model = 'prop_crate_02a',
            tier = 'rare'
        },
        {
            id = 'sandy_epic',
            coords = { x = 1970.0, y = 3940.0, z = 31.0 },
            model = 'prop_box_wood_01a',
            tier = 'epic'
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
