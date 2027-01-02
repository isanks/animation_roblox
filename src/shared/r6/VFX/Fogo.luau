--!strict
-- Fogo com volume: chamas, linguas, bolas de fogo e lascas feitas de malha viva (Energia.viva). Brilham sozinhas, de dia ou de noite, e
-- tem frente, lado e costas: nada aqui e imagem virada para a camera.
-- Destino: ReplicatedStorage.VFX

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Energia = require(ReplicatedStorage:WaitForChild("Energia") :: ModuleScript) :: any
local base = (require(script.Parent:WaitForChild("Efeitos") :: ModuleScript) :: any).util
local newAnchor, animate, easeOut, smooth = base.newAnchor, base.animate, base.easeOut, base.smooth

local Fogo = {}

local V, C, A = Vector3.new, CFrame.new, CFrame.Angles
local UP, TAU, PI = Vector3.yAxis, math.pi * 2, math.pi
-- cada fogo: as malhas dele, quantas sao, a lasca e a cor da casca de fora (a mesma chama, mais escura)
local TIPOS: { [string]: { malha: string, quantas: number, lasca: string, casca: Color3 } } = {
	brasa = { malha = "chama", quantas = 3, lasca = "petala", casca = Color3.fromRGB(244, 150, 96) },
	alma = { malha = "alma", quantas = 2, lasca = "petala_alma", casca = Color3.fromRGB(60, 190, 130) },
	frio = { malha = "frio", quantas = 2, lasca = "petala_frio", casca = Color3.fromRGB(70, 120, 220) },
	negro = { malha = "negro", quantas = 2, lasca = "petala_negra", casca = Color3.fromRGB(150, 130, 160) }, -- fogo de sombra: nao brilha
}
local random = Random.new()
local function rnd(a: number, b: number): number
	return random:NextNumber(a, b)
end

-- solida enquanto viva; so fica transparente quando ja esta quase no fim
local function put(part: MeshPart?, cframe: CFrame, size: Vector3, alpha: number)
	if part then
		if alpha <= 0.02 then
			part.Transparency = 1
			return
		end
		part.Size, part.CFrame, part.Transparency = size, cframe, 1 - math.clamp(alpha, 0, 1)
	end
end

-- tipo: nada = brasa; true = alma; "frio" = azul; "negro" = sombra. thin = sem a casca, para as pequenas ou para quando ha muitas
type Tipo = (boolean | string)?
local function kind(tipo: Tipo): { malha: string, quantas: number, lasca: string, casca: Color3 }
	return TIPOS[if tipo == true then "alma" elseif typeof(tipo) == "string" then tipo else "brasa"]
end
local function pair(parent: Instance, tipo: Tipo, thin: boolean?): (MeshPart?, MeshPart?)
	local set = kind(tipo)
	local name = set.malha .. random:NextInteger(1, set.quantas)
	local heart = Energia.viva(parent, name)
	local shell = if thin then nil else Energia.viva(parent, name)
	if shell then
		shell.Color = set.casca
	end
	return heart, shell
end

-- Chama em pe. draw(pe, largura, altura, brilho, inclinacao): inclinacao = para onde a ponta vai (sem ela, para cima)
export type Chama = (Vector3, number, number, number, Vector3?) -> ()
function Fogo.chama(parent: Instance, tipo: Tipo, thin: boolean?): Chama
	local heart, shell = pair(parent, tipo, thin)
	local turn = A(0, rnd(0, TAU), 0)
	return function(foot, wide, tall, alpha, lean)
		local k = math.clamp(alpha, 0, 1)
		tall, wide = math.max(0.05, tall * (0.45 + 0.55 * k)), math.max(0.05, wide * 1.45 * (0.4 + 0.6 * k))
		local frame = C(foot)
		if lean then
			local up = lean.Unit
			local side = up:Cross(if math.abs(up.Z) > 0.9 then Vector3.xAxis else Vector3.zAxis).Unit
			frame = CFrame.fromMatrix(foot, side, up)
		end
		local solid = smooth(k / 0.3)
		put(heart, frame * C(0, tall * 0.47, 0) * turn, V(wide, tall, wide), solid)
		put(shell, frame * C(0, tall * 0.54, 0) * turn, V(wide * 1.25, tall * 1.16, wide * 1.25), 0.42 * solid)
	end
end

