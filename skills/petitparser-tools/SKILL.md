---
name: petitparser-tools
description: Installs and configures PetitParser Tools (Dart analyzer plugin, CLI, and VS Code extension) for users, and guides AI agents through using the PetitParser MCP server (petitparser_mcp_server) to discover parsers, inspect grammar structure and FIRST/FOLLOW sets, visualize dependency graphs, run and profile parsers, and import external grammars.
---

# PetitParser Tools: Analyzer Plugin, VS Code Extension & MCP Server

## Trigger Conditions

- Installing, enabling, configuring, upgrading, diagnosing, or removing the `petitparser_tools` Dart analyzer plugin or the PetitParser Tools VS Code extension.
- Configuring `petitparser_mcp_server` for VS Code or standalone MCP hosts.
- Using PetitParser MCP tools to explore, inspect, visualize, run, profile, debug, or import grammars (ANTLR4, ABNF, Yacc/Bison, Tree-sitter).

## Prerequisites

- **Dart SDK** supporting `analysis_server_plugin` (run `petitparser_tools doctor` to check your installed SDK and workspace setup).
- Project dependency on `petitparser` — add the latest version with:

  ```bash
  dart pub add petitparser
  # Or in Flutter projects:
  flutter pub add petitparser
  ```

- **No `pubspec.yaml` dependency on `petitparser_tools` is required** for the analyzer plugin; it is configured exclusively in the root `analysis_options.yaml` under `plugins:`.

## Installing & Configuring for the User

### VS Code Extension (`lukas-renggli.petitparser-tools`)

Install the extension from the command line or Marketplace deep link:

```bash
code --install-extension lukas-renggli.petitparser-tools
```

Deep link: `vscode:extension/lukas-renggli.petitparser-tools`.

Open a Dart or Flutter workspace using `petitparser` and run **`PetitParser: Enable in Project`** (or **`PetitParser: Enable in Project (With Team VS Code Recommendation)`**) in a trusted workspace to patch `analysis_options.yaml` and restart the Dart Analysis Server.

Key capabilities:

- **Activity Bar views**: **Parsers** and **Parser Inspector** (properties, FIRST/FOLLOW consumers, and incoming/outgoing references).
- **Webview panels & inline CodeLens**: **Railroad**, **Dependencies**, and interactive **Run** (safe Static mode by default, opt-in Live mode, and time-travel debugging).
- **Lifecycle & utility commands**: **`PetitParser: Configure Analyzer Lints`**, **`PetitParser: Import Grammar...`**, and **`PetitParser: Remove from Project`**.

Key VS Code settings:

- `petitparser.run.allowLive` (default `false`, restricted to trusted workspaces): enables opt-in Live mode execution.
- `petitparser.live.factories` (restricted): maps target keys to Dart factory expressions for constructors requiring arguments.
- `petitparser.mcp.enabled` (default `true`): registers `petitparser_mcp_server` with VS Code MCP hosts.
- `petitparser.mcp.allowLive` (default `false`, restricted): passes `--allow-live` to `petitparser_mcp_server` in trusted workspaces.

### CLI (`petitparser_tools`) & Analyzer Plugin (`analysis_options.yaml`)

Install the CLI globally:

```bash
dart pub global activate petitparser_tools
```

Enable the analyzer plugin in the project root:

```bash
# Enable default-on correctness warnings
petitparser_tools init

# Also enable the curated recommended opt-in lint preset
petitparser_tools init --recommended
```

Available CLI subcommands: `init`, `configure`, `doctor`, `upgrade`, `remove`, and `import`. For current options and rule catalogs, query the CLI directly instead of relying on static lists:

- `petitparser_tools configure --list`: shows every warning and opt-in lint rule with its current status.
- `petitparser_tools <command> --help`: prints up-to-date flags for any subcommand.

For CI, IntelliJ, Android Studio, or VS Code, use `petitparser_tools init` to write the `plugins:` entry into the root `analysis_options.yaml` (pass `--dry-run` to preview it first), and `petitparser_tools upgrade` to bump it to the latest release on pub.dev.

Customize rule presets or severities with `petitparser_tools configure` (or under `plugins.petitparser_tools.diagnostics` in `analysis_options.yaml`). After editing `analysis_options.yaml`, restart the IDE Dart Analysis Server (or run `dart analyze` / `flutter analyze`). If diagnostics do not appear, run `petitparser_tools doctor` to detect nested `analysis_options.yaml` files that shadow root `plugins:` (`petitparser_tools init --fix-nested` repairs them).

## Configuring the MCP Server (`petitparser_mcp_server`)

- **In VS Code**: registered automatically when PetitParser Tools is installed (`petitparser.mcp.enabled: true`). Runs in safe Static mode by default; enable `petitparser.mcp.allowLive: true` only in trusted workspaces.
- **In standalone MCP hosts**: install globally with `dart pub global activate petitparser_tools` and register `petitparser_mcp_server` over stdio:

