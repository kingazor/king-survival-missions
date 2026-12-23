KSMDB = {}

local statements = {
    [[CREATE TABLE IF NOT EXISTS ksm_accounts (
        account_id VARCHAR(64) NOT NULL PRIMARY KEY,
        streak INT NOT NULL DEFAULT 0,
        highest_streak INT NOT NULL DEFAULT 0,
        last_daily_completion DATE NULL,
        created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
        updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
    )]],
    [[CREATE TABLE IF NOT EXISTS ksm_profiles (
        character_id VARCHAR(64) NOT NULL PRIMARY KEY,
        account_id VARCHAR(64) NOT NULL,
        rank INT NOT NULL DEFAULT 1,
        xp BIGINT NOT NULL DEFAULT 0,
        ms INT NOT NULL DEFAULT 0,
        titles JSON NULL,
        created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
        updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
        INDEX idx_ksm_profiles_account (account_id)
    )]],
    [[CREATE TABLE IF NOT EXISTS ksm_rolls (
        account_id VARCHAR(64) NOT NULL,
        cycle ENUM('daily', 'weekly', 'monthly') NOT NULL,
        period VARCHAR(16) NOT NULL,
        mission_ids JSON NOT NULL,
        created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
        PRIMARY KEY (account_id, cycle, period)
    )]],
    [[CREATE TABLE IF NOT EXISTS ksm_missions (
        id INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
        cycle ENUM('daily', 'weekly', 'monthly') NOT NULL,
        category VARCHAR(32) NOT NULL,
        difficulty TINYINT NOT NULL,
        name VARCHAR(120) NOT NULL,
        description VARCHAR(255) NOT NULL,
        target_type VARCHAR(32) NOT NULL,
        target_value INT NOT NULL,
        rewards JSON NOT NULL,
        active TINYINT(1) NOT NULL DEFAULT 1,
        weight INT NOT NULL DEFAULT 100,
        min_rank TINYINT NOT NULL DEFAULT 1,
        created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
        updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
        INDEX idx_ksm_missions_catalog (cycle, active, difficulty)
    )]],
    [[CREATE TABLE IF NOT EXISTS ksm_assignments (
        id BIGINT NOT NULL AUTO_INCREMENT PRIMARY KEY,
        account_id VARCHAR(64) NOT NULL,
        character_id VARCHAR(64) NOT NULL,
        mission_id INT NOT NULL,
        cycle ENUM('daily', 'weekly', 'monthly') NOT NULL,
        period VARCHAR(16) NOT NULL,
        progress INT NOT NULL DEFAULT 0,
        status ENUM('active', 'completed', 'claimed') NOT NULL DEFAULT 'active',
        completed_at DATETIME NULL,
        claimed_at DATETIME NULL,
        created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
        updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
        UNIQUE KEY uq_ksm_assignment (character_id, mission_id, period),
        INDEX idx_ksm_assignments_player (character_id, cycle, period, status)
    )]],
    [[CREATE TABLE IF NOT EXISTS ksm_claim_history (
        id BIGINT NOT NULL AUTO_INCREMENT PRIMARY KEY,
        assignment_id BIGINT NOT NULL,
        account_id VARCHAR(64) NOT NULL,
        character_id VARCHAR(64) NOT NULL,
        mission_id INT NOT NULL,
        cycle ENUM('daily', 'weekly', 'monthly') NOT NULL,
        period VARCHAR(16) NOT NULL,
        xp INT NOT NULL DEFAULT 0,
        ms INT NOT NULL DEFAULT 0,
        bonus_rarity TINYINT NULL,
        rewards JSON NOT NULL,
        claimed_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
        INDEX idx_ksm_claim_history_player (character_id, claimed_at)
    )]],
    [[CREATE TABLE IF NOT EXISTS ksm_progress_events (
        event_id VARCHAR(128) NOT NULL PRIMARY KEY,
        character_id VARCHAR(64) NOT NULL,
        target_type VARCHAR(32) NOT NULL,
        amount INT NOT NULL,
        created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
        INDEX idx_ksm_progress_events_player (character_id, target_type)
    )]]
}

function KSMDB.Init()
    for _, statement in ipairs(statements) do
        MySQL.query.await(statement)
    end
end

function KSMDB.Query(sql, params)
    return MySQL.query.await(sql, params or {})
end

function KSMDB.Insert(sql, params)
    return MySQL.insert.await(sql, params or {})
end

function KSMDB.Update(sql, params)
    return MySQL.update.await(sql, params or {})
end

function KSMDB.Execute(sql, params)
    return MySQL.execute.await(sql, params or {})
end

function KSMDB.Scalar(sql, params)
    return MySQL.scalar.await(sql, params or {})
end
