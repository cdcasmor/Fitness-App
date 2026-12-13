import { z } from "zod";

export const Experience = z.enum(["beginner", "intermediate", "advanced"]);
export const Equipment = z.enum(["barbell", "dumbbell", "machine", "cable", "bodyweight"]);
export const Block = z.union([z.literal(1), z.literal(2), z.literal(3)]);

export type Experience = z.infer<typeof Experience>;
export type Equipment = z.infer<typeof Equipment>;
export type Block = z.infer<typeof Block>;
