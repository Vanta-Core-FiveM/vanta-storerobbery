-- Tests for vanta-storerobbery's server, run with stock Lua 5.4 against fake natives and a fake Vanta Core.
-- Usage (from the repo root): lua tools/test_server.lua
local failures, passes = 0, 0
local realPrint = print
local function check(name, cond, detail)
    if cond then passes = passes + 1 else
        failures = failures + 1
        realPrint('FAIL ' .. name .. (detail ~= nil and (': ' .. tostring(detail)) or ''))
    end
end
print = function() end

local function loadFile(path)
    local f = assert(io.open(path, 'rb'))
    local src = f:read('a'):gsub('`([^`\n]*)`', "joaat('%1')"):gsub('([%w_%.%[%]\'"]+)%s*([%+%-%*/])=%s*', '%1 = %1 %2 ')
    f:close()
    assert(load(src, '@' .. path, 't', _G))()
end

-- ── natives ──
local V = {}
V.__sub = function(a, b) return setmetatable({ x = a.x - b.x, y = a.y - b.y, z = a.z - b.z }, V) end
V.__len = function(v) return math.sqrt(v.x * v.x + v.y * v.y + v.z * v.z) end
function vector3(x, y, z) return setmetatable({ x = x, y = y, z = z }, V) end
local now = 100000
function GetGameTimer() return now end
function CreateThread() end
function SetTimeout(_, fn) fn() end
function GetConvar(_, d) return d end
local rolls, seq = {}, 0
math.random = function(a, b)
    if a == 0 and b then seq = seq + 1 return (seq * 37) % (b + 1) end -- code digits: vary
    if a and b then return a end              -- amounts: always the minimum
    if a then return 1 end
    local r = table.remove(rolls, 1)
    return r or 0.99                           -- chances: fail unless told otherwise
end

local positions = {}
function GetPlayerPed(id) return positions[tonumber(id)] and (1000 + tonumber(id)) or 0 end
function GetEntityCoords(ped) return positions[ped - 1000] end

