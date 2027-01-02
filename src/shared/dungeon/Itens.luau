--!strict
-- Os itens da dungeon. Cada pessoa usa um por lugar (`onde`); um melhor toma o lugar do anterior.
-- dano e guarda = fracao (0.1 = 10%); vida = pontos a mais; furto = vida que volta a cada inimigo derrotado.
-- poder = o que a armadura faz sozinha (modulo Poderes); frase = como a mochila o explica.
-- fechado = cobre a cabeca toda (esconde cabelo e chapeu). recuo = quanto a arma guardada se afasta das costas. unico = nao sai em sorteio; dica = onde se acha, se nao for no castelo.
-- Destino: ReplicatedStorage

local Itens: { [string]: any } = {}

Itens.RARIDADES = {
	{ nome = "Comum", cor = Color3.fromRGB(190, 196, 208) },
	{ nome = "Raro", cor = Color3.fromRGB(90, 176, 255) },
	{ nome = "\u{C9}pico", cor = Color3.fromRGB(196, 110, 255) },
	{ nome = "Lend\u{E1}rio", cor = Color3.fromRGB(255, 188, 72) },
}

-- na ordem em que a tela mostra
Itens.LUGARES = {
	{ id = "Fio", nome = "Fio" }, { id = "Couraca", nome = "Coura\u{E7}a" }, { id = "Manto", nome = "Manto" }, { id = "Anel", nome = "Anel" }, { id = "Coroa", nome = "Cabe\u{E7}a" },
}

