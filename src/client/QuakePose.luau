-- ПОЗЫ ИЗ КАТСЦЕНЫ УЛЬТЫ HODREK на его собственных суставах: те же ключи (src/quake/CasterAnim), но у него короче ноги, шире плечи и руки длиннее, чем у скина Roblox.
-- Одни и те же в самой сцене (QuakeScene) и в ударе на делянке (Leviathan). pose(J, origin, t, out_): J суставы Rig, origin точка между ступнями и куда лицом, t секунда сцены.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
local rad = math.rad
local B = require(Shared.HodrekMesh).build
-- два звена, l1 и l2: где локоть (колено) и куда дотянулись. pole: куда смотрит сгиб
local function reach(a, b, l1, l2, pole)
	local d = b - a
	local m = math.clamp(d.Magnitude, math.abs(l1 - l2) + 0.05, (l1 + l2) * 0.998)
	local dir = d.Unit
	local along = (m * m + l1 * l1 - l2 * l2) / (2 * m)
	local side = pole - dir * pole:Dot(dir)
	side = side.Magnitude > 0.01 and side.Unit or V(0, 0, 1)
	return a + dir * along + side * math.sqrt(math.max(0, l1 * l1 - along * along)), a + dir * m
end
-- кость: верх в a, вниз (-Y) к b, лицом к front
local function bone(a, b, front)
	local y = (a - b).Unit
	local x = front:Cross(y)
	x = x.Magnitude > 0.01 and x.Unit or V(1, 0, 0)
	return CFrame.fromMatrix(a, x, y, x:Cross(y))
end


return function(rig, Anim)
	local E, s = Anim.Events, rig.scale
	-- от плеча до локтя и от локтя до середины кулака: как в Titan, у скина игрока руки короче
	local upper, palm = rig.bare and 0.82 or B.upper, rig.bare and 0.75 or 1.12
	local L = (B.thigh + B.shin) * s / 1.93 -- во сколько раз нога длиннее той, под которую писали позы
	local A = (upper + palm) * s / 1.57
	local wide = B.shoulderX * s / 1.47
	local hipY = (0.5 + B.thigh + B.shin) * s
	return function(J, origin, t, out_)
		local p = Anim.sample(t)
		-- дрожь растёт вместе с силой и гаснет после удара
		local tense = t < E.DualImpact and math.clamp((t - E.ChargeStart) / 2.6, 0, 1) ^ 2 or 1.6 * math.exp(-(t - E.DualImpact) * 3.2)
		local function n(seed)
			return math.noise(t * 17, seed, 0.5) * 0.055 * tense * s
		end
		local fall = t < E.Stomp and p.lift or 0
		local hip = origin * CF(n(1), hipY + (p.y + math.sin(t * 2.4) * 0.02) * L + fall + n(2), p.z * L) * ANG(rad(p.pitch), rad(p.yaw), n(3) * 0.4)
		local root = hip * CF(0, -2 * s, 0)
		local torso = hip * ANG(rad(p.wx) + n(4) * 0.5, rad(p.wy), n(5) * 0.4) * CF(0, 0.95 * s, 0)
		J.root, J.torso, J.pelvis = root, torso, hip * CF(0, 0.95 * s, 0)
		J.head = torso * CF(0, 1.65 * s, 0) * ANG(rad(p.nx) + n(6) * 0.4, n(7) * 0.4, 0)
		for _, side in { "L", "R" } do
			local x = side == "L" and -1 or 1
			-- нога: ступня стоит, колено наружу
			local top = (root * CF(x * B.hipX * s, 2 * s, 0)).Position
			local out = origin.Rotation * ANG(0, rad(-x * 24), 0)
			local ankle = (origin * CF(x * p.st * L, B.ankle * s + fall + p.tuck * L, -x * p.fz * L)).Position
			local knee, low = reach(top, ankle, B.thigh * s, B.shin * s, origin:VectorToWorldSpace(V(x * 0.85, 0, -0.75)))
			J["leg" .. side], J["shin" .. side] = bone(top, knee, out.LookVector), bone(knee, low, out.LookVector)
			J["foot" .. side] = CF(low) * out * ANG(fall > 0.2 and rad(-22) or 0, 0, 0)
			-- рука: в позах кисть дана от корпуса. Когда руки скрещены, грудь у Hodrek шире и впереди борода: кулаки ставим сами
			local RS, RH, RP = p[side .. "S"], p[side .. "H"], p[side .. "P"]
			local cross = math.clamp(-RS.Z / 0.95, 0, 1)
			cross = cross * cross * (3 - 2 * cross)
			local base = V(x * B.shoulderX, B.shoulderY, B.shoulderZ) * s
			local rest = V(RS.X * wide, B.shoulderY * s + (RS.Y - 0.42) * A, B.shoulderZ * s)
			local goal = (rest + (RH - RS) * A):Lerp(V(-x * 0.42, x > 0 and 0.72 or 0.2, x > 0 and -1.72 or -1.42) * s, cross)
			base += V(-x * 0.16, 0, -0.42) * s * cross
			goal += V(n(8 + x), n(12 + x), n(16 + x))
			local elbow, fist = reach(base, goal, upper * s, palm * s, RP)
			local front = torso:VectorToWorldSpace(-RP)
			elbow, fist, base = torso * elbow, torso * fist, torso * base
			J["arm" .. side], J["fore" .. side] = bone(base, elbow, front), bone(elbow, fist, front)
			J["fist" .. side] = J["fore" .. side] * CF(0, -palm * s, 0)
			out_[side == "L" and "Left" or "Right"] = J["fist" .. side]
		end
	end
end
