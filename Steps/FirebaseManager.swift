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
    
    // Get user ID from locally stored email (for Firebase queries)
    func getCurrentUserId() -> String? {
        guard let email = UserDefaults.standard.string(forKey: "profile_email"),
              !email.isEmpty else {
            return nil
        }
        // Generate user ID from email (same format as your NextJS app might use)
        return email.replacingOccurrences(of: "@", with: "_").replacingOccurrences(of: ".", with: "_")
    }
    
    // Save today's and yesterday's step data to Firebase
    func saveTodayAndYesterdayStepData(todaySteps: Int, yesterdaySteps: Int) async {
        guard let email = UserDefaults.standard.string(forKey: "profile_email"),
              !email.isEmpty else {
            print("No email configured, skipping Firebase sync")
            return
        }
        
        do {
            // First, get user by email to find the real userId
            guard let user = try await getUserByEmail(email: email) else {
                print("User not found with email: \(email)")
                return
            }
            
            let today = getTodayDateString()
            let yesterday = getYesterdayDateString()
            
            // Save today's data
            let todayPoints = calculatePoints(steps: todaySteps)
            try await addStepEntry(userId: user.id, date: today, steps: todaySteps, points: todayPoints)
            print("Successfully synced today's step data to Firebase: \(todaySteps) steps for \(today)")
            
            // Save yesterday's data
            let yesterdayPoints = calculatePoints(steps: yesterdaySteps)
            try await addStepEntry(userId: user.id, date: yesterday, steps: yesterdaySteps, points: yesterdayPoints)
            print("Successfully synced yesterday's step data to Firebase: \(yesterdaySteps) steps for \(yesterday)")
            
        } catch {
            print("Error saving step data to Firebase: \(error)")
        }
    }
    
    // Get user by email (same as NextJS getUserByEmail)
    private func getUserByEmail(email: String) async throws -> (id: String, name: String, email: String)? {
        let q = db.collection("users").whereField("email", isEqualTo: email)
        let querySnapshot = try await q.getDocuments()
        
        if !querySnapshot.documents.isEmpty {
            let doc = querySnapshot.documents[0]
            let data = doc.data()
            return (
                id: doc.documentID,
                name: data["name"] as? String ?? "Névtelen",
                email: data["email"] as? String ?? email
            )
        }
        return nil
    }
    
    // Add step entry with upsert (same as NextJS addStepEntry)
    private func addStepEntry(userId: String, date: String, steps: Int, points: Int) async throws {
        // Create a unique document ID based on userId and date
        let documentId = "\(userId)_\(date)"
        let docRef = db.collection("stepEntries").document(documentId)
        
        let stepData: [String: Any] = [
            "userId": userId,
            "date": date,
            "steps": steps,
            "points": points,
            "recordedAt": Timestamp(date: Date())
        ]
        
        // Use setDoc to overwrite if exists, create if doesn't exist (upsert)
        try await docRef.setData(stepData)
    }
    
    // Calculate points based on steps (same logic as NextJS)
    private func calculatePoints(steps: Int) -> Int {
        if steps >= 20000 { return 3 }
        if steps >= 15000 { return 2 }
        if steps >= 10000 { return 1 }
        return 0
    }
}