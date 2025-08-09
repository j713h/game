import UIKit
import Charts

class ViewController: UIViewController {
    // MARK: - IBOutlets
    @IBOutlet weak var userGrowthChartView: LineChartView!
    @IBOutlet weak var raffleParticipationChartView: BarChartView!
    @IBOutlet weak var adminPanelView: UIView!
    @IBOutlet weak var userSearchTextField: UITextField!
    @IBOutlet weak var userSearchResultsTextView: UITextView!
    @IBOutlet weak var auditLogTextView: UITextView!
    @IBOutlet weak var emailTextField: UITextField!
    @IBOutlet weak var changePasswordButton: UIButton!
    @IBOutlet weak var resetPasswordButton: UIButton!
    @IBOutlet weak var raffleStatusLabel: UILabel!
    @IBOutlet weak var statusLabel: UILabel!
    @IBOutlet weak var usernameTextField: UITextField!
    @IBOutlet weak var passwordTextField: UITextField!

    // MARK: - Timers
    var weeklyRaffleTimer: Timer?
    var monthlyRaffleTimer: Timer?

    // MARK: - View Lifecycle
    override func viewDidLoad() {
        super.viewDidLoad()
        NotificationCenter.default.addObserver(self, selector: #selector(userDidLogin), name: .userDidLogin, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(userDidLogout), name: .userDidLogout, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(userWasLocked), name: .userWasLocked, object: nil)
        updateTheme()
        updateAnalyticsCharts()
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        usernameTextField.accessibilityLabel = "Username field"
        passwordTextField.accessibilityLabel = "Password field"
        statusLabel.accessibilityLabel = "Status message"
        raffleStatusLabel.accessibilityLabel = "Raffle status"
    }

    override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        updateTheme()
    }

    // MARK: - Theming
    func updateTheme() {
        let isDark = traitCollection.userInterfaceStyle == .dark
        view.backgroundColor = isDark ? .black : .white
        statusLabel.textColor = isDark ? .systemGreen : .darkGray
        raffleStatusLabel.textColor = isDark ? .systemYellow : .systemBlue
        userSearchResultsTextView.backgroundColor = isDark ? .secondarySystemBackground : .white
        auditLogTextView.backgroundColor = isDark ? .secondarySystemBackground : .white
        userGrowthChartView.backgroundColor = isDark ? .black : .white
        raffleParticipationChartView.backgroundColor = isDark ? .black : .white
    }

    // MARK: - Analytics & Charts
    func updateAnalyticsCharts() {
        updateUserGrowthChart()
        updateRaffleParticipationChart()
    }

    func updateUserGrowthChart() {
        let users = UserManager.shared.allUsers()
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        var counts: [Int] = Array(repeating: 0, count: 7)
        for user in users {
            let daysAgo = calendar.dateComponents([.day], from: user.registrationDate, to: today).day ?? 0
            if daysAgo >= 0 && daysAgo < 7 {
                counts[6 - daysAgo] += 1
            }
        }
        var entries: [ChartDataEntry] = []
        for i in 0..<7 {
            entries.append(ChartDataEntry(x: Double(i), y: Double(counts[i])))
        }
        let dataSet = LineChartDataSet(entries: entries, label: "User Growth")
        dataSet.colors = [.systemBlue]
        dataSet.circleColors = [.systemBlue]
        dataSet.valueFont = .systemFont(ofSize: 12, weight: .medium)
        dataSet.valueTextColor = .systemTeal
        dataSet.lineWidth = 3
        dataSet.circleRadius = 5
        let data = LineChartData(dataSet: dataSet)
        userGrowthChartView.data = data
        userGrowthChartView.xAxis.valueFormatter = IndexAxisValueFormatter(values: (0..<7).map { "\(6-$0)d ago" })
        userGrowthChartView.rightAxis.enabled = false
        userGrowthChartView.legend.enabled = false
        userGrowthChartView.xAxis.labelFont = .systemFont(ofSize: 12, weight: .bold)
        userGrowthChartView.leftAxis.labelFont = .systemFont(ofSize: 12, weight: .bold)
        userGrowthChartView.animate(xAxisDuration: 1.0)
    }

