import Foundation
@testable import TWSwift

/// The project the tests read. Everything is made once.
enum Fixtures {
    static let folder = Bundle.module.resourceURL!.appending(path: "Fixtures")
    static let stylesheet = TailwindStylesheet(folder.appending(path: "project/app.css"))
    static let tailwind = Tailwind(stylesheet)
    static let betterNames = BetterNames(tailwind)
}
