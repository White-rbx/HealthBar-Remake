local index=loc.SettingsIndex
local function check(name,result) assert(result,name); print("PASS",name) end
local page=inf2:FindFirstChild("SettingsPage")
local bar=page:FindFirstChild("SettingsSearchBar")
local search=bar:FindFirstChild("SearchSettings")
local clear=bar:FindFirstChild("ClearSettingsQuery")
local empty=settings:FindFirstChild("SettingsNoResults")
local count=page:FindFirstChild("SettingsSearchCount")
settings.AbsoluteWindowSize=Vector2.new(200,130)
settings.AbsoluteCanvasSize=Vector2.new(200,500)
settings.AbsoluteSize=Vector2.new(200,130)
settings.CanvasPosition=Vector2.new(0,88)
local stored,writes=nil,0
loc.API.Workspace={
    read=function() return stored end,
    write=function(_,doc)
        stored={version=doc.version,counts=table.clone(doc.counts)}
        writes+=1
    end,
}
local api=addset("API","API Settings",255,255,255)
local chat=addset("ChatSettings","Chat Settings",255,255,255)
local graphics=addset("NativeRendering","Intelligent and Native UI",255,255,255)
local account=addset("ArcScriptCenter","ArcScriptCenter",255,255,255)
local optionA=o(api,nil,"Put API here",false,false,"",false,true,"Paste API key")
optionA.Input.Text="synthetic-private-secret"
local applied=0
local optionB=o(chat,nil,"Adjust Input Text Size",false,true,"Set",false,true,"12–32",nil,function(_,source,ui)
    if source~="button" or tonumber(ui.Input.Text)~=24 then return end
    if applied==24 then return end
    applied=24
    ui.MarkUsed()
    ui.MarkUsed()
end)
local optionC=o(chat,nil,"Auto Resize Input",false,true,"Off")
local optionD=o(api,nil,"Token limit",false,false,"",false,true,"4096")
local toggle=o(graphics,nil,"Native Charts",false,true,"On")
local height=o(graphics,nil,"Native 3D Rendering",false,true,"On")
local manual=o(account,nil,"Private case receipt",false,true,"Open")
local section=Instance.new("Frame")
section.Name="Performance"
section.Parent=graphics
local heading=Instance.new("TextLabel")
heading.Text="Performance"
heading.Parent=section
index.heading(heading)
local sibling=Instance.new("TextLabel")
sibling.Text="Detail unrelated to results"
sibling.Parent=section
local menuCounter=0
local selector=o(section,nil,"Rendering Quality",false,false,"Auto",true,false,nil,function(ui)
    ui.AddSelect("Auto")
    ui.AddSelect("High")
end,function(value,source,ui)
    if source=="select" and value=="High" and menuCounter==0 then
        menuCounter+=1
        ui.MarkUsed()
    end
end,"monitor")
local nested=o(selector.Inside,nil,"Native Zoom Limits",false,false,"",false,true,nil,nil,nil,"camera")
local optional=o(section,nil,"Optional Rows",false,true,"Use")
local fallback=o(api,nil,"Unmapped sample",false,true,"Run",false,false,nil,nil,nil,"unknown-icon")
local other=Instance.new("Frame")
local noIcon=o(other,nil,"Native Charts",false,true,"On")
local explicit=o(other,nil,"Unchanged API",false,false,nil,false,true,nil,nil,nil,"camera")

index.lifecycle(true)
check("Search Settings stays above the list and shares the original settings page",
    search.PlaceholderText=="Search Settings..." and bar.Parent==settings.Parent and settings.Position.Y.Offset==42)
check("default priority is stable",api.Parent.LayoutOrder==1 and chat.Parent.LayoutOrder==2 and graphics.Parent.LayoutOrder==3)
check("known names resolve to trusted 16 px icons",optionA.Icon and optionA.Icon.Name=="OptionIcon"
    and optionA.Icon.Size.X.Offset==16 and optionA.Icon.Image:find("^rbxassetid://"))
check("unknown, omitted and non-settings options preserve the icon-free layout",
    not fallback.Icon and not optional.Icon and not noIcon.Icon and noIcon.Label.Size.X.Offset==-105)
