# LESSONS
<!-- OWNER: The CEO. All agents read this first. One line per lesson. Max 30 lines: merge or drop old ones. -->
<!-- Add a line when the Reviewer or Tester finds the same kind of defect twice. Format: - <rule> (why, ticket) -->
- Never import from another `*_test.dart` file. Put shared fakes and helpers in a test helper file with no `main` (for example `test/app/fakes.dart`). (Test files must not depend on each other; T-020, T-021)
- Device tests never change marks on the developer's real data. Test marks only on countries the developer names, after reading and saving their full old state (status, year, visits, notes). (A T-023 test lost Singapore's details; T-022 also had to skip the Stats check for this reason.)
- Agents never run `git stash`, `git checkout -- <file>` or `git reset` in the shared working tree: it holds other tickets' uncommitted work. To test old code, copy the file aside and restore it.
- Device tests check the foreground app (`adb shell dumpsys window | grep mCurrentFocus`) after every Back and before every tap: a Back can leave the app and later taps then hit system settings.
