
local function preflight(host, options)
    if type(options) ~= "table" or options.authorized ~= true then
        return "QA_OWNER_APPROVAL_REQUIRED"
    end
    for k, v in pairs(options) do
        if k ~= "authorized" and k ~= "runSmokeFirst" and k ~= "mode" and k ~= "originalSession" and k ~= "adoptRoot" then
            return "QA_UNSUPPORTED_OPTION"
        end
        if k=="adoptRoot" and type(v)~="boolean" then return "QA_INVALID_ADOPT_OPTION" end
        if k=="originalSession" and type(v)~="boolean" then return "QA_INVALID_ORIGINAL_OPTION" end
        if k == "mode" and v ~= "Fixture" and v ~= "Live" then return "QA_INVALID_PROVIDER_MODE" end
        if k == "runSmokeFirst" and type(v) ~= "boolean" then
            return "QA_INVALID_SMOKE_OPTION"
        end
    end
    if options.adoptRoot and not options.originalSession then return "QA_ADOPT_ORIGINAL_ONLY" end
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
        if options.adoptRoot then
            local menu=host.Parent
            if screen.Name~="ExperienceSettings" or screen:GetAttribute("NativeArcsenHost")~=true or not menu
                or menu.Name~="Menu" or menu.Parent~=screen or not host:IsA("Frame") or host.Name~="ChatGPT"
                or menu:FindFirstChild("Arcsen") then return "QA_NATIVE_SLOT_REQUIRED" end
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
        success, controller, code, records=pcall(Controller.startOriginal,Arcsen,host,nil,options.adoptRoot==true)
    else
        success, controller, code, records=pcall(Controller.start,Arcsen,host,Registry,options.runSmokeFirst==true)
    end
    mounting[host] = nil
    if not success then return nil, "QA_START_FAILED", {} end
    return controller, code, records or {}
end
table.freeze(Bundle)

-- Native counterpart of the original ExperienceSettings entry (L550–555).
-- Only inspect named descendants of the script's own approved ScreenGui.
-- No global discovery, CoreGui access, remote loading or privileged bridge.
local function launchNativeExperience(entry)
    local screen=entry.Parent
    if not screen or not screen:IsA("ScreenGui") or screen.Name~="ExperienceSettings" then
        warn("Arcsen native: QA_NATIVE_SCREEN_APPROVAL_REQUIRED");return nil,"QA_NATIVE_SCREEN_APPROVAL_REQUIRED"
    end
    local status=screen:FindFirstChild("QAStatus")
    local function setStatus(message)
        if status and status:IsA("TextLabel") then status.Text=message end
    end
    local function failure(code)
        setStatus("Arcsen unavailable: "..code);warn("Arcsen native: "..code);return nil,code
    end
    if screen:GetAttribute("NativeArcsenHost")~=true or screen:GetAttribute("PrivateQAApproved")~=true then return failure("QA_NATIVE_SCREEN_APPROVAL_REQUIRED") end
    if screen:GetAttribute("ProviderMode")=="Live" then return failure("QA_ORIGINAL_FIXTURE_ONLY") end
    local menu=screen:FindFirstChild("Menu")
    local top=menu and menu:FindFirstChild("TopBar")
    local holder=top and top:FindFirstChild("Holder")
    local button=holder and holder:FindFirstChild("z8_ChatGPT")
    local slot=menu and menu:FindFirstChild("ChatGPT")
    if not menu or not menu:IsA("GuiObject") or not slot or not slot:IsA("Frame")
        or not button or not button:IsA("GuiButton") then return failure("QA_NATIVE_HIERARCHY_REQUIRED") end
    local qaParent=menu:FindFirstChild("QAHost")
    local qaButton=qaParent and holder:FindFirstChild("ArcsenQA") or nil
    local controller,code=Bundle.initializeOriginal(slot,{
        authorized=true,adoptRoot=true,topBar=button,openOnMount=screen:GetAttribute("ArcsenOpenOnMount")==true,
        qaParent=qaParent,qaTopBar=qaButton,sourceCommit=qaParent and screen:GetAttribute("ReviewedSourceCommit") or nil
    })
    if not controller then return failure(code or "QA_NATIVE_INITIALIZATION_FAILED") end
    local scope=resolve("src:Cleanup").new()
    local disposed=false
    local function dispose()
        if disposed then return end;disposed=true;scope:destroy();controller:endSession()
    end
    local function verify()
        if not controller:capabilities().active then dispose();setStatus("Arcsen unavailable: QA_SESSION_ENDED") end
    end
    local wired=pcall(function()
        scope:connect(entry.Destroying,dispose)
        scope:connect(screen.Destroying,dispose)
        scope:connect(screen:GetAttributeChangedSignal("PrivateQAApproved"),verify)
        scope:connect(screen:GetAttributeChangedSignal("NativeArcsenHost"),verify)
        scope:connect(screen:GetAttributeChangedSignal("ProviderMode"),verify)
        scope:connect(slot.Destroying,dispose)
        scope:connect(slot.AncestryChanged,verify)
        scope:connect(entry.AncestryChanged,function() if entry.Parent~=screen then dispose() end end)
        scope:connect(button.Destroying,dispose)
        scope:connect(button.AncestryChanged,verify)
    end)
    if not wired then dispose();return failure("QA_NATIVE_WIRING_FAILED") end
    setStatus("Arcsen Original Native • LOCAL TEST FIXTURE")
    return controller
end

-- Optional standalone single-LocalScript entrypoint, matching the previous QA launcher.
-- The owner must explicitly supply this isolated ScreenGui and its controls.
-- No search for other experiences, interfaces, or script-created host.
local function launchOwnedLocalScript(entry)
    local root = entry.Parent
    if root and root.Name=="ExperienceSettings" then return launchNativeExperience(entry) end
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
        table.insert(connections,root:GetAttributeChangedSignal("PrivateQAApproved"):Connect(function()
            if root:GetAttribute("PrivateQAApproved")~=true then dispose();setStatus("QA unavailable: QA_SESSION_ENDED") end
        end))
        table.insert(connections,root:GetAttributeChangedSignal("ProviderMode"):Connect(function()
            if (root:GetAttribute("ProviderMode") or "Fixture")~=mode then dispose();setStatus("QA unavailable: QA_SESSION_ENDED") end
        end))
        table.insert(connections,host.AncestryChanged:Connect(function() if host.Parent~=root then dispose() end end))
        table.insert(connections,entry.AncestryChanged:Connect(function() if entry.Parent~=root then dispose() end end))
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
