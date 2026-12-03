extends Node

const PLAYER_COLORS: Array[Color] = [
	Color("9E1BFF"), # Vivid Purple (Player 1)
	Color("76C81C"), # Bright Lime Green (Player 2)
	Color("EC3B6E"), # Coral Pink (Player 3)
	Color("00C8D4"), # Electric Cyan Teal (Player 4)
]

const GROUP_COLORS: Dictionary = {
	"brown": Color("8B4C24"),
	"light_blue": Color("8BD3F7"),
	"pink": Color("D82F8A"),
	"orange": Color("F58220"),
	"red": Color("E52521"),
	"yellow": Color("FDE01A"),
	"green": Color("1EA44B"),
	"dark_blue": Color("0E63B8"),
	"station": Color("22262B"),
	"utility": Color("546E7A"),
}

const GROUP_NAMES: Dictionary = {
	"brown": "Brown",
	"light_blue": "Light Blue",
	"pink": "Pink",
	"orange": "Orange",
	"red": "Red",
	"yellow": "Yellow",
	"green": "Green",
	"dark_blue": "Dark Blue",
}

const THEMES: Array = [
	{
		"id": "classic",
		"name": "Classic City",
		"desc": "A bustling sunlit metropolis with classic street names, highways, trains, and coastal waves.",
		"sky": Color("8EC8F8"),
		"grass": Color("72BE44"),
		"board": Color("D2EBD7"),
		"frame": Color("5A3A22"),
		"water": Color("28A8C8"),
		"accent": Color("E51C24"),
		"city_palette": [Color("59C77B"), Color("4DA6E8"), Color("F7C948"), Color("EF5A6F"), Color("B8C4D0"), Color("F59E3D")]
	},
	{
		"id": "new_york",
		"name": "New York",
		"desc": "Central Park, towering art-deco skyscrapers, yellow cabs, and iconic Manhattan avenues.",
		"sky": Color("82B8EC"),
		"grass": Color("5EA846"),
		"board": Color("D6E9DF"),
		"frame": Color("473123"),
		"water": Color("2385B5"),
		"accent": Color("F5B81C"),
		"city_palette": [Color("8C98A8"), Color("D8B86A"), Color("4E7FB8"), Color("E8C547"), Color("B5694B"), Color("6D889E")]
	},
	{
		"id": "tokyo",
		"name": "Tokyo",
		"desc": "Cherry blossom avenues, scarlet torii arches, glowing pagodas, and bullet trains.",
		"sky": Color("B5D8FA"),
		"grass": Color("7CC45A"),
		"board": Color("F6DFEB"),
		"frame": Color("542B2D"),
		"water": Color("38A5C9"),
		"accent": Color("F26CA7"),
		"city_palette": [Color("F48FB1"), Color("E53935"), Color("ECEFF1"), Color("42A5F5"), Color("FFB74D"), Color("AB47BC")]
	},
	{
		"id": "monstropolis",
		"name": "L.A. Monstropolis",
		"desc": "Twilight neon skyline, glowing violet towers, movie studios, and monster mayhem.",
		"sky": Color("2D2958"),
		"grass": Color("3D544A"),
		"board": Color("C9D6E6"),
		"frame": Color("2D223B"),
		"water": Color("1E4E79"),
		"accent": Color("9E1BFF"),
		"city_palette": [Color("7E57C2"), Color("26C6DA"), Color("FFCA28"), Color("EC407A"), Color("5C6BC0"), Color("66BB6A")]
	},
	{
		"id": "atlantic_city",
		"name": "Atlantic City",
		"desc": "Golden 1935 boardwalk piers, vintage seaside hotels, and classic coastal charm.",
		"sky": Color("97CEEE"),
		"grass": Color("74B852"),
		"board": Color("E6E4CD"),
		"frame": Color("6B4423"),
		"water": Color("2EA3BE"),
		"accent": Color("D86A28"),
		"city_palette": [Color("E5B97E"), Color("D66853"), Color("6EA8CE"), Color("F2D06B"), Color("99B898"), Color("C97B63")]
	},
	{
		"id": "paris",
		"name": "Paris",
		"desc": "La Belle Epoque boulevards, wrought-iron tower, cream Haussmann facades, and Seine bridges.",
		"sky": Color("9EC9F2"),
		"grass": Color("6FB854"),
		"board": Color("EFE5D1"),
		"frame": Color("5E432C"),
		"water": Color("3E9AC2"),
		"accent": Color("C84B5A"),
		"city_palette": [Color("EBDAC0"), Color("6F869E"), Color("D89A6A"), Color("C95B6B"), Color("A7B89A"), Color("F2D58C")]
	},
	{
		"id": "london",
		"name": "London",
		"desc": "Victorian clock tower, red double-deckers, royal parks, and Thames embankments.",
		"sky": Color("94BBD9"),
		"grass": Color("5FA648"),
		"board": Color("D9E4DC"),
		"frame": Color("4B3426"),
		"water": Color("357B9E"),
		"accent": Color("D32F2F"),
		"city_palette": [Color("C9A875"), Color("B8524A"), Color("788996"), Color("D9C7A3"), Color("5A7D68"), Color("D84339")]
	},
	{
		"id": "snowdrop",
		"name": "Snowdrop",
		"desc": "Festive alpine ski resort with snow-dusted chalets, frozen lake, and sparkling pine trees.",
		"sky": Color("A9D8F7"),
		"grass": Color("E4F1FA"),
		"board": Color("DDF0FB"),
		"frame": Color("475D73"),
		"water": Color("52B2D8"),
		"accent": Color("2998D8"),
		"city_palette": [Color("DCEAF4"), Color("C94B4B"), Color("569E6B"), Color("8C6239"), Color("5CA8D8"), Color("F5D061")]
	},
	{
		"id": "forest",
		"name": "Forest",
		"desc": "Enchanted woodland kingdom with ancient treehouses, emerald waterfalls, and stone keeps.",
		"sky": Color("92D0E6"),
		"grass": Color("58A83B"),
		"board": Color("D4E8C6"),
		"frame": Color("4D341C"),
		"water": Color("31A6B8"),
		"accent": Color("3A9C3F"),
		"city_palette": [Color("66B24E"), Color("9E7347"), Color("D9A648"), Color("4B8F63"), Color("B8885A"), Color("7CC45A")]
	},
	{
		"id": "atlantis",
		"name": "Atlantis",
		"desc": "Sunken crystal metropolis with coral spires, glowing aquamarine domes, and golden tridents.",
		"sky": Color("5CC4E0"),
		"grass": Color("3B9CA8"),
		"board": Color("C7ECEF"),
		"frame": Color("23576B"),
		"water": Color("168AAD"),
		"accent": Color("00B4D8"),
		"city_palette": [Color("48CAE4"), Color("E9C46A"), Color("2A9D8F"), Color("90E0EF"), Color("F4A261"), Color("0096C7")]
	},
	{
		"id": "transylvania",
		"name": "Transylvania",
		"desc": "Moonlit gothic spires, cobblestone courtyards, lantern-lit arches, and playful spooky charm.",
		"sky": Color("3C3268"),
		"grass": Color("455E4B"),
		"board": Color("D4CEDE"),
		"frame": Color("35243A"),
		"water": Color("2A486B"),
		"accent": Color("8E24AA"),
		"city_palette": [Color("7E57C2"), Color("546E7A"), Color("FF8F00"), Color("AB47BC"), Color("607D8B"), Color("EF5350")]
	},
	{
		"id": "dubai",
		"name": "Dubai",
		"desc": "Sun-drenched desert marina, needle-tall chrome spires, palm islands, and golden sands.",
		"sky": Color("8CCAF7"),
		"grass": Color("DFC186"),
		"board": Color("EBE5CF"),
		"frame": Color("6B4D28"),
		"water": Color("1EA8C6"),
		"accent": Color("E5A924"),
		"city_palette": [Color("D4AF37"), Color("5CC4E8"), Color("E6ECF2"), Color("4DB6AC"), Color("F4B942"), Color("90A4AE")]
	},
]

