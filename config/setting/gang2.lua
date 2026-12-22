_G.Gang2 = {
    Boxes = {
        [2] = { -- Mã ID hòm thính
            box_name = 'Hòm Thính Băng Đảng 2', -- Tên hòm thính
            image_file_name = 'citizen', -- Tên file hình ảnh hòm thính
            object_name = 'hei_prop_carrier_cargo_04a', -- Tên model vật thể hòm thính
            detail = 'Chỉ dành cho người dân tham gia',
            player_limit = {
                enable = true, -- Giới hạn số người tham gia
                count = 100 -- Số lượng người chơi tối đa được tham gia
            },
            warp = false, -- Cho phép dịch chuyển vào khu vực hòm thính
            canview = true, -- Cho phép vào chế độ quan sát
            open_time = 1, -- Thời gian chờ trước khi hòm thính rơi (phút)
            unlock_time = 1, -- Thời gian chờ mở khóa sau khi rơi xuống đất (phút)
            remove_time = 1, -- Thời gian tự động xóa hòm thính sau khi mở khóa (phút)
            remove_health = 1, -- Lượng máu bị trừ mỗi giây khi ở ngoài vòng bo
            automatic_time = {
                '06:00',
                '07:00',
                '08:00',
                '18:09',
            },

            marker_color = { r = 125, g = 125, b = 255, a = 100 }, -- Màu sắc vòng khu vực hòm thính
            animation = { dict = 'anim@amb@clubhouse@tutorial@bkr_tut_ig3@', name = 'machinic_loop_mechandplayer' }, -- Hành động khi nhặt hòm thính
            duration = 3, -- Thời gian nhặt hòm thính (giây)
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

            blacklist_jobs = { -- Danh sách nghề nghiệp không được phép tham gia
                'police',
                'ambulance'
            },

            blips = {
                sprite = 94, -- Biểu tượng trên bản đồ
                scale = 1.0, -- Kích thước biểu tượng
                color = 2, -- Màu sắc biểu tượng
                title = 'Hòm Thính Băng Đảng', -- Tên hiển thị trên bản đồ

                zone = {
                    enable = true, -- Bật/tắt vòng khu vực trên bản đồ
                    color = 48, -- Màu vòng khu vực
                    opacity = 180 -- Độ mờ của vòng khu vực
                }
            },
        },
    }
}
