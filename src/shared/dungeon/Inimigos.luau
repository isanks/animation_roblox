--!strict
-- Os inimigos da dungeon: vida, passo e golpes. CerebroInimigos (servidor) decide e fere; Impactos anima; MasmorraVisual avisa no chao.
-- Golpe: acerto = segundos ate ferir; duracao = ate poder agir de novo; descanso = pausa depois; perto/longe = distancia em que o usa;
-- caixa = area a frente do corpo; circulo = { raio, studs a frente }; firme = apanhar nao interrompe; aviso = mostra a area no chao;
-- segue = golpe que vem emendado; especial = rotina propria em CerebroInimigos; sons = { segundo, nome }; golpe = estilo do acerto em Impactos.
-- tiro = { quantos, graus entre eles, segundos entre eles, forma }; sobe = segundo em que o salto deixa o chao.
-- segueFase = so emenda dessa fase em diante; leque = { filas, graus entre elas } dos espinhos, da fase 2 em diante;
-- corre = { velocidade, segundo em que para } da investida; bate = postura que ele perde se ela acaba numa parede.
-- No inimigo: gelo = surge e se desfaz em gelo; voa = pula de qualquer altura; recua = atira e se afasta; estatua = espera a onda de pedra.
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

-- Flutua, atira tres brasas e chama pilares de fogo debaixo de quem fica parado
Inimigos.Feiticeiro = {
	nome = "Feiticeiro Oco", vida = 95, velocidade = 8.5, escala = 1.1, parado = "FeiticeiroParado", andar = "FeiticeiroAndar", porte = "PorteCajado", distancia = 34, recua = 9,
	ataques = {
		FeiticeiroGolpe1 = { golpe = 6, dano = 9, acerto = 0.7, duracao = 1.7, descanso = 1.3, perto = 0, longe = 80, peso = 3, especial = "tiros", flecha = 58, tiro = { 3, 0, 0.18, "brasa" }, sons = { { 0.1, "cargaMagia" }, { 0.7, "magiaLeve" }, { 0.88, "magiaLeve" }, { 1.06, "magiaLeve" } } },
		FeiticeiroGolpe2 = { golpe = 7, dano = 20, acerto = 0.75, duracao = 2, descanso = 1.8, perto = 0, longe = 60, peso = 2, especial = "chuva", levas = 1, soltos = 2, sons = { { 0.1, "cargaMagia" }, { 0.75, "batida" } } },
	},
}

-- Dorme de estatua no pedestal; quando a onda chega, racha a pedra e mergulha
Inimigos.Gargula = {
	nome = "G\u{E1}rgula", vida = 160, velocidade = 15, escala = 1.3, parado = "GargulaParado", andar = "GargulaAndar", dormindo = "GargulaEspera", distancia = 6, peso = 0.7, estatua = true, voa = true,
	ataques = {
		GargulaGolpe1 = { golpe = 6, dano = 12, acerto = 0.58, duracao = 1.1, descanso = 0.8, perto = 0, longe = 8, peso = 3, caixa = V(9, 8, 8), passo = 30, segue = "GargulaGolpe2", sons = { { 0.46, "corteForte" } } },
		GargulaGolpe2 = { golpe = 6, dano = 12, acerto = 0.5, duracao = 1.1, descanso = 1.2, perto = 0, longe = 0, peso = 0, caixa = V(9, 8, 8), passo = 30, sons = { { 0.4, "corteForte" } } },
		GargulaGolpe3 = { golpe = 7, dano = 24, acerto = 1.1, duracao = 2, descanso = 1.3, perto = 11, longe = 70, peso = 2.5, circulo = { 8, 0 }, forte = true, especial = "salto", sobe = 0.5, sons = { { 0.15, "rugido" }, { 0.5, "falcao" }, { 1.1, "terremoto" } } },
	},
}

---------------------------------------------------------------- Vila da Nevasca

