//
//  CIOSessionLoader.swift
//  AutocompleteClient
//
//  Copyright (c) Constructor.io Corporation. All rights reserved.
//  http://constructor.io/
//

import Foundation

struct CIOSessionLoader: SessionLoader {

    private let key: String

    init(apiKey: String) {
        self.key = String(format: Constants.Session.keyFormat, apiKey)
    }

    func loadSession() -> Session? {
        // Older versions of the SDK saved one session for all API keys
        return self.loadSession(forKey: self.key) ?? self.loadSession(forKey: Constants.Session.key)
    }

    func saveSession(_ session: Session) {
        let data = NSKeyedArchiver.archivedData(withRootObject: session)
        UserDefaults.standard.set(data, forKey: self.key)
    }

    func clearSession() {
        UserDefaults.standard.removeObject(forKey: self.key)
        UserDefaults.standard.removeObject(forKey: Constants.Session.key)
    }

    private func loadSession(forKey key: String) -> Session? {
        if let data = UserDefaults.standard.object(forKey: key) as? Data {
            return NSKeyedUnarchiver.unarchiveObject(with: data) as? Session
        } else {
            return nil
        }
    }

}
