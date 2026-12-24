CreateThread(function()
    while true do
        if cycle and (hasTeleportedToLobby or flyMode) and #cyclelist2 > 0 then
            for _, i in pairs(cyclelist2) do
                if not i.isend then
                    local box = Config.Boxes[tonumber(i.item)]
                    local loc = i.location
                    if box and loc then
                        local radius = (i.initial_radius or Config.Main.marker.initial_radius) * 2.0
                        local color = box.marker_color or { r = 255, g = 30, b = 30, a = 120 }

                        -- Tường vòng bo màu đỏ cao để dễ quan sát từ xa và bên trong
                        DrawMarker(
                            1,
                            loc.x, loc.y, loc.z - 50.0,
                            0.0, 0.0, 0.0,
                            0.0, 0.0, 0.0,
                            radius, radius, 250.0,
                            color.r, color.g, color.b, color.a,
                            false, false, 2, false, nil, nil, false
                        )

                        -- Viền vòng bo đậm sát mặt đất để nhận biết ranh giới chính xác
                        DrawMarker(
                            1,
                            loc.x, loc.y, loc.z - 1.0,
                            0.0, 0.0, 0.0,
                            0.0, 0.0, 0.0,
                            radius, radius, 2.5,
                            color.r, color.g, color.b, math.min(220, (color.a or 120) + 80),
                            false, false, 2, false, nil, nil, false
                        )
                    end
                end
            end
            Wait(0)
        else
            Wait(500)
        end
    end
end)
