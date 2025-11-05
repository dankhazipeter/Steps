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
    @State private var apiPassword: String = ""
    @State private var isEditing: Bool = false
    @State private var isPasswordFieldFocused: Bool = false
    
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
                    
                    // API Password Field
                    VStack(alignment: .leading, spacing: 8) {
                        Text("API Jelszó")
                            .font(.headline)
                            .foregroundColor(.primary)
                        
                        if isEditing {
                            SecureField("Add meg az API jelszót", text: $apiPassword)
                                .textFieldStyle(RoundedBorderTextFieldStyle())
                                .onTapGesture {
                                    if !isPasswordFieldFocused {
                                        apiPassword = ""
                                        isPasswordFieldFocused = true
                                    }
                                }
                        } else {
                            Text(apiPassword.isEmpty ? "API jelszó nincs megadva" : String(repeating: "*", count: 8))
                                .font(.body)
                                .foregroundColor(apiPassword.isEmpty ? .secondary : .primary)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.vertical, 8)
                        }
                        
                        // Password explanation
                        Text("Ez a jelszó szükséges az API adatok küldéséhez.")
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.leading)
                    }
                }
                .padding(.horizontal, 20)
                
                Spacer()
                
                // Edit/Save Button - positioned exactly like "Adatok frissítése" button
                Button(action: {
                    if isEditing {
                        saveProfile()
                        isPasswordFieldFocused = false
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
        }
    }
    
    private func loadProfile() {
        // Load saved profile data from UserDefaults
        name = UserDefaults.standard.string(forKey: "profile_name") ?? ""
        email = UserDefaults.standard.string(forKey: "profile_email") ?? ""
        apiPassword = UserDefaults.standard.string(forKey: "profile_api_password") ?? ""
    }
    
    private func saveProfile() {
        // Save profile data to UserDefaults only
        UserDefaults.standard.set(name, forKey: "profile_name")
        UserDefaults.standard.set(email, forKey: "profile_email")
        UserDefaults.standard.set(apiPassword, forKey: "profile_api_password")
    }
}

#Preview {
    ProfileView()
}