-- AutoFarm v7 (giao diện kiểu hub: sidebar trái, công tắc, thanh trượt, dropdown)
-- Main: Auto Chest, Auto Farm Level (đọc level từ TextLabel "Lv. N" -> chọn quest theo LEVEL_QUESTS -> dò Number -> farm),
--       dropdown Attack Mode (Fast / Legit; Fast = cầm -> RemoteEvent("CM"..step, step) -> cất vũ khí mỗi 2 frame, ~8 hit/s), dropdown Weapon, (Auto Team ở Misc),
--       Settings: Height; No Anim luôn bật khi dùng Fast
-- Visual: ESP Player / Chest / Enemies, Fullbright
-- Player: chọn người chơi (dropdown), Refresh, Spectate, TP tức thời / bay tới, Walk Speed, Jump Power
-- Teleport: TP đảo / NPC     Stats: cộng điểm     Misc: Rejoin, Server Hop, Anti AFK, Auto Execute, Auto Rejoin (mặc định tắt, 10 phút), Save settings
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
local SCRIPT_VERSION = "v167" -- hiện trong console và Misc để biết đang chạy bản nào

-- Thế hệ của bản script: chạy lại script (kể cả Auto Execute + tự chạy tay) thì bản cũ tự dừng, không còn 2 bản cùng farm,
-- cùng quét và cùng gửi lệnh (nguyên nhân làm đơ máy).
local MD = {}
do
	local g = (getgenv and getgenv()) or _G
	g.MinhDzGen = (g.MinhDzGen or 0) + 1
	MD.gen = g.MinhDzGen
	function MD.alive() return g.MinhDzGen == MD.gen end
	function MD.loop(signal, fn)
		local c
		c = signal:Connect(function(...)
			if not MD.alive() then c:Disconnect() return end
			fn(...)
		end)
		return c
	end
end
local AUTO_EXECUTE_SCRIPT = [==[
loadstring(game:HttpGet("https://raw.githubusercontent.com/skibidioile761/minhdz/refs/heads/main/projectremastered.lua"))()
]==]
local LEGIT_DELAY = 0.04         -- delay Legit Attack (spam click)
local KILLS_FOR_QUEST = 5        -- số kill mặc định nếu không tự xác định được
local CHEST_NAMES = { "Chest1", "Chest2", "Chest3" }
local CHEST_INTERVAL = 0.6       -- chu kỳ chạm rương (giây)
local BLUR_SIZE = 8              -- độ mờ nền khi mở menu
local BOSS_NUMBER = 3            -- Number này là boss
local ISLAND_HEIGHT = 150        -- TP đảo: độ cao dự phòng nếu không dò được mặt đất
local ISLAND_RAY_UP = 600        -- TP đảo: bắn tia từ độ cao này xuống để tìm mặt đảo
local PROBE_MAX = 3              -- Auto Level: thử Number 1..PROBE_MAX cho mỗi bảng quest
local TP_SPEED = 300             -- tốc độ bay khi TP đảo/NPC (studs/giây)
local STAT_NAMES = { "Melee", "Defense", "Sword", "Gun", "Demon Fruit" } -- tên gửi lên RequestAddStat
local STAT_LABELS = { ["Demon Fruit"] = "Blox Fruits" }                    -- tên hiển thị trong menu
local STAT_INTERVAL = 1          -- Auto Stat: chu kỳ kiểm tra điểm còn lại (giây)

