extends Node

# Pantone-matched authentic Hasbro Monopoly color groups (0..7)
const GROUP_COLORS: Array[Color] = [
	Color("#8B4513"), # 0 Brown
	Color("#7DD3FC"), # 1 Light Blue
	Color("#D946EF"), # 2 Pink / Magenta
	Color("#F97316"), # 3 Orange
	Color("#EF4444"), # 4 Red
	Color("#EAB308"), # 5 Yellow
	Color("#16A34A"), # 6 Green
	Color("#1D4ED8"), # 7 Dark Blue
]

const GROUP_NAMES: Array[String] = [
	"Brown", "Light Blue", "Pink", "Orange", "Red", "Yellow", "Green", "Dark Blue"
]

# Official Hasbro prices, rents, and house costs mapped to the 22 colored street indices
const STREET_INDICES: Array[int] = [1, 3, 6, 8, 9, 11, 13, 14, 16, 18, 19, 21, 23, 24, 26, 27, 29, 31, 32, 34, 37, 39]
const STREET_GROUPS: Array[int] = [0, 0, 1, 1, 1, 2, 2, 2, 3, 3, 3, 4, 4, 4, 5, 5, 5, 6, 6, 6, 7, 7]
const STREET_PRICES: Array[int] = [60, 60, 100, 100, 120, 140, 140, 160, 180, 180, 200, 220, 220, 240, 260, 260, 280, 300, 300, 320, 350, 400]
const STREET_HOUSE_COSTS: Array[int] = [50, 50, 50, 50, 50, 100, 100, 100, 100, 100, 100, 150, 150, 150, 150, 150, 150, 200, 200, 200, 200, 200]
const STREET_RENTS: Array = [
	[2, 10, 30, 90, 160, 250],
	[4, 20, 60, 180, 320, 450],
	[6, 30, 90, 270, 400, 550],
	[6, 30, 90, 270, 400, 550],
	[8, 40, 100, 300, 450, 600],
	[10, 50, 150, 450, 625, 750],
	[10, 50, 150, 450, 625, 750],
	[12, 60, 180, 500, 700, 900],
	[14, 70, 200, 550, 750, 950],
	[14, 70, 200, 550, 750, 950],
	[16, 80, 220, 600, 800, 1000],
	[18, 90, 250, 700, 875, 1050],
	[18, 90, 250, 700, 875, 1050],
	[20, 100, 300, 750, 925, 1100],
	[22, 110, 330, 800, 975, 1150],
	[22, 110, 330, 800, 975, 1150],
	[24, 120, 360, 850, 1025, 1200],
	[26, 130, 390, 900, 1100, 1275],
	[26, 130, 390, 900, 1100, 1275],
	[28, 150, 450, 1000, 1200, 1400],
	[35, 175, 500, 1100, 1300, 1500],
	[50, 200, 600, 1400, 1700, 2000],
]

# 15 Sculpted 3D Miniature Tokens
const TOKENS: Array[Dictionary] = [
	{"id": "top_hat", "name": "Top Hat", "metal": Color("#D1D5DB"), "rough": 0.25},
	{"id": "race_car", "name": "Race Car", "metal": Color("#E5E7EB"), "rough": 0.18},
	{"id": "battleship", "name": "Battleship", "metal": Color("#9CA3AF"), "rough": 0.28},
	{"id": "scottie", "name": "Scottie Dog", "metal": Color("#D4AF37"), "rough": 0.24},
	{"id": "boot", "name": "Classic Boot", "metal": Color("#B87333"), "rough": 0.30},
	{"id": "thimble", "name": "Thimble", "metal": Color("#E2E8F0"), "rough": 0.20},
	{"id": "iron", "name": "Vintage Iron", "metal": Color("#94A3B8"), "rough": 0.26},
	{"id": "wheelbarrow", "name": "Wheelbarrow", "metal": Color("#CBD5E1"), "rough": 0.28},
	{"id": "crown", "name": "Royal Crown", "metal": Color("#FBBF24"), "rough": 0.16},
	{"id": "jetliner", "name": "World Jet", "metal": Color("#F8FAFC"), "rough": 0.15},
	{"id": "anchor", "name": "Harbour Anchor", "metal": Color("#64748B"), "rough": 0.28},
	{"id": "elephant", "name": "Royal Elephant", "metal": Color("#EAB308"), "rough": 0.22},
	{"id": "pagoda", "name": "Sakura Pagoda", "metal": Color("#F472B6"), "rough": 0.24},
	{"id": "eiffel", "name": "Eiffel Key", "metal": Color("#D97706"), "rough": 0.22},
	{"id": "globe", "name": "Golden Globe", "metal": Color("#F59E0B"), "rough": 0.14},
]

