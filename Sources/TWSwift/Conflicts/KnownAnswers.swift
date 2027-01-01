/// Remembers what was worked out for a name, as projects use the same ones in many places.
///
/// Starts over when it is full. In an editor, every half-typed name would stay in memory otherwise.
struct KnownAnswers<Answer: Sendable>: Sendable {
    /// More than large projects have.
    static var limit: Int { 10_000 }

    private var answers: [String: Answer] = [:]

    var count: Int { answers.count }

    subscript(name: String) -> Answer? { answers[name] }

    mutating func remember(_ answer: Answer, for name: String) {
        if answers.count >= Self.limit { answers = [:] }
        answers[name] = answer
    }
}
