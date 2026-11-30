--[[
	Zenith Hub | Ilegal Soccer
	=========================
	The Zenith interface, filled with the Goalkeeper script's own controls.

	What is inside:
	  * one window, four pages (Main / Extras / Visuals / Config), 720 x 460;
	  * every panel, control, bound, default and dropdown option of the Goalkeeper
	    script, under the exact names the features read;
	  * columns that measure themselves, so collapsing a group or searching
	    re-flows the page instead of leaving holes;
	  * configs saved to ZenithHub/configs, plus place / game / global autoload;
	  * a keybind panel: click a row to flip its module, right click to bind a key.

	How it fits together:
	  1. shared.KaliHub exists before anything else, so the features can start,
	  2. the GUI publishes ZenithHub.values into it on boot,
	  3. the feature block at the bottom reads those values by name, as it always
	     did, and stops itself when the window goes away,
	  4. RightShift (or the Menu Keybind cycle) shows and hides the window.
]]

-- Check for the table that the GUI and the features share between executions.
if not shared then
	return warn("No shared, no script.")
end

-- Initialize Luraph globals if they do not exist.
loadstring("getfenv().LPH_NO_VIRTUALIZE = function(...) return ... end")()

getfenv().PP_SCRAMBLE_NUM = function(...) return ... end
getfenv().PP_SCRAMBLE_STR = function(...) return ... end
getfenv().PP_SCRAMBLE_RE_NUM = function(...) return ... end

-- Created before the GUI so the features can start even if the window fails.
shared.KaliHub = shared.KaliHub or {
	values = {},
	setters = {},
	defaults = {},
}

local ZenithHub = {
	connections = {},
	searchable = {},
	values = {},
	setters = {},
	defaults = {},
	panelEntries = {},
	keybinds = {},
	keybindNames = {},
	listening = nil,
	groups = {},
	pages = {},
	windowKeys = {},
	keyActions = {},
	controls = {},
	configUi = {},
	actions = {},
}

-- Constants.
local TITLE = "Zenith Hub | Ilegal Soccer"
local BUILD = "build 4"
local MENU_KEY = Enum.KeyCode.RightShift
local WINDOW_WIDTH = 720
local WINDOW_HEIGHT = 460
local WINDOW_SCALE = 1 -- 1 = same pixel size as the reference, raise it to make it bigger
local PANEL_WIDTH = 166
local PANEL_HEIGHT = 222
local PANEL_SCALE = 1
local MIN_WIDTH = 330
local MIN_HEIGHT = 240
local MAX_WIDTH = 760
local MAX_HEIGHT = 900
local FONT = Enum.Font.GothamMedium
local FONT_LIGHT = Enum.Font.Gotham
local WHITE = Color3.new(1, 1, 1)
local WINDOW_COLOR = Color3.fromRGB(25, 25, 27)
local PANEL_COLOR = Color3.fromRGB(27, 27, 27)
local BORDER_COLOR = Color3.fromRGB(40, 40, 42)
local CONTROL_COLOR = Color3.fromRGB(30, 30, 32)
local TRACK_COLOR = Color3.fromRGB(20, 20, 20)
local FILL_COLOR = Color3.fromRGB(190, 190, 190)
local TEXT_COLOR = Color3.fromRGB(252, 252, 252)
local MUTED_COLOR = Color3.fromRGB(150, 150, 150)
local DIM_COLOR = Color3.fromRGB(105, 105, 105)
local SOFT_COLOR = Color3.fromRGB(190, 190, 190)
local CONFIG_FOLDER = "ZenithHub/configs"
local TAB_NAMES = { "Main", "Extras", "Visuals", "Config" }

local PANEL_ENTRIES = {
	{ name = "Auto Goalkeeper", key = "-", active = true },
	{ name = "GK Jump Saves", key = "-", active = true },
	{ name = "GK Air Dives", key = "-", active = true },
	{ name = "Auto GK Positioning", key = "-", active = true },
	{ name = "GK Dive Tackle", key = "-", active = true },
	{ name = "Auto Dribble", key = "-", active = true },
	{ name = "Auto Tackle", key = "-", active = true },
	{ name = "Tackle Assist", key = "-", active = true },
	{ name = "Player Chams", key = "-", active = false },
	{ name = "Goal ESP", key = "-", active = true },
	{ name = "Ball ESP", key = "-", active = true },
}


local LAYOUT = {
	Main = {
		{
			title = "Goalkeeper", column = "left", y = 9, height = 167, boxSize = 11,
			items = {
				{ kind = "toggle", name = "Auto Goalkeeper", y = 22, value = true },
				{ kind = "toggle", name = "GK Jump Saves", y = 49, value = true },
				{ kind = "toggle", name = "GK Air Dives", y = 76, value = true },
				{ kind = "dropdown", name = "GK Dive Directions", y = 103, value = "Auto", options = { "Auto", "Left / Right", "Forward Only", "Jump Only" } },
				{ kind = "toggle", name = "GK Friend Check", y = 150, value = true },
			},
		},
		{
			title = "Timing", column = "left", y = 192, height = 162, boxSize = 11,
			items = {
				{ kind = "slider", name = "Dive Tolerance", y = 22, value = 1, min = 0, max = 10, decimals = 0 },
				{ kind = "slider", name = "GK Detection Distance", y = 59, value = 120, min = 0, max = 300, decimals = 0 },
				{ kind = "slider", name = "GK Wait Lookahead (ms)", y = 96, value = 80, min = 0, max = 300, decimals = 0 },
				{ kind = "slider", name = "GK Input Lead (ms)", y = 133, value = 0, min = 0, max = 300, decimals = 0 },
			},
		},
		{
			title = "Positioning", column = "right", y = 9, height = 93, boxSize = 11,
			items = {
				{ kind = "toggle", name = "Auto GK Positioning", y = 22, value = true },
				{ kind = "toggle", name = "GK Angle Cover", y = 49, value = true },
				{ kind = "toggle", name = "GK Manual Override", y = 76, value = true },
			},
		},
		{
			title = "Pressure", column = "right", y = 118, height = 66, boxSize = 11,
			items = {
				{ kind = "toggle", name = "GK Dive Tackle", y = 22, value = true },
				{ kind = "toggle", name = "GK Close Ball Dive", y = 49, value = true },
			},
		},
	},
	Extras = {
		{
			title = "Auto Dribble", column = "left", y = 9, height = 414, boxSize = 11,
			items = {
				{ kind = "toggle", name = "Auto Dribble", y = 22, value = true },
				{ kind = "group", text = "Dribble", y = 49, height = 335, items = {
					{ kind = "slider", name = "Dribble Range", y = 13, value = 22, min = 5, max = 45, decimals = 0 },
					{ kind = "slider", name = "Dribble Lead", y = 50, value = 0.3, min = 0.05, max = 1, decimals = 2 },
					{ kind = "toggle", name = "Predict Impact", y = 87, value = true },
					{ kind = "toggle", name = "Kick Check", y = 114, value = true },
					{ kind = "slider", name = "Dribble Kick Range", y = 141, value = 18, min = 3, max = 30, decimals = 0 },
					{ kind = "slider", name = "Dribble Kick Charge", y = 178, value = 100, min = 0, max = 100, decimals = 0 },
					{ kind = "toggle", name = "Fake Check", y = 215, value = true },
					{ kind = "toggle", name = "Animation Check", y = 242, value = true },
					{ kind = "slider", name = "Dribble Delay Min", y = 269, value = 0, min = 0, max = 1, decimals = 2 },
					{ kind = "slider", name = "Dribble Delay Max", y = 306, value = 0.1, min = 0, max = 1, decimals = 2 },
				} },
			},
		},
		{
			title = "Auto Tackle", column = "left", y = 439, height = 402, boxSize = 11,
			items = {
				{ kind = "toggle", name = "Auto Tackle", y = 22, value = true },
				{ kind = "group", text = "Tackle", y = 49, height = 323, items = {
					{ kind = "toggle", name = "Tackle Players", y = 13, value = true },
					{ kind = "toggle", name = "Tackle NPCs", y = 40, value = true },
					{ kind = "slider", name = "Tackle Range", y = 67, value = 28, min = 1, max = 28, decimals = 0 },
					{ kind = "slider", name = "Tackle Angle", y = 104, value = 180, min = 10, max = 270, decimals = 0 },
					{ kind = "slider", name = "Tackle Delay Min", y = 141, value = 0, min = 0, max = 2, decimals = 2 },
					{ kind = "slider", name = "Tackle Delay Max", y = 178, value = 0.15, min = 0, max = 2, decimals = 2 },
					{ kind = "toggle", name = "Tackle Ball Check", y = 215, value = true },
					{ kind = "toggle", name = "Tackle Dodge Check", y = 242, value = true },
					{ kind = "slider", name = "Tackle Safe Range", y = 269, value = 12, min = 1, max = 28, decimals = 0 },
					{ kind = "toggle", name = "Tackle Face Target", y = 306, value = true },
				} },
			},
		},
		{
			title = "Tackle Assist", column = "right", y = 9, height = 318, boxSize = 11,
			items = {
				{ kind = "toggle", name = "Tackle Assist", y = 22, value = true },
				{ kind = "group", text = "Assist", y = 49, height = 239, items = {
					{ kind = "toggle", name = "Assist Players", y = 13, value = true },
					{ kind = "toggle", name = "Assist NPCs", y = 40, value = true },
					{ kind = "slider", name = "Assist Range", y = 67, value = 28, min = 1, max = 28, decimals = 0 },
					{ kind = "slider", name = "Assist Angle", y = 104, value = 180, min = 10, max = 270, decimals = 0 },
					{ kind = "toggle", name = "Assist Steer", y = 141, value = true },
					{ kind = "toggle", name = "Assist Body Aim", y = 168, value = true },
					{ kind = "toggle", name = "Assist Stop On Dribble", y = 195, value = true },
					{ kind = "toggle", name = "Assist Ball Check", y = 222, value = true },
				} },
			},
		},
		{
			title = "Movement", column = "right", y = 343, height = 105, boxSize = 11,
			items = {
				{ kind = "toggle", name = "Infinite Stamina", y = 22, value = true },
				{ kind = "toggle", name = "Ball Magnet", y = 49, value = true },
				{ kind = "slider", name = "Ball Magnet Range", y = 76, value = 16, min = 0, max = 25, decimals = 0 },
			},
		},
		{
			title = "Ranked", column = "right", y = 464, height = 39, boxSize = 11,
			items = {
				{ kind = "toggle", name = "Auto Rematch", y = 22, value = true },
			},
		},
	},
	Visuals = {
		{
			title = "ESP", column = "left", y = 9, height = 132, boxSize = 11,
			items = {
				{ kind = "toggle", name = "Goal ESP", y = 22, value = true },
				{ kind = "toggle", name = "Ball ESP", y = 49, value = true },
				{ kind = "toggle", name = "Player Chams", y = 76, value = false },
				{ kind = "slider", name = "ESP Max Distance", y = 103, value = 500, min = 50, max = 2000, decimals = 0 },
			},
		},
		{
			title = "ESP Style", column = "left", y = 157, height = 98, boxSize = 11,
			items = {
				{ kind = "dropdown", name = "ESP Color", y = 22, value = "White", options = { "White", "Red", "Green", "Blue", "Yellow" } },
				{ kind = "slider", name = "ESP Transparency", y = 69, value = 0.3, min = 0, max = 1, decimals = 2 },
			},
		},
		{
			title = "World", column = "right", y = 9, height = 78, boxSize = 11,
			items = {
				{ kind = "toggle", name = "Time Changer", y = 22, value = true },
				{ kind = "slider", name = "Time Of Day", y = 49, value = 14, min = 0, max = 24, decimals = 1 },
			},
		},
	},
	Config = {
		{
			title = "Configuration", column = "left", y = 9, height = 334, boxSize = 11,
			items = {
				{ kind = "dropdown", name = "Config list", id = "list", y = 22, value = "...", noSave = true, options = {  } },
				{ kind = "input", name = "Config name", id = "name", y = 69, placeholder = "Enter name..." },
				{ kind = "button", text = "Create config", action = "create", y = 116 },
				{ kind = "button", text = "Load config", action = "load", y = 143 },
				{ kind = "button", text = "Overwrite config", action = "overwrite", y = 170 },
				{ kind = "button", text = "Set place autoload", action = "autoloadPlace", y = 197 },
				{ kind = "button", text = "Set game autoload", action = "autoloadGame", y = 224 },
				{ kind = "button", text = "Set global autoload", action = "autoloadGlobal", y = 251 },
				{ kind = "button", text = "Delete config", action = "delete", y = 278 },
				{ kind = "button", text = "Refresh config list", action = "refresh", y = 305 },
			},
		},
		{
			title = "Autoload", column = "left", y = 359, height = 93, boxSize = 11,
			items = {
				{ kind = "info", id = "place", y = 22, height = 15 },
				{ kind = "info", id = "game", y = 46, height = 15 },
				{ kind = "info", id = "global", y = 70, height = 15 },
			},
		},
		{
			title = "Interface", column = "right", y = 9, height = 125, boxSize = 11,
			items = {
				{ kind = "dropdown", name = "Menu Keybind", y = 22, value = "RightShift", options = { "RightShift", "Insert", "RightControl", "Delete", "End" } },
				{ kind = "button", text = "Unload", action = "unload", y = 69 },
				{ kind = "button", text = "Reset settings", action = "reset", y = 96 },
			},
		},
	},
}

