import Foundation

/// A sheet that more than one tab opens. There is one of each, hosted once over all the
/// tabs (`ContentView`), so it is the same sheet with the same state wherever it was
/// asked for: `model.present(.issue(issue))`. A sheet only one tab shows stays that
/// tab's own. (The shape is UsualSpots' `AppPopup` and `AppRouter.present`: a case is
/// named after its view, and moves up here when a second tab starts showing it.)
enum AppPopup: Identifiable, Equatable {
    /// One issue's details (`IssueDetailView`): from a banner on the Trains tab or in a
    /// train's stops, and from the Issues tab and its archive.
    case issue(Issue)

    /// One id per kind: another issue takes the open sheet's place, it does not open a second.
    var id: String {
        switch self {
        case .issue: return "issue"
        }
    }

    /// The sheet's title.
    var title: String {
        switch self {
        case .issue(let issue): return issue.title
        }
    }
}
