-- Advanced FiveM System - Shared Functions
-- Created by D

local QBCore = exports['qb-core']:GetCoreObject()
local ESX = exports['es_extended']:getSharedObject()

-- Framework detection and initialization
local Framework = nil
local FrameworkName = Config.Framework

if FrameworkName == 'ESX' then
    Framework = ESX
elseif FrameworkName == 'QBCore' then
    Framework = QBCore
elseif FrameworkName == 'Standalone' then
    Framework = nil
end

-- Player data management
local PlayerData = {}
local IsPlayerLoaded = {}

-- Get player data
function GetPlayerData(source)
    if not IsPlayerLoaded[source] then
        LoadPlayerData(source)
    end
    return PlayerData[source]
end

-- Load player data
function LoadPlayerData(source)
    local identifier = GetPlayerIdentifier(source)
    
    if FrameworkName == 'ESX' then
        ESX.GetPlayerFromId(source).load(function(data)
            PlayerData[source] = data
            IsPlayerLoaded[source] = true
        end)
    elseif FrameworkName == 'QBCore' then
        local Player = QBCore.Functions.GetPlayer(source)
        PlayerData[source] = Player.PlayerData
        IsPlayerLoaded[source] = true
    else
        -- Standalone implementation
        PlayerData[source] = {
            identifier = identifier,
            money = Config.Player.defaultMoney,
            bank = Config.Player.defaultBank,
            inventory = {},
            job = {name = 'unemployed', grade = 0},
            metadata = {}
        }
        IsPlayerLoaded[source] = true
    end
end

-- Save player data
function SavePlayerData(source)
    if not IsPlayerLoaded[source] then return end
    
    local data = PlayerData[source]
    if not data then return end
    
    if FrameworkName == 'ESX' then
        local xPlayer = ESX.GetPlayerFromId(source)
        if xPlayer then
            xPlayer.set('money', data.money)
            xPlayer.set('bank', data.bank)
        end
    elseif FrameworkName == 'QBCore' then
        local Player = QBCore.Functions.GetPlayer(source)
        if Player then
            Player.Functions.SetMoney('cash', data.money)
            Player.Functions.SetMoney('bank', data.bank)
        end
    else
        -- Standalone save to database
        MySQL.Async.execute('UPDATE players SET money = @money, bank = @bank WHERE identifier = @identifier', {
            ['@identifier'] = data.identifier,
            ['@money'] = data.money,
            ['@bank'] = data.bank
        })
    end
end

-- Utility functions
function GetPlayerIdentifier(source)
    for k, v in ipairs(GetPlayerIdentifiers(source)) do
        if string.match(v, 'license:') then
            return string.sub(v, 9)
        end
    end
    return nil
end

function IsAdmin(source)
    if FrameworkName == 'ESX' then
        local xPlayer = ESX.GetPlayerFromId(source)
        return xPlayer and xPlayer.getGroup() == 'admin'
    elseif FrameworkName == 'QBCore' then
        local Player = QBCore.Functions.GetPlayer(source)
        return Player and Player.PlayerData.permission == 'god'
    else
        -- Standalone admin check
        return IsPlayerAceAllowed(source, 'admin')
    end
end

function NotifyPlayer(source, message, type)
    type = type or 'info'
    
    if FrameworkName == 'ESX' then
        ESX.ShowNotification(source, message, type)
    elseif FrameworkName == 'QBCore' then
        QBCore.Functions.Notify(source, message, type)
    else
        TriggerClientEvent('chat:addMessage', source, {
            color = {0, 255, 0},
            multiline = true,
            args = {'System', message}
        })
    end
end

-- Math utilities
function round(num, numDecimalPlaces)
    local mult = 10 ^ (numDecimalPlaces or 0)
    return math.floor(num * mult + 0.5) / mult
end

function table.contains(table, element)
    for _, value in pairs(table) do
        if value == element then
            return true
        end
    end
    return false
end

function table.removeItem(table, item)
    for i, v in ipairs(table) do
        if v == item then
            table.remove(table, i)
            return true
        end
    end
    return false
end

-- Vector utilities
function GetDistanceBetweenCoords(coord1, coord2)
    return #(vector3(coord1.x, coord1.y, coord1.z) - vector3(coord2.x, coord2.y, coord2.z))
end