const BOARD_LOCATIONS: Array = [
	"India",
	"Classic US",
	"United Kingdom",
	"France",
	"Japan"
]

const LOCATION_STREETS: Dictionary = {
	"India": {
		1: "GUWAHATI", 3: "BHUBANESWAR", 5: "CHENNAI CENTRAL\nRAILWAY STATION",
		6: "PANAJI (GOA)", 8: "AGRA", 9: "VADODARA",
		11: "LUDHIANA", 13: "PATNA", 14: "BHOPAL", 15: "HOWRAH RAILWAY\nSTATION",
		16: "INDORE", 18: "NAGPUR", 19: "KOCHI",
		21: "LUCKNOW", 23: "CHANDIGARH", 24: "JAIPUR", 25: "NEW DELHI\nRAILWAY STATION",
		26: "PUNE", 27: "HYDERABAD", 29: "AHMEDABAD",
		31: "KOLKATA", 32: "CHENNAI", 34: "BENGALURU", 35: "CHHATRAPATI SHIVAJI\nTERMINUS",
		37: "DELHI", 39: "MUMBAI"
	},
	"Classic US": {
		1: "MEDITERRANEAN\nAVENUE", 3: "BALTIC\nAVENUE", 5: "READING\nRAILROAD",
		6: "ORIENTAL\nAVENUE", 8: "VERMONT\nAVENUE", 9: "CONNECTICUT\nAVENUE",
		11: "ST. CHARLES\nPLACE", 13: "STATES\nAVENUE", 14: "VIRGINIA\nAVENUE", 15: "PENNSYLVANIA\nRAILROAD",
		16: "ST. JAMES\nPLACE", 18: "TENNESSEE\nAVENUE", 19: "NEW YORK\nAVENUE",
		21: "KENTUCKY\nAVENUE", 23: "INDIANA\nAVENUE", 24: "ILLINOIS\nAVENUE", 25: "B. & O.\nRAILROAD",
		26: "ATLANTIC\nAVENUE", 27: "VENTNOR\nAVENUE", 29: "MARVIN\nGARDENS",
		31: "PACIFIC\nAVENUE", 32: "NORTH CAROLINA\nAVENUE", 34: "PENNSYLVANIA\nAVENUE", 35: "SHORT LINE\nRAILROAD",
		37: "PARK PLACE", 39: "BOARDWALK"
	},
	"United Kingdom": {
		1: "OLD KENT\nROAD", 3: "WHITECHAPEL\nROAD", 5: "KINGS CROSS\nSTATION",
		6: "THE ANGEL\nISLINGTON", 8: "EUSTON\nROAD", 9: "PENTONVILLE\nROAD",
		11: "PALL MALL", 13: "WHITEHALL", 14: "NORTHUMBERLAND\nAVENUE", 15: "MARYLEBONE\nSTATION",
		16: "BOW STREET", 18: "MARLBOROUGH\nSTREET", 19: "VINE STREET",
		21: "STRAND", 23: "FLEET STREET", 24: "TRAFALGAR\nSQUARE", 25: "FENCHURCH ST.\nSTATION",
		26: "LEICESTER\nSQUARE", 27: "COVENTRY\nSTREET", 29: "PICCADILLY",
		31: "REGENT STREET", 32: "OXFORD STREET", 34: "BOND STREET", 35: "LIVERPOOL ST.\nSTATION",
		37: "PARK LANE", 39: "MAYFAIR"
	},
	"France": {
		1: "BELLEVILLE", 3: "LECOURBE", 5: "GARE\nMONTPARNASSE",
		6: "VAUGIRARD", 8: "COURCELLES", 9: "REPUBLIQUE",
		11: "LA VILLETTE", 13: "NEUILLY", 14: "PARADIS", 15: "GARE DE LYON",
		16: "MOZART", 18: "SAINT-MICHEL", 19: "PIGALLE",
		21: "MATIGNON", 23: "MALESHERBES", 24: "HENRI-MARTIN", 25: "GARE DU NORD",
		26: "SAINT-HONORE", 27: "LA BOURSE", 29: "LA FAYETTE",
		31: "BRETEUIL", 32: "FOCH", 34: "CAPUCINES", 35: "GARE\nSAINT-LAZARE",
		37: "CHAMPS-ELYSEES", 39: "RUE DE LA PAIX"
	},
	"Japan": {
		1: "ASAKUSA", 3: "UENO", 5: "TOKYO\nSTATION",
		6: "AKIHABARA", 8: "IKEBUKURO", 9: "SHIMOKITAZAWA",
		11: "HARAJUKU", 13: "OMOTESANDO", 14: "YOYOGI", 15: "SHINJUKU\nSTATION",
		16: "SHIBUYA", 18: "EBISU", 19: "DAIKANYAMA",
		21: "ROPPONGI", 23: "AZABU", 24: "AKASAKA", 25: "SHINAGAWA\nSTATION",
		26: "ODAIBA", 27: "TOYOSU", 29: "TSUKIJI",
		31: "MARUNOUCHI", 32: "NIHONBASHI", 34: "AOYAMA", 35: "KYOTO\nSTATION",
		37: "GINZA", 39: "IMPERIAL\nPALACE"
	}
}

