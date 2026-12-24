Config = Config or {}
Config.Boxes = {}

local pickairdorp = {}
local airbox = {}
local isevent = false
local posis = {}
local itemlist = {}

-- Trạng thái chia 4 đội
local joinOpen = false
local teleportPhase = false
local matchStarted = false
local matchSessionId = 0
local participants = {} -- [src] = { team = 1..4, alive = true, boxLoc = vector3 }
local savedPlayerStats = {} -- [src] = { hunger = number, thirst = number }
local activeKillfeedPlayers = {} -- [src] = true (đang bật killfeed / gắn profile đội trên tg_killstack)
local teamCounts = { [1] = 0, [2] = 0, [3] = 0, [4] = 0 }
local teamMaxCounts = { [1] = 0, [2] = 0, [3] = 0, [4] = 0 }
local aliveTeamsCount = 0
local winningTeamId = nil

local function sendCouncilAnnounce(message)
    TriggerClientEvent('annoucement_nui:annouce_themed', -1, message, 'admin')
end

local function isKillstackReady()
    return (Config.Main and Config.Main.enable_killfeed ~= false) and GetResourceState('tg_killstack') == 'started'
end

local function enableMatchKillfeed(playerList)
    if not isKillstackReady() or type(playerList) ~= 'table' or #playerList == 0 then return end

    for _, src in ipairs(playerList) do
        local p = participants[src]
        local teamId = p and p.team
        local teamCfg = teamId and Config.Main.team_spawns and Config.Main.team_spawns[teamId]
        local teamTag = string.upper((teamCfg and teamCfg.name) or ('ĐỘI ' .. tostring(teamId or '')))
        local teamLogo = teamCfg and teamCfg.logo or nil

        activeKillfeedPlayers[src] = true
        pcall(function()
            exports.tg_killstack:SetPlayerKillfeedProfile(src, {
                tag = teamTag,
                logo = teamLogo,
            })
        end)
    end

    pcall(function()
        exports.tg_killstack:SetKillfeedPlayers(playerList, true)
    end)
end

local function disablePlayerKillfeed(src)
    if not src then return end
    activeKillfeedPlayers[src] = nil
    if GetResourceState('tg_killstack') ~= 'started' then return end

    pcall(function()
        exports.tg_killstack:SetKillfeedVisible(src, false)
        exports.tg_killstack:SetPlayerKillfeedProfile(src, nil)
    end)
end

local function clearAllMatchKillfeed()
    local hadActive = next(activeKillfeedPlayers) ~= nil
    if GetResourceState('tg_killstack') == 'started' then
        for src in pairs(activeKillfeedPlayers) do
            pcall(function()
                exports.tg_killstack:SetPlayerKillfeedProfile(src, nil)
            end)
        end
        if hadActive or (Config.Main and Config.Main.enable_killfeed ~= false) then
            pcall(function()
                exports.tg_killstack:ClearKillfeedPlayers()
            end)
        end
    end
    activeKillfeedPlayers = {}
end

local function getPendingKvpKey(citizenid)
    if not citizenid or citizenid == '' then return nil end
    return 'hc_airdrop:pending:' .. tostring(citizenid)
end

local function snapshotPlayerNeeds(src, prePos, preVitals)
    local player = exports.qbx_core:GetPlayer(src)
    if not player then return end
    local cid = player.PlayerData and player.PlayerData.citizenid
    local meta = player.PlayerData and player.PlayerData.metadata or {}
    local pState = Player(src).state

    local entry = {
        citizenid = cid,
        hunger = meta.hunger ~= nil and meta.hunger or (pState.hunger ~= nil and pState.hunger or 100),
        thirst = meta.thirst ~= nil and meta.thirst or (pState.thirst ~= nil and pState.thirst or 100),
        health = (type(preVitals) == 'table' and tonumber(preVitals.health)) or tonumber(meta.health) or 200,
        armor = (type(preVitals) == 'table' and tonumber(preVitals.armour)) or tonumber(meta.armor) or 0,
        pos = (type(prePos) == 'table' and prePos.x and prePos.y and prePos.z) and {
            x = tonumber(prePos.x),
            y = tonumber(prePos.y),
            z = tonumber(prePos.z),
        } or nil,
    }

    savedPlayerStats[src] = entry

    local kvpKey = getPendingKvpKey(cid)
    if kvpKey then
        SetResourceKvp(kvpKey, json.encode(entry))
    end
