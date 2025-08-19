local ESX = nil
local QBCore = nil

local useESX = nil

if Config.Framework == 'esx' then
    ESX = exports["es_extended"]:getSharedObject()
    useESX = true
elseif Config.Framework == 'qb' then
    QBCore = exports["qb-core"]:GetCoreObject()
end

function Debug(msg)
    if not Config.Debug then return end
    local output = type(msg) == 'table' and json.encode(msg, { indent = true }) or tostring(msg)
    print('^1[^2DEBUG^1]^3 ' .. output .. '^0')
end


-- ---- Get Identifier ----
local function getIdentifier(srcOrStr)
    if type(srcOrStr) == 'string' then return srcOrStr end
    if type(srcOrStr) ~= 'number' then return nil end

    if Config.Framework == 'esx' then
        local xPlayer = ESX.GetPlayerFromId(srcOrStr)
        return xPlayer and xPlayer.getIdentifier()
    elseif Config.Framework == 'qb' then
        local Player = QBCore.Functions.GetPlayer(srcOrStr)
        return Player and Player.PlayerData.citizenid
    end
end

-- ---- Notify helper ----
function Notify(player, text, type)
    -- Safe Notify: avoid nil player id
    if not player or player == 0 then
        print(('[domas_multijob] [%s] %s'):format(type or 'info', text))
        return
    end
    TriggerClientEvent('domas_multijob:notify', player, text, type)
end

-- ---- Salary fetch ----
local function getSalary(jobName, gradeLevel)
    local jobData = useESX and ESX.GetJobs()[jobName] or QBCore.Shared.Jobs[jobName]
    if not jobData then return 0 end

    local grade = jobData.grades[tostring(gradeLevel)] or jobData.grades[tonumber(gradeLevel)]
    return (grade and (grade.salary or grade.payment)) or 0
end

-- ----  Callbacks  ----
lib.callback.register('domas_multijob:getPlayerJobs', function(source)
    local identifier = getIdentifier(source)
    if not identifier then return {} end

    local rows = exports.oxmysql:query_async(
        'SELECT job, job_label, grade_level, grade_label, is_primary FROM domas_multijob WHERE identifier = ?',
        { identifier }
    ) or {}

    for _, row in ipairs(rows) do
        row.salary = getSalary(row.job, row.grade_level)
    end

    return rows
end)

-- ---- Equip Job ----
RegisterNetEvent('domas_multijob:equipJob', function(jobName)
    local src = source
    local identifier = getIdentifier(src)
    if not identifier then return end

    exports.oxmysql:query_async('UPDATE domas_multijob SET is_primary = 0 WHERE identifier = ?', { identifier })
    exports.oxmysql:query_async('UPDATE domas_multijob SET is_primary = 1 WHERE identifier = ? AND job = ?', { identifier, jobName })

    local result = exports.oxmysql:single_async('SELECT grade_level FROM domas_multijob WHERE identifier = ? AND job = ?', { identifier, jobName })
    if not result then return end

    if useESX then
        local xPlayer = ESX.GetPlayerFromId(src)
        if xPlayer then xPlayer.setJob(jobName, tonumber(result.grade_level)) end
    else
        local Player = QBCore.Functions.GetPlayer(src)
        if Player then Player.Functions.SetJob(jobName, result.grade_level) end
    end

    Notify(src, Config.Text['job_applied'], 'success')
end)

-- ---- Remove Job ----
RegisterNetEvent('domas_multijob:removeJob', function(jobName)
    local src = source
    local identifier = getIdentifier(src)
    if not identifier then return end

    exports.oxmysql:query_async('DELETE FROM domas_multijob WHERE identifier = ? AND job = ?', { identifier, jobName })
    TriggerClientEvent('domas_multijob:refresh', src)
    Notify(src, Config.Text['job_deleted'], 'success')
end)

