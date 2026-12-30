-- Números da Toca-Depósito, iguais no servidor e na janela. Send é preenchido em wunny_depot.lua, na raiz.
return {
	RANGE = 20, -- até onde a toca alcança um baú (5 pisos)
	LINK = { { "rope", 1 }, { "goldnugget", 2 } }, -- uma vez só por baú
	LEVELS = {
		{ limit = 6 },
		{ limit = 12, price = { { "goldnugget", 10 }, { "gears", 2 } } },
		{ limit = 20, price = { { "purplegem", 2 }, { "thulecite", 6 } } },
	},
	Send = function() end,
}
