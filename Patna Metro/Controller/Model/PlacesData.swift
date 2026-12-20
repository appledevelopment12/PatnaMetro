//
//  PlacesData.swift
//  Patna Metro
//
//  Bundled (offline) list of Explore Patna places.
//  ⚠️ SAMPLE DATA: timings, entry fees and exact coordinates are approximate.
//  Verify before release, then keep the real list in the API (src/data/places.json).
//  The app shows the API version when it is available.
//

import Foundation

enum PlacesData {

    private static func p(_ id: String, _ category: PlaceCategory, _ name: String, _ hi: String,
                          kind: (String, String), about: (String, String),
                          timings: (String, String)? = nil, entry: String? = nil,
                          best: (String, String)? = nil, duration: (String, String)? = nil,
                          lat: Double? = nil, lng: Double? = nil, search: String? = nil, image: String) -> Place {
        Place(id: id, category: category, name: name, hi: hi,
              kind: kind.0, kindHi: kind.1, about: about.0, aboutHi: about.1,
              timings: timings?.0, timingsHi: timings?.1, entry: entry,
              bestTime: best?.0, bestTimeHi: best?.1, duration: duration?.0, durationHi: duration?.1,
              lat: lat, lng: lng, searchQuery: search, image: image, imageURL: nil)
    }

