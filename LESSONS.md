# LESSONS
<!-- OWNER: The CEO. All agents read this first. One line per lesson. Max 30 lines: merge or drop old ones. -->
<!-- Add a line when the Reviewer or Tester finds the same kind of defect twice. Format: - <rule> (why, ticket) -->
- Never import from another `*_test.dart` file. Put shared fakes and helpers in a test helper file with no `main` (for example `test/app/fakes.dart`). (Test files must not depend on each other; T-020, T-021)
