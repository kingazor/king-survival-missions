KSM.Ready = false

MySQL.ready(async function()
    KSMDB.Init()
    KSMCatalog.Seed()
    KSM.Ready = true
end)

RegisterNetEvent('ksm:requestPanel', function()
    local playerSource = source
    if not KSM.Ready then
        return
    end
    local ok, data = pcall(KSMMissions.GetPanelData, playerSource)
    if ok then
        TriggerClientEvent('ksm:panelData', playerSource, data)
    else
        KSMIntegrations.Notify(playerSource, tostring(data), 'error')
    end
end)

RegisterNetEvent('ksm:claim', function(data)
    local playerSource = source
    if not KSM.Ready then
        return
    end
    local ok, result, err = pcall(KSMMissions.Claim, playerSource, tonumber(data.assignmentId))
    if not ok then
        KSMIntegrations.Notify(playerSource, tostring(result), 'error')
    elseif not result then
        KSMIntegrations.Notify(playerSource, err or 'Não foi possível resgatar.', 'error')
    end
end)

RegisterCommand('ksmprogress', function(playerSource, args)
    if not KSMIntegrations.IsAdmin(playerSource) then
        return
    end
    local targetType = args[1]
    local amount = tonumber(args[2]) or 1
    local eventId = 'test:' .. os.time() .. ':' .. math.random(1000000)
    KSMMissions.Progress(playerSource, targetType, amount, eventId)
end, false, 'Adiciona progresso de missão para testes. Uso: ksmprogress <target> <amount>')

RegisterCommand('ksmrank', function(playerSource, args)
    if not KSMIntegrations.IsAdmin(playerSource) then
        return
    end
    local rank = math.max(1, math.min(8, tonumber(args[1]) or 1))
    local _, characterId = KSMIntegrations.GetIdentifiers(playerSource)
    KSMDB.Update('UPDATE ksm_profiles SET rank = ? WHERE character_id = ?', { rank, characterId })
    KSMMissions.ClearCache(playerSource)
    KSMIntegrations.Notify(playerSource, 'Rank definido para ' .. rank .. '.')
end, false, 'Define o rank de missões para testes.')

AddEventHandler('playerJoining', function()
    local playerSource = source
    SetTimeout(2000, function()
        if not KSM.Ready then
            return
        end
        local ok = pcall(KSMMissions.EnsurePlayer, playerSource)
        if ok then
            TriggerClientEvent('ksm:refresh', playerSource)
        end
    end)
end)

AddEventHandler('playerDropped', function()
    KSMMissions.ClearCache(source)
end)

exports('getPanelData', function(playerSource)
    return KSMMissions.GetPanelData(playerSource)
end)

exports('progress', function(playerSource, targetType, amount, eventId)
    return KSMMissions.Progress(playerSource, targetType, amount, eventId)
end)

exports('claim', function(playerSource, assignmentId)
    return KSMMissions.Claim(playerSource, assignmentId)
end)
