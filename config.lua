Config = {}

-- vanta-target is used when it's installed (set the UseTarget convar to false for [E] prompts instead)
Config.UseTarget = GetConvar('UseTarget', 'true') ~= 'false' and GetResourceState('vanta-target') ~= 'missing'

Config.MinimumPolice = 2               -- police on duty needed to rob a register or a safe
Config.PoliceJob = 'police'            -- counted with Core.Functions.GetDutyCount
-- Sent on the server as TriggerEvent(Config.PoliceAlertEvent, source, message, coords) (vanta-policejob listens)
Config.PoliceAlertEvent = 'vanta-policejob:server:Alert'
Config.AlertCooldown = 5 * 60 * 1000   -- ms: one alert per store in this time

-- ── Cash registers (use a lockpick or advanced lockpick next to one) ──────
Config.Register = {
    Distance = 1.5,                    -- how close you must stand (the server allows a little more for lag)
    EmptyTime = 25000,                 -- ms to empty it once it's open
    Cooldown = 30 * 60 * 1000,         -- ms before a robbed register can be robbed again
    RetryDelay = 3000,                 -- ms between lockpick attempts per player
    Difficulty = { lockpick = 'medium', advancedlockpick = 'easy' },
    BreakChance = { lockpick = 0.4, advancedlockpick = 0.2 }, -- chance the pick breaks when the skill check fails
    Bags = { min = 1, max = 3 },       -- bags of marked bills
    Worth = { min = 250, max = 450 },  -- worth of each bag
    StickyNoteChance = 0.10,           -- chance to find the store safe's code on a sticky note
}

-- ── Safes (enter the code: 4 digits on a keypad, 3 numbers on a padlock) ──
Config.Safe = {
    Distance = 1.5,
    MinTime = 2000,                    -- ms between opening the keypad and a code being accepted
    MaxAttempts = 3,                   -- wrong codes per player per safe before they're locked out (until the code changes)
    Cooldown = { min = 40, max = 80 }, -- minutes before a robbed safe is full again
    CodeRotation = 40,                 -- minutes between new codes for every safe (a robbed safe gets a new one at once)
    Bags = { min = 1, max = 3 },
    Worth = { min = 250, max = 450 },
    -- Extra loot, each rolled on its own
    Extra = {
        { item = 'rolex', chance = 0.10, min = 3, max = 7 },
        { item = 'goldbar', chance = 0.01, min = 1, max = 1 },
    },
}

