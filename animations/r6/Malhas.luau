--!native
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
	if self.leve then -- muitos em cena: tubo fino leva menos lados e menos aneis
		local thick = math.max(table.unpack(radii))
		sides = math.min(sides, if thick < 0.03 then 4 elseif thick < 0.06 then 5 elseif thick < 0.11 then 6 elseif thick < 0.16 then 8 else 10)
		each = math.min(each, if thick < 0.06 then 2 else 3)
		path, size = spline(points, each), spline(radii, each)
	end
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
	if self.leve and (detail or 1) <= 1 then
		detail = (detail or 1) * 0.75
	end
	local n, m = math.floor((detail or 1) * 12), math.floor((detail or 1) * 8)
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
		end, side > 0)
	end
end

-- Lamina recortada, com chanfro: `hi` e `lo` sao contornos { f, y, canto }; canto = true quebra a curva ali (dentes, farpas).
-- opts: chanfro (largura do fio), passos, tom = fn(f 0 a 1, v 0 a 1)
local function outline(list)
	local line, run = {}, {}
	for i, q in list do
		table.insert(run, V(q[1], q[2], 0))
		if q[3] or i == #list then
			for k, at in if #run > 1 then spline(run, 8) else run do
				if k > 1 or #line == 0 then
					table.insert(line, at)
				end
			end
			run = { V(q[1], q[2], 0) }
		end
	end
	return line
end
local function height(line, f)
	for i = 2, #line do
		local a, b = line[i - 1], line[i]
		if f <= b.X or i == #line then
			return a.Y + (b.Y - a.Y) * math.clamp((f - a.X) / math.max(b.X - a.X, 1e-4), 0, 1)
		end
	end
	return line[1].Y