-- ---- Add Job Command ----
RegisterCommand(Config.AddJobCommand, function(src, args)
    if src ~= 0 and not IsPlayerAceAllowed(src, 'domas.multijob.addjob') then
        Notify(src, Config.Text['no_permission'], 'error')
        return
    end

    local targetId = tonumber(args[1])
    local jobName  = tostring(args[2])
    local gradeLvl = tonumber(args[3])

    if not targetId or not jobName or not gradeLvl then
        Notify(src, Config.Text['usage_add'], 'error')
        return
    end

    local jobData = useESX and ESX.GetJobs()[jobName] or QBCore.Shared.Jobs[jobName]
    if not jobData then Notify(src, Config.Text['job_not_exist'], 'error') return end

    local gradeData = jobData.grades[tostring(gradeLvl)] or jobData.grades[tonumber(gradeLvl)]
    if not gradeData then Notify(src, Config.Text['grade_not_exist'], 'error') return end

    local identifier = getIdentifier(targetId)
    if not identifier then Notify(src, Config.Text['player_offline'], 'error') return end

    local exists = exports.oxmysql:single_async('SELECT id FROM domas_multijob WHERE identifier = ? AND job = ?', { identifier, jobName })
    if exists then Notify(src, Config.Text['job_already_added'], 'error') return end

    exports.oxmysql:insert_async('INSERT INTO domas_multijob (identifier, job, job_label, grade_level, grade_label, is_primary) VALUES (?, ?, ?, ?, ?, 0)', {
        identifier, jobName, jobData.label or jobName, gradeLvl, gradeData.label or gradeData.name or 'Unknown'
    })

    Notify(src, Config.Text['job_added'], 'success')
    Notify(targetId, Config.Text['new_job_added'], 'success')
end)

-- ---- Remove Job Command ----
RegisterCommand(Config.RemoveJobCommand, function(src, args)
    if src ~= 0 and not IsPlayerAceAllowed(src, 'domas.multijob.removejob') then
        Notify(src, Config.Text['no_permission'], 'error')
        return
    end

    local targetId = tonumber(args[1])
    local jobName  = tostring(args[2])

    if not targetId or not jobName then
        Notify(src, Config.Text['usage_remove'], 'error')
        return
    end

    local jobData = useESX and ESX.GetJobs()[jobName] or QBCore.Shared.Jobs[jobName]
    if not jobData then Notify(src, Config.Text['job_not_exist'], 'error') return end

    local identifier = getIdentifier(targetId)
    if not identifier then Notify(src, Config.Text['player_offline'], 'error') return end

    local exists = exports.oxmysql:single_async('SELECT id FROM domas_multijob WHERE identifier = ? AND job = ?', { identifier, jobName })
    if not exists then Notify(src, Config.Text['job_not_have'], 'error') return end

    exports.oxmysql:execute_async('DELETE FROM domas_multijob WHERE identifier = ? AND job = ?', { identifier, jobName })
    Notify(src, (Config.Text['job_removed']):format(jobData.label or jobName, targetId), 'success')
end)

-- ---- Export functions ----
local function internalAddJob(identifier, jobName, gradeLvl, force)
    local jobData   = useESX and ESX.GetJobs()[jobName] or QBCore.Shared.Jobs[jobName]
    if not jobData  then return false, 'Job not exists' end

    local gradeData = jobData.grades[tostring(gradeLvl)] or jobData.grades[tonumber(gradeLvl)]
    if not gradeData then return false, 'Grade not exists' end

    if not force and Config.MaxJobs then
        local cnt = exports.oxmysql:scalarSync(
            'SELECT COUNT(*) FROM domas_multijob WHERE identifier = ?', { identifier }) or 0
        if cnt >= Config.MaxJobs then return false, 'MaxJobs reached' end
    end

    if exports.oxmysql:singleSync(
        'SELECT id FROM domas_multijob WHERE identifier = ? AND job = ?',
        { identifier, jobName }) then
        return false, 'Job already added'
    end

    exports.oxmysql:executeSync(
        'INSERT INTO domas_multijob (identifier, job, job_label, grade_level, grade_label, is_primary) VALUES (?, ?, ?, ?, ?, 0)',
        { identifier, jobName, jobData.label or jobName, gradeLvl,
          gradeData.label or gradeData.name or 'Unknown' }
    )
    return true
