"""Compose the supported original native LocalScript with direct feature functions.
The original application prefix is selected from the verified original source.
No generated bundle, runtime module loader, indirect module registry or exported API is used.
"""
from pathlib import Path
import hashlib,json,re,sys,zipfile,xml.etree.ElementTree as ET
from xml.sax.saxutils import escape
W=Path(__file__).resolve().parent.parent
M=json.loads((W/'architecture.json').read_text())
P=M['modules'];order=M['dependencyOrder']
sha=lambda b:hashlib.sha256(b).hexdigest()
symbols={k:'feature_'+k.split(':')[1] for k in order}
assert len(symbols)==len(set(symbols.values()))==76
def read(path):return (W/path).read_text()
pat=re.compile(r'if script then require\(script\.Parent\.(?:(?:Parent\.(\w+)\.)?)(\w+)\) else require\("(?:(\./)|(\.\./(\w+)/))(\w+)"\)')
def transform_import(k,m):
    target=k.split(':')[0]+':'+m.group(2)
    assert m.group(2)==m.group(6) and target in symbols
    return symbols[target]
# This is the application foundation: original loc, supported original UI helpers,
# original UI variables and direct native construction. Existing features are
# inserted below as functions and data with lexical binding, not as ModuleScripts.
prefix=read('direct/original_native.lua')
out=['-- Arcsen_QA.lua | Original supported native LocalScript + Mega Update.\n-- Only an explicitly authorized native test experience; fixture default.\n-- No runtime module loading or public module return.\nif not script or not script:IsA("LocalScript") then return end -- DIRECT_NATIVE_ENTRY_GUARD\n'+prefix]
audit=[]
for k in order:
    info=P[k];b=read(info['path'])
    assert sha(b.encode())==info['sha256'],k
    if k in ('src:HistoryView','src:SettingsView','src:View'):
        # Source-line provenance verified by tools/import_direct_native.py and
        # architecture.json. These safe workflow routines already contain
        # literal original addchat, addset, MessageOut statements.
        pass
    deps=[k.split(':')[0]+':'+x.group(2) for x in pat.finditer(b)]
    assert sorted(deps)==sorted(info['dependencies'])
    b=pat.sub(lambda x:transform_import(k,x),b)
    assert not re.search(r'\brequire\s*\(',b),(k,'unresolved import')
    if k=='src:Layout':
        # Original constructor is above as actual application code, not a
        # replacement layout module or second UI constructor.
        a=b.index('-- DIRECT ORIGINAL SOURCE:');z=b.index('function Layout.mountOriginal(v,parent,branding)',a)
        b=b[:a]+b[z:]
        b=b.replace('return mountOriginalNative(v,parent,branding)','return mountOriginalNative(v,parent,branding)')
    if k=='src:View':
        b=b.replace('Layout.mountOriginal(self,parent,Branding)','mountOriginalNative(self,parent,Branding)')
        # Original CloseComposerMore workflow is a direct session function
        # with native cleanup; no legacy global dispatch.
        anchor='        local function bindOriginal(button,callback)'
        assert anchor in b
        b=b.replace(anchor,'''        if options.adoptRoot then
            app.CloseComposerMore=function()
                if self.destroyed or not self.inputOpen then return end
                self.inputOpen=false;self.iconOpen=false;self:refreshIconLibrary();self:applyLayout();self:updatePreview()
            end
        end
'''+anchor)
        b=b.replace('self.inputOpen=not self.inputOpen; if not self.inputOpen then self.iconOpen=false; self:refreshIconLibrary() end; self:applyLayout(); self:updatePreview()','if self.inputOpen and options.adoptRoot and app.CloseComposerMore then app.CloseComposerMore();return end\n            self.inputOpen=not self.inputOpen; if not self.inputOpen then self.iconOpen=false; self:refreshIconLibrary() end; self:applyLayout(); self:updatePreview()')
    if k=='src:Arcsen':
        # The native original loc is the actual application state for the
        # adopted original root. Feature state is attached to it directly.
        # Separate isolated fixture/test surfaces retain independent state.
        old='    local app=setmetatable({state=State.new(options.clock,options.settings),cleanup=Cleanup.new(),\n        destroyed=false,opened=false,options=options,env=env},Arcsen)'
        new='    local app\n    if options.adoptRoot then\n        if loc.state and not loc.destroyed then return nil,"Original native session already active." end\n        if loc.state then loc={} end -- never hand an old controller a new session\n        loc.state=State.new(options.clock,options.settings)\n        loc.cleanup=Cleanup.new()\n        loc.destroyed=false;loc.opened=false;loc.options=options;loc.env=env\n        app=setmetatable(loc,Arcsen)\n    else\n        app=setmetatable({state=State.new(options.clock,options.settings),cleanup=Cleanup.new(),\n            destroyed=false,opened=false,options=options,env=env},Arcsen)\n    end'
        assert old in b
        b=b.replace(old,new)
        b=b.replace('if not ok then app.engine:destroy();','if not ok then app.destroyed=true; app.engine:destroy();')
        anchor='    self.state.activeId=nil; self.state.bytes=0; self.state.messageCount=0; self.state.markCount=0; self.state.visualBytes=0; self.state.visualNodes=0'
        assert anchor in b
        b=b.replace(anchor,anchor+'''
    if self==loc then
        for _,name in ipairs({"gpt","f1","f2","bar","scr","inf2","chat","c_fr","c_scr","c_input","c_box","c_b_send","c_b_more","c_options","settingsPage","settings","IsArcsenChatOpen","CloseComposerMore"}) do self[name]=nil end
    end''')
    # Lexically scoped ordinary Lua definitions, evaluated once. The direct
    # symbol assignment is not a module return, function factory or lookup.
    if re.search(r'^return function\(',b,re.M):
        b=re.sub(r'^return function\(',symbols[k]+' = function(',b,count=1,flags=re.M)
    else:
        match=re.search(r'(?m)^return ([^\n]+)\s*\Z',b)
        assert match,k
        b=b[:match.start()]+symbols[k]+' = '+match.group(1)+'\n'
    block='\n-- Integrated feature: '+k.split(':')[1]+'\nlocal '+symbols[k]+'\ndo\n'+b+'\nend\n'
    out.append(block)
    audit.append({'source':info['path'],'originalSHA256':info['sha256'],'directBlockSHA256':sha(block.encode()),'dependencies':deps})