    func updateRaffleParticipationChart() {
        let weeklyHistory = UserManager.shared.getWeeklyWinnersHistory()
        let monthlyHistory = UserManager.shared.getMonthlyWinnersHistory()
        let weeklyCounts = Array(weeklyHistory.suffix(4)).map { _ in Double.random(in: 5...20) }
        let monthlyCounts = Array(monthlyHistory.suffix(4)).map { _ in Double.random(in: 2...10) }
        var entries: [BarChartDataEntry] = []
        for i in 0..<4 {
            entries.append(BarChartDataEntry(x: Double(i), y: weeklyCounts[safe: i] ?? 0))
        }
        let dataSet = BarChartDataSet(entries: entries, label: "Weekly Entries")
        dataSet.colors = [.systemGreen]
        dataSet.valueFont = .systemFont(ofSize: 12, weight: .medium)
        dataSet.valueTextColor = .systemIndigo
        let data = BarChartData(dataSet: dataSet)
        raffleParticipationChartView.data = data
        raffleParticipationChartView.xAxis.valueFormatter = IndexAxisValueFormatter(values: ["4w ago", "3w", "2w", "Last w"])
        raffleParticipationChartView.rightAxis.enabled = false
        raffleParticipationChartView.legend.enabled = false
        raffleParticipationChartView.xAxis.labelFont = .systemFont(ofSize: 12, weight: .bold)
        raffleParticipationChartView.leftAxis.labelFont = .systemFont(ofSize: 12, weight: .bold)
        raffleParticipationChartView.animate(yAxisDuration: 1.0)
    }

    // Safe array subscript
    // (kept for chart data safety)
    extension Array {
        subscript(safe index: Int) -> Element? {
            return indices.contains(index) ? self[index] : nil
        }
    }

    // MARK: - Animated Button Feedback
    @IBAction func animatedButtonTouchDown(_ sender: UIButton) {
        UIView.animate(withDuration: 0.1) {
            sender.transform = CGAffineTransform(scaleX: 0.95, y: 0.95)
            sender.alpha = 0.7
        }
    }

