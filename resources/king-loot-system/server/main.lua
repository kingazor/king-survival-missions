KLSServer = {}
KLSServer.Ready = false

local TierOrder = {
    common = 1,
    uncommon = 2,
    rare = 3,
    epic = 4
}

local function Distance(first, second)
    return math.sqrt(
        (first.x - second.x) ^ 2 +
        (first.y - second.y) ^ 2 +
        (first.z - second.z) ^ 2
    )
end

local function GetPoint(lootId)
    for _, point in ipairs(KLS.Config.LootPoints) do
        if point.id == lootId then
            return point
        end
    end
end

local function IsAdmin(playerSource)
    if type(IsPlayerAceAllowed) ~= 'function' then
        return false
    end
    return IsPlayerAceAllowed(playerSource, 'ksl.admin') or IsPlayerAceAllowed(playerSource, 'ksm.admin')
end

local function ReportProgress(playerSource, targetType, amount, eventId)
    if GetResourceState('king-survival-missions') ~= 'started' then
        return
    end
    local ok, err = pcall(function()
        return exports['king-survival-missions']:progress(playerSource, targetType, amount, eventId)
    end)
    if not ok and KLS.Config.Debug then
        print('[KLS] ' .. tostring(err))
    end
end

local function AddItem(playerSource, item, quantity)
    if GetResourceState('ox_inventory') == 'started' then
        local ok, added = pcall(function()
            return exports['ox_inventory']:AddItem(playerSource, item, quantity)
        end)
        if ok and added then
            return true
        end
    end

    if GetResourceState('qbx_core') == 'started' then
        local ok, player = pcall(function()
            return exports['qbx_core']:GetPlayer(playerSource)
        end)
        if ok and player and player.Functions and player.Functions.AddItem then
            local added = player.Functions.AddItem(item, quantity)
            if added then
                return true
            end
        end
    end
    return false
end

local function RemoveItem(playerSource, item, quantity)
    if GetResourceState('ox_inventory') == 'started' then
        local ok, removed = pcall(function()
            return exports['ox_inventory']:RemoveItem(playerSource, item, quantity)
        end)
        if ok and removed then
            return true
        end
    end

    if GetResourceState('qbx_core') == 'started' then
        local ok, player = pcall(function()
            return exports['qbx_core']:GetPlayer(playerSource)
        end)
        if ok and player and player.Functions and player.Functions.RemoveItem then
            local removed = player.Functions.RemoveItem(item, quantity)
            if removed then
                return true
            end
        end
    end
    return false
end

local function RollItems(tier)
    local config = KLS.Config.Tiers[tier]
    if not config then
        return nil
    end
    local items = {}
    for _, entry in ipairs(config.items) do
        if math.random(1, 100) <= entry.chance then
            table.insert(items, { item = entry.item, quantity = entry.quantity or 1 })
        end
    end
    if #items == 0 then
        local fallback = config.items[1]
        table.insert(items, { item = fallback.item, quantity = fallback.quantity or 1 })
    end
    return items
end

local function GiveItems(playerSource, items)
    local granted = {}
    for _, entry in ipairs(items) do
        if not AddItem(playerSource, entry.item, entry.quantity) then
            for _, saved in ipairs(granted) do
                RemoveItem(playerSource, saved.item, saved.quantity)
            end
            return nil, entry.item
        end
        table.insert(granted, entry)
    end
    return granted
end

local function Notify(playerSource, message, notifyType)
    if GetResourceState('qbx_core') == 'started' then
        local ok, player = pcall(function()
            return exports['qbx_core']:GetPlayer(playerSource)
        end)
        if ok and player and player.Functions and player.Functions.Notify then
            player.Functions.Notify(message, notifyType or 'success', 4000)
            return
        end
    end
    TriggerClientEvent('kls:notify', playerSource, message, notifyType or 'success')
end

MySQL.ready(async function()
    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS ksl_opened_loot (
            loot_id VARCHAR(64) NOT NULL PRIMARY KEY,
            opened_by VARCHAR(64) NULL,
            opened_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
        )
    ]])
    KLSServer.Ready = true
    local rows = MySQL.query.await('SELECT loot_id FROM ksl_opened_loot')
    for _, row in ipairs(rows) do
        TriggerClientEvent('kls:lootOpened', -1, row.loot_id)
    end
end)

RegisterNetEvent('kls:openLoot', function(data)
    local playerSource = source
    if not data or not data.lootId then
        return
    end
    local point = GetPoint(tostring(data.lootId))
    if not point then
        return
    end
    local playerCoords = GetEntityCoords(GetPlayerPed(playerSource))
    if Distance(playerCoords, point.coords) > KLS.Config.InteractionDistance + 2.0 then
        return
    end
    if data.coords and Distance(data.coords, point.coords) > 2.0 then
        return
    end

    local inserted = MySQL.execute.await(
        'INSERT IGNORE INTO ksl_opened_loot (loot_id, opened_by) VALUES (?, ?)',
        { point.id, tostring(playerSource) }
    )
    if inserted == 0 then
        TriggerClientEvent('kls:lootOpened', -1, point.id)
        return
    end

    local items = RollItems(point.tier)
    local granted, err = GiveItems(playerSource, items)
    if not granted then
        MySQL.update.await('DELETE FROM ksl_opened_loot WHERE loot_id = ?', { point.id })
        Notify(playerSource, 'Item indisponível: ' .. tostring(err), 'error')
        return
    end

    TriggerClientEvent('kls:lootOpened', -1, point.id)
    ReportProgress(playerSource, 'loot', 1, 'loot-open:' .. point.id)
    if TierOrder[point.tier] >= TierOrder[KLS.Config.RareFrom] then
        ReportProgress(playerSource, 'rare_loot', 1, 'loot-rare:' .. point.id)
    end

    local labels = {}
    for _, entry in ipairs(granted) do
        table.insert(labels, entry.quantity .. 'x ' .. entry.item)
    end
    Notify(playerSource, 'Loot aberto: ' .. table.concat(labels, ', '))
end)

RegisterCommand('kslreset', function(playerSource)
    if not IsAdmin(playerSource) then
        return
    end
    MySQL.query.await('DELETE FROM ksl_opened_loot')
    TriggerClientEvent('kls:resetLoot', -1)
end, false, 'Reseta todos os pontos de loot.')

RegisterNetEvent('kls:requestOpened', function()
    local playerSource = source
    if not KLSServer.Ready then
        return
    end
    local rows = MySQL.query.await('SELECT loot_id FROM ksl_opened_loot')
    local ids = {}
    for _, row in ipairs(rows) do
        table.insert(ids, row.loot_id)
    end
    TriggerClientEvent('kls:openedLoot', playerSource, ids)
end)

AddEventHandler('playerJoining', function()
    local playerSource = source
    SetTimeout(1500, function()
        if not KLSServer.Ready then
            return
        end
        local rows = MySQL.query.await('SELECT loot_id FROM ksl_opened_loot')
        local ids = {}
        for _, row in ipairs(rows) do
            table.insert(ids, row.loot_id)
        end
        TriggerClientEvent('kls:openedLoot', playerSource, ids)
    end)
end)

