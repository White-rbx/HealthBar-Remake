-- Conservative credential screening of decoded, untrusted data. Not a general DLP or security audit.
local Attachments=if script then require(script.Parent.Parent.Chat.Attachments) else require("../Chat/Attachments")
local Json=if script then require(script.Parent.Parent.Core.Json) else require("../Core/Json")
local G={}
local blocked={password=true,passwd=true,apikey=true,accesstoken=true,refreshtoken=true,clientsecret=true,secretkey=true,privatekey=true,credential=true,credentials=true,sessiontoken=true,sessioncookie=true,authorization=true,bearer=true,token=true,secret=true}
function G.clean(value)
    local seen,n={},0
    local function walk(v,depth)
        n+=1;if n>8192 or depth>22 then return false end
        if v==Json.null then return true end
        local k=type(v)
        if k=="string"then return utf8.len(v)~=nil and not Attachments.sensitive(v)
        elseif k=="number"then return v==v and math.abs(v)<math.huge
        elseif k=="boolean"then return true
        elseif k~="table"or seen[v]then return false end
        seen[v]=true
        for key,item in pairs(v)do
            if type(key)=="string" then
                local normalized=key:lower():gsub("[^%w]","")
                if blocked[normalized] or Attachments.sensitive(key)then return false end
            elseif type(key)~="number"or key%1~=0 or key<1 or key>#v then return false end
            if not walk(item,depth+1)then return false end
        end
        seen[v]=nil;return true
    end
    return walk(value,1)
end
return G
