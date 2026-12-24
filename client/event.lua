casebox = {}
ispick = {}
cycle = false
cyclelist = {}
cyclelist2 = {}
blipList = {}
oldpos = nil
saveMau = nil
event = false
joinair = nil
hasTeleportedToLobby = false
isDead = false
flyMode = false
isAdmin = false
Isevent = false
joinOpen = false
isFrozenInLobby = false
myTeam = nil
aliveTeamsCount = 0
winningTeamId = nil



local function updateWinningCrateSmoke()
    if not event or aliveTeamsCount ~= 1 then return end

    local particleAsset = 'core'
    RequestNamedPtfxAsset(particleAsset)
    while not HasNamedPtfxAssetLoaded(particleAsset) do
        Wait(0)
    end

    for _, box in pairs(casebox) do
        if box.obj and DoesEntityExist(box.obj) and not box.smokeFx then
            UseParticleFxAssetNextCall(particleAsset)
            box.smokeFx = StartParticleFxLoopedOnEntity(
                'exp_grd_flare', box.obj,
                0.0, 0.0, 0.6,
                0.0, 0.0, 0.0,
                1.5, false, false, false
            )
            if box.smokeFx then
                SetParticleFxLoopedColour(box.smokeFx, 1.0, 0.0, 0.0, false)
            end
        end
    end
end

local function stopBoxSmoke(box)
    if box.smokeFx then
        StopParticleFxLooped(box.smokeFx, false)
        box.smokeFx = nil
    end
end



local function unfreezePlayer()
    if isFrozenInLobby then
        local ped = PlayerPedId()
        FreezeEntityPosition(ped, false)
        SetEntityInvincible(ped, false)
        isFrozenInLobby = false
    end
end

local function isPlayerDownOrDead(wasFlyMode)
    local meta = QBX.PlayerData and QBX.PlayerData.metadata
    if meta and (meta.isdead or meta.inlaststand) then
        return true
    end
    if GetResourceState('qbx_medical') == 'started' then
        if exports.qbx_medical:IsDead() or exports.qbx_medical:IsLaststand() then
            return true
        end
    end
    if not wasFlyMode and isDead then
        return true
    end
    return false
end

local function HoiphucMau()
    if not saveMau then return end
    local stats = saveMau
    saveMau = nil

    local ped = PlayerPedId()
    local maxHp = GetEntityMaxHealth(ped)
    if maxHp < 200 then
        SetEntityMaxHealth(ped, 200)
        maxHp = 200
    end

    local targetHp = math.floor(tonumber(stats.health) or maxHp)
    if targetHp <= 100 then
        targetHp = maxHp
    elseif targetHp > maxHp then
        targetHp = maxHp
    end

    local targetArmour = math.max(0, math.min(100, math.floor(tonumber(stats.armour) or 0)))

    SetEntityHealth(ped, targetHp)
    SetPedArmour(ped, targetArmour)
    TriggerServerEvent('hc_airdrop:server:restoreNeeds', stats.hunger, stats.thirst, targetHp, targetArmour)

    CreateThread(function()
        for _, delay in ipairs({ 400, 1200 }) do
            Wait(delay)
            if LocalPlayer.state.inAirdrop or joinair or isDead then return end
            if isPlayerDownOrDead(false) then return end
            local curPed = PlayerPedId()
            if GetEntityHealth(curPed) > 100 then
                SetEntityHealth(curPed, targetHp)
                SetPedArmour(curPed, targetArmour)
            end
        end
    end)
end

local function getCycleBox(id)
    local numId = tonumber(id)
    if not numId then return nil end
    for _, v in pairs(cyclelist2) do
        if tonumber(v.item) == numId or tonumber(v.id) == numId then
            return v
        end
    end
    return cyclelist2[numId]
end

local function capturePreTeleportState()
    local ped = PlayerPedId()
    local prePos = GetEntityCoords(ped)
    local meta = QBX.PlayerData and QBX.PlayerData.metadata or {}
    local preHunger = meta.hunger ~= nil and meta.hunger or (LocalPlayer.state.hunger ~= nil and LocalPlayer.state.hunger or 100)
    local preThirst = meta.thirst ~= nil and meta.thirst or (LocalPlayer.state.thirst ~= nil and LocalPlayer.state.thirst or 100)
    local preStats = {
        health = GetEntityHealth(ped),
        armour = GetPedArmour(ped),
        hunger = preHunger,
        thirst = preThirst,
    }

    if IsPedInAnyVehicle(ped, false) then
        TaskLeaveVehicle(ped, GetVehiclePedIsIn(ped, false), 16)
        Wait(50)
        ped = PlayerPedId()
    end

    hasTeleportedToLobby = true
    oldpos = prePos
    saveMau = preStats
    Config.ClientSaveSkin()
    LocalPlayer.state:set('inAirdrop', true, true)

    TriggerServerEvent(
        'hc_airdrop:server:confirmTeleported',
        { x = prePos.x, y = prePos.y, z = prePos.z },
        { health = preStats.health, armour = preStats.armour }
    )

    return ped
