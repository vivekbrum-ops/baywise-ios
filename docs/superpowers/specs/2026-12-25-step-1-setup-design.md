# Step 1: project setup

**Why:** a base that keeps the CLAUDE.md rules (no hardcoded text or styling) from the first commit.

**Approaches:** (A) hand-written `.xcodeproj` with synced folders, no dependency; (B) XcodeGen, another tool;
(C) owner creates it in Xcode. **Picked: A.**

**Scope:** app + unit test targets (iPhone, iOS 26.0, Swift 6, nonisolated by default), `Theme` with a
second test theme, String Catalogs with generated symbols, data URL in `.xcconfig`, placeholder screen,
`scripts/check.py`, GitHub Actions. Bundle ID `co.nenelabs.baywise`.

**Not in scope:** downloading data, map, Firebase.
