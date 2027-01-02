--!strict
-- Combate no servidor: dano da espada e da skill, e o boneco que revida. O cliente so avisa o que
-- usou; quem foi atingido, quanto perdeu e para onde foi empurrado e decidido aqui.
-- Alvos sao os modelos com a tag "Alvo". Os que tem o atributo Inimigo (modulo Inimigos) sao da dungeon: morrem de verdade e
-- quem pensa por eles e CerebroInimigos.
-- Destino: ServerScriptService

local CollectionService = game:GetService("CollectionService")
local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

-- pausa = congelamento da animacao no cliente. subida > 0 joga para cima. reacao = animacao Dano1..Dano4
-- (4 = queda). golpe = numero que escolhe cor e tamanho dos efeitos no cliente.
type Push = { empurrao: number, duracao: number, subida: number }
type Blow = Push & { golpe: number, dano: number, pausa: number, reacao: number }
-- os golpes do combo de cada arma ficam no modulo Armas
local Mira = require(ReplicatedStorage:WaitForChild("Mira") :: ModuleScript) :: any
local Armas = require(ReplicatedStorage:WaitForChild("Armas") :: ModuleScript) :: any
local Inimigos = require(ReplicatedStorage:WaitForChild("Inimigos") :: ModuleScript) :: any
local Masmorra = require(script.Parent:WaitForChild("Masmorra") :: ModuleScript) :: any
local Mochila = require(script.Parent:WaitForChild("Mochila") :: ModuleScript) :: any
local Poderes = require(script.Parent:WaitForChild("Poderes") :: ModuleScript) :: any -- o que cada armadura faz
-- emVolta = a caixa fica centrada no jogador e empurra para fora; sem isso, ela fica a frente dele
-- raio = abertura que precisa acertar: um raio corre pelo chao e so quem ele pega entra na cena e leva o dano
-- (cena = segundos do acerto ate o golpe; erro = recarga quando nao pega ninguem). Durante a cena o jogador nao leva dano.
-- giro = o alvo da um mortal no comeco do voo; caido = tempo sem levar dano, se for diferente de DOWN_TIME
-- raio sem cena = so precisa encostar. trava = segundos em que quem foi pego fica acorrentado no chao, levando golpes.
-- distancia = centro da caixa, em studs a frente; atraso = segundos entre soltar e acertar.
-- invoca = esqueletos que nascem (modulo Invocados); almas = quantas perseguem o alvo mais perto, a ultima joga para cima.
-- mira = a caixa fica centrada no alvo da mira automatica, ate essa distancia; sem alvo, vale `distancia`.
-- rajada = golpes menores, um a cada intervalo, antes do golpe principal (que sai em `fim`).
-- tempos = em vez de um intervalo fixo, o segundo de cada golpe da rajada. noAr = acerta tambem quem ainda esta voando ou caido.
-- prende = qual efeito segura o alvo na trava (sem isso, as correntes). raio.mira = o raio sai na direcao do alvo da mira.
-- palco = a cena nao ergue o alvo: ele e puxado para tras e depois levado para essa distancia a frente do jogador.
type Raio = { alcance: number, velocidade: number, largura: number, cena: number?, erro: number, mira: boolean? }
type Rota = { { number } } -- caminho do alvo na cena: segundo, altura, studs a frente, velocidade e, se levou uma pancada ali, a reacao
-- congela = segundos no gelo para quem foi pego. redondo = alcance em circulo, menor que os cantos da caixa. reto = vale a direcao de quando soltou, mesmo se o jogador virar.
-- corre (na rajada) = a skill avanca a essa velocidade: so fere quem ela ja alcancou. executa = abaixo dessa fracao de vida, fere em dobro.
-- recolhe = no lugar de empurrar, traz o alvo ate essa distancia de quem bate.
type Rajada = { golpes: number, intervalo: number, tempos: { number }?, fim: number, blow: Blow, corre: number? }
type Skill = Blow & { espera: number, recarga: number, caixa: Vector3, emVolta: boolean?, raio: Raio?, giro: boolean?, caido: number?, trava: number?, rajada: Rajada?, distancia: number?, atraso: number?, invoca: { string }?, almas: number?, mira: number?, invocaEstilo: { [string]: { string } }?, prende: string?, palco: number?, rota: Rota?, noAr: boolean?, congela: number?, reto: boolean?, redondo: number?, executa: number?, recolhe: number? }
local SKILLS: { [string]: Skill } = {
	-- espera = tempo de carga ate o feixe sair, igual ao da animacao
	Eclipse = { golpe = 5, dano = 45, empurrao = 88, duracao = 0.85, subida = 44, pausa = 0.12, reacao = 4, espera = 0.8, recarga = 8, caixa = Vector3.new(9, 9, 36) },
	Vortice = { golpe = 8, dano = 30, empurrao = 22, duracao = 0.7, subida = 80, pausa = 0.1, reacao = 4, espera = 0.6, recarga = 10, caixa = Vector3.new(25, 10, 25), emVolta = true },
	Selo = { golpe = 10, dano = 8, empurrao = 0, duracao = 0.1, subida = 0, pausa = 0.08, reacao = 3, espera = 0.35, recarga = 12, caixa = Vector3.zero, trava = 3, raio = { alcance = 32, velocidade = 85, largura = 5, erro = 5 } },
	Laminas = {
		golpe = 12, dano = 14, empurrao = 46, duracao = 0.28, subida = 0, pausa = 0.1, reacao = 3, espera = 0.28, recarga = 9, caixa = Vector3.new(12, 8, 13),
		rajada = { golpes = 6, intervalo = 0.11, fim = 0.74, blow = { golpe = 11, dano = 5, empurrao = 5, duracao = 0.08, subida = 0, pausa = 0.03, reacao = 1 } },
	},
	Perfurar = { golpe = 14, dano = 38, empurrao = 70, duracao = 0.5, subida = 30, pausa = 0.12, reacao = 4, espera = 0.48, recarga = 7, caixa = Vector3.new(7, 8, 28) },
	Terremoto = { golpe = 16, dano = 40, empurrao = 16, duracao = 0.6, subida = 62, pausa = 0.12, reacao = 4, espera = 0.62, recarga = 9, caixa = Vector3.new(28, 10, 28), emVolta = true },
	Arranque = { golpe = 16, dano = 38, empurrao = 66, duracao = 0.55, subida = 36, pausa = 0.12, reacao = 4, espera = 0.62, recarga = 8, caixa = Vector3.zero, noAr = true, raio = { alcance = 42, velocidade = 70, largura = 7, erro = 8 } },
	Mordaca = { golpe = 15, dano = 8, empurrao = 0, duracao = 0.1, subida = 0, pausa = 0.08, reacao = 3, espera = 0.35, recarga = 12, caixa = Vector3.zero, trava = 3, prende = "Lajes", raio = { alcance = 30, velocidade = 80, largura = 6, erro = 5 } },
	Moinho = {
		golpe = 16, dano = 18, empurrao = 46, duracao = 0.28, subida = 0, pausa = 0.1, reacao = 3, espera = 0.35, recarga = 9, caixa = Vector3.new(15, 8, 15), emVolta = true,
		rajada = { golpes = 4, intervalo = 0.2, tempos = { 0.12, 0.4, 0.62, 0.79 }, fim = 0.95, blow = { golpe = 15, dano = 6, empurrao = 4, duracao = 0.08, subida = 0, pausa = 0.03, reacao = 1 } },
	},
	JuizoDaMontanha = { golpe = 16, dano = 86, empurrao = 50, duracao = 0.9, subida = 58, pausa = 0.14, reacao = 4, espera = 0.34, recarga = 20, caixa = Vector3.new(16, 16, 24), giro = true, caido = 3.9, palco = 12, rota = { { 0.1, 2.2, 12, 30 }, { 7.77, 1.5, 12, 24, 3 } }, raio = { alcance = 30, velocidade = 70, largura = 6, cena = 9.1, erro = 5 } },
	UltimoFio = { golpe = 30, dano = 82, empurrao = 20, duracao = 0.7, subida = 34, pausa = 0.14, reacao = 4, espera = 0.34, recarga = 20, caixa = Vector3.new(16, 18, 26), giro = true, caido = 3.9, palco = 12, rota = { { 0.1, 0.4, 12, 34 }, { 0.38, 3.4, 12, 22 } }, raio = { alcance = 36, velocidade = 80, largura = 6, cena = 5, erro = 5 } },
	Redemoinho = { golpe = 34, dano = 84, empurrao = 34, duracao = 0.9, subida = 62, pausa = 0.16, reacao = 4, espera = 0.34, recarga = 20, caixa = Vector3.new(18, 18, 26), giro = true, caido = 3.9, palco = 12, rota = { { 0.1, 0.1, 12, 30 }, { 1, 10, 12, 22 }, { 3.3, 11.5, 12, 8 }, { 4.24, 0.1, 12, 90 } }, raio = { alcance = 36, velocidade = 80, largura = 6, cena = 5, erro = 5 } },
	BigornaDoCeu = { golpe = 32, dano = 86, empurrao = 40, duracao = 0.9, subida = 62, pausa = 0.16, reacao = 4, espera = 0.34, recarga = 20, caixa = Vector3.new(17, 18, 26), giro = true, caido = 3.9, palco = 12, rota = { { 0.08, 3.3, 12, 60 } }, raio = { alcance = 36, velocidade = 80, largura = 6, cena = 5, erro = 5 } },
	DiaEmChamas = { golpe = 36, dano = 86, empurrao = 36, duracao = 0.9, subida = 60, pausa = 0.16, reacao = 4, espera = 0.34, recarga = 20, caixa = Vector3.new(16, 18, 28), giro = true, caido = 3.9, palco = 12, rota = { { 0.1, 0.1, 12, 30 }, { 3.5, 2.2, 12, 2.4 } }, raio = { alcance = 36, velocidade = 80, largura = 6, cena = 5, erro = 5 } },
	NoiteCheia = { golpe = 28, dano = 82, empurrao = 34, duracao = 0.9, subida = 58, pausa = 0.14, reacao = 4, espera = 0.34, recarga = 20, caixa = Vector3.new(16, 16, 26), giro = true, caido = 3.9, palco = 12, rota = { { 0.1, 1.6, 12, 30 } }, raio = { alcance = 36, velocidade = 80, largura = 6, cena = 5, erro = 5 } },
	CruzRubra = { golpe = 22, dano = 36, empurrao = 70, duracao = 0.5, subida = 30, pausa = 0.12, reacao = 4, espera = 0.45, recarga = 7, caixa = Vector3.new(9, 8, 22) },
	RodaDeFacas = { golpe = 22, dano = 28, empurrao = 14, duracao = 0.5, subida = 72, pausa = 0.1, reacao = 4, espera = 0.5, recarga = 10, caixa = Vector3.new(22, 9, 22), emVolta = true },
	Alfinetar = { golpe = 21, dano = 8, empurrao = 0, duracao = 0.1, subida = 0, pausa = 0.06, reacao = 3, espera = 0.35, recarga = 12, caixa = Vector3.zero, trava = 3, prende = "Facas", raio = { alcance = 34, velocidade = 95, largura = 6, erro = 5 } },
	DancaDasSombras = {
		golpe = 22, dano = 14, empurrao = 20, duracao = 0.2, subida = 0, pausa = 0.1, reacao = 3, espera = 0.3, recarga = 9, caixa = Vector3.new(11, 8, 15),
		rajada = { golpes = 7, intervalo = 0.13, fim = 1.05, blow = { golpe = 21, dano = 4, empurrao = 0, duracao = 0.05, subida = 0, pausa = 0.02, reacao = 1 } },
	},
	SeteSombras = { golpe = 22, dano = 80, empurrao = 14, duracao = 0.7, subida = 60, pausa = 0.14, reacao = 4, espera = 0.34, recarga = 20, caixa = Vector3.new(16, 16, 24), giro = true, caido = 3.6, palco = 10, rota = { { 0.1, 1, 10, 30 } }, raio = { alcance = 36, velocidade = 90, largura = 6, cena = 4.5, erro = 5 } },
	Meteoro = { golpe = 18, dano = 42, empurrao = 40, duracao = 0.6, subida = 50, pausa = 0.12, reacao = 4, espera = 0.85, recarga = 9, caixa = Vector3.new(22, 14, 24), distancia = 15, mira = 48, atraso = 0.35 },
	Invocar = { golpe = 19, dano = 0, empurrao = 0, duracao = 0, subida = 0, pausa = 0, reacao = 1, espera = 0.72, recarga = 14, caixa = Vector3.zero, invoca = { "Guerreiro", "Arqueiro", "Guerreiro" }, invocaEstilo = { Lanterna = { "Explosivo", "Cao", "Escudeiro", "Explosivo" } } },
	Colosso = { golpe = 20, dano = 0, empurrao = 0, duracao = 0, subida = 0, pausa = 0, reacao = 1, espera = 0.9, recarga = 22, caixa = Vector3.zero, invoca = { "Colosso" } },
	Almas = { golpe = 19, dano = 8, empurrao = 6, duracao = 0.1, subida = 0, pausa = 0.03, reacao = 1, espera = 0.5, recarga = 9, caixa = Vector3.zero, almas = 5 },
	Orbita = { golpe = 18, dano = 32, empurrao = 20, duracao = 0.65, subida = 74, pausa = 0.1, reacao = 4, espera = 0.55, recarga = 10, caixa = Vector3.new(25, 10, 25), emVolta = true },
	SemPeso = { golpe = 17, dano = 8, empurrao = 0, duracao = 0.1, subida = 0, pausa = 0.06, reacao = 3, espera = 0.35, recarga = 12, caixa = Vector3.zero, trava = 3, prende = "Bolha", raio = { alcance = 36, velocidade = 75, largura = 7, erro = 5, mira = true } },
	Constelacao = { golpe = 17, dano = 7, empurrao = 6, duracao = 0.1, subida = 0, pausa = 0.03, reacao = 1, espera = 0.4, recarga = 9, caixa = Vector3.zero, almas = 6 },
	FimDoCeu = { golpe = 18, dano = 80, empurrao = 50, duracao = 0.9, subida = 40, pausa = 0.14, reacao = 4, espera = 0.34, recarga = 20, caixa = Vector3.new(16, 24, 30), giro = true, caido = 3.9, palco = 15, rota = { { 0.8, 11, 15, 22 }, { 4, 13, 17, 60, 1 }, { 4.2, 11.5, 15.5, 10 }, { 4.9, 14, 14, 60, 2 }, { 5.1, 12, 15, 10 }, { 5.8, 7.5, 15.5, 60, 3 }, { 6.05, 11, 15, 8 }, { 7.5, 0.6, 15, 17, 1 } }, raio = { alcance = 40, velocidade = 45, largura = 7, cena = 8.2, erro = 5, mira = true } },
	Helice = { golpe = 14, dano = 30, empurrao = 12, duracao = 0.65, subida = 80, pausa = 0.08, reacao = 4, espera = 0.5, recarga = 10, caixa = Vector3.new(22, 10, 22), emVolta = true },
	Cravar = { golpe = 13, dano = 8, empurrao = 0, duracao = 0.1, subida = 0, pausa = 0.06, reacao = 3, espera = 0.35, recarga = 12, caixa = Vector3.zero, trava = 3, prende = "Sombra", raio = { alcance = 34, velocidade = 85, largura = 6, erro = 5 } },
	MilAgulhas = {
		golpe = 14, dano = 16, empurrao = 50, duracao = 0.3, subida = 0, pausa = 0.1, reacao = 3, espera = 0.95, recarga = 9, caixa = Vector3.new(8, 8, 26),
		rajada = { golpes = 7, intervalo = 0.035, fim = 0.3, blow = { golpe = 13, dano = 4, empurrao = 3, duracao = 0.05, subida = 0, pausa = 0.02, reacao = 1 } },
	},
	QuedaDoFalcao = { golpe = 14, dano = 80, empurrao = 16, duracao = 0.7, subida = 44, pausa = 0.14, reacao = 4, espera = 0.34, recarga = 20, caixa = Vector3.new(16, 16, 24), giro = true, caido = 3.9, palco = 12, rota = { { 0.05, 0.6, 12, 34 }, { 0.85, 15, 12, 15 }, { 3.6, 0, 12, 34 } }, raio = { alcance = 38, velocidade = 80, largura = 6, cena = 4.25, erro = 5 } },
	MaosDaCova = { golpe = 19, dano = 8, empurrao = 0, duracao = 0.1, subida = 0, pausa = 0.06, reacao = 3, espera = 0.35, recarga = 12, caixa = Vector3.zero, trava = 3, prende = "Maos", raio = { alcance = 34, velocidade = 75, largura = 7, erro = 5, mira = true } },
	Cortejo = { golpe = 20, dano = 80, empurrao = 46, duracao = 0.9, subida = 66, pausa = 0.14, reacao = 4, espera = 0.34, recarga = 20, caixa = Vector3.new(16, 16, 24), giro = true, caido = 3.9, palco = 12, raio = { alcance = 34, velocidade = 60, largura = 7, cena = 4.7, erro = 5, mira = true } },
	-- Geada, a arma escondida da Vila da Nevasca
	SoproBranco = { golpe = 24, dano = 42, empurrao = 56, duracao = 0.55, subida = 36, pausa = 0.12, reacao = 4, espera = 0.55, recarga = 8, caixa = Vector3.new(11, 9, 35), atraso = 0.08 },
	LuaBranca = { golpe = 24, dano = 26, empurrao = 0, duracao = 0.1, subida = 0, pausa = 0.1, reacao = 3, espera = 0.6, recarga = 13, caixa = Vector3.new(26, 12, 26), emVolta = true, congela = 2.2, redondo = 14 },
	Lotus = { golpe = 23, dano = 8, empurrao = 0, duracao = 0.1, subida = 0, pausa = 0.06, reacao = 3, espera = 0.35, recarga = 12, caixa = Vector3.zero, trava = 3, prende = "Lotus", raio = { alcance = 34, velocidade = 88, largura = 6, erro = 5 } },
	DragaoDeNeve = {
		golpe = 24, dano = 24, empurrao = 24, duracao = 0.6, subida = 66, pausa = 0.12, reacao = 4, espera = 0.7, recarga = 14, caixa = Vector3.new(10, 12, 38), reto = true,
		rajada = { golpes = 6, intervalo = 0.12, tempos = { 0.25, 0.41, 0.57, 0.73, 0.89, 1.05 }, fim = 1.18, corre = 44, blow = { golpe = 23, dano = 5, empurrao = 6, duracao = 0.08, subida = 0, pausa = 0.03, reacao = 1 } },
	},
	AsasDoInverno = { golpe = 24, dano = 80, empurrao = 30, duracao = 0.8, subida = 56, pausa = 0.14, reacao = 4, espera = 0.34, recarga = 20, caixa = Vector3.new(16, 16, 24), giro = true, caido = 3.9, palco = 12, rota = { { 0.1, 0, 12, 30 }, { 4.15, 2.6, 12, 40 } }, raio = { alcance = 38, velocidade = 80, largura = 6, cena = 5.3, erro = 5 } },
	-- Cajado Astral: o planeta para no primeiro que encontra
	Saturno = { golpe = 18, dano = 42, empurrao = 50, duracao = 0.55, subida = 44, pausa = 0.14, reacao = 4, espera = 0.6, recarga = 8, caixa = Vector3.zero, raio = { alcance = 44, velocidade = 52, largura = 9, erro = 8, mira = true } },
	Supernova = { golpe = 18, dano = 30, empurrao = 30, duracao = 0.6, subida = 64, pausa = 0.14, reacao = 4, espera = 0.7, recarga = 12, caixa = Vector3.new(28, 14, 28), emVolta = true, redondo = 14.5, atraso = 0.14 },
	BuracoNegro = { golpe = 17, dano = 8, empurrao = 0, duracao = 0.1, subida = 0, pausa = 0.06, reacao = 3, espera = 0.35, recarga = 12, caixa = Vector3.zero, trava = 3, prende = "Buraco", raio = { alcance = 36, velocidade = 75, largura = 7, erro = 5, mira = true } },
	Sagitario = {
		golpe = 18, dano = 22, empurrao = 44, duracao = 0.28, subida = 0, pausa = 0.14, reacao = 3, espera = 0.35, recarga = 10, caixa = Vector3.new(12, 12, 35),
		rajada = { golpes = 3, intervalo = 0.25, tempos = { 0.12, 0.37, 0.62 }, fim = 1.14, blow = { golpe = 17, dano = 8, empurrao = 4, duracao = 0.06, subida = 0, pausa = 0.04, reacao = 1 } },
	},
	-- Necromante Lanterna
	Ciranda = {
		golpe = 20, dano = 12, empurrao = 26, duracao = 0.55, subida = 52, pausa = 0.14, reacao = 4, espera = 0.6, recarga = 12, caixa = Vector3.new(28, 12, 28), emVolta = true, redondo = 14,
		rajada = { golpes = 3, intervalo = 0.25, tempos = { 0.2, 0.45, 0.7 }, fim = 0.98, blow = { golpe = 19, dano = 6, empurrao = 3, duracao = 0.08, subida = 0, pausa = 0.03, reacao = 1 } },
	},
	Lampiao = { golpe = 19, dano = 8, empurrao = 0, duracao = 0.1, subida = 0, pausa = 0.06, reacao = 3, espera = 0.35, recarga = 12, caixa = Vector3.zero, trava = 3, prende = "Lampiao", raio = { alcance = 34, velocidade = 75, largura = 7, erro = 5, mira = true } },
	Mangual = {
		golpe = 20, dano = 22, empurrao = 30, duracao = 0.28, subida = 0, pausa = 0.16, reacao = 3, espera = 0.3, recarga = 10, caixa = Vector3.new(14, 14, 27),
		rajada = { golpes = 3, intervalo = 0.26, tempos = { 0.12, 0.38, 0.64 }, fim = 1.14, blow = { golpe = 19, dano = 8, empurrao = 4, duracao = 0.06, subida = 0, pausa = 0.05, reacao = 1 } },
	},
	-- Mare Alta, o tridente
	FundoDoMar = { golpe = 33, dano = 8, empurrao = 0, duracao = 0.1, subida = 0, pausa = 0.06, reacao = 3, espera = 0.35, recarga = 12, caixa = Vector3.zero, trava = 3, prende = "Mar", raio = { alcance = 34, velocidade = 80, largura = 6, erro = 5 } },
	Tubarao = {
		golpe = 34, dano = 22, empurrao = 30, duracao = 0.28, subida = 0, pausa = 0.14, reacao = 3, espera = 0.3, recarga = 10, caixa = Vector3.new(13, 14, 24),
		rajada = { golpes = 3, intervalo = 0.26, tempos = { 0.14, 0.4, 0.66 }, fim = 1.14, blow = { golpe = 33, dano = 8, empurrao = 0, duracao = 0.05, subida = 0, pausa = 0.04, reacao = 1 } },
	},
	-- Trovoada, o martelo
	Ribombo = { golpe = 32, dano = 42, empurrao = 60, duracao = 0.55, subida = 36, pausa = 0.14, reacao = 4, espera = 0.6, recarga = 8, caixa = Vector3.new(11, 11, 36), atraso = 0.16 },
	ParaRaios = { golpe = 32, dano = 30, empurrao = 26, duracao = 0.6, subida = 66, pausa = 0.14, reacao = 4, espera = 0.6, recarga = 12, caixa = Vector3.new(29, 12, 29), emVolta = true, redondo = 15, atraso = 0.16 },
	Gaiola = { golpe = 31, dano = 8, empurrao = 0, duracao = 0.1, subida = 0, pausa = 0.06, reacao = 3, espera = 0.35, recarga = 12, caixa = Vector3.zero, trava = 3, prende = "Gaiola", raio = { alcance = 34, velocidade = 80, largura = 6, erro = 5 } },
	Rufar = {
		golpe = 32, dano = 22, empurrao = 46, duracao = 0.28, subida = 0, pausa = 0.12, reacao = 3, espera = 0.3, recarga = 10, caixa = Vector3.new(16, 11, 17),
		rajada = { golpes = 3, intervalo = 0.24, tempos = { 0.08, 0.32, 0.56 }, fim = 1, blow = { golpe = 31, dano = 8, empurrao = 7, duracao = 0.08, subida = 0, pausa = 0.05, reacao = 1 } },
	},
	-- Fogareu, o espadao de brasa: no Rastilho o dano sai quando a linha inteira entra em erupcao
	Rastilho = { golpe = 36, dano = 42, empurrao = 48, duracao = 0.55, subida = 42, pausa = 0.14, reacao = 4, espera = 0.5, recarga = 8, caixa = Vector3.new(10, 11, 36), atraso = 0.46 },
	Fogueira = { golpe = 36, dano = 30, empurrao = 22, duracao = 0.6, subida = 68, pausa = 0.14, reacao = 4, espera = 0.6, recarga = 12, caixa = Vector3.new(29, 12, 29), emVolta = true, redondo = 15, atraso = 0.1 },
	Braseiro = { golpe = 35, dano = 8, empurrao = 0, duracao = 0.1, subida = 0, pausa = 0.06, reacao = 3, espera = 0.35, recarga = 12, caixa = Vector3.zero, trava = 3, prende = "Braseiro", raio = { alcance = 34, velocidade = 72, largura = 6, erro = 5 } },
	Girandola = {
		golpe = 36, dano = 22, empurrao = 44, duracao = 0.28, subida = 0, pausa = 0.14, reacao = 3, espera = 0.3, recarga = 10, caixa = Vector3.new(24, 10, 24), emVolta = true,
		rajada = { golpes = 3, intervalo = 0.29, tempos = { 0.12, 0.42, 0.7 }, fim = 1.14, blow = { golpe = 35, dano = 8, empurrao = 5, duracao = 0.08, subida = 0, pausa = 0.04, reacao = 1 } },
	},
	-- Minguante, a foice: o golpe da ida e o da volta, que recolhe
	Crescente = {
		golpe = 28, dano = 24, empurrao = 0, recolhe = 5, duracao = 0.36, subida = 0, pausa = 0.1, reacao = 3, espera = 0.5, recarga = 8, caixa = Vector3.new(11, 9, 33),
		rajada = { golpes = 1, intervalo = 0.2, tempos = { 0.16 }, fim = 0.58, blow = { golpe = 27, dano = 18, empurrao = 6, duracao = 0.1, subida = 0, pausa = 0.05, reacao = 1 } },
	},
	LuaNova = { golpe = 28, dano = 30, empurrao = 30, duracao = 0.6, subida = 66, pausa = 0.14, reacao = 4, espera = 0.6, recarga = 12, caixa = Vector3.new(29, 12, 29), emVolta = true, redondo = 15, giro = true, atraso = 0.08 },
	Luar = { golpe = 27, dano = 8, empurrao = 0, duracao = 0.1, subida = 0, pausa = 0.06, reacao = 3, espera = 0.35, recarga = 12, caixa = Vector3.zero, trava = 3, prende = "Luar", raio = { alcance = 34, velocidade = 80, largura = 6, erro = 5 } },
	QuatroFases = {
		golpe = 28, dano = 22, empurrao = 44, duracao = 0.28, subida = 0, pausa = 0.12, reacao = 3, espera = 0.3, recarga = 10, caixa = Vector3.new(16, 11, 18),
		rajada = { golpes = 3, intervalo = 0.26, tempos = { 0.08, 0.34, 0.6 }, fim = 1.06, blow = { golpe = 27, dano = 8, empurrao = 7, duracao = 0.08, subida = 0, pausa = 0.04, reacao = 1 } },
	},
	-- Atropos, a tesoura: o Ponto Cruz puxa em vez de empurrar
	LinhaDeCorte = { golpe = 30, dano = 42, empurrao = 50, duracao = 0.55, subida = 40, pausa = 0.14, reacao = 4, espera = 0.6, recarga = 8, caixa = Vector3.new(8, 10, 36), atraso = 0.16 },
	PontoCruz = { golpe = 30, dano = 30, empurrao = 0, recolhe = 4.5, duracao = 0.45, subida = 62, pausa = 0.14, reacao = 4, espera = 0.6, recarga = 12, caixa = Vector3.new(27, 12, 27), emVolta = true, redondo = 14, atraso = 0.1 },
	Casulo = { golpe = 29, dano = 8, empurrao = 0, duracao = 0.1, subida = 0, pausa = 0.06, reacao = 3, espera = 0.35, recarga = 12, caixa = Vector3.zero, trava = 3, prende = "Casulo", raio = { alcance = 34, velocidade = 80, largura = 6, erro = 5 } },
	Retalhos = {
		golpe = 30, dano = 20, empurrao = 44, duracao = 0.28, subida = 0, pausa = 0.12, reacao = 3, espera = 0.3, recarga = 10, caixa = Vector3.new(15, 9, 17),
		rajada = { golpes = 4, intervalo = 0.14, tempos = { 0.06, 0.2, 0.34, 0.48 }, fim = 0.82, blow = { golpe = 29, dano = 6, empurrao = 5, duracao = 0.08, subida = 0, pausa = 0.03, reacao = 1 } },
	},
	-- Sentenca, o espadao
	Veredito = { golpe = 26, dano = 42, empurrao = 60, duracao = 0.6, subida = 40, pausa = 0.14, reacao = 4, espera = 0.62, recarga = 8, caixa = Vector3.new(9, 11, 36), atraso = 0.06, executa = 0.3 },
	Tribunal = { golpe = 26, dano = 30, empurrao = 12, duracao = 0.65, subida = 76, pausa = 0.12, reacao = 4, espera = 0.6, recarga = 12, caixa = Vector3.new(27, 12, 27), emVolta = true, redondo = 14 },
	Carcere = { golpe = 25, dano = 8, empurrao = 0, duracao = 0.1, subida = 0, pausa = 0.06, reacao = 3, espera = 0.35, recarga = 12, caixa = Vector3.zero, trava = 3, prende = "Carcere", raio = { alcance = 34, velocidade = 80, largura = 6, erro = 5 } },
	PenaTripla = {
		golpe = 26, dano = 22, empurrao = 46, duracao = 0.28, subida = 0, pausa = 0.12, reacao = 3, espera = 0.3, recarga = 10, caixa = Vector3.new(15, 10, 18),
		rajada = { golpes = 2, intervalo = 0.42, tempos = { 0.08, 0.5 }, fim = 1.06, blow = { golpe = 25, dano = 11, empurrao = 8, duracao = 0.08, subida = 0, pausa = 0.05, reacao = 1 } },
	},
	VooDaFenix = { golpe = 26, dano = 86, empurrao = 40, duracao = 0.9, subida = 62, pausa = 0.16, reacao = 4, espera = 0.32, recarga = 20, caixa = Vector3.new(18, 18, 28), giro = true, caido = 3.9, palco = 14, rota = { { 0.1, 1.2, 13, 30 }, { 0.9, 2.6, 14, 60, 1 }, { 1.4, 2.4, 14.6, 60, 2 }, { 2.04, 6, 20, 44, 3 }, { 2.5, 2.4, 22, 2.5 }, { 6.5, 3.4, 31, 13 } }, raio = { alcance = 38, velocidade = 75, largura = 6, cena = 7.3, erro = 5 } },
	Ruina = { golpe = 9, dano = 80, empurrao = 70, duracao = 1.1, subida = 56, pausa = 0.14, reacao = 4, espera = 0.32, recarga = 20, caixa = Vector3.new(14, 16, 34), giro = true, caido = 3.9, raio = { alcance = 38, velocidade = 70, largura = 6, cena = 4.4, erro = 5 } },
}
-- Cena da Ruina: a descarga chega ao alvo, joga para TOSS_HEIGHT e a energia o segura em HOLD_HEIGHT.
-- No cliente a explosao e em 0.6; o corpo sai um pouco antes daqui porque a posicao chega la com atraso.
local LAUNCH_AT, TOSS_TIME = 0.4, 0.75
local TOSS_HEIGHT, HOLD_HEIGHT = 14, 5
local HOLD_NEAR, HOLD_FAR = 11, 20 -- distancia do jogador; quem esta fora disso e levado ate o limite
local RAY_TALL = 20 -- o raio salta do chao para pegar quem esta no ar
local SOUL_FIRST, SOUL_STEP, SOUL_REACH = 0.5, 0.12, 48 -- iguais aos de EfeitosArmas
local DEFEAT: Push = { empurrao = 24, duracao = 0.4, subida = 24 }

