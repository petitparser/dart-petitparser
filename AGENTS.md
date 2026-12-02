# Development Charter

## General Instructions

- When generating new Dart code, strictly follow the style conventions defined in [Effective Dart](https://dart.dev/effective-dart).
- Systematically prefer using `const` constructors and literals whenever possible to optimize runtime performance.
- Prefer using the Dart MCP tool instead of running commands manually.

## Comments, Documentation, and Examples
  
- Use triple-slash (`///`) doc comments for all public members.
- Use square brackets (`[Name]`) to link to other members within doc comments. Use markdown sparingly.
- Start with a concise, single-sentence summary. If more detail is required, follow with a blank line and a deeper explanation (e.g., edge cases, parameters, error handling, ...).
- Include code examples for non-trivial public APIs. Ensure examples are well-formatted, accurate, and relevant. Verify that examples compile and produce the advertised output.

## Coding Style and Conventions

### Naming

- File names must use snake-case (e.g., `recipe_card.dart`).
- Class names, enums, and extensions must use upper camel-case (e.g., `RecipeCard`).
- Private class members, variables, and functions (visible only within the file) must be prefixed with an underscore `_`.

### Imports

- Adhere to the `directives_ordering` linter rule: `dart:` imports first, then `package:` imports, then relative imports.
- Within `lib/`, prefer relative imports (e.g., `import 'src/utils.dart';`) over package imports.

### Code Quality

- The code must be auto-formatted (run `dart format .`).
- The code must be free of linter warnings (run `analyze_files` or `dart analyze` / `dart fix --apply`).
- Embrace strict null safety. Avoid using the non-null assertion operator (`!`) or `dynamic` types, if possible.

## Logic and Patterns

### Asynchrony

- Prefer `async` / `await` syntax over chaining `Future.then`, `Future.catchError`, ...
- Always return `Future<void>` instead of `void` for asynchronous functions.

### Error Handling

- Throw specific exceptions (e.g., `ArgumentError`, `StateError`, `FormatException`) rather than generic `Exception`.
- Catch specific exceptions. Avoid generic `catch (e)` unless you are logging the error or rethrowing it.
- Parsers and user callbacks invoked during parsing must not throw exceptions; parse errors are returned as `Failure` results, and parser execution loops must not wrap callbacks or parser invocations in `try`/`catch`.

## Architecture

- Keep the root `lib/` directory clean. It should primarily contain the public API exports.
- Place implementation details in `lib/src/`. Users of the package should not import files from `lib/src/` directly.
- Avoid introducing new external dependencies in `pubspec.yaml` unless absolutely necessary and no alternative exists in the SDK. Justify any addition to the user.

## Testing

- All code must be accompanied by unit tests in the `test/` folder.
- The goal is to have meaningful unit test coverage near 100%.
- Structure the tests following the same folder structure as the code under test (e.g., `lib/src/foo/bar.dart` -> `test/foo/bar_test.dart`).
- Use the Dart `checks` framework (`package:checks` and `package:test/scaffolding.dart`, avoid `package:test/expect.dart`) to assert expected behavior (e.g., `check(result).equals('expected')`, `check(list).isEmpty()`).
- Create reusable domain specific checks where it makes sense.
- Group tests by functionality using `group('description', () { ... })`. Avoid declaring a single top-level group in a file.
- All unit tests must pass across all supported platforms (`dart test --platform=vm,chrome,node` and `dart test --platform=chrome --compiler=dart2wasm`).
