--!strict
-- VFX da Trovoada, o martelo. batida: a onda de som que sai da cabeca a cada golpe. acerto: a pancada no alvo. tambor e dispara: o poder
-- "trovao" (modulo Poderes do servidor): um tambor acende atras de quem bate a cada golpe, o raio salta pelos inimigos, e o ultimo golpe
-- toca os tres e faz o ceu cair em todos. Bigorna do Ceu, a final: tres batidas chamam a tempestade, ele recebe o raio la em cima,
-- esmaga o alvo na bigorna e o martelo do ceu cai em seguida.
-- Destino: ReplicatedStorage.VFX

local Debris = game:GetService("Debris")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Energia = require(ReplicatedStorage:WaitForChild("Energia") :: ModuleScript) :: any
local Sons = require(ReplicatedStorage:WaitForChild("Sons") :: ModuleScript) :: any
local Ataques = require(script.Parent:WaitForChild("EfeitosArmas") :: ModuleScript) :: any
local base = (require(script.Parent:WaitForChild("Efeitos") :: ModuleScript) :: any).util
local util = (require(script.Parent:WaitForChild("EfeitosEclipse") :: ModuleScript) :: any).util
local cena = (require(script.Parent:WaitForChild("EfeitosChefes") :: ModuleScript) :: any).util
local newAnchor, animate, easeOut, smooth = base.newAnchor, base.animate, base.easeOut, base.smooth
local rnd, show, face = util.rnd, util.show, util.face
local emitter, veil, wave = cena.emitter, cena.veil, cena.wave

local V, rgb, TAU, PI = Vector3.new, Color3.fromRGB, math.pi * 2, math.pi
local FLAT, UP, WHITE = V(1, 0, 1), Vector3.yAxis, Color3.new(1, 1, 1)
local YELLOW, PALE, INK, STORM = rgb(255, 210, 40), rgb(255, 246, 190), rgb(12, 12, 30), rgb(104, 104, 146)
local SPARK, SMOKE = "rbxasset://textures/particles/sparkles_main.dds", "rbxasset://textures/particles/smoke_main.dds"
local HEAD = 3.05 -- da mao ao meio da cabeca do martelo, igual ao modelo

local Trovao: { [string]: any } = {}

local function dust(parent: Instance, count: number, size: number, speed: number, up: number?)
	local e = emitter(parent, SPARK, { PALE, YELLOW }, function(e)
		e.Size, e.LightEmission, e.Brightness = NumberSequence.new(size, 0), 1, 2.4
		e.Lifetime, e.Speed, e.Drag = NumberRange.new(0.3, 0.8), NumberRange.new(speed * 0.4, speed), 3
		e.Acceleration = V(0, up or -14, 0)
	end)
	e:Emit(count)
	Debris:AddItem(e, 1.1)
end
local function smoke(parent: Instance, count: number, size: number, speed: number)
	local e = emitter(parent, SMOKE, { rgb(86, 86, 128), INK }, function(e)
		e.Size, e.Transparency = NumberSequence.new(size * 0.5, size), veil(0.5)
		e.Lifetime, e.Speed, e.Drag = NumberRange.new(0.6, 1.2), NumberRange.new(speed * 0.4, speed), 2.5
	end)
	e:Emit(count)
	Debris:AddItem(e, 1.5)
end
local function flat(part: MeshPart?, cframe: CFrame, size: number, alpha: number)
	show(part, cframe, V(size, size, 0.05), alpha)
end
-- peca sem partes vazadas: inteira de verdade quando esta cheia, para nao misturar com o que esta atras
local function solid(part: MeshPart?, cframe: CFrame, size: Vector3, alpha: number)
	show(part, cframe, size, alpha)
	if part and alpha > 0.96 then
		part.Transparency = 0
	end
end
local function nearer(at: Vector3, far: number): Vector3 -- um pouco para a frente, visto da camera
	local camera = workspace.CurrentCamera
	return if camera then at - (at - camera.CFrame.Position).Unit * far else at
end
local function shake(character: Instance?, amount: number)
	if character and character == (Players.LocalPlayer :: Player).Character then
		character:SetAttribute("Tremor", amount)
		character:SetAttribute("TremorEm", os.clock())
	end
end

---------------------------------------------------------------- o raio

-- Um raio em pedacos que trocam de lugar sozinhos: contorno escuro, clarao amarelo e miolo branco. width = largura do clarao.
type Bolt = (from: Vector3, to: Vector3, width: number, alpha: number) -> ()
local LAYERS = { { "temporal", 1.5, 0.8 }, { "trovao", 1, 1 }, { "trovao", 0.55, 1 } }
local function newBolt(parent: Instance, pieces: number, bend: number?): Bolt
	local list, joints, last = {}, {}, 0
	for i = 1, pieces do
		list[i], joints[i] = {}, Vector3.zero
		for k, layer in LAYERS do
			list[i][k] = Energia.raio(parent, layer[1])
		end
	end
	return function(from, to, width, alpha)
		local now = os.clock()
		if now - last > 0.055 then
			last = now
			for i = 1, pieces do
				joints[i] = V(rnd(-1, 1), rnd(-0.6, 0.6), rnd(-1, 1))
			end
		end
		local way = to - from
		local before = from
		for i, parts in list do
			local after = if i == pieces then to else from + way * (i / pieces) + joints[i] * way.Magnitude * (bend or 0.07)
			local over = (after - before) * 0.06 -- os pedacos se cobrem um pouco
			for k, part in parts do
				Energia.esticar(part, before - over, after + over, width * LAYERS[k][2], alpha * LAYERS[k][3])
			end
			before = after
		end
	end
end
-- quanto ha de espaco acima de um ponto, ate `most`
local function roof(at: Vector3, most: number, ignore: { Instance }): number
	local params = RaycastParams.new()
	params.FilterType, params.FilterDescendantsInstances = Enum.RaycastFilterType.Exclude, ignore
	local hit = workspace:Raycast(at, UP * most, params)
	return if hit then hit.Distance else most
end

