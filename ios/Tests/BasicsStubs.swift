// Stand-ins for the parts of the app that `Basics.swift` names but these tests do not use.
struct Learner { let email: String }
struct TestState { let lang = "ln" }
final class AppStore { var learner: Learner?; let state = TestState() }
