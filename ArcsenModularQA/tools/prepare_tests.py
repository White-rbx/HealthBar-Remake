from pathlib import Path
import re,shutil,json
w=Path(__file__).resolve().parent.parent
t=w/'bundle-tests';t.mkdir(exist_ok=True)
m=json.loads((w/'architecture.json').read_text());lookup={v['path'][:-4]:k for k,v in m['modules'].items()}
body=(w/'dist/Arcsen_Private_QA.lua').read_bytes().removesuffix(b'\nreturn Bundle\n')
(t/'BundleTest.lua').write_bytes(body+b'\nreturn {resolve=resolve, Bundle=Bundle, liveWire=liveWire}\n')
for f in (w/'tests').glob('*.lua'):
    s=f.read_bytes()
    if f.name.startswith('run_') or f.name=='run.lua':
        def imp(q):
            p=q.group(1).decode().removeprefix('../')
            if p in lookup:return f'require("./BundleTest").resolve("{lookup[p]}")'.encode()
            if p=='./LiveWireTest':return b'require("./BundleTest").liveWire'
            return q.group()
        s=re.sub(rb'require\("([^"]+)"\)',imp,s)
    if f.name=='host_contract.lua':s=s.replace(b'../deliverables/',b'../dist/')
    (t/f.name).write_bytes(s)
# Native ModuleScript hierarchy double: actual canonical bodies, not flattened.
out=['local factories, nodes, root, loaded, loading = {}, {}, {}, {}, {}']
for k,v in m['modules'].items():
    _,group,file=v['path'].split('/'); name=file[:-4]
    out.append(f'root.{group}=root.{group} or {{Parent=root}}\nroot.{group}.{name}={{Parent=root.{group},key="{k}"}}\nnodes["{k}"]=root.{group}.{name}')
    out.append('factories["'+k+'"]=function(require,script)\n'+(w/v['path']).read_text()+'\nend')
out.append('''
local function nativeRequire(node)
    assert(type(node)=="table" and nodes[node.key]==node,"wrong native path")
    local key=node.key
    if loaded[key] then return loaded[key] end
    assert(not loading[key],"cycle")
    loading[key]=true
    local value=factories[key](nativeRequire,node)
    assert(type(value)=="table" or type(value)=="function",key)
    loading[key]=nil;loaded[key]=value
    return value
end
local order={'''+','.join('"'+k+'"' for k in m['dependencyOrder'])+'''}
for _,key in ipairs(order) do
    local value=nativeRequire(nodes[key]); assert(nativeRequire(nodes[key])==value,key)
end
local count=0;for _ in pairs(loaded) do count+=1 end
assert(count==76)
print("PASS | native grouped ModuleScript tree double: 76/76 resolved, cached, no cycles")
''')
(t/'NativeGroupedTest.lua').write_text('\n'.join(out))
