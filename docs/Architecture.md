# Architecture

The shared Xcode scheme builds the synchronized App directory and the UITests target. SwiftPM compiles App/Core independently for host tests.

- Engine.swift owns value types. Index parses JSON or Debian stanzas. Source verifies raw bytes with CryptoKit on Apple platforms. Item validates schema and classifies supported components. Library resolves dependency graphs, checks enabled dependencies and enforces a single enabled preset per component.
- Store.swift is the main actor coordinating environment checks, logs, network requests and transactions. Network transfer and parsing run outside the main actor. Queue confirmation applies operations to a copy, validates the final graph, atomically writes Application Support/library.json and only then publishes state. On failure the previous library stays active. Queue and logs are session-only. Settings use UserDefaults.
- Launch.swift owns the wordmark, glass surface, accessibility motion preferences and root routing. A changed build or system version suspends active presets during initialization. Pending IDs persist until a valid selection or explicit skip.
- Catalog.swift owns independent navigation stacks and applies component values to package rows. Management.swift presents edits, install decisions and recovery. Configuration includes a one-step undo value. Removing a source leaves installed snapshots intact.

No background daemon, system hook, downloaded code or third-party runtime is required.
