-- Os conjuntos completos, com elmo. Aqui ficam as ferramentas de desenho; cada conjunto e um modulo filho deste:
-- Sombra (negra e roxa), Alvorada (branca e dourada, de dragao), Rubra (penacho e capa) e Ordem (cruzes e capuz).
-- O elmo e a capa sao itens separados: quem quer mostrar o rosto usa so a armadura.
-- ModelosArmaduras carrega este modulo e monta as pecas. Destino: ServerStorage

local Fabric = Enum.Material.Fabric
local V, C = Vector3.new, CFrame.new
local PI, TAU = math.pi, math.pi * 2
local sin, cos, abs, max, min = math.sin, math.cos, math.abs, math.max, math.min

return function(T)
	-- superficie do elmo. rows = { y, meia largura, frente, tras }, de baixo para cima; u da a volta (0 = nariz), v e a altura.
	-- bico = quilha no meio do rosto
	function T.cuia(rows, power, bico)
		power = power or 2.6
		return function(u, v, h)
			local i = 1
			while i < #rows - 1 and v > rows[i + 1][1] do
				i += 1
			end
			local p, q = rows[i], rows[i + 1]
			local t = math.clamp((v - p[1]) / (q[1] - p[1]), 0, 1)
			local w, f, b = p[2] + (q[2] - p[2]) * t, p[3] + (q[3] - p[3]) * t, p[4] + (q[4] - p[4]) * t
			local a = u / 0.66
			local s, c = sin(a), cos(a)
			local k = 1 / (abs(s) ^ power + abs(c) ^ power) ^ (1 / power)
			local deep = (if c > 0 then f else b) + (if c > 0 then (bico or 0) * max(0, 1 - abs(a) * 2.4) else 0)
			return V(-s * k * (w + h), v, -c * k * (deep + h))
		end
	end
	-- o casco inteiro daquela superficie, fechado em cima e embaixo
	function T.concha(d, ink, rows, power, bico, tom)
		local at = T.cuia(rows, power, bico)
		local low, high = rows[1][1], rows[#rows][1]
		d:grade(ink, 28, 18, true, function(i, j)
			local t = math.clamp((j - 1) / 16, 0, 1)
			local v = low + (high - low) * t
			return if j == 0 or j == 18 then V(0, v, 0) else at(i / 28 * TAU * 0.66, v, 0), if tom then tom(t) else 1
		end)
		return at
	end
	-- placa reta virada para a frente de `at` (contorno: x para a direita de quem olha, y para cima), com debrum
	function T.chapa(d, ink, trim, thick, contour, at, o)
		o = o or {}
		local old = d.giro
		d.giro = old * at * CFrame.Angles(0, PI / 2, 0)
		if trim then
			d:placa(trim, thick * 0.6, contour, { encolhe = -(o.debrum or 0.03), chanfro = 0.012 })
		end
		d:placa(ink, thick, contour, { chanfro = o.chanfro or 0.03 })
		d.giro = old
	end
	-- blindagem de faces planas. rows = linhas de pontos { x, y, z } do meio (x = 0) ate a borda, espelhadas dos dois lados; frente em -Z.
	-- trim contorna a placa com um friso de aco. o: fio (grossura do friso), miolo (z para onde ela fecha), nervura (friso no meio), so (1 ou -1 = um lado)
	function T.faces(d, ink, trim, rows, o)
		o = o or {}
		local list = {}
		for i, row in rows do
			list[i] = {}
			for k, q in row do
				list[i][k] = V(q[1], q[2], q[3])
			end
		end
		local heart = V(0, (list[1][1].Y + list[#list][1].Y) / 2, o.miolo or 0.3)
		local flip = V(-1, 1, 1)
		for i = 1, #list - 1 do
			local a, b = list[i], list[i + 1]
			for k = 1, #a - 1 do
				local out = (a[k] + a[k + 1] + b[k] + b[k + 1]) / 4 - heart
				out = V(out.X + 0.2, out.Y * 0.4, out.Z)
				for s = if o.so then o.so else -1, if o.so then o.so else 1, 2 do
					local m = if s > 0 then Vector3.one else flip
					d:faceta(ink, a[k] * m, a[k + 1] * m, b[k + 1] * m, b[k] * m, out * m)
					local back = V(0, 0, 0.03)
					d:faceta(ink, a[k] * m + back, a[k + 1] * m + back, b[k + 1] * m + back, b[k] * m + back, -out * m)
				end
			end
		end
		if trim then
			local r = o.fio or 0.045
			local function rail(points)
				for s = if o.so then o.so else -1, if o.so then o.so else 1, 2 do
					local line = {}
					for k, p in points do
						if #line == 0 or (p - points[k - 1]).Magnitude > 0.02 then
							table.insert(line, p * (if s > 0 then Vector3.one else flip))
						end
					end
					if #line > 1 then
						d:prisma(trim, line, r, 4, 0.5)
					end
				end
			end
			rail(list[1])
			rail(list[#list])
			local edge, ridge = {}, {}
			for i, row in list do
				edge[i], ridge[i] = row[#row], row[1]
			end
			rail(edge)
			if o.nervura then
				d:prisma(trim, ridge, r * 0.8, 4, 0.5)
			end
		end
	end
	-- pluma: folha de faces planas com nervura, de `a` ate a ponta `b`, olhando para `n`; por tras dela, a borda na cor `trim`.
	-- o: dobra (vetor que entorta o meio), alto (nervura), barriga (onde e mais larga), raiz (largura na base), borda
	function T.pluma(d, ink, trim, a, b, n, wide, o)
		o = o or {}
		local side = (b - a):Cross(n).Unit
		n = side:Cross(b - a).Unit
		local bend, belly = (a + b) / 2 + (o.dobra or Vector3.zero), o.barriga or 0.3
		local function draw(tint, grow, high, sink, back)
			local tip = b + (b - bend).Unit * grow * 2.2
			local rows = {}
			for i, q in { { 0, o.raiz or 0.55 }, { belly, 1 }, { 0.5 + belly / 2, 0.66 }, { 1, 0 } } do
				local t = q[1]
				local c = a * (1 - t) ^ 2 + bend * (2 * t * (1 - t)) + tip * t ^ 2 - n * sink
				local w = if i == 4 then 0 else wide * q[2] + grow
				rows[i] = { c - side * w, c + n * high * (if i == 4 then 0 elseif i == 1 then 0.8 else 1), c + side * w, c - n * back }
			end
			for i = 1, 3 do
				local p, q = rows[i], rows[i + 1]
				d:faceta(tint, p[1], p[2], q[2], q[1], n * 2 - side)
				d:faceta(tint, p[2], p[3], q[3], q[2], n * 2 + side)
				d:faceta(tint, p[1], p[4], q[4], q[1], -n * 2 - side)
				d:faceta(tint, p[4], p[3], q[3], q[4], -n * 2 + side)
			end
		end
		local high = o.alto or wide * 0.34
		if trim then
			draw(trim, o.borda or 0.026, high * 0.72, 0.012, 0.005)
		end
		draw(ink, 0, high, 0, 0.05)
	end
	-- escama: pluma deitada numa superficie, de (u, v) descendo `long` e andando `du`
	function T.escama(d, ink, trim, surface, u, v, du, long, wide, o)
		o = o or {}
		local a, b = surface(u, v, o.base or 0.02), surface(u + du, v - long, o.sobe or 0.07)
		T.pluma(d, ink, trim, a, b, surface(u + du / 2, v - long / 2, 0.1) - surface(u + du / 2, v - long / 2, 0), wide, o)
	end
	-- fios de luz ou de ouro desenhados sobre um pano de T.saia: lines = { { u, v }, ... }
	function T.veios(d, ink, at, hinge, seed, lines, r)
		for _, line in lines do
			local points, fat = {}, {}
			for i, q in line do
				points[i] = at(q[1], q[2], 0.018)
				fat[i] = (r or 0.016) * (if i == #line then 0.15 else 1)
			end
			d:prisma({ ink[1], ink[2], "Pano", nil, hinge, seed }, points, fat, 4)
		end
	end
	-- pano reto com corte proprio, preso em cima por uma dobradica. corte(u) = quanto a barra sobe (+) ou desce (-)
	function T.faixa(d, color, x0, x1, top, base, z, seed, o)
		o = o or {}
		local mid = (x0 + x1) / 2
		local ink = { color, o.material or Fabric, "Pano", o.vidro, C(mid, top, z), seed }
		d:pano(ink, o.u or 6, o.v or 11, function(u, v)
			local x = x0 + (x1 - x0) * u
			local rag = if o.corte then o.corte(u) else 0
			local fold = sin(u * PI * (o.dobras or 2) + seed) * (o.dobra or 0.05) * (0.3 + v)
			return V(mid + (x - mid) * (1 + (o.abre or 0.1) * v), top + (base + rag - top) * v, z + (o.sai or 0.2) * v ^ 1.4 + fold + (o.lombo or 0) * sin(min(1, v * 7) * PI / 2)), (0.7 + 0.3 * cos(u * PI * (o.dobras or 2) + seed) ^ 2) * (1 - 0.25 * v)
		end, 0.05)
	end
	-- pano que abraca o quadril: do angulo a0 ao a1 (graus; 0 = frente, 90 = o lado de s, 180 = costas), de `top` ate base(u).
	-- o: abre (quanto sai embaixo), dobra, forro (cor de dentro), barra (tinta do friso), fio, material
	function T.saia(d, color, s, a0, a1, top, base, seed, o)
		o = o or {}
		local wide, deep = o.largo or 1.13, o.fundo or 0.68
		local function at(u, v, h)
			local a = math.rad(a0 + (a1 - a0) * u)
			local k = 1 / (abs(sin(a)) ^ 3.4 + abs(cos(a)) ^ 3.4) ^ (1 / 3.4)
			local y = top + (base(u) - top) * v
			local grow = (o.abre or 0.3) * (top - y) ^ 1.25 * 0.5 + (h or 0) + sin(u * PI * (o.dobras or 3) + seed) * (o.dobra or 0.05) * v
			return V(s * sin(a) * (k * wide + grow), y, -cos(a) * (k * deep + grow))
		end
		local hinge = C(at(0.5, 0, 0))
		local n, m = o.u or 9, o.v or 9
		local shade = o.sombra or 0.28
		local function tone(u, v)
			return (1 - shade + shade * cos(u * PI * (o.dobras or 3) + seed) ^ 2) * (1 - 0.8 * shade * v)
		end
		d:pano({ color, o.material or Fabric, "Pano", o.vidro, hinge, seed }, n, m, function(u, v)
			return at(u, v, 0), tone(u, v)
		end, 0.02)
		if o.forro then
			d:pano({ o.forro, Fabric, "Pano", nil, hinge, seed }, n, m, function(u, v)
				return at(u, v, -0.045), tone(u, v)
			end, 0.01)
		end
		if o.barra then
			local line = {}
			for i = 0, 8 do
				line[#line + 1] = at(0, i / 8, 0.01)
			end
			for i = 1, 12 do
				line[#line + 1] = at(i / 12, 1, 0.01)
			end
			if o.volta then
				for i = 7, 0, -1 do
					line[#line + 1] = at(1, i / 8, 0.01)
				end
			end
			d:prisma({ o.barra[1], o.barra[2], "Pano", nil, hinge, seed }, line, o.fio or 0.04, 4, 0.5)
		end
		return at, hinge
	end
	-- gema em losango, deitada em `at` e virada para `out`, com moldura
	function T.gema(d, gem, frame, at, size, out)
		out = out or V(0, 0, -1)
		local x = out:Cross(V(0, 1, 0)).Unit
		local y = x:Cross(out).Unit * 1.3
		for _, q in { { frame, size * 1.6, 0.03, 0.06 }, { gem, size, 0.05, 0.05 + size * 0.7 } } do
			local ring = {}
			for i, w in { x, y, -x, -y } do
				ring[i] = at + w * q[2] + out * q[3]
			end
			for i = 1, 4 do
				local a, b, peak = ring[i], ring[i % 4 + 1], at + out * q[4]
				d:faceta(q[1], a, b, peak, peak, out)
				d:faceta(q[1], a - out * 0.08, b - out * 0.08, b, a, (a + b) / 2 - at)
			end
		end
	end
	function T.ponta(size) -- barra em bico
		return function(u)
			return size * abs(2 * u - 1)
		end
	end
	function T.sobre(surface, h0)
		return function(u, v, h)
			return surface(u, v, h + h0)
		end
	end

	local M = { NOMES = {} }
	for _, name in { "Sombra", "Alvorada", "Rubra", "Ordem", "Vespera", "Forja", "Mare", "Espinheiro", "Tempestade" } do
		local module = script:FindFirstChild(name)
		if module then
			for _, piece in require(module)(T) do
				table.insert(M.NOMES, piece[1])
				M[piece[1]] = piece[2]
			end
		end
	end
	return M
end