-- Ataques do boneco. acerto = quando o golpe chega (tempo para desviar); alcance = caixa a frente dele.
type Attack = { golpe: number, dano: number, acerto: number, duracao: number, descanso: number, caixa: Vector3, empurrao: number, forte: boolean }
local ATTACKS: { [string]: Attack } = {
	BonecoSoco1 = { golpe = 6, dano = 8, acerto = 0.34, duracao = 0.56, descanso = 0.05, caixa = Vector3.new(4.5, 6, 5.5), empurrao = 16, forte = false },
	BonecoSoco2 = { golpe = 6, dano = 8, acerto = 0.31, duracao = 0.6, descanso = 0.7, caixa = Vector3.new(4.5, 6, 5.5), empurrao = 16, forte = false },
	BonecoForte = { golpe = 7, dano = 18, acerto = 0.62, duracao = 1.05, descanso = 1.1, caixa = Vector3.new(6, 7, 7), empurrao = 20, forte = true },
}
local ORDER = { "BonecoSoco1", "BonecoSoco2", "BonecoForte" }

local HITBOX_SIZE, HITBOX_OFFSET = Vector3.new(10, 6, 7.5), CFrame.new(0, 0, -3.4)
local MIN_INTERVAL = 0.16 -- as adagas levam 0.28 s entre golpes; as outras armas, pelo menos 0.34
local COMBO_WINDOW = 1.6
local STUN = 0.5 -- apanhar interrompe o boneco por este tempo
local PATIENCE = 4 -- golpes seguidos ate o boneco revidar sem se deixar interromper
local DOWN_TIME = 3.3 -- caido e levantando: nao leva dano
local DEFEAT_TIME = 2.6
local CHASE_SPEED, REACH = 10, 4.6
local GIVE_UP_TIME, GIVE_UP_DISTANCE = 12, 55
local RESET_TIME = 6
local DODGE, DODGE_REST = 0.3, 0.65 -- o dash atravessa golpes por esse tempo; o intervalo minimo entre duas esquivas

