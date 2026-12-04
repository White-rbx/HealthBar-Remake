local controller=loc.ComposerLayout
local function check(label,result) assert(result,label); print("PASS",label) end
local strip=controller.measure(600,true,1200,true)
local empty=controller.measure(600,false,1200,true)
check("stable baseline subtracts 50, 5 and top attachment offset exactly once",strip.available==440 and strip.offset==105 and empty.available==545)
check("30% cap leaves at least 70% of the attachment-adjusted chat",strip.expansion==132 and strip.remaining==308
    and empty.expansion==163 and empty.remaining>=empty.available*0.70)
local tiny=controller.measure(54,true,150,true)
check("very small window produces nonnegative attachment and chat dimensions",tiny.input==50 and tiny.remaining==0 and tiny.attachment==0)
check("keyboard overlap uses the chat rectangle and avoids double deduction",controller.keyboardInset(100,360,600,0,Vector2.new(0,500),Vector2.new(360,300),Vector2.new(360,800),50)==200
    and controller.keyboardInset(100,360,400,0,Vector2.new(0,500),Vector2.new(360,300),Vector2.new(360,800),50)==0)
check("Auto Resize defaults on for old preferences and persists an explicit off value",
    loc.API.NormalizeChatPreferences({}).AutoResizeInput and not loc.API.NormalizeChatPreferences({AutoResizeInput=false}).AutoResizeInput)

local function apply(text)
    c_box.Text=text
    controller.apply()
    return c_input.Size.Y.Offset
end
local inner=c_input:FindFirstChild("ChatInputScroll")
check("one line keeps 50 pixels and same native TextBox",apply("a short line")==50 and c_box.Parent==inner)
check("empty placeholder and one line center vertically in the original 50 px viewport",
    apply("")==50 and c_box.Position.Y.Offset==0 and c_box.Size.Y.Offset==50
    and c_box.TextYAlignment==Enum.TextYAlignment.Center and apply("one")==50
    and c_box.TextYAlignment==Enum.TextYAlignment.Center)
local multi=apply("line one\nline two\nline three")
check("explicit lines expand the composer with native top alignment and padding",multi>50
    and c_input.Position.Y.Offset==-multi and c_box.Position.Y.Offset==7
    and c_box.TextYAlignment==Enum.TextYAlignment.Top)
local wrap=apply(string.rep("wrapped words ",16))
check("wrapping uses the width left for the composer tools",wrap>50 and inner.Size.X.Offset==225 and inner.CanvasSize.X.Offset==225 and c_box.Size.X.Offset==208)
local long=string.rep("long content\n",100)
check("overflow caps the outer height and scrolls inside",apply(long)==213 and inner.ScrollingEnabled and inner.CanvasSize.Y.Offset>213)
c_box._focused=true
c_box.CursorPosition=#long+1
controller.apply()
check("focused overflow follows the composer caret without moving chat scroll",inner.CanvasPosition.Y>0 and c_scr.CanvasPosition.Y==170)
loc.API.PendingInputFiles={{name="first"}}
controller.apply()
check("adding one attachment keeps the strip at top and recalculates the cap",c_input.Size.Y.Offset==182 and c_attach.Visible
    and c_attach.Size.Y.Offset==100 and c_scr.Position.Y.Offset==105 and c_scr.Size.Y.Offset==-105 and c_box.Text==long)
loc.API.PendingInputFiles={{name="first"},{name="second"},{name="third"}}
controller.apply()
check("three attachments use the same top strip height",c_attach.Size.Y.Offset==100 and c_input.Size.Y.Offset==182)
controller.more(true)
check("More is bounded to remaining chat space",c_options.Visible and c_options.Position.Y.Offset==105 and c_options.Size.Y.Offset==303)
controller.more(false)
check("More closes without a conflicting size writer",not c_options.Visible and c_options.Size.Y.Offset==0)
loc.API.PendingInputFiles={}
controller.apply()
check("removing attachments restores available space",not c_attach.Visible and c_scr.Position.Y.Offset==0 and c_input.Size.Y.Offset==213)
loc.API.ChatPreferences.AutoResizeInput=false
controller.apply()
check("disabling Auto Resize immediately restores 50 pixels with native overflow",c_input.Size.Y.Offset==50 and inner.ScrollingEnabled)
loc.API.ChatPreferences.AutoResizeInput=true
controller.apply()
check("reenabling Auto Resize restores the capped height",c_input.Size.Y.Offset==213)
local transitions=changes
for _=1,40 do controller.apply() end
check("repeated resizing has no progressive shrink or scroll mutation",c_input.Size.Y.Offset==213
    and c_fr.Size.Y.Offset==382 and c_scr.CanvasPosition.Y==170 and changes==transitions)
