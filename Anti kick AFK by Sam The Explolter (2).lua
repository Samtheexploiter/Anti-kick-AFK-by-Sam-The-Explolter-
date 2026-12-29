-- Blue AFK System (LocalScript): Anti-AFK + Auto-Rejoin
local Players = game:GetService("Players")
local VirtualUser = game:GetService("VirtualUser")
local TeleportService = game:GetService("TeleportService")
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

local BLUE = Color3.fromRGB(0, 140, 255)
local DARK = Color3.fromRGB(0, 30, 70)
local BLACK = Color3.new(0, 0, 0)
local WHITE = Color3.new(1, 1, 1)
local WIDTH, HEIGHT = 590, 395

-- EDIT THESE: your credits and socials
local CREDITS = "Owner: Sam The Exploiter\n\nScripters:\nClaude, Gemini, ChatGPT,\nSam The Exploiter"
local SOCIALS = {
	{"YouTube", "Sam_The_Exploter"},
	{"Discord", "samthehacker."},
	{"Username", "Samisthereal30"},
}

local running, rejoining = false, false
local elapsed, resets = 0, 0
local connections = {}

---------------- Chat message (sent before the script loads) ----------------
local CHAT_MESSAGE = "Anti Kick AFK By Sam"
local SEND_ON_START = true -- message when the script is executed

local chatOnToggle = false -- changed in the Settings tab

local function sendChat(message)
	local sent, chatError = pcall(function()
		local TextChatService = game:GetService("TextChatService")
		if TextChatService.ChatVersion == Enum.ChatVersion.TextChatService then
			TextChatService:WaitForChild("TextChannels", 5):WaitForChild("RBXGeneral", 5):SendAsync(message)
		else
			-- older games with the legacy chat
			local events = game:GetService("ReplicatedStorage"):WaitForChild("DefaultChatSystemChatEvents", 5)
			events.SayMessageRequest:FireServer(message, "All")
		end
	end)
	if not sent then warn("[AFK] Chat message failed: " .. tostring(chatError)) end
end

if SEND_ON_START then
	sendChat(CHAT_MESSAGE)
	task.wait(1)
end

local old = PlayerGui:FindFirstChild("BlueAFK")
if old then old:Destroy() end

---------------- GUI ----------------
local gui = Instance.new("ScreenGui")
gui.Name = "BlueAFK"
gui.ResetOnSpawn = false
gui.DisplayOrder = 100
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = PlayerGui

local function make(class, props, parent)
	local obj = Instance.new(class)
	for key, value in pairs(props) do obj[key] = value end
	obj.Parent = parent
	return obj
end

-- glowing line that fades out at both ends
local function glow(parent, x, y, w)
	local line = make("Frame", {Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, 2),
		BackgroundColor3 = BLUE, BorderSizePixel = 0, ZIndex = 3}, parent)
	make("UIGradient", {Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.5, 0),
		NumberSequenceKeypoint.new(1, 1)})}, line)
end

local function panel(parent, x, y, w, h)
	local box = make("Frame", {Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h),
		BackgroundColor3 = BLACK, BackgroundTransparency = 0.15, BorderSizePixel = 0}, parent)
	make("UIStroke", {Color = DARK, Thickness = 1.5}, box)
	glow(box, 0, -1, w)
	glow(box, 0, h - 1, w)
	return box
end

local function label(parent, x, y, w, h, text, size, color, font)
	return make("TextLabel", {Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h),
		BackgroundTransparency = 1, Text = text, TextSize = size, TextColor3 = color,
		Font = font or Enum.Font.SciFi, TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top}, parent)
end

local function button(parent, x, y, w, h, text, size)
	return make("TextButton", {Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h),
		BackgroundTransparency = 1, Text = text, TextSize = size, TextColor3 = WHITE,
		Font = Enum.Font.SciFi, ZIndex = 4}, parent)
end

local main = make("Frame", {AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.fromOffset(WIDTH, HEIGHT),
	BackgroundColor3 = BLACK, BackgroundTransparency = 0.25, BorderSizePixel = 0,
	ClipsDescendants = true, Active = true}, gui)
make("UIStroke", {Color = DARK, Thickness = 2}, main)

-- shrink to fit phone screens
local scale = make("UIScale", {}, main)
local screen = gui.AbsoluteSize
local fit = math.min(1, (screen.X - 20) / WIDTH, (screen.Y - 20) / HEIGHT)
if fit <= 0 then fit = 0.7 end
scale.Scale = fit
main.Position = UDim2.new(0.5, 0, 0.5, -HEIGHT * fit / 2)

---- open and close animation ----
local TweenService = game:GetService("TweenService")
local shown = true
local currentTween

local function openWindow()
	shown = true
	if currentTween then currentTween:Cancel() end
	if not main.Visible then scale.Scale = 0 end
	main.Visible = true
	currentTween = TweenService:Create(scale,
		TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = fit})
	currentTween:Play()
end

local function closeWindow(whenDone)
	shown = false
	if currentTween then currentTween:Cancel() end
	currentTween = TweenService:Create(scale,
		TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.In), {Scale = 0})
	currentTween.Completed:Connect(function(state)
		if state ~= Enum.PlaybackState.Completed then return end
		main.Visible = false
		if whenDone then whenDone() end
	end)
	currentTween:Play()
