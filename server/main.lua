-- vanta-storerobbery server. It owns every register and safe: whether it's been robbed and until when, the
-- safe codes, who is working on what, and every reward. Clients only ask to start a step and say when it's
-- done; the server checks police on duty, distance, items, timing and attempts, and rolls the loot itself.

Core = exports['vanta-core']:GetCoreObject()
AddEventHandler('Vanta:Server:UpdateObject', function() Core = exports['vanta-core']:GetCoreObject() end)

local registers = {} -- [id] = { robbedUntil = ms, busyBy = src }
local safes = {}     -- [id] = { robbedUntil = ms, code = 'digits', attempts = { [citizenid] = n } }
local pending = {}   -- [src] = { kind = 'pick'|'empty'|'safe', id, startedAt, duration, item }
local lastTry = {}   -- [src] = ms of the last lockpick attempt
local alertAt = {}   -- [safe id (one per store)] = ms

local SR = {}
StoreRobbery = SR -- for the tests

local function now() return GetGameTimer() end
local function inventory() return exports[Core.Config.Integrations and Core.Config.Integrations.Inventory or 'vanta-inventory'] end

local function notify(src, key, kind, subs)
    Core.Functions.Notify(src, Lang:t(key, subs), kind or 'primary')
end

local function itemBox(src, name, kind)
    local item = Core.Shared.Items[name]
    if item then TriggerClientEvent('vanta-inventory:client:ItemBox', src, item, kind) end
end

local function hasItem(src, name)
    local ok, has = pcall(function() return inventory():HasItem(src, name, 1) end)
    return ok and has == true
end

local function addItem(src, name, amount, info)
    local ok, added = pcall(function() return inventory():AddItem(src, name, amount, false, info, 'vanta-storerobbery') end)
    if ok and added then itemBox(src, name, 'add') end
    return ok and added
end

local function stress(src, amount)
    if GetResourceState('vanta-hud') == 'started' then
        pcall(function() exports['vanta-hud']:GainStress(src, amount) end)
    end
end

--- Is the player standing within `distance` (plus a little for lag) of coords?
local function near(src, coords, distance)
    local ped = GetPlayerPed(src)
    if not ped or ped == 0 then return false end
    return #(GetEntityCoords(ped) - coords) <= distance + 1.0
end

local function enoughPolice(src)
    if Core.Functions.GetDutyCount(Config.PoliceJob) >= Config.MinimumPolice then return true end
    notify(src, 'error.minimum_police', 'error', { value = Config.MinimumPolice })
    return false
end

local function alert(src, safeId, coords, camId)
    local t = now()
    if alertAt[safeId] and t - alertAt[safeId] < Config.AlertCooldown then return end
    alertAt[safeId] = t
    TriggerEvent(Config.PoliceAlertEvent, src, Lang:t('email.someone_is_trying_to_rob_a_store', { cameraId1 = camId }), coords)
end

-- ── Safe codes ─────────────────────────────────────────────────────────────

local function newCode(safe)
    if safe.type == 'padlock' then
        return ('%02d%02d%02d'):format(math.random(0, 99), math.random(0, 99), math.random(0, 99))
    end
    return ('%04d'):format(math.random(0, 9999))
end

--- The code as players see it: 1234 for a keypad, 12-34-56 for a padlock.
function SR.CodeLabel(id)
    local code = safes[id].code
    if Config.Safes[id].type == 'padlock' then return code:sub(1, 2) .. '-' .. code:sub(3, 4) .. '-' .. code:sub(5, 6) end
    return code
end

function SR.NewCode(id)
    safes[id].code = newCode(Config.Safes[id])
    safes[id].attempts = {} -- a new code gives everyone their tries back
end

function SR.RotateCodes()
    for id in pairs(Config.Safes) do SR.NewCode(id) end
end

for id in pairs(Config.Safes) do safes[id] = { robbedUntil = 0 } end
for id in pairs(Config.Registers) do registers[id] = { robbedUntil = 0 } end
SR.RotateCodes()

function SR.RegisterRobbed(id) return registers[id] ~= nil and registers[id].robbedUntil > now() end
function SR.SafeRobbed(id) return safes[id] ~= nil and safes[id].robbedUntil > now() end
function SR.Code(id) return safes[id] and safes[id].code end -- for the tests

-- ── Registers ──────────────────────────────────────────────────────────────

