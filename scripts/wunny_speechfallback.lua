--[[
	Falas que o jogo só escreveu para outro personagem (Woby, alga da Wurt, robô da Winona...)
	trazem o marcador "only_used_by_<dono>" nos demais. A Wunny usa itens e poderes de todos, então
	acabaria falando o marcador: aqui ela herda a fala do dono.
]]

local CHARACTERS = STRINGS.CHARACTERS
-- grafias do próprio jogo que não batem com o nome do personagem
local OWNERS = { WOLFANG = { "WOLFGANG" }, WAXWELL_AND_WICKER = { "WAXWELL", "WICKERBOTTOM" }, WX78 = { "WX78" } }

local function GetOwner(value)
	local text = type(value) == "table" and value[1] or value
	return type(text) == "string" and text:match("^only_used_by_([%w_]+)$") or nil
end

local function FindLine(owner, path)
	owner = owner:upper()
	for _, name in ipairs(OWNERS[owner] or { owner }) do
		local line = CHARACTERS[name]
		for _, key in ipairs(path) do
			line = type(line) == "table" and line[key] or nil
		end
		if line ~= nil and GetOwner(line) == nil then
			return line
		end
	end
end

-- Percorre as falas genéricas. Sem fala de dono, usa um "não dá" ou "o que é isso?" da própria Wunny.
local function Fill(own, generic, path, default)
	for key, value in pairs(generic) do
		local mine = own[key]
		path[#path + 1] = key
		local owner = GetOwner(mine) or (mine == nil and GetOwner(value)) or nil
		if owner ~= nil then
			own[key] = FindLine(owner, path) or (path[1] == "DESCRIBE" and default.DESCRIBE_GENERIC) or default.ACTIONFAIL_GENERIC
		elseif type(value) == "table" and (mine == nil or type(mine) == "table") then
			local sub = mine or {}
			Fill(sub, value, path, default)
			if next(sub) ~= nil then
				own[key] = sub
			end
		end
		path[#path] = nil
	end
end

return function(character)
	local own = CHARACTERS[character]
	Fill(own, CHARACTERS.GENERIC, {}, own)
end
