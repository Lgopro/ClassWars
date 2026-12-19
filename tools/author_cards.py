#!/usr/bin/env python3
"""Card authoring script: defines every card concisely and writes data/cards/*.json with
descriptions generated from the effect data (so card text always matches behaviour).
The JSON files are what the game loads. Run from anywhere: python3 tools/author_cards.py"""
import json, os
OUT = __import__("os").path.join(__import__("os").path.dirname(__import__("os").path.abspath(__file__)), "..", "data")

def C(id, name, cost, atk, hp, rarity, art, kw=(), eff=(), target="", sp=0, flavor=""):
    return dict(id=id, name=name, type="creature", cost=cost, attack=atk, hp=hp, rarity=rarity,
                art=art, keywords=list(kw), effects=list(eff), target=target, spell_power=sp, flavor=flavor)
def S(id, name, cost, rarity, art, eff, target="", flavor=""):
    return dict(id=id, name=name, type="spell", cost=cost, attack=0, hp=0, rarity=rarity,
                art=art, keywords=[], effects=list(eff), target=target, spell_power=0, flavor=flavor)
def E(trigger, action, target="player", **kw):
    d = dict(trigger=trigger, action=action, target=target); d.update(kw); return d

STANDARD = [
 C("STD_001","Village Recruit",1,1,2,"common","helmet",flavor="Fresh from the farm, eager to prove himself."),
 C("STD_002","Reckless Pup",1,2,1,"common","wolf",flavor="All teeth, no plan."),
 C("STD_003","Lantern Wisp",1,1,1,"rare","wisp",eff=[E("death","draw",amount=1)],flavor="When it fades, it leaves an idea behind."),
 C("STD_004","Oak Shieldbearer",1,0,4,"common","shield",kw=["guard"],flavor="He has never swung a sword. He has never needed to."),
 S("STD_005","Minor Healing Draught",1,"common","potion",[E("play","heal","chosen",amount=4)],target="friendly_any",flavor="Tastes like grass and regret."),
 C("STD_006","Goblin Sapper",2,3,2,"common","goblin",flavor="Ask him about the fuse. He doesn't know either."),
 C("STD_007","Wandering Herbalist",2,2,2,"common","leaf",eff=[E("play","heal","chosen",amount=2)],target="friendly_any"),
 C("STD_008","Swift Courser",2,2,1,"common","horse",kw=["charge"],flavor="First to the fight, first to fall."),
 C("STD_009","Cave Spider",2,1,2,"rare","spider",kw=["venom"],flavor="Small bite. Final bite."),
 C("STD_010","Scrap Slinger",2,1,2,"common","sling",eff=[E("play","damage","chosen",amount=1)],target="enemy_any"),
 C("STD_011","Bubble Sprite",2,2,1,"common","bubble",kw=["barrier"]),
 C("STD_012","Stonehide Tortoise",3,1,6,"common","turtle",kw=["guard"],flavor="Patience, armored."),
 C("STD_013","Bandit Raider",3,4,2,"common","dagger",flavor="Hits hard, bleeds easily."),
 C("STD_014","Banner Sergeant",3,2,3,"rare","banner",eff=[E("play","buff","other_friendly_creatures",attack=1)]),
 C("STD_015","Wandering Bard",3,2,3,"common","lute",eff=[E("play","draw",amount=1)],flavor="Every song is a story you haven't heard yet."),
 S("STD_016","Battle Fervor",2,"common","fist",[E("play","buff","chosen",attack=2,hp=1)],target="friendly_creature"),
 C("STD_017","Stonefist Brute",4,6,3,"common","club",flavor="Big swing. Bigger target."),
 C("STD_018","Tower Sentinel",4,3,5,"common","tower",kw=["guard"]),
 C("STD_019","Duskwing Bat",4,3,4,"rare","bat",kw=["lifesteal"]),
 C("STD_020","Siege Engineer",4,3,3,"common","catapult",eff=[E("play","damage","random_enemy_creature",amount=2)]),
 S("STD_021","Thunder Roll",4,"rare","lightning",[E("play","damage","all_enemy_creatures",amount=2)]),
 C("STD_022","Griffin Lancer",5,4,4,"rare","gryphon",kw=["charge"]),
 C("STD_023","Hermit Sage",5,4,5,"common","scroll",eff=[E("play","draw",amount=1)]),
 C("STD_024","Shadow Assassin",5,4,3,"rare","mask",kw=["venom"],flavor="One cut is enough."),
 C("STD_025","Bridge Warden",6,4,8,"common","troll",kw=["guard"]),
 C("STD_026","Sleet Wyvern",6,5,5,"epic","wyvern",eff=[E("play","stun","chosen")],target="enemy_creature"),
 S("STD_027","Second Wind",3,"common","spring",[E("play","heal","own_bearer",amount=6)]),
 C("STD_028","Elder Oakwalker",7,6,8,"epic","tree",kw=["guard"],flavor="It remembers when this battlefield was a forest."),
 C("STD_029","Bone Colossus",7,7,6,"epic","skull",eff=[E("death","summon",card="TKN_SKELETON",count=2)]),
 C("STD_030","Elder Dragon",8,7,7,"legendary","dragon",eff=[E("play","damage","all_enemies",amount=2)],flavor="The sky darkens. Then it burns."),
]
TOKENS = [
 dict(C("TKN_SKELETON","Risen Skeleton",0,2,2,"common","skull"),**{"class":"token"}),
 dict(C("TKN_WOLF","Pack Wolf",0,1,1,"common","wolf",kw=["charge"]),**{"class":"token"}),
 dict(C("TKN_IMAGE","Phantom Double",0,0,2,"common","mirror",kw=["guard"]),**{"class":"token"}),
 dict(C("TKN_IMP","Ash Imp",0,2,1,"common","imp"),**{"class":"token"}),
 dict(C("TKN_VOIDLING","Voidling",0,3,3,"common","void",kw=["guard"]),**{"class":"token"}),
 dict(C("TKN_SLIME","Slimelet",0,1,1,"common","slime"),**{"class":"token"}),
 dict(C("TKN_DRAGONLING","Drakeling",0,2,2,"common","dragon"),**{"class":"token"}),
 dict(C("TKN_SQUIRE","Squire Recruit",0,1,1,"common","shield",kw=["guard"]),**{"class":"token"}),
 dict(C("TKN_GEARLING","Gearling",0,1,2,"common","gear"),**{"class":"token"}),
 dict(C("TKN_RAT","Plague Rat",0,1,1,"common","bat"),**{"class":"token"}),
 dict(C("TKN_TREANT","Oakling",0,2,2,"common","tree"),**{"class":"token"}),
 dict(C("TKN_ASHLING","Phoenix Ashling",0,4,4,"common","bird"),**{"class":"token"}),
 dict(S("TKN_QUICK_ARROW","Quick Arrow",1,"common","arrow",[E("play","damage","chosen",amount=2)],target="enemy_creature"),**{"class":"token"}),
 dict(S("TKN_TONIC","Healing Tonic",1,"common","potion",[E("play","heal","chosen",amount=3)],target="friendly_any"),**{"class":"token"}),
]
ARCHER = [
 C("ARC_001","Scout Fletcher",1,1,2,"common","arrow",eff=[E("play","damage","chosen",amount=1)],target="enemy_any"),
 S("ARC_002","Snap Shot",1,"common","arrow",[E("play","damage","chosen",amount=2)],target="enemy_any"),
 C("ARC_003","Swiftwing Hawk",1,2,1,"common","bird",kw=["charge"]),
 C("ARC_004","Forest Ranger",2,2,3,"common","bow",kw=["marksman"],flavor="Shields are just suggestions."),
 C("ARC_005","Falconer",2,2,3,"rare","bird",eff=[E("own_ability","damage","random_enemy",amount=1)]),
 S("ARC_006","Arrow Hail",1,"common","volley",[E("play","damage","all_enemies",amount=1)]),
 C("ARC_007","Trapper",3,3,3,"common","trap",eff=[E("play","stun","chosen")],target="enemy_creature"),
 S("ARC_008","Piercing Arrow",2,"common","arrow",[E("play","damage","chosen",amount=3)],target="enemy_any"),
 C("ARC_009","Glade Sharpshooter",3,3,3,"rare","bow",kw=["marksman"],eff=[E("own_ability","buff","self",attack=1)]),
 C("ARC_010","Alpha of the Wildwood",4,3,3,"rare","wolf",kw=["charge"],eff=[E("play","summon",card="TKN_WOLF",count=1)]),
 S("ARC_011","Tracker's Brand",2,"common","target",[E("play","damage","chosen",amount=2),E("play","draw",amount=1)],target="enemy_creature"),
 C("ARC_012","Quiver Master",3,2,4,"epic","quiver",eff=[E("own_ability","add_card_to_hand",card="TKN_QUICK_ARROW")]),
 S("ARC_013","Arrowfall",4,"rare","volley",[E("play","damage","all_enemies",amount=2)]),
 C("ARC_014","Galeborn Ranger",5,4,4,"epic","feather",kw=["charge","marksman"]),
 S("ARC_015","Whistle the Wolves",2,"common","paw",[E("play","summon",card="TKN_WOLF",count=2)]),
 C("ARC_016","Camouflaged Stalker",6,6,5,"rare","hood",kw=["marksman"]),
 C("ARC_017","Siege Ballista",6,4,6,"epic","catapult",eff=[E("turn_end","damage","random_enemy",amount=3)]),
 C("ARC_018","Deadeye Captain",7,6,6,"epic","target",eff=[E("play","damage","enemy_bearer",amount=4)]),
 S("ARC_019","Arrow Storm",6,"epic","volley",[E("play","damage","random_enemy",amount=2)]*4),
 C("ARC_020","Aelira, the Last Arrow",7,5,5,"legendary","crown",kw=["marksman","charge"],eff=[E("own_ability","damage","enemy_bearer",amount=2)],flavor="She has never missed. She has never needed a second arrow."),
]
MAGE = [
 C("MAG_001","Arcane Apprentice",1,1,2,"common","book",sp=1),
 S("MAG_002","Seeker Sparks",1,"common","missiles",[E("play","damage","random_enemy",amount=1)]*3),
 S("MAG_003","Rime Lance",2,"common","frost",[E("play","damage","chosen",amount=3),E("play","stun","chosen")],target="enemy_any"),
 C("MAG_004","Spellfed Wyrmling",1,1,3,"rare","wyrm",eff=[E("spell_cast","buff","self",attack=1)]),
 C("MAG_005","Spellweaver",2,2,2,"rare","rune",eff=[E("spell_cast","damage","random_enemy",amount=1)]),
 S("MAG_006","Sudden Clarity",3,"common","scroll",[E("play","draw",amount=2)]),
 S("MAG_007","Blazing Orb",4,"common","flame",[E("play","damage","chosen",amount=6)],target="enemy_any"),
 C("MAG_008","Ember Elemental",3,3,3,"rare","flame",eff=[E("play","damage","all_enemy_creatures",amount=1)]),
 S("MAG_009","Phantom Doubles",1,"common","mirror",[E("play","summon",card="TKN_IMAGE",count=2)]),
 C("MAG_010","Prismatic Elemental",4,5,3,"common","gem",kw=["barrier"]),
 S("MAG_011","Winter's Grip",3,"rare","frost",[E("play","stun","all_enemy_creatures")]),
 S("MAG_012","Inferno Wave",7,"epic","flame",[E("play","damage","all_enemy_creatures",amount=4)]),
 C("MAG_013","Tower Tutor",5,4,5,"rare","staff",sp=1,eff=[E("play","draw",amount=1)]),
 S("MAG_014","Kindle",2,"common","spark",[E("play","damage","chosen",amount=2),E("play","damage","chosen",amount=2,condition="spell_cast_this_turn")],target="enemy_creature"),
 C("MAG_015","Explosion Adept",3,3,3,"rare","orb",eff=[E("own_ability","buff","self",attack=1,hp=1)]),
 S("MAG_016","Meteor",8,"epic","meteor",[E("play","damage","chosen",amount=8),E("play","damage","all_enemy_creatures",amount=1)],target="enemy_any"),
 S("MAG_017","Frost Mantle",3,"common","frost",[E("play","shield","own_bearer",amount=5)]),
 C("MAG_018","Storm Conjurer",6,4,6,"rare","lightning",eff=[E("turn_end","damage","all_enemies",amount=1)]),
 C("MAG_019","Cinderwing",5,4,4,"rare","phoenix",kw=["charge"],eff=[E("death","damage","random_enemy",amount=3)]),
 C("MAG_020","Archmagus Veyra",9,6,6,"legendary","crown",sp=2,eff=[E("play","damage","all_enemies",amount=3)],flavor="The tower remembers every apprentice who failed her."),
]
WARRIOR = [
 C("WAR_001","Shield Squire",1,1,3,"common","helmet",eff=[E("play","shield","own_bearer",amount=1)]),
 S("WAR_002","Buckler Strike",1,"rare","shield",[E("play","damage","chosen",amount_from="own_shield")],target="enemy_creature"),
 C("WAR_003","Phalanx Recruit",2,2,4,"common","spear",kw=["guard"]),
 C("WAR_004","Plate Forger",2,2,4,"rare","anvil",eff=[E("own_ability","shield","own_bearer",amount=1)]),
 S("WAR_005","Fortify",1,"common","wall",[E("play","shield","own_bearer",amount=4)]),
 S("WAR_006","Rally the Line",2,"common","horn",[E("play","buff","all_friendly_creatures",attack=1,hp=1)]),
 C("WAR_007","Veteran Pikeman",3,3,5,"common","helmet",kw=["guard"]),
 C("WAR_008","Shieldwall Captain",3,2,4,"rare","banner",eff=[E("play","buff","adjacent",attack=1,hp=2)]),
 S("WAR_009","Valiant Blow",2,"common","sword",[E("play","damage","chosen",amount=4)],target="enemy_creature"),
 C("WAR_010","Ironclad Knight",4,4,6,"common","knight",kw=["guard"]),
 C("WAR_011","Bulwark Golem",5,4,8,"rare","golem",kw=["guard"],eff=[E("play","shield","own_bearer",amount=2)]),
 S("WAR_012","Unbreakable",4,"rare","shield",[E("play","shield","own_bearer",amount=2,amount_from="friendly_creature_count",per=2)]),
 S("WAR_013","Order to Advance",3,"common","flag",[E("play","buff","chosen",attack=2),E("play","add_keyword","chosen",keyword="charge")],target="friendly_creature"),
 C("WAR_014","Raging Axeman",4,4,5,"common","axe",eff=[E("attack","buff","self",attack=1)]),
 C("WAR_015","Juggernaut",6,7,7,"rare","golem",kw=["guard"]),
 C("WAR_016","Shield Guardian",5,4,7,"rare","shield",eff=[E("own_ability","buff","other_friendly_creatures",hp=1)]),
 S("WAR_017","Final Rampart",6,"epic","shockwave",[E("play","damage","all_enemy_creatures",amount_from="own_shield")]),
 C("WAR_018","Siege Titan",8,8,10,"epic","titan",kw=["guard"]),
 C("WAR_019","Warbanner Champion",7,6,7,"epic","banner",eff=[E("play","buff","other_friendly_creatures",attack=2,hp=2)]),
 C("WAR_020","Kaldor the Unbroken",10,8,12,"legendary","crown",kw=["guard"],eff=[E("play","shield","own_bearer",amount=5),E("turn_end","shield","own_bearer",amount=2)],flavor="Mountains have fallen. Kaldor has not."),
]
CLERIC = [
 C("CLR_001","Novice of the Dawn",1,1,3,"common","candle",eff=[E("friendly_healed","buff","self",attack=1)]),
 S("CLR_002","Halo Ward",1,"common","ward",[E("play","add_keyword","chosen",keyword="barrier"),E("play","buff","chosen",hp=1)],target="friendly_creature"),
 C("CLR_003","Temple Guardian",2,2,5,"common","pillar",kw=["guard"]),
 S("CLR_004","Hymn of Mending",2,"common","hands",[E("play","heal","all_friendly_creatures",amount=3),E("play","heal","own_bearer",amount=3)]),
 C("CLR_005","Sunwarden",2,2,3,"rare","sun",eff=[E("own_ability","buff","random_friendly_creature",attack=1,hp=1)]),
 C("CLR_006","Font of Dawn",3,0,5,"rare","well",eff=[E("turn_start","heal","own_bearer",amount=3)]),
 S("CLR_007","Rebuke",2,"common","smite",[E("play","damage","chosen",amount=3),E("play","heal","own_bearer",amount=2)],target="enemy_creature"),
 C("CLR_008","Shepherd of Souls",3,2,4,"rare","staff",eff=[E("friendly_healed","damage","random_enemy",amount=1)]),
 S("CLR_009","Circle of Grace",3,"epic","ward",[E("play","add_keyword","all_friendly_creatures",keyword="barrier")]),
 C("CLR_010","Templar Knight",4,3,6,"common","knight",kw=["guard","lifesteal"]),
 C("CLR_011","Guardian Angel",5,4,5,"rare","wing",kw=["barrier"],eff=[E("play","heal","own_bearer",amount=4)]),
 S("CLR_012","Sanctuary",4,"common","temple",[E("play","heal","own_bearer",amount=6),E("play","shield","own_bearer",amount=3)]),
 S("CLR_013","Radiant Pulse",4,"rare","nova",[E("play","damage","all_enemies",amount=2),E("play","heal","all_friendly_creatures",amount=2),E("play","heal","own_bearer",amount=2)]),
 C("CLR_014","Lantern of Hope",4,2,6,"common","beacon",eff=[E("turn_end","heal","all_friendly_creatures",amount=2),E("turn_end","heal","own_bearer",amount=2)]),
 C("CLR_015","Pilgrim",1,1,2,"common","pilgrim",eff=[E("death","heal","own_bearer",amount=3)]),
 C("CLR_016","Martyr of Light",3,2,3,"rare","dove",eff=[E("death","heal","own_bearer",amount=4),E("death","add_keyword","random_friendly_creature",keyword="barrier")]),
 S("CLR_017","Final Verdict",6,"epic","scales",[E("play","destroy","chosen")],target="enemy_creature"),
 C("CLR_018","High Priestess",6,4,7,"epic","priestess",eff=[E("own_ability","heal","all_friendly_creatures",amount=2),E("own_ability","heal","own_bearer",amount=2)]),
 C("CLR_019","Seraph",8,6,8,"epic","wing",kw=["lifesteal","barrier"]),
 C("CLR_020","Saint Aurelia",9,5,9,"legendary","halo",kw=["guard"],eff=[E("play","heal","own_bearer",amount=8),E("play","add_keyword","other_friendly_creatures",keyword="barrier")],flavor="Where she walks, wounds forget themselves."),
]
WARLOCK = [
 C("WLK_001","Brimstone Imp",1,3,2,"common","imp",eff=[E("play","pay_hp",amount=3)]),
 S("WLK_002","Vital Tithe",1,"common","siphon",[E("play","damage","chosen",amount=2),E("play","heal","own_bearer",amount=2)],target="enemy_creature"),
 C("WLK_003","Rift Summoner",2,2,3,"common","void",eff=[E("death","summon",card="TKN_IMP")]),
 S("WLK_004","Blood Covenant",2,"rare","pact",[E("play","pay_hp",amount=3),E("play","draw",amount=2)]),
 S("WLK_005","Umbral Dart",3,"common","shadowbolt",[E("play","damage","chosen",amount=4)],target="enemy_creature"),
 C("WLK_006","Gloom Hound",3,4,4,"common","hound",eff=[E("play","discard_random",amount=1)]),
 S("WLK_007","Brimstone Storm",4,"rare","hellfire",[E("play","damage","all_characters",amount=3)]),
 C("WLK_008","Abyssal Herald",5,5,6,"epic","demon",kw=["charge"],eff=[E("play","discard_random",amount=2)]),
 C("WLK_009","Soul Leech",2,1,3,"common","leech",kw=["lifesteal"]),
 C("WLK_010","Cursed Scholar",3,2,3,"rare","book",eff=[E("own_ability","buff","self",attack=1)]),
 S("WLK_011","Essence Theft",4,"common","drop",[E("play","damage","chosen",amount=3),E("play","heal","own_bearer",amount=3)],target="enemy_any"),
 C("WLK_012","Bone Ritualist",4,2,3,"rare","ritual",eff=[E("play","pay_hp",amount=2),E("play","summon",card="TKN_IMP",count=2)]),
 S("WLK_013","Devour Spirit",6,"rare","soul",[E("play","destroy","chosen"),E("play","heal","own_bearer",amount=3)],target="enemy_creature"),
 C("WLK_014","Rift Horror",4,5,5,"rare","void",eff=[E("play","pay_hp",amount=4)]),
 S("WLK_015","Searing Hex",2,"common","flame",[E("play","damage","chosen",amount=4),E("play","discard_random",amount=1)],target="enemy_any"),
 C("WLK_016","Abyss Tyrant",6,7,7,"epic","demon",eff=[E("play","pay_hp",amount=5)]),
 C("WLK_017","Fiend of Hunger",5,3,5,"rare","fiend",kw=["lifesteal"],eff=[E("turn_start","pay_hp",amount=1)]),
 S("WLK_018","Summoning Circle",6,"epic","ritual",[E("play","summon",card="TKN_VOIDLING",count=2),E("play","draw",amount=1)]),
 S("WLK_019","Grave Whisper",1,"common","skull",[E("play","damage","chosen",amount=1),E("play","draw",amount=1)],target="enemy_creature"),
 C("WLK_020","Malzareth the Devourer",10,10,10,"legendary","crown",kw=["lifesteal"],eff=[E("play","pay_hp",amount=5),E("play","destroy","all_other_creatures")],flavor="It does not hunger for victory. Only for everything."),
]
ALCHEMIST = [
 C("ALC_001","Mud Homunculus",1,1,2,"common","homunculus",eff=[E("transmuted","draw",amount=1)]),
 S("ALC_002","Volatile Flask",1,"common","flask",[E("play","damage","random_enemy_creature",amount=2)]),
 C("ALC_003","Bubbling Slime",2,2,2,"common","slime",eff=[E("death","summon",card="TKN_SLIME")]),
 S("ALC_004","Elixir of Growth",2,"common","potion",[E("play","buff","chosen",attack=2,hp=2)],target="friendly_creature"),
 C("ALC_005","Catalyst Adept",2,1,2,"rare","flask",eff=[E("own_ability","buff","random_friendly_creature",attack=1,hp=1)]),
 C("ALC_006","Quicksilver Golem",3,3,2,"rare","mercury",eff=[E("transmuted","add_keyword","self",keyword="charge")]),
 S("ALC_007","Leaden Curse",4,"common","polymorph",[E("play","transform","chosen",cost=1)],target="enemy_creature"),
 S("ALC_008","Unstable Mutation",2,"rare","dna",[E("play","transform","chosen",cost_delta=2)],target="friendly_creature"),
 C("ALC_009","Brass Automaton",4,2,5,"common","gear",kw=["guard"]),
 C("ALC_010","Alembic Sage",3,2,4,"rare","alembic",eff=[E("play","add_card_to_hand",card="TKN_TONIC")]),
 S("ALC_011","Chaos Brew",5,"epic","cauldron",[E("play","transform","all_friendly_creatures",cost_delta=1)]),
 C("ALC_012","Corrosive Sludge",4,2,4,"common","slime",kw=["venom"]),
 C("ALC_013","Gilded Golem",5,4,5,"common","gear",eff=[E("transmuted","add_keyword","self",keyword="barrier")]),
 C("ALC_014","Experimental Chimera",6,5,5,"rare","chimera",eff=[E("transmuted","damage","random_enemy",amount=3)]),
 S("ALC_015","Distillation",1,"common","drop",[E("play","draw",amount=1)]),
 C("ALC_016","Living Crucible",7,4,6,"epic","cauldron",eff=[E("turn_end","transform","random_friendly_creature",cost_delta=1)]),
 C("ALC_017","Mercurial Elemental",8,7,7,"epic","mercury",eff=[E("transmuted","damage","all_enemies",amount=2)]),
 C("ALC_018","Gem-Hide Behemoth",9,8,9,"rare","gem",kw=["guard"]),
 C("ALC_019","Magnum Opus",10,10,10,"legendary","crown",eff=[E("play","heal","own_bearer",amount=5),E("transmuted","heal","own_bearer",amount=5)],flavor="The final formula: everything, made perfect."),
 S("ALC_020","Panacea",3,"common","potion",[E("play","heal","own_bearer",amount=6),E("play","draw",amount=1)]),
]


