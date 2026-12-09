local function check(name,value)
    assert(value,name)
    print("PASS",name)
end
local composed=Instance.new("Frame")
local enabled=loc.WorkspaceButton(composed,"Branch Conversation","theme",function() end)
local disabled=loc.WorkspaceButton(composed,"‹","theme",nil)
check("action auto-width and inset",enabled.AutomaticSize==Enum.AutomaticSize.X and enabled.BorderMode==Enum.BorderMode.Inset and enabled.BorderSizePixel==3 and not enabled.TextScaled and enabled.Size.X.Offset==0)
check("variant unavailable without layout removal",not disabled.Interactable and disabled.Parent==composed and disabled.Size.Y.Offset==enabled.Size.Y.Offset)
local x,y=loc.WorkspaceMenuPosition(225,255,218,225,32,163,119)
check("mobile menu flips and fits",x==55 and y==102)
check("offscreen menu rejected",loc.WorkspaceMenuPosition(165,130,160,40,30,163,119)==nil)
local overlayState={overlay=Instance.new("Frame"),connections={signal():Connect(function() end)}}
loc.WorkspaceMenu=overlayState
loc.CloseWorkspaceMenu()
loc.CloseWorkspaceMenu()
check("overflow cleanup idempotent",not loc.WorkspaceMenu and not overlayState.connections[1].Connected and overlayState.overlay._dead)

local body=Instance.new("Frame")
body.Parent=c_scr
local anchor=Instance.new("ImageButton")
anchor.Parent=body
anchor.AbsolutePosition=Vector2.new(180,130)
anchor.AbsoluteSize=Vector2.new(34,34)
local branchCount=0
local valid=true
local controls={branch=function() branchCount+=1 end,current=function() return valid end}
loc.OpenWorkspaceMenu(anchor,body,controls,"theme")
local opened=loc.WorkspaceMenu
check("production opens one in-bounds menu",opened and s.UserInputService.InputBegan:Count()==1 and opened.overlay:FindFirstChild("WorkspaceOverflow").Position.X.Offset>=4)
local second=Instance.new("ImageButton")
second.Parent=body
second.AbsolutePosition=anchor.AbsolutePosition
second.AbsoluteSize=anchor.AbsoluteSize
loc.OpenWorkspaceMenu(second,body,controls,"theme")
check("second menu disposes the first",opened.overlay._dead and loc.WorkspaceMenu.anchor==second and s.UserInputService.InputBegan:Count()==1)
s.UserInputService.InputBegan:Fire({UserInputType=Enum.UserInputType.Touch,Position=Vector2.new(-1,0)})
check("outside touch removes temporary listeners",not loc.WorkspaceMenu and s.UserInputService.InputBegan:Count()==0)
loc.OpenWorkspaceMenu(anchor,body,controls,"theme")
local menu=loc.WorkspaceMenu.overlay:FindFirstChild("WorkspaceOverflow")
valid=false
menu:FindFirstChildOfClass("TextButton").Activated:Fire()
check("invalidated message cannot trigger an action",not loc.WorkspaceMenu and branchCount==0)
valid=true
loc.OpenWorkspaceMenu(anchor,body,controls,"theme")
body:Destroy()
check("message destruction removes the menu",not loc.WorkspaceMenu and s.UserInputService.InputBegan:Count()==0)
