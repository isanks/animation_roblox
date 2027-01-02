--!strict
-- Tempestade: a Ave do Trovao. Ela sai do ombro da armadura, sobe abrindo as asas, mergulha de garras abertas em cada inimigo da lista e, depois
-- do ultimo, sobe ao ceu e se desfaz em penas acesas. Corpo e asas sao malhas de ReplicatedStorage.PecasPedra (ModelosPedras).
-- Os tempos CHEGA e SALTO sao iguais aos de Poderes (HIT.raio), no servidor. Destino: ReplicatedStorage.VFX

local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Energia = require(ReplicatedStorage:WaitForChild("Energia") :: ModuleScript) :: any
local Sons = require(ReplicatedStorage:WaitForChild("Sons") :: ModuleScript) :: any
local base = (require(script.Parent:WaitForChild("Efeitos") :: ModuleScript) :: any).util
local util = (require(script.Parent:WaitForChild("EfeitosEclipse") :: ModuleScript) :: any).util
local cena = (require(script.Parent:WaitForChild("EfeitosChefes") :: ModuleScript) :: any).util
local Corte = require(script.Parent:WaitForChild("EfeitosCorte") :: ModuleScript) :: any
local Trovao = require(script.Parent:WaitForChild("EfeitosTrovao") :: ModuleScript) :: any
local newAnchor, animate, easeOut, smooth = base.newAnchor, base.animate, base.easeOut, base.smooth
local rnd, face = util.rnd, util.face
local newBolt = Trovao.util.newBolt

local V, C, A, rgb, PI, TAU = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB, math.pi, math.pi * 2
local UP, FLAT = Vector3.yAxis, V(1, 0, 1)
local PLUME, GLOW, PALE, NIGHT = rgb(58, 58, 92), rgb(255, 184, 16), rgb(255, 226, 130), rgb(30, 34, 78)
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"

local CHEGA, SALTO = 0.6, 0.32 -- segundos ate o primeiro inimigo e de um para o outro
local SOBE = 1.05 -- a subida do fim
local SIZE = 1.02
local TAIL, LAG = 8, 0.034 -- o rastro: quantos pedacos de raio e quanto tempo de voo cada um cobre

local Ave = {}

-- Copia de uma peca da ave. Devolve place(cframe, escala, opacidade, quanto as penas estao acesas).
type Place = (at: CFrame, size: number, alpha: number, heat: number) -> ()
local function newPiece(parent: Instance, name: string): Place
	local folder = ReplicatedStorage:FindFirstChild("PecasPedra")
	local model = folder and folder:FindFirstChild(name)
	local root = model and model:FindFirstChild("Base") :: BasePart?
	local list = {}
	for _, item in if root then root:GetChildren() else {} do
		if item:IsA("MeshPart") then
			local p = item:Clone()
			p:ClearAllChildren()
			local lit = item.Name == "Veio"
			p.Anchored, p.CastShadow, p.Transparency, p.Color, p.Name = true, false, 1, if lit then GLOW else PLUME, "Ave"
			p.Parent = parent
			table.insert(list, { p = p, off = (root :: BasePart).CFrame:PointToObjectSpace(item.Position), size = item.Size, lit = lit })
		end
	end
	return function(at, size, alpha, heat)
		for _, e in list do
			e.p.Size, e.p.CFrame = e.size * size, at * C(e.off * size)
			e.p.Transparency = if alpha > 0.97 then 0 else 1 - alpha
			e.p.Color = if e.lit then GLOW:Lerp(PALE, heat) else PLUME:Lerp(PALE, heat)
		end
	end
end

-- lift = asa para cima; sweep = para tras; bend e fold = o mesmo, na metade da ponta
type Pose = { lift: number, sweep: number, bend: number, fold: number }
-- Devolve draw(cframe, escala, pose, opacidade, aceso)
local function newBird(parent: Instance)
	local body = newPiece(parent, "ave")
	local arms, hands = { newPiece(parent, "aveasa"), newPiece(parent, "aveasa") }, { newPiece(parent, "aveponta"), newPiece(parent, "aveponta") }
	return function(at: CFrame, size: number, pose: Pose, alpha: number, heat: number)
		body(at, size, alpha, heat)
		for i, s in { 1, -1 } do -- a asa esquerda e a direita virada em volta do proprio eixo
			local joint = at * C(V(0.3 * s, 0.16, -0.35) * size) * A(0, -pose.sweep * s, 0) * A(0, 0, pose.lift * s) * A(0, 0, if s < 0 then PI else 0)
			arms[i](joint, size, alpha, heat)
			local hand = joint * C(V(1.9, 0, -0.16) * size) * A(0, -pose.fold, 0) * A(0, 0, pose.bend * s)
			hands[i](hand, size, alpha, heat)
		end
	end
end