X = "expansion"
def G(*a, **k):
    c = C(*a, **k); c["set"] = X; return c
def GS(*a, **k):
    c = S(*a, **k); c["set"] = X; return c
EXPANSION = [
 # ---- cost 1
 G("GEN_001","Alehouse Scrapper",1,1,2,"common","fist",eff=[E("damaged","buff","self",attack=1)]),
 G("GEN_002","Mossling",1,1,3,"common","leaf"),
 G("GEN_003","Glimmer Moth",1,2,1,"common","wing",kw=["elusive"]),
 G("GEN_004","Guard Hound",1,1,2,"common","hound",kw=["guard"]),
 GS("GEN_005","Spark Bolt",1,"common","spark",[E("play","damage","chosen",amount=2)],target="enemy_creature"),
 GS("GEN_006","Field Ration",1,"rare","heart",[E("play","heal","own_bearer",amount=3),E("play","draw",amount=1)]),
 GS("GEN_007","Nullifying Dart",1,"common","target",[E("play","silence","chosen")],target="enemy_creature"),
 GS("GEN_008","Squire's Oath",1,"common","shield",[E("play","buff","chosen",attack=1,hp=2)],target="friendly_creature"),
 G("GEN_009","Ember Egg",1,0,2,"rare","orb",eff=[E("death","summon",card="TKN_DRAGONLING")]),
 G("GEN_010","Gust Pixie",1,1,1,"common","imp",kw=["windfury"]),
 # ---- cost 2
 G("GEN_011","Rapier Duelist",2,1,3,"common","dagger",kw=["windfury"]),
 G("GEN_012","Hedge Knight",2,2,3,"common","knight"),
 G("GEN_013","Ash Crow",2,2,2,"common","bird",kw=["elusive"]),
 G("GEN_014","Rage Goblin",2,1,3,"rare","goblin",eff=[E("damaged","buff","self",attack=2)]),
 G("GEN_015","Bog Toad",2,2,3,"common","slime"),
 G("GEN_016","Apprentice Smith",2,2,2,"common","anvil",eff=[E("play","buff","chosen",attack=1,hp=1)],target="friendly_creature"),
 GS("GEN_017","Mirror Ward",2,"rare","mirror",[E("play","add_keyword","chosen",keyword="elusive"),E("play","buff","chosen",hp=2)],target="friendly_creature"),
 GS("GEN_018","Snare",2,"common","trap",[E("play","damage","chosen",amount=1),E("play","stun","chosen")],target="enemy_creature"),
 G("GEN_019","Traveling Peddler",2,1,2,"common","scroll",eff=[E("play","add_card_to_hand",card="TKN_TONIC")]),
 G("GEN_020","Tomb Looter",2,2,1,"common","skull",eff=[E("death","draw",amount=1)]),
 G("GEN_021","Buckler Maid",2,1,4,"rare","shield",kw=["guard"],eff=[E("damaged","shield","own_bearer",amount=1)]),
 G("GEN_022","Laden Donkey",2,1,3,"common","horse",eff=[E("death","draw",amount=1)]),
 GS("GEN_023","Spark Shower",2,"common","spark",[E("play","damage","all_creatures",amount=1)]),
 G("GEN_024","Wind Sprite",2,1,2,"rare","feather",kw=["elusive"],eff=[E("play","add_keyword","chosen",keyword="charge")],target="friendly_creature"),
 # ---- cost 3
 G("GEN_025","Duelist Master",3,2,3,"rare","sword",kw=["windfury"]),
 G("GEN_026","Stone Bruiser",3,3,4,"common","club"),
 G("GEN_027","Ember Hound",3,3,3,"common","hound",eff=[E("death","damage","random_enemy",amount=2)]),
 G("GEN_028","Hired Bowman",3,3,2,"common","bow",kw=["marksman"]),
 G("GEN_029","Bubble Conjurer",3,2,3,"rare","bubble",eff=[E("play","add_keyword","chosen",keyword="barrier")],target="friendly_creature"),
 G("GEN_030","Wandering Monk",3,2,4,"rare","halo",eff=[E("damaged","heal","own_bearer",amount=2)]),
 G("GEN_031","Null Warden",3,3,2,"rare","mask",eff=[E("play","silence","chosen")],target="enemy_creature"),
 GS("GEN_032","Hidden Blade",3,"common","dagger",[E("play","damage","chosen",amount=3)],target="enemy_any"),
 GS("GEN_033","Rally the Squires",3,"common","banner",[E("play","summon",card="TKN_SQUIRE",count=2)]),
 G("GEN_034","Thorn Beast",3,2,5,"rare","tree",eff=[E("damaged","damage","random_enemy_creature",amount=1)]),
 G("GEN_035","Night Prowler",3,4,2,"common","hood",kw=["elusive"]),
 G("GEN_036","Clockwork Scout",3,3,3,"common","gear",eff=[E("death","summon",card="TKN_GEARLING")]),
 GS("GEN_037","Mending Mist",3,"common","drop",[E("play","heal","all_friendly_creatures",amount=3),E("play","heal","own_bearer",amount=3)]),
 G("GEN_038","Writ Hunter",3,2,2,"common","target",eff=[E("play","damage","chosen",amount=2)],target="enemy_creature"),
 # ---- cost 4
 G("GEN_039","Twin Blade Ronin",4,3,4,"rare","sword",kw=["windfury"]),
 G("GEN_040","Shadow Stalker",4,4,3,"epic","hood",kw=["elusive","marksman"]),
 G("GEN_041","Berserk Hillman",4,3,6,"rare","troll",eff=[E("damaged","buff","self",attack=2)]),
 G("GEN_042","Crude Golem",4,5,5,"common","gear",eff=[E("play","discard_random",amount=1)]),
 G("GEN_043","Runebreaker",4,4,3,"common","rune",eff=[E("play","silence","chosen")],target="enemy_creature"),
 G("GEN_044","Bulwark Sentry",4,2,6,"common","tower",kw=["guard"],eff=[E("play","shield","own_bearer",amount=2)]),
 G("GEN_045","Drake Lancer",4,4,3,"rare","wyvern",kw=["charge"]),
 G("GEN_046","Sewer Sovereign",4,2,3,"rare","bat",kw=["venom"],eff=[E("death","summon",card="TKN_RAT",count=2)]),
 GS("GEN_047","Scholar's Insight",4,"rare","book",[E("play","draw",amount=3)]),
 GS("GEN_048","Arcing Bolts",4,"common","lightning",[E("play","damage","random_enemy",amount=2)]*3),
 G("GEN_049","War Drummer",4,3,4,"rare","horn",eff=[E("turn_end","buff","random_friendly_creature",attack=1)]),
 G("GEN_050","Battle Medic",4,3,4,"common","heart",eff=[E("play","heal","chosen",amount=4)],target="friendly_any"),
 G("GEN_051","Thornwall",4,0,7,"rare","wall",kw=["guard"],eff=[E("damaged","damage","random_enemy",amount=1)]),
 # ---- cost 5
 G("GEN_052","Storm Duelist",5,4,4,"epic","lightning",kw=["windfury"]),
 G("GEN_053","Gilded Knight",5,4,5,"rare","knight",kw=["guard","lifesteal"]),
 G("GEN_054","Mindbreaker",5,4,4,"epic","mask",eff=[E("play","silence","all_enemy_creatures")]),
 G("GEN_055","Stormback Lizard",5,5,5,"common","dragon",eff=[E("damaged","buff","self",attack=1)]),
 G("GEN_056","Cloud Corsair",5,5,3,"rare","bird",kw=["charge","elusive"]),
 G("GEN_057","Iron Colossus",5,3,9,"common","golem",kw=["guard"]),
 G("GEN_058","Glacial Hulk",5,5,6,"rare","frost",eff=[E("play","stun","random_enemy_creature")]),
 GS("GEN_059","Great Unmaking",5,"rare","nova",[E("play","silence","all_creatures"),E("play","draw",amount=1)]),
 GS("GEN_060","Executioner's Axe",5,"rare","axe",[E("play","damage","chosen",amount=6)],target="enemy_creature"),
 G("GEN_061","Phalanx Commander",5,3,5,"rare","banner",eff=[E("play","summon",card="TKN_SQUIRE",count=2)]),
 G("GEN_062","Venomfang Assassin",5,4,2,"epic","dagger",kw=["venom","elusive"]),
 GS("GEN_063","Restoring Spring",5,"common","spring",[E("play","heal","own_bearer",amount=8),E("play","shield","own_bearer",amount=2)]),
 # ---- cost 6
 G("GEN_064","Twin-Axe Berserker",6,5,5,"epic","axe",kw=["windfury"]),
 G("GEN_065","Elder Bulwark",6,4,9,"rare","tower",kw=["guard"],eff=[E("play","shield","own_bearer",amount=3)]),
 G("GEN_066","Cloud Serpent",6,6,5,"rare","wyrm",kw=["elusive"]),
 G("GEN_067","Blighted Oakheart",6,5,7,"rare","tree",eff=[E("damaged","summon",card="TKN_TREANT")]),
 G("GEN_068","Warlord",6,5,5,"rare","banner",eff=[E("play","buff","other_friendly_creatures",attack=1,hp=1)]),
 GS("GEN_069","Meteor Shower",6,"common","meteor",[E("play","damage","all_creatures",amount=3)]),
 G("GEN_070","Soul Collector",6,3,6,"epic","book",eff=[E("turn_end","draw",amount=1)]),
 GS("GEN_071","Mass Mending",6,"rare","halo",[E("play","heal","all_friendly_creatures",amount=6),E("play","heal","own_bearer",amount=6)]),
 G("GEN_072","Siege Golem",6,7,5,"common","catapult"),
 G("GEN_073","Storm Herald",6,4,4,"common","lightning",eff=[E("play","damage","all_enemies",amount=1)]),
 # ---- cost 7
 G("GEN_074","Chimera Beast",7,5,7,"epic","chimera",kw=["windfury"]),
 G("GEN_075","Behemoth",7,7,8,"common","troll"),
 G("GEN_076","Phantom Knight",7,6,6,"epic","helmet",kw=["elusive","charge"]),
 G("GEN_077","Grand Inquisitor",7,5,7,"legendary","scales",eff=[E("play","destroy","chosen")],target="enemy_creature",flavor="Every sin is weighed. Every verdict is final."),
 GS("GEN_078","Rending Tremor",7,"epic","shockwave",[E("play","damage","all_creatures",amount=4)]),
 G("GEN_079","Titan Tortoise",7,3,12,"rare","turtle",kw=["guard"],eff=[E("damaged","buff","self",attack=1)]),
 GS("GEN_080","Grand Feast",7,"rare","scroll",[E("play","draw",amount=4)]),
 G("GEN_081","Wailing Banshee",7,5,5,"epic","void",eff=[E("play","stun","all_enemy_creatures")]),
 G("GEN_082","Sunlance Crusader",7,5,6,"epic","sun",kw=["lifesteal","barrier"]),
 # ---- cost 8
 G("GEN_083","Ironhide Mammoth",8,8,9,"rare","paw",kw=["guard"]),
 G("GEN_084","Storm Titan",8,7,7,"legendary","lightning",kw=["windfury"],flavor="It does not strike twice. It strikes until nothing stands."),
 G("GEN_085","Void Leviathan",8,7,7,"epic","void",kw=["elusive"],eff=[E("death","damage","all_enemies",amount=3)]),
 G("GEN_086","Battle Fortress",8,4,10,"rare","tower",kw=["guard"],eff=[E("turn_end","shield","own_bearer",amount=2)]),
 G("GEN_087","Dragon Matriarch",8,6,6,"epic","dragon",eff=[E("play","summon",card="TKN_DRAGONLING",count=2)]),
 GS("GEN_088","World Sundering",8,"epic","flame",[E("play","destroy","all_creatures")]),
 G("GEN_089","Arcane Colossus",8,7,7,"rare","gem",sp=1),
 G("GEN_090","Grand Healer",8,5,8,"rare","halo",eff=[E("play","heal","all_friendly_creatures",amount=10),E("play","heal","own_bearer",amount=10)]),
 # ---- cost 9
 G("GEN_091","Ancient Wyrm",9,9,9,"legendary","dragon",eff=[E("play","damage","all_enemies",amount=3)],flavor="It slept beneath the mountain for a thousand years. It woke hungry."),
 G("GEN_092","Peak Thane",9,8,10,"epic","helmet",kw=["guard"],eff=[E("play","shield","own_bearer",amount=5)]),
 G("GEN_093","Avatar of War",9,7,7,"legendary","axe",kw=["windfury","charge"],flavor="Born of every battle ever fought."),
 G("GEN_094","Dread Harbinger",9,9,7,"epic","hood",kw=["elusive","marksman"]),
 GS("GEN_095","Sanctuary of Ages",9,"epic","temple",[E("play","heal","own_bearer",amount=15),E("play","shield","own_bearer",amount=5)]),
 # ---- cost 10
 G("GEN_096","The Puppeteer",10,5,5,"legendary","mask",eff=[E("play","take_control","chosen")],target="enemy_creature",flavor="Your strings were always there. I merely pull them."),
 G("GEN_097","World Eater",10,12,12,"legendary","dragon",eff=[E("play","discard_random",amount=3)],flavor="Hunger without end."),
 G("GEN_098","Eternal Phoenix",10,8,8,"legendary","phoenix",kw=["charge"],eff=[E("death","summon",card="TKN_ASHLING",count=2)],flavor="Every ending is a rehearsal."),
 G("GEN_099","Titan of Order",10,10,10,"legendary","scales",eff=[E("play","silence","all_other_creatures")],flavor="In its presence, all magic falls silent."),
 GS("GEN_100","Armageddon",10,"legendary","meteor",[E("play","damage","all_enemies",amount=6)],flavor="The sky is the last thing they see."),
]

