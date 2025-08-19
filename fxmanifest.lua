fx_version 'cerulean'
games { 'rdr3', 'gta5' }

author 'Domas Scripts'
description 'MultiJob'
version '1.0.0'

lua54 'yes'

client_scripts {
    'client/*.lua',
}

shared_scripts {
    'config.lua',
    '@ox_lib/init.lua',
}

server_scripts {
    'server/*.lua',
}

ui_page 'web/index.html'

files {
    'web/index.html',
    'web/style.css',
    'web/script.js',
}