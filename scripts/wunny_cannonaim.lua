--[[
	Mira do Canhão de Coelhos, só na tela de quem está dentro: círculo do alcance e a marca de onde vai cair (verde: pode;
	vermelha: não). Mouse: clique dispara, botão direito sai. Controle: analógico mira, o botão de ação dispara, o de
	ação alternativa sai.
]]
local Rules = require("wunny_cannonrules")
local Text = require("widgets/text")

local current

local function Stop()
	if current ~= nil then
		current.task:Cancel()
		for _, handler in ipairs(current.handlers) do
			handler:Remove()
		end
		if current.marker:IsValid() then
			current.marker:Remove()
		end
		if current.ring:IsValid() then
			current.ring:Remove()
		end
		if current.text.inst:IsValid() then
			current.text:Kill()
		end
		current = nil
	end
end

local function MakeRing(range)
	local ring = CreateEntity()
	ring.entity:SetCanSleep(false)
	ring.persists = false
	ring.entity:AddTransform()
	ring.entity:AddAnimState()
	ring:AddTag("CLASSIFIED")
	ring:AddTag("NOCLICK")
	ring.AnimState:SetBank("firefighter_placement")
	ring.AnimState:SetBuild("firefighter_placement")
	ring.AnimState:PlayAnimation("idle")
	ring.AnimState:SetLightOverride(1)
	ring.AnimState:SetOrientation(ANIM_ORIENTATION.OnGround)
	ring.AnimState:SetLayer(LAYER_BACKGROUND)
	ring.AnimState:SetSortOrder(1)
	local scale = range * 1.55 / 15
	ring.Transform:SetScale(scale, scale, scale)
	return ring
end

local function MakeMarker()
	local marker = SpawnPrefab("reticuleaoe")
	marker.AnimState:SetScale(1.5 * Rules.HIT_RADIUS / 4, 1.5 * Rules.HIT_RADIUS / 4)
	return marker
end

local function GetStick(cannon, last)
	local x = TheInput:GetAnalogControlValue(CONTROL_MOVE_RIGHT) - TheInput:GetAnalogControlValue(CONTROL_MOVE_LEFT)
	local y = TheInput:GetAnalogControlValue(CONTROL_MOVE_UP) - TheInput:GetAnalogControlValue(CONTROL_MOVE_DOWN)
	local size = math.min(1, math.sqrt(x * x + y * y))
	if size < .25 then
		return last or cannon:GetPosition() + TheCamera:GetDownVec() * -Rules.RANGE * .6
	end
	local dir = (TheCamera:GetRightVec() * x - TheCamera:GetDownVec() * y):GetNormalized()
	return cannon:GetPosition() + dir * Lerp(Rules.MIN_RANGE, Rules.RANGE, (size - .25) / .75)
end

-- onfire(x, z), onleave()
local function Start(cannon, player, onfire, onleave)
	Stop()
	local aim = { handlers = {}, marker = MakeMarker(), ring = MakeRing(Rules.RANGE), cannon = cannon }
	aim.text = player.HUD:AddChild(Text(CHATFONT, 30, "Clique: disparar     Botão direito: sair"))
	aim.text:SetHAnchor(ANCHOR_MIDDLE)
	aim.text:SetVAnchor(ANCHOR_BOTTOM)
	aim.text:SetPosition(0, 190)
	if TheInput:ControllerAttached() then
		local id = TheInput:GetControllerID()
		aim.text:SetString(TheInput:GetLocalizedControl(id, CONTROL_CONTROLLER_ACTION) .. ": disparar     " .. TheInput:GetLocalizedControl(id, CONTROL_CONTROLLER_ALTACTION) .. ": sair")
	end

	local function Update()
		if not cannon:IsValid() or not player:IsValid() or player.HUD == nil then
			Stop()
			return
		end
		aim.ring.Transform:SetPosition(cannon.Transform:GetWorldPosition())
		local pt = TheInput:ControllerAttached() and GetStick(cannon, aim.pt) or TheInput:GetWorldPosition()
		if pt ~= nil then
			aim.pt = pt
			aim.ok = Rules.CanLand(cannon, player, pt.x, pt.z)
			aim.marker.Transform:SetPosition(pt.x, 0, pt.z)
			aim.marker.AnimState:SetMultColour(aim.ok and .3 or 1, aim.ok and 1 or .15, .2, 1)
		end
	end
	local function Shoot()
		Update()
		if current == aim and aim.ok then
			onfire(aim.pt.x, aim.pt.z)
		end
	end

	current = aim
	aim.task = player:DoPeriodicTask(0, Update)
	table.insert(aim.handlers, TheInput:AddMouseButtonHandler(function(button, down)
		if not down or TheInput:ControllerAttached() or TheInput:GetHUDEntityUnderMouse() ~= nil or IsPaused() then
			return
		elseif button == MOUSEBUTTON_LEFT then
			Shoot()
		elseif button == MOUSEBUTTON_RIGHT then
			onleave()
		end
	end))
	table.insert(aim.handlers, TheInput:AddGeneralControlHandler(function(control, down)
		if not down or not TheInput:ControllerAttached() or IsPaused() then
			return
		elseif control == CONTROL_CONTROLLER_ACTION then
			Shoot()
		elseif control == CONTROL_CONTROLLER_ALTACTION then
			onleave()
		end
	end))
	Update()
end

return { Start = Start, Stop = Stop, Get = function() return current end }
