# Track 5B Original Bug Inventory

The inventory covers all 168 original bug markers across 106 GDScript files at
commit `99f64781`. Paths and line numbers refer to that snapshot.

The maintainer's decisions classify 97 markers as Class A and
71 as Class B. The 49 hitbox midpoint sites are Class A.

Focused checks run through `test_track5b_entities`, `test_midpoint_knockback`,
`test_boss_damage`, `test_editor_resources`, and `test_settings`.
The midpoint checks compare knockback from both sides with unequal mask widths.

| ID | Baseline location | Class | Resolution |
|---|---|---|---|
| 1 | `port/objects/blocks/obj_block.gd:110` | B | Remove unreachable or redundant code while preserving the current event result. |
| 2 | `port/objects/blocks/obj_pswitch_press.gd:32` | A | Instance ownership. Bind the lighting effect to the switch that created it. |
| 3 | `port/objects/blocks/obj_rockparent.gd:162` | B | Remove unreachable or redundant code while preserving the current event result. |
| 4 | `port/objects/bosses/obj_NSMBU_boomboom.gd:49` | B | Remove unreachable or redundant code while preserving the current event result. |
| 5 | `port/objects/bosses/obj_NSMBU_boomboom_b.gd:39` | B | Remove unreachable or redundant code while preserving the current event result. |
| 6 | `port/objects/bosses/obj_NSMBU_boomboom_b.gd:57` | B | Asymmetric acceleration caps define the classic large Boom Boom movement. |
| 7 | `port/objects/bosses/obj_NSMBU_bowser.gd:201` | B | Remove unreachable or redundant code while preserving the current event result. |
| 8 | `port/objects/bosses/obj_NSMBU_bowserjr.gd:172` | B | Remove unreachable or redundant code while preserving the current event result. |
| 9 | `port/objects/bosses/obj_NSMBU_bowserjr.gd:208` | B | Remove unreachable or redundant code while preserving the current event result. |
| 10 | `port/objects/bosses/obj_NSMBU_bowserjr.gd:235` | B | Remove unreachable or redundant code while preserving the current event result. |
| 11 | `port/objects/bosses/obj_SMB3_bowser.gd:101` | B | Remove unreachable or redundant code while preserving the current event result. |
| 12 | `port/objects/bosses/obj_SMB3_bowser.gd:155` | B | Remove unreachable or redundant code while preserving the current event result. |
| 13 | `port/objects/bosses/obj_SMB_bowser.gd:64` | B | Remove unreachable or redundant code while preserving the current event result. |
| 14 | `port/objects/bosses/obj_SMW_bowser.gd:145` | B | Remove unreachable or redundant code while preserving the current event result. |
| 15 | `port/objects/bosses/obj_SMW_bowser.gd:205` | B | Remove unreachable or redundant code while preserving the current event result. |
| 16 | `port/objects/bosses/obj_SMW_bowser.gd:240` | B | Keep the original firing timeline and counter behavior. |
| 17 | `port/objects/bosses/obj_bowserjr.gd:387` | A | Correct attack and target midpoints while keeping the existing direction signs and speed thresholds. |
| 18 | `port/objects/bosses/obj_bowserjr_shell.gd:111` | A | Use the one-way gate that blocks motion to the right. |
| 19 | `port/objects/bosses/obj_bowserjr_shell.gd:235` | A | Correct attack and target midpoints while keeping the existing direction signs and speed thresholds. |
| 20 | `port/objects/core/obj_enemyparent.gd:376` | A | Correct attack and target midpoints while keeping the existing direction signs and speed thresholds. |
| 21 | `port/objects/core/obj_persistent.gd:722` | A | Load both historical key spellings and restore the name used by the next save. |
| 22 | `port/objects/decorations/obj_decoracion_2.gd:43` | B | The source omits these SMB2 assets. Preserve the existing fallback for optional styles. |
| 23 | `port/objects/decorations/obj_decoracion_3.gd:43` | B | The source omits these SMB2 assets. Preserve the existing fallback for optional styles. |
| 24 | `port/objects/decorations/obj_sidefade.gd:26` | A | Camera coordinates and width are mixed in the transition. Verify at a nonzero camera origin. |
| 25 | `port/objects/decorations/obj_sidefade.gd:30` | A | Camera coordinates and width are mixed in the transition. Verify at a nonzero camera origin. |
| 26 | `port/objects/editor/obj_block_hidden_res.gd:58` | A | Instance field lookup was already corrected in the port. Verify winged preview behavior. |
| 27 | `port/objects/editor/obj_boomerangbro_res.gd:66` | A | Editor card target or limit points at a different entity. |
| 28 | `port/objects/editor/obj_card_item.gd:84` | A | Editor card target or limit points at a different entity. |
| 29 | `port/objects/editor/obj_editormanager.gd:216` | A | Editor movement preview uses an incorrect expression or source offset. |
| 30 | `port/objects/editor/obj_egg_red_res.gd:90` | A | A misspelled state field loses the intended assignment. |
| 31 | `port/objects/editor/obj_egg_res.gd:82` | A | A misspelled state field loses the intended assignment. |
| 32 | `port/objects/editor/obj_mechakoopa_res.gd:29` | A | Keep the Mechakoopa resource when its empty transformation event is invoked. |
| 33 | `port/objects/editor/obj_night_change.gd:408` | A | Reset the daytime underwater cloud to its theme frame. |
| 34 | `port/objects/enemies/obj_NSMBU_charginchuck.gd:186` | A | Correct attack and target midpoints while keeping the existing direction signs and speed thresholds. |
| 35 | `port/objects/enemies/obj_banzaibill.gd:138` | A | Correct attack and target midpoints while keeping the existing direction signs and speed thresholds. |
| 36 | `port/objects/enemies/obj_beachkoopa_b.gd:84` | A | Correct attack and target midpoints while keeping the existing direction signs and speed thresholds. |
| 37 | `port/objects/enemies/obj_beachkoopa_b.gd:115` | A | Check left-side shells during leftward movement. |
| 38 | `port/objects/enemies/obj_beachkoopa_red.gd:54` | A | Correct attack and target midpoints while keeping the existing direction signs and speed thresholds. |
| 39 | `port/objects/enemies/obj_beachkoopa_red.gd:72` | A | Check left-side shells during leftward movement. |
| 40 | `port/objects/enemies/obj_beachkoopa_red_b.gd:34` | A | Check left-side shells during leftward movement. |
| 41 | `port/objects/enemies/obj_boo.gd:228` | A | Correct attack and target midpoints while keeping the existing direction signs and speed thresholds. |
| 42 | `port/objects/enemies/obj_bulletbill.gd:101` | A | Correct attack and target midpoints while keeping the existing direction signs and speed thresholds. |
| 43 | `port/objects/enemies/obj_bulletbull_red.gd:97` | A | Correct attack and target midpoints while keeping the existing direction signs and speed thresholds. |
| 44 | `port/objects/enemies/obj_buzzy_ceiling.gd:114` | A | Correct attack and target midpoints while keeping the existing direction signs and speed thresholds. |
| 45 | `port/objects/enemies/obj_buzzybeetle.gd:286` | A | Correct attack and target midpoints while keeping the existing direction signs and speed thresholds. |
| 46 | `port/objects/enemies/obj_buzzybeetle_b.gd:269` | A | Correct attack and target midpoints while keeping the existing direction signs and speed thresholds. |
| 47 | `port/objects/enemies/obj_buzzybeetle_b.gd:349` | B | Keep the legacy shell hardness transition. |
| 48 | `port/objects/enemies/obj_charginchuck.gd:249` | A | Correct attack and target midpoints while keeping the existing direction signs and speed thresholds. |
| 49 | `port/objects/enemies/obj_cheepcheep.gd:235` | A | Correct attack and target midpoints while keeping the existing direction signs and speed thresholds. |
| 50 | `port/objects/enemies/obj_cheepcheep2.gd:168` | A | Correct attack and target midpoints while keeping the existing direction signs and speed thresholds. |
| 51 | `port/objects/enemies/obj_claw.gd:39` | A | A misspelled state field loses the intended assignment. |
| 52 | `port/objects/enemies/obj_claw.gd:132` | A | Use the player's bounds for the claw's gate collision check. |
| 53 | `port/objects/enemies/obj_claw.gd:176` | A | A misspelled state field loses the intended assignment. |
| 54 | `port/objects/enemies/obj_claw.gd:214` | A | A boolean is used where speed magnitude is intended. Verify both swing directions. |
| 55 | `port/objects/enemies/obj_cloud_lakitu.gd:148` | A | Vertical response checks a horizontal velocity that was just cleared. |
| 56 | `port/objects/enemies/obj_cooligan.gd:222` | A | Correct attack and target midpoints while keeping the existing direction signs and speed thresholds. |
| 57 | `port/objects/enemies/obj_cooligan.gd:282` | A | Correct attack and target midpoints while keeping the existing direction signs and speed thresholds. |
| 58 | `port/objects/enemies/obj_enemyfrozen.gd:348` | B | Keep the classic surface test and bounce behavior. |
| 59 | `port/objects/enemies/obj_floruga.gd:236` | A | The assignment targets the source instead of the newly created actor. |
| 60 | `port/objects/enemies/obj_floruga.gd:252` | A | Body iteration uses the wrong segment indices and can target object index zero. |
| 61 | `port/objects/enemies/obj_galoomba.gd:250` | A | Correct attack and target midpoints while keeping the existing direction signs and speed thresholds. |
| 62 | `port/objects/enemies/obj_galoomba2.gd:64` | A | Correct attack and target midpoints while keeping the existing direction signs and speed thresholds. |
| 63 | `port/objects/enemies/obj_galoomba2_b.gd:68` | A | Correct attack and target midpoints while keeping the existing direction signs and speed thresholds. |
| 64 | `port/objects/enemies/obj_galoomba_b.gd:4` | B | Retain the registered sprite when SMB2 has no large Shy Guy asset. |
| 65 | `port/objects/enemies/obj_galoomba_b.gd:189` | A | Correct attack and target midpoints while keeping the existing direction signs and speed thresholds. |
| 66 | `port/objects/enemies/obj_hammerbro.gd:411` | A | Correct attack and target midpoints while keeping the existing direction signs and speed thresholds. |
| 67 | `port/objects/enemies/obj_koopa.gd:183` | A | Correct attack and target midpoints while keeping the existing direction signs and speed thresholds. |
| 68 | `port/objects/enemies/obj_koopa_b.gd:93` | A | Correct attack and target midpoints while keeping the existing direction signs and speed thresholds. |
| 69 | `port/objects/enemies/obj_koopa_b.gd:171` | B | Keep the default large-shell occupant state. |
| 70 | `port/objects/enemies/obj_koopa_red.gd:181` | A | Correct attack and target midpoints while keeping the existing direction signs and speed thresholds. |
| 71 | `port/objects/enemies/obj_koopa_red_b.gd:97` | A | Correct attack and target midpoints while keeping the existing direction signs and speed thresholds. |
| 72 | `port/objects/enemies/obj_koopa_red_b.gd:176` | B | Keep the default large-shell occupant state. |
| 73 | `port/objects/enemies/obj_lakitu.gd:245` | A | Correct attack and target midpoints while keeping the existing direction signs and speed thresholds. |
| 74 | `port/objects/enemies/obj_magikoopa.gd:206` | A | Correct attack and target midpoints while keeping the existing direction signs and speed thresholds. |
| 75 | `port/objects/enemies/obj_rocangrejo.gd:176` | A | Correct attack and target midpoints while keeping the existing direction signs and speed thresholds. |
| 76 | `port/objects/enemies/obj_rocky.gd:164` | B | Keep the extra death motion and smoke specific to NSMBU. |
| 77 | `port/objects/enemies/obj_sledgebro.gd:368` | A | Correct attack and target midpoints while keeping the existing direction signs and speed thresholds. |
| 78 | `port/objects/enemies/obj_snow_ball_held.gd:121` | A | Correct attack and target midpoints while keeping the existing direction signs and speed thresholds. |
| 79 | `port/objects/enemies/obj_snowball.gd:197` | A | A rejected freeze contact leaves an orphaned frozen actor. |
| 80 | `port/objects/enemies/obj_spike.gd:325` | A | Correct attack and target midpoints while keeping the existing direction signs and speed thresholds. |
| 81 | `port/objects/enemies/obj_spike_ball_b.gd:130` | A | Collision or transition action selects the wrong target. |
| 82 | `port/objects/enemies/obj_spiny.gd:256` | A | Correct attack and target midpoints while keeping the existing direction signs and speed thresholds. |
| 83 | `port/objects/enemies/obj_spiny.gd:293` | A | Correct attack and target midpoints while keeping the existing direction signs and speed thresholds. |
| 84 | `port/objects/enemies/obj_thwomp.gd:326` | A | A local sprite calculation is bypassed by a read of the instance field. |
| 85 | `port/objects/enemies/obj_thwomp.gd:375` | A | Correct attack and target midpoints while keeping the existing direction signs and speed thresholds. |
| 86 | `port/objects/enemies/obj_thwomp_b.gd:280` | A | Correct attack and target midpoints while keeping the existing direction signs and speed thresholds. |
| 87 | `port/objects/enemies/obj_waddlewing.gd:170` | A | Correct attack and target midpoints while keeping the existing direction signs and speed thresholds. |
| 88 | `port/objects/gimmicks/obj_SMB_castle_front.gd:32` | A | Use the mountain-night sprite frame for the front of the castle. |
| 89 | `port/objects/gimmicks/obj_axe_smw.gd:258` | A | Collision or transition action selects the wrong target. |
| 90 | `port/objects/gimmicks/obj_door_switch_exit.gd:33` | A | The exit assigns the animation speed twice instead of resetting the frame. |
| 91 | `port/objects/gimmicks/obj_goalgate_tape.gd:89` | A | Restore the missing goal tape score band between 89 and 113 pixels. |
| 92 | `port/objects/gimmicks/obj_lava_lift.gd:49` | B | Remove unreachable or redundant code while preserving the current event result. |
| 93 | `port/objects/gimmicks/obj_spring_land.gd:47` | B | Keep the classic surface test and bounce behavior. |
| 94 | `port/objects/hazards/obj_bullebill_base.gd:103` | A | Use the vertical camera origin for the red platform's launcher check. |
| 95 | `port/objects/hazards/obj_bullebill_base.gd:269` | A | Correct attack and target midpoints while keeping the existing direction signs and speed thresholds. |
| 96 | `port/objects/hazards/obj_bullebill_base.gd:350` | A | Track rightward shells in the right shot slot. |
| 97 | `port/objects/hazards/obj_bullebill_base.gd:356` | A | Track other spawned rightward payloads in the right shot slot. |
| 98 | `port/objects/hazards/obj_bullebill_base_red.gd:175` | A | Correct attack and target midpoints while keeping the existing direction signs and speed thresholds. |
| 99 | `port/objects/hazards/obj_cannon.gd:83` | A | Place smoke at the muzzle using the cannon's aim angle on both axes. |
| 100 | `port/objects/hazards/obj_cannon.gd:89` | A | Launch the cannonball from the same muzzle position. |
| 101 | `port/objects/hazards/obj_cannon.gd:125` | A | Correct attack and target midpoints while keeping the existing direction signs and speed thresholds. |
| 102 | `port/objects/hazards/obj_cannon_red.gd:57` | A | Correct attack and target midpoints while keeping the existing direction signs and speed thresholds. |
| 103 | `port/objects/hazards/obj_icicle2.gd:2` | A | Respawn the same icicle subtype at its original anchor. |
| 104 | `port/objects/hazards/obj_lava_water.gd:264` | B | The source omits these SMB2 assets. Preserve the existing fallback for optional styles. |
| 105 | `port/objects/hazards/obj_lava_water.gd:267` | B | The source omits these SMB2 assets. Preserve the existing fallback for optional styles. |
| 106 | `port/objects/hazards/obj_skewertrunk.gd:219` | A | Collision or transition action selects the wrong target. |
| 107 | `port/objects/hazards/obj_soplete_invert_global.gd:47` | A | Collision or transition action selects the wrong target. |
| 108 | `port/objects/items/obj_brickhelmet.gd:152` | B | Keep goal attachment based on the parent object index. |
| 109 | `port/objects/items/obj_brickhelmet.gd:208` | A | Correct attack and target midpoints while keeping the existing direction signs and speed thresholds. |
| 110 | `port/objects/items/obj_brickhelmet.gd:801` | B | Keep goal attachment based on the parent object index. |
| 111 | `port/objects/items/obj_brohammer.gd:84` | A | Correct attack and target midpoints while keeping the existing direction signs and speed thresholds. |
| 112 | `port/objects/items/obj_egg.gd:216` | B | Remove unreachable or redundant code while preserving the current event result. |
| 113 | `port/objects/items/obj_egg.gd:313` | A | Correct attack and target midpoints while keeping the existing direction signs and speed thresholds. |
| 114 | `port/objects/items/obj_egg.gd:358` | A | Correct attack and target midpoints while keeping the existing direction signs and speed thresholds. |
| 115 | `port/objects/items/obj_egg_blue.gd:16` | B | Remove unreachable or redundant code while preserving the current event result. |
| 116 | `port/objects/items/obj_egg_red.gd:16` | B | Remove unreachable or redundant code while preserving the current event result. |
| 117 | `port/objects/items/obj_fireflower.gd:4` | A | The absent SMB2 sprite can reach a non-nullable sprite property. |
| 118 | `port/objects/items/obj_helmet.gd:89` | B | Keep goal attachment based on the parent object index. |
| 119 | `port/objects/items/obj_helmet.gd:153` | A | Correct attack and target midpoints while keeping the existing direction signs and speed thresholds. |
| 120 | `port/objects/items/obj_helmet.gd:284` | A | Correct attack and target midpoints while keeping the existing direction signs and speed thresholds. |
| 121 | `port/objects/items/obj_helmet.gd:990` | B | Keep goal attachment based on the parent object index. |
| 122 | `port/objects/items/obj_parcarry.gd:2` | B | Keep the legacy actor dormant and leave its dormant branch ordering intact. |
| 123 | `port/objects/items/obj_parcarry.gd:23` | B | Keep the legacy actor dormant and leave its dormant branch ordering intact. |
| 124 | `port/objects/items/obj_parcarry.gd:412` | A | Correct attack and target midpoints while keeping the existing direction signs and speed thresholds. |
| 125 | `port/objects/items/obj_parcarry.gd:430` | B | Keep the legacy actor dormant and leave its dormant branch ordering intact. |
| 126 | `port/objects/player/obj_clown_explotion.gd:20` | B | Remove unreachable or redundant code while preserving the current event result. |
| 127 | `port/objects/player/obj_clown_explotion.gd:27` | B | Remove unreachable or redundant code while preserving the current event result. |
| 128 | `port/objects/player/obj_clown_explotion.gd:35` | B | Remove unreachable or redundant code while preserving the current event result. |
| 129 | `port/objects/player/obj_deadmario.gd:312` | A | Process each fish in the parent-class group once during player cutscenes. |
| 130 | `port/objects/player/obj_link_arrow.gd:60` | A | Camera coordinates and width are mixed in the transition. Verify at a nonzero camera origin. |
| 131 | `port/objects/player/obj_marioU.gd:767` | B | Keep the classic ground-pound update and propeller glide sound timing. |
| 132 | `port/objects/player/obj_marioU.gd:1567` | B | Keep the classic ground-pound update and propeller glide sound timing. |
| 133 | `port/objects/player/obj_mario_pballon.gd:246` | A | Use the one-way gate that blocks motion to the right. |
| 134 | `port/objects/player/obj_mario_transform2.gd:394` | A | Process each fish in the parent-class group once during player cutscenes. |
| 135 | `port/objects/player/obj_player_goal_smb2.gd:9` | B | Keep the SMB2 goal pose's independent movement setup. |
| 136 | `port/objects/player/obj_player_goal_smb3.gd:61` | A | Initialize the goal's star palette independently of the legacy Create event chain. |
| 137 | `port/objects/player/obj_player_trail.gd:13` | A | A misspelled state field loses the intended assignment. |
| 138 | `port/objects/player/obj_tongue.gd:212` | B | Keep the original latch timing and dormant branch. |
| 139 | `port/objects/player/obj_tongue_blue.gd:212` | B | Keep the original latch timing and dormant branch. |
| 140 | `port/objects/player/obj_yoshi2.gd:78` | A | A misspelled state field loses the intended assignment. |
| 141 | `port/objects/ui/obj_login_control.gd:24` | A | Camera coordinates and width are mixed in the transition. Verify at a nonzero camera origin. |
| 142 | `port/scripts/decorations/__background_set_element.gd:98` | A | Layer depth search uses the slot instead of the candidate index. |
| 143 | `port/scripts/player/scr_marioclimb.gd:204` | B | The source omits these SMB2 assets. Preserve the existing fallback for optional styles. |
| 144 | `port/scripts/player/scr_marioclimb.gd:208` | B | The source omits these SMB2 assets. Preserve the existing fallback for optional styles. |
| 145 | `port/scripts/player/scr_marioclimb.gd:212` | B | The source omits these SMB2 assets. Preserve the existing fallback for optional styles. |
| 146 | `port/scripts/player/scr_marioclimb.gd:216` | B | The source omits these SMB2 assets. Preserve the existing fallback for optional styles. |
| 147 | `port/scripts/player/scr_marioclimb.gd:220` | B | The source omits these SMB2 assets. Preserve the existing fallback for optional styles. |
| 148 | `port/scripts/player/scr_marioclimb.gd:224` | B | The source omits these SMB2 assets. Preserve the existing fallback for optional styles. |
| 149 | `port/scripts/player/scr_marioclimb.gd:228` | B | The source omits these SMB2 assets. Preserve the existing fallback for optional styles. |
| 150 | `port/scripts/player/scr_marioclimb.gd:232` | B | The source omits these SMB2 assets. Preserve the existing fallback for optional styles. |
| 151 | `port/scripts/player/scr_marioduck.gd:190` | B | The source omits these SMB2 assets. Preserve the existing fallback for optional styles. |
| 152 | `port/scripts/player/scr_marioduck.gd:194` | B | The source omits these SMB2 assets. Preserve the existing fallback for optional styles. |
| 153 | `port/scripts/player/scr_marioduck.gd:198` | B | The source omits these SMB2 assets. Preserve the existing fallback for optional styles. |
| 154 | `port/scripts/player/scr_marioduck.gd:202` | B | The source omits these SMB2 assets. Preserve the existing fallback for optional styles. |
| 155 | `port/scripts/player/scr_marioduck.gd:206` | B | The source omits these SMB2 assets. Preserve the existing fallback for optional styles. |
| 156 | `port/scripts/player/scr_marioduck.gd:210` | B | The source omits these SMB2 assets. Preserve the existing fallback for optional styles. |
| 157 | `port/scripts/player/scr_marioduck.gd:214` | B | The source omits these SMB2 assets. Preserve the existing fallback for optional styles. |
| 158 | `port/scripts/player/scr_marioduck.gd:218` | B | The source omits these SMB2 assets. Preserve the existing fallback for optional styles. |
| 159 | `port/scripts/player/scr_mariohold.gd:142` | B | The source omits these SMB2 assets. Preserve the existing fallback for optional styles. |
| 160 | `port/scripts/player/scr_mariohold.gd:146` | B | The source omits these SMB2 assets. Preserve the existing fallback for optional styles. |
| 161 | `port/scripts/player/scr_mariohold.gd:150` | B | The source omits these SMB2 assets. Preserve the existing fallback for optional styles. |
| 162 | `port/scripts/player/scr_mariohold.gd:154` | B | The source omits these SMB2 assets. Preserve the existing fallback for optional styles. |
| 163 | `port/scripts/player/scr_mariohold.gd:158` | B | The source omits these SMB2 assets. Preserve the existing fallback for optional styles. |
| 164 | `port/scripts/player/scr_mariohold.gd:162` | B | The source omits these SMB2 assets. Preserve the existing fallback for optional styles. |
| 165 | `port/scripts/player/scr_mariohold.gd:166` | B | The source omits these SMB2 assets. Preserve the existing fallback for optional styles. |
| 166 | `port/scripts/player/scr_mariohold.gd:170` | B | The source omits these SMB2 assets. Preserve the existing fallback for optional styles. |
| 167 | `port/scripts/player/scr_mariojump.gd:190` | B | The source omits these SMB2 assets. Preserve the existing fallback for optional styles. |
| 168 | `port/scripts/player/scr_mariojump.gd:194` | B | The source omits these SMB2 assets. Preserve the existing fallback for optional styles. |
