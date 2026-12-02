local function check(name,value)
    assert(value,name)
    print("PASS",name)
end
local w=loc.API.Workspace
local view,update= w.buildPreview(Instance.new("Frame"))
local assistant=findAll(view,function(i) return i.Name=="Body" and i.LayoutOrder==2 end)[1]
local user=findAll(view,function(i) return i.Name=="Body" and i.LayoutOrder==1 end)[1]
local function part(body,name)
    return findAll(body,function(i) return i.Name==name end)[1]
end
loc.API.ChatPreferences={UserRichText=true,NewAIResponse=true,UserColor={1,2,3},AssistantColor={4,5,6}}
update({AINickname="Jimmy",UserNickname="White"})
check("preview shares message tree and alignments",part(user,"Message").TextXAlignment==Enum.TextXAlignment.Right and part(assistant,"Message").TextXAlignment==Enum.TextXAlignment.Left)
check("preview adopts live color, rich text, names and Native presentation",part(user,"Message").RichText and part(user,"Message").TextColor3=="1,2,3" and part(assistant,"Message").BackgroundTransparency==1 and part(assistant,"Name").Text=="Jimmy" and part(assistant,"Message").TextSize==12)
check("preview has no chat frame, calls or action controls",#c_scr:GetChildren()==0 and #findAll(view,function(i) return i:IsA("TextButton") end)==0 and loc.ChatRenderLayoutIndex==nil)
local m=w.usageMetrics({TotalTokens=12345,Requests=5},{Input=150,Output=50,Total=230,
    Sections={Core=1000,Native=100,Generative=150,Hybrid=30,Memory=20,System=1500,Context=300}})
check("dashboard rounds average and splits input/output",m.average==2469 and m.ratio==0.75 and m.lastTotal==230)
check("dashboard accounts each system byte once",m.breakdown[6][1]=="Other system context" and m.breakdown[6][2]==200 and m.breakdown[7][2]==300)
check("dashboard handles absent fields and formats thousands",w.usageMetrics({},{Total=51}).ratio==nil and w.formattedNumber(1234567.5,true)=="1,234,567.5")
local saved={ChatID="chat",MessageID="message",Message={text="Keep $x$"}}
local chats={chat={Messages={{WorkspaceID="first"},{WorkspaceID="message"}}}}
local id,index=w.savedSource(chats,saved)
check("saved source resolves exact stable message",id=="chat" and index==2)
chats.chat=nil
check("deleted source retains original snapshot",w.savedSource(chats,saved)==nil and saved.Message.text=="Keep $x$")
