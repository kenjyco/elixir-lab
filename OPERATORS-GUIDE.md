# Operators guide

Set up a toolchain, check your terminal, and run the course from a local checkout.

## What you need

You need **Elixir and a compatible Erlang/OTP runtime**, a terminal, and a writable location for build output. Elixir includes Mix, ExUnit, and IEx. Git is useful for obtaining a checkout; it is unnecessary to execute an existing copy.

The locally verified reference is **Elixir 1.19.5 / Erlang/OTP 28.3.2 / ERTS 16.2.1** on macOS, with **174 tests, 0 failures**. This is a reproducibility reference, not a tested minimum or a promise about other versions. [The Mix project](lab/mix.exs) declares `deps: []`: no third-party Mix dependencies or dependency installation step is needed. Phoenix, Hex installation, separate Rebar3, Node.js, databases, Docker, web servers, and distributed Erlang services are not prerequisites.

The [official compatibility table](https://elixir-lang.org/docs/) lists Elixir 1.19 with OTP 26–28 and Elixir 1.20 with OTP 27–29. On **2026-11-12**, it lists **1.20.5** as stable. Compatibility between the languages and successful execution of this course are separate checks.

## Install Elixir and Erlang

Choose one route. A convenient package-manager installation tracks its own releases; it does **not** pin the course reference. After any installation, run [the environment checks](#check-your-environment) and [course checks](#run-the-course). All installation instructions below were checked against authoritative documentation, **not executed as installation tests**. Only the existing macOS reference toolchain was used to replay the course.

### macOS: Homebrew

If needed, follow [Homebrew installation and platform requirements](https://docs.brew.sh/Installation), including its shell setup instructions. Use the prefix reported by your installation; do not assume a CPU architecture or hard-code a prefix.

```sh
brew install elixir
brew list --versions elixir erlang
```

The [Elixir formula](https://formulae.brew.sh/formula/elixir) automatically depends on Erlang. At review it lists Elixir 1.20.5 and Erlang 29.1.2, a documented compatible pair that has not been tested with this course. For 1.19.5/28.3.2, use the version-selection route below.

### macOS: MacPorts

Follow [MacPorts installation](https://www.macports.org/install.php): install Apple's Command Line Developer Tools if missing, then the MacPorts installer for your macOS version. Homebrew is not involved.

```sh
sudo port install elixir
port installed elixir erlang
port deps elixir
```

The official [Elixir port](https://ports.macports.org/port/elixir/) depends on `erlang`, as recorded in its [Portfile](https://github.com/macports/macports-ports/blob/master/lang/elixir/Portfile). At review the ports list Elixir 1.20.2 and [Erlang 29.0.3](https://ports.macports.org/port/erlang/). That fits the 1.20 compatibility range; OTP 29 is outside the documented range for Elixir 1.19.5. Neither package reproduces the reference pair. `port contents elixir` helps locate installed executables.

### Debian and Ubuntu

Use the distribution's native packages for convenience:

```sh
sudo apt update
apt-cache policy elixir erlang-base
sudo apt install elixir
```

The `elixir` package pulls in its Erlang runtime dependencies. Package availability depends on your release and enabled repositories: [Debian 13 (trixie)](https://packages.debian.org/trixie/elixir) lists 1.18.3; [Ubuntu 24.04](https://packages.ubuntu.com/noble/elixir) lists 1.14.0 and [Ubuntu 26.04](https://packages.ubuntu.com/resolute/elixir) lists 1.18.3, both in Universe. These are upstream version numbers; distribution revision suffixes differ. They are older than the course reference and unverified here. Prefer the official script on supported Ubuntu systems, or a version manager on Debian, when you want the reference pair. No additional package repository is required by this guide.

### Fedora

Use the normal release repositories, following the [official Elixir installation guidance](https://elixir-lang.org/install/):

```sh
dnf info elixir erlang
sudo dnf install elixir erlang
```

The [Fedora package listing](https://packages.fedoraproject.org/pkgs/elixir/elixir/) shows versions by Fedora release. Distribution packages can lag upstream and need the checks below. Rawhide and optional documentation packages are unnecessary for this course.

### Arch Linux

The official [`elixir` package](https://archlinux.org/packages/extra/any/elixir/) is in **Extra** and depends on `erlang-core`. With [pacman](https://man.archlinux.org/man/pacman.8.en), update the system and install it together:

```sh
sudo pacman -Syu elixir
pacman -Q elixir erlang-core
```

This follows Arch's rolling packages, not the historical reference pair. At review the package page lists Elixir 1.20.4. Verify the installed runtime after updates.

### Windows through WSL2

Follow [Microsoft's WSL installation guide](https://learn.microsoft.com/en-us/windows/wsl/install) on supported Windows 10/11. In **Windows PowerShell as Administrator**:

```powershell
wsl --install -d Ubuntu
```

Restart if requested, launch Ubuntu, and create its Linux user. In **Windows PowerShell**, check the distribution's version:

```powershell
wsl --list --verbose
```

New installations default to WSL2. For an existing Ubuntu installation showing version 1, use `wsl --set-version Ubuntu 2` in PowerShell.

**Inside the Ubuntu terminal**, follow the Ubuntu installation route above or the pinned script below, then run all environment and repository commands there. Use Linux Elixir/Erlang executables. Keep the checkout in your Linux home directory, for example `~/projects/elixir-lab`, so its sibling build directory uses the same writable [Linux filesystem](https://learn.microsoft.com/en-us/windows/wsl/filesystems). Windows executables and `/mnt/c` permission behavior need not be part of this setup.

### Reproduce the verified versions

The [official installation script](https://elixir-lang.org/install/#install-scripts) accepts explicit versions and installs prebuilt packages. On supported macOS or Ubuntu systems, download it into a separate setup directory, inspect it, then select the course versions:

```sh
curl -fsSLo install.sh https://elixir-lang.org/install.sh
# Read install.sh before executing it.
sh install.sh elixir@1.19.5 otp@28.3.2
export PATH="$HOME/.elixir-install/installs/otp/28.3.2/bin:$PATH"
export PATH="$HOME/.elixir-install/installs/elixir/1.19.5-otp-28/bin:$PATH"
```

This requires a shell, `curl`, and archive tools; these are installer requirements. The script selects an Elixir build compiled for OTP **28**, matching the selected runtime. The named Elixir asset and OTP assets for macOS Intel/Apple Silicon and Ubuntu 24.04 amd64/arm64 were confirmed available; installation was not replayed. Other OS/architecture combinations need their own availability check. The script's Linux branch currently targets Ubuntu, so do not assume it supports Debian, Fedora, or Arch. Follow its printed PATH instructions; the exports above affect only the current shell. Persist them in your shell's startup file if this is your chosen toolchain.

For other systems, the official page lists [version managers](https://elixir-lang.org/install/#version-managers). Select Erlang **28.3.2** and Elixir **1.19.5 built for OTP 28**. Alternatively, with that Erlang runtime already installed, use `elixir-otp-28.zip` from the [1.19.5 release](https://github.com/elixir-lang/elixir/releases/tag/v1.19.5) and put its extracted `bin` directory on PATH. Managers that compile Erlang, such as [asdf-erlang](https://github.com/asdf-vm/asdf-erlang), have platform-specific compiler/library prerequisites. Those belong to the installation method; the completed lessons do not require a source-build environment or full IDE.

## Check your environment

Run this same sequence in the terminal you will use for the course: macOS, Linux, or **inside WSL Ubuntu**.

```sh
command -v elixir erl iex mix
elixir --version
mix --version
elixir -e 'p = Path.join([:code.root_dir(), "releases", :erlang.system_info(:otp_release), "OTP_VERSION"]); IO.puts(File.read!(p))'
```

The first command shows executable resolution. Both version banners show the runtime's OTP major and ERTS version, plus the OTP major used to compile Elixir/Mix. The final read-only query reads the installed OTP release's full version; `:otp_release` alone reports only the major. For the reference installation, expect Elixir/Mix **1.19.5**, runtime OTP **28**, compiled OTP **28**, ERTS **16.2.1**, and full OTP **28.3.2**.

If paths are surprising, `type -a elixir erl iex mix` in bash/zsh lists alternatives. Select one coherent installation through your manager or PATH, open a fresh terminal, and repeat the checks. The project does not declare a minimum Elixir version in `mix.exs`; that absence is not evidence of compatibility with every older release.

## Run the course

Run these commands from the **`elixir-lab` repository root**, containing this guide and `README.md`. Start with a known-success smoke test:

```sh
elixir examples/001-values.exs
```

Expected stdout:

```text
14
20
```

Once you see `14` and `20`, [start Chapter 01](lessons/01-values-and-bindings.md) to explore why the results differ.

Run the representative Mix example, which needs the project's compiled modules:

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/021-repeatable-tests.exs)
```

Its stable output values are:

```text
{12, 3}
{0, 0}
{0, 2}
```

Then run the full suite:

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test)
```

The reference result is **174 tests, 0 failures**, exit status 0. Compilation messages, test seed, timing, and incidental runtime logs vary.

### Where build output goes

Each subshell enters `lab/` and leaves your original directory unchanged. From `lab/`, `../../runs/mix-build` resolves **beside the checkout**: if the checkout is `projects/elixir-lab`, output goes to `projects/runs/mix-build`. Mix creates missing build directories when their parent permissions allow it.

In [Mix 1.19.5](https://mix.hexdocs.pm/1.19.5/Mix.html#module-environment-variables), `MIX_BUILD_PATH` sets the complete build path; Mix does not append `dev` or `test`. The course commands therefore share that location across environments. `MIX_BUILD_ROOT` instead sets a root beneath which Mix normally separates environments; `MIX_BUILD_PATH` takes precedence if both are set. Without overrides, this project's [default build paths](https://mix.hexdocs.pm/1.19.5/Mix.Project.html#build_path/1) are `lab/_build/dev` and `lab/_build/test`.

If the checkout's parent is unwritable, choose an output location you own. For example, from the repository root:

```sh
(cd lab && unset MIX_BUILD_PATH && MIX_BUILD_ROOT="$HOME/.cache/elixir-lab-build" mix run examples/021-repeatable-tests.exs)
(cd lab && unset MIX_BUILD_PATH && MIX_BUILD_ROOT="$HOME/.cache/elixir-lab-build" mix test)
```

Use a distinct root for each checkout. This alternative also separates development and test artifacts when diagnosing shared-build issues. The established shared-path commands passed; separation is not a repair for a demonstrated course failure. Another option, when `lab/` is writable, is to omit the inline override and unset both build variables to use the default. [The ignore rules](lab/.gitignore) cover `lab/_build/` and `lab/erl_crash.dump`; they do not prevent creation or protect other output locations.

### Expected failures and crash reports

Chapters explicitly label standalone negative cases, including match failures, missing tuple positions/list heads, undefined arity, and invalid guards. Their nonzero exits are intentional. After the successful smoke test, compare the [invalid tuple position in Chapter 02](lessons/02-shapes-and-matching.md#a-position-outside-the-shape-is-an-error) with its expected error. Use the [complete course index](lessons/README.md) to find the other examples.

Later process and supervision examples can emit crash reports while the containing example or test suite succeeds. Read the chapter's expected observations, the final test summary, and the exit status together. A crash log alone does not establish an installation failure.

## Troubleshooting

| Symptom | Check | Likely cause | Minimal correction |
| --- | --- | --- | --- |
| `elixir`, `erl`, `iex`, or `mix` not found | Run `command -v` for each. | Installation missing or its `bin` directory absent from PATH. | Complete the selected route's shell setup; open a new terminal and check again. |
| Unexpected versions or failure to load runtime code | Compare `type -a` and both version banners with the compatibility table. | Multiple installations or an incompatible Elixir build/runtime. | Activate a compatible pair through one manager or correct PATH order; rerun the smoke test. |
| Linux package older than expected, or apt has no candidate | Check `apt-cache policy`, `dnf info`, or the release's package listing. | Distribution lag or an unavailable repository component, such as Ubuntu Universe. | Use the documented script on supported Ubuntu or a version manager; do not add a legacy binary repository. |
| Script missing or Mix cannot find a project | Check `pwd` and `ls README.md lab/mix.exs`. | Wrong working directory. | Return to the checkout root and copy the complete command, including `(cd lab && …)`. |
| `Lesson021` unavailable when running the Mix example | Check whether the command used plain `elixir`. | Project modules were not compiled/loaded. | Use the documented `mix run` command inside `lab/`. |
| Cannot create or write build output | From the root, inspect `ls -ld .. ../runs ../runs/mix-build` and any reported failing path. | Missing directories beneath an unwritable parent, or existing output owned by another user. | Use the writable `MIX_BUILD_ROOT` alternative; do not run Mix with sudo or broadly change permissions. |
| Build confusion after changing runtime or environment | Check `printenv MIX_BUILD_PATH MIX_BUILD_ROOT MIX_ENV MIX_TARGET`. | Inherited overrides or artifacts shared across configurations. | Use a fresh, dedicated writable build root with `MIX_BUILD_PATH` unset; keep existing files intact. |
| Nonzero demonstration or alarming OTP log | Compare the exact command with its chapter; read the final summary/status. | Possibly an intentional failure or expected process crash. | Replay the known-success smoke test, then follow the chapter's expected outcome. Investigate unexpected failures separately. |
| WSL resolves a Windows tool or reports host-path permissions | Check `command -v`, `pwd`, and PowerShell's `wsl --list --verbose`. | Commands/toolchain or files span Windows and Linux environments. | Use the Ubuntu terminal, Linux toolchain, and a checkout/build root in the Linux home directory. |

## Official references

- [Elixir installation](https://elixir-lang.org/install/) and [version compatibility](https://elixir-lang.org/docs/): installation choices and supported runtime pairs.
- [Erlang/OTP downloads](https://www.erlang.org/downloads): runtime packages and source-build guidance.
- [Mix 1.19.5](https://mix.hexdocs.pm/1.19.5/Mix.html): build environment contract; local help is also available through `mix help` and `mix help test`.

Platform-specific official package, installer, and WSL references are linked alongside their instructions above.
