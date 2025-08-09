import Foundation
#if canImport(CryptoKit)
import CryptoKit
#endif

struct User: Codable {
    let username: String
    let passwordHash: String
    let isAdmin: Bool
    let registrationDate: Date
    var email: String? = nil
    var lastLogin: Date? = nil
    var isLocked: Bool = false
    var failedLoginAttempts: Int = 0
    var passwordResetToken: String? = nil
    var passwordResetExpiry: Date? = nil
    var avatarURL: String? = nil // Local file path or remote URL
    // You can add more user properties here, e.g. profile, etc.
    /// Update profile for the current user (username, email, avatar)
    func updateProfile(newUsername: String?, newEmail: String?, newAvatarURL: String?) -> Bool {
        guard var user = loggedInUser else { return false }
        // Username change: must be unique and not empty
        if let newUsername = newUsername, !newUsername.isEmpty, newUsername != user.username {
            guard users[newUsername] == nil else { return false }
            users.removeValue(forKey: user.username)
            user.username = newUsername
        }
        if let newEmail = newEmail { user.email = newEmail }
        if let newAvatarURL = newAvatarURL { user.avatarURL = newAvatarURL }
        users[user.username] = user
        loggedInUser = user
        saveUsers()
        return true
    }
}

extension UserManager {
    /// Password reset request: generates a token and expiry (admin or self)
    func requestPasswordReset(username: String) -> String? {
        guard let user = users[username], isCurrentUserAdmin() || loggedInUser?.username == username else { return nil }
        let token = UUID().uuidString
        let expiry = Date().addingTimeInterval(3600) // 1 hour expiry
        var updatedUser = user
        updatedUser.passwordResetToken = token
        updatedUser.passwordResetExpiry = expiry
        users[username] = updatedUser
        saveUsers()
        return token
    }

    /// Complete password reset with token
    func resetPasswordWithToken(username: String, token: String, newPassword: String) -> Bool {
        guard var user = users[username],
              let storedToken = user.passwordResetToken,
              let expiry = user.passwordResetExpiry,
              storedToken == token,
              expiry > Date() else { return false }
        user.passwordHash = hashPassword(newPassword)
        user.passwordResetToken = nil
        user.passwordResetExpiry = nil
        user.failedLoginAttempts = 0
        users[username] = user
        saveUsers()
        return true
    }

    /// Lock a user account (admin only, cannot lock self)
    func lockUser(username: String) -> Bool {
        guard isCurrentUserAdmin(), var user = users[username], loggedInUser?.username != username else { return false }
        if user.isLocked { return false }
        user.isLocked = true
        users[username] = user
        saveUsers()
        return true
    }

    /// Unlock a user account (admin only)
    func unlockUser(username: String) -> Bool {
        guard isCurrentUserAdmin(), var user = users[username] else { return false }
        if !user.isLocked { return false }
        user.isLocked = false
        users[username] = user
        saveUsers()
        return true
    }
}


class UserManager {
    static let shared = UserManager()
    private var users: [String: User] = [:] // username: User
    private var loggedInUser: User?

    // Raffle tracking
    private var weeklyEntries: Set<String> = [] // usernames entered this week
    private var monthlyEntries: Set<String> = [] // usernames entered this month
    private var weeklyWinnersHistory: [(username: String, date: Date)] = []
    private var monthlyWinnersHistory: [(username: String, date: Date)] = []
    private var lastWeeklyRaffle: Date?
    private var lastMonthlyRaffle: Date?

    // Configurable: allow multiple entries per user per period
    var allowMultipleEntries: Bool = false

    // User persistence keys
    private let usersKey = "usersKey"

    private let weeklyEntriesKey = "weeklyEntriesKey"
    private let monthlyEntriesKey = "monthlyEntriesKey"
    private let weeklyWinnersHistoryKey = "weeklyWinnersHistoryKey"
    private let monthlyWinnersHistoryKey = "monthlyWinnersHistoryKey"
    private let lastWeeklyRaffleKey = "lastWeeklyRaffleKey"
    private let lastMonthlyRaffleKey = "lastMonthlyRaffleKey"

