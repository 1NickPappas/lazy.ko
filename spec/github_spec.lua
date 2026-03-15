local github = require("github")

describe("github", function()
    describe("get_archive_url", function()
        it("builds a correct GitHub archive URL", function()
            local client = github.new()
            local url = client:get_archive_url("owner", "repo", "abc123")
            assert.equal("https://github.com/owner/repo/archive/abc123.zip", url)
        end)
    end)

    describe("check_rate_limit", function()
        it("returns nil fields on a fresh client", function()
            local client = github.new()
            local info = client:check_rate_limit()
            assert.is_nil(info.remaining)
            assert.is_nil(info.limit)
            assert.is_nil(info.reset)
        end)
    end)

    describe("_request — extra", function() -- extra
        local client, https_mock

        before_each(function()
            client = github.new()
            https_mock = package.loaded["ssl.https"]
        end)

        it("returns connection error when code is nil", function()
            https_mock.request = function() return nil, nil, {} end
            local body, code, err = client:_request("https://example.com")
            assert.is_nil(body)
            assert.is_nil(code)
            assert.equal("Connection failed", err)
        end)

        it("returns error for HTTP 401", function()
            https_mock.request = function(opts)
                return 1, 401, {}
            end
            local body, code, err = client:_request("https://example.com")
            assert.is_nil(body)
            assert.equal(401, code)
            assert.equal("Invalid GitHub token", err)
        end)

        it("returns error for HTTP 404", function()
            https_mock.request = function(opts)
                return 1, 404, {}
            end
            local body, code, err = client:_request("https://example.com/foo")
            assert.is_nil(body)
            assert.equal(404, code)
            assert.match("Not found:", err)
        end)

        it("returns error for HTTP 500", function()
            https_mock.request = function(opts)
                return 1, 500, {}
            end
            local body, code, err = client:_request("https://example.com/foo")
            assert.is_nil(body)
            assert.equal(500, code)
            assert.match("HTTP 500", err)
        end)

        it("returns rate limit error for 403 with remaining=0", function()
            https_mock.request = function(opts)
                return 1, 403, {
                    ["x-ratelimit-remaining"] = "0",
                    ["x-ratelimit-limit"] = "60",
                    ["x-ratelimit-reset"] = tostring(os.time() + 3600),
                }
            end
            local body, code, err = client:_request("https://example.com")
            assert.is_nil(body)
            assert.equal(403, code)
            assert.match("rate limit exceeded", err)
        end)
    end)

    describe("_api — extra", function() -- extra
        local client, https_mock

        before_each(function()
            client = github.new()
            https_mock = package.loaded["ssl.https"]
        end)

        it("returns error for malformed JSON response", function()
            https_mock.request = function(opts)
                -- Write bad JSON into the sink
                local sink = opts.sink
                sink("not valid json{{{")
                return 1, 200, {}
            end
            local data, err = client:_api("repos/foo/bar")
            assert.is_nil(data)
            assert.equal("Failed to parse API response", err)
        end)
    end)

    describe("get_head_sha — extra", function() -- extra
        local client, https_mock

        before_each(function()
            client = github.new()
            https_mock = package.loaded["ssl.https"]
        end)

        it("propagates error when API fails", function()
            https_mock.request = function() return nil, nil, {} end
            local sha, err = client:get_head_sha("owner", "repo", "main")
            assert.is_nil(sha)
            assert.is_string(err)
        end)
    end)
end)
