"""One-off seed for packages/exercises/src/library.json (D-61 phase 1). After this, edit the JSON directly.

Fields per exercise:
  id, name, pattern, equipment, since (catalogue version that added it), mechanics (compound|isolation),
  level (beginner|intermediate|advanced), unilateral, fatigue (1 low .. 3 high, systemic cost),
  primary / secondary muscles, avoidWith (limitation tags), cue {setup, cues[3], mistake}.
"""
import json
import sys

legacy = json.load(open(sys.argv[1]))
CUES = legacy["cues"]

PATTERNS = [
    ("horizontalPush", "HORIZONTAL PRESS"), ("verticalPush", "VERTICAL PRESS"),
    ("horizontalPull", "HORIZONTAL PULL"), ("verticalPull", "VERTICAL PULL"),
    ("squat", "SQUAT"), ("hinge", "HINGE"), ("lunge", "SINGLE LEG"),
    ("elbowFlexion", "ELBOW FLEXION"), ("elbowExtension", "ELBOW EXTENSION"),
    ("lateralRaise", "LATERAL RAISE"), ("calf", "CALF"),
    ("hipThrust", "HIP THRUST"), ("kneeFlexion", "HAMSTRING CURL"), ("kneeExtension", "LEG EXTENSION"),
    ("chestFly", "CHEST FLY"), ("rearDelt", "REAR DELT"), ("core", "CORE"),
]

# Legacy 25: same ids, names, patterns, equipment and order (template swaps pick the first alternative).
META = {
    "bench_bb": ("compound", "intermediate", False, 3, ["chest"], ["triceps", "front delts"], ["shoulder"]),
    "bench_db": ("compound", "beginner", False, 2, ["chest"], ["triceps", "front delts"], ["shoulder"]),
    "incline_db": ("compound", "beginner", False, 2, ["upper chest"], ["front delts", "triceps"], ["shoulder"]),
    "chest_press_m": ("compound", "beginner", False, 1, ["chest"], ["triceps"], []),
    "pushup": ("compound", "beginner", False, 1, ["chest"], ["triceps", "core"], ["wrist"]),
    "ohp_bb": ("compound", "intermediate", False, 3, ["shoulders"], ["triceps", "upper back"], ["shoulder", "lowerBack"]),
    "ohp_db": ("compound", "beginner", False, 2, ["shoulders"], ["triceps"], ["shoulder"]),
    "row_bb": ("compound", "intermediate", False, 3, ["lats", "upper back"], ["biceps", "rear delts"], ["lowerBack"]),
    "row_cable": ("compound", "beginner", False, 1, ["upper back", "lats"], ["biceps"], []),
    "row_db": ("compound", "beginner", True, 2, ["lats", "upper back"], ["biceps"], []),
    "pulldown": ("compound", "beginner", False, 1, ["lats"], ["biceps", "upper back"], []),
    "pullup": ("compound", "intermediate", False, 2, ["lats"], ["biceps", "upper back"], ["shoulder", "elbow"]),
    "squat_bb": ("compound", "intermediate", False, 3, ["quads", "glutes"], ["adductors", "core"], ["knee", "lowerBack"]),
    "goblet_db": ("compound", "beginner", False, 2, ["quads", "glutes"], ["core"], ["knee"]),
    "leg_press": ("compound", "beginner", False, 2, ["quads", "glutes"], ["adductors"], ["knee"]),
    "deadlift_bb": ("compound", "intermediate", False, 3, ["glutes", "hamstrings", "lower back"], ["upper back", "forearms"], ["lowerBack"]),
    "rdl_bb": ("compound", "intermediate", False, 3, ["hamstrings", "glutes"], ["lower back"], ["lowerBack"]),
    "rdl_db": ("compound", "beginner", False, 2, ["hamstrings", "glutes"], ["lower back"], ["lowerBack"]),
    "split_squat_db": ("compound", "beginner", True, 2, ["quads", "glutes"], ["adductors"], ["knee"]),
    "curl_db": ("isolation", "beginner", False, 1, ["biceps"], ["forearms"], ["elbow"]),
    "curl_cable": ("isolation", "beginner", False, 1, ["biceps"], ["forearms"], ["elbow"]),
    "pushdown": ("isolation", "beginner", False, 1, ["triceps"], [], ["elbow"]),
    "lateral_db": ("isolation", "beginner", False, 1, ["side delts"], [], ["shoulder"]),
    "lateral_cable": ("isolation", "beginner", True, 1, ["side delts"], [], ["shoulder"]),
    "calf_m": ("isolation", "beginner", False, 1, ["calves"], [], []),
}


