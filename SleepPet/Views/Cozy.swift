import SwiftUI

enum Cozy {
    static let paper = Color(hex: 0xEEE6DC)
    static let ink = Color(hex: 0x42334C)
    static let plum = Color(hex: 0x655871)
    static let lilac = Color(hex: 0xDDD4E5)
    /// Paper with a plum band at the top, because watchOS always draws the clock in white.
    static let backdrop = LinearGradient(stops: [.init(color: plum, location: 0.15),
                                                 .init(color: paper, location: 0.22)],
                                         startPoint: .top, endPoint: .bottom)
}