-- valor no instante x de uma lista { x, valor }, com passagem suave
local function curve(list: { { number } }, x: number): number
	for i = #list - 1, 1, -1 do
		if x >= list[i][1] then
			return list[i][2] + (list[i + 1][2] - list[i][2]) * smooth((x - list[i][1]) / (list[i + 1][1] - list[i][1]))
		end
	end
	return list[1][2]
end
-- um salto inteiro: bate as asas para sair, fecha para mergulhar e abre tudo na chegada
local LIFT, SWEEP = { { 0, 0.85 }, { 0.3, -0.5 }, { 0.62, -0.1 }, { 1, 0.85 } }, { { 0, -0.15 }, { 0.3, 0.05 }, { 0.62, 0.72 }, { 1, -0.15 } }
local BEND, FOLD = { { 0, 0.5 }, { 0.18, -0.35 }, { 0.36, 0.5 }, { 0.62, 0.1 }, { 1, 0.5 } }, { { 0, -0.1 }, { 0.3, 0 }, { 0.62, 0.85 }, { 1, -0.1 } }
local function leap(x: number): Pose
	return { lift = curve(LIFT, x), sweep = curve(SWEEP, x), bend = curve(BEND, x), fold = curve(FOLD, x) }
end
local function flap(x: number): Pose -- voo batido; x = quantas batidas
	local a = x * TAU
	return { lift = 0.15 + 0.75 * math.cos(a), sweep = 0.12 + 0.18 * math.sin(a), bend = 0.1 + 0.5 * math.cos(a - 1.1), fold = 0.14 + 0.2 * math.sin(a) }
end

-- penas acesas que se soltam, balancam e apagam
local function newFeathers()
	local list = {}
	return function(parent: Instance, at: Vector3, count: number, push: Vector3, now: number)
		for _ = 1, count do
			local a = rnd(0, TAU)
			table.insert(list, { place = newPiece(parent, "avepena"), at = at + V(rnd(-1, 1), rnd(-0.6, 0.6), rnd(-1, 1)), way = push + V(math.cos(a), rnd(0.1, 0.9), math.sin(a)) * rnd(3, 7), a = a, spin = rnd(-5, 5), born = now, life = rnd(0.9, 1.5), size = rnd(0.7, 1.15) })
		end
	end, function(now: number)
		for _, f in list do
			local t = now - f.born
			local u = t / f.life
			local spot = f.at + f.way * (1 - math.exp(-2.6 * t)) / 2.6 - UP * 2.4 * t * t / (1 + 0.6 * t) + V(math.sin(t * 5 + f.a), 0, math.cos(t * 4 + f.a)) * 0.35 * math.min(1, t * 2)
			f.place(C(spot) * A(0.7 * math.sin(t * 5 + f.a), f.a + f.spin * t, 0.8 * math.cos(t * 4 + f.a)), f.size, 1 - smooth((u - 0.55) / 0.45), 0.9 * math.exp(-7 * t))
		end
	end
end

-- tres riscos de garra, lado a lado, virados para a camera
local function claws(at: Vector3, left: boolean)
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local near = at - (at - camera.CFrame.Position).Unit * 1.6
	for i = -1, 1 do
		task.delay(0.025 * (i + 1), function()
			local plane = newAnchor(camera.CFrame.Rotation * A(0, 0, if left then 0.85 else -0.85) + near)
			plane.CFrame *= C(0, 1.15 * i - 2.2, 0.05 * i)
			plane.Parent = workspace
			Corte.rasgo(plane, { roll = 0, from = if left then 32 else 148, to = if left then 148 else 32, escala = 0.44 - 0.04 * math.abs(i), tempo = 0.1 }, "trovao")
			Debris:AddItem(plane, 0.8)
		end)
	end
end

