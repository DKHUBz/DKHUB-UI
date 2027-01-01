-- ============================================================
-- DKHUB ManhwaPixel Auto Farm -- Full System (DKHUB UI) v1.1
-- Repo UI  : https://github.com/DKHUBz/DKHUB-UI  (DKHUB_UI.lua)
-- Repo เกม  : https://github.com/DKHUBz/DKHUB-ManhwaPixelLegan
--
-- วิธีรัน (วางใน executor ฝั่ง client แล้ว execute):
--   loadstring(game:HttpGet("https://raw.githubusercontent.com/DKHUBz/DKHUB-UI/main/AutoFarm.lua"))()
--   ถ้า GitHub raw โหลดไม่ได้ใน executor บางตัว ให้ใช้ CDN สำรอง:
--   loadstring(game:HttpGet("https://cdn.jsdelivr.net/gh/DKHUBz/DKHUB-UI@main/AutoFarm.lua"))()
--
-- วิธีใช้:
--   * หน้าต่าง DKHUB เปิด/ย่อ/ขยาย/ปิดได้จากปุ่มมุมขวาบนของหน้าต่าง
--     (ย่อแล้วกดไอคอน DK ที่ลากได้เพื่อเปิดกลับ)
--   * แท็บ Auto Farm : ตั้งโหมดฟาร์มแล้วกด START FARM
--   * แท็บ Automation: เปิด/ปิด Auto Battle, Story Auto, ตัวกรอง Gear อัตโนมัติ ฯลฯ
--   * แท็บ Setting   : Anti-AFK, สี UI, Export/Import config (รวมค่าฟาร์ม)
--
-- หลักการทำงาน (ใช้ระบบเดิมของเกม ไม่สร้างของปลอม):
--   * เริ่มด่านด้วย client:StartBattle({mode="story", stage=..., diff=...})
--     / {mode="dungeon", diff=...} / {mode="arena"} / {mode="world"}
--   * เกมจะเล่นต่อเองผ่าน AutoRoute + QueueAdvance ใน GameClient
--     เมื่อเปิด AUTO BATTLE (settings.auto) และ Story Auto (settings.storyAuto)
--   * ตัวสคริปต์นี้เป็น "ตัวคุมรอบ" ฝั่ง client: นับรอบ, เช็กแพ้/ชนะ,
--     หยุดเมื่อครบรอบ / แพ้ตามที่ตั้ง / ด่านถูกล็อก แล้วกด STOP ให้อัตโนมัติ
--   * ของรางวัลและการผ่านด่านตัดสินที่ server ทั้งหมด
-- ============================================================

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local HttpService = game:GetService("HttpService")
local VirtualUser = game:GetService("VirtualUser")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local player = Players.LocalPlayer
while not player do
	task.wait(0.25)
	player = Players.LocalPlayer
end
print("[DKAutoFarm] loading UI...")
local PlayerGui = player:WaitForChild("PlayerGui")

-- กันรันซ้ำ: ถ้าเคยรันแล้ว ให้ลบหน้าต่างเดิมก่อน
local oldGui = PlayerGui:FindFirstChild("DKHUB")
if oldGui then
	oldGui:Destroy()
end

---------------------------------------------------------------- ธีม (ชุดเดียวกับ DKHUB_UI.lua)
local T = {
	bg     = Color3.fromRGB(20, 20, 24),
	side   = Color3.fromRGB(26, 26, 31),
	row    = Color3.fromRGB(38, 38, 46),
	rowHov = Color3.fromRGB(48, 48, 58),
	white  = Color3.fromRGB(255, 255, 255),
	text   = Color3.fromRGB(240, 240, 245),
	sub    = Color3.fromRGB(145, 145, 158),
	on     = Color3.fromRGB(46, 204, 90),
	off    = Color3.fromRGB(70, 70, 82),
	badge  = Color3.fromRGB(60, 120, 255),
	font   = Enum.Font.SourceSansBold,
}

local LOGO_ID = "rbxassetid://86790107799884"
local LOGO_RECT_OFFSET = Vector2.new(150, 140)
local LOGO_RECT_SIZE = Vector2.new(660, 660)
local DISCORD_LINK = "https://discord.gg/nScc6x4yqQ"

local UPDATES = {
	{ title = "v1.0 Auto Farm Full", text = "• หน้าต่างเปิด/ย่อ/ขยาย/ปิดได้ (ไอคอน DK ลากเปิดกลับ)\n• แท็บ Auto Farm: Story / Dungeon / Arena / World Boss\n• ตั้งรอบสูงสุด, หยุดเมื่อแพ้, ดีเลย์ระหว่างรอบ\n• เช็กด่านถูกล็อกด้วย StoryAllowed ของเกม" },
	{ title = "v0.3", text = "• สคริปต์เดียวรองรับหลายเกม (ตรวจจับอัตโนมัติ)\n• เพิ่มหมวด Main / Automation / Webhook / Setting\n• เพิ่ม Anti-AFK, ปรับสี UI, Export/Import config" },
}

local ANNOUNCEMENTS = {
	{ title = "ยินดีต้อนรับ", text = "ขอบคุณที่ใช้ DKHUB Studio" },
	{ title = "วิธีใช้ Auto Farm", text = "เลือกโหมด > กด START FARM\nหยุดได้ทุกเมื่อด้วยปุ่ม STOP FARM หรือปิด toggle Auto Farm" },
	{ title = "ติดตามข่าวสาร", text = "ประกาศอัปเดตและกิจกรรมใหม่ ๆ จะแจ้งใน Discord" },
}

---------------------------------------------------------------- สถานะ / ตัวแปรกลาง
local Settings = {
	antiafk = false,
	accent = { 255, 255, 255 },
	-- ค่า Auto Farm (ถูก Export/Import ไปกับ config ด้วย)
	farmMode = "Story",
	farmStoryMode = "Repeat",
	farmMaxRuns = 0,
	farmStopOnLose = true,
	farmDelay = 2,
	autoBattle = false,
	storyAuto = "Repeat",
	autoSalvage = false,
}
local Controls = {}
local notify

local accentGrads, accentSolids, swatchMarks = {}, {}, {}