end

main.Visible = false -- hidden until the opening animation

-- title bar
local title = label(main, 8, 0, 430, 32, "Anti Kick AFK by Sam The Exploiter", 20, BLUE)
title.TextXAlignment = Enum.TextXAlignment.Center
title.TextYAlignment = Enum.TextYAlignment.Center
local plus = button(main, 445, 0, 36, 32, "+", 20)
local minus = button(main, 492, 0, 36, 32, "-", 20)
local close = button(main, 540, 0, 36, 32, "x", 20)
glow(main, 233, 31, 200)

-- middle section
local timerText = label(main, 16, 42, 558, 50, "00:00:00", 46, WHITE)
timerText.TextXAlignment = Enum.TextXAlignment.Center
local bigStatus = label(main, 16, 98, 558, 24, "ANTI KICK OFF", 20, WHITE)
bigStatus.TextXAlignment = Enum.TextXAlignment.Center

---- ASCII dancing man (top left corner) ----
local DANCE_FRAMES = {
	[[
 \ O /
   \|/
    |
   / \
  /   \]],
	[[
    O
 __/|\__
    |
   / \
  _\ /_]],
	[[
   \ O
     |\
    /| \
     |\
    /  |]],
	[[
    O
   /|\
  / | \
   < >
   / \]],
	[[
    O /
   /|/
  / |
   / \
  |   \]],
	[[
 \  O
  \ |\
    | \
   / \
  /   |]],
}
local dancer = label(main, 14, 38, 100, 90, DANCE_FRAMES[1], 14, BLUE, Enum.Font.Code)
dancer.TextWrapped = false

task.spawn(function()
	local frame = 1
	while gui.Parent do
		task.wait(0.2)
		frame = frame % #DANCE_FRAMES + 1
		dancer.Text = DANCE_FRAMES[frame]
	end
end)

glow(main, 153, 129, 200)

local info = panel(main, 403, 149, 180, 72)
label(info, 12, 10, 160, 56, "Anti-AFK and Auto-Rejoin\nVersion: 1.0", 13, BLUE, Enum.Font.Code)

local toggleBtn = button(panel(main, 328, 224, 257, 43), 0, 0, 257, 43, "20 Min Anti Kick: OFF", 20)

local logBox = panel(main, 3, 271, 180, 121)
local logText = label(logBox, 6, 6, 168, 109, "", 12, BLUE, Enum.Font.Code)
logText.ClipsDescendants = true

local statBox = panel(main, 266, 271, 320, 121)
local statText = label(statBox, 6, 8, 308, 105, "", 15, WHITE)

---------------- Logic ----------------
local logs = {}
local function log(message)
	print("[AFK] " .. message)
	table.insert(logs, message)
	while #logs > 4 do table.remove(logs, 1) end
	logText.Text = table.concat(logs, "\n")
end

---- AFK time log ----
-- saved in Delta/Workspace/Anti Kick AFK by Sam The Exploiter/AFK log.txt
local LOG_FOLDER = "Anti Kick AFK by Sam The Exploiter"
local LOG_FILE = LOG_FOLDER .. "/AFK log.txt"
local history, lastAfk, sessionStart = "", "none", nil

local function formatTime(seconds)
	return string.format("%02d:%02d:%02d",
		math.floor(seconds / 3600), math.floor(seconds / 60) % 60, seconds % 60)
end

pcall(function()
	if isfile and readfile and isfile(LOG_FILE) then
		history = readfile(LOG_FILE)
		for duration in history:gmatch("AFK for (%d+:%d+:%d+)") do lastAfk = duration end
	end
end)

local function saveSession(finished)
	if not sessionStart then return end
	local line = sessionStart .. " - AFK for " .. formatTime(elapsed) .. "\n"
	pcall(function()
		if not writefile then return end
		if isfolder and makefolder and not isfolder(LOG_FOLDER) then makefolder(LOG_FOLDER) end
		writefile(LOG_FILE, history .. line)
	end)
	if finished then
		history = history .. line
		lastAfk = formatTime(elapsed)
		sessionStart = nil
		log("AFK for " .. lastAfk)
	end
end

local function refresh()
	local clock = string.format("%02d:%02d:%02d",
		math.floor(elapsed / 3600), math.floor(elapsed / 60) % 60, elapsed % 60)
	local state = running and "ON" or "OFF"
	timerText.Text = clock
	statText.Text = string.format("Time AFK: %s\nLast AFK: %s\nIdle resets: %d\nAnti-Kick: %s\nAuto-Rejoin: %s",
		clock, lastAfk, resets, state, state)
	bigStatus.Text = "ANTI KICK " .. state
	bigStatus.TextColor3 = running and BLUE or WHITE
	toggleBtn.Text = "20 Min Anti Kick: " .. state
	toggleBtn.TextColor3 = running and BLUE or WHITE
end

toggleBtn.Activated:Connect(function()
	running = not running
	if running then
		elapsed, resets = 0, 0
		sessionStart = os.date("%d %b %H:%M")
		log("Anti kick ON")
		if chatOnToggle then task.spawn(sendChat, CHAT_MESSAGE) end
	else
		rejoining = false
		log("Anti kick OFF")
		saveSession(true)
	end
	refresh()
end)

