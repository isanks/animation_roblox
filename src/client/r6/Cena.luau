--!strict
-- Cenas das skills finais, que so comecam se a abertura pegar alguem: os planos de camera e as faixas pretas.
-- Ruina: descarga, alvo jogado para cima, carga, explosao, alvo preso, lamina, golpe, queda. Cortejo: ver funeral.
-- A entrada dos chefes tambem e uma cena: MasmorraVisual chama apresentar() e o centro passa a ser o chefe.
-- Movimento chama iniciar(); CameraOmbro pergunta o enquadramento a cada quadro.
-- Destino: StarterPlayer.StarterCharacterScripts

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local Cena = {}

local Planetas = require(game:GetService("ReplicatedStorage"):WaitForChild("VFX"):WaitForChild("EfeitosPlanetas") :: ModuleScript) :: any
local Fenix = require(game:GetService("ReplicatedStorage"):WaitForChild("VFX"):WaitForChild("EfeitosFenix") :: ModuleScript) :: any
local Sol = require(game:GetService("ReplicatedStorage"):WaitForChild("VFX"):WaitForChild("EfeitosSol") :: ModuleScript) :: any

local player = Players.LocalPlayer
local character = script.Parent :: Model

-- segundos desde o comeco da cena; o golpe sai em 4.4, como em Movimento e Combate
local SURGE, LAUNCH, FACE, BURST, VICTIM, BLADE, SLAM, FALL = 0.08, 0.6, 1.35, 2.2, 3.1, 3.6, 4.2, 5.15
local ENDS: { [string]: number } = { Ruina = 8, VooDaFenix = 10.9, Cortejo = 8.3, FimDoCeu = 11.8, QuedaDoFalcao = 7.9, JuizoDaMontanha = 12.7, SeteSombras = 8.1, AsasDoInverno = 8.9, NoiteCheia = 6.9, UltimoFio = 7, BigornaDoCeu = 7, DiaEmChamas = 8.3, Redemoinho = 7, ReiOco = 9.3, Uivo = 10.4 } -- quando o alvo termina de se levantar
local BLEND = 0.7 -- volta para a camera normal: corta e assenta

-- spot = onde o alvo estava quando o raio o pegou, no espaco do personagem. Na entrada de um chefe, base e o chefe, victim a cabeca
-- dele, spot a pessoa; yaw = para onde ela olha
type State = { name: string, start: number, base: CFrame, victim: BasePart?, seen: Vector3, spot: Vector3, last: number, floor: number, scale: number?, yaw: number? }
local state: State? = nil

local FLAT = Vector3.new(1, 0, 1)
local function smooth(x: number): number
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

-- Faixas pretas em cima e embaixo.
local function bars(shown: boolean)
	local playerGui = player:FindFirstChildOfClass("PlayerGui")
	if not playerGui then
		return
	end
	for _, item in playerGui:GetChildren() do -- a barra de vida do alvo cobre os planos fechados
		if item:IsA("BillboardGui") and item.Name == "VidaAlvo" then
			item.Enabled = not shown
		end
	end
	local gui = playerGui:FindFirstChild("FaixasCena") :: ScreenGui?
	if not gui then
		if not shown then
			return
		end
		local new = Instance.new("ScreenGui")
		new.Name, new.IgnoreGuiInset, new.ResetOnSpawn, new.DisplayOrder = "FaixasCena", true, false, 5
		for i = 0, 1 do
			local bar = Instance.new("Frame")
			bar.BackgroundColor3, bar.BorderSizePixel = Color3.new(), 0
			bar.AnchorPoint, bar.Position, bar.Size = Vector2.new(0, i), UDim2.fromScale(0, i), UDim2.fromScale(1, 0)
			bar.Parent = new
		end
		new.Parent = playerGui
		gui = new
	end
	for _, bar in (gui :: ScreenGui):GetChildren() do
		TweenService:Create(bar, TweenInfo.new(0.35, Enum.EasingStyle.Quad), { Size = UDim2.fromScale(1, if shown then 0.1 else 0) }):Play()
	end
end

-- A tela apaga de uma vez e volta depois de `duration`.
local function blackout(duration: number)
	local playerGui = player:FindFirstChildOfClass("PlayerGui")
	if not playerGui then
		return
	end
	local gui, frame = Instance.new("ScreenGui"), Instance.new("Frame")
	gui.Name, gui.IgnoreGuiInset, gui.ResetOnSpawn, gui.DisplayOrder = "Apagao", true, false, 6
	frame.Size, frame.BackgroundColor3, frame.BorderSizePixel = UDim2.fromScale(1, 1), Color3.new(), 0
	frame.Parent, gui.Parent = gui, playerGui
	task.wait(duration)
	TweenService:Create(frame, TweenInfo.new(0.2), { BackgroundTransparency = 1 }):Play()
	task.delay(0.25, gui.Destroy, gui)
end

-- victim = corpo que o raio pegou (nil se ainda nao carregou neste cliente)
function Cena.iniciar(root: BasePart, victim: BasePart?, name: string)
	local look = (root.CFrame.LookVector * Vector3.new(1, 0, 1)).Unit
	local seen = if victim then victim.Position else root.Position + look * 13
	local way = (seen - root.Position) * Vector3.new(1, 0, 1)
	if way.Magnitude > 0.5 then
		look = way.Unit -- a cena inteira acontece na linha entre os dois
	end
	local now = os.clock()
	local base = CFrame.lookAt(root.Position, root.Position + look)
	local new: State = { name = name, start = now, base = base, victim = victim, seen = seen, spot = base:PointToObjectSpace(seen), last = now, floor = root.Position.Y - 3 }
	state = new
	if name == "Cortejo" then
		task.delay(1.06, function()
			if state == new then
				blackout(0.26)
			end
		end)
	end
	character:SetAttribute("Cena", true)
	bars(true)
end

