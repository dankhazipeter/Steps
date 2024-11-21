import SwiftUI
import HealthKit

class CalendarViewModel: ObservableObject {
    @Published var stepsData: [Date: Double] = [:]
    @Published var monthlyTotalSteps: Double = 0 // Havi összes lépésszám
    let healthKitSetup = HealthKitSetup()
    private let isPreview: Bool

    init(isPreview: Bool = false) {
        self.isPreview = isPreview

        if isPreview {
            generateDummyData()
        }
    }

    func generateDummyData() {
        stepsData.removeAll()
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        guard let monthInterval = calendar.dateInterval(of: .month, for: today) else { return }

        var date = monthInterval.start
        while date < monthInterval.end {
            let dateKey = calendar.startOfDay(for: date)
            if date <= today {
                // Véletlenszerű lépésszám generálása a mai napig
                let steps = Double(Int.random(in: 0...15_000))
                self.stepsData[dateKey] = steps
            } else {
                // Jövőbeli napokra 0 érték
                self.stepsData[dateKey] = 0
            }
            date = calendar.date(byAdding: .day, value: 1, to: date)!
        }
        // Havi összes lépésszám kiszámítása a mai napig
        self.monthlyTotalSteps = self.stepsData.filter { $0.key <= today }.map { $0.value }.reduce(0, +)
        print("Dummy adatok elkészítve a mai napig")
    }

    func requestHealthKitAuthorization() {
        // Ha előnézetben vagyunk, ne kérjünk engedélyt és ne töltsünk le adatokat
        if isPreview {
            return
        }

        healthKitSetup.requestAuthorization { success, error in
            if success {
                self.fetchStepsForCurrentMonth()
            } else {
                // Engedélykérés sikertelen
            }
        }
    }

    func stepsForDate(_ date: Date) -> Double {
        let dateKey = Calendar.current.startOfDay(for: date)
        return stepsData[dateKey] ?? 0
    }

    func fetchStepsForCurrentMonth() {
        if isPreview {
            generateDummyData()
        } else {
            print("Havi lépésszámok lekérése")
            let calendar = Calendar.current
            let today = Date()
            guard let monthInterval = calendar.dateInterval(of: .month, for: today) else { return }

            var totalSteps = 0.0
            var stepsCounted = 0
            let daysInMonth = calendar.range(of: .day, in: .month, for: today)?.count ?? 0

            var date = monthInterval.start
            while date < monthInterval.end {
                let currentDate = date
                healthKitSetup.fetchStepCount(for: currentDate) { steps, error in
                    DispatchQueue.main.async {
                        let dateKey = calendar.startOfDay(for: currentDate)
                        self.stepsData[dateKey] = steps
                        totalSteps += steps
                        stepsCounted += 1

                        // Ha elértük a hónap utolsó napját, állítsuk be a teljes lépésszámot
                        if stepsCounted == daysInMonth {
                            self.monthlyTotalSteps = totalSteps
                        }

                        print("Lekért lépésszám \(dateKey): \(steps)")
                    }
                }
                date = calendar.date(byAdding: .day, value: 1, to: date)!
            }
        }
    }

    func averageSteps(for month: Date) -> Double {
        let calendar = Calendar.current
        let today = Date()

        guard calendar.isDate(today, equalTo: month, toGranularity: .month) else {
            return 0
        }

        guard let startOfMonth = calendar.date(from: calendar.dateComponents([.year, .month], from: month)) else {
            return 0
        }

        let daysUntilToday = calendar.dateComponents([.day], from: startOfMonth, to: today).day ?? 0

        return daysUntilToday > 0 ? monthlyTotalSteps / Double(daysUntilToday + 1) : 0
    }
}