-- Embedded images (png, white with alpha).
local LOGO_ENCODED = [=[
iVBORw0KGgoAAAANSUhEUgAAAYAAAAFoCAMAAABpDtxiAAADAFBMVEX///////////////////////////////////////////////////////
//////////////////////////////////////////////////////////////////////////////////////////////////////////////
//////////////////////////////////////////////////////////////////////////////////////////////////////////////
//////////////////////////////////////////////////////////////////////////////////////////////////////////////
//////////////////////////////////////////////////////////////////////////////////////////////////////////////
//////////////////////////////////////////////////////////////////////////////////////////////////////////////
//////////////////////////////////////////////////////////////////////////////////////////////////////////////
//////////////////////////////////////////////////////////////////////////////////////////////////////////////
//////////////////////////////////////////////////////////////////////////////////////////////////////////////
////////////////////////////////////////////////////////////////////////////////////////+/LkhhAAAAIHRSTlMACBAZ
ISkxOkJKUlpja3N7hIyUnKWttb3Fztbe5u/3/3zanboAADxpSURBVHja7V2HgqI6FCW00FFELAj8/18+UoCUm4Cz6Dr7zCu746jAPbm9xHF+5U
Jo/FdYDiIvOt/1V6hPAKDk/yLwFuqb1heCN1DfQn/OCV8I/iL5J2n0XS+h/ibyfyH4y/v/C8D7lK87/kvW+P8vAG83PV15fXngvQzg6uuLwNvo
70L0V0H4kuxl5LctKTLxXa8AQKC2R/7xQAScLw+8yP4UyE8WSlPkiSB89cBL979C/hGAc+Xwv37VwOsB0Ojv+d1l/rsGwZdyr5L/M/ndfHiEnv
9F4J0CaCI+We5lGHLX9xUm+ALwEgRE+lPy+17c90Mz/QDwwJd4r6E/o7gfuNXQD10oAMAh+ALwKgAW+gdktcO4ci/QeOAdAPxPvD2R/sL2J+T3
M0L/oZ4A8BceeIse/n8wmXn/h/6ZAnAnWAgQvBoAIDM0vf5/AGAWP2EYdRSAPmX8ICHgviZDjExZIfqrfzgKIZKf738cHAa2KoZIMCHwOjX8/8
vEqRpgoX+IwxsH4B4GCwKKEHqx7PnnIQDoH0z0zzj9Rxk0/hwqCLyAJv/HbLQOAKf/KIHqif6jDAplBPYXQpDw1xKh/x4EBgYg9MfRY+KAUQZh
vCCgsMCrNr+L/AC5/zgCMgCc/mS3jxKomOk/yiAVgd2VgLLzaSUGjhwwF4r+NQBkAUTJP9K7WQAYqjCaEFBl0K7GmBSTdZLUgdPR6N/a/wIDzP
sfh0knAHDHUURACV/DAnBC1ClKxzOVZfxrEkjd/1F4FOg/9BlFQOCBXS1Rnf7jBTynqkk2zhVSov8YADADYEL/KLqLAAwnHOtCaHcA5HQQai7I
kzMR/5omnp9boz/OJfoP9zgWWWBXZwzp8Vi27q3wg/fv1QQADMDlz0jrswxAn0cLAnuygKJ8hXScF3Zd6ClR2H+qMkkFYGKAkf5R8pABGE4MAL
wvAAjOh07puCHxxDCs94+VZegqmDlg0Shujgr9hxuRQQsCe1miyJiPC7xRCpZeoCPg/lsAqAxA6B/HNxWALouNLPBTaSCEH1w9H+GdhqEWAuE+
lJJG/w79RQaI814FYDjGEgI7hCO0glQ5HRqMm+AahIGci/D+GXMUmRkgic8a/YfL+DLXw4sr8Br603sJonETdFEQKgB4b8tJvx0ApoHHjZ6kDx
2ARxpzNaCzwB9G/l1t/xNji8ai8iAMpWTQv1OXAUmgiQGOA7BKmQX+xA5CUOzHk8KBOKBcWAdTEDCQEPj9IgimPwMguUEANAQAhoAWjtiqDJED
5L10/UviISwa/ohobCrUctK/HgETA0Qj/QEVPK42TRYW8H/gDRvy7aAAmqPhJWUBhQn+NQD4Y08MENcDuMqEIiCrYXczFZAFgMX/mvJB4ZX7Hz
Q0LiDwr7CAkQFGDmhhAOo4TUwyCP1s94sM4Ev50DkhXQQcgVcm5D4HAMIAJUz/4Z6mZhm0zdw0ASDXY4z0x/MmeMQiAv+IEJK5X2GAuDEA0BdJ
KsqgjUpgG/1FCygIRDOgzah0xCoL/GZvTI+DhgsDZJ0BgOGUPCuD0Cb6L/lQQn0/iE/dINgB/TkJg1DKx/367ICNAU4m+g+3RJVBNp9oaafcLI
HGFSaHSz8Msh3WX48pnovDfn9UDlmcsCS5GwHoc2KJRgYZJBNiy8wPqf3VdX2cHpqWVSIBVnBzGEEwtOqgf4gBysG8qokFJADcH9JfyAAHUXao
b92wsrprXaYRdGX0TwAQ21QwWddkZgE9LSNQAT3FAF6c13e+6fvezH/8V4/LIQ3dX90wqNhAzAnjPkBm24ZdlgK+GCCCNlBflkCUB853OwP0bX
PMY+yDLZu/KTUAxkEp/dO4spLgKMsgH0iVbyG9YRiL68dF3cI6oL/XRRz4HrtlD+jV+UXpGSAVSePQSZKm9k14EQ1RUA1vkjwKAEJZsB/g9KQF
w7tzmeDJRwhMafrfwgRQJmZigORgFwKPbM0Oes72UeNAtCYviKpe8gNOMcbMFQvt6bHfCgCXQCMDJJcVO+QgO8OaGn6a/LIfzMpicJB3IujhXB
KzigD6NQi4IgATA6T5miXYaM7wBhYgv3ensmcrALwyMgqW0uwuDUmdTCQGRQNjnQT6VQwg2UCUAU5rljiRQfFTMsidR//xWVxIGUghNIYvpalz
d8hQzvQXEgNqx+BvQsCoAtZVMJVB6bMyaDE4FwE0TaOe3+NNpRAcgbk95EbrxBgANgR+j0MAhiG4BCpX6T+cNUN0XQZJxia9By+M0vxQ1efmcr
mcj0WGiYHpLwhEIbeHCw6AgICapv9l8yvUEJjgBCTNOgCmpIC7vv/J1d0gzo/1te11H6uMfW9KSI4r7lg2QKT/BEBoVwS/0QmINqlgmhSQDVEf
EMPa7qfihsba7t1gjjncisDzpwJh1qHTMAbAEwfMIEAIuL/AHTAFQikDnIYN6wQaokb6UwfVj/L69uiB8E7XdY9xte2jI79+1PEsgw6LCh5/Yj
lrgQ30UpVfUa+FLGGIDSqYbNNUUAKBnQPIBYP0eF1c28f91pxPo9BPha/wAyIJCRPmRRFNejghaYGE1spHuKpLkhEIseSSaUyAfgsCYCag6LcA
0OWaDNIB4GLHj488t9jdL/WBBNJcV7qVZULmHJWbLaFxP7TTrm+pmjgkOFTMoV+HgACAL0qgOIUKQi1JAayygCL0vfhIYsyPa33MExx4SDIABL
pL3oBgixJXoOH0jh5MZ/T3UzpiEIEQyHNNf0UgWmIAqCDUGpALobQMFfouLs5te62L2Hf5qBkt8imh4CmTiigAo1FcBQyAuKUhUgrC7RCHoZEJ
PtwUerogdJszLCHgx0VVHdLAna4oWKLCn8gQj5gRCNJhyAJud0bHhxgcTUnpluyWvXCIyHsYILluBGA4JIISCJTGiXCEMvTotdytA6mhYWnjd+
Ouj4PZ8o/Eer2+SYJQMUhfOkdn93IgLRNgKAhddYYD2Rt1PVqJ4krBhw3k1wAg6/4IJwCIHMpFGdmfolDxCT5fEasAiAxgKggFq3RTtVdD9ITU
oI+7cSlhuSDwLjefd+4z1yxemJSo9zIU60Z/BQ/YVHC7GQBSpRsD8SCB5khtbd8KwFwfNJLUrRtPDNCNiAuxkp407YQRltvHP1sNgCpgWypMrt
LVA3KeMtFBH/DwLAJ+4B5P7gwAq93GMp8+Cg2BD3aIEeQFzwBcngCABOTAcITqkE3H/zytBtjc5LxwpRA1Q0DSVRUWh4j4vwEAF0zGb1fBLCBn
CEfoEQk5FYBcm3KYPTIGgxvHnu8rCIRnGYEaK2NcPrN0HUkKQM8EJPXwzDoluiuwGEK88kQSPAgyhrQKCXE0xAhDiOUROqyJX+mfqsNIYoGP1A
LIQfp4RCkV1j4FwA2QQaoUcmcJZDmRxsQDgGc8AYDTTkUA/wUEbCdsIp3sUD/uT1WwJoN8VQ+Lqlf4QyM+gv1hFQJJDUcxPimFW1X40mleG+gv
DJfd2A2xzKZhyfjrcwBQGZQIBVoQArLAR6rgMVXIwTywAAAMEsnDpX3jDQCgHy+lHUtIhRlU8MMEzDXNEikkqiHwRwsWQhyAGKsKq41fOE5tES
voT5dG/5C1pZpV8PVgTgoo3rCqBnbCAAIgUoZJ9VQRv2SW1J9velM/eiClwkwq+JSbQtQVBSAWRjjtjYCrawFewh3HauquS7A4S2p3APajvzIO
gIchTNUojzI3+WcXLoOUQXL7MwEAgDZLpB9OYbT/MK/N9He1Ub+uKQ4sTQedS9JN1SiXojDl6R+LDMJKybK3vxRapvkaUhetqVTsRfR30Z9tKX
E0kKUnoyrKsjNXyC1aYJJC6nlXuwkhYZoazV7r8UEMdo28QPfuxtHz0xh7MtqR/sXVWKWbpfPwDpUHLOtnCASLzRCDwywarLDAXhywE/mVvLeg
0EYbyFSN0hAATAZSm/F2pWcRELBYRQQEYPRbssdGGbSr/NHvjh14KjyM6SF1vxJPAig1quD+WI7rYHAR+jJl8YhYCgg/CwK/yTWuDaRpOgAAZL
Qv2Dq44/Y3O+zblg/R31IQei8I/YubKSmQZuk8wEZGYF6e9sJzksnTAIgNAIhK4BUzTaWpyj8mvuzSsGdJjSq4JgCUhala6JZRAGQENAgsy/P8
NQxUAHj5AATAERt6N3cJYSI4WCilLzasAKC/sSC0K9k6GmRQV/wpAgpPAIIIAiCGN80J7zhPcJX+/vMrUJJ7vCkyMxaEXnIGQGF0k7N8FkJyA5
Fl+aCcMkEAc0CaAkWUNYY9gT8nvkr/J+m+FHks9QWC/EkPRhVccABMOuI6ApBNijgSypbXYdBYxSCHpifmxwrNtw3c9JyX2QUAxz5VWd7VG1co
5PVm+mfpxegETABURhmVzwgoHSzqMvODCoG1gXW2GwDbWBNBfwiA6ZBlM+lD4T+N8BL1BfpnhUkFn/OyKBgID2OoLhd5IMJyAb916awgMoFnlU
BZCniHFRZL9XYEACA/RNy1xUkzkZ/TP89MflZ/KPgqc2NSIC/yfFLEFIIFA32ZUQBsVFdwYcTkEQMAitGW+ypheP+L5DfReaZ1qJFgpj6jPwEg
N2nYWz4DYA7IjTzCWWCBwI6CDofa8wia0IFYQwmqgD7XilX34QAwOTEXTC5b2744ZWbqz/Q3VkTXMwBFYXKGh6oomBCaIZgwMCwcASCsIKDbQJ
Dr+EiiXXUAsp2yLAkVicC2FS/UJ+Sn9M8uRgW70L/Ib8ZwdTkhsEDA1woSEgiBLYyhAwC4YcMtivcUQZapsqI5s4XyIlEW6hP9O6pQowqm4p2t
EYDabCkxHlgwkEAwrEjrPA2MEOjZozSB2HY6ZGinUIRlrL5iz9AcqUJmaCV8ceIz+mfGpqRjlgsAlGYZRNQAg2DBQMEhiQFcwPZ3IwChJIEg1z
GP9hRB5jyiXCNmJXyirTSVyD+S1qSC21xe1oA1hWBmAwEEw5Iw0BAwMMASCQVrmFrj/Io/r+NUDhkUqgNMhIYJP1N/2dnG6VjnNM8YTelbjZzS
Uk+tEDDI0pUloaAxgcwCk9W9hK8IA0Aa6RTFhsM9drCBkDBgO5BqlOwbHkRBRMCoXPuC8wnnlswar4DpTyq3VNorEgqaQcM2L5tK5vtbGaDPpr
TETvkAEYAg4i7ITORFifKdXGxZPLhZHsg6jutQ9cbSz0xZJll1OVZVdaTfxlYJLXZx8WbYrU+ACagwlpDDLaEUhoDEYRMle2bE5DBE0Ax9Pw91
nJc8z5H8PP1i/p+yhp4PaFitRK8kqUUiRhumeIitK8LtCbcivTAA98fv/Z5B9OcMUIEDZYGuzT3cMF5KWQ7vXV2uCI/s2eLdP1p14CoACPlTMH
3URHPf8j7luYoNhJLHWwG4TMI6XUyn99xBT2bDur6FAS7gNFOoZfDPAVhKOd3w8k4ADnGqKvDkTTfQlb6QsuE2x4oAGqrIJIH24ACeezxsEN07
rcfi0iaT85xUb7n0GftiqiZQLCB4oNE9TvTjtfY44Uzywrxts2R2oQI9qUQxcPM3wD8qX35s25LHkywgkAajBk5MEmgnL4z6AB4ZHvIWJqDnhS
lONez+7Cv/q8APgTSe4AKAtlgdJ1KV9gskEEPA9/LHOxBolcAyQyA+vfiy18SD06h4auQEg3DDLUnMKhjtlAvgAtHH71CFdZQo0WSKR/Ha7X+E
t/9cQjDSH5wnNVpAUsPsPv0ZBgDGS7xBF+ZLnCwSQn5J+9Lt74ehoYhgSmHDlvBBPF8x2KlXHuQAPsKl6F5M/1sUyykTDkF0ftklu8M0/QfY/p
MJCpcQ17HYJbJbl6re0zubZOHTDY3POgE4VtO6rDPuZf54k4SRNApRrmCyTTO6CvXZYpsw2hkAISw+Xuul6rCbyM+H8SwYJK/hvUeJ56DohIBK
/3Gbg9rvznpljQywX0Ze6qrA+QvjAudQr7BiEOCXsN45wbECQChlnWJ+sE0PtSgkVgG0V02QmhiK8QsDA3kIlfBgYZjzrq5XEU0R6EUGhQr9ky
Q6Q/R/5InapbZXYbrJDp3cwiiqXuQQtBiUBrTgKN37ml0VR4aqRjxXsBqHeXV5LCqAYNc5EQYZtPiFOH9NZOIUYL2YM1wGqe6qfFMs1tNpLDft
fwP9iziRLdAX0F+zg6bQ7MgE8UvMwtRQS0urwOpdea2MYrmgUWGAmf7gg/ZlLLUI7mcBAZW5OguQW4sOe5slPTk9WQJAiomF+Y6XqpM4MdAfSy
XcsL7rjPTfZ1iT6bBREYEkynYPkB0CoNlricrvhviNyQ+poNdA/6tJ/qgNmrvOLkYWS3RBIE42iKH+ftPWdV4Xvhq2YqHn2tcSU+GRvGf6yPQV
wte2W5VvAhVU60XcSQwH4Zn9o89J2HVGhNESFVu84sO6S9AU5VKHINcRyqUh9F9Dn9d8iJowMYPlykh1Bq90OG3jkEsWLxef6R9iafsz9wuO/z
D7X28R3/UUDaMeVpp8s3X36FwehKoQtYhN6q3QjukCJ/bwIvGpOIbWnIyX2OactIdEuG60UF+OfZCni2CP85bGRvrvN67PqIfVLHVyWjPPezLy
oSykAjahlFY4o8tQKa4Mbpuk81LiS6qzjtvkzzkD6K/X0lP5BJfFX5J1+u87oUONCMk8kCbF2qN3h0LY//lMf7E60FYlriVoFx7gABRFvclLu5
fJ1F9vov8c/45OhoTpfNeLufCCqdG2Y+/VVvfVsqlWqkgT6a+cUWcq0teZL16aPPIiLzfFiboTKfNKNtE/gsM/w2ne/sqAit2HRiNkVgPT4Ipp
JybHFV18zUtZAchU2NIkoSM/A5AdN0UHL3mSQg1lIbT9sztE/+5goP9LThKD2lR1Y5SVzOcrW7DJywUAUQro4keeHWBqlFgAyLJNPnl7lG0vwf
5ZFPAi/juI/vdcob8P7f/dJvUhW5+MJgxWdPEpL1X6Q9tfa5jWeQAvIxtGAPI0v23yfLM0NfVTSgBQA7cBC0CaJBba8gNlUt3+o1qRDQG55Z3q
4ps9650vAPABD4D4MbZLwwCMX7ZJ/NyKxED/UBRBXPzDVkVfxQlM/1cdo2fplQ8gMZRaLZGu5O1csvUP7X9oZAZYqZmlm8RPV4ldfIr40e1P2P
ppJ/Fj3/+vob+mBgAECARlazWF5sZ2if7gsYz2yW1zpVRxf1b5auJHoX+UXg2J44X+0pEZL9v/jmOZ+qmLId56bTNIbznta091+vu+de6nCYC4
2hB7eBxV8kvWjwIAhkO83TESrH+z/HnljGIXZgIshmZWDNLLPF9G20rWoZ8eFA9P4i1nrw4N93x16QNwQGj4ynsWzbyjNJO9m/7maaZ8lFSaW0
IydZIBAmiF/p46OY8xQJS32z3fROlMBR0wjOGxIP2JZy4VntUPz0MvBMA0NUJVBKOQtwiGYzJbQFvpDzggW7PSzPOFXS+12Z9s/4tBd0WSx/62
/e8YD6ZWG+exFKAZmcDolZFEtsIA6xNvPaksgNdlbIg9XEmvJRx5C1UAxt8ZIutnYfur4zFfeYyz7WRw02T92SlLjEzQyh5wAI/dRivzXnG5bv
w/Krr9gcgbn+ki7f8whn2vRymTX5+Vj96hAODRcdoYvmjOktDQBCgjrqo62yyA5uGpeEs9QJOn3PeN5WlOwJSXCIclXHnfJJEULwxVg1k+u/il
8geYXGlkAiLpYSbohzM2ezMmAGTDN2s3KN9p+yuRn+n8RyEDw42f3iL9MdYttlefIm8FQD/2L9QNUjhG05OWtgjOZhiP1ZHM3rBeaxPpahqkAB
JfQuHJnH3E+AgLzFo2fgD6u+iNCgAp5z25buh76jjQqZuCMYEhR1viWGIAfxMDzJcI11o1ruWSdo6VjKc6Q22UPobajmuOpXCtZf87L4vBWQBw
/DSk/ZOgJogTS5CajVnedPgLNDIDx1b/t624w50aC08E+ocxHMB6HKNIKloMApv58w76y7LBScrABU9ZkSEANcEjwREQT1+1QDmP2cqku3PBJ/
lp9AeGCIYG27Ovac20nK0wnR7/BvtfA8Bxq2oZnO7DEFiY4BZtk0CaBUq/OjI2KPRNkU9j5HT9q5HfKH2yUJ8lpN6qIP7R67WvDIAT3UsHtEh1
JkjA6FATKgCsBuGEKJyxX687ZrmQcwAZAM/F1oHh5JS25HE5rVTDA+mP3mX9L8diHrrUMZw1FMjznGgUDMrZV8EqAJ62/8MsZe62wQ7tD1Ptl5
J0kzpumAEURLCd3J2iUFIaARgufBf9BbNw+osTXPvIMRIq0EZqJXF00N2c3F8BACqHeFSYcJXx0J9zludA0kfUweyvQWgIPDRJaBio+AbyO2j9
vBLkZH0bOLa9KjDBhEGkezpd7NsAAI58iPBluEQs5m3JOABZZzX7GIbER+mhz4dYklhQrg69RvojTftCUtnx6uHqOe46ucSRlqSTX4ne9EMb+m
YAIPqHo+7tUprbzQ2GaFfIZUda+Jn6EaEhTjIK/1DpVpKSRe47tz9slTj4PjTwEVZaaELBACu5jn64BqZIkAeEvKOQtqkeWCbelP8/ZhoAagIm
NAyL7apJ+MPzdN2/Tn8PoaIX6a+8zQOnWy4gKEzQD2ffEIwGzhCMwqxnMpoWdtXG/FcO1H2J5DdU8fV1HOLIPM4YOq57T+Kv09/zUDBunYYdWC
0f3G7K1CgVT1hWnv1QeYFSC+RBhUD0S/jQrpbW42ampu27ZAOpHBAGpoYGontV8kuFMq8kv1aHKIUcZsoiUisP0R884gGaMT16v0rFTe4F6iku
8IlXOOLlD33BhjWaDNFy8oKBHPxIfjiKd0mDUDY7we2PXuZ7OQbyCzP0XY906V49pG8F4WOeqx4yoGAQRtLQoT72zCPLxQK8JfpQpdTSMRmip0
xwg6XpuAEY9SFD4rIgmOPU0IkC7msjn47psDaRHG5wJS10/iT6raeleuqhSUIAIPSlpp/RFNpE/0bYrbQc2tS0PZ8rIw8dwiP5O4PlKdwidKTG
q5WvXgYNnFeF4gejP8CN60dtyFEwXxp5c/F806ljAv1rsT2L9gOYzvh85BoAcYzD1ED+exH69vM0Xk5+82kxAv1zMnS1DVzQGIA1gXLYzPKUYe
CLGfXa9U3kn+kvbfcDpb+xJO6YSUpgXBhnTQ/v/hIHS5AOPFFGfV7nDfRXyeG6NPrYYSQmrhDayAU+dHaRUH9WIt+z9sNg2e89MwDO5miEcqKG
qVDpXgjkl1SvWqL9wt2vjSWQzUByyJk7Wp9kAyXIZA8bCycUbSAsL2pmLZgibV65mGNTE2A31hJmUgJ3SQlEcXlbJX9gOMvHfYP4gbswxMPCXN
ySactDgQzu+EYIKFF94eiouQOxw6MU8j0gy0zpn/ValXVpOduqKxZXLIqPd9DwGa5FqJIflj0vNP3NTRgi0dyko/SvkNEjWYPAgw82nMZgEuXu
GY+cxPrU5JP9kNUq465YlFYtTP4LMzxXNe/Ld/8K+YmooOq3Hy6uzJdrh8ybuEBaLhnDRr797IF98aIDJhpOxYG0BdujEUmc1Q+Q/H2T+j5s95
g078ukvyr/NSnscf3XBt4aAA5aOfwWQsA7MnyProH+UPq3LQ+HEQDTIat36guXTW+oWIkJ+QNd9OgxqdcDADSiSga8z5KvfR+7vh0AIJO8BQEf
RYzCuQvInygKG7DZaST/iEFrUgJpXt1MjXqRH8jTcEya9x373yx/GA38ictLV90gts1vcSsgJqAuVZ94gV7mZRgQVJdUBpnK4OvaoJ/vhygIgV
j/XyI/dFietAeD6fEbzxoW3FBGAR6uzWuKXBpneIT6UAjTkLhrQc8qeXJ44yXHgRTw8f0Nduc75D+CjooU6N9hX8tcbQJg9RT66fGJRXr1NAfA
dGrG48AOonlietCjTsMQg/E2IB/xjt1vPauNUMCfN9jR16sy0Mblrp5ET5kgOPXDyQ2E8N1If/PA+hNjgU3jonoqe+JQLjIJzAc5v2f3qxJIrT
YP/eMSsAwCvYYQprezXtALIuC58WUoXGlmsGVO640CUGwbWtcT2QNmGjeI/tfLf30YDRUAQTkHr8pAOWTuKR5wNwEwMoFbPNj8+KmsxdyA2l3Y
gKBqu+wBt79nlT0v3fzw/l9yucHi/7fSIJOXAUAs0joS8jcmG+dxPR2YFXQoV/sE7scY4wim/5yDe7PoByaSyT1wdED3YsiVodqZ8xQCNgBoBG
ix/70gm4cGh3DG63GpyKFsB3Ye3MqIrP5yiGmJM3Bg54rX9XoAVAGkJWD7mQHmVKm/SQ3YAHDhvT8h4M8MEEAOQNscizwXzuMrbDKorXNyiqp6
XOEWw+cd+98BBdBUgH9ZshdVqPeTbqc/2PBrQmAxgAKt8q1vm0POp/PxCXHlob6btcSBnCSZxDD9V8j/1+g/JUAED6dLsLE9032S/Ko/ZgqBag
5Af6/LLOUH4FIExv9OV0uj5CFJlupEcCKCkZGdt9CfIyBYQAL9xfm0Vww2yG6JSWvVRTbxI3oAswNA/+iuVZ4m6XR0KB36VFYXe5tqlWYiANI8
tL/j9W6xgPgYsli0LSocazPdnkmMmRWwRvx5QPHiAJCtn8axcAR0PsqhY7PaJHxNskxoydc68j2j7HkPAIoEEkfTx1hyb/IohpuU1WpmS0EpkG
aGyc/oj7kF8Lgcs3i8oWlAKK15yw/NlumUXUaH88HTxcx+15uor0kgkf6RlIHt0hiYUmGdK7BKfRkAMU1JJRCpfxy3/imP2SHG03jcUaaMe3/r
SUqHRAYAKgP+G7JHYgCJ/vMUDOkR2zhWEfBXG0tXTH/T9uc2aDPcz2WKpyOkeadZkhRWravVRnAAtPHaf1n4awJIYQCpBGqgx1Rqsx0C2ItXLR
5d7pg0r0j+ID3EpIeddkjz4yvG/xWn23OnZ9zTCQC4Hxa5f2/7S2EgTwYAKyUId3nKeKhrs8mh92wRT5j6OvlZ4RYWzs8jhyeV5+dPzujzNIUO
eAHLnN9Mf0kEqQxwVWebpNsQ8Gy0h6siApD+wvRCUs+eVVbB011MLcNVIgMAT3h4v/JVAFBMIKz2fz4yadyXogh8z77labHPGu2V2tFlehUet7
5V53a3U5mbusUuCwDCEVPeWyrdnuOAZQ4S0ILeF9rIBWXIsL+Q2/PZZjdVocBliuLu5wCMf0Tj1rcmvPrbqSCD6wsDgzyy1HDEjvv3hL/SCq9I
oEhngGE4phlw1kIAH7JgXwG81O718ZW1rT/qptO4M5hbfDFHI+BD1v7+/ncgACgDXIDeEXHuiKQINkIQWJfcOzD+HK0bPO25mGMT5kaBmsfixH
N+vU+jvzs7ARgwgXhHUCZDoHbyBDST6/vBCqkNMn8WPuPL8Uj8jhUiWahfpswx49EJ0+mut1UAnI9gAG8CIIpxDWS0b5lw4AVw2sXTS6c+cYZH
sVMz4tuGMd3rIuGhCY5BnptOcuqy5AUH/b5UAsWtsftfnziP53YLncT8v1XKk8+Pl8fp4dyu+1kkOhHRyAQ/P4ZCkGcn44RMmo4RAfA+if46AL
mp7a3IxdZD+Og/6wqAszkxxSnO1yLL3OapsgjPw7iEI3yyrOxNnadpMithTQc76OM4ABvVWZZLU7dNM6i2rSmkMVqah/N9S4Chu1Lqz9EJAQLK
AgY/uU1VDhDp73yeCMKNuahvGUKViK2H8hSGeRqP3JqudElS2o9Ch0t8i8hnQenmkPBRucLwDx4jpSyQnk3RCE0EfYgKWILRsgi62cew5eIcvD
iKrJOYlfkAs/sQxtmsbVcL2vp7nUdhuAycECBYxFBq6pqv4kT0Az4fAJvzczvm8iRCAYMIR2sAEEMHJ/nxfNtcz9ldj2lIGlki7YyjSERgvC3D
jV9iyQ4VlbDjfCAA8WPNCEnn0+90ECIs8MPCHqzKYSR9fW2fCCg/mjIJA1mYqQcdzQiYptg/UiMA6AMAcJ8EgFZF5emk/4Q+3Ehf/GSiOM3Lqr
k9norl97dTFvERZWGoDjmXjnpkesA4vqmMVU/sk5SwDsCGdF93b6oyTxfiCxgI5KGEP1/vz1C+nxzdmKhpbDGhsHKaZ5oZ5NopTgwAfKQIwtet
0rm9XerT8VDkc7Capm3zojxUdXO9t48fHf5Oqqkw9cqN/sM89FlCwDTK/kaVABZk0CeJIB2A07MU67vuQVb7eHTdj2guxvZHueOLW1/1pqeX4w
MOpBHJaVyZohGqDPo0K8jlsSCejhz+zupvdRGTmMR8qLA1kOSntyIII3E0qamV4/CZACAEK4Ho9heIfx+JHzLib4vlBaGfDdc0lIbDGu78HAPh
uI/xhHUZVAz9e3f+uUhCLlsgYvtCyiEQ5q74+TA0EwR0jqhBetKqGhCAz4lFSCnhy+sR6Oc2i5yaOyEY2rYld1j/ztCfkxBPitggg/o8nrWweu
j4ZwDgikURdC7DG3iA1BwShasNqtqQZJs6OI90yHAcchZIDAG5Y6QrAfdT6C9q4YkF8v7VIv9MTE1frAOyEt/URRCcyFYZIcBMBhkGR1yi5CNd
MV0J8NL0sHgdAt2tLhMsZGaUtA1EfB+oKOUInGnisqviiJ4paWA2nkYFlMAHaAG1O4k1B7Qvof35kMV4CkgDUl/d9bZ+PoZh0NAxH8OjSuLRGz
bcdhEr4aAPVALyIY3YNFvzhzLncSUl/suxUTrxfTvxXcM4uSC8sWlDQ0uSjwYZdFJlkPsRWsDcIEb8m7zZBYLH7VzlCa01weJU2tAodgDSw/M+
GAJRO5kM90OS9dZoBKAEPo4FginGEkVZ3f7Rrr81Jy5yQj01Jpj5RupbSt0XWygQmmnvB/iO+wzwBD5ODXvqWdUxLUnuniV8146UPxbp+MThXO
EppyU3SH3XeqKVOFI0SNdv8ShFRD8nK2YVQizCHGfH86ZQPiV8fSyzlDo9WM5WhgD5jZJnS7+HMNMyKFZv7vKhMggYVKOeBEZXmh9ONMDcdXO5
Wt+TMGh7v12a+nQs82zqRBETMkbB84TcAXotlYNtg8OqJuJpsQ9VAtKoDugEHh7zTWmPNGtRLwpWojKlwuCsjIH6RvIDLX/gRHelqz9cjaGXiw
z6QA5ArtYqHIp51yXzmoiZ4BhIiCnkf0LwQDvfOpRXNBrCtZk1tSSDPo4DwGkdMgS8DmpeAt1jJRFs0bnBRsGz2nivHq6N7RM7hlsypcU+LRph
mJeinP8Sr2x6y84P/1TuwBBodvN9pWX4UwGwTmySjuCxkF6W+kIud3Xru+6z5AcBGO8xsTstB7Mh+rEIAKcgQaUnemXito2/Ue7Qe5TPt4HNZr
s7cDbWRnyIHlan9mmnIMk4YHjT6xE2/4+lvn6nMgLcZovtUfR7YvYE/nZI1LEPDoVqovCavH/Gz0Kuhfasf5QVkttZIMa2KPqUFvtkABB86gJU
k2OlvDW2+YTQX+FWTQvE+GCNRogAfFJSQBte7K4c/6I3FwWG0JoW2dxAfcdMEqSN2BFz2QSBoxmAZslL+h+VGQYUgauG3dXeI15kvpJBlyi/We
Y71qEBJiHEiyEtZWUtVCL6cSyAoGM0V9tMrbQHiO9uFDlrvKp6YySIfjYrgehTGzW2QaCmxHlXqm9PZbkbIwybRzUg25xBImWMta3HXwIAcOrC
hkZsbwPp3e3q9rn4oS/F0E0u8SVSOuY/CgAQAuuIMXlMxEoqBa2LHfSs0abG0HkIPUpNcyOEuU2fCIBjOHvE3TqQxpBHQS7aZeerAEAswBAwNQ
rkkT4z4rMAcMwjD39Centkx/npgB5kSWIwIWRwyE44MplBzqeslbGTnnSwqjFliOwxtT/sjkZ2BOI4ieCOyWsUfawdCtPfNoLy6R2/33OaMwN4
QgDs1eiSjwfAhIO7jsRbSG9hAV+0RZMIrNAq8ceLIBMjmLlh2/j6F+fxVEsohh2yMyalMiAHoF+BwMQNT62XJ7M9PSRBIABylK04vE8EwPk0Fn
AQsqOwgeroLRvEBYJCPH0HNCxlODKMLnM+cCHnx8R/I4cavAGiCHSXmByD8HsA2CCO1NzJG5/ErIhnh0zPEl9CfXzoxwMAuGiGbf/W2afGXPaC
ANaCEo9Yzch8qB26ygzOWu7k7yEgFBLo8wezEAsz7H8dANMOR88G0F6viJWSJl5DoPVanQIsjPD+hQDoYHxK8BZCAEehEpS46SPUfy39PwB/EA
FfKmgK5SxxHwfqYXToi8D+iniBQD2MuPDDLwAvskXlo2CXwULSJK3aD78i6FUOMYBAqB5If5fOPfhywK4OsVhYKYkhwSXuYl85jBF9EdhPDbhy
B+V0JJw4hq3wYAC+pNxPCnlKZSsO5kPh+qH24MMwv6R8KQLpcjCyegLXVwS9QA9oha3+PJK8TzwfcIS/9N/LI3bBstbQmw9nP3jgWaRfSu7MA5
5S0+odOQIXD2KALwA78oAkhvz51L8TH8QeiodJoi8Cr0AArKT0zgyB1BMO0/sC8AYemBFgefrK9b8MsC/9TTygQOD51CW+ev6XAV7JA0irZp3o
74YkR9mH0GGeXxq+yBiS6uvdqBv1QO5Cp0l+IdhRDplKun03GfXwCemnaX8J+AIWgBBAo0t8h04z/9JvBwAcS5vVtNBh6DD60v9d5qje5YOOQ+
5A5zl/174AGDt8nPPF+TLAOzSxUk8/S373HDrf/f8Gf8DU0uAEWAXgi8BrPDIQAqDD4Uu3l7EA2tRD+KXbW6UQ+nLA29wBHYG/1VOy8danJ4Ai
I+zBjLNkLOEUy0OilZ+f2/kwE2ybFbJmX+m3tgNwaD+2f/EVnttFMhPIv2cYuGiNmOahUfK3eb43fxl6mvzIjxJyFGxK/9VWmkQeeacfxUkKvY
GsBJP3eAGexygGvEmPBhl9ega58AsHhcIUzJB+GEfTCfHgSrBP7kIYXUc/xp4iWEYK4sBl5J8HeowXdANhknjApzCOHxO+LaDfhjzhQCF3Iqgb
8AMVyBt9RmIvjJK8rOrLraVnCN4vVR75z+/+8LB+sO+jyYtLt3JSQH28igPW+7ZOXUr+8Chdobsf4+wsnWjbPy7HZn06e3err+I5if3jegjGp4
gq6Tz0rj2nSJBCjpueW/Fz3f2UIPKxm/xtl6Js2ke/rPacjxR1s7P0YN3tmKTywwq3WMXuM1zgHns+Bd225lHpa28R3kcLoHLkeCd+hUF929AP
8oc33YUKfJVB05lu0QyAA540f80b+4bi1+tOZSvd3QA+6fQDfepjsJ3+l2HbcWF9v+Etvf6ZE77rVwCo2ffbbgN+oQfuNp8YoALunr3Qrz7C0I
MP38sv9d2jfUzMRA9gP22FgNUI3JtTdRzXga3j+M9h+mH8W1XfenraYH2q6PuOyy/5W46n5kHPZWuaM19NO+9zcoXxlZq9fn2wI9zY22qy6Hvb
pj6NF5jW8civxVZVnerr+GX3y3yFc3OfiNbdGrbIy5cHJUPCbKKKEot8jv/63NDHEV6lv2kuLTvXb/6m5nKfHqC/L6/SjxMRe21Oh5ycShSQCJ
Pn47SklKLHmpWbpFBK3tvgdfsrKDJ/5V1ecYo9ibuiZh4WKX3WS85V5MmcmB6xu66xgjyUvgnhmjzuPZdvzk3JmT4Pj9A/pQ0B8huQXxBiP8pA
etWNm7P8CAhXhKBtIb8xKG514rsIptSFQXDdwAToOr6zErTVbOWLwxN0y3ruTxVfhWwwVoxZwCYcYHmbhwuh2cpVPpX1w9ldRkvzV/37+GQFib
aRv1xczVz2L8PFhx0IeeF2qF2DHaqbt3xXUBH1wKsAhOTkLeRs8UPWJtkKKIpG9GF8/JMjDcJA1i9zzF4eAi4xvlgtTyC8GhM9i1z658Nbvney
jZ2QvAoMpdacifSutUIjBL592pAjag1hgg6vWUPkzNrjaz2ikcdCyH1EP51UpqESppDPPu78oRvlzpE+InAxN9U8R3hPuBj4frPHz18uiep4rH
kFpFAyIX8JYsuKIpffyTw2XX8TE3hI8GvYxaPhRm8p4IPWR/fGdRZHjL/q8g9HtjVeg3hVy7hwHCxPLHw/UxPk2WLHIWooIhT0wuUIP3emtr+M
wh79K7oWPwwLUtxbJjQvDxCTA3XKQ1WfqYKuD8miKxJS+3Jd2WeEUehFVo7+iOkeiGxvOVFS+IJx1vr0pcuN3q0wNiZjNBOt94R6hGuGKJVlsW
jsL95/o34bqUTPHJcyAqG2+IZo5kJxyPGRsoQvjJZo3Xm314IJylgOvN3+Uky7PiE8UNqF0JXeHUPCthK+mS3m+Ynpvk6mF4GtniSCAsBF+DS9
QLjmAlQEgAgG4KzebkEf33tQMiJpBzAA6N0pAJA91KkAKN/f0wdADhadGtHNPnDYyB10dlNovKnO2wQAsgMwQAD0TAdRI9cKwMQBa17YdgDG9+
VU+JMbuiOmjFQAnO0ATA7T8gALANCE8Ikr6aaxaLTtADg/AGBoGPcijvULAXCeBQA9C0CtAOCYARjfuAipzqaHqaXgbdAByTYdoAJAdcci7VYB
6HcCIJ0AqJygm971xwAMWwEgCDCtSdgmtwWC2hcDcEUOCIDzEwD65wDIZAAkDoiNAMiP8HDB72cPgG032xInw0lIM9ReAPxABM203gjAuhJW7u
LnAMA6wNkNgOFA7sF92GUQB2B85/VFACw8fFsDAG3RATsBsCjh+icApBsAuLuT6o7XASDE6Nf8gOfNUCkMtAWAfm8OOK0CsJkDmicBYNcoaETK
DoCvkMeIpv2KJ02AskfwtgKw+kTDUD+rAzgAjgkABwLg8QMRdCrK8njVt148b02jH8A84bTMpVVJO48zkXjFu5IbzkOQA/pRFm4GwG/mJQ46vD
U8Zn/JHefHADg/AaDdCgD7wuShystw9NHOFgBqTl2k52k06SJfsYG/UOOAyRVEdgBiLUi1LCyHugyOWL0XAN5PAGBmIss9zOzK6WEzg8rJVRPi
+YgGkQX6tx4AwMVRIrkGAHoum54CQCanElXf4Alv1gE/BCAFAGAyXfgs3fieFQBERRQJVSkv414OKIAcgLZxAJdxT3LAWQMAvQIA9DMRpAMQL5
6tzAG9UVhMH+iHq2KoIvcm7uDS2QwAggBgqnMVALQCgF0EOVYR9A4A0LThJeWHJyRMK6Ops2NMQ90RD69LB09ckAGAjTqAUnAbAKx6EAYA0XJm
AABeAmcCIDR5wggMR/8BAEQKF/KbEM25H9dSMr0ibGJAh2rMf0FgeycIwIU82CoA490+2rZlgGsAhG17bwvVDL06dg6oqW+hA7AwVbUPB0RTDm
YhnEcAONJgkC0lQIpmJgyYxehJ08ZZKClIVAD6231at/thyYV3Jkd6AwAZfWakkhPPT3tUAWin4sksu6luHecAEIAj/VCa5fl1HwCqNE3Li+q1
I8r3a4nhqOkkYSMGvidRfymtjthpBQBCgesWAHojABETq2glJCh4FTYADKcc2qyg+jlPmGbh6Fse69U2QXpbhE0uJXeYhZQymmFzGMIOALnj6/
K9P+QAGwBy6VqyJoLASsk/BqBX3sIk0HmtMoKkWTsqbMgbw25QAt80S5paAaggHdB3UizjuoMIeoIDJBGkOWKv5oCWEW78qjUVwGxHUkbWsNKm
myqAEM13p9YrggAMpfj3zQDcVQB6POufnwKAtgDQ7whAwSwzStjrWv0NS10+aOWAcxLpT14b/ylpHYBdB0AAxJUoyy4/BeBnHOCoIuitHEBq9R
CvDqPpSevKF2GTSjuCJTZxP1UtPAlAstSojFLq/McA9D/hgODvADDcfO6d9KKtbPKdyFbhwl7jSOZd/4QDMtHI7h7v5QBJCb9dBzDJg3hkYMUO
baZ4m1TcNMuuapjZCMNK32QFZRKgw/8KAF4PSWvjh4MFACrhp5B0rsfQpsdNJ6sWlngGACTXfC0Yt0EE0TKzCDJC+xcBgDYCcL9cL5eb3CUUTG
nWq40DInLz7MpBp+cSSbSOvEMD4CG2UqQGEYTQbS8Aojku+FYOgPMNCRwNRf6hV0U4Lb2yp+V7rqRkT4UFsdFZIOazwbjUcWldxi4iKGLGrBKM
a2n6jiTk8pslFqQC0B/HD+RFkRdSKOKghyJMhV9QNJS5rAJXICbC+7kMCRBAREv3LJt4VDxp1vTCE46BCsAF7sGVARh/c/lzACIBgG3BuFUOwI
aEDDIDcLECwEiMpJAXoSurDzMboskibGLFk0Za44T06I3Bp1MAAAXGfgDclmGH5yc4gNCLf7K2ArAIDzHVwtMvQD5ADuWnjMSkLgJZ8jGNJvlo
DkXrpvgJAAph/gyAHuAAS22ozRGLLJVxEiVmwga9FnwGATgKSiBnN26sUWfswZs4pBho60mSBQZAaxWCAQj6VwLgbALA2QqAmjxlxZCs0lSWLS
YAzmooP5KSikCLXjGXsgNZYLkj5wccwLXQy3UAMgEQPAUAUvciIQXZaFKShNc6AQDI0eBsDQBycyxaLdekkTO/hWakJM0iLRt7xUt/EZvQ4BoA
0CPUdgCcn3DADwFQM2JI24wPMtIARXfdQpQA4Fs2vA6qrk4sBdLxwKuG3Jsxrj3v91UfNJ5db0WRH9QvXOUA9AMADClJGIDYDIAj14SMn65rxZ
s5OGBGrDg28idnKygx2KDZ5CbHa4HaWuOATQA4gH5/hwhSAUBPAYBuKw5b5GypDaWdUdTQ77Fj1sHFZgCcnwKgBSR2BADtC8BSrmbMti21MNia
leMthaT81pCUZMIu3xMABxRB9CZeJIJ+CEBkqYow5lXl20erHICnu704bwJA84SX6iMIgOtmAJDZEdukhNG22tCpjliszNTXFW0BgM0HYNHQ8i
8BkIn27h8BsC6CHCMHdDYAEAyAe7cQI3Q2ANAPNxdxkTx9AtYBuSHCux8Ac2puJwDiJzzh8xMALJX0amkCdPP2Jr2R/nQ8BS2LuDjvASBSdQDt
JXRdNSDR/0AEIUEHgJ3yRk/4RwAgMiIFJkW2RBWwmfxsvgrv+UkctGYF4a0A9GvGGS3E6Cc6j1/tHZZcQz8Iv0CCXOoBK2iZA4a5CawC0PcyBy
wZOgpASu/bnwEQu7AWAGY/vRc5YJQdtWrX0LlBYmAZzyPXtIRwwkM4JNRwMY+SzKY40WpvULNZBPViSoeyRKwEqXgFkhS5ZSQrpiwgIIJiUAQZ
ZkUIfcLECbmrneLzpgRiQX7OQy+xFknvji67c4wtHDANDOShUZMGIL9PpkkuHslOWFYZ8+wAuHhOhAb1UDZ/1YEV1XIiLZfIi5A9Rsy6oegX+H
Mol0WAo/GiZJEPeLMhRXtJxLtIBbe+WB4i4LlW4mbOveix8DxLxTEu5k+VHOlyin7hw3WRqG2d+jwmhju6bd04zfLicDzV5+Zyvd1u18u5yqe5
X3RciC0UzSNAzWunBZEUUbZ1huNFMRHFVQ1Gg9qF/Zwz0zZnmpHafsMjq1ZoHgfkR1l5rA5FEi50TTqo7UtsGGK3RQvPrc0B6D5VfyJhXhGffT
VNLzNdRLmc/OM09YrKktaT3oN4gFeZksQ11jRdCU1xYD6F6r4UCnDyTLfqlMV0zzwrhaawICl3LeayBLSM3KINB+k0PctZpp0heqFLME/WAiYx
DXPNrD62aXnQhGTTlVlpGtoV68DbNDMZfJueEFDgooGtWvrFRHBt2BeX4l0IPFUxJYrUX410a1kpvvKJmueaCKyPALi1uIscZdAdYlVq/dAVyx
1Kf3PwhdeBmCY1sxfjhqrwZqUyOqQlEe4m5lSmHILhbe0tEbPmzlpZQKq1jxOOHXpiqrR6a3necxvqoD1zMD7qTVN06DjrWiKD7poQQtljeOhR
yqzjBs8tc0We53/g2TiozZUOKCyufGbq6s4+kve1xzSKDMPCYjacLD1ch7ZK59i/OLQsIfOex/8Vl/4xvYWsWOhYGH/Bkwfkg+lh/EVTxOQV/k
3psaUS0+voHM08mi81XmD8HmIk0pu9HxPx/rKaUeycj3c631R6pMNiG2fJdTTjG6bcBY6yI7OJLoWQ+YiSw5VufzaVta0SeYJlQOg6TFuhO5OR
oVEY+J7nTuP6vCDKT2xy6Pg9+fq2di/DtoG1m1YPvtRuH81794jSBu6ImvwIvtne9InWn2tfweFi4P2SSTP4xr+yu56KhMymGzfTaR72Wkc38R
vJ1Nz7aAGNltCdD8+lI2G3zc51z1phWW+qPOMuR89vvp9eEUY7K5Omyd5PvXoYZH+ll8cBTw9G5ngiKgR6PRzcjLvRraUPz9fqlkcQpkwvc1Nz
9c4G4UGmH6bft6NcQnSsa6/VYNKvHQWkW/Xg+OXlsboT3mp4JU23aX/eu/W3aP57eyS7MDpr7dtXLdzVX3mEIqi0itL+lk03qz1zd46CY6t/Ih
fkb3jSi1RvRVjqMbf2wBS6mzbqTHP6Y5MwZRxWrbZHZzweTf7UEPsgPZxq+6rSAPlJafjtiayqwMiNiop9FZ0IXcaTfvezSrjEMQ0cF+fiRatM
nBCZiDd0rjJhXHGQVeKljyl91PHC8repw5jJV9J3sGnVp4INssPFSfhcVUSCQRIWjTRhf3hcCkHZu3j0EE7N9d4+Ht2Ez+M+Cq3Ycz5noV99FT
dMyup8aZoRG3ZABTAg1vV8n53ugAMP/b3HROhJUqC/gNQfXg4h809/60n+9YU+jNm/67u+67u+67u+67u+67u+67u+67t+2foP4su1EQtEgR8A
AAAASUVORK5CYII=
]=]

