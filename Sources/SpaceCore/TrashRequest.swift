import Foundation

/// What a Move to Trash confirmation shows: the item's path and allocated size, taken when the
/// dialog opens. Confirming acts on that path, never on a node number, because a rescan that
/// finishes or a refresh that compacts while the dialog is up renumbers the tree.
public struct TrashRequest: Sendable, Equatable {
    public let path: String
    public let size: UInt64

    /// nil for the scan's root, a "smaller files" group or an item that's already gone.
    public init?(tree: DiskTree, id: NodeID) {
        guard id != 0, Int(id) < tree.nodes.count, !tree[id].isRemoved, !tree[id].isAggregate else { return nil }
        path = tree.path(of: id); size = tree[id].size
    }

    /// The path to move to Trash when the confirmation is accepted, with `tree` as it is then:
    /// the confirmed path if that item is still in the tree, otherwise nothing.
    public func target(in tree: DiskTree) -> String? {
        guard let id = tree.node(atPath: path), id != 0, !tree[id].isRemoved, !tree[id].isAggregate else { return nil }
        return path
    }
}
