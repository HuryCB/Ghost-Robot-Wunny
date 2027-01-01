-- This information tells other players more about the mod
version = "1.9.7"
-- A versão mais antiga com que esta joga junto: quem atualizou antes ainda entra no servidor dos outros.
-- Subir para a versão nova sempre que mudar algo que servidor e jogador precisam ter igual (prefabs,
-- net_vars, RPCs, componentes, receitas, opções). O jogo compara como texto: "1.3.10" vem ANTES de "1.3.9".
version_compatible = "1.9.7"
-- A versão vai no nome e na descrição, para dar para conferir na lista de mods do jogo.
name = "Wunny " .. version .. ", 2026 version - Grande aumento de habilitades únicas"
description = "Versão " .. version .. "\n\nWunny, 2026 version - Grande aumento de habilitades únicas"
author = "Hury"

-- This is the URL name of the mod's thread on the forum; the part after the ? and before the first & in the url
forumthread = "https://steamcommunity.com/sharedfiles/filedetails/?id=2937888827"

-- This lets other players know if your mod is out of date, update it to match the current version in the game
api_version = 10

-- Compatible with Don't Starve Together
dst_compatible = true

-- Not compatible with Don't Starve
dont_starve_compatible = false
reign_of_giants_compatible = false
shipwrecked_compatible = false

-- Character mods are required by all clients
all_clients_require_mod = true 

icon_atlas = "modicon.xml"
icon = "modicon.tex"

-- The mod's tags displayed on the server list
server_filter_tags = {
"character",
}

