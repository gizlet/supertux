load("@gizlet_os//devops/bazel/debian:repositories.bzl", "debian_packages")

def _debian_impl(module_ctx):
    debian_packages(name = "bookworm", bootstrap = True, lock = Label("//game:packages.lock.json"))
    debian_packages(name = "runtime", lock = Label("//game:runtime.lock.json"))
    return module_ctx.extension_metadata(reproducible = True)

debian = module_extension(implementation = _debian_impl)
