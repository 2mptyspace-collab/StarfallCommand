-- Server-only pure-Luau cryptographic password hashing (RFC/FIPS SHA-256, HMAC-SHA256, PBKDF2-HMAC-SHA256)
-- Packaged strictly under ServerScriptService; never replicate to clients.

local PasswordCrypto = {}

PasswordCrypto.DEFAULT_ITERATIONS = 1000
PasswordCrypto.MIN_ITERATIONS = 100
PasswordCrypto.MAX_ITERATIONS = 50000

local band = bit32.band
local bor = bit32.bor
local bxor = bit32.bxor
local bnot = bit32.bnot
local rshift = bit32.rshift
local lshift = bit32.lshift
local rrotate = bit32.rrotate

-- FIPS 180-4 SHA-256 round constants
local K = table.freeze({
	0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5, 0x3956c25b, 0x59f111f1, 0x923f82a4, 0xab1c5ed5,
	0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3, 0x72be5d74, 0x80deb1fe, 0x9bdc06a7, 0xc19bf174,
	0xe49b69c1, 0xefbe4786, 0x0fc19dc6, 0x240ca1cc, 0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da,
	0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7, 0xc6e00bf3, 0xd5a79147, 0x06ca6351, 0x14292967,
	0x27b70a85, 0x2e1b2138, 0x4d2c6dfc, 0x53380d13, 0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85,
	0xa2bfe8a1, 0xa81a664b, 0xc24b8b70, 0xc76c51a3, 0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070,
	0x19a4c116, 0x1e376c08, 0x2748774c, 0x34b0bcb5, 0x391c0cb3, 0x4ed8aa4a, 0x5b9cca4f, 0x682e6ff3,
	0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208, 0x90befffa, 0xa4506ceb, 0xbef9a3f7, 0xc67178f2,
})

local function uint32ToBytes(n: number): (number, number, number, number)
	return band(rshift(n, 24), 0xFF),
		band(rshift(n, 16), 0xFF),
		band(rshift(n, 8), 0xFF),
		band(n, 0xFF)
end