-- Um chefe acorda e a pessoa assiste, virada para ele.
function Cena.apresentar(model: Model, kind: string)
	local root, head, own = model:FindFirstChild("HumanoidRootPart") :: BasePart?, model:FindFirstChild("Head") :: BasePart?, character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root or not head or not own or not ENDS[kind] then
		return
	end
	local scale, now = model:GetScale(), os.clock()
	local way = (root.Position - own.Position) * FLAT
	state = {
		name = kind, start = now, base = CFrame.lookAlong(root.Position, root.CFrame.LookVector * FLAT), victim = head, seen = head.Position,
		spot = CFrame.lookAlong(root.Position, root.CFrame.LookVector * FLAT):PointToObjectSpace(own.Position), last = now,
		floor = math.min(root.Position.Y - 3 * scale, own.Position.Y - 3), scale = scale, yaw = math.atan2(-way.X, -way.Z),
	}
	character:SetAttribute("Cena", true)
	bars(true)
end

function Cena.parar()
	if state then
		state = nil
		character:SetAttribute("Cena", nil)
		bars(false)
	end
end

-- A camera ja voltou a ser do jogador?
function Cena.ativa(): boolean
	local s = state
	return s ~= nil and os.clock() - s.start < ENDS[s.name]
end

-- A pessoa esta so assistindo a entrada de um chefe? Movimento ignora os comandos.
function Cena.assistindo(): boolean
	return Cena.ativa() and (state :: State).yaw ~= nil
end

-- Para onde o personagem olha durante a cena (radianos em Y), ou nil fora dela.
function Cena.rumo(): number?
	if state and Cena.ativa() then
		local _, yaw = state.base:ToOrientation()
		return state.yaw or yaw
	end
	return nil
end

local function polar(angle: number, distance: number, height: number): Vector3
	local a = math.rad(angle)
	return Vector3.new(math.sin(a) * distance, height, -math.cos(a) * distance) -- 0 = a frente do personagem
end

-- Lugar, alvo (no espaco do personagem) e campo de visao no instante t.
local function shot(t: number, s: State): (Vector3, Vector3, number)
	local function part(from: number, to: number): number
		return math.clamp((t - from) / (to - from), 0, 1)
	end
	local v = s.base:PointToObjectSpace(s.seen)
	if t < LAUNCH then -- rente ao chao, ao lado da descarga, ate o alvo encher a tela
		local u = part(SURGE, LAUNCH)
		local head = -2.6 - (-s.spot.Z - 2.6) * u
		return Vector3.new(3.8, -1.9, head + 6), Vector3.new(-0.4, -1.3 + (s.spot.Y + 1.3) * smooth(part(0.3, LAUNCH)), head - 3.5), 74
	elseif t < FACE then -- o chao explode e ele sobe: a camera fica embaixo e acompanha
		local u = part(LAUNCH, FACE)
		local wide = 1 - (1 - u) ^ 3
		return Vector3.new(v.X + 4.2 + 4.5 * wide, -2, v.Z + 6.2 + 5.5 * wide), Vector3.new(v.X, v.Y * 0.62, v.Z), 78
	elseif t < BURST then -- rosto com a lamina acendendo ao lado
		local u = part(FACE, BURST)
		return polar(-24 + 16 * u, 4.1 - 0.9 * u, 1.3), Vector3.new(0.25, 1.9, 0), 46 - 4 * u
	elseif t < VICTIM then -- a energia explode: plano aberto de lado, com os dois na tela
		local u = part(BURST, VICTIM)
		local out = 1 - (1 - u) ^ 3
		return polar(-84 - 20 * u, 12 + 7 * out, -1.4 + 2 * u), Vector3.new(0, 2.8 + 1.2 * out, v.Z * 0.42), 72
	elseif t < BLADE then -- o alvo se debatendo no ar
		local u = part(VICTIM, BLADE)
		return v + Vector3.new(3.8 - 1.4 * u, -1.2, 6.4 - 0.9 * u), v + Vector3.new(0, 0.2, 0), 56
	elseif t < SLAM then -- de baixo, com a lamina gigante crescendo no ceu
		local u = part(BLADE, SLAM)
		return polar(-48 - 14 * u, 13 - 1.5 * u, -1.2), Vector3.new(0, 3.6 + 2.6 * u, 1.5 * u), 66 + 8 * u
	elseif t < FALL then -- golpe visto de lado
		local u = part(SLAM, FALL)
		local out = 1 - (1 - u) ^ 3
		return Vector3.new(-19 - 4 * out, 2.2 + 2.5 * out, -6 - 5 * out), Vector3.new(0, 2 + 1 * out, -8 - 5 * out), 72
	end
	-- acompanha o alvo voando, caindo e se levantando
	local near = smooth(part(FALL, FALL + 1.3))
	return v + Vector3.new(-16 + 8 * near, 1.4 - 1.2 * near, 3.5 - 8 * near), v + Vector3.new(0, -1.9 * near + 1.8 * smooth(part(6.5, 7.6)), 0), 64 - 8 * near
end

-- Cortejo: caixao, tampa, marcha rente ao chao, por cima do ombro, Colosso de baixo, cajado, golpe de lado, queda.
local function funeral(t: number, s: State): (Vector3, Vector3, number)
	local function part(from: number, to: number): number
		return math.clamp((t - from) / (to - from), 0, 1)
	end
	local v = s.base:PointToObjectSpace(s.seen)
	local march = -13 * (1 - part(1.3, 3.1))
	if t < 0.74 then
		local u = smooth(part(0, 0.74))
		return s.spot + Vector3.new(6.4 - 1.6 * u, -0.6, 8 - 1.5 * u), s.spot + Vector3.new(0, 0.7, -0.8), 62
	elseif t < 1.3 then
		return s.spot + Vector3.new(1.4, 0.2, 7 - 1.6 * part(0.74, 1.05)), s.spot + Vector3.new(0, 0.5, -1.7), 54
	elseif t < 2.15 then
		return Vector3.new(-1.5, -2.2, -4.2), Vector3.new(march * 0.75 - 1, 1.6, -12), 72
	elseif t < 3.1 then
		local u = part(2.15, 3.1)
		return Vector3.new(4.6 - 0.8 * u, 2.4 + 0.4 * u, 6.5), Vector3.new(-1.2 + u, 1.6 + 1.4 * u, -10), 62
	elseif t < 4.3 then
		local u = smooth(part(3.1, 4.1))
		return Vector3.new(8.5 - 1.5 * u, -2.2, -1.5 + 1.5 * u), Vector3.new(0, 1.5 + 4 * u, -15), 74
	elseif t < 4.56 then
		return Vector3.new(-3.4, -0.8, -4.6), Vector3.new(0.3, 1.2, 0), 54
	elseif t < 5.7 then
		local u = part(4.56, 5.7)
		local out = 1 - (1 - u) ^ 3
		return Vector3.new(-19 - 4 * out, 1 + 3 * out, -5 - 3 * out), Vector3.new(0, 3 + 2 * out, -12 - 3 * out), 72
	end
	local near = smooth(part(5.7, 6.9))
	return v + Vector3.new(-16 + 8 * near, 1.4 - 1.2 * near, 3.5 - 8 * near), v + Vector3.new(0, -1.9 * near + 1.8 * smooth(part(6.9, 7.9)), 0), 64 - 8 * near
