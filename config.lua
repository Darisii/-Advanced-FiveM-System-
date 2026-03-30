-- Advanced FiveM System Configuration
-- Created by D

local Config = {}

-- Framework Settings
Config.Framework = 'ESX' -- ESX, QBCore, Standalone
Config.Locale = 'en' -- en, sq, al, de, fr, es

-- Database Settings
Config.Database = {
    host = 'localhost',
    database = 'fivem_server',
    username = 'root',
    password = '',
    port = 3306
}

-- Server Settings
Config.Server = {
    name = 'Advanced FiveM Server',
    maxPlayers = 32,
    debug = false,
    whitelist = false,
    oneSync = true
}

-- Player Settings
Config.Player = {
    defaultMoney = 5000,
    defaultBank = 10000,
    spawnPoint = {x = -269.4, y = -955.3, z = 31.2, heading = 205.8},
    healthRegen = true,
    armorRegen = false,
    hungerSystem = true,
    thirstSystem = true,
    stressSystem = true
}

-- Vehicle Settings
Config.Vehicle = {
    spawnProtection = true,
    despawnTimer = 300,
    maxOwnedVehicles = 5,
    garageSystem = true,
    insuranceSystem = true,
    fuelSystem = true,
    repairSystem = true
}

-- Economy Settings
Config.Economy = {
    paycheckInterval = 10, -- minutes
    paycheckAmount = 500,
    taxRate = 0.05,
    bankInterest = 0.01,
    loanSystem = true,
    shopSystem = true,
    marketSystem = true
}

-- Admin Settings
Config.Admin = {
    permissions = {
        ['god'] = 'admin',
        ['moderator'] = 'mod',
        ['helper'] = 'helper'
    },
    commands = {
        revive = true,
        heal = true,
        armor = true,
        money = true,
        vehicle = true,
        tp = true,
        noclip = true,
        vanish = true
    },
    logging = true,
    webhookUrl = 'https://discord.com/api/webhooks/YOUR_WEBHOOK_HERE'
}

-- UI Settings
Config.UI = {
    theme = 'dark',
    position = 'bottom-right',
    notifications = true,
    hud = true,
    minimap = true,
    crosshair = false
}

-- Job Settings
Config.Jobs = {
    police = {
        enabled = true,
        maxOfficers = 8,
        vehicles = {'police', 'police2', 'police3', 'police4'},
        weapons = {'WEAPON_PISTOL', 'WEAPON_STUNGUN', 'WEAPON_CARBINERIFLE'},
        stations = {
            {x = 425.1, y = -979.5, z = 30.7},
            {x = 1859.2, y = 3677.5, z = 33.9},
            {x = -448.9, y = 6012.4, z = 31.7}
        }
    },
    ambulance = {
        enabled = true,
        maxMedics = 6,
        vehicles = {'ambulance', 'ambulance2'},
        stations = {
            {x = 295.8, y = -583.9, z = 43.1},
            {x = 1839.6, y = 3672.4, z = 34.2}
        }
    },
    mechanic = {
        enabled = true,
        maxMechanics = 4,
        vehicles = {'towtruck', 'flatbed'},
        shops = {
            {x = -212.1, y = -1378.8, z = 30.4},
            {x = 722.1, y = -1088.9, z = 22.1},
            {x = 1173.5, y = 2640.2, z = 37.8}
        }
    }
}

-- Housing System
Config.Housing = {
    enabled = true,
    maxHouses = 3,
    furnitureSystem = true,
    storageSystem = true,
    garageSystem = true,
    sellSystem = true
}

-- Inventory System
Config.Inventory = {
    enabled = true,
    maxSlots = 30,
    maxWeight = 50,
    dropSystem = true,
    useSystem = true,
    craftSystem = true
}

-- Chat System
Config.Chat = {
    enabled = true,
    radius = 20.0,
    oocChat = true,
    meCommand = true,
    doCommand = true,
    tweetCommand = true,
    advertCommand = true
}

-- Anti-Cheat Integration
Config.AntiCheat = {
    enabled = true,
    godModeDetection = true,
    speedHackDetection = true,
    weaponHackDetection = true,
    teleportDetection = true,
    autoBan = false,
    logDetections = true
}

-- Performance Settings
Config.Performance = {
    entityCleanup = true,
    cleanupInterval = 60000, -- milliseconds
    maxEntities = 100,
    resourceMonitoring = true,
    memoryOptimization = true
}

return Config
