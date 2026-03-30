-- Advanced FiveM System - Server Main
-- Created by D

local QBCore = exports['qb-core']:GetCoreObject()
local ESX = exports['es_extended']:getSharedObject()

-- Initialize database
MySQL.ready(function()
    print('[AdvancedFiveM] Database connected successfully')
    
    -- Create tables if they don't exist
    MySQL.Async.execute([[
        CREATE TABLE IF NOT EXISTS player_data (
            identifier VARCHAR(50) PRIMARY KEY,
            money INT DEFAULT 0,
            bank INT DEFAULT 0,
            inventory LONGTEXT,
            job VARCHAR(50) DEFAULT 'unemployed',
            metadata LONGTEXT,
            created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
            updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
        )
    ]])
    
    MySQL.Async.execute([[
        CREATE TABLE IF NOT EXISTS player_vehicles (
            id INT AUTO_INCREMENT PRIMARY KEY,
            identifier VARCHAR(50),
            plate VARCHAR(12),
            model VARCHAR(50),
            stored BOOLEAN DEFAULT TRUE,
            fuel FLOAT DEFAULT 100.0,
            damage LONGTEXT,
            created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
            FOREIGN KEY (identifier) REFERENCES player_data(identifier)
        )
    ]])
    
    MySQL.Async.execute([[
        CREATE TABLE IF NOT EXISTS player_houses (
            id INT AUTO_INCREMENT PRIMARY KEY,
            identifier VARCHAR(50),
            house_id VARCHAR(50),
            furniture LONGTEXT,
            created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
            FOREIGN KEY (identifier) REFERENCES player_data(identifier)
        )
    ]])
    
    print('[AdvancedFiveM] Database tables created/verified')
end)

-- Player connection handler
AddEventHandler('playerConnecting', function()
    local source = source
    local identifier = GetPlayerIdentifier(source)
    
    if not identifier then
        DropPlayer(source, 'Could not retrieve your identifier')
        return
    end
    
    -- Check if player exists in database
    MySQL.Async.fetchScalar('SELECT identifier FROM player_data WHERE identifier = @identifier', {
        ['@identifier'] = identifier
    }, function(result)
        if not result then
            -- Create new player
            MySQL.Async.execute('INSERT INTO player_data (identifier, money, bank) VALUES (@identifier, @money, @bank)', {
                ['@identifier'] = identifier,
                ['@money'] = Config.Player.defaultMoney,
                ['@bank'] = Config.Player.defaultBank
            })
            
            print(string.format('[AdvancedFiveM] New player registered: %s', identifier))
        end
    end)
end)

-- Player loaded handler
RegisterNetEvent('playerLoaded')
AddEventHandler('playerLoaded', function()
    local source = source
    local identifier = GetPlayerIdentifier(source)
    
    -- Load player data from database
    MySQL.Async.fetchAll('SELECT * FROM player_data WHERE identifier = @identifier', {
        ['@identifier'] = identifier
    }, function(results)
        if results[1] then
            local data = results[1]
            
            -- Parse JSON data
            local inventory = json.decode(data.inventory or '{}')
            local metadata = json.decode(data.metadata or '{}')
            
            -- Set player data
            TriggerClientEvent('AdvancedFiveM:Client:SetPlayerData', source, {
                identifier = data.identifier,
                money = data.money,
                bank = data.bank,
                inventory = inventory,
                job = data.job,
                metadata = metadata
            })
            
            -- Load player vehicles
            MySQL.Async.fetchAll('SELECT * FROM player_vehicles WHERE identifier = @identifier', {
                ['@identifier'] = identifier
            }, function(vehicles)
                TriggerClientEvent('AdvancedFiveM:Client:SetPlayerVehicles', source, vehicles)
            end)
            
            -- Load player houses
            MySQL.Async.fetchAll('SELECT * FROM player_houses WHERE identifier = @identifier', {
                ['@identifier'] = identifier
            }, function(houses)
                TriggerClientEvent('AdvancedFiveM:Client:SetPlayerHouses', source, houses)
            end)
            
            print(string.format('[AdvancedFiveM] Player data loaded: %s', identifier))
        end
    end)
end)

-- Save player data
RegisterNetEvent('AdvancedFiveM:Server:SavePlayerData')
AddEventHandler('AdvancedFiveM:Server:SavePlayerData', function(data)
    local source = source
    local identifier = GetPlayerIdentifier(source)
    
    if not identifier then return end
    
    -- Update player data
    MySQL.Async.execute('UPDATE player_data SET money = @money, bank = @bank, inventory = @inventory, job = @job, metadata = @metadata WHERE identifier = @identifier', {
        ['@identifier'] = identifier,
        ['@money'] = data.money,
        ['@bank'] = data.bank,
        ['@inventory'] = json.encode(data.inventory),
        ['@job'] = data.job,
        ['@metadata'] = json.encode(data.metadata)
    })
end)

