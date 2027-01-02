--!strict
-- As skills: tempos, sons e efeitos. Movimento usa para quem aperta o botao; Vizinhos, para quem esta vendo.
-- carga e recarga iguais as de SKILLS em Combate; volta = tempo parado depois de soltar.
-- carregar devolve a funcao que interrompe o efeito.
-- erro = recarga quando a skill precisa acertar e nao pega ninguem (quem diz se pegou e o servidor).
-- abertura = golpe que precisa acertar: so se pegar alguem vem o resto, como cena (a camera sai do jogador e ele fica
-- parado ate ela acabar). solta = quando o raio sai.
-- marcas = o que acontece no caminho: instante desde o comeco, som, se sai do alvo, se treme, se pisca em preto e branco e se quem usa
-- da um passo a frente (avanca = velocidade e duracao).
-- impulso = velocidade e duracao do empurrao ao soltar (positivo = para a frente). quadro = escurece e pisca ao soltar.
-- Destino: ReplicatedStorage.VFX

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Sons = require(ReplicatedStorage:WaitForChild("Sons") :: ModuleScript) :: any
local function load(name: string): any
	return require(script.Parent:WaitForChild(name) :: ModuleScript) :: any
end
local Eclipse, Vortice, Ruina = load("EfeitosEclipse"), load("EfeitosVortice"), load("EfeitosRuina")
local Selo, Laminas = load("EfeitosSelo"), load("EfeitosLaminas")
local Ataques, Cova, Ceu, Planetas = load("EfeitosArmas"), load("EfeitosCova"), load("EfeitosCeu"), load("EfeitosPlanetas")
local Falcao, Montanha, Adagas, Fenix = load("EfeitosFalcao"), load("EfeitosMontanha"), load("EfeitosAdagas"), load("EfeitosFenix")
local Sentenca, Costura, Lua, Tambor, Tubarao = load("EfeitosSentenca"), load("EfeitosCostura"), load("EfeitosLua"), load("EfeitosTambor"), load("EfeitosTubarao")
local Astral = load("EfeitosAstral")
local Fogareu, Dia = load("EfeitosFogareu"), load("EfeitosDia")
local Lanterna = load("EfeitosLanterna")
local Geada, Foice, Tesoura, Trovao, Tridente = load("EfeitosGeada"), load("EfeitosFoice"), load("EfeitosTesoura"), load("EfeitosTrovao"), load("EfeitosTridente")
-- uma habilidade da lanca que o tridente faz com agua
local function wet(dry: (BasePart) -> (), own: (BasePart) -> ()): (BasePart) -> ()
	return function(root)
		local style = root.Parent and root.Parent:GetAttribute("Estilo")
		local act = if style == "MareAlta" then own else dry
		act(root)
	end
end

export type Opening = { solta: number, volta: number, somCarga: string, somSolta: string, lancar: (BasePart) -> (() -> ()) }
export type Mark = { em: number, som: string, noAlvo: boolean?, tremor: number?, quadro: boolean?, avanca: { number }? }
export type Skill = {
	carga: number, volta: number, recarga: number, erro: number?, somCarga: string, somSolta: string,
	carregar: (Model, number, BasePart?) -> (() -> ()), soltar: (BasePart) -> (),
	abertura: Opening?, marcas: { Mark }?, impulso: { number }?, quadro: boolean?, tremor: number?,
}

