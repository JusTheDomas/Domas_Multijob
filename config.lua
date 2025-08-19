Config = {}

Config.Debug = true

Config.Framework = 'qb' -- qb/esx

Config.VersionCheck = true

Config.MaxJobs = 3

Config.AdminUnlimitedJobs = true

Config.AddJobCommand = 'addjob'
Config.RemoveJobCommand = 'removejob'

Config.OpenMultiJobCommand = 'multijob'
Config.OpenMultiJobKey = 'F6'

Config.DefaultJob = {
    job = 'unemployed',
    grade_level = 0,
    grade_label = 'Unemployed',
}

Config.Text = {
    ['job_added']        = 'Job added successfully!',
    ['new_job_added']    = 'You were hired at a new job!',
    ['job_applied']      = 'Primary job applied!',
    ['no_permission']    = 'You do not have permission.',
    ['usage_add']        = 'Usage: /addjob [id] [job] [grade]',
    ['usage_remove']     = 'Usage: /removejob [id] [job]',
    ['job_not_exist']    = 'This job does not exist.',
    ['grade_not_exist']  = 'That grade does not exist for this job.',
    ['player_offline']   = 'Player is not online.',
    ['job_already_added']= 'Player already has this job.',
    ['job_not_have']     = 'Player does not have this job.',
    ['job_removed']      = 'Job "%s" removed from player ID %d.',
    ['job_deleted']      = 'You left the job.',
    ['job_no']           = 'You don`t have an additional job.',
}