local ICON_ENCODED = [=[
iVBORw0KGgoAAAANSUhEUgAAAHgAAABjCAMAAABnqzS4AAADAFBMVEX///////////////////////////////////////////////////////
//////////////////////////////////////////////////////////////////////////////////////////////////////////////
//////////////////////////////////////////////////////////////////////////////////////////////////////////////
//////////////////////////////////////////////////////////////////////////////////////////////////////////////
//////////////////////////////////////////////////////////////////////////////////////////////////////////////
//////////////////////////////////////////////////////////////////////////////////////////////////////////////
//////////////////////////////////////////////////////////////////////////////////////////////////////////////
//////////////////////////////////////////////////////////////////////////////////////////////////////////////
//////////////////////////////////////////////////////////////////////////////////////////////////////////////
////////////////////////////////////////////////////////////////////////////////////////+/LkhhAAAAIHRSTlMACBAZ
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
]=]

-- Services.
local userInputService = game:GetService("UserInputService")
local coreGui = game:GetService("CoreGui")
local httpService = game:GetService("HttpService")
local tweenService = game:GetService("TweenService")

---Create an instance and apply properties.
---@param className string
---@param properties table
---@param parent Instance
---@return Instance
---Create an instance, falling back to a plain Frame when the executor or the
---client does not know the class (CanvasGroup is the usual casualty), and never
---letting a single unsupported property bring the whole window down.
local function create(className, properties, parent)
	local success, instance = pcall(Instance.new, className)

	if not success or not instance then
		instance = Instance.new("Frame")
	end

	for property, value in pairs(properties) do
		if not pcall(function()
			instance[property] = value
		end) then
			warn("[Zenith] " .. className .. "." .. tostring(property) .. " is not supported here.")
		end
	end

	instance.Parent = parent
	return instance
end

---Add rounded corners.
local function addCorner(parent, radius)
	return create("UICorner", { CornerRadius = UDim.new(0, radius) }, parent)
end

---Add a border stroke.
local function addStroke(parent, color, thickness)
	return create("UIStroke", {
		Color = color,
		Thickness = thickness or 1,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, parent)
end

---Add the same padding on every side.
local function addPadding(parent, amount)
	return create("UIPadding", {
		PaddingTop = UDim.new(0, amount),
		PaddingBottom = UDim.new(0, amount),
		PaddingLeft = UDim.new(0, amount),
		PaddingRight = UDim.new(0, amount),
	}, parent)
end

---Create a text label with the shared style.
local function createLabel(parent, properties)
	local merged = {
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Font = FONT,
		TextSize = 13,
		TextColor3 = TEXT_COLOR,
		TextXAlignment = Enum.TextXAlignment.Left,
	}

	for property, value in pairs(properties) do
		merged[property] = value
	end

	return create("TextLabel", merged, parent)
end

---Create an image label, skipped when the asset failed to load.
local function createImage(parent, asset, properties)
	if not asset then
		return nil
	end

	properties.Image = asset
	properties.BackgroundTransparency = 1
	properties.BorderSizePixel = 0
	return create("ImageLabel", properties, parent)
end

---Check if a screen point is inside a gui object.
local function isInside(guiObject, point)
	local position, size = guiObject.AbsolutePosition, guiObject.AbsoluteSize
	return point.X >= position.X and point.X <= position.X + size.X and point.Y >= position.Y and point.Y <= position.Y + size.Y
end

---Play a short tween.
---@param object Instance
---@param duration number
---@param properties table
---@param style Enum.EasingStyle?
---@return Tween
local function tween(object, duration, properties, style)
	local playing = tweenService:Create(object, TweenInfo.new(duration, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), properties)
	playing:Play()
	return playing
end

---Write an embedded png to the workspace folder and return its asset id.
---@param fileName string
---@param encoded string
---@return string?
local function decodeBase64(encoded)
	local clean = encoded:gsub("%s", "")
	local decoders = {
		function() return base64decode(clean) end,
		function() return crypt and crypt.base64decode(clean) end,
		function() return crypt.base64.decode(clean) end,
	}

	for _, decode in ipairs(decoders) do
		local ok, data = pcall(decode)

		if ok and type(data) == "string" and #data > 0 then
			return data
		end
	end

	return nil
end

local function loadAsset(fileName, encoded)
	local ok, asset = pcall(function()
		local data = decodeBase64(encoded)

		if not data or not writefile then
			return nil
		end

		writefile(fileName, data)
		return getcustomasset(fileName)
	end)

	return ok and asset or nil
end

---Create a holder that scales a fixed-pixel design.
---@param gui ScreenGui
---@param width number
---@param height number
---@return table
local function createHolder(gui, width, height)
	local holder = create("Frame", { Size = UDim2.fromOffset(width, height), BackgroundTransparency = 1 }, gui)

	local body = create("CanvasGroup", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(width, height),
		BackgroundColor3 = WINDOW_COLOR,
		BorderSizePixel = 0,
	}, holder)

	local uiScale = create("UIScale", {}, body)
	local object = { holder = holder, body = body, uiScale = uiScale, width = width, height = height, scale = 1, open = true }

	---Apply a scale to the body and resize the holder to match.
	function object.setScale(scale)
		object.scale = scale
		uiScale.Scale = scale
		holder.Size = UDim2.fromOffset(object.width * scale, object.height * scale)
	end

	---Change the design size of the body.
	function object.setSize(newWidth, newHeight)
		object.width, object.height = newWidth, newHeight
		body.Size = UDim2.fromOffset(newWidth, newHeight)
		holder.Size = UDim2.fromOffset(newWidth * object.scale, newHeight * object.scale)
	end

	---Fade and pop the holder in or out.
	function object.setOpen(open)
		object.open = open

		if open then
			holder.Visible = true
			body.GroupTransparency = 1
			uiScale.Scale = object.scale * 0.94
			tween(body, 0.2, { GroupTransparency = 0 })
			tween(uiScale, 0.22, { Scale = object.scale }, Enum.EasingStyle.Back)
			return
		end

		tween(uiScale, 0.15, { Scale = object.scale * 0.94 })

		tween(body, 0.15, { GroupTransparency = 1 }).Completed:Connect(function()
			if not object.open then
				holder.Visible = false
			end
		end)
	end

	return object
end

-- Vertical space every kind of row takes in the flow, in pixels.
local ROW_HEIGHT = {
	toggle = 23,
	slider = 32,
	dropdown = 42,
	input = 40,
	button = 23,
	info = 17,
	group = 21,
}