end
function Desenho:folha(ink, thick, hi, lo, opts)
	opts = opts or {}
	local from, to = math.max(hi[1][1], lo[1][1]), math.min(hi[#hi][1], lo[#lo][1])
	local cuts = {}
	local steps = opts.passos or 60
	for i = 0, steps do
		cuts[i + 1] = from + (to - from) * i / steps
	end
	for _, list in { hi, lo } do
		for _, q in list do
			if q[3] then
				table.insert(cuts, math.clamp(q[1], from, to))
			end
		end
	end
	table.sort(cuts)
	local top, low, bevel = outline(hi), outline(lo), opts.chanfro or 0.08
	local rows = {}
	for i, f in cuts do
		local a, b = height(low, f), height(top, f)
		local half = math.max(b - a, 0) / 2
		local edge = math.min(bevel, half)
		rows[i] = { f, a, b, edge, thick / 2 * edge / bevel, (f - from) / (to - from) }
	end
	for _, side in { -1, 1 } do -- cada faixa tem pontos proprios: a quina do chanfro fica viva
		for strip = 1, 3 do
			local across = if strip == 2 then 5 else 2
			self:grade(ink, across, #rows - 1, false, function(i, j)
				local r, k = rows[j + 1], i / across
				local y = if strip == 1 then r[2] + r[4] * k elseif strip == 2 then r[2] + r[4] + (r[3] - r[2] - 2 * r[4]) * k else r[3] - r[4] * (1 - k)
				local t = if strip == 1 then r[5] * k elseif strip == 2 then r[5] else r[5] * (1 - k)
				return V(side * t, y, -r[1]), opts.tom and opts.tom(r[6], (y - r[2]) / math.max(r[3] - r[2], 1e-4))
			end, side > 0)
		end
	end
end

-- Um plano so, com pontos proprios: a quina com o vizinho fica viva. `out` = para onde ele olha.
function Desenho:faceta(ink, a, b, c, e, out)
	local normal = (b - a):Cross(c - a)
	if normal.Magnitude < 1e-7 then
		normal = (c - a):Cross(e - a)
	end
	self:grade(ink, 1, 1, false, function(i, j)
		return if j == 0 then (if i == 0 then a else b) else (if i == 0 then e else c)
	end, normal:Dot(out) < 0)
end

-- Contorno fechado { f, y, curva }: curva = true arredonda a passagem por aquele ponto; sem isso, quina.
local function closed(list)
	local first = 1
	for i, q in list do
		if not q[3] then
			first = i
			break
		end
	end
	local out, run = {}, {}
	for k = 0, #list do
		local q = list[(first + k - 1) % #list + 1]
		table.insert(run, V(q[1], q[2], 0))
		if k > 0 and (not q[3] or k == #list) then
			local line = if #run > 2 then spline(run, 6) else run
			for i = 1, #line - 1 do
				table.insert(out, line[i])
			end
			run = { V(q[1], q[2], 0) }
		end
	end
	local area = 0
	for i, a in out do
		local b = out[i % #out + 1]
		area += a.X * b.Y - b.X * a.Y
	end
	if area < 0 then -- sempre no sentido anti-horario
		local back = {}
		for i = #out, 1, -1 do
			table.insert(back, out[i])
		end
		out = back
	end
	return out
end
-- encolhe o contorno em `by`
local function inset(line, by)
	local out = table.create(#line)
	for i, at in line do
		local a, b = at - line[(i - 2) % #line + 1], line[i % #line + 1] - at
		a, b = if a.Magnitude > 1e-6 then a.Unit else b.Unit, if b.Magnitude > 1e-6 then b.Unit else a.Unit
		local n, m = V(-a.Y, a.X, 0), V(-b.Y, b.X, 0)
		local mid = n + m
		mid = if mid.Magnitude > 0.2 then mid.Unit else n
		out[i] = at + mid * by / math.max(mid:Dot(n), 0.35)
	end
	return out
end
-- corta o contorno em triangulos
local function ears(line)
	local left, out = {}, {}
	for i in line do
		left[i] = i
	end
	local function cross(a, b, c)
		return (b.X - a.X) * (c.Y - a.Y) - (b.Y - a.Y) * (c.X - a.X)
	end
	local guard = 0
	while #left > 2 and guard < 60000 do
		local best, score = nil, -1
		for i = 1, #left do
			guard += 1
			local ia, ib, ic = left[(i - 2) % #left + 1], left[i], left[i % #left + 1]
			local a, b, c = line[ia], line[ib], line[ic]
			local size = cross(a, b, c)
			if size > -1e-9 then
				local clean = true
				for _, k in left do
					if k ~= ia and k ~= ib and k ~= ic then
						local p = line[k]
						if cross(a, b, p) > 1e-9 and cross(b, c, p) > 1e-9 and cross(c, a, p) > 1e-9 then
							clean = false
							break
						end
					end
				end
				if clean then
					local long = math.max((a - b).Magnitude, (b - c).Magnitude, (c - a).Magnitude, 1e-5)
					if size / (long * long) > score then -- o triangulo menos fino
						best, score = i, size / (long * long)
					end
				end
			end
		end
		if not best then
			break
		end
		table.insert(out, { left[(best - 2) % #left + 1], left[best], left[best % #left + 1] })
		table.remove(left, best)
	end
	return out
end
-- pontos a mais num contorno, para ele acompanhar uma superficie curva
local function dense(line, step)
	local out = {}
	for i, a in line do
		local b = line[i % #line + 1]
		local n = math.max(1, math.ceil((b - a).Magnitude / step))
		for k = 0, n - 1 do
			table.insert(out, a:Lerp(b, k / n))
		end
	end
	return out
end
-- parte ao meio os triangulos de lado maior que `step`
local function refine(points, cut, step)
	local mids = {}
	for _ = 1, 9 do
		local new, again = {}, false
		for _, f in cut do
			local long, at = 0, 1
			for k = 1, 3 do
				local size = (points[f[k]] - points[f[k % 3 + 1]]).Magnitude
				if size > long then
					long, at = size, k
				end
			end
			if long <= step then
				table.insert(new, f)
			else
				again = true
				local a, b, c = f[at], f[at % 3 + 1], f[(at + 1) % 3 + 1]
				local key = math.min(a, b) * 65536 + math.max(a, b)
				if not mids[key] then
					table.insert(points, (points[a] + points[b]) / 2)
					mids[key] = #points
				end
				table.insert(new, { a, mids[key], c })
				table.insert(new, { mids[key], b, c })
			end
		end
		cut = new
		if not again then
			break
		end
	end
	return cut
end
-- Placa recortada no plano YZ, com quina chanfrada. contour = { { f, y, curva } }, aceita reentrancias.
-- opts: chanfro, fundo (quanto o chanfro desce), encolhe (tira da borda), x (afasta do meio).
-- Com `curva` = fn(u, v, altura) -> ponto, a placa veste uma superficie (armaduras): so o lado de fora, em malha de `passo`.
function Desenho:placa(ink, thick, contour, opts)
	opts = opts or {}
	local line = closed(contour)
	local bend, step = opts.curva, opts.passo or 0.16
	if opts.encolhe then
		line = inset(line, opts.encolhe)
	end
	local bevel, x, half = opts.chanfro or 0.02, opts.x or 0, thick / 2
	local low = half - math.min(opts.fundo or bevel, half)
	local function put(at, h)
		return if bend then bend(at.X, at.Y, h + half) else V(x + h, at.Y, -at.X)
	end
	if bend then
		line = dense(line, step)
	end
	local top = inset(line, bevel)
	local cut = ears(top)
	local rim = #top
	if bend then
		cut = refine(top, cut, step)
	end
	local group = self:grupo(ink)
	for side = if bend then 1 else -1, 1, 2 do
		local base = #group.points
		for i, at in top do
			group.points[base + i], group.tones[base + i] = self.giro * put(at, half * side), 1
		end
		for _, f in cut do -- no plano (f, y) anti-horario olha para +X
			group.faces[#group.faces + 1] = if side > 0 then { base + f[1], base + f[2], base + f[3] } else { base + f[1], base + f[3], base + f[2] }
		end
	end
	for i, a in line do
		local k = i % #line + 1
		local b = line[k]
		if (b - a).Magnitude > 1e-5 then
			local way = (b - a).Unit
			local out, up = V(0, -way.X, -way.Y), V(0.7, 0, 0) -- para fora do contorno
			if bend then
				local mid = (a + b) / 2
				out = (put(mid + V(way.Y, -way.X, 0) * 0.02, 0) - put(mid, 0)) / 0.02
				up = (put(mid, 0.02) - put(mid, 0)) / 0.02 * 0.7
			end
			for side = if bend then 1 else -1, 1, 2 do
				self:faceta(ink, put(a, low * side), put(b, low * side), put(top[k], half * side), put(top[i], half * side), out + up * side)
			end
			if low > 1e-4 or bend then
				self:faceta(ink, put(a, if bend then -half else -low), put(b, if bend then -half else -low), put(b, low), put(a, low), out)
			end
		end
	end
end

-- Tubo de faces planas: cristais e espinhos. points em 3D, um raio por ponto; `turn` gira a secao (em voltas de face).
function Desenho:prisma(ink, points, radii, sides, turn)
	local rows = {}
	local up = V(0.13, 0.31, 0.94)
	for i, at in points do
		local way = (points[math.min(#points, i + 1)] - points[math.max(1, i - 1)]).Unit
		local side = way:Cross(up)
		side = if side.Magnitude < 0.05 then way:Cross(V(0.9, 0.2, 0.3)).Unit else side.Unit
		up = side:Cross(way).Unit
		rows[i] = {}
		for k = 1, sides do
			local a = (k + (turn or 0)) / sides * TAU
			rows[i][k] = at + (side * math.cos(a) + up * math.sin(a)) * math.max(if type(radii) == "table" then radii[i] else radii, 0.0005)
		end
	end
	for i = 1, #rows - 1 do
		local mid = (points[i] + points[i + 1]) / 2
		for k = 1, sides do
			local a, b, c, e = rows[i][k], rows[i][k % sides + 1], rows[i + 1][k % sides + 1], rows[i + 1][k]
			self:faceta(ink, a, b, c, e, (a + b + c + e) / 4 - mid)
		end
	end
end

-- Gume facetado: lista de { f, y, f2, y2 } (fio vivo, e a linha de dentro onde a lamina tem espessura `thick`).
function Desenho:gume(ink, thick, pairs)
	for i = 1, #pairs - 1 do
		local a, b = pairs[i], pairs[i + 1]
		local out = V(0, a[2] + b[2] - a[4] - b[4], a[3] + b[3] - a[1] - b[1])
		out = if out.Magnitude > 1e-6 then out.Unit else V(0, 1, 0)
		for side = -1, 1, 2 do
			self:faceta(ink, V(0, a[2], -a[1]), V(0, b[2], -b[1]), V(side * thick / 2, b[4], -b[3]), V(side * thick / 2, a[4], -a[3]), V(side * 2, 0, 0) + out)
		end
	end
end

-- Lasca: corpo de secao em losango que segue { f, y, meia largura, meia espessura, x }, com a nervura no meio.
function Desenho:lasca(ink, line)
	local rows = {}
	for i, q in line do
		local a, b = line[math.max(1, i - 1)], line[math.min(#line, i + 1)]
		local way = V(0, b[2] - a[2], a[1] - b[1]).Unit
		local n = V(0, -way.Z, way.Y)
		local c = V(q[5] or 0, q[2], -q[1])
		rows[i] = { c + n * q[3], c + V(q[4], 0, 0), c - n * q[3], c - V(q[4], 0, 0), c }
	end
	for i = 1, #rows - 1 do
		local a, b = rows[i], rows[i + 1]
		local mid = (a[5] + b[5]) / 2
		for k = 1, 4 do
			local m = k % 4 + 1
			self:faceta(ink, a[k], a[m], b[m], b[k], (a[k] + a[m] + b[m] + b[k]) / 4 - mid)
		end
	end
end

-- Lamina em arco no plano YZ, em volta de `center`. Angulos em graus: 0 = ponta da arma (-Z), 90 = +Y. `inner` e `outer` sao
-- funcoes de t (0 a 1) que devolvem o raio de dentro e o de fora. opts: chanfro, costas (chanfro de dentro), passos, tom = fn(t, v)
function Desenho:arco(ink, thick, center, from, to, inner, outer, opts)
	opts = opts or {}
	local steps, bevel, back = opts.passos or 60, opts.chanfro or 0.14, opts.costas or 0.04
	local rows = {}
	for j = 0, steps do
		local t = j / steps
		local a, r0, r1 = math.rad(from + (to - from) * t), inner(t), outer(t)
		local wide = math.max(r1 - r0, 0)
		local k = math.min(1, wide / (bevel + back))
		rows[j + 1] = { math.sin(a), math.cos(a), r0, r1, bevel * k, back * k, thick / 2 * k, t }
	end
	for _, side in { -1, 1 } do
		for strip = 1, 3 do
			self:grade(ink, if strip == 2 then 5 else 2, steps, false, function(i, j)
				local r, k = rows[j + 1], i / (if strip == 2 then 5 else 2)
				local low, high = r[3] + r[6], r[4] - r[5]
				local at = if strip == 1 then r[3] + r[6] * k elseif strip == 2 then low + (high - low) * k else high + r[5] * k
				local x = if strip == 1 then r[7] * k elseif strip == 2 then r[7] else r[7] * (1 - k)
				return center + V(side * x, r[1] * at, -r[2] * at), opts.tom and opts.tom(r[8], (at - r[3]) / math.max(r[4] - r[3], 1e-4))
			end, (side < 0) == (from < to))
		end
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

-- Caveira: testa baixa e brava, orbitas inclinadas e fundas, faces chupadas e dentes compridos. Frente em -Z, alto em +Y.
-- o: alma (tinta do olho), detalhe, mandibula (numa dobradica), rachadura
function Malhas.cranio(d, where, size, ink, o)
	o = o or {}
	local old = d.giro
	d.giro = old * where
	local soul = o.alma or { Color3.fromRGB(50, 235, 110), Enum.Material.Neon, "Nucleo" }
	local pit = { Color3.fromRGB(9, 12, 11) }
	local function q(x, y, z)
		return V(x, y, z) * size
	end
	local function near(dir, x, y, z, wide)
		return math.exp(-((dir - V(x, y, z).Unit).Magnitude / wide) ^ 2)
	end
	local function scaled(list)
		for i, r in list do
			list[i] = r * size
		end
		return list
	end
	d:bola(ink, V(0, 0, 0), q(1, 1.12, 1.26), function(dir)
		local k = 1 - 0.2 * near(dir, 0, -0.33, -0.94, 0.12) + 0.07 * near(dir, 0, 0.5, 0.86, 0.5)
		for s = -1, 1, 2 do
			k += 0.1 * near(dir, 0.5 * s, 0.34, -0.8, 0.2) - 0.3 * near(dir, 0.42 * s, -0.02, -0.9, 0.26) - 0.15 * near(dir, s, 0.02, -0.42, 0.3) - 0.24 * near(dir, 0.72 * s, -0.6, -0.5, 0.3)
		end
		local low = math.clamp((-dir.Y - 0.2) / 0.8, 0, 1)
		return V(dir.X * k * (1 - 0.42 * low), math.max(dir.Y * k, -0.78), dir.Z * k * (1 - 0.1 * low)) - dir
	end, o.detalhe or 2, function(dir)
		local dark = 1.1 * near(dir, 0, -0.33, -0.94, 0.12)
		for s = -1, 1, 2 do
			dark += 1.2 * near(dir, 0.42 * s, -0.02, -0.9, 0.24) + 0.5 * near(dir, 0.72 * s, -0.6, -0.5, 0.28) + 0.3 * near(dir, s, 0.02, -0.42, 0.26)
		end
		return math.clamp(1 - dark, 0.05, 1)
	end)
	d:bola(ink, q(0, -0.37, -0.4), q(0.52, 0.3, 0.4), nil, 1)
	for s = -1, 1, 2 do
		d:bola(pit, CFrame.new(q(0.215 * s, -0.025, -0.46)) * CFrame.Angles(0, 0, 0.36 * s), q(0.28, 0.21, 0.17), nil, 1)
		d:bola(pit, CFrame.new(q(0.048 * s, -0.25, -0.575)) * CFrame.Angles(0, 0, 0.22 * s), q(0.075, 0.18, 0.1), nil, 0.75)
		d:bola(soul, CFrame.new(q(0.2 * s, -0.035, -0.54)) * CFrame.Angles(0, 0, 0.36 * s), q(0.12, 0.065, 0.06), nil, 0.75)
		d:bola({ soul[1], Enum.Material.Neon, "Halo", 0.72 }, CFrame.new(q(0.205 * s, -0.03, -0.535)) * CFrame.Angles(0, 0, 0.36 * s), q(0.24, 0.15, 0.13), nil, 0.75)
		-- a alma escapa pelo canto do olho
		d:tubo({ soul[1], Enum.Material.Neon, "Halo", 0.5 }, { q(0.27 * s, 0, -0.56), q(0.4 * s, 0.1, -0.5), q(0.5 * s, 0.27, -0.33), q(0.52 * s, 0.5, -0.1) }, scaled({ 0.03, 0.036, 0.022, 0.002 }), { lados = 7 })
		d:tubo(ink, { q(0.03 * s, 0.06, -0.63), q(0.19 * s, 0.11, -0.63), q(0.4 * s, 0.25, -0.47), q(0.5 * s, 0.2, -0.18) }, scaled({ 0.05, 0.078, 0.062, 0.015 }), { lados = 8 })
		d:tubo(ink, { q(0.15 * s, -0.21, -0.56), q(0.37 * s, -0.2, -0.46), q(0.5 * s, -0.12, -0.2), q(0.48 * s, -0.04, 0.08) }, scaled({ 0.045, 0.078, 0.05, 0.03 }), { lados = 8 })
	end
	local function surface(x, y, z)
		local dir = V(x, y, z).Unit
		return q(dir.X * 0.505, dir.Y * 0.565, dir.Z * 0.635)
	end
	d:tubo(if o.rachadura then soul else pit, { surface(0.12, 0.34, -0.93), surface(0.24, 0.5, -0.82), surface(0.1, 0.68, -0.72), surface(0.3, 0.84, -0.4), surface(0.16, 0.97, -0.1) }, scaled({ 0.006, 0.022, 0.018, 0.022, 0.004 }), { lados = 6, passo = 2 })
	local function tooth(where, tip, thick)
		d:tubo(if o.mandibula and where.Y < tip.Y then o.queixo else ink, { where, where:Lerp(tip, 0.5), tip }, { thick * size, thick * 0.85 * size, 0.006 * size }, { lados = 6, passo = 2 })
	end
	if o.mandibula then
		o.queixo = { ink[1], ink[2], "Mandibula", nil, d.giro * CFrame.new(0, -0.18 * size, 0.06 * size) }
		d:tubo(o.queixo, { q(0.44, -0.14, 0.06), q(0.43, -0.52, 0), q(0.3, -0.8, -0.34), q(0.1, -0.88, -0.56), q(-0.1, -0.88, -0.56), q(-0.3, -0.8, -0.34), q(-0.43, -0.52, 0), q(-0.44, -0.14, 0.06) }, scaled({ 0.045, 0.085, 0.075, 0.105, 0.105, 0.075, 0.085, 0.045 }), { lados = 9 })
	end
	for i = -4, 4 do -- dentes tortos, cada um de um tamanho
		local a, long = i * 0.34, 0.15 + 0.07 * math.sin(i * 2.7 + 1)
		if i ~= 2 then
			tooth(q(math.sin(a) * 0.235, -0.46, -0.4 - math.cos(a) * 0.17), q(math.sin(a) * 0.22 + 0.01 * math.sin(i * 5), -0.48 - long, -0.4 - math.cos(a) * 0.16), 0.036)
		end
		if o.mandibula and i ~= -1 then
			tooth(q(math.sin(a) * 0.235, -0.8, -0.37 - math.cos(a) * 0.17), q(math.sin(a) * 0.24, -0.78 + long * 0.9, -0.38 - math.cos(a) * 0.18), 0.034)
		end
	end
	d.giro = old
end

-- Sombra de contato: escurece cada ponto conforme a area de outras superficies que ele enxerga de perto.
-- As superficies sao somadas em celulas, separadas pela direcao para onde olham.
local CELL, REACH = 0.12, 2
local function shade(groups)
	local cells = {}
	local function key(x, y, z)
		return (x + 512) * 1048576 + (y + 512) * 1024 + z + 512
	end
	local solid = {}
	for _, group in groups do
		if group.ink[2] == Enum.Material.Neon or (group.ink[4] or 0) > 0.2 or group.ink[3] == "Pedra" then
			continue
		end
		local normals = table.create(#group.points, Vector3.zero)
		for _, f in group.faces do
			local a, b, c = group.points[f[1]], group.points[f[2]], group.points[f[3]]
			local area = (b - a):Cross(c - a) / 2
			normals[f[1]] += area
			normals[f[2]] += area
			normals[f[3]] += area
			local at = (a + b + c) / 3
			local k = key(at.X // CELL, at.Y // CELL, at.Z // CELL)
			local big = math.max(math.abs(area.X), math.abs(area.Y), math.abs(area.Z))
			local way = if big == math.abs(area.X) then (if area.X > 0 then 1 else 2) elseif big == math.abs(area.Y) then (if area.Y > 0 then 3 else 4) elseif area.Z > 0 then 5 else 6
			local cell = cells[k] or {}
			cells[k] = cell
			local sum = cell[way]
			local size = area.Magnitude
			if sum then
				sum[1] += area
				sum[2] += at * size
				sum[3] += size
			else
				cell[way] = { area, at * size, size }
			end
		end
		table.insert(solid, { group, normals })
	end
	local far = CELL * (REACH + 0.5)
	for _, pair in solid do
		local group, normals = pair[1], pair[2]
		for i, at in group.points do
			local n = normals[i]
			if n.Magnitude < 1e-9 then
				continue
			end
			n = n.Unit
			local x, y, z, hidden = at.X // CELL, at.Y // CELL, at.Z // CELL, 0
			for dx = -REACH, REACH do
				for dy = -REACH, REACH do
					for dz = -REACH, REACH do
						local cell = cells[key(x + dx, y + dy, z + dz)]
						if cell then
							for _, sum in cell do
								local way = sum[2] / sum[3] - at
								local r = way.Magnitude
								if r > 0.015 and r < far then
									local up, facing = n:Dot(way) / r, -sum[1]:Dot(way) / r
									if up > 0.05 and facing > 0 then
										hidden += up * facing / (math.pi * r * r + 0.012) * (1 - r / far)
									end
								end
							end
						end
					end
				end
			end
			group.tones[i] *= 1 - 0.72 * math.min(1, hidden * 1.6)
		end
	end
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
		colors[i], alphas[i] = if group.cores then group.cores[i] else Color3.new(tone, tone, tone), 1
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

Malhas.conteudo = content

-- Se o desenho tem `cor` (fn(ponto, tom, cor da tinta) -> Color3), a cor vai pintada na malha e a peca fica branca.
function Desenho:colorir()
	if not self.cor then
		return
	end
	for _, group in self.ordem do
		local ink = group.ink
		if ink[2] ~= Enum.Material.Neon then
			group.cores = table.create(#group.points)
			for i, at in group.points do
				group.cores[i] = self.cor(at, group.tones[i], ink[1])
			end
		end
	end
end

function Desenho:montar(limb, name, key)
	local triangles = 0
	shade(self.ordem)
	self:colorir()
	for i, group in self.ordem do
		local ink = group.ink
		local id = key .. "/" .. i
		local mesh, center, count = content(group)
		local p = AssetService:CreateMeshPartAsync(mesh, { CollisionFidelity = Enum.CollisionFidelity.Box })
		p.Name = name or ink[3] or "Peca"
		p.Color, p.Material, p.Transparency = if group.cores then Color3.new(1, 1, 1) else ink[1], ink[2] or Enum.Material.SmoothPlastic, ink[4] or 0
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
