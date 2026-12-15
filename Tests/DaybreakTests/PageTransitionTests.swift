import Testing

@testable import Daybreak

@Suite struct PageTransitionTests {
  @Test func openingAndClosingHaveMatchingTiming() {
    for (from, to) in [(0.0, 1.0), (1.0, 0.0)] {
      let transition = PageTransition(from: from, to: to)
      #expect(transition.progress(after: 0) == from)
      #expect(transition.progress(after: 0.35) == 0.5)
      #expect(transition.progress(after: 0.7) == to)
      #expect(transition.progress(after: 1) == to)
    }
  }

  @Test func reversingStartsAtTheCurrentFrame() {
    let back = PageTransition(from: 0.5, to: 0)
    #expect(back.progress(after: 0) == 0.5)
    #expect(back.progress(after: 0.175) == 0.25)
    #expect(back.progress(after: 0.35) == 0)
  }
}
