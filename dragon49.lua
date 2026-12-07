--// DRAGON
--// ระบบคีย์สไตล์ "Key Verification" (รูปอนิเมะด้านซ้าย) — ต้องใส่คีย์ทุกครั้ง ไม่บันทึกคีย์

local CORRECT_KEY = "DRAGON-965D-7YJ4"

-- ลิงก์รูปอนิเมะ (ใส่ลิงก์ raw ของรูป เช่น GitHub raw / imgur .png)
-- หรือใส่เป็น "rbxassetid://ไอดีรูป" ก็ได้ ถ้าเว้นว่างจะเป็นพื้นดำเฉยๆ
local IMAGE_URL = "https://raw.githubusercontent.com/dragon2012y-create/effective-octo-eureka/refs/heads/main/file_0000000024948211ae4abd9ee23ce8ef.png"

-- รูปในปุ่มสี่เหลี่ยมเปิด/ปิดเมนู (อัปรูป DRAGON_button.png ขึ้น GitHub แล้วเอาลิงก์ raw มาใส่)
-- ถ้าเว้นว่าง จะใช้รูปเดียวกับหน้าคีย์
local BUTTON_IMAGE_URL = "https://raw.githubusercontent.com/dragon2012y-create/effective-octo-eureka/refs/heads/main/Messenger_creation_A877CE79-963A-42B0-A7AC-BFA4FB135FCC.png"

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local UserInputService = game:GetService("UserInputService")
local camera = workspace.CurrentCamera

--------------------------------------------------
-- โหลดรูป
--------------------------------------------------
local function loadImage(url)
    if url == "" then return nil end
    if url:find("^rbxassetid://") then return url end
    local ok, asset = pcall(function()
        local data = game:HttpGet(url)
        local fileName = "DRAGON_" .. (url:match("([^/]+)$") or "keyart.png")
        writefile(fileName, data)
        return getcustomasset(fileName)
    end)
    return ok and asset or nil
end

--------------------------------------------------
-- เปิด/ปิดเมนูด้วยการใช้ 3 นิ้วแตะจอพร้อมกัน
--   หลังใส่คีย์ถูก เมนูจะถูกซ่อนไว้ก่อน
--   ใช้ 3 นิ้ว "แตะจอพร้อมกัน" ให้ครบ REQUIRED_TAPS ครั้ง เมนูถึงจะขึ้น
--   (ทำท่าเดิมอีกครั้งเพื่อซ่อนเมนู)
--------------------------------------------------
local REQUIRED_FINGERS = 3     -- จำนวนนิ้วที่ต้องแตะพร้อมกัน
local REQUIRED_TAPS    = 2     -- แตะครบกี่ครั้งถึงจะเปิด (ใส่ 1 = แตะ 3 นิ้วครั้งเดียวก็เปิด)
local TAP_GAP          = 1.5   -- เว้นช่วงระหว่างแตะแต่ละครั้งได้ไม่เกินกี่วินาที ไม่งั้นนับใหม่

local UIOpen = false
local SetUIOpen = function() end

local function SetupThreeFingerToggle(Window)
    local function setOpen(open)
        if open == UIOpen then return end
        UIOpen = open
        local ok = pcall(function()
            if open then Window:Open() else Window:Close() end
        end)
        if not ok then pcall(function() Window:Toggle() end) end
    end
    SetUIOpen = setOpen

    local activeTouches = {}
    local armed = true      -- true = พร้อมนับครั้งต่อไป (ต้องปล่อยนิ้วก่อนถึงนับใหม่)
    local tapCount = 0
    local lastTap = 0

    local function countTouches()
        local n = 0
        for input in pairs(activeTouches) do
            if input.UserInputState == Enum.UserInputState.End
                or input.UserInputState == Enum.UserInputState.Cancel then
                activeTouches[input] = nil
            else
                n += 1
            end
        end
        return n
    end

    UserInputService.InputBegan:Connect(function(input)
        if input.UserInputType ~= Enum.UserInputType.Touch then return end
        activeTouches[input] = true

        if armed and countTouches() >= REQUIRED_FINGERS then
            armed = false
            local now = os.clock()
            if now - lastTap > TAP_GAP then tapCount = 0 end
            lastTap = now
            tapCount += 1

            if tapCount >= REQUIRED_TAPS then
                tapCount = 0
                setOpen(not UIOpen)
            end
        end
    end)

    UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType ~= Enum.UserInputType.Touch then return end
        activeTouches[input] = nil
        -- ปล่อยนิ้วจนเหลือน้อยกว่าที่กำหนดแล้ว ถึงนับครั้งต่อไปได้
        if countTouches() < REQUIRED_FINGERS then
            armed = true
        end
    end)

    -- ถ้าปิดหน้าต่างถาวร (กด X / จุดแดง) ให้หยุดทำงาน
    pcall(function() Window:OnDestroy(function() SetUIOpen = function() end end) end)

    -- ซ่อนเมนูตั้งแต่เริ่ม รอให้หน้าต่างสร้างเสร็จก่อน
    UIOpen = true
    task.delay(0.4, function() setOpen(false) end)
