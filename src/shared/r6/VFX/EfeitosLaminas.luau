--!strict
-- VFX da skill Laminas: a espada se acende (carga) e solta uma rajada de cortes que se cruzam a frente do corpo,
-- fechando com um X grande. O ritmo e o mesmo de Combate: um corte a cada INTERVAL e o ultimo em FINAL.
-- Destino: ReplicatedStorage.VFX

local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Energia = require(ReplicatedStorage:WaitForChild("Energia") :: ModuleScript) :: any
local base = (require(script.Parent:WaitForChild("Efeitos") :: ModuleScript) :: any).util
local util = (require(script.Parent:WaitForChild("EfeitosEclipse") :: ModuleScript) :: any).util
local tinta = (require(script.Parent:WaitForChild("EfeitosArmas") :: ModuleScript) :: any).tinta
local newAnchor, animate, easeOut, smooth = base.newAnchor, base.animate, base.easeOut, base.smooth
local rnd, show, face, fadeTo = util.rnd, util.show, util.face, util.fadeTo

local Laminas = {}

local FULL = math.pi * 2
local CUTS, INTERVAL = 6, 0.11
local FINAL = CUTS * INTERVAL + 0.08 -- igual ao de Combate
local WHITE = Color3.new(1, 1, 1)
local ICE, CYAN, BLUE = Color3.fromRGB(190, 240, 255), Color3.fromRGB(70, 205, 255), Color3.fromRGB(40, 90, 255)

local random = Random.new()

function Laminas.carga(character: Model, duration: number): () -> ()
	local tint, ICE, CYAN = tinta(character, "lamina", ICE, CYAN, BLUE)
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart
	local sword = character:FindFirstChild("Espada") :: BasePart
	local air = newAnchor(CFrame.identity)
	local wrap = { Energia.peca(air, "tubo", "tubo_sombra"), Energia.peca(air, "tubo", "tubo_" .. tint), Energia.peca(air, "tubo", "tubo_" .. tint) }
	local flare = Energia.peca(air, "plano", "estrela_" .. tint)
	local bolts = { Energia.raio(air, tint), Energia.raio(air, tint) }
	local pulled = {}
	for i = 1, 18 do
		pulled[i] = { s = util.newStreak(air, if i % 3 == 0 then WHITE else ICE, CYAN), dir = random:NextUnitVector(), phase = rnd(0, 1), reach = rnd(3, 6), width = rnd(0.04, 0.12) }
	end
	local light = util.newLight(air, CYAN, 16)
	air.Parent = workspace
	local stoppedAt: number? = nil
	-- a lamina segue acesa durante a rajada
	local total = duration + FINAL + 0.25
	animate(total, function(t)
		local x = math.min(t / duration, 1)
		local level = smooth(t / 0.1) * (1 - smooth((t - total + 0.25) / 0.24))
		if stoppedAt then
			level *= 1 - smooth((t - stoppedAt) / 0.12)
		elseif not root.Parent or not sword.Parent then
			stoppedAt = t
		end
		local gather = 1 - smooth((t - duration) / 0.1)
		local hilt = sword.CFrame * CFrame.new(0, 0, -0.7)
		air.Position = hilt * Vector3.new(0, 0, -2)
		for i, part in wrap do
			local wide = ({ 1.3, 1, 0.55 })[i]
			show(part, hilt * CFrame.new(0, 0, -2.4 * x) * CFrame.Angles(0, 0, t * 14 + i * 2), Vector3.new(wide, wide, 5.4 * x + 0.1), 0.95 * level)
		end
		face(flare, hilt * Vector3.new(0, 0, -4.6), 1 + 4 * x, t * 4, level * gather)
		for i, bolt in bolts do
			Energia.esticar(bolt, hilt.Position, hilt * Vector3.new(0, 0, -4.8), 1.7 + i * 0.4, level)
		end
		for _, p in pulled do
			local u = (t * 3.6 + p.phase) % 1
			p.s.a.Position, p.s.b.Position = p.dir * p.reach * (1 - easeOut(u)), p.dir * p.reach * (1 - u * 0.6)
			p.s.beam.Width0, p.s.beam.Width1 = p.width, 0
			fadeTo(p.s.beam, 0.85 * level * gather * smooth(u / 0.25) * (1 - smooth((u - 0.7) / 0.3)), 0)
		end
		light.Brightness = 1.2 * level
	end)
	Debris:AddItem(air, total + 0.1)
	local start = os.clock()
	return function()
		stoppedAt = stoppedAt or os.clock() - start
	end
end

-- inclinacao de cada corte, em graus, alternando o lado
local ROLLS = { -18, 24, -52, 48, -82, 8 }