Players.RespawnTime = 3

local folder = Instance.new("Folder")
folder.Name = "Combate"
local function remote(name: string): RemoteEvent
	local r = Instance.new("RemoteEvent")
	r.Name, r.Parent = name, folder
	return r
end
local strikeRemote, skillRemote = remote("Golpe"), remote("Habilidade")
local impactRemote, attackRemote = remote("Impacto"), remote("AtaqueAlvo")
local resultRemote = remote("Resultado") -- avisa quem usou a skill se ela pegou alguem
local effectRemote = remote("Efeito") -- mostra aos outros jogadores o que alguem por perto fez
local dashRemote, weaponRemote = remote("Dash"), remote("Arma")
folder.Parent = ReplicatedStorage

-- Alvo caido ou voando nao colide com personagens: os corpos se enroscavam na queda.
local CHARACTER_GROUP, DOWN_GROUP = "Personagem", "AlvoCaido"
PhysicsService:RegisterCollisionGroup(CHARACTER_GROUP)
PhysicsService:RegisterCollisionGroup(DOWN_GROUP)
PhysicsService:CollisionGroupSetCollidable(CHARACTER_GROUP, DOWN_GROUP, false)

local function setGroup(model: Instance, group: string)
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.CollisionGroup = group
		end
	end
end

