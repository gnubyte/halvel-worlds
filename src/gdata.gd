extends RefCounted
class_name GDATA

## All game content: areas, spawns, NPCs, dialogue, enemies, items, quests.
## Map tile codes:
##   G grass  P path  W water  T tree  N pine  H house  F fountain
##   f flower m mushroom k crystal r rock  S snow  I ice  U mountain wall
##   C cave floor c cave wall  s stone floor  w castle wall  E elder house
##   x exit/door pad  B boulder (solid)  A arena stone

const TILE := 16
const SCR_W := 40   # tiles 640px
const SCR_H := 23   # 368 -> clamp camera

# ---------------------------------------------------------------- area defs
# Each: name, music, rows (strings), palette per row, npcs, enemies, chests,
# exits (tile code x pads with target), signs.
const AREAS := {
	"village": {
		"title": "Willowbrook Village",
		"music": "village",
		"ambient": Color8(30, 40, 60, 40),
		"rows": [
			"GGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGG",
			"GggGGGGGGGGGGGGGGGGGGGGGGGGGgGGGGGGGGGGG",
			"GGGGGTHHHHHHTGGGGGGGGGTHHHHHHTGGGGGGGGGG",
			"GggGGTHHHHHHTGGGGGGGGGGTHHHHHHTGgGGGGGGG",
			"GGGGGGGGGPGGGGGGGGGGGGGGGGPPGGGGGGGGGGGG",
			"GgGGGGGGGPPPPPPPPPPPPPPPPPPPGGGGGGGGGGGG",
			"GGGGGGGGGGGGGGPPGGGGGGGGGPGGGGGGGGGGGGGG",
			"GGgGGGGGGGGGGGPPGGGGGGFGGGPGGGGGGGGGGGGG",
			"GGGGGGGGGGGGGGPPGGGGGGGGGGPGGGGGGGGGGGGG",
			"GTHHHHHHTGGGGGPPGGGGGGGGGGPGGGTHHHHHHTGG",
			"GTHHHHHHTGGGGGPPPPPPPPPPPPPGGGTHHHHHHTGg",
			"GGGGGGGGGGGGGGGGGGPPGGGGGGGGGGGGGGGGGGGG",
			"GgGGGGGGGGGGGGGGGGGPPPPPPPPPPPPPPGGGGGGG",
			"GGGGGGGGGGGGGggGGGGGGGGGGGGGGPPGGGGGGGGG",
			"GGGGGGGGGGGGGGGGGGGGGGGGGGGGGPPGGGGGGGGG",
			"GGGGGGGGGGGGGGGGGGGGGGGGGGGGGGPPGGGGGGGG",
			"GGgGGGGGGGGGGGGGGGGGGGGGGGGGGGPPGGGGGGGG",
			"GGGGGGGGGGGGGGGGGGGGGGGGGGGGGGPPGGGGGGGG",
			"GGGGGGGGGGGGGGGGGGGGGGGGGGGGGPPGGGGGGGGG",
			"GGGGGGGGGGGGGGGGGGGGGGGGGGGGGPPGGGGGGGGG",
			"GGGGGGGGGGGGGGGGGGGGGGGGGGGGGPPGGGGGGGGG",
			"GGGGGGGGGGGGGGGGGGGGGGGGGGGGPPGGGGGGGGGG",
			"GGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGG",
		],
		"props": [
			{"c": "f", "x": 4, "y": 1}, {"c": "f", "x": 8, "y": 20}, {"c": "f", "x": 30, "y": 2},
			{"c": "f", "x": 1, "y": 16}, {"c": "f", "x": 24, "y": 14},
		],
		"npcs": [
			{"id": "elder", "name": "Elder Rowan", "skin": "elder", "x": 17, "y": 10, "quest": "elder", "lines": [
				"Ah... awake at last, young traveler. The night the sky split, a shadow crawled beneath the kingdom.",
				"Three tasks weigh on us. Speak with Mira of the forest, seek the blade of the caverns, and when you are strong... face the Shadow King in his castle.",
				"The south road leads to the Whispering Forest. Take this coin purse -- every hero starts somewhere.",
			]},
			{"id": "mira", "name": "Mira the Hunter", "skin": "villager_woman", "x": 30, "y": 11, "quest": "forest", "lines": [
				"The forest path is just past the well, south-east. Beasts have crept closer since the shadows woke.",
			]},
			{"id": "smith", "name": "Smith Torvald", "skin": "shopkeep", "x": 10, "y": 11, "shop": true, "lines": [
				"An iron sword for a fledgling hero? Aye, I can equip ye -- press the shop button in the talk window.",
			]},
			{"id": "kid", "name": "Toby", "skin": "kid", "x": 22, "y": 5, "lines": [
				"Grandpa says a dragon nests up in the mountains! I wanna see it!",
				"Watch out for the bats in the caves. They're spooky!",
			]},
			{"id": "guard", "name": "Watchman Bram", "skin": "guardman", "x": 33, "y": 12, "lines": [
				"Castle road is north-east, past the mountains. Only the brave go that way now.",
			]},
		],
		"enemies": [],
		"chests": [{"x": 3, "y": 13, "gold": 30}],
		"digs": [{"x": 25, "y": 1, "gold": 25}, {"x": 35, "y": 15, "item": "potion"}],
		"exits": [{"x": 28, "y": 22, "to": "forest", "tx": 20, "ty": 3, "label": "Whispering Forest"}],
		"signs": [{"x": 27, "y": 20, "text": "South road: Whispering Forest"}],
	},
	"forest": {
		"title": "Whispering Forest",
		"music": "forest",
		"ambient": Color8(20, 60, 30, 70),
		"rows": [
			"GGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGG",
			"GTTGGgGGTTGGGGTTGGGGGGTTGGGGGGGGGGGGGGGG",
			"GTTGGGGGTTGGgGGTTGGGGGGTTGGGGGGGGGGGGGGG",
			"GGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGG",
			"GggGGGGTGGGGGGGGGGGTTGGGGGGGGGGGGGGGGGGG",
			"GGGGGGGGGGGGGGGGGGGGGGGGGGGGGPPPPGGGGGGG",
			"GTTGGGGGGGGGGGGGGGGGGGGGGGGGGPGGGGGGGGGG",
			"GTTGGGGGGGmmGGGGGGGGGGGGGGGGGPGGGGGGGGGG",
			"GGGGGGGGGGGGGGGGGGGGGGGGGGGGGPPGGGGGGGGG",
			"GGGGGGGGGGGGGGGGGGGGGGGGGGGGGPPGGGGGGGGG",
			"GGGGGGGGGGGGGGGGGGGGGGGGGGGGGPPGGGGGGGGG",
			"GGGGGGGGGGGGGGGGGGGGGGGGGGGGGPPPPPPPPPGG",
			"GGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGPPGG",
			"GTTGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGPPGG",
			"GTTGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGPPGG",
			"GGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGPPGGG",
			"GgGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGPPGGGG",
			"GGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGPPGGGGG",
			"GGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGPPGGGGGG",
			"GGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGPPGGGGGGG",
			"GGGGGGGGGGGGGGGGGGGGGGGGGGGGGGPPGGGGGGGG",
			"GGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGG",
			"GGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGG",
		],
		"props": [
			{"c": "f", "x": 2, "y": 15}, {"c": "m", "x": 12, "y": 8}, {"c": "m", "x": 20, "y": 17},
			{"c": "f", "x": 31, "y": 4},
		],
		"npcs": [
			{"id": "mira", "name": "Mira the Hunter", "skin": "villager_woman", "x": 30, "y": 11, "quest": "forest", "lines": [
				"Beasts have crept close to the glades since the shadow woke. Three of them prowl the paths.",
				"Drive them off, hunter. The forest will sing again, and you will not go unrewarded.",
			]},
			{"id": "spirit", "name": "Forest Spirit", "skin": "spirit", "x": 34, "y": 12, "quest": "spirit", "lines": [
				"...the trees remember when the shadow first stirred... beasts haunt these glades...",
				"Thin the beasts, then see Mira. The forest will remember your kindness.",
			]},
		],
		"enemies": [
			{"skin": "blob", "hp": 14, "atk": 4, "xp": 8, "gold": 5, "x": 8, "y": 6, "label": "Glade Blob"},
			{"skin": "blob", "hp": 14, "atk": 4, "xp": 8, "gold": 5, "x": 16, "y": 14, "label": "Glade Blob"},
			{"skin": "bat", "hp": 12, "atk": 5, "xp": 9, "gold": 6, "x": 26, "y": 9, "label": "Cave Bat", "ailment": "poison", "ailment_chance": 0.25},
			{"skin": "blob", "hp": 16, "atk": 5, "xp": 9, "gold": 6, "x": 30, "y": 18, "label": "Glade Blob"},
		],
		"chests": [
			{"x": 5, "y": 17, "item": "potion"},
			{"x": 36, "y": 3, "gold": 40},
			{"x": 2, "y": 19, "item": "leather_cuirass"},
		],
		"digs": [{"x": 10, "y": 18, "gold": 20}, {"x": 33, "y": 16, "item": "potion"}],
		"exits": [
			{"x": 19, "y": 0, "to": "village", "tx": 28, "ty": 21, "label": "Willowbrook"},
			{"x": 38, "y": 12, "to": "cave", "tx": 3, "ty": 11, "label": "Crystal Caverns"},
		],
		"signs": [{"x": 33, "y": 6, "text": "Cavern mouth lies east"}],
	},
	"cave": {
		"title": "Crystal Caverns",
		"music": "cave",
		"ambient": Color8(10, 10, 30, 110),
		"darkness": true,
		"rows": [
			"cccccccccccccccccccccccccccccccccccccccc",
			"cCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCC",
			"cCkkCCCCCCCCCkkkkCCCCCCCCCCCCkkCCCCCCCCC",
			"cCkCCCrrCCCCCCkkCCCkkCCCCCCkkkkCCCCCCCCC",
			"cCCCCCCCCCCCCCCCCCCCkkCCCCCCCCCCCCCCCCCC",
			"cCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCc",
			"cCCkkCCCCCCkkkkCCCCCCkkkkCCCCCCCkkCCCCCc",
			"cCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCcc",
			"cCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCC",
			"cCkkCCCCCCkkkkkkCCCCCCkkCCCCCCCCCkkCCCCc",
			"cCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCC",
			"cCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCC",
			"cCCCCCkkCCCCCCkkkkkkCCCCCCkkkkCCCCCCkkCc",
			"cCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCC",
			"cCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCc",
			"cCkkCCCCCCCkkkkCCCCCCkkkkCCCCCCkkCCCCCCc",
			"cCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCC",
			"cCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCC",
			"cCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCC",
			"cCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCC",
			"cccccccccccccccccccccccccccccccccccccccc",
		],
		"props": [
			{"c": "k", "x": 10, "y": 8}, {"c": "k", "x": 25, "y": 16}, {"c": "r", "x": 14, "y": 4},
		],
		"npcs": [
			{"id": "hermit", "name": "Cave Hermit Ozul", "skin": "elder", "x": 20, "y": 10, "quest": "sword", "lines": [
				"The blade of dawn sleeps in the deep hall, past the golem guardian. Brass it carries; light it yearns to shed.",
				"Prove yourself to the guardian and the hall opens.",
			]},
		],
		"enemies": [
			{"skin": "bat", "hp": 24, "atk": 7, "xp": 16, "gold": 12, "x": 8, "y": 5, "label": "Cave Bat", "ailment": "poison", "ailment_chance": 0.15},
			{"skin": "bat", "hp": 24, "atk": 7, "xp": 16, "gold": 12, "x": 30, "y": 6, "label": "Cave Bat", "ailment": "poison", "ailment_chance": 0.15},
			{"skin": "golem", "hp": 40, "atk": 9, "xp": 30, "gold": 25, "x": 12, "y": 15, "miniboss": "Golem Warden", "label": "Golem Warden"},
			{"skin": "golem", "hp": 34, "atk": 8, "xp": 22, "gold": 18, "x": 27, "y": 17, "label": "Cave Golem"},
		],
		"chests": [
			{"x": 6, "y": 18, "item": "potion"},
			{"x": 33, "y": 2, "gold": 60},
			{"x": 20, "y": 5, "item": "magic_sword", "bosslock": "Golem Warden"},
			{"x": 37, "y": 17, "item": "frost_cloak"},
		],
		"digs": [{"x": 3, "y": 3, "gold": 30}, {"x": 30, "y": 11, "item": "potion"}],
		"exits": [
			{"x": 1, "y": 11, "to": "forest", "tx": 36, "ty": 12, "label": "Forest"},
			{"x": 20, "y": 19, "to": "mountain", "tx": 20, "ty": 3, "label": "Mountain Pass"},
		],
		"signs": [{"x": 18, "y": 19, "text": "The pass continues upward"}],
	},
	"mountain": {
		"title": "Forgotten Mountains",
		"music": "mountain",
		"ambient": Color8(200, 220, 255, 40),
		"rows": [
			"SSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSS",
			"SSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSS",
			"SSSIIIIISSSSIIIIIISSSSSSIIIIIISSSSSSSSSS",
			"SSSIIIIISSSSIIIIIISSSSSSIIIIIISSSSSSSSSS",
			"SSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSS",
			"SSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSS",
			"SSIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIISS",
			"SSIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIISs",
			"SSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSS",
			"SSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSS",
			"SSIIIIIIISSIIIIIIIIIIIIIIISSIIIIIIIIIISS",
			"SSIIIIIIISSIIIIIIIIIIIIIIISSIIIIIIIIIIsS",
			"SSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSS",
			"SSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSS",
			"SSIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIISS",
			"SSIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIISs",
			"SSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSS",
			"SSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSS",
			"SSIIIIIIIIIIISSIIIUUUUUUUUSSIIIIIIIIIISS",
			"SSIIIIIIIIIIISSIIIUUUUUUUUSSIIIIIIIIIIsS",
			"SSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSS",
			"SSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSS",
			"SSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSS",
		],
		"props": [
			{"c": "r", "x": 6, "y": 9}, {"c": "r", "x": 33, "y": 13}, {"c": "r", "x": 17, "y": 17},
		],
		"npcs": [],
		"enemies": [
			{"skin": "bat", "hp": 30, "atk": 9, "xp": 24, "gold": 18, "x": 7, "y": 8, "label": "Frost Bat", "ailment": "poison", "ailment_chance": 0.2},
			{"skin": "golem", "hp": 42, "atk": 11, "xp": 34, "gold": 26, "x": 26, "y": 12, "label": "Mountain Golem"},
			{"skin": "knight", "hp": 44, "atk": 12, "xp": 38, "gold": 30, "x": 10, "y": 17, "label": "Frost Knight"},
			{"skin": "knight", "hp": 44, "atk": 12, "xp": 38, "gold": 30, "x": 32, "y": 17, "label": "Frost Knight"},
			{"skin": "dragon", "hp": 80, "atk": 14, "xp": 60, "gold": 50, "x": 20, "y": 5, "miniboss": "Elder Wyrm", "label": "Elder Wyrm"},
		],
		"chests": [
			{"x": 3, "y": 20, "item": "potion"},
			{"x": 36, "y": 2, "gold": 80},
			{"x": 37, "y": 20, "item": "dawn_ring"},
		],
		"digs": [{"x": 15, "y": 10, "item": "potion"}, {"x": 24, "y": 16, "gold": 45}],
		"exits": [
			{"x": 20, "y": 1, "to": "cave", "tx": 20, "ty": 17, "label": "Caverns"},
			{"x": 20, "y": 21, "to": "courtyard", "tx": 20, "ty": 19, "label": "Castle Courtyard"},
		],
		"signs": [{"x": 21, "y": 21, "text": "Beyond lies the Shadow Castle"}],
	},
	"castle": {
		"title": "Shadow Castle",
		"music": "castle",
		"ambient": Color8(20, 10, 40, 120),
		"darkness": true,
		"rows": [
			"wwwwwwwwwwwwwwwwwwwwwwwwwwwwwwwwwwwwwwww",
			"wwwwwwwwwwwwwwwwwwwwwwwwwwwwwwwwwwwwwwww",
			"wssssssssssssssssssssssssssssssssssssssw",
			"wssssssssssssssssssssssssssssssssssssssw",
			"wsswwwwwwwsswwwwwwwwwsswwwwwwwwsswwwwwws",
			"wsssssssssssssssssssssssssssssssssssssss",
			"wsssssssssssssssssssssssssssssssssssssss",
			"wsswwwwwwsssswwwwwwwwwsssswwwwwwwsssswws",
			"wsssssssssssssssssssssssssssssssssssssss",
			"wssssssssssssssssssssssssssssssssssssssw",
			"wsswwwwwsswwwwwwwwwsswwwwwwwwwwwsswwwwss",
			"wsssssssssssssssssssssssssssssssssssssss",
			"wsssssssssssssssssssssssssssssssssssssss",
			"wsswwwwwwwsssswwwwwwwsssswwwwwwwwsssswww",
			"wssssssssssssssssssssssssssssssssssssssw",
			"wsssssssssssssssssssssssssssssssssssssss",
			"wsswwwwwwsswwwwwwwwwwsswwwwwwwwwwsswwwws",
			"wsssssssssssssssssssssssssssssssssssssss",
			"wssssssssssssssssssssssssssssssssssssssw",
			"wsssssssssssssssssssssssssssssssssssssss",
			"wsssssssssssssssssssssssssssssssssssssss",
			"wwwwwwwwwwwwwwwwwwwwwwwwwwwwwwwwwwwwwwww",
			"wwwwwwwwwwwwwwwwwwwwwwwwwwwwwwwwwwwwwwww",
		],
		"props": [
			{"c": "k", "x": 5, "y": 5}, {"c": "k", "x": 34, "y": 15},
		],
		"npcs": [],
		"enemies": [
			{"skin": "wraith", "hp": 50, "atk": 13, "xp": 48, "gold": 40, "x": 8, "y": 6, "label": "Wraith", "ailment": "poison", "ailment_chance": 0.2},
			{"skin": "wraith", "hp": 50, "atk": 13, "xp": 48, "gold": 40, "x": 30, "y": 10, "label": "Wraith", "ailment": "poison", "ailment_chance": 0.2},
			{"skin": "knight", "hp": 55, "atk": 15, "xp": 55, "gold": 45, "x": 12, "y": 15, "label": "Shadow Knight"},
			{"skin": "king", "hp": 150, "atk": 18, "xp": 120, "gold": 200, "x": 20, "y": 3, "miniboss": "Shadow King", "final": true, "label": "Shadow King", "ailment": "stun", "ailment_chance": 0.2},
		],
		"chests": [
			{"x": 4, "y": 19, "item": "potion"},
			{"x": 36, "y": 18, "item": "potion"},
			{"x": 20, "y": 17, "gold": 100},
		],
		"digs": [{"x": 15, "y": 10, "item": "potion"}, {"x": 24, "y": 16, "gold": 45}],
		"exits": [
			{"x": 20, "y": 20, "to": "courtyard", "tx": 20, "ty": 3, "label": "Castle Courtyard"},
		],
		"signs": [{"x": 19, "y": 2, "text": "The throne of the Shadow King lies ahead"}],
	},
	"courtyard": {
		"title": "Shadow Castle Courtyard",
		"music": "castle",
		"ambient": Color8(20, 10, 40, 100),
		"darkness": true,
		"rows": [
			"wwwwwwwwwwwwwwwwwwwwwwwwwwwwwwwwwwwwwwww",
			"wssssssssssssssssssssssssssssssssssssssw",
			"wssssssssssssssssssssssssssssssssssssssw",
			"wssssssssssssssssssssssssssssssssssssssw",
			"wsssswwwwsssssssssssssssssssssswwwwssssw",
			"wsssswwwwsssssssssssssssssssssswwwwssssw",
			"wsssswwwwsssssssssssssssssssssswwwwssssw",
			"wssssssssssssssswsssssswsssssssssssssssw",
			"wssssssssssssssswsssssswsssssssssssssssw",
			"wsssswwwwsssssssssssssssssssssswwwwssssw",
			"wsssswwwwsssssssssssssssssssssswwwwssssw",
			"wsssswwwwsssssssssssssssssssssswwwwssssw",
			"wssssssssssssssssssssssssssssssssssssssw",
			"wssssssssssssssswsssssswsssssssssssssssw",
			"wsssswwwwssssssswsssssswssssssswwwwssssw",
			"wsssswwwwsssssssssssssssssssssswwwwssssw",
			"wsssswwwwsssssssssssssssssssssswwwwssssw",
			"wssssssssssssssssssssssssssssssssssssssw",
			"wssssssssssssssssssssssssssssssssssssssw",
			"wssssssssssssssssssssssssssssssssssssssw",
			"wssssssssssssssssssssssssssssssssssssssw",
			"wwwwwwwwwwwwwwwwwwwwswwwwwwwwwwwwwwwwwww",
		],
		"props": [
			{"c": "b", "x": 18, "y": 9}, {"c": "b", "x": 22, "y": 9},
			{"c": "b", "x": 18, "y": 15}, {"c": "b", "x": 22, "y": 15},
		],
		"npcs": [],
		"enemies": [
			{"skin": "knight", "hp": 60, "atk": 16, "xp": 58, "gold": 48, "x": 10, "y": 12, "label": "Courtyard Sentinel"},
			{"skin": "wraith", "hp": 52, "atk": 14, "xp": 50, "gold": 42, "x": 30, "y": 12, "label": "Gate Wraith"},
		],
		"chests": [{"x": 20, "y": 12, "gold": 120}],
		"digs": [{"x": 12, "y": 18, "item": "potion"}],
		"exits": [
			{"x": 20, "y": 21, "to": "mountain", "tx": 20, "ty": 20, "label": "Mountains"},
			{"x": 20, "y": 1, "to": "castle", "tx": 20, "ty": 19, "label": "Shadow Castle"},
		],
		"signs": [{"x": 19, "y": 19, "text": "The great doors stand ajar; the throne room lies beyond"}],
	},
}

