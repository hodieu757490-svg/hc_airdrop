fx_version 'cerulean'
game 'gta5'
lua54 'yes'

description ''

files {
    'html/index.html',
    'html/assets/css/styles.css',
    'html/assets/css/custom.css',
    'html/assets/js/index.js',
    'html/assets/js/jquery.js',
    'html/assets/img/*.png',
    'html/assets/img/*.jpg',
    'html/assets/font/Kanit-latin.woff2',
    'html/assets/font/Kanit-latin-ext.woff2',
    'html/assets/font/Kanit-thai.woff2',
    'html/assets/font/Kanit-vietnamese.woff2',
    'html/assets/audio/sound.ogg',
    'html/assets/audio/ccc.ogg',
}

ui_page 'html/index.html'

shared_scripts {
    '@ox_lib/init.lua',
    '@qbx_core/modules/lib.lua',
    'config/config.setting.lua',
    'config/config.locale.lua',
    'config/config.general.lua',
    'config/setting/gang1.lua',
    -- 'config/setting/gang2.lua',
    -- 'config/setting/gang3.lua',
}

client_scripts {
    '@qbx_core/modules/playerdata.lua',
    'config/functions/config.client-functions.lua',
    'client/common.lua',
    'client/function.lua',
    'client/event.lua',
    'client/thread.lua',
    'client/marker.lua',
}

server_scripts {
    'config/functions/config.server-functions.lua',
    'server/main.lua',
}
