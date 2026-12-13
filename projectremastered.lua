-- AutoFarm v7 (giao diện kiểu hub: sidebar trái, công tắc, thanh trượt, dropdown)
-- Main: Auto Chest, Auto Farm Level (đọc level từ TextLabel "Lv. N" -> chọn quest theo LEVEL_QUESTS -> dò Number -> farm),
--       dropdown Attack Mode (Fast / Super Fast / Legit), dropdown Weapon (+ Weapon 2 khi Super), Height, Attack delay
-- Visual: ESP Player / Chest / Enemies, Fullbright
-- Player: chọn người chơi (dropdown), Refresh, Spectate, TP tức thời / bay tới, Walk Speed, Jump Power
-- Teleport: TP đảo / NPC     Stats: cộng điểm     Misc: Rejoin, Server Hop, Anti AFK, Auto Execute, Save settings
-- Ngôn ngữ: góc dưới trái menu (English mặc định, Tiếng Việt)

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local TeleportService = game:GetService("TeleportService")
local HttpService = game:GetService("HttpService")
local VirtualUser = game:GetService("VirtualUser")

local player = Players.LocalPlayer

-- ================= CONFIG =================
-- Auto Execute (tab Misc): đoạn mã này được đưa vào hàng đợi chạy lại sau khi đổi server / rejoin.
-- Dán dòng chạy script của bạn vào giữa [==[ ]==], ví dụ link GitHub raw:
--   loadstring(game:HttpGet("https://raw.githubusercontent.com/USER/REPO/main/AutoFarm.lua"))()
local AUTO_EXECUTE_SCRIPT = [==[
loadstring(game:HttpGet("https://raw.githubusercontent.com/skibidioile761/minhdz/refs/heads/main/projectremastered.lua"))()
]==]
local WEAPON_ARGS = {            -- số gửi vào Remote:FireServer(...) theo tên vũ khí
	["Combat"] = { 5 },
	["Ice-Ice"] = { 3 },
}
local DEFAULT_ARGS = { 1 }       -- vũ khí không có trong bảng trên
local LEGIT_DELAY = 0.06         -- delay Legit Attack (spam click)
local KILLS_FOR_QUEST = 5        -- số kill mặc định nếu không tự xác định được
local CHEST_NAMES = { "Chest1", "Chest2", "Chest3" }
local CHEST_INTERVAL = 0.6       -- chu kỳ chạm rương (giây)
local BLUR_SIZE = 8              -- độ mờ nền khi mở menu
local BOSS_NUMBER = 3            -- Number này là boss
local BOSS_WAIT = 0.9            -- giây không thấy boss -> tụt xuống Number BOSS_NUMBER-1
local ISLAND_HEIGHT = 150        -- TP đảo: độ cao dự phòng nếu không dò được mặt đất
local ISLAND_RAY_UP = 600        -- TP đảo: bắn tia từ độ cao này xuống để tìm mặt đảo
local PROBE_MAX = 3              -- Auto Level: thử Number 1..PROBE_MAX cho mỗi bảng quest
local TP_SPEED = 300             -- tốc độ bay khi TP đảo/NPC (studs/giây)
local STAT_NAMES = { "Melee", "Defense", "Sword", "Gun", "Blox Fruits" } -- tên gửi lên RequestAddStat
local STAT_LABELS = { ["Demon Fruit"] = "Blox Fruits" }                    -- tên hiển thị trong menu
local STAT_INTERVAL = 1          -- Auto Stat: chu kỳ kiểm tra điểm còn lại (giây)

-- Auto Level: { level tối thiểu, tên quest (Table) }, xếp tăng dần theo level.
-- Script chọn quest cuối cùng có level tối thiểu <= level hiện tại; nếu server từ chối
-- thì thử quest thấp hơn kế tiếp (tối đa LEVEL_TRIES quest). Bảng viết từ trí nhớ: sửa cho đúng game của bạn.
local LEVEL_QUESTS = {
	{ 0,   "BanditQuest1" },
	{ 15,  "JungleQuest" },
	{ 30,  "BuggyQuest1" },
	{ 60,  "DesertQuest" },
	{ 90,  "SnowQuest" },
	{ 120, "MarineQuest2" },
	{ 150, "SkyQuest" },
	{ 190, "PrisonerQuest" },
	{ 225, "ColosseumQuest" },
	{ 300, "MagmaQuest" },
	{ 375, "FishmanQuest" },
	{ 450, "SkyExp1Quest" },
	{ 525, "SkyExp2Quest" },
	{ 625, "FountainQuest" },
}
local LEVEL_TRIES = 3               -- Auto Level: số quest thử tối đa khi server từ chối
local LEVEL_CHECK = 1               -- Auto Level: chu kỳ đọc level (giây)

-- ==========================================

-- ảnh nút mở menu (JPEG 128x128 mã hoá base64)
local FAB_IMAGE_B64 = table.concat({
	"/9j/4AAQSkZJRgABAQAAAQABAAD/2wBDAAUDBAQEAwUEBAQFBQUGBwwIBwcHBw8LCwkMEQ8SEhEPERETFhwXExQaFRERGCEYGh0d",
	"Hx8fExciJCIeJBweHx7/2wBDAQUFBQcGBw4ICA4eFBEUHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4e",
	"Hh4eHh4eHh7/wAARCACAAIADASIAAhEBAxEB/8QAHwAAAQUBAQEBAQEAAAAAAAAAAAECAwQFBgcICQoL/8QAtRAAAgEDAwIEAwUF",
	"BAQAAAF9AQIDAAQRBRIhMUEGE1FhByJxFDKBkaEII0KxwRVS0fAkM2JyggkKFhcYGRolJicoKSo0NTY3ODk6Q0RFRkdISUpTVFVW",
	"V1hZWmNkZWZnaGlqc3R1dnd4eXqDhIWGh4iJipKTlJWWl5iZmqKjpKWmp6ipqrKztLW2t7i5usLDxMXGx8jJytLT1NXW19jZ2uHi",
	"4+Tl5ufo6erx8vP09fb3+Pn6/8QAHwEAAwEBAQEBAQEBAQAAAAAAAAECAwQFBgcICQoL/8QAtREAAgECBAQDBAcFBAQAAQJ3AAEC",
	"AxEEBSExBhJBUQdhcRMiMoEIFEKRobHBCSMzUvAVYnLRChYkNOEl8RcYGRomJygpKjU2Nzg5OkNERUZHSElKU1RVVldYWVpjZGVm",
	"Z2hpanN0dXZ3eHl6goOEhYaHiImKkpOUlZaXmJmaoqOkpaanqKmqsrO0tba3uLm6wsPExcbHyMnK0tPU1dbX2Nna4uPk5ebn6Onq",
	"8vP09fb3+Pn6/9oADAMBAAIRAxEAPwD5rWTA+Y89zSCYc+lQseRnBGK7f4U+AL3xrfOWb7NpsGPOmx1/2V9TTlTS1ZtFPZHOaTYa",
	"hq1wLbS7GW4lI5Ea5xXqHhP4Ja1fRJPq99FYIesYG569g8MeGdO0OwWw0W0SCNfvykfNIfUmtU/aLcYHPvXJN9jrhRSWpw+nfBTw",
	"vAo+03F1dH1LBR+lXD8IfCu8lEmUHtu/rXYWuoRD5ZnOa0IZopACjhhXM+ZGyhFaWPHPE3wUhEbzaBdOzkf6mTnP0NcDB4el0vWD",
	"4e8UWj2S3fyxTOuBG/8ACwPcetfVlpJGlwu8jrXQeKPB3hrxz4dW0vYoZWUfup0xvib6/wBK83HYqVBKUloTUhGx8F+L/DWpeHdW",
	"k0zUYykifMjY4dezA9wa3/ht8Mn8Y6Tc6pca1b6bbW8mwmRc817x4n8GQa34fvfCHii4t7XXdEiL6fqEpCrcQdsn9K8X8DeK7Pwv",
	"4e1vS7yWIv5pMKshdJG9uxGal1cVWoSjQXvq2vl3Kw1OjKp+8ehA3wQ8SSa5eWMF3Zm1ttp+1O+1GDDINYF38LvE8fi+TwzBapdX",
	"aIJC0ZygU9Dmu48GfFaOWLVR4maMiZVMcYU7SFHCjFa2ieONLi1LXr3TNWjhurgRlZ7nnCgcgfT0rF1M1pSalG+mmmlztjhMHVip",
	"RlbU8R1Pwnr1hr82hvpszXsXLRxqWOPXjtWLJb3EQYPEy4OOR3r6Y8GazY6x4vl8ZxXReVIzbSIVxuUD7/41evtS0C78J6faS6fp",
	"T2ZZTdNJhXU7vz5Na/2niqbUZUW9r77ieURlHmjPTofOWgWmnXNmkFzBm4mm2NIc/ulPRvzrG1GzudI1aS1lzHPBJ1Ht0Ir6Nh8V",
	"aR4c0vxHZR6RpbxwkSQCFQc+YOmT6V4r4pZNa0mLWsBLyFxBcoerD+Bh+HFexhcTiK91OnyqNjy8Tg40NU7tlfw5pNzresW9jbgl",
	"pSAxxwozya+u/BOhwaLoFvpdhGqIijcR/Ee5NeN/BHQRb239rTDMsvCZ7LX0DohRdm4jAFehial3ZGlOnyq7NGGBY41QAYAqO6jD",
	"IQBirJ9e1MYbge9cyKbZzVxYb3JTOfSssXsEEM08k5t44WKuZPl5HpmvPfHHjjXF8TSpaSvZpauUCDvj19a3PHrXOs/Cy21SZg0x",
	"CSSFRjPOKTpkKte6RWT4kabF4jMphnki2+X527t/u17H8GH06303UL7TL6a8t7l/N8tmyIz6D0r5Ij6ZPWvcP2ULuc+IdQ01t5tZ",
	"ogx/ugivPzfD+0wsox3MqVZyn7xu/tcW8c+h+GNTaMxme78iXBxuTrg+1eI61/Z11c2Onz2EIthKWygwMAcA19K/tTaLJ4g8AWem",
	"6NC893b3KyReXztwO9fM9h8N/HuoahDEUWJ92R5gIXPTBPavp+F85y7LMM8PidZaf8E6KXMouVtCGJvC6XlwI7KJI12huONwOaju",
	"IdFOmXqixiLTOX3AcjnoK6nV/gN8Q49Hn1C8NlGI8ExRPvcgd68z1HStXsJGWSdiQeQUNe9T41yWtVlTpx5kvJI0U21ojsbHXrTT",
	"buLyrWKGNk8tVVcHAGcn1qg+saTeQyXJsQzTT9+2D1rhL577zhM8h3KPlGOlUftdzHCYUkIBOSK1XEuEUmo0rx+RLrzWh6JqF/ZT",
	"yXMktpDK2xUG0dvXFcZ47nhnvYmiQREqAyrwDjpWTHeXSxsRKwDHbk96qySSSy7pXLHjk1xZnn9LF0HShT5WzCpUclqfTHgcLDpV",
	"vGuAFQDArvbLUAgQZ+teZ+ELxDbIM4IGDXVxyZwQelfLT3Oxx0R6ZZzCe3Vx6Uy7ineWF4bjylRsuuM7x6Vw03is6HodzdSAOYUy",
	"qnuewrnfCPxYudS19bbUYoooJvlj2/wt2zSSOapLldix8Qx4Di12VdTinW+bDSGHPP1rV0fWvC3iPRm8PWbeXGI9ixONpI9q8o+I",
	"Jvn8WXst9GY3dyVB6be2KZ4H068vvEEDWsjQrCfMlmHARR1pSjpc541Hz2sdvdfCmCO8SWLUmFmDmRWX5gPQV638L/DItRstI/sV",
	"kQFwB88v1NV/D9uby1XUrlG+z5xbow/1mP4jXVaNqMVpK13fTpFbwqTjoBXnYmFRwudcVFX5UdlPZ2VrZFp9ixxrlmc4AHrXgPjj",
	"406Fb6vc6V4YljmkHyTTj7g57eteY/tK/H298TTz+F/C8z2+lRsUnnQ4M57gH+7XiPh1mt7gTThlRhgE9zXBg8mhKsq9Z69ERCrK",
	"L7n6F/Cbxdb+LPD4jldXu4RtlH94etcF8Y/hvtmk1PTLXzIZMmRFH3D6/SvMfgP4gudG1u3u45i0JIV1H8SnrX19bvb6lYLKm2SK",
	"VcjPoa8bN8C8DivbYY25+SXOtmfAXi3w5JalmKEEe1cHfWvlu2VAb1r7O+MXw6d0kvNOhUwHmRe6n/CvnHxJ4UmWZ1aBlKn0r3cp",
	"zSGJp3b16o1nSVRc0Dy2UEpjPfoKhC4P0IrpL7R5YsnyioDYzTNP8OanqVwsWn6fcXTscYijLV7Lr04x5pOyOGUGjtvC2rBfLYP2",
	"5r0XT9TjkiU7hmvB9Nu3t3BXP+0K6zTNfIQYbNepi8HKnK62O2Mro9R1C0s9Tsp7eYuUnxuw3Qjpiue0DwdZadqi3k92ZUjbdGnT",
	"865+bxDK9uYluHibOQy9ayvGHiC7ms4RbzSAg/vChxmuFQZFSEbXseua/baV4iliW7dQ8fAZHwcUzQLbTJ/FWneB/DSuWvZw17MT",
	"kiNeSM184nXL+OcPb3EqyZ4O416b8DvHsPgrxU3iTV7W4udsJV3SMnGevNDSXxMyg+dNqOp9yz6Bp62ENsqqkNumOPQV88fHCHxV",
	"4imPhbwTYXLxSn/SblQQu3+6DUvif9qPwtc6VJDp9ne73X5lYAZ9s9hWJ4N+MnxB8dakuleEtFtrS3QfvZghKxr6k+tebmNTEKK+",
	"rpfMworpJnmVv8MrfQNOk1HUUbULy3uDDPaIDhMdye1VfEugQ3umamtk8Je0hF0ixjjjG5R9Af0r6P0mOz0nWJLXWE84X8bfbGC5",
	"LuepryDWbEaJ4v1KNrOS3sri2m8kuMb1KHnFcWHqzbU57n0M6EY0nBLdbnm3w215rC9j8yQ+WWAxnpX2d8G/FSzQJplyWAcAxFjx",
	"n0r4M8Pg/bThGZQxAx69q9s8EatqUV9CDdyAxbSoU8DFdmZ0oVI6nhYaV4uEj7WureOeJkdQwIwQR1rzTxn8NrLUpC9iyQuT8yEg",
	"AV2ng7WH1Hw3BfXSGJgnzlhjOO9eUWfxGV/GmqQySBbO6cpBI3PlsOAfoa+Rw+Gg6/NF2a3sbYeFW7UOhd0b4I+GoZftGuSm+IO4",
	"Qqdqfj61z/xP+JHhL4eWcmleFdOsmvgNuIUG2M+5711VxrN84YGRTng4HWuI8Q+FPDmq7mvNKtyzcllGDmqeCVWvzYiblFdNjvhg",
	"qktW9T5TlAWdMMo4pZZGhZWVsA9aJ428xJAucDmnSIssY4OBzX7oqfuo5eURr948O2Dgcc08Xu8bi2N341i6hK5kKEYC9PpT7J/N",
	"jMWcOvK+/tXg4r3pOEFZmVHEx9ryy2OhsYNPaYMYgzepFeueB5dP1HRX0m6hiPy7SNoG5TXiFpcmNwG4rrdD1WSCWOaGTY69Dmvl",
	"8VTm3aW59PhlBKyR3GjfATS73XxPdavJHpzPu8lE+bGema+s/A3hzwt4W8NLpvh+1gtoFT5iuNzH1J7mvnbwf4sjv4FQzCO4TqpP",
	"X6V3WneIJoVKmYgN71xe3ntI48TlcZvmhoS6spm8X4ADRoDgn61ifGPQ21e0smtQPtKo0I+jYH8s1sXWrWVsRcORJI33VHJY+lbH",
	"hLT59b122ubsBIYGEhXsT2Fb4ehdOrU0ijlxuI9nFQ6nn3iH4VeFvD3w0F1cKLC9VN8khGTK+PlT2yau/A34YSlE8ReJUNta8NBb",
	"SHBYdi3oK9e8evoFhHNrviS7jGmWYEnkuu5dy9Gx3PpXyN8dPinqnjW9lOi317ZaPEMRQI5TzMfxNj+VeTgsPis6qyw+CdoLVzf5",
	"I8mN9WfS3xW8eaNpmgXGjaVf28l86eWIoWB8tT346V8+PK2M5JPrXnvwylQw3crzPJcNINxdsnFds0y7eDShlKy6Tpptvq2e3gIr",
	"2Sl3PQvA3iVrqE6fdyZmj+4T/EtdHPNkE57V4gLyS0ukuIHKuhyCK9I0HW01XTlmVgJBxIvoa0lS6np0op6HzepLquzgjg02QNG5",
	"Xor9PrUrLtkUrgZ601wzyGPjGMjIr9tVPS54LWhi3u6WXYU2ugwfeqinaCwYhgeK1LuKVJzNIUIHocGs2YB2Z1456V8ti4OM2+p4",
	"lWNpGjDeWtyirODFIBy46GpIbxLdvluFZQaxijBd2Dj1pAOelctaftVapFX7m9LMK9NWTOvtfE0VsQytJuHQrxXoXw98TXniC5Wx",
	"iu7h5mOFhVdzEevsK8r8E6CfEWuR6cLhYARkuwr6hf4bpoS+HNa8JWaw3VvIv9ozxvt3wAfNx3rhnhqVOPtJR0N/7VxUl8Whr+GP",
	"C16l4st+2X/5Zxk5P4+ldjq3iS18ILZafDA11qV82yCIHGT9a5zVPir4QsWaHQ0fULvoQgySfSsC/wDBXjH4honiOXUf7Hvrc+Zp",
	"8fVVHo1efmFFYxezk7R7L9Tn9pK/MztvA+dauvFEfinFxcsAj2spysSY4AFfHnjI29h4hvbWxQR2yTuEXrhc9K948FazqHgfX/Ee",
	"keIWbVdVniMkl3A+UUBCTnPpXzhrl79v1Se57O7MPxNelkf+yRnCGmyBVHqxmjXx0vVxIrYhk4au7W/DchuK82uE3Q+45FbnhzUP",
	"OtxbyN+8Tp7ipzOgqn7xLU9DLcTyy5Hszq5boMOtV08S3miPuspAJH4IYZGPpVRn2gsTgAZNYLF729JHIzxXkQpp7nvNtbFwfMvG",
	"agvX8mMSt296nGQOMYrH1m2vp3DfL5SdAGr9exblRg5QR4dWo4x03KN1LHNJvIdXz13Z/SoHuXA+aONwOhAxSH5WxICtKqxsfvV8",
	"fUqTk3fc8eTbepJHcQTxMsoMTAdhwaa6xrjZIH47VLZeTDKRIgaNxtY9x71HLaGO7ES4O4/K3Yg1jObkrNfMTXMtSSxu5rO5Se3l",
	"eN1OcqcGvTvEXxm1+60TT9P0m8nsxEjR3H/TQEYryqaNoZWjccqcGlxnFTD4XHoxJW0O58M6ykEgHCljkleDn619bfB/WkPwzWU7",
	"iyOUDM2SSemK+GbV2jcYNfR/7NXiGLUJ4dDupiCj70Qt8pPTNcGJpRpyjUtp1OmMueLizsP2kbbRNG+FjX7xLBrF/MBDInDvxhsn",
	"uMV8iCvYf2rvGq+IvHn9i2b50/Rl+zpg8PJ/Ef6V49Gc1204Jarqc6uOHIqrG72t4sqnGDn8KtpjOKbNErjGOe1aOKloy7tO6Ogv",
	"bpW0zzEOfMAxUeheWkiOcZzXNfaLiNPIDEqp4B7VLHfzwgcV5U8DJXSPbpZpCy5kaurNNFBugcLu6n0rClmuHPzyMfxq/rdyJGVV",
	"B2gZ+prMG89FP5V9TmuNVer7j0R41espS0Y1txPINOWDIzjH0qe3jLSASZVSeTitiOTT4gEQPgd9vWvK50nqZRcW9WZYSBo1XLRu",
	"B1PINMnDrGEl6j7jDpWncmxkHyEg/wC0hFZ8rFAUCMyelOShumNuK6jLiQXECu3+tQYY/wB4VDGflxTTlWygfHcEUi7h0U/lWaaR",
	"PMu5OpIYH3rc0HW7vQb1dRspTHMg+Ug96wUDN2NSuS+F2khfanLlkrMalbqS3VzLeXct1cOXlmcu7HuTSRmocEEcH8qlWqVkguiV",
	"OOaWRwiFz26U1OlMuCGCx++TVQa3HdDYVH3yMs1PcLjkUEgCoTvlbaoOKhsnmR//2Q=="
})