--- Starts lockpicking a register. Returns the skill check difficulty, or nil if not allowed.
function SR.StartRegister(src, id, advanced)
    local reg = Config.Registers[id]
    local state = registers[id]
    if not reg or pending[src] then return nil end
    if lastTry[src] and now() - lastTry[src] < Config.Register.RetryDelay then return nil end
    if not near(src, reg.coords, Config.Register.Distance) then return nil end
    if SR.RegisterRobbed(id) then return notify(src, 'text.the_cash_register_is_empty', 'error') end
    if state.busyBy and state.busyBy ~= src then return notify(src, 'error.in_use', 'error') end
    if not enoughPolice(src) then return nil end
    local item = advanced and 'advancedlockpick' or 'lockpick'
    if not hasItem(src, item) then return notify(src, 'error.no_lockpick', 'error') end
    lastTry[src] = now()
    state.busyBy = src
    pending[src] = { kind = 'pick', id = id, startedAt = now(), duration = 1500, item = item } -- the skill check takes at least this long
    alert(src, reg.safe, reg.coords, reg.camId)
    return Config.Register.Difficulty[item] or 'medium'
end

--- The skill check is over. On success the register opens and emptying starts: returns its duration.
function SR.PickResult(src, success)
    local p = pending[src]
    if not p or p.kind ~= 'pick' then return nil end
    pending[src] = nil
    local reg, state = Config.Registers[p.id], registers[p.id]
    state.busyBy = nil
    if now() - p.startedAt < p.duration - 300 then return nil end -- answered faster than the check can be played
    if not near(src, reg.coords, Config.Register.Distance) or SR.RegisterRobbed(p.id) then return nil end
    if success ~= true then
        -- a failed pick can break, decided here (and the item must still be there to break)
        if math.random() <= (Config.Register.BreakChance[p.item] or 0.4) and hasItem(src, p.item) then
            pcall(function() inventory():RemoveItem(src, p.item, 1, false, 'vanta-storerobbery:lockpick') end)
            itemBox(src, p.item, 'remove')
            notify(src, 'error.you_broke_the_lock_pick', 'error')
        end
        return nil
    end
    if not hasItem(src, p.item) then return nil end -- dropped the pick halfway
    state.robbedUntil = now() + Config.Register.Cooldown
    state.busyBy = src
    pending[src] = { kind = 'empty', id = p.id, startedAt = now(), duration = Config.Register.EmptyTime }
    TriggerClientEvent('vanta-storerobbery:client:Register', -1, p.id, true)
    stress(src, math.random(1, 3))
    return Config.Register.EmptyTime
end

--- Emptying is done: pays out if the time has passed and the player is still at the register.
function SR.FinishRegister(src)
    local p = pending[src]
    if not p or p.kind ~= 'empty' then return false end
    pending[src] = nil
    local reg, state = Config.Registers[p.id], registers[p.id]
    state.busyBy = nil
    if now() - p.startedAt < p.duration - 300 then return false end
    if not near(src, reg.coords, Config.Register.Distance) then return false end
    local R = Config.Register
    addItem(src, 'markedbills', math.random(R.Bags.min, R.Bags.max), { worth = math.random(R.Worth.min, R.Worth.max) })
    if math.random() <= R.StickyNoteChance and Config.Safes[reg.safe] then
        addItem(src, 'stickynote', 1, { label = Lang:t('text.safe_code') .. SR.CodeLabel(reg.safe) })
    end
    return true
end

-- ── Safes ──────────────────────────────────────────────────────────────────

local function attemptsLeft(src, id)
    local Player = Core.Functions.GetPlayer(src)
    local cid = Player and Player.PlayerData.citizenid
    if not cid then return 0, nil end
    return Config.Safe.MaxAttempts - (safes[id].attempts[cid] or 0), cid
end

--- Opens the code entry for a safe. Returns its type ('keypad' or 'padlock'), or nil if not allowed.
function SR.StartSafe(src, id)
    local safe = Config.Safes[id]
    if not safe or pending[src] then return nil end
    if not near(src, safe.coords, Config.Safe.Distance) then return nil end
    if SR.SafeRobbed(id) then return notify(src, 'text.safe_opened', 'error') end
    if attemptsLeft(src, id) <= 0 then return notify(src, 'error.locked_out', 'error') end
    if not enoughPolice(src) then return nil end
    pending[src] = { kind = 'safe', id = id, startedAt = now() }
    alert(src, id, safe.coords, safe.camId)
    stress(src, math.random(1, 3))
    return safe.type
