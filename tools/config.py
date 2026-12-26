"""Model, character skeleton and map definitions for the Onslaught asset build.

All coordinates in this file (unless stated) are in the OpenSCAD authoring frame:
X = right (east), Y = forward (north), Z = up, meters.
The build converts to the Godot frame: (x, y, z)_godot = (x_scad, z_scad, -y_scad).
"""

# ---------------------------------------------------------------------- weapons
# Weapon frame: origin near the grip/trigger, +Y = muzzle direction, +Z = up.
WEAPONS = [
    {
        "name": "ka_bar_knife", "group": "weapons", "scad": "weapons/knife_ka_bar.scad",
        "parts": [
            ("knife_blade", "steel_dark", "knife"),
            ("knife_fittings", "steel_light", "knife"),
            ("knife_grip", "leather_brown", "knife"),
        ],
    },
    {
        "name": "m1911_pistol", "group": "weapons", "scad": "weapons/pistol_m1911.scad",
        "parts": [
            ("pistol_slide", "steel_dark", "pistol"),
            ("pistol_frame", "steel_parkerized", "pistol"),
            ("pistol_grip", "wood_walnut", "pistol"),
        ],
    },
    {
        "name": "dual_m1911", "group": "weapons", "scad": "weapons/dual_pistols.scad",
        "parts": [
            ("dual_slides", "steel_dark", "pistols"),
            ("dual_frames", "steel_parkerized", "pistols"),
            ("dual_grips", "wood_walnut", "pistols"),
        ],
    },
    {
        "name": "mp5_smg", "group": "weapons", "scad": "weapons/smg_mp5.scad",
        "parts": [
            ("mp5_metal", "steel_dark", "mp5"),
            ("mp5_polymer", "polymer_black", "mp5"),
        ],
    },
    {
        "name": "m67_grenade", "group": "weapons", "scad": "weapons/grenade_m67.scad",
        "parts": [
            ("grenade_body", "grenade_olive", "m67"),
            ("grenade_fuze", "steel_light", "m67"),
        ],
    },
    {
        "name": "remington_870", "group": "weapons", "scad": "weapons/shotgun_remington_870.scad",
        "parts": [
            ("shotgun_metal", "steel_dark", "shotgun"),
            ("shotgun_wood", "wood_walnut", "shotgun"),
            ("shotgun_rubber", "rubber_black", "shotgun"),
        ],
    },
    {
        "name": "awm_sniper", "group": "weapons", "scad": "weapons/sniper_awm.scad",
        "parts": [
            ("awm_stock", "polymer_od", "awm"),
            ("awm_metal", "steel_dark", "awm"),
            ("awm_scope", "polymer_black", "awm"),
            ("awm_lens", "glass_lens", "awm"),
            ("awm_rubber", "rubber_black", "awm"),
        ],
    },
    {
        "name": "colt_python", "group": "weapons", "scad": "weapons/revolver_python.scad",
        "parts": [
            ("python_steel", "steel_dark", "python"),
            ("python_bright", "steel_light", "python"),
            ("python_grip", "wood_walnut", "python"),
        ],
    },
    {
        "name": "m249_saw", "group": "weapons", "scad": "weapons/machinegun_m249.scad",
        "parts": [
            ("m249_metal", "steel_parkerized", "m249"),
            ("m249_polymer", "polymer_od", "m249"),
            ("m249_grip", "polymer_black", "m249"),
            ("m249_brass", "brass", "m249"),
        ],
    },
]

