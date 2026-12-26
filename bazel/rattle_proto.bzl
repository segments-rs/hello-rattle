# SPDX-FileCopyrightText: 2026 Andrii Co.
# SPDX-License-Identifier: PolyForm-Small-Business-1.0.0

"""Compile a proto3 file to a Rattle crate with protoc and protoc-gen-rattle."""

load("@rattle//bazel:rules.bzl", "rattle_library")

def _rattle_proto_crate_impl(ctx):
    proto = ctx.file.proto
    outs = [
        ctx.outputs.lib,
        ctx.outputs.specs_lib,
        ctx.outputs.specs_allows,
        ctx.outputs.proofs_lib,
        ctx.outputs.proofs_invariants,
    ]
    crate = ctx.attr.crate
    command = """
set -eu
OUT=$(mktemp -d)
trap 'rm -rf "$OUT"' EXIT
"{protoc}" -I "{proto_dir}" --plugin=protoc-gen-rattle="{plugin}" \
  --rattle_opt="protobuf=@protobuf//:protobuf,root=//{package}" \
  --rattle_out="$OUT" "{proto_name}"
cp "$OUT/{crate}/src/lib.rt" "{lib}"
cp "$OUT/{crate}/specs/Lib.antt" "{specs_lib}"
cp "$OUT/{crate}/specs/Allows.antt" "{specs_allows}"
cp "$OUT/{crate}/proofs/Lib.antt" "{proofs_lib}"
cp "$OUT/{crate}/proofs/Invariants.antt" "{proofs_invariants}"
""".format(
        protoc = ctx.executable.protoc.path,
        proto_dir = proto.dirname,
        plugin = ctx.executable.plugin.path,
        package = ctx.label.package,
        proto_name = proto.basename,
        crate = crate,
        lib = ctx.outputs.lib.path,
        specs_lib = ctx.outputs.specs_lib.path,
        specs_allows = ctx.outputs.specs_allows.path,
        proofs_lib = ctx.outputs.proofs_lib.path,
        proofs_invariants = ctx.outputs.proofs_invariants.path,
    )
    ctx.actions.run_shell(
        command = command,
        inputs = [proto],
        outputs = outs,
        tools = [ctx.executable.protoc, ctx.executable.plugin],
        mnemonic = "RattleProto",
        progress_message = "Compiling %s to Rattle" % proto.short_path,
    )
    return [
        DefaultInfo(files = depset(outs)),
        OutputGroupInfo(
            lib = depset([ctx.outputs.lib]),
            specs = depset([ctx.outputs.specs_lib, ctx.outputs.specs_allows]),
            proofs = depset([ctx.outputs.proofs_lib, ctx.outputs.proofs_invariants]),
        ),
    ]

rattle_proto_crate = rule(
    implementation = _rattle_proto_crate_impl,
    attrs = {
        "proto": attr.label(allow_single_file = [".proto"], mandatory = True),
        "crate": attr.string(mandatory = True),
        "plugin": attr.label(
            default = "//protoc_gen_rattle:protoc_gen_rattle",
            executable = True,
            cfg = "exec",
        ),
        "protoc": attr.label(
            default = "@protoc_linux_x86_64//:bin/protoc",
            executable = True,
            cfg = "exec",
            allow_single_file = True,
        ),
    },
    outputs = {
        "lib": "src/lib.rt",
        "specs_lib": "specs/Lib.antt",
        "specs_allows": "specs/Allows.antt",
        "proofs_lib": "proofs/Lib.antt",
        "proofs_invariants": "proofs/Invariants.antt",
    },
)

def rattle_proto_library(name, proto, **kwargs):
    """A proved Rattle library of the messages in `proto`, generated when the crate is built."""
    rattle_proto_crate(
        name = name + "_gen",
        proto = proto,
        crate = name,
    )
    native.filegroup(
        name = name + "_root",
        srcs = [":" + name + "_gen"],
        output_group = "lib",
    )
    native.filegroup(
        name = name + "_specs",
        srcs = [":" + name + "_gen"],
        output_group = "specs",
    )
    native.filegroup(
        name = name + "_proofs",
        srcs = [":" + name + "_gen"],
        output_group = "proofs",
    )
    rattle_library(
        name = name,
        root = ":" + name + "_root",
        srcs = [":" + name + "_gen"],
        specs = [":" + name + "_specs"],
        proofs = [":" + name + "_proofs"],
        deps = [
            "@protobuf//:protobuf",
            "@rattle//library/std",
        ],
        **kwargs
    )
