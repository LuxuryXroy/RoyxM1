--// =====================================================
--// M1 DRAGONHUB v2 - BLOX FRUITS
--// Hỗ trợ: Fruit M1, Melee, Sword
--// Nâng cấp: target sort, remote auto-detect, cooldown
--// =====================================================

local Players          = game:GetService("Players")
local RunService       = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace        = game:GetService("Workspace")
local UserInputService = game:GetService("UserInputService")

local Player = Players.LocalPlayer

-- ── Remotes (thử nhiều cấu trúc) ───────────────────────
local Net            = ReplicatedStorage:FindFirstChild("Modules") and
                       ReplicatedStorage.Modules:FindFirstChild("Net")
local RegisterAttack = Net and Net:FindFirstChild("RE/RegisterAttack")
local RegisterHit    = Net and Net:FindFirstChild("RE/RegisterHit")

local Remotes  = ReplicatedStorage:FindFirstChild("Remotes")
local CommF_   = Remotes and Remotes:FindFirstChild("CommF_")

-- ── Cấu hình ───────────────────────────────────────────
local CONFIG = {
    RANGE           = 60,    -- studs thực tế M1 range
    ATTACKS_PER_HIT = 3,
    HITS_PER_HIT    = 3,
    FRUIT_SPAM      = 5,
    COOLDOWN        = 0.08,  -- giây giữa mỗi đợt (tránh kick)
    ENABLED         = true,
}

-- ── Trạng thái ─────────────────────────────────────────
local LastHitTime = 0
local LastTool    = nil

-- ── Helper ─────────────────────────────────────────────
local function IsAlive(model)
    local hum = model:FindFirstChildOfClass("Humanoid")
    return hum and hum.Health > 0
end

-- ── Lấy targets, sắp xếp theo khoảng cách ─────────────
local function GetTargets()
    local char = Player.Character
    if not char then return {} end
    local hrp = char:FindFirstChild("HumanoidRootPart")
    if not hrp then return {} end

    local targets = {}

    local function Scan(folder)
        for _, model in ipairs(folder:GetChildren()) do
            if  model ~= char
            and model:IsA("Model")
            and model:FindFirstChild("HumanoidRootPart")
            and IsAlive(model) then
                local dist = (hrp.Position - model.HumanoidRootPart.Position).Magnitude
                if dist <= CONFIG.RANGE then
                    table.insert(targets, model)
                end
            end
        end
    end

    Scan(Workspace)
    for _, folder in ipairs({"Enemies", "Characters", "NPCs", "Mobs"}) do
        local f = Workspace:FindFirstChild(folder)
        if f then Scan(f) end
    end

    -- Gần nhất lên đầu
    table.sort(targets, function(a, b)
        local hrpPos = Player.Character and
                       Player.Character:FindFirstChild("HumanoidRootPart") and
                       Player.Character.HumanoidRootPart.Position or Vector3.zero
        return (hrpPos - a.HumanoidRootPart.Position).Magnitude
             < (hrpPos - b.HumanoidRootPart.Position).Magnitude
    end)

    return targets
end

-- ── Tự động tìm remote M1 của trái ────────────────────
local function GetFruitRemote(tool)
    if not tool then return nil end
    local names = {"LeftClickRemote","M1Remote","FruitAttack","Attack","Fire","M1"}
    for _, name in ipairs(names) do
        local r = tool:FindFirstChild(name, true)
        if r and r:IsA("RemoteEvent") then return r end
    end
    -- Fallback: lấy RemoteEvent đầu tiên tìm thấy
    for _, v in ipairs(tool:GetDescendants()) do
        if v:IsA("RemoteEvent") then return v end
    end
    return nil
end

-- ── Melee / Sword attack ───────────────────────────────
local function AttackMeleeSword(targets)
    if not targets[1] then return end

    if RegisterAttack then
        for _ = 1, CONFIG.ATTACKS_PER_HIT do
            pcall(RegisterAttack.FireServer, RegisterAttack, 0)
        end
    end

    if RegisterHit then
        local hitList = {}
        for i, v in ipairs(targets) do
            hitList[i] = {v, v.HumanoidRootPart}
        end
        for _ = 1, CONFIG.HITS_PER_HIT do
            pcall(RegisterHit.FireServer, RegisterHit,
                  targets[1].HumanoidRootPart, hitList)
        end
    end

    if CommF_ and not RegisterAttack then
        for _, v in ipairs(targets) do
            pcall(CommF_.InvokeServer, CommF_, "M1Attack", {
                Target    = v,
                TargetHRP = v.HumanoidRootPart,
            })
        end
    end
end

-- ── Fruit M1 attack ────────────────────────────────────
local function AttackFruit(targets)
    local char = Player.Character
    if not char then return end
    if not targets[1] then return end

    local tool = char:FindFirstChildOfClass("Tool")
    if not tool then return end

    local remote = GetFruitRemote(tool)
    if not remote then
        -- Không spam warn, chỉ báo một lần
        return
    end

    local hrp = char:FindFirstChild("HumanoidRootPart")
    if not hrp then return end

    local targetHRP = targets[1].HumanoidRootPart
    local dir       = (targetHRP.Position - hrp.Position).Unit

    for _ = 1, CONFIG.FRUIT_SPAM do
        pcall(remote.FireServer, remote, dir, targetHRP.Position, targets[1])
    end
end

-- ── Phím P: Bật/Tắt ───────────────────────────────────
UserInputService.InputBegan:Connect(function(input, gpe)
    if gpe then return end
    if input.KeyCode == Enum.KeyCode.P then
        CONFIG.ENABLED = not CONFIG.ENABLED
        print(CONFIG.ENABLED
            and "✅ [M1 Hub] BẬT - Range " .. CONFIG.RANGE .. " studs"
            or  "⛔ [M1 Hub] TẮT")
    end
end)

-- ── Main loop ──────────────────────────────────────────
RunService.Heartbeat:Connect(function()
    if not CONFIG.ENABLED then return end

    local now = tick()
    if now - LastHitTime < CONFIG.COOLDOWN then return end

    local char = Player.Character
    if not char then return end

    local tool = char:FindFirstChildOfClass("Tool")
    if tool ~= LastTool then
        LastTool = tool
    end

    local targets = GetTargets()
    if #targets == 0 then return end

    LastHitTime = now

    local tip = tool and (tool.ToolTip or tool.Name) or ""

    if tip == "Melee" or tip == "Sword" or not tool then
        AttackMeleeSword(targets)
    else
        AttackFruit(targets)
    end
end)

print("✅ M1 Dragonhub v2 sẵn sàng | [P] Bật/Tắt | Range: "
      .. CONFIG.RANGE .. " studs | Cooldown: " .. CONFIG.COOLDOWN .. "s")