end
-- Fim do Ceu: silencio, queda para cima, os planetas em fila atras da mao que fecha; a camera vai com cada um ate o alvo, o maior o
-- leva ao chao, e o estalo.
local FOOT = Vector3.new(0, 3, 0) -- Planetas.lugar conta a partir do chao
local function heaven(t: number, s: State): (Vector3, Vector3, number)
	local function part(from: number, to: number): number
		return math.clamp((t - from) / (to - from), 0, 1)
	end
	local v = s.base:PointToObjectSpace(s.seen)
	if t < 0.9 then
		return s.spot + Vector3.new(4.6, 0.4, 7.5 - part(0, 0.9)), s.spot + Vector3.new(0, 0.4, 0), 56
	elseif t < 1.6 then
		return v * FLAT + Vector3.new(5, -2.2, 9), v, 82
	elseif t < 2.95 then -- de baixo: os quatro param atras de quem usa
		local u = smooth(part(1.6, 2.95))
		return Vector3.new(1.4 - 0.9 * u, -2.4, -9.6 + 1.4 * u), Vector3.new(0.4, 6, 3), 86
	end
	local function planet(i: number): Vector3
		return Planetas.lugar(i, t, v + FOOT) - FOOT
	end
	if t < 4.25 then -- ao lado do primeiro, ate bater
		local at = planet(1)
		return at + Vector3.new(4.6, 3.2, 8.6), at:Lerp(v, 0.45), 70
	elseif t < 5.1 then -- das costas do alvo: o segundo cresce na tela
		return v + Vector3.new(-6.6, 1.6, -4), v:Lerp(planet(2), 0.45), 64
	elseif t < 6.05 then -- do chao: o terceiro sobe e despenca
		return v * FLAT + Vector3.new(9, 1, 10), v:Lerp(planet(3), 0.45), 82
	elseif t < 6.8 then -- o maior passa por cima de quem usa
		return Vector3.new(-3.4, -2.3, -8.4), Vector3.new(0, 2, 0):Lerp(planet(4), 0.25 + 0.5 * smooth(part(6.05, 6.8))), 84
	elseif t < 7.6 then -- e toma o ceu inteiro em cima do alvo
		return v + Vector3.new(4.2, -6 + 1.5 * part(6.8, 7.6), 6.6), v:Lerp(planet(4), 0.4), 76
	elseif t < 8.03 then
		local u = part(7.6, 8.03)
		return Vector3.new(-25 + 2 * u, 0.5, -7), Vector3.new(0, 12 - 4 * u, -14), 70
	elseif t < 8.17 then
		return polar(20, 4.8, 2.2), Vector3.new(0, 2.1, 0), 52
	elseif t < 9.3 then
		local out = 1 - (1 - part(8.17, 9.3)) ^ 3
		return Vector3.new(-31 - 7 * out, 2 + 3 * out, -5 - 4 * out), Vector3.new(0, 8 - 3 * out, -15 - 2 * out), 74
	end
	local near = smooth(part(9.3, 10.4))
	return v + Vector3.new(-16 + 8 * near, 6 - 5.8 * near, 3.5 - 8 * near), v + Vector3.new(0, -1.9 * near + 1.8 * smooth(part(10.4, 11.4)), 0), 64 - 8 * near
end
-- Voo da Fenix: os tres cortes; a espada indo para tras; a ave abrindo as asas atras de quem usa; o golpe que a solta; a camera recua
-- na frente dela, rente ao chao; ela leva o alvo; a explosao e o amanhecer.
local function phoenix(t: number, s: State): (Vector3, Vector3, number)
	local function part(from: number, to: number): number
		return math.clamp((t - from) / (to - from), 0, 1)
	end
	local v = s.base:PointToObjectSpace(s.seen)
	local function bird(at: number?): Vector3
		return Fenix.lugar(at or t, v + FOOT) - FOOT
	end
	if t < 1.1 then
		local u = part(0, 1.1)
		return Vector3.new(9 - 0.8 * u, 0.4, -3.6 - 1.4 * u), Vector3.new(0, 0.7, -6.6), 64
	elseif t < 1.76 then -- das costas do alvo
		return v + Vector3.new(-3.2, 1.2, -6.2 + 0.8 * part(1.1, 1.76)), Vector3.new(0.4, 0.6, -3), 62
	elseif t < 2.45 then
		return Vector3.new(-8.4, -2.2, -9.5), Vector3.new(0, 1 + 2 * smooth(part(1.95, 2.3)), -8.5), 74
	elseif t < 3.35 then -- a espada vai para tras e acende
		local u = smooth(part(2.45, 3.35))
		return Vector3.new(8.2 - 0.8 * u, 0.2 - 1.1 * u, -5.6 + 0.9 * u), Vector3.new(0.9, 0.1, 1.4), 60
	elseif t < 4.58 then -- de baixo: ela cresce atras
		local u = smooth(part(3.35, 4.4))
		return Vector3.new(-3 - 0.8 * u, -2.3, -8.4 - 3 * u), Vector3.new(0.2, 2.2 + 4.2 * u, 2), 62 + 4 * u
	elseif t < 5.16 then -- o golpe, e ela passa por cima do ombro
		local u = part(4.58, 5.16)
		return Vector3.new(9.6, -1.7, -10.5 - 1.5 * u), Vector3.new(0, 1.2, 0):Lerp(bird(), 0.35 + 0.35 * smooth(u)), 78
	elseif t < 6.42 then -- recuando na frente dela; o alvo fica entre as duas
		local u = part(5.16, 6.42)
		local at = bird()
		return Vector3.new(6.2 - 1.6 * u, 0.4 - 1.5 * u, at.Z - 16 - 1.5 * u), at + Vector3.new(0.6, 0.9, 1), 70
	elseif t < 7.02 then -- ao lado: o alvo vai junto
		local u = part(6.42, 7.02)
		return v + Vector3.new(17 - 3 * u, 0.4, -12 + 2 * u), v + Vector3.new(0, 1.6, 2), 66
	elseif t < 7.31 then -- das costas de quem usa
		return Vector3.new(-6.5, -0.4, 7.5), Vector3.new(v.X - 1, v.Y + 1.5, v.Z), 48
	elseif t < 8.9 then
		local out = 1 - (1 - part(7.31, 8.9)) ^ 3
		local spot = if Fenix.onde then s.base:PointToObjectSpace(Fenix.onde) else v
		return Vector3.new(spot.X - 24 - 8 * out, 1 + 3 * out, spot.Z + 15 + 5 * out), Vector3.new(spot.X, 8.5 + 4.5 * out, spot.Z), 78
	end
	local near = smooth(part(8.9, 9.9))
	return v + Vector3.new(-15 + 7 * near, 5 - 4.8 * near, 3.5 - 7.5 * near), v + Vector3.new(0, -1.9 * near + 1.8 * smooth(part(9.5, 10.5)), 0), 64 - 8 * near
