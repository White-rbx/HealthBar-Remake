
local function preflight(host, options)
    if type(options) ~= "table" or options.authorized ~= true then
        return "QA_OWNER_APPROVAL_REQUIRED"
    end
    for k, v in pairs(options) do
        if k ~= "authorized" and k ~= "runSmokeFirst" and k ~= "mode" and k ~= "originalSession" then
            return "QA_UNSUPPORTED_OPTION"
        end
        if k=="originalSession" and type(v)~="boolean" then return "QA_INVALID_ORIGINAL_OPTION" end
        if k == "mode" and v ~= "Fixture" and v ~= "Live" then return "QA_INVALID_PROVIDER_MODE" end
        if k == "runSmokeFirst" and type(v) ~= "boolean" then
            return "QA_INVALID_SMOKE_OPTION"
        end
    end
    if options.originalSession and (options.mode=="Live" or options.runSmokeFirst) then return "QA_ORIGINAL_FIXTURE_ONLY" end
    if game == nil then return "QA_NATIVE_HOST_UNAVAILABLE" end
    local ok, reason = pcall(function()
        local player = game:GetService("Players").LocalPlayer
        local playerGui = player and player:FindFirstChildOfClass("PlayerGui")
        if not playerGui then return "QA_LOCAL_PLAYERGUI_REQUIRED" end
        if typeof(host) ~= "Instance" or not host:IsA("GuiObject")
            or not host:IsDescendantOf(playerGui) then
            return "QA_AUTHORIZED_GUIOBJECT_REQUIRED"
        end
        local screen = host:FindFirstAncestorOfClass("ScreenGui")
        if not screen or screen:GetAttribute("PrivateQAApproved") ~= true then
            return "QA_SCREEN_APPROVAL_REQUIRED"
        end
        if options.mode=="Live" then
            if screen:GetAttribute("ProviderMode")~="Live" or screen:GetAttribute("PrivateQALiveApproved")~=true then return "QA_LIVE_APPROVAL_REQUIRED" end
            if options.runSmokeFirst==true then return "QA_LIVE_SMOKE_DISABLED" end
        elseif screen:GetAttribute("ProviderMode")=="Live" then
            -- Fail closed if the host explicitly selects live; no implicit fixture substitution.
            return "QA_LIVE_MODE_REQUIRED"
        end
        if mounting[host] then return "QA_MOUNT_IN_PROGRESS" end
        if #host:GetChildren() ~= 0 then return "QA_HOST_NOT_EMPTY_OR_INVALID" end
        return nil
    end)
    return if ok then reason else "QA_HOST_PREFLIGHT_FAILED"
end

-- Returns controller, nil, smokeRecords or nil, diagnosticCode, smokeRecords.
-- Native smoke is optional and may yield. Use a dedicated empty host.
function Bundle.mount(host, options)
    local reason = preflight(host, options)
    if reason then return nil, reason, {} end
    mounting[host] = true
    local ok, Arcsen, Registry, Controller = pcall(function()
        -- Keep the existing Private QA launcher's module initialization order.
        return resolve("src:Arcsen"), resolve("src:AnimationRegistry"),
            resolve("test:PrivateQAController")
    end)
    if not ok then
        mounting[host] = nil
        -- Only fixed internal module names/codes; never raw provider/user data.
        local detail = type(Arcsen) == "string" and Arcsen:match("^QA_MODULE_INITIALIZATION_FAILED:[%w_:]+$")
        return nil, detail or "QA_MODULE_LOAD_FAILED", {}
    end
    local success, controller, code, records
    if options.mode=="Live" then
        success, controller, code, records=pcall(startLive,Arcsen,Controller,host,host:FindFirstAncestorOfClass("ScreenGui"))
    elseif options.originalSession then
        success, controller, code, records=pcall(Controller.startOriginal,Arcsen,host)
    else
        success, controller, code, records=pcall(Controller.start,Arcsen,host,Registry,options.runSmokeFirst==true)
    end
    mounting[host] = nil
    if not success then return nil, "QA_START_FAILED", {} end
    return controller, code, records or {}
end
table.freeze(Bundle)

-- Optional single-LocalScript entrypoint, matching the previous QA launcher.
-- The owner must explicitly supply this isolated ScreenGui and its controls.
-- No search for other experiences, interfaces, or script-created host.
local function launchOwnedLocalScript(entry)
    local root = entry.Parent
    if not root or not root:IsA("ScreenGui") or root:GetAttribute("PrivateQAApproved") ~= true then
        warn("Arcsen Private QA: QA_SCREEN_APPROVAL_REQUIRED")
        return nil, "QA_SCREEN_APPROVAL_REQUIRED"
    end
    local host = root:FindFirstChild("Host")
    local reopen = root:FindFirstChild("OpenQA")
    local status = root:FindFirstChild("QAStatus")
    local function setStatus(message)
        if status and status:IsA("TextLabel") then status.Text = message end
    end
    if not host or not host:IsA("GuiObject") or not reopen or not reopen:IsA("GuiButton") then
        setStatus("QA unavailable: QA_HOST_CONTROLS_REQUIRED")
        warn("Arcsen Private QA: QA_HOST_CONTROLS_REQUIRED (Host, OpenQA)")
        return nil, "QA_HOST_CONTROLS_REQUIRED"
    end
    local mode=root:GetAttribute("ProviderMode") or "Fixture"
    setStatus(mode=="Live" and "LIVE • connecting approved relay" or "LOCAL FIXTURE • starting")
    local controller, code, records = Bundle.mount(host, {
        authorized=true, mode=mode, runSmokeFirst=root:GetAttribute("RunSmokeFirst")==true,
        originalSession=mode=="Fixture" and root:GetAttribute("RunSmokeFirst")~=true and root:GetAttribute("SeedFixtures")~=true
    })
    for _, record in ipairs(records or {}) do
        print("Arcsen native smoke", record.id, record.status)
    end
    if not controller then
        local message = code or "QA_START_FAILED"
        setStatus("QA unavailable: " .. message)
        warn("Arcsen Private QA: " .. message)
        return nil, message
    end
    setStatus(controller.live and "LIVE • approved QA relay" or "LOCAL TEST FIXTURE • No live integrations")
    local connections = {}
    local function updateLauncher()
        local visible = controller.app.view.root.Visible
        reopen.Visible = not visible
        if status and status:IsA("TextLabel") then status.Visible = not visible end
    end
    local disposed = false
    local function dispose()
        if disposed then return end
        disposed = true
        for _, connection in ipairs(connections) do connection:Disconnect() end
        table.clear(connections)
        controller:destroy()
    end
    local wired = pcall(function()
        table.insert(connections, reopen.Activated:Connect(function() controller:open() end))
        table.insert(connections, controller.app.view.root:GetPropertyChangedSignal("Visible"):Connect(updateLauncher))
        table.insert(connections, root.Destroying:Connect(dispose))
        table.insert(connections, entry.Destroying:Connect(dispose))
        updateLauncher()
    end)
    if not wired then
        dispose()
        setStatus("QA unavailable: QA_LAUNCHER_WIRING_FAILED")
        warn("Arcsen Private QA: QA_LAUNCHER_WIRING_FAILED")
        return nil, "QA_LAUNCHER_WIRING_FAILED"
    end
    return controller
end

-- ModuleScript mode is passive; only the explicit native LocalScript mode
-- invokes the owner-approved launcher. CLI compilation requires no Roblox host.
if script and script:IsA("LocalScript") then
    launchOwnedLocalScript(script)
end

return Bundle