# ---------- description generator (keeps card text in sync with data)
TGT = {"chosen":"{T}","self":"this creature","own_bearer":"your bearer","enemy_bearer":"the enemy bearer",
 "adjacent":"adjacent creatures","all_enemy_creatures":"all enemy creatures","all_friendly_creatures":"all friendly creatures",
 "other_friendly_creatures":"your other creatures","all_creatures":"ALL creatures","all_other_creatures":"ALL other creatures","all_enemies":"all enemies",
 "all_characters":"ALL characters","random_enemy_creature":"a random enemy creature","random_enemy":"a random enemy",
 "random_friendly_creature":"a random friendly creature"}
RULE = {"any":"a character","enemy_any":"an enemy","enemy_creature":"an enemy creature","friendly_creature":"a friendly creature",
 "friendly_any":"a friendly character","any_creature":"a creature"}
TRIG = {"play":"","death":"Death: ","turn_start":"Start of your turn: ","turn_end":"End of your turn: ","attack":"When this attacks: ",
 "own_ability":"After you use your class ability: ","spell_cast":"After you cast a spell: ","friendly_healed":"Whenever another friendly character is healed: ",
 "transmuted":"Transmuted: ","damaged":"Whenever this survives damage: "}
COND = {"spell_cast_this_turn":"if you cast a spell earlier this turn, "}
def phrase(e, card):
    t = TGT.get(e["target"], "").replace("{T}", RULE.get(card["target"], "a target"))
    a = e["action"]; n = e.get("amount", 0)
    src = {"own_shield":"your shield","friendly_creature_count":"your creature count"}.get(e.get("amount_from"))
    if a=="damage":
        amt = f"damage equal to {src}" if src and n==0 else f"{n} damage"
        return f"deal {amt} to {t}"
    if a=="heal": return f"restore {n} HP to {t}"
    if a=="shield":
        if e["target"]=="own_bearer": return f"gain {n} shield"
        return f"give {t} {n} shield"
    if a=="draw": return "draw a card" if n==1 else f"draw {n} cards"
    if a=="buff":
        at, hp = e.get("attack",0), e.get("hp",0)
        return f"give {t} +{at}/+{hp}"
    if a=="add_keyword": return f"give {t} {kn(e['keyword'])}"
    if a=="summon":
        tk = TOK[e["card"]]; cnt = e.get("count",1)
        return f"summon {'a' if cnt==1 else cnt} {tk['attack']}/{tk['hp']} {tk['name']}{'' if cnt==1 else 's'}" + (" with " + ", ".join(kn(k) for k in tk["keywords"]) if tk["keywords"] else "")
    if a=="destroy": return f"destroy {t}"
    if a=="gain_mana": return f"gain {n} mana this turn"
    if a=="pay_hp": return f"lose {n} HP"
    if a=="stun": return f"stun {t}"
    if a=="transform":
        if "cost" in e: return f"transform {t} into a random {e['cost']}-cost creature"
        return f"transform {t} into a random creature costing {e.get('cost_delta',1)} more"
    if a=="return_to_hand": return f"return {t} to its owner's hand"
    if a=="add_card_to_hand": return f"add a {TOK[e['card']]['name']} to your hand"
    if a=="silence": return f"nullify {t}"
    if a=="take_control": return f"take control of {t}"
    if a=="discard_random": return "discard a random card" if n==1 else f"discard {n} random cards"
    raise Exception(a)