---Split panels into contiguous columns of roughly equal height.
---Returns a list of { first, last } ranges, one per column.
---@param heights number[]
---@param count number
---@return table
local function splitColumns(heights, count)
	local total = 0

	for _, height in ipairs(heights) do
		total = total + height
	end

	local target = total / count
	local ranges = {}
	local first = 1
	local used = 0

	for index, height in ipairs(heights) do
		used = used + height

		local remaining = #heights - index

		-- Close the column when it is at least at its share, or when the panels
		-- left are only enough to fill the columns that still need one.
		if used >= target or remaining <= (count - #ranges - 1) then
			table.insert(ranges, { first = first, last = index })
			first = index + 1
			used = 0
		end
	end

	if first <= #heights then
		if #ranges > 0 and #ranges == count then
			local lastRange = ranges[#ranges]
			lastRange.last = #heights
		else
			table.insert(ranges, { first = first, last = #heights })
		end
	end

	return ranges
end

---A fresh list of zeros, one per column.
---@param count number
---@return table
local function zeroes(count)
	local list = {}

	for index = 1, count do
		list[index] = 0
	end

	return list
end

---Lay blocks one under the other and return the height they used.
local function measureRows(blocks, top, bottom)
	local cursor = top or 0

	for _, block in ipairs(blocks) do
		local height = 0

		if not block.hidden then
			-- A group measures itself; a plain row knows its own height.
			if block.measure then
				height = block.measure()
			elseif type(block.height) == "function" then
				height = block.height()
			else
				height = block.height or 0
			end
		end

		block.frame.Visible = not block.hidden

		block.frame.Position = UDim2.fromOffset(block.frame.Position.X.Offset, cursor)

		if block.after then
			block.after(cursor, height)
		end

		cursor = cursor + height
	end

	return cursor + (bottom or 0)
end

---Create a checkbox row.
local function createToggle(group, data, boxSize)
	local row = create("TextButton", {
		Position = UDim2.fromOffset(0, 0),
		Size = UDim2.new(1, 0, 0, 18),
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
	}, group)

	local center = UDim2.fromOffset(10.5, 8.5)
	local glows = {}

	-- Soft white glow behind the box that pulses when it turns on.
	for _, glow in ipairs({
		{ extra = 8, rest = 0.92, peak = 0.7, radius = 5 },
		{ extra = 4, rest = 0.8, peak = 0.45, radius = 4 },
	}) do
		glow.frame = create("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = center,
			Size = UDim2.fromOffset(boxSize + glow.extra, boxSize + glow.extra),
			BackgroundColor3 = WHITE,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
		}, row)

		addCorner(glow.frame, glow.radius)
		table.insert(glows, glow)
	end

	local box = create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = center,
		Size = UDim2.fromOffset(boxSize, boxSize),
		BorderSizePixel = 0,
	}, row)

	addCorner(box, 3)
	local stroke = addStroke(box, BORDER_COLOR, 1)
	create("UIGradient", { Rotation = 90, Color = ColorSequence.new(WHITE, Color3.fromRGB(190, 190, 190)) }, box)

	createLabel(row, { Position = UDim2.fromOffset(21, 0), Size = UDim2.new(1, -60, 1, 0), Text = data.name })

	if data.key then
		createLabel(row, {
			Size = UDim2.new(1, -6, 1, 0),
			Text = "[ " .. data.key .. " ]",
			Font = FONT_LIGHT,
			TextSize = 12,
			TextColor3 = DIM_COLOR,
			TextXAlignment = Enum.TextXAlignment.Right,
		})
	end

	local toggle = { value = data.value }
	local hovered = false

	local function getStrokeColor()
		if toggle.value then
			return Color3.fromRGB(150, 150, 150)
		end

		return hovered and Color3.fromRGB(120, 120, 124) or BORDER_COLOR
	end

	local function render(animate)
		local boxColor = toggle.value and Color3.fromRGB(205, 205, 205) or Color3.fromRGB(24, 24, 24)

		if not animate then
			box.BackgroundColor3 = boxColor
			stroke.Color = getStrokeColor()

			for _, glow in ipairs(glows) do
				glow.frame.BackgroundTransparency = toggle.value and glow.rest or 1
			end

			return
		end

		tween(box, 0.15, { BackgroundColor3 = boxColor })
		tween(stroke, 0.15, { Color = getStrokeColor() })

		if not toggle.value then
			for _, glow in ipairs(glows) do
				tween(glow.frame, 0.2, { BackgroundTransparency = 1 })
			end

			return
		end

		-- Grow a little and flash brighter, then settle back.
		tween(box, 0.1, { Size = UDim2.fromOffset(boxSize + 3, boxSize + 3) }).Completed:Connect(function()
			tween(box, 0.18, { Size = UDim2.fromOffset(boxSize, boxSize) }, Enum.EasingStyle.Back)
		end)

		for _, glow in ipairs(glows) do
			glow.frame.BackgroundTransparency = glow.peak
			tween(glow.frame, 0.5, { BackgroundTransparency = glow.rest })
		end
	end

	---Set the toggle state and sync the keybind panel.
	function toggle.set(value)
		toggle.value = value == true
		ZenithHub.values[data.name] = toggle.value
		render(true)

		if data.key then
			ZenithHub.setPanelEntry(data.key, toggle.value)
		end
	end

	row.MouseButton1Click:Connect(function()
		toggle.set(not toggle.value)
	end)

	row.MouseEnter:Connect(function()
		hovered = true
		tween(stroke, 0.1, { Color = getStrokeColor() })
	end)

	row.MouseLeave:Connect(function()
		hovered = false
		tween(stroke, 0.1, { Color = getStrokeColor() })
	end)

	if data.key then
		ZenithHub.windowKeys[data.key] = true
		ZenithHub.addKeyAction(data.key, function()
			toggle.set(not toggle.value)
		end)
	end

	render(false)

	-- The feature code reads ZenithHub.values[name], so every change lands there.
	ZenithHub.values[data.name] = toggle.value
	ZenithHub.defaults[data.name] = toggle.value
	ZenithHub.setters[data.name] = toggle.set
	ZenithHub.controls[data.name] = toggle
	toggle.frame = row
	toggle.height = ROW_HEIGHT.toggle
	table.insert(ZenithHub.searchable, { name = data.name, frame = row, block = toggle })
	return toggle
end

---Create a slider row.
local function createSlider(group, data)
	local holder = create("Frame", {
		Position = UDim2.fromOffset(0, 0),
		Size = UDim2.new(1, 0, 0, 30),
		BackgroundTransparency = 1,
	}, group)

	local text = data.name

	if data.suffix then
		text = text .. ' <font color="rgb(165,165,165)">' .. data.suffix .. "</font>"
	end

	createLabel(holder, { Position = UDim2.fromOffset(6, 0), Size = UDim2.new(1, -50, 0, 18), Text = text, RichText = true })

	local valueLabel = createLabel(holder, {
		Size = UDim2.new(1, -6, 0, 18),
		Font = FONT_LIGHT,
		TextSize = 12,
		TextColor3 = MUTED_COLOR,
		TextXAlignment = Enum.TextXAlignment.Right,
	})

	local track = create("Frame", {
		Position = UDim2.fromOffset(6, 17),
		Size = UDim2.new(1, -12, 0, 12),
		BackgroundColor3 = TRACK_COLOR,
		BorderSizePixel = 0,
	}, holder)

	addCorner(track, 4)
	local trackStroke = addStroke(track, Color3.fromRGB(34, 34, 36), 1)
	addPadding(track, 1)

	local fill = create("Frame", {
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = FILL_COLOR,
		BorderSizePixel = 0,
	}, track)

	addCorner(fill, 3)
	create("UIGradient", { Rotation = 90, Color = ColorSequence.new(WHITE, Color3.fromRGB(160, 160, 160)) }, fill)

	local slider = { value = data.value }

	local lowest = data.min or 0
	local highest = data.max or 100
	local decimals = data.decimals or 0
	local scale = 10 ^ decimals

	---Format a number the way the feature sliders expect it.
	local function format(value)
		if decimals == 0 then
			return tostring(math.floor(value + 0.5))
		end

		return string.format("%." .. decimals .. "f", value)
	end

	---Set the slider value.
	function slider.set(value, instant)
		value = tonumber(value) or lowest
		value = math.clamp(math.floor(value * scale + 0.5) / scale, lowest, highest)
		slider.value = value
		ZenithHub.values[data.name] = value
		valueLabel.Text = format(value)

		local alpha = highest > lowest and (value - lowest) / (highest - lowest) or 0
		local size = UDim2.fromScale(alpha, 1)

		if instant then
			fill.Size = size
		else
			tween(fill, 0.08, { Size = size })
		end
	end

	---Brighten the fill while it is being dragged.
	function slider.grab(active)
		tween(fill, 0.12, { BackgroundColor3 = active and Color3.fromRGB(235, 235, 235) or FILL_COLOR })
	end

	---Update the value from a screen position.
	function slider.update(point)
		local alpha = math.clamp((point.X - track.AbsolutePosition.X) / track.AbsoluteSize.X, 0, 1)
		slider.set(lowest + alpha * (highest - lowest))
	end

	holder.InputBegan:Connect(function(input)
		if input.UserInputType ~= Enum.UserInputType.MouseButton1 then
			return
		end

		ZenithHub.activeSlider = slider
		slider.grab(true)
		slider.update(userInputService:GetMouseLocation())
	end)

	holder.MouseEnter:Connect(function()
		tween(trackStroke, 0.12, { Color = Color3.fromRGB(70, 70, 74) })
	end)

	holder.MouseLeave:Connect(function()
		tween(trackStroke, 0.12, { Color = Color3.fromRGB(34, 34, 36) })
	end)

	slider.set(data.value, true)
	ZenithHub.defaults[data.name] = slider.value
	ZenithHub.setters[data.name] = slider.set
	ZenithHub.controls[data.name] = slider
	slider.frame = holder
	slider.height = ROW_HEIGHT.slider
	table.insert(ZenithHub.searchable, { name = data.name, frame = holder, block = slider })
	return slider
end

---Create a dropdown row.
local function createDropdown(group, data)
	local holder = create("Frame", {
		Position = UDim2.fromOffset(0, 0),
		Size = UDim2.new(1, 0, 0, 38),
		BackgroundTransparency = 1,
	}, group)

	createLabel(holder, { Position = UDim2.fromOffset(6, 0), Size = UDim2.new(1, -12, 0, 18), Text = data.name })

	local box = create("TextButton", {
		Position = UDim2.fromOffset(6, 17),
		Size = UDim2.new(1, -12, 0, 21),
		BackgroundColor3 = CONTROL_COLOR,
		BorderSizePixel = 0,
		Text = data.value,
		TextColor3 = data.dim and Color3.fromRGB(200, 200, 200) or TEXT_COLOR,
		Font = FONT,
		TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Left,
		AutoButtonColor = false,
	}, holder)

	addCorner(box, 4)
	local boxStroke = addStroke(box, BORDER_COLOR, 1)
	create("UIPadding", { PaddingLeft = UDim.new(0, 6) }, box)

	local list = create("Frame", {
		Position = UDim2.fromOffset(6, 40),
		Size = UDim2.new(1, -12, 0, 0),
		BackgroundColor3 = CONTROL_COLOR,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		Visible = false,
	}, holder)

	addCorner(list, 4)
	addStroke(list, Color3.fromRGB(56, 56, 58), 1)

	local dropdown = { value = data.value, box = box, list = list, buttons = {}, isOpen = false, height = 0 }
	local hovering = {}

	-- Track the mouse with gui events so outside clicks do not depend on screen coordinates.
	local function track(object)
		object.MouseEnter:Connect(function()
			hovering[object] = true
		end)

		object.MouseLeave:Connect(function()
			hovering[object] = nil
		end)
	end

	---Check if the mouse is over the box or the list.
	function dropdown.isHovered()
		return next(hovering) ~= nil
	end

	track(box)
	track(list)

	local function render()
		box.Text = dropdown.value

		for option, button in pairs(dropdown.buttons) do
			button.TextColor3 = option == dropdown.value and WHITE or SOFT_COLOR
		end
	end

	---Close the option list.
	function dropdown.close()
		if not dropdown.isOpen then
			return
		end

		dropdown.isOpen = false

		for object in pairs(hovering) do
			if object ~= box then
				hovering[object] = nil
			end
		end

		if ZenithHub.openDropdown == dropdown then
			ZenithHub.openDropdown = nil
		end

		tween(list, 0.1, { Size = UDim2.new(1, -12, 0, 0) }).Completed:Connect(function()
			if not dropdown.isOpen then
				list.Visible = false
				holder.ZIndex = 1
			end
		end)
	end

	---Open the option list.
	function dropdown.open()
		if ZenithHub.openDropdown then
			ZenithHub.openDropdown.close()
		end

		dropdown.isOpen = true
		ZenithHub.openDropdown = dropdown
		holder.ZIndex = 10
		list.Size = UDim2.new(1, -12, 0, 0)
		list.Visible = true
		tween(list, 0.14, { Size = UDim2.new(1, -12, 0, dropdown.height) })
	end

	---Set the selected value.
	function dropdown.set(value)
		dropdown.value = tostring(value)
		ZenithHub.values[data.name] = dropdown.value
		render()
	end

	---Replace the options of the list.
	function dropdown.setOptions(options)
		for _, button in pairs(dropdown.buttons) do
			hovering[button] = nil
			button:Destroy()
		end

		dropdown.buttons = {}
		dropdown.height = #options * 18 + 4

		if dropdown.isOpen then
			list.Size = UDim2.new(1, -12, 0, dropdown.height)
		end

		for index, option in ipairs(options) do
			local button = create("TextButton", {
				Position = UDim2.fromOffset(0, 2 + (index - 1) * 18),
				Size = UDim2.new(1, 0, 0, 18),
				BackgroundTransparency = 1,
				Text = option,
				Font = FONT,
				TextSize = 12,
				TextXAlignment = Enum.TextXAlignment.Left,
				AutoButtonColor = false,
			}, list)

			create("UIPadding", { PaddingLeft = UDim.new(0, 6) }, button)
			dropdown.buttons[option] = button
			track(button)

			button.MouseEnter:Connect(function()
				tween(button, 0.1, { TextColor3 = WHITE })
			end)

			button.MouseLeave:Connect(function()
				tween(button, 0.1, { TextColor3 = option == dropdown.value and WHITE or SOFT_COLOR })
			end)

			button.MouseButton1Click:Connect(function()
				dropdown.set(option)
				dropdown.close()
			end)
		end

		render()
	end

	box.MouseButton1Click:Connect(function()
		if dropdown.isOpen then
			dropdown.close()
		else
			dropdown.open()
		end
	end)

	box.MouseEnter:Connect(function()
		tween(box, 0.12, { BackgroundColor3 = Color3.fromRGB(38, 38, 41) })
		tween(boxStroke, 0.12, { Color = Color3.fromRGB(70, 70, 74) })
	end)

	box.MouseLeave:Connect(function()
		tween(box, 0.12, { BackgroundColor3 = CONTROL_COLOR })
		tween(boxStroke, 0.12, { Color = BORDER_COLOR })
	end)

	dropdown.setOptions(data.options)
	dropdown.set(data.value)

	if not data.noSave then
		ZenithHub.defaults[data.name] = dropdown.value
		ZenithHub.setters[data.name] = dropdown.set
		ZenithHub.controls[data.name] = dropdown
	end

	if data.id then
		ZenithHub.configUi[data.id] = dropdown
	end

	dropdown.frame = holder
	dropdown.height = ROW_HEIGHT.dropdown
	table.insert(ZenithHub.searchable, { name = data.name, frame = holder, block = dropdown })
	return dropdown
end

---Create a text input row.
local function createInput(group, data)
	local holder = create("Frame", {
		Position = UDim2.fromOffset(0, 0),
		Size = UDim2.new(1, 0, 0, 38),
		BackgroundTransparency = 1,
	}, group)

	createLabel(holder, { Position = UDim2.fromOffset(6, 0), Size = UDim2.new(1, -12, 0, 18), Text = data.name })

	local box = create("TextBox", {
		Position = UDim2.fromOffset(6, 17),
		Size = UDim2.new(1, -12, 0, 21),
		BackgroundColor3 = CONTROL_COLOR,
		BorderSizePixel = 0,
		Text = "",
		PlaceholderText = data.placeholder,
		PlaceholderColor3 = Color3.fromRGB(120, 120, 120),
		TextColor3 = TEXT_COLOR,
		Font = FONT,
		TextSize = 12,
		ClearTextOnFocus = false,
	}, holder)

	addCorner(box, 4)
	local stroke = addStroke(box, BORDER_COLOR, 1)

	box.Focused:Connect(function()
		tween(stroke, 0.12, { Color = Color3.fromRGB(110, 110, 115) })
	end)

	box.FocusLost:Connect(function()
		tween(stroke, 0.12, { Color = BORDER_COLOR })
	end)

	ZenithHub.configUi[data.id] = box

	local row = { frame = holder, height = ROW_HEIGHT.input }

	if data.name then
		table.insert(ZenithHub.searchable, { name = data.name, frame = holder, block = row })
	end

	return box, row
end

---Create a button that runs a named action.
local function createButton(group, data)
	local button = create("TextButton", {
		Position = UDim2.fromOffset(5, 0),
		Size = UDim2.new(1, -10, 0, 21),
		BackgroundColor3 = CONTROL_COLOR,
		BorderSizePixel = 0,
		Text = data.text,
		TextColor3 = TEXT_COLOR,
		Font = FONT,
		TextSize = 13,
		AutoButtonColor = false,
	}, group)

	addCorner(button, 4)
	local stroke = addStroke(button, BORDER_COLOR, 1)
	local hovered = false

	button.MouseEnter:Connect(function()
		hovered = true
		tween(button, 0.12, { BackgroundColor3 = Color3.fromRGB(40, 40, 43) })
		tween(stroke, 0.12, { Color = Color3.fromRGB(80, 80, 84) })
	end)

	button.MouseLeave:Connect(function()
		hovered = false
		tween(button, 0.12, { BackgroundColor3 = CONTROL_COLOR })
		tween(stroke, 0.12, { Color = BORDER_COLOR })
	end)

	button.MouseButton1Down:Connect(function()
		tween(button, 0.05, { BackgroundColor3 = Color3.fromRGB(20, 20, 22) })
	end)

	button.MouseButton1Up:Connect(function()
		tween(button, 0.1, { BackgroundColor3 = hovered and Color3.fromRGB(40, 40, 43) or CONTROL_COLOR })
	end)

	button.MouseButton1Click:Connect(function()
		local action = ZenithHub.actions[data.action]

		if action then
			action(button, data.text)
		end
	end)

	button.height = ROW_HEIGHT.button
	return button, { frame = button, height = ROW_HEIGHT.button, text = data.text }
end

---Create a centered info label.
local function createInfo(group, data)
	local label = createLabel(group, {
		Position = UDim2.fromOffset(5, 0),
		Size = UDim2.new(1, -10, 0, data.height or 15),
		Text = "",
		TextSize = 11,
		TextColor3 = Color3.fromRGB(170, 170, 170),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
	})

	ZenithHub.configUi[data.id] = label

	label.height = ROW_HEIGHT.info
	return label, { frame = label, height = ROW_HEIGHT.info }
end

---Forward declaration: groups are built from controls and vice versa.
local createItem

local GROUP_HEADER = 21

---Create a collapsible sub-group that folds its controls away.
local function createCollapsible(group, data)
	local open = data.open ~= false

	local header = create("TextButton", {
		Position = UDim2.fromOffset(0, 0),
		Size = UDim2.new(1, 0, 0, GROUP_HEADER),
		BackgroundColor3 = CONTROL_COLOR,
		BackgroundTransparency = 0.4,
		BorderSizePixel = 0,
		Text = "",
		AutoButtonColor = false,
	}, group)

	addCorner(header, 4)
	local stroke = addStroke(header, BORDER_COLOR, 1)
	create("UIPadding", { PaddingLeft = UDim.new(0, 7) }, header)

	local arrow = createLabel(header, {
		Size = UDim2.fromOffset(12, GROUP_HEADER),
		Text = open and "▾" or "▸",
		Font = FONT_LIGHT,
		TextSize = 12,
		TextColor3 = DIM_COLOR,
	})

	createLabel(header, {
		Position = UDim2.fromOffset(14, 0),
		Size = UDim2.new(1, -20, 0, GROUP_HEADER),
		Text = data.text,
		Font = FONT_LIGHT,
		TextSize = 12,
		TextColor3 = SOFT_COLOR,
	})

	-- The body only holds the controls: its height comes from what is inside it.
	local body = create("Frame", {
		Position = UDim2.fromOffset(0, GROUP_HEADER),
		Size = UDim2.new(1, 0, 0, 0),
		BackgroundTransparency = 1,
		Visible = open,
	}, group)

	local children = {}

	for _, item in ipairs(data.items) do
		local block = createItem(body, item, 11)

		if block then
			table.insert(children, block)
		end
	end

	local block = { frame = header, children = children }

	---Height of the header plus, while it is open, everything it holds.
	function block.measure()
		if not open then
			body.Visible = false
			return GROUP_HEADER + 6
		end

		body.Visible = true
		-- The last row's own bottom padding is enough: no extra gap after it.
		local inner = measureRows(children, 6, 4)
		body.Size = UDim2.new(1, 0, 0, inner)
		return GROUP_HEADER + inner
	end

	function block.after(y)
		body.Position = UDim2.fromOffset(0, y + GROUP_HEADER)
	end

	local function setOpen(state)
		open = state
		arrow.Text = open and "▾" or "▸"
		tween(stroke, 0.12, { Color = open and Color3.fromRGB(70, 70, 74) or BORDER_COLOR })

		if ZenithHub.relayout then
			ZenithHub.relayout()
		end
	end

	block.setOpen = setOpen
	block.isOpen = function()
		return open
	end

	header.MouseButton1Click:Connect(function()
		setOpen(not open)
	end)

	header.MouseEnter:Connect(function()
		tween(stroke, 0.12, { Color = Color3.fromRGB(70, 70, 74) })
	end)

	header.MouseLeave:Connect(function()
		tween(stroke, 0.12, { Color = open and Color3.fromRGB(70, 70, 74) or BORDER_COLOR })
	end)

	-- Search treats the children of a group like any other control.
	table.insert(ZenithHub.groups, block)

	return block
end

---Create a control from its layout entry and return its flow block.
function createItem(parent, item, boxSize)
	if item.kind == "toggle" then
		return createToggle(parent, item, boxSize)
	elseif item.kind == "slider" then
		return createSlider(parent, item)
	elseif item.kind == "dropdown" then
		return createDropdown(parent, item)
	elseif item.kind == "input" then
		return select(2, createInput(parent, item))
	elseif item.kind == "button" then
		return select(2, createButton(parent, item))
	elseif item.kind == "group" then
		return createCollapsible(parent, item)
	end

	return select(2, createInfo(parent, item))
end

---Create a group box, measured from the controls it holds.
local function createGroup(page, data)
	local frame = create("Frame", {
		Position = UDim2.fromOffset(10, 8),
		Size = UDim2.new(0, 200, 0, 0),
		BackgroundTransparency = 1,
	}, page)

	addCorner(frame, 5)
	addStroke(frame, BORDER_COLOR, 1)

	-- Heading row: the name, then a hairline, then the controls.
	createLabel(frame, {
		Position = UDim2.fromOffset(9, 5),
		Size = UDim2.new(1, -18, 0, 14),
		Text = string.upper(data.title),
		Font = FONT_LIGHT,
		TextSize = 10,
		TextColor3 = Color3.fromRGB(150, 150, 154),
	})

	create("Frame", {
		Position = UDim2.fromOffset(9, 23),
		Size = UDim2.new(1, -18, 0, 1),
		BackgroundColor3 = Color3.fromRGB(36, 36, 38),
		BorderSizePixel = 0,
	}, frame)

	local blocks = {}

	for _, item in ipairs(data.items) do
		local block = createItem(frame, item, data.boxSize or 11)

		if block then
			table.insert(blocks, block)
		end
	end

	local panel = { frame = frame, blocks = blocks }

	---Height the box needs for its controls.
	function panel.measure()
		local height = measureRows(blocks, 32, 8)
		frame.Size = UDim2.new(frame.Size.X.Scale, frame.Size.X.Offset, 0, height)
		return height
	end

	return panel
end

---How many columns the page should use.
---Fewest columns that fit the visible area win, so the page reads left to
---right instead of scrolling; when nothing fits, the shortest layout wins.
---@param panels table
---@param width number
---@param available number
---@return number
local function chooseColumns(panels, width, available)
	local MIN_COLUMN_WIDTH = 158
	local gap = 8

	---Tallest column for a given column count, measured the way it is placed.
	local function heightOf(count)
		local sizes = {}

		for index, panel in ipairs(panels) do
			sizes[index] = panel.measure() + 14
		end

		local tallest = 0

		for _, range in ipairs(splitColumns(sizes, count)) do
			local total = 0

			for index = range.first, range.last do
				total = total + sizes[index]
			end

			tallest = math.max(tallest, total)
		end

		return tallest, (width - gap * (count + 1)) / count
	end

	local bestColumns, bestHeight = 2, heightOf(2)

	for count = 2, math.min(4, #panels) do
		local height, columnWidth = heightOf(count)

		if columnWidth < MIN_COLUMN_WIDTH then
			break
		end

		-- A layout that fits ends the search: it is the widest columns available.
		if height <= available then
			return count
		end

		if height < bestHeight then
			bestColumns, bestHeight = count, height
		end
	end

	return bestColumns
end

---Build one page: place the panels in balanced columns and remember the layout.
---@param scroller ScrollingFrame
---@param panels table
local function buildPage(scroller, panels)
	local page = {
		scroller = scroller,
		panels = {},
		frames = {},
		columns = 2,
	}

	for _, data in ipairs(panels) do
		local object = createGroup(scroller, data)
		object.title = data.title
		table.insert(page.panels, object)
		table.insert(page.frames, object.frame)
	end

	---Reflow the page after a panel changed height (collapse, search, resize).
	function page.update()
		local width = scroller.AbsoluteSize.X

		if width <= 0 then
			width = WINDOW_WIDTH - 20
		end

		local available = scroller.AbsoluteSize.Y

		if available <= 0 then
			available = WINDOW_HEIGHT - 51
		end

		page.columns = chooseColumns(page.panels, width, available)
		local count = page.columns
		local gap = 8
		local columnWidth = math.floor((width - gap * (count + 1)) / count)

		-- Measure once, then split the panels into balanced columns.
		local sizes = {}

		for index, object in ipairs(page.panels) do
			sizes[index] = object.measure() + 14
		end

		local ranges = splitColumns(sizes, count)
		local tallest = 0

		for slot, range in ipairs(ranges) do
			local y = 0

			for index = range.first, range.last do
				local object = page.panels[index]
				local height = sizes[index] - 14
				local anyRow = false

				for _, block in ipairs(object.blocks) do
					if not block.hidden then
						anyRow = true
					end
				end

				object.frame.Visible = anyRow
				object.frame.Position = UDim2.fromOffset(gap + (slot - 1) * (columnWidth + gap), y)
				object.frame.Size = UDim2.new(0, columnWidth, 0, height)
				y = y + sizes[index]
			end

			tallest = math.max(tallest, y)
		end

		scroller.CanvasSize = UDim2.fromOffset(0, tallest + 6)
	end

	table.insert(ZenithHub.pages, page)

	return page
end

---Reflow every page (used by search, collapse and resize).
function ZenithHub.relayout()
	for _, page in ipairs(ZenithHub.pages) do
		if page.scroller.Parent and page.scroller.Parent.Visible then
			page.update()
		end
	end
end

---Create the main window.
---@return table, Frame
local function createWindow(gui)
	local holder = createHolder(gui, WINDOW_WIDTH, WINDOW_HEIGHT)
	local window = holder.body

	addCorner(window, 6)
	addStroke(window, BORDER_COLOR, 1)

	-- Inner container that clips the watermark.
	local container = create("Frame", {
		Position = UDim2.fromOffset(4, 20),
		Size = UDim2.new(1, -8, 1, -25),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
	}, window)

	addCorner(container, 4)
	addStroke(container, BORDER_COLOR, 1)

	createImage(container, ZenithHub.logoAsset, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.484, 0.538),
		Size = UDim2.fromOffset(379, 355),
		ImageTransparency = 0.93,
	})

	local titleBar = create("Frame", { Size = UDim2.new(1, 0, 0, 19), BackgroundTransparency = 1 }, window)

	createImage(titleBar, ZenithHub.iconAsset, {
		Position = UDim2.fromOffset(5, 4),
		Size = UDim2.fromOffset(13, 11),
	})

	createLabel(titleBar, {
		Position = UDim2.fromOffset(23, 0),
		Size = UDim2.fromOffset(240, 19),
		Text = TITLE,
		TextColor3 = WHITE,
	})

	local searchBox = create("TextBox", {
		Position = UDim2.new(1, -126, 0, 1),
		Size = UDim2.fromOffset(91, 18),
		BackgroundColor3 = Color3.fromRGB(22, 22, 25),
		BorderSizePixel = 0,
		Text = "",
		PlaceholderText = "Search",
		PlaceholderColor3 = Color3.fromRGB(120, 120, 120),
		TextColor3 = TEXT_COLOR,
		Font = FONT,
		TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Left,
		ClearTextOnFocus = false,
	}, window)

	addCorner(searchBox, 4)
	local searchStroke = addStroke(searchBox, Color3.fromRGB(34, 34, 36), 1)
	create("UIPadding", { PaddingLeft = UDim.new(0, 8) }, searchBox)

	searchBox.Focused:Connect(function()
		tween(searchStroke, 0.12, { Color = Color3.fromRGB(110, 110, 115) })
	end)

	searchBox.FocusLost:Connect(function()
		tween(searchStroke, 0.12, { Color = Color3.fromRGB(34, 34, 36) })
	end)

	-- Close button (hides the window, RightShift opens it again).
	local closeButton = create("TextButton", {
		Position = UDim2.new(1, -27, 0, 1),
		Size = UDim2.fromOffset(20, 18),
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
	}, window)

	local closeLines = {}

	for _, rotation in ipairs({ 45, -45 }) do
		table.insert(closeLines, create("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(9, 1),
			Rotation = rotation,
			BackgroundColor3 = Color3.fromRGB(170, 170, 170),
			BorderSizePixel = 0,
		}, closeButton))
	end

	closeButton.MouseEnter:Connect(function()
		for _, line in ipairs(closeLines) do
			tween(line, 0.12, { BackgroundColor3 = Color3.fromRGB(255, 95, 95) })
		end
	end)

	closeButton.MouseLeave:Connect(function()
		for _, line in ipairs(closeLines) do
			tween(line, 0.12, { BackgroundColor3 = Color3.fromRGB(170, 170, 170) })
		end
	end)

	closeButton.MouseButton1Click:Connect(function()
		ZenithHub.setVisible(false)
	end)

	local tabBar = create("Frame", {
		Position = UDim2.fromOffset(9, 24),
		Size = UDim2.new(1, -18, 0, 22),
		BackgroundColor3 = Color3.fromRGB(21, 21, 23),
		BorderSizePixel = 0,
	}, window)

	addCorner(tabBar, 4)
	addStroke(tabBar, BORDER_COLOR, 1)
	addPadding(tabBar, 1)
	create("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, SortOrder = Enum.SortOrder.LayoutOrder }, tabBar)

	local pages, buttons, pageLayouts, underlines = {}, {}, {}, {}
	local currentTab

	local function selectTab(name)
		if ZenithHub.openDropdown then
			ZenithHub.openDropdown.close()
		end

		currentTab = name

		for tabName, page in pairs(pages) do
			local active = tabName == name

			-- A short bright line under the active name marks the page in use.
			underlines[tabName].Visible = active

			-- Fade the page in when it becomes visible.
			if active and not page.Visible then
				page.Visible = true

				if page.ClassName == "CanvasGroup" then
					page.GroupTransparency = 1
					tween(page, 0.2, { GroupTransparency = 0 })
				end

				-- Widths and heights are only known once the page is on screen.
				local built = pageLayouts[tabName]

				if built then
					built.update()

					task.defer(function()
						if page.Visible then
							built.update()
						end
					end)
				end
			elseif not active then
				page.Visible = false
			end

			tween(buttons[tabName], 0.15, {
				BackgroundTransparency = active and 0 or 1,
				TextColor3 = active and TEXT_COLOR or Color3.fromRGB(215, 215, 215),
			})
		end
	end

	for index, tabName in ipairs(TAB_NAMES) do
		-- CanvasGroup gives the page fade; where it is missing create() falls back
		-- to a Frame and the fade below is simply skipped.
		local page = create("CanvasGroup", {
			Position = UDim2.fromOffset(0, 46),
			Size = UDim2.new(1, 0, 1, -51),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Visible = false,
		}, window)

		local scroller = create("ScrollingFrame", {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ScrollBarThickness = 0,
			ScrollingDirection = Enum.ScrollingDirection.Y,
		}, page)

		pageLayouts[tabName] = buildPage(scroller, LAYOUT[tabName])
		pages[tabName] = page

		local button = create("TextButton", {
			LayoutOrder = index,
			Size = UDim2.new(0.3333, 0, 1, 0),
			BackgroundColor3 = Color3.fromRGB(54, 54, 56),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Text = tabName,
			TextColor3 = Color3.fromRGB(215, 215, 215),
			Font = FONT,
			TextSize = 13,
			AutoButtonColor = false,
		}, tabBar)

		addCorner(button, 3)
		buttons[tabName] = button

		underlines[tabName] = create("Frame", {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 1, -3),
			Size = UDim2.fromOffset(22, 1),
			BackgroundColor3 = WHITE,
			BorderSizePixel = 0,
			Visible = false,
		}, button)

		button.MouseButton1Click:Connect(function()
			selectTab(tabName)
		end)

		button.MouseEnter:Connect(function()
			if currentTab ~= tabName then
				tween(button, 0.12, { BackgroundTransparency = 0.75, TextColor3 = WHITE })
			end
		end)

		button.MouseLeave:Connect(function()
			if currentTab ~= tabName then
				tween(button, 0.12, { BackgroundTransparency = 1, TextColor3 = Color3.fromRGB(215, 215, 215) })
			end
		end)
	end

	selectTab("Main")

	---Tell if a block, or anything inside it, matches the query.
	local function blockMatches(block)
		if block.matches then
			return true
		end

		for _, nested in ipairs(block.children or {}) do
			if blockMatches(nested) then
				return true
			end
		end

		return false
	end

	---Show only the controls that match and open the groups that hold them.
	local function applySearch()
		local query = searchBox.Text:lower()

		for _, entry in ipairs(ZenithHub.searchable) do
			entry.matches = query == "" or entry.name:lower():find(query, 1, true) ~= nil
			entry.hidden = query ~= "" and not entry.matches
		end

		for _, group in ipairs(ZenithHub.groups) do
			local openedBySearch = query ~= "" and blockMatches(group)

			if openedBySearch and not group.isOpen() then
				group.setOpen(true)
			end

			group.searchOpen = openedBySearch
		end

		ZenithHub.relayout()
	end

	searchBox:GetPropertyChangedSignal("Text"):Connect(applySearch)

	-- Edge and corner handles used to resize the window from different sides.
	local function createHandle(mode, position, size)
		local handle = create("TextButton", {
			Position = position,
			Size = size,
			BackgroundColor3 = WHITE,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Text = "",
			AutoButtonColor = false,
		}, window)

		handle.InputBegan:Connect(function(input)
			if input.UserInputType ~= Enum.UserInputType.MouseButton1 then
				return
			end

			ZenithHub.resizing = {
				target = holder,
				mode = mode,
				mouse = userInputService:GetMouseLocation(),
				position = holder.holder.Position,
				width = holder.width,
				height = holder.height,
			}
		end)

		return handle
	end

	-- Thin edge handles light up softly when hovered.
	for _, edge in ipairs({
		{ "e", UDim2.new(1, -4, 0, 22), UDim2.new(0, 4, 1, -44) },
		{ "w", UDim2.new(0, 0, 0, 22), UDim2.new(0, 4, 1, -44) },
		{ "s", UDim2.new(0, 22, 1, -4), UDim2.new(1, -44, 0, 4) },
	}) do
		local handle = createHandle(edge[1], edge[2], edge[3])

		handle.MouseEnter:Connect(function()
			tween(handle, 0.12, { BackgroundTransparency = 0.88 })
		end)

		handle.MouseLeave:Connect(function()
			tween(handle, 0.12, { BackgroundTransparency = 1 })
		end)
	end

	-- Bottom corner grips with small diagonal lines.
	for _, corner in ipairs({
		{ "se", UDim2.new(1, -17, 1, -17), false },
		{ "sw", UDim2.new(0, 5, 1, -17), true },
	}) do
		local grip = createHandle(corner[1], corner[2], UDim2.fromOffset(12, 12))
		local lines = {}

		for step = 1, 3 do
			local distance = step * 4

			table.insert(lines, create("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromOffset(corner[3] and distance / 2 or 12 - distance / 2, 12 - distance / 2),
				Size = UDim2.fromOffset(distance * 1.414, 1),
				Rotation = corner[3] and 45 or -45,
				BackgroundColor3 = Color3.fromRGB(110, 110, 114),
				BorderSizePixel = 0,
			}, grip))
		end

		grip.MouseEnter:Connect(function()
			for _, line in ipairs(lines) do
				tween(line, 0.12, { BackgroundColor3 = Color3.fromRGB(225, 225, 225) })
			end
		end)

		grip.MouseLeave:Connect(function()
			for _, line in ipairs(lines) do
				tween(line, 0.12, { BackgroundColor3 = Color3.fromRGB(110, 110, 114) })
			end
		end)
	end

	return holder, titleBar
