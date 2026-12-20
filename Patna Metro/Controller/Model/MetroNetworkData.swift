//
//  MetroNetworkData.swift
//  Patna Metro
//
//  Bundled (offline) copy of the network. The app works fully without internet
//  using this data. When /api/stations responds, names / Hindi names / status
//  from the server replace these values.
//
//  Station ids are the SAME as your backend ids, so merging is by id.
//

import Foundation

enum MetroNetworkData {

    // MARK: Lines (station order = running order)

    static let lines: [MetroLine] = [
        MetroLine(
            id: "red",
            name: "Red Line",
            hindiName: "रेड लाइन",
            colorHex: "#E2231A",
            stationIds: [
                "danapur", "saguna_more", "rps_more", "patliputra", "rukanpura",
                "raja_bazar", "patna_zoo", "vikas_bhawan", "vidyut_bhawan",
                "patna_junction", "cnlu", "mithapur", "ramkrishna_nagar",
                "jaganpura", "khemni_chak"
            ]
        ),
        MetroLine(
            id: "blue",
            name: "Blue Line",
            hindiName: "ब्लू लाइन",
            colorHex: "#1565C0",
            stationIds: [
                "new_isbt", "zero_mile", "bhoothnath", "khemni_chak", "malahi_pakri",
                "rajendra_nagar", "moin_ul_haq", "patna_university", "pmch",
                "gandhi_maidan", "akashvani", "patna_junction"
            ]
        )
    ]

    // MARK: Stations

