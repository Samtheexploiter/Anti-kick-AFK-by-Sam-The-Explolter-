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

-- title bar
local title = label(main, 8, 0, 430, 32, "Anti Kick AFK by Sam The Exploiter", 20, BLUE)
title.TextXAlignment = Enum.TextXAlignment.Center
title.TextYAlignment = Enum.TextYAlignment.Center
local plus = button(main, 445, 0, 36, 32, "+", 20)
local minus = button(main, 492, 0, 36, 32, "-", 20)
local close = button(main, 540, 0, 36, 32, "x", 20)
glow(main, 233, 31, 200)
glow(main, 153, 129, 200)

-- middle section
local timerText = label(main, 16, 42, 558, 50, "00:00:00", 46, WHITE)
timerText.TextXAlignment = Enum.TextXAlignment.Center
local bigStatus = label(main, 16, 98, 558, 24, "ANTI KICK OFF", 20, WHITE)
bigStatus.TextXAlignment = Enum.TextXAlignment.Center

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

local function refresh()
	local clock = string.format("%02d:%02d:%02d",
		math.floor(elapsed / 3600), math.floor(elapsed / 60) % 60, elapsed % 60)
	local state = running and "ON" or "OFF"
	timerText.Text = clock
	statText.Text = string.format("Time AFK: %s\nIdle resets: %d\nAnti-Kick: %s\nAuto-Rejoin: %s",
		clock, resets, state, state)
	bigStatus.Text = "ANTI KICK " .. state
	bigStatus.TextColor3 = running and BLUE or WHITE
	toggleBtn.Text = "20 Min Anti Kick: " .. state
	toggleBtn.TextColor3 = running and BLUE or WHITE
end

toggleBtn.Activated:Connect(function()
	running = not running
	if running then
		elapsed, resets = 0, 0
		log("Anti kick ON")
		if chatOnToggle then task.spawn(sendChat, CHAT_MESSAGE) end
	else
		rejoining = false
		log("Anti kick OFF")
	end
	refresh()
end)

-- 1. Anti-AFK
table.insert(connections, LocalPlayer.Idled:Connect(function()
	if not running then return end
	local ok, err = pcall(function()
		VirtualUser:CaptureController()
		VirtualUser:ClickButton2(Vector2.new(0, 0))
	end)
	if ok then
		resets = resets + 1
		log("Idle timer reset")
	else
		log("VirtualUser blocked")
		warn(err)
	end
	refresh()
end))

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

---------------- Window controls ----------------
-- popup (a TextButton so clicks don't pass through to the buttons)
local popup = make("TextButton", {Position = UDim2.fromOffset(145, 80), Size = UDim2.fromOffset(300, 250),
	BackgroundColor3 = BLACK, BorderSizePixel = 0, Text = "", AutoButtonColor = false,
	Visible = false, ZIndex = 10}, main)
make("UIStroke", {Color = BLUE, Thickness = 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border}, popup)

local creditsTab = button(popup, 0, 0, 88, 34, "Credits", 18)
local socialsTab = button(popup, 88, 0, 88, 34, "Socials", 18)
local settingsTab = button(popup, 176, 0, 88, 34, "Settings", 18)
local popupClose = button(popup, 264, 0, 36, 34, "x", 18)
local underline = make("Frame", {Size = UDim2.fromOffset(88, 2), BackgroundColor3 = BLUE,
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

local tabs = {
	{creditsTab, creditsPage},
	{socialsTab, socialsPage},
	{settingsTab, settingsPage},
}
local function showTab(index)
	for i, tab in ipairs(tabs) do
		tab[1].TextColor3 = i == index and BLUE or WHITE
		tab[2].Visible = i == index
	end
	underline.Position = UDim2.fromOffset((index - 1) * 88, 34)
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
	running = false
	for _, connection in ipairs(connections) do connection:Disconnect() end
	gui:Destroy()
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
	main.Visible = not main.Visible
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

-- AFK timer
task.spawn(function()
	while gui.Parent do
		task.wait(1)
		if running and gui.Parent then
			elapsed = elapsed + 1
			refresh()
		end
	end
end)

refresh()
log("Ready. Turn it on")