---------------------------------------------------------------- ตัวช่วยสร้าง UI
local function new(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do o[k] = v end
	if parent then o.Parent = parent end
	return o
end
local function round(o, r) return new("UICorner", { CornerRadius = UDim.new(0, r) }, o) end
local function label(props, parent)
	local base = {
		BackgroundTransparency = 1,
		TextColor3 = T.text,
		Font = T.font,
		TextSize = 16,
		Text = "",
	}
	for k, v in pairs(props) do base[k] = v end
	return new("TextLabel", base, parent)
end
local function tween(o, t, props, style, dir)
	local tw = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end
local function hover(o, prop, normal, over)
	o.MouseEnter:Connect(function() tween(o, 0.12, { [prop] = over }) end)
	o.MouseLeave:Connect(function() tween(o, 0.12, { [prop] = normal }) end)
end
local function applyLogo(parent, radius)
	if not LOGO_ID or LOGO_ID == "" then return false end
	local img = new("ImageLabel", {
		Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1,
		Image = LOGO_ID, ImageRectOffset = LOGO_RECT_OFFSET, ImageRectSize = LOGO_RECT_SIZE,
		ScaleType = Enum.ScaleType.Crop,
	}, parent)
	round(img, radius or 8)
	return true
end
local function makeDraggable(handle, target, onClick)
	local dragging, dragStart, startPos, moved = false, nil, nil, false
	handle.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			moved = false
			dragStart = input.Position
			startPos = target.Position
			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then dragging = false end
			end)
		end
	end)
	handle.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			local delta = input.Position - dragStart
			if delta.Magnitude > 4 then moved = true end
			target.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
		end
	end)
	if onClick then
		handle.MouseButton1Click:Connect(function()
			if not moved then onClick() end
		end)
	end
end
local function accentSeq(c)
	local darker = Color3.new(math.max(c.R - 0.25, 0), math.max(c.G - 0.25, 0), math.max(c.B - 0.25, 0))
	return ColorSequence.new({ ColorSequenceKeypoint.new(0, c), ColorSequenceKeypoint.new(1, darker) })
end
local function trackGrad(g) table.insert(accentGrads, g) return g end
local function trackSolid(o, prop) table.insert(accentSolids, { o, prop }) return o end
local function applyAccent(c)
	Settings.accent = { math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5) }
	for _, g in ipairs(accentGrads) do
		pcall(function() g.Color = accentSeq(c) end)
	end
	for _, pair in ipairs(accentSolids) do
		pcall(function() pair[1][pair[2]] = c end)
	end
	for _, m in ipairs(swatchMarks) do
		local s = m.color
		local same = math.floor(s.R * 255 + 0.5) == Settings.accent[1] and math.floor(s.G * 255 + 0.5) == Settings.accent[2] and math.floor(s.B * 255 + 0.5) == Settings.accent[3]
		tween(m.stroke, 0.15, { Transparency = same and 0 or 1 })
	end
end

---------------------------------------------------------------- Anti-AFK / Clipboard / Config
local afkConn
local function setAntiAFK(on)
	Settings.antiafk = on
	if on and not afkConn then
		afkConn = player.Idled:Connect(function()
			VirtualUser:CaptureController()
			VirtualUser:ClickButton2(Vector2.new())
		end)
		notify("เปิด Anti-AFK แล้ว")
	elseif not on and afkConn then
		afkConn:Disconnect()
		afkConn = nil
		notify("ปิด Anti-AFK แล้ว")
	end
end
local function copyText(txt)
	local ok = pcall(function() setclipboard(txt) end)
	notify(ok and "คัดลอกแล้ว" or "แตะค้างที่ช่องข้อความเพื่อคัดลอก")
end
local function exportConfig()
	local box = Controls.config
	if not box then return end
	box.Text = HttpService:JSONEncode(Settings)
	notify("สร้าง config แล้ว – คัดลอกไปเก็บได้")
end
local function importConfig()
	local box = Controls.config
	if not box then return end
	local ok, data = pcall(function() return HttpService:JSONDecode(box.Text) end)
	if not ok or type(data) ~= "table" then notify("config ไม่ถูกต้อง") return end
	local a = data.accent
	if type(a) == "table" and type(a[1]) == "number" and type(a[2]) == "number" and type(a[3]) == "number" then
		applyAccent(Color3.fromRGB(math.clamp(a[1], 0, 255), math.clamp(a[2], 0, 255), math.clamp(a[3], 0, 255)))
	end
	if data.antiafk ~= nil and Controls.antiafk then Controls.antiafk.set(data.antiafk == true) end
	-- ค่าฟาร์ม: อัปเดตตัวแปรภายใน (toggle ในหน้า Automation อัปเดตตามค่าที่ import)
	for _, key in ipairs({ "farmMode", "farmStoryMode", "farmMaxRuns", "farmStopOnLose", "farmDelay", "autoBattle", "storyAuto", "autoSalvage" }) do
		if data[key] ~= nil then Settings[key] = data[key] end
	end
	if Controls.farmEnabled and data.farmEnabled ~= nil then Controls.farmEnabled.set(data.farmEnabled == true) end
	notify("โหลด config แล้ว")
end

---------------------------------------------------------------- โมดูลเกม (ต่อเข้ากับระบบเดิมของ ManhwaPixel)
-- v1.1: โหลดโมดูลเกมแบบ lazy ตอนกด START เท่านั้น
-- เวอร์ชันก่อนรอโฟลเดอร์เกม 30 วิ + require GameClient ก่อนสร้าง UI
-- ทำให้หน้าต่างไม่ขึ้นถ้าเกมโหลดยังไม่เสร็จ
local GameData = nil
local GameClient = nil
local gameModulesLoaded = false
local function loadGameModules()
	if gameModulesLoaded then
		return GameData, GameClient
	end
	gameModulesLoaded = true
	local folder = ReplicatedStorage:FindFirstChild("ManhwaPixel")
	if not folder then
		return nil, nil
	end
	local function req(name)
		local inst = folder:FindFirstChild(name)
		if not inst then return nil end
		local ok, mod = pcall(require, inst)
		if not ok then
			warn("[DKAutoFarm] require " .. name .. " failed: " .. tostring(mod))
			return nil
		end
		return mod
	end
	GameData = req("GameData")
	GameClient = req("GameClient")
	return GameData, GameClient
end

local function getEnv()
	if getgenv then return getgenv() end
	return _G
end
local function findRunningClient()
	local env = getEnv()
	if type(env) == "table" and type(env._DKAutoHub) == "table" then return env._DKAutoHub end
	if type(_G._DKAutoHub) == "table" then return _G._DKAutoHub end
	if shared and type(shared._DKAutoHub) == "table" then return shared._DKAutoHub end
	loadGameModules()
	if getgc and type(GameClient) == "table" then
		local ok, gc = pcall(getgc, true)
		if ok and type(gc) == "table" then
			local fallback = nil
			for gi, value in ipairs(gc) do
				if gi > 30000 then break end
				if type(value) == "table" then
					local okMt, mt = pcall(getmetatable, value)
					if okMt and mt == GameClient then
						if value.p and value.gui then return value end
						if value.gui then fallback = value end
					end
				end
			end
			if fallback then return fallback end
		end
	end
	return nil
end

