# Intermediate & Advanced Elixir Core

A separate 19-goal curriculum about compilation and contracts, dispatch and collections, and application-owned OTP processes. Start with the [goal inventory](goals/README.md). These are **accepted curriculum specifications; implementation pending**. No extension lessons, Mix project, examples or tests have been implemented.

The reference toolchain is **Elixir 1.19.5 / Erlang/OTP 28.3.2 (ERTS 16.2.1)**, an observed target, not a tested minimum. See the existing [operators guide](../../OPERATORS-GUIDE.md) for toolchain orientation and the [original chapters](../../lessons/README.md) for foundations. Their original course commands and historical test counts do not validate this extension.

Each goal links its exact conceptual prerequisites. O012 means original Goal 012; EC-A01 means a goal in this extension. Original modules are not runtime dependencies. A standalone checkout of this repository contains every required learning document; no private workspace records, shell helpers or services are required.

The future implementation uses one dependency-free Mix project at `extensions/core/lab/`, app `:elixir_core`, modules under `ElixirCore`. It must not compile or change the original `lab/`. All shell commands in the specifications start at the repository root and enter the extension explicitly. They are future commands and will fail until the named files are implemented under a separate authorization.

Future build output uses the project's own `_build/` with ambient `MIX_BUILD_PATH` and `MIX_BUILD_ROOT` unset; `MIX_ENV=dev` and `MIX_ENV=test` separate normal artifacts. Future project-local ignore rules must cover `_build/` and crash dumps without editing original files. Negative compilation fixtures live in `extensions/core/fixtures/<goal>/`, outside `lib/` and test discovery. Fresh OS processes isolate deliberately incompatible modules. No runtime directories or empty scaffolding are part of this proposal.

A/B command lines use `--no-start`: Mix still compiles and configures, but target application startup is suppressed. C introduces the extension application callback and explicitly owns startup/stop in each replay. Global application state and fixed registration names require serial C tests and fresh VM replays. The [goal index](goals/README.md) states the verification rules; each goal repeats its own essential cases and cleanup obligations.

Typespecs do not validate runtime values; opacity is not secrecy. Macros teach compilation, not a DSL. Behaviours select modules; protocols dispatch by data type; Access is a behaviour. Registration does not promise availability; restarted workers lose volatile state; restarted dynamic supervisors lose their dynamic child specifications.

The original conditional goals 045/046 remain deferred and 056/057 remain closed. Electives, frameworks, dependencies, distribution, NIFs, releases and deployment are outside this core. Curriculum acceptance does not establish runtime acceptance. Implementation and commits require separate, goal-specific authorization.
