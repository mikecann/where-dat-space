import XCTest
@testable import SpaceCore

/// Confirming Move to Trash must act on the item the dialog showed, even when a rescan or a
/// refresh renumbered the tree while the dialog was open.
final class TrashRequestTests: XCTestCase {
    func testAFinishedRescanCannotRedirectTheConfirmedItem() throws {
        var before = DiskTree(rootPath: "/scan")
        let photos = before.append(name: "Photos", size: 0, parent: 0, directory: true)
        let big = before.append(name: "big.mov", size: 900, parent: photos)
        let request = try XCTUnwrap(TrashRequest(tree: before, id: big))
        XCTAssertEqual(request.path, "/scan/Photos/big.mov")

        // The rescan started before the dialog opened finishes while it's still up. Its tree
        // numbers things differently: the same id is now a "smaller files" group in Code.
        var after = DiskTree(rootPath: "/scan")
        let code = after.append(name: "Code", size: 0, parent: 0, directory: true)
        let group = after.append(name: "", size: 40, parent: code, count: 12)
        after.nodes[Int(group)].flags |= 2
        after.append(name: "Photos", size: 0, parent: 0, directory: true)
        XCTAssertEqual(group, big)

        let target = request.target(in: after)
        XCTAssertNotEqual(target, "/scan/Code", "Move to Trash acted on the whole Code folder, not the confirmed big.mov")
        XCTAssertNil(target, "big.mov isn't in the new scan, so there's nothing to trash")
    }

    func testACompactionCannotRedirectTheConfirmedItem() throws {
        var tree = DiskTree(rootPath: "/scan")
        let old = tree.append(name: "old", size: 10, parent: 0)
        let wanted = tree.append(name: "wanted.iso", size: 700, parent: 0)
        tree.append(name: "keep.zip", size: 500, parent: 0)
        let request = try XCTUnwrap(TrashRequest(tree: tree, id: wanted))

        // A live refresh removes a file and compacts, so every later node moves down one and
        // the confirmed item's old number now belongs to keep.zip.
        tree.remove(old)
        tree.compact()
        XCTAssertEqual(tree.path(of: wanted), "/scan/keep.zip")

        XCTAssertEqual(request.target(in: tree), "/scan/wanted.iso", "Move to Trash acted on a different item after a compaction")
    }

    func testAnItemStillThereAfterARescanIsTrashedByItsPath() throws {
        var before = DiskTree(rootPath: "/scan")
        let big = before.append(name: "big.mov", size: 900, parent: 0)
        let request = try XCTUnwrap(TrashRequest(tree: before, id: big))
        var after = DiskTree(rootPath: "/scan")
        after.append(name: "new.bin", size: 5, parent: 0)
        let moved = after.append(name: "big.mov", size: 900, parent: 0)
        XCTAssertNotEqual(moved, big)
        XCTAssertEqual(request.target(in: after), "/scan/big.mov")
    }

    func testTheScannedFolderItselfIsNeverATarget() throws {
        var before = DiskTree(rootPath: "/dev")
        let scratch = before.append(name: "scratch", size: 0, parent: 0, directory: true)
        let request = try XCTUnwrap(TrashRequest(tree: before, id: scratch))
        // A scan of that very folder finished while the dialog was up.
        XCTAssertNil(request.target(in: DiskTree(rootPath: "/dev/scratch")))
    }

    func testAnItemDeletedMeanwhileIsNotTrashed() throws {
        var tree = DiskTree(rootPath: "/scan")
        let file = tree.append(name: "file", size: 10, parent: 0)
        let request = try XCTUnwrap(TrashRequest(tree: tree, id: file))
        tree.remove(file)
        XCTAssertNil(request.target(in: tree))
    }

    func testTheRootAndSmallerFilesGroupsCannotBeRequested() {
        var tree = DiskTree(rootPath: "/scan")
        let group = tree.append(name: "", size: 40, parent: 0, count: 12)
        tree.nodes[Int(group)].flags |= 2
        XCTAssertNil(TrashRequest(tree: tree, id: 0))
        XCTAssertNil(TrashRequest(tree: tree, id: group))
    }
}
