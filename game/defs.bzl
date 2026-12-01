load("@gizlet_os//devops/bazel/krun:defs.bzl", "KRUN_ATTRS", "krun_action")

_ENV = {"LC_ALL": "C", "SOURCE_DATE_EPOCH": "1795325029", "TZ": "UTC"}

def _supertux_package_impl(ctx):
    out = ctx.outputs.out
    krun_action(
        ctx,
        root_disk = ctx.file.root,
        inputs = {
            ctx.file._script: "build.sh",
            ctx.file._patch: "handheld.patch",
            ctx.file.source: "source.tar.gz",
        },
        outputs = [out],
        command = ["/bin/sh", "/in/build.sh", out.basename],
        env = _ENV,
        cpus = 6,
        mem = 6144,
        mnemonic = "SuperTux",
        progress_message = "Building %{output} with upstream SuperTux CMake",
    )
    return [DefaultInfo(files = depset([out]))]

supertux_package = rule(
    implementation = _supertux_package_impl,
    attrs = KRUN_ATTRS | {
        "out": attr.output(mandatory = True),
        "root": attr.label(mandatory = True, allow_single_file = True, cfg = "exec"),
        "source": attr.label(mandatory = True, allow_single_file = True),
        "_script": attr.label(default = ":build.sh", allow_single_file = True),
        "_patch": attr.label(default = ":handheld.patch", allow_single_file = True),
    },
)

def _supertux_runtime_impl(ctx):
    out = ctx.outputs.out
    inputs = {deb: "debs/" + deb.basename for deb in ctx.files.debs}
    inputs[ctx.file.game] = "game.tar.gz"
    inputs[ctx.file._script] = "runtime.sh"
    krun_action(
        ctx,
        root_disk = ctx.file.root,
        inputs = inputs,
        outputs = [out],
        command = ["/bin/sh", "/in/runtime.sh", out.basename],
        env = _ENV,
        mnemonic = "SuperTuxRuntime",
        progress_message = "Bundling SuperTux and its ARM64 runtime",
    )
    return [DefaultInfo(files = depset([out]))]

supertux_runtime = rule(
    implementation = _supertux_runtime_impl,
    attrs = KRUN_ATTRS | {
        "debs": attr.label(mandatory = True, allow_files = [".deb"]),
        "game": attr.label(mandatory = True, allow_single_file = True),
        "out": attr.output(mandatory = True),
        "root": attr.label(mandatory = True, allow_single_file = True, cfg = "exec"),
        "_script": attr.label(default = ":runtime.sh", allow_single_file = True),
    },
)

def _supertux_launcher_impl(ctx):
    out = ctx.outputs.out
    krun_action(
        ctx,
        root_disk = ctx.file.root,
        inputs = {ctx.file.source: "launch.c"},
        outputs = [out],
        command = ["gcc", "-static", "-s", "-O2", "-Wall", "-Wextra", "-Werror", "/in/launch.c", "-o", "/out/" + out.basename],
        env = _ENV,
        cpus = 2,
        mem = 1024,
        mnemonic = "SuperTuxLauncher",
    )
    return [DefaultInfo(files = depset([out]))]

supertux_launcher = rule(
    implementation = _supertux_launcher_impl,
    attrs = KRUN_ATTRS | {
        "out": attr.output(mandatory = True),
        "root": attr.label(mandatory = True, allow_single_file = True, cfg = "exec"),
        "source": attr.label(mandatory = True, allow_single_file = [".c"]),
    },
)
