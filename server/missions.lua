KSMMissions = {}

local Cache = {}

local function AddDays(value, days)
    return os.date('*t', os.time(value) + days * 86400)
end

local function DateString(value)
    return string.format('%04d-%02d-%02d', value.year, value.month, value.day)
end

local function CurrentPeriods()
    local now = os.date('*t')
    local resetHour = KSM.Config.ResetHour
    local dailyReset = { year = now.year, month = now.month, day = now.day, hour = resetHour, min = 0, sec = 0 }
    local dailyDate = now
    if os.time(now) < os.time(dailyReset) then
        dailyDate = AddDays(now, -1)
    end

    local daysSinceMonday = (now.wday - 2) % 7
    local monday = AddDays(now, -daysSinceMonday)
    local mondayReset = { year = monday.year, month = monday.month, day = monday.day, hour = resetHour, min = 0, sec = 0 }
    if os.time(now) < os.time(mondayReset) then
        monday = AddDays(monday, -7)
    end

    local monthStart = { year = now.year, month = now.month, day = 1, hour = resetHour, min = 0, sec = 0 }
    if os.time(now) < os.time(monthStart) then
        local previous = AddDays(monthStart, -1)
        monthStart = { year = previous.year, month = previous.month, day = 1, hour = resetHour, min = 0, sec = 0 }
    end

    return {
        daily = DateString(dailyDate),
        weekly = DateString(monday),
        monthly = string.format('%04d-%02d', monthStart.year, monthStart.month)
    }
end

local function DateToTime(value)
    local year, month, day = value:match('(%d+)-(%d+)-(%d+)')
    return os.time({
        year = tonumber(year),
        month = tonumber(month),
        day = tonumber(day),
        hour = 12,
        min = 0,
        sec = 0
    })
end

local function DaysBetween(later, earlier)
    return math.floor((DateToTime(later) - DateToTime(earlier)) / 86400 + 0.5)
end

local function EnsureAccount(accountId)
    KSMDB.Insert('INSERT IGNORE INTO ksm_accounts (account_id) VALUES (?)', { accountId })
end

local function EnsureProfile(accountId, characterId)
    KSMDB.Insert('INSERT IGNORE INTO ksm_profiles (character_id, account_id) VALUES (?, ?)', { characterId, accountId })
end

local function GetAccount(accountId)
    return KSMDB.Query('SELECT * FROM ksm_accounts WHERE account_id = ?', { accountId })[1]
end

local function GetProfile(characterId)
    return KSMDB.Query('SELECT * FROM ksm_profiles WHERE character_id = ?', { characterId })[1]
end

local function RefreshStreak(accountId, currentDaily)
    local account = GetAccount(accountId)
    if not account or not account.last_daily_completion then
        return
    end
    local difference = DaysBetween(currentDaily, account.last_daily_completion)
    if difference > KSM.Config.Streak.AllowedMisses + 1 and account.streak > 0 then
        KSMDB.Update('UPDATE ksm_accounts SET streak = 0 WHERE account_id = ?', { accountId })
    end
end

local function EnsureCycle(accountId, characterId, cycle, period, rank)
    local row = KSMDB.Query(
        'SELECT mission_ids FROM ksm_rolls WHERE account_id = ? AND cycle = ? AND period = ?',
        { accountId, cycle, period }
    )[1]

    local missionIds
    if row then
        missionIds = json.decode(row.mission_ids)
    else
        missionIds = KSMCatalog.GetRandomMissions(cycle, KSM.Config.Slots[cycle], rank)
        KSMDB.Insert(
            'INSERT IGNORE INTO ksm_rolls (account_id, cycle, period, mission_ids) VALUES (?, ?, ?, ?)',
            { accountId, cycle, period, json.encode(missionIds) }
        )
    end

    for _, missionId in ipairs(missionIds) do
        KSMDB.Insert([[
            INSERT IGNORE INTO ksm_assignments
                (account_id, character_id, mission_id, cycle, period)
            VALUES (?, ?, ?, ?, ?)
        ]], { accountId, characterId, missionId, cycle, period })
    end
end

function KSMMissions.EnsurePlayer(playerSource)
    local accountId, characterId = KSMIntegrations.GetIdentifiers(playerSource)
    EnsureAccount(accountId)
    EnsureProfile(accountId, characterId)
    local profile = GetProfile(characterId)
    local periods = CurrentPeriods()
    RefreshStreak(accountId, periods.daily)
    for cycle, period in pairs(periods) do
        EnsureCycle(accountId, characterId, cycle, period, profile.rank)
    end
    local data = {
        accountId = accountId,
        characterId = characterId,
        profile = profile,
        periods = periods
    }
    Cache[playerSource] = { time = os.time(), data = data }
    return data