end

local function teleportPlayerToLobby(targetBox)
    if hasTeleportedToLobby then return end
    targetBox = targetBox or getCycleBox(joinair) or cyclelist2[1]

    local ped = capturePreTeleportState()
    local lobby = Config.Main.lobby_coords
    local offsetX = (math.random(-150, 150) / 100.0)
    local offsetY = (math.random(-150, 150) / 100.0)
    SetEntityCoords(ped, lobby.x + offsetX, lobby.y + offsetY, lobby.z, false, false, false, false)
    SetEntityHeading(ped, lobby.w)
    FreezeEntityPosition(ped, true)
    SetEntityInvincible(ped, true)
    isFrozenInLobby = true

    if targetBox and targetBox.skinuse then
        Config.ClientApplySkin(targetBox.skin_detail)
    end

    Config.ClientAfterJoin()
end

local function restorePlayerAfterAirdrop(savedPos, triggerCollectHook, hideHudAll)
    local wasFlyMode = flyMode
    local wasTeleported = hasTeleportedToLobby or (LocalPlayer.state.inAirdrop == true)

    joinair = nil
    myTeam = nil
    hasTeleportedToLobby = false
    flyMode = false
    isBusy = false
    ispick = {}
    LocalPlayer.state:set('inAirdrop', false, true)
    unfreezePlayer()
    Config.ClientHideTextui()

    if wasFlyMode then
        TriggerServerEvent('hc_airdrop:server:spectateKillfeed', false)
    end

    if not wasTeleported and not wasFlyMode then
        oldpos = nil
        saveMau = nil
        if hideHudAll then
            SendNUIMessage({ action = 'hide_teams' })
        else
            SendNUIMessage({ action = 'left_waiting' })
        end
        return
    end

    SendNUIMessage({ action = 'hide_teams' })

    if isPlayerDownOrDead(wasFlyMode) then
        TriggerEvent(Config.EventRoute['Revive'], true)
        Wait(300)
    end

    isDead = false
    local ped = PlayerPedId()
    SetEntityInvincible(ped, false)
    ResetEntityAlpha(ped)
    SetEntityVisible(ped, true, false)

    if savedPos ~= nil then
        SetEntityCoords(ped, savedPos.x, savedPos.y, savedPos.z, false, false, false, false)
    end

    if triggerCollectHook then
        Config.ClientAfterSomeoneCollectingAirdrop()
    end

    HoiphucMau()
    Config.ClientReloadSkin()
end

local function joinAirdropEvent(targetBox)
    if not cycle or not Isevent then
        return
    end

    if not joinOpen or event then
        Config.ClientNotify('Đã hết thời gian tham gia! Sự kiện hòm thính đã bắt đầu', 'error', 3000)
        return
    end

    if joinair then
        return
    end

    if isPlayerDownOrDead(flyMode) then
        Config.ClientNotify('Bạn không thể tham gia sự kiện khi đang ngất hoặc chết!', 'error', 3000)
        return
    end

    targetBox = targetBox or cyclelist2[1]
    if not targetBox then return end

    local boxCfg = Config.Boxes[tonumber(targetBox.item)]
    local playerJob = QBX.PlayerData and QBX.PlayerData.job and QBX.PlayerData.job.name or nil
    if boxCfg and playerJob and has_value(boxCfg.blacklist_jobs, playerJob) then
        Config.ClientNotify('Nghề nghiệp của bạn không được phép tham gia sự kiện này', 'error', 3000)
        return
    end

    local check, teleportNow = lib.callback.await('reawx:airdrop:getjoin', false, targetBox.location)
    if check then
        joinair = targetBox.item
        SendNUIMessage({ action = 'joined_waiting' })

        if teleportNow then
            teleportPlayerToLobby(targetBox)
        end
    else
        Config.ClientNotify('Không thể tham gia sự kiện hòm thính (đã đủ người)', 'error', 3000)
    end
end

RegisterNetEvent('hc_airdrop:client:prepareTeleport', function()
    if not joinair or hasTeleportedToLobby or flyMode then return end

    local targetBox = getCycleBox(joinair) or cyclelist2[1]
    if isPlayerDownOrDead(false) then
        joinair = nil
        SendNUIMessage({ action = 'left_waiting' })
        if targetBox then
            TriggerServerEvent('reawx:airdrop:leave', targetBox.location)
        end
        Config.ClientNotify('Bạn đang ngất/chết nên không thể dịch chuyển vào sự kiện Hòm Thính!', 'error', 4000)
        return
    end

    teleportPlayerToLobby(targetBox)
end)