# 15 PBR Dice Skins
const DICE_SKINS: Array[Dictionary] = [
	{"id": "classic_ivory", "name": "Classic Ivory", "base": Color("#F8F6F0"), "pip": Color("#111827"), "metal": 0.05, "rough": 0.22, "kintsugi": false},
	{"id": "kintsugi_gold", "name": "Kintsugi Gold", "base": Color("#1B2432"), "pip": Color("#FACC15"), "metal": 0.35, "rough": 0.14, "kintsugi": true},
	{"id": "porcelain_blue", "name": "Porcelain Blue", "base": Color("#EFF6FF"), "pip": Color("#1D4ED8"), "metal": 0.10, "rough": 0.12, "kintsugi": false},
	{"id": "emerald_glass", "name": "Emerald Glass", "base": Color("#059669"), "pip": Color("#ECFDF5"), "metal": 0.15, "rough": 0.08, "kintsugi": false},
	{"id": "obsidian_gold", "name": "Obsidian Gold", "base": Color("#0F172A"), "pip": Color("#F59E0B"), "metal": 0.50, "rough": 0.18, "kintsugi": true},
	{"id": "sakura_pearl", "name": "Sakura Pearl", "base": Color("#FCE7F3"), "pip": Color("#BE185D"), "metal": 0.18, "rough": 0.15, "kintsugi": false},
	{"id": "royal_ruby", "name": "Royal Ruby", "base": Color("#991B1B"), "pip": Color("#FEF3C7"), "metal": 0.28, "rough": 0.12, "kintsugi": false},
	{"id": "cobalt_chrome", "name": "Cobalt Chrome", "base": Color("#1E40AF"), "pip": Color("#FFFFFF"), "metal": 0.72, "rough": 0.16, "kintsugi": false},
	{"id": "carrara_marble", "name": "Carrara Marble", "base": Color("#E5E7EB"), "pip": Color("#374151"), "metal": 0.08, "rough": 0.16, "kintsugi": false},
	{"id": "cyber_neon", "name": "Cyber Neon", "base": Color("#111827"), "pip": Color("#22D3EE"), "metal": 0.40, "rough": 0.20, "kintsugi": false},
	{"id": "amber_honey", "name": "Amber Honey", "base": Color("#D97706"), "pip": Color("#FFFBEB"), "metal": 0.20, "rough": 0.10, "kintsugi": false},
	{"id": "brushed_steel", "name": "Brushed Steel", "base": Color("#94A3B8"), "pip": Color("#0F172A"), "metal": 0.85, "rough": 0.28, "kintsugi": false},
	{"id": "imperial_jade", "name": "Imperial Jade", "base": Color("#065F46"), "pip": Color("#FDE68A"), "metal": 0.22, "rough": 0.14, "kintsugi": true},
	{"id": "vintage_copper", "name": "Vintage Copper", "base": Color("#B45309"), "pip": Color("#1E293B"), "metal": 0.80, "rough": 0.26, "kintsugi": false},
	{"id": "prism_holo", "name": "Prism Hologram", "base": Color("#7C3AED"), "pip": Color("#F0FDFA"), "metal": 0.65, "rough": 0.10, "kintsugi": true},
]

var maps: Array[Dictionary] = []

func _ready() -> void:
	_init_maps()