# ------------------------------------------------------------------ items
# atk = weapon; def = armor; crit = crit-chance bonus; heal = use effect;
# price = shop cost; lore = one-line bestiary/inventory flavour.
const ITEMS := {
	"potion": {"name": "Health Potion", "heal": 20, "price": 15},
	"antidote": {"name": "Antidote", "cure": "poison", "price": 10},
	"wood_sword": {"name": "Wooden Sword", "atk": 3},
	"iron_sword": {"name": "Iron Sword", "atk": 6, "price": 60},
	"magic_sword": {"name": "Blade of Dawn", "atk": 12},
	"wood_shield": {"name": "Wooden Shield", "def": 2, "price": 40},
	"leather_cuirass": {"name": "Leather Cuirass", "def": 3},
	"frost_cloak": {"name": "Frost Cloak", "def": 4, "price": 90},
	"dawn_ring": {"name": "Dawn Ring", "def": 1, "crit": 0.15, "price": 120},
}

# ------------------------------------------------------------------ spells
# Learned from the Blade of Dawn (awakened by the Golem Warden's defeat) and
# leveled by hero level. mp = MP cost; power = damage/heal scalar.
const SPELLS := {
	"slash": {
		"name": "Righteous Slash",
		"mp": 6,
		"power": 1.6,
		"kind": "damage",
		"desc": "A blade of light cuts deep.",
		"text": "You call down a crimson arc!",
	},
	"dawnlight": {
		"name": "Dawnlight",
		"mp": 5,
		"power": 18,
		"kind": "heal",
		"desc": "Warm dawn mends 18 HP.",
		"text": "Warm dawnlight floods your wounds!",
	},
	"smite": {
		"name": "Smite",
		"mp": 4,
		"power": 1.15,
		"kind": "pierce",
		"desc": "Light that ignores 50% DEF.",
		"text": "Holy light tears through its guard!",
	},
}

