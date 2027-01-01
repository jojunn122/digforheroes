-- Ленты из src/Core.luau в файлы для Blender: lune run tools/fx.luau папка. Берёт fx.json и camera.json ({t, x, y, z} в осях Roblox), пишет fx/00000.bin.
local fs, process, serde, luau = require("@lune/fs"), require("@lune/process"), require("@lune/serde"), require("@lune/luau")
local dir = process.args[1]
local Core = luau.load(luau.compile(fs.readFile("src/Core.luau"), { optimizationLevel = 2 }), { codegenEnabled = true, debugName = "Core" })()
local D = serde.decode("json", fs.readFile(dir .. "/fx.json"))
local V = function(p) return vector.create(p[1], p[2], p[3]) end
local data = { rate = 240, hit = V(D.hit), ball = V(D.ball), boom = V(D.boom), R = D.R, cracks = D.cracks }
for k, list in D.tracks do
	local o = table.create(#list)
	for i, p in list do o[i] = V(p) end
	data[k] = o
end
for _, c in data.cracks do
	for i, p in c.pts do c.pts[i] = V(p) end
end
Core.bind(data, D.T)
Core.dense = tonumber(process.env.DENSE or "") or 1
local order = { "core", "cyan", "blue", "deep", "dark", "void", "glow", "air", "beam", "spark", "ember" }
local N, peak, slow = Core.N, {}, 0
if not fs.isDir(dir .. "/fx") then fs.writeDir(dir .. "/fx") end
for _, cam in serde.decode("json", fs.readFile(dir .. "/" .. (process.args[2] or "camera.json"))) do
	local t, eye = cam[1], vector.create(cam[2], cam[3], cam[4])
	local bags = {}
	for _, n in order do bags[n] = {} end
	local began = os.clock()
	Core.frame(t, eye, function(batch, p, w)
		local b, cap = bags[batch], Core.Paint[batch]
		local n, push = cap[5] or N, cap[3]
		if #b >= cap[2] * n * 6 then return end
		local side = vector.create(0, 1, 0)
		for k = 1, n do
			local q = p[k]
			local d = vector.cross(p[math.min(k + 1, n)] - p[math.max(k - 1, 1)], eye - q)
			local m = vector.magnitude(d)
			if m > 1e-6 then side = d / m end
			q += vector.normalize(eye - q) * push
			local a, c = q - side * w[k], q + side * w[k]
			local o = #b
			b[o + 1], b[o + 2], b[o + 3], b[o + 4], b[o + 5], b[o + 6] = a.x, a.y, a.z, c.x, c.y, c.z
		end
	end, function(batch, a, c)
		local b = bags[batch]
		if #b >= Core.Paint[batch][2] * N * 6 then return end
		for k = 1, N do
			local o = #b
			b[o + 1], b[o + 2], b[o + 3], b[o + 4], b[o + 5], b[o + 6] = a[k].x, a[k].y, a[k].z, c[k].x, c[k].y, c[k].z
		end
	end)
	slow = math.max(slow, os.clock() - began)
	local total = 0
	for _, n in order do total += #bags[n] end
	local buf, at = buffer.create(#order * 4 + total * 4), 0
	for _, n in order do
		local per = (Core.Paint[n][5] or N) * 6
		buffer.writeu32(buf, at, #bags[n] // per)
		peak[n] = math.max(peak[n] or 0, #bags[n] // per)
		at += 4
	end
	for _, n in order do
		for _, x in bags[n] do
			buffer.writef32(buf, at, x == x and x or 0)
			at += 4
		end
	end
	fs.writeFile(string.format("%s/fx/%05d.bin", dir, math.round(t * 240) + 1), buf)
end
local line = ""
for _, n in order do line ..= string.format("%s %d/%d  ", n, peak[n] or 0, Core.Paint[n][2]) end
print("лент на пике:", line, string.format("самый тяжёлый кадр %.1f мс", slow * 1000))