ALL = STANDARD+EXPANSION+TOKENS+ARCHER+MAGE+WARRIOR+CLERIC+WARLOCK+ALCHEMIST
TOK = {c["id"]:c for c in ALL}
KWN={"charge":"Swift","lifesteal":"Drain","windfury":"Flurry","elusive":"Veiled"}
def kn(k): return KWN.get(k, k.capitalize())
def describe(card):
    parts=[]
    kws=[kn(k) for k in card["keywords"]]
    if kws: parts.append(", ".join(kws)+".")
    if card.get("spell_power"): parts.append(f"Spell Boost +{card['spell_power']}.")
    # collapse repeated identical effects
    effs=card["effects"]; i=0; groups=[]
    while i < len(effs):
        j=i
        while j+1<len(effs) and effs[j+1]==effs[i]: j+=1
        groups.append((effs[i], j-i+1)); i=j+1
    by_trig={}
    for e,cnt in groups:
        p = phrase(e, card)
        if e.get("condition"): p = COND[e["condition"]] + p
        if cnt>1: p += f" ({cnt} times)"
        by_trig.setdefault(e["trigger"], []).append(p)
    for trig, ps in by_trig.items():
        s = ", then ".join(ps)
        pre = TRIG[trig]
        if trig=="play" and card["type"]=="creature": pre="Arrival: "
        s = pre + (s[0].upper()+s[1:] if not pre else s)
        parts.append(s+".")
    return " ".join(parts) if parts else "No special ability."

