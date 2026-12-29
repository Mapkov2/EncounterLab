# Xal’atath Heroic: Dungeon Journal rehearsal

Choose **Worldcore → Journal guide → Practice this boss**, or type `/el xalatath` to open practice directly. The German path is **Worldcore → Journal-Guide → Diesen Boss üben**. Use **/el lab** for melee or ranged DPS. Play the full encounter or start from Horizon’s Gates, Twilight Execution or Empress. Press **F** to deal damage. Use **Personal** for heavy overlaps. When a mistake triggers, the coaching card pauses and explains that mechanic. Retry from just before it, or continue if the raid has survived.

## Learn one decision at a time

These four practice entries use the same mechanics as a full pull. Each starts shortly before its first assignment and continues into the rest of the fight.

| Start | First decision | Feedback |
|---|---|---|
| Psychic Torment | Find your Nightmare, face it and move within six yards in melee. Press F to attack. | The marker asks you to turn or move closer. Green means your angle and range are correct. Nightmare health replaces the boss bar until you escape. |
| Galaxy’s Cloak | Spread 8 yards before impact. Then bring Sun to Sun or Star to Star within 16 seconds. | Red rings warn of overlap. Follow the line to your matching partner. The floating objects must touch. |
| Devour | Get inside the gold crescent, then click Deliverance and click the group of marching adds. | The ground preview shows the strike area. An empty strike spends the charge. |
| Maw of Infinity | Take a blue fragment before it enters the dark edge. Avoid crossing the edge and watch your stacks. | Missed fragments increase the radius and add a damage shield. This entry assumes one completed crescent and a spent charge. |

### Journal rules and training choices

The [12.2 PTR Journal ability list](https://www.wowhead.com/ptr-2/news/patch-12-2-dungeon-journal-for-the-worldcore-raid-and-the-gearhold-lair-384106#xalatath-2909-details-abilities) was checked on 14 December 2026. The eight-yard spread, 16-second orbit duration, 20-second Torment limit, 30-second hammer window, 20-second Maw, and 0.5-second fragment damage interval come from that entry. Pulverized ticks every two seconds for 16 seconds and increases subsequent Plummet damage by 500%. It can remain active as the Eyes open. The hammer includes accepted partner damage in co-op.

The twelve-player formation, six pairs, equal gate groups, suggested meeting points, turning tolerance, five-second fragment debuff duration, health tuning and drill entry offsets are simulation choices. The two Eye groups share one health pool. The solo lab models melee and ranged decisions. NPCs handle tank swaps and healing. The [comparison notes](fidelity-archaedas-xalatath.md) cover the alternating tanks, repeated Heavenfall hits, Break Free and Twilight Execution.

Blizzard [excluded the last boss from the December PTR testing schedule](https://us.forums.blizzard.com/en/wow/t/midnight-eclipse-raid-testing-schedule/2434846/1). There is no verified Heroic pull for this build to reproduce. The [12.2 Dungeon Journal export](https://www.wowhead.com/news/patch-12-2-dungeon-journal-for-the-worldcore-raid-and-the-gearhold-lair-384106) is the source for phase names and known rules. The arena layout, cast pacing, movement and targeting assignments are provisional training interpretations. The encounter says Journal Preview (Journal-Vorschau in German) in both the selector and HUD. The native Xal’atath display ID 147740 is in the build 71269 journal creature table (encounter 2909); it also serves as a fallback for the Empress. The rehearsal uses the [datamined boss and Worldsoul art](https://www.wowhead.com/news/spoilers-models-and-animations-datamined-for-midnights-final-boss-384078) from build 71269 (boss file 8649657; Worldsoul files 8200413–8200416). Using the boss file at Ascension and changing the Worldsoul on Devour are visual interpretations, not confirmed in-game placements or timing. NPC recollections use placeholder native models. No original encounter audio has been asserted. The client-owned actor API is already used by the trainer; see Blizzard_SharedXML/ScriptedAnimations/ScriptAnimatedModelSceneActor.lua in Gethe/wow-ui-source revision 440c243e015489ff216f2f57a92530ee10643c2d.

The practice timeline finishes live telegraphs before transitioning. The two Eye groups split before entry, and the Recollections clear is followed by a brief cue to prepare for the Twilight burn. Devour has a visible energy warning; the card prioritizes the immediate action and flags a second active mechanic if it matters. Transition lengths, assignments, and cast overlaps are trainer tuning, not measured PTR timestamps.

Visual preview: the Devour floor tint shares its safe arc with the trainer's actual collision. During Twilight Execution Alleria and Turalyon channel into Arator. The client can load native Psychic Torment, Barrage, Devour and Heavenfall M2 effects from build 71269 (file IDs 8465774, 8559838, 8559839 and 8547013); their placement and timing are rehearsal interpretations. Projected ground cues remain available if a client cannot load an effect.

## Four playable sections

- **Harbinger.** Keep linked dissenting players apart. Separate Plummet impacts and don't take a second hit while Pulverized is active. Dodge the Swarm lanes, the lingering Scars, and the dangerous Entrap cones. During Psychic Torment, turn toward and defeat your Nightmare within 20 seconds. The trainer's colored cone tells and facing condition are not confirmed live rules.
- **Descent.** Take the highlighted Eye into your assigned section. Both groups' Dark Recollections share health: shoot to help your group finish before Dilation overwhelms it. Spacetime Dilation ticks every second and adds 10% haste per stack, reducing the shot cooldown as damage pressure ramps up. The encounter layout, gate assignment and exact deadline remain practice-only.
- **Twilight Execution.** Shoot for the full thirty-second window. The hammer deals the damage accumulated during that window again. The minimum burn requirement is a training threshold.
- **Empress.** Move into the luminous crescent to survive Devour and earn Emboldened and Deliverance. Every Devour adds a stack of Might of the Worldsoul to Xal’atath, increasing raid pressure. Click Deliverance and click a world position to strike the marching adds. Intercept incoming stellar fragments outside the Maw's rim, avoiding excessive stacks. Leave Fracture lanes and give the Heavenfall tank distance for the six-second channel, not only the impact. The beam pulses every 0.3 seconds; raid damage falls with distance. On Heroic, match Sun with Sun or Star with Star before they go Supernova; do not mix the two.

The final success windows and DPS numbers are deliberately tuned to expose repeated crescents, stars and Maw mechanics. Simulation tests and mocked rendering checks are not live WoW verification.