end
-- Queda do Falcao: arrasto, o dono reaparece, subida contra o sol, asas no alto, mergulho, impacto, queda.
local function falcon(t: number, s: State): (Vector3, Vector3, number)
	local function part(from: number, to: number): number
		return math.clamp((t - from) / (to - from), 0, 1)
	end
	local v = s.base:PointToObjectSpace(s.seen)
	if t < 0.55 then
		return v + Vector3.new(5.5, 0.2, 7.5), v + Vector3.new(0, 0.3, 1), 66
	elseif t < 1.05 then
		return Vector3.new(-9.5, 0.4, -5.5), Vector3.new(0, v.Y * 0.8 + 0.6, -10.5), 62
	elseif t < 2.25 then
		return Vector3.new(1.5, -2.5, -7), v + Vector3.new(0, 1, 2), 66 - 8 * part(1.05, 2.25)
	elseif t < 3.6 then
		local u = part(2.25, 3.6)
		return Vector3.new(5 - 2 * u, 15.5 + u, 6 - 2.5 * u), Vector3.new(0, 16.5, -10), 70
	elseif t < 4.2 then
		return v + Vector3.new(4.4, -1.6, 4.2), v + Vector3.new(0, 2.2, 0), 86
	elseif t < 5.9 then
		local out = 1 - (1 - part(4.2, 5.9)) ^ 3
		return Vector3.new(-19 - 5 * out, 1 + 4 * out, -5 - 2 * out), Vector3.new(0, 2.5 + out, -12), 72
	end
	local near = smooth(part(5.9, 6.7))
	return v + Vector3.new(-16 + 8 * near, 1.4 - 1.2 * near, 3.5 - 8 * near), v + Vector3.new(0, -1.9 * near + 1.8 * smooth(part(6.5, 7.5)), 0), 64 - 8 * near
end
-- Juizo da Montanha: maos fechando, pilar subindo, machado arrastado, visto pelo alvo, lamina em brasa, golpe de lado, queda.
local function judgment(t: number, s: State): (Vector3, Vector3, number)
	local function part(from: number, to: number): number
		return math.clamp((t - from) / (to - from), 0, 1)
	end
	local v = s.base:PointToObjectSpace(s.seen)
	if t < 0.95 then
		return v + Vector3.new(5.6, -1, 9 - 1.5 * part(0, 0.95)), v + Vector3.new(0, -0.6, 0), 62
	elseif t < 1.72 then
		local u = smooth(part(0.95, 1.6))
		return Vector3.new(-8.5, -2.2, -9.5), Vector3.new(0, 0.5 + 6 * u, -1), 72
	elseif t < 3.84 then -- anda ate a borda arrastando o machado; a camera vai ao lado, rente a pedra, e gira para a frente dele
		local u = part(1.72, 3.84)
		return Vector3.new(8.8 - 2.6 * u, 4.75, -3.4 - 6.6 * u), Vector3.new(0.4, 6.1, 0.5 - 4.6 * u), 54
	end
	local now = t
	t -= 1.05 -- daqui em diante os tempos sao os de antes de a caminhada ficar mais longa
	if t < 3.6 then -- a mao se ergue e o sol nasce nela
		local u = smooth(part(2.9, 3.5))
		return Vector3.new(3.4, 6, -12.4), Vector3.new(-0.2, 8 + 1.8 * u, -4.7), 60
	elseif t < 5.05 then -- de tras do alvo: ele cresce la em cima
		local u = smooth(part(3.6, 4.9))
		return Vector3.new(-13 + 1.5 * u, -1.6, -26.5 + u), Vector3.new(-0.5, 5.6 + 4.8 * u, -8), 66 + 7 * u
	elseif t < 5.55 then -- o braco desce
		return Vector3.new(-9.5, 7, -11.5), Vector3.new(0, 10.2, -5.6), 78
	elseif t < 6.2 then -- o que o alvo ve
		return v + Vector3.new(2, -1.7, -6.4), v:Lerp(Sol.lugar(now, v + FOOT) - FOOT, 0.5), 82
	elseif t < 6.98 then -- encosta nele
		return v + Vector3.new(-13 - 1.5 * part(6.5, 6.98), -1.4, -1.5 + 1.5 * part(6.2, 6.98)), v + Vector3.new(0, 2.6, 0), 70
	elseif t < 8.95 then -- de lado: o machado erguido, o salto, o corte e a explosao
		local out = 1 - (1 - part(8.05, 8.95)) ^ 3
		return Vector3.new(-21 - 9 * out, 1 + 4 * out, -9 - 1 * out), Vector3.new(0, 3 + 2.5 * out, -10.5 - 1.5 * out), 64 + 8 * out
	end
	local near = smooth(part(8.95, 10.25))
	return v + Vector3.new(-16 + 8 * near, 1.4 - 1.2 * near, 3.5 - 8 * near), v + Vector3.new(0, -1.9 * near + 1.8 * smooth(part(10.25, 11.25)), 0), 64 - 8 * near