end



exports('addJobForce', function(srcOrStr, job, grade)
    local id = getIdentifier(srcOrStr)
    if not id then return false, 'Bad identifier' end
    return internalAddJob(id, job, grade, true)
end)

exports('addJob', function(srcOrStr, job, grade)
    local id = getIdentifier(srcOrStr)
    if not id then return false, 'Bad identifier' end
    return internalAddJob(id, job, grade, false)
end)

exports('removeJob', function(srcOrStr, job)
    local id = getIdentifier(srcOrStr)
    if not id then return false, 'Bad identifier' end
    local res = exports.oxmysql:executeSync(
        'DELETE FROM domas_multijob WHERE identifier = ? AND job = ?', { id, job })
    return res and res.affectedRows > 0
end)

exports('getJobCount', function(srcOrStr)
    local id = getIdentifier(srcOrStr)
    if not id then return 0 end
    return tonumber(exports.oxmysql:scalarSync(
        'SELECT COUNT(*) FROM domas_multijob WHERE identifier = ?', { id })) or 0
end)

exports('getJobs', function(srcOrStr)
    local id = getIdentifier(srcOrStr)
    if not id then return {} end
    return exports.oxmysql:fetchSync(
        'SELECT job, job_label, grade_level, grade_label, is_primary FROM domas_multijob WHERE identifier = ?',
        { id }) or {}
end)

exports('hasJob', function(srcOrStr, job)
    local id = getIdentifier(srcOrStr)
    if not id then return false end
    return exports.oxmysql:singleSync(
        'SELECT 1 FROM domas_multijob WHERE identifier = ? AND job = ? LIMIT 1',
        { id, job }) ~= nil
end)

exports('editGrade', function(srcOrStr, job, gradeLevel, gradeLabel)
    local identifier = getIdentifier(srcOrStr)
    if not identifier then return false, 'Bad identifier' end

    local exists = exports.oxmysql:singleSync('SELECT id FROM domas_multijob WHERE identifier = ? AND job = ?', { identifier, job })
    if not exists then return false, 'Job not found for player' end

    local updated = exports.oxmysql:executeSync(
        'UPDATE domas_multijob SET grade_level = ?, grade_label = ? WHERE identifier = ? AND job = ?',
        { gradeLevel, gradeLabel or tostring(gradeLevel), identifier, job }
    )

    return updated and updated.affectedRows > 0
end)