local Farm = {
	running = false,
	runs = 0,
	wins = 0,
	losses = 0,
	startedAt = 0,
	lastBattleId = nil,
	generation = 0,
}
local statusText = "สถานะ: พร้อมใช้งาน"

local function dkNotify(msg)
	if notify then notify(msg) end
	print("[DKAutoFarm] " .. tostring(msg))
end

local function getClient()
	loadGameModules()
	local client = findRunningClient()
	if client then return client end
	if type(GameClient) == "table" and type(GameClient.Start) == "function" then
		local ok, res = pcall(function()
			return GameClient.Start(PlayerGui)
		end)
		if ok then
			local env = getEnv()
			if type(env) == "table" then env._DKAutoHub = res end
			_G._DKAutoHub = res
			if shared then shared._DKAutoHub = res end
			return res
		end
		warn("[DKAutoFarm] GameClient.Start failed: " .. tostring(res))
	end
	return nil
end

local function setGameSetting(client, key, value)
	if not client or type(client.Request) ~= "function" then return false end
	local ok, err = pcall(function()
		client:Request("Setting", { key = key, value = value })
	end)
	if not ok then
		warn("[DKAutoFarm] set setting " .. tostring(key) .. " failed: " .. tostring(err))
		return false
	end
	-- อัปเดตค่าที่ client ถือไว้ทันที (server จะยืนยันค่าจริงอีกชั้น)
	if client.p and type(client.p.settings) == "table" then
		client.p.settings[key] = value
	end
	return true
end

local function currentStoryStage(client)
	if client and type(client.storySelectedStage) == "number" then
		return client.storySelectedStage
	end
	if client and client.p and type(client.p.story) == "table" then
		-- หาด่านล่าสุดที่เคลียร์แล้วในความยากปัจจุบัน แล้วใช้ด่านถัดไป/ด่านนั้น
		local diff = 1
		for _, key in pairs(client.p.story) do
			local d = tonumber(tostring(key):match("^(%d+):"))
			if d and d > diff then diff = d end
		end
		local highest = 0
		for key in pairs(client.p.story) do
			local d, s = tostring(key):match("^(%d+):(%d+)$")
			if tonumber(d) == diff and tonumber(s) and tonumber(s) > highest then
				highest = tonumber(s)
			end
		end
		if highest > 0 then return highest end
	end
	return 1
end

local function storyDiffIndex(client)
	if client and type(client.storySelectedDifficulty) == "number" then
		return client.storySelectedDifficulty
	end
	return 1
end

local function applyFarmSettings(client)
	if not client then return end
	-- เปิด AUTO BATTLE เพื่อให้ QueueAdvance เล่นรอบถัดไปเอง
	setGameSetting(client, "auto", true)
	-- Story: repeat = เล่นด่านเดิมซ้ำ, next = ไปด่านถัดไปหลังชนะ
	local mode = Settings.farmStoryMode == "Next" and "next" or "repeat"
	setGameSetting(client, "storyAuto", mode)
end

local function stopFarm(reason, silent)
	if not Farm.running and silent then return end
	Farm.running = false
	Farm.generation = Farm.generation + 1
	local client = findRunningClient()
	if client then
		if client.autoAdvance then
			client.autoAdvance.finished = true
		end
		setGameSetting(client, "auto", false)
		setGameSetting(client, "storyAuto", "off")
	end
	local elapsed = Farm.startedAt > 0 and math.floor(os.clock() - Farm.startedAt) or 0
	statusText = string.format("สถานะ: หยุดแล้ว (%s) | รอบ %d (ชนะ %d / แพ้ %d) | เวลา %d วิ", tostring(reason or "manual"), Farm.runs, Farm.wins, Farm.losses, elapsed)
	if Controls.farmEnabled then
		Controls.farmEnabled.set(false)
	end
	if Controls.farmStatus then
		Controls.farmStatus.Text = statusText
	end
	dkNotify("หยุดฟาร์ม: " .. tostring(reason or "manual") .. " (รอบ " .. Farm.runs .. ")")
end

