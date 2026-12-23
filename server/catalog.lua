KSMCatalog = {}

local TargetCategories = {
    zombies = 'hunting',
    resources = 'gathering',
    loot = 'looting',
    crafting = 'crafting',
    pois = 'exploration',
    events = 'events',
    special_zombies = 'special',
    advanced_components = 'advanced',
    rare_loot = 'rareLoot',
    bosses = 'bosses',
    hordes = 'hordes',
    daily_completions = 'loyalty'
}

local Names = {
    daily = {
        zombies = 'Caçador de mortos',
        resources = 'Colecionador',
        loot = 'Saqueador',
        crafting = 'Mestre artesão',
        pois = 'Explorador',
        events = 'Sobrevivente de eventos'
    },
    weekly = {
        zombies = 'Exterminador',
        resources = 'Estoque de guerra',
        loot = 'O saqueador',
        crafting = 'Mestre artesão',
        pois = 'Pesquisador',
        events = 'Território hostil'
    },
    monthly = {
        special_zombies = 'Caçador de especiais',
        advanced_components = 'Reconstrução',
        rare_loot = 'Mestre do saque',
        bosses = 'Caçador de titãs',
        hordes = 'Senhor das hordas',
        daily_completions = 'Sobrevivente absoluto'
    }
}

local function Copy(value)
    if type(value) ~= 'table' then
        return value
    end
    local result = {}
    for key, item in pairs(value) do
        result[key] = Copy(item)
    end
    return result
end

local MinRanks = {
    daily = { [1] = 1, [2] = 1, [3] = 3 },
    weekly = { [1] = 1, [2] = 1, [3] = 5 },
    monthly = { [3] = 1, [4] = 7, [5] = 8 }
}

local function MinRank(cycle, difficulty)
    return MinRanks[cycle] and MinRanks[cycle][difficulty] or 1
end

function KSMCatalog.DefaultMissions()
    local missions = {}
    for cycle, difficulties in pairs(KSM.Data.Targets) do
        for difficulty, targets in pairs(difficulties) do
            for targetType, targetValue in pairs(targets) do
                local name = Names[cycle] and Names[cycle][targetType] or ('Missão ' .. targetType)
                table.insert(missions, {
                    cycle = cycle,
                    category = TargetCategories[targetType],
                    difficulty = difficulty,
                    name = name,
                    description = targetValue .. ' ' .. KSM.Data.TargetTypes[targetType] .. '.',
                    targetType = targetType,
                    targetValue = targetValue,
                    rewards = Copy(KSM.Data.Rewards[cycle][difficulty]),
                    minRank = MinRank(cycle, difficulty),
                    weight = 100
                })
            end
        end
    end
    return missions
end

function KSMCatalog.Seed()
    local count = KSMDB.Scalar('SELECT COUNT(*) FROM ksm_missions') or 0
    if count > 0 then
        return
    end
    for _, mission in ipairs(KSMCatalog.DefaultMissions()) do
        KSMDB.Insert([[
            INSERT INTO ksm_missions
                (cycle, category, difficulty, name, description, target_type, target_value, rewards, active, weight, min_rank)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?, 1, ?, ?)
        ]], {
            mission.cycle,
            mission.category,
            mission.difficulty,
            mission.name,
            mission.description,
            mission.targetType,
            mission.targetValue,
            json.encode(mission.rewards),
            mission.weight,
            mission.minRank
        })
    end
end

local function Decode(row)
    if type(row.rewards) == 'string' then
        row.rewards = json.decode(row.rewards)
    end
    return row
end

function KSMCatalog.GetById(missionId)
    local row = KSMDB.Query('SELECT * FROM ksm_missions WHERE id = ? LIMIT 1', { missionId })[1]
    if row then
        return Decode(row)
    end
end

function KSMCatalog.GetByIds(ids)
    if not ids or #ids == 0 then
        return {}
    end
    local placeholders = {}
    for _ in ipairs(ids) do
        table.insert(placeholders, '?')
    end
    local rows = KSMDB.Query('SELECT * FROM ksm_missions WHERE id IN (' .. table.concat(placeholders, ',') .. ')', ids)
    for _, row in ipairs(rows) do
        Decode(row)
    end
    return rows
end

local function DesiredDifficulties(cycle, count, rank)
    local desired = {}
    if cycle == 'daily' then
        table.insert(desired, 1)
        table.insert(desired, 2)
        while #desired < count do
            if rank >= 3 and math.random(1, 4) == 1 then
                table.insert(desired, 3)
            else
                table.insert(desired, math.random(1, 2))
            end
        end
    elseif cycle == 'weekly' then
        table.insert(desired, 1)
        table.insert(desired, 2)
        if rank >= 5 then
            table.insert(desired, 3)
        else
            table.insert(desired, 2)
        end
        while #desired < count do
            if rank >= 5 then
                table.insert(desired, math.random(1, 3))
            else
                table.insert(desired, math.random(1, 2))
            end
        end
    else
        local allowed = { 3 }
        if rank >= 7 then
            table.insert(allowed, 4)
        end
        if rank >= 8 then
            table.insert(allowed, 5)
        end
        for _, difficulty in ipairs(allowed) do
            if #desired < count then
                table.insert(desired, difficulty)
            end
        end
        while #desired < count do
            table.insert(desired, allowed[math.random(1, #allowed)])
        end
    end
    return desired
end

local function PickWeighted(list, used)
    local total = 0
    for _, mission in ipairs(list or {}) do
        if not used[mission.id] then
            total = total + (mission.weight or 100)
        end
    end
    if total == 0 then
        return nil
    end
    local roll = math.random(total)
    for _, mission in ipairs(list) do
        if not used[mission.id] then
            roll = roll - (mission.weight or 100)
            if roll <= 0 then
                return mission
            end
        end
    end
end

local function PickAny(groups, used)
    for _, list in pairs(groups) do
        local mission = PickWeighted(list, used)
        if mission then
            return mission
        end
    end
end

function KSMCatalog.GetRandomMissions(cycle, count, rank)
    local rows = KSMDB.Query('SELECT * FROM ksm_missions WHERE cycle = ? AND active = 1', { cycle })
    local groups = {}
    for _, row in ipairs(rows) do
        Decode(row)
        if row.min_rank <= rank then
            groups[row.difficulty] = groups[row.difficulty] or {}
            table.insert(groups[row.difficulty], row)
        end
    end

    local selected = {}
    local used = {}
    for _, difficulty in ipairs(DesiredDifficulties(cycle, count, rank)) do
        local mission = PickWeighted(groups[difficulty], used) or PickAny(groups, used)
        if mission then
            table.insert(selected, mission.id)
            used[mission.id] = true
        end
    end
    return selected
end
