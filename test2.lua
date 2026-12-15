local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local PURPLE = Color3.fromRGB(160, 32, 240)
local PURPLE_SEQ = ColorSequence.new(PURPLE)

local MY_MOVE_WINDOW = 0.65
local myMoveUntil = 0
local touched = setmetatable({}, { __mode = "k" })

local function referencesMe(val: any, visited: { [any]: boolean }): boolean
	if val == nil then
		return false
	end

	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")

	if val == player or (char and val == char) or (hum and val == hum) then
		return true
	end

	if typeof(val) == "string" then
		local low = string.lower(val)
		if low == string.lower(player.Name) or (player.DisplayName ~= "" and low == string.lower(player.DisplayName)) then
			return true
		end
	elseif typeof(val) == "Instance" then
		if char and (val == char or val:IsDescendantOf(char)) then
			return true
		end
	elseif typeof(val) == "table" then
		if visited[val] then
			return false
		end
		visited[val] = true

		for k, v in pairs(val) do
			if referencesMe(k, visited) or referencesMe(v, visited) then
				return true
			end
		end
	end

	return false
end

local function hookPacketRemote(remote: RemoteEvent)
	remote.OnClientEvent:Connect(function(...: any)
		local n = select("#", ...)
		for i = 1, n do
			if referencesMe(select(i, ...), {}) then
				myMoveUntil = os.clock() + MY_MOVE_WINDOW
				break
			end
		end
	end)
end

local packetEvent = ReplicatedStorage:FindFirstChild("ModuleRework")
	and ReplicatedStorage.ModuleRework:FindFirstChild("Packet")
	and ReplicatedStorage.ModuleRework.Packet:FindFirstChild("RemoteEvent")

if packetEvent and packetEvent:IsA("RemoteEvent") then
	hookPacketRemote(packetEvent)
else
	warn("Packet RemoteEvent not found yet; hooking any matching RemoteEvent when added...")
	ReplicatedStorage.DescendantAdded:Connect(function(desc)
		if desc:IsA("RemoteEvent") and desc.Name == "RemoteEvent" and desc.Parent and desc.Parent.Name == "Packet" then
			hookPacketRemote(desc)
		end
	end)
end

local function colorize(inst: Instance)
	if touched[inst] then
		return
	end

	if inst:IsA("BasePart") then
		inst.Color = PURPLE
		touched[inst] = true
	elseif inst:IsA("ParticleEmitter") or inst:IsA("Beam") or inst:IsA("Trail") then
		inst.Color = PURPLE_SEQ
		touched[inst] = true
	elseif inst:IsA("Decal") or inst:IsA("Texture") then
		inst.Color3 = PURPLE
		touched[inst] = true
	elseif inst:IsA("ImageLabel") or inst:IsA("ImageButton") then
		inst.ImageColor3 = PURPLE
		touched[inst] = true
	end
end

local function onDebrisChild(child: Instance)
	if os.clock() > myMoveUntil then
		return
	end

	colorize(child)
	for _, desc in ipairs(child:GetDescendants()) do
		colorize(desc)
	end
	child.DescendantAdded:Connect(colorize)
end

local function watchDebris(debris: Instance)
	for _, child in ipairs(debris:GetChildren()) do
		onDebrisChild(child)
	end
	debris.ChildAdded:Connect(onDebrisChild)
end

local existingDebris = Workspace:FindFirstChild("Debris")
if existingDebris then
	watchDebris(existingDebris)
end

Workspace.ChildAdded:Connect(function(child)
	if child.Name == "Debris" then
		watchDebris(child)
	end
end)
