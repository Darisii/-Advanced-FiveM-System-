-- Advanced FiveM System
-- Created by D

fx_version 'cerulean'
game 'gta5'

author 'D'
description 'Advanced FiveM System with Multiple Features'
version '1.0.0'

-- Shared scripts
shared_script 'config.lua'
shared_script 'shared.lua'

-- Server scripts
server_script 'server/main.lua'
server_script 'server/player.lua'
server_script 'server/vehicle.lua'
server_script 'server/economy.lua'
server_script 'server/admin.lua'
server_script 'server/utils.lua'

-- Client scripts
client_script 'client/main.lua'
client_script 'client/player.lua'
client_script 'client/vehicle.lua'
client_script 'client/ui.lua'
client_script 'client/nui.lua'
client_script 'client/utils.lua'

-- NUI files
ui_page 'html/index.html'

files {
    'html/index.html',
    'html/style.css',
    'html/script.js',
    'html/assets/*'
}

-- Data files
data_file 'carvariations.meta'
data_file 'handling.meta'
data_file 'vehiclelayouts.meta'

-- Exports
exports {
    'GetPlayerData',
    'GetVehicleData',
    'GetEconomyData',
    'IsAdmin',
    'NotifyPlayer'
}

-- Server exports
server_exports {
    'GetPlayerData',
    'GetVehicleData',
    'GetEconomyData',
    'IsAdmin',
    'NotifyPlayer'
}

-- Dependencies
dependencies {
    'es_extended',
    'mysql-async'
}

lua54 'yes'