const TOKENS: Array = [
	{"id": "snail", "name": "Kintsugi Snail", "primary": Color("1E4278"), "accent": Color("E5B62A"), "metallic": 0.72, "rough": 0.22},
	{"id": "piggy", "name": "Silver Piggy", "primary": Color("CFD6DE"), "accent": Color("46B856"), "metallic": 0.88, "rough": 0.16},
	{"id": "pagoda", "name": "Golden Pagoda", "primary": Color("E6B422"), "accent": Color("A47412"), "metallic": 0.85, "rough": 0.20},
	{"id": "kong", "name": "Prismatic Kong", "primary": Color("B538F5"), "accent": Color("32E6E2"), "metallic": 0.65, "rough": 0.15},
	{"id": "goblet", "name": "Golden Goblet", "primary": Color("F0C132"), "accent": Color("FFE885"), "metallic": 0.90, "rough": 0.14},
	{"id": "handbag", "name": "Golden Handbag", "primary": Color("E5B62A"), "accent": Color("B58214"), "metallic": 0.82, "rough": 0.22},
	{"id": "tree", "name": "Cosy Tree", "primary": Color("7CC442"), "accent": Color("F5C428"), "metallic": 0.25, "rough": 0.35},
	{"id": "car", "name": "Race Car", "primary": Color("D4DCE4"), "accent": Color("283038"), "metallic": 0.92, "rough": 0.14},
	{"id": "pegasus", "name": "Pegasus", "primary": Color("F2F5F8"), "accent": Color("F2B632"), "metallic": 0.50, "rough": 0.22},
	{"id": "ship", "name": "Viking Ship", "primary": Color("203B6B"), "accent": Color("E5B62A"), "metallic": 0.78, "rough": 0.22},
	{"id": "crown", "name": "Royal Crown", "primary": Color("3B424C"), "accent": Color("F0C132"), "metallic": 0.85, "rough": 0.18},
	{"id": "rocket", "name": "Star Rocket", "primary": Color("ECEFF4"), "accent": Color("E52521"), "metallic": 0.75, "rough": 0.20},
	{"id": "dragon", "name": "Emerald Dragon", "primary": Color("1EA885"), "accent": Color("6FFFE9"), "metallic": 0.72, "rough": 0.18},
	{"id": "duck", "name": "Gummy Duck", "primary": Color("F5C820"), "accent": Color("FF9800"), "metallic": 0.15, "rough": 0.12},
	{"id": "fox", "name": "Ruby Fox", "primary": Color("C81B4A"), "accent": Color("FF6B8B"), "metallic": 0.45, "rough": 0.14},
	{"id": "scottie", "name": "Scottie Dog", "primary": Color("C42654"), "accent": Color("F0C132"), "metallic": 0.65, "rough": 0.20},
]

