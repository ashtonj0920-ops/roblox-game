--!strict
-- Number formatting: 1234 -> "1.23K", 5600000 -> "5.6M"

local Format = {}

local SUFFIXES = { "", "K", "M", "B", "T", "Qa", "Qi" }

function Format.short(n: number): string
	if n ~= n then
		return "0"
	end
	local negative = n < 0
	n = math.abs(n)
	local index = 1
	while n >= 1000 and index < #SUFFIXES do
		n /= 1000
		index += 1
	end
	local text
	if index == 1 then
		text = tostring(math.floor(n))
	elseif n >= 100 then
		text = string.format("%d", math.floor(n)) .. SUFFIXES[index]
	elseif n >= 10 then
		text = string.format("%.1f", math.floor(n * 10) / 10) .. SUFFIXES[index]
	else
		text = string.format("%.2f", math.floor(n * 100) / 100) .. SUFFIXES[index]
	end
	return (if negative then "-" else "") .. text
end

function Format.cash(n: number): string
	return "$" .. Format.short(n)
end

return Format