end

local function clearPendingPlayerState(src)
    local saved = savedPlayerStats[src]
    savedPlayerStats[src] = nil

    local cid = saved and saved.citizenid
    if not cid and src then
        local player = exports.qbx_core:GetPlayer(src)
        cid = player and player.PlayerData and player.PlayerData.citizenid
    end

    local kvpKey = getPendingKvpKey(cid)
    if kvpKey then
        DeleteResourceKvp(kvpKey)
    end
    return saved
end

local function checkPendingDisconnectRestore(src)
    if participants[src] then return end
    local player = exports.qbx_core:GetPlayer(src)
    if not player or not player.PlayerData then return end

    local cid = player.PlayerData.citizenid
    local kvpKey = getPendingKvpKey(cid)
    if not kvpKey then return end

    local raw = GetResourceKvpString(kvpKey)
    if not raw or raw == '' then return end

    DeleteResourceKvp(kvpKey)

    local ok, pending = pcall(json.decode, raw)
    if not ok or type(pending) ~= 'table' then return end

    if pending.hunger ~= nil then
        player.Functions.SetMetaData('hunger', math.max(0, math.min(100, tonumber(pending.hunger) or 100)))
    end
    if pending.thirst ~= nil then
        player.Functions.SetMetaData('thirst', math.max(0, math.min(100, tonumber(pending.thirst) or 100)))
    end
    if pending.health ~= nil and tonumber(pending.health) and tonumber(pending.health) > 100 then
        player.Functions.SetMetaData('health', math.min(200, math.floor(tonumber(pending.health))))
    end
    if pending.armor ~= nil and tonumber(pending.armor) then
        player.Functions.SetMetaData('armor', math.max(0, math.min(100, math.floor(tonumber(pending.armor)))))
    end

    -- Gỡ trạng thái ngất/chết nếu bị hạ trong sự kiện trước lúc mất kết nối
    player.Functions.SetMetaData('isdead', false)
    player.Functions.SetMetaData('inlaststand', false)
    TriggerEvent('qbx_medical:server:playerRespawned', src)

    TriggerClientEvent('hud:client:UpdateNeeds', src, tonumber(pending.hunger) or 100, tonumber(pending.thirst) or 100)
    TriggerClientEvent('hc_airdrop:client:restoreAfterDisconnect', src, pending)
end

RegisterNetEvent('hc_airdrop:server:restoreNeeds', function(hunger, thirst, health, armor)
    local src = source
    disablePlayerKillfeed(src)
    local player = exports.qbx_core:GetPlayer(src)
    if not player then return end

    local saved = clearPendingPlayerState(src)

    local finalHunger = (saved and saved.hunger ~= nil) and tonumber(saved.hunger) or tonumber(hunger)
    local finalThirst = (saved and saved.thirst ~= nil) and tonumber(saved.thirst) or tonumber(thirst)

    if finalHunger ~= nil then
        finalHunger = math.max(0, math.min(100, finalHunger))
        player.Functions.SetMetaData('hunger', finalHunger)
    end
    if finalThirst ~= nil then
        finalThirst = math.max(0, math.min(100, finalThirst))
        player.Functions.SetMetaData('thirst', finalThirst)
    end
    if health ~= nil and tonumber(health) and tonumber(health) > 100 then
        player.Functions.SetMetaData('health', math.min(200, math.floor(tonumber(health))))
    end
    if armor ~= nil and tonumber(armor) then
        player.Functions.SetMetaData('armor', math.max(0, math.min(100, math.floor(tonumber(armor)))))
    end

    TriggerClientEvent('hud:client:UpdateNeeds', src, finalHunger or 100, finalThirst or 100)
end)

local function isPlayerAdmin(src)
    if not src then return false end
    for _, role in ipairs(Config.BypassRole) do
        if IsPlayerAceAllowed(src, role) or IsPlayerAceAllowed(src, ('group.%s'):format(role)) then
            return true
        end
    end
    return IsPlayerAceAllowed(src, 'command')