local function watchPlayer(player: Player)
	local function setup(character: Model)
		setGroup(character, CHARACTER_GROUP)
		character.DescendantAdded:Connect(function(part)
			if part:IsA("BasePart") then
				part.CollisionGroup = CHARACTER_GROUP
			end
		end)
	end
	player.CharacterAdded:Connect(setup)
	if player.Character then
		setup(player.Character)
	end
end
Players.PlayerAdded:Connect(watchPlayer)
for _, player in Players:GetPlayers() do
	watchPlayer(player)
end

-- Personagem vivo do jogador, ou nil.
local function living(player: Player?): (BasePart?, Humanoid?)
	local character = player and player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if humanoid and humanoid.Health > 0 and root and root:IsA("BasePart") then
		return root, humanoid
	end
	return nil, nil
end

local function flat(v: Vector3): Vector3
	return v * Vector3.new(1, 0, 1)
end

-- Quem usou ja ve o proprio efeito na hora; aqui vai para os outros que estao perto. O dano nao passa por aqui.
local SIGHT = 220
local function show(player: Player, kind: string, ...: any)
	local root = living(player)
	if not root then
		return
	end
	for _, other in Players:GetPlayers() do
		local body = other ~= player and other.Character and other.Character:FindFirstChild("HumanoidRootPart")
		if body and body:IsA("BasePart") and (body.Position - root.Position).Magnitude < SIGHT then
			effectRemote:FireClient(other, player.Character, kind, ...)
		end
	end
end

-- Alvos ---------------------------------------------------------------------

type Target = {
	model: Model,
	humanoid: Humanoid,
	root: BasePart,
	home: CFrame,
	push: LinearVelocity,
	align: AlignOrientation,
	pushToken: number,
	downUntil: number,
	stunUntil: number,
	lastHit: number,
	foe: Player?,
	attackToken: number, -- muda quando o ataque em andamento e cancelado
	attacking: boolean,
	armored: boolean,
	hitsTaken: number,
	nextAttack: number,
	step: number,
	returnStart: number?,
	release: (() -> ())?, -- acorrentado: solta
	tall: number, -- quanto o centro do corpo fica acima do de um boneco comum
	-- so nos inimigos da dungeon (ver CerebroInimigos)
	kind: any?,
	dead: boolean?,
	postura: number?,
	exposto: number?,
	fase: number?,
	usados: { [string]: number }?,
	lado: number?,
	fixo: boolean?,
}
local targets: { [Instance]: Target } = {}

