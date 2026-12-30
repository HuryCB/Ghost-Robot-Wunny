-- Saco de Mudança (só no servidor). Vazio: embala. Cheio: guarda o registro da construção e quantas mudanças sobram.
local Rules = require("wunny_moverules")

local Comp = Class(function(self, inst)
	self.inst = inst
	self.record, self.uses = nil, 0
	self.release = nil -- o morador estava na rua: sai de novo ao montar
end)

local function Say(player, text)
	if player.components.talker ~= nil then
		player.components.talker:Say(text)
	end
end

function Comp:Fill(record, uses, release)
	self.record, self.uses, self.release = record, uses, release or nil
	self.inst.movesack_what:set(record.prefab)
	self.inst.movesack_skin:set(record.skinname or "")
end

function Comp:Pack(player, target)
	if self.record ~= nil then
		return false
	end
	local record, extra = Rules.GetRecord(target)
	if record == nil then
		Say(player, extra)
		return false
	end
	if target.components.container ~= nil then
		target.components.container:Close()
	end
	local full = SpawnPrefab("wunny_movesack_full")
	full.Transform:SetPosition(target.Transform:GetWorldPosition())
	full.components.wunny_movesack:Fill(record, self.inst.components.finiteuses:GetUses() - 1, extra)
	SpawnPrefab("sand_puff").Transform:SetPosition(target.Transform:GetWorldPosition())
	target:Remove()
	self.inst:Remove()
	player.components.inventory:Equip(full)
	player.SoundEmitter:PlaySound("dontstarve/common/together/packaged")
	return true
end

function Comp:Place(player, pt, rot)
	if self.record == nil then
		return false
	end
	if not Rules.CanPlaceAt(Rules.GetRecipe(self.record.prefab), pt, rot, player) then
		Say(player, "Aqui não cabe.")
		return false
	end
	local record = shallowcopy(self.record)
	record.x, record.y, record.z = pt.x, nil, pt.z
	record.puid, record.rx, record.ry, record.rz = nil, nil, nil, nil
	local newents = {}
	local structure = SpawnSaveRecord(record, newents)
	if structure == nil then
		Say(player, "Algo deu errado. Continua no saco.") -- o mod que fazia a construção saiu
		return false
	end
	structure:LoadPostPass(newents, record.data)
	if rot ~= nil then
		structure.Transform:SetRotation(rot)
	end
	self.record = nil
	if self.release and structure.components.spawner ~= nil then
		structure.components.spawner:ReleaseChild()
	end
	SpawnPrefab("sand_puff").Transform:SetPosition(pt.x, 0, pt.z)

	local inventory = player.components.inventory
	if self.inst.components.equippable:IsEquipped() then
		inventory:Unequip(EQUIPSLOTS.BODY)
	end
	if self.uses > 0 then
		local empty = SpawnPrefab("wunny_movesack")
		empty.components.finiteuses:SetUses(self.uses)
		inventory:GiveItem(empty, nil, player:GetPosition())
	else
		Say(player, "O saco rasgou. Serviu bem!")
	end
	self.inst:Remove()
	return true, structure
end

function Comp:OnSave()
	return self.record ~= nil and { record = self.record, uses = self.uses, release = self.release } or nil
end

function Comp:OnLoad(data)
	if data ~= nil and data.record ~= nil then
		self:Fill(data.record, data.uses or 0, data.release)
	end
end

return Comp