RegisterNUICallback('spawnbox', function(data, cb)
    Isevent = true
    local location = data.location
    local id = data.index
    local box = data.box

    local boxs = Config.Boxes[tonumber(data.box)]
    if boxs then
        local model = joaat(boxs.object_name)
        if lib.requestModel(model, 10000) then
            local obj = CreateObjectNoOffset(model, location.x, location.y, location.z, false, false, false)
            FreezeEntityPosition(obj, true)
            if HasCollisionLoadedAroundEntity(obj) then
                PlaceObjectOnGroundProperly(obj)
            end
            SetModelAsNoLongerNeeded(model)

            table.insert(casebox, {
                id = id,
                obj = obj,
                location = vector3(location.x, location.y, location.z),
                event = false,
                box = box,
            })
            updateWinningCrateSmoke()
        end
    end

    ShootSingleBulletBetweenCoords(
        location.x, location.y, location.z,
        location.x - 0.0001, location.y - 0.0001, location.z - 0.0001,
        0, false, joaat('weapon_flare'), 0, true, false, -1.0
    )

    cb('ok')
end)

RegisterNUICallback('startpick', function(data, cb)
    Isevent = true
    for _, k in pairs(casebox) do
        if k.id == data.index then
            k.event = true
            break
        end
    end
    cb('ok')
end)

RegisterNetEvent('hc_airdrop:client:eventStarted', function(counts, aliveTeams, winTeam, maxCounts, matchDuration)
    Isevent = true
    joinOpen = false
    event = true
    aliveTeamsCount = aliveTeams or 0
    winningTeamId = winTeam

    for _, k in pairs(casebox) do
        k.event = true
    end 
    updateWinningCrateSmoke()
    SendNUIMessage({
        action = 'airdrop_started',
        counts = counts,
        maxCounts = maxCounts,
        aliveTeams = aliveTeams,
        winningTeam = winTeam,
        matchDuration = matchDuration,
    })
    
end)

RegisterNetEvent('hc_airdrop:client:matchStart', function(teamId, teamInfo, counts, aliveTeams, winTeam, maxCounts, matchDuration)
    myTeam = teamId
    aliveTeamsCount = aliveTeams or 0
    winningTeamId = winTeam

    local ped
    if not hasTeleportedToLobby and not flyMode then
        ped = capturePreTeleportState()
    else
        ped = PlayerPedId()
    end

    if teamInfo and teamInfo.coords then
        SetEntityCoords(ped, teamInfo.coords.x, teamInfo.coords.y, teamInfo.coords.z, false, false, false, false)
        SetEntityHeading(ped, teamInfo.coords.w or 0.0)
    end

    FreezeEntityPosition(ped, false)
    SetEntityInvincible(ped, false)
    isFrozenInLobby = false

    if Config.Main.change_team_skin ~= false then
        local teamCfg = Config.Main.team_spawns and Config.Main.team_spawns[teamId]
        local teamSkin = (teamCfg and teamCfg.skin) or (teamInfo and teamInfo.skin)
        if teamSkin then
            Config.ClientApplySkin(teamSkin)
        end
    end

    local teamsMeta = {}
    for t = 1, 4 do
        local cfg = Config.Main.team_spawns[t]
        local c = counts[t] or 0
        teamsMeta[t] = {
            id = t,
            name = cfg and cfg.name or ('Đội ' .. t),
            color = cfg and cfg.color or '#ffffff',
            count = c,
            maxCount = (maxCounts and maxCounts[t]) or c,
        }
    end

    SendNUIMessage({
        action = 'match_start',
        myTeam = teamId,
        teams = teamsMeta,
        maxCounts = maxCounts,
        aliveTeams = aliveTeams,
        winningTeam = winTeam,
        matchDuration = matchDuration,
    })
end)

RegisterNetEvent('hc_airdrop:client:updateTeams', function(counts, aliveTeams, winTeam, maxCounts)
    aliveTeamsCount = aliveTeams or 0
    winningTeamId = winTeam
    updateWinningCrateSmoke()
    SendNUIMessage({
        action = 'update_teams',
        counts = counts,
        maxCounts = maxCounts,
        aliveTeams = aliveTeams,
        winningTeam = winTeam,
    })
end)

RegisterNUICallback('join', function(data, cb)
    local targetBox = getCycleBox(data.id)
    joinAirdropEvent(targetBox)
    SetNuiFocus(false, false)
    cb('ok')
end)

RegisterNUICallback('mark', function(data, cb)
    local targetBox = getCycleBox(data.id)
    if targetBox then
        SetNewWaypoint(targetBox.location.x, targetBox.location.y)
    end
    SetNuiFocus(false, false)
    cb('ok')
end)

