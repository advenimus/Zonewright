import Library
import Testing

@Suite("Scene id")
struct SceneIDTests {
  @Test("each new scene gets its own id")
  func newIDsDiffer() {
    #expect(SceneID() != SceneID())
  }
}
