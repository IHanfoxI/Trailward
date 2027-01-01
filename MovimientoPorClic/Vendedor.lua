local _, addon = ...
local L = addon.L

-- Grey items only, and never a favorite.
local function SellJunk(db)
    local sold = 0
    for bag = Enum.BagIndex.Backpack, Enum.BagIndex.Bag_4 do
        for slot = 1, C_Container.GetContainerNumSlots(bag) do
            local info = C_Container.GetContainerItemInfo(bag, slot)
            if info and info.quality == Enum.ItemQuality.Poor and not info.hasNoValue and not info.isLocked
                and not (db.bagFavorites and db.bagFavorites[info.itemID]) then
                C_Container.UseContainerItem(bag, slot)
                sold = sold + 1
            end
        end
    end
    if sold > 0 then addon.Say((L("Sold %d junk items.")):format(sold)) end
end

local function Repair()
    if not CanMerchantRepair or not CanMerchantRepair() then return end
    local cost, needed = GetRepairAllCost()
    if not needed or cost <= 0 then return end
    if GetMoney() < cost then
        addon.Say(L("Not enough money to repair."))
        return
    end
    RepairAllItems()
    local coins = C_CurrencyInfo and C_CurrencyInfo.GetCoinTextureString or GetCoinTextureString
    addon.Say((L("Repaired for %s.")):format(coins(cost)))
end

local merchant = CreateFrame("Frame")
merchant:RegisterEvent("MERCHANT_SHOW")
merchant:SetScript("OnEvent", function()
    local db = MovimientoPorClicDB
    if not db or IsShiftKeyDown() then return end
    if db.autoSellJunk then SellJunk(db) end
    if db.autoRepair then Repair() end
end)
