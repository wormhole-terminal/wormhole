import CoreGraphics
import Testing

@testable import Wormhole

struct GuidesTests {
    @Test func aGuideSitsOnAWholePoint() {
        var guides = Guides()
        let index = guides.add(.vertical, at: 239.6)
        #expect(guides.all[index].position == 240)
        guides.move(index, to: 100.2)
        #expect(guides.all == [Guide(axis: .vertical, position: 100)])
    }

    @Test func aPressTakesTheNearestGuideWithinReach() {
        var guides = Guides()
        guides.add(.vertical, at: 100)
        guides.add(.horizontal, at: 50)
        guides.add(.vertical, at: 104)
        // Along a vertical guide only x counts, along a horizontal one only y.
        #expect(guides.index(at: CGPoint(x: 101, y: 400)) == 0)
        #expect(guides.index(at: CGPoint(x: 103, y: 400)) == 2)
        #expect(guides.index(at: CGPoint(x: 300, y: 52)) == 1)
        #expect(guides.index(at: CGPoint(x: 300, y: 54)) == nil)
        // Two at one place: the one made later, which lies on top.
        guides.add(.vertical, at: 100)
        #expect(guides.index(at: CGPoint(x: 100, y: 0)) == 3)
    }

    @Test func gapsReachTheNeighboursOfTheSameAxisOrTheEdge() {
        var guides = Guides()
        guides.add(.vertical, at: 100)
        guides.add(.vertical, at: 124)
        guides.add(.horizontal, at: 110)
        guides.add(.vertical, at: 300)
        let middle = guides.gaps(of: 1, extent: 800)
        #expect(middle?.before == 24 && middle?.after == 176)
        let first = guides.gaps(of: 0, extent: 800)
        #expect(first?.before == 100 && first?.after == 24)
        let last = guides.gaps(of: 3, extent: 800)
        #expect(last?.before == 176 && last?.after == 500)
        let alone = guides.gaps(of: 2, extent: 600)
        #expect(alone?.before == 110 && alone?.after == 490)
        #expect(guides.gaps(of: 9, extent: 600) == nil)
    }

    @Test func removingAGuideLeavesTheOthers() {
        var guides = Guides()
        guides.add(.vertical, at: 10)
        guides.add(.horizontal, at: 20)
        guides.remove(0)
        #expect(guides.all == [Guide(axis: .horizontal, position: 20)])
        guides.removeAll()
        #expect(guides.all.isEmpty)
    }
}
