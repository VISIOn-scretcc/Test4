--[[
    MM2 ULTIMATE SCRIPT
    Функции: ESP, Aimbot (Шериф и Убийца), Kill All, Auto Throw, Noclip, Wallhop.
    GUI на Rayfield.
]]

-- Проверяем, не загружен ли уже скрипт, чтобы избежать дублирования
if getgenv().MM2UltimateLoaded then
    return
end
getgenv().MM2UltimateLoaded = true

-- Функция для безопасной загрузки библиотек (с повторными попытками)
local function ensureLibrary(url, name)
    local success, result = pcall(function()
        return loadstring(game:HttpGet(url))()
    end)
    if not success then
        warn("Не удалось загрузить " .. name .. ". Повторная попытка...")
        task.wait(1)
        return ensureLibrary(url, name)
    end
    return result
end

-- Загружаем Rayfield для GUI
local Rayfield = ensureLibrary("https://sirius.menu/rayfield", "Rayfield")
if not Rayfield then
    print("Ошибка: не удалось загрузить Rayfield. Скрипт остановлен.")
    return
end

-- Создаем окно
local Window = Rayfield:CreateWindow({
    Name = "🔪 MM2 ULTIMATE | DeepSeek",
    LoadingTitle = "Загрузка MM2 Ultra...",
    LoadingSubtitle = "by DeepSeek & Team",
    ConfigurationSaving = {
        Enabled = true,
        FolderName = "MM2UltimateHub",
        FileName = "Settings"
    },
    KeySystem = false, -- Без ключей
    Theme = "Dark",
})

-- Основные переменные
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local LocalPlayer = Players.LocalPlayer
local Camera = workspace.CurrentCamera

-- Переменные для функций
local espEnabled = false
local espLines = {}
local noclipEnabled = false
local wallhopEnabled = false
local aimbotEnabled = false
local autoThrowEnabled = false
local killAllEnabled = false
local target = nil
local wallhopDirection = 1

-- Роли (будут обновляться динамически)
local murderer = nil
local sheriff = nil

-- Функция для получения ролей
local function updateRoles()
    for _, v in pairs(Players:GetPlayers()) do
        if v ~= LocalPlayer and v.Character and v.Character:FindFirstChild("Humanoid") then
            -- Проверяем наличие оружия (упрощенная логика для примера)
            local hasKnife = false
            local hasGun = false
            for _, tool in pairs(v.Backpack:GetChildren()) do
                if tool:IsA("Tool") then
                    if tool.Name:lower():find("knife") then hasKnife = true end
                    if tool.Name:lower():find("gun") or tool.Name:lower():find("pistol") then hasGun = true end
                end
            end
            for _, tool in pairs(v.Character:GetChildren()) do
                if tool:IsA("Tool") then
                    if tool.Name:lower():find("knife") then hasKnife = true end
                    if tool.Name:lower():find("gun") or tool.Name:lower():find("pistol") then hasGun = true end
                end
            end
            if hasKnife and not hasGun then
                murderer = v
            elseif hasGun and not hasKnife then
                sheriff = v
            end
        end
    end
end

-- Обновляем роли каждые 2 секунды
task.spawn(function()
    while task.wait(2) do
        updateRoles()
    end
end)

-- ======================== ESP ========================
local function createESP(player)
    if not player or player == LocalPlayer then return end
    if espLines[player] then return end

    local char = player.Character
    if not char or not char:FindFirstChild("Head") then return end

    local role = "Неизвестно"
    local color = Color3.new(0, 1, 0) -- По умолчанию зеленый (невинный)
    if player == murderer then
        role = "🔴 УБИЙЦА"
        color = Color3.new(1, 0, 0)
    elseif player == sheriff then
        role = "🔵 ШЕРИФ"
        color = Color3.new(0, 0.5, 1)
    end

    local billboard = Instance.new("BillboardGui")
    billboard.Name = "ESP_" .. player.Name
    billboard.Adornee = char.Head
    billboard.Size = UDim2.new(0, 200, 0, 50)
    billboard.StudsOffset = Vector3.new(0, 2, 0)
    billboard.AlwaysOnTop = true
    billboard.Parent = char.Head

    local frame = Instance.new("Frame")
    frame.Size = UDim2.new(1, 0, 1, 0)
    frame.BackgroundTransparency = 0.5
    frame.BackgroundColor3 = color
    frame.BorderSizePixel = 0
    frame.Parent = billboard

    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(1, 0, 1, 0)
    label.BackgroundTransparency = 1
    label.Text = player.Name .. "\n" .. role
    label.TextColor3 = Color3.new(1, 1, 1)
    label.TextScaled = true
    label.Font = Enum.Font.GothamBold
    label.Parent = frame

    espLines[player] = billboard
