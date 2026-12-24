import Foundation
import GameKit
import Observation
import UIKit

/// The weekly contest between Game Center friends. Only the points total leaves the phone.
@MainActor
@Observable
final class FriendsStore {
    struct Player: Identifiable, Equatable {
        var id: String
        var name: String
        var points: Int
        var isMe: Bool
    }

    private(set) var joined = UserDefaults.standard.bool(forKey: "joinedFriends")
    private(set) var players: [Player] = []
    private(set) var ends: Date?
    private(set) var problem: String?
    private(set) var isLoading = false

    /// Must match the recurring leaderboard's ID in App Store Connect.
    private static let leaderboardID = "weekly_growth"
    @ObservationIgnored private var pet: Pet?
    @ObservationIgnored private var askedToSignIn = false
    @ObservationIgnored private var refreshAgain = false
    private var isSample = false

    init() {
        #if DEBUG
        // Tools/phone.py uses this to photograph the card with pretend friends.
        if ProcessInfo.processInfo.environment["DOZY_SAMPLE_FRIENDS"] != nil {
            isSample = true
            joined = true
            ends = Calendar.current.date(byAdding: .day, value: 3, to: .now)
            players = Self.ranked([Player(id: "1", name: "Sam", points: 372, isMe: false),
                                   Player(id: "2", name: "You", points: 341, isMe: true),
                                   Player(id: "3", name: "Riley", points: 298, isMe: false)])
        }
        #endif
    }

    func join() {
        joined = true
        UserDefaults.standard.set(true, forKey: "joinedFriends")
        connect()
    }

    /// Stops sharing. Points already sent stay in Game Center until the week ends.
    func leave() {
        joined = false
        UserDefaults.standard.set(false, forKey: "joinedFriends")
        players = []
        ends = nil
        problem = nil
    }

    func update(with pet: Pet?) {
        self.pet = pet
        connect()
    }

    func addFriends() {
        guard let presenter = Self.presenter else { return }
        do {
            try GKLocalPlayer.local.presentFriendRequestCreator(from: presenter)
        } catch {
            problem = "Couldn't open friend requests. You can add friends in the Game Center settings."
        }
    }

    private func connect() {
        guard joined, !isSample else { return }
        if GKLocalPlayer.local.isAuthenticated {
            Task { await refresh() }
            return
        }
        guard !askedToSignIn else {
            problem = "Sign in to Game Center in the Settings app, then open Dozy again."
            return
        }
        askedToSignIn = true
        // Game Center calls this again whenever the player signs in or out.
        GKLocalPlayer.local.authenticateHandler = { [weak self] signIn, error in
            Task { @MainActor in
                guard let self, self.joined else { return }
                if let signIn {
                    Self.presenter?.present(signIn, animated: true)
                } else if GKLocalPlayer.local.isAuthenticated {
                    await self.refresh()
                } else {
                    self.players = []
                    self.problem = "Sign in to Game Center in the Settings app to join in."
                }
            }
        }
    }

    private func refresh() async {
        // A new pet can arrive while points are being sent; go round again so it isn't missed.
        guard !isLoading else {
            refreshAgain = true
            return
        }
        isLoading = true
        defer { isLoading = false }
        repeat {
            refreshAgain = false
            await sendAndLoad()
        } while refreshAgain && joined
    }

    private func sendAndLoad() async {
        do {
            guard let board = try await GKLeaderboard.loadLeaderboards(IDs: [Self.leaderboardID]).first,
                  let start = board.startDate, board.duration > 0 else {
                problem = "The weekly contest isn't open yet."
                return
            }
            let me = GKLocalPlayer.local
            guard joined else { return }
            if let points = pet?.points(from: start, duration: board.duration, calendar: .current), points > 0 {
                try await board.submitScore(points, context: 0, player: me)
            }
            let (mine, friends, _) = try await board.loadEntries(for: .friendsOnly, timeScope: .allTime,
                                                                 range: NSRange(location: 1, length: 50))
            guard joined else { return }
            var entries = friends.filter { $0.player.gamePlayerID != me.gamePlayerID }
            if let mine { entries.append(mine) }
            players = Self.ranked(entries.map {
                let isMe = $0.player.gamePlayerID == me.gamePlayerID
                return Player(id: $0.player.gamePlayerID, name: isMe ? "You" : $0.player.displayName,
                              points: $0.score, isMe: isMe)
            })
            ends = start.addingTimeInterval(board.duration)
            problem = nil
        } catch {
            guard joined else { return }
            problem = "Couldn't reach Game Center. Check your connection and open Dozy again."
        }
    }

    private static func ranked(_ players: [Player]) -> [Player] {
        players.sorted { ($1.points, $0.name) < ($0.points, $1.name) }
    }

    private static var presenter: UIViewController? {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        var top = scenes.first { $0.activationState == .foregroundActive }?.keyWindow?.rootViewController
        while let next = top?.presentedViewController { top = next }
        return top
    }
}
