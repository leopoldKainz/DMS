cat << 'EOF' > AGY_RULES.md
# Agent Execution Guardrails & Standards

## 1. Scope & Access Permissions
- **WRITE / MODIFY ACCESS:** Strictly confined to this Flutter project directory.
  - Allowed write zones: `lib/`, `test/`, `assets/`, and `pubspec.yaml`.
  - Boilerplate Cleanup: You ARE permitted to delete or overwrite default starter files (e.g., sample counter widgets in `lib/main.dart`, placeholder test files, or default sample assets).
  - FORBIDDEN to modify: `android/`, `ios/`, `linux/`, `macos/`, `web/`, `windows/` platform wrappers, `.git/`, or system dotfiles.
- **READ-ONLY REFERENCE ACCESS:** You are permitted to inspect, read, and analyze external codebases and directories supplied in user prompts. You must NEVER create, edit, or delete any files in those external paths.

## 2. Terminal & Command Safety
- Every shell command requires manual user approval before execution.
- FORBIDDEN commands: `rm -rf` on root/parent dirs, `git reset --hard`, `git clean`, or any command targeting paths outside the Flutter workspace.
- Permitted cleanup: Removing unused files inside `lib/` or `test/` (e.g., `rm test/widget_test.dart`).

## 3. Flutter Architecture & Standards
- Architecture: Follow feature-first organization (`lib/src/features/<feature>/...`).
- Logic Migration: When translating models, entities, and business logic from the reference web app, adapt them cleanly to idiomatic Dart/Flutter conventions.
- State Management: Use standard state management (Riverpod/Bloc). Do not mix paradigms.
- Validation: Run `flutter analyze` after creating or cleaning up code to ensure zero errors.