func _init_maps() -> void:
	maps = [
		{
			"id": "atlantic_city",
			"name": "Classic Atlantic City",
			"region": "North America",
			"currency": "$",
			"board_color": Color("#C6E5C9"),
			"sky_top": Color("#1A352D"),
			"sky_horizon": Color("#466D5E"),
			"sun_color": Color("#FFF4DB"),
			"diorama": "atlantic_city",
			"subtitle": "1935 Hasbro Original — Boardwalk & Art Deco Ferris Wheel",
			"streets": [
				"Mediterranean Ave", "Baltic Ave",
				"Oriental Ave", "Vermont Ave", "Connecticut Ave",
				"St. Charles Place", "States Ave", "Virginia Ave",
				"St. James Place", "Tennessee Ave", "New York Ave",
				"Kentucky Ave", "Indiana Ave", "Illinois Ave",
				"Atlantic Ave", "Ventnor Ave", "Marvin Gardens",
				"Pacific Ave", "North Carolina Ave", "Pennsylvania Ave",
				"Park Place", "Boardwalk"
			],
			"railroads": ["Reading Railroad", "Pennsylvania RR", "B. & O. Railroad", "Short Line"],
			"utilities": ["Electric Company", "Water Works"],
			"taxes": ["Income Tax", "Luxury Tax"],
		},
		{
			"id": "new_york",
			"name": "New York City",
			"region": "North America",
			"currency": "$",
			"board_color": Color("#CBE3D4"),
			"sky_top": Color("#14263B"),
			"sky_horizon": Color("#3B5D7A"),
			"sun_color": Color("#FFE8C2"),
			"diorama": "new_york",
			"subtitle": "Central Park Foliage, Yellow Cabs & Empire State Spire",
			"streets": [
				"Staten Island Ferry", "Brooklyn Heights",
				"Chinatown", "Little Italy", "Lower East Side",
				"Greenwich Village", "SoHo Cast Iron", "Tribeca Lofts",
				"Chelsea Market", "Hell's Kitchen", "Hudson Yards",
				"Flatiron District", "Gramercy Park", "Midtown East",
				"Upper West Side", "Lincoln Center", "Central Park West",
				"Rockefeller Plaza", "Madison Avenue", "Wall Street",
				"Fifth Avenue", "Times Square"
			],
			"railroads": ["Grand Central", "Penn Station", "JFK AirTrain", "Brooklyn Bridge"],
			"utilities": ["ConEdison Power", "NYC Water Supply"],
			"taxes": ["City Income Tax", "Penthouse Tax"],
		},
		{
			"id": "london",
			"name": "Victorian London",
			"region": "Europe",
			"currency": "£",
			"board_color": Color("#C9DFD2"),
			"sky_top": Color("#1D2633"),
			"sky_horizon": Color("#556475"),
			"sun_color": Color("#E6DFD1"),
			"diorama": "london",
			"subtitle": "Big Ben Clock Tower, Red Double-Deckers & Thames Mist",
			"streets": [
				"Old Kent Road", "Whitechapel Road",
				"The Angel Islington", "Euston Road", "Pentonville Road",
				"Pall Mall", "Whitehall", "Northumberland Ave",
				"Bow Street", "Marlborough St", "Vine Street",
				"The Strand", "Fleet Street", "Trafalgar Square",
				"Leicester Square", "Coventry Street", "Piccadilly",
				"Regent Street", "Oxford Street", "Bond Street",
				"Park Lane", "Mayfair"
			],
			"railroads": ["King's Cross", "Marylebone Stn", "Fenchurch St", "Liverpool St"],
			"utilities": ["Electric Company", "Water Works"],
			"taxes": ["Income Tax", "Super Tax"],
		},
		{
			"id": "paris",
			"name": "Paris, La Belle Époque",
			"region": "Europe",
			"currency": "€",
			"board_color": Color("#D7E6D8"),
			"sky_top": Color("#2A2238"),
			"sky_horizon": Color("#9A6B5C"),
			"sun_color": Color("#FFD7A3"),
			"diorama": "paris",
			"subtitle": "Illuminated Eiffel Tower, Seine Bridges & Café Streetlamps",
			"streets": [
				"Bld de Belleville", "Rue Lecourbe",
				"Rue de Vaugirard", "Rue de Courcelles", "Av de la République",
				"Bld de la Villette", "Avenue de Neuilly", "Rue de Paradis",
				"Avenue Mozart", "Bld Saint-Michel", "Place Pigalle",
				"Avenue Matignon", "Bld Malesherbes", "Av Henri-Martin",
				"Faubourg St-Honoré", "Place de la Bourse", "Rue La Fayette",
				"Avenue de Breteuil", "Avenue Foch", "Bld des Capucines",
				"Champs-Élysées", "Rue de la Paix"
			],
			"railroads": ["Gare Montparnasse", "Gare de Lyon", "Gare du Nord", "Gare Saint-Lazare"],
			"utilities": ["Compagnie Électrique", "Eaux de Paris"],
			"taxes": ["Impôt sur le Revenu", "Taxe de Luxe"],
		},
		{
			"id": "rome",
			"name": "Rome Imperiale",
			"region": "Europe",
			"currency": "€",
			"board_color": Color("#E3DFCE"),
			"sky_top": Color("#2E3A4D"),
			"sky_horizon": Color("#C28E63"),
			"sun_color": Color("#FFE5B8"),
			"diorama": "rome",
			"subtitle": "Miniature Colosseum, Cypresses & Sunlit Piazza",
			"streets": [
				"Vicolo Corto", "Vicolo Stretto",
				"Bastioni Gran Sasso", "Viale Monterosa", "Viale Vesuvio",
				"Via Accademia", "Corso Ateneo", "Piazza Università",
				"Via Verdi", "Corso Raffaello", "Piazza Dante",
				"Via Marco Polo", "Corso Magellano", "Largo Colombo",
				"Viale Costantino", "Viale Traiano", "Piazza Giulio Cesare",
				"Via Roma", "Corso Impero", "Largo Augusto",
				"Via Condotti", "Piazza Navona"
			],
			"railroads": ["Stazione Termini", "Stazione Tiburtina", "Stazione Ostiense", "Fiumicino Express"],
			"utilities": ["Società Elettrica", "Acquedotto Romano"],
			"taxes": ["Tassa Patrimoniale", "Tassa di Lusso"],
		},
		{
			"id": "mumbai",
			"name": "Mumbai / India Edition",
			"region": "South Asia",
			"currency": "₹",
			"board_color": Color("#C6E5C9"),
			"sky_top": Color("#1B2845"),
			"sky_horizon": Color("#B86B4B"),
			"sun_color": Color("#FFD99C"),
			"diorama": "mumbai",
			"subtitle": "Gateway of India, Marine Drive Traffic & Coastal Train",
			"streets": [
				"Guwahati", "Bhubaneswar",
				"Panaji (Goa)", "Agra", "Vadodara",
				"Ludhiana", "Patna", "Bhopal",
				"Indore", "Nagpur", "Kochi",
				"Lucknow", "Chandigarh", "Jaipur",
				"Pune", "Hyderabad", "Ahmedabad",
				"Kolkata", "Chennai", "Bengaluru",
				"New Delhi", "Mumbai (Marine Dr)"
			],
			"railroads": ["Chennai Central", "Howrah Junction", "New Delhi Station", "Chhatrapati Shivaji"],
			"utilities": ["Tata Power Grid", "Jal Board Water"],
			"taxes": ["Income Tax", "Super Tax"],
		},
		{
			"id": "tokyo",
			"name": "Cherry Blossom Tokyo",
			"region": "East Asia",
			"currency": "¥",
			"board_color": Color("#E5D7DE"),
			"sky_top": Color("#241933"),
			"sky_horizon": Color("#B06C8A"),
			"sun_color": Color("#FFE4EC"),
			"diorama": "tokyo",
			"subtitle": "Drifting Sakura Petals, Shinkansen Loop & Glowing Pagoda",
			"streets": [
				"Asakusa Alley", "Ueno Park",
				"Akihabara Electric", "Kanda Books", "Ochanomizu",
				"Ikebukuro", "Shimokitazawa", "Kichijoji",
				"Nakano Broadway", "Harajuku Takeshita", "Yoyogi Park",
				"Meguro River", "Daikanyama", "Ebisu Garden",
				"Odaiba Bay", "Roppongi Hills", "Azabu-Juban",
				"Omotesando", "Aoyama", "Marunouchi",
				"Ginza", "Shibuya Crossing"
			],
			"railroads": ["Tokyo Station", "Shinjuku Station", "Shibuya Line", "Haneda Express"],
			"utilities": ["TEPCO Power", "Tokyo Waterworks"],
			"taxes": ["Ward Tax", "Luxury Tax"],
		},
		{
			"id": "seoul",
			"name": "Seoul Neon Metro",
			"region": "East Asia",
			"currency": "₩",
			"board_color": Color("#CBD4E2"),
			"sky_top": Color("#0F172A"),
			"sky_horizon": Color("#3B346E"),
			"sun_color": Color("#C4D7FF"),
			"diorama": "seoul",
			"subtitle": "N Seoul Tower Dusk Glow, Han River Bridge & Neon Streets",
			"streets": [
				"Insa-dong", "Bukchon Hanok",
				"Hongdae", "Sinchon", "Yeonnam-dong",
				"Itaewon", "Hannam-dong", "Seongsu-dong",
				"Dongdaemun", "Myeongdong", "Euljiro",
				"Yeouido Park", "Gwanghwamun", "Jongno",
				"Jamsil Lotte", "Apgujeong", "Garosu-gil",
				"Samseong-dong", "Seocho", "Banpo Bridge",
				"Cheongdam-dong", "Gangnam"
			],
			"railroads": ["Seoul Station", "KTX Yongsan", "Incheon AREX", "Gimpo Line"],
			"utilities": ["KEPCO Power", "Arisu Water"],
			"taxes": ["Metro Income Tax", "Luxury Tax"],
		},
		{
			"id": "sydney",
			"name": "Sydney Harbour",
			"region": "Oceania",
			"currency": "A$",
			"board_color": Color("#C8E4E6"),
			"sky_top": Color("#134263"),
			"sky_horizon": Color("#6CB4D1"),
			"sun_color": Color("#FFF9E5"),
			"diorama": "sydney",
			"subtitle": "Opera House Sails, Harbour Ferries & Sunlit Water Shader",
			"streets": [
				"Newtown", "Surry Hills",
				"Glebe Point", "Balmain", "Paddington",
				"Parramatta", "Chatswood", "North Sydney",
				"Manly Beach", "Coogee Bay", "Cronulla",
				"Darling Harbour", "Barangaroo", "The Rocks",
				"Double Bay", "Rose Bay", "Vaucluse",
				"Bondi Beach", "Kirribilli", "Point Piper",
				"Circular Quay", "Sydney Harbour"
			],
			"railroads": ["Central Station", "Wynyard Line", "Harbour Ferry", "Sydney Airport"],
			"utilities": ["Ausgrid Power", "Sydney Water"],
			"taxes": ["Income Tax", "Harbour Levy"],
		},
		{
			"id": "dubai",
			"name": "Dubai Skyline",
			"region": "Middle East",
			"currency": "AED ",
			"board_color": Color("#E5DFC8"),
			"sky_top": Color("#1D2A44"),
			"sky_horizon": Color("#C98E4B"),
			"sun_color": Color("#FFE6B3"),
			"diorama": "dubai",
			"subtitle": "Burj Spire Silhouette, Dancing Fountains & Golden Hour",
			"streets": [
				"Al Fahidi", "Deira Gold Souk",
				"Bur Dubai", "Al Karama", "Al Quoz Arts",
				"Dubai Creek", "Jumeirah Village", "Al Barsha",
				"Dubai Silicon", "Business Bay", "City Walk",
				"JBR Walk", "Dubai Marina", "Bluewaters Island",
				"Madinat Jumeirah", "DIFC Gate", "Emirates Hills",
				"Jumeirah Bay", "Dubai Hills", "Museum District",
				"Palm Jumeirah", "Downtown Burj"
			],
			"railroads": ["Red Line Metro", "Palm Monorail", "DXB Terminal 3", "Marina Tram"],
			"utilities": ["DEWA Power", "DEWA Water"],
			"taxes": ["Municipality Fee", "Luxury Levy"],
		},
		{
			"id": "cairo",
			"name": "Cairo & Nile",
			"region": "Africa",
			"currency": "EGP ",
			"board_color": Color("#E6DBC2"),
			"sky_top": Color("#2A2438"),
			"sky_horizon": Color("#C48A52"),
			"sun_color": Color("#FFDF9E"),
			"diorama": "cairo",
			"subtitle": "Great Pyramids Diorama & Felucca Sailboats on the Nile",
			"streets": [
				"Khan el-Khalili", "Old Cairo",
				"Shubra", "Abbasiya", "Dokki",
				"Mohandessin", "Agouza", "Manial Island",
				"Heliopolis", "Nasr City", "Maadi",
				"Garden City", "Tahrir Square", "Kasr El Nil",
				"New Cairo", "Sheikh Zayed", "Smart Village",
				"Nile Corniche", "Gezira Club", "Grand Museum",
				"Zamalek", "Giza Plateau"
			],
			"railroads": ["Ramses Station", "Cairo Metro", "Nile Ferry", "Cairo Int'l Hub"],
			"utilities": ["Nile Hydro Power", "Cairo Waterworks"],
			"taxes": ["Income Tax", "Antiquities Tax"],
		},
		{
			"id": "world_tour",
			"name": "World Tour Grand Edition",
			"region": "Global",
			"currency": "M$",
			"board_color": Color("#C6E5C9"),
			"sky_top": Color("#0F2420"),
			"sky_horizon": Color("#2B5C50"),
			"sun_color": Color("#FFF3D6"),
			"diorama": "world_tour",
			"subtitle": "Rotating Golden Globe Encircled by Miniature World Wonders",
			"streets": [
				"Cairo", "Athens",
				"Rio de Janeiro", "Buenos Aires", "Mexico City",
				"Cape Town", "Nairobi", "Istanbul",
				"Madrid", "Rome", "Amsterdam",
				"Toronto", "Chicago", "San Francisco",
				"Mumbai", "Singapore", "Seoul",
				"Sydney", "Paris", "London",
				"Tokyo", "New York"
			],
			"railroads": ["Orient Express", "Eurostar Line", "Shinkansen Bullet", "Trans-Global Air"],
			"utilities": ["Global Solar Grid", "Ocean Desalination"],
			"taxes": ["Customs Duty", "World Wealth Tax"],
		},
	]