local function startFarm()
	local client = getClient()
	if not client then
		dkNotify("ไม่พบ GameClient ของเกม")
		return
	end
	-- รอ profile โหลดเสร็จ
	local waited = 0
	while (not client.p) and waited < 30 do
		task.wait(0.5)
		waited = waited + 0.5
	end
	if not client.p then
		dkNotify("profile ยังโหลดไม่เสร็จ ลองใหม่อีกครั้ง")
		return
	end
	if type(client.StartBattle) ~= "function" then
		dkNotify("GameClient ไม่มี StartBattle")
		return
	end

	local modeName = Settings.farmMode or "Story"
	local payload
	if modeName == "Story" then
		local stage = currentStoryStage(client)
		local diff = storyDiffIndex(client)
		if GameData and type(GameData.StoryAllowed) == "function" and type(GameData.StoryCode) == "function" then
			local allowed, why = GameData.StoryAllowed(client.p, diff, stage)
			if not allowed then
				-- ถ้าด่านที่เลือกถูกล็อก ให้ลองด่านก่อนหน้าที่ปลดแล้ว
				local found = nil
				for s = stage, 1, -1 do
					if GameData.StoryAllowed(client.p, diff, s) then
						found = s
						break
					end
				end
				if not found then
					dkNotify("ด่านถูกล็อก: " .. tostring(why or "StoryAllowed=false"))
					return
				end
				stage = found
				dkNotify("ด่านที่เลือกถูกล็อก ใช้ด่าน " .. GameData.StoryCode(stage) .. " แทน")
			end
		end
		payload = { mode = "story", stage = stage, diff = diff }
	elseif modeName == "Dungeon" then
		payload = { mode = "dungeon", diff = 1 }
	elseif modeName == "Arena" then
		payload = { mode = "arena" }
	elseif modeName == "World Boss" then
		payload = { mode = "world" }
	else
		payload = { mode = "story", stage = currentStoryStage(client), diff = storyDiffIndex(client) }
	end

	Farm.running = true
	Farm.runs = 0
	Farm.wins = 0
	Farm.losses = 0
	Farm.startedAt = os.clock()
	Farm.generation = Farm.generation + 1
	local generation = Farm.generation

	applyFarmSettings(client)
	statusText = string.format("สถานะ: กำลังฟาร์ม %s | รอบ 0/%s", modeName, Settings.farmMaxRuns > 0 and tostring(Settings.farmMaxRuns) or "ไม่จำกัด")
	if Controls.farmStatus then Controls.farmStatus.Text = statusText end

	local ok, err = pcall(function()
		client:StartBattle(payload)
	end)
	if not ok then
		dkNotify("เริ่มแบทเทิลไม่สำเร็จ: " .. tostring(err))
		Farm.running = false
		return
	end
	dkNotify("เริ่มฟาร์ม " .. modeName .. " แล้ว")

	-- ตัวคุมรอบ: เฝ้าผลแบทเทิลของเกม นับรอบ และหยุดตามเงื่อนไข
	task.spawn(function()
		local lastSeenId = nil
		local lastSeenDone = false
		while Farm.running and Farm.generation == generation do
			task.wait(0.5)
			local c = findRunningClient()
			if not c or not c.p then
				-- client ถูกสร้างใหม่ (เช่น Start ซ้ำ) ให้ผูกกับตัวใหม่
				c = client
			end
			local battle = c.b
			local result = c.result
			if battle and result and battle.id ~= lastSeenId and battle.done and result.mode == battle.mode then
				lastSeenId = battle.id
				Farm.runs = Farm.runs + 1
				if result.win then
					Farm.wins = Farm.wins + 1
				else
					Farm.losses = Farm.losses + 1
				end
				local maxRuns = tonumber(Settings.farmMaxRuns) or 0
				statusText = string.format("สถานะ: กำลังฟาร์ม %s | รอบ %d/%s (ชนะ %d / แพ้ %d)", modeName, Farm.runs, maxRuns > 0 and tostring(maxRuns) or "ไม่จำกัด", Farm.wins, Farm.losses)
				if Controls.farmStatus then Controls.farmStatus.Text = statusText end

				if (not result.win) and Settings.farmStopOnLose then
					stopFarm("แพ้ (stop on lose)")
					return
				end
				if maxRuns > 0 and Farm.runs >= maxRuns then
					stopFarm("ครบ " .. maxRuns .. " รอบ")
					return
				end
				local delay = math.clamp(tonumber(Settings.farmDelay) or 0, 0, 30)
				if delay > 0 then
					task.wait(delay)
				end
				-- QueueAdvance ของเกมจะเริ่มรอบถัดไปเองเมื่อ auto เปิดอยู่
				-- ถ้าเกมหยุดต่อรอบเอง (เช่น finished) ให้เริ่มรอบใหม่ด้วย payload ชุดเดิม
				if Farm.running and Farm.generation == generation then
					local adv = c.autoAdvance
					if not adv or adv.finished then
						local ok2, err2 = pcall(function()
							c:StartBattle(payload)
						end)
						if not ok2 then
							warn("[DKAutoFarm] restart battle failed: " .. tostring(err2))
						end
					end
				end
			end
			-- ถ้า autoAdvance ถูก mark finished ทั้งที่เรายังไม่ครบรอบ ให้เริ่มใหม่
			if Farm.running and battle and battle.done and c.autoAdvance and c.autoAdvance.finished and c.autoAdvance.id == battle.id then
				-- รอผลถูกนับในลูปด้านบนก่อน แล้วค่อยเริ่มรอบใหม่ในรอบถัดไป
				task.wait(0.6)
				if Farm.running and Farm.generation == generation then
					local ok3, err3 = pcall(function()
						c:StartBattle(payload)
					end)
					if not ok3 then
						warn("[DKAutoFarm] restart battle (finished) failed: " .. tostring(err3))
					end
				end
			end
		end
	end)
end

---------------------------------------------------------------- โครงสร้างหน้า (ใช้สไตล์ DKHUB_UI)
local function cards(list)
	local out = {}
	for _, c in ipairs(list) do table.insert(out, { type = "info", title = c.title, text = c.text }) end
	return out
end

local GAMES = {}
local function findGame()
	for _, g in ipairs(GAMES) do
		for _, id in ipairs(g.ids) do
			if id == game.GameId or id == game.PlaceId then return g end
		end
	end
	return nil
end
local currentGame = findGame()
local idText = "GameId: " .. game.GameId .. "  |  PlaceId: " .. game.PlaceId
local homeText = currentGame
	and ("ตรวจพบเกม: " .. currentGame.name .. "\n" .. idText)
	or ("เกม ManhwaPixel (ต่อระบบ Auto Farm กับ GameClient ในเกม)\n" .. idText)

