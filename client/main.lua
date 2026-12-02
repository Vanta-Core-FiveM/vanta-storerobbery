-- vanta-storerobbery client: lockpicking registers and entering safe codes. The server decides everything
-- (police on duty, items, distance, timing, codes, loot); this side shows the prompts, the skill check, the
-- code pad and the progress bar.

local robbedRegisters = {} -- [id] = true while empty (the server tells us)
local robbedSafes = {}
local busy = false

local function refresh()
    Core.Functions.TriggerCallback('vanta-storerobbery:server:Status', function(status)
        robbedRegisters = status and status.registers or {}
        robbedSafes = status and status.safes or {}
    end)
end

RegisterNetEvent('Vanta:Client:OnPlayerLoaded', refresh)
AddEventHandler('onResourceStart', function(name)
    if name == GetCurrentResourceName() and LocalPlayer.state.isLoggedIn then refresh() end
end)

RegisterNetEvent('vanta-storerobbery:client:Register', function(id, robbed) robbedRegisters[id] = robbed or nil end)
RegisterNetEvent('vanta-storerobbery:client:Safe', function(id, robbed) robbedSafes[id] = robbed or nil end)

local function fingerprint(chance)
    if math.random() <= chance and not Core.Functions.IsWearingGloves() then
        TriggerServerEvent('evidence:server:CreateFingerDrop', GetEntityCoords(PlayerPedId()))
    end
end

-- ── Registers ──────────────────────────────────────────────────────────────

local function nearestRegister()
    local here = GetEntityCoords(PlayerPedId())
    local best, bestDist
    for id, reg in pairs(Config.Registers) do
        local d = #(here - reg.coords)
        if d <= Config.Register.Distance and (not bestDist or d < bestDist) then best, bestDist = id, d end
    end
    return best
end

-- vanta-smallresources sends this when a lockpick is used. vanta-vehiclekeys listens too: we only act when
-- the player is standing at a register, and it only acts next to a locked vehicle.
RegisterNetEvent('lockpicks:UseLockpick', function(advanced)
    if busy then return end
    local id = nearestRegister()
    if not id then return end
    if robbedRegisters[id] then return Util.Notify(Lang:t('text.the_cash_register_is_empty'), 'error') end
    busy = true
    local difficulty = Core.Functions.TriggerCallback('vanta-storerobbery:server:StartRegister', id, advanced == true)
    if not difficulty then busy = false return end
    fingerprint(1.0)
    local started = GetGameTimer()
    local success = Util.SkillCheck(difficulty, 'Lockpicking')
    local left = 1500 - (GetGameTimer() - started)
    if left > 0 then Wait(left) end
    if not success then fingerprint(0.25) end
    local duration = Core.Functions.TriggerCallback('vanta-storerobbery:server:PickResult', success)
    if not duration then busy = false return end
    Util.Progress({
        name = 'search_register',
        label = Lang:t('text.emptying_the_register'),
        duration = duration,
        disableMovement = true,
        disableCarMovement = true,
        anim = { dict = 'veh@break_in@0h@p_m_one@', clip = 'low_force_entry_ds', flags = 17 },
    }, function()
        TriggerServerEvent('vanta-storerobbery:server:FinishRegister')
        busy = false
    end, function()
        TriggerServerEvent('vanta-storerobbery:server:Cancel')
        Util.Notify(Lang:t('error.process_canceled'), 'error')
        busy = false
    end)
end)

-- "The cash register is empty" over robbed registers you're standing at
CreateThread(function()
    while true do
        local sleep = 1000
        local here = GetEntityCoords(PlayerPedId())
        for id in pairs(robbedRegisters) do
            local reg = Config.Registers[id]
            if reg and #(here - reg.coords) <= 2.0 then
                sleep = 0
                Util.DrawText3D(reg.coords, Lang:t('text.the_cash_register_is_empty'))
            end
        end
        Wait(sleep)
    end
end)

-- ── Safes ──────────────────────────────────────────────────────────────────

local codePromise = nil

RegisterNUICallback('codeDone', function(data, cb)
    cb({})
    if codePromise then
        local code = type(data) == 'table' and type(data.code) == 'string' and data.code or nil
        codePromise:resolve(code)
    end
end)

local function takeAnim()
    local dict = 'amb@prop_human_bum_bin@idle_b'
    if not Util.LoadAnimDict(dict) then return end
    local ped = PlayerPedId()
    TaskPlayAnim(ped, dict, 'idle_d', 8.0, 8.0, -1, 50, 0, false, false, false)
    Wait(2500)
    TaskPlayAnim(ped, dict, 'exit', 8.0, 8.0, -1, 50, 0, false, false, false)
end

local function trySafe(id)
    if busy then return end
    if robbedSafes[id] then return Util.Notify(Lang:t('text.safe_opened'), 'error') end
    busy = true
    local kind = Core.Functions.TriggerCallback('vanta-storerobbery:server:StartSafe', id)
    if not kind then busy = false return end
    fingerprint(0.65)
    local started = GetGameTimer()
    codePromise = promise.new()
    SetNuiFocus(true, true)
    SendNUIMessage({ action = 'code', kind = kind })
    local code = Citizen.Await(codePromise)
    codePromise = nil
    SetNuiFocus(false, false)
    if not code then
        TriggerServerEvent('vanta-storerobbery:server:Cancel')
        busy = false
        return
    end
    local wait = Config.Safe.MinTime - (GetGameTimer() - started)
    if wait > 0 then Wait(wait) end
    if Core.Functions.TriggerCallback('vanta-storerobbery:server:TryCode', code) then
        takeAnim()
    else
        PlaySoundFrontend(-1, 'Place_Prop_Fail', 'DLC_Dmod_Prop_Editor_Sounds', true)
    end
    busy = false
end

CreateThread(function()
    if Config.UseTarget then while GetResourceState('vanta-target') ~= 'started' do Wait(100) end end -- target points need it running
    for id, safe in pairs(Config.Safes) do
        local c = safe.coords
        if Config.UseTarget then
            exports['vanta-target']:AddBoxZone('vanta_storesafe' .. id, c, 1.2, 1.2, { name = 'vanta_storesafe' .. id, heading = 0, minZ = c.z - 1.0, maxZ = c.z + 1.5 }, {
                options = { {
                    icon = 'fas fa-lock',
                    label = Lang:t('text.try_combination_target'),
                    action = function() CreateThread(function() trySafe(id) end) end,
                    canInteract = function() return not robbedSafes[id] and not busy end,
                } },
                distance = Config.Safe.Distance,
            })
        else
            local function show(zone)
                if robbedSafes[id] then return exports['vanta-core']:DrawText(Lang:t('text.safe_opened'), 'left') end
                Util.ShowPrompt(Lang:t('text.try_combination'), function()
                    trySafe(id)
                    if zone.inside then show(zone) end -- still here: show the prompt again
                end)
            end
            Zones.AddBox(c, 2.0, 2.0, { minZ = c.z - 1.0, maxZ = c.z + 1.5 }, show, Util.HidePrompt)
        end
    end
end)

AddEventHandler('onResourceStop', function(name)
    if name ~= GetCurrentResourceName() then return end
    if codePromise then SetNuiFocus(false, false) end
    if Config.UseTarget and GetResourceState('vanta-target') == 'started' then
        for id in pairs(Config.Safes) do exports['vanta-target']:RemoveZone('vanta_storesafe' .. id) end
    end
end)
