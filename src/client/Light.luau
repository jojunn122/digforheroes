-- ТОЧНЫЙ СВЕТ: линии, нити, ровные кольца, блики и картинки в любой плоскости. Формы (Forms) это вес, а свет это тонкая работа поверх них.
-- line: луч с мягкими краями между двумя точками, можно по дуге. hoop: ровное кольцо или его часть. board: картинка лицом к камере. card: картинка в любой плоскости, видна с двух сторон.
-- Всё отдаёт ручку h, её можно класть в список Forms.act: в конце вернётся в пул сама. Линии и кольца всегда повёрнуты к камере, поэтому не пропадают с ребра.
-- Концы лучей висят на одной невидимой детали в нуле карты: на каждую линию отдельной детали не нужно.
return function(Fx, part, kit)
	local Light = {}
	local Textures = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Textures)
	local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
	local HIDE = CF(0, 1e4, 0)
	local PI, TAU = math.pi, math.pi * 2
	local LOW = kit.QUALITY < 1
	-- ЯРКОСТЬ ЛУЧЕЙ. В игре всё, что ярче 1, выгорает в белое пятно и ещё раздувается свечением экрана, а лучи вдобавок складываются друг с другом.
	-- Поэтому силу сверх 1 берём на восьмую часть, а складываем свет чуть больше чем наполовину: цвет героя остаётся цветом
	local LE = 0.58
	local function tame(b)
		return b <= 1 and b or 1 + (b - 1) * 0.12
	end
	local WHITE = Color3.new(1, 1, 1)
	local TURN = ANG(0, PI / 2, 0) -- lookAt смотрит по -Z, а лучу нужна ось X
	-- вид луча -> картинка. solid без картинки: ровная полоса с резким краем
	local ART = { solid = false, glow = "soft_glow", star = "star_white", void = "void", bolt = "bolt_beam", hit = "speed_lines", ring = "shock_white", swirl = "swirl_arc" }
	local anchor
	local function root()
		if not anchor or not anchor.Parent then
			anchor = part(Vector3.one * 0.05, CF(), WHITE, 1)
		end
		return anchor
	end
	local function along(pos, d)
		return CFrame.lookAt(pos, pos + d, math.abs(d.Unit.Y) > 0.96 and Vector3.zAxis or Vector3.yAxis) * TURN
	end

	---------------------------------------------------------------------------
	-- ЛУЧИ
	local pools = {}
	local function off(b)
		b.Enabled = false
	end
	local function take(kind)
		pools[kind] = pools[kind] or {}
		local art = ART[kind]
		local h = table.remove(pools[kind])
		if h then
			h.bare = art and not (Textures.id(art) and Textures.live(art)) or false
			h.b.Texture = art and not h.bare and Textures.id(art) or ""
			return h
		end
		local id = art and Textures.live(art) and Textures.id(art)
		local r = root()
		local a0, a1, b = Instance.new("Attachment"), Instance.new("Attachment"), Instance.new("Beam")
		a0.Parent, a1.Parent = r, r
		b.Attachment0, b.Attachment1, b.FaceCamera, b.Enabled = a0, a1, true, false
		b.LightEmission, b.LightInfluence, b.Segments = 1, 0, 1
		b.Texture, b.TextureMode, b.TextureLength, b.TextureSpeed = id or "", Enum.TextureMode.Stretch, 1, 0
		b.Parent = r
		-- нет картинки: мягкий луч рисуем узкой полосой, а блик не рисуем совсем
		return { kind = kind, b = b, a0 = a0, a1 = a1, bare = ART[kind] and not id or false }
	end
	local function put(h, p0, p3, w0, w1, color, tr0, tr1, p1, p2)
		local b, d = h.b, p3 - p0
		if d.Magnitude < 0.02 or (tr0 >= 1 and tr1 >= 1) or w0 + w1 < 0.004 then
			off(b)
			return
		end
		local s, e = p1 and p1 - p0 or d, p2 and p3 - p2 or d
		h.a0.CFrame, h.a1.CFrame = along(p0, s), along(p3, e)
		b.CurveSize0, b.CurveSize1 = p1 and s.Magnitude or 0, p2 and e.Magnitude or 0
		local thin = h.bare and 0.3 or 1
		b.Width0, b.Width1 = w0 * thin, w1 * thin
		if h.color ~= color then
			h.color = color
			b.Color = ColorSequence.new(color)
		end
		if h.tr0 ~= tr0 or h.tr1 ~= tr1 then
			h.tr0, h.tr1 = tr0, tr1
			b.Transparency = NumberSequence.new(math.clamp(tr0, 0, 1), math.clamp(tr1, 0, 1))
		end
		b.Enabled = true
	end
	local function back(h)
		if h.gone then
			return
		end
		off(h.b)
		h.b.Brightness, h.b.ZOffset, h.b.LightEmission, h.b.Segments = 1, 0, 1, 1
		table.insert(pools[h.kind], h)
	end

	-- kind: solid | glow | bolt. o: bright (ярче 1 светится сильнее), z (ближе к камере), le (0: краской, 1: светом), n (отрезков в дуге)
	function Light.line(kind, o)
		o = o or {}
		local h = take(kind or "glow")
		h.b.Brightness, h.b.ZOffset, h.b.LightEmission, h.b.Segments = tame(o.bright or 1), o.z or 0, (o.le or 1) * LE, o.n or 1
		h.give = back
		return h
	end
	-- w0, w1: ширина на концах. tr0, tr1: прозрачность на концах. p1, p2: куда тянет дугу (управляющие точки)
	function Light.put(h, a, b, w0, w1, color, tr0, tr1, p1, p2)
		put(h, a, b, w0, w1 or w0, color or WHITE, tr0 or 0, tr1 or tr0 or 0, p1, p2)
	end
	function Light.off(h)
		if h.list then
			for _, q in h.list do
				off(q.b)
			end
		else
			off(h.b)
		end
	end

	-- БЛИК лицом к камере. kind: star | glow | void | ring | hit | swirl. wide: во сколько раз шире, чем выше
	function Light.board(kind, o)
		local h = Light.line(kind, o)
		h.face = true
		return h
	end
	function Light.show(h, pos, size, color, tr, turn, wide)
		local cam = workspace.CurrentCamera
		if h.bare or not cam then
			off(h.b)
			return
		end
		local c = cam.CFrame
		local a = turn or 0
		-- луч идёт по ширине картинки, поэтому «вправо» на экране
		local d = (c.RightVector * math.cos(a) + c.UpVector * math.sin(a)) * size * 0.5 * (wide or 1)
		put(h, pos - d, pos + d, size, size, color or WHITE, tr or 0, tr or 0)
	end

	-- КОЛЬЦО в плоскости XZ у cf. arc: какая часть нарисована, 0..1
	local PARTS = 4
	function Light.hoop(kind, o)
		o = o or {}
		o.n = o.n or (LOW and 7 or 14)
		local h = { list = {} }
		for i = 1, PARTS do
			h.list[i] = Light.line(kind or "solid", o)
		end
		h.give = function()
			for _, q in h.list do
				back(q)
			end
		end
		return h
	end
	function Light.putHoop(h, cf, r, w, color, tr, arc)
		local step = TAU * math.clamp(arc or 1, 0, 1) / PARTS
		local pull = 4 / 3 * math.tan(step / 4) * r
		for i, q in h.list do
			local a, b = (i - 1) * step, i * step
			local pa, pb = V(math.cos(a), 0, math.sin(a)), V(math.cos(b), 0, math.sin(b))
			local ta, tb = V(-pa.Z, 0, pa.X), V(-pb.Z, 0, pb.X)
			if step < 0.01 or r < 0.02 then
				off(q.b)
			else
				put(q, cf * (pa * r), cf * (pb * r), w, w, color, tr or 0, tr or 0, cf * (pa * r + ta * pull), cf * (pb * r - tb * pull))
			end
		end
	end

	---------------------------------------------------------------------------
	-- КАРТИНКА В ЛЮБОЙ ПЛОСКОСТИ (мазок клинка, ударная волна, трещины). Лежит в плоскости XY у cf, верх картинки это +Y
	local cards = {}
	local PX = 512
	function Light.card(name)
		local id = Textures.live(name) and Textures.id(name) or nil
		local h = table.remove(cards)
		if not h then
			local p = part(V(1, 1, 0.05), HIDE, WHITE, 1)
			h = { p = p, faces = {} }
			for i, f in { Enum.NormalId.Front, Enum.NormalId.Back } do
				local g, m = Instance.new("SurfaceGui"), Instance.new("ImageLabel")
				g.Face, g.SizingMode, g.CanvasSize, g.LightInfluence = f, Enum.SurfaceGuiSizingMode.FixedSize, Vector2.new(PX, PX), 0
				m.BackgroundTransparency, m.Size = 1, UDim2.fromScale(1, 1)
				m.Parent = g
				g.Parent = p
				h.faces[i] = { g = g, m = m }
			end
		end
		h.gone = nil
		local size = Textures.size and Textures.size[name] or 1024
		for i, f in h.faces do
			f.m.Image, f.m.ImageTransparency = id or "", 1
			-- с изнанки картинку зеркалим: дуга в мире остаётся одной и той же
			f.m.ImageRectOffset, f.m.ImageRectSize = i == 1 and Vector2.new(size, 0) or Vector2.zero, i == 1 and Vector2.new(-size, size) or Vector2.zero
		end
		h.bare = not id
		h.give = function()
			if h.gone then
				return
			end
			h.gone = true
			h.p.CFrame = HIDE
			for _, f in h.faces do
				f.m.ImageTransparency = 1
			end
			if #cards < 24 then
				table.insert(cards, h)
			else
				h.p:Destroy()
			end
		end
		return h
	end
	function Light.putCard(h, cf, w, tall, color, tr, bright)
		if h.bare then
			return
		end
		h.p.Size, h.p.CFrame = V(math.max(0.05, w), math.max(0.05, tall), 0.05), cf
		for _, f in h.faces do
			f.m.ImageColor3, f.m.ImageTransparency, f.g.Brightness = color or WHITE, tr or 0, tame(bright or 1)
		end
	end
	-- cf для картинки, лежащей на земле
	Light.FLAT = ANG(-PI / 2, 0, 0)

	---------------------------------------------------------------------------
	-- ГОТОВЫЕ ВСПЫШКИ
	-- звезда удара: тонкие лучи, белая середина и длинный блик в сторону. pos: место или функция
	function Light.flare(pos, size, color, life, o)
		o = o or {}
		local star, glow, long = Light.board("star", { bright = 2, z = 1.5 }), Light.board("glow", { bright = 1.4, z = 1 }), not LOW and Light.board("glow", { bright = 2, z = 1.6 }) or nil
		Fx.Forms.act(life, { star, glow, long }, function(_, k)
			local p = pos
			if typeof(pos) == "function" then -- «and pos() or pos» отдавало саму функцию, когда места уже нет
				p = pos()
			end
			if not p then
				return true
			end
			-- вспыхнула за кадр, схлопнулась в нитку
			local s = size * (1 - k) ^ 1.6 * (k < 0.12 and 0.75 or 1)
			Light.show(star, p, s, WHITE, 0, (o.turn or 0) + k * 0.25)
			Light.show(glow, p, s * 1.6, color, 0.45 + 0.55 * k)
			if long then
				Light.show(long, p, size * 0.13 * (1 - k), WHITE, k * k, 0, 16 * (0.5 + 0.5 * k) * (o.long or 1))
			end
		end, o.wait)
	end
	-- тонкое кольцо по плоскости cf: вылетело и истончилось. le = 0: краска вместо света, fade: прозрачность с самого начала. base: таблица с p (едет вниз вместе с землёй)
	function Light.ripple(cf, r0, r1, w, color, life, o)
		o = o or {}
		local h = Light.hoop("solid", { bright = o.bright or 1.6, n = o.n, le = o.le, z = o.z })
		Fx.Forms.act(life, { h }, function(_, k)
			local q = 1 - (1 - k) ^ 3
			Light.putHoop(h, typeof(cf) == "function" and cf() or cf, r0 + (r1 - r0) * q, w * (1 - k) ^ 1.3, color, math.max(o.fade or 0, k * k * 0.6))
		end, o.wait)
	end

	return Light
end
