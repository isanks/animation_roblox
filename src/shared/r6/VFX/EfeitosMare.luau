--!strict
-- Mare Funda: a onda que nasce atras da pessoa, cresce, se enrola enquanto corre e quebra em espuma. Tres camadas por onda: o corpo escuro, os fios
-- de agua que sobem para a crista e a espuma. Fica uma renda branca no chao, que some devagar.
-- Destino: ReplicatedStorage.VFX

local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Energia = require(ReplicatedStorage:WaitForChild("Energia") :: ModuleScript) :: any
local Sons = require(ReplicatedStorage:WaitForChild("Sons") :: ModuleScript) :: any
local util = (require(script.Parent:WaitForChild("Efeitos") :: ModuleScript) :: any).util
local cena = (require(script.Parent:WaitForChild("EfeitosChefes") :: ModuleScript) :: any).util
local pecas = (require(script.Parent:WaitForChild("EfeitosEclipse") :: ModuleScript) :: any).util
local newAnchor, animate, easeOut, smooth = util.newAnchor, util.animate, util.easeOut, util.smooth
local emitter, veil, wave = cena.emitter, cena.veil, cena.wave
local show, rnd = pecas.show, pecas.rnd

local V, C, rgb, PI = Vector3.new, CFrame.new, Color3.fromRGB, math.pi
local MIST = "rbxasset://textures/particles/smoke_main.dds"
local WATER, FOAM = rgb(70, 214, 214), rgb(232, 255, 252)
local FLAT = C() * CFrame.Angles(-PI / 2, 0, 0)

local Mare = {}

-- iguais aos do servidor: quanto leva para nascer, quanto corre e ate onde
local RISE, RUN, REACH = 0.16, 0.66, 27
local BREAK = 0.55 -- quanto leva para desabar

local function drops(parent: Instance, size: number, speed: number, set: ((ParticleEmitter) -> ())?): ParticleEmitter
	return emitter(parent, MIST, { FOAM, rgb(130, 234, 230) }, function(e) -- a fumaca bem pequena e cheia vira gota
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size, size * 0.5), NumberSequenceKeypoint.new(0.7, size * 0.6, size * 0.3), NumberSequenceKeypoint.new(1, 0) })
		e.LightEmission, e.Brightness, e.Squash, e.Transparency = 0.5, 2.6, NumberSequence.new(0.15), NumberSequence.new(0, 0.1)
		e.Lifetime, e.Speed, e.Drag, e.Acceleration = NumberRange.new(0.5, 1.15), NumberRange.new(speed * 0.35, speed), 0.8, V(0, -52, 0)
		e.Orientation, e.EmissionDirection, e.SpreadAngle = Enum.ParticleOrientation.VelocityParallel, Enum.NormalId.Top, Vector2.new(48, 48)
		if set then
			set(e)
		end
	end)
end
local function mist(parent: Instance, size: number): ParticleEmitter
	return emitter(parent, MIST, { FOAM, rgb(150, 220, 226) }, function(e)
		e.Size, e.Transparency = NumberSequence.new(size * 0.4, size), veil(0.34)
		e.Lifetime, e.Speed, e.Drag, e.Acceleration = NumberRange.new(0.6, 1.3), NumberRange.new(4, 13), 2.6, V(0, 2, 0)
		e.EmissionDirection, e.SpreadAngle, e.LightInfluence = Enum.NormalId.Top, Vector2.new(70, 70), 0.6
	end)
end

type Jet = { part: MeshPart?, at: Vector3, out: Vector3, high: number, late: number, flip: number }
local function newJet(anchor: Instance, at: Vector3, out: Vector3, high: number, late: number): Jet
	return { part = Energia.peca(anchor, "plano", "respingo_mare"), at = at, out = out, high = high, late = late, flip = if rnd(0, 1) > 0.5 then 1 else -1 }
end
-- jatos em pe: disparam para cima, abrem e caem de volta, sempre virados para a camera
local function moveJets(list: { Jet }, t: number, life: number)
	local camera = workspace.CurrentCamera
	for _, j in list do
		local u = (t - j.late) / life
		if not j.part or u <= 0 or u >= 1 or not camera then
			if j.part then
				j.part.Transparency = 1
			end
			continue
		end
		local spot = j.at + j.out * easeOut(u)
		local high = j.high * easeOut(u / 0.32) * (1 - 0.55 * smooth((u - 0.36) / 0.64))
		local eye = camera.CFrame.Position
		local look = V(eye.X - spot.X, 0, eye.Z - spot.Z)
		if look.Magnitude > 0.1 then
			show(j.part, CFrame.lookAlong(spot + V(0, high * 0.46, 0), look.Unit) * CFrame.Angles(0, if j.flip > 0 then 0 else PI, 0), V(high * (0.85 + 0.5 * u), high, 0.05), smooth(u / 0.08) * (1 - smooth((u - 0.45) / 0.55)))
		end
	end