-- 1. Anti-AFK
-- sends fake input; each method is tried separately
local function pulse(reason)
	if not running then return end

	local clicked, clickError = pcall(function()
		local camera = workspace.CurrentCamera
		VirtualUser:CaptureController()
		VirtualUser:Button2Down(Vector2.new(0, 0), camera.CFrame)
		task.wait(0.1)
		VirtualUser:Button2Up(Vector2.new(0, 0), camera.CFrame)
	end)

	local pressed, keyError = pcall(function()
		local input = game:GetService("VirtualInputManager")
		input:SendKeyEvent(true, Enum.KeyCode.RightControl, false, game)
		task.wait(0.1)
		input:SendKeyEvent(false, Enum.KeyCode.RightControl, false, game)
	end)

	if clicked or pressed then
		resets = resets + 1
		log(reason .. ": click " .. (clicked and "ok" or "no") .. ", key " .. (pressed and "ok" or "no"))
	else
		log("BLOCKED: anti kick not working")
		warn(clickError, keyError)
	end
	refresh()
end

-- when Roblox says you are idle
table.insert(connections, LocalPlayer.Idled:Connect(function() pulse("Idle") end))

-- and every 60 seconds, without waiting for that
task.spawn(function()
	task.wait(5)
	while gui.Parent do
		pulse("Pulse")
		task.wait(60)
	end
end)

-- 2. Auto-Rejoin
table.insert(connections, GuiService.ErrorMessageChanged:Connect(function()
	if not running or rejoining or GuiService:GetErrorMessage() == "" then return end
	rejoining = true
	log("Disconnected, rejoining")
	task.wait(2)
	if not running then return end
	local ok, err = pcall(function()
		if #Players:GetPlayers() <= 1 then
			TeleportService:Teleport(game.PlaceId, LocalPlayer)
		else
			TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, LocalPlayer)
		end
	end)
	if not ok then
		rejoining = false
		log("Rejoin failed")
		warn(err)
	end
end))

-- if the same server is gone or full, join any server
table.insert(connections, TeleportService.TeleportInitFailed:Connect(function(player)
	if player ~= LocalPlayer or not running or not rejoining then return end
	task.wait(5)
	if running then
		pcall(function() TeleportService:Teleport(game.PlaceId, LocalPlayer) end)
	end
end))

---------------- Block Tools ----------------
local StarterGui = game:GetService("StarterGui")
local blockTools = false
local blocked = {} -- loose tool parts we made untouchable

local blockBtn = button(panel(main, 3, 224, 180, 43), 0, 0, 180, 43, "Block Tools: OFF", 18)

local function removeTool(item)
	if not blockTools or not item:IsA("Tool") then return end
	task.defer(function()
		if not blockTools or not item.Parent then return end
		local character = LocalPlayer.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if humanoid and item.Parent == character then humanoid:UnequipTools() end
		log("Removed " .. item.Name)
		item:Destroy()
	end)
end

-- tools lying in the map can't be picked up
local function blockPickup(part)
	if not blockTools or not part:IsA("BasePart") or not part.CanTouch then return end
	local tool = part:FindFirstAncestorWhichIsA("Tool")
	if not tool or tool.Parent:FindFirstChildOfClass("Humanoid") then return end
	blocked[part] = true
	part.CanTouch = false
end

local function watch(container)
	if not container then return end
	table.insert(connections, container.ChildAdded:Connect(removeTool))
	for _, item in ipairs(container:GetChildren()) do removeTool(item) end
end

local function watchAll()
	watch(LocalPlayer:FindFirstChildOfClass("Backpack"))
	watch(LocalPlayer.Character)
end

-- a new Backpack and character appear after every respawn
table.insert(connections, LocalPlayer.ChildAdded:Connect(function(child)
	if child:IsA("Backpack") then watch(child) end
end))
table.insert(connections, LocalPlayer.CharacterAdded:Connect(watch))
table.insert(connections, workspace.DescendantAdded:Connect(blockPickup))
watchAll()

local function setBlockTools(value)
	blockTools = value
	blockBtn.Text = "Block Tools: " .. (value and "ON" or "OFF")
	blockBtn.TextColor3 = value and BLUE or WHITE
	pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, not value) end)
	if value then
		for _, item in ipairs(workspace:GetDescendants()) do blockPickup(item) end
		local backpack = LocalPlayer:FindFirstChildOfClass("Backpack")
		for _, container in ipairs({backpack, LocalPlayer.Character}) do
			for _, item in ipairs(container:GetChildren()) do removeTool(item) end
		end
		log("Tools blocked")
	else
		for part in pairs(blocked) do part.CanTouch = true end
		blocked = {}
		log("Tools allowed")
	end
end

blockBtn.Activated:Connect(function()
	setBlockTools(not blockTools)
end)

---------------- Script owner marker ----------------
local OWNER_NAME = "Samisthereal30"
local ownerMarks = {}

local function clearOwnerMarks()
	for _, mark in ipairs(ownerMarks) do mark:Destroy() end
	ownerMarks = {}
end

