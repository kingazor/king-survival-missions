KZSServer = {}

local Peds = {}
local Hordes = {}

local function Distance(first, second)
    return math.sqrt(
        (first.x - second.x) ^ 2 +
        (first.y - second.y) ^ 2 +
        (first.z - second.z) ^ 2
    )
end

local function ReportProgress(playerSource, targetType, amount, eventId)
    if GetResourceState('king-survival-missions') ~= 'started' then
        return
    end
    local ok, err = pcall(function()
        return exports['king-survival-missions']:progress(playerSource, targetType, amount, eventId)
    end)
    if not ok and KZS.Config.Debug then
        print('[KZS] ' .. tostring(err))
    end
end

local function IsAdmin(playerSource)
    if type(IsPlayerAceAllowed) ~= 'function' then
        return false
    end
    return IsPlayerAceAllowed(playerSource, 'ksz.admin') or IsPlayerAceAllowed(playerSource, 'ksm.admin')
end

RegisterNetEvent('kzs:startHorde', function(data)
    local playerSource = source
    if not IsAdmin(playerSource) or not data or not data.hordeId then
        return
    end
    local total = math.max(1, math.min(50, tonumber(data.total) or KZS.Config.Horde.Size))
    Hordes[tostring(data.hordeId)] = {
        owner = playerSource,
        remaining = total
    }
end)

RegisterNetEvent('kzs:registerPed', function(data)
    local playerSource = source
    if not data or not data.netId or not data.coords or not data.spawnId then
        return
    end
    Peds[tostring(data.netId)] = {
        owner = playerSource,
        coords = data.coords,
        type = data.type or 'common',
        spawnId = tostring(data.spawnId),
        hordeId = data.hordeId and tostring(data.hordeId) or nil
    }
end)

RegisterNetEvent('kzs:hordeFailed', function(data)
    local playerSource = source
    if not data or not data.hordeId then
        return
    end
    local hordeId = tostring(data.hordeId)
    local horde = Hordes[hordeId]
    if not horde or horde.owner ~= playerSource then
        return
    end
    horde.remaining = horde.remaining - 1
    if horde.remaining <= 0 then
        Hordes[hordeId] = nil
    end
end)

RegisterNetEvent('kzs:pedKilled', function(data)
    local playerSource = source
    if not data or not data.netId then
        return
    end
    local netId = tostring(data.netId)
    local ped = Peds[netId]
    if not ped or ped.owner ~= playerSource then
        return
    end
    if data.coords and Distance(data.coords, ped.coords) > 5.0 then
        return
    end
    local playerCoords = GetEntityCoords(GetPlayerPed(playerSource))
    if Distance(playerCoords, ped.coords) > KZS.Config.LeashDistance + 15.0 then
        return
    end

    Peds[netId] = nil
    local eventId = ped.spawnId
    ReportProgress(playerSource, 'zombies', 1, 'zombie-zombies:' .. eventId)
    if ped.type == 'special' then
        ReportProgress(playerSource, 'special_zombies', 1, 'zombie-special:' .. eventId)
    elseif ped.type == 'boss' then
        ReportProgress(playerSource, 'bosses', 1, 'zombie-boss:' .. eventId)
    end

    if ped.hordeId then
        local horde = Hordes[ped.hordeId]
        if horde and horde.owner == playerSource then
            horde.remaining = horde.remaining - 1
            if horde.remaining <= 0 then
                ReportProgress(playerSource, 'hordes', 1, 'zombie-horde:' .. ped.hordeId)
                Hordes[ped.hordeId] = nil
            end
        end
    end
end)

RegisterCommand('kszhorde', function(playerSource)
    if not IsAdmin(playerSource) then
        return
    end
    TriggerClientEvent('kzs:spawnHorde', playerSource)
end, false, 'Spawna uma horda de zumbis.')

RegisterCommand('kszboss', function(playerSource)
    if not IsAdmin(playerSource) then
        return
    end
    TriggerClientEvent('kzs:spawnBoss', playerSource)
end, false, 'Spawna um zumbi chefe.')

AddEventHandler('playerDropped', function()
    local playerSource = source
    for netId, ped in pairs(Peds) do
        if ped.owner == playerSource then
            Peds[netId] = nil
        end
    end
    for hordeId, horde in pairs(Hordes) do
        if horde.owner == playerSource then
            Hordes[hordeId] = nil
        end
    end
end)

exports('reportProgress', ReportProgress)