# Direct native host functions: no exposed Bundle table, no runtime loader.
# Existing auth, tester and provider restrictions are preserved in place.
original=read('host/launcher.lua')
a=original.index('table.freeze(Bundle)')
pre=original[:a]
post=original[a+len('table.freeze(Bundle)'):]
post=post[:post.index('-- ModuleScript mode is passive;')] if '-- ModuleScript mode is passive;' in post else post[:post.index('if script and script:IsA("LocalScript")')]
# The entry's lifetime connections must be disposed by the outer identity
# gate too, without relying on a subsequent host property change.
assert post.count('    return controller\nend')==2
post=post.replace('    return controller\nend','    return controller,nil,dispose\nend')
def direct_host(b):
    b=re.sub(r'resolve\("([^"]+)"\)',lambda x:symbols[x.group(1)],b)
    for name in ('mount','mountExperienceSettings','mountIntegratedQA','initializeOriginal'):
        b=b.replace('function Bundle.'+name+'(', 'local function '+name+'(')
        b=b.replace('Bundle.'+name+'(',name+'(')
        b=b.replace('Bundle.'+name,name)
    assert 'resolve(' not in b and 'Bundle.' not in b
    return b
host='local mounting = setmetatable({}, {__mode = "k"})\n'+direct_host(read('host/client_bridge.lua'))+'\n'+direct_host(pre)+'\n'+direct_host(read('host/experience_settings.lua'))+'\n'+direct_host(read('host/integrated_qa.lua'))+'\n'+direct_host(read('host/original_first.lua'))+'\n'+direct_host(post)
# use the original direct names at authorized native entry rather than generic
# parent auto-discovery. Rest of previous preflight/cleanup retained.
host=host.replace('local menu=screen:FindFirstChild("Menu")\n    local top=menu and menu:FindFirstChild("TopBar")\n    local holder=top and top:FindFirstChild("Holder")\n    local button=holder and holder:FindFirstChild("z8_ChatGPT")\n    local slot=menu and menu:FindFirstChild("ChatGPT")','''local Menu=screen:FindFirstChild("Menu")
    local top=Menu and Menu:FindFirstChild("TopBar")
    local holder=top and top:FindFirstChild("Holder")
    local vAI=holder and holder:FindFirstChild("z8_ChatGPT")
    local gpt=Menu and Menu:FindFirstChild("ChatGPT")
    local menu,button,slot=Menu,vAI,gpt''')
host=host.replace('function adapter:isOpen() return approved() and app.opened or false end','''function adapter:isOpen()
        if not approved() then return false end
        if nativeMenu and app.IsArcsenChatOpen then return app.IsArcsenChatOpen() end
        return app.opened
    end''')
