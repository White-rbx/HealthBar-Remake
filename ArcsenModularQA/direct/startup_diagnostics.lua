-- Direct LocalScript startup gate. The two checks are independent; diagnostic
-- attributes are observations only, never grants. The private numeric allowlist
-- lives in the authorized server's PrivateQAIdentity configuration.
local function testerIdentity()
    local ok,player,code=pcall(function()
        local p=game:GetService("Players").LocalPlayer
        if typeof(p)~="Instance" or not p:IsA("Player") then return nil,"QA_IDENTITY_PLAYER_REQUIRED" end
        local id=p.UserId
        if type(id)~="number" or id<1 or id>9007199254740991 or id%1~=0 then
            return p,"QA_IDENTITY_USERID_INVALID"
        end
        local allowed=p:GetAttribute("ArcsenPrivateQAAuthorized")
        if allowed==true then return p,"QA_IDENTITY_VERIFIED" end
        if allowed==false then return p,"QA_TESTER_NOT_AUTHORIZED" end
        return p,"QA_IDENTITY_SERVER_PENDING"
    end)
    if not ok then return nil,"QA_IDENTITY_UNAVAILABLE" end
    return player,code
end

-- No WaitForChild and no discovery outside this LocalScript's owned host.
-- Check compatibility and authorization independently of tester identity.
local function startupHost(entry)
    local ok,ctx,code,detail=pcall(function()
        local root=entry.Parent
        if not root or not root:IsA("ScreenGui") then return nil,"QA_SCREEN_APPROVAL_REQUIRED","LocalScript.Parent must be an approved ScreenGui" end
        if root:GetAttribute("PrivateQAApproved")~=true then return nil,"QA_SCREEN_APPROVAL_REQUIRED","ScreenGui.PrivateQAApproved is not true" end
        local native=root.Name=="ExperienceSettings"
        local mode=root:GetAttribute("ProviderMode") or "Fixture"
        local host,button,menu,holder,top
        if native then
            if root:GetAttribute("NativeArcsenHost")~=true then return nil,"QA_NATIVE_SCREEN_APPROVAL_REQUIRED","ScreenGui.NativeArcsenHost is not true" end
            if mode~="Fixture" then return nil,"QA_ORIGINAL_FIXTURE_ONLY","Original native mode is Fixture only" end
            menu=root:FindFirstChild("Menu")
            if not menu or not menu:IsA("GuiObject") then return nil,"QA_NATIVE_HIERARCHY_REQUIRED","Menu (GuiObject)" end
            host=menu:FindFirstChild("ChatGPT")
            if not host or not host:IsA("Frame") then return nil,"QA_NATIVE_HIERARCHY_REQUIRED","Menu.ChatGPT (empty Frame)" end
            top=menu:FindFirstChild("TopBar")
            holder=top and top:FindFirstChild("Holder")
            button=holder and holder:FindFirstChild("z8_ChatGPT")
            if not top or not holder or not button or not button:IsA("GuiButton") then
                return nil,"QA_NATIVE_HIERARCHY_REQUIRED","Menu.TopBar.Holder.z8_ChatGPT (GuiButton)"
            end
        else
            host=root:FindFirstChild("Host");button=root:FindFirstChild("OpenQA")
            if not host or not host:IsA("GuiObject") then return nil,"QA_HOST_CONTROLS_REQUIRED","Host (GuiObject)" end
            if not button or not button:IsA("GuiButton") then return nil,"QA_HOST_CONTROLS_REQUIRED","OpenQA (GuiButton)" end
        end
        local smoke=not native and root:GetAttribute("RunSmokeFirst")==true
        local original=native or mode=="Fixture" and not smoke and root:GetAttribute("SeedFixtures")~=true
        local why=preflight(host,{authorized=true,mode=mode,originalSession=original,adoptRoot=native,runSmokeFirst=smoke})
        if why then return nil,why,"Host preflight rejected initialization" end
        return {root=root,host=host,button=button,menu=menu,holder=holder,top=top,native=native,mode=mode},"QA_HOST_AUTHORIZED","Host preflight passed"
    end)
    if not ok then return nil,"QA_HOST_PREFLIGHT_FAILED","Host preflight unavailable" end
    return ctx,code,detail
end

local function startupReport(entry,state,identity,host,code,detail)
    -- Set state last so an observing host never sees Ready before both results.
    pcall(function()
        entry:SetAttribute("ArcsenQATesterStatus",identity)
        entry:SetAttribute("ArcsenQAHostStatus",host)
        entry:SetAttribute("ArcsenQAStartupCode",code)
        entry:SetAttribute("ArcsenQAStartupState",state)
    end)
    local message="Arcsen "..state.." • "..code.."\nTester: "..identity.."\nHost: "..host
    if detail and detail~="" then message=message.."\n"..detail end
    pcall(function()
        local root=entry.Parent
        local label=root and root:IsA("ScreenGui") and root:FindFirstChild("QAStatus")
        if label and label:IsA("TextLabel") then
            label.Text=message
            if state=="Failed" or state=="Stopped" then label.Visible=true end
        end
    end)
    if state=="Ready" then print("[ Arcsen ] Ready. "..identity.." / "..host)
    elseif state=="Failed" or state=="Stopped" then warn("[ Arcsen ] "..message) end
