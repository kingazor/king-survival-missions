KSMRewards = {}

local function ResolveItem(reward)
    if reward.type == 'item' then
        return reward.item
    end
    if reward.type == 'materials' then
        return KSM.Config.Items.Materials[reward.rarity]
    end
    if reward.type == 'box' then
        local boxes = KSM.Config.Items.Boxes[reward.box]
        return boxes and boxes[reward.rarity]
    end
end

local function RollbackItems(playerSource, items)
    for _, entry in ipairs(items or {}) do
        KSMIntegrations.RemoveItem(playerSource, entry.item, entry.quantity)
    end
end

local function GrantItems(playerSource, rewards)
    local granted = {}
    for _, reward in ipairs(rewards) do
        local item = ResolveItem(reward)
        if item then
            local quantity = reward.quantity or 1
            if not KSMIntegrations.AddItem(playerSource, item, quantity) then
                RollbackItems(playerSource, granted)
                return nil, 'Item indisponível: ' .. item
            end
            table.insert(granted, { item = item, quantity = quantity })
        end
    end
    return granted
end

local function AddTitles(characterId, titles)
    if #titles == 0 then
        return
    end
    local row = KSMDB.Query('SELECT titles FROM ksm_profiles WHERE character_id = ?', { characterId })[1]
    local current = {}
    if row and row.titles then
        current = json.decode(row.titles)
    end
    for _, title in ipairs(titles) do
        local exists = false
        for _, saved in ipairs(current) do
            if saved == title then
                exists = true
                break
            end
        end
        if not exists then
            table.insert(current, title)
        end
    end
    KSMDB.Update('UPDATE ksm_profiles SET titles = ? WHERE character_id = ?', { json.encode(current), characterId })
end

local function CapMS(accountId, cycle, period, amount)
    if amount <= 0 then
        return 0
    end
    local cap = KSM.Config.Currency.Caps[cycle] or amount
    local used = KSMDB.Scalar([[
        SELECT COALESCE(SUM(ms), 0)
        FROM ksm_claim_history
        WHERE account_id = ? AND cycle = ? AND period = ?
    ]], { accountId, cycle, period }) or 0
    return math.min(amount, math.max(cap - used, 0))
end

function KSMRewards.RollBonus(bonus)
    if not bonus or not bonus.chance or bonus.chance <= 0 then
        return nil
    end
    if math.random(1, 100) <= bonus.chance then
        return bonus.rarity
    end
end

function KSMRewards.Grant(playerSource, accountId, characterId, assignment, mission)
    local rewards = mission.rewards or {}
    local itemRewards = {}
    local titles = {}
    for _, reward in ipairs(rewards.guaranteed or {}) do
        if reward.type == 'title' then
            table.insert(titles, reward.value)
        else
            table.insert(itemRewards, reward)
        end
    end

    local bonusRarity = KSMRewards.RollBonus(rewards.bonus)
    local bonusReward
    if bonusRarity then
        bonusReward = { type = 'materials', rarity = bonusRarity, quantity = 1 }
        table.insert(itemRewards, bonusReward)
    end

    local granted, err = GrantItems(playerSource, itemRewards)
    if not granted then
        return nil, err
    end

    local xp = rewards.xp or 0
    local ms = CapMS(accountId, assignment.cycle, assignment.period, rewards.ms or 0)
    local ok, dbError = pcall(function()
        KSMDB.Update('UPDATE ksm_profiles SET ms = ms + ?, xp = xp + ? WHERE character_id = ?', { ms, xp, characterId })
        AddTitles(characterId, titles)
        KSMDB.Insert([[
            INSERT INTO ksm_claim_history
                (assignment_id, account_id, character_id, mission_id, cycle, period, xp, ms, bonus_rarity, rewards)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
        ]], {
            assignment.id,
            accountId,
            characterId,
            mission.id,
            assignment.cycle,
            assignment.period,
            xp,
            ms,
            bonusRarity,
            json.encode({ guaranteed = rewards.guaranteed or {}, bonus = bonusReward, items = granted })
        })
    end)

    if not ok then
        RollbackItems(playerSource, granted)
        KSMDB.Update('UPDATE ksm_profiles SET ms = GREATEST(ms - ?, 0), xp = GREATEST(xp - ?, 0) WHERE character_id = ?', { ms, xp, characterId })
        return nil, dbError
    end

    if xp > 0 then
        KSMIntegrations.AddXP(playerSource, xp)
    end
    KSMIntegrations.Notify(playerSource, 'Missão resgatada! +' .. xp .. ' XP e +' .. ms .. ' MS.')
    return { xp = xp, ms = ms, bonusRarity = bonusRarity, items = granted }
end

function KSMRewards.GrantStreak(playerSource, accountId, characterId, streak, highestStreak, baseXp)
    local reward = KSM.Data.StreakRewards[streak]
    if not reward or streak <= highestStreak then
        return nil
    end

    if reward.type == 'xp_percent' then
        local amount = math.floor((baseXp or 0) * reward.value / 100)
        if amount <= 0 then
            return nil
        end
        KSMDB.Update('UPDATE ksm_profiles SET xp = xp + ? WHERE character_id = ?', { amount, characterId })
        KSMIntegrations.AddXP(playerSource, amount)
    else
        if not KSMIntegrations.AddItem(playerSource, reward.item, reward.quantity or 1) then
            return nil
        end
    end

    KSMDB.Update('UPDATE ksm_accounts SET highest_streak = ? WHERE account_id = ?', { streak, accountId })
    KSMIntegrations.Notify(playerSource, 'Sequência de ' .. streak .. ' dias: ' .. reward.label .. '.')
    return reward.label
end