-- O raio que cai do ceu: um fio desce procurando o chao e, quando toca, a descarga inteira volta por ele, pisca e pisca de novo.
local LEAD = 0.14
-- clarity = quanto da luz fica: abaixo de 1 quando muitos raios caem juntos
function Trovao.raio(at: Vector3, floor: number, power: number, ignore: { Instance }, clarity: number?)
	local anchor = newAnchor(CFrame.new(at))
	local top = at + V(rnd(-3, 3), roof(at, 34, ignore), rnd(-3, 3))
	local pieces = math.clamp(math.ceil((top - at).Magnitude / 9), 2, 4)
	local lead, main = newBolt(anchor, pieces, 0.05), newBolt(anchor, pieces)
	local arms = {}
	for i = 1, 5 do
		local a = i / 5 * TAU + rnd(-0.4, 0.4)
		arms[i] = { part = Energia.raio(anchor, "trovao"), to = V(math.cos(a) * rnd(3, 5) * power, floor + 0.15 - at.Y, math.sin(a) * rnd(3, 5) * power) }
	end
	local star, splash, glow = Energia.peca(anchor, "plano", "estrela_trovao"), Energia.peca(anchor, "plano", "estouro_trovao"), Energia.peca(anchor, "plano", "brilho_trovao")
	local ring = Energia.peca(anchor, "plano", "onda_trovao")
	local light = util.newLight(anchor, YELLOW, 18 + 6 * power)
	anchor.Parent = workspace
	local hit = false
	local ground = V(at.X, floor + 0.12, at.Z)
	animate(1, function(t: number)
		local since = t - LEAD
		lead(top, top:Lerp(at, math.clamp(t / LEAD, 0, 1)), 1.5, if since < 0 then 0.85 else 0)
		if since > 0 and not hit then
			hit = true
			dust(anchor, 14 + 10 * power, 0.34, 26 + 8 * power)
			smoke(anchor, 4, 3.5 * power, 9)
			cena.cracks(ground, 6 * power, "trovao", 0.12, 0.25)
			wave(ground, 7 * power, 0.7, STORM, 0.6)
		end
		local level = if since < 0 then 0 else math.max(1 - smooth(since / 0.16), 0.85 * (1 - smooth(math.abs(since - 0.2) / 0.07)), 0.5 * (1 - smooth(math.abs(since - 0.34) / 0.06)))
		main(top, at, (3.4 + 1.4 * level) * power, level)
		for _, arm in arms do
			Energia.esticar(arm.part, at, at + arm.to, 1.9, if since < 0 then 0 else 1 - smooth((since - 0.05) / 0.3))
		end
		local fade = if since < 0 then 0 else 1 - smooth(since / 0.34)
		face(star, nearer(at, 1.5), 10 * power * easeOut(since / 0.06), 0.3 + since, fade)
		face(splash, at, 8 * power * (0.5 + 0.5 * easeOut(since / 0.12)), 0.8, fade)
		flat(glow, CFrame.new(ground) * CFrame.Angles(-PI / 2, 0, 0), 15 * power, 0.85 * (if since < 0 then 0.25 * t / LEAD else 1 - smooth(since / 0.7)))
		local u = math.clamp(since / 0.5, 0, 1)
		flat(ring, CFrame.new(ground + UP * 0.2) * CFrame.Angles(-PI / 2, 0, since * 2), 17 * power * easeOut(u), if since < 0 then 0 else 1 - smooth((u - 0.2) / 0.8))
		light.Brightness = (1.5 * level + 0.5 * fade) * (clarity or 1)
	end)
	Debris:AddItem(anchor, 1.5)
end

---------------------------------------------------------------- os golpes

-- A onda de som: sai da pele que bate, na direcao da pancada. hit = { em = segundos ate a pancada, lado = para onde a cabeca bate
-- (no espaco da arma), tamanho }
function Trovao.batida(root: BasePart, hit: any)
	task.delay(hit.em, function()
		local weapon = root.Parent and root.Parent:FindFirstChild("Espada")
		if not weapon or not weapon:IsA("BasePart") then
			return
		end
		local size = hit.tamanho or 1
		local dir = weapon.CFrame:VectorToWorldSpace(hit.lado)
		local from = weapon.CFrame * V(0, 0, -HEAD) + dir * 1.4
		local anchor = newAnchor(CFrame.new(from))
		local rings = { Energia.peca(anchor, "plano", "onda_trovao"), Energia.peca(anchor, "plano", "onda_trovao"), Energia.peca(anchor, "plano", "anel_fumaca") }
		local star = Energia.peca(anchor, "plano", "estrela_trovao")
		local arms = {}
		local frame = CFrame.lookAlong(from, dir, if math.abs(dir.Y) > 0.9 then Vector3.xAxis else UP)
		for i = 1, 6 do
			local a = i / 6 * TAU + rnd(-0.4, 0.4)
			arms[i] = { part = Energia.raio(anchor, if i % 3 == 0 then "temporal" else "trovao"), to = frame:VectorToWorldSpace(V(math.cos(a), math.sin(a), rnd(-0.9, 0.1)) * rnd(2.6, 4.2) * size) }
		end
		local light = util.newLight(anchor, YELLOW, 14)
		anchor.Parent = workspace
		dust(anchor, 10, 0.26, 20 * size)
		animate(0.5, function(t: number)
			for i, part in rings do
				local u = math.clamp((t - 0.05 * (i - 1)) / 0.36, 0, 1)
				flat(part, frame * CFrame.new(0, 0, -2.6 * size * easeOut(u)) * CFrame.Angles(0, 0, i + u), (2 + 6.5 * easeOut(u)) * size * (1.1 - 0.12 * i), if u <= 0 then 0 else (if i == 3 then 0.6 else 0.95) * (1 - smooth((u - 0.15) / 0.85)))
			end
			face(star, nearer(from, 1), 6.5 * size * easeOut(t / 0.05), 0.4 + t, 1 - smooth(t / 0.2))
			for _, arm in arms do
				Energia.esticar(arm.part, from, from + arm.to * easeOut(t / 0.06), 1.3, 1 - smooth((t - 0.04) / 0.18))
			end
			light.Brightness = 1.1 * (1 - smooth(t / 0.25))
		end)
		Debris:AddItem(anchor, 1.2)
	end)
end