def emit(name, lst, cls):
    for c in lst:
        if cls: c["class"]=cls
        if not c["flavor"]: c.pop("flavor")
        if not c["target"]: c.pop("target")
        if not c["spell_power"]: c.pop("spell_power")
        if not c["keywords"]: c.pop("keywords")
        if not c["effects"]: c.pop("effects")
        if c["type"]=="spell": c.pop("attack"); c.pop("hp")
    keys=["id","name","type","class","set","cost","attack","hp","rarity","keywords","spell_power","target","effects","description","flavor","art"]
    lst=[{k:c[k] for k in keys if k in c} for c in lst]
    with open(f"{OUT}/cards/{name}.json","w") as f:
        f.write("[\n" + ",\n".join("  "+json.dumps(c, ensure_ascii=False) for c in lst) + "\n]\n")
OVR={"GEN_090":"Arrival: restore 10 HP to all friendly characters.",
 "GEN_037":"Restore 3 HP to all friendly characters.",
 "GEN_071":"Restore 6 HP to all friendly characters.","CLR_013":"Deal 2 damage to all enemies. Restore 2 HP to all friendly characters.",
 "CLR_018":"After you use your class ability: restore 2 HP to all friendly characters.",
 "CLR_014":"End of your turn: restore 2 HP to all friendly characters.",
 "CLR_004":"Restore 3 HP to all friendly characters.",
 "ALC_016":"End of your turn: transform another random friendly creature into one costing 1 more.",
 "CLR_020":"Guard. Arrival: restore 8 HP to your bearer and give your other creatures Barrier.","MAG_014":"Deal 2 damage to an enemy creature. Follow-up: if you cast a spell earlier this turn, deal 2 more.",
 "WAR_012":"Gain 2 shield, plus 2 more for each friendly creature.",
 "WLK_020":"Drain. Arrival: lose 5 HP, then destroy ALL other creatures."}
for c in ALL: c["description"]=OVR.get(c["id"]) or describe(c)
emit("standard",STANDARD,"neutral"); emit("general",EXPANSION,"neutral"); emit("tokens",TOKENS,None)
for n,l in [("archer",ARCHER),("mage",MAGE),("warrior",WARRIOR),("cleric",CLERIC),("warlock",WARLOCK),("alchemist",ALCHEMIST)]:
    emit(n,l,n)
arts=sorted({c["art"] for c in ALL}); print(len(arts), arts)
print(len(STANDARD),len(ARCHER),len(MAGE),len(WARRIOR),len(CLERIC),len(WARLOCK),len(ALCHEMIST))
for c in ALL[:3]+ARCHER[18:20]+WARRIOR[11:12]+MAGE[13:14]: print(c["name"],"|",c["description"])
