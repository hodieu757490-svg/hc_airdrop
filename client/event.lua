casebox = {}
ispick = {}
cycle = false
cyclelist = {}
cyclelist2 = {}
blipList = {}
oldpos = nil
event = false
joinair = nil
isDead = false
flyMode = false
isAdmin = false
Isevent = false
joinOpen = false
isFrozenInLobby = false
myTeam = nil
aliveTeamsCount = 0
winningTeamId = nil

local function unfreezePlayer()
    if isFrozenInLobby then
        local ped = PlayerPedId()
        FreezeEntityPosition(ped, false)
        SetEntityInvincible(ped, false)
        isFrozenInLobby = false
    end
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

    targetBox = targetBox or cyclelist2[1]
    if not targetBox then return end

    local boxCfg = Config.Boxes[tonumber(targetBox.item)]
    local playerJob = QBX.PlayerData and QBX.PlayerData.job and QBX.PlayerData.job.name or nil
    if boxCfg and playerJob and has_value(boxCfg.blacklist_jobs, playerJob) then
        Config.ClientNotify('Nghề nghiệp của bạn không được phép tham gia sự kiện này', 'error', 3000)
        return
    end

    local check = lib.callback.await('reawx:airdrop:getjoin', false, targetBox.location)
    if check then
        joinair = targetBox.item
        local ped = PlayerPedId()
        oldpos = GetEntityCoords(ped)

        local lobby = Config.Main.lobby_coords
        local offsetX = (math.random(-150, 150) / 100.0)
        local offsetY = (math.random(-150, 150) / 100.0)
        SetEntityCoords(ped, lobby.x + offsetX, lobby.y + offsetY, lobby.z, false, false, false, false)
        SetEntityHeading(ped, lobby.w)
        FreezeEntityPosition(ped, true)
        SetEntityInvincible(ped, true)
        isFrozenInLobby = true
        LocalPlayer.state:set('inAirdrop', true, false)

        if targetBox.skinuse then
            Config.ClientApplySkin(targetBox.skin_detail)
        end

        SendNUIMessage({
            action = 'show_video',
        })

        Config.ClientAfterJoin()
    else
        Config.ClientNotify('Không thể tham gia sự kiện hòm thính (đã đủ người)', 'error', 3000)
    end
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

RegisterNetEvent('hc_airdrop:client:eventStarted', function(counts, aliveTeams, winTeam)
    Isevent = true
    joinOpen = false
    event = true
    aliveTeamsCount = aliveTeams or 0
    winningTeamId = winTeam

    for _, k in pairs(casebox) do
        k.event = true
    end

    SendNUIMessage({
        action = 'airdrop_started',
        counts = counts,
        aliveTeams = aliveTeams,
        winningTeam = winTeam,
    })
end)

RegisterNetEvent('hc_airdrop:client:matchStart', function(teamId, teamInfo, counts, aliveTeams, winTeam)
    myTeam = teamId
    aliveTeamsCount = aliveTeams or 0
    winningTeamId = winTeam

    local ped = PlayerPedId()
    if teamInfo and teamInfo.coords then
        SetEntityCoords(ped, teamInfo.coords.x, teamInfo.coords.y, teamInfo.coords.z, false, false, false, false)
        SetEntityHeading(ped, teamInfo.coords.w or 0.0)
    end

    FreezeEntityPosition(ped, false)
    SetEntityInvincible(ped, false)
    isFrozenInLobby = false

    local teamsMeta = {}
    for t = 1, 4 do
        local cfg = Config.Main.team_spawns[t]
        teamsMeta[t] = {
            id = t,
            name = cfg and cfg.name or ('Đội ' .. t),
            color = cfg and cfg.color or '#ffffff',
            count = counts[t] or 0,
        }
    end

    SendNUIMessage({
        action = 'match_start',
        myTeam = teamId,
        teams = teamsMeta,
        aliveTeams = aliveTeams,
        winningTeam = winTeam,
    })
end)