-- Auto Level: { level tối thiểu, tên quest (Table) }, xếp tăng dần theo level.
-- Script chọn quest cuối cùng có level tối thiểu <= level hiện tại; nếu server từ chối
-- thì thử quest thấp hơn kế tiếp (tối đa LEVEL_TRIES quest). Bảng viết từ trí nhớ: sửa cho đúng game của bạn.
local MAX_LEVEL = 750 -- level tối đa của game
local LEVEL_QUESTS = {
	{ 0,   "BanditQuest1" },
	{ 10,  "JungleQuest" }, -- đảo khỉ: từ level 10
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
local attackMode = "fast"          -- "fast" (cầm -> RemoteEvent, xoá animation đánh) | "legit" (click)
local speedOn = false
local farmHeight = 9             -- chỉnh trong menu
local attackDelay = 0.3          -- chỉnh trong menu
local speedValue = 50

local kills = 0
local target = nil
local selectedName = nil              -- quái đã chọn (hoặc tự xác định từ quest)
local selectedWeapon = "Combat"       -- vũ khí đã chọn
local questNeed = KILLS_FOR_QUEST
local bossInfo = nil              -- {tbl, name}: bảng quest có Number boss (mọi quest, không riêng Auto Level)

local Level = { mk = { c = {}, n = 0 },                         -- Auto Level (farm theo level)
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
	aura = on and attackMode == "fast" -- fast: vòng riêng gửi RemoteEvent (xem Fast Attack bên dưới)
	legitAttack = on and attackMode == "legit"
end

-- ================= LANGUAGE (English mặc định, có Tiếng Việt) =================
-- Toàn bộ chữ trong code viết bằng tiếng Anh; khi chọn Tiếng Việt thì dịch qua 2 bảng dưới đây:
--   VI_EXACT: nhãn (khớp nguyên chuỗi)    VI_FRAG: thông báo (thay từng cụm, cụm dài thay trước)
local LANG = "en"
local langHooks = {}                 -- hàm chạy lại khi đổi ngôn ngữ

local VI_EXACT = {
	["No Quest"] = "Không làm quest",
	["Near"] = "Gần nhất",
	["Level"] = "Cấp độ",
	["Candy"] = "Kẹo", ["Info"] = "Thông tin", ["Race"] = "Tộc", ["Time in server"] = "Thời gian trong server", ["Server uptime"] = "Server đã hoạt động", ["not found"] = "không tìm thấy",
	["Auto Equip Accessories"] = "Tự đeo phụ kiện",
	["Refresh Boss"] = "Làm mới Boss",
	["Farm Boss"] = "Cày Boss",
	["Farm All Boss"] = "Cày tất cả Boss",
	["Farm Mastery"] = "Cày Mastery",
	["Mastery fruit"] = "Trái Mastery",
	["Skill at HP %"] = "Dùng skill khi HP %",
	["Skill delay"] = "Độ trễ skill",
	["Start Farm Mastery"] = "Bắt đầu cày Mastery",
	["Only spam fruit"] = "Chỉ spam trái",
	["Pirates"] = "Hải tặc",
	["Marines"] = "Hải quân",
	["Auto Team"] = "Tự chọn phe",
	["Fix lag"] = "Giảm lag",
	["Server"] = "Server",
	["Auto Rejoin"] = "Tự rejoin",
	["Rejoin (min)"] = "Rejoin (phút)",
	["Auto Hop Server"] = "Tự đổi server",
	["Hop (min)"] = "Đổi server (phút)",
	["Boss"] = "Boss",
	["(no boss spawned)"] = "(chưa có boss)",
	["Shop"] = "Cửa hàng", ["Roll Candy"] = "Quay Candy", ["X2 EXP"] = "X2 EXP", ["Refund Stats"] = "Hoàn điểm chỉ số", ["Race Reroll"] = "Đổi lại Race", ["Tap an item to buy it from anywhere."] = "Bấm vào món để mua từ xa.",
	["Auto set Mastery (all tools)"] = "Tự chỉnh Mastery (mọi tool)", ["Auto Mastery on: keeping every tool at max"] = "Auto Mastery bật: giữ mọi tool ở mức tối đa", ["Auto Mastery off"] = "Auto Mastery đã tắt", ["Settings saving off"] = "Đã tắt lưu cài đặt",
	["Save settings"] = "Lưu cài đặt", ["Save now"] = "Lưu ngay", ["Settings are saved and restored after changing server"] = "Đã bật lưu cài đặt, tự nạp lại khi qua server khác",
	["Set 600"] = "Đặt 600", ["Set 600 (all tools)"] = "Đặt 600 (mọi tool)", ["Auto set 600 (all tools)"] = "Tự đặt 600 (mọi tool)",
	["Auto Mastery on: keeping every tool at 600"] = "Auto Mastery bật: giữ mọi tool ở 600",
	["Fruit Mastery Farm"] = "Farm Mastery trái", ["Fruit"] = "Trái", ["Mastery Mode"] = "Chế độ", ["Start Mastery Farm"] = "Bắt đầu farm Mastery",
	["searching monsters (visiting spawn points)..."] = "đang tìm quái (đi qua các điểm spawn)...",
	["no spawn points found for this mode"] = "không tìm thấy điểm spawn cho chế độ này",
	["cannot read your level"] = "không đọc được level của bạn", ["cannot read monster levels"] = "không đọc được level quái",
	["Fountain City island not found"] = "không tìm thấy đảo Fountain City", ["teleporting to Fountain City..."] = "đang TP tới Fountain City...",
	["Aim"] = "Aim", ["Aim Skill"] = "Aim skill", ["Aim FOV"] = "Aim FOV", ["Ken status"] = "Trạng thái Ken", ["On"] = "Bật", ["Off"] = "Tắt", ["Instant (Risking)"] = "Tức thì (Rủi ro)", ["Farm Ken"] = "Farm Ken (không rejoin)", ["Auto Farm Ken + Rejoin"] = "Tự farm Ken + rejoin", ["Ken"] = "Ken (Instinct)",
	["Exp %s/5000 | Dodges %s | Ken %s | %s"] = "Exp %s/5000 | Lần né %s | Ken %s | %s",
	["DONE"] = "Xong", ["Out of dodges: waiting above"] = "Hết lượt né: chờ trên đầu quái", ["no Galley Captain"] = "không có Galley Captain", ["Farming"] = "Đang farm", ["values not found"] = "không thấy InstinctExp/InstinctDodges",
	["Aim distance"] = "Khoảng cách aim", ["Aim prediction"] = "Đón đầu (giây)", ["Aim Mode"] = "Chế độ aim", ["Monster"] = "Quái", ["Player"] = "Người chơi",
	["No Cooldown Skill"] = "Skill không hồi chiêu", ["Skip skill busy"] = "Bỏ chờ skill trước (spam skill)", ["Skip action lock"] = "Bỏ khoá ActionTime (Dark Blade)", ["Dump skill (10s)"] = "Ghi thông tin skill (10s)", ["Dump skill scripts"] = "Lấy code skill (decompile)", ["Skill reset delay"] = "Reset bằng cất/cầm (giây, 0 = tắt)",
	["Spam recorded skills"] = "Spam skill đã ghi", ["Skill spam gap"] = "Nhịp spam skill (giây)", ["Record skills"] = "Ghi skill", ["Clear skills"] = "Xóa skill đã ghi",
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
	["waiting for monsters to respawn..."] = "đang chờ quái hồi sinh...",  ["Attack Mode"] = "Chế độ đánh", ["Teleport Mode"] = "Chế độ dịch chuyển", ["Teleport speed"] = "Tốc độ dịch chuyển", ["Menu size"] = "Cỡ menu", ["Second Farm"] = "Farm phụ", ["Menu scale (0 = default)"] = "Cỡ menu (0 = mặc định)", ["Auto Hop Kill All Boss"] = "Tự hop khi hết boss", ["Hop wait (s)"] = "Chờ trước khi hop (giây)", ["No boss left, switching server..."] = "Hết boss, đang chuyển server...",
	["Auto Hop Boss on: kill every boss, then switch server"] = "Auto Hop Boss bật: hạ hết boss rồi chuyển server", ["Auto Hop Boss off"] = "Auto Hop Boss đã tắt", ["Combat"] = "Chiến đấu", ["Menu effects"] = "Hiệu ứng menu", ["Weapon toggle (s)"] = "Bật/tắt vũ khí (giây)", ["Chest"] = "Rương", ["Performance"] = "Hiệu năng", ["Game"] = "Game", ["Menu"] = "Menu", ["Save"] = "Lưu", ["Menu color"] = "Màu menu", ["Instant"] = "Tức thời", ["Normal"] = "Bay thường",
	["Fast Attack"] = "Đánh nhanh", ["Legit Attack"] = "Đánh legit (click)", ["Weapon"] = "Vũ khí",
	["Settings"] = "Cài đặt", ["Auto Buso"] = "Tự bật Buso", ["Hide notifications"] = "Ẩn thông báo", ["Hide enemies"] = "Ẩn quái", ["Fast delay"] = "Độ trễ Fast", ["Auto Ken"] = "Tự bật Ken", ["Height"] = "Độ cao", ["Attack delay"] = "Độ trễ đánh", ["Super speed"] = "Tốc độ Super", 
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
	{ "Quest not found for boss ", "Không tìm được quest cho boss " },
	{ " first (hold it yourself, the script no longer equips weapons)", " trước (tự cầm, script không tự cầm nữa)" },
	{ "equip ", "hãy cầm " },
	{ "Skill: wrapped ", "Skill: đã bọc " },
	{ "Executor has no getgc", "Executor không có getgc" },
	{ "Fruit not found (tool named like Name-Name)", "Không thấy trái (tool dạng Tên-Tên)" },
	{ "Quest error:", "Lỗi quest:" },
	{ "no boss spawned", "chưa có boss xuất hiện" },
	{ " not spawned", " chưa xuất hiện" },
	{ " (took no damage for ", " (không gây được sát thương trong " },
	{ "s: safe zone or invulnerable?)", "s: vùng an toàn hoặc quái bất tử?)" },
	{ "skipped ", "bỏ qua " },
	{ "no weapon found (selected: ", "không thấy vũ khí (đang chọn: " },
	{ "no RemoteEvent in ", "không có RemoteEvent trong " },
	{ "' not found", "' không tìm thấy" },
	{ " recorded skill(s)", " skill đã ghi" },
	{ "replaying ", "đang phát lại " },
	{ "pressing ", "đang bấm " },
	{ "casting ", "đang dùng " },
	{ "flying to target", "đang bay tới mục tiêu" },
	{ " Mastery file -> ", " file Mastery -> " },
	{ ": failed (", ": lỗi (" },
	{ ": sent, server replied ", ": đã gửi, server trả về " },
	{ ": sent", ": đã gửi" },
	{ "Refresh Boss (", "Làm mới Boss (" },
	{ "Auto Rejoin on: rejoin every ", "Tự rejoin bật: rejoin mỗi " },
	{ " min", " phút" },
	{ "Auto Rejoin off", "Đã tắt tự rejoin" },
	{ "Auto Hop on: hop every ", "Tự đổi server bật: đổi mỗi " },
	{ "Auto Hop off", "Đã tắt tự đổi server" },
	{ "Cannot load WindUI. Check your internet / executor HttpGet.", "Không tải được WindUI. Kiểm tra mạng / HttpGet của executor." },
	{ "Error while building the menu: ", "Lỗi khi dựng menu: " },
	{ "Version ", "Phiên bản " },
	{ " | WARNING: another copy ", " | CẢNH BÁO: đang có bản khác " },
	{ " is already running, rejoin to clear it", " đang chạy, hãy rejoin để dọn" },
	{ "Mode: ", "Chế độ: " },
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
	{ "Executor cannot hook remotes: Silent aim will not work", "Executor không hook được remote: Silent aim không hoạt động" },
	{ "Farm Ken: DONE", "Farm Ken: xong (đủ 5000 exp)" },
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

local trCache, trCount = {}, 0 -- chỉ chứa bản dịch tiếng Việt
local function tr(s)
	if LANG ~= "vi" or type(s) ~= "string" or s == "" then return s end
	local e = VI_EXACT[s] or trCache[s]
	if e then return e end
	local orig = s
	for _, p in ipairs(VI_FRAG) do
		if s:find(p[1], 1, true) then s = plainReplace(s, p[1], p[2]) end
	end
	if trCount > 600 then trCache, trCount = {}, 0 end -- chuỗi có số thay đổi liên tục: không để bảng phình to
	trCache[orig], trCount = s, trCount + 1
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

-- ================= QUÁI / VŨ KHÍ =================
local function getContainer()
	return workspace:FindFirstChild("Enemies") or workspace
end

-- Duyệt model quái ngay dưới thư mục chứa (và 1 tầng thư mục con) thay vì GetDescendants: mỗi con quái có hàng chục part,
-- GetDescendants tạo bảng khổng lồ nhiều lần mỗi giây nên treo máy lâu sẽ bị khựng (GC). Chỉ khi không có workspace.Enemies mới quét kiểu cũ.
local function eachMobModel(container, fn)
	if container == workspace then
		for _, obj in ipairs(container:GetDescendants()) do
			if obj:IsA("Humanoid") and obj.Parent and obj.Parent:IsA("Model") then
				if fn(obj.Parent, obj) then return end
			end
		end
		return
	end
	for _, c in ipairs(container:GetChildren()) do
		if c:IsA("Model") then
			local hum = c:FindFirstChildOfClass("Humanoid")
			if hum and fn(c, hum) then return end
		elseif c:IsA("Folder") then
			for _, m in ipairs(c:GetChildren()) do
				if m:IsA("Model") then
					local hum = m:FindFirstChildOfClass("Humanoid")
					if hum and fn(m, hum) then return end
				end
			end
		end
	end
end

local mobCache, lastScan = {}, 0
local function scanMobs(force)
	local container = getContainer()
	local gap = container == workspace and 2 or 0.6
	if not force and os.clock() - lastScan < gap then return mobCache end
	lastScan = os.clock()
	local out = {}
	eachMobModel(container, function(m, hum)
		if hum.Health > 0 and m:FindFirstChild("HumanoidRootPart") and not Players:GetPlayerFromCharacter(m) then
			out[#out + 1] = m
		end
	end)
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

local function mobKey(n) -- bỏ "[Lv. 5]", số thứ tự... để so đúng tên quái (có nhớ kết quả: gọi rất nhiều lần mỗi giây)
	local MKC = Level.mk
	local c = MKC.c[n]
	if c then return c end
	local r = n:gsub("%b[]", ""):gsub("%b()", ""):gsub("[Ll][Vv]%.?%s*%d+", ""):gsub("%s*%d+$", "")
	r = (r:gsub("^%s+", ""):gsub("%s+$", ""):lower())
	if MKC.n > 3000 then MKC.c, MKC.n = {}, 0 end
	MKC.c[n], MKC.n = r, MKC.n + 1
	return r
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
-- Chỉ quét cả PlayerGui để tìm các gốc GUI có tên chứa "quest" mỗi 2 giây (hoặc khi chưa thấy);
-- các lần gọi còn lại chỉ duyệt bên trong các gốc đã nhớ nên nhẹ hơn rất nhiều
Level.roots, Level.rootsAt = {}, -10
function Level.refreshRoots(pg)
	local roots = {}
	for _, d in ipairs(pg:GetDescendants()) do
		if d.Name:lower():find("quest", 1, true) and not (gui and (d == gui or d:IsDescendantOf(gui))) then
			local nested = false
			for _, r in ipairs(roots) do
				if d:IsDescendantOf(r) then nested = true break end
			end
			if not nested then roots[#roots + 1] = d end
		end
	end
	Level.roots, Level.rootsAt = roots, os.clock()
end

local function eachQuestLabel(fn)
	local pg = player:FindFirstChild("PlayerGui")
	if not pg then return end
	if os.clock() - Level.rootsAt > (#Level.roots > 0 and 2 or 1.5) then Level.refreshRoots(pg) end
	if os.clock() - (Level.labelsAt or -10) > 1 or Level.labelsRoots ~= Level.roots then
		-- danh sách TextLabel trong các gốc GUI quest: dựng lại mỗi 1s (GetDescendants nặng), các lần gọi giữa đó chỉ đọc lại chữ
		local labels = {}
		for _, root in ipairs(Level.roots) do
			if root.Parent then
				local list = root:GetDescendants()
				list[#list + 1] = root
				for _, d in ipairs(list) do
					if d:IsA("TextLabel") then labels[#labels + 1] = d end
				end
			end
		end
		Level.labels, Level.labelsAt, Level.labelsRoots = labels, os.clock(), Level.roots
	end
	for _, d in ipairs(Level.labels or {}) do
		if d.Parent and d.Text ~= "" and isShown(d) then
			if fn(d) then return end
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
-- allowMax: chấp nhận chữ có MAX (HUD ở level tối đa hiện kiểu "Lv. 750 MAX"); chỉ dùng cho label HUD nằm ngoài GUI stat / quest / shop...
-- Chữ có MAX chỉ được nhận khi cả label đúng dạng HUD "Lv. 750 (MAX)" / "Lv. 750 MAX" / "Lv. 750 [MAX]";
-- còn "Melee Lv. 750 MAX" (bảng STATS) và mọi chữ khác có MAX vẫn bị bỏ qua
local function levelFromText(t)
	t = stripTags(t)
	if t:lower():find("max", 1, true) then
		return tonumber(t:match("^%s*[Ll][Vv]%.?%s*(%d+)%s*[%(%[]?%s*[Mm][Aa][Xx]%s*[%)%]]?%s*$"))
	end
	return tonumber(t:match("[Ll][Vv]%.?%s*(%d+)"))
end

-- Level đọc thẳng từ giá trị của game: LocalPlayer.Level (không cần đoán từ chữ trên màn hình)
function Level.value()
	local v = player:FindFirstChild("Level")
	if v and v:IsA("ValueBase") then return tonumber(v.Value) end
end

-- Ưu tiên: label chỉ chứa đúng "Lv. N" (HUD) ngoài các GUI stat/quest/shop; sau đó mới tới label lẫn chữ khác
function Level.get()
	local cached = Level.label
	if cached and cached.Parent then
		local v = levelFromText(cached.Text)
		if v then return v end
	end
	Level.label, Level.labelMax = nil, false

	local pg = player:FindFirstChild("PlayerGui")
	if not pg then return nil end
	local best, bestRank, bestLabel = nil, 99, nil
	for _, d in ipairs(pg:GetDescendants()) do
		if d:IsA("TextLabel") and d.Text ~= "" and not (gui and d:IsDescendantOf(gui)) then
			local v = levelFromText(d.Text)
			if v then
				local etxt = stripTags(d.Text)
				local exact = etxt:match("^%s*[Ll][Vv]%.?%s*%d+%s*$") ~= nil
					or etxt:match("^%s*[Ll][Vv]%.?%s*%d+%s*[%(%[]?%s*[Mm][Aa][Xx]%s*[%)%]]?%s*$") ~= nil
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
	if not best then
		-- level tối đa (750): HUD có thể hiện "Lv. 750 MAX" nên vòng trên bỏ qua; đọc lại, chỉ nhận label HUD ngoài các GUI bị bỏ qua
		for _, d in ipairs(pg:GetDescendants()) do
			if d:IsA("TextLabel") and d.Text ~= "" and not (gui and d:IsDescendantOf(gui)) and not inSkippedGui(d, pg) then
				local txt = stripTags(d.Text)
				if txt:match("^%s*[Ll][Vv]%.?%s*%d+%s*[%(%[]?%s*[Mm][Aa][Xx]%s*[%)%]]?%s*$") then
					Level.label, Level.labelMax = d, true
					return levelFromText(txt, true)
				end
			end
		end
		-- vẫn không đọc được nhưng lần trước đã ở level cao: coi là level tối đa để vẫn nhận quest cao nhất
		if Level.cur and Level.cur >= MAX_LEVEL - 50 then return MAX_LEVEL end
	end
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
-- Boss: { tên boss, bảng quest, level tối thiểu nhận quest }. Bảng quest/level viết theo bản gốc của game, nếu sai thì server từ chối
-- và script bỏ qua quest (vẫn đánh boss). Tên boss so không phân biệt hoa thường, bỏ "The " ở đầu.
-- { tên boss, tên bảng quest (nil = boss event không có quest), level tối thiểu, Number quest (mặc định BOSS_NUMBER = 3) }
-- Boss event không có quest: The Saw, Mob Leader, Saber Expert, Greybeard.
local BOSSES = {
	{ "Gorilla King", "JungleQuest", 20 },
	{ "Bobby", "BanditQuest1", 55 },
	{ "The Saw", nil, 100 },
	{ "Yeti", "SnowQuest", 110 },
	{ "Mob Leader", nil, 120 },
	{ "Vice Admiral", "MarineQuest2", 130 },
	{ "Saber Expert", nil, 200 },
	{ "Warden", "ImpelQuest", 220, 1 },       -- ImpelQuest: Number 1/2/3 đều là boss (Warden / Chief Warden / Swan)
	{ "Chief Warden", "ImpelQuest", 230, 2 },
	{ "Swan", "ImpelQuest", 240, 3 },
	{ "Magma Admiral", "MagmaQuest", 350 },
	{ "Fishman Lord", "FishmanQuest", 425 },
	{ "Wysper", "SkyExp1Quest", 500 },
	{ "Thunder God", "SkyExp2Quest", 575 },
	{ "Cyborg", "FountainQuest", 675 },
	{ "Ice Admiral", "IceSideQuest", 700 }, -- tên quest đoán theo game gốc: nếu sai thì báo lại
	{ "Greybeard", nil, 750 },
}
local Boss = { hop = false, hopWait = 6, on = false, all = false, name = BOSSES[1][1], questAt = 0, spawned = {} }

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
	Level.rootsAt = -10 -- vừa nhận quest: dựng lại danh sách GUI quest ngay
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
	local found
	eachMobModel(getContainer(), function(m, hum)
		if hum.Health > 0 and mobKey(m.Name) == want then found = m return true end
	end)
	if found or spawnedOnly then return found end
	-- quái ở xa có thể được game cất trong ReplicatedStorage (chỉ khi không thấy ở map).
	-- Lập chỉ mục tối đa 1 lần / 8s: trước đây quét cả ReplicatedStorage mỗi lần gọi (vài lần/giây khi chờ quái hồi sinh)
	if os.clock() - (Level.rsAt or -99) > 8 then
		Level.rsAt, Level.rsIndex = os.clock(), {}
		for _, m in ipairs(RS:GetDescendants()) do
			if m:IsA("Model") then
				local k = mobKey(m.Name)
				local list = Level.rsIndex[k]
				if not list then list = {} Level.rsIndex[k] = list end
				list[#list + 1] = m
			end
		end
	end
	for _, m in ipairs(Level.rsIndex[want] or {}) do
		if m.Parent then
			local hum = m:FindFirstChildOfClass("Humanoid")
			if hum and hum.Health > 0 then return m end
		end
	end
end

local function readLevel()
	local lv = Level.value() -- LocalPlayer.Level; không có thì dùng cách cũ (Data.Level, rồi chữ trên màn hình)
	if not lv then
		local data = player:FindFirstChild("Data")
		local v = data and data:FindFirstChild("Level")
		lv = (v and tonumber(v.Value)) or Level.get()
	end
	-- level không bao giờ giảm: nếu đọc ra số thấp hơn nhiều so với lần trước thì đó là label khác (vd "[Lv. 5]" của quái), bỏ qua
	if lv and Level.cur and lv < Level.cur then return Level.cur end
	return lv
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
	while task.wait(0.2) and MD.alive() do
		if Level.mode then
			local ok, err = pcall(questStep)
			if not ok and (err ~= Level.lastErr or os.clock() - (Level.lastErrAt or 0) > 10) then -- không in lặp lại mỗi 0.2s
				Level.lastErr, Level.lastErrAt = err, os.clock()
				warn("Quest error:", err)
			end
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
local CANDY_MAX_LEVEL = 51    -- Candy: chỉ đánh quái dưới level này = 4 đảo: khởi đầu hải tặc (Bandit 5), khởi đầu hải quân (Trainee 5), đảo khỉ (Monkey 14, Gorilla 20), làng hải tặc (Pirate 35, Brute 45)
local ISLAND_FALLBACK = 1500  -- không đọc được danh sách đảo: coi 1500 stud là "cả đảo"
local CLUSTER_RADIUS = 150    -- các điểm spawn gần nhau gộp thành 1 điểm dừng
local DWELL = 0.8             -- đứng ở mỗi điểm spawn bao lâu (giây) để quái load / hồi sinh
local Farm = {
	-- Teleport Mode: "normal" = bay dần tới mục tiêu với tốc độ tpSpeed (stud/giây); "instant" = nhảy thẳng tới nơi
	tpMode = "normal", tpSpeed = 250, instantNext = false, ISLAND_DIST = 1500, dtAvg = 0.016, buso = false, ken = false, kenState = nil, nextBuso = 0, nextKen = 0, busoTries = 0, nextFind = 0, modelAt = 0,
	-- Candy: check = chu kỳ chọn quái (giây), arrive = chờ quái load khi mới tới đảo (không còn quét bãi quái),
	-- link = gộp điểm spawn cách nhau < link stud thành 1 đảo, mobRadius = quái cách điểm spawn <= mobRadius coi là thuộc đảo,
	-- respawn = đảo vừa quét xong thì sau bao lâu mới quay lại
	CANDY = { check = 0.3, dwell = 1.0, arrive = 1.5, link = 600, mobRadius = 400, respawn = 20 },
	cIslands = nil, cIslandsAt = -99, candy = nil,
	-- noAnim = xoá animation đánh khi dùng Fast Attack. equipWait = chờ server nhận vũ khí (Legit)
	noAnim = true, team = "Pirates", rejoinOn = false, rejoinMin = 10, rejoinAt = 0, frame = 0, nextMob = 0, enemyNear = false, equipWait = 0.02,
	-- chống đứng yên: mục tiêu không mất máu sau STUCK giây khi đang đánh (safe zone / bất tử) thì bỏ qua SKIP_FOR giây
	skip = setmetatable({}, { __mode = "k" }), watch = nil, STUCK = 4, SKIP_FOR = 30, atkNote = nil,
	origin = nil, note = nil, nextPick = 0, hover = nil,
	levelByName = {}, spawns = nil, spawnsAt = -99, bestTpAt = -99,
	wander = { tag = nil, list = {}, idx = 1, untilT = 0, builtAt = -99 },
}
-- khi không đọc được level của quái, Candy dùng danh sách quái level thấp này
local CANDY_FALLBACK = { "bandit", "trainee", "monkey", "gorilla", "pirate", "brute" }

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
	return Level.value() or (v and tonumber(v.Value)) or Level.get()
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
	Farm.instantNext = true -- vào đảo mới: TP tức thời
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

local function bossKey(n)
	return (mobKey(n):lower():gsub("^the ", ""))
end

-- danh sách boss đang có mặt trong map (dùng cho dropdown và nút Refresh)
function Farm.scanBosses()
	local alive = {}
	eachMobModel(getContainer(), function(m, hum)
		if hum.Health > 0 then alive[bossKey(m.Name)] = true end
	end)
	local out = {}
	for _, b in ipairs(BOSSES) do
		if alive[bossKey(b[1])] then out[#out + 1] = b[1] end
	end
	Boss.spawned = out
	return out
end

-- Farm Boss: chọn boss đã chọn (hoặc boss nào đang xuất hiện, nếu Farm All Boss); tự nhận quest nếu đủ level.
-- Trước đây mỗi lần gọi quét lại toàn bộ quái MỖI boss một lượt (Farm All Boss = hàng chục lượt), mỗi model lại gsub+lower tên,
-- tạo closure mỗi boss -> rác bộ nhớ (GC) gây giật, nhất là khi đã hết boss và hàm bị gọi liên tục 4 lần/giây.
-- Giờ: 1 lượt duyệt duy nhất, tên đã chuẩn hoá được nhớ, hết boss thì chỉ quét lại mỗi 1s.
Farm.bossKeys, Farm.bossKeyN = {}, 0
local function bossKeyC(n)
	local c = Farm.bossKeys[n]
	if c then return c end
	if Farm.bossKeyN > 2000 then Farm.bossKeys, Farm.bossKeyN = {}, 0 end
	c = bossKey(n)
	Farm.bossKeys[n], Farm.bossKeyN = c, Farm.bossKeyN + 1
	return c
end

function Farm.pickBoss()
	local now = os.clock()
	local sel = Boss.all and "*" or Boss.name
	if Farm.bossSel ~= sel then -- đổi lựa chọn: dựng lại danh sách boss cần tìm (theo thứ tự ưu tiên của BOSSES)
		Farm.bossSel, Farm.bossIdle, Farm.bossList, Farm.bossWant = sel, nil, {}, {}
		for _, b in ipairs(BOSSES) do
			if Boss.all or b[1] == Boss.name then
				Farm.bossList[#Farm.bossList + 1] = b
				Farm.bossWant[bossKeyC(b[1])] = true
			end
		end
	end
	if Farm.bossIdle and now < Farm.bossIdle then return nil end -- vừa quét mà không có boss: nghỉ, khỏi quét lại liên tục
	local want, found = Farm.bossWant, {}
	eachMobModel(getContainer(), function(m, hum)
		if hum.Health > 0 then
			local k = bossKeyC(m.Name)
			if want[k] and not found[k] then found[k] = m end
		end
	end)
	for _, b in ipairs(Farm.bossList) do
		local m = found[bossKeyC(b[1])]
		if m then
			Farm.bossIdle = nil
			Farm.note = nil
			return m
		end
	end
	Farm.bossIdle = now + 1
	Farm.note = Boss.all and "no boss spawned" or ("boss " .. Boss.name .. " not spawned")
	return nil
end

-- Quest boss: chạy ở luồng riêng (nhận quest có chờ/yield nên không làm trong pickBoss, vốn chạy trong Heartbeat).
-- Trước đây quest chỉ nhận 1 lần lúc CHỌN boss (và bị chặn 20s + chặn khi GUI quest cũ còn hiện) nên khi Farm All Boss chuyển
-- sang boss khác thì quest boss trước vẫn còn -> không nhận quest mới. Giờ: mỗi giây xem boss đang đánh cần quest nào; khác quest
-- đã nhận (hoặc quest đã hết / GUI quest biến mất) thì bỏ quest cũ rồi nhận quest của boss này.
-- Nhận quest boss THEO TÊN: không tin cứng tên quest / Number trong bảng BOSSES (game đổi thì sai), mà thử nhận quest rồi đọc
-- chữ trong GUI quest: đúng khi có tên boss. Thứ tự thử: quest trong bảng BOSSES (Number lớn -> nhỏ), rồi mọi bảng quest trong
-- LEVEL_QUESTS. Kết quả đúng được nhớ (Farm.bossQMap); không tìm được thì nhớ luôn (không dò lại, tránh spam server).
Farm.bossQMap, Farm.bossQFail = {}, {}
function Farm.bossAcquire(b)
	local want = mobKey(b[1])
	local wantLow = b[1]:lower()
	local function try(tbl, num)
		local info = takeQuest(tbl, num)
		if not info then return false end
		local txt = (info.allText or ""):lower()
		local mob = resolveMobName(info.mobText or "")
		if txt:find(wantLow, 1, true) or (mob and mobKey(mob) == want) then
			Farm.bossQMap[want] = { tbl, num }
			print(string.format("[AutoFarm] Quest %s = %s #%d", b[1], tbl, num))
			if ui.miscInfo then pcall(ui.miscInfo, "Quest " .. b[1] .. " = " .. tbl .. " #" .. num) end
			return true
		end
		abandonQuest() -- quest nhận nhầm (quái thường): bỏ rồi thử số khác
		return false
	end
	local m = Farm.bossQMap[want]
	if m then return try(m[1], m[2]) end
	if Farm.bossQFail[want] then return false end
	-- Bước 1 (giống bản v97 đã chạy tốt): nhận thẳng quest trong bảng BOSSES với Number = BOSS_NUMBER, không cần đọc GUI.
	-- GUI không đọc được (không có chữ x/y) thì coi như đã nhận; GUI hiện đúng tên boss thì ghi nhớ; hiện quest khác thì mới dò.
	if b[2] then
		invokeQuest(b[2], b[4] or BOSS_NUMBER)
		task.wait(0.7)
		local info = readQuestGui()
		if not info then return true end
		if (info.allText or ""):lower():find(wantLow, 1, true) then
			Farm.bossQMap[want] = { b[2], b[4] or BOSS_NUMBER }
			return true
		end
		abandonQuest() -- nhận nhầm quest khác: dò theo tên bên dưới
	end
	local tables, seen = {}, {}
	if b[2] then tables[1], seen[b[2]] = b[2], true end
	for i = #LEVEL_QUESTS, 1, -1 do
		local t = LEVEL_QUESTS[i][2]
		if not seen[t] then seen[t] = true tables[#tables + 1] = t end
	end
	for _, tbl in ipairs(tables) do
		for num = PROBE_MAX, 1, -1 do
			if not (Boss.on and farmMode == "boss") then return false end
			if try(tbl, num) then return true end
		end
	end
	Farm.bossQFail[want] = true
	if ui.miscInfo then pcall(ui.miscInfo, "Quest not found for boss " .. b[1]) end
	return false
end
Farm.bossQ = { name = nil, at = 0 }
task.spawn(function()
	while task.wait(1) and MD.alive() do
		if Boss.on and farmMode == "boss" and farming and not Farm.noQuest then
			pcall(function()
				local m = target
				if not (m and m.Parent) then return end
				local key, b = bossKeyC(m.Name), nil
				for _, x in ipairs(BOSSES) do
					if bossKeyC(x[1]) == key then b = x break end
				end
				if not (b and b[2]) then return end
				local lv = myLevel()
				if not (lv and lv >= b[3]) then return end
				local Q, now = Farm.bossQ, os.clock()
				local active = readQuestGui()
				if Q.name == b[1] then
					if active or now - Q.at < 20 then return end -- cùng quest đang hiện / vừa nhận: không nhận lại liên tục
				elseif now - Q.at < 2 then
					return
				end
				Q.at = now
				if active then abandonQuest() end -- quest của boss trước còn đó: bỏ rồi mới nhận quest mới
				if Farm.bossAcquire(b) then Q.name = b[1] end
			end)
		end
	end
end)

local function pickInner(hrp)
	if farmMode == "boss" then return Farm.pickBoss() end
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
	if not hum or not (aura or legitAttack) then Farm.watch = nil return end
	local now = os.clock()
	if not w or w.m ~= t then Farm.watch = { m = t, hp = hum.Health, t = now } return end
	local _, me = getChar()
	local tr0 = t:FindFirstChild("HumanoidRootPart")
	if me and tr0 and (me.Position - tr0.Position).Magnitude > 40 then w.t = now return end -- còn đang bay tới mục tiêu (Normal): chưa tính
	if hum.Health < w.hp then
		w.hp, w.t = hum.Health, now
	elseif hum.Health > w.hp then
		w.hp = hum.Health -- quái hồi máu: không tính là bị đánh
	elseif now - w.t > (attackMode == "fast" and Farm.STUCK + 3 or Farm.STUCK) then
		for k, v in pairs(Farm.skip) do if v < now or not k.Parent then Farm.skip[k] = nil end end -- dọn mục hết hạn / quái đã biến mất
		Farm.skip[t] = now + Farm.SKIP_FOR
		Farm.atkNote = "skipped " .. t.Name .. " (took no damage for " .. Farm.STUCK .. "s: safe zone or invulnerable?)"
		target, Farm.watch = nil, nil
	end
end

-- Farm: teleport ghim trên đầu quái; chưa có quái thì bay tới điểm spawn của quái đã chọn
function Farm.moveTo(hrp, cf, dt)
	local delta = cf.Position - hrp.Position
	local dist = delta.Magnitude
	local step = Farm.tpSpeed * math.min(dt or 0.016, 0.1)
	-- sang đảo mới (candyEnter đánh dấu, hoặc cách quá xa) thì luôn TP tức thời, bất kể Teleport Mode
	if Farm.tpMode == "instant" or Farm.instantNext or dist > Farm.ISLAND_DIST or dist <= step then
		Farm.instantNext = false
		-- Legit: animation đánh xoay nhân vật đứng dậy, nên đặt lại CFrame mỗi frame để luôn nằm như Fast
		if dist > 0.05 or not Farm.parked or legitAttack then hrp.CFrame = cf end
		Farm.parked = dist <= 0.05
	else
		hrp.CFrame = CFrame.new(hrp.Position + delta.Unit * step) * (cf - cf.Position)
	end
	hrp.AssemblyLinearVelocity = Vector3.zero
	if legitAttack then hrp.AssemblyAngularVelocity = Vector3.zero end
end

-- Boss: Teleport Mode lấy từ tab Main.
--  * Instant: TP tức thời thẳng tới boss (như mọi chế độ farm).
--  * Normal : TP tức thời tới ĐẢO chứa boss (1 lần cho mỗi boss), rồi bay (không tức thời) tới boss với Teleport speed.
Farm.BOSS_HOP_MIN = 800 -- cách boss gần hơn mức này thì không cần nhảy đảo, bay thẳng
function Farm.bossMove(hrp, cf, dt, m)
	if Farm.tpMode ~= "instant" and m then
		local bp = cf.Position
		if (hrp.Position - bp).Magnitude > Farm.BOSS_HOP_MIN then
			local f = islandFolder()
			local best, bestD, bestPos
			if f then
				for _, c in ipairs(f:GetChildren()) do
					local pv = pivotOf(c)
					if pv then
						local d = (pv.Position - bp).Magnitude
						if not bestD or d < bestD then best, bestD, bestPos = c.Name, d, pv.Position end
					end
				end
			end
			if best and (hrp.Position - bestPos).Magnitude > 300 then
				local H = Farm.bossHop
				-- mỗi (boss, đảo) chỉ nhảy 1 lần; hồi sinh ở nơi khác xa đảo đã nhảy thì nhảy lại
				if not (H and H.m == m and H.island == best and (hrp.Position - H.pos).Magnitude < 3000) then
					Farm.bossHop = { m = m, island = best, pos = bestPos }
					instantTeleport(CFrame.new(islandTop(bestPos)))
					Farm.parked = false
					return
				end
			end
		end
	end
	Farm.moveTo(hrp, cf, dt)
end

MD.loop(RunService.Heartbeat, function(dt)
	Farm.dtAvg = Farm.dtAvg * 0.95 + dt * 0.05 -- thời gian khung hình trung bình, để tự giảm tốc độ đổi vũ khí khi FPS thấp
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
			local goal = r.CFrame * CFrame.new(0, farmHeight, 0) * CFrame.Angles(math.rad(-90), 0, 0)
			if farmMode == "boss" then Farm.bossMove(hrp, goal, dt, target) else Farm.moveTo(hrp, goal, dt) end
			hrp.AssemblyLinearVelocity = Vector3.zero
		elseif Farm.hover then -- hết quái: bay tới điểm spawn kế tiếp, quái load / hồi sinh là đánh tiếp
			Farm.moveTo(hrp, Farm.hover, dt)
			hrp.AssemblyLinearVelocity = Vector3.zero
		end
		return
	end
	if not selectedName then return end -- giữ farm liên tục lúc nhận quest mới

	local hum = target and target:FindFirstChildOfClass("Humanoid")
	if not target or not target.Parent or not hum or hum.Health <= 0
		or mobKey(target.Name) ~= mobKey(selectedName or "") then
		target = nil
		local nowT = os.clock()
		if nowT >= Farm.nextFind then -- không có mục tiêu: chỉ tìm lại mỗi 0.15s, không phải mỗi frame
			Farm.nextFind = nowT + 0.15
			target = findTarget(hrp, Farm.skip)
		end
	end

	local root = target and target:FindFirstChild("HumanoidRootPart")
	if root then
		Farm.moveTo(hrp, root.CFrame * CFrame.new(0, farmHeight, 0) * CFrame.Angles(math.rad(-90), 0, 0), dt)
		hrp.AssemblyLinearVelocity = Vector3.zero
	elseif selectedName then
		local sp = findSpawnFor(selectedName, hrp)
		if not sp then -- không có điểm spawn: bay tới model quái ở xa
			local nowM = os.clock()
			if Farm.modelName ~= selectedName or nowM - Farm.modelAt > 1 then -- tìm model quái mỗi 1s thay vì mỗi frame
				Farm.modelName, Farm.modelAt, Farm.model = selectedName, nowM, findMobModel(selectedName)
			end
			local m = Farm.model
			sp = m and m.Parent and m:GetPivot()
		end
		if sp then
			Farm.moveTo(hrp, sp * CFrame.new(0, farmHeight, 0), dt)
			hrp.AssemblyLinearVelocity = Vector3.zero
		end
	end
end)

-- Fast Attack: chỉ dùng 1 vũ khí đã chọn, không click. MỘT vòng Heartbeat duy nhất:
--  1) Mỗi vòng (2 frame): cầm vũ khí -> RemoteEvent("CM"..step, step) -> cất vũ khí. Cất vũ khí reset cooldown phía server (benchmark cũ ~7.5-8.5 hit/s, cách đúng nhịp hợp lệ chỉ ~1.5 hit/s; remote đổi tên/tham số ở v99 nên số này cần đo lại).
--  2) No Anim: dừng animation đánh (chặn ở AnimationPlayed, không quét mỗi frame).
-- Chỉ gửi khi có quái (đang có mục tiêu / có quái trong tầm), hết quái thì nghỉ, không spam vào khoảng trống.
-- v99: remote cũ (M1Remote, chỉ gửi mỗi số combo) đã bị game fix nên không ăn nữa. Remote mới (Cobalt decompile,
-- test trên tool Electric): Character.<tên vũ khí>.RemoteEvent:FireServer("CM1", 1) -- combo bước 1.
-- Đoán theo mẫu này: bước 2/3/4 là FireServer("CM2",2) / ("CM3",3) / ("CM4",4) (xem Farm.fastFire); chưa có dữ liệu
-- thật của bước 2-4 nên nếu đánh không ra hoặc bị đứng combo ở 1 bước, báo lại để chỉnh.
-- Vẫn dò cả tên "M1Remote" cũ trước khi quét toàn bộ, phòng khi có vũ khí game chưa đổi remote.
Farm.M1_DEFAULT = "RemoteEvent"
Farm.M1_REMOTES = { -- khoá = tên vũ khí bỏ khoảng trắng + chữ thường (vd "Water Kung Fu" -> "waterkungfu")
	combat = "RemoteEvent",
	electric = "RemoteEvent",
	waterkungfu = "RemoteEvent",
	blackleg = "RemoteEvent",     -- "BlackLeg" và "Black Leg" đều khớp
}

function Farm.m1Remote(tool)
	local name = Farm.M1_REMOTES[tool.Name:gsub("%s", ""):lower()] or Farm.M1_DEFAULT
	local r = tool:FindFirstChild(name) or tool:FindFirstChild("M1Remote") or tool:FindFirstChild(name, true)
	if r and r:IsA("RemoteEvent") then return r end
	for _, d in ipairs(tool:GetDescendants()) do -- không thấy theo tên: lấy RemoteEvent có "m1" hoặc đúng tên "remoteevent"
		if d:IsA("RemoteEvent") then
			local n = d.Name:lower()
			if n == "remoteevent" or n:find("m1") then return d end
		end
	end
end

-- Click 1 lần (dự phòng của Fast khi vũ khí không có M1Remote): Activate vũ khí đang cầm, không cầm gì thì click giữa màn hình
function Farm.clickOnce(char)
	local tool = char:FindFirstChildOfClass("Tool")
	if tool then
		tool:Activate()
	else
		local vp = workspace.CurrentCamera.ViewportSize -- không cầm gì: click giữa màn hình (không đè lên menu / nút game)
		VirtualUser:CaptureController()
		VirtualUser:ClickButton1(Vector2.new(vp.X * 0.5, vp.Y * 0.45))
	end
end

-- Fast Attack chạy khi đang Farm (aura) và Attack Mode = Fast
function Farm.superOn()
	return aura and attackMode == "fast"
end

-- Tìm vũ khí đã chọn (trên tay hoặc trong Backpack). Không có (vd mặc định "Combat" mà tài khoản khác không có, hoặc đã đổi style)
-- thì tự chọn vũ khí có M1Remote, ưu tiên Melee, để chạy được với mọi tài khoản.
function Farm.superTool(char)
	local name = selectedWeapon
	local tool = char:FindFirstChild(name)
	if not (tool and tool:IsA("Tool")) then tool = player.Backpack:FindFirstChild(name) end
	if tool and tool:IsA("Tool") then return tool end
	local best
	for _, container in ipairs({ char, player.Backpack }) do
		for _, t in ipairs(container:GetChildren()) do
			if t:IsA("Tool") and Farm.m1Remote(t) then
				if t:GetAttribute("ToolCategory") == "Melee" then best = t break end
				best = best or t
			end
		end
		if best and best:GetAttribute("ToolCategory") == "Melee" then break end
	end
	if best then
		selectedWeapon = best.Name
		if ui.updateStatus then pcall(ui.updateStatus) end
	end
	return best
end

-- cache vũ khí + remote (không FindFirstChild mỗi frame); chỉ tìm lại khi đổi vũ khí / respawn
function Farm.superRefresh(char)
	local t = Farm.sTool
	if not (t and t.Parent and t.Name == selectedWeapon and (t.Parent == char or t.Parent == player.Backpack)) then
		t = Farm.superTool(char)
		Farm.sTool, Farm.sRemote = t, nil
		if not t then
			Farm.atkNote = "no weapon found (selected: " .. tostring(selectedWeapon) .. ")"
			return false
		end
	end
	if not (Farm.sRemote and Farm.sRemote.Parent) then
		Farm.sRemote = Farm.m1Remote(t)
		if not Farm.sRemote then
			Farm.atkNote = "no RemoteEvent in " .. t.Name
			return false
		end
	end
	Farm.atkNote = nil
	return true
end

-- có quái để đánh không (cập nhật 4 lần/giây): đang có mục tiêu còn sống, hoặc có quái trong tầm
function Farm.hasEnemy(hrp)
	local now = os.clock()
	if now < Farm.nextMob then return Farm.enemyNear end
	Farm.nextMob = now + 0.25
	local found = false
	local h = target and target.Parent and target:FindFirstChildOfClass("Humanoid")
	if h and h.Health > 0 then
		found = true
	else
		local range = farming and 300 or 80 -- đang Farm: rộng để vừa TP tới là đánh ngay; không Farm: 80 stud
		for _, m in ipairs(scanMobs()) do
			local r = m:FindFirstChild("HumanoidRootPart")
			if r and (r.Position - hrp.Position).Magnitude <= range then found = true break end
		end
	end
	Farm.enemyNear = found
	return found
end

-- No Anim: animation đi bộ / đứng yên priority Core, Idle, Movement được giữ nguyên
Farm.KEEP_PRIORITY = {
	[Enum.AnimationPriority.Core] = true, [Enum.AnimationPriority.Idle] = true, [Enum.AnimationPriority.Movement] = true,
}
function Farm.stopTrack(track)
	if not Farm.KEEP_PRIORITY[track.Priority] then pcall(function() track:Stop(0) end) end
end
function Farm.hookAnim(hum)
	local animator = hum:FindFirstChildOfClass("Animator")
	if not animator or Farm.animator == animator then return end
	Farm.animator = animator -- nhân vật mới (respawn) hoặc vừa bật No Anim: nối lại sự kiện + dọn animation đang chạy 1 lần
	if Farm.animConn then Farm.animConn:Disconnect() end
	Farm.animConn = animator.AnimationPlayed:Connect(function(track)
		if Farm.noAnim and attackMode == "fast" and Farm.superOn() then Farm.stopTrack(track) end -- Legit: giữ animation đánh
	end)
	for _, track in ipairs(animator:GetPlayingAnimationTracks()) do Farm.stopTrack(track) end
end

-- gửi remote ở CẢ Stepped lẫn Heartbeat (2 lần/frame) cho liền tiếng "è è"; bật/tắt vũ khí chỉ ở Heartbeat
function Farm.superTick(toggle)
	if not toggle or not Farm.superOn() then return end -- chỉ chạy ở Heartbeat
	local char, hrp, hum = getChar()
	if not char then return end
	pcall(function()
		if Farm.noAnim then Farm.hookAnim(hum) end
		local hasRemote = Farm.superRefresh(char)
		if not hasRemote and not Farm.sTool then return end
		if not Farm.hasEnemy(hrp) then return end
		if not hasRemote then
			if Farm.sTool.Parent ~= char then Farm.atkNote = "equip " .. Farm.sTool.Name .. " first (hold it yourself, the script no longer equips weapons)" return end
			Farm.clickOnce(char)
			return
		end
		-- v101: không tự cất/cầm vũ khí nữa (bạn tự cầm): tool không có trên tay thì chỉ báo trạng thái, không EquipTool,
		-- để bắn liên tục không ngắt quãng, nhanh nhất có thể (xem Farm.fastFire).
		local tool = Farm.sTool
		Farm.fastCycle(char, hum, tool)
	end)
end
MD.loop(RunService.Heartbeat, function() Farm.superTick(true) end)

-- ---------- Fast Attack ----------
-- Mặc định "cancel": cầm -> chờ EquipDelay -> bắn 1 lệnh (combo 1-2-3-4) -> cất ngay (cất vũ khí reset cooldown phía server), tự chạy khi Fast Attack bật.
-- Mặc định "interval" (kết quả FastTest, vũ khí Electric, 8s mỗi kiểu): 1 lệnh mỗi 0.1s = 515 sát thương/s, cao nhất;
-- 250 lệnh/s chỉ 138/s (gửi quá nhiều thì server bỏ bớt), 30-60 lệnh/s ~238/s, mỗi 0.2s ~276/s, đánh tay 0.55s ~188/s.
-- Giữ vũ khí trên tay, cứ Farm.fastEvery giây bắn 1 lệnh, đòn combo 1-2-3-4 đổi lần lượt. Muốn kiểu cũ: "cancel" (cầm -> bắn -> cất), "spam" (nhiều lệnh/s).
-- v163: game báo security kick vì bắn đều tăm tắp 10 lệnh/s (nhanh hơn đánh tay rất nhiều). Đổi sang "paced": đúng nhịp Cooldowns
-- của vũ khí (server gửi trong Config, cũng là nhịp đánh tay / Legit) nhân Farm.fastPace, cộng nhiễu ngẫu nhiên nhẹ.
-- fastPace 0.85 = nhanh hơn Legit khoảng 15%; muốn chậm hơn nữa thì tăng lên (1 = bằng Legit), muốn nhanh hơn thì giảm xuống.
Farm.fastMethod = "paced"
Farm.fastPace = 0.85
Farm.fastJitter = 0.15 -- ±7.5% mỗi nhịp
Farm.fastEvery = 0.1
Farm.cycle = { step = 0, nextAt = 0, equipAt = 0, lastFire = 0 }
-- Server gửi lại "Config" mỗi lần cầm vũ khí (Cooldowns = {...}, M1Name = "CM1"): số đòn combo = số phần tử Cooldowns.
-- Không biết Config thì dùng combo 4 đòn (1-2-3-4).
Farm.cfgOf = setmetatable({}, { __mode = "k" }) -- Config riêng cho từng remote (mỗi vũ khí một bản)
function Farm.fastConfig(base)
	if Farm.cfgOf[base] == nil then
		Farm.cfgOf[base] = false
		base.OnClientEvent:Connect(function(a, b)
			if a == "Config" and type(b) == "table" then Farm.cfgOf[base] = b end
		end)
	end
	return Farm.cfgOf[base] or nil
end
function Farm.fastCycle(char, hum, tool)
	local base = Farm.sRemote
	if not (base and base.Parent and Farm.enemyNear) then return end
	local cfg = Farm.fastConfig(base) or {}
	local c = Farm.cycle
	local now = os.clock()
	local equipDelay = tonumber(cfg.EquipDelay) or 0.1
	if tool.Parent ~= char then
		if now >= c.nextAt then
			hum:EquipTool(tool)
			c.equipAt = now
			if Farm.fastMethod ~= "cancel" then c.nextAt = now + 0.3 end -- không gọi EquipTool mỗi frame
		end
		return
	end
	local method = Farm.fastMethod
	if method == "interval" then
		if now - c.equipAt < equipDelay + 0.03 then return end -- vừa cầm: chờ vũ khí sẵn sàng
		local gap = now - c.lastFire
		if gap < Farm.fastEvery then return end
		-- giữ nhịp đúng 0.1s dù frame lệch; nếu bị trễ nhiều (lag) thì tính lại từ bây giờ, không bắn bù
		c.lastFire = (gap < Farm.fastEvery * 2) and (c.lastFire + Farm.fastEvery) or now
	elseif method == "cancel" then
		if now - c.equipAt < equipDelay + 0.03 then return end -- chờ vũ khí cầm xong (EquipDelay)
	elseif now < c.nextAt or now - c.equipAt < equipDelay + 0.03 then -- paced / spam: chờ tới nhịp kế và vũ khí cầm xong
		return
	end
	local steps = (type(cfg.Cooldowns) == "table" and #cfg.Cooldowns > 0 and #cfg.Cooldowns) or 4
	c.step = c.step % steps + 1
	local r = tool:FindFirstChild(base.Name) or base
	r:FireServer(cfg.M1Name or "CM1", c.step)
	Farm.hitsSent = Farm.hitsSent + 1
	if method == "cancel" then
		hum:UnequipTools()
		c.nextAt = now
		c.equipAt = now
	elseif method == "interval" then
		-- không cất vũ khí, không chờ: lần bắn tiếp theo do c.lastFire quyết định
	else -- paced: đúng nhịp Config
		local cds = type(cfg.Cooldowns) == "table" and cfg.Cooldowns or {}
		local cd = tonumber(cds[c.step]) or 0.3
		if c.step >= 3 then cd = math.max(cd, tonumber(cfg.ComboCooldown) or 0.6) end
		local jitter = 1 + (math.random() - 0.5) * Farm.fastJitter
		c.nextAt = now + cd * Farm.fastPace * jitter + 0.01
	end
end

Farm.fastRounds, Farm.fastLimit = 20, 250 -- cố định, muốn đổi thì sửa ở đây
Farm.fastBudget, Farm.fastLast, Farm.fastStep = 0, 0, 0
Farm.hitsSent = 0 -- tổng số lệnh đánh đã gửi (Mastery dùng để ước lượng máu thật của quái trên server)
function Farm.fastFire()
	if Farm.fastMethod ~= "spam" then return end
	if not (Farm.superOn() and Farm.enemyNear) then return end
	local char, tool, base = player.Character, Farm.sTool, Farm.sRemote
	if not (char and tool and base and base.Parent and tool.Parent == char) then return end
	local now = os.clock()
	-- dt tối đa 0.05s: sau khi nghỉ / giật lag không bắn bù một loạt
	Farm.fastBudget = math.min(Farm.fastBudget + math.min(now - Farm.fastLast, 0.05) * (Farm.limitOverride or Farm.fastLimit), 30)
	Farm.fastLast = now
	local cfg = Farm.fastConfig(base)
	local steps = cfg and type(cfg.Cooldowns) == "table" and #cfg.Cooldowns > 0 and #cfg.Cooldowns or 4
	local count = math.min(math.floor(Farm.fastBudget), Farm.fastRounds * steps)
	if count < 1 then return end
	Farm.fastBudget -= count
	local r = tool:FindFirstChild(base.Name) or base
	Farm.hitsSent = Farm.hitsSent + count
	for _ = 1, count do
		Farm.fastStep = Farm.fastStep % steps + 1
		r:FireServer((cfg and cfg.M1Name) or "CM1", Farm.fastStep) -- tham số đầu cố định "CM1" (xem log M1Spy), chỉ số bước (1-2-3) đổi
	end
end
MD.loop(RunService.Stepped, function() pcall(Farm.fastFire) end)
MD.loop(RunService.RenderStepped, function() pcall(Farm.fastFire) end)

-- Legit Attack: dùng Tool:Activate() (không click màn hình)
task.spawn(function()
	while MD.alive() do
		if legitAttack then
			local char, _, hum = getChar()
			if char then
				pcall(function()
					ensureEquipped(char, hum)
					local tool = char:FindFirstChildOfClass("Tool")
					if tool then
						tool:Activate() -- đánh bằng chính vũ khí đang cầm, không bấm vào màn hình nên không chạm nút nào khác
					else
						local vp = workspace.CurrentCamera.ViewportSize -- không có vũ khí: click giữa màn hình (không đè lên menu / nút game)
						VirtualUser:CaptureController()
						VirtualUser:ClickButton1(Vector2.new(vp.X * 0.5, vp.Y * 0.45))
					end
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
	local mine = chests
	chestConns[1] = workspace.DescendantAdded:Connect(function(d)
		if isChest(d) then chests[d] = true end
	end)
	task.spawn(function() -- quét có sẵn trong map, nhả luồng mỗi 4000 object để không khựng
		local n = 0
		for _, d in ipairs(workspace:GetDescendants()) do
			if chests ~= mine then return end -- đã tắt / bật lại
			if isChest(d) then chests[d] = true end
			n += 1
			if n % 4000 == 0 then task.wait() end
		end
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
	while task.wait(CHEST_INTERVAL) and MD.alive() do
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
MD.loop(RunService.Heartbeat, function()
	if not speedOn then return end
	local _, _, hum = getChar()
	if hum then
		if not origSpeed then origSpeed = hum.WalkSpeed end
		if hum.WalkSpeed ~= speedValue then hum.WalkSpeed = speedValue end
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

function Farm.joinTeam(name)
	name = name or Farm.team
	if player.Team and player.Team.Name == name then return true end
	local ok = pcall(function()
		local remotes = RS:WaitForChild("Remotes", 15)
		local ev = remotes and remotes:WaitForChild("TeamChosen", 15)
		ev:FireServer(name) -- giống: local args = { "Pirates" } ... FireServer(unpack(args))
	end)
	local t0 = os.clock()
	while ok and not player.Team and os.clock() - t0 < 5 do task.wait(0.1) end -- chờ server nhận team rồi mới hiện menu
	return ok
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

-- Hop sang server ÍT NGƯỜI NHẤT (ưu tiên có ít nhất 1 người; chỉ khi không có mới vào server 0 người). Danh sách lấy theo thứ tự
-- tăng dần số người, bỏ server hiện tại, server đầy và server đã thử vào mà thất bại; cùng số người thì chọn ngẫu nhiên.
Farm.hopTried = {}
local function serverHop()
	ui.miscInfo("Looking for the emptiest server...")
	task.spawn(function()
		local best, bestN, empty = {}, math.huge, {}
		local cursor = nil
		for _ = 1, 5 do
			local url = string.format(
				"https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=Asc&limit=100%s",
				game.PlaceId,
				cursor and ("&cursor=" .. cursor) or ""
			)
			local data
			for attempt = 1, 3 do -- thử lại khi bị giới hạn tốc độ
				local body = httpGet(url)
				local ok, decoded = pcall(function() return body and HttpService:JSONDecode(body) end)
				if ok and type(decoded) == "table" and type(decoded.data) == "table" then data = decoded break end
				task.wait(0.6 * attempt)
			end
			if not data then
				ui.miscInfo("Cannot get the server list (rate limited or executor lacks HttpGet)")
				return
			end
			for _, sv in ipairs(data.data) do
				local n, max = tonumber(sv.playing), tonumber(sv.maxPlayers)
				if type(sv.id) == "string" and n and max and sv.id ~= game.JobId and n < max and not Farm.hopTried[sv.id] then
					if n == 0 then
						empty[#empty + 1] = sv
					elseif n < bestN then
						best, bestN = { sv }, n
					elseif n == bestN then
						best[#best + 1] = sv
					end
				end
			end
			if #best > 0 and bestN <= 1 then break end -- đã có server 1 người, khỏi tìm tiếp
			cursor = data.nextPageCursor
			if not cursor then break end
		end
		local pool = #best > 0 and best or empty
		if #pool == 0 then
			Farm.hopTried = {} -- đã thử hết, cho thử lại từ đầu lần sau
			ui.miscInfo("No other server found")
			return
		end
		local sv = pool[math.random(#pool)]
		Farm.hopTried[sv.id] = true
		ui.miscInfo("Switching server (" .. sv.playing .. "/" .. sv.maxPlayers .. " players)...")
		pcall(function() TeleportService:TeleportToPlaceInstance(game.PlaceId, sv.id, player) end)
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
	while task.wait(STAT_INTERVAL) and MD.alive() do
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
	while task.wait(0.3) and MD.alive() do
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
MD.loop(RunService.Heartbeat, function()
	if not jumpOn then return end
	local _, _, hum = getChar()
	if hum then
		if not origJump then origJump = { hum.UseJumpPower, hum.JumpPower } end
		if not hum.UseJumpPower then hum.UseJumpPower = true end
		if hum.JumpPower ~= jumpValue then hum.JumpPower = jumpValue end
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
	if not (Esp.on.player or Esp.on.chest or Esp.on.mob) and next(Esp.items) == nil then return end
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
		if os.clock() - Esp.chestScan > 15 and not Esp.scanning then
			Esp.chestScan, Esp.scanning = os.clock(), true
			task.spawn(function() -- chia nhỏ: workspace rất lớn, quét một lượt gây khựng
				local list, n = {}, 0
				for _, d in ipairs(workspace:GetDescendants()) do
					if isChest(d) then list[#list + 1] = d end
					n += 1
					if n % 4000 == 0 then task.wait() end
				end
				Esp.chestList, Esp.scanning = list, false
			end)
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
	while task.wait(0.25) and MD.alive() do
		pcall(Esp.step)
	end
end)

-- Fullbright: game hay đặt lại ánh sáng nên áp dụng lại mỗi frame khi đang bật
local Bright = { on = false, orig = nil }
MD.loop(RunService.Heartbeat, function()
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

-- Hook nhẹ: hook FireServer / GetMouseLocation ở đây; hook __index (Mouse.Hit) tách riêng ở Hook.installMouse, chỉ cài khi bật Aim. Chỉ hook đúng hàm FireServer (đổi hướng / vị trí trong lệnh skill) và GetMouseLocation. Executor không hook được hàm thì
-- mới dùng __namecall (đã lọc theo tên method ngay đầu hàm).
-- hookmetamethod nếu có; không có thì sửa thẳng metatable (getrawmetatable + setreadonly). Trả về hàm gốc.
function Hook.meta(obj, name, fn)
	if hookmetamethod then return hookmetamethod(obj, name, fn) end
	if getrawmetatable then
		local mt = getrawmetatable(obj)
		local old = mt[name]
		local ro = isreadonly and isreadonly(mt)
		if setreadonly then pcall(setreadonly, mt, false) elseif make_writeable then pcall(make_writeable, mt) end
		mt[name] = fn
		if ro and setreadonly then pcall(setreadonly, mt, true) end
		return old
	end
end
Hook.canMeta = (hookmetamethod ~= nil) or (getrawmetatable ~= nil and (setreadonly ~= nil or make_writeable ~= nil))

function Hook.runCaptors(remote, method, args)
	for _, f in ipairs(Hook.captors) do pcall(f, remote, method, args) end
end

function Hook.install()
	if not checkcaller then return false end
	local env = getgenv and getgenv() or _G
	env.MinhDzHook = Hook -- script chạy lại thì hook cũ trỏ sang bản mới, không hook chồng
	-- cờ có số phiên bản: hook của bản script cũ (cờ = true, không có số) không được coi là hook hiện tại, nếu không bản mới
	-- tưởng "đã hook rồi" và bỏ qua, aim chạy theo hook cũ
	if env.MinhDzHooked and env.MinhDzHookRev == 2 then return true end
	env.MinhDzHooked, env.MinhDzHookRev = true, 2
	local wrap = newcclosure or function(f) return f end

	local function onFire(oldFS, self, ...)
		if self == Hook.probe then Hook.probed = true end
		local H = env.MinhDzHook
		if H and not checkcaller() then
			local args = table.pack(...)
			local a1 = args[1]
			if not (type(a1) == "string" and a1:sub(1, 2) == "CM") then -- bỏ qua lệnh đánh của Fast Attack (CM1..CM4)
				task.defer(H.runCaptors, self, "FireServer", args) -- 1 lần defer cho mọi captor, không phải mỗi captor 1 lần
			end
			if H.aim then
				local ok, newArgs = pcall(H.aim, self, args)
				if ok and newArgs then return oldFS(self, table.unpack(newArgs, 1, newArgs.n)) end
			end
		end
		return oldFS(self, ...)
	end

	local byFunction = false
	if hookfunction then
		pcall(function()
			for _, class in ipairs({ "RemoteEvent", "UnreliableRemoteEvent" }) do
				pcall(function()
					local r = Instance.new(class)
					local oldFS
					oldFS = hookfunction(r.FireServer, wrap(function(self, ...) return onFire(oldFS, self, ...) end))
					if class == "RemoteEvent" then Hook.probe = r end
				end)
			end
		end)
		if Hook.probe then -- kiểm tra hook có bắt được lệnh gọi kiểu remote:FireServer() không
			pcall(function() Hook.probe:FireServer() end)
			byFunction = Hook.probed == true
		end
		Hook.mode = byFunction and "function" or nil
		pcall(function()
			local UIS2 = game:GetService("UserInputService")
			local oldGM
			oldGM = hookfunction(UIS2.GetMouseLocation, wrap(function(self, ...)
				local H = env.MinhDzHook
				if H and H.screenPos and not checkcaller() then
					local ok, v = pcall(H.screenPos)
					if ok and v then return v end
				end
				return oldGM(self, ...)
			end))
		end)
	end

	if not byFunction and Hook.canMeta and getnamecallmethod then
		local old
		old = Hook.meta(game, "__namecall", wrap(function(self, ...)
			local method = getnamecallmethod()
			if method == "FireServer" and not checkcaller() then
				return onFire(function(...) 
					if setnamecallmethod then setnamecallmethod("FireServer") end
					return old(...)
				end, self, ...)
			end
			return old(self, ...)
		end))
	end
	Hook.mode = Hook.mode or ((not byFunction and Hook.canMeta and getnamecallmethod) and "namecall" or "none")
	return true
end


-- Mouse.Hit / Mouse.Target: skill của game dựng hướng bắn và hiệu ứng từ chuột ở phía client, nên chỉ đổi tham số remote là chưa đủ
-- (đạn / hiệu ứng vẫn bay theo chuột thật). Hook __index chỉ cài khi bật Aim Skill, và kiểm tra theo thứ tự rẻ nhất:
-- (self == mouse) trước, rồi tên thuộc tính, checkcaller cuối cùng. Mọi lần đọc thuộc tính khác chỉ tốn 1 phép so sánh.
function Hook.installMouse()
	if not (Hook.canMeta and checkcaller) then return false end
	local env = getgenv and getgenv() or _G
	env.MinhDzHook = Hook
	if env.MinhDzIdxHooked == 2 then return true end
	env.MinhDzIdxHooked = 2
	local mouse = player:GetMouse()
	local oldIdx
	-- Hàm này chạy cho MỌI lần đọc thuộc tính trong game nên phải nhẹ nhất có thể: dùng hàm Lua thường (không bọc newcclosure: bớt 1 lần
	-- chuyển C <-> Lua mỗi lần đọc), chỉ so sánh self == mouse trước, các bước đắt hơn (tên thuộc tính, checkcaller) để sau.
	local function idx(self, k)
		if self == mouse and (k == "Hit" or k == "Target") then
			local H = env.MinhDzHook
			if H and H.mouseOn and not checkcaller() then
				local ok, v = pcall(H.mouse, k)
				if ok and v ~= nil then return v end
			end
		end
		return oldIdx(self, k)
	end
	local ok = pcall(function() oldIdx = Hook.meta(game, "__index", idx) end)
	if not ok or not oldIdx then -- executor đòi closure C: thử lại với newcclosure
		env.MinhDzIdxHooked = nil
		return pcall(function()
			local wrap = newcclosure or function(f) return f end
			oldIdx = Hook.meta(game, "__index", wrap(idx))
			env.MinhDzIdxHooked = 2
		end)
	end
	return true
end


-- ================= SHOP (mua từ xa bằng remote có sẵn của game) =================
local Shop = {
	items = {
		{ label = "Geppo", remote = "AbilityTeacherRequest", args = { "Buy", "Geppo" } },
		{ label = "Buso", remote = "AbilityTeacherRequest", args = { "Buy", "Buso" } },
		{ label = "Flashstep", remote = "AbilityTeacherRequest", args = { "Buy", "Flashstep" } },
		{ label = "Water Kung Fu", remote = "FightStyleRequest", args = { "Equip", "Water Kung Fu" } },
		{ label = "Electric", remote = "FightStyleRequest", args = { "Equip", "Electric" } },
		{ label = "Black Leg", remote = "FightStyleRequest", args = { "Equip", "Black Leg" } },
		{ label = "Roll Candy", remote = "TestingEvent", args = { "CandyFruit", "Buy", 1, 1 } },
		{ label = "X2 EXP", remote = "TestingEvent", args = { "Candy", "Buy", 1, 1 } },
		{ label = "Refund Stats", remote = "TestingEvent", args = { "Candy", "Buy", 1, 2 } },
		{ label = "Race Reroll", remote = "TestingEvent", args = { "Candy", "Buy", 1, 3 } },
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

-- ================= AUTO BUSO / AUTO KEN (độc lập với vòng đánh, không hook gì thêm) =================
-- Không spam: chỉ gửi khi đang tắt. Buso: giá trị LocalPlayer.Buso đang tắt (thử tối đa 3 lần liên tiếp, phòng sai tên chỉ báo). Bật rồi thì không gửi nữa vì remote là công tắc.
-- Ken: gửi khi chưa bật sau lần bật công tắc / hồi sinh; nếu hook (Aim) đang chạy thì còn theo dõi được lúc game gửi Ken = false để bật lại.
Hook.captors[#Hook.captors + 1] = function(remote, method, args)
	if remote.Name == "CommE" and args[1] == "Ken" and type(args[2]) == "boolean" then
		Farm.kenState = args[2]
	end
end

player.CharacterAdded:Connect(function() Farm.kenState, Farm.busoTries = nil, 0 end)

-- giá trị LocalPlayer.Buso: boolean / số / chữ -> đang bật hay không
function Farm.valueOn(x)
	local t = type(x)
	if t == "boolean" then return x end
	if t == "number" then return x ~= 0 end
	if t == "string" then local l = x:lower() return l == "true" or l == "1" or l == "on" end
	return false
end

task.spawn(function()
	while MD.alive() do
		task.wait(0.5)
		pcall(function()
			local now = os.clock()
			local char = player.Character
			local remotes = RS:FindFirstChild("Remotes")
			if not (char and remotes and char:FindFirstChildOfClass("Humanoid")) then return end
			if Farm.buso then
				local bv = player:FindFirstChild("Buso") -- LocalPlayer.Buso là trạng thái thật; không có thì xét "HasBuso" như cũ
				local busoOn
				if bv and bv:IsA("ValueBase") then busoOn = Farm.valueOn(bv.Value) else busoOn = char:FindFirstChild("HasBuso") ~= nil end
				if busoOn then
					Farm.busoTries = 0
				elseif now >= Farm.nextBuso and Farm.busoTries < 3 then
					local r = remotes:FindFirstChild("EquipBuso")
					if r then r:FireServer() end
					Farm.busoTries, Farm.nextBuso = Farm.busoTries + 1, now + 3
				end
			end
			if Farm.ken and now >= Farm.nextKen and Farm.kenState ~= true then
				local r = remotes:FindFirstChild("CommE")
				if r then
					r:FireServer("Ken", true)
					Farm.kenState = true
				end
				Farm.nextKen = now + 3
			end
		end)
	end
end)

-- ================= ẨN THÔNG BÁO / ẨN QUÁI (Misc) =================
local Hide = { remotes = { "Notify", "Notify2", "MessagesNotify" }, text = { "earned", "quest completed", "you found", "<color", "&lt;" }, notify = false, mobs = false, conns = {}, done = setmetatable({}, { __mode = "k" }), parts = setmetatable({}, { __mode = "k" }) }

function Hide.looksLikeNotice(d)
	if not d:IsA("TextLabel") or (gui and d:IsDescendantOf(gui)) then return false end
	local t = d.Text:lower()
	for _, k in ipairs(Hide.text) do
		if t:find(k, 1, true) then return true end
	end
	return false
end

function Hide.applyNotify()
	-- 1) tắt handler OnClientEvent của các remote thông báo (không phá remote, bật lại được)
	if getconnections then
		local folder = RS:FindFirstChild("Remotes")
		for _, name in ipairs(Hide.remotes) do
			local r = folder and folder:FindFirstChild(name)
			if r and r:IsA("RemoteEvent") then
				local ok, list = pcall(getconnections, r.OnClientEvent)
				if ok and type(list) == "table" then
					for _, c in ipairs(list) do
						pcall(function() if Hide.notify then c:Disable() else c:Enable() end end)
					end
				end
			end
		end
	end
end

function Hide.setNotify(on)
	Hide.notify = on
	Hide.applyNotify()
	if Hide.noticeConn then Hide.noticeConn:Disconnect() Hide.noticeConn = nil end
	if on then
		local pg = player:WaitForChild("PlayerGui")
		-- 2) dự phòng: label thông báo mới sinh ra trong PlayerGui thì ẩn ngay (không đụng GUI quest / GUI của script)
		Hide.noticeConn = pg.DescendantAdded:Connect(function(d)
			if Hide.notify and d:IsA("TextLabel") then
				task.defer(function()
					if d.Parent and Hide.looksLikeNotice(d) then d.TextTransparency, d.TextStrokeTransparency = 1, 1 end
				end)
			end
		end)
	end
end

-- Ẩn quái chỉ ở phía bạn: LocalTransparencyModifier = 1 cho mọi part của quái. Quái vẫn tồn tại (vị trí, máu, va chạm không đổi)
-- nên farm / chọn mục tiêu / đánh không bị ảnh hưởng.
function Hide.hideModel(m)
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") then
			d.LocalTransparencyModifier = 1
			Hide.parts[d] = true
		elseif d:IsA("BillboardGui") or d:IsA("Highlight") then
			Hide.parts[d] = d:IsA("Highlight") and "h" or "b"
			d.Enabled = false
		end
	end
end

function Hide.step()
	eachMobModel(getContainer(), function(m)
		if not Hide.done[m] then
			Hide.done[m] = true
			Hide.hideModel(m)
		end
	end)
end

function Hide.setMobs(on)
	Hide.mobs = on
	if not on then
		for d, kind in pairs(Hide.parts) do
			pcall(function()
				if kind == true then d.LocalTransparencyModifier = 0 else d.Enabled = true end
			end)
		end
		Hide.parts = setmetatable({}, { __mode = "k" })
		Hide.done = setmetatable({}, { __mode = "k" })
	end
end

task.spawn(function()
	local tick = 0
	while MD.alive() do
		task.wait(0.5)
		tick += 1
		if Hide.mobs then pcall(Hide.step) end
		if Hide.notify and tick % 10 == 0 then pcall(Hide.applyNotify) end -- game gắn lại handler thì tắt lại
	end
end)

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
	while task.wait(0.5) and MD.alive() do
		if Mastery.auto then pcall(Mastery.setAll, MASTERY_TARGET) end
	end
end)

-- ---------- Aim: đổi hướng / vị trí trong lệnh skill về phía target ----------
Hook.mouseOn = true -- hook chuột luôn bật (không còn tuỳ chọn trong menu)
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
		-- làm mượt theo THỜI GIAN (không phụ thuộc FPS): ~0.08s; đổi hướng đột ngột thì bám nhanh hơn
		local a = 1 - math.exp(-dt / 0.08)
		if raw.Magnitude < 150 then tr.vel = tr.vel:Lerp(raw, a) else tr.vel = Vector3.zero end -- nhảy xa = dịch chuyển, bỏ qua
		tr.pos, tr.t = root.Position, now
	end
end

local function targetVelocity()
	local tr, root = Aim.tr, Aim.root
	if not (tr and root and tr.root == root) then return Vector3.zero end
	local pv = root.AssemblyLinearVelocity
	local best = tr.vel
	local c1 = Vector3.new(pv.X, 0, pv.Z)
	if c1.Magnitude > best.Magnitude and c1.Magnitude < 150 then best = c1 end
	if tr.hum then
		local c2 = tr.hum.MoveDirection * tr.hum.WalkSpeed
		if c2.Magnitude > best.Magnitude and c2.Magnitude < 150 then best = c2 end
	end
	return best
end

-- vị trí ngắm tính NGAY lúc skill được bắn + đón đầu hướng di chuyển
local aimPointRaw
local aimMemo = { t = 0, root = nil, pos = nil, ping = 0, pingAt = 0 }
local function aimPoint()
	local root = Aim.root
	if not (root and root.Parent) then return nil end
	local now = os.clock()
	-- game đọc Mouse.Hit / vị trí chuột nhiều lần mỗi frame: tính 1 lần rồi dùng lại trong ~16ms
	if aimMemo.root == root and now - aimMemo.t < 0.016 then return aimMemo.pos end
	local r = aimPointRaw(root)
	aimMemo.t, aimMemo.root, aimMemo.pos = now, root, r
	return r
end
function aimPointRaw(root)
	local pos = root.Position
	if Aim.charPos then
		local dist = (pos - Aim.charPos).Magnitude
		if dist > Aim.range then return nil end
		local ping = aimMemo.ping
		if os.clock() - aimMemo.pingAt > 1 then
			aimMemo.pingAt = os.clock()
			local ok, v = pcall(player.GetNetworkPing, player)
			aimMemo.ping = ok and v or 0
			ping = aimMemo.ping
		end
		local vel = targetVelocity()
		local spd = vel.Magnitude
		if spd > 1.5 then -- đứng yên / rung nhẹ thì không đón đầu (tránh bắn lệch do nhiễu vận tốc)
			local lead = math.min(0.8, Aim.lead + ping * 1.5 + dist / 3000) -- bù độ trễ mạng + thời gian đạn bay
			local off = vel * lead
			if off.Magnitude > 45 then off = off.Unit * 45 end -- không đón quá xa (quái đổi hướng / dịch chuyển)
			pos = pos + off
		end
	end
	return pos
end

-- xoay người về phía mục tiêu (cho skill dùng hướng nhân vật); không làm khi đang auto farm
local function faceTarget(pos)
	local hrp = Aim.hrp
	if farming or not (hrp and hrp.Parent) then return end
	local now = os.clock()
	if now - (Aim.faceAt or 0) < 0.25 then return end -- xoay liên tục làm màn hình giật
	local dir = Vector3.new(pos.X - hrp.Position.X, 0, pos.Z - hrp.Position.Z)
	if dir.Magnitude < 1 then return end
	local look = hrp.CFrame.LookVector
	local flatLook = Vector3.new(look.X, 0, look.Z)
	if flatLook.Magnitude > 0.01 and flatLook.Unit:Dot(dir.Unit) > 0.97 then return end -- đã nhìn đúng hướng
	Aim.faceAt = now
	hrp.CFrame = CFrame.lookAt(hrp.Position, hrp.Position + dir)
end

-- Chỉ aim lệnh SKILL thật: remote nằm trong tool với tham số đầu là phím skill (Z/X/C/V/F) hoặc "CancelHold".
-- Các lệnh còn lại của tool (M1 / Fast Attack gửi hàng trăm lần mỗi giây) bỏ qua ngay, không tính vị trí, không tạo bảng -> hết lag.
local AIM_KEYS = { Z = true, X = true, C = true, V = true, F = true, CancelHold = true }
Aim.hits, Aim.lastKey = 0, ""
Hook.aim = function(remote, args)
	if not Aim.on then return nil end
	local par = remote.Parent
	local a1 = args[1]
	local skill
	if par and par.ClassName == "Tool" then
		skill = type(a1) == "string" and AIM_KEYS[a1]
		if not skill then -- vũ khí / súng gửi thẳng vị trí ngắm (Vector3 / CFrame) không có phím skill
			for i = 1, args.n do
				local t = typeof(args[i])
				if t == "Vector3" or t == "CFrame" then skill = true break end
			end
		end
	else -- remote nằm ngoài tool: chỉ trong 0.6s sau khi bấm phím skill và có Vector3/CFrame trong tham số
		if os.clock() - Aim.keyAt >= 0.6 or remote.Name == "SkillState" then return nil end
		for i = 1, args.n do
			local t = typeof(args[i])
			if t == "Vector3" or t == "CFrame" then skill = true break end
		end
	end
	if not skill then return nil end
	local pos = aimPoint()
	if not pos then return nil end
	faceTarget(pos)
	local out = aimArgs(args, pos, Aim.charPos)
	if out then Aim.hits, Aim.lastKey = Aim.hits + 1, type(a1) == "string" and a1 or remote.Name end
	return out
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
	if not (Aim.on and Aim.toolOn) then return nil end
	local pos, cam = aimPoint(), workspace.CurrentCamera
	if not (pos and cam) then return nil end
	local p = cam:WorldToViewportPoint(pos)
	return Vector2.new(p.X, p.Y) -- cùng hệ toạ độ với UIS:GetMouseLocation (không cộng inset)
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

-- Điểm tham chiếu của FOV: PC (con trỏ tự do) = vị trí con trỏ; mobile hoặc PC đang khoá chuột giữa = giữa màn hình.
-- UIS:GetMouseLocation, WorldToViewportPoint và ViewportPointToRay cùng hệ toạ độ viewport nên so trực tiếp, không cộng / trừ inset.
local GuiService = game:GetService("GuiService")
function Aim.ref(cam)
	local vs = cam.ViewportSize
	if not (UIS.TouchEnabled and not UIS.KeyboardEnabled) and UIS.MouseBehavior ~= Enum.MouseBehavior.LockCenter then
		local ok, m = pcall(UIS.GetMouseLocation, UIS)
		if ok and m then return m end
	end
	return Vector2.new(vs.X / 2, vs.Y / 2)
end

MD.loop(RunService.RenderStepped, function() -- chọn target để aim
	if not Aim.on then Aim.root = nil return end
	local hrp = Aim.hrp
	if not (hrp and hrp.Parent) or os.clock() - (Aim.toolAt or 0) > 0.25 then -- tìm lại nhân vật / tool 4 lần mỗi giây, không phải mỗi frame
		local char
		char, hrp = getChar()
		if not hrp then Aim.root, Aim.charPos, Aim.hrp = nil, nil, nil return end
		Aim.toolAt = os.clock()
		Aim.toolOn = char:FindFirstChildOfClass("Tool") ~= nil
	end
	Aim.charPos, Aim.hrp = hrp.Position, hrp
	if Aim.root and Aim.root.Parent then updateTrack(Aim.root) end

	if Aim.mode == "monster" then -- đang farm quái nào thì aim quái đó
		local troot = target and target:FindFirstChild("HumanoidRootPart")
		if troot and aimValid(troot, Aim.charPos) then Aim.root = troot return end
	end

	local cam = workspace.CurrentCamera
	if not cam then Aim.root = nil return end
	local ref = Aim.ref(cam)
	local cx, cy = ref.X, ref.Y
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
	if not Aim.toolOn then Aim.root = nil return end -- không cầm tool thì không có skill để aim: khỏi quét
	if os.clock() - Aim.scanAt < 0.25 then return end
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
	Aim.root = best -- Silent aim: chỉ mục tiêu trong FOV; không có ai trong FOV thì không đổi hướng skill
end)

-- ---------- No Cooldown Skill ----------
-- Dump SkillsController cho thấy cooldown skill do CLIENT tự giữ: mỗi tool có 1 bảng hàm (v_u_18) với setCooldown / getCooldown,
-- trạng thái nằm trong bảng nội bộ của module (Attribute Cooldown_Z/X chỉ là bản sao để hiển thị, sửa Attribute không có tác dụng).
-- Khi bấm skill game kiểm tra lần lượt: isStunned, isAnySkillActive (đang có skill chạy: Holding/Using/SkillBusy, GlobalSkillBusy,
-- CurrentSkillActionEnd), khoá ActionTime (0.25s Z / 0.1s X, biến cục bộ không sửa được), getCooldown, Mastery.
-- Cách làm: tìm bảng có getCooldown + setCooldown rồi bọc các hàm đó (kiểm cờ mỗi lần gọi, đổi công tắc có tác dụng ngay):
--  * noCD.on   -> getCooldown luôn trả nil, setCooldown không ghi cooldown (ô skill cũng không bị mờ).
--  * noCD.skip -> isAnySkillActive luôn trả false: không phải chờ skill trước kết thúc mới dùng được skill tiếp (spam skill).
-- Tìm bảng: filtergc (nhanh, nếu executor có) hoặc getgc. Tool như Dark Blade có thể được tạo lại khi cầm / hồi sinh nên bảng skill mới
-- sinh ra lúc nào cũng phải bọc ngay: (1) bọc SkillsController.Start, mỗi lần tool khởi tạo skill thì quét sau 0.3 / 1.5 / 4 giây;
-- (2) quét khi có Tool mới vào nhân vật; (3) quét lại mỗi 5 giây; (4) 3 giây sau khi hồi sinh.
-- Misc báo tên các tool đã bọc (đọc từ upvalue của getCooldown) để biết tool nào chưa được bọc.
Farm.noCD = { on = false, skip = false, noAction = false, actionOrig = {}, token = 0, scanning = false, again = false, running = false,
	patched = setmetatable({}, { __mode = "k" }), hooked = false, watched = {} }

function Farm.noCD.active() return Farm.noCD.on or Farm.noCD.skip or Farm.noCD.noAction end

-- Khoá ActionTime: game chặn bấm skill kế khi (ActionTime > 0 và tick() < thời điểm khoá). Biến khoá là cục bộ nên không bọc được,
-- nhưng ActionTime đọc từ bảng cấu hình skill (require(tool.SkillSetup).Skills[Z/X].ActionTime: Dark Blade Z 0.25, X 0.1) -> đặt về 0.
-- Tool khác thường không có ActionTime nên không bị khoá này. Tắt thì trả lại giá trị gốc.
-- Rủi ro: ActionTime = 0 thì game không gửi ActionStart/ActionEnd lên server (SkillState) như thường lệ, server có thể xử lý skill khác đi.
function Farm.noCD.applyAction()
	local N = Farm.noCD
	local function doTool(tool)
		local ms = tool:FindFirstChild("SkillSetup")
		if not (ms and ms:IsA("ModuleScript")) then return end
		local ok, mod = pcall(require, ms)
		if not (ok and type(mod) == "table" and type(mod.Skills) == "table") then return end
		for _, sk in pairs(mod.Skills) do
			if type(sk) == "table" and type(sk.ActionTime) == "number" and sk.ActionTime ~= 0 and N.noAction then
				N.actionOrig[sk] = sk.ActionTime
				sk.ActionTime = 0
			end
		end
	end
	local char = player.Character
	for _, c in ipairs(char and char:GetChildren() or {}) do if c:IsA("Tool") then doTool(c) end end
	for _, c in ipairs(player.Backpack:GetChildren()) do if c:IsA("Tool") then doTool(c) end end
end

function Farm.noCD.restoreAction()
	for sk, v in pairs(Farm.noCD.actionOrig) do pcall(function() sk.ActionTime = v end) end
	Farm.noCD.actionOrig = {}
end

function Farm.noCD.toolName(fn)
	local name = "?"
	pcall(function()
		local getups = (debug and debug.getupvalues) or getupvalues
		for _, v in pairs(getups(fn)) do
			if typeof(v) == "Instance" and v:IsA("Tool") then name = v.Name break end
		end
	end)
	return name
end

function Farm.noCD.patch(t, names)
	local N = Farm.noCD
	local g, st = rawget(t, "getCooldown"), rawget(t, "setCooldown")
	if not (type(g) == "function" and type(st) == "function") or N.patched[t] then return false end
	local act = rawget(t, "isAnySkillActive")
	local name = N.toolName(g)
	local done = pcall(function()
		t.getCooldown = function(...) if N.on then return nil end return g(...) end
		t.setCooldown = function(...) if N.on then return end return st(...) end
		if type(act) == "function" then
			t.isAnySkillActive = function(...) if N.skip then return false end return act(...) end
		end
	end)
	if not done then return false end
	N.patched[t] = { g, st, act }
	names[#names + 1] = name
	return true
end

function Farm.noCD.scan()
	local N = Farm.noCD
	if N.noAction then pcall(N.applyAction) end
	if not (filtergc or getgc) then return 0 end
	if N.scanning then N.again = true return 0 end -- đang quét: quét thêm 1 lần nữa sau đó
	N.scanning = true
	local names = {}
	pcall(function()
		local list
		if filtergc then
			local ok, res = pcall(filtergc, "table", { Keys = { "getCooldown", "setCooldown" } }, false)
			if ok and type(res) == "table" then list = res end
		end
		if list then
			for _, t in ipairs(list) do if type(t) == "table" then N.patch(t, names) end end
		elseif getgc then
			local n = 0
			for _, t in ipairs(getgc(true)) do
				n += 1
				if n % 3000 == 0 then task.wait() end
				if type(t) == "table" then N.patch(t, names) end
			end
		end
	end)
	N.scanning = false
	if not N.active() then N.restore() return 0 end -- bị tắt trong lúc quét
	if #names > 0 then ui.miscInfo("Skill: wrapped " .. table.concat(names, ", ")) end
	if N.again then N.again = false task.defer(N.scan) end
	return #names
end

function Farm.noCD.restore()
	if not Farm.noCD.noAction then Farm.noCD.restoreAction() end
	for t, o in pairs(Farm.noCD.patched) do
		pcall(function()
			t.getCooldown = o[1]
			t.setCooldown = o[2]
			if o[3] then t.isAnySkillActive = o[3] end
		end)
	end
	Farm.noCD.patched = setmetatable({}, { __mode = "k" })
end

function Farm.noCD.later(delays) -- quét sau mỗi mốc thời gian (giây) nếu còn bật
	for _, d in ipairs(delays) do
		task.delay(d, function() if Farm.noCD.active() then Farm.noCD.scan() end end)
	end
end

function Farm.noCD.hookStart() -- tool khởi tạo skill (Setup -> SkillsController.Start) thì quét ngay sau đó
	local N = Farm.noCD
	if N.hooked then return end
	pcall(function()
		local res = RS:FindFirstChild("Resources")
		local ms = res and res:FindFirstChild("SkillsController")
		local mod = ms and require(ms)
		if type(mod) == "table" and type(mod.Start) == "function" then
			local orig = mod.Start
			mod.Start = function(...)
				if N.active() then N.later({ 0.3, 1.5, 4 }) end
				return orig(...)
			end
			N.hooked = true
		end
	end)
end

function Farm.noCD.watch(container) -- Tool mới vào Backpack / nhân vật -> quét
	local N = Farm.noCD
	if N.watched[container] then return end
	N.watched[container] = true
	container.ChildAdded:Connect(function(c)
		if c:IsA("Tool") and N.active() then N.later({ 0.5, 2 }) end
	end)
end

function Farm.noCD.refresh() -- bật/tắt vòng quét theo trạng thái 2 công tắc
	local N = Farm.noCD
	N.token += 1
	if not N.active() then N.restore() N.running = false return end
	N.hookStart()
	N.watch(player.Backpack)
	if player.Character then N.watch(player.Character) end
	if N.running then N.token = N.token - 1 return end -- vòng quét đang chạy, giữ nguyên
	N.running = true
	local my = N.token
	task.spawn(function()
		while N.active() and N.token == my do
			N.scan()
			for _ = 1, 10 do
				if not (N.active() and N.token == my) then break end
				task.wait(0.5)
			end
		end
		if N.token == my then N.running = false end
	end)
end

function Farm.noCD.setOn(on) Farm.noCD.on = on Farm.noCD.refresh() end
function Farm.noCD.setSkip(on) Farm.noCD.skip = on Farm.noCD.refresh() end
function Farm.noCD.setAction(on)
	local N = Farm.noCD
	N.noAction = on
	if on then pcall(N.applyAction) else N.restoreAction() end
	N.refresh()
end

player.CharacterAdded:Connect(function(char) -- hồi sinh: tool mới -> quét sớm
	if Farm.noCD.active() then
		Farm.noCD.watch(char)
		Farm.noCD.watch(player.Backpack)
		Farm.noCD.later({ 1, 3, 6 })
	end
end)

-- ---------- Farm mastery trái ----------
local Mas = {
	on = false, fruit = nil, mode = "level", status = "", recording = false, skills = {},
	keys = { Z = true, X = true, C = true, V = false, F = false },
	autoTap = false,   -- mobile: đã chuyển sang bấm nút skill (do gọi remote 6 giây mà không thấy tác dụng)
	switchAfter = 6,   -- giây không thấy quái mất máu / đổi quái thì chuyển từ remote sang bấm nút (mobile)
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

-- Bấm cùng lúc tất cả phím đã chọn rồi nhả (nhanh hơn bấm lần lượt từng phím); delay < 0.06 thì chỉ giữ 1 frame
function Mas.hold()
	if Mas.delay >= 0.06 then task.wait(0.06) else task.wait() end
end

function Mas.pressKeys(names)
	for _, k in ipairs(names) do
		pcall(function()
			if VIM then VIM:SendKeyEvent(true, Enum.KeyCode[k], false, game)
			elseif keypress then keypress(KEYCODE[k]) end
		end)
	end
	Mas.hold()
	for _, k in ipairs(names) do
		pcall(function()
			if VIM then VIM:SendKeyEvent(false, Enum.KeyCode[k], false, game)
			elseif keyrelease then keyrelease(KEYCODE[k]) end
		end)
	end
end

-- ---------- Mobile: bấm nút skill trên màn hình ----------
-- Bấm phím ảo (SendKeyEvent) không ăn trên mobile vì skill được kích hoạt bằng nút cảm ứng.
-- Tìm nút Z/X/C/V/F đang hiện trong PlayerGui rồi bấm vào giữa nút.
function Mas.isMobile()
	return UIS.TouchEnabled and not UIS.KeyboardEnabled
end

function Mas.skillButton(key)
	Mas.btns, Mas.btnScan = Mas.btns or {}, Mas.btnScan or {}
	local b = Mas.btns[key]
	if b and b.Parent and isShown(b) then return b end
	Mas.btns[key] = nil
	if os.clock() - (Mas.btnScan[key] or 0) < 1.5 then return nil end -- không quét PlayerGui liên tục
	Mas.btnScan[key] = os.clock()
	local pg = player:FindFirstChild("PlayerGui")
	if not pg then return nil end
	local K, best, bestScore = key:upper(), nil, 0
	for _, d in ipairs(pg:GetDescendants()) do
		if (d:IsA("TextButton") or d:IsA("ImageButton")) and d.AbsoluteSize.X >= 12 and isShown(d) then
			local score = 0
			local nm = d.Name:upper()
			if nm == K or nm == "SKILL" .. K or nm == K .. "SKILL" or nm == "BUTTON" .. K then score = 3 end
			if score == 0 and d:IsA("TextButton") and d.Text:upper():gsub("%s", "") == K then score = 2 end
			if score == 0 then
				for _, c in ipairs(d:GetChildren()) do
					if c:IsA("TextLabel") and c.Text:upper():gsub("%s", "") == K then score = 2 break end
				end
			end
			if score > bestScore then best, bestScore = d, score end
		end
	end
	Mas.btns[key] = best
	return best
end

-- in danh sách nút đang hiện ra console (F9) để biết game đặt nút skill tên gì, tối đa 1 lần / 30 giây
function Mas.dumpButtons()
	if os.clock() - (Mas.dumpAt or 0) < 30 then return end
	Mas.dumpAt = os.clock()
	local pg = player:FindFirstChild("PlayerGui")
	if not pg then return end
	local out = {}
	for _, d in ipairs(pg:GetDescendants()) do
		if #out < 60 and (d:IsA("TextButton") or d:IsA("ImageButton")) and d.AbsoluteSize.X >= 12 and isShown(d) then
			local label = d:IsA("TextButton") and d.Text or ""
			if label == "" then
				for _, c in ipairs(d:GetChildren()) do
					if c:IsA("TextLabel") and c.Text ~= "" then label = c.Text break end
				end
			end
			out[#out + 1] = d:GetFullName():gsub("^.-PlayerGui%.", "") .. " [" .. label .. "]"
		end
	end
	warn("[MinhDz] Mastery: skill button not found. Visible buttons: " .. table.concat(out, " | "))
end

-- bấm 1 nút: touch (SendTouchEvent) hoặc click chuột ảo (SendMouseButtonEvent), không được thì firesignal
-- Có GUI nào của game nằm TRÊN nút skill và nhận được chạm (nút khác, hoặc khung Active) không? Có thì trả về nó.
function Mas.blocker(btn)
	local pg = player:FindFirstChild("PlayerGui")
	if not pg then return nil end
	local pos, size = btn.AbsolutePosition, btn.AbsoluteSize
	local ok, list = pcall(pg.GetGuiObjectsAtPosition, pg, pos.X + size.X / 2, pos.Y + size.Y / 2) -- thứ tự: trên cùng trước
	if not ok then return nil end
	for _, o in ipairs(list) do
		if o == btn or o:IsDescendantOf(btn) then return nil end -- tới nút rồi, phía trên không có gì chắn
		if o:IsA("GuiButton") or o.Active then return o end
	end
	return nil
end

function Mas.tap(btn, click)
	local blk = Mas.blocker(btn)
	if blk then Mas.status = "skill button covered by " .. blk.Name .. ", using direct signal" end
	local pos, size = btn.AbsolutePosition, btn.AbsoluteSize
	local x, y = pos.X + size.X / 2, pos.Y + size.Y / 2
	local sg = btn:FindFirstAncestorOfClass("ScreenGui")
	if sg and not sg.IgnoreGuiInset then
		local ok, inset = pcall(function() return game:GetService("GuiService"):GetGuiInset() end)
		if ok and inset then y = y + inset.Y end
	end
	if VIM and not blk then -- bị chắn thì không chạm vào màn hình (tránh bấm trúng nút khác), chuyển sang firesignal
		if not click then
			local ok = pcall(function()
				VIM:SendTouchEvent(7, 0, x, y)
				Mas.hold()
				VIM:SendTouchEvent(7, 2, x, y)
			end)
			if ok then return true end
		end
		local ok = pcall(function()
			VIM:SendMouseButtonEvent(x, y, 0, true, game, 0)
			Mas.hold()
			VIM:SendMouseButtonEvent(x, y, 0, false, game, 0)
		end)
		if ok then return true end
	end
	if firesignal then
		local ok = pcall(function()
			firesignal(btn.MouseButton1Down)
			firesignal(btn.MouseButton1Up)
			firesignal(btn.MouseButton1Click)
			firesignal(btn.Activated)
		end)
		if ok then return true end
	end
	return false
end

function Mas.tapSkill(key, click)
	local btn = Mas.skillButton(key)
	if not btn then
		Mas.status = "skill button " .. key .. " not found (see console F9)"
		Mas.dumpButtons()
		return false
	end
	Mas.status = "tapping " .. key
	local ok = Mas.tap(btn, click)
	task.wait(0.02) -- giữa các phím trong cùng một vòng; nghỉ Mas.delay tính một lần sau cả vòng
	return ok
end

-- Gọi skill thẳng bằng remote (theo log spy Magma), không cần phím nên chạy được trên mobile.
-- tham số: hướng bắn (vector đơn vị) + vị trí nhân vật
Mas.delay = 0.05 -- giây nghỉ giữa 2 VÒNG skill (mỗi vòng bấm hết các phím đã chọn), chỉnh trong tab Mastery

-- ActionTime của skill (đọc từ tool.SkillSetup.Skills[key], vd Ice-Ice: Z 1, X 1, C 0.5, V 1.25).
-- Trái có ActionTime > 0 (Ice...) không dùng lệnh thả (key, false) như Magma mà gửi:
-- HoldStart -> Remote(key,true,dir,pos) -> Remote(key,"update",dir) -> ActionStart -> Remote("CancelHold",dir) -> HoldEnd
-- -> Remote(key,"update",dir) trong lúc skill chạy -> ActionEnd (theo log M1 Spy). Thiếu ActionStart/ActionEnd thì server bỏ qua skill.
function Mas.actionTime(tool, key)
	Mas.actCache = Mas.actCache or setmetatable({}, { __mode = "k" })
	local c = Mas.actCache[tool]
	if not c then
		c = {}
		pcall(function()
			local ms = tool:FindFirstChild("SkillSetup")
			if ms and ms:IsA("ModuleScript") then
				local mod = require(ms)
				for k, sk in pairs(mod.Skills or {}) do
					if type(sk) == "table" and type(sk.ActionTime) == "number" then c[tostring(k)] = sk.ActionTime end
				end
			end
		end)
		Mas.actCache[tool] = c
	end
	local v = c[key]
	-- Skill đang bị "Skip action lock" đặt ActionTime = 0: lấy giá trị gốc đã lưu
	if (v == nil or v == 0) and Farm.noCD and Farm.noCD.actionOrig then
		pcall(function()
			local ms = tool:FindFirstChild("SkillSetup")
			local sk = ms and require(ms).Skills[key]
			if sk and Farm.noCD.actionOrig[sk] then v = Farm.noCD.actionOrig[sk] end
		end)
	end
	return (type(v) == "number" and v > 0) and v or 0
end

Mas.CANCEL_HOLD = { ["Ice-Ice"] = true } -- trái dùng "CancelHold" thay cho thả (key, false, ...)
function Mas.cast(char, hrp, troot, key)
	local tool = char:FindFirstChild(Mas.fruit)
	local rem = tool and tool:FindFirstChild("Remote")
	local folder = RS:FindFirstChild("Remotes")
	local state = folder and folder:FindFirstChild("SkillState")
	if not (rem and state and key) then return false end
	local d = troot.Position - hrp.Position
	if d.Magnitude > 60 then Mas.status = "flying to target" return true end
	local dir = d.Magnitude > 0.1 and d.Unit or hrp.CFrame.LookVector
	state:FireServer("HoldStart", key, 0)
	rem:FireServer(key, true, dir, hrp.Position)
	rem:FireServer(key, "update", dir)
	task.wait(0.03) -- thời gian giữ skill (log thật giữ khoảng 0.06s)
	-- Phím F (bước chớp, log Rumble): Remote("F", hướng, vị trí) rồi HoldEnd, không có HoldStart / giữ
	if key == "F" then
		rem:FireServer("F", dir, hrp.Position)
		state:FireServer("HoldEnd", "F", 0)
		Mas.status = "casting F"
		task.wait(0.02)
		return true
	end
	local at = Mas.actionTime(tool, key)
	if at > 0 then
		if rem.Parent and hrp.Parent then
			d = (troot.Parent and troot.Position or hrp.Position + dir) - hrp.Position
			if d.Magnitude > 0.1 then dir = d.Unit end
			state:FireServer("ActionStart", key, at)
			if Mas.CANCEL_HOLD[tool.Name] then
				rem:FireServer("CancelHold", dir) -- Ice-Ice (log cũ)
			else
				rem:FireServer(key, false, dir, hrp.Position) -- Rumble và phần lớn trái khác: thả bằng (key, false, hướng, vị trí)
			end
			state:FireServer("HoldEnd", key, 0)
			-- Trong lúc đang ra chiêu game gửi update hướng liên tục rồi ActionEnd sau đúng ActionTime. Làm ở luồng riêng để
			-- không đứng chờ hết ActionTime mới dùng skill kế tiếp, và ActionEnd vẫn gửi đúng lúc (gửi sớm sẽ cắt chiêu).
			local tEnd = os.clock() + math.min(at, 3)
			task.spawn(function()
				local last = dir
				while os.clock() < tEnd and rem.Parent and hrp.Parent do
					if troot.Parent then
						local dd = troot.Position - hrp.Position
						if dd.Magnitude > 0.1 then last = dd.Unit end
					end
					rem:FireServer(key, "update", last)
					task.wait(0.07)
				end
				state:FireServer("ActionEnd", key, 0)
			end)
		else
			state:FireServer("HoldEnd", key, 0)
		end
		Mas.status = "casting " .. key
		task.wait(0.02)
		return true
	end
	-- luôn gửi lệnh thả, kể cả khi vừa tắt công tắc, để không kẹt trạng thái giữ skill
	if rem.Parent and hrp.Parent then
		d = (troot.Parent and troot.Position or hrp.Position + dir) - hrp.Position
		if d.Magnitude > 0.1 then dir = d.Unit end
		rem:FireServer(key, false, dir, hrp.Position)
	end
	state:FireServer("HoldEnd", key, 0)
	Mas.status = "casting " .. key
	task.wait(0.02) -- nghỉ Mas.delay tính một lần sau cả vòng phím (xem vòng lặp Mastery)
	return true
end

-- Melee hay skill? Máu quái ở client luôn chậm hơn server (ping) mà Fast Attack gửi hàng trăm hit/giây,
-- nên so máu hiện tại với Mas.hpPct thì lúc client thấy <= ngưỡng quái đã gần chết.
-- Cách làm: ước lượng sát thương mỗi hit (% máu) từ những hit mà client đã "thấy" (hit gửi trước now - ping),
-- rồi tính máu thật trên server = máu ban đầu - sát thương/hit * số hit đã gửi. Sắp chạm ngưỡng thì chuyển sang skill
-- (kể cả khi thanh máu trên màn hình còn cao), và giảm tốc Fast Attack (Farm.limitOverride) để không đánh lố.
-- Đã chuyển sang skill với con nào thì không quay lại melee với con đó.
function Mas.latency()
	if not Mas.statsItem then
		pcall(function() Mas.statsItem = game:GetService("Stats").Network.ServerStatsItem["Data Ping"] end)
	end
	local ms = Mas.statsItem and select(2, pcall(Mas.statsItem.GetValue, Mas.statsItem))
	return (type(ms) == "number" and ms / 1000 or 0.15) + 0.02
end

function Mas.isMelee(h)
	if Mas.only or not target then return false end
	if Mas.skillFor == target then return false end
	local now = os.clock()
	local pct = h.Health / math.max(h.MaxHealth, 1) * 100
	if Mas.hpTarget ~= target then
		Mas.hpTarget, Mas.pct0, Mas.h0, Mas.hist, Mas.dmg = target, pct, Farm.hitsSent, {}, nil
		Mas.tHit, Mas.tDrop = nil, nil
	end
	local hist = Mas.hist
	hist[#hist + 1] = { now, Farm.hitsSent }
	while #hist > 1 and hist[2][1] < now - 3 do table.remove(hist, 1) end
	-- tự đo độ trễ: từ lúc gửi hit đầu tiên tới lúc thấy máu tụt lần đầu (chính xác hơn số ping của Roblox)
	if not Mas.tHit and Farm.hitsSent > Mas.h0 then Mas.tHit = now end
	if Mas.tHit and not Mas.tDrop and pct < Mas.pct0 then
		Mas.tDrop = now
		local m = math.clamp(now - Mas.tHit, 0.03, 1)
		Mas.latEst = Mas.latEst and (Mas.latEst * 0.5 + m * 0.5) or m
	end
	local lat = Mas.latEst or Mas.latency()
	local seen = Mas.h0 -- số hit đã gửi mà client đã nhìn thấy kết quả
	for i = #hist, 1, -1 do
		if hist[i][1] <= now - lat then seen = hist[i][2] break end
	end
	local n = seen - Mas.h0
	if n >= 3 and Mas.pct0 > pct then Mas.dmg = (Mas.pct0 - pct) / n end -- % máu mỗi hit
	local predicted = pct
	if Mas.dmg then predicted = math.min(pct, Mas.pct0 - Mas.dmg * (Farm.hitsSent - Mas.h0)) end
	local gap = predicted - Mas.hpPct
	if gap <= (Mas.dmg or 0) then -- hit tiếp theo sẽ chạm / vượt ngưỡng: chuyển sang skill
		Mas.skillFor, Farm.limitOverride = target, nil
		return false
	end
	if not Mas.dmg then
		Farm.limitOverride = 12 -- chưa biết mỗi hit mất bao nhiêu %: đánh chậm vài hit đầu để đo
	else
		local left = gap / Mas.dmg -- số hit còn đánh được trước khi chạm ngưỡng
		if left > 100 then Farm.limitOverride = nil else Farm.limitOverride = math.max(6, left * 2.5) end
	end
	return true
end

task.spawn(function()
	while task.wait() and MD.alive() do
		if not (Mas.on and farming) then Farm.limitOverride, Mas.skillFor = nil, nil end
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
				Farm.limitOverride = nil
			else
				local melee = Mas.isMelee(h)
				pcall(function()
					local inMelee = melee
					if not inMelee and not char:FindFirstChild(Mas.fruit) then
						local t = player.Backpack:FindFirstChild(Mas.fruit)
						if t then hum:EquipTool(t) else Mas.status = "tool '" .. Mas.fruit .. "' not found" end
					end
				end)
				local used = {}
				for _, e in ipairs(Mas.skills) do
					if e.on then used[#used + 1] = e end
				end
				-- Normal: đánh melee (Fast Attack) tới khi máu quái <= Mas.hpPct rồi mới chuyển sang skill
				aura, legitAttack = melee, false
				local handled = false
				if not melee then
					-- PC: dùng luôn phím. Mobile: gọi remote trước, 6 giây mà quái không mất máu / không đổi quái thì chuyển sang bấm nút skill
					local mode
					if not Mas.isMobile() then
						mode = (VIM or (keypress and keyrelease)) and "Keys" or "Remote"
					else
						mode = "Remote" -- mobile: gọi thẳng remote
					end
					if mode == "Tap" then -- mobile: bấm nút skill trên màn hình
						for _, k in ipairs(SKILL_KEYS) do
							if Mas.on and farming and Mas.keys[k] and h.Health > 0 then
								local ok, res = pcall(Mas.tapSkill, k, false)
								handled = handled or (ok and res)
							end
						end
					end
					if not handled and mode ~= "Keys" then -- Remote, hoặc Tap không thấy nút nào thì dùng remote
						for _, k in ipairs(SKILL_KEYS) do
							if Mas.on and farming and Mas.keys[k] and h.Health > 0 then
								local ok, res = pcall(Mas.cast, char, hrp, troot, k)
								handled = handled or (ok and res)
							end
						end
					end
					if handled and mode ~= "Keys" then task.wait(Mas.delay) end -- một lần nghỉ cho cả vòng phím
				end
				if melee then
					Mas.status = "melee"
					local t = char:FindFirstChild(selectedWeapon) or player.Backpack:FindFirstChild(selectedWeapon)
					if t and t.Parent ~= char then pcall(hum.EquipTool, hum, t) end
				elseif handled or not next(Mas.keys) then
				elseif #used > 0 then -- dùng skill đã ghi: gọi thẳng remote, không cần bấm phím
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
					if #names > 0 and Mas.on and farming then
						pcall(Mas.pressKeys, names)
						task.wait(math.min(Mas.delay, 0.03)) -- delay 0 = mỗi frame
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

	-- ---------- lưu / nạp cài đặt (qua server khác, mở lại menu) ----------
	local SAVE_FILE = "MinhDz_settings.json"
	local NO_SAVE = { ["Farm Boss"] = true, ["Start Farm Mastery"] = true, ["Spam recorded skills"] = true, ["Record skills"] = true, ["Record purchase"] = true, ["Spectate"] = true, ["Save settings"] = true, ["Start Mastery Farm"] = true }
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
		local list = {}
		for k, on in pairs(data.toggles or {}) do
			if Save.toggles[k] and on ~= Save.toggles[k].on then list[#list + 1] = { k, on } end -- cả công tắc mặc định bật (No Anim...) mà đã tắt
		end
		local function heavy(name) return name:find("Cooldown", 1, true) or name:lower():find("lag", 1, true) end
		table.sort(list, function(a, b)
			local ha, hb = heavy(a[1]) and 1 or 0, heavy(b[1]) and 1 or 0
			if ha ~= hb then return ha < hb end
			return a[1] < b[1]
		end)
		local waited = false
		for _, e in ipairs(list) do
			if heavy(e[1]) and not waited then waited = true task.wait(3) end -- để game tải xong rồi mới quét nặng
			if Save.toggles[e[1]] then pcall(Save.toggles[e[1]].apply, e[2]) end
			task.wait(0.1) -- mỗi công tắc một nhịp, không bật hàng chục thứ trong cùng một khung hình
		end
		Save.enabled = true
		if Save.toggle then Save.toggle.set(true) end
		Save.loading = false
	end

	-- ================= MENU: WindUI (https://footagesus.github.io/WindUI-Docs) =================
	-- Giữ nguyên tên và cách dùng của các hàm dựng menu cũ (makeToggle, makeDropdown, numberRow, makeBtn, makeLabel,
	-- makeSection, newGrid, places[...]) nhưng phần tử thật là của WindUI, nên các trang bên dưới không phải viết lại.
	-- Phần tử WindUI chỉ được tạo khi gọi place(obj) (đúng thứ tự xuất hiện trong code); dropdown / thanh trượt tạo ngay.
	-- Chạy lại script (hoặc còn sót menu của bản cũ): dọn hết menu MinhDZ cũ TRƯỚC khi tải WindUI mới,
	-- nếu không các nút "MinhDZ Hub" và cửa sổ cũ sẽ chồng lên nhau (nhìn như nút bị lỗi).
	-- Chỉ xoá ScreenGui "WindUI" có chữ "MinhDZ Hub" bên trong nên không đụng tới menu WindUI của script khác.
	pcall(function()
		local roots, seen = {}, {}
		local function addRoot(r)
			if r and not seen[r] then
				seen[r] = true
				roots[#roots + 1] = r
			end
		end
		addRoot(parentGui)
		pcall(function() addRoot(player:FindFirstChild("PlayerGui")) end)
		pcall(function() addRoot(game:GetService("CoreGui")) end)
		pcall(function() if gethui then addRoot(gethui()) end end)

		local function isMine(g)
			for _, d in ipairs(g:GetDescendants()) do
				if (d:IsA("TextLabel") or d:IsA("TextButton")) and d.Text == "MinhDZ Hub" then return true end
			end
			return false
		end

		local foundOld = false
		for _, root in ipairs(roots) do
			for _, g in ipairs(root:GetChildren()) do
				if g:IsA("ScreenGui") and g ~= gui then
					-- nút "Open MinhDZ" của các bản cũ (v124 đến v128) có thể nằm trong ScreenGui tên khác
					if g.Name ~= "WindUI" then
						pcall(function()
							local list = g:GetDescendants()
							for _, d in ipairs(#list <= 3000 and list or {}) do
								if (d:IsA("TextButton") or d:IsA("TextLabel")) and d.Text == "Open MinhDZ" then
									local par = d.Parent
									d:Destroy()
									if par and not par:IsA("ScreenGui") and #par:GetChildren() == 0 then par:Destroy() end
								end
							end
						end)
					end
					if g.Name == "AutoFarmGUI" then
						pcall(function() g:Destroy() end)
					elseif g.Name == "WindUI" and isMine(g) then
						foundOld = true
						pcall(function() g:Destroy() end)
					end
				end
			end
		end
		if foundOld then -- các ScreenGui phụ (thông báo / dropdown / tooltip) của WindUI cũ
			for _, root in ipairs(roots) do
				for _, n in ipairs({ "WindUI/Notifications", "WindUI/Dropdowns", "WindUI/Tooltips" }) do
					for _, g in ipairs(root:GetChildren()) do
						if g.Name == n then pcall(function() g:Destroy() end) end
					end
				end
			end
		end
	end)

	local okLoad, WindUI = pcall(function()
		return loadstring(game:HttpGet("https://github.com/Footagesus/WindUI/releases/latest/download/main.lua"))()
	end)
	if not (okLoad and type(WindUI) == "table") then
		warn("MinhDz: cannot load WindUI (needs HttpGet + internet):", tostring(WindUI))
		pcall(function()
			game:GetService("StarterGui"):SetCore("SendNotification", {
				Title = "MinhDZ Hub", Text = "Cannot load WindUI. Check your internet / executor HttpGet.", Duration = 8 })
		end)
		return
	end

	VI_EXACT["Language"] = "Ngôn ngữ"
	VI_EXACT["Teleport to island"] = "Dịch chuyển tới đảo"

	local genv = (getgenv and getgenv()) or _G
	if genv.MinhDzWindow then pcall(function() genv.MinhDzWindow:Destroy() end) end -- chạy lại script: bỏ cửa sổ cũ

	-- Cỡ cửa sổ: mobile giữ 540x330. PC (có bàn phím) to hơn theo màn hình: rộng 40% chiều ngang (540 đến 1000), giữ tỉ lệ 540:330,
	-- cao tối đa 80% chiều cao màn hình. Kéo góc để đổi cỡ tay; thanh "Menu scale" ở Misc phóng cả menu.
	local function menuSize()
		if not UIS.KeyboardEnabled then return UDim2.fromOffset(540, 330) end
		local vp = Vector2.new(1920, 1080)
		pcall(function() vp = workspace.CurrentCamera.ViewportSize end)
		local w = math.clamp(math.floor(vp.X * 0.4), 540, 1000)
		local h = math.floor(w * 330 / 540)
		local maxH = math.max(math.floor(vp.Y * 0.8), 300)
		if h > maxH then
			h = maxH
			w = math.max(math.floor(h * 540 / 330), 520)
		end
		return UDim2.fromOffset(w, h)
	end

	local Window = WindUI:CreateWindow({
		Title = "MinhDZ Hub",
		Icon = "sword",
		Author = "by MinhDz",
		Folder = "MinhDZHub",
		Size = menuSize(),
		Theme = "Dark", -- màu mặc định của WindUI
		Resizable = true,
		SideBarWidth = 170,
		ToggleKey = Enum.KeyCode.RightShift,
		-- Nút "MinhDZ Hub" của WindUI để mở lại menu sau khi bấm "-" (PC lẫn mobile, chỉ hiện lúc menu đang thu nhỏ, kéo được).
		-- Nút "Open MinhDZ" riêng của script (bản cũ) đã bị xoá và được dọn mỗi lần chạy.
		OpenButton = { Enabled = true, OnlyMobile = false, Draggable = true },
	})
	genv.MinhDzWindow = Window

	local showTab, setAutoLevel
	local menuOpen, currentPage = true, "Main"

	-- Tỉ lệ menu: mặc định giống bản 123 (cỡ gốc 540x330, không scale). Thanh "Menu scale" ở Misc: 0 = mặc định, số khác 0 = chỉnh tay.
	local menuScaleManual, scaleApplied = 0, false
	local function applyMenuScale()
		if menuScaleManual > 0 then
			scaleApplied = true
			pcall(function() Window:SetUIScale(menuScaleManual) end)
		elseif scaleApplied then
			scaleApplied = false
			pcall(function() Window:SetUIScale(1) end)
		end
	end

	pcall(function() Window:OnOpen(function() menuOpen = true end) end)
	pcall(function() Window:OnClose(function() menuOpen = false end) end)

	local function track(en, setter) -- đổi ngôn ngữ: đặt lại tiêu đề phần tử
		langHooks[#langHooks + 1] = function() setter(tr(en)) end
	end

	-- ---------- trang (tab) ----------
	local TAB_ICONS = { Main = "sword", ["Second Farm"] = "skull", Visual = "eye", Player = "user", Shop = "shopping-cart",
		Mastery = "flame", Stats = "star", Info = "info", Misc = "settings" }
	local tabNames = { "Info", "Main", "Second Farm", "Visual", "Player", "Shop", "Mastery", "Stats", "Misc" }
	local places = {}
	for _, name in ipairs(tabNames) do
		local tab = Window:Tab({ Title = name, Icon = TAB_ICONS[name] })
		local p = { tab = tab, cur = tab }
		places[name] = setmetatable(p, { __call = function(self, obj)
			if type(obj) == "table" and obj.__make then obj.__make(self.cur) end
		end })
	end

	function showTab(name)
		local p = places[name]
		if p then pcall(function() p.tab:Select() end) end
		currentPage = name
	end
	local function setMenu(open)
		menuOpen = open
		pcall(function() if open then Window:Open() else Window:Close() end end)
	end

	-- phím mở / đóng dự phòng (khác ToggleKey nên không bị bật rồi tắt 2 lần)
	local REOPEN_KEYS = { [Enum.KeyCode.RightControl] = true, [Enum.KeyCode.Insert] = true }
	UIS.InputBegan:Connect(function(input, processed)
		if processed or not REOPEN_KEYS[input.KeyCode] then return end
		if not pcall(function() Window:Toggle() end) then setMenu(not menuOpen) end
	end)

	-- ---------- hàm dựng phần tử ----------
	local function msgSink(label)
		local raw = ""
		langHooks[#langHooks + 1] = function() label.Text = tr(raw) end
		return function(text)
			raw = text or ""
			label.Text = tr(raw)
		end
	end

	local function makeSection(place, text)
		local ok, sec = pcall(function() return place.tab:Section({ Title = tr(text), Opened = true }) end)
		if ok and sec then
			place.cur = sec
			track(text, function(s) pcall(function() sec:SetTitle(s) end) end)
		else
			place.cur = place.tab
		end
	end

	local function newGrid(place, rows)
		return function(obj) place(obj) end
	end

	local function makeBtn(text, callback)
		local b, el = { __raw = text }, nil
		b.__make = function(container)
			el = container:Button({ Title = tr(b.__raw), Callback = function() if callback then callback() end end })
			langHooks[#langHooks + 1] = function() pcall(function() el:SetTitle(tr(b.__raw)) end) end
		end
		return setmetatable(b, {
			__index = function(t, k) if k == "Text" then return rawget(t, "__raw") end end,
			__newindex = function(t, k, v)
				if k == "Text" then
					rawset(t, "__raw", v)
					if el then pcall(function() el:SetTitle(tr(v)) end) end
				else
					rawset(t, k, v)
				end
			end,
		})
	end

	-- ô chữ (trạng thái, ghi chú): Paragraph; gán .Text để đổi nội dung
	local function makeLabel(text, size, color, title)
		local l, el = { __text = text or "", __title = title or "Info" }, nil
		local function desc(v) return (v ~= nil and v ~= "") and v or " " end
		l.__make = function(container)
			el = container:Paragraph({ Title = tr(l.__title), Desc = desc(tr(l.__text)) })
			track(l.__title, function(s) pcall(function() el:SetTitle(s) end) end)
		end
		return setmetatable(l, {
			__index = function(t, k) if k == "Text" then return rawget(t, "__text") end end,
			__newindex = function(t, k, v)
				if k == "Text" then
					rawset(t, "__text", v)
					if el then pcall(function() el:SetDesc(desc(v)) end) end
				else
					rawset(t, k, v)
				end
			end,
		})
	end

	local function makeToggle(label, onChange)
		local t, el = { on = false }, nil
		local titleEn = label
		t.button = { __make = function(container)
			el = container:Toggle({
				Title = tr(titleEn),
				Value = t.on,
				Callback = function(state)
					if state == t.on then return end -- tiếng vọng của t.set / t.apply: không chạy lại hành động
					t.on = state
					if onChange then onChange(state) end
					Save.dirty()
				end,
			})
			track("", function() pcall(function() el:SetTitle(tr(titleEn)) end) end)
		end }
		function t.set(v)
			t.on = v
			if el then pcall(function() el:Set(v) end) end
		end
		function t.setLabel(l)
			if l == titleEn then return end -- chỉ đổi khi chữ thật sự khác (Auto Chest gọi mỗi giây)
			titleEn = l
			if el then pcall(function() el:SetTitle(tr(l)) end) end
		end
		function t.apply(v) -- dùng khi nạp cài đặt: đổi công tắc và chạy hành động
			t.set(v)
			if onChange then onChange(v) end
		end
		if not NO_SAVE[label] then Save.toggles[label] = t end
		return t
	end

	-- thanh trượt (Slider của WindUI); trả về đối tượng có .Parent (cả hàng) và .Visible (false = khoá, mờ đi)
	local function numberRow(place, text, default, minV, maxV, step, onChange)
		local value = default
		local function norm(v)
			v = math.clamp(v, minV, maxV)
			v = minV + math.floor((v - minV) / step + 0.5) * step
			return math.floor(v * 1000 + 0.5) / 1000
		end
		local el = place.cur:Slider({
			Title = tr(text),
			Step = step,
			Value = { Min = minV, Max = maxV, Default = norm(default) },
			Callback = function(v)
				v = norm(tonumber(v) or value)
				if v == value then return end
				value = v
				onChange(v)
				Save.dirty()
			end,
		})
		track(text, function(s) pcall(function() el:SetTitle(s) end) end)
		Save.values[text] = { get = function() return value end, set = function(v)
			value = norm(tonumber(v) or value)
			pcall(function() el:Set(value) end)
			onChange(value)
		end }
		value = norm(default)
		onChange(value)
		local row = {}
		row.Parent = row
		return setmetatable(row, { __newindex = function(t, k, v)
			if k == "Visible" then pcall(function() if v then el:Unlock() else el:Lock() end end) end
		end })
	end

	-- dropdown một lựa chọn. getOptions() -> { tên, ... };  getValue() -> tên đang chọn;  onSelect(tên)
	-- translateOpts: dịch tên lựa chọn khi đổi ngôn ngữ; false cho tên vũ khí / người chơi
	local PERSIST_DD = { ["Boss"] = true, ["Attack Mode"] = true, ["Weapon"] = true, ["Farm Mode"] = true,
		["Fruit"] = true, ["Auto Team"] = true, ["Menu color"] = true, ["Language"] = true, ["Mastery Mode"] = true, ["Aim Mode"] = true, ["Teleport Mode"] = true, ["Mastery fruit"] = true, ["Mastery Mode"] = true, ["Mastery farm"] = true, ["Skill keys"] = true }
	local dropdowns = {}
	local function makeDropdown(place, labelEn, getOptions, getValue, onSelect, translateOpts)
		local self = { wrap = { Parent = true }, current = nil }
		if PERSIST_DD[labelEn] then
			local rawSelect = onSelect
			Save.picks[labelEn] = { get = getValue, select = function(v)
				pcall(rawSelect, v)
				if self.refresh then self.refresh() end
			end }
			onSelect = function(v)
				rawSelect(v)
				Save.dirty()
			end
		end
		local function shown(name) return translateOpts and tr(name) or name end
		local rev, lastKey, el = {}, nil, nil
		local function build() -- danh sách hiển thị + bảng tra ngược
			local ok, list = pcall(getOptions)
			if not ok or type(list) ~= "table" then list = {} end
			local out = {}
			rev = {}
			for i, n in ipairs(list) do
				local s = shown(n)
				out[i] = s
				rev[s] = n
			end
			if #out == 0 then out = { "-" } end
			return out
		end
		local values = build()
		lastKey = table.concat(values, "\1")
		local cur = getValue()
		self.current = (cur ~= nil and cur ~= "") and shown(cur) or nil
		el = place.cur:Dropdown({
			Title = tr(labelEn),
			Values = values,
			Value = (self.current and rev[self.current]) and self.current or nil,
			Multi = false,
			AllowNone = true,
			Callback = function(option)
				if type(option) == "table" then option = option.Title or option[1] end
				if option == nil or option == "-" or option == self.current then return end
				self.current = option
				onSelect(rev[option] or option)
			end,
		})
		function self.refresh()
			local vals = build()
			local key = table.concat(vals, "\1")
			if key ~= lastKey then
				lastKey = key
				pcall(function() el:Refresh(vals) end)
				self.current = nil -- sau khi đổi danh sách, chọn lại giá trị hiện tại ở bên dưới
			end
			local c = getValue()
			if c ~= nil and c ~= "" then
				local s = shown(c)
				if s ~= self.current and rev[s] then
					self.current = s
					pcall(function() el:Select(s) end)
				end
			end
		end
		track(labelEn, function(s)
			pcall(function() el:SetTitle(s) end)
			if translateOpts then self.current = nil self.refresh() end
		end)
		dropdowns[#dropdowns + 1] = self
		return self
	end
	task.spawn(function() -- danh sách động (vũ khí, người chơi, trái...) tự cập nhật; chỉ làm khi menu đang mở
		while task.wait(2.5) and MD.alive() do
			if menuOpen then
				for _, d in ipairs(dropdowns) do pcall(d.refresh) end
			end
		end
	end)

	-- dropdown chọn nhiều (vd phím skill): getSet() -> { [giá trị] = true }, setSet(bảng mới)
	local function makeMulti(place, labelEn, values, getSet, setSet)
		local el
		local function selected()
			local out, set = {}, getSet()
			for _, k in ipairs(values) do if set[k] then out[#out + 1] = k end end
			return out
		end
		el = place.cur:Dropdown({
			Title = tr(labelEn),
			Values = values,
			Value = selected(),
			Multi = true,
			AllowNone = true,
			Callback = function(opt)
				local set = {}
				for _, k in ipairs(type(opt) == "table" and opt or {}) do set[type(k) == "table" and k.Title or k] = true end
				setSet(set)
				Save.dirty()
			end,
		})
		Save.picks[labelEn] = { get = function() return table.concat(selected(), ", ") end, select = function(v)
			local set = {}
			for k in tostring(v):gmatch("%u") do set[k] = true end
			setSet(set)
			pcall(function() el:Select(selected()) end)
		end }
		track(labelEn, function(s) pcall(function() el:SetTitle(s) end) end)
	end

	local okBuild, errBuild = pcall(function()
	-- =====================================================
	-- MAIN PAGE (Auto Farm Level)
	-- =====================================================
	local placeMain = places.Main
	local autoLevelT

	makeSection(placeMain, "Farm")
	autoLevelT = makeToggle("Start Farm", function(on) setAutoLevel(on) end)
	placeMain(autoLevelT.button)
	do
		local t
		t = makeToggle("No Quest", function(on)
			Farm.noQuest = on
			t.set(on)
			if ui.farmChanged then ui.farmChanged() end
		end)
		placeMain(t.button)
		ui.farmChanged = function() -- đổi Farm Mode / No Quest khi đang chạy: khởi động lại
			if Mas.on then ui.restartMas() elseif Boss.on then ui.bossRestart() elseif farming then setAutoLevel(true) end
		end
	end

	local FARM_MODES = { level = "Level", near = "Near", candy = "Candy", boss = "Boss",
		mas_level = "Mastery: Level", mas_near = "Mastery: Near", mas_best = "Mastery: Best" }
	makeDropdown(placeMain, "Farm Mode",
		function() return { "Level", "Near", "Candy" } end,
		function() return FARM_MODES[mainFarmMode] end,
		function(opt)
			mainFarmMode = (opt == "Near" and "near") or (opt == "Candy" and "candy") or "level"
			if ui.farmChanged then ui.farmChanged() end -- đổi chế độ khi đang chạy: khởi động lại ở chế độ mới
		end, true)

	local TP_MODES = { instant = "Instant (Risking)", normal = "Normal" }
	makeDropdown(placeMain, "Teleport Mode",
		function() return { "Instant (Risking)", "Normal" } end,
		function() return TP_MODES[Farm.tpMode] end,
		function(opt) Farm.tpMode = (opt == "Instant (Risking)") and "instant" or "normal" end, true)
	numberRow(placeMain, "Teleport speed", Farm.tpSpeed, 50, 1000, 10, function(v) Farm.tpSpeed = v end)

	makeSection(placeMain, "Combat")

	local MODE_NAMES = { fast = "Fast Attack", legit = "Legit Attack" }
	ui.modeDD = makeDropdown(placeMain, "Attack Mode",
		function() return { "Fast Attack", "Legit Attack" } end,
		function() return MODE_NAMES[attackMode] end,
		function(opt)
			attackMode = opt == "Legit Attack" and "legit" or "fast"
			if attackMode == "legit" then -- Legit giữ animation: ngắt hook xoá animation của Fast, animation đã bị dừng sẽ chạy lại ở đòn kế tiếp
				if Farm.animConn then Farm.animConn:Disconnect() Farm.animConn = nil end
				Farm.animator = nil
			end
			if farming then setAttackFlags(true) end -- đang farm thì đổi kiểu đánh ngay
			pcall(ui.updateStatus)
		end, true)

	makeDropdown(placeMain, "Weapon", getWeaponNames,
		function() return selectedWeapon end,
		function(name)
			selectedWeapon = name
			local char, _, hum = getChar()
			if char and attackMode == "legit" then pcall(ensureEquipped, char, hum) end
			ui.updateStatus()
		end, false)

	numberRow(placeMain, "Height", farmHeight, -50, 200, 1, function(v) farmHeight = v end)
	placeMain(makeToggle("Auto Buso", function(on)
		Farm.buso, Farm.nextBuso, Farm.busoTries = on, 0, 0
	end).button)
	placeMain(makeToggle("Auto Ken", function(on)
		Farm.ken, Farm.nextKen = on, 0
		if on then Farm.kenState = nil end
	end).button)

	do -- Auto Equip Accessories: đọc giá trị trong PlayerData rồi chỉ bắn Remote đúng 1 lần (không dropdown, không chọn tay)
		-- PlayerData.CurrentAccessory = tên phụ kiện cần mặc; PlayerData.Accessory = phụ kiện đang mặc (hiện tên sau khi dùng Remote).
		-- Chưa thấy tên trong PlayerData.Accessory thì bắn Remote 1 lần; thấy rồi thì không bắn (Remote là công tắc, bắn nữa sẽ tháo).
		-- So tên bỏ qua hoa thường, khoảng trắng và dấu: "Santa Hat" = "SantaHat" = "santa_hat".
		local NAMES = { ["Santa Hat"] = true, ["Cool Shades"] = true, ["Elf Hat"] = true, ["Swordsman Hat"] = true,
			["Usoap's Hat"] = true, ["Black Cape"] = true, ["Coat"] = true }
		local WORDS = { "hat", "cape", "coat", "shades", "cap", "mask", "crown", "helmet", "scarf", "glasses", "goggles", "bandana", "wings" }
		local WEAPON_CATEGORY = { melee = true, sword = true, gun = true, ["blox fruit"] = true, fruit = true, ["devil fruit"] = true }
		local function toolCategory(t)
			local cat = t:GetAttribute("ToolCategory")
			if type(cat) ~= "string" or cat == "" then
				local ok, tip = pcall(function() return t.ToolTip end)
				cat = ok and tip or nil
			end
			if type(cat) ~= "string" or cat == "" then
				for _, key in ipairs({ "Category", "ToolType", "Type" }) do
					local v = t:GetAttribute(key)
					if type(v) == "string" and v ~= "" then cat = v break end
				end
			end
			return type(cat) == "string" and cat:lower() or nil
		end
		local function isAccessory(t) -- chỉ dùng khi PlayerData.CurrentAccessory trống
			if not t:IsA("Tool") or t:FindFirstChild("M1Remote") then return false end
			local cat = toolCategory(t)
			if cat == "wear" or (cat and cat:find("access", 1, true)) then return true end
			if cat and WEAPON_CATEGORY[cat] then return false end
			if NAMES[t.Name] then return true end
			local n = t.Name:lower()
			for _, w in ipairs(WORDS) do
				if n:find(w, 1, true) then return t:FindFirstChild("Remote") ~= nil end
			end
			return false
		end

		local function norm(x)
			if typeof(x) == "Instance" then x = x.Name end
			return (tostring(x or ""):lower():gsub("[%s%p_]+", ""))
		end
		local function pdata(name) -- giá trị trong LocalPlayer.PlayerData[name]
			local pd = player:FindFirstChild("PlayerData")
			local v = pd and pd:FindFirstChild(name)
			if v and v:IsA("ValueBase") then return v.Value end
		end
		local function isEquipped(name) -- PlayerData.Accessory có tên phụ kiện đó chưa
			local cur, want = norm(pdata("Accessory")), norm(name)
			return cur ~= "" and want ~= "" and (cur == want or cur:find(want, 1, true) ~= nil or want:find(cur, 1, true) ~= nil)
		end
		local function findTool(name) -- tool trong Backpack / nhân vật có tên khớp (không phân biệt khoảng trắng)
			local want = norm(name)
			for _, container in ipairs({ player.Character, player.Backpack }) do
				if container then
					for _, t in ipairs(container:GetChildren()) do
						if t:IsA("Tool") and norm(t.Name) == want then return t end
					end
				end
			end
		end

		-- cầm tool lên, bắn Remote ĐÚNG 1 LẦN, đợi PlayerData.Accessory hiện tên (tối đa 3 giây), rồi cất tool
		local function fireOnce(char, hum, tool, name)
			if tool.Parent ~= char then hum:EquipTool(tool) end -- game bắt phải cầm tool lên thì Remote mới có tác dụng
			local held
			for _ = 1, 10 do
				held = char:FindFirstChild(tool.Name)
				if held and held:IsA("Tool") then break end
				task.wait(0.1)
			end
			local remote = held and held:FindFirstChild("Remote")
			if not remote then return false end
			task.wait(0.1)
			remote:FireServer()
			for _ = 1, 30 do
				if isEquipped(name) then break end
				task.wait(0.1)
			end
			pcall(hum.UnequipTools, hum)
			return isEquipped(name)
		end

		local Acc = { char = nil, tried = {}, busy = false, lastFire = -99 }
		local accT
		-- Mỗi tên phụ kiện chỉ bắn 1 lần cho mỗi lần: bật công tắc / hồi sinh / đổi phụ kiện. Bắn xong mà tên vẫn chưa hiện thì
		-- KHÔNG bắn lại (bắn nữa có thể tháo), đợi lần hồi sinh hoặc bật lại công tắc.
		local function step()
			if Acc.busy then return end
			local char = player.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if not (hum and hum.Health > 0) then return end
			if Acc.char ~= char then Acc.char, Acc.tried = char, {} end
			local cur = pdata("CurrentAccessory")
			local names = {}
			if cur ~= nil and norm(cur) ~= "" then
				names[1] = typeof(cur) == "Instance" and cur.Name or tostring(cur)
			else -- PlayerData.CurrentAccessory trống / không có: dùng danh sách tool phụ kiện như bản cũ
				for _, container in ipairs({ player.Backpack, char }) do
					for _, t in ipairs(container:GetChildren()) do
						if isAccessory(t) then names[#names + 1] = t.Name end
					end
				end
			end
			for _, name in ipairs(names) do
				local key = norm(name)
				if isEquipped(name) then
					Acc.tried[key] = nil -- đang mặc: nếu sau này bị mất (về lại trống) thì được thử lại 1 lần
				elseif not Acc.tried[key] and os.clock() - Acc.lastFire >= 5 then
					local tool = findTool(name)
					if tool then
						Acc.tried[key], Acc.lastFire, Acc.busy = true, os.clock(), true
						local ok, worn = pcall(fireOnce, char, hum, tool, name)
						Acc.busy = false
						if not (ok and worn) then
							warn("[MinhDz] Auto Equip Accessories: sent the remote once for '" .. name
								.. "' but PlayerData.Accessory = '" .. tostring(pdata("Accessory")) .. "'. Not retrying (the remote is a toggle).")
						end
						return
					end
				end
			end
		end
		task.spawn(function()
			while MD.alive() do
				task.wait(1.5)
				if accT and accT.on then pcall(step) end
			end
		end)
		accT = makeToggle("Auto Equip Accessories", function(v)
			accT.set(v)
			if v then Acc.tried = {} end
		end)
		placeMain(accT.button)
		player.CharacterAdded:Connect(function() Acc.char, Acc.tried = nil, {} end) -- hồi sinh: được bắn lại 1 lần
	end

	local status = makeLabel("", 11, C.muted, "Status")
	status.Size = UDim2.new(1, 0, 0, 0)
	status.AutomaticSize = Enum.AutomaticSize.Y
	placeMain(status)

	function ui.updateStatus()
		if not menuOpen then return end -- menu đang đóng: khỏi dựng chữ (mở lại là cập nhật ngay vòng sau)
		local lines = {}
		if Level.mode then
			lines[#lines + 1] = "Level: " .. tostring(Level.cur or "?") .. "  ->  " .. tostring(Quest.tbl or "no quest yet")
		end
		if farming then lines[#lines + 1] = "Mode: " .. tostring(FARM_MODES[farmMode]) end
		if farming and Mas.on then lines[#lines + 1] = "Mastery farm: skills only, no normal attack. Turn off Start Farm to stop." end
		local tName = (farmMode == "level") and selectedName or (target and target.Name)
		local weaponTxt = selectedWeapon or "?"
		lines[#lines + 1] = "Target: " .. (tName or "none") .. "  |  Weapon: " .. weaponTxt
		if farming and farmMode ~= "level" and Farm.note then lines[#lines + 1] = Farm.note end
		if farming and Farm.atkNote then lines[#lines + 1] = Farm.atkNote end
		if Quest.active then
			lines[#lines + 1] = "Quest: " .. tostring(Quest.tbl) .. "  |  Number: " .. tostring(Quest.num)
			lines[#lines + 1] = "Kills: " .. tostring(kills) .. "/" .. tostring(questNeed)
		end
		if Level.mode and Level.note then lines[#lines + 1] = Level.note end
		if autoChest and chestInfo ~= "" then lines[#lines + 1] = chestInfo end
		local t = tr(table.concat(lines, "\n"))
		if status.Text ~= t then status.Text = t end
	end

	-- =====================================================
	-- SECOND FARM PAGE (Boss, Auto Chest)
	-- =====================================================
	local placeSecond = places["Second Farm"]
	makeSection(placeSecond, "Boss")
	do -- Boss: chọn boss + Farm Boss / Farm All Boss
		local bossDD
		bossDD = makeDropdown(placeSecond, "Boss",
			function()
				local out = {}
				for _, n in ipairs(Boss.spawned) do out[#out + 1] = n end
				if #out == 0 then out[1] = "(no boss spawned)" end
				return out
			end,
			function() return Boss.name end,
			function(v)
				for _, b in ipairs(BOSSES) do
					if b[1] == v then
						Boss.name = v
						Boss.questAt = 0
					end
				end
			end, false)
		local bossGrid = newGrid(placeSecond, 1)
		local refreshBtn
		local function refreshBosses()
			pcall(Farm.scanBosses)
			refreshBtn.Text = tr("Refresh Boss (") .. #Boss.spawned .. ")"
			pcall(bossDD.refresh)
		end
		refreshBtn = makeBtn("Refresh Boss", refreshBosses)
		bossGrid(refreshBtn)
		task.spawn(function() task.wait(2) refreshBosses() end)
		local oneT, allT, hopBossT
		local function stopBoss()
			Boss.on, Boss.hop = false, false
			oneT.set(false)
			allT.set(false)
			if hopBossT then hopBossT.set(false) end
			Save.dirty() -- Farm All Boss được lưu: tắt (kể cả do chế độ farm khác tắt) thì cập nhật file ngay
		end
		ui.bossOff = stopBoss
		local function startBoss(all)
			if Mas.on then ui.fastMasOff() end
			autoLevelT.set(false)
			Boss.on, Boss.all, Boss.questAt, Farm.bossIdle = true, all, 0, nil
			Boss.startedAt, Boss.idleSince = os.clock(), nil
			Farm.bossQ.name = nil
			Farm.bossQFail = {}
			farmMode = "boss"
			ui.applyFarm(true)
			oneT.set(not all)
			allT.set(all)
		end
		ui.bossRestart = function() startBoss(Boss.all) end
		oneT = makeToggle("Farm Boss", function(on)
			if on then startBoss(false) else stopBoss() ui.applyFarm(false) end
		end)
		allT = makeToggle("Farm All Boss", function(on)
			if on then startBoss(true) else stopBoss() ui.applyFarm(false) end
		end)
		placeSecond(oneT.button)
		placeSecond(allT.button)
		-- Auto Hop Kill All Boss: Farm All Boss, đánh hết boss đang có thì tự sang server khác (vòng kiểm tra nằm ở tab Misc,
		-- nơi có sẵn hàng đợi Auto Execute). Tắt Farm All Boss thì tự tắt luôn công tắc này.
		hopBossT = makeToggle("Auto Hop Kill All Boss", function(on)
			Boss.hop = on
			if on then startBoss(true) end
			ui.miscInfo(on and "Auto Hop Boss on: kill every boss, then switch server" or "Auto Hop Boss off")
		end)
		placeSecond(hopBossT.button)
		numberRow(placeSecond, "Hop wait (s)", Boss.hopWait, 3, 60, 1, function(v) Boss.hopWait = v end)
	end


	makeSection(placeSecond, "Chest")
	-- Auto Chest (chạm từ xa tất cả rương)
	local chestT
	chestT = makeToggle("Auto Chest", function(on) setAutoChest(on) end)
	placeSecond(chestT.button)
	function ui.setChestLabel()
		chestT.setLabel(autoChest and ("Auto Chest  |  left " .. chestFound .. "  -  collected " .. chestCollected) or "Auto Chest")
	end


	-- =====================================================
	-- AUTO FARM KEN (Instinct): đứng sau lưng Galley Captain để bị đánh và né, tăng InstinctExp tới 5000
	-- Làm theo script ken.lua của bạn: bật Ken, dịch chuyển tới Galley Captain (sau lưng 4 stud), hết lượt né (InstinctDodges = 0)
	-- thì rejoin (xếp script chạy lại; công tắc được lưu nên tự bật lại), đủ 5000 exp thì dừng.
	-- =====================================================
	makeSection(placeSecond, "Ken")
	local KenFarm = { token = 0, target = nil, kenOn = false, kenBlock = 0, rejoining = false, status = "" }
	local kenInfo = makeLabel("", 11, C.muted, "Ken status")
	local CollectionService = game:GetService("CollectionService")
	local KEN_MAX_EXP = 5000
	local KEN_SAFE_HEIGHT = 60 -- hết lượt né: đứng cách đầu quái chừng này (stud) để không bị đánh
	local kenT, kenRejoinT -- kenT: chỉ farm Ken (không rejoin); kenRejoinT: farm Ken + tự rejoin khi hết lượt né

	local function kenRejoin()
		if KenFarm.rejoining then return end
		KenFarm.rejoining = true
		KenFarm.status = "Rejoining..."
		pcall(Save.dirty) -- lưu công tắc đang bật để script chạy lại tự farm tiếp
		local g = (getgenv and getgenv()) or _G
		local q = g.queue_on_teleport or g.queueonteleport or (g.syn and g.syn.queue_on_teleport) or (g.fluxus and g.fluxus.queue_on_teleport)
		if q and not AUTO_EXECUTE_SCRIPT:match("^%s*$") then pcall(q, AUTO_EXECUTE_SCRIPT) end
		task.wait(1.5)
		task.spawn(function()
			local attempt = 0
			while MD.alive() do
				attempt = attempt + 1
				pcall(function()
					if attempt == 1 and #Players:GetPlayers() > 1 then
						TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, player)
					else
						TeleportService:Teleport(game.PlaceId, player)
					end
				end)
				task.wait(5)
			end
		end)
	end

	local function kenEnable(char)
		if KenFarm.kenOn or os.clock() < KenFarm.kenBlock then return end
		if not CollectionService:HasTag(char, "Ken") or char:FindFirstChild("KenDisabled") then return end
		local raid = char:FindFirstChild("InRaid")
		if raid and raid:IsA("BoolValue") and raid.Value then return end
		local remotes = RS:FindFirstChild("Remotes")
		local ce = remotes and remotes:FindFirstChild("CommE")
		if ce and pcall(function() ce:FireServer("Ken", true) end) then
			KenFarm.kenOn = true
			Farm.kenState = true
		end
	end

	local function kenTargets()
		local out, enemies = {}, workspace:FindFirstChild("Enemies")
		if not enemies then return out end
		for _, m in ipairs(enemies:GetChildren()) do
			if m:IsA("Model") and m.Name == "Galley Captain" then
				local h = m:FindFirstChildOfClass("Humanoid")
				if h and h.Health > 0 then out[#out + 1] = m end
			end
		end
		return out
	end

	local function kenAlive(m)
		local h = m and m.Parent and m:FindFirstChildOfClass("Humanoid")
		return h ~= nil and h.Health > 0
	end

	task.spawn(function() -- Ken bị tắt (bị khoá 5.5s) / hồi sinh thì bật lại
		local remotes = RS:WaitForChild("Remotes", 30)
		local dis = remotes and remotes:FindFirstChild("DisableKen")
		if dis then
			dis.OnClientEvent:Connect(function()
				if MD.alive() then KenFarm.kenOn, KenFarm.kenBlock = false, os.clock() + 5.5 end
			end)
		end
		player.CharacterAdded:Connect(function()
			if MD.alive() then KenFarm.kenOn, KenFarm.kenBlock, KenFarm.target = false, 0, nil end
		end)
	end)

	local function kenRun(token, allowRejoin)
		local exp = player:WaitForChild("InstinctExp", 60)
		local dodge = player:WaitForChild("InstinctDodges", 60)
		local function live() return MD.alive() and KenFarm.token == token end
		if not (exp and dodge) then
			KenFarm.status = "values not found"
			kenT.set(false)
			kenRejoinT.set(false)
			return
		end
		local t0 = os.clock()
		while live() and os.clock() - t0 < 8 and dodge.Value <= 0 do task.wait(0.25) end -- dữ liệu nạp chậm sau khi vào server
		task.wait(1)
		while live() do
			if exp.Value >= KEN_MAX_EXP then
				KenFarm.status = "DONE"
				ui.miscInfo("Farm Ken: DONE")
				kenT.set(false)
				kenRejoinT.set(false)
				KenFarm.token = KenFarm.token + 1
				return
			end
			local outOfDodges = dodge.Value <= 0
			local char = player.Character
			local hrp = char and char:FindFirstChild("HumanoidRootPart")
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			-- đưa nhân vật tới vị trí trên đầu quái (tránh bị đánh chết lúc hết lượt né); chỉ dịch lại khi lệch > 3 stud
			local function goAbove()
				if not kenAlive(KenFarm.target) then
					local list = kenTargets()
					KenFarm.target = #list > 0 and list[math.random(#list)] or nil
				end
				if not (KenFarm.target and char and hrp) then return end
				pcall(function()
					local want = KenFarm.target:GetPivot() * CFrame.new(0, KEN_SAFE_HEIGHT, 0)
					if (hrp.Position - want.Position).Magnitude > 3 then
						char:PivotTo(want)
						hrp.AssemblyLinearVelocity = Vector3.zero
						hrp.AssemblyAngularVelocity = Vector3.zero
					end
				end)
			end
			if outOfDodges and allowRejoin then
				if char and hrp and hum and hum.Health > 0 then goAbove() end
				kenRejoin()
				return
			end
			if char and hrp and hum and hum.Health > 0 then
				kenEnable(char)
				if outOfDodges then
					KenFarm.status = "Out of dodges: waiting above"
					goAbove()
				elseif kenAlive(KenFarm.target) then
					KenFarm.status = "Farming"
					local ok, far = pcall(function() return (hrp.Position - KenFarm.target:GetPivot().Position).Magnitude > 5 end)
					if ok and far then
						pcall(function()
							char:PivotTo(KenFarm.target:GetPivot() * CFrame.new(0, 0, 4))
							hrp.AssemblyLinearVelocity = Vector3.zero
							hrp.AssemblyAngularVelocity = Vector3.zero
						end)
					end
				else
					local list = kenTargets()
					if #list > 0 then
						KenFarm.target = list[math.random(#list)]
					else
						KenFarm.target = nil
						KenFarm.status = "no Galley Captain"
					end
				end
			end
			task.wait(0.25)
		end
	end

	local function kenToggle(label, allowRejoin, other)
		return makeToggle(label, function(on)
			KenFarm.token = KenFarm.token + 1 -- dừng vòng cũ (kể cả công tắc kia)
			KenFarm.target = nil
			if on then
				local o = other()
				if o.on then o.set(false) end -- hai công tắc không chạy cùng lúc
				KenFarm.rejoining, KenFarm.status = false, "Farming"
				task.spawn(kenRun, KenFarm.token, allowRejoin)
			else
				KenFarm.status = ""
			end
		end)
	end
	kenT = kenToggle("Farm Ken", false, function() return kenRejoinT end)
	kenRejoinT = kenToggle("Auto Farm Ken + Rejoin", true, function() return kenT end)
	placeSecond(kenT.button)
	placeSecond(kenRejoinT.button)
	placeSecond(kenInfo)
	task.spawn(function()
		while MD.alive() do
			task.wait(0.5)
			if menuOpen then
				pcall(function()
					local exp, dodge = player:FindFirstChild("InstinctExp"), player:FindFirstChild("InstinctDodges")
					kenInfo.Text = string.format(tr("Exp %s/5000 | Dodges %s | Ken %s | %s"),
						exp and tostring(exp.Value) or "?", dodge and tostring(dodge.Value) or "?",
						KenFarm.kenOn and "ON" or "OFF", tr(KenFarm.status ~= "" and KenFarm.status or "-"))
				end)
			end
		end
	end)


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

	local plInfo = makeLabel("", 11, C.muted, "Info")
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
		function(name) islandPick = name end, false)
	placePl(makeBtn("Teleport to island", function()
		if islandPick then tpIsland(islandPick) end
	end))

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
	MD.loop(RunService.RenderStepped, function() -- vòng FOV đi theo con trỏ (PC) / giữa màn hình (mobile)
		if not Aim.on then return end
		local cam = workspace.CurrentCamera
		if not cam then return end
		local ref = Aim.ref(cam)
		local inset = (gui and gui.IgnoreGuiInset) and Vector2.zero or GuiService:GetGuiInset()
		fovCircle.Position = UDim2.fromOffset(ref.X - inset.X, ref.Y - inset.Y)
	end)
	local aimT
	aimT = makeToggle("Aim Skill", function(on)
		if on and not Hook.install() then
			aimT.set(false)
			ui.miscInfo("Executor does not support recording (hookmetamethod)")
			return
		end
		if on then Hook.installMouse() end
		if on and Hook.mode == "none" then ui.miscInfo("Executor cannot hook remotes: Silent aim will not work") end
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
		end, true)
	numberRow(placePl, "Aim FOV", Aim.fov, 50, 1000, 10, function(v)
		Aim.fov = v
		fovRefresh()
	end)
	numberRow(placePl, "Aim distance", Aim.range, 50, 1000, 10, function(v) Aim.range = v end)
	numberRow(placePl, "Aim prediction", Aim.lead, 0, 1, 0.05, function(v) Aim.lead = v end)
	fovRefresh()

	local ncdT
	ncdT = makeToggle("No Cooldown Skill", function(on)
		if on and not (filtergc or getgc) then
			ncdT.set(false)
			ui.miscInfo("Executor has no getgc")
			return
		end
		Farm.noCD.setOn(on)
		Farm.noCD.setSkip(on)
		Farm.noCD.setAction(on)
	end)
	placePl(ncdT.button)

	-- =====================================================
	-- SHOP PAGE
	-- =====================================================
	local placeShop = places.Shop
	makeSection(placeShop, "Shop")
	local shopHint = makeLabel("Tap an item to buy it from anywhere.", 11, C.muted, "Shop")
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
	local masInfo = makeLabel("", 12, C.text, "Mastery")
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
		masInfo.Text = tr("Mastery: ") .. tostring(list[1].v.Value) .. " / " .. mx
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
		masInfo.Text = Mastery.setAll(MASTERY_TARGET) .. tr(" Mastery file -> ") .. MASTERY_TARGET
	end))
	placeMas(makeToggle("Auto set 600 (all tools)", function(on)
		Mastery.auto = on
		masInfo.Text = tr(on and "Auto Mastery on: keeping every tool at 600" or "Auto Mastery off")
	end).button)

	do -- Farm Mastery: Normal (melee -> skill) hoặc Fast (chỉ skill, No Cooldown)
		makeSection(placeMas, "Farm Mastery")
		local fastT, hpRow, delayRow, start, prev
		Mas.only, Mas.hpPct, Mas.keys = false, 30, { Z = true }

		local function stop()
			Mas.on = false
			if prev then
				selectedWeapon = prev.weapon
				Aim.on, Aim.mode, Aim.root = prev.aim, prev.mode, nil
				if prev.boost then
					Farm.noCD.setOn(false) Farm.noCD.setSkip(false) Farm.noCD.setAction(false)
				end
				prev = nil
			end
			setAttackFlags(false)
			fastT.set(false)
		end
		ui.fastMasOff = stop -- tắt từ bất kỳ đâu (kể cả khi bấm Start Farm)
		local function restart() -- đổi cài đặt lúc đang farm
			if Mas.on then stop() start() end
		end
		ui.restartMas = restart
		local function showRows()
			if hpRow then hpRow.Visible = not Mas.only end
		end

		-- trái ác quỷ: tool tên dạng Tên-Tên (Rumble-Rumble, Light-Light), không phân biệt hoa thường
		local function fruits()
			local out = {}
			for _, container in ipairs({ player.Character, player:FindFirstChild("Backpack") }) do
				for _, t in ipairs(container:GetChildren()) do
					local x, y = t.Name:match("^(.-)%-(.+)$")
					if t:IsA("Tool") and x and x:lower() == y:lower() then out[#out + 1] = t.Name end
				end
			end
			return out
		end
		local function autoFruit() -- tự chọn nếu chưa chọn hoặc trái đã chọn không còn
			local list = fruits()
			if #list > 0 and not table.find(list, Mas.fruit) then Mas.fruit = list[1] end
			return table.find(list, Mas.fruit) ~= nil
		end
		local fruitDD = makeDropdown(placeMas, "Mastery fruit", fruits,
			function() return Mas.fruit end,
			function(name) Mas.fruit = name end, false)
		task.spawn(function()
			while fruitDD.wrap.Parent do
				pcall(function()
					local before = Mas.fruit
					autoFruit()
					if Mas.fruit ~= before then fruitDD.refresh() end
				end)
				task.wait(2)
			end
		end)
		hpRow = numberRow(placeMas, "Skill at HP %", Mas.hpPct, 1, 100, 1, function(v) Mas.hpPct = v end).Parent -- cả hàng
		-- chọn nhiều phím: bấm 1 phím để thêm / bỏ
		makeMulti(placeMas, "Skill keys", SKILL_KEYS,
			function() return Mas.keys end,
			function(set) Mas.keys = set end)
		delayRow = numberRow(placeMas, "Skill delay", Mas.delay, 0, 2, 0.01, function(v) Mas.delay = math.max(0, v) end).Parent

		start = function()
			if not autoFruit() then
				fastT.set(false)
				masInfo.Text = tr("Fruit not found (tool named like Name-Name)")
				return
			end
			autoLevelT.set(false)
			farmMode = mainFarmMode == "near" and "mas_near"
				or (mainFarmMode == "level" and Farm.noQuest and "mas_level") or mainFarmMode
			ui.applyFarm(true)
			setAttackFlags(false)
			prev = { weapon = selectedWeapon, aim = Aim.on, mode = Aim.mode }
			Aim.on, Aim.root = false, nil -- hook aim sẽ ghi đè vị trí trong lệnh skill
			if not Mas.only then
				for _, container in ipairs({ player.Character, player.Backpack }) do
					for _, t in ipairs(container:GetChildren()) do
						if t:IsA("Tool") and t:GetAttribute("ToolCategory") == "Melee" then selectedWeapon = t.Name end
					end
				end
			end
			if not Farm.noCD.on and (filtergc or getgc) then
				prev.boost = true
				Farm.noCD.setOn(true) Farm.noCD.setSkip(true) Farm.noCD.setAction(true)
			end
			Mas.autoTap, Mas.useRemote, Mas.wdTarget = false, false, nil
			Mas.on = true
			fastT.set(true)
			ui.updateStatus()
		end
		fastT = makeToggle("Start Farm Mastery", function(on)
			if on then
				start()
			else
				stop()
				ui.applyFarm(false)
			end
		end)
		placeMas(fastT.button)
		local onlyT
		onlyT = makeToggle("Only spam fruit", function(on)
			Mas.only = on
			onlyT.set(on)
			showRows()
			restart()
		end)
		placeMas(onlyT.button)
		showRows()
	end

	-- =====================================================
	-- INFO PAGE: Candy, Race (đọc từ LocalPlayer.Data), thời gian ở trong server, thời gian server hoạt động
	-- =====================================================
	local placeInfo = places.Info
	makeSection(placeInfo, "Info")
	local infoCandy = makeLabel("", 11, C.muted, "Candy")
	local infoRace = makeLabel("", 11, C.muted, "Race")
	local infoJoined = makeLabel("00:00:00", 11, C.muted, "Time in server")
	local infoUptime = makeLabel("00:00:00", 11, C.muted, "Server uptime")
	placeInfo(infoCandy)
	placeInfo(infoRace)
	placeInfo(infoJoined)
	placeInfo(infoUptime)
	local function dataValue(name)
		local data = player:FindFirstChild("Data")
		local v = data and data:FindFirstChild(name)
		if v and v:IsA("ValueBase") then return v.Value end
	end
	local function fmtNumber(n)
		local s = tostring(math.floor(n)):reverse():gsub("(%d%d%d)", "%1,"):reverse()
		return (s:gsub("^,", ""))
	end
	local function fmtTime(sec)
		sec = math.max(0, math.floor(sec))
		local d = math.floor(sec / 86400)
		local t = string.format("%02d:%02d:%02d", math.floor(sec % 86400 / 3600), math.floor(sec % 3600 / 60), sec % 60)
		return d > 0 and (d .. "d " .. t) or t
	end
	local function refreshInfo()
		local c, r = dataValue("Candy"), dataValue("Race")
		infoCandy.Text = c == nil and tr("not found") or (type(c) == "number" and fmtNumber(c) or tostring(c))
		infoRace.Text = r == nil and tr("not found") or tostring(r)
	end
	placeInfo(makeBtn("Refresh", refreshInfo))
	refreshInfo()
	task.delay(3, refreshInfo) -- dữ liệu người chơi có thể nạp chậm lúc mới vào server

	-- "Thời gian trong server" tính từ lúc script chạy lần đầu ở server này (chạy lại script ở cùng server không tính lại)
	if genv.MinhDzJoinJob ~= game.JobId then genv.MinhDzJoinJob, genv.MinhDzJoinAt = game.JobId, os.time() end
	local joinAt = genv.MinhDzJoinAt
	task.spawn(function()
		while MD.alive() do
			pcall(function()
				infoJoined.Text = fmtTime(os.time() - joinAt)
				infoUptime.Text = fmtTime(workspace.DistributedGameTime) -- giây kể từ lúc server này bắt đầu chạy
			end)
			task.wait(1)
		end
	end)

	-- =====================================================
	-- STATS PAGE
	-- =====================================================
	local placeStat = places.Stats
	makeSection(placeStat, "Stats")

	local statHint = makeLabel("Select stats to add points to (several = points split evenly)", 11, C.muted, "Stats")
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

	local statPoints = makeLabel("", 12, C.text, "Points")
	statPoints.Size = UDim2.new(1, 0, 0, 18)
	placeStat(statPoints)
	local statPtsSet = msgSink(statPoints)
	statPtsSet("Points left: ?")

	numberRow(placeStat, "Points", Stat.amount, 1, 9999, 1, function(v)
		Stat.amount = math.max(1, math.floor(v))
	end)

	local statInfoLabel = makeLabel("", 11, C.muted, "Info")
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
	makeSection(placeMisc, "Language")
	makeDropdown(placeMisc, "Language",
		function() return { "English", "Tiếng Việt" } end,
		function() return LANG == "vi" and "Tiếng Việt" or "English" end,
		function(name) setLang(name == "Tiếng Việt" and "vi" or "en") end, false)
	makeSection(placeMisc, "Game")
	makeDropdown(placeMisc, "Auto Team",
		function() return { "Pirates", "Marines" } end,
		function() return Farm.team end,
		function(name)
			Farm.team = name
			task.spawn(Farm.joinTeam, name) -- không chặn menu; bỏ qua nếu đang ở đúng team
		end, true)

	makeSection(placeMisc, "Performance")
	do -- Fix Lag: tắt particle, vệt, tia, khói, lửa, hiệu ứng skill và số sát thương nổi (tắt công tắc thì trả lại)
		local saved, cons = setmetatable({}, { __mode = "k" }), {} -- weak: object bị xoá thì giải phóng luôn
		local CLASSES = { ParticleEmitter = true, Trail = true, Beam = true, Smoke = true, Fire = true, Sparkles = true,
			BloomEffect = true, BlurEffect = true, SunRaysEffect = true, DepthOfFieldEffect = true }
		local function set(obj, prop, value)
			if saved[obj] == nil then saved[obj] = { prop, obj[prop] } end
			obj[prop] = value
		end
		local function isDamage(label)
			return label:IsA("TextLabel") and label.Text:match("^%s*%-?[%d][%d%.,]*%s*[KkMm]?%s*$") ~= nil
		end
		local fxAt, fxWorld, fxEff = -99, nil, nil
		local function fxRoots() -- clean() chạy cho từng part mới: không tra thư mục mỗi lần
			if os.clock() - fxAt > 2 then
				fxAt = os.clock()
				fxWorld, fxEff = workspace:FindFirstChild("_WorldOrigin"), workspace:FindFirstChild("Effects")
			end
			return fxWorld, fxEff
		end
		local function clean(d)
			if CLASSES[d.ClassName] then
				if d.Name ~= "AutoFarmBlur" then set(d, "Enabled", false) end
			elseif d:IsA("Explosion") then
				set(d, "Visible", false)
			elseif d:IsA("BillboardGui") then
				task.delay(0.03, function()
					if not next(cons) then return end
					for _, c in ipairs(d:GetDescendants()) do
						if isDamage(c) then set(d, "Enabled", false) break end
					end
				end)
			elseif d:IsA("BasePart") then
				local world, fx = fxRoots()
				if (world and d:IsDescendantOf(world)) or (fx and d:IsDescendantOf(fx)) then
					set(d, "LocalTransparencyModifier", 1)
				end
			end
		end
		local muted, lagToken = {}, 0
		local function muteRemotes() -- game dựng hiệu ứng + số sát thương từ 2 remote này: tắt hàm nhận ở máy mình
			if not getconnections then return end
			local folder = RS:FindFirstChild("Remotes")
			for _, n in ipairs({ "FX", "ShowDamageCounter" }) do
				local r = folder and folder:FindFirstChild(n)
				if r and r:IsA("RemoteEvent") then
					for _, c in ipairs(getconnections(r.OnClientEvent)) do
						local ok, enabled = pcall(function() return c.Enabled end)
						if ok and enabled then
							pcall(c.Disable, c)
							muted[#muted + 1] = c
						end
					end
				end
			end
		end
		local lagT
		lagT = makeToggle("Fix lag", function(on)
			lagT.set(on)
			lagToken += 1
			local token = lagToken
			if on then
				task.spawn(function()
					while lagToken == token do
						pcall(muteRemotes)
						task.wait(3)
					end
				end)
				pcall(set, Lighting, "GlobalShadows", false)
			else
				for _, c in ipairs(muted) do pcall(function() c:Enable() end) end
				table.clear(muted)
			end
			for _, c in ipairs(cons) do c:Disconnect() end
			table.clear(cons)
			if on then
				local roots = { workspace, Lighting, player:FindFirstChild("PlayerGui") }
				for _, root in ipairs(roots) do
					cons[#cons + 1] = root.DescendantAdded:Connect(function(d) pcall(clean, d) end)
				end
				task.spawn(function()
					local n = 0
					for _, root in ipairs(roots) do
						for _, d in ipairs(root:GetDescendants()) do
							if not next(cons) then return end
							pcall(clean, d)
							n += 1
							if n % 2000 == 0 then task.wait() end
						end
					end
				end)
			else
				for obj, o in pairs(saved) do pcall(function() obj[o[1]] = o[2] end) end
				table.clear(saved)
			end
		end)
		placeMisc(lagT.button)
	end
	placeMisc(makeToggle("Hide notifications", function(on) Hide.setNotify(on) end).button)
	placeMisc(makeToggle("Hide enemies", function(on) Hide.setMobs(on) end).button)

	makeSection(placeMisc, "Server")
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
		while task.wait(55) and MD.alive() do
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

	-- Auto Rejoin: mặc định TẮT; bật thì rejoin sau mỗi N phút (mặc định 10) tính từ lúc bật. Tự xếp script vào queue_on_teleport (nếu Auto Execute chưa làm) để chạy lại sau khi vào server.
	do
		local rejoinT = makeToggle("Auto Rejoin", function(on)
			Farm.rejoinOn = on
			Farm.rejoinAt = os.clock() + Farm.rejoinMin * 60
			ui.miscInfo(on and ("Auto Rejoin on: rejoin every " .. Farm.rejoinMin .. " min") or "Auto Rejoin off")
		end)
		rejoinT.set(Farm.rejoinOn)
		placeMisc(rejoinT.button)
		numberRow(placeMisc, "Rejoin (min)", Farm.rejoinMin, 1, 120, 1, function(v)
			Farm.rejoinMin = v
			Farm.rejoinAt = os.clock() + v * 60
		end)
		task.spawn(function()
			while task.wait(1) and MD.alive() do
				if Farm.rejoinOn and not Farm.hopOn and not Farm.rejoining and os.clock() >= Farm.rejoinAt then
					Farm.rejoining = true
					if qot and not autoExecT.on and not AUTO_EXECUTE_SCRIPT:match("^%s*$") then pcall(qot, AUTO_EXECUTE_SCRIPT) end
					rejoin()
					task.delay(30, function() -- rejoin chưa chạy được thì thử lại sau 30s
						Farm.rejoining = false
						Farm.rejoinAt = os.clock() + 30
					end)
				end
			end
		end)
	end

	do -- Auto Hop Server: cứ mỗi N phút sang server khác (đã bật thì Auto Rejoin tạm không chạy). Bật Save settings + Auto Execute
		-- để sau khi chuyển server script tự chạy lại và công tắc vẫn bật.
		Farm.hopOn, Farm.hopMin, Farm.hopAt, Farm.hopping = false, 20, 0, false
		local hopT
		hopT = makeToggle("Auto Hop Server", function(on)
			Farm.hopOn = on
			Farm.hopAt = os.clock() + Farm.hopMin * 60
			ui.miscInfo(on and ("Auto Hop on: hop every " .. Farm.hopMin .. " min") or "Auto Hop off")
		end)
		placeMisc(hopT.button)
		numberRow(placeMisc, "Hop (min)", Farm.hopMin, 1, 120, 1, function(v)
			Farm.hopMin = v
			Farm.hopAt = os.clock() + v * 60
		end)
		task.spawn(function()
			while task.wait(1) and MD.alive() do
				if Farm.hopOn and not Farm.hopping and os.clock() >= Farm.hopAt then
					Farm.hopping = true
					if qot and not autoExecT.on and not AUTO_EXECUTE_SCRIPT:match("^%s*$") then pcall(qot, AUTO_EXECUTE_SCRIPT) end
					serverHop()
					task.delay(30, function() -- chưa sang được server khác thì thử lại sau 30s
						Farm.hopping = false
						Farm.hopAt = os.clock() + 30
					end)
				end
			end
		end)
	end

	-- Auto Hop Kill All Boss: không còn boss nào (và không đang đánh boss) liên tục Boss.hopWait giây -> sang server khác
	task.spawn(function()
		while task.wait(1) and MD.alive() do
			local running = Boss.hop and Boss.on and Boss.all and farmMode == "boss" and farming
			if not running then
				Boss.idleSince = nil
			elseif not Farm.hopping and os.clock() - (Boss.startedAt or 0) >= 12 then -- chờ quét boss xong (vừa vào server / vừa bật)
				if Farm.bossIdle and not target then
					Boss.idleSince = Boss.idleSince or os.clock()
					if os.clock() - Boss.idleSince >= Boss.hopWait then
						Boss.idleSince, Farm.hopping = nil, true
						ui.miscInfo("No boss left, switching server...")
						if qot and not autoExecT.on and not AUTO_EXECUTE_SCRIPT:match("^%s*$") then pcall(qot, AUTO_EXECUTE_SCRIPT) end
						serverHop()
						task.delay(30, function() Farm.hopping = false end) -- chưa sang được thì thử lại
					end
				else
					Boss.idleSince = nil
				end
			end
		end
	end)

	numberRow(placeMisc, "Menu scale (0 = default)", 0, 0, 4, 0.1, function(v)
		menuScaleManual = v
		applyMenuScale()
	end)
	Save.values["Skill delay"] = nil -- không lưu: giá trị 0.5 đã lưu từ bản cũ sẽ đè mặc định mới
	Save.values["Menu scale (0 = default)"] = nil -- không lưu: chỉnh nhỏ / lớn quá thì lần sau vẫn lỗi

	makeSection(placeMisc, "Save")
	Save.toggle = makeToggle("Save settings", function(on)
		Save.enabled = on
		Save.write()
		ui.miscInfo(on and "Settings are saved and restored after changing server" or "Settings saving off")
	end)
	placeMisc(Save.toggle.button)
	placeMisc(makeBtn("Save now", function() Save.write() end))

	local miscLabel = makeLabel("", 11, C.muted, "Info")
	miscLabel.Size = UDim2.new(1, 0, 0, 0)
	miscLabel.AutomaticSize = Enum.AutomaticSize.Y
	placeMisc(miscLabel)
	local miscSet = msgSink(miscLabel)
	function ui.miscInfo(text) miscSet(text) end

	-- Bắt đầu / dừng farm (dùng chung cho Start Farm và Mastery Farm)
	local function applyFarm(on)
		if Mas.on then ui.fastMasOff() end
		if Boss.on and farmMode ~= "boss" then ui.bossOff() end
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
		setAttackFlags(on and (farmMode:sub(1, 4) ~= "mas_" or (farmMode == "mas_level" and Farm.noQuest))) -- farm mastery chỉ dùng skill, không đánh thường
		ui.updateStatus()
	end

	ui.applyFarm = applyFarm

	-- Start Farm: bấm 1 lần -> theo Farm Mode (Level / Near / Candy)
	function setAutoLevel(on)
		autoLevelT.set(on)
		farmMode = (mainFarmMode == "level" and Farm.noQuest) and "mas_level" or mainFarmMode
		applyFarm(on)
	end


	-- cập nhật số điểm còn lại khi đang xem tab Stats
	task.spawn(function()
		while task.wait(1) and MD.alive() do
			if menuOpen then
				local pts = Stat.getPoints()
				statPtsSet("Points left: " .. (pts and tostring(pts) or "?"))
			end
		end
	end)
	end)
	if not okBuild then
		warn("MinhDz GUI error:", errBuild)
		local el = makeLabel("Error while building the menu: " .. tostring(errBuild), 11, Color3.fromRGB(255, 120, 120), "Error")
		places.Main(el)
	end

	-- Khởi động
	langHooks[#langHooks + 1] = function() ui.updateStatus() end
	task.spawn(function() -- cập nhật trạng thái cho Near / Candy (Level đã có vòng riêng)
		while task.wait(0.5) and MD.alive() do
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

-- Vào team TRƯỚC khi hiện menu (Remotes.TeamChosen:FireServer("Pirates" | "Marines")). Lấy team đã lưu trong Save settings nếu có, không thì Pirates.
pcall(function()
	if readfile and isfile and isfile("MinhDz_settings.json") then
		local d = HttpService:JSONDecode(readfile("MinhDz_settings.json"))
		local saved = d.enabled and d.picks and d.picks["Auto Team"]
		if saved == "Marines" or saved == "Pirates" then Farm.team = saved end
	end
end)
Farm.joinTeam(Farm.team)

buildGui()

-- báo bản đang chạy; nếu đã có một bản khác chạy từ trước (vd Auto Execute + tự chạy tay) thì cảnh báo, vì vòng lặp của bản cũ vẫn còn chạy
pcall(function()
	local g = (getgenv and getgenv()) or _G
	local prev = g.MinhDzVersion
	g.MinhDzVersion = SCRIPT_VERSION
	local DISCORD = "https://discord.gg/ZagCbVRFr"
	if setclipboard or toclipboard then pcall(setclipboard or toclipboard, DISCORD) end
	task.spawn(function() -- thông báo góc dưới phải của Roblox, chỉ mình thấy
		for _ = 1, 10 do
			local ok = pcall(function()
				game:GetService("StarterGui"):SetCore("SendNotification", {
					Title = "MinhDZ Hub", Text = DISCORD, Duration = 10,
				})
			end)
			if ok then break end
			task.wait(1)
		end
	end)
	warn("MinhDz " .. SCRIPT_VERSION .. " loaded" .. (prev and (" (another copy " .. tostring(prev) .. " was already running: rejoin to clear it)") or ""))
	ui.miscInfo("Version " .. SCRIPT_VERSION .. (prev and (" | WARNING: another copy " .. tostring(prev) .. " is already running, rejoin to clear it") or ""))
end)