end

--------------------------------------------------
-- จุดเขียว / เหลือง / แดง มุมซ้ายล่างของหน้าต่างหลัก
--   เขียว = ตกแต่ง, เหลือง = ซ่อนเมนู (ใช้ 3 นิ้วแตะเพื่อเปิดใหม่), แดง = ปิดสคริปต์
--------------------------------------------------
local function findMainFrame(Window)
    -- วิธีที่ 1: ดึงกรอบหลักจาก WindUI โดยตรง
    local ok, main = pcall(function() return Window.UIElements.Main end)
    if ok and typeof(main) == "Instance" then return main end

    -- วิธีที่ 2: หาเฟรมที่ใหญ่ที่สุดใน ScreenGui ของ WindUI
    local root = (gethui and gethui()) or game:GetService("CoreGui")
    local best, bestArea = nil, 0
    for _, g in ipairs(root:GetChildren()) do
        if g:IsA("ScreenGui") and g.Name:lower():find("wind") then
            for _, d in ipairs(g:GetDescendants()) do
                if d:IsA("Frame") or d:IsA("CanvasGroup") or d:IsA("ImageLabel") then
                    local a = d.AbsoluteSize.X * d.AbsoluteSize.Y
                    if a > bestArea and d.AbsoluteSize.X < camera.ViewportSize.X * 0.95 then
                        best, bestArea = d, a
                    end
                end
            end
        end
    end
    return best
end

local function AddTrafficDots(Window)
    task.spawn(function()
        local main
        for _ = 1, 30 do              -- รอให้หน้าต่างสร้างเสร็จ (สูงสุด ~3 วินาที)
            main = findMainFrame(Window)
            if main then break end
            task.wait(0.1)
        end
        if not main then return end

        local DOT = 13
        local holder = Instance.new("Frame")
        holder.Name = "DRAGON_Dots"
        holder.BackgroundTransparency = 1
        holder.AnchorPoint = Vector2.new(0, 1)
        holder.Position = UDim2.new(0, 16, 1, -14)
        holder.Size = UDim2.fromOffset(DOT * 3 + 8 * 2, DOT)
        holder.ZIndex = 100
        holder.Parent = main

        local layout = Instance.new("UIListLayout", holder)
        layout.FillDirection = Enum.FillDirection.Horizontal
        layout.Padding = UDim.new(0, 8)
        layout.SortOrder = Enum.SortOrder.LayoutOrder

        local function dot(order, color, onClick)
            local b = Instance.new("TextButton")
            b.LayoutOrder = order
            b.Size = UDim2.fromOffset(DOT, DOT)
            b.BackgroundColor3 = color
            b.BorderSizePixel = 0
            b.Text = ""
            b.AutoButtonColor = false
            b.ZIndex = 101
            b.Parent = holder
            Instance.new("UICorner", b).CornerRadius = UDim.new(1, 0)
            b.MouseEnter:Connect(function()
                TweenService:Create(b, TweenInfo.new(0.12), { BackgroundColor3 = color:Lerp(Color3.new(1, 1, 1), 0.25) }):Play()
            end)
            b.MouseLeave:Connect(function()
                TweenService:Create(b, TweenInfo.new(0.12), { BackgroundColor3 = color }):Play()
            end)
            if onClick then b.MouseButton1Click:Connect(onClick) end
        end

        dot(1, Color3.fromRGB(46, 204, 64), nil)                                       -- เขียว
        dot(2, Color3.fromRGB(245, 190, 40), function() SetUIOpen(false) end)  -- เหลือง
        dot(3, Color3.fromRGB(240, 75, 70), function() pcall(function() Window:Destroy() end) end)  -- แดง
    end)
end