end

-- a agua que o tridente tambem usa
Mare.util = { drops = drops, mist = mist, newJet = newJet, moveJets = moveJets }

function Mare.onda(character: Model, root: BasePart, from: CFrame)
	local params = RaycastParams.new()
	local skip: { Instance } = CollectionService:GetTagged("Alvo")
	for _, p in Players:GetPlayers() do
		if p.Character then
			table.insert(skip, p.Character)
		end
	end
	params.FilterType, params.FilterDescendantsInstances = Enum.RaycastFilterType.Exclude, skip
	local low = pecas.groundY(root)
	local base = C(from.X, low, from.Z) * from.Rotation
	local function floor(at: Vector3): Vector3
		local hit = workspace:Raycast(V(at.X, low + 5, at.Z), V(0, -12, 0), params)
		return V(at.X, if hit then hit.Position.Y else low, at.Z)
	end

	local anchor = newAnchor(base)
	local crest = newAnchor(base)
	crest.Size = V(10, 0.3, 0.3)
	crest.Parent = anchor
	-- as ondas: a do meio e duas menores dos lados, um passo atras. { para o lado, para tras, largura, altura, giro, atraso }
	local swells = {}
	for i, q in { { 0, 0, 17, 8.6, 0, 0 }, { -8, 3.4, 10, 5.2, 0.2, 0.05 }, { 8, 3.8, 10, 4.8, -0.2, 0.07 } } do
		local layers = {}
		for k, name in { "vaga_corpo", "vaga_fios", "vaga_espuma" } do
			layers[k] = Energia.peca(anchor, if k == 2 then "vagaCorre" else "vaga", name)
		end
		swells[i] = { q = q, layers = layers }
	end
	local ribbons = {}
	for i = 1, 3 do
		ribbons[i] = Energia.peca(anchor, "arco", "fita_mare")
	end
	local foam = {}
	for i = 1, 8 do -- a renda no chao, um pedaco a cada passo
		local along = -1 + i * 3.7
		foam[i] = { part = Energia.peca(anchor, "plano", "rastro_mare"), at = floor((base * C(rnd(-1.6, 1.6), 0, -along)).Position) + V(0, 0.1 + 0.012 * i, 0), turn = rnd(0, 6.28), size = rnd(12, 15), when = RISE + RUN * along / REACH }
	end
	local finish = floor((base * C(0, 0, -REACH - 2)).Position)
	local jets: { Jet } = {}
	for i = 1, 9 do
		local x = (i - 5) / 4
		local at = floor((base * C(x * 8.5, 0, -REACH - 1 + 3.2 * x * x + rnd(-1, 1))).Position)
		jets[i] = newJet(anchor, at, base:VectorToWorldSpace(V(x * 2.6, 0, -rnd(1.5, 4))), rnd(8, 12.5) * (1 - 0.4 * x * x), rnd(0, 0.09))
	end
	local glow = Energia.peca(anchor, "plano", "brilho_mare")
	local spray = drops(crest, 0.3, 20, function(e)
		e.EmissionDirection, e.SpreadAngle = Enum.NormalId.Front, Vector2.new(60, 50)
	end)
	local haze = mist(crest, 4.5)
	local tip = Instance.new("Attachment")
	tip.Parent = anchor
	tip.WorldPosition = finish + V(0, 1.4, 0)
	local burst, cloud = drops(tip, 0.4, 48), mist(tip, 9)
	local lamp = pecas.newLight(crest, WATER, 24)
	anchor.Parent = workspace
	Sons.tocar("mareSobe", base.Position)

	local broke = false
	animate(2.5, function(t: number)
		local since = t - RISE - RUN
		for i, w in swells do
			local q = w.q
			local born = t - q[6]
			local up, go, fall = easeOut(born / (RISE + 0.06)), math.clamp((born - RISE) / RUN, 0, 1), math.clamp((born - RISE - RUN) / BREAK, 0, 1)
			local dist = -1.5 + (REACH + 1.5) * go + 4 * easeOut(fall) - q[2]
			local high = q[4] * (0.2 + 0.8 * up) * (1 + 0.07 * math.sin(t * 17 + i * 2)) * (1 - 0.82 * smooth(fall))
			local deep = q[3] * 0.56 * (1 + 0.75 * smooth(fall))
			-- nasce deitada para tras, tomba para a frente ao correr e desaba no fim
			local lean = 0.34 - 0.5 * go - 0.3 * smooth(fall)
			local frame = base * C(q[1] * (1 + 0.12 * go), high * 0.48 - 0.15, -dist) * CFrame.Angles(0, q[5], 0) * CFrame.Angles(lean, 0, 0)
			local alpha = if born > 0 then smooth(up) * (1 - smooth((fall - 0.2) / 0.8)) else 0
			show(w.layers[1], frame, V(q[3], high, deep), 0.94 * alpha)
			show(w.layers[2], frame * C(0, 0.06, 0), V(q[3] * 1.01, high * 1.02, deep * 1.02), 0.9 * alpha)
			show(w.layers[3], frame * C(0, 0.12, 0), V(q[3] * 1.02, high * 1.04, deep * 1.04), 0.98 * alpha)
			if i == 1 then
				crest.CFrame = frame * C(0, high * 0.4, -deep * 0.3)
				spray.Rate = if fall < 0.3 then 260 * up else 0
				haze.Rate = if fall < 0.3 then 22 * up else 0
			end
		end
		for i, ribbon in ribbons do -- a agua gira em volta dos pes antes de sair
			local u = math.clamp((t - 0.04 * (i - 1)) / 0.5, 0, 1)
			local size = 7 + 2.5 * i + 5 * easeOut(u)
			show(ribbon, base * C(0, 0.7 + 0.8 * i * u, 0) * CFrame.Angles(0, i * 2.1 - 6 * easeOut(u), 0), V(size, 2 + 1.2 * i, size), math.sin(u * PI) ^ 0.7 * 0.9)
		end
		for _, f in foam do
			local age = t - f.when
			local size = f.size * (0.5 + 0.5 * easeOut(age / 0.5))
			show(f.part, C(f.at) * CFrame.Angles(0, f.turn, 0) * FLAT, V(size, size, 0.05), if age > 0 then 0.8 * smooth(age / 0.12) * (1 - smooth((age - 0.35) / 1.3)) else 0)
		end
		if since > 0.06 and not broke then
			broke = true
			burst:Emit(170)
			cloud:Emit(14)
			wave(finish, 15, 1.1, rgb(120, 200, 206), 0.9)
			Sons.tocar("mareQuebra", finish)
			local own = (Players.LocalPlayer :: Player).Character
			if own and own.PrimaryPart and (own.PrimaryPart.Position - finish).Magnitude < 60 then
				own:SetAttribute("Tremor", if own == character then 1.4 else 0.8)
				own:SetAttribute("TremorEm", os.clock())
			end
		end
		moveJets(jets, since - 0.04, 0.95)
		local wide = 16 + 12 * easeOut(since / 0.4)
		show(glow, C(finish + V(0, 0.2, 0)) * FLAT, V(wide, wide, 0.05), if since > 0 then 0.7 * smooth(since / 0.06) * (1 - smooth((since - 0.1) / 0.8)) else 0)
		lamp.Brightness = if since < 0 then 1.1 * smooth(t / RISE) else 2.4 * math.exp(-3.5 * since)
	end)
	Debris:AddItem(anchor, 2.7)