check("the optional final argument also works on an existing non-settings caller",
    explicit.Icon and explicit.Icon.Position.X.Offset==2 and explicit.Label.Size.X.Offset==-105)
check("dynamic mappings cover nested, account and selector rows",
    manual.Icon and nested.Icon and selector.Icon)
optionA.Label.TextColor3=Color3.new(0.3,0.6,0.9)
check("icon tint follows theme text color without altering control dimensions",
    optionA.Icon.ImageColor3==optionA.Label.TextColor3 and optionA.Input.Size.X.Offset==100)
optionB.Frame.AbsoluteSize=Vector2.new(185,20)
check("narrow combined rows stack the controls with distinct bounds",
    optionB.Label.Size.X.Offset==-4 and optionB.Input.Position.Y.Offset==22
    and optionB.Input.Position.X.Offset+optionB.Input.Size.X.Offset<optionB.Button.Position.X.Offset)
optionB.Frame.AbsoluteSize=Vector2.new(380,42)
check("normal width restores original control sizes and locations",
    optionB.Button.Position.Y.Offset==0 and optionB.Button.Size.X.Offset==100
    and optionB.Input.Position.X.Offset==-205)
toggle.SetToggle(true)
local icon=toggle.Frame:FindFirstChild("ToggleState")
check("explicit boolean state renders check and readable On",icon.Text=="✓" and toggle.Button.Text=="On")
toggle.SetToggle(false)
check("programmatic Off updates the indicator without depending on caption text",
    icon.Text=="×" and toggle.Button.Text=="Off" and not noIcon.Frame:FindFirstChild("ToggleState"))
check("selector uses neutral drop marker",selector.Frame:FindFirstChild("SelectIndicator").Text=="▾")

local function filter(text) search.Text=text; runTasks() end
filter("INpuT TeXt SiZe")
check("multiple case-insensitive partial terms return only matching rows and categories",
    chat.Visible and chat.Parent.Visible and optionB.Frame.Visible and not optionC.Frame.Visible
    and not graphics.Parent.Visible and not api.Parent.Visible and count.Text=="1 match")
filter("render")
check("matching a subsection row reveals its necessary heading and hides unrelated decoration",
    height.Frame.Visible and selector.Frame.Visible and heading.Visible and not sibling.Visible and not toggle.Frame.Visible)
filter("native")
check("a category-name match expands the category and includes eligible rows",
    graphics.Parent.Visible and graphics.Visible and height.Frame.Visible and toggle.Frame.Visible
    and selector.Frame.Visible and nested.Frame.Visible and selector.Inside.Visible)
filter("zoom limits")
check("nested match expands only the path and retains the parent row chrome",
    selector.Inside.Visible and heading.Visible and selector.Label.Visible and selector.Button.Visible
    and nested.Frame.Visible and not height.Frame.Visible and not sibling.Visible)
