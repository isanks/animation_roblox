--!strict
-- VFX das habilidades da Atropos, a tesoura: Linha de Corte (um pontilhado se risca no chao e a tesoura gigante corre por ele), Ponto Cruz
-- (agulhas tecem uma teia em volta; o corte a recolhe e puxa todos), Casulo (a agulha leva a linha, que enrola o alvo) e Retalhos
-- (tesouradas em sequencia, a ultima gigante). A linha que amarra e a final ficam em EfeitosTesoura.
-- Destino: ReplicatedStorage.VFX

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Energia = require(ReplicatedStorage:WaitForChild("Energia") :: ModuleScript) :: any
local Sons = require(ReplicatedStorage:WaitForChild("Sons") :: ModuleScript) :: any
local Corte = require(script.Parent:WaitForChild("EfeitosCorte") :: ModuleScript) :: any
local Tesoura = require(script.Parent:WaitForChild("EfeitosTesoura") :: ModuleScript) :: any
local base = (require(script.Parent:WaitForChild("Efeitos") :: ModuleScript) :: any).util
local util = (require(script.Parent:WaitForChild("EfeitosEclipse") :: ModuleScript) :: any).util
local newAnchor, animate, easeOut, smooth = base.newAnchor, base.animate, base.easeOut, base.smooth
local rnd, show, face = util.rnd, util.show, util.face
local thread, pull, stitch, tube, giant, loop, dust, smoke = Tesoura.util.thread, Tesoura.util.pull, Tesoura.util.stitch, Tesoura.util.tube, Tesoura.util.giant, Tesoura.util.loop, Tesoura.util.dust, Tesoura.util.smoke
local girth, wave = Tesoura.util.girth, Tesoura.util.wave

local Costura = {}

local V, C, A, PI, TAU = Vector3.new, CFrame.new, CFrame.Angles, math.pi, math.pi * 2
local FLAT, UP = V(1, 0, 1), Vector3.yAxis
local PINK, PALE, WINE = Color3.fromRGB(255, 44, 138), Color3.fromRGB(255, 206, 230), Color3.fromRGB(120, 22, 74)

-- o chao debaixo de um ponto, sem contar os personagens
local function floorFinder(fallback: number): (Vector3) -> Vector3
	local params = RaycastParams.new()
	local list: { Instance } = CollectionService:GetTagged("Alvo")
	for _, player in Players:GetPlayers() do
		if player.Character then
			table.insert(list, player.Character)
		end
	end
	params.FilterType, params.FilterDescendantsInstances, params.RespectCanCollide = Enum.RaycastFilterType.Exclude, list, true
	return function(at)
		local hit = workspace:Raycast(V(at.X, fallback + 4, at.Z), V(0, -12, 0), params)
		return V(at.X, if hit then hit.Position.Y else fallback, at.Z)
	end
end

-- Fios que correm para a tesoura enquanto ela abre, e o brilho na dobradica. Devolve como interromper.
local function gather(character: Model, duration: number): () -> ()
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart
	local weapon = character:FindFirstChild("Espada") :: BasePart?
	local anchor = newAnchor(root.CFrame)
	local star = Energia.peca(anchor, "plano", "estrela_fio")
	local streams = {}
	for i = 1, 16 do
		streams[i] = { s = util.newStreak(anchor, PALE, PINK), a = rnd(0, TAU), r = rnd(4, 9), y = rnd(-2.6, 5), late = rnd(0, duration * 0.5), width = rnd(0.05, 0.14), spin = rnd(1, 2.4) }
	end
	local light = util.newLight(anchor, PINK, 18)
	anchor.Parent = workspace
	local now, stopped = 0, nil :: number?
	animate(duration + 0.2, function(t)
		now = t
		local fade = if stopped then 1 - smooth((t - stopped) / 0.1) else 1 - smooth((t - duration) / 0.15)
		local goal = if weapon and weapon.Parent then weapon.CFrame * V(0, 0.65, -2.6) else root.Position
		anchor.Position = goal
		for _, item in streams do -- em espiral, como linha que volta ao carretel
			local u = (t - item.late) / (duration * 0.5)
			local function at(k: number): Vector3
				local f = math.clamp(k, 0, 1)
				local a, r = item.a + item.spin * f, item.r * (1 - f ^ 1.4)
				return goal + V(math.cos(a) * r, item.y * (1 - f), math.sin(a) * r)
			end
			item.s.a.WorldPosition, item.s.b.WorldPosition = at(u), at(u - 0.22)
			item.s.beam.Width0, item.s.beam.Width1 = item.width, 0
			util.fadeTo(item.s.beam, if u > 0 and u < 1.1 then 0.95 * fade else 0, 0)
		end
		face(star, goal, 2 + 3.5 * smooth(t / duration) + 0.5 * math.sin(t * 40), t * 3, 0.85 * smooth(t / duration) * fade)
		light.Brightness = 1.2 * smooth(t / duration) * fade
	end)
	task.delay(duration + 0.6, anchor.Destroy, anchor)
	return function()
		stopped = now
	end