local function addTarget(instance: Instance)
	if targets[instance] or not instance:IsA("Model") or not instance:IsDescendantOf(workspace) then
		return
	end
	local humanoid = instance:FindFirstChildOfClass("Humanoid")
	local root = instance:FindFirstChild("HumanoidRootPart")
	local attachment = root and root:FindFirstChild("RootAttachment")
	if not humanoid or not root or not root:IsA("BasePart") or not attachment then
		warn("Alvo sem Humanoid ou HumanoidRootPart:", instance:GetFullName())
		return
	end
	root:SetNetworkOwner(nil)
	humanoid:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
	humanoid:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
	humanoid.WalkSpeed = CHASE_SPEED

	local kind = Inimigos[instance:GetAttribute("Inimigo") or ""]
	local push = Instance.new("LinearVelocity")
	push.Attachment0 = attachment :: Attachment
	push.RelativeTo = Enum.ActuatorRelativeTo.World
	push.ForceLimitMode = Enum.ForceLimitMode.PerAxis
	local power = 60000 * (if kind and kind.chefe then (kind.escala or 1) ^ 3 else 1) -- um chefe pesa varias vezes mais: sem isso a investida e o salto saem a passo
	push.MaxAxesForce = Vector3.new(power, 0, power)
	push.Enabled = false
	push.Parent = root
	local align = Instance.new("AlignOrientation")
	align.Mode = Enum.OrientationAlignmentMode.OneAttachment
	align.Attachment0 = attachment :: Attachment
	align.MaxTorque, align.Responsiveness = 1e6, 40
	align.CFrame = root.CFrame.Rotation
	align.Parent = root

	if kind then
		humanoid.WalkSpeed = kind.velocidade
	end

	targets[instance] = {
		kind = kind,
		tall = 3 * (instance:GetScale() - 1),
		postura = 0,
		fase = 1,
		usados = {},
		lado = if math.random() < 0.5 then 1 else -1,
		fixo = instance:GetAttribute("Fixo") == true,
		model = instance,
		humanoid = humanoid,
		root = root,
		home = instance:GetPivot(),
		push = push,
		align = align,
		pushToken = 0,
		downUntil = 0,
		stunUntil = 0,
		lastHit = -math.huge,
		attackToken = 0,
		attacking = false,
		armored = false,
		hitsTaken = 0,
		nextAttack = if kind then os.clock() + 0.9 + math.random() else 0,
		step = 1,
	}
end

local function face(target: Target, direction: Vector3)
	if direction.Magnitude > 0.1 then
		target.align.CFrame = CFrame.lookAt(Vector3.zero, direction)
	end
end

local function knock(target: Target, direction: Vector3, push: Push)
	target.pushToken += 1
	local token = target.pushToken
	if push.subida > 0 then
		local v = target.root.AssemblyLinearVelocity
		target.humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
		target.root.AssemblyLinearVelocity = Vector3.new(v.X, push.subida, v.Z)
	end
	target.push.VectorVelocity = direction * push.empurrao
	target.push.Enabled = true
	TweenService:Create(target.push, TweenInfo.new(push.duracao, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		VectorVelocity = Vector3.zero,
	}):Play()
	task.wait(push.duracao)
	if target.pushToken == token then
		target.push.Enabled = false
	end
end

-- leve = fere sem atrapalhar quem levou: nao empurra, nao interrompe (o fogo que continua queimando)
local function strike(attacker: Player, direction: Vector3, target: Target, blow: Blow & { giro: boolean?, caido: number?, eco: boolean?, leve: boolean? })
	local now = os.clock()
	if now < target.downUntil or target.dead or target.model:GetAttribute("Dormindo") then
		return
	end
	local kind = target.kind
	local boss = kind ~= nil and kind.chefe == true
	local damage = math.round(blow.dano * (1 + ((attacker:GetAttribute("BonusDano") :: number?) or 0)) * (if now < (target.exposto or 0) then 1.5 else 1))
	local health = target.humanoid.Health - damage
	local defeated = health <= 0
	local launched = (defeated or blow.subida > 0) and not boss -- o chefe nao voa
	local resisted = boss or (target.armored or blow.leve == true) and not launched -- leva o dano, mas nao para o golpe que esta dando
	if (launched or boss and blow.subida > 0) and target.release then
		target.release() -- arrancado das correntes
	end
	target.humanoid.Health = math.max(1, health) -- o boneco nao morre: cai e volta
	target.lastHit, target.foe, target.returnStart = now, attacker, nil

	if not resisted then
		target.attackToken += 1
		target.attacking, target.armored = false, false
		target.hitsTaken += 1
		target.stunUntil = math.max(target.stunUntil, now + STUN)
		target.humanoid:Move(Vector3.zero)
		face(target, -direction)
	end
	if defeated and kind then
		target.dead, target.downUntil = true, math.huge
		target.attackToken += 1
		target.attacking = false
		target.push.Enabled = false
		target.humanoid:Move(Vector3.zero)
		target.model:SetAttribute("Derrotado", true)
		if boss then
			attackRemote:FireAllClients(target.model, kind.morte, true, 1)
		end
		task.spawn(Masmorra.morreu, target, attacker)
	elseif defeated then
		target.downUntil = now + DEFEAT_TIME + 2.1
		target.model:SetAttribute("Derrotado", true)
		task.delay(DEFEAT_TIME, function()
			target.humanoid.Health = target.humanoid.MaxHealth
			target.model:SetAttribute("Derrotado", false)
		end)
	elseif launched then
		target.downUntil = now + (blow.caido or DOWN_TIME)
	elseif boss and kind.postura and now >= (target.exposto or 0) then
		target.postura = (target.postura or 0) + damage
		target.model:SetAttribute("Postura", math.min(1, target.postura :: number / kind.postura))
		if target.postura :: number >= kind.postura then
			Masmorra.quebrar(target)
		end
	end
	if launched and not target.dead then
		target.hitsTaken, target.step = 0, 1
		target.nextAttack = target.downUntil + 0.4
		setGroup(target.model, DOWN_GROUP)
		task.delay(target.downUntil - now, function()
			if os.clock() >= target.downUntil - 0.05 then -- senao foi pego de novo no caminho
				setGroup(target.model, "Default")
			end
		end)
	end
	impactRemote:FireAllClients(target.model, {
		golpe = blow.golpe,
		reacao = if resisted then 0 elseif defeated then 4 else blow.reacao,
		dano = damage,
		pausa = blow.pausa,
		derrotado = defeated,
		giro = blow.giro,
		atacante = attacker,
		ponto = target.root.Position - direction * (0.8 + target.tall * 0.3) + Vector3.new(0, 0.4, 0),
	})
	if not resisted and not target.release then
		local push: Push = if defeated and blow.subida == 0 then DEFEAT else blow
		if kind and kind.peso then -- os grandes recuam menos
			push = { empurrao = push.empurrao * kind.peso, duracao = push.duracao, subida = push.subida * (0.5 + kind.peso / 2) }
		end
		task.spawn(knock, target, direction, push)
	end
	if not blow.eco then
		Poderes.acertou(attacker, target, damage)
	end
end

-- Alvos dentro da caixa.
local function targetsIn(cframe: CFrame, size: Vector3): { Target }
	local models = {}
	for model in targets do
		table.insert(models, model)
	end
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = models
	local seen: { [Target]: boolean }, list = {}, {}
	for _, part in workspace:GetPartBoundsInBox(cframe, size, params) do
		local model = part:FindFirstAncestorOfClass("Model")
		local target = model and targets[model]
		if target and not seen[target] then
			seen[target] = true
			table.insert(list, target)
		end
	end
	return list
end

-- Golpes do jogador ------------------------------------------------------------

local last: { [Player]: { index: number, time: number } } = {}
local skillReady: { [Player]: { [string]: number } } = {}
local protected: { [Player]: number } = {} -- ate quando o jogador nao leva dano

local Invocados = require(script.Parent:WaitForChild("Invocados") :: ModuleScript) :: any

local function bodies(): { Instance }
	local list: { Instance } = { workspace:FindFirstChild("Invocados") :: Instance }
	for model in targets do
		table.insert(list, model)
	end
	for _, player in Players:GetPlayers() do
		if player.Character then
			table.insert(list, player.Character)
		end
	end
	return list
end

Invocados.iniciar({ targets = targets, strike = strike, targetsIn = targetsIn, living = living, flat = flat, bodies = bodies })

local function aimed(root: BasePart, reach: number): Target?
	local part = Mira.alvo(root, reach)
	return if part then targets[part.Parent] else nil
end

-- As almas chegam uma a uma no alvo da mira.
local function sendSouls(player: Player, root: BasePart, skill: Skill, count: number)
	local best = aimed(root, SOUL_REACH)
	if not best then
		return
	end
	task.wait(SOUL_FIRST)
	for i = 1, count do
		task.wait(SOUL_STEP)
		if living(player) ~= root or not best.root.Parent then
			return
		end
		local away = flat(best.root.Position - root.Position)
		local blow: any = table.clone(skill :: any)
		blow.reacao = (i - 1) % 2 + 1
		if i == count and not best.release then -- quem esta travado continua preso
			blow.golpe, blow.dano, blow.subida, blow.empurrao, blow.duracao, blow.reacao = if skill.golpe == 17 then 18 else 20, 14, 46, 26, 0.5, 4
		end
		strike(player, if away.Magnitude > 0.5 then away.Unit else flat(root.CFrame.LookVector).Unit, best, blow)
	end
end