func get_map(map_id: String) -> Dictionary:
	for m in maps:
		if m["id"] == map_id:
			return m
	return maps[0]

func build_spaces(map_id: String) -> Array[Dictionary]:
	var m := get_map(map_id)
	var spaces: Array[Dictionary] = []
	spaces.resize(40)
	var rr_idx := 0
	var util_idx := 0
	var tax_idx := 0

	# Map street indices lookup
	var street_map := {}
	for i in range(STREET_INDICES.size()):
		street_map[STREET_INDICES[i]] = i

	for i in range(40):
		if i == 0:
			spaces[i] = {"index": 0, "type": "go", "name": "GO", "subtitle": "Collect 200"}
		elif i == 10:
			spaces[i] = {"index": 10, "type": "jail", "name": "Jail", "subtitle": "Just Visiting"}
		elif i == 20:
			spaces[i] = {"index": 20, "type": "free_parking", "name": "Free Parking", "subtitle": "Rest"}
		elif i == 30:
			spaces[i] = {"index": 30, "type": "go_to_jail", "name": "Go To Jail", "subtitle": "Direct"}
		elif i in [2, 17, 33]:
			spaces[i] = {"index": i, "type": "chest", "name": "Community Chest", "subtitle": "Draw Card"}
		elif i in [7, 22, 36]:
			spaces[i] = {"index": i, "type": "chance", "name": "Chance", "subtitle": "Draw Card"}
		elif i in [5, 15, 25, 35]:
			spaces[i] = {
				"index": i,
				"type": "railroad",
				"name": m["railroads"][rr_idx],
				"price": 200,
				"mortgage": 100,
				"group": -1,
			}
			rr_idx += 1
		elif i in [12, 28]:
			spaces[i] = {
				"index": i,
				"type": "utility",
				"name": m["utilities"][util_idx],
				"price": 150,
				"mortgage": 75,
				"group": -2,
			}
			util_idx += 1
		elif i in [4, 38]:
			var amt := 200 if i == 4 else 100
			spaces[i] = {
				"index": i,
				"type": "tax",
				"name": m["taxes"][tax_idx],
				"amount": amt,
			}
			tax_idx += 1
		elif street_map.has(i):
			var si: int = street_map[i]
			var price: int = STREET_PRICES[si]
			spaces[i] = {
				"index": i,
				"type": "property",
				"name": m["streets"][si],
				"group": STREET_GROUPS[si],
				"color": GROUP_COLORS[STREET_GROUPS[si]],
				"price": price,
				"mortgage": price / 2,
				"house_cost": STREET_HOUSE_COSTS[si],
				"rents": STREET_RENTS[si],
			}
	return spaces

