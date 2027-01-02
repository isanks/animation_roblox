--!strict
-- O que se ouve em cada lugar: musica, fundo, sons soltos ao longe e eco. Quem toca e o script Musica.
-- Destino: ReplicatedStorage. Tudo gratuito da Creator Store (APM Music e Pro Sound Effects); fontes em docs/referencias.md.
-- Os volumes saem das medidas de cada arquivo: explorando a musica fica perto de 0.045 de media e, no chefe, de 0.1, para nao sumir debaixo dos golpes.

local Trilhas = {}

Trilhas.VOLUME = 1 -- a musica toda de uma vez: 0 cala, 1 normal

-- musica = lista que vai se revezando, com uma pausa no meio (inicio = pula o comeco mudo); fundo = som continuo; soltos = nomes em Sons, sorteados a cada espera;
-- eco = { volume do eco em dB, segundos ate sumir, quanto do agudo sobra, corte do agudo em Hz } ou nil ao ar livre
Trilhas.LUGARES = {
	superficie = {
		musica = {
			{ id = "rbxassetid://1842316119", volume = 0.75 }, -- On the Wing: harpa e flauta
			{ id = "rbxassetid://1837133051", volume = 1 }, -- The Mystic Oracle
		},
		pausa = { 8, 16 },
		fundo = { id = "rbxassetid://9112749254", volume = 2.4 }, -- passaros de manha
	},
	castelo = {
		musica = {
			{ id = "rbxassetid://9038326521", volume = 0.34, inicio = 9 }, -- Monuments From Another Time: coro sobre notas graves
			{ id = "rbxassetid://9038328601", volume = 0.3 }, -- She Was a Great Leader: coro pensativo e pancadas surdas
		},
		pausa = { 10, 20 },
		fundo = { id = "rbxassetid://9112775414", volume = 0.5 }, -- ronco lento de corredor
		soltos = { "ambGota", "ambGota", "ambGota", "ambCorrente", "ambPorta", "ambMetal" },
		espera = { 5, 13 },
		eco = { -11, 2.6, 0.55, 5200 },
	},
	nevasca = {
		musica = {
			{ id = "rbxassetid://9039650215", volume = 0.65 }, -- Mercury Lake 1: sinos que ecoam uns nos outros
			{ id = "rbxassetid://9039650243", volume = 0.6 }, -- Mercury Lake 2: metal batido em camadas
		},
		pausa = { 8, 16 },
		soltos = { "ambLobo", "ambGelo", "ambGelo" }, -- o vento e do Clima
		espera = { 12, 26 },
		eco = { -24, 1.3, 0.3, 2400 }, -- a neve engole o som
	},
}

-- A musica de cada chefe cresce com a luta. camadas = gravacoes da mesma musica que tocam juntas (atraso = diferenca entre os arquivos);
-- fases = para cada fase dele: de = onde entra, laco = trecho que se repete, ganho = volume de cada camada.
-- Os lacos emendam onde o ritmo dos dois lados e o mesmo (achado comparando os ataques das notas).
Trilhas.CHEFES = {
	ReiOco = { -- Midnight Escape: marcha sombria; metais e tambores embaixo, o coro entra por cima
		camadas = { { id = "rbxassetid://1841591320", atraso = 0 }, { id = "rbxassetid://1841594630", atraso = 0.02 } },
		fases = {
			{ de = 2, laco = { 27.6, 58.16 }, ganho = { 2.3, 0 } },
			{ de = 66, laco = { 73.92, 96.08 }, ganho = { 0.8, 0.15 } },
			{ laco = { 73.92, 96.08 }, ganho = { 0.7, 1 } }, -- segue de onde estava, agora com o coro inteiro
		},
	},
	Uivo = { -- Hell's Canyon: primeiro so os tambores, depois a musica toda
		camadas = { { id = "rbxassetid://1837850904", atraso = 0 }, { id = "rbxassetid://1837842549", atraso = 0 } },
		fases = {
			{ de = 0, laco = { 17.2, 73.16 }, ganho = { 0.75, 0 } },
			{ laco = { 17.2, 73.16 }, ganho = { 0.35, 0.42 } },
			{ laco = { 17.2, 73.16 }, ganho = { 0.4, 0.58 } },
		},
	},
}

Trilhas.PERTO = 130 -- a que distancia a musica do chefe toca

return Trilhas
