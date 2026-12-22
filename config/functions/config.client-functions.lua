Config = Config or {}

Config.ClientFramework = function()
    while not LocalPlayer.state.isLoggedIn do
        Wait(500)
    end
end

Config.ClientAfterCollectingAirdrop = function()
    -- Hành động thực hiện sau khi nhặt hòm thính (chỉ áp dụng cho người nhặt)
end

Config.ClientAfterSomeoneCollectingAirdrop = function()
    -- Hành động thực hiện khi có người nhặt được hòm thính (áp dụng cho tất cả người tham gia trong khu vực), ví dụ: hồi máu
end

Config.ClientProgressBar = function(box, val)
    local success = lib.progressBar({
        duration = box.duration * 1000,
        label = box.label or 'Đang mở hòm thính...',
        useWhileDead = false,
        canCancel = true,
        disable = {
            move = true,
            car = true,
            mouse = false,
            combat = true,
        },
        anim = {
            dict = box.animation.dict,
            clip = box.animation.name,
        },
    })

    isBusy = false
    if success then
        Resive(val)
    else
        ispick[val.id] = false
    end
end

Config.ClientAfterJoin = function()
    -- Hành động sau khi người chơi dịch chuyển tham gia hòm thính
end

Config.ClientNotify = function(txt, notifyType, time)
    local oxType = notifyType
    if oxType == 'err' then
        oxType = 'error'
    elseif not oxType then
        oxType = 'inform'
    end

    lib.notify({
        title = 'Hòm Thính',
        description = txt,
        type = oxType,
        duration = time or 3000,
    })
end

Config.ClientTextui = function()
    lib.showTextUI('[E] - Mở hòm thính', {
        position = 'left-center',
        icon = 'box-open',
    })
end

Config.ClientHideTextui = function()
    lib.hideTextUI()
end

Config.ClientApplySkin = function(skinDetail)
    if not skinDetail then return end
    local ped = PlayerPedId()
    local isMale = GetEntityModel(ped) == `mp_m_freemode_01`
    local outfit = isMale and skinDetail.male or skinDetail.female
    if not outfit then return end

    if outfit['tshirt_1'] then SetPedComponentVariation(ped, 8, outfit['tshirt_1'], outfit['tshirt_2'] or 0, 2) end
    if outfit['torso_1'] then SetPedComponentVariation(ped, 11, outfit['torso_1'], outfit['torso_2'] or 0, 2) end
    if outfit['decals_1'] then SetPedComponentVariation(ped, 10, outfit['decals_1'], outfit['decals_2'] or 0, 2) end
    if outfit['arms'] then SetPedComponentVariation(ped, 3, outfit['arms'], 0, 2) end
    if outfit['pants_1'] then SetPedComponentVariation(ped, 4, outfit['pants_1'], outfit['pants_2'] or 0, 2) end
    if outfit['shoes_1'] then SetPedComponentVariation(ped, 6, outfit['shoes_1'], outfit['shoes_2'] or 0, 2) end
    if outfit['chain_1'] then SetPedComponentVariation(ped, 7, outfit['chain_1'], outfit['chain_2'] or 0, 2) end
end

Config.ClientReloadSkin = function()
    TriggerEvent(Config.EventRoute['LoadSkin'])
end
