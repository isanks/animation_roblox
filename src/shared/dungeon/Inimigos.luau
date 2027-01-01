--!strict
-- Os inimigos da dungeon: vida, passo e golpes. CerebroInimigos (servidor) decide e fere; Impactos anima; MasmorraVisual avisa no chao.
-- Golpe: acerto = segundos ate ferir; duracao = ate poder agir de novo; descanso = pausa depois; perto/longe = distancia em que o usa;
-- caixa = area a frente do corpo; circulo = { raio, studs a frente }; firme = apanhar nao interrompe; aviso = mostra a area no chao;
-- segue = golpe que vem emendado; especial = rotina propria em CerebroInimigos; sons = { segundo, nome }; golpe = estilo do acerto em Impactos.
-- Destino: ReplicatedStorage

local V = Vector3.new

local Inimigos: { [string]: any } = {}

Inimigos.Cavaleiro = {
	nome = "Cavaleiro Oco", vida = 130, velocidade = 13, escala = 1, parado = "Parado", andar = "Andar", distancia = 5.5,
	ataques = {
		CavaleiroGolpe1 = { golpe = 6, dano = 10, acerto = 0.55, duracao = 1.0, descanso = 0.9, perto = 0, longe = 6.5, peso = 3, caixa = V(7.5, 7, 7.5), passo = 24, segue = "CavaleiroGolpe2", sons = { { 0.46, "corte" } } },
		CavaleiroGolpe2 = { golpe = 6, dano = 10, acerto = 0.48, duracao = 1.0, descanso = 1.3, perto = 0, longe = 0, peso = 0, caixa = V(8, 7, 7.5), passo = 22, sons = { { 0.4, "corte" } } },
		CavaleiroGolpe3 = { golpe = 7, dano = 16, acerto = 0.56, duracao = 1.3, descanso = 1.5, perto = 5.5, longe = 12, peso = 2, caixa = V(4.5, 7, 11), passo = 60, forte = true, aviso = true, sons = { { 0, "aviso" }, { 0.5, "corteForte" } } },
	},
}

Inimigos.Besteiro = {
	nome = "Besteiro Oco", vida = 85, velocidade = 12, escala = 1, parado = "Parado", andar = "Andar", porte = "PorteBesta", distancia = 30, recua = 13,
	ataques = {
		BesteiroGolpe1 = { golpe = 6, dano = 12, acerto = 0.97, duracao = 1.6, descanso = 1.5, perto = 0, longe = 85, peso = 1, especial = "flecha", flecha = 95, sons = { { 0.2, "saca" }, { 0.95, "estocada" } } },
	},
}

Inimigos.Carrasco = {
	nome = "Carrasco Oco", vida = 280, velocidade = 10, escala = 1.28, parado = "Parado", andar = "Andar", porte = "PorteMachado", distancia = 7, peso = 0.45,
	ataques = {
		CarrascoGolpe1 = { golpe = 7, dano = 20, acerto = 0.72, duracao = 1.4, descanso = 1, perto = 0, longe = 9, peso = 3, caixa = V(11, 9, 10), passo = 24, firme = true, forte = true, sons = { { 0.6, "machado" } } },
		CarrascoGolpe2 = { golpe = 7, dano = 30, acerto = 0.92, duracao = 2.1, descanso = 1.6, perto = 0, longe = 11, peso = 2, circulo = { 11, 4 }, firme = true, forte = true, aviso = true, especial = "pancada", sons = { { 0, "aviso" }, { 0.8, "machado" }, { 0.92, "terremoto" } } },
	},
}

-- postura = dano seguido ate ele cair de joelhos, tonto; fases = fracao da vida em que muda e qual onda ele chama
Inimigos.ReiOco = {
	nome = "O Rei Oco", vida = 1500, velocidade = 14, escala = 1.75, parado = "Parado", andar = "Andar", dormindo = "ReiEspera", distancia = 10, peso = 0,
	chefe = true, postura = 260, tonto = 3.6, fases = { { 0.66, 2 }, { 0.33, 3 } }, quebra = "ReiGolpe8", morte = "ReiGolpe9",
	ataques = {
		ReiGolpe1 = { golpe = 7, dano = 17, acerto = 0.66, duracao = 1.1, descanso = 0.35, perto = 0, longe = 14, peso = 4, caixa = V(17, 12, 14), passo = 40, segue = "ReiGolpe2", sons = { { 0.52, "corteForte" } } },
		ReiGolpe2 = { golpe = 7, dano = 17, acerto = 0.55, duracao = 1.2, descanso = 1, perto = 0, longe = 0, peso = 0, caixa = V(17, 12, 14), passo = 40, sons = { { 0.43, "corteForte" } } },
		ReiGolpe3 = { golpe = 7, dano = 32, acerto = 1.05, duracao = 1.9, descanso = 1.1, perto = 0, longe = 18, peso = 2.5, circulo = { 11, 9 }, forte = true, aviso = true, especial = "anel", sons = { { 0, "aviso" }, { 0.95, "corteForte" }, { 1.05, "terremoto" } } },
		ReiGolpe4 = { golpe = 7, dano = 26, acerto = 0.76, duracao = 1.9, descanso = 1, perto = 13, longe = 46, peso = 3, caixa = V(9, 12, 12), faixa = { 9, 36 }, forte = true, aviso = true, especial = "investida", sons = { { 0, "aviso" }, { 0.72, "lanca" } } },
		ReiGolpe5 = { golpe = 7, dano = 34, acerto = 1.3, duracao = 2.2, descanso = 1.1, perto = 20, longe = 80, peso = 3, circulo = { 13, 0 }, forte = true, especial = "salto", sons = { { 0.45, "falcao" }, { 1.3, "erupcao" } } },
		ReiGolpe6 = { golpe = 7, dano = 0, acerto = 0.75, duracao = 2.3, descanso = 0.5, perto = 0, longe = 0, peso = 0, especial = "rugido", sons = { { 0.6, "rugido" } } },
		ReiGolpe7 = { golpe = 7, dano = 24, acerto = 0.7, duracao = 2.6, descanso = 0.9, perto = 0, longe = 80, peso = 2.5, fase = 2, especial = "chuva", sons = { { 0.68, "terremoto" }, { 0.8, "carga" } } },
		ReiGolpe8 = { golpe = 7, dano = 0, acerto = 0, duracao = 3.6, descanso = 0.3, perto = 0, longe = 0, peso = 0, sons = { { 0, "ruina" }, { 0.5, "queda" } } },
		ReiGolpe9 = { golpe = 7, dano = 0, acerto = 0, duracao = 4, descanso = 0, perto = 0, longe = 0, peso = 0, sons = { { 0, "ruina" }, { 0.6, "queda" }, { 2.6, "batida" } } },
	},
}

return Inimigos
