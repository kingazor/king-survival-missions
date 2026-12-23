KSMIntegrations = {}

local function ResourceStarted(name)
    return name and GetResourceState(name) == 'started'
end

function KSMIntegrations.GetPlayer(playerSource)
    local integration = KSM.Config.Integration
    local ok, player = pcall(function()
        if ResourceStarted(integration.QboxResource) then
            return exports[integration.QboxResource]:GetPlayer(playerSource)
        end
        if ResourceStarted(integration.QbResource) then
            return exports[integration.QbResource]:GetPlayer(playerSource)
        end
    end)
    if ok then
        return player
    end
    return nil
end

function KSMIntegrations.GetIdentifiers(playerSource)
    local accountId
    for _, identifier in ipairs(GetPlayerIdentifiers(playerSource)) do
        if string.find(identifier, 'license:', 1, true) == 1 then
            accountId = string.sub(identifier, 9)
            break
        end
    end
    if not accountId then
        local identifiers = GetPlayerIdentifiers(playerSource)
        accountId = identifiers[1] or ('unknown:' .. tostring(playerSource))
    end

    local player = KSMIntegrations.GetPlayer(playerSource)
    local characterId
    if player and player.charinfo then
        local info = player.charinfo
        characterId = info.cid or info.charidentifier or info.characterIdentifier
        if not characterId then
            local name = info.name or 'Survivor'
            local lastname = info.lastname or ''
            characterId = accountId .. ':' .. name .. lastname
        end
    else
        characterId = accountId .. ':unknown'
    end

    return tostring(accountId), tostring(characterId), player
end

function KSMIntegrations.AddItem(playerSource, item, quantity)
    if not item or not quantity or quantity <= 0 then
        return false
    end

    local integration = KSM.Config.Integration
    if ResourceStarted(integration.OxInventoryResource) then
        local ok, added = pcall(function()
            return exports[integration.OxInventoryResource]:AddItem(playerSource, item, quantity)
        end)
        if ok and added then
            return true
        end
    end

    local player = KSMIntegrations.GetPlayer(playerSource)
    if player and player.Functions and player.Functions.AddItem then
        local ok, added = pcall(function()
            return player.Functions.AddItem(item, quantity)
        end)
        if ok and added then
            return true
        end
    end
    return false
end

function KSMIntegrations.RemoveItem(playerSource, item, quantity)
    if not item or not quantity or quantity <= 0 then
        return false
    end

    local integration = KSM.Config.Integration
    if ResourceStarted(integration.OxInventoryResource) then
        local ok, removed = pcall(function()
            return exports[integration.OxInventoryResource]:RemoveItem(playerSource, item, quantity)
        end)
        if ok and removed then
            return true
        end
    end

    local player = KSMIntegrations.GetPlayer(playerSource)
    if player and player.Functions and player.Functions.RemoveItem then
        local ok, removed = pcall(function()
            return player.Functions.RemoveItem(item, quantity)
        end)
        if ok and removed then
            return true
        end
    end
    return false
end

function KSMIntegrations.AddXP(playerSource, amount)
    local integration = KSM.Config.Integration
    if not ResourceStarted(integration.MmopgResource) then
        return false
    end
    local ok, result = pcall(function()
        return exports[integration.MmopgResource][integration.MmopgExport](playerSource, amount)
    end)
    return ok and result ~= false
end

function KSMIntegrations.Notify(playerSource, message, notifyType)
    local player = KSMIntegrations.GetPlayer(playerSource)
    if player and player.Functions and player.Functions.Notify then
        player.Functions.Notify(message, notifyType or 'success', 4000)
        return
    end
    TriggerClientEvent('ksm:notify', playerSource, message, notifyType or 'success')
end

function KSMIntegrations.IsAdmin(playerSource)
    if type(IsPlayerAceAllowed) ~= 'function' then
        return false
    end
    return IsPlayerAceAllowed(playerSource, 'ksm.admin') or IsPlayerAceAllowed(playerSource, 'command.ksmadmin')
end

function KSMIntegrations.Debug(message)
    if KSM.Config.Debug then
        print('[KSM] ' .. tostring(message))
    end
end
