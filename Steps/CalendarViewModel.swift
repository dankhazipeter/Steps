import SwiftUI
import HealthKit

class CalendarViewModel: ObservableObject {
    @Published var stepsData: [Date: Double] = [:]
    let healthKitSetup = HealthKitSetup()
    let isPreview: Bool
    private let firebaseManager = FirebaseManager.shared

    init(isPreview: Bool = false) {
        self.isPreview = isPreview

        if isPreview {
            let currentMonth = Date()
            generateDummyData(for: currentMonth)
            if let previousMonth = Calendar.current.date(byAdding: .month, value: -1, to: currentMonth) {
                generateDummyData(for: previousMonth)
            }
        }
    }

    func generateDummyData(for month: Date) {
        let calendar = Calendar.current
        guard let monthInterval = calendar.dateInterval(of: .month, for: month) else { return }
        let today = calendar.startOfDay(for: Date())

        var date = monthInterval.start
        while date < monthInterval.end {
            let dateKey = calendar.startOfDay(for: date)
            if date <= today {
                // Véletlenszerű lépésszám generálása
                let steps = Double(Int.random(in: 0...15_000))
                stepsData[dateKey] = steps
            } else {
                // Jövőbeli napokra 0 érték
                stepsData[dateKey] = 0
            }
            date = calendar.date(byAdding: .day, value: 1, to: date)!
        }
    }

    func requestHealthKitAuthorization() {
        if isPreview {
            return
        }

        healthKitSetup.requestAuthorization { success, error in
            if success {
                // Kezdetben az aktuális hónap és az előző hónap adatait kérjük le
                self.fetchSteps(for: Date())
            } else {
                // Engedélykérés sikertelen
            }
        }
    }

    func stepsForDate(_ date: Date) -> Double {
        let dateKey = Calendar.current.startOfDay(for: date)
        return stepsData[dateKey] ?? 0
    }

    func fetchSteps(for month: Date) {
        let calendar = Calendar.current

        if isPreview {
            // Dummy adatok generálása az aktuális és az előző hónapra
            generateDummyData(for: month)
            if let previousMonth = calendar.date(byAdding: .month, value: -1, to: month) {
                generateDummyData(for: previousMonth)
            }
        } else {
            // Az aktuális hónap adatai
            guard let monthInterval = calendar.dateInterval(of: .month, for: month) else { return }
            fetchSteps(for: monthInterval)
            
            // Az előző hónap adatai
            if let previousMonthDate = calendar.date(byAdding: .month, value: -1, to: month),
               let previousMonthInterval = calendar.dateInterval(of: .month, for: previousMonthDate) {
                fetchSteps(for: previousMonthInterval)
            }
        }
    }

    private func fetchSteps(for interval: DateInterval) {
        let calendar = Calendar.current
        var date = interval.start
        let endDate = interval.end
        let today = calendar.startOfDay(for: Date())
        let yesterday = calendar.date(byAdding: .day, value: -1, to: today) ?? today
        
        var pendingFetches = 0
        var completedFetches = 0
        
        // Count how many fetches we'll do
        var tempDate = date
        while tempDate < endDate {
            pendingFetches += 1
            tempDate = calendar.date(byAdding: .day, value: 1, to: tempDate)!
        }

        while date < endDate {
            let currentDate = date
            healthKitSetup.fetchStepCount(for: currentDate) { steps, error in
                DispatchQueue.main.async {
                    let dateKey = calendar.startOfDay(for: currentDate)
                    self.stepsData[dateKey] = steps
                    
                    completedFetches += 1
                    
                    // When all fetches are complete, sync today and yesterday if they were in the interval
                    if completedFetches == pendingFetches {
                        let intervalContainsToday = interval.contains(today)
                        let intervalContainsYesterday = interval.contains(yesterday)
                        
                        if intervalContainsToday || intervalContainsYesterday {
                            self.syncTodayAndYesterdayToFirebase()
                        }
                    }
                }
            }
            date = calendar.date(byAdding: .day, value: 1, to: date)!
        }
    }

    func totalSteps(for monthDate: Date) -> Double {
        let calendar = Calendar.current
        guard let monthInterval = calendar.dateInterval(of: .month, for: monthDate) else { return 0 }
        let stepsInMonth = stepsData.filter { $0.key >= monthInterval.start && $0.key < monthInterval.end }
        return stepsInMonth.values.reduce(0, +)
    }

    func averageSteps(for month: Date, includeFullMonth: Bool = false) -> Double {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())

        guard let startOfMonth = calendar.date(from: calendar.dateComponents([.year, .month], from: month)) else {
            return 0
        }

        let isCurrentMonth = calendar.isDate(today, equalTo: month, toGranularity: .month)
        let endDate: Date
        let daysCount: Int

