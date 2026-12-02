fx_version 'cerulean'
game 'gta5'
lua54 'yes'
name 'vanta-storerobbery'
author 'Vanta Core (based on qb-storerobbery by Kakarot)'
description 'Store robberies for Vanta Core: lockpick cash registers and crack safes, all decided by the server'
version '2.0.0'
repository 'https://github.com/Vanta-Core-FiveM/vanta-storerobbery'

-- Lets resources that depend on qb-storerobbery run with this one instead.
provide 'qb-storerobbery'

shared_scripts {
    '@vanta-core/shared/locale.lua',
    'locales/en.lua',
    'locales/*.lua',
    'config.lua',
}

-- No PolyZone, progressbar or minigame resources: lib/ has the zones, progress bar and skill check.
client_scripts {
    'lib/client.lua',
    'lib/zones.lua',
    'client/main.lua',
}

server_script 'server/main.lua'

ui_page 'html/index.html'

files {
    'html/index.html',
    'html/vanta.css',
    'html/store.css',
    'html/app.js',
}

dependency 'vanta-core'