function GetClosestPlayer(coords, maxDistance)
    local closestPlayer = nil
    local closestDistance = maxDistance or 5.0
    
    for _, player in ipairs(GetPlayers()) do
        local playerCoords = GetEntityCoords(GetPlayerPed(player))
        local distance = GetDistanceBetweenCoords(coords, {x = playerCoords.x, y = playerCoords.y, z = playerCoords.z})
        
        if distance < closestDistance then
            closestDistance = distance
            closestPlayer = player
        end
    end
    
    return closestPlayer, closestDistance
end

-- Time utilities
function GetTimestamp()
    return os.time()
end

function FormatTime(timestamp)
    local hours = os.date('%H', timestamp)
    local minutes = os.date('%M', timestamp)
    local seconds = os.date('%S', timestamp)
    return string.format('%02d:%02d:%02d', hours, minutes, seconds)
end

function FormatDate(timestamp)
    local day = os.date('%d', timestamp)
    local month = os.date('%m', timestamp)
    local year = os.date('%Y', timestamp)
    return string.format('%02d/%02d/%04d', day, month, year)
end

-- String utilities
function SplitString(str, delimiter)
    local result = {}
    local pattern = string.format('([^%s]+)', delimiter)
    
    for match in string.gmatch(str, pattern) do
        table.insert(result, match)
    end
    
    return result
end

function TrimString(str)
    return string.match(str, '^()%s*$') and '' or string.match(str, '^%s*(.-)%s*$')
end

function CapitalizeFirst(str)
    return string.upper(string.sub(str, 1, 1)) .. string.lower(string.sub(str, 2))
end

-- Color utilities
local Colors = {
    red = {255, 0, 0},
    green = {0, 255, 0},
    blue = {0, 0, 255},
    yellow = {255, 255, 0},
    orange = {255, 165, 0},
    purple = {128, 0, 128},
    pink = {255, 192, 203},
    cyan = {0, 255, 255},
    white = {255, 255, 255},
    black = {0, 0, 0}
}

function GetColor(colorName)
    return Colors[colorName] or Colors.white
end

-- Vehicle utilities
function GetVehicleClass(vehicle)
    local class = GetVehicleClass(vehicle)
    
    local classes = {
        [0] = 'compacts',
        [1] = 'sedans',
        [2] = 'suvs',
        [3] = 'coupes',
        [4] = 'muscle',
        [5] = 'sports_classics',
        [6] = 'sports',
        [7] = 'super',
        [8] = 'motorcycles',
        [9] = 'off_road',
        [10] = 'industrial',
        [11] = 'utility',
        [12] = 'vans',
        [13] = 'cycles',
        [14] = 'boats',
        [15] = 'helicopters',
        [16] = 'planes'
    }
    
    return classes[class] or 'unknown'
end

function GetVehicleFuel(vehicle)
    return GetVehicleFuelLevel(vehicle)
end

function SetVehicleFuel(vehicle, fuel)
    if fuel > 100 then fuel = 100 end
    if fuel < 0 then fuel = 0 end
    SetVehicleFuelLevel(vehicle, fuel)
end

-- Export functions
exports('GetPlayerData', GetPlayerData)
exports('LoadPlayerData', LoadPlayerData)
exports('SavePlayerData', SavePlayerData)
exports('GetPlayerIdentifier', GetPlayerIdentifier)
exports('IsAdmin', IsAdmin)
exports('NotifyPlayer', NotifyPlayer)
exports('GetDistanceBetweenCoords', GetDistanceBetweenCoords)
exports('GetClosestPlayer', GetClosestPlayer)
exports('GetTimestamp', GetTimestamp)
exports('FormatTime', FormatTime)
exports('FormatDate', FormatDate)
exports('SplitString', SplitString)
exports('TrimString', TrimString)
exports('CapitalizeFirst', CapitalizeFirst)
exports('GetColor', GetColor)
exports('GetVehicleClass', GetVehicleClass)
exports('GetVehicleFuel', GetVehicleFuel)
exports('SetVehicleFuel', SetVehicleFuel)

-- Event handlers
AddEventHandler('playerConnecting', function()
    local source = source
    LoadPlayerData(source)
end)

AddEventHandler('playerDropped', function(reason)
    local source = source
    SavePlayerData(source)
    PlayerData[source] = nil
    IsPlayerLoaded[source] = nil
end)

RegisterNetEvent('playerSpawned')
AddEventHandler('playerSpawned', function()
    local source = source
    if not IsPlayerLoaded[source] then
        LoadPlayerData(source)
    end
end)

-- Cleanup on resource stop
AddEventHandler('onResourceStop', function(resourceName)
    if resourceName == GetCurrentResourceName() then
        for source, _ in pairs(PlayerData) do
            SavePlayerData(source)
        end
    end
end)
