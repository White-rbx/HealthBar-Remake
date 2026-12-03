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
