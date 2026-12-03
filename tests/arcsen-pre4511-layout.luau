local controller=loc.ComposerLayout
local function check(label,result) assert(result,label); print("PASS",label) end
local strip=controller.measure(600,true,1200,true)
local empty=controller.measure(600,false,1200,true)
check("stable baseline subtracts 50, 5 and top attachment offset exactly once",strip.available==440 and strip.offset==105 and empty.available==545)
check("30% cap leaves at least 70% of the attachment-adjusted chat",strip.expansion==132 and strip.remaining==308
    and empty.expansion==163 and empty.remaining>=empty.available*0.70)
local tiny=controller.measure(54,true,150,true)
check("very small window produces nonnegative attachment and chat dimensions",tiny.input==50 and tiny.remaining==0 and tiny.attachment==0)
check("keyboard overlap uses the chat rectangle and avoids double deduction",controller.keyboardInset(100,360,600,0,Vector2.new(0,500),Vector2.new(360,300))==200
    and controller.keyboardInset(100,360,400,0,Vector2.new(0,500),Vector2.new(360,300))==0)
check("Auto Resize defaults on for old preferences and persists an explicit off value",
    loc.API.NormalizeChatPreferences({}).AutoResizeInput and not loc.API.NormalizeChatPreferences({AutoResizeInput=false}).AutoResizeInput)

local function apply(text)
    c_box.Text=text
    controller.apply()
    return c_input.Size.Y.Offset
end
local inner=c_input:FindFirstChild("ChatInputScroll")
check("one line keeps 50 pixels and same native TextBox",apply("a short line")==50 and c_box.Parent==inner)
local multi=apply("line one\nline two\nline three")
check("explicit lines expand the composer",multi>50 and c_input.Position.Y.Offset==-multi)
local wrap=apply(string.rep("wrapped words ",16))
check("wrapping uses the width left for the composer tools",wrap>50 and inner.Size.X.Offset==-135)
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
input.OnScreenKeyboardSize=Vector2.new(250,250)
apply(long)
check("keyboard reduces the usable baseline while keeping the composer above it",c_input.Position.Y.Offset==-339 and c_input.Size.Y.Offset==159)
input.OnScreenKeyboardVisible=false
controller.apply()
check("keyboard closing restores the unexpanded baseline",c_input.Size.Y.Offset==213)
check("clearing input shrinks without remounting the TextBox",apply("")==50 and c_box.Parent==inner and c_scr.CanvasPosition.Y==170)
