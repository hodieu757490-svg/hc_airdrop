Config = Config or {}

Config.ServerFramework = function()
end

Config.ServerCollectingAirdrop = function(source, rewardType, name, amount, percent)
    local random = math.random(1, 100)
    if random <= percent then
        if rewardType == 'item' then
            exports.ox_inventory:AddItem(source, name, amount)
        elseif rewardType == 'account' then
            if name == 'black_money' then
                exports.ox_inventory:AddItem(source, 'black_money', amount)
            else
                local moneyType = (name == 'money') and 'cash' or name
                exports.qbx_core:AddMoney(source, moneyType, amount, 'airdrop-reward')
            end
        end
    end
end
