//
//  Localization.swift
//  Patna Metro
//
//  In-app language switch (English / हिंदी). Works without restarting the app.
//  Usage:  L.s("home.title")   or   station.localizedName
//

import Foundation

enum AppLanguage: String, CaseIterable {
    case english = "en"
    case hindi = "hi"
    case maithili = "mai"
    case bhojpuri = "bho"
    case magahi = "mag"

    /// Name in its own script.
    var displayName: String {
        switch self {
        case .english:  return "English"
        case .hindi:    return "हिंदी"
        case .maithili: return "मैथिली"
        case .bhojpuri: return "भोजपुरी"
        case .magahi:   return "मगही"
        }
    }

    var englishName: String {
        switch self {
        case .english:  return "English"
        case .hindi:    return "Hindi"
        case .maithili: return "Maithili"
        case .bhojpuri: return "Bhojpuri"
        case .magahi:   return "Magahi"
        }
    }

    /// Short label for the language button.
    var shortCode: String {
        switch self {
        case .english:  return "EN"
        case .hindi:    return "हिं"
        case .maithili: return "मै"
        case .bhojpuri: return "भो"
        case .magahi:   return "मग"
        }
    }

    /// A sample sentence shown on the language picker.
    var sample: String {
        switch self {
        case .english:  return "Where do you want to go?"
        case .hindi:    return "आप कहाँ जाना चाहते हैं?"
        case .maithili: return "अहाँ कतय जाय चाहैत छी?"
        case .bhojpuri: return "रउआ कहाँ जाए के चाहत बानी?"
        case .magahi:   return "अपने कहाँ जाय ला चाहऽ ही?"
        }
    }

    var locale: Locale { Locale(identifier: self == .english ? "en_IN" : "hi_IN") }
}

extension Notification.Name {
    static let languageDidChange = Notification.Name("PatnaMetro.languageDidChange")
}

final class LanguageManager {
    static let shared = LanguageManager()

    private let key = "PatnaMetro.language"
    private let chosenKey = "PatnaMetro.languageChosen"

    var current: AppLanguage {
        get { AppLanguage(rawValue: UserDefaults.standard.string(forKey: key) ?? "") ?? .english }
        set {
            guard newValue != current else { return }
            UserDefaults.standard.set(newValue.rawValue, forKey: key)
            NotificationCenter.default.post(name: .languageDidChange, object: nil)
        }
    }

    /// True for every language written in Devanagari (Hindi, Maithili, Bhojpuri, Magahi).
    /// Station and place names then use their Devanagari form.
    var isHindi: Bool { current != .english }

    /// True after the user picked a language on the first-launch screen.
    var hasChosenLanguage: Bool {
        get { UserDefaults.standard.bool(forKey: chosenKey) }
        set { UserDefaults.standard.set(newValue, forKey: chosenKey) }
    }

    func toggle() { current = isHindi ? .english : .hindi }
}

// MARK: - Strings

enum L {
    /// Localized string for a key. Missing keys return the key (easy to spot).
    static func s(_ key: String) -> String {
        let language = LanguageManager.shared.current
        // Maithili / Bhojpuri / Magahi: own text where we have it, else Hindi.
        if let own = overrides[language]?[key] { return own }
        guard let pair = table[key] else { return key }
        return language == .english ? pair.0 : pair.1
    }

    /// Localized string with %@ / %d arguments.
    static func f(_ key: String, _ args: CVarArg...) -> String {
        String(format: s(key), arguments: args)
    }