end
Costura.junta = gather

-- O pano que se rasga: estrela, estouro, aneis, fios que sobem, retalhos e pontas de linha. k = 1: uns 7 studs
local function tear(at: Vector3, k: number, high: number)
	local anchor = newAnchor(C(at))
	local star, burst = Energia.peca(anchor, "plano", "estrela_fio"), Energia.peca(anchor, "plano", "estouro_fio")
	local cross = { Energia.peca(anchor, "tubo", "tubo_fio"), Energia.peca(anchor, "tubo", "tubo_fio") }
	local scraps, loose, rise = {}, {}, {}
	for i = 1, math.floor(12 * k) do
		local a = rnd(0, TAU)
		scraps[i] = { part = Energia.peca(anchor, "arco", if i % 4 == 0 then "fita_sombra" else "fita_fio"), v = V(math.cos(a) * rnd(5, 15), rnd(8, 22), math.sin(a) * rnd(5, 15)) * k, spin = V(rnd(-5, 5), rnd(-7, 7), rnd(-5, 5)), size = rnd(1.4, 3.4) * k }
	end
	for i = 1, math.floor(7 * k) do
		local a = rnd(0, TAU)
		local out = V(math.cos(a), 0, math.sin(a))
		loose[i] = { line = thread(anchor), v = out * rnd(8, 17) * k + UP * rnd(6, 15), side = V(rnd(-1, 1), rnd(-0.6, 0.6), rnd(-1, 1)).Unit * rnd(1, 2.2) * k, sag = rnd(0.5, 1.5) }
	end
	for i = 1, math.floor(16 * k) do
		local a, r = rnd(0, TAU), rnd(0.5, 6) * k
		rise[i] = { s = util.newStreak(anchor, PALE, PINK), at = V(math.cos(a) * r, -high, math.sin(a) * r), late = rnd(0, 0.18), width = rnd(0.06, 0.2), tall = rnd(7, 18) * k }
	end
	local light = util.newLight(anchor, PINK, 26 * k)
	anchor.Parent = workspace
	dust(anchor, math.floor(30 * k), 0.42, 30 * k, -8)
	smoke(anchor, math.floor(7 * k), 4.5 * k, 15 * k)
	wave(at - UP * high, 10 * k, 0.8, WINE, 0.7)
	local turn = rnd(0, TAU)
	animate(1.3, function(t)
		face(star, at, 16 * k * easeOut(t / 0.08), 0.4 + t, 1 - smooth((t - 0.04) / 0.28))
		face(burst, at, k * (7 + 10 * easeOut(t / 0.3)), turn, 0.95 * (1 - smooth((t - 0.04) / 0.36)))
		local camera = workspace.CurrentCamera
		for i, blade in cross do -- o X das duas laminas
			local roll = (if i == 1 then 0.62 else -0.62) + 0.1
			local dir = if camera then camera.CFrame.RightVector * math.cos(roll) + camera.CFrame.UpVector * math.sin(roll) else Vector3.xAxis
			local long = k * (6 + 5 * easeOut(t / 0.2))
			tube(blade, at - dir * long, at + dir * long, 1.3 * k * (1 - smooth(t / 0.3)) + 0.05, 1 - smooth((t - 0.06) / 0.28))
		end
		for _, s in scraps do
			local go = s.v * (1 - math.exp(-2.6 * t)) / 2.6 * 1.7 - UP * 9 * t * t
			show(s.part, C(at + go) * A(s.spin.X * t, s.spin.Y * t, s.spin.Z * t), V(s.size, s.size * 0.8, s.size), smooth(t / 0.05) * (1 - smooth((t - 0.6) / 0.6)))
		end
		for _, l in loose do
			local from = at + l.v * t * (1 - 0.3 * t) - UP * 16 * t * t
			pull(l.line, from, from + l.side * (1 + t), 0.045, 1 - smooth((t - 0.5) / 0.6), l.sag * (1 + t))
		end
		for _, r in rise do
			local u = math.clamp((t - r.late) / 0.5, 0, 1)
			r.s.a.WorldPosition, r.s.b.WorldPosition = at + r.at + UP * r.tall * easeOut(u) * smooth(u), at + r.at + UP * r.tall * easeOut(u)
			r.s.beam.Width0, r.s.beam.Width1 = 0, r.width
			util.fadeTo(r.s.beam, 0.2, if u <= 0 then 0 else 0.95 * (1 - smooth(u)))
		end
		light.Brightness = 3 * (1 - smooth(t / 0.7))
	end)
	task.delay(2, anchor.Destroy, anchor)