-- A pancada no alvo: nada de risco, que e de lamina. Clarao achatado, onda e farpas de raio em todas as direcoes.
function Trovao.acerto(at: Vector3, strong: boolean)
	local anchor = newAnchor(CFrame.new(at))
	local size = if strong then 1.6 else 1
	local star, splash, ring = Energia.peca(anchor, "plano", "estrela_trovao"), Energia.peca(anchor, "plano", "estouro_trovao"), Energia.peca(anchor, "plano", "onda_trovao")
	local dark = Energia.peca(anchor, "plano", "estouro_temporal")
	local arms = {}
	for i = 1, if strong then 8 else 5 do
		arms[i] = { a = i / (if strong then 8 else 5) * TAU + rnd(-0.35, 0.35), long = rnd(2.4, 4) * size, part = Energia.raio(anchor, "trovao") }
	end
	anchor.Parent = workspace
	local turn = rnd(0, TAU)
	animate(0.45, function(t: number)
		local camera = workspace.CurrentCamera
		local here = nearer(at, 1.6)
		face(dark, at, 5.5 * size * easeOut(t / 0.08), turn, 0.75 * (1 - smooth(t / 0.25)))
		face(splash, here, 4.6 * size * easeOut(t / 0.07), turn + 1, 1 - smooth(t / 0.2))
		face(star, nearer(at, 2), 6 * size * easeOut(t / 0.05), 0.5 + t * 1.5, 1 - smooth(t / 0.17))
		face(ring, here, 8 * size * easeOut(t / 0.3), turn + t * 2, 1 - smooth((t - 0.06) / 0.28))
		if camera then
			for _, arm in arms do
				local dir = camera.CFrame:VectorToWorldSpace(V(math.cos(arm.a), math.sin(arm.a), 0))
				local out = arm.long * easeOut(t / 0.07)
				Energia.esticar(arm.part, here + dir * 0.5, here + dir * (0.5 + out), 1.3 * size, 1 - smooth((t - 0.06) / 0.24))
			end
		end
	end)
	Debris:AddItem(anchor, 0.6)
end

---------------------------------------------------------------- os tambores

type Drum = { acende: () -> (), desenha: (frame: CFrame, size: number, alpha: number, glow: number) -> () }
local function newDrum(parent: Instance, lit: boolean): Drum
	local body = Energia.peca(parent, "tambor", "casco")
	local skins = { Energia.peca(parent, "plano", if lit then "pele_1" else "pele_0"), Energia.peca(parent, "plano", if lit then "pele_1" else "pele_0") }
	local halo, star = Energia.peca(parent, "plano", "brilho_trovao"), Energia.peca(parent, "plano", "estrela_trovao")
	return {
		acende = function()
			for _, skin in skins do
				Energia.trocar(skin, "pele_1")
			end
		end,
		desenha = function(frame, size, alpha, glow) -- o eixo do tambor e o Z de frame
			solid(body, frame, V(size, size, size * 0.8), alpha)
			for i, skin in skins do
				flat(skin, frame * CFrame.Angles(0, PI * (i - 1), 0) * CFrame.new(0, 0, -size * 0.405), size * 0.95, alpha)
			end
			face(halo, frame.Position, size * (2 + 0.8 * glow), 0, alpha * math.min(1, 0.55 * glow))
			face(star, nearer(frame.Position, size), size * 2.9 * glow, glow * 2, alpha * smooth(glow - 0.45))
		end,
	}
end

-- lugar de cada tambor atras de quem bate
local SEATS = { V(-3.2, 1, 1.2), V(0, 4.5, 1.2), V(3.2, 1, 1.2) } -- o do meio fica alto para nao tapar o alvo
local function seat(root: BasePart, i: number, t: number): CFrame
	local at = SEATS[i]
	return root.CFrame * CFrame.new(at + UP * 0.12 * math.sin(t * 2.4 + i * 2)) * CFrame.Angles(-0.12, -0.16 * at.X, 0)
end
local kits: { [Model]: BasePart } = setmetatable({}, { __mode = "k" }) :: any

-- Um acerto: o tambor de numero `count` acende e o raio vai dele ao alvo e dali salta pelos pontos de `route`.
function Trovao.tambor(character: Model, root: BasePart, model: Model?, count: number, route: { Vector3 })
	local old = kits[character]
	local anchor = newAnchor(root.CFrame)
	kits[character] = anchor
	local drums = {}
	for i in SEATS do
		drums[i] = newDrum(anchor, i <= count)
	end
	local body = model and model:FindFirstChild("HumanoidRootPart") :: BasePart?
	local points = {}
	if body then
		table.insert(points, body.Position)
	end
	for _, p in route do
		table.insert(points, p)
	end
	local first = newBolt(anchor, 2, 0.12)
	local links, stars = {}, {}
	for i = 1, #points - 1 do
		links[i] = newBolt(anchor, 2, 0.1)
	end
	for i in points do
		stars[i] = Energia.peca(anchor, "plano", "estrela_trovao")
	end
	anchor.Parent = workspace
	if old then
		old:Destroy()
	end
	Sons.tocar("tambor" .. math.clamp(count, 1, 3), root)
	local fresh = old == nil
	local sparked = 0
	local gone: number? = nil
	animate(6.2, function(t: number)
		if kits[character] ~= anchor then
			return
		end
		if not gone and (t > 5.3 or not root.Parent) then
			gone = t
		end
		local alpha = if gone then 1 - smooth((t - gone) / 0.5) else 1
		if alpha <= 0 then
			kits[character] = nil
			anchor:Destroy()
			return
		end
		for i, drum in drums do
			local beat = if i == count then math.exp(-6 * t) else 0
			local born = if fresh then easeOut((t - 0.05 * i) / 0.2) else 1
			drum.desenha(seat(root, i, os.clock()) * CFrame.new(0, 0, -0.5 * beat), 1.35 * born * (1 + 0.4 * beat), alpha, if i <= count then 0.5 + 0.1 * math.sin(t * 5 + i) + 0.9 * beat else 0)
		end
		local from = seat(root, count, os.clock()).Position
		if points[1] then
			if body and body.Parent then
				points[1] = body.Position
			end
			first(from, points[1], 1.5, 1 - smooth((t - 0.08) / 0.2))
			for i, link in links do
				local late = t - 0.07 * i
				link(points[i], points[i + 1], 2, if late > 0 then 1 - smooth((late - 0.12) / 0.26) else 0)
			end
			for i, star in stars do
				local late = t - 0.07 * (i - 1)
				face(star, nearer(points[i], 1.5), 4.5 * easeOut(late / 0.06), i + late * 2, if late > 0 then 1 - smooth((late - 0.04) / 0.26) else 0)
				if late > 0 and sparked < i then
					sparked = i
					if i > 1 then
						local puff = newAnchor(CFrame.new(points[i]))
						puff.Parent = workspace
						dust(puff, 12, 0.28, 20)
						Debris:AddItem(puff, 1.2)
						Sons.tocar("raioSalta", points[i])
					end
				end
			end
		end
	end)
	Debris:AddItem(anchor, 6.3)
end

