Config = Config or {}
Config.Boxes = {}

local pickairdorp = {}
local airbox = {}
local isevent = false
local posis = {}
local itemlist = {}

-- Trạng thái chia 4 đội
local joinOpen = false
local matchStarted = false
local matchSessionId = 0
local participants = {} -- [src] = { team = 1..4, alive = true, boxLoc = vector3 }
local teamCounts = { [1] = 0, [2] = 0, [3] = 0, [4] = 0 }
local aliveTeamsCount = 0
local winningTeamId = nil

local function sendCouncilAnnounce(message)
    TriggerClientEvent('annoucement_nui:annouce_themed', -1, message, 'admin')
end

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
    joinOpen = false
    matchStarted = false
    participants = {}
    teamCounts = { [1] = 0, [2] = 0, [3] = 0, [4] = 0 }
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

local function assignTeamsAndStart(sessionId)
    if sessionId ~= matchSessionId or not isevent or matchStarted then return end

    joinOpen = false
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

    sendCouncilAnnounce('SỰ KIỆN HÒM THÍNH ĐÃ CHÍNH THỨC BẮT ĐẦU! VÒNG BO ĐANG THU VỀ!')
    TriggerClientEvent('hc_airdrop:client:eventStarted', -1, teamCounts, aliveTeamsCount, winningTeamId)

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
        }
        TriggerClientEvent('hc_airdrop:client:matchStart', src, p.team, teamInfo, teamCounts, aliveTeamsCount, winningTeamId)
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

    TriggerClientEvent('hc_airdrop:client:updateTeams', -1, teamCounts, aliveTeamsCount, winningTeamId)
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

RegisterNetEvent('hc_airdrop:server:playerEliminated', function()
    eliminatePlayer(source)
end)

AddEventHandler('playerDropped', function()
    eliminatePlayer(source)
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
        local teamName = (teamId and Config.Main.team_spawns[teamId] and Config.Main.team_spawns[teamId].name) or nil
        if teamName then
            sendCouncilAnnounce(('CHÚC MỪNG %s ĐÃ CHIẾN THẮNG SỰ KIỆN HÒM THÍNH!'):format(teamName))
        else
            sendCouncilAnnounce(('CHÚC MỪNG %s ĐÃ CHIẾN THẮNG SỰ KIỆN HÒM THÍNH!'):format(playerName))
        end

        if #posis < 1 then
            isevent = false
            resetMatchState()
            TriggerClientEvent('air:end', -1)
            airbox = {}
        end

        TriggerClientEvent('air:eventkill', -1, location, id, playerName)

        local boxConfig = Config.Boxes[tonumber(box)]
        if boxConfig and boxConfig.rewards then
            for _, reward in pairs(boxConfig.rewards) do
                Config.ServerCollectingAirdrop(src, reward.type, reward.name, reward.count, reward.percent)
            end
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
    matchStarted = false

    TriggerClientEvent('air:start', -1, itemdata, itemlist)
    sendCouncilAnnounce('SỰ KIỆN HÒM THÍNH SẮP BẮT ĐẦU! NHẤN PHÍM [O] ĐỂ THAM GIA NGAY!')

    local startDelayMs = math.max(1000, math.floor((minUnlockMinutes or 1) * 60 * 1000))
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

lib.callback.register('reawx_airdrop:callback:getbox', function(source)
    return {
        item = airbox,
        admin = isPlayerAdmin(source),
    }
end)

lib.callback.register('reawx:airdrop:getjoin', function(source, id)
    if not joinOpen or matchStarted then return false end
    local locKey = findLocationKey(itemlist, id)
    if not locKey then return false end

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
            return true
        else
            return false
        end
    else
        participants[source] = {
            team = nil,
            alive = true,
            boxLoc = locKey,
        }
        return true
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