# ------------------------------------------------------------------ status effects
# chance = chance to apply per hit; turns = duration in enemy turns.
const STATUSES := {
	"poison": {"name": "Poison", "dot": 3, "turns": 3, "col": Color8(120, 200, 90)},
	"stun": {"name": "Stun", "skip": true, "turns": 1, "col": Color8(255, 220, 120)},
}

# ------------------------------------------------------------------ enemy lore / names
# Keyed by skin (and optional per-area labels).
const ENEMY_LORE := {
	"blob": "A jellied slime that haunts the forest floor. Weak, but never alone.",
	"bat": "Cave bat with a shriek that rattles the bones.",
	"golem": "Stone-forged warden of the deep halls. Slow, but it hits like a falling wall.",
	"wraith": "A husk of the Shadow King's will. Its touch lingers.",
	"knight": "Fallen castle guard, still loyal to a dead crown.",
	"dragon": "The Elder Wyrm, last of the mountain drakes.",
	"king": "Shadow King. He who split the sky and crawled beneath the kingdom.",
}

# ------------------------------------------------------------------ achievements
const ACHIEVEMENTS := {
	"first_blood": {"name": "First Blood", "desc": "Win your first battle."},
	"beast_slayer": {"name": "Beast Slayer", "desc": "Defeat 10 enemies."},
	"blade_bearer": {"name": "Blade Bearer", "desc": "Claim the Blade of Dawn."},
	"golem_feller": {"name": "Golem Feller", "desc": "Defeat the Golem Warden."},
	"unbroken": {"name": "The Unbroken", "desc": "Win a boss fight without a single potion."},
	"treasure_hunter": {"name": "Treasure Hunter", "desc": "Open every chest."},
	"dig_deep": {"name": "Dig Deep", "desc": "Dig up a hidden cache."},
	"spellcaster": {"name": "Spellcaster", "desc": "Unlock the Blade of Dawn's spells."},
	"dragon_slayer": {"name": "Dragon Slayer", "desc": "Defeat the Elder Wyrm."},
	"shadow_lifted": {"name": "Shadow Lifted", "desc": "Defeat the Shadow King."},
}

