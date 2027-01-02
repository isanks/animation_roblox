--!strict
-- VFX da skill Selo: a mao esquerda junta energia (carga), atira uma corrente (corrente) e, em quem ela pegar,
-- um circulo se fecha no chao com quatro correntes esticadas ate o corpo (prender), que no fim se partem.
-- Destino: ReplicatedStorage.VFX

local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Energia = require(ReplicatedStorage:WaitForChild("Energia") :: ModuleScript) :: any
local base = (require(script.Parent:WaitForChild("Efeitos") :: ModuleScript) :: any).util
local util = (require(script.Parent:WaitForChild("EfeitosEclipse") :: ModuleScript) :: any).util
local Ataques = require(script.Parent:WaitForChild("EfeitosArmas") :: ModuleScript) :: any
local newAnchor, newArc, setArc = base.newAnchor, base.newArc, base.setArc
local animate, easeOut, smooth = base.animate, base.easeOut, base.smooth
local rnd, show, face, fadeTo = util.rnd, util.show, util.face, util.fadeTo

local Selo = {}

local FULL = math.pi * 2
local REACH, SPEED, WIDTH = 32, 85, 5 -- iguais aos de Combate
local LINK = 0.95 -- distancia entre os elos
local WHITE = Color3.new(1, 1, 1)
local GOLD, PALE, AMBER = Color3.fromRGB(255, 190, 60), Color3.fromRGB(255, 236, 170), Color3.fromRGB(255, 130, 20)

local LINK_LIGHT, LINK_DARK = Color3.fromRGB(255, 196, 104), Color3.fromRGB(236, 120, 14) -- neon clareia: cores mais fechadas
local THROWN = 1.5 -- tamanho dos elos da corrente atirada

local random = Random.new()

local function handOf(root: BasePart): Vector3
	local arm = root.Parent and root.Parent:FindFirstChild("Left Arm")
	return if arm and arm:IsA("BasePart") then arm.CFrame * Vector3.new(0, -1.1, 0) else root.Position
end