-- O ultimo golpe: os tambores acesos tocam em seguida, se desfazem em luz, e um raio cai em cada alvo. Tempos iguais aos do servidor.
local FALL, NEXT = 0.2, 0.06
function Trovao.dispara(character: Model, root: BasePart, models: { Model }, count: number)
	local old = kits[character]
	kits[character] = nil
	local anchor = newAnchor(root.CFrame)
	local drums, bolts, rings = {}, {}, {}
	for i = 1, count do
		drums[i], bolts[i], rings[i] = newDrum(anchor, true), newBolt(anchor, 2, 0.08), Energia.peca(anchor, "plano", "onda_trovao")
	end
	anchor.Parent = workspace
	if old then
		old:Destroy()
	end
	Sons.tocar("trovaoCai", root)
	local seats = {}
	animate(0.8, function(t: number)
		for i, drum in drums do
			local late = t - 0.07 * (i - 1)
			if not seats[i] or late < 0 then
				seats[i] = seat(root, i, os.clock())
			end
			local spot = seats[i] + UP * 2.5 * easeOut(late / 0.3)
			local gone = smooth((late - 0.1) / 0.26)
			drum.desenha(spot, 1.35 * (1 + 0.5 * easeOut(late / 0.08)), 1 - gone, if late < 0 then 0.6 else 1.5 - gone)
			bolts[i](spot.Position, spot.Position + V(0, 20, 0) - root.CFrame.LookVector * -3, 2, if late < 0 then 0 else 1 - smooth((late - 0.05) / 0.2))
			flat(rings[i], spot, 9 * easeOut(late / 0.35), if late < 0 then 0 else 1 - smooth(late / 0.4))
		end
	end)
	Debris:AddItem(anchor, 0.9)
	for k, model in models do
		local body = model:FindFirstChild("HumanoidRootPart")
		if body and body:IsA("BasePart") then
			task.delay(FALL - LEAD + NEXT * (k - 1), function()
				if body.Parent then
					Trovao.raio(body.Position, util.groundY(body), if k == 1 then 0.85 + 0.15 * count else 0.85, { model, character })
				end
			end)
		end
	end
	task.delay(FALL, shake, character, 0.8 + 0.5 * count)
end

---------------------------------------------------------------- Bigorna do Ceu

-- Abertura: o raio corre pelo chao e a cada passo sobe um raio em pe e uma onda, como batidas. Alcance e velocidade iguais a Combate.
function Trovao.lancar(root: BasePart): () -> ()
	local look = (root.CFrame.LookVector * FLAT).Unit
	local floor = util.groundY(root)
	local start = V(root.Position.X, floor + 0.15, root.Position.Z) + look * 4
	local anchor = newAnchor(CFrame.new(start))
	local runs, posts = {}, {}
	for i = 1, 6 do
		runs[i] = { from = start + look * 5.4 * (i - 1), to = start + look * 5.4 * i, far = 5.4 * (i - 1), dark = Energia.raio(anchor, "temporal"), lit = Energia.raio(anchor, "trovao") }
		posts[i] = { at = start + look * 5.4 * i, far = 5.4 * i, bolt = newBolt(anchor, 1), high = rnd(5, 8), lean = V(rnd(-1.5, 1.5), 0, rnd(-1.5, 1.5)), ring = Energia.peca(anchor, "plano", "onda_trovao"), seen = nil :: number? }
	end
	local head, glow = Energia.peca(anchor, "plano", "estrela_trovao"), Energia.peca(anchor, "plano", "brilho_trovao")
	local tip = Instance.new("Attachment")
	tip.Parent = anchor
	local shine = emitter(tip, SPARK, { PALE, YELLOW }, function(e)
		e.Size, e.LightEmission, e.Brightness, e.Rate = NumberSequence.new(0.34, 0), 1, 2.2, 130
		e.Lifetime, e.Speed, e.Acceleration = NumberRange.new(0.25, 0.6), NumberRange.new(6, 18), V(0, -20, 0)
	end)
	anchor.Parent = workspace
	local now, stopped = 0, nil :: number?
	animate(1.3, function(t: number)
		now = t
		local far = math.min(36, 80 * math.min(t, stopped or 9))
		if far >= 36 and not stopped then
			stopped = t
		end
		local fade = if stopped then 1 - smooth((t - stopped) / 0.25) else 1
		tip.WorldPosition, shine.Enabled = start + look * far, not stopped
		face(head, start + look * far + UP * 1.1, 6 + math.sin(t * 70), t * 9, fade)
		flat(glow, CFrame.new(start + look * far) * CFrame.Angles(-PI / 2, 0, 0), 13, 0.7 * fade)
		for _, r in runs do
			local u = math.clamp((far - r.far) / 5.4, 0, 1)
			local alpha = (if u > 0.05 then 1 else 0) * (1 - smooth((t - r.far / 80 - 0.25) / 0.45))
			Energia.esticar(r.dark, r.from, r.from:Lerp(r.to, u), 3, 0.8 * alpha, UP)
			Energia.esticar(r.lit, r.from, r.from:Lerp(r.to, u), 2.1, alpha, UP)
		end
		for _, p in posts do
			if not p.seen and far >= p.far then
				p.seen = t
			end
			local since = if p.seen then t - p.seen else 0
			p.bolt(p.at, p.at + UP * p.high + p.lean, 2.2, if p.seen then 1 - smooth((since - 0.05) / 0.2) else 0)
			flat(p.ring, CFrame.new(p.at + UP * 0.1) * CFrame.Angles(-PI / 2, 0, since), 8 * easeOut(since / 0.4), if p.seen then 1 - smooth(since / 0.45) else 0)
		end
	end)
	Debris:AddItem(anchor, 1.6)
	return function()
		stopped = stopped or now
	end
end

-- segundos da cena, iguais aos da animacao BigornaDoCeu e dos planos em Cena
local BEATS = { 1.35, 1.8, 2.25 }
local FAR, TOP, NIGHT, LEAP, CHARGE, SLAM, DROP, BREAK, DAWN = 12, 3.3, 0.55, 2.74, 3.5, 4.4, 4.6, 5, 6
-- os tambores, no palco: onde a cabeca do martelo encontra cada um e para onde a pele olha; em volta dele no alto; em volta da bigorna
local DRUMS = {
	{ at = V(-3.4, 2.9, -5.2), face = V(1, 0, 0), high = V(-7.5, 15, 3.5), low = V(-9, 4.6, -8) },
	{ at = V(4.2, 2.9, -4.7), face = V(-1, 0, 0), high = V(7.5, 15, 3.5), low = V(9, 4.6, -8) },
	{ at = V(0.4, 0.6, -5.3), face = V(0, 1, 0), high = V(0, 8.6, 4.5), low = V(-3, 4.6, -22) },
}
-- clarao dentro da nuvem: { instante, forca }
local FLASHES = { { 0.86, 0.55 }, { 1.04, 0.62 }, { 1.41, 1 }, { 1.86, 1 }, { 2.31, 1.2 }, { 2.8, 0.6 }, { 3.1, 0.9 }, { 3.26, 0.6 }, { CHARGE, 1.6 }, { 3.66, 0.9 }, { 3.9, 0.6 }, { SLAM, 1 }, { 4.72, 0.8 }, { 4.86, 1.1 } }
-- a nuvem em forma de bigorna: topo largo e chato, pescoco estreito, pe aberto. { lugar, tamanho }
local CLOUD: { { Vector3 } } = { { V(0, 4.4, 0), V(22, 7, 19) } }
for i = 1, 9 do
	local a = i / 9 * TAU
	table.insert(CLOUD, { V(math.cos(a) * 14, 3.4 + 0.9 * math.sin(i * 2.3), math.sin(a) * 11), V(14 + 2 * math.sin(i * 1.7), 6, 12) })
