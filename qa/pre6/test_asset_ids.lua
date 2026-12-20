local D=dofile((arg and arg[1]) or "pre6-asset-id-test/AssetIdDetails.lua")
local n=0
local function eq(a,b,msg) n=n+1;assert(a==b,(msg or tostring(n))..": "..tostring(a).." != "..tostring(b)) end
local function record(kind,id,texture,verified)
    return {kind=kind,assetId=id,textureId=texture,textureVerified=verified}
end
for _,kind in ipairs({"Audio","Video","Fonts","Font","FontFamily","Image"}) do
    local m=D.model(record(kind,"123456789012345678","222",true))
    eq(m.selected,true)
    eq(#m.rows,1)
    eq(m.rows[1].id,"123456789012345678")
    eq(m.rows[1].action,"Copy Asset ID")
    eq(m.rows[1].available,true)
end
for _,kind in ipairs({"Decal","Decals","decal"}) do
    local m=D.model(record(kind,"111","222",true))
    eq(#m.rows,2)
    eq(m.rows[1].id,"111")
    eq(m.rows[2].id,"222")
    eq(m.rows[2].action,"Copy Texture ID")
    eq(m.rows[2].available,true)
end
for _,status in ipairs({false,"true",1}) do
    local m=D.model(record("Decal","111","222",status))
    eq(#m.rows,2)
    eq(m.rows[2].id,nil)
    eq(m.rows[2].available,false)
end
local m=D.model(record("Decal","111",nil,true))
eq(m.rows[2].id,nil)
eq(m.rows[2].available,false)
eq(D.model(record("Decal","111","bad",true)).rows[2].available,false)
-- Equal IDs are allowed only if independent metadata really provides them.
eq(D.model(record("Decal","111","111",true)).rows[2].id,"111")
for _,bad in ipairs({"","0","000","-123","+123","0x12","1e8"," 123","123 ","rbxassetid://123","https://example.test/123","<b>12</b>","18446744073709551616","123456789012345678901",0,-1,1.1,0/0,math.huge,9007199254740992,false,{}}) do
    eq(D.model(record("Audio",bad)).selected,false)
end
eq(D.model(record("Audio",nil)).selected,false)
eq(D.model(nil).selected,false)
eq(D.model(record("Unknown","111")).selected,false)
eq(D.model(record("Audio","000123")).rows[1].id,"123")
eq(D.model(record("Audio",9007199254740991)).rows[1].id,"9007199254740991")
eq(D.model(record("Audio","18446744073709551615")).rows[1].id,"18446744073709551615")

-- Mock Instance/signal contract. Device clipboard and genuine touch selection
-- are not simulated as a successful OS operation.
local function signal()
    local callback,conn
    return {
        Connect=function(self,fn)
            callback=fn
            conn={Connected=true,Disconnect=function(c)c.Connected=false end}
            return conn
        end,
        Fire=function(self) if conn and conn.Connected then callback() end end,
        connected=function() return conn and conn.Connected end,
    }
end
local function new(class)
    local item={ClassName=class,children={},Name=class,Destroyed=false,
        Activated=signal(),Focused=signal(),releaseCount=0}
    function item:IsA(k) return k=="GuiObject" and self.ClassName=="Frame" or self.ClassName==k end
    function item:FindFirstChild(name)
        for _,c in ipairs(self.children) do if not c.Destroyed and c.Name==name then return c end end
    end
    function item:ReleaseFocus() self.releaseCount=self.releaseCount+1 end
    function item:Destroy()
        self.Destroyed=true
        for _,c in ipairs(self.children) do c:Destroy() end
    end
    return setmetatable(item,{__newindex=function(t,k,v)
        rawset(t,k,v)
        if k=="Parent" and v then v.children[#v.children+1]=t end
    end})
end
Instance={new=new}
Color3={fromRGB=function(r,g,b)return {r,g,b} end}
UDim={new=function(s,o)return {s,o} end}
UDim2={new=function(xs,xo,ys,yo)return {xs,xo,ys,yo} end}
Enum=setmetatable({}, {__index=function(t,k)local v=setmetatable({}, {__index=function(_,z)return k.."."..z end});rawset(t,k,v);return v end})
local host=new("Frame")
local s=D.mount(host,nil)
local root=s.root
local rows=root:FindFirstChild("Rows")
local panel=root:FindFirstChild("CopyPanel")
local box=panel:FindFirstChild("Identifier")
local title=panel:FindFirstChild("CopyCaption")
local close=panel:FindFirstChild("Close")
eq(root.Parent,host)
eq(root.Visible,false)
eq(panel.Visible,false)
eq(box.TextEditable,false)
eq(box.ClearTextOnFocus,false)
eq(box.RichText,false)
eq(s.set(record("Decal","111","222",true)),true)
eq(root.Visible,true)
local asset=rows:FindFirstChild("asset"):FindFirstChild("Copy")
local texture=rows:FindFirstChild("texture"):FindFirstChild("Copy")
eq(asset.Active,true)
eq(texture.Active,true)
eq(asset.Text,"Copy Asset ID")
eq(texture.Text,"Copy Texture ID")
eq(asset.Size[4],42)
asset.Activated:Fire()
eq(panel.Visible,true)
eq(box.Text,"111")
eq(title.Text,"Asset ID")
box.Focused:Fire()
eq(box.CursorPosition,4)
eq(box.SelectionStart,1)
texture.Activated:Fire()
eq(box.Text,"222")
eq(title.Text,"Texture ID")
close.Activated:Fire()
eq(panel.Visible,false)
eq(box.Text,"")
asset.Activated:Fire()
eq(s.set(record("Video","333")),true)
eq(panel.Visible,false)
eq(box.Text,"")
eq(asset.Activated.connected(),false)
eq(texture.Activated.connected(),false)
eq(rows:FindFirstChild("texture"),nil)
asset.Activated:Fire()
eq(panel.Visible,false)
local video=rows:FindFirstChild("asset"):FindFirstChild("Copy")
video.Activated:Fire()
eq(box.Text,"333")
eq(s.set(record("Decal","444","555",false)),true)
local missing=rows:FindFirstChild("texture")
eq(missing:FindFirstChild("Value").Text,"Unavailable")
eq(missing:FindFirstChild("Copy").Active,false)
eq(missing:FindFirstChild("Copy").AutoButtonColor,false)
missing:FindFirstChild("Copy").Activated:Fire()
eq(panel.Visible,false)
eq(s.set(nil),true)
eq(root.Visible,false)
eq(box.Text,"")
eq(s.destroy(),true)
eq(root.Destroyed,true)
eq(close.Activated.connected(),false)
eq(box.Focused.connected(),false)
eq(s.destroy(),false)
eq(s.set(record("Audio","111")),false)
eq(pcall(D.mount,new("Folder"),nil),false)
print("Asset ID details: "..n.."/"..n.." PASS")
