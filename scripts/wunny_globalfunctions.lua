-- Reis coelhos vivos NESTE shard. É a fonte da verdade: não depende de haver uma Wunny
-- online para perceber que o rei nasceu ou morreu.
local function HasLivingKing()
    for king in pairs(TheWorld._wunny_bunnykings or {}) do
        if king:IsValid() and not king.components.health:IsDead() then
            return true
        end
    end
    return false
end

local function RegisterKing(king)
    TheWorld._wunny_bunnykings = TheWorld._wunny_bunnykings or {}
    TheWorld._wunny_bunnykings[king] = true

    local function OnGone()
        if TheWorld == nil or not TheWorld._wunny_bunnykings[king] then
            return
        end
        TheWorld._wunny_bunnykings[king] = nil
        if not HasLivingKing() then
            TheWorld:RemoveTag("hasbunnyking")
            TheWorld:PushEvent("onbunnykingdestroyed")
            TheWorld:PushEvent("downgradeBunnys")
        end
    end
    king:ListenForEvent("death", OnGone)
    king:ListenForEvent("onremove", OnGone)

    king:DoTaskInTime(0, function()
        if not king.components.health:IsDead() then
            TheWorld:AddTag("hasbunnyking")
            TheWorld:PushEvent("onbunnykingcreated", { king = king })
            TheWorld:PushEvent("upgradeBunnys")
        end
    end)
end

return {
    HasLivingKing = HasLivingKing,
    RegisterKing = RegisterKing,
    RoyalUpgrade = function(inst)
        if inst.components.health:IsDead() then
            return
        end
        if inst:HasTag("hasKing")
        then
            return
        end

        if not TheWorld:HasTag("hasbunnyking")
        then
            return
        end

        local current_health = inst.health_percent or inst.components.health:GetPercent()
        inst.health_percent = nil

        inst.components.health:SetMaxHealth(inst.components.health.maxhealth + 260)

        inst.components.health:SetPercent(current_health)

        inst.components.combat.externaldamagemultipliers:SetModifier("royalUpgrade", 1.4)
        inst:AddTag("hasKing")
        require("wunny_royal").SetBunnyRoyal(inst, true)
        require("wunny_kinggifts").Watch(inst)
    end,
    RoyalDowngrade = function(inst)
        if inst.components.health:IsDead() then
            return
        end

        if not inst:HasTag("hasKing")
        then
            return
        end
        inst:RemoveTag("hasKing")

        local current_health = inst.health_percent or inst.components.health:GetPercent()
        inst.health_percent = nil

        inst.components.health:SetMaxHealth(inst.components.health.maxhealth - 260)

        inst.components.health:SetPercent(current_health)

        inst.components.combat.externaldamagemultipliers:SetModifier("royalUpgrade", 1)
        inst.components.combat.externaldamagemultipliers:RemoveModifier("royalUpgrade")
        require("wunny_royal").SetBunnyRoyal(inst, false)
        require("wunny_kinggifts").Refresh(inst)
    end,
    OnPickup = function(inst)

    end,
    PickUpRabbit = function(inst)
        inst:AddComponent("inventoryitem")
        inst.components.inventoryitem.nobounce = true
        inst.components.inventoryitem.canbepickedup = false
        inst.components.inventoryitem.canbepickedupalive = true
        inst.components.inventoryitem:SetSinks(true)
        inst.components.inventoryitem.imagename = "bunny"
        inst.components.inventoryitem.atlasname = "images/inventoryimages/bunny.xml"
        MakeFeedableSmallLivestock(inst, 9000000, nil, nil)
        -- inst:ListenForEvent("onpickup", function()
        --     local item = inst.components.inventory:GetEquippedItem(EQUIPSLOTS.HANDS)
        --     if item then
        --         inst.components.inventory:DropItem(item)
        --     end

        --     local item = inst.components.inventory:GetEquippedItem(EQUIPSLOTS.BODY)
        --     if item then
        --         inst.components.inventory:DropItem(item)
        --     end

        --     local item = inst.components.inventory:GetEquippedItem(EQUIPSLOTS.BACK)
        --     if item then
        --         inst.components.inventory:DropItem(item)
        --     end

        --     local item = inst.components.inventory:GetEquippedItem(EQUIPSLOTS.HEAD)
        --     if item then
        --         inst.components.inventory:DropItem(item)
        --     end
        -- end)
    end,
    --260 vida cada
    --20 atk cada
}