configuration_options = {
	{
		name = "hotkey_bar",
		client = true, -- preferência de cada jogador
		label = "Barra de atalhos",
		hover = "Onde mostrar as teclas da Wunny (V, R, B, G, H) durante o jogo.",
		options = {
			{ description = "Topo, centro", data = "center" },
			{ description = "Topo, esquerda", data = "left" },
			{ description = "Desligada", data = "off", hover = "O painel completo continua abrindo com o H." },
		},
		default = "center",
	},
	{
		name = "hotkey_bar_style",
		client = true,
		label = "Estilo da barra de atalhos",
		hover = "Enxuta: só a tecla e a figura. Os nomes estão no painel do H.",
		options = {
			{ description = "Enxuta", data = "compact" },
			{ description = "Com nomes", data = "full" },
		},
		default = "compact",
	},
	{
		name = "team_status",
		client = true,
		label = "Status dos jogadores",
		hover = "Vida, fome e sanidade dos outros, no alto da tela. Dá para arrastar. Não vale em PvP.",
		options = {
			{ description = "Sempre", data = "always" },
			{ description = "Só quem está mal", data = "low", hover = "Aparece quando algo cai abaixo de 25%." },
			{ description = "Desligado", data = "off" },
		},
		default = "always",
	},
	{
		name = "orders_key",
		client = true,
		label = "Tecla das ordens",
		hover = "Abre as ordens para os coelhos. Com Shift, eles param tudo e voltam para você.",
		options = {
			{ description = "G", data = "G" },
			{ description = "J", data = "J" },
			{ description = "K", data = "K" },
			{ description = "N", data = "N" },
			{ description = "Z", data = "Z" },
		},
		default = "G",
	},
	{
		name = "refuse_key",
		client = true,
		label = "Tecla de recusar itens",
		hover = "Num item: ele não entra mais sozinho no inventário. Fora de item: abre a lista.",
		options = {
			{ description = "N", data = "N" },
			{ description = "Z", data = "Z" },
			{ description = "J", data = "J" },
			{ description = "K", data = "K" },
			{ description = "G", data = "G" },
		},
		default = "N",
	},
	{
		name = "hug_key",
		client = true,
		label = "Tecla do abraço",
		hover = "Abraça um coelho que segue você e recupera um pouco de sanidade.",
		options = {
			{ description = "N", data = "N" },
			{ description = "Z", data = "Z" },
			{ description = "J", data = "J" },
			{ description = "K", data = "K" },
			{ description = "G", data = "G" },
		},
		default = "Z",
	},
	{
		name = "bunnies_spare_players", -- vale para o mundo todo
		label = "Coelhos poupam jogadores",
		hover = "Em mundo sem PvP, os coelhos da Wunny não atacam jogadores, e só a Wunny pode mirar neles.",
		options = {
			{ description = "Sempre", data = true, hover = "Nem se um jogador bater neles." },
			{ description = "Até apanhar", data = false, hover = "Todos podem mirar neles, e eles revidam." },
		},
		default = true,
	},
	{
		name = "carry_bunnies", -- vale para o mundo todo
		label = "Pegar coelhos no colo",
		hover = "Como a Wunny põe um bunnyman no inventário.",
		options = {
			{ description = "Botão no painel", data = "panel", hover = "Botão direito no coelho, depois Pegar no colo. A barra de espaço nunca pega." },
			{ description = "Chapéu de palha", data = "hat", hover = "O botão continua, e com o chapéu a barra de espaço e o clique também pegam." },
		},
		default = "panel",
	},
	{
		name = "plans", -- vale para todos os jogadores
		label = "Planos de construção",
		hover = "Botão da planta no menu: marca a construção em azul e todos entregam os materiais aos poucos.",
		options = {
			{ description = "Ligados", data = true },
			{ description = "Desligados", data = false, hover = "Os que já existem continuam guardados." },
		},
		default = true,
	},
	{
		name = "bunnies_return", -- vale para o mundo todo
		label = "Coelhos voltam para casa",
		hover = "Coelho perdido longe de casa e de todos reaparece ao lado dela, com a armadura e o que carrega.",
		options = {
			{ description = "Sim", data = true, hover = "Também voltam da caverna." },
			{ description = "Não", data = false, hover = "Ficam onde pararam, como no jogo original." },
		},
		default = true,
	},
	{
		name = "keep_friends", -- vale para o mundo todo
		label = "Amizade entre sessões",
		hover = "Quem seguia a Wunny quando ela saiu volta a segui-la quando ela entrar.",
		options = {
			{ description = "Sim", data = true, hover = "O tempo de lealdade para enquanto ela está fora." },
			{ description = "Não", data = false, hover = "Só quem estiver bem perto, como no jogo original." },
		},
		default = true,
	},
	{
		name = "loyal_bunnies", -- vale para o mundo todo
		label = "Coelhos leais",
		hover = "Quem segue a Wunny não vai embora com o tempo, volta quando ela revive e vem quando ela chama (Parar e seguir).",
		options = {
			{ description = "Sim", data = true, hover = "Os perdidos reaparecem perto dela." },
			{ description = "Não", data = false, hover = "Lealdade com tempo e soltos na morte, como no jogo original." },
		},
		default = true,
	},
	{
		name = "troop_travel", -- vale para o mundo todo
		label = "Coelhos vão à caverna",
		hover = "Os coelhos que seguem a Wunny descem e sobem a escada da caverna com ela.",
		options = {
			{ description = "Sim", data = true, hover = "Quem recebeu \"Esperem aqui\" fica." },
			{ description = "Não", data = false, hover = "Ficam na escada, como no jogo original." },
		},
		default = true,
	},
	{
		name = "near_craft", -- vale para todos os jogadores
		label = "Fabricar com baús próximos",
		hover = "O menu de fabricação usa também o que está nos baús fechados por perto, sem precisar abrir.",
		options = {
			{ description = "Desligado", data = 0, hover = "Como no jogo original." },
			{ description = "Bem perto", data = 8, hover = "2 pisos." },
			{ description = "Perto", data = 16, hover = "4 pisos." },
			{ description = "Longe", data = 28, hover = "7 pisos." },
		},
		default = 16,
	},
	{
		name = "near_kinds", -- vale para todos os jogadores
		label = "Fabricar: de onde pegar",
		hover = "O que está em uso (panela, varal, lampião) nunca entra.",
		options = {
			{ description = "Tudo que guarda", data = "all", hover = "Baús, geladeira, Chester, Woby, coelho carregador, mochila no chão e bolsas." },
			{ description = "Só construções", data = "structures", hover = "Baús e geladeiras." },
		},
		default = "all",
	},
	{
		name = "near_glow", -- vale para todos os jogadores
		label = "Fabricar: mostrar o alcance",
		hover = "Com o menu de fabricar aberto: azul está no alcance, verde tem material da receita.",
		options = {
			{ description = "Ligado", data = true },
			{ description = "Desligado", data = false },
		},
		default = true,
	},
	{
		name = "craft_faces",
		label = "Rostos no menu de fabricar",
		hover = "Na categoria do personagem, uma fileira de rostos para ver só os itens de um personagem.",
		options = { { description = "Ligado", data = true }, { description = "Desligado", data = false } },
		default = true,
		client = true,
	},
	{
		name = "fair_loot", -- vale para todos os jogadores
		label = "Devolução ao destruir",
		hover = "O que a Wunny constrói com desconto devolve metade do que ela pagou. O que outros constroem não muda.",
		options = {
			{ description = "Pelo que custou", data = true },
			{ description = "Como no jogo", data = false, hover = "Metade da receita cheia: construir e destruir dá lucro à Wunny." },
		},
		default = true,
	},
	{
		name = "depot", -- vale para todos os jogadores
		label = "Toca-Depósito",
		hover = "Construção que liga os baús por perto e mostra tudo numa janela só. Os itens continuam nos baús.",
		options = {
			{ description = "Ligada", data = "on", hover = "Cada baú ligado custa 1 corda e 2 ouros, uma vez só." },
			{ description = "Ligar de graça", data = "cheap", hover = "Só a construção e as melhorias custam." },
			{ description = "Desligada", data = "off", hover = "Não dá para construir. A que já existe continua funcionando." },
		},
		default = "on",
	},
	{
		name = "move_sack", -- vale para todos os jogadores
		label = "Saco de Mudança",
		hover = "Item da Wunny para levar construções nas costas, com tudo o que há dentro. O custo é o saco.",
		options = {
			{ description = "5 mudanças", data = "on", hover = "Cada saco aguenta 5 mudanças e rasga." },
			{ description = "10 mudanças", data = "strong", hover = "Cada saco aguenta 10 mudanças e rasga." },
			{ description = "Desligado", data = "off", hover = "Não dá para fabricar. Os que já existem continuam funcionando." },
		},
		default = "on",
	},
	{
		name = "drones", -- vale para todos os jogadores
		label = "Estação de robôs",
		hover = "Robozinhos que guardam nos baús por perto o que está no chão. Não gastam nada.",
		options = {
			{ description = "Ligada", data = "on", hover = "Não pegam armas, armaduras, chapéus nem mochilas." },
			{ description = "Pega tudo", data = "gear", hover = "Pegam também o que se equipa." },
			{ description = "Desligada", data = "off", hover = "Não dá para construir. A que já existe continua funcionando." },
		},
		default = "on",
	},
	{
		name = "wheel", -- vale para todos os jogadores
		label = "Roda de Coelho",
		hover = "Um coelho corre e dá energia às máquinas da Wunny e da Winona. Come cenoura; sem cenoura, só dorme.",
		options = {
			{ description = "Ligada", data = true },
			{ description = "Desligada", data = false, hover = "Não dá para construir. A que já existe continua funcionando." },
		},
		default = true,
	},
	{
		name = "cannon", -- vale para todos os jogadores
		label = "Canhão de Coelhos",
		hover = "Qualquer jogador entra e é disparado até o alcance da máquina de neve, com os coelhos que o seguem.",
		options = {
			{ description = "Ligado", data = true },
			{ description = "Desligado", data = false, hover = "Não dá para construir. O que já existe continua funcionando." },
		},
		default = true,
	},
	{
		name = "belt", -- vale para todos os jogadores
		label = "Esteira",
		hover = "Leva pelo chão o que estiver em cima e entrega no baú da ponta. Não gasta energia.",
		options = {
			{ description = "Ligada", data = true, hover = "Quem anda a favor vai um pouco mais rápido; contra, mais devagar." },
			{ description = "Só itens", data = "items", hover = "Não muda a velocidade de quem anda em cima." },
			{ description = "Desligada", data = false, hover = "Não dá para fabricar. A que já existe continua funcionando." },
		},
		default = true,
	},
	{
		name = "arm", -- vale para todos os jogadores
		label = "Braço Coelho",
		hover = "Pega atrás e põe na frente: baú, esteira, fogueira e gerador. Não gasta energia.",
		options = {
			{ description = "Ligado", data = true },
			{ description = "Desligado", data = false, hover = "Não dá para fabricar. O que já existe continua funcionando." },
		},
		default = true,
	},
	{
		name = "automation_look", -- vale para todos os jogadores
		label = "Automação: aparência",
		hover = "Esteira, braço, estação de robôs, roda e canhão existem em versão coelho e em versão robótica.",
		options = {
			{ description = "As duas", data = "both", hover = "Você escolhe na hora de fabricar. Funcionam juntas." },
			{ description = "Só coelho", data = "bunny" },
			{ description = "Só robótica", data = "robot" },
		},
		default = "both",
	},
	{
		name = "dupe_cost", -- vale para todos os jogadores
		label = "Duplicar itens: custo",
		hover = "Santuário dos Gêmeos: copia um item em troca de sanidade, vida e um pouco de ouro, pagos em grupo.",
		options = {
			{ description = "Desligado", data = 0, hover = "Não dá para construir. O que já existe continua funcionando." },
			{ description = "Barato", data = .5, hover = "Metade do preço." },
			{ description = "Normal", data = 1, hover = "Olho do Deerclops: 54 de sanidade, 36 de vida e 9 de ouro." },
			{ description = "Caro", data = 2, hover = "O dobro do preço." },
		},
		default = 1,
	},
	{
		name = "dupe_rest", -- vale para todos os jogadores
		label = "Duplicar itens: descanso",
		hover = "Quanto tempo o santuário descansa depois de cada cópia.",
		options = {
			{ description = "Nenhum", data = 0 },
			{ description = "Meio dia", data = .5 },
			{ description = "1 dia", data = 1 },
			{ description = "3 dias", data = 3 },
		},
		default = 1,
	},
	{
		name = "wunny_hunger", -- vale para todos os jogadores
		label = "Fome máxima da Wunny",
		hover = "Quanto cabe na barriga dela. O rei coelho soma mais 50. Vale também para mundos já começados.",
		options = {
			{ description = "140", data = 140, hover = "Como era antes." },
			{ description = "170", data = 170 },
			{ description = "200", data = 200, hover = "Igual ao Wolfgang." },
			{ description = "250", data = 250 },
			{ description = "300", data = 300 },
		},
		default = 200,
	},
	{
		name = "hunger_costs", -- vale para todos os jogadores
		label = "Gastos de fome da Wunny",
		hover = "O que ela gasta além da fome do dia a dia: ações rápidas, abates e coelhos recrutados.",
		options = {
			{ description = "Leves", data = "light", hover = "Ação rápida 0,25; construir 0,5; matar 1; recrutar 5." },
			{ description = "Antigos", data = "old", hover = "Ação rápida 0,5; construir 1; matar 5; recrutar 12,5." },
		},
		default = "light",
	},
	{
		name = "wunny_damage", -- vale para todos os jogadores
		label = "Dano da Wunny",
		hover = "O quanto ela mesma bate. Não muda as formas de coelho nem a tropa.",
		options = {
			{ description = "10%", data = .1, hover = "Quase só a tropa luta. Barbuda: 100%." },
			{ description = "25%", data = .25, hover = "Barbuda: 100%." },
			{ description = "50%", data = .5, hover = "Barbuda: 100%." },
			{ description = "75%", data = .75, hover = "Como Wendy e Wes. Barbuda: 100%." },
			{ description = "100%", data = 1, hover = "Como era antes. Barbuda: 120%." },
		},
		default = .5,
	},
	{
		name = "sacrifice", -- vale para todos os jogadores
		label = "Altar de Sacrifício",
		hover = "Um altar em que a Wunny troca itens bons por atributos permanentes, sem limite de nível.",
		options = {
			{ description = "Ligado", data = true },
			{ description = "Desligado", data = false, hover = "Os níveis já ganhos ficam guardados, sem efeito." },
		},
		default = true,
	},
	{
		name = "sacrifice_growth", -- vale para todos os jogadores
		label = "Preço dos sacrifícios",
		hover = "De quantos em quantos níveis o próximo passa a pedir mais um item.",
		options = {
			{ description = "A cada 5", data = 5, hover = "Encarece rápido." },
			{ description = "A cada 10", data = 10, hover = "Nível 10: 10 itens no total. 20: 30 itens. 30: 60 itens." },
			{ description = "A cada 20", data = 20 },
			{ description = "Fixo", data = 0, hover = "Sempre 1 item por nível." },
		},
		default = 10,
	},
	{
		name = "sacrifice_gain", -- vale para todos os jogadores
		label = "Ganho dos sacrifícios",
		hover = "Quanto cada nível melhora. Vale também para os níveis que ela já tem.",
		options = {
			{ description = "Metade", data = .5, hover = "0,5% ou meio ponto." },
			{ description = "Normal", data = 1, hover = "1% ou 1 ponto; por dia, 1 de sanidade e 0,5 de vida." },
			{ description = "Dobro", data = 2, hover = "2% ou 2 pontos." },
			{ description = "Triplo", data = 3, hover = "3% ou 3 pontos." },
		},
		default = 1,
	},
	{
		name = "bunny_weapon", -- vale para o mundo todo
		label = "Arma na mão dos coelhos",
		hover = "Como a arma conta no dano do coelho que a segura.",
		options = {
			{ description = "Soma metade", data = true, hover = "O golpe dele mais metade do dano da arma, e nunca menos que a arma sozinha." },
			{ description = "Só a arma", data = false, hover = "Como no jogo original: arma fraca deixa o coelho mais fraco." },
		},
		default = true,
	},
	{
		name = "outfit_click",
		client = true,
		label = "Shift + clique veste o coelho",
		hover = "Com o painel de equipar um coelho aberto, o shift + clique manda para ele chapéus, armaduras e armas.",
		options = {
			{ description = "Ligado", data = true, hover = "O que ele usava volta para você." },
			{ description = "Desligado", data = false, hover = "O shift + clique age como sempre." },
		},
		default = true,
	},
	{
		name = "beard_bag",
		client = true,
		label = "Shift + clique e a barba",
		hover = "Com barba, a Wunny tem uma bolsa de comida na borda direita da tela. Aqui se escolhe se o shift + clique usa ela.",
		options = {
			{ description = "Não usa", data = false, hover = "Só vai comida para lá se você arrastar." },
			{ description = "Usa", data = true, hover = "Como no jogo: sem outro baú aberto, a comida vai para a barba." },
		},
		default = false,
	},
	{
		name = "woby_fetch", -- vale para o mundo todo
		label = "Woby e o que a Wunny larga",
		hover = "O Woby busca itens do chão sozinho (habilidade do Walter). Aqui se escolhe se ele pega o que ela largou de propósito.",
		options = {
			{ description = "Deixa no chão", data = false, hover = "Continua buscando o resto." },
			{ description = "Pega também", data = true, hover = "Como no jogo original." },
		},
		default = false,
	},
	{
		name = "woby_forms", -- vale para o mundo todo
		label = "Formas do Woby da Wunny",
		hover = "Bolsa cheia de gemas azuis: Woby gelado. Cheia de combustível de pesadelo: 12 espaços. As duas se somam.",
		options = {
			{ description = "Na lua cheia", data = "fullmoon", hover = "Como o Chester." },
			{ description = "A qualquer hora", data = "anytime" },
			{ description = "Desligadas", data = "off", hover = "Quem já mudou continua como está." },
		},
		default = "fullmoon",
	},
	{
		name = "calm_bunnies", -- vale para o mundo todo
		label = "Movimento dos coelhos",
		hover = "Quanto os coelhos passeiam quando não têm nada para fazer.",
		options = {
			{ description = "Calmos", data = true, hover = "Ficam quase sempre parados." },
			{ description = "Agitados", data = false, hover = "Como no jogo original." },
		},
		default = true,
	},
	{
		name = "ground_food", -- vale para o mundo todo
		label = "Comida no chão",
		hover = "Se os coelhos da Wunny comem o que acham no chão.",
		options = {
			{ description = "Não tocam", data = false, hover = "Só comem o que ganham." },
			{ description = "Comem", data = true, hover = "Como no jogo original." },
		},
		default = false,
	},
}