const DICE_SKINS: Array = [
	{"id": "bat_marble", "name": "Bat Marble", "body": Color("1E3542"), "pip": Color("E8D5A7"), "rim": Color("22D3EE"), "style": "bat", "metallic": 0.35, "rough": 0.22},
	{"id": "kintsugi", "name": "Kintsugi Stone", "body": Color("D8CFC0"), "pip": Color("332E28"), "rim": Color("E6B422"), "style": "kintsugi", "metallic": 0.25, "rough": 0.38},
	{"id": "porcelain", "name": "Blue Sketch", "body": Color("F5F7FA"), "pip": Color("1E5C9A"), "rim": Color("B89748"), "style": "numbers", "metallic": 0.18, "rough": 0.18},
	{"id": "glow_num", "name": "Mint Glow", "body": Color("B8F7C8"), "pip": Color("14241C"), "rim": Color("4AE87A"), "style": "numbers", "metallic": 0.10, "rough": 0.16},
	{"id": "rose_jelly", "name": "Rose Jelly", "body": Color("F26CA7"), "pip": Color("B81856"), "rim": Color("FF9BC6"), "style": "pips", "metallic": 0.10, "rough": 0.10},
	{"id": "ruby_gold", "name": "Ruby Gold", "body": Color("D61F26"), "pip": Color("F5D038"), "rim": Color("FF6B6B"), "style": "pips", "metallic": 0.28, "rough": 0.14},
	{"id": "cyber_blue", "name": "Cyber Cube", "body": Color("1B8EF2"), "pip": Color("A8E6FF"), "rim": Color("38BDF8"), "style": "pips", "metallic": 0.45, "rough": 0.15},
	{"id": "royal_purple", "name": "Royal Purple", "body": Color("5E17A8"), "pip": Color("F5C428"), "rim": Color("A855F7"), "style": "pips", "metallic": 0.32, "rough": 0.14},
	{"id": "lime_jelly", "name": "Lime Jelly", "body": Color("90DE24"), "pip": Color("E85D04"), "rim": Color("C4F558"), "style": "pips", "metallic": 0.10, "rough": 0.12},
	{"id": "emerald_gem", "name": "Emerald Gem", "body": Color("124E3E"), "pip": Color("58F5C8"), "rim": Color("34D399"), "style": "pips", "metallic": 0.60, "rough": 0.10},
	{"id": "holo", "name": "Holographic", "body": Color("9BC8FF"), "pip": Color("FFFFFF"), "rim": Color("F472B6"), "style": "pips", "metallic": 0.75, "rough": 0.10},
	{"id": "clockwork", "name": "Clockwork", "body": Color("E6D8B8"), "pip": Color("243B55"), "rim": Color("C89B3C"), "style": "numbers", "metallic": 0.50, "rough": 0.25},
	{"id": "art_deco", "name": "Art Deco Gold", "body": Color("16181E"), "pip": Color("F2C14E"), "rim": Color("D4AF37"), "style": "kintsugi", "metallic": 0.72, "rough": 0.18},
	{"id": "classic", "name": "Classic Ivory", "body": Color("F8F9FA"), "pip": Color("1D2126"), "rim": Color("D0D7DE"), "style": "pips", "metallic": 0.08, "rough": 0.18},
	{"id": "amber", "name": "Sunset Amber", "body": Color("F58220"), "pip": Color("FFFFFF"), "rim": Color("FDE047"), "style": "pips", "metallic": 0.20, "rough": 0.14},
	{"id": "obsidian", "name": "Obsidian Gold", "body": Color("1E2229"), "pip": Color("F0C132"), "rim": Color("E5B62A"), "style": "pips", "metallic": 0.65, "rough": 0.16},
]