-- targets = a raiz de cada inimigo, na ordem em que ela passa
function Ave.voa(character: Model, root: BasePart, targets: { BasePart })
	local shoulder = character:FindFirstChild("Left Arm")
	local start = (if shoulder and shoulder:IsA("BasePart") then shoulder else root).Position + UP * 1.2
	local look = (root.CFrame.LookVector * FLAT).Unit
	local side = look:Cross(UP)
	local spots: { Vector3 } = {}
	for i, part in targets do
		if typeof(part) == "Instance" and part:IsA("BasePart") then
			spots[i] = part.Position
		else
			spots[i] = spots[i - 1] or root.Position + look * 6 -- ainda nao chegou a este cliente
		end
	end
	local count = #spots
	if count == 0 then
		return
	end
	local last = CHEGA + SALTO * (count - 1)
	local total = last + SOBE

	local anchor = newAnchor(C(start))
	local draw = newBird(anchor)
	local drop, fall = newFeathers()
	local halo, star = Energia.peca(anchor, "plano", "brilho_trovao"), Energia.peca(anchor, "plano", "estrela_trovao")
	local dark = Energia.peca(anchor, "plano", "estouro_temporal")
	local links = {} -- o raio que liga um inimigo ao outro quando ela chega
	for i = 1, count do
		links[i] = newBolt(anchor, 3, 0.07)
	end
	local sparks = {} -- faiscas que correm do corpo para as asas
	for i = 1, 4 do
		sparks[i] = { part = Energia.raio(anchor, "trovao"), from = V(), to = V() }
	end
	local tail = {} -- o raio que ela arrasta: segue a mesma curva do voo
	for k = 1, TAIL do
		tail[k] = { dark = Energia.raio(anchor, "temporal"), lit = Energia.raio(anchor, "trovao"), off = V() }
	end
	local mist = cena.emitter(anchor, SMOKE, { rgb(70, 76, 140), NIGHT }, function(e) -- a nuvem que ela arrasta
		e.Size, e.Transparency = NumberSequence.new(1.1, 2.3), cena.veil(0.24)
		e.Lifetime, e.Speed, e.Drag = NumberRange.new(0.35, 0.65), NumberRange.new(0.5, 2), 2
	end)
	local light = util.newLight(anchor, GLOW, 17)
	anchor.Parent = workspace
	Sons.tocar("aveSolta", root)
	Sons.tocar("aveVoa", anchor)

	-- o caminho: pontos com hora marcada, e uma curva lisa por eles
	local keys: { { t: number, p: Vector3 } } = {}
	local function plot()
		table.clear(keys)
		keys[1] = { t = 0, p = start }
		keys[2] = { t = 0.3, p = root.Position + UP * 7.4 - side * 3 + look * 0.4 }
		for i, spot in spots do
			local at = CHEGA + SALTO * (i - 1)
			if i > 1 then
				local before = spots[i - 1]
				local way = (spot - before) * FLAT
				local far = way.Magnitude
				local out = if far > 0.1 then way.Unit:Cross(UP) else side
				table.insert(keys, { t = at - SALTO * 0.5, p = (spot + before) / 2 + UP * (3.2 + 0.14 * far) + out * (if i % 2 == 0 then 1 else -1) * (1.6 + 0.16 * far) })
			end
			table.insert(keys, { t = at, p = spot + UP * 1.3 })
		end
		local final, before = spots[count], if count > 1 then spots[count - 1] else root.Position
		local way = (final - before) * FLAT
		way = if way.Magnitude > 0.5 then way.Unit else look
		table.insert(keys, { t = last + 0.34, p = final + way * 6.5 + UP * 5 })
		table.insert(keys, { t = last + 0.72, p = final + way * 5 + way:Cross(UP) * 5 + UP * 11 })
		table.insert(keys, { t = total, p = final + way:Cross(UP) * 3.5 + UP * 17 })
	end
	local function path(t: number): Vector3
		local i = 1
		while i < #keys - 1 and t > keys[i + 1].t do
			i += 1
		end
		local a, b, c, d = keys[math.max(1, i - 1)], keys[i], keys[i + 1], keys[math.min(#keys, i + 2)]
		local span = c.t - b.t
		local u = math.clamp((t - b.t) / span, 0, 1)
		local m0, m1 = (c.p - a.p) / (c.t - a.t) * span, (d.p - b.p) / (d.t - b.t) * span
		local u2, u3 = u * u, u * u * u
		return b.p * (2 * u3 - 3 * u2 + 1) + m0 * (u3 - 2 * u2 + u) + c.p * (3 * u2 - 2 * u3) + m1 * (u3 - u2)
	end

	local frame: CFrame? = nil
	local before, done, flicker, scattered = 0, 0, 0, false
	local home = start
	animate(total + 1.3, function(t: number)
		for i, part in targets do
			if typeof(part) == "Instance" and part.Parent and t < CHEGA + SALTO * (i - 1) + 0.05 then
				spots[i] = part.Position
			end
		end
		if t < 0.3 and root.Parent then
			start = (if shoulder and shoulder:IsA("BasePart") then shoulder else root).Position + UP * 1.2
		end
		plot()
		local now = math.min(t, total)
		local here = path(now)
		local pace = path(now + 0.025) - path(now - 0.025)
		local turn = path(now + 0.07) - here * 2 + path(now - 0.07)
		-- para onde olha: na saida, para a frente; depois, o rumo do voo, sem nunca ficar a prumo
		local aim = look * 0.25 + (if pace.Magnitude > 1e-3 then pace.Unit else look) * smooth((t - 0.16) / 0.2)
		local level = aim * FLAT
		if level.Magnitude < 0.35 then
			aim = (if level.Magnitude > 0.02 then level.Unit else look) * 0.35 + UP * aim.Y
		end
		local want = CFrame.lookAlong(here, aim)
		local lean = math.clamp(-turn:Dot(want.RightVector) * 0.55, -1.1, 1.1)
		local leg = math.clamp(math.floor((t - CHEGA) / SALTO) + 1, 0, count) -- quantos ja foram
		local close = 0 -- 1 = em cima de um inimigo: o corpo empina e as garras vao na frente
		for i = 1, count do
			close = math.max(close, 1 - smooth(math.abs(t - CHEGA - SALTO * (i - 1)) / 0.13))
		end
		want *= A(0, 0, lean) * A(0.75 * close, 0, 0)
		frame = if frame then (frame :: CFrame).Rotation:Lerp(want.Rotation, 1 - math.exp(-22 * (t - before))) + here else want
		before = t

		local pose: Pose
		if t < CHEGA then
			local x = t / CHEGA
			pose = leap(if x < 0.45 then 0.3 * smooth(x / 0.45) else 0.3 + 0.7 * (x - 0.45) / 0.55)
		elseif t < last then
			pose = leap((t - CHEGA) % SALTO / SALTO)
		else
			pose = flap((t - last) / 0.36)
		end
		local born, gone = easeOut(t / 0.3), smooth((t - last - 0.55) / 0.5)
		local alpha = smooth(t / 0.08) * (1 - gone)
		local heat = math.max(1 - smooth(t / 0.2), 0.4 * close, gone)
		draw(frame :: CFrame, SIZE * (0.25 + 0.75 * born), pose, alpha, heat)
		anchor.Position = here
		mist.Rate = if t > 0.25 and t < last + 0.6 then 40 else 0
		face(halo, here, 9 * born, 0, 0.5 * alpha)
		face(dark, start, 6 * easeOut(t / 0.1), 1, 0.8 * (1 - smooth(t / 0.3)))
		face(star, if t < 0.5 then start else here, if t < 0.5 then 7 * easeOut(t / 0.06) else 9 * smooth((t - last - 0.5) / 0.3), t * 2, if t < 0.5 then 1 - smooth(t / 0.24) else smooth((t - last - 0.5) / 0.2) * (1 - smooth((t - last - 0.75) / 0.25)))
		light.Brightness = (0.9 + 0.5 * close) * alpha

		if t - flicker > 0.05 then
			flicker = t
			for _, s in tail do
				s.off = V(rnd(-1, 1), rnd(-1, 1), rnd(-1, 1)) * 0.3
			end
			for i, s in sparks do
				s.from = V(rnd(-0.4, 0.4), rnd(-0.3, 0.4), rnd(-1, 1))
				s.to = if i <= 2 then V(rnd(1.4, 3.4) * (if i == 1 then 1 else -1), rnd(-0.6, 1.2), rnd(-0.4, 1)) else V(rnd(-1.6, 1.6), rnd(-2, -0.6), rnd(0, 2.6))
			end
		end
		for _, s in sparks do
			Energia.esticar(s.part, (frame :: CFrame) * s.from, (frame :: CFrame) * s.to, 0.8, if t > 0.1 then 0.9 * alpha else 0)
		end
		local from = here - (frame :: CFrame).LookVector * 0.6
		for k, s in tail do
			local ago = now - LAG * k
			local to = path(math.max(0.1, ago)) + s.off
			local fade = (1 - (k - 0.5) / TAIL) * alpha * (if ago > 0.1 then 1 else 0)
			local over = (to - from) * 0.08
			Energia.esticar(s.dark, from - over, to + over, 4.6 * (1 - 0.6 * k / TAIL), 0.75 * fade)
			Energia.esticar(s.lit, from - over, to + over, 3.2 * (1 - 0.7 * k / TAIL), fade)
			from = to
		end
		for i, link in links do
			local since = t - CHEGA - SALTO * (i - 1)
			link(if i == 1 then root.Position + UP * 2 else spots[i - 1] + UP * 0.6, spots[i] + UP * 0.6, 1.3, if since < 0 or i == 1 then 0 else 0.9 * (1 - smooth((since - 0.05) / 0.28)))
		end

		if leg > done then
			done = leg
			local spot = spots[leg]
			Trovao.acerto(spot + UP * 0.4, leg == count)
			claws(spot + UP * 0.4, leg % 2 == 1)
			drop(anchor, here, 3, pace * 2, t)
			Sons.tocar("aveBate", spot)
			if character == (Players.LocalPlayer :: Player).Character then
				character:SetAttribute("Tremor", 0.5)
				character:SetAttribute("TremorEm", os.clock())
			end
		end
		if not scattered and t > last + 0.68 then
			scattered = true
			drop(anchor, here, 9, pace * 3, t)
			Sons.tocar("aveSome", here)
		end
		fall(t)
	end)
	Debris:AddItem(anchor, total + 1.4)
end

return Ave