def cue(setup, cues, mistake):
    return {"setup": setup, "cues": cues, "mistake": mistake}


# New in catalogue version 2.
NEW = [
    # horizontal press
    ("incline_bb", "Incline Barbell Bench Press", "horizontalPush", "barbell", "compound", "intermediate", False, 3, ["upper chest"], ["front delts", "triceps"], ["shoulder"],
     cue("Bench at 30°, eyes under the bar, shoulder blades pinned.", ["Lower to the upper chest", "Elbows about 45° from the torso", "Press up and slightly back"], "Setting the bench so steep it turns into a shoulder press.")),
    ("close_grip_bench_bb", "Close-Grip Bench Press", "horizontalPush", "barbell", "compound", "intermediate", False, 2, ["triceps", "chest"], ["front delts"], ["wrist", "elbow"],
     cue("Grip about shoulder width, feet planted, shoulder blades back.", ["Elbows tucked close to the body", "Touch the lower chest", "Lock out with the triceps"], "Gripping so narrow the wrists bend back.")),
    ("chest_dip", "Chest Dip", "horizontalPush", "bodyweight", "compound", "intermediate", False, 2, ["chest", "triceps"], ["front delts"], ["shoulder"],
     cue("Support yourself on the bars, arms locked, slight forward lean.", ["Lower until shoulders are just below elbows", "Keep the chest forward", "Press back to lockout"], "Dropping too deep and straining the front of the shoulder.")),
    ("incline_press_m", "Machine Incline Press", "horizontalPush", "machine", "compound", "beginner", False, 1, ["upper chest"], ["front delts", "triceps"], [],
     cue("Seat so the handles line up with the upper chest.", ["Back and head on the pad", "Press to near lockout", "Control the return"], "Letting the shoulders roll forward off the pad.")),
    # vertical press
    ("arnold_db", "Arnold Press", "verticalPush", "dumbbell", "compound", "intermediate", False, 2, ["shoulders"], ["triceps"], ["shoulder"],
     cue("Seated, dumbbells at chin height, palms facing you.", ["Rotate palms forward as you press", "Finish with arms overhead", "Reverse the turn on the way down"], "Rushing the rotation and losing control at the top.")),
    ("landmine_press", "Landmine Press", "verticalPush", "barbell", "compound", "beginner", True, 1, ["shoulders", "upper chest"], ["triceps", "core"], [],
     cue("Bar end in one hand at the shoulder, staggered stance.", ["Press up and forward along the arc", "Ribs down, glutes tight", "Lower back to the shoulder"], "Arching back to push the bar further.")),
    ("shoulder_press_m", "Machine Shoulder Press", "verticalPush", "machine", "compound", "beginner", False, 1, ["shoulders"], ["triceps"], [],
     cue("Seat so the handles start at shoulder height.", ["Back flat on the pad", "Press to near lockout", "Lower under control"], "Lifting the hips off the seat to finish reps.")),
    ("pike_pushup", "Pike Push-Up", "verticalPush", "bodyweight", "compound", "intermediate", False, 1, ["shoulders"], ["triceps"], ["wrist", "shoulder"],
     cue("Hips high in an upside-down V, hands shoulder width.", ["Lower the head between the hands", "Elbows track back, not out", "Push the floor away"], "Letting the hips drop into a normal push-up.")),
    ("push_press_bb", "Push Press", "verticalPush", "barbell", "compound", "advanced", False, 3, ["shoulders"], ["triceps", "quads"], ["shoulder", "lowerBack"],
     cue("Bar on the front delts, feet hip width.", ["Short, quick knee dip", "Drive up through the legs", "Press to lockout, head through"], "Dipping too deep so it turns into a squat.")),
    # horizontal pull
    ("chest_supported_row_db", "Chest-Supported Dumbbell Row", "horizontalPull", "dumbbell", "compound", "beginner", False, 1, ["upper back", "lats"], ["rear delts", "biceps"], [],
     cue("Chest on an incline bench, dumbbells hanging.", ["Pull elbows back past the torso", "Squeeze shoulder blades together", "Full stretch at the bottom"], "Lifting the chest off the pad to heave the weight.")),
    ("tbar_row", "T-Bar Row", "horizontalPull", "barbell", "compound", "intermediate", False, 3, ["upper back", "lats"], ["biceps", "rear delts"], ["lowerBack"],
     cue("Straddle the bar, hinge to about 45°, flat back.", ["Pull the handle to the chest", "Elbows close to the body", "Lower until arms are straight"], "Standing up taller on each rep to cheat it up.")),
    ("row_m", "Machine Row", "horizontalPull", "machine", "compound", "beginner", False, 1, ["upper back", "lats"], ["biceps"], [],
     cue("Chest against the pad, arms reaching forward.", ["Drive the elbows back", "Squeeze for a beat", "Let the shoulders reach forward"], "Leaning back off the pad.")),
    ("inverted_row", "Inverted Row", "horizontalPull", "bodyweight", "compound", "beginner", False, 1, ["upper back", "lats"], ["biceps", "core"], [],
     cue("Hang under a bar or rings, body in a straight line, heels down.", ["Pull the chest to the bar", "Keep hips up", "Lower to straight arms"], "Hips sagging so the chest never reaches the bar.")),
    ("pendlay_row", "Pendlay Row", "horizontalPull", "barbell", "compound", "advanced", False, 3, ["upper back", "lats"], ["biceps", "lower back"], ["lowerBack"],
     cue("Torso near parallel, bar resting on the floor.", ["Pull explosively to the lower chest", "Back stays flat", "Return the bar to the floor each rep"], "Torso rising with every rep.")),
    # vertical pull
    ("chinup", "Chin-Up", "verticalPull", "bodyweight", "compound", "intermediate", False, 2, ["lats", "biceps"], ["upper back"], ["elbow"],
     cue("Hang with palms facing you, shoulder width.", ["Pull the chest toward the bar", "Chin over the bar", "Lower to a full hang"], "Kicking the legs to get over the bar.")),
    ("pulldown_close", "Close-Grip Lat Pulldown", "verticalPull", "cable", "compound", "beginner", False, 1, ["lats"], ["biceps", "upper back"], [],
     cue("V-handle, thighs locked under the pad, chest tall.", ["Pull the handle to the upper chest", "Elbows drive down and back", "Full stretch at the top"], "Leaning way back and rowing it down.")),
    ("pulldown_single", "Single-Arm Lat Pulldown", "verticalPull", "cable", "compound", "beginner", True, 1, ["lats"], ["biceps"], [],
     cue("Kneel or sit side-on, one handle overhead.", ["Pull the elbow down to the hip", "Keep the torso still", "Let the lat stretch at the top"], "Twisting the torso to finish the rep.")),
    ("assisted_pullup_m", "Assisted Pull-Up", "verticalPull", "machine", "compound", "beginner", False, 1, ["lats"], ["biceps", "upper back"], [],
     cue("Knees on the pad, grip just outside shoulders.", ["Pull elbows to your sides", "Chin over the bar", "Lower to straight arms"], "Choosing so much assistance the reps get no effort.")),
    ("straight_arm_pulldown", "Straight-Arm Pulldown", "verticalPull", "cable", "isolation", "beginner", False, 1, ["lats"], ["triceps", "core"], [],
     cue("High pulley, slight hinge, arms nearly straight.", ["Sweep the bar down to the thighs", "Elbows stay soft and fixed", "Slow return overhead"], "Bending the elbows so it becomes a pushdown.")),
    # squat
    ("front_squat_bb", "Front Squat", "squat", "barbell", "compound", "advanced", False, 3, ["quads"], ["glutes", "core", "upper back"], ["knee", "wrist"],
     cue("Bar on the front delts, elbows high, feet shoulder width.", ["Keep the elbows up", "Sit straight down between the hips", "Drive up with a tall chest"], "Elbows dropping so the bar rolls forward.")),
    ("hack_squat_m", "Hack Squat", "squat", "machine", "compound", "beginner", False, 2, ["quads"], ["glutes"], ["knee"],
     cue("Back flat on the pad, feet mid-platform, shoulder width.", ["Lower until thighs pass parallel", "Knees track over toes", "Push through the whole foot"], "Heels lifting or the lower back peeling off the pad.")),
    ("bodyweight_squat", "Bodyweight Squat", "squat", "bodyweight", "compound", "beginner", False, 1, ["quads", "glutes"], ["core"], ["knee"],
     cue("Feet shoulder width, toes slightly out, arms forward.", ["Sit down between the hips", "Knees follow the toes", "Stand tall and squeeze"], "Heels lifting or the knees caving in.")),
    # single leg
    ("bulgarian_db", "Bulgarian Split Squat", "lunge", "dumbbell", "compound", "intermediate", True, 2, ["quads", "glutes"], ["adductors"], ["knee"],
     cue("Rear foot on a bench, front foot far enough forward to sit straight down.", ["Lower the back knee toward the floor", "Front knee tracks over the toes", "Drive up through the front heel"], "Standing too close so the front heel lifts.")),
    ("walking_lunge_db", "Walking Lunge", "lunge", "dumbbell", "compound", "beginner", True, 2, ["quads", "glutes"], ["hamstrings"], ["knee"],
     cue("Dumbbells at your sides, tall posture.", ["Long step, both knees to 90°", "Back knee just above the floor", "Push through the front foot into the next step"], "Short steps that pile the load onto the front knee.")),
    ("reverse_lunge_bw", "Reverse Lunge", "lunge", "bodyweight", "compound", "beginner", True, 1, ["quads", "glutes"], ["hamstrings"], ["knee"],
     cue("Stand tall, hands on hips or together.", ["Step back into a lunge", "Back knee toward the floor", "Drive through the front foot to stand"], "Leaning the torso far forward.")),
    ("stepup_db", "Dumbbell Step-Up", "lunge", "dumbbell", "compound", "beginner", True, 2, ["quads", "glutes"], [], ["knee"],
     cue("Box at about knee height, whole foot on the box.", ["Drive through the top foot", "Stand fully tall on the box", "Step down under control"], "Pushing off the bottom foot to cheat up.")),
    # hinge
    ("trap_bar_deadlift", "Trap-Bar Deadlift", "hinge", "barbell", "compound", "beginner", False, 3, ["glutes", "quads", "hamstrings"], ["upper back", "forearms"], ["lowerBack"],
     cue("Stand in the middle of the bar, grip the handles, hips back.", ["Chest up, back flat", "Push the floor away", "Stand tall, then lower the same way"], "Rounding the back to reach the handles.")),
    ("good_morning_bb", "Good Morning", "hinge", "barbell", "compound", "advanced", False, 2, ["hamstrings", "glutes"], ["lower back"], ["lowerBack"],
     cue("Bar on the upper back, soft knees, feet hip width.", ["Push the hips straight back", "Keep the back flat", "Stop when hamstrings are stretched"], "Rounding the lower back to go deeper.")),
    ("sl_rdl_db", "Single-Leg Romanian Deadlift", "hinge", "dumbbell", "compound", "intermediate", True, 1, ["hamstrings", "glutes"], ["core"], [],
     cue("Dumbbell in the opposite hand to the standing leg.", ["Hinge while the back leg reaches behind", "Hips stay square to the floor", "Stand by squeezing the glute"], "Opening the hip so the torso twists.")),
    ("sl_rdl_bw", "Bodyweight Single-Leg RDL", "hinge", "bodyweight", "compound", "beginner", True, 1, ["hamstrings", "glutes"], ["core"], [],
     cue("Stand on one leg, soft knee, arms reaching forward.", ["Hinge as the back leg reaches behind", "Keep the back flat", "Squeeze the glute to stand"], "Bending the standing knee into a squat.")),
    ("back_extension", "Back Extension", "hinge", "machine", "isolation", "beginner", False, 1, ["lower back", "glutes"], ["hamstrings"], [],
     cue("Hips on the pad edge, ankles locked, arms crossed.", ["Hinge down with a flat back", "Rise until body is straight", "Squeeze the glutes at the top"], "Swinging up and over-arching at the top.")),
    ("cable_pullthrough", "Cable Pull-Through", "hinge", "cable", "compound", "beginner", False, 1, ["glutes", "hamstrings"], [], [],
     cue("Face away from a low pulley, rope between the legs.", ["Push the hips back", "Snap the hips forward to stand", "Squeeze the glutes at lockout"], "Squatting down instead of hinging.")),
    # hip thrust
    ("hip_thrust_bb", "Barbell Hip Thrust", "hipThrust", "barbell", "compound", "beginner", False, 2, ["glutes"], ["hamstrings"], [],
     cue("Upper back on a bench, bar padded over the hips, feet flat.", ["Drive through the heels", "Hips up until the body is flat", "Chin tucked, ribs down"], "Arching the lower back instead of extending the hips.")),
    ("glute_bridge_bw", "Glute Bridge", "hipThrust", "bodyweight", "isolation", "beginner", False, 1, ["glutes"], ["hamstrings"], [],
     cue("Lie on your back, knees bent, feet flat near the hips.", ["Press through the heels", "Lift hips to a straight line", "Pause and squeeze at the top"], "Pushing through the toes and feeling it in the lower back.")),
    ("hip_thrust_m", "Machine Hip Thrust", "hipThrust", "machine", "compound", "beginner", False, 1, ["glutes"], ["hamstrings"], [],
     cue("Pad across the hips, upper back on the support.", ["Drive the hips up", "Pause at full extension", "Lower under control"], "Overarching the back at the top.")),
    # hamstring curl
    ("leg_curl_lying_m", "Lying Leg Curl", "kneeFlexion", "machine", "isolation", "beginner", False, 1, ["hamstrings"], ["calves"], [],
     cue("Knees just off the bench edge, pad above the heels.", ["Hips pressed into the bench", "Curl the heels toward the glutes", "Lower slowly"], "Hips lifting off the bench.")),
    ("leg_curl_seated_m", "Seated Leg Curl", "kneeFlexion", "machine", "isolation", "beginner", False, 1, ["hamstrings"], [], [],
     cue("Knees lined up with the pivot, thigh pad snug.", ["Curl the heels under", "Pause at full bend", "Control the return"], "Letting the weight stack slam at the top.")),
    ("nordic_curl", "Nordic Hamstring Curl", "kneeFlexion", "bodyweight", "isolation", "advanced", False, 2, ["hamstrings"], [], ["knee"],
     cue("Kneel with the ankles anchored, body straight.", ["Lower forward as slowly as you can", "Keep the hips extended", "Catch yourself, push back up"], "Bending at the hips to shorten the lever.")),
    # leg extension
    ("leg_extension_m", "Leg Extension", "kneeExtension", "machine", "isolation", "beginner", False, 1, ["quads"], [], ["knee"],
     cue("Knees lined up with the pivot, pad above the ankles.", ["Extend to full lockout", "Squeeze the quads", "Lower over 2–3 seconds"], "Kicking the weight up with momentum.")),
    # chest fly
    ("fly_db", "Dumbbell Fly", "chestFly", "dumbbell", "isolation", "beginner", False, 1, ["chest"], ["front delts"], ["shoulder"],
     cue("Lie on a flat bench, dumbbells over the chest, slight elbow bend.", ["Open wide in an arc", "Stop at a comfortable stretch", "Hug the weights back up"], "Bending the elbows so it turns into a press.")),
    ("fly_cable", "Cable Fly", "chestFly", "cable", "isolation", "beginner", False, 1, ["chest"], ["front delts"], [],
     cue("Pulleys at shoulder height, staggered stance, slight lean.", ["Sweep the hands together", "Elbows stay softly bent", "Slow return to a stretch"], "Shrugging the shoulders up during the fly.")),
    ("pec_deck_m", "Pec Deck", "chestFly", "machine", "isolation", "beginner", False, 1, ["chest"], [], [],
     cue("Seat so the handles are at chest height.", ["Bring the handles together", "Squeeze for a beat", "Open under control"], "Letting the weight pull the arms too far back.")),
    # lateral raise
    ("lateral_m", "Machine Lateral Raise", "lateralRaise", "machine", "isolation", "beginner", False, 1, ["side delts"], [], [],
     cue("Pivot lined up with the shoulders, pads on the outer arms.", ["Lead with the elbows", "Raise to shoulder height", "Lower slowly"], "Shrugging the traps to lift the pads.")),
    # rear delt
    ("rear_delt_fly_db", "Rear Delt Fly", "rearDelt", "dumbbell", "isolation", "beginner", False, 1, ["rear delts"], ["upper back"], [],
     cue("Hinge forward with a flat back, dumbbells hanging.", ["Raise out to the sides", "Lead with the elbows", "Lower with control"], "Swinging the torso up to move the weight.")),
    ("face_pull", "Face Pull", "rearDelt", "cable", "isolation", "beginner", False, 1, ["rear delts", "upper back"], ["rotator cuff"], [],
     cue("Rope at face height, thumbs toward you.", ["Pull the rope toward the eyes", "Elbows high and wide", "Rotate the hands back at the end"], "Pulling to the chest so it becomes a row.")),
    ("reverse_pec_deck_m", "Reverse Pec Deck", "rearDelt", "machine", "isolation", "beginner", False, 1, ["rear delts"], ["upper back"], [],
     cue("Face the pad, handles at shoulder height.", ["Sweep the arms back", "Keep a slight elbow bend", "Return slowly"], "Pinching the shoulder blades instead of moving the arms.")),
    # elbow flexion
    ("curl_bb", "Barbell Curl", "elbowFlexion", "barbell", "isolation", "beginner", False, 1, ["biceps"], ["forearms"], ["elbow", "wrist"],
     cue("Stand tall, shoulder-width grip, elbows at your sides.", ["Curl without moving the elbows", "Squeeze at the top", "Lower all the way"], "Swinging the hips to start each rep.")),
    ("hammer_db", "Hammer Curl", "elbowFlexion", "dumbbell", "isolation", "beginner", False, 1, ["biceps", "forearms"], [], [],
     cue("Dumbbells at your sides, palms facing in.", ["Curl with thumbs up", "Elbows stay pinned", "Lower under control"], "Letting the elbows drift forward.")),
    ("incline_curl_db", "Incline Dumbbell Curl", "elbowFlexion", "dumbbell", "isolation", "intermediate", False, 1, ["biceps"], [], ["shoulder", "elbow"],
     cue("Bench at 45°, arms hanging straight down.", ["Curl without moving the upper arm", "Turn the palms up", "Full stretch at the bottom"], "Lifting the shoulders off the bench.")),
    ("preacher_curl_m", "Machine Preacher Curl", "elbowFlexion", "machine", "isolation", "beginner", False, 1, ["biceps"], [], ["elbow"],
     cue("Armpits snug to the pad, arms flat.", ["Curl to full bend", "Pause and squeeze", "Lower to nearly straight"], "Letting the weight drop fast at the bottom.")),
    # elbow extension
    ("skullcrusher_bb", "EZ-Bar Skull Crusher", "elbowExtension", "barbell", "isolation", "intermediate", False, 1, ["triceps"], [], ["elbow"],
     cue("Lie on a bench, bar above the forehead, arms angled slightly back.", ["Bend only at the elbows", "Lower toward the forehead", "Extend to lockout"], "Elbows flaring wide.")),
    ("overhead_ext_db", "Overhead Dumbbell Extension", "elbowExtension", "dumbbell", "isolation", "beginner", False, 1, ["triceps"], [], ["elbow", "shoulder"],
     cue("Hold one dumbbell overhead with both hands, ribs down.", ["Lower behind the head", "Elbows point forward", "Extend to lockout"], "Arching the lower back as the weight goes down.")),
    ("overhead_ext_cable", "Overhead Cable Extension", "elbowExtension", "cable", "isolation", "beginner", False, 1, ["triceps"], [], ["elbow"],
     cue("Face away from a low or mid pulley, rope behind the head.", ["Extend forward and up", "Upper arms stay still", "Slow return to a stretch"], "Moving the shoulders instead of the elbows.")),
    ("diamond_pushup", "Diamond Push-Up", "elbowExtension", "bodyweight", "compound", "intermediate", False, 1, ["triceps"], ["chest"], ["wrist", "elbow"],
     cue("Hands close together under the chest, body straight.", ["Elbows track back", "Chest to the hands", "Press to full lockout"], "Hips sagging toward the floor.")),
    # calf
    ("calf_db", "Standing Calf Raise", "calf", "dumbbell", "isolation", "beginner", True, 1, ["calves"], [], [],
     cue("Ball of the foot on a step, dumbbell in one hand, other hand on support.", ["Drop to a full stretch", "Rise as high as possible", "Pause at the top"], "Bouncing through short reps.")),
    ("calf_seated_m", "Seated Calf Raise", "calf", "machine", "isolation", "beginner", False, 1, ["calves"], [], [],
     cue("Pad on the lower thighs, balls of the feet on the plate.", ["Full stretch at the bottom", "Press up as high as possible", "Pause, then lower slowly"], "Using tiny half reps.")),
    # core
    ("plank", "Plank", "core", "bodyweight", "isolation", "beginner", False, 1, ["core"], ["shoulders"], [],
     cue("Forearms under shoulders, body in one straight line.", ["Squeeze glutes and abs", "Ribs down, neck long", "Breathe steadily"], "Hips sagging or piking up.")),
    ("dead_bug", "Dead Bug", "core", "bodyweight", "isolation", "beginner", False, 1, ["core"], [], [],
     cue("On your back, arms up, knees bent at 90° over the hips.", ["Press the lower back into the floor", "Extend opposite arm and leg slowly", "Return and switch sides"], "Lower back lifting off the floor.")),
    ("hanging_leg_raise", "Hanging Leg Raise", "core", "bodyweight", "isolation", "intermediate", False, 1, ["core", "hip flexors"], ["forearms"], ["shoulder"],
     cue("Hang from a bar, shoulders engaged, legs together.", ["Curl the pelvis up", "Raise the legs without swinging", "Lower slowly"], "Swinging the legs with momentum.")),
    ("cable_crunch", "Cable Crunch", "core", "cable", "isolation", "beginner", False, 1, ["core"], [], [],
     cue("Kneel facing a high pulley, rope beside the head.", ["Curl the ribs toward the hips", "Hips stay still", "Slow return to a stretch"], "Sitting back on the heels to pull with the hips.")),
    ("ab_wheel", "Ab Wheel Rollout", "core", "bodyweight", "isolation", "advanced", False, 1, ["core"], ["lats", "shoulders"], ["lowerBack"],
     cue("Kneel with the wheel under the shoulders.", ["Brace hard, roll forward slowly", "Stop before the back arches", "Pull back with the abs"], "Lower back sagging at the far point.")),
    ("pallof_press", "Pallof Press", "core", "cable", "isolation", "beginner", False, 1, ["core"], ["obliques"], [],
     cue("Stand side-on to a chest-height pulley, handle at the chest.", ["Press the handle straight out", "Resist the twist", "Bring it back to the chest"], "Letting the torso rotate toward the pulley.")),
]

out = []
for (eid, name, pattern, equipment) in legacy["legacy"]:
    m = META[eid]
    out.append({"id": eid, "name": name, "pattern": pattern, "equipment": equipment, "since": 1,
                "mechanics": m[0], "level": m[1], "unilateral": m[2], "fatigue": m[3],
                "primary": m[4], "secondary": m[5], "avoidWith": m[6], "cue": CUES[eid]})
for row in NEW:
    (eid, name, pattern, equipment, mech, level, uni, fat, prim, sec, avoid, c) = row
    out.append({"id": eid, "name": name, "pattern": pattern, "equipment": equipment, "since": 2,
                "mechanics": mech, "level": level, "unilateral": uni, "fatigue": fat,
                "primary": prim, "secondary": sec, "avoidWith": avoid, "cue": c})

library = {
    "version": 2,
    "patterns": [{"id": p, "label": l} for p, l in PATTERNS],
    "equipment": ["barbell", "dumbbell", "machine", "cable", "bodyweight"],
    "limitations": ["knee", "lowerBack", "shoulder", "elbow", "wrist"],
    "exercises": out,
}
json.dump(library, open(sys.argv[2], "w"), indent=2, ensure_ascii=False)
print(len(out), "exercises")
