--!strict
-- O que se ve quando o poder de uma armadura ou de uma arma da colecao acontece (modulo Poderes, no servidor). Cada um tem preparo, auge e fim, na cor da
-- armadura, e some aos poucos. Poderes[nome](personagem, raiz, ...)
-- Destino: ReplicatedStorage.VFX

local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Energia = require(ReplicatedStorage:WaitForChild("Energia") :: ModuleScript) :: any
local Sons = require(ReplicatedStorage:WaitForChild("Sons") :: ModuleScript) :: any
local util = (require(script.Parent:WaitForChild("Efeitos") :: ModuleScript) :: any).util
local cena = (require(script.Parent:WaitForChild("EfeitosChefes") :: ModuleScript) :: any).util
local pecas = (require(script.Parent:WaitForChild("EfeitosEclipse") :: ModuleScript) :: any).util
local Ataques = require(script.Parent:WaitForChild("EfeitosArmas") :: ModuleScript) :: any
local Fogo = require(script.Parent:WaitForChild("Fogo") :: ModuleScript) :: any
local newAnchor, animate, easeOut, smooth = util.newAnchor, util.animate, util.easeOut, util.smooth
local envelope, emitter, veil, flow, wave = cena.envelope, cena.emitter, cena.veil, cena.flow, cena.wave

local V, rgb, TAU = Vector3.new, Color3.fromRGB, math.pi * 2
local SPARK, SMOKE = "rbxasset://textures/particles/sparkles_main.dds", "rbxasset://textures/particles/smoke_main.dds"
local random = Random.new()

local Poderes: { [string]: any } = {}

-- uma copia parada do corpo, numa cor so: a sombra, o tempo parado, a casca que quebra
local function ghost(character: Model, move: CFrame, fill: Color3, edge: Color3): (Model, { BasePart })
	local model, list = Instance.new("Model"), {}
	model.Name = "Vulto"
	for _, d in character:GetDescendants() do
		if d:IsA("BasePart") and d.Transparency < 0.9 and d.Size.Magnitude > 0.3 then
			local copy = d:Clone()
			for _, child in copy:GetChildren() do
				if not child:IsA("DataModelMesh") then
					child:Destroy()
				end
			end
			copy.Anchored, copy.CanCollide, copy.CanQuery, copy.CanTouch, copy.CastShadow = true, false, false, false, false
			copy.Material, copy.Color, copy.CFrame = Enum.Material.SmoothPlastic, fill, move * d.CFrame
			copy.Parent = model
			table.insert(list, copy)
		end
	end
	local glow = Instance.new("Highlight")
	glow.FillColor, glow.OutlineColor, glow.FillTransparency, glow.OutlineTransparency = fill, edge, 0.25, 0
	glow.DepthMode, glow.Parent = Enum.HighlightDepthMode.Occluded, model
	model.Parent = workspace
	return model, list
end

local function light(parent: Instance, color: Color3, range: number, peak: number, time: number, up: number?)
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Shadows, l.Parent = color, range, 0, false, parent
	animate(time, function(_, x: number)
		l.Brightness = peak * envelope(x, up or 0.2, 0.7)
	end)
	Debris:AddItem(l, time)
end

-- arco de corte que gira e abre: mesh "arco" com a fita da paleta
local function arc(anchor: BasePart, ribbon: string, frame: CFrame, size: number, turn: number, time: number, full: number)
	local part = Energia.peca(anchor, "arco", ribbon)
	if part then
		animate(time, function(_, x: number)
			local wide = size * (0.7 + 0.3 * easeOut(x))
			part.Size = V(wide, wide * 0.4, wide)
			part.CFrame = frame * CFrame.Angles(0, turn * easeOut(x), 0)
			Energia.alpha(part, full * smooth(x / 0.12) * (1 - smooth((x - 0.3) / 0.7)))
		end)
	end
end

---------------------------------------------------------------- Vespera: o vulto que o dash deixa