end
-- Sete Sombras: o jogador some, a roda de olhos, os cortes vistos do alto, ele de costas guardando as laminas, o estouro, queda.
local function shadows(t: number, s: State): (Vector3, Vector3, number)
	local function part(from: number, to: number): number
		return math.clamp((t - from) / (to - from), 0, 1)
	end
	local v = s.base:PointToObjectSpace(s.seen)
	local hub = Vector3.new(0, 0, -10)
	if t < 0.9 then
		return v + Vector3.new(2.8, 0.9, -5.2 - part(0, 0.9)), Vector3.new(0, 0.3, 0), 58
	elseif t < 2.08 then
		local u = part(0.9, 2.08)
		return hub + polar(152 - 34 * u, 18 - 1.5 * u, 2.2 + 1.2 * u), hub + Vector3.new(0, 0.2, 0), 58
	elseif t < 3.42 then
		local u = part(2.08, 3.42)
		return hub + polar(-70 - 26 * u, 15 - 1.5 * u, 8 - 2 * u), hub + Vector3.new(0, 0.2, 0), 60
	elseif t < 4.62 then
		local u = part(3.42, 4.5)
		return Vector3.new(4.6 - 0.4 * u, 0.9, -22.4 + 0.5 * u), Vector3.new(-0.7, 1, -14), 56 - 7 * u
	elseif t < 5.7 then
		local out = 1 - (1 - part(4.62, 5.7)) ^ 3
		return Vector3.new(-17 - 5 * out, 0.5 + 3 * out, -12), Vector3.new(0, 3 + 1.5 * out, -12), 66 + 6 * out
	end
	local near = smooth(part(5.7, 6.8))
	return v + Vector3.new(-16 + 8 * near, 1.4 - 1.2 * near, -3.5 + 1 * near), v + Vector3.new(0, -1.9 * near + 1.8 * smooth(part(6.7, 7.7)), 0), 64 - 8 * near
end
-- Asas do Inverno: o gelo sobe no alvo, as asas se abrem, o voo, o dragao atras dele, o mergulho, o cristal, silencio de costas, o estilhaco.
local function winter(t: number, s: State): (Vector3, Vector3, number)
	local function part(from: number, to: number): number
		return math.clamp((t - from) / (to - from), 0, 1)
	end
	local v = s.base:PointToObjectSpace(s.seen)
	if t < 0.9 then
		return v + Vector3.new(7.2 - 1.4 * part(0, 0.9), -1.2, 1.5), v + Vector3.new(0, -0.3, 0), 58
	elseif t < 2 then -- de frente e de baixo: as asas enchem a tela
		local u = 1 - (1 - part(0.9, 2)) ^ 3
		return Vector3.new(-1.6 + 0.8 * u, -2, -5.5 - 2.9 * u), Vector3.new(0, 1 + 1.6 * u, 0), 62 + 12 * u
	elseif t < 2.66 then -- sobe com ele
		local u = smooth(part(2, 2.66))
		return Vector3.new(9 + 2 * u, -2.2 + 2 * u, -9 - u), Vector3.new(0, 2 + 7.5 * u, 0), 72
	elseif t < 3.72 then -- o floco no ceu e o dragao em volta dele
		local u = part(2.66, 3.72)
		return Vector3.new(-4.5 + 6 * u, 5.2 - 0.6 * u, -18 + 1.5 * u), Vector3.new(0, 10.6, 0), 70
	elseif t < 4.13 then -- o mergulho, visto de tras do alvo
		return v + Vector3.new(4.6, -1.6, -7), v + Vector3.new(-0.6, 4.6, 4), 82
	elseif t < 4.72 then
		local out = 1 - (1 - part(4.13, 4.72)) ^ 3
		return Vector3.new(-17 - 4 * out, 1 + out, -8), Vector3.new(0, 3.4, -10.5), 70
	elseif t < 5.46 then -- ele de costas para o cristal
		local u = part(4.72, 5.46)
		return Vector3.new(7.2 - 0.5 * u, -0.9, 6.6 - 0.5 * u), Vector3.new(1.5, 2.1, -1.8), 60
	elseif t < 6.6 then
		local out = 1 - (1 - part(5.46, 6.6)) ^ 3
		return Vector3.new(-18 - 5 * out, 1 + 3 * out, -5 - 2 * out), Vector3.new(0, 3.5 + 1.5 * out, -10 - 2 * out), 70
	end
	local near = smooth(part(6.6, 7.7))
	return v + Vector3.new(-16 + 8 * near, 1.4 - 1.2 * near, 3.5 - 8 * near), v + Vector3.new(0, -1.9 * near + 1.8 * smooth(part(7.5, 8.5)), 0), 64 - 8 * near
end
-- Noite Cheia: o alvo preso, as quatro ceifas por cima do ombro, o impulso, a silhueta diante da lua, o mergulho de lado, ele de costas
-- para tudo, a lua se partindo, queda.
local function moonlight(t: number, s: State): (Vector3, Vector3, number)
	local function part(from: number, to: number): number
		return math.clamp((t - from) / (to - from), 0, 1)
	end
	local v = s.base:PointToObjectSpace(s.seen)
	if t < 0.8 then
		return v + Vector3.new(3.6, -1.1, 6.4 - 1.2 * part(0, 0.8)), v + Vector3.new(0, -0.2, 0), 56
	elseif t < 2.56 then
		local u = part(0.8, 2.56)
		return Vector3.new(6.8 - 11.6 * smooth(u), 1.9 + 0.7 * u, 8.2 - 0.6 * u), Vector3.new(0.8 - 1.6 * u, 2.9, -9), 64
	elseif t < 2.92 then
		local u = smooth(part(2.64, 2.92))
		return Vector3.new(-4.6, -2.3, -7.4), Vector3.new(0, 0.2 + 6.5 * u, 0), 66
	elseif t < 4.14 then
		local u = part(2.92, 4.14)
		return Vector3.new(1.5 - 1.1 * u, 2.4 + 0.5 * u, -27.5 + 1.8 * u), Vector3.new(0, 13.2, 0), 46 - 5 * u
	elseif t < 4.54 then
		return Vector3.new(-18, 0.6, -10.5), Vector3.new(0, 3.2, -9.5), 68
	elseif t < 6 then
		local near, out = part(4.54, 5), 1 - (1 - part(5, 6)) ^ 3
		return Vector3.new(2.7 - 0.3 * near + 1.2 * out, -1.5 - 0.3 * out, -24 + 0.5 * near - 3.5 * out), Vector3.new(-0.4, 2 + 1.7 * out, -14), 62 + 8 * out
	end
	local near = smooth(part(6, 7.3))
	return v + Vector3.new(-13 + 5 * near, 1.2 - 1.1 * near, 3.5 - 6 * near), v + Vector3.new(0, -1.9 * near, 0), 62 - 8 * near