end

-- Linha de Corte --------------------------------------------------------------

local REACH, MARKS = 34, 16
local function seam(look: Vector3, start: Vector3, i: number): CFrame
	local at = start + look * (REACH * (i - 0.5) / MARKS)
	return CFrame.lookAt(at, at + look)
end

-- o giz risca o pontilhado enquanto a tesoura abre
function Costura.linhaCarga(character: Model, duration: number): () -> ()
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart
	local stop = gather(character, duration)
	local low = util.groundY(root)
	local floorAt = floorFinder(low)
	local anchor = newAnchor(root.CFrame)
	local marks = {}
	for i = 1, MARKS do
		marks[i] = stitch(anchor, root.CFrame, 1.3)
	end
	local chalk, light = Energia.peca(anchor, "plano", "estrela_fio"), util.newLight(anchor, PINK, 14)
	anchor.Parent = workspace
	local now, stopped = 0, nil :: number?
	animate(duration + 0.12, function(t)
		now = t
		local fade = if stopped then 1 - smooth((t - stopped) / 0.1) else 1
		local look = (root.CFrame.LookVector * FLAT).Unit
		local start = V(root.Position.X, low, root.Position.Z) + look * 2
		local run = math.clamp((t - duration * 0.15) / (duration * 0.7), 0, 1)
		for i, mark in marks do
			local at = seam(look, start, i)
			mark.CFrame = at.Rotation + floorAt(at.Position) + UP * 0.06
			mark.Transparency = if run * MARKS > i - 0.5 and t < duration then 1 - 0.95 * fade else 1
		end
		local tip = floorAt(start + look * REACH * run) + UP * 0.5
		anchor.Position = tip
		face(chalk, tip, 3 + 0.6 * math.sin(t * 50), t * 8, if run > 0 and run < 1 then fade else 0)
		light.Brightness = if run < 1 then 1.5 * fade else 0
	end)
	task.delay(duration + 0.5, anchor.Destroy, anchor)
	return function()
		stopped = now
		stop()
	end
end