end

local function CachedPlayer(playerSource)
    local cached = Cache[playerSource]
    if cached and os.time() - cached.time < 30 then
        return cached.data
    end
    local data = KSMMissions.EnsurePlayer(playerSource)
    Cache[playerSource] = { time = os.time(), data = data }
    return data
end

local function DecodeRewards(row)
    if type(row.rewards) == 'string' then
        row.rewards = json.decode(row.rewards)
    end
    return row
end

function KSMMissions.GetPanelData(playerSource)
    local data = KSMMissions.EnsurePlayer(playerSource)
    local account = GetAccount(data.accountId)
    local rows = KSMDB.Query([[
        SELECT
            a.id AS assignment_id,
            a.progress,
            a.status,
            a.period AS assignment_period,
            m.id AS mission_id,
            m.cycle,
            m.category,
            m.difficulty,
            m.name,
            m.description,
            m.target_type,
            m.target_value,
            m.rewards,
            m.min_rank
        FROM ksm_assignments a
        INNER JOIN ksm_missions m ON m.id = a.mission_id
        WHERE a.character_id = ?
          AND (
              (a.cycle = 'daily' AND a.period = ?)
              OR (a.cycle = 'weekly' AND a.period = ?)
              OR (a.cycle = 'monthly' AND a.period = ?)
          )
        ORDER BY a.cycle, a.id
    ]], { data.characterId, data.periods.daily, data.periods.weekly, data.periods.monthly })

    local cycles = { daily = {}, weekly = {}, monthly = {} }
    for _, row in ipairs(rows) do
        DecodeRewards(row)
        table.insert(cycles[row.cycle], {
            assignmentId = row.assignment_id,
            missionId = row.mission_id,
            cycle = row.cycle,
            period = row.assignment_period,
            name = row.name,
            description = row.description,
            category = row.category,
            categoryName = KSM.Data.Categories[row.category] and KSM.Data.Categories[row.category].name or row.category,
            difficulty = row.difficulty,
            difficultyName = KSM.Data.Difficulties[row.difficulty].name,
            targetType = row.target_type,
            targetTypeName = KSM.Data.TargetTypes[row.target_type] or row.target_type,
            targetValue = row.target_value,
            progress = row.progress,
            status = row.status,
            minRank = row.min_rank,
            locked = data.profile.rank < row.min_rank,
            canClaim = row.status == 'completed' and data.profile.rank >= row.min_rank,
            rewards = row.rewards
        })
    end

    local titles = {}
    if data.profile.titles then
        titles = json.decode(data.profile.titles)
    end

    return {
        isAdmin = KSMIntegrations.IsAdmin(playerSource),
        profile = {
            rank = data.profile.rank,
            rankName = KSM.Data.Ranks[data.profile.rank] or KSM.Data.Ranks[1],
            xp = data.profile.xp,
            ms = data.profile.ms,
            streak = account.streak or 0,
            highestStreak = account.highest_streak or 0,
            titles = titles
        },
        periods = data.periods,
        cycles = cycles,
        config = {
            currency = KSM.Config.Currency.Code,
            resetHour = KSM.Config.ResetHour,
            caps = KSM.Config.Currency.Caps
        }
    }
end

function KSMMissions.Progress(playerSource, targetType, amount, eventId)
    amount = tonumber(amount) or 0
    if amount <= 0 then
        return false
    end

    local data = CachedPlayer(playerSource)
    if eventId then
        local inserted = KSMDB.Execute([[
            INSERT IGNORE INTO ksm_progress_events (event_id, character_id, target_type, amount)
            VALUES (?, ?, ?, ?)
        ]], { tostring(eventId), data.characterId, targetType, amount })
        if inserted == 0 then
            return false
        end
    end

    local rows = KSMDB.Query([[
        SELECT a.id, a.progress, m.target_value
        FROM ksm_assignments a
        INNER JOIN ksm_missions m ON m.id = a.mission_id
        WHERE a.character_id = ?
          AND m.target_type = ?
          AND a.status = 'active'
          AND (
              (a.cycle = 'daily' AND a.period = ?)
              OR (a.cycle = 'weekly' AND a.period = ?)
              OR (a.cycle = 'monthly' AND a.period = ?)
          )
    ]], { data.characterId, targetType, data.periods.daily, data.periods.weekly, data.periods.monthly })

    local completed = false
    for _, row in ipairs(rows) do
        local progress = row.progress + amount
        local status = progress >= row.target_value and 'completed' or 'active'
        local completedAt = status == 'completed' and os.date('%Y-%m-%d %H:%M:%S') or nil
        KSMDB.Update([[
            UPDATE ksm_assignments
            SET progress = ?, status = ?, completed_at = ?
            WHERE id = ? AND status = 'active'
        ]], { progress, status, completedAt, row.id })
        if status == 'completed' then
            completed = true
        end
    end

    if completed then
        KSMIntegrations.Notify(playerSource, 'Missão concluída! Abra o painel para resgatar.')
        TriggerClientEvent('ksm:refresh', playerSource)
    end
    return #rows > 0
