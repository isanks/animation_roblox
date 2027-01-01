--!strict
-- Sons do combate: Sons.tocar("acerto", parte ou posicao). So no cliente.
-- Destino: ReplicatedStorage. Os numericos sao gratuitos da Creator Store (Pro Sound Effects e Daily Sounds);
-- os rbxasset:// ja vem com o Roblox.

local ContentProvider = game:GetService("ContentProvider")
local Debris = game:GetService("Debris")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

-- inicio = pula o silencio do arquivo; tom = velocidade sorteada entre os dois; some = { quando comeca a sumir, em quanto tempo }; atraso = segundos ate tocar
type Som = { id: string, volume: number, inicio: number?, tom: { number }, some: { number }?, atraso: number? }
local SWISH = "rbxasset://sounds/swordslash.wav"
local LUNGE = "rbxasset://sounds/swordlunge.wav"
local METAL = "rbxasset://sounds/unsheath.wav"
local BOOM = "rbxasset://sounds/collide.wav"
local ROCKET = "rbxasset://sounds/Rocket shot.wav"
local THWACK = "rbxassetid://9119329569"
local THUD = "rbxassetid://9113480915"
local ZIP = "rbxassetid://9120992187"
local ZIP_SHORT = "rbxassetid://9120994637"
local CHARGE = "rbxassetid://75223250925800"
-- eletricidade, trovao, estrondo e pedras; o comentario diz onde fica o pico de cada arquivo
local ZAP, ZAP_DRY = "rbxassetid://9116279560", "rbxassetid://9116279339" -- descarga curta: 0.3 s / logo no inicio
local ARC, ARC_SHORT = "rbxassetid://9114237736", "rbxassetid://9114237705" -- arco eletrico: 0.4 s em diante / 0.8 s
local THUNDER = "rbxassetid://9120032392" -- trovao longo e baixo
local DEEP, DEEP_LONG = "rbxassetid://9125484700", "rbxassetid://9125484367" -- estrondo grave: no inicio
local SUCK, SUCK_BIG = "rbxassetid://9113083076", "rbxassetid://9113082007" -- vento que cresce: pico em 1.45 s / 2.2 s
local ROCKS, RUBBLE = "rbxassetid://9118585250", "rbxassetid://9118690959" -- pedra rachando: no inicio / caindo: 0.1 e 0.9 s
local CHAIN, CHAIN_HIT = "rbxassetid://9113760351", "rbxassetid://9113764228" -- corrente: 0.1 s / corrente batendo em metal: no inicio
local SHACKLE, WINCH = "rbxassetid://9116460113", "rbxassetid://9113766302" -- algema: 0.1 s / corrente sendo puxada: 0 a 0.6 s
local SHEATH = "rbxassetid://9119747270" -- espada na bainha: 0.15 a 0.6 s

