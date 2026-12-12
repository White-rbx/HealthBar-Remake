-- Fixed fictional samples only. No clinical thresholds, patient data, interpretation, or treatments.
local M={}
M.NOTICE="FOR LEARNING ONLY — Synthetic educational simulation. Not for medical diagnosis, monitoring, or treatment."
M.profiles={
 ["sample-a"]={name="Fictional sample A",bpm=72,systolic=112,diastolic=73,spo2=97,respiration=15,temperature=36.7},
 ["sample-b"]={name="Fictional sample B",bpm=84,systolic=118,diastolic=76,spo2=98,respiration=18,temperature=37.0},
 ["sample-c"]={name="Fictional sample C",bpm=66,systolic=106,diastolic=68,spo2=96,respiration=12,temperature=36.5},
}
M.order={"sample-a","sample-b","sample-c"}
M.definitions={
 "Heart rate (BPM): the number of heartbeats per minute.",
 "Blood pressure (mmHg): arterial pressure during a beat and between beats.",
 "SpO₂ (%): an estimate of the percentage of hemoglobin carrying oxygen.",
 "Respiratory rate (breaths/min): the number of breathing cycles per minute.",
 "Temperature (°C): how warm the body is.",
}
M.SAMPLES=40
function M.readings(id)
    local p=M.profiles[id]; return p and table.clone(p) or nil
end
local function triangle(x,center,width) return math.max(0,1-math.abs(x-center)/width) end
function M.wave(id,kind,t)
    local p=M.profiles[id]; if not p or type(t)~="number" or t~=t or math.abs(t)==math.huge or t< -6 or t>120 then return nil end
    local f=(t*p.bpm/60)%1
    if kind=="ecg" then
        -- Triangular P/Q/R/S/T-like teaching motif; not a recording or diagnostic signal.
        return .12*triangle(f,.16,.07)-.18*triangle(f,.33,.05)+.9*triangle(f,.40,.085)-.25*triangle(f,.49,.06)+.22*triangle(f,.69,.13)
    elseif kind=="respiration" then return math.sin(2*math.pi*t*p.respiration/60)*.8
    elseif kind=="pulse" then return 2*(math.sin(math.pi*f)^2)*(1-.45*f)-.8 end
end
function M.samples(id,kind,t,window)
    if not M.profiles[id] or not table.find({"ecg","respiration","pulse"},kind) or not table.find({2,4,6},window)
       or type(t)~="number" or t~=t or math.abs(t)==math.huge or t<0 or t>120 then return nil end
    local result={}
    for i=1,M.SAMPLES do
        local x=(i-1)/(M.SAMPLES-1)
        table.insert(result,{x=x,y=math.clamp(.5-.44*M.wave(id,kind,t-window+x*window),.02,.98)})
    end
    return result
end
-- Curated schematic structures: normalized 2D coordinates and simple owned 3D primitives.
local function structure(id,label,explanation,x,y,w,h,color,position,size,shape,layer)
    return {id=id,label=label,explanation=explanation,x=x,y=y,w=w,h=h,color=color,position=position,size=size,shape=shape or "ball",layer=layer or "primary"}
end
M.topics={
 heart={title="Heart and circulation",structures={
    structure("heart","Heart","Muscular pump that circulates blood through the body.",.37,.36,.26,.29,"#D67A8A",{0,0,0},{2,2,1.5}),
    structure("arteries","Arteries","Vessels carrying blood away from the heart.",.60,.09,.13,.32,"#EF998A",{1.6,1.5,0},{.5,2.6,.5},"block","pathways"),
    structure("veins","Veins","Vessels returning blood toward the heart.",.27,.09,.13,.32,"#76B2EA",{-1.6,1.5,0},{.5,2.6,.5},"block","pathways")}},
 lungs={title="Lungs and respiration",structures={
    structure("left","Left lung","Gas exchange takes place in tiny air sacs in the lungs.",.10,.34,.32,.48,"#E6A2B1",{-1.3,0,0},{1.9,3,1.2}),
    structure("right","Right lung","The lungs exchange oxygen and carbon dioxide with the blood.",.58,.34,.32,.48,"#E6A2B1",{1.3,0,0},{1.9,3,1.2}),
    structure("airway","Airway","The trachea and branching airways conduct air to and from the lungs.",.45,.06,.10,.43,"#AECBE4",{0,1.4,0},{.45,2.8,.45},"block","pathways")}},
 skeleton={title="Skeletal system",structures={
    structure("skull","Skull","Bones protect the brain and support facial structures.",.38,.04,.24,.22,"#E6D7AA",{0,2,0},{1.6,1.6,1.3}),
    structure("spine","Spine","Vertebrae support the trunk and surround the spinal cord.",.46,.28,.08,.38,"#D5C8A2",{0,0,0},{.45,2.5,.5},"block"),
    structure("ribs","Rib cage","Ribs form a protective framework around the chest.",.25,.29,.50,.22,"#BBAF8D",{0,.5,0},{2.7,1.5,.9},"ball","pathways"),
    structure("limbs","Limb bones","Long bones support motion with joints and muscles.",.35,.68,.30,.28,"#EFE6C8",{0,-2.2,0},{1.3,2,.65},"block")}},
 digestive={title="Digestive system",structures={
    structure("esophagus","Esophagus","Muscular tube moving swallowed food toward the stomach.",.46,.04,.08,.30,"#E7A78E",{0,1.6,0},{.45,2,.45},"block","pathways"),
    structure("stomach","Stomach","A muscular organ that mixes food with digestive juices.",.40,.34,.35,.25,"#D290A5",{.5,.2,0},{2,1.6,1.3}),
    structure("intestines","Intestines","The small intestine absorbs most nutrients; the large intestine absorbs water.",.24,.63,.50,.31,"#E6BD8D",{0,-1.65,0},{2.8,1.6,1.1})}},
 nervous={title="Nervous system",structures={
    structure("brain","Brain","Processes information and coordinates many body functions.",.32,.04,.36,.28,"#C59DDF",{0,1.7,0},{2.5,1.8,1.5}),
    structure("cord","Spinal cord","Carries signals between the brain and much of the body.",.46,.34,.08,.55,"#E5CC8A",{0,-.5,0},{.45,3,.45},"block"),
    structure("nerves","Peripheral nerves","Carry signals between the central nervous system and other tissues.",.16,.48,.28,.12,"#8EBDDD",{-1.6,-.4,0},{2,.3,.3},"block","pathways"),
    structure("nerves2","Nerve branches","Branching pathways communicate with muscles and sensory organs.",.56,.48,.28,.12,"#8EBDDD",{1.6,-.4,0},{2,.3,.3},"block","pathways")}},
}
M.topicOrder={"heart","lungs","skeleton","digestive","nervous"}
return M
