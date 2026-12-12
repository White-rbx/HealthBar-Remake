-- Optional host-owned drawing adapter for bounded declarative geometry only.
local D={}
local function number(v,a,b)return type(v)=="number"and v==v and v>=a and v<=b end
function D.validate(raw)
    if type(raw)~="table"or not number(raw.width,48,1000)or not number(raw.height,48,600)or type(raw.lines)~="table"or #raw.lines>128 then return nil end
    local out={width=raw.width,height=raw.height,lines={}}
    for _,v in ipairs(raw.lines)do
        if type(v)~="table"or not number(v.x,0,1)or not number(v.y,0,1)or not number(v.x2,0,1)or not number(v.y2,0,1)or type(v.color)~="string"or not v.color:match("^#%x%x%x%x%x%x$")then return nil end
        table.insert(out.lines,{x=v.x,y=v.y,x2=v.x2,y2=v.y2,color=v.color})
    end;return out
end
function D.mount(sandbox,chat,grant,raw,adapter)
    local clean=D.validate(raw);if not clean or type(adapter)~="table"or adapter.authorized~=true or type(adapter.mount)~="function"then return nil,"NATIVE_FALLBACK"end
    local handle,dead,token
    local function close()if dead then return end;dead=true;if token then sandbox:finish(token)end;if handle and type(handle.dispose)=="function"then pcall(handle.dispose)end end
    token=sandbox:begin(chat,"drawing",nil,"drawing-spec-v1",grant,close)
    if not token then return nil,"NATIVE_FALLBACK"end
    local ok,result=pcall(adapter.mount,clean);if not ok or type(result)~="table"or type(result.dispose)~="function"or type(result.update)~="function"then close();return nil,"NATIVE_FALLBACK"end
    handle=result;if dead or not sandbox:valid(token)then pcall(handle.dispose);return nil,"NATIVE_FALLBACK"end
    return {close=close,update=function(v)local p=D.validate(v);if dead or not p or not sandbox:valid(token)then return false end;local ok,x=pcall(handle.update,p);return ok and x==true end}
end
return D