    static let places: [Place] = [
        // ---------- Places to visit ----------
        p("golghar", .tourist, "Golghar", "गोलघर",
          kind: ("Monument · 1786", "स्मारक · 1786"),
          about: ("A huge beehive-shaped granary built in 1786 after the famine of 1770. Climb the spiral steps for a wide view of the Ganga and Gandhi Maidan.",
                  "1770 के अकाल के बाद 1786 में बना मधुमक्खी के छत्ते जैसा विशाल अन्न भंडार। घुमावदार सीढ़ियों से ऊपर जाकर गंगा और गांधी मैदान का नज़ारा देखें।"),
          timings: ("10:00 – 17:00", "10:00 – 17:00"), entry: "₹[verify]",
          best: ("Evening", "शाम"), duration: ("~1 hour", "~1 घंटा"),
          lat: 25.6207, lng: 85.1389, image: "banner_golghar"),
        p("bihar_museum", .tourist, "Bihar Museum", "बिहार संग्रहालय",
          kind: ("Museum", "संग्रहालय"),
          about: ("A large modern museum on Bailey Road covering Bihar's history, art and culture.",
                  "बेली रोड पर बना बड़ा आधुनिक संग्रहालय, जिसमें बिहार का इतिहास, कला और संस्कृति है।"),
          timings: ("10:30 – 17:00 · Mon closed", "10:30 – 17:00 · सोमवार बंद"), entry: "₹[verify]",
          best: ("Morning", "सुबह"), duration: ("2–3 hours", "2–3 घंटे"),
          lat: 25.6113, lng: 85.1180, image: "place_museum"),
        p("buddha_smriti_park", .tourist, "Buddha Smriti Park", "बुद्ध स्मृति पार्क",
          kind: ("Park · Stupa", "पार्क · स्तूप"),
          about: ("A peaceful park with a large white stupa, right next to Patna Junction.",
                  "पटना जंक्शन के बिल्कुल पास, बड़े सफ़ेद स्तूप वाला शांत पार्क।"),
          timings: ("09:00 – 19:00", "09:00 – 19:00"), entry: "₹[verify]",
          best: ("Evening", "शाम"), duration: ("~1 hour", "~1 घंटा"),
          lat: 25.6048, lng: 85.1372, image: "banner_buddha"),
        p("patna_zoo", .tourist, "Patna Zoo", "पटना चिड़ियाघर",
          kind: ("Zoo · Family", "चिड़ियाघर · परिवार"),
          about: ("Sanjay Gandhi Biological Park: animals, gardens and a big green space for a family day out.",
                  "संजय गांधी जैविक उद्यान: जानवर, बगीचे और परिवार के साथ घूमने के लिए हरियाली।"),
          timings: ("08:00 – 17:00 · Mon closed", "08:00 – 17:00 · सोमवार बंद"), entry: "₹[verify]",
          best: ("Morning", "सुबह"), duration: ("3–4 hours", "3–4 घंटे"),
          lat: 25.5995, lng: 85.0998, image: "banner_zoo"),
        p("patna_museum", .tourist, "Patna Museum", "पटना संग्रहालय",
          kind: ("Museum", "संग्रहालय"),
          about: ("One of Bihar's oldest museums, known locally as Jadu Ghar.",
                  "बिहार के सबसे पुराने संग्रहालयों में से एक, जिसे लोग जादू घर भी कहते हैं।"),
          timings: ("10:30 – 16:30 · Mon closed", "10:30 – 16:30 · सोमवार बंद"), entry: "₹[verify]",
          best: ("Morning", "सुबह"), duration: ("~2 hours", "~2 घंटे"),
          lat: 25.6125, lng: 85.1322, image: "place_museum"),
        p("gandhi_ghat", .tourist, "Gandhi Ghat", "गांधी घाट",
          kind: ("Ganga ghat · Aarti", "गंगा घाट · आरती"),
          about: ("A ghat on the Ganga known for its evening aarti.",
                  "गंगा का घाट, जो शाम की आरती के लिए जाना जाता है।"),
          timings: ("Evening aarti", "शाम की आरती"),
          best: ("Sunset", "सूर्यास्त"), duration: ("~1 hour", "~1 घंटा"),
          lat: 25.6214, lng: 85.1722, image: "banner_ganga"),
        p("takht_patna_sahib", .tourist, "Takht Sri Patna Sahib", "तख़्त श्री पटना साहिब",
          kind: ("Gurudwara", "गुरुद्वारा"),
          about: ("Birthplace of Guru Gobind Singh, one of the five Takhts of Sikhism, in Patna City.",
                  "गुरु गोबिंद सिंह जी का जन्मस्थान और सिख धर्म के पाँच तख़्तों में से एक, पटना सिटी में।"),
          timings: ("Open all day", "पूरे दिन खुला"),
          best: ("Morning", "सुबह"), duration: ("~1 hour", "~1 घंटा"),
          lat: 25.5961, lng: 85.2297, image: "place_museum"),

        // ---------- Food ----------
        p("litti_chokha", .food, "Litti Chokha", "लिट्टी चोखा",
          kind: ("Bihari food", "बिहारी खाना"),
          about: ("Bihar's best-known dish: roasted wheat balls stuffed with sattu, served with chokha.",
                  "बिहार का सबसे मशहूर खाना: सत्तू भरी सिकी हुई लिट्टी, चोखे के साथ।"),
          timings: ("All day", "पूरे दिन"), search: "Litti Chokha", image: "place_food"),
        p("khaja_sweets", .food, "Khaja & sweets", "खाजा और मिठाई",
          kind: ("Sweets", "मिठाई"),
          about: ("Flaky khaja and other Bihari sweets, sold in sweet shops across the city.",
                  "परतदार खाजा और बिहार की दूसरी मिठाइयाँ, शहर भर की मिठाई दुकानों में।"),
          timings: ("All day", "पूरे दिन"), search: "Khaja sweets", image: "place_food"),
        p("fraser_road_food", .food, "Fraser Road food lane", "फ्रेज़र रोड",
          kind: ("Street food", "स्ट्रीट फ़ूड"),
          about: ("Busy road with snack stalls and restaurants, close to Dak Bungalow.",
                  "डाक बंगला के पास नाश्ते के ठेलों और रेस्टोरेंट वाली व्यस्त सड़क।"),
          timings: ("Evening", "शाम"), lat: 25.6100, lng: 85.1360, image: "place_food"),

        // ---------- Shopping ----------
        p("maurya_lok", .shopping, "Maurya Lok", "मौर्यलोक",
          kind: ("Shopping complex", "शॉपिंग कॉम्प्लेक्स"),
          about: ("Large shopping complex near Dak Bungalow with clothes, electronics and food.",
                  "डाक बंगला के पास बड़ा शॉपिंग कॉम्प्लेक्स: कपड़े, इलेक्ट्रॉनिक्स और खाना।"),
          timings: ("10:00 – 21:00", "10:00 – 21:00"), lat: 25.6113, lng: 85.1393, image: "place_shopping"),
        p("boring_road", .shopping, "Boring Road", "बोरिंग रोड",
          kind: ("Shops & cafés", "दुकानें और कैफ़े"),
          about: ("Popular road for shopping, coaching centres and cafés.",
                  "शॉपिंग, कोचिंग और कैफ़े के लिए मशहूर सड़क।"),
          timings: ("10:00 – 22:00", "10:00 – 22:00"), lat: 25.6165, lng: 85.1185, image: "place_shopping"),
        p("patna_market", .shopping, "Patna Market", "पटना मार्केट",
          kind: ("Market", "बाज़ार"),
          about: ("Old market for clothes and everyday shopping.",
                  "कपड़ों और रोज़मर्रा की खरीदारी का पुराना बाज़ार।"),
          timings: ("10:00 – 21:00", "10:00 – 21:00"), lat: 25.6150, lng: 85.1450, image: "place_shopping"),

        // ---------- Parking ----------
        p("parking_new_isbt", .parking, "New ISBT station parking", "न्यू आईएसबीटी पार्किंग",
          kind: ("At metro station", "मेट्रो स्टेशन पर"),
          about: ("Parking at the Patliputra bus terminal, next to New ISBT metro station.",
                  "पाटलिपुत्र बस टर्मिनल पर पार्किंग, न्यू आईएसबीटी मेट्रो स्टेशन के पास।"),
          timings: ("[verify]", "[जाँचें]"), lat: 25.5776, lng: 85.1900, image: "place_parking"),
        p("parking_patna_junction", .parking, "Patna Junction parking", "पटना जंक्शन पार्किंग",
          kind: ("Railway station", "रेलवे स्टेशन"),
          about: ("Parking at Patna Junction railway station.", "पटना जंक्शन रेलवे स्टेशन की पार्किंग।"),
          timings: ("[verify]", "[जाँचें]"), lat: 25.6030, lng: 85.1370, image: "place_parking"),
        p("parking_gandhi_maidan", .parking, "Gandhi Maidan parking", "गांधी मैदान पार्किंग",
          kind: ("City centre", "शहर का बीच"),
          about: ("Parking near Gandhi Maidan, close to Golghar and Patna Market.",
                  "गांधी मैदान के पास पार्किंग, गोलघर और पटना मार्केट के करीब।"),
          timings: ("[verify]", "[जाँचें]"), lat: 25.6180, lng: 85.1450, image: "place_parking")
    ]
}