--------------------------------------------------
-- UI หลัก (เปิดหลังใส่คีย์ถูกเท่านั้น)
--------------------------------------------------
local function LoadMainUI()
    local WindUI = loadstring(game:HttpGet("https://github.com/Footagesus/WindUI/releases/latest/download/main.lua"))()

    local Window = WindUI:CreateWindow({
        Title = "DRAGON HUB",                -- ชื่อค่าย (แก้ได้)
        Icon = loadImage(IMAGE_URL) or "",   -- รูปค่ายมุมซ้ายบน
        IconSize = 40,
        Folder = "MyTestHub",
        Size = UDim2.fromOffset(500, 400),
        Theme = "Dark",
    })

    -- ปิดปุ่มเปิดเมนูของ WindUI (ไม่มีปุ่มบนจอ ใช้ 3 นิ้วแตะแทน)
    pcall(function()
        Window:EditOpenButton({ Enabled = false })
    end)
    SetupThreeFingerToggle(Window)
    AddTrafficDots(Window)

    --// หัวข้อ (ยังไม่ใส่ฟังก์ชัน)
    local HomeTab = Window:Tab({ Title = "หน้าหลัก", Icon = "house" })

    --// วิ่งเร็ว (ปรับ WalkSpeed ตรงๆ ไม่ใช่การเลื่อนตัว)
    local RunService = game:GetService("RunService")
    local lp = Players.LocalPlayer
    local speedOn = false
    local speedValue = 50
    local DEFAULT_SPEED = 16

    local function getHum()
        local c = lp.Character
        return c and c:FindFirstChildOfClass("Humanoid")
    end

    local speedConn = RunService.Heartbeat:Connect(function()
        if not speedOn then return end
        local h = getHum()
        if h and h.WalkSpeed ~= speedValue then
            h.WalkSpeed = speedValue   -- ย้ำค่าทุกเฟรม กันเกมรีเซ็ตกลับ
        end
    end)

    local function setSpeedOn(on)
        speedOn = on
        if not on then
            local h = getHum()
            if h then h.WalkSpeed = DEFAULT_SPEED end
        end
    end

    pcall(function() Window:OnDestroy(function()
        setSpeedOn(false)
        speedConn:Disconnect()
    end) end)

    HomeTab:Toggle({
        Title = "วิ่งเร็ว",
        Desc = "เปิด/ปิดการวิ่งเร็ว",
        Type = "Checkbox",
        Value = false,
        Callback = function(state) setSpeedOn(state) end,
    })

    HomeTab:Slider({
        Title = "ความเร็ว",
        Desc = "ปรับได้ 1 - 1000 (ปกติ 16)",
        Step = 1,
        Value = { Min = 1, Max = 1000, Default = 50 },
        Callback = function(value) speedValue = math.clamp(tonumber(value) or 50, 1, 1000) end,
    })

    local DodgeTab = Window:Tab({ Title = "หลบหมัดอัตโนมัติ", Icon = "sword" })
    -- ไอดีแอนิเมชัน: [ไอดี] = {เวลาที่หมัดโดน(วิ), ความเร็วแอนิเมชัน} (ดึงจากดั้มของเกม)
    local M1_ANIMS = {
        [13633645143]={0.36,0.95}, [13633645300]={0.17,1}, [13633645494]={0.33,1},
        [13633645580]={0.34,0.95}, [13633646345]={0.23,1}, [13633646409]={0.23,1},
        [13633646492]={0.45,0.956522}, [13633646543]={0.333333,0.956522}, [13633649251]={0.25,1},
        [13633649308]={0.23,1}, [13633987522]={0.21,1}, [13633988132]={0.19,1},
        [13633988204]={0.19,1}, [13633988284]={0.24,1}, [13633988368]={0.24,1},
        [13645574299]={0.22,1}, [13657224763]={0.18,1}, [13661831408]={0.18,1},
        [13663721593]={0.19,1}, [13663787140]={0.48,1}, [13663840053]={0.48,1},
        [13663859860]={0.23,1}, [13664787070]={0.25,1}, [13664867636]={0.23,1},
        [13812894641]={0.35,1}, [13813144961]={0.35,1}, [13905116656]={0.4,1.04545},
        [13905183614]={0.23,1}, [13905208500]={0.23,1}, [13905528672]={0.36,1},
        [14536551653]={0.216667,1}, [14536702761]={0.23,1}, [14831964198]={0.13,1.14286},
        [14839057752]={0.32,1.05143}, [14839295360]={0.34,1.05143}, [15308894630]={0.45,1.09524},
        [15308974790]={0.33,1.09524}, [15309026490]={0.15,1.22222}, [15416196762]={0.18,1},
        [15627015886]={0.32,0.9}, [15627197326]={0.26,1}, [15627336070]={0.2,1},
        [15627354770]={0.23,1}, [15627478074]={0.23,0.96}, [15627785299]={0.33,0.9},
        [16031906485]={0.23,1}, [16032143337]={0.23,1}, [16037707451]={0.23,1},
        [16038856772]={0.23,1}, [16040690802]={0.36,0.98}, [16040900599]={0.36,0.92},
        [16056853447]={0.23,1.2}, [16056945915]={0.23,1.2}, [17080178247]={0.32,0.9},
        [17082751571]={0.14,1}, [17082782289]={0.15,1}, [17083324437]={0.18,1},
        [17083377252]={0.18,1}, [17084050171]={0.16,1}, [17084497407]={0.32,0.95},
        [17363886341]={0.22,1}, [17363958693]={0.22,0.882353}, [71952658368825]={0.18,0.85},
        [72065681169626]={0.233333,1}, [72244112047306]={0.25,1}, [74520699132844]={0.42,1.25},
        [74589177978288]={0.23,1}, [75228099678461]={0.21,0.8}, [75572295932502]={0.383333,1},
        [75666927485322]={0.28,1.04}, [76146770732572]={0.25,1}, [77076901811471]={0.225,1},
        [77223773869458]={0.341667,0.956522}, [77703140216695]={0.23,0.92}, [77853588231584]={0.25,1},
        [78021501232622]={0.366667,1}, [78145065754820]={0.19,0.9}, [81226999921180]={0.25,1},
        [82014032988740]={0.2,1.05}, [82090145726488]={0.28,1}, [82226453580676]={0.225,1},
        [82827474601207]={0.233333,1}, [83517498716606]={0.233333,1}, [83626998824789]={0.22,0.85},
        [83710094755535]={0.25,1}, [84210383434945]={0.25,1}, [86173956518926]={0.32,1},
        [87210705073791]={0.22,0.85}, [88289169228033]={0.33,1}, [88534720542482]={0.23,1},
        [88712883169406]={0.483333,1}, [89163976617533]={0.35,1}, [90731859225074]={0.25,1},
        [91196055869128]={0.2,1}, [91323399033501]={0.225,1}, [93084904410874]={0.341667,0.956522},
        [93220781664966]={0.25,1}, [94064044831887]={0.233333,1}, [94336730348890]={0.366667,1},
        [94369023074932]={0.22,1}, [94545295836824]={0.37,1}, [96911934100663]={0.22,1},
        [97074022607835]={0.35,1}, [98501246965167]={0.35,1}, [98542067054240]={0.35,1},
        [98631864416588]={0.2,0.85}, [98840948211824]={0.35,1}, [102206536519893]={0.233333,1},
        [102429250347006]={0.17,0.7}, [102595654855558]={0.34,0.8}, [104017347392682]={0.35,0.8},
        [106275682722189]={0.23,1}, [108181995922374]={0.208333,1}, [108659666685772]={0.26,1},
        [109766792429128]={0.233333,1}, [111324338842587]={0.23,1}, [112403592438418]={0.28,1.24},
        [112642424539430]={0.25,1}, [113204270394215]={0.25,1}, [113768654669666]={0.3,0.92},
        [114059306888497]={0.25,1}, [114511879398391]={0.19,1.05}, [114738087406610]={0.22,0.8},
        [115846928723772]={0.31,0.94}, [117082961041671]={0.26,1}, [118144288886105]={0.225,1},
        [118156023392638]={0.36,1}, [118744406735735]={0.33,1}, [118854862747365]={0.34,0.956522},
        [118983067083447]={0.19,1.05}, [118999369678858]={0.2,0.87}, [120200056932899]={0.233333,1},
        [120688527928625]={0.3,1}, [120716865250817]={0.18,1}, [120875077046082]={0.35,1},
        [121402340652688]={0.37,1}, [121575923916423]={0.35,1}, [122464074735300]={0.37,1},
        [122729355441817]={0.25,1}, [123111409535992]={0.23,1}, [126138064886416]={0.26,1},
        [127352350041044]={0.366667,1}, [128668254030640]={0.2,1}, [130940409118543]={0.23,1},
        [132657647006930]={0.16,0.72}, [134551872269076]={0.3,0.92}, [134571805942894]={0.366667,1},
        [134594587784200]={0.22,0.8}, [136148192944790]={0.21,0.8}, [136703353263896]={0.25,1},
        [137245938533287]={0.233333,1}, [138259842066802]={0.22,0.85}, [138380263781961]={0.34,0.956522},
        [139365577798415]={0.35,1},
    }
    local M2_ANIMS = {
        [13633644575]={0.48,0.9}, [13633644625]={0.48,1}, [13672753481]={0.48,1},
        [13672865473]={0.5,0.9}, [13813452521]={0.51,1.06667}, [13905208500]={0.23,1},
        [13905370882]={0.51,0.9}, [14489703113]={0.47,0.9}, [14832580338]={0.46,1},
        [14833268348]={0.46,0.9}, [15122177051]={0.216667,1}, [15627933832]={0.48,1},
        [15628864286]={0.56,1}, [15628951728]={0.56,1.2}, [16040680842]={0.44,0.9},
        [17091948321]={0.48,1}, [17092008682]={0.48,0.93}, [17092104692]={0.51,1},
        [17363933081]={0.38,1.375}, [17363958693]={0.22,0.882353}, [74477811818215]={0.25,1},
        [74805440209591]={0.466667,1}, [79152442765436]={0.54,0.89}, [80317009248755]={0.38,0.89},
        [80331807317111]={0.26,1}, [80587807308665]={0.26,1}, [82718503365519]={0.5,1},
        [83024672203052]={0.45,1}, [86115875909719]={0.51,0.93}, [86615488077872]={0.333333,1},
        [88422781192423]={0.5,0.98}, [90865723533039]={0.46,0.867}, [90909607299305]={0.216667,1},
        [91875673542068]={0.48,1}, [92377914850011]={0.233333,1}, [92895409330884]={0.283333,1},
        [93625475053383]={0.26,1}, [95027327849873]={0.5,0.9}, [97828206936722]={0.316667,1},
        [97884152972123]={0.5,0.98}, [98459338680487]={0.475,1}, [98927429932333]={0.36,1},
        [99013020717583]={0.36,1}, [99525217165232]={0.475,0.9}, [101670454861943]={0.26,1},
        [102297407557660]={0.5,1}, [102392615445974]={0.25,1}, [102444005734953]={0.391667,1},
        [105008112498542]={0.24,0.9}, [105301878639276]={0.43,1}, [107190875053801]={0.25,1},
        [108624119958121]={0.36,1}, [108655406810693]={0.54,0.95}, [109461987468853]={0.4,1},
        [112101091327728]={0.45,1}, [112847114174261]={0.5,0.9}, [113734912309214]={0.45,1},
        [114872300393052]={0.2,1}, [115381313776983]={0.47,1}, [115498834802965]={0.216667,1},
        [115787926676665]={0.25,1}, [117082961041671]={0.26,1}, [120729225532765]={0.37,0.89},
        [120732242904121]={0.5,0.9}, [122042433917687]={0.25,1}, [123630244158459]={0.383333,1},
        [125617140106168]={0.466667,1}, [126373050583556]={0.233333,1}, [126813159461860]={0.25,1},
        [127379720898002]={0.475,1}, [127753175763722]={0.475,1}, [127974479541497]={0.391667,1},
        [128426263219924]={0.466667,1}, [128759562326116]={0.26,1}, [130250886272579]={0.36,0.89},
        [130495173984220]={0.36,1}, [131642530729484]={0.233333,1}, [132146271209914]={0.5,1},
        [132573294363403]={0.29,0.95}, [132727563000400]={0.48,1}, [133183442673960]={0.383333,1},
        [138508231994403]={0.25,1},
    }

    --// ===== หลบหมัดอัตโนมัติ =====
    -- ตรวจแอนิเมชันหมัดของศัตรู แล้วสั่ง Dash ของเกมเองก่อนหมัดโดน
    local RS = game:GetService("ReplicatedStorage")
    local dodgeM1, dodgeM2 = false, false
    local DETECT_RANGE = 16     -- ระยะตรวจจับ (studs)
    local LEAD_MS = 150         -- สั่งหลบก่อนหมัดโดนกี่ ms (ยิ่งน้อยยิ่งหลบช้า/ชิด)
    local MIN_GAP = 0.3         -- ห่างระหว่างการหลบแต่ละครั้ง (วินาที) กัน Dash รัวจนติดคูลดาวน์
    local lastDodge = 0
    local watched = {}          -- [Model] = { connections }
    local dodgeAlive = true

    local function myRoot()
        local c = lp.Character
        return c and c:FindFirstChild("HumanoidRootPart")
    end

    local function amDashing()
        local ok, v = pcall(function()
            return workspace.States[lp.Name].Occupied.Dashing.Value
        end)
        return ok and v == true
    end

    local function fireDash()
        -- ทางหลัก: เรียก TryDash ของเกมเอง (ทิศตามที่กำลังเดิน ถ้ายืนเฉยๆ เกมเลือกให้)
        local ok = pcall(function()
            RS.MobileEvents.TryDash:Fire()
        end)
        if ok then return end
        -- สำรอง: กดปุ่ม Dash (Space)
        pcall(function()
            local vim = game:GetService("VirtualInputManager")
            vim:SendKeyEvent(true, Enum.KeyCode.Space, false, game)
            task.wait(0.03)
            vim:SendKeyEvent(false, Enum.KeyCode.Space, false, game)
        end)
    end

    local function onAttackTrack(model, track)
        if not dodgeAlive then return end
        local anim = track.Animation
        if not anim then return end
        local id = tonumber(string.match(anim.AnimationId, "%d+"))
        if not id then return end

        local info, isM2
        if dodgeM1 and M1_ANIMS[id] then
            info = M1_ANIMS[id]
        end
        if not info and dodgeM2 and M2_ANIMS[id] then
            info, isM2 = M2_ANIMS[id], true
        end
        if not info then return end

        local eRoot = model:FindFirstChild("HumanoidRootPart")
        local mRoot = myRoot()
        if not (eRoot and mRoot) then return end
        local offset = mRoot.Position - eRoot.Position
        if offset.Magnitude > DETECT_RANGE then return end
        -- ศัตรูต้องหันมาทางเราพอสมควร (กันหลบหมัดที่ต่อยคนอื่น)
        if offset.Magnitude > 0.1 and eRoot.CFrame.LookVector:Dot(offset.Unit) < -0.1 then return end

        local hitTime = info[1] / math.max(info[2], 0.1)
        local lead = LEAD_MS / 1000 + (isM2 and 0.05 or 0) + (lp:GetNetworkPing() or 0)
        local wait_t = math.max(0, hitTime - lead)

        task.delay(wait_t, function()
            if not dodgeAlive then return end
            if not ((isM2 and dodgeM2) or (not isM2 and dodgeM1)) then return end
            if not track.IsPlaying then return end            -- ศัตรูโดนขัดจังหวะ/ยกเลิกหมัด
            local r1, r2 = model:FindFirstChild("HumanoidRootPart"), myRoot()
            if not (r1 and r2) then return end
            if (r2.Position - r1.Position).Magnitude > DETECT_RANGE + 4 then return end
            if amDashing() then return end
            if os.clock() - lastDodge < MIN_GAP then return end
            lastDodge = os.clock()
            fireDash()
        end)
    end

    local function watchModel(model)
        if watched[model] or model == lp.Character or not model:IsA("Model") then return end
        local conns = {}
        watched[model] = conns
        task.spawn(function()
            local hum = model:WaitForChild("Humanoid", 10)
            local animator = hum and (hum:FindFirstChildOfClass("Animator") or hum:WaitForChild("Animator", 10))
            if not animator or watched[model] ~= conns then return end
            table.insert(conns, animator.AnimationPlayed:Connect(function(track)
                pcall(onAttackTrack, model, track)
            end))
        end)
        table.insert(conns, model.AncestryChanged:Connect(function(_, parent)
            if parent == nil then
                for _, c in ipairs(conns) do c:Disconnect() end
                watched[model] = nil
            end
        end))
    end

    local liveFolder = workspace:FindFirstChild("Live") or workspace:WaitForChild("Live", 10)
    local dodgeConns = {}
    if liveFolder then
        for _, m in ipairs(liveFolder:GetChildren()) do watchModel(m) end
        table.insert(dodgeConns, liveFolder.ChildAdded:Connect(watchModel))
    end
    -- สำรอง: ตัวละครผู้เล่นที่อยู่นอก Live
    local function watchPlayer(p)
        if p == lp then return end
        if p.Character then watchModel(p.Character) end
        table.insert(dodgeConns, p.CharacterAdded:Connect(watchModel))
    end
    for _, p in ipairs(Players:GetPlayers()) do watchPlayer(p) end
    table.insert(dodgeConns, Players.PlayerAdded:Connect(watchPlayer))

    pcall(function() Window:OnDestroy(function()
        dodgeAlive = false
        dodgeM1, dodgeM2 = false, false
        for _, c in ipairs(dodgeConns) do c:Disconnect() end
        for m, conns in pairs(watched) do
            for _, c in ipairs(conns) do c:Disconnect() end
            watched[m] = nil
        end
    end) end)

    DodgeTab:Toggle({
        Title = "หลบหมัด M1",
        Desc = "หลบหมัดเบา (คลิกปกติ) อัตโนมัติ",
        Type = "Checkbox",
        Value = false,
        Callback = function(state) dodgeM1 = state end,
    })

    DodgeTab:Toggle({
        Title = "หลบหมัด M2",
        Desc = "หลบหมัดหนักอัตโนมัติ",
        Type = "Checkbox",
        Value = false,
        Callback = function(state) dodgeM2 = state end,
    })

    DodgeTab:Slider({
        Title = "ระยะตรวจจับ",
        Desc = "หลบเฉพาะศัตรูที่อยู่ใกล้กว่าระยะนี้",
        Step = 1,
        Value = { Min = 5, Max = 40, Default = DETECT_RANGE },
        Callback = function(v) DETECT_RANGE = tonumber(v) or DETECT_RANGE end,
    })

    DodgeTab:Slider({
        Title = "หลบก่อนหมัดโดน (ms)",
        Desc = "น้อย = หลบชิดจังหวะ, มาก = หลบเร็วขึ้น (ถ้าเน็ตแล็กให้เพิ่ม)",
        Step = 10,
        Value = { Min = 0, Max = 400, Default = LEAD_MS },
        Callback = function(v) LEAD_MS = tonumber(v) or LEAD_MS end,
    })

    local SettingsTab = Window:Tab({ Title = "การตั้งค่า", Icon = "settings" })
