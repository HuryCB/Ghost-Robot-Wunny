--[[
	ÍCONE DOS ITENS DA WUNNY FORA DA PRÓPRIA RECEITA. Um item usado como ingrediente (a Axe Cane na
	Pick Axe Cane) é procurado pelo jogo como "<item>.tex" só nos atlas dele, e o quadro ficava vazio.
	Aqui toda receita que traz atlas próprio ensina ao jogo, e aos ingredientes, onde está a imagem.
	Vale sozinho para item novo. Chamado no fim do modmain, depois de todas as receitas.
]]

local ATLAS = GLOBAL.resolvefilepath("images/wunny_bunnykit.xml")
local AllRecipes = GLOBAL.AllRecipes

for _, recipe in pairs(AllRecipes) do
	if recipe.atlas == ATLAS then
		GLOBAL.RegisterInventoryItemAtlas(ATLAS, recipe.image)
	end
	for _, ingredient in ipairs(recipe.ingredients) do
		local source = AllRecipes[ingredient.type]
		if ingredient.atlas == nil and ingredient.image == nil and source ~= nil and source.atlas == ATLAS
			and source.product == ingredient.type then
			ingredient.atlas, ingredient.image = ATLAS, source.image
		end
	end
end