-- O raio corre pelo chao para onde o jogador olhava e para no primeiro alvo (ou numa parede).
-- Pega tambem quem esta no ar ou caido; so nao pega quem foi derrotado ou ja esta preso.
local function runRay(player: Player, root: BasePart, ray: Raio): Target?
	local look = flat(root.CFrame.LookVector).Unit
	local wanted = if ray.mira then aimed(root, ray.alcance) else nil
	if wanted then
		local way = flat(wanted.root.Position - root.Position)
		look = if way.Magnitude > 0.5 then way.Unit else look
	end
	local start = CFrame.lookAt(root.Position, root.Position + look)
	local params = RaycastParams.new()
	params.FilterType, params.FilterDescendantsInstances = Enum.RaycastFilterType.Exclude, bodies()
	local wall = workspace:Raycast(start.Position - Vector3.new(0, 1.5, 0), look * ray.alcance, params)
	local reach = if wall then wall.Distance else ray.alcance
	local travelled = 0
	while travelled < reach do
		local advance = math.min(ray.velocidade * RunService.Heartbeat:Wait(), reach - travelled)
		if living(player) ~= root then
			return nil
		end
		local box = start * CFrame.new(0, RAY_TALL / 2 - 3, -(travelled + advance / 2))
		local best: Target?, nearest = nil, math.huge
		for _, target in targetsIn(box, Vector3.new(ray.largura, RAY_TALL, advance + 2)) do
			local gap = (target.root.Position - root.Position).Magnitude
			if gap < nearest and not target.model:GetAttribute("Derrotado") and not target.model:GetAttribute("Preso") then
				best, nearest = target, gap
			end
		end
		if best then
			return best
		end
		travelled += advance
	end
	return nil
end

-- Acorrenta o alvo no chao por `duration`. Quem estava no ar e puxado para baixo; quem estava caido fica de pe.
-- Golpes comuns acertam sem empurrar; um golpe que lanca arrebenta as correntes. Atributo para os clientes: "Travado".
local function bind(target: Target, duration: number, kind: string?)
	if target.dead or target.model:GetAttribute("Dormindo") then
		return
	end
	if target.kind and target.kind.chefe then
		duration *= 0.5
	end
	if target.release then
		target.release()
	end
	local now = os.clock()
	target.attackToken += 1
	target.attacking, target.armored, target.hitsTaken = false, false, 0
	target.downUntil, target.stunUntil = 0, now + duration
	target.pushToken += 1
	target.push.Enabled = false
	target.humanoid:Move(Vector3.zero)
	target.humanoid:ChangeState(Enum.HumanoidStateType.Physics)
	target.root.AssemblyLinearVelocity = Vector3.zero
	setGroup(target.model, "Default")
	local params = RaycastParams.new()
	params.FilterType, params.FilterDescendantsInstances = Enum.RaycastFilterType.Exclude, bodies()
	local at = target.root.Position
	local ground = workspace:Raycast(at + Vector3.new(0, 1, 0), Vector3.new(0, -60, 0), params)
	local rope = Instance.new("AlignPosition")
	rope.Mode = Enum.PositionAlignmentMode.OneAttachment
	rope.Attachment0 = target.push.Attachment0
	rope.MaxForce, rope.MaxVelocity, rope.Responsiveness = 1e6, 55, 30
	local float = kind == "Bolha" or kind == "Mar" -- sobe devagar e fica boiando
	rope.Position = Vector3.new(at.X, if ground then ground.Position.Y + target.tall + (if float then 6.5 else 3) else at.Y, at.Z)
	if float then
		rope.MaxVelocity, rope.Responsiveness = 14, 8
	end
	rope.Parent = target.root
	target.model:SetAttribute("Travado", kind or true)
	local function release()
		target.release = nil
		rope:Destroy()
		target.model:SetAttribute("Travado", nil)
		target.humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
	end
	target.release = release
	task.delay(duration, function()
		if target.release == release then
			release()
			target.nextAttack = os.clock() + 0.5
		end
	end)
end

-- Prende os alvos onde eles estao; em LAUNCH_AT a descarga os joga para cima e a energia os segura no ar.
-- Atributos para os clientes: "Preso" = quem prendeu, "Erguido" = ja esta fora do chao.
-- Devolve a funcao que solta todos.
local function hold(player: Player, from: CFrame, list: { Target }, duration: number, stage: number?, route: Rota?): () -> ()
	local ropes: { AlignPosition } = {}
	local held = true
	local params = RaycastParams.new()
	params.FilterType, params.FilterDescendantsInstances = Enum.RaycastFilterType.Exclude, bodies()
	for i, target in list do
		local from = from + Vector3.new(0, target.tall, 0) -- os grandes ficam com os pes na mesma altura
		if target.release then
			target.release()
		end
		target.attackToken += 1
		target.attacking, target.armored = false, false
		target.downUntil = os.clock() + duration + 1
		target.pushToken += 1
		target.push.Enabled = false
		target.humanoid:Move(Vector3.zero)
		target.humanoid:ChangeState(Enum.HumanoidStateType.Physics)
		setGroup(target.model, DOWN_GROUP)
		face(target, -from.LookVector)
		local at = target.root.Position
		local rope = Instance.new("AlignPosition")
		rope.Mode = Enum.PositionAlignmentMode.OneAttachment
		rope.Attachment0 = target.push.Attachment0
		rope.MaxForce, rope.MaxVelocity, rope.Responsiveness = 1e6, 38, 16
		rope.Position = at
		rope.Parent = target.root
		ropes[i] = rope
		local airborne = workspace:Raycast(at, Vector3.new(0, -4.2 - target.tall, 0), params) == nil
		target.model:SetAttribute("Erguido", if airborne then true else nil)
		target.model:SetAttribute("Preso", player.UserId)
		-- varios alvos ficam lado a lado
		local side = if i == 1 then 0 else math.floor(i / 2) * 4.5 * (if i % 2 == 0 then 1 else -1)
		local away = math.clamp(-from:PointToObjectSpace(at).Z, HOLD_NEAR, HOLD_FAR)
		local spot = from * CFrame.new(side, 0, -away)
		if stage and route then
			task.spawn(function()
				local start = os.clock()
				for _, step in route do
					task.wait(math.max(0, step[1] - (os.clock() - start)))
					if not held then
						return
					end
					if step[2] > 0.3 then
						target.model:SetAttribute("Erguido", true)
					end
					if step[5] then
						target.model:SetAttribute("Pancada", step[5])
						task.delay(0.15, target.model.SetAttribute, target.model, "Pancada", nil)
					end
					rope.MaxVelocity, rope.Responsiveness = step[4], 25
					rope.Position = (from * CFrame.new(side, step[2], -step[3])).Position
				end
			end)
			continue
		elseif stage then -- Cortejo: puxado para dentro do caixao; com ele fechado, vai para onde sera cravado
			rope.Position = Vector3.new(at.X, from.Y, at.Z)
			task.delay(0.25, function()
				if held then
					target.model:SetAttribute("Erguido", true)
					task.wait(0.2)
					rope.MaxVelocity = 9
					rope.Position = Vector3.new(at.X, from.Y + 0.3, at.Z) + from.LookVector * 1.6
					task.wait(0.7)
					rope.MaxVelocity, rope.Responsiveness = 200, 60
					rope.Position = (from * CFrame.new(side, 0.3, -stage)).Position
				end
			end)
			continue
		end
		task.delay(LAUNCH_AT, function()
			if held then
				target.model:SetAttribute("Erguido", true)
				-- quem ja estava no ar sobe a partir dali
				rope.MaxVelocity, rope.Responsiveness = 62, 45
				rope.Position = spot.Position + Vector3.new(0, math.max(TOSS_HEIGHT, math.min(at.Y - from.Y + 5, 18)), 0)
				task.wait(TOSS_TIME)
				rope.MaxVelocity, rope.Responsiveness = 16, 8
				rope.Position = spot.Position + Vector3.new(0, HOLD_HEIGHT, 0)
			end
		end)
	end
	return function()
		held = false
		for i, target in list do
			ropes[i]:Destroy()
			target.model:SetAttribute("Preso", nil)
			target.model:SetAttribute("Erguido", nil)
			target.downUntil = 0
			target.humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
			setGroup(target.model, "Default")
		end
	end
end

local function weaponOf(player: Player): any
	local name = player.Character and player.Character:GetAttribute("Arma")
	return Armas[name or "Espada"]
end

