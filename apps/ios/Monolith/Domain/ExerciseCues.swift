import Foundation

/// Coaching content per exercise (F-19 stills + cues; demos come later, D-28).
struct ExerciseCue: Sendable {
    let setup: String
    let cues: [String]
    let mistake: String
}

enum ExerciseCues {
    static func cue(_ id: String) -> ExerciseCue? { all[id] }

    // swiftlint:disable line_length
    static let all: [String: ExerciseCue] = [
        "bench_bb": .init(setup: "Eyes under the bar, feet planted, shoulder blades pinned back.", cues: ["Grip just outside shoulders", "Lower to mid-chest under control", "Drive up and slightly back"], mistake: "Bouncing the bar off the chest or flaring elbows to 90°."),
        "bench_db": .init(setup: "Sit with dumbbells on thighs, kick them up as you lie back.", cues: ["Wrists stacked over elbows", "Lower to chest level", "Press up and slightly in"], mistake: "Letting the dumbbells drift too wide at the bottom."),
        "incline_db": .init(setup: "Bench at 30°, shoulder blades back and down.", cues: ["Lower to upper chest", "Elbows about 45° from torso", "Press without clanking the bells"], mistake: "Setting the bench too steep so shoulders take over."),
        "chest_press_m": .init(setup: "Seat so handles line up with mid-chest.", cues: ["Back flat against the pad", "Press to near lockout", "Slow return, no slamming"], mistake: "Shrugging the shoulders up as you press."),
        "pushup": .init(setup: "Hands under shoulders, body in one straight line.", cues: ["Brace abs and glutes", "Chest to a fist from the floor", "Push the floor away"], mistake: "Hips sagging or piking up."),
        "ohp_bb": .init(setup: "Bar on front delts, grip just outside shoulders, glutes squeezed.", cues: ["Head back, press straight up", "Head through at the top", "Ribs down, no back arch"], mistake: "Leaning back to turn it into an incline press."),
        "ohp_db": .init(setup: "Seated upright, dumbbells at shoulder height.", cues: ["Palms forward or slightly in", "Press to just short of touching", "Lower to ear level"], mistake: "Arching the lower back off the pad."),
        "row_bb": .init(setup: "Hinge to about 45°, bar hanging at the knees.", cues: ["Brace and keep a flat back", "Pull to the lower ribs", "Pause, then lower under control"], mistake: "Standing up and using momentum on each rep."),
        "row_cable": .init(setup: "Feet on the platform, knees soft, chest tall.", cues: ["Pull handle to the stomach", "Squeeze shoulder blades together", "Let the shoulders reach forward"], mistake: "Rocking the torso back and forth."),
        "row_db": .init(setup: "One hand and knee on the bench, back flat.", cues: ["Pull elbow toward the hip", "Keep shoulders square", "Full stretch at the bottom"], mistake: "Twisting the torso to lift more weight."),
        "pulldown": .init(setup: "Thighs locked under the pad, grip just outside shoulders.", cues: ["Lead with the elbows", "Bar to upper chest", "Control it back up"], mistake: "Leaning far back and turning it into a row."),
        "pullup": .init(setup: "Hang with grip just outside shoulders, ribs down.", cues: ["Pull elbows to your sides", "Chin over the bar", "Lower to a full hang"], mistake: "Kipping or cutting the bottom half short."),
        "squat_bb": .init(setup: "Bar on upper back, feet shoulder width, toes slightly out.", cues: ["Big breath, brace hard", "Knees track over toes", "Drive up through mid-foot"], mistake: "Knees caving in or the chest collapsing forward."),
        "goblet_db": .init(setup: "Hold one dumbbell vertically at the chest.", cues: ["Elbows inside the knees", "Sit down between the hips", "Stand tall, squeeze glutes"], mistake: "Heels lifting off the floor."),
        "leg_press": .init(setup: "Feet mid-platform, shoulder width, back flat on the pad.", cues: ["Lower until hips start to tuck", "Push through the whole foot", "Don't lock the knees hard"], mistake: "Lowering so deep the lower back rounds off the pad."),
        "deadlift_bb": .init(setup: "Bar over mid-foot, shins close, hands just outside legs.", cues: ["Pull the slack out first", "Push the floor away", "Hips and shoulders rise together"], mistake: "Rounding the lower back or jerking the bar."),
        "rdl_bb": .init(setup: "Stand tall with the bar at the hips, soft knees.", cues: ["Push hips back, not down", "Bar slides down the thighs", "Stop at a hamstring stretch"], mistake: "Bending the knees into a squat."),
        "rdl_db": .init(setup: "Dumbbells in front of the thighs, soft knees.", cues: ["Hinge at the hips", "Keep bells close to legs", "Squeeze glutes to stand"], mistake: "Rounding the upper back to reach lower."),
        "split_squat_db": .init(setup: "Long stance, dumbbells at your sides.", cues: ["Drop the back knee straight down", "Front heel stays down", "Drive through the front foot"], mistake: "Stance too short so the front knee jams forward."),
        "curl_db": .init(setup: "Stand tall, palms forward, elbows by your sides.", cues: ["Elbows stay pinned", "Squeeze at the top", "Lower slowly"], mistake: "Swinging the body to lift the weight."),
        "curl_cable": .init(setup: "Low pulley, step back so the cable is under tension.", cues: ["Elbows fixed at your sides", "Curl to shoulder height", "Control the stretch"], mistake: "Letting the elbows drift forward."),
        "pushdown": .init(setup: "High pulley, elbows tucked at your sides.", cues: ["Push down to full lockout", "Upper arms stay still", "Slow on the way up"], mistake: "Leaning over the bar to push with bodyweight."),
        "lateral_db": .init(setup: "Slight forward lean, dumbbells at your sides.", cues: ["Lead with the elbows", "Raise to shoulder height", "Lower over 2–3 seconds"], mistake: "Shrugging the traps or swinging."),
        "lateral_cable": .init(setup: "Low pulley across the body, stand side-on.", cues: ["Raise out to shoulder height", "Slight bend in the elbow", "Keep tension at the bottom"], mistake: "Turning the torso to cheat the weight up."),
        "calf_m": .init(setup: "Balls of the feet on the edge, knees straight.", cues: ["Full stretch at the bottom", "Pause in the stretch", "Rise as high as possible"], mistake: "Bouncing through short half reps."),
    ]
    // swiftlint:enable line_length
}
