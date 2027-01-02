-- НАСТОЯЩАЯ ПЫЛЬ для больших ударов (слово владельца, 2026-12-31: круглые клубы у босса «пузырьки», вместо них пылюка).
-- Мягкая: много прозрачных слоёв дыма, которые растут и тают, поверх мелкие песчинки. Наш лист smoke_sheet сюда не годится: он сам нарисован шарами. Мелкая пыль: Forms.puff.
-- ring: удар поднял кольцо, column: столб вверх, plume: струя туда, куда сказали, roll: волна катится по земле, veil: пелена висит. Частица у Roblox не больше 10 стадов,
-- поэтому большое облако собрано из многих.
local Debris = game:GetService("Debris")

return function(Fx, part)
	local Dust = {}
	local kit, Forms, Light = Fx.kit, Fx.Forms, Fx.Light
	local LOW = kit.QUALITY < 1
	local V, CF, ANG, TAU = Vector3.new, CFrame.new, CFrame.Angles, math.pi * 2
	local WHITE, ss = Color3.new(1, 1, 1), Forms.ss
	local rng = Random.new()
	local MAX = 10

	-- пыль того же цвета, что земля, чуть светлее. ink: подмешать свой (красный жар)
	local function color(pos, o)
		local c = (o and o.color) or kit.stuff(pos):Lerp(WHITE, 0.12)
		return o and o.ink and c:Lerp(o.ink, o.mix or 0.25) or c
	end
	local function seq(a, b, c, d)
		return NumberSequence.new({ NumberSequenceKeypoint.new(0, a), NumberSequenceKeypoint.new(0.08, b), NumberSequenceKeypoint.new(0.55, c), NumberSequenceKeypoint.new(1, d) })
	end
	-- струя из точки: dir куда, n: густота. o: size, life, speed, spread (градусы), up, tr, area, color, ink, drag, grain = false (без песчинок), glow: светится сама (огонь), 0..1
	function Dust.plume(pos, dir, n, o)
		o = o or {}
		local c = color(pos, o)
		local up = math.abs(dir.Y) > 0.98 and Vector3.xAxis or Vector3.yAxis
		-- частицы летят вдоль верха детали
		local at = CFrame.lookAt(pos, pos + dir, up) * ANG(-math.pi / 2, 0, 0)
		local life, size = o.life or 1.7, math.min(o.glow and 18 or MAX, o.size or 8)
		local p = part(o.area or Vector3.one * 0.4, at, WHITE, 1)
		local tr = o.tr or 0.32
		-- два слоя: плотный тёмный низ и светлая дымка, которая живёт дольше
		for i = 1, LOW and 1 or 2 do
			local e = kit.emitter(p, { texture = kit.PUFF, color = c, size = size, life = life, speed = o.speed or 30, up = o.up or 2.5 })
			local shade = i == 1 and c:Lerp(Color3.new(), 0.4) or c:Lerp(Color3.new(), 0.08)
			e.Color = ColorSequence.new(shade, c)
			e.Size = seq(size * 0.25, size * 0.62, size * 0.85, size)
			e.Transparency = seq(1, i == 1 and tr or tr + 0.12, tr + 0.24, 1)
			e.Lifetime = NumberRange.new(life * 0.55, life * (i == 1 and 0.85 or 1.15))
			e.Speed = NumberRange.new((o.speed or 30) * 0.25, (o.speed or 30) * (i == 1 and 0.8 or 1.1))
			e.LightEmission, e.LightInfluence, e.Drag = 0, 0.7, o.drag or 3
			if o.glow then -- огненный клуб: рождается белым, остывает до своего цвета
				e.LightEmission, e.LightInfluence = o.glow, 0
				e.Color = ColorSequence.new(c:Lerp(WHITE, i == 1 and 0.3 or 0.75), c)
			end
			e.RotSpeed = NumberRange.new(-28, 28)
			e.SpreadAngle = Vector2.new(o.spread or 22, o.spread or 22)
			e:Emit(LOW and math.ceil(n * 0.8) or math.ceil(n * 1.1))
		end
		if o.grain ~= false then
			-- песчинки: мелкие, быстрые, падают
			local e = kit.emitter(p, { texture = kit.PUFF, color = c, size = 0.7, life = life * 0.6, speed = (o.speed or 30) * 1.7, up = -46 })
			e.Color = ColorSequence.new(c:Lerp(Color3.new(), 0.45))
			e.Size, e.Transparency = NumberSequence.new(0.75, 0.35), seq(0, 0, 0.1, 1)
			e.LightEmission, e.LightInfluence, e.Drag = 0, 0.7, 1.2
			e.SpreadAngle = Vector2.new((o.spread or 22) * 1.5, (o.spread or 22) * 1.5)
			e:Emit(LOW and 1 or math.ceil(n * 1.2))
		end
		Debris:AddItem(p, life * 1.15 + 0.1)
	end
	-- пелена: висит над местом и медленно плывёт
	function Dust.veil(pos, r, n, life, o)
		o = o or {}
		Dust.plume(pos, Vector3.yAxis, n, { size = 10, speed = 5, life = life, spread = 70, area = V(r * 1.6, 2, r * 1.6), color = o.color, ink = o.ink, mix = o.mix, tr = o.tr or 0.55, up = 1.2, grain = false })
	end
	-- ВОЛНА катится по полу от r0 до r1: плотный вал пыли, под ним мягкая тень. high: высота вала
	function Dust.roll(pos, r0, r1, high, life, wait, o)
		local c = color(pos, o)
		local soft, turn = Light.card("smoke_ring"), rng:NextNumber(0, TAU)
		Forms.act(life, { soft }, function(_, k)
			local r = r0 + (r1 - r0) * (1 - (1 - k) ^ 1.8)
			Light.putCard(soft, CF(pos + V(0, 0.8 + k, 0)) * ANG(0, turn, 0) * Light.FLAT, r * 2.7, r * 2.7, c, 0.15 + 0.85 * ss(0.4, 1, k), 0.9)
		end, wait)
		local own = LOW and 9 or math.clamp(math.floor(r1 * 0.45), 12, 24)
		Forms.act(1e9, {}, function(t)
			if t < (wait or 0) then
				return nil
			end
			for i = 1, own do
				local g = i / own * TAU + turn
				local d = V(math.cos(g), 0, math.sin(g))
				for q = 0, LOW and 0 or 1 do
					Dust.plume(pos + d * (r0 + 1 + q * 3) + V(0, 1.5 + q * high * 0.3, 0), (d + V(0, 0.05 + 0.16 * q, 0)).Unit, 3, { size = 6 + high * 0.4, speed = (r1 - r0) / life * (1.5 - 0.35 * q), life = life + 0.5, spread = 7, drag = 1.5, up = 1.5, color = c, tr = 0.25, grain = i % 3 == 0 and q == 0 })
				end
			end
			return true
		end)
	end
	-- КОЛЬЦО: удар поднял пыль во все стороны и вверх. r: радиус удара, k: сила
	function Dust.ring(pos, r, k, o)
		k = k or 1
		local n, c = LOW and 7 or 16, color(pos, o)
		for i = 1, n do
			local g = i / n * TAU + rng:NextNumber(-0.2, 0.2)
			local d = V(math.cos(g), 0, math.sin(g))
			-- нижний слой стелется, верхний встаёт стеной
			Dust.plume(pos + d * r * 0.55 + V(0, 1.6, 0), (d + V(0, 0.2, 0)).Unit, math.ceil(4 * k), { size = 9, speed = r * 2.8 * k, life = 2, spread = 16, color = c, area = V(r * 0.3, 0.4, r * 0.3) })
			if i % 2 == 0 then
				Dust.plume(pos + d * r * 0.4 + V(0, 2, 0), (d * 0.7 + V(0, 1, 0)).Unit, math.ceil(4 * k), { size = 10, speed = r * 2.6 * k, life = 2.6, spread = 15, color = c, tr = 0.36 })
			end
		end
		Dust.veil(pos + V(0, 3, 0), r, LOW and 4 or 12, 3.4, { color = c })
	end
	-- СТОЛБ пыли вверх
	function Dust.column(pos, high, k, o)
		local c = color(pos, o)
		for i = 0, 2 do
			Dust.plume(pos + V(0, 1 + i * 2, 0), Vector3.yAxis, math.ceil(9 * k), { size = 10, speed = high * (1.1 + 0.7 * i), life = 2.1 + 0.3 * i, spread = 9 + 6 * i, color = c:Lerp(Color3.new(), 0.08 * (2 - i)), up = -7, area = V(5, 1, 5), tr = 0.22 })
		end
	end
	return Dust
end
