<!-- SPDX-FileCopyrightText: 2026 Andrii Co. -->
<!-- SPDX-License-Identifier: PolyForm-Small-Business-1.0.0 -->

<p align="right">
  <a href="https://segments.rs"><img src="art/logo.png" width="56" height="56" alt="segments.rs"></a>
</p>

# hello-rattle

A small command-line program in [Rattle](https://segments.rs), proved and shipped as an Alpine image by GitHub Actions.
Copy it to start your own.

```console
$ docker run --rm --platform linux/amd64 ghcr.io/segments-rs/hello-rattle
Earthlings - Unicode Transformation Format – 8-bit
hello world
Synthetics - JavaScript Object Notation
{"hello":"world"}
Synthetics - Protobuf Text Format
action: "hello"
who: "world"
Synthetics - Extensible Markup Language
<greeting><action>hello</action><who>world</who></greeting>
$ docker run --rm --platform linux/amd64 ghcr.io/segments-rs/hello-rattle --action "I'm sorry" --who Dave
Earthlings - Unicode Transformation Format – 8-bit
I'm sorry Dave
Synthetics - JavaScript Object Notation
{"I'm sorry":"Dave"}
Synthetics - Protobuf Text Format
action: "I'm sorry"
who: "Dave"
Synthetics - Extensible Markup Language
<greeting><action>I'm sorry</action><who>Dave</who></greeting>
```

It reads its options with the package [args](https://segments.rs/s/args), writes JSON with
[json](https://segments.rs/s/json), writes protobuf text with [protobuf_text](https://segments.rs/s/protobuf_text), and
writes XML with the `Writer` of the xml package in [xml/](xml/).
The greeting is the message `Greeting` of [proto/greeting.proto](proto/greeting.proto). Bazel compiles that file with
`protoc` and `protoc-gen-rattle`. The image is Alpine and one static executable.

## Prebuilt distro

You do not have to build Rattle from source. [segments.rs](https://segments.rs/install) ships a signed prebuilt
distro: the compiler, Bazel, and the recorded proofs of the logic and the standard library.

```sh
curl --proto '=https' --tlsv1.2 -sSf https://segments.rs/install.sh | sh
```

On a Mac, with Homebrew and Docker:

```sh
brew install segments-rs/tap/rattle
```

The Docker image is `dist.segments.rs/rattle:2026.12.25`. Check a download against the
[release keys](https://segments.rs/keys). Packages come from the same site; [`seg`](https://segments.rs/s/seg) adds
them to a project and checks the ones it uses. Agent notes for that are in [AGENTS.md](AGENTS.md).

The program itself is also prebuilt: `ghcr.io/segments-rs/hello-rattle`, published by the workflow below.

## What is proved

The build fails unless all of this holds, for every argument that anybody can pass:

- **Without arguments, exit status 0 means that standard output got exactly the default greeting:** a note, then
  `hello world`, then a note and `{"hello":"world"}`, then a note and the protobuf text of that greeting, then a note
  and its XML.
- **With `--who NAME`, it means that same greeting with NAME in place of world,** for every name but `--`. The greeting
  has what `--action` and `--who` were given, and never one in the place of the other. The rules for reading a command
  line are the proved `read` of `args`, and [proofs/Meaning.antt](proofs/Meaning.antt) works out four command lines.
- **Standard output only ever gets that greeting:** a note, then plain text, then a note and one line of JSON, then a note
  and protobuf text, then a note and XML. Help and
  error messages go to standard error. If a write fails halfway, what is out is the start of that greeting, and the
  exit status is 1.
- **An argument can't break out of its string or forge a second line of the JSON.** The JSON line is `{ACTION:WHO}` with
  both quoted, and nothing before its final line feed is below U+0020: no other line feed, and no terminal escape.
  `--action` and `--who` refuse a value that has a control character.
- **Exit status 0 means that all of it was written:** the line, or the help if you asked for it.
- **It makes no system calls but writes to standard output and standard error,** apart from what the runtime needs to
  start, get memory and exit. It never panics.

To check that these are the claims, read [greeting/specs/Lib.antt](greeting/specs/Lib.antt) and
[specs/Lib.antt](specs/Lib.antt). You don't have to read the proofs, since the build checks them.

**What isn't proved:** that it answers a good command line. A program that refused everything with exit status 2 would
keep these promises too, so [unit tests](greeting/src/tests.rt) cover that, and what the messages say. Docker and Alpine are
outside the proof as well, and [test-image.sh](test-image.sh) runs the finished image.

## Build it on your machine

You need only Docker, with 8 GB of memory or more. It works on a Mac too.

```sh
docker build -t hello-rattle .
```

```sh
./test-image.sh
```

The first build downloads Rattle's image, 1.1 GB, and then takes about five minutes. The [Dockerfile](Dockerfile) has two
stages: Rattle's image proves the program, and Alpine gets the executable. If a proof fails, there is no image.

## GitHub Actions

[.github/workflows/image.yml](.github/workflows/image.yml) proves the program, builds the Alpine image, tests that
image, and publishes it. A push to `main` or a pull request runs it. The five steps:

1. [setup-rattle](https://github.com/segments-rs/setup-rattle) installs the prebuilt Rattle distro and checks its hash.
2. [prove-rattle](https://github.com/segments-rs/prove-rattle) proves everything and runs the unit tests. An error shows
   on its line of the pull request.
3. `docker build` makes the Alpine image. It takes the executable from step 2, so nothing is proved twice.
4. `test-image.sh` runs the image and compares its output byte for byte.
5. A push to `main` publishes `latest` as `ghcr.io/segments-rs/hello-rattle`, and a tag such as `v1.0.0` publishes
   `v1.0.0`. A pull request publishes nothing.

For a copy of your own, push it to a repository on GitHub. The workflow takes the image's name from the repository's and
needs no secrets. A new package is private at first: to let others pull it, open it on GitHub and change its visibility
under **Package settings**.

## Make it yours

| To change | Edit |
|---|---|
| The options | `COMMAND` in [greeting/src/lib.rt](greeting/src/lib.rt), and `options` in [greeting/specs/Lib.antt](greeting/specs/Lib.antt), which says what they have to be |
| The greeting | `plain`, `line`, `proto_text`, `xml_text` and `spoken` in the same file, and those names in [greeting/specs/Lib.antt](greeting/specs/Lib.antt), which say what they have to be |
| The protobuf message | [proto/greeting.proto](proto/greeting.proto). Bazel compiles it with [bazel/rattle_proto.bzl](bazel/rattle_proto.bzl) |
| What may be printed where | [src/main.rt](src/main.rt), and [specs/Lib.antt](specs/Lib.antt) |
| Packages | [MODULE.bazel](MODULE.bazel) and `deps` in the `BUILD.bazel` files. [segments.rs](https://segments.rs/s) lists them all. `seg add NAME` writes the two lines |

For quick checks while you edit, open a shell in Rattle's image:

```sh
docker run --rm -it --platform linux/amd64 -v "$PWD:/work" dist.segments.rs/rattle:2026.12.25
```

There, `bazel run //greeting:greeting.dev` and `bazel run //:hello_rattle.dev` list what is still to prove, in about ten
seconds after the first time. `bazel test //...` proves everything and runs the tests.

Then try to break it. Leave out the line feed, swap the numbers of `ACTION` and `WHO`, or return 0 after a failed write:
the build refuses each of them.

## License

[PolyForm Small Business 1.0.0](LICENSE.md), like the two packages. It is not an open-source license. The files that follow
Rattle's own `echo` example are under [Apache 2.0](LICENSES/Apache-2.0.txt): [NOTICE](NOTICE) lists them.