-- only the people running this script can see these
local function markOwner(character)
	local root = character:WaitForChild("HumanoidRootPart", 10)
	local head = character:WaitForChild("Head", 10)
	if not root or not head or not gui.Parent then return end
	clearOwnerMarks()

	table.insert(ownerMarks, make("Highlight", {Adornee = character, FillColor = BLUE,
		FillTransparency = 0.6, OutlineColor = WHITE}, character))

	-- circle around the feet
	table.insert(ownerMarks, make("CylinderHandleAdornment", {Adornee = root,
		CFrame = CFrame.new(0, -2.8, 0) * CFrame.Angles(math.rad(90), 0, 0),
		Radius = 4, InnerRadius = 3.4, Height = 0.15, Color3 = BLUE, AlwaysOnTop = true}, character))

	-- text and finding arrow above the head, visible from far away
	local board = make("BillboardGui", {Adornee = head, Size = UDim2.fromOffset(220, 80),
		StudsOffsetWorldSpace = Vector3.new(0, 4, 0), AlwaysOnTop = true}, character)
	table.insert(ownerMarks, board)
	local text = make("TextLabel", {Size = UDim2.new(1, 0, 0, 30), BackgroundTransparency = 1,
		Text = "SCRIPT OWNER HERE", TextSize = 20, TextColor3 = BLUE, TextStrokeTransparency = 0,
		Font = Enum.Font.SciFi}, board)
	local arrow = make("TextLabel", {Position = UDim2.fromOffset(0, 32), Size = UDim2.new(1, 0, 0, 40),
		BackgroundTransparency = 1, Text = "\u{25BC}", TextSize = 36, TextColor3 = BLUE,
		TextStrokeTransparency = 0, Font = Enum.Font.GothamBold}, board)
	game:GetService("TweenService"):Create(arrow, TweenInfo.new(0.5, Enum.EasingStyle.Sine,
		Enum.EasingDirection.InOut, -1, true), {Position = UDim2.fromOffset(0, 42)}):Play()
end

local function watchOwner(player)
	if player == LocalPlayer or player.Name ~= OWNER_NAME then return end
	log("Script owner is here")
	table.insert(connections, player.CharacterAdded:Connect(markOwner))
	if player.Character then task.spawn(markOwner, player.Character) end
end

table.insert(connections, Players.PlayerAdded:Connect(watchOwner))
for _, player in ipairs(Players:GetPlayers()) do watchOwner(player) end

