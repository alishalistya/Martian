//
//  SceneQuery.swift
//  Martian
//
//  Component lookups shared by the view model and the systems.
//

import RealityKit

extension Scene {

    // The first component of this type anywhere in the scene.
    func firstComponent<T: Component>(_ type: T.Type) -> T? {
        performQuery(EntityQuery(where: .has(type)))
            .compactMap { $0.components[type] }
            .first
    }

    // Every entity carrying this component.
    func entities<T: Component>(with type: T.Type) -> [Entity] {
        Array(performQuery(EntityQuery(where: .has(type))))
    }

    // Removes every entity carrying this component, or its anchor instead.
    func removeEntities<T: Component>(with type: T.Type, includingAnchor: Bool = false) {
        for entity in entities(with: type) {
            let target: Entity = includingAnchor ? (entity.anchor ?? entity) : entity
            target.removeFromParent()
        }
    }
}

extension Entity {

    // Mutates a component in place and writes it back.
    func updateComponent<T: Component>(_ type: T.Type, _ mutate: (inout T) -> Void) {
        guard var component = components[type] else { return }
        mutate(&component)
        components.set(component)
    }

    // This entity or the first descendant with this name.
    func descendant(named name: String) -> Entity? {
        if self.name == name { return self }
        for child in children {
            if let match = child.descendant(named: name) { return match }
        }
        return nil
    }

    /// This entity or the first descendant carrying the component. Unlike
    /// `Scene.entities(with:)` it walks the children itself, so it still finds
    /// an entity that has been switched off — a scene query skips those.
    func descendant<T: Component>(with type: T.Type, matching match: (T) -> Bool) -> Entity? {
        if let component = components[type], match(component) { return self }
        for child in children {
            if let found = child.descendant(with: type, matching: match) { return found }
        }
        return nil
    }

    // This entity or the nearest ancestor carrying the component.
    func ancestor<T: Component>(with type: T.Type) -> Entity? {
        var node: Entity? = self
        while let current = node {
            if current.components[type] != nil { return current }
            node = current.parent
        }
        return nil
    }
}