# ------------------------------------------------------------------------ items
# Item frame: origin at the bottom center of the item (sits on the floor at z=0).
ITEMS = [
    {
        "name": "item_medkit", "group": "items", "scad": "items/item_medkit.scad",
        "parts": [
            ("medkit_body", "medkit_tan", "medkit"),
            ("medkit_cross", "medkit_red", "medkit"),
            ("medkit_gear", "gear_dark", "medkit"),
            ("medkit_buckle", "steel_light", "medkit"),
        ],
    },
    {
        "name": "item_ammo_box", "group": "items", "scad": "items/item_ammo_box.scad",
        "parts": [
            ("ammo_body", "ammo_olive", "ammo_box"),
            ("ammo_metal", "steel_dark", "ammo_box"),
            ("ammo_mark", "ammo_yellow", "ammo_box"),
            ("ammo_rounds", "brass", "ammo_box"),
        ],
    },
    {
        "name": "item_grenade", "group": "items", "scad": "items/item_grenade.scad",
        "parts": [
            ("item_grenade_body", "grenade_olive", "m67"),
            ("item_grenade_fuze", "steel_light", "m67"),
        ],
    },
    {
        "name": "item_armor_vest", "group": "items", "scad": "items/item_armor_vest.scad",
        "parts": [
            ("vest_shell", "vest_olive", "armor"),
            ("vest_pouches", "pouch_tan", "armor"),
            ("vest_gear", "gear_dark", "armor"),
        ],
    },
    {
        "name": "item_helmet", "group": "items", "scad": "items/item_helmet.scad",
        "parts": [
            ("helmet_shell", "vest_olive", "helmet"),
            ("helmet_gear", "gear_dark", "helmet"),
            ("helmet_mount", "steel_dark", "helmet"),
        ],
    },
]

PICKUP_MODELS = {
    "medkit": "item_medkit",
    "ammo": "item_ammo_box",
    "grenade": "item_grenade",
    "armor": "item_armor_vest",
    "helmet": "item_helmet",
}

# ------------------------------------------------------------------- characters
# Character frame: T-pose, facing +Y, feet on z=0, height 1.82 m.
# (bone, OpenSCAD module, material) ; "{team}" is replaced with red / blue.
CHAR_TEAMS = ["red", "blue"]

CHAR_PARTS = [
    ("head", "head_helmet", "helmet_{team}"),
    ("head", "head_rubber", "mask_rubber"),
    ("head", "head_lens", "glass_lens"),
    ("head", "head_filter", "filter_metal"),
    ("head", "head_hood", "cloth_{team}"),
    ("chest", "torso_uniform", "cloth_{team}"),
    ("chest", "torso_vest", "vest_dark"),
    ("chest", "torso_pouches", "pouch_tan"),
    ("pelvis", "pelvis_uniform", "cloth_{team}"),
    ("pelvis", "pelvis_gear", "gear_dark"),
    ("upperarm_l", "upperarm_l", "cloth_{team}"),
    ("upperarm_r", "upperarm_r", "cloth_{team}"),
    ("forearm_l", "forearm_l", "cloth_{team}"),
    ("forearm_r", "forearm_r", "cloth_{team}"),
    ("hand_l", "hand_l", "glove_black"),
    ("hand_r", "hand_r", "glove_black"),
    ("thigh_l", "thigh_l", "cloth_{team}"),
    ("thigh_r", "thigh_r", "cloth_{team}"),
    ("shin_l", "shin_l", "cloth_{team}"),
    ("shin_r", "shin_r", "cloth_{team}"),
    ("shin_l", "shin_pad_l", "gear_dark"),
    ("shin_r", "shin_pad_r", "gear_dark"),
    ("foot_l", "foot_l", "boot_black"),
    ("foot_r", "foot_r", "boot_black"),
]