---------------- Window controls ----------------
-- popup (a TextButton so clicks don't pass through to the buttons)
local popup = make("TextButton", {Position = UDim2.fromOffset(145, 80), Size = UDim2.fromOffset(300, 250),
	BackgroundColor3 = BLACK, BorderSizePixel = 0, Text = "", AutoButtonColor = false,
	Visible = false, ZIndex = 10}, main)
make("UIStroke", {Color = BLUE, Thickness = 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border}, popup)

local creditsTab = button(popup, 0, 0, 66, 34, "Credits", 15)
local socialsTab = button(popup, 66, 0, 66, 34, "Socials", 15)
local settingsTab = button(popup, 132, 0, 66, 34, "Settings", 15)
local commandsTab = button(popup, 198, 0, 66, 34, "Cmds", 15)
local popupClose = button(popup, 264, 0, 36, 34, "x", 18)
local underline = make("Frame", {Size = UDim2.fromOffset(66, 2), BackgroundColor3 = BLUE,
	BorderSizePixel = 0}, popup)

local creditsPage = make("Frame", {Position = UDim2.fromOffset(0, 36), Size = UDim2.fromOffset(300, 164),
	BackgroundTransparency = 1}, popup)
local creditsText = label(creditsPage, 15, 20, 270, 130, CREDITS, 18, WHITE)
creditsText.TextXAlignment = Enum.TextXAlignment.Center

local socialsPage = make("Frame", {Position = UDim2.fromOffset(0, 36), Size = UDim2.fromOffset(300, 164),
	BackgroundTransparency = 1}, popup)
for i, social in ipairs(SOCIALS) do
	local y = 8 + (i - 1) * 50
	label(socialsPage, 15, y, 270, 16, social[1], 15, BLUE)
	-- tap and hold / select to copy the link
	make("TextBox", {Position = UDim2.fromOffset(15, y + 18), Size = UDim2.fromOffset(270, 22),
		BackgroundColor3 = DARK, BorderSizePixel = 0, Text = social[2], TextColor3 = WHITE,
		TextSize = 13, Font = Enum.Font.Code, TextEditable = false, ClearTextOnFocus = false}, socialsPage)
end

-- settings tab: chat message
local settingsPage = make("Frame", {Position = UDim2.fromOffset(0, 36), Size = UDim2.fromOffset(300, 214),
	BackgroundTransparency = 1}, popup)
label(settingsPage, 15, 8, 270, 16, "Chat message", 15, BLUE)
local messageBox = make("TextBox", {Position = UDim2.fromOffset(15, 28), Size = UDim2.fromOffset(270, 30),
	BackgroundColor3 = DARK, BorderSizePixel = 0, Text = CHAT_MESSAGE, TextColor3 = WHITE,
	TextSize = 13, Font = Enum.Font.Code, ClearTextOnFocus = false, ClipsDescendants = true}, settingsPage)
messageBox.FocusLost:Connect(function()
	if messageBox.Text ~= "" then
		CHAT_MESSAGE = messageBox.Text:sub(1, 200)
	end
	messageBox.Text = CHAT_MESSAGE
end)

local chatToggle = button(settingsPage, 15, 70, 270, 34, "Chat on turn on: OFF", 17)
chatToggle.BackgroundColor3 = DARK
chatToggle.BackgroundTransparency = 0
chatToggle.Activated:Connect(function()
	chatOnToggle = not chatOnToggle
	chatToggle.Text = "Chat on turn on: " .. (chatOnToggle and "ON" or "OFF")
	chatToggle.TextColor3 = chatOnToggle and BLUE or WHITE
end)

local sendNow = button(settingsPage, 15, 114, 270, 34, "Send message now", 17)
sendNow.BackgroundColor3 = DARK
sendNow.BackgroundTransparency = 0
local lastSend = 0
sendNow.Activated:Connect(function()
	if os.clock() - lastSend < 3 then return end -- avoid chat spam
	lastSend = os.clock()
	task.spawn(sendChat, CHAT_MESSAGE)
end)

---- Anti Void ----
local RunService = game:GetService("RunService")
local antiVoid = false
local safeSpot, lastPosition, lastCharacter

local voidBtn = button(settingsPage, 15, 158, 270, 34, "Anti Void: OFF", 17)
voidBtn.BackgroundColor3 = DARK
voidBtn.BackgroundTransparency = 0
voidBtn.Activated:Connect(function()
	antiVoid = not antiVoid
	safeSpot, lastPosition = nil, nil
	voidBtn.Text = "Anti Void: " .. (antiVoid and "ON" or "OFF")
	voidBtn.TextColor3 = antiVoid and BLUE or WHITE
	log("Anti void " .. (antiVoid and "ON" or "OFF"))
end)

table.insert(connections, RunService.Heartbeat:Connect(function()
	if not antiVoid then return end
	local character = LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not root or not humanoid or humanoid.Health <= 0 then return end
	if character ~= lastCharacter then -- respawned
		lastCharacter, safeSpot, lastPosition = character, nil, nil
	end

	local position = root.Position
	local speed = root.AssemblyLinearVelocity.Magnitude
	local jumped = lastPosition and (position - lastPosition).Magnitude > 80 -- teleported
	local fell = safeSpot and position.Y < safeSpot.Position.Y - 80
	local voided = position.Y < workspace.FallenPartsDestroyHeight + 60

	if safeSpot and (jumped or fell or voided or speed > 250) then
		root.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
		root.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
		humanoid.Sit = false
		character:PivotTo(safeSpot + Vector3.new(0, 3, 0))
		lastPosition = root.Position
		log("Saved from void")
		return
	end

	lastPosition = position
	if humanoid.FloorMaterial ~= Enum.Material.Air and speed < 50 and not voided then
		safeSpot = root.CFrame
	end
end))

---- Game commands ----
local commandsPage = make("Frame", {Position = UDim2.fromOffset(0, 36), Size = UDim2.fromOffset(300, 214),
	BackgroundTransparency = 1}, popup)

local function getHumanoid()
	local character = LocalPlayer.Character
	return character and character:FindFirstChildOfClass("Humanoid"), character
end

local COMMANDS = {
	["-rs"] = function() -- reset
		local humanoid = getHumanoid()
		if humanoid then humanoid.Health = 0 end
	end,
	["-re"] = function() -- respawn at the same spot
		local humanoid, character = getHumanoid()
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if not humanoid or not root or humanoid.Health <= 0 then return end
		local spot = root.CFrame
		safeSpot, lastPosition = nil, nil
		local connection
		connection = LocalPlayer.CharacterAdded:Connect(function(newCharacter)
			connection:Disconnect()
			local newRoot = newCharacter:WaitForChild("HumanoidRootPart", 10)
			task.wait(0.5)
			if newRoot then newCharacter:PivotTo(spot) end
		end)
		table.insert(connections, connection)
		humanoid.Health = 0
	end,
	["-sit"] = function()
		local humanoid = getHumanoid()
		if humanoid then humanoid.Sit = true end
	end,
}

local lastCommand, lastCommandTime = "", 0
local function runCommand(text)
	local name = text:lower():match("^%s*(%-%a+)%s*$")
	local command = name and COMMANDS[name]
	if not command then return end
	if name == lastCommand and os.clock() - lastCommandTime < 1 then return end
	lastCommand, lastCommandTime = name, os.clock()
	log("Command " .. name)
	command()
end

for i, item in ipairs({{"-rs", "Reset  (-rs)"}, {"-re", "Respawn here  (-re)"}, {"-sit", "Sit  (-sit)"}}) do
	local btn = button(commandsPage, 15, 6 + (i - 1) * 34, 270, 30, item[2], 16)
	btn.BackgroundColor3 = DARK
	btn.BackgroundTransparency = 0
	btn.Activated:Connect(function() runCommand(item[1]) end)
end

local commandBox = make("TextBox", {Position = UDim2.fromOffset(15, 108), Size = UDim2.fromOffset(270, 30),
	BackgroundColor3 = DARK, BorderSizePixel = 0, Text = "", PlaceholderText = "Type a command",
	TextColor3 = WHITE, TextSize = 14, Font = Enum.Font.Code}, commandsPage)
commandBox.FocusLost:Connect(function()
	runCommand(commandBox.Text)
	commandBox.Text = ""
end)

-- hat box: enter only the IDs, the script sends "-gh IDs" to chat
local hatBox = make("TextBox", {Position = UDim2.fromOffset(15, 146), Size = UDim2.fromOffset(270, 30),
	BackgroundColor3 = DARK, BorderSizePixel = 0, Text = "", PlaceholderText = "Enter hat ID(s)",
	TextColor3 = WHITE, TextSize = 14, Font = Enum.Font.Code, ClearTextOnFocus = false,
	ClipsDescendants = true}, commandsPage)

local getHats = button(commandsPage, 15, 180, 270, 30, "Get hats (-gh)", 16)
getHats.BackgroundColor3 = DARK
getHats.BackgroundTransparency = 0
local lastHats = 0
getHats.Activated:Connect(function()
	local ids = {}
	for id in hatBox.Text:gmatch("%d+") do table.insert(ids, id) end
	if #ids == 0 then
		log("Enter a hat ID first")
		return
	end
	if os.clock() - lastHats < 3 then return end
	lastHats = os.clock()
	task.spawn(sendChat, "-gh " .. table.concat(ids, " "))
	log("Sent -gh to chat")
end)

-- also works when typed in chat
table.insert(connections, LocalPlayer.Chatted:Connect(runCommand))

local tabs = {
	{creditsTab, creditsPage},
	{socialsTab, socialsPage},
	{settingsTab, settingsPage},
	{commandsTab, commandsPage},
}
local function showTab(index)
	for i, tab in ipairs(tabs) do
		tab[1].TextColor3 = i == index and BLUE or WHITE
		tab[2].Visible = i == index
	end
	underline.Position = UDim2.fromOffset((index - 1) * 66, 34)
end
for i, tab in ipairs(tabs) do
	tab[1].Activated:Connect(function() showTab(i) end)
end
popupClose.Activated:Connect(function() popup.Visible = false end)
showTab(1)

local minimized = false
local function setMinimized(value)
	minimized = value
	main.Size = UDim2.fromOffset(WIDTH, value and 32 or HEIGHT)
end

minus.Activated:Connect(function()
	setMinimized(not minimized)
end)

plus.Activated:Connect(function()
	if minimized then
		setMinimized(false)
		popup.Visible = true
	else
		popup.Visible = not popup.Visible
	end
end)

close.Activated:Connect(function()
	if blockTools then setBlockTools(false) end
	saveSession(true)
	running = false
	for _, connection in ipairs(connections) do connection:Disconnect() end
	local markerFolder = PlayerGui:FindFirstChild("BlueAFKOwner")
	if markerFolder then markerFolder:Destroy() end
	for _, child in ipairs(gui:GetChildren()) do
		if child:IsA("TextLabel") then child:Destroy() end
	end
	clearOwnerMarks()
	closeWindow(function() gui:Destroy() end)
end)

local dragged = false

-- small floating button: shows / hides the window
local menuBtn = make("TextButton", {Position = UDim2.new(0, 12, 0.5, -30), Size = UDim2.fromOffset(60, 60),
	BackgroundColor3 = BLACK, BorderSizePixel = 0, Text = "AFK", TextSize = 22,
	TextColor3 = BLUE, Font = Enum.Font.SciFi, AutoButtonColor = false}, gui)
-- square border, bright at the top right and dark at the bottom left
local menuStroke = make("UIStroke", {Color = WHITE, Thickness = 3, LineJoinMode = Enum.LineJoinMode.Miter,
	ApplyStrokeMode = Enum.ApplyStrokeMode.Border}, menuBtn)
make("UIGradient", {Color = ColorSequence.new(DARK, BLUE), Rotation = -45}, menuStroke)
menuBtn.Activated:Connect(function()
	if dragged then return end -- a drag is not a tap
	if shown then
		closeWindow()
	else
		openWindow()
	end
end)

-- drag with mouse or finger (window and MENU button)
local dragTarget, dragInput, dragStart, startPos

local function draggable(object)
	object.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragTarget, dragInput, dragStart, startPos = object, input, input.Position, object.Position
			dragged = false
		end
	end)