func build_chance_deck(map_id: String) -> Array[Dictionary]:
	var m := get_map(map_id)
	var cur: String = m["currency"]
	var top_prop: String = m["streets"][21]
	var mid_prop: String = m["streets"][13]
	var pink_prop: String = m["streets"][5]
	var rr0: String = m["railroads"][0]
	return [
		{"text": "Advance to GO. Collect %s200." % cur, "action": "move_to", "target": 0, "collect_go": true},
		{"text": "Advance to %s. If you pass GO, collect %s200." % [mid_prop, cur], "action": "move_to", "target": 24, "collect_go": true},
		{"text": "Advance to %s. If you pass GO, collect %s200." % [pink_prop, cur], "action": "move_to", "target": 11, "collect_go": true},
		{"text": "Advance to nearest Utility. Pay 10x dice roll if owned.", "action": "nearest_utility"},
		{"text": "Advance to nearest Railroad. Pay double rent if owned.", "action": "nearest_railroad"},
		{"text": "Advance to nearest Railroad. Pay double rent if owned.", "action": "nearest_railroad"},
		{"text": "Bank pays you dividend of %s50." % cur, "action": "gain", "amount": 50},
		{"text": "Get Out of Jail Free. Keep until needed or traded.", "action": "jail_card"},
		{"text": "Go Back 3 Spaces.", "action": "move_rel", "delta": -3},
		{"text": "Go directly to Jail. Do not pass GO, do not collect %s200." % cur, "action": "go_jail"},
		{"text": "General repairs: Pay %s25 per House and %s100 per Hotel." % [cur, cur], "action": "repairs", "house": 25, "hotel": 100},
		{"text": "Speeding fine: Pay %s15." % cur, "action": "pay", "amount": 15},
		{"text": "Take a trip to %s. Collect %s200 if you pass GO." % [rr0, cur], "action": "move_to", "target": 5, "collect_go": true},
		{"text": "Take a walk to %s." % top_prop, "action": "move_to", "target": 39, "collect_go": true},
		{"text": "Elected Chairman of the Board. Pay each player %s50." % cur, "action": "pay_each", "amount": 50},
		{"text": "Your building loan matures. Collect %s150." % cur, "action": "gain", "amount": 150},
	]

