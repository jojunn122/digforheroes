local suffix = { "", "K", "M", "B", "T", "Qa", "Qi", "Sx" }
return function(n)
	n = tonumber(n) or 0
	if n < 1000 then
		return tostring(math.floor(n + 0.5))
	end
	local i = math.min(math.floor(math.log10(n) / 3 + 1e-9), #suffix - 1)
	local v = n / 1000 ^ i
	return string.format(v < 10 and "%.2f" or v < 100 and "%.1f" or "%.0f", v) .. suffix[i + 1]
end