Config.Registers = {
    [1] = { coords = vector3(-47.24, -1757.65, 29.53), safe = 1, camId = 4 },
    [2] = { coords = vector3(-48.58, -1759.21, 29.59), safe = 1, camId = 4 },
    [3] = { coords = vector3(-1486.26, -378.0, 40.16), safe = 2, camId = 5 },
    [4] = { coords = vector3(-1222.03, -908.32, 12.32), safe = 3, camId = 6 },
    [5] = { coords = vector3(-706.08, -915.42, 19.21), safe = 4, camId = 7 },
    [6] = { coords = vector3(-706.16, -913.5, 19.21), safe = 4, camId = 7 },
    [7] = { coords = vector3(24.47, -1344.99, 29.49), safe = 5, camId = 8 },
    [8] = { coords = vector3(24.45, -1347.37, 29.49), safe = 5, camId = 8 },
    [9] = { coords = vector3(1134.15, -982.53, 46.41), safe = 6, camId = 9 },
    [10] = { coords = vector3(1165.05, -324.49, 69.2), safe = 7, camId = 10 },
    [11] = { coords = vector3(1164.7, -322.58, 69.2), safe = 7, camId = 10 },
    [12] = { coords = vector3(373.14, 328.62, 103.56), safe = 8, camId = 11 },
    [13] = { coords = vector3(372.57, 326.42, 103.56), safe = 8, camId = 11 },
    [14] = { coords = vector3(-1818.9, 792.9, 138.08), safe = 9, camId = 12 },
    [15] = { coords = vector3(-1820.17, 794.28, 138.08), safe = 9, camId = 12 },
    [16] = { coords = vector3(-2966.46, 390.89, 15.04), safe = 10, camId = 13 },
    [17] = { coords = vector3(-3041.14, 583.87, 7.9), safe = 11, camId = 14 },
    [18] = { coords = vector3(-3038.92, 584.5, 7.9), safe = 11, camId = 14 },
    [19] = { coords = vector3(-3244.56, 1000.14, 12.83), safe = 12, camId = 15 },
    [20] = { coords = vector3(-3242.24, 999.98, 12.83), safe = 12, camId = 15 },
    [21] = { coords = vector3(549.42, 2669.06, 42.15), safe = 13, camId = 16 },
    [22] = { coords = vector3(549.05, 2671.39, 42.15), safe = 13, camId = 16 },
    [23] = { coords = vector3(1165.9, 2710.81, 38.15), safe = 14, camId = 17 },
    [24] = { coords = vector3(2676.02, 3280.52, 55.24), safe = 15, camId = 18 },
    [25] = { coords = vector3(2678.07, 3279.39, 55.24), safe = 15, camId = 18 },
    [26] = { coords = vector3(1958.96, 3741.98, 32.34), safe = 16, camId = 19 },
    [27] = { coords = vector3(1960.13, 3740.0, 32.34), safe = 16, camId = 19 },
    [28] = { coords = vector3(1728.86, 6417.26, 35.03), safe = 17, camId = 20 },
    [29] = { coords = vector3(1727.85, 6415.14, 35.03), safe = 17, camId = 20 },
    [30] = { coords = vector3(-161.07, 6321.23, 31.5), safe = 18, camId = 27 },
    [31] = { coords = vector3(160.52, 6641.74, 31.6), safe = 19, camId = 28 },
    [32] = { coords = vector3(162.16, 6643.22, 31.6), safe = 19, camId = 29 },
}

Config.Safes = {
    [1] = { coords = vector3(-43.43, -1748.3, 29.42), type = 'keypad', camId = 4 },
    [2] = { coords = vector3(-1478.94, -375.5, 39.16), type = 'padlock', camId = 5 },
    [3] = { coords = vector3(-1220.85, -916.05, 11.32), type = 'padlock', camId = 6 },
    [4] = { coords = vector3(-709.74, -904.15, 19.21), type = 'keypad', camId = 7 },
    [5] = { coords = vector3(28.21, -1339.14, 29.49), type = 'keypad', camId = 8 },
    [6] = { coords = vector3(1126.77, -980.1, 45.41), type = 'padlock', camId = 9 },
    [7] = { coords = vector3(1159.46, -314.05, 69.2), type = 'keypad', camId = 10 },
    [8] = { coords = vector3(378.17, 333.44, 103.56), type = 'keypad', camId = 11 },
    [9] = { coords = vector3(-1829.27, 798.76, 138.19), type = 'keypad', camId = 12 },
    [10] = { coords = vector3(-2959.64, 387.08, 14.04), type = 'padlock', camId = 13 },
    [11] = { coords = vector3(-3047.88, 585.61, 7.9), type = 'keypad', camId = 14 },
    [12] = { coords = vector3(-3250.02, 1004.43, 12.83), type = 'keypad', camId = 15 },
    [13] = { coords = vector3(546.41, 2662.8, 42.15), type = 'keypad', camId = 16 },
    [14] = { coords = vector3(1169.31, 2717.79, 37.15), type = 'padlock', camId = 17 },
    [15] = { coords = vector3(2672.69, 3286.63, 55.24), type = 'keypad', camId = 18 },
    [16] = { coords = vector3(1959.26, 3748.92, 32.34), type = 'keypad', camId = 19 },
    [17] = { coords = vector3(1734.78, 6420.84, 35.03), type = 'keypad', camId = 20 },
    [18] = { coords = vector3(-168.40, 6318.80, 30.58), type = 'padlock', camId = 27 },
    [19] = { coords = vector3(168.95, 6644.74, 31.70), type = 'keypad', camId = 30 },
}
