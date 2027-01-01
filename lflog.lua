if not game:IsLoaded() then
	game.Loaded:Wait()
end

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local player = Players.LocalPlayer
while not player do
	task.wait(0.2)
	player = Players.LocalPlayer
end

-- ===== ตั้งค่า: ใส่ชื่อ style ที่ต้องการ (พิมพ์เล็ก/ใหญ่ได้) =====
local TARGET_STYLES = {
	"Ikasama", "Kijo", "Kisuki", "Sanju", "Akuto", "Encho", "Feiko", "Hidari", "Jinko", "Kazana", "Ronin", "Hakka", "Akari", "Mamori",
	"Koruto", "Yogan", "Timeskip Okazu", "Timeskip Kyamo", "Timeskip Hinto", "Taichou", "Roketto", "Riku", "Shiro", "Kumo", "Okuro", "Mikage"
}

-- ===== ฟังก์ชันร่วม =====
local function clean(text)
	text = tostring(text):gsub("<[^>]+>", ""):gsub("[|;]", "")
	return text:match("^%s*(.-)%s*$")
end

local function getStyle()
	local char = player.Character or workspace:FindFirstChild(player.Name)
	local jersey = char and char:FindFirstChild("JerseyBack")
	local label = jersey and jersey:FindFirstChild("StyleName", true)
	if label and label:IsA("TextLabel") then
		local text = clean(label.Text)
		return text:sub(1, 1):upper() .. text:sub(2):lower()
	end
	return ""
end

local function getLevel()
	local char = workspace:FindFirstChild(player.Name)
	local label = char
		and char:FindFirstChild("Nametag")
		and char.Nametag:FindFirstChild("Container")
		and char.Nametag.Container:FindFirstChild("PlayerLvl")
	if label and label:IsA("TextLabel") then
		return tonumber(label.Text:match("%d+")) or 0
	end
	return 0
end

local function getLuckySpins()
	local char = workspace:FindFirstChild(player.Name)
	for _, src in ipairs({ char, player }) do
		if src then
			for name, value in pairs(src:GetAttributes()) do
				local n = name:lower()
				if n:find("luckyspin") or n:find("lucky_spin") then
					local num = tonumber(value)
					if num then return num end
				end
			end
		end
	end

	for _, child in ipairs(player:GetChildren()) do
		if child:IsA("Folder") or child:IsA("Configuration") or child.Name:lower():find("data") or child.Name == "leaderstats" then
			for _, val in ipairs(child:GetChildren()) do
				if val:IsA("ValueBase") and val.Name:lower():find("lucky") then
					local num = tonumber(val.Value)
					if num then return num end
				end
			end
		end
	end

	local playerGui = player:FindFirstChild("PlayerGui")
	local interface = playerGui and playerGui:FindFirstChild("Interface", true)
	local lobby = interface and interface:FindFirstChild("Lobby", true)
	local styles = lobby and lobby:FindFirstChild("Styles", true)
	local bottom = styles and styles:FindFirstChild("BottomPanel", true)
	local luckyList = bottom and bottom:FindFirstChild("LuckyList", true)

	if luckyList then
		for _, gui in ipairs(luckyList:GetDescendants()) do
			if (gui:IsA("TextLabel") or gui:IsA("TextBox")) and gui.Text ~= "" then
				local num = tonumber(gui.Text:match("%d+"))
				if num and not gui.Name:lower():find("price") then
					return num
				end
			end
		end
	end

	return nil -- อ่านไม่เจอ (ไม่ใช่ 0)
end

-- ==================== Style Slot ====================
local slots = { "N/A", "N/A" }
local activeSlot = 1

local function invoke(service, name, ...)
	local args = { ... }
	local ok, result = pcall(function()
		local remote = ReplicatedStorage.Packages._Index["sleitnick_knit@1.7.0"]
			.knit.Services[service].RF[name]
		return remote:InvokeServer(table.unpack(args))
	end)
	if not ok then
		warn("[Remote]", name, "->", tostring(result))
	end
	return ok, result
