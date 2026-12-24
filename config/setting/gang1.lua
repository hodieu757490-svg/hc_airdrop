_G.Gang1 = {
    Boxes = {
        [1] = { -- Mã ID hòm thính
            box_name = 'Hòm Thính Sự Kiện', -- Tên hòm thính
            image_file_name = 'citizen', -- Tên file hình ảnh hòm thính
            object_name = 'hei_prop_carrier_cargo_04a', -- Tên model vật thể hòm thính
            detail = 'Tất cả người chơi đều có thể tham gia',
            player_limit = {
                enable = true, -- Giới hạn số người tham gia (bật: không thể tự do ra/vào; tắt: ra/vào bình thường)
                count = 100 -- Số lượng người chơi tối đa được tham gia
            },
            automatic_time = {
                '06:00',
                '07:00',
                '08:00',
                '18:09',
            },
            warp = true, -- Cho phép dịch chuyển vào khu vực hòm thính
            canview = true, -- Cho phép vào chế độ quan sát
            open_time = 1, -- Thời gian chờ trước khi hòm thính rơi (phút)
            unlock_time = 1, -- Thời gian chờ tham gia trước khi bắt đầu và chia 4 đội (phút)
            remove_time = 1, -- Thời gian tự động xóa hòm thính sau khi mở khóa (phút)
            remove_health = 5, -- Lượng máu bị bo đốt mỗi giây khi ở ngoài vòng bo

            marker_color = { r = 255, g = 30, b = 30, a = 120 }, -- Màu đỏ của vòng thu bo hòm thính
            animation = { dict = 'anim@amb@clubhouse@tutorial@bkr_tut_ig3@', name = 'machinic_loop_mechandplayer' }, -- Hành động khi nhặt hòm thính
            duration = 30, -- Thời gian mở hòm thính (giây)
            label = 'Đang mở hòm thính...', -- Nội dung hiển thị trên thanh tiến trình
            coords = { -- Tọa độ điểm rơi hòm thính và tâm vòng bo
                vector3(-3250.03, -1200.2, 520.06),
            },

            rewards = {
                [1] = {
                    type = 'item', -- Loại phần thưởng ('item' = vật phẩm / 'account' = tiền)
                    name = 'copper', -- Tên vật phẩm hoặc loại tiền ('cash', 'bank', 'black_money')
                    label = 'Đồng', -- Tên hiển thị phần thưởng
                    count = 1, -- Số lượng nhận được
                    percent = 100 -- Tỉ lệ nhận được (%)
                },
                [2] = {
                    type = 'item',
                    name = 'copper',
                    label = 'Đồng',
                    count = 1,
                    percent = 100
                },
                [3] = {
                    type = 'item',
                    name = 'copper',
                    label = 'Đồng',
                    count = 1,
                    percent = 100
                },
                [4] = {
                    type = 'item',
                    name = 'copper',
                    label = 'Đồng',
                    count = 1,
                    percent = 100
                },
                [5] = {
                    type = 'item',
                    name = 'copper',
                    label = 'Đồng',
                    count = 1,
                    percent = 100
                },
            },

            require = {}, -- Không yêu cầu vật phẩm hay tiền để tham gia
            blacklist_jobs = {}, -- Để trống để tất cả nghề nghiệp đều có thể tham gia
            blips = {
                sprite = 94, -- Biểu tượng trên bản đồ
                scale = 1.0, -- Kích thước biểu tượng
                color = 2, -- Màu sắc biểu tượng
                title = 'Hòm Thính Sự Kiện', -- Tên hiển thị trên bản đồ

                zone = {
                    enable = true, -- Bật/tắt vòng khu vực trên bản đồ
                    color = 3, -- Màu xanh dương của vòng bo trên bản đồ
                    opacity = 120 -- Độ mờ của vòng khu vực
                }
            },
            changeSkin = false, -- Đồng phục 4 đội được cấu hình tại Config.Main.team_spawns (config.setting.lua). Bật true nếu muốn mặc thêm đồ chờ lúc ở sảnh.
            skin_detail = {
                male = {
                    ['tshirt_1'] = 15,  ['tshirt_2'] = 0,
                    ['torso_1']  = 146, ['torso_2']  = 0,
                    ['decals_1'] = 0,   ['decals_2'] = 0,
                    ['arms']     = 0,   ['pants_1']  = 3,
                    ['pants_2']  = 7,   ['shoes_1']  = 12,
                    ['shoes_2']  = 12,  ['chain_1']  = 50,
                    ['chain_2']  = 0
                },
                female = {
                    ['tshirt_1'] = 3,   ['tshirt_2'] = 0,
                    ['torso_1']  = 38,  ['torso_2']  = 3,
                    ['decals_1'] = 0,   ['decals_2'] = 0,
                    ['arms']     = 2,   ['pants_1']  = 3,
                    ['pants_2']  = 15,  ['shoes_1']  = 66,
                    ['shoes_2']  = 5,   ['chain_1']  = 0,
                    ['chain_2']  = 2
                }
            }
        }
    }
}