function Costura.linha(root: BasePart)
	local character = root.Parent :: Model
	local look = (root.CFrame.LookVector * FLAT).Unit
	local right, low = look:Cross(UP), util.groundY(root)
	local floorAt = floorFinder(low)
	local start = V(root.Position.X, low, root.Position.Z) + look * 2
	local RUN = 0.42 -- segundos da corrida da tesoura
	local folder = Instance.new("Folder")
	folder.Name = "Efeito"
	local anchor = newAnchor(C(start))
	anchor.Parent = folder
	local shears = giant(character, folder)
	local marks, curls, loose, gash = {}, {}, {}, {}
	for i = 1, MARKS do
		local at = seam(look, start, i)
		marks[i] = { part = stitch(anchor, at, 1.3), at = at.Rotation + floorAt(at.Position) + UP * 0.06, when = (i - 0.5) / MARKS * RUN, v = right * rnd(-6, 6) + UP * rnd(9, 17), spin = V(rnd(-9, 9), rnd(-9, 9), rnd(-9, 9)) }
	end
	for i = 1, 26 do -- a beirada do pano, que enrola para os dois lados
		local far, side = REACH * (i - 0.3) / 26, if i % 2 == 0 then 1 else -1
		curls[i] = { part = Energia.peca(anchor, "arco", if i % 5 == 0 then "fita_sombra" else "fita_fio"), at = CFrame.lookAt(floorAt(start + look * far), floorAt(start + look * far) + right * side), when = far / REACH * RUN, size = rnd(2.6, 4.4), spin = rnd(-0.6, 0.6) }
	end
	for i = 1, 16 do
		local far, side = REACH * i / 16, if i % 2 == 0 then 1 else -1
		loose[i] = { line = thread(anchor), at = floorAt(start + look * far) + right * side * 0.4, when = far / REACH * RUN, out = right * side * rnd(1.6, 3.4) + UP * rnd(1.4, 3.6) + look * rnd(-1, 1), sag = rnd(0.4, 1.2) }
	end
	for i = 1, 6 do
		gash[i] = { from = floorAt(start + look * REACH * (i - 1) / 6), to = floorAt(start + look * REACH * i / 6), when = (i - 1) / 6 * RUN, parts = { Energia.raio(anchor, "sombra"), Energia.raio(anchor, "fio") } }
	end
	local blades = { Energia.peca(anchor, "tubo", "tubo_fio"), Energia.peca(anchor, "tubo", "tubo_sombra") }
	local head = newAnchor(C(start))
	head.Parent = anchor
	local light = util.newLight(head, PINK, 30)
	folder.Parent = workspace
	dust(head, 24, 0.4, 24, -6)
	local snips = 0
	animate(2, function(t)
		local run = math.clamp(t / RUN, 0, 1)
		local pin = 0.5 + (REACH - 9) * run
		local at = floorAt(start + look * pin) + UP * 1.3
		local open = 1.25 * math.abs(math.cos(run * 3.5 * PI)) -- tres tesouradas e a ultima fecha
		shears(CFrame.lookAt(at, at + look), open, 2.5, smooth(t / 0.05) * (1 - smooth((t - RUN - 0.3) / 0.3)))
		local cut = at + look * 5 - UP * 0.8
		head.Position = cut
		light.Brightness = 3 * (1 - smooth((t - RUN) / 0.6))
		if snips < math.floor(run * 3.5 + 0.5) then
			snips += 1
			dust(head, 12, 0.34, 18, -8)
		end
		local glow = smooth(t / 0.05) * (1 - smooth((t - RUN) / 0.25))
		tube(blades[1], cut - look * 11, cut + look * 2.5, 2.4, 0.85 * glow, t * 18)
		tube(blades[2], cut - look * 14, cut + look * 1, 4, 0.5 * glow, -t * 11)
		for _, m in marks do -- cada ponto salta quando a lamina passa
			local s = t - m.when
			if s > 0 then
				local go = m.v * s - UP * 24 * s * s
				m.part.CFrame = C(go) * m.at * A(m.spin.X * s, m.spin.Y * s, m.spin.Z * s)
				m.part.Transparency = smooth((s - 0.35) / 0.35)
			else
				m.part.CFrame, m.part.Transparency = m.at, 0.05
			end
		end
		for _, g in gash do
			local s = t - g.when
			for k, part in g.parts do
				Energia.esticar(part, g.from + UP * (0.05 + 0.03 * k), g.to + UP * (0.05 + 0.03 * k), ({ 4.6, 2.6 })[k], if s < 0.03 then 0 else 1 - smooth((s - (if k == 1 then 1.1 else 0.5)) / 0.6), UP)
			end
		end
		for _, c in curls do
			local s = t - c.when
			local u = easeOut(s / 0.35)
			show(c.part, c.at * C(0, 0.35 + 0.8 * u, -0.6 - 2.2 * u) * A(-0.5 - 1.7 * u, c.spin, 0), V(c.size, c.size * 0.7, c.size) * (0.4 + 0.6 * u), if s < 0 then 0 else smooth(s / 0.06) * (1 - smooth((s - 0.5) / 0.6)))
		end
		for _, l in loose do
			local s = t - l.when
			local spring = 1 - math.exp(-7 * math.max(0, s)) * math.cos(math.max(0, s) * 17)
			pull(l.line, l.at, l.at + l.out * spring * (1 - 0.35 * smooth((s - 0.4) / 0.8)), 0.05, if s < 0 then 0 else 1 - smooth((s - 0.7) / 0.5), l.sag)
		end
	end)
	task.delay(RUN, function()
		tear(floorAt(start + look * (REACH - 3)) + UP * 2, 0.75, 2)
	end)
	task.delay(2.8, folder.Destroy, folder)
