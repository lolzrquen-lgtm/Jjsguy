-- LocalScript: StarterPlayerScripts

local Players           = game:GetService("Players")
local RunService        = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService  = game:GetService("UserInputService")
local TweenService      = game:GetService("TweenService")
local HttpService       = game:GetService("HttpService")
local Lighting          = game:GetService("Lighting")

local LocalPlayer = Players.LocalPlayer
local Camera      = workspace.CurrentCamera
local PlayerGui   = LocalPlayer:WaitForChild("PlayerGui")

------------------------------------------------------------------------
-- CONFIG FILESYSTEM
------------------------------------------------------------------------
local CONFIG_FOLDER = "ScriptHubConfigs"
local CONFIG_FILE   = CONFIG_FOLDER.."/configs.json"
local AUTOLOAD_FILE = CONFIG_FOLDER.."/autoload.json"
local hasFsAccess   = (writefile ~= nil and readfile ~= nil)

local function fsInit()
    if not hasFsAccess then return end
    pcall(function() if not isfolder(CONFIG_FOLDER) then makefolder(CONFIG_FOLDER) end end)
end; fsInit()

local function jsonEnc(t) return HttpService:JSONEncode(t) end
local function jsonDec(s) local ok,r=pcall(function() return HttpService:JSONDecode(s) end); return ok and r or {} end

local function loadAllConfigs()
    if not hasFsAccess then return {} end
    local ok,data=pcall(function() return readfile(CONFIG_FILE) end)
    return (ok and data and data~="") and jsonDec(data) or {}
end

local function saveAllConfigs(t)
    if not hasFsAccess then return end
    pcall(function() writefile(CONFIG_FILE, jsonEnc(t)) end)
end

local function loadAutoLoadData()
    if not hasFsAccess then return {} end
    local ok,data=pcall(function() return readfile(AUTOLOAD_FILE) end)
    return (ok and data and data~="") and jsonDec(data) or {}
end

local function saveAutoLoadData(t)
    if not hasFsAccess then return end
    pcall(function() writefile(AUTOLOAD_FILE, jsonEnc(t)) end)
end

------------------------------------------------------------------------
-- WIND UI
------------------------------------------------------------------------
local WindUI = loadstring(game:HttpGet(
    "https://raw.githubusercontent.com/Footagesus/WindUI/main/dist/main.lua"
))()

local Window = WindUI:CreateWindow({
    Title="Script Hub", Icon="zap", Theme="Dark",
    Draggable=true, Resizable=false,
})

local TabMain     = Window:Tab({ Title="Main",     Icon="home"     })
local TabVisual   = Window:Tab({ Title="Visual",   Icon="eye"      })
local TabESPX     = Window:Tab({ Title="ESP+",     Icon="eye"      })
local TabAB       = Window:Tab({ Title="Auto Block", Icon="shield" })
local TabCombo    = Window:Tab({ Title="Auto Combo", Icon="swords" })
local TabHW       = Window:Tab({ Title="Halloween", Icon="ghost" })
local TabBB       = Window:Tab({ Title="Block Break", Icon="swords" })
local TabAuto     = Window:Tab({ Title="Auto",     Icon="cpu"      })
local TabTeleport = Window:Tab({ Title="Teleport", Icon="map-pin"  })
local TabPlayer   = Window:Tab({ Title="Player",   Icon="user"     })
local TabAC       = Window:Tab({ Title="AC",       Icon="shield"   })
local TabAdd      = Window:Tab({ Title="Add",      Icon="plus"     })
local TabMisc     = Window:Tab({ Title="Misc",     Icon="settings" })

local TR = {}

------------------------------------------------------------------------
-- KNIT SAFE LOOKUP
-- Kalau Knit / service / remote gak ketemu, script TETEP jalan.
-- Remote yang hilang diganti stub (FireServer dll = no-op), jadi fitur
-- yang butuh remote itu cuma "diem", nggak bikin seluruh script mati.
------------------------------------------------------------------------
local KN = {}
do
    local KNIT_WAIT   = 15   -- detik nunggu folder Knit muncul
    local CHILD_WAIT  = 3    -- detik nunggu tiap service / remote

    local function stubSignal()
        local sig = {}
        function sig:Connect() return { Connected = false, Disconnect = function() end } end
        sig.connect = sig.Connect
        function sig:Once() return { Connected = false, Disconnect = function() end } end
        function sig:Wait() return nil end
        return sig
    end

    local function makeStub(name)
        local st = { Name = name, ClassName = "RemoteEvent", IsStub = true }
        st.OnClientEvent = stubSignal()
        st.OnClientInvoke = nil
        function st:FireServer() end
        function st:InvokeServer() return nil end
        function st:FindFirstChild() return nil end
        function st:WaitForChild() return nil end
        function st:GetChildren() return {} end
        function st:Destroy() end
        return st
    end

    local root     = ReplicatedStorage:WaitForChild("Knit", KNIT_WAIT)
    local inner    = root and root:WaitForChild("Knit", CHILD_WAIT)
    local services = inner and inner:WaitForChild("Services", CHILD_WAIT)

    KN.ok = services ~= nil
    KN.services = services or makeStub("Services")
    if not KN.ok then
        warn("[Hub] Knit tidak ketemu - jalan tanpa remote Knit (fitur remote jadi no-op)")
    end

    -- KN.remote("BlockService", "Deactivated") -> RemoteEvent asli atau stub
    function KN.remote(svcName, remName)
        if services then
            local svc = services:WaitForChild(svcName, CHILD_WAIT)
            local re  = svc and svc:WaitForChild("RE", CHILD_WAIT)
            local rem = re and re:WaitForChild(remName, CHILD_WAIT)
            if rem then return rem end
        end
        warn("[Hub] Remote gak ketemu: " .. svcName .. "." .. remName .. " (pakai stub)")
        return makeStub(remName)
    end
end

------------------------------------------------------------------------
-- CastSkillDown
------------------------------------------------------------------------
getgenv().CastSkillDown = function()
    local moveset = LocalPlayer:GetAttribute("Moveset")
    if moveset then
        local s = KN.services:FindFirstChild(moveset.."Service")
        local re = s and s:FindFirstChild("RE")
        local act = re and re:FindFirstChild("Activated")
        if act then act:FireServer("Down") end
    end
end

UserInputService.InputBegan:Connect(function(input, gpe)
    if gpe then return end
    if input.UserInputType == Enum.UserInputType.MouseButton1 then CastSkillDown() end
end)

------------------------------------------------------------------------
-- REMOTES
------------------------------------------------------------------------
local BlockEvent = KN.remote("BlockService", "Deactivated")

local ShutUpRemote = KN.remote("ShutUpService", "Activated")

local NanamiEffects = KN.remote("NanamiService", "Effects")

local NanamiRight = KN.remote("NanamiService", "RightActivated")

local TodoActivated = KN.remote("TodoService", "Activated")

local ActivatedEvent = TodoActivated -- alias untuk Perfect Swap hookmetamethod

local FocusStrikeEvent = KN.remote("FocusStrikeService", "Activated")

local ResetEvent = KN.remote("JoinService", "Reset")

local SwiftKickEvent = KN.remote("SwiftKickService", "Activated")

------------------------------------------------------------------------
-- CONFIG
------------------------------------------------------------------------
local CAM_DISTANCE  = 12
local CAM_HEIGHT    = 4

------------------------------------------------------------------------
-- ESP GUI
------------------------------------------------------------------------
local EspGui = Instance.new("ScreenGui")
EspGui.Name="ESPGui"; EspGui.ResetOnSpawn=false
EspGui.DisplayOrder=9998; EspGui.IgnoreGuiInset=true
pcall(function() EspGui.Parent=(gethui and gethui()) or PlayerGui end)
if not EspGui.Parent then EspGui.Parent=PlayerGui end

local espFolder = Instance.new("Folder")
espFolder.Name="ESPHolder"; espFolder.Parent=EspGui

------------------------------------------------------------------------
-- STATE
------------------------------------------------------------------------
local lockOnEnabled          = false
local espAllEnabled          = false
local espOptimizeActive      = false
local lockedTarget           = nil
local camConn                = nil
local cameraLocked           = false
local autoShutUpEnabled      = false
local autoRatioEnabled       = false
local autoPerfectSwapEnabled = false
local autoQTEEnabled         = false
local autoMahitoEnabled      = false
local isTurning              = false
local psActionTicket         = 0
local psFiring               = false
local mahitoFiring           = false
local qteActive              = false
local ratioConn              = nil
local m1VariantMode          = "None"
local selectedVariant        = "None"
local cachedMovesetRemote    = nil
local noStunEnabled          = false
local noStunConn             = nil
local buttonsDraggable       = true
local teleportActive         = false
local teleportConnection     = nil
local testSetBusy            = false
local autoAllActive          = false
local autoAllThread          = nil
local groundPitchEnabled     = false
local groundPitchAimActive   = false
local groundPitchTrack       = nil
local groundPitchConns       = {}
local GP_ANIM_ID             = "rbxassetid://138852224035589"
local selTargetModel         = nil
local selDirection           = "upper"
local lockPosActive          = false
local lockPosConn            = nil
local bringLockConn          = nil
local espPlayerConns         = {}
local espDummyConns          = {}
local playerAddedConn2       = nil
local playerRemConn2         = nil
local configName             = "My Config"
local selectedCfgName        = nil
local autoLoadEnabled        = false

local DP, EXTRA, ESPX, AB, HW, BBX, dpCamGoal, ModsPending
ModsPending = 0

------------------------------------------------------------------------
-- M1 VARIANT
------------------------------------------------------------------------
local function getMovesetActivated()
    if cachedMovesetRemote then local ok=pcall(function() return cachedMovesetRemote.Parent end); if ok then return cachedMovesetRemote end end
    local moveset=LocalPlayer:GetAttribute("Moveset"); if not moveset then return nil end
    local s=KN.services:FindFirstChild(moveset.."Service"); if not s then return nil end
    local re=s:FindFirstChild("RE"); if not re then return nil end
    local ev=re:FindFirstChild("Activated"); if ev then cachedMovesetRemote=ev end; return ev
end

------------------------------------------------------------------------
-- GROUND PITCH / NO STUN
------------------------------------------------------------------------
local function stopGroundPitch()
    groundPitchEnabled=false; groundPitchAimActive=false; groundPitchTrack=nil
    for _,c in ipairs(groundPitchConns) do pcall(function() c:Disconnect() end) end; groundPitchConns={}
end

local function startGroundPitch()
    if groundPitchEnabled then return end; groundPitchEnabled=true
    local function setupChar(char)
        local hum=char:WaitForChild("Humanoid")
        table.insert(groundPitchConns,hum.AnimationPlayed:Connect(function(track)
            if track.Animation.AnimationId==GP_ANIM_ID then groundPitchTrack=track; groundPitchAimActive=true end
        end))
    end
    local char=LocalPlayer.Character; if char then setupChar(char) end
    table.insert(groundPitchConns,LocalPlayer.CharacterAdded:Connect(function(nc)
        groundPitchAimActive=false; groundPitchTrack=nil; setupChar(nc)
    end))
    table.insert(groundPitchConns,RunService.Heartbeat:Connect(function()
        if not groundPitchEnabled then return end
        if groundPitchTrack and (not groundPitchTrack.IsPlaying or groundPitchTrack.TimePosition>=groundPitchTrack.Length) then
            groundPitchAimActive=false; groundPitchTrack=nil
        end
        if not groundPitchAimActive then return end
        local c=LocalPlayer.Character; if not c then return end
        local hrp=c:FindFirstChild("HumanoidRootPart"); if not hrp then return end
        hrp.CFrame=CFrame.new(hrp.Position,hrp.Position+Camera.CFrame.LookVector)
    end))
end

local function startNoStun()
    if noStunConn then return end
    noStunConn=RunService.Heartbeat:Connect(function()
        if not noStunEnabled then return end
        pcall(function()
            local char=LocalPlayer.Character; if not char then return end
            for _,v in ipairs(char:GetDescendants()) do
                if v.Name:lower():find("stun") and (v:IsA("BoolValue") or v:IsA("NumberValue") or v:IsA("IntValue")) then v:Destroy() end
            end
            local cf=workspace:FindFirstChild("Characters"); if not cf then return end
            local pf=cf:FindFirstChild(LocalPlayer.Name); if not pf then return end
            local inf=pf:FindFirstChild("Info"); if not inf then return end
            for _,v in ipairs(inf:GetChildren()) do if v.Name:lower():find("stun") then v:Destroy() end end
        end)
    end)
end

local function stopNoStun() noStunEnabled=false; if noStunConn then noStunConn:Disconnect(); noStunConn=nil end end

------------------------------------------------------------------------
-- TARGET FINDING
------------------------------------------------------------------------
local function getPlayerChars()
    local s={}; for _,p in ipairs(Players:GetPlayers()) do if p.Character then s[p.Character]=true end end; return s
end

local function isPlayerChar(model)
    for _,p in pairs(Players:GetPlayers()) do if p.Character==model then return true end end; return false
end

local function isValidDummy(model)
    if model.Name~="Dummy" or not model:IsA("Model") then return false end
    local hum=model:FindFirstChildOfClass("Humanoid"); local root=model:FindFirstChild("HumanoidRootPart")
    if not hum or not root or hum.Health<=0 then return false end
    if model==LocalPlayer.Character then return false end; return not getPlayerChars()[model]
end

local function findNearestToCrosshair()
    local camCF=Camera.CFrame; local camPos=camCF.Position; local camLook=camCF.LookVector
    local best,bestDot=nil,-math.huge
    for _,plr in ipairs(Players:GetPlayers()) do
        if plr~=LocalPlayer and plr.Character then
            local r=plr.Character:FindFirstChild("HumanoidRootPart"); local h=plr.Character:FindFirstChildOfClass("Humanoid")
            if r and h and h.Health>0 then local dot=(r.Position-camPos).Unit:Dot(camLook); if dot>bestDot then bestDot=dot; best=plr.Character end end
        end
    end
    for _,obj in ipairs(workspace:GetDescendants()) do
        if isValidDummy(obj) then local r=obj:FindFirstChild("HumanoidRootPart")
            if r then local dot=(r.Position-camPos).Unit:Dot(camLook); if dot>bestDot then bestDot=dot; best=obj end end
        end
    end
    return best
end

local function getClosestHRPToLookAway()
    local myChar=LocalPlayer.Character; if not myChar or not myChar:FindFirstChild("HumanoidRootPart") then return nil end
    local myHRP=myChar.HumanoidRootPart; local closest,shortest=nil,999
    for _,obj in pairs(workspace:GetDescendants()) do
        if obj:IsA("Model") and obj~=myChar then
            local hum=obj:FindFirstChildOfClass("Humanoid"); local hrp=obj:FindFirstChild("HumanoidRootPart")
            if hum and hrp and hum.Health>0 then local d=(myHRP.Position-hrp.Position).Magnitude; if d<shortest then shortest=d; closest=hrp end end
        end
    end
    return closest
end

local function getAllHumanoidNames()
    local list={}; local seen={}
    for _,obj in ipairs(workspace:GetDescendants()) do
        if obj:IsA("Humanoid") and obj.Health>0 then
            local model=obj.Parent
            if model and model~=LocalPlayer.Character then
                local name=model.Name; if not seen[name] then seen[name]=true; table.insert(list,name) end
            end
        end
    end
    if #list==0 then list={"(none)"} end; return list
end

local function findModelByHumanoidName(name)
    for _,obj in ipairs(workspace:GetDescendants()) do
        if obj:IsA("Humanoid") and obj.Health>0 then local model=obj.Parent; if model and model.Name==name then return model end end
    end
    return nil
end

------------------------------------------------------------------------
-- ESP ALL — NORMAL
------------------------------------------------------------------------
local function createPlayerESP(plr)
    if plr==LocalPlayer or espFolder:FindFirstChild(plr.Name.."_Holo") then return end
    local char=plr.Character; if not char then return end
    local hl=Instance.new("Highlight"); hl.Name=plr.Name.."_Holo"
    hl.FillColor=Color3.fromRGB(0,200,255); hl.OutlineColor=Color3.fromRGB(0,100,255)
    hl.FillTransparency=0.4; hl.OutlineTransparency=0.1; hl.DepthMode=Enum.HighlightDepthMode.AlwaysOnTop
    hl.Adornee=char; hl.Parent=espFolder
    local head=char:FindFirstChild("Head") or char:FindFirstChild("HumanoidRootPart")
    if head then
        local bb=Instance.new("BillboardGui"); bb.Name=plr.Name.."_NameTag"; bb.Adornee=head
        bb.Size=UDim2.new(0,150,0,30); bb.StudsOffset=Vector3.new(0,2.5,0); bb.AlwaysOnTop=true
        local lbl=Instance.new("TextLabel"); lbl.Size=UDim2.new(1,0,1,0); lbl.BackgroundTransparency=1
        lbl.Text=plr.DisplayName; lbl.TextColor3=Color3.fromRGB(255,255,255); lbl.TextStrokeTransparency=0.2
        lbl.TextSize=10; lbl.Font=Enum.Font.GothamBold; lbl.Parent=bb; bb.Parent=espFolder
    end
end

local function createDummyESP(model)
    if espFolder:FindFirstChild(model.Name.."_DummyHolo") then return end
    local hum=model:FindFirstChildOfClass("Humanoid"); if not hum or hum.Health<=0 then return end
    local hl=Instance.new("Highlight"); hl.Name=model.Name.."_DummyHolo"
    hl.FillColor=Color3.fromRGB(255,150,0); hl.OutlineColor=Color3.fromRGB(255,80,0)
    hl.FillTransparency=0.4; hl.OutlineTransparency=0.1; hl.DepthMode=Enum.HighlightDepthMode.AlwaysOnTop
    hl.Adornee=model; hl.Parent=espFolder
    local head=model:FindFirstChild("Head") or model:FindFirstChild("HumanoidRootPart")
    if head then
        local bb=Instance.new("BillboardGui"); bb.Name=model.Name.."_DummyNameTag"; bb.Adornee=head
        bb.Size=UDim2.new(0,150,0,30); bb.StudsOffset=Vector3.new(0,2.5,0); bb.AlwaysOnTop=true
        local lbl=Instance.new("TextLabel"); lbl.Size=UDim2.new(1,0,1,0); lbl.BackgroundTransparency=1
        lbl.Text="🤖 "..model.Name; lbl.TextColor3=Color3.fromRGB(255,200,0); lbl.TextStrokeTransparency=0.2
        lbl.TextSize=10; lbl.Font=Enum.Font.GothamBold; lbl.Parent=bb; bb.Parent=espFolder
    end
end

local function clearAllESP() for _,v in pairs(espFolder:GetChildren()) do v:Destroy() end end

local function refreshESP()
    if espOptimizeActive then return end; clearAllESP(); if not espAllEnabled then return end
    for _,plr in pairs(Players:GetPlayers()) do createPlayerESP(plr) end
    for _,desc in pairs(workspace:GetDescendants()) do
        if desc:IsA("Model") and desc.Name=="Dummy" and desc~=LocalPlayer.Character and not isPlayerChar(desc) then
            local hum=desc:FindFirstChildOfClass("Humanoid"); local root=desc:FindFirstChild("HumanoidRootPart")
            if hum and root then createDummyESP(desc) end
        end
    end
end

Players.PlayerAdded:Connect(function(plr) plr.CharacterAdded:Connect(function() task.wait(0.5); refreshESP() end); refreshESP() end)
Players.PlayerRemoving:Connect(function() task.delay(0.1,refreshESP) end)
for _,plr in pairs(Players:GetPlayers()) do plr.CharacterAdded:Connect(function() task.wait(0.5); refreshESP() end) end

------------------------------------------------------------------------
-- ESP ALL — OPTIMIZED
------------------------------------------------------------------------
local function removeSinglePlayerESP(plr)
    local h=espFolder:FindFirstChild(plr.Name.."_Holo"); local b=espFolder:FindFirstChild(plr.Name.."_NameTag")
    if h then h:Destroy() end; if b then b:Destroy() end
end

local function removeSingleDummyESP(model)
    local h=espFolder:FindFirstChild(model.Name.."_DummyHolo"); local b=espFolder:FindFirstChild(model.Name.."_DummyNameTag")
    if h then h:Destroy() end; if b then b:Destroy() end
end

local function buildPlayerESPOpt(plr)
    if plr==LocalPlayer or not espAllEnabled or espFolder:FindFirstChild(plr.Name.."_Holo") then return end
    local char=plr.Character; if not char then return end
    local hl=Instance.new("Highlight"); hl.Name=plr.Name.."_Holo"
    hl.FillColor=Color3.fromRGB(0,200,255); hl.OutlineColor=Color3.fromRGB(0,100,255)
    hl.FillTransparency=0.4; hl.OutlineTransparency=0.1; hl.DepthMode=Enum.HighlightDepthMode.AlwaysOnTop
    hl.Adornee=char; hl.Parent=espFolder
    local head=char:FindFirstChild("Head") or char:FindFirstChild("HumanoidRootPart")
    if head then
        local bb=Instance.new("BillboardGui"); bb.Name=plr.Name.."_NameTag"; bb.Adornee=head
        bb.Size=UDim2.new(0,100,0,22); bb.StudsOffset=Vector3.new(0,2.5,0)
        bb.AlwaysOnTop=true; bb.LightInfluence=0; bb.MaxDistance=100
        local lbl=Instance.new("TextLabel"); lbl.Size=UDim2.new(1,0,1,0); lbl.BackgroundTransparency=1
        lbl.Text=plr.DisplayName; lbl.TextColor3=Color3.fromRGB(255,255,255)
        lbl.TextStrokeTransparency=0; lbl.TextStrokeColor3=Color3.fromRGB(0,0,0)
        lbl.TextSize=10; lbl.Font=Enum.Font.GothamBold; lbl.Parent=bb; bb.Parent=espFolder
    end
end

local function buildDummyESPOpt(model)
    if not espAllEnabled or espFolder:FindFirstChild(model.Name.."_DummyHolo") then return end
    local hum=model:FindFirstChildOfClass("Humanoid"); local root=model:FindFirstChild("HumanoidRootPart")
    if not hum or not root or hum.Health<=0 then return end
    local hl=Instance.new("Highlight"); hl.Name=model.Name.."_DummyHolo"
    hl.FillColor=Color3.fromRGB(255,150,0); hl.OutlineColor=Color3.fromRGB(255,80,0)
    hl.FillTransparency=0.4; hl.OutlineTransparency=0.1; hl.DepthMode=Enum.HighlightDepthMode.AlwaysOnTop
    hl.Adornee=model; hl.Parent=espFolder
    local head=model:FindFirstChild("Head") or root
    if head then
        local bb=Instance.new("BillboardGui"); bb.Name=model.Name.."_DummyNameTag"; bb.Adornee=head
        bb.Size=UDim2.new(0,100,0,22); bb.StudsOffset=Vector3.new(0,2.5,0)
        bb.AlwaysOnTop=true; bb.LightInfluence=0; bb.MaxDistance=100
        local lbl=Instance.new("TextLabel"); lbl.Size=UDim2.new(1,0,1,0); lbl.BackgroundTransparency=1
        lbl.Text="🤖 "..model.Name; lbl.TextColor3=Color3.fromRGB(255,200,0)
        lbl.TextStrokeTransparency=0; lbl.TextStrokeColor3=Color3.fromRGB(0,0,0)
        lbl.TextSize=10; lbl.Font=Enum.Font.GothamBold; lbl.Parent=bb; bb.Parent=espFolder
    end
end

local function setupPlayerTracking(plr)
    if espPlayerConns[plr] then return end
    local c1=plr.CharacterAdded:Connect(function() removeSinglePlayerESP(plr); task.wait(0.5); buildPlayerESPOpt(plr) end)
    local c2=plr.CharacterRemoving:Connect(function() removeSinglePlayerESP(plr) end)
    espPlayerConns[plr]={c1,c2}; if plr.Character then buildPlayerESPOpt(plr) end
end

local function removePlayerTracking(plr)
    removeSinglePlayerESP(plr)
    if espPlayerConns[plr] then for _,c in ipairs(espPlayerConns[plr]) do pcall(function() c:Disconnect() end) end; espPlayerConns[plr]=nil end
end

local function startOptimizeESP()
    if espOptimizeActive then return end; espOptimizeActive=true; clearAllESP()
    for _,plr in ipairs(Players:GetPlayers()) do setupPlayerTracking(plr) end
    playerAddedConn2=Players.PlayerAdded:Connect(function(plr) if espOptimizeActive then setupPlayerTracking(plr) end end)
    playerRemConn2=Players.PlayerRemoving:Connect(function(plr) removePlayerTracking(plr) end)
    local function onAdded(obj)
        if not espAllEnabled or not espOptimizeActive then return end
        if obj:IsA("Model") and obj.Name=="Dummy" and obj~=LocalPlayer.Character and not isPlayerChar(obj) then
            task.delay(0.2,function() if espAllEnabled and espOptimizeActive then buildDummyESPOpt(obj) end end)
        end
    end
    table.insert(espDummyConns,workspace.DescendantAdded:Connect(onAdded))
    table.insert(espDummyConns,workspace.DescendantRemoving:Connect(function(obj)
        if obj:IsA("Model") and obj.Name=="Dummy" then removeSingleDummyESP(obj) end
    end))
    task.spawn(function()
        local function tryDummy(obj)
            if obj:IsA("Model") and obj.Name=="Dummy" and obj~=LocalPlayer.Character and not isPlayerChar(obj) then buildDummyESPOpt(obj) end
        end
        for _,obj in ipairs(workspace:GetChildren()) do tryDummy(obj); pcall(function() for _,child in ipairs(obj:GetChildren()) do tryDummy(child) end end) end
        local cf=workspace:FindFirstChild("Characters"); if cf then for _,obj in ipairs(cf:GetChildren()) do tryDummy(obj) end end
    end)
end

local function stopOptimizeESP()
    if not espOptimizeActive then return end; espOptimizeActive=false
    for plr in pairs(espPlayerConns) do removePlayerTracking(plr) end; espPlayerConns={}
    if playerAddedConn2 then playerAddedConn2:Disconnect(); playerAddedConn2=nil end
    if playerRemConn2   then playerRemConn2:Disconnect();   playerRemConn2=nil   end
    for _,c in ipairs(espDummyConns) do pcall(function() c:Disconnect() end) end; espDummyConns={}
    clearAllESP(); if espAllEnabled then task.spawn(refreshESP) end
end

------------------------------------------------------------------------
-- CAMERA
------------------------------------------------------------------------
local function stopCameraLock()
    if camConn then camConn:Disconnect(); camConn=nil end; cameraLocked=false; Camera.CameraType=Enum.CameraType.Custom
end

local function startCameraLock()
    if cameraLocked then return end; cameraLocked=true; Camera.CameraType=Enum.CameraType.Scriptable
    camConn=RunService.RenderStepped:Connect(function()
        if not lockedTarget or not lockOnEnabled then stopCameraLock(); return end
        local myChar=LocalPlayer.Character; local myRoot=myChar and myChar:FindFirstChild("HumanoidRootPart")
        local tRoot=lockedTarget:FindFirstChild("HumanoidRootPart")
        if not myRoot or not tRoot then stopCameraLock(); return end
        local pPos=myRoot.Position; local tPos=tRoot.Position+Vector3.new(0,1.5,0)
        -- Dash Pred (Camera): satu penulis kamera saja, biar nggak rebutan sama Lock On
        local goal=dpCamGoal and dpCamGoal(pPos)
        if goal then Camera.CFrame=goal; return end
        local flatDir=Vector3.new((tPos-pPos).X,0,(tPos-pPos).Z).Unit
        Camera.CFrame=CFrame.lookAt(pPos-flatDir*CAM_DISTANCE+Vector3.new(0,CAM_HEIGHT,0),tPos)
    end)
end

------------------------------------------------------------------------
-- AUTO FEATURES
------------------------------------------------------------------------
local function startAutoRatio()
    if ratioConn then return end
    ratioConn=NanamiEffects.OnClientEvent:Connect(function(...)
        local args={...}
        if args[1]=="SpawnRatio" and args[2]==LocalPlayer then
            task.wait((args[6]*0.56767676767676769420)-LocalPlayer:GetNetworkPing())
            pcall(function() NanamiRight:FireServer() end)
        end
    end)
end

local function stopAutoRatio() if ratioConn then ratioConn:Disconnect(); ratioConn=nil end end
local function stopQTE() qteActive=false end

local function startQTE()
    if qteActive then return end; qteActive=true
    task.spawn(function()
        local isSpamming=false
        local function startSpam()
            if isSpamming then return end; isSpamming=true
            task.spawn(function()
                while isSpamming and qteActive do
                    pcall(function() local char=LocalPlayer.Character; if char then local rem=char:FindFirstChild("RemoteEvent"); if rem then rem:FireServer(true) end end end)
                    task.wait()
                end; isSpamming=false
            end)
        end
        while qteActive do
            task.wait(0.1)
            local ok,has=pcall(function()
                local cf=workspace:FindFirstChild("Characters"); if not cf then return false end
                local mf=cf:FindFirstChild(LocalPlayer.Name); if not mf then return false end
                local inf=mf:FindFirstChild("Info"); if not inf then return false end
                return inf:FindFirstChild("Counter")~=nil
            end)
            if ok and has then startSpam() else isSpamming=false end
        end
    end)
end

------------------------------------------------------------------------
-- PLAYER TAB HELPERS
------------------------------------------------------------------------
local function getDirectionOffset(hrp,dir)
    if dir=="upper" then return Vector3.new(0,10,0) end
    if dir=="behind" then return -hrp.CFrame.LookVector*5 end
    if dir=="front" then return hrp.CFrame.LookVector*5 end
    if dir=="underground" then return Vector3.new(0,-5,0) end
    return Vector3.zero
end

local function smoothMoveTo(targetPos,duration)
    local char=LocalPlayer.Character; local hrp=char and char:FindFirstChild("HumanoidRootPart"); if not hrp then return end
    local startPos=hrp.Position; local startTime=tick(); local conn
    conn=RunService.Heartbeat:Connect(function()
        local c=LocalPlayer.Character; local h=c and c:FindFirstChild("HumanoidRootPart"); if not h then conn:Disconnect(); return end
        local alpha=math.clamp((tick()-startTime)/duration,0,1)
        alpha=alpha<0.5 and 2*alpha*alpha or 1-(-2*alpha+2)^2/2
        local newPos=startPos:Lerp(targetPos,alpha); local _,ry=h.CFrame:ToEulerAnglesYXZ()
        h.CFrame=CFrame.new(newPos)*CFrame.fromEulerAnglesXYZ(0,ry,0)
        h.AssemblyLinearVelocity=Vector3.zero; h.AssemblyAngularVelocity=Vector3.zero
        if alpha>=1 then conn:Disconnect() end
    end)
    task.wait(duration+0.05)
end

local function startLockPos()
    if lockPosConn then lockPosConn:Disconnect(); lockPosConn=nil end; lockPosActive=true
    lockPosConn=RunService.Heartbeat:Connect(function()
        if not lockPosActive then return end
        pcall(function()
            if not selTargetModel then return end
            local tHRP=selTargetModel:FindFirstChild("HumanoidRootPart"); if not tHRP then return end
            local myChar=LocalPlayer.Character; local myHRP=myChar and myChar:FindFirstChild("HumanoidRootPart"); if not myHRP then return end
            local offset=getDirectionOffset(tHRP,selDirection); local _,ry=myHRP.CFrame:ToEulerAnglesYXZ()
            myHRP.CFrame=CFrame.new(tHRP.Position+offset)*CFrame.fromEulerAnglesXYZ(0,ry,0)
            myHRP.AssemblyLinearVelocity=Vector3.zero; myHRP.AssemblyAngularVelocity=Vector3.zero
        end)
    end)
end

local function stopLockPos() lockPosActive=false; if lockPosConn then lockPosConn:Disconnect(); lockPosConn=nil end end

------------------------------------------------------------------------
-- AC FUNCTIONS
------------------------------------------------------------------------
local function fireReset() pcall(function() ResetEvent:FireServer() end) end

