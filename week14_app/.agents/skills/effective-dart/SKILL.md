---
name: effective-dart
description: >-
  Use this skill whenever writing, editing, refactoring, or reviewing Dart or
  Flutter code (including vibe coding). Enforces Effective Dart principles
  (Style, Documentation, Usage, Design) and runs static analysis/formatting checks.
---

# Effective Dart Coding Skill

Follow this skill whenever you write, modify, or review Dart/Flutter code.

## 1. Activation Notice (Required)

Whenever this skill is activated and applied, **always display a visible notice in your chat response** (right after any required greeting/header such as `(이해도: XX%)`) so the user knows the skill has been triggered:

> 🎯 **[스킬 발동: effective-dart]** Effective Dart 원칙을 적용하여 Dart 코드를 작성/검토합니다.

## 2. Effective Dart Checklist

Apply these four pillars when writing or modifying Dart/Flutter code:

### Style
- **Naming**:
  - `UpperCamelCase`: classes, enums, typedefs, extensions, type parameters.
  - `lowerCamelCase`: variables, parameters, class members, constants (avoid `k` prefix).
  - `lowercase_with_underscores`: libraries, packages, directories, source files, import prefixes.
- **Formatting & Braces**:
  - Always use curly braces `{}` for flow control statements (`if`, `else`, `for`, `while`).
  - Keep lines readable (target 80 chars or `dart format` standard).

### Documentation
- Use triple-slash doc comments (`///`) for public APIs (types, members, libraries); avoid `/* ... */` for doc comments.
- Write doc comments as complete sentences starting with a capital letter and ending with a period (`.`).
- Wrap code references in square brackets (e.g., `[MyWidget]`, `[build]`).

### Usage
- **Imports**: Prefer relative imports for files within the same package; never import another package's `src/` directory.
- **Strings & Collections**: Prefer string interpolation (`'$value'`) over `+` concatenation; use collection literals (`[]`, `{}`), spread operators (`...`), and collection-`if`/`for`.
- **Async**: Prefer `async`/`await` over raw `Future.then()` chains for readability.

### Design
- Avoid classes that contain only static members or single-member abstract classes when a top-level function, variable, or closure suffices.
- Avoid implementing a class unless it is explicitly designed as an interface.
- Prefer `const` constructors and initializing formals (`this.field`) where applicable for immutability and performance.

## 3. Validation Steps

After writing or editing Dart code:
1. Format the modified files:
   `dart format lib test`
2. Run static analysis to verify compliance with `analysis_options.yaml` (`flutter_lints` / `lints`):
   `flutter analyze` (or `dart analyze`)
3. Fix any warnings or lint issues before finishing.
