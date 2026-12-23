fx_version 'cerulean'
game 'gta5'
lua54 'yes'
author 'kingazor'
description 'KING SURVIVAL MISSIONS for FiveM/Qbox'
version '0.1.0'

shared_scripts {
    'config.lua',
    'shared/data.lua'
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'server/database.lua',
    'server/integrations.lua',
    'server/catalog.lua',
    'server/rewards.lua',
    'server/missions.lua',
    'server/admin.lua',
    'server/main.lua'
}

client_scripts {
    'client/main.lua'
}

ui_page 'html/index.html'

files {
    'html/index.html',
    'html/app.js',
    'html/style.css'
}

dependencies {
    'oxmysql'
}
