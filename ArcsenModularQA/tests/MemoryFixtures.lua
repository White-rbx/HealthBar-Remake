-- Entirely synthetic conversations. No owner history is accessed.
local F={}
function F.chat(s,title,lines,include,receive)
    local ok,id=s:newChat();assert(ok)
    assert(s:rename(id,title))
    for _,line in ipairs(lines or {}) do assert(s:append(id,line[1] or "user",line[2],false,line[3])) end
    assert(s:setMemoryPrivacy(id,include==true,receive==true))
    return id
end
function F.seed(s)
    local solar=F.chat(s,"Solar garden project",{{"user","Solar garden battery uses 12 volt lights."},{"assistant","We picked a solar garden controller with a timer."}},true)
    local thai=F.chat(s,"โครงการสวน",{{"user","เราปลูกต้นไม้ที่สวนและเลือกสีฟ้า"}},true)
    local recent=F.chat(s,"Recent groceries",{{"user","Bananas and bread."}},true)
    local excluded=F.chat(s,"Solar private",{{"user","Solar garden hidden record."}},false)
    local dest=F.chat(s,"New destination",{},false,true)
    return solar,thai,recent,excluded,dest
end
return F