-- Lingua comprida que sai de um ponto: uma lamina em chamas, uma cauda. draw(quadro com -Z para a ponta, largura, comprimento, brilho)
-- cor: multiplica a da chama (mais escura, para ela nao brigar com o que esta aceso ao lado)
function Fogo.lingua(parent: Instance, tipo: Tipo, thin: boolean?, cor: Color3?): (CFrame, number, number, number) -> ()
	local heart, shell = pair(parent, tipo, thin)
	if heart and cor then
		heart.Color = cor
	end
	local turn = A(-PI / 2, 0, 0) * A(0, rnd(0, TAU), 0)
	return function(frame, wide, long, alpha)
		local solid = smooth(alpha / 0.35)
		long, wide = math.max(0.05, long), math.max(0.05, wide * 1.45)
		put(heart, frame * C(0, 0, -long * 0.47) * turn, V(wide, long, wide), solid)
		put(shell, frame * C(0, 0, -long * 0.53) * turn, V(wide * 1.25, long * 1.14, wide * 1.25), 0.42 * solid)
	end
end

-- Bola de fogo, para o primeiro clarao: dura pouco e some encolhendo. draw(centro, diametro, calor, brilho, giro): calor 1 = quase branca
local HOT, DIM = Color3.new(1, 1, 1), Color3.fromRGB(255, 176, 128)
function Fogo.bola(parent: Instance): (Vector3, number, number, number, number) -> ()
	local part = Energia.viva(parent, "bola" .. random:NextInteger(1, 2))
	local turn, axis = A(rnd(0, TAU), rnd(0, TAU), 0), random:NextUnitVector()
	return function(at, size, heat, alpha, spin)
		if part then
			part.Color = DIM:Lerp(HOT, math.clamp(heat, 0, 1))
			put(part, C(at) * CFrame.fromAxisAngle(axis, spin) * turn, Vector3.one * math.max(size, 0.05), alpha)
		end
	end
end

-- Lascas de fogo ao vento: solta(de onde, velocidade, vida, tamanho) usa a mais antiga; anda(dt) move todas.
export type Lascas = { solta: (Vector3, Vector3, number, number) -> (), anda: (number) -> () }
function Fogo.lascas(parent: Instance, count: number, tipo: Tipo): Lascas
	local list, last = {}, 0
	for i = 1, count do
		list[i] = { part = Energia.viva(parent, kind(tipo).lasca), at = Vector3.zero, v = Vector3.zero, born = 0, life = 0, size = 1, axis = random:NextUnitVector(), spin = rnd(4, 11), sway = rnd(0, TAU) }
	end
	return {
		solta = function(at, v, life, size)
			last = last % count + 1
			local item = list[last]
			item.at, item.v, item.born, item.life, item.size = at, v, 0, life, size
		end,
		anda = function(dt)
			for _, item in list do
				if item.life > 0 then
					item.born += dt
					local u = item.born / item.life
					if u >= 1 then
						item.life = 0
						put(item.part, C(), Vector3.one, 0)
					else
						item.v = item.v * math.exp(-1.7 * dt) + V(3 * math.sin(item.born * 7 + item.sway), 3.2, 3 * math.cos(item.born * 6 + item.sway)) * dt
						item.at += item.v * dt
						local k = item.size * smooth(u / 0.1) * (1 - u) ^ 0.7
						put(item.part, CFrame.lookAt(item.at, item.at + item.v + V(0, 0.01, 0)) * A(-PI / 2, 0, 0) * CFrame.fromAxisAngle(item.axis, item.born * item.spin * 0.4), V(k, k * 1.3, k), 1)
					end
				end
			end
		end,
	}
end