local LISTA: { [string]: { Som } } = {
	corte = { { id = SWISH, volume = 0.5, inicio = 0.35, tom = { 0.95, 1.15 } } },
	corteForte = { { id = LUNGE, volume = 0.4, tom = { 0.9, 1 } } },
	acerto = { { id = THWACK, volume = 0.5, inicio = 0.05, tom = { 1.05, 1.25 }, some = { 0.22, 0.15 } } },
	acertoForte = {
		{ id = THWACK, volume = 0.7, inicio = 0.05, tom = { 0.8, 0.9 }, some = { 0.3, 0.2 } },
		{ id = BOOM, volume = 0.22, tom = { 0.7, 0.8 }, some = { 0.25, 0.4 } },
	},
	ferido = { { id = THWACK, volume = 0.55, inicio = 0.05, tom = { 0.75, 0.85 }, some = { 0.25, 0.2 } } },
	queda = { { id = THUD, volume = 1, inicio = 0.05, tom = { 0.9, 1 } } },
	dash = { { id = ZIP, volume = 0.55, inicio = 0.28, tom = { 0.85, 1 } } },
	soco = { { id = ZIP_SHORT, volume = 0.6, inicio = 0.15, tom = { 0.7, 0.85 } } },
	aviso = { { id = METAL, volume = 0.3, inicio = 0.05, tom = { 0.7, 0.75 } } },
	carga = {
		{ id = CHARGE, volume = 0.5, tom = { 1.2, 1.2 } },
		{ id = METAL, volume = 0.25, inicio = 0.05, tom = { 1, 1 } },
	},
	cargaVortice = {
		{ id = SUCK, volume = 0.45, inicio = 0.85, tom = { 1, 1 }, some = { 0.6, 0.15 } },
		{ id = CHARGE, volume = 0.45, tom = { 1.55, 1.55 } },
		{ id = METAL, volume = 0.25, inicio = 0.05, tom = { 0.85, 0.85 } },
	},
	vortice = {
		{ id = DEEP_LONG, volume = 0.45, tom = { 1.1, 1.1 } },
		{ id = LUNGE, volume = 0.6, tom = { 0.6, 0.6 } },
		{ id = ZIP, volume = 0.5, inicio = 0.28, tom = { 0.55, 0.55 }, some = { 0.5, 0.7 } },
		{ id = BOOM, volume = 0.5, tom = { 0.42, 0.42 } },
	},
	estocada = { { id = ZIP_SHORT, volume = 0.55, inicio = 0.15, tom = { 1.3, 1.5 } }, { id = SWISH, volume = 0.3, inicio = 0.35, tom = { 1.4, 1.5 } } },
	machado = { { id = LUNGE, volume = 0.5, tom = { 0.68, 0.76 } } },
	orbe = { { id = ZAP_DRY, volume = 0.3, tom = { 1.7, 1.9 } }, { id = ZIP_SHORT, volume = 0.35, inicio = 0.15, tom = { 0.9, 1 } } },
	terremoto = {
		{ id = DEEP_LONG, volume = 0.5, tom = { 1, 1 } },
		{ id = ROCKS, volume = 0.6, tom = { 0.9, 0.9 } },
		{ id = RUBBLE, volume = 0.4, inicio = 0.05, tom = { 1, 1 } },
	},
	invocar = { { id = ROCKS, volume = 0.3, tom = { 1.1, 1.3 } }, { id = SUCK, volume = 0.25, tom = { 0.7, 0.8 } } },
	desfazer = { { id = RUBBLE, volume = 0.35, tom = { 1.3, 1.5 } } },
	cargaSelo = {
		{ id = CHARGE, volume = 0.3, tom = { 1.9, 1.9 }, some = { 0.3, 0.1 } },
		{ id = CHAIN, volume = 0.6, tom = { 1.1, 1.1 }, some = { 0.25, 0.15 } },
	},
	selo = { -- a corrente sai da mao
		{ id = LUNGE, volume = 0.35, tom = { 1.1, 1.1 } },
		{ id = WINCH, volume = 0.5, tom = { 1.35, 1.35 }, some = { 0.3, 0.2 } },
		{ id = ZAP, volume = 0.3, inicio = 0.1, tom = { 1.4, 1.4 } },
	},
	trava = { -- pegou alguem
		{ id = SHACKLE, volume = 0.9, tom = { 0.8, 0.8 } },
		{ id = CHAIN_HIT, volume = 0.55, tom = { 0.85, 0.85 }, some = { 0.4, 0.4 } },
		{ id = DEEP, volume = 0.35, tom = { 1.3, 1.3 } },
	},
	destrava = {
		{ id = CHAIN_HIT, volume = 0.6, tom = { 1.2, 1.2 }, some = { 0.25, 0.3 } },
		{ id = ZAP_DRY, volume = 0.5, tom = { 1.3, 1.3 } },
	},
	cargaLaminas = { { id = METAL, volume = 0.45, inicio = 0.05, tom = { 1.25, 1.25 } } },
	laminas = { -- seis cortes, um a cada 0.11 s
		{ id = SWISH, volume = 0.4, inicio = 0.35, tom = { 1.2, 1.3 } },
		{ id = ZIP_SHORT, volume = 0.45, inicio = 0.15, tom = { 1.2, 1.3 }, atraso = 0.11 },
		{ id = SWISH, volume = 0.45, inicio = 0.35, tom = { 1.3, 1.4 }, atraso = 0.22 },
		{ id = ZIP_SHORT, volume = 0.5, inicio = 0.15, tom = { 1.3, 1.4 }, atraso = 0.33 },
		{ id = SWISH, volume = 0.5, inicio = 0.35, tom = { 1.4, 1.5 }, atraso = 0.44 },
		{ id = ZIP_SHORT, volume = 0.5, inicio = 0.15, tom = { 1.4, 1.5 }, atraso = 0.55 },
	},
	laminasFim = {
		{ id = LUNGE, volume = 0.6, tom = { 0.8, 0.8 } },
		{ id = ZIP, volume = 0.5, inicio = 0.28, tom = { 0.7, 0.7 } },
		{ id = DEEP, volume = 0.4, tom = { 1.25, 1.25 } },
	},
	guarda = { { id = SHEATH, volume = 0.5, inicio = 0.1, tom = { 1, 1 } } },
	saca = { { id = METAL, volume = 0.5, inicio = 0.05, tom = { 1, 1.05 } } },
	-- Cortejo
	caixaoFecha = {
		{ id = THUD, volume = 1.2, inicio = 0.05, tom = { 0.6, 0.6 } },
		{ id = SHACKLE, volume = 0.6, tom = { 0.6, 0.6 } },
		{ id = DEEP, volume = 0.4, tom = { 1.2, 1.2 } },
	},
	sino = { { id = METAL, volume = 0.7, inicio = 0.05, tom = { 0.32, 0.32 } }, { id = DEEP, volume = 0.25, tom = { 1.5, 1.5 } } },
	batida = { { id = THUD, volume = 0.8, inicio = 0.05, tom = { 0.8, 0.9 } } },
	cortejoFim = {
		{ id = DEEP_LONG, volume = 0.9, tom = { 0.8, 0.8 } },
		{ id = THUD, volume = 1.2, inicio = 0.05, tom = { 0.45, 0.45 } },
		{ id = ROCKS, volume = 0.6, tom = { 0.75, 0.75 } },
		{ id = THUNDER, volume = 1.2, inicio = 0.1, tom = { 0.8, 0.8 }, some = { 1.2, 1.3 } },
		{ id = RUBBLE, volume = 0.4, tom = { 0.95, 0.95 }, atraso = 0.9 },
	},
	-- Ruina, na ordem em que acontecem
	raioCarga = {
		{ id = METAL, volume = 0.3, inicio = 0.05, tom = { 0.8, 0.8 } },
		{ id = ARC, volume = 0.25, inicio = 0.45, tom = { 1.35, 1.35 }, some = { 0.2, 0.15 } },
	},
	raioSolta = { -- a espada bate no chao e o raio corre
		{ id = LUNGE, volume = 0.35, tom = { 0.8, 0.8 } },
		{ id = ZAP, volume = 0.9, inicio = 0.06, tom = { 1, 1 } },
		{ id = ROCKS, volume = 0.35, tom = { 1.1, 1.1 }, some = { 0.3, 0.3 } },
		{ id = ARC, volume = 0.45, inicio = 0.38, tom = { 1.15, 1.15 }, some = { 0.35, 0.3 } },
	},
	raioPega = {
		{ id = ZAP_DRY, volume = 1.3, tom = { 1, 1 } },
		{ id = ARC_SHORT, volume = 0.5, inicio = 0.78, tom = { 1, 1 } },
	},
	descarga = { -- a segunda onda, maior, corre ate o alvo
		{ id = THUNDER, volume = 1.6, inicio = 0.08, tom = { 1.15, 1.15 }, some = { 0.6, 0.9 } },
		{ id = ARC, volume = 0.6, inicio = 0.38, tom = { 0.95, 0.95 }, some = { 0.5, 0.25 } },
	},
	lanca = { -- explode embaixo do alvo
		{ id = DEEP, volume = 0.75, tom = { 1, 1 } },
		{ id = ZAP, volume = 1, inicio = 0.1, tom = { 0.75, 0.75 } },
		{ id = ROCKS, volume = 0.5, tom = { 0.9, 0.9 } },
		{ id = ARC, volume = 0.22, inicio = 1.4, tom = { 0.9, 0.9 }, some = { 1.8, 0.5 } }, -- a energia que o segura no ar
	},
	acende = {
		{ id = METAL, volume = 0.3, inicio = 0.05, tom = { 1.1, 1.1 } },
		{ id = SUCK_BIG, volume = 0.55, inicio = 1.4, tom = { 1, 1 }, some = { 0.8, 0.3 } }, -- cresce ate a erupcao
	},
	erupcao = {
		{ id = DEEP_LONG, volume = 0.75, tom = { 0.9, 0.9 } },
		{ id = THUNDER, volume = 1.5, inicio = 0.1, tom = { 0.9, 0.9 }, some = { 0.9, 1 } },
		{ id = ROCKS, volume = 0.4, tom = { 0.8, 0.8 } },
	},
	laminaCresce = {
		{ id = SUCK, volume = 0.6, inicio = 0.65, tom = { 1, 1 }, some = { 0.8, 0.15 } }, -- cresce ate o golpe
		{ id = ARC, volume = 0.35, inicio = 4, tom = { 0.8, 0.8 } },
	},
	ruina = {
		{ id = LUNGE, volume = 0.5, tom = { 0.5, 0.5 } },
		{ id = DEEP, volume = 0.95, tom = { 0.8, 0.8 } },
		{ id = ZAP, volume = 0.9, inicio = 0.1, tom = { 0.6, 0.6 } },
		{ id = THUNDER, volume = 1.8, inicio = 0.1, tom = { 0.8, 0.8 }, some = { 1.4, 1.5 } },
		{ id = ROCKS, volume = 0.6, tom = { 0.75, 0.75 } },
		{ id = RUBBLE, volume = 0.35, inicio = 0.7, tom = { 0.95, 0.95 }, atraso = 0.7 }, -- os pedacos caindo
	},
	feixe = {
		{ id = DEEP, volume = 0.5, tom = { 1.1, 1.1 } },
		{ id = ZAP, volume = 0.5, inicio = 0.1, tom = { 0.9, 0.9 } },
		{ id = ROCKET, volume = 0.5, inicio = 0.06, tom = { 0.8, 0.8 }, some = { 0.55, 0.9 } },
		{ id = BOOM, volume = 0.45, tom = { 0.5, 0.5 } },
	},
}

