--[[--
GitHub API client — HTTP requests, downloads, and rate limit tracking.

@module koplugin.github
--]]--

local github = {}
local github_mt = { __index = github }

function github.new(opts)
    opts = opts or {}
    local version = require("version")
    return setmetatable({
        token = opts.token,
        user_agent = "lazy.ko/" .. version.string,
        rate_remaining = nil,
        rate_limit = nil,
        rate_reset = nil,
    }, github_mt)
end

function github:_request(url, headers)
    local https = require("ssl.https")
    local ltn12 = require("ltn12")
    local socketutil = require("socketutil")

    headers = headers or {}
    headers["User-Agent"] = self.user_agent
    if self.token then
        headers["Authorization"] = "token " .. self.token
    end

    local chunks = {}
    socketutil:set_timeout(socketutil.LARGE_BLOCK_TIMEOUT, socketutil.LARGE_TOTAL_TIMEOUT)
    local _, code, resp_headers = https.request{
        url = url,
        headers = headers,
        sink = ltn12.sink.table(chunks),
    }
    socketutil:reset_timeout()

    if not code then
        return nil, nil, "Connection failed"
    end

    -- Track rate limit headers
    if resp_headers then
        local remaining = resp_headers["x-ratelimit-remaining"]
        local limit = resp_headers["x-ratelimit-limit"]
        local reset = resp_headers["x-ratelimit-reset"]
        if remaining then self.rate_remaining = tonumber(remaining) end
        if limit then self.rate_limit = tonumber(limit) end
        if reset then self.rate_reset = tonumber(reset) end
    end

    local body = table.concat(chunks)

    if code == 401 then
        return nil, code, "Invalid GitHub token"
    elseif code == 403 and self.rate_remaining == 0 then
        return nil, code, "GitHub API rate limit exceeded (resets at " .. os.date("%H:%M", self.rate_reset) .. ")"
    elseif code == 404 then
        return nil, code, "Not found: " .. url
    elseif code ~= 200 then
        return nil, code, "HTTP " .. tostring(code) .. " from " .. url
    end

    return body, code, nil
end

function github:_api(endpoint)
    local rapidjson = require("rapidjson")
    local body, code, err = self:_request(
        "https://api.github.com/" .. endpoint,
        { ["Accept"] = "application/vnd.github.v3+json" }
    )
    if not body then
        return nil, err
    end
    local ok, data = pcall(rapidjson.decode, body)
    if not ok then
        return nil, "Failed to parse API response"
    end
    return data, nil
end

function github:get_repo(owner, repo)
    return self:_api("repos/" .. owner .. "/" .. repo)
end

function github:get_head_sha(owner, repo, branch)
    local data, err = self:_api("repos/" .. owner .. "/" .. repo .. "/commits/" .. branch)
    if not data then
        return nil, err
    end
    return data.sha, nil
end

function github:get_archive_url(owner, repo, ref)
    return "https://github.com/" .. owner .. "/" .. repo .. "/archive/" .. ref .. ".zip"
end

function github:download(url, dest_path, progress_cb)
    local https = require("ssl.https")
    local ltn12 = require("ltn12")
    local socketutil = require("socketutil")

    local out, open_err = io.open(dest_path, "wb")
    if not out then
        return nil, "Cannot write to " .. dest_path .. ": " .. tostring(open_err)
    end

    local headers = { ["User-Agent"] = self.user_agent }
    if self.token then
        headers["Authorization"] = "token " .. self.token
    end

    if progress_cb then progress_cb("downloading") end

    socketutil:set_timeout(socketutil.LARGE_BLOCK_TIMEOUT, socketutil.LARGE_TOTAL_TIMEOUT)
    local _, code = https.request{
        url = url,
        headers = headers,
        sink = ltn12.sink.file(out),
    }
    socketutil:reset_timeout()

    if not code or code ~= 200 then
        os.remove(dest_path)
        return nil, "Download failed: HTTP " .. tostring(code)
    end

    if progress_cb then progress_cb("complete") end
    return dest_path, nil
end

function github:check_rate_limit()
    return {
        remaining = self.rate_remaining,
        limit = self.rate_limit,
        reset = self.rate_reset,
    }
end

return github