-- Money management
RegisterNetEvent('AdvancedFiveM:Server:AddMoney')
AddEventHandler('AdvancedFiveM:Server:AddMoney', function(amount, type)
    local source = source
    local identifier = GetPlayerIdentifier(source)
    
    if not identifier then return end
    
    type = type or 'cash'
    amount = tonumber(amount)
    
    if amount <= 0 then return end
    
    if type == 'cash' then
        MySQL.Async.execute('UPDATE player_data SET money = money + @amount WHERE identifier = @identifier', {
            ['@identifier'] = identifier,
            ['@amount'] = amount
        })
        
        TriggerClientEvent('AdvancedFiveM:Client:UpdateMoney', source, amount, 'add', 'cash')
    elseif type == 'bank' then
        MySQL.Async.execute('UPDATE player_data SET bank = bank + @amount WHERE identifier = @identifier', {
            ['@identifier'] = identifier,
            ['@amount'] = amount
        })
        
        TriggerClientEvent('AdvancedFiveM:Client:UpdateMoney', source, amount, 'add', 'bank')
    end
    
    -- Log transaction
    if Config.Admin.logging then
        LogTransaction(source, 'add_money', amount, type)
    end
end)

RegisterNetEvent('AdvancedFiveM:Server:RemoveMoney')
AddEventHandler('AdvancedFiveM:Server:RemoveMoney', function(amount, type)
    local source = source
    local identifier = GetPlayerIdentifier(source)
    
    if not identifier then return end
    
    type = type or 'cash'
    amount = tonumber(amount)
    
    if amount <= 0 then return end
    
    if type == 'cash' then
        MySQL.Async.execute('UPDATE player_data SET money = money - @amount WHERE identifier = @identifier', {
            ['@identifier'] = identifier,
            ['@amount'] = amount
        })
        
        TriggerClientEvent('AdvancedFiveM:Client:UpdateMoney', source, amount, 'remove', 'cash')
    elseif type == 'bank' then
        MySQL.Async.execute('UPDATE player_data SET bank = bank - @amount WHERE identifier = @identifier', {
            ['@identifier'] = identifier,
            ['@amount'] = amount
        })
        
        TriggerClientEvent('AdvancedFiveM:Client:UpdateMoney', source, amount, 'remove', 'bank')
    end
    
    -- Log transaction
    if Config.Admin.logging then
        LogTransaction(source, 'remove_money', amount, type)
    end
end)

-- Vehicle management
RegisterNetEvent('AdvancedFiveM:Server:SpawnVehicle')
AddEventHandler('AdvancedFiveM:Server:SpawnVehicle', function(model, plate)
    local source = source
    local identifier = GetPlayerIdentifier(source)
    
    if not identifier then return end
    
    -- Check if player can spawn more vehicles
    MySQL.Async.fetchScalar('SELECT COUNT(*) FROM player_vehicles WHERE identifier = @identifier', {
        ['@identifier'] = identifier
    }, function(count)
        if count >= Config.Vehicle.maxOwnedVehicles then
            TriggerClientEvent('AdvancedFiveM:Client:ShowNotification', source, 'You have reached the maximum vehicle limit', 'error')
            return
        end
        
        -- Generate unique plate
        local uniquePlate = GeneratePlate()
        
        -- Add vehicle to database
        MySQL.Async.execute('INSERT INTO player_vehicles (identifier, plate, model, stored) VALUES (@identifier, @plate, @model, @stored)', {
            ['@identifier'] = identifier,
            ['plate'] = uniquePlate,
            ['model'] = model,
            ['@stored'] = false
        }, function()
            -- Spawn vehicle for player
            TriggerClientEvent('AdvancedFiveM:Client:SpawnVehicle', source, model, uniquePlate)
            
            -- Refresh player vehicles
            MySQL.Async.fetchAll('SELECT * FROM player_vehicles WHERE identifier = @identifier', {
                ['@identifier'] = identifier
            }, function(vehicles)
                TriggerClientEvent('AdvancedFiveM:Client:SetPlayerVehicles', source, vehicles)
            end)
        end)
    end)
end)

RegisterNetEvent('AdvancedFiveM:Server:StoreVehicle')
AddEventHandler('AdvancedFiveM:Server:StoreVehicle', function(plate)
    local source = source
    local identifier = GetPlayerIdentifier(source)
    
    if not identifier then return end
    
    -- Update vehicle stored status
    MySQL.Async.execute('UPDATE player_vehicles SET stored = @stored WHERE plate = @plate AND identifier = @identifier', {
        ['@identifier'] = identifier,
        ['@plate'] = plate,
        ['@stored'] = true
    })
    
    TriggerClientEvent('AdvancedFiveM:Client:ShowNotification', source, 'Vehicle stored in garage', 'success')
end)