end

--------------------------------------------------
-- ตัวช่วยสร้าง UI
--------------------------------------------------
local function new(class, props, parent)
    local o = Instance.new(class)
    for k, v in pairs(props) do o[k] = v end
    o.Parent = parent
    return o
end

local function corner(obj, r)
    new("UICorner", { CornerRadius = UDim.new(0, r) }, obj)
end

local function stroke(obj, color, thick, transp)
    return new("UIStroke", {
        Color = color, Thickness = thick, Transparency = transp or 0,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
    }, obj)
end

--------------------------------------------------
-- หน้าจอคีย์
--------------------------------------------------
local gui = new("ScreenGui", {
    Name = "DRAGON_KeySystem",
    ResetOnSpawn = false,
    IgnoreGuiInset = true,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, (gethui and gethui()) or game:GetService("CoreGui"))

-- เบลอฉากเกมด้านหลัง
local blur = new("BlurEffect", { Size = 0 }, Lighting)
TweenService:Create(blur, TweenInfo.new(0.4), { Size = 20 }):Play()

-- พื้นหลังมืด
local bg = new("Frame", {
    Size = UDim2.fromScale(1, 1),
    BackgroundColor3 = Color3.fromRGB(10, 10, 12),
    BackgroundTransparency = 0.25,
    BorderSizePixel = 0,
}, gui)

-- ลายพู่กันเฉียงตกแต่งพื้นหลัง
local strokes = {
    { 0.10, 0.20, 0.55, 0.06, -25, 0.88 },
    { 0.70, 0.15, 0.50, 0.05, -25, 0.90 },
    { 0.05, 0.80, 0.45, 0.05, -25, 0.90 },
    { 0.75, 0.85, 0.55, 0.06, -25, 0.88 },
}
for _, s in ipairs(strokes) do
    local f = new("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(s[1], s[2]),
        Size = UDim2.fromScale(s[3], s[4]),
        Rotation = s[5],
        BackgroundColor3 = Color3.fromRGB(200, 200, 200),
        BackgroundTransparency = s[6],
        BorderSizePixel = 0,
    }, bg)
    new("UIGradient", {
        Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 1),
            NumberSequenceKeypoint.new(0.5, 0),
            NumberSequenceKeypoint.new(1, 1),
        }),
    }, f)