local PAGES = {
	{ name = "หน้าหลัก", icon = "🏠", title = "หน้าหลัก", items = {
		{ type = "info", title = "ยินดีต้อนรับสู่ DKHUB", text = homeText },
		{ type = "info", title = "Auto Farm", text = "เปิดแท็บ Auto Farm เลือกโหมดฟาร์มแล้วกด START FARM\nย่อหน้าต่างด้วยปุ่ม – มุมขวาบน แล้วกดไอคอน DK เพื่อเปิดกลับ" },
	} },
	{ name = "Auto Farm", icon = "🌾", title = "Auto Farm", items = {
		{ type = "info", title = "สถานะฟาร์ม", text = statusText },
		{ type = "toggle", id = "farmEnabled", name = "เปิดระบบ Auto Farm", ready = true, callback = function(state)
			Settings.farmEnabled = state
			if state then
				startFarm()
			else
				stopFarm("ปิด toggle", true)
			end
		end },
		{ type = "dropdown", name = "โหมดฟาร์ม", options = { "Story", "Dungeon", "Arena", "World Boss" }, callback = function(value)
			Settings.farmMode = value
		end },
		{ type = "dropdown", name = "Story Auto", options = { "Repeat", "Next", "Off" }, callback = function(value)
			Settings.farmStoryMode = value
			Settings.storyAuto = value
			local client = findRunningClient()
			if client then
				if value == "Off" then
					setGameSetting(client, "storyAuto", "off")
				else
					setGameSetting(client, "storyAuto", value == "Next" and "next" or "repeat")
				end
			end
		end },
		{ type = "dropdown", name = "จำนวนรอบสูงสุด", options = { "ไม่จำกัด", "10 รอบ", "25 รอบ", "50 รอบ", "100 รอบ" }, callback = function(value)
			local map = { ["ไม่จำกัด"] = 0, ["10 รอบ"] = 10, ["25 รอบ"] = 25, ["50 รอบ"] = 50, ["100 รอบ"] = 100 }
			Settings.farmMaxRuns = map[value] or 0
		end },
		{ type = "dropdown", name = "หยุดเมื่อแพ้", options = { "หยุดเมื่อแพ้", "ฟาร์มต่อแม้แพ้" }, callback = function(value)
			Settings.farmStopOnLose = (value == "หยุดเมื่อแพ้")
		end },
		{ type = "dropdown", name = "ดีเลย์ระหว่างรอบ", options = { "0 วิ", "2 วิ", "5 วิ", "10 วิ" }, callback = function(value)
			local map = { ["0 วิ"] = 0, ["2 วิ"] = 2, ["5 วิ"] = 5, ["10 วิ"] = 10 }
			Settings.farmDelay = map[value] or 2
		end },
		{ type = "buttonrow", buttons = {
			{ name = "▶ START FARM", ready = true, callback = function() startFarm() end },
			{ name = "■ STOP FARM", ready = true, callback = function() stopFarm("manual") end },
		} },
		{ type = "button", name = "เปิดหน้า Story ในเกม (เลือกด่านเอง)", ready = true, callback = function()
			local client = getClient()
			if client and type(client.Story) == "function" then
				pcall(function() client:Story(storyDiffIndex(client), math.max(1, math.ceil(currentStoryStage(client) / 5))) end)
			else
				dkNotify("ไม่พบหน้า Story ของเกม")
			end
		end },
		{ type = "button", name = "เปิดหน้า AutoHub เดิมของเกม (MORE)", ready = true, callback = function()
			local client = getClient()
			if client and type(client.AutoHub) == "function" then
				pcall(function() client:AutoHub("Farm") end)
			else
				dkNotify("เกมนี้ยังไม่มี AutoHub – ใช้แท็บ Auto Farm ของ DKHUB แทน")
			end
		end },
	} },
	{ name = "Discord", icon = "💬", title = "Discord", items = {
		{ type = "info", title = "เข้าร่วมชุมชน DKHUB", text = "แจ้งปัญหา ขอฟีเจอร์ และติดตามข่าวสารได้ที่ Discord" },
		{ type = "textbox", id = "discordLink", name = "ลิงก์ Discord", text = DISCORD_LINK, readonly = true },
		{ type = "button", name = "คัดลอกลิงก์", ready = true, callback = function() copyText(DISCORD_LINK) end },
	} },
	{ name = "อัปเดตใหม่", icon = "🔔", title = "อัปเดตใหม่", items = cards(UPDATES) },
	{ name = "ประกาศ", icon = "📢", title = "ประกาศ", items = cards(ANNOUNCEMENTS) },

	{ group = "Features" },
	{ name = "Main", icon = "⭐", title = "Main", items = {
		{ type = "info", title = "DKHUB Main", text = "หน้าต่างนี้เปิด/ย่อ/ขยาย/ปิดได้\n• ปุ่ม – : ย่อเป็นไอคอน DK (ลากได้)\n• ปุ่ม ▢ : ขยายหน้าต่าง\n• ปุ่ม × : ปิดหน้าต่าง (รันสคริปต์ใหม่เพื่อเปิดอีกครั้ง)" },
		{ type = "button", name = "เปิด Auto Farm", ready = true, callback = function() startFarm() end },
		{ type = "button", name = "หยุด Auto Farm", ready = true, callback = function() stopFarm("manual") end },
	} },
	{ name = "Automation", icon = "🤖", title = "Automation", items = {
		{ type = "info", title = "ระบบอัตโนมัติของเกม", text = "ตัวเลือกเหล่านี้ส่งค่าไปที่ setting ของเกมจริง (server ตรวจค่าอีกชั้น)" },
		{ type = "toggle", id = "autoBattle", name = "AUTO BATTLE (เล่นรอบถัดไปเอง)", ready = true, callback = function(state)
			Settings.autoBattle = state
			local client = findRunningClient()
			if client then setGameSetting(client, "auto", state) end
		end },
		{ type = "toggle", id = "autoSalvage", name = "AUTO SALVAGE / แยกชิ้นส่วนอัตโนมัติ", ready = true, callback = function(state)
			Settings.autoSalvage = state
			dkNotify(state and "เปิด Auto Salvage ในตัวควบคุมรอบฟาร์ม (เกมจัดการตาม setting gear)" or "ปิด Auto Salvage")
		end },
		{ type = "toggle", name = "DATA SAVER (ลดอัปเดตแบทเทิล)", ready = true, callback = function(state)
			local client = findRunningClient()
			if client then setGameSetting(client, "dataSaver", state) end
		end },
		{ type = "toggle", name = "AFK RESUME (กลับมาแล้วเล่นต่อ)", ready = true, callback = function(state)
			local client = findRunningClient()
			if client then setGameSetting(client, "afkResume", state) end
		end },
		{ type = "toggle", name = "AFK AUTO REJOIN", ready = true, callback = function(state)
			local client = findRunningClient()
			if client then setGameSetting(client, "afkRejoin", state) end
		end },
		{ type = "toggle", name = "AUTO FIGHT SECRET BOSS", ready = true, callback = function(state)
			local client = findRunningClient()
			if client then setGameSetting(client, "secretAuto", state) end
		end },
		{ type = "dropdown", name = "ความเร็วแบทเทิล (Speed)", options = { "1x", "2x", "3x" }, callback = function(value)
			local client = findRunningClient()
			if client then
				local speed = tonumber(tostring(value):gsub("x", "")) or 1
				setGameSetting(client, "speed", speed)
			end
		end },
	} },
	{ name = "Webhook", icon = "🔗", title = "Webhook (Discord)", items = {
		{ type = "info", title = "ตั้งค่า Webhook", text = "ระบบส่ง Webhook ต้องทำฝั่ง server ของเกมเท่านั้น\nสคริปต์ฝั่ง client นี้ไม่ส่ง secret ออกไปไหน" },
		{ type = "textbox", id = "webhookUrl", name = "Webhook URL", placeholder = "https://discord.com/api/webhooks/..." },
		{ type = "textbox", id = "webhookName", name = "ชื่อที่แสดง", placeholder = "DKHUB" },
		{ type = "buttonrow", buttons = {
			{ name = "บันทึก", ready = true, callback = function() dkNotify("บันทึกค่า Webhook ไว้ใน UI แล้ว (ส่งจริงต้องตั้งฝั่ง server)") end },
			{ name = "ส่งข้อความทดสอบ", ready = true, callback = function() dkNotify("ทดสอบ: Webhook ฝั่ง client ไม่ถูกส่งเพื่อความปลอดภัย") end },
		} },
	} },
}

if currentGame then
	table.insert(PAGES, { group = currentGame.name })
	for _, page in ipairs(currentGame.features) do table.insert(PAGES, page) end
end

