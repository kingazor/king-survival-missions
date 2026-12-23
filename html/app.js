const state = {
    panel: null,
    admin: null,
    cycle: 'daily',
    metaReady: false
};

const byId = (id) => document.getElementById(id);

function callback(name, data = {}) {
    return fetch(`https://king-survival-missions/${name}`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json; charset=UTF-8' },
        body: JSON.stringify(data)
    }).catch(() => {});
}

function show(element) {
    element.classList.remove('hidden');
}

function hide(element) {
    element.classList.add('hidden');
}

function showPanel() {
    hide(byId('admin'));
    show(byId('app'));
}

function showAdmin() {
    hide(byId('app'));
    show(byId('admin'));
}

function rewardText(reward) {
    if (reward.type === 'item') {
        return `${reward.quantity || 1}x ${reward.item}`;
    }
    if (reward.type === 'materials') {
        return `${reward.quantity || 1}x material raridade ${reward.rarity}`;
    }
    if (reward.type === 'box') {
        return `Caixa ${reward.box} raridade ${reward.rarity}`;
    }
    if (reward.type === 'title') {
        return `Título: ${reward.value}`;
    }
    return reward.type;
}

function rewardsHtml(rewards) {
    const guaranteed = (rewards.guaranteed || []).map(rewardText).join(' • ');
    const bonus = rewards.bonus && rewards.bonus.chance > 0
        ? ` • Bônus ${rewards.bonus.chance}% raridade ${rewards.bonus.rarity}`
        : '';
    return `+${rewards.xp || 0} XP • +${rewards.ms || 0} MS${guaranteed ? ` • ${guaranteed}` : ''}${bonus}`;
}

function missionCard(mission) {
    const progress = Math.min(mission.progress, mission.targetValue);
    const percent = Math.min(100, Math.round((progress / mission.targetValue) * 100));
    const classes = ['card', `diff-${mission.difficulty}`];
    if (mission.status === 'claimed') classes.push('claimed');
    if (mission.locked) classes.push('locked');
    let button = '<button class="button" disabled>Em andamento</button>';
    if (mission.status === 'claimed') {
        button = '<button class="button" disabled>Resgatada</button>';
    } else if (mission.locked) {
        button = `<button class="button" disabled>Rank ${mission.minRank} necessário</button>`;
    } else if (mission.canClaim) {
        button = `<button class="button" data-claim="${mission.assignmentId}">Resgatar</button>`;
    } else if (mission.status === 'completed') {
        button = '<button class="button" disabled>Concluída</button>';
    }
    return `
        <article class="${classes.join(' ')}">
            <div class="card-header">
                <div>
                    <h3>${mission.name}</h3>
                    <span class="description">${mission.description}</span>
                </div>
            </div>
            <div class="badges">
                <span class="badge">${mission.difficultyName}</span>
                <span class="badge">${mission.categoryName}</span>
                <span class="badge">${mission.targetTypeName}</span>
            </div>
            <div class="progress-track"><div class="progress-bar" style="width:${percent}%"></div></div>
            <div class="progress-label">${progress}/${mission.targetValue} • ${percent}%</div>
            <div class="rewards">${rewardsHtml(mission.rewards)}</div>
            ${button}
        </article>
    `;
}

function renderPanel() {
    if (!state.panel) return;
    const { profile, cycles, config, isAdmin } = state.panel;
    byId('profileRank').textContent = `${profile.rankName} • Rank ${profile.rank}`;
    byId('profileXp').textContent = `${profile.xp} XP`;
    byId('profileMs').textContent = `${profile.ms} ${config.currency}`;
    byId('profileStreak').textContent = `Sequência ${profile.streak} dias`;
    byId('adminButton').classList.toggle('hidden', !isAdmin);
    for (const cycle of ['daily', 'weekly', 'monthly']) {
        const missions = cycles[cycle] || [];
        const completed = missions.filter((mission) => mission.status !== 'active').length;
        byId(`${cycle}Count`).textContent = `${completed}/${missions.length}`;
    }
    document.querySelectorAll('.tab').forEach((tab) => {
        tab.classList.toggle('active', tab.dataset.cycle === state.cycle);
    });
    const missions = cycles[state.cycle] || [];
    byId('missions').innerHTML = missions.length
        ? missions.map(missionCard).join('')
        : '<div class="empty">Nenhuma missão disponível neste ciclo.</div>';
    byId('resetInfo').textContent = `Renovação às ${String(config.resetHour).padStart(2, '0')}:00 • Semanal segunda • Mensal dia 1`;
}

function fillSelect(id, values, nameKey = 'name') {
    const select = byId(id);
    select.innerHTML = Object.entries(values || {}).map(([key, value]) => {
        const label = typeof value === 'string' ? value : value[nameKey];
        return `<option value="${key}">${label}</option>`;
    }).join('');
}

function defaultRewards() {
    return { xp: 100, ms: 100, guaranteed: [], bonus: { chance: 0, rarity: 1 } };
}