local sent, alerts, net, callbacks = {}, {}, {}, {}
function TriggerClientEvent(name, target, ...) sent[#sent + 1] = { name = name, target = target, args = { ... } } end
function TriggerEvent(name, ...) if name == 'vanta-policejob:server:Alert' then alerts[#alerts + 1] = { ... } end end
function RegisterNetEvent(name, fn) net[name] = fn end
function AddEventHandler() end
function GetResourceState() return 'missing' end

-- ── fake core and inventory ──
local players, notes, items = {}, {}, {}
local police = 0
local inventory = {
    HasItem = function(_, src, name, n) return ((items[src] or {})[name] or 0) >= (n or 1) end,
    RemoveItem = function(_, src, name, n) items[src][name] = items[src][name] - (n or 1) return true end,
    AddItem = function(_, src, name, n, _, info)
        items[src][name] = (items[src][name] or 0) + n
        items[src]['_info_' .. name] = info
        return true
    end,
}
local Core = {
    Functions = {}, Config = { Integrations = { Inventory = 'vanta-inventory' } },
    Shared = { Items = setmetatable({}, { __index = function(_, k) return { name = k } end }) },
}
function Core.Functions.GetPlayer(id) return players[id] end
function Core.Functions.GetDutyCount(job) return job == 'police' and police or 0 end
function Core.Functions.Notify(id, text, kind) notes[#notes + 1] = { id = id, text = text, kind = kind } end
function Core.Functions.CreateCallback(name, fn) callbacks[name] = fn end
exports = setmetatable({}, {
    __call = function() end,
    __index = function(_, name)
        if name == 'vanta-core' then return { GetCoreObject = function() return Core end } end
        if name == 'vanta-inventory' then return inventory end
    end,
})

local function join(id, pos)
    players[id] = { PlayerData = { citizenid = 'C' .. id } }
    positions[id] = pos
    items[id] = {}
end

local function from(src, name, ...) _G.source = src net[name](...) _G.source = nil end
local function call(src, name, ...)
    local r
    callbacks[name](src, function(v) r = v end, ...)
    return r
end
local function lastNote(id) for i = #notes, 1, -1 do if notes[i].id == id then return notes[i].text end end end
local function broadcast(name, id, robbed)
    for i = #sent, 1, -1 do
        local s = sent[i]
        if s.name == name and s.target == -1 and s.args[1] == id and s.args[2] == robbed then return true end
    end
    return false
end

loadFile('../vanta-core/shared/locale.lua')
loadFile('locales/en.lua')
loadFile('config.lua')
loadFile('server/main.lua')
local SR = StoreRobbery

local REG = Config.Registers[7]   -- 24/7 on Innocence Blvd, safe 5 (keypad)
local SAFE = Config.Safes[5]
join(1, REG.coords)
join(2, REG.coords)
join(3, vector3(0, 0, 0))

-- ── the old holes: none of qb's trusting events or code leaks exist ──
for _, name in ipairs({ 'qb-storerobbery:server:takeMoney', 'qb-storerobbery:server:SafeReward', 'qb-storerobbery:server:setRegisterStatus',
    'qb-storerobbery:server:setSafeStatus', 'qb-storerobbery:server:callCops', 'qb-storerobbery:server:removeLockpick' }) do
    check('no client event ' .. name .. ' (qb paid out, marked spots robbed or sent alerts on the client\'s word)', net[name] == nil)
end
check('no callback hands out safe codes (qb returned them to any client)', callbacks['qb-storerobbery:server:isCombinationRight'] == nil and callbacks['qb-storerobbery:server:getPadlockCombination'] == nil)
local status = call(3, 'vanta-storerobbery:server:Status')
check('the status sent to clients has no codes in it', next(status.registers) == nil and next(status.safes) == nil)
for name in pairs(net) do check('only vanta events: ' .. name, name:find('^vanta%-storerobbery:server:') ~= nil) end

-- ── registers ──
check('no police on duty, no robbery (qb only checked this on the client)', call(1, 'vanta-storerobbery:server:StartRegister', 7, false) == nil and lastNote(1) == Lang:t('error.minimum_police', { value = 2 }))
police = 2
now = now + 5000
check('no lockpick, no robbery (qb never checked the item)', call(1, 'vanta-storerobbery:server:StartRegister', 7, false) == nil and lastNote(1) == Lang:t('error.no_lockpick'))
items[1].lockpick = 2
items[3].lockpick = 1
now = now + 5000
check('not from across the map', call(3, 'vanta-storerobbery:server:StartRegister', 7, false) == nil)
check('an advanced pick you don\'t have is refused', call(1, 'vanta-storerobbery:server:StartRegister', 7, true) == nil)
now = now + 5000
local diff = call(1, 'vanta-storerobbery:server:StartRegister', 7, false)
check('with a lockpick, police on duty and standing at it', diff == 'medium')
check('the police are alerted from the server with the register\'s coords', #alerts == 1 and alerts[1][1] == 1 and alerts[1][3] == REG.coords)
items[2].lockpick = 1
check('someone else can\'t pick the same register meanwhile', call(2, 'vanta-storerobbery:server:StartRegister', 7, false) == nil)
check('the skill check can\'t be answered instantly', call(1, 'vanta-storerobbery:server:PickResult', true) == nil and not SR.RegisterRobbed(7))

now = now + 5000
call(1, 'vanta-storerobbery:server:StartRegister', 7, false)
now = now + 1500
rolls = { 0.1 }
check('a failed skill check opens nothing', call(1, 'vanta-storerobbery:server:PickResult', false) == nil and not SR.RegisterRobbed(7))
check('and the pick can break (rolled on the server)', items[1].lockpick == 1 and lastNote(1) == Lang:t('error.you_broke_the_lock_pick'))
check('one try every few seconds', call(1, 'vanta-storerobbery:server:StartRegister', 7, false) == nil)

now = now + Config.Register.RetryDelay
call(1, 'vanta-storerobbery:server:StartRegister', 7, false)
now = now + 1500
local duration = call(1, 'vanta-storerobbery:server:PickResult', true)
check('a good skill check opens it and the server sets the time', duration == Config.Register.EmptyTime)
check('the register is robbed for everyone (server state)', SR.RegisterRobbed(7) and broadcast('vanta-storerobbery:client:Register', 7, true))
from(1, 'vanta-storerobbery:server:FinishRegister')
check('emptying it can\'t be skipped (qb paid whenever the client said done)', (items[1].markedbills or 0) == 0)
call(1, 'vanta-storerobbery:server:StartRegister', 7, false)
now = now + 5000
check('a robbed register can\'t be robbed again', call(2, 'vanta-storerobbery:server:StartRegister', 7, false) == nil)

-- again, properly, with the sticky note
SR.Tick()
now = now + Config.Register.Cooldown
SR.Tick()
check('after the cooldown it\'s full again', not SR.RegisterRobbed(7) and broadcast('vanta-storerobbery:client:Register', 7, false))
call(1, 'vanta-storerobbery:server:StartRegister', 7, false)
now = now + 1500
call(1, 'vanta-storerobbery:server:PickResult', true)
now = now + Config.Register.EmptyTime
positions[1] = vector3(50, 0, 0)
from(1, 'vanta-storerobbery:server:FinishRegister')
check('walking off before it\'s empty pays nothing', (items[1].markedbills or 0) == 0)
now = now + Config.Register.Cooldown
SR.Tick()
positions[1] = REG.coords
call(1, 'vanta-storerobbery:server:StartRegister', 7, false)
now = now + 1500
call(1, 'vanta-storerobbery:server:PickResult', true)
now = now + Config.Register.EmptyTime
rolls = { 0.05 } -- the sticky note
from(1, 'vanta-storerobbery:server:FinishRegister')
check('after the time: marked bills, amounts from the server config', items[1].markedbills == Config.Register.Bags.min and items[1]._info_markedbills.worth == Config.Register.Worth.min)
check('and the sticky note has the store safe\'s real code', items[1].stickynote == 1 and items[1]._info_stickynote.label == Lang:t('text.safe_code') .. SR.Code(5))
from(1, 'vanta-storerobbery:server:FinishRegister')
check('finishing twice pays once', items[1].markedbills == Config.Register.Bags.min)

-- cancelling frees the register for someone else
now = now + Config.Register.Cooldown
SR.Tick()
now = now + 5000
call(2, 'vanta-storerobbery:server:StartRegister', 8, false)
from(2, 'vanta-storerobbery:server:Cancel')
now = now + 5000
check('a cancelled attempt frees the register', call(1, 'vanta-storerobbery:server:StartRegister', 8, false) ~= nil)
from(1, 'vanta-storerobbery:server:Cancel')

-- ── safes ──
positions[1] = SAFE.coords
positions[2] = SAFE.coords
police = 0
check('no police, no safe', call(1, 'vanta-storerobbery:server:StartSafe', 5) == nil)
police = 3
check('not from far away', call(3, 'vanta-storerobbery:server:StartSafe', 5) == nil)
check('the server says which pad to show', call(1, 'vanta-storerobbery:server:StartSafe', 5) == 'keypad')
local code = SR.Code(5)
check('a code typed instantly isn\'t accepted', call(1, 'vanta-storerobbery:server:TryCode', code) == false and not SR.SafeRobbed(5))
check('TryCode without opening the pad does nothing', call(1, 'vanta-storerobbery:server:TryCode', code) == false)
local before = #alerts
for i = 1, Config.Safe.MaxAttempts do
    call(1, 'vanta-storerobbery:server:StartSafe', 5)
    now = now + Config.Safe.MinTime
    call(1, 'vanta-storerobbery:server:TryCode', code == '0000' and '1111' or '0000')
end
check('wrong codes alert the police each time', #alerts - before == Config.Safe.MaxAttempts)
check('after ' .. Config.Safe.MaxAttempts .. ' wrong codes you\'re locked out (no guessing 10000 codes)', call(1, 'vanta-storerobbery:server:StartSafe', 5) == nil and lastNote(1) == Lang:t('error.locked_out'))
check('someone else still has their tries', call(2, 'vanta-storerobbery:server:StartSafe', 5) == 'keypad')
now = now + Config.Safe.MinTime
check('the right code opens it', call(2, 'vanta-storerobbery:server:TryCode', code) == true)
check('and pays from the server config', items[2].markedbills == Config.Safe.Bags.min)
check('the safe is robbed for everyone', SR.SafeRobbed(5) and broadcast('vanta-storerobbery:client:Safe', 5, true))
check('and gets a new code (old sticky notes stop working)', SR.Code(5) ~= code)
check('a robbed safe can\'t be opened again', call(2, 'vanta-storerobbery:server:StartSafe', 5) == nil)
now = now + Config.Safe.Cooldown.max * 60000
SR.Tick()
check('it fills up again after its cooldown', not SR.SafeRobbed(5))

-- padlocks: three numbers
positions[1] = Config.Safes[2].coords
SR.RotateCodes()
check('padlock codes look like 12-34-56', SR.CodeLabel(2):match('^%d%d%-%d%d%-%d%d$') ~= nil)
check('the padlock pad', call(1, 'vanta-storerobbery:server:StartSafe', 2) == 'padlock')
now = now + Config.Safe.MinTime
rolls = { 0.05, 0.005 } -- both extras
check('the padlock code works typed with dashes', call(1, 'vanta-storerobbery:server:TryCode', SR.CodeLabel(2)) == true)
check('extra loot is rolled on the server', items[1].rolex == Config.Safe.Extra[1].min and items[1].goldbar == 1)
check('a code can only be a string or number', SR.TryCode(1, { 1, 2 }) == false)

-- ── the client files at least parse (they need the game to run) ──
for _, file in ipairs({ 'client/main.lua', 'lib/client.lua', 'lib/zones.lua', 'fxmanifest.lua' }) do
    local f = assert(io.open(file, 'rb'))
    local ok, err = load(f:read('a'), '@' .. file)
    f:close()
    check('syntax ' .. file, ok ~= nil, err)
end

-- ── every text key exists ──
for _, file in ipairs({ 'server/main.lua', 'client/main.lua', 'lib/client.lua' }) do
    local f = assert(io.open(file, 'rb'))
    local src = f:read('a')
    f:close()
    for key in src:gmatch("Lang:t%('([%w_%.]+)'") do
        if key:sub(-1) ~= '.' then check('English has ' .. key, Lang:t(key) ~= key) end
    end
end

realPrint(('%d passed, %d failed'):format(passes, failures))
os.exit(failures == 0 and 0 or 1)