end

---Create the keybind list panel.
---@return table
local function createPanel(gui)
	local holder = createHolder(gui, PANEL_WIDTH, PANEL_HEIGHT)
	local panel = holder.body
	panel.BackgroundColor3 = PANEL_COLOR

	addCorner(panel, 4)
	addStroke(panel, Color3.fromRGB(56, 56, 56), 1)
	create("Frame", { Size = UDim2.new(1, 0, 0, 2), BackgroundColor3 = WHITE, BorderSizePixel = 0 }, panel)

	createLabel(panel, {
		Position = UDim2.fromOffset(10, 7),
		Size = UDim2.fromOffset(100, 16),
		Text = "Keybinds",
		Font = FONT_LIGHT,
		TextSize = 12,
		TextColor3 = Color3.fromRGB(205, 205, 205),
	})

	createLabel(panel, {
		Position = UDim2.fromOffset(10, 20),
		Size = UDim2.new(1, -20, 0, 12),
		Text = "right click a row to bind",
		Font = FONT_LIGHT,
		TextSize = 10,
		TextColor3 = Color3.fromRGB(96, 96, 96),
	})

	local rows = create("Frame", {
		Position = UDim2.fromOffset(0, 35),
		Size = UDim2.new(1, 0, 0, 0),
		BackgroundTransparency = 1,
	}, panel)

	create("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder }, rows)

	for index, entry in ipairs(PANEL_ENTRIES) do
		local row = create("TextButton", {
			LayoutOrder = index,
			Size = UDim2.new(1, -10, 0, 16),
			BackgroundTransparency = 1,
			Text = "",
			AutoButtonColor = false,
		}, rows)

		create("UIPadding", { PaddingLeft = UDim.new(0, 10) }, row)

		local dot = create("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(1.5, 8),
			Size = UDim2.fromOffset(5, 5),
			BorderSizePixel = 0,
		}, row)

		addCorner(dot, 4)

		local name = createLabel(row, {
			Position = UDim2.fromOffset(12, 0),
			Size = UDim2.new(0.62, 0, 0, 16),
			Text = entry.name,
			TextSize = 11,
		})

		name.TextXAlignment = Enum.TextXAlignment.Left
		name.TextTruncate = Enum.TextTruncate.AtEnd

		local key = createLabel(row, {
			Position = UDim2.new(0.62, 0, 0, 0),
			Size = UDim2.new(0.38, 0, 0, 16),
			Font = FONT_LIGHT,
			TextSize = 10,
			TextXAlignment = Enum.TextXAlignment.Right,
		})

		local panelEntry = { active = entry.active }

		---Show the bound key, or a dash while it has none.
		local function paintKey()
			key.Text = entry.key == "-" and "—" or ("[" .. entry.key .. "]")
			key.TextColor3 = entry.key == "-" and Color3.fromRGB(82, 82, 82) or Color3.fromRGB(150, 150, 150)
		end

		---Toggle the module this row points at.
		function panelEntry.set(active, animate)
			panelEntry.active = active

			local dotColor = active and WHITE or Color3.fromRGB(62, 62, 62)
			local nameColor = active and TEXT_COLOR or Color3.fromRGB(118, 118, 118)

			if not animate then
				dot.BackgroundColor3 = dotColor
				name.TextColor3 = nameColor
				return
			end

			tween(dot, 0.2, { BackgroundColor3 = dotColor })
			tween(name, 0.2, { TextColor3 = nameColor })

			if active then
				tween(dot, 0.1, { Size = UDim2.fromOffset(8, 8) }).Completed:Connect(function()
					tween(dot, 0.16, { Size = UDim2.fromOffset(5, 5) }, Enum.EasingStyle.Back)
				end)
			end
		end

		---Flip the toggle the row is named after, if the window has one.
		local function flip()
			local control = ZenithHub.controls[entry.name]

			if control then
				control.set(not control.value)
			else
				panelEntry.set(not panelEntry.active, true)
			end
		end

		---Wait for the next key, then bind it to this row.
		local function bind()
			if ZenithHub.listening == panelEntry then
				ZenithHub.listening = nil
				paintKey()
				return
			end

			if ZenithHub.listening and ZenithHub.listening ~= panelEntry then
				ZenithHub.listening.paint()
			end

			ZenithHub.listening = panelEntry
			key.Text = "press a key"
			key.TextColor3 = WHITE
		end

		panelEntry.paint = paintKey

		---Take the key that was pressed for this row.
		function panelEntry.assign(keyCode)
			if ZenithHub.keybinds[entry.name] then
				ZenithHub.keyActions[ZenithHub.keybinds[entry.name]] = nil
			end

			entry.key = keyCode.Name
			ZenithHub.keybinds[entry.name] = keyCode
			ZenithHub.keyActions[keyCode] = ZenithHub.keyActions[keyCode] or {}
			table.insert(ZenithHub.keyActions[keyCode], function()
				flip()
			end)

			paintKey()
			ZenithHub.saveKeybinds()
		end

		row.MouseButton1Click:Connect(flip)
		row.MouseButton2Click:Connect(bind)

		paintKey()
		panelEntry.set(entry.active, false)
		ZenithHub.panelEntries[entry.name] = panelEntry
	end

	return holder
end

local KEYBIND_FILE = "ZenithHub/keybinds.json"

---Write the binds to disk so they survive a re-execute.
function ZenithHub.saveKeybinds()
	if not (writefile and isfolder and makefolder) then
		return
	end

	pcall(function()
		local data = {}

		for name, keyCode in pairs(ZenithHub.keybinds) do
			data[name] = keyCode.Name
		end

		if not isfolder("ZenithHub") then
			makefolder("ZenithHub")
		end

		writefile(KEYBIND_FILE, httpService:JSONEncode(data))
	end)
end

local function loadKeybinds()
	if not (readfile and isfile) then
		return
	end

	pcall(function()
		if not isfile(KEYBIND_FILE) then
			return
		end

		local data = httpService:JSONDecode(readfile(KEYBIND_FILE))

		for name, keyName in pairs(data) do
			local entry = ZenithHub.panelEntries[name]
			local keyCode = Enum.KeyCode[keyName]

			if entry and keyCode then
				entry.assign(keyCode)
			end
		end
	end)
end

---Run a callback safely and return its result, or nil when it fails.
local function attempt(callback, ...)
	local success, result = pcall(callback, ...)
	return success and result or nil
end

---Get the path of a config file.
local function getConfigPath(name)
	return CONFIG_FOLDER .. "/" .. name .. ".json"
end

---Get the autoload file of a kind.
local function getAutoloadPath(kind)
	if kind == "place" then
		return "ZenithHub/autoload_place_" .. game.PlaceId .. ".txt"
	end

	if kind == "game" then
		return "ZenithHub/autoload_game_" .. game.GameId .. ".txt"
	end

	return "ZenithHub/autoload_global.txt"
end

---Read the config name saved for an autoload kind.
local function readAutoload(kind)
	return attempt(function()
		local path = getAutoloadPath(kind)
		return isfile(path) and readfile(path) or nil
	end)
end

---Get the saved config names.
---@return table
local function getConfigNames()
	local names = {}

	for _, path in ipairs(attempt(listfiles, CONFIG_FOLDER) or {}) do
		local name = path:match("([^/\\]+)%.json$")

		if name then
			table.insert(names, name)
		end
	end

	table.sort(names)
	return names
end

---Update the autoload status labels.
local function updateAutoloadLabels()
	local labels = ZenithHub.configUi
	labels.place.Text = "Place autoload (" .. game.PlaceId .. "): " .. (readAutoload("place") or "none")
	labels.game.Text = "Game autoload (" .. game.GameId .. "): " .. (readAutoload("game") or "none")
	labels.global.Text = "Global autoload: " .. (readAutoload("global") or "none")
end

---Reload the config list.
---@param selected string?
local function refreshList(selected)
	local list = ZenithHub.configUi.list
	list.setOptions(getConfigNames())
	list.set(selected or (list.buttons[list.value] and list.value) or "...")
end

---Get the config selected in the list.
---@return string?
local function getSelected()
	local list = ZenithHub.configUi.list
	return list.buttons[list.value] and list.value or nil
end

---Save every control into a config file.
local function saveConfig(name)
	local values = {}

	for controlName, control in pairs(ZenithHub.controls) do
		values[controlName] = control.value
	end

	return pcall(function()
		writefile(getConfigPath(name), httpService:JSONEncode(values))
	end)
end

---Load a config file and apply it to the controls.
local function loadConfig(name)
	return pcall(function()
		local values = httpService:JSONDecode(readfile(getConfigPath(name)))

		for controlName, value in pairs(values) do
			local control = ZenithHub.controls[controlName]

			if control then
				control.set(value)
			end
		end
	end)
end

---Show a message on a button for a moment.
local function flash(button, message, original)
	button.Text = message

	task.delay(1, function()
		if button.Parent then
			button.Text = original
		end
	end)
end

---Get the cleaned name typed in the name box.
local function getTypedName()
	local text = ZenithHub.configUi.name.Text:gsub("[^%w _%-]", "")
	return text:match("^%s*(.-)%s*$")
end

function ZenithHub.actions.create(button, original)
	local name = getTypedName()

	if name == "" then
		return flash(button, "Enter a name", original)
	end

	if attempt(isfile, getConfigPath(name)) then
		return flash(button, "Already exists", original)
	end

	local success = saveConfig(name)
	refreshList(success and name or nil)
	flash(button, success and "Created" or "Failed", original)
end

function ZenithHub.actions.load(button, original)
	local name = getSelected()

	if not name then
		return flash(button, "Select a config", original)
	end

	flash(button, (loadConfig(name)) and "Loaded" or "Failed", original)
end

function ZenithHub.actions.overwrite(button, original)
	local name = getSelected()

	if not name then
		return flash(button, "Select a config", original)
	end

	flash(button, (saveConfig(name)) and "Overwritten" or "Failed", original)
end

function ZenithHub.actions.delete(button, original)
	local name = getSelected()

	if not name then
		return flash(button, "Select a config", original)
	end

	local success = pcall(delfile, getConfigPath(name))
	refreshList()
	flash(button, success and "Deleted" or "Failed", original)
end

function ZenithHub.actions.refresh(button, original)
	refreshList()
	updateAutoloadLabels()
	flash(button, "Refreshed", original)
end

function ZenithHub.actions.unload()
	ZenithHub.detach()
end

---Create an action that saves the selected config as autoload.
local function createAutoloadAction(kind)
	return function(button, original)
		local name = getSelected()

		if not name then
			return flash(button, "Select a config", original)
		end

		local success = pcall(writefile, getAutoloadPath(kind), name)
		updateAutoloadLabels()
		flash(button, success and "Saved" or "Failed", original)
	end
end

ZenithHub.actions.autoloadPlace = createAutoloadAction("place")
ZenithHub.actions.autoloadGame = createAutoloadAction("game")
ZenithHub.actions.autoloadGlobal = createAutoloadAction("global")

---Prepare the config folders, the list and the autoload configs.
function ZenithHub.setupConfigs()
	pcall(function()
		for _, folder in ipairs({ "ZenithHub", CONFIG_FOLDER }) do
			if not isfolder(folder) then
				makefolder(folder)
			end
		end
	end)

	refreshList()
	updateAutoloadLabels()

	for _, kind in ipairs({ "global", "game", "place" }) do
		local name = readAutoload(kind)

		if name then
			loadConfig(name)
		end
	end
end

---Publish the current values so the features see them before they start.
function ZenithHub.applyDefaults()
	if typeof(shared) ~= "table" or not shared.KaliHub then
		return
	end

	shared.KaliHub.values = ZenithHub.values
	shared.KaliHub.setters = ZenithHub.setters
	shared.KaliHub.defaults = ZenithHub.defaults
end

---Read the current value of a control.
---@param name string
---@param fallback any
function ZenithHub.get(name, fallback)
	local value = ZenithHub.values[name]

	if value == nil then
		return fallback
	end

	return value
end

---Connect a signal that is cleaned up on detach.
function ZenithHub.connect(signal, callback)
	table.insert(ZenithHub.connections, signal:Connect(callback))
end

---Remember every key the window itself uses, so binds never steal it.
ZenithHub.reserved = { MENU_KEY }

---Register a callback for a key.
function ZenithHub.addKeyAction(keyName, callback)
	local keyCode = Enum.KeyCode[keyName]
	ZenithHub.keyActions[keyCode] = ZenithHub.keyActions[keyCode] or {}
	table.insert(ZenithHub.keyActions[keyCode], callback)
end

---Sync a keybind panel entry.
function ZenithHub.setPanelEntry(keyName, active)
	local entry = ZenithHub.panelEntries[keyName]

	if entry then
		entry.set(active, true)
	end
end

---Destroy the interface and disconnect everything.
function ZenithHub.detach()
	for _, connection in ipairs(ZenithHub.connections) do
		pcall(function()
			connection:Disconnect()
		end)
	end

	if ZenithHub.gui then
		pcall(function()
			ZenithHub.gui:Destroy()
		end)
	end

	if shared.ZenithHub == ZenithHub then
		shared.ZenithHub = nil
	end
end

---Build the interface and hook the input.
function ZenithHub.init()
	print("[Zenith] " .. BUILD .. " starting")

	if shared.ZenithHub then
		pcall(function()
			shared.ZenithHub.detach()
		end)
	end

	shared.ZenithHub = ZenithHub
	-- The two embedded images are decoration: when an executor cannot decode or
	-- serve them the window simply draws its flat shapes instead.
	ZenithHub.logoAsset = loadAsset("ZenithHubLogo.png", LOGO_ENCODED)
	ZenithHub.iconAsset = loadAsset("ZenithHubIcon.png", ICON_ENCODED)

	local gui = create("ScreenGui", {
		Name = "ZenithHub",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		DisplayOrder = 999,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	}, (gethui and gethui()) or coreGui)

	ZenithHub.gui = gui

	-- The goalkeeper features in the source read the same table, guarded so they
	-- keep working whether or not this GUI is the one that owns it.
	if typeof(shared) == "table" then
		shared.KaliHub = shared.KaliHub or {
			values = ZenithHub.values,
			setters = ZenithHub.setters,
			defaults = ZenithHub.defaults,
		}

		-- The feature layer cached these tables when it loaded, so the GUI has to
		-- write into the very same tables instead of replacing them.
		ZenithHub.values = shared.KaliHub.values or ZenithHub.values
		ZenithHub.setters = shared.KaliHub.setters or ZenithHub.setters
		ZenithHub.defaults = shared.KaliHub.defaults or ZenithHub.defaults
		shared.KaliHub.values = ZenithHub.values
		shared.KaliHub.setters = ZenithHub.setters
		shared.KaliHub.defaults = ZenithHub.defaults
		shared.KaliHubGui = gui
	end

	---Run a build step; a failure is remembered but never stops the window.
	local function step(label, callback)
		local ok, problem = pcall(callback)

		if not ok then
			ZenithHub.buildProblem = ZenithHub.buildProblem or (label .. ": " .. tostring(problem))
			warn("[Zenith] " .. label .. " failed: " .. tostring(problem))
		end

		return ok, problem
	end

	print("[Zenith] 1/6 window")

	local window, titleBar = createWindow(gui)

	print("[Zenith] 2/6 pages")

	-- The source owns no keybinds of its own, so the keybind panel only appears
	-- when a control actually declares a key.
	local panel = nil

	if #PANEL_ENTRIES > 0 then
		step("keybind panel", function()
			panel = createPanel(gui)
		end)
	end
	local viewport = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1280, 720)

	---Get the biggest scale that still fits the screen.
	local function getFitScale()
		local size = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or viewport
		return math.min((size.Y - 20) / window.height, (size.X - 20) / window.width)
	end

	window.setScale(math.min(WINDOW_SCALE, getFitScale()))

	if panel then
		panel.setScale(PANEL_SCALE)
	end

	-- Window in the center, keybinds apart on the left side.
	window.holder.Position = UDim2.fromOffset(
		math.floor((viewport.X - window.width * window.scale) / 2),
		math.floor((viewport.Y - window.height * window.scale) / 2)
	)

	if panel then
		panel.holder.Position = UDim2.fromOffset(20, math.floor((viewport.Y - PANEL_HEIGHT * panel.scale) / 2))
	end

	-- The source exposes a Menu Keybind cycle: follow it so both menus agree.
	task.spawn(function()
		while gui.Parent do
			local name = ZenithHub.values["Menu Keybind"]
			local keyCode = name and Enum.KeyCode[name]

			if keyCode and keyCode ~= MENU_KEY then
				MENU_KEY = keyCode
			end

			task.wait(0.5)
		end
	end)

	if workspace.CurrentCamera then
		ZenithHub.connect(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"), function()
			window.setScale(math.min(window.scale, getFitScale()))
		end)
	end

	---Show or hide the window and the keybind panel.
	function ZenithHub.setVisible(open)
		window.setOpen(open)

		if panel then
			panel.setOpen(open)
		end
	end

	---Start dragging a holder with the mouse.
	local function beginDrag(target)
		return function(input)
			if input.UserInputType ~= Enum.UserInputType.MouseButton1 then
				return
			end

			ZenithHub.dragOrigin = {
				holder = target.holder,
				mouse = userInputService:GetMouseLocation(),
				position = target.holder.Position,
			}
		end
	end

	titleBar.InputBegan:Connect(beginDrag(window))

	if panel then
		panel.body.InputBegan:Connect(beginDrag(panel))
	end

	ZenithHub.connect(userInputService.InputBegan, function(input, processed)
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			local dropdown = ZenithHub.openDropdown

			-- Close the open dropdown when clicking outside of it.
			if dropdown then
				local mouse = userInputService:GetMouseLocation()

				if not dropdown.isHovered() and not isInside(dropdown.list, mouse) and not isInside(dropdown.box, mouse) then
					dropdown.close()
				end
			end

			return
		end

		if input.UserInputType ~= Enum.UserInputType.Keyboard or processed then
			return
		end

		-- A keybind row is waiting: the next key is bound to it.
		local listening = ZenithHub.listening

		if listening then
			ZenithHub.listening = nil

			if input.KeyCode ~= Enum.KeyCode.Escape then
				listening.assign(input.KeyCode)
			else
				listening.paint()
			end

			return
		end

		if input.KeyCode == MENU_KEY then
			ZenithHub.setVisible(not window.open)
			return
		end

		local actions = ZenithHub.keyActions[input.KeyCode]

		if not actions then
			return
		end

		for _, action in ipairs(actions) do
			action()
		end
	end)

	ZenithHub.connect(userInputService.InputChanged, function(input)
		if input.UserInputType ~= Enum.UserInputType.MouseMovement then
			return
		end

		local mouse = userInputService:GetMouseLocation()

		if ZenithHub.activeSlider then
			ZenithHub.activeSlider.update(mouse)
		end

		local resizing = ZenithHub.resizing

		-- Resize from the grabbed side, the opposite side stays in place.
		if resizing then
			local target = resizing.target
			local delta = (mouse - resizing.mouse) / target.scale
			local mode = resizing.mode
			local width, height = resizing.width, resizing.height

			if mode:find("e") then
				width = resizing.width + delta.X
			elseif mode:find("w") then
				width = resizing.width - delta.X
			end

			if mode:find("s") then
				height = resizing.height + delta.Y
			end

			width = math.clamp(width, MIN_WIDTH, MAX_WIDTH)
			height = math.clamp(height, MIN_HEIGHT, MAX_HEIGHT)
			target.setSize(width, height)

			if mode:find("w") then
				target.holder.Position = UDim2.fromOffset(
					resizing.position.X.Offset + (resizing.width - width) * target.scale,
					resizing.position.Y.Offset
				)
			end
		end

		local origin = ZenithHub.dragOrigin

		if origin then
			local delta = mouse - origin.mouse
			origin.holder.Position = UDim2.fromOffset(origin.position.X.Offset + delta.X, origin.position.Y.Offset + delta.Y)
		end
	end)

	ZenithHub.connect(userInputService.InputEnded, function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			if ZenithHub.activeSlider then
				ZenithHub.activeSlider.grab(false)
			end

			ZenithHub.activeSlider = nil
			ZenithHub.dragOrigin = nil
			ZenithHub.resizing = nil
		end
	end)

	-- The source lets the window be resized; when it is, the columns are redone.
	ZenithHub.connect(window.body:GetPropertyChangedSignal("AbsoluteSize"), function()
		local built = pageLayouts[currentTab]

		if built then
			built.update()
		end
	end)

	print("[Zenith] 3/6 keybind panel")
	step("configs", ZenithHub.setupConfigs)
	step("keybinds", loadKeybinds)
	ZenithHub.setVisible(true)

	-- Hand the live table to the features and let them start.
	step("value bridge", ZenithHub.applyDefaults)
	print("[Zenith] 4/6 ready")
