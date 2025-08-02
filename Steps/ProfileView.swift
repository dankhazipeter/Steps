//
//  ProfileView.swift
//  Steps
//
//  Created by Dankházi Péter on 2025. 08. 02..
//

import SwiftUI

struct ProfileView: View {
    @State private var name: String = ""
    @State private var email: String = ""
    @State private var isEditing: Bool = false
    @StateObject private var firebaseManager = FirebaseManager.shared
    
    var body: some View {
        NavigationView {
            VStack(spacing: 20) {
                // Profile Header
                VStack(spacing: 16) {
                    Image(systemName: "person.circle.fill")
                        .font(.system(size: 80))
                        .foregroundColor(.blue)
                    
                    Text("Profil")
                        .font(.largeTitle)
                        .fontWeight(.bold)
                }
                .padding(.top, 20)
                
                // Profile Form
                VStack(spacing: 20) {
                    // Name Field
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Név")
                            .font(.headline)
                            .foregroundColor(.primary)
                        
                        if isEditing {
                            TextField("Add meg a neved", text: $name)
                                .textFieldStyle(RoundedBorderTextFieldStyle())
                        } else {
                            Text(name.isEmpty ? "Név nincs megadva" : name)
                                .font(.body)
                                .foregroundColor(name.isEmpty ? .secondary : .primary)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.vertical, 8)
                        }
                    }
                    
                    // Email Field
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Email cím")
                            .font(.headline)
                            .foregroundColor(.primary)
                        
                        if isEditing {
                            TextField("Add meg az email címed", text: $email)
                                .textFieldStyle(RoundedBorderTextFieldStyle())
                                .keyboardType(.emailAddress)
                                .autocapitalization(.none)
                        } else {
                            Text(email.isEmpty ? "Email cím nincs megadva" : email)
                                .font(.body)
                                .foregroundColor(email.isEmpty ? .secondary : .primary)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.vertical, 8)
                        }
                        
                        // Email explanation
                        Text("Ezzel az email címmel (Google fiók) szinkronizálja a rendszer az adatokat a StepStreak alkalmazással.")
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.leading)
                    }
                    
                    // Daily standings
                    VStack(alignment: .leading, spacing: 12) {
                        Text("StepStreak napi állás")
                            .font(.headline)
                            .foregroundColor(.primary)
                        
                        if firebaseManager.isLoading {
                            HStack {
                                ProgressView()
                                    .scaleEffect(0.8)
                                Text("Betöltés...")
                                    .font(.body)
                                    .foregroundColor(.secondary)
                                Spacer()
                            }
                        } else {
                            VStack(spacing: 8) {
                                ForEach(Array(firebaseManager.dailyStandings.enumerated()), id: \.offset) { index, player in
                                    HStack {
                                        // Position number
                                        Text("\(index + 1).")
                                            .font(.body)
                                            .fontWeight(.medium)
                                            .foregroundColor(.secondary)
                                            .frame(width: 25, alignment: .leading)
                                        
                                        // Player name
                                        Text(player.name)
                                            .font(.body)
                                            .foregroundColor(.primary)
                                        
                                        Spacer()
                                        
                                        // Steps count
                                        Text("\(player.steps.formattedWithSeparator)")
                                            .font(.body)
                                            .fontWeight(.medium)
                                            .foregroundColor(.primary)
                                    }
                                    .padding(.vertical, 2)
                                }
                                
                                if firebaseManager.dailyStandings.isEmpty {
                                    Text("Még nincsenek mai adatok")
                                        .font(.body)
                                        .foregroundColor(.secondary)
                                        .italic()
                                }
                            }
                        }
                    }
                }
                .padding(.horizontal, 20)
                
                Spacer()
                
                // Edit/Save Button - positioned exactly like "Adatok frissítése" button
                Button(action: {
                    if isEditing {
                        saveProfile()
                    }
                    isEditing.toggle()
                }) {
                    Text(isEditing ? "Mentés" : "Szerkesztés")
                        .font(.headline)
                        .padding()
                        .frame(maxWidth: .infinity)
                        .background(Color.blue)
                        .foregroundColor(.white)
                        .cornerRadius(10)
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 16)
            }
            .navigationBarHidden(true)
        }
        .onAppear {
            loadProfile()
            Task {
                await firebaseManager.fetchDailyStandings()
            }
        }
    }
    
    private func loadProfile() {
        // Load saved profile data from UserDefaults
        name = UserDefaults.standard.string(forKey: "profile_name") ?? ""
        email = UserDefaults.standard.string(forKey: "profile_email") ?? ""
    }
    
    private func saveProfile() {
        // Save profile data to UserDefaults only
        UserDefaults.standard.set(name, forKey: "profile_name")
        UserDefaults.standard.set(email, forKey: "profile_email")
    }
}

#Preview {
    ProfileView()
}