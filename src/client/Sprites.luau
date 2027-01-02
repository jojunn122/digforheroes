-- КАРТИНКИ В ЭФФЕКТАХ: анимированные частицы (листы 4x4 кадра) и плоские картинки на земле.
-- Номера лежат в Shared/Textures. Если Sprites.ready() == false, вызывающий рисует по-старому.
local Debris = game:GetService("Debris")

return function(part, tween, kit, Drop)
	local Sprites = {}
	local Textures = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Textures)
	local WHITE = Color3.new(1, 1, 1)
	-- листы 4x4 кадра: три старых и все *_sheet. Остальное одна картинка
	local SHEET = { flame = true, burst = true, smoke = true }
	local function animated(name)
		return SHEET[name] or string.find(name, "_sheet$") ~= nil
	end

	Sprites.ready = Textures.ready

	-- частицы с картинкой. o: size, life, speed, up, color, tr, rate, loop (кадры по кругу), tilt, spin, glow, lit, z, flat (вылет диском)
	function Sprites.emitter(parent, name, o)
		local e = Instance.new("ParticleEmitter")
		-- дым: мягкая картинка Roblox. Наш smoke_sheet нарисован шарами, в игре это «пузырьки» (слово владельца, 2026-12-31)
		local soft = name == "smoke"
		e.Texture = soft and kit.PUFF or Textures.id(name) or ""
		if animated(name) and not soft then
			e.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4
			e.FlipbookMode = o.loop and Enum.ParticleFlipbookMode.Loop or Enum.ParticleFlipbookMode.OneShot
			if o.loop then
				e.FlipbookFramerate, e.FlipbookStartRandom = NumberRange.new(18, 24), true
			end
		end
		local s = soft and math.min(10, o.size * 1.3) or o.size
		if o.loop then
			-- язык пламени вырастает из земли и сжимается
			e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, s * 0.35), NumberSequenceKeypoint.new(0.2, s, s * 0.2), NumberSequenceKeypoint.new(0.65, s * 0.9, s * 0.2), NumberSequenceKeypoint.new(1, s * 0.3) })
		else
			e.Size = NumberSequence.new(s * (o.from or 1), s)
		end
		local tr = o.tr or 0
		e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, tr), NumberSequenceKeypoint.new(0.7, tr), NumberSequenceKeypoint.new(1, 1) })
		e.Color = ColorSequence.new(o.color or WHITE)
		e.Lifetime = NumberRange.new(o.life * 0.75, o.life)
		e.Speed = NumberRange.new((o.speed or 0) * 0.4, o.speed or 0)
		e.SpreadAngle = o.loop and Vector2.new(8, 8) or Vector2.new(180, 180)
		e.Rotation = NumberRange.new(-(o.tilt or 0), o.tilt or 0)
		e.RotSpeed = NumberRange.new(-(o.spin or 0), o.spin or 0)
		e.Drag = 2
		e.Acceleration = Vector3.new(0, o.up or 0, 0)
		e.LightEmission, e.LightInfluence, e.ZOffset = o.glow or 0, o.lit or 0, o.z or 0
		if o.flat then
			e.Shape = Enum.ParticleEmitterShape.Disc
		end
		e.Rate = (o.rate or 0) * kit.QUALITY
		e.Enabled = o.rate ~= nil
		e.Parent = parent
		return e
	end
	-- одна вспышка: n частиц вокруг точки, area: размер площадки, откуда они вылетают
	function Sprites.emit(pos, n, name, o)
		if not Textures.live(name) then
			return
		end
		local p = part(o.area or Vector3.one * 0.2, CFrame.new(pos), WHITE, 1)
		Sprites.emitter(p, name, o):Emit(n)
		Debris:AddItem(p, o.life + 0.1)
	end
	-- пламя стоит на земле: низ огня в кадре на 0.36 размера ниже середины
	function Sprites.flame(pos, size, life, o)
		o = o or {}
		o.size, o.life, o.loop, o.glow, o.tilt = size, life, true, o.glow or 0.55, 7
		Sprites.emit(pos + Vector3.new(0, size * 0.36, 0), o.n or 1, "flame", o)
	end

	-- картинка на земле. o: r0, r1 (радиусы), grow (сколько растёт), hold (сколько ждёт), fade, lift (чтобы слои не мерцали), glow
	local free = {}
	local function sheet()
		local p = part(Vector3.new(1, 0.05, 1), CFrame.new(0, 1e4, 0), WHITE, 1)
		local g = Instance.new("SurfaceGui")
		g.Face, g.SizingMode, g.CanvasSize = Enum.NormalId.Top, Enum.SurfaceGuiSizingMode.FixedSize, Vector2.new(512, 512)
		g.LightInfluence = 0
		local i = Instance.new("ImageLabel")
		i.BackgroundTransparency, i.Size = 1, UDim2.fromScale(1, 1)
		i.Parent = g
		g.Parent = p
		return { p = p, g = g, i = i }
	end
	function Sprites.ground(name, pos, o)
		if not Textures.live(name) then
			return
		end
		local d = table.remove(free) or sheet()
		d.i.Image, d.i.ImageTransparency, d.g.Brightness = Textures.id(name) or "", 0, o.glow or 1
		d.p.Size = Vector3.new(o.r0 * 2, 0.05, o.r0 * 2)
		d.p.CFrame = CFrame.new(pos + Vector3.new(0, o.lift or 0.1, 0)) * CFrame.Angles(0, math.random() * math.pi * 2, 0)
		tween(d.p, o.grow, { Size = Vector3.new(o.r1 * 2, 0.05, o.r1 * 2) })
		if Drop then
			Drop.part(d.p, o.hold + o.fade)
		end
		task.delay(o.hold, tween, d.i, o.fade, { ImageTransparency = 1 })
		task.delay(o.hold + o.fade + 0.05, function()
			d.p.CFrame = CFrame.new(0, 1e4, 0)
			if #free < 12 then
				table.insert(free, d)
			else
				d.p:Destroy()
			end
		end)
	end

	return Sprites
end