end

-- กล่องหลัก
local PANEL_W, PANEL_H = 620, 232
local panel = new("Frame", {
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.fromOffset(PANEL_W, PANEL_H),
    BackgroundColor3 = Color3.fromRGB(6, 6, 8),
    BorderSizePixel = 0,
    ClipsDescendants = true,
}, bg)
corner(panel, 22)
local panelStroke = stroke(panel, Color3.fromRGB(220, 220, 220), 1.5, 0.35)

-- ย่อขนาดอัตโนมัติบนจอเล็ก (มือถือ)
local scale = new("UIScale", {}, panel)
local function updateScale()
    local vp = camera.ViewportSize
    scale.Scale = math.min(1, (vp.X - 30) / PANEL_W, (vp.Y - 30) / PANEL_H)
end
updateScale()
camera:GetPropertyChangedSignal("ViewportSize"):Connect(updateScale)

-- รูปอนิเมะด้านซ้าย (จางหายไปทางขวา)
local art = new("ImageLabel", {
    Size = UDim2.new(0, 330, 1, 0),
    BackgroundTransparency = 1,
    ScaleType = Enum.ScaleType.Crop,
    Image = loadImage(IMAGE_URL) or "",
    ImageColor3 = Color3.fromRGB(235, 235, 235),
}, panel)
new("UIGradient", {
    Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0),
        NumberSequenceKeypoint.new(0.7, 0),
        NumberSequenceKeypoint.new(1, 1),
    }),
}, art)

