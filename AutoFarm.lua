-- ============================================================
-- DKHUB ManhwaPixel Auto Farm v3.7 (script ปกติ ไฟล์เดียว)
-- รันปุ๊บ UI ขึ้นทันที ไม่ต้องรอเกมโหลด
--
-- วิธีรัน (วางใน executor แล้ว execute):
--   loadstring(game:HttpGet("https://cdn.jsdelivr.net/gh/DKHUBz/DKHUB-UI@main/AutoFarm.lua"))()
--   สำรอง: loadstring(game:HttpGet("https://raw.githubusercontent.com/DKHUBz/DKHUB-UI/main/AutoFarm.lua"))()
--
-- เปิด/ปิด UI:
--   ปุ่ม – : ย่อเป็นไอคอน DK (ลากได้ กดเพื่อเปิดกลับ)
--   ปุ่ม ▢ : ขยายหน้าต่าง | ปุ่ม × : ปิดหน้าต่าง
--   ปุ่ม RightShift : สลับเปิด/ย่อหน้าต่าง
--
-- ระบบฟาร์ม: เลือกโหมดในแท็บ Auto Farm แล้วกด START FARM
-- ใช้ StartBattle/AutoRoute ของเกมจริง ของรางวัลตัดสินที่ server
-- v3 เพิ่ม: Auto Ultimate / Auto Awaken / Auto หาของ (ขายของ+AutoEquipBest)
--        Auto Summon / Discord Webhook แจ้งเตือน
-- v3.1 เพิ่ม: Auto Event ชั่วโมงสุดท้าย (NY Last Hour / Meridian) กดเข็มตรงโซนอัตโนมัติ
-- v3.2 แก้: หา GameClient แบบทนทาน (หลายชั้น + วนรอ profile) เครื่องที่ getgc ใช้ไม่ได้ก็กดได้
-- v3.3 แก้ Auto Event ไม่กด: กดเข็มแบบเรียลไทม์จากมุมเข็มจริงของเกม + สูตรเวลา + fallback ทุกชั้น
-- v3.4 แก้บั๊กชื่อฟังก์ชันไม่ตรง (เธรด Event ตายเงียบ) + กดปุ่ม STOP หน้าปัดโดยตรง + วนรอบต่ออัตโนมัติ
-- v3.5 Auto Event ขับจากหน้าปัดเกมโดยตรง (NOW!/สีปุ่ม/มุมเข็ม) + จำลองคลิกปุ่ม STOP + ยิงซ้ำจนผนึกผ่าน + เปิดสวิตช์กลางแบทเทิลได้
-- v3.6 Auto Event กดเฉพาะโซนเขียว (Perfect) เท่านั้น ไม่กดเหลืองแล้ว + ปุ่มตั้งค่าโซนเป้าหมายในแท็บ Event
-- v3.7 แก้ Auto Event ไม่กดเลย: นัดเวลากดกลางโซนเขียวจากสูตร startsAt/period/target โดยตรง ไม่พึ่งการอ่านหน้าปัดเป็นหลัก
-- ============================================================

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local HttpService = game:GetService("HttpService")
local VirtualUser = game:GetService("VirtualUser")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local PlayerGui = player:WaitForChild("PlayerGui", 10)
if not PlayerGui then
	PlayerGui = (gethui and gethui()) or game:GetService("CoreGui")
end

-- กันรันซ้ำ: ลบหน้าต่างเดิมก่อน
local oldGui = PlayerGui:FindFirstChild("DKHUB")
if oldGui then
	oldGui:Destroy()
end

---------------------------------------------------------------- ธีม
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
local DISCORD_LINK = "https://discord.gg/nScc6x4yqQ"