function newMission() {
    byId('missionForm').reset();
    byId('missionId').value = '';
    byId('missionActive').checked = true;
    byId('missionMinRank').value = 1;
    byId('missionWeight').value = 100;
    byId('missionTargetValue').value = 1;
    byId('missionRewards').value = JSON.stringify(defaultRewards(), null, 2);
    byId('formTitle').textContent = 'Nova missão';
}

function editMission(id) {
    const mission = state.admin.missions.find((item) => item.id === id);
    if (!mission) return;
    byId('missionId').value = mission.id;
    byId('missionCycle').value = mission.cycle;
    byId('missionCategory').value = mission.category;
    byId('missionDifficulty').value = mission.difficulty;
    byId('missionTarget').value = mission.target_type;
    byId('missionName').value = mission.name;
    byId('missionDescription').value = mission.description;
    byId('missionTargetValue').value = mission.target_value;
    byId('missionMinRank').value = mission.min_rank;
    byId('missionWeight').value = mission.weight;
    byId('missionActive').checked = Boolean(mission.active);
    byId('missionRewards').value = JSON.stringify(mission.rewards, null, 2);
    byId('formTitle').textContent = `Editar: ${mission.name}`;
}

function renderAdmin() {
    if (!state.admin) return;
    if (!state.metaReady) {
        const meta = state.admin.meta;
        fillSelect('missionCycle', meta.cycles);
        fillSelect('missionCategory', meta.categories);
        fillSelect('missionDifficulty', meta.difficulties);
        fillSelect('missionTarget', meta.targetTypes);
        state.metaReady = true;
    }
    byId('adminMissions').innerHTML = state.admin.missions.map((mission) => `
        <div class="admin-row">
            <div>
                <strong>${mission.name}</strong>
                <small>${mission.cycleName} • ${mission.difficultyName} • ${mission.target_value} ${mission.targetTypeName} • ${mission.active ? 'Ativa' : 'Inativa'}</small>
            </div>
            <button class="button secondary" data-toggle="${mission.id}" data-active="${mission.active ? 0 : 1}">${mission.active ? 'Desativar' : 'Ativar'}</button>
            <button class="button" data-edit="${mission.id}">Editar</button>
        </div>
    `).join('');
}

document.querySelectorAll('.tab').forEach((tab) => {
    tab.addEventListener('click', () => {
        state.cycle = tab.dataset.cycle;
        renderPanel();
    });
});

byId('missions').addEventListener('click', (event) => {
    const button = event.target.closest('[data-claim]');
    if (!button) return;
    callback('KSM_Claim', { assignmentId: Number(button.dataset.claim) });
    setTimeout(() => callback('KSM_RequestPanel'), 500);
});

byId('closeButton').addEventListener('click', () => callback('KSM_Close'));
byId('adminClose').addEventListener('click', () => callback('KSM_Close'));
byId('adminButton').addEventListener('click', () => callback('KSM_OpenAdmin'));
byId('adminBack').addEventListener('click', () => {
    showPanel();
    callback('KSM_RequestPanel');
});
byId('newMission').addEventListener('click', newMission);

byId('adminMissions').addEventListener('click', (event) => {
    const edit = event.target.closest('[data-edit]');
    const toggle = event.target.closest('[data-toggle]');
    if (edit) editMission(Number(edit.dataset.edit));
    if (toggle) {
        callback('KSM_AdminToggle', { id: Number(toggle.dataset.toggle), active: toggle.dataset.active === '1' });
        setTimeout(() => callback('KSM_RequestAdmin'), 400);
    }
});

byId('missionForm').addEventListener('submit', (event) => {
    event.preventDefault();
    let rewards;
    try {
        rewards = JSON.parse(byId('missionRewards').value);
    } catch (_) {
        alert('JSON de recompensas inválido.');
        return;
    }
    callback('KSM_AdminSave', {
        id: byId('missionId').value ? Number(byId('missionId').value) : null,
        cycle: byId('missionCycle').value,
        category: byId('missionCategory').value,
        difficulty: Number(byId('missionDifficulty').value),
        targetType: byId('missionTarget').value,
        name: byId('missionName').value,
        description: byId('missionDescription').value,
        targetValue: Number(byId('missionTargetValue').value),
        minRank: Number(byId('missionMinRank').value),
        weight: Number(byId('missionWeight').value),
        active: byId('missionActive').checked,
        rewards
    });
    setTimeout(() => callback('KSM_RequestAdmin'), 500);
});

window.addEventListener('message', (event) => {
    const message = event.data;
    if (!message || !message.action) return;
    if (message.action === 'openPanel') {
        showPanel();
        callback('KSM_RequestPanel');
    }
    if (message.action === 'openAdmin') {
        state.metaReady = false;
        showAdmin();
        callback('KSM_RequestAdmin');
    }
    if (message.action === 'panelData') {
        state.panel = message.data;
        renderPanel();
    }
    if (message.action === 'adminData') {
        state.admin = message.data;
        renderAdmin();
    }
    if (message.action === 'close') {
        hide(byId('app'));
        hide(byId('admin'));
    }
});

window.addEventListener('keydown', (event) => {
    if (event.key === 'Escape') callback('KSM_Close');
});

newMission();