# Skeleton in OpenSCAD frame (Z up, +Y forward). pos = joint, tail = bone end.
# hit_group + damage_multiplier define hit zones for health damage.
SKELETON = {
    "height": 1.82,
    "bones": [
        {"name": "root", "parent": None, "pos": (0, 0, 0.0), "tail": (0, 0, 0.1),
         "hit_group": None, "damage_multiplier": 0.0, "radius": 0.0},
        {"name": "pelvis", "parent": "root", "pos": (0, 0, 0.96), "tail": (0, 0, 1.08),
         "hit_group": "pelvis", "damage_multiplier": 1.0, "radius": 0.16},
        {"name": "spine", "parent": "pelvis", "pos": (0, 0, 1.08), "tail": (0, 0, 1.26),
         "hit_group": "torso", "damage_multiplier": 1.0, "radius": 0.17},
        {"name": "chest", "parent": "spine", "pos": (0, 0, 1.26), "tail": (0, 0, 1.50),
         "hit_group": "torso", "damage_multiplier": 1.0, "radius": 0.18},
        {"name": "neck", "parent": "chest", "pos": (0, 0, 1.50), "tail": (0, 0, 1.58),
         "hit_group": "head", "damage_multiplier": 4.0, "radius": 0.06},
        {"name": "head", "parent": "neck", "pos": (0, 0, 1.58), "tail": (0, 0, 1.82),
         "hit_group": "head", "damage_multiplier": 4.0, "radius": 0.115},
        {"name": "shoulder_l", "parent": "chest", "pos": (-0.13, 0, 1.46), "tail": (-0.24, 0, 1.45),
         "hit_group": "torso", "damage_multiplier": 1.0, "radius": 0.075},
        {"name": "upperarm_l", "parent": "shoulder_l", "pos": (-0.24, 0, 1.45), "tail": (-0.52, 0, 1.45),
         "hit_group": "arm", "damage_multiplier": 0.7, "radius": 0.06},
        {"name": "forearm_l", "parent": "upperarm_l", "pos": (-0.52, 0, 1.45), "tail": (-0.77, 0, 1.45),
         "hit_group": "arm", "damage_multiplier": 0.7, "radius": 0.052},
        {"name": "hand_l", "parent": "forearm_l", "pos": (-0.77, 0, 1.45), "tail": (-0.9, 0, 1.45),
         "hit_group": "hand", "damage_multiplier": 0.5, "radius": 0.055},
        {"name": "shoulder_r", "parent": "chest", "pos": (0.13, 0, 1.46), "tail": (0.24, 0, 1.45),
         "hit_group": "torso", "damage_multiplier": 1.0, "radius": 0.075},
        {"name": "upperarm_r", "parent": "shoulder_r", "pos": (0.24, 0, 1.45), "tail": (0.52, 0, 1.45),
         "hit_group": "arm", "damage_multiplier": 0.7, "radius": 0.06},
        {"name": "forearm_r", "parent": "upperarm_r", "pos": (0.52, 0, 1.45), "tail": (0.77, 0, 1.45),
         "hit_group": "arm", "damage_multiplier": 0.7, "radius": 0.052},
        {"name": "hand_r", "parent": "forearm_r", "pos": (0.77, 0, 1.45), "tail": (0.9, 0, 1.45),
         "hit_group": "hand", "damage_multiplier": 0.5, "radius": 0.055},
        {"name": "thigh_l", "parent": "pelvis", "pos": (-0.1, 0, 0.94), "tail": (-0.1, 0, 0.52),
         "hit_group": "leg", "damage_multiplier": 0.75, "radius": 0.09},
        {"name": "shin_l", "parent": "thigh_l", "pos": (-0.1, 0, 0.52), "tail": (-0.1, 0, 0.10),
         "hit_group": "leg", "damage_multiplier": 0.75, "radius": 0.075},
        {"name": "foot_l", "parent": "shin_l", "pos": (-0.1, 0, 0.10), "tail": (-0.1, 0.16, 0.03),
         "hit_group": "foot", "damage_multiplier": 0.6, "radius": 0.06},
        {"name": "thigh_r", "parent": "pelvis", "pos": (0.1, 0, 0.94), "tail": (0.1, 0, 0.52),
         "hit_group": "leg", "damage_multiplier": 0.75, "radius": 0.09},
        {"name": "shin_r", "parent": "thigh_r", "pos": (0.1, 0, 0.52), "tail": (0.1, 0, 0.10),
         "hit_group": "leg", "damage_multiplier": 0.75, "radius": 0.075},
        {"name": "foot_r", "parent": "shin_r", "pos": (0.1, 0, 0.10), "tail": (0.1, 0.16, 0.03),
         "hit_group": "foot", "damage_multiplier": 0.6, "radius": 0.06},
    ],
    "hit_groups": {
        "head": {"damage_multiplier": 4.0, "description": "Голова / шея (хедшот)"},
        "torso": {"damage_multiplier": 1.0, "description": "Грудь, живот, плечи"},
        "pelvis": {"damage_multiplier": 1.0, "description": "Таз"},
        "arm": {"damage_multiplier": 0.7, "description": "Предплечье и плечо"},
        "hand": {"damage_multiplier": 0.5, "description": "Кисти"},
        "leg": {"damage_multiplier": 0.75, "description": "Бедро и голень"},
        "foot": {"damage_multiplier": 0.6, "description": "Стопы"},
    },
}