        if isCurrentMonth && !includeFullMonth {
            // Ha az aktuális hónap, és nem kérjük a teljes hónapot, akkor az endDate a mai nap utáni nap, hogy a mai nap is belekerüljön
            endDate = calendar.date(byAdding: .day, value: 1, to: today)!
            daysCount = calendar.dateComponents([.day], from: startOfMonth, to: today).day! + 1
        } else {
            // Ha teljes hónapot kérünk, akkor az endDate a hónap utolsó napja
            guard let endOfMonth = calendar.date(byAdding: .month, value: 1, to: startOfMonth) else {
                return 0
            }
            endDate = endOfMonth
            daysCount = calendar.range(of: .day, in: .month, for: month)?.count ?? 0
        }

        let stepsInMonth = stepsData.filter { $0.key >= startOfMonth && $0.key < endDate }.map { $0.value }
        let totalSteps = stepsInMonth.reduce(0, +)

        return daysCount > 0 ? totalSteps / Double(daysCount) : 0
    }

    // Calculate total steps for a specific week starting on startDate
    func totalSteps(forWeekStarting startDate: Date) -> Double {
        let calendar = Calendar.current
        var total: Double = 0
        for i in 0..<7 {
            if let date = calendar.date(byAdding: .day, value: i, to: startDate) {
                total += stepsForDate(date)
            }
        }
        return total
    }

    // Calculate average steps for a specific week starting on startDate, up to today
    func averageSteps(forWeekStarting startDate: Date) -> Double {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        var totalSteps: Double = 0
        var daysCounted: Int = 0

        for i in 0..<7 {
            guard let date = calendar.date(byAdding: .day, value: i, to: startDate) else { continue }
            // Only count days up to today for the average calculation
            if date <= today {
                totalSteps += stepsForDate(date)
                daysCounted += 1
            } else {
                 // If the week extends into the future, stop counting
                 break
            }
        }
        
        // Avoid division by zero if the week hasn't started yet or no data is available
        return daysCounted > 0 ? totalSteps / Double(daysCounted) : 0
    }

    // Fetch steps for a specific week interval
    func fetchSteps(forWeekStarting startDate: Date) {
        if isPreview {
            // In preview mode, we might not need to fetch dynamically,
            // or we could generate dummy data for the requested week.
            // For now, let's just return to avoid unnecessary operations.
            // We could enhance this later if needed for previews.
            // generateDummyData(for: startDate) // Example if dummy data needed per week
            return
        }

        let calendar = Calendar.current
        // Ensure we get the start of the week according to the calendar's definition
        guard let startOfWeek = calendar.date(from: calendar.dateComponents([.yearForWeekOfYear, .weekOfYear], from: startDate)),
              let weekInterval = calendar.dateInterval(of: .weekOfYear, for: startOfWeek) else {
            print("Error: Could not calculate week interval for \(startDate)")
            return
        }

        print("Fetching steps for week interval: \(weekInterval)") // Debugging log
        fetchSteps(for: weekInterval) // Call the existing private fetch function
    }
    
    func requiredDailyAverageToReachGoal(goal: Double = 10_000, for month: Date) -> Double {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        
        // Check if we're in the current month
        guard calendar.isDate(today, equalTo: month, toGranularity: .month) else {
            return 0
        }
        
        // Get the start of the month
        guard let startOfMonth = calendar.date(from: calendar.dateComponents([.year, .month], from: month)) else {
            return 0
        }
        
        // Calculate days in month and days remaining
        guard let totalDaysInMonth = calendar.range(of: .day, in: .month, for: month)?.count else {
            return 0
        }
        
        // Calculate days passed (including today) and remaining
        let daysPassed = calendar.dateComponents([.day], from: startOfMonth, to: today).day! + 1
        let daysRemaining = totalDaysInMonth - daysPassed
        
        // If we're at or past the end of the month, return 0
        guard daysRemaining > 0 else {
            return 0
        }
        
        // Calculate total steps needed and steps already taken
        let totalNeeded = goal * Double(totalDaysInMonth)
        let stepsSoFar = totalSteps(for: month)
        
        // Calculate required average for remaining days
        let remainingNeeded = max(0, totalNeeded - stepsSoFar)
        let requiredAverage = remainingNeeded / Double(daysRemaining)
        
        return requiredAverage
    }
    
    // Manually sync today's and yesterday's step data to Firebase
    func syncTodayAndYesterdayToFirebase() {
        guard !isPreview else { return }
        
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let yesterday = calendar.date(byAdding: .day, value: -1, to: today) ?? today
        
        let todaySteps = stepsForDate(today)
        let yesterdaySteps = stepsForDate(yesterday)
        
        Task {
            await firebaseManager.saveTodayAndYesterdayStepData(
                todaySteps: Int(todaySteps), 
                yesterdaySteps: Int(yesterdaySteps)
            )
        }
    }
}