RegisterNUICallback('view', function(data, cb)
    local targetBox = getCycleBox(data.id)
    if targetBox then
        local player = PlayerPedId()
        oldpos = GetEntityCoords(player)
        SetEntityCoords(player, targetBox.location.x, targetBox.location.y, targetBox.location.z, false, false, false,
            false)
        Wait(100)
        SetEntityInvincible(player, true)
        SetEntityAlpha(player, 102, false)
        flyMode = true
        isDead = true
        joinair = true
        TriggerServerEvent('hc_airdrop:server:spectateKillfeed', true)
    end
    SetNuiFocus(false, false)
    cb('ok')
end)

RegisterNUICallback('leave', function(data, cb)
    local targetBox = getCycleBox(data.id)
    local savedPos = oldpos
    oldpos = nil
    SetNuiFocus(false, false)

    if targetBox then
        TriggerServerEvent('reawx:airdrop:leave', targetBox.location)
    end

    restorePlayerAfterAirdrop(savedPos, false)
    cb('ok')
end)

RegisterNUICallback('createBox', function(data, cb)
    SetNuiFocus(false, false)
    TriggerServerEvent('reawx:airdrop:createBox', data)
    cb('ok')
end)

RegisterNUICallback('deleatbox', function(data, cb)
    if ispick[data.id] then
        if lib.progressActive() then
            lib.cancelProgress()
        end
        ispick[data.id] = false
    end

    for _, k in pairs(casebox) do
        if k.id == data.id then
            stopBoxSmoke(k)
            if DoesEntityExist(k.obj) then
                DeleteEntity(k.obj)
            end
            TriggerEvent('airdrop:dl', k.location)
            TriggerServerEvent('airdrop:dls', k.location)
            break
        end 
    end

    if #casebox < 1 then
        cycle = false
        event = false
    end
    cb('ok')
end)

RegisterNetEvent('air:start', function(data, itemlist)
    if joinair ~= nil or hasTeleportedToLobby or LocalPlayer.state.inAirdrop == true then
        local prevPos = oldpos
        oldpos = nil
        restorePlayerAfterAirdrop(prevPos, false, true)
    else
        unfreezePlayer()
        LocalPlayer.state:set('inAirdrop', false, true)
        SendNUIMessage({ action = 'hide_teams' })
    end
    for _, k in pairs(casebox) do
        stopBoxSmoke(k)
        if k.obj and DoesEntityExist(k.obj) then
            DeleteEntity(k.obj)
        end
    end
    for _, b in pairs(blipList) do
        if b.blip1 then RemoveBlip(b.blip1) end
        if b.blip2 then RemoveBlip(b.blip2) end
    end
    casebox = {}
    ispick = {}
    cycle = false
    cyclelist = {}
    cyclelist2 = {}
    blipList = {}
    oldpos = nil
    event = false
    joinair = nil
    hasTeleportedToLobby = false
    isDead = false
    flyMode = false
    Wait(100)

    Isevent = true
    joinOpen = true
    cycle = true
    cyclelist = itemlist
    cyclelist2 = data

    if Config.Main.enable_blips then
        for _, v in pairs(data) do
            local box = Config.Boxes[tonumber(v.item)]
            if box then
                Wait(100)
                local AirBlip = AddBlipForCoord(v.location.x, v.location.y, v.location.z)
                SetBlipSprite(AirBlip, box.blips.sprite)
                SetBlipColour(AirBlip, box.blips.color)
                SetBlipScale(AirBlip, box.blips.scale)
                SetBlipAsShortRange(AirBlip, false)
                BeginTextCommandSetBlipName('STRING')
                AddTextComponentString(box.blips.title)
                EndTextCommandSetBlipName(AirBlip)

                local AirBlip2 = nil
                if box.blips.zone.enable then
                    AirBlip2 = AddBlipForRadius(v.location.x, v.location.y, v.location.z,
                        Config.Main.marker.initial_radius)
                    SetBlipHighDetail(AirBlip2, true)
                    SetBlipColour(AirBlip2, box.blips.zone.color)
                    SetBlipAlpha(AirBlip2, box.blips.zone.opacity or 60)
                end
                table.insert(blipList, { index = v.location, blip1 = AirBlip, blip2 = AirBlip2 })
            end
        end
    end

    SendNUIMessage({
        action = 'start',
        data = data,
        Locale = Config.Locale.UI,
        Sound = Config.Sound,
        SoundList = Config.SoundList,
    })
end)