end

---This is called when initialization errors.
---@param error string
---Report a failure with the line of this file it came from.
---@param errorMessage string
local function describeFailure(errorMessage)
	local message = tostring(errorMessage)
	local line = message:match(":(%d+):")

	if line and type(debug) == "table" and debug.info then
		local ok, sourceLine = pcall(debug.info, tonumber(line), "s")

		if ok and sourceLine then
			return message .. "  [in this script, line " .. line .. "]"
		end
	end

	return message
end

---Draw the failure on screen: an executor output line is easy to miss.
---@param errorMessage string
local function showFailure(errorMessage)
	pcall(function()
		local holder = Instance.new("ScreenGui")
		local frame = Instance.new("Frame")
		local label = Instance.new("TextLabel")

		frame.Size = UDim2.fromOffset(520, 96)
		frame.Position = UDim2.new(0, 24, 0, 24)
		frame.BackgroundColor3 = Color3.fromRGB(30, 30, 32)
		frame.BorderSizePixel = 0
		frame.Parent = holder

		label.Size = UDim2.new(1, -20, 1, -20)
		label.Position = UDim2.fromOffset(10, 10)
		label.BackgroundTransparency = 1
		label.TextWrapped = true
		label.TextXAlignment = Enum.TextXAlignment.Left
		label.TextYAlignment = Enum.TextYAlignment.Top
		label.Font = Enum.Font.Gotham
		label.TextSize = 12
		label.TextColor3 = Color3.fromRGB(252, 252, 252)
		label.Text = "Zenith Hub (" .. BUILD .. ") could not start:\n" .. tostring(errorMessage)
		label.Parent = frame

		holder.Parent = (gethui and gethui()) or coreGui
	end)
end

local function onInitializeError(errorMessage)
	warn("[Zenith] the window could not be built: " .. describeFailure(errorMessage))
	warn(debug.traceback())
	showFailure(describeFailure(errorMessage))
	ZenithHub.detach()
end

-- Safely initialize the script as well as handle errors.
xpcall(ZenithHub.init, onInitializeError)

do
-- Angel Hub | Goalkeeper features for Illegal Soccer (optimized, runs after the GUI above).
-- Check for table that is shared between executions.
if not (shared and shared.KaliHub) then
	return warn("[GK] The GUI did not start, so the goalkeeper features stay off.")
end

-- Services.
local playersService = game:GetService("Players")
local replicatedStorage = game:GetService("ReplicatedStorage")
local runService = game:GetService("RunService")
local userInputService = game:GetService("UserInputService")
local lightingService = game:GetService("Lighting")

-- Constants.
local KEY_SPACE = 0x20
local DIVE_REPEAT_SECONDS = 1.9
local MIN_SHOT_SPEED = 20
local DIVE_MIN_LEAD = 0.3
local DIVE_MAX_LEAD = 0.85
local DIVE_SAFETY_SECONDS = 0.1
local DIVE_CONTACT_REACH = 5
local DIVE_MAX_YAW = math.rad(12)
local POSITION_MIN_DEPTH = 7
local POSITION_MAX_DEPTH = 11
local POSITION_HOME_DEPTH = 9
local POSITION_SHIFT = 0.15
local POSITION_SHIFT_COVER = 0.22
local POSITION_SHIFT_LIMIT = 0.25
local HEAD_ON_SIDE = 3
local HEAD_ON_MIN_HEIGHT = 0.8
local JUMP_LEAN_SECONDS = 0.45
local DIVE_SPEED = 38
local GK_DIVE_REACH = 18
local GK_TACKLE_MARGIN = 6
local CLOSE_BALL_MIN = 2.5
local CLOSE_BALL_MAX = 5
local URGENCY_FAR = 60
local URGENCY_NEAR = 12
local URGENCY_EXTRA_LEAD = 0.18
local ZONE_REACT_MARGIN = 6
local SLIDE_ANIMATION = "rbxassetid://96680308558981"
local KICK_ANIMATIONS = { ["rbxassetid://102546600977181"] = true, ["rbxassetid://71638837796273"] = true }
local JUMP_MIN_HEIGHT = 1.8
local JUMP_MAX_HEIGHT = 9
local JUMP_MAX_SIDE = 6
local JUMP_LEAD_SECONDS = 0.28
local JUMP_REPEAT_SECONDS = 0.8
local DIVE_RECOVERY_SECONDS = 1.0
local SLOW_TICK_SECONDS = 0.2
local VISUAL_TICK_SECONDS = 0.5
local ESP_COLORS = {
	White = Color3.fromRGB(255, 255, 255),
	Red = Color3.fromRGB(255, 70, 70),
	Green = Color3.fromRGB(80, 235, 120),
	Blue = Color3.fromRGB(70, 130, 255),
	Yellow = Color3.fromRGB(255, 225, 60),
}
local DIRECTION_NAMES = { "F", "RF", "R", "RB", "B", "LB", "L", "LF" }

-- State.
local KaliHub = shared.KaliHub
local values = KaliHub.values
local localPlayer = playersService.LocalPlayer
local Features = {
	connections = {},
	drawings = {},
	adornments = {},
	cooldowns = {},
	modules = {},
	moduleFailures = {},
	restores = {},
	goals = {},
	meshes = {},
	zones = {},
	teams = {},
	entities = {},
	frame = 0,
	lastSlow = 0,
	lastVisual = 0,
	lastGoalScan = 0,
	lastDive = 0,
	lastJump = 0,
	jumpMoveUntil = 0,
	lastAttempt = 0,
	divedFor = nil,
	forcedChoice = nil,
	forceUntil = 0,
	moving = false,
	positioning = false,
	dodgeUntil = 0,
	assist = {},
	carrierDistance = 100,
	nextDribble = 0,
	nextTackle = 0,
	moveCommand = { expiry = 0 },
	stamina = false,
	staminaTime = 0,
	ballFrame = -1,
	ownerFrame = -1,
	motionFrame = -1,
}
shared.AngelGKFeatures = Features
Features.slides = setmetatable({}, { __mode = "k" })
Features.dribbles = setmetatable({}, { __mode = "k" })

---Read a GUI value.
local function getValue(name, fallback)
	local value = values[name]
	if value == nil then
		return fallback
	end
	return value
end

---Print a message to the console.
local function say(message)
	warn("[GK] " .. message)
end

---Require a game module with a low identity so it cannot see our environment.
local function requireModule(path)
	local cached = Features.modules[path]
	if cached then
		return cached
	end
	local failedAt = Features.moduleFailures[path]
	if failedAt and os.clock() - failedAt < 3 then
		return nil
	end
	local instance = replicatedStorage
	for _, name in ipairs(string.split(path, ".")) do
		instance = instance and instance:FindFirstChild(name)
	end
	if instance and instance:IsA("ModuleScript") then
		setthreadidentity(2)
		local ok, module = pcall(require, instance)
		setthreadidentity(8)
		if ok and module then
			Features.modules[path] = module
			return module
		end
	end
	Features.moduleFailures[path] = os.clock()
	return nil
end

---Local character root.
local function getRoot()
	local character = localPlayer.Character
	return character and character:FindFirstChild("HumanoidRootPart")
end

---Root part of any player.
local function getPlayerRoot(player)
	local character = player.Character
	return character and character:FindFirstChild("HumanoidRootPart")
end

---Player by user id. Bots have negative ids, so the lookup is protected and returns nil for them.
local function getPlayerById(userId)
	local ok, player = pcall(playersService.GetPlayerByUserId, playersService, userId)
	return ok and player or nil
end

---Am I the active goalkeeper.
local function amKeeper()
	local character = localPlayer.Character
	return character ~= nil and character:GetAttribute("ActiveGoalkeeper") == true
end

---Server time the game uses for ball states.
local function getServerTime()
	local smoothing = requireModule("Client.Player.CharacterMotionSmoothing")
	if smoothing and smoothing.GetSmoothedServerTime then
		local ok, time = pcall(smoothing.GetSmoothedServerTime)
		if ok and typeof(time) == "number" then
			return time
		end
	end
	return workspace:GetServerTimeNow()
end

---Ball position and velocity, read once per frame.
local function getBallState()
	if Features.ballFrame == Features.frame then
		return Features.ballPosition, Features.ballVelocity
	end
	Features.ballFrame = Features.frame
	Features.ballPosition, Features.ballVelocity = nil, nil
	local root = getRoot()
	local near = root and root.Position or nil
	local renderer = requireModule("Client.Gameplay.Ball.Renderer")
	if renderer and renderer.GetTargetPosition then
		local okPosition, position = pcall(renderer.GetTargetPosition, nil, near)
		if okPosition and typeof(position) == "Vector3" then
			local okVelocity, velocity = pcall(renderer.GetTargetVelocity, nil, near)
			Features.ballPosition = position
			Features.ballVelocity = (okVelocity and typeof(velocity) == "Vector3") and velocity or Vector3.zero
		end
	end
	return Features.ballPosition, Features.ballVelocity
end

---Authoritative ball state (the exact table the game uses for its own dive assist), read once per frame.
local function getBallMotion()
	if Features.motionFrame == Features.frame then
		return Features.motion
	end
	Features.motionFrame = Features.frame
	Features.motion = nil
	local renderer = requireModule("Client.Gameplay.Ball.Renderer")
	if renderer and renderer.GetAuthoritativeMovementState then
		local ok, state = pcall(renderer.GetAuthoritativeMovementState)
		if ok and typeof(state) == "table" and typeof(state.Position) == "Vector3" then
			Features.motion = state
		end
	end
	return Features.motion
end

---User id of whoever holds the ball (bots have negative ids), nil when the ball is free. Read once per frame.
local function getBallOwnerId()
	if Features.ownerFrame == Features.frame then
		return Features.ownerId
	end
	Features.ownerFrame = Features.frame
	Features.ownerId = nil
	local renderer = requireModule("Client.Gameplay.Ball.Renderer")
	if not renderer then
		return nil
	end
	if renderer.GetBallOwnedBy then
		local ok, owned = pcall(renderer.GetBallOwnedBy, localPlayer.UserId)
		if ok and owned then
			Features.ownerId = localPlayer.UserId
			return Features.ownerId
		end
	end
	if renderer.GetOwnedUserId then
		local ok, userId = pcall(renderer.GetOwnedUserId)
		if ok and userId then
			Features.ownerId = userId
		end
	end
	return Features.ownerId
end

---Is this player on my team (team names are cached by the slow tick).
local function isTeammate(player)
	local mine, theirs = Features.myTeam, Features.teams[player]
	return mine ~= nil and mine == theirs
end

---Team name of a player as the game sees it.
local function readTeamName(player)
	local actorTeams = requireModule("Client.Gameplay.ActorTeams")
	if actorTeams and actorTeams.GetActorTeamName then
		local ok, name = pcall(actorTeams.GetActorTeamName, player)
		if ok and name then
			return name
		end
	end
	return player.Team and player.Team.Name or nil
end

---Is a character an opponent (bots count as opponents in Practice, where everyone shares one team).
local function isOpponentCharacter(character)
	local mine = Features.myTeam
	if mine == "Practice" then
		return character:GetAttribute("ActiveGoalkeeper") ~= true
	end
	local actorTeams = requireModule("Client.Gameplay.ActorTeams")
	if actorTeams and actorTeams.GetCharacterTeamName then
		local ok, team = pcall(actorTeams.GetCharacterTeamName, character)
		if ok and team and mine then
			return team ~= mine
		end
	end
	return true
end

---Find every goal part, goal mesh and goalkeeper zone (every few seconds).
local function scanGoals()
	if os.clock() - Features.lastGoalScan < 3 then
		return
	end
	Features.lastGoalScan = os.clock()
	local goals, meshes, zones = {}, {}, {}
	local map = workspace:FindFirstChild("Map")
	local data = map and map:FindFirstChild("Data")
	local lobby = workspace:FindFirstChild("Lobby")
	local practice = lobby and lobby:FindFirstChild("Practice")
	for _, folder in ipairs({ data, practice and practice:FindFirstChild("Goals") }) do
		if folder then
			for _, descendant in ipairs(folder:GetDescendants()) do
				if descendant:IsA("BasePart") then
					if descendant.Name == "Goal" then
						table.insert(goals, descendant)
					elseif descendant.Name == "GoalMesh" then
						table.insert(meshes, descendant)
					end
				end
			end
		end
	end
	for _, zone in ipairs({
		data and data:FindFirstChild("Team1") and data.Team1:FindFirstChild("Goalkeeper"),
		data and data:FindFirstChild("Team2") and data.Team2:FindFirstChild("Goalkeeper"),
		practice and practice:FindFirstChild("Goalkeeper"),
	}) do
		if zone and zone:IsA("BasePart") then
			table.insert(zones, zone)
		end
	end
	Features.goals, Features.meshes, Features.zones = goals, meshes, zones
end

---Slow tick: team names, the goal I defend, my zone and the opponents (not every frame).
local function refreshWorld()
	scanGoals()
	Features.myTeam = readTeamName(localPlayer)
	for _, player in ipairs(playersService:GetPlayers()) do
		Features.teams[player] = readTeamName(player)
	end

	local root = getRoot()
	if not root then
		return
	end

	-- The goal closest to me is the one I defend, the farthest one is the one I attack.
	local defended, attacked = nil, nil
	local nearest, farthest = math.huge, -math.huge
	for _, goal in ipairs(Features.goals) do
		if goal.Parent then
			local dist = (goal.Position - root.Position).Magnitude
			if dist < nearest then
				defended, nearest = goal, dist
			end
			if dist > farthest then
				attacked, farthest = goal, dist
			end
		end
	end
	Features.defendedGoal = defended
	Features.otherGoal = attacked ~= defended and attacked or nil

	local zone, zoneDist = nil, math.huge
	for _, candidate in ipairs(Features.zones) do
		if candidate.Parent then
			local dist = (candidate.Position - root.Position).Magnitude
			if dist < zoneDist then
				zone, zoneDist = candidate, dist
			end
		end
	end
	Features.zone = zone

	local entities = {}
	for _, player in ipairs(playersService:GetPlayers()) do
		local character = player.Character
		local playerRoot = character and character:FindFirstChild("HumanoidRootPart")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if player ~= localPlayer and playerRoot and humanoid and not isTeammate(player) then
			table.insert(entities, { Character = character, RootPart = playerRoot, Humanoid = humanoid, Player = player })
		end
	end
	local characters = workspace:FindFirstChild("Characters")
	local npcs = characters and characters:FindFirstChild("NPCs")
	if npcs then
		for _, npc in ipairs(npcs:GetChildren()) do
			local npcRoot = npc:FindFirstChild("HumanoidRootPart")
			local humanoid = npc:FindFirstChildOfClass("Humanoid")
			if npcRoot and humanoid and isOpponentCharacter(npc) then
				table.insert(entities, { Character = npc, RootPart = npcRoot, Humanoid = humanoid, Player = nil })
			end
		end
	end
	Features.entities = entities
end

---Goal mouth geometry seen from a point (front face plane and lateral axis).
local function getGoalGeometry(goal, fromPosition)
	local toward = Vector3.new(fromPosition.X - goal.Position.X, 0, fromPosition.Z - goal.Position.Z)
	if toward.Magnitude < 0.001 then
		return nil
	end
	toward = toward.Unit
	local lateral = (-toward):Cross(Vector3.new(0, 1, 0))
	local cframe, size = goal.CFrame, goal.Size
	local right, look = cframe.RightVector, cframe.LookVector
	local halfWidth = math.abs(lateral:Dot(right)) * size.X * 0.5 + math.abs(lateral:Dot(look)) * size.Z * 0.5
	local halfDepth = math.abs(toward:Dot(right)) * size.X * 0.5 + math.abs(toward:Dot(look)) * size.Z * 0.5
	return {
		planePoint = goal.Position + toward * halfDepth,
		normal = toward,
		lateral = lateral,
		halfWidth = halfWidth,
		center = goal.Position,
		bottomY = goal.Position.Y - size.Y * 0.5,
		topY = goal.Position.Y + size.Y * 0.5,
	}
end

---Is a point inside a goalkeeper zone.
local function inZone(zone, position, margin)
	margin = margin or 0
	local relative = zone.CFrame:PointToObjectSpace(position)
	local half = zone.Size * 0.5
	return math.abs(relative.X) <= half.X + margin and math.abs(relative.Z) <= half.Z + margin and math.abs(relative.Y) <= math.max(half.Y, 1) + 15
end

---Dive direction name for a world direction, using the camera like the game does.
local function getDiveName(worldDirection)
	local camera = workspace.CurrentCamera
	local root = getRoot()
	local look = camera and camera.CFrame.LookVector or (root and root.CFrame.LookVector)
	if not look then
		return "F", 1
	end
	local forward = Vector3.new(look.X, 0, look.Z)
	if forward.Magnitude < 0.001 then
		return "F", 1
	end
	forward = forward.Unit
	local right = Vector3.new(-forward.Z, 0, forward.X)
	local angle = math.deg(math.atan2(worldDirection:Dot(right), worldDirection:Dot(forward)))
	local index = math.floor(((angle + 22.5) % 360) / 45) + 1
	return DIRECTION_NAMES[index], worldDirection:Dot(forward)
end

---Dive direction name for the settings (Auto, Left / Right, Forward Only). Backward dives do not exist:
---a backward direction is turned into a sideways dive.
local function chooseDirection(worldDirection)
	local raw = getDiveName(worldDirection)
	local mode = getValue("GK Dive Directions", "Auto")
	if mode == "Forward Only" then
		return "F"
	end
	if raw == "LB" then
		raw = "L"
	elseif raw == "RB" then
		raw = "R"
	elseif raw == "B" then
		local camera = workspace.CurrentCamera
		local look = camera and camera.CFrame.LookVector or Vector3.new(0, 0, -1)
		raw = worldDirection:Dot(Vector3.new(-look.Z, 0, look.X)) >= 0 and "R" or "L"
	end
	if mode == "Left / Right" then
		local side = string.sub(raw, 1, 1)
		if side == "L" or side == "R" then
			return side
		end
	end
	return raw
end

---Patch a game function and remember how to restore it.
local function patch(path, name, factory)
	local module = requireModule(path)
	if not (module and typeof(module[name]) == "function") then
		say("missing " .. path .. "." .. name)
		return false
	end
	pcall(setreadonly, module, false)
	local original = module[name]
	module[name] = factory(original)
	table.insert(Features.restores, function()
		module[name] = original
	end)
	return true
end

---Force the dive direction of the game's own dive while an auto dive is running.
local function installDivePatch()
	patch("Modules.Actions.GoalkeeperDive", "GetDirectionChoice", function(original)
		return function(...)
			if Features.forcedChoice and os.clock() < Features.forceUntil then
				return Features.forcedChoice
			end
			return original(...)
		end
	end)
end

---While an aimed dive runs, the game gets the aimed direction instead of re-reading the camera every frame.
local function installDirectionPatch()
	patch("Modules.Actions.GoalkeeperDive", "GetWorldDirection", function(original)
		return function(choice, cameraCFrame, fallback)
			local forced = Features.forcedDirection
			if forced and os.clock() < Features.forcedDirectionUntil then
				return forced
			end
			return original(choice, cameraCFrame, fallback)
		end
	end)
end

---Run the game's own dive (the same function the Dive key calls).
local function performDive(name)
	local role = requireModule("Client.Gameplay.Player.GoalkeeperRole")
	local dive = requireModule("Modules.Actions.GoalkeeperDive")
	if not (role and role.Dive and dive and dive.GetDirectionChoiceByName) then
		return false
	end
	Features.forcedChoice = dive.GetDirectionChoiceByName(name)
	Features.forceUntil = os.clock() + 0.3
	setthreadidentity(2)
	local ok, result = pcall(role.Dive)
	setthreadidentity(8)
	Features.forcedChoice = nil
	return ok and result ~= false
end

---Move the character with the game's own move command.
local function setMove(direction)
	local character = localPlayer.Character
	if not character then
		return
	end
	local move = Vector3.new(direction.X, 0, direction.Z)
	if move.Magnitude > 0 then
		move = move.Unit
	end
	Features.moving = move.Magnitude > 0
	local controllers = requireModule("Modules.Characters.CharacterControllers")
	if controllers and controllers.SetMoveCommand and pcall(controllers.SetMoveCommand, character, move) then
		return
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid:Move(move, false)
	end
end

---Stop the movement we started.
local function stopMove()
	if Features.moving then
		setMove(Vector3.zero)
	end
end

---Press and release a key (the game window must be focused).
local function tapKey(code)
	if not keypress or (isrbxactive and not isrbxactive()) then
		return false
	end
	task.spawn(function()
		keypress(code)
		task.wait(0.06)
		keyrelease(code)
	end)
	return true
end

---Cooldown gate per action name.
local function ready(name, seconds)
	local now = os.clock()
	if (Features.cooldowns[name] or 0) > now then
		return false
	end
	Features.cooldowns[name] = now + seconds
	return true
end