end
for i = 1, 3 do
	local a = i / 3 * TAU + 0.5
	table.insert(CLOUD, { V(math.cos(a) * 3.6, -0.8, math.sin(a) * 3), V(11, 7, 10) })
end
for i = 1, 6 do
	local a = i / 6 * TAU + 0.2
	table.insert(CLOUD, { V(math.cos(a) * 7.5, -4.4 + 0.5 * math.sin(i * 1.9), math.sin(a) * 6.5), V(10 + math.sin(i * 2.6), 5, 9) })
end

-- O martelo do ceu: a arma de quem ataca, copiada em tamanho de gigante e acesa por dentro. Devolve como desenha-lo.
local function giant(character: Model, parent: Instance): (frame: CFrame, scale: number, alpha: number) -> ()
	local weapon = character:FindFirstChild("Espada") :: BasePart?
	local list, model = {}, Instance.new("Model")
	for _, piece in if weapon then weapon:GetChildren() else {} do
		if weapon and piece:IsA("BasePart") and piece.Transparency < 0.95 and not piece:GetAttribute("Pendulo") then
			local copy = piece:Clone()
			copy:ClearAllChildren()
			copy.Anchored, copy.CanCollide, copy.CanQuery, copy.CanTouch, copy.CastShadow = true, false, false, false, false
			copy.Transparency, copy.Parent = 1, model
			table.insert(list, { part = copy, rel = weapon.CFrame:ToObjectSpace(piece.CFrame), size = piece.Size, clear = piece.Transparency })
		end
	end
	local edge = Instance.new("Highlight")
	edge.FillColor, edge.OutlineColor, edge.FillTransparency, edge.OutlineTransparency = YELLOW, PALE, 1, 1
	edge.DepthMode, edge.Parent, model.Parent = Enum.HighlightDepthMode.Occluded, model, parent
	return function(frame, scale, alpha)
		for _, item in list do
			item.part.Size = item.size * scale
			item.part.CFrame = frame * (CFrame.new(item.rel.Position * scale) * item.rel.Rotation)
			item.part.Transparency = 1 - (1 - item.clear) * alpha
		end
		edge.FillTransparency, edge.OutlineTransparency = 1 - 0.38 * alpha, 1 - alpha
	end
end

