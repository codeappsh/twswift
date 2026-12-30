import Foundation

extension CSSColor {
    init?(_ function: CSSFunction) {
        switch function.name {
        // The editor shows one color, so it takes the light one.
        case "light-dark": self.init(function.arguments[0])
        case "--alpha": self.init(alpha: function.arguments[0])
        case "color-mix": self.init(mix: function.arguments)
        default: self.init(function.name, numbers: function.arguments)
        }
    }

    /// `--alpha(red / 50%)`, which is Tailwind's own.
    private init?(alpha text: String) {
        let parts = CSSFunction.split(text, at: "/")
        guard parts.count == 2, let color = CSSColor(parts[0]), let opacity = Self.fraction(parts[1]) else { return nil }
        self = color.opacity(opacity)
    }

    // MARK: Mixing

    private init?(mix arguments: [String]) {
        guard arguments.count == 3, let first = Self.part(arguments[1]), let second = Self.part(arguments[2]) else { return nil }
        let share = first.share ?? second.share.map { 1 - $0 } ?? 0.5
        self = first.color.mixed(with: second.color, share: share)
    }

    private static func part(_ text: String) -> (color: CSSColor, share: Double?)? {
        let parts = CSSFunction.split(text, at: " ")
        guard let color = CSSColor(parts[0]) else { return nil }
        return (color, parts.count > 1 ? fraction(parts[1]) : nil)
    }

    /// A clear color only takes away from the opacity. Browsers do the same.
    private func mixed(with other: CSSColor, share: Double) -> CSSColor {
        let alpha = alpha * share + other.alpha * (1 - share)
        guard alpha > 0 else { return CSSColor(red: red, green: green, blue: blue, alpha: 0) }
        func mix(_ a: Double, _ b: Double) -> Double { (a * self.alpha * share + b * other.alpha * (1 - share)) / alpha }
        return CSSColor(red: mix(red, other.red), green: mix(green, other.green), blue: mix(blue, other.blue), alpha: alpha)
    }

    // MARK: Numbers

    /// `rgb(0 0 0 / 50%)`, also with commas.
    private init?(_ name: String, numbers arguments: [String]) {
        let halves = CSSFunction.split(arguments.joined(separator: " "), at: "/")
        let parts = halves[0].split(separator: " ").map(String.init)
        guard parts.count == 3 || parts.count == 4 else { return nil }
        let opacity = halves.count > 1 ? halves[1] : parts.count > 3 ? parts[3] : "1"
        guard let alpha = Self.fraction(opacity), let color = Self.color(name, parts) else { return nil }
        self = color.opacity(alpha)
    }

    private static func color(_ name: String, _ parts: [String]) -> CSSColor? {
        let numbers = parts.prefix(3).compactMap { $0 == "none" ? CSSNumber(0) : CSSNumber($0) }
        guard numbers.count == 3 else { return nil }
        func part(_ index: Int, of whole: Double) -> Double {
            numbers[index].unit == "%" ? numbers[index].value / 100 * whole : numbers[index].value
        }
        switch name {
        case "rgb", "rgba": return CSSColor(red: part(0, of: 255) / 255, green: part(1, of: 255) / 255, blue: part(2, of: 255) / 255)
        case "hsl", "hsla": return hsl(numbers[0].value, numbers[1].value / 100, numbers[2].value / 100)
        case "oklab": return oklab(part(0, of: 1), part(1, of: 0.4), part(2, of: 0.4))
        case "oklch":
            let chroma = part(1, of: 0.4), hue = numbers[2].value * .pi / 180
            return oklab(part(0, of: 1), chroma * cos(hue), chroma * sin(hue))
        default: return nil
        }
    }

    private static func fraction(_ text: String) -> Double? {
        CSSNumber(text).map { $0.unit == "%" ? $0.value / 100 : $0.value }
    }

    private static func hsl(_ hue: Double, _ saturation: Double, _ lightness: Double) -> CSSColor {
        func channel(_ offset: Double) -> Double {
            let k = (offset + hue / 30).truncatingRemainder(dividingBy: 12)
            return lightness - saturation * min(lightness, 1 - lightness) * max(-1, min(k - 3, 9 - k, 1))
        }
        return CSSColor(red: channel(0), green: channel(8), blue: channel(4))
    }

    /// The numbers are from the CSS Color specification.
    private static func oklab(_ l: Double, _ a: Double, _ b: Double) -> CSSColor {
        let long = pow(l + 0.3963377774 * a + 0.2158037573 * b, 3)
        let medium = pow(l - 0.1055613458 * a - 0.0638541728 * b, 3)
        let short = pow(l - 0.0894841775 * a - 1.2914855480 * b, 3)
        func gamma(_ x: Double) -> Double { x <= 0.0031308 ? 12.92 * x : 1.055 * pow(x, 1 / 2.4) - 0.055 }
        return CSSColor(
            red: gamma(4.0767416621 * long - 3.3077115913 * medium + 0.2309699292 * short),
            green: gamma(-1.2684380046 * long + 2.6097574011 * medium - 0.3413193965 * short),
            blue: gamma(-0.0041960863 * long - 0.7034186147 * medium + 1.7076147010 * short))
    }
}