end

local function launchVerifiedLocalScript(entry)
    startupReport(entry,"Starting","QA_IDENTITY_CHECKING","QA_HOST_CHECKING","QA_STARTING")
    local initialParent=entry.Parent
    local player,identity=testerIdentity()
    local ctx,host,detail=startupHost(entry)
    -- Allow at most two seconds for the server's replicated tester decision.
    -- Explicit denial never waits. Host compatibility is checked even when the
    -- identity is denied or missing; it is never inferred from a username.
    for _=1,10 do
        if identity~="QA_IDENTITY_SERVER_PENDING" and identity~="QA_IDENTITY_PLAYER_REQUIRED" then break end
        if entry.Parent~=initialParent or not initialParent then break end
        task.wait(.2)
        player,identity=testerIdentity()
    end
    ctx,host,detail=startupHost(entry)
    if identity=="QA_IDENTITY_SERVER_PENDING" then identity="QA_IDENTITY_SERVER_UNAVAILABLE" end
    if entry.Parent~=initialParent then
        startupReport(entry,"Failed",identity,"QA_HOST_OWNERSHIP_CHANGED","QA_HOST_OWNERSHIP_CHANGED")
        return nil,"QA_HOST_OWNERSHIP_CHANGED"
    end
    if not ctx or identity~="QA_IDENTITY_VERIFIED" then
        local failure=not ctx and host or identity
        startupReport(entry,"Failed",identity,host,failure,detail)
        return nil,failure
    end
    local mounted,controller,why,release=pcall(launchOwnedLocalScript,entry)
    if not mounted or not controller then
        local failure=mounted and type(why)=="string" and why or "QA_START_FAILED"
        startupReport(entry,"Failed",identity,host,failure,"Initialization did not complete")
        return nil,failure
    end
    local scope=feature_Cleanup.new()
    local ended=false
    local function sessionHost()
        local ok,allowed=pcall(function()
            local pg=player:FindFirstChildOfClass("PlayerGui")
            if not pg or entry.Parent~=ctx.root or not ctx.root:IsDescendantOf(pg) then return false end
            if ctx.root:GetAttribute("PrivateQAApproved")~=true or (ctx.root:GetAttribute("ProviderMode") or "Fixture")~=ctx.mode then return false end
            if ctx.mode=="Live" and ctx.root:GetAttribute("PrivateQALiveApproved")~=true then return false end
            if ctx.native then
                return ctx.root:GetAttribute("NativeArcsenHost")==true and ctx.menu.Parent==ctx.root
                    and ctx.host.Parent==ctx.menu and ctx.top.Parent==ctx.menu and ctx.holder.Parent==ctx.top and ctx.button.Parent==ctx.holder
            end
            return ctx.host.Parent==ctx.root and ctx.button.Parent==ctx.root
        end)
        return ok and allowed and "QA_HOST_AUTHORIZED" or "QA_HOST_AUTHORIZATION_REVOKED"
    end
    local function stop(failure)
        if ended then return end
        ended=true;scope:destroy()
        pcall(function()
            if type(release)=="function" then release() elseif type(controller.endSession)=="function" then controller:endSession() else controller:destroy() end
        end)
        local _,currentIdentity=testerIdentity()
        startupReport(entry,"Stopped",currentIdentity,sessionHost(),failure)
    end
    local function verify()
        if ended then return false end
        local current,currentIdentity=testerIdentity()
        if current~=player or currentIdentity~="QA_IDENTITY_VERIFIED" then stop("QA_TESTER_AUTHORIZATION_REVOKED");return false end
        if sessionHost()~="QA_HOST_AUTHORIZED" then stop("QA_HOST_AUTHORIZATION_REVOKED");return false end
        return true
    end
    local wired=pcall(function()
        scope:connect(player:GetAttributeChangedSignal("ArcsenPrivateQAAuthorized"),verify)
        scope:connect(player.AncestryChanged,verify)
        scope:connect(entry.Destroying,function() stop("QA_SESSION_ENDED") end)
        scope:connect(ctx.root.Destroying,function() stop("QA_SESSION_ENDED") end)
        scope:connect(ctx.host.Destroying,function() stop("QA_SESSION_ENDED") end)
        scope:connect(ctx.button.Destroying,function() stop("QA_SESSION_ENDED") end)
        for _,obj in ipairs({entry,ctx.root,ctx.host,ctx.button}) do scope:connect(obj.AncestryChanged,verify) end
        for _,name in ipairs({"PrivateQAApproved","NativeArcsenHost","ProviderMode","PrivateQALiveApproved"}) do
            scope:connect(ctx.root:GetAttributeChangedSignal(name),verify)
        end
        if ctx.native then
            for _,obj in ipairs({ctx.menu,ctx.top,ctx.holder}) do scope:connect(obj.AncestryChanged,verify) end
        end
    end)
    if not wired then
        stop("QA_STARTUP_WIRING_FAILED")
        startupReport(entry,"Failed",identity,host,"QA_STARTUP_WIRING_FAILED")
        return nil,"QA_STARTUP_WIRING_FAILED"
    end
    if not verify() then return nil,"QA_SESSION_ENDED" end
    startupReport(entry,"Ready",identity,host,"QA_READY",ctx.mode.." mode")
    return controller
end
