--!strict
-- VFX das habilidades proprias do Necromante Lanterna: Ciranda (os fantasmas dancam em roda e mergulham no chao, de onde sobe o fogo-fatuo),
-- Lampiao (uma lanterna gigante cai do alto e tranca o alvo) e Mangual (a lanterna cresce e gira na ponta da corrente). Invocar chama uma
-- tropa so dela (Combate) e a final, Cortejo, fica em EfeitosCova. A lanterna gigante e a do proprio modelo da arma (ArmasModelos).
-- Destino: ReplicatedStorage.VFX

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Energia = require(ReplicatedStorage:WaitForChild("Energia") :: ModuleScript) :: any
local Sons = require(ReplicatedStorage:WaitForChild("Sons") :: ModuleScript) :: any
local Ataques = require(script.Parent:WaitForChild("EfeitosArmas") :: ModuleScript) :: any
local ceu = (require(script.Parent:WaitForChild("EfeitosCeu") :: ModuleScript) :: any).util
local chao = (require(script.Parent:WaitForChild("EfeitosLua") :: ModuleScript) :: any).util
local caca = (require(script.Parent:WaitForChild("EfeitosTubarao") :: ModuleScript) :: any).util
local corrente = (require(script.Parent:WaitForChild("EfeitosSelo") :: ModuleScript) :: any).util
local base = (require(script.Parent:WaitForChild("Efeitos") :: ModuleScript) :: any).util
local util = (require(script.Parent:WaitForChild("EfeitosEclipse") :: ModuleScript) :: any).util
local newAnchor, animate, easeOut, smooth = base.newAnchor, base.animate, base.easeOut, base.smooth
local rnd, show, face = util.rnd, util.show, util.face

local Lanterna = {}

local V, C, A, PI, TAU = Vector3.new, CFrame.new, CFrame.Angles, math.pi, math.pi * 2
local FLAT, UP = V(1, 0, 1), Vector3.yAxis
local GREEN = Color3.fromRGB(90, 255, 150)
local LAY = A(PI / 2, 0, 0)

local function nearer(at: Vector3, far: number): Vector3
	local camera = workspace.CurrentCamera
	return if camera then at - (at - camera.CFrame.Position).Unit * far else at
end

-- Fantasma: capuz com rosto, duas mangas que se esticam e o clarao atras. desenha(onde, olhando para -Z; tamanho; bracos 0..1; quanto aparece)
local function newGhost(anchor: Instance): (CFrame, number, number, number) -> ()
	local body, glow = Energia.peca(anchor, "fantasma", "fantasma"), Energia.peca(anchor, "plano", "estouro_alma")
	local sleeves = { Energia.peca(anchor, "tubo", "tubo_alma"), Energia.peca(anchor, "tubo", "tubo_alma") }
	local phase = rnd(0, TAU)
	return function(at, size, reach, alpha)
		local t = os.clock() * 5 + phase
		local bob = at * A(0.06 * math.sin(t), 0.1 * math.sin(t * 0.7), 0.1 * math.sin(t * 0.9 + 1))
		show(body, bob, V(size, size * (1 + 0.05 * math.sin(t * 1.3)), size), alpha)
		for i, part in sleeves do
			local side = i * 2 - 3
			local from = bob * (V(0.14 * side, 0.06, -0.08) * size)
			local way = bob:VectorToWorldSpace(V(0.55 * side * (1 - 0.6 * reach), -0.75 + 1.05 * reach + 0.12 * math.sin(t + i), -0.35 - 0.8 * reach).Unit)
			local long = size * (0.34 + 0.14 * reach)
			show(part, CFrame.lookAt(from + way * long * 0.46, from + way * long), V(0.15 * size, 0.15 * size, long), 0.95 * alpha)
		end
		face(glow, at.Position, size * 1.05, t * 0.15, 0.3 * alpha)
	end
end

-- Lingua de fogo-fatuo em pe, virada para a camera. desenha(pe, altura, largura, quanto aparece)
local function newFlame(anchor: Instance): (Vector3, number, number, number) -> ()
	local parts, phase = { Energia.peca(anchor, "plano", "labareda_alma"), Energia.peca(anchor, "plano", "labareda_alma") }, rnd(0, TAU)
	return function(foot, tall, wide, alpha)
		local camera = workspace.CurrentCamera
		local look = if camera then camera.CFrame.LookVector * FLAT else Vector3.zAxis
		look = if look.Magnitude > 0.05 then look.Unit else Vector3.zAxis
		local t = os.clock() * 13 + phase
		for i, part in parts do
			local high = math.max(0.05, tall * (1 + 0.16 * math.sin(t * (1 + 0.3 * i) + i * 2)) * (if i == 1 then 1 else 0.7))
			local at = foot + UP * high * 0.48 - look * 0.15 * i
			show(part, CFrame.lookAt(at, at + look) * A(0, 0, 0.1 * math.sin(t * 0.6 + i * 3)) * A(0, if i == 1 then 0 else PI, 0), V(math.max(0.05, wide * (1 + 0.2 * math.sin(t * 0.9 + i))), high, 0.05), alpha * (if i == 1 then 0.95 else 0.8))
		end
	end