local VIOLET, INK = rgb(150, 70, 255), rgb(24, 8, 46)
function Poderes.vulto(character: Model, root: BasePart, at: CFrame)
	local model, parts = ghost(character, at * root.CFrame:Inverse(), INK, VIOLET)
	local glow = model:FindFirstChildOfClass("Highlight") :: Highlight
	local feet = at.Position - V(0, 2.9, 0)
	local anchor = newAnchor(at)
	anchor.Parent = workspace
	Debris:AddItem(anchor, 2.6)
	local low = newAnchor(CFrame.new(feet))
	low.Size = V(4, 0.1, 4)
	low.Parent = workspace
	Debris:AddItem(low, 2.6)
	-- preparo: a sombra sobe do chao em volta dele
	flow(emitter(low, SMOKE, { rgb(38, 16, 74), rgb(16, 6, 30) }, function(e)
		e.Size, e.Transparency = NumberSequence.new(0.8, 2.2), veil(0.6)
		e.Lifetime, e.Speed, e.Acceleration = NumberRange.new(0.5, 0.9), NumberRange.new(1, 4), V(0, 5, 0)
		e.EmissionDirection, e.SpreadAngle = Enum.NormalId.Top, Vector2.new(40, 180)
	end), 46, 0.8, 0.25, 0.5)
	light(anchor, VIOLET, 14, 1.2, 1.1)
	Sons.tocar("cargaFaca", at.Position)
	local starts = {}
	for i, p in parts do
		starts[i] = p.CFrame
	end
	-- avanca meio passo e corta: dois arcos cruzados e um anel rente ao chao
	task.delay(0.42, function()
		for i, q in { { -0.5, 0.5, 1 }, { 0.55, -0.4, -1 } } do
			task.delay(0.07 * (i - 1), arc, anchor, if i == 1 then "fita_vortice" else "fita_eclipse", at * CFrame.new(0, 0.2, 0) * CFrame.Angles(q[1], 1.2 * q[3], q[2]), 19, 4.4 * q[3], 0.44, 0.95)
		end
		wave(feet, 8.5, 0.8, rgb(92, 54, 168), 0.7)
		emitter(anchor, SPARK, { rgb(214, 170, 255), VIOLET }, function(e)
			e.Size, e.LightEmission, e.Brightness = NumberSequence.new(0.34, 0), 1, 2.2
			e.Lifetime, e.Speed, e.Drag = NumberRange.new(0.35, 0.8), NumberRange.new(14, 34), 3
		end):Emit(30)
		Sons.tocar("corteFacaForte", at.Position)
	end)
	animate(1.25, function(t: number)
		local step = 2.6 * easeOut((t - 0.4) / 0.16)
		local fade = smooth((t - 0.62) / 0.6)
		glow.FillTransparency, glow.OutlineTransparency = 0.1 + 0.9 * fade, fade
		for i, p in parts do -- desmancha de baixo para cima, subindo como fumaca
			local wait = math.clamp((starts[i].Y - feet.Y) / 6, 0, 1) * 0.3
			local gone = smooth((t - 0.6 - wait) / 0.4)
			p.CFrame = starts[i] + at.LookVector * step + V(math.sin(i * 2.4 + t * 5) * 0.5, 1.6, math.cos(i * 1.7 + t * 5) * 0.5) * gone
			p.Transparency = 0.12 + 0.88 * gone
		end
	end)
	Debris:AddItem(model, 1.25)
end

---------------------------------------------------------------- Forja Viva: a fornalha que explode no quarto golpe levado

