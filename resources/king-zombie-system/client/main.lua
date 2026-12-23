local Peds = {}

local function PlayerCoords()
    return GetEntityCoords(PlayerPedId())
end

local function RandomCoords(radius)
    local origin = PlayerCoords()
    local angle = math.random() * math.pi * 2
    local minDistance = math.floor(KZS.Config.MinDistance)
    local maxDistance = math.floor(radius or KZS.Config.MaxDistance)
    if maxDistance <= minDistance then
        maxDistance = minDistance + 1
    end
    local distance = math.random(minDistance, maxDistance)
    return vector3(
        origin.x + math.cos(angle) * distance,
        origin.y + math.sin(angle) * distance,
        origin.z
    )
end

local function PickType()
    local roll = math.random(1, 100)
    if roll <= KZS.Config.Boss.Chance then
        return 'boss'
    end
    if roll <= KZS.Config.Boss.Chance + KZS.Config.Special.Chance then
        return 'special'
    end
    return 'common'
end

local function TypeConfig(zombieType)
    if zombieType == 'special' then
        return KZS.Config.Special
    end
    if zombieType == 'boss' then
        return KZS.Config.Boss
    end
    if zombieType == 'horde' then
        return KZS.Config.Horde
    end
    return KZS.Config.Common
end

local function SpawnPed(zombieType, hordeId, radius)
    local modelName = KZS.Config.Models[math.random(1, #KZS.Config.Models)]
    local modelHash = GetHashKey(modelName)
    RequestModel(modelHash)
    local attempts = 0
    while not HasModelLoaded(modelHash) and attempts < 40 do
        Wait(50)
        attempts = attempts + 1
    end
    if not HasModelLoaded(modelHash) then
        return nil
    end

    local coords = RandomCoords(radius)
    local playerPed = PlayerPedId()
    local ped = CreatePed(4, modelHash, coords.x, coords.y, coords.z, math.random(0, 360), true, true)
    if ped == 0 then
        return nil
    end

    local config = TypeConfig(zombieType)
    SetEntityAsMissionEntity(ped, true, true)
    SetEntityMaxHealth(ped, config.Health or 100)
    SetEntityHealth(ped, config.Health or 100)
    SetPedArmour(ped, config.Armor or 0)
    SetPedAsEnemy(ped, true)
    SetEntityInvincible(ped, false)
    TaskCombatPed(ped, playerPed)

    local netId = NetworkGetNetworkIdFromEntity(ped)
    local spawnId = string.format('%s:%s:%s', tostring(netId), tostring(os.time()), tostring(math.random(1000000)))
    local entry = {
        ped = ped,
        netId = netId,
        type = zombieType,
        hordeId = hordeId,
        spawnId = spawnId,
        reported = false
    }
    table.insert(Peds, entry)
    TriggerServerEvent('kzs:registerPed', {
        netId = netId,
        coords = { x = coords.x, y = coords.y, z = coords.z },
        type = zombieType,
        hordeId = hordeId,
        spawnId = spawnId
    })
    return entry
end

local function AbandonHorde(entry)
    if entry.hordeId and not entry.reported then
        entry.reported = true
        TriggerServerEvent('kzs:hordeFailed', { hordeId = entry.hordeId })
    end
end

local function ReportKill(entry)
    if entry.reported then
        return
    end
    entry.reported = true
    local coords = GetEntityCoords(entry.ped)
    TriggerServerEvent('kzs:pedKilled', {
        netId = entry.netId,
        coords = { x = coords.x, y = coords.y, z = coords.z },
        type = entry.type,
        hordeId = entry.hordeId,
        spawnId = entry.spawnId
    })
end

CreateThread(function()
    while true do
        Wait(KZS.Config.SpawnInterval)
        if #Peds < KZS.Config.MaxZombies and not IsEntityDead(PlayerPedId()) then
            SpawnPed(PickType())
        end
    end
end)

CreateThread(function()
    while true do
        Wait(1000)
        local playerCoords = PlayerCoords()
        for index = #Peds, 1, -1 do
            local entry = Peds[index]
            if not DoesEntityExist(entry.ped) then
                AbandonHorde(entry)
                table.remove(Peds, index)
            elseif IsEntityDead(entry.ped) then
                ReportKill(entry)
                DeleteEntity(entry.ped)
                table.remove(Peds, index)
            elseif #(GetEntityCoords(entry.ped) - playerCoords) > KZS.Config.LeashDistance then
                AbandonHorde(entry)
                DeleteEntity(entry.ped)
                table.remove(Peds, index)
            end
        end
    end
end)

RegisterNetEvent('kzs:spawnHorde', function()
    local hordeId = string.format('%s:%s', tostring(os.time()), tostring(math.random(1000000)))
    TriggerServerEvent('kzs:startHorde', {
        hordeId = hordeId,
        total = KZS.Config.Horde.Size
    })
    for _ = 1, KZS.Config.Horde.Size do
        local entry = SpawnPed('horde', hordeId, KZS.Config.Horde.Radius)
        if not entry then
            TriggerServerEvent('kzs:hordeFailed', { hordeId = hordeId })
        end
    end
end)

RegisterNetEvent('kzs:spawnBoss', function()
    SpawnPed('boss', nil, 15.0)
end)

AddEventHandler('onResourceStop', function(resourceName)
    if resourceName ~= GetCurrentResourceName() then
        return
    end
    for _, entry in ipairs(Peds) do
        if DoesEntityExist(entry.ped) then
            DeleteEntity(entry.ped)
        end
    end
end)
