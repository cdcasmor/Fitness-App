import Foundation

/// Run order & exercise removal inside a live session: "DO NEXT" lets the lifter stay in one area of the gym
/// (squat → deadlift instead of squat → pull-up), and remove/undo lets them drop an exercise for today only.
extension ActiveSessionModel {
    struct BlockRun: Identifiable {
        let block: Int
        var indices: [Int]
        var id: Int { indices.first ?? -block }
    }

    struct RemovedExercise {
        let index: Int
        let draft: ExerciseDraft
    }

    /// Consecutive runs of the same block, in the order the lifter will do them (reordering can split a block).
    var blockRuns: [BlockRun] {
        var runs: [BlockRun] = []
        for i in exercises.indices {
            let block = exercises[i].planned.block
            if let last = runs.last, last.block == block {
                runs[runs.count - 1].indices.append(i)
            } else {
                runs.append(BlockRun(block: block, indices: [i]))
            }
        }
        return runs
    }

    /// "DO NEXT" applies to any unstarted, non-skipped exercise that isn't current and isn't already next active.
    func canMoveToNext(_ index: Int, after currentId: UUID?) -> Bool {
        guard exercises.indices.contains(index), exercises[index].id != currentId,
              !exercises[index].skipped, !exercises[index].sets.contains(where: \.done) else { return false }
        if let anchor = currentId.flatMap({ id in exercises.firstIndex { $0.id == id } }) {
            let nextActive = ((anchor + 1)..<exercises.count).first {
                !exercises[$0].skipped && !exercises[$0].sets.allSatisfy(\.done)
            }
            return nextActive != index
        }
        let firstOpen = exercises.firstIndex { !$0.skipped && !$0.sets.allSatisfy(\.done) } ?? 0
        return index != firstOpen
    }

    /// Moves an exercise to run right after the current one; everything else keeps its order.
    func moveToNext(_ index: Int, after currentId: UUID?) {
        guard canMoveToNext(index, after: currentId) else { return }
        let item = exercises.remove(at: index)
        let anchor = currentId.flatMap { id in exercises.firstIndex { $0.id == id } }
        let firstOpen = exercises.firstIndex { !$0.skipped && !$0.sets.allSatisfy(\.done) } ?? exercises.count
        exercises.insert(item, at: min(anchor.map { $0 + 1 } ?? firstOpen, exercises.count))
    }

    /// Removes an exercise from this session only (keeps at least 1 exercise in the session).
    func removeExercise(at index: Int) -> RemovedExercise? {
        guard exercises.count > 1, exercises.indices.contains(index) else { return nil }
        let removed = exercises.remove(at: index)
        return RemovedExercise(index: index, draft: removed)
    }

    /// Restores a previously removed exercise at its original index (clamped safely).
    func restoreExercise(_ removed: RemovedExercise) {
        let target = max(0, min(removed.index, exercises.count))
        exercises.insert(removed.draft, at: target)
    }
}