---Jump straight up with the Space key (the game's jump command when the key cannot be pressed).
local function performJump()
	if tapKey(KEY_SPACE) then
		return true
	end
	local character = localPlayer.Character
	if not character then
		return false
	end
	local controllers = requireModule("Modules.Characters.CharacterControllers")
	if controllers and controllers.SetJumpCommand and pcall(controllers.SetJumpCommand, character, true) then
		task.delay(0.12, function()
			pcall(controllers.SetJumpCommand, character, false)
		end)
		return true
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.Jump = true
		return true
	end
	return false
end

---Fixed goal frame (it does not move with the ball): the front face plane, the line of the goal and the field side.
local function getGoalFrame(goal, zone)
	local cframe, size = goal.CFrame, goal.Size
	local horizontal = {}
	for _, axis in ipairs({ { cframe.RightVector, size.X }, { cframe.UpVector, size.Y }, { cframe.LookVector, size.Z } }) do
		local flat = Vector3.new(axis[1].X, 0, axis[1].Z)
		if flat.Magnitude > 0.5 then
			table.insert(horizontal, { flat.Unit, axis[2] })
		end
	end
	if #horizontal < 2 then
		return nil
	end
	table.sort(horizontal, function(a, b)
		return a[2] > b[2]
	end)
	local widthAxis, width = horizontal[1][1], horizontal[1][2]
	local depthAxis, depth = horizontal[2][1], horizontal[2][2]
	-- The normal points from the goal to the field: towards my zone, or the other goal.
	local reference = zone and (zone.Position - goal.Position) or (Features.otherGoal and (Features.otherGoal.Position - goal.Position)) or depthAxis
	local normal = depthAxis:Dot(Vector3.new(reference.X, 0, reference.Z)) >= 0 and depthAxis or -depthAxis
	local planePoint = goal.Position + normal * (depth * 0.5)
	-- Center on the goal mesh (the visible net) when there is one next to the goal.
	local mesh, meshDistance = nil, 40
	for _, candidate in ipairs(Features.meshes) do
		if candidate.Parent then
			local distance = (candidate.Position - goal.Position).Magnitude
			if distance < meshDistance then
				mesh, meshDistance = candidate, distance
			end
		end
	end
	if mesh then
		planePoint = planePoint + widthAxis * (mesh.Position - goal.Position):Dot(widthAxis)
	end
	return {
		planePoint = planePoint,
		normal = normal,
		lateral = widthAxis,
		halfWidth = width * 0.5,
		center = goal.Position,
		bottomY = goal.Position.Y - size.Y * 0.5,
		topY = goal.Position.Y + size.Y * 0.5,
	}
end

---Seconds before the ball arrives at which the dive has to start: the time the game's own dive curve needs to
---cover the distance (a far dive is slow at the end), plus the delay of the connection and a small safety margin.
local function getDiveLead(distance)
	local dive = requireModule("Modules.Actions.GoalkeeperDive")
	local total = dive and dive.Constants and dive.Constants.Distance or 20
	if dive and dive.GetDistance then
		local ok, tuned = pcall(dive.GetDistance, localPlayer.Character)
		if ok and typeof(tuned) == "number" and tuned > 0 then
			total = tuned
		end
	end
	local needed = math.clamp(distance - DIVE_CONTACT_REACH, 0, total * 0.98)
	local seconds = 0.2
	if dive and dive.GetCurveSecondsForTravel then
		local ok, value = pcall(dive.GetCurveSecondsForTravel, needed, total)
		if ok and typeof(value) == "number" then
			seconds = value
		end
	end
	local latency = 0.05 + math.clamp(localPlayer:GetNetworkPing(), 0, 0.3) * 0.5
	return math.clamp(seconds + latency + DIVE_SAFETY_SECONDS, DIVE_MIN_LEAD, DIVE_MAX_LEAD)
end

---Auto goalkeeper: predict the ball with the game's own physics, then jump or dive in time.
---It only acts while the ball is inside my goalkeeper zone, so very far shots are left alone.
---A ball that goes over me, or a little to my sides, is saved with a jump that leans towards the ball.
local function stepGoalkeeper(root)
	local state = getBallMotion()
	local goal = Features.defendedGoal
	if not (state and goal) then
		return
	end
	local velocity = state.Velocity or Vector3.zero
	if velocity.Magnitude < MIN_SHOT_SPEED then
		return
	end
	local shotId = state.StartedAt or state.UpdatedAt
	if Features.divedFor == shotId then
		return
	end
	-- Only act when the ball is inside my goalkeeper zone.
	local zone = Features.zone
	if zone and not inZone(zone, state.Position, ZONE_REACT_MARGIN) then
		return
	end
	-- Shots from my own team are not saved.
	local kicker = state.LastKickerUserId and getPlayerById(state.LastKickerUserId)
	if kicker == localPlayer or (kicker and isTeammate(kicker)) then
		return
	end
	if getValue("GK Detection Distance", 120) < (state.Position - root.Position).Magnitude then
		return
	end
	local prediction = requireModule("Modules.Gameplay.GoalkeeperPrediction")
	local geometry = getGoalGeometry(goal, state.Position)
	if not (prediction and geometry) then
		return
	end
	-- The ball has to be moving towards the goal.
	if velocity:Dot(geometry.normal) > -5 then
		return
	end

	-- Where the ball crosses the goal line.
	local okTime, flightTime = pcall(prediction.GetPlaneTime, state, geometry.planePoint, geometry.normal, 0.001)
	if not okTime or typeof(flightTime) ~= "number" then
		return
	end
	local okPosition, crossing = pcall(prediction.GetBallPositionAtTime, state, flightTime)
	if not okPosition or typeof(crossing) ~= "Vector3" then
		return
	end
	-- Only shots that end inside the goal mouth.
	local lateral = (crossing - geometry.center):Dot(geometry.lateral)
	local tolerance = getValue("Dive Tolerance", 1)
	if math.abs(lateral) > geometry.halfWidth + 2 + tolerance then
		return
	end
	if crossing.Y > geometry.topY + 1 or crossing.Y < geometry.bottomY - 3 then
		return
	end

	-- Where the ball passes my own position (I stand a few studs out of the goal line, so this is earlier).
	local passTime, passing
	local okPass, timeAtMe = pcall(prediction.GetPlaneTime, state, root.Position, geometry.normal, 0.001)
	if okPass and typeof(timeAtMe) == "number" then
		local okAt, position = pcall(prediction.GetBallPositionAtTime, state, timeAtMe)
		if okAt and typeof(position) == "Vector3" then
			passTime, passing = timeAtMe, position
		end
	end
	local target = passing or crossing
	local targetTime = passTime or flightTime
	local toTarget = target - root.Position
	local side = math.abs(toTarget:Dot(geometry.lateral))
	local height = toTarget.Y

	-- The closer the opponent with the ball (or the ball itself), the sooner and the later the keeper may act.
	local sinceCarrier = os.clock() - (Features.carrierSeenAt or -math.huge)
	local reference = sinceCarrier < 0.8 and Features.carrierDistance or (state.Position - root.Position).Magnitude
	local urgency = math.clamp((URGENCY_FAR - reference) / (URGENCY_FAR - URGENCY_NEAR), 0, 1)

	local jumpOnly = getValue("GK Dive Directions", "Auto") == "Jump Only"
	-- Over my head or a little to my sides: always a jump. Straight at my body at chest height or above too.
	local overhead = height >= JUMP_MIN_HEIGHT and height <= JUMP_MAX_HEIGHT and side <= JUMP_MAX_SIDE
	local headOn = side <= HEAD_ON_SIDE and height >= HEAD_ON_MIN_HEIGHT and height <= JUMP_MAX_HEIGHT
	local wantsJump = overhead or headOn or (jumpOnly and side <= JUMP_MAX_SIDE)

	-- The dive is decided with the goal line crossing.
	local flatToCrossing = Vector3.new(crossing.X - root.Position.X, 0, crossing.Z - root.Position.Z)
	local diveHeight = crossing.Y - root.Position.Y
	if not wantsJump then
		-- Jump Only never dives.
		if jumpOnly then
			return
		end
		-- A high ball that is not above me needs an air dive (or the jump setting) to be reachable.
		if diveHeight > 5 and not getValue("GK Air Dives", false) and not getValue("GK Jump Saves", false) then
			return
		end
	end

	-- Seconds left. A jump is late, a far dive starts early.
	local serverNow = getServerTime()
	local timeLeft = (wantsJump and targetTime or flightTime) - (serverNow - (state.UpdatedAt or serverNow))
	local extra = (getValue("GK Wait Lookahead (ms)", 80) + getValue("GK Input Lead (ms)", 0)) / 1000
	local lookahead
	if wantsJump then
		lookahead = JUMP_LEAD_SECONDS + extra
	else
		lookahead = getDiveLead(flatToCrossing.Magnitude) + extra
	end
	lookahead = lookahead + urgency * URGENCY_EXTRA_LEAD
	if timeLeft > lookahead or timeLeft < -(0.15 + urgency * 0.15) then
		return
	end

	-- Friend check: do not act when a teammate is about to play the ball (there is no time for it when the shot is close).
	if getValue("GK Friend Check", false) and urgency < 0.6 then
		for _, player in ipairs(playersService:GetPlayers()) do
			local playerRoot = getPlayerRoot(player)
			if player ~= localPlayer and playerRoot and isTeammate(player) and (playerRoot.Position - state.Position).Magnitude < 8 then
				return
			end
		end
	end

	local now = os.clock()
	if wantsJump then
		if now - Features.lastJump < JUMP_REPEAT_SECONDS then
			return
		end
		if performJump() then
			Features.lastJump = now
			Features.divedFor = shotId
			-- Lean towards the ball while in the air, so the jump goes to where the ball passes.
			local lean = Vector3.new(toTarget.X, 0, toTarget.Z)
			if lean.Magnitude > 1 then
				Features.jumpMoveDirection = lean
				Features.jumpMoveUntil = now + JUMP_LEAN_SECONDS
			end
			say(string.format("jump (time left %.2f, %.1f above me, %.1f to the side, leaning %s)", timeLeft, height, side, lean.Magnitude > 1 and "yes" or "no"))
		end
		return
	end

	-- A ball that already reaches my body needs no dive.
	if flatToCrossing.Magnitude < 2 + tolerance then
		return
	end
	if now - Features.lastDive < DIVE_REPEAT_SECONDS or now - Features.lastAttempt < 0.01 then
		return
	end
	Features.lastAttempt = now

	local name = chooseDirection(flatToCrossing.Unit)
	if performDive(name) then
		Features.divedFor = shotId
		Features.lastDive = os.clock()
		say(string.format("dive %s (time left %.2f, crossing offset %.1f, height %.1f)", name, timeLeft, lateral, diveHeight))
	end
end

---Clamp a point so it stays inside my goalkeeper zone.
local function clampToZone(zone, point)
	if not zone or inZone(zone, point) then
		return point
	end
	local relative = zone.CFrame:PointToObjectSpace(point)
	local half = zone.Size * 0.5
	relative = Vector3.new(math.clamp(relative.X, -half.X + 1, half.X - 1), relative.Y, math.clamp(relative.Z, -half.Z + 1, half.Z - 1))
	return zone.CFrame:PointToWorldSpace(relative)
end

---Furthest distance in front of the goal line that is still inside my goalkeeper zone.
local function getZoneDepth(zone, geometry)
	if not zone then
		return POSITION_MAX_DEPTH
	end
	local right, look = zone.CFrame.RightVector, zone.CFrame.LookVector
	local halfDepth = math.abs(geometry.normal:Dot(right)) * zone.Size.X * 0.5 + math.abs(geometry.normal:Dot(look)) * zone.Size.Z * 0.5
	local centerDistance = (zone.Position - geometry.planePoint):Dot(geometry.normal)
	return centerDistance + halfDepth
end

---Where the keeper should stand: centered on the goal, shifted a little to the side of the ball,
---a few studs out of the goal line and always inside the zone.
local function getKeeperTarget(root, ballPosition, frame, zone)
	local halfPost = math.max(frame.halfWidth - 2, 3)
	local planePoint, normal, lateral = frame.planePoint, frame.normal, frame.lateral
	local maxDepth = math.max(math.min(POSITION_MAX_DEPTH, getZoneDepth(zone, frame) - 2), POSITION_MIN_DEPTH)
	local depth = POSITION_HOME_DEPTH
	local shift = 0
	if ballPosition then
		local ballNormal = (ballPosition - planePoint):Dot(normal)
		local ballLateral = (ballPosition - planePoint):Dot(lateral)
		-- A little further out when the ball is close, a little closer when it is far (8 to 10 studs).
		depth = math.clamp(9 + (60 - ballNormal) * 0.02, 8, 10)
		local factor = getValue("GK Angle Cover", false) and POSITION_SHIFT_COVER or POSITION_SHIFT
		shift = math.clamp(ballLateral * factor, -halfPost * POSITION_SHIFT_LIMIT, halfPost * POSITION_SHIFT_LIMIT)
	end
	depth = math.clamp(depth, POSITION_MIN_DEPTH, maxDepth)
	local target = planePoint + lateral * shift + normal * depth
	return clampToZone(zone, Vector3.new(target.X, root.Position.Y, target.Z))
end

---Auto GK positioning: always stand in the middle of the goal, leaning towards the ball.
local function stepPositioning(root)
	if not getValue("Auto GK Positioning", false) then
		return false
	end
	local manual = getValue("GK Manual Override", false)
		and (userInputService:IsKeyDown(Enum.KeyCode.A) or userInputService:IsKeyDown(Enum.KeyCode.D) or userInputService:IsKeyDown(Enum.KeyCode.W) or userInputService:IsKeyDown(Enum.KeyCode.S))
	if manual then
		return false
	end
	local goal = Features.defendedGoal
	local zone = Features.zone
	local frame = goal and getGoalFrame(goal, zone)
	if not (frame and zone) then
		return false
	end
	local ballPosition = getBallState()
	local target = getKeeperTarget(root, ballPosition, frame, zone)
	local delta = Vector3.new(target.X - root.Position.X, 0, target.Z - root.Position.Z)
	-- A dead zone while standing and a smaller one while moving keeps the keeper from shaking.
	local deadZone = Features.positioning and 0.8 or 1.8
	if delta.Magnitude < deadZone then
		Features.positioning = false
		stopMove()
		return true
	end
	Features.positioning = true
	setMove(delta)
	return true
end

---Keeper movement: only while I am inside my zone, and never during a dive or a jump.
local function stepKeeperMovement(root)
	local zone = Features.zone
	if not zone or not inZone(zone, root.Position) then
		return false
	end
	local now = os.clock()
	if now - Features.lastDive < DIVE_RECOVERY_SECONDS or now - Features.lastJump < 0.6 then
		return false
	end
	return stepPositioning(root)
end

---Input table for a game action, built from the player's own key binding.
local function getInput(action)
	local keybinds = requireModule("Modules.Gameplay.Keybinds")
	if not (keybinds and keybinds.Get) then
		return nil
	end
	local ok, bind = pcall(keybinds.Get, action)
	if not ok or not bind then
		return nil
	end
	return {
		KeyCode = bind.KeyCodes and bind.KeyCodes[1] or Enum.KeyCode.Unknown,
		UserInputType = bind.InputTypes and bind.InputTypes[1] or Enum.UserInputType.Keyboard,
		UserInputState = Enum.UserInputState.Begin,
	}
end

---Random value between two sliders (the delay of the dribble and the tackle).
local function randomDelay(minName, maxName)
	local low, high = getValue(minName, 0), getValue(maxName, 0)
	if high < low then
		low, high = high, low
	end
	return low + (high - low) * math.random()
end

---Opponents (players and bots) inside a range of a point.
local function getEntitiesInRange(origin, range, players, npcs)
	local list = {}
	for _, entity in ipairs(Features.entities) do
		local root = entity.RootPart
		local wanted = (entity.Player ~= nil and players) or (entity.Player == nil and npcs)
		if wanted and root.Parent and entity.Humanoid.Health > 0 and (root.Position - origin).Magnitude <= range then
			table.insert(list, entity)
		end
	end
	return list
end

---Does the local player hold the ball.
local function iOwnBall()
	local renderer = requireModule("Client.Gameplay.Ball.Renderer")
	if not (renderer and renderer.GetBallOwnedBy) then
		return false
	end
	local ok, owned = pcall(renderer.GetBallOwnedBy, localPlayer.UserId)
	return ok and owned ~= nil and owned ~= false
end

---Ball id and state of the match ball (or the nearest practice ball).
local function getMatchBall()
	local renderer = requireModule("Client.Gameplay.Ball.Renderer")
	if not renderer then
		return nil
	end
	local okId, ballId = pcall(renderer.GetMatchBallId)
	if okId and ballId then
		local okState, state = pcall(renderer.GetAuthoritativeMovementState)
		if okState and state then
			return ballId, state
		end
	end
	local misc = workspace:FindFirstChild("Misc")
	local visuals = misc and misc:FindFirstChild("Visuals")
	local root = getRoot()
	local position = root and root.Position or workspace.CurrentCamera.CFrame.Position
	local closest, distance = nil, math.huge
	if visuals then
		for _, part in ipairs(visuals:GetChildren()) do
			local id = part.Name:match("^ClientBall_(.+)$")
			if id and part:IsA("BasePart") then
				local magnitude = (part.Position - position).Magnitude
				if magnitude < distance then
					closest, distance = id, magnitude
				end
			end
		end
	end
	if closest then
		local ok, state = pcall(renderer.GetMovementState, closest)
		return closest, ok and state or nil
	end
	return nil
end

---Entity that holds the main match ball.
local function getCarrier()
	local renderer = requireModule("Client.Gameplay.Ball.Renderer")
	if not (renderer and renderer.GetMainMatchOwnerUserId) then
		return nil
	end
	local ok, userId = pcall(renderer.GetMainMatchOwnerUserId)
	if not ok or not userId then
		return nil
	end
	for _, entity in ipairs(Features.entities) do
		local id = entity.Player and entity.Player.UserId or entity.Character:GetAttribute("UserId")
		if id == userId then
			return entity
		end
	end
	return nil
end

---Move the character with a direction the game keeps for 0.2 seconds (the slide reads it when it starts).
local function moveCharacter(direction, facing)
	local character = localPlayer.Character
	local controllers = requireModule("Modules.Characters.CharacterControllers")
	if not (character and controllers and controllers.SetMoveCommand) then
		return
	end
	local command = Features.moveCommand
	command.direction = direction
	command.facing = facing or (direction.Magnitude > 0.01 and direction or nil)
	command.expiry = os.clock() + 0.2
	pcall(controllers.SetMoveCommand, character, direction, command.facing, false)
end

---Keep the direction of moveCharacter as the move command while it has not expired.
local function installMovePatch()
	patch("Modules.Characters.CharacterControllers", "GetMoveCommand", function(original)
		return function(character, ...)
			local command = Features.moveCommand
			if character == localPlayer.Character and command.direction and os.clock() < command.expiry then
				return command.direction
			end
			return original(character, ...)
		end
	end)
end

---Direction an opponent is sliding in, sampled from how his root moves.
local function getSlideDirection(entity, elapsed, slideTackle)
	local position = entity.RootPart.Position * Vector3.new(1, 0, 1)
	local main = elapsed >= slideTackle.Constants.StartupDashHandoffSeconds
	local sample = Features.slides[entity.Character]
	if not sample or sample.Main ~= main then
		Features.slides[entity.Character] = { Position = position, Main = main, Direction = sample and sample.Direction or nil }
		return sample and sample.Direction or nil
	end
	local step = position - sample.Position
	if step.Magnitude >= 0.3 then
		local blend = sample.Direction and (sample.Direction + step.Unit) or step.Unit
		sample.Direction = blend.Magnitude > 0.01 and blend.Unit or step.Unit
		sample.Position = position
	end
	return sample.Direction
end

---Seconds until an opponent's slide lands on me, nil when it will not.
local function getImpact(entity, elapsed, localPosition, localVelocity, slideTackle, hitboxes)
	local forward = getSlideDirection(entity, elapsed, slideTackle)
	if not forward then
		return nil
	end
	local opens = slideTackle.Constants.HitboxDelaySeconds
	local closes = opens + slideTackle.Constants.HitboxSeconds
	local fakeCheck = getValue("Fake Check", true)
	if fakeCheck and elapsed > closes then
		return nil
	end
	local travelled = slideTackle.GetTravel(elapsed)
	local size = hitboxes.SlideTackle.Size * 0.5
	local center = hitboxes.SlideTackle.CFrameOffset.Position
	for index = 0, 20 do
		local step = index * 0.025
		if not fakeCheck or (elapsed + step >= opens and elapsed + step <= closes) then
			local ahead = entity.RootPart.Position + forward * (slideTackle.GetTravel(elapsed + step) - travelled)
			local offset = CFrame.lookAt(ahead, ahead + forward):PointToObjectSpace(localPosition + localVelocity * step) - center
			if math.abs(offset.X) <= size.X and math.abs(offset.Y) <= size.Y and math.abs(offset.Z) <= size.Z then
				return step
			end
		end
	end
	return nil
end

---The opponent whose slide reaches me first.
local function getTackler(localPosition, localVelocity, slideTackle, hitboxes)
	local now = workspace:GetServerTimeNow()
	local best, soonest
	for _, entity in ipairs(getEntitiesInRange(localPosition, getValue("Dribble Range", 22), true, true)) do
		local okSliding, sliding = pcall(slideTackle.GetSlidingUntil, entity.Character)
		if okSliding and sliding and sliding > now and not entity.Character:GetAttribute("Ragdolled") then
			local animator = getValue("Animation Check", true) and entity.Humanoid:FindFirstChildOfClass("Animator") or nil
			local playing = animator == nil
			if animator then
				for _, track in ipairs(animator:GetPlayingAnimationTracks()) do
					if track.Animation and track.Animation.AnimationId == SLIDE_ANIMATION then
						playing = true
						break
					end
				end
			end
			if playing then
				local elapsed = now - (sliding - slideTackle.Constants.TotalMotionSeconds)
				local impact = getValue("Predict Impact", true) and getImpact(entity, elapsed, localPosition, localVelocity, slideTackle, hitboxes) or 0
				if impact and (not soonest or impact < soonest) then
					best, soonest = entity, impact
				end
			end
		end
	end
	return best, soonest
end

---An opponent winding up a kick that is lined up on me.
local function getKicker(localPosition, hitboxes)
	local aimFacing = requireModule("Modules.Actions.AimFacing")
	if not (aimFacing and aimFacing.GetFlatDirection) then
		return nil
	end
	local size = hitboxes.Kick.Size * 0.5
	local center = hitboxes.Kick.CFrameOffset.Position
	for _, entity in ipairs(getEntitiesInRange(localPosition, getValue("Dribble Kick Range", 18), true, true)) do
		local animator = entity.Humanoid:FindFirstChildOfClass("Animator")
		local forward = animator and aimFacing.GetFlatDirection(entity.RootPart.CFrame.LookVector) or nil
		if forward then
			for _, track in ipairs(animator:GetPlayingAnimationTracks()) do
				local id = track.Animation and track.Animation.AnimationId
				local wound = KICK_ANIMATIONS[id] and track.Length > 0.01 and track.TimePosition / track.Length or 0
				if wound >= getValue("Dribble Kick Charge", 100) / 100 then
					local ahead = entity.RootPart.Position + entity.RootPart.AssemblyLinearVelocity * Vector3.new(1, 0, 1) * 0.12
					local offset = CFrame.lookAt(ahead, ahead + forward):PointToObjectSpace(localPosition) - center
					if math.abs(offset.X) <= size.X + 1 and math.abs(offset.Y) <= size.Y + 1 and math.abs(offset.Z) <= size.Z + 1 then
						return entity
					end
				end
			end
		end
	end
	return nil
end

---Auto dribble: dodge the moment an opponent slides at me (or winds up a kick) while I hold the ball.
local function stepAutoDribble(root)
	if not getValue("Auto Dribble", false) or os.clock() < Features.nextDribble then
		return
	end
	local character = localPlayer.Character
	local dodge = requireModule("Modules.Actions.Dodge")
	local dodgeInput = requireModule("Client.Gameplay.Actions.Dodge")
	local slideTackle = requireModule("Modules.Actions.SlideTackle")
	local hitboxes = requireModule("Modules.Gameplay.HitboxSettings")
	if not (character and dodge and dodgeInput and slideTackle and hitboxes) or not iOwnBall() then
		return
	end
	local okDribbling, dribbling = pcall(dodge.IsDribbling, character)
	if okDribbling and dribbling then
		return
	end

	local localPosition = root.Position
	local localVelocity = root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)
	local tackler, impact = getTackler(localPosition, localVelocity, slideTackle, hitboxes)
	if tackler then
		if getValue("Predict Impact", true) and impact > getValue("Dribble Lead", 0.3) + math.clamp(localPlayer:GetNetworkPing(), 0, 0.4) then
			return
		end
	elseif not (getValue("Kick Check", true) and getKicker(localPosition, hitboxes)) then
		return
	end

	local input = getInput("Dribble")
	if not input then
		return
	end
	Features.nextDribble = os.clock() + dodge.Constants.CooldownSeconds + randomDelay("Dribble Delay Min", "Dribble Delay Max")
	pcall(dodgeInput.HandleInputBegan, input, false)
end

