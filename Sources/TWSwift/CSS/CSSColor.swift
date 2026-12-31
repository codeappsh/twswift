import Foundation

/// A color from CSS, as sRGB from 0 to 1.
public struct CSSColor: Hashable, Sendable {
    public var red: Double, green: Double, blue: Double
    public var alpha = 1.0

    /// Nil when it isn't a color, or one this doesn't know. Variables have to be filled in already.
    init?(_ text: String) {
        if text.hasPrefix("#") {
            self.init(hex: text.dropFirst())
        } else if let function = CSSFunction.whole(text) {
            self.init(function)
        } else if let hex = Self.names[text.lowercased()] {
            self.init(hex: hex[...])
        } else {
            return nil
        }
    }

    init(red: Double, green: Double, blue: Double, alpha: Double = 1) {
        self.red = red
        self.green = green
        self.blue = blue
        self.alpha = alpha
    }

    /// `#fb2c36`, with the opacity after it when it isn't solid.
    public var text: String {
        guard alpha > 0 else { return "transparent" }
        let hex = [red, green, blue].map { part in
            let digits = String(Int((min(max(part, 0), 1) * 255).rounded()), radix: 16)
            return digits.utf8.count == 1 ? "0" + digits : digits
        }.joined()
        return "#" + hex + (alpha < 1 ? " / \(CSSNumber(alpha * 100, "%").text)" : "")
    }

    func opacity(_ opacity: Double) -> CSSColor {
        var color = self
        color.alpha *= opacity
        return color
    }

    /// The names that are common in themes. The system colors are the light ones.
    private static let names = [
        "white": "fff", "black": "000", "transparent": "0000", "red": "f00", "green": "008000", "blue": "00f", "gray": "808080", "grey": "808080",
        "canvas": "fff", "canvastext": "000",
    ]

    private init?(hex: Substring) {
        let digits = hex.compactMap(\.hexDigitValue).map(Double.init)
        guard digits.count == hex.count else { return nil }
        let parts: [Double]
        switch digits.count {
        case 3, 4: parts = digits.map { $0 / 15 }
        case 6, 8: parts = stride(from: 0, to: digits.count, by: 2).map { (digits[$0] * 16 + digits[$0 + 1]) / 255 }
        default: return nil
        }
        self.init(red: parts[0], green: parts[1], blue: parts[2], alpha: parts.count > 3 ? parts[3] : 1)
    }
}