Inimigos.Congelado = {
	nome = "Guarda Congelado", vida = 170, velocidade = 12, escala = 1.1, parado = "Parado", andar = "Andar", distancia = 6, peso = 0.8, gelo = true,
	ataques = {
		CongeladoGolpe1 = { golpe = 23, dano = 12, acerto = 0.6, duracao = 1.1, descanso = 0.9, perto = 0, longe = 7.5, peso = 3, caixa = V(8, 7, 8.5), passo = 24, segue = "CongeladoGolpe2", sons = { { 0.5, "corteForte" } } },
		CongeladoGolpe2 = { golpe = 23, dano = 12, acerto = 0.53, duracao = 1.1, descanso = 1.3, perto = 0, longe = 0, peso = 0, caixa = V(8.5, 7, 8.5), passo = 22, sons = { { 0.43, "corteForte" } } },
		CongeladoGolpe3 = { golpe = 24, dano = 20, acerto = 0.95, duracao = 2, descanso = 1.4, perto = 0, longe = 11, peso = 2, circulo = { 9, 2 }, firme = true, forte = true, aviso = true, especial = "geada", sons = { { 0, "aviso" }, { 0.2, "cargaGelo" }, { 0.95, "luaBranca" } } },
	},
}

-- Espectro de mascara branca: lancas de gelo de longe; de perto, estoura o gelo em roda
Inimigos.Dama = {
	nome = "Dama da Nevasca", vida = 115, velocidade = 8.5, escala = 1.12, parado = "DamaParado", andar = "DamaAndar", distancia = 32, recua = 9, gelo = true,
	ataques = {
		DamaGolpe1 = { golpe = 23, dano = 11, acerto = 0.75, duracao = 1.6, descanso = 1.4, perto = 8, longe = 80, peso = 3, especial = "tiros", flecha = 66, tiro = { 3, 13, 0, "gelo" }, sons = { { 0.05, "cargaGelo" }, { 0.75, "sopro" } } },
		DamaGolpe2 = { golpe = 24, dano = 18, acerto = 0.95, duracao = 2, descanso = 1.5, perto = 0, longe = 11, peso = 4, circulo = { 11, 0 }, firme = true, forte = true, aviso = true, especial = "geada", sons = { { 0, "aviso" }, { 0.1, "cargaGelo" }, { 0.95, "luaBranca" } } },
	},
}

Inimigos.Golem = {
	nome = "Golem de Gelo", vida = 420, velocidade = 8.5, escala = 1.55, parado = "GolemParado", andar = "GolemAndar", distancia = 9, peso = 0.25, gelo = true,
	ataques = {
		GolemGolpe1 = { golpe = 24, dano = 20, acerto = 0.85, duracao = 1.7, descanso = 1, perto = 0, longe = 12, peso = 3, caixa = V(14, 11, 13), passo = 22, firme = true, forte = true, sons = { { 0.7, "machado" } } },
		GolemGolpe2 = { golpe = 24, dano = 30, acerto = 1.1, duracao = 2.3, descanso = 1.5, perto = 0, longe = 14, peso = 2, circulo = { 12, 6 }, firme = true, forte = true, aviso = true, especial = "geada", sons = { { 0, "aviso" }, { 0.98, "machado" }, { 1.1, "terremoto" } } },
		GolemGolpe3 = { golpe = 24, dano = 24, acerto = 1, duracao = 2.2, descanso = 1.3, perto = 10, longe = 46, peso = 3, faixa = { 7, 42 }, firme = true, forte = true, aviso = true, especial = "espinhos", sons = { { 0, "aviso" }, { 1, "terremoto" }, { 1.02, "sopro" } } },
	},
}

---------------------------------------------------------------- chefe