    // (English, Hindi)
    private static let table: [String: (String, String)] = [
        // Common
        "app.name": ("Patna Metro", "पटना मेट्रो"),
        "common.ok": ("OK", "ठीक है"),
        "common.cancel": ("Cancel", "रद्द करें"),
        "common.close": ("Close", "बंद करें"),
        "common.seeAll": ("See all", "सभी देखें"),
        "common.min": ("min", "मिनट"),
        "common.stops": ("stops", "स्टॉप"),
        "common.stop": ("stop", "स्टॉप"),
        "common.change": ("change", "बदलाव"),
        "common.changes": ("changes", "बदलाव"),
        "common.direct": ("Direct", "सीधा"),
        "common.estFare": ("est. fare", "अनुमानित किराया"),
        "common.fare": ("fare", "किराया"),
        "common.error": ("Something went wrong", "कुछ गड़बड़ हो गई"),
        "common.estShort": ("(est.)", "(अनुमान)"),
        "data.bundled": ("Offline data (built into app)", "ऑफ़लाइन डेटा (ऐप में)"),
        "data.cache": ("Saved data · %@", "सेव डेटा · %@"),
        "data.live": ("Live · updated %@", "लाइव · अपडेट %@"),

        // Splash / language
        "splash.tagline": ("Plan trips, check fares and find your station — even offline.", "यात्रा प्लान करें, किराया देखें और नज़दीकी स्टेशन खोजें — बिना इंटरनेट भी।"),
        "lang.title": ("Choose your language", "अपनी भाषा चुनें"),
        "lang.subtitle": ("You can change this any time in Settings.", "आप इसे कभी भी सेटिंग्स में बदल सकते हैं।"),
        "lang.note": ("Station names are always shown in both English and Hindi.", "स्टेशन के नाम हमेशा अंग्रेज़ी और हिंदी दोनों में दिखेंगे।"),
        "lang.continue": ("Continue", "आगे बढ़ें"),

        // Tabs
        "tab.home": ("Home", "होम"),
        "tab.plan": ("Plan", "यात्रा"),
        "tab.map": ("Map", "मैप"),
        "tab.stations": ("Stations", "स्टेशन"),
        "tab.settings": ("Settings", "सेटिंग्स"),

        // Home
        "home.morning": ("Good morning", "सुप्रभात"),
        "home.afternoon": ("Good afternoon", "नमस्कार"),
        "home.evening": ("Good evening", "शुभ संध्या"),
        "home.where": ("Where do you want to go?", "आप कहाँ जाना चाहते हैं?"),
        "home.quick.plan": ("Plan route", "रूट प्लान"),
        "home.quick.map": ("Metro map", "मेट्रो मैप"),
        "home.quick.stations": ("Stations", "स्टेशन"),
        "home.quick.nearest": ("Nearest", "नज़दीकी"),
        "home.recent": ("Recent trips", "हाल की यात्राएँ"),
        "home.recent.empty": ("Your trips will appear here", "आपकी यात्राएँ यहाँ दिखेंगी"),
        "home.lineStatus": ("Line status", "लाइन की स्थिति"),
        "home.partlyOpen": ("Partly open", "आंशिक चालू"),
        "home.allOpen": ("Open", "चालू"),
        "home.underConstruction": ("Coming soon", "जल्द"),
        "home.stationsOpen": ("%d of %d stations open", "%2$d में से %1$d स्टेशन चालू"),
        "home.fares": ("Fares", "किराया"),
        "home.fareNote": ("1 station ₹15 · 2 stations ₹30", "1 स्टेशन ₹15 · 2 स्टेशन ₹30"),
        "home.timings": ("Timings", "समय"),
        "home.frequency": ("Every ~%d min, all days", "हर ~%d मिनट, सभी दिन"),
        "home.updates": ("Metro updates", "मेट्रो अपडेट"),
        "home.update1.title": ("Priority corridor running", "प्राथमिक कॉरिडोर चालू"),
        "home.update1.text": ("New ISBT to Bhoothnath, 4.3 km", "न्यू आईएसबीटी से भूतनाथ तक 4.3 किमी"),
        "home.update2.title": ("More stations coming", "अगले स्टेशन जल्द"),
        "home.update2.text": ("The app updates automatically as they open", "खुलते ही ऐप अपने-आप अपडेट होगा"),
        "status.running": ("Metro running · every ~%d min", "मेट्रो चालू · हर ~%d मिनट"),
        "status.closed": ("Metro closed · runs %@", "मेट्रो बंद · समय %@"),

        // Banners
        "banner.launch.chip": ("Now open", "अभी चालू"),
        "banner.launch.title": ("Patna Metro is here", "पटना मेट्रो आ गई"),
        "banner.launch.text": ("Blue Line: New ISBT · Zero Mile · Bhoothnath", "ब्लू लाइन: न्यू आईएसबीटी · जीरो माइल · भूतनाथ"),
        "banner.golghar.chip": ("Explore Patna", "पटना घूमें"),
        "banner.golghar.title": ("Golghar & Gandhi Maidan", "गोलघर और गांधी मैदान"),
        "banner.golghar.text": ("Nearest station: Gandhi Maidan (Blue Line)", "नज़दीकी स्टेशन: गांधी मैदान (ब्लू लाइन)"),
        "banner.buddha.chip": ("Explore Patna", "पटना घूमें"),
        "banner.buddha.title": ("Buddha Smriti Park", "बुद्ध स्मृति पार्क"),
        "banner.buddha.text": ("Right next to Patna Junction", "पटना जंक्शन के बिल्कुल पास"),
        "banner.zoo.chip": ("Family day out", "परिवार के साथ"),
        "banner.zoo.title": ("Visit Patna Zoo", "पटना चिड़ियाघर घूमें"),
        "banner.zoo.text": ("Patna Zoo station on the Red Line", "रेड लाइन पर चिड़ियाघर स्टेशन"),
        "banner.ganga.chip": ("Tickets", "टिकट"),
        "banner.ganga.title": ("Fares from just ₹15", "किराया सिर्फ़ ₹15 से"),
        "banner.ganga.text": ("Pay with QR ticket, smart card or UPI", "QR टिकट, स्मार्ट कार्ड या UPI से भुगतान"),

        // V2: tabs, home, explore, place, line
        "tab.explore": ("Explore", "घूमें"),
        "home.lines": ("Metro lines", "मेट्रो लाइनें"),
        "home.explore": ("Explore Patna", "पटना घूमें"),
        "home.visit": ("Places to visit", "घूमने की जगहें"),
        "home.food": ("Food & shopping", "खाना और शॉपिंग"),
        "home.quick.plan.sub": ("Time, stops & fare", "समय और किराया"),
        "home.quick.map.sub": ("Both lines at a glance", "दोनों लाइनें एक नज़र में"),
        "home.quick.stations.sub": ("All %d stations", "सभी %d स्टेशन"),
        "home.quick.nearest.title": ("Nearest station", "नज़दीकी स्टेशन"),
        "home.quick.nearest.sub": ("From your location", "आपकी लोकेशन से"),
        "home.lineCount": ("%d stations · %d open", "%d स्टेशन · %d चालू"),
        "home.lineSoon": ("%d stations · coming soon", "%d स्टेशन · जल्द"),
        "slide.places.chip": ("Top places", "टॉप जगहें"),
        "slide.places.title": ("Famous places in Patna", "पटना की मशहूर जगहें"),
        "slide.places.text": ("Golghar, museums & more", "गोलघर, म्यूज़ियम और भी"),
        "slide.parking.chip": ("Parking", "पार्किंग"),
        "slide.parking.title": ("Find parking", "पार्किंग खोजें"),
        "slide.parking.text": ("At stations & near you", "स्टेशन और आपके पास"),
        "slide.food.chip": ("Food", "खाना"),
        "slide.food.title": ("Taste of Bihar", "बिहार का स्वाद"),
        "slide.food.text": ("Litti chokha, khaja & more", "लिट्टी चोखा, खाजा और भी"),
        "slide.shop.chip": ("Shopping", "शॉपिंग"),
        "slide.shop.title": ("Shopping spots", "शॉपिंग की जगहें"),
        "slide.shop.text": ("Maurya Lok, Boring Road", "मौर्यलोक, बोरिंग रोड"),
        "slide.metro.chip": ("Metro", "मेट्रो"),
        "slide.metro.title": ("Patna Metro map", "पटना मेट्रो मैप"),
        "slide.metro.text": ("Both lines, every station", "दोनों लाइनें, सभी स्टेशन"),
        "explore.title": ("Explore Patna", "पटना घूमें"),
        "explore.search": ("Search places", "जगह खोजें"),
        "explore.cat.tourist": ("Places", "घूमने की जगह"),
        "explore.cat.food": ("Food", "खाना"),
        "explore.cat.shopping": ("Shopping", "शॉपिंग"),
        "explore.cat.parking": ("Parking", "पार्किंग"),
        "explore.count": ("%d places", "%d जगहें"),
        "explore.parkNear": ("Find parking near me", "मेरे पास पार्किंग खोजें"),
        "explore.parkNear.sub": ("Opens Apple Maps", "Apple Maps में खुलेगा"),
        "explore.manyPlaces": ("Many places", "कई जगह"),
        "explore.empty": ("No places found", "कोई जगह नहीं मिली"),
        "place.timings": ("Timings", "समय"),
        "place.entry": ("Entry", "टिकट"),
        "place.bestTime": ("Best time", "सबसे अच्छा समय"),
        "place.duration": ("Time needed", "कितना समय"),
        "place.nearest": ("Nearest metro", "नज़दीकी मेट्रो"),
        "place.walk": ("~%@ · ~%d min walk", "~%@ · ~%d मिनट पैदल"),
        "place.planMetro": ("Plan metro route to here", "यहाँ तक मेट्रो रूट देखें"),
        "place.directions": ("Directions", "रास्ता देखें"),
        "place.share": ("Share", "शेयर"),
        "place.nearby": ("Nearby", "आस-पास"),
        "place.save": ("Save place", "जगह सेव करें"),
        "place.sampleNote": ("Timings and fees can change. Please check before you go.", "समय और टिकट बदल सकते हैं। जाने से पहले जाँच लें।"),
        "line.stations": ("stations", "स्टेशन"),
        "line.openNow": ("open now", "अभी चालू"),
        "line.interchanges": ("interchanges", "इंटरचेंज"),
        "line.nearby": ("Nearby: %@", "पास में: %@"),
        "lang.choose": ("Choose your language", "अपनी भाषा चुनें"),
        "lang.reviewNote": ("Change any time in Settings", "सेटिंग्स में कभी भी बदल सकते हैं"),

        // Planner
        "plan.title": ("Plan your journey", "यात्रा प्लान करें"),
        "plan.from": ("From", "कहाँ से"),
        "plan.to": ("To", "कहाँ तक"),
        "plan.choose": ("Choose station", "स्टेशन चुनें"),
        "plan.nearest": ("Nearest to me", "मेरे पास वाला"),
        "plan.pickMap": ("Pick on map", "मैप से चुनें"),
        "plan.find": ("Find route", "रूट खोजें"),
        "plan.recent": ("Recent searches", "हाल की खोज"),
        "plan.popular": ("Popular stations", "लोकप्रिय स्टेशन"),
        "plan.needFrom": ("Please choose a From station.", "कृपया 'कहाँ से' स्टेशन चुनें।"),
        "plan.needTo": ("Please choose a To station.", "कृपया 'कहाँ तक' स्टेशन चुनें।"),
        "plan.far": ("Nearest station %@ is %@ away.", "नज़दीकी स्टेशन %@ %@ दूर है।"),
        "picker.search": ("Search in English or हिंदी", "अंग्रेज़ी या हिंदी में खोजें"),
        "picker.none": ("No station found", "कोई स्टेशन नहीं मिला"),

        // Result
        "result.yourRoute": ("Your route", "आपका रूट"),
        "result.fastest": ("Fastest", "सबसे तेज़"),
        "result.option": ("Option %d", "विकल्प %d"),
        "result.warn": ("Opening soon: %@. Check before you travel.", "जल्द खुलेंगे: %@। यात्रा से पहले जाँच लें।"),
        "result.towards": ("%@ · towards %@", "%@ · %@ की ओर"),
        "result.legInfo": ("%d %@ · ~%d min", "%d %@ · ~%d मिनट"),
        "result.changeAt": ("Change at %@", "%@ पर लाइन बदलें"),
        "result.destination": ("Destination · exit the platform", "गंतव्य · प्लेटफ़ॉर्म से बाहर निकलें"),
        "result.showStations": ("Show %d stations", "%d स्टेशन दिखाएँ"),
        "result.hideStations": ("Hide stations", "स्टेशन छिपाएँ"),
        "result.map": ("Show on map", "मैप पर देखें"),
        "result.share": ("Share route", "रूट शेयर करें"),
        "result.estimateNote": ("Fare is an estimate until the official fare chart is published.", "आधिकारिक किराया सूची आने तक यह अनुमानित किराया है।"),
        "result.distance": ("%.1f km", "%.1f किमी"),

        // Map
        "map.title": ("Metro map", "मेट्रो मैप"),
        "map.all": ("All lines", "सभी लाइनें"),
        "map.fromHere": ("From here", "यहाँ से"),
        "map.toHere": ("To here", "यहाँ तक"),
        "map.select": ("Select this station", "यह स्टेशन चुनें"),
        "map.directions": ("Directions", "रास्ता"),
        "map.nearest": ("Nearest station", "नज़दीकी स्टेशन"),
        "map.away": ("%@ away", "%@ दूर"),
        "map.tapHint": ("Tap a station to see details", "जानकारी के लिए स्टेशन पर टैप करें"),

        // Stations
        "stations.title": ("Stations", "स्टेशन"),
        "stations.summary": ("%d stations · %d open", "%d स्टेशन · %d चालू"),
        "stations.open": ("Open", "चालू"),
        "stations.soon": ("Coming soon", "जल्द"),
        "stations.interchange": ("Interchange", "इंटरचेंज"),
        "stations.showOnMap": ("Show on map", "मैप पर देखें"),

        // Settings
        "settings.title": ("Settings", "सेटिंग्स"),
        "settings.language": ("App language", "ऐप की भाषा"),
        "settings.languageNote": ("Menus, routes and alerts switch instantly. Station names show both scripts.", "मेन्यू, रूट और अलर्ट तुरंत बदल जाएँगे। स्टेशन के नाम दोनों लिपियों में दिखेंगे।"),
        "settings.preferences": ("Preferences", "पसंद"),
        "settings.alerts": ("Service alerts", "सेवा अलर्ट"),
        "settings.alerts.sub": ("Delays and new station openings", "देरी और नए स्टेशन की सूचना"),
        "settings.bilingual": ("Bilingual station names", "दोनों भाषाओं में नाम"),
        "settings.bilingual.sub": ("Show Hindi and English together", "हिंदी और अंग्रेज़ी साथ में"),
        "settings.data": ("Offline station data", "ऑफ़लाइन स्टेशन डेटा"),
        "settings.update": ("Update now", "अभी अपडेट करें"),
        "settings.updated": ("Station data updated", "स्टेशन डेटा अपडेट हो गया"),
        "settings.clearRecent": ("Clear recent searches", "हाल की खोज हटाएँ"),
        "settings.cleared": ("Recent searches cleared", "हाल की खोज हटा दी गई"),
        "settings.about": ("About", "जानकारी"),
        "settings.version": ("Version %@", "संस्करण %@"),

        // Status / errors
        "status.operational": ("Operational", "चालू"),
        "status.underConstruction": ("Coming soon", "जल्द"),
        "status.closed2": ("Closed", "बंद"),
        "status.unknown": ("Status unknown", "स्थिति अज्ञात"),
        "error.sameStation": ("From and To stations are the same.", "'कहाँ से' और 'कहाँ तक' एक ही स्टेशन है।"),
        "error.noRoute": ("No metro route found between these stations.", "इन स्टेशनों के बीच कोई मेट्रो रूट नहीं मिला।"),
        "error.locationDenied": ("Location permission is off. Enable it in Settings > Patna Metro > Location.", "लोकेशन की अनुमति बंद है। सेटिंग्स > पटना मेट्रो > लोकेशन में चालू करें।"),
        "error.locationUnavailable": ("Could not get your location. Please try again.", "आपकी लोकेशन नहीं मिल सकी। फिर से कोशिश करें।")
    ]
}

