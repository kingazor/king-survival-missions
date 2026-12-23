local Props = {}
local Opened = {}
local Opening = false

local function DrawText3D(position, text)
    local onScreen, screenX, screenY = GetScreenCoordFromWorldCoord(position.x, position.y, position.z)
    if not onScreen then
        return
    end
    SetTextScale(0.35, 0.35)
    SetTextFont(4)
    SetTextProportional(1)
    SetTextColour(255, 255, 255, 255)
    SetTextEntryString(text)
    SetTextCentre(1)
    AddTextComponentString(text)
    DrawText(screenX, screenY)
end

local function DeleteProp(lootId)
    local entry = Props[lootId]
    if entry and DoesEntityExist(entry.handle) then
        DeleteEntity(entry.handle)
    end
    Props[lootId] = nil
end

local function CreateProp(point)
    if Opened[point.id] or Props[point.id] then
        return
    end
    local modelHash = GetHashKey(point.model)
    RequestModel(modelHash)
    local attempts = 0
    while not HasModelLoaded(modelHash) and attempts < 40 do
        Wait(50)
        attempts = attempts + 1
    end
    if not HasModelLoaded(modelHash) then
        return
    end
    local coords = point.coords
    local handle = CreateObject(modelHash, coords.x, coords.y, coords.z, true, true, false)
    if handle == 0 then
        return
    end
    SetEntityAsMissionEntity(handle, true, true)
    FreezeEntityPosition(handle, true)
    PlaceObjectOnGroundProperly(handle)
    Props[point.id] = {
        handle = handle,
        point = point,
        position = vector3(coords.x, coords.y, coords.z)
    }
end

local function CreateAllProps()
    for _, point in ipairs(KLS.Config.LootPoints) do
        CreateProp(point)
    end
end

local function StartOpening(entry)
    if Opening then
        return
    end
    Opening = true
    local startedAt = GetGameTimer()
    CreateThread(function()
        while Opening and GetGameTimer() - startedAt < KLS.Config.OpenDuration do
            Wait(0)
            if not IsControlPressed(0, 38) then
                Opening = false
                return
            end
            local distance = #(GetEntityCoords(PlayerPedId()) - entry.position)
            if distance > KLS.Config.InteractionDistance + 1.0 then
                Opening = false
                return
            end
            local percent = math.floor((GetGameTimer() - startedAt) / KLS.Config.OpenDuration * 100)
            DrawText3D(entry.position, 'Abrindo... ' .. percent .. '%')
        end
        if Opening then
            Opening = false
            TriggerServerEvent('kls:openLoot', {
                lootId = entry.point.id,
                coords = {
                    x = entry.position.x,
                    y = entry.position.y,
                    z = entry.position.z
                }
            })
        end
    end)
end

CreateThread(function()
    CreateAllProps()
    TriggerServerEvent('kls:requestOpened')
    while true do
        Wait(0)
        local playerCoords = GetEntityCoords(PlayerPedId())
        local nearest = nil
        local nearestDistance = KLS.Config.InteractionDistance
        for _, entry in pairs(Props) do
            if DoesEntityExist(entry.handle) then
                local distance = #(GetEntityCoords(entry.handle) - playerCoords)
                if distance <= nearestDistance then
                    nearest = entry
                    nearestDistance = distance
                end
            end
        end
        if nearest then
            DrawText3D(nearest.position, 'Segure E para abrir')
            if IsControlJustPressed(0, 38) then
                StartOpening(nearest)
            end
        end
    end
end)

RegisterNetEvent('kls:openedLoot', function(ids)
    for _, lootId in ipairs(ids or {}) do
        Opened[lootId] = true
        DeleteProp(lootId)
    end
end)

RegisterNetEvent('kls:lootOpened', function(lootId)
    Opened[lootId] = true
    DeleteProp(lootId)
end)

RegisterNetEvent('kls:resetLoot', function()
    Opened = {}
    CreateAllProps()
end)

RegisterNetEvent('kls:notify', function(message, notifyType)
    if GetResourceState('qbx_core') == 'started' then
        TriggerEvent('qbx:client:Notify', message, notifyType or 'success', 4000)
    elseif GetResourceState('qb-core') == 'started' then
        TriggerEvent('QBCore:Notify', message, notifyType or 'success', 4000)
    end
end)

AddEventHandler('onResourceStop', function(resourceName)
    if resourceName ~= GetCurrentResourceName() then
        return
    end
    for _, entry in pairs(Props) do
        if DoesEntityExist(entry.handle) then
            DeleteEntity(entry.handle)
        end
    end
end)
