# 15 — Image prompt pack (Nano Banana, Gemini app)

Use one chat for the whole set so the style stays consistent. Attach 2–3 reference photos from
`06 Projects/Ladder Images` first, then paste the STYLE block once, then one SHOT line per image.
Save each result as `<asset_name>.png` into `~/Fitness App/assets/` (Claude picks them up from there).

## STYLE (paste once)

Photorealistic gym photography for a premium strength-training app. Pure black background (#000000),
hard single side light, high contrast, desaturated skin, subtle lime (#CCFF00) rim light only.
Athlete faces turned away or cropped out; no logos, no text, no watermarks, no mirrors.
Matte black equipment, chalk dust allowed. Lots of negative space on the left for overlaid text.
Output 3:4 portrait, 1536×2048, no borders.

## Workout heroes (3:4)

| asset_name         | SHOT                                                                                     |
| ------------------ | ---------------------------------------------------------------------------------------- |
| hero_upper_a       | Athlete mid-rep on a flat barbell bench press, view from behind the head, bar over chest |
| hero_lower_a       | Athlete at the bottom of a back squat in a rack, side view, bar on upper back            |
| hero_upper_b       | Athlete pressing a barbell overhead, standing, low angle from the side                   |
| hero_lower_b       | Athlete at the lockout of a conventional deadlift, side view, chalked hands              |
| hero_library_today | Empty dark gym with a loaded barbell on the floor, lime rim light on the plates          |

## Exercise thumbnails (1:1, 1024×1024, same STYLE, equipment centred, crop to torso/limbs)

bench_bb barbell bench press · bench_db dumbbell bench press · incline_db incline dumbbell press ·
chest_press_m seated chest press machine · pushup push-up on the floor · ohp_bb standing barbell overhead press ·
ohp_db seated dumbbell shoulder press · row_bb bent-over barbell row · row_cable seated cable row ·
row_db one-arm dumbbell row on a bench · pulldown lat pulldown · pullup pull-up at the top ·
squat_bb barbell back squat · goblet_db goblet squat · leg_press leg press machine ·
deadlift_bb conventional deadlift · rdl_bb barbell Romanian deadlift · rdl_db dumbbell Romanian deadlift ·
split_squat_db dumbbell split squat · curl_db dumbbell curl · curl_cable cable curl ·
pushdown cable triceps pushdown · lateral_db dumbbell lateral raise · lateral_cable cable lateral raise ·
calf_m standing calf raise machine

Name each file by the id before its description (e.g. `bench_bb.png`).

## Brand drafts (later, B1/B2)

Logo: "Minimal monogram M for MONOLITH, a single monolithic slab shape, lime #CCFF00 on black, flat, no gradients, 0px corners, geometric, works at 29 px." — make 6 variants.
App icon: "iOS app icon, black background, lime monolith slab monogram centred, flat, no text." — 1024×1024.

## Activity photos (D-54, 3:4, 1536×2048, same STYLE)

One photo per activity family, reused by every workout of that kind (Library, history, summaries).

| asset_name     | SHOT                                                                                   |
| -------------- | -------------------------------------------------------------------------------------- |
| act_lift_upper | Athlete mid-rep on an incline dumbbell press, view from behind the shoulder           |
| act_lift_lower | Athlete in a deep barbell back squat in a rack, low side view                          |
| act_boxing     | Athlete in gloves throwing a hook at a heavy bag, bag swinging, side view             |
| act_hiit       | Athlete mid-burpee jump, airborne, motion blur on the feet                             |
| act_hyrox      | Athlete pushing a loaded sled across turf, low front-side angle                        |
| act_run        | Runner mid-stride on a dark track, side view, both feet off the ground                 |
| act_cycle      | Athlete on an indoor bike, out of the saddle, side view                                |
| act_row        | Athlete on a rowing ergometer at the finish of the stroke, side view, handle at chest  |
| act_swim       | Swimmer mid freestyle stroke in a dark pool, arm out of the water, overhead angle      |
| act_pilates    | Athlete on a mat holding a side plank with a straight body line, side view             |
| act_bodyweight | Athlete at the top of a pull-up on a bar, chin over the bar, from behind               |
| act_kettlebell | Athlete at the top of a kettlebell swing, bell at chest height, side view              |
