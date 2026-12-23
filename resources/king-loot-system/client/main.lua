local LootModels = {}
for _, entry in ipairs(KLS.Config.Lootables) do
    for _, model in ipairs(entry.models) do
        LootModels[GetHashKey(model)] = {
            label = entry.label,
            tier = entry.tier,
            model = model
        }
    end
end

local Opened = {}
local Nearby = {}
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

local function RemoveNearby(lootId)
    for handle, entry in pairs(Nearby) do
        if entry.lootId == lootId then
            Nearby[handle] = nil
        end
    end
end

local function MarkOpened(lootId)
    Opened[lootId] = true
    RemoveNearby(lootId)
end

local function Scan()
    local playerCoords = GetEntityCoords(PlayerPedId())
    local found = {}
    for _, handle in ipairs(GetGamePool('CObject') or {}) do
        if DoesEntityExist(handle) then
            local modelHash = GetEntityModel(handle)
            local entry = LootModels[modelHash]
            if entry then
                local coords = GetEntityCoords(handle)
                if #(coords - playerCoords) <= KLS.Config.ScanRadius then
                    local lootId = KLS.MakeLootId(coords, modelHash)
                    if not Opened[lootId] then
                        found[handle] = {
                            handle = handle,
                            position = coords,
                            lootId = lootId,
                            label = entry.label,
                            model = entry.model
                        }
                    end
                end
            end
        end
    end
    Nearby = found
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
            if not DoesEntityExist(entry.handle) then
                Opening = false
                return
            end
            local currentCoords = GetEntityCoords(entry.handle)
            local distance = #(GetEntityCoords(PlayerPedId()) - currentCoords)
            if distance > KLS.Config.InteractionDistance + 1.0 then
                Opening = false
                return
            end
            local percent = math.floor((GetGameTimer() - startedAt) / KLS.Config.OpenDuration * 100)
            DrawText3D(currentCoords, 'Lootando... ' .. percent .. '%')
        end
        if Opening and DoesEntityExist(entry.handle) then
            Opening = false
            local coords = GetEntityCoords(entry.handle)
            TriggerServerEvent('kls:openLoot', {
                coords = { x = coords.x, y = coords.y, z = coords.z },
                model = entry.model
            })
        end
    end)
end

CreateThread(function()
    while true do
        Scan()
        Wait(KLS.Config.ScanInterval)
    end
end)

CreateThread(function()
    TriggerServerEvent('kls:requestOpened')
    while true do
        Wait(0)
        local playerCoords = GetEntityCoords(PlayerPedId())
        local nearest = nil
        local nearestDistance = KLS.Config.InteractionDistance
        for _, entry in pairs(Nearby) do
            if DoesEntityExist(entry.handle) then
                local distance = #(GetEntityCoords(entry.handle) - playerCoords)
                if distance <= nearestDistance then
                    nearest = entry
                    nearestDistance = distance
                end
            end
        end
        if nearest then
            DrawText3D(nearest.position, nearest.label .. ' — segure E para lootar')
            if IsControlJustPressed(0, 38) then
                StartOpening(nearest)
            end
        end
    end
end)

RegisterNetEvent('kls:openedLoot', function(ids)
    for _, lootId in ipairs(ids or {}) do
        MarkOpened(lootId)
    end
end)

RegisterNetEvent('kls:lootOpened', function(lootId)
    MarkOpened(lootId)
end)

RegisterNetEvent('kls:resetLoot', function()
    Opened = {}
    Nearby = {}
end)

RegisterNetEvent('kls:notify', function(message, notifyType)
    if GetResourceState('qbx_core') == 'started' then
        TriggerEvent('qbx:client:Notify', message, notifyType or 'success', 4000)
    elseif GetResourceState('qb-core') == 'started' then
        TriggerEvent('QBCore:Notify', message, notifyType or 'success', 4000)
    end
end)
