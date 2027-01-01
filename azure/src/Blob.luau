--!native
-- ДАННЫЕ СЦЕНЫ. В папке Data лежат куски base64 (StringValue не длиннее 200 000 знаков). Здесь они снова становятся одним буфером.
-- Внутри: имя куска -> место и длина. Куски пишет tools/pack.py, руками не правятся.
local HttpService = game:GetService("HttpService")
local Blob = { list = {} }

local CODE = buffer.create(256)
for i = 0, 63 do
	buffer.writeu8(CODE, string.byte("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/", i + 1), i)
end
local function plain(text)
	local src = buffer.fromstring(text)
	local n = buffer.len(src)
	local pad = string.sub(text, -2) == "==" and 2 or string.sub(text, -1) == "=" and 1 or 0
	local size = n // 4 * 3 - pad
	local out, at = buffer.create(size + 3), 0
	for i = 0, n - 4, 4 do
		local w = buffer.readu8(CODE, buffer.readu8(src, i)) * 262144 + buffer.readu8(CODE, buffer.readu8(src, i + 1)) * 4096 + buffer.readu8(CODE, buffer.readu8(src, i + 2)) * 64 + buffer.readu8(CODE, buffer.readu8(src, i + 3))
		buffer.writeu8(out, at, w // 65536)
		buffer.writeu8(out, at + 1, w // 256 % 256)
		buffer.writeu8(out, at + 2, w % 256)
		at += 3
	end
	return out, size
end
local function decode(text)
	local ok, got = pcall(function()
		return game:GetService("EncodingService"):Base64Decode(buffer.fromstring(text))
	end)
	if ok and got then
		return got, buffer.len(got)
	end
	return plain(text)
end

function Blob.load(folder, breathe)
	local parts = folder:GetChildren()
	table.sort(parts, function(a, c)
		return a.Name < c.Name
	end)
	local all, at = nil, 0
	for _, v in parts do
		local got, size = decode(v.Value)
		if not all then
			all = buffer.create(8 + buffer.readu32(got, 0) + buffer.readu32(got, 4))
		end
		buffer.copy(all, at, got, 0, size)
		at += size
		breathe()
	end
	local head = buffer.readu32(all, 0)
	Blob.data, Blob.base = all, 8 + head
	Blob.list = HttpService:JSONDecode(buffer.readstring(all, 8, head))
end
-- где лежит кусок
function Blob.at(name)
	local e = Blob.list[name]
	assert(e, "no data: " .. name)
	return Blob.base + e[1], e[2]
end
function Blob.json(name)
	local at, size = Blob.at(name)
	return HttpService:JSONDecode(buffer.readstring(Blob.data, at, size))
end
return Blob
