-- СВЕТ МИРА: один хозяин солнца, теней, дымки, свечения и яркости экрана. Раньше свет ставился один раз на мир и не знал, где игрок:
-- глубоко в шахте солнце било сквозь далёкую поверхность, а дымка светилась как небо, поэтому чем ниже копаешь, тем хуже было видно.
-- place: где мы (мир или данж). step: каждый кадр, depth: на сколько стадов игрок ниже поверхности. night: затемнение вокруг сильного удара (Cine).
-- Под землёй солнца нет, свет ровный и одинаковый на любой глубине и в любом мире, оттенок остаётся от мира.
local Lighting = game:GetService("Lighting")

return function(Fx)
	local Day = { dark = 0, cave = 0 }
	local WHITE = Color3.new(1, 1, 1)
	local EVEN = 0.64 -- яркость ровного света под землёй: видно всё, но не слепит
	local HALL = 0.6 -- то же в зале данжа: там светлые стены
	-- Наверху тени и солнце складываются. Вместе они не должны давать больше единицы: иначе песок, пена и белые стены выгорают прямо при входе в игру
	local TOP, SUN = 0.5, 1.4
	local FROM, FULL = 3, 20 -- с какой глубины свет начинает меняться и где он уже пещерный (в стадах)
	Day.SQUINT = -0.45 -- насколько прикрываем яркость экрана, когда рядом бьют в полную силу
	Day.BLOOM = { 0.22, 16, 2 } -- Intensity, Size, Threshold. Порог около 2: светится только неон, а не всё белое
	local place -- { clock, sun, ambient, haze, density, cave = { sun, ambient, haze, density } }
	local base -- что сейчас без ночи: { sun, ambient, outdoor, color, decay, haze, density }
	local tint
	local air, bloom
	local ready = false

	local function lum(c)
		return 0.3 * c.R + 0.59 * c.G + 0.11 * c.B
	end
	-- тот же оттенок, но заданной яркости. pale: сколько цвета убрать
	function Day.level(c, want, pale)
		c = c:Lerp(WHITE, pale or 0)
		local k = want / math.max(0.02, lum(c))
		return Color3.new(math.min(1, c.R * k), math.min(1, c.G * k), math.min(1, c.B * k))
	end

	-- в месте могли остаться чужие эффекты из шаблона Studio (второй Bloom, SunRays, отражения неба): они складываются с нашими в белый экран
	local function claim()
		if ready then
			return
		end
		ready = true
		for _, e in Lighting:GetChildren() do
			if e:IsA("PostEffect") and not e.Name:find("^Cine") then
				e.Enabled = false
			end
		end
		Lighting.EnvironmentDiffuseScale, Lighting.EnvironmentSpecularScale, Lighting.ExposureCompensation = 0, 0, 0
		-- солнце на небе по умолчанию огромное и бьёт в глаза, когда камера смотрит вверх
		local sky = Lighting:FindFirstChildOfClass("Sky") or Instance.new("Sky")
		sky.SunAngularSize, sky.Parent = 8, Lighting
		air = Lighting:FindFirstChildOfClass("Atmosphere") or Instance.new("Atmosphere")
		air.Glare, air.Haze, air.Offset, air.Parent = 0, 0, 0, Lighting
		bloom = Instance.new("BloomEffect")
		bloom.Name = "Glow"
		bloom.Intensity, bloom.Size, bloom.Threshold, bloom.Parent = Day.BLOOM[1], Day.BLOOM[2], Day.BLOOM[3], Lighting
	end

	local held = false
	-- свет целиком ставит чужая сцена (src/quake, Storm): сами ничего не трогаем, пока она идёт
	function Day.hold(on)
		held = on
	end
	local function apply()
		if not base or held then
			return
		end
		local f = Day.dark
		if f > 0 then
			local deep = tint:Lerp(Color3.fromHex("7A62C8"), 0.16)
			Lighting.Brightness = base.sun * (1 - 0.9 * f)
			Lighting.Ambient, Lighting.OutdoorAmbient = base.ambient:Lerp(deep, 0.9 * f), base.outdoor:Lerp(deep, 0.9 * f)
			if base.air then
				base.air.Color, base.air.Decay, base.air.Haze = base.color:Lerp(tint, f), base.decay:Lerp(tint, f), base.haze + (10 - base.haze) * f
			end
		else
			Lighting.Brightness, Lighting.Ambient, Lighting.OutdoorAmbient = base.sun, base.ambient, base.outdoor
			if base.air then
				base.air.Color, base.air.Decay, base.air.Haze = base.color, base.decay, base.haze
			end
		end
	end
	-- ночь вокруг удара: темнеют солнце, тени и небо, а неон и лучи горят как горели. f: 0..1
	function Day.night(f, color)
		if f <= 0 and Day.dark == 0 then
			return
		end
		if not base then
			local a = Lighting:FindFirstChildOfClass("Atmosphere")
			base = { sun = Lighting.Brightness, ambient = Lighting.Ambient, outdoor = Lighting.OutdoorAmbient, air = a, color = a and a.Color, decay = a and a.Decay, haze = a and a.Haze }
		end
		Day.dark, tint = f, color or tint
		apply()
		if f <= 0 and not place then
			base = nil
		end
	end

	-- мир: { clock, ambient, haze, density } из Worlds. Мировой босс даёт своё небо: ещё sun (сила солнца) и thick (насколько густо дымка закрашивает небо)
	-- moon = 0: луны Roblox нет, у мира своя (Scenery)
	function Day.world(sky)
		claim()
		Lighting:FindFirstChildOfClass("Sky").MoonAngularSize = sky.moon or 11
		local even = Day.level(sky.ambient, EVEN, 0.35)
		local sun = sky.sun or SUN
		-- чем слабее солнце, тем светлее могут быть тени: вместе они не больше того же предела (0.38: сколько даёт солнце на 1 яркости)
		local top = Day.level(sky.ambient, math.min(TOP + 0.38 * (SUN - sun), lum(sky.ambient)))
		place = {
			clock = sky.clock, sun = sun, ambient = top, haze = sky.haze, density = sky.density, thick = sky.thick,
			cave = { sun = 0, ambient = even, haze = Day.level(sky.haze, 0.16), density = 0.16 },
		}
	end
	function Day.arena(color)
		claim()
		place = { clock = 0, sun = 0.7, ambient = Day.level(color, HALL, 0.72), haze = Day.level(color, 0.1), density = 0.14 }
	end

	-- свет отдельной сцены (Red Reckoning): { clock, sun, ambient, diffuse, specular, bloom = { сила, размер, порог } }. nil: вернуть, как было
	local look, kept, own
	function Day.stage(o)
		if o and not look then
			kept = { Lighting.ClockTime, Lighting.Brightness, Lighting.Ambient, Lighting.OutdoorAmbient, Lighting.EnvironmentDiffuseScale, Lighting.EnvironmentSpecularScale, Lighting.ExposureCompensation, Lighting.GeographicLatitude }
			own = Instance.new("BloomEffect")
			own.Name, own.Parent = "CineStage", Lighting
		end
		if o then
			Lighting.ClockTime, Lighting.Brightness, Lighting.Ambient, Lighting.OutdoorAmbient = o.clock, o.sun, o.ambient, o.ambient
			Lighting.EnvironmentDiffuseScale, Lighting.EnvironmentSpecularScale, Lighting.ExposureCompensation, Lighting.GeographicLatitude = o.diffuse, o.specular, 0, 0
			own.Intensity, own.Size, own.Threshold = o.bloom[1], o.bloom[2], o.bloom[3]
		elseif look then
			Lighting.ClockTime, Lighting.Brightness, Lighting.Ambient, Lighting.OutdoorAmbient, Lighting.EnvironmentDiffuseScale, Lighting.EnvironmentSpecularScale, Lighting.ExposureCompensation, Lighting.GeographicLatitude = table.unpack(kept)
			own:Destroy()
		end
		look = o
		if bloom then
			bloom.Enabled = o == nil
		end
	end

	-- lamp: фонарь игрока. glow: насколько сейчас ярко от ударов (Fx.glow)
	function Day.step(depth, lamp, glow)
		if not place or look or held then
			return
		end
		local c = place.cave
		local k = c and math.clamp((depth - FROM) / (FULL - FROM), 0, 1) or 0
		k = k * k * (3 - 2 * k)
		Day.cave = c and k or 1
		local q = c or place
		base = base or { haze = 0 }
		base.air = air
		base.sun = place.sun + (q.sun - place.sun) * k
		base.ambient = place.ambient:Lerp(q.ambient, k)
		base.outdoor = base.ambient
		base.color = place.haze:Lerp(q.haze, k)
		base.haze = (place.thick or 0) * (1 - k)
		base.decay = base.color
		if Lighting.ClockTime ~= place.clock then
			Lighting.ClockTime = place.clock
		end
		local scene = Fx.Scene and Fx.Scene.active
		if not scene then
			-- в катсцене тумана нет: его убирает Scene
			air.Density = place.density + (q.density - place.density) * k
		end
		if lamp then
			-- наверху фонарь почти не нужен, под землёй он только подчёркивает форму: основной свет ровный
			lamp.Brightness = 0.15 + 0.85 * Day.cave
		end
		-- чем ярче удар, тем сильнее прикрываем «зрачок»: вспышка видна, а экран не выгорает
		bloom.Intensity, bloom.Size, bloom.Threshold = Day.BLOOM[1] + 0.08 * glow, Day.BLOOM[2] + 4 * glow, Day.BLOOM[3]
		Lighting.ExposureCompensation = Day.SQUINT * glow
		-- катсцена ставит свою яркость сама
		if not scene then
			apply()
		end
	end

	return Day
end
