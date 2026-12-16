# Conformance: the tests to port first

> **Code:** `PathGlanceTests/` (52 Swift files with 1,033 `@Test` functions on 2026-12-12; 36 files, 837 unit tests on 2026-12-04). How they are written: [Where logic lives and how it is tested](../process/testing.md).

## Summary

- **A port is right when these tests, ported, pass.** Each takes plain inputs and expects plain outputs; none needs a screen, the network or the real time.
- **Listed by rule**, as `file / suite / tests`, in the order of the [build steps](modules.md#the-order-to-build-in). "all" means every test of the suite.
- **Port the fixtures first** (below). Nearly every test stands on the made-up schedule.
- **Three groups do not port as numbers**: the Rectangle's fit counts (they belong to Apple's fonts), the time limits of `TrainLookCostTests`, and anything about the preset strip or the header fade if the port has neither. They are marked.

## Fixtures and stand-ins

| What | iPhone | Needed for |
|---|---|---|
| The made-up schedule page | `Fixture.swift`, `Fixture.pageModel()`: a small PATH schedule page in the real page's shape, run through the real importer | everything from step 2 on |
| The network stand-in | `FakeNet` in `SeamTests.swift`: answers from a table of addresses; anything else fails like a dropped connection | feeds, refresh, the shared look |
| The location stand-in | `FakeLocationManager` in `SeamTests.swift`: records what was asked | station choice |
| A fresh store | `StoredState.fresh` and `keepingFiles` in `StoredState.swift`: start from a new install, put back what was there; run one at a time | everything that reads or writes preferences or files |
| The sample board | `SampleBoard`: the fixed trains of the previews, 4, 14 and 24 minutes from Journal Square ([Presets and settings](../shared/presets-and-settings.md#the-sample-board)) | every preset and widget text test |
| A text measurer | not on the iPhone (the system measures); a port's fitting tests pass a made-up one | the Rectangle's fitting rule apart from its fonts |

## Step 1 and 2: time, stations, the schedule

| Rule | Tests |
|---|---|
| Clock text to minutes; a header to a station | `TimetableTests` / `ImporterTests` / `clockTimesBecomeMinutes`, `columnHeadersMapToStations` |
| A train past midnight keeps counting; a skipped stop | `TimetableTests` / `ImporterTests` / `aTrainPastMidnightKeepsCounting`, `aStopTheTrainSkipsHasNoDeparture`; `LogicGapTests` / `TimetablePageTests` / `aDashInACellIsASkippedStopNotAnError` |
| Ride times per routing; stops in travel order | `TimetableTests` / `ImporterTests` / `rideTimesFollowTheRouting`, `stopsAreListedInTravelOrder` |
| What makes the importer refuse a page | `LogicGapTests` / `TimetablePageTests` / all; `CorrectnessTests` / `ImporterGuardTests` / `aPageMissingOneDirectionIsRefused`, `aRowWithAMistypedHalfOfTheDayIsRefused` |
| The same page gives the same schedule | `SeamTests` / `twoDownloadsOfOnePageAreTheSameSchedule` |
| Trains from a station by day type, target, overnight, limit | `TimetableTests` / `ScheduleTests` / all |
| Midnight and the service day | `LogicGapTests` / `TimeEdgeTests` / `beforeMidnightTheBoardRunsOnIntoTomorrow`, `saturdayNightRunsOnIntoSundaysTimetable` |
| Clock-change days | `CorrectnessTests` / `ClockChangeTests` / all |
| Stations: names, nearest, order | `TimetableTests` / `StationTests` / all |

## Step 3: the live feed and the board

| Rule | Tests |
|---|---|
| Reading the live feed; what cannot be read is left out | `LogicGapTests` / `RealtimeFeedTests` / `readsEachTrainWithItsStationSignAndTime`, `aTrainAlreadyDueArrivesNowNotInThePast`, `whatCannotBeReadIsLeftOutAndTheRestKept`, `anAnswerThatIsNotTheFeedGivesNothing` |
| A live message counts down from when PATH wrote it | `CorrectnessTests` / `LiveFeedAgeTests` / all |
| Head signs say where a train stops | `BoardTests` / `HeadSignTests` / `headSignsSayWhereATrainStops`; `LogicGapTests` / `RealtimeFeedTests` / `aSignThatDroppedViaHobokenStillMatchesOvernight` |
| A live train takes the place of the one scheduled train it is | `CorrectnessTests` / `LiveMergeTests` / all; `BoardTests` / `BoardPlanTests` / `liveTimesReplaceTheFirstScheduledOnes`, `liveArrivalsElsewhereAreIgnored`, `aLiveTrainTakesTheRoutingOfItsScheduledTwin` |
| Late: the scheduled time a live train replaces, and how late | `BoardTests` / `BoardPlanTests` / `aLiveTrainKnowsTheTimetableTimeItReplaces`, `aTrainOnTimeIsNotLate`, `delaysAreWrittenShort` |
| A line's delay: small from 10 minutes, big from 30 | `BoardTests` / `BoardPlanTests` / `theSignFollowsHowLateTheTrainIs`, `aTrainNearlyAHeadwayLateLooksLikeTheNextOne`, `aLongGapIsABigDelay`; `SignsAndFormatTests` / `SeverityTests` / `tenMinutesIsSmallAndThirtyIsBig` |
| Destinations a station has, and their order | `BoardTests` / `BoardRulesTests` / `stationRulesMatchTheTable`, `destinationTabsListEveryReachableLineEnd`, `hiddenDestinationsLeaveTheWidget` |

## Step 4: the train list

| Rule | Tests |
|---|---|
| Building the list: a week back, two ahead, cells, dividers, past and upcoming, favourite stops as columns | `TrainListTests` / `TrainListTests` / all |
| The wait on a tab and its tone | `TrainListTests` / `waitOnATabIsNowThenMinutesThenTheClock`; `TrainsTabTests` / `TrainsBoardTests` / `aTabReadsTheWaitAndItsTone`, `theNextTrainOfEachLineIsLiveWhereTheFeedHasIt` |
| The columns that fit; never fewer than two | `TrainsTabTests` / `ColumnFitTests` / all |
| Where the list rests, and staying at the present | `TrainsTabTests` / `TrainListPlaceTests` / all; `CorrectnessTests` / `RestingListTests` / `liveTimesCanTakeAwayTheRowTheListRestsOn` |
| Back to now; the date jump | `BackToTopTests` / `BackToTopTests` / all; `TrainsTabTests` / `DateJumpTests` / all |
| A train's stops and the sheet's arrows | `TrainsTabTests` / `TrainStopsTests` / all |
| The marked train | `TrainLooksTests` / `TrainChoiceTests` / all; `TrainsTabTests` / `TrainListPlaceTests` / `theMarkedTrainsOwnRowIsTheOneThatLeadsTheList` |
| The seven looks draw the same slots | `TrainLooksTests` / `TrainsLookTests` / all |
| Where each slot lies, which are drawn, and how the list is put in its place | `TrainListFrameTests` / `ListFrameTests`, `ListPlaceTests`, `ListStandbyTests` / all |
| What a row says aloud | `TrainsTabTests` / `TrainRowWordsTests` / all |
| The list showing is the one chosen while it is offered | `TrainsTabTests` / `TrainsBoardTests` / `theListShowingIsTheOneChosenWhileItIsOffered` |

Not ported as numbers: `TrainLookCostTests` (time limits measured on one Mac).

## Step 5: refresh, staleness, storage

| Rule | Tests |
|---|---|
| A failure is not "all clear" | `SeamTests` / `theIssueFeedSaysNothingRatherThanAllClearWhenItFails`, `theLiveFeedIsReadAndAFailureGivesNoTrains`, `refreshingIssuesMergesThemAndAFailedFetchChangesNothing` |
| One look at PATH for three widgets | `CorrectnessTests` / `SharedLookTests` / `threeWidgetsMakeOneSetOfRequests`, `aFailedLookIsRememberedAndSaysSo`, `aWidgetThatDidNotMakeTheLookWritesNothing`; `CorrectnessTests` / `TimelineTests` / `aLookTellsLiveTimesFromTheScheduleAlone` |
| When the schedule is downloaded, and keeping the old one on failure | `CorrectnessTests` / `ImporterGuardTests` / `aScheduleDatedInTheFutureIsStillRefreshed`; `SeamTests` / `downloadingTheScheduleSavesItOnceAndAFailureKeepsTheOld`, `theBackgroundCheckStillReadsIssuesWhenTheSchedulePageFails`; `CorrectnessTests` / `SharedLookTests` / `theBackgroundCheckReadsIssuesFirstAndLeavesAFreshScheduleAlone` |
| An old or failed schedule is said on the Trains tab | `CorrectnessTests` / `SharedLookTests` / `anOldOrFailedScheduleIsSaidOnTheTrainsTab` |
| A fresh install's defaults; unknown stored values dropped | `SharedStoreTests` / `aFreshInstallReadsAsTheDefaults`, `storedValuesThisBuildDoesNotKnowAreDropped`, `theStationFromLocationIsKeptWithWhenItWasFound`, `theTimetableTheWidgetReadsIsTheOneTheAppSaved` |
| The schedule archive keeps each distinct schedule once | `SharedStoreTests` / `theArchiveKeepsEachDistinctTimetableOnce`; `ScheduleArchiveTests` / all |
| A stored order is made whole; text size held in range | `PreferenceTests` / `aStoredOrderIsMadeWhole`, `theAppFollowsThePhonesTextSize`, `textSizeStaysWithinWhatTheLayoutsTake`; `AppModelTests` / `aStoredTextSizeOutOfRangeIsBroughtBackIn` |
| Restore defaults, and what each kept thing spares | `SharedStoreTests` / `restoreDefaultsClearsEveryPreference`; `PreferenceTests` / `eachKeptThingSparesItsOwnKeys`; `AppModelTests` / `restoreDefaultsPutsEverythingBack`, `keepingFavoriteStopsAlsoKeepsTheLinesPreferred`, `keepingMutedIssuesKeepsOnlyThose`, `keepingPresetsKeepsEveryShapesLookAndLine` |

## Step 6: issues and banners

| Rule | Tests |
|---|---|
| Reading the issue feed; one unreadable entry does not lose the rest | `LogicGapTests` / `AlertEntryTests` / all; `CorrectnessTests` / `StoredLogTests` / `oneUnreadableAlertDoesNotLoseTheRest`, `anAlertsDateIsItsFirstRunOfDigits` |
| Updates about one incident are one issue; leaving the feed archives it; 90 days | `IssueTests` / `IssueTests` / all; `CorrectnessTests` / `StoredLogTests` / `theArchiveKeepsNinetyDays` |
| Kinds by whole words; a line said to be fine again | `CorrectnessTests` / `StoredLogTests` / `issuesAreSortedByWholeWordsAndTrainsStoppedComeFirst`, `aLineSaidToBeFineAgainIsNotMarked` |
| Big or small | `SignsAndFormatTests` / `SeverityTests` / `theseWordsMakeABigIssue`, `theseDoNot`, `theWordListIsInOnePlace`, `onlyTheLatestUpdateDecidesTheWeight` |
| Which lines and stations an issue is about; relevance | `IssueMatchTests` / `IssueMatchTests` / all |
| What an issue does and to whom: the answer for a rider from S to D, stretches, a suspended stretch, stop statuses, every stored alert of PATH's read and kept | `IssueEffectTests` / `IssueEffectTests` / all; `RealAlerts.swift` and `RealAlertReadings.swift` are the fixtures to carry over |
| A closure with a date: its window, the year, when nothing is read | `ClosureDatesTests` / `ClosureDatesTests` / all |
| A From station picked by hand: stored at once or a draft; what lets a draft go | `PinnedFooterTests` / `StationPickTests`, `StationDraftModelTests` / all |
| The tab bar's accessories: in the bar's row where they fit, else above the bar and its footer; hidden under sheets | `TabBarAccessoryTests` / "The tab bar's accessories" / all |
| The header blur's default and clamping | `HeaderFadeTests` / "The header fade" / `theSoftnessIsAShareOfApplesThreeQuartersByDefaultOnAStopOfTheSlider`, `everyHeightTakesTheSameShareOfApples` |
| A delay the app measured itself | `CorrectnessTests` / `StoredLogTests` / `aMeasuredDelayIsOneIssueWithItsLatestReading`, `aMeasuredDelayIsOnlyClosedByALookAtItsLine`, `aMeasuredDelayNobodyConfirmsEndsByItself` |
| A suspended line; a line with no live trains | `TrainsTabTests` / `TrainsBoardTests` / `aLineIsSuspendedOnlyWhileNoLiveTrainSaysOtherwise`; `TimeFormatTests` / `LineStatusTests` / all; `TimeFormatTests` / `LiveGapTests` / all |
| The Issues tab by line and stop | `IssueBoardTests` / `IssueBoardTests` / all |
| Words, the archive, the sheet, muting | `IssueWordsTests` / all four suites |
| Banners: which, in what order, closing, coming back on news | `BannerRulesTests` / `BannerRulesTests` / all; `TrainsTabTests` / `TrainBannersTests` / all; `AppModelTests` / `aClosedBannerComesBackTomorrowOrOnNews`, `closedBannersFromEarlierDaysAreForgotten`, `mutingAKindIsRememberedAndElevatorsStartMuted` |
| The badge counts only on Issues | `PreviewAndMenuTests` / `onlyTheIssuesTabCountsAndSaysSo` |

## Step 7: day types and holidays

| Rule | Tests |
|---|---|
| The calendar's day type; holiday dates | `IssueTests` / `DayTypeTests` / `holidaysFallOnTheRightDates`, `theCalendarGivesTheNormalDayType`; `SignsAndFormatTests` / `HolidayRuleTests` / all |
| Learning a day from live trains | `IssueTests` / `DayTypeTests` / `liveTrainsOnTheSundayTimetableAreRecognisedOnAHoliday`, `anOrdinaryDayKeepsItsTimetable`, `tooLittleDataDecidesNothing`, `overnightArrivalsAreNotCounted`, `aHolidayStartsFromLastYearsAnswer`, `todaysLiveDataBeatsLastYear` |
| Three looks before a day changes; a damaged file; last year's holiday | `CorrectnessTests` / `StoredLogTests` / `aDamagedDayTypeFileNeverStopsTheApp`, `theSameTrainSeenAgainCountsOnce`, `oneMomentIsNotEnoughToChangeADaysSchedule`, `looksAreCountedWhenTheyAreMinutesApart`, `lastYearsHolidayOnlyCarriesWhenItRanSomethingUnusual` |
| Holidays on the widgets | `SignsAndFormatTests` / `HolidayWidgetTests` / all |

## Step 8: the widgets' text, fitting and timeline

| Rule | Tests |
|---|---|
| Clock times, short and full, with the arrival | `BoardTests` / `CompactTimesTests` / `shortFormDropsARepeatedHour`, `fullFormWritesEveryTime`, `arrivalFollowsTheFirstTime`, `clocksUseTwelveHourNewYorkTime` |
| AM and PM across noon and midnight | `LogicGapTests` / `TimeEdgeTests` / `thePeriodClosesEachSideOfMidnight`, `anArrivalInTheSameHalfOfTheDaySharesOnePeriod`, `anArrivalAcrossNoonOrMidnightGetsItsOwnPeriod`, `anArrivalInTheNextHourWritesItsHour`, `noTimesWriteNothing`, `minutesAtTheirEdges` |
| Waits: units once per kind, bare, compact, the ride | `TimeFormatTests` / `WaitListTests` / all; `TimeFormatTests` / `CompactTextTests` / all; `WidgetOptionTests` / `WaitFormatTests` / `theUnitsFollowTheChoice`, `oneWaitInEveryForm` |
| Every option on every shape | `WidgetOptionTests` / `ShapeOptionTests` / all |
| "Now" hides nothing | `PreviewAndStyleTests` / `NowHidesNothingTests` / all |
| Every preset's fields and what it reads on the sample (the table to start from) | `SignsAndFormatTests` / `PresetTableTests` / all; `PreviewAndStyleTests` / `SampleBoardTests` |
| Rectangle: how many trains are tried; 8 means as many as fit | `SignsAndFormatTests` / `TrainCountTests` / all |
| Rectangle: lines drawn against lines set; the station takes its row | `SignsAndFormatTests` / `LineCountTests` / all; `SameSettingsTests` / `RectangleStationPriorityTests` / all |
| Rectangle: fill the room | `SignsAndFormatTests` / `FillTheRoomTests` / all; `SameSettingsTests` / `RectangleFillTests` / all |
| Rectangle: the top row | `SignsAndFormatTests` / `TopRowTests` / `fromAtTheLeftWithNoColon`, `theTimeAtTheRightOrScheduleWithoutLiveTimes` |
| Round: the face | `RoundWidgetTests` / `RoundWidgetTests` / `minutesShowsTheLineAndTheWait`, `underAMinuteIsNowAndAnHourAwayIsHoursAndMinutes`, `fromStationGoesOnTopAndTheLineUnderTheNumber`, `nextTwoListsBothWaits`, `twoLinesPairsEachLineWithItsWait`, `followsTheChosenLineOrTheFirstWhenTheStationLacksIt`, `noTrainsMeansNoFace`, `redrawsEveryWholeMinute`; `RoundWidgetTests` / `RoundOptionTests` / all |
| Round: what is drawn against what is set | `LogicGapTests` / `RoundOptionMatrixTests`; `SameSettingsTests` / `RoundLineCountTests` / all |
| Inline: candidates, edges, one or two lines | `RoundWidgetTests` / `InlineWidgetTests` / all; `LogicGapTests` / `InlineEdgeTests` / all; `SameSettingsTests` / `InlineLineCountTests` / all |
| Inline: the room after the date | `PreviewAndStyleTests` / `InlineRoomTests` / all; `WidgetAndSettingsWordsTests` / `WidgetWordsTests` / `theInlinePreviewDrawsBothLinesOnlyWhenTheyFitAfterTheDate` |
| The warning sign on every shape; a closed station | `SignsAndFormatTests` / `SignPlacementTests`; `SameSettingsTests` / `StationAndLineIssueTests` / all; `NewPresetTests` / `AlertMarkTests` |
| The timeline: moments, old data writes clock times, how often a rebuild is asked | `CorrectnessTests` / `TimelineTests` / `aMinuteTimelineCoversTheWholeHorizonAndEndsWithoutACount`, `aStaleBoardWritesClockTimesNotCounts`, `widgetsAskForAReloadNoMoreOftenThanTheirAllowance`, `aWaitFromTheScheduleAloneCarriesNoMark`; `WidgetAndSettingsWordsTests` / `WidgetFrameTests` / all |

Not ported as numbers: `PreviewAndStyleTests` / `RectangleFitTests` / `everyPresetNamesThisManyTrainsInTheRoom` and `theSmallerRoomOnlyEverTakesTrainsAwayAndNeverTheFirst`. Keep the tests, measure with the port's own fonts, and write down the port's own counts. `theRoomIsTheOneMeasuredForThePhonesScreenSize`, `LockScreenRoomTests` / `eachMeasuredPhoneHasItsOwnRow` and `InlineRoomTests` / `eachPhoneOffersTheTextWhatItsLockScreenFits` port as they are where the port keeps the lock screen's sizes.

## Step 9: presets, settings, guides, components

| Rule | Tests |
|---|---|
| The same ranges and rows on every preset | `SameSettingsTests` / `LineRangeTests` / all |
| Notes under a setting | `SameSettingsTests` / `WaitingOptionNoteTests` / all |
| A folded section's summary | `LogicGapTests` / `ShowSummaryTests` / all |
| Typing a count: what gets in, the count following the field at once, an erased field as the saved number (start with `TypedCountTests` / `theOwnersSequenceAgainstTheSavedNumber`) | `CountEntryTests` / `CountEntryTests`, `TypedCountTests`, `OutsideTouchTests`, `CountEditSessionTests`; `DesignSystemRulesTests` / `CountProposalTests` |
| Presets: saved, viewed and drafts; when Cancel and Save show; what each acts on; the unsaved mark (start with `PresetDraftScenarioTests` / `roundAEditedThenRoundBThenBackSaveThenRectangleA`) | `PresetDeskTests` / `PresetDeskTests`, `PresetDraftScenarioTests`; `WidgetAndSettingsWordsTests` (the mark) |
| Edits stay with a preset; Save, Cancel, Restore | `RoundWidgetTests` / `anEditStaysWithItsPresetOnceSaved`, `turningToAnotherPresetKeepsWhatWasNotSavedOnTheOneLeftBehind`, `restorePresetIsAnEditLikeAnyOther`, `saveSendsBothLooksAndCancelPutsBothBack`, `restoreDefaultsClearsEditsUnlessPresetsAreKept`; `WidgetOptionTests` / `ShapeOptionTests` / `everyInlineEditIsSentToTheWidgetOnSave` |
| Looks saved by older builds; removed presets (only if the port reads an older install's data) | `SignsAndFormatTests` / `LookMigrationTests`, `StoredLookMigrationTests`; `SameSettingsTests` / `SameSettingsMigrationTests`; `DefaultPresetAndDotsTests` / `DefaultPresetTests`, `RetiredPresetTests`, `StoredDefaultPresetTests` |
| The legend's entries and words | `TimeFormatTests` / `LegendTextTests`; `SignsAndFormatTests` / `LegendEntryTests`; `WidgetAndSettingsWordsTests` / `WidgetWordsTests` / all |
| What Settings says; hiding a line; the location steps | `WidgetAndSettingsWordsTests` / "What the Settings sheet says" / all |
| Reordering by drag | `WidgetAndSettingsWordsTests` / "A row dragged by its handle" / all |
| The archive's and day types' words | `PreviewAndMenuTests` / "The archive's words" / all |
| Guides: the welcome note, silencing, the location question | `GuideTests` / `GuideTests` / all; `AppModelTests` / `aSilencedGuideJustRunsAndOneThatCannotBeSilencedAlwaysAsks`, `theWelcomeNoteOpensWithTheAppUntilSilencedAndOnRequest`, `afterTheWelcomeNoteTheLocationQuestionFollowsWhileIosHasNeverBeenAsked` |
| The station list and the station button | `PreviewAndMenuTests` / `StationChoiceTests` / all |
| Tapping the tab already showing resets it; new sections start folded once | `AppModelTests` / `tappingTheTabAlreadyShowingResetsIt`, `newSectionsStartFoldedOnceEvenForSomeoneWithASavedSet` |
| A sheet's rests, a flick, a drag against a scroll | `DesignSystemRulesTests` / "Where a sheet comes to rest" / all; "A drag on a sheet's content" / all |
| Motion: 0.25 to 0.5 s by how much changes | `HeaderFadeTests` / `MotionDurationTests` / all |
| Holds, marks, the shake | `DesignSystemRulesTests` / "Rows: holds, marks and words" / all |
| Tags in rows | `DesignSystemRulesTests` / "Tags in rows" / all |
| Which banner of a stack shows | `DesignSystemRulesTests` / "Which banner of a stack shows" / all |
| App info: version, emails, links, the store check | `AppInfoTests` / all; `TimeFormatTests` / `DistributionTests` |

Only where the port has the thing itself:

| Rule | Tests |
|---|---|
| The header fade's layers and tint | `HeaderFadeTests` / "The header fade" / all; `StripTests` / `StripFadeTests` / all |
| The preset strip and its dots | `StripTests` / `StripMetricsTests`; `DefaultPresetAndDotsTests` / `PageDotTests`; `DesignSystemRulesTests` / "Page dots and the strip, coming to rest" / all |
| Words sliding in a preview | `LinePartsTests` / all |

## Step 10: location

| Rule | Tests |
|---|---|
| A fix good enough to name a station | `CorrectnessTests` / `FixQualityTests` / all; `CorrectnessTests` / `FixTests` / `aRoughOldOrFarFixKeepsTheLastStation` |
| Asked only when the rider asks; thirteen regions watched once; a fix or a region sets the station | `SeamTests` / `locationIsOnlyAskedForWhenTheUserAsks`, `alwaysWatchesEveryStationOnce`, `aFixOrAStationRegionSetsTheStationForTheWidgets`, `aWidgetStartsFromTheChosenStationThenTheNewestFix` |
| Where the app starts; favourite stops | `AppModelTests` / `theStartingStationIsTheWidgetsThenTheChosenThenTheNearest`, `aFavoriteStopGetsAColumnUntilItIsHiddenOrDropped`, `clearingFavoritesAsksFirst` |

## What the unit tests do not cover

- **Drawing.** View files have no coverage floor; the UI tests walk every screen and keep pictures ([UI tests](../process/ui-tests.md)). A port compares its screens with those pictures and with the screen docs under [`app/`](../app/README.md).
- **The widget extension's own file**, which only hands the planner's answers to WidgetKit.
- **Real touches** on the count field while the keypad closes: tested as rules (`OutsideTouchTests`), not by a finger.

## Keeping this page true

Every file, suite and test name on this page was checked by script against `PathGlanceTests/` on 2026-12-04. A test that is renamed or merged is renamed here in the same change.
