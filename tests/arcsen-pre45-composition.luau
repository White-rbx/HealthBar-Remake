do
    local schema=loc.API.NativeSchema
    local document={type="interactive-panel",states={{id="show",kind="boolean",value=false}},layout={
        type="responsive",style={breakpoint=290,gap=nil,padding=4,background={12,24,36}},children={
            {type="checkbox",bind="show"},
            {type="group",when={ref="show"},style={flex=2},children={{type="text",label="Visible group"}}}
        }
    }}
    local defs,_,issue=loc.API.ValidateNativeInteractivePanel(document)
    assert(defs,issue and issue.code)
    local rows=schema.layoutLines(220,{{style={}},{style={}}},"responsive",1,4,document.layout.style)
    assert(#rows==2 and #rows[1]==1)
    rows=schema.layoutLines(360,{{style={width=100,flex=1}},{style={width=100,flex=2}}},"responsive",1,4,document.layout.style)
    assert(#rows==1 and rows[1][2].width>rows[1][1].width)
    local bad=table.clone(document.layout.style)
    bad.minWidth=320; bad.maxWidth=200
    document.layout.style=bad
    local rejected,_,detail=loc.API.ValidateNativeInteractivePanel(document)
    assert(not rejected and detail.code=="LAYOUT_STYLE_RANGE")
    document.layout.style={padding=4}
    document.layout.children[2].when={ref="unknown"}
    rejected,_,detail=loc.API.ValidateNativeInteractivePanel(document)
    assert(not rejected and detail.code=="BOOLEAN_REFERENCE")
    document.layout.children[2].when={ref="show"}
    local host=Instance.new("Frame")
    local function find(root,predicate)
        for _,node in ipairs(root:GetChildren()) do
            if predicate(node) then return node end
            local found=find(node,predicate)
            if found then return found end
        end
    end
    local function render()
        return loc.API.RenderNativeResponse(host,{{kind="block",data=document}},Color3.fromRGB(255,255,255),14,Enum.Font.SourceSans)
    end
    local first,second=render(),render()
    local visible=function(node) return node.Name=="NativeLayoutItem" and node.Visible==false end
    local group,otherGroup=find(first,visible),find(second,visible)
    local button=find(first,function(node) return node.Name=="NativePanelCheckbox" end)
    assert(group and otherGroup and button)
    button.Activated:Fire()
    assert(group.Visible and not otherGroup.Visible)
    first:Destroy()
    assert(button.Activated:Count()==0)
    host:Destroy()
    print("PASS 8 responsive composition checks")
end
do
    local art=loc.API.NativeIllustration
    local illustration={type="illustration",label="Moonlit mountain",viewBox={800,400},shapes={
        {type="gradient",x=0,y=0,width=800,height=400,fill={25,38,90},endColor={150,95,170}},
        {type="circle",x=505,y=45,width=60,height=60,fill={255,240,215},layer=2},
        {type="triangle",points={{0,380},{220,135},{570,380}},fill={42,57,86}},
        {type="path",points={{360,380},{520,230},{660,265},{800,130}},stroke={210,218,235},strokeWidth=3},
        {type="ellipse",x=520,y=45,width=60,height=20,layer=3}
    }}
    local doc={type="interactive-panel",states={},layout={type="group",children={illustration}}}
    local defs,_,detail=loc.API.ValidateNativeInteractivePanel(doc)
    assert(defs,detail and detail.code)
    assert(#art.fillStrips(illustration.shapes[3].points)==12)
    local glow=illustration.shapes[1]
    glow.endColor="rainbow"
    local rejected,_,issue=loc.API.ValidateNativeInteractivePanel(doc)
    assert(not rejected and issue.code=="ART_PROPERTY")
    glow.endColor={150,95,170}
    local original=illustration.shapes
    illustration.shapes=table.create(8,original[5])
    rejected,_,issue=loc.API.ValidateNativeInteractivePanel(doc)
    assert(not rejected and issue.code=="ART_BUDGET")
    illustration.shapes=original
    local parent=Instance.new("Frame")
    local root=loc.API.RenderNativeResponse(parent,{{kind="block",data=doc}},Color3.fromRGB(255,255,255),14,Enum.Font.SourceSans)
    local function find(object,name)
        for _,child in ipairs(object:GetChildren()) do
            if child.Name==name then return child end
            local nested=find(child,name)
            if nested then return nested end
        end
    end
    local sky=find(root,"Illustration_gradient")
    local moon=find(root,"Illustration_circle")
    local canvas=find(root,"NativeIllustration")
    assert(sky and moon and moon.ZIndex>sky.ZIndex and canvas.ClipsDescendants)
    canvas.AbsoluteSize=Vector2.new(240,120)
    assert(canvas.Size.Y.Offset==120 and moon.Size.X.Offset==18)
    parent:Destroy()
    print("PASS 6 illustration checks")
end
