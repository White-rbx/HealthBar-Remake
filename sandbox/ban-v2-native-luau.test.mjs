import test from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync, mkdtempSync, writeFileSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { spawnSync } from 'node:child_process';

const read = name => readFileSync(new URL(name, import.meta.url), 'utf8');
const entry = read('BannedCenterLoaderPreview.lua');
const client = read('BanPolicyClientPreview.lua');
const server = read('ArcScriptCenterBanBridge.server.lua');
const topbar = read('RestrictedMode-Topbar-STAGING.lua');
const setup = read('ExperienceSettings-SetUp-Preview.lua');
const main = read('LoaderMainPreview.lua');
const rejoiner = read('Loader-UI-BanMode-STAGING.lua');
const arcsen = read('Arcsen-Preview.lua');
const section = (source, start, end) => {
 const first = source.indexOf(start);
 const last = source.indexOf(end, first + start.length);
 assert.ok(first >= 0 && last > first, start);
 return source.slice(first, last);
};
const files = {
 entry, client, server, topbar,
 legacyTester: read('LegacyMigrationNoticeTester.lua'),
 accountUi: read('ESLogin.lua'), accountClient: read('ASCAccountClientPreview.lua'),
 accountLoaderGate: read('ASCAccountLoaderGate.lua'),
 accountStudioBridge: read('ASCAccountStudioBridge.server.lua'),
 accountAccessChallenge: section(read('ASCAccountClientPreview.lua'),
   'local function accessChallenge(reply, status, raw)',
   'local function send(route, body, authenticated, revokedSession)') + '\nreturn accessChallenge',
 testerUi: read('ESLoginTesterPreview.lua'), testerEntry: read('ASCAccountTesterPreview.lua'),
 sandboxEntry: read('ASCAccountLoaderPreview.lua'),
 boot: section(main, 'local policyMode =', '-- ASC BAN V2 BOOTSTRAP END') + '\nreturn policyMode',
 waiting: section(rejoiner, 'local function canContinue()', '-- Continue (ONE TIME)') + '\nreturn canContinue',
 warning: section(main, '-- ASC POLICY WARNING BEGIN', '-- ASC POLICY WARNING END') + '\nsetupWarningReady = true; return syncPolicyWarning',
 legacyNotice: section(main, '-- ASC LEGACY INFORMATION BEGIN', '-- ASC LEGACY INFORMATION END') + '\nreturn showLegacyMigrationNotice',
 renderer: main.split('local sourceUI = [=====[')[1].split(']=====]')[0],
 warningQueue: section(main, 'local function showNext()', '-- Server warnings are already-verified') + '\nreturn api',
 gateCheck: section(arcsen, '    local function check()', '    local controller = {') + '\nreturn check',
 setup: section(setup, 'local function renderBanBlock(item)', '-- Restricted Mode is NOT SetUp-only.') +
  '\nreturn banData',
 startup: section(main, 'local function canStartMain()', 'if not canStartMain() then') + '\nreturn canStartMain',
 main: section(main, '-- ASC BAN V2 MAIN REFRESH BEGIN', '-- ASC BAN V2 MAIN REFRESH END'),
 sendButton: section(arcsen, 'loc.API.UpdateSendButton = function()', '-- Context-sensitive chat-tip typewriter.') + '\nreturn loc.API.UpdateSendButton',
 accountCard: section(arcsen, '-- The account Preview uses the same settings renderer', '-- Lightweight diagnostics within existing Arcsen Settings'),
 leaderboardCards: section(arcsen, '        local function renderRankings(items)', '        refreshLeaderboard = function(force)') + '\nreturn renderRankings',
 signOut: section(main, '-- Ban in-game never reaches here. Restricted Mode deliberately loads MAIN',
    'local isRestrictedMode =') + '\nreturn bootEnv.__ASC_ACCOUNT_SIGN_OUT',
 arcsen: section(arcsen, '    local function apply(status, reason)', '    -- Use a fixed production origin') +
  '\nreturn apply',
};

const fakeRuntime = String.raw`
local now = 0
local queue = {}
local runtime = {
    os = { clock = function() return now end, time = function() return math.floor(now) end, date = os.date },
    warn = function() end,
}
local function post(delay, thread, ...)
    table.insert(queue, { at = now + delay, thread = thread, args = table.pack(...) })
end
runtime.task = {
    spawn = function(fn, ...) post(0, coroutine.create(fn), ...) end,
    defer = function(fn, ...) post(0, coroutine.create(fn), ...) end,
    delay = function(delay, fn, ...) post(delay, coroutine.create(fn), ...) end,
    wait = function(delay)
        post(delay or 0.01, coroutine.running())
        coroutine.yield()
    end,
}
local function advance(to)
    while true do
        local index
        for k, event in ipairs(queue) do
            if event.at <= to and (not index or event.at < queue[index].at) then index = k end
        end
        if not index then break end
        local event = table.remove(queue, index)
        now = event.at
        local ok, why = coroutine.resume(event.thread, table.unpack(event.args, 1, event.args.n))
        assert(ok, why)
    end
    now = to
end

local function run(name, additions, ...)
    local env = table.clone(runtime)
    for key, value in pairs(additions or {}) do env[key] = value end
    return setfenv(assert(loadstring(sources[name], name)), setmetatable(env, { __index = getfenv() }))(...)
end
local function policy(state, checkedAt, nextCheckAt, duration, expires)
    return {
        ok = true, identityVerified = true, subject = "451", checkedAt = checkedAt, nextCheckAt = nextCheckAt,
        state = state,
        ban = state ~= "clear" and {
            selection = state, reason = "Synthetic <record>", description = "QA only",
            duration = duration or "permanent", expiresAt = expires,
        } or nil,
    }
end
local function signal()
    local callbacks, waiting = {}, nil
    return {
        Connect = function(_, fn)
            callbacks[fn] = true
            return { Disconnect = function() callbacks[fn] = nil end }
        end,
        Wait = function()
            waiting = coroutine.running()
            coroutine.yield()
        end,
        Fire = function(_, ...)
            if waiting then post(0, waiting); waiting = nil end
            for fn in pairs(callbacks) do fn(...) end
        end,
    }
end
`;

function luau(script) {
 const tmp = mkdtempSync(join(tmpdir(), 'asc-ban-luau-'));
 try {
  const path = join(tmp, 'run.luau');
  const lines = Object.entries(files).map(([name, source]) => {
   const bracket = '='.repeat(15);
   assert.ok(!source.includes(']' + bracket + ']'));
   return name + '=[' + bracket + '[' + source + ']' + bracket + ']';
  });
  writeFileSync(path, 'local sources = {\n' + lines.join(',\n') + '\n}\n' + fakeRuntime + script);
  const result = spawnSync(process.env.LUAU_BIN || 'luau', [path], { encoding: 'utf8', timeout: 10000 });
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr || result.stdout);
 } finally {
  rmSync(tmp, { recursive: true, force: true });
 }
}

