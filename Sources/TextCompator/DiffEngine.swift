import Foundation

/// DiffEngine provides text comparison functionality with multiple granularity levels
struct DiffEngine {

    /// Compare two texts and return detailed diff result
    static func compare(_ text1: String, _ text2: String, mode: ComparisonMode) -> DiffResult {
        switch mode {
        case .character:
            return compareCharacters(text1, text2)
        case .word:
            return compareWords(text1, text2)
        case .line:
            return compareLines(text1, text2)
        }
    }

    // MARK: - Enhanced LCS-based comparison

    /// Find longest common subsequence blocks
    private static func findLCS<T: Equatable>(_ seq1: [T], _ seq2: [T]) -> [[Int]] {
        let m = seq1.count
        let n = seq2.count
        var lcs = Array(repeating: Array(repeating: 0, count: n + 1), count: m + 1)

        for i in 1...m {
            for j in 1...n {
                if seq1[i-1] == seq2[j-1] {
                    lcs[i][j] = lcs[i-1][j-1] + 1
                } else {
                    lcs[i][j] = max(lcs[i-1][j], lcs[i][j-1])
                }
            }
        }

        return lcs
    }

    /// Extract diff chunks from LCS table
    private static func extractDiffChunks<T: Equatable>(_ seq1: [T], _ seq2: [T]) -> [(type: DiffChunkType, seq1Range: Range<Int>, seq2Range: Range<Int>)] {
        // 处理空序列边界情况
        guard !seq1.isEmpty || !seq2.isEmpty else {
            return []
        }
        if seq1.isEmpty {
            return [(type: .insert, seq1Range: 0..<0, seq2Range: 0..<seq2.count)]
        }
        if seq2.isEmpty {
            return [(type: .delete, seq1Range: 0..<seq1.count, seq2Range: 0..<0)]
        }

        let lcs = findLCS(seq1, seq2)
        var chunks: [(type: DiffChunkType, seq1Range: Range<Int>, seq2Range: Range<Int>)] = []

        var i = seq1.count
        var j = seq2.count

        while i > 0 || j > 0 {
            if i > 0 && j > 0 && seq1[i-1] == seq2[j-1] {
                // Common element - backtrack to find the whole block
                let commonEnd = i
                while i > 0 && j > 0 && seq1[i-1] == seq2[j-1] {
                    i -= 1
                    j -= 1
                }
                if i < commonEnd {
                    chunks.append((type: .equal, seq1Range: i..<commonEnd, seq2Range: j..<(j + (commonEnd - i))))
                }
            } else if j > 0 && (i == 0 || lcs[i][j-1] >= lcs[i-1][j]) {
                // Insertion
                j -= 1
                chunks.append((type: .insert, seq1Range: i..<i, seq2Range: j..<(j + 1)))
            } else if i > 0 {
                // Deletion
                i -= 1
                chunks.append((type: .delete, seq1Range: i..<(i + 1), seq2Range: j..<j))
            }
        }

        return chunks.reversed()
    }

    enum DiffChunkType {
        case equal
        case insert
        case delete
    }

    // MARK: - Character-level comparison

    private static func compareCharacters(_ text1: String, _ text2: String) -> DiffResult {
        let chars1 = Array(text1)
        let chars2 = Array(text2)

        let chunks = extractDiffChunks(chars1, chars2)
        var changes: [DiffResult.Change] = []
        var addedCount = 0
        var removedCount = 0
        var unchangedCount = 0

        for chunk in chunks {
            switch chunk.type {
            case .equal:
                let text = String(chars1[chunk.seq1Range])
                changes.append(.equal(text, position: chunk.seq1Range.lowerBound))
                unchangedCount += chunk.seq1Range.count
            case .insert:
                let text = String(chars2[chunk.seq2Range])
                changes.append(.insert(text, position: chunk.seq2Range.lowerBound))
                addedCount += chunk.seq2Range.count
            case .delete:
                let text = String(chars1[chunk.seq1Range])
                changes.append(.delete(text, position: chunk.seq1Range.lowerBound))
                removedCount += chunk.seq1Range.count
            }
        }

        let totalChars = max(chars1.count, chars2.count)
        let similarity = totalChars > 0 ? Double(unchangedCount) / Double(totalChars) * 100.0 : 100.0

        return DiffResult(
            changes: changes,
            similarityPercent: max(0, min(100, similarity)),
            addedCount: addedCount,
            removedCount: removedCount,
            unchangedCount: unchangedCount
        )
    }