local FIRE, HOT, SOOT = rgb(255, 92, 24), rgb(255, 210, 130), rgb(36, 24, 22)
local BLAST, REACH = 0.28, 13 -- iguais aos do servidor
function Poderes.fornalha(character: Model, root: BasePart)
	local torso = character:FindFirstChild("Torso")
	local body = if torso and torso:IsA("BasePart") then torso else root
	local show, face, rnd = pecas.show, pecas.face, pecas.rnd
	local anchor = newAnchor(CFrame.new(body.Position))
	-- as frestas clareiam ate quase o branco
	local heat = Instance.new("Highlight")
	heat.FillColor, heat.OutlineColor, heat.FillTransparency, heat.OutlineTransparency = FIRE, HOT, 1, 1
	heat.DepthMode, heat.Adornee, heat.Parent = Enum.HighlightDepthMode.Occluded, character, anchor
	local floorGlow, star = Energia.peca(anchor, "plano", "brilho_brasa"), Energia.peca(anchor, "plano", "estrela_brasa")
	local strands = {} -- o ar quente e puxado para a boca do forno
	for i = 1, 10 do
		local a = i / 10 * TAU + rnd(-0.2, 0.2)
		strands[i] = { part = Energia.raio(anchor, if i % 3 == 0 then "sombra" else "brasa"), from = V(math.cos(a), rnd(-0.3, 0.5), math.sin(a)) * rnd(6, 8.5), late = rnd(0, 0.08) }
	end
	local rings = {}
	for i, ribbon in { "fita_sombra", "fita_brasa", "fita_brasa" } do
		rings[i] = Energia.peca(anchor, "arco", ribbon)
	end
	local tongues = {}
	for i = 1, 18 do
		local a = i / 18 * TAU + rnd(-0.12, 0.12)
		tongues[i] = { draw = Fogo.chama(anchor), dir = V(math.cos(a), 0, math.sin(a)), high = rnd(4.2, 7), late = rnd(0, 0.07) }
	end
	local tip = Instance.new("Attachment")
	tip.Parent = anchor
	local embers = emitter(tip, SPARK, { HOT, FIRE }, function(e) -- sobem num leque e voltam a cair
		e.Size, e.LightEmission, e.Brightness = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.42), NumberSequenceKeypoint.new(0.7, 0.24), NumberSequenceKeypoint.new(1, 0) }), 1, 2.6
		e.Lifetime, e.Speed, e.Drag, e.Acceleration = NumberRange.new(0.7, 1.7), NumberRange.new(14, 44), 1.8, V(0, -20, 0)
		e.EmissionDirection, e.SpreadAngle = Enum.NormalId.Top, Vector2.new(62, 62)
	end)
	local smoke = emitter(tip, SMOKE, { rgb(150, 62, 28), SOOT }, function(e)
		e.Size, e.Transparency = NumberSequence.new(2.4, 7), veil(0.6)
		e.Lifetime, e.Speed, e.Drag, e.Acceleration = NumberRange.new(1, 2), NumberRange.new(5, 15), 2.4, V(0, 7, 0)
		e.EmissionDirection, e.SpreadAngle = Enum.NormalId.Top, Vector2.new(70, 70)
	end)
	local lamp = pecas.newLight(anchor, FIRE, 26)
	anchor.Parent = workspace
	Sons.tocar("cargaSol", body.Position)

	local at, feet = body.Position, V(body.Position.X, pecas.groundY(root), body.Position.Z)
	local burst = false
	animate(2, function(t: number)
		local since = t - BLAST
		if since < 0 then
			at = body.Position
			feet = V(at.X, pecas.groundY(root), at.Z)
		elseif not burst then
			burst = true
			tip.WorldPosition = feet + V(0, 1.6, 0)
			Ataques.pancada(feet + V(0, 0.1, 0), 10, "brasa")
			Fogo.estouro(feet + V(0, 1.6, 0), 1)
			cena.cracks(feet + V(0, 0.12, 0), 12, "brasa", 0.2, 0.8)
			wave(feet, REACH + 3, 1, rgb(132, 84, 60), 1)
			embers:Emit(80)
			smoke:Emit(16)
			Sons.tocar("meteoro", feet)
			if character == (Players.LocalPlayer :: Player).Character then
				character:SetAttribute("Tremor", 1.8)
				character:SetAttribute("TremorEm", os.clock())
			end
		end
		local build = smooth(t / BLAST)
		local after = 1 - smooth(since / 0.5)
		heat.FillTransparency = 1 - (if since < 0 then 0.75 * build else 0.9 * after)
		heat.OutlineTransparency = 1 - (if since < 0 then build else after)
		for _, s in strands do
			local u = math.clamp((t - s.late) / (BLAST - 0.06), 0, 1)
			local head = s.from * (1 - u) ^ 1.6
			Energia.esticar(s.part, at + head, at + s.from * math.min(1, (1 - u) ^ 1.6 + 0.35 * (1 - u)), 1.1, if u > 0 and since < 0 then math.sin(u * math.pi) ^ 0.6 else 0)
		end
		local wide = if since < 0 then 5 + 7 * build else 12 + 18 * easeOut(since / 0.3)
		show(floorGlow, CFrame.new(feet + V(0, 0.14, 0)) * CFrame.Angles(-math.pi / 2, 0, 0), V(wide, wide, 0.05), if since < 0 then 0.75 * build else 0.95 * (1 - smooth(since / 1.1)))
		face(star, at, if since < 0 then 2 + 3 * build else 17 * easeOut(since / 0.1), t * 1.4, if since < 0 then 0.7 * build else 1 - smooth((since - 0.05) / 0.28))
		for i, ring in rings do -- a onda de fogo rente ao chao
			local u = math.clamp((since - 0.035 * (i - 1)) / 0.5, 0, 1)
			local size = (REACH * 2 + 2) * (0.16 + 0.84 * easeOut(u)) * (1.08 - 0.08 * i)
			show(ring, CFrame.new(feet + V(0, 0.9 + 0.5 * i * u, 0)) * CFrame.Angles(0, (if i == 2 then -1 else 1) * (i * 2 + 4.5 * easeOut(u)), 0), V(size, 2.6 + 1.6 * i, size), if since > 0 then (1 - smooth((u - 0.35) / 0.65)) else 0)
		end
		for _, g in tongues do -- linguas em pe que correm para fora e murcham
			local u = math.clamp((since - g.late) / 0.72, 0, 1)
			local spot = feet + g.dir * (1.5 + (REACH - 2.6) * easeOut(u))
			local high = g.high * smooth(u / 0.16) * (1 - 0.72 * smooth((u - 0.3) / 0.7))
			g.draw(spot, high * 0.66, high, if since > g.late then 1 - smooth((u - 0.5) / 0.5) else 0, V(0, 1, 0) + g.dir * 0.35 * (1 - u))
		end
		anchor.Position = if since < 0 then at else feet + V(0, 3, 0)
		lamp.Brightness = if since < 0 then 2.4 * build else 7 * math.exp(-4.5 * since)
	end)
	Debris:AddItem(anchor, 2.6)
