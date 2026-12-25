import Testing
import ZoneModel

@Suite("Cards in rows")
struct CardRowsTests {
  /// 0 1 2 3
  /// 4 5
  private let rows = CardRows(count: 6, columns: 4)

  @Test("as many fit in a row as there is room for, and at least one")
  func fitsColumns() {
    let columns = { CardRows.columns(across: $0, narrowest: 200, spacing: 10) }

    #expect(columns(840) == 4)
    #expect(columns(829) == 3)
    #expect(columns(830) == 4)
    #expect(columns(100) == 1)
    #expect(columns(0) == 1)
  }

  @Test("left and right go through all cards, from one row into the next")
  func goesSideways() {
    #expect(rows.card(.right, from: 0) == 1)
    #expect(rows.card(.right, from: 3) == 4)
    #expect(rows.card(.left, from: 4) == 3)
    #expect(rows.card(.left, from: 0) == nil)
    #expect(rows.card(.right, from: 5) == nil)
  }

  @Test("up and down stay in the column, and down into a shorter row goes to its last card")
  func goesUpAndDown() {
    #expect(rows.card(.down, from: 1) == 5)
    #expect(rows.card(.down, from: 3) == 5)
    #expect(rows.card(.up, from: 5) == 1)
    #expect(rows.card(.up, from: 2) == nil)
    #expect(rows.card(.down, from: 4) == nil)
    #expect(CardRows(count: 4, columns: 4).card(.down, from: 0) == nil)
  }

  @Test("a card that is no longer there leads nowhere")
  func ignoresUnknownCards() {
    #expect(rows.card(.left, from: 6) == nil)
    #expect(CardRows(count: 0, columns: 4).card(.right, from: 0) == nil)
  }

  @Test("a point is at the card of its cell, also in the space around it")
  func findsACard() {
    let card = { (x: Double, y: Double) in
      rows.card(at: ScreenPoint(x: x, y: y), width: 430, height: 210, spacing: 10)
    }

    #expect(card(0, 0) == 0)
    #expect(card(104, 50) == 0)
    #expect(card(106, 50) == 1)
    #expect(card(429, 99) == 3)
    #expect(card(50, 150) == 4)
  }

  @Test("past the last card is the last one, and outside is none")
  func findsTheLastCard() {
    let card = { (x: Double, y: Double) in
      rows.card(at: ScreenPoint(x: x, y: y), width: 430, height: 210, spacing: 10)
    }

    #expect(card(-1, 50) == nil)
    #expect(card(431, 50) == nil)
    #expect(card(50, 211) == nil)
    #expect(card(300, 150) == 5)
    #expect(
      CardRows(count: 0, columns: 4).card(
        at: ScreenPoint(x: 0, y: 0), width: 430, height: 210, spacing: 10) == nil)
  }
}