end

-- ดักว่ามีการเลือก slot ไหน (จากสคริปต์สุ่มหรือกดเอง)
local hooked = false

local function hookSlot()
	if not (hookmetamethod and getnamecallmethod) then
		warn("[Slot] Executor ไม่รองรับ hookmetamethod จะเดา slot จากชื่อแทน")
		return
	end

	local services = ReplicatedStorage.Packages._Index["sleitnick_knit@1.7.0"].knit.Services
	local selectRemote = services.StyleService.RF.SelectSlot
	local rollRemote = services.StyleService.RF.Roll
	local wrap = newcclosure or function(f) return f end

	local old
	old = hookmetamethod(game, "__namecall", wrap(function(self, ...)
		if getnamecallmethod() == "InvokeServer" and (self == selectRemote or self == rollRemote) then
			if self == selectRemote then
				local slot = ...
				if slot == 1 or slot == 2 then
					activeSlot = slot
				end
			end
			-- ให้ jersey อัปเดตตามหลังเลือกช่องหรือสุ่ม
			task.delay(1.5, invoke, "JerseyService", "RequestJerseyUpdate")
		end
		return old(self, ...)
	end))
	hooked = true
end

local function selectAndRead(slot)
	activeSlot = slot
	local ok, result = invoke("StyleService", "SelectSlot", slot)
	print("[Slot] เลือกช่อง", slot, "->", tostring(result))
	task.wait(1.5)
	invoke("JerseyService", "RequestJerseyUpdate")
	task.wait(1.5)
	return ok and getStyle() or ""
end

local function scanSlots()
	local startStyle = getStyle()

	for slot = 1, 2 do
		local style = selectAndRead(slot)
		if style ~= "" then slots[slot] = style end
	end

	-- กลับไปช่องที่ใส่อยู่ตอนแรก
	if startStyle == slots[2] and startStyle ~= slots[1] then
		activeSlot = 2
	else
		activeSlot = 1
		selectAndRead(1)
	end
end

-- ==================== ส่ง log (LF-Rejoin) ====================
local lastLevel = 0
local lastLuckySpins = nil

local function sendLog()
	local luckySpins = getLuckySpins()
	if luckySpins ~= nil then lastLuckySpins = luckySpins end

	local luckyText = lastLuckySpins ~= nil and tostring(lastLuckySpins) or "N/A"
	local msg = "🌲Level : " .. lastLevel
		.. " ┇ ⚔️StyleSlot1 : " .. slots[1]
		.. " ┇ ⚔️StyleSlot2 : " .. slots[2]
		.. " ┇ 🍀Lucky Spins : " .. luckyText

	local sheetData = {
		Level = lastLevel,
		StyleSlot1 = slots[1],
		StyleSlot2 = slots[2],
		LuckySpins = lastLuckySpins,
	}

	-- ok = เรียกฟังก์ชันได้ไม่ error, sent/reason = ค่าที่ SetNote ตอบกลับ
	local ok, sent, reason = pcall(function()
		return getgenv().LFRejoin.SetNote(msg, sheetData)
	end)
	if ok and sent then
		print("[Log] ส่งแล้ว:", msg)
	else
		warn("[Log] ส่ง log ไม่สำเร็จ:", ok and reason or sent)
	end
	return ok and sent == true
end

-- ==================== เช็ก style และส่ง DONE ====================
local doneSent = false
local lastDoneTry = -math.huge

local function isTarget(style)
	for _, name in ipairs(TARGET_STYLES) do
		if clean(name):lower() == style:lower() then
			return true
		end
	end
	return false
end

local function hasBothTargets()
	return isTarget(slots[1]) and isTarget(slots[2])
end

