//
//  HealthKitSetup.swift
//  Steps
//
//  Created by Dankházi Péter on 2024. 11. 09..
//


import HealthKit

class HealthKitSetup {
    let healthStore = HKHealthStore()

    func requestAuthorization(completion: @escaping (Bool, Error?) -> Void) {
        guard let stepType = HKQuantityType.quantityType(forIdentifier: .stepCount) else {
            completion(false, nil)
            return
        }

        let readDataTypes: Set<HKObjectType> = [stepType]

        healthStore.requestAuthorization(toShare: nil, read: readDataTypes) { success, error in
            completion(success, error)
        }
    }

    func fetchStepCount(for date: Date, completion: @escaping (Double, Error?) -> Void) {
        guard let stepType = HKQuantityType.quantityType(forIdentifier: .stepCount) else {
            completion(0.0, nil)
            return
        }

        let calendar = Calendar.current
        let startDate = calendar.startOfDay(for: date)
        let endDate = calendar.date(byAdding: .day, value: 1, to: startDate)!

        let predicate = HKQuery.predicateForSamples(withStart: startDate, end: endDate, options: [])

        let query = HKStatisticsQuery(quantityType: stepType, quantitySamplePredicate: predicate, options: .cumulativeSum) { _, result, error in
            var steps: Double = 0

            if let quantity = result?.sumQuantity() {
                steps = quantity.doubleValue(for: HKUnit.count())
            }

            completion(steps, error)
        }

        healthStore.execute(query)
    }
}