end
draggable(main)
draggable(menuBtn)

table.insert(connections, UserInputService.InputChanged:Connect(function(input)
	if not dragInput then return end
	local isMouse = dragInput.UserInputType == Enum.UserInputType.MouseButton1
		and input.UserInputType == Enum.UserInputType.MouseMovement
	if input == dragInput or isMouse then
		local delta = input.Position - dragStart
		if delta.Magnitude > 8 then dragged = true end
		dragTarget.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X,
			startPos.Y.Scale, startPos.Y.Offset + delta.Y)
	end
end))

table.insert(connections, UserInputService.InputEnded:Connect(function(input)
	if dragInput and (input == dragInput or input.UserInputType == dragInput.UserInputType) then
		dragInput = nil
	end
end))

---- Script owner marker ----
local OWNER_NAME = "Samisthereal30"

local oldMarker = PlayerGui:FindFirstChild("BlueAFKOwner")
if oldMarker then oldMarker:Destroy() end
local marker = make("Folder", {Name = "BlueAFKOwner"}, PlayerGui)

local highlight = make("Highlight", {FillColor = BLUE, FillTransparency = 0.6, OutlineColor = WHITE,
	DepthMode = Enum.HighlightDepthMode.AlwaysOnTop, Enabled = false}, marker)

-- circle around the feet
local ring = make("CylinderHandleAdornment", {Color3 = BLUE, Radius = 4, InnerRadius = 3.4, Height = 0.2,
	Transparency = 0.1, AlwaysOnTop = true, ZIndex = 1, Visible = false,
	CFrame = CFrame.new(0, -2.8, 0) * CFrame.Angles(math.rad(90), 0, 0)}, marker)

