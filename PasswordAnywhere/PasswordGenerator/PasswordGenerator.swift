import Foundation

struct PasswordGenerator {
    func generate(policy: PasswordPolicy) throws -> String {
        let groups = try policy.enabledCharacterGroups()
        let combinedPool = unique(groups.flatMap { $0 })

        var password: [Character] = []
        password.reserveCapacity(policy.length)

        // Guarantee representation from every enabled category first.
        for group in groups {
            let index = try SecureRandom.uniformIndex(upperBound: group.count)
            password.append(group[index])
        }

        while password.count < policy.length {
            let index = try SecureRandom.uniformIndex(upperBound: combinedPool.count)
            password.append(combinedPool[index])
        }

        // Fisher-Yates with the same unbiased secure index source prevents the
        // required-category characters from occupying predictable positions.
        if password.count > 1 {
            for index in stride(from: password.count - 1, through: 1, by: -1) {
                let swapIndex = try SecureRandom.uniformIndex(upperBound: index + 1)
                password.swapAt(index, swapIndex)
            }
        }

        return String(password)
    }

    private func unique(_ characters: [Character]) -> [Character] {
        var seen = Set<Character>()
        return characters.filter { seen.insert($0).inserted }
    }
}
