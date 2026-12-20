"""Layer 1: Handcrafted 4-Act Branching Campaign for Poski."""
from __future__ import annotations
from backend.engine.models import BossDuelState, DialogueChoice, DialogueNode, GameState


def get_campaign_node(node_id: str, state: GameState) -> DialogueNode:
    mc = state.player.name
    dragon = state.player.dragon_name
    has_voss = "alchemist_boss" in state.party
    has_fletch = "gnome_tinkerer" in state.party
    has_fiddle = "fiddlestik" in state.party
    has_jinn = "jinn" in state.party
    has_python = state.flags.get("python_pact", False)
    has_vial_clue = "item_arcane_scroll" in state.inventory
    has_charm = "item_straw_charm" in state.inventory

    nodes: dict[str, DialogueNode] = {
        # ======================== PROLOGUE ========================
        "prologue_01": DialogueNode(
            id="prologue_01", layer="campaign", act=0, district="hearth_tavern",
            background="backgrounds/1080p/02_hearth_tavern.png", music_state="03_tavern_camp",
            speaker_id="feathered_armor", speaker_name="Morgana", expression="calm",
            text=f"Keep your hood low, {mc}. Even inside the Hearth Tavern, half these patrons owe a debt to the LAKE OF SORROWS. Only {dragon}'s Ember-Kin flame keeps the Hollowing from eating our memories.",
            keywords=["LAKE OF SORROWS", "Hollowing", "Ember-Kin"],
            choices=[
                DialogueChoice(id="p1_a", text="Ask Morgana about the curse on her raven mantle", skill="insight", dc=11, next_node="prologue_morgana_truth", fail_node="prologue_02", effects={"affinity": {"feathered_armor": 1}}),
                DialogueChoice(id="p1_b", text="Scan the tavern for informants who know about the Lake", skill="perception", dc=11, next_node="prologue_02", fail_node="prologue_02", effects={"xp": 15}),
                DialogueChoice(id="p1_c", text="Step straight up to the hooded elf watching us from the corner", next_node="prologue_02"),
            ],
        ),
        "prologue_morgana_truth": DialogueNode(
            id="prologue_morgana_truth", layer="campaign", act=0, district="hearth_tavern",
            background="backgrounds/1080p/02_hearth_tavern.png", music_state="03_tavern_camp",
            speaker_id="feathered_armor", speaker_name="Morgana", expression="sadness",
            text="Sharp eyes. I drank from the Lake's mist a year ago. Every midnight, I forget another face from my childhood. If we break the Hollowing, I live. If we fail, I become another crow in EMPRESS CAMILLE'S flock.",
            keywords=["EMPRESS CAMILLE", "Hollowing"],
            choices=[
                DialogueChoice(id="pm_a", text="Swear an oath to cure her before the final moon", next_node="prologue_02", effects={"affinity": {"feathered_armor": 2}, "xp": 20, "flag": {"swore_morgana_oath": True}}),
                DialogueChoice(id="pm_b", text="Keep it strictly business - survival first", next_node="prologue_02"),
            ],
        ),
        "prologue_02": DialogueNode(
            id="prologue_02", layer="campaign", act=0, district="hearth_tavern",
            background="backgrounds/1080p/02_hearth_tavern.png", music_state="03_tavern_camp",
            speaker_id="kora", speaker_name="Kora", expression="smile",
            text="Well, well - an Ember-Kin dragon in Cathedral City! Name's Kora. My owl partner Vex spotted a white-haired surgeon, DOCTOR VOSS, dragging Hollowed survivors up to her lightning spire. Want the shortcut?",
            keywords=["DOCTOR VOSS", "Hollowed"],
            companion_interjection={"character_id": "vex", "name": "Vex", "line": "Hoo-careful! Lightning struck that spire three times before dusk.", "speaker": "Vex", "text": "Hoo-careful! Lightning struck that spire three times before dusk."},
            choices=[
                DialogueChoice(id="p2_insight", text="Catch Kora hiding a glowing Academy scroll under her cloak", skill="insight", dc=11, next_node="prologue_kora_caught", fail_node="prologue_kora_deal", effects={"xp": 20}),
                DialogueChoice(id="p2_bribe", text="Toss Kora 15 gold for the Cathedral spire shortcut", next_node="act1_01", effects={"gold": -15, "affinity": {"kora": 2}, "act": 1, "district": "cathedral_quarter", "quest_add": {"id": "q_voss", "title": "The Lightning Surgeon", "status": "active"}}),
                DialogueChoice(id="p2_intimidate", text="Let your dragon snarl and demand the route for free", skill="intimidation", dc=12, next_node="act1_01", fail_node="prologue_kora_deal", effects={"affinity": {"kora": -1}, "act": 1, "district": "cathedral_quarter", "quest_add": {"id": "q_voss", "title": "The Lightning Surgeon", "status": "active"}}),
            ],
        ),
        "prologue_kora_caught": DialogueNode(
            id="prologue_kora_caught", layer="campaign", act=0, district="hearth_tavern",
            background="backgrounds/1080p/02_hearth_tavern.png", music_state="03_tavern_camp",
            speaker_id="kora", speaker_name="Kora", expression="awkwardness",
            text="Alright, alright! You caught me. I lifted this ACADEMY SEAL SCROLL from Doctor Voss's courier. Take it - it'll give you an edge when you face her on the cathedral stairs.",
            keywords=["ACADEMY SEAL SCROLL", "Doctor Voss"],
            choices=[
                DialogueChoice(id="pk_go", text="Take the scroll and march into the Cathedral Quarter", next_node="act1_01", effects={"add_item": "item_arcane_scroll", "affinity": {"kora": 1}, "act": 1, "district": "cathedral_quarter", "quest_add": {"id": "q_voss", "title": "The Lightning Surgeon", "status": "active"}}),
            ],
        ),
        "prologue_kora_deal": DialogueNode(
            id="prologue_kora_deal", layer="campaign", act=0, district="hearth_tavern",
            background="backgrounds/1080p/02_hearth_tavern.png", music_state="03_tavern_camp",
            speaker_id="vex", speaker_name="Vex", expression="thoughtfulness",
            text="Easy now. Take the alley behind the clocktower and watch for blue arcs on the wet stone. DOCTOR VOSS shoots first and sutures second.",
            keywords=["DOCTOR VOSS"],
            choices=[
                DialogueChoice(id="pv_go", text="Head out into the moonlit Cathedral Quarter", next_node="act1_01", effects={"act": 1, "district": "cathedral_quarter", "quest_add": {"id": "q_voss", "title": "The Lightning Surgeon", "status": "active"}}),
            ],
        ),

        # ======================== ACT I: DOCTOR VOSS ========================
        "act1_01": DialogueNode(
            id="act1_01", layer="campaign", act=1, district="cathedral_quarter",
            background="backgrounds/1080p/01_cathedral_street.png", music_state="06_boss_showdown",
            speaker_id="alchemist_boss", speaker_name="Doctor Voss", expression="aggression",
            text="Back off, crows! Did EMPRESS CAMILLE send a child with a lizard to burn my spire? One step closer and I'll fry the marrow out of your bones!",
            keywords=["EMPRESS CAMILLE"],
            boss_duel=BossDuelState(boss_id="alchemist_boss", boss_name="Doctor Voss, The Lightning Surgeon", resolve=3, resolve_max=3, round_num=1),
            choices=[
                DialogueChoice(id="a1_arcana", text="Identify her green serum as a Hollowing stabilizer, not a poison", skill="arcana", dc=12, advantage=has_vial_clue, next_node="act1_voss_shocked", fail_node="act1_voss_clash", effects={"boss_dmg": 2, "xp": 25}),
                DialogueChoice(id="a1_persuade", text="Lower your lantern and prove Morgana is half-Hollowed", skill="persuasion", dc=13, next_node="act1_voss_shocked", fail_node="act1_voss_clash", effects={"boss_dmg": 2, "xp": 25}),
                DialogueChoice(id="a1_intimidate", text="Brace through the lightning and disarm her syringe by force", skill="intimidation", dc=14, next_node="act1_voss_subdued", fail_node="act1_voss_clash", effects={"boss_dmg": 3, "hp": -4, "xp": 25}),
            ],
        ),
        "act1_voss_clash": DialogueNode(
            id="act1_voss_clash", layer="campaign", act=1, district="cathedral_quarter",
            background="backgrounds/1080p/06_lightning_lab.png", music_state="06_boss_showdown",
            speaker_id="alchemist_boss", speaker_name="Doctor Voss", expression="disgust",
            text="A spark scorches your cloak as her coil explodes in blue light! 'You're not Camille's assassins... then why are you wrecking my laboratory?!'",
            keywords=["laboratory"],
            boss_duel=BossDuelState(boss_id="alchemist_boss", boss_name="Doctor Voss, The Lightning Surgeon", resolve=1, resolve_max=3, round_num=2),
            choices=[
                DialogueChoice(id="a1c_truth", text="Explain you're hunting the source of the Hollowing, not her", skill="persuasion", dc=11, next_node="act1_voss_ally", fail_node="act1_voss_subdued", effects={"hp": -3, "boss_dmg": 2}),
                DialogueChoice(id="a1c_force", text="Cut the lightning conduit and force her to stand down", skill="sleight_of_hand", dc=12, next_node="act1_voss_subdued", fail_node="act1_voss_subdued", effects={"hp": -4, "boss_dmg": 2}),
            ],
        ),
        "act1_voss_shocked": DialogueNode(
            id="act1_voss_shocked", layer="campaign", act=1, district="cathedral_quarter",
            background="backgrounds/1080p/06_lightning_lab.png", music_state="05_mystery_tension",
            speaker_id="alchemist_boss", speaker_name="Doctor Voss", expression="doubt",
            text="Wait... you actually recognized my neural stabilizer? Nobody outside the ARCANE ACADEMY knows that formula. And your friend's eyes... she's already half-Hollowed.",
            keywords=["ARCANE ACADEMY", "half-Hollowed"],
            choices=[
                DialogueChoice(id="a1s_recruit", text="Offer an alliance - help us stop the Lake and save Morgana", next_node="act1_voss_ally", effects={"affinity": {"alchemist_boss": 3}, "xp": 35}),
            ],
        ),
        "act1_voss_ally": DialogueNode(
            id="act1_voss_ally", layer="campaign", act=1, district="cathedral_quarter",
            background="backgrounds/1080p/06_lightning_lab.png", music_state="03_tavern_camp",
            speaker_id="alchemist_boss", speaker_name="Doctor Voss", expression="smile",
            text="Fine. A walking Ember-Kin dragon is better than any reagent I've brewed. Take a dose of my serum. If you want the real culprits, we march to MASTER TORI at the Arcane Academy - two Empresses are tearing this city in half.",
            keywords=["MASTER TORI", "Arcane Academy", "two Empresses"],
            choices=[
                DialogueChoice(id="a1a_next", text="Recruit Doctor Voss and travel to the Arcane Academy", next_node="act2_01", effects={"recruit": "alchemist_boss", "add_item": "item_voss_syringe", "factions": {"academy": 2}, "act": 2, "district": "arcane_academy", "boss_clear": True, "quest_done": "q_voss", "quest_add": {"id": "q_academy", "title": "Rivals of the Academy", "status": "active"}}),
            ],
        ),
        "act1_voss_subdued": DialogueNode(
            id="act1_voss_subdued", layer="campaign", act=1, district="cathedral_quarter",
            background="backgrounds/1080p/06_lightning_lab.png", music_state="04_gothic_exploration",
            speaker_id="alchemist_boss", speaker_name="Doctor Voss", expression="discomfort",
            text="Clumsy brutes. My notes point straight to MASTER TORI'S Arcane Academy. I'll come along to keep you from blowing yourselves up, though I'm not thrilled about it.",
            keywords=["MASTER TORI"],
            choices=[
                DialogueChoice(id="a1sub_next", text="Bring Doctor Voss along and head to the Arcane Academy", next_node="act2_01", effects={"recruit": "alchemist_boss", "add_item": "item_voss_syringe", "affinity": {"alchemist_boss": -1}, "act": 2, "district": "arcane_academy", "boss_clear": True, "quest_done": "q_voss", "quest_add": {"id": "q_academy", "title": "Rivals of the Academy", "status": "active"}}),
            ],
        ),

        # ======================== ACT II: ACADEMY RIVALS ========================
        "act2_01": DialogueNode(
            id="act2_01", layer="campaign", act=2, district="arcane_academy",
            background="backgrounds/1080p/08_mentors_study.png", music_state="05_mystery_tension",
            speaker_id="elder_arcanist", speaker_name="Master Tori", expression="sadness",
            text="Welcome, Ember-Kin. You stand in the wreckage of my greatest failure. Once, DOCTOR FLETCH and EMPRESS PYTHON were my two brightest students - always shoving each other across this very desk to win my praise. Now they wage a shadow war.",
            keywords=["DOCTOR FLETCH", "EMPRESS PYTHON"],
            companion_interjection={"character_id": "alchemist_boss", "name": "Doctor Voss", "line": "And while those two bicker, the Lake of Sorrows keeps swallowing the city.", "speaker": "Doctor Voss", "text": "And while those two bicker, the Lake of Sorrows keeps swallowing the city."} if has_voss else None,
            choices=[
                DialogueChoice(id="a2_fletch", text="Visit Doctor Fletch in his Clockwork Loft (Good Guys)", next_node="act2_fletch"),
                DialogueChoice(id="a2_python", text="Parley with Empress Python in the Emerald Sanctum (Bad Guys)", next_node="act2_python"),
                DialogueChoice(id="a2_truce", text="Ask Master Tori for a way to force both rivals into a truce", skill="persuasion", dc=15, next_node="act2_truce", fail_node="act2_fletch", effects={"xp": 35}),
            ],
        ),
        "act2_fletch": DialogueNode(
            id="act2_fletch", layer="campaign", act=2, district="arcane_academy",
            background="backgrounds/1080p/39_tinkerers_loft.png", music_state="04_gothic_exploration",
            speaker_id="gnome_tinkerer", speaker_name="Doctor Fletch", expression="talking",
            text="Aha! Finally someone with working neurons! My aether-ward can shield the entire valley from EMPRESS CAMILLE'S Hollowing - unlike Python's reckless green fire! Take my Aether Gear. We need a Crow-Heart clue from the DEAD CORNFIELD.",
            keywords=["EMPRESS CAMILLE", "DEAD CORNFIELD"],
            companion_interjection={"character_id": "celeste", "name": "Celeste", "line": "May the amethyst light guard your steps in that cursed field.", "speaker": "Celeste", "text": "May the amethyst light guard your steps in that cursed field."},
            choices=[
                DialogueChoice(id="a2f_go", text="Ally with Doctor Fletch and ride for the Dead Cornfield", next_node="act3_01", effects={"recruit": "gnome_tinkerer", "add_item": "item_clockwork_gear", "factions": {"academy": 3, "emerald_empire": -2}, "affinity": {"gnome_tinkerer": 3}, "act": 3, "district": "dead_cornfield", "quest_done": "q_academy", "quest_add": {"id": "q_harvest", "title": "The Black Harvest", "status": "active"}}),
            ],
        ),
        "act2_python": DialogueNode(
            id="act2_python", layer="campaign", act=2, district="arcane_academy",
            background="backgrounds/1080p/38_emerald_sanctum.png", music_state="05_mystery_tension",
            speaker_id="emerald_sorceress", speaker_name="Empress Python", expression="smile",
            text="So Fletch's little errands bored you? Wise choice. EMPRESS CAMILLE is a rotting relic clinging to a cursed lake. Help me shatter her Crimson Court, and my emerald flame will burn the Hollowing right out of Morgana's veins.",
            keywords=["EMPRESS CAMILLE", "Crimson Court"],
            companion_interjection={"character_id": "feathered_armor", "name": "Morgana", "line": "Don't trust her lightly... though her fire feels stronger than any ward.", "speaker": "Morgana", "text": "Don't trust her lightly... though her fire feels stronger than any ward."},
            choices=[
                DialogueChoice(id="a2p_deal", text="Accept Empress Python's pact and take her Emerald Shard", next_node="act3_01", effects={"add_item": "item_emerald_shard", "factions": {"emerald_empire": 3, "academy": -2}, "flag": {"python_pact": True}, "affinity": {"emerald_sorceress": 3}, "act": 3, "district": "dead_cornfield", "quest_done": "q_academy", "quest_add": {"id": "q_harvest", "title": "The Black Harvest", "status": "active"}}),
                DialogueChoice(id="a2p_refuse", text="Refuse her throne and back Doctor Fletch instead", next_node="act2_fletch", effects={"affinity": {"emerald_sorceress": -2}}),
            ],
        ),
        "act2_truce": DialogueNode(
            id="act2_truce", layer="campaign", act=2, district="arcane_academy",
            background="backgrounds/1080p/05_arcane_academy.png", music_state="03_tavern_camp",
            speaker_id="elder_arcanist", speaker_name="Master Tori", expression="smile",
            text="Remarkable. For the first time in ten years, both DOCTOR FLETCH and EMPRESS PYTHON agreed to a temporary ceasefire under my roof. Take Fletch's Aether Gear - both rivals will answer your call at the Lake!",
            keywords=["DOCTOR FLETCH", "EMPRESS PYTHON"],
            choices=[
                DialogueChoice(id="a2t_go", text="Take the gear and march toward the Dead Cornfield", next_node="act3_01", effects={"recruit": "gnome_tinkerer", "add_item": "item_clockwork_gear", "factions": {"academy": 2, "emerald_empire": 2}, "flag": {"academy_truce": True}, "xp": 45, "act": 3, "district": "dead_cornfield", "quest_done": "q_academy", "quest_add": {"id": "q_harvest", "title": "The Black Harvest", "status": "active"}}),
            ],
        ),

        # ======================== ACT III: JINN & FIDDLESTIK ========================
        "act3_01": DialogueNode(
            id="act3_01", layer="campaign", act=3, district="dead_cornfield",
            background="backgrounds/1080p/09_dead_cornfield.png", music_state="07_tragedy_betrayal",
            speaker_id="fiddlestik", speaker_name="Fiddlestik, the Red-Eyed", expression="sadness",
            text="Another traveler with a warm lantern. Look closely at this splintered post. My best friend JINN left me bleeding straw in this mud when EMPRESS CAMILLE offered him black wings. He still wears a scrap of our old green coat.",
            keywords=["JINN", "EMPRESS CAMILLE"],
            choices=[
                DialogueChoice(id="a3_charm", text="Comfort Fiddlestik and ask for a keepsake of who Jinn used to be", skill="persuasion", dc=12, next_node="act3_charm_get", fail_node="act3_rookery", effects={"affinity": {"fiddlestik": 2}, "xp": 25}),
                DialogueChoice(id="a3_vengeance", text="Promise to hunt Jinn down at the Crow Rookery for vengeance", next_node="act3_rookery", effects={"affinity": {"fiddlestik": 2}, "flag": {"promised_vengeance": True}}),
            ],
        ),
        "act3_charm_get": DialogueNode(
            id="act3_charm_get", layer="campaign", act=3, district="dead_cornfield",
            background="backgrounds/1080p/09_dead_cornfield.png", music_state="07_tragedy_betrayal",
            speaker_id="fiddlestik", speaker_name="Fiddlestik, the Red-Eyed", expression="thoughtfulness",
            text="Take this STRAW CHARM. Jinn braided it for me before the Black Harvest. If there is a shred of my friend left beneath those crow teeth... make him look at it.",
            keywords=["STRAW CHARM", "Black Harvest"],
            choices=[
                DialogueChoice(id="a3c_go", text="Take Fiddlestik's Charm and climb to the Crow Rookery", next_node="act3_rookery", effects={"add_item": "item_straw_charm", "recruit": "fiddlestik"}),
            ],
        ),
        "act3_rookery": DialogueNode(
            id="act3_rookery", layer="campaign", act=3, district="dead_cornfield",
            background="backgrounds/1080p/29_crow_rookery.png", music_state="06_boss_showdown",
            speaker_id="jinn", speaker_name="Jinn, the Oathbreaker", expression="aggression",
            text="Did the stitched puppet send you to weep over old straw? EMPRESS CAMILLE gave me the sky! What did loyalty ever give us but rain and rot?!",
            keywords=["EMPRESS CAMILLE"],
            boss_duel=BossDuelState(boss_id="jinn", boss_name="Jinn, the Oathbreaker", resolve=3, resolve_max=3, round_num=1),
            choices=[
                DialogueChoice(id="a3_redeem", text="Hold up Fiddlestik's Straw Charm and point to Jinn's torn green tunic", skill="insight", dc=14, advantage=has_charm, next_node="act3_jinn_redeemed", fail_node="act3_jinn_defeated", effects={"boss_dmg": 3, "xp": 45}),
                DialogueChoice(id="a3_fight", text="Strike Jinn down alongside Fiddlestik's fury", skill="intimidation", dc=14, next_node="act3_jinn_defeated", fail_node="act3_jinn_defeated", effects={"boss_dmg": 3, "hp": -5, "xp": 35}),
                DialogueChoice(id="a3_bargain", text="Offer Jinn a covert deal - guide us into Camille's cathedral unseen", skill="deception", dc=13, next_node="act3_jinn_bargain", fail_node="act3_jinn_defeated", effects={"boss_dmg": 2, "xp": 30}),
            ],
        ),
        "act3_jinn_redeemed": DialogueNode(
            id="act3_jinn_redeemed", layer="campaign", act=3, district="dead_cornfield",
            background="backgrounds/1080p/29_crow_rookery.png", music_state="07_tragedy_betrayal",
            speaker_id="jinn", speaker_name="Jinn, the Oathbreaker", expression="sadness",
            text="...No. I tore that coat off... why is it still around my throat? Fiddlestik... I traded my only brother for a cage of feathers. Take my wings, Ember-Kin. We end EMPRESS CAMILLE tonight.",
            keywords=["EMPRESS CAMILLE"],
            choices=[
                DialogueChoice(id="a3r_go", text="Fly with Jinn toward the Lake of Sorrows", next_node="act4_01", effects={"recruit": "jinn", "add_item": "item_crow_feather", "affinity": {"jinn": 3, "fiddlestik": 2}, "boss_clear": True, "act": 4, "district": "lake_of_sorrows", "quest_done": "q_harvest", "quest_add": {"id": "q_throne", "title": "The Crimson Throne", "status": "active"}}),
            ],
        ),
        "act3_jinn_defeated": DialogueNode(
            id="act3_jinn_defeated", layer="campaign", act=3, district="dead_cornfield",
            background="backgrounds/1080p/29_crow_rookery.png", music_state="07_tragedy_betrayal",
            speaker_id="fiddlestik", speaker_name="Fiddlestik, the Red-Eyed", expression="calm",
            text="It is done. Jinn's black feathers drift into the fog. Keep this CROW FEATHER - it opens the warded gates of EMPRESS CAMILLE'S ruined cathedral.",
            keywords=["CROW FEATHER", "EMPRESS CAMILLE"],
            choices=[
                DialogueChoice(id="a3d_go", text="March with Fiddlestik to the Lake of Sorrows", next_node="act4_01", effects={"recruit": "fiddlestik", "add_item": "item_crow_feather", "boss_clear": True, "act": 4, "district": "lake_of_sorrows", "quest_done": "q_harvest", "quest_add": {"id": "q_throne", "title": "The Crimson Throne", "status": "active"}}),
            ],
        ),
        "act3_jinn_bargain": DialogueNode(
            id="act3_jinn_bargain", layer="campaign", act=3, district="dead_cornfield",
            background="backgrounds/1080p/29_crow_rookery.png", music_state="05_mystery_tension",
            speaker_id="jinn", speaker_name="Jinn, the Oathbreaker", expression="smile",
            text="Clever little mortal. Camille grows tiresome anyway. Follow my shadow across the LAKE OF SORROWS - I'll open her back door.",
            keywords=["LAKE OF SORROWS"],
            choices=[
                DialogueChoice(id="a3b_go", text="Follow Jinn to the Lake of Sorrows", next_node="act4_01", effects={"recruit": "jinn", "add_item": "item_crow_feather", "affinity": {"fiddlestik": -2}, "boss_clear": True, "act": 4, "district": "lake_of_sorrows", "quest_done": "q_harvest", "quest_add": {"id": "q_throne", "title": "The Crimson Throne", "status": "active"}}),
            ],
        ),

        # ======================== ACT IV: EMPRESS CAMILLE ========================
        "act4_01": DialogueNode(
            id="act4_01", layer="campaign", act=4, district="lake_of_sorrows",
            background="backgrounds/1080p/23_cathedral_altar.png", music_state="06_boss_showdown",
            speaker_id="stephan", speaker_name="Stephan", expression="aggression",
            text="HOLD THE LINE! Lumi, keep that ward up! Rouge, watch the rafters! Wait - is that an Ember-Kin dragon?! Thank the stars - help us push EMPRESS CAMILLE back!",
            keywords=["EMPRESS CAMILLE"],
            companion_interjection={"character_id": "lumi", "name": "Lumi", "line": "Our golden barrier won't hold another wave of crows!", "speaker": "Lumi", "text": "Our golden barrier won't hold another wave of crows!"},
            choices=[
                DialogueChoice(id="a4_enter", text="Charge onto the altar steps and confront Empress Camille", next_node="act4_boss"),
            ],
        ),
        "act4_boss": DialogueNode(
            id="act4_boss", layer="campaign", act=4, district="lake_of_sorrows",
            background="backgrounds/1080p/13_crimson_throne.png", music_state="06_boss_showdown",
            speaker_id="empress", speaker_name="Empress Camille", expression="aggression",
            text=f"So the last Ember-Kin crawls into my nave. Without the HOLLOWING, this valley would have rotted into dust centuries ago! Kneel, {mc}, or watch your little resistance drown in black feathers!",
            keywords=["HOLLOWING", "Ember-Kin"],
            boss_duel=BossDuelState(boss_id="empress", boss_name="Empress Camille, Monarch of Crows", resolve=4, resolve_max=4, round_num=1),
            choices=[
                DialogueChoice(
                    id="a4_dawn", text="Combine Doctor Fletch's Aether Gear, Doctor Voss's serum, and Ember-Kin fire to shatter the curse!",
                    skill="arcana", dc=14, advantage=(has_voss or has_fletch), next_node="ending_dawn", fail_node="ending_hollow",
                    effects={"boss_dmg": 4, "xp": 100},
                ),
                DialogueChoice(
                    id="a4_python", text="Unleash Empress Python's Emerald Shard to usurp the Crimson Throne!",
                    skill="intimidation", dc=14, advantage=has_python, next_node="ending_emerald", fail_node="ending_hollow",
                    effects={"boss_dmg": 4, "xp": 100},
                ),
                DialogueChoice(
                    id="a4_pact", text="Parley with Empress Camille - bind the Lake so Morgana is spared",
                    skill="persuasion", dc=15, advantage=(has_jinn or has_fiddle), next_node="ending_crimson", fail_node="ending_hollow",
                    effects={"boss_dmg": 4, "xp": 100},
                ),
            ],
        ),

        # ======================== ENDINGS -> INFINITE MODE ========================
        "ending_dawn": DialogueNode(
            id="ending_dawn", layer="campaign", act=4, district="lake_of_sorrows",
            background="backgrounds/1080p/32_dawn_clearing.png", music_state="03_tavern_camp",
            speaker_id="feathered_armor", speaker_name="Morgana", expression="smile",
            text=f"Sunlight... real sunlight over the valley. The Hollowing is broken, {mc}. My memories are returning - and {dragon}'s flame lit the way. Yet new contracts, rival factions, and mysteries already stir across all 5 districts.",
            keywords=["Hollowing"],
            choices=[
                DialogueChoice(id="end_inf", text="Enter Infinite Campaign Mode (Procedural + AI Dungeon Master)", next_node="__ENTER_INFINITE__", effects={"boss_clear": True, "quest_done": "q_throne", "flag": {"ending": "dawn", "campaign_complete": True}, "add_item": "item_crimson_crown"}),
            ],
        ),
        "ending_emerald": DialogueNode(
            id="ending_emerald", layer="campaign", act=4, district="lake_of_sorrows",
            background="backgrounds/1080p/38_emerald_sanctum.png", music_state="05_mystery_tension",
            speaker_id="emerald_sorceress", speaker_name="Empress Python", expression="laughter",
            text=f"Camille's crown is ash, and the valley answers to EMERALD FIRE now! True to my word, Morgana's curse is burned clean. Come, {mc} - an empire of endless intrigues awaits.",
            keywords=["EMERALD FIRE"],
            choices=[
                DialogueChoice(id="end_inf_e", text="Enter Infinite Campaign Mode (Procedural + AI Dungeon Master)", next_node="__ENTER_INFINITE__", effects={"boss_clear": True, "quest_done": "q_throne", "flag": {"ending": "emerald", "campaign_complete": True}, "add_item": "item_crimson_crown"}),
            ],
        ),
        "ending_crimson": DialogueNode(
            id="ending_crimson", layer="campaign", act=4, district="lake_of_sorrows",
            background="backgrounds/1080p/13_crimson_throne.png", music_state="01_starting_screen",
            speaker_id="empress", speaker_name="Empress Camille", expression="smile",
            text=f"A rare mortal who understands balance. Morgana's soul is returned to her, and my crows shall fly at your side as envoys of the CRIMSON COURT. The night is young, {mc}.",
            keywords=["CRIMSON COURT"],
            choices=[
                DialogueChoice(id="end_inf_c", text="Enter Infinite Campaign Mode (Procedural + AI Dungeon Master)", next_node="__ENTER_INFINITE__", effects={"boss_clear": True, "quest_done": "q_throne", "flag": {"ending": "crimson", "campaign_complete": True}, "add_item": "item_crimson_crown"}),
            ],
        ),
        "ending_hollow": DialogueNode(
            id="ending_hollow", layer="campaign", act=4, district="lake_of_sorrows",
            background="backgrounds/1080p/48_eclipse_citadel.png", music_state="07_tragedy_betrayal",
            speaker_id="feathered_armor", speaker_name="Morgana", expression="thoughtfulness",
            text=f"The seal shattered under an eclipse sky! Empress Camille fled into the mist, and the valley is fractured into warring districts. We survived, {mc} - now the real endless war begins.",
            keywords=["eclipse"],
            choices=[
                DialogueChoice(id="end_inf_h", text="Enter Infinite Campaign Mode (Procedural + AI Dungeon Master)", next_node="__ENTER_INFINITE__", effects={"boss_clear": True, "quest_done": "q_throne", "flag": {"ending": "eclipse", "campaign_complete": True}}),
            ],
        ),
    }

    return nodes.get(node_id, nodes["prologue_01"])
