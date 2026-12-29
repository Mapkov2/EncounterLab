# Gemellus Prime — Heroic

Type `/el gemellus` or choose Worldcore → Gemellus Prime. Use the existing movement and camera controls, F for damage, and the configured Kick binding (normally T). Play the full six-minute pull, or start just before a constellation with the Spread, Swarm or Two Stars checkpoints. The three plan buttons change the NPCs' formation, not your position. Walk to your star. You can try all six orders, but each constellation is usable only once per pull.

## Reference

- [Actual 6:35 Heroic kill and casts](https://www.warcraftlogs.com/reports/mzYRfPraFW94Xh2N?fight=10&hostility=1&type=casts&view=events). Proliferate cast ends at approximately 1:39.016, 3:21.263 and 5:03.495; the log records a nine-second cast. The PTR journal describes eight seconds of damage followed by the eruption. This drill uses the nine-second training countdown and models a hypothetical fourth repetition, not seen before victory in this report.
- [Kalamazi ranged POV](https://www.youtube.com/watch?v=g4Saib08100&t=21s) and [Dratnos tank POV](https://www.youtube.com/watch?v=mr7nIDQzak4&t=1834s) explain the spread, mixed and two-stack formations, Mercurial's split on kick and what becomes stronger afterward. The original PTR kill follows Cosmic Invaders → Leader of the Swarm → Two From One. Different orders and the post-kill enrage window are training extrapolations using the same documented rules.
- [PTR Dungeon Journal export](https://www.wowhead.com/news/patch-12-2-dungeon-journal-for-the-worldcore-raid-and-the-gearhold-lair-384106) confirms Shield of Many (99% for up to 20 seconds while spawn survive); the shield may drop with adds still alive once its timer expires. The unused constellations increase the boss damage done; breaking each makes the boss take 20% more damage and raises Candescent Stardust pressure.
- [PTR build 71269 JournalEncounterCreature](https://wago.tools/db2/JournalEncounterCreature/csv?build=12.2.0.71269): live attempt uses native boss display 147714, Gemellus 130546 and Minoris 130542 when available. Platform, icons, projected geometry and training markers are original, not assets extracted from the game.

The kill footage around [14:17](https://www.youtube.com/watch?v=g4Saib08100&t=857s) shows violet Titan-metal decking, a raised bright segmented ring and dark blue Null Zones. The texture and effects recreate those visual cues without shipping extracted Blizzard textures. The exact room meshes remain approximations.

## Mechanics practiced

- Spread (Cosmic Invaders) means only small stars. One marked stack plus isolated players creates Leader of the Swarm; two separated stacks with nobody left solo creates Two From One. PTR reports consistently support solo versus groups of four or more, but two- and three-player behavior was not verified. The drill treats those intermediate clusters as invalid so players practice robust formations, not an asserted exact live threshold.
- Cosmic Invaders empowers Astral Cinders with the healer's Wrack absorb when dispelled. Leader of the Swarm strengthens Gravity Pulse: move inward and don't stand by the drop. Two From One empowers Cosmic Rip, placing extra two-minute Null Zones. Rip warnings follow assigned players; keep them out of the center. Blue Psychic Sear circles follow marked players and pulse for six seconds. Spread away from teammates when marked; they leave no pool.
- Tank NPCs trade Galactic Blast. Shots prioritize adds in range. Mercurial copies share their remaining health after a kick. Group them near Prime for cleave. Minoris can also be cleaved together in reach, but interrupting one does not split it. A missed Silent Oblivion temporarily prevents your simulated shots.
- Move before an empowered Gravity Pulse. The coach gives three seconds of extra warning. With two sources, look for the gap between them. Once both major adds are dead after the third formation, focus Prime during the 60% damage bonus.
- For a repeated or invalid formation the raid starts taking escalating damage rather than being frozen or killed instantly. The learning stop explains why and lets you rewind to before your positioning error.
- Coordinates, NPC art/roles, cast adaptations, group sizes, recovery and damage tuning are rehearsal approximations. No live PTR validation is claimed.

`lua tests/gemellus_fight_test.lua` in `work` verifies 50 automated movement-based pulls with all six layouts, successful complete kills and intentional failures. The integration suite exercises the rendered room, plans, casts, interrupts and learning modal with mocked WoW APIs.