end

---------------------------------------------------------------- Mare Funda: a onda tem o proprio modulo

local Mare = require(script.Parent:WaitForChild("EfeitosMare") :: ModuleScript) :: any
Poderes.mare, Poderes.mareBate = Mare.onda, Mare.bate

---------------------------------------------------------------- Espinheiro: as raizes e as flores tambem

local Raizes = require(script.Parent:WaitForChild("EfeitosRaizes") :: ModuleScript) :: any
Poderes.raizes, Poderes.floresce = Raizes.corre, Raizes.floresce

---------------------------------------------------------------- Tempestade: a Ave do Trovao

Poderes.raio = (require(script.Parent:WaitForChild("EfeitosAve") :: ModuleScript) :: any).voa

---------------------------------------------------------------- as armas: cada uma tem o proprio modulo de efeitos

local Foice = require(script.Parent:WaitForChild("EfeitosFoice") :: ModuleScript) :: any
Poderes.lua, Poderes.luaEstoura = Foice.lua, Foice.luaEstoura
local Tesoura = require(script.Parent:WaitForChild("EfeitosTesoura") :: ModuleScript) :: any
Poderes.fio, Poderes.fioCorta = Tesoura.fio, Tesoura.fioCorta
local Trovao = require(script.Parent:WaitForChild("EfeitosTrovao") :: ModuleScript) :: any
Poderes.tambor, Poderes.dispara = Trovao.tambor, Trovao.dispara
local Tridente = require(script.Parent:WaitForChild("EfeitosTridente") :: ModuleScript) :: any
Poderes.prende, Poderes.jorra = Tridente.prende, Tridente.jorra
local Fogareu = require(script.Parent:WaitForChild("EfeitosFogareu") :: ModuleScript) :: any
Poderes.queima, Poderes.alastra, Poderes.brancaEstoura = Fogareu.queima, Fogareu.alastra, Fogareu.brancaEstoura

return Poderes