end
-- Ultimo Fio: o alvo sobe preso pelos fios, a estrela costurada vista do alto, ele de joelhos e de costas, a tesoura gigante por cima dos
-- dois, as laminas fechando na linha, o rosto dele no silencio, os cortes, queda.
local function fate(t: number, s: State): (Vector3, Vector3, number)
	local function part(from: number, to: number): number
		return math.clamp((t - from) / (to - from), 0, 1)
	end
	local v = s.base:PointToObjectSpace(s.seen)
	if t < 0.92 then
		local u = smooth(part(0.2, 0.92))
		return Vector3.new(v.X + 6.6 - 0.8 * u, -2.2, v.Z + 4.2 + 1.4 * u), v + Vector3.new(0, 0.2 + 1.5 * u, 0), 62
	elseif t < 2.5 then
		local u = part(0.92, 2.5)
		return Vector3.new(0, 0, -12) + polar(34 - 40 * smooth(u), 19.5 - 2 * u, 16.5 - 2.5 * u), Vector3.new(0, 1.4, -11), 64
	elseif t < 3.2 then
		local u = part(2.5, 3.2)
		return Vector3.new(-2.5 + 0.3 * u, -1.9, 6.6 - 0.7 * u), Vector3.new(0.3, -0.7 + 0.5 * u, 0), 54
	elseif t < 4.24 then
		local u = smooth(part(3.2, 4.24))
		return Vector3.new(6.6 + 1 * u, -2.3, 9.6 + 2.4 * u), Vector3.new(2.4, 5.7 + 0.6 * u, -8), 70 -- de lado: a tesoura dele nao tapa o alvo
	elseif t < 4.6 then
		return Vector3.new(-2.6, 7, 1.2), Vector3.new(0.6, 10.8, -12), 62
	elseif t < 6 then
		local near, out = part(4.6, 5), 1 - (1 - part(5, 6)) ^ 3
		return Vector3.new(4.5 - 0.3 * near + 4.2 * out, 0.5 - 0.1 * near + 0.4 * out, 4.4 - 0.3 * near + 5.4 * out), Vector3.new(-0.5 - 0.4 * out, 1.3 + 0.8 * out, -4), 58 + 8 * out
	end
	local near = smooth(part(6, 7.3))
	return v + Vector3.new(-12 + 5 * near, 1.2 - 1.1 * near, 4.5 - 7 * near), v + Vector3.new(0, -1.9 * near, 0), 62 - 8 * near
end
-- Bigorna do Ceu: a bigorna ergue o alvo, ele chama a nuvem, as tres batidas de lado, o salto, a silhueta debaixo da nuvem, a queda, do chao
-- o martelo do ceu caindo, a coluna de raio de longe, queda.
local function thunder(t: number, s: State): (Vector3, Vector3, number)
	local function part(from: number, to: number): number
		return math.clamp((t - from) / (to - from), 0, 1)
	end
	local v = s.base:PointToObjectSpace(s.seen)
	if t < 0.72 then
		local u = smooth(part(0, 0.72))
		return Vector3.new(v.X + 8.2 - 0.8 * u, 0.9 + 0.5 * v.Y, v.Z + 8.6 - 0.8 * u), Vector3.new(v.X, v.Y - 1.3, v.Z), 62
	elseif t < 1.16 then
		local u = part(0.72, 1.16)
		return Vector3.new(-3.4, -2.2, -7.4 - 0.4 * u), Vector3.new(0.6, 6.4 + 1.6 * u, -0.5), 82
	elseif t < 2.5 then
		local u = part(1.16, 2.5)
		return Vector3.new(9.2 - 3.4 * u, 4.2 + 0.8 * u, 4.2 + 1.8 * u), Vector3.new(-0.5, 1.7 + 0.4 * u, -7), 70
	elseif t < 2.94 then
		local u = smooth(part(2.66, 2.94))
		return Vector3.new(7, -2.2, 5.5), Vector3.new(0, 0.2 + 8 * u, -1), 70
	elseif t < 4.04 then
		local u = part(2.94, 4.04)
		return Vector3.new(2.6 - 1.4 * u, 1 + 0.6 * u, -25 + 2 * u), Vector3.new(0, 13.4, 0), 50 - 5 * u
	elseif t < 4.56 then
		return Vector3.new(-18, 1.2, -10), Vector3.new(0, 5, -8.4), 68
	elseif t < 5.06 then
		local u = part(4.56, 5.06)
		return Vector3.new(6.6 - 0.5 * u, -2.3, -20.5 + 0.5 * u), Vector3.new(-0.8, 7.6 - 1.6 * u, -10.6), 78
	elseif t < 6.1 then
		local out = 1 - (1 - part(5.06, 6.1)) ^ 3
		return Vector3.new(15 + 7 * out, 1.4 + 2.4 * out, -2 + 5 * out), Vector3.new(0, 6.5 + 1 * out, -11), 70 + 6 * out
	end
	local near = smooth(part(6.1, 7.4))
	return v + Vector3.new(-13 + 5 * near, 1.2 - 1.1 * near, 3.5 - 6 * near), v + Vector3.new(0, -1.9 * near, 0), 62 - 8 * near