local active: { [Model]: () -> () } = {}
function Trovao.tempestade(character: Model, _duration: number, victim: BasePart?): () -> ()
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart
	local torso = character:FindFirstChild("Torso") :: BasePart
	local weapon = character:FindFirstChild("Espada") :: BasePart?
	local way = ((if victim then victim.Position else root.Position + root.CFrame.LookVector * FAR) - root.Position) * FLAT
	local look = if way.Magnitude > 0.5 then way.Unit else root.CFrame.LookVector
	local floor = util.groundY(root)
	local ground = V(root.Position.X, floor, root.Position.Z)
	local stage = CFrame.lookAt(ground, ground + look)
	local spot = stage * V(0, 0, -FAR)
	local held = spot + UP * (TOP + 3) -- o alvo em pe na bigorna
	local mine = Players:GetPlayerFromCharacter(character) == Players.LocalPlayer
	-- com teto baixo a nuvem desce e encolhe
	local free = 4 + math.min(roof(spot + UP * 4, 40, { character, (if victim then victim.Parent else character) :: Instance }), roof(ground + UP * 4, 40, { character }))
	local near = math.clamp(free / 34, 0.55, 1)
	local sky = stage * V(0, math.clamp(free - 6 * near, 15, 27), -6)
	local belly = sky - UP * 6 * near

	local folder = Instance.new("Folder")
	folder.Name = "Efeito"
	local anchor = newAnchor(stage)
	anchor.Parent = folder
	local shade, glow = Energia.peca(anchor, "plano", "brilho_temporal"), Energia.peca(anchor, "plano", "brilho_trovao")
	local anvil = Energia.peca(anchor, "bigorna", "ferro")
	local puffs = {}
	for i, c in CLOUD do
		puffs[i] = { part = Energia.peca(anchor, "nuvem", "nuvem"), at = c[1], size = c[2], turn = rnd(0, TAU), spin = rnd(-0.12, 0.12), lit = false }
	end
	local drums = {}
	for i in DRUMS do
		drums[i] = { draw = newDrum(anchor, false), ring = Energia.peca(anchor, "plano", "onda_trovao"), jolt = newBolt(anchor, 2, 0.1) }
	end
	local strike, inner, chains, pillar = newBolt(anchor, 3), {}, {}, {}
	for i = 1, 3 do
		inner[i] = { bolt = newBolt(anchor, 2, 0.14), a = V(rnd(-16, 16), rnd(-3, 1), rnd(-12, 8)), b = V(rnd(-16, 16), rnd(-3, 1), rnd(-12, 8)) }
		pillar[i] = newBolt(anchor, 3, 0.05)
	end
	for i = 1, 4 do
		chains[i] = { part = Energia.raio(anchor, "trovao"), from = V(if i % 2 == 0 then 3.2 else -3, TOP - 0.2, if i > 2 then 1.4 else -1.4) }
	end
	local star, splash, flare = Energia.peca(anchor, "plano", "estrela_trovao"), Energia.peca(anchor, "plano", "estouro_trovao"), Energia.peca(anchor, "plano", "brilho_trovao")
	local rings = { Energia.peca(anchor, "plano", "onda_trovao"), Energia.peca(anchor, "plano", "onda_trovao"), Energia.peca(anchor, "plano", "onda_trovao") }
	local rush = { Energia.peca(anchor, "tubo", "tubo_trovao"), Energia.peca(anchor, "tubo", "tubo_temporal") }
	local column = { Energia.peca(anchor, "tubo", "tubo_trovao"), Energia.peca(anchor, "tubo", "tubo_trovao") }
	local hammer = giant(character, folder)
	local chunks = {}
	for i = 1, 16 do
		local a = i / 16 * TAU + rnd(-0.2, 0.2)
		local part = util.rock(anchor)
		part.Size = V(rnd(0.5, 1.5), rnd(0.4, 1.1), rnd(0.5, 1.4))
		part.Material, part.Color, part.Transparency = if i % 4 == 0 then Enum.Material.Neon else Enum.Material.Metal, if i % 4 == 0 then YELLOW else rgb(58, 58, 84), 1
		chunks[i] = { part = part, v = V(math.cos(a) * rnd(8, 22), rnd(14, 34), math.sin(a) * rnd(8, 22)), spin = V(rnd(-9, 9), rnd(-9, 9), rnd(-9, 9)) }
	end
	local core, above = newAnchor(CFrame.new(held)), newAnchor(CFrame.new(belly - UP * 2))
	core.Parent, above.Parent = anchor, anchor
	local light, lamp = util.newLight(core, rgb(255, 238, 190), 32), util.newLight(above, rgb(255, 232, 150), 60)
	local shape, stain = Instance.new("Highlight"), Instance.new("Highlight") -- a silhueta diante dos raios e o alvo marcado
	shape.FillColor, shape.OutlineColor, shape.FillTransparency, shape.OutlineTransparency, shape.DepthMode, shape.Adornee, shape.Parent = INK, YELLOW, 1, 1, Enum.HighlightDepthMode.Occluded, character, folder
	stain.FillColor, stain.OutlineColor, stain.FillTransparency, stain.OutlineTransparency, stain.DepthMode, stain.Parent = PALE, WHITE, 1, 1, Enum.HighlightDepthMode.Occluded, folder
	if victim then
		stain.Adornee = victim.Parent :: Model
	end
	local tone = Instance.new("ColorCorrectionEffect")
	local clock = Lighting.ClockTime
	if mine then
		tone.Parent = Lighting
	end
	folder.Parent = workspace

	local now, finished, night, lift = 0, false, false, 0
	local struck: number? = nil
	local did: { [string]: boolean } = {}
	local function once(name: string, when: boolean): boolean
		if when and not did[name] then
			did[name] = true
			return true
		end
		return false
	end
	local function dawn()
		if night then
			night = false
			Lighting.ClockTime = clock
		end
	end
	local function finish()
		if not finished then
			finished = true
			dawn()
			tone:Destroy()
			folder:Destroy()
			active[character] = nil
		end
	end
	local big = 3.4 * near
	local reach, hitAt = HEAD * big, spot + UP * (TOP + 0.5 + 1.3 * big)
	local back = stage:VectorToWorldSpace(V(-0.74, 0, 0.67)) -- de onde vem o cabo do martelo do ceu
	local function place(at: Vector3, dir: Vector3): CFrame
		local d = stage:VectorToWorldSpace(dir)
		return CFrame.lookAlong(stage * at, d, if math.abs(d.Y) > 0.9 then stage.LookVector else UP)
	end
	animate(9, function(t: number)
		if finished then
			return
		end
		now = t
		local since = if struck then t - struck else 0
		if since > 2 or (not struck and t > BREAK + 2) then
			finish()
			return
		end
		if mine and t > NIGHT and not night and not struck then
			night = true
			Lighting.ClockTime = 0
		end
		local seen = if victim and victim.Parent and not struck then victim.Position else held
		local tip = if weapon and weapon.Parent then weapon.CFrame * V(0, 0, -HEAD) else torso.Position
		local slam = t - SLAM
		local open = smooth((t - 0.05) / 0.6) * (1 - smooth((since - 0.5) / 0.9))
		flat(shade, CFrame.new(ground:Lerp(spot, 0.6) + UP * 0.08) * CFrame.Angles(-PI / 2, 0, 0), 20 + 80 * smooth(t / 0.9), 0.95 * open)

		-- 1. a bigorna rompe o chao embaixo do alvo e o raio o prende nela
		if victim and victim.Parent and t < 0.95 then -- a mesa sobe junto com os pes dele
			lift = math.max(lift, math.clamp(victim.Position.Y - 3 - floor, 0, TOP))
		else
			lift = math.max(lift, TOP * easeOut((t - 0.1) / 0.3))
		end
		local sink = if slam > 0 then 0.4 * easeOut(slam / 0.05) else 0
		local buzz = if slam > 0 then 0.12 * math.exp(-5 * slam) * math.sin(slam * 90) else 0
		solid(anvil, CFrame.new(spot + UP * (lift - 2 - sink)) * stage.Rotation * CFrame.Angles(buzz, 0.7, 0), V(10, 4, 8), if t > 0.08 and not struck then 1 else 0)
		if once("bigorna", t > 0.12) then
			cena.cracks(spot + UP * 0.12, 9, "trovao", 0.15, 1.2)
			wave(spot, 9, 0.8, STORM, 0.9)
		end
		local tied = smooth((t - 0.3) / 0.15) * (if struck then 0 else 1)
		for i, c in chains do
			Energia.esticar(c.part, stage * (V(0, -sink, -FAR) + c.from), seen + V(0, -1.4 + 0.8 * i % 2, 0), 1.3, tied * (0.55 + 0.35 * math.sin(t * 30 + i * 2)))
		end
		flat(glow, CFrame.new(spot + UP * 0.16) * CFrame.Angles(-PI / 2, 0, 0), 17, 0.55 * tied * (0.8 + 0.2 * math.sin(t * 9)))

		-- 2. a nuvem se junta, e clareia por dentro a cada trovao
		local level = 0
		for _, f in FLASHES do
			if t >= f[1] then
				level = math.max(level, f[2] * math.exp(-8 * (t - f[1])))
			end
		end
		if struck then
			level = math.max(level, 1.6 * math.exp(-4 * since))
		end
		local eye = smooth((t - SLAM - 0.05) / 0.4) -- o olho que se abre para o martelo do ceu passar
		local blown = easeOut(since / 1.2)
		for i, p in puffs do
			local born = easeOut((t - 0.5 - 0.03 * i) / 0.6)
			local swirl = CFrame.Angles(0, 1.6 * (1 - born) + 0.06 * t + 0.5 * blown, 0)
			local at = sky + stage:VectorToWorldSpace(swirl * (p.at * V(1, 1, 1) * near) * (1.5 - 0.5 * born)) + (p.at * FLAT * near) * (0.3 * eye + 1.1 * blown) + UP * (5 * blown)
			local size = p.size * near * (0.15 + 0.85 * born) * (1 + 0.035 * math.sin(t * 1.3 + i)) * (if i == 1 then 1 - 0.75 * eye else 1)
			solid(p.part, CFrame.new(at) * CFrame.Angles(0, p.turn + p.spin * t, 0), size, smooth((t - 0.5 - 0.03 * i) / 0.2) * (1 - smooth((since - 0.3) / 0.9)))
			local lit = level * (0.75 + 0.9 * math.noise(t * 7, i * 3.1)) > 0.34
			if lit ~= p.lit then
				p.lit = lit
				Energia.trocar(p.part, if lit then "nuvem_acesa" else "nuvem")
			end
		end
		for i, c in inner do
			if once("veio" .. i .. math.floor(t / 0.16), true) then
				c.a, c.b = V(rnd(-15, 15), rnd(-7, -3), rnd(-12, 8)), V(rnd(-15, 15), rnd(-7, -3), rnd(-12, 8))
			end
			c.bolt(sky + stage:VectorToWorldSpace(c.a * near), sky + stage:VectorToWorldSpace(c.b * near), 2.4, if t > 1.1 and not struck then math.min(1, level * 1.3) else 0)
		end
		lamp.Brightness = (0.35 + 1.5 * level) * smooth((t - 0.8) / 0.4) * (1 - smooth((since - 0.3) / 0.9))

		-- 3. tres batidas: cada tambor acende e o ceu responde no alvo
		local jolt = 0
		local bolting = false
		for i, d in drums do
			local spec, beat = DRUMS[i], t - BEATS[i]
			local born = easeOut((t - 1.08 - 0.05 * i) / 0.14)
			local up, down = smooth((beat - 0.16) / 0.55), smooth((t - 3.98) / 0.34)
			local frame = place(spec.at - spec.face * 0.9 * (if beat > 0 then math.exp(-7 * beat) * math.sin(math.min(beat * 24, PI)) else 0), spec.face)
			frame = frame:Lerp(place(spec.high + UP * 0.3 * math.sin(t * 2 + i), V(0, -0.25, -1)), up):Lerp(place(spec.low, ((V(0, 4.6, -FAR) - spec.low) * V(1, 0.3, 1)).Unit), down)
			if once("bate" .. i, beat > 0) then
				d.draw.acende()
			end
			local pulse = if beat > 0 then math.exp(-6 * beat) else 0
			local last = math.max(pulse, if slam > 0 then math.exp(-6 * slam) else 0, if struck then math.exp(-5 * since) else 0)
			d.draw.desenha(frame, 2.6 * born * (1 + 0.35 * last), (if t > 1.08 + 0.05 * i then 1 else 0) * (1 - smooth((since - 0.05) / 0.35)), if beat > 0 then 0.5 + 0.9 * last else 0)
			flat(d.ring, frame * CFrame.new(0, 0, -1.2), 13 * easeOut(beat / 0.35), if beat > 0 then 1 - smooth((beat - 0.08) / 0.34) else 0)
			local fell = beat - 0.06
			if fell > 0 and fell < 0.34 then
				bolting = true
				local power = math.max(1 - smooth(fell / 0.15), 0.8 * (1 - smooth(math.abs(fell - 0.19) / 0.07)))
				strike(belly + stage.RightVector * (i * 3 - 6), seen + UP, 3.2, power)
				jolt = math.max(jolt, power)
			end
			if once("cai" .. i, fell > 0) then
				core.Position = seen
				dust(core, 18, 0.34, 28)
				smoke(core, 4, 3.4, 9)
			end
			-- la no alto, e em volta da bigorna, os tambores descarregam nele e nela
			local feed = math.max(smooth((t - CHARGE) / 0.05) * (1 - smooth((t - CHARGE - 0.3) / 0.12)), if t > SLAM + 0.1 and not struck then 0.75 else 0)
			d.jolt(frame.Position, if t < 4 then tip else seen, 1.9, feed)
		end
		face(star, nearer(seen, 2), 11 * (0.35 + 0.65 * jolt), t * 5, if t < 3 then jolt else 0)

		-- 4. o salto para debaixo da nuvem; o raio desce no martelo
		if once("salto", t > LEAP) then
			wave(ground, 9, 0.9, STORM, 0.9)
		end
		local charge = t - CHARGE
		if charge > 0 and charge < 0.5 then
			bolting = true
			local power = math.max(1 - smooth(charge / 0.2), 0.9 * (1 - smooth(math.abs(charge - 0.24) / 0.08)), 0.6 * (1 - smooth(math.abs(charge - 0.4) / 0.07)))
			strike(sky + UP * 14, tip, 4.4, power)
		end
		if not bolting then
			strike(sky, sky, 1, 0)
		end
		if once("carrega", charge > 0) then
			above.Position = tip
			dust(above, 40, 0.42, 36)
		end
		local loaded = if charge > 0 and slam < 0.12 then 1 else 0
		face(flare, tip, 7 + 1.2 * math.sin(t * 40) + 16 * math.exp(-7 * math.max(0, charge)), 0, 0.9 * loaded)
		local dark = smooth((t - 2.95) / 0.2) * (1 - smooth((t - 4.02) / 0.1))
		local white = if charge > 0 then math.exp(-9 * charge) else 0
		shape.OutlineColor = YELLOW:Lerp(WHITE, white) -- o corpo fica escuro: contra a nuvem acesa, claro ele sumia
		shape.FillTransparency, shape.OutlineTransparency = 1 - 0.97 * dark, 1 - dark

		-- 5. a queda e o toque do ferro
		local dive = smooth((t - 4.14) / 0.07) * (1 - smooth((slam - 0.04) / 0.18))
		local high = stage * V(0, 19.5, -2)
		local length = math.max(1, (tip - high).Magnitude)
		for i, part in rush do
			show(part, CFrame.lookAt((high + tip) / 2, tip + (tip - high).Unit * 0.01 + look * 0.01) * CFrame.Angles(0, 0, t * 20 * (3 - 2 * i)), V(2.4 + 1.8 * i, 2.4 + 1.8 * i, length), (1 - 0.35 * (i - 1)) * dive)
		end
		if once("toque", slam > 0) then
			core.Position = spot + UP * (TOP + 1)
			dust(core, 54, 0.5, 50, -30)
			smoke(core, 10, 6, 20)
			cena.cracks(spot + UP * 0.14, 15, "trovao", 0.1, 0.8)
			wave(spot, 16, 0.9, STORM, 1)
		end
		for i, part in rings do
			local from = if struck then since else slam
			local u = math.clamp((from - 0.07 * (i - 1)) / 0.55, 0, 1)
			local wide = (if struck then 46 else 30) * easeOut(u) * (1.1 - 0.15 * i)
			flat(part, CFrame.new(spot + UP * (TOP + 0.3 - 1.2 * (i - 1))) * CFrame.Angles(-PI / 2, 0, i * 2 + u), wide, if slam > 0 and u > 0 then 1 - smooth((u - 0.25) / 0.75) else 0)
		end

		-- 6. o ceu responde: o martelo gigante cai pelo olho da nuvem
		local fall = math.clamp((t - DROP) / (BREAK - DROP - 0.01), 0, 1) ^ 2.6
		local turn = 1.72 * (1 - fall)
		if struck then
			turn = 0.1 * math.exp(-7 * since) * math.sin(math.min(since * 20, PI))
		end
		local arm = UP * math.sin(turn) - back * math.cos(turn) -- da mao invisivel ate a cabeca
		local y = back * math.sin(turn) + UP * math.cos(turn)
		local shown = smooth((t - DROP) / 0.12) * (1 - smooth((since - 0.3) / 0.4))
		hammer(CFrame.fromMatrix(hitAt + back * reach, y:Cross(-arm), y), big, shown)
		local mass = hitAt + back * reach + arm * reach
		for i, part in column do -- o rastro de luz da queda, e depois a coluna
			local tall = math.max(1, (sky + UP * 3 - spot).Magnitude)
			local wide = if struck then (4 + 5 * i) * (1 - smooth(since / 0.55)) + 0.1 else 2 + 2 * i
			show(part, CFrame.lookAt(spot:Lerp(sky + UP * 3, 0.5), spot, look) * CFrame.Angles(0, 0, t * 15 * (3 - 2 * i)), V(wide, wide, tall), if struck then (1 - smooth((since - 0.12) / 0.45)) * (0.95 - 0.25 * i) else 0.3 * eye)
		end
		for i, bolt in pillar do
			local a = i / 3 * TAU + math.floor(t / 0.12)
			local off = V(math.cos(a), 0, math.sin(a))
			if struck then
				local power = math.max(1 - smooth((since - 0.1) / 0.2), 0.7 * (1 - smooth(math.abs(since - 0.38 - 0.05 * i) / 0.07)))
				bolt(sky + off * 3, spot + off * 2, 4.6, power)
			else
				bolt(sky + off * 5 * near, mass, 3.4, if t > DROP then math.min(1, 0.4 + level) else 0)
			end
		end
		local flash = if struck then since else slam
		face(splash, nearer(if struck then held else spot + UP * (TOP + 1.4), 2), (if struck then 24 else 17) * easeOut(flash / 0.14), 0.6, if slam > 0 then 0.9 * (1 - smooth((flash - 0.04) / 0.3)) else 0)
		if slam > 0 then
			face(star, nearer(if struck then held else spot + UP * (TOP + 1.4), 4), (if struck then 44 else 30) * easeOut(flash / 0.06), 0.3 + flash, 1 - smooth(flash / 0.34))
		end
		for _, c in chunks do
			local at = spot + UP * 2 + c.v * since - UP * 30 * since * since
			c.part.CFrame = CFrame.new(at.X, math.max(at.Y, floor + 0.3), at.Z) * CFrame.Angles(c.spin.X * since, c.spin.Y * since, c.spin.Z * since)
			c.part.Transparency = if struck then smooth((since - 1) / 0.6) else 1
		end

		-- luz e cor
		local hush = smooth(slam / 0.05) * (if struck then 1 - smooth(since / 0.12) else 1)
		stain.FillColor, stain.OutlineColor = PALE:Lerp(INK, dark), WHITE:Lerp(YELLOW, dark)
		stain.FillTransparency = 1 - math.max(0.97 * dark, 0.8 * jolt, if struck then 0.8 * math.exp(-6 * since) elseif slam > 0 then 0.25 else 0)
		stain.OutlineTransparency = 1 - math.max(dark, 0.8 * jolt, 0.9 * hush)
		core.Position = if t < LEAP or slam > 0 then seen + UP else torso.Position
		above.Position = belly - UP * 2
		light.Brightness = math.max(0.5 * open, 1.8 * jolt, 1.6 * white, if slam > 0 then 2 * math.exp(-7 * slam) else 0, if struck then 3.2 * math.exp(-4.5 * since) else 0)
		local cold = smooth(t / 0.6) * (1 - smooth((since - 0.35) / 0.8))
		local burn = (if slam > 0 then 0.24 * math.exp(-11 * slam) else 0) + (if struck then 0.34 * math.exp(-5 * since) else 0)
		tone.Brightness, tone.Contrast, tone.Saturation = -0.02 * cold + 0.07 * math.min(level, 1) * (1 - hush) + burn, 0.12 * cold + 0.22 * hush, 0.05 * cold - 0.9 * hush
		tone.TintColor = WHITE:Lerp(rgb(222, 224, 255), cold * (1 - hush) * (1 - math.min(1, level)))
		if struck and t > DAWN then
			dawn()
		end
	end)
	active[character] = function()
		if not struck then
			struck = now
			core.Position = spot + UP * 3
			dust(core, 80, 0.55, 60, -24)
			smoke(core, 16, 8, 26)
			Ataques.pancada(spot + UP * 0.1, 15, "trovao")
			wave(spot, 24, 1.2, STORM, 1)
			local rain = Instance.new("Part") -- o que sobra da nuvem chove em faiscas
			rain.Size, rain.Transparency, rain.Anchored, rain.CanCollide, rain.CanQuery, rain.CanTouch = V(34, 1, 34), 1, true, false, false, false
			rain.CFrame, rain.Parent = CFrame.new(spot + UP * 15 * near), anchor
			local drops = emitter(rain, SPARK, { PALE, YELLOW }, function(e)
				e.Size, e.LightEmission, e.Brightness, e.Rate = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.2, 0.3), NumberSequenceKeypoint.new(1, 0) }), 1, 2, 90
				e.Lifetime, e.Speed, e.EmissionDirection, e.SpreadAngle = NumberRange.new(0.9, 1.7), NumberRange.new(4, 12), Enum.NormalId.Bottom, Vector2.new(12, 12)
			end)
			task.delay(1, function()
				drops.Rate = 0
			end)
		end
	end
	return finish
end
function Trovao.partir(root: BasePart)
	local hit = active[root.Parent :: Model]
	if hit then
		hit()
	end
end

-- pecas usadas tambem por EfeitosTambor, as outras quatro habilidades
Trovao.util = { dust = dust, smoke = smoke, flat = flat, solid = solid, nearer = nearer, newBolt = newBolt, newDrum = newDrum, roof = roof, HEAD = HEAD }

return Trovao
