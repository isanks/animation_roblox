--!strict
-- VFX de Dia em Chamas, a final do Fogareu. Abertura: o fogo corre pelo chao. Cena: escurece; ele crava a espada e o fogo sai dela pelos dois
-- lados ate fechar a volta no alvo; o calor da volta toda entra no ferro; a espada sai branca, vira uma labareda do tamanho do ceu e a noite
-- clareia; um corte so, de cima para baixo, abre o chao e parte a volta de fogo ao meio.
-- Segundos iguais aos da animacao DiaEmChamas (GeradorR6), de Habilidades e de Cena. Destino: ReplicatedStorage.VFX

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Debris = game:GetService("Debris")

local Energia = require(ReplicatedStorage:WaitForChild("Energia") :: ModuleScript) :: any
local Corte = require(script.Parent:WaitForChild("EfeitosCorte") :: ModuleScript) :: any
local Pedras = require(script.Parent:WaitForChild("Pedras") :: ModuleScript) :: any
local Fogo = require(script.Parent:WaitForChild("Fogo") :: ModuleScript) :: any
local Brasa = (require(script.Parent:WaitForChild("EfeitosFogareu") :: ModuleScript) :: any).util
local chao = (require(script.Parent:WaitForChild("EfeitosLua") :: ModuleScript) :: any).util
local base = (require(script.Parent:WaitForChild("Efeitos") :: ModuleScript) :: any).util
local util = (require(script.Parent:WaitForChild("EfeitosEclipse") :: ModuleScript) :: any).util
local cena = (require(script.Parent:WaitForChild("EfeitosChefes") :: ModuleScript) :: any).util
local newAnchor, animate, easeOut, smooth = base.newAnchor, base.animate, base.easeOut, base.smooth
local rnd, show, face = util.rnd, util.show, util.face
local flame, burn, embers, soot, bladeFire, slam, lookOf = Brasa.flame, Brasa.burn, Brasa.embers, Brasa.soot, Brasa.bladeFire, Brasa.slam, Brasa.lookOf

local Dia = {}

local V, C, A, PI, TAU = Vector3.new, CFrame.new, CFrame.Angles, math.pi, math.pi * 2
local FLAT, UP = V(1, 0, 1), Vector3.yAxis
local WHITE, ORANGE, LAVA, DUST = Color3.new(1, 1, 1), Brasa.ORANGE, Brasa.LAVA, Color3.fromRGB(116, 78, 62)
local random = Random.new()

-- Abertura: a parede baixa de fogo que corre pelo chao. Alcance e velocidade iguais a Combate.
function Dia.lancar(root: BasePart): () -> ()
	local look = lookOf(root)
	local right, floorAt = look:Cross(UP), chao.floorFinder(util.groundY(root))
	local start = root.Position + look * 4
	local anchor = newAnchor(C(floorAt(start)))
	local list, seams = {}, {}
	for i = 1, 14 do
		local far = 34 * (i - 0.4) / 14
		list[i] = { far = far, main = flame(anchor, floorAt(start + look * far + right * rnd(-0.3, 0.3)), rnd(1.5, 2.1), rnd(3, 4.6), 9, 0.75, false, UP - look * 0.35), side = flame(anchor, floorAt(start + look * far + right * (if i % 2 == 0 then 1.2 else -1.2)), 0.9, rnd(1.2, 2.2), 9, 0.6, true, UP - look * 0.4) }
	end
	for i = 1, 6 do
		seams[i] = { from = floorAt(start + look * 5.8 * (i - 1)) + UP * 0.1, to = floorAt(start + look * 5.8 * i) + UP * 0.1, far = 5.8 * (i - 1), parts = { Energia.raio(anchor, "ruina"), Energia.raio(anchor, "brasa") } }
	end
	local head, tail = Fogo.bola(anchor), Fogo.lingua(anchor, false)
	local light, shower = util.newLight(anchor, ORANGE, 20), embers(anchor, 160, 20)
	shower.Enabled = true
	anchor.Parent = workspace
	slam(floorAt(root.Position + look * 4.6), look, 0.7)
	local now, stopped = 0, nil :: number?
	animate(1.5, function(t)
		now = t
		local far = math.min(36, 80 * math.min(t, stopped or 9))
		if far >= 36 and not stopped then
			stopped = t
		end
		local at = floorAt(start + look * far) + UP * 0.9
		local shown = if stopped then 1 - smooth((t - stopped) / 0.12) else 1
		head(at, 2.2, 1, shown, t * 18)
		tail(CFrame.lookAt(at, at - look + UP * 0.25), 1.7, 6, shown)
		anchor.Position, shower.Enabled = at, not stopped
		local wave = {}
		for _, f in list do
			if f.main.late > 8 and far >= f.far then
				f.main.late, f.side.late = t, t + 0.05
			end
			table.insert(wave, f.main)
			table.insert(wave, f.side)
		end
		burn(wave, t)
		for _, s in seams do
			local u = math.clamp((far - s.far) / 5.8, 0, 1)
			local alpha = (if u > 0.05 then 1 else 0) * (1 - smooth((t - s.far / 80 - 0.35) / 0.6))
			Energia.esticar(s.parts[1], s.from, s.from:Lerp(s.to, u), 2.4, 0.9 * alpha, UP)
			Energia.esticar(s.parts[2], s.from + UP * 0.03, s.from:Lerp(s.to, u) + UP * 0.03, 1.5, alpha, UP)
		end
		light.Brightness = 0.9 * shown
	end)
	Debris:AddItem(anchor, 1.8)
	return function()
		stopped = stopped or now
	end
