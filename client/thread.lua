pickBox = {}

local showingTextUI = false

local function getActiveBoxData(k)
    if not k then return nil end
    for _, v in pairs(cyclelist2) do
        if not v.isend and (tonumber(v.item) == tonumber(k.box) or #(v.location - k.location) < 1.5) then
            return v
        end
    end
    return nil
end

CreateThread(function()
    while true do
        local nearby = false
        local canInteract = false

        if cycle and #casebox > 0 then
            local local_ped = PlayerPedId()
            local coords = GetEntityCoords(local_ped)
            local playerJob = QBX.PlayerData and QBX.PlayerData.job and QBX.PlayerData.job.name or nil

            for _, k in pairs(casebox) do
                local box2 = getActiveBoxData(k)
                if box2 ~= nil then
                    local box = Config.Boxes[tonumber(k.box)]
                    local dstCheck = #(k.location - coords)

                    if box and dstCheck <= box2.radius + 10 then
                        if not Config.Main.enable_entry_by_vehicle and IsPedInAnyVehicle(local_ped, true) then
                            Config.ClientNotify('Không được phép lái phương tiện vào khu vực hòm thính', 'error', 2000)
                            TaskLeaveVehicle(local_ped, GetVehiclePedIsIn(local_ped, false), 0)
                            Wait(1000)
                        end

                        if playerJob and has_value(box.blacklist_jobs, playerJob) then
                            Config.ClientNotify('Nghề nghiệp của bạn không được phép tham gia khu vực này', 'error', 2000)
                            Wait(1000)
                        elseif k.event then
                            nearby = true
                            if event and not isBusy and not isDead and dstCheck <= 3.0 then
                                canInteract = true
                                if not showingTextUI then
                                    showingTextUI = true
                                    Config.ClientTextui()
                                end

                                if IsControlJustPressed(0, Config.Keys.action) then
                                    local canOpen, reason = lib.callback.await('hc_airdrop:callback:canOpenBox', false)
                                    if not canOpen then
                                        Config.ClientNotify(reason or 'Chưa thể mở hòm thính!', 'error', 4000)
                                    else
                                        isBusy = true
                                        ispick[k.id] = true
                                        showingTextUI = false
                                        Config.ClientHideTextui()
                                        Config.ClientProgressBar(box, k)
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end

        if not canInteract and showingTextUI then
            showingTextUI = false
            Config.ClientHideTextui()
        end

        Wait(nearby and 5 or 1000)
    end
end)

local lastZoneWarn = 0

CreateThread(function()
    while true do
        if cycle and event and joinair and not isDead and not isFrozenInLobby and #cyclelist2 > 0 then
            local local_ped = PlayerPedId()
            local coords = GetEntityCoords(local_ped)

            for _, box2 in pairs(cyclelist2) do
                if not box2.isend and box2.location and box2.initial_radius then
                    local box = Config.Boxes[tonumber(box2.item)]
                    local dist2D = #(vec2(coords.x, coords.y) - vec2(box2.location.x, box2.location.y))

                    if box and dist2D > box2.initial_radius then
                        local damage = box.remove_health or 5
                        local health = GetEntityHealth(local_ped)

                        if health - damage <= 100 then
                            ApplyDamageToPed(local_ped, health, false)
                            if GetResourceState('qbx_medical') == 'started' then
                                exports.qbx_medical:KillPlayer()
                            end
                        else
                            ApplyDamageToPed(local_ped, damage, false)
                        end

                        ShakeGameplayCam('SMALL_EXPLOSION_SHAKE', 0.08)

                        local now = GetGameTimer()
                        if now - lastZoneWarn >= 3000 then
                            lastZoneWarn = now
                            Config.ClientNotify('Bạn đang ở ngoài vòng bo! Hãy di chuyển vào trong bo ngay!', 'error', 2500)
                        end
                        break
                    end
                end
            end
        end

        Wait(1000)
    end
end)

CreateThread(function()
    while true do
        if event and #cyclelist2 > 0 then
            for _, box2 in pairs(cyclelist2) do
                if not box2.isend and box2.initial_radius ~= nil then
                    box2.initial_radius = box2.initial_radius - (Config.Main.marker.squeeze_per_sec * 0.1)
                    if box2.initial_radius <= box2.end_radius then
                        box2.initial_radius = box2.end_radius
                    end
                end
            end
            Wait(100)
        else
            Wait(500)
        end
    end
end)

CreateThread(function()
    while true do
        if flyMode then
            local playerPed = PlayerPedId()
            local x, y, z = getPosition()
            local dx, dy, dz = getCamDirection()
            local speed = 1.0
            SetEntityVelocity(playerPed, 0.0001, 0.0001, 0.0001)
            if IsControlPressed(0, 32) then -- Di chuyển tới
                x = x + speed * dx
                y = y + speed * dy
                z = z + speed * dz
            end
            if IsControlPressed(0, 269) then -- Di chuyển lùi
                x = x - speed * dx
                y = y - speed * dy
                z = z - speed * dz
            end
            SetEntityCoordsNoOffset(playerPed, x, y, z, true, true, true)
            Wait(0)
        else
            Wait(500)
        end
    end
end)

local uiShow = true

CreateThread(function()
    while true do
        if Isevent then
            if IsControlJustPressed(0, Config.Keys.hide) then
                uiShow = not uiShow
                SendNUIMessage({
                    action = uiShow and 'show' or 'hide',
                })
            end
            Wait(0)
        else
            Wait(1000)
        end
    end
end)
