//
//  FareCalculator.swift
//  Patna Metro
//
//  Fare rules in ONE place. Update the slabs when PMRCL publishes the full fare chart.
//

import Foundation

enum FareCalculator {

    struct Slab {
        let maxStops: Int
        let amount: Int
        let isOfficial: Bool
    }

    /// Official (Oct 2025, priority corridor): 1 station ₹15, 2 stations ₹30.
    /// Everything above 2 stops is a PLACEHOLDER estimate (isOfficial = false)
    /// until the full-network fare chart is announced. Change these numbers freely.
    static var slabs: [Slab] = [
        Slab(maxStops: 1,  amount: 15, isOfficial: true),
        Slab(maxStops: 2,  amount: 30, isOfficial: true),
        Slab(maxStops: 5,  amount: 40, isOfficial: false),
        Slab(maxStops: 9,  amount: 50, isOfficial: false),
        Slab(maxStops: .max, amount: 60, isOfficial: false)
    ]

    static func fare(forStops stops: Int) -> Fare {
        guard stops > 0 else { return Fare(amount: 0, isEstimated: false) }
        let slab = slabs.first { stops <= $0.maxStops } ?? slabs[slabs.count - 1]
        return Fare(amount: slab.amount, isEstimated: !slab.isOfficial)
    }
}
