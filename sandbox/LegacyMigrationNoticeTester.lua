-- Legacy Account Migration TESTER PREVIEW. Synthetic, client-side UI only.
-- The WarningUI renderer and local queue come from LoaderMainPreview.lua.
-- The isolated PlayerGui mount, touch events and scrollable message support standalone mobile QA.
local player = game:GetService("Players").LocalPlayer
if not player or player.UserId ~= 8728964745 then return end

local playerGui = player:WaitForChild("PlayerGui", 5)
if not playerGui or playerGui:FindFirstChild("LegacyMigrationNoticeTester") then return end

local function newWarningUI(parent, now)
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
    -- =====END FUNCTION UISTROKE=====

    -- ====FUNCTION UIGRADIENT===== Example: Gradient(parent, rotation, offsetX, offsetY, {...}, {...})
    local function Gradient(parent, rotation, offsetX, offsetY, colors, transparencies)
        local grad = parent:FindFirstChildOfClass("UIGradient") or Instance.new("UIGradient")

        grad.Rotation = rotation or 0
        grad.Offset = Vector2.new(offsetX or 0, offsetY or 0)

        -- Color
        local colorKeypoints = {}

        if not colors or #colors == 0 then
            colorKeypoints = {
                ColorSequenceKeypoint.new(0, Color3.new(1,1,1)),
                ColorSequenceKeypoint.new(1, Color3.new(1,1,1))
            }
        elseif #colors == 1 then
            colorKeypoints = {
                ColorSequenceKeypoint.new(0, colors[1]),
                ColorSequenceKeypoint.new(1, colors[1])
            }
        else
            for i, c in ipairs(colors) do
                local t = (i-1) / (#colors-1)
                table.insert(colorKeypoints, ColorSequenceKeypoint.new(t, c))
            end
        end

        grad.Color = ColorSequence.new(colorKeypoints)


        -- Transparency
        local transparencyKeypoints = {}

        if not transparencies or #transparencies == 0 then
            transparencyKeypoints = {
                NumberSequenceKeypoint.new(0, 0),
                NumberSequenceKeypoint.new(1, 0)
            }
        elseif #transparencies == 1 then
            transparencyKeypoints = {
                NumberSequenceKeypoint.new(0, transparencies[1]),
                NumberSequenceKeypoint.new(1, transparencies[1])
            }
        else
            for i, tValue in ipairs(transparencies) do
                local t = (i-1) / (#transparencies-1)
                table.insert(
                    transparencyKeypoints,
                    NumberSequenceKeypoint.new(t, tValue)
                )
            end
        end

        grad.Transparency = NumberSequence.new(transparencyKeypoints)

        grad.Parent = parent
        return grad
    end
    -- =====END FUNCTION UIGRADIENT=====

    local tweenService = game:GetService("TweenService")
    local tweenStyle = {
        Linear = Enum.EasingStyle.Linear,
        Sine = Enum.EasingStyle.Sine,
        Back = Enum.EasingStyle.Back,
        Quad = Enum.EasingStyle.Quad,
        Quart = Enum.EasingStyle.Quart,
        Quint = Enum.EasingStyle.Quint,
        Bounce = Enum.EasingStyle.Bounce,
        Elastic = Enum.EasingStyle.Elastic,
        Exponential = Enum.EasingStyle.Exponential,
        Circular = Enum.EasingStyle.Circular,
        Cubic = Enum.EasingStyle.Cubic
    }

    local function Tween(obj, propertie, time, style)
        local properties = propertie or {}

        local selectedStyle = tweenStyle[style] or style or Enum.EasingStyle.Quad

        local tweenInfo = TweenInfo.new(
            time or 0.5,
            selectedStyle,
            Enum.EasingDirection.Out
        )

        local tween = tweenService:Create(obj, tweenInfo, properties)
        tween:Play()
        return tween
    end

    local gui = Instance.new("ScreenGui")
    gui.Name = "LegacyMigrationNoticeTesterWarning"
    gui.ResetOnSpawn = false
    gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
    gui.DisplayOrder = 101
    gui.Parent = parent

    local hr = Instance.new("Frame")
    hr.Name = "Holder"
    hr.Size = UDim2.new(1,0,1,0)
    hr.BackgroundTransparency = 1
    hr.BackgroundColor3 = Color3.new(0,0,0)
    hr.Parent = gui
    local layout = ListLayout(hr, 0,0,"HCenter","VCenter","SLayout","FillV")

    local state = { queue = {}, active = nil, information = {}, dead = false, scripts = {} }

    local function pop(ntitle, ndes, nbtn1, twoButtons, nbtn2, onClose, onPrimary, onSecondary, compact)
      local frmbtn = twoButtons == true

      local frm = Instance.new("Frame")
      frm.Name = "PopUp"
      layout.VerticalAlignment = compact and Enum.VerticalAlignment.Bottom or Enum.VerticalAlignment.Center
      local function fit()
        local viewport = hr.AbsoluteSize
        local width = math.min(compact and 420 or 570, math.max(0, viewport.X - 24))
        local available = math.max(0, viewport.Y - 16)
        local height = compact and math.min(206, math.floor(available * 0.7))
          or math.min(450, math.max(206, math.floor(available * 0.64)))
        frm.Size = UDim2.fromOffset(width, math.min(height, available))
      end
      local resize = hr:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
      frm.Destroying:Connect(function() resize:Disconnect() end)
      fit()
      frm.BackgroundColor3 = Color3.fromRGB(0,0,25)
      frm.BorderMode = Enum.BorderMode.Inset
      frm.BorderSizePixel = 5
      frm.Parent = hr
      Corner(0,8,frm)
      local frmStroke = Stroke(frm, "ASMBorder",255,255,255,"LJMRound",5,0)
      local frmGra = Gradient(frmStroke, 0,0,0,
          {Color3.new(1,1,0),Color3.new(0,1,1)})

      local frmsca = Instance.new("UIScale")
      frmsca.Scale = 0.01
      frmsca.Parent = frm

      local credit = Instance.new("TextLabel")
      credit.Name = "Label"
      credit.Position = UDim2.new(0.55, 0, 0, 2)
      credit.Size = UDim2.new(0.43, 0, 0, 16)
      credit.TextScaled = false
      credit.TextSize = 10
      credit.TextXAlignment = Enum.TextXAlignment.Right
      credit.BackgroundTransparency = 1
      credit.TextColor3 = Color3.new(1,1,1)
      credit.Text = 'Gui by <b><font color="rgb(0,255,255)">Arc</font><font color="rgb(255,255,0)">Script</font>&apos; Dev</b>'
      credit.RichText = true
      credit.Parent = frm

      local title = Instance.new("TextLabel")
      title.Name = "Title"
      title.Size = UDim2.new(1,0,0,42)
      title.Position = UDim2.new(0,0,0,14)
      title.BackgroundTransparency = 1
      title.TextColor3 = Color3.new(1,1,1)
      title.BorderMode = Enum.BorderMode.Inset
      title.BorderSizePixel = 8
      title.Text = tostring(ntitle or "Unknown Warning")
      title.TextScaled = true
      title.RichText = false -- server-supplied text must never be parsed as markup
      title.Parent = frm

      local line = Instance.new("Frame")
      line.Name = "Line"
      line.Size = UDim2.new(1,0,0,1)
      line.BackgroundColor3 = Color3.new(1,1,1)
      line.Position = UDim2.new(0,0,0,56)
      line.Parent = frm

      local message = Instance.new("ScrollingFrame")
      message.Name = "MessageScroll"
      message.Size = UDim2.new(1,-16,1,-122)
      message.Position = UDim2.new(0,8,0,62)
      message.BackgroundTransparency = 1
      message.BorderSizePixel = 0
      message.CanvasSize = UDim2.new()
      message.AutomaticCanvasSize = Enum.AutomaticSize.Y
      message.ScrollBarThickness = 4
      message.ScrollingDirection = Enum.ScrollingDirection.Y
      message.Parent = frm

      local des = Instance.new("TextLabel")
      des.Name = "Description"
      des.Size = UDim2.new(1,-5,0,0)
      des.AutomaticSize = Enum.AutomaticSize.Y
      des.BackgroundTransparency = 1
      des.TextColor3 = Color3.new(1,1,1)
      des.BorderMode = Enum.BorderMode.Inset
      des.BorderSizePixel = 8
      des.Text = tostring(ndes or "This a blank message for the example.\nThis is from the server by moderator or client saying:\n\nHello, World.")
      des.TextWrapped  = true
      --des.TextScaled = true
      des.TextSize = 15
      des.TextYAlignment = Enum.TextYAlignment.Top
      des.RichText = false
      des.Parent = message

      local tap = Instance.new("Frame")
      tap.Name = "Tab"
      tap.Size = UDim2.new(1,0,0,55)
      tap.Position = UDim2.new(0,0,1,-55)
      tap.BackgroundTransparency = 1
      tap.BorderMode = Enum.BorderMode.Inset
      tap.BorderSizePixel = 5
      tap.Parent = frm

      local btn = Instance.new("TextButton")
      btn.Name = "Button1"
      btn.Size = UDim2.new(1,-1,0,45)
      btn.BackgroundColor3 = Color3.fromRGB(0,85,255)
      btn.BorderMode = Enum.BorderMode.Inset
      btn.BorderSizePixel = 8
      btn.TextColor3 = Color3.new(1,1,1)
      btn.TextScaled = true
      btn.Text = tostring(nbtn1 or "Button1")
      btn.Parent = tap
      Corner(0,8,btn)

      local btn2 = Instance.new("TextButton")
      btn2.Name = "Button2"
      btn2.Size = UDim2.new(0.5,-1,0,45)
      btn2.Position = UDim2.new(1/2,1,0,0)
      btn2.BackgroundColor3 = Color3.fromRGB(0,85,255)
      btn2.BorderMode = Enum.BorderMode.Inset
      btn2.BorderSizePixel = 8
      btn2.TextColor3 = Color3.new(1,1,1)
      btn2.TextScaled = true
      btn2.Text = tostring(nbtn2 or "Button2")
      btn2.Visible = frmbtn
      btn2.Parent = tap
      Corner(0,8,btn2)

      if frmbtn == true then
        btn.Size = UDim2.new(0.5,-1,0,45)
        btn.BackgroundColor3 = Color3.new(1,1,1)
        btn.TextColor3 = Color3.new(0,0,0)
        btn2.Visible = true
      end

      local closing = false
      local function dismiss()
        if closing then return end
        closing = true
        Tween(frmsca, {Scale = 0.01}, 0.2, "Quad")
        Tween(hr, {BackgroundTransparency = 1}, 0.2, "Quad")
        task.delay(0.21, function()
          if frm and frm.Parent then frm:Destroy() end
          if type(onClose) == "function" then onClose() end
        end)
      end

      btn.Activated:Connect(function()
        if closing or state.dead then return end
        if type(onPrimary) == "function" then
          local ok, value = pcall(onPrimary)
          if not ok then warn("[WarningUI] Primary callback:", value) end
          if ok and value == false then return end
        end
        dismiss()
      end)
      btn2.Activated:Connect(function()
        if closing or state.dead then return end
        if type(onSecondary) == "function" then
          local ok, value = pcall(onSecondary)
          if not ok then warn("[WarningUI] Secondary callback:", value) end
          if ok and value == false then return end
        end
        dismiss()
      end)

      task.spawn(function()
        while frm and frm.Parent and not closing do
          frmGra.Rotation = (frmGra.Rotation + 4) % 360
          task.wait(0.05)
        end
      end)

      Tween(hr, {BackgroundTransparency = compact and 1 or 0.2}, 0.2)
      Tween(frmsca, {Scale = 1}, 0.2, "Bounce")
      return { close = dismiss, frame = frm }
    end

    local api = {}

    function api.registerScript(id, fn)
      if type(id) ~= "string" or not id:match("^[%a][%w_-]*$") or #id > 64 then
        return false, "Invalid script ID"
      end
      if type(fn) ~= "function" then return false, "Expected Luau function" end
      state.scripts[id] = fn
      return true
    end

    local function makeButtonCallback(entry, source, slot)
      local isPrimary = slot == 1
      local action = entry[isPrimary and "primaryAction" or "secondaryAction"] or "ExitUI"
      local scriptId = entry[isPrimary and "primaryScriptId" or "secondaryScriptId"]
      local localFunction = entry[isPrimary and "primaryScript" or "secondaryScript"]
      local legacy = entry[isPrimary and "onPrimary" or "onSecondary"]
      if action == "ExitUI" then
        -- Legacy client callback remains supported for old integrations.
        if source == "client" and type(legacy) == "function" then return legacy end
        return nil
      end
      if action ~= "RequireScript" then return nil end
      if source == "client" and type(localFunction) == "function" then
        return function() return localFunction(entry) end
      end
      if type(scriptId) ~= "string" then return nil end
      return function()
        local handler = state.scripts[scriptId]
        if type(handler) ~= "function" then
          warn("[WarningUI] Unregistered button script: " .. tostring(scriptId))
          return nil -- allow popup to close; don't trap the player
        end
        return handler(entry)
      end
    end

    local function showNext()
      if state.dead or state.active or #state.queue == 0 then return end
      local entry = table.remove(state.queue, 1)
      while entry and entry.expiresAt and entry.expiresAt <= now() do
        entry = table.remove(state.queue, 1)
      end
      if not entry then return end
      state.active = pop(entry.title, entry.description, entry.primaryLabel,
          entry.secondaryLabel ~= nil, entry.secondaryLabel,
          function()
            state.active = nil
            if not state.dead then task.defer(showNext) end
          end, entry.onPrimary, entry.onSecondary, entry.compact)
      state.active.clientKey = entry.clientKey
    end

    local function queueWarning(entry, source)
      if state.dead or type(entry) ~= "table" then return false, "Invalid warning" end
      if #state.queue >= 20 then return false, "Warning queue is full" end
      local prefix = source == "server" and "SERVER" or "CLIENT"
      local title = source == "information" and tostring(entry.title)
        or ("[" .. prefix .. "] " .. tostring(entry.title or "Warning"))
      local description = tostring(entry.description or entry.message or "")
      if description == "" then return false, "Message is empty" end
      -- For local client callbacks the function is supplied directly in Luau.
      -- For server notices only a registered script ID can run on button click.
      local action1 = entry.primaryAction or "ExitUI"
      local action2 = entry.secondaryAction or "ExitUI"
      if (action1 ~= "ExitUI" and action1 ~= "RequireScript") or
         (action2 ~= "ExitUI" and action2 ~= "RequireScript") then
        return false, "Invalid button action"
      end
      if source == "server" then
        if action1 == "RequireScript" and type(entry.primaryScriptId) ~= "string" then
          return false, "Button1 script ID required"
        end
        if entry.secondaryLabel and action2 == "RequireScript" and type(entry.secondaryScriptId) ~= "string" then
          return false, "Button2 script ID required"
        end
      elseif action1 == "RequireScript" and type(entry.primaryScript) ~= "function" and
        (type(entry.primaryScriptId) ~= "string" or not state.scripts[entry.primaryScriptId]) then
        return false, "Button1 Luau function required"
      elseif entry.secondaryLabel and action2 == "RequireScript" and
        type(entry.secondaryScript) ~= "function" and
        (type(entry.secondaryScriptId) ~= "string" or not state.scripts[entry.secondaryScriptId]) then
        return false, "Button2 Luau function required"
      end
      local key = source == "client" and entry.clientKey or nil
      local item = {
        clientKey = key,
        expiresAt = source == "information" and entry.expiresAt or nil,
        compact = source == "client" and entry.compact == true,
        title = title:sub(1, 120),
        description = description:sub(1, 1500),
        primaryLabel = tostring(entry.primaryLabel or "OK"):sub(1, 32),
        secondaryLabel = entry.secondaryLabel and tostring(entry.secondaryLabel):sub(1, 32) or nil,
        onPrimary = makeButtonCallback(entry, source, 1),
        onSecondary = entry.secondaryLabel and makeButtonCallback(entry, source, 2) or nil
      }
      table.insert(state.queue, key and 1 or #state.queue + 1, item)
      showNext()
      return true
    end

    -- Client warnings are local; they work without any network request.
    function api.showClient(data)
      return queueWarning(data, "client")
    end

    function api.showInformation(data)
      if type(data) ~= "table" or data.category ~= "Legacy Account Migration"
        or data.id ~= "legacy-account-migration-v1" or type(data.expiresAt) ~= "number"
        or data.expiresAt <= now() then return false, "Invalid or expired information" end
      if state.information[data.id] then return false, "Already queued this session" end
      if type(data.primaryScriptId) ~= "string" or not state.scripts[data.primaryScriptId] then
        return false, "Registered callback required"
      end
      local ok, reason = queueWarning({
        title = data.title,
        description = data.description,
        primaryLabel = data.primaryLabel,
        secondaryLabel = data.secondaryLabel,
        primaryAction = "RequireScript",
        primaryScriptId = data.primaryScriptId,
        expiresAt = data.expiresAt,
      }, "information")
      if ok then state.information[data.id] = true end
      return ok, reason
    end

    function api.dismissClient(key)
      if type(key) ~= "string" then return end
      for i = #state.queue, 1, -1 do
        if state.queue[i].clientKey == key then table.remove(state.queue, i) end
      end
      if state.active and state.active.clientKey == key then state.active.close() end
    end

    function api.destroy()
        if state.dead then return end
        state.dead = true
        table.clear(state.queue)
        gui:Destroy()
        state.active = nil
    end

    return api
end

local controls = Instance.new("ScreenGui")
controls.Name = "LegacyMigrationNoticeTester"
controls.ResetOnSpawn = false
controls.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
controls.DisplayOrder = 100
controls.Parent = playerGui

local panel = Instance.new("ScrollingFrame")
panel.Name = "PreviewControls"
panel.Size = UDim2.new(1,-16,1,-16)
panel.Position = UDim2.fromOffset(8,8)
panel.CanvasSize = UDim2.new()
panel.AutomaticCanvasSize = Enum.AutomaticSize.Y
panel.ScrollBarThickness = 4
panel.ScrollingDirection = Enum.ScrollingDirection.Y
panel.BackgroundColor3 = Color3.fromRGB(25,35,51)
panel.Parent = controls
local limit = Instance.new("UISizeConstraint")
limit.MaxSize = Vector2.new(340,600)
limit.Parent = panel

local padding = Instance.new("UIPadding")
padding.PaddingLeft = UDim.new(0,8)
padding.PaddingRight = UDim.new(0,8)
padding.PaddingTop = UDim.new(0,8)
padding.PaddingBottom = UDim.new(0,8)
padding.Parent = panel

local layout = Instance.new("UIListLayout")
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Padding = UDim.new(0,5)
layout.Parent = panel

local order = 0
local function textRow(class, name, text, height)
    order += 1
    local row = Instance.new(class)
    row.Name = name
    row.Text = text
    row.TextSize = 15
    row.TextColor3 = Color3.new(1,1,1)
    row.TextWrapped = true
    row.BackgroundTransparency = class == "TextLabel" and 1 or 0
    row.BackgroundColor3 = Color3.fromRGB(39,63,91)
    row.Size = UDim2.new(1,-5,0,height)
    if class == "TextLabel" and height == 0 then
        row.AutomaticSize = Enum.AutomaticSize.Y
        row.TextXAlignment = Enum.TextXAlignment.Left
    end
    row.LayoutOrder = order
    row.Parent = panel
    return row
end

local function button(name, label, callback)
    textRow("TextButton", name, label, 44).Activated:Connect(callback)
end

textRow("TextLabel", "PreviewLabel", "TESTER PREVIEW · Synthetic data only", 32)
local status = textRow("TextLabel", "PreviewStatus", "", 0)

-- Fixtures describe states. They carry no account identifiers or credentials.
local eligible = {historicalParticipant = true}
local scenario = eligible
local timeOffset = 0
local function previewNow()
    return os.time() + timeOffset
end
local ui = newWarningUI(playerGui, previewNow)
local destination = textRow("TextLabel", "MockMigration", "", 0)
destination.Visible = false
local function showDestination()
    destination.Text = "TESTER PREVIEW · Migration interface opened (simulated). No credentials or permissions granted."
    destination.Visible = true
    status.Text = "Upgrade My Account handoff simulated."
end
local function registerCallback()
    ui.registerScript("PreviewMigration", showDestination)
end
registerCallback()

local function showUpgrade(expiresIn)
    if scenario.excluded then
        status.Text = "Synthetic test account excluded. No notice queued."
        return
    end
    if scenario.migrated then
        status.Text = "Synthetic account already migrated. No notice queued."
        return
    end
    if not scenario.historicalParticipant then
        status.Text = "Synthetic account did not participate. No notice queued."
        return
    end
    local queued, reason = ui.showInformation({
        id = "legacy-account-migration-v1",
        category = "Legacy Account Migration",
        title = "Account Upgrade",
        description = "ExperienceSettings is upgrading to a new account system!\n\n"
            .. "Eligible legacy Leaderboard participants can preserve their existing Usage Time and unlock a special achievement.\n\n"
            .. "Achievement: Legacy Account\n"
            .. "Description: Accounts that previously used the old system are now being upgraded to the new system.",
        primaryLabel = "Upgrade My Account",
        secondaryLabel = "Remind Me Later",
        primaryScriptId = "PreviewMigration",
        expiresAt = previewNow() + (expiresIn or 300),
    })
    status.Text = queued and "Account Upgrade queued. Dismiss any earlier policy warning first."
        or ("No duplicate notice. " .. tostring(reason))
end

button("ShowUpgrade", "Show Account Upgrade", showUpgrade)
local function showPolicy(expireNotice)
    -- Keep one active/queued fixture policy, with the same keyed queue priority.
    ui.dismissClient("fixture-policy")
    ui.showClient({
        clientKey = "fixture-policy",
        title = "Policy Warning Preview",
        description = "Synthetic policy warning for queue testing. No restriction is applied.",
        primaryLabel = "Dismiss Policy Preview",
        onPrimary = expireNotice and function()
            timeOffset += 300
            status.Text = "The queued notice expired. Dismissing the policy warning should leave the preview closed."
        end or nil,
        compact = true,
    })
    status.Text = "Policy warning queued. Tap Show Account Upgrade before dismissing it."
end
button("SimulatePolicy", "Simulate an existing policy warning", function()
    showPolicy(false)
end)
button("SimulatePriority", "Test policy priority and upgrade queue", function()
    showPolicy(false)
    showUpgrade()
end)
button("SimulateExpiry", "Test queued notice expiry", function()
    showPolicy(true)
    showUpgrade(30)
end)
local function selectFixture(fixture, message)
    scenario = fixture
    destination.Visible = false
    status.Text = message
end
button("SelectEligible", "Simulate an eligible legacy participant", function()
    selectFixture(eligible, "Eligible fixture selected. Tap Show Account Upgrade.")
end)
button("SelectZeroUsage", "Simulate a participant with zero Usage Time", function()
    selectFixture({historicalParticipant = true, usageSeconds = 0}, "Eligible fixture selected with 0 seconds of Usage Time.")
end)
button("SelectOutsideTop50", "Simulate a participant outside Top 50", function()
    selectFixture({historicalParticipant = true, rank = 57}, "Eligible fixture selected at historical rank 57.")
end)
button("SelectNonParticipant", "Simulate a non-participant", function()
    selectFixture({}, "Non-participant fixture selected.")
end)
button("SelectExcluded", "Simulate an excluded test account", function()
    selectFixture({historicalParticipant = true, excluded = true}, "Excluded test account fixture selected.")
end)
button("SelectMigrated", "Simulate an already migrated account", function()
    selectFixture({historicalParticipant = true, migrated = true}, "Already migrated fixture selected.")
end)
button("ResetPreview", "Reset Preview Session", function()
    ui.destroy()
    timeOffset = 0
    ui = newWarningUI(playerGui, previewNow)
    registerCallback()
    panel.CanvasPosition = Vector2.new()
    selectFixture(eligible, "Preview session reset. Eligible fixture selected.")
end)

status.Text = "Eligible fixture selected. Tap Show Account Upgrade."