chat.AbsoluteSize=Vector2.new(800,600)
local wide=apply(string.rep("word ",20))
chat.AbsoluteSize=Vector2.new(250,600)
local narrow=apply(string.rep("word ",20))
check("narrow width wraps more than wide width",narrow>wide)
local input=s.UserInputService
input.GetFocusedTextBox=function() return c_box end
input.OnScreenKeyboardVisible=true
input.OnScreenKeyboardPosition=Vector2.new(0,420)
input.OnScreenKeyboardSize=Vector2.new(360,250)
apply(long)
check("keyboard reduces the usable baseline while keeping the composer above it",c_input.Position.Y.Offset==-339 and c_input.Size.Y.Offset==159)
input.OnScreenKeyboardVisible=false
controller.apply()
check("keyboard closing restores the unexpanded baseline",c_input.Size.Y.Offset==213)
check("clearing input shrinks without remounting the TextBox",apply("")==50 and c_box.Parent==inner and c_scr.CanvasPosition.Y==170)
local screen=Vector2.new(360,600)
check("floating keyboard away from the composer does not shrink the chat",
    controller.keyboardInset(0,360,600,0,Vector2.new(20,130),Vector2.new(230,230),screen,74)==0)
check("a partial floating keyboard at the bottom gets bounded lift",
    controller.keyboardInset(0,360,600,0,Vector2.new(80,350),Vector2.new(200,250),screen,74)==180)
check("a full-width keyboard away from the screen bottom is not treated as docked",
    controller.keyboardInset(0,340,600,0,Vector2.new(0,50),Vector2.new(360,260),screen,74)==0)
check("keyboards outside the chat horizontally leave its height unchanged",
    controller.keyboardInset(0,140,600,0,Vector2.new(150,500),Vector2.new(200,100),screen,74)==0)
check("viewport already ending at docked keyboard stays at platform size",
    controller.keyboardInset(40,360,380,0,Vector2.new(0,420),Vector2.new(360,180),screen,74)==0)
c_box._focused=false
chat.AbsoluteSize=Vector2.new(360,600)
apply(long)
inner.CanvasPosition=Vector2.new(0,12)
controller.apply()
check("a valid internal scroll position survives layout work",inner.CanvasPosition.Y==12)
inner.CanvasPosition=Vector2.new(125,3000)
apply(string.rep("shorter overflow\n",12))
check("a still-overflowing shortened message clamps a stale canvas position to its content",
    inner.ScrollingEnabled and inner.CanvasPosition.X==0
    and inner.CanvasPosition.Y==inner.CanvasSize.Y.Offset-c_input.Size.Y.Offset and inner.CanvasPosition.Y>0)
local previousHeight=c_box.Size.Y.Offset
c_box.AbsoluteSize=Vector2.new(c_box.Size.X.Offset,previousHeight)
c_box.TextBounds=Vector2.new(c_box.Size.X.Offset,previousHeight+20)
runTasks()
check("matching native TextBounds can grow the textbox to fit the actual content",c_box.Size.Y.Offset==previousHeight+21)
c_box.AbsoluteSize=Vector2.new(c_box.Size.X.Offset-20,previousHeight)
controller.apply()
check("bounds measured at an obsolete width do not inflate composer geometry",c_box.Size.Y.Offset==previousHeight)
local selection=c_box.SelectionStart
local cursor=c_box.CursorPosition
input.OnScreenKeyboardVisible=true
input.OnScreenKeyboardPosition=Vector2.new(50,385)
input.OnScreenKeyboardSize=Vector2.new(235,200)
input:GetPropertyChangedSignal("OnScreenKeyboardPosition"):Fire()
runTasks()
local lifted=c_input.Position.Y.Offset+c_input.Size.Y.Offset
input.OnScreenKeyboardPosition=Vector2.new(55,120)
input:GetPropertyChangedSignal("OnScreenKeyboardPosition"):Fire()
runTasks()
check("moving a floating keyboard upward restores composer placement without mutating selection",
    lifted<0 and c_input.Position.Y.Offset+c_input.Size.Y.Offset==0 and c_box.SelectionStart==selection
    and c_box.CursorPosition==cursor and c_scr.CanvasPosition.Y==170)