end

-- Ponto Cruz ------------------------------------------------------------------

local POINTS, ROUND = 8, 12.5
local webs: { [Model]: () -> () } = {}

-- A teia e tecida durante a carga; cruz() a recolhe e corta.
function Costura.cruzCarga(character: Model, duration: number): () -> ()
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart
	local stop = gather(character, duration)
	local low = util.groundY(root)
	local floorAt = floorFinder(low)
	local center = V(root.Position.X, low, root.Position.Z)
	local look = (root.CFrame.LookVector * FLAT).Unit
	local face0 = math.atan2(look.Z, look.X)
	local anchor = newAnchor(C(center))
	local function peg(k: number): Vector3
		local a = face0 + (k + 0.5) / POINTS * TAU
		return floorAt(center + V(math.cos(a), 0, math.sin(a)) * ROUND)
	end
	local chords, needles, crosses = {}, {}, {}
	for k = 1, POINTS do
		local from, to = peg(3 * (k - 1)) + UP * (0.5 + 0.35 * (k % 3)), peg(3 * k) + UP * (0.5 + 0.35 * ((k + 1) % 3))
		chords[k] = { a = thread(anchor), b = thread(anchor), from = from, to = to, mid = (from + to) / 2, late = duration * (0.1 + 0.68 * (k - 1) / POINTS), star = Energia.peca(anchor, "plano", "estrela_fio"), needle = Energia.peca(anchor, "tubo", "tubo_fio") }
	end
	for i = 1, 20 do -- os xis bordados em volta
		local a = i / 20 * TAU
		local at = floorAt(center + V(math.cos(a), 0, math.sin(a)) * (ROUND + 1)) + UP * 0.06
		local turn = C(at) * A(0, -a, 0)
		crosses[i] = { stitch(anchor, turn * A(0, PI / 4, 0), 1.7), stitch(anchor, turn * A(0, -PI / 4, 0), 1.7), when = i / 20 * duration * 0.85 }
	end
	local swirl = { Energia.peca(anchor, "arco", "fita_fio"), Energia.peca(anchor, "arco", "fita_sombra") }
	local cinch = newAnchor(C(center + UP * 2.4))
	cinch.Parent = anchor
	local light = util.newLight(cinch, PINK, 40)
	anchor.Parent = workspace
	local now, finished = 0, false
	local struck: number? = nil
	local function finish()
		if not finished then
			finished = true
			webs[character] = nil
			anchor:Destroy()
		end
	end
	local knot = center + UP * 2.4
	animate(duration + 2.6, function(t)
		if finished then
			return
		end
		now = t
		local since = if struck then t - struck else 0
		if (struck and since > 1.2) or (not struck and t > duration + 1) then
			finish()
			return
		end
		local tight = if struck then easeOut(since / 0.1) else 0 -- todos os fios correm para o no
		local off = if struck then since - 0.12 else -1 -- e arrebentam
		for _, c in chords do
			local p = math.clamp((t - c.late) / (duration * 0.17), 0, 1)
			local hum = 0.05 * math.sin(t * 60 + c.late * 90) * (1 - tight)
			local tip = c.from:Lerp(c.to, p)
			if off < 0 then
				local mid = (if p >= 0.5 then c.mid else tip):Lerp(knot, tight) + UP * hum
				pull(c.a, c.from, mid, 0.07 + 0.05 * tight, if p > 0 then 1 else 0)
				pull(c.b, mid, if p >= 0.5 then tip else mid + UP * 0.01, 0.07 + 0.05 * tight, if p > 0.5 then 1 else 0)
			else
				local back = 1 - math.exp(-5 * off) * math.cos(off * 9)
				local fade = 1 - smooth((off - 0.25) / 0.6)
				local drop = UP * (1.6 * math.sin(math.min(off * 3, PI)) - 2 * smooth(off / 0.9))
				pull(c.a, c.from, knot:Lerp(c.from, back * 0.72) + drop, 0.06, fade, 1.4 * smooth(off / 0.3))
				pull(c.b, knot:Lerp(c.to, back * 0.72) + drop, c.to, 0.06, fade, 1.4 * smooth(off / 0.3))
			end
			local dir = (c.to - c.from).Unit
			local live = if p > 0 and p < 1 then 1 else 0
			tube(c.needle, tip - dir * 2.4, tip + dir * 1.2, 0.55, live, t * 20)
			face(c.star, tip, 2.6, t * 9, math.max(live, if p >= 1 and not struck then 0.5 else 0) * (if p >= 1 then 0.7 else 1))
		end
		for i, pair in crosses do
			local on = smooth((t - pair.when) / 0.08)
			local gone = if struck then smooth((since - 0.35 - i * 0.01) / 0.4) else 0
			for _, part in { pair[1], pair[2] } do
				part.Transparency = 1 - 0.95 * on * (1 - gone)
			end
		end
		for i, part in swirl do
			local wide = (ROUND * 2 + 3) * (if i == 1 then 1 else 0.7) * (1 - 0.75 * tight)
			show(part, C(center + UP * (0.4 + 1.6 * tight)) * A(0, t * (if i == 1 then 4 else -5.5) + i, 0), V(wide, 2.6, wide), 0.75 * smooth(t / duration) * (1 - smooth(off / 0.2)))
		end
		light.Brightness = if struck then 3.5 * (1 - smooth(since / 0.8)) else 0.7 * smooth(t / duration)
	end)
	webs[character] = function()
		if struck or finished then
			return
		end
		struck = now
		task.delay(0.12, function()
			if not finished then
				tear(knot, 1.45, 2.4)
			end
		end)
	end
	return function()
		stop()
		if not struck then
			finish()
		end
	end
