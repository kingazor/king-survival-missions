local Open = false

local function OpenNUI(admin)
    Open = true
    SetNuiFocus(true, true)
    SendNUIMessage({ action = admin and 'openAdmin' or 'openPanel' })
end

local function CloseNUI()
    Open = false
    SetNuiFocus(false, false)
    SendNUIMessage({ action = 'close' })
end

RegisterCommand(KSM.Config.Command, function()
    if Open then
        CloseNUI()
    else
        OpenNUI(false)
    end
end, false)

RegisterKeyMapping(KSM.Config.Command, 'Abre o painel de missões de sobrevivência', 'keyboard', KSM.Config.Keybind)

RegisterCommand(KSM.Config.AdminCommand, function()
    OpenNUI(true)
end, false)

RegisterKeyMapping(KSM.Config.AdminCommand, 'Abre o painel administrativo de missões', 'keyboard', '')

RegisterNUICallback('KSM_Close', function(_, cb)
    CloseNUI()
    cb('ok')
end)

RegisterNUICallback('KSM_Claim', function(data, cb)
    TriggerServerEvent('ksm:claim', data)
    cb('ok')
end)

RegisterNUICallback('KSM_RequestPanel', function(_, cb)
    TriggerServerEvent('ksm:requestPanel')
    cb('ok')
end)

RegisterNUICallback('KSM_RequestAdmin', function(_, cb)
    TriggerServerEvent('ksm:requestAdmin')
    cb('ok')
end)

RegisterNUICallback('KSM_OpenAdmin', function(_, cb)
    OpenNUI(true)
    cb('ok')
end)

RegisterNUICallback('KSM_AdminSave', function(data, cb)
    TriggerServerEvent('ksm:adminSave', data)
    cb('ok')
end)

RegisterNUICallback('KSM_AdminToggle', function(data, cb)
    TriggerServerEvent('ksm:adminToggle', data)
    cb('ok')
end)

RegisterNetEvent('ksm:panelData', function(data)
    SendNUIMessage({ action = 'panelData', data = data })
end)

RegisterNetEvent('ksm:adminData', function(data)
    SendNUIMessage({ action = 'adminData', data = data })
    if not Open then
        OpenNUI(true)
    end
end)

RegisterNetEvent('ksm:openAdmin', function()
    OpenNUI(true)
end)

RegisterNetEvent('ksm:refresh', function()
    if Open then
        TriggerServerEvent('ksm:requestPanel')
    end
end)

RegisterNetEvent('ksm:notify', function(message, notifyType)
    if GetResourceState('qbx_core') == 'started' then
        TriggerEvent('qbx:client:Notify', message, notifyType or 'success', 4000)
    elseif GetResourceState('qb-core') == 'started' then
        TriggerEvent('QBCore:Notify', message, notifyType or 'success', 4000)
    end
end)

AddEventHandler('onResourceStop', function(resourceName)
    if resourceName == GetCurrentResourceName() then
        CloseNUI()
    end
end)