filter("resize")
check("a different result closes temporary nested expansion",not selector.Inside.Visible)
filter("synthetic-private-secret")
check("private text and hidden content are excluded from the index",empty.Visible and count.Text=="0 matches")
filter("[ non-pattern")
check("query syntax is matched literally",empty.Visible)
check("query processing limits long UTF-8 strings",#index.keywords(string.rep("ไทย ",256))<256)
filter("composer height")
check("aliases resolve without reading input values",optionC.Frame.Visible and not optionB.Frame.Visible)
optionD.Label.Text="Output token limit (max: 4096)"
filter("output limit 4096")
check("dynamic display captions refresh the index",optionD.Frame.Visible and api.Visible)
filter("content-that-never-matches")
local opChange=search:GetPropertyChangedSignal("Text"):Count()
clear.Activated:Fire()
runTasks()
check("Clear restores original expansion, scroll, typed values, and existing listeners",
    not empty.Visible and not clear.Visible and not index.hasQuery() and not chat.Visible
    and not graphics.Visible and not api.Visible and settings.CanvasPosition.Y==88
    and optionA.Input.Text=="synthetic-private-secret" and search:GetPropertyChangedSignal("Text"):Count()==opChange)
filter("private case receipt")
check("account-only detail is not searchable",empty.Visible and not account.Parent.Visible)
filter("feedback")
check("account category matches by safe alias without initiating expansion",account.Parent.Visible and not account.Visible)
account.Parent:FindFirstChild("more").MouseButton1Click:Fire()
check("account result remains reachable through explicit user expansion",account.Visible)
index.clear()

index.setAvailable(optional.Frame,false)
filter("optional")
check("unavailable row stays hidden despite a matching query",not optional.Frame.Visible and empty.Visible)
index.setAvailable(optional.Frame,true)
runTasks()
check("current availability changes refresh results",optional.Frame.Visible and not empty.Visible)
filter("rendering quality")
index.setAvailable(optional.Frame,false)
runTasks()
index.clear()
check("clearing search does not restore stale availability",not optional.Frame.Visible)
filter("rendering quality")
selector.Button.AbsolutePosition=Vector2.new(152,108)
selector.Button.AbsoluteSize=Vector2.new(48,20)
check("selector stays operable during filtering and opens upward near the viewport bottom",selector.OpenSelect()
    and selector.Select.Size.X.Offset<=196 and selector.Select.Position.Y.Offset<0)
filter("input size")
check("filtering closes the hidden row's selector",not selector.IsSelectOpen() and not loc.ActiveSelectUI)
selector.SelectOptions.High.MouseButton1Click:Fire()
check("a hidden option cannot execute its selection callback",menuCounter==0)

optionB.Input.Text="bad"
optionB.Button.MouseButton1Click:Fire()
optionB.SetToggle(true)
runTasks()
check("rejected clicks, search and programmatic refresh do not persist usage",writes==0)
optionB.Input.Text="24"
optionB.Button.MouseButton1Click:Fire()
optionB.Button.MouseButton1Click:Fire()
runTasks()
check("one accepted change counts once even if its callback marks it twice",
    applied==24 and writes==1 and stored.counts.ChatSettings==1 and stored.counts.NativeRendering==nil)
check("current ordering stays fixed during interactions and search",api.Parent.LayoutOrder==1 and chat.Parent.LayoutOrder==2)
index.lifecycle(false)
check("closing settings clears the local query and focus",search.Text=="" and not index.hasQuery())
index.lifecycle(true)
check("reopening promotes the most used category",chat.Parent.LayoutOrder==1 and api.Parent.LayoutOrder==2 and graphics.Parent.LayoutOrder==3)
stored={version=1,counts={API=20,ChatSettings=20,NativeRendering=10000000,Bogus=20,Commands=-2,Memory=math.huge}}
index.loadUsage()
local sanitized=index.normalizeUsage(stored)
check("known integer counters persist with bounded values and default order breaks ties",
    graphics.Parent.LayoutOrder==1 and api.Parent.LayoutOrder==2 and chat.Parent.LayoutOrder==3
    and sanitized.NativeRendering==1000000 and not sanitized.Bogus and not sanitized.Commands and not sanitized.Memory)
check("unrecognized versions are ignored",next(index.normalizeUsage({version=2,counts={API=3}}))==nil)
filter("render")
local pendingRow=o(section,nil,"Render Timing",false,true,"Apply")
runTasks()
check("dynamically added rows enter the existing index",pendingRow.Frame.Visible)
pendingRow.Frame:Destroy()
runTasks()
check("destroyed rows leave the index",count.Text=="2 matches")
graphics.Parent:Destroy()
index.clear()
local renderingPolicy={
    qualities={"Auto","Low","Medium","High","Ultra","Custom"},budgets={"Lite","Balanced","Extended"},version=1,
    numbers={CurveResolution={8,64,48},ActiveGUIBudget={64,512,384},IllustrationDetail={8,16,16},
        AnimationFPS={8,30,24},Detail3D={3,5,5}},
    switches={Charts=true,Illustrations=true,Scene3D=true,Animations=true,SmoothCurves=true,
        Gradients=true,Strokes=true,Adaptive=true,Monitor=false},
    recoveryLimit=function(value) return tonumber(value) or 0 end,
    enabled=function() return true end,
}
function renderingPolicy.normalize(value)
    local result=table.clone(renderingPolicy.switches)
    result.Quality,result.Budget="Auto","Balanced"
    for key,rule in pairs(renderingPolicy.numbers) do result[key]=rule[3] end
    return value and table.clone(value) or result
end
renderingPolicy.presets=function(value) return value or {} end
loc.API.RenderPolicy=renderingPolicy
loc.API.ChatPreferences={NewAIResponse=false,MathRendering=true}
loc.API.Workspace.settingsText=function(parent,class,size,color)
    local label=Instance.new(class)
    label.Size=size
    label.TextColor3=color
    label.Parent=parent
    return label
end
loc.API.ChatData={}
local toast
local function ding(message) toast=message end
local copied
local function setclipboard(value) copied=value end
local function writefile() end
local function readfile() return "fixture" end
local function addchat() return {} end
local c_scr=Instance.new("ScrollingFrame")
c_scr.CanvasPosition=Vector2.new(0,0)
c_scr.AbsoluteCanvasSize=Vector2.new(320,500)
c_scr.AbsoluteWindowSize=Vector2.new(320,400)
-- NATIVE SETTINGS
local real=loc.API.NativeRenderingFrame
local rows=findAll(real,function(node) return node.Name=="OptionIcon" end)
check("the real rendering category builds all 46 icon rows under eight compact subsections",
    #rows==46 and real:FindFirstChild("Rendering").LayoutOrder==1
    and real:FindFirstChild("Benchmark").LayoutOrder==8)
filter("rendering quality")
local performance=real:FindFirstChild("Performance")
local custom=real:FindFirstChild("Customize")
check("real settings search hides entire irrelevant subsections",performance.Visible and not custom.Visible)
local function option(parent,title)
    local names=findAll(parent,function(node) return node.Name=="Name" and node.Text==title end)
    return names[1].Parent
end
local quality=option(performance,"Rendering Quality"):FindFirstChild("SelectButton")
quality.MouseButton1Click:Fire()
quality:FindFirstChild("Select"):FindFirstChild("Custom").MouseButton1Click:Fire()
filter("curve resolution")
local resolution=option(custom,"Curve Resolution")
resolution:FindFirstChild("Input").Text="23"
resolution:FindFirstChild("Button").MouseButton1Click:Fire()
check("real Custom setting accepts a bounded changed value",loc.API.ChatPreferences.Rendering.CurveResolution==23)
filter("rendering quality")
quality.MouseButton1Click:Fire()
quality:FindFirstChild("Select"):FindFirstChild("High").MouseButton1Click:Fire()
filter("curve resolution")
check("switching quality keeps the Custom value while disabling the input",
    loc.API.ChatPreferences.Rendering.CurveResolution==23 and not resolution:FindFirstChild("Input").TextEditable)
filter("syntax theme")
local preview=real:FindFirstChild("Code & Content Preview")
local reliability=real:FindFirstChild("Reliability")
check("preview controls are searchable without exposing unrelated settings",preview.Visible and not reliability.Visible)
local theme=option(preview,"Syntax Theme"):FindFirstChild("SelectButton")
theme.MouseButton1Click:Fire()
theme:FindFirstChild("Select"):FindFirstChild("Dracula").MouseButton1Click:Fire()
check("selecting a syntax theme updates the canonical preview preference",loc.API.ChatPreferences.Preview.Theme=="Dracula")
filter("error detail level")
check("error detail level is searchable in Reliability",reliability.Visible and not preview.Visible)
local detail=option(reliability,"Error Detail Level"):FindFirstChild("SelectButton")
detail.MouseButton1Click:Fire()
detail:FindFirstChild("Select"):FindFirstChild("Developer").MouseButton1Click:Fire()
check("selecting developer diagnostics persists a local preference",loc.API.ChatPreferences.ErrorDetail=="Developer")
-- RC SETTINGS
page:Destroy()
check("destroying Settings disconnects search listener",search:GetPropertyChangedSignal("Text"):Count()==0)