end

--- A code was entered. Right: the safe is emptied and the player paid. Wrong: one try used, police alerted.
function SR.TryCode(src, code)
    local p = pending[src]
    if not p or p.kind ~= 'safe' then return false end
    pending[src] = nil
    local id, safe = p.id, Config.Safes[p.id]
    if now() - p.startedAt < Config.Safe.MinTime then return false end
    if not near(src, safe.coords, Config.Safe.Distance) or SR.SafeRobbed(id) then return false end
    local left, cid = attemptsLeft(src, id)
    if left <= 0 then return false end
    local digits = type(code) == 'string' and code:gsub('%D', '') or (type(code) == 'number' and tostring(math.floor(code)) or '')
    if digits ~= safes[id].code then
        safes[id].attempts[cid] = (safes[id].attempts[cid] or 0) + 1
        alertAt[id] = nil -- a wrong code always trips the alarm
        alert(src, id, safe.coords, safe.camId)
        notify(src, 'error.wrong_code', 'error', { value = left - 1 })
        return false
    end
    safes[id].robbedUntil = now() + math.random(Config.Safe.Cooldown.min, Config.Safe.Cooldown.max) * 60000
    SR.NewCode(id) -- old sticky notes stop working
    TriggerClientEvent('vanta-storerobbery:client:Safe', -1, id, true)
    local S = Config.Safe
    addItem(src, 'markedbills', math.random(S.Bags.min, S.Bags.max), { worth = math.random(S.Worth.min, S.Worth.max) })
    for _, extra in ipairs(S.Extra) do
        if math.random() <= extra.chance then addItem(src, extra.item, math.random(extra.min, extra.max)) end
    end
    return true
end

function SR.Cancel(src)
    local p = pending[src]
    pending[src] = nil
    if p and registers[p.id] and p.kind ~= 'safe' and registers[p.id].busyBy == src then registers[p.id].busyBy = nil end
end

--- Registers and safes whose time is up become robbable again (and every client hears about it).
function SR.Tick()
    local t = now()
    for id, state in pairs(registers) do
        if state.robbedUntil ~= 0 and state.robbedUntil <= t then
            state.robbedUntil = 0
            TriggerClientEvent('vanta-storerobbery:client:Register', -1, id, false)
        end
    end
    for id, state in pairs(safes) do
        if state.robbedUntil ~= 0 and state.robbedUntil <= t then
            state.robbedUntil = 0
            TriggerClientEvent('vanta-storerobbery:client:Safe', -1, id, false)
        end
    end
end

function SR.Status()
    local status = { registers = {}, safes = {} }
    for id in pairs(registers) do if SR.RegisterRobbed(id) then status.registers[id] = true end end
    for id in pairs(safes) do if SR.SafeRobbed(id) then status.safes[id] = true end end
    return status
end

CreateThread(function()
    while true do
        Wait(10000)
        SR.Tick()
    end
end)

CreateThread(function()
    while true do
        Wait(Config.Safe.CodeRotation * 60000)
        SR.RotateCodes()
    end
end)

-- ── Events ─────────────────────────────────────────────────────────────────

Core.Functions.CreateCallback('vanta-storerobbery:server:Status', function(_, cb) cb(SR.Status()) end)

Core.Functions.CreateCallback('vanta-storerobbery:server:StartRegister', function(source, cb, id, advanced)
    cb(SR.StartRegister(source, tonumber(id), advanced == true))
end)

Core.Functions.CreateCallback('vanta-storerobbery:server:PickResult', function(source, cb, success)
    cb(SR.PickResult(source, success == true))
end)

RegisterNetEvent('vanta-storerobbery:server:FinishRegister', function()
    SR.FinishRegister(source)
end)

Core.Functions.CreateCallback('vanta-storerobbery:server:StartSafe', function(source, cb, id)
    cb(SR.StartSafe(source, tonumber(id)))
end)

Core.Functions.CreateCallback('vanta-storerobbery:server:TryCode', function(source, cb, code)
    cb(SR.TryCode(source, code))
end)

RegisterNetEvent('vanta-storerobbery:server:Cancel', function()
    SR.Cancel(source)
end)

AddEventHandler('playerDropped', function()
    local src = source
    SR.Cancel(src)
    lastTry[src] = nil
end)