    private init() {
        loadUsers()
        if users.isEmpty {
            // For demo: add a default admin user
            _ = register(username: "admin", password: "admin123", isAdmin: true)
            _ = register(username: "J713", password: "9969", isAdmin: false)
        }
        loadRaffleData()
    }

    // MARK: - Persistence for Users
    private func saveUsers() {
        if let data = try? JSONEncoder().encode(users) {
            UserDefaults.standard.set(data, forKey: usersKey)
        }
    }

    private func loadUsers() {
        if let data = UserDefaults.standard.data(forKey: usersKey),
           let decoded = try? JSONDecoder().decode([String: User].self, from: data) {
            users = decoded
        }
    }

    // MARK: - Persistence for Raffle Data
    private func saveRaffleData() {
        let weeklyArray = Array(weeklyEntries)
        let monthlyArray = Array(monthlyEntries)
        UserDefaults.standard.set(weeklyArray, forKey: weeklyEntriesKey)
        UserDefaults.standard.set(monthlyArray, forKey: monthlyEntriesKey)
        UserDefaults.standard.set(weeklyWinnersHistory.map { [$0.username, String($0.date.timeIntervalSince1970)] }, forKey: weeklyWinnersHistoryKey)
        UserDefaults.standard.set(monthlyWinnersHistory.map { [$0.username, String($0.date.timeIntervalSince1970)] }, forKey: monthlyWinnersHistoryKey)
        if let lastWeekly = lastWeeklyRaffle {
            UserDefaults.standard.set(lastWeekly.timeIntervalSince1970, forKey: lastWeeklyRaffleKey)
        }
        if let lastMonthly = lastMonthlyRaffle {
            UserDefaults.standard.set(lastMonthly.timeIntervalSince1970, forKey: lastMonthlyRaffleKey)
        }
    }

    private func loadRaffleData() {
        if let weeklyArray = UserDefaults.standard.array(forKey: weeklyEntriesKey) as? [String] {
            weeklyEntries = Set(weeklyArray)
        }
        if let monthlyArray = UserDefaults.standard.array(forKey: monthlyEntriesKey) as? [String] {
            monthlyEntries = Set(monthlyArray)
        }
        if let weeklyHistory = UserDefaults.standard.array(forKey: weeklyWinnersHistoryKey) as? [[String]] {
            weeklyWinnersHistory = weeklyHistory.compactMap {
                if $0.count == 2, let time = Double($0[1]) {
                    return (username: $0[0], date: Date(timeIntervalSince1970: time))
                }
                return nil
            }
        }
        if let monthlyHistory = UserDefaults.standard.array(forKey: monthlyWinnersHistoryKey) as? [[String]] {
            monthlyWinnersHistory = monthlyHistory.compactMap {
                if $0.count == 2, let time = Double($0[1]) {
                    return (username: $0[0], date: Date(timeIntervalSince1970: time))
                }
                return nil
            }
        }
        if let lastWeekly = UserDefaults.standard.value(forKey: lastWeeklyRaffleKey) as? Double {
            lastWeeklyRaffle = Date(timeIntervalSince1970: lastWeekly)
        }
        if let lastMonthly = UserDefaults.standard.value(forKey: lastMonthlyRaffleKey) as? Double {
            lastMonthlyRaffle = Date(timeIntervalSince1970: lastMonthly)
        }
    }


    /// Register a new user. Returns true if successful, false if username exists.
    func register(username: String, password: String, isAdmin: Bool = false) -> Bool {
        guard users[username] == nil else { return false } // User exists
        let hash = hashPassword(password)
        let user = User(username: username, passwordHash: hash, isAdmin: isAdmin, registrationDate: Date())
        users[username] = user
        saveUsers()
        return true
    }