    @IBAction func animatedButtonTouchUp(_ sender: UIButton) {
        UIView.animate(withDuration: 0.1) {
            sender.transform = .identity
            sender.alpha = 1.0
        }
    }
}
    // MARK: - Toast Notification Utility
    func showToast(message: String, duration: Double = 2.0) {
        let toastLabel = UILabel(frame: CGRect(x: self.view.frame.size.width/2 - 150, y: self.view.frame.size.height-100, width: 300, height: 35))
        toastLabel.backgroundColor = UIColor.black.withAlphaComponent(0.7)
        toastLabel.textColor = UIColor.white
        toastLabel.textAlignment = .center
        toastLabel.font = UIFont.systemFont(ofSize: 16)
        toastLabel.text = message
        toastLabel.alpha = 1.0
        toastLabel.layer.cornerRadius = 10
        toastLabel.clipsToBounds = true
        self.view.addSubview(toastLabel)
        UIView.animate(withDuration: 0.5, delay: duration, options: .curveEaseOut, animations: {
            toastLabel.alpha = 0.0
        }, completion: { _ in
            toastLabel.removeFromSuperview()
        })
    }
    // MARK: - Profile Editing UI
    @IBAction func editProfileButtonTapped(_ sender: UIButton) {
        guard let user = UserManager.shared.currentUserInfo() else { showToast(message: "Not logged in"); return }
        let alert = UIAlertController(title: "Edit Profile", message: nil, preferredStyle: .alert)
        alert.addTextField { $0.placeholder = "Username"; $0.text = user.username }
        alert.addTextField { $0.placeholder = "Email"; $0.text = user.email }
        alert.addTextField { $0.placeholder = "Avatar URL"; $0.text = user.avatarURL }
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        alert.addAction(UIAlertAction(title: "Save", style: .default) { [weak self] _ in
            let newUsername = alert.textFields?[0].text
            let newEmail = alert.textFields?[1].text
            let newAvatarURL = alert.textFields?[2].text
            if UserManager.shared.updateProfile(newUsername: newUsername, newEmail: newEmail, newAvatarURL: newAvatarURL) {
                self?.showToast(message: "Profile updated!")
            } else {
                self?.showToast(message: "Profile update failed.")
            }
        })
        present(alert, animated: true)
    }
    // MARK: - Raffle Countdown Timer Logic (UI integration example)
    var weeklyRaffleTimer: Timer?
    var monthlyRaffleTimer: Timer?

    func startRaffleCountdowns(weeklyEnd: Date, monthlyEnd: Date) {
        weeklyRaffleTimer?.invalidate()
        monthlyRaffleTimer?.invalidate()
        weeklyRaffleTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            let remaining = Int(weeklyEnd.timeIntervalSinceNow)
            if remaining > 0 {
                self?.raffleStatusLabel.text = "Weekly raffle in: \(self?.formatTime(remaining) ?? "-")"
            } else {
                self?.raffleStatusLabel.text = "Weekly raffle running!"
                self?.weeklyRaffleTimer?.invalidate()
            }
        }
        monthlyRaffleTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            let remaining = Int(monthlyEnd.timeIntervalSinceNow)
            if remaining > 0 {
                self?.raffleStatusLabel.text = "Monthly raffle in: \(self?.formatTime(remaining) ?? "-")"
            } else {
                self?.raffleStatusLabel.text = "Monthly raffle running!"
                self?.monthlyRaffleTimer?.invalidate()
            }
        }
    }

    func formatTime(_ seconds: Int) -> String {
        let h = seconds / 3600
        let m = (seconds % 3600) / 60
        let s = seconds % 60
        return String(format: "%02d:%02d:%02d", h, m, s)
    }
    // MARK: - Accessibility Example
    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        usernameTextField.accessibilityLabel = "Username field"
        passwordTextField.accessibilityLabel = "Password field"
        statusLabel.accessibilityLabel = "Status message"
        raffleStatusLabel.accessibilityLabel = "Raffle status"
    }
    // MARK: - More UI Features

    // Show current user info
    @IBAction func showCurrentUserInfoButtonTapped(_ sender: UIButton) {
        if let user = UserManager.shared.currentUserInfo() {
            let info = "Username: \(user.username)\nEmail: \(user.email ?? "none")\nAdmin: \(user.isAdmin)\nLocked: \(user.isLocked)\nLast Login: \(user.lastLogin?.description ?? "never")\nRegistered: \(user.registrationDate)"
            let alert = UIAlertController(title: "My Info", message: info, preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "OK", style: .default))
            present(alert, animated: true)
        } else {
            let alert = UIAlertController(title: "Not Logged In", message: "Please log in to view your info.", preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "OK", style: .default))
            present(alert, animated: true)
        }
    }

    // Show raffle history for current user
    @IBAction func showMyRaffleHistoryButtonTapped(_ sender: UIButton) {
        guard let user = UserManager.shared.currentUserInfo() else { return }
        let weeklyWins = UserManager.shared.getWeeklyWinnersHistory().filter { $0.username == user.username }
        let monthlyWins = UserManager.shared.getMonthlyWinnersHistory().filter { $0.username == user.username }
        var msg = "Weekly wins: \(weeklyWins.count)\n"
        for win in weeklyWins { msg += "- \(win.date)\n" }
        msg += "\nMonthly wins: \(monthlyWins.count)\n"
        for win in monthlyWins { msg += "- \(win.date)\n" }
        let alert = UIAlertController(title: "My Raffle History", message: msg, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }

    // Admin: Reset all raffle data
    @IBAction func resetRaffleDataButtonTapped(_ sender: UIButton) {
        if UserManager.shared.isCurrentUserAdmin() {
            UserManager.shared.resetRaffleData()
            let alert = UIAlertController(title: "Raffle Reset", message: "All raffle data has been reset.", preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "OK", style: .default))
            present(alert, animated: true)
        }
    }

    // Admin: Unlock all users
    @IBAction func unlockAllUsersButtonTapped(_ sender: UIButton) {
        if UserManager.shared.isCurrentUserAdmin() {
            let count = UserManager.shared.unlockAllUsers()
            let alert = UIAlertController(title: "Unlock All Users", message: "Unlocked \(count) users.", preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "OK", style: .default))
            present(alert, animated: true)
        }
    }
    // MARK: - Admin UI
    @IBOutlet weak var adminPanelView: UIView!
    @IBOutlet weak var userSearchTextField: UITextField!
    @IBOutlet weak var userSearchResultsTextView: UITextView!
    @IBOutlet weak var auditLogTextView: UITextView!

    @IBAction func showAuditLogButtonTapped(_ sender: UIButton) {
        if UserManager.shared.isCurrentUserAdmin() {
            let log = UserManager.shared.auditLog().joined(separator: "\n")
            auditLogTextView.text = log
        } else {
            auditLogTextView.text = "Admin only."
        }
    }

    @IBAction func searchUsersButtonTapped(_ sender: UIButton) {
        guard let query = userSearchTextField.text, !query.isEmpty else {
            userSearchResultsTextView.text = "Enter a search term."
            return
        }
        let results = UserManager.shared.searchUsers(query: query)
        if results.isEmpty {
            userSearchResultsTextView.text = "No users found."
        } else {
            userSearchResultsTextView.text = results.map { user in
                "\(user.username) | Admin: \(user.isAdmin) | Locked: \(user.isLocked) | Email: \(user.email ?? "none")"
            }.joined(separator: "\n")
        }
    }

    @IBAction func lockUserButtonTapped(_ sender: UIButton) {
        guard let username = userSearchTextField.text, !username.isEmpty else { return }
        if UserManager.shared.lockUser(username: username) {
            userSearchResultsTextView.text = "User \(username) locked."
        } else {
            userSearchResultsTextView.text = "Failed to lock user."
        }
    }

    @IBAction func unlockUserButtonTapped(_ sender: UIButton) {
        guard let username = userSearchTextField.text, !username.isEmpty else { return }
        if UserManager.shared.unlockUser(username: username) {
            userSearchResultsTextView.text = "User \(username) unlocked."
        } else {
            userSearchResultsTextView.text = "Failed to unlock user."
        }
    }

    @IBAction func promoteUserButtonTapped(_ sender: UIButton) {
        guard let username = userSearchTextField.text, !username.isEmpty else { return }
        if UserManager.shared.promoteToAdmin(username: username) {
            userSearchResultsTextView.text = "User \(username) promoted to admin."
        } else {
            userSearchResultsTextView.text = "Failed to promote user."
        }
    }

    @IBAction func demoteUserButtonTapped(_ sender: UIButton) {
        guard let username = userSearchTextField.text, !username.isEmpty else { return }
        if UserManager.shared.demoteFromAdmin(username: username) {
            userSearchResultsTextView.text = "User \(username) demoted from admin."
        } else {
            userSearchResultsTextView.text = "Failed to demote user."
        }
    }

    @IBAction func deleteUserButtonTapped(_ sender: UIButton) {
        guard let username = userSearchTextField.text, !username.isEmpty else { return }
        if UserManager.shared.deleteUser(username: username) {
            userSearchResultsTextView.text = "User \(username) deleted."
        } else {
            userSearchResultsTextView.text = "Failed to delete user."
        }
    }

    // Advanced notification: show local notification for admin actions
    func showAdminActionNotification(message: String) {
        let alert = UIAlertController(title: "Admin Action", message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }
    @IBOutlet weak var emailTextField: UITextField!
    @IBOutlet weak var changePasswordButton: UIButton!
    @IBOutlet weak var resetPasswordButton: UIButton!
    @IBOutlet weak var raffleStatusLabel: UILabel!

    // MARK: - UI Event Handlers
    @IBAction func changePasswordButtonTapped(_ sender: UIButton) {
        let oldPassword = passwordTextField.text ?? ""
        let alert = UIAlertController(title: "Change Password", message: "Enter new password", preferredStyle: .alert)
        alert.addTextField { $0.placeholder = "New Password"; $0.isSecureTextEntry = true }
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        alert.addAction(UIAlertAction(title: "Change", style: .default) { [weak self] _ in
            guard let newPassword = alert.textFields?.first?.text else { return }
            if UserManager.shared.changePassword(oldPassword: oldPassword, newPassword: newPassword) {
                self?.statusLabel.text = "Password changed!"
            } else {
                self?.statusLabel.text = "Password change failed."
            }
        })
        present(alert, animated: true)
    }

    @IBAction func resetPasswordButtonTapped(_ sender: UIButton) {
        let username = usernameTextField.text ?? ""
        if let token = UserManager.shared.requestPasswordReset(username: username) {
            statusLabel.text = "Reset token: \(token) (valid 1hr)"
        } else {
            statusLabel.text = "Reset request failed."
        }
    }

    @IBAction func updateEmailButtonTapped(_ sender: UIButton) {
        let newEmail = emailTextField.text ?? ""
        if UserManager.shared.updateEmail(newEmail: newEmail) {
            statusLabel.text = "Email updated!"
        } else {
            statusLabel.text = "Email update failed."
        }
    }

    @IBAction func enterWeeklyRaffleButtonTapped(_ sender: UIButton) {
        if UserManager.shared.enterWeeklyRaffle() {
            raffleStatusLabel.text = "Entered weekly raffle!"
        } else {
            raffleStatusLabel.text = "Already entered or not logged in."
        }
    }

    @IBAction func enterMonthlyRaffleButtonTapped(_ sender: UIButton) {
        if UserManager.shared.enterMonthlyRaffle() {
            raffleStatusLabel.text = "Entered monthly raffle!"
        } else {
            raffleStatusLabel.text = "Already entered or not logged in."
        }
    }

    // Notification logic: show alert for important events
    @objc override func userDidLogin() {
        super.userDidLogin()
        let alert = UIAlertController(title: "Welcome", message: "Login successful!", preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }

    @objc override func userWasLocked() {
        super.userWasLocked()
        let alert = UIAlertController(title: "Account Locked", message: "Your account has been locked due to too many failed login attempts.", preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }

    // Example: Notification for raffle win (could be called after pickWeeklyWinner/pickMonthlyWinner)
    func notifyRaffleWin(winner: String, type: String) {
        let alert = UIAlertController(title: "Raffle Winner!", message: "\(winner) won the \(type) raffle!", preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }
    @IBOutlet weak var statusLabel: UILabel!

    // Notification hooks for login/logout/lock events
    override func viewDidLoad() {
        super.viewDidLoad()
        NotificationCenter.default.addObserver(self, selector: #selector(userDidLogin), name: .userDidLogin, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(userDidLogout), name: .userDidLogout, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(userWasLocked), name: .userWasLocked, object: nil)
    }

    @IBAction func loginButtonTapped(_ sender: UIButton) {
        let username = usernameTextField.text ?? ""
        let password = passwordTextField.text ?? ""
        if UserManager.shared.login(username: username, password: password) {
            statusLabel.text = "Login successful!"
            NotificationCenter.default.post(name: .userDidLogin, object: nil)
        } else {
            if let user = UserManager.shared.userInfo(username: username), user.isLocked {
                statusLabel.text = "Account locked. Too many failed attempts."
                NotificationCenter.default.post(name: .userWasLocked, object: nil)
            } else {
                statusLabel.text = "Login failed. Check credentials."
            }
        }
    }

    @IBAction func logoutButtonTapped(_ sender: UIButton) {
        UserManager.shared.logout()
        statusLabel.text = "Logged out."
        NotificationCenter.default.post(name: .userDidLogout, object: nil)
    }

    @objc func userDidLogin() {
        // Example: update UI or trigger navigation
        print("User logged in")
    }

    @objc func userDidLogout() {
        // Example: update UI or trigger navigation
        print("User logged out")
    }

    @objc func userWasLocked() {
        // Example: show alert
        let alert = UIAlertController(title: "Account Locked", message: "Your account has been locked due to too many failed login attempts.", preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }
// Notification.Name extension for login/logout/lock events
extension Notification.Name {
    static let userDidLogin = Notification.Name("userDidLogin")
    static let userDidLogout = Notification.Name("userDidLogout")
    static let userWasLocked = Notification.Name("userWasLocked")
}