    // MARK: - Word-level comparison

    private static func compareWords(_ text1: String, _ text2: String) -> DiffResult {
        let words1 = text1.components(separatedBy: .whitespacesAndNewlines).filter { !$0.isEmpty }
        let words2 = text2.components(separatedBy: .whitespacesAndNewlines).filter { !$0.isEmpty }

        let chunks = extractDiffChunks(words1, words2)
        var changes: [DiffResult.Change] = []
        var addedCount = 0
        var removedCount = 0
        var unchangedCount = 0

        for chunk in chunks {
            switch chunk.type {
            case .equal:
                let text = words1[chunk.seq1Range].joined(separator: " ")
                changes.append(.equal(text, position: chunk.seq1Range.lowerBound))
                unchangedCount += chunk.seq1Range.count
            case .insert:
                let text = words2[chunk.seq2Range].joined(separator: " ")
                changes.append(.insert(text, position: chunk.seq2Range.lowerBound))
                addedCount += chunk.seq2Range.count
            case .delete:
                let text = words1[chunk.seq1Range].joined(separator: " ")
                changes.append(.delete(text, position: chunk.seq1Range.lowerBound))
                removedCount += chunk.seq1Range.count
            }
        }

        let totalWords = max(words1.count, words2.count)
        let similarity = totalWords > 0 ? Double(unchangedCount) / Double(totalWords) * 100.0 : 100.0

        return DiffResult(
            changes: changes,
            similarityPercent: max(0, min(100, similarity)),
            addedCount: addedCount,
            removedCount: removedCount,
            unchangedCount: unchangedCount
        )
    }

    // MARK: - Line-level comparison

    private static func compareLines(_ text1: String, _ text2: String) -> DiffResult {
        let lines1 = text1.components(separatedBy: .newlines)
        let lines2 = text2.components(separatedBy: .newlines)

        let chunks = extractDiffChunks(lines1, lines2)
        var changes: [DiffResult.Change] = []
        var addedCount = 0
        var removedCount = 0
        var unchangedCount = 0

        for chunk in chunks {
            switch chunk.type {
            case .equal:
                let text = lines1[chunk.seq1Range].joined(separator: "\n")
                changes.append(.equal(text, position: chunk.seq1Range.lowerBound))
                unchangedCount += chunk.seq1Range.count
            case .insert:
                let text = lines2[chunk.seq2Range].joined(separator: "\n")
                changes.append(.insert(text, position: chunk.seq2Range.lowerBound))
                addedCount += chunk.seq2Range.count
            case .delete:
                let text = lines1[chunk.seq1Range].joined(separator: "\n")
                changes.append(.delete(text, position: chunk.seq1Range.lowerBound))
                removedCount += chunk.seq1Range.count
            }
        }

        let totalLines = max(lines1.count, lines2.count)
        let similarity = totalLines > 0 ? Double(unchangedCount) / Double(totalLines) * 100.0 : 100.0

        return DiffResult(
            changes: changes,
            similarityPercent: max(0, min(100, similarity)),
            addedCount: addedCount,
            removedCount: removedCount,
            unchangedCount: unchangedCount
        )
    }

    // MARK: - Helper: Calculate Levenshtein distance for similarity

    private static func levenshteinDistance(_ s1: String, _ s2: String) -> Int {
        let s1 = Array(s1)
        let s2 = Array(s2)
        var dist = Array(repeating: Array(repeating: 0, count: s2.count + 1), count: s1.count + 1)

        for i in 0...s1.count {
            dist[i][0] = i
        }

        for j in 0...s2.count {
            dist[0][j] = j
        }

        for i in 1...s1.count {
            for j in 1...s2.count {
                if s1[i-1] == s2[j-1] {
                    dist[i][j] = dist[i-1][j-1]
                } else {
                    dist[i][j] = min(
                        dist[i-1][j] + 1,      // deletion
                        dist[i][j-1] + 1,      // insertion
                        dist[i-1][j-1] + 1     // substitution
                    )
                }
            }
        }

        return dist[s1.count][s2.count]
    }

    /// Calculate similarity percentage using Levenshtein distance
    static func similarityPercent(_ text1: String, _ text2: String) -> Double {
        let distance = levenshteinDistance(text1, text2)
        let maxLength = max(text1.count, text2.count)
        guard maxLength > 0 else { return 100.0 }
        return (1.0 - Double(distance) / Double(maxLength)) * 100.0
    }
}