-- postura = dano seguido ate ele cair de joelhos, tonto; fases = fracao da vida em que muda e qual onda ele chama;
-- rugido = golpe da troca de fase; abre = golpe com que comeca a luta; quebra e morte = animacoes.
-- entrada = cena de quando a pessoa chega: animacao, segundo em que ele comeca a acordar, fim da cena, segundo do nome, o texto embaixo
-- dele e, para quem ja a viu, curta = { de que segundo a animacao parte, ritmo }. Os planos ficam em Cena e os efeitos em EfeitosChefes
Inimigos.ReiOco = {
	nome = "O Rei Oco", vida = 1500, velocidade = 14, escala = 1.75, parado = "Parado", andar = "Andar", dormindo = "ReiEspera", distancia = 10, peso = 0,
	chefe = true, postura = 260, tonto = 3.6, fases = { { 0.66, 2 }, { 0.33, 3 } }, rugido = "ReiGolpe6", quebra = "ReiGolpe8", morte = "ReiGolpe9",
	entrada = { anim = "ReiDesperta", acorda = 2, fim = 9.3, nome = 7.5, sub = "o trono ficou, o rei se foi", curta = { 3.3, 1.3 } },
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

-- O chefe da Vila da Nevasca: rapido e sem descanso, o contrario do rei. Uma garra puxa a outra; a investida que acaba na parede
-- lhe custa a guarda; na segunda fase crescem laminas de gelo nos bracos e na terceira um bote emenda no outro
Inimigos.Uivo = {
	nome = "Skarn, o Uivo Branco", vida = 1900, velocidade = 19, escala = 1.9, parado = "UivoParado", andar = "UivoAndar", dormindo = "UivoEspera", distancia = 10, peso = 0, gelo = true,
	chefe = true, postura = 300, tonto = 3.4, fases = { { 0.66, 2 }, { 0.33, 3 } }, rugido = "UivoGolpe6", quebra = "UivoGolpe8", morte = "UivoGolpe9",
	entrada = { anim = "UivoDesperta", acorda = 2, fim = 10.4, nome = 8.6, sub = "a fome que desceu com a nevasca", curta = { 4.3, 1.25 } },
	ataques = {
		UivoGolpe1 = { golpe = 23, dano = 15, acerto = 0.5, duracao = 1.05, descanso = 0.9, perto = 0, longe = 14, peso = 3, caixa = V(16, 12, 14), passo = 46, segue = "UivoGolpe2", sons = { { 0.05, "rosnado" }, { 0.4, "corteForte" } } },
		UivoGolpe2 = { golpe = 23, dano = 15, acerto = 0.42, duracao = 1, descanso = 0.8, perto = 0, longe = 14, peso = 0, caixa = V(16, 12, 14), passo = 46, segue = "UivoGolpe3", sons = { { 0.32, "corteForte" } } },
		UivoGolpe3 = { golpe = 24, dano = 28, acerto = 0.72, duracao = 1.7, descanso = 1.2, perto = 0, longe = 16, peso = 1.5, circulo = { 11, 7 }, forte = true, aviso = true, especial = "geada", sons = { { 0, "aviso" }, { 0.6, "corteForte" }, { 0.72, "luaBranca" } } },
		UivoGolpe4 = { golpe = 24, dano = 26, acerto = 0.76, duracao = 2.45, descanso = 1, perto = 15, longe = 90, peso = 3.5, caixa = V(11, 12, 12), faixa = { 10, 72 }, corre = { 92, 1.6 }, bate = 110, forte = true, aviso = true, especial = "investida", sons = { { 0, "aviso" }, { 0.1, "rosnado" }, { 0.74, "lanca" } } },
		UivoGolpe5 = { golpe = 24, dano = 28, acerto = 1.15, duracao = 1.95, descanso = 1, perto = 7, longe = 90, peso = 3, circulo = { 12, 0 }, forte = true, especial = "salto", sobe = 0.45, segue = "UivoGolpe5", segueFase = 3, sons = { { 0.05, "rosnado" }, { 0.42, "falcao" }, { 1.15, "terremoto" } } },
		UivoGolpe6 = { golpe = 24, dano = 0, acerto = 0.8, duracao = 2.45, descanso = 0.4, perto = 0, longe = 0, peso = 0, especial = "rugido", sons = { { 0.55, "uivo" } } },
		UivoGolpe7 = { golpe = 24, dano = 22, acerto = 0.7, duracao = 2.4, descanso = 0.8, perto = 0, longe = 90, peso = 2.5, fase = 2, especial = "chuva", sons = { { 0.1, "cargaGelo" }, { 0.68, "rugido" } } },
		UivoGolpe8 = { golpe = 24, dano = 0, acerto = 0, duracao = 3.4, descanso = 0.3, perto = 0, longe = 0, peso = 0, sons = { { 0, "quebraGelo" }, { 0.5, "queda" }, { 1, "rosnado" } } },
		UivoGolpe9 = { golpe = 24, dano = 0, acerto = 0, duracao = 4, descanso = 0, perto = 0, longe = 0, peso = 0, sons = { { 0, "quebraGelo" }, { 0.3, "uivo" }, { 1.8, "queda" }, { 2.7, "batida" } } },
		UivoGolpe0 = { golpe = 24, dano = 22, acerto = 1.1, duracao = 1.95, descanso = 0.9, perto = 5, longe = 60, peso = 2.5, faixa = { 7, 48 }, leque = { 3, 26 }, forte = true, aviso = true, especial = "espinhos", sons = { { 0, "aviso" }, { 0.9, "batida" }, { 1.1, "luaBranca" } } },
	},
}

return Inimigos