-- เส้นเฉียงตกแต่งมุมขวาบนในกล่อง
for i, y in ipairs({ -10, 30 }) do
    local line = new("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(1, -60 - i * 20, 0, y),
        Size = UDim2.fromOffset(220, 2),
        Rotation = -30,
        BackgroundColor3 = Color3.fromRGB(255, 255, 255),
        BackgroundTransparency = 0.75,
        BorderSizePixel = 0,
    }, panel)
    new("UIGradient", {
        Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 1),
            NumberSequenceKeypoint.new(0.5, 0.2),
            NumberSequenceKeypoint.new(1, 1),
        }),
    }, line)
end

-- โซนด้านขวา
local right = new("Frame", {
    Position = UDim2.fromOffset(330, 0),
    Size = UDim2.new(1, -330 - 26, 1, 0),
    BackgroundTransparency = 1,
}, panel)

-- ไอคอนโล่ + หัวข้อ
new("TextLabel", {
    Position = UDim2.fromOffset(0, 28),
    Size = UDim2.fromOffset(40, 40),
    BackgroundTransparency = 1,
    Text = "🛡",
    TextSize = 30,
    TextColor3 = Color3.fromRGB(255, 255, 255),
    Font = Enum.Font.GothamBold,
}, right)

new("TextLabel", {
    Position = UDim2.fromOffset(48, 26),
    Size = UDim2.new(1, -48, 0, 28),
    BackgroundTransparency = 1,
    Text = "Key Verification",
    TextXAlignment = Enum.TextXAlignment.Left,
    TextSize = 24,
    TextColor3 = Color3.fromRGB(255, 255, 255),
    Font = Enum.Font.GothamMedium,
}, right)

