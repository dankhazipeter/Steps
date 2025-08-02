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
    
    // Fetch today's daily standings
    func fetchDailyStandings() async {
        DispatchQueue.main.async {
            self.isLoading = true
        }
        
        // Get today's date in the format used by the database
        let today = getTodayDateString()
        
        do {
            // First, get all users
            let usersSnapshot = try await db.collection("users").getDocuments()
            var standings: [PlayerStanding] = []
            
            // For each user, get their step entry for today
            for userDoc in usersSnapshot.documents {
                let userId = userDoc.documentID
                let userData = userDoc.data()
                let userName = userData["name"] as? String ?? "Névtelen"
                
                // Get today's step entry for this user
                let stepEntryId = "\(userId)_\(today)"
                let stepDoc = try await db.collection("stepEntries").document(stepEntryId).getDocument()
                
                let steps = stepDoc.data()?["steps"] as? Int ?? 0
                
                standings.append(PlayerStanding(name: userName, steps: steps, userId: userId))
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
    
    // Get user ID from locally stored email (for Firebase queries)
    func getCurrentUserId() -> String? {
        guard let email = UserDefaults.standard.string(forKey: "profile_email"),
              !email.isEmpty else {
            return nil
        }
        // Generate user ID from email (same format as your NextJS app might use)
        return email.replacingOccurrences(of: "@", with: "_").replacingOccurrences(of: ".", with: "_")
    }
}