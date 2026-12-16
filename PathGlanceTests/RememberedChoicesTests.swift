import Foundation
import Testing
@testable import PathGlance

@Suite("What the rider last chose is remembered")
struct RememberedChoicesTests {
    private func emptyDefaults() -> UserDefaults {
        let name = "remembered-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name) ?? .standard
        defaults.removePersistentDomain(forName: name)
        return defaults
    }

    @Test func nothingRememberedIsEveryScreensDefault() {
        let fresh = RememberedChoices.load(from: emptyDefaults())
        #expect(fresh == RememberedChoices())
        #expect(
            fresh.tab == .trains && fresh.widgetShape == .rectangle && fresh.issueTab == nil && !fresh.showsMutedIssues
        )
        #expect(fresh.target(from: .journalSquare) == nil)
    }

    @Test func everyChoiceComesBackFromTheStore() {
        let defaults = emptyDefaults()
        var choices = RememberedChoices()
        choices.tab = .issues
        choices.widgetShape = .inline
        choices.issueTab = .hoboken
        choices.showsMutedIssues = true
        choices.setTarget(.thirtyThirdStreet, from: .journalSquare)
        choices.setTarget(.newark, from: .worldTradeCenter)
        choices.save(to: defaults)
        let back = RememberedChoices.load(from: defaults)
        #expect(back == choices)
        #expect(
            back.tab == .issues && back.widgetShape == .inline && back.issueTab == .hoboken && back.showsMutedIssues
        )
        #expect(
            back.target(from: .journalSquare) == .thirtyThirdStreet && back.target(
                from: .worldTradeCenter
            ) == .newark,
            "Each station remembers its own destination"
        )
        #expect(back.target(from: .hoboken) == nil)
        #expect(
            RememberedChoices.load(from: defaults, forgets: true) == RememberedChoices(),
            "A test or screenshot starts on the defaults"
        )
    }

    @Test func aStationsDestinationCanBeForgotten() {
        var choices = RememberedChoices()
        choices.setTarget(.newark, from: .journalSquare)
        choices.setTarget(nil, from: .journalSquare)
        #expect(choices.target(from: .journalSquare) == nil && choices == RememberedChoices())
    }

    @Test func whatThisBuildDoesNotKnowReadsAsNothingRemembered() {
        let defaults = emptyDefaults()
        defaults.set(
            Data(
                #"{"tabName":"maps","shapeName":"square","issueTabName":"7","targets":{"journalSquare":"mars","nowhere":"newark"},"showsMutedIssues":"yes"}"#.utf8
            ),
            forKey: RememberedChoices.key
        )
        let read = RememberedChoices.load(from: defaults)
        #expect(
            read.tab == .trains && read.widgetShape == .rectangle && read.issueTab == nil && !read.showsMutedIssues
        )
        #expect(read.target(from: .journalSquare) == nil)
        defaults.set(Data("not json".utf8), forKey: RememberedChoices.key)
        #expect(RememberedChoices.load(from: defaults) == RememberedChoices())
    }

    @Test(
        arguments: [("trains", AppTab.trains), ("issues", .issues), ("widget", .widget), ("settings", .widget)] as [(String, AppTab)]
    )
    func aLaunchArgumentNamesTheTab(argument: String, tab: AppTab) {
        #expect(RememberedChoices.startTab(argument: argument, remembered: .issues) == tab)
    }

    @Test func withNoArgumentTheAppOpensOnTheTabLastShowing() {
        #expect(RememberedChoices.startTab(argument: nil, remembered: .widget) == .widget)
        #expect(RememberedChoices.startTab(argument: "nonsense", remembered: .issues) == .issues)
    }
}

extension StoredState {
    @MainActor @Suite("The app opens where it was left")
    struct RememberedOnTheModelTests {
        @Test func theTabTheSegmentsAndEachStationsDestinationComeBack() {
            StoredState.fresh {
                let model = AppModel()
                #expect(model.tab == .trains && model.remembered == RememberedChoices())
                model.select(.widget)
                model.remember(shape: .round)
                model.remember(issueTab: .newarkWorldTrade)
                model.remember(showsMutedIssues: true)
                model.browse(.worldTradeCenter, from: .journalSquare)
                model.browse(.newark, from: .worldTradeCenter)

                let next = AppModel()
                #expect(
                    next.tab == .widget && next.remembered.widgetShape == .round && next.remembered.issueTab == .newarkWorldTrade
                )
                #expect(next.remembered.showsMutedIssues)
                next.restoreTarget(from: .journalSquare)
                #expect(next.browseTarget == .worldTradeCenter)
                next.restoreTarget(from: .worldTradeCenter)
                #expect(
                    next.browseTarget == .newark,
                    "Another station: the destination last looked at from there"
                )
                next.restoreTarget(from: .hoboken)
                #expect(
                    next.browseTarget == .newark,
                    "Nothing remembered there: what shows stays, and the tab falls back to the first line it has"
                )
            }
        }

        @Test func aWidgetsLineWinsOverWhatWasRemembered() {
            StoredState.fresh {
                let model = AppModel()
                model.browse(.thirtyThirdStreet, from: .journalSquare)
                model.open(origin: .journalSquare, target: .worldTradeCenter)
                model.restoreTarget(from: .journalSquare)
                #expect(
                    model.browseTarget == .worldTradeCenter && model.tab == .trains,
                    "Once: the line the widget asked for stands"
                )
                model.restoreTarget(from: .journalSquare)
                #expect(model.browseTarget == .thirtyThirdStreet)
            }
        }

        @Test func aLaunchArgumentOrForgettingOverridesTheTab() {
            StoredState.fresh {
                AppModel().select(.issues)
                #expect(AppModel().tab == .issues)
                UserDefaults.standard.set("widget", forKey: "startTab")
                #expect(AppModel().tab == .widget)
                UserDefaults.standard.set("trains", forKey: "startTab")
                #expect(
                    AppModel().tab == .trains,
                    "Named, Trains is Trains whatever was left showing"
                )
                UserDefaults.standard.removeObject(forKey: "startTab")
                UserDefaults.standard.set(true, forKey: "forgetChoices")
                #expect(AppModel().tab == .trains && AppModel().remembered == RememberedChoices())
            }
        }

        @Test func restoreDefaultsForgetsWhereToLookAndKeepsTheTabShowing() {
            StoredState.fresh {
                let model = AppModel()
                model.select(.widget)
                model.remember(shape: .inline)
                model.browse(.newark, from: .journalSquare)
                model.restoreDefaults()
                #expect(
                    model.tab == .widget,
                    "Restore defaults is tapped on the Widget tab, which stays"
                )
                #expect(model.remembered == RememberedChoices() && AppModel().tab == .trains)
            }
        }
    }
}