end

-- segundos da cena
local FAR, RING = 12, 8.9
local NIGHT, STAB, LIT, CLOSED, DRAIN, PULL, RAISE, CUT = 0.5, 1.4, 1.55, 2.35, 2.55, 3.55, 3.72, 5
local COUNT = 34

local active: { [Model]: () -> () } = {}
function Dia.emChamas(character: Model, _duration: number, victim: BasePart?): () -> ()
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart
	local weapon = character:FindFirstChild("Espada") :: BasePart?
	local way = ((if victim then victim.Position else root.Position + root.CFrame.LookVector * FAR) - root.Position) * FLAT
	local look = if way.Magnitude > 0.5 then way.Unit else root.CFrame.LookVector
	local low = util.groundY(root)
	local floorAt = chao.floorFinder(low)
	local ground = V(root.Position.X, low, root.Position.Z)
	local stage = CFrame.lookAt(ground, ground + look)
	local right = stage.RightVector
	local spot = floorAt(stage * V(0, 0, -FAR))
	local stab = floorAt(stage * V(0, 0, -2.9))
	local mine = Players:GetPlayerFromCharacter(character) == Players.LocalPlayer

	local folder = Instance.new("Folder")
	folder.Name = "Efeito"
	local anchor = newAnchor(stage)
	anchor.Parent = folder

	-- a volta de fogo: cada chama sabe o lado (a metade que o corte vai separar) e quando a frente chega nela
	local function around(a: number, radius: number): Vector3 -- 0 = junto da espada; PI = atras do alvo
		return stage * V(math.sin(a) * radius, 0, -FAR + math.cos(a) * radius)
	end
	local ring = {}
	for i = 1, COUNT do
		local a = ((i - 0.5) / COUNT * 2 - 1) * PI
		local outer = i % 3 == 0
		local at = floorAt(around(a, RING + (if outer then 1.5 else rnd(-0.35, 0.35))))
		ring[i] = { draw = Fogo.chama(anchor, false, i % 2 == 0), at = at - UP * 0.25, a = math.abs(a) / PI, side = math.sign(a), out = ((at - spot) * FLAT).Unit, wide = if outer then rnd(1.5, 2) else rnd(2.3, 3), tall = if outer then rnd(2.4, 3.4) else rnd(4.8, 6.8), phase = rnd(0, TAU) }
	end
	local seams = {}
	for i = 1, 18 do
		local side = if i % 2 == 0 then 1 else -1
		local k = math.floor((i - 1) / 2)
		seams[i] = { from = floorAt(around(side * k / 9 * PI, RING)) + UP * 0.1, to = floorAt(around(side * (k + 1) / 9 * PI, RING)) + UP * 0.1, k = k / 9, side = side, parts = { Energia.raio(anchor, "ruina"), Energia.raio(anchor, "brasa") } }
	end
	-- o calor que corre pela volta ate a espada
	local streams = {}
	for i = 1, 18 do
		streams[i] = { draw = Fogo.lingua(anchor, false, i % 3 ~= 0), side = if i % 2 == 0 then 1 else -1, phase = (i * 0.618) % 1, high = rnd(0.8, 3.4), inner = rnd(0.2, 2.2), fast = rnd(1.5, 2) }
	end
	local grip: { any } = {} -- o fogo que segura o alvo
	for i = 1, 7 do
		local a = i / 7 * TAU
		grip[i] = { draw = Fogo.chama(anchor, false, i % 2 == 0), dir = V(math.cos(a), 0, math.sin(a)), tall = rnd(2.2, 3.4), phase = rnd(0, TAU) }
	end
	local blaze = bladeFire(character, anchor, 7)
	-- a espada do tamanho do ceu: um feixe de linguas que nasce na lamina e chicoteia atras dela
	local giant = {}
	for i, q in { { 0, 0, 1, 5 }, { 0.07, 0.03, 0.8, 3.7 }, { -0.07, 0.05, 0.74, 3.7 }, { 0.02, -0.09, 0.62, 4.2 }, { -0.03, 0.1, 0.56, 4 }, { 0.13, -0.05, 0.4, 3.2 }, { -0.13, -0.04, 0.36, 3.2 } } do
		giant[i] = { draw = Fogo.lingua(anchor, false, i > 3), yaw = q[1], pitch = q[2], long = q[3], wide = q[4], phase = rnd(0, TAU), dir = UP, lag = 26 + 5 * i }
	end
	local flakes = Fogo.lascas(anchor, 44)
	local star = Energia.peca(anchor, "plano", "estrela_selo")
	-- o rasgo no chao
	local rift, wall, slabs, lumps = {}, {} :: { any }, {}, {}
	local points = {}
	for i = 0, 10 do
		points[i + 1] = floorAt(stage * V(if i == 0 then 0 else rnd(-0.6, 0.6), 0, -3 - 3.3 * i))
	end
	for i = 1, 10 do
		rift[i] = { Energia.raio(anchor, "ruina"), Energia.raio(anchor, "brasa"), Energia.raio(anchor, "selo") }
	end
	for i = 1, 12 do
		local far = 3.4 + 33 * (i - 0.5) / 12
		table.insert(wall, flame(anchor, floorAt(stage * V(rnd(-0.3, 0.3), 0, -far)) - UP * 0.3, rnd(2.6, 3.6), rnd(8, 12.5), 0.02 + far * 0.0035, rnd(0.9, 1.3)))
		for side = -1, 1, 2 do
			table.insert(wall, flame(anchor, floorAt(stage * V(side * rnd(1.5, 2.8), 0, -far + rnd(-1, 1))) - UP * 0.2, rnd(1.4, 2.1), rnd(3, 5.6), 0.05 + far * 0.004, rnd(0.7, 1.2), true, UP + right * side * 0.6))
		end
	end
	for i = 1, 16 do
		local side = if i % 2 == 0 then 1 else -1
		local size = V(rnd(2.2, 3.6), rnd(0.5, 0.9), rnd(1.6, 2.4))
		local at = floorAt(stage * V(side * (1.1 + size.Z / 2), 0, -4 - 31 * (i - 0.5) / 16))
		slabs[i] = { part = Pedras.solta(anchor, size, "laje"), at = CFrame.lookAt(at, at + right * side) * A(0, rnd(-0.3, 0.3), 0), tilt = rnd(0.55, 1.05), up = rnd(0.6, 1.3), tall = size.Y, late = 0.02 + 0.006 * i }
	end
	for i = 1, 18 do
		local s = rnd(0.4, 1.1)
		lumps[i] = { part = Pedras.solta(anchor, V(s, s * 0.8, s), nil, if i % 3 == 0 then nil else LAVA, i % 3 ~= 0), at = floorAt(stage * V(0, 0, -rnd(5, 32))), v = right * rnd(-15, 15) + UP * rnd(18, 38) + look * rnd(0, 9), spin = random:NextUnitVector() * rnd(4, 12) }
	end
	for _, list in { slabs, lumps } :: { any } do
		for _, item in list do
			item.part.Transparency = 1
		end
	end
	local core, high = newAnchor(C(stab + UP * 2)), newAnchor(C(ground + UP * 12))
	core.Parent, high.Parent = anchor, anchor
	local light, sun = util.newLight(core, ORANGE, 30), util.newLight(high, Color3.fromRGB(255, 170, 92), 60)
	local shower = embers(core, 240, 26)
	local edge = Instance.new("Highlight") -- a lamina branca
	edge.FillColor, edge.OutlineColor, edge.FillTransparency, edge.OutlineTransparency = Color3.fromRGB(255, 206, 178), Color3.fromRGB(255, 120, 40), 1, 1
	edge.DepthMode = Enum.HighlightDepthMode.Occluded
	edge.Adornee, edge.Parent = weapon, folder
	local tone = Instance.new("ColorCorrectionEffect")
	local clock = Lighting.ClockTime
	local day = if clock > 6.6 and clock < 17.4 then clock else 7 -- numa fase que ja e de noite, o corte traz so a manha
	if mine then
		tone.Parent = Lighting
	end
	folder.Parent = workspace

	local now, finished = 0, false
	local struck: number? = nil
	local did: { [string]: boolean } = {}
	local function once(name: string, when: boolean): boolean
		if when and not did[name] then
			did[name] = true
			return true
		end
		return false
	end
	local function finish()
		if not finished then
			finished = true
			if mine and did.noite then
				Lighting.ClockTime = clock
			end
			character:SetAttribute("CalorCena", nil)
			tone:Destroy()
			folder:Destroy()
			active[character] = nil
		end
	end
	-- o fogo que ficaria entre a camera e quem luta (ou o alvo) encolhe
	local function open(at: Vector3): number
		local camera = workspace.CurrentCamera
		local k = 1
		if camera and mine then
			local eye = camera.CFrame.Position
			if (at - eye).Magnitude < 5 then
				return 0.12
			end
			for _, who in { root.Position, if victim and victim.Parent then victim.Position else spot + UP * 3 } do
				local line = (who - eye) * FLAT
				local long = line.Magnitude
				if long > 1 then
					local off = (at - eye) * FLAT
					local along = off:Dot(line.Unit)
					if along > 0 and along < long - 0.6 then
						k = math.min(k, 0.24 + 0.76 * smooth(((off - line.Unit * along).Magnitude - 1.2) / 1.8))
					end
				end
			end
		end
		return k
	end
	local before, lastTip = 0, root.Position
	animate(9, function(t: number)
		if finished then
			return
		end
		now = t
		local dt = math.clamp(t - before, 1 / 240, 0.1)
		before = t
		local since = if struck then t - struck else 0
		if since > 2.9 or (not struck and t > CUT + 2) or not root.Parent then
			finish()
			return
		end
		local tip = if weapon and weapon.Parent then weapon.CFrame * V(0, -0.5, -7.1) else root.Position
		local middle = if weapon and weapon.Parent then weapon.CFrame * V(0, -0.3, -4) else root.Position
		local seen = if victim and victim.Parent then victim.Position else spot + UP * 3

		-- a noite cai, clareia com a labareda e o corte a parte
		if mine and once("noite", t > NIGHT) then
			Lighting.ClockTime = 0
		end
		local dawn = smooth((t - RAISE - 0.15) / 0.95)
		if mine and not struck and dawn > 0 then
			Lighting.ClockTime = 6.35 * dawn ^ 0.4
		end
		if mine and struck and once("dia", since > 0.03) then
			Lighting.ClockTime = day
		end

		-- 1. o fogo da abertura segura o alvo; a lamina diante do rosto acende de baixo para cima
		local held = smooth((t - 0.05) / 0.25) * (if struck then 1 - smooth(since / 0.25) else 1)
		for _, f in grip do
			local at = V(seen.X, math.max(spot.Y, seen.Y - 3.1), seen.Z) + f.dir * (1.7 + 0.25 * math.sin(t * 3 + f.phase))
			f.draw(at, 1.1, f.tall * held * (1 + 0.16 * math.sin(t * 17 + f.phase)) * open(at), held, UP - f.dir * 0.3)
		end
		local heat = math.max(0.35 * smooth((t - 0.5) / 0.4), smooth((t - DRAIN - 0.1) / 0.85)) * (if struck then 1 - 0.75 * smooth((since - 0.5) / 1.6) else 1)
		character:SetAttribute("CalorCena", heat)
		blaze((if t < STAB then 0.45 * smooth((t - 0.5) / 0.4) elseif t < PULL then 0.25 + 0.5 * smooth((t - DRAIN) / 0.9) else 1) * (if struck then 1 - smooth((since - 0.15) / 0.5) else 1), t)
		local white = smooth((t - DRAIN - 0.3) / 0.7) * (if struck then 1 - smooth((since - 0.1) / 0.7) else 1)
		edge.FillTransparency, edge.OutlineTransparency = 1 - 0.62 * white, 1 - 0.9 * white

		-- 2. crava: as duas frentes saem da espada e se encontram atras do alvo
		if once("crava", t > STAB) then
			slam(stab, look, 0.62)
		end
		local front = smooth((t - LIT) / (CLOSED - LIT)) ^ 0.8
		if once("fecha", t > CLOSED - 0.03) then
			local back = floorAt(around(PI, RING))
			Fogo.estouro(back + UP * 1.4, 0.8)
		end
		local apart = if struck then 7.5 * easeOut(since / 0.9) else 0
		for _, s in seams do
			local u = math.clamp((front - s.k) * 9, 0, 1)
			local cool = if struck then 1 - smooth((since - 0.1) / 0.5) else 1
			local off = right * s.side * apart * 0.5
			for k, part in s.parts do
				Energia.esticar(part, s.from + off + UP * 0.03 * k, s.from:Lerp(s.to, u) + off + UP * 0.03 * k, ({ 3, 1.9 })[k], if u > 0.04 and t > LIT then ({ 0.9, 1 })[k] * cool else 0, UP)
			end
		end
		local back = smooth((t - 4.5) / 0.45)
		for _, f in ring do
			local lit = t - LIT - (CLOSED - LIT) * f.a ^ 1.15
			local power = if t > LIT then easeOut(lit / 0.16) else 0
			local flare = 0.55 * math.exp(-5 * math.max(0, lit)) -- sobe mais quando a frente passa
			local drained = smooth((t - DRAIN - 0.45 * (1 - f.a)) / 0.35) * (1 - back)
			local tall = f.tall * (1 + flare) * (1 - 0.56 * drained + 0.2 * back) * (1 + 0.12 * math.sin(t * 16 + f.phase))
			local at, lean = f.at, UP + f.out * 0.12
			local alpha = power
			if t > DRAIN and not struck then -- inclina na direcao da espada
				lean = UP * (1 - 0.35 * drained) + ((stab - f.at) * FLAT + V(0.01, 0, 0)).Unit * 0.75 * drained
			end
			if struck then -- as duas metades tombam para fora
				local fall = easeOut(since / 0.7)
				at += right * f.side * apart
				lean = UP * (1 - 0.45 * fall) + right * f.side * 1.15 * fall
				tall *= 1 + 0.7 * math.exp(-6 * since) - 0.8 * smooth((since - 0.35) / 1.1)
				alpha = 1 - smooth((since - 0.7) / 0.9)
			end
			f.draw(at, f.wide, math.max(0.05, tall * power * open(at)), alpha, lean)
		end

		-- 3. o calor da volta toda corre para o ferro
		local pull = smooth((t - DRAIN) / 0.2) * (1 - smooth((t - PULL + 0.12) / 0.16))
		for _, f in streams do
			local function path(u: number): Vector3
				local v = 1 - u
				local on = around(f.side * PI * v ^ 1.2, RING - f.inner) + UP * (f.high * (0.5 + 0.5 * math.sin(v * 9 + f.phase * 6)) + 0.5)
				return on:Lerp(middle, smooth((u - 0.62) / 0.38))
			end
			local u = (t * f.fast + f.phase) % 1
			local at, ahead = path(u), path(math.min(1, u + 0.05))
			local dir = at - ahead
			if pull > 0.02 and dir.Magnitude > 0.02 then
				f.draw(CFrame.lookAt(ahead, ahead + dir + V(0, 0.001, 0)), 0.75 * math.sin(u * PI) ^ 0.4, 3.4 * math.sin(u * PI) ^ 0.5, pull)
			else
				f.draw(C(at), 0, 0, 0)
			end
		end

		-- 4. a espada sai branca; a labareda sobe ao ceu e a cena vira manha
		if once("arranca", t > PULL) then
			Fogo.estouro(stab + UP * 1.2, 0.62)
			cena.wave(stab, 12, 0.9, DUST, 0.9)
			soot(core, 6, 3.6, 18)
		end
		local grow = easeOut((t - RAISE) / 0.75) * (if struck then 1 - smooth((since - 0.07) / 0.28) else 1)
		local length = 6 + 34 * smooth((t - RAISE - 0.1) / 0.8) + 3 * smooth((t - 4.55) / 0.3)
		local hilt = if weapon and weapon.Parent then weapon.CFrame * V(0, -0.3, -2.4) else root.Position
		local aim = if weapon and weapon.Parent then weapon.CFrame.LookVector else UP
		for _, f in giant do -- as mais curtas seguem de perto; as longas ficam para tras e chicoteiam
			local goal = (CFrame.lookAlong(Vector3.zero, aim, right) * A(f.pitch + 0.03 * math.sin(t * 11 + f.phase), f.yaw + 0.03 * math.cos(t * 9 + f.phase), 0)).LookVector
			f.dir = f.dir:Lerp(goal, 1 - math.exp(-f.lag * dt))
			f.dir = if f.dir.Magnitude > 0.05 then f.dir.Unit else goal
			local long = length * f.long * (1 + 0.07 * math.sin(t * 15 + f.phase))
			f.draw(CFrame.lookAlong(hilt, f.dir, if math.abs(f.dir.Y) > 0.95 then look else UP), f.wide * (0.5 + 0.5 * grow), long * math.max(grow, 0.02), if t > RAISE then grow else 0)
		end
		local blazing = t > RAISE and since < 0.1
		if blazing then
			local v = (tip - lastTip) / dt
			v = if v.Magnitude > 20 then v.Unit * 20 else v
			for _ = 1, 2 do
				flakes.solta(hilt + giant[1].dir * rnd(2, length * 0.8), V(rnd(-5, 5), rnd(3, 11), rnd(-5, 5)) + v * 0.5, rnd(0.6, 1.2), rnd(0.7, 1.5))
			end
		end
		lastTip = tip
		if struck and since < 1.7 and random:NextNumber() < dt * 26 then -- depois do corte, lascas caindo devagar
			flakes.solta(floorAt(stage * V(rnd(-13, 13), 0, -rnd(2, 24))) + UP * rnd(1, 6), V(rnd(-2, 2), rnd(2, 6), rnd(-2, 2)), rnd(1, 1.8), rnd(0.5, 1))
		end
		flakes.anda(dt)

		-- 5. o corte
		if struck then
			burn(wall, since, open)
		end
		for i, set in rift do
			local gone = math.clamp(since / 0.14 * 10 - i + 1, 0, 1)
			local wide, cool = 1 + 2.6 * easeOut((since - 0.05) / 0.2), smooth((since - 0.9) / 1.2)
			for k, part in set do
				local lift = UP * (0.06 + 0.03 * k)
				Energia.esticar(part, points[i] + lift, points[i]:Lerp(points[i + 1], gone) + lift, ({ 2, 1.4, 0.7 })[k] * wide, if struck and gone > 0.03 then ({ 0.95, 1, 0.9 })[k] * (1 - (if k == 1 then smooth((since - 1.9) / 0.7) else cool)) else 0, UP)
			end
		end
		for _, slab in slabs do
			local rise, sink = easeOut((since - slab.late) / 0.14), smooth((since - 1.9) / 0.6)
			slab.part.CFrame = slab.at * C(0, slab.up * rise - slab.tall * (0.5 + 1.1 * (1 - rise)) - (slab.tall + slab.up) * 1.4 * sink, 0) * A(-slab.tilt * rise * (1 - 0.4 * sink), 0, 0)
			slab.part.Transparency = if not struck or since < slab.late then 1 else smooth((since - 2.3) / 0.3)
		end
		for _, r in lumps do
			local go = r.v * since - UP * 34 * since * since
			r.part.CFrame = C(r.at + V(go.X, math.max(go.Y, 0.2), go.Z)) * A(r.spin.X * since, r.spin.Y * since, r.spin.Z * since)
			r.part.Transparency = if struck then smooth((since - 1) / 0.5) else 1
		end
		local flash = if struck then 1 - smooth((since - 0.03) / 0.3) else 0
		face(star, if struck then seen + UP else tip, if struck then 34 * easeOut(since / 0.07) else 5 + 5 * math.exp(-8 * math.max(0, t - PULL)), t * 1.5, if struck then flash elseif t > PULL and t < RAISE + 0.3 then 0.8 * (1 - smooth((t - PULL - 0.1) / 0.3)) else 0)

		-- luz e cor
		core.Position = if struck then stage * V(0, 4, -FAR) elseif t < STAB then tip else stab + UP * 2
		shower.Enabled = (t > STAB and t < STAB + 0.25) or (t > PULL and t < PULL + 0.2) or (struck ~= nil and since < 0.35)
		high.Position = hilt + giant[1].dir * math.min(length, 16) * grow
		local flicker = 0.9 + 0.1 * math.sin(t * 27)
		light.Brightness = flicker * math.max(0.35 * smooth((t - 0.3) / 0.3), 0.9 * front * (1 - 0.35 * smooth((t - DRAIN) / 0.6)) * (if struck then 0 else 1), if struck then 2 * math.exp(-2.4 * since) else 0)
		sun.Brightness = flicker * 1.5 * grow
		local dark = smooth((t - 0.3) / 0.4) * (1 - dawn)
		local warm = dawn * (if struck then 1 - smooth((since - 0.5) / 1.6) else 1)
		local burst = if struck then 0.3 * math.exp(-6 * since) else 0
		tone.Brightness = -0.03 * dark + 0.05 * warm + burst
		tone.Contrast, tone.Saturation = 0.14 * dark + 0.1 * warm, 0.06 * dark + 0.12 * warm
		tone.TintColor = WHITE:Lerp(Color3.fromRGB(255, 222, 190), 0.9 * warm)
	end)
	active[character] = function()
		if not struck then
			struck = now
			local plane = newAnchor(CFrame.lookAlong(ground + UP * 2.4 + look * 3, look) * A(0, 0, math.rad(88)) * CFrame.fromMatrix(Vector3.zero, Vector3.xAxis, -Vector3.zAxis))
			plane.Parent = folder
			Corte.rasgo(plane, { roll = 88, from = -20, to = 128, escala = 2.7, tempo = 0.12 }, "brasa")
			Fogo.estouro(spot + UP * 2.4, 1.7, look * 0.5)
			cena.cracks(spot + UP * 0.12, 17, "brasa", 0.14, 1)
			cena.wave(spot, 22, 1.2, DUST, 1)
			cena.wave(stage * V(0, 0, -26), 16, 1.1, DUST, 0.9)
			soot(core, 14, 6, 30)
		end
	end
	return finish
end
function Dia.corta(root: BasePart)
	local hit = active[root.Parent :: Model]
	if hit then
		hit()
	end
end

return Dia
