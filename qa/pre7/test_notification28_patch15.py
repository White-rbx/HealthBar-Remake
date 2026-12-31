"""Execute the actual toast constructor with Roblox service doubles."""
from pathlib import Path
import subprocess,tempfile
src=Path('Arcsen.lua').read_text()
start=src.index('local function ding(')
end=src.index('\ngpt.Name = "Arcsen"',start)
code=r'''
local count=0
local function check(ok) count+=1;assert(ok,"notification case "..count) end
local function tuple(...)return {...} end
local objects,tweens,delayed={},{},{}
local function noop()end
local Corner=noop
local Stroke=function(parent,mode,r,g,b)
    parent.stroke={r,g,b}
    return {}
end
local notif={}
local Enum=setmetatable({},{__index=function()return {}end})
local Color3={new=tuple,fromRGB=tuple}
local UDim2={new=tuple}
local TweenInfo={new=tuple}
local Instance={new=function(class)
    local obj={ClassName=class,ZIndex=1,TextTransparency=0}
    function obj:Destroy()self.Parent=nil;self.destroyed=true end
    table.insert(objects,obj);return obj
end}
local s={TweenService={Create=function(_,target,info,props)
    local t={target=target,info=info,props=props,Completed={Wait=noop}}
    function t:Play()self.played=true;for k,v in pairs(props)do target[k]=v end end
    tweens[#tweens+1]=t;return t
end}}
local task={delay=function(time,fn)table.insert(delayed,{time,fn})end}
'''+src[start:end]+r'''
local function run(message,duration,r,g,b)
    table.clear(objects);table.clear(tweens);table.clear(delayed)
    ding(message,duration,r,g,b)
    local main,scale,body,text,timer=table.unpack(objects)
    check(main.Parent==notif and body.Parent==main and text.Parent==body and timer.Parent==main)
    check(text.ZIndex>body.ZIndex and text.ZIndex>timer.ZIndex)
    check(text.TextTransparency==0 and text.BackgroundTransparency==1)
    check(text.TextColor3[1]==(r or 255) and text.TextColor3[2]==(g or 255) and text.TextColor3[3]==(b or 255))
    check(body.stroke[1]==text.TextColor3[1] and timer.BackgroundColor3[2]==text.TextColor3[2])
    check(body.BackgroundTransparency==0.5 and body.BackgroundColor3[1]==0)
    check(text.RichText and text.TextWrapped and text.TextSize==12)
    check(text.Text==(message==nil and "<b>Failed</b>: Uhm.. I forgot" or tostring(message)))
    check(scale.Scale==1 and tweens[1].played and tweens[1].info[1]==0.2)
    if duration and duration>0 then
        check(#delayed==1 and delayed[1][1]==duration and tweens[2].played)
        delayed[1][2]()
        check(main.destroyed and scale.Scale==0 and tweens[3].played)
    else
        check(#delayed==0 and not main.destroyed)
    end
end
run(nil,nil)
run("Success",3,100,230,160)
run("Warning",5,255,190,90)
run("<b>Error</b>",1,255,90,90)
run("Zero",0,0,0,0)
print(count,"Pre.7.28-p15 notification checks passed")
'''
with tempfile.TemporaryDirectory() as d:
    f=Path(d)/'notification.luau'
    f.write_text(code)
    subprocess.run(['luau',str(f)],check=True)
