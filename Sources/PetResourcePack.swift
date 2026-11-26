import Foundation

/// A deliberately small pack boundary. Import UI and pack installation are future work.
struct PetDefinition: Decodable {
    let id: String
    let displayName: String
    let description: String
    let animationsDirectory: String
}
struct PetResourcePack {
    let definition: PetDefinition
    let animationsURL: URL

    static func load(directory: URL) throws -> PetResourcePack {
        let definition = try JSONDecoder().decode(PetDefinition.self, from: Data(contentsOf: directory.appendingPathComponent("pet.json")))
        let folder = definition.animationsDirectory
        guard !definition.id.isEmpty, !definition.displayName.isEmpty,
              !folder.isEmpty, folder != ".", folder != "..",
              !folder.contains("/"), !folder.contains("\\") else {
            throw SpriteError.invalid("宠物资源目录无效")
        }
        return PetResourcePack(definition: definition, animationsURL: directory.appendingPathComponent(folder, isDirectory: true))
    }
}
