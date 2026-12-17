import Foundation

/// Run order inside a live session: "DO NEXT" lets the lifter stay in one area of the gym
/// (squat → deadlift instead of squat → pull-up). Only this session changes; the plan doesn't.
extension ActiveSessionModel {
    struct BlockRun: Identifiable {
        let block: Int
        var indices: [Int]
        var id: Int { indices.first ?? -block }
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

    /// "DO NEXT" applies to an exercise that hasn't started, isn't the current one and isn't already next.
    func canMoveToNext(_ index: Int, after currentId: UUID?) -> Bool {
        guard exercises.indices.contains(index), exercises[index].id != currentId,
              !exercises[index].skipped, !exercises[index].sets.contains(where: \.done) else { return false }
        let anchor = currentId.flatMap { id in exercises.firstIndex { $0.id == id } }
        return anchor.map { $0 + 1 != index } ?? true
    }

    /// Moves an exercise to run right after the current one; everything else keeps its order.
    func moveToNext(_ index: Int, after currentId: UUID?) {
        guard canMoveToNext(index, after: currentId) else { return }
        let item = exercises.remove(at: index)
        let anchor = currentId.flatMap { id in exercises.firstIndex { $0.id == id } }
        let firstOpen = exercises.firstIndex { !$0.skipped && !$0.sets.allSatisfy(\.done) } ?? exercises.count
        exercises.insert(item, at: min(anchor.map { $0 + 1 } ?? firstOpen, exercises.count))
    }
}