const CHANCE_CARDS: Array = [
	{"text": "Advance to GO! Collect M200.", "action": "move_to", "target": 0, "pass_go": true},
	{"text": "Bank pays you dividend of M50.", "action": "cash", "amount": 50},
	{"text": "GET OUT OF JAIL FREE.\nThis card may be kept until needed or traded.", "action": "jail_card"},
	{"text": "Go Back 3 Spaces.", "action": "move_rel", "amount": -3},
	{"text": "Go directly to Jail. Do not pass GO, do not collect M200.", "action": "go_jail"},
	{"text": "Make general repairs on all your property:\nM25 per house, M100 per hotel.", "action": "repairs", "house": 25, "hotel": 100},
	{"text": "Speeding fine — Pay M15.", "action": "cash", "amount": -15},
	{"text": "Take a trip to the first Railway Station.\nIf you pass GO, collect M200.", "action": "move_to", "target": 5, "pass_go": true},
	{"text": "Advance to the top Dark Blue boulevard.", "action": "move_to", "target": 39, "pass_go": true},
	{"text": "You have been elected Chairman of the Board.\nPay each player M50.", "action": "pay_each", "amount": 50},
	{"text": "Your building loan matures. Collect M150.", "action": "cash", "amount": 150},
	{"text": "Advance to the nearest Utility.", "action": "nearest_utility"},
	{"text": "Advance to the nearest Railway Station.", "action": "nearest_station"},
	{"text": "Advance to the first Red Avenue.\nIf you pass GO, collect M200.", "action": "move_to", "target": 24, "pass_go": true},
]