end
-- Dia em Chamas: o alvo preso no fogo, o rosto atras da lamina, a espada cravada, do alto a volta de fogo se fechando, de frente o calor
-- entrando no ferro, a espada que sai branca, de baixo a labareda que sobe ao ceu, o corte de lado, do alto a volta partida ao meio, a
-- espada no ombro, o alvo caido.
local function daybreak(t: number, s: State): (Vector3, Vector3, number)
	local function part(from: number, to: number): number
		return math.clamp((t - from) / (to - from), 0, 1)
	end
	local v = s.base:PointToObjectSpace(s.seen)
	if t < 0.7 then
		local u = smooth(part(0, 0.7))
		return Vector3.new(v.X + 7.6 - 0.8 * u, 0.6 + 0.5 * v.Y, v.Z + 8.4 - 0.8 * u), Vector3.new(v.X, v.Y - 0.8, v.Z), 62
	elseif t < 1.2 then
		local u = part(0.7, 1.2)
		return Vector3.new(-3.2 + 0.4 * u, -0.6, -8.4 + 0.7 * u), Vector3.new(0.2, 3, -0.6), 66
	elseif t < 1.62 then
		return Vector3.new(8.4, -1.7, -5.6), Vector3.new(0, 0.3, -2.2), 68
	elseif t < 2.5 then
		local u = smooth(part(1.62, 2.5))
		return Vector3.new(11 - 2 * u, 8 + 5 * u, 6 + 2 * u), Vector3.new(0, -2.6, -10.5), 72
	elseif t < 3.46 then
		local u = part(2.5, 3.46)
		return Vector3.new(5.6 - 1.2 * u, -1.5, -8.6 + 1.3 * u), Vector3.new(0, 0.5, -1.6), 66 - 8 * u
	elseif t < 3.84 then
		return Vector3.new(-8, -1.4, -8.6), Vector3.new(0.3, 1.2 + 1.6 * part(3.46, 3.84), -1.2), 68
	elseif t < 4.84 then
		local u = smooth(part(3.84, 4.84))
		return Vector3.new(10.5 - 1.5 * u, -2.3, -10 + 1 * u), Vector3.new(0, 7.5 + 3.5 * u, 1), 90
	elseif t < 5.16 then
		return Vector3.new(20, 2.6, -8.5), Vector3.new(0, 4, -8.5), 74
	elseif t < 6.3 then
		local out = 1 - (1 - part(5.16, 6.3)) ^ 3
		return Vector3.new(2, 13 + 5 * out, 8 + 4 * out), Vector3.new(0, -2, -15), 72 + 4 * out
	elseif t < 7.5 then
		local u = part(6.3, 7.5)
		return Vector3.new(-3.4 + 0.5 * u, -1.5 + 0.3 * u, -7.8 + 0.6 * u), Vector3.new(0.3, 0.7, -0.4), 56
	end
	local near = smooth(part(7.5, 8.3))
	return v + Vector3.new(-12 + 3 * near, 1.2 - 0.6 * near, 3.5 - 3 * near), v + Vector3.new(0, -1.5, 0), 60 - 5 * near
end
-- Redemoinho: o chao que vira agua nos pes do alvo, ele se agacha, o mar que sobe em volta, a corrida pela tromba com a camera junto, o
-- silencio la em cima visto de baixo, o mergulho de longe, as ondas que se fecham, o jato, queda.
local function tide(t: number, s: State): (Vector3, Vector3, number)
	local function part(from: number, to: number): number
		return math.clamp((t - from) / (to - from), 0, 1)
	end
	local v = s.base:PointToObjectSpace(s.seen)
	if t < 0.74 then
		local u = smooth(part(0, 0.74))
		return Vector3.new(v.X - 7.6 + 0.8 * u, -0.4 + 1.6 * u, v.Z + 8.4 - 0.8 * u), Vector3.new(v.X, v.Y - 1.7, v.Z), 64
	elseif t < 1.3 then
		local u = part(0.74, 1.3)
		return Vector3.new(3.6, -2, -7.8 - 0.6 * u), Vector3.new(0.2, 1 + 0.9 * u, 0), 70
	elseif t < 2.24 then
		local u = smooth(part(1.3, 2.24))
		return Vector3.new(11.8 - 0.8 * u, -1.5 + 0.6 * u, -20 + 0.8 * u), Vector3.new(-1.5, 3.2 + 2.6 * u, -5.5), 86
	elseif t < 3.62 then
		local torso = character:FindFirstChild("Torso") :: BasePart?
		local me = if torso then s.base:PointToObjectSpace(torso.Position) else Vector3.zero
		local a = math.rad(34 - 273 * part(2.34, 3.58)) -- na frente de quem corre: o tridente vem atras do corpo
		return Vector3.new(14 * math.cos(a), me.Y - 0.6, -12 + 14 * math.sin(a)), me + Vector3.new(0, 0.8, 0), 78
	elseif t < 4.18 then
		local u = part(3.62, 4.18)
		return Vector3.new(7.4 - 0.8 * u, 7.5 + 0.8 * u, -20.5 + 0.8 * u), Vector3.new(0, 18, -11.4), 74 - 6 * u
	elseif t < 4.48 then
		return Vector3.new(-11.6, 2.4, -6), Vector3.new(0, 7.2, -11.4), 88
	elseif t < 5.04 then
		local u = part(4.48, 5.04)
		return Vector3.new(7.4 - 0.7 * u, -2.2, -19 + 0.8 * u), Vector3.new(-0.4, 2.2 + 0.8 * u, -11), 80
	elseif t < 6.1 then
		local out = 1 - (1 - part(5.04, 6.1)) ^ 3
		return Vector3.new(21 + 10 * out, 3 + 5 * out, 1 + 7 * out), Vector3.new(0, 8.5 + 1.5 * out, -12), 74 + 4 * out
	end
	local near = smooth(part(6.1, 7.4))
	return v + Vector3.new(-13 + 5 * near, 1.2 - 1.1 * near, 3.5 - 6 * near), v + Vector3.new(0, -1.9 * near, 0), 62 - 8 * near
end
-- Por cima do ombro da pessoa, com o chefe parado la no fundo: a camera avanca devagar.
local function arrival(s: State, u: number, high: number): (Vector3, Vector3, number)
	local back = (s.spot * FLAT).Unit
	local side = Vector3.new(back.Z, 0, -back.X)
	return s.spot + back * (10 - 3.4 * smooth(u)) + side * 3.1 + Vector3.new(0, 0.9 + 0.5 * u, 0), Vector3.new(0, high, 0), 46 - 5 * u
