--!strict
-- Cena da skill Ruina, que so comeca se o raio da abertura pegar alguem: os planos de camera (descarga correndo ate
-- o alvo, alvo jogado para cima, carga, explosao, alvo preso no ar, lamina, golpe, queda) e as faixas pretas.
-- Movimento chama iniciar(); CameraOmbro pergunta o enquadramento a cada quadro.
-- Destino: StarterPlayer.StarterCharacterScripts

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local Cena = {}

local player = Players.LocalPlayer
local character = script.Parent :: Model

-- segundos desde o comeco da cena; o golpe sai em 4.4, como em Movimento e Combate
local SURGE, LAUNCH, FACE, BURST, VICTIM, BLADE, SLAM, FALL = 0.08, 0.6, 1.35, 2.2, 3.1, 3.6, 4.2, 5.15
local END = 8 -- quando o alvo termina de se levantar
local BLEND = 0.7 -- volta para a camera normal: corta e assenta

-- spot = onde o alvo estava quando o raio o pegou, no espaco do personagem
type State = { start: number, base: CFrame, victim: BasePart?, seen: Vector3, spot: Vector3, last: number, floor: number }
local state: State? = nil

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

-- victim = corpo que o raio pegou (nil se ainda nao carregou neste cliente)
function Cena.iniciar(root: BasePart, victim: BasePart?)
	local look = (root.CFrame.LookVector * Vector3.new(1, 0, 1)).Unit
	local seen = if victim then victim.Position else root.Position + look * 13
	local way = (seen - root.Position) * Vector3.new(1, 0, 1)
	if way.Magnitude > 0.5 then
		look = way.Unit -- a cena inteira acontece na linha entre os dois
	end
	local now = os.clock()
	local base = CFrame.lookAt(root.Position, root.Position + look)
	state = { start = now, base = base, victim = victim, seen = seen, spot = base:PointToObjectSpace(seen), last = now, floor = root.Position.Y - 3 }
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
	return s ~= nil and os.clock() - s.start < END
end

-- Para onde o personagem olha durante a cena (radianos em Y), ou nil fora dela.
function Cena.rumo(): number?
	if state and Cena.ativa() then
		local _, yaw = state.base:ToOrientation()
		return yaw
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
	local stop = END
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

	local place, target, fov = shot(t, s)
	local from, to = s.base * target, s.base * place
	to = Vector3.new(to.X, math.max(to.Y, s.floor + 0.35), to.Z)
	local params = RaycastParams.new()
	params.FilterType, params.FilterDescendantsInstances = Enum.RaycastFilterType.Exclude, ignore
	local hit = workspace:Spherecast(from, 0.3, to - from, params)
	if hit and hit.Distance > 2 then
		to = from + (to - from).Unit * hit.Distance
	end
	return CFrame.lookAt(to, from) * shake, fov
end

return Cena