---Direction I am running in, or where the camera looks when I stand still.
local function getTackleAim(root, humanoid, slideTackle)
	local moving = humanoid.MoveDirection * Vector3.new(1, 0, 1)
	if moving.Magnitude > 0.05 then
		return moving.Unit
	end
	local camera = workspace.CurrentCamera
	local look = camera.CFrame.LookVector * Vector3.new(1, 0, 1)
	if look.Magnitude > 0.01 then
		return look.Unit
	end
	return slideTackle.GetFlatForward(root)
end

---The opponent to tackle: the one who holds the ball (ball check) inside the range and the angle.
local function getTackleTarget(localPosition, root, humanoid, dodge, slideTackle)
	local _, state = getMatchBall()
	local carrier = getCarrier()
	local aim, limit = getTackleAim(root, humanoid, slideTackle), math.cos(math.rad(math.min(getValue("Tackle Angle", 180), 180)))
	local ballCheck = getValue("Tackle Ball Check", true)
	local closest, distance = nil, math.huge
	local renderer = requireModule("Client.Gameplay.Ball.Renderer")

	for _, entity in ipairs(getEntitiesInRange(localPosition, getValue("Tackle Range", 28), getValue("Tackle Players", true), getValue("Tackle NPCs", true))) do
		local okDribbling, dribbling = pcall(dodge.IsDribbling, entity.Character)
		if okDribbling and dribbling then
			Features.dribbles[entity.Character] = os.clock()
		end
		local flat = (entity.RootPart.Position - localPosition) * Vector3.new(1, 0, 1)
		if not (flat.Magnitude > 0.01 and flat.Unit:Dot(aim) < limit) then
			if not ballCheck then
				return entity, state
			end
			if entity == carrier then
				return entity, state
			end
			if entity.Player and renderer and renderer.GetBallOwnedBy then
				local ok, owned = pcall(renderer.GetBallOwnedBy, entity.Player.UserId)
				if ok and owned then
					return entity, state
				end
			end
			if state and not entity.Player then
				local magnitude = (entity.RootPart.Position - state.Position).Magnitude
				if magnitude < distance and magnitude <= 8 then
					closest, distance = entity, magnitude
				end
			end
		end
	end
	return closest, state
end

---Where the target will be when my slide can reach him.
local function getTackleContact(target, localPosition, slideTackle, hitboxes)
	local velocity = target.RootPart.AssemblyLinearVelocity * Vector3.new(1, 0, 1)
	local ahead = -hitboxes.SlideTackle.CFrameOffset.Z
	local slack = hitboxes.SlideTackle.Size.X * 0.5
	for index = 0, 12 do
		local step = slideTackle.Constants.HitboxDelaySeconds + index * 0.025
		local predicted = target.RootPart.Position + velocity * step
		local flat = (predicted - localPosition) * Vector3.new(1, 0, 1)
		if math.abs(flat.Magnitude - (slideTackle.GetTravel(step) + ahead)) <= slack then
			return step, predicted
		end
	end
	return nil
end

---Auto tackle: slide at the opponent who has the ball, when his dribble cannot save him.
local function stepAutoTackle(root, humanoid)
	if not getValue("Auto Tackle", false) or os.clock() < Features.nextTackle then
		return
	end
	local dodge = requireModule("Modules.Actions.Dodge")
	local slideTackle = requireModule("Modules.Actions.SlideTackle")
	local slideInput = requireModule("Client.Gameplay.Actions.SlideTackleInput")
	local hitboxes = requireModule("Modules.Gameplay.HitboxSettings")
	if not (dodge and slideTackle and slideInput and hitboxes) or iOwnBall() then
		return
	end

	local localPosition = root.Position
	local target, state = getTackleTarget(localPosition, root, humanoid, dodge, slideTackle)
	if not target then
		return
	end
	local ballCheck = getValue("Tackle Ball Check", true)
	if ballCheck and state and (state.Position - localPosition).Magnitude < (target.RootPart.Position - state.Position).Magnitude then
		return
	end
	local okDribbling, dribbling = pcall(dodge.IsDribbling, target.Character)
	if okDribbling and dribbling then
		return
	end

	-- Dodge check: hold the tackle while his dribble is ready, unless he is already inside the safe range.
	local lastDribble = Features.dribbles[target.Character]
	if getValue("Tackle Dodge Check", true)
		and (not lastDribble or os.clock() - lastDribble > dodge.Constants.CooldownSeconds)
		and (target.RootPart.Position - localPosition).Magnitude > getValue("Tackle Safe Range", 12) then
		return
	end

	local _, predicted = getTackleContact(target, localPosition, slideTackle, hitboxes)
	if not predicted then
		return
	end
	local direction = (predicted - localPosition) * Vector3.new(1, 0, 1)
	local input = direction.Magnitude > 0.01 and getInput("Tackle") or nil
	if not input then
		return
	end

	direction = direction.Unit
	if getValue("Tackle Face Target", true) then
		root.CFrame = CFrame.lookAt(localPosition, localPosition + direction)
	end
	moveCharacter(direction)
	Features.nextTackle = os.clock() + slideTackle.Constants.CooldownSeconds + randomDelay("Tackle Delay Min", "Tackle Delay Max")
	pcall(slideInput.HandleInputBegan, input, false)
end

---Walk to a loose ball inside the magnet range (field players only, whatever the Goalkeeper tab says).
local function stepMagnet(root)
	if not getValue("Ball Magnet", false) then
		return false
	end
	if getBallOwnerId() ~= nil or amKeeper() then
		return false
	end
	local ballPosition = getBallState()
	if not ballPosition then
		return false
	end
	local flat = Vector3.new(ballPosition.X - root.Position.X, 0, ballPosition.Z - root.Position.Z)
	if flat.Magnitude > getValue("Ball Magnet Range", 12) then
		return false
	end
	if flat.Magnitude < 2 then
		stopMove()
		return true
	end
	setMove(flat)
	return true
end

---Is an opponent a valid tackle assist target.
local function isTackleable(entity)
	if not (entity.Humanoid.Health > 0 and entity.Character.Parent and entity.RootPart.Parent) then
		return false
	end
	if entity.Character:GetAttribute("Ragdolled") then
		return false
	end
	local dodge = requireModule("Modules.Actions.Dodge")
	if getValue("Assist Stop On Dribble", true) and dodge then
		local ok, dribbling = pcall(dodge.IsDribbling, entity.Character)
		if ok and dribbling then
			return false
		end
	end
	return true
end

---Seconds my slide needs to cover a distance.
local function getAssistContact(distance, slideTackle, hitboxes)
	local constants = slideTackle.Constants
	local ahead = -hitboxes.SlideTackle.CFrameOffset.Z
	for index = 0, 12 do
		local step = constants.HitboxDelaySeconds + index * 0.025
		if slideTackle.GetTravel(step) + ahead >= distance then
			return step
		end
	end
	return constants.HitboxDelaySeconds + constants.HitboxSeconds
end

---Where the target will be when the slide reaches him.
local function getAssistAimPoint(entity, elapsed, root, slideTackle, hitboxes)
	local position = entity.RootPart.Position
	local flat = (position - root.Position) * Vector3.new(1, 0, 1)
	local lead = math.max(getAssistContact(flat.Magnitude, slideTackle, hitboxes) - elapsed, 0)
	return position + entity.RootPart.AssemblyLinearVelocity * Vector3.new(1, 0, 1) * lead
end

---The opponent my slide should be aimed at (ball check, range and angle).
local function getAssistTarget(localPosition, direction)
	local _, state = getMatchBall()
	local renderer = requireModule("Client.Gameplay.Ball.Renderer")
	local closest, best = nil, math.cos(math.rad(math.min(getValue("Assist Angle", 180), 180)))
	for _, entity in ipairs(getEntitiesInRange(localPosition, getValue("Assist Range", 28), getValue("Assist Players", true), getValue("Assist NPCs", true))) do
		if isTackleable(entity) then
			local wanted = true
			if getValue("Assist Ball Check", true) then
				local carrying = false
				if entity.Player and renderer and renderer.GetBallOwnedBy then
					local ok, owned = pcall(renderer.GetBallOwnedBy, entity.Player.UserId)
					carrying = ok and owned ~= nil and owned ~= false
				end
				wanted = carrying or (state ~= nil and entity.Player == nil and (entity.RootPart.Position - state.Position).Magnitude <= 8)
			end
			if wanted then
				local flat = (entity.RootPart.Position - localPosition) * Vector3.new(1, 0, 1)
				local facing = flat.Magnitude > 0.01 and flat.Unit:Dot(direction) or -1
				if facing > best then
					closest, best = entity, facing
				end
			end
		end
	end
	return closest
end

---Tackle assist: aim the slides, steer them while they can be steered and turn the body onto the target.
local function installTackleAssist()
	patch("Modules.Actions.SlideTackle", "Run", function(original)
		return function(root, direction, options, ...)
			local assist = Features.assist
			if not (getValue("Tackle Assist", false) and root == getRoot() and typeof(direction) == "Vector3") then
				return original(root, direction, options, ...)
			end
			local slideTackle = requireModule("Modules.Actions.SlideTackle")
			local hitboxes = requireModule("Modules.Gameplay.HitboxSettings")
			if not (slideTackle and hitboxes and slideTackle.GetAssistApproachDirection) then
				return original(root, direction, options, ...)
			end
			assist.target, assist.start, assist.aim = getAssistTarget(root.Position, direction), os.clock(), nil
			local target = assist.target
			if not target then
				return original(root, direction, options, ...)
			end

			local aim = slideTackle.GetAssistApproachDirection(root, getAssistAimPoint(target, 0, root, slideTackle, hitboxes), 0, direction)
			assist.aim = aim
			local facing = aim * Vector3.new(1, 0, 1)
			if getValue("Assist Body Aim", true) and facing.Magnitude > 0.01 then
				root.CFrame = CFrame.lookAt(root.Position, root.Position + facing)
			end
			if getValue("Assist Steer", true) and typeof(options) == "table" and options.GetDirection then
				local oldGet = options.GetDirection
				options.GetDirection = function(...)
					local call = oldGet(...)
					if not (assist.target and assist.start and getRoot() and isTackleable(assist.target)) then
						return call
					end
					local elapsed = os.clock() - assist.start
					return slideTackle.GetAssistApproachDirection(root, getAssistAimPoint(assist.target, elapsed, root, slideTackle, hitboxes), elapsed, call)
				end
			end
			return original(root, aim, options, ...)
		end
	end)

	patch("Modules.Actions.ActionCommands", "SlideTackle", function(original)
		return function(...)
			local call = original(...)
			local aim = Features.assist.aim
			if aim and typeof(call) == "table" then
				call.AimDirection = aim
			end
			return call
		end
	end)
end

---Forget the assist target once its slide is over.
local function stepAssistCleanup()
	local assist = Features.assist
	if not (assist.target and assist.start) then
		return
	end
	local slideTackle = requireModule("Modules.Actions.SlideTackle")
	local constants = slideTackle and slideTackle.Constants
	if not constants or os.clock() - assist.start > constants.HitboxDelaySeconds + constants.HitboxSeconds or not getRoot() or not isTackleable(assist.target) then
		assist.target, assist.start, assist.aim = nil, nil, nil
	end
end

---Dive towards a point, but never more than 12 degrees away from the direction of the dive choice.
---That is the same amount the game's own dive assist may turn a dive, so the server accepts it.
local function performAimedDive(worldDirection)
	local dive = requireModule("Modules.Actions.GoalkeeperDive")
	local camera = workspace.CurrentCamera
	local flat = Vector3.new(worldDirection.X, 0, worldDirection.Z)
	if not (dive and dive.GetDirectionChoiceByName and camera) or flat.Magnitude < 0.01 then
		return performDive(chooseDirection(worldDirection))
	end
	flat = flat.Unit
	local name = getDiveName(flat)
	-- The direction of that choice, seen from the camera (the game combines the choice with the camera look).
	local look = Vector3.new(camera.CFrame.LookVector.X, 0, camera.CFrame.LookVector.Z)
	local choice = dive.GetDirectionChoiceByName(name)
	if look.Magnitude < 0.01 or not choice then
		return performDive(name)
	end
	look = look.Unit
	local right = Vector3.new(-look.Z, 0, look.X)
	local center = (look * choice.Forward + right * choice.Right)
	if center.Magnitude < 0.01 then
		return performDive(name)
	end
	center = center.Unit
	-- Turn from the choice direction towards the target, as far as 12 degrees.
	local angle = math.atan2(center.X * flat.Z - center.Z * flat.X, center.X * flat.X + center.Z * flat.Z)
	local turn = math.clamp(angle, -DIVE_MAX_YAW, DIVE_MAX_YAW)
	local cosine, sine = math.cos(turn), math.sin(turn)
	Features.forcedDirection = Vector3.new(center.X * cosine - center.Z * sine, 0, center.X * sine + center.Z * cosine)
	Features.forcedDirectionUntil = os.clock() + 1
	local result = performDive(name)
	if not result then
		Features.forcedDirection = nil
	end
	return result
end

---Opponent that holds the ball (only opponents are in the list).
local function getCarrierEntity()
	local ownerId = getBallOwnerId()
	if not ownerId or ownerId == localPlayer.UserId then
		return nil
	end
	for _, entity in ipairs(Features.entities) do
		local id = entity.Player and entity.Player.UserId or entity.Character:GetAttribute("UserId")
		if id == ownerId then
			return entity
		end
	end
	return nil
end

---Goalkeeper pressure: dive at the opponent with the ball when he is in or next to my zone, and dive at a ball that is very close.
local function stepGoalkeeperPressure(root)
	local now = os.clock()
	if now - Features.lastDive < DIVE_REPEAT_SECONDS or now - Features.lastJump < JUMP_REPEAT_SECONDS or iOwnBall() then
		return
	end
	local jumpOnly = getValue("GK Dive Directions", "Auto") == "Jump Only"
	local zone = Features.zone

	-- 1) The opponent with the ball is in my zone (or next to it): dive at where he is going once he is on the ground.
	if getValue("GK Dive Tackle", false) and not jumpOnly and zone then
		local carrier = getCarrierEntity()
		if carrier and carrier.RootPart.Parent and inZone(zone, carrier.RootPart.Position, GK_TACKLE_MARGIN) then
			local carrierRoot = carrier.RootPart
			local velocity = carrierRoot.AssemblyLinearVelocity
			-- In the air: wait for him to come down.
			local airborne = carrierRoot.Position.Y - root.Position.Y > 2.5 or math.abs(velocity.Y) > 12
			if not airborne then
				local flatVelocity = Vector3.new(velocity.X, 0, velocity.Z)
				local target = nil
				for step = 1, 12 do
					local seconds = step * 0.06
					local predicted = carrierRoot.Position + flatVelocity * seconds
					local gap = Vector3.new(predicted.X - root.Position.X, 0, predicted.Z - root.Position.Z).Magnitude
					if gap <= DIVE_SPEED * seconds + 1 then
						target = predicted
						break
					end
				end
				if target then
					local toTarget = Vector3.new(target.X - root.Position.X, 0, target.Z - root.Position.Z)
					if toTarget.Magnitude > 1.5 and toTarget.Magnitude <= GK_DIVE_REACH and performAimedDive(toTarget.Unit) then
						Features.lastDive = os.clock()
						say(string.format("dive tackle at the carrier (%.1f studs away)", toTarget.Magnitude))
						return
					end
				end
			end
		end
	end

	-- 2) A free ball that is very close (3 to 5 studs): dive at it, or jump if it is above me.
	if getValue("GK Close Ball Dive", false) and getBallOwnerId() == nil then
		local ballPosition, velocity = getBallState()
		if ballPosition and velocity.Magnitude < MIN_SHOT_SPEED and (not zone or inZone(zone, ballPosition, ZONE_REACT_MARGIN)) then
			local toBall = Vector3.new(ballPosition.X - root.Position.X, 0, ballPosition.Z - root.Position.Z)
			if toBall.Magnitude >= CLOSE_BALL_MIN and toBall.Magnitude <= CLOSE_BALL_MAX then
				if ballPosition.Y - root.Position.Y >= JUMP_MIN_HEIGHT then
					if performJump() then
						Features.lastJump = now
						Features.jumpMoveDirection = toBall
						Features.jumpMoveUntil = now + JUMP_LEAN_SECONDS
						say("jump at a close ball above me")
					end
				elseif not jumpOnly and performAimedDive(toBall.Unit) then
					Features.lastDive = os.clock()
					say(string.format("dive at a close ball (%.1f studs)", toBall.Magnitude))
				end
			end
		end
	end
end

---Time changer: keep the clock of the game on the chosen hour, and give it back when it is switched off.
local function stepTimeChanger()
	if getValue("Time Changer", false) then
		if Features.originalClock == nil then
			Features.originalClock = lightingService.ClockTime
		end
		local wanted = getValue("Time Of Day", 12)
		if math.abs(lightingService.ClockTime - wanted) > 0.01 then
			lightingService.ClockTime = wanted
		end
	elseif Features.originalClock ~= nil then
		lightingService.ClockTime = Features.originalClock
		Features.originalClock = nil
	end
end

---Unlimited stamina through the game's own sprint module.
local function stepStamina()
	local wanted = getValue("Infinite Stamina", false)
	local now = os.clock()
	if wanted == Features.stamina and not (wanted and now - Features.staminaTime > 1) then
		return
	end
	local sprint = requireModule("Modules.Actions.Sprint")
	if sprint and sprint.SetUnlimitedStamina then
		pcall(sprint.SetUnlimitedStamina, localPlayer, "AngelHub", wanted)
	end
	Features.stamina = wanted
	Features.staminaTime = now
end

---Create or remove a world adornment depending on a toggle.
local function syncAdornment(key, wanted, adornee, build)
	local existing = Features.adornments[key]
	if wanted and adornee and adornee.Parent then
		if not existing or existing.Adornee ~= adornee then
			if existing then
				existing:Destroy()
			end
			existing = build(adornee)
			existing.Parent = gethui and gethui() or game:GetService("CoreGui")
			Features.adornments[key] = existing
		end
		return existing
	end
	if existing then
		existing:Destroy()
		Features.adornments[key] = nil
	end
	return nil
end

---Build a highlight on an adornee.
local function buildHighlight(adornee)
	local item = Instance.new("Highlight")
	item.Adornee = adornee
	item.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	return item
end

---Highlights: player chams and goal meshes (slow tick, they do not change every frame).
local function stepWorldVisuals()
	local color = ESP_COLORS[getValue("ESP Color", "White")] or ESP_COLORS.White
	local transparency = getValue("ESP Transparency", 0.3)
	local root = getRoot()
	local maxDistance = getValue("ESP Max Distance", 500)
	local chams = getValue("Player Chams", false)

	for _, player in ipairs(playersService:GetPlayers()) do
		if player ~= localPlayer then
			local key = "cham" .. player.UserId
			if chams or Features.adornments[key] then
				local targetRoot = getPlayerRoot(player)
				local near = targetRoot ~= nil and root ~= nil and (targetRoot.Position - root.Position).Magnitude <= maxDistance
				local highlight = syncAdornment(key, chams and near, player.Character, buildHighlight)
				if highlight then
					highlight.FillColor, highlight.OutlineColor = color, color
					highlight.FillTransparency = math.clamp(transparency + 0.2, 0, 1)
				end
			end
		end
	end

	local goalEsp = getValue("Goal ESP", true)
	for index = 1, 12 do
		local mesh = Features.meshes[index]
		local key = "goal" .. index
		if goalEsp or Features.adornments[key] then
			local highlight = syncAdornment(key, goalEsp and mesh ~= nil, mesh, buildHighlight)
			if highlight then
				highlight.FillColor, highlight.OutlineColor = ESP_COLORS.Yellow, ESP_COLORS.Yellow
				highlight.FillTransparency = 0.6
			end
		end
	end
end

---Ball ESP, drawn every frame only while it is enabled.
local function stepBallEsp()
	local circle = Features.ballCircle
	if not getValue("Ball ESP", false) then
		if circle and circle.Visible then
			circle.Visible = false
		end
		return
	end
	if not Drawing then
		return
	end
	local camera = workspace.CurrentCamera
	local ballPosition = getBallState()
	if not (camera and ballPosition) then
		if circle then
			circle.Visible = false
		end
		return
	end
	if not circle then
		circle = Drawing.new("Circle")
		circle.Radius = 11
		circle.Thickness = 2
		circle.Color = Color3.fromRGB(255, 205, 40)
		Features.ballCircle = circle
	end
	local position, onScreen = camera:WorldToViewportPoint(ballPosition)
	circle.Visible = onScreen
	if onScreen then
		circle.Position = Vector2.new(position.X, position.Y)
		circle.Transparency = 1 - getValue("ESP Transparency", 0.3)
	end
end

---Remove everything and give back what we took.
function Features.detach()
	for _, connection in ipairs(Features.connections) do
		connection:Disconnect()
	end
	table.clear(Features.connections)
	for _, restore in ipairs(Features.restores) do
		pcall(restore)
	end
	table.clear(Features.restores)
	if Features.ballCircle then
		pcall(function()
			Features.ballCircle:Remove()
		end)
		Features.ballCircle = nil
	end
	for _, item in pairs(Features.adornments) do
		pcall(function()
			item:Destroy()
		end)
	end
	table.clear(Features.adornments)
	if Features.originalClock ~= nil then
		lightingService.ClockTime = Features.originalClock
		Features.originalClock = nil
	end
	local sprint = requireModule("Modules.Actions.Sprint")
	if sprint and Features.stamina then
		pcall(sprint.SetUnlimitedStamina, localPlayer, "AngelHub", false)
	end
	pcall(stopMove)
end

---Run a step and warn once if it fails, so one error never stops the rest. Returns the step result.
local function guard(name, step, ...)
	local ok, result = pcall(step, ...)
	if not ok then
		if not Features["warned" .. name] then
			Features["warned" .. name] = true
			warn("[GK] " .. name .. " error: " .. tostring(result))
		end
		return false
	end
	return result
end

---One frame of every feature. It runs on RenderStepped, where the movement command is applied.
local function onFrame()
	if not (shared.KaliHubGui and shared.KaliHubGui.Parent) then
		return Features.detach()
	end
	Features.frame = Features.frame + 1
	local now = os.clock()

	if now - Features.lastSlow >= SLOW_TICK_SECONDS then
		Features.lastSlow = now
		guard("world", refreshWorld)
	end
	if now - Features.lastVisual >= VISUAL_TICK_SECONDS then
		Features.lastVisual = now
		guard("visuals", stepWorldVisuals)
		guard("stamina", stepStamina)
	end
	guard("ballesp", stepBallEsp)
	guard("time", stepTimeChanger)
	guard("assistclean", stepAssistCleanup)

	local root = getRoot()
	if not root then
		return
	end
	local keeper = amKeeper()
	if keeper then
		-- Remember how close the opponent with the ball is, to react faster to his shot.
		local carrier = getCarrierEntity()
		if carrier and carrier.RootPart.Parent then
			local gap = carrier.RootPart.Position - root.Position
			Features.carrierDistance = Vector3.new(gap.X, 0, gap.Z).Magnitude
			Features.carrierSeenAt = now
		end
	end
	if keeper and getValue("Auto Goalkeeper", false) then
		guard("goalkeeper", stepGoalkeeper, root)
	end
	if keeper and (getValue("GK Dive Tackle", false) or getValue("GK Close Ball Dive", false)) then
		guard("pressure", stepGoalkeeperPressure, root)
	end
	local moved = false
	if keeper then
		if getValue("Auto GK Positioning", false) then
			moved = guard("movement", stepKeeperMovement, root)
		end
	else
		moved = guard("magnet", stepMagnet, root)
	end
	-- While a jump is in the air, lean towards the ball.
	if keeper and Features.jumpMoveDirection and os.clock() < Features.jumpMoveUntil then
		setMove(Features.jumpMoveDirection)
		moved = true
	end
	if not moved and Features.moving and now >= Features.dodgeUntil then
		stopMove()
	end
	if not keeper then
		if getValue("Auto Dribble", false) then
			guard("dribble", stepAutoDribble, root)
		end
		if getValue("Auto Tackle", false) then
			local humanoid = localPlayer.Character and localPlayer.Character:FindFirstChildOfClass("Humanoid")
			if humanoid then
				guard("tackle", stepAutoTackle, root, humanoid)
			end
		end
	end
end

---Start features.
local function initializeFeatures()
	if shared.AngelGKFeaturesPrevious then
		pcall(shared.AngelGKFeaturesPrevious.detach)
	end
	shared.AngelGKFeaturesPrevious = Features
	refreshWorld()
	installDivePatch()
	installDirectionPatch()
	installMovePatch()
	installTackleAssist()
	table.insert(Features.connections, runService.RenderStepped:Connect(onFrame))
	warn("[GK] Angel Hub goalkeeper features loaded.")
end

local function onInitializeError(err)
	warn("[GK] features failed: " .. tostring(err))
	warn(debug.traceback())
end

xpcall(initializeFeatures, onInitializeError)
end
