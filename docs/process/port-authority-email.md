# Asking the Port Authority about PATH's data

> **Related:** [App Store listing](app-store-listing.md) (Content Rights waits for the answer), [Data](../shared/data.md)

Written 2026-12-09. **A Gmail draft is ready, not sent yet**: the owner reviews and sends it. The draft has a TL;DR at the top, clickable links (the app page, the TestFlight link, PATH's Schedules and Maps page and the two feed addresses, all checked) and the owner's phone number for a call or text; the number is left out of this page on purpose. The owner decided to answer App Store Connect's Content Rights question only after the Port Authority replies, and to submit version 1.0 only then.

## Where to send it

Checked on panynj.gov on 2026-12-09:

| Route | Address | Use it for |
|---|---|---|
| **1. PATH's email (send here first)** | `PATHCommunity@panynj.gov` | The address PATH's [Contact Us](https://www.panynj.gov/path/en/contact-us.html) page gives "for all other PATH matters (non-TAPP)". It aims to answer in three to five business days. |
| 2. PATH's contact form | [panynj.gov › PATH contact form](https://www.panynj.gov/forms/af/port-authority/path-contact-us.html) | If the email gets no answer in two weeks. The comment box takes **1,000 characters**, so use the short version below. Answer "No" to "Are you writing about your fare card?". |
| 3. Media Relations | `press@panynj.gov`, 212-435-7777 | Not for the permission question. Only if PATH's team asks you to go through them, or around launch if you want them to know about the app. |
| 4. The Port Authority's Feedback Hotline | (212) 435-7000 | A last resort: leave a message asking who handles data use by outside apps. |

Phone 800 234-PATH is PATH's travel information line, not the right place for this.

## The email

**To:** `PATHCommunity@panynj.gov`
**Subject:** `Permission to use PATH schedules, live times and alerts in a free, independent iPhone app`

```
Hello PATH team,

I'm Samuel Folledo, a PATH rider and independent iPhone developer. I built PathGlance, a free app that shows the next PATH trains from your nearest station on the iPhone lock screen, so riders can see them without unlocking their phone. It is in public beta on TestFlight, and before I release it on the App Store I want to make sure the Port Authority is comfortable with how it uses PATH's information.

What the app reads, all from panynj.gov:
- The schedules on PATH's Schedules and Maps pages, about once a day. They are saved on the phone so times still show underground.
- The live arrival times (panynj.gov/bin/portauthority/ridepath.json) for the next train or two on each line.
- PATH's service alerts (panynj.gov/bin/portauthority/alerts), shown in the app and as a warning sign on the widget.
Each phone asks for live times and alerts about every 30 minutes, plus when the app is opened. Nothing about riders is sent anywhere: there are no accounts, no ads and no tracking, and the app is free.

How it presents itself:
- It says it is an independent app, not made, endorsed or supported by PATH or the Port Authority, in the app, on its website and in its App Store description.
- It uses the name "PATH" only to say which trains it shows. It does not use PATH's or the Port Authority's logos.
- It tells riders that times are estimates and to check the signs at the station.

My questions:
1. May I use PATH's public schedule, live arrival and alert information this way in a free App Store app?
2. Is there an official data feed, developer program or set of terms I should use instead? I'm glad to switch, add an attribution line, or ask less often.
3. Is there anything about the app's name, wording or look you would like me to change?

The app's page is https://samuelfolledo.com/apps/pathglance/ and I'm happy to send a TestFlight invitation or a short video.

Thank you for your time, and for running PATH.

Samuel Folledo
https://samuelfolledo.com/apps/pathglance/
```

Add your phone number under your name if you want them to be able to call.

## The short version (the contact form, under 1,000 characters)

```
Hello PATH team. I'm Samuel Folledo, a PATH rider and independent iPhone developer. I built PathGlance, a free app that shows the next PATH trains from your nearest station on the iPhone lock screen. Before releasing it on the App Store I'd like your permission for how it uses PATH's information: the schedules on panynj.gov (once a day, saved on the phone), the live arrival times and the service alerts (about every 30 minutes per phone). It has no accounts, ads or tracking, says it is independent and not endorsed by PATH or the Port Authority, and uses no PATH logos. May I use this public information this way, and is there an official feed or terms I should use instead? I'm glad to add attribution or change anything you'd like. App page: https://samuelfolledo.com/apps/pathglance/ Thank you, Samuel Folledo
```

## After a reply

- **A yes, or terms to follow:** answer Content Rights "Yes, … and I have the necessary rights", put one line about the reply in the App Review notes ("PATH's Community team confirmed by email on <date> that…"), keep the email, and submit.
- **A no, or conditions:** don't submit. Write down what they asked for and change the app first.
- **No reply in two weeks:** send the short version through the form, and note both dates here.