table.insert(PAGES, { group = "ระบบ" })
table.insert(PAGES, { name = "Setting", icon = "⚙", title = "Setting", items = {
	{ type = "toggle", id = "antiafk", name = "Anti-AFK (กันหลุดเมื่อไม่ขยับ)", ready = true, callback = function(state) setAntiAFK(state) end },
	{ type = "swatches", name = "สี UI", colors = {
		Color3.fromRGB(255, 255, 255), Color3.fromRGB(235, 40, 50), Color3.fromRGB(60, 140, 255), Color3.fromRGB(46, 204, 90),
		Color3.fromRGB(160, 90, 255), Color3.fromRGB(255, 90, 170), Color3.fromRGB(255, 200, 60),
	} },
	{ type = "textbox", id = "config", name = "Config (คัดลอก/วางเพื่อเก็บค่าตั้ง)", placeholder = "กด Export แล้วคัดลอกข้อความไปเก็บ" },
	{ type = "buttonrow", buttons = {
		{ name = "Export", ready = true, callback = exportConfig },
		{ name = "Import", ready = true, callback = importConfig },
	} },
	{ type = "button", name = "ปิดหน้าต่าง DKHUB", ready = true, callback = function()
		local g = PlayerGui:FindFirstChild("DKHUB")
		if g then g:Destroy() end
	end },
} })

---------------------------------------------------------------- หน้าต่างหลัก (เปิด/ย่อ/ขยาย/ปิด)
local gui = new("ScreenGui", { Name = "DKHUB", ResetOnSpawn = false, IgnoreGuiInset = true }, PlayerGui)
gui.Destroying:Connect(function() setAntiAFK(false) end)

local SIZE_NORMAL, SIZE_BIG = UDim2.fromOffset(540, 330), UDim2.fromOffset(700, 420)

