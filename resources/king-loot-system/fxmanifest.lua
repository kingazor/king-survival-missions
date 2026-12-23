fx_version 'cerulean'
game 'gta5'
lua54 'yes'
author 'kingazor'
description 'KING LOOT SYSTEM for FiveM/Qbox'
version '0.1.0'

shared_scripts {
    'config.lua'
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'server/main.lua'
}

client_scripts {
    'client/main.lua'
}

dependencies {
    'oxmysql'
}
