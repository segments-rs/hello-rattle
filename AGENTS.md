<!-- SPDX-FileCopyrightText: 2026 Andrii Co. -->
<!-- SPDX-License-Identifier: PolyForm-Small-Business-1.0.0 -->

# Working with hello-rattle

hello-rattle is a small proved command-line program in Rattle. Contracts and proofs are AnTT, not Rust, Lean or Agda.
Read the matching skill before you write any of them. On this machine those skills live in the Rattle checkout, under
`.claude/skills/rattle` and `.claude/skills/antt`.

| To | Read |
|---|---|
| Write Rattle code, contracts or proofs | the `rattle` skill, then the `antt` skill for `.antt` files |
| Use a package from segments.rs | [Use a package](https://segments.rs/learn/use-a-package) and [seg](https://segments.rs/s/seg) |
| Install the prebuilt Rattle distro | [Install Rattle](https://segments.rs/install) |

- Nothing builds on macOS by itself. Rattle needs x86-64 Linux with AVX2. On a Mac, `rattle-bazel` runs Bazel in
  `dist.segments.rs/rattle:2026.12.25`. Give Docker 16 GiB of memory for proofs.
- Never get a build to pass by weakening a contract, strengthening a `requires`, or adding `proved = False`, `unproved`
  or `axioms`, unless the user asked for that.
- Sign every commit with the release YubiKey signing subkey
  `6A76478BE786DD854C7D57589D4DAF5697B8C0DE` (YubiKey serial 37606447), never another key. In the clone, set
  `user.email opensource@andrii.net`, `user.signingkey 6A76478BE786DD854C7D57589D4DAF5697B8C0DE!`,
  `commit.gpgsign true` and `tag.gpgsign true`. Before a push, `git log --format='%h %G?' origin/main..` must show `G`
  for every commit. If the YubiKey isn't plugged in, stop and ask.

## Prebuilt distro

Do not bootstrap the compiler. Install the signed prebuilt release from segments.rs:

```sh
curl --proto '=https' --tlsv1.2 -sSf https://segments.rs/install.sh | sh
```

On a Mac with Homebrew and Docker:

```sh
brew install segments-rs/tap/rattle
```

The Docker image is `dist.segments.rs/rattle:2026.12.25`. The published program image is
`ghcr.io/segments-rs/hello-rattle`. Check a download against the [release keys](https://segments.rs/keys).

## segments.rs and seg

Packages on [segments.rs](https://segments.rs) are called segments. Look there before writing a parser, a hash, or a
protocol. Each page has a `.json` twin.

```sh
curl -s https://segments.rs/s.json | jq -r '.segments[] | "\(.name)\t\(.verdict)\t\(.summary)"'
curl -s https://segments.rs/s/json.json | jq '{bazel, guarantees, capabilities, license}'
```

A package takes two lines. In `MODULE.bazel`:

```
bazel_dep(name = "segments.json", version = "0.1.0", repo_name = "json")
```

In the crate's `BUILD.bazel` `deps`: `"@json//:json"`. In code, the crate is `json::`.

`seg` writes those lines and checks the packages a project uses. The installer does not bring `seg` yet; build it from
[its page](https://segments.rs/s/seg):

```sh
echo 'bazel_dep(name = "segments.seg", version = "0.1.0", repo_name = "seg")' >> MODULE.bazel
bazel build @seg//:seg
install -m 755 bazel-bin/external/segments.seg+/cli/seg/seg .
```

Then, in the project folder:

```sh
seg search json
seg info json
seg add json
seg check
seg upgrade --dry-run
seg verify FILE
seg help add
```

`seg add` prints the license. Most segments are PolyForm Small Business 1.0.0, which is not an open-source license.
`seg check` holds `MODULE.bazel.lock` against the site's signed list. `seg verify` checks a downloaded file against that
list and the release key. This repository already depends on `args`, `json`, `protobuf`, `protobuf_text` and
`protoc_gen` that way. The xml crate is vendored in `xml/`.

`.bazelrc` already names the segments.rs registry. Do not copy a segment's source into the tree to change a contract.

## Build and prove

On Linux, with Rattle on `PATH`:

```sh
bazel run //greeting:greeting.dev
bazel test //...
bazel run //:hello_rattle
```

On a Mac, the same with `rattle-bazel`. `bazel test //...` is the verdict. `.dev` lists open goals and is not a verdict.

GitHub Actions in [`.github/workflows/image.yml`](.github/workflows/image.yml) proves the tree, builds the Alpine image,
runs [`test-image.sh`](test-image.sh), and publishes `ghcr.io/segments-rs/hello-rattle` from `main`.