func build_chest_deck(map_id: String) -> Array[Dictionary]:
	var m := get_map(map_id)
	var cur: String = m["currency"]
	return [
		{"text": "Advance to GO. Collect %s200." % cur, "action": "move_to", "target": 0, "collect_go": true},
		{"text": "Bank error in your favor. Collect %s200." % cur, "action": "gain", "amount": 200},
		{"text": "Doctor's fee. Pay %s50." % cur, "action": "pay", "amount": 50},
		{"text": "From sale of stock you get %s50." % cur, "action": "gain", "amount": 50},
		{"text": "Get Out of Jail Free. Keep until needed or traded.", "action": "jail_card"},
		{"text": "Go directly to Jail. Do not pass GO, do not collect %s200." % cur, "action": "go_jail"},
		{"text": "Holiday fund matures. Receive %s100." % cur, "action": "gain", "amount": 100},
		{"text": "Income tax refund. Collect %s20." % cur, "action": "gain", "amount": 20},
		{"text": "It is your birthday! Collect %s10 from every player." % cur, "action": "collect_each", "amount": 10},
		{"text": "Life insurance matures. Collect %s100." % cur, "action": "gain", "amount": 100},
		{"text": "Pay hospital fees of %s100." % cur, "action": "pay", "amount": 100},
		{"text": "Pay school fees of %s50." % cur, "action": "pay", "amount": 50},
		{"text": "Receive %s25 consultancy fee." % cur, "action": "gain", "amount": 25},
		{"text": "Street repairs: Pay %s40 per House and %s115 per Hotel." % [cur, cur], "action": "repairs", "house": 40, "hotel": 115},
		{"text": "Won second prize in a city design contest. Collect %s10." % cur, "action": "gain", "amount": 10},
		{"text": "You inherit %s100." % cur, "action": "gain", "amount": 100},
	]