RegisterNetEvent('hc_airdrop:client:updateTeams', function(counts, aliveTeams, winTeam)
    aliveTeamsCount = aliveTeams or 0
    winningTeamId = winTeam

    SendNUIMessage({
        action = 'update_teams',
        counts = counts,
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
        SetEntityCoords(player, targetBox.location.x, targetBox.location.y, targetBox.location.z, false, false, false, false)
        Wait(100)
        SetEntityInvincible(player, true)
        SetEntityAlpha(player, 102, false)
        flyMode = true
        isDead = true
        joinair = true
    end
    SetNuiFocus(false, false)
    cb('ok')
end)

RegisterNUICallback('leave', function(data, cb)
    local targetBox = getCycleBox(data.id)
    joinair = nil
    myTeam = nil
    flyMode = false
    isDead = false
    LocalPlayer.state:set('inAirdrop', false, false)
    unfreezePlayer()
    SendNUIMessage({ action = 'hide_video' })
    SendNUIMessage({ action = 'hide_teams' })

    local player = PlayerPedId()
    if oldpos ~= nil then
        SetEntityCoords(player, oldpos.x, oldpos.y, oldpos.z, false, false, false, false)
    end

    SetEntityInvincible(player, false)
    ResetEntityAlpha(player)
    SetEntityVisible(player, true, false)
    SetNuiFocus(false, false)
    Config.ClientReloadSkin()

    if targetBox then
        TriggerServerEvent('reawx:airdrop:leave', targetBox.location)
    end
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
    unfreezePlayer()
    LocalPlayer.state:set('inAirdrop', false, false)
    SendNUIMessage({ action = 'hide_video' })
    SendNUIMessage({ action = 'hide_teams' })
    for _, k in pairs(casebox) do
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
                    AirBlip2 = AddBlipForRadius(v.location.x, v.location.y, v.location.z, Config.Main.marker.initial_radius)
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
                    AirBlip2 = AddBlipForRadius(v.location.x, v.location.y, v.location.z, Config.Main.marker.initial_radius)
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
            if targetData ~= nil then
                if #(coords - targetData.location) <= Config.Main.marker.initial_radius or joinair then
                    unfreezePlayer()
                    flyMode = false
                    isDead = false
                    Config.ClientAfterSomeoneCollectingAirdrop()
                    Config.ClientReloadSkin()
                    SetEntityInvincible(local_ped, false)
                    ResetEntityAlpha(local_ped)
                    SetEntityVisible(local_ped, true, false)
                    if oldpos ~= nil then
                        SetEntityCoords(local_ped, oldpos.x, oldpos.y, oldpos.z, false, false, false, false)
                    end
                end
            end
            if DoesEntityExist(i.obj) then
                DeleteEntity(i.obj)
            end
            i.event = false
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

RegisterNetEvent('air:eventkill', function(index, id, name)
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
            if targetData then
                SendNUIMessage({
                    action = 'anm',
                    name = name,
                    txt = targetData.txt,
                })

                local local_ped = PlayerPedId()
                local coords = GetEntityCoords(local_ped)

                if #(coords - targetData.location) <= Config.Main.marker.initial_radius or joinair then
                    unfreezePlayer()
                    flyMode = false
                    isDead = false
                    Config.ClientAfterSomeoneCollectingAirdrop()
                    Config.ClientReloadSkin()
                    SetEntityInvincible(local_ped, false)
                    ResetEntityAlpha(local_ped)
                    SetEntityVisible(local_ped, true, false)
                    if oldpos ~= nil then
                        SetEntityCoords(local_ped, oldpos.x, oldpos.y, oldpos.z, false, false, false, false)
                    end
                end
            end

            if DoesEntityExist(i.obj) then
                DeleteEntity(i.obj)
            end
            i.event = false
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

RegisterNetEvent('air:end', function()
    local wasInAirdrop = (joinair ~= nil) or (LocalPlayer.state.inAirdrop == true)
    local savedPos = oldpos

    unfreezePlayer()
    LocalPlayer.state:set('inAirdrop', false, false)

    for _, k in pairs(casebox) do
        if k.obj and DoesEntityExist(k.obj) then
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
    joinair = nil
    myTeam = nil
    oldpos = nil
    aliveTeamsCount = 0
    winningTeamId = nil
    Config.ClientHideTextui()
    SendNUIMessage({ action = 'hide_video' })
    SendNUIMessage({ action = 'hide_teams' })
    SendNUIMessage({
        action = 'end',
    })

    if wasInAirdrop then
        local needRevive = isDead
        if not needRevive and GetResourceState('qbx_medical') == 'started' then
            needRevive = exports.qbx_medical:IsDead() or exports.qbx_medical:IsLaststand()
        end
        if needRevive then
            TriggerEvent(Config.EventRoute['Revive'])
            Wait(250)
        end

        local ped = PlayerPedId()
        flyMode = false
        isDead = false
        SetEntityInvincible(ped, false)
        ResetEntityAlpha(ped)
        SetEntityVisible(ped, true, false)
        if savedPos ~= nil then
            SetEntityCoords(ped, savedPos.x, savedPos.y, savedPos.z, false, false, false, false)
        end
        Config.ClientAfterSomeoneCollectingAirdrop()
        Config.ClientReloadSkin()
    end
end)

RegisterNetEvent('hc_airdrop:client:leaveOnDeath', function()
    if not joinair and not LocalPlayer.state.inAirdrop then return end

    TriggerServerEvent('hc_airdrop:server:playerEliminated')

    local savedPos = oldpos
    joinair = nil
    myTeam = nil
    flyMode = false
    isDead = false
    isBusy = false
    ispick = {}
    LocalPlayer.state:set('inAirdrop', false, false)
    unfreezePlayer()
    Config.ClientHideTextui()
    SendNUIMessage({ action = 'hide_video' })
    SendNUIMessage({ action = 'hide_teams' })

    TriggerEvent(Config.EventRoute['Revive'])
    Wait(250)

    local ped = PlayerPedId()
    SetEntityInvincible(ped, false)
    ResetEntityAlpha(ped)
    SetEntityVisible(ped, true, false)

    if savedPos ~= nil then
        SetEntityCoords(ped, savedPos.x, savedPos.y, savedPos.z, false, false, false, false)
    end
    Config.ClientReloadSkin()
end)

local function handlePlayerDeath()
    unfreezePlayer()
    SendNUIMessage({ action = 'hide_video' })
    if lib.progressActive() then
        lib.cancelProgress()
    end
    ispick = {}
    isBusy = false
    isDead = true

    if joinair ~= nil then
        TriggerServerEvent('hc_airdrop:server:playerEliminated')
    end
end

RegisterNetEvent(Config.EventRoute['onPlayerSpawn'], function()
    TriggerServerEvent('airdorp:checkevent')
end)

RegisterNetEvent(Config.EventRoute['onPlayerDeath'], function()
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