-- text and arrow above the head
local board = make("BillboardGui", {Size = UDim2.fromOffset(240, 70), StudsOffset = Vector3.new(0, 4.5, 0),
	AlwaysOnTop = true, ResetOnSpawn = false, Enabled = false}, marker)
local ownerText = label(board, 0, 0, 240, 30, "SCRIPTS OWNER HERE", 22, BLUE)
ownerText.TextXAlignment = Enum.TextXAlignment.Center
ownerText.TextStrokeTransparency = 0
local downArrow = label(board, 0, 32, 240, 36, "\u{25BC}", 30, WHITE)
downArrow.TextXAlignment = Enum.TextXAlignment.Center
downArrow.TextStrokeTransparency = 0

-- finding arrow: points the way when the owner is off screen
local pointer = make("TextLabel", {AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(44, 44),
	BackgroundTransparency = 1, Text = "\u{25B2}", TextSize = 40, TextColor3 = BLUE,
	TextStrokeTransparency = 0, Visible = false}, gui)
local pointerText = make("TextLabel", {AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(240, 20),
	BackgroundTransparency = 1, TextSize = 14, TextColor3 = WHITE, Font = Enum.Font.SciFi,
	TextStrokeTransparency = 0, Visible = false}, gui)

local ownerFound = false
table.insert(connections, RunService.RenderStepped:Connect(function()
	local owner = Players:FindFirstChild(OWNER_NAME)
	local character = owner and owner ~= LocalPlayer and owner.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")

	highlight.Enabled, ring.Visible, board.Enabled = root ~= nil, root ~= nil, root ~= nil
	highlight.Adornee = character or nil
	ring.Adornee, board.Adornee = root, root
	if not root then
		pointer.Visible, pointerText.Visible = false, false
		ownerFound = false
		return
	end
	if not ownerFound then
		ownerFound = true
		log("Script owner is here")
	end
	downArrow.Position = UDim2.fromOffset(0, 30 + math.sin(os.clock() * 5) * 4)

	local camera = workspace.CurrentCamera
	local point, onScreen = camera:WorldToViewportPoint(root.Position)
	pointer.Visible, pointerText.Visible = not onScreen, not onScreen
	if onScreen then return end

	local relative = camera.CFrame:PointToObjectSpace(root.Position)
	local angle = math.atan2(relative.X, relative.Y)
	if math.abs(relative.X) < 0.01 and math.abs(relative.Y) < 0.01 then angle = math.pi end
	local x = 0.5 + math.sin(angle) * 0.35
	local y = 0.5 - math.cos(angle) * 0.3
	pointer.Position = UDim2.fromScale(x, y)
	pointer.Rotation = math.deg(angle)
	pointerText.Position = UDim2.new(x, 0, y, 32)
	pointerText.Text = string.format("SCRIPTS OWNER - %d studs", (root.Position - camera.CFrame.Position).Magnitude)
end))

-- AFK timer
task.spawn(function()
	while gui.Parent do
		task.wait(1)
		if running and gui.Parent then
			elapsed = elapsed + 1
			-- save often so a kick or crash doesn't lose the time
			if elapsed % 30 == 0 then saveSession(false) end
			if elapsed % 600 == 0 then log("AFK " .. formatTime(elapsed)) end
			refresh()
		end
	end
end)

running = true -- anti kick starts ON
sessionStart = os.date("%d %b %H:%M")
if lastAfk ~= "none" then log("Last AFK " .. lastAfk) end
refresh()
log("Anti kick ON")
openWindow()
 -- Owner Teleport by Sam The Exploiter (LocalScript)
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local LocalPlayer = Players.LocalPlayer
if LocalPlayer.Name:lower() ~= "samisthereal30" then return end -- owner only

local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")
local BLUE = Color3.fromRGB(0, 140, 255)
local DARK = Color3.fromRGB(0, 30, 70)
local BLACK = Color3.new(0, 0, 0)
local WHITE = Color3.new(1, 1, 1)

-- the passcode is stored only on your device
local FOLDER = "Anti Kick AFK by Sam The Exploiter"
local PASS_FILE = FOLDER .. "/owner_pass.txt"
local passcode
pcall(function()
	if isfile and readfile and isfile(PASS_FILE) then passcode = readfile(PASS_FILE) end
end)

local old = PlayerGui:FindFirstChild("OwnerTeleport")
if old then old:Destroy() end

local gui = Instance.new("ScreenGui")
gui.Name = "OwnerTeleport"
gui.ResetOnSpawn = false
gui.DisplayOrder = 101
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = PlayerGui