end
function Costura.cruz(root: BasePart)
	local strike = webs[root.Parent :: Model]
	if strike then
		strike()
	end
end

-- Casulo ----------------------------------------------------------------------

-- a agulha voa ate o alvo (ou ate o fim do alcance) e a linha se solta da mao
function Costura.agulha(root: BasePart)
	local look = (root.CFrame.LookVector * FLAT).Unit
	local reach = 34
	for _, model in CollectionService:GetTagged("Alvo") do
		local body = model:FindFirstChild("HumanoidRootPart")
		if body and body:IsA("BasePart") and not model:GetAttribute("Derrotado") then
			local to = (body.Position - root.Position) * FLAT
			local ahead = to:Dot(look)
			if ahead > 0 and ahead < reach and (to - look * ahead).Magnitude < 4 then
				reach = ahead
			end
		end
	end
	task.delay(reach / 80, Tesoura.lancar(root))
end

function Costura.casulo(model: Model)
	local body = model:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not body then
		return
	end
	local k, wide = model:GetScale(), girth(model)
	local low = util.groundY(body)
	local at = V(body.Position.X, low, body.Position.Z)
	local tall = math.max(5, (body.Position.Y - low) * 1.75)
	local anchor = newAnchor(C(at + UP * tall * 0.5))
	local shell = { Energia.peca(anchor, "planeta", "fita_fio"), Energia.peca(anchor, "planeta", "fita_fio") }
	local turns, guys = {}, {}
	for i = 1, 9 do -- de baixo para cima, cada volta cruzando a anterior
		turns[i] = { draw = loop(anchor, A(0.22 * (if i % 2 == 0 then 1 else -1), i * 1.1, 0.12)), f = (i - 0.5) / 9, late = 0.045 * i }
	end
	local turn = rnd(0, TAU)
	for i = 1, 4 do -- esticado no chao por quatro agulhas
		local a = turn + i / 4 * TAU
		local out = V(math.cos(a), 0, math.sin(a))
		guys[i] = { line = thread(anchor), peg = at + out * (wide + 3.4 * k), from = UP * tall * (0.5 + 0.22 * (i % 2)) + out * wide * 0.9, needle = Energia.peca(anchor, "tubo", "tubo_fio"), out = out, star = Energia.peca(anchor, "plano", "estrela_fio") }
	end
	local flying = Energia.peca(anchor, "tubo", "tubo_fio")
	local tail = thread(anchor)
	local star = Energia.peca(anchor, "plano", "estrela_fio")
	local light = util.newLight(anchor, PINK, 15 * k)
	anchor.Parent = workspace
	dust(anchor, 20, 0.3, 14)
	Sons.tocar("casuloFecha", at)
	local freeAt: number?, finished = nil, false
	animate(12, function(t)
		if finished then
			return
		end
		if not freeAt and (not model.Parent or model:GetAttribute("Travado") ~= "Casulo" or t > 11) then
			freeAt = t
			dust(anchor, 34, 0.4, 24, -6)
			Sons.tocar("fioCorta", at)
		end
		local since = if freeAt then t - freeAt else 0
		if since > 0.5 then
			finished = true
			anchor:Destroy()
			return
		end
		local live = 1 - smooth(since / 0.4)
		local burst = 2.4 * easeOut(since / 0.35)
		local strain = 1 + 0.035 * math.sin(t * 24) * math.sin(t * 5) -- o alvo se debate
		for i, v in turns do
			local s = t - v.late
			local swell = 0.62 + 0.5 * math.sin(PI * (0.12 + 0.8 * v.f)) -- fino nos pes e na cabeca
			local open = 1 - easeOut(s / 0.22)
			v.draw(at + UP * tall * v.f, wide * swell * strain * (1 + 2.2 * open + burst), t * (if i % 2 == 0 then 2.2 else -2.6) + 6 * open, (if s > 0 then 1 else 0) * live)
		end
		local woven = smooth((t - 0.2) / 0.3) * live
		for i, part in shell do
			local w = wide * 2.1 * strain * (1 + 0.1 * i + burst * 0.5)
			show(part, C(at + UP * tall * 0.5) * A(0.16 * (if i == 1 then 1 else -1), t * (if i == 1 then 2 else -2.7), 0), V(w, tall * 1.12, w), (0.62 - 0.14 * i) * woven)
		end
		for i, g in guys do
			local s = t - 0.3 - 0.05 * i
			local go = easeOut(s / 0.12)
			local from = at + g.from * strain
			local tip = from:Lerp(g.peg, go)
			pull(g.line, from, if freeAt then tip + UP * 3 * since else tip, 0.07, if s > 0 then live else 0, if freeAt then 1.5 else 0.08 * math.sin(t * 30 + i))
			local lean = (g.out * 0.6 + UP).Unit
			tube(g.needle, tip + lean * 2.2, tip - lean * 0.5, 0.5, if s > 0 then live else 0, t * 6)
			face(g.star, tip + UP * 0.3, 2.6 * math.exp(-4 * math.max(0, s - 0.1)) + 0.7, t * 2, if s > 0.1 then 0.9 * live else 0)
		end
		-- a agulha que enrola, em espiral, ate fechar em cima
		local climb = math.clamp(t / 0.5, 0, 1)
		local function spiral(f: number): Vector3
			local a = turn + f * TAU * 3.5
			return at + V(math.cos(a) * wide * 1.7, tall * (0.06 + 0.98 * f), math.sin(a) * wide * 1.7)
		end
		local tip, behind = spiral(climb), spiral(math.max(0, climb - 0.06))
		tube(flying, behind, tip + (tip - behind) * 0.4, 0.6, if climb < 1 and climb > 0.06 then 1 else 0, t * 20)
		pull(tail, at + UP * tall * climb, tip, 0.06, if climb < 1 then 1 else 0, 0.3)
		face(star, at + UP * tall * (if freeAt then 0.5 else 1.02), if freeAt then 9 * k * easeOut(since / 0.08) else 1.6 + 5 * math.exp(-5 * math.max(0, t - 0.5)), t, (if freeAt then 1 - smooth(since / 0.25) else smooth((t - 0.48) / 0.06)) * 0.95)
		light.Brightness = (0.9 + 0.3 * math.sin(t * 8) + 1.6 * math.exp(-4 * t)) * live
	end)