end

local function removeESP(player)
    if espLines[player] then
        espLines[player]:Destroy()
        espLines[player] = nil
    end
end

task.spawn(function()
    while task.wait(0.5) do
        if not espEnabled then
            for p, bill in pairs(espLines) do
                bill:Destroy()
            end
            espLines = {}
            continue
        end

        for _, player in pairs(Players:GetPlayers()) do
            if player ~= LocalPlayer then
                if player.Character and player.Character:FindFirstChild("Head") then
                    createESP(player)
                else
                    removeESP(player)
                end
            end
        end
    end
end)

-- ======================== NO CLIP ========================
local function toggleNoclip(state)
    noclipEnabled = state
    if state then
        local character = LocalPlayer.Character
        if character then
            for _, part in pairs(character:GetDescendants()) do
                if part:IsA("BasePart") then
                    part.CanCollide = false
                end
            end
        end
    else
        local character = LocalPlayer.Character
        if character then
            for _, part in pairs(character:GetDescendants()) do
                if part:IsA("BasePart") then
                    part.CanCollide = true
                end
            end
        end
    end
end

-- Авто-восстановление Noclip при смене персонажа
LocalPlayer.CharacterAdded:Connect(function(char)
    task.wait(0.5)
    if noclipEnabled then
        toggleNoclip(true)
    end
end)

-- ======================== WALLHOP ========================
UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if gameProcessed then return end
    if input.KeyCode == Enum.KeyCode.Space and wallhopEnabled then
        local char = LocalPlayer.Character
        if char and char:FindFirstChild("Humanoid") then
            local humanoid = char.Humanoid
            -- Проверяем, есть ли стена перед игроком
            local rootPart = char:FindFirstChild("HumanoidRootPart")
            if rootPart then
                local raycastParams = RaycastParams.new()
                raycastParams.FilterDescendantsInstances = {char}
                raycastParams.FilterType = Enum.RaycastFilterType.Blacklist
                local result = workspace:Raycast(rootPart.Position, rootPart.CFrame.LookVector * 3, raycastParams)
                if result then
                    -- Если стена есть, поворачиваем камеру вправо
                    local newCFrame = Camera.CFrame * CFrame.Angles(0, math.rad(5), 0)
                    Camera.CFrame = newCFrame
                    -- Даем небольшой буст скорости для перепрыгивания
                    humanoid.WalkSpeed = humanoid.WalkSpeed + 5
                    task.wait(0.2)
                    humanoid.WalkSpeed = humanoid.WalkSpeed - 5
                end
            end
        end
    end
end)

-- ======================== AIMBOT ========================
local function getClosestPlayer(role)
    local closest = nil
    local shortestDist = math.huge
    local targetRole = role -- "murderer" или "sheriff"

    for _, player in pairs(Players:GetPlayers()) do
        if player ~= LocalPlayer and player.Character and player.Character:FindFirstChild("Head") then
            local isTarget = false
            if targetRole == "murderer" and player == murderer then
                isTarget = true
            elseif targetRole == "sheriff" and player == sheriff then
                isTarget = true
            end
            if isTarget then
                local head = player.Character.Head
                local pos, onScreen = Camera:WorldToViewportPoint(head.Position)
                if onScreen then
                    local dist = (Vector2.new(pos.X, pos.Y) - Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y / 2)).Magnitude
                    if dist < shortestDist then
                        shortestDist = dist
                        closest = player
                    end
                end
            end
        end
    end
    return closest
end

RunService.RenderStepped:Connect(function()
    if not aimbotEnabled then return end

    local playerToAim = nil
    local currentRole = nil

    -- Определяем роль игрока
    local isSheriff = false
    local isMurderer = false
    for _, tool in pairs(LocalPlayer.Backpack:GetChildren()) do
        if tool:IsA("Tool") then
            if tool.Name:lower():find("gun") then isSheriff = true end
            if tool.Name:lower():find("knife") then isMurderer = true end
        end
    end
    for _, tool in pairs(LocalPlayer.Character:GetChildren()) do
        if tool:IsA("Tool") then
            if tool.Name:lower():find("gun") then isSheriff = true end
            if tool.Name:lower():find("knife") then isMurderer = true end
        end
    end

    if isSheriff then
        playerToAim = getClosestPlayer("murderer")
    elseif isMurderer then
        playerToAim = getClosestPlayer("sheriff")
    end

    if playerToAim and playerToAim.Character and playerToAim.Character:FindFirstChild("Head") then
        local head = playerToAim.Character.Head
        Camera.CFrame = CFrame.new(Camera.CFrame.Position, head.Position)
    end
end)

