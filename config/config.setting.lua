Config = Config or {}

Config.Command = {
    call_airdrop = 'airdrop',        -- Lệnh gọi hòm thính
    start_airdrop = 'start_airdrop', -- Lệnh bắt đầu sự kiện hòm thính (Admin)
    join_airdrop = 'join_airdrop',   -- Lệnh tham gia hòm thính (phím O)
    end_airdrop = 'end_airdrop',       -- Lệnh kết thúc sự kiện hòm thính (Admin)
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
    enable_killfeed = true,          -- Bật/tắt hiển thị Killfeed (tg_killstack) theo 4 đội khi vào trận
    change_team_skin = true,         -- Tự động mặc đồng phục theo màu từng đội khi chia 4 đội
    pre_teleport_seconds = 15,       -- Số giây cuối trước khi bắt đầu mới dịch chuyển người tham gia lên sự kiện
    match_duration = 15,             -- Thời gian đếm ngược diễn ra sự kiện sau khi bắt đầu (phút)
    winner_animation = {
        male = {
            dict = 'anim@amb@nightclub@mini@dance@dance_solo@male@var_a@',
            name = 'high_center',
        },
        female = {
            dict = 'anim@amb@nightclub@mini@dance@dance_solo@female@var_a@',
            name = 'med_center',
        },
        duration = 20,
        return_delay = 1.5,
    },
    lobby_coords = vec4(-3246.63, -1200.32, 520.06, 276.09), -- Tọa độ chờ tạm khi dịch chuyển ở 15 giây cuối
    team_spawns = {
        [1] = {
            name = 'Đội Trắng',
            color = '#f8fafc',
            logo = nil, -- Logo đội trên killfeed (ví dụ './img/white.png' hoặc URL 'https://...'; nil = logo mặc định)
            blipColor = 0,
            radio = 901,
            coords = vector4(-3249.99, -1130.57, 520.0, 181.63),
            skin = {
                male = {
                    ['tshirt_1'] = 15,  ['tshirt_2'] = 0,
                    ['torso_1']  = 111, ['torso_2']  = 0,  -- Áo khoác trắng
                    ['decals_1'] = 0,   ['decals_2'] = 0,
                    ['arms']     = 4,   ['arms_2']   = 0,
                    ['pants_1']  = 4,   ['pants_2']  = 4,  -- Quần trắng
                    ['shoes_1']  = 1,   ['shoes_2']  = 0,  -- Giày trắng
                    ['mask_1']   = 0,   ['mask_2']   = 0,
                    ['bproof_1'] = 0,   ['bproof_2'] = 0,
                    ['chain_1']  = 0,   ['chain_2']  = 0,
                    ['bags_1']   = 0,   ['bags_2']   = 0,
                },
                female = {
                    ['tshirt_1'] = 14,  ['tshirt_2'] = 0,
                    ['torso_1']  = 103, ['torso_2']  = 0,  -- Áo khoác trắng
                    ['decals_1'] = 0,   ['decals_2'] = 0,
                    ['arms']     = 3,   ['arms_2']   = 0,
                    ['pants_1']  = 4,   ['pants_2']  = 4,  -- Quần trắng
                    ['shoes_1']  = 1,   ['shoes_2']  = 0,  -- Giày trắng
                    ['mask_1']   = 0,   ['mask_2']   = 0,
                    ['bproof_1'] = 0,   ['bproof_2'] = 0,
                    ['chain_1']  = 0,   ['chain_2']  = 0,
                    ['bags_1']   = 0,   ['bags_2']   = 0,
                },
            },
        },
        [2] = {
            name = 'Đội Hồng',
            color = '#ff5ca8',
            logo = nil,
            blipColor = 8,
            radio = 902,
            coords = vector4(-3249.84, -1269.57, 520.0, 0.0),
            skin = {
                male = {
                    ['tshirt_1'] = 15,  ['tshirt_2'] = 0,
                    ['torso_1']  = 111, ['torso_2']  = 11, -- Áo khoác hồng
                    ['decals_1'] = 0,   ['decals_2'] = 0,
                    ['arms']     = 4,   ['arms_2']   = 0,
                    ['pants_1']  = 4,   ['pants_2']  = 0,  -- Quần đen phối hồng
                    ['shoes_1']  = 1,   ['shoes_2']  = 1,  -- Giày đen
                    ['mask_1']   = 0,   ['mask_2']   = 0,
                    ['bproof_1'] = 0,   ['bproof_2'] = 0,
                    ['chain_1']  = 0,   ['chain_2']  = 0,
                    ['bags_1']   = 0,   ['bags_2']   = 0,
                },
                female = {
                    ['tshirt_1'] = 14,  ['tshirt_2'] = 0,
                    ['torso_1']  = 103, ['torso_2']  = 11, -- Áo khoác hồng
                    ['decals_1'] = 0,   ['decals_2'] = 0,
                    ['arms']     = 3,   ['arms_2']   = 0,
                    ['pants_1']  = 4,   ['pants_2']  = 0,  -- Quần đen phối hồng
                    ['shoes_1']  = 1,   ['shoes_2']  = 1,  -- Giày đen
                    ['mask_1']   = 0,   ['mask_2']   = 0,
                    ['bproof_1'] = 0,   ['bproof_2'] = 0,
                    ['chain_1']  = 0,   ['chain_2']  = 0,
                    ['bags_1']   = 0,   ['bags_2']   = 0,
                },
            },
        },
        [3] = {
            name = 'Đội Đen',
            color = '#64748b',
            logo = nil,
            blipColor = 40,
            radio = 903,
            coords = vector4(-3316.33, -1185.61, 519.99, 270.0),
            skin = {
                male = {
                    ['tshirt_1'] = 15,  ['tshirt_2'] = 0,
                    ['torso_1']  = 111, ['torso_2']  = 1,  -- Áo khoác đen
                    ['decals_1'] = 0,   ['decals_2'] = 0,
                    ['arms']     = 4,   ['arms_2']   = 0,
                    ['pants_1']  = 4,   ['pants_2']  = 0,  -- Quần đen
                    ['shoes_1']  = 1,   ['shoes_2']  = 1,  -- Giày đen
                    ['mask_1']   = 0,   ['mask_2']   = 0,
                    ['bproof_1'] = 0,   ['bproof_2'] = 0,
                    ['chain_1']  = 0,   ['chain_2']  = 0,
                    ['bags_1']   = 0,   ['bags_2']   = 0,
                },
                female = {
                    ['tshirt_1'] = 14,  ['tshirt_2'] = 0,
                    ['torso_1']  = 103, ['torso_2']  = 1,  -- Áo khoác đen
                    ['decals_1'] = 0,   ['decals_2'] = 0,
                    ['arms']     = 3,   ['arms_2']   = 0,
                    ['pants_1']  = 4,   ['pants_2']  = 0,  -- Quần đen
                    ['shoes_1']  = 1,   ['shoes_2']  = 1,  -- Giày đen
                    ['mask_1']   = 0,   ['mask_2']   = 0,
                    ['bproof_1'] = 0,   ['bproof_2'] = 0,
                    ['chain_1']  = 0,   ['chain_2']  = 0,
                    ['bags_1']   = 0,   ['bags_2']   = 0,
                },
            },
        },
        [4] = {
            name = 'Đội Xanh Dương',
            color = '#1e90ff',
            logo = nil,
            blipColor = 3,
            radio = 904,
            coords = vector4(-3183.52, -1216.13, 519.99, 90.0),
            skin = {
                male = {
                    ['tshirt_1'] = 15,  ['tshirt_2'] = 0,
                    ['torso_1']  = 111, ['torso_2']  = 3,  -- Áo khoác xanh dương
                    ['decals_1'] = 0,   ['decals_2'] = 0,
                    ['arms']     = 4,   ['arms_2']   = 0,
                    ['pants_1']  = 4,   ['pants_2']  = 1,  -- Quần xanh dương
                    ['shoes_1']  = 1,   ['shoes_2']  = 0,  -- Giày trắng
                    ['mask_1']   = 0,   ['mask_2']   = 0,
                    ['bproof_1'] = 0,   ['bproof_2'] = 0,
                    ['chain_1']  = 0,   ['chain_2']  = 0,
                    ['bags_1']   = 0,   ['bags_2']   = 0,
                },
                female = {
                    ['tshirt_1'] = 14,  ['tshirt_2'] = 0,
                    ['torso_1']  = 103, ['torso_2']  = 3,  -- Áo khoác xanh dương
                    ['decals_1'] = 0,   ['decals_2'] = 0,
                    ['arms']     = 3,   ['arms_2']   = 0,
                    ['pants_1']  = 4,   ['pants_2']  = 1,  -- Quần xanh dương
                    ['shoes_1']  = 1,   ['shoes_2']  = 0,  -- Giày trắng
                    ['mask_1']   = 0,   ['mask_2']   = 0,
                    ['bproof_1'] = 0,   ['bproof_2'] = 0,
                    ['chain_1']  = 0,   ['chain_2']  = 0,
                    ['bags_1']   = 0,   ['bags_2']   = 0,
                },
            },
        },
    },
    marker = {
        initial_radius = 100.0,      -- Bán kính ban đầu của vòng hòm thính
        end_radius = 10.0,           -- Bán kính cuối cùng của vòng hòm thính
        squeeze_per_sec = 0.3,       -- Tốc độ thu hẹp mỗi giây (0.3m/giây = thu hết 90m trong 5 phút)
    }
}
