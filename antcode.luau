-- AntCode (globaltech-code.alipay.com) is a GitLab-shaped, read-only API. Its
-- web paths answer the single-page app's HTML with status 200, so every
-- response is checked for JSON, not only for its status. The token lives here
-- and goes out only in the PRIVATE-TOKEN header: never in argv, kv or a log.
local budget = require("./budget")

local M = {}

M.API = "https://globaltech-code.alipay.com/api/v4"
M.HOST = "globaltech-code.alipay.com"

local HOSTS = { ["globaltech-git.alipay.com"] = true, ["globaltech-code.alipay.com"] = true }

local function encode(value)
	return (string.gsub(value, "[^%w%-%._~]", function(char)
		return string.format("%%%02X", string.byte(char))
	end))
end

-- "group/repo" from an origin URL — `git@host:group/repo.git`, `ssh://…`,
-- `http://…` or `https://…`, with or without `.git` — or nil for any other
-- host. Nested namespaces keep their slashes.
function M.parse_origin(url)
	if type(url) ~= "string" then return nil end
	local scheme, host, path = string.match(url, "^([%a][%w+.-]*)://([^/]+)/(.+)$")
	if scheme then
		host = (string.gsub(host, "^.*@", ""))
		host = (string.gsub(host, ":%d+$", ""))
	else
		host, path = string.match(url, "^[^@/]+@([^/:]+):(.+)$")
	end
	if not path or not host or not HOSTS[string.lower(host)] then return nil end
	path = (string.gsub(path, "/+$", ""))
	path = (string.gsub(path, "%.git$", ""))
	if not string.find(path, "/", 1, true) or string.find(path, "..", 1, true) then return nil end
	for segment in string.gmatch(path, "[^/]+") do
		if not string.match(segment, "^[%w%-%._]+$") then return nil end
	end
	return path
end

-- The token from ~/.antcode_token, trimmed. Read every time, so a token that
-- Settings rewrites while the plugin runs takes effect on the next request. A
-- missing or empty file gives an error that names the file, never the token.
local function read_token()
	local home = tern.getenv("HOME") or ""
	if home == "" then return nil, "Set HOME, then save an AntCode token in ~/.antcode_token." end
	local path = home .. "/.antcode_token"
	if not tern.fs.exists(path) then
		return nil, "No AntCode token. Save one in ~/.antcode_token (mode 600)."
	end
	local ok, text = pcall(tern.fs.read, path, 4096)
	if not ok or type(text) ~= "string" then
		return nil, "Cannot read the AntCode token in ~/.antcode_token."
	end
	text = string.match(text, "^%s*(.-)%s*$") or ""
	if text == "" then return nil, "The AntCode token in ~/.antcode_token is empty." end
	return text
end

-- The message on a failed request: the API's own text when it sent one.
local function failure(status, message)
	return "AntCode request failed (HTTP " .. tostring(status) .. ")"
		.. (if type(message) == "string" and message ~= "" then ": " .. string.sub(message, 1, 200) else "")
end

-- GETs an API path (`/projects/214/merge_requests`) and hands back its decoded
-- JSON: done(value, err, cx, status). A web page or `status = false` envelope
-- is an error, not data.
function M.get(path, done)
	if type(path) ~= "string" or string.sub(path, 1, 1) ~= "/" then
		error("AntCode API paths start with /", 0)
	end
	local secret, tokenError = read_token()
	if not secret then
		budget.later("antcode token", 0, function(cx) done(nil, tokenError, cx, 0) end)
		return
	end
	budget.fetch("antcode request", M.API .. path, {
		headers = { ["PRIVATE-TOKEN"] = secret, ["Accept"] = "application/json" },
		timeout_ms = 15000,
	}, function(result, cx)
		if result.error then done(nil, "AntCode request failed: " .. result.error, cx, result.status); return end
		local body = result.body or ""
		local head = string.lower(string.sub((string.gsub(body, "^%s+", "")), 1, 14))
		if string.sub(head, 1, 9) == "<!doctype" or string.sub(head, 1, 5) == "<html" or string.sub(head, 1, 5) == "<?xml" then
			done(nil, "AntCode answered with a web page instead of the API. Check the project's origin.", cx, result.status)
			return
		end
		local fine, value = pcall(tern.json.decode, body)
		if result.status ~= 200 then
			local message = fine and type(value) == "table" and value.message or nil
			done(nil, failure(result.status, message), cx, result.status)
			return
		end
		if not fine then
			done(nil, "AntCode returned a response Overseer couldn't read.", cx, result.status)
			return
		end
		if type(value) == "table" and value.status == false then
			local message = if type(value.message) == "string" and value.message ~= "" then value.message else "the request failed"
			done(nil, "AntCode: " .. string.sub(message, 1, 200), cx, result.status)
			return
		end
		done(value, nil, cx, result.status)
	end)
end

-- The project's numeric API id for `path`, resolved at most once per path and
-- shared by callers that ask at the same time. done(id, err, cx).
local ids, waiting = {}, {}

function M.project(path, done)
	local known = ids[path]
	if known then
		budget.later("antcode project", 0, function(cx) done(known, nil, cx) end)
		return
	end
	local callbacks = waiting[path]
	if callbacks then
		table.insert(callbacks, done)
		return
	end
	callbacks = { done }
	waiting[path] = callbacks
	M.get("/projects/" .. encode(path), function(value, err, cx, status)
		waiting[path] = nil
		local id = if type(value) == "table" and type(value.id) == "number" then value.id else nil
		if not err and not id then
			err = "AntCode returned no project for " .. path .. "."
		elseif err and status == 404 then
			err = "AntCode project '" .. path .. "' was not found."
		end
		if id then ids[path] = id end
		for _, callback in callbacks do callback(id, err, cx) end
	end)
end

-- The signed-in user, for Settings: done(username, err, cx). Only the name is
-- read; the response also carries a second credential that must not surface.
function M.whoami(done)
	M.get("/user", function(value, err, cx)
		if err then done(nil, err, cx); return end
		local name = if type(value) == "table" and type(value.username) == "string" and value.username ~= "" then value.username else nil
		if not name then done(nil, "AntCode returned no user.", cx); return end
		done(name, nil, cx)
	end)
end

return M