-- Explosao: um clarao que incha e encolhe, linguas de fogo que saem dele para todo lado e lascas voando. `k` = 1: uns 7 studs de raio.
-- rumo = para onde o golpe empurra
function Fogo.estouro(at: Vector3, k: number, rumo: Vector3?)
	local anchor = newAnchor(C(at))
	local puffs, tongues, flakes = {}, {}, Fogo.lascas(anchor, 26)
	local push = rumo or Vector3.zero
	for i = 1, 4 do
		local a = i * 2.1 + rnd(-0.3, 0.3)
		puffs[i] = { draw = Fogo.bola(anchor), dir = if i == 1 then V() else V(math.cos(a), rnd(0.1, 0.8), math.sin(a)), size = (if i == 1 then 5 else rnd(2, 3.2)) * k, late = if i == 1 then 0 else rnd(0.02, 0.06), spin = rnd(-2, 2) }
	end
	for i = 1, 16 do -- em espiral pela meia esfera de cima, umas mais longas que as outras
		local high = 0.06 + 0.88 * ((i * 0.618) % 1)
		local a, flat = i * 2.4 + rnd(-0.2, 0.2), math.sqrt(1 - high * high)
		tongues[i] = { draw = Fogo.lingua(anchor, false, i % 2 == 0), dir = (V(math.cos(a) * flat, high, math.sin(a) * flat) + push * 0.5).Unit, far = rnd(2.4, 5) * k, long = rnd(3.4, 6.8) * k, wide = rnd(1.5, 2.7) * k, late = rnd(0, 0.07), life = rnd(0.45, 0.8) }
	end
	anchor.Parent = workspace
	for _ = 1, 26 do
		local dir = random:NextUnitVector()
		flakes.solta(at + dir * k, (V(dir.X, math.abs(dir.Y) + 0.3, dir.Z) * rnd(9, 26) + push * 8) * math.sqrt(k), rnd(0.7, 1.5), rnd(0.5, 1.3) * math.sqrt(k))
	end
	local before = 0
	animate(1.6, function(t: number)
		flakes.anda(t - before)
		before = t
		for _, p in puffs do
			local u = (t - p.late) / 0.3
			local size = p.size * easeOut(u / 0.3) * (1 - smooth((u - 0.3) / 0.7))
			p.draw(at + (p.dir + push * 0.3) * 1.7 * k * easeOut(u), size, 1 - u, if u > 0 and u < 1 then 1 else 0, p.spin * u)
		end
		for _, f in tongues do
			local u = (t - f.late) / f.life
			if u > 0 and u < 1 then
				local dir = (f.dir + UP * 0.5 * u * u).Unit -- no fim o fogo volta a subir
				local from = at + dir * f.far * easeOut(u)
				local left = 1 - smooth((u - 0.35) / 0.65)
				f.draw(CFrame.lookAt(from, from + dir + V(0.001, 0, 0.002)), f.wide * (0.3 + 0.7 * left), f.long * easeOut(u / 0.25) * (0.25 + 0.75 * left), if left > 0.03 then 1 else 0)
			else
				f.draw(C(at), 0, 0, 0)
			end
		end
	end)
	task.delay(1.9, anchor.Destroy, anchor)
end

-- Coluna de fogo que sobe do chao, gira e baixa ate se apagar.
function Fogo.coluna(at: Vector3, radius: number, high: number, seconds: number)
	local anchor = newAnchor(C(at))
	local list = {}
	for i = 1, 9 do
		list[i] = { draw = Fogo.chama(anchor, false, i > 4), a = i / 8 * TAU, r = if i == 1 then 0 else radius * rnd(0.35, 0.8), tall = high * (if i == 1 then 1.1 else rnd(0.5, 0.9)), late = if i == 1 then 0 else rnd(0, 0.12) }
	end
	anchor.Parent = workspace
	animate(seconds, function(t: number)
		for _, f in list do
			local s = t - f.late
			local up = easeOut(s / 0.14)
			local off = smooth((t - seconds * 0.5) / (seconds * 0.5))
			local a = f.a + t * 5
			f.draw(at + V(math.cos(a) * f.r, 0, math.sin(a) * f.r), radius * (if f.r == 0 then 1.5 else 0.9) * (1 - 0.6 * off), f.tall * up * (1 - 0.75 * off), if s > 0 then 1 - off else 0)
		end
	end)
	task.delay(seconds + 0.2, anchor.Destroy, anchor)
end

-- O fogo do mundo -------------------------------------------------------------
-- vestir(e): no lugar das particulas de fogo de um emissor (tochas, braseiros, fogueira, chefes, brasas que voam) entra a chama de malha.
-- O emissor continua mandando: Enabled e Rate acendem e apagam, Size da o tamanho e Color escolhe o fogo. Em movimento, a ponta fica para tras.

type Vestido = { e: ParticleEmitter, size: number, tipo: string, folder: Folder?, draws: { Chama }, off: { Vector3 }, last: Vector3, v: Vector3, power: number, still: boolean, phase: number }
local dressed: { [ParticleEmitter]: Vestido } = {}
local FAR = 150
local loop: RBXScriptConnection? = nil
local nextLook = 0