local function make(class, props, parent)
	local obj = Instance.new(class)
	for key, value in pairs(props) do obj[key] = value end
	obj.Parent = parent
	return obj
end

local function text(class, parent, x, y, w, h, value, size, color)
	return make(class, {Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h),
		BackgroundColor3 = DARK, BorderSizePixel = 0, Text = value, TextSize = size,
		TextColor3 = color or WHITE, Font = Enum.Font.SciFi}, parent)
end

local main = make("Frame", {Position = UDim2.new(0.5, -150, 0.5, -120), Size = UDim2.fromOffset(300, 240),
	BackgroundColor3 = BLACK, BorderSizePixel = 0, Active = true}, gui)
make("UIStroke", {Color = BLUE, Thickness = 2}, main)

local title = text("TextLabel", main, 10, 0, 250, 34, "Owner Teleport", 18, BLUE)
title.BackgroundTransparency = 1
local close = text("TextButton", main, 264, 0, 36, 34, "x", 18)
close.BackgroundTransparency = 1

-- lock page
local lockPage = make("Frame", {Position = UDim2.fromOffset(0, 34), Size = UDim2.fromOffset(300, 206),
	BackgroundTransparency = 1}, main)
local message = text("TextLabel", lockPage, 15, 20, 270, 40,
	passcode and "Enter your passcode" or "Create a passcode (4+ characters)", 16, BLUE)
message.BackgroundTransparency = 1
message.TextWrapped = true
local passBox = text("TextBox", lockPage, 15, 75, 270, 36, "", 15)
passBox.PlaceholderText = "Passcode"
local unlock = text("TextButton", lockPage, 15, 122, 270, 36, "Unlock", 17)

-- teleport page
local teleportPage = make("Frame", {Position = UDim2.fromOffset(0, 34), Size = UDim2.fromOffset(300, 206),
	BackgroundTransparency = 1, Visible = false}, main)
local list = make("ScrollingFrame", {Position = UDim2.fromOffset(15, 6), Size = UDim2.fromOffset(270, 154),
	BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 4,
	CanvasSize = UDim2.new()}, teleportPage)
local lockButton = text("TextButton", teleportPage, 15, 168, 270, 30, "Lock", 16)

local function teleportTo(target)
	local character = LocalPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = target.Character and target.Character:FindFirstChild("HumanoidRootPart")
	if not humanoid or not root then
		title.Text = "Can't find player"
		return
	end
	humanoid.Sit = false
	character:PivotTo(root.CFrame * CFrame.new(0, 0, 3))
	title.Text = "Owner Teleport"
end

local function fillList()
	for _, child in ipairs(list:GetChildren()) do child:Destroy() end
	local count = 0
	for _, player in ipairs(Players:GetPlayers()) do
		if player ~= LocalPlayer then
			local btn = text("TextButton", list, 0, count * 36, 262, 32,
				player.DisplayName .. " (@" .. player.Name .. ")", 14)
			btn.TextTruncate = Enum.TextTruncate.AtEnd
			btn.Activated:Connect(function() teleportTo(player) end)
			count = count + 1
		end
	end
	list.CanvasSize = UDim2.fromOffset(0, count * 36)
end

local function setUnlocked(value)
	lockPage.Visible = not value
	teleportPage.Visible = value
	passBox.Text = ""
	if value then fillList() end
end

unlock.Activated:Connect(function()
	local typed = passBox.Text
	if not passcode then
		if #typed < 4 then
			message.Text = "Use at least 4 characters"
			return
		end
		passcode = typed
		pcall(function()
			if isfolder and makefolder and not isfolder(FOLDER) then makefolder(FOLDER) end
			writefile(PASS_FILE, typed)
		end)
	elseif typed ~= passcode then
		passBox.Text = ""
		message.Text = "Wrong passcode"
		return
	end
	message.Text = "Enter your passcode"
	setUnlocked(true)
end)
lockButton.Activated:Connect(function() setUnlocked(false) end)

local connections = {
	Players.PlayerAdded:Connect(function()
		if teleportPage.Visible then fillList() end
	end),
	Players.PlayerRemoving:Connect(function()
		task.defer(function()
			if teleportPage.Visible then fillList() end
		end)
	end),
}

-- drag with mouse or finger
local dragInput, dragStart, startPos
main.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		dragInput, dragStart, startPos = input, input.Position, main.Position
	end
end)
table.insert(connections, UserInputService.InputChanged:Connect(function(input)
	if not dragInput then return end
	local isMouse = dragInput.UserInputType == Enum.UserInputType.MouseButton1
		and input.UserInputType == Enum.UserInputType.MouseMovement
	if input == dragInput or isMouse then
		local delta = input.Position - dragStart
		main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X,
			startPos.Y.Scale, startPos.Y.Offset + delta.Y)
	end
end))
table.insert(connections, UserInputService.InputEnded:Connect(function(input)
	if dragInput and (input == dragInput or input.UserInputType == dragInput.UserInputType) then
		dragInput = nil
	end
end))

close.Activated:Connect(function()
	for _, connection in ipairs(connections) do connection:Disconnect() end
	gui:Destroy()
end)
