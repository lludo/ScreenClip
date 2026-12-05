import Foundation
import ScreenClipCore

/// Frees report worktrees that are no longer needed, without losing work. A worktree and its
/// local branch are removed only when `GitWorkspace.reasonToKeep` finds nothing to lose: no
/// uncommitted or untracked changes, and every commit already on origin. Remote branches are
/// never deleted here (`removeWorkspace` does that, only after ScreenClip's own merge).
extension AgentWorker {
  /// Removes the report's worktree when the report no longer needs it: merged or verified,
  /// closed by an agent, or archived. Kept while ScreenClip is working on the report.
  func releaseWorkspace(_ id: UUID) async {
    guard let issue = model.issue(id), let path = issue.worktreePath,
      let project = model.project(issue.projectID), Self.canRelease(issue), !isActive(id)
    else { return }
    // A folder deleted outside ScreenClip: forget it, so it is not checked on every launch.
    // Continue makes a new worktree, from the local branch when it still exists.
    guard FileManager.default.fileExists(atPath: path) else {
      await forgetMissingWorkspace(id, path: path, project: project)
      return
    }
    // A Claude session can outlive ScreenClip's own job: one that survived a restart, a chat
    // the tester continued, or the session that sent close_issue. It keeps its folder until
    // it ends. Unknown (ps failed) counts as running; a later launch tries again.
    if issue.resolvedAgent == .claude, let session = issue.threadID,
      (try? await claude.sessionIsRunning(sessionID: session)) != false
    {
      model.captureDiagnostics.record(
        "workspace.kept", ["worktree": Self.folderName(path), "reason": "agent session running"])
      return
    }
    let branch = issue.branch
    let removed = await removeIfUnneeded(path: path, branch: branch, project: project) { [weak self] in
      guard let self, let current = self.model.issue(id) else { return false }
      return current.worktreePath == path && Self.canRelease(current) && !self.isActive(id)
    }
    guard removed else { return }
    model.perform {
      try model.updateIssue(id) { issue in
        if issue.worktreePath == path { issue.worktreePath = nil }
      }
    }
  }

  /// A report whose worktree may be freed: finished, or archived. An archived report that
  /// still needs you is left alone: its chat may continue in the worktree.
  static func canRelease(_ issue: Issue) -> Bool {
    !issue.dispatchUncertain
      && ((issue.archived && issue.status != .needsYou)
        || [.merged, .verified].contains(issue.status)
        || (issue.status == .canceled && issue.activities.last?.kind == "agent-closure"))
  }

  /// Prunes git's record of a worktree folder that no longer exists, and clears the report's
  /// path. The local branch is kept: it may hold commits that are not on origin.
  private func forgetMissingWorkspace(_ id: UUID, path: String, project: Project) async {
    let pruned = (try? await serializedWorkspaceChange(project.id) {
      guard !FileManager.default.fileExists(atPath: path) else { return false }
      _ = try? await CommandRunner.run(GitWorkspace.git, ["worktree", "prune"], cwd: project.path)
      return true
    }) ?? false
    guard pruned else { return }
    model.captureDiagnostics.record("workspace.forgotten", ["worktree": Self.folderName(path)])
    model.perform {
      try model.updateIssue(id) { issue in
        if issue.worktreePath == path { issue.worktreePath = nil }
      }
    }
  }

  /// The worktree's folder name (the report's workspace ID), for diagnostics without paths.
  static func folderName(_ path: String) -> String {
    URL(fileURLWithPath: path).lastPathComponent
  }

  /// Removes a worktree no report refers to any more, for example after a merged report got new
  /// evidence (it continues in a new worktree) or after a report was deleted.
  func releaseUnreferencedWorkspace(path: String, branch: String?, project: Project) async {
    _ = await removeIfUnneeded(path: path, branch: branch, project: project) { [weak self] in
      guard let self else { return false }
      return !self.isReferenced(path)
    }
  }

  /// On launch: frees worktrees of finished or archived reports kept by earlier versions, and
  /// ScreenClip worktrees no report refers to.
  func releaseUnneededWorkspaces() async {
    for issue in model.snapshot.issues where issue.worktreePath != nil && Self.canRelease(issue) {
      await releaseWorkspace(issue.id)
    }
    var repositories = Set<String>()
    for project in model.snapshot.projects where repositories.insert(project.path).inserted {
      for worktree in await GitWorkspace.worktrees(repository: project.path)
      where GitWorkspace.isScreenClipWorktree(worktree.path, root: model.store.root)
        && !isReferenced(worktree.path)
      {
        await releaseUnreferencedWorkspace(
          path: worktree.path, branch: worktree.branch, project: project)
      }
    }
  }

  func isReferenced(_ path: String) -> Bool {
    let target = URL(fileURLWithPath: path).resolvingSymlinksInPath().path
    return model.snapshot.issues.contains {
      guard let other = $0.worktreePath else { return false }
      return other == path || URL(fileURLWithPath: other).resolvingSymlinksInPath().path == target
    }
  }

  /// Runs the safety checks and the removal as one workspace change of the project, so it never
  /// overlaps a worktree being created. `stillUnneeded` is asked again right before removal.
  func removeIfUnneeded(
    path: String, branch: String?, project: Project,
    stillUnneeded: @escaping @MainActor () -> Bool
  ) async -> Bool {
    let root = model.store.root
    let diagnostics = model.captureDiagnostics
    return (try? await serializedWorkspaceChange(project.id) {
      guard stillUnneeded() else { return false }
      if let reason = await GitWorkspace.reasonToKeep(
        path: path, branch: branch, repository: project.path, root: root)
      {
        // Explains a worktree that stays: uncommitted changes, unpushed commits, offline.
        diagnostics.record("workspace.kept", ["worktree": Self.folderName(path), "reason": reason])
        return false
      }
      guard stillUnneeded() else { return false }
      let removed = await GitWorkspace.remove(path: path, branch: branch, repository: project.path)
      diagnostics.record(
        removed ? "workspace.released" : "workspace.kept",
        ["worktree": Self.folderName(path)].merging(removed ? [:] : ["reason": "removal failed"]) { $1 })
      return removed
    }) ?? false
  }
}
