Config = Config or {}

Config.Command = {
    call_airdrop = 'airdrop',        -- Lệnh gọi hòm thính
    start_airdrop = 'start_airdrop', -- Lệnh bắt đầu sự kiện hòm thính (Admin)
    join_airdrop = 'join_airdrop',   -- Lệnh tham gia hòm thính (phím O)
    teleport = 'tpa',                -- Lệnh mở menu dịch chuyển hòm thính
    admin = 'airdropAdmin',          -- Lệnh mở menu Quản trị viên
}

Config.Sound = {
    enable = true,                  -- Bật/tắt âm thanh của hòm thính
    volume = 0.5,                   -- Âm lượng (0.0 - 1.0)
}

Config.SoundList = {
    airdrop = 'sound.ogg',          -- Âm thanh khi hòm thính xuất hiện
    openmenu = 'sound.ogg',         -- Âm thanh khi mở menu
    click = 'sound.ogg',            -- Âm thanh khi nhấn nút
}

Config.Main = {
    enable_blips = false,            -- Bật/tắt toàn bộ blip hòm thính trên bản đồ
    enable_entry_by_vehicle = false, -- Cho phép phương tiện đi vào khu vực hòm thính hay không
    lobby_coords = vector4(-3249.99, -1130.57, 520.0, 181.63), -- Tọa độ chờ tạm khi nhấn O tham gia
    team_spawns = {
        [1] = { name = 'Đội Trắng',      color = '#f8fafc', blipColor = 0, radio = 901, coords = vector4(-3249.99, -1130.57, 520.0, 181.63) },
        [2] = { name = 'Đội Hồng',       color = '#ff5ca8', blipColor = 8, radio = 902, coords = vector4(-3249.84, -1269.57, 520.0, 0.0) },
        [3] = { name = 'Đội Đen',        color = '#64748b', blipColor = 40, radio = 903, coords = vector4(-3316.33, -1185.61, 519.99, 270.0) },
        [4] = { name = 'Đội Xanh Dương', color = '#1e90ff', blipColor = 3, radio = 904, coords = vector4(-3183.52, -1216.13, 519.99, 90.0) },
    },
    marker = {
        initial_radius = 100.0,      -- Bán kính ban đầu của vòng hòm thính
        end_radius = 10.0,           -- Bán kính cuối cùng của vòng hòm thính
        squeeze_per_sec = 0.3,       -- Tốc độ thu hẹp mỗi giây (0.3m/giây = thu hết 90m trong 5 phút)
    }
}