end
-- Rei Oco: ao longe, a brasa subindo pela espada, o rosto que se ergue, a espada arrancada do chao, o talho. Medidas no tamanho 1
local function king(t: number, s: State): (Vector3, Vector3, number)
	local k = s.scale or 1
	local function part(from: number, to: number): number
		return math.clamp((t - from) / (to - from), 0, 1)
	end
	if t < 2.1 then
		return arrival(s, part(0, 2.1), 0.5 * k)
	elseif t < 3.9 then
		local u = smooth(part(2.1, 3.9))
		return Vector3.new(5 - 1 * u, -2.5 + 2 * u, -3.4 - 1.2 * u) * k, Vector3.new(0.5, -2 + 1.9 * u, -1.3) * k, 44
	elseif t < 5.35 then
		local u = smooth(part(3.9, 5.35))
		return Vector3.new(-1.9 + 0.8 * u, -0.1 + 0.8 * u, -5.6 + 0.9 * u) * k, Vector3.new(0, 1.35 + 0.35 * u, -0.4) * k, 38
	elseif t < 7.35 then
		local u = part(5.35, 7.35)
		local rise = smooth(part(5.8, 6.8))
		return Vector3.new(4.4 + 1.6 * u, -2.5, -7.4 - 2.2 * u) * k, Vector3.new(0.4, 0.2 + 2.6 * rise, -0.4) * k, 58 + 8 * rise
	end
	local out = 1 - (1 - part(7.35, 9.3)) ^ 3
	return Vector3.new(-2.4 - 1.4 * out, -1.5 + 0.6 * out, -9.5 - 5 * out) * k, Vector3.new(0, 1.1, 0) * k, 56
end
-- Skarn: o monte de neve ao longe, o focinho, a garra no gelo, ele se erguendo, visto das costas com a pessoa la embaixo, o uivo
local function howler(t: number, s: State): (Vector3, Vector3, number)
	local k = s.scale or 1
	local function part(from: number, to: number): number
		return math.clamp((t - from) / (to - from), 0, 1)
	end
	local v = s.base:PointToObjectSpace(s.seen)
	if t < 2.1 then
		return arrival(s, part(0, 2.1), -1 * k)
	elseif t < 3.66 then
		local u = smooth(part(2.1, 3.66))
		return v + Vector3.new(3.9 - 0.7 * u, -0.2 + 0.5 * u, -3.6 + 0.4 * u) * k, v + Vector3.new(0, -0.1, -0.5) * k, 44
	elseif t < 4.5 then
		local u = part(3.66, 4.5)
		return Vector3.new(-5 - 0.3 * u, -2.5, -6.6 - 0.3 * u) * k, Vector3.new(-1, -1.7, -2.2) * k, 48
	elseif t < 6.1 then
		local u = smooth(part(4.5, 6.1))
		return polar(40 - 16 * u, 8.2 + 0.6 * u, -2.6) * k, Vector3.new(0, -1.3 + 1.5 * u, -1.2) * k, 54
	elseif t < 7.3 then
		local u = smooth(part(6.1, 7.3))
		return Vector3.new(6 - 0.8 * u, 1.6 + 1.2 * u, 5.4 + 0.8 * u) * k, Vector3.new(-0.6, 0.5, -3) * k, 58 -- de lado: a cauda fica ao fundo, sem tapar o corpo
	elseif t < 8.35 then
		local u = part(7.3, 8.35)
		return Vector3.new(1.3, -2, -7.6 - 0.5 * u) * k, Vector3.new(0, 0.6 - 0.6 * u, -1) * k, 54
	end
	local out = 1 - (1 - part(8.35, 10.4)) ^ 3
	return Vector3.new(-3 - 1.4 * out, -2.6 + 0.4 * out, -7.2 - 3.6 * out) * k, Vector3.new(0, 1.9 + 0.3 * out, 0) * k, 62
end
local SHOTS: { [string]: (number, State) -> (Vector3, Vector3, number) } = { VooDaFenix = phoenix, ReiOco = king, Uivo = howler, Ruina = shot, Cortejo = funeral, FimDoCeu = heaven, QuedaDoFalcao = falcon, JuizoDaMontanha = judgment, SeteSombras = shadows, AsasDoInverno = winter, NoiteCheia = moonlight, UltimoFio = fate, BigornaDoCeu = thunder, DiaEmChamas = daybreak, Redemoinho = tide }

-- Recebe o enquadramento normal e devolve o da cena (ou o proprio, fora dela).
function Cena.enquadrar(normal: CFrame, normalFov: number, shake: CFrame, ignore: { Instance }): (CFrame, number)
	local s = state
	if not s then
		return normal, normalFov
	end
	local now = os.clock()
	local t = now - s.start
	if s.victim and s.victim.Parent then
		s.seen = s.seen:Lerp(s.victim.Position, 1 - math.exp(-14 * (now - s.last)))
	end
	s.last = now
	local stop = ENDS[s.name]
	if t > stop + BLEND then
		state = nil
		return normal, normalFov
	elseif t > stop then
		if character:GetAttribute("Cena") then
			character:SetAttribute("Cena", nil)
			bars(false)
		end
		-- misturar os dois lugares atravessaria os corpos: corta um pouco mais longe e chega perto
		local away = (1 - (t - stop) / BLEND) ^ 3
		return normal * CFrame.new(0.6 * away, 0.8 * away, 3.5 * away), normalFov
	end

	local place, target, fov = SHOTS[s.name](t, s)
	local from, to = s.base * target, s.base * place
	to = Vector3.new(to.X, math.max(to.Y, s.floor + 0.35), to.Z)
	local params = RaycastParams.new()
	params.FilterType, params.FilterDescendantsInstances = Enum.RaycastFilterType.Exclude, ignore
	params:AddToFilter(CollectionService:GetTagged("Alvo"))
	for _, item in workspace:GetChildren() do
		if item.Name == "Efeito" and item:IsA("Folder") then -- atores da cena: o Humanoid religa a colisao deles
			params:AddToFilter(item)
		end
	end
	local hit = workspace:Spherecast(from, 0.3, to - from, params)
	if hit and hit.Distance > 2 then
		to = from + (to - from).Unit * hit.Distance
	end
	return CFrame.lookAt(to, from) * shake, fov
end

return Cena
