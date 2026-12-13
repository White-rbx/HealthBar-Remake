-- Test-host wrapper only. No changes to the Arcsen application or its UI.
-- The owner supplies an empty authorized local PlayerGui GuiObject.
local Acceptance=if script then require(script.Parent.NativeAcceptance) else require("./NativeAcceptance")
local C={}
C.__index=C
local forbidden={"approvedMedia","approvedImages","approvedIcons","storage","seedSnapshot","restoreOnMount","publicTransport","downloadSink","assetSearchAdapter","mediaAdapter","nativeMediaAuthorized","boopAudio","drawingAdapter","explorerSnapshot","filePicker","clipboard","hereChat","memoryAuthorize","memoryAccount","topBar"}
local blocked={"public-read","download","asset-search","decal-resolve","provider-search","play-media","preview-image","drawing","host-explore"}
function C.fixtureOnly(app)
    if type(app)~="table" or type(app.options)~="table" or type(app.sandbox)~="table" then return false end
    local p=app.options.provider
    if type(p)~="table" or p.kind~="fixture" or p.id~="native-acceptance-local" or p.defaultModel~="local-fixture" then return false end
    for _,name in ipairs(forbidden) do
        if app.options[name]~=nil and app.options[name]~=false then return false end
    end
    for _,op in ipairs(blocked) do if app.sandbox:eligible(op) then return false end end
    local s=app:getSettings()
    for _,name in ipairs({"URLConnection","AllowDownloadFile","AllowAssetSearch","AllowMedia","MascotSoundEnabled","AllowDrawing"}) do
        if s[name]~=false then return false end
    end
    return true
end
-- Smoke is opt-in before mount. No existing app is closed, reset or replaced.
function C.start(Arcsen,host,Registry,runSmokeFirst,delay)
    if not host or not host:IsA("GuiObject") or #host:GetChildren()~=0 then return nil,"QA_HOST_NOT_EMPTY_OR_INVALID" end
    local results={}
    if runSmokeFirst==true then
        local ok,records=pcall(Acceptance.runSmoke,Arcsen,host,Registry)
        if not ok or type(records)~="table" then return nil,"NATIVE_SMOKE_FAILED",results end
        results=records
        if #records~=8 or #host:GetChildren()~=0 then return nil,"NATIVE_SMOKE_INCOMPLETE",results end
        for _,r in ipairs(records) do if r.status~="PASS" then return nil,"NATIVE_SMOKE_NOT_PASS",results end end
    end
    local ok,app,why=pcall(Acceptance.mountFixture,Arcsen,host,delay)
    if not ok or not app then return nil,"FIXTURE_MOUNT_FAILED",results end
    local valid,isolated=pcall(C.fixtureOnly,app)
    if not valid or not isolated then
        pcall(app.destroy,app)
        return nil,"FIXTURE_ISOLATION_FAILED",results
    end
    return setmetatable({app=app,closed=false},C),nil,results
end
-- Original-first startup: no sample chats/projects or pre-enabled artwork.
function C.startOriginal(Arcsen,host,delay,adoptRoot)
    if not host or not host:IsA("GuiObject") or #host:GetChildren()~=0 then return nil,"QA_HOST_NOT_EMPTY_OR_INVALID",{} end
    local ok,app=pcall(Acceptance.mountOriginal,Arcsen,host,delay,adoptRoot)
    if not ok or not app then return nil,"ORIGINAL_MOUNT_FAILED",{} end
    local valid,isolated=pcall(C.fixtureOnly,app)
    if not valid or not isolated then pcall(app.destroy,app);return nil,"FIXTURE_ISOLATION_FAILED",{} end
    return setmetatable({app=app,closed=false,original=true},C),nil,{}
end
function C:open()
    if self.closed then return false,"QA_STOPPED" end
    return self.app:open()
end
function C:hide()
    if self.closed then return false,"QA_STOPPED" end
    return self.app:close()
end
function C:destroy()
    if self.closed then return end
    self.closed=true
    self.app:destroy()
end
return C