new("TextLabel", {
    Position = UDim2.fromOffset(48, 54),
    Size = UDim2.new(1, -48, 0, 18),
    BackgroundTransparency = 1,
    Text = "กรุณากรอกคีย์เพื่อเข้าใช้งาน",
    TextXAlignment = Enum.TextXAlignment.Left,
    TextSize = 14,
    TextColor3 = Color3.fromRGB(190, 190, 190),
    Font = Enum.Font.Gotham,
}, right)

-- ช่องใส่คีย์
local keyFrame = new("Frame", {
    Position = UDim2.fromOffset(0, 88),
    Size = UDim2.new(1, 0, 0, 50),
    BackgroundColor3 = Color3.fromRGB(14, 14, 16),
    BorderSizePixel = 0,
}, right)
corner(keyFrame, 14)
local keyStroke = stroke(keyFrame, Color3.fromRGB(255, 255, 255), 1, 0.85)

new("TextLabel", {
    Position = UDim2.fromOffset(14, 0),
    Size = UDim2.new(0, 28, 1, 0),
    BackgroundTransparency = 1,
    Text = "🔑",
    TextSize = 18,
    TextColor3 = Color3.fromRGB(200, 200, 200),
    Font = Enum.Font.Gotham,
}, keyFrame)

local box = new("TextBox", {
    Position = UDim2.fromOffset(52, 0),
    Size = UDim2.new(1, -64, 1, 0),
    BackgroundTransparency = 1,
    Text = "",
    PlaceholderText = "DRAGON-XXXX-XXXX",
    PlaceholderColor3 = Color3.fromRGB(130, 130, 130),
    TextColor3 = Color3.fromRGB(255, 255, 255),
    TextXAlignment = Enum.TextXAlignment.Left,
    TextSize = 17,
    Font = Enum.Font.Gotham,
    ClearTextOnFocus = false,
}, keyFrame)