local Settings = {
	antiafk = false,
	accent = { 255, 255, 255 },
	farmMode = "Story",
	farmStoryMode = "Repeat",
	farmMaxRuns = 0,
	farmStopOnLose = true,
	farmDelay = 2,
	autoBattle = false,
	autoSalvage = false,
	autoUlt = false,
	autoAwaken = false,
	awakenScope = "เฉพาะทีมปัจจุบัน",
	gearSellGrade = "ขายถึง Rare",
	gearProtectSX = true,
	autoEquip = false,
	equipMode = "เฉพาะของสวมใส่",
	summonTier = "NORMAL (100 Gems/ครั้ง)",
	summonCount = "x10",
	summonFree = true,
	summonFreeOnly = false,
	summonStopDivine = true,
	summonStopMythic = false,
	webhookEnabled = false,
	webhookUrl = "",
	whFarm = false,
	whRare = true,
	whAwaken = true,
	whLevel = false,
	eventTier = "ราตรี (375K)",
	eventMaxRuns = 0,
	eventLoop = true,
	eventPerfectOnly = true,
	whEvent = true,
	whEventSecret = true,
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
	local img = new("ImageLabel", {
		Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1,
		Image = LOGO_ID,
		ImageRectOffset = Vector2.new(150, 140), ImageRectSize = Vector2.new(660, 660),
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
		if notify then notify("เปิด Anti-AFK แล้ว") end
	elseif not on and afkConn then
		afkConn:Disconnect()
		afkConn = nil
		if notify then notify("ปิด Anti-AFK แล้ว") end
	end
end
local function copyText(txt)
	local ok = pcall(function() setclipboard(txt) end)
	if notify then notify(ok and "คัดลอกแล้ว" or "แตะค้างที่ช่องข้อความเพื่อคัดลอก") end
end
local function exportConfig()
	local box = Controls.config
	if not box then return end
	if Controls.webhookUrl then Settings.webhookUrl = Controls.webhookUrl.Text end
	box.Text = HttpService:JSONEncode(Settings)
	if notify then notify("สร้าง config แล้ว – คัดลอกไปเก็บได้") end
end
local function importConfig()
	local box = Controls.config
	if not box then return end
	local ok, data = pcall(function() return HttpService:JSONDecode(box.Text) end)
	if not ok or type(data) ~= "table" then
		if notify then notify("config ไม่ถูกต้อง") end
		return
	end
	local a = data.accent
	if type(a) == "table" and type(a[1]) == "number" and type(a[2]) == "number" and type(a[3]) == "number" then
		applyAccent(Color3.fromRGB(math.clamp(a[1], 0, 255), math.clamp(a[2], 0, 255), math.clamp(a[3], 0, 255)))
	end
	if data.antiafk ~= nil and Controls.antiafk then Controls.antiafk.set(data.antiafk == true) end
	for _, key in ipairs({ "farmMode", "farmStoryMode", "farmMaxRuns", "farmStopOnLose", "farmDelay", "autoBattle", "autoSalvage", "autoUlt", "autoAwaken", "awakenScope", "gearSellGrade", "gearProtectSX", "autoEquip", "equipMode", "summonTier", "summonCount", "summonFree", "summonFreeOnly", "summonStopDivine", "summonStopMythic", "webhookEnabled", "webhookUrl", "whFarm", "whRare", "whAwaken", "whLevel", "eventTier", "eventMaxRuns", "eventLoop", "eventPerfectOnly", "whEvent", "whEventSecret" }) do
		if data[key] ~= nil then Settings[key] = data[key] end
	end
	if notify then notify("โหลด config แล้ว") end
end

---------------------------------------------------------------- โมดูลเกม (โหลดตอนกด START เท่านั้น UI ไม่รอ)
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

local function clientLooksValid(c)
  if type(c) ~= "table" then return false end
  if type(c.Request) ~= "function" then return false end
  if not c.gui then return false end
  return true
end

local function findClientByGui()
  -- เกมสร้าง ScreenGui ชื่อ ManhwaPixel ใน PlayerGui ไว้เสมอตอน Mount
  local guiObj = PlayerGui:FindFirstChild("ManhwaPixel")
  if not guiObj then return nil end
  if getgc then
    local ok, gc = pcall(getgc, true)
    if ok and type(gc) == "table" then
      local fallback = nil
      local n = #gc
      if n > 60000 then n = 60000 end
      for gi = 1, n do
        local value = gc[gi]
        if type(value) == "table" then
          local okGui, g = pcall(function() return value.gui end)
          if okGui and g == guiObj then
            local okReq, rq = pcall(function() return value.Request end)
            if okReq and type(rq) == "function" then
              if value.p then return value end
              fallback = fallback or value
            end
          end
        end
      end
      if fallback then return fallback end
    end
  end
  return nil
end

local function findClientByEnv()
  local env = getEnv()
  local keys = { "_DKAutoHub", "_DKAutoFarmClient" }
  for _, k in ipairs(keys) do
    if type(env) == "table" and clientLooksValid(env[k]) then return env[k] end
    if type(_G[k]) == "table" and clientLooksValid(_G[k]) then return _G[k] end
    if shared and type(shared[k]) == "table" and clientLooksValid(shared[k]) then return shared[k] end
  end
  -- instance ที่โค้ดเดิมของเราเคยสร้างไว้ (รองรับทั้งชื่อเก่า/ใหม่)
  if type(env) == "table" and type(env._DKAutoFarm) == "table" and type(env._DKAutoFarm.Client) == "table" then
    if clientLooksValid(env._DKAutoFarm.Client) then return env._DKAutoFarm.Client end
  end
  return nil
end

local function findClientByMetatable()
  if not getgc then return nil end
  loadGameModules()
  if type(GameClient) ~= "table" then return nil end
  local ok, gc = pcall(getgc, true)
  if not ok or type(gc) ~= "table" then return nil end
  local fallback = nil
  local n = #gc
  if n > 60000 then n = 60000 end
  for gi = 1, n do
    local value = gc[gi]
    if type(value) == "table" then
      local okMt, mt = pcall(getmetatable, value)
      if okMt and mt == GameClient then
        if value.p and value.gui then return value end
        if value.gui and not fallback then fallback = value end
      end
    end
  end
  return fallback
end

local function storeClientRef(c)
  if not c then return end
  local env = getEnv()
  if type(env) == "table" then
    env._DKAutoHub = c
    env._DKAutoFarmClient = c
  end
  _G._DKAutoHub = c
  _G._DKAutoFarmClient = c
  if shared then
    shared._DKAutoHub = c
    shared._DKAutoFarmClient = c
  end
end

local function findRunningClient()
  local c = findClientByEnv()
  if c then return c end
  c = findClientByGui()
  if c then
    storeClientRef(c)
    return c
  end
  c = findClientByMetatable()
  if c then
    storeClientRef(c)
    return c
  end
  return nil
end

local function waitForClientProfile(timeout)
  -- วนหา client จน profile โหลดเสร็จ (กันเครื่องที่โหลดช้า / getgc ช้า)
  local deadline = os.clock() + (tonumber(timeout) or 60)
  local triedStart = 0
  local lastStartTry = 0
  while os.clock() < deadline do
    local c = findRunningClient()
    if c and c.p then return c end
    -- ถ้ายังไม่มี gui ของเกมเลย แปลว่าเกมยัง Mount ไม่เสร็จ ให้ลอง Start เองเป็นระยะ
    local hasGameGui = PlayerGui:FindFirstChild("ManhwaPixel") ~= nil
    if not hasGameGui and os.clock() - lastStartTry > 4 then
      lastStartTry = os.clock()
      triedStart = triedStart + 1
      loadGameModules()
      if type(GameClient) == "table" and type(GameClient.Start) == "function" then
        local ok, res = pcall(function()
          return GameClient.Start(PlayerGui)
        end)
        if ok and res then
          storeClientRef(res)
          if res.p then return res end
        else
          warn("[DKAutoFarm] GameClient.Start failed: " .. tostring(res))
        end
      end
    end
    task.wait(0.5)
  end
  local c = findRunningClient()
  if c then return c end
  return nil
end
local Farm = {
	running = false,
	runs = 0,
	wins = 0,
	losses = 0,
	startedAt = 0,
	generation = 0,
}
local statusText = "สถานะ: พร้อมใช้งาน (เลือกโหมดแล้วกด START FARM)"

local function dkNotify(msg)
	if notify then notify(msg) end
	print("[DKAutoFarm] " .. tostring(msg))
end

local function getClient()
  return waitForClientProfile(60)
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
		local diff = 1
		local highest = 0
		for key in pairs(client.p.story) do
			local d, s = tostring(key):match("^(%d+):(%d+)$")
			d = tonumber(d)
			s = tonumber(s)
			if d and s then
				if d > diff then diff = d end
				if d == diff and s > highest then highest = s end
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
	setGameSetting(client, "auto", true)
	local mode = Settings.farmStoryMode == "Next" and "next" or "repeat"
	if Settings.farmStoryMode == "Off" then mode = "off" end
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
	if Settings.webhookEnabled and Settings.whFarm and sendWebhook then
		sendWebhook("Auto Farm หยุด", string.format("%s\nรอบ %d (ชนะ %d / แพ้ %d)\nGems: %s", tostring(reason or "manual"), Farm.runs, Farm.wins, Farm.losses, tostring(client and client.p and client.p.gems or "-")), 15158332)
	end
	dkNotify("หยุดฟาร์ม: " .. tostring(reason or "manual") .. " (รอบ " .. Farm.runs .. ")")
end

local function startFarm()
	task.spawn(function()
		local client = getClient()
		if not client then
			dkNotify("ไม่พบ GameClient ของเกม - เข้าเกม ManhwaPixel ให้เรียบร้อยก่อนกด START (ถ้ายังอยู่หน้าเลือกเซิร์ฟเวอร์/กำลังโหลด ให้รอจนเห็นหน้าหลักของเกมก่อน)")
			if Controls.farmEnabled then Controls.farmEnabled.set(false) end
			return
		end
		client = waitForClientProfile(30) or client
		if not client or not client.p then
			dkNotify("ยังไม่พบ profile ของเกม - เข้าเกม ManhwaPixel ให้เรียบร้อย (เห็นหน้าหลักของเกม) แล้วลองกด START ใหม่อีกครั้ง")
			if Controls.farmEnabled then Controls.farmEnabled.set(false) end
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
			loadGameModules()
			if GameData and type(GameData.StoryAllowed) == "function" then
				local allowed, why = GameData.StoryAllowed(client.p, diff, stage)
				if not allowed then
					local found = nil
					for s = stage, 1, -1 do
						if GameData.StoryAllowed(client.p, diff, s) then
							found = s
							break
						end
					end
					if not found then
						dkNotify("ด่านถูกล็อก: " .. tostring(why or "StoryAllowed=false"))
						if Controls.farmEnabled then Controls.farmEnabled.set(false) end
						return
					end
					stage = found
					if type(GameData.StoryCode) == "function" then
						dkNotify("ด่านที่เลือกถูกล็อก ใช้ด่าน " .. GameData.StoryCode(stage) .. " แทน")
					end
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
		local maxRuns = tonumber(Settings.farmMaxRuns) or 0
		statusText = string.format("สถานะ: กำลังฟาร์ม %s | รอบ 0/%s", modeName, maxRuns > 0 and tostring(maxRuns) or "ไม่จำกัด")
		if Controls.farmStatus then Controls.farmStatus.Text = statusText end

		local ok, err = pcall(function()
			client:StartBattle(payload)
		end)
		if not ok then
			dkNotify("เริ่มแบทเทิลไม่สำเร็จ: " .. tostring(err))
			Farm.running = false
			if Controls.farmEnabled then Controls.farmEnabled.set(false) end
			return
		end
		dkNotify("เริ่มฟาร์ม " .. modeName .. " แล้ว")

		task.spawn(function()
			local lastSeenId = nil
			while Farm.running and Farm.generation == generation do
				task.wait(0.5)
				local c = findRunningClient() or client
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
					local maxNow = tonumber(Settings.farmMaxRuns) or 0
					statusText = string.format("สถานะ: กำลังฟาร์ม %s | รอบ %d/%s (ชนะ %d / แพ้ %d)", modeName, Farm.runs, maxNow > 0 and tostring(maxNow) or "ไม่จำกัด", Farm.wins, Farm.losses)
					if Controls.farmStatus then Controls.farmStatus.Text = statusText end

					if Settings.webhookEnabled and Settings.whFarm and sendWebhook then
						sendWebhook(result.win and "Farm ชนะ" or "Farm แพ้", string.format("%s รอบที่ %d\nชนะ %d / แพ้ %d | Gems: %s", modeName, Farm.runs, Farm.wins, Farm.losses, tostring(c.p and c.p.gems or "-")), result.win and 3066993 or 15158332)
					end
					if (not result.win) and Settings.farmStopOnLose then
						stopFarm("แพ้ (stop on lose)")
						return
					end
					if maxNow > 0 and Farm.runs >= maxNow then
						stopFarm("ครบ " .. maxNow .. " รอบ")
						return
					end
					local delaySec = math.clamp(tonumber(Settings.farmDelay) or 0, 0, 30)
					if delaySec > 0 then
						task.wait(delaySec)
					end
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
				if Farm.running and battle and battle.done and c.autoAdvance and c.autoAdvance.finished and c.autoAdvance.id == battle.id then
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
	end)
end


---------------------------------------------------------------- ระบบเสริม v3 (Ultimate / Awaken / หาของ / Summon / Webhook)
local sendWebhook -- ประกาศล่วงหน้า ใช้ใน farm loop ด้านบน
local UltSys = { on = false, count = 0, generation = 0 }
local AwakenSys = { on = false, count = 0, generation = 0 }
local GearSys = { on = false, sold = 0, generation = 0 }
local EquipSys = { on = false, generation = 0 }
local SummonSys = { on = false, pulls = 0, generation = 0 }
local EventSys = { on = false, runs = 0, wins = 0, perfect = 0, good = 0, miss = 0, generation = 0 }
local sysLast = "ระบบเสริมยังไม่ทำงาน"
local summonCapture = { units = nil, at = 0 }
local summonWrapperClient = nil

local function updateSysStatus()
	if not Controls.sysStatus then return end
	Controls.sysStatus.Text = string.format("Ultimate: %s (%d ครั้ง) | Awaken: %s (%d ตัว) | Summon: %s (%d ครั้ง) | ขายของแล้ว: %d ชิ้น | Auto Equip: %s\nEvent: %s (จบ %d รอบ ชนะ %d) | ล่าสุด: %s",
		UltSys.on and "เปิด" or "ปิด", UltSys.count,
		AwakenSys.on and "เปิด" or "ปิด", AwakenSys.count,
		SummonSys.on and "เปิด" or "ปิด", SummonSys.pulls,
		GearSys.sold,
		EquipSys.on and "เปิด" or "ปิด",
		EventSys.on and "เปิด" or "ปิด", EventSys.runs, EventSys.wins,
		sysLast)
end

sendWebhook = function(title, description, color)
	task.spawn(function()
		local url = Settings.webhookUrl or ""
		if Controls.webhookUrl then url = Controls.webhookUrl.Text or url end
		url = tostring(url):gsub("%s+", "")
		if not Settings.webhookEnabled or url == "" then return end
		if not (url:find("discord.com/api/webhooks/", 1, true) or url:find("discordapp.com/api/webhooks/", 1, true)) then
			warn("[DKAutoFarm] webhook url ไม่ถูกต้อง (ต้องเป็นลิงก์ discord webhook)")
			return
		end
		local ok, err = pcall(function()
			HttpService:RequestAsync({
				Url = url, Method = "POST", Headers = { ["Content-Type"] = "application/json" },
				Body = HttpService:JSONEncode({
					username = "DKHUB ManhwaPixel",
					embeds = { {
						title = tostring(title or "DKHUB"),
						description = tostring(description or ""):sub(1, 1000),
						color = tonumber(color) or 3447003,
						timestamp = os.date("!%Y-%m-%dT%H:%M:%SZ"),
					} },
				}),
			})
		end)
		if not ok then warn("[DKAutoFarm] webhook ส่งไม่สำเร็จ: " .. tostring(err)) end
	end)
end

---------------------------------------------------------------- Auto Ultimate
local function setAutoUlt(on)
	UltSys.on = on == true
	UltSys.generation = UltSys.generation + 1
	if not UltSys.on then
		dkNotify("ปิด Auto Ultimate")
		updateSysStatus()
		return
	end
	local generation = UltSys.generation
	dkNotify("เปิด Auto Ultimate แล้ว (กดอัลติเองเมื่อพลังงานเต็ม 100)")
	task.spawn(function()
		local lastTry = {}
		while UltSys.on and UltSys.generation == generation do
			task.wait(0.25)
			local client = findRunningClient()
			local battle = client and client.b
			if client and battle and not battle.done and client.p then
				local settings = client.p.settings or {}
				-- เงื่อนไขเดียวกับ TapCard ของเกม: ถ้า AUTO BATTLE ของเกมคุมอยู่ เกมจะใช้อัลติเอง
				local canManual = (not battle.raidShared or not settings.auto) and (battle.raidShared or not battle.auto)
				if canManual then
					for slot = 1, 4 do
						local unit = nil
						for _, u in ipairs(battle.units or {}) do
							if u.id == "H" .. slot then unit = u end
						end
						if unit and (unit.hp or 0) > 0 and (unit.energy or 0) >= 100 and (not unit.ownerId or unit.ownerId == client.p.userId) then
							if os.clock() - (lastTry[slot] or 0) >= 1 then
								lastTry[slot] = os.clock()
								local ok = pcall(function() client:Request("Ult", { slot = slot }) end)
								if ok then UltSys.count = UltSys.count + 1 end
							end
						end
					end
				end
			end
		end
	end)
	updateSysStatus()
end

---------------------------------------------------------------- Auto Awaken
local AWAKEN_COST = { 2500, 5000, 10000, 0, 25000 }
local function awakenCandidates(client)
	local list = {}
	if not client or not client.p or type(client.p.heroes) ~= "table" then return list end
	local p = client.p
	loadGameModules()
	local teamSet = {}
	local team = p.teams and p.teams[p.teamSlot]
	if type(team) == "table" then
		for _, k in ipairs(team) do teamSet[k] = true end
	end
	for key, hero in pairs(p.heroes) do
		if type(hero) == "table" and not hero.awake and (hero.level or 0) >= 60 then
			local isDivine = false
			if GameData and type(GameData.IsDivine) == "function" then
				local ok, res = pcall(GameData.IsDivine, key)
				isDivine = ok and res == true
			elseif GameData and GameData.Heroes and GameData.Heroes[key] then
				isDivine = GameData.Heroes[key].r == 6
			end
			if not isDivine then
				local r = 1
				if GameData and GameData.Heroes and GameData.Heroes[key] and GameData.Heroes[key].r then
					r = GameData.Heroes[key].r
				end
				local costOk = false
				if key == "ny_aster" then
					costOk = true
				elseif r == 4 then
					costOk = (p.medals and (p.medals[key] or 0) >= 1) or false
				else
					costOk = (p.gems or 0) >= (AWAKEN_COST[r] or 0)
				end
				if costOk then
					table.insert(list, { key = key, inTeam = teamSet[key] == true, r = r })
				end
			end
		end
	end
	table.sort(list, function(a, b)
		if a.inTeam ~= b.inTeam then return a.inTeam end
		return tostring(a.key) < tostring(b.key)
	end)
	return list
end

local function awakenOne(client, key)
	local errMsg = nil
	pcall(function()
		client:Request("Awaken", { key = key }, function() end, function(msg) errMsg = tostring(msg) end)
	end)
	local waited = 0
	while waited < 4 do
		task.wait(0.4)
		waited = waited + 0.4
		local h = client.p and client.p.heroes and client.p.heroes[key]
		if h and h.awake then return true end
		if errMsg then return false end
	end
	local h = client.p and client.p.heroes and client.p.heroes[key]
	return h ~= nil and h.awake == true
end

local function heroDisplayName(key)
	loadGameModules()
	if GameData and GameData.Heroes and GameData.Heroes[key] then
		return GameData.Heroes[key].name or key
	end
	return key
end

local function awakenSweep(client, label)
	local cands = awakenCandidates(client)
	if Settings.awakenScope == "เฉพาะทีมปัจจุบัน" then
		local filtered = {}
		for _, c in ipairs(cands) do
			if c.inTeam then table.insert(filtered, c) end
		end
		cands = filtered
	end
	local done = 0
	for _, c in ipairs(cands) do
		local okAwake = awakenOne(client, c.key)
		if okAwake then
			done = done + 1
			AwakenSys.count = AwakenSys.count + 1
			local nm = heroDisplayName(c.key)
			sysLast = "Awaken สำเร็จ: " .. nm
			dkNotify("Awaken สำเร็จ: " .. nm)
			if Settings.webhookEnabled and Settings.whAwaken then
				sendWebhook("Awaken สำเร็จ", "ฮันเตอร์ **" .. nm .. "** ปลุกพลังเรียบร้อย!", 16753920)
			end
			-- gems/medals เปลี่ยนหลังปลุก: สแกนใหม่จากต้นเพื่อเช็คทรัพยากรล่าสุด
			client = findRunningClient() or client
			break
		end
		task.wait(0.6)
		client = findRunningClient() or client
		if not client or not client.p then break end
	end
	if label then
		dkNotify(string.format("%s: ปลุกสำเร็จ %d ตัว", label, done))
	end
	updateSysStatus()
	return done
end

local function setAutoAwaken(on)
	AwakenSys.on = on == true
	AwakenSys.generation = AwakenSys.generation + 1
	if not AwakenSys.on then
		dkNotify("ปิด Auto Awaken")
		updateSysStatus()
		return
	end
	local generation = AwakenSys.generation
	dkNotify("เปิด Auto Awaken แล้ว (เช็คตัวที่ Lv60+ และทรัพยากรพอ ทุก 6 วิ)")
	task.spawn(function()
		while AwakenSys.on and AwakenSys.generation == generation do
			local client = getClient()
			if client and client.p then
				-- วนสแกนจนไม่มีตัวปลุกได้แล้วในรอบนี้
				local guard = 0
				while AwakenSys.on and AwakenSys.generation == generation and guard < 20 do
					guard = guard + 1
					local n = awakenSweep(client, nil)
					if n <= 0 then break end
					client = findRunningClient() or client
				end
			end
			local waited = 0
			while AwakenSys.on and AwakenSys.generation == generation and waited < 6 do
				task.wait(1)
				waited = waited + 1
			end
		end
	end)
	updateSysStatus()
end

---------------------------------------------------------------- Auto หาของ (AutoSell + ขายของที่ไม่ได้ใช้ + Auto Equip Best)
local GEAR_THRESHOLDS = {
	["ไม่ขาย"] = 0,
	["ขาย Common"] = 1,
	["ขาย Common + Uncommon"] = 1.25,
	["ขายถึง Rare"] = 1.5,
	["ขายถึง Epic"] = 2,
}
local function gearOrderOf(def)
	if not def then return 99 end
	if def.green then return 1.25 end
	if def.blue then return 1.5 end
	return tonumber(def.r) or 99
end

local function applyAutoSell(client)
	local threshold = GEAR_THRESHOLDS[Settings.gearSellGrade] or 0
	if threshold <= 0 or not client or not client.p then return 0 end
	local rarities = { { id = 1, order = 1 }, { id = "G", order = 1.25 }, { id = "R", order = 1.5 }, { id = 2, order = 2 } }
	local count = 0
	for _, rr in ipairs(rarities) do
		if rr.order <= threshold then
			for _, grade in ipairs({ "D", "C", "B", "A", "S" }) do
				local key = tostring(rr.id) .. ":" .. grade
				if not (client.p.autoSell and client.p.autoSell[key] == true) then
					pcall(function()
						client:Request("AutoSell", { rarity = rr.id, grade = grade, value = true })
					end)
					count = count + 1
					task.wait(0.15)
				end
			end
		end
	end
	return count
end

local function sellUnequippedNow(client)
	local threshold = GEAR_THRESHOLDS[Settings.gearSellGrade] or 0
	if threshold <= 0 then
		dkNotify("Auto หาของ: ยังไม่ได้เลือกเกรดที่จะขาย")
		return 0
	end
	if not client or not client.p then return 0 end
	loadGameModules()
	local p = client.p
	local equipped = {}
	for _, hero in pairs(p.heroes or {}) do
		if type(hero) == "table" and type(hero.gear) == "table" then
			for _, uid in ipairs(hero.gear) do
				if uid ~= "" then equipped[uid] = true end
			end
		end
	end
	for _, loadout in pairs(p.suspendedLoadouts or {}) do
		if type(loadout) == "table" then
			for _, uid in ipairs(loadout) do equipped[uid] = true end
		end
	end
	if p.reforgePending and p.reforgePending.uid then equipped[p.reforgePending.uid] = true end
	local ids = {}
	for uid, item in pairs(p.gear or {}) do
		if not equipped[uid] and type(item) == "table" then
			local def = GameData and GameData.GearById and GameData.GearById[item.def]
			if gearOrderOf(def) <= threshold then
				local protect = Settings.gearProtectSX and (tonumber(item.q) or 0) >= 0.9
				if not protect then table.insert(ids, uid) end
			end
		end
	end
	table.sort(ids)
	local sold = 0
	for i = 1, #ids, 10 do
		local chunk = {}
		for j = i, math.min(i + 9, #ids) do table.insert(chunk, ids[j]) end
		local before = 0
		for _ in pairs(client.p.gear or {}) do before = before + 1 end
		pcall(function() client:Request("SellGear", { ids = chunk }) end)
		task.wait(0.8)
		local c2 = findRunningClient() or client
		local after = 0
		if c2.p then
			for _ in pairs(c2.p.gear or {}) do after = after + 1 end
		end
		if after < before then sold = sold + (before - after) end
		client = c2
	end
	GearSys.sold = GearSys.sold + sold
	sysLast = "ขายของที่ไม่ได้ใช้: " .. sold .. " ชิ้น"
	dkNotify("ขายของที่ไม่ได้ใช้แล้ว " .. sold .. " ชิ้น (ได้ Gems/Ore คืนตามเรทของเกม)")
	updateSysStatus()
	return sold
end

local function setAutoGear(on)
	GearSys.on = on == true
	GearSys.generation = GearSys.generation + 1
	if not GearSys.on then
		dkNotify("ปิด Auto หาของ")
		updateSysStatus()
		return
	end
	local generation = GearSys.generation
	dkNotify("เปิด Auto หาของแล้ว (ตั้ง AutoSell ของเกม + ขายของที่ไม่ได้ใช้ทุก 20 วิ)")
	task.spawn(function()
		local client = getClient()
		if client then applyAutoSell(client) end
		while GearSys.on and GearSys.generation == generation do
			local c = getClient()
			if c and c.p then sellUnequippedNow(c) end
			local waited = 0
			while GearSys.on and GearSys.generation == generation and waited < 20 do
				task.wait(1)
				waited = waited + 1
			end
		end
	end)
	updateSysStatus()
end

local EQUIP_MODES = {
	["เฉพาะของสวมใส่"] = "gear",
	["ทีม + ของสวมใส่"] = "both",
	["เฉพาะทีม"] = "team",
}
local function equipBestNow(client)
	if not client or not client.p then
		dkNotify("Auto Equip Best: profile ยังไม่พร้อม")
		return false
	end
	loadGameModules()
	if not (GameData and type(GameData.SuggestLoadout) == "function") then
		dkNotify("Auto Equip Best: ไม่พบ SuggestLoadout ของเกม")
		return false
	end
	local slot = client.inspectTeamSlot or client.p.teamSlot or 1
	local mode = EQUIP_MODES[Settings.equipMode] or "gear"
	local team, gear, power, before = GameData.SuggestLoadout(client.p, slot, mode)
	if not team or #team == 0 then
		dkNotify("Auto Equip Best: ไม่มีชุดที่แรงกว่า ชุดปัจจุบันดีที่สุดแล้ว")
		return false
	end
	local errMsg = nil
	pcall(function()
		client:Request("AutoEquipBest", {
			confirm = true, team = team, gear = gear, slot = slot, mode = mode, before = before, power = power,
		}, function() end, function(msg) errMsg = tostring(msg) end)
	end)
	task.wait(1.2)
	if errMsg then
		dkNotify("Auto Equip Best ไม่สำเร็จ: " .. errMsg)
		return false
	end
	sysLast = "Auto Equip Best: อัปเดตทีม/ของแล้ว"
	dkNotify("Auto Equip Best อัปเดตแล้ว (ใช้ชุดพลังสูงกว่าชุดเดิม)")
	updateSysStatus()
	return true
end

local function setAutoEquip(on)
	EquipSys.on = on == true
	EquipSys.generation = EquipSys.generation + 1
	if not EquipSys.on then
		dkNotify("ปิด Auto Equip Best (วนตรวจ)")
		updateSysStatus()
		return
	end
	local generation = EquipSys.generation
	dkNotify("เปิด Auto Equip Best แบบวนตรวจทุก 30 วิ")
	task.spawn(function()
		while EquipSys.on and EquipSys.generation == generation do
			local client = getClient()
			if client and client.p then equipBestNow(client) end
			local waited = 0
			while EquipSys.on and EquipSys.generation == generation and waited < 30 do
				task.wait(1)
				waited = waited + 1
			end
		end
	end)
	updateSysStatus()
end

---------------------------------------------------------------- Auto Summon
local SUMMON_TIERS = {
	["NORMAL (100 Gems/ครั้ง)"] = 1,
	["GOLD (1,500 Gems/ครั้ง)"] = 2,
	["DIAMOND (7,500 Gems/ครั้ง)"] = 3,
}
local SUMMON_COUNTS = { ["x1"] = 1, ["x10"] = 10, ["x50"] = 50 }
local RARITY_NAMES = { [1] = "RARE", [2] = "EPIC", [3] = "LEGENDARY", [4] = "MYTHIC", [5] = "SECRET", [6] = "DIVINE" }

local function luckyActive(p)
	if not p then return false end
	loadGameModules()
	local now = os.time()
	if GameData and type(GameData.SummonNow) == "function" then
		local ok, v = pcall(GameData.SummonNow)
		if ok and type(v) == "number" then now = v end
	end
	if type(p.luckyUntil) == "number" and p.luckyUntil > now then
		if p.entitlements and p.entitlements.dropBlocked == true then return false end
		return true
	end
	return false
end

local function uninstallSummonCapture()
	if summonWrapperClient then
		pcall(function() summonWrapperClient.SummonResult = nil end)
		summonWrapperClient = nil
	end
end

local function installSummonCapture(client)
	if not client or summonWrapperClient == client then return end
	uninstallSummonCapture()
	local orig = nil
	pcall(function() orig = client.SummonResult end)
	if type(orig) ~= "function" then return end
	summonWrapperClient = client
	pcall(function()
		client.SummonResult = function(self, units, repeatState)
			summonCapture.units = units
			summonCapture.at = os.clock()
			return orig(self, units, repeatState)
		end
	end)
end

local function stopSummon(reason)
	local wasOn = SummonSys.on
	SummonSys.on = false
	SummonSys.generation = SummonSys.generation + 1
	EventSys.on = false
	EventSys.generation = EventSys.generation + 1
	uninstallSummonCapture()
	if Controls.summonEnabled then Controls.summonEnabled.set(false) end
	if wasOn or reason then
		sysLast = "Summon หยุด: " .. tostring(reason or "manual")
		dkNotify("หยุด Auto Summon: " .. tostring(reason or "manual") .. " (สุ่มไปแล้ว " .. SummonSys.pulls .. " ครั้ง)")
		if Settings.webhookEnabled and Settings.whRare then
			local c = findRunningClient()
			local gems = c and c.p and c.p.gems or "-"
			sendWebhook("Auto Summon หยุด", string.format("หยุด: %s\nสุ่มทั้งหมด %d ครั้ง\nGems คงเหลือ: %s", tostring(reason or "manual"), SummonSys.pulls, tostring(gems)), 15158332)
		end
	end
	updateSysStatus()
end

local function summonOnce(client, count, tierIdx, free)
	local p = client.p
	summonCapture.units = nil
	summonCapture.at = 0
	local rollsBefore = p.rolls or 0
	local errMsg = nil
	local payload = { count = count, tier = tierIdx, expectedLucky = luckyActive(p) }
	if free then
		payload.free = true
		payload.tier = 1
	end
	local ok = pcall(function()
		client:Request("Summon", payload, function() end, function(msg) errMsg = tostring(msg) end)
	end)
	if not ok then return 0, "ส่งคำขอ Summon ไม่สำเร็จ", {} end
	local waited = 0
	while waited < 12 do
		task.wait(0.4)
		waited = waited + 0.4
		if errMsg then return 0, errMsg, {} end
		if summonCapture.units then break end
		local c = findRunningClient() or client
		if c.p and (c.p.rolls or 0) > rollsBefore and not c.busy then
			task.wait(0.6)
			break
		end
	end
	local units = summonCapture.units
	local maxR, names = 0, {}
	if type(units) == "table" then
		loadGameModules()
		for _, u in ipairs(units) do
			if type(u) == "table" then
				local r = tonumber(u.r) or 0
				if r == 0 and u.key and GameData and GameData.Heroes and GameData.Heroes[u.key] then
					r = GameData.Heroes[u.key].r or 0
				end
				if r > maxR then maxR = r end
				local nm = u.key
				if u.key and GameData and GameData.Heroes and GameData.Heroes[u.key] then
					nm = GameData.Heroes[u.key].name or u.key
				end
				table.insert(names, tostring(nm))
			end
		end
	end
	return maxR, nil, names
end

local function setAutoSummon(on)
	if not on then
		stopSummon("manual")
		return
	end
	SummonSys.on = true
	SummonSys.generation = SummonSys.generation + 1
	local generation = SummonSys.generation
	dkNotify("เปิด Auto Summon แล้ว")
	task.spawn(function()
		local client = getClient()
		if not client or not client.p then
			client = waitForClientProfile(30)
			if not client or not client.p then dkNotify("Auto Summon: ไม่พบ profile ของเกม - เข้าเกมให้เรียบร้อยแล้วลองใหม่") end
			stopSummon("ไม่พบ profile")
			return
		end
		loadGameModules()
		while SummonSys.on and SummonSys.generation == generation do
			client = findRunningClient() or client
			if client and client.p then
				installSummonCapture(client)
				local bw = 0
				while client.busy and bw < 15 and SummonSys.on and SummonSys.generation == generation do
					task.wait(0.5)
					bw = bw + 0.5
					client = findRunningClient() or client
				end
				if not (SummonSys.on and SummonSys.generation == generation) then return end
				local p = client.p
				local now = os.time()
				if GameData and type(GameData.SummonNow) == "function" then
					local okNow, v = pcall(GameData.SummonNow)
					if okNow and type(v) == "number" then now = v end
				end
				local count, tierIdx, isFree = nil, nil, false
				local freeReady = Settings.summonFree and now >= (p.freeAt or 0)
				if freeReady then
					count = (GameData and GameData.FreeSummonCount) or 10
					tierIdx = 1
					isFree = true
				elseif Settings.summonFreeOnly then
					dkNotify("Auto Summon: Free Summon รายวันยังไม่พร้อม")
					stopSummon("รอ Free Summon รายวัน")
					return
				else
					tierIdx = SUMMON_TIERS[Settings.summonTier] or 1
					count = SUMMON_COUNTS[Settings.summonCount] or 10
					local tierData = GameData and GameData.SummonTiers and GameData.SummonTiers[tierIdx]
					local cost = tierData and (tonumber(tierData.cost) or 0) * count or 0
					if (p.gems or 0) < cost then
						dkNotify("Auto Summon: Gems ไม่พอ (ต้องการ " .. cost .. " Gems)")
						stopSummon("Gems ไม่พอ")
						return
					end
				end
				local maxR, err, names = summonOnce(client, count, tierIdx, isFree)
				if err then
					dkNotify("Auto Summon ไม่สำเร็จ: " .. tostring(err))
					stopSummon(tostring(err))
					return
				end
				SummonSys.pulls = SummonSys.pulls + count
				local rarityName = RARITY_NAMES[maxR] or "-"
				local detail = #names > 0 and table.concat(names, ", ") or "-"
				sysLast = string.format("Summon x%d%s สูงสุด: %s", count, isFree and " (FREE)" or "", rarityName)
				dkNotify(string.format("Summon x%d%s เสร็จ | สูงสุด %s | %s", count, isFree and " FREE" or "", rarityName, detail:sub(1, 120)))
				if Settings.webhookEnabled and Settings.whRare and maxR >= 4 then
					sendWebhook("Summon ได้ " .. rarityName .. "!", string.format("สุ่ม x%d\nได้: %s\nGems คงเหลือ: %s | Pity: %s", count, detail:sub(1, 800), tostring(p.gems or "-"), tostring(p.pity or "-")), maxR >= 6 and 16753920 or 15158332)
				end
				updateSysStatus()
				if Settings.summonStopDivine and maxR >= 6 then
					stopSummon("ได้ DIVINE")
					return
				end
				if Settings.summonStopMythic and maxR >= 4 then
					stopSummon("ได้ " .. rarityName .. " ขึ้นไป")
					return
				end
				task.wait(1.2)
			else
				task.wait(2)
			end
		end
	end)
	updateSysStatus()
end

---------------------------------------------------------------- Auto Event (NY Last Hour / Meridian)
local EVENT_TIERS = {
  ["ฝึกซ้อม (200K)"] = 1,
  ["ราตรี (375K)"] = 2,
  ["เที่ยงคืน (525K)"] = 3,
}
local NY_DROP_NAMES = {
  ny_aster = "แอสเทอร์ (ผนึก)",
  ny_epoch = "คทาสิ้นยุค",
  ny_dawn = "โล่รุ่งอรุณ",
  ore = "Ore",
  scroll_m = "Scroll (M)",
  scroll_l = "Scroll (L)",
  crest = "เหรียญตรา",
  elementkey = "กุญแจธาตุ",
}

local function getCommandRemote()
  local folder = ReplicatedStorage:FindFirstChild("ManhwaPixel")
  if not folder then return nil end
  return folder:FindFirstChild("Command")
end

local function eventStatusUpdate(text)
  if Controls.eventStatus then Controls.eventStatus.Text = text end
end

local function stopEvent(reason)
  if EventSys._stopping then return end
  EventSys._stopping = true
  local wasOn = EventSys.on
  EventSys.on = false
  EventSys.generation = EventSys.generation + 1
  if Controls.eventEnabled then pcall(function() Controls.eventEnabled.set(false) end) end
  EventSys._stopping = false
  if wasOn or reason then
    sysLast = "Event หยุด: " .. tostring(reason or "manual")
    eventStatusUpdate(string.format("สถานะอีเวนต์: หยุด (%s) | จบ %d รอบ (ชนะ %d) | Perfect %d / Good %d / Miss %d", tostring(reason or "manual"), EventSys.runs, EventSys.wins, EventSys.perfect, EventSys.good, EventSys.miss))
    dkNotify("หยุด Auto Event: " .. tostring(reason or "manual") .. " (จบ " .. EventSys.runs .. " รอบ)")
    if Settings.webhookEnabled and Settings.whEvent then
      sendWebhook("Auto Event หยุด", string.format("หยุด: %s\nจบ %d รอบ (ชนะ %d)\nPerfect %d / Good %d / Miss %d", tostring(reason or "manual"), EventSys.runs, EventSys.wins, EventSys.perfect, EventSys.good, EventSys.miss), 15158332)
    end
  end
  updateSysStatus()
end

local function computeTapTime(ny)
  if not ny or type(ny.startsAt) ~= "number" or type(ny.endsAt) ~= "number" then return nil end
  local period = tonumber(ny.period) or 0
  local target = tonumber(ny.target) or 0
  if period <= 0 then return nil end
  local base = ny.startsAt + (target / 360) * period
  local k = 0
  while base + k * period < ny.startsAt do k = k + 1 end
  local t = base + k * period
  local now = workspace:GetServerTimeNow()
  while t + period <= ny.endsAt and t < now + 0.08 do
    t = t + period
  end
  if t > ny.endsAt then return ny.endsAt - 0.05 end
  return t
end

local function nyTapOnce(client, battleId, serial)
  local cmd = getCommandRemote()
  if not cmd then return nil, "ไม่พบ Remote Command ของเกม" end
  local ok, res = pcall(function()
    return cmd:InvokeServer(HttpService:GenerateGUID(false), "NyeTap", { battleId = battleId, serial = serial })
  end)
  if not ok then return nil, tostring(res) end
  if type(res) == "table" and res.state and client and type(client.Apply) == "function" then
    pcall(function() client:Apply(res.state) end)
  end
  return res, nil
end

-- อ่านมุมเข็มจริงจากหน้าปัดของเกม (Hand.Rotation) เพื่อกดตรงจังหวะเป๊ะแบบเรียลไทม์
local function nyDialHandRotation(client)
  if not client or not client.gui then return nil end
  local dial = client.nyDial
  local shade = dial and dial.shade
  if not shade then
    local ok, g = pcall(function() return client.gui:FindFirstChild("NYClock", true) end)
    if ok then shade = g end
  end
  if not shade then return nil end
  local ok2, hand = pcall(function() return shade:FindFirstChild("Hand", true) end)
  if not ok2 or not hand then return nil end
  local ok3, rot = pcall(function() return hand.Rotation end)
  if ok3 and type(rot) == "number" then return rot end
  return nil
end

local function nyZoneFromAngle(angleDeg, target, green, gold)
  local d = (angleDeg - target + 180) % 360 - 180
  local a = math.abs(d)
  if green and a <= green then return "perfect" end
  if gold and a <= gold then return "good" end
  return "miss"
end

-- อ่านสีข้อความสถานะของเกม: เขียวอ่อน 51F3AD = perfect, เหลือง FFE268 = good (แยกเขียว/เหลืองได้แม้ปุ่ม STOP ใช้สีเดียวกัน)
local function nyZoneFromStatusColor(client, info)
  local st = nil
  if info and info.statusColor then
    st = info.statusColor
  elseif client then
    local okS, node = pcall(function()
      local dial = client.nyDial
      local shade = dial and dial.shade
      if not shade and client.gui then shade = client.gui:FindFirstChild("NYClock", true) end
      if not shade then return nil end
      return shade:FindFirstChild("Status", true)
    end)
    if okS and node then
      local okC, col = pcall(function() return node.TextColor3 end)
      if okC then st = col end
    end
  end
  if not st then return nil end
  local r, g, b = st.R, st.G, st.B
  -- perfect = 51F3AD (เขียวอมฟ้า: G สูงสุด, B สูงกว่า R มาก) / good = FFE268 (เหลือง: R สูงสุดใกล้ G)
  if g > r and b > r + 0.15 then return "perfect" end
  if r > 0.85 and g > 0.7 and b < 0.65 then return "good" end
  return nil
end

local function eventPerfectOnly()
  return Settings.eventPerfectOnly ~= false
end

local function nyRemainingOf(ny)
  if not ny then return 0 end
  if type(ny.remaining) == "number" then return ny.remaining end
  if type(ny.endsAt) == "number" then
    return math.max(0, ny.endsAt - workspace:GetServerTimeNow())
  end
  return 0
end

-- อ่านข้อมูลจากหน้าปัดเกมโดยตรง: ปุ่ม STOP / เข็ม / ข้อความสถานะ / เวลาที่เหลือ
local function nyDialInfo(client)
  local info = { shade = nil, button = nil, buttonText = nil, buttonInZone = false, handRot = nil, statusText = nil, statusColor = nil, remainText = nil }
  if not client or not client.gui then return info end
  local dial = client.nyDial
  local shade = dial and dial.shade
  if not shade then
    local ok, g = pcall(function() return client.gui:FindFirstChild("NYClock", true) end)
    if ok then shade = g end
  end
  info.shade = shade
  if not shade then return info end
  local okB, btn = pcall(function() return shade:FindFirstChild("StopClock", true) end)
  if okB then info.button = btn end
  if info.button then
    local okC, col = pcall(function() return info.button.BackgroundColor3 end)
    if okC and col then
      -- ปุ่มเป็นสีเขียว (078661) ตอนเข็มอยู่โซน perfect/good, สีน้ำเงิน (276EB4) ตอนอยู่นอกโซน
      info.buttonInZone = (col.G > col.B and col.G > col.R)
    end
    local okT, txt = pcall(function() return info.button.Text end)
    if okT then info.buttonText = txt end
  end
  local okH, hand = pcall(function() return shade:FindFirstChild("Hand", true) end)
  if okH and hand then
    local okR, rot = pcall(function() return hand.Rotation end)
    if okR and type(rot) == "number" then info.handRot = rot end
  end
  local okS, st = pcall(function() return shade:FindFirstChild("Status", true) end)
  if okS and st then
    local okST, t = pcall(function() return st.Text end)
    if okST then info.statusText = t end
    local okSC, c = pcall(function() return st.TextColor3 end)
    if okSC then info.statusColor = c end
  end
  local okRm, rm = pcall(function() return shade:FindFirstChild("Remaining", true) end)
  if okRm and rm then
    local okRT, t = pcall(function() return rm.Text end)
    if okRT and type(t) == "string" then
      info.remainText = tonumber(t:match("[%d%.]+"))
    end
  end
  return info
end

-- กดปุ่ม STOP บนหน้าปัดเกมจริง: ยิง InputBegan/MouseButton1Click connections + คลิกเมาส์จำลองตรงกลางปุ่ม
local function nyPressStopButton(client, info)
  local btn = info and info.button
  if not btn then
    local inf2 = nyDialInfo(client)
    btn = inf2 and inf2.button
  end
  if not btn then return false end
  local fakeInput = { UserInputType = Enum.UserInputType.MouseButton1 }
  pcall(function()
    if getconnections then
      local conns = getconnections(btn.InputBegan)
      if conns then
        for _, conn in ipairs(conns) do pcall(function() conn:Fire(fakeInput) end) end
      end
    end
  end)
  pcall(function()
    if getconnections then
      local conns2 = getconnections(btn.MouseButton1Click)
      if conns2 then
        for _, conn in ipairs(conns2) do pcall(function() conn:Fire(fakeInput) end) end
      end
    end
  end)
  pcall(function()
    local vim = game:GetService("VirtualInputManager")
    local p = btn.AbsolutePosition
    local s = btn.AbsoluteSize
    if s.X > 0 and s.Y > 0 then
      local cx, cy = p.X + s.X / 2, p.Y + s.Y / 2
      vim:SendMouseButtonEvent(cx, cy, 0, true, game, 1)
      task.wait(0.05)
      vim:SendMouseButtonEvent(cx, cy, 0, false, game, 1)
    end
  end)
  return true
end

local function runEventBattle(client, generation)
  local tier = EVENT_TIERS[Settings.eventTier] or 2
  local p = client.p
  local team = p and p.teams and p.teams[p.teamSlot]
  if type(team) ~= "table" or #team ~= 4 then
    return "error", "ทีมปัจจุบันมีไม่ครบ 4 คน (อีเวนต์ต้องใช้ทีม 4 คน) - จัดทีมก่อน"
  end
  local battleId = nil
  local already = client.b and client.b.mode == "ny_last_hour" and not client.b.done
  if already then
    battleId = client.b.id
  else
    local errMsg = nil
    pcall(function()
      client:Request("NyeStart", { tier = tier }, function() end, function(m) errMsg = tostring(m) end)
    end)
    local waited = 0
    while waited < 8 do
      task.wait(0.4)
      waited = waited + 0.4
      if not EventSys.on or EventSys.generation ~= generation then return "stopped", "stopped" end
      local b = client.b
      if b and b.mode == "ny_last_hour" then break end
      if errMsg then return "error", errMsg end
    end
    local battle = client.b
    if not battle or battle.mode ~= "ny_last_hour" then
      if errMsg then return "error", errMsg end
      return "error", "เริ่มอีเวนต์ไม่สำเร็จ (เซิร์ฟเวอร์ไม่ตอบ) - อาจปิดอีเวนต์แล้วหรือทีมไม่พร้อม"
    end
    battleId = battle.id
  end
  eventStatusUpdate(string.format("สถานะอีเวนต์: กำลังสู้กับเมริเดียน (โหมด %s) ...", tostring(Settings.eventTier)))
  -- v3.7: กดจากสูตรเวลาเกมโดยตรง นัดเวลากดตอนเข็มอยู่กลางโซนเขียว (target) เป๊ะ ๆ
  -- angle(t) = (t - startsAt) * 360 / period % 360  =>  เวลากดครั้งถัดไป = startsAt + (target/360)*period + k*period
  -- ไม่พึ่งการอ่านหน้าปัดเป็นหลัก (หน้าปัดอ่านไว้แค่ fallback/debug) กันอาการ "ไม่กดเลย"
  local planSerial = nil
  local planTime = nil
  local planKind = nil
  local countedSerial = nil
  local tappedSerial = nil
  local lastDebugAt = 0
  local guardStart = os.clock()
  local function doTap(c, bid, serial, kindLabel)
    if tappedSerial == serial then return end
    tappedSerial = serial
    local inf = nyDialInfo(c)
    nyPressStopButton(c, inf)
    local res, terr = nyTapOnce(c, bid, serial)
    if res and type(res) == "table" and res.ok and res.result then
      if res.result.accepted == false and res.result.reason == "ready" then
        tappedSerial = nil
        sysLast = "Event: กดเร็วไป (ready) รอจังหวะถัดไป"
        task.wait(0.15)
        return
      end
      if countedSerial ~= serial then
        countedSerial = serial
        local z = res.result.zone or res.result.result or res.result.outcome
        if z == "perfect" then
          EventSys.perfect = EventSys.perfect + 1
          sysLast = "Event: Perfect!"
        elseif z == "good" then
          EventSys.good = EventSys.good + 1
          sysLast = "Event: Good (" .. tostring(kindLabel) .. ")"
        elseif z == "miss" or z == "late" then
          EventSys.miss = EventSys.miss + 1
          sysLast = "Event: " .. tostring(z) .. " (" .. tostring(kindLabel) .. ")"
        else
          sysLast = "Event: กดแล้ว (" .. tostring(kindLabel) .. ")"
        end
        local bb = c and c.b
        eventStatusUpdate(string.format("สถานะอีเวนต์: ผนึก %d/3 | %s | Perfect %d / Good %d / Miss %d", tonumber(bb and bb.ny and bb.ny.completed or 0) + 1, sysLast, EventSys.perfect, EventSys.good, EventSys.miss))
        updateSysStatus()
      end
    elseif terr then
      tappedSerial = nil
      sysLast = "Event: กดไม่ผ่าน " .. tostring(terr)
      task.wait(0.15)
    end
  end
  while EventSys.on and EventSys.generation == generation do
    local c = findRunningClient() or client
    client = c
    local b = c.b
    if not b then break end
    if b.done then break end
    local dial = c.nyDial
    if dial and dial.battle then battleId = dial.battle end
    if not battleId then battleId = b.id end
    if b.id and battleId and b.mode == "ny_last_hour" and b.id ~= battleId and not dial then
      break
    end
    local ny = b.ny
    local serial = nil
    if dial and dial.serial ~= nil then serial = dial.serial end
    if serial == nil and ny then serial = ny.serial end
    local info = nyDialInfo(c)
    local remain = nyRemainingOf(ny)
    if (not remain or remain == 0) and info and info.remainText then remain = info.remainText end
    local now = workspace:GetServerTimeNow()
    local hasTiming = ny and type(ny.startsAt) == "number" and type(ny.endsAt) == "number" and type(ny.period) == "number" and ny.period > 0 and type(ny.target) == "number"
    local resolved = false
    if ny and ny.lastResult ~= nil and serial ~= nil and ny.feedbackSerial == serial then
      resolved = true
    end
    local perfectOnly = eventPerfectOnly()
    local tapKind = nil
    local targetTime = nil
    if serial ~= nil and not resolved and ny and ny.open then
      if hasTiming then
        -- เวลากลางโซนเขียวครั้งถัดไป (และครั้งก่อนหน้า เผื่อเปิดสวิตช์กลางไฟต์แล้วเข็มเลยมา)
        local period = ny.period
        local target = ny.target
        local base = ny.startsAt + (target / 360) * period
        local k = math.floor((now - base) / period)
        local cand = base + k * period
        if cand < now - 0.05 then cand = cand + period end
        local candPrev = cand - period
        if candPrev >= now - 0.05 and candPrev < cand then cand = candPrev end
        if planSerial ~= serial then
          planSerial = serial
          planTime = cand
          planKind = "perfect"
        end
        -- ถ้าแผนเดิมเลยกลางเขียวไปแล้วแต่ยังไม่ resolved ให้เลื่อนไปรอบเข็มถัดไป
        if planTime and now > planTime + 0.25 and now < ny.endsAt - 0.3 then
          planTime = planTime + period
        end
        if planTime and now >= planTime - 0.02 and now < ny.endsAt then
          tapKind = "perfect"
          targetTime = planTime
        elseif not perfectOnly and remain and remain > 0 and remain <= 0.9 and tappedSerial ~= serial then
          -- โหมดเขียว+เหลือง: ใกล้หมดเวลาแล้วยังไม่กด ให้กดกันพลาดไปเลย (เฉพาะเมื่อเปิดโหมดนี้)
          tapKind = "good-fallback"
          targetTime = now
        end
      else
        -- ไม่มีข้อมูลเวลาใน ny: fallback จากหน้าปัดเกม (สีข้อความสถานะ/มุมเข็ม) - โหมดเฉพาะเขียวใช้เฉพาะ perfect
        local uiZone = nyZoneFromStatusColor(c, info)
        local handRot = info and info.handRot or nil
        local zoneNow = nil
        if handRot ~= nil and ny and type(ny.target) == "number" then
          zoneNow = nyZoneFromAngle(handRot, ny.target, tonumber(ny.green), tonumber(ny.gold))
        end
        if perfectOnly then
          if uiZone == "perfect" or zoneNow == "perfect" then tapKind = "perfect-ui" end
        else
          if uiZone == "perfect" or zoneNow == "perfect" then
            tapKind = "perfect-ui"
          elseif uiZone == "good" or zoneNow == "good" or (info and info.buttonInZone) then
            tapKind = "good-ui"
          elseif remain and remain > 0 and remain <= 0.9 then
            tapKind = "good-fallback"
          end
        end
        targetTime = now
      end
    end
    if os.clock() - lastDebugAt > 1 then
      lastDebugAt = os.clock()
      local zoneTxt = "-"
      if hasTiming then
        local ang = math.max(0, now - ny.startsAt) * 360 / ny.period % 360
        zoneTxt = nyZoneFromAngle(ang, ny.target, tonumber(ny.green), tonumber(ny.gold))
      end
      local uiZoneDbg = nyZoneFromStatusColor(c, info)
      sysLast = string.format("Event: เหลือ %s วิ โซน=%s ui=%s แผน=%s", tostring(remain), tostring(zoneTxt), tostring(uiZoneDbg), tostring(planTime and string.format("%.2f", planTime - now) or "-"))
      eventStatusUpdate(string.format("สถานะอีเวนต์: ผนึก %d/3 | เหลือ %s วิ | โซนเวลา: %s | นัดกดเขียวอีก: %s วิ | เป้าหมาย: %s | Perfect %d / Good %d / Miss %d", tonumber(ny and ny.completed or 0) + 1, tostring(remain), tostring(zoneTxt), tostring(planTime and string.format("%.2f", math.max(0, planTime - now)) or "-"), perfectOnly and "เฉพาะเขียว" or "เขียว+เหลือง", EventSys.perfect, EventSys.good, EventSys.miss))
      updateSysStatus()
    end
    if tapKind and serial ~= nil and tappedSerial ~= serial then
      doTap(c, battleId, serial, tapKind)
    end
    if os.clock() - guardStart > 240 then break end
    -- หน่วงสั้น ๆ ตอนใกล้เวลานัดกด เพื่อให้กดตรงจังหวะที่สุด
    local sleepT = 0.03
    if planTime and serial ~= nil and planSerial == serial then
      local dt = planTime - now
      if dt > 0 and dt < 0.3 then sleepT = 0.005 end
    end
    task.wait(sleepT)
  end
  local w = 0
  while w < 10 do
    local c = findRunningClient() or client
    if c.b and c.b.id == battleId and c.b.done and c.result then break end
    task.wait(0.4)
    w = w + 0.4
  end
  local cc = findRunningClient() or client
  local result = cc.result
  local isWin = result and result.win == true
  local dropsText = ""
  local gotSecret = false
  if result and type(result.ny) == "table" and type(result.ny.drops) == "table" then
    local parts = {}
    for _, d in ipairs(result.ny.drops) do
      if type(d) == "table" then
        local k = d.key or d.keyFull or d.id or "?"
        local nm = NY_DROP_NAMES[k] or k
        local amt = d.amount or d.count or d.n
        table.insert(parts, amt and (nm .. " x" .. tostring(amt)) or nm)
        if k == "ny_aster" or k == "ny_epoch" or k == "ny_dawn" then gotSecret = true end
      end
    end
    dropsText = table.concat(parts, ", ")
  end
  if gotSecret and Settings.webhookEnabled and Settings.whEventSecret then
    sendWebhook("ได้ของ Secret จากอีเวนต์ชั่วโมงสุดท้าย!", string.format("โหมด: %s\nได้: %s\nPerfect %d / Good %d / Miss %d", tostring(Settings.eventTier), dropsText, EventSys.perfect, EventSys.good, EventSys.miss), 16753920)
  elseif Settings.webhookEnabled and Settings.whEvent then
    sendWebhook(isWin and "Auto Event ชนะเมริเดียน" or "Auto Event จบรอบ (แพ้)", string.format("โหมด: %s\nของที่ได้: %s\nจบ %d รอบ (แพ้)", tostring(Settings.eventTier), dropsText ~= "" and dropsText or "-", EventSys.runs + 1, EventSys.wins + (isWin and 1 or 0)), isWin and 3066993 or 15158332)
  end
  local c4 = findRunningClient() or client
  if c4.p and type(c4.p.nyPendingGear) == "table" and #c4.p.nyPendingGear > 0 then
    pcall(function() c4:Request("NyeClaim", {}, function() end, function() end) end)
    task.wait(1)
  end
  if isWin then return "win", dropsText end
  return "lose", dropsText
end

local function setAutoEvent(on)
  if not on then
    stopEvent("manual")
    return
  end
  EventSys.on = true
  EventSys.generation = EventSys.generation + 1
  local generation = EventSys.generation
  EventSys.runs = 0
  EventSys.wins = 0
  EventSys.perfect = 0
  EventSys.good = 0
  EventSys.miss = 0
  dkNotify("เปิด Auto Event ชั่วโมงสุดท้ายแล้ว (โหมด " .. tostring(Settings.eventTier) .. (eventPerfectOnly() and " / กดเฉพาะเขียว Perfect" or " / กดเขียว+เหลือง") .. ")")
  task.spawn(function()
    local client = waitForClientProfile(60)
    if not client or not client.p then
      dkNotify("Auto Event: ไม่พบ profile ของเกม - เข้าเกม ManhwaPixel ให้เรียบร้อย (เห็นหน้าหลักของเกม) แล้วเปิด Auto Event ใหม่อีกครั้ง")
      stopEvent("ไม่พบ profile")
      return
    end
    local consecErr = 0
    while EventSys.on and EventSys.generation == generation do
      client = findRunningClient() or client
      if not client or not client.p then
        task.wait(2)
      else
        local b = client.b
        if b and not b.done and b.mode ~= "ny_last_hour" then
          task.wait(1)
        else
          local outcome, info = runEventBattle(client, generation)
          if not EventSys.on or EventSys.generation ~= generation then return end
          if outcome == "stopped" then return end
          if outcome == "error" then
            consecErr = consecErr + 1
            sysLast = "Event: " .. tostring(info)
            dkNotify("Auto Event เริ่มไม่สำเร็จ: " .. tostring(info))
            updateSysStatus()
            if consecErr >= 3 then
              stopEvent(tostring(info))
              return
            end
            task.wait(3)
          else
            consecErr = 0
            EventSys.runs = EventSys.runs + 1
            if outcome == "win" then EventSys.wins = EventSys.wins + 1 end
            sysLast = string.format("Event จบรอบ: %s | %s", outcome == "win" and "ชนะ" or "แพ้", tostring(info) ~= "" and tostring(info) or "-")
            dkNotify(string.format("อีเวนต์จบรอบ (%s) | ของที่ได้: %s", outcome, tostring(info) ~= "" and tostring(info) or "-"))
            eventStatusUpdate(string.format("สถานะอีเวนต์: จบ %d รอบ (ชนะ %d) | Perfect %d / Good %d / Miss %d", EventSys.runs, EventSys.wins, EventSys.perfect, EventSys.good, EventSys.miss))
            updateSysStatus()
            local maxRuns = tonumber(Settings.eventMaxRuns) or 0
            if maxRuns > 0 and EventSys.runs >= maxRuns then
              stopEvent("ครบ " .. maxRuns .. " รอบ")
              return
            end
            if not Settings.eventLoop then
              stopEvent("จบ 1 รอบ (ปิดวนรอบอัตโนมัติ)")
              return
            end
            task.wait(2)
          end
        end
      end
    end
  end)
  updateSysStatus()
end


---------------------------------------------------------------- ตรวจ Level ขึ้นเพื่อแจ้ง Webhook
task.spawn(function()
	local lastLevel = nil
	while true do
		task.wait(10)
		local client = findRunningClient()
		if client and client.p and type(client.p.level) == "number" then
			if lastLevel ~= nil and client.p.level > lastLevel and Settings.webhookEnabled and Settings.whLevel then
				sendWebhook("Level Up!", string.format("เลเวล %d → %d", lastLevel, client.p.level), 3066993)
			end
			lastLevel = client.p.level
		end
	end
end)


---------------------------------------------------------------- หน้าต่างหลัก (เปิด/ย่อ/ขยาย/ปิด)
local gui = new("ScreenGui", { Name = "DKHUB", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 999 }, PlayerGui)
gui.Destroying:Connect(function()
	setAntiAFK(false)
	UltSys.on = false
	UltSys.generation = UltSys.generation + 1
	AwakenSys.on = false
	AwakenSys.generation = AwakenSys.generation + 1
	GearSys.on = false
	GearSys.generation = GearSys.generation + 1
	EquipSys.on = false
	EquipSys.generation = EquipSys.generation + 1
	SummonSys.on = false
	SummonSys.generation = SummonSys.generation + 1
	uninstallSummonCapture()
end)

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

local title = new("Frame", { Size = UDim2.new(1, 0, 0, 46), BackgroundTransparency = 1 }, main)
local logo = new("Frame", { Size = UDim2.fromOffset(36, 36), Position = UDim2.fromOffset(10, 5), BackgroundColor3 = T.white }, title)
round(logo, 10)
trackSolid(logo, "BackgroundColor3")
applyLogo(logo, 10)
logo.BackgroundTransparency = 1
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

-- ไอคอนตอนย่อ (ลากได้ / กดเพื่อเปิด)
local icon = new("TextButton", {
	Size = UDim2.fromOffset(56, 56), Position = UDim2.fromOffset(20, 20), BackgroundColor3 = T.bg,
	Text = "DK", Font = T.font, TextSize = 22, TextColor3 = T.white, AutoButtonColor = false, Visible = false,
}, gui)
round(icon, 16)
applyLogo(icon, 16)
icon.Text = ""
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

-- ปุ่ม RightShift: สลับเปิด/ย่อ
UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed then return end
	if input.KeyCode == Enum.KeyCode.RightShift then
		if main.Visible then
			minimizeUI()
		else
			openUI()
		end
	end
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
	if item.title == "สถานะฟาร์ม" then
		Controls.farmStatus = bodyLabel
		bodyLabel.Text = statusText
	elseif item.title == "สถานะระบบเสริม" then
		Controls.sysStatus = bodyLabel
	elseif item.title == "สถานะอีเวนต์" then
		Controls.eventStatus = bodyLabel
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

---------------------------------------------------------------- หน้าเว็บ/UI ทั้งหมด
local PAGES = {
	{ name = "หน้าหลัก", icon = "🏠", title = "หน้าหลัก", items = {
		{ type = "info", title = "ยินดีต้อนรับสู่ DKHUB", text = "GameId: " .. game.GameId .. "  |  PlaceId: " .. game.PlaceId },
		{ type = "info", title = "Auto Farm", text = "เปิดแท็บ Auto Farm เลือกโหมดฟาร์มแล้วกด START FARM\nย่อหน้าต่างด้วยปุ่ม – หรือ RightShift แล้วกดไอคอน DK เพื่อเปิดกลับ" },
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
		{ type = "dropdown", name = "ดีเลย์ระหว่างรอบ", options = { "2 วิ", "0 วิ", "5 วิ", "10 วิ" }, callback = function(value)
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
	{ group = "Features" },
	{ name = "Automation", icon = "🤖", title = "Automation", items = {
		{ type = "info", title = "ระบบอัตโนมัติของเกม", text = "ตัวเลือกเหล่านี้ส่งค่าไปที่ setting ของเกมจริง (server ตรวจค่าอีกชั้น)" },
		{ type = "toggle", id = "autoBattle", name = "AUTO BATTLE (เล่นรอบถัดไปเอง)", ready = true, callback = function(state)
			Settings.autoBattle = state
			local client = findRunningClient()
			if client then setGameSetting(client, "auto", state) end
		end },
		{ type = "toggle", id = "autoSalvage", name = "AUTO SALVAGE / แยกชิ้นส่วนอัตโนมัติ", ready = true, callback = function(state)
			Settings.autoSalvage = state
			if state then
				local client = findRunningClient()
				if client then
					local n = applyAutoSell(client)
					dkNotify("เปิด Auto Salvage แล้ว (ตั้งค่า AutoSell " .. n .. " รายการตามเกรดที่เลือกในแท็บ Auto+)")
				else
					dkNotify("เปิด Auto Salvage แล้ว (จะตั้งค่าให้ตอนเข้าเกมได้ profile)")
				end
			else
				dkNotify("ปิด Auto Salvage")
			end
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
	{ group = "ระบบเสริม v3" },
	{ name = "Auto+", icon = "⚡", title = "Auto+ (Ultimate / Awaken / หาของ / Summon)", items = {
		{ type = "info", title = "สถานะระบบเสริม", text = "ระบบเสริมยังไม่ทำงาน" },
		{ type = "info", title = "Auto Ultimate", text = "กดอัลติเองเมื่อพลังงานตัวฮันเตอร์เต็ม 100 (slot 1-4)\nถ้าเปิด AUTO BATTLE ของเกมอยู่ เกมจะใช้อัลติเองอยู่แล้ว สคริปต์จะไม่กดทับ" },
		{ type = "toggle", id = "autoUlt", name = "Auto Ultimate (อัลติอัตโนมัติ)", ready = true, callback = function(state)
			Settings.autoUlt = state
			setAutoUlt(state)
		end },
		{ type = "toggle", id = "autoAwaken", name = "Auto Awaken (ปลุกพลังอัตโนมัติ)", ready = true, callback = function(state)
			Settings.autoAwaken = state
			setAutoAwaken(state)
		end },
		{ type = "dropdown", name = "ขอบเขต Awaken", options = { "เฉพาะทีมปัจจุบัน", "ทุกตัวที่ปลุกได้" }, callback = function(value)
			Settings.awakenScope = value
		end },
		{ type = "button", name = "ปลุกตัวที่ปลุกได้เลย (ครั้งเดียว)", ready = true, callback = function()
			task.spawn(function()
				local client = getClient()
				if not client or not client.p then
					dkNotify("ยังไม่พบ profile ของเกม")
					return
				end
				local guard = 0
				while guard < 20 do
					guard = guard + 1
					local n = awakenSweep(client, "Awaken ทันที")
					if n <= 0 then break end
					client = findRunningClient() or client
				end
			end)
		end },
		{ type = "toggle", id = "autoGear", name = "Auto หาของ (ขายของที่ไม่ได้ใช้)", ready = true, callback = function(state)
			setAutoGear(state)
		end },
		{ type = "dropdown", name = "เกรดของที่จะขาย", options = { "ขายถึง Rare", "ไม่ขาย", "ขาย Common", "ขาย Common + Uncommon", "ขายถึง Epic" }, callback = function(value)
			Settings.gearSellGrade = value
			if value ~= "ไม่ขาย" then
				local client = findRunningClient()
				if client then applyAutoSell(client) end
			end
		end },
		{ type = "toggle", name = "กันของเกรด S / X (ไม่ขายของแรง)", ready = true, callback = function(state)
			Settings.gearProtectSX = state
		end },
		{ type = "button", name = "ขายของที่ไม่ได้ใช้ตอนนี้", ready = true, callback = function()
			task.spawn(function()
				local client = getClient()
				if client then sellUnequippedNow(client) end
			end)
		end },
		{ type = "toggle", id = "autoEquip", name = "Auto Equip Best (วนตรวจทุก 30 วิ)", ready = true, callback = function(state)
			Settings.autoEquip = state
			setAutoEquip(state)
		end },
		{ type = "dropdown", name = "โหมด Auto Equip Best", options = { "เฉพาะของสวมใส่", "ทีม + ของสวมใส่", "เฉพาะทีม" }, callback = function(value)
			Settings.equipMode = value
		end },
		{ type = "button", name = "Auto Equip Best ตอนนี้", ready = true, callback = function()
			task.spawn(function()
				local client = getClient()
				if client then equipBestNow(client) end
			end)
		end },
		{ type = "toggle", id = "summonEnabled", name = "Auto Summon (สุ่มอัตโนมัติ)", ready = true, callback = function(state)
			setAutoSummon(state)
		end },
		{ type = "dropdown", name = "Tier การสุ่ม", options = { "NORMAL (100 Gems/ครั้ง)", "GOLD (1,500 Gems/ครั้ง)", "DIAMOND (7,500 Gems/ครั้ง)" }, callback = function(value)
			Settings.summonTier = value
		end },
		{ type = "dropdown", name = "จำนวนต่อครั้ง", options = { "x10", "x1", "x50" }, callback = function(value)
			Settings.summonCount = value
		end },
		{ type = "toggle", name = "ใช้ Free Summon รายวันก่อน (x10 ฟรี)", ready = true, callback = function(state)
			Settings.summonFree = state
		end },
		{ type = "toggle", name = "สุ่มฟรีอย่างเดียว (ไม่เสีย Gems)", ready = true, callback = function(state)
			Settings.summonFreeOnly = state
		end },
		{ type = "toggle", name = "หยุดเมื่อได้ DIVINE", ready = true, callback = function(state)
			Settings.summonStopDivine = state
		end },
		{ type = "toggle", name = "หยุดเมื่อได้ MYTHIC ขึ้นไป", ready = true, callback = function(state)
			Settings.summonStopMythic = state
		end },
	} },
	{ name = "Webhook", icon = "🔔", title = "Discord Webhook", items = {
		{ type = "info", title = "วิธีตั้ง Webhook", text = "เปิด Discord → ตั้งค่าเซิร์ฟเวอร์/แชท → Integrations → Webhooks → New Webhook → Copy URL แล้ววางในช่องด้านล่าง\nสคริปต์จะส่งแจ้งเตือนเข้าแชทนั้นให้ (ผลฟาร์ม, สุ่มได้ตัวหายาก, Awaken, เลเวลอัพ)" },
		{ type = "toggle", id = "webhookEnabled", name = "เปิด Discord Webhook", ready = true, callback = function(state)
			Settings.webhookEnabled = state
			if state then
				if Controls.webhookUrl then Settings.webhookUrl = Controls.webhookUrl.Text end
				dkNotify(Settings.webhookUrl ~= "" and "เปิด Webhook แล้ว" or "เปิด Webhook แล้ว แต่ยังไม่ได้วาง URL")
			else
				dkNotify("ปิด Webhook แล้ว")
			end
		end },
		{ type = "textbox", id = "webhookUrl", name = "Webhook URL", placeholder = "https://discord.com/api/webhooks/..." },
		{ type = "toggle", name = "แจ้งผลฟาร์มทุกรอบ + สรุปตอนหยุด", ready = true, callback = function(state)
			Settings.whFarm = state
		end },
		{ type = "toggle", name = "แจ้งเมื่อสุ่มได้ MYTHIC ขึ้นไป / DIVINE", ready = true, callback = function(state)
			Settings.whRare = state
		end },
		{ type = "toggle", name = "แจ้งเมื่อ Awaken สำเร็จ", ready = true, callback = function(state)
			Settings.whAwaken = state
		end },
		{ type = "toggle", name = "แจ้งเมื่อเลเวลอัพ", ready = true, callback = function(state)
			Settings.whLevel = state
		end },
		{ type = "button", name = "ส่งข้อความทดสอบ Webhook", ready = true, callback = function()
			if Controls.webhookUrl then Settings.webhookUrl = Controls.webhookUrl.Text end
			if tostring(Settings.webhookUrl or "") == "" then
				dkNotify("ยังไม่ได้วาง Webhook URL")
				return
			end
			local prev = Settings.webhookEnabled
			Settings.webhookEnabled = true
			sendWebhook("ทดสอบ Webhook", "DKHUB ManhwaPixel Auto Farm v3 เชื่อมต่อ Webhook สำเร็จ!", 3066993)
			task.delay(2, function() Settings.webhookEnabled = prev end)
			dkNotify("ส่งข้อความทดสอบแล้ว เช็คใน Discord ได้เลย")
		end },
	} },
  { name = "Event", icon = "⏰", title = "Auto Event ชั่วโมงสุดท้าย (NY Last Hour)", items = {
    { type = "info", title = "สถานะอีเวนต์", text = "สถานะอีเวนต์: ยังไม่ทำงาน (ต้องมีทีม 4 คนในทีมปัจจุบัน)" },
    { type = "info", title = "อีเวนต์ชั่วโมงสุดท้าย", text = "บอสเมริเดียน (MERIDIAN) กดหยุดเข็มตรงโซนเขียว (Perfect) / เหลือง (Good) 3 ผนึกให้ครบ\nชนะได้ของเสริม 1 ชิ้นแน่นอน + ลุ้น Secret: แอสเทอร์ผนึก / คทาสิ้นยุค / โล่รุ่งอรุณ\nต้องใช้ทีม 4 คน และอีเวนต์ต้องเปิดอยู่ (เหลือเวลาตามที่เกมกำหนด)" },
    { type = "toggle", id = "eventEnabled", name = "Auto Event (กดเข็มอัตโนมัติ + วนรอบ)", ready = true, callback = function(state)
      Settings.eventEnabled = state
      setAutoEvent(state)
    end },
    { type = "toggle", id = "eventPerfectOnly", name = "กดเฉพาะโซนเขียว (Perfect) ไม่กดเหลือง", ready = true, callback = function(state)
      Settings.eventPerfectOnly = state
    end },
    { type = "dropdown", name = "โหมดอีเวนต์", options = { "ราตรี (375K)", "ฝึกซ้อม (200K)", "เที่ยงคืน (525K)" }, callback = function(value)
      Settings.eventTier = value
    end },
    { type = "dropdown", name = "จำนวนรอบสูงสุด (อีเวนต์)", options = { "ไม่จำกัด", "10 รอบ", "25 รอบ", "50 รอบ", "100 รอบ" }, callback = function(value)
      local map = { ["ไม่จำกัด"] = 0, ["10 รอบ"] = 10, ["25 รอบ"] = 25, ["50 รอบ"] = 50, ["100 รอบ"] = 100 }
      Settings.eventMaxRuns = map[value] or 0
    end },
    { type = "toggle", name = "วนรอบอัตโนมัติ (จบแล้วเริ่มใหม่ทันที)", ready = true, callback = function(state)
      Settings.eventLoop = state
    end },
    { type = "toggle", name = "แจ้ง Webhook ทุกรอบที่จบอีเวนต์", ready = true, callback = function(state)
      Settings.whEvent = state
    end },
    { type = "toggle", name = "แจ้ง Webhook พิเศษเมื่อได้ Secret", ready = true, callback = function(state)
      Settings.whEventSecret = state
    end },
    { type = "button", name = "รับของค้างจากอีเวนต์ (NyeClaim)", ready = true, callback = function()
      local client = getClient()
      if client then
        pcall(function() client:Request("NyeClaim", {}, function() dkNotify("รับของค้างสำเร็จ") end, function(m) dkNotify("รับของค้างไม่สำเร็จ: " .. tostring(m)) end) end)
      else
        dkNotify("ไม่พบ GameClient ของเกม")
      end
    end },
  } },
	{ name = "Discord", icon = "💬", title = "Discord", items = {
		{ type = "info", title = "เข้าร่วมชุมชน DKHUB", text = "แจ้งปัญหา ขอฟีเจอร์ และติดตามข่าวสารได้ที่ Discord" },
		{ type = "textbox", id = "discordLink", name = "ลิงก์ Discord", text = DISCORD_LINK, readonly = true },
		{ type = "button", name = "คัดลอกลิงก์", ready = true, callback = function() copyText(DISCORD_LINK) end },
	} },
	{ group = "ระบบ" },
	{ name = "Setting", icon = "⚙", title = "Setting", items = {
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
	} },
}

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
showPage("Auto Farm")
if not pageFrames["Auto Farm"] then
	showPage(first)
end
tween(mainScale, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)

-- โหลดโมดูลเกมไว้เบื้องหลังหลัง UI ขึ้นแล้ว (กด START จะได้เร็วขึ้น)
task.delay(1, function()
	pcall(loadGameModules)
end)

local env = getEnv()
if type(env) == "table" then
	env._DKAutoFarm = {
		Start = startFarm,
		Stop = function() stopFarm("api") end,
		Settings = Settings,
		Farm = Farm,
		Ult = UltSys,
		Awaken = AwakenSys,
		Gear = GearSys,
		SummonState = SummonSys,
		Webhook = sendWebhook,
		SetAutoUlt = setAutoUlt,
		SetAutoAwaken = setAutoAwaken,
		SetAutoGear = setAutoGear,
		SetAutoEquip = setAutoEquip,
		SetAutoSummon = setAutoSummon,
		Event = EventSys,
		SetAutoEvent = setAutoEvent,
		Client = findRunningClient(),
		FindClient = findRunningClient,
		WaitClient = waitForClientProfile,
	}
end
print("[DKAutoFarm] UI ready -- แท็บ Auto Farm พร้อมใช้งาน (RightShift เปิด/ย่อ)")