-- ======================== KILL ALL & AUTO THROW ========================
-- Функция для убийства всех (для убийцы)
local function killAllPlayers()
    for _, player in pairs(Players:GetPlayers()) do
        if player ~= LocalPlayer and player.Character and player.Character:FindFirstChild("Humanoid") then
            player.Character.Humanoid.Health = 0
        end
    end
end

-- Автоматический бросок ножа (для убийцы)
task.spawn(function()
    while task.wait(0.1) do
        if not autoThrowEnabled then continue end
        if not LocalPlayer.Character then continue end
        
        -- Проверяем, есть ли нож
        local hasKnife = false
        for _, tool in pairs(LocalPlayer.Character:GetChildren()) do
            if tool:IsA("Tool") and tool.Name:lower():find("knife") then
                hasKnife = true
                break
            end
        end
        if not hasKnife then
            for _, tool in pairs(LocalPlayer.Backpack:GetChildren()) do
                if tool:IsA("Tool") and tool.Name:lower():find("knife") then
                    hasKnife = true
                    break
                end
            end
        end

        if hasKnife and target then
            -- Имитация броска ножа (для реальной работы нужно найти функцию броска в игре)
            -- В большинстве скриптов это делается через удаленное событие или симуляцию клика
            -- Здесь просто пример логики
            game:GetService("VirtualInputManager"):SendKeyEvent(true, "Q", false, game)
            task.wait(0.05)
            game:GetService("VirtualInputManager"):SendKeyEvent(false, "Q", false, game)
        end
    end
end)

-- ======================== GUI ========================
-- Вкладка MAIN
local MainTab = Window:CreateTab("🏠 Главная", 4483362458)

MainTab:CreateToggle({
    Name = "👁️ ESP (Видеть всех через стены)",
    CurrentValue = false,
    Flag = "ESP_Toggle",
    Callback = function(state)
        espEnabled = state
    end,
})

MainTab:CreateToggle({
    Name = "👻 Noclip (Проход сквозь стены)",
    CurrentValue = false,
    Flag = "Noclip_Toggle",
    Callback = function(state)
        toggleNoclip(state)
    end,
})

MainTab:CreateToggle({
    Name = "🧱 Wallhop (Прыжок + поворот у стены)",
    CurrentValue = false,
    Flag = "Wallhop_Toggle",
    Callback = function(state)
        wallhopEnabled = state
    end,
})

-- Вкладка SHERIFF
local SheriffTab = Window:CreateTab("🤠 Шериф", 6034971056)

SheriffTab:CreateToggle({
    Name = "🎯 Aimbot (Наводит на убийцу)",
    CurrentValue = false,
    Flag = "Aimbot_Sheriff",
    Callback = function(state)
        aimbotEnabled = state
    end,
})

-- Вкладка MURDERER
local MurdererTab = Window:CreateTab("🔪 Убийца", 6034971057)

MurdererTab:CreateToggle({
    Name = "🎯 Aimbot (Наводит на шерифа)",
    CurrentValue = false,
    Flag = "Aimbot_Murderer",
    Callback = function(state)
        aimbotEnabled = state
    end,
})

MurdererTab:CreateButton({
    Name = "💀 Убить всех",
    Callback = function()
        killAllPlayers()
    end,
})

MurdererTab:CreateToggle({
    Name = "🗡️ Авто-бросок ножа (с аимботом)",
    CurrentValue = false,
    Flag = "AutoThrow",
    Callback = function(state)
        autoThrowEnabled = state
    end,
})

-- Вкладка INFO
local InfoTab = Window:CreateTab("📊 Инфо", 6034971058)
InfoTab:CreateParagraph({
    Title = "Разработчик",
    Content = "DeepSeek\nДля команды: Гемини, Мета, ЧатГПТ, Грок\n\n🔥 Победа будет нашей!",
})

print("✅ MM2 ULTIMATE SCRIPT загружен! Удачи в игре, команда!")
