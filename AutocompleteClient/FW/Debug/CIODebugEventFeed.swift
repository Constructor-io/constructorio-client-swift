//
//  CIODebugEventFeed.swift
//  Constructor.io
//
//  Copyright (c) Constructor.io Corporation. All rights reserved.
//  http://constructor.io/
//

import Foundation

/**
 Delivers the tracking events of all clients in the app, for the features of the debug screen. A listener added with `addDebugEventListener(_:)` only receives the events of one client.

 Every client adds the feed to its listeners, so the same rules apply: there are only events while the client is in debug mode, they arrive on the main queue in the order of their responses, and a listener is not retained. The feed keeps no events, so a listener has to be added before the events it needs. It has to be used on the main queue.

 `sequence` is counted per client, so events of different clients can have the same number.
 */
final class CIODebugEventFeed: CIODebugEventListener {

    static let shared = CIODebugEventFeed()

    private let listeners = NSHashTable<AnyObject>.weakObjects()

    func addListener(_ listener: CIODebugEventListener) {
        self.listeners.add(listener)
    }

    func removeListener(_ listener: CIODebugEventListener) {
        self.listeners.remove(listener)
    }

    func didTrack(event: CIODebugEvent) {
        for case let listener as CIODebugEventListener in self.listeners.allObjects where self.listeners.contains(listener) {
            listener.didTrack(event: event)
        }
    }
}