end

-- Retalhos --------------------------------------------------------------------

-- segundos depois de soltar, inclinacao e tamanho; iguais a Combate (rajada), Habilidades (marcas) e a animacao
local SNIPS = { { em = 0.06, roll = 0, size = 1.25 }, { em = 0.2, roll = 36, size = 1.35 }, { em = 0.34, roll = -36, size = 1.45 }, { em = 0.48, roll = 8, size = 1.55 } }
local LAST = 0.82

function Costura.retalhos(root: BasePart)
	local character = root.Parent :: Model
	local folder = Instance.new("Folder")
	folder.Name = "Efeito"
	local anchor = newAnchor(root.CFrame)
	anchor.Parent = folder
	local shears = giant(character, folder)
	local scraps = {}
	for i, s in SNIPS do
		for _ = 1, 5 do
			table.insert(scraps, { part = Energia.peca(anchor, "arco", if #scraps % 4 == 0 then "fita_sombra" else "fita_fio"), em = s.em, from = nil :: Vector3?, v = V(rnd(-9, 9), rnd(5, 14), rnd(-12, -2)), spin = V(rnd(-7, 7), rnd(-8, 8), rnd(-7, 7)), size = rnd(1.2, 2.6) })
		end
	end
	local light = util.newLight(anchor, PINK, 24)
	folder.Parent = workspace
	local done, torn = 0, false
	animate(LAST + 1, function(t)
		if not root.Parent then
			return
		end
		anchor.CFrame = root.CFrame * C(0, 0.3, -4)
		local nextSnip = SNIPS[done + 1]
		if nextSnip and t >= nextSnip.em - 0.03 then
			done += 1
			local lay = C(0, 0.2, -0.8) * A(0, 0, math.rad(nextSnip.roll)) * CFrame.fromMatrix(Vector3.zero, Vector3.xAxis, -Vector3.zAxis)
			local plane = newAnchor(root.CFrame * lay)
			plane.Parent = anchor
			for _, jaw in { { -28, 92 }, { 208, 88 } } do -- as duas laminas se encontram na frente
				Corte.rasgo(plane, { roll = nextSnip.roll, from = jaw[1], to = jaw[2], escala = nextSnip.size, tempo = 0.09 }, "fio")
			end
			animate(0.45, function()
				plane.CFrame = root.CFrame * lay
			end)
			dust(anchor, 9, 0.3, 17, -6)
		end
		for _, s in scraps do
			local age = t - s.em
			if age > 0 and not s.from then
				s.from = root.CFrame * V(rnd(-1.5, 1.5), 0.3, -6)
				s.v = root.CFrame:VectorToWorldSpace(s.v)
			end
			if s.from then
				local go = s.v * age * (1 - 0.3 * math.min(age, 1)) - UP * 14 * age * age
				show(s.part, C(s.from + go) * A(s.spin.X * age, s.spin.Y * age, s.spin.Z * age), V(s.size, s.size * 0.8, s.size), smooth(age / 0.04) * (1 - smooth((age - 0.4) / 0.4)))
			end
		end
		-- a tesoura gigante se escancara e fecha
		local open = 1.9 * easeOut((t - 0.5) / 0.2) * (1 - smooth((t - LAST + 0.07) / 0.07))
		local alpha = smooth((t - 0.5) / 0.12) * (1 - smooth((t - LAST - 0.2) / 0.28))
		shears(root.CFrame * C(0, 0.4, -1.5 - 2.5 * smooth((t - LAST + 0.1) / 0.1)) * A(0, 0, PI / 2), open, 2.3, alpha)
		if t >= LAST and not torn then
			torn = true
			local look = (root.CFrame.LookVector * FLAT).Unit
			tear(root.Position + look * 9 + UP * 0.4, 1.1, 3)
		end
		light.Brightness = 1.4 * (1 - smooth((t - LAST) / 0.5))
	end)
	task.delay(LAST + 1.6, folder.Destroy, folder)
end

return Costura
