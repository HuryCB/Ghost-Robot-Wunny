--[[
	Posicionamento do jogo (desenho da construção no mouse) para o que não é "fabricar": planos em azul e o
	Saco de Mudança. O controle do jogador acredita que a construção está pronta para colocar, só enquanto ela
	está na mão, e o clique chama `onplace` no lugar de fabricar. Vale também para mods como o Geometric Placement.
	Só no cliente.
]]
local current -- { recipe, placer, onplace }
local in_update = false

local function IsPlacing(player, recipename)
	local controller = player.components.playercontroller
	return current ~= nil and controller ~= nil and current.placer ~= nil
		and controller.placer == current.placer and current.recipe.name == recipename
end

local function Hook(player)
	local controller, builder = player.components.playercontroller, player.replica.builder
	if controller == nil or builder == nil then
		return false
	elseif controller._wunny_placement then
		return true
	end
	controller._wunny_placement = true

	-- O controle larga o que não está pago; só para ele, e só para o que está na mão, está pago.
	local _OnUpdate = controller.OnUpdate
	controller.OnUpdate = function(self, ...)
		in_update = true
		_OnUpdate(self, ...)
		in_update = false
	end
	local _IsBuildBuffered = builder.IsBuildBuffered
	builder.IsBuildBuffered = function(self, name, ...)
		return in_update and IsPlacing(player, name) or _IsBuildBuffered(self, name, ...)
	end
	local _MakeRecipeAtPoint = builder.MakeRecipeAtPoint
	builder.MakeRecipeAtPoint = function(self, recipe, pt, rot, ...)
		if recipe == nil or not IsPlacing(player, recipe.name) then
			return _MakeRecipeAtPoint(self, recipe, pt, rot, ...)
		end
		local onplace = current.onplace
		current = nil
		onplace(pt, rot or 0)
	end
	return true
end

-- testfn(pt, rot): pode aqui? onplace(pt, rot): clicou num lugar que pode.
local function Start(player, recipe, skin, testfn, onplace)
	if not Hook(player) then
		return
	end
	local controller = player.components.playercontroller
	controller:StartBuildPlacementMode(recipe, skin)
	if controller.placer ~= nil then
		current = { recipe = recipe, placer = controller.placer, onplace = onplace }
		controller.placer.components.placer.testfn = testfn
	end
end

return { Start = Start, IsPlacing = IsPlacing }
