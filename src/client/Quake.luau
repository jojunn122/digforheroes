-- СКИЛЛЫ HODREK: раздача по своим файлам.
-- seismic: папка Seismic (кулак, сфера, взрыв, три волны земли), splitter: папка Splitter (бисенто в землю, трещина, плиты, каньон), maelstrom: Twister.luau (торнадо от бисенто, сейчас ни у кого), tremor: Deep.luau (три удара ногой),
-- tsunami: Leviathan.luau (ульта, две волны с двух сторон), её катсцена в QuakeScene. Землю всем двигает Swell.luau, трещины в Rift.luau.
-- Общие помощники берём из Tide (lib): пул деталей, список действий. На телефоне частей вдвое меньше.
return function(Fx, part, lib)
	local Quake = {}
	local kit = Fx.kit
	local V, CF = Vector3.new, CFrame.new
	local casts = {}
	-- где сейчас кулак. side: "L" или "R"
	local function fist(rig, side)
		local p, arm = rig.frames[side == "L" and "gripL" or "gripR"], rig.frames["fore" .. side] or rig.frames["arm" .. side]
		-- модель ещё не посчитала кулаки: берём конец руки
		return (p or (arm * CF(0, -1.5 * rig.scale, 0)).Position) - arm.UpVector * 0.25 * rig.scale
	end
	local Swell = require(script.Parent.Swell)(Fx, kit, lib, part) -- земля ходит волнами
	local Rift = require(script.Parent.Rift)(Fx, kit, lib, Swell) -- трещины в воздухе и в камне
	Fx.Swell = Swell -- ходящую землю берут и Tolm (Toll), и Tazo (Havoc)
	Fx.Rift = Rift -- разбитый воздух нужен и появлению Hodrek (IntroActs)
	local MODS = {
		seismic = require(script.Parent.Seismic)(Fx, kit, lib, Swell),
		splitter = require(script.Parent.Splitter)(Fx, kit, lib, Swell),
		maelstrom = require(script.Parent.Twister)(Fx, kit, lib, Swell, Rift),
		tremor = require(script.Parent.Deep)(Fx, kit, lib, Swell, Rift),
		tsunami = require(script.Parent.Leviathan)(Fx, kit, lib, Swell, Rift, fist),
	}
	Fx.Seismic = MODS.seismic
	Fx.Splitter = MODS.splitter
	Quake.lev = MODS.tsunami -- живая вода: её собирают заранее (QuakeScene)

	-- ЗАМАХ
	function Quake.swing(rig, kind, shapes, wind, heroId, focus, lite)
		local stand = rig.frames.root
		if not stand then
			return
		end
		local s = shapes[1]
		local dir = lib.flatDir(s.d or stand.LookVector)
		local c = { rig = rig, t0 = os.clock(), dir = dir, feet = lib.ground(stand.Position + V(0, 1, 0)), k = math.clamp(rig.scale, 1, 2.2) }
		casts[shapes] = c
		rig.aim, rig.aimT = nil, 0
		rig.strikeY = s.d and s.d.Y or 0
		local pitch
		if kind == "seismic" then -- куда наклонить удар: в арене линия ровная, а из прыжка цель внизу
			if V(s.d.X, 0, s.d.Z).Magnitude < 0.12 then
				dir = lib.flatDir(stand.LookVector)
				c.dir = dir
			end
			local to = s.a + s.d * (s.far or 20) - (stand.Position + V(0, 3 * rig.scale, 0))
			pitch = to.Magnitude > 1 and to.Unit.Y or s.d.Y
		end
		rig:dance(kind, wind, dir, pitch)
		MODS[kind].ready(c, shapes, wind, heroId, focus, lite)
	end
	function Quake.burst(shapes, kind, heroId, focus)
		local c = casts[shapes]
		casts[shapes] = nil
		if MODS[kind].burst then
			MODS[kind].burst(shapes, c, heroId, focus)
		end
	end
	function Quake.step()
		for shapes, c in casts do
			if os.clock() - c.t0 > 8 then
				casts[shapes] = nil
			end
		end
	end
	return Quake
end
