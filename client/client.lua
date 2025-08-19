function Debug(msg)
    if not Config.Debug then
        return
    end
    local output = type(msg) == 'table' and json.encode(msg, {
        indent = true
    }) or tostring(msg)
    print('^1[^2DEBUG^1]^3 ' .. output .. '^0')
end

local function openMultiJob()
    lib.callback('domas_multijob:getPlayerJobs', false, function(playerJobs)

        if not playerJobs or #playerJobs == 0 then
            Notify(Config.Text['job_no'], 'info')
            return
        end

        SetNuiFocus(true, true)
        SendNUIMessage({
            action = 'open',
            jobs = playerJobs,
            defaultJob = Config.DefaultJob
        })

    end)
end

RegisterNetEvent('domas_multijob:refresh')
AddEventHandler('domas_multijob:refresh', function()
    openMultiJob()
end)

RegisterCommand(Config.OpenMultiJobCommand, openMultiJob)
RegisterKeyMapping(Config.OpenMultiJobCommand, 'Open Multi Job menu', 'keyboard', Config.OpenMultiJobKey)

RegisterNUICallback('nuiClose', function(_, cb)
    SetNuiFocus(false, false)
    cb('ok')
end)

RegisterNUICallback('equipJob', function(data, cb)
    TriggerServerEvent('domas_multijob:equipJob', data.job)
    cb('ok')
end)

RegisterNUICallback('removeJob', function(data, cb)
    TriggerServerEvent('domas_multijob:removeJob', data.job)
    cb('ok')
end)

RegisterNetEvent('domas_multijob:notify', function(text, type)
    Notify(text, type)
end)

function Notify(text, type)
    lib.notify({
        title = 'Domas Multi job',
        description = text,
        type = type
    })
end

-- Shared dependency loader
local function GetFrameworkPlayerData()
    if Config.Framework == 'esx' then
        local ESX = exports['es_extended']:getSharedObject()
        return ESX.GetPlayerData()
    elseif Config.Framework == 'qb' then
        local QBCore = exports['qb-core']:GetCoreObject()
        return QBCore.Functions.GetPlayerData()
    end
end

-- Unified job update handler
function UpdatePlayerJob(sourceEvent)
    local playerData = GetFrameworkPlayerData()
    if not playerData or not playerData.job then
        Debug(('[domas_multijob] Failed to fetch player data on job update (%s)'):format(sourceEvent))
        return
    end

    local job = playerData.job.name
    local grade = (Config.Framework == 'esx') and playerData.job.grade or playerData.job.grade.level

    Debug(('[domas_multijob] Job updated via %s → job: %s, grade: %s'):format(sourceEvent, job, grade))

    -- Trigger server to sync/update job state
    TriggerServerEvent('domas_multijob:onJobUpdated', job, grade)
end

-- Listen for native job update events
RegisterNetEvent('esx:setJob')
AddEventHandler('esx:setJob', function(job)
    UpdatePlayerJob('esx:setJob')
end)

RegisterNetEvent('QBCore:Client:OnJobUpdate')
AddEventHandler('QBCore:Client:OnJobUpdate', function(jobInfo)
    UpdatePlayerJob('QBCore:Client:OnJobUpdate')
end)