```json
{
  "mcpServers": {
    "petitparser": {
      "command": "petitparser_mcp_server",
      "args": []
    }
  }
}
```

Pass `--allow-live` only in trusted workspaces to permit `mode: "live"` in `petitparser_run`. Run `petitparser_mcp_server --help` for all CLI flags (such as idle shutdown timeout).

## MCP Tools & Workflows

Rely on each tool's live MCP `inputSchema` and `description` (returned via `tools/list`) for authoritative parameter names, types, and defaults.

| Tool | Purpose |
| :--- | :--- |
| `petitparser_discover_parsers` | Discover `GrammarDefinition`s, mixins, standalone parsers, and inline parsers in a file or package, with dependencies, clusters, and prioritized recommendations. |
| `petitparser_inspect_grammar` | Inspect grammars (with cross-library mixin resolution), parsers, nullability, cycles, unreachable parsers, parametrized parsers, standalone parsers, and opaque/skipped-action sites. |
| `petitparser_rule_sets` | Compute attributed FIRST and FOLLOW consumers (with owning Dart parser names and source spans), calling and called parsers, and call-site spans for a single parser. |
| `petitparser_dependency_graph` | Extract a dependency graph with Tarjan SCC cycles, optional ±hop scoping, and JSON / Mermaid / DOT / SVG outputs. |
| `petitparser_run` | Run an input string against a grammar or standalone parser in Static mode (default, zero code execution) or opt-in Live mode (`--allow-live`). |
| `petitparser_import_grammar` | Import ANTLR4 (single or split), ABNF, Yacc/Bison, or Tree-sitter grammars into Dart 3 `GrammarDefinition` code and/or `GrammarModel` JSON IR. |

### 1. Discover & Orient Before Editing

1. Call `petitparser_discover_parsers` on the target directory or file to locate all grammars, mixins, standalone parsers, inline parsers, and prioritized recommendations.
2. Call `petitparser_inspect_grammar` on the target `.dart` file to review nullability, cycles, unreachable parsers, parametrized parsers, and opaque/skipped-action sites.
3. Call `petitparser_dependency_graph` with `focusRule`, `maxHops: 1`, and Mermaid output to understand immediate callers and callees without flooding context.

### 2. Analyze Boundaries & Choice Ordering

Before reordering PEG alternatives, tightening lookaheads, or extracting shared helpers, call `petitparser_rule_sets` on the target parser to inspect its attributed FIRST/FOLLOW consumers and incoming/outgoing call-site spans.

### 3. Validate, Debug & Optimize

1. Run `petitparser_run` on representative valid, invalid, and edge-case inputs—starting in `mode: "static"` (safe, zero arbitrary code execution).
2. Inspect farthest-failure diagnostics, inclusive profile counts, and backtrack hotspots. Left-factor shared prefixes or reorder failing choice branches where backtracking spikes.
3. When `.map()`, `.where()`, or custom `Parser` subclasses affect acceptance or produced values, switch to `mode: "live"` (passing `factoryExpression` when constructors require arguments) **only** in a trusted workspace where the server was launched with `--allow-live`.
4. Pair interactive MCP runs with `petitparser-debug` instrumentation (`diagnose`, `trace`, `profile`, `backtrack`) and deterministic `petitparser-test` unit tests.

### 4. Import External Grammars

Use `petitparser_import_grammar` (or CLI `petitparser_tools import`) with `runStaticAnalysis: true` to convert ANTLR4, ABNF, Yacc/Bison, or Tree-sitter specs into a Dart 3 `GrammarDefinition`. Then refine return types, AST actions, and error messages following `petitparser-architecting` and `petitparser-authoring`.

### 5. Pair MCP with `dart analyze`

Run `dart analyze` (powered by the `petitparser_tools` analyzer plugin) to enforce default-on correctness warnings and any enabled opt-in lints (with quick fixes) alongside MCP inspection and execution.

## Critical Heuristics & Anti-Patterns

- **Respect Static Mode Fidelity**: `.map()`, `.where()`, and custom `Parser` subclasses are opaque/skipped in `mode: "static"`. Check opaque sites reported by `petitparser_inspect_grammar` and verify runtime behavior with `mode: "live"` (trusted workspaces only) or `dart test`.
- **Never Enable `--allow-live` in Untrusted Workspaces**: Leave Static mode as the default unless the user explicitly trusts the workspace and opts into Live execution.
- **Keep MCP Payloads Focused**: Scope large grammars with `focusRule` and `maxHops`, target individual rules with `ruleName`, and keep `maxDebugSteps` at `0` unless chronological time-travel debugger step spans are explicitly needed.
- **Pass Absolute Paths to MCP Tools**: File and directory arguments expect absolute filesystem paths.
- **Check for Shadowed `analysis_options.yaml`**: If analyzer plugin diagnostics do not show up, run `petitparser_tools doctor` (and `petitparser_tools init --fix-nested` if needed) before debugging the plugin itself.
