-- ExperienceSettingsLogin 1.0 | STAGING Preview
-- Visual presentation adapted from the owner's ExperienceSettingsLogin 0.0 Draft.

local function Corner(Scale, Offset, Parent)
  local Corner = Instance.new("UICorner")
  Corner.CornerRadius = UDim.new(Scale or 0, Offset or 0)
  Corner.Parent = Parent
  return Corner
end
-- =====END FUNCTION CORNER====

-- =====FUNCTION UILISTLAYOUT===== Example: ListLayout(parent, scale, offset, HZ, VT, SO, FILL)
local ListUI = {
 HCenter = Enum.HorizontalAlignment.Center,
 VCenter = Enum.VerticalAlignment.Center,
 HLeft = Enum.HorizontalAlignment.Left,
 VTop = Enum.VerticalAlignment.Top,
 HRight = Enum.HorizontalAlignment.Right,
 VBottom = Enum.VerticalAlignment.Bottom,
 FillH = Enum.FillDirection.Horizontal,
 FillV = Enum.FillDirection.Vertical,
 SCustom = Enum.SortOrder.Custom,
 SLayout = Enum.SortOrder.LayoutOrder,
 SName = Enum.SortOrder.Name
}

local function ListLayout(parent, scale, offset, HZ, VT, SO, FILL)
    local list = Instance.new("UIListLayout")
    list.Padding = UDim.new(scale or 0, offset or 0)
    list.FillDirection = ListUI[FILL] or ListUI.FillH
    list.HorizontalAlignment = ListUI[HZ] or ListUI.HCenter
    list.VerticalAlignment = ListUI[VT] or ListUI.VCenter
    list.SortOrder = ListUI[SO] or ListUI.SName
    list.Parent = parent
    return list
end
-- =====END FUNCTION UILISTLAYOUT=====

-- ====FUNCTION UISTROKE===== Example: Stroke(parent, ASM, R, G, B, LJM, Tn, Transy)
local StrokeUI = {
 ASMBorder = Enum.ApplyStrokeMode.Border,
 ASMContextual = Enum.ApplyStrokeMode.Contextual,

 LJMBevel = Enum.LineJoinMode.Bevel,
 LJMMiter = Enum.LineJoinMode.Miter,
 LJMRound = Enum.LineJoinMode.Round
}

local function Stroke(parent, ASM, R, G, B, LJM, Tn, Transy)
    local stroke = parent:FindFirstChildOfClass("UIStroke") or Instance.new("UIStroke")
    stroke.ApplyStrokeMode = StrokeUI[ASM] or StrokeUI.ASMBorder
    stroke.Color = Color3.fromRGB(R or 255, G or 255, B or 255)
    stroke.LineJoinMode = StrokeUI[LJM] or StrokeUI.LJMRound
    stroke.Thickness = Tn or 1
    stroke.Transparency = Transy or 0
    stroke.Parent = parent
    return stroke
end