local function spotOf(e: ParticleEmitter): Vector3?
	local parent = e.Parent
	if parent and parent:IsA("Attachment") then
		return parent.WorldPosition
	elseif parent and parent:IsA("BasePart") then
		return parent.Position
	end
	return nil
end
local function undress(item: Vestido)
	if item.folder then
		item.folder:Destroy()
		item.folder, item.draws = nil, {}
	end
end
local function burn(dt: number)
	local camera = workspace.CurrentCamera
	if not camera or not Energia.pronta then
		return
	end
	local now = os.clock()
	local look = now >= nextLook
	if look then
		nextLook = now + 0.3
	end
	for e, item in dressed do
		local at = spotOf(e)
		if not at or not e:IsDescendantOf(workspace) then
			undress(item)
			if not e.Parent then
				dressed[e] = nil
			end
			continue
		end
		if look then
			local near = (camera.CFrame.Position - at).Magnitude < FAR
			if near and not item.folder then
				local folder = Instance.new("Folder")
				folder.Name, folder.Parent = "FogoVivo", workspace
				item.folder, item.still, item.last, item.v = folder, false, at, Vector3.zero
				for i = 1, if item.size > 2.4 then 3 else 1 do
					item.draws[i] = Fogo.chama(folder, item.tipo, item.size < 0.5)
				end
				e.Transparency = NumberSequence.new(1) -- as particulas saem de cena so quando a chama entra
			elseif not near and item.folder then
				undress(item)
			end
		end
		if not item.folder then
			continue
		end
		local want = if e.Enabled and e.Rate > 0.5 then 1 else 0
		item.v = item.v:Lerp((at - item.last) / math.max(dt, 1 / 240), 1 - math.exp(-14 * dt))
		local moving = item.v.Magnitude > 0.3
		if item.still and not moving and math.abs(want - item.power) < 0.01 then
			continue -- parada e acesa: a malha ja se mexe sozinha
		end
		item.last = at
		item.power += (want - item.power) * (1 - math.exp(-7 * dt))
		item.still = not moving
		local wind = if moving then item.v * 0.55 else Vector3.zero
		local lean = UP * 9 - wind
		local stretch = 1 + math.min(1.2, wind.Magnitude * 0.03)
		for i, draw in item.draws do
			local k = item.size * (if i == 1 then 1 else 0.72)
			draw(at + item.off[i] - UP * 0.25 * k, k * 0.95, k * 1.9 * stretch, item.power, if moving then lean else nil)
		end
	end
	if next(dressed) == nil and loop then
		loop:Disconnect()
		loop = nil
	end
end

function Fogo.vestir(e: ParticleEmitter)
	if dressed[e] then
		return
	end
	local size = 0
	for _, key in e.Size.Keypoints do
		size = math.max(size, key.Value)
	end
	local keys = e.Color.Keypoints
	local tint = keys[math.min(2, #keys)].Value
	local tipo = if tint.B > tint.R then "frio" elseif tint.G > tint.R then "alma" else "brasa"
	local turn = rnd(0, TAU)
	local function out(k: number): Vector3
		return V(math.cos(turn + k * 2.4), 0, math.sin(turn + k * 2.4)) * size * 0.3
	end
	dressed[e] = { e = e, size = size, tipo = tipo, folder = nil, draws = {}, off = { Vector3.zero, out(1), out(2) }, last = spotOf(e) or Vector3.zero, v = Vector3.zero, power = 0, still = false, phase = turn }
	if not loop then
		loop = RunService.PreRender:Connect(burn)
	end
end
-- Veste todo fogo que existir, ou vier a existir, debaixo de `root`.
function Fogo.vestirTudo(root: Instance)
	local function check(item: Instance)
		if item:IsA("ParticleEmitter") and string.find(item.Texture, "fire_main", 1, true) then
			Fogo.vestir(item)
		end
	end
	root.DescendantAdded:Connect(function(item)
		if item:IsA("ParticleEmitter") then
			task.defer(check, item) -- quem criou ainda vai dizer a cor e o tamanho
		end
	end)
	for _, item in root:GetDescendants() do
		check(item)
	end
end

return Fogo
