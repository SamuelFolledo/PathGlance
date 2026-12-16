import Foundation
@testable import PathGlance

/// PATH's own alerts, word for word: every incident the app had stored on 2026-12-11
/// (its open issues and 90 days of archive), each with all its updates, oldest first.
/// Public text from PATH's alert feed; nothing of a device or a person is in it. The
/// kind and the title are the ones the app gave the incident when it read the feed.
/// `IssueEffectTests` reads every one and compares the readings with `RealAlertReadings`.
enum RealAlerts {
    struct Alert: Sendable {
        let id: String
        let kind: IssueKind
        let title: String
        let updates: [(subject: String, message: String)]
    }

    static let all: [Alert] = [
        Alert(
            id: "2851962974467056",
            kind: .delay,
            title: "PAPD General Notification",
            updates: [("PATHAlert: PAPD Notification", "01:14 PM: PATHAlert: NWK-WTC delayed. PAPD responding to a reported incident at Grove St. JSQ-33, HOB-WTC running."), ("PATHAlert Update: PAPD Notification", "01:19 PM: PATHAlert Update: NWK-WTC, JSQ-33 delayed. PAPD is investigating an incident at at Grove St. HOB-WTC running. Alternate Travel: https://www.panynj.gov/path_alt"), ("PATHAlert Final Update: PAPD Notification", "01:40 PM: PATHAlert Final Update: NWK-WTC, JSQ-33 resuming normal service. PAPD resolved the earlier investigation at Grove St.")]
        ),
        Alert(
            id: "2851962974470712",
            kind: .delay,
            title: "Signal Problem",
            updates: [("PATHAlert Update: Signal Problems", "05:55 PM: JSQ-33, HOB-33 resuming with delays. Signal and track personnel have made significant progress in repairing signal problem at 33 St.\n"), ("PATHAlert Final Update: Signal Problems", "06:13 PM: JSQ-33, HOB-33 resuming normal service. The earlier signal problem has been resolved. NJT RAIL cross honoring PATH at HOB, NWK, NYPS will end at 6:20pm.")]
        ),
        Alert(
            id: "2851928614744613",
            kind: .plannedWork,
            title: "PATH Sat 11/21 & Sun 11/22 Planned Weekend Service",
            updates: [("PATH Sat 11/21 & Sun 11/22 Planned Weekend Service", "11/21 & 11/22 Weekend Daytime Service (10am-9pm):\nHOB-WTC 20m; NWK-WTC, JSQ-33 & HOB-33 10m.")]
        ),
        Alert(
            id: "2851997334221167",
            kind: .other,
            title: "9 St and 23 St Overnight Advisory",
            updates: [("9 St Station and 23 St Station Overnight Advisory", "9 St and 23 St stations close every night from about 11:59 PM to 5:00 AM for maintenance and cleaning. Please use Christopher St, 14 St, or 33 St stations instead.")]
        ),
        Alert(
            id: "2859212879246267",
            kind: .delay,
            title: "Overnight Service Advisory",
            updates: [("Overnight trains subject to delays of up to 10 minutes", "12:00 AM: Overnight trains may leave up to 10 minutes late for construction, maintenance, police inspections, or other operational issues. We’re sorry for the inconvenience.")]
        ),
        Alert(
            id: "2851756816052189",
            kind: .suspension,
            title: "Amtrak Dock Bridge Signal Problem",
            updates: [("PATHAlert Update - Amtrak Dock Bridge", "PATHAlert Update: NWK-WTC delays continue. Amtrak investigating signal issue on Dock Bridge between NWK, HAR. NJT rail is cross honoring PATH at HOB, NYPS, NWK."), ("PATHAlert Update - Amtrak Dock Bridge", "PATHAlert Update: NWK-HAR suspended. HAR-WTC, JSQ-33 via HOB operating. Amtrak investigating signal issue on Dock Bridge between NWK, HAR. NJT rail is cross honoring PATH at HOB, NWK, NYPS."), ("PATHAlert Final Update - Amtrak Dock Bridge", "PATHAlert Final Update: NWK-WTC resuming normal service. Amtrak resolved signal problem on the Dock Bridge between NWK, HAR. ")]
        ),
        Alert(
            id: "2851962974480855",
            kind: .other,
            title: "Newport - Single-Tracking Down",
            updates: [("PATHAlert Final Update: Trains at Newport once again departing from their normal tracks", "04:53 AM: Trains at Newport are once again departing from their normal tracks after an earlier service adjustment.")]
        ),
        Alert(
            id: "2851928614750083",
            kind: .other,
            title: "NWK-WTC trains resuming service from their normal tracks/platforms",
            updates: [("NWK-WTC trains resuming service from their normal tracks/platforms", "05:51 AM: Trains from Newark and Harrison are once again departing from their normal platforms/tracks after an earlier service adjustment. We apologize for any inconvenience this may have caused.")]
        ),
        Alert(
            id: "2851928614758498",
            kind: .plannedWork,
            title: "PATH Sat 11/21 & Sun 11/22 Planned Weekend Service",
            updates: [("PATH Sat 11/21 & Sun 11/22 Planned Weekend Service", "11/21 & 11/22 Weekend Daytime Service (10am-9pm):\nHOB-WTC 20m; NWK-WTC, JSQ-33 & HOB-33 10m.")]
        ),
        Alert(
            id: "2851962974493266",
            kind: .plannedWork,
            title: "PATH Sat 11/21 & Sun 11/22 Planned Weekend Service",
            updates: [("PATH Sat 11/21 & Sun 11/22 Planned Weekend Service", "11/21 & 11/22 Weekend Daytime Service (10am-9pm):\nHOB-WTC 20m; NWK-WTC, JSQ-33 & HOB-33 10m.")]
        ),
        Alert(
            id: "2851997334241592",
            kind: .elevator,
            title: "JSQ elevator between mezzanine and tracks 1 and 2 is temporarily out of service",
            updates: [("JSQ elevator between mezzanine and tracks 1 and 2 is temporarily out of service", "03:58 PM: PATH Journal Square elevator between mezzanine and tracks 1 and 2 (trains to 33 St and World Trade Center) is temporarily out of service. \n\nCall 800-234-PATH for access.  \n\nEstimated return to service date: 11-30-2026")]
        ),
        Alert(
            id: "2851997334216851",
            kind: .elevator,
            title: "JSQ elevator between mezzanine and tracks 3 and 4 is back in service",
            updates: [("JSQ elevator between mezzanine and tracks 3 and 4 is back in service", "04:01 PM: PATH Journal Square elevator between mezzanine and tracks 3 and 4 (trains to Newark Penn Station) is back in service\n\nCall 800-234-PATH for access.")]
        ),
        Alert(
            id: "2851928614790769",
            kind: .elevator,
            title: "JSQ elevator between mezzanine and tracks 1 and 2 is temporarily out of service",
            updates: [("JSQ elevator between mezzanine and tracks 1 and 2 is temporarily out of service", "10:22 AM: PATH Journal Square elevator between mezzanine and tracks 1 and 2 (trains to 33 St and World Trade Center) is temporarily out of service. \n\nCall 800-234-PATH for access.  \n\n"), ("JSQ elevator between mezzanine and tracks 1 and 2 is back in service", "11:43 AM: PATH Journal Square elevator between mezzanine and tracks 1 and 2 (trains to 33 St and World Trade Center) is back in service.")]
        ),
        Alert(
            id: "2851997334261524",
            kind: .elevator,
            title: "33 St Station elevator is back in service",
            updates: [("33 St Station elevator is back in service", "10:26 AM: PATH 33 St elevator is back in service.")]
        ),
        Alert(
            id: "2859212879283471",
            kind: .plannedWork,
            title: "Debit/Credit Restored",
            updates: [("Debit/Credit Restored", "PATH’s debit and credit system is back online. Debit and credit purchases are available again. We apologize for the inconvenience this may have caused.")]
        ),
        Alert(
            id: "2860655988182952",
            kind: .elevator,
            title: "PATH Newport elevator between mezzanine and Platform A is temporarily out of service",
            updates: [("PATH Newport elevator between mezzanine and Platform A is temporarily out of service", "03:36 PM: PATH Newport elevator between mezzanine and Platform A (trains to 33 St and Hoboken) is temporarily out of service. We regret this inconvenience."), ("PATH Newport elevator between mezzanine and Platform A is back in service", "17:00:41: PATH Newport elevator between mezzanine and Platform A (trains to 33 St and Hoboken) is back in service.")]
        ),
        Alert(
            id: "2869555160416821",
            kind: .delay,
            title: "Mechanical Problem",
            updates: [("PATHAlert: Mechanical Problem", "03:57 PM: HOB-33 delayed. Crew reported mechanical problems on a train at HOB. NWK-WTC, JSQ-33, HOB-WTC running. Alternate Travel: https://www.panynj.gov/path_alt\n\n  \n\n\n\n"), ("PATHAlert Update: Mechanical Problem", "04:28 PM: HOB-33 delayed. Car equipment repairing train with a mechanical problem at HOB. NWK-WTC, JSQ-33, HOB-WTC running. Alternate Travel: https://www.panynj.gov/path_alt\n\n \n\n\n\n"), ("PATHAlert Update: Mechanical Problem", "04:57 PM: HOB-33 delayed. Car equipment repairing train with a mechanical problem at HOB. NWK-WTC, JSQ-33, HOB-WTC running. Alternate Travel: https://www.panynj.gov/path_alt\n\n \n\n\n\n"), ("PATHAlert Final Update: Mechanical Problem", "05:11 PM: HOB-33 resuming normal service. Crew resolved the earlier mechanical problem at HOB.\n\n  \n\n\n\n")]
        ),
        Alert(
            id: "2872097781114461",
            kind: .elevator,
            title: "JSQ elevator between mezzanine and tracks 1 and 2 is temporarily out of service",
            updates: [("JSQ elevator between mezzanine and tracks 1 and 2 is temporarily out of service", "09:26 AM: PATH Journal Square elevator between mezzanine and tracks 1 and 2 (trains to 33 St and World Trade Center) is temporarily out of service. \n\nCall 800-234-PATH for access.  \n\n"), ("JSQ elevator between mezzanine and tracks 1 and 2 is back in service", "09:36 AM: PATH Journal Square elevator between mezzanine and tracks 1 and 2 (trains to 33 St and World Trade Center) is back in service.")]
        ),
        Alert(
            id: "2861961658297242",
            kind: .elevator,
            title: "JSQ elevator between mezzanine and tracks 1 and 2 is temporarily out of service",
            updates: [("JSQ elevator between mezzanine and tracks 1 and 2 is temporarily out of service", "11:43 AM: PATH Journal Square elevator between mezzanine and tracks 1 and 2 (trains to 33 St and World Trade Center) is temporarily out of service. \n\nCall 800-234-PATH for access.  \n\n"), ("JSQ elevator between mezzanine and tracks 1 and 2 is back in service", "12:46 PM: PATH Journal Square elevator between mezzanine and tracks 1 and 2 (trains to 33 St and World Trade Center) is back in service.")]
        ),
        Alert(
            id: "2861961658299467",
            kind: .delay,
            title: "PAPD General Notification",
            updates: [("PATHAlert: PAPD Notification", "01:08 PM: PATHAlert: NWK-WTC delayed. PAPD responding to a reported incident at NWK. JSQ-33, HOB-WTC, HOB-33 running."), ("PATHAlert Final Update: PAPD Notification", "01:30 PM: PATHAlert Final Update: NWK-WTC resuming normal service. PAPD resolved the earlier investigation at NWK.")]
        ),
        Alert(
            id: "2867871533296714",
            kind: .other,
            title: "Weather Alert - Heavy Rain",
            updates: [("PATH Inclement Weather Advisory", "Heavy rain and high winds are in the forecast. PATH plans to run normal service throughout the storm. If you must travel, allow extra time. Use caution on station stairs and platforms. We'll issue alerts for any service updates. Download the RidePATH app.")]
        ),
        Alert(
            id: "2867871533297090",
            kind: .other,
            title: "Weather Alert - Heavy Rain",
            updates: [("PATH Inclement Weather Advisory", "Heavy rain and high winds are in the forecast. PATH plans to run normal service throughout the storm. If you must travel, allow extra time. Use caution on station stairs and platforms. We'll issue alerts for any service updates. Download the RidePATH app.")]
        ),
        Alert(
            id: "2867390496959510",
            kind: .elevator,
            title: "Hoboken and Exchange Place Elevators Severe Storm Shutdown",
            updates: [("Hoboken and Exchange Place Elevators Severe Storm Shutdown", "03:30 PM: As a precautionary measure, elevators at Hoboken and Exch Pl will be closed due to severe weather. HOB elevator closed 9am Thu 11/26-7am Fri 11/27. EXPL elevator closed 10am Thu 11/26-8am Fri 11/27. HBLR will cross-honor at HOB, NWPT, and EX PL.")]
        ),
        Alert(
            id: "2872097781128025",
            kind: .elevator,
            title: "Hoboken and Exchange Place Elevators Severe Storm Shutdown",
            updates: [("Hoboken and Exchange Place Elevators Severe Storm Shutdown", "05:30 PM: As a precautionary measure, elevators at HOB & EX PL will be closed due to severe weather. HOB closed 9a Thu 11/26-7a Fri 11/27. EXPL closed 10a Thu 11/26-8a Fri 11/27. HBLR will cross-honor riders who need elevator service at HOB, NWPT & EX PL.")]
        ),
        Alert(
            id: "2869555160487902",
            kind: .other,
            title: "Weather Alert - Heavy Rain",
            updates: [("PATH Inclement Weather Advisory", "Heavy rain and high winds are in the forecast. PATH plans to run normal service throughout the storm. If you must travel, allow extra time. Use caution on station stairs and platforms. We'll issue alerts for any service updates. Download the RidePATH app.")]
        ),
        Alert(
            id: "2867871533310684",
            kind: .other,
            title: "Newport - Single-Tracking Up",
            updates: [("PATHAlert Final Update: Trains at Newport once again departing from their normal tracks", "03:01 AM: Trains at Newport are once again departing from their normal tracks after an earlier service adjustment.")]
        ),
        Alert(
            id: "2869555160494919",
            kind: .other,
            title: "NWK-WTC trains resuming service from their normal tracks/platforms",
            updates: [("NWK-WTC trains resuming service from their normal tracks/platforms", "04:13 AM: Trains from Newark and Harrison are once again departing from their normal platforms/tracks after an earlier service adjustment. We apologize for any inconvenience this may have caused.")]
        ),
        Alert(
            id: "2867871533317139",
            kind: .elevator,
            title: "JSQ elevator between mezzanine and tracks 1 and 2 is temporarily out of service",
            updates: [("JSQ elevator between mezzanine and tracks 1 and 2 is temporarily out of service", "05:40 AM: PATH Journal Square elevator between mezzanine and tracks 1 and 2 (trains to 33 St and World Trade Center) is temporarily out of service. Call 800-234-PATH for access.")]
        ),
        Alert(
            id: "2867390496979941",
            kind: .other,
            title: "Thanksgiving Weekend Service Advisory - Thu 11/26",
            updates: [("Thanksgiving Service Schedule", "Thanksgiving Daytime Schedule: \n\nNWK-WTC 20min (6:30 AM-10:50 PM); JSQ-33 10min (9:40 AM-10 PM); HOB-33 10min (9:55 AM-9:15 PM); HOB-WTC 20min (9:45 AM-8:58 PM). \nNote: 9 St & 23 St open 24/7 until 11:59p Mon 11/30. \n\nSchedules: https://ow.ly/Jnn52000ZpS")]
        ),
        Alert(
            id: "2867871533317456",
            kind: .elevator,
            title: "PATHAlert - Hoboken & Exchange Place station elevator outages",
            updates: [("PATHAlert - Hoboken & Exchange Place station elevator outages", "The Hoboken elevator and Exchange Place station elevators 55 & 66 will be shut down to protect against coastal flooding from anticipated rain. HBLR will cross-honor PATH riders in need of elevator/ ADA access at HOB, EXPL, and NWPT station from 9am 11/26 - 8am 11/27.")]
        ),
        Alert(
            id: "2863336047858696",
            kind: .elevator,
            title: "Hoboken and Exchange Place Elevators Severe Storm Shutdown",
            updates: [("Hoboken and Exchange Place Elevators Severe Storm Shutdown", "06:15 AM: As a precautionary measure, elevators at HOB & EX PL will be closed due to severe weather. HOB closed 9a Thu 11/26-7a Fri 11/27. EXPL closed 10a Thu 11/26-8a Fri 11/27. HBLR will cross-honor riders who need elevator service at HOB, NWPT & EX PL.")]
        ),
        Alert(
            id: "2872097781147548",
            kind: .delay,
            title: "General Delays",
            updates: [("PATHAlert - NWK-WTC Delayed", "06:58 AM: NWK-WTC delayed. We apologize for the inconvenience."), ("PATHAlert Final Update - NWK-WTC Resuming Normal Service", "07:26 AM: NWK-WTC resuming normal service. We apologize for the inconvenience this may have caused.")]
        ),
        Alert(
            id: "2869555160505068",
            kind: .delay,
            title: "Network Communication Failure",
            updates: [("PATHAlert: Network Communication Failure", "07:12 AM: JSQ-33 via HOB delayed. Train experiencing network communication problems at JSQ.\n\nAlternate Travel: https://www.panynj.gov/path_alt"), ("PATHAlert Final Update: Network Communication Failure", "07:39 AM: JSQ-33 via HOB resuming normal service. The earlier network communication problem has been resolved at JSQ.\n\nAlternate Travel: https://www.panynj.gov/path_alt")]
        ),
        Alert(
            id: "2869555160505957",
            kind: .elevator,
            title: "Hoboken and Exchange Place Elevators Severe Storm Shutdown",
            updates: [("Hoboken and Exchange Place Elevators Severe Storm Shutdown", "08:00 AM: As a precautionary measure, elevators at HOB & EX PL will be closed due to severe weather. HOB closed 9a Thu 11/26-7a Fri 11/27. EXPL closed 10a Thu 11/26-8a Fri 11/27. HBLR will cross-honor riders who need elevator service at HOB, NWPT & EX PL.")]
        ),
        Alert(
            id: "2872097781165298",
            kind: .delay,
            title: "Track Condition",
            updates: [("PATHAlert Update: Track Condition", "10:18 PM: HOB-33 resuming with delays. Crews have corrected the discovered track condition at HOB. NWK-WTC, JSQ-33 via HOB  \n\n \nNJT Rail: HOB, NY Penn\n\nHBLR: HOB, NWPT, EXPL\n"), ("PATHAlert Final Update: Track Condition", "10:32 PM: HOB-33 resuming normal service. Crews have resolved the earlier track condition at HOB.\n\n \n\n\n\n")]
        ),
        Alert(
            id: "2861961658346433",
            kind: .delay,
            title: "General Delays",
            updates: [("PATHAlert - NWK-WTC Delayed", "10:28 PM: NWK-WTC delayed. Allow extra travel time. We apologize for the inconvenience."), ("PATHAlert Final Update - NWK-WTC Resuming Normal Service", "10:37 PM: NWK-WTC resuming normal service. We apologize for the inconvenience this may have caused.")]
        ),
        Alert(
            id: "2867871533341966",
            kind: .other,
            title: "NWK-WTC Service Update - Newark and Harrison track/platform changes",
            updates: [("NWK-WTC Service Update - Newark and Harrison track/platform changes", "11:32 PM: Service to/from Newark runs from Platform B (next to Track 1) and Platform C (next to Track 2), and service to/from Harrison runs from WTC-bound track to accommodate construction. We'll issue an update when trains resume service from their normal tracks."), ("NWK-WTC trains resuming service from their normal tracks/platforms", "04:34 AM: Trains from Newark and Harrison are once again departing from their normal platforms/tracks after an earlier service adjustment. We apologize for any inconvenience this may have caused.")]
        ),
        Alert(
            id: "2872097781172214",
            kind: .delay,
            title: "Overnight Service Advisory",
            updates: [("Overnight trains subject to delays of up to 10 minutes", "12:00 AM: Overnight trains may leave up to 10 minutes late for construction, maintenance, police inspections, or other operational issues. We’re sorry for the inconvenience.")]
        ),
        Alert(
            id: "2869555160535607",
            kind: .elevator,
            title: "Hoboken and Exchange Place Elevators Severe Storm Shutdown",
            updates: [("Hoboken and Exchange Place Elevators Severe Storm Shutdown", "05:00 AM: As a precautionary measure, elevators at HOB & EX PL will be closed due to severe weather. HOB closed 9a Thu 11/26-7a Fri 11/27. EXPL closed 10a Thu 11/26-8a Fri 11/27. HBLR will cross-honor riders who need elevator service at HOB, NWPT & EX PL.")]
        ),
        Alert(
            id: "2867871533399332",
            kind: .other,
            title: "9 St and 23 St Overnight Advisory",
            updates: [("9 St Station and 23 St Station Open", "9 St and 23 St stations usually closed, will remain open. Closures resume 11:59pm Monday, November 30, 2026.")]
        ),
        Alert(
            id: "2863336047945745",
            kind: .delay,
            title: "Overnight Service Advisory",
            updates: [("Overnight trains subject to delays of up to 10 minutes", "12:00 AM: Overnight trains may leave up to 10 minutes late for construction, maintenance, police inspections, or other operational issues. We’re sorry for the inconvenience.")]
        ),
        Alert(
            id: "2869555160589854",
            kind: .other,
            title: "Newport - Single-Tracking Down",
            updates: [("PATHAlert Final Update: Trains at Newport once again departing from their normal tracks", "03:39 AM: Trains at Newport are once again departing from their normal tracks after an earlier service adjustment.")]
        ),
        Alert(
            id: "2867871533400567",
            kind: .other,
            title: "NWK-WTC trains resuming service from their normal tracks/platforms",
            updates: [("NWK-WTC trains resuming service from their normal tracks/platforms", "05:58 AM: Trains from Newark and Harrison are once again departing from their normal platforms/tracks after an earlier service adjustment. We apologize for any inconvenience this may have caused.")]
        ),
        Alert(
            id: "2869555160598475",
            kind: .plannedWork,
            title: "PATH Sun 11/29 Planned Weekend Service",
            updates: [("PATH Sun 11/29 Planned Weekend Service", "Sunday 11/29 Weekend Daytime Service (10am-9pm):\nHOB-WTC 20m; NWK-WTC, JSQ-33 & HOB-33 10m.")]
        ),
        Alert(
            id: "2863336047954461",
            kind: .other,
            title: "Avenue Single-Tracking Down",
            updates: [("14 St and 23 St Service Update - Resuming Normal Service", "08:03 AM: Trains from 14 St and 23 St are once again departing from their normal tracks after an earlier service adjustment.")]
        ),
        Alert(
            id: "2863336047959177",
            kind: .plannedWork,
            title: "PATH Sun 11/29 Planned Weekend Service",
            updates: [("PATH Sun 11/29 Planned Weekend Service", "Sunday 11/29 Weekend Daytime Service (10am-9pm):\nHOB-WTC 20m; NWK-WTC, JSQ-33 & HOB-33 10m.")]
        ),
        Alert(
            id: "2867390497046155",
            kind: .elevator,
            title: "JSQ elevator between mezzanine and tracks 1 and 2 is back in service",
            updates: [("JSQ elevator between mezzanine and tracks 1 and 2 is back in service", "06:21 PM: PATH Journal Square elevator between mezzanine and tracks 1 and 2 (trains to 33 St and World Trade Center) is back in service.")]
        ),
        Alert(
            id: "2861961658429254",
            kind: .delay,
            title: "Track Condition",
            updates: [("PATHAlert: Track Condition", "06:31 PM: NWK-WTC delayed. Crew reported a track condition at JSQ, Grove St.  \n\n\n\n"), ("PATHAlert Final Update: Track Condition", "06:54 PM: NWK-WTC resuming normal service. Crews have resolved the earlier track condition at JSQ, Grove St.\n\n \n\n\n\n")]
        ),
        Alert(
            id: "2872097781274932",
            kind: .delay,
            title: "Mechanical Problem",
            updates: [("PATHAlert: Mechanical Problem", "08:57 AM: JSQ-33 delayed. Crew reported mechanical problems on a train at JSQ.\n\nAlternate Travel: https://www.panynj.gov/path_alt\n\n  \n\n\n\n"), ("PATHAlert Update: Mechanical Problem", "09:27 AM: JSQ-33 delayed. Crew working to resolve a train with a mechanical problem at JSQ.\n\nAlternate Travel: https://www.panynj.gov/path_alt\n\n \n\n\n\n"), ("PATHAlert Final Update: Mechanical Problem", "09:45 AM: JSQ-33 resuming normal service. Crew resolved the earlier mechanical problem at JSQ.\n\n  \n\n\n\n")]
        ),
        Alert(
            id: "2867871533491189",
            kind: .other,
            title: "9 St and 23 St Overnight Advisory",
            updates: [("9 St Station and 23 St Station Overnight Advisory", "9 St and 23 St stations close every night from about 11:59 PM to 5:00 AM for maintenance and cleaning. Please use Christopher St, 14 St, or 33 St stations instead.")]
        ),
        Alert(
            id: "2863336048044484",
            kind: .plannedWork,
            title: "PATHAlert: Debit/Credit/ Cash Outage",
            updates: [("PATHAlert: Debit/Credit/ Cash Outage", "PATH's debit/credit/cash payment for station TAPP vending machines will be out of service from 12-01, 11:00pm to 12-02, 1:00am due to network maintenance. Please use your contactless debit/credit card at Total Access PATH Payment (TAPP) turnstiles or use cash for fare purchases.")]
        ),
        Alert(
            id: "2869555160691601",
            kind: .delay,
            title: "Overnight Service Advisory",
            updates: [("Overnight trains subject to delays of up to 10 minutes", "12:00 AM: Overnight trains may leave up to 10 minutes late for construction, maintenance, police inspections, or other operational issues. We’re sorry for the inconvenience.")]
        ),
        Alert(
            id: "2872097781336152",
            kind: .other,
            title: "Newport - Single-Tracking Down",
            updates: [("PATHAlert Final Update: Trains at Newport once again departing from their normal tracks", "04:30 AM: Trains at Newport are once again departing from their normal tracks after an earlier service adjustment.")]
        ),
        Alert(
            id: "2861961658506167",
            kind: .other,
            title: "NWK-WTC Service Update - Resuming Normal Service",
            updates: [("NWK-WTC Service Update - Resuming Normal Service", "04:30 AM: Trains from Newark and Harrison stations are once again departing from their normal tracks after an earlier service adjustment. We apologize for any inconvenience this may have caused.")]
        ),
        Alert(
            id: "2872097781336639",
            kind: .other,
            title: "14 St Overnight Advisory - Single-Tracking Up",
            updates: [("PATHAlert Final Update: 14 St - Trains once again departing from their normal tracks", "04:58 AM: Trains from 14 St are once again departing from their normal tracks after an earlier service adjustment.")]
        ),
        Alert(
            id: "2863336048059161",
            kind: .elevator,
            title: "JSQ elevator between mezzanine and tracks 1 and 2 is temporarily out of service",
            updates: [("JSQ elevator between mezzanine and tracks 1 and 2 is temporarily out of service", "09:57 AM: PATH Journal Square elevator between mezzanine and tracks 1 and 2 (trains to 33 St and World Trade Center) is temporarily out of service. Call 800-234-PATH for access.")]
        ),
        Alert(
            id: "2869555160716423",
            kind: .other,
            title: "Mechanical Problem",
            updates: [("PATHAlert Final Update: Mechanical Problem", "04:57 PM: NWK-WTC resuming normal service. Crew resolved the earlier mechanical problem at WTC.\n\n  \n\n\n\n")]
        ),
        Alert(
            id: "2872097781371351",
            kind: .other,
            title: "9 St and 23 St Overnight Advisory",
            updates: [("9 St Station and 23 St Station Overnight Advisory", "9 St and 23 St stations close every night from about 11:59 PM to 5:00 AM for maintenance and cleaning. Please use Christopher St, 14 St, or 33 St stations instead.")]
        ),
        Alert(
            id: "2867390497191797",
            kind: .other,
            title: "NWK-WTC Service Update - Newark and Harrison track/platform changes",
            updates: [("NWK-WTC Service Update - Newark and Harrison track/platform changes", "11:22 PM: Service to/from Newark runs from Platform B (next to Track 1) and Platform C (next to Track 2), and service to/from Harrison runs from WTC-bound track to accommodate construction. We'll issue an update when trains resume service from their normal tracks.")]
        ),
        Alert(
            id: "2867871533530306",
            kind: .delay,
            title: "Overnight Service Advisory",
            updates: [("Overnight trains subject to delays of up to 10 minutes", "12:00 AM: Overnight trains may leave up to 10 minutes late for construction, maintenance, police inspections, or other operational issues. We’re sorry for the inconvenience.")]
        ),
        Alert(
            id: "2863336048083394",
            kind: .other,
            title: "Newport - Single-Tracking Down",
            updates: [("PATHAlert: All service at Newport temporarily runs from JSQ-bound track", "12:10 AM: All service at Newport temporarily runs from JSQ-bound track. We will issue an update when trains resume service from their normal tracks.")]
        ),
        Alert(
            id: "2861961658545133",
            kind: .delay,
            title: "PAPD General Notification",
            updates: [("PATHAlert: PAPD Notification", "02:40 AM: PATHAlert: NWK-WTC delayed. PAPD responding to a reported incident at WTC. JSQ-33 via HOB running.")]
        ),
        Alert(
            id: "2869555160737403",
            kind: .delay,
            title: "Mechanical Problem",
            updates: [("PATHAlert: Mechanical Problem", "07:25 AM: NWK-WTC delayed. Crew reported mechanical problems on a train at NWK. JSQ-33, HOB-WTC, HOB-33 running.. \n\n  \n\n\n\n")]
        ),
        Alert(
            id: "2872097781383839",
            kind: .delay,
            title: "Mechanical Problem",
            updates: [("PATHAlert Update: Mechanical Problem", "07:55 AM: NWK-WTC delays continue. Crew investigating a train with a mechanical problem at NWK. JSQ-33, HOB-WTC, HOB-33 running. \n\n \n\n\n\n"), ("PATHAlert Final Update: Mechanical Problem", "08:04 AM: NWK-WTC resuming normal service. Crew resolved the earlier mechanical problem at NWK.\n\n  \n\n\n\n")]
        ),
        Alert(
            id: "2867871533539838",
            kind: .delay,
            title: "Mechanical Problem",
            updates: [("PATHAlert: Mechanical Problem", "08:28 AM: JSQ-33 delayed. Crew reported mechanical problems on a train at JSQ.  \n\n  \n\n\n\n"), ("PATHAlert Update: Mechanical Problem", "08:52 AM: JSQ-33 delayed. Crew investigating a train with a mechanical problem at JSQ. \n\n \n\n\n\n"), ("PATHAlert Final Update: Mechanical Problem", "09:11 AM: JSQ-33 resuming normal service. Crew resolved the earlier mechanical problem at JSQ.\n\n  \n\n\n\n")]
        ),
        Alert(
            id: "2872097781387077",
            kind: .other,
            title: "Track Condition",
            updates: [("PATHAlert Final Update: Track Condition", "11:27 AM: NWK-WTC resuming normal service. Crews have resolved the earlier track condition at JSQ.\n\n \n\n\n\n")]
        ),
        Alert(
            id: "2861961658561740",
            kind: .delay,
            title: "PAPD General Notification",
            updates: [("PATHAlert: PAPD Notification", "03:06 PM: NWK-WTC delayed. PAPD responding to a reported incident at NWK. JSQ-33, HOB-WTC, HOB-33 running."), ("PATHAlert Final Update: PAPD Notification", "03:33 PM:NWK-WTC resuming normal service. PAPD resolved the earlier investigation at NWK.")]
        ),
        Alert(
            id: "2883573933684529",
            kind: .other,
            title: "9 St and 23 St Overnight Advisory",
            updates: [("9 St Station and 23 St Station Overnight Advisory", "9 St and 23 St stations close every night from about 11:59 PM to 5:00 AM for maintenance and cleaning. Please use Christopher St, 14 St, or 33 St stations instead.")]
        ),
        Alert(
            id: "2893572617545934",
            kind: .delay,
            title: "Overnight Service Advisory",
            updates: [("Overnight trains subject to delays of up to 10 minutes", "12:00 AM: Overnight trains may leave up to 10 minutes late for construction, maintenance, police inspections, or other operational issues. We’re sorry for the inconvenience.")]
        ),
        Alert(
            id: "2883573933687859",
            kind: .other,
            title: "Newport - Single-Tracking Up",
            updates: [("PATHAlert: All service at Newport temporarily runs from 33 St-bound track", "12:09 AM: All service at Newport temporarily runs from 33 St-bound track. We will issue an update when trains resume service from their normal tracks.")]
        ),
        Alert(
            id: "2892266947487698",
            kind: .other,
            title: "NWK-WTC trains resuming service from their normal tracks/platforms",
            updates: [("NWK-WTC trains resuming service from their normal tracks/platforms", "04:18 AM: Trains from Newark and Harrison are once again departing from their normal platforms/tracks after an earlier service adjustment. We apologize for any inconvenience this may have caused.")]
        ),
        Alert(
            id: "2891098716384851",
            kind: .other,
            title: "Newport - Single-Tracking Down",
            updates: [("PATHAlert Final Update: Trains at Newport once again departing from their normal tracks", "04:34 AM: Trains at Newport are once again departing from their normal tracks after an earlier service adjustment.")]
        ),
        Alert(
            id: "2893572617546448",
            kind: .other,
            title: "14 St Overnight Advisory - Single-Tracking Up",
            updates: [("PATHAlert Final Update: 14 St - Trains once again departing from their normal tracks", "04:36 AM: Trains from 14 St are once again departing from their normal tracks after an earlier service adjustment.")]
        ),
        Alert(
            id: "2892266947500809",
            kind: .delay,
            title: "Signal Problem",
            updates: [("PATHAlert: Signal Problem", "09:19 AM: NWK-WTC delayed. Dispatch has reported signal problem between HAR, JSQ.\n\nAlternate Travel: https://www.panynj.gov/path_alt"), ("PATHAlert Final Update: Signal Problems", "09:37 AM: NWK-WTC resuming normal service. The earlier signal problem has been resolved.")]
        ),
        Alert(
            id: "2892232587764148",
            kind: .other,
            title: "Restroom / Restrooms - Bathroom/Bathrooms Closure",
            updates: [("Women's restroom at WTC temporarily out of service", "11:54 AM: Women's restroom at WTC temporarily out of service. Add'l restrooms within Oculus. https://www.explorewtc.com/en/local/plan-your-visit/restrooms-hours---other-services.html We appreciate your understanding as we work to resolve this issue."), ("Women's restroom at WTC reopened", "12:15 PM: Women's restroom at WTC reopened.")]
        ),
        Alert(
            id: "2891098716414636",
            kind: .plannedWork,
            title: "PATH Sat 12/5 & Sun 12/6 Planned Service",
            updates: [("PATH Sat 12/5 & Sun 12/6 Planned Service", "12/5 & 12/6 Weekend Daytime Service:\nNWK-WTC 10m (6:30am-10:50pm); HOB-WTC 20m; JSQ-33 & HOB-33 10m (10am-9pm).")]
        ),
        Alert(
            id: "2892370026750583",
            kind: .other,
            title: "Scheduled Hackensack River Bridge Lift (2 lifts)-Drop Downs",
            updates: [("Two Hack River Bridge Lifts Scheduled For Sat 12-05-2026", "Mandatory Hack River Bridge lifts scheduled Sat 12-05-2026: 1st lift: 7:30am-8:30am, 2nd lift: 8:30am-9:30am. Times subject to change. \n\n- Possible NWK-WTC impacts in both directions. \n- Please allow extra travel time.")]
        ),
        Alert(
            id: "2892370026748264",
            kind: .other,
            title: "Avenue Single-Tracking Down",
            updates: [("14 St and 23 St Service Update - Resuming Normal Service", "08:34 AM: Trains from 14 St and 23 St are once again departing from their normal tracks after an earlier service adjustment.")]
        ),
        Alert(
            id: "2892370026755988",
            kind: .plannedWork,
            title: "PATH Sat 12/5 & Sun 12/6 Planned Service",
            updates: [("PATH Sat 12/5 & Sun 12/6 Planned Service", "12/5 & 12/6 Weekend Daytime Service:\nNWK-WTC 20m (6:30am-10:50pm); HOB-WTC 20m; JSQ-33 & HOB-33 10m (10am-9pm).")]
        ),
        Alert(
            id: "2892232587797334",
            kind: .plannedWork,
            title: "PATH Sat 12/5 & Sun 12/6 Planned Service",
            updates: [("PATH Sat 12/5 & Sun 12/6 Planned Service", "12/5 & 12/6 Weekend Daytime Service:\nNWK-WTC 10m (6:30am-10:50pm); HOB-WTC 20m; JSQ-33 & HOB-33 10m (10am-9pm).")]
        ),
        Alert(
            id: "2891098716438240",
            kind: .delay,
            title: "Mechanical Problem",
            updates: [("PATHAlert: Mechanical Problem", "02:14 PM: NWK-WTC delayed. Crew reported mechanical problems on a train at NWK. \n  \n\n\n\n"), ("PATHAlert Final Update: Mechanical Problem", "02:35 PM: NWK-WTC resuming normal service. Crew resolved the earlier mechanical problem at NWK.\n\n  \n\n\n\n")]
        ),
        Alert(
            id: "2883573933743202",
            kind: .other,
            title: "Emergency Response Drill - 12/6/2026 - 9S - 14S",
            updates: [("Emergency Response Drill -  9 St & 14 St stations, Sunday, Dec 6, 3-9am", "9 St Station closed Sun, Dec 6, 3-9 AM, for an emergency response drill conducted by the Port Authority and FDNY. Fire and rescue vehicles will be present at street level near both 9 St and 14 St stations. Train schedules are unaffected. 14 St remains open; all trains are on the NJ-bound track.")]
        ),
        Alert(
            id: "2892370026772028",
            kind: .other,
            title: "9 St and 23 St Overnight Advisory",
            updates: [("9 St Station and 23 St Station Overnight Advisory", "9 St and 23 St stations close every night from about 11:59 PM to 5:00 AM for maintenance and cleaning. Please use Christopher St, 14 St, or 33 St stations instead.")]
        ),
        Alert(
            id: "2892266947560098",
            kind: .other,
            title: "NWK-WTC Service Update - Newark and Harrison track/platform changes",
            updates: [("NWK-WTC Service Update - Newark and Harrison track/platform changes", "11:48 PM: Service to/from Newark runs from Platform B (next to Track 1) and Platform C (next to Track 2), and service to/from Harrison runs from WTC-bound track to accommodate construction. We'll issue an update when trains resume service from their normal tracks."), ("NWK-WTC trains resuming service from their normal tracks/platforms", "05:54 AM: Trains from Newark and Harrison are once again departing from their normal platforms/tracks after an earlier service adjustment. We apologize for any inconvenience this may have caused.")]
        ),
        Alert(
            id: "2883573933757607",
            kind: .delay,
            title: "Overnight Service Advisory",
            updates: [("Overnight trains subject to delays of up to 10 minutes", "12:00 AM: Overnight trains may leave up to 10 minutes late for construction, maintenance, police inspections, or other operational issues. We’re sorry for the inconvenience.")]
        ),
        Alert(
            id: "2892232587816160",
            kind: .other,
            title: "Newport - Single-Tracking Down",
            updates: [("PATHAlert: All service at Newport temporarily runs from JSQ-bound track", "12:07 AM: All service at Newport temporarily runs from JSQ-bound track. We will issue an update when trains resume service from their normal tracks."), ("PATHAlert Final Update: Trains at Newport once again departing from their normal tracks", "05:22 AM: Trains at Newport are once again departing from their normal tracks after an earlier service adjustment.")]
        ),
        Alert(
            id: "2892266947564922",
            kind: .other,
            title: "14 St Overnight Advisory - Single-Tracking Down",
            updates: [("All 14 St Overnight Service Runs From NJ-Bound Track", "03:06 AM: All service at 14 St operates from the New Jersey bound track until 5am. The entrances to the New Jersey bound track are on the west side of 6 Av.")]
        ),
        Alert(
            id: "2883573933764213",
            kind: .other,
            title: "Avenue Single-Tracking Down",
            updates: [("All 14 St and 23 St Service Temporarily Running From NJ-Bound Track", "04:45 AM: All 14 St and 23 St service temporarily running from NJ track. We will issue an update when trains resume service from their normal tracks.")]
        ),
        Alert(
            id: "2892370026781858",
            kind: .other,
            title: "Emergency Response Drill - 12/6/2026 - 9S - 14S",
            updates: [("Emergency Response Drill -  9 St & 14 St stations, Sunday, Dec 6, 3-9am", "9 St Station closed Sun, Dec 6, 3-9 AM, for an emergency response drill conducted by the Port Authority and FDNY. Fire and rescue vehicles will be present at street level near both 9 St and 14 St stations. Train schedules are unaffected. 14 St remains open; all trains are on the NJ-bound track.")]
        ),
        Alert(
            id: "2891098716447100",
            kind: .elevator,
            title: "PATH Grove Street vertical lift between mezzanine and platform is temporarily out of service",
            updates: [("PATH Grove Street vertical lift between mezzanine and platform is temporarily out of service", "05:00 AM: PATH Grove Street vertical lift between mezzanine and platform is temporarily out of service. We regret this inconvenience.")]
        ),
        Alert(
            id: "2891098716462271",
            kind: .plannedWork,
            title: "PATH Sat 12/5 & Sun 12/6 Planned Service",
            updates: [("PATH Sat 12/5 & Sun 12/6 Planned Service", "12/5 & 12/6 Weekend Daytime Service:\nNWK-WTC 10m (6:30am-10:50pm); HOB-WTC 20m; JSQ-33 & HOB-33 10m (10am-9pm).")]
        ),
        Alert(
            id: "2897077311012381",
            kind: .other,
            title: "9 St and 23 St Overnight Advisory",
            updates: [("9 St Station and 23 St Station Overnight Advisory", "9 St and 23 St stations close every night from about 11:59 PM to 5:00 AM for maintenance and cleaning. Please use Christopher St, 14 St, or 33 St stations instead.")]
        ),
        Alert(
            id: "2897042951269775",
            kind: .delay,
            title: "Overnight Service Advisory",
            updates: [("Overnight trains subject to delays of up to 10 minutes", "12:00 AM: Overnight trains may leave up to 10 minutes late for construction, maintenance, police inspections, or other operational issues. We’re sorry for the inconvenience.")]
        ),
        Alert(
            id: "2896905512330984",
            kind: .other,
            title: "Newport - Single-Tracking Down",
            updates: [("PATHAlert Final Update: Trains at Newport once again departing from their normal tracks", "04:24 AM: Trains at Newport are once again departing from their normal tracks after an earlier service adjustment.")]
        ),
        Alert(
            id: "2896836792858538",
            kind: .other,
            title: "14 St Overnight Advisory - Single-Tracking Up",
            updates: [("PATHAlert Final Update: 14 St - Trains once again departing from their normal tracks", "04:43 AM: Trains from 14 St are once again departing from their normal tracks after an earlier service adjustment.")]
        ),
        Alert(
            id: "2896836792856783",
            kind: .other,
            title: "NWK-WTC Service Update - Newark and Harrison track/platform changes",
            updates: [("NWK-WTC Service Update - Newark and Harrison track/platform changes", "05:04 AM: Service to/from Newark runs from Platform B (next to Track 1) and Platform C (next to Track 2), and service to/from Harrison runs from WTC-bound track to accommodate construction. We'll issue an update when trains resume service from their normal tracks."), ("NWK-WTC trains resuming service from their normal tracks/platforms", "06:01 AM: Trains from Newark and Harrison are once again departing from their normal platforms/tracks after an earlier service adjustment. We apologize for any inconvenience this may have caused.")]
        ),
        Alert(
            id: "2896871152594231",
            kind: .delay,
            title: "Signal Problem",
            updates: [("PATHAlert: Signal Problem", "06:36 AM: NWK-WTC delayed. Dispatch has reported signal problem at NWK. Alternate Travel: https://www.panynj.gov/path_alt"), ("PATHAlert Final Update: Signal Problems", "06:45 AM: NWK-WTC resuming normal service. The earlier signal problem has been resolved.")]
        ),
        Alert(
            id: "2897077311028298",
            kind: .elevator,
            title: "JSQ elevator between mezzanine and tracks 1 and 2 is temporarily out of service",
            updates: [("JSQ elevator between mezzanine and tracks 1 and 2 is temporarily out of service", "06:47 AM: PATH Journal Square elevator between mezzanine and tracks 1 and 2 (trains to 33 St and World Trade Center) is temporarily out of service. Call 800-234-PATH for access."), ("JSQ elevator between mezzanine and tracks 1 and 2 is back in service", "06:56 AM: PATH Journal Square elevator between mezzanine and tracks 1 and 2 (trains to 33 St and World Trade Center) is back in service.")]
        ),
        Alert(
            id: "2897077311031544",
            kind: .delay,
            title: "Medical Emergency",
            updates: [("PATHAlert: Medical Emergency", "08:51 AM: JSQ-33 delayed. Medical assistance has been requested after a report of a passenger medical emergency at 33 St. We apologize for the inconvenience. Alternate Travel: https://www.panynj.gov/path_alt"), ("PATHAlert Final Update: Medical Emergency", "09:10 AM: JSQ-33 resuming normal service. The earlier medical emergency has been resolved at 33 St.  We apologize for the inconvenience this may have caused.")]
        ),
        Alert(
            id: "2896836792874402",
            kind: .other,
            title: "Restroom / Restrooms - Bathroom/Bathrooms Closure",
            updates: [("All restrooms at WTC temporarily out of service", "09:18 AM: All restrooms at WTC temporarily out of service. Add'l restrooms within Oculus. https://www.explorewtc.com/en/local/plan-your-visit/restrooms-hours---other-services.html We appreciate your understanding as we work to resolve this issue.")]
        ),
    ]
}
