KSMAdmin = {}

local function Decode(row)
    if type(row.rewards) == 'string' then
        row.rewards = json.decode(row.rewards)
    end
    return row
end

local function Validate(data)
    data.cycle = tostring(data.cycle or '')
    data.category = tostring(data.category or '')
    data.targetType = tostring(data.targetType or '')
    if not KSM.Data.Cycles[data.cycle] then
        error('Ciclo inválido.')
    end
    if not KSM.Data.Categories[data.category] then
        error('Categoria inválida.')
    end
    if not KSM.Data.TargetTypes[data.targetType] then
        error('Tipo de alvo inválido.')
    end

    data.difficulty = math.max(1, math.min(5, tonumber(data.difficulty) or 1))
    data.minRank = math.max(1, math.min(8, tonumber(data.minRank) or 1))
    data.weight = math.max(1, tonumber(data.weight) or 100)
    data.targetValue = math.max(1, tonumber(data.targetValue) or 1)
    data.name = tostring(data.name or ''):gsub('^%s+', ''):gsub('%s+$', '')
    data.description = tostring(data.description or ''):gsub('^%s+', ''):gsub('%s+$', '')
    if data.name == '' then
        error('Informe o nome da missão.')
    end
    if data.description == '' then
        data.description = data.targetValue .. ' ' .. KSM.Data.TargetTypes[data.targetType] .. '.'
    end

    local rewards = data.rewards
    if type(rewards) == 'string' then
        local ok, decoded = pcall(json.decode, rewards)
        if not ok then
            error('JSON de recompensas inválido.')
        end
        rewards = decoded
    end
    if type(rewards) ~= 'table' then
        error('Recompensas inválidas.')
    end
    rewards.xp = math.max(0, tonumber(rewards.xp) or 0)
    rewards.ms = math.max(0, tonumber(rewards.ms) or 0)
    rewards.guaranteed = type(rewards.guaranteed) == 'table' and rewards.guaranteed or {}
    rewards.bonus = type(rewards.bonus) == 'table' and rewards.bonus or { chance = 0, rarity = 1 }
    rewards.bonus.chance = math.max(0, math.min(100, tonumber(rewards.bonus.chance) or 0))
    rewards.bonus.rarity = math.max(1, math.min(6, tonumber(rewards.bonus.rarity) or 1))

    return {
        id = tonumber(data.id),
        cycle = data.cycle,
        category = data.category,
        difficulty = data.difficulty,
        name = data.name,
        description = data.description,
        targetType = data.targetType,
        targetValue = data.targetValue,
        rewards = rewards,
        active = data.active and true or false,
        weight = data.weight,
        minRank = data.minRank
    }
end

function KSMAdmin.List()
    local rows = KSMDB.Query('SELECT * FROM ksm_missions ORDER BY cycle, difficulty, id')
    for _, row in ipairs(rows) do
        Decode(row)
        row.cycleName = KSM.Data.Cycles[row.cycle].name
        row.difficultyName = KSM.Data.Difficulties[row.difficulty].name
        row.categoryName = KSM.Data.Categories[row.category] and KSM.Data.Categories[row.category].name or row.category
        row.targetTypeName = KSM.Data.TargetTypes[row.target_type] or row.target_type
    end
    return {
        missions = rows,
        meta = {
            cycles = KSM.Data.Cycles,
            categories = KSM.Data.Categories,
            targetTypes = KSM.Data.TargetTypes,
            difficulties = KSM.Data.Difficulties,
            ranks = KSM.Data.Ranks
        }
    }
end

function KSMAdmin.Save(data)
    local mission = Validate(data)
    if mission.id then
        KSMDB.Update([[
            UPDATE ksm_missions
            SET cycle = ?, category = ?, difficulty = ?, name = ?, description = ?,
                target_type = ?, target_value = ?, rewards = ?, active = ?, weight = ?, min_rank = ?
            WHERE id = ?
        ]], {
            mission.cycle,
            mission.category,
            mission.difficulty,
            mission.name,
            mission.description,
            mission.targetType,
            mission.targetValue,
            json.encode(mission.rewards),
            mission.active and 1 or 0,
            mission.weight,
            mission.minRank,
            mission.id
        })
    else
        KSMDB.Insert([[
            INSERT INTO ksm_missions
                (cycle, category, difficulty, name, description, target_type, target_value, rewards, active, weight, min_rank)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
        ]], {
            mission.cycle,
            mission.category,
            mission.difficulty,
            mission.name,
            mission.description,
            mission.targetType,
            mission.targetValue,
            json.encode(mission.rewards),
            mission.active and 1 or 0,
            mission.weight,
            mission.minRank
        })
    end
end

function KSMAdmin.SetActive(missionId, active)
    KSMDB.Update('UPDATE ksm_missions SET active = ? WHERE id = ?', { active and 1 or 0, missionId })
end

RegisterNetEvent('ksm:requestAdmin', function()
    local playerSource = source
    if not KSMIntegrations.IsAdmin(playerSource) then
        return
    end
    TriggerClientEvent('ksm:adminData', playerSource, KSMAdmin.List())
end)

RegisterNetEvent('ksm:adminSave', function(data)
    local playerSource = source
    if not KSMIntegrations.IsAdmin(playerSource) then
        return
    end
    local ok, err = pcall(KSMAdmin.Save, data)
    if not ok then
        KSMIntegrations.Notify(playerSource, tostring(err), 'error')
        return
    end
    KSMIntegrations.Notify(playerSource, 'Missão salva.')
    TriggerClientEvent('ksm:adminData', playerSource, KSMAdmin.List())
end)

RegisterNetEvent('ksm:adminToggle', function(data)
    local playerSource = source
    if not KSMIntegrations.IsAdmin(playerSource) then
        return
    end
    KSMAdmin.SetActive(tonumber(data.id), data.active)
    TriggerClientEvent('ksm:adminData', playerSource, KSMAdmin.List())
end)
