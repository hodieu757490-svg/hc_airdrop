Config = Config or {}
Config.Boxes = {}

isBusy = false
oldSkin = {}

CreateThread(function()
    for _, v in pairs(_G) do
        if type(v) == 'table' and v ~= Config and type(rawget(v, 'Boxes')) == 'table' then
            for k, box in pairs(rawget(v, 'Boxes')) do
                Config.Boxes[k] = box
            end
        end
    end

    Config.ClientFramework()
    TriggerServerEvent('airdorp:checkevent')
end)