    static let stations: [MetroStation] = [
        // ---------- Blue Line ----------
        MetroStation(id: "new_isbt", name: "New ISBT", hindiName: "न्यू आईएसबीटी",
                     lineIds: ["blue"], status: .operational,
                     latitude: 25.577575, longitude: 85.190046,
                     aliases: ["ISBT", "Patliputra ISBT", "Bus Stand", "Bus Terminal"]),
        MetroStation(id: "zero_mile", name: "Zero Mile", hindiName: "जीरो माइल",
                     lineIds: ["blue"], status: .operational,
                     latitude: 25.586027, longitude: 85.186792),
        MetroStation(id: "bhoothnath", name: "Bhoothnath", hindiName: "भूतनाथ",
                     lineIds: ["blue"], status: .operational,
                     latitude: 25.585549, longitude: 85.173074,
                     aliases: ["Bhootnath", "Bhutnath", "Bhoothnath Road"]),
        MetroStation(id: "khemni_chak", name: "Khemni Chak", hindiName: "खेमनीचक",
                     lineIds: ["blue", "red"], status: .underConstruction,
                     latitude: 25.584785, longitude: 85.159288,
                     aliases: ["Khemnichak"]),
        MetroStation(id: "malahi_pakri", name: "Malahi Pakri", hindiName: "मलाही पकड़ी",
                     lineIds: ["blue"], status: .underConstruction,
                     latitude: 25.593661, longitude: 85.157270),
        MetroStation(id: "rajendra_nagar", name: "Rajendra Nagar", hindiName: "राजेंद्र नगर",
                     lineIds: ["blue"], status: .underConstruction,
                     latitude: 25.602598, longitude: 85.165236),
        MetroStation(id: "moin_ul_haq", name: "Moin-ul-Haq Stadium", hindiName: "मोइनुल हक स्टेडियम",
                     lineIds: ["blue"], status: .underConstruction,
                     latitude: 25.608850, longitude: 85.166554,
                     aliases: ["Moin ul Haq", "Stadium"]),
        MetroStation(id: "patna_university", name: "Patna University", hindiName: "पटना विश्वविद्यालय",
                     lineIds: ["blue"], status: .underConstruction,
                     latitude: 25.617352, longitude: 85.170689,
                     aliases: ["University", "PU"]),
        MetroStation(id: "pmch", name: "PMCH", hindiName: "पीएमसीएच",
                     lineIds: ["blue"], status: .underConstruction,
                     latitude: 25.619986, longitude: 85.157114,
                     aliases: ["Patna Medical College"]),
        MetroStation(id: "gandhi_maidan", name: "Gandhi Maidan", hindiName: "गांधी मैदान",
                     lineIds: ["blue"], status: .underConstruction,
                     latitude: 25.619442, longitude: 85.147570),
        MetroStation(id: "akashvani", name: "Akashvani", hindiName: "आकाशवाणी",
                     lineIds: ["blue"], status: .underConstruction,
                     latitude: 25.613271, longitude: 85.139407,
                     aliases: ["Aakashwani", "Dak Bungalow"]),
        MetroStation(id: "patna_junction", name: "Patna Junction", hindiName: "पटना जंक्शन",
                     lineIds: ["blue", "red"], status: .underConstruction,
                     latitude: 25.603355, longitude: 85.136690,
                     aliases: ["Patna Station", "Railway Station", "Patna Jn"]),

        // ---------- Red Line ----------
        MetroStation(id: "danapur", name: "Danapur Cantonment", hindiName: "दानापुर छावनी",
                     lineIds: ["red"], status: .underConstruction,
                     latitude: 25.629059, longitude: 85.041353,
                     aliases: ["Danapur", "Danapur Cantt"]),
        MetroStation(id: "saguna_more", name: "Saguna More", hindiName: "सगुना मोड़",
                     lineIds: ["red"], status: .underConstruction,
                     latitude: 25.623345, longitude: 85.042233,
                     aliases: ["Saguna Mor"]),
        MetroStation(id: "rps_more", name: "RPS More", hindiName: "आर पी एस मोड़",
                     lineIds: ["red"], status: .underConstruction,
                     latitude: 25.618096, longitude: 85.048706,
                     aliases: ["RPS Mor"]),
        MetroStation(id: "patliputra", name: "Patliputra", hindiName: "पाटलिपुत्र",
                     lineIds: ["red"], status: .underConstruction,
                     latitude: 25.612807, longitude: 85.055380),
        MetroStation(id: "rukanpura", name: "Rukanpura", hindiName: "रुकनपुरा",
                     lineIds: ["red"], status: .underConstruction,
                     latitude: 25.607163, longitude: 85.069158),
        MetroStation(id: "raja_bazar", name: "Raja Bazar", hindiName: "राजा बाजार",
                     lineIds: ["red"], status: .underConstruction,
                     latitude: 25.604742, longitude: 85.087389),
        MetroStation(id: "patna_zoo", name: "Patna Zoo", hindiName: "चिड़ियाघर",
                     lineIds: ["red"], status: .underConstruction,
                     latitude: 25.604068, longitude: 85.100514,
                     aliases: ["Zoo", "Sanjay Gandhi Biological Park"]),
        MetroStation(id: "vikas_bhawan", name: "Vikas Bhawan", hindiName: "विकास भवन",
                     lineIds: ["red"], status: .underConstruction,
                     latitude: 25.606067, longitude: 85.115121,
                     aliases: ["Vikash Bhawan"]),
        MetroStation(id: "vidyut_bhawan", name: "Vidyut Bhawan", hindiName: "विद्युत भवन",
                     lineIds: ["red"], status: .underConstruction,
                     latitude: 25.610693, longitude: 85.126435),
        // CNLU is on the Red Line but is MISSING from your /api/stations response.
        MetroStation(id: "cnlu", name: "CNLU", hindiName: "सीएनएलयू",
                     lineIds: ["red"], status: .underConstruction,
                     latitude: 25.592805, longitude: 85.136010,
                     aliases: ["Chanakya National Law University"]),
        MetroStation(id: "mithapur", name: "Mithapur", hindiName: "मीठापुर",
                     lineIds: ["red"], status: .underConstruction,
                     latitude: 25.585152, longitude: 85.133745),
        MetroStation(id: "ramkrishna_nagar", name: "Ramkrishna Nagar", hindiName: "रामकृष्ण नगर",
                     lineIds: ["red"], status: .underConstruction,
                     latitude: 25.584325, longitude: 85.141772,
                     aliases: ["Ramkrishan Nagar"]),
        MetroStation(id: "jaganpura", name: "Jaganpura", hindiName: "जगनपुरा",
                     lineIds: ["red"], status: .underConstruction,
                     latitude: 25.584147, longitude: 85.153526)
    ]

    // MARK: Operating info (edit here when PMRCL changes it)

    enum Service {
        static let openingHour = 8      // 08:00
        static let closingHour = 22     // 22:00
        static let headwayMinutes = 20  // a train every ~20 min
    }
}
