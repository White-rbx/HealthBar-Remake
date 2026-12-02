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