    // MARK: - Raffle & Giveaway

    /// Enter the current user into the weekly raffle
    /// Returns true if entry was successful, false if already entered (unless multiple entries allowed)
    func enterWeeklyRaffle() -> Bool {
        guard let user = loggedInUser else { return false }
        if !allowMultipleEntries && weeklyEntries.contains(user.username) {
            return false
        }
        weeklyEntries.insert(user.username)
        saveRaffleData()
        return true
    }

    /// Enter the current user into the monthly raffle
    /// Returns true if entry was successful, false if already entered (unless multiple entries allowed)
    func enterMonthlyRaffle() -> Bool {
        guard let user = loggedInUser else { return false }
        if !allowMultipleEntries && monthlyEntries.contains(user.username) {
            return false
        }
        monthlyEntries.insert(user.username)
        saveRaffleData()
        return true
    }

    /// Pick a random weekly winner (admin only)
    /// Returns the winner's username, or nil if no entries
    func pickWeeklyWinner() -> String? {
        guard !weeklyEntries.isEmpty else { return nil }
        let winner = weeklyEntries.randomElement()!
        let now = Date()
        weeklyWinnersHistory.append((username: winner, date: now))
        lastWeeklyRaffle = now
        weeklyEntries.removeAll()
        saveRaffleData()
        return winner
    }

    /// Pick a random monthly winner (admin only)
    /// Returns the winner's username, or nil if no entries
    func pickMonthlyWinner() -> String? {
        guard !monthlyEntries.isEmpty else { return nil }
        let winner = monthlyEntries.randomElement()!
        let now = Date()
        monthlyWinnersHistory.append((username: winner, date: now))
        lastMonthlyRaffle = now
        monthlyEntries.removeAll()
        saveRaffleData()
        return winner
    }

    /// Get the date of the last weekly raffle
    func lastWeeklyRaffleDate() -> Date? {
        return lastWeeklyRaffle
    }

    /// Get the date of the last monthly raffle
    func lastMonthlyRaffleDate() -> Date? {
        return lastMonthlyRaffle
    }

    /// Get all current weekly raffle entries
    func getWeeklyEntries() -> [String] {
        return Array(weeklyEntries)
    }

    /// Get all current monthly raffle entries
    func getMonthlyEntries() -> [String] {
        return Array(monthlyEntries)
    }

    /// Get history of weekly winners
    func getWeeklyWinnersHistory() -> [(username: String, date: Date)] {
        return weeklyWinnersHistory
    }

    /// Get history of monthly winners
    func getMonthlyWinnersHistory() -> [(username: String, date: Date)] {
        return monthlyWinnersHistory
    }

    /// Reset all raffle data (for admin/testing)
    func resetRaffleData() {
        weeklyEntries.removeAll()
        monthlyEntries.removeAll()
        weeklyWinnersHistory.removeAll()
        monthlyWinnersHistory.removeAll()
        lastWeeklyRaffle = nil
        lastMonthlyRaffle = nil
        saveRaffleData()
    }



    /// Login with username and password. Returns true if successful.
    func login(username: String, password: String) -> Bool {
        guard var user = users[username] else { return false }
        if user.isLocked { return false }
        if user.passwordHash == hashPassword(password) {
            user.lastLogin = Date()
            user.failedLoginAttempts = 0
            users[username] = user
            loggedInUser = user
            saveUsers()
            return true
        } else {
            user.failedLoginAttempts += 1
            // Lock account after 5 failed attempts
            if user.failedLoginAttempts >= 5 {
                user.isLocked = true
            }
            users[username] = user
            saveUsers()
            return false
        }
    }
    /// Unlock all locked users (admin only)
    func unlockAllUsers() -> Int {
        guard isCurrentUserAdmin() else { return 0 }
        var count = 0
        for (username, var user) in users {
            if user.isLocked {
                user.isLocked = false
                user.failedLoginAttempts = 0
                users[username] = user
                count += 1
            }
        }
        saveUsers()
        return count
    }
    /// Audit log: returns a summary of user activity (admin only)
    func auditLog() -> [String] {
        guard isCurrentUserAdmin() else { return [] }
        return users.values.map { user in
            "User: \(user.username), Admin: \(user.isAdmin), Locked: \(user.isLocked), Last Login: \(user.lastLogin?.description ?? "never"), Registered: \(user.registrationDate), Email: \(user.email ?? "none")"
        }
    }
    /// Update email for the current user
    func updateEmail(newEmail: String) -> Bool {
        guard var user = loggedInUser else { return false }
        user.email = newEmail
        users[user.username] = user
        loggedInUser = user
        saveUsers()
        return true
    }