end

local function has_value(tab, val)
    if not tab then return false end
    for _, value in ipairs(tab) do
        if value == val then
            return true
        end
    end
    return false
end

local function findLocationKey(tbl, loc)
    if not tbl or not loc then return nil end
    if tbl[loc] ~= nil then return loc end
    for k in pairs(tbl) do
        if type(k) == 'vector3' and #(k - loc) < 1.5 then
            return k
        end
    end
    return nil
end

local function resetMatchState()
    clearAllMatchKillfeed()
    joinOpen = false
    teleportPhase = false
    matchStarted = false
    participants = {}
    teamCounts = { [1] = 0, [2] = 0, [3] = 0, [4] = 0 }
    teamMaxCounts = { [1] = 0, [2] = 0, [3] = 0, [4] = 0 }
    aliveTeamsCount = 0
    winningTeamId = nil
end

local function recalculateTeams()
    teamCounts = { [1] = 0, [2] = 0, [3] = 0, [4] = 0 }
    for src, p in pairs(participants) do
        if p.alive and p.team and GetPlayerPing(src) > 0 then
            teamCounts[p.team] = (teamCounts[p.team] or 0) + 1
        end
    end

    local aliveTeams = 0
    local lastAliveTeam = nil
    for t = 1, 4 do
        if teamCounts[t] > 0 then
            aliveTeams = aliveTeams + 1
            lastAliveTeam = t
        end
    end

    aliveTeamsCount = aliveTeams
    winningTeamId = (aliveTeams == 1) and lastAliveTeam or nil

    return teamCounts, aliveTeamsCount, winningTeamId
end

local function shuffleList(list)
    for i = #list, 2, -1 do
        local j = math.random(1, i)
        list[i], list[j] = list[j], list[i]
    end
    return list
end

local function triggerPreStartTeleport(sessionId)
    if sessionId ~= matchSessionId or not isevent or matchStarted or teleportPhase then return end

    teleportPhase = true
    for src in pairs(participants) do
        if GetPlayerPing(src) > 0 then
            TriggerClientEvent('hc_airdrop:client:prepareTeleport', src)
        else
            participants[src] = nil
        end
    end
end

local function assignTeamsAndStart(sessionId)
    if sessionId ~= matchSessionId or not isevent or matchStarted then return end

    joinOpen = false
    teleportPhase = false
    matchStarted = true

    local playerList = {}
    for src in pairs(participants) do
        if GetPlayerPing(src) > 0 then
            table.insert(playerList, src)
        else
            participants[src] = nil
        end
    end

    if #playerList == 0 then
        isevent = false
        pickairdorp = {}
        airbox = {}
        posis = {}
        itemlist = {}
        resetMatchState()
        TriggerClientEvent('air:end', -1)
        sendCouncilAnnounce('SỰ KIỆN HÒM THÍNH ĐÃ HỦY DO KHÔNG CÓ NGƯỜI THAM GIA!')
        return
    end

    shuffleList(playerList)
    local teamOrder = shuffleList({ 1, 2, 3, 4 })

    for i, src in ipairs(playerList) do
        local teamId = teamOrder[((i - 1) % 4) + 1]
        participants[src].team = teamId
        participants[src].alive = true
    end

    recalculateTeams()
    for t = 1, 4 do
        teamMaxCounts[t] = teamCounts[t] or 0
    end

    enableMatchKillfeed(playerList)

    local matchDurationSec = math.max(60, math.floor((tonumber(Config.Main.match_duration) or 15) * 60))

    sendCouncilAnnounce('SỰ KIỆN HÒM THÍNH ĐÃ CHÍNH THỨC BẮT ĐẦU! VÒNG BO ĐANG THU VỀ!')
    TriggerClientEvent('hc_airdrop:client:eventStarted', -1, teamCounts, aliveTeamsCount, winningTeamId, teamMaxCounts, matchDurationSec)

    SetTimeout(matchDurationSec * 1000, function()
        if sessionId ~= matchSessionId or not isevent or not matchStarted then return end
        isevent = false
        pickairdorp = {}
        airbox = {}
        posis = {}
        itemlist = {}
        resetMatchState()
        TriggerClientEvent('air:end', -1)
        sendCouncilAnnounce('SỰ KIỆN HÒM THÍNH ĐÃ KẾT THÚC DO HẾT THỜI GIAN!')
    end)

    local teamSlotCounter = { [1] = 0, [2] = 0, [3] = 0, [4] = 0 }

    for _, src in ipairs(playerList) do
        local p = participants[src]
        local baseInfo = Config.Main.team_spawns[p.team]
        teamSlotCounter[p.team] = teamSlotCounter[p.team] + 1
        local slot = teamSlotCounter[p.team]

        local spawnCoords = baseInfo.coords
        if slot > 1 then
            local idx = slot - 2
            local ring = math.floor(idx / 6) + 1
            local angle = (idx % 6) * (math.pi / 3) + (ring * 0.5)
            local radius = ring * 1.6
            spawnCoords = vector4(
                baseInfo.coords.x + math.cos(angle) * radius,
                baseInfo.coords.y + math.sin(angle) * radius,
                baseInfo.coords.z,
                baseInfo.coords.w
            )
        end

        local teamInfo = {
            name = baseInfo.name,
            color = baseInfo.color,
            coords = spawnCoords,
            skin = baseInfo.skin,
        }
        TriggerClientEvent('hc_airdrop:client:matchStart', src, p.team, teamInfo, teamCounts, aliveTeamsCount, winningTeamId, teamMaxCounts, matchDurationSec)
    end
