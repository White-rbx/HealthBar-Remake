do
    local api=loc.API
    local inspect=assert(api.GetSceneIntent("Build a 3D house with orbit controls and pinch zoom"))
    assert(inspect.orbitCamera and inspect.zoom and not inspect.motion)
    local bilingual=assert(api.GetSceneIntent("สร้างบ้านสามมิติ ให้กล้องหมุนรอบ"))
    assert(bilingual.orbitCamera and not bilingual.motion)
    assert(api.GetSceneIntent("Create a 3D model with orbiting planets").motion)
    assert(api.GetSceneIntent("Draw a 2D house using shapes")==nil and api.GetSceneIntent("Build a 3D house using shapes"))
    print("PASS routing distinguishes explicit 3D, 2D, camera orbit and object motion in Thai and English")
    local expected={[400]="INVALID_REQUEST",[401]="AUTHENTICATION_FAILED",[403]="ACCESS_DENIED",
        [404]="RESOURCE_NOT_FOUND",[429]="USAGE_LIMIT",[500]="INTERNAL_SERVER_ERROR",[503]="SERVICE_UNAVAILABLE",[504]="GATEWAY_TIMEOUT"}
    for status,code in pairs(expected) do
        local actual,message=api.ProviderHTTPFailure(status)
        assert(actual=="HTTP_"..code and message:find("HTTP "..status,1,true))
    end
    print("PASS sanitized stable classifications for all eight HTTP statuses")
    local _,why,issue=api.Scene3D.validate({title="Test",scene3d={nodes={{id="cube",class="Part"}},motions={{object="notLocal",kind="orbit",axis="Y",rate=10}}}},api.Scene3D.limit())
    assert(issue and issue.code=="SCENE_MOTION_TARGET" and issue.path=="scene3d.motions[1].object",why or tostring(issue and issue.path))
    print("PASS unsupported scene motion target reports exact local field")
end