const CHEST_CARDS: Array = [
	{"text": "Advance to GO! Collect M200.", "action": "move_to", "target": 0, "pass_go": true},
	{"text": "Bank error in your favour. Collect M200.", "action": "cash", "amount": 200},
	{"text": "Doctor's fee. Pay M50.", "action": "cash", "amount": -50},
	{"text": "From sale of stock you get M50.", "action": "cash", "amount": 50},
	{"text": "GET OUT OF JAIL FREE.\nThis card may be kept until needed or traded.", "action": "jail_card"},
	{"text": "Go directly to Jail. Do not pass GO, do not collect M200.", "action": "go_jail"},
	{"text": "Holiday fund matures. Receive M100.", "action": "cash", "amount": 100},
	{"text": "Income tax refund. Collect M20.", "action": "cash", "amount": 20},
	{"text": "It is your birthday! Collect M10 from every player.", "action": "collect_each", "amount": 10},
	{"text": "Life insurance matures. Collect M100.", "action": "cash", "amount": 100},
	{"text": "Pay hospital fees of M100.", "action": "cash", "amount": -100},
	{"text": "Pay school fees of M50.", "action": "cash", "amount": -50},
	{"text": "Receive M25 consultancy fee.", "action": "cash", "amount": 25},
	{"text": "Street repairs: M40 per house, M115 per hotel.", "action": "repairs", "house": 40, "hotel": 115},
	{"text": "You won second prize in a beauty contest. Collect M10.", "action": "cash", "amount": 10},
	{"text": "You inherit M100.", "action": "cash", "amount": 100},
]