end

local function eliminatePlayer(src)
    local p = participants[src]
    if not p then return end

    if not matchStarted then
        participants[src] = nil
        return
    end

    if not p.alive then return end
    p.alive = false

    recalculateTeams()

    TriggerClientEvent('hc_airdrop:client:updateTeams', -1, teamCounts, aliveTeamsCount, winningTeamId, teamMaxCounts)
end

CreateThread(function()
    for _, v in pairs(_G) do
        if type(v) == 'table' and v ~= Config and type(rawget(v, 'Boxes')) == 'table' then
            for k, box in pairs(rawget(v, 'Boxes')) do
                Config.Boxes[k] = box
            end
        end
    end
end)

RegisterNetEvent('hc_airdrop:server:confirmTeleported', function(prePos, preVitals)
    local src = source
    if not participants[src] then return end
    snapshotPlayerNeeds(src, prePos, preVitals)
end)

RegisterNetEvent('hc_airdrop:server:playerEliminated', function()
    eliminatePlayer(source)
end)

local function handleParticipantDisconnect(src)
    local p = participants[src]
    if p and not matchStarted and p.boxLoc then
        local locKey = findLocationKey(itemlist, p.boxLoc)
        if locKey and itemlist[locKey] then
            itemlist[locKey].player_count = math.max(0, (itemlist[locKey].player_count or 1) - 1)
            for _, v in pairs(airbox) do
                if v.id == itemlist[locKey].id then
                    v.player_count = itemlist[locKey].player_count
                    TriggerClientEvent('reawx:airdrop:setplayer', -1, v.player_count, v.player_limit_count, v.eventid, v.player_limit_enable, v.item)
                    break
                end
            end
        end
    end

    -- Xoá bản lưu RAM theo src nhưng GIỮ nguyên Server KVP theo citizenid để vào lại server tự hoàn trả đồ/vị trí/máu
    savedPlayerStats[src] = nil
    disablePlayerKillfeed(src)
    eliminatePlayer(src)
end

AddEventHandler('playerDropped', function()
    handleParticipantDisconnect(source)
end)

AddEventHandler('QBCore:Server:OnPlayerUnload', function(src)
    handleParticipantDisconnect(src)
end)