strikeRemote.OnServerEvent:Connect(function(player: Player, index: unknown)
	local style = player.Character and player.Character:GetAttribute("Estilo") :: string?
	local blows = Armas.combo(weaponOf(player), style)
	if type(index) ~= "number" or not blows[index] then
		return
	end
	local blow = blows[index]
	local now = os.clock()
	local previous = last[player]
	local before = previous and blows[previous.index]
	if previous and now - previous.time < math.max(MIN_INTERVAL, if before then before.dura * 0.6 else 0) then
		return
	end
	-- o golpe forte so sai no fim de uma sequencia; um dash pode pular um golpe do meio
	local reached = if previous and now - previous.time < COMBO_WINDOW then previous.index else 0
	if index ~= 1 and (index <= reached or index > reached + 2) then
		return
	end
	local root = living(player)
	if not root then
		return
	end
	last[player] = { index = index, time = now }
	show(player, "golpe", index)
	local look = flat(root.CFrame.LookVector).Unit
	if blow.raio then
		-- o orbe persegue: chega depois do tempo de voo
		local target = aimed(root, blow.raio.alcance)
		if target then
			task.wait((target.root.Position - root.Position).Magnitude / blow.raio.velocidade)
			if living(player) == root and target.root.Parent then
				local away = flat(target.root.Position - root.Position)
				strike(player, if away.Magnitude > 0.5 then away.Unit else look, target, blow)
			end
		end
		return
	end
	local hidden = Armas.ESCONDIDAS[style or ""]
	if hidden then
		blow = table.clone(blow)
		blow.golpe = hidden.golpes[index] or blow.golpe
	end
	local full = blow.dano
	local size = blow.caixa or HITBOX_SIZE
	if hidden and hidden.poder and blow.caixa then
		size += Poderes.alcance(player, hidden.poder) -- a lamina quente vai mais longe
	end
	local offsetBox = if blow.emVolta then CFrame.identity elseif blow.caixa then CFrame.new(0, 0, -size.Z / 2) else HITBOX_OFFSET
	local push = blow.empurrao
	for _, target in targetsIn(root.CFrame * offsetBox, size) do
		-- empurra para onde o atacante olha, puxando um pouco para longe dele
		local offset = flat(target.root.Position - root.Position)
		local direction = if offset.Magnitude > 0.5 then look + offset.Unit * 0.6 else look
		if hidden and hidden.executa then -- o ultimo golpe pesa o dobro em quem ja esta quase no fim
			blow.dano = if index == #blows and target.humanoid.Health < target.humanoid.MaxHealth * hidden.executa then full * 2 else full
		end
		if blow.puxa then -- a lamina engancha: quem esta longe vem para perto
			blow.empurrao = if offset.Magnitude > 5.5 then -blow.puxa else push
		end
		if hidden and hidden.poder then
			Poderes.arma(player, hidden.poder, target, look, index == #blows)
		end
		strike(player, if direction.Magnitude > 0.1 then direction.Unit else look, target, blow)
		if hidden and hidden.congela and index == #blows and os.clock() >= target.downUntil then
			bind(target, hidden.congela, "Gelo")
		end
	end
end)

-- A abertura e, se ela pegar alguem, a cena inteira: descarga, subida, espera e golpe.
local function castRay(player: Player, root: BasePart, name: string, skill: Skill, ray: Raio, scene: number, hit: () -> ())
	show(player, "abertura", name)
	local first = runRay(player, root, ray)
	if living(player) ~= root then
		return
	end
	if not first then
		resultRemote:FireClient(player, name, false)
		show(player, "fim", name)
		return
	end
	hit()
	local start = os.clock()
	protected[player] = start + scene + 2.5
	local offset = flat(first.root.Position - root.Position)
	local look = if offset.Magnitude > 0.5 then offset.Unit else flat(root.CFrame.LookVector).Unit
	local from = CFrame.lookAt(root.Position, root.Position + look)
	-- quem estava colado no alvo vai junto
	local held = { first }
	for _, target in targetsIn(CFrame.new(first.root.Position), Vector3.new(9, 8, 9)) do
		if target ~= first and not target.model:GetAttribute("Derrotado") and not target.model:GetAttribute("Preso") then
			table.insert(held, target)
		end
	end
	resultRemote:FireClient(player, name, true, first.model)
	show(player, "fim", name)
	show(player, "carga", name, first.model)
	local release = hold(player, from, held, scene, skill.palco, skill.rota)
	while os.clock() - start < scene and living(player) == root do
		task.wait()
	end
	release()
	if living(player) ~= root then
		return -- morreu ou renasceu no meio: quem estava preso so cai
	end
	show(player, "solta", name)
	for _, target in held do
		strike(player, look, target, skill)
	end
	for _, target in targetsIn(from * CFrame.new(0, 0, -skill.caixa.Z / 2), skill.caixa) do
		strike(player, look, target, skill)
	end
end

skillRemote.OnServerEvent:Connect(function(player: Player, name: unknown)
	local skill = if type(name) == "string" then SKILLS[name] else nil
	local root = living(player)
	if not skill or not root or not table.find(Armas.habilidades(weaponOf(player), (player.Character :: Model):GetAttribute("Estilo")), name) then
		return
	end
	local now = os.clock()
	local ready = skillReady[player] or {}
	skillReady[player] = ready
	if now < (ready[name :: string] or 0) - 0.25 then -- folga para a variacao da rede
		return
	end
	local ray = skill.raio
	ready[name :: string] = now + (if ray then ray.erro else skill.recarga)
	local offset = if skill.emVolta then CFrame.identity else CFrame.new(0, 0, -(skill.distancia or skill.caixa.Z / 2))
	local start: CFrame? = nil
	local function aim(): (CFrame, Vector3)
		if skill.reto and start then
			return start, start.LookVector
		end
		local look = flat(root.CFrame.LookVector).Unit
		local now = CFrame.lookAt(root.Position, root.Position + look)
		start = now
		return now, look
	end
	local function hit()
		ready[name :: string] = os.clock() + skill.recarga
	end
	local scene = ray and ray.cena
	show(player, if scene then "prepara" else "carga", name)
	task.wait(skill.espera)
	if living(player) ~= root then
		return -- morreu ou renasceu durante a carga
	end
	if ray and scene then
		castRay(player, root, name :: string, skill, ray, scene, hit)
		return
	end
	show(player, "solta", name)
	if skill.invoca then
		local style = player:GetAttribute("Estilo") :: string?
		Invocados.invocar(player, skill.invocaEstilo and skill.invocaEstilo[style or ""] or skill.invoca)
		return
	end
	if skill.almas then
		sendSouls(player, root, skill, skill.almas)
		return
	end
	if ray then
		local target = runRay(player, root, ray)
		resultRemote:FireClient(player, name, target ~= nil)
		if target then
			hit()
			if skill.trava then
				target.model:SetAttribute("TravadoPor", (player.Character :: Model):GetAttribute("Estilo"))
				bind(target, skill.trava, skill.prende or (player.Character :: Model):GetAttribute("Estilo")) -- as correntes saem na cor da arma
			elseif skill.noAr then
				target.downUntil = 0
			end
			local away = flat(target.root.Position - root.Position)
			strike(player, if away.Magnitude > 0.5 then away.Unit else flat(root.CFrame.LookVector).Unit, target, skill)
		end
		return
	end
	local burst = skill.rajada
	if burst then
		local start = os.clock()
		local times = burst.tempos
		aim()
		for i = 1, burst.golpes do
			if times then
				task.wait(math.max(0, times[i] - (os.clock() - start)))
			end
			local from, look = aim()
			local blow = table.clone(burst.blow)
			blow.reacao = (i - 1) % 2 + 1
			local reached = if burst.corre then burst.corre * (os.clock() - start) else math.huge
			for _, target in targetsIn(from * offset, skill.caixa) do
				if flat(target.root.Position - from.Position).Magnitude < reached then
					strike(player, look, target, blow)
				end
			end
			task.wait(math.max(0, (if i == burst.golpes then burst.fim elseif times then 0 else i * burst.intervalo) - (os.clock() - start)))
			if living(player) ~= root then
				return
			end
		end
	end
	local from, look = aim()
	local locked = if skill.mira then aimed(root, skill.mira) else nil
	if skill.atraso then
		task.wait(skill.atraso)
	end
	local box = if locked and locked.root.Parent then CFrame.new(locked.root.Position) else from * offset
	for _, target in targetsIn(box, skill.caixa) do
		local away = flat(target.root.Position - root.Position)
		if away.Magnitude > (skill.redondo or math.huge) then
			continue
		end
		local standing = os.clock() >= target.downUntil
		local blow: Blow = skill
		if skill.executa and target.humanoid.Health < target.humanoid.MaxHealth * skill.executa then
			blow = table.clone(skill) :: any
			blow.dano *= 2
		end
		if skill.recolhe then
			blow = table.clone(blow) :: any
			blow.empurrao = -math.clamp((away.Magnitude - skill.recolhe) * 3 / blow.duracao, 0, 150) -- o empurrao anda v x duracao / 3
		end
		strike(player, if (skill.emVolta or locked or skill.recolhe) and away.Magnitude > 0.5 then away.Unit else look, target, blow)
		if skill.congela and standing and not target.model:GetAttribute("Derrotado") then
			bind(target, skill.congela, "Gelo")
		end
	end
end)

-- O dash atravessa golpes por um instante (DODGE). A arma guardada nao muda o combate: o servidor so repassa.
local dodging: { [Player]: number } = {}
local lastDash: { [Player]: number } = {}
dashRemote.OnServerEvent:Connect(function(player: Player, direction: unknown)
	local now = os.clock()
	if typeof(direction) ~= "Vector3" or direction ~= direction or now - (lastDash[player] or 0) < 0.3 then
		return
	end
	lastDash[player] = now
	Poderes.dash(player)
	if now > (dodging[player] or 0) + DODGE_REST - DODGE then
		dodging[player] = now + DODGE
	end
	local level = flat(direction)
	if level.Magnitude > 0.1 then
		show(player, "dash", level.Unit)
	end
end)

-- true/false = na mao ou guardada; um nome de Armas = troca de arma (continua como estava).
-- Pedir a arma que ja esta em uso passa para o proximo estilo liberado dela (lista `estilos` em Armas); wanted = um estilo certo.
weaponRemote.OnServerEvent:Connect(function(player: Player, drawn: unknown, wanted: unknown)
	local character = player.Character
	local arm, torso = character and character:FindFirstChild("Right Arm"), character and character:FindFirstChild("Torso")
	local grip, sheath = arm and arm:FindFirstChild("Punho"), torso and torso:FindFirstChild("Bainha")
	-- as juntas da segunda lamina; fora das adagas ficam sem peca
	local leftArm = character and character:FindFirstChild("Left Arm")
	local leftGrip, leftSheath = leftArm and leftArm:FindFirstChild("PunhoE") :: Motor6D?, torso and torso:FindFirstChild("BainhaE") :: Weld?
	if type(drawn) == "boolean" and grip and grip:IsA("Motor6D") and sheath and sheath:IsA("Weld") then
		grip.Enabled, sheath.Enabled = drawn, not drawn
		if leftGrip and leftSheath then
			leftGrip.Enabled, leftSheath.Enabled = drawn, not drawn
		end
	elseif type(drawn) == "string" and table.find(Armas.ORDEM, drawn) and character and grip and sheath then
		local old = character:FindFirstChild("Espada")
		local styles = Armas[drawn].estilos or { drawn }
		local chosen = (player:GetAttribute("Estilo" .. drawn) :: number?) or 1
		local asked = if type(wanted) == "string" then table.find(styles, wanted) else nil
		if asked then
			chosen = asked
		elseif character:GetAttribute("Arma") == drawn then
			chosen = chosen % #styles + 1
		end
		for _ = 1, #styles do -- pula as que a pessoa ainda nao achou
			if Armas.liberada(player, styles[chosen]) then
				break
			end
			chosen = chosen % #styles + 1
		end
		if character:GetAttribute("Estilo") == styles[chosen] and old then
			return
		end
		local source = ReplicatedStorage.ArmasModelos[styles[chosen]]
		source:SetAttribute("Pedida", true) -- as da colecao so sao feitas quando alguem as quer
		if not source:GetAttribute("Pronta") then
			-- primeiros segundos do servidor: as malhas ainda estao sendo feitas (RefazMalhas), e a copia sairia sem pedacos
			local ask = os.clock()
			character:SetAttribute("PedidoArma", ask)
			repeat
				task.wait(0.2)
			until source:GetAttribute("Pronta") or not character.Parent
			if not character.Parent or character:GetAttribute("PedidoArma") ~= ask then
				return
			end
			old = character:FindFirstChild("Espada")
		end
		player:SetAttribute("Estilo" .. drawn, chosen)
		player:SetAttribute("Estilo", styles[chosen])
		character:SetAttribute("Estilo", styles[chosen])
		local new = source:Clone()
		new.Name = "Espada" -- o nome que as animacoes movem
		new.Parent = character
		grip.Part1, sheath.Part1 = new, new
		sheath:SetAttribute("Base", new:GetAttribute("Bainha"))
		if leftGrip and leftSheath then
			local second = new:FindFirstChild("Esquerda")
			leftGrip.Part1, leftSheath.Part1 = second, second
			leftSheath:SetAttribute("Base", new:GetAttribute("BainhaE") or CFrame.identity)
		end
		Mochila.encostar(character)
		if old then
			old:Destroy()
		end
		last[player] = nil
		character:SetAttribute("Arma", drawn)
	end
end)

Players.PlayerRemoving:Connect(function(player)
	lastDash[player], dodging[player] = nil, nil
	last[player], skillReady[player], protected[player] = nil, nil, nil
end)

-- Fere um jogador, se ele nao estiver protegido. Devolve se pegou.
local function wound(player: Player, amount: number, blow: number, heavy: boolean, look: Vector3): boolean
	local root, humanoid = living(player)
	local now = os.clock()
	if not root or not humanoid or now <= (protected[player] or 0) or now <= (dodging[player] or 0) then
		return false
	end
	local damage = amount * (1 - math.min(0.6, (player:GetAttribute("BonusGuarda") :: number?) or 0))
	damage = math.ceil(Poderes.levou(player, if Invocados.guardado(player) then damage / 2 else damage, look))
	if damage <= 0 then -- a armadura segurou
		return false
	end
	humanoid.Health = math.max(0, humanoid.Health - damage)
	impactRemote:FireAllClients(player.Character, {
		golpe = blow,
		reacao = 0,
		dano = damage,
		pausa = 0,
		derrotado = humanoid.Health <= 0,
		forte = heavy,
		direcao = look,
		ponto = root.Position - look * 0.8 + Vector3.new(0, 0.5, 0),
	})
	return true
end

-- Dungeon -----------------------------------------------------------------------

Mochila.iniciar(folder)
Poderes.iniciar({
	strike = strike, targetsIn = targetsIn, living = living, bind = bind,
	protege = function(player: Player, time: number)
		protected[player] = math.max(protected[player] or 0, os.clock() + time)
	end,
}, remote("Poder"))
Masmorra.iniciar({
	targets = targets, living = living, bodies = bodies, knock = knock, ferir = wound, attackRemote = attackRemote, evento = remote("Masmorra"),
	-- derruba de vez, sem ninguem ter batido
	derrubar = function(model: Model)
		local target = targets[model]
		if target and not target.dead then
			target.dead, target.downUntil = true, math.huge
			target.attackToken += 1
			target.humanoid:Move(Vector3.zero)
			model:SetAttribute("Derrotado", true)
			impactRemote:FireAllClients(model, { golpe = 9, reacao = 4, dano = 0, pausa = 0.05, derrotado = true, ponto = target.root.Position })
			task.spawn(knock, target, -target.root.CFrame.LookVector, DEFEAT)
			task.delay(2.6, model.Destroy, model)
		end
	end,
})

-- O boneco revida ---------------------------------------------------------------

local function hurtPlayers(target: Target, attack: Attack)
	local characters = {}
	for _, player in Players:GetPlayers() do
		if living(player) then
			table.insert(characters, player.Character :: Model)
		end
	end
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = characters
	local box = target.root.CFrame * CFrame.new(0, 0, -attack.caixa.Z / 2)
	local seen: { [Player]: boolean } = {}
	for _, part in workspace:GetPartBoundsInBox(box, attack.caixa, params) do
		local player = nil
		for _, candidate in Players:GetPlayers() do
			-- a espada nao conta como corpo
			if candidate.Character and part.Parent == candidate.Character and part.Name ~= "Espada" then
				player = candidate
			end
		end
		if player and not seen[player] then
			seen[player] = true
			wound(player, attack.dano, attack.golpe, attack.forte, flat(target.root.CFrame.LookVector).Unit)
		end
	end
end

local function attackFoe(target: Target, foe: BasePart, name: string, armored: boolean)
	local attack = ATTACKS[name]
	target.attackToken += 1
	local token = target.attackToken
	target.attacking, target.armored, target.hitsTaken = true, armored, 0
	target.humanoid:Move(Vector3.zero)
	attackRemote:FireAllClients(target.model, name, armored)
	local start = os.clock()
	while os.clock() - start < attack.acerto do
		-- mira ate pouco antes do golpe: depois disso um dash para o lado escapa
		if os.clock() - start < attack.acerto - 0.16 then
			face(target, flat(foe.Position - target.root.Position))
		end
		RunService.Heartbeat:Wait()
		if target.attackToken ~= token then
			return
		end
	end
	local gap = flat(foe.Position - target.root.Position).Magnitude
	if gap > 3.4 then
		local look = flat(target.root.CFrame.LookVector).Unit
		task.spawn(knock, target, look, { empurrao = attack.empurrao, duracao = 0.18, subida = 0 })
	end
	hurtPlayers(target, attack)
	task.wait(attack.duracao - attack.acerto)
	if target.attackToken == token then
		target.attacking, target.armored = false, false
		target.nextAttack = os.clock() + attack.descanso
	end
end

local function goHome(target: Target, now: number)
	local offset = flat(target.home.Position - target.root.Position)
	if offset.Magnitude < 1 then
		target.humanoid:Move(Vector3.zero)
		target.align.CFrame = target.home.Rotation
		target.returnStart = nil
		return
	end
	local started = target.returnStart or now
	target.returnStart = started
	if now - started > 12 then -- preso no caminho
		target.root.AssemblyLinearVelocity = Vector3.zero
		target.model:PivotTo(target.home)
	else
		face(target, offset)
		target.humanoid:MoveTo(target.home.Position)
	end
end

local function think(target: Target, now: number)
	if target.attacking or now < target.downUntil or now < target.stunUntil then
		return
	end
	local foe = living(target.foe)
	if not foe or now - target.lastHit > GIVE_UP_TIME or (foe.Position - target.home.Position).Magnitude > GIVE_UP_DISTANCE then
		target.foe, target.hitsTaken, target.step = nil, 0, 1
		if now - target.lastHit > RESET_TIME then
			target.humanoid.Health = target.humanoid.MaxHealth
			goHome(target, now)
		else
			target.humanoid:Move(Vector3.zero)
		end
		return
	end
	local offset = flat(foe.Position - target.root.Position)
	face(target, offset)
	if offset.Magnitude > REACH then
		target.humanoid:MoveTo(foe.Position - offset.Unit * (REACH - 1.2))
		return
	end
	target.humanoid:Move(Vector3.zero)
	if target.hitsTaken >= PATIENCE then
		target.step = 1
		task.spawn(attackFoe, target, foe, "BonecoForte", true)
	elseif now >= target.nextAttack then
		local name = ORDER[target.step]
		target.step = target.step % #ORDER + 1
		task.spawn(attackFoe, target, foe, name, false)
	end
end

CollectionService:GetInstanceAddedSignal("Alvo"):Connect(addTarget)
CollectionService:GetInstanceRemovedSignal("Alvo"):Connect(function(instance)
	local target = targets[instance]
	if target then
		target.attackToken += 1
		targets[instance] = nil
	end
end)
for _, instance in CollectionService:GetTagged("Alvo") do
	addTarget(instance)
end

while true do
	task.wait(0.1)
	local now = os.clock()
	for _, target in targets do
		if target.kind then
			Masmorra.pensar(target, now)
		else
			think(target, now)
		end
	end
end