    /// Get a user's info by username (admin only)
    func userInfo(username: String) -> User? {
        guard isCurrentUserAdmin() else { return nil }
        return users[username]
    }

    /// Returns true if the current user is an admin
    func isCurrentUserAdmin() -> Bool {
        return loggedInUser?.isAdmin ?? false
    }

    /// Promote a user to admin (admin only)
    func promoteToAdmin(username: String) -> Bool {
        guard isCurrentUserAdmin(), var user = users[username] else { return false }
        if user.isAdmin { return false }
        let updatedUser = User(username: user.username, passwordHash: user.passwordHash, isAdmin: true, registrationDate: user.registrationDate)
        users[username] = updatedUser
        saveUsers()
        return true
    }

    /// Demote a user from admin (admin only, cannot demote self)
    func demoteFromAdmin(username: String) -> Bool {
        guard isCurrentUserAdmin(), var user = users[username], loggedInUser?.username != username else { return false }
        if !user.isAdmin { return false }
        let updatedUser = User(username: user.username, passwordHash: user.passwordHash, isAdmin: false, registrationDate: user.registrationDate)
        users[username] = updatedUser
        saveUsers()
        return true
    }

    /// Delete a user (admin only, cannot delete self)
    func deleteUser(username: String) -> Bool {
        guard isCurrentUserAdmin(), users[username] != nil, loggedInUser?.username != username else { return false }
        users.removeValue(forKey: username)
        saveUsers()
        return true
    }

    /// List all users (admin only)
    func allUsers() -> [User] {
        guard isCurrentUserAdmin() else { return [] }
        return Array(users.values)
    }

    func logout() {
        loggedInUser = nil
    }

    func isLoggedIn() -> Bool {
        return loggedInUser != nil
    }

    func currentUser() -> User? {
        return loggedInUser
    }

    private func hashPassword(_ password: String) -> String {
#if canImport(CryptoKit)
        if let data = password.data(using: .utf8) {
            let hash = SHA256.hash(data: data)
            return hash.compactMap { String(format: "%02x", $0) }.joined()
        }
        return password
#else
        // Fallback: simple hash for demo purposes. Use a secure hash in production!
        return String(password.reversed())
#endif
    }
    /// Change password for the current user
    func changePassword(oldPassword: String, newPassword: String) -> Bool {
        guard let user = loggedInUser, user.passwordHash == hashPassword(oldPassword) else { return false }
        let updatedUser = User(username: user.username, passwordHash: hashPassword(newPassword), isAdmin: user.isAdmin, registrationDate: user.registrationDate)
        users[user.username] = updatedUser
        loggedInUser = updatedUser
        saveUsers()
        return true
    }

    /// Get user info for the current user
    func currentUserInfo() -> User? {
        return loggedInUser
    }

    /// Search users by username or email (admin only)
    func searchUsers(query: String) -> [User] {
        guard isCurrentUserAdmin() else { return [] }
        let lower = query.lowercased()
        return users.values.filter { $0.username.lowercased().contains(lower) || ($0.email?.lowercased().contains(lower) ?? false) }
    }
}