RegisterNetEvent('airdorp:get', function(box, location, id)
    local src = source
    local player = exports.qbx_core:GetPlayer(src)
    if not player then return end

    if matchStarted then
        recalculateTeams()
        if aliveTeamsCount > 1 then
            TriggerClientEvent('ox_lib:notify', src, {
                title = 'Hòm Thính',
                description = ('Chưa thể mở hòm thính! Vẫn còn %d đội đang sống sót.'):format(aliveTeamsCount),
                type = 'error',
                duration = 4000,
            })
            return
        end

        local p = participants[src]
        if not p or not p.alive or (winningTeamId and p.team ~= winningTeamId) then
            TriggerClientEvent('ox_lib:notify', src, {
                title = 'Hòm Thính',
                description = 'Chỉ đội sống sót cuối cùng mới được phép mở hòm thính!',
                type = 'error',
                duration = 4000,
            })
            return
        end
    end

    local locKey = findLocationKey(pickairdorp, location)
    if locKey and pickairdorp[locKey] then
        pickairdorp[locKey] = false

        for _, x in pairs(airbox) do
            if x.location and #(x.location - locKey) < 1.5 then
                x.isend = true
                break
            end
        end

        for index, value in pairs(posis) do
            if #(value - locKey) < 1.5 then
                table.remove(posis, index)
                break
            end
        end

        local charinfo = player.PlayerData.charinfo
        local playerName = charinfo and (charinfo.firstname .. ' ' .. charinfo.lastname) or GetPlayerName(src)

        local pData = participants[src]
        local teamId = pData and pData.team or winningTeamId
        local teamMembers = {}
        local livingTeamMembers = {}
        if teamId then
            for memberSrc, member in pairs(participants) do
                if member.team == teamId and GetPlayerPing(memberSrc) > 0 then
                    teamMembers[#teamMembers + 1] = memberSrc
                    if member.alive then
                        livingTeamMembers[#livingTeamMembers + 1] = memberSrc
                    end
                end
            end
        end

        local teamName = (teamId and Config.Main.team_spawns[teamId] and Config.Main.team_spawns[teamId].name) or nil
        if teamName then
            sendCouncilAnnounce(('CHÚC MỪNG %s ĐÃ CHIẾN THẮNG SỰ KIỆN HÒM THÍNH!'):format(teamName))
        else
            sendCouncilAnnounce(('CHÚC MỪNG %s ĐÃ CHIẾN THẮNG SỰ KIỆN HÒM THÍNH!'):format(playerName))
        end

        local boxConfig = Config.Boxes[tonumber(box)]
        -- Lua's `and` returns the final operand (the rewards table here), not a boolean.
        -- Convert the condition to a real boolean so clients defer restoring until the dance ends.
        local shouldCelebrate = matchStarted and teamId ~= nil and boxConfig ~= nil and boxConfig.rewards ~= nil
        TriggerClientEvent('air:eventkill', -1, location, id, playerName, shouldCelebrate)

        if boxConfig and boxConfig.rewards then
            local winnerAnimation = Config.Main.winner_animation or {}
            local danceDuration = math.max(1, tonumber(winnerAnimation.duration) or 20)
            local returnDelay = math.max(0, tonumber(winnerAnimation.return_delay) or 1.5)
            for _, memberSrc in ipairs(livingTeamMembers) do
                TriggerClientEvent('hc_airdrop:client:winnerTeamCelebrate', memberSrc, winnerAnimation, danceDuration, livingTeamMembers, src)
            end

            -- Kết thúc hoạt ảnh rồi đợi nhịp ngắn trước khi trả người chơi về.
            SetTimeout(math.floor(danceDuration * 1000), function()
                for _, memberSrc in ipairs(teamMembers) do
                    if GetPlayerPing(memberSrc) > 0 then
                        for _, reward in pairs(boxConfig.rewards) do
                            Config.ServerCollectingAirdrop(memberSrc, reward.type, reward.name, reward.count, reward.percent)
                        end
                    end
                end

                -- Chỉ đưa người chơi rời khu vực sau khi hoạt ảnh kết thúc.
                if #posis < 1 and isevent then
                    SetTimeout(math.floor(returnDelay * 1000), function()
                        if #posis < 1 and isevent then
                            isevent = false
                            resetMatchState()
                            TriggerClientEvent('air:end', -1)
                            airbox = {}
                        end
                    end)
                end
            end)
        elseif #posis < 1 then
            isevent = false
            resetMatchState()
            TriggerClientEvent('air:end', -1)
            airbox = {}
        end
    end
end)

RegisterNetEvent('airdrop:dls', function(location)
    for s, i in pairs(posis) do
        if i == location then
            table.remove(posis, s)
            break
        end
    end

    Wait(100)

    if #posis < 1 then
        isevent = false
        resetMatchState()
        TriggerClientEvent('air:end', -1)
        airbox = {}
    end
end)

local function creatdorp(datas, customCoords)
    pickairdorp = {}
    airbox = {}
    isevent = false
    posis = {}
    itemlist = {}
    resetMatchState()

    matchSessionId = matchSessionId + 1
    local currentSession = matchSessionId

    local itemdata = {}
    local minUnlockMinutes = nil

    for _, value in ipairs(datas) do
        local box = Config.Boxes[tonumber(value)]
        if box and (customCoords or (box.coords and #box.coords > 0)) then
            local location
            if customCoords then
                location = customCoords
            else
                local attempts = 0
                repeat
                    location = box.coords[math.random(#box.coords)]
                    attempts = attempts + 1
                until not has_value(posis, location) or attempts >= 10
            end

            table.insert(posis, location)

            local id = math.random(0, 99999) + os.time()

            if not minUnlockMinutes or box.unlock_time < minUnlockMinutes then
                minUnlockMinutes = box.unlock_time
            end

            local data = {
                item = tonumber(value),
                timespawn = box.open_time,
                timeopen = box.unlock_time,
                timedelete = box.remove_time,
                txt = box.box_name,
                deatail = box.detail,
                skinuse = box.changeSkin,
                skin_detail = box.skin_detail,
                location = location,
                initial_radius = Config.Main.marker.initial_radius,
                radius = Config.Main.marker.initial_radius,
                end_radius = Config.Main.marker.end_radius,
                squeeze_per_sec = Config.Main.marker.squeeze_per_sec,
                img = box.image_file_name,
                player_limit_enable = box.player_limit.enable,
                player_limit_count = box.player_limit.count,
                player_count = 0,
                isend = false,
                canwarp = box.warp,
                canview = box.canview,
                timelist = box.automatic_time,
                status = 'WAITING',
                id = id,
            }

            pickairdorp[location] = true
            itemlist[location] = data
            table.insert(itemdata, data)
        end
    end

    if #itemdata == 0 then return end

    airbox = itemdata
    isevent = true
    joinOpen = true
    teleportPhase = false
    matchStarted = false

    TriggerClientEvent('air:start', -1, itemdata, itemlist)
    sendCouncilAnnounce('SỰ KIỆN HÒM THÍNH SẮP BẮT ĐẦU! NHẤN PHÍM [O] ĐỂ ĐĂNG KÝ THAM GIA!')

    local startDelayMs = math.max(1000, math.floor((minUnlockMinutes or 1) * 60 * 1000))
    local preTeleportSeconds = tonumber(Config.Main.pre_teleport_seconds) or 15
    local preTeleportMs = math.max(0, math.floor(preTeleportSeconds * 1000))
    local teleportDelayMs = math.max(0, startDelayMs - preTeleportMs)

    SetTimeout(teleportDelayMs, function()
        triggerPreStartTeleport(currentSession)
    end)

    SetTimeout(startDelayMs, function()
        assignTeamsAndStart(currentSession)
    end)

    Wait(1000)
    local players = GetPlayers()
    if #players > 0 then
        TriggerClientEvent('air:gettime', tonumber(players[1]))
    end
end

RegisterNetEvent('airdorp:checkevent', function()
    local src = source
    if isevent then
        TriggerClientEvent('airdorp:event', src, airbox, posis)
    end
    TriggerClientEvent('airdorp:updateRole', src, isPlayerAdmin(src))
    checkPendingDisconnectRestore(src)
end)

RegisterNetEvent('airdorp:setstate', function(time, fate, event, air, pic, status)
    for _, value in pairs(airbox) do
        local id = tostring(value.id)
        value.fate = fate[id]
        value.time = time[id]
        value.eventid = event[id]
        value.airid = air[id]
        value.picid = pic[id]
        value.status = status[id]
    end
end)

RegisterNetEvent('reawx:airdrop:leave', function(id)
    local src = source
    disablePlayerKillfeed(src)
    eliminatePlayer(src)

    local locKey = findLocationKey(itemlist, id)
    if not locKey then return end
    itemlist[locKey].player_count = math.max(0, (itemlist[locKey].player_count or 1) - 1)
    for _, v in pairs(airbox) do
        if v.id == itemlist[locKey].id then
            v.player_count = itemlist[locKey].player_count
            TriggerClientEvent('reawx:airdrop:setplayer', -1, v.player_count, v.player_limit_count, v.eventid, v.player_limit_enable, v.item)
            break
        end
    end
end)

RegisterNetEvent('reawx:airdrop:createBox', function(datas)
    local src = source
    if not isPlayerAdmin(src) then return end
    if not datas or not datas.items or #datas.items == 0 then return end

    local boxIds = {}
    local customCoords = nil
    for _, value in ipairs(datas.items) do
        table.insert(boxIds, tonumber(value.id))
        if value.type == 'thispos' then
            customCoords = GetEntityCoords(GetPlayerPed(src))
        end
    end

    creatdorp(boxIds, customCoords)
end)

CreateThread(function()
    while true do
        local sleep = 1000
        local h = tonumber(os.date('%H'))
        local m = tonumber(os.date('%M'))
        local currentTime = string.format('%02d:%02d', h, m)

        local scheduledIds = {}
        for boxId, box in pairs(Config.Boxes) do
            if has_value(box.automatic_time, currentTime) then
                table.insert(scheduledIds, boxId)
            end
        end

        if #scheduledIds > 0 then
            creatdorp(scheduledIds)
            sleep = 60000
        end

        Wait(sleep)
    end
end)

CreateThread(function()
    while true do
        local sleep = 60000
        if isevent then
            sleep = 10000
            local players = GetPlayers()
            if #players > 0 then
                TriggerClientEvent('air:gettime', tonumber(players[1]))
            end
        end
        Wait(sleep)
    end
end)

RegisterNetEvent('hc_airdrop:server:spectateKillfeed', function(enabled)
    local src = source
    if enabled then
        if matchStarted and isKillstackReady() and isPlayerAdmin(src) then
            activeKillfeedPlayers[src] = true
            pcall(function()
                exports.tg_killstack:SetKillfeedVisible(src, true)
            end)
        end
    else
        if not participants[src] then
            disablePlayerKillfeed(src)
        end
    end
end)

AddEventHandler('onResourceStop', function(resourceName)
    if resourceName ~= GetCurrentResourceName() then return end
    clearAllMatchKillfeed()
end)

lib.callback.register('reawx_airdrop:callback:getbox', function(source)
    return {
        item = airbox,
        admin = isPlayerAdmin(source),
    }
end)

lib.callback.register('reawx:airdrop:getjoin', function(source, id)
    if not joinOpen or matchStarted then return false, false end
    local locKey = findLocationKey(itemlist, id)
    if not locKey then return false, false end

    if participants[source] then
        return true, teleportPhase
    end

    if itemlist[locKey].player_limit_enable then
        if itemlist[locKey].player_count < itemlist[locKey].player_limit_count then
            itemlist[locKey].player_count = itemlist[locKey].player_count + 1
            participants[source] = {
                team = nil,
                alive = true,
                boxLoc = locKey,
            }

            for _, v in pairs(airbox) do
                if v.id == itemlist[locKey].id then
                    v.player_count = itemlist[locKey].player_count
                    TriggerClientEvent('reawx:airdrop:setplayer', -1, v.player_count, v.player_limit_count, v.eventid, v.player_limit_enable, v.item)
                    break
                end
            end
            return true, teleportPhase
        else
            return false, false
        end
    else
        participants[source] = {
            team = nil,
            alive = true,
            boxLoc = locKey,
        }
        return true, teleportPhase
    end
end)

lib.callback.register('hc_airdrop:callback:canOpenBox', function(source)
    if not matchStarted then
        return false, 'Sự kiện hòm thính chưa bắt đầu!'
    end

    recalculateTeams()
    if aliveTeamsCount > 1 then
        return false, ('Chưa thể mở hòm thính! Còn %d đội đang sống sót — hãy tiêu diệt hết đối thủ trước!'):format(aliveTeamsCount)
    end

    local p = participants[source]
    if not p or not p.alive then
        return false, 'Bạn không còn sống trong sự kiện hòm thính!'
    end

    if winningTeamId and p.team ~= winningTeamId then
        return false, 'Chỉ đội sống sót cuối cùng mới được mở hòm thính!'
    end

    return true
end)

lib.addCommand(Config.Command.start_airdrop or 'start_airdrop', {
    help = 'Bắt đầu sự kiện Hòm Thính (Admin)',
    params = {
        {
            name = 'id',
            type = 'number',
            help = 'ID hòm thính muốn thả (để trống để thả tất cả)',
            optional = true,
        },
        {
            name = 'mode',
            type = 'string',
            help = 'Nhập "here" để thả tại vị trí đang đứng',
            optional = true,
        },
    },
}, function(source, args)
    if source ~= 0 and not isPlayerAdmin(source) then
        TriggerClientEvent('ox_lib:notify', source, {
            title = 'Hòm Thính',
            description = 'Bạn không có quyền sử dụng lệnh này',
            type = 'error',
        })
        return
    end

    local targetIds = {}
    if args.id then
        if not Config.Boxes[args.id] then
            if source ~= 0 then
                TriggerClientEvent('ox_lib:notify', source, {
                    title = 'Hòm Thính',
                    description = ('Không tìm thấy hòm thính có ID %s'):format(args.id),
                    type = 'error',
                })
            else
                print(('[hc_airdrop] Không tìm thấy hòm thính có ID %s'):format(args.id))
            end
            return
        end
        targetIds = { args.id }
    else
        for boxId in pairs(Config.Boxes) do
            table.insert(targetIds, boxId)
        end
        table.sort(targetIds)
    end

    if #targetIds == 0 then
        if source ~= 0 then
            TriggerClientEvent('ox_lib:notify', source, {
                title = 'Hòm Thính',
                description = 'Không có hòm thính nào được cấu hình',
                type = 'error',
            })
        end
        return
    end

    local customCoords = nil
    if args.mode == 'here' and source ~= 0 then
        customCoords = GetEntityCoords(GetPlayerPed(source))
    end

    creatdorp(targetIds, customCoords)

    if source == 0 then
        print(('[hc_airdrop] Đã bắt đầu sự kiện Hòm Thính (%d hòm)'):format(#targetIds))
    end
end)
lib.addCommand(Config.Command.end_airdrop or 'end_airdrop', {
    help = 'Kết thúc sự kiện Hòm Thính và đưa người tham gia về vị trí cũ (Admin)',
}, function(source)
    if source ~= 0 and not isPlayerAdmin(source) then
        TriggerClientEvent('ox_lib:notify', source, {
            title = 'Hòm Thính',
            description = 'Bạn không có quyền sử dụng lệnh này',
            type = 'error',
        })
        return
    end

    if not isevent and not matchStarted and #airbox == 0 then
        if source ~= 0 then
            TriggerClientEvent('ox_lib:notify', source, {
                title = 'Hòm Thính',
                description = 'Hiện không có sự kiện nào đang diễn ra',
                type = 'error',
            })
        else
            print('[hc_airdrop] Hiện không có sự kiện nào đang diễn ra')
        end
        return
    end

    matchSessionId = matchSessionId + 1
    isevent = false
    pickairdorp = {}
    airbox = {}
    posis = {}
    itemlist = {}
    resetMatchState()

    TriggerClientEvent('air:end', -1)

    if source == 0 then
        print('[hc_airdrop] Đã kết thúc sự kiện Hòm Thính')
    else
        TriggerClientEvent('ox_lib:notify', source, {
            title = 'Hòm Thính',
            description = 'Đã kết thúc sự kiện và đưa người tham gia về vị trí cũ',
            type = 'success',
            duration = 4000,
        })
    end
end)