local Sons = {}
local random = Random.new()

function Sons.tocar(name: string, where: BasePart | Vector3)
	local parent: BasePart
	if typeof(where) == "Vector3" then
		parent = Instance.new("Part")
		parent.Name, parent.Size, parent.Transparency = "Som", Vector3.one * 0.1, 1
		parent.Anchored, parent.CanCollide, parent.CanQuery, parent.CanTouch = true, false, false, false
		parent.Position = where
		parent.Parent = workspace
		Debris:AddItem(parent, 4)
	else
		parent = where
	end
	for _, som in LISTA[name] do
		local emitter, sound, wire = Instance.new("AudioEmitter"), Instance.new("AudioPlayer"), Instance.new("Wire")
		emitter.DistanceAttenuationMode = Enum.DistanceAttenuationMode.InverseTapered
		emitter.DistanceAttenuationBounds = NumberRange.new(12, 120)
		sound.Name, sound.Asset, sound.Volume = name, som.id, som.volume
		sound.PlaybackSpeed = random:NextNumber(som.tom[1], som.tom[2])
		wire.SourceInstance, wire.TargetInstance = sound, emitter
		sound.Parent, wire.Parent, emitter.Parent = emitter, emitter, parent
		sound.TimePosition = som.inicio or 0
		local late = som.atraso or 0
		if late > 0 then
			task.delay(late, sound.Play, sound)
		else
			sound:Play()
		end
		local some = som.some
		if some then
			TweenService:Create(sound, TweenInfo.new(some[2], Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, false, late + some[1]), { Volume = 0 }):Play()
			Debris:AddItem(emitter, late + some[1] + some[2] + 0.1)
		else
			Debris:AddItem(emitter, 3.5)
		end
	end
end

-- Carrega os arquivos antes do primeiro golpe. Os AudioPlayers ficam guardados em SoundService: sem nenhum vivo,
-- o Roblox descarta o arquivo e cada som sai uns 0.35 s atrasado.
function Sons.preparar()
	if SoundService:FindFirstChild("SonsCarregados") then
		return
	end
	local folder = Instance.new("Folder")
	folder.Name, folder.Parent = "SonsCarregados", SoundService
	local ids, list = {}, {}
	for _, group in LISTA do
		for _, som in group do
			if not ids[som.id] then
				ids[som.id] = true
				local sound = Instance.new("AudioPlayer")
				sound.Asset, sound.Parent = som.id, folder
				table.insert(list, sound)
			end
		end
	end
	ContentProvider:PreloadAsync(list)
end

return Sons