end

-- A lanterna da arma, em qualquer tamanho. desenha(elo de cima, com +Z para baixo; tamanho; quanto aparece; quanto da alma aparece la dentro)
local HEART = 1.32 -- do elo ate o meio dela, no tamanho da arma
local function newLamp(parent: Instance): (CFrame, number, number, number) -> ()
	local source, list = ReplicatedStorage:WaitForChild("ArmasModelos"):FindFirstChild("Lanterna"), {}
	for _, joint in if source then source:GetDescendants() else {} do
		if joint:IsA("Motor6D") and joint.Part1 then
			local piece = joint.Part1:Clone()
			piece:ClearAllChildren()
			piece.Anchored, piece.CanCollide, piece.CanQuery, piece.CanTouch, piece.CastShadow, piece.Massless, piece.Transparency = true, false, false, false, false, false, 1
			piece.Parent = parent
			list[#list + 1] = { part = piece, back = joint.C1:Inverse(), size = piece.Size, clear = if piece.Name == "Halo" then 0.14 else 1, soul = piece.Name == "Alma" }
		end
	end
	return function(at, k, alpha, soul)
		for _, p in list do
			local shown = alpha * p.clear * (if p.soul then soul else 1)
			p.part.Size, p.part.CFrame = p.size * k, at * C(p.back.Position * k) * p.back.Rotation
			p.part.Transparency = if shown > 0.97 then 0 else 1 - shown
		end
	end
end
-- onde o elo fica para o meio da lanterna cair em `center`, com a corrente vindo de `from`
local function hang(center: Vector3, from: Vector3, k: number, side: Vector3): (CFrame, Vector3)
	local down = center - from
	down = if down.Magnitude > 0.1 then down.Unit else -UP
	local top = center - down * HEART * k
	return CFrame.lookAt(top, top - down, if math.abs(down:Dot(side)) > 0.95 then Vector3.xAxis else side), top
end

-- a lanterna que esta na mao: onde ela esta, e como escondê-la enquanto a grande aparece
local function inHand(character: Model?): (() -> Vector3, (number) -> ())
	local weapon = character and character:FindFirstChild("Espada")
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart
	local hung, hook = {}, nil :: any
	for _, joint in if weapon then weapon:GetDescendants() else {} do
		if joint:IsA("Motor6D") and joint.Part1 and joint.Part1:IsDescendantOf(weapon :: Instance) then
			hung[#hung + 1], hook = joint.Part1, joint
		end
	end
	local function spot(): Vector3
		if hook and hook.Part0 and hook.Part0.Parent then
			return hook.Part0.CFrame * hook.C0.Position
		end
		return root.Position + UP * 3
	end
	return spot, function(value)
		for _, part in hung do
			(part :: any).LocalTransparencyModifier = value
		end
	end
end

-- Ciranda --------------------------------------------------------------------

local DANCERS = 6
local DIVE, FIELD = 0.98, 14 -- quando o fogo sobe (igual a `fim` em Combate) e ate onde vai
local CLOSE, WIDE = 3.6, 9.5
local function danceTurn(t: number): number -- a roda comeca devagar e vai correndo
	return 2.4 * t + 4.6 * t * t
end
-- onde cada um esta, contado de quando a carga comeca (`warm` = quanto dura a carga)
local function dancer(i: number, t: number, warm: number, center: Vector3): CFrame
	local open = smooth((t - warm) / 0.5)
	local a = i / DANCERS * TAU + danceTurn(t)
	local far = CLOSE + (WIDE - CLOSE) * open
	local at = center + V(math.cos(a) * far, 1.1 + 0.9 * math.sin(a * 2 + t * 6) * open, math.sin(a) * far)
	local along = V(-math.sin(a), 0, math.cos(a))
	local inward = V(-math.cos(a), 0, -math.sin(a))
	return CFrame.lookAt(at, at + along + inward * 0.35, UP + inward * 0.45 * open) -- inclinados para dentro, como quem corre em roda
end

function Lanterna.cirandaCarga(character: Model, duration: number): () -> ()
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart
	local spot = inHand(character)
	local anchor = newAnchor(C(root.Position))
	local ghosts, wisps = {}, {}
	for i = 1, DANCERS do
		ghosts[i], wisps[i] = newGhost(anchor), Energia.raio(anchor, "alma")
	end
	local star = Energia.peca(anchor, "plano", "estrela_alma")
	local light = util.newLight(anchor, GREEN, 20)
	anchor.Parent = workspace
	Ataques.soltarAlma(character, duration + 1.2)
	local now, stopped = 0, nil :: number?
	animate(duration, function(t)
		now = t
		local fade = if stopped then 1 - smooth((t - stopped) / 0.1) else 1
		local from = spot() - UP * 1.2
		anchor.Position = from
		for i, draw in ghosts do -- saem um atras do outro, pequenos, e crescem no caminho
			local u = smooth((t - 0.05 * (i - 1)) / (duration - 0.3))
			local seat = dancer(i, t, duration, root.Position)
			local at = from:Lerp(seat.Position, u) + UP * 2.2 * math.sin(u * PI)
			draw(seat.Rotation + at, 0.8 + 3.4 * u, 0.3 + 0.5 * u, smooth(u / 0.15) * fade)
			if (at - from).Magnitude > 0.3 then
				Energia.esticar(wisps[i], from, at, 1.1, 0.8 * math.sin(u * PI) * fade)
			end
		end
		face(star, nearer(from, 1), 4 + math.sin(t * 40), t * 4, smooth(t / 0.08) * fade)
		light.Brightness = 1.4 * fade * smooth(t / 0.1)
	end)
	task.delay(duration + 0.02, anchor.Destroy, anchor)
	return function()
		stopped = stopped or now
	end
end

function Lanterna.ciranda(root: BasePart)
	local WARM = 0.6 -- a carga em Habilidades: a roda continua de onde estava
	local low = util.groundY(root)
	local floorAt = chao.floorFinder(low)
	local anchor = newAnchor(C(root.Position))
	local ghosts = {}
	for i = 1, DANCERS do
		ghosts[i] = { draw = newGhost(anchor), dive = nil :: CFrame?, flames = { newFlame(anchor), newFlame(anchor), newFlame(anchor) }, splash = Energia.peca(anchor, "plano", "estouro_alma") }
	end
	local bands = {}
	for i = 1, 6 do -- a fita que liga um ao outro
		bands[i] = Energia.peca(anchor, "arco", if i % 2 == 0 then "fita_sombra" else "fita_alma")
	end
	local inner = {}
	for i = 1, 7 do
		local a = i / 7 * TAU
		inner[i] = { draw = newFlame(anchor), off = V(math.cos(a), 0, math.sin(a)) * rnd(3.2, 5), tall = rnd(4, 6.5), late = rnd(0, 0.06) }
	end
	local shade, pool = Energia.peca(anchor, "plano", "brilho_sombra"), Energia.peca(anchor, "plano", "brilho_alma")
	local hoops = { Energia.peca(anchor, "plano", "anel_fumaca"), Energia.peca(anchor, "plano", "anel_fumaca") }
	local flare = Energia.peca(anchor, "plano", "estrela_alma")
	local light = util.newLight(anchor, GREEN, 40)
	anchor.Parent = workspace
	local center, burst = root.Position, false
	animate(DIVE + 1.15, function(t)
		local since = t - DIVE
		if since < 0 and root.Parent then
			center = root.Position
		end
		local ground = V(center.X, low + 0.12, center.Z)
		anchor.Position = center
		if since >= 0 and not burst then
			burst = true
			Ataques.pancada(ground, 11, "alma")
		end
		local dive = smooth((t - DIVE + 0.24) / 0.24)
		local spin = danceTurn(t + WARM)
		local far = CLOSE + (WIDE - CLOSE) * smooth(t / 0.5)
		for i, g in ghosts do
			local seat = dancer(i, t + WARM, WARM, center)
			if t >= DIVE - 0.24 then -- sobem um palmo e mergulham de cabeca
				g.dive = g.dive or seat
				local start = g.dive :: CFrame
				local out = ((start.Position - center) * FLAT).Unit
				local foot = floorAt(center + out * (WIDE - 0.6))
				local at = start.Position:Lerp(foot, dive * dive) + UP * 3.4 * math.sin(math.min(1, dive * 1.15) * PI)
				if since < 0 then
					g.draw(CFrame.lookAt(at, at + out * (1 - dive) + start.LookVector * (1 - dive) - UP * (0.2 + 1.6 * dive), out), 4.2, 1, 1 - smooth((dive - 0.8) / 0.2))
				else
					g.draw(start, 1, 0, 0)
				end
				for k, flame in g.flames do
					local age = since - 0.03 * (k - 1)
					local tall = ({ 11, 7.5, 6.5 })[k] * easeOut(age / 0.14) * (1 - 0.5 * smooth((age - 0.2) / 0.7))
					flame(foot + out:Cross(UP) * ({ 0, 1.5, -1.5 })[k] - UP * 0.2, tall, ({ 4.6, 3.4, 3.2 })[k], if age > 0 then 1 - smooth((age - 0.4) / 0.55) else 0)
				end
				face(g.splash, foot + UP * 1.2, 7 * easeOut(since / 0.15), i, if since > 0 then 1 - smooth((since - 0.04) / 0.3) else 0)
			else
				g.draw(seat, 4.2, 0.8, 1)
			end
		end
		local tied = smooth(t / 0.1) * (1 - smooth((t - DIVE + 0.16) / 0.16))
		for i, part in bands do
			local k = (i + 1) // 2
			local lift = if i % 2 == 0 then 0.5 else 0
			show(part, C(center + UP * (0.9 + lift + 0.5 * math.sin(t * 7 + k * 2))) * A(0.05 * math.sin(t * 5 + k), -(k / 3 * TAU + spin) + 4.4 - 0.12 * lift, 0.05 * math.cos(t * 4 + k)), V(far * 2.08, 3.4 + 1.6 * lift, far * 2.08), (if i % 2 == 0 then 0.55 else 0.9) * tied)
		end
		for _, f in inner do
			local age = since - f.late
			f.draw(floorAt(center + f.off) - UP * 0.2, f.tall * easeOut(age / 0.16), 2.8, if age > 0 then 1 - smooth((age - 0.25) / 0.5) else 0)
		end
		local dark = smooth(t / 0.3) * (1 - smooth((since - 0.3) / 0.8))
		show(shade, C(ground) * LAY, V(FIELD * 2.1, FIELD * 2.1, 0.05), 0.7 * dark)
		show(pool, C(ground + UP * 0.03) * LAY, V(FIELD * 1.9, FIELD * 1.9, 0.05), if since > 0 then 0.9 * (1 - smooth(since / 0.8)) else 0.3 * dark)
		for i, ring in hoops do
			local u = math.clamp((since - 0.08 * (i - 1)) / 0.55, 0, 1)
			local wide = FIELD * 2.1 * easeOut(u)
			show(ring, C(ground + UP * 0.08 * i) * LAY * A(0, 0, i), V(wide, wide, 0.05), if u > 0 then 0.95 * (1 - smooth((u - 0.3) / 0.7)) else 0)
		end
		face(flare, nearer(center, 3), 22 * easeOut(since / 0.07), 0.3, if since > 0 then 0.9 * (1 - smooth((since - 0.03) / 0.2)) else 0)
		light.Brightness = if since > 0 then 3 * math.exp(-4 * since) else 1.1
	end)
	task.delay(DIVE + 1.2, anchor.Destroy, anchor)
end

-- Lampiao --------------------------------------------------------------------

-- um fantasma atravessa a linha atras de quem vai ficar preso
function Lanterna.lampiaoLanca(root: BasePart)
	local look, target = ceu.toward(root, 34)
	local from = root.Position + UP * 0.8
	local anchor = newAnchor(C(from))
	local ghost = newGhost(anchor)
	local tails = { Energia.raio(anchor, "alma"), Energia.raio(anchor, "sombra") }
	local trail = Energia.peca(anchor, "tubo", "tubo_alma")
	local puffs = {}
	for i = 1, 9 do
		puffs[i] = { draw = newFlame(anchor), far = i / 9 * 34, tall = rnd(1.6, 3) }
	end
	local light = util.newLight(anchor, GREEN, 14)
	anchor.Parent = workspace
	Ataques.soltarAlma(root.Parent, 0.8)
	local low = util.groundY(root)
	local floorAt = chao.floorFinder(low)
	local far, stopped = 1.5, nil :: number?
	local total = 34 / 75 + 0.5
	animate(total, function(t)
		if not stopped then
			far = math.min(34, 1.5 + 75 * t)
			if far >= 34 or (target and target.Parent and ((target.Position - from) * FLAT):Dot(look) - far < 1) then
				stopped = t
			end
		end
		local live = smooth(t / 0.05) * (1 - smooth((if stopped then t - stopped else 0) / 0.14))
		local rise = if target and target.Parent then (target.Position.Y - from.Y) * smooth(far / 14) else 0
		local at = from + look * far + UP * (rise + 0.4 * math.sin(t * 24))
		anchor.Position = at
		ghost(CFrame.lookAt(at, at + look - UP * 0.25), 3.6, 1, live)
		local long = math.min(far, 8)
		for i, part in tails do
			Energia.esticar(part, at - look * long, at - look * 0.6, 1.6 + 0.8 * i, 0.9 * live)
		end
		show(trail, CFrame.lookAt(at - look * long * 0.55, at) * A(0, 0, t * 9), V(2, 2, long), 0.6 * live)
		for _, p in puffs do
			local age = t - (p.far - 1.5) / 75
			p.draw(floorAt(from + look * p.far) - UP * 0.1, p.tall * smooth(age / 0.08), 1.5, if age > 0 and p.far <= far then 1 - smooth((age - 0.1) / 0.3) else 0)
		end
		light.Brightness = 1.2 * live
	end)
	task.delay(total + 0.05, anchor.Destroy, anchor)
end

local DROP = 0.2 -- a queda da lanterna
function Lanterna.lampiao(model: Model)
	local body = model:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not body then
		return
	end
	local scale = math.max(1, model:GetScale())
	local k = 6.6 * scale
	local low = util.groundY(body)
	local side = (body.CFrame.RightVector * FLAT).Unit
	local anchor = newAnchor(C(body.Position))
	local lamp = newLamp(anchor)
	local links = corrente.newChain(anchor, 11, "alma")
	local flames, ghosts = {}, {}
	for i = 1, 7 do
		local a = i / 7 * TAU
		flames[i] = { draw = newFlame(anchor), off = V(math.cos(a), 0, math.sin(a)) * (if i % 2 == 0 then 1.5 else 2.2) * scale, tall = rnd(2.4, 4.4) * scale }
	end
	for i = 1, 3 do
		ghosts[i] = newGhost(anchor)
	end
	local glow, star, splash = Energia.peca(anchor, "plano", "brilho_alma"), Energia.peca(anchor, "plano", "estrela_alma"), Energia.peca(anchor, "plano", "estouro_alma")
	local hoops, pool = { Energia.peca(anchor, "plano", "anel_fumaca"), Energia.peca(anchor, "plano", "anel_fumaca") }, Energia.peca(anchor, "plano", "brilho_alma")
	local light = util.newLight(anchor, GREEN, 30 * scale)
	anchor.Parent = workspace
	Sons.tocar("lampiaoCai", body)
	local freeAt: number?, finished = nil, false
	animate(12, function(t)
		if finished then
			return
		end
		if not freeAt and (not model.Parent or model:GetAttribute("Travado") ~= "Lampiao" or t > 11) then
			freeAt = t
			Sons.tocar("lampiaoAbre", anchor.Position)
		end
		local since = if freeAt then t - freeAt else 0
		if since > 0.9 then
			finished = true
			anchor:Destroy()
			return
		end
		local at = if freeAt then anchor.Position else body.Position
		anchor.Position = at
		local live = 1 - smooth(since / 0.2)
		local landed = t - DROP
		-- cai, bate, balanca e vai parando; o meio dela fica sempre no alvo
		local fall = if landed < 0 then (1 - (t / DROP) ^ 2) * 22 * scale else 0
		local swing = if landed > 0 then 0.2 * math.exp(-1.5 * landed) * math.sin(landed * 8) + 0.03 * math.sin(landed * 2.6) else 0
		local center = at + UP * (fall + (if landed > 0 then 0.5 * math.exp(-9 * landed) * math.sin(landed * 42) else 0) + 5 * scale * since * since)
		local above = center + UP * 30 * scale * math.cos(swing) + side * 30 * scale * math.sin(swing)
		local place, top = hang(center, above, k * (1 + 0.1 * smooth(since / 0.2)), side)
		lamp(place, k * (1 + 0.1 * smooth(since / 0.2)), smooth(t / 0.05) * live, 0)
		corrente.layChain(links, above, top, 2.1 * scale, smooth(t / 0.05) * live, 0, 0)
		local grown = smooth(landed / 0.4)
		for i, f in flames do -- o alvo e o pavio
			f.draw(at + f.off - UP * 2.7 * scale, f.tall * grown * (1 + 1.2 * smooth(since / 0.15)), 2 * scale, 0.9 * grown * (1 - smooth(since / 0.45)))
		end
		for i, draw in ghosts do -- tres rondam a lanterna, olhando para dentro
			local a = i / 3 * TAU + landed * 1.7
			local far = (7.4 + 10 * smooth(since / 0.5)) * scale
			local spot = at + V(math.cos(a) * far, (0.6 * math.sin(landed * 3 + i * 2) + 9 * smooth(since / 0.6)) * scale, math.sin(a) * far)
			draw(CFrame.lookAt(spot, V(at.X, spot.Y - 0.4, at.Z)) * A(0, 0.7 * smooth(since / 0.2), 0), 3.8 * scale, 0.55 + 0.45 * math.sin(landed * 4 + i * 2), smooth((landed - 0.25 - 0.1 * i) / 0.3) * (1 - smooth((since - 0.2) / 0.4)))
		end
		face(glow, at - UP * 0.4, (9 + 0.7 * math.sin(t * 17) + 0.5 * math.sin(t * 29)) * scale, 0, 0.55 * grown * live)
		local hit = if freeAt then since else landed -- o mesmo estouro ao fechar e ao abrir
		if hit > 0 then
			face(star, nearer(at, 4), 18 * scale * easeOut(hit / 0.06), 0.3, 1 - smooth((hit - 0.03) / 0.22))
			face(splash, nearer(at, 2), 12 * scale * easeOut(hit / 0.16), 1, 0.9 * (1 - smooth((hit - 0.05) / 0.3)))
			for i, ring in hoops do
				local u = math.clamp((hit - 0.07 * (i - 1)) / 0.5, 0, 1)
				local wide = 19 * scale * easeOut(u)
				show(ring, if i == 1 then C(at.X, low + 0.15, at.Z) * LAY else C(at) * LAY, V(wide, wide, 0.05), if u > 0 then 0.9 * (1 - smooth((u - 0.2) / 0.8)) else 0)
			end
		end
		local wide = (13 + math.sin(t * 13)) * scale
		show(pool, C(at.X, low + 0.1, at.Z) * LAY, V(wide, wide, 0.05), 0.6 * grown * live)
		light.Brightness = (1 + 0.25 * math.sin(t * 19) + 0.2 * math.sin(t * 31)) * grown * live + 2 * math.exp(-8 * math.max(0, hit)) * (if hit > 0 then 1 else 0)
	end)
end

-- Mangual --------------------------------------------------------------------

-- segundos depois de soltar; iguais a Combate (rajada), Habilidades (marcas) e a animacao
local BEATS, CRASH = { 0.12, 0.38, 0.64 }, 1.14
local BEAT, SPREAD = 0.26, math.rad(108) -- de um golpe ao outro, e ate onde a lanterna vai para cada lado
local SMALL, BIG = 2.7, 5.4
local spinning = setmetatable({}, { __mode = "k" }) :: { [Instance]: BasePart? } -- a lanterna que cada um esta girando; o golpe assume o lugar dela

function Lanterna.mangualCarga(character: Model, duration: number): () -> ()
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart
	local spot, hide = inHand(character)
	local anchor = newAnchor(C(root.Position))
	local lamp, links = newLamp(anchor), corrente.newChain(anchor, 9, "alma")
	local band, glow = Energia.peca(anchor, "arco", "fita_alma"), Energia.peca(anchor, "plano", "estouro_alma")
	local light = util.newLight(anchor, GREEN, 18)
	anchor.Parent = workspace
	spinning[character] = anchor
	local now, stopped = 0, nil :: number?
	animate(duration, function(t) -- gira por cima da cabeca e a corrente vai soltando
		if spinning[character] ~= anchor then
			return
		end
		now = t
		local fade = if stopped then 1 - smooth((t - stopped) / 0.08) else 1
		hide(fade)
		local look = (root.CFrame.LookVector * FLAT).Unit
		local frame = CFrame.lookAt(root.Position, root.Position + look)
		local from, u = spot(), smooth(t / duration)
		local a = math.rad(18) - TAU * (1 - u) -- termina a direita, de onde sai o primeiro golpe
		local far = 1.5 + 5.5 * u
		local center = from + frame:VectorToWorldSpace(V(math.cos(a) * far, 0.6, math.sin(a) * far))
		local k = 1 + (SMALL - 1) * u
		local place, top = hang(center, from, k, UP)
		lamp(place, k, fade, 1)
		corrente.layChain(links, from, top, 0.9, fade, 0, 0)
		show(band, CFrame.lookAt(from + UP * 0.6, from + UP * 0.6 + look) * A(0, -a + 4.4, 0), V(far * 2.1, 2.6, far * 2.1), 0.85 * u * fade)
		face(glow, center, 3.4 * k * 0.6, t * 5, 0.5 * fade)
		anchor.Position = center
		light.Brightness = 1.2 * u * fade
	end)
	task.delay(duration + 0.02, function()
		anchor:Destroy()
		if spinning[character] == anchor then
			spinning[character] = nil
			hide(0)
		end
	end)
	return function()
		stopped = stopped or now
	end
end

function Lanterna.mangual(root: BasePart)
	local held = spinning[root.Parent :: Model]
	if held then
		spinning[root.Parent :: Model] = nil
		held:Destroy()
	end
	local spot, hide = inHand(root.Parent :: Model)
	local low = util.groundY(root)
	local floorAt = chao.floorFinder(low)
	local target: BasePart? = caca.prey(root, 26, 7)
	local anchor = newAnchor(C(root.Position))
	local lamp, links = newLamp(anchor), corrente.newChain(anchor, 26, "alma")
	local glow, tail = Energia.peca(anchor, "plano", "brilho_alma"), {}
	for i = 1, 7 do
		tail[i] = Energia.peca(anchor, "plano", "labareda_alma")
	end
	local hits = {}
	for i, em in BEATS do
		hits[i] = {
			em = em, bands = { Energia.peca(anchor, "arco", "fita_sombra"), Energia.peca(anchor, "arco", "fita_alma") }, at = nil :: Vector3?, way = V(), ghost = newGhost(anchor),
			star = Energia.peca(anchor, "plano", "estrela_alma"), splash = Energia.peca(anchor, "plano", "estouro_alma"), dark = Energia.peca(anchor, "plano", "estouro_sombra"), hoop = Energia.peca(anchor, "plano", "anel_fumaca"),
		}
	end
	local flames, spirits, rocks = {}, {}, {}
	for i = 1, 12 do
		local a = i / 12 * TAU
		flames[i] = { draw = newFlame(anchor), off = V(math.cos(a), 0, math.sin(a)) * (if i % 2 == 0 then 3.2 else 6.2), tall = rnd(7, 11), late = if i % 2 == 0 then 0 else 0.07 }
	end
	for i = 1, 5 do
		spirits[i] = { draw = newGhost(anchor), a = i / 5 * TAU, late = 0.03 * i, pace = rnd(0.9, 1.15) }
	end
	for i = 1, 12 do
		local a = rnd(0, TAU)
		rocks[i] = { part = util.rock(anchor), v = V(math.cos(a) * rnd(6, 15), rnd(16, 30), math.sin(a) * rnd(6, 15)), spin = rnd(4, 11) }
		rocks[i].part.Transparency = 1
	end
	local flare, hoops = Energia.peca(anchor, "plano", "estrela_alma"), { Energia.peca(anchor, "plano", "anel_fumaca"), Energia.peca(anchor, "plano", "anel_fumaca") }
	local pool = Energia.peca(anchor, "plano", "brilho_alma")
	local light = util.newLight(anchor, GREEN, 30)
	anchor.Parent = workspace

	local frame, long, goal = CFrame.identity, 16, Vector3.zero
	local function aimAt()
		local look = (root.CFrame.LookVector * FLAT).Unit
		frame = CFrame.lookAt(root.Position, root.Position + look)
		goal = if target and target.Parent then target.Position else root.Position + look * 15
		long = math.clamp(((goal - root.Position) * FLAT).Magnitude, 8, 25)
	end
	aimAt()
	local function sweep(t: number): (number, number) -- de um lado ao outro, como um pendulo: passa pelo alvo em cada batida
		local phase = PI * (t - BEATS[1]) / BEAT
		return -SPREAD * math.sin(phase), math.cos(phase) ^ 2
	end
	local function side(t: number): Vector3
		local turn, near = sweep(t)
		local far = long * (0.6 + 0.4 * near)
		return frame * V(math.sin(turn) * far, 0, -math.cos(turn) * far) + UP * ((goal.Y - root.Position.Y) * near + 3.4 * (1 - near))
	end
	local RISE, FALL = BEATS[3] + BEAT / 2, CRASH - 0.13
	local function place(t: number): Vector3
		if t < RISE then
			return side(t)
		end
		local peak = frame * V(0, 17, 1.5)
		if t < FALL then -- sobe pela esquerda e para um instante no alto
			local u = easeOut((t - RISE) / (FALL - RISE))
			local start, bend = side(RISE), frame * V(-9, 13, 8)
			return start:Lerp(bend, u):Lerp(bend:Lerp(peak, u), u)
		end
		local u = math.min(1, (t - FALL) / (CRASH - FALL)) ^ 2
		local bend = frame * V(0, 15, -long * 0.85)
		local stop = V(goal.X, math.max(goal.Y, floorAt(goal).Y + 3.2), goal.Z)
		return peak:Lerp(bend, u):Lerp(bend:Lerp(stop, u), u)
	end

	local rest = nil :: Vector3?
	local total = CRASH + 1.35
	animate(total, function(t)
		if not root.Parent then
			return
		end
		local since = t - CRASH
		if since < 0 then
			aimAt()
		end
		local gone = smooth((since - 0.3) / 0.3)
		hide(1 - gone)
		local from = spot()
		if since >= 0 and not rest then
			rest = place(CRASH)
			Ataques.pancada(floorAt(rest :: Vector3) + UP * 0.1, 11, "alma")
		end
		local at = rest or place(t)
		local k = SMALL + (BIG - SMALL) * smooth((t - RISE) / (FALL - RISE))
		if rest then
			at += V(0.25 * math.sin(since * 60), 0, 0.25 * math.cos(since * 53)) * math.exp(-12 * since)
		end
		local where, top = hang(at, from, k, UP)
		lamp(where, k, 1 - gone, 1 - smooth(since / 0.1))
		corrente.layChain(links, from, top, 0.95 + 0.3 * smooth((t - RISE) / 0.2), 1 - smooth((since - 0.12) / 0.25), if since > 0 then 1.5 * smooth(since / 0.2) else 0, 0)
		anchor.Position = at
		face(glow, at, k * 2.6, 0, 0.6 * (1 - gone))
		local camera, head = workspace.CurrentCamera, at
		for i, part in tail do -- o fogo que ela arrasta: labaredas em fila, cada uma virada para onde a lanterna passou; parada, queima para cima
			local back = if since < 0 then place(math.max(0, t - 0.01 * i)) else at
			local way = back - head + UP * 0.5
			local tall = way.Magnitude * 2.1 + k * (1.3 - 0.1 * i)
			local up = way.Unit
			local middle = head + up * tall * 0.36
			local right = if camera then up:Cross(camera.CFrame.Position - middle) else Vector3.zero
			if right.Magnitude > 1e-3 then
				local wide = k * (1.75 - 0.17 * i) * (1 + 0.12 * math.sin(t * 50 + i * 2))
				show(part, CFrame.fromMatrix(middle, right.Unit, up) * A(0, if i % 2 == 0 then PI else 0, 0), V(wide, tall, 0.05), (1 - 0.09 * i) * (1 - smooth(since / 0.06)))
			end
			head = back
		end
		for i, h in hits do
			local age = t - h.em
			local flip = i % 2 == 1 -- o primeiro e o terceiro vao da direita para a esquerda
			local turn = (sweep(math.clamp(t, h.em - BEAT / 2, h.em + BEAT / 2)))
			local a = turn - PI / 2
			local seen = smooth((age + 0.1) / 0.07) * (1 - smooth((age - 0.06) / 0.2))
			for j, part in h.bands do
				local size = long * (2.12 - 0.06 * j)
				local plane = frame * C(0, (goal.Y - root.Position.Y) + 0.6, 0) * A(0, 0, if flip then 0.1 else -0.1)
				show(part, if flip then plane * A(0, -(a + 4.4), 0) * A(PI, 0, 0) else plane * A(0, -(a - 4.4), 0), V(size, 5.5 - j, size), (if j == 1 then 0.7 else 1) * seen)
			end
			if age >= 0 then
				if not h.at then
					h.at, h.way = goal, frame.RightVector * (if flip then -1 else 1)
				end
				local spotHit = h.at :: Vector3
				face(h.star, nearer(spotHit, 3), 10 * easeOut(age / 0.05), i, 1 - smooth((age - 0.03) / 0.16))
				face(h.dark, spotHit, 8 * easeOut(age / 0.18), i * 2, 0.8 * (1 - smooth((age - 0.05) / 0.3)))
				face(h.splash, nearer(spotHit, 1.5), 7 * easeOut(age / 0.14), i * 3, 1 - smooth((age - 0.03) / 0.28))
				local wide = 10 * easeOut(age / 0.3)
				show(h.hoop, CFrame.lookAt(spotHit, spotHit + h.way), V(wide, wide, 0.05), 0.9 * (1 - smooth(age / 0.35)))
				-- cada pancada solta um fantasma, que segue no embalo
				local fly = spotHit + h.way * 15 * easeOut(age / 0.55) + UP * 7 * (age / 0.55) ^ 1.5
				h.ghost(CFrame.lookAt(fly, fly + h.way + UP * 0.5), 1.5 + 2.6 * easeOut(age / 0.2), 1, smooth(age / 0.06) * (1 - smooth((age - 0.25) / 0.35)))
			end
		end
		if since >= 0 then
			local ground = floorAt(at)
			face(flare, nearer(at, 5), 30 * easeOut(since / 0.06), 0.3, 1 - smooth((since - 0.04) / 0.25))
			for i, f in flames do
				local age = since - f.late
				f.draw(floorAt(at + f.off) - UP * 0.2, f.tall * easeOut(age / 0.13) * (1 - 0.5 * smooth((age - 0.25) / 0.8)), 4, if age > 0 then 1 - smooth((age - 0.45) / 0.55) else 0)
			end
			for i, s in spirits do -- as almas escapam em espiral
				local age = since - s.late
				local a = s.a + age * 5 * s.pace
				local far = 2 + 5.5 * easeOut(age / 0.7)
				local p = at + V(math.cos(a) * far, -1 + 15 * s.pace * (age / 1.1) ^ 1.2, math.sin(a) * far)
				if age > 0 then
					s.draw(CFrame.lookAt(p, p + V(-math.sin(a), 0.9, math.cos(a))), 4.4, 1, smooth(age / 0.08) * (1 - smooth((age - 0.6) / 0.5)))
				end
			end
			for _, r in rocks do
				r.part.CFrame = C(ground + r.v * since - UP * 42 * since * since) * A(r.spin * since, r.spin * since * 0.7, 0)
				r.part.Transparency = smooth((since - 0.5) / 0.3)
			end
			for i, ring in hoops do
				local u = math.clamp((since - 0.08 * (i - 1)) / 0.55, 0, 1)
				local wide = 26 * easeOut(u)
				show(ring, C(ground + UP * 0.12 * i) * LAY, V(wide, wide, 0.05), if u > 0 then 0.95 * (1 - smooth((u - 0.25) / 0.75)) else 0)
			end
			show(pool, C(ground + UP * 0.1) * LAY, V(24, 24, 0.05), 0.9 * (1 - smooth((since - 0.1) / 0.9)))
		end
		light.Brightness = if since > 0 then 3.4 * math.exp(-4 * since) else 1.3
	end)
	task.delay(total + 0.05, function()
		anchor:Destroy()
		hide(0)
	end)
end

return Lanterna
