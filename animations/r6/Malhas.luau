-- Desenho liso: tubos, bolas, laminas e panos curvos viram MeshParts, uma por cor e material. Destino: ServerStorage
-- Uso: local d = Malhas.novo(); d:tubo(...); d:bola(...); d:montar(membro, "Osso").
-- Toda medida e em studs no espaco do membro; `d.giro` move e gira o que for desenhado depois.
-- tinta = { cor, material, nome, transparencia, dobradica }. Com dobradica (CFrame no membro) a peca fica num Motor6D.
-- Um sexto valor qualquer separa pecas de tinta igual. Pecas com a mesma tinta viram uma malha so.
-- As malhas sao criadas por codigo e so existem com o lugar aberto: o servidor refaz as que faltarem (script Malhas).

local AssetService = game:GetService("AssetService")
local TAU = math.pi * 2
local V = Vector3.new

local Malhas = {}
local Desenho = {}
Desenho.__index = Desenho

function Malhas.novo()
	return setmetatable({ giro = CFrame.identity, grupos = {}, ordem = {} }, Desenho)
end

-- Curva suave que passa por todos os pontos. `each` = passos entre dois pontos. Serve para numeros e vetores.
local function spline(points, each)
	local out = {}
	local n = #points
	for i = 1, n - 1 do
		local a, b, c, d = points[math.max(1, i - 1)], points[i], points[i + 1], points[math.min(n, i + 2)]
		for k = 0, each - 1 do
			local t = k / each
			out[#out + 1] = (b * 2 + (c - a) * t + (a * 2 - b * 5 + c * 4 - d) * (t * t) + (b * 3 - a - c * 3 + d) * (t * t * t)) * 0.5
		end
	end
	out[#out + 1] = points[n]
	return out
end
Malhas.spline = spline

function Desenho:grupo(ink)
	local key = tostring(ink[1]) .. tostring(ink[2]) .. tostring(ink[3]) .. tostring(ink[4]) .. tostring(ink[5]) .. tostring(ink[6])
	local group = self.grupos[key]
	if not group then
		group = { ink = ink, points = {}, tones = {}, faces = {} }
		self.grupos[key] = group
		table.insert(self.ordem, group)
	end
	return group
end

-- Superficie em grade: fn(i, j) devolve o ponto e, se quiser, um tom de 0 a 1. Fecha em volta se `around`.
-- As faces olham para fora: o sentido e corrigido pelo volume, ou por `flip` nas abertas.
function Desenho:grade(ink, n, m, around, fn, flip)
	local group = self:grupo(ink)
	local base = #group.points
	local wide = if around then n else n + 1
	local list = {}
	for j = 0, m do
		for i = 0, wide - 1 do
			local at, tone = fn(i, j)
			list[#list + 1] = self.giro * at
			group.tones[base + #list] = tone or 1
		end
	end
	local faces, volume = {}, 0
	local function face(a, b, c)
		local p, q, r = list[a], list[b], list[c]
		if (q - p):Cross(r - p).Magnitude > 1e-7 then
			faces[#faces + 1] = { a, b, c }
			volume += (p - list[1]):Dot((q - list[1]):Cross(r - list[1]))
		end
	end
	for j = 0, m - 1 do
		for i = 0, n - 1 do
			local k = (i + 1) % wide
			local a, b, c, e = j * wide + i + 1, j * wide + k + 1, (j + 1) * wide + k + 1, (j + 1) * wide + i + 1
			face(a, b, c)
			face(a, c, e)
		end
	end
	local inside = if flip == nil then volume < 0 else flip
	for k, p in list do
		group.points[base + k] = p
	end
	for _, f in faces do
		group.faces[#group.faces + 1] = if inside then { f[1] + base, f[3] + base, f[2] + base } else { f[1] + base, f[2] + base, f[3] + base }
	end
end

-- Tubo que segue `points`, com um raio por ponto. opts: lados, passo, chato (multiplica a espessura em Y da secao),
-- cima (direcao que a espessura chata acompanha), tom = fn(0 a 1).
function Desenho:tubo(ink, points, radii, opts)
	opts = opts or {}
	local each = opts.passo or 3
	if type(radii) == "number" then
		radii = table.create(#points, radii)
	end
	local path, size = spline(points, each), spline(radii, each)
	local sides, flat = opts.lados or 10, opts.chato or 1
	local count = #path
	local frames = {}
	local up = opts.cima or V(0.13, 0.31, 0.94)
	for i = 1, count do
		local way = (path[math.min(count, i + 1)] - path[math.max(1, i - 1)]).Unit
		local side = way:Cross(up)
		if side.Magnitude < 0.05 then
			side = way:Cross(V(0.9, 0.2, 0.3))
		end
		side = side.Unit
		frames[i] = { side, side:Cross(way).Unit, way }
		if not opts.cima then
			up = frames[i][2] -- transporta o quadro: o tubo nao torce
		end
	end
	-- pontas redondas: tres aneis a mais de cada lado
	local rings = {}
	local function ring(i, scale, push)
		local r = math.max(size[i], 0.001)
		rings[#rings + 1] = { path[i] + frames[i][3] * push * r, frames[i], r * scale, (i - 1) / math.max(1, count - 1) }
	end
	ring(1, 0, -0.75) ring(1, 0.55, -0.6) ring(1, 0.87, -0.32)
	for i = 1, count do
		ring(i, 1, 0)
	end
	ring(count, 0.87, 0.32) ring(count, 0.55, 0.6) ring(count, 0, 0.75)
	local tone = opts.tom
	self:grade(ink, sides, #rings - 1, true, function(i, j)
		local r = rings[j + 1]
		local a = i / sides * TAU
		return r[1] + r[2][1] * (math.cos(a) * r[3]) + r[2][2] * (math.sin(a) * r[3] * flat), tone and tone(r[4])
	end)
end

-- Bola de tamanho `size`; `shape(dir)` devolve um fator ou um deslocamento (em fracao do tamanho) por direcao.
function Desenho:bola(ink, at, size, shape, detail, tone)
	local n, m = (detail or 1) * 12, (detail or 1) * 8
	if typeof(at) == "Vector3" then
		at = CFrame.new(at)
	end
	if type(size) == "number" then
		size = V(size, size, size)
	end
	self:grade(ink, n, m, true, function(i, j)
		local a, b = i / n * TAU, (j / m - 0.5) * math.pi
		local dir = V(math.cos(a) * math.cos(b), math.sin(b), math.sin(a) * math.cos(b))
		local p = dir
		if shape then
			local k = shape(dir)
			p = if type(k) == "number" then dir * k else dir + k
		end
		return at * (p * size / 2), tone and tone(dir)
	end)
end

-- Lamina no plano YZ: cortes { f, alto, baixo } com f para -Z. Gume vivo, meio grosso.
-- opts: passo, perfil (1 = lente, menor = mais plana no meio), vinco (sulco no meio), tom = fn(f 0 a 1, v 0 a 1)
function Desenho:lamina(ink, thick, cuts, opts)
	opts = opts or {}
	local f, hi, lo = {}, {}, {}
	for i, cut in cuts do
		f[i], hi[i], lo[i] = cut[1], cut[2], cut[3] or -cut[2]
	end
	local each = opts.passo or 4
	f, hi, lo = spline(f, each), spline(hi, each), spline(lo, each)
	local widest = 0
	for i = 1, #f do
		widest = math.max(widest, hi[i] - lo[i])
	end
	local across = opts.fatias or 8
	local power, groove = opts.perfil or 0.6, opts.vinco or 0
	for _, side in { -1, 1 } do -- dois lados com pontos proprios: o gume fica vivo
		self:grade(ink, across, #f - 1, false, function(i, j)
			local v, k = i / across, j + 1
			local w = math.max(hi[k] - lo[k], 0.0001)
			local body = math.max(0, 1 - (2 * v - 1) ^ 2) ^ power
			local dent = groove * math.exp(-((v - 0.5) * 7) ^ 2)
			local t = thick / 2 * (body - dent) * math.min(1, w / widest * 1.7)
			return V(side * t, lo[k] + w * v, -f[k]), opts.tom and opts.tom(j / (#f - 1), v)
		end, side < 0)
	end
end

-- Pano: fn(u, v) de 0 a 1. Visto dos dois lados, com pontos proprios para a luz ficar certa.
function Desenho:pano(ink, n, m, fn, thick)
	for _, side in { false, true } do
		self:grade(ink, n, m, false, function(i, j)
			local u, v = i / n, j / m
			local p, tone = fn(u, v)
			if side then
				local e = 0.01
				local normal = (fn(math.min(1, u + e), v) - fn(math.max(0, u - e), v)):Cross(fn(u, math.min(1, v + e)) - fn(u, math.max(0, v - e)))
				if normal.Magnitude > 1e-6 then
					p -= normal.Unit * (thick or 0.03)
				end
			end
			return p, tone
		end, side)
	end
end

-- Argola no plano XY de `at`
function Desenho:argola(ink, at, radius, tube, sides, flat)
	local n, m = sides or 20, 8
	self:grade(ink, n, m, true, function(i, j)
		local a, b = i / n * TAU, j / m * TAU
		local out = V(math.cos(a), math.sin(a), 0)
		return at * (out * (radius + math.cos(b) * tube) + V(0, 0, math.sin(b) * tube * (flat or 1)))
	end)
end

-- Chama: gota comprida e torta, de `at` para cima (+Y de `at`)
function Desenho:chama(ink, at, high, wide, bend)
	local points, radii = {}, { 0.42, 1, 0.86, 0.5, 0.2, 0.02 }
	for i = 0, 5 do
		local t = i / 5
		points[i + 1] = at * V(math.sin(t * 4.2) * bend, t * high, math.cos(t * 3.4) * bend * 0.5)
		radii[i + 1] *= wide / 2
	end
	self:tubo(ink, points, radii, { lados = 8, passo = 2 })
end

-- Cria as malhas e as solda em `limb`. `name` = nome das pecas (o nome da tinta vira o atributo Parte, ou o nome se `name` faltar).
local function content(group)
	local mesh = AssetService:CreateEditableMesh()
	local low, high = group.points[1], group.points[1]
	for _, p in group.points do
		low, high = low:Min(p), high:Max(p)
	end
	local center, points = (low + high) / 2, {}
	for i, p in group.points do
		points[i] = p - center -- o Roblox nao centra a malha ao desenhar
	end
	local ids = mesh:BatchAdd(Enum.MeshAttribute.Vertex, points)
	local colors, alphas = {}, {}
	for i, tone in group.tones do
		colors[i], alphas[i] = Color3.new(tone, tone, tone), 1
	end
	local tints = mesh:BatchAdd(Enum.MeshAttribute.Color, colors, alphas)
	local corners, paint = {}, {}
	for i, f in group.faces do
		corners[i] = { ids[f[1]], ids[f[2]], ids[f[3]] }
		paint[i] = { tints[f[1]], tints[f[2]], tints[f[3]] }
	end
	local faces = mesh:BatchAdd(Enum.MeshAttribute.Face, corners)
	mesh:BatchSetFaceAttributes(faces, paint)
	mesh:RemoveUnused()
	local result, opaque = AssetService:CreateDataModelContentAsync(Content.fromObject(mesh))
	mesh:Destroy()
	assert(result == Enum.CreateContentResult.Success, tostring(result))
	return opaque, center, #group.faces
end

function Desenho:montar(limb, name, key)
	local triangles = 0
	for i, group in self.ordem do
		local ink = group.ink
		local id = key .. "/" .. i
		local mesh, center, count = content(group)
		local p = AssetService:CreateMeshPartAsync(mesh, { CollisionFidelity = Enum.CollisionFidelity.Box })
		p.Name = name or ink[3] or "Peca"
		p.Color, p.Material, p.Transparency = ink[1], ink[2] or Enum.Material.SmoothPlastic, ink[4] or 0
		p.CanCollide, p.CanTouch, p.CanQuery, p.Massless, p.Anchored = false, false, false, true, false
		p.CastShadow = p.Material ~= Enum.Material.Neon and p.Transparency < 0.3 and p.Size.Magnitude > 0.9
		p:SetAttribute("Malha", id)
		if name then
			p:SetAttribute("Parte", ink[3])
		end
		p.CFrame, p.Parent = limb.CFrame * CFrame.new(center), if name then limb.Parent else limb
		local weld = Instance.new(if ink[5] then "Motor6D" elseif ink[3] == "Pedra" then "Weld" else "WeldConstraint")
		if ink[5] then
			weld.C0, weld.C1 = ink[5], CFrame.new(-center) * ink[5]
		elseif ink[3] == "Pedra" then
			weld.C0 = CFrame.new(center)
		end
		weld.Part0, weld.Part1 = limb, p
		weld.Parent = p
		triangles += count
	end
	return triangles
end

-- A malha se perdeu (lugar salvo e reaberto)? Le uma delas de volta: o tamanho fica salvo mesmo sem ela.
function Malhas.falta(container)
	for _, p in container:GetDescendants() do
		if p:IsA("MeshPart") and p:GetAttribute("Malha") then
			local ok, mesh = pcall(AssetService.CreateEditableMeshAsync, AssetService, p.MeshContent)
			local lost = not ok or #mesh:GetFaces() == 0
			if ok then
				mesh:Destroy()
			end
			return lost
		end
	end
	return true
end

return Malhas