end

-- a onda passou por alguem: uma coroa de agua sobe em volta dele
function Mare.bate(_character: Model, _root: BasePart, at: Vector3)
	local anchor = newAnchor(C(at))
	local jets: { Jet } = {}
	for i = 1, 4 do
		local a = i / 4 * PI * 2 + rnd(-0.3, 0.3)
		local out = V(math.cos(a), 0, math.sin(a))
		jets[i] = newJet(anchor, at - V(0, 2.8, 0) + out * 0.8, out * rnd(1.6, 3), rnd(4.5, 7), rnd(0, 0.05))
	end
	local ring = Energia.peca(anchor, "arco", "fita_mare")
	local tip = Instance.new("Attachment")
	tip.Parent = anchor
	local burst = drops(tip, 0.28, 28)
	anchor.Parent = workspace
	burst:Emit(40)
	Sons.tocar("mareBate", at)
	animate(0.8, function(t: number)
		moveJets(jets, t, 0.7)
		local u = math.clamp(t / 0.45, 0, 1)
		local size = 4 + 7 * easeOut(u)
		show(ring, C(at + V(0, -0.6 + u, 0)) * CFrame.Angles(0.2, 7 * easeOut(u), 0), V(size, 3, size), 1 - smooth((u - 0.3) / 0.7))
	end)
	Debris:AddItem(anchor, 1.4)
end

return Mare