out.append('\n-- Direct native initialization and existing authorization checks\n'+host)
# The optional temporary account diagnostic is removable without touching the
# original startup gate or any integrated feature code.
startup=read('direct/startup_diagnostics.lua')
account_qa='--without-temporary-account-qa' not in sys.argv
if account_qa:
    def replace_once(before,after):
        global startup
        assert startup.count(before)==1,before
        startup=startup.replace(before,after)
    replace_once('        if allowed==true then return p,"QA_IDENTITY_VERIFIED" end','''        if allowed==true then
            local account=temporaryAccountStatus(p)
            if account~="QA_ACCOUNT_NOT_CONFIGURED" and account~="QA_ACCOUNT_AUTHORIZED" then
                return p,"QA_TESTER_NOT_AUTHORIZED"
            end
            return p,"QA_IDENTITY_VERIFIED"
        end''')
    replace_once('    -- Set state last so an observing host never sees Ready before both results.','    local account=temporaryAccountStatus()\n    -- Set state last so an observing host never sees Ready before both results.')
    replace_once('        entry:SetAttribute("ArcsenQAHostStatus",host)','        entry:SetAttribute("ArcsenQAHostStatus",host)\n        entry:SetAttribute("ArcsenQAAccountStatus",account)')
    replace_once('    if detail and detail~="" then message=message.."\\n"..detail end','    message=message.."\\nAccount: "..account\n    if detail and detail~="" then message=message.."\\n"..detail end')
    replace_once('    local mounted,controller,why,release=pcall(launchOwnedLocalScript,entry)','''    if temporaryAccountStatus(player)~="QA_ACCOUNT_NOT_CONFIGURED" and ctx.mode~="Fixture" then
        startupReport(entry,"Failed",identity,host,"QA_ACCOUNT_FIXTURE_ONLY","Temporary account QA is Fixture only")
        return nil,"QA_ACCOUNT_FIXTURE_ONLY"
    end
    local mounted,controller,why,release=pcall(launchOwnedLocalScript,entry)''')
    replace_once('        if sessionHost()~="QA_HOST_AUTHORIZED" then stop("QA_HOST_AUTHORIZATION_REVOKED");return false end','        if temporaryAccountStatus(current)~="QA_ACCOUNT_NOT_CONFIGURED" and ctx.mode~="Fixture" then stop("QA_ACCOUNT_FIXTURE_ONLY");return false end\n        if sessionHost()~="QA_HOST_AUTHORIZED" then stop("QA_HOST_AUTHORIZATION_REVOKED");return false end')
    replace_once('        scope:connect(player:GetAttributeChangedSignal("ArcsenPrivateQAAuthorized"),verify)','        scope:connect(player:GetAttributeChangedSignal("ArcsenPrivateQAAuthorized"),verify)\n        scope:connect(player:GetAttributeChangedSignal("ArcsenQAAccountStatus"),verify)')
    startup=read('direct/account_qa_diagnostics.lua')+'\n'+startup
out.append('\n'+startup)
out.append('\n-- DIRECT LOCALSCRIPT ENTRY (no ModuleScript return)\nif script and script:IsA("LocalScript") then\n    launchVerifiedLocalScript(script)\nend\n')
artifact=''.join(out).encode()
# No production module system or exported Bundle.
assert not re.search(rb'\brequire\s*\(',artifact)
assert not re.search(rb'\b(?:factories|Bundle)\s*[.(\[]',artifact)
assert b'return Bundle' not in artifact
assert artifact.count(b'local function mountOriginalNative(')==1
assert artifact.startswith(b'-- Arcsen_QA.lua')
assert b'app=setmetatable(loc,Arcsen)' in artifact and b'local Menu=screen:FindFirstChild("Menu")' in artifact
if not account_qa:
    assert '--write-distribution' not in sys.argv and '--check-distribution' not in sys.argv,'Temporary-account-free verification must not overwrite QA distribution'
    assert sha(artifact)=='e1f4c9eca45ab421a1ae5a4d81a4ff8258e90ff5417c511bc697b4e2bdd964df','Account-free candidate differs from cb0d7df'
D=W/('direct-dist' if account_qa else 'direct-release-check');D.mkdir(exist_ok=True)
(D/'Arcsen_QA.lua').write_bytes(artifact)
if '--write-distribution' in sys.argv:(W.parent/'Arcsen_QA.lua').write_bytes(artifact)
if '--check-distribution' in sys.argv:assert (W.parent/'Arcsen_QA.lua').read_bytes()==artifact
# Same tested native host structure; single LocalScript source only.
template=(W/'host/qa_host_template.rbxmx').read_bytes()
model=template.replace(b'__ARCSEN_SOURCE__',escape(artifact.decode()).encode())
assert ET.fromstring(model).find('.//ProtectedString[@name="Source"]').text.encode()==artifact
(D/'Arcsen_Private_QA_Single_File_Host.rbxmx').write_bytes(model)
manifest={'originalReferenceBlob':'6d524df9d85a601eb5e77170fa274f50ada1b56f','originalNativeSHA256':sha(prefix.encode()),'sourceCount':65,'integratedSectionCount':76,'lexicallyBoundEdges':sum(len(x['dependencies']) for x in audit),'sourceSHA256':sha(artifact),'bytes':len(artifact),'rbxmxSHA256':sha(model),'sections':audit,'temporaryAccountQADiagnostics':account_qa}
(D/'Arcsen_Direct_Source_Manifest.json').write_text(json.dumps(manifest,indent=2)+'\n')
assert manifest['lexicallyBoundEdges']==193
print('PASS | original native LocalScript prefix, direct loc state, 76 lexical feature sections, 193 static links')
print('PASS | no runtime module loader, no exported Bundle, one LocalScript source')
print('PASS | generated native host embeds exact source',len(artifact),sha(artifact))