local function rawToHex(raw: string): string
	local parts = table.create(#raw)
	for i = 1, #raw do
		parts[i] = string.format("%02x", string.byte(raw, i))
	end
	return table.concat(parts)
end

local function sha256Words(message: string): (number, number, number, number, number, number, number, number)
	local msgLen = #message
	local bitLen = msgLen * 8
	local padZeroCount = (55 - msgLen) % 64
	local highBits = math.floor(bitLen / 4294967296)
	local lowBits = bitLen % 4294967296
	local hb1, hb2, hb3, hb4 = uint32ToBytes(highBits)
	local lb1, lb2, lb3, lb4 = uint32ToBytes(lowBits)

	local padded = message
		.. string.char(0x80)
		.. string.rep(string.char(0), padZeroCount)
		.. string.char(hb1, hb2, hb3, hb4, lb1, lb2, lb3, lb4)

	-- FIPS 180-4 SHA-256 initial hash values
	local h0 = 0x6a09e667
	local h1 = 0xbb67ae85
	local h2 = 0x3c6ef372
	local h3 = 0xa54ff53a
	local h4 = 0x510e527f
	local h5 = 0x9b05688c
	local h6 = 0x1f83d9ab
	local h7 = 0x5be0cd19

	local w = table.create(64, 0)
	local paddedLen = #padded

	for offset = 1, paddedLen, 64 do
		for i = 1, 16 do
			local j = offset + (i - 1) * 4
			local b1, b2, b3, b4 = string.byte(padded, j, j + 3)
			w[i] = bor(lshift(b1, 24), lshift(b2, 16), lshift(b3, 8), b4)
		end
		for i = 17, 64 do
			local w15 = w[i - 15]
			local w2 = w[i - 2]
			local s0 = bxor(rrotate(w15, 7), rrotate(w15, 18), rshift(w15, 3))
			local s1 = bxor(rrotate(w2, 17), rrotate(w2, 19), rshift(w2, 10))
			w[i] = band(w[i - 16] + s0 + w[i - 7] + s1, 0xFFFFFFFF)
		end

		local a, b, c, d, e, f, g, h = h0, h1, h2, h3, h4, h5, h6, h7
		for i = 1, 64 do
			local S1 = bxor(rrotate(e, 6), rrotate(e, 11), rrotate(e, 25))
			local ch = bxor(band(e, f), band(bnot(e), g))
			local temp1 = band(h + S1 + ch + K[i] + w[i], 0xFFFFFFFF)
			local S0 = bxor(rrotate(a, 2), rrotate(a, 13), rrotate(a, 22))
			local maj = bxor(band(a, b), band(a, c), band(b, c))
			local temp2 = band(S0 + maj, 0xFFFFFFFF)

			h = g
			g = f
			f = e
			e = band(d + temp1, 0xFFFFFFFF)
			d = c
			c = b
			b = a
			a = band(temp1 + temp2, 0xFFFFFFFF)
		end

		h0 = band(h0 + a, 0xFFFFFFFF)
		h1 = band(h1 + b, 0xFFFFFFFF)
		h2 = band(h2 + c, 0xFFFFFFFF)
		h3 = band(h3 + d, 0xFFFFFFFF)
		h4 = band(h4 + e, 0xFFFFFFFF)
		h5 = band(h5 + f, 0xFFFFFFFF)
		h6 = band(h6 + g, 0xFFFFFFFF)
		h7 = band(h7 + h, 0xFFFFFFFF)
	end

	return h0, h1, h2, h3, h4, h5, h6, h7
end

function PasswordCrypto.sha256Raw(message: string): string
	if type(message) ~= "string" then
		error("PasswordCrypto.sha256Raw expects a string message")
	end
	local h0, h1, h2, h3, h4, h5, h6, h7 = sha256Words(message)
	local b0a, b0b, b0c, b0d = uint32ToBytes(h0)
	local b1a, b1b, b1c, b1d = uint32ToBytes(h1)
	local b2a, b2b, b2c, b2d = uint32ToBytes(h2)
	local b3a, b3b, b3c, b3d = uint32ToBytes(h3)
	local b4a, b4b, b4c, b4d = uint32ToBytes(h4)
	local b5a, b5b, b5c, b5d = uint32ToBytes(h5)
	local b6a, b6b, b6c, b6d = uint32ToBytes(h6)
	local b7a, b7b, b7c, b7d = uint32ToBytes(h7)
	return string.char(
		b0a, b0b, b0c, b0d,
		b1a, b1b, b1c, b1d,
		b2a, b2b, b2c, b2d,
		b3a, b3b, b3c, b3d,
		b4a, b4b, b4c, b4d,
		b5a, b5b, b5c, b5d,
		b6a, b6b, b6c, b6d,
		b7a, b7b, b7c, b7d
	)
end

function PasswordCrypto.sha256Hex(message: string): string
	if type(message) ~= "string" then
		error("PasswordCrypto.sha256Hex expects a string message")
	end
	local h0, h1, h2, h3, h4, h5, h6, h7 = sha256Words(message)
	return string.format("%08x%08x%08x%08x%08x%08x%08x%08x", h0, h1, h2, h3, h4, h5, h6, h7)
end

local function buildHmacPads(key: string): (string, string)
	local normalized = key
	if #normalized > 64 then
		normalized = PasswordCrypto.sha256Raw(normalized)
	end
	if #normalized < 64 then
		normalized = normalized .. string.rep(string.char(0), 64 - #normalized)
	end
	local oBytes = table.create(64)
	local iBytes = table.create(64)
	for i = 1, 64 do
		local kb = string.byte(normalized, i)
		oBytes[i] = string.char(bxor(kb, 0x5c))
		iBytes[i] = string.char(bxor(kb, 0x36))
	end
	return table.concat(oBytes), table.concat(iBytes)
end

local function hmacSha256WithPads(oPad: string, iPad: string, message: string): string
	return PasswordCrypto.sha256Raw(oPad .. PasswordCrypto.sha256Raw(iPad .. message))
end

function PasswordCrypto.hmacSha256Raw(key: string, message: string): string
	if type(key) ~= "string" or type(message) ~= "string" then
		error("PasswordCrypto.hmacSha256Raw expects string key and message")
	end
	local oPad, iPad = buildHmacPads(key)
	return hmacSha256WithPads(oPad, iPad, message)
end

function PasswordCrypto.hmacSha256Hex(key: string, message: string): string
	return rawToHex(PasswordCrypto.hmacSha256Raw(key, message))
end

function PasswordCrypto.constantTimeEqual(a: any, b: any): boolean
	if type(a) ~= "string" or type(b) ~= "string" then
		return false
	end
	local lenA = #a
	local lenB = #b
	local diff = bxor(lenA, lenB)
	local maxLen = if lenA > lenB then lenA else lenB
	for i = 1, maxLen do
		local byteA = if i <= lenA then string.byte(a, i) else 0
		local byteB = if i <= lenB then string.byte(b, i) else 0
		diff = bor(diff, bxor(byteA, byteB))
	end
	return diff == 0
end

-- PBKDF2-HMAC-SHA256 (RFC 2898), single 32-byte derived key block formatted as 64 lowercase hex chars.
function PasswordCrypto.hashPassword(password: string, salt: string, iterations: number?): string
	if type(password) ~= "string" or type(salt) ~= "string" then
		error("PasswordCrypto.hashPassword expects string password and salt")
	end
	local count = math.clamp(
		math.floor(tonumber(iterations) or PasswordCrypto.DEFAULT_ITERATIONS),
		PasswordCrypto.MIN_ITERATIONS,
		PasswordCrypto.MAX_ITERATIONS
	)
	local oPad, iPad = buildHmacPads(password)
	local u = hmacSha256WithPads(oPad, iPad, salt .. string.char(0, 0, 0, 1))
	local acc = {string.byte(u, 1, 32)}
	for _ = 2, count do
		u = hmacSha256WithPads(oPad, iPad, u)
		for j = 1, 32 do
			acc[j] = bxor(acc[j], string.byte(u, j))
		end
	end
	local hex = table.create(32)
	for j = 1, 32 do
		hex[j] = string.format("%02x", acc[j])
	end
	return table.concat(hex)
end

function PasswordCrypto.verifyPassword(password: any, salt: any, expectedHash: any, iterations: number?): boolean
	if type(password) ~= "string" or type(salt) ~= "string" or type(expectedHash) ~= "string" then
		return false
	end
	if salt == "" or expectedHash == "" then
		return false
	end
	local derived = PasswordCrypto.hashPassword(password, salt, iterations)
	return PasswordCrypto.constantTimeEqual(derived, expectedHash)
end

return table.freeze(PasswordCrypto)
