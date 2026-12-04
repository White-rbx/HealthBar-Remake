do
    local syntax=loc.API.Syntax
    local function token(source,language,lexeme,kind)
        for _,item in ipairs(syntax.tokenize(source,language)) do
            if item[3]==kind and source:sub(item[1],item[2]-1):find(lexeme,1,true) then return true end
        end
        return false
    end
    local docs={
        html='<!DOCTYPE html><html><style>body { color: cyan; }</style><script>const x = 1; console.log(x);</script></html>',
        css='body { color: cyan; margin: 1px; }', javascript='const say = (x) => console.log(x);',
        typescript='interface Person { name: string }\nconst person: Person = {name:"A"};',
        lua='local value = 1\nfunction say() print(value) end',
        luau='local label: TextLabel = Instance.new("TextLabel")\nlabel.Text = "A"',
        python='def greet():\n    print("hi")', rust='fn main() { let mut x = 1; println!("{}", x); }',
        c='#include <stdio.h>\nint main() { printf("x"); }', cpp='#include <iostream>\nint main() { std::cout << 3; }',
        json='{"name":"Arcsen","ready":true}', sql='SELECT name FROM users WHERE ready = 1;',
    }
    for language,source in pairs(docs) do
        local detected=syntax.detect(source,nil,"Auto Detect")
        assert(detected==language,language.." routed to "..detected)
        assert(#syntax.tokenize(source,language)>0)
    end
    print("PASS high-confidence offline detection across twelve representative code formats")
    assert(syntax.detect('print("Hello")')=="text")
    assert(syntax.detect("ผลทดสอบบนโทรศัพท์ผ่าน 3 รายการ")=="text")
    assert(syntax.detect(docs.html,"text")=="text")
    assert(syntax.detect(docs.html,"css","Auto Detect")=="html")
    assert(syntax.detect(docs.html,"css","AI Specified")=="css")
    assert(syntax.detect(docs.html,"css","Plain Text","py")=="python")
    assert(syntax.detect("body","invalid","Auto Detect",nil,"index.htm")=="html")
    assert(syntax.detect("generic","unknown")=="text")
    assert(#syntax.languages==29) -- auto, 27 groups, separate Lua and Luau
    for _,language in ipairs(syntax.languages) do
        if language~="auto" then
            assert(syntax.normalize(language)==language)
            assert(syntax.detect("sample",language,"AI Specified")==language)
        end
    end
    for alias,language in pairs({rs="rust",js="javascript",ts="typescript",cs="csharp",["c++"]="cpp",ps1="powershell",sh="shell",yml="yaml",md="markdown",tex="latex",txt="text"}) do
        assert(syntax.normalize(alias)==language)
    end
    print("PASS manual priority, explicit plain text, declared modes, aliases and ambiguity fallback")
    assert(token(docs.html,"html","body","identifier") and token(docs.html,"html","color","property") and token(docs.html,"html","const","keyword"))
    assert(token('<div aria-label="&<>">🪐</div>',"html","aria-label","attribute"))
    assert(token("--[==[\nlocal fake = 1\n]==]\nlocal s=[=[return 2]=]","luau","fake","comment"))
    assert(token("local s=[=[return 2]=]","luau","return","string"))
    assert(token('x="""def fake():\npass"""',"python","def fake","string"))
    assert(token('const x = `let word = "value"`',"javascript","let word","string"))
    assert(token('fn f<\'a>(x: &\'a str) { println!("x"); let s=r#"fn raw"#; }',"rust","'a","type"))
    assert(token('fn f() { println!("x"); let s=r#"fn raw"#; }',"rust","println!","directive"))
    assert(token('let s=r#"fn raw"#;',"rust","fn raw","string"))
    assert(token(docs.c,"c","#include","directive"))
    assert(token('{"a":"\\n"}',"json","a","property") and token('{"a":"\\n"}',"json","\\n","escape"))
    print("PASS stateful lexer handles embedded languages, multiline literals, Rust and C directives")
    local source='<!DOCTYPE html>\n<div>&<b>ไทย</b></div>'
    local captured=syntax.tokenize(source,"html")
    for _,theme in ipairs(syntax.themes) do
        local rich=syntax.rich(source,captured,1,#source,theme,22)
        assert(rich:find("&lt;",1,true) and rich:find("&amp;",1,true) and not rich:find("<div>",1,true))
        assert(rich:find("23  ",1,true))
    end
    assert(#syntax.tokenize(string.rep("long",20000),"lua")==0)
    print("PASS themes escape markup, preserve Unicode and respect tokenizer limits")
end

do
    local syntax=loc.API.Syntax
    local declared={
        csharp='using System; Console.WriteLine("hi");',
        java='public class Demo { static void main() {} }',
        go='package main\nfunc main() { println(`hi`) }',
        kotlin='val count = 1\nfun count(): Int = 1',
        swift='import Foundation\nlet count: Int = 1',
        php='<?php echo "hi";',
        ruby='def greet\n puts "hi"\nend',
        xml='<?xml version="1.0"?><sample count="1"/>',
        yaml='---\nname: Arcsen\nitems:\n  - sample',
        toml='[section]\ntitle = "Test"',
        ini='[section]\ncount = 1',
        shell='#!/bin/sh\necho "Hello"',
        powershell='param($name)\nWrite-Host $name',
        markdown='### Heading\n`sample`',
        latex=[=[\begin{matrix}1 & 2\end{matrix}]=],
    }
    for language,source in pairs(declared) do
        assert(syntax.detect(source,language,"AI Specified")==language and #syntax.tokenize(source,language)>0,language)
    end
    assert(syntax.detect(declared.yaml)=="yaml")
    assert(syntax.detect(declared.shell)=="shell")
    assert(syntax.detect(declared.powershell)=="powershell")
    assert(#syntax.tokenize('{"invalid": true,}',"json")>0)
    print("PASS remaining declared grammar families, YAML and shell signals, and invalid JSON literal fallback")
end