// MARK: - Maithili / Bhojpuri / Magahi
// First-draft translations of the most visible text. Anything not listed here falls back to Hindi.
// Please have a native speaker review these before release.

extension L {
    static let overrides: [AppLanguage: [String: String]] = [
        .maithili: [
            "home.morning": "सुप्रभात", "home.afternoon": "नमस्कार", "home.evening": "शुभ संध्या",
            "home.where": "अहाँ कतय जाय चाहैत छी?", "home.lines": "मेट्रो लाइन", "home.explore": "पटना घूमू",
            "home.visit": "घूमय लेल जगह", "home.food": "खान-पान आ शॉपिंग", "common.seeAll": "सब देखू",
            "home.fares": "भाड़ा", "home.timings": "समय",
            "home.quick.plan": "रस्ता देखू", "home.quick.plan.sub": "समय आ भाड़ा",
            "home.quick.map.sub": "दुनू लाइन एक नजरि मे", "home.quick.stations.sub": "सब %d स्टेशन",
            "home.quick.nearest.title": "लगक स्टेशन", "home.quick.nearest.sub": "अहाँक लोकेशन सँ",
            "status.running": "मेट्रो चलि रहल अछि · हर ~%d मिनट",
            "slide.places.title": "पटनाक प्रसिद्ध जगह", "slide.parking.title": "पार्किंग खोजू",
            "slide.food.title": "बिहारक स्वाद", "slide.shop.title": "शॉपिंगक जगह",
            "tab.explore": "घूमू", "explore.title": "पटना घूमू", "explore.search": "जगह खोजू",
            "plan.title": "यात्रा प्लान करू", "plan.find": "रस्ता खोजू", "plan.from": "कतय सँ", "plan.to": "कतय धरि",
            "lang.choose": "अपन भाषा चुनू", "lang.continue": "आगाँ बढ़ू", "lang.title": "अपन भाषा चुनू",
            "place.planMetro": "एतय धरि मेट्रो रस्ता देखू", "place.directions": "रस्ता देखू", "place.nearby": "लग-पास"
        ],
        .bhojpuri: [
            "home.morning": "सुप्रभात", "home.afternoon": "नमस्कार", "home.evening": "शुभ साँझ",
            "home.where": "रउआ कहाँ जाए के चाहत बानी?", "home.lines": "मेट्रो लाइन", "home.explore": "पटना घूमीं",
            "home.visit": "घूमे के जगह", "home.food": "खाना आ खरीदारी", "common.seeAll": "सब देखीं",
            "home.fares": "भाड़ा", "home.timings": "टाइम",
            "home.quick.plan": "रस्ता देखीं", "home.quick.plan.sub": "टाइम आ भाड़ा",
            "home.quick.map.sub": "दुनो लाइन एक नजर में", "home.quick.stations.sub": "सगरी %d स्टेशन",
            "home.quick.nearest.title": "नजदीक के स्टेशन", "home.quick.nearest.sub": "रउआ लोकेशन से",
            "status.running": "मेट्रो चलत बा · हर ~%d मिनट",
            "slide.places.title": "पटना के नामी जगह", "slide.parking.title": "पार्किंग खोजीं",
            "slide.food.title": "बिहार के स्वाद", "slide.shop.title": "खरीदारी के जगह",
            "tab.explore": "घूमीं", "explore.title": "पटना घूमीं", "explore.search": "जगह खोजीं",
            "plan.title": "यात्रा प्लान करीं", "plan.find": "रस्ता खोजीं", "plan.from": "कहाँ से", "plan.to": "कहाँ ले",
            "lang.choose": "आपन भाषा चुनीं", "lang.continue": "आगे बढ़ीं", "lang.title": "आपन भाषा चुनीं",
            "place.planMetro": "इहाँ ले मेट्रो रस्ता देखीं", "place.directions": "रस्ता देखीं", "place.nearby": "आस-पास"
        ],
        .magahi: [
            "home.morning": "सुप्रभात", "home.afternoon": "नमस्कार", "home.evening": "शुभ साँझ",
            "home.where": "अपने कहाँ जाय ला चाहऽ ही?", "home.lines": "मेट्रो लाइन", "home.explore": "पटना घूमऽ",
            "home.visit": "घूमे के जगह", "home.food": "खाना आउ खरीदारी", "common.seeAll": "सब देखऽ",
            "home.fares": "भाड़ा", "home.timings": "टाइम",
            "home.quick.plan": "रस्ता देखऽ", "home.quick.plan.sub": "टाइम आउ भाड़ा",
            "home.quick.map.sub": "दुनहुँ लाइन एक नजर में", "home.quick.stations.sub": "सब %d स्टेशन",
            "home.quick.nearest.title": "नगीच के स्टेशन", "home.quick.nearest.sub": "अपने के लोकेशन से",
            "status.running": "मेट्रो चल रहल हे · हर ~%d मिनट",
            "slide.places.title": "पटना के नामी जगह", "slide.parking.title": "पार्किंग खोजऽ",
            "slide.food.title": "बिहार के स्वाद", "slide.shop.title": "खरीदारी के जगह",
            "tab.explore": "घूमऽ", "explore.title": "पटना घूमऽ", "explore.search": "जगह खोजऽ",
            "plan.title": "यात्रा प्लान करऽ", "plan.find": "रस्ता खोजऽ", "plan.from": "कहाँ से", "plan.to": "कहाँ तक",
            "lang.choose": "अप्पन भाषा चुनऽ", "lang.continue": "आगे बढ़ऽ", "lang.title": "अप्पन भाषा चुनऽ",
            "place.planMetro": "हियाँ तक मेट्रो रस्ता देखऽ", "place.directions": "रस्ता देखऽ", "place.nearby": "आस-पास"
        ]
    ]
}

// MARK: - Localized model helpers

extension MetroStation {
    /// Name in the current app language.
    var localizedName: String {
        LanguageManager.shared.isHindi && !hindiName.isEmpty ? hindiName : name
    }
    /// Name in the other language (shown under the main name).
    var secondaryName: String {
        guard AppPreferences.bilingualNames else { return "" }
        return LanguageManager.shared.isHindi ? name : hindiName
    }
}

extension MetroLine {
    var localizedName: String { LanguageManager.shared.isHindi ? hindiName : name }
}

extension StationStatus {
    var localizedText: String {
        switch self {
        case .operational:       return L.s("status.operational")
        case .underConstruction: return L.s("status.underConstruction")
        case .closed:            return L.s("status.closed2")
        case .unknown:           return L.s("status.unknown")
        }
    }
}
