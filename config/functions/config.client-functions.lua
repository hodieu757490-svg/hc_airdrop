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

local SKIN_COMPONENTS = { 1, 3, 4, 5, 6, 7, 8, 9, 10, 11 }
local SKIN_PROPS = { 0, 1, 2, 6, 7 }

local function getPlayerCitizenId()
    return QBX and QBX.PlayerData and QBX.PlayerData.citizenid or nil
end

local function getSkinKvpKey(cid)
    cid = cid or getPlayerCitizenId()
    if not cid or cid == '' then return nil end
    return 'hc_airdrop:skin:' .. tostring(cid)
end

local function applySavedSkinSnapshot(ped, snapshot)
    if not snapshot or not DoesEntityExist(ped) then return false end
    if snapshot.model and GetEntityModel(ped) ~= snapshot.model then
        return false
    end

    if type(snapshot.components) == 'table' then
        for compKey, data in pairs(snapshot.components) do
            local compId = tonumber(compKey)
            if compId and type(data) == 'table' and data.drawable ~= nil then
                SetPedComponentVariation(ped, compId, data.drawable, data.texture or 0, data.palette or 2)
            end
        end
    end

    if type(snapshot.props) == 'table' then
        for propKey, data in pairs(snapshot.props) do
            local propId = tonumber(propKey)
            if propId and type(data) == 'table' then
                if data.drawable == nil or data.drawable < 0 then
                    ClearPedProp(ped, propId)
                else
                    SetPedPropIndex(ped, propId, data.drawable, math.max(0, data.texture or 0), true)
                end
            end
        end
    end

    return true
end

Config.ClientSaveSkin = function()
    if oldSkin and oldSkin.saved then
        return
    end

    local ped = PlayerPedId()
    if not DoesEntityExist(ped) then return end

    local snapshot = {
        saved = true,
        model = GetEntityModel(ped),
        components = {},
        props = {},
    }

    for _, compId in ipairs(SKIN_COMPONENTS) do
        snapshot.components[tostring(compId)] = {
            drawable = GetPedDrawableVariation(ped, compId),
            texture = GetPedTextureVariation(ped, compId),
            palette = GetPedPaletteVariation(ped, compId),
        }
    end

    for _, propId in ipairs(SKIN_PROPS) do
        local propDrawable = GetPedPropIndex(ped, propId)
        snapshot.props[tostring(propId)] = {
            drawable = propDrawable,
            texture = propDrawable >= 0 and GetPedPropTextureIndex(ped, propId) or 0,
        }
    end

    oldSkin = snapshot

    local kvpKey = getSkinKvpKey()
    if kvpKey then
        SetResourceKvp(kvpKey, json.encode(snapshot))
    end
end

Config.ClientClearSavedSkin = function(cid)
    oldSkin = {}
    local kvpKey = getSkinKvpKey(cid)
    if kvpKey then
        DeleteResourceKvp(kvpKey)
    end
end

Config.ClientHasPendingSkin = function(cid)
    local kvpKey = getSkinKvpKey(cid)
    if not kvpKey then return false end
    local raw = GetResourceKvpString(kvpKey)
    return raw ~= nil and raw ~= ''
end

Config.ClientApplySkin = function(skinDetail)
    if not skinDetail then return end
    local ped = PlayerPedId()
    if not DoesEntityExist(ped) then return end

    -- Chỉ lưu trang phục gốc của người chơi đúng 1 lần trước khi mặc đồ sự kiện / đồ đội
    Config.ClientSaveSkin()

    local model = GetEntityModel(ped)
    local isMale = (model == `mp_m_freemode_01`) or (model ~= `mp_f_freemode_01` and IsPedMale(ped))
    local outfit = isMale and skinDetail.male or skinDetail.female
    if not outfit then return end

    if outfit['mask_1'] ~= nil then SetPedComponentVariation(ped, 1, outfit['mask_1'], outfit['mask_2'] or 0, 2) end
    if outfit['arms'] ~= nil then SetPedComponentVariation(ped, 3, outfit['arms'], outfit['arms_2'] or 0, 2) end
    if outfit['pants_1'] ~= nil then SetPedComponentVariation(ped, 4, outfit['pants_1'], outfit['pants_2'] or 0, 2) end
    if outfit['bags_1'] ~= nil then SetPedComponentVariation(ped, 5, outfit['bags_1'], outfit['bags_2'] or 0, 2) end
    if outfit['shoes_1'] ~= nil then SetPedComponentVariation(ped, 6, outfit['shoes_1'], outfit['shoes_2'] or 0, 2) end
    if outfit['chain_1'] ~= nil then SetPedComponentVariation(ped, 7, outfit['chain_1'], outfit['chain_2'] or 0, 2) end
    if outfit['tshirt_1'] ~= nil then SetPedComponentVariation(ped, 8, outfit['tshirt_1'], outfit['tshirt_2'] or 0, 2) end
    if outfit['bproof_1'] ~= nil then SetPedComponentVariation(ped, 9, outfit['bproof_1'], outfit['bproof_2'] or 0, 2) end
    if outfit['decals_1'] ~= nil then SetPedComponentVariation(ped, 10, outfit['decals_1'], outfit['decals_2'] or 0, 2) end
    if outfit['torso_1'] ~= nil then SetPedComponentVariation(ped, 11, outfit['torso_1'], outfit['torso_2'] or 0, 2) end

    local propMap = {
        { key1 = 'helmet_1',    key2 = 'helmet_2',    propId = 0 },
        { key1 = 'glasses_1',   key2 = 'glasses_2',   propId = 1 },
        { key1 = 'ears_1',      key2 = 'ears_2',      propId = 2 },
        { key1 = 'watches_1',   key2 = 'watches_2',   propId = 6 },
        { key1 = 'bracelets_1', key2 = 'bracelets_2', propId = 7 },
    }
    for _, p in ipairs(propMap) do
        local val = outfit[p.key1]
        if val ~= nil then
            if val < 0 then
                ClearPedProp(ped, p.propId)
            else
                SetPedPropIndex(ped, p.propId, val, outfit[p.key2] or 0, true)
            end
        end
    end
end

Config.ClientReloadSkin = function(forceReloadEvent)
    local snapshot = (oldSkin and oldSkin.saved) and oldSkin or nil
    local kvpKey = getSkinKvpKey()

    if not snapshot and kvpKey then
        local raw = GetResourceKvpString(kvpKey)
        if raw and raw ~= '' then
            local ok, decoded = pcall(json.decode, raw)
            if ok and type(decoded) == 'table' and decoded.saved then
                snapshot = decoded
            end
        end
    end

    oldSkin = {}
    if kvpKey then
        DeleteResourceKvp(kvpKey)
    end

    local ped = PlayerPedId()
    if snapshot and applySavedSkinSnapshot(ped, snapshot) then
        return
    end

    if forceReloadEvent or snapshot then
        CreateThread(function()
            local waited = 0
            while waited < 1500 do
                local meta = QBX.PlayerData and QBX.PlayerData.metadata
                local curPed = PlayerPedId()
                if not (meta and (meta.isdead or meta.inlaststand)) and not IsPedFalling(curPed) then
                    break
                end
                Wait(100)
                waited = waited + 100
            end
            TriggerEvent(Config.EventRoute['LoadSkin'], true)
        end)
    end
end
