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
    let steps: Int
    let userId: String
}

class FirebaseManager: ObservableObject {
    static let shared = FirebaseManager()
    private let db = Firestore.firestore()
    
    @Published var dailyStandings: [PlayerStanding] = []
    @Published var isLoading: Bool = false
    
    private init() {
        // Firebase is configured in the App delegate
    }
    
    // Fetch today's daily standings (same logic as NextJS getStepsLeaderboardForDate)
    func fetchDailyStandings() async {
        DispatchQueue.main.async {
            self.isLoading = true
        }
        
        let today = getTodayDateString()
        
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
            
            // Get step entries for today
            let stepEntriesQuery = db.collection("stepEntries").whereField("date", isEqualTo: today)
            let stepEntriesSnapshot = try await stepEntriesQuery.getDocuments()
            
            // Create a dictionary of userId -> steps for today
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
                standings.append(PlayerStanding(name: user.name, steps: steps, userId: user.id))
            }
            
            // Sort by steps (descending order)
            standings.sort { $0.steps > $1.steps }
            
            DispatchQueue.main.async {
                self.dailyStandings = standings
                self.isLoading = false
            }
        } catch {
            print("Error fetching daily standings: \(error)")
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