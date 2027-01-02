-- БЕГУЩАЯ ТРЕЩИНА: тонкая тёмная линия с белым жаром на самом конце. За ней пыль из щели, камешки, боковые разломы. Впереди бежит почти невидимая волна давления.
-- Сами плиты в Plates, каньон в Canyon. Всё по одной формуле: дошла = путь / скорость.
return function(Fx, Config, env)
	local Crack = {}
	local Forms, kit, Swell = Fx.Forms, Fx.kit, env.Swell
	local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
	local NEON, SMOOTH = Enum.Material.Neon, Enum.Material.SmoothPlastic
	local HIDE = CF(0, 1e4, 0)
	local LOW = kit.QUALITY < 1
	local ss = Forms.ss
	local rng = Random.new()
	local PARTS = 6

	-- o: F (место удара, LookVector куда бежит), L, z (размер), speed, q, data (таблица земли), bag, calm
	function Crack.new(o)
		local F, L, z, bag = o.F, o.L, o.z, o.bag
		local long = o.data.long * z
		local list = {}
		for m = 0, math.ceil(L / long) - 1 do
			for i = 1, PARTS do
				local s = (m + (i - 0.5) / PARTS) * long
				if s < math.min(L, o.q.far) then
					table.insert(list, { s = s - long / PARTS / 2, at = F * CF(0, 0, -m * long), i = i })
				end
			end
		end
		local bow = { bag:keep(Forms.take("wbow", Config.ICE, NEON, 1)) }
		local arms = {}
		for i = 1, o.q.arms do
			for side = -1, 1, 2 do
				local s = L * (i - 0.5 + rng:NextNumber(-0.3, 0.3)) / o.q.arms
				table.insert(arms, { s = s, side = side, out = (22 + 22 * rng:NextNumber()) * z, long = rng:NextNumber(15, 55) * math.max(z, 0.75), turn = rng:NextNumber(0.5, 1.15), kind = rng:NextInteger(1, 3) })
			end
		end
		local nextDust, nextJet = 4, 8
		local color, mat = kit.stuff(F.Position)
		local pale = color:Lerp(Config.WHITE, 0.42)
		local stone = color:Lerp(Config.DEEP, 0.9)
		return function(t, fade)
			local head = math.min(L, t * o.speed)
			local K = V(10, 10, 10) * z
			for _, e in list do
				local lt = t - e.s / o.speed
				if lt > 0 then
					if not e.h then
						e.h, e.g = bag:keep(Forms.take("wseam" .. e.i, stone, SMOOTH, 0)), bag:keep(Forms.take("wglow" .. e.i, Config.WHITE, NEON, 0))
						Forms.put(e.h, e.at, K)
						Forms.put(e.g, e.at, K)
					end
					-- плиты разошлись: линия больше не нужна, дальше видна настоящая щель
					local hot = math.exp(-lt * 11)
					Forms.fade(e.g, math.clamp(1 - hot, 0, 1))
					if lt > 0.34 and not e.off then
						e.off = true
						Forms.put(e.h, HIDE, K)
						Forms.put(e.g, HIDE, K)
					end
				end
			end
			-- волна давления: два низких крыла, сквозь них всё видно
			local run = t < L / o.speed + 0.12
			local p = F * CF(0, 0.3, -head)
			Forms.put(bow[1], run and p or HIDE, V(9 + 5 * ss(0, 0.3, t), 11, math.clamp(head / 2.8, 0.5, 15)) * math.max(z, 0.8)) -- крылья не длиннее пройденного: за спину героя не заходят
			Forms.fade(bow[1], run and 0.88 + 0.12 * ss(L / o.speed - 0.05, L / o.speed + 0.12, t) or 1)
			-- боковые разломы
			for _, e in arms do
				local lt = t - e.s / o.speed - 0.16
				if lt > 0 and not e.dead then
					if not e.h then
						local q = (F * CF(e.side * e.out, 0, -e.s)).Position
						local g = env.ground(q + V(0, 3, 0))
						if math.abs(g.Y - F.Y) > 1.2 then
							e.dead = true
							continue
						end
						e.cf = CF(0, 0.05, 0) * CF(g) * F.Rotation * ANG(0, -e.side * e.turn, 0)
						e.h, e.g = bag:keep(Forms.take("qrift" .. e.kind, stone, SMOOTH, 0)), bag:keep(Forms.take("qriftin" .. e.kind, Config.SILVER, NEON, 0))
						e.fall = Fx.Drop.add({ pos = g, move = function(dy) -- блок сломали: трещина уходит вниз вместе с землёй
							e.cf = CF(0, dy, 0) * e.cf
						end })
						bag:undo(function()
							e.fall.dead = true
						end)
						Swell.dust(g, LOW and 1 or 3, 2, 12, 2.2 * z, color)
					end
					local grow = 1 - (1 - math.clamp(lt / 0.45, 0, 1)) ^ 3
					local w = e.long / 10 * (0.55 + 0.45 * grow) * (1 - fade)
					local size = V(w * (0.3 + 0.35 * ss(0.3, 1.2, lt)), 1, e.long / 10 * grow)
					Forms.put(e.h, e.cf, size)
					Forms.put(e.g, e.cf, size)
					Forms.fade(e.g, 1 - 0.8 * math.exp(-lt * 5))
					Forms.fade(e.h, fade)
				end
			end
			-- ПЫЛЬ И КАМНИ по ходу трещины
			while nextDust < head and nextDust < o.q.far do
				local g = (F * CF(rng:NextNumber(-1, 1), 0.4, -nextDust)).Position
				for side = -1, 1, 2 do
					local d = F:VectorToWorldSpace(V(side, 0.28, -0.35)).Unit
					Fx.Dust.plume(g, d, math.ceil(3 * o.q.dust), { size = 6 + 3 * z, speed = 46 * z + 8, life = 1, spread = 16, color = pale, tr = 0.34, grain = not LOW, drag = 3.4 })
				end
				Swell.rocks(g, color, mat, { n = math.ceil(5 * o.q.rocks), r = 1.5 * z, speed = 30, size = 1.1 * z, slab = 0.3, up = { 0.8, 2 }, open = true })
				nextDust += LOW and 22 or 12
			end
			-- из щели между плитами бьёт пыль вверх
			while nextJet < math.min(o.q.far, L, (t - 0.42) * o.speed) do
				local g = (F * CF(rng:NextNumber(-7, 7) * z, -3, -nextJet)).Position
				Fx.Dust.plume(g, F:VectorToWorldSpace(V(rng:NextNumber(-0.3, 0.3), 1, 0)).Unit, math.ceil(4 * o.q.dust), { size = 9, speed = 34 * z + 10, life = 1.5, spread = 12, color = pale, tr = 0.4, grain = false, drag = 2.2 })
				nextJet += LOW and 34 or 19
			end
		end
	end
	return Crack
end