local function openLogin(client, parent, initialStatus)
    if type(client) ~= "table" then return false end
    local testerPreview = client.testerPreview == true
    local player = game:GetService("Players").LocalPlayer
    if testerPreview and (not player or player.UserId ~= 8728964745) then
        warn("[ESLogin Tester] This UI preview is reserved for the configured tester.")
        return false
    end

    local guiParent = parent or (player and player:WaitForChild("PlayerGui", 5))
    if not guiParent or guiParent:FindFirstChild("ExperienceSettings-Login") then return false end

    local screen = Instance.new("ScreenGui")
    screen.Name = "ExperienceSettings-Login"
    screen.ResetOnSpawn = false
    screen.DisplayOrder = 2147483647

    local main = Instance.new("Frame")
    main.Name = "Main"
    main.Size = UDim2.fromScale(1,1)
    main.BackgroundTransparency = 1
    main.Parent = screen

    local fra = Instance.new("Frame")
    fra.Name = "Page"
    fra.Size = UDim2.new(0.8,0,0.8,0)
    fra.AnchorPoint = Vector2.new(0.5,0.5)
    fra.Position = UDim2.new(0.5,0,0.5,0)
    fra.BackgroundColor3 = Color3.fromRGB(18,18,21)
    fra.BorderMode = Enum.BorderMode.Inset
    fra.BorderSizePixel = 10
    fra.BackgroundTransparency = 0.05
    fra.Parent = main
    Corner(0,8,fra)

    local gra = Instance.new("ImageLabel")
    gra.Name = "Grach"
    gra.Active = false
    gra.Size = UDim2.new(1,0,1,0)
    gra.BackgroundColor3 = Color3.new(1,1,1)
    gra.BackgroundTransparency = 1
    gra.BorderMode = Enum.BorderMode.Inset
    gra.BorderSizePixel = 10
    gra.Image = "rbxassetid://83287919609198"
    gra.Parent = fra
    Corner(0,8,gra)

    local page = Instance.new("Frame")
    page.Name = "Page"
    page.Size = UDim2.new(0.5,0,1,0)
    page.Position = UDim2.new(0,0,0,0)
    page.BackgroundTransparency = 0.5
    page.BackgroundColor3 = Color3.fromRGB(65,65,65)
    page.BorderMode = Enum.BorderMode.Inset
    page.BorderSizePixel = 10
    page.Parent = gra
    Corner(0,8,page)

    local title = Instance.new("TextLabel")
    title.Name = "Title"
    title.Size = UDim2.new(1,0,0,35)
    title.BackgroundTransparency = 1
    title.TextScaled = true
    title.TextColor3 = Color3.new(1,1,1)
    title.RichText = true
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.Text = "<b>Login</b>"
    title.Parent = page

    local lpa = Instance.new("ScrollingFrame")
    lpa.Name = "LoginPage"
    lpa.Size = UDim2.new(1,0,1,-140)
    lpa.BorderSizePixel = 0
    lpa.ScrollBarThickness = 3
    lpa.ScrollingDirection = Enum.ScrollingDirection.Y
    lpa.CanvasSize = UDim2.new(0,0,0,0)
    lpa.AutomaticCanvasSize = Enum.AutomaticSize.Y
    lpa.Position = UDim2.new(0,0,0,40)
    lpa.BackgroundTransparency = 1
    lpa.Parent = page
    ListLayout(lpa,0,5,"HLeft","VTop","SLayout","FillV")

    local pair = Instance.new("TextLabel")
    pair.Name = "Pairing"
    pair.Size = UDim2.new(1,0,0,20)
    pair.BackgroundTransparency = 1
    pair.TextScaled = true
    pair.TextColor3 = Color3.new(1,1,1)
    pair.RichText = true
    pair.TextXAlignment = Enum.TextXAlignment.Left
    pair.Text = "Pairing Code"
    pair.LayoutOrder = 1
    pair.Parent = lpa

    local bpair = Instance.new("TextBox")
    bpair.Name = "PairBox"
    bpair.Size = UDim2.new(1,0,0,20)
    bpair.TextScaled = true
    bpair.TextColor3 = Color3.new(0,0,0)
    bpair.BackgroundColor3 = Color3.new(1,1,1)
    bpair.RichText = true
    bpair.BorderMode = Enum.BorderMode.Inset
    bpair.BorderSizePixel = 2
    bpair.TextEditable = false
    bpair.Text = ""
    bpair.PlaceholderText = "Click Get Code"
    bpair.ClearTextOnFocus = false
    bpair.LayoutOrder = 2
    bpair.Parent = lpa
    Corner(0,5,bpair)

    local gb = Instance.new("TextButton")
    gb.Name = "GetCodeButton"
    gb.Size = UDim2.new(0.5,0,0,20)
    gb.BackgroundColor3 = Color3.fromRGB(0,85,255)
    gb.TextColor3 = Color3.new(1,1,1)
    gb.BorderMode = Enum.BorderMode.Inset
    gb.BorderSizePixel = 2
    gb.TextScaled = true
    gb.Text = "Get Pairing Code"
    gb.LayoutOrder = 3
    gb.Parent = lpa
    local buttonSize = Instance.new("UISizeConstraint")
    buttonSize.MinSize = Vector2.new(100,28)
    buttonSize.Parent = gb
    Corner(0,5,gb)

    local signInStatus = Instance.new("TextLabel")
    signInStatus.Name = "SignInStatus"
    signInStatus.Size = UDim2.new(1,-5,0,48)
    signInStatus.BackgroundTransparency = 1
    signInStatus.TextColor3 = Color3.new(1,1,1)
    signInStatus.TextStrokeTransparency = 0.4
    signInStatus.Font = Enum.Font.GothamMedium
    signInStatus.TextSize = 14
    signInStatus.TextWrapped = true
    signInStatus.TextXAlignment = Enum.TextXAlignment.Left
    signInStatus.LayoutOrder = 4
    signInStatus.Parent = lpa

    local clip = Instance.new("Frame")
    clip.Name = "Clip"
    clip.Size = UDim2.new(1,0,0,100)
    clip.Position = UDim2.new(0,0,1,-100)
    clip.BackgroundTransparency = 0.5
    clip.BackgroundColor3 = Color3.fromRGB(0,85,255)
    clip.BorderMode = Enum.BorderMode.Inset
    clip.BorderSizePixel = 5
    clip.Parent = page
    Corner(0,8,clip)

    local cd = Instance.new("TextButton")
    cd.Name = "Clipboard"
    cd.Size = UDim2.new(1,0,0,60)
    cd.BackgroundTransparency = 1
    cd.TextColor3 = Color3.new(1,1,1)
    cd.BorderMode = Enum.BorderMode.Inset
    cd.BorderSizePixel = 2
    cd.TextYAlignment = Enum.TextYAlignment.Top
    cd.TextScaled = true
    cd.RichText = true
    cd.Text = "ArcScriptCenter account sign-in"
    cd.TextWrapped = true
    cd.Parent = clip

    local lnk = Instance.new("TextBox")
    lnk.Name = "Link"
    lnk.Size = UDim2.new(1,0,0,20)
    lnk.Position = UDim2.new(0,0,1,-20)
    lnk.TextScaled = true
    lnk.TextColor3 = Color3.new(0,0,0)
    lnk.BackgroundColor3 = Color3.new(1,1,1)
    lnk.RichText = true
    lnk.BorderMode = Enum.BorderMode.Inset
    lnk.BorderSizePixel = 2
    lnk.TextEditable = false
    lnk.Text = "ArcScriptCenter Sign In"
    lnk.ClearTextOnFocus = false
    lnk.Parent = clip
    Corner(0,5,lnk)

    local exit = Instance.new("TextButton")
    exit.Name = "Exit"
    exit.Size = UDim2.new(0,35,0,35)
    exit.Position = UDim2.new(1,-35,0,0)
    exit.BackgroundColor3 = Color3.new(1,0,0)
    exit.BorderMode = Enum.BorderMode.Inset
    exit.BorderSizePixel = 3
    exit.TextColor3 = Color3.new(1,1,1)
    exit.RichText = true
    exit.TextScaled = true
    exit.Text = "<b>X</b>"
    exit.ZIndex = 3
    exit.Parent = page
    Corner(0,8,exit)
    Stroke(exit,"ASMBorder",170,0,0,"LJMRound",3,0)

    local how = Instance.new("Frame")
    how.Name = "How"
    how.Size = UDim2.new(0.5,0,1,0)
    how.Position = UDim2.new(0.5,0,0,0)
    how.BackgroundTransparency = 1
    how.BorderMode = Enum.BorderMode.Inset
    how.BorderSizePixel = 10
    how.Parent = gra
    ListLayout(how,0,5,"HCenter","VCenter","SLayout","FillV")

    local logo = Instance.new("ImageLabel")
    logo.Name = "Logo"
    logo.Size = UDim2.new(1,0,0.4,0)
    logo.BackgroundTransparency = 1
    logo.ScaleType = Enum.ScaleType.Fit
    logo.Image = "rbxassetid://112573082223455"
    logo.LayoutOrder = 1
    logo.Parent = how

    local instructions = Instance.new("ScrollingFrame")
    instructions.Name = "Instructions"
    instructions.Size = UDim2.new(1,0,0.6,-5)
    instructions.BackgroundTransparency = 1
    instructions.BorderSizePixel = 0
    instructions.ScrollBarThickness = 3
    instructions.ScrollingDirection = Enum.ScrollingDirection.Y
    instructions.CanvasSize = UDim2.new(0,0,0,0)
    instructions.AutomaticCanvasSize = Enum.AutomaticSize.Y
    instructions.LayoutOrder = 2
    instructions.Parent = how

    local howto = Instance.new("TextLabel")
    howto.Name = "HowTo"
    howto.Size = UDim2.new(1,-6,0,0)
    howto.AutomaticSize = Enum.AutomaticSize.Y
    howto.BackgroundTransparency = 1
    howto.TextColor3 = Color3.new(1,1,1)
    howto.TextStrokeTransparency = 0
    howto.RichText = true
    howto.TextWrapped = true
    howto.TextSize = 14
    howto.TextXAlignment = Enum.TextXAlignment.Left
    howto.Text = [[<b>How to sign in to ExperienceSettings</b>

    1. <b>Get Pairing Code</b> — Click the Get Pairing Code button to generate a code.
    2. <b>Open ArcScriptCenter</b> — Copy the website link and open it in your browser.
    3. <b>Sign In or Create an Account</b> — Sign in using your Passkey, or create an account if you don't have one.
    4. <b>Enter Pairing Code</b> — Enter the code displayed in ExperienceSettings.
    5. <b>Approve Pairing Request</b> — Review and approve the connection request.
    6. <b>Return to ExperienceSettings</b> — Wait for your session to be verified.
    7. <b>You're Ready to Go!</b> — ExperienceSettings will open automatically once authentication is successful.]]
    howto.Parent = instructions

    local messages = {
        no_session = "Ready to sign in",
        tester_preview_only = "Pairing and sign-in are disabled.",
        unavailable = "Unable to connect to ArcScriptCenter.",
        transport_unavailable = "Authorized transport unavailable.",
        session_expired = "Your session expired. Sign in again.",
        cancelled = "Pairing request cancelled.",
        pairing_gateway_locked = "STAGING pairing is currently locked.",
        account_qa_provisioning = "STAGING sign-in is currently locked.",
        access_required = "The authorized host could not reach the pairing service.",
        rate_limited = "Too many requests. Please wait.",
    }
    local hasTransport = not testerPreview and initialStatus ~= "transport_unavailable"
        and type(client.begin) == "function" and type(client.poll) == "function"
    local canOpenWebsite = hasTransport and type(client.openWebsite) == "function"
    local website = "https://arcscriptcenter-eslogin-edge-qa.kogpasan14.workers.dev/signin"
    if canOpenWebsite then
        cd.Text = "Open ArcScriptCenter Sign In"
        lnk.Text = website
    else
        cd.Text = testerPreview and "Website handoff is disabled in this preview."
            or "Sign-in link available in the STAGING QA runbook."
        cd.Interactable = false
    end

    local function status(message)
        signInStatus.Text = testerPreview and "TESTER PREVIEW\n" .. message or message
    end
    local function canContinue()
        return screen.Parent == guiParent
    end

    local function refreshInstructionSize()
        howto.TextSize = math.clamp(math.floor(how.AbsoluteSize.X / 20), 14, 24)
    end
    how:GetPropertyChangedSignal("AbsoluteSize"):Connect(refreshInstructionSize)

    local function fitLoginPanel()
        local height = math.clamp(math.floor(page.AbsoluteSize.Y - 180), 56, 100)
        clip.Size = UDim2.new(1,0,0,height)
        clip.Position = UDim2.new(0,0,1,-height)
        cd.Size = UDim2.new(1,0,0,math.min(60, height - 20))
        lpa.Size = UDim2.new(1,0,1,-(40 + height))
    end
    page:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitLoginPanel)

    local ready, busy = false, false
    local pendingPair
    exit.Activated:Connect(function()
        if not canContinue() then return end
        status(messages.cancelled)
        screen:Destroy()
    end)
    cd.Activated:Connect(function()
        if not canOpenWebsite or not canContinue() then return end
        local ok, opened = pcall(client.openWebsite, website)
        if (not ok or opened ~= true) and canContinue() and not busy then
            status("Use the ArcScriptCenter sign-in link in the STAGING QA runbook.")
        end
    end)

    local function complete(revokeIfClosed)
        status("Successfully signed in!")
        task.wait(0.55)
        if not canContinue() then
            if revokeIfClosed and type(client.logout) == "function" then pcall(client.logout) end
            return
        end
        ready = true
        screen:Destroy()
    end

    local function pairAccount()
        status("Generating pairing code...")
        local ok, pair, reason = pcall(client.begin)
        if not ok or type(pair) ~= "table" or type(pair.code) ~= "string" or type(pair.expiresAt) ~= "number" then
            return messages[ok and reason] or messages.unavailable
        end
        pendingPair = pair
        if not canContinue() then return messages.cancelled end
        if pair.expiresAt <= os.time() then return "Pairing code expired." end
        bpair.Text = pair.code

        local verifying = false
        task.spawn(function()
            while canContinue() and pendingPair == pair and not verifying do
                local remaining = math.max(0, math.ceil(pair.expiresAt - os.time()))
                status(("Waiting for approval...\n%d:%02d remaining"):format(math.floor(remaining / 60), remaining % 60))
                if remaining == 0 then return end
                task.wait(1)
            end
        end)
        local function showVerification()
            if canContinue() then
                verifying = true
                status("Verifying your session...")
            end
        end

        while canContinue() and pair.expiresAt > os.time() do
            task.wait(math.min(3, pair.expiresAt - os.time()))
            if not canContinue() or pair.expiresAt <= os.time() then break end
            local checked, response, failure = pcall(client.poll, pair, false, canContinue, showVerification)
            if not canContinue() then return messages.cancelled end
            if checked and response and response.state == "ready" then
                -- The native client verifies before returning ready. The optional
                -- Studio adapter independently checks its server session before starting Loader.
                if type(client.profile) == "function" and not client.profile() then
                    return messages.session_expired
                end
                complete(true)
                return
            end
            if checked and failure == "session_expired" then return "Pairing code expired." end
            if not checked or not response or response.state ~= "pending" then
                return messages[checked and failure] or messages.unavailable
            end
        end
        return canContinue() and "Pairing code expired." or messages.cancelled
    end

    local function attemptLogin()
        if type(client.hasSession) ~= "function" or not client.hasSession() then return pairAccount() end
        status("Verifying your session...")
        local profile, reason = client.refresh()
        if not canContinue() then return messages.cancelled end
        if not profile then return messages[reason] or messages.unavailable end
        complete(false)
    end

    gb.Activated:Connect(function()
        if busy or not canContinue() then return end
        if testerPreview then status(messages.tester_preview_only); return end
        if not hasTransport then status(messages.transport_unavailable); return end
        busy = true
        gb.Interactable = false
        task.spawn(function()
            if not canContinue() then busy = false; return end
            local ok, message = pcall(attemptLogin)
            if pendingPair then
                if type(client.cancelPair) == "function" then pcall(client.cancelPair, pendingPair) end
                pendingPair = nil
            end
            busy = false
            if canContinue() then
                bpair.Text = ""
                status((ok and message) or messages.unavailable)
                gb.Interactable = true
            end
        end)
    end)

    status(testerPreview and messages.tester_preview_only
        or (hasTransport and (messages[initialStatus] or messages.no_session) or messages.transport_unavailable))
    screen.Parent = guiParent
    refreshInstructionSize()
    fitLoginPanel()
    while canContinue() or busy do task.wait(0.2) end
    return ready
end

if typeof(script) == "Instance" then
    if script:IsA("ModuleScript") then return openLogin end
    if script:IsA("LocalScript") then return openLogin({ testerPreview = true }) end
end
return openLogin(...)