# New Game+ — applied when the hero starts a fresh run from the victory screen.
const NGPLUS := {
	"hp_mult": 1.6,
	"atk_mult": 1.4,
	"xp_mult": 1.5,
	"gold_mult": 2.0,
	"spell_bonus": 1.25,
}

# ------------------------------------------------------------------ quests
# state: 0 hidden, 1 active, 2 ready, 3 done
const QUESTS := {
	"elder": {
		"name": "The Elder's Ask",
		"giver": "elder",
		"give": "Speak with Elder Rowan in Willowbrook.",
		"goal": "Visit Mira the Hunter and hear her counsel.",
		"target_npc": "mira",
		"reward_gold": 40,
		"reward_xp": 20,
	},
	"forest": {
		"name": "Beasts of the Glade",
		"giver": "mira",
		"give": "Drive off the forest beasts. Defeat any 3 creatures in the Whispering Forest.",
		"goal": "Defeat 3 monsters in the forest.",
		"need_kills": 3,
		"reward_gold": 60,
		"reward_xp": 40,
		"reward_item": "wood_shield",
	},
	"spirit": {
		"name": "A Song for the Forest",
		"giver": "spirit",
		"give": "The forest asks the same task: thin the beasts, then return to Mira.",
		"goal": "Return to Mira when the beasts are culled.",
		"linked": "forest",
		"reward_xp": 30,
	},
	"sword": {
		"name": "The Blade of Dawn",
		"giver": "hermit",
		"give": "Find the sealed chest in the deep hall. The golem guardian holds its key.",
		"goal": "Defeat the Golem Warden and claim the blade.",
		"reward_gold": 50,
		"reward_item": "iron_sword",
	},
}

static func area(a: String) -> Dictionary:
	return AREAS.get(a, {})

static func tile_at(a: Dictionary, tx: int, ty: int) -> String:
	var rows: Array = a["rows"]
	if ty < 0 or ty >= rows.size():
		return " "
	var r: String = rows[ty]
	if tx < 0 or tx >= r.length():
		return " "
	return r[tx]

static func solid(a: Dictionary, tx: int, ty: int) -> bool:
	var t := tile_at(a, tx, ty)
	# obstacles only: trees, house bodies, fountain, cave/castle walls.
	# ground (G grass, g flowers, P path, C cave floor, s stone, S snow, I ice, U
	# mountain floor, k/m/r small decals) is walkable.
	return t in ["T", "N", "H", "F", "c", "w", "B", "E", "x", "W"]
