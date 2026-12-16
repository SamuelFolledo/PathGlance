import SwiftUI

/// What an `AppPopup` shows, whichever tab asked for it.
struct AppPopupContentView: View {
    let popup: AppPopup

    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var location: LocationService

    var body: some View {
        switch popup {
        case .issue(let issue):
            // Why it matters to the rider is worked out here, once, the same from every
            // tab: their station first, then any line from it they have not hidden.
            IssueDetailView(
                issue: issue,
                relevance: IssueMatcher.relevance(
                    of: issue,
                    station: model.station(nearest: location.station),
                    targets: IssueBoard.shownTargets(
                        order: model.lineOrder,
                        hidden: model.hiddenTargets
                    )
                )
            )
        }
    }
}