RegisterNetEvent('airdorp:event', function(data, itemlist)
    Isevent = true
    cycle = true
    cyclelist = itemlist
    cyclelist2 = data

    local anyStarted = false
    for _, v in pairs(data) do
        if v.fate == 3 then
            anyStarted = true
            break
        end
    end
    joinOpen = not anyStarted
    event = anyStarted

    if Config.Main.enable_blips then
        for _, v in pairs(data) do
            local box = Config.Boxes[tonumber(v.item)]
            if box then
                Wait(100)
                local AirBlip = AddBlipForCoord(v.location.x, v.location.y, v.location.z)
                SetBlipSprite(AirBlip, box.blips.sprite)
                SetBlipColour(AirBlip, box.blips.color)
                SetBlipScale(AirBlip, box.blips.scale)
                SetBlipAsShortRange(AirBlip, false)
                BeginTextCommandSetBlipName('STRING')
                AddTextComponentString(box.blips.title)
                EndTextCommandSetBlipName(AirBlip)

                local AirBlip2 = nil
                if box.blips.zone.enable then
                    AirBlip2 = AddBlipForRadius(v.location.x, v.location.y, v.location.z,
                        Config.Main.marker.initial_radius)
                    SetBlipHighDetail(AirBlip2, true)
                    SetBlipColour(AirBlip2, box.blips.zone.color)
                    SetBlipAlpha(AirBlip2, box.blips.zone.opacity or 60)
                end
                table.insert(blipList, { index = v.location, blip1 = AirBlip, blip2 = AirBlip2 })
            end
        end
    end

    SendNUIMessage({
        action = 'delaybox',
        data = data,
        Locale = Config.Locale.UI,
        Sound = Config.Sound,
        SoundList = Config.SoundList,
    })
end)

RegisterNetEvent('airdorp:updateRole', function(adminStatus)
    isAdmin = adminStatus == true
end)

