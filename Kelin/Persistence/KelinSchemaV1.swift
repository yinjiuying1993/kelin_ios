import Foundation
import SwiftData

enum KelinSchemaV1: VersionedSchema {
    static let versionIdentifier = Schema.Version(1, 0, 0)

    static var models: [any PersistentModel.Type] {
        [
            CachedBootstrap.self,
            CachedMessage.self,
            CachedMemory.self,
            CachedPostcard.self,
            CachedPact.self,
            Draft.self,
            PendingOperation.self,
        ]
    }
}

enum KelinSchemaV2: VersionedSchema {
    static let versionIdentifier = Schema.Version(1, 1, 0)

    static var models: [any PersistentModel.Type] {
        [
            CachedBootstrap.self,
            CachedMessage.self,
            CachedMemory.self,
            CachedPostcard.self,
            Draft.self,
            PendingOperation.self,
        ]
    }
}

enum KelinMigrationPlan: SchemaMigrationPlan {
    static var schemas: [any VersionedSchema.Type] {
        [KelinSchemaV1.self, KelinSchemaV2.self]
    }

    static var stages: [MigrationStage] {
        [migrateV1toV2]
    }

    static let migrateV1toV2 = MigrationStage.lightweight(
        fromVersion: KelinSchemaV1.self,
        toVersion: KelinSchemaV2.self
    )
}

enum KelinModelContainerFactory {
    static func makeInMemoryContainer() throws -> ModelContainer {
        let configuration = ModelConfiguration(isStoredInMemoryOnly: true)
        return try ModelContainer(
            for: Schema(versionedSchema: KelinSchemaV2.self),
            migrationPlan: KelinMigrationPlan.self,
            configurations: [configuration]
        )
    }

    static func makeDefaultContainer() throws -> ModelContainer {
        let configuration = ModelConfiguration(url: try persistentStoreURL())
        return try ModelContainer(
            for: Schema(versionedSchema: KelinSchemaV2.self),
            migrationPlan: KelinMigrationPlan.self,
            configurations: [configuration]
        )
    }

    static func persistentStoreURL(fileManager: FileManager = .default) throws -> URL {
        let support = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        try fileManager.createDirectory(at: support, withIntermediateDirectories: true)
        return support.appendingPathComponent("default.store")
    }
}