RegisterNetEvent('domas_multijob:onJobUpdated', function(newJob, newGrade)
    local src = source
    local identifier = getIdentifier(src)

    if not identifier then
        Debug(('Could not resolve identifier for player ID %s'):format(src))
        return
    end

    Debug(('Job update triggered for player ID=%s, identifier=%s, job=%s, grade=%s'):format(src, identifier, newJob, newGrade))

    local jobLabel, gradeLabel, framework = "Unknown", tostring(newGrade), "Unknown"

    if useESX then
        framework = "ESX"
        local xPlayer = ESX.GetPlayerFromId(src)
        if not xPlayer then
            Debug(('ESX player not found for ID=%s'):format(src))
            return
        end

        local job = xPlayer.getJob()
        if job and job.name == newJob then
            jobLabel = job.label or newJob
            gradeLabel = job.grade_label or tostring(newGrade)
        end

        Debug(('ESX job data: name=%s, label=%s, grade_label=%s'):format(job.name, jobLabel, gradeLabel))
    else
        framework = "QBCore"
        local Player = QBCore.Functions.GetPlayer(src)
        if not Player then
            Debug(('QBCore player not found for ID=%s'):format(src))
            return
        end

        local jobInfo = QBCore.Shared.Jobs[newJob]
        local gradeInfo = jobInfo and jobInfo.grades[tostring(newGrade)]
        if not jobInfo then
            Debug(('QBCore job definition not found for job: %s'):format(newJob))
            return
        end
        if not gradeInfo then
            Debug(('QBCore grade definition not found for job: %s, grade: %s'):format(newJob, newGrade))
            return
        end

        jobLabel = jobInfo.label or newJob
        gradeLabel = gradeInfo.name or tostring(newGrade)

        Debug(('QBCore job data: job=%s, label=%s, grade_label=%s'):format(newJob, jobLabel, gradeLabel))
    end

    Debug(('Final job state before DB check → job: %s, job_label: %s, grade_level: %s, grade_label: %s'):format(
        newJob, jobLabel, newGrade, gradeLabel
    ))

    local existing = exports.oxmysql:singleSync(
        'SELECT grade_level FROM domas_multijob WHERE identifier = ? AND job = ?',
        { identifier, newJob }
    )

    if existing then
        Debug(('Database entry found. Existing grade: %s | Incoming grade: %s'):format(existing.grade_level, newGrade))

        if tonumber(existing.grade_level) ~= tonumber(newGrade) then
            local affected = exports.oxmysql:executeSync(
                'UPDATE domas_multijob SET grade_level = ?, grade_label = ? WHERE identifier = ? AND job = ?',
                { newGrade, gradeLabel, identifier, newJob }
            )
            Debug(('Grade updated in database. Result: %s'):format(json.encode(affected)))
        else
            Debug('Grade is identical to database value. No update necessary.')
        end
    else
        Debug('No database entry found. Inserting new job record...')
        local inserted = exports.oxmysql:insertSync(
            [[INSERT INTO domas_multijob (identifier, job, job_label, grade_level, grade_label)
              VALUES (?, ?, ?, ?, ?)]],
            { identifier, newJob, jobLabel, newGrade, gradeLabel }
        )
        Debug(('Insert result: %s'):format(json.encode(inserted)))
    end

    Debug('Job update handler finished.\n')
end)







local currentVersion = "1.0"  -- Set your local version here
local githubRawUrl = "https://raw.githubusercontent.com/JusTheDomas/versionchecks/refs/heads/main/multijob/Version.txt"
local changelogUrl = "https://raw.githubusercontent.com/JusTheDomas/versionchecks/main/jobcenter/multijob.txt"

-- Function to compare two version strings
local function compareVersions(version1, version2)
    local function splitVersion(version)
        local parts = {}
        for part in version:gmatch("(%d+)") do
            table.insert(parts, tonumber(part))
        end
        return parts
    end

    local v1 = splitVersion(version1)
    local v2 = splitVersion(version2)

    for i = 1, math.max(#v1, #v2) do
        local part1 = v1[i] or 0
        local part2 = v2[i] or 0
        if part1 < part2 then
            return -1
        elseif part1 > part2 then
            return 1
        end
    end
    return 0
end

local function checkVersion(localVersion)
    PerformHttpRequest(githubRawUrl, function(statusCode, data, headers)
        if statusCode == 200 then
            local latestVersion = data:match("%s*(.-)%s*$")
            if compareVersions(localVersion, latestVersion) >= 0 then
                print("^5Your script is up to date.^0")
            else
                print("^1There is a newer version available: " .. latestVersion .. " Your current version: " .. localVersion .. "^0")
                print("Update it at keymaster now!")
                -- Fetch and display changelog
                PerformHttpRequest(changelogUrl, function(changelogStatus, changelogData, changelogHeaders)
                    if changelogStatus == 200 then
                        print("^5Changelog:")
                        print(changelogData .. '^0')
                    else
                        print("Error fetching changelog:", changelogStatus)
                    end
                end, "GET", "", { ["Content-Type"] = "text/plain" })
            end
        else
            print("Error fetching version:", statusCode)
        end
    end, "GET", "", { ["Content-Type"] = "application/json" })
end

AddEventHandler("onResourceStart", function(resourceName)
    -- Ensure this is only run for this resource
    if GetCurrentResourceName() ~= resourceName then return end

    -- Delay the version check slightly to ensure all systems are loaded
    if Config.VersionCheck then
        SetTimeout(15000, function()  -- 5-second delay to ensure server is ready
            checkVersion(currentVersion)
        end)
    end
end)
