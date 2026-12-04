do
    local md=loc.API.Markdown
    local levels=md.blocks("# One\n## Two\n### สาม 😀\n#### Four\n##### Five\n###### Six")
    for i=1,6 do assert(levels[i].kind=="heading" and levels[i].level==i) end
    print("PASS Markdown six compact heading levels")
    local parts=md.blocks("Para\n\n1. first\n  - nested\n    - [x] task\n> quote\n---")
    assert(parts[2].text=="" and parts[3].prefix=="1. " and parts[4].level==1)
    assert(parts[5].prefix=="☑ " and parts[6].kind=="quote" and parts[7].kind=="rule")
    print("PASS Markdown lists, paragraphs, task, quote and divider")
    assert(md.inline("**outer *inner* text** ~~old~~ ***new***",true)
        =="<b>outer <i>inner</i> text</b> <s>old</s> <b><i>new</i></b>")
    assert(md.inline("\\* <tag> `<b> $x$` ไทย 😀",true)=="* &lt;tag&gt; <font face=\"Code\">&lt;b&gt; $x$</font> ไทย 😀")
    print("PASS Markdown nested emphasis and escaping")
    assert(md.inline("[Read](https://example.org/) [X](javascript:run)",false)=="Read (https://example.org/) [X](javascript:run)")
    assert(md.inline("**open",true)=="**open" and md.blocks(string.rep("\n",161))==nil)
    print("PASS Markdown safe readable links, malformed fallback and block budget")
    local raw="~~~lua\n# source\n[[ARCSEN_NATIVE]]\n~~~~\n### After"
    local fenced=md.blocks(raw)
    assert(fenced[1].text=="# source\n[[ARCSEN_NATIVE]]" and fenced[1].info=="lua" and fenced[2].level==3)
    assert(md.blocks("```\n<text>")[1].text=="<text>")
    print("PASS Markdown fence protection and unclosed fence fallback")
    local native={kind="block",data={type="table"}}
    local projection=md.project({{kind="text",text="### Thai\n$a^2$ **square**"},native})
    local items,mathFound=loc.API.NativeMath.prepare(projection)
    assert(items[1].data.level==3 and items[2].kind=="math" and items[#items]==native and mathFound)
    print("PASS Markdown projection preserves Native blocks and inline math")
end

do
    local api=loc.API
    assert(api.Markdown.inline([=[Literal \(a_b^2\)]=],false)==[=[Literal \(a_b^2\)]=])
    local blocks=api.Markdown.blocks("$$\n### Literal math source\n$$\n### Rendered heading")
    assert(blocks[1].kind=="line" and blocks[1].text:find("### Literal",1,true) and blocks[2].kind=="heading")
    print("PASS Markdown preserves inline and multiline LaTeX source even when literal fallback is needed")
end
