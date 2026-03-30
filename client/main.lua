-- Advanced FiveM System - Client Main
-- Created by D

local PlayerData = {}
local PlayerVehicles = {}
local PlayerHouses = {}
local IsInMenu = false
local IsDead = false
local LastPosition = nil

-- Initialize client
Citizen.CreateThread(function()
    while true do
        Citizen.Wait(0)
        
        -- Update player data
        if PlayerData.money then
            -- Update HUD
            UpdateHUD()
            
            -- Check player status
            CheckPlayerStatus()
        end
        
        -- Handle input
        HandleInput()
    end
end)

-- Load player data
RegisterNetEvent('AdvancedFiveM:Client:SetPlayerData')
AddEventHandler('AdvancedFiveM:Client:SetPlayerData', function(data)
    PlayerData = data
    
    -- Initialize player
    if not LastPosition then
        SetEntityCoords(PlayerPedId(), Config.Player.spawnPoint.x, Config.Player.spawnPoint.y, Config.Player.spawnPoint.z, false, false, false, false)
        SetEntityHeading(PlayerPedId(), Config.Player.spawnPoint.heading)
    end
    
    print('[AdvancedFiveM] Player data loaded')
end)

-- Set player vehicles
RegisterNetEvent('AdvancedFiveM:Client:SetPlayerVehicles')
AddEventHandler('AdvancedFiveM:Client:SetPlayerVehicles', function(vehicles)
    PlayerVehicles = vehicles
    print(string.format('[AdvancedFiveM] %d vehicles loaded', #vehicles))
end)

-- Set player houses
RegisterNetEvent('AdvancedFiveM:Client:SetPlayerHouses')
AddEventHandler('AdvancedFiveM:Client:SetPlayerHouses', function(houses)
    PlayerHouses = houses
    print(string.format('[AdvancedFiveM] %d houses loaded', #houses))
end)

-- Update money
RegisterNetEvent('AdvancedFiveM:Client:UpdateMoney')
AddEventHandler('AdvancedFiveM:Client:UpdateMoney', function(amount, action, type)
    if action == 'add' then
        if type == 'cash' then
            PlayerData.money = PlayerData.money + amount
        elseif type == 'bank' then
            PlayerData.bank = PlayerData.bank + amount
        end
    elseif action == 'remove' then
        if type == 'cash' then
            PlayerData.money = PlayerData.money - amount
        elseif type == 'bank' then
            PlayerData.bank = PlayerData.bank - amount
        end
    end
    
    -- Show notification
    local message = ''
    if action == 'add' then
        message = string.format('Received $%d', amount)
    else
        message = string.format('Paid $%d', amount)
    end
    
    ShowNotification(message, action == 'add' and 'success' or 'info')
end)

-- Show notification
RegisterNetEvent('AdvancedFiveM:Client:ShowNotification')
AddEventHandler('AdvancedFiveM:Client:ShowNotification', function(message, type)
    ShowNotification(message, type)
end)

-- Spawn vehicle
RegisterNetEvent('AdvancedFiveM:Client:SpawnVehicle')
AddEventHandler('AdvancedFiveM:Client:SpawnVehicle', function(model, plate)
    local playerPed = PlayerPedId()
    local coords = GetEntityCoords(playerPed)
    
    -- Load vehicle model
    RequestModel(GetHashKey(model))
    while not HasModelLoaded(GetHashKey(model)) do
        Citizen.Wait(0)
    end
    
    -- Spawn vehicle
    local vehicle = CreateVehicle(GetHashKey(model), coords.x, coords.y, coords.z, GetEntityHeading(playerPed), true, false)
    
    -- Set plate
    SetVehicleNumberPlateText(vehicle, plate)
    
    -- Set fuel
    if Config.Vehicle.fuelSystem then
        exports['LegacyFuel']:SetFuel(vehicle, 100.0)
    end
    
    -- Put player in vehicle
    TaskWarpPedIntoVehicle(playerPed, vehicle, -1)
    
    -- Give keys
    TriggerServerEvent('AdvancedFiveM:Server:VehicleSpawned', plate)
    
    ShowNotification(string.format('Vehicle spawned: %s (%s)', model, plate), 'success')
end)

-- HUD update
function UpdateHUD()
    if not Config.UI.hud then return end
    
    -- Update money display
    SendNUIMessage({
        action = 'updateHUD',
        money = PlayerData.money,
        bank = PlayerData.bank,
        health = GetEntityHealth(PlayerPedId()),
        armor = GetPedArmour(PlayerPedId())
    })
end

-- Check player status
function CheckPlayerStatus()
    local ped = PlayerPedId()
    local health = GetEntityHealth(ped)
    local armor = GetPedArmour(ped)
    
    -- Check if player died
    if health <= 0 and not IsDead then
        IsDead = true
        OnPlayerDeath()
    elseif health > 0 and IsDead then
        IsDead = false
        OnPlayerRespawn()
    end
    
    -- Health regeneration
    if Config.Player.healthRegen and health < 100 and not IsDead then
        SetEntityHealth(ped, math.min(health + 0.1, 100))
    end
    
    -- Armor regeneration (if enabled)
    if Config.Player.armorRegen and armor < 100 and not IsDead then
        SetPedArmour(ped, math.min(armor + 0.05, 100))
    end
    
    -- Hunger and thirst system
    if Config.Player.hungerSystem then
        UpdateHunger()
    end
    
    if Config.Player.thirstSystem then
        UpdateThirst()
    end
    
    -- Stress system
    if Config.Player.stressSystem then
        UpdateStress()
    end
end

-- Handle input
function HandleInput()
    -- Menu controls
    if IsControlJustPressed(0, 244) then -- M key
        ToggleMenu()
    end
    
    -- Vehicle controls
    if IsPedInAnyVehicle(PlayerPedId(), false) then
        HandleVehicleInput()
    end
    
    -- Admin controls
    if IsAdmin() then
        HandleAdminInput()
    end
end

-- Toggle menu
function ToggleMenu()
    if IsInMenu then
        CloseMenu()
    else
        OpenMenu()
    end
end

-- Open menu
function OpenMenu()
    if IsInMenu or IsDead then return end
    
    IsInMenu = true
    SetNuiFocus(true, true)
    
    SendNUIMessage({
        action = 'openMenu',
        playerData = PlayerData,
        vehicles = PlayerVehicles,
        houses = PlayerHouses,
        config = Config
    })
end

-- Close menu
function CloseMenu()
    IsInMenu = false
    SetNuiFocus(false, false)
    
    SendNUIMessage({
        action = 'closeMenu'
    })
end

-- Vehicle input handling
function HandleVehicleInput()
    local vehicle = GetVehiclePedIsIn(PlayerPedId(), false)
    
    if not vehicle then return end
    
    -- Engine toggle
    if IsControlJustPressed(0, 75) then -- F key
        local engineRunning = GetIsVehicleEngineRunning(vehicle)
        SetVehicleEngineOn(vehicle, not engineRunning, false, true)
    end
    
    -- Lock/unlock
    if IsControlJustPressed(0, 303) then -- U key
        local lockState = GetVehicleDoorLockStatus(vehicle)
        SetVehicleDoorLockStatus(vehicle, lockState == 1 and 2 or 1)
        
        ShowNotification(lockState == 1 and 'Vehicle unlocked' or 'Vehicle locked', 'info')
    end
    
    -- Fuel system
    if Config.Vehicle.fuelSystem then
        local fuel = exports['LegacyFuel']:GetFuel(vehicle)
        
        if fuel < 10 then
            ShowNotification('Low fuel!', 'warning')
        end
    end
end

-- Admin input handling
function HandleAdminInput()
    -- Noclip
    if IsControlJustPressed(0, 288) then -- F1 key
        ToggleNoclip()
    end
    
    -- Admin menu
    if IsControlJustPressed(0, 289) then -- F2 key
        OpenAdminMenu()
    end
end

-- Noclip system
local NoClipEnabled = false
local NoClipSpeed = 1.0

function ToggleNoclip()
    NoClipEnabled = not NoClipEnabled
    
    if NoClipEnabled then
        ShowNotification('Noclip enabled', 'info')
    else
        ShowNotification('Noclip disabled', 'info')
    end
end

Citizen.CreateThread(function()
    while true do
        Citizen.Wait(0)
        
        if NoClipEnabled then
            local ped = PlayerPedId()
            local coords = GetEntityCoords(ped)
            local camRot = GetGameplayCamRot(2)
            
            -- Calculate movement
            local forward = vector3(
                -math.sin(math.rad(camRot.z)) * math.abs(math.cos(math.rad(camRot.x))),
                math.cos(math.rad(camRot.z)) * math.abs(math.cos(math.rad(camRot.x))),
                math.sin(math.rad(camRot.x))
            )
            
            local right = vector3(
                math.cos(math.rad(camRot.z)),
                math.sin(math.rad(camRot.z)),
                0
            )
            
            local up = vector3(0, 0, 1)
            
            -- Movement speed
            local speed = NoClipSpeed
            if IsControlPressed(0, 21) then -- SHIFT
                speed = speed * 2.0
            elseif IsControlPressed(0, 36) then -- CTRL
                speed = speed * 0.5
            end
            
            -- Apply movement
            local newPos = coords
            
            if IsControlPressed(0, 32) then -- W
                newPos = newPos + forward * speed
            end
            if IsControlPressed(0, 33) then -- S
                newPos = newPos - forward * speed
            end
            if IsControlPressed(0, 34) then -- A
                newPos = newPos - right * speed
            end
            if IsControlPressed(0, 35) then -- D
                newPos = newPos + right * speed
            end
            if IsControlPressed(0, 44) then -- Q
                newPos = newPos + up * speed
            end
            if IsControlPressed(0, 38) then -- E
                newPos = newPos - up * speed
            end
            
            -- Set new position
            SetEntityCoordsNoOffset(ped, newPos.x, newPos.y, newPos.z, false, false, false)
            
            -- Freeze player
            FreezeEntityPosition(ped, true)
            SetEntityCollision(ped, false, false)
        else
            local ped = PlayerPedId()
            FreezeEntityPosition(ped, false)
            SetEntityCollision(ped, true, true)
        end
    end
end)

-- Player death
function OnPlayerDeath()
    -- Save position
    LastPosition = GetEntityCoords(PlayerPedId())
    
    -- Show death screen
    SendNUIMessage({
        action = 'showDeathScreen'
    })
    
    -- Start respawn timer
    Citizen.SetTimeout(5000, function()
        TriggerServerEvent('AdvancedFiveM:Server:PlayerDied')
    end)
end

-- Player respawn
function OnPlayerRespawn()
    -- Hide death screen
    SendNUIMessage({
        action = 'hideDeathScreen'
    })
    
    -- Respawn at hospital or last position
    local spawnPos = Config.Player.spawnPoint
    if LastPosition then
        spawnPos = LastPosition
    end
    
    SetEntityCoords(PlayerPedId(), spawnPos.x, spawnPos.y, spawnPos.z, false, false, false)
    SetEntityHeading(PlayerPedId(), spawnPos.heading)
    
    -- Restore health
    SetEntityHealth(PlayerPedId(), 100)
    SetPedArmour(PlayerPedId(), 0)
end

-- Hunger system
function UpdateHunger()
    if not PlayerData.metadata.hunger then
        PlayerData.metadata.hunger = 100
    end
    
    PlayerData.metadata.hunger = math.max(0, PlayerData.metadata.hunger - 0.01)
    
    if PlayerData.metadata.hunger < 20 then
        ShowNotification('You are hungry', 'warning')
    end
    
    if PlayerData.metadata.hunger <= 0 then
        SetEntityHealth(PlayerPedId(), GetEntityHealth(PlayerPedId()) - 1)
    end
end

-- Thirst system
function UpdateThirst()
    if not PlayerData.metadata.thirst then
        PlayerData.metadata.thirst = 100
    end
    
    PlayerData.metadata.thirst = math.max(0, PlayerData.metadata.thirst - 0.015)
    
    if PlayerData.metadata.thirst < 20 then
        ShowNotification('You are thirsty', 'warning')
    end
    
    if PlayerData.metadata.thirst <= 0 then
        SetEntityHealth(PlayerPedId(), GetEntityHealth(PlayerPedId()) - 1)
    end
end

-- Stress system
function UpdateStress()
    if not PlayerData.metadata.stress then
        PlayerData.metadata.stress = 0
    end
    
    -- Reduce stress over time
    PlayerData.metadata.stress = math.max(0, PlayerData.metadata.stress - 0.005)
    
    -- Apply stress effects
    if PlayerData.metadata.stress > 70 then
        -- Screen shake effect
        ShakeGameplayCam('SMALL_EXPLOSION_SHAKE', 0.1)
    end
end

-- Show notification
function ShowNotification(message, type)
    type = type or 'info'
    
    -- Send to NUI
    SendNUIMessage({
        action = 'showNotification',
        message = message,
        type = type
    })
    
    -- Also show as game notification
    if Config.Framework == 'ESX' then
        exports['es_extended']:showNotification(message, type)
    elseif Config.Framework == 'QBCore' then
        exports['qb-core']:Notify(message, type)
    else
        SetNotificationTextEntry('STRING')
        AddTextComponentString(message)
        DrawNotification(false, true)
    end
end

-- Check if admin
function IsAdmin()
    -- This would check with server
    return true -- Placeholder
end

-- Save player data periodically
Citizen.CreateThread(function()
    while true do
        Citizen.Wait(30000) -- 30 seconds
        
        if PlayerData.identifier then
            TriggerServerEvent('AdvancedFiveM:Server:SavePlayerData', PlayerData)
        end
    end
end)

-- NUI callbacks
RegisterNUICallback('closeMenu', function(data, cb)
    CloseMenu()
    cb('ok')
end)

RegisterNUICallback('spawnVehicle', function(data, cb)
    local model = data.model
    
    if model then
        TriggerServerEvent('AdvancedFiveM:Server:SpawnVehicle', model)
    end
    
    cb('ok')
end)

RegisterNUICallback('buyHouse', function(data, cb)
    local houseId = data.houseId
    local price = data.price
    
    if houseId and price then
        TriggerServerEvent('AdvancedFiveM:Server:BuyHouse', houseId, price)
    end
    
    cb('ok')
end)

RegisterNUICallback('transferMoney', function(data, cb)
    local amount = data.amount
    local from = data.from
    local to = data.to
    
    if amount and from and to then
        TriggerServerEvent('AdvancedFiveM:Server:TransferMoney', amount, from, to)
    end
    
    cb('ok')
end)

print('[AdvancedFiveM] Client script loaded successfully')