local function runTestSet()
    local Char=LocalPlayer.Character; local HRP=Char and Char:FindFirstChild("HumanoidRootPart"); if not HRP then return nil end
    local originalCF=HRP.CFrame; local candidates,nearestDist,nearestHRP={},math.huge,nil
    for _,plr in ipairs(Players:GetPlayers()) do
        if plr~=LocalPlayer then
            local char=plr.Character; local hrp=char and char:FindFirstChild("HumanoidRootPart")
            if hrp then local dist=(hrp.Position-HRP.Position).Magnitude; if dist<nearestDist then nearestDist=dist; nearestHRP=hrp end; table.insert(candidates,hrp) end
        end
    end
    if #candidates==0 then return nil end
    local pool={}; for _,hrp in ipairs(candidates) do if hrp~=nearestHRP then table.insert(pool,hrp) end end
    local targetHRP=(#pool>0) and pool[math.random(1,#pool)] or candidates[1]
    HRP.AssemblyLinearVelocity=Vector3.zero; HRP.AssemblyAngularVelocity=Vector3.zero
    Char:PivotTo(CFrame.new(targetHRP.Position+Vector3.new(0,3,2))*CFrame.Angles(math.rad(90),0,0))
    task.wait(1); Char=LocalPlayer.Character; HRP=Char and Char:FindFirstChild("HumanoidRootPart"); if not HRP then return nil end
    if (HRP.Position-originalCF.Position).Magnitude>=15 then
        task.wait(0.05); Char=LocalPlayer.Character; HRP=Char and Char:FindFirstChild("HumanoidRootPart")
        if HRP then HRP.AssemblyLinearVelocity=Vector3.zero; HRP.AssemblyAngularVelocity=Vector3.zero; Char:PivotTo(originalCF) end
        return true
    else return false end
end

local function stopTeleportLoop() if teleportConnection then task.cancel(teleportConnection); teleportConnection=nil end end
local function notifyWind(title,content,duration) pcall(function() WindUI:Notify({Title=title,Content=content,Duration=duration}) end) end

local function setAutoAllState(active)
    autoAllActive=active; BlackGui.Enabled=active
    if active then startBlackScreenAnim() else stopBlackScreenAnim(); if autoAllThread then task.cancel(autoAllThread); autoAllThread=nil end end
end

------------------------------------------------------------------------
-- BLACK SCREEN
------------------------------------------------------------------------
local BlackGui=Instance.new("ScreenGui"); BlackGui.Name="BlackOverlay"; BlackGui.ResetOnSpawn=false
BlackGui.DisplayOrder=99999; BlackGui.IgnoreGuiInset=true; BlackGui.Enabled=false; BlackGui.Parent=PlayerGui

local BlackFrame=Instance.new("Frame"); BlackFrame.Size=UDim2.new(1,0,1,0)
BlackFrame.BackgroundColor3=Color3.fromRGB(0,0,0); BlackFrame.BorderSizePixel=0; BlackFrame.ZIndex=99999; BlackFrame.Parent=BlackGui

local TitleLbl=Instance.new("TextLabel"); TitleLbl.Text="give me 50s for bypass"
TitleLbl.Size=UDim2.new(1,0,0,36); TitleLbl.Position=UDim2.new(0,0,0.35,0); TitleLbl.BackgroundTransparency=1
TitleLbl.TextColor3=Color3.fromRGB(255,255,255); TitleLbl.TextSize=22; TitleLbl.Font=Enum.Font.GothamBold; TitleLbl.ZIndex=99999; TitleLbl.Parent=BlackFrame

local StatusLbl=Instance.new("TextLabel"); StatusLbl.Size=UDim2.new(1,0,0,24); StatusLbl.Position=UDim2.new(0,0,0.43,0)
StatusLbl.BackgroundTransparency=1; StatusLbl.TextColor3=Color3.fromRGB(160,160,160); StatusLbl.TextSize=14
StatusLbl.Font=Enum.Font.Gotham; StatusLbl.ZIndex=99999; StatusLbl.Parent=BlackFrame

local BarBg=Instance.new("Frame"); BarBg.Size=UDim2.new(0,260,0,8); BarBg.Position=UDim2.new(0.5,-130,0.52,0)
BarBg.BackgroundColor3=Color3.fromRGB(40,40,40); BarBg.BorderSizePixel=0; BarBg.ZIndex=99999; BarBg.Parent=BlackFrame
Instance.new("UICorner",BarBg).CornerRadius=UDim.new(0,4)

local BarFill=Instance.new("Frame"); BarFill.Size=UDim2.new(0,0,1,0); BarFill.BackgroundColor3=Color3.fromRGB(80,160,255)
BarFill.BorderSizePixel=0; BarFill.ZIndex=99999; BarFill.Parent=BarBg
Instance.new("UICorner",BarFill).CornerRadius=UDim.new(0,4)

local TimerLbl=Instance.new("TextLabel"); TimerLbl.Size=UDim2.new(1,0,0,22); TimerLbl.Position=UDim2.new(0,0,0.57,0)
TimerLbl.BackgroundTransparency=1; TimerLbl.TextColor3=Color3.fromRGB(120,120,120); TimerLbl.TextSize=13
TimerLbl.Font=Enum.Font.Gotham; TimerLbl.ZIndex=99999; TimerLbl.Parent=BlackFrame

local statusMessages={"Connecting to server...","Analyzing anti-cheat...","Injecting bypass...","Patching memory...","Waiting for response...","Verifying bypass...","Synchronizing state...","Almost there..."}
local blackScreenThread=nil

function startBlackScreenAnim()
    if blackScreenThread then task.cancel(blackScreenThread) end
    blackScreenThread=task.spawn(function()
        local elapsed,total,msgIdx,msgTimer=0,50,1,0; local dots,dotIdx,dotTimer={"",".","..", "..."},1,0
        BarFill.Size=UDim2.new(0,0,1,0)
        while BlackGui.Enabled do
            task.wait(0.1); elapsed+=0.1; msgTimer+=0.1; dotTimer+=0.1
            if dotTimer>=0.4 then dotTimer=0; dotIdx=(dotIdx%4)+1 end
            if msgTimer>=5 then msgTimer=0; msgIdx=(msgIdx%#statusMessages)+1 end
            TweenService:Create(BarFill,TweenInfo.new(0.1),{Size=UDim2.new(math.min(elapsed/total,1),0,1,0)}):Play()
            local rem=math.max(math.ceil(total-elapsed),0)
            StatusLbl.Text=statusMessages[msgIdx]..dots[dotIdx]; TimerLbl.Text=rem.."s remaining"
            if elapsed>=total then StatusLbl.Text="Finalizing bypass..."; TimerLbl.Text="0s remaining" end
        end
    end)
end

function stopBlackScreenAnim()
    if blackScreenThread then task.cancel(blackScreenThread); blackScreenThread=nil end
    BarFill.Size=UDim2.new(0,0,1,0); StatusLbl.Text=""; TimerLbl.Text=""
end

------------------------------------------------------------------------
-- SWAP SPAM + AUTO PERFECT SWAP (ANIMATION)   (logika swap spam: credit Novanorld)
------------------------------------------------------------------------
local TodoRightActivated = KN.remote("TodoService", "RightActivated")

local SW = {
    spamOn = false,                 -- toggle Swap Spam
    animOn = false,                 -- toggle Auto Perfect Swap (Animation)
    loopActive = false, loopId = 0, internal = false, conn = nil,
    -- animasi yang bikin Auto Perfect Swap (Animation) jalan
    ids = { ["116040503139675"] = true, ["91074768993486"] = true, ["131358603583212"] = true },
    animConn = nil,
    seen = setmetatable({}, { __mode = "k" }),
}

function SW.crosshairTarget()
    local camera = workspace.CurrentCamera
    if not camera then return nil end
    local vp = camera.ViewportSize / 2
    local ray = camera:ViewportPointToRay(vp.X, vp.Y)
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    if LocalPlayer.Character then params.FilterDescendantsInstances = { LocalPlayer.Character } end
    local result = workspace:Raycast(ray.Origin, ray.Direction * 1000, params)
    if result and result.Instance then
        local obj = result.Instance
        local char = obj:FindFirstAncestorOfClass("Model")
        local charsFolder = workspace:FindFirstChild("Characters")
        if char and charsFolder and char:IsDescendantOf(charsFolder) then return char end
        local map = workspace:FindFirstChild("Map")
        local thr = map and map:FindFirstChild("Destructible") and map.Destructible:FindFirstChild("Throwable")
        if thr and obj:IsDescendantOf(thr) then return obj:FindFirstAncestorWhichIsA("Model") or obj end
    end
    return nil
end

function SW.stop()
    SW.loopActive = false
    SW.loopId = SW.loopId + 1
    if SW.conn then SW.conn:Disconnect(); SW.conn = nil end
end

-- tunggu NoLock muncul di target -> fire Activated -> spam RightActivated -> lanjut ke target berikutnya
function SW.process(rawTarget, targetObject, myId)
    if not SW.loopActive or SW.loopId ~= myId then return end
    local info = targetObject:FindFirstChild("Info") or targetObject:WaitForChild("Info", 2)
    if not info then return end

    local function triggerNext()
        if not SW.loopActive or SW.loopId ~= myId then return end
        SW.internal = true
        TodoActivated:FireServer(false, nil)
        SW.internal = false
        if not SW.loopActive or SW.loopId ~= myId then return end

        local nextTarget = SW.crosshairTarget() or rawTarget
        if SW.conn then SW.conn:Disconnect(); SW.conn = nil end
        local c
        c = RunService.Heartbeat:Connect(function()
            if not SW.loopActive or SW.loopId ~= myId then
                c:Disconnect()
                return
            end
            SW.internal = true
            TodoRightActivated:FireServer(SW.crosshairTarget() or rawTarget)
            SW.internal = false
        end)
        SW.conn = c

        task.defer(function() SW.process(nextTarget, nextTarget, myId) end)
    end

    local existing = info:FindFirstChild("NoLock")
    if existing and not existing:GetAttribute("AI_Fired") then
        existing:SetAttribute("AI_Fired", true)
        triggerNext()
    else
        local conn
        conn = info.ChildAdded:Connect(function(child)
            if child.Name == "NoLock" and not child:GetAttribute("AI_Fired") then
                child:SetAttribute("AI_Fired", true)
                if conn then conn:Disconnect() end
                triggerNext()
            end
        end)
        task.delay(3, function() if conn then conn:Disconnect() end end)
    end
end

-- dipanggil dari hook saat kamu menekan RightActivated Todo
function SW.start(rawTarget)
    SW.loopActive = true
    SW.loopId = SW.loopId + 1
    local myId = SW.loopId
    if SW.conn then SW.conn:Disconnect(); SW.conn = nil end
    task.spawn(function()
        local obj, valid = rawTarget, false
        local map = workspace:FindFirstChild("Map")
        local thr = map and map:FindFirstChild("Destructible") and map.Destructible:FindFirstChild("Throwable")
        if type(obj) == "number" then
            local ch = thr and thr:GetChildren()
            if ch and ch[obj] then obj = ch[obj]; valid = true end
        elseif typeof(obj) == "Instance" then
            local charsFolder = workspace:FindFirstChild("Characters")
            if charsFolder and obj:IsDescendantOf(charsFolder) then valid = true end
            if thr and obj:IsDescendantOf(thr) then valid = true end
        end
        if valid then SW.process(rawTarget, obj, myId) end
    end)
end

-- Auto Perfect Swap (Animation): animasi di SW.ids selesai -> langsung fire Activated Todo (tanpa delay)
function SW.animOnTrack(track)
    if not SW.animOn or SW.seen[track] then return end
    local an = track.Animation
    local id = an and tostring(an.AnimationId):match("%d+")
    if not (id and SW.ids[id]) then return end
    SW.seen[track] = true
    track.Stopped:Once(function()
        if not SW.animOn then return end
        local ch = LocalPlayer.Character
        local hum = ch and ch:FindFirstChildOfClass("Humanoid")
        if not hum or hum.Health <= 0 then return end
        SW.internal = true
        TodoActivated:FireServer(false, nil)
        SW.internal = false
    end)
end

function SW.animBind(char)
    if SW.animConn then SW.animConn:Disconnect(); SW.animConn = nil end
    if not char then return end
    task.spawn(function()
        local hum = char:FindFirstChildOfClass("Humanoid") or char:WaitForChild("Humanoid", 5)
        local animator = hum and (hum:FindFirstChildOfClass("Animator") or hum:WaitForChild("Animator", 5))
        if not animator or LocalPlayer.Character ~= char then return end
        SW.animConn = animator.AnimationPlayed:Connect(SW.animOnTrack)
        for _, t in ipairs(animator:GetPlayingAnimationTracks()) do SW.animOnTrack(t) end
    end)
end

function SW.setSpam(v)
    SW.spamOn = v and true or false
    if not SW.spamOn then SW.stop() end
end

function SW.setAnim(v)
    SW.animOn = v and true or false
    if SW.animOn then SW.animBind(LocalPlayer.Character) end
end

LocalPlayer.CharacterAdded:Connect(function(c)
    SW.stop()
    if SW.animOn then SW.animBind(c) end
end)

------------------------------------------------------------------------
-- HOOKMETAMETHOD
------------------------------------------------------------------------
local oldNamecall
oldNamecall=hookmetamethod(game,"__namecall",function(self,...)
    local method=getnamecallmethod(); local args={...}

    if not checkcaller() and self==ShutUpRemote and method=="FireServer" and autoShutUpEnabled and not isTurning then
        isTurning=true
        task.spawn(function()
            local targetHRP=getClosestHRPToLookAway(); local myChar=LocalPlayer.Character; local myHum=myChar and myChar:FindFirstChild("Humanoid")
            if targetHRP and myChar and myHum then
                local st=tick(); local cn="AutoShutUp_"..tostring(st)
                RunService:BindToRenderStep(cn,Enum.RenderPriority.Character.Value+1,function()
                    if tick()-st>=0.6 then RunService:UnbindFromRenderStep(cn); if myHum then myHum.AutoRotate=true end; isTurning=false; return end
                    local myHRP=myChar:FindFirstChild("HumanoidRootPart")
                    if not myHRP or not targetHRP or not targetHRP.Parent then RunService:UnbindFromRenderStep(cn); if myHum then myHum.AutoRotate=true end; isTurning=false; return end
                    myHum.AutoRotate=false; local myPos=myHRP.Position; local away=myPos-Vector3.new(targetHRP.Position.X,myPos.Y,targetHRP.Position.Z)
                    if away.Magnitude>0 then myHRP.CFrame=CFrame.new(myPos)*CFrame.lookAt(myPos,myPos+away).Rotation end
                end)
            else isTurning=false end
        end)
    end

    -- Swap Spam: RightActivated Todo = mulai loop | Activated (serangan kamu) = stop loop
    if SW.spamOn and method == "FireServer" and typeof(self) == "Instance" and not checkcaller() and not SW.internal then
        if self == TodoRightActivated then
            SW.start(args[1])
        elseif self.Name == "Activated" then
            SW.stop()
        end
    end

    if method == "FireServer" then
        if typeof(self) == "Instance" and self.Name == "RightActivated" then
            if not checkcaller() and autoPerfectSwapEnabled and not SW.spamOn then
                local targetObject = args[1]
                task.spawn(function()
                    local isValidTarget = false
                    if type(targetObject) == "number" then
                        local mapFolder = workspace:FindFirstChild("Map")
                        if mapFolder and mapFolder:FindFirstChild("Destructible") and mapFolder.Destructible:FindFirstChild("Throwable") then
                            local children = mapFolder.Destructible.Throwable:GetChildren()
                            if children[targetObject] then
                                targetObject = children[targetObject]
                                isValidTarget = true
                            end
                        end
                    elseif typeof(targetObject) == "Instance" then
                        local charactersFolder = workspace:FindFirstChild("Characters")
                        local mapFolder = workspace:FindFirstChild("Map")
                        if charactersFolder and targetObject:IsDescendantOf(charactersFolder) then
                            isValidTarget = true
                        end
                        if mapFolder and mapFolder:FindFirstChild("Destructible") and mapFolder.Destructible:FindFirstChild("Throwable") then
                            if targetObject:IsDescendantOf(mapFolder.Destructible.Throwable) then
                                isValidTarget = true
                            end
                        end
                    end
                    if isValidTarget then
                        local infoFolder = targetObject:FindFirstChild("Info") or targetObject:WaitForChild("Info", 2)
                        if infoFolder then
                            local existingNoLock = infoFolder:FindFirstChild("NoLock")
                            if existingNoLock and not existingNoLock:GetAttribute("AI_Fired") then
                                existingNoLock:SetAttribute("AI_Fired", true)
                                ActivatedEvent:FireServer(false, nil)
                            else
                                local conn
                                conn = infoFolder.ChildAdded:Connect(function(child)
                                    if child.Name == "NoLock" and not child:GetAttribute("AI_Fired") then
                                        child:SetAttribute("AI_Fired", true)
                                        ActivatedEvent:FireServer(false, nil)
                                        if conn then conn:Disconnect() end
                                    end
                                end)
                                task.delay(3, function()
                                    if conn then conn:Disconnect() end
                                end)
                            end
                        end
                    end
                end)
            end
        end
    end

    if not checkcaller() and self==FocusStrikeEvent and method=="FireServer" and autoMahitoEnabled and not mahitoFiring then
        mahitoFiring=true; task.spawn(function() task.wait(0.35); pcall(function() self:FireServer(table.unpack(args)) end); mahitoFiring=false end)
    end

    if m1VariantMode~="None" and method=="FireServer" and not checkcaller() then
        local mvRem=getMovesetActivated()
        if mvRem and self==mvRem then
            local newArgs={table.unpack(args)}
            if newArgs[1]==false then newArgs[1]=m1VariantMode; return oldNamecall(self,table.unpack(newArgs)) end
        end
    end

    return oldNamecall(self,...)
end)

------------------------------------------------------------------------
-- FLOATING BUTTONS
------------------------------------------------------------------------
local function makeDraggable(btn,tapCb)
    local dragging=false; local dStart=Vector2.zero; local dPos=UDim2.new(); local tapStart=0
    btn.InputBegan:Connect(function(i)
        if i.UserInputType==Enum.UserInputType.Touch or i.UserInputType==Enum.UserInputType.MouseButton1 then
            tapStart=tick(); if buttonsDraggable then dragging=true; dStart=i.Position; dPos=btn.Position end
        end
    end)
    btn.InputEnded:Connect(function(i)
        if i.UserInputType~=Enum.UserInputType.Touch and i.UserInputType~=Enum.UserInputType.MouseButton1 then return end
        dragging=false; if tick()-tapStart<0.2 then tapCb() end
    end)
    UserInputService.InputChanged:Connect(function(i)
        if not dragging or not buttonsDraggable then return end
        if i.UserInputType~=Enum.UserInputType.Touch and i.UserInputType~=Enum.UserInputType.MouseMovement then return end
        local d=i.Position-dStart; btn.Position=UDim2.new(dPos.X.Scale,dPos.X.Offset+d.X,dPos.Y.Scale,dPos.Y.Offset+d.Y)
    end)
end

-- Lock On Button
local LockSG=Instance.new("ScreenGui"); LockSG.Name="LockOnButton"; LockSG.ResetOnSpawn=false
LockSG.IgnoreGuiInset=true; LockSG.ZIndexBehavior=Enum.ZIndexBehavior.Sibling; LockSG.DisplayOrder=999; LockSG.Parent=PlayerGui
local LockBtn=Instance.new("ImageButton"); LockBtn.Size=UDim2.new(0,72,0,72)
LockBtn.Position=UDim2.new(0.5,-36,0.85,0); LockBtn.BackgroundTransparency=1
LockBtn.Image="rbxassetid://100220487495329"; LockBtn.Visible=false; LockBtn.Parent=LockSG
Instance.new("UICorner",LockBtn).CornerRadius=UDim.new(1,0)
local LockRing=Instance.new("UIStroke"); LockRing.Color=Color3.fromRGB(220,60,60); LockRing.Thickness=3; LockRing.Enabled=false; LockRing.Parent=LockBtn

makeDraggable(LockBtn,function()
    lockOnEnabled=not lockOnEnabled; LockRing.Enabled=lockOnEnabled
    if lockOnEnabled then lockedTarget=findNearestToCrosshair(); if lockedTarget then startCameraLock() end
    else stopCameraLock(); lockedTarget=nil end
end)

------------------------------------------------------------------------
-- DASH PRED + AUTO PUNISH  (kompatibel dengan Lock On)
------------------------------------------------------------------------
DP = { enabled=false, attackPred=false, method="Body", targetBy="Normal", block=true, punish=false, punishBase=false, punishSG=false, punishRange=8 }
ModsPending = ModsPending + 1
task.spawn(function()
    local ok, err = pcall(function()
    local Stats = game:GetService("Stats")
    local lp = LocalPlayer
    local chars = workspace:WaitForChild("Characters")
    local animfld = ReplicatedStorage:WaitForChild("Animations")
    local movefld = animfld:WaitForChild("Misc"):WaitForChild("Movement")
    local BlockOnEvent = KN.remote("BlockService", "Activated")

    -- setting DashPred
    local PRED_STRENGTH = 2.55
    local PRED_OFF = 1
    local MAX_DIST = 40
    local AIM_TIME = 0.5
    local ON_ENEMY_DASH = true
    local INTERP = 0.08
    local LAG_COMP = 1.5
    local AIM_MIN_FRAMES = 6
    local AIM_MAX_EXTRA = 0.5
    local TRACK_DIST = 150
    local SUPPORT = { side=true, front=true, back=false, chase=true }
    local BLOCK_ON = { side=true, front=true, back=false, chase=true }
    local DASH_DUR = 0.4
    local DASH_SPEED_GUESS = 70
    local CHASE_DUR = 0.5
    local CHASE_SPEED = 80
    local RANGE_CHASE = 50
    local FAST_DETECT = true
    local SPIKE_SPEED = 50
    local SPIKE_FROM = 30
    local BLOCK_RANGE = 40           -- sama dengan MAX_DIST: kalau aim jalan, block juga jalan
    local BLOCK_HOLD = 0.5

    -- setting Auto Punish
    local ATTACK_CHASE = true        -- Chase (dash + serang sekaligus) ikut nge-trigger Attack Pred
    local ATTACK_CD = 0.15
    local DASH_GRACE = 0.2           -- toleransi setelah animasi Dash selesai (detik)
    local PUNISH_CD = 0.35
    local DEBUG_SOUNDS = false   -- true = print id sound yang muncul di HRP (buat cari id block)

    local function norm(id) return tostring(id):match("%d+") or tostring(id) end

    local dashIds = {}
    for _, v in ipairs(movefld:GetChildren()) do
        if v:IsA("Animation") then
            local n = v.Name
            if n == "DashLeft" then dashIds[norm(v.AnimationId)] = { kind="side", sign=-1 }
            elseif n == "DashRight" then dashIds[norm(v.AnimationId)] = { kind="side", sign=1 }
            elseif n == "DashFront" then dashIds[norm(v.AnimationId)] = { kind="front" }
            elseif n == "DashBack" then dashIds[norm(v.AnimationId)] = { kind="back" } end
        end
    end

    -- Attack = M1 beneran saja: nama animasinya persis Melee1, Melee2, Melee3, ... (angka di belakang)
    -- (animasi lain yang cuma kebetulan ada di folder "Melee*" TIDAK dihitung)
    local attackIds = {}
    local function scanAnim(d)
        if not d:IsA("Animation") or d.AnimationId == "" then return end
        local nid = norm(d.AnimationId)
        if d.Name:lower() == "chase" then dashIds[nid] = { kind="chase" } return end
        if d.Name:lower():match("^melee%d+$") then
            attackIds[nid] = true
        end
    end
    task.spawn(function()
        local ds = animfld:GetDescendants()
        for i = 1, #ds do
            scanAnim(ds[i])
            if i % 100 == 0 then task.wait() end
        end
    end)
    animfld.DescendantAdded:Connect(scanAnim)

    local function hrp(c) return c and c:FindFirstChild("HumanoidRootPart") end
    local function flat(v) return Vector3.new(v.X, 0, v.Z) end
    local function isMine(c)
        return c == lp.Character or Players:GetPlayerFromCharacter(c) == lp
    end
    local function alive(c)
        local h = c and c:FindFirstChildOfClass("Humanoid")
        return h and h.Health > 0
    end
    local function ping()
        local ok, v = pcall(function() return Stats.Network.ServerStatsItem["Data Ping"]:GetValue() end)
        return ok and v or 80
    end
    local function params(kind)
        if kind == "chase" then return CHASE_DUR, CHASE_SPEED, false end
        return DASH_DUR, DASH_SPEED_GUESS, true
    end
    local function rng(kind, base)
        return kind == "chase" and math.max(base, RANGE_CHASE) or base
    end
    local function dirFor(th, info)
        local look = flat(th.CFrame.LookVector)
        local rv = flat(th.CFrame.RightVector)
        if info.kind == "side" then
            return rv.Magnitude > 0.01 and rv.Unit * info.sign or nil
        elseif info.kind == "back" then
            return look.Magnitude > 0.01 and -look.Unit or nil
        end
        return look.Magnitude > 0.01 and look.Unit or nil
    end

    -- state
    local blocking, blockUntil = false, 0
    local aimT, aimUntil, aimFrames = nil, 0, 0
    local camOwned, bodyOwned = false, false
    local fdt, pingS, pt = 1/60, 80, 0
    local trk, dash = {}, {}
    local onEnemyDash, aimStep
    local lastPun = 0
    local lastAtk = {}
    local atk = {}
    -- Attack Pred: balik badan 180 derajat instan (Dash + Melee musuh)
    local SNAP_HOLD = 0.3          -- batas waktu nunggu Dash musuh sampai di belakang kita (detik); lewat ini langsung ngadep prediksi
    local FLIP_ON_DASH = false     -- false = balik badan HANYA pas Dash + M1 (default). true = balik badan sejak Dash mulai, tanpa nunggu M1
    local FLIP_DASH_RANGE = 30     -- jarak maksimal musuh buat flip saat Dash mulai
    local ATK_DEBUG = false        -- true = print alasan tiap flip (nama enemy + pemicunya) buat nyari flip yang nggak jelas
    local FLIP_BEHIND_DOT = 0      -- flip cuma kalau musuh (posisi sekarang / akhir Dash) ada di BELAKANG arah hadap kita (dot < ini). 2 = selalu flip
    local EARLY_BLOCK_DASH = false -- false = Attack Pred ngeblok HANYA pas Dash + M1 (default). true = ngeblok sejak Dash mulai, tanpa nunggu M1
    local flipTgt, flipOrigBody, flipOrigRel, flipOrigCamLook = nil, nil, nil, nil
    -- Dash musuh sudah di belakang -> tunggu suara Block -> kalau telat, ngadep posisi prediksi
    local BLOCK_WAIT = 0.100       -- DETIK (0.100 dtk = 100 ms): lama nunggu suara Block
    local ARRIVE_DOT = 0           -- musuh dianggap "sudah di belakang" kalau dot(arah ke musuh, arah hadap setelah flip) > ini
    local AIM_TURN_RATE = 90       -- KECEPATAN PUTAR ngadep prediksi (makin besar makin cepat; 90 = hampir instan)
    local AIM_FADE_START = 22      -- speed musuh (studs/dtk) di bawah ini aim mulai melemah
    local AIM_FADE_END = 3         -- speed musuh segini dianggap berhenti (aim = 0)
    local AIM_FADE_RATE = 12       -- makin kecil makin pelan aim melemahnya
    local AIM_STILL_HOLD = 0.12    -- musuh diam segini lama -> mode aim selesai
    local AIM_MAX = 1.2            -- batas waktu mode aim (detik)
    local blockSoundAt = 0         -- waktu terakhir suara Block muncul di HRP kita
    local flipPhase, flipT0, flipWaitT, flipLastT, flipW, flipStillT, flipRef = nil, 0, 0, 0, 1, nil, nil
    local flipSnapNow = false      -- true = musuh ternyata di belakang arah hadap sekarang -> putar 180 derajat langsung
    local flipUntil, flipBodyLook, flipCamLook, flipRel = 0, nil, nil, nil
    local flipOwnsBody, flipOwnsCam = false, false
    DP.forceTrack = false

    local function lockTarget()
        if lockOnEnabled and lockedTarget and lockedTarget.Parent and alive(lockedTarget) then
            return lockedTarget
        end
        return nil
    end

    -- Target By (khusus Attack Pred): Normal = semua musuh | Lock on = cuma target yang lagi di-lock
    local function atkTargetOK(c)
        if DP.targetBy ~= "Lock on" then return true end
        return lockTarget() == c
    end

    local function dropBlock()
        blockUntil = 0
        if blocking then
            blocking = false
            pcall(function() BlockEvent:FireServer() end)
        end
    end

    -- block ditahan selama animasi musuh yang memicu masih main; begitu semuanya berhenti
    -- langsung fire Deactivated (timer cuma jadi cadangan kalau nggak ada track-nya)
    local blockTracks, timedUntil = {}, 0
    local function watchTrack(track)
        if not track or not track.IsPlaying then return false end
        blockTracks[track] = true
        track.Stopped:Once(function()
            blockTracks[track] = nil
            if next(blockTracks) then return end
            if os.clock() >= timedUntil then
                dropBlock()
            else
                blockUntil = timedUntil
            end
        end)
        return true
    end

    local function holdBlock(sec, ...)
        if not ((DP.enabled or DP.attackPred) and DP.block) then return end
        local now = os.clock()
        local watched = false
        for i = 1, select("#", ...) do
            if watchTrack((select(i, ...))) then watched = true end
        end
        if watched then
            blockUntil = math.max(blockUntil, now + 3)          -- pengaman kalau Stopped nggak pernah datang
        else
            timedUntil = math.max(timedUntil, now + sec)
            blockUntil = math.max(blockUntil, timedUntil)
        end
        if not blocking then
            blocking = true
            BlockOnEvent:FireServer(nil)
        end
    end

    -- tracker musuh (+ target lock-on yang di luar folder Characters)
    local function trackOne(c, now, me0)
        local h = hrp(c)
        if not h then return end
        if me0 and (h.Position - me0.Position).Magnitude > TRACK_DIST then
            trk[c] = nil
            return
        end
        local d = trk[c]
        if not d then
            d = { hist={}, v=Vector3.zero, a=Vector3.zero, sp=0 }
            trk[c] = d
        end
        local hist = d.hist
        hist[#hist + 1] = { t=now, p=h.Position }
        while #hist > 2 and now - hist[1].t > 0.15 do table.remove(hist, 1) end
        local reg = Vector3.zero
        local o, n = hist[1], hist[#hist]
        if n.t - o.t >= 0.03 then reg = flat(n.p - o.p) / (n.t - o.t) end
        local rv = flat(h.AssemblyLinearVelocity)
        local v = rv
        if rv.Magnitude < 1 then
            v = reg
        elseif reg.Magnitude > 1 and rv.Unit:Dot(reg.Unit) > 0.5 then
            v = rv * 0.7 + reg * 0.3
        end
        if d.t and now - d.t > 0 then
            local a = (v - d.v) / (now - d.t)
            if a.Magnitude > 60 then a = a.Unit * 60 end
            d.a = d.a + (a - d.a) * math.clamp((now - d.t) * 8, 0.1, 0.4)
        end
        local lk0 = flat(h.CFrame.LookVector)
        if lk0.Magnitude > 0.01 then
            local yaw = math.atan2(lk0.Z, lk0.X)
            if d.yaw and d.t and now - d.t > 0 then
                local dtt = now - d.t
                local dy = (yaw - d.yaw + math.pi) % (2 * math.pi) - math.pi
                local av = dy / dtt
                d.aa = (d.aa or 0) + (((av - (d.av or 0)) / dtt) - (d.aa or 0)) * math.clamp(dtt * 6, 0.05, 0.3)
                d.av = (d.av or 0) + (av - (d.av or 0)) * math.clamp(dtt * 12, 0.1, 0.6)
            end
            d.yaw = yaw
        end
        local speed = v.Magnitude
        if FAST_DETECT and onEnemyDash and speed >= SPIKE_SPEED and d.sp <= SPIKE_FROM then
            local dir = v.Unit
            local lv = flat(h.CFrame.LookVector)
            local kind = "side"
            if lv.Magnitude > 0.01 then
                local dd = lv.Unit:Dot(dir)
                if dd > 0.7 then kind = "front" elseif dd < -0.7 then kind = "back" end
            end
            onEnemyDash(c, kind, dir, true)
        end
        d.sp = speed
        d.v, d.t = v, now
    end

    RunService.Heartbeat:Connect(function(dt)
        local now = os.clock()
        if blocking and now >= blockUntil then
            blocking = false
            pcall(function() BlockEvent:FireServer() end)
        end
        if not (DP.enabled or DP.attackPred or DP.forceTrack) then return end
        if dt > 0 then fdt = fdt + (math.min(dt, 0.5) - fdt) * 0.2 end
        if now - pt > 0.2 then pt = now; pingS = pingS + (ping() - pingS) * 0.25 end
        local me0 = hrp(lp.Character)
        for _, c in ipairs(chars:GetChildren()) do
            if not isMine(c) then trackOne(c, now, me0) end
        end
        local lt = lockedTarget
        if lt and lt.Parent and lt.Parent ~= chars and lt ~= lp.Character then trackOne(lt, now, me0) end
        if aimStep then aimStep(false) end
    end)
    chars.ChildRemoved:Connect(function(c) trk[c] = nil; dash[c] = nil; lastAtk[c] = nil; atk[c] = nil end)

    -- prediksi: model orbital + model dash khusus (kompensasi frame lag)
    local function predict(c, extra)
        local h = hrp(c)
        if not h then return nil end
        local pos = h.Position
        local d = trk[c]
        if not d then return pos end
        local me = hrp(lp.Character)
        local now = os.clock()
        local lat = pingS / 1000 + INTERP + math.max(fdt, 1/60) * LAG_COMP + (extra or 0)
        local ds = dash[c]
        local v, t = d.v, lat * PRED_STRENGTH
        if ds and now - ds.t0 < ds.dur + 0.05 then
            local rem = math.max(ds.dur - (now - ds.t0), 0)
            if ds.dir then
                if v.Magnitude < 15 then
                    if ds.guess then v = ds.dir * ds.spd end
                elseif v.Unit:Dot(ds.dir) < 0.3 then
                    v = ds.dir * v.Magnitude
                end
            end
            t = math.min(t, rem)
        else
            local sf = math.clamp(v.Magnitude / 6, 0, 1)
            t = t * sf * sf
            v = v + d.a * t * 0.5
        end
        if t <= 0 then return pos end
        if me then
            local rx, rz = pos.X - me.Position.X, pos.Z - me.Position.Z
            local r2 = rx * rx + rz * rz
            if r2 > 4 then
                local r = math.sqrt(r2)
                local w = (rz * v.X - rx * v.Z) / r2
                local vr = (rx * v.X + rz * v.Z) / r
                local da = math.clamp(w * t * PRED_OFF, -1.6, 1.6)
                local a2 = math.atan2(rx, rz) + da
                local r3 = math.max(r + vr * t * PRED_OFF, 2)
                return Vector3.new(me.Position.X + math.sin(a2) * r3, pos.Y, me.Position.Z + math.cos(a2) * r3)
            end
        end
        return pos + v * t * PRED_OFF
    end

    -- dipakai modul Block Break
    function DP.latency(str)
        return (pingS / 1000 + math.min(fdt, 1/30) * 0.5) * str
    end
    function DP.predictPlain(c, t)
        local h = hrp(c)
        if not h then return nil end
        local pos = h.Position
        local d = trk[c]
        if not d then return pos end
        local spd = d.v.Magnitude
        local sf = math.clamp(spd / 6, 0, 1)
        sf = sf * sf
        local ct = t * sf
        local delta = d.v * ct + 0.5 * d.a * ct * ct
        local maxd = math.clamp(spd * t * 1.8, 5, 40)
        if delta.Magnitude > maxd then delta = delta.Unit * maxd end
        return pos + delta
    end
    function DP.predlook(c, t)
        local h = hrp(c)
        if not h then return nil end
        local l = flat(h.CFrame.LookVector)
        if l.Magnitude < 0.01 then return nil end
        l = l.Unit
        local d = trk[c]
        if not (d and d.av) then return l end
        local a = math.clamp(d.av * t + 0.5 * (d.aa or 0) * t * t, -2.4, 2.4)
        local cs, sn = math.cos(a), math.sin(a)
        return Vector3.new(l.X * cs - l.Z * sn, 0, l.X * sn + l.Z * cs).Unit
    end

    -- aim: Body ATAU Camera (sesuai Pred Method)
    local function release()
        aimT = nil
        aimFrames = 0
        if bodyOwned then
            bodyOwned = false
            local ch = lp.Character
            local hum = ch and ch:FindFirstChildOfClass("Humanoid")
            if hum and not hum.AutoRotate and not isTurning then hum.AutoRotate = true end
        end
        if camOwned then
            camOwned = false
            -- jangan balikin kamera kalau Lock On lagi megang kamera
            if not cameraLocked and Camera.CameraType == Enum.CameraType.Scriptable then
                Camera.CameraType = Enum.CameraType.Custom
            end
        end
    end

    local function camGoal(pPos, predPos)
        local tPos = predPos + Vector3.new(0, 1.5, 0)
        local d = Vector3.new(tPos.X - pPos.X, 0, tPos.Z - pPos.Z)
        if d.Magnitude < 0.05 then d = flat(Camera.CFrame.LookVector) end
        if d.Magnitude < 0.01 then d = Vector3.new(0, 0, -1) end
        d = d.Unit
        return CFrame.lookAt(pPos - d * CAM_DISTANCE + Vector3.new(0, CAM_HEIGHT, 0), tPos)
    end

    -- ===== FLIP 180 -> TUNGGU SUARA BLOCK -> AIM PREDIKSI (khusus Attack Pred) =====
    -- "flip": balik badan 180, ditahan sampai Dash musuh sampai di belakang kita (= depan kita setelah flip)
    -- "wait": nunggu suara Block (maks BLOCK_WAIT detik); ketemu -> selesai
    -- "aim" : belum ketemu -> ngadep posisi prediksi musuh dengan putaran super cepat,
    --         melemah pelan-pelan begitu speed musuh mendekati 0
    local function flipAimAlpha()
        local now = os.clock()
        local dtc = math.clamp(now - flipLastT, 0, 0.1)
        flipLastT = now
        local d = flipTgt and trk[flipTgt]
        local speed = d and d.v.Magnitude or 0
        local w = math.clamp((speed - AIM_FADE_END) / (AIM_FADE_START - AIM_FADE_END), 0, 1)
        flipW = flipW + (w - flipW) * math.clamp(dtc * AIM_FADE_RATE, 0, 1)
        if speed < AIM_FADE_END then
            flipStillT = flipStillT or now
        else
            flipStillT = nil
        end
        return (1 - math.exp(-AIM_TURN_RATE * dtc)) * flipW
    end

    local function flipCamGoal(pPos)
        if not (flipUntil > os.clock() and flipRel and flipCamLook) then return nil end
        if flipPhase == "aim" then
            local pos = flipTgt and predict(flipTgt, 0.03)
            if not pos then return nil end
            local a = flipAimAlpha()
            if flipSnapNow then a = 1; flipSnapNow = false end
            return Camera.CFrame:Lerp(camGoal(pPos, pos), a)
        end
        local p = pPos + flipRel
        return CFrame.lookAt(p, p + flipCamLook)
    end

    local function flipStop()
        flipUntil = 0
        flipPhase, flipTgt, flipSnapNow = nil, nil, false
        flipBodyLook, flipCamLook, flipRel, flipRef = nil, nil, nil, nil
        if flipOwnsBody then
            flipOwnsBody = false
            local ch = lp.Character
            local hum = ch and ch:FindFirstChildOfClass("Humanoid")
            if hum and not isTurning then hum.AutoRotate = true end
        end
        if flipOwnsCam then
            flipOwnsCam = false
            if not cameraLocked and Camera.CameraType == Enum.CameraType.Scriptable then
                Camera.CameraType = Enum.CameraType.Custom
            end
        end
    end

    local function flipToAim(now, me, th, tgt)
        flipPhase, flipLastT, flipW, flipStillT = "aim", now, 1, nil
        flipUntil = now + AIM_MAX
        -- kalau musuh ternyata di BELAKANG arah hadap sekarang (setelah flip) -> putar 180 derajat langsung
        local pp = predict(tgt, 0.03) or th.Position
        local v = flat(pp - me.Position)
        flipSnapNow = flipRef ~= nil and v.Magnitude > 0.01 and v.Unit:Dot(flipRef) < 0
    end

    local function flipStep(camToo)
        if flipUntil == 0 then return end
        local now = os.clock()
        local ch = lp.Character
        local me = hrp(ch)
        local hum = ch and ch:FindFirstChildOfClass("Humanoid")
        local tgt = flipTgt
        local th = hrp(tgt)
        -- flip: musuh nggak sampai di belakang sampai waktunya habis -> langsung ngadep prediksi (jangan nahan arah balik)
        if flipPhase == "flip" and now >= flipUntil and DP.attackPred and me and hum and th and alive(tgt)
            and not (DP.targetBy == "Lock on" and lockTarget() ~= tgt) then
            flipToAim(now, me, th, tgt)
        end
        if now >= flipUntil or not DP.attackPred or not (me and hum and th) or not alive(tgt)
            or (DP.targetBy == "Lock on" and lockTarget() ~= tgt) then
            flipStop()
            return
        end

        -- flip -> wait: Dash musuh sudah di belakang kita (depan setelah flip)
        if flipPhase == "flip" and flipRef then
            local v = flat(th.Position - me.Position)
            if v.Magnitude > 0.5 and v.Unit:Dot(flipRef) > ARRIVE_DOT then
                flipPhase, flipWaitT = "wait", now
                flipUntil = math.max(flipUntil, now + BLOCK_WAIT + 0.2)
            end
        end
        -- wait: suara Block ketemu -> selesai; 0.100 dtk belum ketemu -> mode aim prediksi
        if flipPhase == "wait" then
            if blockSoundAt >= flipT0 then
                flipStop()
                return
            end
            if now - flipWaitT >= BLOCK_WAIT then
                flipToAim(now, me, th, tgt)   -- 0.100 dtk tanpa suara Block -> ngadep prediksi (putar 180 kalau musuh di belakang)
            end
        end

        if flipPhase == "aim" then
            local alpha = flipAimAlpha()
            local snapNow = flipSnapNow
            if flipStillT and now - flipStillT >= AIM_STILL_HOLD then   -- speed musuh sudah 0
                flipStop()
                return
            end
            local pos = predict(tgt, 0.03)
            if not pos then flipStop() return end
            if DP.method == "Body" then
                if not (isTurning or groundPitchAimActive or (BBX and BBX.facing)) then
                    if hum.AutoRotate then hum.AutoRotate = false; flipOwnsBody = true end
                    local f = flat(pos - me.Position)
                    if f.Magnitude > 0.01 then
                        if snapNow then alpha = 1; flipSnapNow = false end   -- putar 180 derajat instan
                        me.CFrame = me.CFrame:Lerp(CFrame.new(me.Position, me.Position + f), alpha)
                    end
                    me.AssemblyAngularVelocity = Vector3.zero
                end
            elseif camToo and not cameraLocked then
                if Camera.CameraType ~= Enum.CameraType.Scriptable then
                    Camera.CameraType = Enum.CameraType.Scriptable
                end
                flipOwnsCam = true
                if snapNow then alpha = 1; flipSnapNow = false end           -- kamera ikut putar 180 derajat instan
                Camera.CFrame = Camera.CFrame:Lerp(camGoal(me.Position, pos), alpha)
            end
            return
        end

        -- flip / wait: tahan arah balik badan
        if DP.method == "Body" then
            if flipBodyLook and not (isTurning or groundPitchAimActive or (BBX and BBX.facing)) then
                if hum.AutoRotate then hum.AutoRotate = false; flipOwnsBody = true end
                me.CFrame = CFrame.new(me.Position, me.Position + flipBodyLook)
                me.AssemblyAngularVelocity = Vector3.zero
            end
        elseif camToo and not cameraLocked then
            if Camera.CameraType ~= Enum.CameraType.Scriptable then
                Camera.CameraType = Enum.CameraType.Scriptable
            end
            flipOwnsCam = true
            local g = flipCamGoal(me.Position)
            if g then Camera.CFrame = g end
        end
    end

    local function flipStart(tgt, why)
        if ATK_DEBUG then print("[AtkPred] flip ->", tgt and tgt.Name, why) end
        local ch = lp.Character
        local me = hrp(ch)
        local hum = ch and ch:FindFirstChildOfClass("Humanoid")
        if not (me and hum) then return end
        release()   -- lepas aim lama biar nggak rebutan
        local lv = flat(me.CFrame.LookVector)
        flipBodyLook = lv.Magnitude > 0.01 and -lv.Unit or nil
        local cf = Camera.CFrame
        local cl = cf.LookVector
        local rel = cf.Position - me.Position
        flipCamLook = Vector3.new(-cl.X, cl.Y, -cl.Z)      -- hadap kebalikan (yaw +180)
        flipRel = Vector3.new(-rel.X, rel.Y, -rel.Z)       -- posisi kamera pindah ke sisi seberang
        flipOrigBody = lv.Magnitude > 0.01 and lv.Unit or nil
        flipOrigRel, flipOrigCamLook = rel, cl             -- buat batalin kalau ternyata Chase
        -- arah acuan "belakang kita": arah hadap SETELAH flip (Body = karakter, Camera = kamera)
        local ref = (DP.method == "Body" and flipBodyLook) or flat(flipCamLook)
        flipRef = ref.Magnitude > 0.01 and ref.Unit or nil
        flipPhase, flipT0, flipTgt = "flip", os.clock(), tgt
        flipUntil = flipT0 + SNAP_HOLD
        flipStep(true)
    end

    -- cek apakah musuh lagi main animasi Chase
    local function enemyHasChase(c)
        local h = c and c:FindFirstChildOfClass("Humanoid")
        local a = h and h:FindFirstChildOfClass("Animator")
        if not a then return false end
        for _, t in ipairs(a:GetPlayingAnimationTracks()) do
            local an = t.Animation
            local info = an and dashIds[norm(an.AnimationId)]
            if info and info.kind == "chase" then return true end
        end
        return false
    end

    -- musuh bakal ada di BELAKANG kita? (posisi sekarang atau akhir Dash). Kalau nggak, jangan flip -> pakai aim prediksi biasa
    local function willBeBehind(c, ds)
        if FLIP_BEHIND_DOT >= 1 then return true end
        local me, th = hrp(lp.Character), hrp(c)
        if not (me and th) then return false end
        local ref = (DP.method == "Body") and flat(me.CFrame.LookVector) or flat(Camera.CFrame.LookVector)
        if ref.Magnitude < 0.01 then return false end
        ref = ref.Unit
        local d = trk[c]
        local v = (d and d.v) or Vector3.zero
        local endPos = th.Position
        if ds then
            if v.Magnitude < 15 and ds.dir then v = ds.dir * ds.spd end   -- awal Dash: kecepatan belum kebaca
            local rem = math.max(ds.dur - (os.clock() - ds.t0), 0)
            endPos = th.Position + v * math.min(rem, 0.4)
        end
        for _, pos in ipairs({ th.Position, endPos }) do
            local to = flat(pos - me.Position)
            if to.Magnitude > 0.5 and to.Unit:Dot(ref) < FLIP_BEHIND_DOT then return true end
        end
        return false
    end

    -- Chase muncul belakangan (setelah flip kepicu) -> batalin & balikin arah semula
    local function flipCancel(c)
        if flipUntil == 0 or flipTgt ~= c or not (flipPhase == "flip" or flipPhase == "wait") then return end
        local hadCam = flipOwnsCam
        local ob, orel, ocl = flipOrigBody, flipOrigRel, flipOrigCamLook
        flipStop()
        local me = hrp(lp.Character)
        if not me then return end
        if DP.method == "Body" and ob then
            me.CFrame = CFrame.new(me.Position, me.Position + ob)
            me.AssemblyAngularVelocity = Vector3.zero
        elseif hadCam and orel and ocl then
            local pos = me.Position + orel
            Camera.CFrame = CFrame.lookAt(pos, pos + ocl)
        end
    end

    aimStep = function(camToo)
        if not aimT then return end
        local now = os.clock()
        if flipUntil > now then return end   -- lagi balik badan: aim biasa ditahan
        if not (DP.enabled or DP.attackPred) or not aimT.Parent or not alive(aimT)
            or (now > aimUntil and aimFrames >= AIM_MIN_FRAMES)
            or now > aimUntil + AIM_MAX_EXTRA then
            release()
            return
        end
        if camToo then aimFrames = aimFrames + 1 end
        local ch = lp.Character
        local me = hrp(ch)
        local hum = ch and ch:FindFirstChildOfClass("Humanoid")
        local pos = predict(aimT, 0.03)
        if not (me and hum and pos) then release() return end
        if DP.method == "Body" then
            -- jangan rebutan dengan Auto Shut Up / Ground Pitch
            if isTurning or groundPitchAimActive or (BBX and BBX.facing) then return end
            if hum.AutoRotate then hum.AutoRotate = false; bodyOwned = true end
            local f = flat(pos - me.Position)
            if f.Magnitude > 0.01 then
                me.CFrame = CFrame.new(me.Position, me.Position + f)
                me.AssemblyAngularVelocity = Vector3.zero    -- tahan putaran biar tetap lurus ke target
            end
        elseif camToo and not cameraLocked then
            -- Lock On mati: DashPred yang pegang kamera
            if Camera.CameraType ~= Enum.CameraType.Scriptable then
                Camera.CameraType = Enum.CameraType.Scriptable
            end
            camOwned = true
            Camera.CFrame = camGoal(me.Position, pos)
        end
    end

    -- dipanggil oleh kamera Lock On: satu-satunya penulis kamera saat Lock On aktif
    dpCamGoal = function(pPos)
        if DP.attackPred and DP.method == "Camera" then
            local fg = flipCamGoal(pPos)
            if fg then return fg end
        end
        if not ((DP.enabled or DP.attackPred) and aimT and DP.method == "Camera") then return nil end
        if os.clock() > aimUntil + AIM_MAX_EXTRA or not aimT.Parent or not alive(aimT) then return nil end
        local pos = predict(aimT, 0.03)
        if not pos then return nil end
        return camGoal(pPos, pos)
    end

    local function trigger(tgt)
        if not tgt then return end
        if flipUntil > os.clock() then return end   -- jangan narik balik ke musuh pas lagi balik badan
        aimT = tgt
        aimFrames = 0
        aimUntil = os.clock() + AIM_TIME + fdt * 2
        aimStep(true)
    end

    RunService:BindToRenderStep("DP_AIM", Enum.RenderPriority.Camera.Value + 1, function() aimStep(true) end)
    RunService.Stepped:Connect(function() aimStep(false) end)
    -- tulis ulang di tiap fase frame biar snap-nya yang terakhir menang
    pcall(function() RunService.PreAnimation:Connect(function() aimStep(false) end) end)
    pcall(function() RunService.PreRender:Connect(function() aimStep(true) end) end)
    -- balik badan 180: ditulis di tiap fase, prioritas kamera paling akhir
    RunService:BindToRenderStep("DP_FLIP", Enum.RenderPriority.Last.Value, function() flipStep(true) end)
    RunService.Stepped:Connect(function() flipStep(false) end)
    pcall(function() RunService.PreAnimation:Connect(function() flipStep(false) end) end)

    -- reaksi bareng DashPred & AttackPred: block + aim ke posisi prediksi
    local function reactTo(c, kind, holdSec, ...)
        local me, th = hrp(lp.Character), hrp(c)
        if not (me and th) then return end
        local dist = (th.Position - me.Position).Magnitude
        if (kind == "attack" or BLOCK_ON[kind]) and dist <= rng(kind, BLOCK_RANGE) then
            holdBlock(holdSec, ...)
        end
        if ON_ENEMY_DASH and dist <= rng(kind, MAX_DIST) then
            -- Lock On aktif: kamera cuma ngikutin target yang lagi di-lock
            local lt = lockTarget()
            if not lt or lt == c then trigger(c) end
        end
    end

    -- lagi dash = selama animasi Dash MASIH main (awal sampai akhir) + toleransi kecil
    local function dashing(c)
        local ds = dash[c]
        if not ds or ds.spike then return false end   -- lonjakan kecepatan doang (belum ada animasi Dash) = bukan dash
        local now = os.clock()
        if ds.track then
            if ds.track.IsPlaying then return true end
            return ds.endT ~= nil and now - ds.endT <= DASH_GRACE
        end
        return now - ds.t0 < ds.dur + 0.05
    end

    -- catat animasi M1 musuh yang lagi main
    local function markAttack(c, t)
        local set = atk[c]
        if not set then
            set = {}
            atk[c] = set
        end
        set[t] = true
        t.Stopped:Once(function() set[t] = nil end)
    end
    local function playingAttack(c)
        local set = atk[c]
        if not set then return nil end
        for t in pairs(set) do
            if t.IsPlaying then return t end
            set[t] = nil
        end
        return nil
    end

    local function fireAttackPred(c, track, viaChase)
        if not DP.attackPred or isMine(c) or not atkTargetOK(c) then return end
        local now = os.clock()
        if lastAtk[c] and now - lastAtk[c] < ATTACK_CD then return end
        lastAtk[c] = now
        local ds = dash[c]
        local kind = ds and ds.kind or "chase"
        -- Dash + Melee (Chase TIDAK ikut): balik badan 180 derajat instan, sekali per dash
        if not viaChase and ds and not ds.spike and ds.kind ~= "chase" and not ds.flipped and flipUntil <= now
            and not enemyHasChase(c) and willBeBehind(c, ds) then
            local me, th = hrp(lp.Character), hrp(c)
            if me and th and (th.Position - me.Position).Magnitude <= rng(kind, MAX_DIST) then
                ds.flipped = true
                flipStart(c, "M1+Dash")
            end
        end
        -- block menyusul setelah balik badan
        reactTo(c, kind, math.clamp(track and track.Length or 0.5, 0.4, 1.2), ds and ds.track, track)
    end

    -- M1 sudah main waktu dash mulai (atau dash dideteksi belakangan) => trigger
    local function checkOverlap(c)
        if not DP.attackPred then return end
        local at = playingAttack(c)
        if at then fireAttackPred(c, at, false) end
    end

    -- Attack Pred (Dash): block lebih awal + balik badan 180 begitu Dash kedeteksi
    local function attackDashReact(c, rec, kind, dur, fromSpike, track, me, th)
        if not DP.attackPred or not atkTargetOK(c) then return end
        local dist = (th.Position - me.Position).Magnitude
        -- 1) block dulu (remote paling awal). Kalau Dash Pred nyala, jalurnya sendiri yang ngeblok
        if EARLY_BLOCK_DASH and not fromSpike and not DP.enabled and not rec.earlyBlock and BLOCK_ON[kind]
            and dist <= rng(kind, BLOCK_RANGE) then
            rec.earlyBlock = true
            holdBlock(dur + 0.1, track)
        end
        -- 2) balik badan: cuma Dash asli (animasi), bukan Chase, bukan lonjakan kecepatan
        if FLIP_ON_DASH and not fromSpike and not rec.flipped and kind ~= "chase"
            and flipUntil <= os.clock() and dist <= FLIP_DASH_RANGE and not enemyHasChase(c)
            and willBeBehind(c, rec) then
            rec.flipped = true
            flipStart(c, "Dash anim (" .. tostring(kind) .. ")")
        end
    end

    -- catat dash musuh (animasi atau lonjakan kecepatan). DashPred langsung bereaksi.
    onEnemyDash = function(c, kind, dir, fromSpike, track)
        if not (DP.enabled or DP.attackPred) or not SUPPORT[kind] or isMine(c) then return end
        local me, th = hrp(lp.Character), hrp(c)
        if not (me and th) then return end
        local now = os.clock()
        local dur, spd, guess = params(kind)
        local ds = dash[c]
        if ds and now - ds.t0 < 0.5 then
            if not fromSpike then
                ds.kind, ds.dur, ds.spd, ds.guess = kind, dur, spd, guess
                ds.spike = false   -- animasi Dash beneran sudah muncul
                if dir then ds.dir = dir end
            end
            if track and not ds.track then
                ds.track, ds.endT = track, nil
                track.Stopped:Once(function()
                    if ds.track == track then ds.endT = os.clock() end
                end)
            end
            attackDashReact(c, ds, ds.kind, ds.dur, fromSpike, track, me, th)
            checkOverlap(c)
            return
        end
        local rec = { t0=now, dir=dir, kind=kind, dur=dur, spd=spd, guess=guess, spike=fromSpike and true or false }
        dash[c] = rec
        attackDashReact(c, rec, kind, dur, fromSpike, track, me, th)
        if track then
            rec.track = track
            track.Stopped:Once(function()
                if rec.track == track then rec.endT = os.clock() end
            end)
        end
        if DP.enabled then reactTo(c, kind, dur + BLOCK_HOLD, track) end
        checkOverlap(c)
    end

    -- Auto Punish: tunggu sound block muncul di HumanoidRootPart kita, baru nyerang
    local BLOCK_SOUNDS = {
        ["4306994923"] = true, ["4306994664"] = true, ["4306994267"] = true,
    }
    DP.blockSounds = BLOCK_SOUNDS   -- dipakai juga oleh Block Break (mode Sound)

    -- remote M1 (Activated) milik moveset kita. Atribut Moveset ada di KARAKTER (bukan di player)
    local function m1Remote()
        local ch = lp.Character
        local moveset = (ch and ch:GetAttribute("Moveset")) or lp:GetAttribute("Moveset")
        if moveset then
            local s = KN.services:FindFirstChild(moveset .. "Service")
            local re = s and s:FindFirstChild("RE")
            local rem = re and re:FindFirstChild("Activated")
            if rem then return rem end
        end
        local ok, r = pcall(getMovesetActivated)   -- cadangan: fungsi bawaan hub
        return ok and r or nil
    end

    -- musuh terdekat dalam jarak r (target Lock On diprioritaskan)
    local function nearestEnemy(r)
        local me = hrp(lp.Character)
        if not me then return nil end
        local lt = lockTarget()
        if lt then
            local lh = hrp(lt)
            if lh and (lh.Position - me.Position).Magnitude <= r then return lt end
        end
        local best, bd = nil, r
        for _, c in ipairs(chars:GetChildren()) do
            if not isMine(c) and alive(c) then
                local h = hrp(c)
                if h then
                    local d = (h.Position - me.Position).Magnitude
                    if d <= bd then best, bd = c, d end
                end
            end
        end
        return best
    end
    local function enemyNear(r) return nearestEnemy(r) ~= nil end

    -- hadap target sebentar (dipaksa tiap frame) biar serangannya kena
    local faceTok = 0
    local function faceFor(tgt, sec)
        faceTok = faceTok + 1
        local my = faceTok
        local t0 = os.clock()
        local conn
        conn = RunService.Heartbeat:Connect(function()
            local me, th = hrp(lp.Character), tgt and hrp(tgt)
            if my ~= faceTok or not (me and th) or os.clock() - t0 > sec then
                conn:Disconnect()
                return
            end
            local f = flat(th.Position - me.Position)
            if f.Magnitude > 0.01 then me.CFrame = CFrame.new(me.Position, me.Position + f) end
        end)
    end

    -- ===== AUTO PUNISH (SERIOUS GUT) =====
    -- sama kayak Auto Punish, bedanya: abis script fire remote serangan, kalau suara Block muncul
    -- di ENEMY -> langsung fire Block lagi. Loop jalan terus: Block kena hit -> suara Block di kita ->
    -- punish lagi -> kalau enemy ngeblok lagi (suara Block di enemy) -> Block lagi, dst.
    local SG_WINDOW = 1.2      -- detik: lama nunggu suara Block di enemy setelah script fire serangan
    local SG_HOLD = 1.0        -- detik: block ditahan setelah di-fire lagi (punish berikutnya bisa melepasnya duluan)
    local sgTgt, sgUntil = nil, 0
    local sgConns = {}

    local function sgDisarm()
        sgTgt = nil
        for _, c in ipairs(sgConns) do pcall(function() c:Disconnect() end) end
        table.clear(sgConns)
    end

    local function sgReblock()
        if not alive(lp.Character) then return end
        blockUntil = os.clock() + SG_HOLD
        if not blocking then
            blocking = true
            pcall(function() BlockOnEvent:FireServer(nil) end)
        end
    end

    local function sgExpireLater()
        task.delay(SG_WINDOW + 0.05, function()
            if sgTgt and os.clock() >= sgUntil then sgDisarm() end
        end)
    end

    local function sgArm(tgt)
        local th = tgt and tgt.Parent and hrp(tgt)
        if not th then sgDisarm() return end
        -- masih mantau enemy yang sama: cukup perpanjang jendelanya (nggak hook ulang -> ringan)
        if sgTgt == tgt and #sgConns > 0 then
            sgUntil = os.clock() + SG_WINDOW
            sgExpireLater()
            return
        end
        sgDisarm()
        sgTgt = tgt
        sgUntil = os.clock() + SG_WINDOW
        local function onSound(snd)
            if sgTgt ~= tgt then return end
            if os.clock() > sgUntil then sgDisarm() return end
            if not snd.Parent or not snd.Playing then return end
            if not BLOCK_SOUNDS[norm(snd.SoundId)] then return end
            sgDisarm()          -- satu kali per serangan; serangan berikutnya arm lagi
            sgReblock()         -- suara Block muncul di enemy -> fire Block lagi
        end
        local function hookS(snd, fresh)
            if sgTgt ~= tgt or not snd:IsA("Sound") then return end
            sgConns[#sgConns + 1] = snd:GetPropertyChangedSignal("Playing"):Connect(function() onSound(snd) end)
            sgConns[#sgConns + 1] = snd:GetPropertyChangedSignal("SoundId"):Connect(function() onSound(snd) end)
            if fresh then onSound(snd) end   -- sound baru dibuat langsung main; yang sudah ada sebelum serangan nggak dihitung
        end
        -- cuma HumanoidRootPart enemy (sama kayak deteksi suara Block di HRP kita) -> jauh lebih sedikit objek
        for _, d in ipairs(th:GetDescendants()) do hookS(d, false) end
        sgConns[#sgConns + 1] = th.DescendantAdded:Connect(function(d)
            if d:IsA("Sound") then hookS(d, true) end   -- abaikan efek/part/weld lain
        end)
        sgExpireLater()
    end

    -- lepas block + hadap enemy + M1 (dipakai Auto Punish dan Auto Block)
    function DP.attackNow(range)
        if not alive(lp.Character) then return false end
        local tgt = nearestEnemy(range or 60)
        if range and not tgt then return false end
        blocking = false
        blockUntil = 0
        pcall(function() BlockEvent:FireServer() end)
        local me, th = hrp(lp.Character), tgt and hrp(tgt)
        if me and th then
            local f = flat(th.Position - me.Position)
            if f.Magnitude > 0.01 then me.CFrame = CFrame.new(me.Position, me.Position + f) end
            faceFor(tgt, 0.25)
        end
        local rem = m1Remote()
        if rem then
            local arg = (m1VariantMode ~= "None") and m1VariantMode or false
            pcall(function() rem:FireServer(arg) end)
        elseif not DP.warnedM1 then
            DP.warnedM1 = true
            warn("[Hub] Remote M1 (Activated) nggak ketemu. Moveset karakter: " .. tostring(lp.Character and lp.Character:GetAttribute("Moveset")))
        end
        if rem and DP.punishSG then sgArm(tgt) end   -- Serious Gut: pantau suara Block di enemy
        return true
    end

    local function punishNow()
        if not DP.punish then return end
        local now = os.clock()
        if now - lastPun < PUNISH_CD then return end
        if not alive(lp.Character) then return end
        if not enemyNear(DP.punishRange or 8) then return end   -- ada player dalam radius (default 8 studs)
        lastPun = now
        -- lepas block dulu (punya Dash Pred atau block manual), baru fire Activated
        DP.attackNow(nil)
    end

    local sconns = {}
    local function hookSound(snd)
        if not snd:IsA("Sound") then return end
        local function check()
            if not snd.Parent or not snd.Playing then return end
            if DEBUG_SOUNDS then print("[HRP sound]", snd.Name, snd.SoundId) end
            if BLOCK_SOUNDS[norm(snd.SoundId)] then blockSoundAt = os.clock(); punishNow() end
        end
        sconns[#sconns + 1] = snd:GetPropertyChangedSignal("Playing"):Connect(check)
        sconns[#sconns + 1] = snd:GetPropertyChangedSignal("SoundId"):Connect(check)
        check()
    end

    local function hookRoot(r)
        for _, c in ipairs(sconns) do pcall(function() c:Disconnect() end) end
        table.clear(sconns)
        if not r then return end
        for _, d in ipairs(r:GetDescendants()) do hookSound(d) end
        sconns[#sconns + 1] = r.DescendantAdded:Connect(function(d) task.defer(hookSound, d) end)
    end

    local function bindChar(ch)
        if not ch then return end
        task.spawn(function()
            local r = ch:FindFirstChild("HumanoidRootPart") or ch:WaitForChild("HumanoidRootPart", 10)
            if r and ch == lp.Character then hookRoot(r) end
        end)
    end
    bindChar(lp.Character)
    lp.CharacterAdded:Connect(bindChar)

    -- deteksi dash musuh (diri sendiri diabaikan)
    local hooks = {}
    local function hook(c)
        if hooks[c] then return end
        local h = c:FindFirstChildOfClass("Humanoid") or c:WaitForChild("Humanoid", 5)
        local a = h and (h:FindFirstChildOfClass("Animator") or h:WaitForChild("Animator", 5))
        if not a or not c.Parent then return end
        hooks[c] = a.AnimationPlayed:Connect(function(t)
            if not (DP.enabled or DP.attackPred) or isMine(c) then return end
            local an = t.Animation
            if not an then return end
            local nid = norm(an.AnimationId)
            local info = dashIds[nid]
            if info then
                if not SUPPORT[info.kind] then return end
                local th = hrp(c)
                if not th then return end
                if info.kind == "chase" then flipCancel(c) end
                onEnemyDash(c, info.kind, dirFor(th, info), false, t)
                if info.kind == "chase" and ATTACK_CHASE then fireAttackPred(c, t, true) end
            elseif DP.attackPred and attackIds[nid] then
                markAttack(c, t)
                -- M1 muncul kapan aja selama animasi Dash masih main (awal, tengah, akhir)
                if dashing(c) then fireAttackPred(c, t, false) end
            end
        end)
    end
    for _, c in ipairs(chars:GetChildren()) do task.spawn(hook, c) end
    chars.ChildAdded:Connect(function(c) task.defer(hook, c) end)
    chars.ChildRemoved:Connect(function(c)
        if hooks[c] then hooks[c]:Disconnect(); hooks[c] = nil end
    end)

    local function idleCleanup()
        if DP.enabled or DP.attackPred then return end
        release()
        dropBlock()
        table.clear(dash)
    end
    function DP.setEnabled(v)
        DP.enabled = v and true or false
        idleCleanup()
    end
    function DP.setAttackPred(v)
        DP.attackPred = v and true or false
        idleCleanup()
    end
    function DP.setMethod(m)
        if m ~= "Body" and m ~= "Camera" then return end
        release()
        DP.method = m
    end
    function DP.setTargetBy(m)
        if m ~= "Normal" and m ~= "Lock on" then return end
        DP.targetBy = m
    end
    function DP.setBlock(v)
        DP.block = v and true or false
        if not DP.block then dropBlock() end
    end
    function DP.dashInfo(nid) return dashIds[nid] end
    function DP.ping() return pingS end
    function DP.setPunish(v)
        DP.punishBase = v and true or false
        DP.punish = DP.punishBase or DP.punishSG == true
    end
    function DP.setPunishSG(v)
        DP.punishSG = v and true or false
        DP.punish = DP.punishSG or DP.punishBase == true   -- Serious Gut = Auto Punish + loop Block
        if not DP.punishSG then sgDisarm() end
    end
    end)
    ModsPending = ModsPending - 1
    if not ok then warn("[Hub] modul error: " .. tostring(err)) end
end)

------------------------------------------------------------------------
-- BLOCK BREAK (semua fitur: auto, M1, no stick, targeting, arc, curve, positioning, values)
------------------------------------------------------------------------
BBX = { facing = false }
ModsPending = ModsPending + 1
task.spawn(function()
    local ok, err = pcall(function()
    local lp = LocalPlayer
    local floor, clamp, max, min = math.floor, math.clamp, math.max, math.min
    local chars = workspace:WaitForChild("Characters")
    local animfld = ReplicatedStorage:WaitForChild("Animations")
    local movefld = animfld:WaitForChild("Misc"):WaitForChild("Movement")
    local dashRem = KN.remote("MovementService", "Dash")
    local DebrisSvc = game:GetService("Debris")

    local S = {
        auto=false, m1=false, nostick=false,
        onlyLocked=false, onlySel=false, lock=true, punish=true, punishSide=true, sideTol=35, target="None",
        custom=false, curve=false, curveType="Ease-Out", cycle=false, curveDash=false,
        lockArc=false, backflip=false, backPred=false, arcOver=false,
        dist=30, cd=1, autoDelay=0, m1Delay=0, punishT=0.12,
        backStr=1, height=12, radius=5, dur=0.4, maxSpd=120, mult=1.5, corr=150,
        curvePow=3, curveFloor=0.08,
        breakKey="None", showBtn=false,
        trigger="Sound", soundWindow=0.8, debugSound=false,
    }
    BBX.S = S
    local DEF = { height=12, radius=5, dur=0.4, maxSpd=120, mult=1.5, corr=150, curvePow=3, curveFloor=0.08, curveType="Ease-Out" }
    -- nilai arc cuma kepakai kalau "Customize Arc" nyala
    local function A(k)
        if S.custom then return S[k] end
        return DEF[k]
    end

    local function norm(id) return tostring(id):match("%d+") or tostring(id) end
    local function hrp(c) return c and c:FindFirstChild("HumanoidRootPart") end
    local function flat(v) return Vector3.new(v.X, 0, v.Z) end
    local function alive(c)
        local h = c and c:FindFirstChildOfClass("Humanoid")
        return h and h.Health > 0
    end

    local movectrl
    pcall(function()
        local m = require(lp.PlayerScripts.Controllers.Character.MovementController)
        if type(m) == "table" and m.Dash then movectrl = m end
    end)

    -- animasi block musuh
    local blkids, nanids = {}, {}
    task.spawn(function()
        local misc = animfld:FindFirstChild("Misc")
        local blk = misc and misc:FindFirstChild("Block")
        if not blk then return end
        for _, a in ipairs(blk:GetDescendants()) do
            if a:IsA("Animation") then
                local id = norm(a.AnimationId)
                blkids[id] = true
                if a.Name:lower() == "nanami2" then nanids[id] = true end
            end
        end
    end)

    local function isblk(t, exn)
        if not (t and t.Parent) then return false end
        local h = t:FindFirstChildOfClass("Humanoid")
        local an = h and h:FindFirstChildOfClass("Animator")
        if not an then return false end
        local ok, trks = pcall(an.GetPlayingAnimationTracks, an)
        if not (ok and trks) then return false end
        for _, tr in ipairs(trks) do
            local a = tr.Animation
            if a then
                local id = norm(a.AnimationId)
                if blkids[id] and not (exn and nanids[id]) then return true end
            end
        end
        return false
    end

    local function closest(maxd)
        local me = hrp(lp.Character)
        if not me then return nil end
        local best, bd = nil, maxd * maxd
        for _, c in ipairs(chars:GetChildren()) do
            if c ~= lp.Character and alive(c) then
                local h = hrp(c)
                if h then
                    local d = (me.Position - h.Position).Magnitude ^ 2
                    if d < bd then best, bd = c, d end
                end
            end
        end
        return best
    end

    local function stunned(ch)
        if (ch:GetAttribute("Ragdoll") or 0) > 0 then return true end
        local inf = ch:FindFirstChild("Info")
        if not inf then return false end
        if inf:FindFirstChild("Stun") or inf:FindFirstChild("Knockback") or inf:FindFirstChild("NoDash") then return true end
        local sk = inf:FindFirstChild("InSkill")
        return sk ~= nil and sk.Value == false
    end

    local function pick(exn, maxd)
        local t = lockOnEnabled and lockedTarget or nil
        if t and t.Parent and isblk(t, exn) then return t end
        if S.onlyLocked then return nil end
        if S.onlySel then
            if S.target == "None" then return nil end
            for _, c in ipairs(chars:GetChildren()) do
                if c.Name == S.target and isblk(c, exn) then return c end
            end
            return nil
        end
        local c = closest(maxd)
        if c and isblk(c, exn) then return c end
        return nil
    end

    -- Lock While Dashing: KARAKTER yang menghadap target selama dash (kamera nggak disentuh)
    local lkConn, lkRot = nil, false
    local function dolock(tgt)
        if not S.lock then return end
        BBX.facing = true
        local hum = lp.Character and lp.Character:FindFirstChildOfClass("Humanoid")
        if hum and hum.AutoRotate then
            hum.AutoRotate = false
            lkRot = true
        end
        if lkConn then lkConn:Disconnect() end
        lkConn = RunService.Heartbeat:Connect(function()
            local h, th = hrp(lp.Character), tgt and tgt.Parent and hrp(tgt)
            if not (h and th) then return end
            local f = flat(th.Position - h.Position)
            if f.Magnitude > 0.01 then h.CFrame = CFrame.new(h.Position, h.Position + f) end
        end)
    end
    local function undolock()
        if lkConn then lkConn:Disconnect(); lkConn = nil end
        BBX.facing = false
        if lkRot then
            lkRot = false
            local hum = lp.Character and lp.Character:FindFirstChildOfClass("Humanoid")
            if hum and not isTurning then hum.AutoRotate = true end
        end
    end

    -- karakter lagi di samping (kiri/kanan) musuh?
    local function atSide(h, th)
        local d = flat(h.Position - th.Position)
        local l = flat(th.CFrame.LookVector)
        if d.Magnitude < 0.5 or l.Magnitude < 0.01 then return false end
        return math.abs(l.Unit:Dot(d.Unit)) <= math.sin(math.rad(S.sideTol))
    end

    ---------------- arc dash ----------------
    local hitidx = 0
    local function ease(t)
        if not S.curve then return 1 end
        local mode = A("curveType")
        if S.cycle then mode = ({ "Ease-In", "Ease-Out", "Ease-In-Out" })[hitidx % 3 + 1] end
        local fl = A("curveFloor")
        local e = max(A("curvePow") - 1, 0.01)
        if mode == "Linear" then return 1 end
        if mode == "Ease-In" then return max(t ^ e, fl) end
        if mode == "Ease-In-Out" then
            if t < 0.5 then return max((2 * t) ^ e, fl) end
            return max((2 - 2 * t) ^ e, fl)
        end
        return max((1 - t) ^ e, fl)
    end
    local function dmmult()
        if S.curve and S.curveDash then return ease(0) end
        return 1
    end

    local function getdir(tgt)
        if S.backflip then return "Back" end
        local h, th = hrp(lp.Character), hrp(tgt)
        if not (h and th) then return "Right" end
        local lkv = flat(th.CFrame.LookVector)
        if lkv.Magnitude < 0.01 then return "Right" end
        local back = th.Position - lkv.Unit * A("radius")
        local toback = flat(back - h.Position)
        if toback.Magnitude < 0.01 then return "Right" end
        local rv = flat(h.CFrame.RightVector)
        if rv.Magnitude < 0.01 then return "Right" end
        return toback.Unit:Dot(rv.Unit) >= 0 and "Right" or "Left"
    end

    local function backpos(tgt)
        local th = hrp(tgt)
        if not th then return nil end
        local pos = th.Position
        local l = flat(th.CFrame.LookVector)
        if l.Magnitude < 0.01 then return nil end
        l = l.Unit
        if S.backPred then
            local str = S.backStr
            local t = DP.latency(str)
            local p = DP.predictPlain(tgt, t)
            if p then pos = pos:Lerp(p, clamp(str, 0, 2)) end
            local pl = DP.predlook(tgt, t)
            if pl then l = pl end
        end
        return pos - l * A("radius"), l, pos
    end

    local function calcdm(tgt)
        local h, th = hrp(lp.Character), hrp(tgt)
        if not (h and th) then return 1 end
        if S.arcOver then return 0.15 * dmmult() end
        local _, l = backpos(tgt)
        if not l then return 1 end
        local tr = A("radius")
        local d = flat(h.Position - th.Position)
        local sr = max(d.Magnitude, 0.01)
        local sa = math.atan2(d.X, d.Z)
        local ta = math.atan2(-l.X, -l.Z)
        local da = (ta - sa + math.pi) % (2 * math.pi) - math.pi
        local arc = math.abs(da) * (sr + tr) * 0.5
        local rad = math.abs(sr - tr)
        local total = math.sqrt(arc * arc + rad * rad)
        return clamp(total / 20 * 1.15, 0.15, A("mult")) * dmmult()
    end

    local function setdm(ch, m)
        local info = ch:FindFirstChild("Info")
        if not info then return end
        local dm = info:FindFirstChild("DashMultiplier")
        local had, old = dm ~= nil, dm and dm.Value
        if not dm then
            dm = Instance.new("NumberValue")
            dm.Name = "DashMultiplier"
            dm.Parent = info
        end
        dm.Value = m
        task.delay(0.42, function()
            if not dm.Parent then return end
            if had then dm.Value = old or 1 else dm:Destroy() end
        end)
    end

    local dirs = {
        Left = Vector3.new(-1, 0, 0), Right = Vector3.new(1, 0, 0),
        Front = Vector3.new(0, 0, -1), Back = Vector3.new(0, 0, 1),
    }
    local function localDash(ch, dir, dm)
        if movectrl and pcall(movectrl.Dash, movectrl, lp, ch, dir) then return end
        local torso, h = ch:FindFirstChild("Torso"), hrp(ch)
        if not (torso and h) then return end
        for _, i in ipairs(torso:GetChildren()) do
            if i.Name == "MovementForce" then i:Destroy() end
        end
        local hum = ch:FindFirstChildOfClass("Humanoid")
        local an = movefld:FindFirstChild("Dash" .. dir)
        if hum and an then
            pcall(function()
                local tr = hum:LoadAnimation(an)
                tr.Priority = Enum.AnimationPriority.Movement
                tr:Play(nil, nil, 1.8)
            end)
        end
        local bv = Instance.new("BodyVelocity")
        bv.MaxForce = Vector3.new(40000, 0, 40000)
        bv.P = 400000
        bv.Name = "MovementForce"
        bv.Velocity = h.CFrame:VectorToWorldSpace(dirs[dir] or dirs.Right) * (200 * dm)
        bv.Parent = torso
        DebrisSvc:AddItem(bv, 0.4)
    end

    local rtok = 0
    local function redirect(tgt)
        rtok = rtok + 1
        local tok = rtok
        task.spawn(function()
            local ch = lp.Character
            local torso = ch and ch:FindFirstChild("Torso")
            local h = hrp(ch)
            local th = hrp(tgt)
            if not (torso and h and th) then return end
            local bv, w = nil, 0
            repeat
                bv = torso:FindFirstChild("MovementForce")
                if bv then break end
                w = w + task.wait()
            until w >= 0.08
            if not (bv and bv:IsA("BodyVelocity")) or rtok ~= tok then return end
            local over = S.arcOver
            local hgt = A("height")
            local sp = h.Position
            local ogmf = bv.MaxForce
            bv.MaxForce = Vector3.new(math.huge, over and math.huge or ogmf.Y, math.huge)
            local nv = bv:FindFirstChildWhichIsA("NumberValue")
            if nv then pcall(nv.Destroy, nv) end
            bv.Velocity = Vector3.zero
            if over then h.AssemblyLinearVelocity = Vector3.zero end
            local tr = A("radius")
            local ec = th.Position
            local d0 = flat(h.Position - ec)
            local sr = max(d0.Magnitude, 3)
            local sa = math.atan2(d0.X, d0.Z)
            local _, l0 = backpos(tgt)
            if not l0 then bv.MaxForce = ogmf return end
            local ta = math.atan2(-l0.X, -l0.Z)
            local da0 = (ta - sa + math.pi) % (2 * math.pi) - math.pi
            local sweep = da0 >= 0 and 1 or -1
            local totalT = A("dur")
            local lockp = S.lockArc
            local fixc = lockp and (th.Position + flat(th.AssemblyLinearVelocity) * (totalT * 0.4)) or nil
            local arcl = over and (flat(sp - (ec - l0 * tr)).Magnitude + hgt * 2) or math.abs(da0) * max(sr, tr)
            local maxspd = clamp(arcl / totalT * 2.5, 20, A("maxSpd"))
            local t0 = os.clock()
            local conn, nvconn
            nvconn = bv.ChildAdded:Connect(function(c)
                if c:IsA("NumberValue") then pcall(c.Destroy, c) end
            end)
            conn = RunService.Stepped:Connect(function()
                if rtok ~= tok or not bv.Parent or not th.Parent then return end
                local el = os.clock() - t0
                local t = clamp(el / totalT, 0, 1)
                local cda = da0
                if not (lockp or over) then
                    local lc = flat(th.CFrame.LookVector)
                    if lc.Magnitude > 0.01 then
                        lc = lc.Unit
                        local ca = math.atan2(-lc.X, -lc.Z)
                        cda = (ca - sa + math.pi) % (2 * math.pi) - math.pi
                        if cda * sweep < 0 then cda = cda + sweep * 2 * math.pi end
                    end
                end
                local st = 1 - (1 - t) ^ 3
                local fec = fixc or (th.Position + flat(th.AssemblyLinearVelocity) * (max(totalT - el, 0.01) * 0.4))
                local arcpos
                if over then
                    local lo = l0
                    if not lockp then
                        local lc = flat(th.CFrame.LookVector)
                        if lc.Magnitude > 0.01 then lo = lc.Unit end
                    end
                    local bp = fec - lo * tr
                    arcpos = Vector3.new(sp.X + (bp.X - sp.X) * st, sp.Y + hgt * math.sin(math.pi * t), sp.Z + (bp.Z - sp.Z) * st)
                else
                    local ang = sa + cda * st
                    local r = max(sr + (tr - sr) * st, tr)
                    arcpos = Vector3.new(fec.X, h.Position.Y, fec.Z) + Vector3.new(math.sin(ang), 0, math.cos(ang)) * r
                end
                local toarc = arcpos - h.Position
                local dist = toarc.Magnitude
                if dist < 0.2 and st > 0.9 then bv.Velocity = Vector3.zero return end
                if dist < 0.01 then return end
                local sm = ease(t)
                local vel = toarc * (20 * sm)
                bv.Velocity = vel.Unit * min(vel.Magnitude, maxspd * sm)
            end)
            task.delay(totalT + 0.03, function()
                if conn then conn:Disconnect(); conn = nil end
                if nvconn then nvconn:Disconnect(); nvconn = nil end
                if bv and bv.Parent then bv.MaxForce = ogmf end
                if rtok ~= tok then return end
                local h2, t2 = hrp(lp.Character), hrp(tgt)
                if not (h2 and t2) then return end
                local want = fixc and (fixc - l0 * tr) or nil
                if not want then
                    local _, l2 = backpos(tgt)
                    if not l2 then return end
                    want = t2.Position - l2 * tr
                end
                local cd = flat(want - h2.Position)
                local m = cd.Magnitude
                if m > 0.3 and m <= 12 then
                    local cbv = Instance.new("BodyVelocity")
                    cbv.Name = "DFCorr"
                    cbv.MaxForce = Vector3.new(80000, 0, 80000)
                    cbv.P = 80000
                    cbv.Velocity = cd.Unit * min(m / 0.12, A("corr"))
                    cbv.Parent = h2
                    DebrisSvc:AddItem(cbv, 0.12)
                end
                local look = flat(t2.Position - h2.Position)
                if look.Magnitude > 0.01 then
                    h2.CFrame = CFrame.new(h2.Position, h2.Position + look)
                end
            end)
        end)
    end

    local function arcdash(tgt)
        local ch = lp.Character
        local h, th = hrp(ch), tgt and hrp(tgt)
        if not (h and th) then return false end
        local dir = getdir(tgt)
        local dm = calcdm(tgt)
        setdm(ch, dm)
        dashRem:FireServer(dir)
        localDash(ch, dir, dm)
        if not S.nostick then redirect(tgt) end
        return true
    end

    ---------------- fire / auto / M1 ----------------
    local on, active, last, poll, pending = false, false, 0, 0, false
    local conns = {}

    function BBX.fire(tgt, force, exn, viaSound)
        if (not on and not force) or active then return false end
        local now = os.clock()
        if now - last < S.cd then return false end
        local maxd = S.dist
        tgt = tgt or pick(exn, maxd)
        if not (tgt and (viaSound or isblk(tgt, exn))) then return false end
        local ch = lp.Character
        if not ch or stunned(ch) then return false end
        local h, th = hrp(ch), hrp(tgt)
        if not (h and th) then return false end
        if (h.Position - th.Position).Magnitude > maxd then return false end
        active, last = true, now
        hitidx = hitidx + 1
        dolock(tgt)
        if not arcdash(tgt) then
            active = false
            undolock()
            return false
        end
        if S.punish then
            local fired = false
            local function punish()
                if fired then return end
                fired = true
                if tgt.Parent then DP.attackNow(maxd) end
            end
            if S.punishSide then
                -- fire M1 begitu karakter ada di kiri/kanan musuh (batas waktu = durasi arc)
                local t0 = os.clock()
                local conn
                conn = RunService.Heartbeat:Connect(function()
                    local el = os.clock() - t0
                    local h, th = hrp(lp.Character), tgt.Parent and hrp(tgt)
                    if fired then conn:Disconnect() return end
                    if not (h and th) or el > A("dur") + 0.25 then
                        conn:Disconnect()
                        punish()
                        return
                    end
                    if el >= S.punishT and atSide(h, th) then
                        conn:Disconnect()
                        punish()
                    end
                end)
            else
                task.delay(S.punishT, punish)
            end
        end
        task.delay(0.5, function()
            active = false
            undolock()
        end)
        return true
    end

    local function delayed(sec, exn, tgt, viaSound)
        if sec > 0 then
            pending = true
            task.delay(sec, function()
                pending = false
                BBX.fire(tgt, false, exn, viaSound)
            end)
        else
            BBX.fire(tgt, false, exn, viaSound)
        end
    end

    local function stop()
        on, active, pending = false, false, false
        for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
        table.clear(conns)
        undolock()
    end

    local function start()
        if on then return end
        on = true
        conns[#conns + 1] = RunService.Heartbeat:Connect(function()
            if not S.auto or S.trigger == "Sound" or active or pending then return end
            local now = os.clock()
            if now < poll then return end
            poll = now + 0.15
            if not pick(true, S.dist) then return end
            delayed(S.autoDelay, true)
        end)
        conns[#conns + 1] = UserInputService.InputBegan:Connect(function(i, gp)
            if gp or not S.m1 or active or pending then return end
            local u = i.UserInputType
            if u ~= Enum.UserInputType.MouseButton1 and u ~= Enum.UserInputType.Touch then return end
            delayed(S.m1Delay, false)
        end)
    end

    ---------------- trigger lewat SOUND block (pukulan kita ketangkis) ----------------
    local ownAtkT = 0
    local exclude = {}   -- id animasi yang BUKAN serangan kita (dash, block, kena hit)
    task.spawn(function()
        for _, a in ipairs(movefld:GetChildren()) do
            if a:IsA("Animation") then exclude[norm(a.AnimationId)] = true end
        end
        local misc = animfld:FindFirstChild("Misc")
        for _, name in ipairs({ "Hits", "Block" }) do
            local f = misc and misc:FindFirstChild(name)
            if f then
                for _, a in ipairs(f:GetDescendants()) do
                    if a:IsA("Animation") then exclude[norm(a.AnimationId)] = true end
                end
            end
        end
    end)

    -- catat kapan terakhir kita nyerang (animasi Action ke atas)
    local ownConn
    local function hookOwn()
        if ownConn then ownConn:Disconnect(); ownConn = nil end
        local ch = lp.Character
        local hum = ch and ch:FindFirstChildOfClass("Humanoid")
        local an = hum and (hum:FindFirstChildOfClass("Animator") or hum:WaitForChild("Animator", 5))
        if not an then return end
        ownConn = an.AnimationPlayed:Connect(function(tr)
            local a = tr.Animation
            if not a or exclude[norm(a.AnimationId)] then return end
            if tr.Priority.Value >= Enum.AnimationPriority.Action.Value then ownAtkT = os.clock() end
        end)
    end

    local function onEnemyBlockSound(c)
        if not (S.auto and on) or active or pending then return end
        if os.clock() - ownAtkT > S.soundWindow then return end   -- bukan dari serangan kita
        if not alive(c) then return end
        local h, th = hrp(lp.Character), hrp(c)
        if not (h and th) or (h.Position - th.Position).Magnitude > S.dist then return end
        local lt = lockOnEnabled and lockedTarget or nil
        if S.onlyLocked and c ~= lt then return end
        if S.onlySel and c.Name ~= S.target then return end
        delayed(S.autoDelay, true, c, true)
    end

    local esnd, sconn = {}, {}
    local function unhookEnemy(c)
        local list = esnd[c]
        if list then
            for _, x in ipairs(list) do pcall(function() x:Disconnect() end) end
            esnd[c] = nil
        end
    end
    local function hookEnemy(c)
        if esnd[c] or c == lp.Character or Players:GetPlayerFromCharacter(c) == lp then return end
        local list = {}
        esnd[c] = list
        local r = c:FindFirstChild("HumanoidRootPart") or c:WaitForChild("HumanoidRootPart", 5)
        if esnd[c] ~= list or not r then return end
        local function hs(snd)
            if not snd:IsA("Sound") then return end
            local function check()
                if not snd.Parent or not snd.Playing then return end
                if S.debugSound then print("[BB enemy sound]", c.Name, snd.Name, snd.SoundId) end
                local ids = DP.blockSounds
                if ids and ids[norm(snd.SoundId)] then onEnemyBlockSound(c) end
            end
            list[#list + 1] = snd:GetPropertyChangedSignal("Playing"):Connect(check)
            list[#list + 1] = snd:GetPropertyChangedSignal("SoundId"):Connect(check)
            check()
        end
        for _, d in ipairs(r:GetDescendants()) do hs(d) end
        list[#list + 1] = r.DescendantAdded:Connect(function(d) task.defer(hs, d) end)
    end

    local function soundSync()
        for _, x in ipairs(sconn) do pcall(function() x:Disconnect() end) end
        table.clear(sconn)
        for c in pairs(esnd) do unhookEnemy(c) end
        if ownConn then ownConn:Disconnect(); ownConn = nil end
        if not ((S.auto or S.debugSound) and S.trigger ~= "Animation") then return end
        hookOwn()
        sconn[#sconn + 1] = lp.CharacterAdded:Connect(function()
            task.wait(0.5)
            hookOwn()
        end)
        for _, c in ipairs(chars:GetChildren()) do task.spawn(hookEnemy, c) end
        sconn[#sconn + 1] = chars.ChildAdded:Connect(function(c) task.defer(hookEnemy, c) end)
        sconn[#sconn + 1] = chars.ChildRemoved:Connect(unhookEnemy)
    end

    function BBX.sync()
        if S.auto or S.m1 then start() elseif on then stop() end
        soundSync()
        -- Predict Back butuh tracker kecepatan musuh dari modul Dash Pred
        DP.forceTrack = S.backPred and true or false
    end

    -- Break Key (PC)
    UserInputService.InputBegan:Connect(function(i, gp)
        if gp or S.breakKey == "None" then return end
        if i.UserInputType == Enum.UserInputType.Keyboard and i.KeyCode.Name == S.breakKey then
            BBX.fire(nil, true)
        end
    end)

    -- tombol layar (HP): Block Break. Drag/undrag ikut toggle "Unlock Buttons" di page Add
    local bgui, bbtn
    local function btnSet(v)
        S.showBtn = v and true or false
        if not S.showBtn then
            if bgui then bgui:Destroy(); bgui, bbtn = nil, nil end
            return
        end
        if bgui then return end
        bgui = Instance.new("ScreenGui")
        bgui.Name = "BB_Button"; bgui.DisplayOrder = 997
        bgui.ResetOnSpawn = false; bgui.IgnoreGuiInset = true
        pcall(function() bgui.Parent = (gethui and gethui()) or PlayerGui end)
        if not bgui.Parent then bgui.Parent = PlayerGui end
        bbtn = Instance.new("TextButton")
        bbtn.AutoButtonColor = false
        bbtn.Size = UDim2.fromOffset(64, 64)
        bbtn.Position = UDim2.new(0.82, 0, 0.45, 0)
        bbtn.BackgroundColor3 = Color3.fromRGB(150, 40, 40)
        bbtn.BackgroundTransparency = 0.15
        bbtn.TextColor3 = Color3.new(1, 1, 1)
        bbtn.Font = Enum.Font.GothamBold
        bbtn.TextSize = 12; bbtn.TextWrapped = true
        bbtn.Text = "Block\nBreak"
        bbtn.Parent = bgui
        Instance.new("UICorner", bbtn).CornerRadius = UDim.new(1, 0)
        makeDraggable(bbtn, function() BBX.fire(nil, true) end)
    end

    ---------------- UI ----------------
    local controls = {}
    BBX.controls = controls
    local function head(title)
        pcall(function() TabBB:Paragraph({ Title = title, Content = "" }) end)
    end
    local function tog(key, title, cb)
        local ok, ctl = pcall(function()
            return TabBB:Toggle({ Title = title, Value = S[key], Callback = function(v)
                S[key] = v
                if cb then cb(v) end
            end })
        end)
        if ok then controls[key] = ctl end
    end
    local function sld(key, title, lo, hi, step)
        local ok, ctl = pcall(function()
            return TabBB:Slider({ Title = title, Step = step,
                Value = { Min = lo, Max = hi, Default = S[key] },
                Callback = function(v)
                    S[key] = tonumber(v) or S[key]
                    if key == "backStr" then BBX.sync() end
                end })
        end)
        if ok then controls[key] = ctl end
    end
    local function ddn(key, title, values, cb)
        local ok, ctl = pcall(function()
            return TabBB:Dropdown({ Title = title, Values = values, Value = S[key],
                Callback = function(v)
                    S[key] = v
                    if cb then cb(v) end
                end })
        end)
        if ok then controls[key] = ctl end
    end

    head("Block Break")
    tog("auto", "Auto Block Break", function() BBX.sync() end)
    ddn("trigger", "Trigger Mode", { "Animation", "Sound", "Both" }, function() BBX.sync() end)
    sld("soundWindow", "Sound Window", 0.2, 2, 0.05)
    tog("debugSound", "Debug Enemy Sounds", function() BBX.sync() end)
    tog("m1", "M1 Block Break", function() BBX.sync() end)
    tog("nostick", "No Stick")
    pcall(function() TabBB:Button({ Title = "Block Break", Callback = function() BBX.fire(nil, true) end }) end)
    ddn("breakKey", "Break Key", { "None", "Q", "E", "R", "F", "X", "Z", "C", "V", "G", "H" })
    tog("showBtn", "Show Block Break Button", btnSet)

    head("Targeting")
    tog("onlyLocked", "Only Locked Target")
    tog("onlySel", "Only Selected Target")
    tog("lock", "Lock While Dashing (Karakter)")
    tog("punish", "Punish After Dash")
    tog("punishSide", "Punish Pas Di Samping (Kiri/Kanan)")
    sld("sideTol", "Side Angle Tolerance", 10, 60, 1)
    local function names()
        local list = { "None" }
        for _, c in ipairs(chars:GetChildren()) do
            if c ~= lp.Character then list[#list + 1] = c.Name end
        end
        return list
    end
    ddn("target", "Target", names())
    pcall(function()
        TabBB:Button({ Title = "Refresh Targets", Callback = function()
            local ctl = controls.target
            if ctl then
                pcall(function() ctl:Refresh(names()) end)
            end
        end })
    end)

    head("Arc")
    tog("custom", "Customize Arc")
    tog("curve", "Curve")
    ddn("curveType", "Curve Type", { "Linear", "Ease-In", "Ease-Out", "Ease-In-Out" })
    tog("cycle", "Cycle Curve")
    tog("curveDash", "Curve Affects Dash")

    head("Positioning")
    tog("lockArc", "Lock Arc Point")
    tog("backflip", "Backflip")
    tog("backPred", "Predict Back", function() BBX.sync() end)
    tog("arcOver", "Arc Over Target")

    head("Block Break Values")
    sld("dist", "Range", 5, 60, 1)
    sld("cd", "Cooldown", 0.5, 3, 0.01)
    sld("autoDelay", "Auto Delay", 0, 1, 0.01)
    sld("m1Delay", "M1 Delay", 0, 1, 0.01)
    sld("punishT", "Punish Timing", 0.01, 1, 0.01)
    sld("backStr", "Back Pred Strength", 0, 2, 0.01)
    sld("height", "Arc Height", 4, 30, 0.5)
    sld("radius", "Arc Radius", 2, 15, 0.1)
    sld("dur", "Arc Duration", 0.15, 1, 0.01)
    sld("maxSpd", "Max Speed", 40, 250, 1)
    sld("mult", "Dash Mult Cap", 0.5, 3, 0.01)
    sld("corr", "Correction Speed", 50, 300, 1)
    sld("curvePow", "Curve Power", 1, 8, 0.1)
    sld("curveFloor", "Curve Floor", 0.01, 0.5, 0.01)

    ---------------- config ----------------
    function BBX.collect()
        local out = {}
        for k, v in pairs(S) do out[k] = v end
        return out
    end
    function BBX.apply(t)
        if type(t) ~= "table" then return end
        for k, v in pairs(t) do
            if S[k] ~= nil and type(S[k]) == type(v) then
                S[k] = v
                local ctl = controls[k]
                if ctl then
                    pcall(function() ctl:Set(v) end)
                    if type(v) == "string" then pcall(function() ctl:Select(v) end) end
                end
            end
        end
        btnSet(S.showBtn)
        BBX.sync()
    end
    end)
    ModsPending = ModsPending - 1
    if not ok then warn("[Hub] modul error: " .. tostring(err)) end
end)

------------------------------------------------------------------------
-- AUTO BLOCK (lengkap) + AUTO COUNTER + PUNISH + AUTO COMBO
------------------------------------------------------------------------
AB = { S = {}, C = {} }
ModsPending = ModsPending + 1
task.spawn(function()
    local ok, err = pcall(function()
    local lp = LocalPlayer
    local floor, clamp, max, min = math.floor, math.clamp, math.max, math.min
    local chars = workspace:WaitForChild("Characters")
    local animfld = ReplicatedStorage:WaitForChild("Animations")
    local hitsfld = animfld:WaitForChild("Misc"):WaitForChild("Hits")
    local Svc = KN.services
    local blockOn, blockOff = KN.remote("BlockService", "Activated"), KN.remote("BlockService", "Deactivated")

    -- keyword buat nentuin kategori "Projectile" (edit sesuai game)
    local PROJ_KW = { "projectile", "throw", "shoot", "shot", "arrow", "beam", "bullet", "ball", "orb", "bolt",
        "spit", "blast", "cannon", "laser", "missile", "pebble", "shard", "fireball", "wave", "bomb", "kunai" }

    local S = {
        en=false, onlyLocked=false, onlyAngle=false, showAngle=false, onlySel=false, target="None",
        cats={ Melee=true, Projectile=true, Skill=true },
        range=20, angle=90,
        holdM1=false, dashPunish=false, m1catch=false,
        punishRange=8, hitCount=1, holdTimeout=2, dashPunishT=0.05, m1catchRange=30,
        counter=false, ctFront=false, ctRange=25,
    }
    AB.S = S

    local C = {
        hk4=false, hkb=false, gojo3=false, gojo4=false, gojoAirMin=7, gojoAirBand=3,
        megToad=false, megBird=false, megRabbit=false, megRabbitRange=10,
        hig4=false, hig4Delay=0.8, hig42=false, hig42Delay=0.8,
        ryu1=false, todoR=false, todoRHit=false,
        ygr=false, ygr2=false, yrr=false, ymb=false, ygs=false,
        dodge=false, dodgeDist=20, dodgeHold=0.4, roll=false,
    }
    AB.C = C

    local function norm(id) return tostring(id):match("%d+") or tostring(id) end
    local function hrp(c) return c and c:FindFirstChild("HumanoidRootPart") end
    local function flat(v) return Vector3.new(v.X, 0, v.Z) end
    local function d2(a, b) local d = a - b return d.X * d.X + d.Y * d.Y + d.Z * d.Z end
    local function alive(c)
        local h = c and c:FindFirstChildOfClass("Humanoid")
        return h and h.Health > 0
    end
    local function lhrp() return hrp(lp.Character) end
    local function isMine(c) return c == lp.Character or Players:GetPlayerFromCharacter(c) == lp end
    local function lockTgt()
        if lockOnEnabled and lockedTarget and lockedTarget.Parent and alive(lockedTarget) then return lockedTarget end
        return nil
    end
    local function closestEnemy(maxd)
        local me = lhrp()
        if not me then return nil end
        local best, bd = nil, maxd * maxd
        for _, c in ipairs(chars:GetChildren()) do
            if not isMine(c) and alive(c) then
                local h = hrp(c)
                if h then
                    local d = d2(me.Position, h.Position)
                    if d < bd then best, bd = c, d end
                end
            end
        end
        return best
    end
    local function firesvc(name, remote, ...)
        local s = Svc:FindFirstChild(name)
        local re = s and s:FindFirstChild("RE")
        local rem = re and re:FindFirstChild(remote)
        if not rem then return false end
        rem:FireServer(...)
        return true
    end
    local function myTool(name)
        local ch = lp.Character
        local ms = ch and ch:FindFirstChild("Moveset")
        return ms and ms:FindFirstChild(name)
    end

    ---------------- data animasi ----------------
    local function enemy(studs, delay, closedelay, outdelay)
        local n = tonumber(studs) or 0
        local d, cd, od
        if type(delay) == "table" then
            d, cd, od = tonumber(delay.enter or delay.delay) or 0, tonumber(delay.close), tonumber(delay.out)
        else
            d, cd, od = tonumber(delay) or 0, tonumber(closedelay), tonumber(outdelay)
        end
        return { mode = "enemy", r2 = n * n, d = d, cd = cd or d, od = od }
    end

    local overrides = {
        ["@chase"] = { counter = true, range = 50, ctrange = 35 },
        ["@down"] = { counter = true },

        ["Mahito.Variants.Armor.Melee1"] = { block = true },
        ["Mahito.Variants.Armor.Melee2"] = { block = true },
        ["Mahito.Variants.Armor.Melee3"] = { block = true },
        ["Mahito.Variants.Armor.Melee4"] = { block = true },
        ["Mahito.Variants.ChaseArmor"] = { block = true, multi = true, range = 20, punish = false },
        ["Mahito.Variants.MeleeSword.Melee1"] = { block = true },
        ["Mahito.Variants.MeleeSword.Melee2"] = { block = true },
        ["Mahito.Variants.MeleeSword.Melee3"] = { block = true },
        ["Mahito.Variants.MeleeSword.Melee4"] = { block = true },
        ["Mahito.Variants.ChaseSword"] = { block = true, range = 65, punish = false },
        ["Mahito.Variants.MeleeClub.Melee1"] = { block = true },
        ["Mahito.Variants.MeleeClub.Melee2"] = { block = true },
        ["Mahito.Variants.MeleeClub.Melee3"] = { block = false, counter = true },
        ["Mahito.Variants.MeleeClub.Melee4"] = { block = false, counter = true },
        ["Mahito.Variants.ChaseClub"] = { block = false, counter = true, ctrange = 45, ctwait = 0.2, punish = false },
        ["Mahito.Melee.Melee1"] = { block = true },
        ["Mahito.Melee.Melee2"] = { block = true },
        ["Mahito.Melee.Melee3"] = { block = true },
        ["Mahito.Melee.Melee4"] = { block = true },
        ["@stockpile"] = { counter = true, multi = true },
        ["@soulfire"] = { block = true, counter = true, multi = true, range = 100 },
        ["@idletransfig"] = { block = false, counter = true, ctrange = 100, ctwait = enemy(25) },
        ["@spikewrath"] = { block = true, multi = true, counter = true, ctrange = 100, ctwait = enemy(55, 0.3, 0.2) },
        ["@heartpiercer"] = { counter = true, ctrange = 35, ctwait = enemy(15) },
        ["@drillsplit"] = { block = false, counter = true, ctrange = 40, ctwait = enemy(10, 0.3) },
        ["@forcegrab"] = { block = false, counter = true, ctrange = 100, ctwait = enemy(40, 0.1) },
        ["@ultimate2"] = { block = false, counter = true, ctrange = 100, ctwait = enemy(15) },
        ["@faceblitz"] = { block = false, counter = true, ctrange = 100, ctwait = enemy(55, { enter = 0.3, close = 0.2, out = 0.15 }) },
        ["@focusstrike"] = { block = true, counter = true },
        ["@crushingrushdown"] = { multi = true, block = true, counter = true, ctrange = 100 },

        ["@rapidpunches"] = { block = false, counter = true, ctrange = 20, ctwait = 0.1 },
        ["@lapseblue"] = { counter = true, ctrange = 20, ctwait = 0.1 },
        ["@reversalred"] = { counter = true, ctrange = 20, ctwait = 0.1 },

        ["@dismantle"] = { counter = true, multi = true, holdextra = 0.1 },
        ["@cleave"] = { counter = true },

        ["@reserveballs"] = { block = true, counter = true, multi = true, ctrange = 30, ctwait = 0.1, holdondoors = true, doorrange = 5, doortimeout = 6 },
        ["@luckyvolley"] = { block = false, counter = true, multi = true, range = 15 },
        ["@luckyrushdown"] = { block = false, counter = true, range = 20 },
        ["@overwhelmingluck"] = { block = false, counter = true },
        ["@energysurge"] = { block = false, counter = true, range = 20 },

        ["@rabbitescape"] = { multi = true, holdextra = 1, range = 50 },
        ["@nue"] = { block = false, counter = true, ctrange = 35 },
        ["@toad"] = { counter = true, ctrange = 75, ctwait = 0.2 },
        ["@shadowswarm"] = { block = false, counter = true, ctrange = 35, ctwait = enemy(10) },

        ["@piercingblood"] = { counter = true, ctrange = 35, ctwait = 0.25 },
        ["@redscale"] = { counter = true, ctrange = 25 },
        ["@bloodedge"] = { multi = true },
        ["@slicingexorcism"] = { block = false, counter = true, ctrange = 40, ctwait = 0.15 },

        ["@swiftkick"] = { block = true, counter = true, ctrange = 50, ctwait = enemy(55, { enter = 0.01, close = 0.2 }) },
        ["@bruteforce"] = { block = false, counter = true, ctwait = 0.15 },
        ["@pebblethrow"] = { block = true, multi = true, counter = true, ctwait = 0.15, range = 85 },
        ["@pebblethrowhit"] = { block = true, multi = true, counter = true, ctwait = 0.15, range = 85 },
        ["@elbowdrop"] = { block = false, counter = true, ctwait = 0.2 },
        ["@idoldebut"] = { block = false, counter = true, ctwait = 0.1 },
        ["@climaxjump"] = { block = false, counter = true, ctrange = 100, ctwait = enemy(30, { enter = 0, close = 0.5, out = 0.75 }) },
        ["@dreams"] = { block = false, counter = true, ctrange = 100, ctwait = enemy(20, { enter = 0, close = 0.2, out = 0.35 }) },

        ["@extendswing"] = { block = true, counter = true, multi = true, punish = true },
        ["@justiceserved"] = { block = false, counter = true, ctwait = 0.15 },
        ["Hiromi.Melee.Melee2"] = { block = true, counter = true, multi = true, punish = true },
        ["@judgereach2"] = { counter = true, ctrange = 35, ctwait = 0.15, block = true, range = 35 },
        ["@pressingcharges"] = { counter = true, ctrange = 30, punish = false, multi = true },
        ["@gavelthrow"] = { block = false, counter = true, ctrange = 30, ctwait = 0.1 },
        ["@execution"] = { block = false, counter = true, ctwait = 0.7, ctrange = 50 },
        ["@finaljudgement"] = { block = false, counter = true, ctrange = 100, ctwait = 1.25 },
        ["@verdict"] = { block = false, counter = true },
        ["@triplesentence"] = { block = true },

        ["@resoluteslash"] = { block = false, counter = true, ctwait = 0.3, ctrange = 30 },
        ["@sheath"] = { block = false, counter = false, punish = false },
        ["@outburst"] = { block = true, counter = true, ctwait = 0.15, multi = true },
        ["@secondwind"] = { block = true, counter = true, ctrange = 22, ctwait = 0.2 },
        ["@energyripple"] = { block = false, counter = false },

        ["@booston"] = { counter = true, ctwait = 0.1 },
        ["@ultracannon"] = { block = true, counter = false, range = 75 },
        ["@heatemission"] = { block = true, counter = false, range = 25 },
        ["@miraclecannon"] = { block = false, counter = false },
        ["@jumpcrouch"] = { block = false, counter = false },
        ["@pigeonviola"] = { block = false, counter = false },
        ["@dropkick"] = { block = false, counter = false },
        ["@absolutedestruction"] = { block = false, counter = false },
        ["@gunshot"] = { block = false, counter = false },
        ["@boostonstart"] = { block = true, counter = true, range = 20, ctrange = 25, ctwait = 0.1 },

        ["@bleedout"] = { block = false, counter = true, ctwait = 0.2 },
        ["@decisivestrike"] = { block = true, counter = true, decisive = true },
        ["Haruta.Taunt1"] = { block = false, counter = false, multi = false, punish = false },
        ["Haruta.Taunt2"] = { block = false, counter = false, multi = false, punish = false },
        ["Haruta.Taunt3"] = { block = false, counter = false, multi = false, punish = false },
        ["Haruta.Taunt4"] = { block = false, counter = false, multi = false, punish = false },
        ["MeiMei.Murmurate"] = { block = true, counter = true, multi = true, punish = false, range = 30, ctrange = 30, ctwait = 0.2 },
        ["MeiMei.BirdHold"] = { block = false, counter = false, multi = false, punish = false },
        ["MeiMei.BirdCall"] = { block = false, counter = false, multi = false, punish = false },
        ["MeiMei.Circling"] = { block = true, counter = true, multi = true, punish = false, range = 24, ctrange = 24, ctwait = 0.2 },
        ["Kurourushi.FesteringStrikes"] = { block = true, counter = true, multi = true, punish = false, range = 26, ctrange = 17, ctwait = 0.2 },
        ["Kurourushi.Detach"] = { block = true, counter = true, multi = true, punish = false, range = 81, ctrange = 81, holdextra = 0.3, ctwait = 0.2 },
        ["Kurourushi.Chokehold"] = { block = true, counter = true, multi = false, punish = true, range = 11, ctrange = 11, ctwait = 0 },
        ["Hanami.SurgingThorns"] = { block = true, counter = true, multi = true, punish = false, range = 25, ctrange = 25, ctwait = 0.1 },
        ["Hanami.FlowerField"] = { block = false, counter = false, multi = false, punish = false },
        ["Hanami.RootSwarm"] = { block = false, counter = false, multi = false, punish = false },
        ["Hakari.Counter"] = { block = false, counter = false, multi = false, punish = false },
        ["Yuki.RisingStar"] = { block = true, counter = true, multi = true, punish = false, range = 13, ctrange = 13, ctwait = 0.1 },
        ["Yuki.MassBreaker"] = { block = false, counter = true, multi = false, punish = false, ctrange = 44, ctwait = 0.3 },
        ["Yuki.GarudaStab"] = { block = false, counter = true, multi = false, punish = false, ctrange = 13, ctwait = 0.2 },
        ["Yuki.GarudaRebound"] = { block = true, counter = true, multi = true, punish = false, range = 65, ctrange = 65, holdextra = 0.4, ctwait = 0.3 },
        ["Nanami.Stabilize"] = { block = true, counter = true, multi = false, punish = true, range = 12, ctrange = 12, ctwait = 0.2 },
        ["Nanami.RatioBreaker.RatioBreak1"] = { block = false, counter = true, multi = false, punish = false, ctrange = 15, ctwait = 0 },
        ["Nanami.RatioBreaker.RatioBreak2"] = { block = false, counter = true, multi = false, punish = false, ctrange = 15, ctwait = 0 },
        ["Nanami.RatioBreaker.RatioBreak3"] = { block = false, counter = true, multi = false, punish = false, ctrange = 15, ctwait = 0 },
        ["Nanami.RatioBreaker.RatioBreak4"] = { block = false, counter = true, multi = false, punish = false, ctrange = 15, ctwait = 0 },
        ["Nanami.Interrogate"] = { block = false, counter = true, multi = false, punish = false, ctrange = 23, ctwait = 0.2 },
        ["Nanami.BluntCut"] = { block = true, counter = true, multi = false, punish = false, range = 50, ctrange = 50, ctwait = 0.6 },
        ["Nanami.CleavingWhirlwind"] = { block = true, counter = true, multi = false, punish = true, range = 34, ctrange = 34, ctwait = 0.2 },
        ["Nanami.SeveranceKick"] = { block = true, counter = true, multi = false, punish = false, range = 15, ctrange = 15, ctwait = 0.2 },
        ["Naoya.CursoryImpact"] = { block = false, counter = true, multi = false, punish = false, ctrange = 39, ctwait = 0.2 },
        ["Naoya.ProjectionBreaker"] = { block = true, counter = true, multi = false, punish = true, range = 30, ctrange = 30, ctwait = 0.2 },
        ["Naoya.FlashFreezing"] = { block = false, counter = false, multi = false, punish = false },
        ["Naoya.TopSpeed"] = { block = false, counter = true, multi = false, punish = false, ctrange = 80, ctwait = enemy(20) },
        ["Megumi.GreatSerpent"] = { block = false, counter = true, multi = false, punish = false, ctrange = 80, ctwait = enemy(20) },
        ["Megumi.Mahoraga.DivinePummel"] = { block = false, counter = true, multi = false, punish = false, ctrange = 12, ctwait = 0.2 },
        ["Megumi.Mahoraga.Takedown"] = { block = false, counter = true, multi = false, punish = false, ctrange = 72, ctwait = 0.2 },
        ["Megumi.Mahoraga.Earthquake"] = { block = false, counter = true, multi = false, punish = false, ctrange = 35, ctwait = 0.32 },
        ["Hakari.ShutterDoors"] = { block = true, counter = true, multi = false, punish = false, range = 28, ctrange = 28, ctwait = 0.2 },
        ["Hakari.RoughEnergy"] = { block = true, counter = true, multi = false, punish = false, range = 21, ctrange = 21, ctwait = 0.2 },
        ["Hakari.FeverBreaker"] = { block = true, counter = true, multi = false, punish = true, range = 13, ctrange = 13 },
        ["Itadori.CursedStrike"] = { block = true, counter = true, multi = false, punish = true, range = 33, ctrange = 33, ctwait = 0.38 },
        ["Itadori.Variants.DivergentFist1"] = { block = false, counter = true, multi = false, punish = true, range = 15, ctrange = 20, ctwait = 0 },
        ["Itadori.Variants.DivergentFist2"] = { block = false, counter = true, multi = false, punish = false, range = 15, ctrange = 20, ctwait = 0 },
        ["Itadori.Variants.DivergentFist3"] = { block = false, counter = true, multi = false, punish = false, range = 15, ctrange = 20, ctwait = 0 },
        ["Itadori.Variants.DivergentFist4"] = { block = false, counter = true, multi = false, punish = false, range = 15, ctrange = 20, ctwait = 0 },
        ["Itadori.CrushingBlow"] = { block = false, counter = true, multi = false, punish = false, ctrange = 13, ctwait = 0 },
        ["Itadori.Rush"] = { block = false, counter = true, multi = false, punish = false, ctrange = 52, ctwait = 0.3 },
        ["Ryu.Recovery"] = { block = false, counter = false, multi = false, punish = false },
        ["Ryu.Recovery2"] = { block = false, counter = false, multi = false, punish = false },
        ["Ryu.Recovery3"] = { block = false, counter = false, multi = false, punish = false },
        ["Ryu.GraniteBlast"] = { block = true, counter = true, multi = false, punish = false, range = 75, ctrange = 75, ctwait = 0.2 },
        ["Ryu.Unsatisfied"] = { block = true, counter = true, multi = true, punish = false, range = 32, ctrange = 11, ctwait = 0.1 },
        ["Ryu.Appetizer"] = { block = true, counter = true, multi = true, punish = false, range = 78, ctrange = 73, ctwait = 0.2 },
        ["Ryu.WhatAreYouAfter"] = { block = false, counter = true, multi = false, punish = false, ctrange = 23, ctwait = 0.2 },
        ["Ryu.WerentInvited"] = { block = false, counter = false, multi = false, punish = false },
        ["Ryu.HadNoIdea"] = { block = false, counter = true, multi = false, punish = false, ctrange = 25, ctwait = 0.3 },
        ["Ryu.SecondHelping"] = { block = false, counter = true, multi = false, punish = false, ctrange = 71, ctwait = 0 },
        ["Locust.Flight"] = { block = false, counter = false, multi = false, punish = false },
        ["Locust.FourArmed"] = { block = true, counter = true, multi = true, punish = false, range = 25, ctrange = 14, ctwait = 0.2 },
        ["Locust.BlackMucus"] = { block = false, counter = true, multi = false, punish = false, ctrange = 60, ctwait = 0.4 },
        ["Locust.BugFlight"] = { block = true, counter = true, multi = false, punish = false, range = 13, ctrange = 13, ctwait = 0 },
        ["Charles.Mark"] = { block = false, counter = false, multi = false, punish = false },
        ["Charles.Despair"] = { block = true, counter = true, multi = true, punish = false, range = 16, ctrange = 16, ctwait = 0.1 },
        ["Charles.ShutUp"] = { block = true, counter = true, multi = false, punish = false, range = 11, ctrange = 11, ctwait = 0 },
        ["Charles.Sacrilegious"] = { block = false, counter = true, multi = false, punish = false, ctrange = 33, ctwait = 0.1 },
        ["Haruta.Backstab"] = { block = false, counter = true, multi = false, punish = false, ctrange = 13, ctwait = 0 },
        ["Haruta.Ambush"] = { block = false, counter = true, multi = false, punish = false, ctrange = 16, ctwait = 0.2 },
        ["Haruta.Trip"] = { block = true, counter = true, multi = false, punish = false, range = 11, ctrange = 11, ctwait = 0 },
        ["Todo.Clap.Clap1"] = { block = true, counter = false, multi = false, punish = false, range = 61 },
    };

    local counterall = {
        { svc="ManjiKickService", ev="Activated", mv="Manji Kick" },
        { svc="HeadSplitterService", ev="Activated", mv="Head Splitter" },
        { svc="EyeCatchService", ev="Activated", mv="Eye Catching" },
        { svc="AdaptationService", ev="Activated", mv="Adaptation" },
        { svc="SupernovaService", ev="Activated", mv="Supernova", gated=true },
    }

    local denykw = {}
    for w in ("block dash land ultimate hit down roll parkour idle spawn throwable nanami2 arms ragdoll wakeup lapsebluemax reversalredmax hollowpurple infinitevoid manjikick flamearrow malevolentshrine rush counter domainwarn chant instincts teleport dodge taunt emote sprint parry flight recovery roughenergy idledeath divinedog maxelephant greatserpant mahoragause divinepummel groundpitch earthquake takedown adaptation worldslash bodyrepel selfperfection widestrike headsplitter supernova convergence wingking plasmawave brothers deadlysentence booston thisdesert overluck rhythm"):gmatch("%S+") do
        denykw[#denykw + 1] = w
    end

    local blockids, punishids, flags, idnames, idpaths = {}, {}, {}, {}, {}
    local hitids, blkhit, selfblk, catOf = {}, {}, {}, {}

    local function relpath(inst)
        local parts, p = { inst.Name }, inst.Parent
        while p and p ~= animfld do
            table.insert(parts, 1, p.Name)
            p = p.Parent
        end
        if p ~= animfld then return nil end
        return table.concat(parts, ".")
    end
    local function getov(path, d)
        return (path and overrides[path]) or overrides["@" .. d.Name:lower()] or overrides[d.Name] or overrides[d.Name:lower()]
    end

    local function procanim(d)
        if not d:IsA("Animation") then return end
        local id = d.AnimationId
        if not id or id == "" then return end
        local nid, path = norm(id), relpath(d)
        local lname = d.Name:lower()
        idnames[nid] = lname
        if path then
            idpaths[nid] = idpaths[nid] or {}
            idpaths[nid][path] = true
        end
        local ov = getov(path, d)
        local chain = lname .. (path and ("/" .. path:lower()) or "")
        local blk
        if ov and ov.block ~= nil then
            blk = ov.block
        else
            blk = true
            for _, kw in ipairs(denykw) do
                if chain:find(kw, 1, true) then blk = false break end
            end
        end
        if blk then
            blockids[nid] = true
            local cat
            local par = d.Parent
            if par and par.Name:sub(1, 5) == "Melee" and d.Name ~= "Chase" then
                cat = "Melee"
            else
                for _, kw in ipairs(PROJ_KW) do
                    if chain:find(kw, 1, true) then cat = "Projectile" break end
                end
                cat = cat or "Skill"
            end
            catOf[nid] = catOf[nid] or {}
            catOf[nid][cat] = true
            if not (ov and ov.punish == false) then punishids[nid] = true end
        end
        flags[nid] = ov
        if d:IsDescendantOf(hitsfld) then
            hitids[nid] = true
            local pn = d.Parent and d.Parent.Name or ""
            if pn == "Block" or pn:find("Deflect") then blkhit[nid] = true end
        end
        if path and path:sub(1, 11) == "Misc.Block." and lname ~= "nanami2" then selfblk[nid] = true end
    end
    task.spawn(function()
        local ds = animfld:GetDescendants()
        for i = 1, #ds do
            procanim(ds[i])
            if i % 100 == 0 then task.wait() end
        end
    end)
    animfld.DescendantAdded:Connect(procanim)

    local function catOK(nid)
        local c = catOf[nid]
        if not c then return true end
        for k in pairs(c) do
            if S.cats[k] then return true end
        end
        return false
    end

    ---------------- pintu (holdondoors) ----------------
    local dh = { hold=false, track=nil, tok=0 }
    function dh.near(pos, rsq)
        local fx = workspace:FindFirstChild("Effects")
        if not fx then return false end
        for _, c in ipairs(fx:GetChildren()) do
            if c.Name == "Doors" then
                local p
                if c:IsA("BasePart") then
                    p = c.Position
                elseif c:IsA("Model") then
                    local ok, cf = pcall(c.GetPivot, c)
                    if ok and cf then p = cf.Position end
                else
                    local pp = c:FindFirstChildWhichIsA("BasePart", true)
                    if pp then p = pp.Position end
                end
                if p and d2(pos, p) <= rsq then return true end
            end
        end
        return false
    end
    function dh.arm(af, pos, track)
        if not (af and af.holdondoors and track) then return false end
        local dr = af.doorrange or 5
        if not dh.near(pos, dr * dr) then return false end
        dh.hold, dh.track = true, track
        dh.tok = dh.tok + 1
        local tok = dh.tok
        local to = af.doortimeout or 6
        track.Stopped:Once(function()
            if dh.tok ~= tok then return end
            task.delay(to, function()
                if dh.tok ~= tok then return end
                dh.hold, dh.track = false, nil
            end)
        end)
        return true
    end
    function dh.owns(track) return dh.hold and dh.track == track end
    function dh.release()
        dh.tok = dh.tok + 1
        dh.hold, dh.track = false, nil
    end

    ---------------- mesin block ----------------
    local bk = { blocking=false }
    local active = {}
    local punchar, hhc, hhtok, mpun, lastbh = nil, 0, 0, false, false
    local blkt, lastct = nil, 0
    local dpt, m1t = 0, 0

    local function multi()
        for t, d in pairs(active) do
            if d.multi and t.IsPlaying then return true end
        end
        return false
    end
    local function clearact()
        table.clear(active)
        dh.release()
        punchar = nil
        lastbh = false
    end
    function bk.selfblocking() return blkt ~= nil and blkt.IsPlaying == true end

    -- Auto Punish: lepas block, hadap enemy, lalu M1 (hadapnya diurus DP.attackNow)
    function bk.punish(force, rng)
        if not force and not DP.punish then return end
        local h = lhrp()
        if not h then return end
        local r = rng or S.punishRange
        local rsq, p = r * r, h.Position
        local tc = (punchar and punchar.Parent) and punchar or nil
        if tc then
            local th = hrp(tc)
            if not th or d2(p, th.Position) > rsq then tc = nil end
        end
        if not tc then
            local near = false
            for _, c in ipairs(chars:GetChildren()) do
                if not isMine(c) then
                    local ch = hrp(c)
                    if ch and d2(p, ch.Position) <= rsq then near = true break end
                end
            end
            if not near then return end
        end
        blockOff:FireServer()
        bk.blocking = false
        clearact()
        DP.attackNow(nil)
    end

    local function schedoff(d)
        hhtok = hhtok + 1
        local my = hhtok
        task.delay(d, function()
            if my == hhtok then bk.unblock(false) end
        end)
    end

    function bk.unblock(wp)
        if multi() then
            if wp then mpun = true end
            return
        end
        local defer = mpun
        wp = wp or mpun
        mpun = false
        local man = not bk.blocking and bk.selfblocking()
        if wp and not defer and not man and not lastbh then wp = false end
        clearact()
        if bk.blocking then
            bk.blocking = false
            blockOff:FireServer()
        elseif wp and man then
            blockOff:FireServer()
        end
        if wp and (not S.holdM1 or hhc >= S.hitCount) then bk.punish(false) end
        hhc, hhtok = 0, hhtok + 1
    end

    function bk.refresh()
        if next(active) or dh.hold then
            if not bk.blocking then
                bk.blocking = true
                blockOn:FireServer(nil)
                if S.holdM1 then hhc = 0 end
            end
            if S.holdM1 and hhc == 0 then hhtok = hhtok + 1 end
        elseif bk.blocking then
            if S.holdM1 then
                if hhc == 0 then schedoff(S.holdTimeout) end
            else
                bk.unblock(false)
            end
        end
    end

    local function waitmulti(anm, nid)
        local t0 = os.clock()
        while os.clock() - t0 < 8 do
            local live = false
            for _, t in ipairs(anm:GetPlayingAnimationTracks()) do
                local a = t.Animation
                if a and norm(a.AnimationId) == nid then live = true break end
            end
            if not live then return end
            task.wait(0.12)
        end
    end

    local function arm(char, track, af, anm, nid)
        if active[track] or not track.IsPlaying then return end
        active[track] = { char = char, multi = af and af.multi or false }
        if punishids[nid] then punchar = char end
        local h = lhrp()
        if h then dh.arm(af, h.Position, track) end
        bk.refresh()
        track.Stopped:Once(function()
            if dh.owns(track) then return end
            local extra = af and af.holdextra
            if af and af.multi then
                task.spawn(function()
                    waitmulti(anm, nid)
                    if not active[track] then return end
                    if extra and extra > 0 then task.wait(extra) end
                    active[track] = nil
                    bk.refresh()
                end)
            elseif extra and extra > 0 then
                task.delay(extra, function()
                    active[track] = nil
                    bk.refresh()
                end)
            else
                active[track] = nil
                bk.refresh()
            end
        end)
    end

    ---------------- counter ----------------
    local function docounter()
        local now = os.clock()
        if now - lastct < 0.25 then return false end
        local ch = lp.Character
        local ms = ch and ch:FindFirstChild("Moveset")
        if not ms then return false end
        local sa = ch:FindFirstChild("SetAssets")
        local conv = sa and (sa:FindFirstChild("Convergence") or sa:FindFirstChild("JackpotAura"))
        local fired = false
        for _, c in ipairs(counterall) do
            if not (c.gated and conv) then
                local mv = ms:FindFirstChild(c.mv)
                if mv and firesvc(c.svc, c.ev, mv) then fired = true end
            end
        end
        local mvs = ch:GetAttribute("Moveset") or lp:GetAttribute("Moveset")
        if mvs == "Hakari" then
            if now - (ch:GetAttribute("LastM2") or 0) >= 15 and firesvc("HakariService", "RightActivated") then fired = true end
        elseif mvs == "Haruta" then
            if firesvc("HarutaService", "Activated", false) then fired = true end
        elseif mvs == "Naoya" then
            if firesvc("NaoyaService", "Ultimate") then fired = true end
        end
        if fired then lastct = now end
        return fired
    end

    local function facing(ehrp, h)
        local d = h.Position - ehrp.Position
        local f = flat(d)
        if f.Magnitude < 0.01 then return true end
        return ehrp.CFrame.LookVector:Dot(f.Unit) > 0
    end

    local function ctwait(af, lh, th)
        local w = af and af.ctwait
        if type(w) ~= "table" then
            local d = tonumber(w) or 0
            if d > 0 then task.wait(d) end
            return true
        end
        if d2(lh.Position, th.Position) <= w.r2 then
            if w.cd > 0 then task.wait(w.cd) end
            return true
        end
        local t0 = os.clock()
        local lim = w.od
        while os.clock() - t0 < 1.5 do
            if not (lh.Parent and th.Parent) then return false end
            if d2(lh.Position, th.Position) <= w.r2 then
                if w.d > 0 then task.wait(w.d) end
                return true
            end
            if lim and os.clock() - t0 >= lim then return true end
            task.wait(0.05)
        end
        return lim ~= nil
    end

    ---------------- animasi diri sendiri ----------------
    local Combo = {}
    local function onself(track, nid)
        if selfblk[nid] then blkt = track end
        Combo.onself(nid)
        local info = DP.dashInfo and DP.dashInfo(nid)
        if info and info.kind ~= "chase" and S.dashPunish then
            track.Stopped:Once(function()
                local now = os.clock()
                if now - dpt < 0.3 then return end
                dpt = now
                task.delay(S.dashPunishT, function()
                    if not S.dashPunish then return end
                    bk.punish(true, math.huge)
                end)
            end)
        end
        if not hitids[nid] then return end
        local bh = blkhit[nid]
        if bh then lastbh = true end
        if S.holdM1 and (bk.blocking or bk.selfblocking()) then
            hhc = hhc + 1
            if hhc >= S.hitCount then bk.unblock(true) else schedoff(S.holdTimeout) end
            return
        end
        if bk.blocking then
            local hm = multi()
            bk.unblock(false)
            if bh and not hm and DP.punish then bk.punish(true) end
            return
        end
        if not DP.punish then return end
        if not bh then return end
        if not (bk.selfblocking() or next(active)) then return end
        if multi() then mpun = true else bk.punish(true) end
    end

    ---------------- animasi musuh ----------------
    local function m1catch(char, h2)
        local h = lhrp()
        if not h then return end
        local r = S.m1catchRange
        local rsq, p = r * r, h.Position
        if d2(p, h2.Position) > rsq then return end
        if S.onlyLocked then
            if char ~= lockTgt() then return end
        else
            local best = closestEnemy(r)
            if best ~= char then return end
        end
        local now = os.clock()
        if now - m1t < 0.3 then return end
        m1t = now
        bk.punish(true, r)
    end

    local hdb = 0
    local function dodge(char, h2, nid)
        if not C.dodge then return end
        local ch = lp.Character
        if not ch or ch:GetAttribute("Moveset") ~= "Haruta" then return end
        local sa = ch:FindFirstChild("SetAssets")
        if sa and sa:FindFirstChild("HarutaSword") then return end
        local ab = S.en or S.counter
        if ab and (flags[nid] or blockids[nid]) then return end
        local now = os.clock()
        if now - hdb < 0.4 then return end
        local h = hrp(ch)
        if not h or d2(h.Position, h2.Position) > C.dodgeDist * C.dodgeDist then return end
        if bk.blocking or bk.selfblocking() then return end
        hdb = now
        blockOn:FireServer(nil)
        task.delay(C.dodgeHold, function()
            if bk.blocking then return end
            blockOff:FireServer()
        end)
    end

    local function onenemy(char, h2, anm, track, nid)
        local info = DP.dashInfo and DP.dashInfo(nid)
        if info and info.kind ~= "chase" then
            if S.m1catch then m1catch(char, h2) end
            return
        end
        local af = flags[nid]
        local isblk = blockids[nid] == true
        local ct = S.counter
        if not isblk and not (ct and af and af.counter) then return end
        local h = lhrp()
        if not h then return end
        if not (af and af.lockbypass) then
            if S.onlyLocked and char ~= lockTgt() then return end
            if S.onlySel and char.Name ~= S.target then return end
        end
        local dsq = d2(h.Position, h2.Position)
        local r = max((af and af.range) or S.range, S.range)
        local inarc = true
        if S.onlyAngle then
            local dv = flat(h2.Position - h.Position)
            if dv.Magnitude > 0.01 then
                inarc = flat(h.CFrame.LookVector):Dot(dv.Unit) >= math.cos(math.rad(S.angle * 0.5))
            end
        end
        if S.en and isblk and inarc and dsq <= r * r and catOK(nid) then
            arm(char, track, af, anm, nid)
        end
        if not ct or (af and af.counter == false) then return end
        local cr = (af and af.ctrange) or S.ctRange
        local ctsq = cr * cr
        if dsq > ctsq then return end
        task.spawn(function()
            local ok = ctwait(af, h, h2)
            if not ok or not track.IsPlaying or not h2.Parent then return end
            local hh = lhrp()
            if not hh then return end
            if d2(hh.Position, h2.Position) > ctsq then return end
            if S.ctFront and not facing(h2, hh) then return end
            docounter()
        end)
    end

    local hooks = {}
    local function hook(char)
        if hooks[char] then return end
        local hum = char:FindFirstChildOfClass("Humanoid") or char:WaitForChild("Humanoid", 5)
        local anm = hum and (hum:FindFirstChildOfClass("Animator") or hum:WaitForChild("Animator", 5))
        if not anm or not char.Parent then return end
        local h2 = hrp(char)
        hooks[char] = anm.AnimationPlayed:Connect(function(track)
            local a = track.Animation
            local id = a and a.AnimationId
            if not id or id == "" then return end
            local nid = norm(id)
            if isMine(char) then
                onself(track, nid)
                return
            end
            local ab = S.en or S.counter or S.m1catch or C.dodge
            if not ab then return end
            h2 = (h2 and h2.Parent) and h2 or hrp(char)
            if not h2 then return end
            if C.dodge then dodge(char, h2, nid) end
            if S.en or S.counter or S.m1catch then onenemy(char, h2, anm, track, nid) end
        end)
    end
    for _, c in ipairs(chars:GetChildren()) do task.spawn(hook, c) end
    chars.ChildAdded:Connect(function(c) task.defer(hook, c) end)
    chars.ChildRemoved:Connect(function(c)
        if hooks[c] then hooks[c]:Disconnect(); hooks[c] = nil end
        for t, d in pairs(active) do
            if d.char == c then active[t] = nil end
        end
        if punchar == c then punchar = nil end
        bk.refresh()
    end)

    function AB.setEnabled(v)
        S.en = v and true or false
        if not S.en then bk.unblock(false) end
    end

    ---------------- Show Angle ----------------
    local vi, vla, vra, vconn = {}, nil, nil, nil
    local function visdel()
        for _, o in ipairs(vi) do pcall(o.Destroy, o) end
        table.clear(vi)
        vla, vra = nil, nil
    end
    local function visgeo()
        if not vla then return end
        local a = math.rad(S.angle * 0.5)
        local sn, cs = math.sin(a) * S.range, math.cos(a) * S.range
        vla.Position = Vector3.new(-sn, 0, -cs)
        vra.Position = Vector3.new(sn, 0, -cs)
    end
    local function vismake()
        visdel()
        local h = lhrp()
        if not h then return end
        local o = Instance.new("Attachment")
        o.Parent = h
        vi[1] = o
        vla, vra = Instance.new("Attachment"), Instance.new("Attachment")
        local col = ColorSequence.new(Color3.fromRGB(90, 165, 255))
        local tr = NumberSequence.new(0.25)
        for i, t in ipairs({ vla, vra }) do
            t.Parent = h
            vi[i + 1] = t
            local b = Instance.new("Beam")
            b.Attachment0, b.Attachment1 = o, t
            b.Color, b.Transparency = col, tr
            b.Width0, b.Width1 = 0.2, 0.2
            b.FaceCamera, b.Segments, b.LightInfluence = true, 1, 0
            b.Parent = t
        end
        visgeo()
    end
    function AB.vis(v)
        if not v then
            if vconn then vconn:Disconnect(); vconn = nil end
            visdel()
            return
        end
        vismake()
        if vconn then return end
        vconn = lp.CharacterAdded:Connect(function(c)
            if not c:WaitForChild("HumanoidRootPart", 5) then return end
            if S.showAngle then vismake() end
        end)
    end

    ---------------- AUTO COMBO (aturan animasi -> skill) ----------------
    local fups = {
        feverbreaker = { { f="hk4", d=0.3, svc="ShutterDoorService", ev="Activated", mv="Shutter Doors" } },
        reserveballs = { { f="hkb", d=0.1, svc="ShutterDoorService", ev="Activated", mv="Shutter Doors" } },
        rapidpunches = { { f="gojo3", air=true, svc="GojoService", ev="RightActivated" } },
        twofoldkick = { { f="gojo4", air=true, svc="GojoService", ev="RightActivated" } },
        toad = { { f="megToad", d=0.1, svc="NueService", ev="Activated", mv="Nue", tgt=true } },
        nue = { { f="megBird", d=0.1, svc="MegumiService", ev="RightActivated", noarg=true } },
        shadow = { { f="megRabbit", near="megRabbitRange", svc="RabbitEscapeService", ev="Activated", mv="Rabbit Escape" } },
        chase = { { f="ryu1", p="Ryu.Melee.Chase", d=0.2, svc="GraniteBlastService", ev="Activated", mv="Granite Blast" } },
        pebblethrow = { { f="todoR", d=0.9, svc="TodoService", ev="RightActivated", noarg=true } },
        garudarebound = {
            { f="ygr", d=1, png=true, ys=1 },
            { f="ygr2", d=1.27, svc="GarudaReboundService", ev="Activated", mv="Garuda Rebound" },
        },
        risingstar = { { f="yrr", d=0.2, png=true, ys=2 } },
        massbreaker = { { f="ymb", d=0.2, png=true, ys=1 } },
        garudastab = { { f="ygs", d=0.2, png=true, ys=1 } },
    }

    local function fireys(n, f)
        for i = 1, n do
            if i > 1 then
                task.wait(0.5)
                if not C[f] then return end
            end
            firesvc("YukiService", "RightActivated", nil)
            task.wait(0.1)
            if not C[f] then return end
            firesvc("YukiService", "RightDeactivated")
        end
    end

    local down = Vector3.new(0, -50, 0)
    local rprm = RaycastParams.new()
    rprm.FilterType = Enum.RaycastFilterType.Exclude
    local function airwait(tgt, f)
        local hum = tgt and tgt:FindFirstChildOfClass("Humanoid")
        local th = hum and hrp(tgt)
        if not th then return false end
        local lo = C.gojoAirMin
        local hi = lo + C.gojoAirBand
        local t0 = os.clock()
        while os.clock() - t0 < 5 do
            if not C[f] or not (th.Parent and hum.Health > 0) then return false end
            rprm.FilterDescendantsInstances = { tgt, lp.Character }
            local p = th.Position
            local r = workspace:Raycast(p, down, rprm)
            if r then
                local hh = p.Y - r.Position.Y
                if hh >= lo and hh <= hi then return true end
            end
            task.wait(0.05)
        end
        return false
    end
    local function nearwait(tgt, f, rkey)
        local hum = tgt and tgt:FindFirstChildOfClass("Humanoid")
        local th = hum and hrp(tgt)
        local h = lhrp()
        if not (th and h) then return false end
        local r = C[rkey] or 10
        local rsq, t0 = r * r, os.clock()
        while os.clock() - t0 < 5 do
            if not C[f] or not (th.Parent and hum.Health > 0) then return false end
            if not h.Parent then
                h = lhrp()
                if not h then return false end
            end
            if d2(th.Position, h.Position) <= rsq then return true end
            task.wait(0.05)
        end
        return false
    end

    local function runfup(c, nid)
        if not C[c.f] then return end
        if c.p then
            local set = nid and idpaths[nid]
            if not (set and set[c.p]) then return end
        end
        task.spawn(function()
            local t = (c.air or c.near or c.tgt) and (lockTgt() or closestEnemy(60)) or nil
            if c.air then
                if not (t and airwait(t, c.f)) then return end
            elseif c.near then
                if not (t and nearwait(t, c.f, c.near)) then return end
            elseif c.d or c.dk then
                local w = c.dk and (C[c.dk] or c.d or 0) or c.d
                if c.png then w = max(0, w - (DP.ping and DP.ping() or 0) / 1000) end
                if w > 0 then task.wait(w) end
                if not C[c.f] then return end
            end
            if c.ys then fireys(c.ys, c.f) return end
            if c.noarg then firesvc(c.svc, c.ev, nil) return end
            if not c.mv then firesvc(c.svc, c.ev, t) return end
            local m = myTool(c.mv)
            if m then firesvc(c.svc, c.ev, m, c.tgt and t or nil) end
        end)
    end

    function Combo.onself(nid)
        local n = idnames[nid]
        local l = n and fups[n]
        if not l then return end
        for _, c in ipairs(l) do runfup(c, nid) end
    end

    -- event efek server (Higuruma 4+1 / 4+2)
    local efx = {
        PressingChargesService = {
            { f="hig4", k="Startup", dk="hig4Delay", d=0.8, svc="ExtendSwingService", ev="Activated", mv="Extended Swings" },
            { f="hig42", k="Startup", dk="hig42Delay", d=0.8, svc="JusticeServedService", ev="Activated", mv="Justice Served" },
        },
    }
    for sname, list in pairs(efx) do
        local svc = Svc:FindFirstChild(sname)
        local re = svc and svc:FindFirstChild("RE")
        local ev = re and re:FindFirstChild("Effects")
        if ev then
            ev.OnClientEvent:Connect(function(kind, who)
                if who ~= lp.Character then return end
                for _, c in ipairs(list) do
                    if c.k == kind then runfup(c, nil) end
                end
            end)
        end
    end

    -- Todo: Auto R Hit (kena pebble -> R ke target)
    do
        local pb = Svc:FindFirstChild("PebbleThrowService")
        local re = pb and pb:FindFirstChild("RE")
        local ef = re and re:FindFirstChild("Effects")
        if ef then
            ef.OnClientEvent:Connect(function(kind, char)
                if not C.todoRHit or kind ~= "Hit" or not char or char == lp.Character then return end
                if (lp.Character and lp.Character:GetAttribute("Moveset")) ~= "Todo" then return end
                task.wait(0.15)
                if char.Parent then firesvc("TodoService", "RightActivated", char) end
            end)
        end
    end

    -- Auto Roll: otomatis lompat pas jatuh cepat biar landing roll
    local rconn, rhum, rhrp, rnt = nil, nil, nil, 0
    local function rollSet(v)
        C.roll = v and true or false
        if rconn then rconn:Disconnect(); rconn = nil end
        rhum, rhrp = nil, nil
        if not v then return end
        rconn = RunService.Heartbeat:Connect(function()
            local now = os.clock()
            if now < rnt then return end
            rnt = now + 0.05
            if not (rhrp and rhrp.Parent and rhum and rhum.Parent and rhum.Health > 0) then
                local ch = lp.Character
                rhum = ch and ch:FindFirstChildOfClass("Humanoid")
                rhrp = rhum and hrp(ch)
                if not rhrp or rhum.Health <= 0 then return end
            end
            if rhum:GetState() ~= Enum.HumanoidStateType.Freefall then return end
            if rhrp.AssemblyLinearVelocity.Y > -50 then return end
            local ch = rhrp.Parent
            if ch:GetAttribute("Movement") then return end
            local inf = ch:FindFirstChild("Info")
            if inf and (inf:FindFirstChild("InSkill") or inf:FindFirstChild("Block") or inf:FindFirstChild("Stun") or inf:FindFirstChild("NoParkour")) then return end
            rhum.Jump = false
            rhum.Jump = true
        end)
    end

    ---------------- UI ----------------
    local ctl = { S = {}, C = {} }
    AB.controls = ctl
    local function kit(tab, store, reg)
        local K = {}
        function K.head(t) pcall(function() tab:Paragraph({ Title = t, Content = "" }) end) end
        function K.tog(key, title, cb)
            local ok, c = pcall(function()
                return tab:Toggle({ Title = title, Value = store[key], Callback = function(v)
                    store[key] = v
                    if cb then cb(v) end
                end })
            end)
            if ok then reg[key] = c end
            return ok and c or nil
        end
        function K.sld(key, title, lo, hi, step)
            local ok, c = pcall(function()
                return tab:Slider({ Title = title, Step = step, Value = { Min = lo, Max = hi, Default = store[key] },
                    Callback = function(v)
                        store[key] = tonumber(v) or store[key]
                        if key == "range" or key == "angle" then visgeo() end
                        if key == "punishRange" then DP.punishRange = store[key] end
                    end })
            end)
            if ok then reg[key] = c end
        end
        function K.ddn(key, title, values)
            local ok, c = pcall(function()
                return tab:Dropdown({ Title = title, Values = values, Value = store[key],
                    Callback = function(v) store[key] = v end })
            end)
            if ok then reg[key] = c end
            return ok and c or nil
        end
        return K
    end

    local function setCats(v)
        local a = { Melee=false, Projectile=false, Skill=false }
        if type(v) == "string" then
            if a[v] ~= nil then a[v] = true end
        elseif type(v) == "table" then
            for k, x in pairs(v) do
                if type(x) == "string" and a[x] ~= nil then a[x] = true
                elseif x == true and a[k] ~= nil then a[k] = true end
            end
        end
        S.cats = a
    end
    AB.setCats = setCats

    local function names()
        local list = { "None" }
        for _, c in ipairs(chars:GetChildren()) do
            if not isMine(c) then list[#list + 1] = c.Name end
        end
        return list
    end

    local K = kit(TabAB, S, ctl.S)
    K.head("Block")
    K.tog("en", "Auto Block", function(v) AB.setEnabled(v) end)
    K.tog("onlyLocked", "Only Locked Target")
    K.tog("onlyAngle", "Only Block Angle")
    K.tog("showAngle", "Show Angle", function(v) AB.vis(v) end)
    K.tog("onlySel", "Only Block Selected Target")
    K.ddn("target", "Block Target", names())
    pcall(function()
        TabAB:Button({ Title = "Refresh Targets", Callback = function()
            local c = ctl.S.target
            if c then pcall(function() c:Refresh(names()) end) end
        end })
    end)
    pcall(function()
        ctl.S.cats = TabAB:Dropdown({ Title = "Animation", Values = { "Melee", "Projectile", "Skill" },
            Value = { "Melee", "Projectile", "Skill" }, Multi = true, AllowNone = true,
            Callback = function(v) setCats(v) end })
    end)
    K.sld("range", "Block Range", 5, 60, 1)
    K.sld("angle", "Block Angle", 20, 360, 1)

    K.head("Punish")
    pcall(function()
        TR.autoPunish = TabAB:Toggle({ Title = "Auto Punish", Value = DP.punishBase, Callback = function(v) DP.setPunish(v) end })
    end)
    pcall(function()
        TR.autoPunishSG = TabAB:Toggle({ Title = "Auto Punish (Serious Gut)", Value = DP.punishSG, Callback = function(v) DP.setPunishSG(v) end })
    end)
    K.tog("holdM1", "Hold Block Til M1")
    K.tog("dashPunish", "Punish After Side Dash")
    K.tog("m1catch", "M1 Catch")
    K.sld("punishRange", "Punish Range (studs)", 3, 60, 1)
    K.sld("hitCount", "Hits To Release", 1, 6, 1)
    K.sld("holdTimeout", "Hold Timeout", 0.5, 5, 0.1)
    K.sld("dashPunishT", "Dash Punish Delay", 0, 0.5, 0.01)
    K.sld("m1catchRange", "M1 Catch Range", 5, 80, 1)

    K.head("Counter")
    K.tog("counter", "Auto Counter")
    K.tog("ctFront", "Only If Facing Me")
    K.sld("ctRange", "Counter Range", 5, 80, 1)

    local KC = kit(TabCombo, C, ctl.C)
    KC.head("Hakari")
    KC.tog("hk4", "Auto 4th")
    KC.tog("hkb", "Auto Ball")
    KC.head("Gojo")
    KC.tog("gojo3", "Auto 3+R")
    KC.tog("gojo4", "Auto 4+R")
    KC.sld("gojoAirMin", "Air Height", 2, 20, 0.5)
    KC.sld("gojoAirBand", "Window", 1, 10, 0.5)
    KC.head("Megumi")
    KC.tog("megToad", "Auto Toad + Nue")
    KC.tog("megBird", "Auto Bird Fly")
    KC.tog("megRabbit", "Auto Shadow + Rabbit")
    KC.sld("megRabbitRange", "Rabbit Range", 3, 40, 1)
    KC.head("Higuruma")
    KC.tog("hig4", "Auto 4 + 1")
    KC.sld("hig4Delay", "4 + 1 Delay", 0, 2, 0.01)
    KC.tog("hig42", "Auto 4 + 2")
    KC.sld("hig42Delay", "4 + 2 Delay", 0, 2, 0.01)
    KC.head("Haruta")
    KC.tog("dodge", "Auto Dodge")
    KC.sld("dodgeDist", "Dodge Range", 5, 60, 1)
    KC.sld("dodgeHold", "Dodge Hold", 0.1, 1.5, 0.05)
    KC.head("Ryu")
    KC.tog("ryu1", "Auto Dash + 1")
    KC.head("Todo")
    KC.tog("todoR", "Auto R")
    KC.tog("todoRHit", "Auto R Hit")
    KC.head("Yuki")
    KC.tog("ygr", "Auto Garuda Rebound")
    KC.tog("ygr2", "Auto Garuda Rebound R")
    KC.tog("yrr", "Auto Rising Star R")
    KC.tog("ymb", "Auto Mass Breaker R")
    KC.tog("ygs", "Auto Garuda Stab R")
    KC.head("Movement")
    KC.tog("roll", "Auto Roll", function(v) rollSet(v) end)

    ---------------- config ----------------
    function AB.collect()
        local out = { s = {}, c = {} }
        for k, v in pairs(S) do
            if k == "cats" then
                local l = {}
                for n, on in pairs(v) do if on then l[#l + 1] = n end end
                out.s.cats = l
            else
                out.s[k] = v
            end
        end
        for k, v in pairs(C) do out.c[k] = v end
        return out
    end

    function AB.apply(t)
        if type(t) ~= "table" then return end
        local function put(store, reg, src)
            for k, v in pairs(src or {}) do
                if k ~= "cats" and store[k] ~= nil and type(store[k]) == type(v) then
                    store[k] = v
                    local c = reg[k]
                    if c then
                        pcall(function() c:Set(v) end)
                        if type(v) == "string" then pcall(function() c:Select(v) end) end
                    end
                end
            end
        end
        put(S, ctl.S, t.s)
        put(C, ctl.C, t.c)
        if t.s and t.s.cats then
            setCats(t.s.cats)
            if ctl.S.cats then pcall(function() ctl.S.cats:Select(t.s.cats) end) end
        end
        DP.punishRange = S.punishRange
        AB.setEnabled(S.en)
        AB.vis(S.showAngle)
        rollSet(C.roll)
    end
    end)
    ModsPending = ModsPending - 1
    if not ok then warn("[Hub] modul error: " .. tostring(err)) end
end)

------------------------------------------------------------------------
-- HALLOWEEN (ESP door, timer realtime, collect aura, tween/teleport, tombol collect)
------------------------------------------------------------------------
HW = { S = {} }
ModsPending = ModsPending + 1
task.spawn(function()
    local ok, err = pcall(function()
    local lp = LocalPlayer
    local TweenService = game:GetService("TweenService")
    local floor, max = math.floor, math.max

    local S = {
        esp=false, timer=false, espDist=2000,
        aura=false, range=5,
        speed=80, showBtn=false,
    }
    HW.S = S

    local host = (gethui and gethui()) or PlayerGui
    local canFire = typeof(fireproximityprompt) == "function"

    local function hrp(c) return c and c:FindFirstChild("HumanoidRootPart") end

    ---------------- path helper ----------------
    local function findTimer(m)
        local d = m:FindFirstChild("Door")
        local p = d and d:FindFirstChild("Pumpkin")
        local a = p and p:FindFirstChild("Attachment")
        local g = a and a:FindFirstChild("BillboardGui")
        return g and g:FindFirstChild("Timer")
    end
    local function findPrompt(m)
        local d = m:FindFirstChild("Door")
        local h = d and d:FindFirstChild("Handle")
        local a = h and h:FindFirstChild("Attachment")
        if not a then return nil end
        return a:FindFirstChild("ProximityPrompt") or a:FindFirstChildOfClass("ProximityPrompt")
    end
    local function doorPos(m)
        local d = m:FindFirstChild("Door")
        local h = d and d:FindFirstChild("Handle")
        if h and h:IsA("BasePart") then return h.Position end
        local ok, cf = pcall(m.GetPivot, m)
        return ok and cf.Position or nil
    end
    local function readTimer(t)
        local v = t:GetAttribute("Text")
        if v == nil and (t:IsA("TextLabel") or t:IsA("TextButton") or t:IsA("TextBox")) then v = t.Text end
        return v
    end

    ---------------- registry pintu ----------------
    local doors = {}      -- [model] = rec

    local function applyVis(rec)
        local on = S.esp or S.timer
        if rec.gui then rec.gui.Enabled = on end
        if rec.name then rec.name.Visible = S.esp end
        if rec.timer then rec.timer.Visible = S.timer end
        if rec.hl then rec.hl.Enabled = S.esp end
        if rec.gui then rec.gui.MaxDistance = S.espDist end
    end

    local function makeGui(rec)
        local m = rec.model
        local adornee = m:FindFirstChildWhichIsA("BasePart", true)
        if not adornee then return false end
        local g = Instance.new("BillboardGui")
        g.Name = "HW_Door"
        g.Adornee = adornee
        g.AlwaysOnTop = true
        g.Size = UDim2.fromOffset(170, 48)
        g.StudsOffset = Vector3.new(0, 4, 0)
        g.MaxDistance = S.espDist
        g.ResetOnSpawn = false
        g.Parent = host

        local function lbl(y, h, size, col)
            local l = Instance.new("TextLabel")
            l.BackgroundTransparency = 1
            l.Position = UDim2.new(0, 0, 0, y)
            l.Size = UDim2.new(1, 0, 0, h)
            l.Font = Enum.Font.GothamBold
            l.TextSize = size
            l.TextColor3 = col
            l.TextStrokeTransparency = 0.35
            l.Text = ""
            l.Parent = g
            return l
        end
        rec.gui = g
        rec.name = lbl(0, 18, 13, Color3.fromRGB(255, 150, 40))
        rec.timer = lbl(18, 28, 22, Color3.fromRGB(255, 255, 255))
        rec.name.Text = "Halloween Door"

        local h = Instance.new("Highlight")
        h.Adornee = m
        h.FillColor = Color3.fromRGB(255, 130, 20)
        h.OutlineColor = Color3.fromRGB(255, 220, 120)
        h.FillTransparency = 0.6
        h.OutlineTransparency = 0
        h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
        h.Parent = host
        rec.hl = h
        return true
    end

    local function setTimerText(rec, v)
        if not rec.timer then return end
        local s = (v == nil) and "" or tostring(v)
        if rec.lastText ~= s then
            rec.lastText = s
            rec.timer.Text = s
        end
    end

    -- timer realtime: event-driven (cuma update pas Attribute berubah), jadi nggak lag
    local function bindTimer(rec)
        local t = findTimer(rec.model)
        if not t then return false end
        rec.tobj = t
        local function upd() setTimerText(rec, readTimer(t)) end
        rec.conns[#rec.conns + 1] = t:GetAttributeChangedSignal("Text"):Connect(upd)
        if t:IsA("TextLabel") or t:IsA("TextButton") or t:IsA("TextBox") then
            rec.conns[#rec.conns + 1] = t:GetPropertyChangedSignal("Text"):Connect(upd)
        end
        upd()
        return true
    end

    local function addDoor(m)
        if doors[m] or not m:IsA("Model") then return end
        local rec = { model = m, conns = {} }
        doors[m] = rec
        task.spawn(function()
            -- part-part pintu bisa muncul belakangan (streaming): coba lagi sampai ketemu
            for _ = 1, 40 do
                if not doors[m] then return end
                if not rec.gui then makeGui(rec) end
                if rec.gui and not rec.tobj then bindTimer(rec) end
                if rec.gui and rec.tobj then break end
                task.wait(0.5)
            end
            if doors[m] then applyVis(rec) end
        end)
    end

    local function removeDoor(m)
        local rec = doors[m]
        if not rec then return end
        doors[m] = nil
        for _, c in ipairs(rec.conns) do pcall(function() c:Disconnect() end) end
        if rec.gui then pcall(function() rec.gui:Destroy() end) end
        if rec.hl then pcall(function() rec.hl:Destroy() end) end
    end

    local fxConns = {}
    local function watchEffects(fx)
        for _, c in ipairs(fxConns) do pcall(function() c:Disconnect() end) end
        table.clear(fxConns)
        for _, c in ipairs(fx:GetChildren()) do
            if c.Name == "HalloweenDoor" then addDoor(c) end
        end
        fxConns[#fxConns + 1] = fx.ChildAdded:Connect(function(c)
            if c.Name == "HalloweenDoor" then addDoor(c) end
        end)
        fxConns[#fxConns + 1] = fx.ChildRemoved:Connect(function(c)
            if doors[c] then removeDoor(c) end
        end)
    end
    local fx0 = workspace:FindFirstChild("Effects")
    if fx0 then
        watchEffects(fx0)
    end
    workspace.ChildAdded:Connect(function(c)
        if c.Name == "Effects" then watchEffects(c) end
    end)

    ---------------- terdekat / collect ----------------
    local function nearest(maxd)
        local me = hrp(lp.Character)
        if not me then return nil end
        local best, bd, bp = nil, maxd or math.huge, nil
        for m in pairs(doors) do
            if m.Parent then
                local p = doorPos(m)
                if p then
                    local d = (p - me.Position).Magnitude
                    if d <= bd then best, bd, bp = m, d, p end
                end
            end
        end
        return best, bd, bp
    end

    local warned = false
    local function firePrompt(m)
        local p = findPrompt(m)
        if not p then return false end
        if not canFire then
            if not warned then
                warned = true
                notifyWind("Halloween", "Executor kamu tidak support fireproximityprompt", 3)
            end
            return false
        end
        pcall(fireproximityprompt, p)
        return true
    end

    local function collectNow()
        local m = nearest(S.range)
        if not m then
            notifyWind("Halloween", "Tidak ada HalloweenDoor dalam " .. S.range .. " studs", 2)
            return
        end
        for _ = 1, 3 do
            firePrompt(m)
            task.wait(0.05)
        end
    end

    -- loop ringan: distance label (4x/detik) + aura collect (10x/detik)
    local accA, accD = 0, 0
    RunService.Heartbeat:Connect(function(dt)
        if not next(doors) then return end
        accA = accA + dt
        accD = accD + dt
        if accA >= 0.1 then
            accA = 0
            if S.aura then
                local m = nearest(S.range)
                if m then firePrompt(m) end
            end
        end
        if accD >= 0.25 then
            accD = 0
            if S.esp then
                local me = hrp(lp.Character)
                if me then
                    for m, rec in pairs(doors) do
                        if rec.name and rec.name.Visible then
                            local p = doorPos(m)
                            if p then
                                local txt = "Halloween Door [" .. floor((p - me.Position).Magnitude) .. "m]"
                                if rec.lastName ~= txt then
                                    rec.lastName = txt
                                    rec.name.Text = txt
                                end
                            end
                        end
                    end
                end
            end
        end
    end)

    ---------------- tween / teleport ----------------
    local tw, twconn
    local function stopTween()
        if tw then pcall(function() tw:Cancel() end) tw = nil end
        if twconn then twconn:Disconnect() twconn = nil end
    end
    local function tweenToNearest()
        local m, d, p = nearest(math.huge)
        local h = hrp(lp.Character)
        if not (m and p and h) then
            notifyWind("Halloween", "HalloweenDoor tidak ditemukan", 2)
            return
        end
        stopTween()
        local goal = CFrame.new(p + Vector3.new(0, 3, 0))
        local t = max((goal.Position - h.Position).Magnitude / max(S.speed, 1), 0.05)
        local cur = TweenService:Create(h, TweenInfo.new(t, Enum.EasingStyle.Linear), { CFrame = goal })
        tw = cur
        twconn = RunService.Heartbeat:Connect(function()
            if h.Parent then h.AssemblyLinearVelocity = Vector3.zero end
        end)
        cur.Completed:Connect(function()
            if tw == cur then stopTween() end
        end)
        cur:Play()
    end
    local function teleportToNearest()
        local m, d, p = nearest(math.huge)
        local h = hrp(lp.Character)
        if not (m and p and h) then
            notifyWind("Halloween", "HalloweenDoor tidak ditemukan", 2)
            return
        end
        stopTween()
        h.CFrame = CFrame.new(p + Vector3.new(0, 3, 0))
    end

    ---------------- tombol collect (layar) ----------------
    local bgui, bbtn
    local function btnSet(v)
        S.showBtn = v and true or false
        if not S.showBtn then
            if bgui then bgui:Destroy(); bgui, bbtn = nil, nil end
            return
        end
        if bgui then return end
        bgui = Instance.new("ScreenGui")
        bgui.Name = "HW_CollectButton"; bgui.DisplayOrder = 996
        bgui.ResetOnSpawn = false; bgui.IgnoreGuiInset = true
        pcall(function() bgui.Parent = host end)
        if not bgui.Parent then bgui.Parent = PlayerGui end
        bbtn = Instance.new("TextButton")
        bbtn.AutoButtonColor = false
        bbtn.Size = UDim2.fromOffset(70, 70)
        bbtn.Position = UDim2.new(0.5, 80, 0.85, 0)
        bbtn.BackgroundColor3 = Color3.fromRGB(35, 20, 10)
        bbtn.BackgroundTransparency = 0.1
        bbtn.TextColor3 = Color3.fromRGB(255, 160, 50)
        bbtn.Font = Enum.Font.GothamBold
        bbtn.TextSize = 13
        bbtn.Text = "Collect"
        bbtn.Parent = bgui
        Instance.new("UICorner", bbtn).CornerRadius = UDim.new(1, 0)
        local st = Instance.new("UIStroke")
        st.Color = Color3.fromRGB(255, 130, 20); st.Thickness = 3; st.Parent = bbtn
        -- drag/undrag ikut toggle "Unlock Buttons" bawaan hub
        makeDraggable(bbtn, function() task.spawn(collectNow) end)
    end

    ---------------- UI ----------------
    local ctl = {}
    HW.controls = ctl
    local function head(t)
        pcall(function() TabHW:Paragraph({ Title = t, Content = "" }) end)
    end
    local function tog(key, title, cb)
        local ok, c = pcall(function()
            return TabHW:Toggle({ Title = title, Value = S[key], Callback = function(v)
                S[key] = v
                if cb then cb(v) end
            end })
        end)
        if ok then ctl[key] = c end
    end
    local function sld(key, title, lo, hi, step, cb)
        local ok, c = pcall(function()
            return TabHW:Slider({ Title = title, Step = step, Value = { Min = lo, Max = hi, Default = S[key] },
                Callback = function(v)
                    S[key] = tonumber(v) or S[key]
                    if cb then cb() end
                end })
        end)
        if ok then ctl[key] = c end
    end
    local function refreshAll()
        for _, rec in pairs(doors) do applyVis(rec) end
    end

    head("Halloween Doors")
    tog("esp", "ESP Halloween Doors", refreshAll)
    tog("timer", "Timer", refreshAll)
    sld("espDist", "ESP Max Distance", 100, 5000, 50, refreshAll)

    head("Collect")
    tog("aura", "Collect Aura")
    sld("range", "Collect Range", 2, 20, 0.5)
    pcall(function() TabHW:Button({ Title = "Collect", Callback = function() task.spawn(collectNow) end }) end)
    tog("showBtn", "Show Collect Button", btnSet)

    head("Movement")
    sld("speed", "Tween Speed", 20, 300, 5)
    pcall(function() TabHW:Button({ Title = "Tween to Nearest Door", Callback = tweenToNearest }) end)
    pcall(function() TabHW:Button({ Title = "Teleport to Nearest Door", Callback = teleportToNearest }) end)

    ---------------- config ----------------
    function HW.collect()
        local out = {}
        for k, v in pairs(S) do out[k] = v end
        return out
    end
    function HW.apply(t)
        if type(t) ~= "table" then return end
        for k, v in pairs(t) do
            if S[k] ~= nil and type(S[k]) == type(v) then
                S[k] = v
                local c = ctl[k]
                if c then pcall(function() c:Set(v) end) end
            end
        end
        btnSet(S.showBtn)
        refreshAll()
    end
    end)
    ModsPending = ModsPending - 1
    if not ok then warn("[Hub] modul error: " .. tostring(err)) end
end)

------------------------------------------------------------------------
-- HIGURUMA VOTE VIEWER + INVISIBILITY
------------------------------------------------------------------------
EXTRA = {}
ModsPending = ModsPending + 1
task.spawn(function()
    local ok, err = pcall(function()
    local lp = LocalPlayer
    local function drop(t)
        for _, c in ipairs(t) do pcall(function() c:Disconnect() end) end
        table.clear(t)
    end

    ---------------- Vote Viewer ----------------
    local VV = { on=false }
    local NAMES = { "Denial", "Silence", "Confess" }
    local vgui, vtxt, vdom, vbox
    local dconns, wconns = {}, {}

    local function winid(d)
        local a = d:GetAttribute("DenialCount") or 0
        local b = d:GetAttribute("SilenceCount") or 0
        local c = d:GetAttribute("ConfessCount") or 0
        if a <= 0 and b <= 0 and c <= 0 then return nil, a, b, c end
        if a >= b and a >= c then return 1, a, b, c end
        if b >= c then return 2, a, b, c end
        return 3, a, b, c
    end

    local TweenService = game:GetService("TweenService")
    local COLORS = { Color3.fromRGB(235, 87, 87), Color3.fromRGB(86, 156, 255), Color3.fromRGB(255, 196, 70) }
    local vrows, vpill, vsub = {}, nil, nil

    local function vdraw()
        if not vtxt then return end
        if not vdom then
            if vpill then vpill.Text = "MENUNGGU"; vpill.TextColor3 = Color3.fromRGB(150, 150, 150) end
            if vsub then vsub.Text = "belum ada domain" end
            for i = 1, 3 do
                local r = vrows[i]
                if r then
                    r.count.Text = "0"
                    r.fill.Size = UDim2.new(0, 0, 1, 0)
                    r.name.TextColor3 = Color3.fromRGB(130, 130, 130)
                end
            end
            return
        end
        local w, a, b, c = winid(vdom)
        local vals = { a, b, c }
        local total = a + b + c
        if vpill then
            vpill.Text = w and NAMES[w]:upper() or "SERI"
            vpill.TextColor3 = w and COLORS[w] or Color3.fromRGB(200, 200, 200)
        end
        if vsub then vsub.Text = total .. " suara" end
        for i = 1, 3 do
            local r = vrows[i]
            if r then
                r.count.Text = tostring(vals[i])
                local frac = total > 0 and (vals[i] / total) or 0
                TweenService:Create(r.fill, TweenInfo.new(0.15, Enum.EasingStyle.Quad), { Size = UDim2.new(frac, 0, 1, 0) }):Play()
                local lead = (w == i)
                r.name.TextColor3 = lead and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(170, 170, 170)
                r.count.TextColor3 = lead and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(170, 170, 170)
                r.fill.BackgroundTransparency = lead and 0 or 0.45
            end
        end
    end

    local function vmake()
        if vgui then return end
        vgui = Instance.new("ScreenGui")
        vgui.Name = "VoteViewer"; vgui.DisplayOrder = 998
        vgui.ResetOnSpawn = false; vgui.IgnoreGuiInset = true
        pcall(function() vgui.Parent = (gethui and gethui()) or PlayerGui end)
        if not vgui.Parent then vgui.Parent = PlayerGui end

        local card = Instance.new("TextButton")
        card.AutoButtonColor = false; card.Text = ""; card.BorderSizePixel = 0
        card.AnchorPoint = Vector2.new(0.5, 0)
        card.Position = UDim2.new(0.5, 0, 0, 56)
        card.Size = UDim2.fromOffset(214, 118)
        card.BackgroundColor3 = Color3.fromRGB(14, 14, 18)
        card.BackgroundTransparency = 0.08
        card.Parent = vgui
        Instance.new("UICorner", card).CornerRadius = UDim.new(0, 12)
        local cst = Instance.new("UIStroke")
        cst.Color = Color3.fromRGB(70, 70, 90); cst.Thickness = 1.2; cst.Transparency = 0.2; cst.Parent = card
        local grad = Instance.new("UIGradient")
        grad.Rotation = 90
        grad.Color = ColorSequence.new(Color3.fromRGB(30, 30, 40), Color3.fromRGB(12, 12, 16))
        grad.Parent = card

        -- header
        local title = Instance.new("TextLabel")
        title.BackgroundTransparency = 1
        title.Position = UDim2.fromOffset(12, 8); title.Size = UDim2.fromOffset(110, 16)
        title.Font = Enum.Font.GothamBold; title.TextSize = 12
        title.TextXAlignment = Enum.TextXAlignment.Left
        title.TextColor3 = Color3.fromRGB(235, 235, 245)
        title.Text = "HIGURUMA VOTE"
        title.Parent = card
        vsub = Instance.new("TextLabel")
        vsub.BackgroundTransparency = 1
        vsub.Position = UDim2.fromOffset(12, 23); vsub.Size = UDim2.fromOffset(110, 12)
        vsub.Font = Enum.Font.Gotham; vsub.TextSize = 10
        vsub.TextXAlignment = Enum.TextXAlignment.Left
        vsub.TextColor3 = Color3.fromRGB(130, 130, 150)
        vsub.Text = ""
        vsub.Parent = card
        vpill = Instance.new("TextLabel")
        vpill.AnchorPoint = Vector2.new(1, 0)
        vpill.Position = UDim2.new(1, -10, 0, 10); vpill.Size = UDim2.fromOffset(78, 20)
        vpill.BackgroundColor3 = Color3.fromRGB(28, 28, 36)
        vpill.Font = Enum.Font.GothamBold; vpill.TextSize = 10
        vpill.TextColor3 = Color3.fromRGB(150, 150, 150)
        vpill.Text = "MENUNGGU"
        vpill.Parent = card
        Instance.new("UICorner", vpill).CornerRadius = UDim.new(1, 0)

        -- baris suara
        table.clear(vrows)
        for i = 1, 3 do
            local y = 42 + (i - 1) * 24
            local name = Instance.new("TextLabel")
            name.BackgroundTransparency = 1
            name.Position = UDim2.fromOffset(12, y); name.Size = UDim2.fromOffset(52, 18)
            name.Font = Enum.Font.GothamMedium; name.TextSize = 11
            name.TextXAlignment = Enum.TextXAlignment.Left
            name.TextColor3 = Color3.fromRGB(170, 170, 170)
            name.Text = NAMES[i]
            name.Parent = card

            local track = Instance.new("Frame")
            track.BorderSizePixel = 0
            track.Position = UDim2.fromOffset(66, y + 5); track.Size = UDim2.fromOffset(110, 8)
            track.BackgroundColor3 = Color3.fromRGB(34, 34, 44)
            track.Parent = card
            Instance.new("UICorner", track).CornerRadius = UDim.new(1, 0)
            local fill = Instance.new("Frame")
            fill.BorderSizePixel = 0
            fill.Size = UDim2.new(0, 0, 1, 0)
            fill.BackgroundColor3 = COLORS[i]
            fill.BackgroundTransparency = 0.45
            fill.Parent = track
            Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)

            local count = Instance.new("TextLabel")
            count.BackgroundTransparency = 1
            count.AnchorPoint = Vector2.new(1, 0)
            count.Position = UDim2.new(1, -10, 0, y); count.Size = UDim2.fromOffset(28, 18)
            count.Font = Enum.Font.GothamBold; count.TextSize = 12
            count.TextXAlignment = Enum.TextXAlignment.Right
            count.TextColor3 = Color3.fromRGB(170, 170, 170)
            count.Text = "0"
            count.Parent = card
            vrows[i] = { name = name, fill = fill, count = count }
        end
        vtxt = card

        local f = card
        local s0, p0
        wconns[#wconns + 1] = f.InputBegan:Connect(function(i)
            local u = i.UserInputType
            if u ~= Enum.UserInputType.Touch and u ~= Enum.UserInputType.MouseButton1 then return end
            s0, p0 = i.Position, f.Position
        end)
        wconns[#wconns + 1] = UserInputService.InputChanged:Connect(function(i)
            if not (s0 and p0) then return end
            local u = i.UserInputType
            if u ~= Enum.UserInputType.Touch and u ~= Enum.UserInputType.MouseMovement then return end
            local d = i.Position - s0
            f.Position = UDim2.new(p0.X.Scale, p0.X.Offset + d.X, p0.Y.Scale, p0.Y.Offset + d.Y)
        end)
        wconns[#wconns + 1] = UserInputService.InputEnded:Connect(function(i)
            local u = i.UserInputType
            if u == Enum.UserInputType.Touch or u == Enum.UserInputType.MouseButton1 then s0, p0 = nil, nil end
        end)
    end

    local function cleardom()
        drop(dconns)
        vdom = nil
        vdraw()
    end

    local function binddom(d)
        cleardom()
        if not d then return end
        vdom = d
        for _, a in ipairs({ "DenialCount", "SilenceCount", "ConfessCount" }) do
            dconns[#dconns + 1] = d:GetAttributeChangedSignal(a):Connect(vdraw)
        end
        vdraw()
    end

    local function bindbox(box)
        if vbox == box then return end
        vbox = box
        wconns[#wconns + 1] = box.ChildAdded:Connect(function(c)
            if c.Name == "Domain" then binddom(c) end
        end)
        wconns[#wconns + 1] = box.ChildRemoved:Connect(function(c)
            if c == vdom then cleardom() end
        end)
        binddom(box:FindFirstChild("Domain"))
    end

    function EXTRA.voteStop()
        VV.on = false
        cleardom()
        drop(wconns)
        vbox, vtxt = nil, nil
        table.clear(vrows)
        vpill, vsub = nil, nil
        if vgui then vgui:Destroy(); vgui = nil end
    end

    function EXTRA.voteSet(v)
        if v ~= true then EXTRA.voteStop() return end
        if VV.on then return end
        EXTRA.voteStop()
        VV.on = true
        vmake(); vdraw()
        local box = workspace:FindFirstChild("Domains")
        if box then
            bindbox(box)
        else
            wconns[#wconns + 1] = workspace.ChildAdded:Connect(function(c)
                if c.Name == "Domains" then bindbox(c) end
            end)
        end
    end

    ---------------- Invisibility ----------------
    local IV = { on=false }
    local OFF = 100
    local fake, rconn, cconn, cadd, crem, oc0, rj
    local parts, occ = {}, setmetatable({}, { __mode = "k" })

    local function rootj(c)
        local h = c and c:FindFirstChild("HumanoidRootPart")
        local j = h and h:FindFirstChild("RootJoint")
        if j then return j end
        local lt = c and c:FindFirstChild("LowerTorso")
        return lt and lt:FindFirstChild("Root") or nil
    end

    local function keep(p)
        if occ[p] == nil then occ[p] = p.CanCollide end
        parts[#parts + 1] = p
    end

    local function ivStep()
        local c = lp.Character
        local r = c and c:FindFirstChild("HumanoidRootPart")
        if not r then return end
        if rj and rj.Parent and oc0 then
            local t = oc0 - Vector3.new(0, OFF, 0)
            if rj.C0 ~= t then rj.C0 = t end
        end
        for i = 1, #parts do
            local p = parts[i]
            if p.Parent and p.CanCollide then p.CanCollide = false end
        end
        local lv = workspace.CurrentCamera.CFrame.LookVector
        local look = Vector3.new(lv.X, 0, lv.Z)
        if look.Magnitude > 0 then
            r.CFrame = CFrame.new(r.Position, r.Position + look.Unit)
        end
        if fake then fake.CFrame = r.CFrame * CFrame.new(0, 1.5, 0) end
    end

    local function killfb()
        if rconn then rconn:Disconnect(); rconn = nil end
        if fake then pcall(function() fake:Destroy() end); fake = nil end
        local c = lp.Character
        local h = c and c:FindFirstChildOfClass("Humanoid")
        if h and h.Health > 0 then
            h.AutoRotate = true
            workspace.CurrentCamera.CameraSubject = h
        end
    end

    local function ivStart(c)
        local hum = c and c:FindFirstChildOfClass("Humanoid")
        local hrp = c and c:FindFirstChild("HumanoidRootPart")
        if not (hum and hrp) then return false end
        killfb()
        rj = rootj(c)
        if rj then
            oc0 = rj.C0
            rj.C0 = oc0 - Vector3.new(0, OFF, 0)
        end
        table.clear(parts)
        for _, v in ipairs(c:GetDescendants()) do
            if v:IsA("BasePart") then keep(v) end
        end
        if cadd then cadd:Disconnect() end
        if crem then crem:Disconnect() end
        cadd = c.DescendantAdded:Connect(function(d) if d:IsA("BasePart") then keep(d) end end)
        crem = c.DescendantRemoving:Connect(function(d)
            if not d:IsA("BasePart") then return end
            for i = 1, #parts do
                if parts[i] == d then
                    parts[i] = parts[#parts]; parts[#parts] = nil
                    return
                end
            end
        end)
        pcall(function() lp.DevEnableMouseLock = true end)
        hum.AutoRotate = false
        local f = Instance.new("Part")
        f.Name = "FakeTorso"; f.Size = Vector3.new(2, 2, 1)
        f.Transparency = 1; f.CanCollide = false; f.Anchored = true
        f.Parent = workspace
        fake = f
        local cm = workspace.CurrentCamera
        cm.CameraType = Enum.CameraType.Custom
        cm.CameraSubject = f
        rconn = RunService.RenderStepped:Connect(function()
            if IV.on then ivStep() end
        end)
        return true
    end

    local function ivUndo()
        IV.on = false
        if cadd then cadd:Disconnect(); cadd = nil end
        if crem then crem:Disconnect(); crem = nil end
        killfb()
        local c = lp.Character
        if c then
            local j = (rj and rj.Parent) and rj or rootj(c)
            if j and oc0 then j.C0 = oc0 end
            for _, v in ipairs(c:GetDescendants()) do
                if v:IsA("BasePart") then
                    local o = occ[v]
                    v.CanCollide = (o == nil) or o
                end
            end
        end
        oc0, rj = nil, nil
        table.clear(parts)
    end

    function EXTRA.invisSet(v)
        if v ~= true then
            if cconn then cconn:Disconnect(); cconn = nil end
            ivUndo()
            return true
        end
        if IV.on then return true end
        IV.on = true
        if not ivStart(lp.Character) then
            IV.on = false
            return false
        end
        if not cconn then
            cconn = lp.CharacterAdded:Connect(function(c)
                if not IV.on then return end
                oc0, rj = nil, nil
                c:WaitForChild("HumanoidRootPart", 5)
                c:WaitForChild("Humanoid", 5)
                if IV.on then ivStart(c) end
            end)
        end
        return true
    end
    end)
    ModsPending = ModsPending - 1
    if not ok then warn("[Hub] modul error: " .. tostring(err)) end
end)

------------------------------------------------------------------------
-- ESP+ (semua setting ESP: box, skeleton, tracer, chams, health, label, item)
------------------------------------------------------------------------
ESPX = {}
ModsPending = ModsPending + 1
task.spawn(function()
    local ok, err = pcall(function()
    local lp = LocalPlayer
    local floor, clamp, max, min, abs = math.floor, math.clamp, math.max, math.min, math.abs
    local V2 = Vector2.new
    local hasDraw = (typeof(Drawing) == "table" or typeof(Drawing) == "userdata") and Drawing.new ~= nil

    local S = {
        on=false, maxd=1500, maxn=12, thick=1, tsize=14, lod=250, auto=true,
        color=Color3.fromRGB(0, 255, 255), outc=Color3.fromRGB(0, 0, 0),
        lockOn=false, lockc=Color3.fromRGB(255, 50, 50),
        corner=true, box=false, outline=true,
        headdot=false, dotsize=4,
        skel=false, skelc=Color3.fromRGB(255, 255, 255),
        tracer=false, tfrom="Bottom",
        name=true, npos="Top", char=false, cpos="Top",
        dist=false, dpos="Bottom", kills=false, kpos="Bottom",
        stun=false, spos="Top", stunc=Color3.fromRGB(255, 210, 60),
        hbar=false, hside="Left", hpt=false, hpos="Right", hbc=Color3.fromRGB(0, 255, 0),
        cham=false, chamc=Color3.fromRGB(0, 255, 255), chamoc=Color3.fromRGB(255, 255, 255),
        chamF=0.5, chamO=0,
        evade=false, scham=false, schamc=Color3.fromRGB(255, 80, 80),
        reveal=false,
        itemOn=false, imaxd=500, ic=Color3.fromRGB(255, 200, 60),
        icorner=true, ibox=false, iname=true, idist=false, icham=false,
    }
    ESPX.S = S
    local CHARMAP = { Itadori = "Yuji" }

    ---------------- pool Drawing ----------------
    local pool = { Line={}, Square={}, Text={}, Circle={} }
    local used = { Line=0, Square=0, Text=0, Circle=0 }

    local function get(kind)
        used[kind] = used[kind] + 1
        local p = pool[kind]
        local o = p[used[kind]]
        if not o then
            o = Drawing.new(kind)
            p[used[kind]] = o
        end
        o.Transparency = 1
        o.Visible = true
        return o
    end

    local function finishFrame()
        for kind, p in pairs(pool) do
            for i = used[kind] + 1, #p do
                if p[i].Visible then p[i].Visible = false end
            end
            used[kind] = 0
        end
    end

    local function line(a, b, c, th)
        local l = get("Line")
        l.From = a; l.To = b; l.Color = c; l.Thickness = th
    end
    local function rect(x, y, w, h, c, th)
        local q = get("Square")
        q.Filled = false; q.Position = V2(x, y); q.Size = V2(w, h)
        q.Color = c; q.Thickness = th
    end
    local function text(pos, str, c, sz, center)
        local t = get("Text")
        t.Text = str; t.Position = pos; t.Color = c; t.Size = sz
        t.Center = center; t.Outline = true; t.OutlineColor = S.outc
    end
    local function dot(pos, r, c, th)
        local o = get("Circle")
        o.Filled = false; o.Position = pos; o.Radius = r
        o.Color = c; o.Thickness = th; o.NumSides = 12
    end

    ---------------- chams (Highlight) ----------------
    local hls = {}
    local function chams(m, fill, out, ft, ot)
        local h = hls[m]
        if not (h and h.Parent) then
            h = Instance.new("Highlight")
            h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
            h.Adornee = m
            h.Parent = m
            hls[m] = h
        end
        h.FillColor = fill; h.OutlineColor = out
        h.FillTransparency = ft; h.OutlineTransparency = ot
    end
    local function unchams(m)
        local h = hls[m]
        if h then
            pcall(function() h:Destroy() end)
            hls[m] = nil
        end
    end
    local function clearChams()
        for m in pairs(hls) do unchams(m) end
    end

    ---------------- helper game ----------------
    local function stunOf(m)
        if (m:GetAttribute("Ragdoll") or 0) > 0 then return "Ragdoll" end
        local inf = m:FindFirstChild("Info")
        if not inf then return nil end
        if inf:FindFirstChild("Knockback") then return "Knocked" end
        if inf:FindFirstChild("Stun") then return "Stunned" end
        return nil
    end

    local killCache = {}
    local function killsOf(m)
        local kv = killCache[m]
        if not (kv and kv.Parent) then
            local plr = Players:GetPlayerFromCharacter(m)
            local ls = plr and plr:FindFirstChild("leaderstats")
            local hid = ls and ls:FindFirstChild("Hidden")
            kv = (hid and hid:FindFirstChild("Kills")) or (ls and ls:FindFirstChild("Kills"))
            killCache[m] = kv
        end
        return kv and kv.Value or nil
    end

    local motorCache = {}
    local function motorsOf(m)
        local d = motorCache[m]
        local now = os.clock()
        if not d or now - d.t > 2 then
            local list = {}
            for _, v in ipairs(m:GetDescendants()) do
                if v:IsA("Motor6D") and v.Part0 and v.Part1 then list[#list + 1] = v end
            end
            d = { t = now, list = list }
            motorCache[m] = d
        end
        return d.list
    end

    ---------------- render ----------------
    local fpsAvg, frame = 60, 0

    local function drawTarget(m, root, dist, cam, vp, tgt, light)
        local hum = m:FindFirstChildOfClass("Humanoid")
        if not hum or hum.Health <= 0 then unchams(m) return end

        local stn = stunOf(m)
        -- chams
        if S.cham or S.evade or (S.scham and stn) then
            local fill = S.chamc
            if S.scham and stn then
                fill = S.schamc
            elseif S.evade then
                local ev = clamp((m:GetAttribute("Evade") or 0) / 50, 0, 1)
                fill = Color3.new(1 - ev, ev, 0)
            elseif S.lockOn and tgt and m == tgt then
                fill = S.lockc
            end
            chams(m, fill, S.chamoc, S.chamF, S.chamO)
        else
            unchams(m)
        end

        local head = m:FindFirstChild("Head")
        local top = (head and head.Position or root.Position + Vector3.new(0, 2, 0)) + Vector3.new(0, 0.9, 0)
        local bot = root.Position - Vector3.new(0, 3, 0)
        local tp, tv = cam:WorldToViewportPoint(top)
        local bp, bv = cam:WorldToViewportPoint(bot)
        if not (tv and bv) then return end

        local bh = abs(bp.Y - tp.Y)
        local bw = bh * 0.55
        local x, y = tp.X - bw / 2, min(tp.Y, bp.Y)
        local c = (S.lockOn and tgt and m == tgt) and S.lockc or S.color
        local th = S.thick
        local far = dist > S.lod

        -- box
        if S.box then
            if S.outline then rect(x, y, bw, bh, S.outc, th + 2) end
            rect(x, y, bw, bh, c, th)
        end
        if S.corner then
            local L = min(bw, bh) * 0.28
            local function corner(px, py, dx, dy)
                if S.outline then
                    line(V2(px, py), V2(px + dx * L, py), S.outc, th + 2)
                    line(V2(px, py), V2(px, py + dy * L), S.outc, th + 2)
                end
                line(V2(px, py), V2(px + dx * L, py), c, th)
                line(V2(px, py), V2(px, py + dy * L), c, th)
            end
            corner(x, y, 1, 1); corner(x + bw, y, -1, 1)
            corner(x, y + bh, 1, -1); corner(x + bw, y + bh, -1, -1)
        end

        -- head dot
        if S.headdot and head then
            local hp2, hv = cam:WorldToViewportPoint(head.Position)
            if hv then
                if S.outline then dot(V2(hp2.X, hp2.Y), S.dotsize, S.outc, th + 2) end
                dot(V2(hp2.X, hp2.Y), S.dotsize, c, th)
            end
        end

        -- skeleton
        if S.skel and not far and not light then
            for _, mo in ipairs(motorsOf(m)) do
                local p0, p1 = mo.Part0, mo.Part1
                if p0 and p1 and p0.Parent and p1.Parent then
                    local a, av = cam:WorldToViewportPoint(p0.Position)
                    local b, bv2 = cam:WorldToViewportPoint(p1.Position)
                    if av and bv2 then line(V2(a.X, a.Y), V2(b.X, b.Y), S.skelc, th) end
                end
            end
        end

        -- tracer
        if S.tracer then
            local o
            if S.tfrom == "Bottom" then o = V2(vp.X / 2, vp.Y)
            elseif S.tfrom == "Top" then o = V2(vp.X / 2, 0)
            elseif S.tfrom == "Mouse" then
                local ml = UserInputService:GetMouseLocation()
                o = V2(ml.X, ml.Y)
            else o = V2(vp.X / 2, vp.Y / 2) end
            local to = V2(x + bw / 2, y + bh)
            if S.outline then line(o, to, S.outc, th + 2) end
            line(o, to, c, th)
        end

        -- health bar
        local padL, padR = 0, 0
        if S.hbar then
            local ratio = clamp(hum.Health / max(hum.MaxHealth, 1), 0, 1)
            local fh = bh * ratio
            local bx
            if S.hside == "Left" then bx = x - 4; padL = 8 else bx = x + bw + 4; padR = 8 end
            if S.outline then line(V2(bx, y - 1), V2(bx, y + bh + 1), S.outc, 5) end
            if fh > 0.5 then line(V2(bx, y + bh), V2(bx, y + bh - fh), S.hbc, 3) end
        end

        -- label
        local sT, sB, sL, sR = 2, 2, 0, 0
        local sz = S.tsize
        local function label(txt, side, col)
            if side == "Top" then
                text(V2(x + bw * 0.5, y - sT - sz), txt, col, sz, true); sT = sT + sz + 2
            elseif side == "Bottom" then
                text(V2(x + bw * 0.5, y + bh + sB), txt, col, sz, true); sB = sB + sz + 2
            elseif side == "Left" then
                text(V2(x - 6 - padL - #txt * sz * 0.55, y + sL), txt, col, sz, false); sL = sL + sz + 2
            else
                text(V2(x + bw + 6 + padR, y + sR), txt, col, sz, false); sR = sR + sz + 2
            end
        end

        if S.name then label(m.Name, S.npos, c) end
        if S.stun and stn then label(stn, S.spos, S.stunc) end
        if not (far or light) then
            if S.char then
                local ms = m:GetAttribute("Moveset")
                if ms then label(CHARMAP[ms] or ms, S.cpos, c) end
            end
            if S.dist then label(floor(dist) .. " studs", S.dpos, c) end
            if S.hpt then label(floor(hum.Health) .. " HP", S.hpos, S.hbc) end
            if S.kills then
                local n = killsOf(m)
                if n then label(n .. " kills", S.kpos, c) end
            end
        end
    end

    -- item ESP
    local ihls = {}
    local function itemChams(p, on)
        local h = ihls[p]
        if not on then
            if h then pcall(function() h:Destroy() end); ihls[p] = nil end
            return
        end
        if not (h and h.Parent) then
            h = Instance.new("Highlight")
            h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
            h.Adornee = p; h.Parent = p
            ihls[p] = h
        end
        h.FillColor = S.ic; h.OutlineColor = S.ic
        h.FillTransparency = 0.5; h.OutlineTransparency = 0
    end

    local function drawItem(p, dist, cam)
        local cf, sz = p.CFrame, p.Size / 2
        local minX, minY, maxX, maxY = math.huge, math.huge, -math.huge, -math.huge
        local seen = false
        for sx = -1, 1, 2 do
            for sy = -1, 1, 2 do
                for sz2 = -1, 1, 2 do
                    local pt, vis = cam:WorldToViewportPoint(cf:PointToWorldSpace(Vector3.new(sx * sz.X, sy * sz.Y, sz2 * sz.Z)))
                    if vis then
                        seen = true
                        minX, minY = min(minX, pt.X), min(minY, pt.Y)
                        maxX, maxY = max(maxX, pt.X), max(maxY, pt.Y)
                    end
                end
            end
        end
        if not seen then return end
        local w, h = maxX - minX, maxY - minY
        local c, th = S.ic, S.thick
        if S.ibox then
            if S.outline then rect(minX, minY, w, h, S.outc, th + 2) end
            rect(minX, minY, w, h, c, th)
        end
        if S.icorner then
            local L = min(w, h) * 0.28
            local function corner(px, py, dx, dy)
                if S.outline then
                    line(V2(px, py), V2(px + dx * L, py), S.outc, th + 2)
                    line(V2(px, py), V2(px, py + dy * L), S.outc, th + 2)
                end
                line(V2(px, py), V2(px + dx * L, py), c, th)
                line(V2(px, py), V2(px, py + dy * L), c, th)
            end
            corner(minX, minY, 1, 1); corner(maxX, minY, -1, 1)
            corner(minX, maxY, 1, -1); corner(maxX, maxY, -1, -1)
        end
        local ty = minY - S.tsize - 2
        if S.iname then text(V2(minX + w / 2, ty), p.Name, c, S.tsize, true); ty = ty - S.tsize - 2 end
        if S.idist then text(V2(minX + w / 2, maxY + 2), floor(dist) .. " studs", c, S.tsize, true) end
    end

    local function clearAll()
        finishFrame()
        clearChams()
        for p in pairs(ihls) do itemChams(p, false) end
    end

    RunService.RenderStepped:Connect(function(dt)
        if dt > 0 then fpsAvg = fpsAvg + (1 / dt - fpsAvg) * 0.05 end
        if not hasDraw then return end
        if not (S.on or S.itemOn) then
            if used.Line + used.Square + used.Text + used.Circle > 0 or next(hls) or next(ihls) then clearAll() end
            -- sembunyikan sisa drawing dari frame sebelumnya
            finishFrame()
            return
        end
        local light = false
        if S.auto and fpsAvg < 40 then
            frame = frame + 1
            if frame % 2 == 0 then return end
            light = true
        end

        local cam = workspace.CurrentCamera
        local vp = cam.ViewportSize
        local origin = cam.CFrame.Position
        local tgt = lockedTarget

        if S.on then
            local box = workspace:FindFirstChild("Characters")
            local list = {}
            if box then
                for _, m in ipairs(box:GetChildren()) do
                    if m ~= lp.Character and m:IsA("Model") then
                        local r = m:FindFirstChild("HumanoidRootPart")
                        if r then
                            local d = (r.Position - origin).Magnitude
                            if d <= S.maxd then list[#list + 1] = { m = m, r = r, d = d } end
                        end
                    end
                end
            end
            table.sort(list, function(a, b) return a.d < b.d end)
            local limit = light and max(floor(S.maxn / 2), 1) or S.maxn
            local live = {}
            for i = 1, min(#list, limit) do
                local e = list[i]
                live[e.m] = true
                drawTarget(e.m, e.r, e.d, cam, vp, tgt, light)
            end
            for m in pairs(hls) do
                if not live[m] then unchams(m) end
            end
        else
            clearChams()
        end

        if S.itemOn then
            local box = workspace:FindFirstChild("Items")
            local live, n = {}, 0
            if box then
                for _, p in ipairs(box:GetChildren()) do
                    if p:IsA("BasePart") then
                        local d = (p.Position - origin).Magnitude
                        if d <= S.imaxd and n < 30 then
                            n = n + 1
                            live[p] = true
                            drawItem(p, d, cam)
                            itemChams(p, S.icham)
                        end
                    end
                end
            end
            for p in pairs(ihls) do
                if not live[p] then itemChams(p, false) end
            end
        else
            for p in pairs(ihls) do itemChams(p, false) end
        end

        finishFrame()
    end)

    Players.PlayerRemoving:Connect(function(plr)
        if plr.Character then killCache[plr.Character] = nil end
    end)

    ---------------- Cooldown Revealer ----------------
    local rguis, revconns = {}, {}
    local function rclear(m)
        local g = rguis[m]
        if g then
            if g.Parent then g:Destroy() end
            rguis[m] = nil
        end
    end
    local function radd(m)
        if not S.reveal or m == lp.Character or rguis[m] then return end
        local u = ReplicatedStorage:FindFirstChild("Utils")
        local ref = u and u:FindFirstChild("Reveal")
        if not ref then return end
        local r = m:FindFirstChild("HumanoidRootPart")
        if not r then return end
        local g = ref:Clone()
        g.MaxDistance = S.maxd
        local h = g:FindFirstChild("Handle")
        if h then h.Enabled = true end
        g.Parent = r
        rguis[m] = g
    end
    function ESPX.setReveal(v)
        S.reveal = v == true
        for _, c in ipairs(revconns) do pcall(function() c:Disconnect() end) end
        table.clear(revconns)
        if not S.reveal then
            for m in pairs(rguis) do rclear(m) end
            return
        end
        local box = workspace:FindFirstChild("Characters")
        if not box then S.reveal = false return end
        for _, m in ipairs(box:GetChildren()) do radd(m) end
        revconns[1] = box.ChildAdded:Connect(function(m) task.wait(0.4); radd(m) end)
        revconns[2] = box.ChildRemoved:Connect(rclear)
    end

    ---------------- UI ----------------
    local sides4 = { "Top", "Bottom", "Left", "Right" }
    local controls = {}
    ESPX.controls = controls

    local function head(title)
        pcall(function() TabESPX:Paragraph({ Title = title, Content = "" }) end)
    end
    local function tog(key, title, cb)
        local ok, ctl = pcall(function()
            return TabESPX:Toggle({ Title = title, Value = S[key], Callback = function(v)
                S[key] = v
                if cb then cb(v) end
            end })
        end)
        if ok then controls[key] = ctl end
    end
    local function sld(key, title, lo, hi, step)
        local ok, ctl = pcall(function()
            return TabESPX:Slider({ Title = title, Step = step or 1,
                Value = { Min = lo, Max = hi, Default = S[key] },
                Callback = function(v) S[key] = tonumber(v) or S[key] end })
        end)
        if ok then controls[key] = ctl end
    end
    local function ddn(key, title, values)
        local ok, ctl = pcall(function()
            return TabESPX:Dropdown({ Title = title, Values = values, Value = S[key],
                Callback = function(v) S[key] = v end })
        end)
        if ok then controls[key] = ctl end
    end
    local function clr(key, title)
        local ok, ctl = pcall(function()
            return TabESPX:Colorpicker({ Title = title, Default = S[key],
                Callback = function(v) if typeof(v) == "Color3" then S[key] = v end end })
        end)
        if ok then controls[key] = ctl end
    end

    if not hasDraw then
        pcall(function()
            TabESPX:Paragraph({ Title = "Drawing API tidak ada", Content = "Executor kamu tidak support Drawing. ESP+ tidak bisa dipakai." })
        end)
    end

    head("Player ESP")
    tog("on", "ESP Players")
    sld("maxd", "Max Distance", 50, 3000, 50)
    sld("maxn", "Max Targets", 1, 30, 1)
    sld("thick", "Thickness", 1, 5, 1)
    sld("tsize", "Text Size", 8, 26, 1)
    sld("lod", "Detail Cutoff", 50, 2000, 25)
    tog("auto", "Auto Performance")
    clr("color", "Colour")
    clr("outc", "Outline Colour")
    tog("lockOn", "Colour Locked Target")
    clr("lockc", "Locked Target Colour")

    head("Boxes")
    tog("corner", "Corner Boxes")
    tog("box", "Full Boxes")
    tog("outline", "Outlines")
    tog("headdot", "Head Dots")
    sld("dotsize", "Dot Size", 2, 12, 1)
    tog("skel", "Skeletons")
    clr("skelc", "Skeleton Colour")
    tog("tracer", "Tracers")
    ddn("tfrom", "Tracer From", { "Bottom", "Middle", "Top", "Mouse" })

    head("Text")
    tog("name", "Name")
    ddn("npos", "Name Side", sides4)
    tog("char", "Character")
    ddn("cpos", "Character Side", sides4)
    tog("dist", "Distance")
    ddn("dpos", "Distance Side", sides4)
    tog("kills", "Kills")
    ddn("kpos", "Kills Side", sides4)
    tog("stun", "Stun ESP")
    ddn("spos", "Stun Side", sides4)
    clr("stunc", "Stun Colour")

    head("Health / Chams")
    tog("hbar", "Health Bar")
    ddn("hside", "Bar Side", { "Left", "Right" })
    tog("hpt", "Health Text")
    ddn("hpos", "Text Side", sides4)
    clr("hbc", "Health Colour")
    tog("cham", "Chams")
    clr("chamc", "Cham Fill")
    clr("chamoc", "Cham Outline")
    sld("chamF", "Fill Transparency", 0, 1, 0.05)
    sld("chamO", "Outline Transparency", 0, 1, 0.05)
    tog("evade", "Evasive Chams")
    tog("scham", "Stun Chams")
    clr("schamc", "Stun Cham Fill")
    tog("reveal", "Cooldown Revealer", function(v) ESPX.setReveal(v) end)

    head("Item ESP")
    tog("itemOn", "Item ESP")
    sld("imaxd", "Item Max Distance", 50, 2000, 25)
    clr("ic", "Item Colour")
    tog("icorner", "Item Corner Boxes")
    tog("ibox", "Item Full Boxes")
    tog("iname", "Item Names")
    tog("idist", "Item Distance")
    tog("icham", "Item Chams")

    ---------------- simpan / muat config ----------------
    function ESPX.collect()
        local out = {}
        for k, v in pairs(S) do
            if typeof(v) == "Color3" then
                out[k] = { c = { floor(v.R * 255), floor(v.G * 255), floor(v.B * 255) } }
            elseif type(v) == "boolean" or type(v) == "number" or type(v) == "string" then
                out[k] = v
            end
        end
        return out
    end

    function ESPX.apply(t)
        if type(t) ~= "table" then return end
        for k, v in pairs(t) do
            if S[k] ~= nil then
                local val = v
                if type(v) == "table" and v.c then val = Color3.fromRGB(v.c[1], v.c[2], v.c[3]) end
                if typeof(S[k]) == typeof(val) then
                    S[k] = val
                    local ctl = controls[k]
                    if ctl then
                        pcall(function() ctl:Set(val) end)
                        if type(val) == "string" then pcall(function() ctl:Select(val) end) end
                    end
                end
            end
        end
        ESPX.setReveal(S.reveal)
    end
    end)
    ModsPending = ModsPending - 1
    if not ok then warn("[Hub] modul error: " .. tostring(err)) end
end)

------------------------------------------------------------------------
-- STATUS
------------------------------------------------------------------------
local statusParagraph=TabMain:Paragraph({Title="Status",Content="Idle"})

local function updateStatus()
    local content="Idle"
    if lockedTarget then
        local name=lockedTarget.Name
        for _,p in ipairs(Players:GetPlayers()) do if p.Character==lockedTarget then name=p.Name; break end end
        local myChar=LocalPlayer.Character; local myRoot=myChar and myChar:FindFirstChild("HumanoidRootPart")
        local tRoot=lockedTarget:FindFirstChild("HumanoidRootPart")
        if myRoot and tRoot then content="Target: "..name..string.format(" | %.1f st",(myRoot.Position-tRoot.Position).Magnitude)
        else content="Target: "..name end
    elseif lockOnEnabled then content="Active — no target found" end
    pcall(function() statusParagraph:Set({Title="Status",Content=content}) end)
end

RunService.Heartbeat:Connect(function()
    LockRing.Enabled=lockOnEnabled
    if not lockOnEnabled then return end
    updateStatus()
end)

------------------------------------------------------------------------
-- CONFIG SYSTEM
------------------------------------------------------------------------
local function collectState()
    return {
        toggles={
            lockOnEnabled=lockOnEnabled,
            groundPitchEnabled=groundPitchEnabled, noStunEnabled=noStunEnabled,
            autoShutUpEnabled=autoShutUpEnabled,
            autoRatioEnabled=autoRatioEnabled, autoPerfectSwapEnabled=autoPerfectSwapEnabled,
            swapSpamEnabled=SW.spamOn, psAnimEnabled=SW.animOn,
            autoQTEEnabled=autoQTEEnabled, autoMahitoEnabled=autoMahitoEnabled,
            espAllEnabled=espAllEnabled, espOptimizeActive=espOptimizeActive,
            showLockBtn=LockBtn.Visible, buttonsDraggable=buttonsDraggable,
            m1VariantMode=m1VariantMode,
            dashPredEnabled=DP.enabled, attackPredEnabled=DP.attackPred, dpMethod=DP.method, atkTargetBy=DP.targetBy, dpBlockEnabled=DP.block,
            autoPunishEnabled=DP.punishBase, autoPunishSGEnabled=DP.punishSG, voteEnabled=EXTRA.voteWanted or false,
        },
        buttons={
            lockBtn={xScale=LockBtn.Position.X.Scale,xOffset=LockBtn.Position.X.Offset,yScale=LockBtn.Position.Y.Scale,yOffset=LockBtn.Position.Y.Offset},
        },
        esp=(ESPX.collect and ESPX.collect() or {}),
        ab=(AB.collect and AB.collect() or {}),
        bb=(BBX.collect and BBX.collect() or {}),
        hw=(HW.collect and HW.collect() or {}),
    }
end

local function applyConfig(cfg)
    if not cfg then return end; local t=cfg.toggles or {}
    local function setTR(key,val) if val==nil then return end; pcall(function() if TR[key] then TR[key]:Set(val) end end) end
    setTR("lockOn",t.lockOnEnabled)
    setTR("groundPitch",t.groundPitchEnabled); setTR("noStun",t.noStunEnabled)
    setTR("autoShutUp",t.autoShutUpEnabled); setTR("autoRatio",t.autoRatioEnabled)
    setTR("autoPerfectSwap",t.autoPerfectSwapEnabled); setTR("autoQTE",t.autoQTEEnabled)
    setTR("swapSpam",t.swapSpamEnabled); setTR("autoPerfectSwapAnim",t.psAnimEnabled)
    setTR("autoMahito",t.autoMahitoEnabled); setTR("espAll",t.espAllEnabled)
    setTR("espOptimize",t.espOptimizeActive)
    setTR("showLockBtn",t.showLockBtn); setTR("unlockBtns",t.buttonsDraggable)
    setTR("dashPred",t.dashPredEnabled); setTR("attackPred",t.attackPredEnabled); setTR("dpBlock",t.dpBlockEnabled)
    setTR("autoPunish",t.autoPunishEnabled); setTR("autoPunishSG",t.autoPunishSGEnabled); setTR("vote",t.voteEnabled)
    if t.dpMethod and DP.setMethod then DP.setMethod(t.dpMethod); pcall(function() if TR.dpMethodDD then TR.dpMethodDD:Set(t.dpMethod) end end) end
    if t.atkTargetBy and DP.setTargetBy then DP.setTargetBy(t.atkTargetBy); pcall(function() if TR.atkTargetDD then TR.atkTargetDD:Set(t.atkTargetBy) end end) end
    if t.m1VariantMode then m1VariantMode=t.m1VariantMode; selectedVariant=t.m1VariantMode; pcall(function() if TR.m1VariantDD then TR.m1VariantDD:Set(t.m1VariantMode) end end) end
    if cfg.esp and ESPX.apply then ESPX.apply(cfg.esp) end
    if cfg.ab and AB.apply then AB.apply(cfg.ab) end
    if cfg.bb and BBX.apply then BBX.apply(cfg.bb) end
    if cfg.hw and HW.apply then HW.apply(cfg.hw) end
    local b=cfg.buttons or {}
    if b.lockBtn then LockBtn.Position=UDim2.new(b.lockBtn.xScale,b.lockBtn.xOffset,b.lockBtn.yScale,b.lockBtn.yOffset) end
end

local function getConfigNames()
    local all=loadAllConfigs(); local names={}
    for name in pairs(all) do table.insert(names,name) end; table.sort(names)
    if #names==0 then names={"(no configs)"} end; return names
end

local configDropdown
local function refreshConfigDropdown() pcall(function() if configDropdown then configDropdown:Refresh(getConfigNames(),nil) end end) end

------------------------------------------------------------------------
-- WIND UI — MAIN TAB
------------------------------------------------------------------------

TR.lockOn=TabMain:Toggle({Title="Lock On",Value=false,Callback=function(v)
    lockOnEnabled=v; LockRing.Enabled=lockOnEnabled
    if v then lockedTarget=findNearestToCrosshair(); if lockedTarget then startCameraLock() end
    else stopCameraLock(); lockedTarget=nil end
    updateStatus()
end})


TR.dashPred=TabMain:Toggle({Title="Dash Pred",Value=false,Callback=function(v) DP.setEnabled(v) end})
TR.attackPred=TabMain:Toggle({Title="Attack Pred",Value=false,Callback=function(v) DP.setAttackPred(v) end})
TR.atkTargetDD=TabMain:Dropdown({Title="Target By",Values={"Normal","Lock on"},Value="Normal",Callback=function(v) DP.setTargetBy(v) end})
TR.dpMethodDD=TabMain:Dropdown({Title="Pred Method",Values={"Body","Camera"},Value="Body",Callback=function(v) DP.setMethod(v) end})
TR.dpBlock=TabMain:Toggle({Title="Dash Pred Block",Value=true,Callback=function(v) DP.setBlock(v) end})

TR.vote=TabMain:Toggle({Title="Higuruma Vote Viewer",Value=false,Callback=function(v) EXTRA.voteWanted=v; EXTRA.voteSet(v) end})

TR.invis=TabMain:Toggle({Title="Invisibility",Value=false,Callback=function(v)
    local ok=EXTRA.invisSet(v)
    if v and not ok then notifyWind("Invisibility","no character to hide",2); pcall(function() TR.invis:Set(false) end) end
end})

TR.groundPitch=TabMain:Toggle({Title="Ground Pitch Aimable",Value=false,Callback=function(v) if v then startGroundPitch() else stopGroundPitch() end end})

TR.noStun=TabMain:Toggle({Title="No Stun",Value=false,Callback=function(v) noStunEnabled=v; if v then startNoStun() else stopNoStun() end end})

TR.m1VariantDD=TabMain:Dropdown({Title="M1 Variant",Values={"Up","Down","None"},Value="None",Callback=function(v) selectedVariant=v end})
TabMain:Button({Title="Change M1 Variant",Callback=function() m1VariantMode=selectedVariant; notifyWind("M1 Variant","Applied: "..m1VariantMode,2) end})

------------------------------------------------------------------------
-- VISUAL TAB
------------------------------------------------------------------------
TR.espAll=TabVisual:Toggle({Title="ESP All Players",Value=false,Callback=function(v)
    espAllEnabled=v
    if espOptimizeActive then if v then clearAllESP(); for _,plr in ipairs(Players:GetPlayers()) do buildPlayerESPOpt(plr) end else clearAllESP() end
    else refreshESP() end
end})
TR.espOptimize=TabVisual:Toggle({Title="Optimize ESP",Value=false,Callback=function(v)
    if v then startOptimizeESP(); notifyWind("Optimize ESP","ON",2) else stopOptimizeESP(); notifyWind("Optimize ESP","OFF",2) end
end})
TabVisual:Paragraph({Title="ESP Info",Content="Player=biru, Dummy=orange."})

------------------------------------------------------------------------
-- AUTO TAB
------------------------------------------------------------------------
TR.autoShutUp=TabAuto:Toggle({Title="Auto Shut Up!",Value=false,Callback=function(v) autoShutUpEnabled=v end})
TR.autoRatio=TabAuto:Toggle({Title="Auto Ratio",Value=false,Callback=function(v) autoRatioEnabled=v; if v then startAutoRatio() else stopAutoRatio() end end})
TR.autoPerfectSwap=TabAuto:Toggle({Title="Auto Perfect Swap",Value=false,Callback=function(v) autoPerfectSwapEnabled=v end})
TR.swapSpam=TabAuto:Toggle({Title="Swap Spam",Value=false,Callback=function(v) SW.setSpam(v) end})
TR.autoPerfectSwapAnim=TabAuto:Toggle({Title="Auto Perfect Swap (Animation)",Value=false,Callback=function(v) SW.setAnim(v) end})
TR.autoQTE=TabAuto:Toggle({Title="Auto QTE",Value=false,Callback=function(v) autoQTEEnabled=v; if v then startQTE() else stopQTE() end end})
TR.autoMahito=TabAuto:Toggle({Title="Auto Mahito Black Flash",Value=false,Callback=function(v) autoMahitoEnabled=v end})

------------------------------------------------------------------------
-- TELEPORT TAB
------------------------------------------------------------------------
local LOCATION_NAMES={"tze's workplace","twin tower","sewer","karaoke","Bowling Valley","Musical Room","Gas Station","Reimu","Sasa Lele","Secret spot","secret spot 2","graveyard"}
local LOCATIONS={
    ["tze's workplace"]=function() return workspace.Map.Destructible.Model:GetChildren()[744] end,
    ["twin tower"]=function() return workspace.Map.Destructible.Model.Towers.Model:GetChildren()[19] end,
    ["sewer"]=function() return workspace.Map.Core.Radio end,
    ["karaoke"]=function() return workspace.Map.Core.Karaoke end,
    ["Bowling Valley"]=function() return workspace.Map.Core.Model.BowlingAlley end,
    ["Musical Room"]=function() return workspace.Map.Destructible.Model.Talk.Model:GetChildren()[14] end,
    ["Gas Station"]=function() return workspace.Map.Destructible.Model["Grocery Store"]:GetChildren()[154] end,
    ["Reimu"]=function() return workspace.Map.Destructible.Model.Plank:GetChildren()[2] end,
    ["Sasa Lele"]=function() return workspace.Map.Destructible.Model.Mall:GetChildren()[707] end,
    ["Secret spot"]=function() return workspace.Map.Destructible.Model.Sewer.catwalk:GetChildren()[16] end,
    ["secret spot 2"]=function() return workspace.Map.Destructible.Model.Sewer.catwalk:GetChildren()[21] end,
    ["graveyard"]=function() return workspace.Map.Destructible.Model:GetChildren()[434] end,
}

local function getPlayerNames()
    local names={}; for _,plr in ipairs(Players:GetPlayers()) do if plr~=LocalPlayer then table.insert(names,plr.Name) end end
    if #names==0 then names={"(no players)"} end; return names
end

local selPlayer,selLocation=nil,nil

local pDropTeleport=TabTeleport:Dropdown({Title="Select Player",Values=getPlayerNames(),Value=nil,Callback=function(v) if v~="(no players)" then selPlayer=v end end})
TabTeleport:Button({Title="Refresh Player List",Callback=function() selPlayer=nil; pcall(function() pDropTeleport:Refresh(getPlayerNames(),nil) end) end})
TabTeleport:Button({Title="Teleport to Player",Callback=function()
    if not selPlayer then return end; local t=Players:FindFirstChild(selPlayer); if not t or not t.Character then return end
    local tHRP=t.Character:FindFirstChild("HumanoidRootPart"); if not tHRP then return end
    local myChar=LocalPlayer.Character; local myHRP=myChar and myChar:FindFirstChild("HumanoidRootPart"); if not myHRP then return end
    myHRP.AssemblyLinearVelocity=Vector3.zero; myHRP.AssemblyAngularVelocity=Vector3.zero; myChar:PivotTo(CFrame.new(tHRP.Position+Vector3.new(0,3,0)))
end})
TabTeleport:Dropdown({Title="Select Location",Values=LOCATION_NAMES,Value=nil,Callback=function(v) selLocation=v end})
TabTeleport:Button({Title="Teleport to Location",Callback=function()
    if not selLocation then return end; local getter=LOCATIONS[selLocation]; if not getter then return end
    local part=nil; pcall(function() part=getter() end); if not part then return end
    local pos=nil; pcall(function() if part:IsA("BasePart") then pos=part.Position elseif part:IsA("Model") then pos=part:GetPivot().Position else pos=part.Position end end)
    if not pos then return end
    local myChar=LocalPlayer.Character; local myHRP=myChar and myChar:FindFirstChild("HumanoidRootPart"); if not myHRP then return end
    myHRP.AssemblyLinearVelocity=Vector3.zero; myHRP.AssemblyAngularVelocity=Vector3.zero; myChar:PivotTo(CFrame.new(pos+Vector3.new(0,5,0)))
end})

------------------------------------------------------------------------
-- PLAYER TAB
------------------------------------------------------------------------
local playerDropTab=TabPlayer:Dropdown({Title="Select Player",Values=getPlayerNames(),Value=nil,Callback=function(v)
    if v=="(no players)" then return end; local plr=Players:FindFirstChild(v); if plr and plr.Character then selTargetModel=plr.Character end
end})
TabPlayer:Button({Title="Refresh Player List",Callback=function() selTargetModel=nil; pcall(function() playerDropTab:Refresh(getPlayerNames(),nil) end) end})
local humanoidDrop=TabPlayer:Dropdown({Title="Select Humanoid",Values=getAllHumanoidNames(),Value=nil,Callback=function(v)
    if v=="(none)" then selTargetModel=nil; return end; local model=findModelByHumanoidName(v); if model then selTargetModel=model end
end})
TabPlayer:Button({Title="Refresh Humanoid List",Callback=function() selTargetModel=nil; pcall(function() humanoidDrop:Refresh(getAllHumanoidNames(),nil) end) end})
TabPlayer:Button({Title="Teleport to Target",Callback=function()
    if not selTargetModel then notifyWind("Error","No target selected",2); return end
    local tHRP=selTargetModel:FindFirstChild("HumanoidRootPart"); if not tHRP then return end
    local myChar=LocalPlayer.Character; local myHRP=myChar and myChar:FindFirstChild("HumanoidRootPart"); if not myHRP then return end
    myHRP.AssemblyLinearVelocity=Vector3.zero; myHRP.AssemblyAngularVelocity=Vector3.zero; myChar:PivotTo(CFrame.new(tHRP.Position+Vector3.new(0,3,0)))
end})
TabPlayer:Button({Title="Bring (Todo)",Callback=function()
    if not selTargetModel then notifyWind("Error","No target selected",2); return end
    task.spawn(function()
        pcall(function()
            local char=LocalPlayer.Character; if not char then return end
            local moveset=char:FindFirstChild("Moveset"); local swiftKick=moveset and moveset:FindFirstChild("Swift Kick")
            if swiftKick then SwiftKickEvent:FireServer(swiftKick,nil) end
            task.wait(0.2)
            local tHRP=selTargetModel:FindFirstChild("HumanoidRootPart"); if not tHRP then return end
            local myChar2=LocalPlayer.Character; local myHRP=myChar2 and myChar2:FindFirstChild("HumanoidRootPart"); if not myHRP then return end
            myHRP.AssemblyLinearVelocity=Vector3.zero; myHRP.AssemblyAngularVelocity=Vector3.zero; myChar2:PivotTo(CFrame.new(tHRP.Position+Vector3.new(0,3,0)))
            local prevDir=selDirection; selDirection="behind"
            if bringLockConn then bringLockConn:Disconnect(); bringLockConn=nil end
            bringLockConn=RunService.Heartbeat:Connect(function()
                pcall(function()
                    local tm=selTargetModel; if not tm then return end; local th=tm:FindFirstChild("HumanoidRootPart"); if not th then return end
                    local mc=LocalPlayer.Character; local mh=mc and mc:FindFirstChild("HumanoidRootPart"); if not mh then return end
                    local offset=getDirectionOffset(th,"behind"); local _,ry=mh.CFrame:ToEulerAnglesYXZ()
                    mh.CFrame=CFrame.new(th.Position+offset)*CFrame.fromEulerAnglesXYZ(0,ry,0)
                    mh.AssemblyLinearVelocity=Vector3.zero; mh.AssemblyAngularVelocity=Vector3.zero
                end)
            end)
            task.wait(3); if bringLockConn then bringLockConn:Disconnect(); bringLockConn=nil end; selDirection=prevDir
        end)
    end)
end})
TabPlayer:Button({Title="Tween to Target",Callback=function()
    if not selTargetModel then notifyWind("Error","No target selected",2); return end
    task.spawn(function()
        local myChar=LocalPlayer.Character; local myHRP=myChar and myChar:FindFirstChild("HumanoidRootPart"); if not myHRP then return end
        smoothMoveTo(myHRP.Position+Vector3.new(0,50,0),1.2); task.wait(3)
        local tHRP=selTargetModel:FindFirstChild("HumanoidRootPart"); if not tHRP then return end
        smoothMoveTo(tHRP.Position+Vector3.new(0,50,0),1.5)
        local tHRP2=selTargetModel:FindFirstChild("HumanoidRootPart"); if not tHRP2 then return end
        smoothMoveTo(tHRP2.Position+Vector3.new(0,3,0),1.0)
    end)
end})
TabPlayer:Dropdown({Title="Direction",Values={"upper","behind","front","underground"},Value="upper",Callback=function(v) selDirection=v end})
TabPlayer:Toggle({Title="Lock Position",Value=false,Callback=function(v)
    if v then if not selTargetModel then notifyWind("Error","No target selected",2); return end; startLockPos() else stopLockPos() end
end})

------------------------------------------------------------------------
-- AC TAB
------------------------------------------------------------------------
TabAC:Toggle({Title="Auto All",Value=false,Callback=function(v)
    if not v then setAutoAllState(false); teleportActive=false; stopTeleportLoop(); return end
    setAutoAllState(true)
    autoAllThread=task.spawn(function()
        while autoAllActive do
            local _c=LocalPlayer.Character; local _h=_c and _c:FindFirstChild("HumanoidRootPart")
            if _h then _h.AssemblyLinearVelocity=Vector3.zero; _h.AssemblyAngularVelocity=Vector3.zero; _c:PivotTo(CFrame.new(0,-10000,0)) end
            task.wait(1); fireReset(); LocalPlayer.CharacterAdded:Wait()
            local nc=LocalPlayer.Character; if nc then nc:WaitForChild("HumanoidRootPart",10) end
            task.wait(0.3); if not autoAllActive then break end
            local result=runTestSet()
            if result==true then notifyWind("Set Berhasil ✓","Bypassed!",3); setAutoAllState(false); break
            elseif result==false then notifyWind("Set Gagal ✗","Retry...",2); task.wait(0.3)
            else notifyWind("Tidak Ada Player","Waiting...",2); task.wait(1) end
        end
    end)
end})
TabAC:Button({Title="Test Set",Callback=function()
    if testSetBusy then return end; testSetBusy=true
    local result=runTestSet()
    if result==true then notifyWind("Set Berhasil ✓","Anti-cheat bypassed!",3); setAutoAllState(false)
    elseif result==false then notifyWind("Set Gagal ✗","Anti-cheat masih aktif.",3)
    else notifyWind("Tidak Ada Player","Tidak ada player di server.",2) end
    testSetBusy=false
end})

------------------------------------------------------------------------
-- ADD TAB
------------------------------------------------------------------------
TR.showLockBtn=TabAdd:Toggle({Title="Show Lock On Button",Value=false,Callback=function(v) LockBtn.Visible=v end})
TR.unlockBtns=TabAdd:Toggle({Title="Unlock Buttons (drag)",Value=true,Callback=function(v)
    buttonsDraggable=v; notifyWind(v and "Unlocked" or "Locked",v and "Drag enabled" or "Drag disabled",2)
end})

------------------------------------------------------------------------
-- MISC TAB
------------------------------------------------------------------------
if not hasFsAccess then
    TabMisc:Paragraph({Title="⚠️ No Filesystem Access",Content="Config membutuhkan writefile/readfile."})
else
    TabMisc:Input({Title="Config Name",Value="My Config",Callback=function(v) configName=(v~="" and v or "My Config") end})
    TabMisc:Button({Title="💾 Save Config",Callback=function()
        local all=loadAllConfigs(); all[configName]=collectState(); saveAllConfigs(all)
        refreshConfigDropdown(); notifyWind("Saved","Config: "..configName,3)
    end})
    configDropdown=TabMisc:Dropdown({Title="Saved Configs",Values=getConfigNames(),Value=nil,Callback=function(v) if v~="(no configs)" then selectedCfgName=v end end})
    TabMisc:Button({Title="🔄 Refresh List",Callback=function() refreshConfigDropdown() end})
    TabMisc:Button({Title="📂 Load Config",Callback=function()
        if not selectedCfgName then notifyWind("Error","No config selected",2); return end
        local cfg=loadAllConfigs()[selectedCfgName]; if not cfg then notifyWind("Error","Not found",2); return end
        applyConfig(cfg); notifyWind("Loaded","Config: "..selectedCfgName,3)
    end})
    TabMisc:Button({Title="🗑️ Delete Config",Callback=function()
        if not selectedCfgName then return end
        local all=loadAllConfigs(); all[selectedCfgName]=nil; saveAllConfigs(all)
        local alData=loadAutoLoadData()
        if alData.configName==selectedCfgName then saveAutoLoadData({autoLoad=false}); pcall(function() if TR.autoLoad then TR.autoLoad:Set(false) end end) end
        selectedCfgName=nil; refreshConfigDropdown(); notifyWind("Deleted","Done",2)
    end})
    -- Auto Load: toggle, berlaku SETIAP kali script jalan (tiap join), nggak cuma sekali
    local alSilent = false     -- true = Set() dari script, jangan ubah file autoload
    local function alSet(v)
        alSilent = true
        pcall(function() if TR.autoLoad then TR.autoLoad:Set(v) end end)
        alSilent = false
    end
    TR.autoLoad=TabMisc:Toggle({Title="⚡ Auto Load (setiap join)",Value=false,Callback=function(v)
        if alSilent then autoLoadEnabled=v; return end
        autoLoadEnabled=v
        if v then
            local name=selectedCfgName
            if not name and loadAllConfigs()[configName] then name=configName end
            if not name then
                notifyWind("Error","Pilih config dulu (atau Save Config)",3)
                autoLoadEnabled=false; alSet(false); return
            end
            selectedCfgName=name
            saveAutoLoadData({autoLoad=true,configName=name})
            notifyWind("Auto Load","Setiap join load: "..name,3)
        else
            saveAutoLoadData({autoLoad=false}); notifyWind("Auto Load","Disabled",2)
        end
    end})
    -- tiap script jalan: tunggu semua modul siap, lalu langsung load config
    task.spawn(function()
        local alData=loadAutoLoadData()
        if not (alData.autoLoad and alData.configName) then return end
        local t0=os.clock()
        while ModsPending>0 and os.clock()-t0<25 do task.wait(0.1) end
        local cfg=loadAllConfigs()[alData.configName]
        if not cfg then notifyWind("Auto Load","Config tidak ditemukan: "..alData.configName,4); return end
        selectedCfgName=alData.configName
        autoLoadEnabled=true
        alSet(true)
        pcall(function() if configDropdown then configDropdown:Set(alData.configName) end end)
        applyConfig(cfg)
        notifyWind("Auto Load","Loaded: "..alData.configName,4)
    end)
end