function Laminas.rajada(root: BasePart)
	local tint, ICE, CYAN, BLUE = tinta(root.Parent, "lamina", ICE, CYAN, BLUE)
	local anchor = newAnchor(root.CFrame)
	local cuts = {}
	for i = 1, CUTS + 2 do
		local last = i > CUTS
		cuts[i] = {
			at = if last then FINAL + (i - CUTS - 1) * 0.04 else (i - 1) * INTERVAL,
			roll = math.rad(if last then (if i % 2 == 0 then 45 else -45) else ROLLS[i] + rnd(-6, 6)),
			side = if i % 2 == 0 then 1 else -1,
			size = if last then 17 else rnd(10.5, 12.5),
			life = if last then 0.6 else 0.34,
			ahead = if last then 3 else rnd(0.5, 1.5),
			parts = { Energia.peca(anchor, "arco", "fita_sombra"), Energia.peca(anchor, "arco", "fita_" .. tint), Energia.peca(anchor, "arco", "fita_" .. tint) },
			-- fio branco que atravessa na hora do corte
			line = { util.newStreak(anchor, WHITE, ICE), util.newStreak(anchor, CYAN, BLUE) },
			frame = nil :: CFrame?,
		}
	end
	local shards = {}
	for i = 1, 40 do
		local last = i > 22
		local angle = rnd(0, FULL)
		local color = ({ WHITE, ICE, CYAN, BLUE })[i % 4 + 1]
		shards[i] = { s = util.newStreak(anchor, color, if color == WHITE then CYAN else color), at = if last then FINAL else ((i - 1) % CUTS) * INTERVAL + 0.03, dir = Vector3.new(math.cos(angle), math.sin(angle) * 0.8, -rnd(0.1, 1)).Unit, reach = rnd(4, 9) * (if last then 1.7 else 1), width = rnd(0.07, 0.24), life = rnd(0.22, 0.45) }
	end
	local splash, dark = Energia.peca(anchor, "plano", "estouro_" .. tint), Energia.peca(anchor, "plano", "estouro_sombra")
	local flare = Energia.peca(anchor, "plano", "estrela_" .. tint)
	local wind = Energia.peca(anchor, "plano", "anel_fumaca")
	local light = util.newLight(anchor, CYAN, 22)
	anchor.Parent = workspace

	local closing: CFrame? = nil
	animate(FINAL + 0.85, function(t)
		if not root.Parent then
			return
		end
		local look = CFrame.lookAt(root.Position, root.Position + root.CFrame.LookVector * Vector3.new(1, 0, 1))
		if t < FINAL then
			anchor.CFrame = look
		elseif not closing then
			closing = look
		end
		for _, c in cuts do
			local since = t - c.at
			local u = math.clamp(since / c.life, 0, 1)
			if since >= 0 and not c.frame then
				c.frame = look -- o corte fica onde nasceu
			end
			local frame = c.frame or look
			local fade = if since < 0 then 0 else 1 - smooth((u - 0.25) / 0.75)
			local wide = c.size * (0.75 + 0.35 * easeOut(u))
			local plane = frame * CFrame.new(0, 0.3, -c.ahead - 2.2 * easeOut(u)) * CFrame.Angles(0, 0, c.roll)
			for k, part in c.parts do
				-- o arco da malha vai de 0 a 4.4 rad: girado, a barriga dele fica para a frente
				local sweep = 3.77 + c.side * (1.5 * (1 - easeOut(since / 0.12)) - 0.35 * u) + (k - 2) * 0.12
				local size = wide * (1 - 0.1 * (k - 1))
				show(part, plane * CFrame.Angles(0, sweep, 0), Vector3.new(size, size * 0.3, size), fade)
			end
			local dir = plane:VectorToWorldSpace(Vector3.xAxis) * c.side
			local middle = plane * Vector3.new(0, 0, -c.size * 0.35)
			for k, line in c.line do
				local reach = c.size * (0.4 + 0.25 * easeOut(since / 0.1))
				line.a.WorldPosition, line.b.WorldPosition = middle - dir * reach, middle + dir * reach * (2 * easeOut(since / 0.08) - 1)
				line.beam.Width0, line.beam.Width1 = 0, (if k == 1 then 0.1 else 0.3) * (1 - u) * (c.size / 12)
				local shown = if since < 0 then 0 else 1 - smooth(since / (c.life * 0.7))
				fadeTo(line.beam, 0.3 * shown, (if k == 1 then 1 else 0.45) * shown)
			end
		end
		for _, s in shards do
			local since = t - s.at
			local u = math.clamp(since / s.life, 0, 1)
			local out = easeOut(u)
			local from = Vector3.new(0, 0.3, -4)
			s.s.a.Position, s.s.b.Position = from + s.dir * s.reach * out * smooth(u) * 0.9, from + s.dir * s.reach * out
			s.s.beam.Width0, s.s.beam.Width1 = s.width * (1 - u), 0
			local shown = if since < 0 then 0 else 1 - smooth((u - 0.3) / 0.7)
			fadeTo(s.s.beam, 0.95 * shown, 0.35 * shown)
		end
		local since = t - FINAL
		local center = (closing or look) * Vector3.new(0, 0.5, -5)
		local shown = if since < 0 then 0 else 1 - smooth((since - 0.08) / 0.35)
		face(dark, center, 6 + 11 * easeOut(since / 0.25), 0.4, 0.8 * shown)
		face(splash, center, 5 + 9 * easeOut(since / 0.25), 1.2, shown)
		face(flare, center, 13, 0.3 + since, if since < 0 then 0 else 1 - smooth(since / 0.25))
		local open = math.clamp(since / 0.7, 0, 1)
		local wide = 5 + 15 * easeOut(open)
		show(wind, (closing or look) * CFrame.new(0, 0.3, -5 - 5 * open) * CFrame.Angles(0, 0, open), Vector3.new(wide, wide, 0.05), if since < 0 then 0 else 0.9 * (1 - smooth((open - 0.2) / 0.8)))
		light.Brightness = if since < 0 then 0.9 else 2 * (1 - smooth(since / 0.5))
	end)
	Debris:AddItem(anchor, FINAL + 1)
end

return Laminas
