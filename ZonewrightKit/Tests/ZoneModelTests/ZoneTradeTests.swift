import Testing
import ZoneModel

@Suite("Trading places and sharing zones")
struct ZoneTradeTests {
  @Test("a window trades places with the front window of the next zone")
  func tradesWithTheFrontWindow() throws {
    let area = try SampleLayout.threeColumns.area()
    let others = [try area.frame(3), try area.frame(2), try area.frame(2)]

    let trade = try #require(area.trade(.right, from: try area.frame(1), with: others))

    #expect(trade.destination == (try area.frame(2)))
    #expect(trade.partner == .init(index: 1, destination: try area.frame(1)))
  }

  @Test("an empty zone is just moved into")
  func movesIntoAnEmptyZone() throws {
    let area = try SampleLayout.threeColumns.area()
    let elsewhere = [try area.frame(1), try .init([600, 100, 300, 300])]

    let trade = try #require(area.trade(.left, from: try area.frame(3), with: elsewhere))

    #expect(trade.destination == (try area.frame(2)))
    #expect(trade.partner == nil)
  }

  @Test("a window over several zones trades all of them")
  func tradesSeveralZones() throws {
    let area = try SampleLayout.threeColumns.area()
    let lastTwo = try ScreenRect([500, 30, 1000, 900])

    let trade = try #require(area.trade(.right, from: try area.frame(1), with: [lastTwo]))

    #expect(trade.destination == lastTwo)
    #expect(trade.partner?.destination == (try area.frame(1)))
    let back = try #require(area.trade(.left, from: lastTwo, with: [try area.frame(1)]))
    #expect(back.destination == (try area.frame(1)))
    #expect(back.partner?.destination == lastTwo)
  }

  @Test("a window behind that covers both zones is not the one to trade with")
  func ignoresAWindowOverBoth() throws {
    let area = try SampleLayout.threeColumns.area()

    let trade = try #require(
      area.trade(.right, from: try area.frame(1), with: [area.usableArea]))

    #expect(trade.destination == (try area.frame(2)))
    #expect(trade.partner == nil)
  }

  @Test("a zone around the window is not one to trade with")
  func ignoresAZoneAround() throws {
    let area = try SampleLayout.columnsAndAll.area()
    let firstTwo = try ScreenRect([0, 30, 1000, 900])

    // Its centre is nearer than that of the third column.
    let trade = area.trade(.right, from: firstTwo, with: [area.usableArea])

    #expect(trade?.destination == (try area.frame(3)))
    #expect(trade?.partner == nil)
  }

  @Test("at the edge there is no trade, and a window in no zone goes to the nearest one")
  func hasNoOneToTradeWith() throws {
    let area = try SampleLayout.threeColumns.area()

    #expect(area.trade(.right, from: try area.frame(3), with: [try area.frame(1)]) == nil)
    let entering = area.trade(
      .right, from: try .init([100, 100, 800, 600]), with: [try area.frame(1)])
    #expect(entering?.destination == (try area.frame(1)))
    #expect(entering?.partner == nil)
  }

  @Test("windows share their zones when they are in exactly the same ones")
  func tellsWindowsInTheSameZones() throws {
    let area = try SampleLayout.threeColumns.area()
    let zone = try area.frame(2)
    let larger = try ScreenRect([500, 30, 700, 900])
    let free = try ScreenRect([600, 100, 300, 300])

    #expect(area.areTogether(zone, larger) == true)
    #expect(area.areTogether(zone, try area.frame(1)) == false)
    #expect(area.areTogether(zone, area.usableArea) == false)
    #expect(area.areTogether(zone, free) == false)
    #expect(area.areTogether(free, free) == false)
  }
}