-- ghi ảnh ra file rồi lấy asset; trả về nil nếu executor không hỗ trợ
local function loadFabImage()
	local getAsset = getcustomasset or getsynasset
	if not (getAsset and writefile) then return nil end
	local ok, asset = pcall(function()
		local chars = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
		local out, acc, bits = {}, 0, 0
		for c in FAB_IMAGE_B64:gmatch("[%w%+/]") do
			acc = acc * 64 + chars:find(c, 1, true) - 1
			bits = bits + 6
			if bits >= 8 then
				bits = bits - 8
				out[#out + 1] = string.char(math.floor(acc / 2 ^ bits) % 256)
				acc = acc % 2 ^ bits
			end
		end
		writefile("MinhDz_menu.jpg", table.concat(out))
		return getAsset("MinhDz_menu.jpg")
	end)
	return ok and asset or nil
end

-- ================= STATE =================
local farming, aura, legitAttack, autoChest = false, false, false, false
local farmMode = "level"          -- đang chạy: level | near | candy | mas_level | mas_near | mas_best
local mainFarmMode = "level"      -- chế độ chọn ở tab Main
local attackMode = "fast"          -- "fast" (gửi remote) | "super" (gửi remote, đổi 2 vũ khí liên tục) | "legit" (click)
local speedOn = false
local farmHeight = 9             -- chỉnh trong menu
local attackDelay = 0.3          -- chỉnh trong menu
local speedValue = 50

local kills = 0
local target = nil
local selectedName = nil              -- quái đã chọn (hoặc tự xác định từ quest)
local targetSource = nil              -- GUI / data / tên quest (khi tự xác định)
local selectedWeapon = "Combat"       -- vũ khí đã chọn
local learnedNumber = {}              -- [Table] = Number lấy từ script đã thấy
local questNeed = KILLS_FOR_QUEST
local questSource = "default"
local guiSeen = 0
local probedNum = {}               -- [bảng quest] = Number cao nhất dò được khi bật Auto Quest
local questCD = 1.2                -- giãn nhịp nhận quest (tăng khi server chưa nhận)
local bossInfo = nil              -- {tbl, name}: bảng quest có Number boss (mọi quest, không riêng Auto Level)
local numOverride = {}             -- [bảng quest] = Number tạm dùng khi boss vắng
local bossHoldUntil = 0
local forceAbandon = false          -- lần nhận quest kế tiếp phải hủy quest cũ trước
local bossMissingSince = nil
local lastBossCheck = 0
local lastInfo = nil               -- lần cuối còn thấy GUI quest
local lastAutoQuest = 0

local Level = {                         -- Auto Level (farm theo level)
	mode = false,                        -- đang bật Auto Level
	cur = nil,                           -- level đọc được từ GUI
	picked = nil,                        -- level đã dùng để chọn quest
	tbl = nil,                           -- quest đang dùng theo level
	note = nil,                          -- ghi chú lỗi hiện trên status
	retryAt = 0,                         -- chưa thử chọn lại trước thời điểm này (sau khi thất bại)
	label = nil,                         -- TextLabel level đã tìm thấy (đỡ quét lại toàn bộ GUI)
}

local chestFound, chestCollected = 0, 0
local chestInfo = ""

local Stat = {                      -- tab Stats (cộng điểm)
	selected = {},                   -- [tên stat] = true
	skip = {},                       -- [tên stat] = thời điểm hết bỏ qua (stat không nhận điểm, có thể đã max)
	auto = false,
	amount = 1,                      -- số điểm cho nút Add Points
	pointsLabel = nil,
	lastScan = 0,
	notify = function() end,         -- gán lại khi dựng GUI
}

local gui = nil

-- cầu nối sang giao diện (gán lại khi dựng GUI)
local ui = {
	updateStatus = function() end,
	refreshList = function() end,
	setChestLabel = function() end,
	miscInfo = function() end,
	playerChanged = function() end,
}

-- bật/tắt đòn đánh theo Attack Mode
local function setAttackFlags(on)
	aura = on and (attackMode == "fast" or attackMode == "super") -- super cũng gửi remote, khác ở cách đổi vũ khí
	legitAttack = on and attackMode == "legit"
end

-- ================= LANGUAGE (English mặc định, có Tiếng Việt) =================
-- Toàn bộ chữ trong code viết bằng tiếng Anh; khi chọn Tiếng Việt thì dịch qua 2 bảng dưới đây:
--   VI_EXACT: nhãn (khớp nguyên chuỗi)    VI_FRAG: thông báo (thay từng cụm, cụm dài thay trước)
local LANG = "en"
local langHooks = {}                 -- hàm chạy lại khi đổi ngôn ngữ

local VI_EXACT = {
	["Shop"] = "Cửa hàng", ["Roll Candy"] = "Quay Candy", ["Tap an item to buy it from anywhere."] = "Bấm vào món để mua từ xa.",
	["Auto set Mastery (all tools)"] = "Tự chỉnh Mastery (mọi tool)", ["Auto Mastery on: keeping every tool at max"] = "Auto Mastery bật: giữ mọi tool ở mức tối đa", ["Auto Mastery off"] = "Auto Mastery đã tắt", ["Settings saving off"] = "Đã tắt lưu cài đặt",
	["Save settings"] = "Lưu cài đặt", ["Save now"] = "Lưu ngay", ["Settings are saved and restored after changing server"] = "Đã bật lưu cài đặt, tự nạp lại khi qua server khác",
	["Set 600"] = "Đặt 600", ["Set 600 (all tools)"] = "Đặt 600 (mọi tool)", ["Auto set 600 (all tools)"] = "Tự đặt 600 (mọi tool)",
	["Auto Mastery on: keeping every tool at 600"] = "Auto Mastery bật: giữ mọi tool ở 600",
	["Fruit Mastery Farm"] = "Farm Mastery trái", ["Fruit"] = "Trái", ["Mastery Mode"] = "Chế độ", ["Start Mastery Farm"] = "Bắt đầu farm Mastery",
	["searching monsters (visiting spawn points)..."] = "đang tìm quái (đi qua các điểm spawn)...",
	["no spawn points found for this mode"] = "không tìm thấy điểm spawn cho chế độ này",
	["cannot read your level"] = "không đọc được level của bạn", ["cannot read monster levels"] = "không đọc được level quái",
	["Fountain City island not found"] = "không tìm thấy đảo Fountain City", ["teleporting to Fountain City..."] = "đang TP tới Fountain City...",
	["Aim"] = "Aim", ["Aim Skill"] = "Aim skill", ["Aim FOV"] = "Aim FOV", ["Aim distance"] = "Khoảng cách aim", ["Aim prediction"] = "Đón đầu (giây)", ["Aim Mode"] = "Chế độ aim", ["Monster"] = "Quái", ["Player"] = "Người chơi",
	["Record skills"] = "Ghi skill", ["Clear skills"] = "Xóa skill đã ghi",
	["Skill not firing? Turn on Record skills, use each skill once yourself, then turn it off. Farm will call those skills directly."] = "Skill không ra? Bật Ghi skill, tự dùng mỗi skill 1 lần rồi tắt. Farm sẽ gọi thẳng các skill đó.",
	["pick a Fruit first"] = "hãy chọn Fruit trước", ["waiting for respawn..."] = "đang chờ hồi sinh...", ["no target yet"] = "chưa có target",
	["no skill key selected"] = "chưa chọn phím skill", ["no way to press keys: use Record skills"] = "không bấm được phím: hãy dùng Ghi skill",
	["Mastery"] = "Mastery", ["Tool"] = "Vũ khí", ["Value"] = "Giá trị", ["Apply value"] = "Áp dụng", ["Set to max"] = "Đặt tối đa", ["Refresh"] = "Làm mới",
	["Pick a tool first"] = "Hãy chọn tool trước", ["Enter a number first"] = "Hãy nhập số trước",
	["No Mastery file found for this tool"] = "Không tìm thấy file Mastery của tool này",
	["Main"] = "Chính", ["Visual"] = "Hiển thị", ["Player"] = "Người chơi", ["Teleport"] = "Dịch chuyển",
	["Stats"] = "Chỉ số", ["Misc"] = "Khác", ["Language"] = "Ngôn ngữ", ["Anti AFK"] = "Chống AFK",
	["Auto Farm Level"] = "Tự cày theo Level", ["Farm"] = "Farm", ["Start Farm"] = "Bắt đầu farm", ["Farm Mode"] = "Chế độ farm",
	["Mode: Level"] = "Chế độ: Level", ["Mode: Near"] = "Chế độ: Near (500 stud, hết thì quét cả đảo)", ["Mode: Candy"] = "Chế độ: Candy (quái dưới Lv 100)",
	["island sweep: moving to the remaining monsters"] = "quét đảo: tới chỗ quái còn lại", ["island cleared, waiting for monsters to respawn..."] = "đã hết quái trên đảo, chờ hồi sinh...",
	["waiting for monsters to respawn..."] = "đang chờ quái hồi sinh...",  ["Attack Mode"] = "Chế độ đánh",
	["Fast Attack"] = "Đánh nhanh", ["Legit Attack"] = "Đánh legit (click)", ["Weapon"] = "Vũ khí",
	["Super Fast Attack"] = "Siêu đánh nhanh (đổi 2 vũ khí)", ["Weapon 2"] = "Vũ khí 2 (Super)",
	["Settings"] = "Cài đặt", ["Height"] = "Độ cao", ["Attack delay"] = "Độ trễ đánh", ["Super delay"] = "Độ trễ Super",
	["ESP"] = "ESP", ["ESP Player"] = "ESP người chơi", ["ESP Chest"] = "ESP rương", ["ESP Enemies"] = "ESP quái",
	["Fullbright"] = "Sáng toàn bản đồ", ["Lighting"] = "Ánh sáng",
	["Select player"] = "Chọn người chơi", ["None"] = "Chưa chọn", ["(empty)"] = "(trống)",
	["Refresh"] = "Làm mới", ["Spectate"] = "Quan sát", ["Instant TP to player"] = "TP tức thời tới người chơi",
	["Teleport to player"] = "Bay tới người chơi", ["Movement"] = "Di chuyển", ["Walk Speed"] = "Tốc độ chạy",
	["Speed"] = "Tốc độ", ["Jump Power"] = "Lực nhảy", ["Jump"] = "Nhảy",
	["Island"] = "Đảo", ["Search island / NPC..."] = "Tìm đảo / NPC...",
	["Melee"] = "Cận chiến", ["Defense"] = "Phòng thủ", ["Sword"] = "Kiếm", ["Gun"] = "Súng",
	["Points"] = "Số điểm", ["Add Points"] = "Cộng điểm", ["Add All"] = "Cộng hết", ["Auto Stat"] = "Tự cộng chỉ số",
	["Select stats to add points to (several = points split evenly)"] = "Chọn chỉ số để cộng điểm (chọn nhiều = chia đều số điểm)",
	["Auto Chest"] = "Tự lụm rương", ["Auto Execute"] = "Tự chạy script", ["Rejoin"] = "Vào lại server", ["Server Hop"] = "Đổi server",
	["Script to re-run after teleport, e.g. loadstring(game:HttpGet(\"URL\"))()"]
		= "Script chạy lại sau teleport, vd: loadstring(game:HttpGet(\"URL\"))() ",
}

local VI_FRAG = {
	{ "Anti AFK on: you will not be kicked for idling", "Chống AFK đã bật: không bị kick vì đứng yên" },
	{ "Anti AFK off", "Chống AFK đã tắt" },
	{ "candy: no matching spawn points found", "candy: không tìm thấy điểm spawn phù hợp" },
	{ "candy: farming this island", "candy: đang farm đảo này" },
	{ "candy: waiting for monsters to load", "candy: đang chờ quái load" },
	{ "Mastery farm: skills only, no normal attack. Turn off Start Farm to stop.", "Farm Mastery: chỉ dùng skill, không đánh thường. Tắt Start Farm để dừng." },
	{ "candy: checking the monster field...", "candy: đang kiểm tra bãi quái..." },
	{ "candy: island empty, moving to the next island", "candy: hết quái, chuyển sang đảo khác" },
	{ "Target: ", "Mục tiêu: " }, { "nearest", "gần nhất" }, { "Weapon: ", "Vũ khí: " },
	{ " | boss not spawned", " | boss chưa xuất hiện" }, { "Kills: ", "Đã hạ: " }, { "none", "chưa có" },
	{ "no quest yet", "chưa có quest" },
	{ "no quest accepted for Lv. ", "không nhận được quest nào cho Lv. " }, { " (edit LEVEL_QUESTS)", " (sửa LEVEL_QUESTS)" },
	{ "cannot read level (needs a TextLabel like \"Lv. 123\")", "không đọc được level (cần TextLabel dạng \"Lv. 123\")" },
	{ "server accepted no Number of ", "server không nhận Number nào của " },
	{ "Chests: ", "Rương: " }, { " | left ", " | còn " }, { " | collected ", " | đã lụm " },
	{ "  |  left ", "  |  còn " }, { "  -  collected ", "  -  lụm " },
	{ "Executor cannot collect chests remotely", "Executor không hỗ trợ lụm rương từ xa" },
	{ "Auto Execute off (already queued code still runs on the next server change)", "Auto Execute đã tắt (mã đã xếp hàng vẫn chạy ở lần đổi server tới)" },
	{ "Executor does not support queue_on_teleport", "Executor không hỗ trợ queue_on_teleport" },
	{ "AUTO_EXECUTE_SCRIPT is empty: paste your script into the code", "AUTO_EXECUTE_SCRIPT đang trống: hãy dán script vào code" },
	{ "Auto Execute on: script will run again after changing server", "Auto Execute bật: script sẽ chạy lại sau khi đổi server" },
	{ "Auto Execute failed to queue", "Auto Execute xếp hàng thất bại" },
	{ "Rejoining...", "Đang rejoin..." }, { "Looking for another server...", "Đang tìm server khác..." },
	{ "Cannot get the server list (executor lacks HttpGet?)", "Không lấy được danh sách server (executor không hỗ trợ HttpGet?)" },
	{ "Invalid server data (may be rate limited)", "Dữ liệu server không hợp lệ (có thể bị giới hạn request)" },
	{ "Switching server (", "Chuyển server (" }, { "No other server found", "Không tìm được server khác" },
	{ "Remotes.RequestAddStat not found", "Không thấy Remotes.RequestAddStat" },
	{ "Selected stats are being skipped (server rejects points, may be maxed)", "Các stat đã chọn đang bị bỏ qua (server không nhận điểm, có thể đã max)" },
	{ "No stat selected, pick some above", "Chưa chọn stat nào, hãy chọn ở trên" },
	{ "No stat selected", "Chưa chọn stat nào" },
	{ "Server rejected the points (stat maxed or different stat name?)", "Server không nhận điểm (stat đã max hoặc tên stat khác?)" },
	{ "No points left to add", "Không còn điểm để cộng" },
	{ "[X] Cannot read the remaining points", "[X] Không đọc được số điểm còn lại" },
	{ "Auto Stat: adding all remaining points automatically", "Auto Stat: tự cộng toàn bộ điểm còn lại" },
	{ "Auto Stat stopped", "Đã tắt Auto Stat" }, { "Points left: ", "Điểm còn lại: " },
	{ "Island: instant teleport onto the island. NPC: fly there.", "Đảo: TP tức thời lên trên đảo. NPC: bay tới." },
	{ "No island list found", "Không tìm thấy danh sách đảo" }, { "No NPC list found", "Không tìm thấy danh sách NPC" },
	{ " (the game may keep it in another folder).", " (game có thể đặt ở thư mục khác)." },
	{ "Teleported onto island: ", "Đã TP lên đảo: " }, { "Flying to: ", "Đang bay tới: " }, { "Cannot reach: ", "Không bay được tới: " },
	{ "Queued the script for teleport", "Đã xếp script vào hàng đợi teleport" },
	{ "[OK] Quest accepted: ", "[OK] Đã nhận quest: " },
	{ "[X] Failed to accept the quest (check the script / quest name)", "[X] Nhận quest thất bại (xem lại script / tên quest)" },
	{ "[X] Failed to accept the quest", "[X] Nhận quest thất bại" },
	{ "Auto Quest: probing Number 1..3 (abandon + switch), then reading the mob from the GUI...", "Auto Quest: đang dò Number 1..3 (hủy + đổi số) rồi đọc quái từ GUI..." },
	{ " | mob: ", " | quái: " }, { "unknown", "chưa xác định" }, { " | need ", " | cần " },
	{ "Auto Quest stopped", "Đã tắt Auto Quest" }, { "Auto Farm Level stopped", "Đã tắt Auto Farm Level" },
	{ "Auto Farm Level: reading the level from the GUI, then picking a quest...", "Auto Farm Level: đang đọc level từ GUI rồi chọn quest..." },
	{ "Players online: ", "Người chơi đang online: " }, { "Select a player first", "Hãy chọn người chơi trước" },
	{ "Player has no character yet", "Người chơi chưa có nhân vật" },
	{ "Teleported to ", "Đã TP tới " }, { "Flying to player: ", "Đang bay tới người chơi: " },
	{ "Spectating: ", "Đang quan sát: " }, { "Stopped spectating", "Đã dừng quan sát" },
}
table.sort(VI_FRAG, function(a, b) return #a[1] > #b[1] end)

local function plainReplace(s, a, b)
	local out, pos = {}, 1
	while true do
		local i, j = s:find(a, pos, true)
		if not i then break end
		out[#out + 1] = s:sub(pos, i - 1)
		out[#out + 1] = b
		pos = j + 1
	end
	out[#out + 1] = s:sub(pos)
	return table.concat(out)
end

local function tr(s)
	if LANG ~= "vi" or type(s) ~= "string" or s == "" then return s end
	local e = VI_EXACT[s]
	if e then return e end
	for _, p in ipairs(VI_FRAG) do
		if s:find(p[1], 1, true) then s = plainReplace(s, p[1], p[2]) end
	end
	return s
end

-- đặt chữ cho obj[prop] và nhớ bản tiếng Anh để dịch lại khi đổi ngôn ngữ
local i18nObjs = setmetatable({}, { __mode = "k" })
local function I(obj, prop, en)
	local t = i18nObjs[obj]
	if not t then
		t = {}
		i18nObjs[obj] = t
	end
	t[prop] = en
	obj[prop] = tr(en)
end

local function setLang(code)
	LANG = code
	for obj, props in pairs(i18nObjs) do
		for prop, en in pairs(props) do
			pcall(function() obj[prop] = tr(en) end)
		end
	end
	for _, f in ipairs(langHooks) do pcall(f) end
end


-- ================= HELPERS =================
local function getChar()
	local char = player.Character
	if not char then return end
	local hrp = char:FindFirstChild("HumanoidRootPart")
	local hum = char:FindFirstChildOfClass("Humanoid")
	if hrp and hum and hum.Health > 0 then
		return char, hrp, hum
	end
end

local function ensureEquipped(char, hum)
	local tool = char:FindFirstChild(selectedWeapon)
	if tool and tool:IsA("Tool") then return tool end
	tool = player.Backpack:FindFirstChild(selectedWeapon)
	if tool and tool:IsA("Tool") then
		hum:EquipTool(tool)
		return tool
	end
end

local function getRemote(tool)
	local r = tool:FindFirstChild("Remote")
	if r and r:IsA("RemoteEvent") then return r end
	for _, d in ipairs(tool:GetDescendants()) do
		if d:IsA("RemoteEvent") then return d end
	end
end

local argIndex = {}
local function nextArg(weaponName)
	local args = WEAPON_ARGS[weaponName] or DEFAULT_ARGS
	argIndex[weaponName] = ((argIndex[weaponName] or 0) % #args) + 1
	return args[argIndex[weaponName]]
end

-- ================= QUÁI / VŨ KHÍ =================
local function getContainer()
	return workspace:FindFirstChild("Enemies") or workspace
end

local mobCache, lastScan = {}, 0
local function scanMobs(force)
	if not force and os.clock() - lastScan < 0.5 then return mobCache end
	lastScan = os.clock()
	local out = {}
	for _, obj in ipairs(getContainer():GetDescendants()) do
		if obj:IsA("Humanoid") and obj.Health > 0 then
			local m = obj.Parent
			if m and m:IsA("Model") and m:FindFirstChild("HumanoidRootPart")
				and not Players:GetPlayerFromCharacter(m) then
				out[#out + 1] = m
			end
		end
	end
	mobCache = out
	return out
end

local function getMobNames() -- dùng để khớp tên quái từ chữ trong GUI quest
	local names, seen = {}, {}
	for _, m in ipairs(scanMobs(true)) do
		if not seen[m.Name] then
			seen[m.Name] = true
			names[#names + 1] = m.Name
		end
	end
	table.sort(names)
	return names
end

local function getWeaponNames()
	local names, seen = {}, {}
	local function add(container)
		if not container then return end
		for _, t in ipairs(container:GetChildren()) do
			if t:IsA("Tool") and not seen[t.Name] then
				seen[t.Name] = true
				names[#names + 1] = t.Name
			end
		end
	end
	add(player.Character)
	add(player.Backpack)
	table.sort(names)
	return names
end

local function mobKey(n) -- bỏ "[Lv. 5]", số thứ tự... để so đúng tên quái
	n = n:gsub("%b[]", ""):gsub("%b()", ""):gsub("[Ll][Vv]%.?%s*%d+", ""):gsub("%s*%d+$", "")
	return (n:gsub("^%s+", ""):gsub("%s+$", ""):lower())
end

-- Chỉ chọn đúng quái của quest, không bao giờ chọn "quái gần nhất"
local function findTarget(hrp, skip)
	if not selectedName then return nil end
	local now = os.clock()
	local want, best, bestDist = mobKey(selectedName), nil, math.huge
	for _, m in ipairs(scanMobs()) do
		local hum = m:FindFirstChildOfClass("Humanoid")
		local root = m:FindFirstChild("HumanoidRootPart")
		if hum and hum.Health > 0 and root and mobKey(m.Name) == want
			and not (skip and skip[m] and skip[m] > now) then
			local dist = (root.Position - hrp.Position).Magnitude
			if dist < bestDist then best, bestDist = m, dist end
		end
	end
	return best
end

-- ================= QUEST =================
local function isShown(obj)
	local p = obj
	while p do
		if p:IsA("GuiObject") and not p.Visible then return false end
		if p:IsA("ScreenGui") and not p.Enabled then return false end
		p = p.Parent
	end
	return true
end

-- Duyệt các TextLabel đang hiện nằm trong giao diện có tên chứa "quest"
local function eachQuestLabel(fn)
	local pg = player:FindFirstChild("PlayerGui")
	if not pg then return end
	for _, d in ipairs(pg:GetDescendants()) do
		if d:IsA("TextLabel") and d.Text ~= "" and not (gui and d:IsDescendantOf(gui)) then
			local p = d
			local inQuest = false
			while p and p ~= pg do
				if p.Name:lower():find("quest", 1, true) then inQuest = true break end
				p = p.Parent
			end
			if inQuest and isShown(d) then
				if fn(d) then return end
			end
		end
	end
end

-- ---------- Đọc quest từ GUI (nguồn duy nhất để xác định quái + số lượng) ----------
local function stripTags(s)
	return (s:gsub("<[^>]+>", ""))
end

-- Trả về { cur, need, mobText, allText } hoặc nil nếu GUI quest không hiện
local function readQuestGui()
	local cur, need, mobText
	local texts = {}
	eachQuestLabel(function(d)
		local t = stripTags(d.Text)
		texts[#texts + 1] = t
		if not cur then
			local c, n = t:match("%((%d+)%s*/%s*(%d+)%)")
			if not c then c, n = t:match("(%d+)%s*/%s*(%d+)") end
			if c and n then
				cur, need, mobText = tonumber(c), tonumber(n), t
			end
		end
	end)
	if not cur then return nil end
	return { cur = cur, need = need, mobText = mobText, allText = table.concat(texts, "|") }
end

-- "Chữ ký" quest: toàn bộ chữ trong GUI quest, bỏ phần tiến độ (x/y)
local function sigOf(info)
	if not info then return "" end
	return (info.allText:gsub("%(%d+%s*/%s*%d+%)", ""))
end

local function questSig()
	return sigOf(readQuestGui())
end

-- ---------- Đọc level từ TextLabel dạng "Lv. 123" ----------
local LEVEL_SKIP = { "stat", "quest", "shop", "inventory", "mastery", "skill", "fruit" }

local function inSkippedGui(d, pg)
	local p = d
	while p and p ~= pg do
		local n = p.Name:lower()
		for _, w in ipairs(LEVEL_SKIP) do
			if n:find(w, 1, true) then return true end
		end
		p = p.Parent
	end
	return false
end

-- Tìm số level trong chữ của một label ("Lv. 120", "Lv.120"); bỏ qua dòng có MAX (vd "Melee Lv. 750 MAX")
local function levelFromText(t)
	t = stripTags(t)
	if t:lower():find("max", 1, true) then return nil end
	return tonumber(t:match("[Ll][Vv]%.?%s*(%d+)"))
end

-- Ưu tiên: label chỉ chứa đúng "Lv. N" (HUD) ngoài các GUI stat/quest/shop; sau đó mới tới label lẫn chữ khác
function Level.get()
	local cached = Level.label
	if cached and cached.Parent then
		local v = levelFromText(cached.Text)
		if v then return v end
	end
	Level.label = nil

	local pg = player:FindFirstChild("PlayerGui")
	if not pg then return nil end
	local best, bestRank, bestLabel = nil, 99, nil
	for _, d in ipairs(pg:GetDescendants()) do
		if d:IsA("TextLabel") and d.Text ~= "" and not (gui and d:IsDescendantOf(gui)) then
			local v = levelFromText(d.Text)
			if v then
				local exact = stripTags(d.Text):match("^%s*[Ll][Vv]%.?%s*%d+%s*$") ~= nil
				local skipped = inSkippedGui(d, pg)
				local rank = (exact and not skipped and 1) or (not skipped and 2) or (exact and 3) or 4
				if rank < bestRank then
					best, bestRank, bestLabel = v, rank, d
					if rank == 1 then break end
				end
			end
		end
	end
	Level.label = bestLabel
	return best
end

-- "Defeat 8 Bandits (0/8)" -> "Bandits"
local function mobFromText(t)
	t = stripTags(t)
	t = t:gsub("%(%d+%s*/%s*%d+%)", "")
	t = t:gsub("^%s*[Dd]efeat%s+", "")
	t = t:gsub("^%d+%s+", "")
	return (t:gsub("^%s+", ""):gsub("%s+$", ""))
end

-- ---------- Điểm spawn quái (để TP tới ngay cả khi quái chưa load) ----------
local function spawnFolder()
	local wo = workspace:FindFirstChild("_WorldOrigin")
	return wo and wo:FindFirstChild("EnemySpawns")
end

local function cleanSpawnName(n)
	n = n:gsub("%b[]", "")
	n = n:gsub("%b()", "")
	n = n:gsub("[Ll][Vv]%.?%s*%d+", "")
	n = n:gsub("%s*%d+$", "")
	return (n:gsub("^%s+", ""):gsub("%s+$", ""))
end

local function getSpawnNames()
	local out, seen = {}, {}
	local f = spawnFolder()
	if f then
		for _, c in ipairs(f:GetChildren()) do
			local n = cleanSpawnName(c.Name)
			if n ~= "" and not seen[n] then
				seen[n] = true
				out[#out + 1] = n
			end
		end
	end
	return out
end

local spawnCache = { name = nil, cf = nil, t = 0 }
local function findSpawnFor(name, hrp)
	if not name or not hrp then return end
	if spawnCache.name == name and os.clock() - spawnCache.t < 3 then
		return spawnCache.cf
	end
	local f = spawnFolder()
	if not f then return end
	local best, bestD
	for _, s in ipairs(f:GetChildren()) do
		local cn = cleanSpawnName(s.Name):lower()
		if cn == mobKey(name) then
			local pos
			if s:IsA("BasePart") then pos = s.Position
			elseif s:IsA("Model") then pos = s:GetPivot().Position end
			if pos then
				local d = (pos - hrp.Position).Magnitude
				if not bestD or d < bestD then best, bestD = pos, d end
			end
		end
	end
	local cf = best and CFrame.new(best) or nil
	spawnCache = { name = name, cf = cf, t = os.clock() }
	return cf
end

-- Tên quái từ chữ trong GUI quest (khớp với quái đang có hoặc điểm spawn)
local function resolveMobName(text)
	local raw = mobFromText(text)
	local want = raw:lower()
	if want == "" then return nil end

	local pool, seen = {}, {}
	for _, n in ipairs(getMobNames()) do
		if not seen[n] then seen[n] = true pool[#pool + 1] = n end
	end
	for _, n in ipairs(getSpawnNames()) do
		if not seen[n] then seen[n] = true pool[#pool + 1] = n end
	end

	local variants = { want, (want:gsub("men$", "man")), (want:gsub("ves$", "f")) }
	if #want > 4 and want:sub(-2) == "es" then variants[#variants + 1] = want:sub(1, -3) end
	if #want > 3 and want:sub(-1) == "s" then variants[#variants + 1] = want:sub(1, -2) end

	for _, v in ipairs(variants) do
		for _, n in ipairs(pool) do
			if n:lower() == v then return n end
		end
	end

	local best
	for _, n in ipairs(pool) do
		local ln = n:lower()
		if #ln >= 3 then
			for _, v in ipairs(variants) do
				if (v:sub(1, #ln + 1) == ln .. " " or v:sub(1, #ln + 2) == ln .. "s ")
					and (not best or #n > #best) then best = n end
			end
		end
	end
	if best then return best end

	-- không thấy trong danh sách: dùng luôn tên đọc từ GUI (dạng số ít)
	if #raw > 3 and raw:sub(-1):lower() == "s" then raw = raw:sub(1, -2) end
	return raw
end

-- ================= ĐIỀU KHIỂN QUEST =================
local Quest = { active = false, boss = false, rejected = {}, bossInfo = {}, retryAt = 0, lastGui = 0 }

function Quest.reset()
	Quest.active, Quest.boss, Quest.tbl, Quest.num = false, false, nil, nil
	Quest.retryAt, Quest.doneAt, Quest.goneAt = 0, nil, nil
	selectedName, target, kills = nil, nil, 0
end

local function invokeQuest(tbl, number)
	return pcall(function()
		RS.Remotes.QuestRequest:InvokeServer("StartQuest", { Table = tbl, Number = number })
	end)
end

local function abandonQuest()
	pcall(function() RS.Remotes.QuestRequest:InvokeServer("AbandonQuest") end)
	local t0 = os.clock()
	while readQuestGui() and os.clock() - t0 < 1.5 do task.wait(0.1) end
end

local function takeQuest(tbl, number)
	if not invokeQuest(tbl, number) then return nil end
	local t0 = os.clock()
	repeat
		task.wait(0.1)
		local info = readQuestGui()
		if info then return info end
	until os.clock() - t0 > 1.5
end

-- model quái/boss đang tồn tại (quái ở xa có thể được game cất trong ReplicatedStorage)
local function findMobModel(name, spawnedOnly) -- spawnedOnly: chỉ tính model đang ở map (boss chưa spawn có thể nằm trong ReplicatedStorage)
	local want = mobKey(name)
	for _, root in ipairs(spawnedOnly and { getContainer() } or { getContainer(), RS }) do
		for _, m in ipairs(root:GetDescendants()) do
			if m:IsA("Model") and mobKey(m.Name) == want then
				local hum = m:FindFirstChildOfClass("Humanoid")
				if hum and hum.Health > 0 then return m end
			end
		end
	end
end

local function readLevel()
	local data = player:FindFirstChild("Data")
	local v = data and data:FindFirstChild("Level")
	if v and tonumber(v.Value) then return tonumber(v.Value) end
	Level.label = nil -- quét lại GUI để không dùng nhãn cũ
	return Level.get()
end

local function activate(info, mob, tbl, num, isBoss)
	selectedName = mob
	kills, questNeed = info.cur, info.need
	Quest.tbl, Quest.num, Quest.boss = tbl, num, isBoss
	Quest.lastGui, Quest.doneAt, Quest.goneAt = os.clock(), nil, nil
	Quest.active = true
end

local REJECT_TTL = 30 -- quest bị từ chối ở level này: 30 giây sau thử lại
local function isRejected(key, lv)
	local r = Quest.rejected[key]
	return r and r.lv == lv and os.clock() - r.t < REJECT_TTL
end

-- Nhận quest cao nhất hợp level: thử Number lớn -> nhỏ, không hủy qua lại.
-- Số bị từ chối được nhớ theo level (lên level là thử lại ngay), quest boss chỉ nhận khi boss đã spawn.
local function acquire(lv)
	local tried = 0
	for i = #LEVEL_QUESTS, 1, -1 do
		local minLv, tbl = LEVEL_QUESTS[i][1], LEVEL_QUESTS[i][2]
		if minLv <= lv then
			tried += 1
			for num = PROBE_MAX, 1, -1 do
				local key = tbl .. "#" .. num
				local boss = Quest.bossInfo[key]
				if not isRejected(key, lv) and not (boss and not findMobModel(boss, true)) then
					local info = takeQuest(tbl, num)
					if not Level.mode then return end
					if not info then
						Quest.rejected[key] = { lv = lv, t = os.clock() }
					else
						local mob = resolveMobName(info.mobText)
						local isBoss = info.need == 1 and num > 1
						if isBoss then Quest.bossInfo[key] = mob end
						if isBoss and not findMobModel(mob, true) then
							abandonQuest() -- chỉ xảy ra lần đầu gặp quest boss
						else
							target = nil
							activate(info, mob, tbl, num, isBoss)
							return true
						end
					end
				end
			end
			if tried >= LEVEL_TRIES then break end
		end
	end
	return false
end

-- Vừa xong quest: đọc lại level rồi nhận ngay quest hợp nhất (qua đảo mới / boss nếu đủ điều kiện).
-- Nhân vật vẫn đứng farm trong lúc nhận nên không bị ngắt.
local function nextQuest()
	task.wait(0.3) -- chờ server cộng EXP / level
	local lv = readLevel()
	if not Level.mode then return end
	if lv then
		Level.cur = lv
		acquire(lv)
	end
end

local function questStep()
	local info = readQuestGui()
	local now = os.clock()
	if Quest.active then
		if info then
			Quest.lastGui, kills, questNeed = now, info.cur, info.need
			if info.cur >= info.need then
				Quest.doneAt = Quest.doneAt or now
				if now - Quest.doneAt > 4 then abandonQuest() end -- GUI kẹt ở N/N
			end
			if Quest.boss and info.cur < info.need and not findMobModel(selectedName, true) then
				Quest.goneAt = Quest.goneAt or now
				if now - Quest.goneAt > 3 then abandonQuest() end -- người khác đã hạ boss
			else
				Quest.goneAt = nil
			end
		elseif now - Quest.lastGui > 0.3 then -- xong quest (hoặc mất quest)
			Quest.active = false
			nextQuest()
			if not Quest.active and Level.mode then Quest.reset() end -- vòng sau chọn lại
		end
	elseif now >= Quest.retryAt then
		if info then abandonQuest() end -- quest cũ còn treo (vd lúc vừa bật)
		local lv = readLevel()
		if not lv then
			Level.note = "cannot read level (needs a TextLabel like \"Lv. 123\")"
			Quest.retryAt = now + 3
			return
		end
		Level.cur, Level.note = lv, nil
		if not acquire(lv) and Level.mode then
			Level.note = "no quest accepted for Lv. " .. lv .. " (edit LEVEL_QUESTS)"
			Quest.retryAt = os.clock() + 8
		end
	end
end

task.spawn(function()
	while task.wait(0.2) do
		if Level.mode then
			local ok, err = pcall(questStep)
			if not ok then warn("Quest error:", err) end
			ui.updateStatus()
		end
	end
end)

-- ================= TELEPORT (đảo / NPC / điểm spawn quái) =================
local tpBusy = false
local tpTween

local function teleportTo(cf, speed)
	local _, hrp = getChar()
	if not hrp then return false end
	if tpTween then tpTween:Cancel() end
	tpBusy = true
	local dist = (cf.Position - hrp.Position).Magnitude
	local t = math.max(dist / (speed or TP_SPEED), 0.1)
	local tw = TweenService:Create(hrp, TweenInfo.new(t, Enum.EasingStyle.Linear), { CFrame = cf })
	tpTween = tw
	tw:Play()
	task.spawn(function()
		tw.Completed:Wait()
		if tpTween == tw then
			tpBusy = false
			pcall(function() hrp.AssemblyLinearVelocity = Vector3.zero end)
		end
	end)
	return true
end

local function pivotOf(o)
	if o:IsA("BasePart") then return o.CFrame end
	if o:IsA("Model") then return o:GetPivot() end
end

local function islandFolder()
	local wo = workspace:FindFirstChild("_WorldOrigin")
	return wo and wo:FindFirstChild("Locations")
end

local function listIslands()
	local out, seen = {}, {}
	local f = islandFolder()
	if f then
		for _, c in ipairs(f:GetChildren()) do
			if pivotOf(c) and not seen[c.Name] then
				seen[c.Name] = true
				out[#out + 1] = c.Name
			end
		end
	end
	table.sort(out)
	return out
end

-- Điểm trên mặt đảo: bắn tia từ trên cao xuống; không trúng gì thì đặt cao ISLAND_HEIGHT
local function islandTop(pos)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ignore = {}
	if player.Character then ignore[#ignore + 1] = player.Character end
	local en = workspace:FindFirstChild("Enemies")
	if en then ignore[#ignore + 1] = en end
	params.FilterDescendantsInstances = ignore
	local res = workspace:Raycast(pos + Vector3.new(0, ISLAND_RAY_UP, 0),
		Vector3.new(0, -ISLAND_RAY_UP * 2, 0), params)
	if res then return res.Position + Vector3.new(0, 10, 0) end
	return pos + Vector3.new(0, ISLAND_HEIGHT, 0)
end

local function instantTeleport(cf)
	local _, hrp = getChar()
	if not hrp then return false end
	if tpTween then tpTween:Cancel() end
	tpBusy = false
	hrp.CFrame = cf
	hrp.AssemblyLinearVelocity = Vector3.zero
	return true
end

local function tpIsland(name)
	local f = islandFolder()
	local o = f and f:FindFirstChild(name)
	local cf = o and pivotOf(o)
	if cf then instantTeleport(CFrame.new(islandTop(cf.Position))) end
end

-- ================= CHỌN QUÁI: NEAR / CANDY / MASTERY =================
local NEAR_RANGE = 500        -- Near: bán kính (stud) quanh chỗ bấm Start
local CANDY_MAX_LEVEL = 100   -- Candy: chỉ đánh quái dưới level này
local ISLAND_FALLBACK = 1500  -- không đọc được danh sách đảo: coi 1500 stud là "cả đảo"
local CLUSTER_RADIUS = 150    -- các điểm spawn gần nhau gộp thành 1 điểm dừng
local DWELL = 0.8             -- đứng ở mỗi điểm spawn bao lâu (giây) để quái load / hồi sinh
local Farm = {
	-- Candy: check = chu kỳ chọn quái (giây), arrive = chờ quái load khi mới tới đảo (không còn quét bãi quái),
	-- link = gộp điểm spawn cách nhau < link stud thành 1 đảo, mobRadius = quái cách điểm spawn <= mobRadius coi là thuộc đảo,
	-- respawn = đảo vừa quét xong thì sau bao lâu mới quay lại
	CANDY = { check = 0.3, dwell = 1.0, arrive = 1.5, link = 600, mobRadius = 400, respawn = 20 },
	cIslands = nil, cIslandsAt = -99, candy = nil,
	-- Super Fast Attack: weapon2 = vũ khí thứ 2, superDelay = nghỉ giữa 2 lần đổi+đánh (giây), superEquipWait = chờ server nhận vũ khí
	weapon2 = nil, superDelay = 0.05, superEquipWait = 0.02, superTurn = 0,
	-- chống đứng yên: mục tiêu không mất máu sau STUCK giây khi đang đánh (safe zone / bất tử) thì bỏ qua SKIP_FOR giây
	skip = setmetatable({}, { __mode = "k" }), watch = nil, STUCK = 4, SKIP_FOR = 30, atkNote = nil,
	origin = nil, note = nil, nextPick = 0, hover = nil,
	levelByName = {}, spawns = nil, spawnsAt = -99, bestTpAt = -99,
	wander = { tag = nil, list = {}, idx = 1, untilT = 0, builtAt = -99 },
}
-- khi không đọc được level của quái, Candy dùng danh sách quái level thấp này
local CANDY_FALLBACK = { "bandit", "monkey", "gorilla", "brute", "pirate", "desert bandit", "snow bandit" }

local function mobLevel(m)
	local lv = tonumber(m.Name:match("[Ll][Vv]%.?%s*(%d+)"))
	if lv then return lv end
	local hum = m:FindFirstChildOfClass("Humanoid")
	lv = hum and tonumber(hum.DisplayName:match("[Ll][Vv]%.?%s*(%d+)"))
	if lv then return lv end
	lv = tonumber(m:GetAttribute("Level"))
	if lv then return lv end
	local v = m:FindFirstChild("Level")
	return v and v:IsA("ValueBase") and tonumber(v.Value) or nil
end

local function myLevel()
	local data = player:FindFirstChild("Data")
	local v = data and data:FindFirstChild("Level")
	return (v and tonumber(v.Value)) or Level.get()
end

-- đảo gần nhất với một vị trí (nil nếu game không có danh sách đảo)
local function nearestIsland(pos)
	local f = islandFolder()
	if not f then return nil end
	local best, bestD
	for _, c in ipairs(f:GetChildren()) do
		local cf = pivotOf(c)
		if cf then
			local d = (cf.Position - pos).Magnitude
			if not bestD or d < bestD then best, bestD = c.Name, d end
		end
	end
	return best
end

local function findFountain()
	local f = islandFolder()
	if not f then return nil end
	for _, c in ipairs(f:GetChildren()) do
		if c.Name:lower():find("fountain", 1, true) and pivotOf(c) then return c.Name end
	end
end

-- toàn bộ điểm spawn quái: vị trí, tên quái, level (nếu tên có), đảo
local function getSpawns()
	if Farm.spawns and os.clock() - Farm.spawnsAt < 15 then return Farm.spawns end
	local list, f = {}, spawnFolder()
	if f then
		for _, c in ipairs(f:GetChildren()) do
			local pos
			if c:IsA("BasePart") then pos = c.Position
			elseif c:IsA("Model") then pos = c:GetPivot().Position end
			if pos then
				list[#list + 1] = {
					pos = pos, key = mobKey(c.Name), island = nearestIsland(pos),
					lv = tonumber(c.Name:match("[Ll][Vv]%.?%s*(%d+)")),
				}
			end
		end
	end
	Farm.spawns, Farm.spawnsAt = list, os.clock()
	return list
end

local function lvOfMob(m) return mobLevel(m) or Farm.levelByName[mobKey(m.Name)] end
local function lvOfSpawn(sp) return sp.lv or Farm.levelByName[sp.key] end

local function nearestMob(mobs, hrp, accept)
	local best, bestD
	local now = os.clock()
	for _, m in ipairs(mobs) do
		local root, hum = m:FindFirstChild("HumanoidRootPart"), m:FindFirstChildOfClass("Humanoid")
		if root and hum and hum.Health > 0 and not (Farm.skip[m] and Farm.skip[m] > now) and accept(m, root) then
			local d = (root.Position - hrp.Position).Magnitude
			if not bestD or d < bestD then best, bestD = m, d end
		end
	end
	return best
end

-- Hết quái đang load: lần lượt bay qua các điểm spawn phù hợp (hết vòng thì quay lại từ đầu, không bao giờ kẹt)
local function wander(pred, hrp, tag)
	local W = Farm.wander
	if W.tag ~= tag or os.clock() - W.builtAt > 15 then
		local pts = {}
		for _, sp in ipairs(getSpawns()) do
			if pred(sp) then
				local dup = false
				for _, q in ipairs(pts) do
					if (q - sp.pos).Magnitude < CLUSTER_RADIUS then dup = true break end
				end
				if not dup then pts[#pts + 1] = sp.pos end
			end
		end
		local ordered, cur = {}, hrp.Position -- đi theo thứ tự điểm gần nhất trước
		while #pts > 0 do
			local bi, bd = 1, math.huge
			for i, p in ipairs(pts) do
				local d = (p - cur).Magnitude
				if d < bd then bi, bd = i, d end
			end
			cur = table.remove(pts, bi)
			ordered[#ordered + 1] = cur
		end
		W.list, W.tag, W.builtAt, W.idx, W.untilT = ordered, tag, os.clock(), 1, 0
	end
	if #W.list == 0 then
		Farm.hover, Farm.note = nil, "no spawn points found for this mode"
		return
	end
	local now = os.clock()
	if W.untilT == 0 then
		W.untilT = now + DWELL
	elseif now >= W.untilT then
		W.idx = (W.idx % #W.list) + 1
		W.untilT = now + DWELL
	end
	Farm.hover = CFrame.new(W.list[W.idx]) * CFrame.new(0, farmHeight, 0)
	Farm.note = "searching monsters (visiting spawn points)..."
end

-- Near: 1) quái trong 500 stud quanh tâm  2) hết thì quét cả đảo, dời tâm tới đó  3) sạch đảo thì đi vòng các điểm spawn
local function pickNear(hrp, mobs)
	local origin = Farm.origin or hrp.Position
	local best = nearestMob(mobs, hrp, function(_, r) return (r.Position - origin).Magnitude <= NEAR_RANGE end)
	if best then return best end
	local isl = nearestIsland(hrp.Position)
	local function onIsland(pos)
		if isl then return nearestIsland(pos) == isl end
		return (pos - hrp.Position).Magnitude <= ISLAND_FALLBACK
	end
	best = nearestMob(mobs, hrp, function(_, r) return onIsland(r.Position) end)
	if best then
		Farm.origin = best.HumanoidRootPart.Position -- tâm mới: tiếp tục farm quanh khu này
		Farm.note = "island sweep: moving to the remaining monsters"
		return best
	end
	wander(function(sp)
		if isl then return sp.island == isl end
		return (sp.pos - hrp.Position).Magnitude <= ISLAND_FALLBACK
	end, hrp, "near:" .. tostring(isl))
end

local function candyOk(lv, key)
	if lv then return lv < CANDY_MAX_LEVEL end
	return table.find(CANDY_FALLBACK, key) ~= nil
end

-- ---------- Candy: farm hết đảo này rồi TP sang đảo khác ----------
-- Gộp các điểm spawn của quái level thấp thành từng "đảo" (điểm nào cách nhau < CANDY.link thì cùng đảo)
function Farm.candyIslands()
	if Farm.cIslands and os.clock() - Farm.cIslandsAt < 15 then return Farm.cIslands end
	local K = Farm.CANDY
	local pts = {}
	for _, sp in ipairs(getSpawns()) do
		if candyOk(lvOfSpawn(sp), sp.key) then pts[#pts + 1] = sp.pos end
	end

	local groups, seen = {}, {}
	for i = 1, #pts do
		if not seen[i] then
			seen[i] = true
			local g, stack = { points = {} }, { i }
			while #stack > 0 do
				local a = table.remove(stack)
				g.points[#g.points + 1] = pts[a]
				for j = 1, #pts do
					if not seen[j] and (pts[a] - pts[j]).Magnitude < K.link then
						seen[j] = true
						stack[#stack + 1] = j
					end
				end
			end
			groups[#groups + 1] = g
		end
	end

	for _, g in ipairs(groups) do
		local sum = Vector3.zero
		for _, p in ipairs(g.points) do sum = sum + p end
		g.center = sum / #g.points
		g.stops = {} -- điểm dừng: các điểm spawn gần nhau gộp lại
		for _, p in ipairs(g.points) do
			local dup = false
			for _, q in ipairs(g.stops) do
				if (q - p).Magnitude < CLUSTER_RADIUS then dup = true break end
			end
			if not dup then g.stops[#g.stops + 1] = p end
		end
		g.name = nearestIsland(g.center) or "area"
		g.key = g.name .. "@" .. math.floor(g.center.X / 200) .. "," .. math.floor(g.center.Z / 200)
	end
	Farm.cIslands, Farm.cIslandsAt = groups, os.clock()
	return groups
end

-- sắp xếp các điểm dừng: đi theo thứ tự gần nhất trước (tính từ vị trí `from`)
function Farm.orderStops(stops, from)
	local pts, out, cur = {}, {}, from
	for _, p in ipairs(stops) do pts[#pts + 1] = p end
	while #pts > 0 do
		local bi, bd = 1, math.huge
		for i, p in ipairs(pts) do
			local d = (p - cur).Magnitude
			if d < bd then bi, bd = i, d end
		end
		cur = table.remove(pts, bi)
		out[#out + 1] = cur
	end
	return out
end

function Farm.inCandyIsland(g, pos)
	local r = Farm.CANDY.mobRadius
	for _, p in ipairs(g.points) do
		if (p - pos).Magnitude <= r then return true end
	end
	return false
end

-- vào đảo mới: TP tới điểm dừng đầu tiên, chờ quái load
function Farm.candyEnter(C, g, from, now)
	C.key, C.anchor = g.key, g.center
	C.stops = Farm.orderStops(g.stops, from)
	C.idx, C.untilT = 1, now + Farm.CANDY.arrive
	Farm.hover = CFrame.new(C.stops[1]) * CFrame.new(0, farmHeight, 0)
end

function Farm.pickCandy(hrp, mobs)
	local K = Farm.CANDY
	local C = Farm.candy
	if not C then
		C = { cleared = {}, lastCheck = 0 }
		Farm.candy = C
	end
	local now = os.clock()
	local islands = Farm.candyIslands()
	if #islands == 0 then
		Farm.note = "candy: no matching spawn points found"
		return nearestMob(mobs, hrp, function(m) return candyOk(lvOfMob(m), mobKey(m.Name)) end)
	end

	-- đảo đang farm (nhớ theo key, mất key thì tìm theo vị trí)
	local cur
	for _, g in ipairs(islands) do
		if g.key == C.key then cur = g break end
	end
	if not cur and C.anchor then
		for _, g in ipairs(islands) do
			if (g.center - C.anchor).Magnitude < K.link then cur = g break end
		end
	end
	if not cur then -- lần đầu: bắt đầu từ đảo gần mình nhất
		local bd
		for _, g in ipairs(islands) do
			local d = (g.center - hrp.Position).Magnitude
			if not bd or d < bd then cur, bd = g, d end
		end
		Farm.candyEnter(C, cur, hrp.Position, now)
	end
	C.key, C.anchor = cur.key, cur.center

	-- 1) còn quái level thấp trên đảo này: đánh con gần nhất
	local best = nearestMob(mobs, hrp, function(m, r)
		return candyOk(lvOfMob(m), mobKey(m.Name)) and Farm.inCandyIsland(cur, r.Position)
	end)
	if best then
		C.stops = nil -- hết quái thì quét lại bãi quái từ chỗ đang đứng
		Farm.note = "candy: farming this island"
		return best
	end

	-- 2) hết quái trên đảo: KHÔNG quét lại bãi quái. Chỉ chờ quái load khi vừa tới đảo (CANDY.arrive),
	--    rồi TP thẳng sang đảo khác
	if now < C.untilT then
		Farm.note = "candy: waiting for monsters to load"
		return nil
	end
	C.cleared[cur.key] = now
	local fresh, freshD, oldest, oldestT
	for _, g in ipairs(islands) do
		if g.key ~= cur.key then
			local t = C.cleared[g.key]
			if not t or now - t > K.respawn then -- chưa farm hoặc đã đủ thời gian hồi sinh: ưu tiên đảo gần nhất
				local d = (g.center - hrp.Position).Magnitude
				if not freshD or d < freshD then fresh, freshD = g, d end
			end
			local tt = t or -1
			if not oldestT or tt < oldestT then oldest, oldestT = g, tt end
		end
	end
	Farm.candyEnter(C, fresh or oldest or cur, hrp.Position, now) -- chỉ có 1 đảo thì vào lại đảo đó
	Farm.note = "candy: island empty, moving to the next island"
	return nil
end

local function pickInner(hrp)
	local mobs = scanMobs()
	for _, m in ipairs(mobs) do
		local lv = mobLevel(m)
		if lv then Farm.levelByName[mobKey(m.Name)] = lv end
	end

	if farmMode == "near" or farmMode == "mas_near" then return pickNear(hrp, mobs) end

	if farmMode == "candy" then return Farm.pickCandy(hrp, mobs) end

	if farmMode == "mas_level" then -- như Level nhưng không quest: quái level cao nhất mà vẫn <= level của mình
		local plv = myLevel()
		if not plv then Farm.note = "cannot read your level" return nil end
		local want
		for _, sp in ipairs(getSpawns()) do
			local lv = lvOfSpawn(sp)
			if lv and lv <= plv and (not want or lv > want) then want = lv end
		end
		for _, lv in pairs(Farm.levelByName) do
			if lv <= plv and (not want or lv > want) then want = lv end
		end
		if not want then Farm.note = "cannot read monster levels" return nil end
		local best = nearestMob(mobs, hrp, function(m) return lvOfMob(m) == want end)
		if best then return best end
		wander(function(sp) return lvOfSpawn(sp) == want end, hrp, "mlevel:" .. want)
		return nil
	end

	if farmMode == "mas_best" then -- Fountain City, quái level cao thứ 2 của đảo
		local fname = findFountain()
		if not fname then Farm.note = "Fountain City island not found" return nil end
		if nearestIsland(hrp.Position) ~= fname then
			if os.clock() - Farm.bestTpAt > 4 then
				Farm.bestTpAt = os.clock()
				tpIsland(fname)
			end
			Farm.note = "teleporting to Fountain City..."
			return nil
		end
		local seen, levels = {}, {}
		for _, sp in ipairs(getSpawns()) do
			local lv = sp.island == fname and lvOfSpawn(sp)
			if lv and not seen[lv] then
				seen[lv] = true
				levels[#levels + 1] = lv
			end
		end
		table.sort(levels, function(x, y) return x > y end)
		local want = levels[2] or levels[1]
		if not want then Farm.note = "cannot read monster levels" return nil end
		local best = nearestMob(mobs, hrp, function(m, r)
			return lvOfMob(m) == want and nearestIsland(r.Position) == fname
		end)
		if best then return best end
		wander(function(sp) return sp.island == fname and lvOfSpawn(sp) == want end, hrp, "mbest:" .. want)
		return nil
	end
end

local function pickTarget(hrp)
	local t = pickInner(hrp)
	if t then Farm.hover, Farm.note = nil, nil end
	return t
end

-- ================= FARM / ATTACK LOOPS =================
-- Chống đứng yên: đang đánh mà mục tiêu không mất máu quá Farm.STUCK giây (safe zone, quái bất tử...) -> bỏ qua con đó
function Farm.watchStuck()
	local t, w = target, Farm.watch
	local hum = t and t:FindFirstChildOfClass("Humanoid")
	if not hum or not (aura or legitAttack) or attackMode == "fast" then Farm.watch = nil return end -- Fast Attack: như bản 1, không bỏ qua mục tiêu
	local now = os.clock()
	if not w or w.m ~= t then Farm.watch = { m = t, hp = hum.Health, t = now } return end
	if hum.Health < w.hp then
		w.hp, w.t = hum.Health, now
	elseif hum.Health > w.hp then
		w.hp = hum.Health -- quái hồi máu: không tính là bị đánh
	elseif now - w.t > Farm.STUCK then
		Farm.skip[t] = now + Farm.SKIP_FOR
		Farm.atkNote = "skipped " .. t.Name .. " (took no damage for " .. Farm.STUCK .. "s: safe zone or invulnerable?)"
		target, Farm.watch = nil, nil
	end
end

-- Farm: teleport ghim trên đầu quái; chưa có quái thì bay tới điểm spawn của quái đã chọn
RunService.Heartbeat:Connect(function()
	if not farming or tpBusy then return end
	local _, hrp = getChar()
	if not hrp then return end
	Farm.watchStuck()

	if farmMode ~= "level" then -- Near / Candy: không cần quest, chọn quái trực tiếp
		local h = target and target:FindFirstChildOfClass("Humanoid")
		if not target or not target.Parent or not h or h.Health <= 0 then
			target = nil
			if os.clock() >= Farm.nextPick then
				Farm.nextPick = os.clock() + (farmMode == "candy" and Farm.CANDY.check or 0.25)
				target = pickTarget(hrp)
			end
		end
		local r = target and target:FindFirstChild("HumanoidRootPart")
		if r then
			hrp.CFrame = r.CFrame * CFrame.new(0, farmHeight, 0) * CFrame.Angles(math.rad(-90), 0, 0)
			hrp.AssemblyLinearVelocity = Vector3.zero
		elseif Farm.hover then -- hết quái: bay tới điểm spawn kế tiếp, quái load / hồi sinh là đánh tiếp
			hrp.CFrame = Farm.hover
			hrp.AssemblyLinearVelocity = Vector3.zero
		end
		return
	end
	if not selectedName then return end -- giữ farm liên tục lúc nhận quest mới

	local hum = target and target:FindFirstChildOfClass("Humanoid")
	if not target or not target.Parent or not hum or hum.Health <= 0
		or mobKey(target.Name) ~= mobKey(selectedName or "") then
		target = findTarget(hrp, Farm.skip)
	end

	local root = target and target:FindFirstChild("HumanoidRootPart")
	if root then
		hrp.CFrame = root.CFrame * CFrame.new(0, farmHeight, 0) * CFrame.Angles(math.rad(-90), 0, 0)
		hrp.AssemblyLinearVelocity = Vector3.zero
	elseif selectedName then
		local sp = findSpawnFor(selectedName, hrp)
		if not sp then -- không có điểm spawn: bay tới model quái ở xa
			local m = findMobModel(selectedName)
			sp = m and m:GetPivot()
		end
		if sp then
			hrp.CFrame = sp * CFrame.new(0, farmHeight, 0)
			hrp.AssemblyLinearVelocity = Vector3.zero
		end
	end
end)

-- Aura Attack: Fast = gửi event mỗi attackDelay giây (mặc định 0.3s).
-- Super Fast (đã chọn 2 vũ khí) = mỗi vòng đổi sang vũ khí kia rồi đánh ngay, nghỉ Farm.superDelay giây giữa các vòng.
task.spawn(function()
	while true do
		local wait = attackDelay
		if aura then
			local char, _, hum = getChar()
			if char then
				pcall(function()
					local tool
					if attackMode == "super" and Farm.weapon2 and Farm.weapon2 ~= selectedWeapon then
						local names = { selectedWeapon, Farm.weapon2 }
						Farm.superTurn = Farm.superTurn % 2 + 1
						local name = names[Farm.superTurn]
						tool = char:FindFirstChild(name)
						if not (tool and tool:IsA("Tool")) then
							tool = player.Backpack:FindFirstChild(name)
							if tool and tool:IsA("Tool") then
								hum:EquipTool(tool)
								task.wait(Farm.superEquipWait) -- để server nhận vũ khí vừa cầm
							else
								tool = nil
							end
						end
						wait = Farm.superDelay
					else
						tool = ensureEquipped(char, hum)
					end
					local remote = tool and getRemote(tool)
					if remote then
						remote:FireServer(nextArg(tool.Name))
						Farm.atkNote = nil
					elseif tool then
						Farm.atkNote = "weapon '" .. tool.Name .. "' has no RemoteEvent (Fast Attack cannot use it, pick another weapon)"
					else
						Farm.atkNote = "no weapon found (selected: " .. tostring(selectedWeapon) .. ")"
					end
				end)
			end
		end
		task.wait(wait)
	end
end)

-- Legit Attack: spam click màn hình
task.spawn(function()
	while true do
		if legitAttack then
			local char, _, hum = getChar()
			if char then
				pcall(function()
					ensureEquipped(char, hum)
					VirtualUser:CaptureController()
					VirtualUser:ClickButton1(Vector2.new(0, 0))
				end)
			end
		end
		task.wait(LEGIT_DELAY)
	end
end)

-- ================= AUTO CHEST (chạm từ xa tất cả rương) =================
local CHEST_SET = {}
for _, n in ipairs(CHEST_NAMES) do CHEST_SET[n] = true end

local hasTouch = type(firetouchinterest) == "function"
local hasPrompt = type(fireproximityprompt) == "function"
local hasClick = type(fireclickdetector) == "function"

local chests = {}                       -- [rương] = true (theo dõi bằng sự kiện, không quét liên tục)
local chestConns = {}
local chestTried = setmetatable({}, { __mode = "k" })

local function isChest(d)
	return CHEST_SET[d.Name] and (d:IsA("BasePart") or d:IsA("Model"))
		and not (d.Parent and d.Parent.Name == d.Name)
end

local function startChestWatch()
	chests = {}
	for _, d in ipairs(workspace:GetDescendants()) do
		if isChest(d) then chests[d] = true end
	end
	chestConns[1] = workspace.DescendantAdded:Connect(function(d)
		if isChest(d) then chests[d] = true end
	end)
	chestConns[2] = workspace.DescendantRemoving:Connect(function(d)
		if chests[d] then
			chests[d] = nil
			chestCollected += 1
		end
	end)
end

local function stopChestWatch()
	for _, c in ipairs(chestConns) do c:Disconnect() end
	chestConns = {}
	chests = {}
end

local function setAutoChest(on)
	autoChest = on
	chestCollected, chestFound, chestInfo = 0, 0, ""
	if on then startChestWatch() else stopChestWatch() end
	ui.setChestLabel()
	ui.updateStatus()
end

local function handleChestPart(d, hrp)
	if d:IsA("ProximityPrompt") and hasPrompt then
		pcall(function()
			d.MaxActivationDistance = math.huge
			d.RequiresLineOfSight = false
			d.HoldDuration = 0
		end)
		pcall(fireproximityprompt, d)
		return true
	elseif d:IsA("ClickDetector") and hasClick then
		pcall(fireclickdetector, d)
		return true
	elseif d:IsA("TouchTransmitter") and hasTouch then
		local part = d.Parent
		if part and part:IsA("BasePart") then
			pcall(function()
				firetouchinterest(hrp, part, 0)
				firetouchinterest(hrp, part, 1)
			end)
			return true
		end
	end
	return false
end

local function collectChest(chest, hrp)
	local done = handleChestPart(chest, hrp)
	for _, d in ipairs(chest:GetDescendants()) do
		if handleChestPart(d, hrp) then done = true end
	end
	-- không có tương tác nào -> chạm trực tiếp vào part chính
	if not done and hasTouch then
		local part = chest:IsA("BasePart") and chest
			or (chest:IsA("Model") and (chest.PrimaryPart or chest:FindFirstChildWhichIsA("BasePart", true)))
		if part then
			pcall(function()
				firetouchinterest(hrp, part, 0)
				firetouchinterest(hrp, part, 1)
			end)
		end
	end
end

task.spawn(function()
	while task.wait(CHEST_INTERVAL) do
		if autoChest then
			pcall(function()
				local _, hrp = getChar()
				local counts, total = {}, 0

				for obj in pairs(chests) do
					if obj.Parent == nil then
						chests[obj] = nil
					else
						counts[obj.Name] = (counts[obj.Name] or 0) + 1
						total += 1
						-- chạm vào TẤT CẢ rương từ xa
						if hrp and os.clock() - (chestTried[obj] or 0) > 1 then
							chestTried[obj] = os.clock()
							collectChest(obj, hrp)
						end
					end
				end

				chestFound = total
				local parts = {}
				for _, n in ipairs(CHEST_NAMES) do
					parts[#parts + 1] = n .. "=" .. (counts[n] or 0)
				end
				chestInfo = "Chests: " .. table.concat(parts, ", ")
					.. " | left " .. total .. " | collected " .. chestCollected
				if not (hasTouch or hasPrompt or hasClick) then
					chestInfo = "Executor cannot collect chests remotely"
				end
				ui.setChestLabel()
				ui.updateStatus()
			end)
		end
	end
end)

-- ================= MISC =================
-- Speed
local origSpeed = nil
RunService.Heartbeat:Connect(function()
	if not speedOn then return end
	local _, _, hum = getChar()
	if hum then
		if not origSpeed then origSpeed = hum.WalkSpeed end
		hum.WalkSpeed = speedValue
	end
end)

local function setSpeed(on)
	speedOn = on
	if not on then
		local _, _, hum = getChar()
		if hum and origSpeed then hum.WalkSpeed = origSpeed end
		origSpeed = nil
	end
end

local function rejoin()
	ui.miscInfo("Rejoining...")
	if #Players:GetPlayers() <= 1 then
		player:Kick("\nRejoining...")
		task.wait()
		TeleportService:Teleport(game.PlaceId, player)
	else
		TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, player)
	end
end

local function httpGet(url)
	local ok, body = pcall(function() return game:HttpGet(url) end)
	if ok and body then return body end
	local req = request or http_request or (syn and syn.request)
	if req then
		local ok2, res = pcall(req, { Url = url, Method = "GET" })
		if ok2 and res and res.Body then return res.Body end
	end
end

local function serverHop()
	ui.miscInfo("Looking for another server...")
	task.spawn(function()
		local cursor = nil
		for _ = 1, 5 do
			local url = string.format(
				"https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=Asc&limit=100%s",
				game.PlaceId,
				cursor and ("&cursor=" .. cursor) or ""
			)
			local body = httpGet(url)
			if not body then
				ui.miscInfo("Cannot get the server list (executor lacks HttpGet?)")
				return
			end
			local ok, data = pcall(HttpService.JSONDecode, HttpService, body)
			if not ok or type(data) ~= "table" or not data.data then
				ui.miscInfo("Invalid server data (may be rate limited)")
				return
			end

			local candidates = {}
			for _, sv in ipairs(data.data) do
				if sv.id ~= game.JobId and sv.playing and sv.maxPlayers
					and sv.playing < sv.maxPlayers - 1 then
					candidates[#candidates + 1] = sv
				end
			end

			if #candidates > 0 then
				local sv = candidates[math.random(#candidates)]
							ui.miscInfo("Switching server (" .. sv.playing .. "/" .. sv.maxPlayers .. ")...")
				TeleportService:TeleportToPlaceInstance(game.PlaceId, sv.id, player)
				return
			end

			cursor = data.nextPageCursor
			if not cursor then break end
		end
		ui.miscInfo("No other server found")
	end)
end

-- ================= STATS (cộng điểm) =================
-- Điểm còn lại: ưu tiên player.Data.Points, nếu không có thì đọc chữ "Available Points: N" trong GUI game
function Stat.getPoints()
	local data = player:FindFirstChild("Data")
	local p = data and data:FindFirstChild("Points")
	if p then
		local ok, v = pcall(function() return tonumber(p.Value) end)
		if ok and v then return v end
	end

	local lbl = Stat.pointsLabel
	if not (lbl and lbl.Parent) then
		Stat.pointsLabel = nil
		if os.clock() - Stat.lastScan > 3 then
			Stat.lastScan = os.clock()
			local pg = player:FindFirstChild("PlayerGui")
			if pg then
				for _, d in ipairs(pg:GetDescendants()) do
					if d:IsA("TextLabel") and not (gui and d:IsDescendantOf(gui))
						and d.Text:find("[Aa]vailable%s+[Pp]oints") then
						Stat.pointsLabel = d
						break
					end
				end
			end
		end
		lbl = Stat.pointsLabel
	end
	if lbl then
		local n = lbl.Text:match("[Aa]vailable%s+[Pp]oints:?%s*(%d+)")
		if n then return tonumber(n) end
	end
	return nil
end

-- Các stat đã chọn và chưa bị bỏ qua
function Stat.selectedList()
	local out, now = {}, os.clock()
	for _, n in ipairs(STAT_NAMES) do
		if Stat.selected[n] and (Stat.skip[n] or 0) < now then
			out[#out + 1] = n
		end
	end
	return out
end

-- Chia đều `total` điểm cho các stat đã chọn rồi gửi RequestAddStat:FireServer(tên, số điểm)
function Stat.apply(total)
	local rs = RS:FindFirstChild("Remotes")
	local remote = rs and rs:FindFirstChild("RequestAddStat")
	if not remote then return false, "Remotes.RequestAddStat not found" end

	local list = Stat.selectedList()
	if #list == 0 then
		if next(Stat.selected) then
			return false, "Selected stats are being skipped (server rejects points, may be maxed)"
		end
		return false, "No stat selected"
	end

	local base = math.floor(total / #list)
	local rem = total - base * #list
	local done = {}
	local before = Stat.getPoints()

	for i, n in ipairs(list) do
		local amt = base + ((i <= rem) and 1 or 0)
		if amt > 0 then
			pcall(function() remote:FireServer(n, amt) end)
			task.wait(0.2)
			local after = Stat.getPoints()
			if before and after and after >= before then
				-- điểm không giảm: stat này không nhận (đã max?) -> bỏ qua 10 giây, lần sau chia lại cho stat còn lại
				Stat.skip[n] = os.clock() + 10
			else
				done[#done + 1] = (STAT_LABELS[n] or n) .. " +" .. amt
			end
			before = after or before
		end
	end

	if #done == 0 then
		return false, "Server rejected the points (stat maxed or different stat name?)"
	end
	return true, table.concat(done, ", ")
end

function Stat.run(total)
	if total < 1 then
		Stat.notify("No points left to add", true)
		return false
	end
	local ok, res = Stat.apply(total)
	Stat.notify((ok and "[OK] " or "[X] ") .. tostring(res), not ok)
	return ok
end

-- Auto Stat: cộng toàn bộ điểm còn lại, chia đều cho các stat đã chọn
task.spawn(function()
	while task.wait(STAT_INTERVAL) do
		if Stat.auto then
			local pts = Stat.getPoints()
			if pts and pts >= 1 then
				pcall(Stat.run, pts)
			end
		end
	end
end)

-- ================= PLAYER (chọn người chơi, spectate, TP, jump) =================
local Plr = { selected = nil, spectating = false }

function Plr.list()
	local out = {}
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= player then out[#out + 1] = p.Name end
	end
	table.sort(out)
	return out
end

function Plr.get()
	local p = Plr.selected and Players:FindFirstChild(Plr.selected)
	if p and p:IsA("Player") then return p end
end

function Plr.root()
	local p = Plr.get()
	local char = p and p.Character
	return char and char:FindFirstChild("HumanoidRootPart")
end

-- TP tức thời tới sau lưng người chơi đã chọn
function Plr.tpInstant()
	local root = Plr.root()
	if not root then return false end
	return instantTeleport(root.CFrame * CFrame.new(0, 0, 3))
end

-- bay (tween) tới người chơi đã chọn
function Plr.tpFly()
	local root = Plr.root()
	if not root then return false end
	return teleportTo(root.CFrame * CFrame.new(0, 0, 3))
end

function Plr.setSpectate(on)
	Plr.spectating = on
	if not on then
		local cam = workspace.CurrentCamera
		local _, _, hum = getChar()
		if cam and hum then cam.CameraSubject = hum end
	end
end

task.spawn(function()
	while task.wait(0.3) do
		if Plr.spectating then
			local p = Plr.get()
			local hum = p and p.Character and p.Character:FindFirstChildOfClass("Humanoid")
			local cam = workspace.CurrentCamera
			if hum and cam and cam.CameraSubject ~= hum then cam.CameraSubject = hum end
		end
	end
end)

Players.PlayerRemoving:Connect(function(p)
	if p.Name == Plr.selected then
		Plr.selected = nil
		if Plr.spectating then Plr.setSpectate(false) end
	end
	task.delay(0.3, function() ui.playerChanged() end)
end)
Players.PlayerAdded:Connect(function()
	task.delay(0.3, function() ui.playerChanged() end)
end)

-- Jump Power
local jumpOn, jumpValue, origJump = false, 100, nil
RunService.Heartbeat:Connect(function()
	if not jumpOn then return end
	local _, _, hum = getChar()
	if hum then
		if not origJump then origJump = { hum.UseJumpPower, hum.JumpPower } end
		hum.UseJumpPower = true
		hum.JumpPower = jumpValue
	end
end)

local function setJump(on)
	jumpOn = on
	if not on then
		local _, _, hum = getChar()
		if hum and origJump then
			hum.UseJumpPower = origJump[1]
			hum.JumpPower = origJump[2]
		end
		origJump = nil
	end
end

-- ================= VISUAL (ESP + Fullbright) =================
local Esp = {
	on = { player = false, chest = false, mob = false },
	items = {},          -- [đối tượng] = { bb, label, hl }
	chestList = {},      -- danh sách rương (quét lại mỗi 3 giây)
	chestScan = 0,
}
local ESP_COLORS = {
	player = Color3.fromRGB(80, 200, 255),
	chest = Color3.fromRGB(255, 215, 60),
	mob = Color3.fromRGB(255, 120, 70),
}

local function espMake(kind, part)
	local color = ESP_COLORS[kind]
	local bb = Instance.new("BillboardGui")
	bb.Name = "ESP"
	bb.AlwaysOnTop = true
	bb.Size = UDim2.fromOffset(140, 22)
	bb.StudsOffset = Vector3.new(0, 2.5, 0)
	bb.LightInfluence = 0
	bb.Adornee = part
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 1)
	t.Font = Enum.Font.GothamBold
	t.TextSize = 12
	t.TextColor3 = color
	t.TextStrokeTransparency = 0.3
	t.Parent = bb
	bb.Parent = gui

	local hl
	if kind == "player" and part.Parent then
		hl = Instance.new("Highlight")
		hl.FillColor = color
		hl.OutlineColor = color
		hl.FillTransparency = 0.75
		hl.Adornee = part.Parent
		hl.Parent = gui
	end
	return { bb = bb, label = t, hl = hl }
end

local function espDrop(key)
	local it = Esp.items[key]
	if it then
		pcall(function() it.bb:Destroy() end)
		if it.hl then pcall(function() it.hl:Destroy() end) end
		Esp.items[key] = nil
	end
end

function Esp.step()
	if not gui then return end
	local seen = {}
	local _, myRoot = getChar()

	local function show(kind, key, part, text)
		seen[key] = true
		local it = Esp.items[key]
		if it and (not it.bb.Parent or it.bb.Adornee ~= part) then
			espDrop(key)
			it = nil
		end
		if not it then
			it = espMake(kind, part)
			Esp.items[key] = it
		end
		local dist = myRoot and math.floor((part.Position - myRoot.Position).Magnitude) or 0
		local label = text .. " [" .. dist .. "m]"
		if it.label.Text ~= label then it.label.Text = label end
	end

	if Esp.on.player then
		for _, p in ipairs(Players:GetPlayers()) do
			local char = p ~= player and p.Character
			local hrp = char and char:FindFirstChild("HumanoidRootPart")
			if hrp then show("player", p, hrp, p.Name) end
		end
	end

	if Esp.on.mob then
		for _, m in ipairs(scanMobs()) do
			local root = m:FindFirstChild("HumanoidRootPart")
			if root then show("mob", m, root, m.Name) end
		end
	end

	if Esp.on.chest then
		if os.clock() - Esp.chestScan > 3 then
			Esp.chestScan = os.clock()
			local list = {}
			for _, d in ipairs(workspace:GetDescendants()) do
				if isChest(d) then list[#list + 1] = d end
			end
			Esp.chestList = list
		end
		for _, c in ipairs(Esp.chestList) do
			if c.Parent then
				local part = c:IsA("BasePart") and c or c.PrimaryPart or c:FindFirstChildWhichIsA("BasePart", true)
				if part then show("chest", c, part, c.Name) end
			end
		end
	end

	for key in pairs(Esp.items) do
		if not seen[key] then espDrop(key) end
	end
end

task.spawn(function()
	while task.wait(0.25) do
		pcall(Esp.step)
	end
end)

-- Fullbright: game hay đặt lại ánh sáng nên áp dụng lại mỗi frame khi đang bật
local Bright = { on = false, orig = nil }
RunService.Heartbeat:Connect(function()
	if not Bright.on then return end
	if Lighting.Brightness ~= 2 then Lighting.Brightness = 2 end
	if Lighting.ClockTime ~= 14 then Lighting.ClockTime = 14 end
	if Lighting.FogEnd ~= 100000 then Lighting.FogEnd = 100000 end
	if Lighting.GlobalShadows then Lighting.GlobalShadows = false end
end)

function Bright.set(on)
	if on and not Bright.orig then
		Bright.orig = {
			Brightness = Lighting.Brightness, ClockTime = Lighting.ClockTime,
			FogEnd = Lighting.FogEnd, GlobalShadows = Lighting.GlobalShadows,
		}
	end
	Bright.on = on
	if not on and Bright.orig then
		for k, v in pairs(Bright.orig) do pcall(function() Lighting[k] = v end) end
		Bright.orig = nil
	end
end


-- ================= HOOK REMOTE DÙNG CHUNG =================
-- Hook __namecall một lần duy nhất: ghi lại lệnh (Shop, skill) và đổi hướng skill (Aim)
local Hook = { captors = {}, aim = nil }

function Hook.install()
	if not (hookmetamethod and getnamecallmethod and checkcaller) then return false end
	local env = getgenv and getgenv() or _G
	env.MinhDzHook = Hook -- script chạy lại thì hook cũ trỏ sang bản mới, không hook chồng
	if env.MinhDzHooked then return true end
	env.MinhDzHooked = true
	local wrap = newcclosure or function(f) return f end

	local old
	old = hookmetamethod(game, "__namecall", wrap(function(self, ...)
		local method = getnamecallmethod()
		if not checkcaller() then
			local H = env.MinhDzHook
			if H then
				if method == "FireServer" or method == "InvokeServer" then
					local args = table.pack(...)
					for _, f in ipairs(H.captors) do task.defer(f, self, method, args) end
					if H.aim then
						local ok, newArgs = pcall(H.aim, self, args)
						if setnamecallmethod then setnamecallmethod(method) end
						if ok and newArgs then
							return old(self, table.unpack(newArgs, 1, newArgs.n))
						end
					end
				elseif method == "GetMouseLocation" and H.screenPos then
					local ok, v = pcall(H.screenPos)
					if ok and v then return v end
					if setnamecallmethod then setnamecallmethod(method) end
				end
			end
		end
		return old(self, ...)
	end))

	-- Mouse.Hit / Mouse.Target: nhiều skill đọc chuột để chọn hướng bắn
	pcall(function()
		local mouse = player:GetMouse()
		local oldIdx
		oldIdx = hookmetamethod(game, "__index", wrap(function(self, k)
			if self == mouse and (k == "Hit" or k == "Target") and not checkcaller() then
				local H = env.MinhDzHook
				local ok, v = pcall(H and H.mouse or function() end, k)
				if ok and v ~= nil then return v end
			end
			return oldIdx(self, k)
		end))
	end)
	return true
end

-- ================= SHOP (mua từ xa bằng remote có sẵn của game) =================
local Shop = {
	items = {
		{ label = "Geppo", remote = "AbilityTeacherRequest", args = { "Buy", "Geppo" } },
		{ label = "Buso", remote = "AbilityTeacherRequest", args = { "Buy", "Buso" } },
		{ label = "Flashstep", remote = "AbilityTeacherRequest", args = { "Buy", "Flashstep" } },
		{ label = "Roll Candy", remote = "TestingEvent", args = { "CandyFruit", "Buy", 1, 1 } },
	},
}
local SHOP_IGNORE = { QuestRequest = true, RequestAddStat = true }

-- trả về (ok, kết quả hoặc lỗi)
function Shop.buy(it)
	local folder = RS:FindFirstChild("Remotes")
	local r = folder and folder:FindFirstChild(it.remote)
	if not r then return false, "remote '" .. it.remote .. "' not found" end
	return pcall(function()
		if r:IsA("RemoteFunction") then
			return r:InvokeServer(table.unpack(it.args))
		end
		r:FireServer(table.unpack(it.args))
	end)
end

-- ================= MASTERY =================
local Mastery = { tool = nil }

function Mastery.tools() -- tool đang có (Backpack + đang cầm)
	local out, seen = {}, {}
	for _, root in ipairs({ player:FindFirstChild("Backpack"), player.Character }) do
		if root then
			for _, t in ipairs(root:GetChildren()) do
				if t:IsA("Tool") and not seen[t.Name] then
					seen[t.Name] = true
					out[#out + 1] = t.Name
				end
			end
		end
	end
	table.sort(out)
	return out
end

-- Tìm các file "Mastery" của tool: Character.MasteryData[tool], Player.MasteryData[tool]
-- và chính tool đó (game có thể đọc ở bất kỳ chỗ nào trong số này)
function Mastery.find(toolName)
	local found = {}
	local function add(entry)
		local v = entry and entry:FindFirstChild("Mastery")
		if v and v:IsA("ValueBase") then found[#found + 1] = { v = v, max = entry:FindFirstChild("MaxMastery") } end
	end
	for _, owner in ipairs({ player.Character, player }) do
		local md = owner and owner:FindFirstChild("MasteryData")
		if md then add(md:FindFirstChild(toolName) or md:FindFirstChild(toolName, true)) end
	end
	for _, root in ipairs({ player.Character, player:FindFirstChild("Backpack") }) do
		local t = root and root:FindFirstChild(toolName)
		if t then add(t) end
	end
	return found
end

local MASTERY_TARGET = 600

function Mastery.set(toolName, amount)
	local list = Mastery.find(toolName)
	for _, it in ipairs(list) do pcall(function() it.v.Value = amount end) end
	return #list
end

function Mastery.setAll(amount)
	local n = 0
	for _, name in ipairs(Mastery.tools()) do n += Mastery.set(name, amount) end
	return n
end

Mastery.auto = false
task.spawn(function() -- giữ Mastery của mọi tool ở 600 (kể cả sau khi chết/hồi sinh)
	while task.wait(0.5) do
		if Mastery.auto then pcall(Mastery.setAll, MASTERY_TARGET) end
	end
end)

-- ---------- Aim: đổi hướng / vị trí trong lệnh skill về phía target ----------
local Aim = { on = false, mode = "monster", fov = 300, range = 500, lead = 0.15, tr = nil, hrp = nil, toolOn = false, root = nil, charPos = nil, keyAt = -99, scanAt = 0 }

local function aimArgs(args, pos, charPos)
	local out, changed = { n = args.n }, false
	for i = 1, args.n do
		local a = args[i]
		local t = typeof(a)
		if t == "Vector3" then
			if charPos and a.Magnitude < 5 then a = (pos - charPos).Unit else a = pos end -- hướng hay vị trí
			changed = true
		elseif t == "CFrame" then
			if charPos and (a.Position - charPos).Magnitude < 15 then a = CFrame.lookAt(a.Position, pos)
			else a = CFrame.new(pos) end
			changed = true
		end
		out[i] = a
	end
	return changed and out or nil
end

-- Ước lượng vận tốc mục tiêu: lấy lớn nhất trong (vận tốc vật lý, vận tốc đo được từ vị trí, hướng đi đang muốn * WalkSpeed)
-- chỉ tính mặt phẳng ngang (XZ), bỏ qua nhảy
local function updateTrack(root)
	local now = os.clock()
	local tr = Aim.tr
	if not (tr and tr.root == root) then
		Aim.tr = { root = root, pos = root.Position, t = now, vel = Vector3.zero, hum = root.Parent:FindFirstChildOfClass("Humanoid") }
		return
	end
	local dt = now - tr.t
	if dt > 0 then
		local d = root.Position - tr.pos
		local raw = Vector3.new(d.X, 0, d.Z) / dt
		if raw.Magnitude < 150 then tr.vel = tr.vel:Lerp(raw, 0.35) else tr.vel = Vector3.zero end -- nhảy xa = dịch chuyển, bỏ qua
		tr.pos, tr.t = root.Position, now
	end
end

local function targetVelocity()
	local tr, root = Aim.tr, Aim.root
	if not (tr and root and tr.root == root) then return Vector3.zero end
	local pv = root.AssemblyLinearVelocity
	local best = tr.vel
	local cands = { Vector3.new(pv.X, 0, pv.Z) }
	if tr.hum then cands[2] = tr.hum.MoveDirection * tr.hum.WalkSpeed end
	for _, c in ipairs(cands) do
		if c.Magnitude > best.Magnitude and c.Magnitude < 150 then best = c end
	end
	return best
end

-- vị trí ngắm tính NGAY lúc skill được bắn + đón đầu hướng di chuyển
local function aimPoint()
	local root = Aim.root
	if not (root and root.Parent) then return nil end
	local pos = root.Position
	if Aim.charPos then
		local dist = (pos - Aim.charPos).Magnitude
		if dist > Aim.range then return nil end
		local ping = 0
		pcall(function() ping = player:GetNetworkPing() end)
		local lead = math.min(0.8, Aim.lead + ping * 2 + dist / 3000) -- bù độ trễ mạng + thời gian đạn bay
		pos = pos + targetVelocity() * lead
	end
	return pos
end

-- xoay người về phía mục tiêu (cho skill dùng hướng nhân vật); không làm khi đang auto farm
local function faceTarget(pos)
	local hrp = Aim.hrp
	if farming or not (hrp and hrp.Parent) then return end
	local flat = Vector3.new(pos.X, hrp.Position.Y, pos.Z)
	if (flat - hrp.Position).Magnitude > 1 then hrp.CFrame = CFrame.lookAt(hrp.Position, flat) end
end

Hook.aim = function(remote, args)
	if not Aim.on then return nil end
	local pos = aimPoint()
	if not pos then return nil end
	local par = remote.Parent
	local skill = (par and par.ClassName == "Tool") or (os.clock() - Aim.keyAt < 0.6)
	if not skill then return nil end
	faceTarget(pos)
	return aimArgs(args, pos, Aim.charPos)
end

Hook.mouse = function(k) -- chỉ khi đang cầm tool
	if not (Aim.on and Aim.toolOn) then return nil end
	if k == "Hit" then
		local pos = aimPoint()
		return pos and CFrame.new(pos) or nil
	end
	return Aim.root
end

Hook.screenPos = function() -- UIS:GetMouseLocation() trong lúc dùng skill
	if not (Aim.on and Aim.toolOn) or os.clock() - Aim.keyAt > 0.8 then return nil end
	local pos, cam = aimPoint(), workspace.CurrentCamera
	if not (pos and cam) then return nil end
	local p = cam:WorldToViewportPoint(pos)
	local inset = game:GetService("GuiService"):GetGuiInset()
	return Vector2.new(p.X + inset.X, p.Y + inset.Y)
end

local SKILL_KEYS = { "Z", "X", "C", "V", "F" }
local KEYCODE = { Z = 0x5A, X = 0x58, C = 0x43, V = 0x56, F = 0x46 }
UIS.InputBegan:Connect(function(input)
	local ok, name = pcall(function() return input.KeyCode.Name end)
	if ok and KEYCODE[name] then
		Aim.keyAt = os.clock()
		if Aim.on and Aim.root then
			local pos = aimPoint()
			if pos then faceTarget(pos) end
		end
	end
end)

local function aimValid(root, hrpPos, extra) -- còn sống, còn trong tầm
	if not (root and root.Parent) then return false end
	local h = root.Parent:FindFirstChildOfClass("Humanoid")
	if not (h and h.Health > 0) then return false end
	return (root.Position - hrpPos).Magnitude <= Aim.range * (extra or 1)
end

RunService.RenderStepped:Connect(function() -- chọn target để aim
	if not Aim.on then Aim.root = nil return end
	local char, hrp = getChar()
	if not hrp then Aim.root, Aim.charPos, Aim.hrp = nil, nil, nil return end
	Aim.charPos, Aim.hrp = hrp.Position, hrp
	Aim.toolOn = char:FindFirstChildOfClass("Tool") ~= nil
	if Aim.root and Aim.root.Parent then updateTrack(Aim.root) end

	if Aim.mode == "monster" then -- đang farm quái nào thì aim quái đó
		local troot = target and target:FindFirstChild("HumanoidRootPart")
		if troot and aimValid(troot, Aim.charPos) then Aim.root = troot return end
	end

	local cam = workspace.CurrentCamera
	if not cam then Aim.root = nil return end
	local vs = cam.ViewportSize
	local cx, cy = vs.X / 2, vs.Y / 2
	local function crossDist(root)
		local p, onScreen = cam:WorldToViewportPoint(root.Position)
		if not onScreen then return nil end
		return math.sqrt((p.X - cx) ^ 2 + (p.Y - cy) ^ 2)
	end

	-- giữ mục tiêu cũ nếu còn trong FOV (rộng thêm 20%) và tầm: không bị nhảy qua lại giữa các mục tiêu
	if Aim.root and aimValid(Aim.root, Aim.charPos, 1.1) then
		local d = crossDist(Aim.root)
		if d and d <= Aim.fov * 1.2 then return end
	end
	if os.clock() - Aim.scanAt < 0.05 then return end
	Aim.scanAt = os.clock()

	local candidates
	if Aim.mode == "player" then
		candidates = {}
		for _, pl in ipairs(Players:GetPlayers()) do
			if pl ~= player and pl.Character then candidates[#candidates + 1] = pl.Character end
		end
	else
		candidates = scanMobs()
	end
	local best, bestScore
	for _, m in ipairs(candidates) do
		local root = m:FindFirstChild("HumanoidRootPart")
		if root and aimValid(root, Aim.charPos) then
			local d = crossDist(root)
			if d and d <= Aim.fov then
				-- ưu tiên gần tâm màn hình, hơi ưu tiên mục tiêu gần người
				local score = d + (root.Position - Aim.charPos).Magnitude * 0.05
				if not bestScore or score < bestScore then best, bestScore = root, score end
			end
		end
	end
	Aim.root = best
end)

-- ---------- Farm mastery trái ----------
local Mas = {
	on = false, fruit = nil, mode = "level", status = "", recording = false, skills = {},
	keys = { Z = true, X = true, C = true, V = false, F = false },
	changed = function() end,
}
local VIM = nil
pcall(function() VIM = game:GetService("VirtualInputManager") end)

local function toolOf(inst)
	local p = inst
	while p and p ~= game do
		if p.ClassName == "Tool" then return p end
		p = p.Parent
	end
end

-- ghi lại lệnh skill khi bạn bấm skill thật trong game (dùng khi bấm phím ảo không ăn, vd trên mobile)
Hook.captors[#Hook.captors + 1] = function(remote, method, args)
	if not Mas.recording or SHOP_IGNORE[remote.Name] or #Mas.skills >= 12 then return end
	local tool, path, base = toolOf(remote), {}, nil
	if tool then base = tool elseif remote:IsDescendantOf(RS) then base = RS else return end
	local p = remote
	while p and p ~= base do
		table.insert(path, 1, p.Name)
		p = p.Parent
	end
	local words = {}
	for i = 1, args.n do
		local a, t = args[i], typeof(args[i])
		words[#words + 1] = (t == "Vector3" or t == "CFrame") and "<pos>" or (t == "Instance" and a.Name) or tostring(a)
	end
	local label = (tool and (tool.Name .. "/") or "") .. table.concat(path, "/") .. ": " .. table.concat(words, ", ")
	for _, e in ipairs(Mas.skills) do
		if e.label == label then return end
	end
	Mas.skills[#Mas.skills + 1] = {
		label = label, kind = tool and "tool" or "rs", tool = tool and tool.Name, path = path,
		method = method, args = args, on = true,
	}
	Mas.changed()
end

local function replaySkill(e, root, charPos)
	local base
	if e.kind == "tool" then
		local char = player.Character
		base = (char and char:FindFirstChild(e.tool)) or player.Backpack:FindFirstChild(e.tool)
	else
		base = RS
	end
	for _, n in ipairs(e.path) do base = base and base:FindFirstChild(n) end
	if not base then return end
	local call = aimArgs(e.args, root.Position, charPos) or e.args
	local out = { n = call.n }
	for i = 1, call.n do
		local a = call[i]
		if typeof(a) == "Instance" and a:IsA("BasePart") then a = root end
		out[i] = a
	end
	task.spawn(pcall, function()
		if e.method == "InvokeServer" then base:InvokeServer(table.unpack(out, 1, out.n))
		else base:FireServer(table.unpack(out, 1, out.n)) end
	end)
end

local function pressKey(k)
	if VIM then
		VIM:SendKeyEvent(true, Enum.KeyCode[k], false, game)
		task.wait(0.06)
		VIM:SendKeyEvent(false, Enum.KeyCode[k], false, game)
	elseif keypress and keyrelease then
		keypress(KEYCODE[k])
		task.wait(0.06)
		keyrelease(KEYCODE[k])
	end
end

task.spawn(function()
	while task.wait(0.1) do
		if Mas.on and farming then
			local char, hrp, hum = getChar()
			local h = target and target:FindFirstChildOfClass("Humanoid")
			local troot = target and target:FindFirstChild("HumanoidRootPart")
			if not Mas.fruit then
				Mas.status = "pick a Fruit first"
			elseif not char then
				Mas.status = "waiting for respawn..."
			elseif not (h and h.Health > 0 and troot) then
				Mas.status = "no target yet"
			else
				pcall(function()
					if not char:FindFirstChild(Mas.fruit) then
						local t = player.Backpack:FindFirstChild(Mas.fruit)
						if t then hum:EquipTool(t) else Mas.status = "tool '" .. Mas.fruit .. "' not found" end
					end
				end)
				local used = {}
				for _, e in ipairs(Mas.skills) do
					if e.on then used[#used + 1] = e end
				end
				if #used > 0 then -- dùng skill đã ghi: gọi thẳng remote, không cần bấm phím
					Mas.status = "replaying " .. #used .. " recorded skill(s)"
					for _, e in ipairs(used) do
						if Mas.on and farming then
							pcall(replaySkill, e, troot, hrp.Position)
							task.wait(0.25)
						end
					end
				elseif VIM or (keypress and keyrelease) then
					local names = {}
					for _, k in ipairs(SKILL_KEYS) do
						if Mas.keys[k] then names[#names + 1] = k end
					end
					Mas.status = #names > 0 and ("pressing " .. table.concat(names, " ")) or "no skill key selected"
					for _, k in ipairs(names) do
						if Mas.on and farming then
							pcall(pressKey, k)
							task.wait(0.2)
						end
					end
				else
					Mas.status = "no way to press keys: use Record skills"
				end
			end
		end
	end
end)

-- ================= GUI =================
local function buildGui()
	local parentGui = (gethui and gethui()) or player:WaitForChild("PlayerGui")
	local old = parentGui:FindFirstChild("AutoFarmGUI")
	if old then old:Destroy() end
	local oldBlur = Lighting:FindFirstChild("AutoFarmBlur")
	if oldBlur then oldBlur:Destroy() end

	-- bảng màu: đen là chủ đạo, đỏ chỉ làm điểm nhấn
	local C = {
		bg = Color3.fromRGB(8, 8, 10),
		panel = Color3.fromRGB(26, 13, 17),
		panel2 = Color3.fromRGB(40, 18, 25),
		hover = Color3.fromRGB(66, 24, 34),
		red = Color3.fromRGB(205, 30, 50),
		redHi = Color3.fromRGB(240, 70, 90),
		redDark = Color3.fromRGB(70, 12, 20),
		text = Color3.fromRGB(235, 235, 235),
		muted = Color3.fromRGB(140, 140, 150),
		track = Color3.fromRGB(34, 34, 40),
		bg2 = Color3.fromRGB(5, 5, 7),
	}

	local function tw(obj, t, props, style, dir)
		local tween = TweenService:Create(obj, TweenInfo.new(t,
			style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
		tween:Play()
		return tween
	end

	local function corner(o, r)
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0, r or 6)
		c.Parent = o
		return c
	end

	local function stroke(o, color, th, tr)
		local s = Instance.new("UIStroke")
		s.Color = color
		s.Thickness = th or 1
		s.Transparency = tr or 0
		s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		s.Parent = o
		return s
	end

	gui = Instance.new("ScreenGui")
	gui.Name = "AutoFarmGUI"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 999
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = parentGui

	local blur = Instance.new("BlurEffect")
	blur.Name = "AutoFarmBlur"
	blur.Size = 0
	blur.Parent = Lighting

	-- ---------- lưu / nạp cài đặt (qua server khác, mở lại menu) ----------
	local SAVE_FILE = "MinhDz_settings.json"
	local NO_SAVE = { ["Record skills"] = true, ["Record purchase"] = true, ["Spectate"] = true, ["Save settings"] = true, ["Start Mastery Farm"] = true }
	local Save = { enabled = false, loading = false, pending = false, toggles = {}, values = {}, picks = {} }

	function Save.write()
		if not writefile then return end
		local data = { enabled = Save.enabled, toggles = {}, values = {}, picks = {} }
		for k, t in pairs(Save.toggles) do data.toggles[k] = t.on end
		for k, v in pairs(Save.values) do data.values[k] = v.get() end
		for k, p in pairs(Save.picks) do
			local cur = p.get()
			if cur then data.picks[k] = cur end
		end
		pcall(function() writefile(SAVE_FILE, HttpService:JSONEncode(data)) end)
	end

	function Save.dirty()
		if Save.loading or not Save.enabled or Save.pending then return end
		Save.pending = true
		task.delay(0.5, function()
			Save.pending = false
			Save.write()
		end)
	end

	function Save.load()
		if not (readfile and isfile and isfile(SAVE_FILE)) then return end
		local ok, data = pcall(function() return HttpService:JSONDecode(readfile(SAVE_FILE)) end)
		if not ok or type(data) ~= "table" or not data.enabled then return end
		Save.loading = true
		for k, v in pairs(data.values or {}) do
			if Save.values[k] then pcall(Save.values[k].set, v) end
		end
		for k, v in pairs(data.picks or {}) do
			if Save.picks[k] then pcall(Save.picks[k].select, v) end
		end
		for k, on in pairs(data.toggles or {}) do
			if on and Save.toggles[k] then pcall(Save.toggles[k].apply, true) end
		end
		Save.enabled = true
		if Save.toggle then Save.toggle.set(true) end
		Save.loading = false
	end

	-- ---------- hiệu ứng sáng bóng đỏ đen ----------
	local function rgbSeq(list)
		local keys = {}
		for i, k in ipairs(list) do
			keys[i] = ColorSequenceKeypoint.new(k[1], Color3.fromRGB(k[2], k[3], k[4]))
		end
		return ColorSequence.new(keys)
	end

	local function loopTween(obj, t, props, delayTime)
		TweenService:Create(obj, TweenInfo.new(t, Enum.EasingStyle.Linear,
			Enum.EasingDirection.InOut, -1, false, delayTime or 0), props):Play()
	end

	-- viền đỏ đen có vệt sáng chạy vòng
	local function glowBorder(strokeObj, t)
		strokeObj.Color = Color3.new(1, 1, 1)
		local g = Instance.new("UIGradient")
		g.Color = rgbSeq({ { 0, 40, 0, 6 }, { 0.35, 150, 10, 30 }, { 0.5, 255, 120, 130 },
			{ 0.65, 150, 10, 30 }, { 1, 10, 0, 2 } })
		g.Parent = strokeObj
		loopTween(g, t, { Rotation = 360 })
	end

	-- lớp bóng kính: trên sáng, dưới tối
	local function gloss(o)
		local g = Instance.new("UIGradient")
		g.Color = rgbSeq({ { 0, 255, 255, 255 }, { 0.5, 205, 205, 205 }, { 1, 150, 150, 150 } })
		g.Rotation = 90
		g.Parent = o
	end

	-- ---------- widget helpers ----------
	local function makeBtn(text, callback)
		local b = Instance.new("TextButton")
		b.AutoButtonColor = false
		b.BackgroundColor3 = C.panel2
		b.TextColor3 = C.text
		b.Font = Enum.Font.GothamMedium
		b.TextSize = 12
		I(b, "Text", text)
		b.Size = UDim2.new(1, 0, 0, 28)
		corner(b, 6)
		gloss(b)
		local st = stroke(b, C.redDark, 1)
		b.MouseEnter:Connect(function()
			tw(b, 0.12, { BackgroundColor3 = C.hover })
			tw(st, 0.12, { Color = C.red })
		end)
		b.MouseLeave:Connect(function()
			tw(b, 0.12, { BackgroundColor3 = C.panel2 })
			tw(st, 0.12, { Color = C.redDark })
		end)
		b.MouseButton1Down:Connect(function()
			tw(b, 0.06, { BackgroundColor3 = C.redDark })
		end)
		b.MouseButton1Up:Connect(function()
			tw(b, 0.12, { BackgroundColor3 = C.hover })
		end)
		if callback then b.MouseButton1Click:Connect(callback) end
		return b
	end

	local function makeToggle(label, onChange)
		-- Hàng: tên bên trái, công tắc (pill) bên phải. Toàn bộ hàng bấm được.
		local t = { on = false }
		local row = Instance.new("TextButton")
		row.AutoButtonColor = false
		row.Text = ""
		row.BackgroundColor3 = C.panel
		row.Size = UDim2.new(1, 0, 0, 32)
		corner(row, 6)
		gloss(row)
		stroke(row, C.redDark, 1, 0.35)

		local lbl = Instance.new("TextLabel")
		lbl.BackgroundTransparency = 1
		lbl.Size = UDim2.new(1, -62, 1, 0)
		lbl.Position = UDim2.fromOffset(10, 0)
		lbl.Font = Enum.Font.GothamMedium
		lbl.TextSize = 12
		lbl.TextColor3 = C.text
		lbl.TextXAlignment = Enum.TextXAlignment.Left
		lbl.TextTruncate = Enum.TextTruncate.AtEnd
		I(lbl, "Text", label)
		lbl.Parent = row

		local track = Instance.new("Frame")
		track.Size = UDim2.fromOffset(38, 20)
		track.Position = UDim2.new(1, -48, 0.5, -10)
		track.BackgroundColor3 = C.track
		track.BorderSizePixel = 0
		track.Parent = row
		corner(track, 10)
		gloss(track)

		local knob = Instance.new("Frame")
		knob.Size = UDim2.fromOffset(14, 14)
		knob.Position = UDim2.new(0, 3, 0.5, -7)
		knob.BackgroundColor3 = Color3.fromRGB(150, 150, 158)
		knob.BorderSizePixel = 0
		knob.Parent = track
		corner(knob, 7)

		local hover = false
		local function render()
			tw(row, 0.12, { BackgroundColor3 = hover and C.panel2 or C.panel })
			tw(track, 0.15, { BackgroundColor3 = t.on and C.red or C.track })
			tw(knob, 0.15, {
				Position = UDim2.new(0, t.on and 21 or 3, 0.5, -7),
				BackgroundColor3 = t.on and Color3.new(1, 1, 1) or Color3.fromRGB(150, 150, 158),
			})
		end

		row.MouseEnter:Connect(function() hover = true render() end)
		row.MouseLeave:Connect(function() hover = false render() end)
		row.MouseButton1Click:Connect(function()
			t.on = not t.on
			render()
			if onChange then onChange(t.on) end
			Save.dirty()
		end)

		function t.set(v)
			t.on = v
			render()
		end
		function t.setLabel(l)
			I(lbl, "Text", l)
		end
		function t.apply(v) -- dùng khi nạp cài đặt: đổi công tắc và chạy hành động
			t.set(v)
			if onChange then onChange(v) end
		end
		t.button = row
		if not NO_SAVE[label] then Save.toggles[label] = t end
		return t
	end

	local function styleBox(b)
		b.BackgroundColor3 = C.panel
		b.TextColor3 = C.text
		b.PlaceholderColor3 = C.muted
		b.Font = Enum.Font.Gotham
		b.TextSize = 12
		b.ClearTextOnFocus = false
		b.BorderSizePixel = 0
		corner(b, 6)
		local st = stroke(b, C.redDark, 1)
		b.Focused:Connect(function() tw(st, 0.15, { Color = C.red }) end)
		b.FocusLost:Connect(function() tw(st, 0.15, { Color = C.redDark }) end)
	end

	local function makeLabel(text, size, color)
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1
		if text ~= "" then I(l, "Text", text) else l.Text = "" end
		l.TextColor3 = color or C.text
		l.Font = Enum.Font.Gotham
		l.TextSize = size or 12
		l.TextXAlignment = Enum.TextXAlignment.Left
		l.TextWrapped = true
		return l
	end

	local function makeDraggable(handle, frame)
		local state = { moved = false }
		local dragging, dragStart, startPos
		handle.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1
				or input.UserInputType == Enum.UserInputType.Touch then
				dragging = true
				state.moved = false
				dragStart = input.Position
				startPos = frame.Position
				input.Changed:Connect(function()
					if input.UserInputState == Enum.UserInputState.End then
						dragging = false
					end
				end)
			end
		end)
		UIS.InputChanged:Connect(function(input)
			if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
				or input.UserInputType == Enum.UserInputType.Touch) then
				local d = input.Position - dragStart
				if d.Magnitude > 5 then state.moved = true end
				frame.Position = UDim2.new(
					startPos.X.Scale, startPos.X.Offset + d.X,
					startPos.Y.Scale, startPos.Y.Offset + d.Y
				)
			end
		end)
		return state
	end

	-- nhãn thông báo: lưu bản tiếng Anh, tự dịch lại khi đổi ngôn ngữ. Trả về hàm đặt chữ.
	local function msgSink(label)
		local raw = ""
		langHooks[#langHooks + 1] = function() label.Text = tr(raw) end
		return function(text)
			raw = text or ""
			label.Text = tr(raw)
		end
	end

	-- mũi tên "v" vẽ bằng 2 thanh xoay (xoay cả khối 180 độ thành "^"), tránh ký tự đặc biệt bị hiện ô vuông
	local function chevron(parent)
		local c = Instance.new("Frame")
		c.AnchorPoint = Vector2.new(0.5, 0.5)
		c.Size = UDim2.fromOffset(12, 8)
		c.Position = UDim2.new(1, -18, 0.5, 0)
		c.BackgroundTransparency = 1
		c.Parent = parent
		for i = 1, 2 do
			local a = Instance.new("Frame")
			a.AnchorPoint = Vector2.new(0.5, 0.5)
			a.Size = UDim2.fromOffset(7, 2)
			a.Position = UDim2.fromOffset(i == 1 and 3.5 or 8.5, 4)
			a.Rotation = (i == 1) and 45 or -45
			a.BackgroundColor3 = C.redHi
			a.BorderSizePixel = 0
			a.Parent = c
		end
		return c
	end

	-- Dropdown: hàng có tên + giá trị đang chọn + mũi tên xuống/lên; bấm để mở danh sách.
	-- getOptions() -> { tên, ... };  getValue() -> tên đang chọn;  onSelect(tên)
	-- translateOpts: dịch tên lựa chọn khi đổi ngôn ngữ (vd Fast Attack), false cho tên vũ khí / người chơi
	local PERSIST_DD = { ["Attack Mode"] = true, ["Weapon"] = true, ["Farm Mode"] = true,
		["Fruit"] = true, ["Mastery Mode"] = true, ["Aim Mode"] = true, ["Weapon 2"] = true }
	local function makeDropdown(place, labelEn, getOptions, getValue, onSelect, translateOpts)
		local self = {}
		if PERSIST_DD[labelEn] then
			local rawSelect = onSelect
			Save.picks[labelEn] = { get = getValue, select = function(v)
				rawSelect(v)
				if self.refresh then self.refresh() end
			end }
			onSelect = function(v)
				rawSelect(v)
				Save.dirty()
			end
		end
		local wrap = Instance.new("Frame")
		wrap.Size = UDim2.new(1, 0, 0, 0)
		wrap.AutomaticSize = Enum.AutomaticSize.Y
		wrap.BackgroundTransparency = 1
		local wl = Instance.new("UIListLayout")
		wl.Padding = UDim.new(0, 3)
		wl.SortOrder = Enum.SortOrder.LayoutOrder
		wl.Parent = wrap
		place(wrap)
		self.wrap = wrap

		local head = Instance.new("TextButton")
		head.LayoutOrder = 1
		head.Size = UDim2.new(1, 0, 0, 32)
		head.AutoButtonColor = false
		head.Text = ""
		head.BackgroundColor3 = C.panel
		corner(head, 6)
		gloss(head)
		stroke(head, C.redDark, 1, 0.35)
		head.Parent = wrap

		local lbl = makeLabel(labelEn, 12, C.text)
		lbl.Size = UDim2.new(0.42, 0, 1, 0)
		lbl.Position = UDim2.fromOffset(10, 0)
		lbl.TextWrapped = false
		lbl.TextTruncate = Enum.TextTruncate.AtEnd
		lbl.Parent = head

		local val = makeLabel("", 12, C.redHi)
		val.Size = UDim2.new(0.58, -40, 1, 0)
		val.Position = UDim2.new(0.42, 0, 0, 0)
		val.TextXAlignment = Enum.TextXAlignment.Right
		val.TextWrapped = false
		val.TextTruncate = Enum.TextTruncate.AtEnd
		val.Parent = head

		local arrow = chevron(head)

		local listF = Instance.new("ScrollingFrame")
		listF.LayoutOrder = 2
		listF.Size = UDim2.new(1, 0, 0, 0)
		listF.BackgroundColor3 = C.panel
		listF.BorderSizePixel = 0
		listF.ScrollBarThickness = 3
		listF.ScrollBarImageColor3 = C.red
		listF.CanvasSize = UDim2.new()
		listF.AutomaticCanvasSize = Enum.AutomaticSize.Y
		listF.Visible = false
		corner(listF, 6)
		stroke(listF, C.redDark, 1)
		local ll = Instance.new("UIListLayout")
		ll.Padding = UDim.new(0, 2)
		ll.Parent = listF
		local lp = Instance.new("UIPadding")
		lp.PaddingTop = UDim.new(0, 3)
		lp.PaddingLeft = UDim.new(0, 3)
		lp.PaddingRight = UDim.new(0, 3)
		lp.Parent = listF
		listF.Parent = wrap

		local open = false
		local function shown(name) return translateOpts and tr(name) or name end

		local function renderValue()
			local v = getValue()
			val.Text = v and shown(v) or tr("None")
		end

		local function rebuild()
			for _, c in ipairs(listF:GetChildren()) do
				if c:IsA("TextButton") then c:Destroy() end
			end
			local opts = getOptions()
			local cur = getValue()
			for _, name in ipairs(opts) do
				local b = Instance.new("TextButton")
				b.Size = UDim2.new(1, 0, 0, 22)
				b.AutoButtonColor = false
				b.Text = shown(name)
				b.TextSize = 12
				b.Font = Enum.Font.Gotham
				b.TextColor3 = C.text
				b.BackgroundColor3 = (name == cur) and C.red or C.panel2
				b.Parent = listF
				corner(b, 4)
				b.MouseButton1Click:Connect(function()
					onSelect(name)
					renderValue()
					self.close()
				end)
			end
			if #opts == 0 then
				local b = Instance.new("TextButton")
				b.Size = UDim2.new(1, 0, 0, 22)
				b.AutoButtonColor = false
				b.Text = tr("(empty)")
				b.TextSize = 12
				b.Font = Enum.Font.Gotham
				b.TextColor3 = C.muted
				b.BackgroundColor3 = C.panel2
				b.Parent = listF
				corner(b, 4)
			end
			listF.Size = UDim2.new(1, 0, 0, math.clamp(math.max(#opts, 1) * 24 + 6, 30, 126))
		end

		function self.close()
			open = false
			listF.Visible = false
			tw(arrow, 0.15, { Rotation = 0 })
		end

		function self.refresh()
			renderValue()
			if open then rebuild() end
		end

		head.MouseButton1Click:Connect(function()
			if open then
				self.close()
				return
			end
			open = true
			rebuild()
			listF.Visible = true
			tw(arrow, 0.15, { Rotation = 180 })
		end)

		langHooks[#langHooks + 1] = function() self.refresh() end
		renderValue()
		return self
	end

	-- ---------- nút nổi bật/tắt menu ----------
	local fab = Instance.new("TextButton")
	fab.Size = UDim2.fromOffset(52, 52)
	fab.Position = UDim2.new(0, 12, 0.5, -26)
	fab.AutoButtonColor = false
	fab.BackgroundColor3 = C.bg
	fab.TextColor3 = C.red
	fab.Font = Enum.Font.GothamBold
	fab.TextSize = 20
	fab.Text = ""
	fab.Parent = gui
	corner(fab, 26)
	local fabImage = loadFabImage()
	if fabImage then
		local pic = Instance.new("ImageLabel")
		pic.Size = UDim2.fromScale(1, 1)
		pic.BackgroundTransparency = 1
		pic.Image = fabImage
		pic.ScaleType = Enum.ScaleType.Crop
		pic.Parent = fab
		corner(pic, 26)
	else -- executor không hỗ trợ ảnh: dùng biểu tượng 3 gạch
		for i = 1, 3 do
			local line = Instance.new("Frame")
			line.Size = UDim2.fromOffset(20, 2)
			line.Position = UDim2.new(0.5, -10, 0.5, -7 + (i - 1) * 6)
			line.BackgroundColor3 = C.red
			line.BorderSizePixel = 0
			line.Parent = fab
			corner(line, 1)
		end
	end
	glowBorder(stroke(fab, C.red, 2.5), 2.5)

	-- ---------- cửa sổ chính (kiểu hub: sidebar trái + nội dung phải) ----------
	local MAIN_W, MAIN_H, SIDE_W, TOP_H = 480, 344, 112, 44
	local TAB_H, TAB_Y0 = 30, 8

	local main = Instance.new("Frame")
	main.ClipsDescendants = true
	main.Size = UDim2.fromOffset(MAIN_W, MAIN_H)
	main.Position = UDim2.new(0, 70, 0.5, -MAIN_H / 2)
	main.BackgroundColor3 = C.bg
	main.BackgroundTransparency = 0.02
	main.BorderSizePixel = 0
	main.Parent = gui
	corner(main, 10)
	glowBorder(stroke(main, C.redDark, 2), 4)

	local uiScale = Instance.new("UIScale")
	uiScale.Parent = main

	-- thanh tiêu đề
	local header = Instance.new("Frame")
	header.Size = UDim2.new(1, 0, 0, TOP_H)
	header.BackgroundColor3 = C.bg2
	header.BorderSizePixel = 0
	header.Parent = main

	local hLine = Instance.new("Frame")
	hLine.Size = UDim2.new(1, 0, 0, 1)
	hLine.Position = UDim2.new(0, 0, 1, -1)
	hLine.BackgroundColor3 = C.redDark
	hLine.BorderSizePixel = 0
	hLine.Parent = header

	-- vệt sáng quét ngang thanh tiêu đề
	header.ClipsDescendants = true
	local sheen = Instance.new("Frame")
	sheen.Size = UDim2.new(0, 80, 1, 0)
	sheen.Position = UDim2.new(0, -90, 0, 0)
	sheen.BackgroundColor3 = Color3.fromRGB(255, 50, 70)
	sheen.BorderSizePixel = 0
	local sheenGrad = Instance.new("UIGradient")
	sheenGrad.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.5, 0.7),
		NumberSequenceKeypoint.new(1, 1),
	})
	sheenGrad.Parent = sheen
	sheen.Parent = header
	loopTween(sheen, 2.2, { Position = UDim2.new(1, 10, 0, 0) }, 1.2)

	local function shineText(label)
		label.TextColor3 = Color3.new(1, 1, 1)
		label.TextStrokeColor3 = Color3.new(0, 0, 0)
		label.TextStrokeTransparency = 0.3
		label.ZIndex = 2
		local g = Instance.new("UIGradient")
		g.Color = rgbSeq({ { 0, 120, 8, 24 }, { 0.3, 235, 30, 55 }, { 0.5, 255, 215, 220 },
			{ 0.7, 235, 30, 55 }, { 1, 120, 8, 24 } })
		g.Offset = Vector2.new(-1, 0)
		g.Parent = label
		loopTween(g, 2.2, { Offset = Vector2.new(1, 0) }, 0.4)
	end

	local title = Instance.new("TextLabel")
	title.BackgroundTransparency = 1
	title.Text = "Projeto remasterizado"
	title.Font = Enum.Font.GothamBlack
	title.TextSize = 16
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.Size = UDim2.fromOffset(200, 24)
	title.Position = UDim2.fromOffset(12, 5)
	title.Parent = header
	shineText(title)

	-- chữ nhỏ: thấp hơn, nằm về bên phải tiêu đề (không nằm dưới chữ "remasterizado")
	local credit = Instance.new("TextLabel")
	credit.BackgroundTransparency = 1
	credit.Text = "made by MinhDz"
	credit.Font = Enum.Font.GothamBold
	credit.TextSize = 10
	credit.TextXAlignment = Enum.TextXAlignment.Left
	credit.Size = UDim2.fromOffset(100, 14)
	credit.Position = UDim2.fromOffset(216, 25)
	credit.Parent = header
	shineText(credit)

	local function headerBtn(text, xOff)
		local b = Instance.new("TextButton")
		b.Size = UDim2.fromOffset(24, 20)
		b.Position = UDim2.new(1, xOff, 0.5, -10)
		b.AutoButtonColor = false
		b.BackgroundColor3 = C.panel
		b.TextColor3 = C.text
		b.Font = Enum.Font.GothamBold
		b.TextSize = 13
		b.Text = text
		b.Parent = header
		corner(b, 5)
		b.MouseEnter:Connect(function() tw(b, 0.12, { BackgroundColor3 = C.redDark }) end)
		b.MouseLeave:Connect(function() tw(b, 0.12, { BackgroundColor3 = C.panel }) end)
		return b
	end
	local minBtn = headerBtn("-", -56)
	local closeBtn = headerBtn("X", -28)

	local collapsed = false
	minBtn.MouseButton1Click:Connect(function()
		collapsed = not collapsed
		tw(main, 0.25, { Size = UDim2.fromOffset(MAIN_W, collapsed and TOP_H or MAIN_H) }, Enum.EasingStyle.Quint)
	end)

	-- thân menu có kích thước cố định để thu gọn không làm vỡ bố cục
	local body = Instance.new("Frame")
	body.Size = UDim2.new(1, 0, 0, MAIN_H - TOP_H)
	body.Position = UDim2.fromOffset(0, TOP_H)
	body.BackgroundTransparency = 1
	body.Parent = main

	-- sidebar
	local tabNames = { "Main", "Visual", "Player", "Shop", "Mastery", "Stats", "Misc" }
	local side = Instance.new("Frame")
	side.Size = UDim2.new(0, SIDE_W, 1, 0)
	side.BackgroundColor3 = C.bg2
	side.BorderSizePixel = 0
	side.Parent = body

	local sideLine = Instance.new("Frame")
	sideLine.Size = UDim2.new(0, 1, 1, 0)
	sideLine.Position = UDim2.new(1, -1, 0, 0)
	sideLine.BackgroundColor3 = C.redDark
	sideLine.BorderSizePixel = 0
	sideLine.Parent = side

	local sideSel = Instance.new("Frame")
	sideSel.Size = UDim2.new(1, -14, 0, TAB_H - 4)
	sideSel.Position = UDim2.fromOffset(6, TAB_Y0 + 2)
	sideSel.BackgroundColor3 = Color3.fromRGB(110, 30, 45)
	sideSel.BorderSizePixel = 0
	sideSel.Parent = side
	corner(sideSel, 6)
	local selGrad = Instance.new("UIGradient")
	selGrad.Color = rgbSeq({ { 0, 255, 90, 110 }, { 1, 90, 40, 50 } })
	selGrad.Parent = sideSel

	-- thanh đỏ đứng bên trái tab đang chọn
	local indicator = Instance.new("Frame")
	indicator.Size = UDim2.fromOffset(3, 16)
	indicator.Position = UDim2.fromOffset(0, TAB_Y0 + (TAB_H - 16) / 2)
	indicator.BackgroundColor3 = C.red
	indicator.BorderSizePixel = 0
	indicator.Parent = side
	corner(indicator, 2)

	local tabButtons = {}
	for i, name in ipairs(tabNames) do
		local b = Instance.new("TextButton")
		b.Size = UDim2.new(1, -14, 0, TAB_H)
		b.Position = UDim2.fromOffset(6, TAB_Y0 + (i - 1) * (TAB_H + 2))
		b.BackgroundTransparency = 1
		I(b, "Text", name)
		b.Font = Enum.Font.GothamMedium
		b.TextSize = 13
		b.TextColor3 = C.muted
		b.TextXAlignment = Enum.TextXAlignment.Left
		b.Parent = side
		local bp = Instance.new("UIPadding")
		bp.PaddingLeft = UDim.new(0, 12)
		bp.Parent = b
		tabButtons[name] = b
	end

	-- ---------- chọn ngôn ngữ (góc dưới trái menu) ----------
	local langLbl = makeLabel("Language", 10, C.muted)
	langLbl.Size = UDim2.new(1, -20, 0, 14)
	langLbl.Position = UDim2.new(0, 12, 1, -52)
	langLbl.Parent = side

	local langBtn = Instance.new("TextButton")
	langBtn.Size = UDim2.new(1, -14, 0, 26)
	langBtn.Position = UDim2.new(0, 6, 1, -34)
	langBtn.AutoButtonColor = false
	langBtn.BackgroundColor3 = C.panel2
	langBtn.Font = Enum.Font.GothamMedium
	langBtn.TextSize = 12
	langBtn.TextColor3 = C.text
	langBtn.TextXAlignment = Enum.TextXAlignment.Left
	langBtn.Text = "English"
	langBtn.Parent = side
	corner(langBtn, 6)
	stroke(langBtn, C.redDark, 1)
	local langPad = Instance.new("UIPadding")
	langPad.PaddingLeft = UDim.new(0, 10)
	langPad.Parent = langBtn
	local langArrow = chevron(langBtn)
	langArrow.Position = UDim2.new(1, -14, 0.5, 0)
	langArrow.Rotation = 180 -- danh sách mở lên trên nên mũi tên chỉ lên

	local LANGS = { { "en", "English" }, { "vi", "Tiếng Việt" } }
	local langList = Instance.new("Frame")
	langList.Size = UDim2.new(1, -14, 0, #LANGS * 26 + 6)
	langList.Position = UDim2.new(0, 6, 1, -58 - (#LANGS * 26 + 6))
	langList.BackgroundColor3 = C.panel
	langList.BorderSizePixel = 0
	langList.Visible = false
	langList.ZIndex = 10
	langList.Parent = side
	corner(langList, 6)
	stroke(langList, C.red, 1)

	local function closeLang()
		langList.Visible = false
		tw(langArrow, 0.15, { Rotation = 180 })
	end

	for i, l in ipairs(LANGS) do
		local code, name = l[1], l[2]
		local b = Instance.new("TextButton")
		b.Size = UDim2.new(1, -8, 0, 22)
		b.Position = UDim2.fromOffset(4, 4 + (i - 1) * 26)
		b.AutoButtonColor = false
		b.BackgroundColor3 = C.panel2
		b.Font = Enum.Font.Gotham
		b.TextSize = 12
		b.TextColor3 = C.text
		b.Text = name
		b.ZIndex = 11
		b.Parent = langList
		corner(b, 4)
		b.MouseButton1Click:Connect(function()
			langBtn.Text = name
			setLang(code)
			for _, c in ipairs(langList:GetChildren()) do
				if c:IsA("TextButton") then
					c.BackgroundColor3 = (c.Text == name) and C.red or C.panel2
				end
			end
			closeLang()
		end)
		if code == LANG then b.BackgroundColor3 = C.red end
	end

	langBtn.MouseButton1Click:Connect(function()
		if langList.Visible then
			closeLang()
		else
			langList.Visible = true
			tw(langArrow, 0.15, { Rotation = 0 })
		end
	end)


	local content = Instance.new("Frame")
	content.Size = UDim2.new(1, -SIDE_W, 1, 0)
	content.Position = UDim2.fromOffset(SIDE_W, 0)
	content.BackgroundTransparency = 1
	content.ClipsDescendants = true
	content.Parent = body

	local PAGE_POS = UDim2.fromOffset(10, 6)
	local function newPage()
		-- Frame thường (không dùng CanvasGroup) để đỡ tốn tài nguyên render
		local pg = Instance.new("Frame")
		pg.Size = UDim2.new(1, -20, 1, -12)
		pg.Position = PAGE_POS
		pg.BackgroundTransparency = 1
		pg.Visible = false
		pg.Parent = content

		local sc = Instance.new("ScrollingFrame")
		sc.Size = UDim2.fromScale(1, 1)
		sc.BackgroundTransparency = 1
		sc.BorderSizePixel = 0
		sc.ScrollBarThickness = 3
		sc.ScrollBarImageColor3 = C.red
		sc.CanvasSize = UDim2.new()
		sc.AutomaticCanvasSize = Enum.AutomaticSize.Y
		sc.Parent = pg

		local lay = Instance.new("UIListLayout")
		lay.Padding = UDim.new(0, 6)
		lay.SortOrder = Enum.SortOrder.LayoutOrder
		lay.Parent = sc
		local pad = Instance.new("UIPadding")
		pad.PaddingRight = UDim.new(0, 8)
		pad.PaddingBottom = UDim.new(0, 8)
		pad.Parent = sc

		local order = 0
		local function place(o)
			order += 1
			o.LayoutOrder = order
			o.Parent = sc
			return o
		end
		return pg, sc, place
	end

	local pages, places = {}, {}
	for _, n in ipairs(tabNames) do
		local pg, _, place = newPage()
		pages[n] = pg
		places[n] = place
	end

	-- tiêu đề nhóm (như "Auto Farm", "Farm Settings")
	local function makeSection(place, text)
		local l = makeLabel(text, 14, C.text)
		l.Font = Enum.Font.GothamBold
		l.Size = UDim2.new(1, 0, 0, 22)
		place(l)
		return l
	end

	-- nhóm điều khiển: xếp dọc từng hàng
	local function newGrid(place, rows)
		local g = Instance.new("Frame")
		g.BackgroundTransparency = 1
		g.Size = UDim2.new(1, 0, 0, 0)
		g.AutomaticSize = Enum.AutomaticSize.Y
		local gl = Instance.new("UIListLayout")
		gl.Padding = UDim.new(0, 6)
		gl.SortOrder = Enum.SortOrder.LayoutOrder
		gl.Parent = g
		place(g)
		local n = 0
		return function(obj)
			n += 1
			obj.LayoutOrder = n
			obj.Parent = g
		end
	end

	-- thanh trượt (kéo hoặc gõ số vào ô giá trị)
	local function numberRow(place, text, default, minV, maxV, step, onChange)
		local row = Instance.new("Frame")
		row.Size = UDim2.new(1, 0, 0, 34)
		row.BackgroundColor3 = C.panel
		corner(row, 6)
		gloss(row)
		stroke(row, C.redDark, 1, 0.35)
		place(row)

		local lbl = makeLabel(text, 12, C.text)
		lbl.Size = UDim2.new(0, 84, 1, 0)
		lbl.Position = UDim2.fromOffset(10, 0)
		lbl.TextWrapped = false
		lbl.TextTruncate = Enum.TextTruncate.AtEnd
		lbl.Parent = row

		local vbox = Instance.new("TextBox")
		vbox.Size = UDim2.fromOffset(52, 22)
		vbox.Position = UDim2.fromOffset(96, 6)
		vbox.TextXAlignment = Enum.TextXAlignment.Center
		styleBox(vbox)
		vbox.Parent = row

		local bar = Instance.new("Frame")
		bar.Size = UDim2.new(1, -176, 0, 6)
		bar.Position = UDim2.new(0, 158, 0.5, -3)
		bar.BackgroundColor3 = C.track
		bar.BorderSizePixel = 0
		bar.Parent = row
		corner(bar, 3)

		local fill = Instance.new("Frame")
		fill.Size = UDim2.new(0, 0, 1, 0)
		fill.BackgroundColor3 = C.red
		fill.BorderSizePixel = 0
		fill.Parent = bar
		corner(fill, 3)

		local knob = Instance.new("Frame")
		knob.Size = UDim2.fromOffset(12, 12)
		knob.Position = UDim2.new(1, -6, 0.5, -6)
		knob.BackgroundColor3 = Color3.fromRGB(235, 235, 240)
		knob.BorderSizePixel = 0
		knob.Parent = fill
		corner(knob, 6)

		local hit = Instance.new("TextButton")
		hit.Size = UDim2.new(1, 12, 0, 26)
		hit.Position = UDim2.new(0, -6, 0.5, -13)
		hit.BackgroundTransparency = 1
		hit.Text = ""
		hit.Parent = bar

		local value = default
		local function setValue(v, fire)
			v = math.clamp(v, minV, maxV)
			v = minV + math.floor((v - minV) / step + 0.5) * step
			v = math.floor(v * 100 + 0.5) / 100
			value = v
			local alpha = (maxV > minV) and ((v - minV) / (maxV - minV)) or 0
			fill.Size = UDim2.new(alpha, 0, 1, 0)
			vbox.Text = tostring(v)
			if fire then
				onChange(v)
				Save.dirty()
			end
		end

		local dragging = false
		local function fromX(x)
			local w = bar.AbsoluteSize.X
			if w <= 0 then return end
			local a = math.clamp((x - bar.AbsolutePosition.X) / w, 0, 1)
			setValue(minV + a * (maxV - minV), true)
		end

		hit.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1
				or input.UserInputType == Enum.UserInputType.Touch then
				dragging = true
				fromX(input.Position.X)
				input.Changed:Connect(function()
					if input.UserInputState == Enum.UserInputState.End then
						dragging = false
					end
				end)
			end
		end)
		UIS.InputChanged:Connect(function(input)
			if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
				or input.UserInputType == Enum.UserInputType.Touch) then
				fromX(input.Position.X)
		end
		end)
		vbox.FocusLost:Connect(function() setValue(tonumber(vbox.Text) or value, true) end)

		Save.values[text] = { get = function() return value end, set = function(v) setValue(v, true) end }
		setValue(default, true)
		return vbox
	end

	-- điều hướng dựng TRƯỚC nội dung các trang: nếu một trang lỗi thì tab / kéo menu / bật tắt menu vẫn dùng được
	local showTab, setAutoLevel
	-- =====================================================
	-- TAB SWITCH + MENU OPEN/CLOSE
	-- =====================================================
	local currentPage = nil
	function showTab(name)
		for i, n in ipairs(tabNames) do
			local active = (n == name)
			tw(tabButtons[n], 0.15, { TextColor3 = active and C.text or C.muted })
			local pg = pages[n]
			if active then
				if currentPage ~= name then
					pg.Position = PAGE_POS + UDim2.fromOffset(18, 0)
					pg.Visible = true
					tw(pg, 0.25, { Position = PAGE_POS }, Enum.EasingStyle.Quint)
				end
				local y = TAB_Y0 + (i - 1) * (TAB_H + 2)
				tw(sideSel, 0.25, { Position = UDim2.fromOffset(6, y + 2) }, Enum.EasingStyle.Quint)
				tw(indicator, 0.25, { Position = UDim2.fromOffset(0, y + (TAB_H - 16) / 2) }, Enum.EasingStyle.Quint)
			else
				pg.Visible = false
			end
		end
		currentPage = name
	end
	for n, b in pairs(tabButtons) do
		b.MouseButton1Click:Connect(function() showTab(n) end)
	end

	local menuOpen = false
	local function setMenu(open)
		menuOpen = open
		if open then
			main.Visible = true
			uiScale.Scale = 0.9
			tw(uiScale, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
			tw(blur, 0.3, { Size = BLUR_SIZE })
		else
			tw(uiScale, 0.18, { Scale = 0.9 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			tw(blur, 0.2, { Size = 0 })
			task.delay(0.2, function()
				if not menuOpen then main.Visible = false end
			end)
		end
	end

	local fabDrag = makeDraggable(fab, fab)
	makeDraggable(header, main)
	fab.MouseButton1Click:Connect(function()
		if fabDrag.moved then return end
		setMenu(not menuOpen)
	end)
	closeBtn.MouseButton1Click:Connect(function() setMenu(false) end)

	local okBuild, errBuild = pcall(function()
	-- =====================================================
	-- MAIN PAGE (Auto Farm Level)
	-- =====================================================
	local placeMain = places.Main
	local autoLevelT

	makeSection(placeMain, "Farm")
	autoLevelT = makeToggle("Start Farm", function(on) setAutoLevel(on) end)
	placeMain(autoLevelT.button)

	local FARM_MODES = { level = "Level", near = "Near", candy = "Candy",
		mas_level = "Mastery: Level", mas_near = "Mastery: Near", mas_best = "Mastery: Best" }
	makeDropdown(placeMain, "Farm Mode",
		function() return { "Level", "Near", "Candy" } end,
		function() return FARM_MODES[mainFarmMode] end,
		function(opt)
			mainFarmMode = (opt == "Near" and "near") or (opt == "Candy" and "candy") or "level"
			if farming and not Mas.on then setAutoLevel(true) end -- đổi chế độ khi đang chạy: khởi động lại ở chế độ mới
		end, false)

	-- Auto Chest (chạm từ xa tất cả rương)
	local chestT
	chestT = makeToggle("Auto Chest", function(on) setAutoChest(on) end)
	placeMain(chestT.button)
	function ui.setChestLabel()
		chestT.setLabel(autoChest and ("Auto Chest  |  left " .. chestFound .. "  -  collected " .. chestCollected) or "Auto Chest")
	end

	local MODE_NAMES = { fast = "Fast Attack", super = "Super Fast Attack", legit = "Legit Attack" }
	makeDropdown(placeMain, "Attack Mode",
		function() return { "Fast Attack", "Super Fast Attack", "Legit Attack" } end,
		function() return MODE_NAMES[attackMode] end,
		function(opt)
			attackMode = (opt == "Legit Attack" and "legit") or (opt == "Super Fast Attack" and "super") or "fast"
			if Farm.weapon2DD then Farm.weapon2DD.wrap.Visible = (attackMode == "super") end -- chỉ Super mới chọn được 2 vũ khí
			if farming then setAttackFlags(true) end -- đang farm thì đổi kiểu đánh ngay
			ui.updateStatus()
		end, true)

	makeDropdown(placeMain, "Weapon", getWeaponNames,
		function() return selectedWeapon end,
		function(name)
			selectedWeapon = name
			local char, _, hum = getChar()
			if char and attackMode ~= "super" then pcall(ensureEquipped, char, hum) end
			ui.updateStatus()
		end, false)

	-- Weapon 2: chỉ hiện và chỉ dùng khi Attack Mode = Super Fast Attack
	Farm.weapon2DD = makeDropdown(placeMain, "Weapon 2",
		function()
			local list = { "None" }
			for _, n in ipairs(getWeaponNames()) do list[#list + 1] = n end
			return list
		end,
		function() return Farm.weapon2 end,
		function(name)
			Farm.weapon2 = (name ~= "None") and name or nil
			ui.updateStatus()
		end, false)
	Farm.weapon2DD.wrap.Visible = (attackMode == "super")

	makeSection(placeMain, "Settings")
	numberRow(placeMain, "Height", farmHeight, -50, 200, 1, function(v) farmHeight = v end)
	numberRow(placeMain, "Attack delay", attackDelay, 0.05, 5, 0.05, function(v) attackDelay = v end)
	numberRow(placeMain, "Super delay", Farm.superDelay, 0.02, 1, 0.01, function(v) Farm.superDelay = v end)

	local status = makeLabel("", 11, C.muted)
	status.Size = UDim2.new(1, 0, 0, 0)
	status.AutomaticSize = Enum.AutomaticSize.Y
	placeMain(status)

	function ui.updateStatus()
		local lines = {}
		if Level.mode then
			lines[#lines + 1] = "Level: " .. tostring(Level.cur or "?") .. "  ->  " .. tostring(Quest.tbl or "no quest yet")
		end
		if farming then lines[#lines + 1] = "Mode: " .. FARM_MODES[farmMode] end
		if farming and Mas.on then lines[#lines + 1] = "Mastery farm: skills only, no normal attack. Turn off Start Farm to stop." end
		local tName = (farmMode == "level") and selectedName or (target and target.Name)
		local weaponTxt = selectedWeapon or "?"
		if attackMode == "super" and Farm.weapon2 and Farm.weapon2 ~= selectedWeapon then
			weaponTxt = weaponTxt .. " <-> " .. Farm.weapon2
		end
		lines[#lines + 1] = "Target: " .. (tName or "none") .. "  |  Weapon: " .. weaponTxt
		if farming and farmMode ~= "level" and Farm.note then lines[#lines + 1] = Farm.note end
		if farming and Farm.atkNote then lines[#lines + 1] = Farm.atkNote end
		if Quest.active then
			lines[#lines + 1] = "Quest: " .. Quest.tbl .. "  |  Number: " .. Quest.num
			lines[#lines + 1] = "Kills: " .. kills .. "/" .. questNeed
		end
		if Level.mode and Level.note then lines[#lines + 1] = Level.note end
		if autoChest and chestInfo ~= "" then lines[#lines + 1] = chestInfo end
		local t = tr(table.concat(lines, "\n"))
		if status.Text ~= t then status.Text = t end
	end

	-- =====================================================
	-- VISUAL PAGE (ESP, Fullbright)
	-- =====================================================
	local placeVis = places.Visual
	makeSection(placeVis, "ESP")
	local espGrid = newGrid(placeVis, 3)
	local function espToggle(label, kind)
		espGrid(makeToggle(label, function(on)
			Esp.on[kind] = on
			pcall(Esp.step)
		end).button)
	end
	espToggle("ESP Player", "player")
	espToggle("ESP Chest", "chest")
	espToggle("ESP Enemies", "mob")

	makeSection(placeVis, "Lighting")
	placeVis(makeToggle("Fullbright", function(on) Bright.set(on) end).button)

	-- =====================================================
	-- PLAYER PAGE
	-- =====================================================
	local placePl = places.Player
	makeSection(placePl, "Player")
	local specT, plDrop

	plDrop = makeDropdown(placePl, "Select player", Plr.list,
		function() return Plr.selected end,
		function(name) Plr.selected = name end, false)

	local plInfo = makeLabel("", 11, C.muted)
	plInfo.Size = UDim2.new(1, 0, 0, 0)
	plInfo.AutomaticSize = Enum.AutomaticSize.Y
	local plSet = msgSink(plInfo)

	local plGrid = newGrid(placePl, 1)
	plGrid(makeBtn("Refresh", function()
		if Plr.selected and not Plr.get() then
			Plr.selected = nil
			if Plr.spectating then Plr.setSpectate(false) end
			specT.set(false)
		end
		plDrop.refresh()
		plSet("Players online: " .. (#Players:GetPlayers() - 1))
	end))

	specT = makeToggle("Spectate", function(on)
		if on then
			if not Plr.get() then
				specT.set(false)
				plSet("Select a player first")
				return
			end
			plSet("Spectating: " .. Plr.selected)
		else
			plSet("Stopped spectating")
		end
		Plr.setSpectate(on)
	end)
	plGrid(specT.button)

	plGrid(makeBtn("Instant TP to player", function()
		if not Plr.get() then plSet("Select a player first") return end
		plSet(Plr.tpInstant() and ("Teleported to " .. Plr.selected) or "Player has no character yet")
	end))
	plGrid(makeBtn("Teleport to player", function()
		if not Plr.get() then plSet("Select a player first") return end
		plSet(Plr.tpFly() and ("Flying to player: " .. Plr.selected) or "Player has no character yet")
	end))
	placePl(plInfo)

	-- cập nhật danh sách khi có người vào/ra server
	function ui.playerChanged()
		if Plr.selected and not Plr.get() then Plr.selected = nil end
		if not Plr.spectating then specT.set(false) end
		plDrop.refresh()
	end

	makeSection(placePl, "Movement")
	placePl(makeToggle("Walk Speed", function(on) setSpeed(on) end).button)
	numberRow(placePl, "Speed", speedValue, 0, 500, 1, function(v) speedValue = v end)
	placePl(makeToggle("Jump Power", function(on) setJump(on) end).button)
	numberRow(placePl, "Jump", jumpValue, 0, 500, 1, function(v) jumpValue = v end)


	makeSection(placePl, "Island")
	local islandPick
	makeDropdown(placePl, "Island", listIslands,
		function() return islandPick end,
		function(name)
			islandPick = name
			tpIsland(name)
		end, false)

	makeSection(placePl, "Aim")
	local fovCircle = Instance.new("Frame")
	fovCircle.AnchorPoint = Vector2.new(0.5, 0.5)
	fovCircle.Position = UDim2.fromScale(0.5, 0.5)
	fovCircle.BackgroundTransparency = 1
	fovCircle.Visible = false
	fovCircle.Parent = gui
	corner(fovCircle, 9999)
	stroke(fovCircle, C.red, 1.5, 0.35)
	local function fovRefresh()
		fovCircle.Size = UDim2.fromOffset(Aim.fov * 2, Aim.fov * 2)
		fovCircle.Visible = Aim.on
	end
	local aimT
	aimT = makeToggle("Aim Skill", function(on)
		if on and not Hook.install() then
			aimT.set(false)
			ui.miscInfo("Executor does not support recording (hookmetamethod)")
			return
		end
		Aim.on = on
		fovRefresh()
	end)
	placePl(aimT.button)
	makeDropdown(placePl, "Aim Mode",
		function() return { "Monster", "Player" } end,
		function() return Aim.mode == "player" and "Player" or "Monster" end,
		function(opt)
			Aim.mode = opt == "Player" and "player" or "monster"
			Aim.root = nil
		end, false)
	numberRow(placePl, "Aim FOV", Aim.fov, 50, 1000, 10, function(v)
		Aim.fov = v
		fovRefresh()
	end)
	numberRow(placePl, "Aim distance", Aim.range, 50, 1000, 10, function(v) Aim.range = v end)
	numberRow(placePl, "Aim prediction", Aim.lead, 0, 1, 0.05, function(v) Aim.lead = v end)
	fovRefresh()

	-- =====================================================
	-- SHOP PAGE
	-- =====================================================
	local placeShop = places.Shop
	makeSection(placeShop, "Shop")
	local shopHint = makeLabel("Tap an item to buy it from anywhere.", 11, C.muted)
	shopHint.Size = UDim2.new(1, 0, 0, 0)
	shopHint.AutomaticSize = Enum.AutomaticSize.Y
	placeShop(shopHint)
	local shopMsg = msgSink(shopHint)
	for _, it in ipairs(Shop.items) do
		placeShop(makeBtn(it.label, function()
			task.spawn(function()
				local ok, res = Shop.buy(it)
				if not ok then
					shopMsg(it.label .. ": failed (" .. tostring(res) .. ")")
				elseif res ~= nil and type(res) ~= "table" then
					shopMsg(it.label .. ": sent, server replied " .. tostring(res))
				else
					shopMsg(it.label .. ": sent")
				end
			end)
		end))
	end

	-- =====================================================
	-- MASTERY PAGE
	-- =====================================================
	local placeMas = places.Mastery
	makeSection(placeMas, "Mastery")
	local masInfo = makeLabel("", 12, C.text)
	masInfo.Size = UDim2.new(1, 0, 0, 0)
	masInfo.AutomaticSize = Enum.AutomaticSize.Y

	local function masRefresh()
		if not Mastery.tool then
			masInfo.Text = tr("Pick a tool first")
			return
		end
		local list = Mastery.find(Mastery.tool)
		if #list == 0 then
			masInfo.Text = tr("No Mastery file found for this tool")
			return
		end
		local mx = list[1].max and tostring(list[1].max.Value) or "?"
		masInfo.Text = "Mastery: " .. tostring(list[1].v.Value) .. " / " .. mx
	end

	makeDropdown(placeMas, "Tool", Mastery.tools,
		function() return Mastery.tool end,
		function(name)
			Mastery.tool = name
			masRefresh()
		end, false)
	placeMas(masInfo)
	local masGrid = newGrid(placeMas, 1)
	masGrid(makeBtn("Set 600", function()
		if not Mastery.tool then masInfo.Text = tr("Pick a tool first") return end
		if Mastery.set(Mastery.tool, MASTERY_TARGET) == 0 then
			masInfo.Text = tr("No Mastery file found for this tool")
		else
			masRefresh()
		end
	end))
	masGrid(makeBtn("Set 600 (all tools)", function()
		masInfo.Text = Mastery.setAll(MASTERY_TARGET) .. " Mastery file -> " .. MASTERY_TARGET
	end))
	placeMas(makeToggle("Auto set 600 (all tools)", function(on)
		Mastery.auto = on
		masInfo.Text = tr(on and "Auto Mastery on: keeping every tool at 600" or "Auto Mastery off")
	end).button)

	-- =====================================================
	-- STATS PAGE
	-- =====================================================
	local placeStat = places.Stats
	makeSection(placeStat, "Stats")

	local statHint = makeLabel("Select stats to add points to (several = points split evenly)", 11, C.muted)
	statHint.Size = UDim2.new(1, 0, 0, 0)
	statHint.AutomaticSize = Enum.AutomaticSize.Y
	placeStat(statHint)

	local statGrid = newGrid(placeStat, math.ceil(#STAT_NAMES / 2))
	for _, sname in ipairs(STAT_NAMES) do
		local st = makeToggle(STAT_LABELS[sname] or sname, function(on)
			Stat.selected[sname] = on or nil
			Stat.skip[sname] = nil
		end)
		statGrid(st.button)
	end

	local statPoints = makeLabel("", 12, C.text)
	statPoints.Size = UDim2.new(1, 0, 0, 18)
	placeStat(statPoints)
	local statPtsSet = msgSink(statPoints)
	statPtsSet("Points left: ?")

	numberRow(placeStat, "Points", Stat.amount, 1, 9999, 1, function(v)
		Stat.amount = math.max(1, math.floor(v))
	end)

	local statInfoLabel = makeLabel("", 11, C.muted)
	statInfoLabel.Size = UDim2.new(1, 0, 0, 0)
	statInfoLabel.AutomaticSize = Enum.AutomaticSize.Y
	local statSet = msgSink(statInfoLabel)
	function Stat.notify(text, isErr)
		statInfoLabel.TextColor3 = isErr and C.redHi or C.muted
		statSet(text)
	end

	local statBtnGrid = newGrid(placeStat, 1)
	statBtnGrid(makeBtn("Add Points", function()
		task.spawn(function()
			local pts = Stat.getPoints()
			local total = Stat.amount
			if pts and total > pts then total = pts end
			Stat.run(total)
		end)
	end))
	statBtnGrid(makeBtn("Add All", function()
		task.spawn(function()
			local pts = Stat.getPoints()
			if not pts then
				Stat.notify("[X] Cannot read the remaining points", true)
				return
			end
			Stat.run(pts)
		end)
	end))

	local autoStatT = makeToggle("Auto Stat", function(on)
		Stat.auto = on
		Stat.skip = {}
		if on and next(Stat.selected) == nil then
			Stat.notify("No stat selected, pick some above", true)
		elseif on then
			Stat.notify("Auto Stat: adding all remaining points automatically", false)
		else
			Stat.notify("Auto Stat stopped", false)
		end
	end)
	placeStat(autoStatT.button)
	placeStat(statInfoLabel)

	-- =====================================================
	-- MISC PAGE
	-- =====================================================
	local placeMisc = places.Misc
	makeSection(placeMisc, "Misc")

	local miscGrid = newGrid(placeMisc, 1)
	miscGrid(makeBtn("Rejoin", rejoin))
	miscGrid(makeBtn("Server Hop", serverHop))

	-- Anti AFK: game kick khi đứng yên ~20 phút. Bắt sự kiện Idled rồi giả lập thao tác chuột,
	-- thêm 1 lần giả lập mỗi 55s phòng trường hợp Idled không bắn; tắt các handler Idled của game nếu executor hỗ trợ
	local AFK = { on = false, conn = nil, cons = {} }
	local function afkPoke()
		pcall(function()
			VirtualUser:CaptureController()
			VirtualUser:ClickButton2(Vector2.new(0, 0))
		end)
	end
	local function setAntiAfk(on)
		AFK.on = on
		if AFK.conn then
			AFK.conn:Disconnect()
			AFK.conn = nil
		end
		for _, c in ipairs(AFK.cons) do pcall(function() c:Enable() end) end -- trả lại handler của game
		AFK.cons = {}
		if on then
			if getconnections then
				local ok, list = pcall(getconnections, player.Idled)
				if ok and type(list) == "table" then
					for _, c in ipairs(list) do
						if pcall(function() c:Disable() end) then AFK.cons[#AFK.cons + 1] = c end
					end
				end
			end
			AFK.conn = player.Idled:Connect(afkPoke)
			afkPoke()
		end
	end
	task.spawn(function()
		while task.wait(55) do
			if AFK.on then afkPoke() end
		end
	end)

	local afkT = makeToggle("Anti AFK", function(on)
		setAntiAfk(on)
		ui.miscInfo(on and "Anti AFK on: you will not be kicked for idling" or "Anti AFK off")
	end)
	placeMisc(afkT.button)

	-- Auto Execute: bật thì xếp AUTO_EXECUTE_SCRIPT vào hàng đợi của executor (queue_on_teleport);
	-- script chạy lại ở server mới sẽ tự bật lại công tắc này (qua Save settings) nên đổi server nhiều lần vẫn chạy
	local qot
pcall(function()
		local g = (getgenv and getgenv()) or _G
		qot = g.queue_on_teleport or (g.syn and g.syn.queue_on_teleport) or (g.fluxus and g.fluxus.queue_on_teleport)
	end)
	local autoExecT = makeToggle("Auto Execute", function(on)
		if not on then
			ui.miscInfo("Auto Execute off (already queued code still runs on the next server change)")
		elseif not qot then
			ui.miscInfo("Executor does not support queue_on_teleport")
		elseif AUTO_EXECUTE_SCRIPT:match("^%s*$") then
			ui.miscInfo("AUTO_EXECUTE_SCRIPT is empty: paste your script into the code")
		else
			local ok = pcall(qot, AUTO_EXECUTE_SCRIPT)
			ui.miscInfo(ok and "Auto Execute on: script will run again after changing server" or "Auto Execute failed to queue")
		end
	end)
	placeMisc(autoExecT.button)

	Save.toggle = makeToggle("Save settings", function(on)
		Save.enabled = on
		Save.write()
		ui.miscInfo(on and "Settings are saved and restored after changing server" or "Settings saving off")
	end)
	placeMisc(Save.toggle.button)
	placeMisc(makeBtn("Save now", function() Save.write() end))

	local miscLabel = makeLabel("", 11, C.muted)
	miscLabel.Size = UDim2.new(1, 0, 0, 0)
	miscLabel.AutomaticSize = Enum.AutomaticSize.Y
	placeMisc(miscLabel)
	local miscSet = msgSink(miscLabel)
	function ui.miscInfo(text) miscSet(text) end

	-- Bắt đầu / dừng farm (dùng chung cho Start Farm và Mastery Farm)
	local function applyFarm(on)
		Quest.reset()
		Quest.rejected = {}
		Level.mode, farming = on and farmMode == "level", on
		Level.cur, Level.note, Level.label = nil, nil, nil
		target, Farm.note, Farm.nextPick, Farm.hover = nil, nil, 0, nil
		Farm.wander.tag = nil
		Farm.candy, Farm.cIslands = nil, nil
		if on and (farmMode == "near" or farmMode == "mas_near") then
			local _, hrp = getChar()
			Farm.origin = hrp and hrp.Position -- tâm vùng 500 stud = nơi bạn đứng lúc bấm Start
		end
		setAttackFlags(on and farmMode:sub(1, 4) ~= "mas_") -- farm mastery chỉ dùng skill, không đánh thường
		ui.updateStatus()
	end

	-- Start Farm: bấm 1 lần -> theo Farm Mode (Level / Near / Candy)
	function setAutoLevel(on)
		autoLevelT.set(on)
		farmMode = mainFarmMode
		applyFarm(on)
	end


	-- cập nhật số điểm còn lại khi đang xem tab Stats
	task.spawn(function()
		while task.wait(1) do
			if menuOpen and currentPage == "Stats" then
				local pts = Stat.getPoints()
				statPtsSet("Points left: " .. (pts and tostring(pts) or "?"))
			end
		end
	end)
	end)
	if not okBuild then
		warn("MinhDz GUI error:", errBuild)
		local el = makeLabel("Error while building the menu: " .. tostring(errBuild), 11, Color3.fromRGB(255, 120, 120))
		el.Size = UDim2.new(1, 0, 0, 0)
		el.AutomaticSize = Enum.AutomaticSize.Y
		el.Parent = places.Main
	end

	-- Khởi động
	langHooks[#langHooks + 1] = function() ui.updateStatus() end
	task.spawn(function() -- cập nhật trạng thái cho Near / Candy (Level đã có vòng riêng)
		while task.wait(0.5) do
			if farming and farmMode ~= "level" then
				ui.updateStatus()
				if ui.masStatus then ui.masStatus() end
			end
		end
	end)
	ui.updateStatus()
	showTab("Main")
	setMenu(true)
	task.delay(2, Save.load) -- chờ game tải xong rồi nạp lại những gì đã bật
end

buildGui()
