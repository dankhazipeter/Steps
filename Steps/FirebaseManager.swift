//
//  FirebaseManager.swift
//  Steps
//
//  Created by Dankházi Péter on 2025. 08. 02..
//

import Foundation
import FirebaseCore
import FirebaseFirestore

struct PlayerStanding {
    let name: String
    let value: Int // Can be steps or points
    let userId: String
}

class FirebaseManager: ObservableObject {
    static let shared = FirebaseManager()
    private let db = Firestore.firestore()
    
    @Published var todayStandings: [PlayerStanding] = []
    @Published var yesterdayStandings: [PlayerStanding] = []
    @Published var totalPointsStandings: [PlayerStanding] = []
    @Published var isLoading: Bool = false
    
    private init() {
        // Firebase is configured in the App delegate
    }
    
    // Fetch today's standings
    func fetchTodayStandings() async {
        await fetchStandingsForDate(getTodayDateString(), isToday: true)
    }
    
    // Fetch yesterday's standings
    func fetchYesterdayStandings() async {
        await fetchStandingsForDate(getYesterdayDateString(), isToday: false)
    }
    
    // Fetch total points standings
    func fetchTotalPointsStandings() async {
        DispatchQueue.main.async {
            self.isLoading = true
        }
        
        do {
            // Get all users
            let usersSnapshot = try await db.collection("users").getDocuments()
            let users = usersSnapshot.documents.map { doc in
                let data = doc.data()
                return (
                    id: doc.documentID,
                    name: data["name"] as? String ?? "Névtelen",
                    email: data["email"] as? String ?? ""
                )
            }
            
            // Get all step entries
            let stepEntriesSnapshot = try await db.collection("stepEntries").getDocuments()
            
            // Create a dictionary of userId -> total points
            var userPoints: [String: Int] = [:]
            users.forEach { user in
                userPoints[user.id] = 0
            }
            
            stepEntriesSnapshot.documents.forEach { doc in
                let data = doc.data()
                if let userId = data["userId"] as? String,
                   let points = data["points"] as? Int,
                   userPoints[userId] != nil {
                    userPoints[userId]! += points
                }
            }
            
            // Create standings and sort by points
            var standings: [PlayerStanding] = []
            for user in users {
                let points = userPoints[user.id] ?? 0
                standings.append(PlayerStanding(name: user.name, value: points, userId: user.id))
            }
            
            // Sort by points (descending order)
            standings.sort { $0.value > $1.value }
            
            DispatchQueue.main.async {
                self.totalPointsStandings = standings
                self.isLoading = false
            }
        } catch {
            print("Error fetching total points standings: \(error)")
            DispatchQueue.main.async {
                self.isLoading = false
            }
        }
    }
    
    // Helper function to fetch standings for a specific date
    private func fetchStandingsForDate(_ date: String, isToday: Bool) async {
        DispatchQueue.main.async {
            self.isLoading = true
        }
        
        do {
            // Get all users
            let usersSnapshot = try await db.collection("users").getDocuments()
            let users = usersSnapshot.documents.map { doc in
                let data = doc.data()
                return (
                    id: doc.documentID,
                    name: data["name"] as? String ?? "Névtelen",
                    email: data["email"] as? String ?? ""
                )
            }
            
            // Get step entries for the date
            let stepEntriesQuery = db.collection("stepEntries").whereField("date", isEqualTo: date)
            let stepEntriesSnapshot = try await stepEntriesQuery.getDocuments()
            
            // Create a dictionary of userId -> steps for the date
            var userSteps: [String: Int] = [:]
            users.forEach { user in
                userSteps[user.id] = 0
            }
            
            stepEntriesSnapshot.documents.forEach { doc in
                let data = doc.data()
                if let userId = data["userId"] as? String,
                   let steps = data["steps"] as? Int,
                   userSteps[userId] != nil {
                    userSteps[userId] = steps
                }
            }
            
            // Create standings and sort by steps
            var standings: [PlayerStanding] = []
            for user in users {
                let steps = userSteps[user.id] ?? 0
                standings.append(PlayerStanding(name: user.name, value: steps, userId: user.id))
            }
            
            // Sort by steps (descending order)
            standings.sort { $0.value > $1.value }
            
            DispatchQueue.main.async {
                if isToday {
                    self.todayStandings = standings
                } else {
                    self.yesterdayStandings = standings
                }
                self.isLoading = false
            }
        } catch {
            print("Error fetching standings for \(date): \(error)")
            DispatchQueue.main.async {
                self.isLoading = false
            }
        }
    }
    
    // Get today's date in the format used by the database (YYYY-MM-DD)
    private func getTodayDateString() -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: Date())
    }
    
    // Get yesterday's date in the format used by the database (YYYY-MM-DD)
    private func getYesterdayDateString() -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        let yesterday = Calendar.current.date(byAdding: .day, value: -1, to: Date()) ?? Date()
        return formatter.string(from: yesterday)
    }
    


}