end

function KSMMissions.UpdateRank(playerSource, characterId)
    local profile = GetProfile(characterId)
    local rank = 1
    for level, threshold in pairs(KSM.Config.RankThresholds) do
        if profile.xp >= threshold and level > rank then
            rank = level
        end
    end
    if rank > profile.rank then
        KSMDB.Update('UPDATE ksm_profiles SET rank = ? WHERE character_id = ?', { rank, characterId })
        KSMIntegrations.Notify(playerSource, 'Novo rank de missões: ' .. (KSM.Data.Ranks[rank] or rank) .. '.')
    end
end

function KSMMissions.Claim(playerSource, assignmentId)
    local data = KSMMissions.EnsurePlayer(playerSource)
    local row = KSMDB.Query([[
        SELECT
            a.id AS assignment_id,
            a.cycle,
            a.period,
            a.status,
            m.id AS mission_id,
            m.rewards,
            m.min_rank
        FROM ksm_assignments a
        INNER JOIN ksm_missions m ON m.id = a.mission_id
        WHERE a.id = ? AND a.character_id = ?
          AND (
              (a.cycle = 'daily' AND a.period = ?)
              OR (a.cycle = 'weekly' AND a.period = ?)
              OR (a.cycle = 'monthly' AND a.period = ?)
          )
    ]], { assignmentId, data.characterId, data.periods.daily, data.periods.weekly, data.periods.monthly })[1]

    if not row then
        return false, 'Missão não encontrada.'
    end
    if row.status ~= 'completed' then
        return false, 'Missão ainda não concluída.'
    end
    if data.profile.rank < row.min_rank then
        return false, 'Rank insuficiente para resgatar.'
    end

    local affected = KSMDB.Update([[
        UPDATE ksm_assignments
        SET status = 'claimed', claimed_at = NOW()
        WHERE id = ? AND character_id = ? AND status = 'completed' AND claimed_at IS NULL
    ]], { assignmentId, data.characterId })
    if affected == 0 then
        return false, 'Recompensa já resgatada.'
    end

    DecodeRewards(row)
    local assignment = { id = row.assignment_id, cycle = row.cycle, period = row.period }
    local mission = { id = row.mission_id, rewards = row.rewards }
    local result, err = KSMRewards.Grant(playerSource, data.accountId, data.characterId, assignment, mission)
    if not result then
        KSMDB.Update(
            "UPDATE ksm_assignments SET status = 'completed', claimed_at = NULL WHERE id = ?",
            { assignmentId }
        )
        KSMIntegrations.Notify(playerSource, err or 'Falha ao resgatar recompensa.')
        return false, err
    end

    if row.cycle == 'daily' then
        local account = GetAccount(data.accountId)
        local newStreak = account.streak + 1
        if account.last_daily_completion then
            local difference = DaysBetween(row.period, account.last_daily_completion)
            if difference == 0 then
                newStreak = account.streak
            elseif difference <= KSM.Config.Streak.AllowedMisses + 1 then
                newStreak = account.streak + 1
            else
                newStreak = 1
            end
        end
        if newStreak < 1 then
            newStreak = 1
        end
        KSMRewards.GrantStreak(playerSource, data.accountId, data.characterId, newStreak, account.highest_streak, result.xp)
        KSMDB.Update([[
            UPDATE ksm_accounts
            SET streak = ?, highest_streak = GREATEST(highest_streak, ?), last_daily_completion = ?
            WHERE account_id = ?
        ]], { newStreak, math.max(newStreak, account.highest_streak), row.period, data.accountId })
        KSMMissions.Progress(
            playerSource,
            'daily_completions',
            1,
            'daily-day:' .. data.characterId .. ':' .. row.period
        )
    end

    KSMMissions.UpdateRank(playerSource, data.characterId)
    Cache[playerSource] = nil
    TriggerClientEvent('ksm:refresh', playerSource)
    return true, result
end

function KSMMissions.ClearCache(playerSource)
    Cache[playerSource] = nil
end
