-- КАНЬОН: настоящие стены со слоями породы на всю глубину, дно во тьме. Виден там, где верхние блоки спрятаны. На цельном полу арены стены под полом, там глубину рисует подложка плит.
return function(Fx, Config, env)
	local Canyon = {}
	local Forms, kit = Fx.Forms, Fx.kit
	local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
	local LOW = kit.QUALITY < 1
	local rng = Random.new()
	-- o: F, L, z, q, data, bag, speed
	function Canyon.new(o)
		local F, L, z, bag = o.F, o.L, o.z, o.bag
		local long = o.data.long * z
		local color, mat = kit.stuff(F.Position)
		local rock = color:Lerp(Config.STONE, 0.45)
		mat = mat == Enum.Material.Neon and Enum.Material.Slate or mat
		local K = V(10, 10, 10) * z
		local walls = {}
		local function put(name, cf, s, size)
			table.insert(walls, { name = name, cf = cf, at = s / o.speed, size = size or K })
		end
		local n = math.max(1, math.ceil(math.min(L, o.q.far) / long - 0.08))
		for m = 0, n - 1 do
			local last = m == n - 1 and math.clamp((math.min(L, o.q.far) - m * long) / long, 0.2, 1) or 1 -- последний кусок короче
			for _, side in { "L", "R" } do
				put("wwall" .. side, F * CF(0, 0, -m * long), m * long, V(K.X, K.Y, K.Z * last))
			end
		end
		put("wcap", F, 0)
		put("wcap", F * CF(0, 0, -math.min(L, o.q.far)) * ANG(0, math.pi, 0), L)
		local nextDust = 10
		return function(t, fade)
			for _, w in walls do
				if t > w.at and not w.h then
					w.h = bag:keep(Forms.take(w.name, rock, mat, 0))
					Forms.put(w.h, w.cf, w.size)
				end
				if w.h and fade > 0 then
					Forms.fade(w.h, fade)
				end
			end
			-- из глубины медленно поднимается тяжёлая пыль: каньон ею не закрыт
			while nextDust < math.min(L, o.q.far, (t - 1.15) * o.speed * 0.55) do
				local g = (F * CF(rng:NextNumber(-9, 9) * z, -26 * z, -nextDust)).Position
				Fx.Dust.plume(g, V(rng:NextNumber(-0.25, 0.25), 1, rng:NextNumber(-0.25, 0.25)).Unit, math.ceil(4 * o.q.dust), { size = 10, speed = 26 * z + 6, life = 2.6, spread = 26, color = color:Lerp(Config.WHITE, 0.25), tr = 0.5, grain = false, drag = 1.4, area = V(10 * z, 2, 10 * z), up = 3 })
				nextDust += LOW and 40 or 21
			end
		end
	end
	return Canyon
end
