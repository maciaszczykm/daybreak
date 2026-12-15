import AppKit
import Testing

@testable import Daybreak

@Suite struct MenuBarIconTests {
  @Test func everyFrameHasTheSameSize() {
    let sizes = Set(stride(from: 0.0, through: 1.0, by: 0.1).map { menuBarFrame(daylight: $0).size.width })
    #expect(sizes.count == 1)
    #expect(menuBarFrame(daylight: 0.5).isTemplate)
  }
}