# -------------------------------------------------------------------------- map
# Arena 48 x 36 m, centered at origin. +Y = north (red base), -Y = south (blue base).
# Spawn entries: (x, y, yaw_scad_deg), yaw 0 = looking north (+Y).
MAP = {
    "name": "map_dust_outpost",
    "size": (48, 36),
    "blue_spawns": [
        (-5.25, -15.3, 0), (-1.75, -15.3, 0), (1.75, -15.3, 0), (5.25, -15.3, 0),
        (-5.25, -13.4, 0), (-1.75, -13.4, 0), (1.75, -13.4, 0), (5.25, -13.4, 0),
    ],
    "red_spawns": [
        (-5.25, 15.3, 180), (-1.75, 15.3, 180), (1.75, 15.3, 180), (5.25, 15.3, 180),
        (-5.25, 13.4, 180), (-1.75, 13.4, 180), (1.75, 13.4, 180), (5.25, 13.4, 180),
    ],
    # flag pole base positions on top of the base walls (x, y, z)
    "blue_flag": (-7.5, -11.5, 1.6),
    "red_flag": (7.5, 11.5, 1.6),
    # (kind, x, y, z)
    "pickups": [
        ("medkit", -7.2, -5.2, 0.0),
        ("medkit", -4.2, 3.2, 0.0),
        ("armor", 4.6, -2.9, 0.0),
        ("helmet", -16.5, 6.5, 4.4),
        ("helmet", 18.5, -6.5, 0.0),
        ("ammo", 10.5, -1.5, 0.0),
        ("ammo", 18.0, -1.0, 0.0),
        ("ammo", -18.5, 7.0, 0.0),
        ("grenade", -14.0, -7.4, 0.0),
        ("grenade", 3.6, 8.4, 0.0),
    ],
    "zones": [
        {"name": "blue_base", "title": "База синих (юг)", "rect_scad": (-10, -17, 10, -12), "y": 0.0},
        {"name": "red_base", "title": "База красных (север)", "rect_scad": (-10, 12, 10, 17), "y": 0.0},
        {"name": "south_plaza", "title": "Южная площадь", "rect_scad": (-12, -12, 12, -4), "y": 0.0},
        {"name": "north_plaza", "title": "Северная площадь", "rect_scad": (-12, 4.5, 12, 12), "y": 0.0},
        {"name": "central_bunker", "title": "Центральный бункер (2-й этаж = крыша)", "rect_scad": (-6, -4, 6, 4.5), "y": 4.4},
        {"name": "west_warehouse", "title": "Западный склад", "rect_scad": (-21, -3, -12, 9), "y": 4.4},
        {"name": "east_garage", "title": "Восточный гараж", "rect_scad": (12, -9, 21, 3), "y": 4.4},
        {"name": "catwalk_west", "title": "Западный мостик (крыша склада - крыша бункера)",
         "rect_scad": (-12, 0.5, -6, 2.5), "y": 4.4},
        {"name": "catwalk_east", "title": "Восточный мостик (крыша бункера - крыша гаража)",
         "rect_scad": (6, -4.5, 12, -2.5), "y": 4.4},
        {"name": "roof_ramp", "title": "Пандус на крышу бункера", "rect_scad": (2.2, -11.5, 4.0, -4.0), "y": 4.4},
        {"name": "container_west", "title": "Ржавый контейнер (юго-запад)", "rect_scad": (-21, -11.5, -15, -9.06), "y": 2.6},
        {"name": "container_east", "title": "Зелёный контейнер (северо-восток)", "rect_scad": (15, 5.5, 17.44, 11.5), "y": 2.6},
        {"name": "west_lane", "title": "Западная асфальтовая дорожка", "rect_scad": (-11.8, -17, -9.3, 17), "y": 0.0},
        {"name": "east_lane", "title": "Восточная асфальтовая дорожка", "rect_scad": (9.3, -17, 11.8, 17), "y": 0.0},
        {"name": "west_flank", "title": "Западный фланговый проход", "rect_scad": (-23.5, -17, -21, 17), "y": 0.0},
        {"name": "east_flank", "title": "Восточный фланговый проход", "rect_scad": (21, -17, 23.5, 17), "y": 0.0},
    ],
    "architecture": [
        {"id": "perimeter", "title": "Периметр", "description": "Кирпично-штукатурная стена по периметру 48x36 м, высота 4.5 м, толщина 1 м."},
        {"id": "bunker", "title": "Центральный бункер", "description": "12x8.5 м, высота 4.4 м, стены 0.45 м. 4 дверных проёма (по одному с каждой стороны), верхние окна-бойницы, 4 колонны, крыша с парапетом (игровая зона)."},
        {"id": "ramp", "title": "Пандус", "description": "Наклонный пандус у южной стены бункера (ширина 1.8 м, уклон ~30 градусов) ведёт с земли на крышу бункера."},
        {"id": "west_warehouse", "title": "Западный склад", "description": "9x12 м, высота 4.4 м. Широкий дверной проём с востока, дверь с юга, окна. Плоская крыша с парапетом и выходом на западный мостик."},
        {"id": "east_garage", "title": "Восточный гараж", "description": "9x12 м, высота 4.4 м, кирпич. Широкий открытый въезд с запада (5 м), окна в тыльной и северной стене. Крыша с парапетом и выходом на восточный мостик."},
        {"id": "catwalks", "title": "Мостики", "description": "Два металлических мостика на высоте 4.4 м соединяют крыши склада, бункера и гаража. Есть перила."},
        {"id": "containers", "title": "Контейнеры", "description": "Два морских контейнера 6x2.44x2.6 м (ржавый на юго-западе, зелёный на северо-востоке), укрытия."},
        {"id": "base_walls", "title": "Стены баз", "description": "Низкие бетонные стены (высота 1.6 м) перед базами с центральным разрывом 6.4 м, по краям флагштоки команд."},
        {"id": "cover", "title": "Укрытия", "description": "Деревянные ящики (в т.ч. штабели и на крышах), бетонные барьеры, мешки с песком, бочки."},
        {"id": "spawns", "title": "Точки спавна", "description": "8 синих (юг) и 8 красных (север) точек спавна, размечены цветными площадками на асфальте."},
    ],
}

MAPS = [
    {"name": "map_dust_outpost", "group": "maps", "scad": "maps/map_dust_outpost.scad",
     "parts": [
         ("map_sand", "sand", "ground"),
         ("map_asphalt", "asphalt", "ground"),
         ("map_concrete", "concrete", "buildings"),
         ("map_plaster", "plaster_sand", "perimeter"),
         ("map_brick", "brick", "buildings"),
         ("map_trim", "concrete_dark", "buildings"),
         ("map_wood", "wood_crate", "crates"),
         ("map_metal_rust", "metal_rust", "metal"),
         ("map_metal_olive", "metal_olive", "metal"),
         ("map_lamp_glass", "glass_lens", "lamps"),
         ("map_sandbag", "sandbag", "sandbags"),
         ("map_paint_blue", "paint_blue", "markers"),
         ("map_paint_red", "paint_red", "markers"),
     ]},
]
