--!strict
-- O que se ve quando o poder de uma armadura ou de uma arma da colecao acontece (modulo Poderes, no servidor). Cada um tem preparo, auge e fim, na cor da
-- armadura, e some aos poucos. Poderes[nome](personagem, raiz, ...)
-- Destino: ReplicatedStorage.VFX

local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Energia = require(ReplicatedStorage:WaitForChild("Energia") :: ModuleScript) :: any
local Sons = require(ReplicatedStorage:WaitForChild("Sons") :: ModuleScript) :: any
local util = (require(script.Parent:WaitForChild("Efeitos") :: ModuleScript) :: any).util
local cena = (require(script.Parent:WaitForChild("EfeitosChefes") :: ModuleScript) :: any).util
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

---------------------------------------------------------------- as armas: cada uma tem o proprio modulo de efeitos

local Foice = require(script.Parent:WaitForChild("EfeitosFoice") :: ModuleScript) :: any
Poderes.lua, Poderes.luaEstoura = Foice.lua, Foice.luaEstoura

return Poderes