local function tryDone()
	if doneSent or not hasBothTargets() or os.clock() - lastDoneTry < 10 then
		return
	end
	lastDoneTry = os.clock()

	_G.StyleDone = true -- บอกสคริปต์สุ่มให้หยุด
	_G.SlotScanDone = false

	-- 1) สลับไปอ่าน style จริงใหม่ทั้งสองช่อง (ต้องอ่านได้ครบ)
	local verified = true
	for slot = 1, 2 do
		local style = selectAndRead(slot)
		if style ~= "" then
			slots[slot] = style
		else
			verified = false
		end
	end
	_G.SlotScanDone = true

	-- 2) ส่ง log ก่อนทุกครั้ง
	lastLevel = getLevel() > 0 and getLevel() or lastLevel
	local logged = sendLog()

	if not hasBothTargets() then
		_G.StyleDone = false
		warn("[Done] เช็กซ้ำแล้ว style ยังไม่ครบ")
		return
	end
	if not (verified and logged) then
		warn("[Done] อ่าน style หรือส่ง log ไม่สำเร็จ จะลองใหม่")
		return
	end

	-- 3) ส่ง DONE
	local note = "✅ DONE ┇ Level : " .. lastLevel
		.. " ┇ Slot1 : " .. slots[1]
		.. " ┇ Slot2 : " .. slots[2]
	local ok, sent, reason = pcall(function()
		return getgenv().LFRejoin.SetDone(note)
	end)
	if ok and sent then
		doneSent = true
		print("[Done] แจ้ง DONE สำเร็จ:", note)
	else
		warn("[Done] แจ้ง DONE ไม่สำเร็จ:", ok and reason or sent)
	end
end

-- ==================== เริ่มทำงาน ====================
while not getgenv().LFRejoin do
	warn("[Log] รอ getgenv().LFRejoin (เช็กว่ามี lf_sync ใน autoexec)")
	task.wait(5)
end

while getLevel() == 0 or getStyle() == "" do
	task.wait(1)
end

local hookOk, hookErr = pcall(hookSlot)
if not hookOk then
	warn("[Slot] ดักไม่สำเร็จ:", hookErr)
end

_G.StyleDone = false
_G.SlotScanDone = false
scanSlots()
_G.SlotScanDone = true -- สคริปต์สุ่มรอค่านี้ก่อนเริ่มได้
lastLevel = getLevel()
local lastStyle = getStyle()
sendLog()
tryDone()
lastStyle = getStyle()
local lastSent = os.clock()

-- สั่งอัปเดต jersey ทุก 3 วินาที เพื่อให้ชื่อหลังเสื้อตรงกับ style ล่าสุด
task.spawn(function()
	while true do
		task.wait(3)
		invoke("JerseyService", "RequestJerseyUpdate")
	end
end)

while true do
	task.wait(0.5)
	local ok, err = pcall(function()
		local level = getLevel()
		local style = getStyle()
		local changed = false

		if level > 0 and level ~= lastLevel then
			lastLevel = level
			changed = true
		end

		if style ~= "" and style ~= lastStyle then
			print("[Jersey]", lastStyle, "->", style, "| ช่อง", activeSlot)
			local other = 3 - activeSlot
			if not hooked and style == slots[other] then
				activeSlot = other -- กรณีดักไม่ได้: เดาว่าสลับช่อง
			else
				slots[activeSlot] = style
			end
			lastStyle = style
			changed = true
		end

		-- ส่งเมื่อมีการเปลี่ยนแปลง หรือครบ 30 วินาทีจากการส่งครั้งล่าสุด
		if not doneSent and (changed or os.clock() - lastSent >= 30) then
			sendLog()
			lastSent = os.clock()
		end

		if not doneSent and hasBothTargets() then
			tryDone()
			lastStyle = getStyle() -- กันนับการสลับช่องตอนเช็กเป็นการเปลี่ยน style
		end
	end)
	if not ok then
		warn("[Log] error:", err)
		task.wait(3)
	end
end