RegisterNetEvent('airdrop:dl', function(index)
    local targetData = nil
    for _, v in pairs(cyclelist2) do
        if v.location and #(v.location - index) < 1.5 then
            v.isend = true
            targetData = v
            break
        end
    end

    for _, i in pairs(casebox) do
        if #(i.location - index) < 1.5 then
            local local_ped = PlayerPedId()
            local coords = GetEntityCoords(local_ped)
            local shouldRestore = false
            if targetData ~= nil then
                shouldRestore = (#(coords - targetData.location) <= Config.Main.marker.initial_radius) or hasTeleportedToLobby or (joinair ~= nil) or (LocalPlayer.state.inAirdrop == true)
            end
            if DoesEntityExist(i.obj) then
                stopBoxSmoke(i)
                DeleteEntity(i.obj)
            end
            i.event = false
            if shouldRestore then
                local savedPos = oldpos
                oldpos = nil
                restorePlayerAfterAirdrop(savedPos, true, true)
            end
            break
        end
    end

    cyclelist[index] = nil
    Config.ClientHideTextui()

    for a, i in pairs(blipList) do
        if #(i.index - index) < 1.5 then
            if i.blip1 then RemoveBlip(i.blip1) end
            if i.blip2 then RemoveBlip(i.blip2) end
            table.remove(blipList, a)
            break
        end
    end
end)

RegisterNetEvent('air:eventkill', function(index, id, name, deferRestore)
    local targetData = nil
    for _, v in pairs(cyclelist2) do
        if v.location and #(v.location - index) < 1.5 then
            v.isend = true
            targetData = v
            break
        end
    end

    for _, i in pairs(casebox) do
        if #(i.location - index) < 1.5 then
            local shouldRestore = false
            if targetData then
                SendNUIMessage({
                    action = 'anm',
                    name = name,
                    txt = targetData.txt,
                })

                local local_ped = PlayerPedId()
                local coords = GetEntityCoords(local_ped)
                shouldRestore = (#(coords - targetData.location) <= Config.Main.marker.initial_radius) or hasTeleportedToLobby or (joinair ~= nil) or (LocalPlayer.state.inAirdrop == true)
            end

            if DoesEntityExist(i.obj) then
                stopBoxSmoke(i)
                DeleteEntity(i.obj)
            end
            i.event = false
            if shouldRestore and not deferRestore then
                local savedPos = oldpos
                oldpos = nil
                restorePlayerAfterAirdrop(savedPos, true, true)
            end
            break
        end
    end

    cyclelist[index] = nil
    Config.ClientHideTextui()

    for a, i in pairs(blipList) do
        if #(i.index - index) < 1.5 then
            if i.blip1 then RemoveBlip(i.blip1) end
            if i.blip2 then RemoveBlip(i.blip2) end
            table.remove(blipList, a)
            break
        end
    end

    SendNUIMessage({
        action = 'delete',
        id = id,
    })
end)

RegisterNetEvent('hc_airdrop:client:winnerTeamCelebrate', function(animation, durationSeconds, teamMembers, leadServerId)
    local ped = PlayerPedId()
    if not DoesEntityExist(ped) or IsEntityDead(ped) then return end

    local anim = IsPedMale(ped) and animation and animation.male or animation and animation.female
    if not anim or not anim.dict or not anim.name then return end

    local animDict = anim.dict
    RequestAnimDict(animDict)
    local timeout = GetGameTimer() + 5000
    while not HasAnimDictLoaded(animDict) and GetGameTimer() < timeout do
        Wait(50)
    end
    if not HasAnimDictLoaded(animDict) then return end

    local durationMs = math.max(1, tonumber(durationSeconds) or 20) * 1000

    CreateThread(function()
        local targets = {}
        for _, serverId in ipairs(teamMembers or {}) do
            local playerIndex = GetPlayerFromServerId(tonumber(serverId))
            if playerIndex ~= -1 then
                local targetPed = GetPlayerPed(playerIndex)
                if targetPed ~= 0 and DoesEntityExist(targetPed) and not IsEntityDead(targetPed) then
                    targets[#targets + 1] = targetPed
                end
            end
        end
        if #targets == 0 then return end

        local function getTeamCenter()
            local x, y, z, count = 0.0, 0.0, 0.0, 0
            for _, targetPed in ipairs(targets) do
                if DoesEntityExist(targetPed) and not IsEntityDead(targetPed) then
                    local coords = GetEntityCoords(targetPed)
                    x, y, z = x + coords.x, y + coords.y, z + coords.z
                    count = count + 1
                end
            end
            if count == 0 then return nil end
            local leadIndex = leadServerId and GetPlayerFromServerId(tonumber(leadServerId)) or -1
            local leadPed = leadIndex ~= -1 and GetPlayerPed(leadIndex) or targets[1]
            if leadPed == 0 or not DoesEntityExist(leadPed) then leadPed = targets[1] end
            local forward = GetEntityForwardVector(leadPed)
            return x / count, y / count, z / count, math.atan(forward.y, forward.x)
        end

        local centerX, centerY, centerZ, facingAngle = getTeamCenter()
        if not centerX then return end

        DoScreenFadeOut(250)
        while not IsScreenFadedOut() do Wait(0) end

        local activeCam = CreateCam('DEFAULT_SCRIPTED_CAMERA', true)
        SetCamFov(activeCam, 52.0)
        SetCamCoord(activeCam,
            centerX + math.cos(facingAngle) * 8.5,
            centerY + math.sin(facingAngle) * 8.5,
            centerZ + 3.2
        )
        PointCamAtCoord(activeCam, centerX, centerY, centerZ + 1.0)
        SetCamActive(activeCam, true)
        RenderScriptCams(true, true, 700, true, true)
        DoScreenFadeIn(700)

        TaskPlayAnim(ped, animDict, anim.name, 8.0, -8.0, durationMs, 1, 0.0, false, false, false)
        SendNUIMessage({
            action = 'play_audio',
            file = 'ccc.ogg',
            volume = 0.7,
        })

        local startAt = GetGameTimer()
        local stopAt = startAt + durationMs
        local secondSceneAt = startAt + math.floor(durationMs / 2)
        local scene = 1
        local previousCam = nil
        local transitionEndsAt = 0
        while GetGameTimer() < stopAt do
            Wait(0)
            centerX, centerY, centerZ, facingAngle = getTeamCenter()
            if centerX then
                local now = GetGameTimer()
                local elapsed = (now - startAt) / 1000.0

                if scene == 1 and now >= secondSceneAt then
                    scene = 2
                    previousCam = activeCam
                    activeCam = CreateCam('DEFAULT_SCRIPTED_CAMERA', true)
                    SetCamFov(activeCam, 43.0)
                    local angle = facingAngle + elapsed * 0.65 + 0.65
                    SetCamCoord(activeCam,
                        centerX + math.cos(angle) * 6.5,
                        centerY + math.sin(angle) * 6.5,
                        centerZ + 2.4
                    )
                    PointCamAtCoord(activeCam, centerX, centerY, centerZ + 1.0)
                    SetCamActiveWithInterp(activeCam, previousCam, 1100, 1, 1)
                    transitionEndsAt = now + 1100
                elseif scene == 1 then
                    local angle = facingAngle + elapsed * 0.65
                    SetCamCoord(activeCam,
                        centerX + math.cos(angle) * 8.5,
                        centerY + math.sin(angle) * 8.5,
                        centerZ + 3.2
                    )
                    PointCamAtCoord(activeCam, centerX, centerY, centerZ + 1.0)
                elseif now >= transitionEndsAt then
                    if previousCam then
                        DestroyCam(previousCam, false)
                        previousCam = nil
                    end
                    local sceneElapsed = (now - secondSceneAt) / 1000.0
                    local angle = facingAngle + sceneElapsed * 0.65 + 0.65
                    SetCamCoord(activeCam,
                        centerX + math.cos(angle) * 6.5,
                        centerY + math.sin(angle) * 6.5,
                        centerZ + 2.4
                    )
                    PointCamAtCoord(activeCam, centerX, centerY, centerZ + 1.0)
                end
            end

            local elapsedMs = GetGameTimer() - startAt
            local remainingMs = stopAt - GetGameTimer()
            local enter = math.min(1.0, math.max(0.0, elapsedMs / 700.0))
            local leave = math.min(1.0, math.max(0.0, remainingMs / 700.0))
            local barHeight = 0.105 * math.min(enter, leave)
            if barHeight > 0.0 then
                DrawRect(0.5, barHeight * 0.5, 1.0, barHeight, 0, 0, 0, 255)
                DrawRect(0.5, 1.0 - barHeight * 0.5, 1.0, barHeight, 0, 0, 0, 255)
            end
        end

        RenderScriptCams(false, true, 700, true, true)
        if previousCam then DestroyCam(previousCam, false) end
        DestroyCam(activeCam, false)
        SendNUIMessage({ action = 'stop_audio' })
    end)
end)

RegisterNetEvent('air:end', function()
    local wasInAirdrop = (joinair ~= nil) or hasTeleportedToLobby or (LocalPlayer.state.inAirdrop == true)
    local savedPos = oldpos

    unfreezePlayer()

    for _, k in pairs(casebox) do
        if k.obj and DoesEntityExist(k.obj) then
            stopBoxSmoke(k)
            DeleteEntity(k.obj)
        end
    end
    for _, b in pairs(blipList) do
        if b.blip1 then RemoveBlip(b.blip1) end
        if b.blip2 then RemoveBlip(b.blip2) end
    end

    casebox = {}
    blipList = {}
    cyclelist = {}
    cyclelist2 = {}
    Isevent = false
    joinOpen = false
    cycle = false
    event = false
    oldpos = nil
    aliveTeamsCount = 0
    winningTeamId = nil
    Config.ClientHideTextui()
    SendNUIMessage({ action = 'hide_teams' })
    SendNUIMessage({
        action = 'end',
    })

    if wasInAirdrop then
        restorePlayerAfterAirdrop(savedPos, true, true)
    else
        joinair = nil
        myTeam = nil
        hasTeleportedToLobby = false
        LocalPlayer.state:set('inAirdrop', false, true)
    end
end)

RegisterNetEvent('hc_airdrop:client:leaveOnDeath', function()
    if not hasTeleportedToLobby and not LocalPlayer.state.inAirdrop then return end

    TriggerServerEvent('hc_airdrop:server:playerEliminated')

    local savedPos = oldpos
    oldpos = nil
    restorePlayerAfterAirdrop(savedPos, false, true)
end)

local function handlePlayerDeath()
    unfreezePlayer()
    if lib.progressActive() then
        lib.cancelProgress()
    end
    ispick = {}
    isBusy = false
    isDead = true

    if hasTeleportedToLobby or LocalPlayer.state.inAirdrop == true then
        TriggerServerEvent('hc_airdrop:server:playerEliminated')
    end
end

local restoringDisconnect = false

RegisterNetEvent('hc_airdrop:client:restoreAfterDisconnect', function(pending)
    if restoringDisconnect then return end
    restoringDisconnect = true

    CreateThread(function()
        while not LocalPlayer.state.isLoggedIn do
            Wait(250)
        end
        -- Chờ nhân vật spawn và illenium-appearance / tg_medical khởi tạo xong
        Wait(2200)

        LocalPlayer.state:set('inAirdrop', false, true)
        joinair = nil
        myTeam = nil
        hasTeleportedToLobby = false
        flyMode = false

        if isPlayerDownOrDead(false) then
            TriggerEvent(Config.EventRoute['Revive'], true)
            Wait(300)
        end
        isDead = false

        local ped = PlayerPedId()
        unfreezePlayer()
        FreezeEntityPosition(ped, false)
        SetEntityInvincible(ped, false)
        ResetEntityAlpha(ped)
        SetEntityVisible(ped, true, false)

        if pending and pending.pos and pending.pos.x and pending.pos.y and pending.pos.z then
            SetEntityCoords(ped, pending.pos.x + 0.0, pending.pos.y + 0.0, pending.pos.z + 0.0, false, false, false, false)
        end

        local maxHp = GetEntityMaxHealth(ped)
        if maxHp < 200 then
            SetEntityMaxHealth(ped, 200)
            maxHp = 200
        end
        if pending and pending.health then
            local targetHp = math.floor(tonumber(pending.health) or maxHp)
            if targetHp <= 100 then
                targetHp = maxHp
            elseif targetHp > maxHp then
                targetHp = maxHp
            end
            SetEntityHealth(ped, targetHp)
        end
        if pending and pending.armor ~= nil then
            SetPedArmour(ped, math.max(0, math.min(100, math.floor(tonumber(pending.armor) or 0))))
        end

        Config.ClientReloadSkin(true)
        restoringDisconnect = false
    end)
end)

RegisterNetEvent(Config.EventRoute['onPlayerSpawn'], function()
    TriggerServerEvent('airdorp:checkevent')
    CreateThread(function()
        Wait(3500)
        if not restoringDisconnect and not joinair and not LocalPlayer.state.inAirdrop and Config.ClientHasPendingSkin and Config.ClientHasPendingSkin() then
            Config.ClientReloadSkin(true)
        end
    end)
end)

RegisterNetEvent('QBCore:Client:OnPlayerUnload', function()
    unfreezePlayer()
    LocalPlayer.state:set('inAirdrop', false, true)
    joinair = nil
    myTeam = nil
    hasTeleportedToLobby = false
    flyMode = false
    isDead = false
    isBusy = false
    ispick = {}
    oldpos = nil
    saveMau = nil
    oldSkin = {}
    Config.ClientHideTextui()
    SendNUIMessage({ action = 'hide_teams' })
end)

AddEventHandler('onResourceStop', function(resourceName)
    if resourceName ~= GetCurrentResourceName() then return end

    for _, k in pairs(casebox) do
        stopBoxSmoke(k)
        if k.obj and DoesEntityExist(k.obj) then
            DeleteEntity(k.obj)
        end
    end

    if hasTeleportedToLobby or LocalPlayer.state.inAirdrop == true or (oldSkin and oldSkin.saved) then
        local ped = PlayerPedId()
        unfreezePlayer()
        FreezeEntityPosition(ped, false)
        SetEntityInvincible(ped, false)
        ResetEntityAlpha(ped)
        SetEntityVisible(ped, true, false)
        LocalPlayer.state:set('inAirdrop', false, true)

        if oldpos ~= nil then
            SetEntityCoords(ped, oldpos.x, oldpos.y, oldpos.z, false, false, false, false)
        end

        if saveMau then
            if saveMau.health and saveMau.health > 100 then
                SetEntityHealth(ped, math.min(GetEntityMaxHealth(ped), math.floor(saveMau.health)))
            end
            if saveMau.armour ~= nil then
                SetPedArmour(ped, math.max(0, math.min(100, math.floor(saveMau.armour))))
            end
        end

        Config.ClientReloadSkin(false)
    end
end)

RegisterNetEvent(Config.EventRoute['onPlayerDeath'], function()
    handlePlayerDeath()
end)

RegisterNetEvent('qbx_medical:client:onPlayerLaststand', function()
    handlePlayerDeath()
end)

AddStateBagChangeHandler('isDead', ('player:%s'):format(cache.serverId), function(_, _, value)
    if value then
        handlePlayerDeath()
    else
        isDead = false
    end
end)

RegisterNetEvent('air:gettime', function()
    SendNUIMessage({
        action = 'gettime',
    })
end)

RegisterNetEvent('reawx:airdrop:setplayer', function(player, max, id, enable)
    SendNUIMessage({
        action = 'setplayer',
        player = player,
        max = max,
        id = id,
        enable = enable,
        Locale = Config.Locale.UI,
    })
end)

RegisterNUICallback('settime', function(data, cb)
    TriggerServerEvent('airdorp:setstate', data.time, data.fate, data.eventid, data.airid, data.picid, data.status)
    cb('ok')
end)

RegisterNUICallback('getbox', function(data, cb)
    cb(Config.Boxes[tonumber(data.id)])
end)

RegisterNUICallback('Exit', function(_, cb)
    SetNuiFocus(false, false)
    cb('ok')
end)

RegisterNUICallback('getitem', function(_, cb)
    SetNuiFocus(false, false)
    Config.ClientAfterCollectingAirdrop()
    if pickBox and pickBox.box then
        TriggerServerEvent('airdorp:get', pickBox.box, pickBox.location, pickBox.id)
    end
    cb('ok')
end)

RegisterNUICallback('GetData', function(_, cb)
    local coords = GetEntityCoords(PlayerPedId())
    cb({
        item = { x = coords.x, y = coords.y, z = coords.z }
    })
end)

RegisterKeyMapping(Config.Command.join_airdrop, 'Tham gia sự kiện Hòm Thính', 'keyboard', Config.Keys.join)

RegisterCommand(Config.Command.join_airdrop, function()
    if not cycle or not Isevent then return end
    joinAirdropEvent(cyclelist2[1])
end, false)

RegisterKeyMapping(Config.Command.teleport, 'Mở Menu Dịch Chuyển Hòm Thính', 'keyboard', Config.Keys.teleport)

RegisterCommand(Config.Command.teleport, function()
    local data = lib.callback.await('reawx_airdrop:callback:getbox', false)
    if not data then return end

    SetNuiFocus(true, true)
    for _, v in pairs(data.item) do
        v.join = not joinair
    end

    SendNUIMessage({
        action = 'open',
        box = data.item,
        Locale = Config.Locale.UI,
        admin = data.admin or isAdmin,
        Sound = Config.Sound,
        joinair = joinair,
        event = event,
        listbox = Config.Boxes,
        path = Config.PathImage,
        SoundList = Config.SoundList,
    })
end, false)