local main = new("Frame", {
	Size = SIZE_NORMAL,
	Position = UDim2.new(0.5, 0, 0.5, 0),
	AnchorPoint = Vector2.new(0.5, 0.5),
	BackgroundColor3 = T.bg,
	ClipsDescendants = true,
}, gui)
round(main, 14)
local mainScale = new("UIScale", { Scale = 0.85 }, main)
local stroke = new("UIStroke", { Color = T.white, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, main)
trackSolid(stroke, "Color")
local glow = new("Frame", {
	Size = UDim2.new(1, 10, 1, 10),
	Position = UDim2.fromOffset(-5, -5),
	BackgroundColor3 = T.white,
	BackgroundTransparency = 0.92,
	ZIndex = -1,
}, main)
round(glow, 16)
trackSolid(glow, "BackgroundColor3")

local title = new("Frame", { Size = UDim2.new(1, 0, 0, 46), BackgroundTransparency = 1 }, main)
local logo = new("Frame", { Size = UDim2.fromOffset(36, 36), Position = UDim2.fromOffset(10, 5), BackgroundColor3 = T.white }, title)
round(logo, 10)
trackSolid(logo, "BackgroundColor3")
if applyLogo(logo, 10) then
	logo.BackgroundTransparency = 1
end
label({ Size = UDim2.fromOffset(90, 36), Position = UDim2.fromOffset(52, 5), Text = "DKHUB", TextXAlignment = Enum.TextXAlignment.Left, TextSize = 20 }, title)
local badge = new("TextLabel", {
	Size = UDim2.fromOffset(92, 20), Position = UDim2.fromOffset(140, 13),
	BackgroundColor3 = T.badge, Text = "AUTO FARM", Font = T.font, TextSize = 12, TextColor3 = T.white,
}, title)
round(badge, 10)

local function winBtn(text, x)
	local b = new("TextButton", {
		Size = UDim2.fromOffset(28, 28), Position = UDim2.new(1, x, 0, 9), BackgroundColor3 = T.white,
		BackgroundTransparency = 1, Text = text, Font = T.font, TextSize = 20, TextColor3 = T.text, AutoButtonColor = false,
	}, title)
	round(b, 8)
	b.MouseEnter:Connect(function() tween(b, 0.12, { BackgroundTransparency = 0.85 }) end)
	b.MouseLeave:Connect(function() tween(b, 0.12, { BackgroundTransparency = 1 }) end)
	return b
end
local btnMin, btnMax, btnClose = winBtn("–", -100), winBtn("▢", -68), winBtn("×", -36)

local body = new("Frame", { Size = UDim2.new(1, 0, 1, -46), Position = UDim2.fromOffset(0, 46), BackgroundTransparency = 1 }, main)
makeDraggable(title, main)

-- ไอคอนตอนย่อ (ลากได้ / กดเพื่อเปิด UI เดิม)
local icon = new("TextButton", {
	Size = UDim2.fromOffset(56, 56), Position = UDim2.fromOffset(20, 20), BackgroundColor3 = T.bg,
	Text = "DK", Font = T.font, TextSize = 22, TextColor3 = T.white, AutoButtonColor = false, Visible = false,
}, gui)
round(icon, 16)
if applyLogo(icon, 16) then
	icon.Text = ""
	icon.BackgroundColor3 = Color3.new(0, 0, 0)
end
local iconScale = new("UIScale", { Scale = 0.01 }, icon)
local iconStroke = new("UIStroke", { Color = T.white, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, icon)
trackGrad(new("UIGradient", { Color = accentSeq(T.white), Rotation = 45 }, iconStroke))
icon.MouseEnter:Connect(function() tween(iconScale, 0.12, { Scale = 1.08 }) end)
icon.MouseLeave:Connect(function() tween(iconScale, 0.12, { Scale = 1 }) end)

local busy = false
local function openUI()
	if busy then return end
	busy = true
	tween(iconScale, 0.15, { Scale = 0.01 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
	task.wait(0.15)
	icon.Visible = false
	mainScale.Scale = 0.85
	main.Visible = true
	tween(mainScale, 0.28, { Scale = 1 }, Enum.EasingStyle.Back)
	task.wait(0.28)
	busy = false
end
local function minimizeUI()
	if busy then return end
	busy = true
	local p, s = main.AbsolutePosition, gui.AbsoluteSize
	icon.Position = UDim2.fromOffset(math.clamp(p.X + 8, 8, s.X - 64), math.clamp(p.Y + 8, 8, s.Y - 64))
	tween(mainScale, 0.2, { Scale = 0.01 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
	task.wait(0.2)
	main.Visible = false
	iconScale.Scale = 0.01
	icon.Visible = true
	tween(iconScale, 0.28, { Scale = 1 }, Enum.EasingStyle.Back)
	task.wait(0.28)
	busy = false
end
makeDraggable(icon, icon, openUI)
btnMin.MouseButton1Click:Connect(minimizeUI)

local big = false
btnMax.MouseButton1Click:Connect(function()
	big = not big
	tween(main, 0.25, { Size = big and SIZE_BIG or SIZE_NORMAL }, Enum.EasingStyle.Quint)
end)
btnClose.MouseButton1Click:Connect(function()
	tween(mainScale, 0.2, { Scale = 0.01 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
	task.wait(0.2)
	gui:Destroy()
end)

---------------------------------------------------------------- แจ้งเตือน (toast)
local toast = new("TextLabel", {
	Size = UDim2.fromOffset(230, 32), Position = UDim2.new(0.5, 0, 1, -8), AnchorPoint = Vector2.new(0.5, 1),
	BackgroundColor3 = Color3.fromRGB(12, 12, 15), TextColor3 = T.text, Font = T.font, TextSize = 16,
	Text = "", BackgroundTransparency = 1, TextTransparency = 1, ZIndex = 10,
}, body)
round(toast, 9)
trackSolid(new("UIStroke", { Color = T.white, Transparency = 0.7, Thickness = 1 }, toast), "Color")
local toastId = 0
notify = function(msg)
	toastId = toastId + 1
	local my = toastId
	toast.Text = msg
	toast.Position = UDim2.new(0.5, 0, 1, 4)
	tween(toast, 0.2, { BackgroundTransparency = 0.05, TextTransparency = 0, Position = UDim2.new(0.5, 0, 1, -8) })
	task.delay(1.5, function()
		if my == toastId then
			tween(toast, 0.25, { BackgroundTransparency = 1, TextTransparency = 1 })
		end
	end)
end

---------------------------------------------------------------- แถบด้านข้าง + เนื้อหา
new("Frame", { Size = UDim2.new(0, 20, 1, 0), Position = UDim2.fromOffset(130, 0), BackgroundColor3 = T.side, BorderSizePixel = 0 }, body)
local side = new("ScrollingFrame", {
	Size = UDim2.new(0, 150, 1, 0), BackgroundColor3 = T.side, BorderSizePixel = 0,
	ScrollBarThickness = 0, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
}, body)
new("UIPadding", { PaddingTop = UDim.new(0, 10), PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8), PaddingBottom = UDim.new(0, 10) }, side)
new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, side)
local content = new("Frame", { Size = UDim2.new(1, -150, 1, 0), Position = UDim2.fromOffset(150, 0), BackgroundTransparency = 1, ClipsDescendants = true }, body)

local pageFrames, tabButtons, tabBars = {}, {}, {}
local currentPage
local function showPage(name)
	currentPage = name
	for pageName, f in pairs(pageFrames) do
		f.Visible = (pageName == name)
	end
	for pageName, b in pairs(tabButtons) do
		local active = (pageName == name)
		tween(b, 0.15, { BackgroundTransparency = active and 0.88 or 1 })
		local bar = tabBars[pageName]
		if bar then
			tween(bar, 0.15, { BackgroundTransparency = active and 0 or 1 })
		end
	end
end

local function makeInfo(item, parent)
	local card = new("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = T.row }, parent)
	round(card, 10)
	new("UIPadding", { PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 10), PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 14) }, card)
	new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, card)
	if item.title then
		label({ Size = UDim2.new(1, 0, 0, 22), Text = item.title, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = 1 }, card)
	end
	local bodyLabel = label({
		Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Text = item.text, TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextColor3 = T.sub, TextSize = 16, LayoutOrder = 2,
	}, card)
	-- เก็บ label สถานะฟาร์มไว้ให้ตัวคุมรอบอัปเดตข้อความได้
	if item.title == "สถานะฟาร์ม" then
		Controls.farmStatus = bodyLabel
		bodyLabel.Text = statusText
	end
	return bodyLabel
end

local function makeToggle(item, parent)
	local row = new("Frame", { Size = UDim2.new(1, 0, 0, 46), BackgroundColor3 = T.row }, parent)
	round(row, 10)
	hover(row, "BackgroundColor3", T.row, T.rowHov)
	label({ Size = UDim2.new(1, -140, 1, 0), Position = UDim2.fromOffset(14, 0), Text = item.name, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd }, row)
	if not item.ready then
		label({ Size = UDim2.fromOffset(60, 20), Position = UDim2.new(1, -128, 0.5, -10), Text = "เร็ว ๆ นี้", TextColor3 = T.sub, TextSize = 13 }, row)
	end
	local track = new("TextButton", { Size = UDim2.fromOffset(46, 24), Position = UDim2.new(1, -60, 0.5, -12), BackgroundColor3 = T.off, Text = "", AutoButtonColor = false }, row)
	round(track, 12)
	local knob = new("Frame", { Size = UDim2.fromOffset(18, 18), Position = UDim2.fromOffset(3, 3), BackgroundColor3 = T.white }, track)
	round(knob, 9)
	local state = false
	local function setState(v, fireCallback)
		state = v
		tween(track, 0.18, { BackgroundColor3 = state and T.on or T.off })
		tween(knob, 0.18, { Position = UDim2.fromOffset(state and 25 or 3, 3) }, Enum.EasingStyle.Back)
		if fireCallback ~= false and item.callback then item.callback(state) end
	end
	track.MouseButton1Click:Connect(function()
		if not item.ready then
			tween(knob, 0.08, { Position = UDim2.fromOffset(8, 3) })
			task.delay(0.08, function() tween(knob, 0.12, { Position = UDim2.fromOffset(3, 3) }, Enum.EasingStyle.Back) end)
			notify("ยังใช้ไม่ได้ – กำลังพัฒนา")
			return
		end
		setState(not state)
	end)
	if item.id then Controls[item.id] = { set = function(v) setState(v == true) end } end
	return setState
end

local function makeDropdown(item, parent)
	local row = new("Frame", { Size = UDim2.new(1, 0, 0, 46), BackgroundColor3 = T.row }, parent)
	round(row, 10)
	hover(row, "BackgroundColor3", T.row, T.rowHov)
	label({ Size = UDim2.new(1, -180, 1, 0), Position = UDim2.fromOffset(14, 0), Text = item.name, TextXAlignment = Enum.TextXAlignment.Left }, row)
	local idx = 1
	local btn = new("TextButton", {
		Size = UDim2.fromOffset(140, 30), Position = UDim2.new(1, -152, 0.5, -15), BackgroundColor3 = Color3.fromRGB(56, 56, 68),
		Text = item.options[1] .. "  ⌄", Font = T.font, TextSize = 16, TextColor3 = T.text, AutoButtonColor = false,
	}, row)
	round(btn, 8)
	hover(btn, "BackgroundColor3", Color3.fromRGB(56, 56, 68), Color3.fromRGB(72, 72, 86))
	btn.MouseButton1Click:Connect(function()
		idx = idx % #item.options + 1
		btn.Text = item.options[idx] .. "  ⌄"
		if item.callback then item.callback(item.options[idx]) end
	end)
	if item.id then Controls[item.id] = btn end
end

local function makeButton(item, parent, size, inRow)
	local suffix = (not item.ready and not inRow) and "   (เร็ว ๆ นี้)" or ""
	local b = new("TextButton", {
		Size = size or UDim2.new(1, 0, 0, 46), BackgroundColor3 = T.row, Text = item.name .. suffix,
		Font = T.font, TextSize = 18, TextColor3 = T.text, AutoButtonColor = false,
	}, parent)
	round(b, 10)
	hover(b, "BackgroundColor3", T.row, T.rowHov)
	b.MouseButton1Click:Connect(function()
		if not item.ready then notify("ยังใช้ไม่ได้ – กำลังพัฒนา") return end
		if item.callback then item.callback() end
	end)
end

local function makeButtonRow(item, parent)
	local row = new("Frame", { Size = UDim2.new(1, 0, 0, 46), BackgroundTransparency = 1 }, parent)
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, row)
	local n = #item.buttons
	for _, bt in ipairs(item.buttons) do
		makeButton(bt, row, UDim2.new(1 / n, -(8 * (n - 1)) / n, 1, 0), true)
	end
end

local function makeTextbox(item, parent)
	local row = new("Frame", { Size = UDim2.new(1, 0, 0, 76), BackgroundColor3 = T.row }, parent)
	round(row, 10)
	label({ Size = UDim2.new(1, -28, 0, 24), Position = UDim2.fromOffset(14, 6), Text = item.name, TextXAlignment = Enum.TextXAlignment.Left, TextSize = 17 }, row)
	local box = new("TextBox", {
		Size = UDim2.new(1, -28, 0, 34), Position = UDim2.fromOffset(14, 34), BackgroundColor3 = Color3.fromRGB(28, 28, 35),
		Text = item.text or "", PlaceholderText = item.placeholder or "", PlaceholderColor3 = T.sub,
		Font = T.font, TextSize = 15, TextColor3 = T.text, ClearTextOnFocus = false, TextEditable = not item.readonly,
		TextXAlignment = Enum.TextXAlignment.Left, ClipsDescendants = true,
	}, row)
	round(box, 8)
	new("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }, box)
	if item.id then Controls[item.id] = box end
end

local function makeSwatches(item, parent)
	local row = new("Frame", { Size = UDim2.new(1, 0, 0, 46), BackgroundColor3 = T.row }, parent)
	round(row, 10)
	label({ Size = UDim2.fromOffset(90, 46), Position = UDim2.fromOffset(14, 0), Text = item.name, TextXAlignment = Enum.TextXAlignment.Left }, row)
	local holder = new("Frame", {
		Size = UDim2.fromOffset(#item.colors * 30, 28), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), BackgroundTransparency = 1,
	}, row)
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 4), VerticalAlignment = Enum.VerticalAlignment.Center }, holder)
	for _, color in ipairs(item.colors) do
		local s = new("TextButton", { Size = UDim2.fromOffset(26, 26), BackgroundColor3 = color, Text = "", AutoButtonColor = false }, holder)
		round(s, 13)
		local ring = new("UIStroke", { Color = T.white, Thickness = 2, Transparency = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, s)
		table.insert(swatchMarks, { stroke = ring, color = color })
		s.MouseEnter:Connect(function() tween(s, 0.1, { Size = UDim2.fromOffset(28, 28) }) end)
		s.MouseLeave:Connect(function() tween(s, 0.1, { Size = UDim2.fromOffset(26, 26) }) end)
		s.MouseButton1Click:Connect(function() applyAccent(color) end)
	end
end

local function buildPage(p)
	local f = new("ScrollingFrame", {
		Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false,
		ScrollBarThickness = 3, ScrollBarImageColor3 = T.white, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
	}, content)
	trackSolid(f, "ScrollBarImageColor3")
	new("UIPadding", { PaddingTop = UDim.new(0, 12), PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 14), PaddingBottom = UDim.new(0, 48) }, f)
	new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, f)
	label({ Size = UDim2.new(1, 0, 0, 30), Text = p.title or p.name, TextXAlignment = Enum.TextXAlignment.Left, TextSize = 24 }, f)
	for _, item in ipairs(p.items or {}) do
		if item.type == "info" then makeInfo(item, f)
		elseif item.type == "toggle" then makeToggle(item, f)
		elseif item.type == "dropdown" then makeDropdown(item, f)
		elseif item.type == "button" then makeButton(item, f)
		elseif item.type == "buttonrow" then makeButtonRow(item, f)
		elseif item.type == "textbox" then makeTextbox(item, f)
		elseif item.type == "swatches" then makeSwatches(item, f) end
	end
	pageFrames[p.name] = f
end

local first
for order, p in ipairs(PAGES) do
	if p.group then
		label({ Size = UDim2.new(1, 0, 0, 24), Text = p.group, TextColor3 = T.sub, TextXAlignment = Enum.TextXAlignment.Left, TextSize = 15, TextTruncate = Enum.TextTruncate.AtEnd, LayoutOrder = order }, side)
	else
		local b = new("TextButton", {
			Size = UDim2.new(1, 0, 0, 38), BackgroundColor3 = T.white, BackgroundTransparency = 1,
			Text = "     " .. p.icon .. "  " .. p.name, Font = T.font, TextSize = 17, TextColor3 = T.text,
			TextXAlignment = Enum.TextXAlignment.Left, AutoButtonColor = false, LayoutOrder = order,
		}, side)
		round(b, 9)
		trackSolid(b, "BackgroundColor3")
		local bar = new("Frame", { Size = UDim2.fromOffset(3, 6), Position = UDim2.new(0, 6, 0.5, 0), AnchorPoint = Vector2.new(0, 0.5), BackgroundColor3 = T.white, BackgroundTransparency = 1, BorderSizePixel = 0 }, b)
		round(bar, 2)
		trackSolid(bar, "BackgroundColor3")
		tabButtons[p.name], tabBars[p.name] = b, bar
		buildPage(p)
		b.MouseEnter:Connect(function() if currentPage ~= p.name then tween(b, 0.12, { BackgroundTransparency = 0.94 }) end end)
		b.MouseLeave:Connect(function() if currentPage ~= p.name then tween(b, 0.12, { BackgroundTransparency = 1 }) end end)
		b.MouseButton1Click:Connect(function() showPage(p.name) end)
		first = first or p.name
	end
end
applyAccent(T.white)
-- เปิดที่หน้า Auto Farm ก่อนเลย
showPage("Auto Farm")
if not pageFrames["Auto Farm"] then
	showPage(first)
end

-- เอฟเฟกต์เปิดตอนเริ่ม
tween(mainScale, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)

-- API ให้สคริปต์อื่นเรียกใช้
local env = getEnv()
if type(env) == "table" then
	env._DKAutoFarm = {
		Start = startFarm,
		Stop = function() stopFarm("api") end,
		Settings = Settings,
		Farm = Farm,
	}
end
print("[DKAutoFarm] loaded -- แท็บ Auto Farm พร้อมใช้งาน (ย่อด้วยปุ่ม – / เปิดกลับด้วยไอคอน DK)")
