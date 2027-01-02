--!strict
-- A aura de quem usa uma peca lendaria: um circulo aceso no chao, a forma do tema em volta do corpo (VFX.FormasAura) e particulas que
-- sobem. Tudo e malha, com frente, lado e costas. Aura.nova(tema) devolve o que AuraVisual move a cada quadro.
-- Destino: ReplicatedStorage.VFX

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Energia = require(ReplicatedStorage:WaitForChild("Energia") :: ModuleScript) :: any
local Fogo = require(script.Parent:WaitForChild("Fogo") :: ModuleScript) :: any

local V, C, A, rgb = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local UP, TAU, WHITE = Vector3.yAxis, math.pi * 2, Color3.new(1, 1, 1)
local SPARK = "rbxasset://textures/particles/sparkles_main.dds"
local Aura = {}

-- formas: a primeira esta sempre la; a segunda so entra com a aura forte. dentro e fora = as duas camadas da forma, cada uma numa cor.
-- lasca = o fogo que voa (tipos de Fogo); sobe = para onde vao as faiscas; largo e alto = medidas em studs com a aura no maximo
type Tema = { formas: { string }, dentro: Color3, fora: Color3, chao: Color3, lasca: string?, sobe: number, largo: number, alto: number }
Aura.TEMAS = {
	brasa = { formas = { "linguas" }, dentro = rgb(255, 168, 92), fora = rgb(236, 84, 24), chao = rgb(255, 120, 36), lasca = "brasa", sobe = 5, largo = 5.6, alto = 8.4 },
	ruina = { formas = { "linguas" }, dentro = rgb(255, 118, 104), fora = rgb(206, 14, 34), chao = rgb(255, 44, 54), sobe = 4, largo = 5.4, alto = 8 },
	trovao = { formas = { "raios", "fitas" }, dentro = rgb(255, 244, 176), fora = rgb(255, 190, 30), chao = rgb(255, 208, 50), sobe = 1.5, largo = 6, alto = 7.6 },
	mare = { formas = { "fitas" }, dentro = rgb(190, 255, 246), fora = rgb(18, 150, 176), chao = rgb(64, 214, 210), sobe = -2, largo = 6, alto = 7.4 },
	lua = { formas = { "luas" }, dentro = rgb(214, 176, 255), fora = rgb(112, 46, 232), chao = rgb(150, 80, 255), sobe = 1.2, largo = 6, alto = 7.8 },
	fio = { formas = { "fios" }, dentro = rgb(255, 196, 224), fora = rgb(255, 44, 142), chao = rgb(255, 60, 150), sobe = 0.6, largo = 5.8, alto = 7.2 },
	seiva = { formas = { "folhas" }, dentro = rgb(214, 246, 120), fora = rgb(86, 168, 34), chao = rgb(150, 226, 60), sobe = 1, largo = 6, alto = 7.4 },
	gelo = { formas = { "folhas", "fitas" }, dentro = rgb(236, 250, 255), fora = rgb(110, 196, 255), chao = rgb(140, 216, 255), sobe = -1, largo = 6, alto = 7.2 },
	ouro = { formas = { "linguas" }, dentro = rgb(255, 226, 190), fora = rgb(238, 160, 70), chao = rgb(255, 206, 110), sobe = 3, largo = 5.4, alto = 8 },
} :: { [string]: Tema }

local random = Random.new()
local function smooth(x: number): number
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end
local function put(part: MeshPart?, frame: CFrame, size: Vector3, alpha: number)
	if part then
		if alpha < 0.02 then
			if part.Transparency < 1 then
				part.Transparency = 1
			end
			return
		end
		part.Size, part.CFrame, part.Transparency = size, frame, 1 - math.clamp(alpha, 0, 0.98)
	end
end
local function shape(parent: Instance, name: string, color: Color3): MeshPart?
	local part = Energia.viva(parent, "aura_" .. name)
	if part then
		part.Color = color
	end
	return part
end

