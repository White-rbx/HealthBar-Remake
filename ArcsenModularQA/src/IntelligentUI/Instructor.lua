-- Provider-independent, explicit user-selected teaching preference; no profiling.
local I={}
I.PERSONALITIES={"Default","Friendly","Professional","Technical","Creative","Instructor"}
I.LEVELS={"Automatic","Beginner","Intermediate","Advanced"}
I.MODES={"Direct Explanation","Step-by-Step","Guided Learning"}
local styles={Friendly="Use a friendly, respectful tone.",Professional="Use a concise professional tone.",
    Technical="Use precise technical terminology when useful; define uncommon terms.",Creative="Use creative examples when useful; distinguish facts and imagination."}
local levels={Automatic="Choose difficulty from the current request, not inferred personal traits.",Beginner="Use accessible definitions and small examples.",
    Intermediate="Connect concepts with worked examples and appropriate terminology.",Advanced="Use deeper reasoning and rigorous terminology while explaining assumptions."}
local modes={["Direct Explanation"]="Prefer direct explanations and answers.",["Step-by-Step"]="Prefer clearly ordered explanations and worked examples.",
    ["Guided Learning"]="Use optional guiding questions; provide direct answers when requested."}
function I.instruction(settings,budget)
    if type(settings)~="table" then return "" end
    local p=settings.Personality
    local result=styles[p] or ""
    if p=="Instructor" then
        result="Instructor personality: teach respectfully with definitions, worked examples, constructive corrections and optional exercises or checks when useful. Follow the current request; never withhold direct answers or force quizzes. Use supported visuals only when a relevant component specification is supplied. "
            ..(levels[settings.LearningLevel] or levels.Automatic).." "..(modes[settings.TeachingMode] or modes["Direct Explanation"])
    end
    return #result+1<=budget and result or ""
end
return I