local preferences=loc.API.ChatPreferences
check("input size migration preserves 22 and rejects noninteger or unsafe values",
    loc.API.NormalizeChatPreferences({}).InputTextSize==22
    and loc.API.NormalizeChatPreferences({InputTextSize=32}).InputTextSize==32
    and loc.API.NormalizeChatPreferences({InputTextSize=11}).InputTextSize==22
    and loc.API.NormalizeChatPreferences({InputTextSize=12.1}).InputTextSize==22
    and loc.API.NormalizeChatPreferences({InputTextSize=math.huge}).InputTextSize==22)
input.OnScreenKeyboardVisible=false
c_box.AbsoluteSize=Vector2.new(0,0)
c_box.TextBounds=Vector2.new(0,0)
local mixed=string.rep("ภาษาทดสอบ English 👋",40).."\nlast"
apply(mixed)
check("long mixed text uses native vertical sizing with explicit width and scrolling",
    c_box.AutomaticSize==Enum.AutomaticSize.Y and c_box.Size.X.Scale==0 and inner.ScrollingEnabled)
c_box.CursorPosition=#mixed+1
c_box.SelectionStart=1
preferences.InputTextSize=32
controller.apply()
check("changing input size reflows the same TextBox without touching content or selection",
    c_box.TextSize==32 and c_box.Text==mixed and c_box.CursorPosition==#mixed+1 and c_box.SelectionStart==1)
local predicted=c_box.Size.Y.Offset
c_box.AbsoluteSize=Vector2.new(c_box.Size.X.Offset,predicted+50)
controller.apply()
check("canvas encompasses native content taller than the TextService estimate",
    inner.CanvasSize.Y.Offset>=predicted+50+14)
c_box.AbsoluteSize=Vector2.new(c_box.Size.X.Offset,predicted)
c_box.TextFits=false
controller.apply()
local guarded=c_box.Size.Y.Offset
check("a report of clipped native text adds bounded headroom in the internal editor",
    guarded>predicted and guarded<=predicted+c_box.TextSize*3)
preferences.InputTextSize=12
preferences.AutoResizeInput=false
controller.apply()
check("new font size also applies with Auto Resize off, preserving the 50 px base and overflow",
    c_box.TextSize==12 and c_input.Size.Y.Offset==50 and inner.ScrollingEnabled)
apply("")
check("deleting long text clears native auto sizing and the previous scroll offset",
    c_box.AutomaticSize==Enum.AutomaticSize.None and inner.CanvasPosition.Y==0 and c_box.TextYAlignment==Enum.TextYAlignment.Center)

do
    local shell=Instance.new("Frame")
    chat.Parent=shell
    local outer=Instance.new("UIScale")
    outer.Parent=shell
    local own=Instance.new("UIScale")
    own.Parent=chat
    own.Scale=1
    apply(long)
    local expected=c_input.Size.Y.Offset
    for _,value in ipairs({1,0.5,0.75,1,1.5,1}) do
        outer.Scale=value
        chat.AbsoluteSize=Vector2.new(360*value,600*value)
        controller.apply()
        assert(c_input.Size.Y.Offset==expected)
        assert(c_fr.Size.Y.Offset+c_input.Size.Y.Offset+5==600)
        assert(c_box.Parent==inner and c_box.Text==long)
    end
    own.Scale=0.8
    outer.Scale=1.25
    assert(loc.API.LayoutUnits.scale(chat)==1)
    check("existing nested UIScale factors are composed once and chats retain the full logical region",
        c_scr.CanvasPosition.Y==170)
    own:Destroy()
    outer:Destroy()
end