-- anda(pes, no chao?, velocidade, forca 0 a 1, dt): forca 0.5 = a arma na mao; 1 = a arma e a armadura que combinam.
-- surge(): o clarao de quando ela acende ou de quando algo a alimenta
-- inner = e a segunda aura da mesma pessoa: o circulo dela cabe dentro do outro
export type Viva = { anda: (Vector3, boolean, Vector3, number, number, boolean?) -> (), surge: (number?) -> (), fim: () -> (), pronta: boolean }
function Aura.nova(name: string): Viva?
	local tema = (Aura.TEMAS :: any)[name] :: Tema
	local folder = Instance.new("Folder")
	folder.Name, folder.Parent = "Aura", workspace
	local inner, outer = shape(folder, tema.formas[1], tema.dentro), shape(folder, tema.formas[1], tema.fora)
	if not inner then -- as malhas ainda nao ficaram prontas
		folder:Destroy()
		return nil
	end
	local extra = if tema.formas[2] then shape(folder, tema.formas[2], tema.fora:Lerp(tema.dentro, 0.35)) else nil
	local far, near, wave = shape(folder, "fora", tema.chao), shape(folder, "dentro", tema.chao:Lerp(WHITE, 0.25)), shape(folder, "fora", tema.chao)
	local shaft = shape(folder, "luz", tema.chao)
	local anchor = Instance.new("Part")
	anchor.Anchored, anchor.CanCollide, anchor.CanQuery, anchor.CanTouch, anchor.Transparency, anchor.Size = true, false, false, false, 1, V(3, 0.2, 3)
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness, light.Shadows, light.Parent = tema.chao, 11, 0, false, anchor
	local motes = Instance.new("ParticleEmitter")
	motes.Texture, motes.Color, motes.LightEmission, motes.LightInfluence, motes.Brightness = SPARK, ColorSequence.new(tema.dentro, tema.fora), 1, 0, 2
	motes.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.2, 0.17, 0.08), NumberSequenceKeypoint.new(1, 0) })
	motes.Lifetime, motes.Speed, motes.Drag, motes.EmissionDirection = NumberRange.new(0.8, 1.6), NumberRange.new(1, 3), 0.8, Enum.NormalId.Top
	motes.SpreadAngle, motes.Acceleration, motes.Rate, motes.Parent = Vector2.new(25, 25), V(0, tema.sobe, 0), 0, anchor
	anchor.Parent = folder
	local flakes = if tema.lasca then Fogo.lascas(folder, 9, tema.lasca) else nil

	local clock, power, flash, ring, owed, ground, fit = random:NextNumber(0, 9), 0, 0, 1, 0, 1, 1
	local drift = Vector3.zero
	return {
		pronta = true,
		surge = function(k: number?)
			flash, ring = math.max(flash, k or 1), 0
		end,
		anda = function(feet, grounded, speed, goal, dt, within)
			clock += dt
			fit += ((if within then 0.7 else 1) - fit) * (1 - math.exp(-6 * dt))
			power += (goal - power) * (1 - math.exp(-(if goal > power then 5 else 9) * dt))
			flash = math.max(0, flash - dt * 1.7)
			ring = math.min(1, ring + dt * 1.6)
			ground += ((if grounded then 1 else 0) - ground) * (1 - math.exp(-8 * dt))
			drift = drift:Lerp(speed, 1 - math.exp(-7 * dt))
			local k = smooth(power / 0.35)
			local strong = smooth((power - 0.5) / 0.4)
			-- o corpo anda e a aura fica para tras: o topo se inclina contra o movimento
			local up = (UP * 30 - drift * V(1, 0.35, 1)).Unit
			local side = up:Cross(Vector3.zAxis).Unit
			local frame = CFrame.fromMatrix(feet, side, up)
			local wide = tema.largo * (0.8 + 0.2 * power) * (1 + 0.22 * flash)
			local tall = tema.alto * (0.5 + 0.5 * power) * (1 + 0.18 * flash)
			local breath = 0.9 + 0.1 * math.sin(clock * 2.2)
			put(outer, frame * C(0, tall * 0.5, 0), V(wide, tall, wide), k * breath * math.min(1, 0.5 + 0.28 * power + 0.3 * flash))
			put(inner, frame * C(0, tall * 0.44, 0) * A(0, 1.9, 0), V(wide * 0.84, tall * 0.88, wide * 0.84), k * breath * math.min(1, 0.55 + 0.3 * power + 0.3 * flash))
			put(extra, frame * C(0, tall * 0.48, 0) * A(0, 0.7, 0), V(wide * 1.12, tall * 0.96, wide * 1.12), strong * 0.5)
			local floor = k * ground * (0.55 + 0.35 * power) * breath
			local size = (5.6 + 2.2 * power) * (1 + 0.15 * flash) * fit
			put(far, C(feet + UP * 0.07) * A(0, clock * 0.5, 0), V(size, 0.3, size), floor)
			put(near, C(feet + UP * 0.09) * A(0, -clock * 0.8, 0), V(size, 0.3, size), floor * (0.5 + 0.5 * strong))
			local rise = (0.9 + 1.1 * power) * (1 + 0.5 * flash)
			put(shaft, C(feet + UP * (0.06 + rise / 2)), V(size, rise, size), floor)
			local out = size * (1 + 1.5 * (1 - (1 - ring) ^ 3))
			put(wave, C(feet + UP * 0.11) * A(0, -clock * 0.5, 0), V(out, 0.3, out), (1 - ring) ^ 1.5 * ground * math.min(1, k * 2))
			anchor.CFrame = C(feet + UP * 0.4)
			light.Brightness = k * (0.25 + 0.5 * power) * breath + 1.4 * flash * k
			motes.Rate = k * (3 + 12 * power) + 30 * flash * k
			if flakes then
				owed += dt * k * (1.5 + 7 * power + 20 * flash)
				while owed >= 1 do
					owed -= 1
					local a, r = random:NextNumber(0, TAU), random:NextNumber(0.9, 2.1)
					flakes.solta(feet + V(math.cos(a) * r, random:NextNumber(0.2, 2.4), math.sin(a) * r), V(math.cos(a), random:NextNumber(3, 6), math.sin(a)) - drift * 0.2, random:NextNumber(0.8, 1.5), random:NextNumber(0.24, 0.5))
				end
				flakes.anda(dt)
			end
		end,
		fim = function()
			folder:Destroy()
		end,
	}
end

return Aura
