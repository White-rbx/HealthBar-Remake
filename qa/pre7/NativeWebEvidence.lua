-- Pre.7 source-only diagnostic contract. No HTTP, APIs, credentials, UI execution
-- or provider activation. Inputs are already-decoded, authorized test fixtures.
local Evidence = {}
local LIMIT = 64
local MAX_URL = 2048

local function object(value)
    return type(value) == "table" and value or {}
end

local function field(value, key)
    return rawget(object(value), key)
end

local function each(value, visit, result)
    if type(value) ~= "table" then return end
    for i = 1, LIMIT do
        local item = rawget(value, i)
        if item == nil then break end
        if result._scanRemaining <= 0 then result.truncated = true; return end
        result._scanRemaining = result._scanRemaining - 1
        visit(item)
    end
    if rawget(value, LIMIT + 1) ~= nil then result.truncated = true end
end

-- Keep only a bounded hostname for diagnostics. Never return a URL, HTML,
-- query, fragment, credentials, response body, or user-provided search terms.
local function hostOf(url)
    if type(url) ~= "string" or #url > MAX_URL or url:find("[%c%s]") then
        return nil
    end
    local host = url:match("^https://([^/?#]+)")
    if not host or #host > 253 or not host:match("^[A-Za-z0-9][A-Za-z0-9%.%-]*[A-Za-z0-9]$")
        or not host:find("%.") or host:find("%.%.") then return nil end
    for label in host:gmatch("[^.]+") do
        if #label > 63 or label:sub(1,1) == "-" or label:sub(-1) == "-" then return nil end
    end
    return host:lower()
end

function Evidence.inspect(provider, data)
    local result = {
        provider = "unsupported",
        state = "no_evidence",
        citationCount = 0, invalidCitationCount = 0,
        uniqueSourceCount = 0, hosts = {},
        queryCount = 0, completedSearchCalls = 0,
        suggestionMarkupPresent = false,
        urlContext = { retrieved = 0, failed = 0, unknown = 0 },
        truncated = false,
        _scanRemaining = 1024,
        -- This object is not a grounded answer or a source-link renderer.
        diagnosticOnly = true
    }
    local seenUrls, seenHosts = {}, {}
    local function addSource(url)
        local host = hostOf(url)
        if not host then
            result.invalidCitationCount = result.invalidCitationCount + 1
            return
        end
        if result.citationCount >= LIMIT then result.truncated = true; return end
        result.citationCount = result.citationCount + 1
        if not seenUrls[url] then
            seenUrls[url] = true
            result.uniqueSourceCount = result.uniqueSourceCount + 1
        end
        if not seenHosts[host] then
            seenHosts[host] = true
            result.hosts[#result.hosts+1] = host
        end
    end
    local function annotations(items)
        each(items, function(annotation)
            if field(annotation, "type") == "url_citation" then
                local nested = field(annotation, "url_citation")
                addSource(field(nested or annotation, "url"))
            end
        end, result)
    end

    if provider == "gemini" then
        result.provider = provider
        local candidate = field(field(data, "candidates"), 1)
        local grounding = field(candidate, "groundingMetadata")
        each(field(grounding, "groundingChunks"), function(chunk)
            local web = field(chunk, "web")
            if web ~= nil then addSource(field(web, "uri")) end
        end, result)
        each(field(grounding, "webSearchQueries"), function(query)
            if type(query) == "string" and query:find("%S") then
                result.queryCount = result.queryCount + 1
            end
        end, result)
        local markup = field(field(grounding, "searchEntryPoint"), "renderedContent")
        result.suggestionMarkupPresent = type(markup) == "string" and #markup > 0
        local metadata = field(candidate, "urlContextMetadata")
        each(field(metadata, "urlMetadata"), function(item)
            local status = field(item, "urlRetrievalStatus")
            if status == "URL_RETRIEVAL_STATUS_SUCCESS" then
                result.urlContext.retrieved = result.urlContext.retrieved + 1
            elseif status == "URL_RETRIEVAL_STATUS_ERROR" or status == "URL_RETRIEVAL_STATUS_UNSAFE" then
                result.urlContext.failed = result.urlContext.failed + 1
            else
                result.urlContext.unknown = result.urlContext.unknown + 1
            end
        end, result)
    elseif provider == "openai" then
        result.provider = provider
        local output = field(data, "output")
        if type(output) == "table" then
            each(output, function(item)
                local kind = field(item, "type")
                if kind == "web_search_call" and field(item, "status") == "completed" then
                    result.completedSearchCalls = result.completedSearchCalls + 1
                elseif kind == "message" and field(item, "role") == "assistant" then
                    each(field(item, "content"), function(part)
                        if field(part, "type") == "output_text" then
                            annotations(field(part, "annotations"))
                        end
                    end, result)
                end
            end, result)
        else
            local message = field(field(field(data, "choices"), 1), "message")
            if field(message, "role") == "assistant" then
                annotations(field(message, "annotations"))
            end
        end
    else
        result.state = "unsupported_provider"
        result._scanRemaining = nil
        return result
    end
    if result.citationCount > 0 then
        result.state = "sources_present"
    elseif result.queryCount > 0 or result.completedSearchCalls > 0 or result.suggestionMarkupPresent then
        result.state = "search_metadata_without_sources"
    elseif result.urlContext.retrieved + result.urlContext.failed + result.urlContext.unknown > 0 then
        result.state = "url_context_only"
    elseif result.invalidCitationCount > 0 then
        result.state = "invalid_sources"
    end
    result._scanRemaining = nil
    return result
end

-- In this standalone source-only checkpoint no execution capability is supplied.
-- The selector remains explicit, with unsupported options disabled.
function Evidence.modeState(requested)
    local valid = requested == "Off" or requested == "Auto" or requested == "Search"
    return {
        requested = valid and requested or "Off",
        selected = "Off",
        options = {
            { label = "Off", enabled = true },
            { label = "Auto", enabled = false },
            { label = "Search", enabled = false },
        },
        status = valid and requested ~= "Off" and "native_search_unavailable" or "off",
        liveSearchAvailable = false,
        urlContextAvailable = false,
    }
end

return Evidence
