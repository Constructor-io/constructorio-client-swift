//
//  Session.swift
//  Constructor.io
//
//  Copyright (c) Constructor.io Corporation. All rights reserved.
//  http://constructor.io/
//

import Foundation

public class Session: NSObject, NSCoding {
    public var id: Int
    public let createdAt: TimeInterval
    let lastAccessedAt: TimeInterval

    public convenience init(id: Int, createdAt: TimeInterval) {
        self.init(id: id, createdAt: createdAt, lastAccessedAt: createdAt)
    }

    init(id: Int, createdAt: TimeInterval, lastAccessedAt: TimeInterval) {
        self.id = id
        self.createdAt = createdAt
        self.lastAccessedAt = lastAccessedAt
    }

    public required init?(coder aDecoder: NSCoder) {
        self.id = aDecoder.decodeInteger(forKey: Constants.Session.id)
        self.createdAt = aDecoder.decodeDouble(forKey: Constants.Session.createdAt)
        // Older versions of the SDK did not save this time
        self.lastAccessedAt = aDecoder.containsValue(forKey: Constants.Session.lastAccessedAt)
            ? aDecoder.decodeDouble(forKey: Constants.Session.lastAccessedAt)
            : self.createdAt
    }

    public func encode(with aCoder: NSCoder) {
        aCoder.encode(self.id, forKey: Constants.Session.id)
        aCoder.encode(self.createdAt, forKey: Constants.Session.createdAt)
        aCoder.encode(self.lastAccessedAt, forKey: Constants.Session.lastAccessedAt)
    }

    public func setSessionID(sessionID: Int) {
        self.id = sessionID
    }
}