-- Housing system
RegisterNetEvent('AdvancedFiveM:Server:BuyHouse')
AddEventHandler('AdvancedFiveM:Server:BuyHouse', function(houseId, price)
    local source = source
    local identifier = GetPlayerIdentifier(source)
    
    if not identifier then return end
    
    -- Check if player has enough money
    MySQL.Async.fetchScalar('SELECT money FROM player_data WHERE identifier = @identifier', {
        ['@identifier'] = identifier
    }, function(money)
        if money < price then
            TriggerClientEvent('AdvancedFiveM:Client:ShowNotification', source, 'You do not have enough money', 'error')
            return
        end
        
        -- Check if player already owns max houses
        MySQL.Async.fetchScalar('SELECT COUNT(*) FROM player_houses WHERE identifier = @identifier', {
            ['@identifier'] = identifier
        }, function(count)
            if count >= Config.Housing.maxHouses then
                TriggerClientEvent('AdvancedFiveM:Client:ShowNotification', source, 'You have reached the maximum house limit', 'error')
                return
            end
            
            -- Buy house
            MySQL.Async.execute('INSERT INTO player_houses (identifier, house_id) VALUES (@identifier, @house_id)', {
                ['@identifier'] = identifier,
                ['@house_id'] = houseId
            })
            
            -- Remove money
            MySQL.Async.execute('UPDATE player_data SET money = money - @price WHERE identifier = @identifier', {
                ['@identifier'] = identifier,
                ['@price'] = price
            })
            
            -- Update client
            TriggerClientEvent('AdvancedFiveM:Client:UpdateMoney', source, price, 'remove', 'cash')
            TriggerClientEvent('AdvancedFiveM:Client:ShowNotification', source, 'House purchased successfully', 'success')
            
            -- Refresh player houses
            MySQL.Async.fetchAll('SELECT * FROM player_houses WHERE identifier = @identifier', {
                ['@identifier'] = identifier
            }, function(houses)
                TriggerClientEvent('AdvancedFiveM:Client:SetPlayerHouses', source, houses)
            end)
        end)
    end)
end)

-- Utility functions
function GeneratePlate()
    local plate = ''
    local chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789'
    
    for i = 1, 8 do
        local random = math.random(#chars)
        plate = plate .. string.sub(chars, random, random)
    end
    
    return plate
end

function LogTransaction(source, action, amount, type)
    local identifier = GetPlayerIdentifier(source)
    local playerName = GetPlayerName(source)
    
    if Config.Admin.webhookUrl and Config.Admin.webhookUrl ~= '' then
        local embed = {
            title = 'Money Transaction',
            description = string.format('Player: %s\nAction: %s\nAmount: $%d\nType: %s', playerName, action, amount, type),
            color = 65280,
            timestamp = os.date('!%Y-%m-%dT%H:%M:%S')
        }
        
        PerformHttpRequest(Config.Admin.webhookUrl, function(err, text, headers) end, 'POST', json.encode({
            username = 'Advanced FiveM',
            embeds = {embed}
        }), {
            ['Content-Type'] = 'application/json'
        })
    end
end

-- Paycheck system
Citizen.CreateThread(function()
    while true do
        Citizen.Wait(Config.Economy.paycheckInterval * 60000) -- Convert minutes to milliseconds
        
        -- Give paycheck to all online players
        for _, playerId in ipairs(GetPlayers()) do
            local identifier = GetPlayerIdentifier(playerId)
            
            if identifier then
                MySQL.Async.execute('UPDATE player_data SET bank = bank + @amount WHERE identifier = @identifier', {
                    ['@identifier'] = identifier,
                    ['@amount'] = Config.Economy.paycheckAmount
                })
                
                TriggerClientEvent('AdvancedFiveM:Client:UpdateMoney', playerId, Config.Economy.paycheckAmount, 'add', 'bank')
                TriggerClientEvent('AdvancedFiveM:Client:ShowNotification', playerId, string.format('Paycheck received: $%d', Config.Economy.paycheckAmount), 'success')
            end
        end
        
        print(string.format('[AdvancedFiveM] Paychecks distributed to %d players', #GetPlayers()))
    end
end)

-- Performance monitoring
Citizen.CreateThread(function()
    while true do
        Citizen.Wait(Config.Performance.cleanupInterval)
        
        if Config.Performance.entityCleanup then
            -- Clean up entities
            local entities = GetAllObjects()
            local count = 0
            
            for _, entity in ipairs(entities) do
                if not IsEntityAMissionEntity(entity) and count < Config.Performance.maxEntities then
                    DeleteEntity(entity)
                    count = count + 1
                end
            end
            
            if count > 0 then
                print(string.format('[AdvancedFiveM] Cleaned up %d entities', count))
            end
        end
    end
end)

print('[AdvancedFiveM] Server script loaded successfully')