local Habilidades: { [string]: Skill } = {
	-- acorrenta: o alvo fica travado e da tempo de mirar as outras
	Selo = {
		carga = 0.35, volta = 0.35, recarga = 12, erro = 5, somCarga = "cargaSelo", somSolta = "selo", tremor = 0.5,
		carregar = Selo.carga,
		soltar = Selo.corrente,
	},
	Vortice = {
		carga = 0.6, volta = 0.45, recarga = 10, somCarga = "cargaVortice", somSolta = "vortice", quadro = true,
		carregar = Vortice.carga,
		soltar = Vortice.explosao,
	},
	Eclipse = {
		carga = 0.8, volta = 0.5, recarga = 8, somCarga = "carga", somSolta = "feixe", quadro = true, impulso = { -12, 0.2 },
		carregar = Eclipse.carga,
		soltar = Eclipse.feixe,
	},
	Laminas = {
		carga = 0.28, volta = 1.05, recarga = 9, somCarga = "cargaLaminas", somSolta = "laminas", impulso = { 20, 0.14 }, tremor = 0.6,
		carregar = Laminas.carga,
		soltar = Laminas.rajada,
		marcas = { { em = 1.02, som = "laminasFim", tremor = 1.8, quadro = true } },
	},
	-- lanca: atravessa tudo numa linha
	Perfurar = {
		carga = 0.48, volta = 0.45, recarga = 7, somCarga = "cargaVento", somSolta = "laminasFim", quadro = true, impulso = { 34, 0.14 },
		carregar = Ataques.carga("lamina", 4),
		soltar = wet(Ataques.perfurar, Tridente.perfurar),
	},
	-- lanca: coluna de vento; prega a sombra por 3 s; oito linhas que acertam juntas; e a final
	Helice = {
		carga = 0.5, volta = 0.65, recarga = 10, somCarga = "cargaVento", somSolta = "furacao", tremor = 1.2,
		carregar = Ataques.carga("lamina", 4),
		soltar = wet(Falcao.helice, Tridente.tromba),
	},
	Cravar = {
		carga = 0.35, volta = 0.35, recarga = 12, erro = 5, somCarga = "cargaVento", somSolta = "estocada", tremor = 0.5,
		carregar = Ataques.carga("lamina", 4),
		soltar = Falcao.cravar,
	},
	MilAgulhas = {
		carga = 0.95, volta = 0.45, recarga = 9, somCarga = "cargaVento", somSolta = "agulhas", quadro = true, tremor = 1.4,
		carregar = Falcao.agulhasCarga,
		soltar = Falcao.agulhas,
		marcas = { { em = 0.2, som = "estocada" }, { em = 0.4, som = "estocada" }, { em = 0.6, som = "estocada" }, { em = 0.8, som = "estocada" }, { em = 1.25, som = "laminasFim" } },
	},
	QuedaDoFalcao = {
		carga = 4.25, volta = 1.7, recarga = 20, erro = 5, somCarga = "estocada", somSolta = "ruina", quadro = true, tremor = 3.4,
		abertura = {
			solta = 0.34, volta = 0.35, somCarga = "cargaVento", somSolta = "estocada",
			lancar = Falcao.lancar,
		},
		marcas = {
			{ em = 0.62, som = "dash" },
			{ em = 0.9, som = "furacao", tremor = 1 },
			{ em = 1.7, som = "falcao" },
			{ em = 2.35, som = "cargaLaminas" },
			{ em = 3.6, som = "laminaCresce" },
		},
		carregar = Falcao.queda,
		soltar = Falcao.bater,
	},
	-- machado: salta e racha o chao em volta
	Terremoto = {
		carga = 0.62, volta = 0.6, recarga = 9, somCarga = "cargaSol", somSolta = "terremoto", quadro = true, tremor = 3,
		carregar = Ataques.carga("selo", 2.2),
		soltar = Ataques.terremoto,
	},
	-- machado: arranca um bloco e o atira; lajes prendem as pernas por 3 s; cinco giros que esquentam; e a final
	Arranque = {
		carga = 0.62, volta = 0.5, recarga = 8, somCarga = "cargaSol", somSolta = "terremoto", tremor = 1.8,
		carregar = Montanha.alavanca,
		soltar = Montanha.bloco,
		marcas = { { em = 0.2, som = "batida", tremor = 1.2 } },
	},
	Mordaca = {
		carga = 0.35, volta = 0.35, recarga = 12, erro = 5, somCarga = "cargaSol", somSolta = "terremoto", tremor = 1.2,
		carregar = Ataques.carga("selo", 2.4),
		soltar = Montanha.pisada,
	},
	Moinho = {
		carga = 0.35, volta = 1.3, recarga = 9, somCarga = "cargaSol", somSolta = "machado", impulso = { 24, 0.14 }, tremor = 0.5,
		carregar = Ataques.carga("selo", 2.4),
		soltar = Montanha.moinho,
		marcas = {
			{ em = 0.72, som = "machado" }, { em = 0.94, som = "machado" }, { em = 1.11, som = "machado" },
			{ em = 1.3, som = "terremoto", tremor = 2, quadro = true },
		},
	},
	JuizoDaMontanha = {
		carga = 9.1, volta = 1.5, recarga = 20, erro = 5, somCarga = "terremoto", somSolta = "solExplode", tremor = 4.4,
		abertura = {
			solta = 0.34, volta = 0.35, somCarga = "cargaSol", somSolta = "terremoto",
			lancar = Montanha.fenda,
		},
		marcas = {
			{ em = 0.48, som = "caixaoFecha", noAlvo = true, tremor = 1.6 },
			{ em = 0.95, som = "terremoto", tremor = 2 },
			{ em = 1.8, som = "machadoArrasta" },
			{ em = 2.13, som = "passoMontanha", tremor = 0.9 }, { em = 2.69, som = "passoMontanha", tremor = 0.9 }, { em = 3.24, som = "passoMontanha", tremor = 1 }, { em = 3.79, som = "passoMontanha", tremor = 1.2 },
			{ em = 4.1, som = "solNasce", tremor = 0.8 },
			{ em = 6.2, som = "solDesce", tremor = 1.4 },
			{ em = 7.71, som = "solEncosta", noAlvo = true, tremor = 3 },
			{ em = 8.47, som = "machado", tremor = 1 },
		},
		carregar = Montanha.juizo,
		soltar = Montanha.partir,
	},
	-- Atropos, a tesoura: o pontilhado que a tesoura gigante corta; a teia que puxa todos para o no; a linha que enrola por 3 s; as
	-- tesouradas em sequencia; e a final
	LinhaDeCorte = {
		carga = 0.6, volta = 0.6, recarga = 8, somCarga = "abreTesoura", somSolta = "linhaCorta", tremor = 1.2,
		carregar = Costura.linhaCarga,
		soltar = Costura.linha,
		marcas = { { em = 1.02, som = "tesouraForte", tremor = 2.4, quadro = true } },
	},
	PontoCruz = {
		carga = 0.6, volta = 0.65, recarga = 12, somCarga = "tece", somSolta = "pontoCruz", tremor = 1, 
		carregar = Costura.cruzCarga,
		soltar = Costura.cruz,
		marcas = { { em = 0.72, som = "tesouraForte", tremor = 3, quadro = true } },
	},
	Casulo = {
		carga = 0.35, volta = 0.4, recarga = 12, erro = 5, somCarga = "abreTesoura", somSolta = "agulha", tremor = 0.5,
		carregar = Costura.junta,
		soltar = Costura.agulha,
	},
	Retalhos = {
		carga = 0.3, volta = 1, recarga = 10, somCarga = "abreTesoura", somSolta = "retalhos", impulso = { 16, 0.12 }, tremor = 0.5,
		carregar = Costura.junta,
		soltar = Costura.retalhos,
		marcas = {
			{ em = 0.5, som = "tesoura", tremor = 0.5, avanca = { 14, 0.1 } },
			{ em = 0.64, som = "tesoura", tremor = 0.5, avanca = { 14, 0.1 } },
			{ em = 0.78, som = "tesoura", tremor = 0.6, avanca = { 14, 0.1 } },
			{ em = 1.02, som = "costura", avanca = { 30, 0.14 } },
			{ em = 1.12, som = "tesouraForte", tremor = 2.8, quadro = true },
		},
	},
	UltimoFio = {
		carga = 5, volta = 1.5, recarga = 20, erro = 5, somCarga = "trava", somSolta = "estilhaca", tremor = 3.4,
		abertura = {
			solta = 0.34, volta = 0.35, somCarga = "abreTesoura", somSolta = "agulha",
			lancar = Tesoura.lancar,
		},
		marcas = {
			{ em = 0.34, som = "puxaFio", noAlvo = true, tremor = 0.5 },
			{ em = 1.08, som = "costura", tremor = 0.7 }, { em = 1.42, som = "costura", tremor = 0.7 }, { em = 1.72, som = "costura", tremor = 0.8 },
			{ em = 1.98, som = "costura", tremor = 0.8 }, { em = 2.22, som = "tesoura", tremor = 1 },
			{ em = 2.76, som = "cargaAlma" },
			{ em = 3.1, som = "abreTesoura", tremor = 0.5 },
			{ em = 4.34, som = "tesouraGigante", tremor = 2.6, quadro = true },
			{ em = 4.9, som = "aviso" },
		},
		carregar = Tesoura.destino,
		soltar = Tesoura.cortar,
	},
	-- Mare Alta, o tridente: a agua que se fecha em volta do alvo e o deixa boiando 3 s; tres barbatanas que cortam e o tubarao que salta de baixo
	FundoDoMar = {
		carga = 0.35, volta = 0.4, recarga = 12, erro = 5, somCarga = "tridenteCarga", somSolta = "fundoSolta", tremor = 0.6,
		carregar = Tubarao.junta,
		soltar = Tubarao.lanca,
	},
	Tubarao = {
		carga = 0.3, volta = 1.6, recarga = 10, somCarga = "tridenteCarga", somSolta = "tridenteVolta", tremor = 0.6,
		carregar = Tubarao.junta,
		soltar = Tubarao.tubarao,
		marcas = {
			{ em = 0.4, som = "barbatana1", tremor = 0.8 }, { em = 0.66, som = "barbatana2", tremor = 0.9 }, { em = 0.92, som = "barbatana3", tremor = 1 },
			{ em = 0.98, som = "tubaraoVem" },
			{ em = 1.44, som = "tubaraoMorde", tremor = 3.4, quadro = true },
		},
	},
	-- Trovoada, o martelo: o tambor gigante cuja onda corre pelo chao; o martelo cravado que chama raios em roda; quatro tambores que prendem
	-- por 3 s; tres batidas que acendem tambores e a quarta que descarrega todos
	Ribombo = {
		carga = 0.5, volta = 0.7, recarga = 8, somCarga = "marteloRonca", somSolta = "ribombo", quadro = true, tremor = 2.4,
		carregar = Tambor.ribomboCarga,
		soltar = Tambor.ribombo,
	},
	ParaRaios = {
		carga = 0.6, volta = 0.8, recarga = 12, somCarga = "paraRaiosCarga", somSolta = "paraRaios", quadro = true, tremor = 3.4,
		carregar = Tambor.raiosCarga,
		soltar = Tambor.raios,
	},
	Gaiola = {
		carga = 0.35, volta = 0.4, recarga = 12, erro = 5, somCarga = "marteloRonca", somSolta = "gaiolaCorre", tremor = 1,
		carregar = Tambor.junta,
		soltar = Tambor.busca,
	},
	Rufar = {
		carga = 0.3, volta = 1.4, recarga = 10, somCarga = "marteloRonca", somSolta = "martelo", impulso = { 18, 0.13 }, tremor = 0.6,
		carregar = Tambor.junta,
		soltar = Tambor.rufar,
		marcas = {
			{ em = 0.37, som = "batidaTrovao1", tremor = 1 },
			{ em = 0.5, som = "martelo", avanca = { 18, 0.13 } }, { em = 0.61, som = "batidaTrovao2", tremor = 1.2 },
			{ em = 0.74, som = "martelo", avanca = { 18, 0.13 } }, { em = 0.85, som = "batidaTrovao3", tremor = 1.5 },
			{ em = 1.06, som = "martelo", avanca = { 20, 0.2 } },
			{ em = 1.3, som = "rufarFim", tremor = 3.4, quadro = true },
		},
	},
	-- a final
	BigornaDoCeu = {
		carga = 5, volta = 1.5, recarga = 20, erro = 5, somCarga = "trava", somSolta = "bigornaParte", tremor = 4,
		abertura = {
			solta = 0.34, volta = 0.35, somCarga = "martelo", somSolta = "marteloTrovao",
			lancar = Trovao.lancar,
		},
		marcas = {
			{ em = 0.12, som = "bigornaSobe", noAlvo = true, tremor = 1.6 },
			{ em = 0.7, som = "nuvemForma" },
			{ em = 1.2, som = "martelo" }, { em = 1.34, som = "batidaTrovao1", tremor = 1.5 },
			{ em = 1.68, som = "martelo" }, { em = 1.79, som = "batidaTrovao2", tremor = 1.7 },
			{ em = 2.12, som = "martelo" }, { em = 2.24, som = "batidaTrovao3", tremor = 2.2 },
			{ em = 2.74, som = "furacao", tremor = 1 },
			{ em = 3.5, som = "raioNoMartelo", tremor = 1.6 },
			{ em = 4.4, som = "bigornaBate", tremor = 3, quadro = true },
			{ em = 4.8, som = "marteloFrente" },
		},
		carregar = Trovao.tempestade,
		soltar = Trovao.partir,
	},
	-- Fogareu, o espadao de brasa: a ponta riscada no chao como um fosforo e a linha que explode; a espada que vira o meio de uma fogueira;
	-- o carvao que fecha um cesto de ferro em volta do alvo por 3 s; tres voltas de roda de fogos e o salto
	Rastilho = {
		carga = 0.5, volta = 0.85, recarga = 8, somCarga = "riscaFosforo", somSolta = "rastilhoCorre", tremor = 1,
		carregar = Fogareu.risca,
		soltar = Fogareu.rastilho,
	},
	Fogueira = {
		carga = 0.6, volta = 1.2, recarga = 12, somCarga = "fogueiraCarga", somSolta = "fogueira", quadro = true, tremor = 3.4,
		carregar = Fogareu.fogueiraCarga,
		soltar = Fogareu.fogueira,
	},
	Braseiro = {
		carga = 0.35, volta = 0.45, recarga = 12, erro = 5, somCarga = "brasaJunta", somSolta = "braseiroLanca", tremor = 1,
		carregar = Fogareu.junta,
		soltar = Fogareu.arremessa,
	},
	Girandola = {
		carga = 0.3, volta = 1.65, recarga = 10, somCarga = "brasaJunta", somSolta = "girandola1", tremor = 0.6,
		carregar = Fogareu.junta,
		soltar = Fogareu.girandola,
		marcas = {
			{ em = 0.36, som = "brasaJunta", avanca = { 16, 0.24 } },
			{ em = 0.64, som = "girandola2", tremor = 0.8, avanca = { 18, 0.22 } },
			{ em = 0.92, som = "girandola3", tremor = 1, avanca = { 18, 0.18 } },
			{ em = 1.44, som = "girandolaFim", tremor = 3.4, quadro = true },
		},
	},
	-- a final
	DiaEmChamas = {
		carga = 5, volta = 1.8, recarga = 20, erro = 5, somCarga = "diaPrende", somSolta = "diaCorta", tremor = 4,
		abertura = {
			solta = 0.34, volta = 0.35, somCarga = "fogareu", somSolta = "diaCorre",
			lancar = Dia.lancar,
		},
		marcas = {
			{ em = 0.78, som = "diaLamina" },
			{ em = 1.12, som = "fogareu" },
			{ em = 1.4, som = "diaCrava", tremor = 2 },
			{ em = 1.58, som = "diaCirculo", tremor = 0.8 },
			{ em = 2.5, som = "diaPuxa", tremor = 0.6 },
			{ em = 3.55, som = "diaArranca", tremor = 1.8, quadro = true },
			{ em = 3.74, som = "diaSobe", tremor = 1.2 },
			{ em = 5, som = "diaFenda", quadro = true },
		},
		carregar = Dia.emChamas,
		soltar = Dia.corta,
	},
	-- Mare Alta, o tridente: a final
	Redemoinho = {
		carga = 5, volta = 1.5, recarga = 20, erro = 5, somCarga = "marAbre", somSolta = "marQuebra", tremor = 4,
		abertura = {
			solta = 0.34, volta = 0.35, somCarga = "tridenteCarga", somSolta = "marBate",
			lancar = Tridente.lancar,
		},
		marcas = {
			{ em = 0.95, som = "marPuxa", noAlvo = true, tremor = 0.8 },
			{ em = 1.3, som = "marErgue", tremor = 1.8 },
			{ em = 2.2, som = "tridente" },
			{ em = 2.4, som = "marCorre" },
			{ em = 2.95, som = "tridenteVolta" },
			{ em = 3.62, som = "marCala" },
			{ em = 4.18, som = "tridenteEstoca" },
			{ em = 4.4, som = "marCrava", tremor = 3, quadro = true },
			{ em = 4.52, som = "marFecha", tremor = 1.2 },
		},
		carregar = Tridente.mar,
		soltar = Tridente.fechar,
	},
	-- Minguante, a foice: a final
	-- as outras: a foice arremessada que volta trazendo o alvo; a noite no chao e a volta inteira; a lua que prende por 3 s; tres ceifas
	-- que crescem e a lamina enorme que cai
	Crescente = {
		carga = 0.5, volta = 1.1, recarga = 8, somCarga = "foiceArrasta", somSolta = "crescente", tremor = 1.4,
		carregar = Lua.junta,
		soltar = Lua.crescente,
		marcas = { { em = 1.08, som = "foice", tremor = 1.6, quadro = true }, { em = 1.3, som = "crescentePega", tremor = 0.8 } },
	},
	LuaNova = {
		carga = 0.6, volta = 0.9, recarga = 12, somCarga = "luaNovaCarga", somSolta = "luaNova", quadro = true, tremor = 3,
		carregar = Lua.novaCarga,
		soltar = Lua.nova,
	},
	Luar = {
		carga = 0.35, volta = 0.4, recarga = 12, erro = 5, somCarga = "foiceArrasta", somSolta = "foice", tremor = 0.6,
		carregar = Lua.junta,
		soltar = Lua.busca,
	},
	QuatroFases = {
		carga = 0.3, volta = 1.4, recarga = 10, somCarga = "foiceArrasta", somSolta = "foice", impulso = { 18, 0.13 }, tremor = 0.8,
		carregar = Lua.junta,
		soltar = Lua.fases,
		marcas = {
			{ em = 0.34, som = "lua1" },
			{ em = 0.58, som = "foice", tremor = 1, avanca = { 20, 0.13 } }, { em = 0.62, som = "lua2" },
			{ em = 0.84, som = "foiceVolta", tremor = 1.2, avanca = { 20, 0.13 } }, { em = 0.88, som = "lua3" },
			{ em = 1.14, som = "foice", avanca = { 22, 0.2 } },
			{ em = 1.36, som = "fasesFim", tremor = 3.2, quadro = true },
		},
	},
	NoiteCheia = {
		carga = 5, volta = 1.5, recarga = 20, erro = 5, somCarga = "trava", somSolta = "luaParte", tremor = 3.6,
		abertura = {
			solta = 0.34, volta = 0.35, somCarga = "foiceArrasta", somSolta = "foiceCrava",
			lancar = Foice.lancar,
		},
		marcas = {
			{ em = 0.5, som = "cargaAlma" },
			{ em = 1.32, som = "foice", tremor = 0.8 }, { em = 1.36, som = "lua1" }, { em = 1.67, som = "foice", tremor = 0.9 }, { em = 1.71, som = "lua2" },
			{ em = 2.02, som = "foice", tremor = 1 }, { em = 2.06, som = "lua3" }, { em = 2.37, som = "foiceVolta", tremor = 1.4 },
			{ em = 2.76, som = "furacao", tremor = 1 },
			{ em = 3, som = "luaNasce" },
			{ em = 4.1, som = "foiceVolta" },
			{ em = 4.38, som = "luaCheia", tremor = 2.6, quadro = true },
			{ em = 4.86, som = "aviso" },
		},
		carregar = Foice.noite,
		soltar = Foice.partir,
	},
	-- adagas: X que voa; anel de facas; facas com fios prendem por 3 s; clones cruzam o alvo; e a final
	CruzRubra = {
		carga = 0.45, volta = 0.45, recarga = 7, somCarga = "cargaFaca", somSolta = "laminasFim", quadro = true, tremor = 1.8,
		carregar = Adagas.carga,
		soltar = Adagas.cruz,
	},
	RodaDeFacas = {
		carga = 0.5, volta = 0.6, recarga = 10, somCarga = "cargaFaca", somSolta = "laminas", tremor = 1.8,
		carregar = Adagas.erguer,
		soltar = Adagas.roda,
	},
	Alfinetar = {
		carga = 0.35, volta = 0.35, recarga = 12, erro = 5, somCarga = "cargaFaca", somSolta = "corteFacaForte", tremor = 0.7,
		carregar = Adagas.carga,
		soltar = Adagas.alfinetar,
	},
	DancaDasSombras = {
		carga = 0.3, volta = 1.4, recarga = 9, somCarga = "dash", somSolta = "laminas", tremor = 0.5,
		carregar = Adagas.carga,
		soltar = Adagas.danca,
		marcas = { { em = 0.95, som = "estocada" }, { em = 1.35, som = "laminasFim", tremor = 1.6, quadro = true } },
	},
	SeteSombras = {
		carga = 4.5, volta = 1.7, recarga = 20, erro = 5, somCarga = "estocada", somSolta = "sombraEstoura", tremor = 3.2,
		abertura = {
			solta = 0.34, volta = 0.35, somCarga = "cargaFaca", somSolta = "corteFacaForte",
			lancar = Adagas.lancar,
		},
		marcas = {
			{ em = 0.3, som = "sombraSome" },
			{ em = 0.9, som = "sombraErgue" }, { em = 1.18, som = "sombraErgue" }, { em = 1.46, som = "sombraErgue" }, { em = 1.74, som = "sombraErgue" },
			{ em = 2.12, som = "sombraCorta", tremor = 0.5 }, { em = 2.29, som = "sombraCorta", tremor = 0.5 }, { em = 2.46, som = "sombraCorta", tremor = 0.5 },
			{ em = 2.63, som = "sombraCorta", tremor = 0.5 }, { em = 2.8, som = "sombraCorta", tremor = 0.5 }, { em = 2.97, som = "sombraCorta", tremor = 0.5 }, { em = 3.14, som = "sombraCorta", tremor = 0.9 },
			{ em = 3.45, som = "sombraSome" },
			{ em = 4.2, som = "sombraClique" },
		},
		carregar = Adagas.sete,
		soltar = Adagas.clique,
	},
	-- cajado: cai a frente, 0.35 s depois de soltar
	Meteoro = {
		carga = 0.85, volta = 0.55, recarga = 9, somCarga = "cargaMagia", somSolta = "magia", tremor = 0.4,
		carregar = Ataques.carga("lamina", 2.6),
		soltar = Ataques.meteoro,
		marcas = { { em = 1.2, som = "meteoro", tremor = 2.4, quadro = true } },
	},
	-- necromante: dois guerreiros e um arqueiro; um colosso; cinco almas que perseguem o alvo mais perto
	Invocar = {
		carga = 0.72, volta = 0.45, recarga = 14, somCarga = "cargaAlma", somSolta = "erguer", tremor = 1,
		carregar = Ataques.carga("alma", 2.6),
		soltar = Ataques.chamado,
	},
	Colosso = {
		carga = 0.9, volta = 0.5, recarga = 22, somCarga = "cargaAlma", somSolta = "rugido", quadro = true, tremor = 2.4,
		carregar = Ataques.carga("alma", 2.6),
		soltar = Ataques.chamado,
	},
	Almas = {
		carga = 0.5, volta = 0.35, recarga = 9, somCarga = "cargaAlma", somSolta = "almas",
		carregar = Ataques.carga("alma", 2.6),
		soltar = Ataques.almas,
	},
	-- Cajado Astral: o planeta que rola e corta; a estrela que desaba e explode; o buraco negro que prende por 3 s; o arco de estrelas
	Saturno = {
		carga = 0.6, volta = 0.6, recarga = 8, erro = 8, somCarga = "saturnoCarga", somSolta = "saturnoRola", tremor = 1,
		carregar = Astral.saturnoCarga,
		soltar = Astral.saturno,
	},
	Supernova = {
		carga = 0.7, volta = 0.75, recarga = 12, somCarga = "supernovaCarga", somSolta = "supernovaCala", tremor = 0.6,
		carregar = Astral.supernovaCarga,
		soltar = Astral.supernova,
		marcas = { { em = 0.84, som = "supernova", tremor = 3.6, quadro = true } },
	},
	BuracoNegro = {
		carga = 0.35, volta = 0.4, recarga = 12, erro = 5, somCarga = "cargaMagia", somSolta = "buracoSolta", tremor = 0.5,
		carregar = Ataques.carga("lamina", 2.6),
		soltar = Astral.buracoLanca,
	},
	Sagitario = {
		carga = 0.35, volta = 1.5, recarga = 10, somCarga = "arcoForma", somSolta = "arcoPuxa", tremor = 0.3,
		carregar = Astral.arco,
		soltar = Astral.sagitario,
		marcas = {
			{ em = 0.4, som = "flecha1", tremor = 0.8 }, { em = 0.65, som = "flecha2", tremor = 0.9 }, { em = 0.9, som = "flecha3", tremor = 1 },
			{ em = 0.96, som = "arcoCarrega" },
			{ em = 1.4, som = "flechaFim" }, { em = 1.49, som = "signo", tremor = 3.2, quadro = true },
		},
	},
	-- cajado: planetas em volta; bolha que tira o peso do alvo por 3 s; seis linhas que cortam; e a final
	Orbita = {
		carga = 0.55, volta = 0.5, recarga = 10, somCarga = "cargaMagia", somSolta = "magia", quadro = true, tremor = 2.4,
		carregar = Ataques.carga("lamina", 2.6),
		soltar = Ceu.orbita,
	},
	SemPeso = {
		carga = 0.35, volta = 0.35, recarga = 12, erro = 5, somCarga = "cargaMagia", somSolta = "magiaLeve", tremor = 0.4,
		carregar = Ataques.carga("lamina", 2.6),
		soltar = Ceu.leve,
	},
	Constelacao = {
		carga = 0.4, volta = 0.4, recarga = 9, somCarga = "cargaMagia", somSolta = "magiaLeve", tremor = 0.4,
		carregar = Ataques.carga("lamina", 2.6),
		soltar = Ceu.constelacao,
		marcas = { { em = 0.99, som = "estrelas" } },
	},
	FimDoCeu = {
		carga = 8.2, volta = 1.2, recarga = 20, erro = 5, somCarga = "aviso", somSolta = "planetaQuebra", quadro = true, tremor = 4,
		abertura = {
			solta = 0.34, volta = 0.35, somCarga = "cargaMagia", somSolta = "magiaLeve",
			lancar = Ceu.estrela,
		},
		marcas = {
			{ em = 0.9, som = "vortice", tremor = 1.6 },
			{ em = 1.85, som = "acende" },
			-- cada planeta sai com um som e bate com outro, mais pesado a cada vez
			{ em = 2.97, som = "planetaSai" },
			{ em = 4, som = "planetaBate", noAlvo = true, tremor = 1.8 },
			{ em = 4.02, som = "planetaSai" },
			{ em = 4.9, som = "planetaBate", noAlvo = true, tremor = 2.2 },
			{ em = 4.95, som = "planetaSai" },
			{ em = 5.8, som = "planetaBateForte", noAlvo = true, tremor = 2.8, quadro = true },
			{ em = 5.95, som = "planetaDesce", tremor = 0.8 },
			{ em = 7.5, som = "planetaEsmaga", noAlvo = true, tremor = 2 },
		},
		carregar = Planetas.fim,
		soltar = Planetas.estalo,
	},
	-- maos de osso prendem o alvo por 3 s
	MaosDaCova = {
		carga = 0.35, volta = 0.35, recarga = 12, erro = 5, somCarga = "cargaAlma", somSolta = "erguer", tremor = 0.5,
		carregar = Ataques.carga("alma", 2.6),
		soltar = Cova.rasteiro,
	},
	-- Necromante Lanterna: a roda de fantasmas; a lanterna gigante que tranca o alvo por 3 s; a lanterna girada na corrente
	Ciranda = {
		carga = 0.6, volta = 1.5, recarga = 12, somCarga = "cirandaChama", somSolta = "ciranda", tremor = 0.5,
		carregar = Lanterna.cirandaCarga,
		soltar = Lanterna.ciranda,
		marcas = { { em = 0.8, som = "cirandaPasso1", tremor = 0.6 }, { em = 1.05, som = "cirandaPasso2", tremor = 0.7 }, { em = 1.3, som = "cirandaPasso3", tremor = 0.8 }, { em = 1.58, som = "cirandaFogo", tremor = 3, quadro = true } },
	},
	Lampiao = {
		carga = 0.35, volta = 0.4, recarga = 12, erro = 5, somCarga = "cargaAlma", somSolta = "lampiaoSolta", tremor = 0.5,
		carregar = Ataques.carga("alma", 2.6),
		soltar = Lanterna.lampiaoLanca,
	},
	Mangual = {
		carga = 0.3, volta = 1.6, recarga = 10, somCarga = "mangualGira", somSolta = "mangualVai", tremor = 0.3,
		carregar = Lanterna.mangualCarga,
		soltar = Lanterna.mangual,
		marcas = {
			{ em = 0.42, som = "mangual1", tremor = 1.2 }, { em = 0.68, som = "mangual2", tremor = 1.3 }, { em = 0.94, som = "mangual3", tremor = 1.5 },
			{ em = 1.08, som = "mangualErgue" }, { em = 1.44, som = "mangualCai", tremor = 3.6, quadro = true },
		},
	},
	-- a final do necromante: caixao, marcha, Colosso
	Cortejo = {
		carga = 4.7, volta = 1.2, recarga = 20, erro = 5, somCarga = "terremoto", somSolta = "cortejoFim", quadro = true, tremor = 3.4,
		abertura = {
			solta = 0.34, volta = 0.35, somCarga = "cargaAlma", somSolta = "almas",
			lancar = Cova.alma,
		},
		marcas = {
			{ em = 0.93, som = "caixaoFecha", noAlvo = true, tremor = 2 },
			{ em = 1.35, som = "sino" },
			{ em = 1.62, som = "batida" },
			{ em = 1.95, som = "sino" },
			{ em = 2.3, som = "batida" },
			{ em = 2.5, som = "terremoto", tremor = 1.4 },
			{ em = 2.55, som = "sino" },
			{ em = 3.5, som = "batida" },
			{ em = 3.85, som = "laminaCresce" },
		},
		carregar = Cova.cortejo,
		soltar = Cova.cravar,
	},
	-- Geada: onda de cristais; o chao vira gelo e congela quem esta nele; flor que prende por 3 s; o dragao; e a final
	SoproBranco = {
		carga = 0.55, volta = 0.5, recarga = 8, somCarga = "cargaGelo", somSolta = "sopro", quadro = true, tremor = 1.8,
		carregar = Geada.carga,
		soltar = Geada.sopro,
	},
	LuaBranca = {
		carga = 0.6, volta = 0.65, recarga = 13, somCarga = "cargaGelo", somSolta = "luaBranca", quadro = true, tremor = 2.4,
		carregar = Geada.luaCarga,
		soltar = Geada.lua,
	},
	Lotus = {
		carga = 0.35, volta = 0.45, recarga = 12, erro = 5, somCarga = "cargaGelo", somSolta = "semente", tremor = 0.5,
		carregar = Geada.carga,
		soltar = Geada.semente,
	},
	DragaoDeNeve = {
		carga = 0.7, volta = 1.2, recarga = 14, somCarga = "cargaGelo", somSolta = "dragaoNeve", quadro = true, tremor = 2,
		carregar = Geada.dragaoCarga,
		soltar = Geada.dragao,
		marcas = { { em = 1.72, som = "luaBranca", tremor = 1.8 } },
	},
	AsasDoInverno = {
		carga = 5.3, volta = 1.4, recarga = 20, erro = 5, somCarga = "estocada", somSolta = "estilhaca", tremor = 3.4,
		abertura = {
			solta = 0.32, volta = 0.35, somCarga = "cargaGelo", somSolta = "sopro",
			lancar = Geada.lancar,
		},
		marcas = {
			{ em = 0.95, som = "asas", tremor = 1 },
			{ em = 2.05, som = "furacao", tremor = 1.4 },
			{ em = 2.7, som = "cargaGelo" },
			{ em = 3.1, som = "rugeDragao", tremor = 1.6 },
			{ em = 3.74, som = "dragaoNeve", tremor = 1 },
			{ em = 4.15, som = "luaBranca", tremor = 3, quadro = true },
			{ em = 4.8, som = "fechaAsas" },
			{ em = 5.18, som = "aviso" },
		},
		carregar = Geada.asas,
		soltar = Geada.estilhacar,
	},
	-- Sentenca, o espadao: a lamina de fogo em linha, que pesa o dobro em quem esta quase no fim; os sete espadoes que caem em volta; a jaula
	-- de laminas que prende por 3 s; tres cortes que crescem, avancando; e a final
	Veredito = {
		carga = 0.62, volta = 0.65, recarga = 8, somCarga = "vereditoCarga", somSolta = "veredito", quadro = true, tremor = 3.2,
		carregar = Sentenca.vereditoCarga,
		soltar = Sentenca.veredito,
	},
	Tribunal = {
		carga = 0.6, volta = 0.7, recarga = 12, somCarga = "tribunalCarga", somSolta = "tribunal", quadro = true, tremor = 3.4,
		carregar = Sentenca.tribunalCarga,
		soltar = Sentenca.tribunal,
	},
	Carcere = {
		carga = 0.35, volta = 0.4, recarga = 12, erro = 5, somCarga = "cargaSol", somSolta = "carcere", tremor = 0.9,
		carregar = Sentenca.carcereCarga,
		soltar = Sentenca.semente,
	},
	PenaTripla = {
		carga = 0.3, volta = 1.35, recarga = 10, somCarga = "cargaSol", somSolta = "corteFogo", impulso = { 22, 0.14 }, tremor = 1,
		carregar = Sentenca.penaCarga,
		soltar = Sentenca.pena,
		marcas = {
			{ em = 0.72, som = "corteFogo", tremor = 1.3, avanca = { 24, 0.14 } },
			{ em = 1.12, som = "espadao", avanca = { 26, 0.2 } },
			{ em = 1.36, som = "pena", tremor = 3, quadro = true },
		},
	},
	VooDaFenix = {
		carga = 7.3, volta = 1.4, recarga = 20, erro = 5, somCarga = "espadao", somSolta = "fenixExplode", quadro = true, tremor = 4.2,
		abertura = {
			solta = 0.32, volta = 0.35, somCarga = "cargaSol", somSolta = "corteFogo",
			lancar = Fenix.lancar,
		},
		marcas = {
			{ em = 0.68, som = "corteFogo" }, { em = 0.9, som = "acertoPesado", noAlvo = true, tremor = 1.4 },
			{ em = 1.18, som = "corteFogo" }, { em = 1.4, som = "acertoPesado", noAlvo = true, tremor = 1.6 },
			{ em = 1.82, som = "corteFogo" }, { em = 2.04, som = "acertoPesado", noAlvo = true, tremor = 2.4, quadro = true },
			{ em = 2.4, som = "fogoJunta" },
			{ em = 3.55, som = "fenixGrita", tremor = 1.6 },
			{ em = 4.68, som = "fenixSai", tremor = 2.6 },
			{ em = 5.28, som = "fenixBate" }, { em = 6.05, som = "fenixBate" },
			{ em = 6.5, som = "fenixMergulha", noAlvo = true, tremor = 2.2 },
		},
		carregar = Fenix.voo,
		soltar = Fenix.golpe,
	},
	Ruina = {
		carga = 4.4, volta = 1.3, recarga = 20, erro = 5, somCarga = "descarga", somSolta = "ruina", quadro = true,
		abertura = {
			solta = 0.32, volta = 0.35, somCarga = "raioCarga", somSolta = "raioSolta",
			lancar = function(root)
				return Ruina.raio(root, function(at)
					Sons.tocar("raioPega", at)
				end)
			end,
		},
		marcas = {
			{ em = 0.6, som = "lanca", noAlvo = true, tremor = 2.6 },
			{ em = 1.4, som = "acende" },
			{ em = 2.2, som = "erupcao", tremor = 2, quadro = true },
			{ em = 3.6, som = "laminaCresce" },
		},
		carregar = Ruina.carga,
		soltar = Ruina.golpe,
	},
}

return Habilidades