box.Focused:Connect(function()
    TweenService:Create(keyStroke, TweenInfo.new(0.2), { Transparency = 0.5 }):Play()
end)
box.FocusLost:Connect(function()
    TweenService:Create(keyStroke, TweenInfo.new(0.2), { Transparency = 0.85 }):Play()
end)

-- ปุ่ม Exit / Submit
local function makeButton(text, icon, pos, size, color)
    local b = new("TextButton", {
        Position = pos,
        Size = size,
        BackgroundColor3 = color,
        BorderSizePixel = 0,
        Text = "",
        AutoButtonColor = false,
    }, right)
    corner(b, 14)
    stroke(b, Color3.fromRGB(255, 255, 255), 1, 0.88)

    new("TextLabel", {
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Text = icon .. "   " .. text,
        TextSize = 17,
        TextColor3 = Color3.fromRGB(255, 255, 255),
        Font = Enum.Font.GothamBold,
    }, b)

    local base = color
    b.MouseEnter:Connect(function()
        TweenService:Create(b, TweenInfo.new(0.15), {
            BackgroundColor3 = base:Lerp(Color3.new(1, 1, 1), 0.08),
        }):Play()
    end)
    b.MouseLeave:Connect(function()
        TweenService:Create(b, TweenInfo.new(0.15), { BackgroundColor3 = base }):Play()
    end)
    return b
end

local exitBtn = makeButton("Exit", "⇥",
    UDim2.fromOffset(0, 152), UDim2.new(0.46, 0, 0, 46), Color3.fromRGB(14, 14, 16))
local submitBtn = makeButton("Submit", "→",
    UDim2.new(0.54, 0, 0, 152), UDim2.new(0.46, 0, 0, 46), Color3.fromRGB(70, 70, 72))

-- ข้อความแจ้งผล
local status = new("TextLabel", {
    Position = UDim2.fromOffset(0, 202),
    Size = UDim2.new(1, 0, 0, 20),
    BackgroundTransparency = 1,
    Text = "",
    TextSize = 13,
    TextColor3 = Color3.fromRGB(255, 100, 100),
    Font = Enum.Font.Gotham,
}, right)

--------------------------------------------------
-- เปิด/ปิดหน้าจอคีย์
--------------------------------------------------
panel.Size = UDim2.fromOffset(PANEL_W * 0.9, PANEL_H * 0.9)
TweenService:Create(panel, TweenInfo.new(0.35, Enum.EasingStyle.Back), {
    Size = UDim2.fromOffset(PANEL_W, PANEL_H),
}):Play()

local function closeKeyScreen()
    TweenService:Create(blur, TweenInfo.new(0.3), { Size = 0 }):Play()
    TweenService:Create(bg, TweenInfo.new(0.3), { BackgroundTransparency = 1 }):Play()
    TweenService:Create(panel, TweenInfo.new(0.3), { Size = UDim2.fromOffset(0, 0) }):Play()
    task.wait(0.32)
    blur:Destroy()
    gui:Destroy()
end

--------------------------------------------------
-- ตรวจคีย์
--------------------------------------------------
local busy = false

local function shake()
    local orig = panel.Position
    for i = 1, 6 do
        panel.Position = orig + UDim2.fromOffset((i % 2 == 0) and 7 or -7, 0)
        task.wait(0.035)
    end
    panel.Position = orig
end

local function checkKey()
    if busy then return end
    local input = (box.Text or ""):gsub("%s+", ""):upper()

    if input == CORRECT_KEY:upper() then
        busy = true
        status.TextColor3 = Color3.fromRGB(120, 255, 150)
        status.Text = "✔ คีย์ถูกต้อง กำลังเข้าสู่ระบบ..."
        panelStroke.Color = Color3.fromRGB(120, 255, 150)
        task.wait(0.8)
        closeKeyScreen()
        LoadMainUI()
    else
        status.TextColor3 = Color3.fromRGB(255, 100, 100)
        status.Text = "✖ คีย์ไม่ถูกต้อง ลองใหม่อีกครั้ง"
        box.Text = ""
        task.spawn(shake)
    end
end

submitBtn.MouseButton1Click:Connect(checkKey)
box.FocusLost:Connect(function(enterPressed)
    if enterPressed then checkKey() end
end)
exitBtn.MouseButton1Click:Connect(function()
    if busy then return end
    busy = true
    closeKeyScreen()
end)
