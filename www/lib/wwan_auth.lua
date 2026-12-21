-- Shared Session Authentication Module for WG3526 BY NTC Dashboard
local json = require("luci.jsonc")

local M = {}

local SESS_DIR = "/tmp/wwan_sessions"
local DEFAULT_TTL = 43200    -- 12 hours
local REMEMBER_TTL = 604800  -- 7 days

local function read_file(path)
	local f = io.open(path, "r")
	if not f then return nil end
	local s = f:read("*a")
	f:close()
	return s
end

local function write_file(path, content)
	local f = io.open(path, "w")
	if not f then return false end
	f:write(content)
	f:close()
	return true
end

function M.get_cookie_sid()
	local cookie = os.getenv("HTTP_COOKIE") or ""
	local sid = cookie:match("wwan_sid=([0-9a-fA-F]+)")
	if sid and #sid == 64 then
		return sid:lower()
	end
	return nil
end

function M.check_session()
	local sid = M.get_cookie_sid()
	if not sid then return false, nil end
	local path = SESS_DIR .. "/sid_" .. sid
	local raw = read_file(path)
	if not raw then return false, nil end
	local exp_str, user = raw:match("^(%d+)|(.*)$")
	local exp = tonumber(exp_str)
	local now = os.time()
	if not exp or now > exp then
		os.remove(path)
		return false, nil
	end
	return true, (user ~= "" and user or "root"), sid
end

function M.require_auth()
	local ok = M.check_session()
	if ok then return true end
	io.write("Status: 401 Unauthorized\r\n")
	io.write("Content-Type: application/json; charset=utf-8\r\n")
	io.write("Cache-Control: no-cache, no-store, must-revalidate\r\n\r\n")
	io.write(json.stringify({
		ok = false,
		auth_required = true,
		message = "Phiên đăng nhập đã hết hạn, vui lòng đăng nhập lại",
	}, false) .. "\n")
	os.exit(0)
end

function M.random_token()
	local f = io.open("/dev/urandom", "rb")
	if not f then return nil end
	local bytes = f:read(32)
	f:close()
	if not bytes or #bytes < 32 then return nil end
	local hex = {}
	for i = 1, 32 do
		hex[#hex + 1] = string.format("%02x", bytes:byte(i))
	end
	return table.concat(hex)
end

function M.check_rate_limit(ip)
	local clean_ip = (ip or "unknown"):gsub("[^%w%._%-]", "_")
	local path = SESS_DIR .. "/fail_" .. clean_ip
	local raw = read_file(path)
	if not raw then return true, 0 end
	local count_s, first_s = raw:match("^(%d+)|(%d+)$")
	local count = tonumber(count_s) or 0
	local first = tonumber(first_s) or 0
	local now = os.time()
	if now - first > 60 then
		os.remove(path)
		return true, 0
	end
	if count >= 6 then
		return false, 60 - (now - first)
	end
	return true, count
end

function M.record_failure(ip)
	os.execute("mkdir -p -m 700 " .. SESS_DIR .. " 2>/dev/null")
	local clean_ip = (ip or "unknown"):gsub("[^%w%._%-]", "_")
	local path = SESS_DIR .. "/fail_" .. clean_ip
	local now = os.time()
	local raw = read_file(path)
	local count, first = 0, now
	if raw then
		local c_s, f_s = raw:match("^(%d+)|(%d+)$")
		local f_n = tonumber(f_s) or 0
		if now - f_n <= 60 then
			count = tonumber(c_s) or 0
			first = f_n
		end
	end
	write_file(path, tostring(count + 1) .. "|" .. tostring(first))
end

function M.clear_failures(ip)
	local clean_ip = (ip or "unknown"):gsub("[^%w%._%-]", "_")
	os.remove(SESS_DIR .. "/fail_" .. clean_ip)
end

function M.create_session(user, remember)
	os.execute("mkdir -p -m 700 " .. SESS_DIR .. " 2>/dev/null")
	-- Opportunistically prune old sessions (>7 days old) without slowing down
	local sid = M.random_token()
	if not sid then return nil, 0 end
	local ttl = remember and REMEMBER_TTL or DEFAULT_TTL
	local exp = os.time() + ttl
	local path = SESS_DIR .. "/sid_" .. sid
	if not write_file(path, tostring(exp) .. "|" .. tostring(user or "root")) then
		return nil, 0
	end
	return sid, ttl
end

function M.destroy_session()
	local sid = M.get_cookie_sid()
	if sid then
		os.remove(SESS_DIR .. "/sid_" .. sid)
	end
end

return M