test('standalone tester preserves WarningUI styling, queue and informational notice logic', () => {
 const original=files.renderer;
 const tester=files.legacyTester.replace(/^ {4}/gm,'').replace(/<= now\(\)/g,'<= os.time()');
 for(const [start,end] of [
  ['local function Corner','-- ====FUNCTION UIPADDING'],
  ['local function makeButtonCallback','-- Server warnings are already-verified'],
 ]){
  const expected=section(original,start,end).trim();
  assert.ok(tester.includes(expected),start+' must match the original WarningUI');
 }
 const description=source=>source.match(/"ExperienceSettings is upgrading to a new account system![\s\S]+?old system are now being upgraded to the new system\."/)[0].replace(/^\s*/gm,'');
 assert.equal(description(files.legacyTester),description(main));
 assert.doesNotMatch(files.legacyTester,/HttpGet|HttpService|RequestAsync|CoreGui|getgenv|loadstring|require\s*\(|RemoteFunction|ServerScriptService/);
});

test('Luau VM: standalone legacy tester gates locally and uses original queue without account state', () => {
 luau(String.raw`
local instances={}
local function make(class)
 local obj={ClassName=class,Rotation=0,Activated=signal(),Destroying=signal(),AbsoluteSize={X=320,Y=260}}
 function obj:GetPropertyChangedSignal(name) assert(name=="AbsoluteSize");return signal() end
 function obj:FindFirstChild(name)
    for _,child in ipairs(instances) do if child.Parent==self and child.Name==name then return child end end
 end
 function obj:FindFirstChildOfClass(kind)
    for _,child in ipairs(instances) do if child.Parent==self and child.ClassName==kind then return child end end
 end
 function obj:Destroy()
    self.Destroying:Fire()
    for _,child in ipairs(instances) do if child.Parent==self then child:Destroy() end end
    self.Parent=nil
 end
 table.insert(instances,obj)
 return obj
end
local root=make("PlayerGui")
local player={UserId=7,WaitForChild=function(_,name) assert(name=="PlayerGui");return root end}
local tween={Create=function(_,instance,_,props)
 return {Play=function() for k,v in pairs(props) do instance[k]=v end end}
end}
local function enum()
 return setmetatable({}, {__index=function(t,k) local v=enum();rawset(t,k,v);return v end})
end
local ctor={new=table.pack,fromRGB=table.pack,fromOffset=table.pack}
local env={
 game={GetService=function(_,name)
    if name=="Players" then return {LocalPlayer=player} end
    assert(name=="TweenService",name)
    return tween
 end},
 Enum=enum(),Instance={new=make}
}
for _,name in ipairs({"UDim","UDim2","Vector2","Color3","ColorSequenceKeypoint","ColorSequence","NumberSequenceKeypoint","NumberSequence","TweenInfo"}) do env[name]=ctor end
run("legacyTester",env)
assert(not root:FindFirstChild("LegacyMigrationNoticeTester"))
player.UserId=8728964745
run("legacyTester",env)
local control=assert(root:FindFirstChild("LegacyMigrationNoticeTester"))
local count=#instances
run("legacyTester",env)
assert(#instances==count,"same-client re-execution creates no duplicate controls")
local panel=control:FindFirstChild("PreviewControls")
local status=panel:FindFirstChild("PreviewStatus")
local destination=panel:FindFirstChild("MockMigration")
local function tap(name)
 assert(panel:FindFirstChild(name)).Activated:Fire()
end
local function popup()
 return root:FindFirstChild("LegacyMigrationNoticeTesterWarning"):FindFirstChild("Holder"):FindFirstChild("PopUp")
end
local function press(name)
 assert(popup():FindFirstChild("Tab"):FindFirstChild(name)).Activated:Fire()
 advance(now+1)
end
assert(panel:FindFirstChild("PreviewLabel").Text:find("TESTER PREVIEW",1,true))
for _,case in ipairs({
 {"SelectNonParticipant","did not participate"},
 {"SelectExcluded","excluded"},
 {"SelectMigrated","already migrated"},
}) do
 tap(case[1])
 tap("ShowUpgrade")
 assert(not popup() and not destination.Visible)
 assert(status.Text:find(case[2],1,true))
end
tap("SelectEligible")
tap("SimulatePolicy")
tap("ShowUpgrade")
tap("ShowUpgrade")
assert(status.Text:find("No duplicate",1,true))
assert(popup():FindFirstChild("Title").Text=="[CLIENT] Policy Warning Preview")
press("Button1")
assert(popup():FindFirstChild("Title").Text=="Account Upgrade")
assert(popup():FindFirstChild("MessageScroll"):FindFirstChild("Description").Text:find("Legacy Account",1,true))
press("Button2")
assert(not popup() and not destination.Visible)
tap("ShowUpgrade")
assert(not popup())
tap("ResetPreview")
tap("ShowUpgrade")
press("Button1")
assert(not popup() and destination.Visible)
assert(destination.Text:find("No credentials or permissions granted",1,true))
tap("ResetPreview")
assert(not destination.Visible and not popup())
assert(status.AutomaticSize==env.Enum.AutomaticSize.Y and destination.AutomaticSize==env.Enum.AutomaticSize.Y)
for _,case in ipairs({{"SelectZeroUsage","0 seconds"},{"SelectOutsideTop50","rank 57"}}) do
 tap(case[1])
 assert(status.Text:find(case[2],1,true))
 tap("ShowUpgrade")
 assert(popup():FindFirstChild("Title").Text=="Account Upgrade")
 local size=popup().Size
 assert(size[1]<=320-24 and size[2]<=260-16)
 tap("ResetPreview")
end
tap("SimulateExpiry")
assert(popup():FindFirstChild("Title").Text=="[CLIENT] Policy Warning Preview")
press("Button1")
assert(not popup() and status.Text:find("expired",1,true))
tap("ResetPreview")
tap("SimulatePriority")
press("Button1")
assert(popup():FindFirstChild("Title").Text=="Account Upgrade")
`);
});

test('Luau VM: bridge derives the subject, enforces one request in flight, and fails closed', () => {
 luau(String.raw`
local players = { PlayerRemoving = signal() }
local player = { Parent = players, UserId = 451 }
local remote = { SetAttribute = function(self, key, value) self[key] = value end }
local requests, response = 0, policy("clear", 100, 130)
local services = {
    Players = players,
    ReplicatedStorage = {},
    HttpService = {
        GetSecret = function(_, name)
            assert(name == "BAN_GAME_SERVER_SECRET")
            return { AddPrefix = function(_, prefix) assert(prefix == "Bearer "); return "mock only" end }
        end,
        JSONEncode = function(_, body)
            assert(body.userId == "451" and body.universeId == "999")
            assert(body.noticeId == nil and body.description == nil)
            return "mock request body"
        end,
        RequestAsync = function(_, request)
            assert(request.Url:match("arcscriptcenter%-ban%-v2%-qa.+/policy$"))
            assert(request.Method == "POST" and request.Headers.Authorization == "mock only")
            requests += 1
            runtime.task.wait(3)
            return { Success = response.ok, Body = "mock response body" }
        end,
        JSONDecode = function() return response end,
    },
}
run("server", {
    game = { GameId = 999, GetService = function(_, name) return services[name] end },
    script = { GetAttribute = function() return nil end },
    Instance = { new = function(class) assert(class == "RemoteFunction"); return remote end },
})
assert(remote.Parent == services.ReplicatedStorage and remote.IsolatedQA == true)
assert(remote.OnServerInvoke(player, "admin").code == "invalid_request")
assert(remote.OnServerInvoke(player, "appeal", {}, "invalid").code == "invalid_request")
runtime.task.spawn(function()
    assert(remote.OnServerInvoke(player, "policy", "999999", "spoof").state == "clear")
end)
advance(2.5)
assert(remote.OnServerInvoke(player, "policy").code == "rate")
advance(3)
assert(requests == 1)
response = { ok = false, code = "identity_unavailable" }
runtime.task.spawn(function()
    assert(remote.OnServerInvoke(player, "policy").code == "identity_unavailable")
end)
advance(6)
runtime.task.spawn(function()
    assert(remote.OnServerInvoke(player, "policy").code == "server_unavailable")
end)
advance(7)
player.Parent = nil
players.PlayerRemoving:Fire(player)
advance(9)
`);
});

test('Luau VM: policy rejects stale, wrong-subject and expired results, including a late HTTP reply', () => {
 luau(String.raw`
local response, delay, invoked = nil, 0, 0
local bridge = {
    IsA = function(_, name) return name == "RemoteFunction" end,
    GetAttribute = function() return true end,
    InvokeServer = function(_, op)
        assert(op == "policy")
        invoked += 1
        local body = response
        if delay > 0 then runtime.task.wait(delay) end
        return body
    end,
}
local client = run("client", {
    game = { GetService = function(_, name)
        if name == "Players" then return { LocalPlayer = { UserId = 451 } } end
        return { WaitForChild = function() return bridge end }
    end },
    Instance = { new = function()
        local event = signal()
        return { Event = event, Fire = function() event:Fire() end, Destroy = function() end }
    end },
})
local function call()
    local result
    runtime.task.spawn(function() result = client.policy() end)
    return function() return result end
end
response = policy("restricted_mode", 100, 130)
local first = call()
advance(0)
assert(first().state == "restricted_mode" and client.secondsRemaining(first()) == 29)
response = policy("clear", 102, 132)
response.subject = "452"
local subject = call()
advance(2)
assert(subject() == nil and client.secondsRemaining(first()) == 0)
response = policy("clear", 99, 129)
local stale = call()
advance(4)
assert(stale() == nil)
response = policy("ban_ingame", 103, 106, "temporary", 106)
delay = 2.5
local expired = call()
advance(5)
assert(client.policy() == nil and invoked == 4)
advance(7)
assert(expired() == nil)
response = policy("clear", 110, 140)
delay = 10
local late = call()
advance(15)
assert(late() == nil)
response = policy("clear", 118, 148)
delay = 0
local renewed = call()
advance(16)
assert(renewed().state == "clear")
advance(18)
assert(client.secondsRemaining(renewed()) == 26)
`);
});

test('Luau VM: Ban in-game stays in SetUp through outage and only resumes on a server change', () => {
 luau(String.raw`
local function simulate(mode, duration, updated)
    local reason = policy(mode, 100, 103, duration, duration == "temporary" and 103 or nil)
    local seen, completed = 0, false
    local ui = { Folder = { Parent = true }, twarn = { Text = "Loading" }, Canvas = {}, btnBar = {}, CanBar = {} }
    local env = {
        __ASC_BAN_V2_PREVIEW = true,
        __ASC_BAN_V2_CLIENT = {
            secondsRemaining = function() return 2 end,
            policy = function()
                seen += 1
                if seen == 1 then return reason end
                if seen == 2 then return nil end
                return updated
            end,
        },
    }
    ui.getgenv, ui.qaEnv = function() return env end, env
    ui.UDim2 = { new = function() return {} end }
    ui.Enum = { AutomaticSize = { Y = true, None = false }, ScrollingDirection = { Y = true },
        TextYAlignment = { Top = 1, Center = 2 } }
    ui.Instance = { new = function() return { Destroy = function() end } end }
    runtime.task.spawn(function() run("setup", ui); completed = true end)
    local start = now
    advance(start)
    if mode == "ban_ingame" then
        assert(not completed and env.__ES_BANNED and ui.btnBar.Visible)
        assert(ui.twarn.Text:find(duration) and ui.twarn.Text:find("Synthetic &lt;record&gt;"))
        advance(start + 2)
        assert(not completed and env.__ASC_BAN_POLICY_ERROR)
        assert(ui.twarn.Text:find("Could not verify"))
        assert(not ui.twarn.Text:find("unbanned"))
        advance(start + 7)
    end
    assert(completed and not env.__ES_BANNED and not env.__ASC_BAN_POLICY_ERROR)
    assert(env.__ES_RESTRICTED_MODE == (mode == "restricted_mode" or updated.state == "restricted_mode"))
end
simulate("ban_ingame", "temporary", policy("clear", 109, 139))
simulate("ban_ingame", "permanent", policy("restricted_mode", 109, 139))
simulate("restricted_mode", "temporary", policy("clear", 109, 139))
simulate("restricted_mode", "permanent", policy("clear", 109, 139))
`);
});

test('Luau VM: Restricted Loader tools restore only while clear is fresh; tighter status needs Rejoin', () => {
 luau(String.raw`
local mode = policy("restricted_mode", 100, 130)
mode.lease = 6
local env = { __ASC_BAN_V2_STATE = mode, __ES_RESTRICTED_MODE = true }
local ui = { Enabled = true }
local holder = { Parent = true }
local failed, restored, didStop, checked = false, 0, false, 0
env.__ASC_BAN_V2_CLIENT = {
    secondsRemaining = function(status) return status and math.max(0, status.lease - now) or 0 end,
    policy = function()
        checked += 1
        if checked == 1 then
            runtime.task.wait(3)
            return nil
        elseif checked == 2 then
            local clear = policy("clear", 112, 142)
            clear.lease = now + 2
            return clear
        elseif checked == 3 then
            local clear = policy("clear", 116, 146)
            clear.lease = now + 10
            return clear
        else
            local restricted = policy("restricted_mode", 130, 160)
            restricted.lease = now + 10
            return restricted
        end
    end,
}
env.ESRestrictedTopbarController = { stop = function() didStop = true end }
run("main", {
    asrt = holder, bootEnv = env, display = ui, displayProperty = "Enabled",
    isRestrictedMode = true, priorDisplay = true,
    loadTool = function()
        assert(ui.Enabled == false and env.__ES_RESTRICTED_MODE)
        if restored < 3 then restored += 1; runtime.task.wait(1) end
    end,
    warn = function() failed = true end,
})
advance(5)
assert(ui.Enabled and checked == 1)
advance(6)
assert(not ui.Enabled and failed)
advance(12)
assert(not ui.Enabled and restored == 1 and not didStop)
advance(14.5)
assert(not ui.Enabled and restored == 3 and not didStop)
advance(15.5)
assert(ui.Enabled and didStop and env.__ES_RESTRICTED_MODE == false)
env.__ASC_REQUEST_BAN_REFRESH()
advance(17.5)
assert(not ui.Enabled and checked == 4)
holder.Parent = nil
advance(20)
`);
});

test('Luau VM: TopBar and Arcsen Chat lock and restore original interaction and color', () => {
 luau(String.raw`
local function button(name, parent)
    return { Name = name, Parent = parent, Visible = true, Active = true, Interactable = true,
        AutoButtonColor = true, BackgroundColor3 = "original",
        IsA = function(_, kind) return kind == "GuiButton" end }
end
local holder = { DescendantAdded = signal() }
local allowed = button("z8_ChatGPT", holder)
local editor = button("Editor", holder)
holder.GetChildren = function() return { allowed, editor } end
holder.GetDescendants = holder.GetChildren
local top = { ChildAdded = signal(), FindFirstChild = function(_, name)
    if name == "Holder" then return holder end
end }
local function parent(child) return { FindFirstChild = function() return child end } end
local color = { fromRGB = function(r, g, b) assert(r == 89 and g == 89 and b == 89); return "gray" end }
local env = { __ES_RESTRICTED_MODE = true, __ES_BAN_SELECTION = "restricted_mode" }
assert(run("topbar", {
    Color3 = color, getgenv = function() return env end,
    game = { GetService = function() return parent(parent(parent(top))) end },
}))
local newButton = button("Search", holder)
holder.DescendantAdded:Fire(newButton)
assert(allowed.Interactable and editor.Interactable == false and newButton.BackgroundColor3 == "gray")
env.ESRestrictedTopbarController.stop()
assert(editor.Interactable and editor.BackgroundColor3 == "original" and newButton.Interactable)

local new, send, history, input, chat, box = button("New", {}), button("Send", {}), {}, {}, {}, { TextEditable = true }
local opened, loc = false, { API = {} }
local apply = run("arcsen", {
    env = env, loc = loc, gate = {}, new = new, c_b_send = send, scr = history, c_input = input, c_scr = chat,
    c_box = box, overlay = {}, saved = { newVisible = true, textEditable = true, interaction = { true, true, true, true } },
    Color3 = color, showSettings = function() opened = true end,
})
apply("banned")
assert(opened and loc.API.PolicyReadOnly and not new.Interactable and not send.Interactable)
assert(new.BackgroundColor3 == "gray" and not box.TextEditable)
env.__ES_RESTRICTED_MODE = false
apply("not_banned")
assert(new.Interactable and send.Interactable and new.BackgroundColor3 == "original" and box.TextEditable)
`);
});

test('Luau VM: Get Load never grants main from an expired SetUp decision', () => {
 luau(String.raw`
local stale = policy("clear", 100, 130)
local latest
local checks = 0
local env = {
    __ASC_BAN_V2_PREVIEW = true, __ASC_BAN_V2_STATE = stale, __ES_LOAD_GRANTED = true,
    __ASC_BAN_V2_CLIENT = {
        secondsRemaining = function(status) return status == latest and status ~= nil and 15 or 0 end,
        policy = function() checks += 1; return latest end,
    },
}
local canStart = run("startup", { bootEnv = env })
assert(not canStart() and checks == 1 and env.__ASC_BAN_POLICY_ERROR and not env.__ES_LOAD_GRANTED)
latest = policy("restricted_mode", 131, 161)
assert(canStart() and checks == 2 and env.__ES_RESTRICTED_MODE and not env.__ES_BANNED)
assert(canStart() and checks == 2)
latest = policy("ban_ingame", 140, 170)
assert(not canStart() and checks == 3 and env.__ES_BANNED and not env.__ASC_BAN_POLICY_ERROR)
`);
});

test('Luau VM: default QA entry needs no Roblox server or login and rechecks on each launch', () => {
 luau(String.raw`
local userId, lookups = 9777206932, 0
local state = "restricted_mode"
local response, received
local additions = {
    getgenv = function() return {} end,
    game = { GetService = function(_, name)
        if name == "Players" then return { LocalPlayer = { UserId = userId } } end
        assert(name == "HttpService", "the public policy must not access ReplicatedStorage")
        return {
            JSONEncode = function(_, value)
                assert(value.userId == tostring(userId) and next(value, "userId") == nil)
                return "mock body"
            end,
            JSONDecode = function(_, raw) assert(raw == "mock policy");return response end,
        }
    end },
    request = function(req)
        assert(req.Url:match("arcscriptcenter%-ban%-policy%-qa.+/status$"))
        assert(req.Method == "POST" and req.Body == "mock body")
        assert(req.Headers.Authorization == nil and req.Headers.Cookie == nil)
        lookups += 1
        return { StatusCode = 200, Body = "mock policy" }
    end,
    Instance = { new = function()
        local event = signal()
        return { Event = event, Fire = function() event:Fire() end, Destroy = function() end }
    end },
}
local published
local internal = {}
run("entry", {
    getgenv = function() return internal end,
    game = { HttpGet = function(_, url)
        assert(url:match("/LoaderMainPreview%.lua$"))
        return 'local mode = ...; capture(mode)'
    end },
    loadstring = function(source) return setfenv(assert(loadstring(source)), { capture = function(mode)
        assert(internal.__ASC_BAN_V2_PREVIEW == true)
        published = mode
    end }) end,
})
assert(published == "public_qa" and internal.__ASC_BAN_V2_PREVIEW == nil)
local function launch(state)
    response = policy(state, 100 + math.floor(now), 130 + math.floor(now))
    response.subject, response.identityVerified, response.ban = tostring(userId), false, nil
    response.notice = state ~= "clear" and { duration = "permanent", reason = "Footsteps" } or nil
    local client = run("client", additions, published)
    assert(client.publicLookup)
    local result
    runtime.task.spawn(function() result = client.policy() end)
    advance(now)
    assert(result and result.identityVerified == false and result.state == state)
    local env = {
        __ASC_BAN_V2_PREVIEW = true, __ASC_BAN_V2_CLIENT = client, __ASC_BAN_V2_STATE = result,
    }
    local canStart = run("startup", { bootEnv = env })
    assert(canStart() == (state ~= "ban_ingame"))
    assert(env.__ES_RESTRICTED_MODE == (state == "restricted_mode"))
    assert(env.__ES_BAN_SELECTION == (state ~= "clear" and state or nil))
    local setupEnv = {
        __ASC_BAN_V2_PREVIEW = true,
        __ASC_BAN_V2_CLIENT = {
            publicLookup = true,
            policy = function() return result end,
            secondsRemaining = function() return 10 end,
        },
    }
    local setupUi = { Folder = { Parent = true }, twarn = { Text = "Setup" }, Canvas = {}, btnBar = {}, CanBar = {},
        getgenv = function() return setupEnv end, qaEnv = setupEnv,
        UDim2 = { new = function() return {} end },
        Enum = { AutomaticSize = { Y = true }, ScrollingDirection = { Y = true }, TextYAlignment = { Top = 1 } },
        Instance = { new = function() return {} end },
    }
    runtime.task.spawn(function() run("setup", setupUi) end)
    advance(now)
    assert(setupEnv.__ES_BANNED == (state == "ban_ingame"))
    if state == "ban_ingame" then
        assert(setupUi.twarn.Text:find("Ban in%-game") and setupUi.twarn.Text:find("Footsteps"))
        setupUi.Folder.Parent = nil
        advance(now + 0.25)
    end
end
launch(state)
advance(4)
launch("clear")
advance(7)
launch("ban_ingame")
assert(lookups == 3)
`);
});

test('Luau VM: direct Loader boot uses public QA, restricted continues, and Arcsen fails closed', () => {
 luau(String.raw`
local env = {}
local mode = run("boot", {
    getgenv = function() return env end,
    game = { HttpGet = function(_, url)
        assert(url:match("/BanPolicyClientPreview%.lua$"))
        return 'return {mode=...}'
    end },
})
assert(mode == "public_qa" and env.__ASC_BAN_V2_CLIENT.mode == mode and env.__ASC_BAN_V2_PREVIEW)
local setup = { __ASC_BAN_V2_PREVIEW = true, __ES_RESTRICTED_MODE = true }
local waiting = run("waiting", {
    _boot = setup, loc = { canLoad = function() return true end },
    Data = { Loader = { AlwaysLoad = false } }, manualLoadRequested = false,
})
assert(waiting())
setup.__ES_RESTRICTED_MODE = false
assert(not waiting())
local gate, applied = {}, nil
local check = run("gateCheck", {
    gate = gate, run = true, loc = { BanQAPolicyExpected = true },
    apply = function(state) applied = state end,
    post = function() error("QA must not fall back to the Signed UI Policy") end,
})
assert(not check() and not gate.policyValid and applied == "unknown")
local restricted = { state = "restricted_mode", identityVerified = false }
check = run("gateCheck", {
    gate = gate, run = true, loc = { BanQAPolicyExpected = true }, env = { __ASC_BAN_V2_STATE = restricted },
    banPolicyClient = { secondsRemaining = function() return 29 end },
    apply = function(state) applied = state end,
})
assert(check() and applied == "restricted_mode" and gate.policyValid and not gate.identityVerified)
`);
});

test('Luau VM: Client WarningUI displays the four combinations, suppresses polling repeats and can retry errors', () => {
 luau(String.raw`
local warnings, dismissed = {}, 0
local env = {}
local fail = false
env.WarningUI = {
    dismissClient = function(key)
        assert(key == "ArcScriptCenterBanPolicy")
        dismissed += 1
    end,
    showClient = function(payload)
        if fail then error("synthetic renderer failure") end
        table.insert(warnings, payload)
        return true
    end,
}
local publish = run("warning", { bootEnv = env })
publish({state="clear"})
advance(0)
assert(#warnings == 0)
local function submit(state, duration, expires, revision)
    publish({ state = state, notice = { reason = "Footsteps", duration = duration, expiresAt = expires, revision = revision } })
end
for _, mode in ipairs({"restricted_mode", "ban_ingame"}) do
    submit(mode, "permanent")
    advance(now)
    local latest = warnings[#warnings]
    assert(latest.description:find("Footsteps") and latest.description:find("Permanent"))
    assert(latest.compact == (mode == "restricted_mode"))
    submit(mode, "temporary", 1795189200)
    advance(now)
    assert(warnings[#warnings].description:find("Temporary") and warnings[#warnings].description:find("ICT"))
end
assert(#warnings == 4)
submit("ban_ingame", "temporary", 1795189200)
publish(nil)
advance(now)
assert(#warnings == 4)
fail = true
submit("ban_ingame", "temporary", 1795189200, "new case")
advance(now)
assert(#warnings == 4)
fail = false
submit("ban_ingame", "temporary", 1795189200, "new case")
advance(now)
assert(#warnings == 5)
local before = dismissed
publish({state="clear"})
advance(now)
assert(dismissed == before + 1 and #warnings == 5)
submit("ban_ingame", "temporary", 1795189200, "new case")
advance(now)
assert(#warnings == 6)
`);
});

test('Luau VM: existing WarningUI replaces only its matching Client warning', () => {
 luau(String.raw`
local called, lifecycle = {}, {}
local state = { queue = {} }
local api = run("warningQueue", {
    api = {}, state = state,
    makeButtonCallback = function() return nil end,
    pop = function(title, _, _, _, _, onClose, _, _, compact)
        table.insert(called, { title = title, compact = compact })
        local closed = false
        local close = function()
            if closed then return end
            closed = true
            table.insert(lifecycle, title)
            onClose()
        end
        return { close = close }
    end,
})
assert(api.showClient({title="Independent",description="An existing unrelated warning."}))
assert(api.showClient({title="Old policy",description="First",clientKey="ban",compact=true}))
api.dismissClient("ban")
assert(#called == 1 and #lifecycle == 0)
assert(api.showClient({title="New policy",description="Second",clientKey="ban",compact=true}))
state.active.close()
advance(now)
assert(#called == 2 and called[2].title == "[CLIENT] New policy" and called[2].compact)
api.dismissClient("ban")
advance(now)
assert(#lifecycle == 2 and state.active == nil)
`);
});

test('Luau VM: full WarningUI renders with no global Workspace alias and replaces its popup', () => {
 luau(String.raw`
local env, instances, deferred = {}, {}, {}
local function make(class)
    local obj = { class = class, BackgroundTransparency = 0, Rotation = 0, MouseButton1Click = { Connect = function(self, fn) self.fn = fn end } }
    function obj:FindFirstChildOfClass(kind)
        for _, child in ipairs(instances) do if child.Parent == self and child.class == kind then return child end end
    end
    function obj:FindFirstChild(name)
        for _, child in ipairs(instances) do if child.Parent == self and child.Name == name then return child end end
    end
    function obj:Destroy() self.Parent = nil end
    table.insert(instances, obj)
    return obj
end
local root=make("CoreGui")
local tween={Create=function(_,target,_,props)
    return { Play=function() for k,v in pairs(props) do target[k]=v end end }
end}
local function enum()
    return setmetatable({}, {__index=function(t,k) local v=enum();rawset(t,k,v);return v end})
end
local enums=enum()
local ctor={new=function(...)return table.pack(...) end,fromRGB=function(...)return table.pack(...) end}
local globals=setmetatable({
    game={GetService=function(_,name)return name=="CoreGui" and root or (name=="TweenService" and tween or {}) end},
    Instance={new=make},Enum=enums,getgenv=function()return env end,
    task={spawn=function()end,delay=function(_,fn)table.insert(deferred,fn) end,defer=function(fn)fn() end},
}, {__index=getfenv()})
for _, typeName in ipairs({"UDim","UDim2","Vector2","Color3","ColorSequenceKeypoint","ColorSequence","NumberSequenceKeypoint","NumberSequence","TweenInfo"}) do
    globals[typeName]=ctor
end
local ui=run("renderer",globals)
assert(ui.showClient({title="Restricted Mode",description="Reason: Footsteps",clientKey="ban",compact=true}))
local folder=root:FindFirstChild("WarningUI-ByArcScript")
local holder=folder:FindFirstChild("main"):FindFirstChild("Holder")
local first=holder:FindFirstChild("PopUp")
assert(first:FindFirstChild("Title").Text=="[CLIENT] Restricted Mode")
assert(holder.BackgroundTransparency==1)
assert(holder:FindFirstChildOfClass("UIListLayout").VerticalAlignment == enums.VerticalAlignment.Bottom)
ui.dismissClient("ban")
assert(ui.showClient({title="Ban in-game",description="Duration: Permanent",clientKey="ban"}))
table.remove(deferred,1)()
assert(first.Parent==nil)
local second=holder:FindFirstChild("PopUp")
assert(second:FindFirstChild("Title").Text=="[CLIENT] Ban in-game")
assert(holder.BackgroundTransparency==0.2)
assert(holder:FindFirstChildOfClass("UIListLayout").VerticalAlignment == enums.VerticalAlignment.Center)
local clicks=0
assert(ui.registerScript("OpenLegacy",function() clicks+=1 end))
local notice={id="legacy-account-migration-v1",category="Legacy Account Migration",title="Account Upgrade",
    description="Legacy Account",primaryLabel="Upgrade My Account",secondaryLabel="Remind Me Later",
    primaryScriptId="OpenLegacy",expiresAt=100}
assert(ui.showInformation(notice))
assert(not ui.showInformation(notice))
assert(holder:FindFirstChild("PopUp")==second, "informational notices wait their turn")
ui.dismissClient("ban")
table.remove(deferred,1)()
local info=assert(holder:FindFirstChild("PopUp"))
assert(info:FindFirstChild("Title").Text=="Account Upgrade")
assert(info:FindFirstChild("Tab"):FindFirstChild("Button1").Text=="Upgrade My Account")
local later=info:FindFirstChild("Tab"):FindFirstChild("Button2")
assert(later.Text=="Remind Me Later")
later.MouseButton1Click.fn()
table.remove(deferred,1)()
assert(clicks==0 and info.Parent==nil)
assert(not ui.showInformation(notice))
ui.destroy()
local restarted=run("renderer",globals)
assert(restarted.registerScript("OpenLegacy",function() clicks+=1 end))
assert(not restarted.showInformation(notice), "dismissal survives same-session Loader re-execution")
`);
});

test('Luau VM: expired queued migration information is dropped without disturbing policy warnings',()=>{
 luau(String.raw`
local shown={}
local state={queue={},information={},scripts={OpenLegacy=function()end}}
local api=run('warningQueue',{api={},state=state,makeButtonCallback=function()end,
 pop=function(title,_,_,_,_,close)
    table.insert(shown,title)
    return {close=close}
 end})
local entry={id='legacy-account-migration-v1',category='Legacy Account Migration',title='Account Upgrade',
 description='Legacy Account',primaryScriptId='OpenLegacy',expiresAt=0}
assert(not api.showInformation(entry))
assert(api.showClient({title='Existing notice',description='Existing'}))
entry.expiresAt=1
assert(api.showInformation(entry))
assert(api.showClient({title='Current policy',description='Policy',clientKey='ban'}))
advance(2)
state.active.close()
advance(2)
assert(#shown==2 and shown[2]=='[CLIENT] Current policy')
state.active.close()
advance(2)
assert(#shown==2)
`);
});

test('Luau VM: migration announcement is generic, post-gate and uses only the registered local handoff',()=>{
 luau(String.raw`
local env={__ES_READY=true,__ES_LOAD_GRANTED=false}
local host={legacyMigrationNotice=true}
local notice,callback,opens,help=nil,nil,0,0
local ui={
 registerScript=function(id,fn)
    assert(id=='OpenLegacyAccountMigration')
    callback=fn
    return true
 end,
 showInformation=function(data) notice=data end,
}
local function build(mode)
 return run('legacyNotice',{bootEnv=env,policyMode=mode,accountHost=host,
    ensureWarningUI=function() return ui end,
    game={GetService=function(_,service)
      assert(service=='StarterGui')
      return {SetCore=function(_,key,message)
          assert(key=='SendNotification' and not message.Text:find('https://',1,true))
          help+=1
      end}
    end},})
end
local show=build('public_qa')
show()
assert(not notice)
env.__ES_LOAD_GRANTED=true
host.legacyMigrationNotice=false
show()
assert(not notice)
host.legacyMigrationNotice=true
env.__ES_BANNED=true
show()
assert(not notice)
env.__ES_BANNED=false
build('account_qa')()
assert(not notice)
show()
assert(not notice.description:find('https://',1,true))
callback()
assert(help==1)
assert(not env.__ASC_ACCOUNT_QA)

host.openWebsite=function(url)
 assert(url=='https://arcscriptcenter-eslogin-edge-qa.kogpasan14.workers.dev/myaccount#legacy-migration')
 opens+=1
 return true
end
env.__ASC_ACCOUNT_QA={profile=function() error('announcement must not inspect private account data') end}
build('account_qa')()
assert(notice.category=='Legacy Account Migration' and notice.primaryLabel=='Upgrade My Account')
assert(notice.secondaryLabel=='Remind Me Later' and not notice.secondaryAction)
assert(notice.description:find('Eligible legacy Leaderboard participants',1,true))
assert(notice.primaryScriptId=='OpenLegacyAccountMigration' and not notice.invitation)
env.__ASC_ACCOUNT_UI_LOCKED=true
callback()
assert(opens==0)
env.__ASC_ACCOUNT_UI_LOCKED=false
callback()
callback()
assert(opens==1 and help==1)
`);
});

test('Luau VM: universal policy and remembered private case work on executor HTTP without Roblox bridge',()=>{
 luau(String.raw`
local invite, token = "ASCVE_" .. string.rep("a",64), "ASCVS_" .. string.rep("b",64)
local saved, encoded, decoded, failHistory, claimedAccount = nil, nil, {}, nil, 451
local displayedReference = "••••AB"
local options = {
    getgenv = function() return {} end,
    readfile = function() assert(saved); return "local session" end,
    writefile = function(_,body) assert(body=="request"); saved=encoded end,
    delfile = function() saved=nil end,
    game = { GetService = function(_, name)
        if name == "Players" then return {LocalPlayer={UserId=claimedAccount}} end
        assert(name=="HttpService", "universal path must not access Roblox server services")
        return {
            JSONEncode=function(_,v) encoded=v;return "request" end,
            JSONDecode=function(_,s) return s=="local session" and saved or decoded[s] end,
        }
    end },
    http_request = function(req)
        assert(req.Method=="POST" and req.Timeout==8)
        local route=req.Url:match("/([^/]+)$")
        local status=200
        if route=="status" then
            assert(req.Headers.Authorization==nil and encoded.userId==tostring(claimedAccount))
            decoded[route]={ok=true,identityVerified=false,subject=tostring(claimedAccount),checkedAt=100,nextCheckAt=130,
                state="restricted_mode",notice={duration="permanent",reason="QA",revision=string.rep("a",24)}}
        elseif route=="enroll" then
            assert(req.Headers.Authorization=="Bearer "..invite and next(encoded)==nil)
            status=201
            decoded[route]={ok=true,session=token,subject="451",expiresAt=10000}
        else
            assert(req.Headers.Authorization=="Bearer "..token)
            if route=="history" and failHistory=="timeout" then runtime.task.wait(9) end
            if route=="history" and failHistory=="api" then status=503;decoded[route]={ok=false}
            elseif route=="history" then
                assert(next(encoded)==nil)
                decoded[route]={ok=true,identityVerified=true,notices={{id="fixture-case",reference=displayedReference}}}
            elseif route=="reference" then
                decoded[route]={ok=true,subject="451",state="restricted_mode",reference="••••AB",revision=string.rep("a",24)}
            elseif route=="revoke" then decoded[route]={ok=true} end
        end
        return { StatusCode=status, Body=route }
    end,
    Instance = { new=function()
        local e=signal()
        return {Event=e,Fire=function()e:Fire()end,Destroy=function()end}
    end },
}
local function runAsync(fn)
    local value
    runtime.task.spawn(function() value=fn() end)
    advance(now)
    return value
end
local ui=run("client", options, "public_qa")
assert(not ui.hasPrivateCaseChannel() and ui.history()==nil)
local public=runAsync(ui.policy)
assert(public.state=="restricted_mode" and public.identityVerified==false)
assert(runAsync(function() return ui.enrollCase(invite,true) end))
assert(saved and saved.subject=="451")
local restored=run("client",options,"public_qa")
assert(restored.hasPrivateCaseChannel())
assert(runAsync(restored.history)[1].reference=="••••AB")
displayedReference = "BANNTOKEN2_NOT_A_DISPLAY_REFERENCE"
assert(runAsync(restored.history)[1].reference==nil)
displayedReference = "••••AB"
assert(runAsync(function()return restored.restrictionReference(public)end)=="••••AB")
failHistory="api"
assert(runAsync(restored.history)==nil and restored.hasPrivateCaseChannel())
failHistory="timeout"
local checked=false
runtime.task.spawn(function() assert(restored.history()==nil);checked=true end)
advance(now+8)
assert(checked and restored.hasPrivateCaseChannel() and public.state=="restricted_mode")
claimedAccount=452
assert(not run("client",options,"public_qa").hasPrivateCaseChannel())
assert(runAsync(restored.disconnectCase) and saved==nil and not restored.hasPrivateCaseChannel())
`);
});

test('Luau VM: WarningUI displays only validated references from authenticated policy',()=>{
 luau(String.raw`
local warning
local env={WarningUI={dismissClient=function()end,showClient=function(payload) warning=payload;return true end}}
local publish=run("warning", {bootEnv=env})
local function publishCase(verified,reference)
    publish({state="restricted_mode",identityVerified=verified,
        notice={reason="Fixture",duration="permanent",reference=reference}})
    advance(now)
end
publishCase(false,"••••AB")
assert(not warning.description:find("Reference"))
publishCase(true,"BANNTOKEN_001122334455-00112233445#AABBCC")
assert(not warning.description:find("BANNTOKEN"))
publishCase(true,"••••AB")
assert(warning.description:find("Reference: ••••AB",1,true))
`);
});

const fakeESLoginGui = String.raw`
local objects = {}
local function instance(class)
    local item = {ClassName=class,Activated=signal(),AbsoluteSize={X=300,Y=300},changed=signal()}
    function item:GetPropertyChangedSignal(name) assert(name=="AbsoluteSize");return self.changed end
    function item:Destroy() self.Parent=nil end
    function item:FindFirstChild(name)
        for _,child in ipairs(objects) do if child.Parent==self and child.Name==name then return child end end
    end
    function item:FindFirstChildOfClass(name)
        for _,child in ipairs(objects) do if child.Parent==self and child.ClassName==name then return child end end
    end
    table.insert(objects,item)
    return item
end
local tuple=function(...) return {...} end
local root=instance('PlayerGui')
local player={UserId=8728964745,WaitForChild=function(_,name) assert(name=='PlayerGui');return root end}
local enum=setmetatable({},{__index=function() return setmetatable({},{__index=function(_,k) return k end}) end})
local guiEnv={
 game={GetService=function(_,name)
    if name=='Players' then return {LocalPlayer=player} end
    error('unexpected service: '..name)
 end},
 Instance={new=instance},Enum=enum,UDim={new=tuple},UDim2={new=tuple,fromScale=function(x,y) return {x,0,y,0} end},Vector2={new=tuple},
 Color3={new=tuple,fromRGB=tuple},ColorSequence={new=tuple},ColorSequenceKeypoint={new=tuple},
 NumberSequence={new=tuple},NumberSequenceKeypoint={new=tuple},
 typeof=function(v) return type(v)=='table' and (v.IsA and 'Instance' or 'Color3') or type(v) end,
}
local function preview()
    local screen=assert(root:FindFirstChild('ExperienceSettings-Login'))
    local left=screen:FindFirstChild('Main'):FindFirstChild('Page'):FindFirstChild('Grach'):FindFirstChild('Page')
    return screen,left,left:FindFirstChild('LoginPage')
end
`;

test('Luau VM: owner artwork and layout survive resize, pairing, and repeated presses', () => {
 luau(fakeESLoginGui + String.raw`
local opened, done
local begins,polls=0,0
local verified
local client={
 openWebsite=function(url) opened=url; return true end,
 begin=function() begins+=1; runtime.task.wait(1); return {code='ABCDEF123456',expiresAt=12} end,
 poll=function(pair,remember,stillOpen,onVerifying)
    assert(pair.code=='ABCDEF123456' and remember==false and stillOpen())
    polls+=1
    if polls==1 then return {state='pending'} end
    onVerifying()
    runtime.task.wait(1)
    verified={id='qa',status='restricted_mode'}
    return {state='ready'}
 end,
 profile=function() return verified end,
}
runtime.task.spawn(function() done=run('accountUi',guiEnv,client,root) end)
advance(0)
local screen,left,login=preview()
local bg=screen:FindFirstChild('Main'):FindFirstChild('Page')
assert(bg.Size[1]==0.8 and bg.Size[3]==0.8 and bg.BackgroundColor3[1]==18)
bg=bg:FindFirstChild('Grach')
assert(bg.Image=='rbxassetid://83287919609198')
local right=bg:FindFirstChild('How')
assert(left.Size[1]==0.5 and right.Size[1]==0.5 and right.Position[1]==0.5)
assert(left.BackgroundTransparency==0.5 and left:FindFirstChild('Title').Text=='<b>Login</b>')
assert(right:FindFirstChild('Logo').Image=='rbxassetid://112573082223455')
local instructions=right:FindFirstChild('Instructions')
local text=instructions:FindFirstChild('HowTo')
assert(instructions.ClassName=='ScrollingFrame' and text.TextWrapped)
for step=1,7 do assert(text.Text:find(tostring(step)..'. <b>',1,true)) end
right.AbsoluteSize={X=500,Y=370}
right.changed:Fire()
assert(text.TextSize==24)
right.AbsoluteSize={X=160,Y=300}
right.changed:Fire()
assert(text.TextSize==14)
local clip=left:FindFirstChild('Clip')
assert(clip.Size[4]==100)
left.AbsoluteSize={X=160,Y=230}
left.changed:Fire()
assert(clip.Size[4]==56 and login.Size[4]==-96)
local link=clip:FindFirstChild('Link')
assert(link.Text=='https://arcscriptcenter-eslogin-edge-qa.kogpasan14.workers.dev/signin' and not link.TextEditable)
clip:FindFirstChild('Clipboard').Activated:Fire()
assert(opened==link.Text)
assert(login:FindFirstChild('SignInStatus').Text=='Ready to sign in')
assert(login:FindFirstChild('PairBox').Text=='' and not login:FindFirstChild('PairBox').TextEditable)
local button=login:FindFirstChild('GetCodeButton')
button.Activated:Fire()
button.Activated:Fire()
advance(0)
assert(login:FindFirstChild('SignInStatus').Text=='Generating pairing code...' and begins==1)
advance(1)
assert(login:FindFirstChild('PairBox').Text=='ABCDEF123456')
assert(login:FindFirstChild('SignInStatus').Text:find('0:11 remaining',1,true))
assert(run('accountUi',guiEnv,client,root)==false and preview()==screen)
button.Activated:Fire()
advance(7)
assert(begins==1 and polls==2 and done==nil)
assert(login:FindFirstChild('SignInStatus').Text=='Verifying your session...')
advance(8)
assert(login:FindFirstChild('SignInStatus').Text=='Successfully signed in!')
advance(9)
assert(done==true and verified.status=='restricted_mode' and not root:FindFirstChild('ExperienceSettings-Login'))
`);
});

test('Luau VM: ESLogin rejects expired and unverified pairing and cleans up closed requests', () => {
 luau(fakeESLoginGui + String.raw`
local done
local begins,polls,cancels=0,0,0
local mode='expiry'
local client={
 begin=function()
    begins+=1
    if mode=='unavailable' then return nil,'unavailable' end
    return {code='ABCDEF123456',expiresAt=runtime.os.time()+(mode=='expiry' and 4 or 30)}
 end,
 poll=function(_,_,stillOpen)
    polls+=1
    if mode=='cancel' then runtime.task.wait(2); assert(not stillOpen()); return nil,'cancelled' end
    return {state=mode=='expiry' and 'pending' or 'ready'}
 end,
 profile=function() return nil end,
 cancelPair=function() cancels+=1 end,
}
runtime.task.spawn(function() done=run('accountUi',guiEnv,client) end)
advance(0)
local _,left,login=preview()
local button=login:FindFirstChild('GetCodeButton')
local status=login:FindFirstChild('SignInStatus')
button.Activated:Fire()
advance(5)
assert(begins==1 and polls==1 and cancels==1 and status.Text=='Pairing code expired.')
assert(login:FindFirstChild('PairBox').Text=='' and button.Interactable)
mode='unverified'
button.Activated:Fire()
advance(9)
assert(done==nil and cancels==2 and status.Text=='Your session expired. Sign in again.')
mode='unavailable'
button.Activated:Fire()
advance(9)
assert(status.Text=='Unable to connect to ArcScriptCenter.' and button.Interactable)
mode='cancel'
button.Activated:Fire()
advance(12)
left:FindFirstChild('Exit').Activated:Fire()
assert(not root:FindFirstChild('ExperienceSettings-Login') and status.Text=='Pairing request cancelled.')
advance(16)
assert(done==false and cancels==3 and polls==3)
runtime.task.spawn(function() done=run('accountUi',guiEnv,client,root,'transport_unavailable') end)
advance(16)
local _,locked,lockedLogin=preview()
lockedLogin:FindFirstChild('GetCodeButton').Activated:Fire()
advance(20)
assert(lockedLogin:FindFirstChild('SignInStatus').Text=='Authorized transport unavailable.')
assert(begins==4 and polls==3 and lockedLogin:FindFirstChild('PairBox').Text=='')
locked:FindFirstChild('Exit').Activated:Fire()
advance(21)
assert(not root:FindFirstChild('ExperienceSettings-Login') and done==false)
`);
});

test('Luau VM: ESLogin resumes only a freshly verified in-memory session', () => {
 luau(fakeESLoginGui + String.raw`
local result
local allowed=false
local function mustNotCall() error('a current session must be checked before pairing') end
local client={hasSession=function() return true end,begin=mustNotCall,poll=mustNotCall,
 refresh=function() if allowed then return {id='qa', status='normal'} end return nil,'session_expired' end}
runtime.task.spawn(function() result=run('accountUi',guiEnv,client,root,'session_expired') end)
advance(0)
local _,_,page=preview()
local button=page:FindFirstChild('GetCodeButton')
button.Activated:Fire()
advance(1)
assert(result==nil and page:FindFirstChild('SignInStatus').Text=='Your session expired. Sign in again.')
allowed=true
button.Activated:Fire()
advance(2)
assert(result==true and not root:FindFirstChild('ExperienceSettings-Login'))
`);
});

test('Luau VM: standalone LocalScript mounts the redesign with no host, sibling or backend', () => {
 luau(fakeESLoginGui + String.raw`
guiEnv.script={IsA=function(_,class) return class=='LocalScript' end}
guiEnv.require=function() error('standalone preview must not require any modules') end
guiEnv.warn=function(message) error(message) end
local result
runtime.task.spawn(function() result=run('accountUi',guiEnv) end)
advance(0)
local _,left,login=preview()
local status=login:FindFirstChild('SignInStatus')
assert(status.Text:find('TESTER PREVIEW',1,true))
local button=login:FindFirstChild('GetCodeButton')
assert(button.Text=='Get Pairing Code')
button.Activated:Fire()
local website=left:FindFirstChild('Clip'):FindFirstChild('Clipboard')
assert(website.Interactable==false)
website.Activated:Fire()
advance(5)
assert(status.Text:find('Pairing and sign-in are disabled.',1,true))
assert(login:FindFirstChild('PairBox').Text=='' and root:FindFirstChild('ExperienceSettings-Login'))
local close=left:FindFirstChild('Exit')
assert(close.Text=='<b>X</b>' and close.BackgroundColor3[1]==1)
close.Activated:Fire()
advance(6)
assert(result==false and root:FindFirstChild('ExperienceSettings-Login')==nil)
player.UserId=0
local warning
guiEnv.warn=function(message) warning=message end
assert(run('accountUi',guiEnv)==false and root:FindFirstChild('ExperienceSettings-Login')==nil)
assert(warning:find('configured tester',1,true))
`);
});

test('Luau VM: ESLogin sign-out hides the old Loader even if remote revocation fails',()=>{
 luau(String.raw`
local warned, notices, reopened, stopped, logoutCalls=0,0,0,0,0
local account={logged=true}
function account.hasSession() return account.logged end
function account.logout()
 logoutCalls+=1
 account.logged=false
 return false -- network outage: credential erased locally, remote revocation unconfirmed
end
function account.heartbeat() error('heartbeat should not run after shutdown') end
local state={__ASC_ACCOUNT_QA=account,__ASC_BAN_V2_CLIENT=account,
 ArcScriptPolicyGate={stop=function() stopped+=1 end}}
local visibilityChanged=signal()
local visible=true
local screen=setmetatable({
 GetPropertyChangedSignal=function(_,name)
  assert(name=='Visible')
  return visibilityChanged
 end,
},{
 __index=function(_,key) if key=='Visible' then return visible end end,
 __newindex=function(_,key,value)
  assert(key=='Visible')
  if visible~=value then
   visible=value
   visibilityChanged:Fire()
  end
 end,
})
local env={
 policyMode='account_qa',bootEnv=state,display=screen,displayProperty='Visible',
 accountHost={restartLoader=function() reopened+=1 end},asrt={Parent=nil},
 warn=function(message) assert(message:find('revocation',1,true)); warned+=1 end,
 game={
  GetService=function(_,name)
   assert(name=='StarterGui')
   return {SetCore=function(_,name,data)
    assert(name=='SendNotification')
    assert(data.Text:find('Server revocation could not be confirmed',1,true))
    notices+=1
   end}
  end,
 },
}
local signOut=run('signOut',env)
assert(type(signOut)=='function' and signOut()==true)
assert(logoutCalls==1 and not account.hasSession())
assert(state.__ASC_ACCOUNT_QA==nil and state.__ASC_BAN_V2_CLIENT==nil)
assert(screen.Visible==false and stopped==1 and warned==1 and notices==1)
assert(state.__ASC_ACCOUNT_UI_LOCKED==true)
screen.Visible=true
assert(screen.Visible==false,'a later visibility toggle must not reopen signed-out UI')
advance(0)
assert(reopened==1,'sign-out must offer ESLogin again')
assert(signOut()==false,'repeat sign-out must not reopen the Loader')
`);
});

test('Luau VM: Gateway account policy, memory-only sessions, and logout', () => {
 luau(String.raw`
local values={}
local session=string.rep('a',64)
local status='restricted_mode'
local fail,cancelWhilePolling=false,false
local slowSession,remoteExpired=false,false
local heartbeatVersion,logoutDelay=0,0
local accessRedirect=false
local revoked=0
local auth={
 getgenv=function() return {} end,
 game={GetService=function(_,name) assert(name=='HttpService'); return {
    JSONEncode=function(_,body) table.insert(values,body); return tostring(#values) end,
    JSONDecode=function(_,id) if id=='{}' then return {} end return assert(values[tonumber(id)]) end,
 } end},
 Instance={new=function(name) assert(name=='BindableEvent');local event=signal();return {Event=event,Fire=function() event:Fire() end,Destroy=function() end} end},
 request=function(r)
    local op=r.Url:match('/accounts/(.+)$')
    assert(r.Url:find('https://arcscriptcenter-eslogin-pairing-qa.kogpasan14.workers.dev/',1,true)==1)
    assert(r.Method=='POST' and r.Headers.Origin==nil and r.Headers.Cookie==nil)
    local v={ok=true}
    if op=='pair/start' then
        if accessRedirect then return {StatusCode=302,Body=''} end
        assert(r.Headers.Authorization==nil); v.code='ABCDEF123456'; v.secret=session; v.expiresAt=100
    elseif op=='pair/poll' then
        assert(values[tonumber(r.Body)].remember==nil)
        if cancelWhilePolling then runtime.task.wait(2) end
        v.session=session; v.state='ready'; v.expiresAt=100
    else
        assert(r.Headers.Authorization=='Bearer '..session)
        if fail then error('Synthetic network error') end
        if op=='session' and slowSession then runtime.task.wait(10) end
        if op=='session' and remoteExpired then
            table.insert(values,{ok=false,code='session_expired'})
            return {StatusCode=401,Body=tostring(#values)}
        end
        if op=='heartbeat' then
            heartbeatVersion+=1
            local version=heartbeatVersion
            if version==1 then runtime.task.wait(2) end
            v.account={id='account-qa',nickname='Version '..version,status=status,
                image=tostring(version),banner=tostring(version+1),bannerColor='#00000'..version,
                progress={usageSeconds=90,streakDays=0,achievements={}}}
        elseif op=='logout' then
            if logoutDelay>0 then runtime.task.wait(logoutDelay) end
            revoked+=1
        else
            v.account={id='account-qa',nickname='Synthetic',status=status}
        end
    end
    table.insert(values,v)
    return {StatusCode=200,Body=tostring(#values)}
 end,
 writefile=function() error('must never write credentials') end,
 readfile=function() error('must never read credentials') end,

}
local progress=0
runtime.task.spawn(function()
    local create=run('accountClient',auth)
    local c=create(auth.request)
    assert(not c.hasSession() and c.refresh()==nil)
    local pair=assert(c.begin())
    assert(pair.secret==nil and c.poll({code=pair.code})==nil)
    assert(c.poll(pair,true).saved==false and not c.canRemember())
    assert(not create(auth.request).hasSession(),'rejoin starts without a credential')
    assert(not c.hasPrivateCaseChannel() and c.history()==nil)
    assert(c.policy().state=='restricted_mode')
    status='banned'; assert(c.policy().state=='ban_ingame')
    status='normal'; assert(c.policy().state=='clear')
    accessRedirect=true
    local denied,why=c.begin()
    assert(not denied and why=='access_required')
    accessRedirect=false
    fail=true
    assert(c.policy()==nil and c.hasSession() and c.profile()==nil)
    assert(c.logout()==false and not c.hasSession())
    fail=false
    assert(c.poll(assert(c.begin()),false).state=='ready')
    assert(c.logout() and revoked==1)
    cancelWhilePolling=true
    local open=true
    local pair=assert(c.begin())
    runtime.task.delay(1,function() open=false end)
    local result,reason=c.poll(pair,true,function() return open end)
    assert(not result and reason=='cancelled' and not c.hasSession() and revoked==2)
    cancelWhilePolling=false
    assert(c.poll(assert(c.begin()),false).state=='ready')
    slowSession=true
    local profile,reason=c.refresh()
    assert(profile==nil and reason=='unavailable' and c.profile()==nil and c.hasSession())
    runtime.task.wait(3)
    assert(c.profile()==nil)
    slowSession=false
    assert(c.refresh())
    remoteExpired=true
    profile,reason=c.refresh()
    assert(not profile and reason=='session_expired' and not c.hasSession())
    remoteExpired=false
    assert(c.poll(assert(c.begin()),false).state=='ready')
    runtime.task.spawn(function() c.heartbeat() end)
    runtime.task.wait(0.1)
    assert(c.heartbeat().nickname=='Version 2')
    runtime.task.wait(2.1)
    assert(c.profile().image=='2' and c.profile().banner=='3' and c.profile().bannerColor=='#000002')
    assert(c.refresh().progress.usageSeconds==90)
    logoutDelay=2
    runtime.task.spawn(function() assert(c.logout()) end)
    runtime.task.wait(0.1)
    assert(not c.hasSession() and c.profile()==nil,'local logout clears before the network reply')
    assert(c.poll(assert(c.begin()),false).state=='ready')
    runtime.task.wait(2.1)
    assert(c.hasSession(),'a delayed logout response cannot clear a newer session')
    progress=1
end)
advance(40)
assert(progress==1)
`);
});

test('Luau VM: superseded pairing replies cannot clear a newer account',()=>{
 luau(String.raw`
local values, issued, revoked = {}, {}, {}
local startCount = 0
local function json(value)
    table.insert(values,value)
    return tostring(#values)
end
local env={
    game={GetService=function(_,name)
        assert(name=="HttpService")
        return {JSONEncode=function(_,body) return json(body) end,JSONDecode=function(_,raw) return values[tonumber(raw)] end}
    end},
    Instance={new=function(name)
        assert(name=="BindableEvent")
        local event=signal()
        return {Event=event,Fire=function() event:Fire() end,Destroy=function() end}
    end},
}
local secrets, credentials = {}, {}
for index = 1, 8 do
    secrets[index] = string.rep(string.char(96+index%6+1),63)..index
    credentials[index] = string.rep(tostring(index),64)
end
local function request(options)
    local op=options.Url:match('/accounts/(.+)$')
    local result={ok=true}
    if op=='pair/start' then
        startCount+=1
        local index=startCount
        if index==5 then runtime.task.wait(2) end
        if index==8 then runtime.task.wait(3) end
        result.code=string.format('%012X',index)
        result.secret=secrets[index]
        result.expiresAt=300
    elseif op=='pair/poll' then
        local body=values[tonumber(options.Body)]
        local index=assert(table.find(secrets,body.secret))
        if index==3 then runtime.task.wait(2) end
        result.state,result.expiresAt,result.session='ready',300,credentials[index]
        issued[result.session]=index
    else
        local token=options.Headers.Authorization:sub(8)
        local index=assert(issued[token])
        if op=='logout' then
            revoked[index]=(revoked[index] or 0)+1
        else
            if index==1 or index==7 then runtime.task.wait(2) end
            result.account={id='account-'..index,nickname='QA profile '..index,status='normal',image=tostring(index)}
        end
    end
    return {StatusCode=200,Body=json(result)}
end
local client=run('accountClient',env)(request)
local outcomes={}
local function poll(index)
    local pair,startReason=client.begin()
    if not pair then outcomes[index]=startReason;return end
    local ready,reason=client.poll(pair,false)
    outcomes[index]=ready and ready.state or reason
end
runtime.task.spawn(poll,1)
advance(0.1)
runtime.task.spawn(poll,2)
advance(3)
assert(outcomes[2]=='ready' and outcomes[1]~='ready')
assert(client.profile() and client.profile().id=='account-2','a superseded verification must not clear the newer profile')
assert(revoked[1]==1 and revoked[2]==nil)
runtime.task.spawn(function() assert(client.logout()) end)
advance(3)
runtime.task.spawn(poll,3)
advance(3.1)
runtime.task.spawn(poll,4)
advance(6)
assert(outcomes[4]=='ready' and outcomes[3]=='cancelled')
assert(client.profile() and client.profile().id=='account-4','a superseded poll must not replace the newer profile')
assert(revoked[3]==1 and revoked[4]==nil,'revoke only the session issued for the superseded poll')
runtime.task.spawn(function() assert(client.logout()) end)
advance(6)
runtime.task.spawn(poll,5)
advance(6.1)
runtime.task.spawn(poll,6)
advance(9)
assert(outcomes[5]=='cancelled' and outcomes[6]=='ready')
assert(client.profile() and client.profile().id=='account-6','a late pairing start must not replace the active challenge')
runtime.task.spawn(function() assert(client.logout()) end)
advance(9)
runtime.task.spawn(poll,7)
advance(9.1)
runtime.task.spawn(poll,8)
advance(11.1)
assert(outcomes[7]=='cancelled' and revoked[7]==1)
assert(not client.hasSession(),'do not complete an obsolete verification while a newer challenge is being created')
advance(13)
assert(outcomes[8]=='ready' and client.profile().id=='account-8')
`);
});

test('Luau VM: Studio server controls heartbeat cadence and invalidates the verified view',()=>{
 luau(String.raw`
local players={PlayerRemoving=signal()}
local first={Parent=players}
local second={Parent=players}
local services={Players=players,ReplicatedStorage={},ServerScriptService={}}
local remote,auth={},{}
local requestCount,logoutCount=0,0
local headers={}
local route='https://arcscriptcenter-eslogin-pairing-qa.kogpasan14.workers.dev/api/v1/accounts/heartbeat'
services.HttpService={
 GetSecret=function(_,name) assert(name=='ASC_QA_ACTIVITY_PROOF');return 'fixture-secret' end,
 RequestAsync=function(_,options)
  assert(options.Url==route and options.Headers['X-ASC-Owner-Progress']=='1')
  assert(options.Headers['X-ASC-Activity-Proof']=='fixture-secret')
  requestCount+=1
  headers[requestCount]=options.Headers['X-ASC-Activity-Sequence']
 end,
}
local revoked=false
local function client(send)
 local active=false
 return {
  begin=function() return {code='FIXTURE',expiresAt=301,secret='server-only'} end,
  poll=function() active=true;return {state='ready',session='server-only'} end,
  hasSession=function() return active end,
  expiresAt=function() if active then return 250 end end,
  heartbeat=function()
   send({Url=route,Method='POST',Headers={},Body='{}'})
   if revoked then return nil,'session_expired' end
   return {status='normal',id='qa-fixture',nickname='QA'}
  end,
  logout=function() active=false;logoutCount+=1;return true end,
 }
end
run('accountStudioBridge',{
 game={GetService=function(_,name) return services[name] end},
 script={Parent={WaitForChild=function() return 'client' end}},
 require=function() return client end,
 Instance={new=function(kind) if kind=='RemoteFunction' then return remote end;return auth end},
})
assert(remote.OnServerInvoke(first,'begin').secret==nil)
assert(remote.OnServerInvoke(first,'poll').session==nil)
assert(requestCount==1 and headers[1]=='1')
assert(auth.OnInvoke(first)=='normal' and auth.OnInvoke(second)==nil)
for _=1,12 do assert(remote.OnServerInvoke(first,'heartbeat').status=='normal') end
assert(requestCount==1,'client refreshes cannot generate observations')
advance(25)
assert(requestCount==2 and headers[2]=='2')
revoked=true
advance(50)
assert(requestCount==3 and logoutCount==1 and auth.OnInvoke(first)==nil)
assert(remote.OnServerInvoke(first,'session')==nil)
revoked=false
assert(remote.OnServerInvoke(first,'begin'))
assert(remote.OnServerInvoke(first,'poll').state=='ready')
assert(headers[4]=='1','a new paired session has an independent sequence')
assert(remote.OnServerInvoke(first,'logout'))
advance(76)
assert(requestCount==4 and logoutCount==2 and auth.OnInvoke(first)==nil)
`);
});

test('Luau VM: Studio Loader waits for verified login and stops on revocation',()=>{
 luau(String.raw`
local status,loginOpen='restricted_mode',false
local resume=false
local usage=0
local started,updated,closed,logout,cancel=0,0,0,0,0
local playerGui={}
local bridge={InvokeServer=function(_,op)
 if op=='heartbeat' or (op=='session' and resume) then
  if not status then return nil,'session_expired' end
  return {id='qa-account',nickname='QA',status=status,progress={usageSeconds=usage,streakDays=1,achievements={}}}
 end
 if op=='logout' then logout+=1 end
 if op=='cancel' then cancel+=1 end
end}
local storage={WaitForChild=function(_,name)
 if name=='ASCAccountStudioQA' then return bridge end
 assert(name=='ESLogin')
 return name
end}
local env={
 game={GetService=function(_,name)
  if name=='ReplicatedStorage' then return storage end
  assert(name=='Players')
  return {LocalPlayer={WaitForChild=function() return playerGui end}}
 end},
 script={Parent=storage},
 require=function(name)
  assert(name=='ESLogin')
  return function(login,parent)
   assert(parent==playerGui and not login.canRemember())
   return loginOpen
  end
 end,
}
local loader={
 start=function(profile,signOut)
  assert(profile.status=='restricted_mode' and type(signOut)=='function')
  started+=1
 end,
 update=function(profile) assert(profile.status=='normal'); updated+=1 end,
 stop=function(reason) assert(reason=='session_expired'); closed+=1 end,
}
local runGate=run('accountLoaderGate',env)
assert(runGate(loader)==false and cancel==1 and started==0)
loginOpen=true
status='banned'
assert(runGate(loader)==false and logout==1 and started==0)
status='restricted_mode'
runtime.task.spawn(function() assert(runGate(loader)) end)
advance(0)
assert(started==1 and updated==0)
status='normal'
advance(25)
assert(updated==1)
usage=25
advance(28)
assert(updated==2)
status=false
advance(50)
assert(closed==1 and logout==2)
resume=true
status='restricted_mode'
loginOpen=false
runtime.task.spawn(function() runGate(loader) end)
advance(50)
assert(started==2,'a valid in-memory session restores the UI without showing ESLogin')
`);
});

test('Luau VM: Account QA bootstrap shows ESLogin, stops on X, and skips it only for a verified session',()=>{
 luau(String.raw`
local global={}
local launches=0
local mode
local account={}
function account.refresh()
    if mode=='saved' then return {id='verified'} end
    return nil,'no_session'
end
function account.profile()
    return mode=='paired' and {id='verified'} or nil
end
local env={getgenv=function() return global end}
local requestHTTPS=function() error('bootstrap fixture never dials a network') end
local host={requestHTTPS=requestHTTPS,loadReviewedModule=function(name)
 if name=='ASCAccountClientPreview.lua' then
  return function(transport) assert(transport==requestHTTPS);return account end
 end
 assert(name=='ESLogin.lua')
 return function(client,parent,reason)
  assert(client==account and parent==nil and reason=='no_session')
  launches+=1
  return mode~='closed'
 end
end}
assert(run('boot',env,'account_qa')==false and next(global)==nil)
mode='closed'
assert(run('boot',env,'account_qa',host)==nil and launches==1)
assert(global.__ES_BOOTSTRAP_BUSY==nil and global.__ASC_ACCOUNT_QA==nil)
mode='unverified'
assert(run('boot',env,'account_qa',host)==nil and launches==2)
assert(global.__ASC_BAN_V2_CLIENT==nil and global.__ES_BOOTSTRAP_BUSY==nil)
mode='paired'
assert(run('boot',env,'account_qa',host)=='account_qa' and launches==3)
assert(global.__ASC_ACCOUNT_QA==account and global.__ASC_BAN_V2_CLIENT==account)
table.clear(global)
mode='saved'
assert(run('boot',env,'account_qa',host)=='account_qa' and launches==3)
assert(global.__ASC_ACCOUNT_QA==account and global.__ASC_BAN_V2_CLIENT==account)
`);
});

test('Luau VM: tester identity gates a UI-only ESLogin and never authenticates or continues Loader',()=>{
 luau(String.raw`
local player={UserId=0}
local loads=0
local uiOpened=0
local env={game={GetService=function(_,name)
 assert(name=='Players')
 return {LocalPlayer=player}
end}}
local host={loadReviewedModule=function(name)
 if name=='ESLoginTesterPreview.lua' then return function(ctx) return run('testerUi',env,ctx) end end
 assert(name=='ESLogin.lua')
 loads+=1
 return function(client,parent,reason)
  uiOpened+=1
  assert(parent==nil and reason==nil)
  assert(client.testerPreview==true and client.begin==nil and client.poll==nil and client.refresh==nil)
  return true
 end
end}
assert(run('testerUi',env,host)==false)
assert(loads==0 and uiOpened==0,'non-testers cannot load ESLogin')
player.UserId=8728964745
assert(run('testerUi',env,host)==false)
assert(loads==1 and uiOpened==1,'tester sees one mock GUI and no account auth')
assert(run('testerEntry',env,host)==false and uiOpened==2)
`);
});

test('Luau VM: tester entrypoints accept a local ESLogin module without a host and guide incomplete setups', () => {
 luau(fakeESLoginGui + String.raw`
local module={IsA=function(_,class) return class=='ModuleScript' end}
local sibling
guiEnv.script={IsA=function(_,class) return class=='LocalScript' end,Parent={FindFirstChild=function(_,name)
    assert(name=='ESLogin')
    return sibling
end}}
local warning
guiEnv.warn=function(message) warning=message end
guiEnv.require=function(candidate)
    assert(candidate==module)
    local moduleEnv=table.clone(guiEnv)
    moduleEnv.script=module
    return run('accountUi',moduleEnv)
end
for _,entry in ipairs({'testerEntry','testerUi'}) do
    warning=nil
    assert(run(entry,guiEnv,{})==false)
    assert(warning:find('sandbox/ESLogin.lua as a LocalScript',1,true))
    assert(root:FindFirstChild('ExperienceSettings-Login')==nil)
end
sibling=module
for _,entry in ipairs({'testerEntry','testerUi'}) do
    local result
    runtime.task.spawn(function() result=run(entry,guiEnv,{}) end)
    advance(now)
    local _,left,login=preview()
    assert(login:FindFirstChild('SignInStatus').Text:find('TESTER PREVIEW',1,true))
    left:FindFirstChild('Exit').Activated:Fire()
    advance(now+1)
    assert(result==false and root:FindFirstChild('ExperienceSettings-Login')==nil)
end
`);
});

test('Luau VM: Sandbox entry opens the original GUI without transport and only hands authorized hosts to Loader',()=>{
 luau(String.raw`
local parent={}
local opened,loaded=0,0
local function transport() error('the entry must not call the network itself') end
local host={guiParent=parent,loadReviewedModule=function(name)
 if name=='ESLogin.lua' then
  return function(client,gui,reason)
   assert(gui==parent and reason=='transport_unavailable' and not client.hasSession())
   opened+=1
   return true -- even a successful preview return cannot continue without transport
  end
 elseif name=='ASCAccountClientPreview.lua' then
  return function(requestHTTPS)
   assert(requestHTTPS==nil)
   return {hasSession=function() return false end}
  end
 end
 assert(name=='LoaderMainPreview.lua')
 return function(mode,admittedHost)
  assert(mode=='account_qa' and admittedHost.requestHTTPS==transport)
  assert(admittedHost.guiParent==parent and type(admittedHost.restartLoader)=='function')
  loaded+=1
 end
end}
local ok,why=run('sandboxEntry',{},host)
assert(ok==false and why=='transport_unavailable' and opened==1 and loaded==0)
host.requestHTTPS=transport
run('sandboxEntry',{},host)
assert(opened==1 and loaded==1)
`);
});

test('Luau VM: Roblox HTTP Access responses are fail-closed without browser cookies',()=>{
 luau(String.raw`
local accessChallenge = run('accountAccessChallenge', {})
assert(accessChallenge({Headers={}}, 302, '') == true, '302 must stop at Access')
assert(accessChallenge({Headers={Location='https://qa.cloudflareaccess.com/cdn-cgi/access/login/'}}, 200, '') == true, 'followed Access redirect must be rejected')
assert(accessChallenge({Headers={}}, 200, '<!doctype html><title>Cloudflare Access - Sign in</title>') == true, 'Access HTML must not be treated as account JSON')
assert(accessChallenge({headers={}}, 403, '<html>please sign in to qa.cloudflareaccess.com</html>') == true, 'Access denial HTML must be rejected')
assert(accessChallenge({Headers={}}, 200, '{"ok":true,"account":{"id":"fake"}}') == false, 'Normal JSON is not Access HTML')
assert(accessChallenge({Headers={}}, 401, '{"ok":false,"code":"session_expired"}') == false, 'Normal API session errors are distinct from Access')
assert(accessChallenge({Headers={}}, 503, '<html>Temporary outage</html>') == false, 'Unrelated HTML is not falsely authenticated as Access')
assert(accessChallenge({Headers={}}, 303, nil) == true, 'Redirect cannot become an account session')
`);
});

test('Luau VM: allowed chat restores the send control without unlocking restricted or signed-out UI',()=>{
 luau(String.raw`
local send={Active=false,Interactable=false}
local box={TextEditable=false}
local env={__ES_RESTRICTED_MODE=false,__ASC_ACCOUNT_UI_LOCKED=false}
local loc={API={PolicyReadOnly=true,ChatData={}}}
local color={new=function() return "green" end,fromRGB=function() return "gray" end}
loc.API.UpdateSendButton=run("sendButton",{loc=loc,c_box=box,c_b_send=send,Color3=color,getgenv=function() return env end})
local apply=run("arcsen",{
 env=env,loc=loc,gate={},new={},c_b_send=send,scr={},c_input={},c_scr={},c_box=box,overlay={},
 saved={newVisible=true,textEditable=false,interaction={true,true,false,false}},
 Color3=color,showSettings=function() end,revealAppealDraft=function() end,
})
apply("unknown")
assert(not send.Active and not send.Interactable and not box.TextEditable)
apply("not_banned")
assert(send.Active and send.Interactable and box.TextEditable)
env.__ES_RESTRICTED_MODE=true
env.__ES_BAN_SELECTION="restricted_mode"
apply("not_banned")
loc.API.UpdateSendButton()
assert(not send.Active and not send.Interactable and not box.TextEditable)
env.__ES_RESTRICTED_MODE=false
env.__ASC_ACCOUNT_UI_LOCKED=true
apply("not_banned")
assert(not send.Active and not send.Interactable and not box.TextEditable)
`);
});

test('Luau VM: owner card refreshes verified appearance and clears private fields on revocation and logout',()=>{
 luau(String.raw`
local items={}
local frame={Parent={}}
local function make(kind)
 local object={ClassName=kind,Name=kind,Interactable=true,Activated=signal()}
 table.insert(items,object)
 return object
end
local function get(name)
 for _,object in ipairs(items) do if object.Name==name then return object end end
 error('Missing UI '..name)
end
local function rgb(r,g,b) return tostring(r)..','..tostring(g)..','..tostring(b) end
local function tuple(...) return {...} end
local profile={id='qa-arc',nickname='<b>QA & User</b>',image='123',banner='456',bannerColor='#ffffff',status='restricted_mode',
 progress={usageSeconds=3670,streakDays=1,achievements={{category='Feedback',label='First sent'}}}}
local refreshCalls=0
local account={
 profile=function() return profile end,
 refresh=function() refreshCalls+=1; return profile end,
 website='https://example.invalid',
}
local env={__ASC_ACCOUNT_QA=account}
local loc={API={EscapeRichText=function(value)
 return tostring(value or ""):gsub("&","&amp;"):gsub("<","&lt;"):gsub(">","&gt;")
end}}
local stroke
run('accountCard',{
 getgenv=function() return env end,loc=loc,
 addset=function(_,_,_,_,_,callback) callback(frame) end,
 ListLayout=function() end,Corner=function() end,
 Stroke=function() stroke={};return stroke end,
 Instance={new=make},UDim2={new=tuple,fromOffset=tuple},
 Enum={BorderMode={Inset=1},ScaleType={Crop=1},TextXAlignment={Left=1},TextYAlignment={Top=1},AutomaticSize={Y=1}},
 Color3={fromRGB=rgb,new=function(r,g,b)return rgb(r*255,g*255,b*255)end},
})
local card,banner,avatar,details=get('Profile'),get('Banner'),get('MainProfile'),get('Details')
assert(card.Parent==frame and banner.Parent==card and avatar.Parent==card and details.Parent==card)
assert(card.Size[4]==150 and banner.Size[4]==80 and avatar.Size[1]==65)
assert(card.BackgroundColor3=='255,255,255' and stroke.Color==card.BackgroundColor3)
assert(details.TextColor3=='0,0,0' and details.Text:find('&lt;b&gt;QA &amp; User&lt;/b&gt;',1,true))
assert(details.Text:find('Restricted Mode',1,true))
assert(get('AccountProgress').Text:find('Usage Time  1h 01m',1,true))
assert(get('AccountProgress').Text:find('Daily Streak  1 days',1,true))
assert(get('AccountProgress').Text:find('First sent',1,true))
assert(avatar.Image:find('id=123&',1,true) and banner.Image:find('id=456&',1,true))
for _,item in ipairs(items) do
 if item.Text=='MyAccount, Leaderboard & History' then item.Activated:Fire() end
end
advance(0)
assert(get('AccountProfileStatus').Text=='https://example.invalid/myaccount#account-leaderboard')
local cards=0
for _,item in ipairs(items) do if item.Name=='Profile' then cards+=1 end end
assert(cards==1)
profile={id='qa-arc',nickname='Updated',image='789',bannerColor='#003264',status='normal'}
advance(1)
assert(card.BackgroundColor3=='0,50,100' and details.TextColor3=='255,255,255')
assert(details.Text:find('Updated',1,true) and banner.Image=='' and avatar.Image:find('id=789&',1,true))
assert(details.Text:find('Active',1,true))
assert(refreshCalls==0,'cache polling must not add HTTP calls')
local verified=profile
profile=nil
advance(2)
assert(avatar.Image=='' and banner.Image=='' and not details.Text:find('Updated',1,true))
assert(not get('AccountProgress').Visible and get('AccountProgress').Text=='')
profile=verified
advance(3)
assert(details.Text:find('Updated',1,true))
env.__ASC_ACCOUNT_QA=nil
advance(4)
assert(details.Text=='Account service unavailable.' and avatar.Image=='' and banner.Image=='')
`);
});

test('Luau VM: compact leaderboard cards preserve masked feed gate and refresh without duplicate entries',()=>{
 luau(String.raw`
local items={}
local scroll={}
local function make(kind)
 local object={ClassName=kind,Name=kind}
 function object:IsA(name) return self.ClassName==name end
 function object:Destroy() self.Parent=nil end
 table.insert(items,object)
 return object
end
function scroll:GetChildren()
 local out={}
 for _,item in ipairs(items) do if item.Parent==self then table.insert(out,item) end end
 return out
end
local function child(parent,name)
 for _,item in ipairs(items) do
  if item.Parent==parent and item.Name==name then return item end
 end
end
local function tuple(...) return {...} end
local requested={}
local render=run('leaderboardCards',{
 rankScroll=scroll,Vector2={zero={0,0}},Instance={new=make},
 UDim2={new=tuple,fromOffset=tuple,fromScale=tuple},
 Color3={fromRGB=tuple},Corner=function()end,Stroke=function()end,
 Enum={ScaleType={Crop=1},Font={GothamBold=1},TextTruncate={AtEnd=1},TextXAlignment={Left=1}},
 usageTime=function(seconds)return tostring(seconds).."s" end,
 tryLoadAvatar=function(image,initial,url) table.insert(requested,url or "") end,
})
local masked={rank=2,nickname='ผู้ใช้',username='p***',userId='1***',seconds=120,avatarUrl='https://t0.rbxcdn.com/fixture',banner='999',bannerColor='#ffffff',id='private-arcid'}
assert(render({masked,{username='unmasked',userId='123',nickname='Rejected'}})==1)
local card=assert(child(scroll,'LeaderboardEntry_1'))
assert(card.Size[4]==104 and child(card,'Banner').Size[4]==45)
assert(child(card,'PublicAvatar').Size[1]==40)
assert(child(card,'Rank').Text=='#2' and child(card,'Nickname').Text==masked.nickname)
assert(child(card,'Nickname').RichText==false and child(card,'AccumulatedTime').Text=='Usage: 120s')
assert(child(card,'MaskedIdentity')==nil and child(card,'ArcID')==nil)
assert(child(card,'Banner').Image==nil,'private banner must not be used')
assert(#requested==1 and requested[1]==masked.avatarUrl)
assert(render({masked})==1 and #scroll:GetChildren()==1 and card.Parent==nil)
local many={}
for i=1,51 do table.insert(many,masked) end
assert(render(many)==50 and #scroll:GetChildren()==50)
assert(render({})==0 and #scroll:GetChildren()==0)
`);
});