func build_board_spaces(location_name: String) -> Array:
	var names: Dictionary = LOCATION_STREETS.get(location_name, LOCATION_STREETS["India"])
	var spaces: Array = [
		{"idx": 0, "type": "go", "name": "GO"},
		{"idx": 1, "type": "street", "group": "brown", "price": 60, "house_cost": 50, "rent": [2, 10, 30, 90, 160, 250]},
		{"idx": 2, "type": "chest", "name": "COMMUNITY\nCHEST"},
		{"idx": 3, "type": "street", "group": "brown", "price": 60, "house_cost": 50, "rent": [4, 20, 60, 180, 320, 450]},
		{"idx": 4, "type": "tax", "name": "INCOME\nTAX", "price": 200},
		{"idx": 5, "type": "station", "group": "station", "price": 200},
		{"idx": 6, "type": "street", "group": "light_blue", "price": 100, "house_cost": 50, "rent": [6, 30, 90, 270, 400, 550]},
		{"idx": 7, "type": "chance", "name": "CHANCE", "chance_col": Color("E5398D")},
		{"idx": 8, "type": "street", "group": "light_blue", "price": 100, "house_cost": 50, "rent": [6, 30, 90, 270, 400, 550]},
		{"idx": 9, "type": "street", "group": "light_blue", "price": 120, "house_cost": 50, "rent": [8, 40, 100, 300, 450, 600]},
		{"idx": 10, "type": "jail", "name": "IN JAIL"},
		{"idx": 11, "type": "street", "group": "pink", "price": 140, "house_cost": 100, "rent": [10, 50, 150, 450, 625, 750]},
		{"idx": 12, "type": "utility", "group": "utility", "name": "ELECTRIC\nCOMPANY", "price": 150},
		{"idx": 13, "type": "street", "group": "pink", "price": 140, "house_cost": 100, "rent": [10, 50, 150, 450, 625, 750]},
		{"idx": 14, "type": "street", "group": "pink", "price": 160, "house_cost": 100, "rent": [12, 60, 180, 500, 700, 900]},
		{"idx": 15, "type": "station", "group": "station", "price": 200},
		{"idx": 16, "type": "street", "group": "orange", "price": 180, "house_cost": 100, "rent": [14, 70, 200, 550, 750, 950]},
		{"idx": 17, "type": "chest", "name": "COMMUNITY\nCHEST"},
		{"idx": 18, "type": "street", "group": "orange", "price": 180, "house_cost": 100, "rent": [14, 70, 200, 550, 750, 950]},
		{"idx": 19, "type": "street", "group": "orange", "price": 200, "house_cost": 100, "rent": [16, 80, 220, 600, 800, 1000]},
		{"idx": 20, "type": "parking", "name": "FREE\nPARKING"},
		{"idx": 21, "type": "street", "group": "red", "price": 220, "house_cost": 150, "rent": [18, 90, 250, 700, 875, 1050]},
		{"idx": 22, "type": "chance", "name": "CHANCE", "chance_col": Color("1E78C8")},
		{"idx": 23, "type": "street", "group": "red", "price": 220, "house_cost": 150, "rent": [18, 90, 250, 700, 875, 1050]},
		{"idx": 24, "type": "street", "group": "red", "price": 240, "house_cost": 150, "rent": [20, 100, 300, 750, 925, 1100]},
		{"idx": 25, "type": "station", "group": "station", "price": 200},
		{"idx": 26, "type": "street", "group": "yellow", "price": 260, "house_cost": 150, "rent": [22, 110, 330, 800, 975, 1150]},
		{"idx": 27, "type": "street", "group": "yellow", "price": 260, "house_cost": 150, "rent": [22, 110, 330, 800, 975, 1150]},
		{"idx": 28, "type": "utility", "group": "utility", "name": "WATER\nWORKS", "price": 150},
		{"idx": 29, "type": "street", "group": "yellow", "price": 280, "house_cost": 150, "rent": [24, 120, 360, 850, 1025, 1200]},
		{"idx": 30, "type": "go_jail", "name": "GO TO\nJAIL"},
		{"idx": 31, "type": "street", "group": "green", "price": 300, "house_cost": 200, "rent": [26, 130, 390, 900, 1100, 1275]},
		{"idx": 32, "type": "street", "group": "green", "price": 300, "house_cost": 200, "rent": [26, 130, 390, 900, 1100, 1275]},
		{"idx": 33, "type": "chest", "name": "COMMUNITY\nCHEST"},
		{"idx": 34, "type": "street", "group": "green", "price": 320, "house_cost": 200, "rent": [28, 150, 450, 1000, 1200, 1400]},
		{"idx": 35, "type": "station", "group": "station", "price": 200},
		{"idx": 36, "type": "chance", "name": "CHANCE", "chance_col": Color("F58220")},
		{"idx": 37, "type": "street", "group": "dark_blue", "price": 350, "house_cost": 200, "rent": [35, 175, 500, 1100, 1300, 1500]},
		{"idx": 38, "type": "tax", "name": "SUPER\nTAX", "price": 100},
		{"idx": 39, "type": "street", "group": "dark_blue", "price": 400, "house_cost": 200, "rent": [50, 200, 600, 1400, 1700, 2000]},
	]
	for s in spaces:
		var idx: int = int(s["idx"])
		if names.has(idx):
			s["name"] = str(names[idx])
		s["owner"] = -1
		s["houses"] = 0
		s["mortgaged"] = false
		s["earned"] = 0
		s["landed_on"] = 0
	return spaces

func get_group_members(spaces: Array, group: String) -> Array[int]:
	var res: Array[int] = []
	for s in spaces:
		if str(s.get("group", "")) == group:
			res.append(int(s["idx"]))
	return res