Itens.LISTA = {
	{ id = "lasca", nome = "Lasca de Espada", onde = "Fio", raridade = 1, dano = 0.05 },
	{ id = "fivela", nome = "Fivela Amassada", onde = "Couraca", raridade = 1, vida = 10 },
	{ id = "anelferro", nome = "Anel de Ferro", onde = "Anel", raridade = 1, furto = 2 },
	{ id = "fiorubro", nome = "Fio Rubro", onde = "Fio", raridade = 2, dano = 0.1 },
	{ id = "peitoral", nome = "Peitoral do Vigia", onde = "Couraca", raridade = 2, vida = 25 },
	{ id = "anelbrasa", nome = "Anel da Brasa", onde = "Anel", raridade = 2, furto = 4 },
	{ id = "manto", nome = "Manto do Carrasco", onde = "Manto", raridade = 2, guarda = 0.08 },
	{ id = "gume", nome = "Gume do Juramento", onde = "Fio", raridade = 3, dano = 0.18 },
	{ id = "coracao", nome = "Cora\u{E7}\u{E3}o de Armadura", onde = "Couraca", raridade = 3, vida = 45 },
	{ id = "mantorei", nome = "Manto do Trono Vazio", onde = "Manto", raridade = 3, guarda = 0.15 },
	{ id = "coroa", nome = "Coroa Partida", onde = "Coroa", raridade = 4, dano = 0.15, vida = 30 },
	{ id = "chama", nome = "Chama do Rei Oco", onde = "Anel", raridade = 4, dano = 0.1, furto = 8 },
	-- os conjuntos: a armadura, o elmo e, em dois deles, a capa
	{ id = "sombra", nome = "Coura\u{E7}a da Meia-Noite", onde = "Couraca", raridade = 3, vida = 30, dano = 0.08 },
	{ id = "elmosombra", nome = "Elmo da Meia-Noite", onde = "Coroa", raridade = 3, dano = 0.12, fechado = true },
	{ id = "rubra", nome = "Coura\u{E7}a Rubra", onde = "Couraca", raridade = 3, vida = 40, furto = 3 },
	{ id = "elmorubro", nome = "Elmo do Penacho Rubro", onde = "Coroa", raridade = 3, vida = 15, furto = 3, fechado = true },
	{ id = "mantorubro", nome = "Capa Rubra", onde = "Manto", raridade = 3, guarda = 0.1, furto = 3 },
	{ id = "ordem", nome = "Coura\u{E7}a da Ordem Branca", onde = "Couraca", raridade = 4, vida = 50, guarda = 0.1 },
	{ id = "elmoordem", nome = "Capuz da Ordem Branca", onde = "Coroa", raridade = 4, vida = 25, guarda = 0.06, fechado = true },
	{ id = "mantoordem", nome = "Manto da Ordem Branca", onde = "Manto", raridade = 4, guarda = 0.18, recuo = 0.6 },
	{ id = "alvorada", nome = "Coura\u{E7}a da Alvorada", onde = "Couraca", raridade = 4, vida = 70, dano = 0.05 },
	{ id = "elmoalvorada", nome = "Elmo da Alvorada", onde = "Coroa", raridade = 4, vida = 20, dano = 0.12, fechado = true },
	{ id = "nevasca", nome = "Coura\u{E7}a da Nevasca", onde = "Couraca", raridade = 4, vida = 60, guarda = 0.06, unico = true, dica = "Est\u{E1} com a arma escondida da Vila da Nevasca." },
	-- os conjuntos com poder: um so de cada, na couraca; o elmo e a capa somam
	{ id = "vespera", nome = "Coura\u{E7}a da V\u{E9}spera", onde = "Couraca", raridade = 4, vida = 45, dano = 0.1, poder = "vulto", frase = "Vulto: o dash deixa uma sombra para tr\u{E1}s, que golpeia quem estiver em volta." },
	{ id = "elmovespera", nome = "Elmo da V\u{E9}spera", onde = "Coroa", raridade = 4, dano = 0.14, vida = 10, fechado = true },
	{ id = "mantovespera", nome = "Manto da V\u{E9}spera", onde = "Manto", raridade = 4, guarda = 0.12, dano = 0.06, recuo = 0.5 },
	{ id = "forja", nome = "Coura\u{E7}a da Forja Viva", onde = "Couraca", raridade = 4, vida = 65, guarda = 0.06, poder = "fornalha", frase = "Fornalha: cada golpe levado esquenta a armadura. No quarto, ela explode em volta." },
	{ id = "elmoforja", nome = "Elmo da Forja Viva", onde = "Coroa", raridade = 4, vida = 25, dano = 0.08, fechado = true },
	{ id = "mantoforja", nome = "Manto da Forja Viva", onde = "Manto", raridade = 4, guarda = 0.14, vida = 10, recuo = 0.4 },
	{ id = "mare", nome = "Coura\u{E7}a da Mar\u{E9} Funda", onde = "Couraca", raridade = 4, vida = 55, dano = 0.06, poder = "mare", frase = "Mar\u{E9}: a cada quatro golpes, uma onda corre para a frente e leva quem estiver no caminho." },
	{ id = "elmomare", nome = "Elmo da Mar\u{E9} Funda", onde = "Coroa", raridade = 4, vida = 20, dano = 0.1, fechado = true },
	{ id = "mantomare", nome = "Manto da Mar\u{E9} Funda", onde = "Manto", raridade = 4, guarda = 0.1, vida = 15, recuo = 0.5 },
	{ id = "espinheiro", nome = "Coura\u{E7}a do Espinheiro", onde = "Couraca", raridade = 4, vida = 70, guarda = 0.04, poder = "raizes", frase = "Ra\u{ED}zes: quem te acerta fica preso no ch\u{E3}o por um instante. Longe da luta, a armadura floresce e te cura." },
	{ id = "elmoespinheiro", nome = "Elmo do Espinheiro", onde = "Coroa", raridade = 4, vida = 30, dano = 0.06, fechado = true },
	{ id = "mantoespinheiro", nome = "Manto do Espinheiro", onde = "Manto", raridade = 4, guarda = 0.1, vida = 20, recuo = 0.5 },
	{ id = "tempestade", nome = "Coura\u{E7}a da Tempestade", onde = "Couraca", raridade = 4, vida = 50, dano = 0.08, poder = "raio", frase = "Ave do Trov\u{E3}o: de tempos em tempos, um golpe solta uma \u{E1}guia de raio, que voa de um inimigo para outro." },
	{ id = "elmotempestade", nome = "Elmo da Tempestade", onde = "Coroa", raridade = 4, vida = 15, dano = 0.12, fechado = true },
	{ id = "mantotempestade", nome = "Manto da Tempestade", onde = "Manto", raridade = 4, guarda = 0.1, dano = 0.05, recuo = 0.5 },
	{ id = "presa", nome = "Presa do Uivo Branco", onde = "Fio", raridade = 4, dano = 0.24, furto = 4, unico = true, dica = "Cai de Skarn, no covil atr\u{E1}s da gruta da Vila da Nevasca." },
}

-- Sorteia pelos pesos de cada raridade: { comum, raro, epico, lendario }
function Itens.sortear(random: Random, weights: { number }): any
	local total = 0
	for _, w in weights do
		total += w
	end
	local roll, tier = random:NextNumber() * total, 1
	for i, w in weights do
		if roll < w then
			tier = i
			break
		end
		roll -= w
	end
	local pool = {}
	for _, item in Itens.LISTA do
		if item.raridade == tier and not item.unico then
			table.insert(pool, item)
		end
	end
	return pool[random:NextInteger(1, #pool)]
end

function Itens.descrever(item: any): string
	local parts = {}
	if item.dano then
		table.insert(parts, string.format("+%d%% de dano", item.dano * 100 + 0.5))
	end
	if item.vida then
		table.insert(parts, "+" .. item.vida .. " de vida")
	end
	if item.guarda then
		table.insert(parts, string.format("-%d%% de dano recebido", item.guarda * 100 + 0.5))
	end
	if item.furto then
		table.insert(parts, "cura " .. item.furto .. " por inimigo")
	end
	return table.concat(parts, "  \u{B7}  ")
end

return Itens
