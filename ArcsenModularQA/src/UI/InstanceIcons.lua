-- Glyph fallback deliberately identified; reuse existing approved Lucide references where mapped.
local R=if script then require(script.Parent.Parent.Sandbox.EngineRegistry) else require("../Sandbox/EngineRegistry")
local Icons=if script then require(script.Parent.Icons) else require("./Icons")
local I={}
local mappings={Folder={"folder","▣"},Workspace={"globe","◎"},Lighting={"lightbulb","☀"},SoundService={"music","♪"},Sound={"music","♪"},
 Camera={"camera","◉"},TextLabel={"file-text","T"},TextBox={"pencil","T"},GuiButton={"toggle-left","▰"},GuiObject={"layout-grid","□"},
 ImageLabel={"image","▧"},ImageButton={"image","▧"},ViewportFrame={"box","◇"},BasePart={"box","■"},WorldModel={"boxes","◇"}}
function I.new(assets)return {assets=assets,cache={},order={}}end
function I.resolve(reg,class)
    if type(class)~="string" or #class>64 then class="Instance" end
    if reg.cache[class] then return table.clone(reg.cache[class]) end
    local k=class;local depth=0
    while k and not mappings[k] and depth<16 do k=R.classes[k] and R.classes[k].super;depth+=1 end
    local selected=mappings[k] or {"box","◇"};local icon=Icons.resolve(selected[1],reg.assets)
    local result={class=class,image=icon and icon.image,glyph=selected[2],fallback=k~=class}
    if #reg.order>=64 then reg.cache[table.remove(reg.order,1)]=nil end
    reg.order[#reg.order+1]=class;reg.cache[class]=result;return table.clone(result)
end
return I
