Config = Config or {}

Config.Debug = false -- Chế độ nhà phát triển

Config.EventRoute = {
    ['onPlayerDeath'] = 'qbx_medical:client:onPlayerDied',   -- Tên sự kiện khi nhân vật tử vong
    ['onPlayerSpawn'] = 'QBCore:Client:OnPlayerLoaded',      -- Tên sự kiện khi nhân vật tải xong
    ['Revive'] = 'qbx_medical:client:playerRevived',         -- Tên sự kiện hồi sinh nhân vật
    ['LoadSkin'] = 'illenium-appearance:client:reloadSkin',  -- Tên sự kiện khôi phục trang phục
}

Config.PathImage = 'nui://ox_inventory/web/images/' -- Đường dẫn hình ảnh vật phẩm (ox_inventory)

Config.Keys = {
    action = 38,     -- Phím tương tác (mặc định: E)
    join = 'o',      -- Phím tham gia sự kiện hòm thính trong thời gian chờ
    teleport = 'g',  -- Phím mở menu dịch chuyển hòm thính
    hide = 0,        -- Phím ẩn/hiện bảng thông báo hòm thính (mặc định: V)
}

Config.BypassRole = {
    'admin',
    'god',
    'group.admin',
}