-- Elos entre dois pontos, um de lado e o outro em pe. sag = quanto a corrente pesa no meio.
local function layChain(links: { MeshPart }, from: Vector3, to: Vector3, size: number, alpha: number, sag: number, roll: number)
	local length = (to - from).Magnitude
	local step = LINK * size
	local shown = math.min(#links, math.floor(length / step))
	for i, link in links do
		if i > shown or length < 0.1 then
			link.Transparency = 1
			continue
		end
		-- contados a partir da ponta: a corrente parece ser puxada para fora da mao
		local function at(f: number): Vector3
			return to:Lerp(from, f) - Vector3.yAxis * sag * 4 * f * (1 - f)
		end
		local f0, f1 = (i - 1) / (length / step), i / (length / step)
		local a, b = at(f0), at(f1)
		link.Size = Vector3.new(0.62, 0.8, 1.42) * size
		link.CFrame = CFrame.lookAt((a + b) / 2, b, if math.abs((b - a).Unit.Y) > 0.95 then Vector3.xAxis else Vector3.yAxis) * CFrame.Angles(0, 0, roll + i * math.pi / 2)
		Energia.alpha(link, alpha)
	end
end

local function newChain(parent: Instance, count: number, tint: string): { MeshPart }
	local links = {}
	local own = tint ~= "selo" and Ataques.CORES[tint] -- corrente na cor da arma
	local light, dark = own or LINK_LIGHT, if own then own:Lerp(Color3.new(), 0.3) else LINK_DARK
	for i = 1, count do
		links[i] = Energia.elo(parent, if i % 2 == 0 then dark else light)
	end
	return links
end

Selo.util = { newChain = newChain, layChain = layChain } -- usadas tambem por EfeitosLanterna

-- Estouro curto de faiscas em todas as direcoes.
local function newBurst(anchor: Part, count: number, reach: number, vivid: Color3, dark: Color3)
	local list = {}
	for i = 1, count do
		local color = ({ WHITE, vivid, dark })[i % 3 + 1]
		list[i] = { s = util.newStreak(anchor, color, if color == WHITE then vivid else color), dir = random:NextUnitVector(), reach = rnd(reach * 0.4, reach), width = rnd(0.06, 0.22), life = rnd(0.25, 0.55) }
	end
	return function(center: Vector3, t: number)
		for _, p in list do
			local u = math.clamp(t / p.life, 0, 1)
			local out = easeOut(u)
			p.s.a.Position, p.s.b.Position = center + p.dir * p.reach * out * smooth(u) * 0.9, center + p.dir * p.reach * out
			p.s.beam.Width0, p.s.beam.Width1 = p.width * (1 - u), 0
			local shown = if t < 0 then 0 else 1 - smooth((u - 0.3) / 0.7)
			fadeTo(p.s.beam, 0.95 * shown, 0.35 * shown)
		end
	end
end

-- Carga: a energia se junta na palma e um circulo pequeno gira em volta do punho.
function Selo.carga(character: Model, duration: number): () -> ()
	local tint, PALE, GOLD, AMBER = Ataques.tinta(character, "selo", PALE, GOLD, AMBER)
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart
	local air = newAnchor(CFrame.identity)
	local ring = newAnchor(CFrame.identity)
	local arcs = { newArc(ring, 6, false), newArc(ring, 6, false), newArc(ring, 4, false) }
	for i, arc in arcs do
		util.dimArc(arc, if i == 1 then GOLD elseif i == 2 then AMBER else PALE)
	end
	local flare = Energia.peca(air, "plano", "estrela_" .. tint)
	local strokes = { Energia.peca(air, "arco", "fita_" .. tint), Energia.peca(air, "arco", "fita_" .. Energia.escura(tint)) }
	local pulled = {}
	for i = 1, 16 do
		pulled[i] = { s = util.newStreak(air, if i % 3 == 0 then WHITE else GOLD, AMBER), dir = random:NextUnitVector(), phase = rnd(0, 1), reach = rnd(2.2, 4.5), width = rnd(0.04, 0.11) }
	end
	local light = util.newLight(air, GOLD, 14)
	air.Parent, ring.Parent = workspace, workspace

	local stoppedAt: number? = nil
	animate(duration + 0.16, function(t)
		local x = math.min(t / duration, 1)
		local level = smooth(t / 0.1) * (1 - smooth((t - duration) / 0.14))
		if stoppedAt then
			level *= 1 - smooth((t - stoppedAt) / 0.12)
		elseif not root.Parent then
			stoppedAt = t
		end
		local hand = handOf(root)
		air.Position = hand
		ring.CFrame = root.CFrame.Rotation + hand + root.CFrame.LookVector * 0.5
		for i, arc in arcs do
			local turn = t * (if i == 2 then -9 else 7) + i
			setArc(arc, (if i == 3 then 1.9 else 1.1 + 0.3 * i) * (1.5 - 0.5 * easeOut(t / 0.2)), turn, turn + FULL * 0.8, function(f)
				return (if i == 3 then 0.08 else 0.3) * math.sin(f * math.pi)
			end, function()
				return 0.9 * level
			end)
		end
		face(flare, hand, 1 + 3.2 * x, t * 3, level)
		for i, part in strokes do
			local wide = (3.6 - i * 0.5) * (1.3 - 0.3 * x)
			show(part, root.CFrame.Rotation * CFrame.Angles(math.pi / 2, t * 11 * (if i == 1 then 1 else -1), 0) + hand, Vector3.new(wide, wide * 0.6, wide), 0.9 * level)
		end
		for _, p in pulled do
			local u = (t * 3.4 + p.phase) % 1
			p.s.a.Position, p.s.b.Position = p.dir * p.reach * (1 - easeOut(u)), p.dir * p.reach * (1 - u * 0.6)
			p.s.beam.Width0, p.s.beam.Width1 = p.width, 0
			fadeTo(p.s.beam, 0.85 * level * smooth(u / 0.25) * (1 - smooth((u - 0.7) / 0.3)), 0)
		end
		light.Brightness = 1.6 * level * x
	end)
	Debris:AddItem(air, duration + 0.3)
	Debris:AddItem(ring, duration + 0.3)
	local start = os.clock()
	return function()
		stoppedAt = stoppedAt or os.clock() - start
	end
end

-- A corrente sai da mao e corre para a frente; se encostar em alguem, estica e so entao se desfaz.
function Selo.corrente(root: BasePart)
	local tint, _, GOLD, AMBER = Ataques.tinta(root.Parent, "selo", PALE, GOLD, AMBER)
	local look = (root.CFrame.LookVector * Vector3.new(1, 0, 1)).Unit
	local frame = CFrame.lookAt(root.Position, root.Position + look)
	local params = RaycastParams.new()
	local ignore: { Instance } = { root.Parent :: Instance }
	for _, model in CollectionService:GetTagged("Alvo") do
		table.insert(ignore, model)
	end
	params.FilterType, params.FilterDescendantsInstances = Enum.RaycastFilterType.Exclude, ignore
	local wall = workspace:Raycast(root.Position, look * REACH, params)
	local reach = if wall then wall.Distance else REACH

	local anchor = newAnchor(CFrame.new(root.Position))
	local chain = newChain(anchor, math.ceil(REACH / LINK), tint)
	local flare, splash = Energia.peca(anchor, "plano", "estrela_" .. tint), Energia.peca(anchor, "plano", "estouro_" .. tint)
	local trail = { Energia.peca(anchor, "tubo", "tubo_" .. Energia.escura(tint)), Energia.peca(anchor, "tubo", "tubo_" .. tint) }
	local arcs = {}
	for i = 1, 4 do
		arcs[i] = Energia.raio(anchor, if i == 2 then Energia.escura(tint) else tint)
	end
	local sparkle = newBurst(anchor, 22, 5, GOLD, AMBER)
	local light = util.newLight(anchor, GOLD, 16)
	anchor.Parent = workspace

	local body: BasePart? = nil
	local stopAt, arrivedAt = reach, reach / SPEED
	local origin = root.Position
	local jitter, goals = 0, { Vector3.zero, Vector3.zero, Vector3.zero, Vector3.zero }
	animate(reach / SPEED + 0.75, function(t)
		local now = math.min(SPEED * t, stopAt)
		if not body and now < reach then
			for _, model in CollectionService:GetTagged("Alvo") do
				local part = model:FindFirstChild("HumanoidRootPart")
				if part and part:IsA("BasePart") and not model:GetAttribute("Derrotado") then
					local v = frame:PointToObjectSpace(part.Position)
					if math.abs(v.X) < WIDTH / 2 + 1 and v.Y > -4 and v.Y < 17 and v.Z < 0 and -v.Z < now + 1 then
						body, stopAt, arrivedAt = part, now, t
					end
				end
			end
		end
		local hand = handOf(root)
		local head = if body then body.Position else origin + look * now + Vector3.yAxis * 0.4
		local since = t - arrivedAt
		local live = 1 - smooth((since - (if body then 0.4 else 0.05)) / 0.3)
		-- sem ninguem, ela perde a forca e cai
		local drop = if body or since < 0 then 0 else 9 * since * since
		head -= Vector3.yAxis * math.min(drop, 2.8)
		layChain(chain, hand, head, THROWN, live, if since < 0 then 0.25 * math.sin(t * 40) else drop * 0.25, t * 3)
		local middle, length = (hand + head) / 2, (head - hand).Magnitude
		if length > 0.3 then
			for i, part in trail do
				local wide = if i == 1 then 2.1 else 1.5
				show(part, CFrame.lookAt(middle, head) * CFrame.Angles(0, 0, t * 12 * (if i == 1 then -1 else 1)), Vector3.new(wide, wide, length), 0.4 * (1 - smooth((t - 0.1) / 0.3)))
			end
		end
		face(flare, head, 4 + math.sin(t * 60), t * 8, if since < 0 then 1 else 1 - smooth(since / 0.25))
		face(splash, head, 3 + 6 * easeOut(since / 0.25), t, if body and since > 0 then 1 - smooth(since / 0.4) else 0)
		sparkle(head - origin, if body then since else -1)
		if t >= jitter then
			jitter = t + util.FLICKER
			for i in goals do
				goals[i] = random:NextUnitVector() * rnd(1.5, 3)
			end
		end
		for i, arc in arcs do
			Energia.esticar(arc, head, head - look * 2 + goals[i], 1.8, live)
		end
		light.Brightness = 1.5 * live
	end)
	Debris:AddItem(anchor, reach / SPEED + 0.9)
end

-- Em volta de quem foi pego, enquanto o atributo Travado existir (ele guarda a arma de quem prendeu). Roda em todos os clientes.
function Selo.prender(model: Model)
	local tint, PALE, GOLD, AMBER = Ataques.tinta(model:GetAttribute("Travado"), "selo", PALE, GOLD, AMBER)
	local body = model:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not body then
		return
	end
	local floorY = util.groundY(body) + 0.08
	local air = newAnchor(CFrame.new(body.Position)) -- sem rotacao: posicoes locais = mundo menos a origem
	local origin = body.Position
	local floor = newAnchor(CFrame.new(body.Position.X, floorY, body.Position.Z) * CFrame.Angles(-math.pi / 2, 0, 0))
	local arcs = {}
	for i, a in { { 4.6, 0.3, GOLD }, { 4, 0.1, PALE }, { 2.6, 0.18, AMBER }, { 4.6, 1.5, AMBER } } do
		arcs[i] = { arc = newArc(floor, 8, false), radius = a[1] :: number, width = a[2] :: number }
		util.dimArc(arcs[i].arc, a[3] :: Color3)
	end
	-- os tracos de dentro do selo: duas estrelas de quatro pontas
	local strokes = {}
	for i = 1, 8 do
		strokes[i] = util.newStreak(floor, GOLD, PALE)
	end
	local chains = {}
	for i = 1, 4 do
		local angle = (i - 0.5) * math.pi / 2
		local dir = Vector3.new(math.cos(angle), 0, math.sin(angle))
		chains[i] = { links = newChain(air, 9, tint), dir = dir, height = if i % 2 == 0 then 0.7 else -0.5, bolt = Energia.raio(air, if i == 2 then Energia.escura(tint) else tint) }
	end
	local wraps = { newChain(air, 11, tint), newChain(air, 11, tint) }
	local bands = { Energia.peca(air, "arco", "fita_" .. tint), Energia.peca(air, "arco", "fita_" .. Energia.escura(tint)) }
	local splash, flare = Energia.peca(air, "plano", "estouro_" .. tint), Energia.peca(air, "plano", "estrela_" .. tint)
	local shatter = newBurst(air, 34, 9, GOLD, AMBER)
	local light = util.newLight(air, GOLD, 15)
	air.Parent, floor.Parent = workspace, workspace

	local freeAt: number? = nil
	local LIMIT, BREAK = 12, 0.6
	local finished = false
	local function finish()
		if not finished then
			finished = true
			air:Destroy()
			floor:Destroy()
		end
	end
	animate(LIMIT, function(t)
		if finished then
			return
		end
		if not freeAt and (not model.Parent or not model:GetAttribute("Travado") or t > LIMIT - BREAK - 0.1) then
			freeAt = t
		end
		local since = if freeAt then t - freeAt else -1
		if since > BREAK then
			finish()
			return
		end
		local at = body.Position
		local level = smooth(t / 0.1) * (1 - smooth(since / 0.3))
		local close = easeOut(t / 0.25) -- as correntes saltam do chao e se fecham
		local struggle = math.sin(t * 21) * math.max(0, math.sin(t * 2.6)) -- o preso faz forca de tempos em tempos
		if since < 0 then
			floor.CFrame = CFrame.new(at.X, floorY, at.Z) * CFrame.Angles(-math.pi / 2, 0, 0)
		end
		for i, a in arcs do
			local turn = t * (if i % 2 == 0 then -0.9 else 0.6)
			setArc(a.arc, a.radius * (1.9 - 0.9 * close) * (1 + 0.5 * easeOut(since / 0.4)), turn, turn + FULL, function()
				return a.width
			end, function(f)
				return (if i == 4 then 0.12 else 0.75 + 0.2 * math.sin(f * FULL * 4 + t * 6)) * level
			end)
		end
		for i, s in strokes do
			local square = if i <= 4 then 0 else math.pi / 4
			local a0 = i * math.pi / 2 + square + t * (if i <= 4 then 0.6 else -0.9)
			local r = 4 * close
			s.a.Position = Vector3.new(math.cos(a0) * r, math.sin(a0) * r, 0)
			s.b.Position = Vector3.new(math.cos(a0 + math.pi / 2) * r, math.sin(a0 + math.pi / 2) * r, 0)
			s.beam.Width0, s.beam.Width1, s.beam.FaceCamera = 0.1, 0.1, false
			fadeTo(s.beam, 0.7 * level, 0.7 * level)
		end
		for i, c in chains do
			local foot = Vector3.new(at.X, floorY, at.Z) + c.dir * 4.4
			local target = at + Vector3.yAxis * (c.height + 0.1 * struggle) + c.dir * 0.8
			if since < 0 then
				layChain(c.links, foot, foot:Lerp(target, close), 0.72, level, 0.12 - 0.12 * math.abs(struggle), i)
			else
				-- partida: cada elo cai para um lado
				for k, link in c.links do
					link.CFrame += (c.dir * (4 + k) + Vector3.yAxis * (5 - 26 * since)) * 0.016
					Energia.alpha(link, if link.Transparency >= 1 then 0 else level)
				end
			end
			Energia.esticar(c.bolt, foot, target, 1.5, level * (if math.noise(t * 6, i * 3.1) > 0.05 then 0.9 else 0))
		end
		for i, links in wraps do
			for k, link in links do
				local angle = k / #links * FULL + t * 0.5 * (if i == 1 then 1 else -1)
				local radius = (1.55 + 1.6 * (1 - close)) + 5 * easeOut(since / 0.5)
				local tilt = CFrame.new(at + Vector3.yAxis * (if i == 1 then 0.45 else -0.35)) * CFrame.Angles(0, 0, if i == 1 then 0.22 else -0.25)
				link.Size = Vector3.new(0.48, 0.62, 1.15)
				link.CFrame = tilt * CFrame.Angles(0, -angle, 0) * CFrame.new(radius, 0, 0) * CFrame.Angles(0, 0, k * math.pi / 2)
				Energia.alpha(link, level)
			end
		end
		for i, part in bands do
			local wide = 5.6 - i * 0.7
			show(part, CFrame.new(at + Vector3.yAxis * (i - 1.6)) * CFrame.Angles(0, t * (if i == 1 then 5 else -4), 0), Vector3.new(wide, wide * 0.4, wide), 0.55 * level)
		end
		face(splash, at, 4 + 9 * easeOut(if since < 0 then t / 0.3 else since / 0.3), 1, if since < 0 then 1 - smooth(t / 0.35) else 1 - smooth(since / 0.35))
		face(flare, at, 7, t * 2, if since < 0 then 0 else 1 - smooth(since / 0.2))
		shatter(at - origin, since)
		light.Brightness = (0.8 + 0.3 * math.sin(t * 9)) * level
	end)
	Debris:AddItem(air, LIMIT + 0.2)
	Debris:AddItem(floor, LIMIT + 0.2)
end

return Selo
